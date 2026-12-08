-- The "Forever++" pages in the game's Settings > AddOns list. Few entries, so the sidebar stays
-- short:
--   Forever++        the Settings page (Page.lua): a tab per group, the group's modules in a list
--                    with their parts, and the picked module's page. The only place modules turn on
--                    and off. Every tool page a module draws itself (`BuildPage`) is on its
--                    Tools tab, after the groups' tabs.
--     Profiles       which profile this character and new characters use, and the profiles with
--                    who uses each, to make, rename, delete, share, and move characters between
--                    (Profiles.lua)
--     Changelog      the releases in Changelog.lua in a list, with the selected one's notes beside
--                    it, and a By Module checkbox, a search box and the Defaults button at the top
--     About          what the addon is, how many modules are on, the version, links, and the /fpp
--                    commands, with the Defaults button at the top right
-- Without subpages (an older Settings API), the Settings page is the only page.
--
-- This file has what the pages share, through `S` (ns.SettingsUI): the rows a module's options
-- are drawn with (the Debug page's too), the NEW label, the Defaults popup, and what keeps every
-- page in step with what's saved. Model.lua, before it, says what the Settings page shows;
-- Page.lua draws it; Changelog.lua and About.lua draw theirs, and Debug.lua the Debug module's
-- rows. The pieces a drawn page is made of are in Lib/SettingsKit.lua.
local _, ns = ...

local ipairs, pairs, next, format, type, sort = ipairs, pairs, next, string.format, type, table.sort
local strlower = string.lower
local min, max, tostring = math.min, math.max, tostring
local InCombatLockdown, CreateFrame = InCombatLockdown, CreateFrame
local wipe = wipe
local C_Timer = C_Timer
local L = ns.L
local hasTemplate = ns.Frames.HasTemplate
local Kit = ns.SettingsKit
local Model = ns.SettingsModel
local showTooltip, addTooltip = Kit.ShowTooltip, Kit.AddTooltip
local newCheckbox, newButton = Kit.NewCheckbox, Kit.NewButton
local addEntry, layoutStack = Kit.AddEntry, Kit.Layout

-- What the Settings files share. Page.lua, Debug.lua, Changelog.lua and About.lua load after this
-- one and add the functions that draw their parts (S.NewPage, S.AddDebugRows, S.BuildChangelog,
-- S.BuildAbout).
local S = {}
ns.SettingsUI = S

local mainCategory -- the Settings page, the top Forever++ entry, for /fpp
local mainPage -- that page, once it's been shown (S.NewPage)
local mainFrame -- and the frame Blizzard's panel shows it in
local pending -- where it opens, asked for before it was built: { name, partKey, key, tool }
local aboutCategory -- the About page, for ns.OpenAbout

-- Opens a Forever++ page (after combat, if the player is in combat).
local function open(category)
    if not (category and Settings.OpenToCategory and category.GetID) then
        return false
    end
    if InCombatLockdown() then
        ns.Print(L.SETTINGS_AFTER_COMBAT)
    end
    -- Opening Settings from an addon makes the controller navigation print its yellow "Interface
    -- action failed" line, with nothing failed: kept out of chat (Lib/Chat.lua).
    ns.Chat.QuietRefusals()
    ns.AfterCombat(function()
        -- Through the client when it can: it opens the panel from its own event, so Blizzard's
        -- pages (and the pooled rows they share) aren't set up while our code is running, which
        -- taints them (the Nameplates preview and Discord buttons then error).
        if C_SettingsUtil and C_SettingsUtil.OpenSettingsPanel then
            C_SettingsUtil.OpenSettingsPanel(category:GetID())
        else
            Settings.OpenToCategory(category:GetID())
        end
    end)
    return true
end

-- A frame for a page drawn by `build(frame)` instead of from settings, such as a list. Settings
-- needs the frame now, so it starts empty and is filled the first time it's shown. It starts
-- hidden: a new frame is shown, and Settings showing a frame that already is doesn't fire OnShow,
-- which would leave the page empty until the player left it and came back.
local function canvasFrame(build)
    local frame = CreateFrame("Frame")
    frame:Hide()
    local built = false
    frame:SetScript("OnShow", function(self)
        if not built then
            built = true
            build(self)
        end
    end)
    return frame
end
S.canvasFrame = canvasFrame

local function addCanvasPage(category, name, build)
    return Settings.RegisterCanvasLayoutSubcategory(category, canvasFrame(build), name)
end

-- Our Defaults popup, laid out like Blizzard's own (the main choice left of Cancel, the other right
-- of it) and sized like a plain confirmation: Recommended Defaults | Cancel | Presets..., the last
-- a menu of Forever++'s presets (Lib/Presets.lua). A preset bases the profile in use on it;
-- Recommended Defaults on none. With more than one profile, it says it resets the profile in use
-- (Lib/Profiles.lua).
local function askDefaults()
    local Profiles = ns.Profiles
    local text = L.DEFAULTS_ASK
    if Profiles.Count() > 1 then
        text = format(L.DEFAULTS_ASK_PROFILE, Profiles.Name(Profiles.Current()))
    end
    ns.ConfirmButtons("DEFAULTS_CHOICE", text, {
        { text = L.DEFAULTS_RECOMMENDED, fn = function() ns.ApplyPreset() end },
        ns.Presets.MenuButton(ns.UsePreset),
    })
end

---On a fresh install, once, which modules to start with, so a player with a UI replacement (ElvUI,
---a unit frame addon) can start with everything off in one click: All Modules Off | Recommended
---Defaults | Presets.... Recommended Defaults are on until they pick, so that button is the
---popup's Cancel, and Escape keeps them too.
---Called at login (Init.lua), after ns.Start marks the install fresh (`ns.db.pickPreset`).
function ns.OfferPresets()
    if not (ns.db and ns.db.pickPreset) then
        return
    end
    ns.db.pickPreset = nil -- asked once, whatever the answer
    ns.AfterCombat(function()
        ns.ConfirmButtons("PRESETS_WELCOME", L.PRESETS_WELCOME, {
            { text = L.PRESETS_OFF, fn = function() ns.UsePreset("off") end },
            ns.Presets.MenuButton(ns.UsePreset),
        }, L.DEFAULTS_RECOMMENDED)
    end)
end

-- NEW labels ----------------------------------------------------------------------------------
-- What's marked NEW is the model's to say (Model.MarkNew, Model.IsNew). A marked module, part, or
-- option gets Blizzard's NEW label after its name, the one Blizzard's own new settings get. A
-- module's labels stay while it shows, and go once the player has clicked it and moved on (to
-- another module, or off the page).

-- Probe: NewFeatureLabelTemplate is Mainline's (LibUIDropDownMenu uses it on Forever).
local function canLabel()
    return hasTemplate("NewFeatureLabelTemplate")
end

local TAG_GAP = 6 -- between a text's end and its label
local TAG_PADDING = 8 -- the room a label takes after its text, besides its own text

-- A function that shows a NEW label just after `text`, a font string, or hides it: the text at most
-- `room` wide, less the label's room while it shows. With `after` (an option's checkbox), the label
-- goes just after that instead, so the text keeps its room and the labels line up beside their
-- checkboxes. It returns how far past the text's end the label reaches (0 while hidden or
-- after `after`), for something after it. The label is made the first time it's needed.
local function newLabel(parent, text, room, after)
    local label
    return function(shown)
        if shown and not label and canLabel() then
            label = CreateFrame("Frame", nil, parent, "NewFeatureLabelTemplate")
        end
        local tag = 0
        if shown and label and label.Label then
            tag = ns.Text.Width(label.Label) -- Blizzard's own NEW, in the game's language
        elseif shown then
            tag = 26
        end
        local full = ns.Text.Width(text)
        local beside = shown and after
        local inline = shown and not beside
        text:SetWidth(min(full + 2, room - (inline and tag + TAG_PADDING or 0)))
        if label then
            -- Half the label's text past where it starts: the template centers its text on the
            -- frame. On the text's line, it starts after the text, or where it's cut short.
            label:ClearAllPoints()
            if beside then
                label:SetPoint("CENTER", after, "RIGHT", TAG_GAP + tag / 2, 0)
            else
                local width = min(full, text:GetWidth())
                label:SetPoint("CENTER", text, "LEFT", width + TAG_GAP + tag / 2, 0)
            end
            label:SetShown(shown and true or false)
        end
        return inline and TAG_GAP + tag or 0
    end
end
S.newLabel = newLabel

-- An update that keeps a NEW label just after `text` while `isNew()` is true. With `after`, as
-- newLabel.
local function newMark(parent, text, room, isNew, after)
    local show = newLabel(parent, text, room, after)
    return function()
        return show(isNew())
    end
end
S.newMark = newMark

-- Keeping in step -----------------------------------------------------------------------------
-- Every change goes through ns.SetEnabled and ns.SetOption, and Core tells of each
-- (ns.OnModuleChanged), so whatever shows a module is put back to what's saved wherever it shows:
-- /fpp, a preset, the Minimap Button, and every page agree.

local bound = {} -- module name -> functions that put what shows of it back to what's saved
local live = {} -- the Settings pages that are built, each with Relayout()

---Runs `fn` now and whenever the module changes.
---@param name string
---@param fn fun()
function S.bind(name, fn)
    local list = bound[name]
    if not list then
        list = {}
        bound[name] = list
    end
    list[#list + 1] = fn
    fn()
end
local bind = S.bind

---Stops running `fn` when the module changes: for a view that's thrown away.
---@param name string
---@param fn fun()
function S.unbind(name, fn)
    local list = bound[name]
    for i = #(list or {}), 1, -1 do
        if list[i] == fn then
            table.remove(list, i)
        end
    end
end

-- The frames of pages thrown away (our window's Profiles, Changelog, and About, made again at a
-- new width), so a page that keeps what it built stops drawing one.
local dropped = setmetatable({}, { __mode = "k" })

---Says a page's frame is thrown away.
---@param frame table
function S.dropPage(frame)
    dropped[frame] = true
    frame:Hide()
end

---Whether a page's frame was thrown away.
---@param frame table
---@return boolean
function S.pageDropped(frame)
    return dropped[frame] == true
end

-- Lays every built page out again: a row's `shown`, a count, a height may have changed.
local function relayout()
    for _, page in ipairs(live) do
        page.Relayout()
    end
end

---Adds a built Settings page to those laid out again when something changes.
---@param page table one of S.NewPage's
function S.addLive(page)
    live[#live + 1] = page
end

local function refreshModule(name)
    for _, fn in ipairs(bound[name] or {}) do
        fn()
    end
    relayout()
end

---Puts everything that shows any module back to what's saved.
function S.refreshAll()
    for _, list in pairs(bound) do
        for _, fn in ipairs(list) do
            fn()
        end
    end
    relayout()
end

local function setEnabled(name, on)
    ns.SetEnabled(name, on)
    ns.RefreshSetting(name)
end
S.setEnabled = setEnabled

local function setOption(module, option, value)
    ns.SetOption(module.name, option.key, value)
    ns.RefreshSetting(module.name)
end
S.setOption = setOption

-- Options -------------------------------------------------------------------------------------
-- The pieces a module's options are drawn with.

-- A slider option's value as its label shows it (Kit.SliderText).
local sliderText = Kit.SliderText

-- A module's button `action` (`{ name, button, description, fn }`, and `confirm`, a question to
-- ask before `fn` runs, with `key` naming its popup so a command can ask the same one) as the
-- function its button calls.
local function actionFn(module, action, i)
    if not action.confirm then
        return action.fn
    end
    local key = action.key or format("%s_ACTION%d", module.name:upper(), i)
    return function()
        ns.Confirm(key, action.confirm, action.fn)
    end
end
S.actionFn = actionFn

local ROW_HEIGHT = 26 -- an option's row, as in Blizzard's lists
local INDENT = 10 -- an option under another (`requires`)
local CONTROL_LEFT = 165 -- where an option's control starts, after its name, unless the view says

-- Our Defaults button (askDefaults) at the top right of a page we draw: Changelog, About.
local function addPageDefaults(frame)
    local button = newButton(frame, SETTINGS_DEFAULTS or L.HOME_DEFAULTS, 96, askDefaults)
    button:SetPoint("TOPRIGHT", -10, -18)
    return button
end
S.addPageDefaults = addPageDefaults

-- A padlock, Blizzard's own (the group finder's, the quest log's), for a locked module. Probe: the
-- atlases are Mainline's, seen in the Forever UI source (build 70862); the file is older art.
local LOCK_ATLAS = ns.Frames.FirstAtlas("LFG-lock", "groupfinder-icon-lock", "QuestSharing-Padlock")
local LOCK_FILE = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"

---A padlock `size` square over `box`, a checkbox that stays for its place and the mouse.
---@param parent table
---@param box table
---@param size number
---@return table lock the texture
function S.newLock(parent, box, size)
    local lock = parent:CreateTexture(nil, "OVERLAY")
    lock:SetSize(size * 0.75, size * 0.75)
    lock:SetPoint("CENTER", box)
    if LOCK_ATLAS then
        lock:SetAtlas(LOCK_ATLAS)
    else
        lock:SetTexture(LOCK_FILE)
    end
    return lock
end

-- The module's on/off checkbox, kept in step with its other ones. A locked module (`locked`, one
-- the game broke) shows a padlock in its place instead, saying why on hover; its notice says more.
local function newModuleCheck(parent, name, size)
    local module = ns.modules[name]
    local box = newCheckbox(parent, size, function(checked) setEnabled(name, checked) end)
    if module.locked then
        -- The box stays for its place and the mouse (the row's highlight), unseen and unclickable.
        box:SetAlpha(0)
        box:SetEnabled(false)
        S.newLock(parent, box, size)
        box:HookScript("OnEnter", function(self)
            Kit.ShowTooltip(self, module.title or name, module.lockedText or L.SETTINGS_LOCKED)
        end)
        box:HookScript("OnLeave", Kit.HideTooltip)
        return box
    end
    bind(name, function()
        box:SetChecked(module.db.enabled and true or false)
    end)
    return box
end
S.newModuleCheck = newModuleCheck

-- Blizzard's slider with steppers for a slider option (Kit.NewSlider). Probe: Mainline's.
local function newSlider(parent, module, option, width)
    return (Kit.NewSlider(parent, width, option, function()
        return module.db[option.key]
    end, function(value)
        value = ns.SliderValue(option, value)
        -- Setting it back to what's saved (a refresh) changes nothing.
        if value and value ~= module.db[option.key] then
            setOption(module, option, value)
        end
    end))
end

-- Blizzard's menu dropdown for an option with `choices` (Kit.NewDropdown), or for a color option
-- (`swatches`) one with each color's square and Custom... (Kit.NewColorDropdown). Probe: Mainline's.
local function newDropdown(parent, module, option, width)
    if option.swatches then
        local function get()
            return module.db[option.key]
        end
        return Kit.NewColorDropdown(parent, width, option, get, function(value)
            setOption(module, option, value)
        end, function(value)
            -- The picker's Cancel: what was there. At its base it was most likely never set, so
            -- forget the choice rather than save the base as one.
            if value == ns.BaseValue(module, option.key) then
                ns.ResetOption(module.name, option.key)
                ns.RefreshSetting(module.name)
            elseif value ~= get() then
                setOption(module, option, value)
            end
        end)
    end
    return Kit.NewDropdown(parent, width, function()
        return option.choices
    end, function()
        return module.db[option.key]
    end, function(value)
        setOption(module, option, value)
    end)
end
S.newDropdown = newDropdown

-- Moves `scroll` so `frame`, in its `content`, is at the top, or under `shelf`, a preview that
-- stays at the top while the page scrolls past it. With `onlyIfHidden`, only when the frame is
-- below what shows. After a frame, once the new layout's sizes are known.
local function scrollTo(scroll, content, frame, onlyIfHidden, shelf)
    if not (C_Timer and frame) then
        return
    end
    C_Timer.After(0, function()
        local top, inner = content:GetTop(), frame:GetTop()
        if not (top and inner) then
            return
        end
        local held = shelf and shelf:GetTop()
        if held and held > inner and shelf.Holds() then
            inner = inner + shelf:GetHeight() + 4
        end
        if onlyIfHidden then
            local bottom, height = frame:GetBottom(), scroll:GetHeight()
            if not (bottom and height and top - bottom > scroll:GetVerticalScroll() + height) then
                return
            end
        end
        local range = scroll:GetVerticalScrollRange() or 0
        scroll:SetVerticalScroll(min(max(top - inner - 4, 0), range))
    end)
end

-- Rows ----------------------------------------------------------------------------------------
-- A view (Kit.NewView) is a stack of rows: a name on the left and its control after, from
-- `view.controlLeft` on when the view says where (the Settings page's control column), else
-- CONTROL_LEFT. Its `updates` put its controls back to what's saved.

local function controlLeft(view)
    return view.controlLeft or CONTROL_LEFT
end

-- A row: `text` on the left, gold while `on()` and grey otherwise, and the space after it for a
-- control. Shown only while `shown()` is true, when given. `left` is where the control starts, when
-- not the view's control column.
local function addRow(view, text, indent, on, shown, left)
    local row = CreateFrame("Frame", nil, view)
    row:EnableMouse(true)
    row:SetWidth(view:GetWidth())
    local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", 4 + indent, 0)
    label:SetWidth((left or controlLeft(view)) - 8 - indent)
    label:SetJustifyH("LEFT")
    label:SetText(text)
    row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
    addEntry(view, row, shown)
    if on then
        view.updates[#view.updates + 1] = function()
            label:SetFontObject(on() and "GameFontNormal" or "GameFontDisable")
        end
    end
    return row, label
end

-- A highlight for `row`, like a selected sidebar entry's, that S.goToOption lights for a moment.
local function addFound(view, row)
    local r, g, b = NORMAL_FONT_COLOR:GetRGB()
    local highlight = ns.Frames.RowTexture(row, "BACKGROUND", "Options_List_Active", r, g, b, 0.15)
    highlight:Hide()
    local entry = { row = row, highlight = highlight }
    view.found[#view.found + 1] = entry
    return entry
end
S.addFound = addFound

-- How wide a dropdown or button is in a row with `room` after the option's name.
local function controlWidth(room)
    return min(180, room - 16)
end

-- How wide every slider is, its arrows included, so they all look alike whatever their values.
local SLIDER_WIDTH = 180

-- How wide a slider starting `left` into a row with `room` is: SLIDER_WIDTH, or less where its
-- value label (drawn after it) wouldn't fit.
-- The room the reset arrow takes at the end of an option's row.
local RESET_SIZE = 20
S.RESET_SIZE = RESET_SIZE

-- How wide a slider's value label gets: the wider of its text at the slider's two ends.
local function valueWidth(parent, option)
    local measure = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local widest = 0
    for _, value in ipairs({ option.min, option.max }) do
        measure:SetText(sliderText(option, value))
        widest = max(widest, ns.Text.Width(measure))
    end
    measure:Hide()
    return widest
end

local function sliderWidth(row, option, room, left)
    return max(60, min(SLIDER_WIDTH, room - 16 - left - valueWidth(row, option) - 12))
end

-- The narrowest a slider is drawn before its row's controls start further left, into the name's
-- room, and the narrowest a name is squeezed to for that (it wraps, and the row grows with it).
-- Seen in game (2026-12-07): a checkbox's slider with a long value ("Until Reload") was left a
-- stub of 60 in the window's control column.
local SLIDER_MIN, NAME_MIN = 140, 120

-- Where a row with a slider starts its controls: the view's control column, or further left where
-- the slider (after `before` of the row's own, a checkbox) and its value label wouldn't fit
-- SLIDER_MIN there.
local function sliderLeft(view, option, left, before, indent)
    local room = view:GetWidth() - left - RESET_SIZE
    local need = before + SLIDER_MIN + 12 + valueWidth(view, option) + 16
    if need <= room then
        return left
    end
    return max(indent + NAME_MIN + 8, left - (need - room))
end

-- What a reset gives an option (ns.BaseValue: its preset's value, else its default) as its control
-- shows it: a slider's text, a dropdown's choice, or checked.
local function defaultText(module, option)
    local value = ns.BaseValue(module, option.key)
    local kind = ns.OptionKind(option)
    if kind == "slider" then
        return sliderText(option, value)
    elseif kind == "dropdown" then
        for _, choice in ipairs(option.choices) do
            if choice[1] == value then
                return choice[2]
            end
        end
        return tostring(value)
    end
    return value and L.SETTINGS_CHECKED or L.SETTINGS_UNCHECKED
end

-- The undo arrow at the end of an option's row (and the slider in it, `pair`), shown while either
-- isn't what a reset gives (its base: the profile's preset's value, else its default), that puts
-- them back. Like the undo buttons on Blizzard's Talents and Transmog windows. Probe: their
-- atlases are Mainline's; without one, no arrow.
local function addResetButton(view, row, module, option, pair, on)
    local keys = { option, pair }
    local button, icon = Kit.NewResetButton(row, RESET_SIZE, function()
        for _, each in ipairs(keys) do
            ns.ResetOption(module.name, each.key) -- forgets the choice, not just the value
        end
        ns.RefreshSetting(module.name)
    end)
    if not button then
        return
    end
    local function changed()
        for _, each in ipairs(keys) do
            if Model.OptionChanged(module, each) then
                return true
            end
        end
        return false
    end
    -- Greyed with the option, and still saying what it would do.
    button:SetMotionScriptsWhileDisabled(true)
    button:SetScript("OnEnter", function(self)
        local text = defaultText(module, option)
        if pair then
            text = format(L.SETTINGS_RESET_PAIR, text, defaultText(module, pair))
        end
        showTooltip(self, L.SETTINGS_RESET, format(L.SETTINGS_RESET_TO, text))
    end)
    button:SetScript("OnLeave", Kit.HideTooltip)
    view.updates[#view.updates + 1] = function()
        button:SetShown(changed())
        button:SetEnabled(on())
        icon:SetDesaturated(not on())
    end
    return button
end
S.addResetButton = addResetButton

---An option's description for its tooltip: while what it needs isn't there (`available`), what
---that is (`needs`) in red under it, so a greyed-out row explains itself.
---@param option table
---@return string|function|nil
function S.optionDescription(option)
    if not (option.available and option.needs) then
        return option.description
    end
    return function()
        if option.available() then
            return option.description
        end
        return format("%s\n\n%s", option.description or "", RED_FONT_COLOR:WrapTextInColorCode(option.needs))
    end
end

-- One of the module's options, with `byKey` for the option it's under (`requires`) or the slider
-- in its row (`slider`), and `done` for those already drawn. With `gate`, it's also off while that
-- returns false (the Debug module's rows, off with Debug). `base` moves it in from the left, for
-- an option under a part's band, and `name` is the row's label in place of the option's name (a
-- search result's, with where it is after it).
local function addOptionRow(view, module, option, byKey, done, gate, base, name)
    local parent = option.requires and byKey[option.requires]
    -- Greyed out as ns.OptionOn says: with the module, its part, what it needs, and every option
    -- it's under.
    local function on()
        if gate and not gate() then
            return false
        end
        return ns.OptionOn(module, option)
    end
    local description = S.optionDescription(option)
    local depth, up = 0, parent
    while up do
        depth = depth + 1
        up = up.requires and byKey[up.requires]
    end
    local indent = (base or 0) + depth * INDENT
    local pair = option.slider and byKey[option.slider]
    local paired = pair and ns.OptionKind(pair) == "slider"
    local kind = ns.OptionKind(option)
    local left = controlLeft(view)
    if paired then
        left = sliderLeft(view, pair, left, 36, indent)
    elseif kind == "slider" then
        left = sliderLeft(view, option, left, 6, indent)
    end
    -- `shown`: an option that only matters with others set a certain way is only there then.
    local shown = option.shown and function() return option.shown(module.db) and true or false end
    local row, label = addRow(view, name or option.name, indent, on, shown, left)
    local updates = view.updates
    -- Lit for a moment when something goes to it (S.goToOption).
    view.optionRows[option.key] = addFound(view, row)
    if paired then
        view.optionRows[pair.key] = view.optionRows[option.key]
    end
    local box
    if paired or kind == "checkbox" then
        box = newCheckbox(row, 30, function(checked) setOption(module, option, checked) end)
        box:SetPoint("LEFT", left, 0)
    end
    -- The name wraps narrower while it's marked NEW, so the row's height follows it, unless the
    -- mark goes after a lone checkbox instead. A slider in the row has no name of its own here, so
    -- its mark goes on the row's.
    local mark = newMark(row, label, left - 8 - indent, function()
        return Model.IsNew(option) or (pair and Model.IsNew(pair)) or false
    end, not paired and box or nil)
    updates[#updates + 1] = function()
        mark()
        row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
    end
    local room = view:GetWidth() - left - RESET_SIZE
    -- Blizzard's hover wash, from just left of the name to the row's end, over the row and its
    -- controls alike (each follows it as it's made below).
    local _, hover = Kit.AddHoverWash(row, indent)
    hover(addResetButton(view, row, module, option, paired and pair or nil, on))
    hover(box)
    if box then
        updates[#updates + 1] = function()
            box:SetChecked(module.db[option.key] and true or false)
            box:SetEnabled(on())
        end
        addTooltip(row, option.name, description, box)
        if not paired then
            return row
        end
        -- Its slider in the same row, greyed while the checkbox is off.
        done[pair.key] = true
        local slider = newSlider(row, module, pair, sliderWidth(row, pair, room, 36))
        if slider then
            hover(slider.Slider)
            hover(slider.Back)
            hover(slider.Forward)
            slider:SetPoint("LEFT", box, "RIGHT", 6, 0)
            updates[#updates + 1] = function()
                slider:SetValue(module.db[pair.key])
                slider:SetEnabled(on() and module.db[option.key] and true or false)
            end
        end
    elseif kind == "slider" then
        local slider = newSlider(row, module, option, sliderWidth(row, option, room, 6))
        if not slider then
            return row -- leave the option at its default without one
        end
        hover(slider.Slider)
        hover(slider.Back)
        hover(slider.Forward)
        slider:SetPoint("LEFT", left + 6, 0)
        updates[#updates + 1] = function()
            slider:SetValue(module.db[option.key])
            slider:SetEnabled(on())
        end
        addTooltip(row, option.name, description, slider.Slider)
    elseif kind == "dropdown" then
        local dropdown = newDropdown(row, module, option, controlWidth(room))
        if not dropdown then
            return row
        end
        hover(dropdown)
        dropdown:SetPoint("LEFT", left + 6, 0)
        updates[#updates + 1] = function()
            dropdown:GenerateMenu()
            dropdown:SetEnabled(on())
        end
        addTooltip(row, option.name, description, dropdown)
    end
    return row
end

-- A row with a button: one of `module.actions`, the module's notice, or the way to a tool page.
-- `title` heads its tooltip when `text` isn't plain. `indent` moves its name in from the left.
local function addButtonRow(view, text, on, shown, button, fn, tooltip, title, indent)
    local row = addRow(view, text, indent or 0, on, shown)
    local left = controlLeft(view)
    local control = newButton(row, button, min(180, view:GetWidth() - left - 16), fn)
    control:SetPoint("LEFT", left + 6, 0)
    if on then
        view.updates[#view.updates + 1] = function()
            control:SetEnabled(on())
        end
    end
    addTooltip(row, title or text, tooltip, control)
    return row
end

-- A gray row across the view while `shown()` is true (always without one): a module's notice, or
-- a conflict between two options. With `button`, a button after the text that calls `fn`.
-- `tooltip` goes under `text` in the row's tooltip; without it there's none.
local function addGrayRow(view, text, shown, button, fn, tooltip)
    local gray = format("|cff999999%s|r", text)
    if button then
        return addButtonRow(view, gray, nil, shown, button, fn, tooltip, text)
    end
    local row, label = addRow(view, gray, 0, nil, shown)
    label:SetWidth(view:GetWidth() - 8)
    row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
    addTooltip(row, text, tooltip)
    return row
end

-- Scrolls a view to the row of option or part `key` and lights it up for a moment. The view says
-- what it scrolls in (`view.scroll`, `view.scrollContent`).
local FLASH = 1.5 -- seconds
local function goToOption(view, key)
    local entry = view.optionRows[key]
    if not (entry and view.scroll) then
        return
    end
    scrollTo(view.scroll, view.scrollContent, entry.row, nil, view.shelf)
    entry.highlight:Show()
    if C_Timer then
        C_Timer.After(FLASH, function()
            entry.highlight:Hide()
        end)
    end
end
S.goToOption = goToOption

-- A line of text across the view: a section's header, a smaller one inside it, or "no options".
local function addLine(view, font, text, gap, indent)
    local row = CreateFrame("Frame", nil, view)
    row:SetSize(view:GetWidth(), font == "GameFontHighlightLarge" and 24 or ROW_HEIGHT)
    local line = row:CreateFontString(nil, "OVERLAY", font)
    line:SetPoint("LEFT", 4 + (indent or 0), 0)
    line:SetText(text)
    addEntry(view, row, nil, gap or 16)
    return row
end
S.addOptionRow, S.addButtonRow, S.addLine, S.addGrayRow = addOptionRow, addButtonRow, addLine, addGrayRow

-- The control column of the Debug page's rows, from their right edge, as the Settings page's
-- module pages have theirs (Page.lua's FORMS: the panel's).
local DEBUG_CONTROL = 170

---Draws the Debug module's own page, a tool page on the Settings page's Tools tab: the rows
---Debug.lua adds (its tools, and every module's debug options and buttons, under their sections),
---scrolling, in the same rows as the Settings page's, so they look and work the same. The rows are
---made at the page's width, so they're made again when that changes (the page fills the room it's
---shown in, our window's or the panel's).
---@param frame table the empty page
function S.BuildDebugPage(frame)
    local module = ns.modules.Debug
    Kit.AddPageTitle(frame, module.pageTitle or module.title)
    local scroll = Kit.NewScroll(frame)
    scroll:SetPoint("TOPLEFT", 4, -60)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    local function debugOn()
        return module.db.enabled and true or false
    end
    local view, update, built
    local function build(width)
        if view then
            for name in pairs(view.follows) do
                S.unbind(name, update)
            end
            S.unbind(module.name, update)
            view:Hide()
        end
        built = width
        local each = Kit.NewView(scroll, width)
        each.controlLeft = width - DEBUG_CONTROL - RESET_SIZE
        scroll:SetScrollChild(each)
        S.AddDebugRows(each, debugOn)
        view = each
        function update()
            each.Refresh()
            layoutStack(each)
        end
        bind(module.name, update)
        for other in pairs(each.follows) do
            if other ~= module.name then
                bind(other, update)
            end
        end
    end
    local function widthOf()
        local width = frame:GetWidth()
        return (width > 0 and width or 615) - 40
    end
    build(widthOf())
    -- Made again once a resize settles, at the new width.
    local refit = ns.Frames.Coalesce(function()
        local width = widthOf()
        if width ~= built then
            build(width)
            scroll:SetVerticalScroll(0)
        end
    end, 0.1)
    frame:HookScript("OnSizeChanged", refit)
    frame:HookScript("OnShow", function()
        update()
    end)
end

---While `frame` is shown, the modules with a `cvar` option follow that CVar when it changes
---somewhere else (Blizzard's own panel, a console command), once however many change at a time.
---CVAR_UPDATE is heard only then; the frame's OnShow covers changes made while it was hidden.
---@param frame table a page that's showing
function S.followCVars(frame)
    if not ns.HasEvent("CVAR_UPDATE") then
        return
    end
    local byCVar = {} -- lowercase CVar name -> { module name = true }
    for _, name in ipairs(ns.order) do
        for _, option in ipairs(ns.modules[name].options or {}) do
            if option.cvar then
                local cvar = strlower(option.cvar)
                byCVar[cvar] = byCVar[cvar] or {}
                byCVar[cvar][name] = true
            end
        end
    end
    if not next(byCVar) then
        return
    end
    local changed = {}
    local redraw = ns.Frames.Coalesce(function()
        for name in pairs(changed) do
            refreshModule(name)
        end
        wipe(changed)
    end)
    local function onCVar(_, cvar)
        local names = type(cvar) == "string" and byCVar[strlower(cvar)]
        if names then
            for name in pairs(names) do
                changed[name] = true
            end
            redraw()
        end
    end
    local function listen()
        ns.On("CVAR_UPDATE", onCVar)
    end
    listen() -- built from its first OnShow, so shown now
    frame:HookScript("OnShow", listen)
    frame:HookScript("OnHide", function()
        ns.Off("CVAR_UPDATE", onCVar)
    end)
end

-- Module names in the order their titles sort in the player's language, whatever order the TOC
-- loads them in. Modules this client doesn't get are left out.
local function byTitle()
    local names = {}
    for _, name in ipairs(ns.order) do
        if not ns.modules[name].unavailable then
            names[#names + 1] = name
        end
    end
    local function key(name)
        return strlower(ns.modules[name].title or name)
    end
    sort(names, function(a, b) return key(a) < key(b) end)
    return names
end
S.byTitle = byTitle

-- The pages -----------------------------------------------------------------------------------

-- Draws the Settings page the first time Blizzard's panel shows it, and opens it where it was
-- asked to before then.
local function buildMain(frame)
    mainFrame = frame
    mainPage = S.NewPage(frame, "panel")
    S.addLive(mainPage)
    local at = pending
    pending = nil
    if at and at.tool then
        mainPage.OpenTool(at.name, at.partKey)
    elseif at and at.name then
        mainPage.Open(at.name, at.partKey, at.key)
    end
end

---Puts the version last seen back to the release before this one, so the Settings page marks
---what a player updating from it would see, and opens it the way it would open for them: on the
---first module with something marked. A module's marks go once it's been clicked, as they do
---after an update. Once this version is released it's the last release itself, so it can't be
---the one.
function S.resetSeen()
    Model.ResetSeen()
    S.refreshAll()
    local first = Model.FirstNew()
    ns.OpenSettings(first)
end

---Adds the Forever++ pages to Settings > AddOns (called once, after ns.Start).
function ns.RegisterSettings()
    -- Probe: the Mainline Settings API is on Forever (build 70009), but it's a beta.
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end
    -- From here on Settings holds our pages, and picking one makes the controller navigation
    -- print its yellow "Interface action failed" line with nothing failed, however Settings was
    -- opened: kept out of chat (Lib/Chat.lua).
    ns.Chat.QuietRefusals()
    ns.db.foldedCategories = nil -- the list before 2.0.0 folded by category
    -- Without the label nothing can be marked NEW, so nothing is.
    if canLabel() then
        Model.MarkNew()
    end

    -- The top Forever++ entry is the Settings page; without subpages it's the only one.
    local category = Settings.RegisterCanvasLayoutCategory(canvasFrame(buildMain), ns.title)
    mainCategory = category
    if Settings.RegisterCanvasLayoutSubcategory then
        addCanvasPage(category, L.PROFILES, S.BuildProfiles)
        addCanvasPage(category, L.CHANGELOG, S.BuildChangelog)
        aboutCategory = addCanvasPage(category, L.ABOUT, S.BuildAbout)
    end
    Settings.RegisterAddOnCategory(category)
end

-- Whether the page opens in our own window (Window.lua): always, unless Blizzard's panel has it on
-- screen already.
local function inWindow()
    return S.windowShown() or not (mainFrame and mainFrame:IsVisible())
end

-- Opens the Settings page at a place, or keeps the place for when it's first drawn: a module,
-- scrolled to a part or an option, or with `tool`, the module's or part's tool page on the Tools
-- tab.
local function openAt(name, partKey, key, tool)
    local function show(page)
        if tool then
            page.OpenTool(name, partKey)
        elseif name then
            page.Open(name, partKey, key)
        end
    end
    if inWindow() then
        show(S.showWindow())
        return true
    end
    if mainPage then
        show(mainPage)
    elseif name then
        pending = { name = name, partKey = partKey, key = key, tool = tool }
    end
    return open(mainCategory)
end

---Opens the Forever++ Settings page, or a module on it, scrolled to one of its parts or options
---(after combat, if the player is in combat). A module's or option's name from any release
---leads to where it is now (Model.Resolve).
---@param name? string a module
---@param key? string one of its options, or parts
---@return boolean opened false when this client's Settings can't open to it
function ns.OpenSettings(name, key)
    local module, partKey, optionKey
    if name then
        module, partKey, optionKey = Model.Resolve(name, key)
    end
    return openAt(module, partKey, optionKey)
end

---Opens a module's tool page (`BuildPage`), or a part's, on the Settings page's Tools tab, where
---a page whose module or part is off says what to turn on, with a button that does. A Developer
---group page whose module is off isn't on the tab: its module opens instead, on the Developer
---tab, where it's turned on.
---@param name string a module
---@param partKey? string the part whose page it is
---@return boolean opened false when this client's Settings can't open to it
function ns.OpenPage(name, partKey)
    local module = ns.modules[name]
    if not (module and Model.Listed(module)) then
        return openAt()
    end
    if not Model.Tool(Model.ToolKey(name, partKey)) then
        return openAt(name, partKey)
    end
    return openAt(name, partKey, nil, true)
end

-- Opens Profiles, the Changelog, or About: our window's tab of it, or Blizzard's sidebar entry
-- while its panel has our page on screen (after combat, if the player is in combat).
local function openExtra(key, category)
    if inWindow() and S.showWindow().OpenExtra(key) then
        return true
    end
    return open(category)
end

---Opens the Forever++ About page.
---@return boolean opened false when this client's Settings can't open to it
function ns.OpenAbout()
    return openExtra("about", aboutCategory)
end

---Updates a module's controls after it changed somewhere else (/fpp toggle, set, a preset).
---@param name string
function ns.RefreshSetting(name)
    refreshModule(name)
end

-- Every module turned on or off and every option changed, reset, or set by a command, a preset,
-- the Minimap Button, or this page goes through Core's ns.OnModuleChanged, so Settings follows
-- them all from here, once per module on the next frame (a preset changes many options at once).
-- ns.RefreshSetting is left for what isn't an option: a module's Problem, a page's own data.
local waitingRefresh = {}
local refreshQueued = false

ns.OnModuleChanged(function(name)
    waitingRefresh[name] = true
    if refreshQueued or not C_Timer then
        return
    end
    refreshQueued = true
    C_Timer.After(0, function()
        refreshQueued = false
        local names = waitingRefresh
        waitingRefresh = {}
        for each in pairs(names) do
            ns.RefreshSetting(each)
        end
    end)
end)
