-- Macros' Smart Buff after the buffs: Elixirs and Stones' elixirs and weapon stones, Food Buff's
-- food, and Sleeping Bag's bag, which the macro uses out of combat once nobody needs a buff from
-- you (SmartBuff.lua writes them as its `[nocombat] item:ID` clause). Elixirs and stones first, then
-- food, then the bag: an elixir is a moment's drink, a stone a few seconds' cast, food 10 seconds
-- sitting that a cast would cut short, and the bag a minute's rest that anything else ends, so
-- nothing undoes the one before.
--
-- Elixirs and Stones: the best elixir in your bags (Lib/Consumables.lua: the highest item level
-- your level can drink) that raises nothing an elixir on you raises now, since the game replaces an
-- elixir with another of the same stat, and none that only the other role wants (ROLES); then the
-- best sharpening stone or weightstone that goes on a weapon of yours without a temporary buff,
-- main hand first. The macro's second line, `/use [nocombat] 16` (or 17), puts the stone on that
-- weapon. Whether Forever's elixirs stack as Classic's do (one of each stat) is Unverified.
--
-- Food Buff: the best food in your bags that makes you Well Fed (Lib/Consumables.lua: the highest
-- item level your level can eat), while you aren't. Forever's cooked food and drink make you Well
-- Fed once you've eaten for 10 seconds, and while leveling a second buff goes with it, Well Fed XP
-- Boost (spell 1243969, more experience from kills). The client's tables don't say what gives that
-- one (the server does, beside Well Fed), so missing the boost counts as missing Well Fed. With Only
-- While Leveling, only below the level cap.
--
-- Sleeping Bag: using a Cozy Sleeping Bag (Data/Items.lua) casts Unroll Bag; resting inside for a
-- minute gives Well-Rested, more experience, stacking to 3 (a minute each, from a tracking aura,
-- 429960, that's on you while you rest in it). It's used below the level cap while a bag is in
-- your bags, you have no Well-Rested, you aren't resting in a bag already, and the bag's cooldown is
-- over; with Until Fully Rested, also while Well-Rested has fewer than 3 stacks. Whether Forever
-- players can get the bag is Unverified: with none in the bags, it's never used.
--
-- Auras that can't be read (secret, in combat mostly) count as there, so nothing is used for them.
local _, ns = ...

local pcall, next, huge, min, ipairs, GetTime = pcall, next, math.huge, math.min, ipairs, GetTime
local C_UnitAuras, C_Container, UnitLevel = C_UnitAuras, C_Container, UnitLevel
local UnitClass, GetInventoryItemLink = UnitClass, GetInventoryItemLink
local IsXPUserDisabled, GetMaxPlayerLevel = IsXPUserDisabled, GetMaxPlayerLevel

local Consumables = ns.Consumables
local internal = ns.modules.Macros.internal

-- The Well Fed aura Forever's foods give, for its name in the player's language on the button.
local WELL_FED = ns.GameData.Spell(1248406, "Well Fed")
local BAGS = ns.GameData.New("sleepingBags", ns.Data.sleepingBags, { kind = "item", label = "Sleeping bags" })
local RESTED = ns.GameData.Spell(429959, "Well-Rested")
local RESTING = ns.GameData.Spell(429960, "Well-Rested Tracking Aura") -- on you while you rest in the bag
local MOST = 3 -- Well-Rested's stacks: Unroll Bag's text, "stacking up to 3 times"
local MIN_COOLDOWN = 2 -- seconds; shorter is the global cooldown, not the bag's own

local levelSeen = 0 -- PLAYER_LEVEL_UP's level, which UnitLevel can lag behind

---Notes the level PLAYER_LEVEL_UP gave, or forgets it with nil (the part turning off).
---@param level? number
function internal.SeeLevel(level)
    levelSeen = ns.IsNumber(level) and level or 0
end

-- Whether you're still leveling: below the level cap, with experience gains on. A level that can't
-- be read counts as leveling.
local function leveling()
    if IsXPUserDisabled and IsXPUserDisabled() then
        return false
    end
    local level = UnitLevel("player")
    local cap = GetMaxPlayerLevel and GetMaxPlayerLevel()
    return not (ns.IsNumber(level) and ns.IsNumber(cap) and level >= cap)
end

local function playerLevel()
    local now = UnitLevel("player")
    now = ns.IsNumber(now) and now or 0
    return now > levelSeen and now or levelSeen
end

-- An aura of yours by spell ID: the aura, false for none, or nil when it can't be read.
local function aura(spellID)
    local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
    if not (get and ns.AurasReadable()) then
        return nil
    end
    local ok, found = pcall(get, spellID)
    if not (ok and ns.IsReadable(found)) then
        return nil
    end
    return found or false
end

-- Whether you'd gain from unrolling the bag now: true, or false when you're rested enough or it
-- can't be told.
local function wantsRest(db)
    if aura(RESTING) ~= false then
        return false -- resting in one now, or unknown
    end
    local rested = aura(RESTED)
    if rested == false then
        return true
    end
    if not (rested and db.smartBuffBagStacks) then
        return false
    end
    local stacks = rested.applications
    return ns.IsNumber(stacks) and stacks < MOST
end

-- The seconds until an item's cooldown is over, or nil when it isn't cooling down.
local function cooldownLeft(itemID)
    if not (C_Container and C_Container.GetItemCooldown) then
        return nil
    end
    local start, duration, enable = C_Container.GetItemCooldown(itemID)
    if not (ns.IsNumber(start) and ns.IsNumber(duration) and ns.IsReadable(enable))
        or enable == 0 or enable == false or start <= 0 or duration <= MIN_COOLDOWN then
        return nil
    end
    local left = start + duration - GetTime()
    return left > 0 and left or nil
end

-- The sleeping bag in your bags, its item ID, or nil.
local function bagInBags()
    return ns.Bags.Each(function(_, _, info)
        local id = info and info.itemID
        if ns.IsNumber(id) and BAGS:Get(id) then
            return id
        end
    end)
end

-- Elixirs and Stones: whom an elixir is for, by class. Warriors and Rogues use no mana, and Mages,
-- Priests, and Warlocks fight with spells; anyone else (a hybrid, a Hunter) takes either kind.
local ROLES = { WARRIOR = "physical", ROGUE = "physical", MAGE = "mana", PRIEST = "mana", WARLOCK = "mana" }
local WEAPON_SLOTS = { 16, 17 } -- main hand, off hand

-- The best elixir in your bags to drink now (Lib/Consumables.lua's rule), as a choice, or nil.
-- Nothing while your auras can't all be read: a buff that's already on is never wasted.
local function elixirChoice(level)
    local active = Consumables.ElixirKinds()
    if not active then
        return nil
    end
    local _, class = UnitClass("player")
    local best = Consumables.BestElixir(Consumables.ElixirsInBags(), level, active,
        ns.IsText(class) and ROLES[class] or nil)
    return best and { item = best.id, unit = "player", id = best.spell, buff = "elixir" } or nil
end

-- The best stone in your bags for a weapon without a temporary buff, main hand first, as a choice
-- with the `slot` it goes on, or nil. A weapon with a Use: effect is passed over, as the macro's
-- `/use` of its slot would use that instead when the stone isn't cast. The second result is when
-- to look again, in seconds: the soonest weapon buff running out.
local function stoneChoice(level)
    local items, wait = nil, huge
    for _, slot in ipairs(WEAPON_SLOTS) do
        local subclass = ns.Equipment.WeaponSubclass(slot)
        local left = subclass and ns.Equipment.WeaponBuffLeft(slot)
        if left then
            wait = left > 0 and min(wait, left / 1000) or wait
        elseif subclass and ns.Equipment.HasUse(GetInventoryItemLink("player", slot)) == false then
            items = items or Consumables.StonesInBags()
            local best = Consumables.BestStone(items, level, subclass)
            if best then
                return { item = best.id, unit = "player", id = best.id, buff = "stone", slot = slot }, wait
            end
        end
    end
    return nil, wait
end

local restChoice -- below

---What you use once nobody needs a buff, as { item, unit, id, buff, slot }: `id` the aura it gives,
---for the button's line, `buff` "elixir", "stone", "food", or "bag", what a right click on the
---Reminder Button hides, and for a stone the weapon `slot` it goes on. Elixirs and stones first,
---then food, then the bag. The second result is when to look again, in seconds: a weapon's buff
---running out, or the bag's cooldown ending. Out of combat only, where your auras can be read.
---@param db table Smart Buff's settings
---@param skip? table a set of "elixir", "stone", "food", and "bag", the Reminder Button's hidden ones
---@return table? choice
---@return number wait
function internal.ItemChoice(db, skip)
    local soonest = huge
    if db.smartBuffElixirs then
        local level = playerLevel()
        local elixir = not (skip and skip.elixir) and elixirChoice(level)
        if elixir then
            return elixir, huge
        end
        if not (skip and skip.stone) then
            local stone, wait = stoneChoice(level)
            if stone then
                return stone, huge
            end
            soonest = wait
        end
    end
    local choice, wait = restChoice(db, skip)
    return choice, min(soonest, wait)
end

-- Food Buff's food, then Sleeping Bag's bag, as ItemChoice gives them.
function restChoice(db, skip)
    if db.smartBuffFood and not (skip and skip.food)
        and not (db.smartBuffFoodLeveling and not leveling())
        and Consumables.WellFed() == false then -- only when sure: unknown (secret) gives nothing
        local best = Consumables.BestWellFed(Consumables.WellFedInBags(), playerLevel())
        if best then
            return { item = best.id, unit = "player", id = WELL_FED, buff = "food" }, huge
        end
    end
    if db.smartBuffBag and not (skip and skip.bag) and leveling() and wantsRest(db) then
        local bag = bagInBags()
        local wait = bag and cooldownLeft(bag)
        if wait then
            return nil, wait
        end
        if bag then
            return { item = bag, unit = "player", id = RESTED, buff = "bag" }, huge
        end
    end
    return nil, huge
end

---A sample for the Settings preview while there's nothing of yours to show: the elixir, food, or
---sleeping bag in your bags, else any that the game knows, as ItemChoice gives them. Nil with all
---three off.
---@param db table Smart Buff's settings
---@return table? choice
function internal.ItemSample(db)
    if db.smartBuffElixirs then
        local best = Consumables.BestElixir(Consumables.ElixirsInBags(), playerLevel(), {})
        local id = best and best.id or next(ns.TableData and ns.TableData.elixirs or {})
        if id then
            local _, _, spell = Consumables.ElixirInfo(id)
            return { item = id, unit = "player", id = spell, buff = "elixir" }
        end
    end
    if db.smartBuffFood then
        local best = Consumables.BestWellFed(Consumables.WellFedInBags(), playerLevel())
        local id = best and best.id or next(ns.TableData and ns.TableData.wellFedFoods or {})
        if id then
            return { item = id, unit = "player", id = WELL_FED, buff = "food" }
        end
    end
    if db.smartBuffBag then
        return { item = bagInBags() or next(ns.Data.sleepingBags), unit = "player", id = RESTED, buff = "bag" }
    end
    return nil
end
