-- What's in the player's bags: walking every slot, counting the free ones and finding one, the junk
-- stack worth least, and how many more of an item fit. One place for which bags there are, so a
-- build that moves a bag index is fixed here. The buttons Blizzard draws for them are
-- Lib/ItemButtons.lua's.
local _, ns = ...

local type, bit, select = type, bit, select
local C_Container, C_Item = C_Container, C_Item

local Bags = {}
ns.Bags = Bags

---The last of the player's ordinary bags: the backpack is 0, then four bags.
Bags.LAST = 4

---The reagent bag, which holds only reagents and profession tools. Probe: Enum.BagIndex is
---Mainline's; 5 is the slot after the four bags.
Bags.REAGENT = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or 5

---Calls `fn(bag, slot, info)` for every slot of the backpack and the four bags, and with
---`reagent` the reagent bag too. `info` is C_Container.GetContainerItemInfo's table, nil for an
---empty slot. A walk stops at the first `fn` that returns something, and returns what it did.
---@param fn function fn(bag, slot, info), returning nothing to go on
---@param reagent? boolean
---@return any ...
function Bags.Each(fn, reagent)
    if not (C_Container and C_Container.GetContainerNumSlots) then
        return nil
    end
    for bag = 0, reagent and Bags.REAGENT or Bags.LAST do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local a, b, c, d = fn(bag, slot, C_Container.GetContainerItemInfo(bag, slot))
            if a ~= nil then
                return a, b, c, d
            end
        end
    end
    return nil
end

---How many slots are free in the bags that take anything. A quiver or a herb bag takes only its
---own kind (its family isn't 0), so its free slots don't count, nor do the reagent bag's.
---@return number
function Bags.FreeSlots()
    local free = 0
    for bag = 0, Bags.LAST do
        local slots, family = C_Container.GetContainerNumFreeSlots(bag)
        if type(slots) == "number" and (family == nil or family == 0) then
            free = free + slots
        end
    end
    return free
end

-- Whether a bag takes anything, so emptying a slot in it makes room for any loot.
local function ordinary(bag)
    local _, family = C_Container.GetContainerNumFreeSlots(bag)
    return family == nil or family == 0
end

---The first empty slot in a bag that takes anything (not a quiver, a herb bag, or the reagent
---bag), for gear taken off: its bag and slot, or nil when the bags are full.
---@return number|nil bag
---@return number|nil slot
function Bags.FreeSlot()
    local checked = {} -- bag -> whether it takes anything
    return Bags.Each(function(bag, slot, info)
        if info ~= nil then
            return nil
        end
        if checked[bag] == nil then
            checked[bag] = ordinary(bag)
        end
        if checked[bag] then
            return bag, slot
        end
    end)
end

-- A white item counts as junk only when the game itself files it as junk (Miscellaneous, Junk:
-- fishing trophies, ruined pelts) and nothing about it says the player may want it: not bound,
-- not for a quest, not worn, used, opened, or read. Trade goods, food, potions, reagents, and
-- recipes are other classes, so never count: their worth is to a crafter, the auction house, or
-- the player's own supplies, not what a vendor pays. Gear, bags, keys, profession tools (weapons
-- or trade goods), pets, and mounts are other classes or subclasses too, and the hearthstone has a
-- use and no price. A client without one of the APIs this asks counts no white item at all.
local MISCELLANEOUS = Enum and Enum.ItemClass and Enum.ItemClass.Miscellaneous or 15
local JUNK = Enum and Enum.ItemMiscellaneousSubclass and Enum.ItemMiscellaneousSubclass.Junk or 0

local function commonJunk(bag, slot, info)
    if info.isBound or info.hasLoot or info.isReadable or not info.itemID then
        return false
    end
    if not (C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemSpell
        and C_Container.GetContainerItemQuestInfo) then
        return false
    end
    -- A use is read from the item's data, which may not be loaded yet: not junk until it is.
    if C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(info.itemID) then
        return false
    end
    local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(info.itemID)
    if classID ~= MISCELLANEOUS or subclassID ~= JUNK then
        return false
    end
    if equipLoc ~= nil and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
        return false
    end
    if C_Item.GetItemSpell(info.itemID) ~= nil then
        return false
    end
    local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
    return not (quest and (quest.isQuestItem or quest.questID))
end

---Whether a bag slot's item is for a quest: the game says so for that slot (it starts a quest or a
---quest needs it), or the item is filed as a quest item. Quick Post and Mail's Bank Alt leave these
---out unless asked, since one a quest still needs shouldn't be a click from gone.
---@param bag number
---@param slot number
---@param itemID number
---@return boolean
function Bags.IsQuestItem(bag, slot, itemID)
    local quest = C_Container and C_Container.GetContainerItemQuestInfo
        and C_Container.GetContainerItemQuestInfo(bag, slot)
    if quest and (quest.isQuestItem or quest.questID) then
        return true
    end
    if not (C_Item and C_Item.GetItemInfoInstant) then
        return false
    end
    local classID = select(6, C_Item.GetItemInfoInstant(itemID))
    return classID == (Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12)
end

---Whether a bag slot's item may go as junk: a gray item, or with `common` a white one the game
---files as junk that isn't bound, for a quest, or worn, used, opened, or read; a vendor buys it,
---and it isn't locked. Its price isn't asked here.
---@param bag number
---@param slot number
---@param info table|nil C_Container.GetContainerItemInfo's table for the slot
---@param common? boolean white items too
---@return boolean
function Bags.IsJunk(bag, slot, info, common)
    if not info or info.hasNoValue or info.isLocked or not info.hyperlink then
        return false
    end
    local quality = Enum and Enum.ItemQuality
    if info.quality == (quality and quality.Poor or 0) then
        return true
    end
    return common == true and info.quality == (quality and quality.Common or 1)
        and commonJunk(bag, slot, info)
end

---The junk stack in the ordinary bags worth least to a vendor, the whole stack counted: its bag,
---slot, item info, and value in copper. Only items Bags.IsJunk counts (gray ones, and with
---`common` white junk too), with a price `price(link)` knows; never the reagent bag or a bag that
---takes only its own kind. The first of equal ones wins. Nil when there's none.
---@param price fun(link: string): number|nil a vendor's price for one, such as ns.Prices.Vendor
---@param common? boolean white items the game files as junk too (Bags.IsJunk)
---@return number|nil bag
---@return number|nil slot
---@return table|nil info
---@return number|nil value
function Bags.CheapestJunk(price, common)
    local best, bestBag, bestSlot, bestInfo
    local skip = {} -- bag -> true for a bag that takes only its own kind
    Bags.Each(function(bag, slot, info)
        if skip[bag] == nil then
            skip[bag] = not ordinary(bag)
        end
        if skip[bag] or not Bags.IsJunk(bag, slot, info, common) then
            return
        end
        local each = price(info.hyperlink)
        if type(each) ~= "number" or each <= 0 then
            return
        end
        local value = each * (info.stackCount or 1)
        if not best or value < best then
            best, bestBag, bestSlot, bestInfo = value, bag, slot, info
        end
    end)
    if not best then
        return nil
    end
    return bestBag, bestSlot, bestInfo, best
end

-- Whether the reagent bag takes an item: the game's own word that it's a crafting reagent
-- (C_Item.GetItemInfo's 17th value). False while the game hasn't the item's data yet, so room is
-- never said that isn't there.
local function isReagent(itemID)
    if not (C_Item and C_Item.GetItemInfo) then
        return false
    end
    return select(17, C_Item.GetItemInfo(itemID)) == true
end

---How many more of an item fit in the bags: what its own stacks there have room for, and a full
---stack in each free slot of a bag that takes it: one that takes anything, one of its own kind
---(arrows in a quiver), and the reagent bag for a crafting reagent. Never more than fits; less
---while the game hasn't loaded the item, when the reagent bag isn't counted.
---@param itemID number
---@param stackSize number how many make a full stack of it
---@return number
function Bags.Room(itemID, stackSize)
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then
        return 0
    end
    local family = C_Item and C_Item.GetItemFamily and C_Item.GetItemFamily(itemID)
    family = type(family) == "number" and family or 0
    local room = 0
    -- A bag's free slots, a stack each, and what its stacks of the item still take.
    local function count(bag)
        local slots = C_Container.GetContainerNumFreeSlots(bag)
        room = room + (type(slots) == "number" and slots or 0) * stackSize
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID == itemID and not info.isLocked and (info.stackCount or 0) < stackSize then
                room = room + stackSize - (info.stackCount or 0)
            end
        end
    end
    for bag = 0, Bags.LAST do
        local _, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
        if bagFamily == nil or bagFamily == 0 or (family ~= 0 and bit and bit.band(family, bagFamily) ~= 0) then
            count(bag)
        end
    end
    if isReagent(itemID) then
        count(Bags.REAGENT)
    end
    return room
end
