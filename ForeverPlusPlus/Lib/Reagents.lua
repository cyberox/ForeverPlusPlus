-- Reagents: the class reagents this character's known spells use up (ns.Data.classReagents, kept
-- by hand from the client's tables), how many of each the bags hold, and the plain decisions
-- Vendors' Auto Restock and Gear Warnings' Low Reagents Warning make with them: how many to buy,
-- and when a warning is due.
--
-- A spell counts as known by either of the client's answers, C_SpellBook.IsSpellKnown and
-- IsPlayerSpell, since Reincarnation (an Ankh) is a passive the spell book may leave out. Counts of
-- the player's own items aren't among the values the client makes secret, but each is checked with
-- ns.IsNumber first, so one that ever comes back secret counts as unknown.
local _, ns = ...

local pairs, ipairs, select, pcall, sort = pairs, ipairs, select, pcall, table.sort
local floor, ceil, min = math.floor, math.ceil, math.min
local UnitClass, C_Item = UnitClass, C_Item

local Reagents = {}
ns.Reagents = Reagents

-- Every reagent and spell in the list, so Self Test checks the client still has them.
do
    local items, spells = {}, {}
    for _, list in pairs(ns.Data.classReagents) do
        for itemID, entry in pairs(list) do
            items[itemID] = true
            for _, spellID in ipairs(entry) do
                spells[spellID] = true
            end
        end
    end
    ns.GameData.New("classReagents", items, { kind = "item", label = "Class reagents" })
    ns.GameData.New("classReagentSpells", spells, { kind = "spell", label = "Class reagent spells" })
end

-- Whether the character knows a spell, by either of the client's answers.
local function knows(spellID)
    local C_SpellBook, IsPlayerSpell = _G.C_SpellBook, _G.IsPlayerSpell
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok and ns.IsTrue(known) then
            return true
        end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and ns.IsTrue(known) then
            return true
        end
    end
    return false
end

-- Whether any of `spells` is known.
local function knowsAny(spells)
    for _, spellID in ipairs(spells) do
        if knows(spellID) then
            return true
        end
    end
    return false
end

---The reagents the character's known spells use up, lowest item ID first: each `{ itemID, sold }`,
---`sold` false for one no vendor sells (a Warlock's Soul Shard). A reagent counts while a spell
---that uses it is known and no higher rank of it that takes another reagent is.
---@param class? string a class token; the player's class unless given
---@return table[] reagents
function Reagents.Needed(class)
    class = class or select(2, UnitClass("player"))
    local list = class and ns.Data.classReagents[class]
    local needed = {}
    if not list then
        return needed
    end
    for itemID, entry in pairs(list) do
        if knowsAny(entry) and not (entry.outranked and knowsAny(entry.outranked)) then
            needed[#needed + 1] = { itemID = itemID, sold = entry.sold ~= false }
        end
    end
    sort(needed, function(a, b)
        return a.itemID < b.itemID
    end)
    return needed
end

---How many of an item the bags hold (not the bank), or nil when the client doesn't say.
---@param itemID number
---@return number?
function Reagents.Count(itemID)
    local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID)
    return ns.IsNumber(count) and count or nil
end

---How many of an item make a full stack, or nil while the client hasn't the item's data. Probe:
---GetItemMaxStackSizeByID is Mainline's; GetItemInfo's eighth value is the same.
---@param itemID number
---@return number?
function Reagents.StackSize(itemID)
    if not C_Item then
        return nil
    end
    local size
    if C_Item.GetItemMaxStackSizeByID then
        size = C_Item.GetItemMaxStackSizeByID(itemID)
    elseif C_Item.GetItemInfo then
        size = select(8, C_Item.GetItemInfo(itemID))
    end
    return ns.IsNumber(size) and size > 0 and size or nil
end

---How many of an item to buy to bring `have` up to `target`, in whole purchases of `bundle` (a
---merchant may sell some 20 at a time, so the last purchase can go past the target), and never
---more than the bags have room for, the merchant has left, or `budget` pays for.
---@param want { have: number, target: number, room: number, bundle: number?, price: number?, budget: number?, available: number? }
---  `price` is one purchase's, in copper; `budget` nil is no limit; `available` is how many
---  purchases the merchant has left, nil or -1 for no limit
---@return number items how many to buy
---@return number cost what they cost, in copper
---@return boolean short whether the budget held some back that would otherwise have been bought
function Reagents.ToBuy(want)
    local bundle = want.bundle and want.bundle > 0 and want.bundle or 1
    local need = want.target - want.have
    if need <= 0 then
        return 0, 0, false
    end
    local count = min(ceil(need / bundle), floor(want.room / bundle))
    if want.available and want.available >= 0 then
        count = min(count, want.available)
    end
    local short = false
    local price = want.price or 0
    if want.budget and price > 0 then
        local affordable = floor(want.budget / price)
        if affordable < count then
            count, short = affordable, true
        end
    end
    if count <= 0 then
        return 0, 0, short
    end
    return count * bundle, count * price, short
end

---The warning level of `count`, as ammo's (ns.Ammo.Level): "out" at 0 (when `out` is true),
---"low" below `threshold`, and "ok" otherwise. "ok" too for a reagent not `seen` in the bags
---since the warning started looking, so a spell the player never carries the reagent for says
---nothing.
---@param count number?
---@param threshold number
---@param out boolean?
---@param seen boolean?
---@return string level "ok", "low", or "out"
function Reagents.Level(count, threshold, out, seen)
    if not seen then
        return "ok"
    end
    return ns.Ammo.Level(count, threshold, out)
end

---Whether going from level `last` to `now` should warn, as ammo's (ns.Ammo.ShouldWarn): only when
---it gets worse, so a reagent warns once below the threshold and once more on running out.
---@param last string?
---@param now string
---@return boolean
function Reagents.ShouldWarn(last, now)
    return ns.Ammo.ShouldWarn(last, now)
end
