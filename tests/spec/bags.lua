-- Bags: walking every slot of the player's bags, and counting the free ones and finding one.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

-- Bag 0 has three slots (the second empty), bag 1 one, bag 4 none, the reagent bag (5) two.
local slots = {
    [0] = { { itemID = 10 }, false, { itemID = 12 } },
    [1] = { { itemID = 20 } },
    [5] = { { itemID = 50 }, { itemID = 51 } },
}
-- Free slots and the kind of thing each bag takes: bag 2 is a quiver, bag 3 gives no answer.
local free = { [0] = { 4, 0 }, [1] = { 2 }, [2] = { 9, 1 }, [4] = { 1, 0 }, [5] = { 7, 0 } }
C_Container = {
    GetContainerNumSlots = function(bag) return slots[bag] and #slots[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return slots[bag][slot] or nil end,
    GetContainerNumFreeSlots = function(bag)
        local entry = free[bag]
        if entry then
            return entry[1], entry[2]
        end
    end,
}
T.load("Lib/Bags", ns)
local Bags = ns.Bags

local function walk(reagent)
    local seen = {}
    Bags.Each(function(bag, slot, info)
        seen[#seen + 1] = bag .. ":" .. slot .. ":" .. (info and info.itemID or "empty")
    end, reagent)
    return seen
end
same(walk(), { "0:1:10", "0:2:empty", "0:3:12", "1:1:20" }, "bags: every slot of the bags, empty ones too")
same(walk(true), { "0:1:10", "0:2:empty", "0:3:12", "1:1:20", "5:1:50", "5:2:51" },
    "bags: and the reagent bag when asked")

local visited = 0
local bag, slot, id = Bags.Each(function(b, s, info)
    visited = visited + 1
    if info and info.itemID == 12 then
        return b, s, info.itemID
    end
end)
same({ bag, slot, id }, { 0, 3, 12 }, "bags: the walk returns what stopped it")
eq(visited, 3, "bags: and stops there")
eq(Bags.Each(function() end), nil, "bags: a walk nothing stops returns nil")

-- The backpack's 4, bag 1's 2 (no family is an ordinary bag), bag 4's 1; not the quiver's 9, the
-- bag that gave no answer, or the reagent bag's 7.
eq(Bags.FreeSlots(), 7, "bags: free slots in the bags that take anything")

-- The first empty slot, for gear taken off: the backpack's second, unless the backpack takes only
-- its own kind, when no other bag has an empty slot.
same({ Bags.FreeSlot() }, { 0, 2 }, "bags: the first empty slot in a bag that takes anything")
free[0] = { 4, 1 }
eq(Bags.FreeSlot(), nil, "bags: none in a bag that takes only its own kind")
free[0] = { 4, 0 }

-- The cheapest gray stack: bag 0 has gray 100 (2 at 30c, 60c) and gray 101 (1 at 40c), a white
-- 102 worth 1c, a gray 103 a vendor won't buy, a locked gray 104, and a gray 105 with no price
-- known; the quiver (bag 2) has a gray 106 worth 1c, the reagent bag a gray 107 worth 1c.
local function gray(id, count, extra)
    local info = { itemID = id, quality = 0, stackCount = count, hyperlink = "item:" .. id }
    for k, v in pairs(extra or {}) do
        info[k] = v
    end
    return info
end
slots = {
    [0] = {
        gray(100, 2), gray(101, 1), gray(102, 1, { quality = 1 }), gray(103, 1, { hasNoValue = true }),
        gray(104, 1, { isLocked = true }), gray(105, 1), false,
    },
    [2] = { gray(106, 1) },
    [5] = { gray(107, 1) },
}
local prices = { ["item:100"] = 30, ["item:101"] = 40, ["item:102"] = 1, ["item:103"] = 1, ["item:104"] = 1,
    ["item:106"] = 1, ["item:107"] = 1 }
local function price(link) return prices[link] end
local junkBag, junkSlot, junkInfo, junkValue = Bags.CheapestJunk(price)
same({ junkBag, junkSlot, junkInfo and junkInfo.itemID, junkValue }, { 0, 2, 101, 40 },
    "bags: the cheapest gray stack counts the whole stack, and skips white, no-value, locked, and unpriced")
prices["item:100"] = 20
junkBag, junkSlot, junkInfo, junkValue = Bags.CheapestJunk(price)
same({ junkBag, junkSlot, junkValue }, { 0, 1, 40 }, "bags: the first of equal stacks wins")
slots = { [0] = { gray(102, 1, { quality = 1 }) }, [2] = { gray(106, 1) }, [5] = { gray(107, 1) } }
eq(Bags.CheapestJunk(price), nil, "bags: no junk in the ordinary bags, none outside them counted")

-- White junk too. Items 200 to 211 are white: 200 Miscellaneous Junk worth 5c, the one that
-- counts; 201 the same but bound, 202 openable, 203 readable, 204 with a use (the hearthstone's
-- kind), 205 for a quest, 206 starting one, 207 worn (an equip slot), 208 a trade good, 209 a
-- companion pet (Miscellaneous, subclass 2), 210 not loaded yet, 211 with no vendor price. Each
-- is worth 1c but 200. Gray 100 is worth 10c, gray 101 3c.
local white = {
    [200] = { 15, 0 }, [201] = { 15, 0 }, [202] = { 15, 0 }, [203] = { 15, 0 }, [204] = { 15, 0 },
    [205] = { 15, 0 }, [206] = { 15, 0 }, [207] = { 15, 0, "INVTYPE_NECK" }, [208] = { 7, 8 },
    [209] = { 15, 2 }, [210] = { 15, 0 }, [211] = { 15, 0 },
}
local quest = { [205] = { isQuestItem = true }, [206] = { questID = 9 } }
local hadItem = C_Item
C_Item = {
    GetItemInfoInstant = function(id)
        local entry = white[id]
        return id, "type", "subtype", entry[3] or "INVTYPE_NON_EQUIP_IGNORE", 1, entry[1], entry[2]
    end,
    GetItemSpell = function(id) if id == 204 then return "Hearthstone", 8690 end end,
    IsItemDataCachedByID = function(id) return id ~= 210 end,
}
C_Container.GetContainerItemQuestInfo = function(bag, slot)
    local info = slots[bag][slot]
    return quest[info.itemID] or { isQuestItem = false, isActive = false }
end
T.load("Lib/Bags", ns)
Bags = ns.Bags
local function common(id, extra)
    extra = extra or {}
    extra.quality = 1
    return gray(id, 1, extra)
end
slots = {
    [0] = {
        gray(100, 1), common(201, { isBound = true }), common(202, { hasLoot = true }),
        common(203, { isReadable = true }), common(204), common(205), common(206), common(207),
        common(208), common(209), common(210), common(211, { hasNoValue = true }), common(200),
        gray(101, 1),
    },
}
prices = { ["item:100"] = 10, ["item:101"] = 3, ["item:200"] = 5 }
for id = 201, 211 do
    prices["item:" .. id] = 1
end
junkBag, junkSlot, junkInfo, junkValue = Bags.CheapestJunk(price)
same({ junkSlot, junkInfo and junkInfo.itemID, junkValue }, { 14, 101, 3 },
    "bags: no white item without being asked for")
junkBag, junkSlot, junkInfo, junkValue = Bags.CheapestJunk(price, true)
same({ junkSlot, junkInfo and junkInfo.itemID, junkValue }, { 14, 101, 3 },
    "bags: with white junk, only white Miscellaneous Junk that's unbound, unused, and not for a quest")
prices["item:101"] = 8
junkBag, junkSlot, junkInfo, junkValue = Bags.CheapestJunk(price, true)
same({ junkSlot, junkInfo and junkInfo.itemID, junkValue }, { 13, 200, 5 },
    "bags: and the cheapest across gray and white")
eq(Bags.IsJunk(0, 13, slots[0][13]), false, "bags: a white item isn't junk unless asked")
eq(Bags.IsJunk(0, 13, slots[0][13], true), true, "bags: and is when asked")
eq(Bags.IsJunk(0, 1, slots[0][1]), true, "bags: a gray one always is")
eq(Bags.IsJunk(0, 1, nil, true), false, "bags: an empty slot never is")
C_Item.GetItemSpell = nil
T.load("Lib/Bags", ns)
Bags = ns.Bags
eq(Bags.IsJunk(0, 13, slots[0][13], true), false, "bags: no white junk on a client that can't say an item has a use")
C_Item = hadItem
C_Container.GetContainerItemQuestInfo = nil
T.load("Lib/Bags", ns)
Bags = ns.Bags

eq(Bags.REAGENT, 5, "bags: the reagent bag without Enum.BagIndex")

-- Room for an item of 20 a stack: bag 0 holds 15 of item 10 and a locked 5 of it, bag 1 a full
-- 20, bag 2 is a quiver with 3 free, and the reagent bag has 15 of it and 6 free.
slots = {
    [0] = { { itemID = 10, stackCount = 15 }, { itemID = 10, stackCount = 5, isLocked = true }, false },
    [1] = { { itemID = 10, stackCount = 20 }, { itemID = 11, stackCount = 1 } },
    [2] = { false, false, false },
    [5] = { { itemID = 10, stackCount = 15 } },
}
free = { [0] = { 1, 0 }, [1] = { 0, 0 }, [2] = { 3, 1 }, [5] = { 6, 0 } }
local families = { [10] = 0, [30] = 1 } -- item 30 is arrows, which a quiver (family 1) takes
local hadItem = C_Item
C_Item = { GetItemFamily = function(id) return families[id] end }
local hadBit = bit
bit = bit or { band = function(a, b) return (a == 1 and b == 1) and 1 or 0 end }
T.load("Lib/Bags", ns)
Bags = ns.Bags
-- 5 more in the stack of 15 and 20 in the free slot; not the locked stack's, the quiver's, or the
-- reagent bag's.
eq(Bags.Room(10, 20), 25, "bags: room for an item, its stacks and the free slots of bags that take anything")
eq(Bags.Room(30, 200), 800, "bags: and a quiver's free slots for arrows")
eq(Bags.Room(99, 1), 1, "bags: an item of one a stack fits once a free slot")
-- A crafting reagent also goes in the reagent bag: its stack of 15 there takes 5 more, and each
-- of its 6 free slots a stack. Only on the game's own word, so an item not loaded yet isn't counted.
local reagents = { [10] = true }
C_Item.GetItemInfo = function(id)
    return "name", "link", 1, 1, 1, "type", "subtype", 20, "", 1, 1, 7, 0, 0, 0, nil, reagents[id] or false
end
eq(Bags.Room(10, 20), 150, "bags: and the reagent bag's stacks and free slots for a crafting reagent")
eq(Bags.Room(99, 1), 1, "bags: but not for an item that isn't one")
C_Item.GetItemInfo = function() end
eq(Bags.Room(10, 20), 25, "bags: nor before the game has the item's data")
bit = hadBit
C_Item = hadItem

-- Quest items: the game's word for the slot (an item for a quest, or one that starts one), or an
-- item filed as a quest item.
C_Container.GetContainerItemQuestInfo = function(bag, slot)
    if bag == 0 and slot == 1 then
        return { isQuestItem = true }
    elseif bag == 0 and slot == 3 then
        return { questID = 5 }
    end
    return {}
end
T.game.cachedItems[777] = { 777, "Quest", "", "", 0, 12 }
T.load("Lib/Bags", ns) -- with the game's C_Item back
Bags = ns.Bags
eq(Bags.IsQuestItem(0, 1, 10), true, "quest item: one a quest needs")
eq(Bags.IsQuestItem(0, 3, 12), true, "quest item: one that starts a quest")
eq(Bags.IsQuestItem(1, 1, 777), true, "quest item: one filed as a quest item")
eq(Bags.IsQuestItem(1, 1, 20), false, "quest item: not anything else")

C_Container = nil
T.load("Lib/Bags", ns)
eq(ns.Bags.Each(function() return true end), nil, "bags: no walk on a client without C_Container")
