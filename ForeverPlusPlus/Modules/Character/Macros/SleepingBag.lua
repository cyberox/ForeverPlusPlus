-- Macros' Sleeping Bag: a reminder button that unrolls your sleeping bag while you're leveling and
-- don't have its experience bonus. Using a Cozy Sleeping Bag (Data/Items.lua) casts Unroll Bag;
-- resting inside for a minute gives Well-Rested, more experience, stacking to 3 (a minute each,
-- from a tracking aura, 429960, that's on you while you rest in it). The button shows out of combat
-- below the level cap while a bag is in your bags, you have no Well-Rested, you aren't resting in
-- a bag already, and the bag's cooldown is over; with Until Fully Rested, also while Well-Rested
-- has fewer than 3 stacks. Auras that can't be read (secret, in combat mostly) show nothing.
-- Whether Forever players can get the bag is Unverified: with none in the bags, the button never
-- shows.
local _, ns = ...

local pcall, next, GetTime = pcall, next, GetTime
local C_Spell, C_UnitAuras, C_Container = C_Spell, C_UnitAuras, C_Container

local L = ns.L

local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
    key = "sleepingBag", name = L.MACROS_SLEEPINGBAG, description = L.MACROS_SLEEPINGBAG_DESC,
    section = L.MACROS_SLEEPINGBAG, added = "2.0.0",
}, internal.ReminderDefaults("sleepingBag", {
    sleepingBag = false,
    sleepingBagStacks = false, -- show until Well-Rested has all 3 stacks, not only while it's missing
}, -280))

module:AddOptions({
    {
        key = "sleepingBagStacks", name = L.MACROS_SLEEPINGBAG_STACKS,
        description = L.MACROS_SLEEPINGBAG_STACKS_DESC,
    },
    internal.ReminderOptions("sleepingBag"),
})

local BAGS = ns.GameData.New("sleepingBags", ns.Data.sleepingBags, { kind = "item", label = "Sleeping bags" })
local RESTED = ns.GameData.Spell(429959, "Well-Rested")
local RESTING = ns.GameData.Spell(429960, "Well-Rested Tracking Aura") -- on you while you rest in the bag
local MOST = 3 -- Well-Rested's stacks: Unroll Bag's text, "stacking up to 3 times"
local DELAY = 0.2 -- seconds for a burst of bag and aura changes to settle
local MIN_COOLDOWN = 2 -- seconds; shorter is the global cooldown, not the bag's own

local bag -- the sleeping bag in your bags, its item ID, or nil
local ready = ns.Frames.Timer(module) -- a look again once the bag's cooldown is over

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
local function wantsRest()
    local resting = aura(RESTING)
    if resting ~= false then
        return false -- resting in one now, or unknown
    end
    local rested = aura(RESTED)
    if rested == false then
        return true
    end
    if not (rested and module.db.sleepingBagStacks) then
        return false
    end
    local stacks = rested.applications
    return ns.IsNumber(stacks) and stacks < MOST
end

-- The seconds until the bag's cooldown is over, or nil when it isn't cooling down.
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

local function restedName()
    local name = C_Spell.GetSpellName and C_Spell.GetSpellName(RESTED)
    return ns.IsText(name, true) and name or L.MACROS_SLEEPINGBAG
end

local reminder
reminder = internal.NewReminder(module, {
    prefix = "sleepingBag",
    label = L.MACROS_SLEEPINGBAG_BUTTON,
    on = function()
        return module.enabled
    end,
    pick = function()
        if not (bag and internal.Leveling() and wantsRest()) then
            return nil
        end
        local wait = cooldownLeft(bag)
        if wait then
            ready:Start(wait + 0.5, reminder.Sync)
            return nil
        end
        return { item = bag, line = restedName() }
    end,
    sample = function()
        return { item = bag or next(ns.Data.sleepingBags), line = restedName() }
    end,
})
module.preview = reminder.preview

local function refresh()
    if not module.enabled then
        return
    end
    bag = ns.Bags.Each(function(_, _, info)
        local id = info and info.itemID
        if ns.IsNumber(id) and BAGS:Get(id) then
            return id
        end
    end)
    reminder.Sync()
end

local queue = ns.Frames.Coalesce(refresh, DELAY, module)
-- The button alone, for a change that leaves the bags as they are (an aura, dying, the bag's name).
local sync = ns.Frames.Coalesce(function() reminder.Sync() end, DELAY, module)

function module:OnEnable()
    bag = nil
    self:On("BAG_UPDATE_DELAYED", queue)
    self:On("BAG_UPDATE_COOLDOWN", sync)
    self:On("PLAYER_LEVEL_UP", sync)
    self:On("PLAYER_REGEN_ENABLED", sync)
    self:On("GET_ITEM_INFO_RECEIVED", sync)
    self:On("PLAYER_DEAD", sync)
    self:On("PLAYER_ALIVE", sync)
    self:On("PLAYER_UNGHOST", sync)
    self:OnUnit("UNIT_AURA", { "player" }, sync)
    reminder.Want()
    queue()
end

function module:OnDisable()
    bag = nil
    reminder.Want()
end

function module:OnOptionChanged(key)
    if not reminder.OptionChanged(key) then
        sync()
    end
end
