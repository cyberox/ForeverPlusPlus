-- Hide and Fade's Layout Visibility: what shows in the Edit Mode layout in use, in one list, each
-- layout with its own choices. Asked for by xh43k, who keeps one Forever++ profile for two layouts and wanted
-- the layout, not the profile, to say what's hidden.
--
-- The list is three kinds of row. The first two hide nothing themselves:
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
-- frames; Hide Bag and Menu Bars and Hide Unit Frames, two other parts of Hide and Fade, hide
-- those. A row here is that part's own checkbox, with the part turned on while a layout hides any
-- of its frames and off while it hides none. What's hidden is remembered for the layout in use
-- whenever it changes, here or under that part, and set again when the layout comes back into
-- use, as Shared Edit Mode Layout remembers a layout. A layout with nothing remembered takes
-- what's hidden now. How a frame is hidden (on mouseover, in combat) stays that part's, the same
-- in every layout.
--
-- Action Bar 1 (`MAIN`), which this part hides itself. Edit Mode has no Visible setting for the
-- main bar: the preset layouts give MainBar none (Bar2 to Bar8 have VisibleSetting), and Edit
-- Mode's dialog shows a setting only when the layout has it (EditModeSystemMixin:ShouldShowSetting
-- is HasSetting; Blizzard_EditMode/Mainline/EditModePresetLayouts.lua and Shared/
-- EditModeSystemTemplates.lua in Gethe/wow-ui-source `forever`, read 2026-12-02). The row offers
-- the other bars' four choices, remembered with the frames above for each layout. MainActionBar
-- holds secure buttons, so it's faded, never hidden: its alpha is nobody else's (nothing in
-- Blizzard_ActionBar or Blizzard_ActionBarController sets it) and can be set at any time. While
-- it's faded, it and what takes the mouse in it stop taking the mouse, as Hide Stance Bar does, so
-- nothing invisible is clicked or blocks a click on the world; that part waits out combat, which
-- PLAYER_REGEN_DISABLED usually comes just before. Its keys in Key Bindings don't go through the
-- mouse and work as before. Like Blizzard's own bars, it shows in Edit Mode and while something is
-- on the cursor to be put on a button (ACTIONBAR_SHOWGRID). A vehicle or form without its own bar
-- puts its buttons on this bar, which then stays faded too.
--
-- The layout in use is read from EDIT_MODE_LAYOUTS_UPDATED, a frame later (see Shared Edit Mode
-- Layout), and never as the part turns on: at login and on a profile switch the other parts are
-- still being turned on.
local _, ns = ...

local _G, ipairs, pairs, type, format = _G, ipairs, pairs, type, string.format
local InCombatLockdown, GetTime = InCombatLockdown, GetTime

local L = ns.L
local EditMode = ns.EditMode

local parent = ns.modules.HideAndFade

-- The frames another part of Hide and Fade hides: the row here, that part, and its checkbox.
local OURS = {
    { key = "micro", part = "menuBars", option = "menuMicro", name = L.HIDEMENUBARS_MICRO,
        title = L.HIDEMENUBARS_TITLE },
    { key = "bags", part = "menuBars", option = "menuBags", name = L.HIDEMENUBARS_BAGS,
        title = L.HIDEMENUBARS_TITLE },
    { key = "player", part = "unitFrames", option = "unitPlayer", name = L.HIDEUNITFRAMES_PLAYER,
        title = L.HIDEFRAMES_TITLE },
    { key = "target", part = "unitFrames", option = "unitTarget", name = L.HIDEUNITFRAMES_TARGET,
        title = L.HIDEFRAMES_TITLE },
}

-- A row's option in Hide and Fade's settings: its key here, which a layout's remembered choices
-- are kept by, with this part's prefix ("micro" is `layoutMicro`).
local function optionKey(row)
    return "layout" .. row.key:sub(1, 1):upper() .. row.key:sub(2)
end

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
-- action bar has no Visible setting, so its row is ours (MAIN).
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

-- Action Bar 1, faded by this module with the other bars' choices.
local MAIN = { key = "bar1", kind = KINDS.bar, name = format(L.LAYOUTVIS_ACTION_BAR, 1),
    description = L.LAYOUTVIS_MAIN_BAR_DESC }

local defaults = {
    layoutVisibility = false,
    -- A layout's key (Lib/EditMode's `Layouts`) -> { an OURS key = whether that frame is hidden in
    -- it, and MAIN's key = Action Bar 1's choice, none for Always Visible }. Data each profile has
    -- its own of, since what it sets is the profile's.
    layouts = {},
}
for _, row in ipairs(OURS) do
    defaults[optionKey(row)] = false
end
defaults[optionKey(MAIN)] = "always"
for _, row in ipairs(BLIZZARD) do
    defaults[optionKey(row)] = "always"
end

local module = parent:NewPart({
    key = "layoutVisibility", name = L.LAYOUTVIS_TITLE, description = L.LAYOUTVIS_DESC,
    section = L.LAYOUTVIS_TITLE, added = "2.0.0",
}, defaults)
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

-- A kind's choices as a dropdown's.
local function choicesOf(kind)
    local choices = {}
    for _, pair in ipairs(kind.choices) do
        choices[#choices + 1] = { pair[1], CHOICE_NAMES[pair[1]] }
    end
    return choices
end

local function blizzardOption(row)
    return {
        key = optionKey(row), name = row.name, description = row.description, choices = choicesOf(row.kind),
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

-- Action Bar 1 ------------------------------------------------------------------------------------

local DEPTH = 3 -- how deep what takes the mouse sits in the bar: a button is in a container

local main -- Action Bar 1's choice in the layout followed, while the module is on; nil for Always
local fighting = false -- between PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED
local dragging = false -- between ACTIONBAR_SHOWGRID and ACTIONBAR_HIDEGRID
local faded = false -- whether we faded the bar
local mouseOff -- what in the bar we turned the mouse off for, while we have

local function mainBar()
    local bar = _G.MainActionBar
    if bar and bar.SetAlpha and bar.EnableMouse then
        return bar
    end
end

-- Adds what takes the mouse under `frame` to `list`. Edit Mode's selection boxes are left out:
-- they're Edit Mode's, and the bar shows in Edit Mode anyway.
local function collect(frame, list, depth)
    for _, child in ipairs({ frame:GetChildren() }) do
        if child ~= frame.Selection then
            if child.IsMouseEnabled and child:IsMouseEnabled() then
                list[#list + 1] = child
            end
            if depth > 1 then
                collect(child, list, depth - 1)
            end
        end
    end
end

-- Out of combat only: the bar holds secure buttons.
local function setMouse()
    local bar = mainBar()
    if bar and faded and not mouseOff then
        mouseOff = {}
        if bar:IsMouseEnabled() then
            mouseOff[1] = bar
        end
        collect(bar, mouseOff, DEPTH)
        for _, frame in ipairs(mouseOff) do
            frame:EnableMouse(false)
        end
    elseif not faded and mouseOff then
        for _, frame in ipairs(mouseOff) do
            frame:EnableMouse(true)
        end
        mouseOff = nil
    end
end

-- Whether a frame with a Visible choice shows, in combat or out of it by `combat`: Always, In
-- Combat, Out of Combat, or not at all (Hidden, and In Group, which the sketch's character never
-- is). Action Bar 1 and Hide and Fade's sketch go by this.
local function choiceShows(choice, combat)
    if choice == "always" then
        return true
    elseif choice == "combat" then
        return combat and true or false
    elseif choice == "nocombat" then
        return not combat
    end
    return false
end

local function mainShows()
    local choice = module.enabled and main or "always"
    if dragging or EditMode.IsActive() then
        return true
    end
    return choiceShows(choice, fighting)
end

-- Fades the bar or brings it back, as its choice says now.
local function showMain()
    local bar = mainBar()
    if not bar then
        return
    end
    local fade = not mainShows()
    -- Also when the bar isn't at the alpha we left it at: something else set it since.
    if fade ~= faded or (fade and bar:GetAlpha() ~= 0) then
        faded = fade
        bar:SetAlpha(fade and 0 or 1)
    end
    ns.AfterCombat(setMouse)
end

-- Makes `choice` Action Bar 1's: one of the bars' choices, or anything else for Always Visible.
local function setMain(choice)
    main = nil
    for _, pair in ipairs(KINDS.bar.choices) do
        if pair[1] == choice and choice ~= "always" then
            main = choice
        end
    end
    showMain()
end

local function onCombat(event)
    fighting = event == "PLAYER_REGEN_DISABLED"
    showMain()
end

local function onGrid(event)
    dragging = event == "ACTIONBAR_SHOWGRID"
    showMain()
end

-- The frames the other parts hide -----------------------------------------------------------------

local watched = {} -- the parts OURS names and their checkboxes: Hide and Fade's options to follow
for _, row in ipairs(OURS) do
    watched[row.part] = true
    watched[row.option] = true
end

-- A row's part, when this client has it and it can be turned on.
local function target(row)
    local other = parent.partsByKey[row.part]
    if other and not other.unavailable and not other.locked then
        return other
    end
end

local function hidden(row)
    return target(row) ~= nil and ns.PartOn(parent, row.part) and parent.db[row.option] and true or false
end

-- What's hidden now, by row, with Action Bar 1's choice.
local function snapshot()
    local wants = {}
    for _, row in ipairs(OURS) do
        wants[row.key] = hidden(row)
    end
    wants[MAIN.key] = main
    return wants
end

local applying = false -- our own changes to those parts, which aren't the player's to remember

-- Hides what `wants` says and shows the rest: each part on while it hides anything, with its
-- checkboxes as wanted, and off while it hides nothing, its checkboxes left as they were. Action
-- Bar 1 takes its choice.
local function apply(wants)
    setMain(wants[MAIN.key])
    applying = true
    local on = {}
    for _, row in ipairs(OURS) do
        if target(row) then
            on[row.part] = on[row.part] or wants[row.key] == true
        end
    end
    for _, row in ipairs(OURS) do
        local want = wants[row.key] == true
        if target(row) and on[row.part] and (parent.db[row.option] and true or false) ~= want then
            ns.SetOption(parent.name, row.option, want)
        end
    end
    for key, want in pairs(on) do
        if (parent.db[key] and true or false) ~= want then
            ns.SetOption(parent.name, key, want)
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
        key = optionKey(row), name = row.name, description = format(L.LAYOUTVIS_OURS_DESC, row.title),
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

-- Action Bar 1's row: in effect while the part is on, Always Visible while it's off.
local function mainOption()
    return {
        key = optionKey(MAIN), name = MAIN.name, description = MAIN.description, choices = choicesOf(MAIN.kind),
        available = function() return mainBar() ~= nil end,
        needs = L.SETTINGS_NEEDS_CLIENT,
        linked = {
            get = function() return module.enabled and main or "always" end,
            set = function(value)
                setMain(value)
                remember()
            end,
        },
    }
end

local options = {}
for _, row in ipairs(OURS) do
    options[#options + 1] = oursOption(row)
end
options[#options + 1] = mainOption()
for _, row in ipairs(BLIZZARD) do
    options[#options + 1] = blizzardOption(row)
end
module:AddOptions(options)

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
    if mainBar() then
        fighting = InCombatLockdown()
        self:On("PLAYER_REGEN_DISABLED", onCombat)
        self:On("PLAYER_REGEN_ENABLED", onCombat)
        self:On("ACTIONBAR_SHOWGRID", onGrid)
        self:On("ACTIONBAR_HIDEGRID", onGrid)
        -- Again once the world is in, in case the game set the bar up after this at a first login.
        self:On("PLAYER_ENTERING_WORLD", showMain)
        -- Probe: Edit Mode is Mainline's.
        local manager = _G.EditModeManagerFrame
        if manager then
            self:HookScript(manager, "OnShow", showMain)
            self:HookScript(manager, "OnHide", showMain)
        end
    end
    follow()
end

function module:OnDisable()
    seen = nil
    cache = nil
    main, dragging = nil, false
    showMain()
end

-- Hide and Fade's sketch of the screen: Action Bar 1 by its choice here while the part is on, and
-- Action Bar 2, the damage meter, and the swing timer by their Visible settings in the layout in
-- use, which are Blizzard's and so drawn whether the part is on or not. The micro menu, the bags,
-- and the unit frames are their own parts' to draw.
local SKETCH = { bar2 = "bar2", meter = "meter", swing = "swing" } -- a BLIZZARD row's key -> its box
parent.internal.sketch.layoutVisibility = function(stage, on)
    local combat = stage.situation.combat
    if on and not choiceShows(main or "always", combat) then
        stage.Fade("bar1", 0)
    end
    if not module:IsAvailable() then
        return
    end
    local layout = current().layout
    for _, row in ipairs(BLIZZARD) do
        local box = SKETCH[row.key]
        local kind = box and resolve(row.kind)
        if kind then
            local _, value = inLayout(row, layout)
            local choice = value ~= nil and kind.choice[value]
            if choice and not choiceShows(choice, combat) then
                stage.Fade(box, 0)
            end
        end
    end
end

-- A frame hidden or shown under its own part is the layout's choice too.
ns.OnModuleChanged(function(name, key)
    if name == parent.name and watched[key] and module.enabled and not applying then
        remember()
        refresh()
    end
end)
