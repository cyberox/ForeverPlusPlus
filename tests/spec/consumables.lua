-- Consumables: the items that only give back health or mana, generated from the client's tables,
-- and which of the bags' a Health or Mana macro uses in and out of combat.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

-- Two stacks of Major Healing Potion, a healthstone, a mana gem, food, a Mage's water, Well Fed
-- food, and a sword.
local slots = {
    [0] = { { itemID = 13446, stackCount = 3 }, { itemID = 13446, stackCount = 2 }, false,
        { itemID = 19013, stackCount = 1 }, { itemID = 8008, stackCount = 1 } },
    [1] = { { itemID = 8950, stackCount = 20 }, { itemID = 8079, stackCount = 15 },
        { itemID = 20452, stackCount = 5 }, { itemID = 2488 } },
}
C_Container = {
    GetContainerNumSlots = function(bag) return slots[bag] and #slots[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return slots[bag][slot] or nil end,
}
-- The player's auras by spell ID, and an error for a read the client refuses.
local auras, auraError = {}, nil
C_UnitAuras = {
    GetPlayerAuraBySpellID = function(id)
        if auraError then
            error(auraError)
        end
        return auras[id]
    end,
}
T.load("Lib/Generated/Restores")
T.load("Lib/Generated/WellFed")
T.load("Lib/Generated/BuffItems")
T.load("Lib/Bags", ns)
T.load("Lib/Consumables", ns)
local C = ns.Consumables

-- The generated list ---------------------------------------------------------------------------

local function info(id)
    return { C.Info(id) }
end
-- Build 1.60.1.71346 raised what potions heal and what food and drink restore by a quarter;
-- mana potions and stones stayed.
same(info(13446), { "potion", 1750, 0, 45 }, "restores: Major Healing Potion")
same(info(13444), { "potion", 0, 1800, 49 }, "restores: Major Mana Potion")
same(info(18253), { "potion", 2000, 1600, 50 }, "restores: Major Rejuvenation Potion gives both")
same(info(19013), { "stone", 1440, 0, 48 }, "restores: a Major Healthstone is a stone")
same(info(8008), { "stone", 0, 1100, 58 }, "restores: Mana Ruby is a stone")
same(info(268883), { "potion", 400, 0, 12 }, "restores: a conjured potion is still a potion")
same(info(8076), { "conjured", 448, 0, 45 }, "restores: Conjured Sweet Roll")
same(info(8079), { "conjured", 0, 875, 55 }, "restores: Conjured Crystal Water")
same(info(8950), { "food", 448, 0, 45 }, "restores: Homemade Cherry Pie")
same(info(8766), { "food", 0, 611, 45 }, "restores: Morning Glory Dew")
eq(C.Info(20452), nil, "restores: Well Fed food left out (Smoked Desert Dumplings)")
eq(C.Info(21023), nil, "restores: Well Fed food left out (Dirge's Chimaerok Chops)")
eq(C.Info(247240), nil, "restores: a potion with a cost left out (Discolored)")
eq(C.Info(1401), nil, "restores: a mix of at once and over time left out (Green Tea Leaf)")
eq(C.Info(20007), nil, "restores: an elixir left out (Mageblood)")
eq(C.Info(12662), nil, "restores: a rune is a reagent, left out (Demonic Rune)")
eq(C.Info(211953), nil, "restores: an over-time scroll isn't a drink")
eq(C.Info(761), nil, "restores: deprecated items left out")
eq(C.Info(2488), nil, "restores: a sword")

-- The bags ---------------------------------------------------------------------------------------

local bags = C.InBags()
local counts = {}
for _, entry in ipairs(bags) do
    counts[#counts + 1] = entry.id .. "x" .. entry.count
end
same(counts, { "8008x1", "8079x15", "8950x20", "13446x5", "19013x1" },
    "bags: one entry per item, stacks added up, others left out")

-- Best -------------------------------------------------------------------------------------------

local function item(id, kind, health, mana, level, count)
    return { id = id, kind = kind, health = health, mana = mana, level = level, count = count or 1 }
end
local potions = { potion = true }
local list = {
    item(1, "potion", 800, 0, 35, 4),
    item(2, "potion", 1400, 0, 45, 4),
    item(3, "potion", 1400, 0, 45, 2),
    item(4, "potion", 0, 1800, 49),
}
eq(C.Best(list, "health", potions, 60).id, 3, "best: the most, then the smaller stack")
eq(C.Best(list, "health", potions, 40).id, 1, "best: too high a level left out")
eq(C.Best(list, "health", potions, 30), nil, "best: nothing usable")
eq(C.Best(list, "mana", potions, 60).id, 4, "best: mana")
eq(C.Best(list, "health", { stone = true }, 60), nil, "best: only the kinds asked for")
eq(C.Best({ item(9, "potion", 100, 0, 1), item(8, "potion", 100, 0, 1) }, "health", potions, 60).id, 8,
    "best: a full tie goes to the lower ID")

-- Plan -------------------------------------------------------------------------------------------

local function ids(...)
    local out = {}
    for i = 1, 3 do
        local entry = select(i, ...)
        out[i] = entry and entry.id or false
    end
    return out
end
local all = { stones = true, conjured = true }
local bag = {
    item(10, "stone", 1440, 0, 48),
    item(11, "potion", 1400, 0, 45),
    item(12, "food", 358, 0, 45),
    item(13, "conjured", 232, 0, 35),
    item(14, "stone", 0, 1100, 58),
    item(15, "potion", 0, 1800, 49),
    item(16, "food", 0, 489, 45),
    item(17, "conjured", 0, 700, 55),
}
same(ids(C.Plan(bag, "health", 60, all)), { 10, 11, 13 },
    "plan: health: stone, then potion; conjured food out of combat though plain is bigger")
same(ids(C.Plan(bag, "health", 60, { stones = false, conjured = false })), { 11, false, 12 },
    "plan: health without stones or conjured first: the potion alone, the biggest food")
same(ids(C.Plan(bag, "mana", 60, all)), { 14, 15, 17 }, "plan: mana: gem, potion, conjured water")
same(ids(C.Plan(bag, "mana", 50, all)), { 15, false, 16 },
    "plan: mana at 50: the gem and the conjured water above your level left out")
same(ids(C.Plan({ item(10, "stone", 1440, 0, 48) }, "health", 60, all)), { 10, false, false },
    "plan: only a stone")
same(ids(C.Plan({ item(12, "food", 358, 0, 45) }, "health", 60, all)), { false, false, 12 },
    "plan: no conjured food: plain food")
same(ids(C.Plan({}, "health", 60, all)), { false, false, false }, "plan: empty bags")

-- Bandages ---------------------------------------------------------------------------------------

local game = T.game
-- GetItemInfoInstant's answer: ID, type, subtype, equip location, icon, class, subclass.
game.cachedItems[14529] = { 14529, "Consumable", "Bandage", "", 1, 0, 7 } -- Runecloth Bandage
game.cachedItems["item:14530::"] = { 14530, "Consumable", "Bandage", "", 1, 0, 7 } -- a link
game.cachedItems[14530] = game.cachedItems["item:14530::"]
game.cachedItems[13446] = { 13446, "Consumable", "Potion", "", 1, 0, 1 } -- Major Healing Potion
game.cachedItems[2488] = { 2488, "Weapon", "Swords", "", 1, 2, 7 } -- subclass 7 of another class
-- The bandages' use spells (C_Item.GetItemSpell: name, ID); 14530's isn't loaded yet at first.
local itemSpells = { [14529] = 18610, [13446] = 17534 }
C_Item.GetItemSpell = function(item)
    local id = itemSpells[item]
    if id then
        return "First Aid", id
    end
end
eq(C.IsBandageSpell(18610), false, "bandage spell: not before the bandage is seen")
eq(C.IsBandage(14529), true, "bandage: by ID")
eq(C.IsBandageSpell(18610), true, "bandage spell: a bandage seen gives its use spell")
eq(C.IsBandage(13446), false, "bandage: a potion")
eq(C.IsBandageSpell(17534), false, "bandage spell: a potion's spell isn't one")
eq(C.IsBandage(14530), true, "bandage: its spell not loaded yet")
itemSpells[14530] = 18608
eq(C.IsBandageSpell(18608), false, "bandage spell: not while the game hasn't it")
C.IsBandage(14530)
eq(C.IsBandageSpell(18608), true, "bandage spell: read once the game has it")
eq(C.IsBandageSpell(nil), false, "bandage spell: nothing")
game.secret = 18610
eq(C.IsBandageSpell(18610), false, "bandage spell: a secret isn't read")
game.secret = nil
C_Item.GetItemSpell = nil
eq(C.IsBandage("item:14530::"), true, "bandage: by link")
eq(C.IsBandage(13446), false, "bandage: a potion isn't one")
eq(C.IsBandage(2488), false, "bandage: the same subclass of another class isn't one")
eq(C.IsBandage(99999), false, "bandage: an item the game doesn't know")
eq(C.IsBandage(nil), false, "bandage: nothing")
game.secret = "secret"
eq(C.IsBandage("secret"), false, "bandage: a secret isn't read")
game.secret = nil

local function bandaged()
    return { C.Bandaged() }
end
same(bandaged(), { false }, "bandaged: no debuff")
auras[11196] = { spellId = 11196, expirationTime = 120 }
same(bandaged(), { true, 120 }, "bandaged: Classic's debuff, with when it wears off")
auras[11196] = { spellId = 11196, expirationTime = 0 }
same(bandaged(), { true }, "bandaged: no end time given")
auras[11196] = nil
auras[1305047] = { spellId = 1305047 }
same(bandaged(), { true }, "bandaged: Forever's debuff of the same name")
auras[1305047] = nil
auraError = "Auras cannot be accessed when secret while tainted"
same(bandaged(), {}, "bandaged: a read the client refuses is unknown")
auraError = nil
game.secret = "secret aura"
auras[11196] = "secret aura"
same(bandaged(), {}, "bandaged: a secret answer is unknown")
auras[11196] = nil
game.secret = nil

-- Well Fed ---------------------------------------------------------------------------------------

local foods, fedAuras = ns.TableData.wellFedFoods, ns.TableData.wellFedAuras
same(foods[20452], { 45, 55 }, "well fed: Smoked Desert Dumplings")
same(foods[249865], { 1, 5 }, "well fed: a Forever drink (Peace Tea)")
same(foods[7806], { 1, 5 }, "well fed: Classic's candy (Lollipop)")
eq(foods[8950], nil, "well fed: plain food left out (Homemade Cherry Pie)")
eq(foods[13446], nil, "well fed: a potion left out")
eq(fedAuras[1248406], true, "well fed auras: Forever's Stamina one")
eq(fedAuras[19705], true, "well fed auras: Classic's")
eq(fedAuras[1243969], nil, "well fed auras: the XP boost has another name")
eq(C.WellFedInfo(20452), 45, "well fed info: the level it needs")
eq(C.WellFedInfo(8950), nil, "well fed info: plain food isn't")
local inBags = C.WellFedInBags()
eq(#inBags, 1, "well fed in bags: only the Well Fed food")
eq(inBags[1].id .. "x" .. inBags[1].count, "20452x5", "well fed in bags: its count")

local function fed(id, level, itemLevel, count)
    return { id = id, level = level, itemLevel = itemLevel, count = count or 1 }
end
local menu = { fed(1, 1, 10, 5), fed(2, 25, 35, 3), fed(3, 25, 35, 1), fed(4, 45, 55) }
eq(C.BestWellFed(menu, 60).id, 4, "best well fed: the highest item level")
eq(C.BestWellFed(menu, 30).id, 3, "best well fed: too high a level left out, then the smaller stack")
eq(C.BestWellFed(menu, 1).id, 1, "best well fed: level 1")
eq(C.BestWellFed({ fed(9, 5, 15), fed(8, 5, 15) }, 10).id, 8, "best well fed: a full tie goes to the lower ID")
eq(C.BestWellFed({ fed(1, 10, 20) }, 5), nil, "best well fed: nothing usable")
eq(C.BestWellFed({}, 60), nil, "best well fed: empty bags")

-- The player's buffs, as ns.EachAura gives them.
local buffs, listed = {}, true
local eachAura = ns.EachAura
ns.EachAura = function(_, _, fn)
    for _, aura in ipairs(buffs) do
        fn(aura)
    end
    return listed
end
eq(C.WellFed(), false, "well fed: no buffs")
buffs = { { spellId = 1459 } }
eq(C.WellFed(), false, "well fed: another buff")
buffs = { { spellId = 1459 }, { spellId = 19705 } }
eq(C.WellFed(), true, "well fed: a Well Fed aura")
game.secret = "secret id"
buffs = { { spellId = "secret id" } }
eq(C.WellFed(), nil, "well fed: a secret ID is unknown")
buffs = { { spellId = "secret id" }, { spellId = 1248406 } }
eq(C.WellFed(), true, "well fed: one readable Well Fed aura is enough")
game.secret = nil
listed = false
eq(C.WellFed(), nil, "well fed: auras that can't be listed")
ns.EachAura = eachAura

-- Elixirs and weapon stones ----------------------------------------------------------------------

local elixirs, stones = ns.TableData.elixirs, ns.TableData.weaponStones
same(elixirs[9187], { 38, 48, 11334, "agi" }, "elixirs: Elixir of Greater Agility")
same(elixirs[13447], { 38, 44, 17535, "int spi" }, "elixirs: one that raises two stats (Sages)")
eq(elixirs[13452][4], "agi", "elixirs: a crit aura beside a stat isn't a kind of its own (Mongoose)")
eq(elixirs[5996], nil, "elixirs: Water Breathing left out")
eq(elixirs[6662], nil, "elixirs: Giant Growth's size left out")
eq(elixirs[9088], nil, "elixirs: Gift of Arthas left out")
eq(elixirs[13446], nil, "elixirs: a potion isn't one")
same(stones[12404], { 35, 45, 33219 }, "stones: Dense Sharpening Stone")
same(stones[12643], { 35, 45, 9264 }, "stones: Dense Weightstone")
eq(stones[18262] ~= nil, true, "stones: Elemental Sharpening Stone")
eq(stones[23122], nil, "stones: Consecrated (against Undead only) left out")
eq(stones[20750], nil, "stones: an oil isn't one")

local level, itemLevel, spell, kinds = C.ElixirInfo(13447)
same({ level, itemLevel, spell, kinds }, { 38, 44, 17535, { int = true, spi = true } }, "elixir info: Sages")
eq(C.ElixirInfo(8950), nil, "elixir info: food isn't one")
same({ C.StoneInfo(2862) }, { 1, 5, 33219 }, "stone info: Rough Sharpening Stone")
eq(C.StoneInfo(2892), nil, "stone info: a poison isn't one")

slots[2] = { { itemID = 9187, stackCount = 2 }, { itemID = 9187, stackCount = 1 }, { itemID = 12404, stackCount = 4 },
    { itemID = 8950 } }
local inBagsE = C.ElixirsInBags()
eq(#inBagsE, 1, "elixirs in bags: one entry per item")
eq(inBagsE[1].id .. "x" .. inBagsE[1].count, "9187x3", "elixirs in bags: every stack counted")
eq(inBagsE[1].kinds.agi, true, "elixirs in bags: its kinds")
local inBagsS = C.StonesInBags()
eq(#inBagsS == 1 and inBagsS[1].id, 12404, "stones in bags: the stone")
slots[2] = nil

local function elixir(id, level, itemLevel, kinds, count)
    local set = {}
    for word in kinds:gmatch("%S+") do
        set[word] = true
    end
    return { id = id, level = level, itemLevel = itemLevel, kinds = set, count = count or 1 }
end
local shelf = { elixir(1, 18, 28, "agi"), elixir(2, 38, 48, "agi"), elixir(3, 37, 47, "int"),
    elixir(4, 29, 39, "armor"), elixir(5, 38, 44, "int spi") }
eq(C.BestElixir(shelf, 60, {}).id, 2, "best elixir: the highest item level")
eq(C.BestElixir(shelf, 30, {}).id, 4, "best elixir: too high a level left out")
eq(C.BestElixir(shelf, 60, { agi = true }).id, 3, "best elixir: none of a stat already raised")
eq(C.BestElixir(shelf, 60, { agi = true, int = true }).id, 4,
    "best elixir: one that shares any stat with an active elixir is left out")
eq(C.BestElixir(shelf, 60, { agi = true, int = true, armor = true }), nil, "best elixir: all raised, nothing")
eq(C.BestElixir(shelf, 60, { agi = true }, "physical").id, 4, "best elixir: a Warrior skips caster elixirs")
eq(C.BestElixir(shelf, 60, { armor = true }, "mana").id, 3, "best elixir: a Mage skips fighter elixirs")
eq(C.BestElixir({ elixir(6, 55, 55, "agi int") }, 60, {}, "physical").id, 6,
    "best elixir: one with a stat the role wants is kept")
eq(C.BestElixir({ elixir(7, 1, 5, "agi", 0) }, 60, {}), nil, "best elixir: none left")
eq(C.BestElixir({}, 60, {}), nil, "best elixir: empty bags")

local SWORD, MACE, BOW = 7, 4, 2 -- Enum.ItemWeaponSubclass
local function stone(id, level, itemLevel, mask, count)
    return { id = id, level = level, itemLevel = itemLevel, mask = mask, count = count or 1 }
end
local rack = { stone(1, 15, 25, 33219), stone(2, 35, 45, 33219), stone(3, 35, 45, 9264), stone(4, 50, 60, 42483) }
eq(C.BestStone(rack, 60, SWORD).id, 4, "best stone: the highest item level that goes on a sword")
eq(C.BestStone(rack, 40, SWORD).id, 2, "best stone: too high a level left out")
eq(C.BestStone(rack, 60, MACE).id, 4, "best stone: Elemental goes on a mace too")
eq(C.BestStone(rack, 40, MACE).id, 3, "best stone: a weightstone on a mace")
eq(C.BestStone(rack, 60, BOW), nil, "best stone: nothing for a bow")

-- What the elixirs on the player raise.
local eachAuraE = ns.EachAura
local buffsE, listedE = {}, true
ns.EachAura = function(_, _, fn)
    for _, aura in ipairs(buffsE) do
        fn(aura)
    end
    return listedE
end
same(C.ElixirKinds(), {}, "elixir kinds: none")
buffsE = { { spellId = 1459 }, { spellId = 11334 } }
same(C.ElixirKinds(), { agi = true }, "elixir kinds: Greater Agility's")
buffsE = { { spellId = 17535 }, { spellId = 17538 } }
same(C.ElixirKinds(), { int = true, spi = true, agi = true }, "elixir kinds: two elixirs")
game.secret = "secret id"
buffsE = { { spellId = "secret id" }, { spellId = 11334 } }
eq(C.ElixirKinds(), nil, "elixir kinds: a secret ID is unknown, so nothing is drunk")
game.secret = nil
listedE = false
eq(C.ElixirKinds(), nil, "elixir kinds: auras that can't be listed")
ns.EachAura = eachAuraE
