-- Macros' Health and Mana: two macros, Health and Mana, that use the best item in your bags for
-- each, as Lib/Consumables.lua picks it. In combat: a healthstone (or mana gem), then a potion;
-- out of combat: a Mage's conjured food (or water), then plain food or drink, never one that makes
-- you Well Fed. Each is the strongest your level can use.
--
-- A macro can't change in combat, so the switch is in the macro itself:
--
--   #showtooltip
--   /use [combat] item:STONE; item:FOOD
--   /use [combat] item:POTION
--
-- A press in combat tries the stone, then the potion. The two are on cooldowns of their own (the
-- client's tables give potions one category and healthstones, mana gems, and a few roots
-- another), so a stone used up or cooling down leaves the potion to the second line. #showtooltip
-- shows the first line's item. The macro is rewritten out of combat whenever the bags or your
-- level change; a change in combat waits for it to end. With nothing to use, its buttons show a
-- red X. The Mana macro uses nothing on a character without mana.
local _, ns = ...

local ipairs, format, concat = ipairs, string.format, table.concat
local UnitLevel, UnitPowerMax, Enum = UnitLevel, UnitPowerMax, Enum

local L = ns.L
local Consumables = ns.Consumables

local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
    key = "restore", name = L.MACROS_RESTORE, description = L.MACROS_RESTORE_DESC,
    section = L.MACROS_RESTORE, added = "1.10.0",
}, {
    restore = false,
    restoreHealth = true, -- keep the Health macro
    restoreMana = true, -- keep the Mana macro
    restoreStones = true, -- a healthstone or mana gem before a potion in combat
    restoreConjured = true, -- a Mage's food or water before any other out of combat
})

module:AddOptions({
    { key = "restoreHealth", name = L.MACROS_RESTORE_HEALTH, description = L.MACROS_RESTORE_HEALTH_DESC },
    { key = "restoreMana", name = L.MACROS_RESTORE_MANA, description = L.MACROS_RESTORE_MANA_DESC },
    { key = "restoreStones", name = L.MACROS_RESTORE_STONES, description = L.MACROS_RESTORE_STONES_DESC },
    {
        key = "restoreConjured", name = L.MACROS_RESTORE_CONJURED,
        description = L.MACROS_RESTORE_CONJURED_DESC,
    },
})

local DELAY = 0.2 -- seconds for a burst of bag changes to settle
-- Each macro: what it gives back, its name (at most 16 letters), and the option that keeps it.
local MACROS = {
    { stat = "health", name = L.MACROS_RESTORE_HEALTH_MACRO, key = "restoreHealth" },
    { stat = "mana", name = L.MACROS_RESTORE_MANA_MACRO, key = "restoreMana" },
}

local written = {} -- macro name -> the text refresh last wrote, so our own edit's UPDATE_MACROS passes
local levelSeen = 0 -- PLAYER_LEVEL_UP's level, which UnitLevel can lag behind

-- Whether you have mana at all. A Druid in a form still has it. Unknown (secret) counts as yes:
-- the macro then only finds nothing to use.
local function hasMana()
    local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
    local most = UnitPowerMax("player", mana)
    return not (ns.IsNumber(most) and most == 0)
end

local function level()
    local now = UnitLevel("player")
    now = ns.IsNumber(now) and now or 0
    return now > levelSeen and now or levelSeen
end

local function use(entry)
    return "item:" .. entry.id
end

-- The macro's text: in combat `first` then `second`, out of combat `rest`. Well under the game's
-- 255 letters: three IDs and the conditions.
local function body(first, second, rest)
    local lines = { "#showtooltip" }
    if first and rest then
        lines[#lines + 1] = format("/use [combat] %s; %s", use(first), use(rest))
    elseif first then
        lines[#lines + 1] = "/use [combat] " .. use(first)
    elseif rest then
        lines[#lines + 1] = "/use [nocombat] " .. use(rest)
    end
    if second then
        lines[#lines + 1] = "/use [combat] " .. use(second)
    end
    return concat(lines, "\n")
end

local function refresh()
    if not module.enabled or not internal.Ready() then
        return
    end
    local db = module.db
    local items = Consumables.InBags()
    local options = { stones = db.restoreStones, conjured = db.restoreConjured }
    for _, macro in ipairs(MACROS) do
        if db[macro.key] then
            internal.Want(macro.name)
            local first, second, rest
            if macro.stat == "health" or hasMana() then
                first, second, rest = Consumables.Plan(items, macro.stat, level(), options)
            end
            local text = body(first, second, rest)
            if internal.Write(macro.name, text) then
                written[macro.name] = text
                internal.Mark(macro.name, not (first or second or rest) and "none" or nil)
            end
        end
    end
end

local queue = ns.Frames.Coalesce(refresh, DELAY, module)

-- Deleted or edited by hand: made again. Our own EditMacro fires this too, and needs nothing.
local function onMacros()
    for _, macro in ipairs(MACROS) do
        local text = written[macro.name]
        if module.db[macro.key] and not (text and internal.Holds(macro.name, text)) then
            queue()
            return
        end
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
    written, levelSeen = {}, 0
    -- Now, not once written: turned off and on in combat, the delete waiting for combat to end
    -- would otherwise empty the macros' action bar slots.
    for _, macro in ipairs(MACROS) do
        if self.db[macro.key] then
            internal.Want(macro.name)
        end
    end
    self:On("BAG_UPDATE_DELAYED", queue)
    self:On("PLAYER_LEVEL_UP", onLevel)
    self:On("PLAYER_REGEN_ENABLED", queue)
    self:On("UPDATE_MACROS", onMacros)
    queue()
end

function module:OnDisable()
    written = {}
    for _, macro in ipairs(MACROS) do
        internal.Delete(macro.name)
    end
end

function module:OnOptionChanged(key)
    for _, macro in ipairs(MACROS) do
        if key == macro.key then
            if self.db[key] then
                internal.Want(macro.name)
            else
                written[macro.name] = nil
                internal.Delete(macro.name)
            end
        end
    end
    queue()
end

for _, macro in ipairs(MACROS) do
    macros.actions[#macros.actions + 1] = {
        name = macro.stat == "health" and L.MACROS_RESTORE_HEALTH or L.MACROS_RESTORE_MANA,
        button = L.MACROS_PICKUP_BUTTON,
        description = macro.stat == "health" and L.MACROS_RESTORE_HEALTH_PICKUP_DESC
            or L.MACROS_RESTORE_MANA_PICKUP_DESC,
        section = module.section, -- atop the part's rows
        fn = function()
            internal.Pickup(macro.name, refresh)
        end,
    }
end
