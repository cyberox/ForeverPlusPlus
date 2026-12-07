-- Macros' Food Buff: a macro that eats the best food in your bags that makes you Well Fed, and a
-- reminder button that eats it while you aren't. Forever's cooked food and drink make you Well Fed
-- once you've eaten for 10 seconds, and while leveling a second buff goes with it, Well Fed XP
-- Boost (spell 1243969, more experience from kills). The client's tables don't say what gives that
-- one (the server does, beside Well Fed), so missing the boost counts as missing Well Fed.
--
-- The foods come from the client's tables (Lib/Generated/WellFed.lua, through Lib/Consumables.lua):
-- the best is the highest item level your level can eat. The macro is
--
--   #showtooltip
--   /use [nocombat] item:FOOD
--
-- rewritten out of combat when the bags or your level change; with no such food, its buttons show
-- a red X. Being Well Fed is read from any aura named Well Fed, whatever gave it. The button shows
-- out of combat while you aren't Well Fed and have such food, and with Only While Leveling, only
-- below the level cap.
local _, ns = ...

local C_Spell, UnitLevel = C_Spell, UnitLevel

local L = ns.L
local Consumables = ns.Consumables

local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
    key = "foodBuff", name = L.MACROS_FOODBUFF, description = L.MACROS_FOODBUFF_DESC,
    section = L.MACROS_FOODBUFF, added = "2.0.0",
}, internal.ReminderDefaults("foodBuff", {
    foodBuff = false,
    foodBuffReminder = true, -- the button that eats while you aren't Well Fed
    foodBuffLeveling = true, -- the button only below the level cap
}, -230))

module:AddOptions({
    {
        key = "foodBuffReminder", name = L.MACROS_SMARTBUFF_REMINDER,
        description = L.MACROS_FOODBUFF_REMINDER_DESC, section = L.MACROS_SMARTBUFF_REMINDER,
    },
    {
        key = "foodBuffLeveling", name = L.MACROS_FOODBUFF_LEVELING,
        description = L.MACROS_FOODBUFF_LEVELING_DESC, requires = "foodBuffReminder",
        section = L.MACROS_SMARTBUFF_REMINDER,
    },
    internal.ReminderOptions("foodBuff", "foodBuffReminder"),
})

local NAME = L.MACROS_FOODBUFF_MACRO -- the macro's name, at most 16 letters
local DELAY = 0.2 -- seconds for a burst of bag and aura changes to settle
-- The Well Fed aura Forever's foods give, for its name in the player's language under the item's.
local WELL_FED = ns.GameData.Spell(1248406, "Well Fed")

local written -- the text refresh last wrote, so our own edit's UPDATE_MACROS passes
local levelSeen = 0 -- PLAYER_LEVEL_UP's level, which UnitLevel can lag behind
local best -- the food the macro eats now: a WellFedInBags entry, or nil

local function level()
    local now = UnitLevel("player")
    now = ns.IsNumber(now) and now or 0
    return now > levelSeen and now or levelSeen
end

local function wellFedName()
    local name = C_Spell.GetSpellName and C_Spell.GetSpellName(WELL_FED)
    return ns.IsText(name, true) and name or L.MACROS_FOODBUFF
end

local reminder = internal.NewReminder(module, {
    prefix = "foodBuff",
    label = L.MACROS_FOODBUFF_BUTTON,
    on = function()
        return module.enabled and module.db.foodBuffReminder and true or false
    end,
    pick = function()
        if not best or (module.db.foodBuffLeveling and not internal.Leveling()) then
            return nil
        end
        -- Only when sure: unknown (secret) auras show nothing.
        if Consumables.WellFed() ~= false then
            return nil
        end
        return { item = best.id, line = wellFedName() }
    end,
    sample = function()
        return { item = best and best.id, line = wellFedName() }
    end,
})
module.preview = reminder.preview

local function refresh()
    if not module.enabled then
        return
    end
    best = Consumables.BestWellFed(Consumables.WellFedInBags(), level())
    if internal.Ready() then
        internal.Want(NAME)
        local text = best and ("#showtooltip\n/use [nocombat] item:" .. best.id) or "#showtooltip"
        if internal.Write(NAME, text) then
            written = text
            internal.Mark(NAME, not best and "none" or nil)
        end
    end
    reminder.Sync()
end

local queue = ns.Frames.Coalesce(refresh, DELAY, module)
-- The button alone, for a change that leaves the macro as it is (an aura, dying, the item's name).
local sync = ns.Frames.Coalesce(function() reminder.Sync() end, DELAY, module)

-- Deleted or edited by hand: made again. Our own EditMacro fires this too, and needs nothing.
local function onMacros()
    if not (written and internal.Holds(NAME, written)) then
        queue()
    end
end

local function onLevel(_, newLevel)
    if ns.IsNumber(newLevel) then
        levelSeen = newLevel
    end
    queue()
end

function module:OnReady()
    queue()
end

function module:OnEnable()
    written, levelSeen, best = nil, 0, nil
    internal.Want(NAME) -- now: turned off and on in combat, the waiting delete leaves the macro
    self:On("BAG_UPDATE_DELAYED", queue)
    self:On("PLAYER_LEVEL_UP", onLevel)
    self:On("PLAYER_REGEN_ENABLED", queue)
    self:On("UPDATE_MACROS", onMacros)
    self:On("GET_ITEM_INFO_RECEIVED", sync) -- the food's name, for the button
    self:On("PLAYER_DEAD", sync)
    self:On("PLAYER_ALIVE", sync)
    self:On("PLAYER_UNGHOST", sync)
    self:OnUnit("UNIT_AURA", { "player" }, sync)
    reminder.Want()
    queue()
end

function module:OnDisable()
    written, best = nil, nil
    internal.Delete(NAME)
    reminder.Want()
end

function module:OnOptionChanged(key)
    if reminder.OptionChanged(key) then
        return
    end
    if key == "foodBuffReminder" then
        reminder.Want()
    end
    queue()
end

macros.actions[#macros.actions + 1] = {
    name = L.MACROS_FOODBUFF_PICKUP, button = L.MACROS_PICKUP_BUTTON,
    description = L.MACROS_FOODBUFF_PICKUP_DESC, section = module.section, -- atop the part's rows
    fn = function()
        internal.Pickup(NAME, refresh)
    end,
}
