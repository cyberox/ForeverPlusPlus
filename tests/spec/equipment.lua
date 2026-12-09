-- Equipment: what's worn, whether the character can use an item, and what an item would replace,
-- by the slot rules and by the client's own comparison. tests/spec/items.lua has the first checks
-- of the rules (rings, dual wield); these are the rest.
local T = ...
local ns, eq, same, player, game = T.ns, T.eq, T.same, T.player, T.game

-- The client's side, read from tables the checks change. Lib/Equipment.lua and Lib/ItemButtons.lua
-- keep these functions at load, so they're set first and the files loaded again.
local wornIDs = {} -- GetInventoryItemID: slot -> item ID
local usable = {} -- C_PlayerInfo.CanUseItem: item ID -> answer, or "error" to throw
local tooltips = {} -- C_TooltipInfo.GetHyperlink: link -> { lines }
local links = {} -- C_Item.GetItemLinkByGUID: GUID -> link
local places = {} -- C_Item.GetItemLocation: GUID -> "worn", "bag", "error", or anything else as it is
local SECRET = {} -- the one value the test client calls secret, once game.secret is it

GetInventoryItemID = function(_, slot)
    return wornIDs[slot]
end
C_PlayerInfo = {
    CanUseItem = function(itemID)
        if usable[itemID] == "error" then
            error("no such item")
        end
        return usable[itemID]
    end,
}
C_TooltipInfo = {
    GetHyperlink = function(link)
        return tooltips[link]
    end,
}
C_Item.GetItemLinkByGUID = function(guid)
    return links[guid]
end
C_Item.GetItemLocation = function(guid)
    local place = places[guid]
    if place == "error" then
        error("no such item")
    elseif place == "worn" or place == "bag" then
        return { IsEquipmentSlot = function() return place == "worn" end }
    end
    return place
end
ITEM_MIN_LEVEL = "Requires Level %d"
T.load("Lib/ItemButtons")
T.load("Lib/Equipment")
local Equipment = ns.Equipment

local function wornOf(slot)
    return game.worn[slot]
end
-- An item as GetItemInfoInstant answers: ID, type, subtype, equip location, icon, class, subclass.
local function item(id, equipLoc, classID, subclassID)
    return { id, "", "", equipLoc, 0, classID, subclassID }
end
local WEAPON, ARMOR = 2, 4

-- Slots ------------------------------------------------------------------------------------------

same(Equipment.Slots("INVTYPE_WEAPON"), { 16, 17 }, "slots: a one-hander goes in either hand")
same(Equipment.Slots("INVTYPE_2HWEAPON"), { 16 }, "slots: a two-hander is worn in the main hand")
same(Equipment.Slots("INVTYPE_TRINKET"), { 13, 14 }, "slots: two trinkets")
same(Equipment.Slots("INVTYPE_HOLDABLE"), { 17 }, "slots: an off-hand item")
same(Equipment.Slots("INVTYPE_RANGEDRIGHT"), Equipment.Slots("INVTYPE_THROWN"), "slots: guns and thrown share the ranged slot")
eq(Equipment.Slots(nil), nil, "slots: no type")
eq(Equipment.Slots("INVTYPE_BODY"), nil, "slots: a shirt isn't gear")
eq(Equipment.Slots("INVTYPE_AMMO"), nil, "slots: nor ammo")

-- What's worn ------------------------------------------------------------------------------------

game.worn = { [1] = "helm", [19] = "tabard", [20] = "bag" }
eq(Equipment.Worn(1), "helm", "worn: a slot's link")
eq(Equipment.Worn(2), nil, "worn: an empty slot")
game.worn[2] = ""
eq(Equipment.Worn(2), nil, "worn: an empty link is nothing")
game.secret = SECRET
game.worn[2] = SECRET
eq(Equipment.Worn(2), nil, "worn: a secret link is nothing")
eq(Equipment.IsWorn("helm"), true, "worn: found past a slot that can't be read")
game.secret, game.worn[2] = nil, nil
eq(Equipment.IsWorn("tabard"), true, "worn: the tabard slot counts")
eq(Equipment.IsWorn("bag"), false, "worn: a bag slot doesn't")
eq(Equipment.IsWorn(nil), false, "worn: no link")
eq(Equipment.LinkKey(nil), nil, "link key: nothing stays nothing")
eq(Equipment.LinkKey(12), 12, "link key: a number stays as it is")
eq(Equipment.LinkKey("|cffffffff|Hitem:2589:::::|h[Linen Cloth]|h|r"), "item:2589", "link key: only the item")

-- Item keys: the item, enchant, gems, and suffix, empty fields as 0, and nothing after (the level
-- field changes on a level up).
local blade = "|cff1eff00|Hitem:6541:12734::::::5:60:::|h[Blade]|h|r"
eq(Equipment.ItemKey(blade), "6541:12734:0:0:0:0:0", "item key: the item and enchant, the rest as 0")
eq(Equipment.ItemKey("|cff1eff00|Hitem:6541:12734::::::5:59:::|h[Blade]|h|r"), Equipment.ItemKey(blade),
    "item key: the same at another level")
eq(Equipment.ItemKey("item:6256"), "6256:0:0:0:0:0:0", "item key: a short link is filled out")
eq(Equipment.ItemKey("item:1:2:3:4:5:6:7"), "1:2:3:4:5:6:7", "item key: every field kept")
eq(Equipment.ItemKey(nil), nil, "item key: nothing for nothing")
eq(Equipment.ItemKey("Linen Cloth"), nil, "item key: nothing for a name")

-- By GUID: worn when its location is an equipment slot.
places.onMe, places.inBag = "worn", "bag"
eq(Equipment.IsWornGUID("onMe"), true, "worn guid: in an equipment slot")
eq(Equipment.IsWornGUID("inBag"), false, "worn guid: in a bag")
eq(Equipment.IsWornGUID("gone"), false, "worn guid: an item the client doesn't know")
places.broken = "error"
eq(Equipment.IsWornGUID("broken"), false, "worn guid: a client error isn't worn")
places.odd = "somewhere"
eq(Equipment.IsWornGUID("odd"), false, "worn guid: a location that isn't one")
places.bare = {}
eq(Equipment.IsWornGUID("bare"), false, "worn guid: a location that can't say")
eq(Equipment.IsWornGUID(""), false, "worn guid: no GUID")
eq(Equipment.IsWornGUID(nil), false, "worn guid: nil")
game.secret = SECRET
places.hidden = { IsEquipmentSlot = function() return SECRET end }
eq(Equipment.IsWornGUID("hidden"), false, "worn guid: a secret answer isn't worn")
eq(Equipment.IsWornGUID(SECRET), false, "worn guid: a secret GUID")
game.secret = nil

-- The type and weapon kind of what's worn.
game.worn = { [16] = "pole", [17] = "shield" }
game.cachedItems.pole = item(100, "INVTYPE_2HWEAPON", WEAPON, 20)
game.cachedItems.shield = item(101, "INVTYPE_SHIELD", ARMOR, 6)
game.cachedItems[100], game.cachedItems[101] = game.cachedItems.pole, game.cachedItems.shield
wornIDs[16], wornIDs[17] = 100, 101
eq(Equipment.WeaponSubclass(16), Equipment.FISHING_POLE, "weapon kind: a fishing pole")
eq(Equipment.WeaponSubclass(17), nil, "weapon kind: a shield isn't a weapon")
eq(Equipment.WeaponSubclass(18), nil, "weapon kind: an empty slot")
wornIDs[18] = 102 -- worn, but the client hasn't the item's info yet
eq(Equipment.WeaponSubclass(18), nil, "weapon kind: an item not loaded yet")
game.cachedItems.blank = item(103, "", ARMOR, 0)
game.worn[4] = "blank"
eq(Equipment.WornType(4), nil, "worn type: an item with no equip location")
game.worn[5] = "unknown"
eq(Equipment.WornType(5), nil, "worn type: an item not loaded yet")

-- A piece of gear's level and quality ------------------------------------------------------------

local info = {} -- C_Item.GetItemInfo: link -> { quality, item level }, nil while not cached
local detailed = {} -- C_Item.GetDetailedItemLevelInfo: link -> level
C_Item.GetItemInfo = function(link)
    local entry = info[link]
    if entry then
        -- The bind type is the fourteenth value.
        return "name", link, entry[1], entry[2], nil, nil, nil, nil, nil, nil, nil, nil, nil, entry[3]
    end
end
C_Item.GetDetailedItemLevelInfo = function(link)
    return detailed[link]
end
game.cachedItems.helm = item(120, "INVTYPE_HEAD", ARMOR, 2)
game.cachedItems.shirt = item(121, "INVTYPE_BODY", ARMOR, 0)
game.cachedItems.tabard = item(122, "INVTYPE_TABARD", ARMOR, 0)
game.cachedItems.potion = item(123, "", 0, 1)
game.cachedItems.bag = item(124, "INVTYPE_BAG", 1, 0)
info.helm, info.pole, info.shirt = { 3, 45 }, { 1, 10 }, { 1, 1 }
detailed.helm = 47
local level, quality = Equipment.ItemLevel("helm")
eq(level, 47, "item level: the client's detailed level first")
eq(quality, 3, "item level: with the item's quality")
eq((Equipment.ItemLevel("pole")), 10, "item level: the item's own level without a detailed one")
eq(Equipment.ItemLevel("shirt"), false, "item level: none on a shirt")
eq(Equipment.ItemLevel("tabard"), false, "item level: none on a tabard")
eq(Equipment.ItemLevel("potion"), false, "item level: none on what isn't gear")
eq(Equipment.ItemLevel("bag"), false, "item level: none on a bag")
eq(Equipment.ItemLevel("blank"), false, "item level: none on armor with no equip location")
eq(Equipment.ItemLevel("shield"), nil, "item level: nil while the item isn't cached")
eq(Equipment.ItemLevel(nil), false, "item level: no link")
info.shield = { 2, 0 }
eq(Equipment.ItemLevel("shield"), false, "item level: none for a level of 0")

-- Whether an item binds when equipped -----------------------------------------------------------

info.boe, info.bop = { 3, 40, 2 }, { 4, 60, 1 }
local binds, bindQuality = Equipment.BindsOnEquip("boe")
eq(binds, true, "binds on equip: an item that does")
eq(bindQuality, 3, "binds on equip: with the item's quality")
eq(Equipment.BindsOnEquip("bop"), false, "binds on equip: not one that binds when picked up")
eq(Equipment.BindsOnEquip("helm"), false, "binds on equip: not one that never binds")
eq(Equipment.BindsOnEquip("uncached"), nil, "binds on equip: nil while the item isn't cached")
eq(Equipment.BindsOnEquip(nil), false, "binds on equip: no link")

game.dualWield = true
eq(Equipment.CanDualWield(), true, "dual wield: on")
game.secret, game.dualWield = SECRET, SECRET
eq(Equipment.CanDualWield(), false, "dual wield: a secret answer is no")
game.secret, game.dualWield = nil, false

-- Whether the character can use an item --------------------------------------------------------------

player.level = 30
game.cachedItems["item:5"] = 5
eq(Equipment.CanUse("item:5", 30), true, "can use: gear of the character's own level")
eq(Equipment.CanUse("item:5", 0), true, "can use: no level requirement")
eq(Equipment.CanUse("item:5", nil), true, "can use: a level requirement not known")
eq(Equipment.CanUse("item:5", 31, 1), true, "can use: one level ahead, with one allowed")
eq(Equipment.CanUse("item:5", 32, 1), false, "can use: two levels ahead, with one allowed")
eq(Equipment.CanUse("item:5", 31, 0), false, "can use: none allowed ahead")
eq(Equipment.CanUse("item:nothing", 10), true, "can use: an item the client can't name is usable")

-- The client's own check, for class and proficiency.
usable[5] = false
eq(Equipment.CanUse("item:5", 10), false, "can use: the client says no")
eq(Equipment.CanUse("item:5"), false, "can use: and without a level requirement")
usable[5] = true
eq(Equipment.CanUse("item:5", 10), true, "can use: the client says yes")
usable[5] = "error"
eq(Equipment.CanUse("item:5", 10), true, "can use: a client error doesn't hide gear")
game.secret = SECRET
usable[5] = SECRET
eq(Equipment.CanUse("item:5", 10), true, "can use: nor a secret answer")
-- A level that can't be read is no reason to say no.
player.level = SECRET
usable[5] = true
eq(Equipment.CanUse("item:5", 60), true, "can use: a secret level skips the level check")
usable[5] = false
eq(Equipment.CanUse("item:5", 60), false, "can use: and the client's no still counts")
game.secret, player.level = nil, 30

-- Gear to grow into: the client says no to all of it for the level alone, so the tooltip's red
-- lines say whether anything else stops the character.
local RED, WHITE = { r = 1, g = 0.125, b = 0.125 }, { r = 1, g = 1, b = 1 }
local function tooltip(...)
    return { lines = { { leftText = "Mail Chest", leftColor = WHITE }, ... } }
end
local level31 = { leftText = "Requires Level 31", leftColor = RED }
usable[5] = false
eq(Equipment.CanUse("item:5", 31, 5), false, "can use: ahead, tooltip not loaded yet")
tooltips["item:5"] = tooltip({ leftText = "Mail", leftColor = WHITE }, level31)
eq(Equipment.CanUse("item:5", 31, 5), true, "can use: ahead, and only the level is red")
tooltips["item:5"] = tooltip({ leftText = "Classes: Paladin", leftColor = RED }, level31)
eq(Equipment.CanUse("item:5", 31, 5), false, "can use: ahead, but the class line is red too")
tooltips["item:5"] = tooltip({ leftText = "Chest", leftColor = WHITE, rightText = "Plate", rightColor = RED }, level31)
eq(Equipment.CanUse("item:5", 31, 5), false, "can use: ahead, but the armor type on the right is red")
tooltips["item:5"] = tooltip({ leftText = "Requires Level 40", leftColor = RED })
eq(Equipment.CanUse("item:5", 31, 5), false, "can use: a red level line for another level counts")

-- Use: effects -----------------------------------------------------------------------------------
ITEM_SPELL_TRIGGER_ONUSE = "Use:"
local itemSpells = {} -- C_Item.GetItemSpell: link -> spell name
C_Item.GetItemSpell = function(link)
    return itemSpells[link]
end
local function trinket(...)
    return { lines = { { leftText = "Trinket" }, ... } }
end
tooltips["item:20"] = trinket({ leftText = "Use: Increases your attack power by 260 for 20 sec." })
eq(Equipment.HasUse("item:20"), true, "has use: a Use: line")
tooltips["item:21"] = trinket({ leftText = "Equip: Increases mount speed by 3%." })
itemSpells["item:21"] = "Increased Mount Speed"
eq(Equipment.HasUse("item:21"), false, "has use: an Equip: spell alone is no Use:")
tooltips["item:22"] = trinket({ leftText = "Equip: Chance on hit to gain an extra attack." }, { leftText = "" })
eq(Equipment.HasUse("item:22"), false, "has use: nor a chance on hit")
eq(Equipment.HasUse("item:23"), nil, "has use: no tooltip and no spell can't say")
itemSpells["item:23"] = "Gnome Fire"
eq(Equipment.HasUse("item:23"), true, "has use: no tooltip yet, but a spell")
game.secret = SECRET
tooltips["item:24"] = trinket({ leftText = SECRET })
eq(Equipment.HasUse("item:24"), false, "has use: a secret line isn't read")
game.secret = nil
eq(Equipment.HasUse(nil), false, "has use: no item")
tooltips["item:5"] = { lines = { { leftText = "Mail Chest", leftColor = RED }, level31 } }
eq(Equipment.CanUse("item:5", 31, 5), true, "can use: the name's own color isn't a reason")
tooltips["item:5"] = { lines = {} }
eq(Equipment.CanUse("item:5", 31, 5), false, "can use: an empty tooltip isn't an answer")
-- At the character's level the client's no is about something else, whatever the tooltip shows.
tooltips["item:5"] = tooltip(level31)
eq(Equipment.CanUse("item:5", 30, 5), false, "can use: not ahead, the client's no stands")
usable[5], tooltips["item:5"] = nil, nil

-- An item whose data isn't loaded yet (the bank's, the first time it opens) has no tooltip to
-- read, whatever lines the client hands back meanwhile, and is asked for so its data comes.
local TooltipLines = ns.ItemButtons.TooltipLines
local loaded, requested = {}, {}
C_Item.IsItemDataCachedByID = function(itemID)
    return loaded[itemID] or false
end
C_Item.RequestLoadItemDataByID = function(itemID)
    requested[itemID] = true
end
tooltips["item:5"] = tooltip({ leftText = "Classes: Paladin", leftColor = RED })
eq(TooltipLines("item:5"), nil, "tooltip lines: an item not loaded has none")
eq(requested[5], true, "tooltip lines: and it's asked for")
loaded[5] = true
eq(#(TooltipLines("item:5") or {}), 2, "tooltip lines: once loaded, its lines")
RETRIEVING_ITEM_INFO = "Retrieving item information"
tooltips["item:5"] = { lines = { { leftText = RETRIEVING_ITEM_INFO, leftColor = RED } } }
eq(TooltipLines("item:5"), nil, "tooltip lines: still retrieving is none")
eq(TooltipLines("item:nothing"), nil, "tooltip lines: an item the client can't name has none")
C_Item.IsItemDataCachedByID, C_Item.RequestLoadItemDataByID, RETRIEVING_ITEM_INFO = nil, nil, nil
tooltips["item:5"] = nil

-- The slot rules -------------------------------------------------------------------------------------

game.cachedItems.sword = item(110, "INVTYPE_WEAPON", WEAPON, 7)
game.cachedItems.mainOnly = item(111, "INVTYPE_WEAPONMAINHAND", WEAPON, 7)
game.cachedItems.offBlade = item(112, "INVTYPE_WEAPONOFFHAND", WEAPON, 15)
game.cachedItems.orb = item(113, "INVTYPE_HOLDABLE", ARMOR, 0)
game.cachedItems.great = item(114, "INVTYPE_2HWEAPON", WEAPON, 8)

game.worn = { [13] = "trinket1", [14] = "trinket2", [16] = "sword", [17] = "shield", [18] = "bow" }
same(Equipment.RuleRivals("INVTYPE_TRINKET", wornOf), { { "trinket1" }, { "trinket2" } }, "rules: either trinket")
game.worn[14] = nil
same(Equipment.RuleRivals("INVTYPE_TRINKET", wornOf), { { "trinket1" }, {} }, "rules: a trinket, or the empty slot")
same(Equipment.RuleRivals("INVTYPE_RANGED", wornOf), { { "bow" } }, "rules: a bow against the ranged slot")
same(Equipment.RuleRivals("INVTYPE_THROWN", wornOf), { { "bow" } }, "rules: thrown against the same slot")
same(Equipment.RuleRivals("INVTYPE_ROBE", wornOf), { {} }, "rules: a robe against an empty chest")

-- A two-hander replaces both hands, whatever they hold.
same(Equipment.RuleRivals("INVTYPE_2HWEAPON", wornOf), { { "sword", "shield" } }, "rules: a two-hander against both hands")
game.worn[17] = nil
same(Equipment.RuleRivals("INVTYPE_2HWEAPON", wornOf), { { "sword" } }, "rules: a two-hander against a lone main hand")
game.worn[16], game.worn[17] = nil, "orb"
same(Equipment.RuleRivals("INVTYPE_2HWEAPON", wornOf), { { "orb" } }, "rules: a two-hander against a lone off hand")
game.worn[17] = nil
same(Equipment.RuleRivals("INVTYPE_2HWEAPON", wornOf), { {} }, "rules: a two-hander with both hands empty")
game.worn[16] = "great"
same(Equipment.RuleRivals("INVTYPE_2HWEAPON", wornOf), { { "great" } }, "rules: a two-hander against a two-hander")

-- Hand items that have only one hand to go in.
game.worn[16], game.worn[17] = "sword", "shield"
game.dualWield = true
same(Equipment.RuleRivals("INVTYPE_WEAPONMAINHAND", wornOf), { { "sword" } },
    "rules: a main-hand weapon is never the off hand, dual wielding or not")
same(Equipment.RuleRivals("INVTYPE_WEAPONOFFHAND", wornOf), { { "shield" } }, "rules: an off-hand weapon against the off hand")
same(Equipment.RuleRivals("INVTYPE_HOLDABLE", wornOf), { { "shield" } }, "rules: an off-hand item against the off hand")
game.worn[16], game.worn[17] = "great", nil
same(Equipment.RuleRivals("INVTYPE_HOLDABLE", wornOf), { { "great" } }, "rules: an off-hand item takes a two-hander off")
same(Equipment.RuleRivals("INVTYPE_WEAPONOFFHAND", wornOf), { { "great" } }, "rules: so does an off-hand weapon")
same(Equipment.RuleRivals("INVTYPE_WEAPONMAINHAND", wornOf), { { "great" } }, "rules: and a main-hand weapon")

-- A one-hander dual wielding: either hand only while the off hand holds a weapon or nothing.
game.worn[16], game.worn[17] = "sword", "offBlade"
same(Equipment.RuleRivals("INVTYPE_WEAPON", wornOf), { { "sword" }, { "offBlade" } },
    "rules: dual wielding against an off-hand weapon, either hand")
game.worn[17] = "orb"
same(Equipment.RuleRivals("INVTYPE_WEAPON", wornOf), { { "sword" } },
    "rules: dual wielding with an off-hand item held, the main hand only")
game.worn[16], game.worn[17] = nil, nil
same(Equipment.RuleRivals("INVTYPE_WEAPON", wornOf), { {}, {} }, "rules: dual wielding with both hands empty")
game.dualWield = false
same(Equipment.RuleRivals("INVTYPE_WEAPON", wornOf), { {} }, "rules: one empty hand without dual wield")
game.worn[17] = "offBlade" -- left there from before the talent was dropped
same(Equipment.RuleRivals("INVTYPE_WEAPON", wornOf), { {} }, "rules: without dual wield the off hand isn't offered")

-- How weights fight: block means a shield, an off-hand weapon's damage means dual wielding.
eq(Equipment.HandStyle({ STA = 1, BLOCK = 3, BLOCKVALUE = 0.3, DPS = 2 }), "shield", "style: Protection's weights hold a shield")
eq(Equipment.HandStyle({ BLOCKVALUE = 0.35 }), "shield", "style: block value alone is a shield")
eq(Equipment.HandStyle({ STR = 1, DPS = 7, DPS_OFF = 4.5 }), "dual", "style: Fury's weights dual wield")
eq(Equipment.HandStyle({ STR = 1, DPS = 8, DPS_OFF = 0 }), nil, "style: Arms says neither")
eq(Equipment.HandStyle({ SP = 1, INT = 0.35 }), nil, "style: a caster says neither")
eq(Equipment.HandStyle({ BLOCK = 1, DPS_OFF = 1 }), nil, "style: both is neither")
eq(Equipment.HandStyle({ BLOCK = -1 }), nil, "style: a negative weight prices nothing")
eq(Equipment.HandStyle(nil), nil, "style: no weights")

-- Which slots a hand item may replace, by the style and what the hands hold (pure).
local HandSlots = Equipment.HandSlots
local ONE, TWO, MAIN, OFFW = "INVTYPE_WEAPON", "INVTYPE_2HWEAPON", "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND"
local SHIELD, FRILL = "INVTYPE_SHIELD", "INVTYPE_HOLDABLE"
eq(HandSlots("INVTYPE_HEAD", "shield", ONE, SHIELD, true), nil, "hands: not a hand item")
-- Protection Warrior, a one-hander and a shield, able to dual wield.
same(HandSlots(ONE, "shield", ONE, SHIELD, true), { { 16 } }, "hands: protection, a one-hander is the main hand's")
same(HandSlots(TWO, "shield", ONE, SHIELD, true), {}, "hands: protection, never a two-hander for weapon and shield")
same(HandSlots(SHIELD, "shield", ONE, SHIELD, true), { { 17 } }, "hands: protection, a shield against the shield")
same(HandSlots(OFFW, "shield", ONE, SHIELD, true), {}, "hands: protection, never an off-hand weapon for the shield")
same(HandSlots(FRILL, "shield", ONE, SHIELD, true), {}, "hands: protection, never a frill for the shield")
same(HandSlots(MAIN, "shield", ONE, SHIELD, true), { { 16 } }, "hands: protection, a main-hand weapon")
-- With the shield off for a moment, still a shield user.
same(HandSlots(ONE, "shield", ONE, nil, true), { { 16 } }, "hands: protection without its shield, still the main hand")
same(HandSlots(TWO, "shield", ONE, nil, true), {}, "hands: and still no two-hander")
same(HandSlots(SHIELD, "shield", ONE, nil, true), { { 17 } }, "hands: a shield for the empty off hand")
-- Holding what another style would: like for like.
same(HandSlots(ONE, "shield", ONE, OFFW, true), { { 16 }, { 17 } }, "hands: protection dual wielding now, either hand")
same(HandSlots(TWO, "shield", TWO, nil, true), { { 16, 17 } }, "hands: protection with a two-hander, against it")
same(HandSlots(SHIELD, "shield", TWO, nil, true), { { 16 } }, "hands: a shield takes the two-hander off")
same(HandSlots(FRILL, "shield", TWO, nil, true), {}, "hands: a frill doesn't")
-- Fury dual wielding.
same(HandSlots(SHIELD, "dual", ONE, OFFW, true), {}, "hands: fury, never a shield for the off-hand weapon")
same(HandSlots(SHIELD, "dual", ONE, nil, true), {}, "hands: fury, nor for an empty off hand")
same(HandSlots(SHIELD, "dual", ONE, SHIELD, true), { { 17 } }, "hands: fury holding a shield, a better one")
same(HandSlots(ONE, "dual", ONE, OFFW, true), { { 16 }, { 17 } }, "hands: fury, a one-hander for either hand")
same(HandSlots(ONE, "dual", ONE, SHIELD, true), { { 16 }, { 17 } }, "hands: fury, a second weapon for the shield")
same(HandSlots(TWO, "dual", ONE, OFFW, true), { { 16, 17 } }, "hands: fury, a two-hander against both")
-- Fury before Dual Wield: no style, what's worn decides.
same(HandSlots(SHIELD, "dual", ONE, nil, false), { { 17 } }, "hands: fury unable to dual wield may hold a shield")
same(HandSlots(ONE, "dual", ONE, nil, false), { { 16 } }, "hands: and a one-hander is the main hand's")
-- Arms with a two-hander: a one-hander replaces it (with a bag partner, by the client).
same(HandSlots(ONE, nil, TWO, nil, true), { { 16 } }, "hands: arms, a one-hander against the two-hander")
same(HandSlots(TWO, nil, TWO, nil, true), { { 16, 17 } }, "hands: arms, a two-hander against the two-hander")
same(HandSlots(ONE, nil, ONE, SHIELD, true), { { 16 } }, "hands: arms with a shield, the main hand only")
same(HandSlots(ONE, nil, ONE, OFFW, true), { { 16 }, { 17 } }, "hands: arms dual wielding, either hand")
-- A caster with an off-hand frill.
same(HandSlots(ONE, nil, ONE, FRILL, false), { { 16 } }, "hands: a caster's one-hander is the main hand's")
same(HandSlots(FRILL, nil, ONE, FRILL, false), { { 17 } }, "hands: a frill against the frill")
same(HandSlots(SHIELD, nil, ONE, FRILL, false), { { 17 } }, "hands: a shaman may switch the frill for a shield")
same(HandSlots(TWO, nil, ONE, FRILL, false), { { 16, 17 } }, "hands: a staff against weapon and frill")

-- The rules read what's worn only through the function they're given.
local asked = {}
Equipment.RuleRivals("INVTYPE_FINGER", function(slot)
    asked[#asked + 1] = slot
    return "ring" .. slot
end)
same(asked, { 11, 12 }, "rules: each ring slot is asked for once")

-- The client's own comparison ------------------------------------------------------------------------

local comparison, comparedWith -- what C_TooltipComparison answers, and the link it was asked about
C_TooltipComparison = {
    GetItemComparisonInfo = function(compared)
        comparedWith = compared.hyperlink
        if comparison == "error" then
            error("not an item")
        end
        return comparison
    end,
}
links.g1, links.g2, links.gMain, links.gOff, links.gBag = "ring1", "ring2", "sword", "shield", "bagSword"

-- Rings: the one under "Equipped", and the other it cycles to.
game.worn = { [11] = "ring1", [12] = "ring2", [16] = "sword", [17] = "shield" }
comparison = { method = 0, item = { guid = "g1" }, additionalItems = { { guid = "g2" } } }
local rivals, partners = Equipment.Rivals("newRing", "INVTYPE_FINGER")
same(rivals, { { "ring1" }, { "ring2" } }, "client: either ring")
eq(partners, nil, "client: nothing worn with it")
eq(comparedWith, "newRing", "client: asked about the item's link")

-- The client compares with what's worn, so a free slot the item could take is offered too.
game.worn[12] = nil
comparison = { method = 0, item = { guid = "g1" }, additionalItems = {} }
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), { { "ring1" }, {} }, "client: a ring, or the empty second slot")
game.worn[11] = nil
comparison = { method = 0 }
rivals = Equipment.Rivals("newRing", "INVTYPE_FINGER")
local allEmpty = #rivals >= 1
for _, alternative in ipairs(rivals) do
    allEmpty = allEmpty and #alternative == 0
end
eq(allEmpty, true, "client: with no ring worn every alternative is an empty slot")
game.worn[11], game.worn[12] = "ring1", "ring2"

-- One slot, filled: only what's there.
game.worn[1], links.gHelm = "helm", "helm"
comparison = { method = 0, item = { guid = "gHelm" } }
same(Equipment.Rivals("newHelm", "INVTYPE_HEAD"), { { "helm" } }, "client: a helm against the helm")
-- An item the client names but can't link reads as nothing worn there.
comparison = { method = 0, item = { guid = "gUnknown" } }
same(Equipment.Rivals("newHelm", "INVTYPE_HEAD"), { {} }, "client: a worn item it can't link")

-- A two-hander: the pair it would replace, as one alternative. Hand items follow the rules,
-- whatever the client pairs.
comparison = { method = 1, item = { guid = "gMain" }, additionalItems = { { guid = "gOff" } } }
rivals, partners = Equipment.Rivals("newGreat", "INVTYPE_2HWEAPON")
same(rivals, { { "sword", "shield" } }, "client: a two-hander against both hands")
eq(partners, nil, "client: and nothing worn with it")
game.worn[17] = nil
comparison = { method = 1, item = { guid = "gMain" } }
same(Equipment.Rivals("newGreat", "INVTYPE_2HWEAPON"), { { "sword" } }, "client: a two-hander against a lone main hand")
game.worn[16], game.worn[17] = nil, "shield"
comparison = { method = 1, additionalItems = { { guid = "gOff" } } }
same(Equipment.Rivals("newGreat", "INVTYPE_2HWEAPON"), { { "shield" } }, "client: a two-hander against a lone off hand")
game.worn[16] = "sword"

-- The client compares a one-hander with both hands whenever the character can dual wield, the
-- shield too: the rules decide, so a weapon never pushes out a shield.
game.dualWield = true
comparison = { method = 0, item = { guid = "gMain" }, additionalItems = { { guid = "gOff" } } }
same(Equipment.Rivals("newSword", "INVTYPE_WEAPON"), { { "sword" } },
    "client: a one-hander against sword and shield is the main hand's, whatever the client pairs")
same(Equipment.Rivals("newSword", "INVTYPE_WEAPON", "shield"), { { "sword" } }, "client: the same for a shield user")
same(Equipment.Rivals("newSword", "INVTYPE_WEAPON", "dual"), { { "sword" }, { "shield" } },
    "client: Fury may put a second weapon in place of the shield")
comparison = { method = 1, item = { guid = "gMain" }, additionalItems = { { guid = "gOff" } } }
same(Equipment.Rivals("newGreat", "INVTYPE_2HWEAPON", "shield"), {},
    "client: no two-hander for a shield user's weapon and shield")
comparison = { method = 0, item = { guid = "gOff" } }
same(Equipment.Rivals("newShield", "INVTYPE_SHIELD", "shield"), { { "shield" } }, "client: a shield against the shield")
same(Equipment.Rivals("newShield", "INVTYPE_SHIELD", "dual"), { { "shield" } },
    "client: Fury holding a shield may get a better one")
game.worn[17] = "offBlade"
same(Equipment.Rivals("newShield", "INVTYPE_SHIELD", "dual"), {}, "client: but never one for its off-hand weapon")
game.worn[17], game.dualWield = "shield", false

-- A shield against a worn two-hander: the client pairs it with a main hand from the bags. Those
-- are worn with it, not rivals.
game.worn[16], game.worn[17], links.gGreat = "great", nil, "great"
comparison = { method = 2, item = { guid = "gGreat" },
    additionalItems = { { guid = "gBag" }, { hyperlink = "bagMace" }, {}, { guid = "gUnknown" } } }
rivals, partners = Equipment.Rivals("newShield", "INVTYPE_SHIELD")
same(rivals, { { "great" } }, "client: a shield against the two-hander alone")
same(partners, { "bagSword", "bagMace" }, "client: the bag items it could be worn with, by GUID or link")
comparison.method = 3
rivals, partners = Equipment.Rivals("newSword", "INVTYPE_WEAPON")
same(rivals, { { "great" } }, "client: a one-hander against the two-hander")
same(partners, { "bagSword", "bagMace" }, "client: with an off hand from the bags")
comparison.additionalItems = nil
rivals, partners = Equipment.Rivals("newSword", "INVTYPE_WEAPON")
same(partners, {}, "client: nothing in the bags to wear with it")

-- A one-hander dual wielding with a free off hand: the main hand, or the free hand.
game.worn[16], game.worn[17], game.dualWield = "sword", nil, true
comparison = { method = 0, item = { guid = "gMain" } }
same(Equipment.Rivals("newSword", "INVTYPE_WEAPON"), { { "sword" }, {} }, "client: dual wielding, the free off hand is offered")
game.dualWield = false
same(Equipment.Rivals("newSword", "INVTYPE_WEAPON"), { { "sword" } }, "client: not without dual wield")

-- The client's own numbers for its methods are used when it has them.
Enum.TooltipComparisonMethod = { Single = 10, WithBothHands = 11, WithBagMainHandItem = 12, WithBagOffHandItem = 13 }
game.worn[17] = "shield"
comparison = { method = 11, item = { guid = "gMain" }, additionalItems = { { guid = "gOff" } } }
same(Equipment.Rivals("newGreat", "INVTYPE_2HWEAPON"), { { "sword", "shield" } }, "client: both hands by the client's number")
comparison = { method = 11, item = { guid = "g1" }, additionalItems = { { guid = "g2" } } }
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), { { "ring1", "ring2" } }, "client: the client's both-hands number")
comparison.method = 1 -- not that method on this client
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), { { "ring1" }, { "ring2" } },
    "client: another number is an ordinary comparison")
comparison = { method = 13, item = { guid = "gMain" }, additionalItems = { { guid = "gBag" } } }
rivals, partners = Equipment.Rivals("newSword", "INVTYPE_WEAPON")
same(partners, { "bagSword" }, "client: bag partners by the client's number")
Enum.TooltipComparisonMethod = nil

-- A secret method reads as an ordinary comparison.
game.secret = SECRET
comparison = { method = SECRET, item = { guid = "g1" }, additionalItems = { { guid = "g2" } } }
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), { { "ring1" }, { "ring2" } }, "client: a secret method")

-- When the client doesn't answer, the rules do.
local byRules = { { "ring1" }, { "ring2" } }
comparison = SECRET
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), byRules, "fallback: a secret answer")
game.secret = nil
comparison = nil
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), byRules, "fallback: no answer")
comparison = "error"
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), byRules, "fallback: a client error")
comparison = 5
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), byRules, "fallback: an answer that isn't a table")
C_TooltipComparison = {}
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), byRules, "fallback: a client without the call")
C_TooltipComparison = nil
same(Equipment.Rivals("newRing", "INVTYPE_FINGER"), byRules, "fallback: a client without the comparison API")
same(Equipment.Rivals("tabard", "INVTYPE_TABARD"), {}, "fallback: nothing for what isn't gear")

-- Swap --------------------------------------------------------------------------------------------
-- The cursor as the client keeps it: the bag item is picked up, then the inventory slot's pick up
-- swaps it in and empties the cursor, unless the client refuses and leaves it held.
local cursor, refuse, cleared = nil, false, 0
C_Container = {
    PickupContainerItem = function(bag, slot)
        cursor = bag .. ":" .. slot
    end,
}
CursorHasItem = function()
    return cursor ~= nil
end
ClearCursor = function()
    cursor = nil
    cleared = cleared + 1
end
PickupInventoryItem = function()
    if not refuse then
        cursor = nil
    end
end
IsInventoryItemLocked = function()
    return false
end
C_PaperDollInfo = nil
T.load("Lib/Equipment")
Equipment = ns.Equipment

eq(Equipment.Swap(0, 1, 13), true, "swap: the client takes it")
eq(cleared, 0, "swap: nothing left on the cursor to clear")
refuse = true
eq(Equipment.Swap(0, 1, 13), false, "swap: refused, the item still held is no swap")
eq(cursor, nil, "swap: a refused swap leaves the cursor empty")

-- Armor types ------------------------------------------------------------------------------------

local CLOTH, LEATHER, MAIL, PLATE = 1, 2, 3, 4
eq(Equipment.ArmorType("INVTYPE_CHEST", ARMOR, LEATHER), LEATHER, "armor type: a leather chest")
eq(Equipment.ArmorType("INVTYPE_ROBE", ARMOR, CLOTH), CLOTH, "armor type: a robe is a chest")
eq(Equipment.ArmorType("INVTYPE_WRIST", ARMOR, PLATE), PLATE, "armor type: plate bracers")
eq(Equipment.ArmorType("INVTYPE_CLOAK", ARMOR, CLOTH), nil, "armor type: a cloak is cloth for everyone")
eq(Equipment.ArmorType("INVTYPE_FINGER", ARMOR, 0), nil, "armor type: a ring has none")
eq(Equipment.ArmorType("INVTYPE_SHIELD", ARMOR, 6), nil, "armor type: a shield has none")
eq(Equipment.ArmorType("INVTYPE_HEAD", ARMOR, 0), nil, "armor type: a Miscellaneous hat has none")
eq(Equipment.ArmorType("INVTYPE_WEAPON", WEAPON, 2), nil, "armor type: a weapon has none")
eq(Equipment.ArmorType(nil, ARMOR, LEATHER), nil, "armor type: no slot")

-- The proficiencies a character knows, by spell: Cloth 9078, Leather 9077, Mail 8737, Plate 750.
local function knowing(...)
    local set = {}
    for _, id in ipairs({ ... }) do
        set[id] = true
    end
    return function(id)
        return set[id] == true
    end
end
eq(Equipment.HeaviestArmor(knowing(9078)), CLOTH, "heaviest: a Mage wears cloth")
eq(Equipment.HeaviestArmor(knowing(9078, 9077)), LEATHER, "heaviest: a Rogue, or a Hunter before 40")
eq(Equipment.HeaviestArmor(knowing(9078, 9077, 8737)), MAIL, "heaviest: a Warrior before 40")
eq(Equipment.HeaviestArmor(knowing(9078, 9077, 8737, 750)), PLATE, "heaviest: a Warrior who learned Plate Mail")
eq(Equipment.HeaviestArmor(knowing()), nil, "heaviest: nothing known means the client can't say")

-- The client's answer: the spell book's, or IsPlayerSpell's for a passive it leaves out.
local book, playerSpells = {}, {}
C_SpellBook = { IsSpellKnown = function(id) return book[id] end }
IsPlayerSpell = function(id) return playerSpells[id] end
book[9078], book[9077] = true, true
eq(Equipment.HeaviestArmor(), LEATHER, "heaviest: by the spell book")
playerSpells[8737] = true
eq(Equipment.HeaviestArmor(), MAIL, "heaviest: IsPlayerSpell counts too")
C_SpellBook.IsSpellKnown = function() error("no spell book") end
eq(Equipment.HeaviestArmor(), MAIL, "heaviest: a spell book that errors leaves IsPlayerSpell")
C_SpellBook, IsPlayerSpell = nil, nil
eq(Equipment.HeaviestArmor(), nil, "heaviest: no client answer")

eq(Equipment.IsLighterArmor("INVTYPE_LEGS", ARMOR, LEATHER, MAIL), true, "lighter: leather legs for a Warrior")
eq(Equipment.IsLighterArmor("INVTYPE_LEGS", ARMOR, MAIL, MAIL), false, "lighter: mail legs for a Warrior")
eq(Equipment.IsLighterArmor("INVTYPE_LEGS", ARMOR, MAIL, PLATE), true, "lighter: mail after Plate Mail")
eq(Equipment.IsLighterArmor("INVTYPE_CLOAK", ARMOR, CLOTH, PLATE), false, "lighter: never a cloak")
eq(Equipment.IsLighterArmor("INVTYPE_FINGER", ARMOR, 0, PLATE), false, "lighter: never a ring")
eq(Equipment.IsLighterArmor("INVTYPE_LEGS", ARMOR, LEATHER, nil), false, "lighter: nothing when the heaviest is unknown")

-- Equipment sets: listed by name, and put on by name unless worn already.
C_EquipmentSet = nil
eq(Equipment.HasSets(), false, "sets: none without the client's API")
same(Equipment.Sets(), {}, "sets: an empty list then")
eq(Equipment.UseSet("Tank"), nil, "sets: and nothing to put on")
local used = {}
C_EquipmentSet = {
    GetEquipmentSetIDs = function() return { 0, 3 } end,
    GetEquipmentSetInfo = function(id)
        if id == 0 then
            return "Tank", 132341, 0, true
        end
        return "Cat", 132115, 3, false
    end,
    UseEquipmentSet = function(id) used[#used + 1] = id end,
}
eq(Equipment.HasSets(), true, "sets: with the client's API")
same(Equipment.Sets(), {
    { id = 0, name = "Tank", icon = 132341, worn = true },
    { id = 3, name = "Cat", icon = 132115, worn = false },
}, "sets: each with its name and whether it's worn")
eq(Equipment.UseSet("Cat"), true, "sets: a set is put on by name")
same(used, { 3 }, "sets: by its ID")
eq(Equipment.UseSet("Tank"), false, "sets: a worn set is left alone")
eq(Equipment.UseSet("Heal"), nil, "sets: no set of that name")
eq(#used, 1, "sets: nothing else was put on")
C_EquipmentSet = nil

-- Items in equipment sets: GetItemLocations' numbers read as places, as Blizzard's
-- EquipmentManager_GetLocationData reads them (PLAYER 0x100000, BAGS 0x200000, BANK 0x400000, the
-- bag shifted 8 bits, a bank tab's bag after the character's own).
local PLAYER, BAGS, BANK = 0x100000, 0x200000, 0x400000
eq(Equipment.UnpackLocation(-1, 5), nil, "set places: an item not found is no place")
eq(Equipment.UnpackLocation(0, 5), nil, "set places: nor an emptied slot")
eq(Equipment.UnpackLocation(1, 5), nil, "set places: nor an ignored one")
eq(Equipment.UnpackLocation("x", 5), nil, "set places: nor anything but a number")
same(Equipment.UnpackLocation(PLAYER + 16, 5), { worn = true, bank = false, slot = 16 },
    "set places: a worn item is its inventory slot")
same(Equipment.UnpackLocation(PLAYER + BAGS + 2 * 256 + 7, 5), { worn = false, bank = false, bag = 2, slot = 7 },
    "set places: a bag item is its bag and slot")
same(Equipment.UnpackLocation(PLAYER + BAGS + 0 * 256 + 1, 5), { worn = false, bank = false, bag = 0, slot = 1 },
    "set places: the backpack is bag 0")
same(Equipment.UnpackLocation(BANK + BAGS + 1 * 256 + 12, 5), { worn = false, bank = true, bag = 6, slot = 12 },
    "set places: a bank tab's bag comes after the character's bags")
same(Equipment.UnpackLocation(BANK + 30, 5), { worn = false, bank = true, slot = 30 },
    "set places: a bank slot with no bag has no bag either")
same(Equipment.SetSlots({
    { [1] = PLAYER + 1, [5] = PLAYER + BAGS + 3 * 256 + 4, [6] = -1, [7] = 0 },
    { [16] = PLAYER + BAGS + 3 * 256 + 9, [17] = BANK + BAGS + 2 * 256 + 1 },
    {},
}, 5), { [3] = { [4] = true, [9] = true }, [7] = { [1] = true } },
    "set slots: every set's bag and bank items, by bag and slot, worn ones and non-places left out")

-- Asked of the client: by place first, then the game's per-slot answer, then by item alone.
local forget = {}
ns.HasEvent = function(event) return event ~= "PLAYERBANKSLOTS_CHANGED" end
ns.On = function(event, fn) forget[event] = fn end
local locations = { [0] = { [5] = PLAYER + BAGS + 1 * 256 + 2 } }
C_EquipmentSet = {
    GetEquipmentSetIDs = function() return { 0 } end,
    GetItemLocations = function(id) return locations[id] end,
    GetItemIDs = function() return { [5] = 2589 } end,
}
eq(Equipment.InSet(1, 2, "item:2589"), true, "in set: the set's own slot")
eq(Equipment.InSet(1, 3, "item:2589"), false, "in set: another copy of the item isn't")
T.ok(forget.EQUIPMENT_SETS_CHANGED and forget.BAG_UPDATE_DELAYED, "in set: it listens for changes once asked")
eq(forget.PLAYERBANKSLOTS_CHANGED, nil, "in set: but not to an event the client lacks")
locations[0] = { [5] = PLAYER + BAGS + 1 * 256 + 3 }
eq(Equipment.InSet(1, 2, "item:2589"), true, "in set: the answer is kept")
forget.BAG_UPDATE_DELAYED()
eq(Equipment.InSet(1, 2, "item:2589"), false, "in set: until the bags change")
eq(Equipment.InSet(1, 3, "item:2589"), true, "in set: then the item's new slot is")
C_EquipmentSet.GetItemLocations = nil
local asked = 0
C_Container.GetContainerItemEquipmentSetInfo = function(bag, slot)
    asked = asked + 1
    return bag == 4 and slot == 1, "Tank"
end
forget.EQUIPMENT_SETS_CHANGED()
eq(Equipment.InSet(4, 1, "item:1"), true, "in set: the game's per-slot answer without places")
eq(Equipment.InSet(4, 2, "item:1"), false, "in set: per slot")
eq(Equipment.InSet(4, 1, "item:1"), true, "in set: kept too")
eq(asked, 2, "in set: so each slot is asked once")
C_Container.GetContainerItemEquipmentSetInfo = nil
game.cachedItems["item:2589"] = 2589
forget.EQUIPMENT_SETS_CHANGED()
eq(Equipment.InSet(0, 1, "item:2589"), true, "in set: by item alone as a last resort, every copy")
eq(Equipment.InSet(0, 1, "item:2590"), false, "in set: and not another item")
C_EquipmentSet = { GetEquipmentSetIDs = function() return {} end }
forget.EQUIPMENT_SETS_CHANGED()
eq(Equipment.InSet(0, 1, "item:2589"), false, "in set: nothing without sets")
C_EquipmentSet = nil
forget.EQUIPMENT_SETS_CHANGED()
eq(Equipment.InSet(0, 1, "item:2589"), false, "in set: nor without the client's API")
