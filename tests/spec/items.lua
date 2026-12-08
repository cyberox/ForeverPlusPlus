-- Items: marks on item buttons and the walk over every place, item stats, stat weights and their
-- share strings, which worn items an item would replace, and talents without the trait API.
local T = ...
local ns, eq, near, game = T.ns, T.eq, T.near, T.game

local ItemStats, Equipment, Talents = ns.ItemStats, ns.Equipment, ns.Talents

-- The Polestar addon's item tiles (Lib/ItemButtons.lua, EachPolestarRow): read from its global by
-- fields it doesn't promise, so anything missing or of another shape is no tiles, never an error.
do
    local Each = ns.ItemButtons.EachPolestarRow
    local function read()
        local list = {}
        Each(function(icon, id)
            list[#list + 1] = icon.name .. "=" .. tostring(id)
        end)
        table.sort(list)
        return table.concat(list, " ")
    end
    local function icon(name)
        return { name = name, GetDrawLayer = function() return "ARTWORK" end }
    end
    local function tile(name, shown, fields)
        local frame = { Icon = icon(name), IsVisible = function() return shown end }
        for key, value in pairs(fields) do
            frame[key] = value
        end
        return frame
    end
    local before = rawget(_G, "Polestar")
    _G.Polestar = nil
    eq(read(), "", "polestar: nothing without the addon")
    _G.Polestar = { UI = "moved" }
    eq(read(), "", "polestar: nothing when a field isn't what it was")
    _G.Polestar = { UI = { Picker = { details = "moved" }, DungeonsSection = { blocks = { 5, { Tiles = 7 } } } } }
    eq(read(), "", "polestar: nothing when a list isn't what it was")
    local drops = { tile("drop", true, { psID = 400 }) }
    _G.Polestar = { UI = {
        Picker = { details = { Rewards = {
            tile("axe", true, { psReward = { item = 100 } }),
            tile("stance", true, { psReward = { spell = 2458 } }),
            tile("stale", false, { psReward = { item = 300 } }),
            { Icon = "moved" },
        } } },
        DungeonsSection = {
            blocks = { { Tiles = { tile("quest", true, { psID = 200 }), tile("text", true, { psID = "x" }) } },
                { Tiles = drops } },
            bossLootTiles = drops,
            atts = { { Tiles = { tile("key", true, { psID = 500 }) } } },
        },
        Lookup = { details = { Icon = icon("picked"), Well = { psItem = 600, IsVisible = function() return true end } } },
    } }
    eq(read(), "axe=100 drop=400 key=500 picked=600 quest=200 stale=nil stance=nil text=nil",
        "polestar: each tile once with its item, none for a spell, a hidden tile, or an ID that isn't a number")
    _G.Polestar = before
end

-- A mark's size keeps in proportion to the icon it's on (Lib/ItemButtons.lua, MarkSize).
do
    local MarkSize = ns.ItemButtons.MarkSize
    local function icon(width)
        return { GetWidth = function() return width end }
    end
    eq(MarkSize(icon(37), 18), 18, "mark size: a bag icon gets the size as set")
    eq(MarkSize(icon(24), 18), 12, "mark size: a small auction icon gets less")
    eq(MarkSize(icon(45), 18, 45), 18, "mark size: against its own reference")
    eq(MarkSize(icon(0), 18), 18, "mark size: an icon not laid out yet gets the size as set")
    eq(MarkSize(nil, 18), 18, "mark size: no icon")

    -- PlaceMark: the size in proportion, in from the corner the module's options pick.
    local placed = {}
    local mark = {
        SetSize = function(_, width, height) placed.size = width .. "x" .. height end,
        ClearAllPoints = function() placed.point = nil end,
        SetPoint = function(_, point, _, relative, x, y)
            placed.point = point .. ":" .. relative .. ":" .. (x + 0) .. ":" .. (y + 0) -- no "-0"
        end,
    }
    -- Walk: one function marks every place, told the link, the place, and what the place knows
    -- of the slot; a place that's off, an empty slot, and the buyback tab clear the mark.
    local IB = ns.ItemButtons
    local real = {}
    for _, name in ipairs({ "EachBagButton", "EachOpenBag", "EachBankButton", "EachMerchantItem",
        "EachAuctionRow", "EachLootSlot", "EachRoll", "MerchantShown", "HookBags", "HookBank",
        "HookMerchant", "HookLoot", "HookRolls", "HookAuction", "CancelAuction", "EachAddonBagButton",
        "HookAddonBags" }) do
        real[name] = IB[name]
    end
    local hooked, buyback = {}, nil
    IB.EachOpenBag = function(update) update({}) end
    IB.EachBagButton = function(_, fn) fn(nil, "bagIcon", 0, 1) fn(nil, "emptyIcon", 0, 2) end
    IB.EachBankButton = function(fn) fn("bankIcon", 6, 3) fn("oddIcon", nil, nil) end
    IB.EachMerchantItem = function(fn) fn("merchantIcon", 4) end
    IB.EachAuctionRow = function(fn) fn("auctionIcon", 77, "item:77::::::5") end
    IB.EachLootSlot = function(fn) fn("lootIcon", 2, "item:9") end
    IB.EachRoll = function(fn) fn("rollIcon", "item:10") end
    IB.MerchantShown = function() return true end
    -- A bag addon's buttons (Baganator, GW2 UI): one in its bags, one in its bank.
    IB.EachAddonBagButton = function(fn)
        fn(nil, "addonBagIcon", 1, 4, false)
        fn(nil, "addonBankIcon", 7, 5, true)
    end
    for _, name in ipairs({ "HookBags", "HookBank", "HookLoot", "HookRolls", "HookAuction", "HookAddonBags" }) do
        IB[name] = function() hooked[#hooked + 1] = name end
    end
    IB.HookMerchant = function(_, _, clear)
        hooked[#hooked + 1] = "HookMerchant"
        buyback = clear
    end
    IB.CancelAuction = function() hooked[#hooked + 1] = "CancelAuction" end
    T.env.C_Container = { GetContainerItemLink = function(bag, slot)
        return slot ~= 2 and "item:" .. bag .. slot or nil
    end }
    T.env.GetMerchantItemLink = function(index) return "item:m" .. index end
    T.env.BankFrame = { IsShown = function() return true end }
    local seen = {}
    local function note(icon, link, place, a, b)
        seen[icon] = tostring(link) .. "@" .. place .. ":" .. tostring(a) .. ":" .. tostring(b)
    end
    local module = { db = { bags = true, bank = true, merchant = true, auction = true, loot = false } }
    local walk = IB.Walk(module, note)
    walk:Hook()
    eq(#hooked, 7, "walk: every place is hooked, and a bag addon's bags")
    eq(next(seen), nil, "walk: hooking marks nothing by itself")
    walk:Refresh()
    eq(seen.bagIcon, "item:01@bags:0:1", "walk: a bag slot, with its bag and slot")
    eq(seen.emptyIcon, "nil@bags:0:2", "walk: an empty slot clears")
    eq(seen.bankIcon, "item:63@bank:6:3", "walk: a bank slot, with its tab and slot")
    eq(seen.oddIcon, "nil@bank:nil:nil", "walk: a bank button that can't say its slot clears")
    eq(seen.addonBagIcon .. " " .. seen.addonBankIcon, "item:14@bags:1:4 item:75@bank:7:5",
        "walk: a bag addon's bags and bank, with their bag and slot")
    eq(seen.merchantIcon, "item:m4@merchant:4:nil", "walk: a merchant's item, with its index")
    eq(seen.auctionIcon, "item:77::::::5@auction:77:nil", "walk: an auction row, with its suffix and ID")
    eq(seen.lootIcon .. " " .. seen.rollIcon, "false@loot:2:nil false@loot:nil:nil",
        "walk: a place that's off clears, loot rolls with loot")
    buyback("merchantIcon")
    eq(seen.merchantIcon, "false@merchant:nil:nil", "walk: the buyback tab clears the merchant's buttons")
    walk:Stop()
    eq(hooked[#hooked], "CancelAuction", "walk: stopping stops waiting for the auction house")
    -- Fewer places, and a module's own say on what's on.
    seen, hooked = {}, {}
    local few = IB.Walk(module, note, { places = { "bags", "loot" }, shows = function(place)
        return place == "loot"
    end })
    few:Hook()
    few:Refresh()
    eq(#hooked == 4 and seen.bankIcon == nil and seen.addonBankIcon == nil and seen.merchantIcon == nil and seen.auctionIcon == nil, true,
        "walk: only the places asked for")
    eq(seen.bagIcon .. " " .. seen.lootIcon, "false@bags:0:1 item:9@loot:2:nil",
        "walk: what's on can be the module's own to say")
    for name, fn in pairs(real) do
        IB[name] = fn
    end

    ns.ItemButtons.PlaceMark(mark, icon(24), { size = 18, corner = "BOTTOMRIGHT", padding = 2 })
    eq(placed.size .. " " .. placed.point, "12x12 BOTTOMRIGHT:BOTTOMRIGHT:-2:2",
        "place mark: sized for the icon, left and up from the bottom right")
    ns.ItemButtons.PlaceMark(mark, icon(45), { size = 18, corner = "TOPLEFT" }, 45)
    eq(placed.size .. " " .. placed.point, "18x18 TOPLEFT:TOPLEFT:0:0",
        "place mark: its own reference, and no padding")
end

-- A mark's look as one group, and the rows its Corner gets for a mark that shares the corner.
do
    local IB, L = ns.ItemButtons, ns.L
    local group = IB.MarkOptions({ name = "Old", added = "1.0.0" }, {
        shown = "fn", size = { name = "Arrow Size", min = 12 }, corner = { description = "Where." },
        mark = { marks = { gear = true }, text = "Old's here." },
    })
    eq(group[1].key .. " " .. group[2].key .. " " .. group[3].key, "corner size padding",
        "mark options: Corner, size, Padding")
    eq(group[1].section .. group[3].section .. group[1].shown .. group[3].shown,
        L.ICONMARK_SECTION_MARK .. L.ICONMARK_SECTION_MARK .. "fnfn", "mark options: the Mark section, and shared fields")
    eq(group[2].name .. group[2].min .. group[1].description, "Arrow Size12Where.", "mark options: each one's own")
    eq(IB.MarkOptions({ name = "Own" }, { section = "Arrow" })[2].section, "Arrow",
        "mark options: a section of the module's own")
    eq(IB.MarkOptions({ name = "None" }, { section = false })[1].section, false, "mark options: or none")

    -- Whichever registers first, the Corner of the one that shipped later gets the row.
    local newer = IB.MarkCorner({ name = "New", added = "2.0.0" }, {
        key = "corner", marks = { gear = true, known = true }, text = "New's here.", place = "quests",
        shows = function(db) return db.on end,
    })
    local older = IB.MarkCorner({ name = "Older", added = "0.5.0" }, { key = "corner", marks = { gear = true } })
    eq(#older, 0, "mark corner: the older mark gets no row")
    eq(#newer, 1, "mark corner: the newer gets one for each older mark it meets that has words")
    eq(newer[1].module .. " " .. newer[1].key .. " " .. newer[1].text, "Old corner Old's here.",
        "mark corner: pointing at the other's corner")
    local when = newer[1].when
    eq(when({ on = true, corner = "TOPLEFT" }, { corner = "TOPLEFT", quests = true }), true,
        "mark corner: the same corner, where both mark")
    eq(when({ on = true, corner = "TOPLEFT" }, { corner = "TOPRIGHT", quests = true }), false,
        "mark corner: not in another corner")
    eq(when({ on = false, corner = "TOPLEFT" }, { corner = "TOPLEFT", quests = true }), false,
        "mark corner: not while the mark isn't shown")
    eq(when({ on = true, corner = "TOPLEFT" }, { corner = "TOPLEFT" }), false,
        "mark corner: not while the other doesn't mark its one place")
    eq(#IB.MarkCorner({ name = "Known", added = "3.0.0" }, { key = "corner", marks = { spells = true } }), 0,
        "mark corner: marks on different things never meet")

    -- A mark that is one part of a module of marks keeps its options under the part's prefix.
    eq(IB.Key("known", "corner") .. IB.Key(nil, "corner") .. IB.Key("", "bags"), "knownCornercornerbags",
        "key: a prefix goes before the key, and none leaves it")
    local prefixed = IB.MarkOptions({ name = "Marks" }, { prefix = "level", mark = { marks = { pets = true } } })
    eq(prefixed[1].key .. prefixed[2].key .. prefixed[3].key, "levelCornerlevelSizelevelPadding",
        "mark options: a part's prefix on all three")
    eq(IB.PlaceOption("bags", { description = "In bags." }, "level").key, "levelBags",
        "place option: and on a Show On checkbox")
    -- Two parts of one module are two marks; a part's own two corners aren't.
    local marks = { name = "Marks" }
    local first = { name = "Marks", key = "first", toggle = { added = "1.0.0" } }
    local second = { name = "Marks", key = "second", toggle = { added = "1.5.0" } }
    local on = { first = true, second = true }
    local modules, partOn = ns.modules, ns.PartOn
    ns.modules = { Marks = marks } -- this spec has no Core
    ns.PartOn = function(module, key) return module == marks and on[key] end
    IB.MarkCorner(first, { key = "firstCorner", marks = { toys = true }, text = "First's here.", prefix = "first" })
    eq(#IB.MarkCorner(first, { key = "firstDownCorner", marks = { toys = true }, prefix = "first" }), 0,
        "mark corner: one part's two corners never pair")
    local rows = IB.MarkCorner(second, { key = "secondCorner", marks = { toys = true }, prefix = "second",
        place = "quests" })
    eq(#rows, 1, "mark corner: two parts of one module meet as two modules do")
    eq(rows[1].module .. " " .. rows[1].key, "Marks firstCorner", "mark corner: the row names the other part's corner")
    local db = { firstCorner = "TOPLEFT", secondCorner = "TOPLEFT", firstQuests = true }
    eq(rows[1].when(db, db), true, "mark corner: the same corner, the older part marking the newer's one place")
    db.firstQuests = false
    eq(rows[1].when(db, db), false, "mark corner: read by the other part's prefixed key")
    db.firstQuests, on.first = true, false
    eq(rows[1].when(db, db), false, "mark corner: and never while either part is off")
    ns.PartOn, ns.modules = partOn, modules
end

local stats = ItemStats.Normalize({
    ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_SPELL_POWER_SHORT = 2, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 3,
    RESISTANCE0_NAME = 34, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 8.5, MADE_UP_STAT = 1, ITEM_MOD_TEXT = "no",
})
eq(stats.STR, 5, "stats: strength")
eq(stats.SP, 5, "stats: two spell power keys add up")
eq(stats.HEAL, 2, "stats: spell power heals too, spell damage doesn't")
eq(stats.ARMOR, 34, "stats: armor is resistance 0")
eq(stats.DPS, 8.5, "stats: weapon dps")
eq(stats.MADE_UP_STAT, nil, "stats: an unknown key isn't a stat")
eq(ItemStats.Unknown()[1], "MADE_UP_STAT", "stats: but is remembered")
eq(#ItemStats.Unknown(), 1, "stats: a non-number isn't remembered")
eq(ItemStats.Normalize(nil).STR, nil, "stats: nothing from nothing")
stats = ItemStats.Normalize({ ITEM_MOD_HIT_RATING_SHORT = 4, ITEM_MOD_CRIT_RATING_SHORT = 14,
    ITEM_MOD_DODGE_RATING_SHORT = 6, ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 7 })
near(stats.HIT, 0.4, "stats: hit is a rating, 10 to 1% without the client")
near(stats.SPELLHIT, 0.4, "stats: the one hit counts for spells too")
near(stats.CRIT, 1, "stats: crit is a rating, 14 to 1%")
near(stats.SPELLCRIT, 1, "stats: the one crit counts for spells too")
near(stats.DODGE, 0.5, "stats: dodge is a rating, 12 to 1%")
eq(stats.DEF, 7, "stats: defense is skill points")

-- Which stat a tooltip line is about, from the client's strings (build 70450's, from Gear Probe).
do
    local strings = {
        ITEM_SPELL_TRIGGER_ONEQUIP = "Equip:", ITEM_MOD_SPIRIT = "%c%s Spirit", ITEM_MOD_SPIRIT_SHORT = "Spirit",
        ITEM_MOD_STAMINA = "%c%s Stamina", ITEM_MOD_STAMINA_SHORT = "Stamina",
        ITEM_MOD_HIT_RATING = "Increases your hit by %s.", ITEM_MOD_HIT_RATING_SHORT = "Hit",
        ITEM_MOD_CRIT_RATING = "Increases your critical strike by %s.",
        ITEM_MOD_CRIT_RATING_SHORT = "Critical Strike", RESISTANCE2_NAME = "Fire Resistance",
        ITEM_MOD_SPELL_POWER_SHORT = "Spell Power", ITEM_MOD_ATTACK_POWER_SHORT = "Attack Power",
        -- The client's own stat lines (build 70959's).
        TOOLTIP_ITEM_STAT_CRIT_PERCENT_INCREASE = "Equip: Improves your chance to get a critical strike by %1$.1f%%.",
        TOOLTIP_ITEM_STAT_DODGE_PCT_INCREASE = "Equip: Increases your chance to Dodge an attack by %1$.1f%%.",
        ITEM_MOD_DODGE_RATING_SHORT = "Dodge",
        TOOLTIP_ITEM_STAT_MANA_REGEN_INCREASE = "Equip: Restores %1$d Mana per 5 sec.",
        ITEM_MOD_POWER_REGEN0_SHORT = "Mana Per 5 Sec.",
        TOOLTIP_ITEM_STAT_SHADOW_DAMAGE_INCREASE = "Equip: Increases damage done by Shadow spells and effects by up to %1$d.",
        ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = "Shadow Damage",
        ["TOOLTIP_ITEM_STAT_SKILL_TWO-HANDED_SWORDS_INCREASE"] = "Equip: Increased Two-Handed Swords +%1$d.",
        ITEM_MOD_TWOHANDED_SWORDS_SHORT = "Two-Handed Swords Skill",
        TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE = "Equip: Increases healing done by magical spells and effects by up to %1$d.",
        TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE_DAMAGE_INCREASE = "Equip: Increases healing done by up to %1$d "
            .. "and damage done by up to %2$d for all magical spells and effects.",
        ITEM_MOD_SPELL_HEALING_DONE_SHORT = "Spell Healing", ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "Spell Damage",
    }
    for name, text in pairs(strings) do
        _G[name] = text
    end
    local line = ItemStats.LineStat
    eq(line("+6 Spirit"), "SPI", "line stat: an attribute")
    eq(line("-3 Stamina"), "STA", "line stat: a negative one")
    eq(line("+10 Fire Resistance"), "RES_FIRE", "line stat: a resistance by its name")
    eq(line("Durability 59 / 65"), nil, "line stat: not a stat")
    eq(line("(12.6 damage per second)"), nil, "line stat: dps isn't colored")
    local key, effect = line("Equip: Increases your hit by 1%.")
    eq(key, "HIT", "line stat: an Equip: line by its string")
    eq(effect, "Increases your hit by 1%.", "line stat: the effect after Equip:")
    local wand = { ITEM_MOD_SPELL_POWER_SHORT = 2, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15.8 }
    local spell = "Equip: Increases damage and healing done by magical spells and effects by up to 2."
    eq(line(spell, wand), "SP", "line stat: a spell's wording by its number")
    eq(line(spell, nil), nil, "line stat: not without the item's stats")
    eq(line(spell, { ITEM_MOD_SPELL_POWER_SHORT = 2, ITEM_MOD_ATTACK_POWER_SHORT = 2 }), nil,
        "line stat: two stats with the number are left alone")
    eq(line(spell, { ITEM_MOD_SPELL_POWER_SHORT = 2, ITEM_MOD_INTELLECT_SHORT = 2 }), "SP",
        "line stat: an attribute is never an Equip: line's")
    eq(line("Equip: Improves your chance to hit by 1%.", { ITEM_MOD_HIT_RATING_SHORT = 10 }), "HIT",
        "line stat: a rating's percent")
    local short = ItemStats.ShortEffect
    local spellEffect = "Increases damage and healing done by magical spells and effects by up to 2."
    eq(short("SP", spellEffect, wand), "+2 Spell Power", "short effect: a spell's wording")
    eq(short("HIT", "Improves your chance to hit by 1%.", { ITEM_MOD_HIT_RATING_SHORT = 10 }), "+1% Hit",
        "short effect: a percent stays a percent")
    eq(short("HIT", "Increases your hit by 10.", { ITEM_MOD_HIT_RATING_SHORT = 10 }), "+10 Hit",
        "short effect: a rating's points")
    eq(short("SP", spellEffect, nil), nil, "short effect: not without the item's stats")
    eq(short("SP", spellEffect, { ITEM_MOD_SPELL_POWER_SHORT = 5 }), nil,
        "short effect: not when the number isn't the stat's")
    -- A line that is one of the client's own says its stat without the item's stats, so two
    -- stats with the same number (a helm with 2% hit and 2% crit) are told apart.
    local helm = { ITEM_MOD_HIT_RATING_SHORT = 20, ITEM_MOD_CRIT_RATING_SHORT = 28 }
    local crit = "Improves your chance to get a critical strike by 2.0%."
    eq(line("Equip: " .. crit, helm), "CRIT", "stat line: crit beside hit of the same percent")
    eq(short("CRIT", crit, helm), "+2% Critical Strike", "stat line: a whole percent loses its .0")
    eq(short("DODGE", "Increases your chance to Dodge an attack by 1.5%."), "+1.5% Dodge",
        "stat line: a part of a percent stays, and no item stats are needed")
    eq(short("MP5", "Restores 4 Mana per 5 sec."), "+4 Mana Per 5 Sec.", "stat line: mana regen")
    eq(short("SP", "Increases damage done by Shadow spells and effects by up to 14."), "+14 Shadow Damage",
        "stat line: school damage")
    eq(line("Equip: Increased Two-Handed Swords +3."), "SKILL", "stat line: a skill whose key has a hyphen")
    eq(short("SKILL", "Increased Two-Handed Swords +3."), "+3 Two-Handed Swords Skill", "stat line: and its name")
    eq(short("HEAL", "Increases healing done by magical spells and effects by up to 33."), "+33 Spell Healing",
        "stat line: healing alone")
    eq(short("HEAL", "Increases healing done by up to 20 and damage done by up to 7 for all magical spells "
        .. "and effects."), "+20 Spell Healing and +7 Spell Damage", "stat line: healing and damage together")
    eq(line("Equip: Decreases your chance to Dodge an attack by 1.5%."), nil, "stat line: a penalty is left alone")
    eq(ItemStats.LineGroup("CRIT") .. " " .. ItemStats.LineGroup("HEAL") .. " " .. ItemStats.LineGroup("MP5")
        .. " " .. ItemStats.LineGroup("SKILL"), "combat spell regen skill", "line group: the four kinds")
    eq(ItemStats.LineGroup("STR"), nil, "line group: an attribute is no Equip: line's")
    -- Stats only a line needs, and healing with spell damage on one line (build 70959's strings).
    strings.ITEM_MOD_FIRE_DAMAGE_DONE = "Increases fire damage done by up to %s."
    strings.ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = "Fire Damage"
    strings.ITEM_MOD_FISHING_SHORT = "Fishing Skill"
    strings.ITEM_MOD_SPELL_HEALING_DONE_SHORT = "Spell Healing"
    strings.ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "Spell Damage"
    for name, text in pairs(strings) do
        _G[name] = text
    end
    local fire = { ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = 14, ITEM_MOD_SPELL_POWER_SHORT = 9 }
    eq(line("Equip: Increases damage done by Fire spells and effects by up to 14.", fire), "SP_FIRE",
        "line stat: school damage is its school's")
    eq(short("SP_FIRE", "Increases damage done by Fire spells and effects by up to 14.", fire), "+14 Fire Damage",
        "short effect: school damage by its own name")
    local pole = { ITEM_MOD_FISHING_SHORT = 5 }
    eq(line("Equip: Increased Fishing +5.", pole), "SKILL", "line stat: a skill")
    eq(short("SKILL", "Increased Fishing +5.", pole), "+5 Fishing Skill", "short effect: a skill")
    eq(ItemStats.Normalize(fire).SP, 9, "stats: school damage isn't spell power")
    eq(ItemStats.Normalize(fire).SP_FIRE, 14, "stats: school damage is its school's own")
    eq(ItemStats.Normalize({ ITEM_MOD_SPELL_PENETRATION_SHORT = 10 }).SPELLPEN, 10, "stats: spell penetration")
    eq(ItemStats.LineGroup("SP_FIRE") .. " " .. ItemStats.LineGroup("SPELLPEN"), "spell spell",
        "line group: school damage and spell penetration are spell bonuses")
    local both = "Increases healing done by up to 20 and damage done by up to 7 for all magical spells and effects."
    local healer = { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 20, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 7 }
    eq(line("Equip: " .. both, healer), "HEAL", "line stat: healing and damage on one line")
    eq(short("HEAL", both, healer), "+20 Spell Healing and +7 Spell Damage", "short effect: both of them")
    local same = { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 29, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 29 }
    local power = "Increases damage and healing done by magical spells and effects by up to 29."
    eq(line("Equip: " .. power, same), "SP", "line stat: the same healing and damage is spell power")
    eq(short("SP", power, same), "+29 Spell Power", "short effect: and reads as it")
    eq(short("HEAL", "Increases healing done by up to 20 and decreases damage done by up to 7 for all "
        .. "magical spells and effects.", { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 20,
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = -7 }), nil,
        "short effect: a decrease keeps the game's wording")
    for name in pairs(strings) do
        _G[name] = nil
    end
end
eq(select(2, ItemStats.RatingRates()).HIT, "seed", "ratings: the seed without the client")
for _, key in ipairs(ItemStats.ORDER) do
    local known = key == "DPS_OFF" or key == "DPS_RANGED"
    for _, ours in pairs(ItemStats.KEYS) do
        if type(ours) == "table" then
            for _, each in ipairs(ours) do
                known = known or each == key
            end
        else
            known = known or ours == key
        end
    end
    eq(known, true, "stats: ORDER key " .. key .. " comes from a game key")
end
eq(ItemStats.Score({ STR = 5, SP = 5, ARMOR = 34 }, { STR = 1, SP = 2 }), 15, "score: weighted sum")
eq(ItemStats.Score({}, { STR = 1 }), 0, "score: nothing")

-- Plain Attack Power is melee and ranged; Ranged Attack Power is ranged alone.
local power = ItemStats.Normalize({ ITEM_MOD_ATTACK_POWER_SHORT = 40, ITEM_MOD_RANGED_ATTACK_POWER_SHORT = 7 })
eq(power.AP, 40, "normalize: attack power is melee")
eq(power.RAP, 47, "normalize: and ranged, with ranged attack power added")
eq(ItemStats.Score(power, { AP = 0.1, RAP = 0.5 }), 27.5, "score: a hunter's attack power counts both ways")
eq(ItemStats.Slotted({ DPS = 10, STR = 1 }, "INVTYPE_WEAPONOFFHAND").DPS_OFF, 10, "score: off-hand dps")
eq(ItemStats.Slotted({ DPS = 10 }, "INVTYPE_WEAPONOFFHAND").DPS, nil, "score: off-hand dps moved")
eq(ItemStats.Slotted({ DPS = 10 }, "INVTYPE_RANGEDRIGHT").DPS_RANGED, 10, "score: ranged dps")
local plain = { DPS = 10 }
eq(ItemStats.Slotted(plain, "INVTYPE_WEAPON"), plain, "score: main hand dps stays")
local up, percent = ItemStats.Compare(110, 100, 0)
eq(up, true, "compare: better is an upgrade")
near(percent, 10, "compare: by ten percent")
eq(ItemStats.Compare(105, 100, 10), false, "compare: under the threshold")
eq(ItemStats.Compare(100, 100, 0), false, "compare: the same isn't")
up, percent = ItemStats.Compare(5, 0, 0)
eq(up, true, "compare: anything beats an empty slot")
eq(percent, nil, "compare: with no percentage")
eq(ItemStats.Compare(0, 0, 0), false, "compare: nothing doesn't")
up, percent = ItemStats.Compare(0, 0, 0, true)
eq(up, true, "compare: an item no weight prices beats an empty slot")
eq(percent, nil, "compare: an empty slot gives no percentage")
eq(ItemStats.Compare(0, 0, 5, true), true, "compare: the threshold doesn't apply to an empty slot")
eq(ItemStats.Compare(-1, 0, 0, true), false, "compare: a negative score doesn't beat an empty slot")

eq(Equipment.Slots("INVTYPE_FINGER")[2], 12, "slots: second ring")
eq(Equipment.Slots("INVTYPE_ROBE")[1], 5, "slots: a robe is the chest")
eq(Equipment.Slots("INVTYPE_BAG"), nil, "slots: a bag isn't gear")
eq(Equipment.Slots(""), nil, "slots: nothing isn't gear")
game.worn = { [11] = "ring1", [12] = "ring2", [16] = "main", [17] = "off" }
game.cachedItems.off = { 2, "Weapon", "Daggers", "INVTYPE_WEAPON", 0, 2, 15 }
local function wornOf(slot)
    return game.worn[slot]
end
local rivals = Equipment.RuleRivals("INVTYPE_FINGER", wornOf)
eq(#rivals, 2, "rivals: either ring")
eq(rivals[1][1], "ring1", "rivals: the first ring")
eq(rivals[2][1], "ring2", "rivals: the second ring")
rivals = Equipment.RuleRivals("INVTYPE_WEAPON", wornOf)
eq(#rivals, 1, "rivals: a one-hander without dual wield is the main hand")
eq(rivals[1][1], "main", "rivals: the main hand")
game.dualWield = true
rivals = Equipment.RuleRivals("INVTYPE_WEAPON", wornOf)
eq(#rivals, 2, "rivals: dual wielding, either hand")
eq(rivals[2][1], "off", "rivals: the off hand")
game.worn[17] = nil
rivals = Equipment.RuleRivals("INVTYPE_WEAPON", wornOf)
eq(#rivals, 2, "rivals: dual wielding with an empty off hand still offers it")
eq(#rivals[2], 0, "rivals: as an empty alternative")
game.dualWield = false
-- What's worn is read by type: a worn two-hander fills the off hand too.
game.worn[17] = nil
game.cachedItems.great = { 3, "Weapon", "Two-Handed Swords", "INVTYPE_2HWEAPON", 0, 2, 8 }
game.worn[16] = "great"
eq(Equipment.WornType(16), "INVTYPE_2HWEAPON", "worn type: read from the worn item")
eq(Equipment.WornType(17), nil, "worn type: nil for an empty slot")
rivals = Equipment.RuleRivals("INVTYPE_SHIELD", wornOf)
eq(#rivals, 1, "rivals: a shield with a two-hander worn has one alternative")
eq(rivals[1][1], "great", "rivals: the two-hander, not an empty off hand")
game.dualWield = true
rivals = Equipment.RuleRivals("INVTYPE_WEAPON", wornOf)
eq(#rivals, 1, "rivals: dual wielding with a two-hander worn, a one-hander replaces it")
eq(rivals[1][1], "great", "rivals: the two-hander")
game.worn[16] = "main"
game.cachedItems.shield = { 4, "Armor", "Shields", "INVTYPE_SHIELD", 0, 4, 6 }
game.worn[17] = "shield"
rivals = Equipment.RuleRivals("INVTYPE_WEAPON", wornOf)
eq(#rivals, 1, "rivals: dual wielding with a shield worn, a one-hander is the main hand")
game.worn[17] = nil
rivals = Equipment.RuleRivals("INVTYPE_SHIELD", wornOf)
eq(#rivals[1], 0, "rivals: a shield with a one-hander worn takes the empty off hand")
game.dualWield = false
game.worn[17] = "off"
eq(Equipment.IsWorn("main"), true, "worn: by link")
eq(Equipment.IsWorn("other"), false, "worn: not by link")
eq(Equipment.LinkKey("|cnIQ2:|Hitem:6541::::::::19:1482:::1:12734::::::|h[Willow Gloves of Magic]|h|r"),
    "item:6541::::::::19:1482:::1:12734", "link key: the item with its suffix, without the tail")
eq(Equipment.LinkKey("item:6541::::::::19:1482:::1:12734:::::"), "item:6541::::::::19:1482:::1:12734",
    "link key: a bare link reads the same")
eq(Equipment.LinkKey("item:6541") == Equipment.LinkKey("item:6541::::::::19:1482:::1:12734"), false,
    "link key: the base item isn't the suffixed one")
game.worn[10] = "|cnIQ2:|Hitem:6541::::::::19:1482:::1:12734::::::|h[Willow Gloves of Magic]|h|r"
eq(Equipment.IsWorn("item:6541::::::::19:1482:::1:12734:::::"), true, "worn: a tooltip's link to the worn item")
eq(Equipment.IsWorn("item:6541"), false, "worn: not the base item")
eq(Equipment.IsWornGUID("Item-4618-0-4000000081C35317"), false, "worn guid: nothing without the item API")
eq(Equipment.CanDualWield(), false, "dual wield: off")
eq(Equipment.CanUse("item:1", 10), true, "can use: a level 30 can wear level 10 gear")
eq(Equipment.CanUse("item:1", 31), false, "can use: not level 31 gear")
local text = ItemStats.WeightString("Forever++ Frost (Mage)", "MAGE", "Frost",
    { INT = 0.35, SP = 1, SPELLHIT = 10, STA = 0, DPS_RANGED = 1.2 })
eq(text, '( Pawn: v1: "Forever++ Frost (Mage)": Class=Mage, Spec=Frost, Intellect=0.35, SpellPower=1, '
    .. 'SpellHitRating=10, RangedDps=1.2 )', "weight string: written in order, zeros left out")
local parsed, name, unknown = ItemStats.ParseWeightString(text)
eq(parsed and parsed.INT, 0.35, "weight string: read back")
eq(parsed and parsed.DPS_RANGED, 1.2, "weight string: ranged dps read back")
eq(name, "Forever++ Frost (Mage)", "weight string: its name")
eq(#unknown, 0, "weight string: nothing unknown")
parsed, name, unknown = ItemStats.ParseWeightString(' (Pawn:v1:"x": spelldamage = 2, Crit=3, MadeUp=4, Class=Rogue) ')
eq(parsed and parsed.SP, 2, "weight string: an alias and loose spacing")
eq(parsed and parsed.CRIT, 3, "weight string: a short name")
eq(unknown[1], "MadeUp", "weight string: an unknown stat is reported")
eq(ItemStats.ParseWeightString("hello"), nil, "weight string: not one")
eq(select(2, ItemStats.ParseWeightString("hello")), "format", "weight string: says why")
eq(ItemStats.ParseWeightString('( Pawn: v1: "x": )'), nil, "weight string: empty is not one")
local derived = ItemStats.DeriveAttributes({ AP = 0.5, RAP = 0.5, CRIT = 8, DODGE = 10, ARMOR = 0.05,
    HEALTH = 0.12, SPELLCRIT = 7, MANA = 0.02 },
    { AP_STR = 2, AP_AGI = 0, RAP_AGI = 2, CRIT_AGI = 0.05, DODGE_AGI = 0.05, ARMOR_AGI = 2, HEALTH_STA = 10,
        SPELLCRIT_INT = 0.0167, MANA_INT = 15 })
near(derived.STR, 1, "derived: strength from attack power")
near(derived.AGI, 2, "derived: agility from ranged attack power, crit, dodge, and armor")
near(derived.STA, 1.2, "derived: stamina from health")
near(derived.INT, 0.42, "derived: intellect from spell crit and mana, rounded")
derived = ItemStats.DeriveAttributes({ AP = 1 }, { AP_STR = 2 })
near(derived.STR, 2, "derived: strength alone")
eq(derived.AGI, nil, "derived: no agility without its rates")
eq(next(ItemStats.PlayerRates()) ~= nil, true, "rates: the flat armor rule is always there")
eq(ItemStats.PlayerRates().AP_STR, nil, "rates: nothing without the game's functions")
derived = ItemStats.DeriveAttributes({ AP = 0.25, BLOCKVALUE = 0.3 }, { AP_STR = 2, BLOCKVALUE_STR = 0.05 })
near(derived.STR, 0.52, "derived: strength's block value counts, rounded")
do
    -- Tank Damage: threat stats scale, survival stats stay, each rounded to 0.01.
    local tank = { STA = 1, HEALTH = 0.1, DEF = 1.5, DODGE = 8, ARMOR = 0.04, AP = 0.25, HIT = 6, CRIT = 3,
        EXPERTISE = 4, DPS = 2, SP = 0.5, MANA = 0.03 }
    local same = ItemStats.LeanThreat({ STA = 1, AP = 0.25, HIT = 6 }, 1)
    eq(same.AP, 0.25, "lean: 100% changes nothing")
    local up = ItemStats.LeanThreat(tank, 1.5)
    eq(up, tank, "lean: in place")
    near(up.HIT, 9, "lean: hit scales")
    near(up.AP, 0.38, "lean: attack power scales, rounded")
    near(up.MANA, 0.05, "lean: a paladin's mana scales, rounded")
    near(up.DPS, 3, "lean: weapon damage scales")
    eq(up.STA, 1, "lean: stamina stays the scale")
    eq(up.DODGE, 8, "lean: avoidance stays")
    eq(up.ARMOR, 0.04, "lean: armor stays")
    local down = ItemStats.LeanThreat({ CRIT = 3, DEF = 1.5 }, 0.5)
    near(down.CRIT, 1.5, "lean: toward survival halves threat")
    eq(down.DEF, 1.5, "lean: defense stays")
    eq(ItemStats.LeanThreat({ HIT = 6 }, "x").HIT, 6, "lean: a bad factor changes nothing")
    derived = ItemStats.DeriveAttributes(ItemStats.LeanThreat({ AP = 0.25, BLOCKVALUE = 0.4 }, 2),
        { AP_STR = 2, BLOCKVALUE_STR = 0.05 })
    near(derived.STR, 1.02, "lean: strength follows the leaned attack power")
end
do
    -- The character sheet's functions answer 0 to 1 for the player's own points (stub: 25 Agility,
    -- 60 Intellect, 1% crit per 20 Agility, 1% dodge per 20, 1% spell crit per 60 Intellect).
    local saved = { UnitStat, GetCritChanceFromStat, GetDodgeChanceFromAttribute, GetSpellCritChanceFromStat,
        BLOCK_VALUE_PER_STRENGTH }
    local points = { [2] = 25, [4] = 60 }
    UnitStat = function(_, stat)
        return points[stat] or 10, points[stat] or 10
    end
    GetCritChanceFromStat = function(_, value)
        return value / 20 / 100
    end
    GetDodgeChanceFromAttribute = function(...)
        assert(select("#", ...) == 0, "dodge takes no arguments")
        return 25 / 20 / 100
    end
    GetSpellCritChanceFromStat = function(_, value)
        return value / 60 / 100
    end
    BLOCK_VALUE_PER_STRENGTH = 20
    -- ItemStats caches UnitStat at load, so reload it to see the stub.
    T.load("Lib/ItemStats")
    local rates = ns.ItemStats.PlayerRates()
    near(rates.CRIT_AGI, 0.05, "rates: crit per Agility in percent")
    near(rates.DODGE_AGI, 0.05, "rates: dodge per Agility in percent")
    near(rates.SPELLCRIT_INT, 1 / 60, "rates: spell crit per Intellect in percent")
    near(rates.BLOCKVALUE_STR, 0.05, "rates: block value per Strength")
    UnitStat, GetCritChanceFromStat, GetDodgeChanceFromAttribute, GetSpellCritChanceFromStat,
        BLOCK_VALUE_PER_STRENGTH = unpack(saved, 1, 5)
    ns.ItemStats = ItemStats
end
eq(Talents.Tabs(), nil, "talents: nothing without the trait API")

-- ItemStats.Get keeps what it read per link, up to MAX_CACHED links, then starts over: a long look
-- through the auction house mustn't keep every link met for the session.
do
    local reads = 0
    local savedInstant, savedInfo, savedStats = C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetItemStats
    C_Item.GetItemInfoInstant = function()
        return 7, nil, nil, "INVTYPE_HEAD", nil, 4, 2
    end
    C_Item.GetItemInfo = function()
        reads = reads + 1
        return "Hat", nil, nil, 20, 15
    end
    C_Item.GetItemStats = function()
        return {}
    end
    local first = ItemStats.Get("item:7:1")
    eq(first and first.level, 20, "stats cache: an item read")
    ItemStats.Get("item:7:1")
    eq(reads, 1, "stats cache: a link is read once")
    for i = 2, ItemStats.MAX_CACHED do
        ItemStats.Get("item:7:" .. i)
    end
    ItemStats.Get("item:7:1")
    eq(reads, ItemStats.MAX_CACHED, "stats cache: still kept up to the limit")
    ItemStats.Get("item:7:new")
    ItemStats.Get("item:7:1")
    eq(reads, ItemStats.MAX_CACHED + 2, "stats cache: past the limit it starts over")
    C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetItemStats = savedInstant, savedInfo, savedStats
end
