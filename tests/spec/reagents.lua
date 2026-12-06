-- Reagents: the class reagents a character's known spells need, how many the bags hold, how many
-- to buy toward a target, and the warning levels.
local T = ...
local ns, eq, same, game = T.ns, T.eq, T.same, T.game

local class = "DRUID" -- UnitClass's token
local known = {} -- C_SpellBook.IsSpellKnown: spell ID -> true
local playerSpells = {} -- IsPlayerSpell: spell ID -> true
local bagCounts = {} -- C_Item.GetItemCount: item ID -> count
local stacks = {} -- C_Item.GetItemMaxStackSizeByID: item ID -> stack size

UnitClass = function()
    return "Druid", class
end
C_SpellBook = {
    IsSpellKnown = function(id)
        return known[id] == true
    end,
}
IsPlayerSpell = function(id)
    return playerSpells[id] == true
end
C_Item = C_Item or {}
C_Item.GetItemCount = function(id)
    return bagCounts[id]
end
C_Item.GetItemMaxStackSizeByID = function(id)
    return stacks[id]
end
T.load("Data/Items")
T.load("Lib/Ammo")
T.load("Lib/Reagents") -- it caches UnitClass and C_Item at load
local R = ns.Reagents

-- The item IDs of a Needed list.
local function ids(list)
    local out = {}
    for i, reagent in ipairs(list) do
        out[i] = reagent.itemID
    end
    return out
end

-- The data: every class's reagents have spells, and every spell is a number.
for token, list in pairs(ns.Data.classReagents) do
    for itemID, entry in pairs(list) do
        eq(type(itemID), "number", "data: " .. token .. "'s reagents are item IDs")
        eq(#entry > 0, true, "data: " .. token .. "'s reagent " .. itemID .. " has a spell")
    end
end

-- Needed: by known spells, and the rank that outranks a reagent.
same(ids(R.Needed()), {}, "needed: nothing while no spell is known")
known[20484] = true -- Rebirth 1: Maple Seed
same(ids(R.Needed()), { 17034 }, "needed: a known spell's reagent")
known[20739] = true -- Rebirth 2: Stranglethorn Seed
same(ids(R.Needed()), { 17035 }, "needed: a higher rank with another reagent outranks the first")
known[21849] = true -- Gift of the Wild 1: Wild Berries
same(ids(R.Needed()), { 17021, 17035 }, "needed: lowest item ID first")
known[21850] = true
same(ids(R.Needed()), { 17026, 17035 }, "needed: Gift of the Wild 2 takes Wild Thornroot")
same(ids(R.Needed("MAGE")), {}, "needed: another class's list, by token")
same(ids(R.Needed("WARRIOR")), {}, "needed: a class with no reagents")

-- A passive the spell book leaves out: IsPlayerSpell's answer counts too.
class = "SHAMAN"
same(ids(R.Needed()), {}, "needed: a Shaman without Reincarnation")
playerSpells[20608] = true
same(ids(R.Needed()), { 17030 }, "needed: Reincarnation by IsPlayerSpell")
C_SpellBook.IsSpellKnown = function()
    error("broken")
end
same(ids(R.Needed()), { 17030 }, "needed: a spell book call that errors falls back")
C_SpellBook.IsSpellKnown = function(id)
    return known[id] == true
end

-- Soul Shards: needed, but sold by no vendor.
class = "WARLOCK"
known[6201] = true -- Create Healthstone
local shards = R.Needed()
eq(#shards, 1, "needed: a Warlock's Soul Shard")
eq(shards[1].itemID, 6265, "needed: its item")
eq(shards[1].sold, false, "needed: sold by no vendor")
known[1122] = true -- Inferno: Infernal Stone
eq(R.Needed()[1].sold, true, "needed: an Infernal Stone is sold")

-- Count and StackSize.
bagCounts[17020] = 12
eq(R.Count(17020), 12, "count: the bags' count")
eq(R.Count(17021), nil, "count: unknown when the client doesn't say")
game.secret = 12
eq(R.Count(17020), nil, "count: a secret count is unknown")
game.secret = nil
stacks[17020] = 20
eq(R.StackSize(17020), 20, "stack: the item's")
eq(R.StackSize(17021), nil, "stack: unknown before the item has loaded")

-- ToBuy: up to the target, in whole purchases, within room, stock, and budget.
local function buy(want)
    local items, cost, short = R.ToBuy(want)
    return { items, cost, short }
end
same(buy({ have = 20, target = 20, room = 100 }), { 0, 0, false }, "buy: nothing at the target")
same(buy({ have = 30, target = 20, room = 100 }), { 0, 0, false }, "buy: nothing above it")
same(buy({ have = 5, target = 20, room = 100, price = 10 }), { 15, 150, false }, "buy: up to the target")
same(buy({ have = 5, target = 20, room = 8, price = 10 }), { 8, 80, false }, "buy: no more than fits")
same(buy({ have = 0, target = 100, room = 200, bundle = 20, price = 3000 }), { 100, 15000, false },
    "buy: Symbol of Kings in purchases of 20")
same(buy({ have = 93, target = 100, room = 200, bundle = 20, price = 3000 }), { 20, 3000, false },
    "buy: the last purchase may go past the target")
same(buy({ have = 93, target = 100, room = 15, bundle = 20, price = 3000 }), { 0, 0, false },
    "buy: never a purchase that doesn't fit")
same(buy({ have = 0, target = 100, room = 200, bundle = 20, price = 3000, budget = 10000 }), { 60, 9000, true },
    "buy: the budget holds some back, and says so")
same(buy({ have = 0, target = 10, room = 20, price = 100, budget = 50 }), { 0, 0, true },
    "buy: nothing the budget can't pay for")
same(buy({ have = 0, target = 10, room = 20, price = 100, budget = 1000 }), { 10, 1000, false },
    "buy: a budget that pays exactly isn't short")
same(buy({ have = 0, target = 10, room = 20, price = 100, available = 3 }), { 3, 300, false },
    "buy: no more than the merchant has left")
same(buy({ have = 0, target = 10, room = 20, price = 100, available = -1 }), { 10, 1000, false },
    "buy: -1 is no limit on stock")
same(buy({ have = 0, target = 10, room = 20, price = 0, budget = 0 }), { 10, 0, false },
    "buy: something free needs no budget")
same(buy({ have = 0, target = 1000, room = 3200, bundle = 1, price = 1, budget = 400 }), { 400, 400, true },
    "buy: ammo by the shot")

-- Level and ShouldWarn: as ammo's, and nothing for a reagent not seen since the warning started.
eq(R.Level(0, 5, true, false), "ok", "level: a reagent never carried says nothing")
eq(R.Level(3, 5, true, false), "ok", "level: nor when it would be low")
eq(R.Level(nil, 5, true, true), "ok", "level: an unknown count")
eq(R.Level(5, 5, true, true), "ok", "level: at the threshold")
eq(R.Level(4, 5, true, true), "low", "level: below it")
eq(R.Level(0, 5, true, true), "out", "level: out")
eq(R.Level(0, 5, false, true), "low", "level: out is only low without Warn when Out")
eq(R.Level(0, 1, false, true), "low", "level: a threshold of 1 still warns at none")
eq(R.ShouldWarn(nil, "low"), true, "warn: the first look finds it low")
eq(R.ShouldWarn("low", "low"), false, "warn: once per drop")
eq(R.ShouldWarn("low", "out"), true, "warn: again when it runs out")
eq(R.ShouldWarn("out", "low"), false, "warn: not on buying a few")
eq(R.ShouldWarn("ok", "ok"), false, "warn: not while fine")
