-- The items that only give back health or mana: potions, healthstones and mana gems, plain food
-- and drink, and a Mage's conjured food and drink, from the client's own tables
-- (Lib/Generated/Restores.lua), so Forever's new items are there too. Food that makes you Well Fed
-- isn't one. What's in the bags (`InBags`), the strongest of a kind the character can use at its
-- level (`Best`), and what a health or mana macro uses in and out of combat (`Plan`). `Best` and
-- `Plan` are only rules, with no calls to the game, so the offline tests run them. And bandages:
-- which items are (`IsBandage`), whether a cast is one's (`IsBandageSpell`), and whether the
-- player can't be bandaged again yet (`Bandaged`). And the food that makes you Well Fed
-- (Lib/Generated/WellFed.lua): which items do (`WellFedInfo`), those in the bags
-- (`WellFedInBags`), the best a level can eat (`BestWellFed`), and whether the player is Well Fed
-- now (`WellFed`).
local _, ns = ...

local ipairs, type, select, sort, pcall = ipairs, type, select, table.sort, pcall
local C_Item, C_UnitAuras = C_Item, C_UnitAuras

local Consumables = {}
ns.Consumables = Consumables

-- Item ID -> { kind, health, mana, level }, generated for each build; a GameData set so Self Test
-- says when the client no longer has one.
local RESTORES = ns.GameData.New("restores", ns.TableData and ns.TableData.restores or {},
    { kind = "item", label = "Health and mana items" })

---What an item gives back, when it only gives back health or mana: its kind ("potion" at once,
---"stone" a healthstone or mana gem, "food" food or drink, "conjured" a Mage's food or drink), the
---health and the mana (at once, or every 5 seconds for food), and the level it needs.
---@param itemID number
---@return string|nil kind
---@return number health
---@return number mana
---@return number level
function Consumables.Info(itemID)
    local entry = itemID and RESTORES:Get(itemID)
    if type(entry) ~= "table" then
        return nil, 0, 0, 0
    end
    return entry[1], entry[2] or 0, entry[3] or 0, entry[4] or 0
end

-- The level an item needs: the game's, once it has the item's info, else the tables'.
local function levelOf(itemID, fallback)
    if C_Item and C_Item.GetItemInfo then
        local level = select(5, C_Item.GetItemInfo(itemID))
        if ns.IsNumber(level) then
            return level
        end
    end
    return fallback
end

---The items in the bags that only give back health or mana, one entry per item however many
---stacks: { id, kind, health, mana, level, count }, by ID.
---@return table[]
function Consumables.InBags()
    local byID, list = {}, {}
    ns.Bags.Each(function(_, _, info)
        local id = info and info.itemID
        if ns.IsNumber(id) then
            local entry = byID[id]
            if entry == nil then
                local kind, health, mana, level = Consumables.Info(id)
                entry = kind and { id = id, kind = kind, health = health, mana = mana,
                    level = levelOf(id, level), count = 0 } or false
                byID[id] = entry
                if entry then
                    list[#list + 1] = entry
                end
            end
            if entry then
                local count = info.stackCount
                entry.count = entry.count + (ns.IsNumber(count) and count or 1)
            end
        end
    end)
    sort(list, function(a, b) return a.id < b.id end)
    return list
end

---The strongest of `items` (InBags' entries) of a kind in `kinds` that gives `stat` ("health" or
---"mana") and that a character of `level` can use. A tie goes to the smaller count, so a stack
---runs out instead of two being kept, then the lower ID.
---@param items table[]
---@param stat string "health" or "mana"
---@param kinds table<string, boolean>
---@param level number
---@return table|nil entry
function Consumables.Best(items, stat, kinds, level)
    local best
    for _, item in ipairs(items) do
        local amount = item[stat] or 0
        if kinds[item.kind] and amount > 0 and (item.level or 0) <= level and (item.count or 1) > 0 then
            local bestAmount = best and best[stat]
            if not best or amount > bestAmount
                or amount == bestAmount and ((item.count or 1) < (best.count or 1)
                    or (item.count or 1) == (best.count or 1) and item.id < best.id) then
                best = item
            end
        end
    end
    return best
end

local STONES, POTIONS = { stone = true }, { potion = true }
local CONJURED, FOOD, ANY_FOOD = { conjured = true }, { food = true }, { food = true, conjured = true }

---What a macro that gives back `stat` uses: in combat `first` and then `second`, out of combat
---`rest`, each an InBags entry or nil. With `options.stones`, `first` is the best healthstone or
---mana gem and `second` the best potion; without, only the potion, in `first`. Out of combat it's
---food or drink, with `options.conjured` a Mage's first and plain food only without one; without,
---the stronger of the two.
---@param items table[]
---@param stat string "health" or "mana"
---@param level number
---@param options table { stones = boolean, conjured = boolean }
---@return table|nil first
---@return table|nil second
---@return table|nil rest
function Consumables.Plan(items, stat, level, options)
    local stone = options.stones and Consumables.Best(items, stat, STONES, level) or nil
    local potion = Consumables.Best(items, stat, POTIONS, level)
    local rest
    if options.conjured then
        rest = Consumables.Best(items, stat, CONJURED, level) or Consumables.Best(items, stat, FOOD, level)
    else
        rest = Consumables.Best(items, stat, ANY_FOOD, level)
    end
    if stone then
        return stone, potion, rest
    end
    return potion, nil, rest
end

-- Bandages -----------------------------------------------------------------------------------------

-- Every bandage is a Consumable (class 0) of subclass Bandage (7), Enum.ItemConsumableSubclass's,
-- and nothing else is: build 1.60.1.71139's Item table has 27 items of that class and subclass, all
-- First Aid and battleground bandages. Read from the game, so a new bandage needs nothing here.
local CONSUMABLE, BANDAGE = 0, 7

-- The debuff a bandage leaves, for a minute: "Cannot be bandaged again." 11196 is Classic's (60
-- seconds, on the one bandaged); 1305047 is a second of the same name and text in build
-- 1.60.1.71139's Spell table, with no duration, on the caster. Which one Forever's bandages put on
-- is **Unverified**, so either counts.
local BANDAGED = {
    ns.GameData.Spell(11196, "Recently Bandaged"),
    ns.GameData.Spell(1305047, "Recently Bandaged"),
}

-- How long it lasts: 11196's duration (SpellMisc duration index 3, 60 seconds, build 1.60.1.71139),
-- for timing it from the player's own bandage while combat keeps the debuff from being read.
Consumables.BANDAGED_TIME = 60

local bandages = {} -- item ID -> true or false
local bandageSpells = {} -- spell ID -> true: the use spells of the bandages seen
local spellRead = {} -- item ID -> true once its use spell was read

-- Keeps a bandage's use spell (the cast a bandage makes), so the cast says a bandage was used.
-- Tried again next time while the game hasn't the item's spell yet.
local function learnSpell(itemID)
    if spellRead[itemID] then
        return
    end
    local get = C_Item and C_Item.GetItemSpell
    if not get then
        spellRead[itemID] = true
        return
    end
    local _, spellID = get(itemID)
    if ns.IsNumber(spellID) then
        bandageSpells[spellID] = true
        spellRead[itemID] = true
    end
end

---Whether an item (an ID or link) is a bandage, from its class. False for nothing, or a secret.
---@param item number|string|nil
---@return boolean
function Consumables.IsBandage(item)
    if not (item and ns.IsReadable(item)) then
        return false
    end
    local get = C_Item and C_Item.GetItemInfoInstant
    if not get then
        return false
    end
    local itemID, _, _, _, _, classID, subclassID = get(item)
    if not ns.IsNumber(itemID) then
        return false
    end
    local known = bandages[itemID]
    if known == nil then
        known = classID == CONSUMABLE and subclassID == BANDAGE
        bandages[itemID] = known
    end
    if known then
        learnSpell(itemID)
    end
    return known
end

---Whether a spell is the use spell of a bandage seen through `IsBandage` (on the bars or in the
---bags), so a cast of it is a bandage used. False for one not seen yet, or a secret.
---@param spellID any
---@return boolean
function Consumables.IsBandageSpell(spellID)
    return ns.IsNumber(spellID) and bandageSpells[spellID] or false
end

---Whether the player can't be bandaged again yet (Recently Bandaged): true and, when it can be
---read, the time (GetTime's) it wears off; false; or nil while the player's auras can't be read
---(secret, in combat mostly). A read that throws counts as can't be read.
---@return boolean? bandaged
---@return number? expires
function Consumables.Bandaged()
    local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if not get then
        return nil
    end
    for _, spellID in ipairs(BANDAGED) do
        local ok, aura = pcall(get, spellID)
        if not (ok and ns.IsReadable(aura)) then
            return nil
        end
        if aura then
            local expires = aura.expirationTime
            return true, ns.IsNumber(expires) and expires > 0 and expires or nil
        end
    end
    return false
end

-- Well Fed -----------------------------------------------------------------------------------------

-- Item ID -> { level, itemLevel }: the food and drink that make you Well Fed once you've eaten for
-- 10 seconds, generated for each build. And every aura named Well Fed, by spell ID. GameData sets,
-- so Self Test says when the client no longer has one.
local WELL_FED_FOODS = ns.GameData.New("wellFedFoods", ns.TableData and ns.TableData.wellFedFoods or {},
    { kind = "item", label = "Well Fed food" })
local WELL_FED_AURAS = ns.GameData.New("wellFedAuras", ns.TableData and ns.TableData.wellFedAuras or {},
    { kind = "spell", label = "Well Fed auras" })

---Whether an item makes you Well Fed: the level it needs and its item level, or nil.
---@param itemID number
---@return number|nil level
---@return number itemLevel
function Consumables.WellFedInfo(itemID)
    local entry = itemID and WELL_FED_FOODS:Get(itemID)
    if type(entry) ~= "table" then
        return nil, 0
    end
    return entry[1] or 0, entry[2] or 0
end

---The food in the bags that makes you Well Fed, one entry per item however many stacks:
---{ id, level, itemLevel, count }, by ID.
---@return table[]
function Consumables.WellFedInBags()
    local byID, list = {}, {}
    ns.Bags.Each(function(_, _, info)
        local id = info and info.itemID
        if ns.IsNumber(id) then
            local entry = byID[id]
            if entry == nil then
                local level, itemLevel = Consumables.WellFedInfo(id)
                entry = level and { id = id, level = levelOf(id, level), itemLevel = itemLevel, count = 0 }
                    or false
                byID[id] = entry
                if entry then
                    list[#list + 1] = entry
                end
            end
            if entry then
                local count = info.stackCount
                entry.count = entry.count + (ns.IsNumber(count) and count or 1)
            end
        end
    end)
    sort(list, function(a, b) return a.id < b.id end)
    return list
end

---The best of `items` (WellFedInBags' entries) a character of `level` can eat: the highest item
---level, which is the stronger buff, then the smaller stack, so one runs out instead of two being
---kept, then the lower ID.
---@param items table[]
---@param level number
---@return table|nil entry
function Consumables.BestWellFed(items, level)
    local best
    for _, item in ipairs(items) do
        local count = item.count or 1
        if (item.level or 0) <= level and count > 0 then
            local itemLevel, bestLevel = item.itemLevel or 0, best and best.itemLevel or 0
            if not best or itemLevel > bestLevel
                or itemLevel == bestLevel and (count < (best.count or 1)
                    or count == (best.count or 1) and item.id < best.id) then
                best = item
            end
        end
    end
    return best
end

---Whether the player is Well Fed now, from any food: true, false, or nil while the player's auras
---can't be read (secret, in combat mostly).
---@return boolean?
function Consumables.WellFed()
    if not ns.AurasReadable() then
        return nil
    end
    local fed, unknown = false, false
    local listed = ns.EachAura("player", "HELPFUL", function(aura)
        local id = aura.spellId
        if not ns.IsNumber(id) then
            unknown = true
        elseif WELL_FED_AURAS:Get(id) then
            fed = true
        end
    end)
    if not listed then
        return nil
    end
    if fed then
        return true
    end
    if unknown then
        return nil
    end
    return false
end
