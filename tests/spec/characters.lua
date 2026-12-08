-- Characters: this account's characters, their gold and their bag and bank counts, kept while a
-- module uses the list, read back in order, forgotten, and Item Count's bank counts from 1.10.0
-- taken in (layout 46).
local T = ...
local ns, eq, same, game = T.ns, T.eq, T.same, T.game

-- Who is logged in, and what the client says of their bags, bank, and gold. Characters and Bags
-- cache these at load, so they're set first and changed through the tables.
local me = { guid = "Player-4618-000000DD", name = "Dee", realm = "Stormforge", class = "PRIEST", level = 24,
    money = 5000 }
local slots = { -- bag -> { { itemID, stackCount, isBound } per slot }
    [0] = { { 2589, 10 }, {}, { 2589, 5 } },
    [1] = { { 118, 1 } },
    [-1] = { { 2589, 20 }, { 4306, 3, true } }, -- the bank's own slots
    [6] = { { 4306, 2 } }, -- a bank bag
    [13] = { { 9999, 1 } }, -- the account bank, which isn't this character's
    [-2] = { { 4500, 1 } }, -- Forever's Characterbanktab: a bag in the bank's bag slot, not in the bank
}
local bankShown = false
UnitGUID = function() return me.guid end
UnitName = function() return me.name, "Surname" end
GetRealmName = function() return me.realm end
UnitClass = function() return "Priest", me.class end
UnitLevel = function() return me.level end
GetMoney = function() return me.money end
Enum.BagIndex = { Backpack = 0, Bank = -1, BankBag_1 = 6, AccountBankTab_1 = 13, ReagentBag = 5,
    Characterbanktab = -2, Accountbanktab = -3 }
C_Container = {
    GetContainerNumSlots = function(bag) return slots[bag] and #slots[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot)
        local item = slots[bag] and slots[bag][slot]
        if item and item[1] then
            return { itemID = item[1], stackCount = item[2], isBound = item[3] or false }
        end
    end,
}
local live = { [2589] = 15, [118] = 1 } -- in the bags
local client = { [2589] = 35, [118] = 1, [4306] = 5 } -- the client's count with the bank
C_Item.GetItemCount = function(id, bank)
    return (bank and client or live)[id] or 0
end
BankFrame = { IsShown = function() return bankShown end }
local handlers = {}
ns.On = function(event, fn) handlers[event] = fn end
ns.Off = function(event) handlers[event] = nil end
ns.HasEvent = function() return true end
ns.Frames = { Coalesce = function(fn) return fn end }
T.load("Lib/Bags")
T.load("Lib/Characters")
local Characters = ns.Characters

local function fire(event, ...)
    if handlers[event] then
        handlers[event](event, ...)
    end
end

-- 1.10.0's bank counts: each under the GUID of the one Profiles record of that name and realm.
do
    local db = {
        characters = {
            ["Player-4618-000000AA"] = { name = "Aleth", realm = "Stormforge", class = "MAGE", level = 40 },
            ["Player-4618-000000B1"] = { name = "Bo", realm = "Stormforge", class = "ROGUE" },
            ["Player-4618-000000B2"] = { name = "Bo", realm = "Stormforge", class = "DRUID" },
        },
    }
    Characters.TakeBanks(db, {
        ["Stormforge-Aleth"] = { [2589] = 4 },
        ["Stormforge-Bo"] = { [118] = 2 },
        ["Classic Beta PvE-Cy"] = { [4306] = 1 },
        ["Stormforge-Empty"] = {},
    })
    local all = db.inventory
    same(all["Player-4618-000000AA"], { name = "Aleth", realm = "Stormforge", class = "MAGE", level = 40,
        bank = { [2589] = 4 } }, "characters: a bank kept by name goes to the one character of that name")
    same(all["Stormforge-Bo"], { name = "Bo", realm = "Stormforge", bank = { [118] = 2 } },
        "characters: two characters of one name keep it under its old key")
    eq(all["Classic Beta PvE-Cy"].realm, "Classic Beta PvE", "characters: a realm with spaces is read back")
    eq(all["Stormforge-Empty"], nil, "characters: an empty bank isn't kept")
    eq(Characters.OldKeyName("Player-4618-000000AA"), nil, "characters: a GUID is no old key")
end

-- Forever's GetRealmName often gives "": 1.10.0 kept such a bank under "-Name", and Profiles
-- records the realm as "". Taken in, the realm is unknown (nil), never "".
do
    local db = { characters = { ["Player-1-000000EE"] = { name = "Eve", realm = "", class = "MAGE" } } }
    Characters.TakeBanks(db, { ["-Eve"] = { [2589] = 2 }, ["-Fay"] = { [118] = 1 } })
    same(db.inventory["Player-1-000000EE"], { name = "Eve", class = "MAGE", bank = { [2589] = 2 } },
        "characters: a bank kept with no realm goes to its one character, its realm unknown")
    same(db.inventory["-Fay"], { name = "Fay", bank = { [118] = 1 } },
        "characters: and one with no record keeps its old key, its realm unknown")
end

-- Realms: the same when equal, or when either isn't known ("" or nil), as on Forever, where a
-- character's realm may be known on one login and not the next.
eq(Characters.SameRealm("Stormforge", "Stormforge"), true, "realms: equal")
eq(Characters.SameRealm("Stormforge", "Classic Beta PvE"), false, "realms: two known ones differ")
eq(Characters.SameRealm(nil, "Stormforge"), true, "realms: not known here is the same")
eq(Characters.SameRealm("Stormforge", ""), true, "realms: kept as \"\" is the same")
eq(Characters.SameRealm(nil, nil), true, "realms: neither known")

-- Nothing is kept before a module uses the list, and nothing before login.
ns.db = nil
eq(#Characters.List(), 0, "characters: nothing before login")
ns.db = { inventory = {
    -- This character's bank from 1.10.0, not yet matched to it.
    ["Stormforge-Dee"] = { name = "Dee", realm = "Stormforge", bank = { [2589] = 7 } },
    ["Player-4618-000000AA"] = { name = "Aleth", realm = "Stormforge", class = "MAGE", level = 40,
        money = 120000, bags = { [2589] = 3 }, bank = { [2589] = 4, [118] = 1 } },
    ["Player-4618-000000ZZ"] = { name = "Zed", realm = "Stormforge", class = "WARRIOR", money = 10,
        bags = { [118] = 2 } },
    ["Player-4620-000000BB"] = { name = "Bo", realm = "Classic Beta PvE", class = "ROGUE", money = 300,
        bags = { [2589] = 1 } },
    -- Taken in from 1.10.0 with the realm Forever's GetRealmName gave then: "".
    ["Player-4618-000000CC"] = { name = "Cy", realm = "", class = "MAGE", bags = { [2589] = 2 } },
} }
local all = ns.db.inventory
local heard = {}
Characters.OnChanged(function(key) heard[#heard + 1] = key or "all" end)
eq(Characters.Listening(), false, "characters: not listening until a module uses the list")
eq(handlers.PLAYER_MONEY, nil, "characters: and nothing heard")

-- A module uses it: this character takes its old record and is counted.
game.clock = 1800000000
local owner, other = {}, {}
Characters.Use(owner)
eq(Characters.Listening(), true, "characters: listening while used")
local mine = all[me.guid]
eq(all["Stormforge-Dee"], nil, "characters: this character's old key is taken")
eq(mine and mine.name .. mine.realm .. mine.class .. mine.level .. mine.money, "DeeStormforgePRIEST245000",
    "characters: who it is, its level, and its gold are kept")
same(mine.bank, { [2589] = 7 }, "characters: with its bank from 1.10.0")
same(mine.bags, { [2589] = 15, [118] = 1 }, "characters: its bags are counted")
eq(mine.seen, game.clock, "characters: when")
local bags, bank = Characters.Here(2589)
eq(bags .. "/" .. bank, "15/7", "characters: bags live, the bank as last counted there")

-- Gold, levels, and the bank as they change.
me.money = 6500
fire("PLAYER_MONEY")
eq(mine.money, 6500, "characters: gold kept as it changes")
fire("PLAYER_LEVEL_UP", 25)
eq(mine.level, 25, "characters: the new level from the event, before UnitLevel has it")
bankShown = true
fire("BANKFRAME_OPENED")
same(mine.bank, { [2589] = 20, [4306] = 5 },
    "characters: the bank and its bags, not the account bank or the bags in the bank's bag slots")
bags, bank = Characters.Here(2589)
eq(bags .. "/" .. bank, "15/20", "characters: while it's open, the client's count")
eq(mine.bankSlots, nil, "characters: the bank isn't kept by slot unless a module asks")
eq(Characters.BankSlots(me.guid), nil, "characters: so there's none to read")

-- The bank by slot, for a module that asks: scanned at once while it's open, in the bank's order.
local slotOwner = {}
Characters.Use(slotOwner, { bankSlots = true })
local banked, seenAt = Characters.BankSlots(me.guid)
eq(banked and #banked, 2, "characters: the bank and its bag, not the account bank or the bank's bag slots")
eq(banked and banked[1].bag .. "," .. banked[2].bag, "-1,6", "characters: the bank itself first")
eq(banked and banked[1].size, 2, "characters: each with its size")
same(banked and banked[1].items[1], { id = 2589, count = 20 }, "characters: each slot's item and count")
same(banked and banked[1].items[2], { id = 4306, count = 3, bound = true },
    "characters: and whether it was bound, for a mark of what can still be traded")
eq(type(seenAt), "number", "characters: and when it was seen")
banked[1].items[1].count = 99
eq(Characters.BankSlots(me.guid)[1].items[1].count, 20, "characters: read back as copies")
local mineInList
for _, character in ipairs(Characters.List()) do
    if character.current then
        mineInList = character
    end
end
eq(mineInList and mineInList.bankSeen, seenAt, "characters: the list says when the bank was seen")
Characters.Release(slotOwner)
eq(Characters.Listening(), true, "characters: still listening for the other owner")
fire("BANKFRAME_CLOSED")
slots[0][2] = { 4306, 4 }
live[4306] = 4
fire("BAG_UPDATE_DELAYED")
eq(mine.bags[4306], 4, "characters: the bags counted again after they change")
eq(mine.bank[4306], 5, "characters: the bank as it was left")
eq(#heard > 0 and heard[#heard], me.guid, "characters: callers hear of it")

-- The list: this realm's characters by name, then the others, this one live and marked.
me.money = 7000
local names = {}
for _, character in ipairs(Characters.List()) do
    names[#names + 1] = character.name .. (character.current and "*" or "")
end
eq(table.concat(names, " "), "Aleth Dee* Zed Cy Bo", "characters: this realm first, by name")
eq(Characters.List()[2].money, 7000, "characters: this character's gold read live")
eq(Characters.List()[2].surname, "Surname", "characters: this character's surname kept (UnitName's second value)")
eq(Characters.List()[1].surname, nil, "characters: another's surname unknown until it logs in")
local cy, bo = Characters.List()[4], Characters.List()[5]
eq(Characters.Label(bo, "Stormforge"):find("(Classic Beta PvE)", 1, true) ~= nil, true,
    "characters: another realm's character's name says its realm")
eq(Characters.Label(bo, "Classic Beta PvE"):find("(", 1, true), nil, "characters: its own realm's doesn't")
eq(Characters.Label(bo, nil):find("(", 1, true), nil, "characters: nor where this realm isn't known")
eq(cy.realm, nil, "characters: a realm kept as \"\" reads as not known")
eq(Characters.Label(cy, "Stormforge"):find("(", 1, true), nil, "characters: and its name says no realm")
eq(Characters.SameRealm(cy.realm, "Stormforge"), true,
    "characters: so Item Count's Other Characters shows it (a tester's alts went missing)")

-- Who holds an item: everyone with any, this character as it is now.
local holders = {}
for _, character in ipairs(Characters.Count(2589)) do
    holders[#holders + 1] = character.name .. "=" .. character.bags .. "/" .. character.bank
end
eq(table.concat(holders, " "), "Aleth=3/4 Dee=15/20 Cy=2/0 Bo=1/0", "characters: each holder's bags and bank")
eq(#Characters.Count(12345), 0, "characters: nobody holds an item nobody has")

-- Forgetting: never this character; another goes, and callers hear which.
eq(Characters.Forget(me.guid), false, "characters: this character can't be forgotten")
eq(Characters.Forget("Player-4618-000000ZZ"), true, "characters: another can")
eq(all["Player-4618-000000ZZ"], nil, "characters: and is gone")
eq(heard[#heard], "Player-4618-000000ZZ", "characters: callers hear which")
eq(Characters.Forget("Player-4618-000000ZZ"), false, "characters: forgetting it again does nothing")

-- Released by every owner: nothing more is heard or kept.
Characters.Use(other)
Characters.Release(owner)
eq(Characters.Listening(), true, "characters: still listening while another owner uses it")
Characters.Release(other)
eq(Characters.Listening(), false, "characters: stopped once nobody uses it")
eq(handlers.PLAYER_MONEY, nil, "characters: nothing heard once released")

-- A secret GUID is nobody: nothing is kept for it.
game.secret = "<secret>"
me.guid = game.secret
eq(Characters.Current(), nil, "characters: a secret GUID is no key")
Characters.Use(owner)
eq(all[game.secret], nil, "characters: and nothing is kept under it")
Characters.Release(owner)
game.secret = nil

-- With GetRealmName giving "", as on Forever: this character takes the bank 1.10.0 kept under
-- "-Name", and its realm stays unknown.
me.guid, me.name, me.realm = "Player-4618-000000FF", "Fen", ""
bankShown = false -- logging in away from the bank
all["-Fen"] = { name = "Fen", realm = "", bank = { [118] = 3 } }
Characters.Use(owner)
eq(all["-Fen"], nil, "characters: its old key with no realm is taken")
same(all[me.guid] and all[me.guid].bank, { [118] = 3 }, "characters: with its bank from 1.10.0")
local fen
for _, character in ipairs(Characters.List()) do
    if character.current then
        fen = character
    end
end
eq(fen and fen.name, "Fen", "characters: listed as this character")
eq(fen and fen.realm, nil, "characters: its realm not known")
Characters.Release(owner)

-- Account data, outside every profile: tidying the saved variables at logout and pruning modules
-- that are gone leave it, and no profile's root holds it.
do
    local db = { inventory = { ["Player-1-000000AA"] = { name = "Aleth", bags = {} } }, settings = {}, data = {},
        profiles = { raid = { name = "Raid", settings = {}, data = {} } } }
    ns.Store.Tidy(db, { data = {} })
    ns.Store.Prune(db, { data = {} }, {})
    eq(db.inventory["Player-1-000000AA"].name, "Aleth", "characters: tidying and pruning leave the list")
    eq(ns.Store.Root(db, "raid").inventory, nil, "characters: a profile has none of its own")
end
