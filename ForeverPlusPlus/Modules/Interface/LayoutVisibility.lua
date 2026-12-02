-- Layout Visibility: what shows in the Edit Mode layout in use, in one list, each layout with
-- its own choices. Asked for by xh43k, who keeps one Forever++ profile for two layouts and wanted
-- the layout, not the profile, to say what's hidden.
--
-- The list is two kinds of row, and neither hides anything itself:
--
-- Edit Mode's own (`BLIZZARD`). The game already saves, in each layout, when an action bar, the
-- Cooldown Manager, the Personal Resource Display, the Swing Timer, and the Damage Meter show:
-- the Visible dropdown of each in Edit Mode (EditModeSettingDisplayInfo and the preset layouts in
-- Gethe/wow-ui-source `forever`, read 2026-12-02). A row here is that same setting, read from the
-- layout and written back into it (Lib/EditMode's `Setting` and `SaveSettings`), so this page and
-- Edit Mode never disagree. A layout of Blizzard's own can't be changed, and nothing can be saved
-- while Edit Mode is open, so the rows are greyed out then. The Cooldown Manager's four parts and
-- the three swing timer bars are one row each, written into every part the layout has.
--
-- Ours (`OURS`). Edit Mode has no such setting for the menu, the bags, and the player and target
-- frames; Hide Bag and Menu Bars and Hide Unit Frames hide those. A row here is that module's own
-- checkbox, with the module turned on while a layout hides any of its frames and off while it
-- hides none. What's hidden is remembered for the layout in use whenever it changes, here or on
-- that module's page, and set again when the layout comes back into use, as Shared Edit Mode
-- Layout remembers a layout. A layout with nothing remembered takes what's hidden now. How a
-- frame is hidden (on mouseover, in combat) stays that module's, the same in every layout.
--
-- The layout in use is read from EDIT_MODE_LAYOUTS_UPDATED, a frame later (see Shared Edit Mode
-- Layout), and never as the module turns on: at login and on a profile switch the other modules
-- are still being turned on.
local _, ns = ...

local _G, ipairs, pairs, type, format = _G, ipairs, pairs, type, string.format
local InCombatLockdown, GetTime = InCombatLockdown, GetTime

local L = ns.L
local EditMode = ns.EditMode

-- The frames another module of ours hides: the option here, that module, and its checkbox.
local OURS = {
    { key = "micro", module = "HideMenuBars", option = "micro", name = L.HIDEMENUBARS_MICRO,
        title = L.HIDEMENUBARS_TITLE },
    { key = "bags", module = "HideMenuBars", option = "bags", name = L.HIDEMENUBARS_BAGS,
        title = L.HIDEMENUBARS_TITLE },
    { key = "player", module = "HideUnitFrames", option = "player", name = L.HIDEUNITFRAMES_PLAYER,
        title = L.HIDEFRAMES_TITLE },
    { key = "target", module = "HideUnitFrames", option = "target", name = L.HIDEUNITFRAMES_TARGET,
        title = L.HIDEFRAMES_TITLE },
}

-- Each kind of Edit Mode system with a Visible setting: the names of its system, its setting, and
-- its values in `Enum`, and our choice for each value. Looked up by name the first time one is
-- needed, since a patch can renumber them.
local KINDS = {
    bar = { system = "ActionBar", settings = "EditModeActionBarSetting", setting = "VisibleSetting",
        values = "ActionBarVisibleSetting",
        choices = { { "always", "Always" }, { "combat", "InCombat" }, { "nocombat", "OutOfCombat" },
            { "hidden", "Hidden" } } },
    cooldowns = { system = "CooldownViewer", settings = "EditModeCooldownViewerSetting", setting = "VisibleSetting",
        values = "CooldownViewerVisibleSetting",
        choices = { { "always", "Always" }, { "combat", "InCombat" }, { "hidden", "Hidden" } } },
    resource = { system = "PersonalResourceDisplay", settings = "EditModePersonalResourceDisplaySetting",
        setting = "VisibleSetting", values = "PersonalResourceDisplayVisibleSetting",
        choices = { { "always", "Always" }, { "combat", "InCombat" }, { "hidden", "Hidden" } } },
    swing = { system = "SwingTimer", settings = "EditModeSwingTimerSetting", setting = "Visibility",
        values = "EditModeSwingTimerVisibility",
        choices = { { "always", "Always" }, { "combat", "InCombat" }, { "hidden", "Hidden" } } },
    meter = { system = "DamageMeter", settings = "EditModeDamageMeterSetting", setting = "Visibility",
        values = "DamageMeterVisibility",
        choices = { { "always", "Always" }, { "combat", "InCombat" }, { "group", "InGroup" },
            { "hidden", "Hidden" } } },
}
local CHOICE_NAMES = {
    always = L.LAYOUTVIS_ALWAYS, combat = L.LAYOUTVIS_IN_COMBAT, nocombat = L.LAYOUTVIS_OUT_OF_COMBAT,
    group = L.LAYOUTVIS_IN_GROUP, hidden = L.LAYOUTVIS_HIDDEN,
}

-- Edit Mode's own rows. `indices` are the system's frames a row stands for, as the game numbers
-- them (Enum.EditModeActionBarSystemIndices: Bar2 to ExtraBar3 are 2 to 8; the Cooldown Manager's
-- parts 1 to 4; the swing timers 1 to 3); a row with none is a system with one frame. The main
-- action bar has no Visible setting.
local BLIZZARD = {}
for bar = 2, 8 do
    BLIZZARD[#BLIZZARD + 1] = { key = "bar" .. bar, kind = KINDS.bar, indices = { bar },
        name = format(L.LAYOUTVIS_ACTION_BAR, bar), description = L.LAYOUTVIS_EDITMODE_DESC }
end
BLIZZARD[#BLIZZARD + 1] = { key = "cooldowns", kind = KINDS.cooldowns, indices = { 1, 2, 3, 4 },
    name = L.LAYOUTVIS_COOLDOWN_MANAGER, description = L.LAYOUTVIS_PARTS_DESC }
BLIZZARD[#BLIZZARD + 1] = { key = "resource", kind = KINDS.resource,
    name = L.LAYOUTVIS_PERSONAL_RESOURCE, description = L.LAYOUTVIS_EDITMODE_DESC }
BLIZZARD[#BLIZZARD + 1] = { key = "swing", kind = KINDS.swing, indices = { 1, 2, 3 },
    name = L.LAYOUTVIS_SWING_TIMER, description = L.LAYOUTVIS_PARTS_DESC }
BLIZZARD[#BLIZZARD + 1] = { key = "meter", kind = KINDS.meter,
    name = L.LAYOUTVIS_DAMAGE_METER, description = L.LAYOUTVIS_EDITMODE_DESC }

local defaults = {
    enabled = false,
    -- A layout's key (Lib/EditMode's `Layouts`) -> { an OURS key = whether that frame is hidden in
    -- it }. Data each profile has its own of, since what it sets is the profile's.
    layouts = {},
}
for _, row in ipairs(OURS) do
    defaults[row.key] = false
end
for _, row in ipairs(BLIZZARD) do
    defaults[row.key] = "always"
end

local module = ns.NewModule("LayoutVisibility", L.LAYOUTVIS_DESC, defaults)
module.title = L.LAYOUTVIS_TITLE
module.category = "interface"
module.added = "1.11.0"
module.perProfile = { layouts = true }

function module:IsAvailable()
    local C = _G.C_EditMode
    return C ~= nil and C.GetLayouts ~= nil
end

-- The layout in use -------------------------------------------------------------------------------

-- The layout in use as last read: `{ time, layout, own }`. Reading it copies every preset, so one
-- read serves a whole page of rows: good for the frame it was made in, and while the module is
-- on, until the game says the layouts changed.
local cache
local function current()
    local now = GetTime()
    if not cache or (cache.time ~= now and not module.enabled) then
        local layout, own = EditMode.ActiveLayout()
        cache = { time = now, layout = layout, own = own }
    end
    return cache
end

-- A kind's numbers from `Enum`, or nil on a client without them: `id` the system, `settingId`
-- the setting, `raw` a choice -> its value, and `choice` back again.
local function resolve(kind)
    if kind.resolved == nil then
        local enum = _G.Enum
        local systems, settings, values = enum and enum.EditModeSystem, enum and enum[kind.settings],
            enum and enum[kind.values]
        local id, settingId = systems and systems[kind.system], settings and settings[kind.setting]
        kind.resolved = false
        if id ~= nil and settingId ~= nil and values then
            kind.id, kind.settingId, kind.raw, kind.choice = id, settingId, {}, {}
            for _, pair in ipairs(kind.choices) do
                local value = values[pair[2]]
                if value ~= nil then
                    kind.raw[pair[1]] = value
                    kind.choice[value] = pair[1]
                end
            end
            kind.resolved = true
        end
    end
    return kind.resolved and kind or nil
end

-- Which of a row's frames the layout has the setting for, and the first one's value. A row with
-- no `indices` gives none of the first and the value of the system's one frame.
local function inLayout(row, layout)
    local kind = resolve(row.kind)
    if not (kind and layout) then
        return nil, nil
    end
    if not row.indices then
        return nil, EditMode.Setting(layout, kind.id, nil, kind.settingId)
    end
    local found, first = {}, nil
    for _, index in ipairs(row.indices) do
        local value = EditMode.Setting(layout, kind.id, index, kind.settingId)
        if value ~= nil then
            found[#found + 1] = index
            if first == nil then
                first = value
            end
        end
    end
    return found, first
end

local refresh = ns.Frames.Coalesce(function()
    if ns.RefreshSetting then
        ns.RefreshSetting(module.name)
    end
end, 0)

local function blizzardOption(row)
    local choices = {}
    for _, pair in ipairs(row.kind.choices) do
        choices[#choices + 1] = { pair[1], CHOICE_NAMES[pair[1]] }
    end
    return {
        key = row.key, name = row.name, description = row.description, choices = choices,
        section = L.LAYOUTVIS_SECTION_EDITMODE,
        -- Only a layout of the player's own can be written, with Edit Mode closed.
        available = function()
            local state = current()
            local _, value = inLayout(row, state.layout)
            return value ~= nil and state.own == true and not EditMode.IsActive()
        end,
        needs = L.LAYOUTVIS_NEEDS,
        linked = {
            get = function()
                local kind = resolve(row.kind)
                local _, value = inLayout(row, current().layout)
                return kind and value ~= nil and kind.choice[value] or "always"
            end,
            set = function(value)
                local kind = resolve(row.kind)
                local raw = kind and kind.raw[value == nil and "always" or value]
                if raw == nil then
                    return
                end
                local waited = InCombatLockdown()
                ns.AfterCombat(function()
                    cache = nil
                    local indices = inLayout(row, current().layout)
                    if not row.indices or (indices and #indices > 0) then
                        EditMode.SaveSettings(kind.id, { [kind.settingId] = raw }, indices)
                    end
                    cache = nil -- the layout as saved
                    if waited then
                        refresh()
                    end
                end)
            end,
        },
    }
end

-- The frames our own modules hide ------------------------------------------------------------------

local targets = {} -- the modules OURS names
for _, row in ipairs(OURS) do
    targets[row.module] = true
end

-- A row's module, when this client has it and it can be turned on.
local function target(row)
    local other = ns.modules[row.module]
    if other and not other.unavailable and not other.locked then
        return other
    end
end

local function hidden(row)
    local other = target(row)
    return other ~= nil and other.enabled and other.db[row.option] and true or false
end

-- What's hidden now, by row.
local function snapshot()
    local wants = {}
    for _, row in ipairs(OURS) do
        wants[row.key] = hidden(row)
    end
    return wants
end

local applying = false -- our own changes to those modules, which aren't the player's to remember

-- Hides what `wants` says and shows the rest: each module on while it hides anything, with its
-- checkboxes as wanted, and off while it hides nothing, its checkboxes left as they were.
local function apply(wants)
    applying = true
    local on = {}
    for _, row in ipairs(OURS) do
        if target(row) then
            on[row.module] = on[row.module] or wants[row.key] == true
        end
    end
    for _, row in ipairs(OURS) do
        local other = target(row)
        local want = wants[row.key] == true
        if other and on[row.module] and (other.db[row.option] and true or false) ~= want then
            ns.SetOption(row.module, row.option, want)
        end
    end
    for name, want in pairs(on) do
        if (ns.modules[name].enabled and true or false) ~= want then
            ns.SetEnabled(name, want)
        end
    end
    applying = false
end

local seen -- the key of the layout last followed, while the module is on

local function remember()
    if seen then
        module.db.layouts[seen] = snapshot()
    end
end

local function oursOption(row)
    return {
        key = row.key, name = row.name, description = format(L.LAYOUTVIS_OURS_DESC, row.title),
        available = function() return target(row) ~= nil end,
        needs = L.SETTINGS_NEEDS_CLIENT,
        linked = {
            get = function() return hidden(row) end,
            set = function(value)
                local wants = snapshot()
                wants[row.key] = value and true or false
                apply(wants)
                remember()
            end,
        },
    }
end

module.options = {}
for _, row in ipairs(OURS) do
    module.options[#module.options + 1] = oursOption(row)
end
for _, row in ipairs(BLIZZARD) do
    module.options[#module.options + 1] = blizzardOption(row)
end

module.notice = {
    { text = L.LAYOUTVIS_NOTICE, description = L.LAYOUTVIS_NOTICE_DESC },
    {
        text = L.LAYOUTVIS_PRESET, description = L.LAYOUTVIS_PRESET_DESC,
        shown = function() return current().own == false end,
    },
}

-- Following the layout ----------------------------------------------------------------------------

-- The layout in use, when it's another than the one followed: its remembered frames hidden, or
-- with none remembered, what's hidden now remembered for it.
local function look()
    cache = nil
    local _, active = EditMode.Layouts()
    if active and active ~= seen then
        seen = active
        local wants = module.db.layouts[active]
        if type(wants) == "table" then
            apply(wants)
        else
            remember()
        end
    end
    refresh()
end

-- A frame later, never inside the event (Shared Edit Mode Layout says why), and never as the
-- module turns on, when the modules it sets may not be on yet.
local follow = ns.Frames.Coalesce(look, 0, module)

function module:OnEnable()
    self:On("EDIT_MODE_LAYOUTS_UPDATED", follow)
    follow()
end

function module:OnDisable()
    seen = nil
    cache = nil
end

-- A frame hidden or shown on its own module's page is the layout's choice too.
ns.OnModuleChanged(function(name)
    if targets[name] and module.enabled and not applying then
        remember()
        refresh()
    end
end)
