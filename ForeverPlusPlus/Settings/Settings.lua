-- The "Forever++" pages in the game's Settings > AddOns list, built from Blizzard's own settings
-- templates so they look like any other options page. Few entries, so the sidebar stays short:
--   Forever++        the Modules page: every module (the only place modules turn on and off) in
--                    a list on the left, with a checkbox each, under a label per
--                    `module.category` that folds its modules away when clicked. Clicking one
--                    shows it on the right: its title, category and description, its Enabled
--                    checkbox, its `notice` (a warning) while that
--                    applies, then its options (checkboxes, dropdowns and sliders) and buttons
--                    (from `module.actions`), greyed out while it's off. An option can sit under
--                    another (`requires`), and is greyed out while its `available()` is false. A
--                    module made of parts (`module:NewPart`) has a section for each, headed by
--                    the part's Enabled checkbox (a part turned on by a dropdown is that one
--                    row), with the part's options greyed out while it's off. A locked module
--                    (`locked`) shows a padlock for its checkbox and only its notices.
--                    `alwaysOn` modules (tools) aren't listed. A search box at the top narrows
--                    the list to modules by title and description, or by an option's name or
--                    description, and highlights those options; a New checkbox beside it lists
--                    only modules marked NEW. A module or option added since the player last
--                    looked (`added`), or an option changed since then (`changed`), is marked NEW.
--     Profiles       which profile this character and new characters use, and the profiles with
--                    who uses each, to make, rename, delete, share, and move characters between
--                    (Profiles.lua)
--     <Tool>         a page a module draws itself (`BuildPage`), in the sidebar always for a tool
--                    and only while it's on for a module the player turns on and off. The Debug
--                    module's is one: the rows Debug.lua adds, Forever++'s own buttons and
--                    modules' options marked `debug = true` and buttons from
--                    `module.debugActions`, under sections placed by their `debugSection`: What's New
--                    (Reset Seen Version, Reset Welcome), Diagnostics (Copy Debug Info, Print
--                    Module Events), Tools (Reload UI), Previews, Layout, and Logging
--     Changelog      the releases in Changelog.lua in a list like the Modules page's, with the
--                    selected one's notes beside it, and a By Module checkbox, a search box and
--                    the Defaults button at the top like Modules
--     About          what the addon is, how many modules are on, the version, links, and the /fpp
--                    commands, with the Defaults button at the top right like Modules
-- Without subpages (an older Settings API), the Modules page is the only page.
-- This file has the Modules page and what the pages share; Changelog.lua and About.lua draw the
-- others, and Debug.lua the Debug module's rows, through `S` (ns.SettingsUI). The pieces a drawn
-- page is made of are in Lib/SettingsKit.lua.
local _, ns = ...

local ipairs, pairs, next, format, type, sort = ipairs, pairs, next, string.format, type, table.sort
local strlower, concat = string.lower, table.concat
local min, max, abs, tostring = math.min, math.max, math.abs, tostring
local InCombatLockdown, CreateFrame = InCombatLockdown, CreateFrame
local wipe = wipe
local C_Timer = C_Timer
local L = ns.L
local hasTemplate = ns.Frames.HasTemplate
local Kit = ns.SettingsKit
local showTooltip, addTooltip = Kit.ShowTooltip, Kit.AddTooltip
local newCheckbox, newButton = Kit.NewCheckbox, Kit.NewButton
local addEntry, layoutStack = Kit.AddEntry, Kit.Layout
local newSplit, paint, hover = Kit.NewSplit, Kit.Paint, Kit.Hover
local newListButton, newEmptyRow, addSearchBox = Kit.NewListButton, Kit.NewEmptyRow, Kit.AddSearchBox

-- What the Settings files share. Debug.lua, Changelog.lua and About.lua load after this one and add
-- the functions that draw their parts (S.AddDebugRows, S.BuildChangelog, S.BuildAbout).
local S = {}
ns.SettingsUI = S

local modulesCategory -- the Modules page, the top Forever++ entry, for /fpp
local pages = {} -- module name -> the page it draws itself, for ns.OpenSettings(name)
local pageOrder = {} -- the modules with a page of their own, in sidebar order
local aboutCategory -- the About page, for ns.OpenAbout
local pagesBefore = {} -- subpages always before the modules' pages (Profiles)
local pagesAfter = {} -- and always after them (Changelog, About)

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

local function addCanvasPage(category, name, build)
    return Settings.RegisterCanvasLayoutSubcategory(category, canvasFrame(build), name)
end

-- Whether a module's own page is in the sidebar: always for a tool, and only while it's on for a
-- module the player turns on and off.
local function pageShown(name)
    local module = ns.modules[name]
    return module.alwaysOn or module.enabled
end

-- Puts a module's page in the sidebar or takes it out, as the module turns on and off. Settings has
-- no way to hide a page, so this adds it to or removes it from the Forever++ entry's subpages (its
-- own list, which Blizzard reads when it draws the sidebar). The sidebar isn't drawn again from
-- here: calling the category list's CreateCategories from our code built Blizzard's pooled category
-- buttons in a tainted call, and Blizzard's Social page then failed its Discord checks
-- (ADDON_ACTION_FORBIDDEN on C_Discord.IsUserOAuthed, 2026-11-04). Blizzard draws it again itself
-- when a page under an expanded entry is picked (any Forever++ page), the Game and AddOns tabs
-- switch, or an entry is expanded (Blizzard_CategoryList.lua SetCurrentCategory, `forever` branch).
--
-- The whole list is written each time, from what should be in it: the pages before the modules'
-- (Profiles), each module's page that shows, in order, then the pages after (Changelog, About).
-- Putting one page in or out at a counted place went wrong when several modules turned on at once
-- (a preset, a profile switch): a page counted as shown wasn't in the list yet, so the next went
-- in past the list's end, and the gap that left cut Changelog and About off the sidebar until a
-- /reload (2026-11-12).
local function updatePage(name)
    local list = pages[name] and modulesCategory.GetSubcategories and modulesCategory:GetSubcategories()
    if not list then
        return
    end
    local want = {}
    for _, page in ipairs(pagesBefore) do
        want[#want + 1] = page
    end
    for _, other in ipairs(pageOrder) do
        if pageShown(other) then
            want[#want + 1] = pages[other]
        end
    end
    for _, page in ipairs(pagesAfter) do
        want[#want + 1] = page
    end
    local same = #list == #want
    for i = 1, #want do
        same = same and list[i] == want[i]
    end
    if same then
        return
    end
    for i = #list, 1, -1 do
        list[i] = nil
    end
    for i, page in ipairs(want) do
        list[i] = page
    end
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
-- A module added (`added`) after the version the player last saw it in gets Blizzard's NEW label
-- after its name, the one Blizzard's own new settings get. So does an option added or changed
-- (`changed`) since then, unless its module is new itself (a longer word like CHANGED squeezes the
-- option's name), and the module's name in the list with it.
-- A module is seen once the player has clicked it and moved on (to another module, or off the
-- page): its labels stay while it shows. The page opens on the first module with a marked option.
-- What's saved stays small: the version everything was seen in (ns.db.seenVersion), and the version
-- each module was seen in since (ns.db.seenModules), dropped once nothing seen can be marked.
-- What's tagged after the last release in Changelog.lua isn't released yet, so only a development
-- copy has it: it stays marked whatever was seen, so everything added since the release shows.
local newRows = {} -- module name (a new module), module table (one with a marked option), or
                   -- option table -> true while it's marked
local newOrder -- the modules to mark, once trackNew has run
local selected -- the module shown on the right of the Modules page
local viewing -- the module the player is looking at, to call seen once they move on
local refreshAll -- redraws the Modules page (defined with it, below)

-- Probe: NewFeatureLabelTemplate is Mainline's (LibUIDropDownMenu uses it on Forever).
local function canLabel()
    return hasTemplate("NewFeatureLabelTemplate")
end

-- The newest version in Changelog.lua with a date, so released, and older than `before` if given.
local function lastRelease(before)
    for _, release in ipairs(ns.changelog or {}) do
        if release.date and (not before or ns.Text.NewerVersion(before, release.version)) then
            return release.version
        end
    end
    return "0"
end

-- Whether `version` is after the last release, so not released yet.
local function unreleased(version)
    return type(version) == "string" and ns.Text.NewerVersion(version, lastRelease()) and true
        or false
end

-- A version after the one module `name` was last seen in, and not after this one, or one not
-- released yet.
local function since(version, name)
    local Text = ns.Text
    if type(version) ~= "string" then
        return false
    end
    if unreleased(version) then
        return true
    end
    local seenIn = ns.db.seenVersion
    local module = ns.db.seenModules[name]
    if type(module) == "string" and Text.NewerVersion(module, seenIn) then
        seenIn = module
    end
    return Text.NewerVersion(version, seenIn) and not Text.NewerVersion(version, ns.version)
        and true or false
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

-- An update that keeps a NEW label just after `text` while `key` (a module's name, or one of its
-- options) is marked, or `other` (the slider in an option's row, or the module in the list). With
-- `after`, as newLabel.
local function newMark(parent, text, room, key, other, after)
    local show = newLabel(parent, text, room, after)
    return function()
        show(newRows[key] or (other and newRows[other]))
    end
end

-- Marks what's new in `newOrder`'s modules, afresh. With nothing marked but what's unreleased,
-- everything up to this version has been seen, so that's saved instead of each module.
local function markNew()
    wipe(newRows)
    local unseen -- something marked that seeing it takes away
    local function mark(key, module, version, name)
        if since(version, name) then
            newRows[key] = true
            if module then
                newRows[module] = true
            end
            unseen = unseen or not unreleased(version)
            return true
        end
    end
    for _, name in ipairs(newOrder or {}) do
        local module = ns.modules[name]
        -- All of a new module is new, so its options aren't marked.
        if not mark(name, nil, module.added, name) then
            for _, option in ipairs(module.options or {}) do
                if not option.debug and not mark(option, module, option.added, name) then
                    mark(option, module, option.changed, name)
                end
            end
        end
    end
    if not unseen and newOrder then
        if ns.Text.NewerVersion(ns.version, ns.db.seenVersion) then
            ns.db.seenVersion = ns.version
        end
        wipe(ns.db.seenModules)
    end
end

-- Saves that the player has seen the module they were looking at, once they move on from it, and
-- drops its labels.
local function moveOn(name)
    local left = viewing
    viewing = name
    local module = left and left ~= name and ns.modules[left]
    if module and (newRows[left] or newRows[module]) then
        ns.db.seenModules[left] = ns.version
        markNew()
        refreshAll()
    end
end

-- Whether the Modules page is the one showing.
local function onModulesPage()
    return SettingsPanel:IsShown() and SettingsPanel:GetCurrentCategory() == modulesCategory
end

-- The module on the right is being looked at while the Modules page shows; leaving the page moves
-- on from it.
local function updateSeen()
    moveOn(onModulesPage() and selected or nil)
end

-- Probe: Settings.CategoryChanged and GetCurrentCategory are Mainline's (the `forever` UI source
-- has them); without them nothing is marked new.
local function trackNew(order)
    if not (SettingsPanel and SettingsPanel.GetCurrentCategory and EventRegistry
        and EventRegistry.RegisterCallback and canLabel()) then
        return
    end
    newOrder = order
    markNew()
    EventRegistry:RegisterCallback("Settings.CategoryChanged", updateSeen, newRows)
    SettingsPanel:HookScript("OnShow", updateSeen)
    SettingsPanel:HookScript("OnHide", updateSeen)
end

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

-- Module categories ---------------------------------------------------------------------------

-- The Modules page's groups: a module's `category` and its label, in the order their labels sort
-- in the player's language, with Other last (ns.SettingsKit, which the quick toggles share).
local CATEGORIES = Kit.CATEGORIES
local CATEGORY_NAMES, CATEGORY_RANKS = Kit.CATEGORY_NAMES, Kit.CATEGORY_RANKS
local categoryOf = Kit.CategoryOf
S.CATEGORY_NAMES, S.CATEGORY_RANKS, S.categoryOf = CATEGORY_NAMES, CATEGORY_RANKS, categoryOf

-- Modules page --------------------------------------------------------------------------------
-- A page we draw ourselves, built the first time it's shown: under the title, a search box and
-- our Defaults button; then a compact checklist of every module on the left, grouped under small
-- gold category labels, and the selected module on the right, each side scrolling on its own.
-- Our own frames from Blizzard's templates and art (the Settings panel's minimal checkboxes,
-- sliders and dropdowns, and its sidebar highlight), so nothing of Blizzard's pooled Settings
-- rows is touched. Every change goes through ns.SetEnabled and ns.SetOption, then
-- ns.RefreshSetting, which puts that module back to what's saved wherever it shows, so /fpp and
-- the page agree.

local LIST_WIDTH = 186 -- the module list
local ROW_HEIGHT = 26 -- an option's row, as in Blizzard's lists
local INDENT = 10 -- an option under another (`requires`)
local CONTROL_LEFT = 165 -- where an option's control starts, after its name
local DESCRIPTION_LINES = 4 -- the room a description always takes, so the options stay put

local listed = {} -- the names of the modules on the page, by category, then title
local searchText = {} -- module name -> its title, description, options', and notices' text, lowercased
local filter, filterText -- the search text, lowercased and as typed, or nil while the box is empty
local newOnly -- the New checkbox: only modules marked NEW show, off each time Settings opens
local page -- the page's frames, once built
local bound = {} -- module name -> functions that put what shows of it back to what's saved
local refreshModule -- puts one module back to what's saved wherever it shows
local selectModule -- shows a module on the right of the Modules page (a conflict's button)

local function isNew(name)
    return (newRows[name] or newRows[ns.modules[name]]) and true or false
end

local function matches(name)
    if newOnly and not isNew(name) then
        return false
    end
    return not filter or (searchText[name] or ""):find(filter, 1, true) ~= nil
end

-- Whether any listed module is marked NEW.
local function anyNew()
    for _, name in ipairs(listed) do
        if isNew(name) then
            return true
        end
    end
    return false
end

-- Whether the player folded a category of the list, kept for the account. A search or the New
-- checkbox shows what it finds in a folded one too, so nothing it finds is hidden.
local function folded(group)
    local folds = ns.db.foldedCategories
    return type(folds) == "table" and folds[group] == true and not (filter or newOnly)
end

local function setFolded(group, fold)
    local folds = type(ns.db.foldedCategories) == "table" and ns.db.foldedCategories or {}
    folds[group] = fold or nil
    ns.db.foldedCategories = next(folds) and folds or nil
end

-- Whether the search shows a module of `group` (any module, without one).
local function anyMatch(group)
    for _, name in ipairs(listed) do
        if (not group or categoryOf(ns.modules[name]) == group) and matches(name) then
            return true
        end
    end
    return false
end

-- Runs `fn` now and whenever the module changes.
local function bind(name, fn)
    local list = bound[name]
    if not list then
        list = {}
        bound[name] = list
    end
    list[#list + 1] = fn
    fn()
end

-- Our Defaults button (askDefaults) at the top right of a page we draw: Modules, Changelog, About.
local function addPageDefaults(frame)
    local button = newButton(frame, SETTINGS_DEFAULTS or L.HOME_DEFAULTS, 96, askDefaults)
    button:SetPoint("TOPRIGHT", -10, -18)
    return button
end
S.addPageDefaults = addPageDefaults

local function setEnabled(name, on)
    ns.SetEnabled(name, on)
    ns.RefreshSetting(name)
end

local function setOption(module, option, value)
    ns.SetOption(module.name, option.key, value)
    ns.RefreshSetting(module.name)
end

-- A padlock, Blizzard's own (the group finder's, the quest log's), for a locked module. Probe: the
-- atlases are Mainline's, seen in the Forever UI source (build 70862); the file is older art.
local LOCK_ATLAS = ns.Frames.FirstAtlas("LFG-lock", "groupfinder-icon-lock", "QuestSharing-Padlock")
local LOCK_FILE = "Interface\\LFGFrame\\UI-LFG-ICON-LOCK"

-- The module's on/off checkbox, kept in step with its other one. A locked module (`locked`, one
-- the game broke) shows a padlock in its place instead, saying why on hover; its notice says more.
local function newModuleCheck(parent, name, size)
    local module = ns.modules[name]
    local box = newCheckbox(parent, size, function(checked) setEnabled(name, checked) end)
    if module.locked then
        -- The box stays for its place and the mouse (the row's highlight), unseen and unclickable.
        box:SetAlpha(0)
        box:SetEnabled(false)
        local lock = parent:CreateTexture(nil, "OVERLAY")
        lock:SetSize(size * 0.75, size * 0.75)
        lock:SetPoint("CENTER", box)
        if LOCK_ATLAS then
            lock:SetAtlas(LOCK_ATLAS)
        else
            lock:SetTexture(LOCK_FILE)
        end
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

-- Blizzard's menu dropdown for an option with `choices` (Kit.NewDropdown). Probe: Mainline's.
local function newDropdown(parent, module, option, width)
    return Kit.NewDropdown(parent, width, function()
        return option.choices
    end, function()
        return module.db[option.key]
    end, function(value)
        setOption(module, option, value)
    end)
end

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

-- What the search looks for in an option: its name and description (its tooltip), lowercased.
local function optionText(option)
    return strlower(format("%s\n%s", option.name or "", option.description or ""))
end

-- What the search looks for in a notice: its text and its tooltip's, lowercased. A notice's
-- tooltip can be a function (drawn when shown); only text that's there now is searched.
local function noticeText(notice)
    local description = notice.description
    return strlower(format("%s\n%s", type(notice.text) == "string" and notice.text or "",
        type(description) == "string" and description or ""))
end

-- A module's notices as a list: ns.Start makes a lone one a list, but the search reads them too.
local function noticesOf(module)
    local notices = module.notice
    if type(notices) == "table" and notices[1] == nil then
        return { notices }
    end
    return type(notices) == "table" and notices or {}
end

-- The selected module's rows -------------------------------------------------------------------
-- A view is a stack of the module's rows: a name on the left and its control after. Its
-- `updates` put its controls back to what's saved.

-- A row: `text` on the left, gold while `on()` and grey otherwise, and the space after it for a
-- control. Shown only while `shown()` is true, when given.
local function addRow(view, text, indent, on, shown)
    local row = CreateFrame("Frame", nil, view)
    row:EnableMouse(true)
    row:SetWidth(view:GetWidth())
    local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", 4 + indent, 0)
    label:SetWidth(CONTROL_LEFT - 8 - indent)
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

-- Highlights `row` like a selected sidebar entry while the search finds `text` in it.
local function addFound(view, row, text)
    local r, g, b = NORMAL_FONT_COLOR:GetRGB()
    local highlight = ns.Frames.RowTexture(row, "BACKGROUND", "Options_List_Active", r, g, b, 0.15)
    highlight:Hide()
    local entry = { row = row, highlight = highlight, text = text }
    view.found[#view.found + 1] = entry
    return entry
end

-- How wide a dropdown or button is in a row with `room` after the option's name.
local function controlWidth(room)
    return min(180, room - 16)
end

-- How wide every slider is, its arrows included, so they all look alike whatever their values.
local SLIDER_WIDTH = 180

-- How wide a slider starting `left` into a row with `room` is: SLIDER_WIDTH, or less where its
-- value label (drawn after it) wouldn't fit.
local function sliderWidth(row, option, room, left)
    local measure = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local widest = 0
    for _, value in ipairs({ option.min, option.max }) do
        measure:SetText(sliderText(option, value))
        widest = max(widest, ns.Text.Width(measure))
    end
    measure:Hide()
    return max(60, min(SLIDER_WIDTH, room - 16 - left - widest - 12))
end

-- The room the reset arrow takes at the end of an option's row.
local RESET_SIZE = 20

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
            if module.db[each.key] ~= ns.BaseValue(module, each.key) then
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
end

-- One of the module's options, with `byKey` for the option it's under (`requires`) or the slider
-- in its row (`slider`), and `done` for those already drawn. With `gate`, it's also off while that
-- returns false (the Debug module's rows, off with Debug).
local function addOptionRow(view, module, option, byKey, done, gate)
    local parent = option.requires and byKey[option.requires]
    -- Greyed out as ns.OptionOn says: with the module, its part, what it needs, and every option
    -- it's under.
    local function on()
        if gate and not gate() then
            return false
        end
        return ns.OptionOn(module, option)
    end
    -- While what it needs isn't there, its tooltip says what that is (`needs`), in red under the
    -- description, so a greyed-out row explains itself.
    local description = option.description
    if option.available and option.needs then
        description = function()
            if option.available() then
                return option.description
            end
            return format("%s\n\n%s", option.description or "", RED_FONT_COLOR:WrapTextInColorCode(option.needs))
        end
    end
    local depth, up = 0, parent
    while up do
        depth = depth + 1
        up = up.requires and byKey[up.requires]
    end
    local indent = depth * INDENT
    -- A part's checkbox or dropdown (`toggle`) has the part's own name, like any option.
    -- `shown`: an option that only matters with others set a certain way is only there then.
    local shown = option.shown and function() return option.shown(module.db) and true or false end
    local row, label = addRow(view, option.name, indent, on, shown)
    local updates = view.updates
    local pair = option.slider and byKey[option.slider]
    -- Highlighted while the search finds it (or the slider in it).
    view.optionRows[option.key] = addFound(view, row,
        optionText(option) .. (pair and "\n" .. optionText(pair) or ""))
    local paired = pair and ns.OptionKind(pair) == "slider"
    local kind = ns.OptionKind(option)
    local box
    if paired or kind == "checkbox" then
        box = newCheckbox(row, 30, function(checked) setOption(module, option, checked) end)
        box:SetPoint("LEFT", CONTROL_LEFT, 0)
    end
    -- The name wraps narrower while it's marked NEW, so the row's height follows it, unless the
    -- mark goes after a lone checkbox instead. A slider in the row has no name of its own here, so
    -- its mark goes on the row's.
    local mark = newMark(row, label, CONTROL_LEFT - 8 - indent, option, pair,
        not paired and box or nil)
    updates[#updates + 1] = function()
        mark()
        row:SetHeight(max(ROW_HEIGHT, label:GetStringHeight() + 8))
    end
    local room = view:GetWidth() - CONTROL_LEFT - RESET_SIZE
    addResetButton(view, row, module, option, paired and pair or nil, on)
    if box then
        updates[#updates + 1] = function()
            box:SetChecked(module.db[option.key] and true or false)
            box:SetEnabled(on())
        end
        addTooltip(row, option.name, description, box)
        if not paired then
            return
        end
        -- Its slider in the same row, greyed while the checkbox is off.
        done[pair.key] = true
        local slider = newSlider(row, module, pair, sliderWidth(row, pair, room, 36))
        if slider then
            slider:SetPoint("LEFT", box, "RIGHT", 6, 0)
            updates[#updates + 1] = function()
                slider:SetValue(module.db[pair.key])
                slider:SetEnabled(on() and module.db[option.key] and true or false)
            end
        end
    elseif kind == "slider" then
        local slider = newSlider(row, module, option, sliderWidth(row, option, room, 6))
        if not slider then
            return -- leave the option at its default without one
        end
        slider:SetPoint("LEFT", CONTROL_LEFT + 6, 0)
        updates[#updates + 1] = function()
            slider:SetValue(module.db[option.key])
            slider:SetEnabled(on())
        end
        addTooltip(row, option.name, description, slider.Slider)
    elseif kind == "dropdown" then
        local dropdown = newDropdown(row, module, option, controlWidth(room))
        if not dropdown then
            return
        end
        dropdown:SetPoint("LEFT", CONTROL_LEFT + 6, 0)
        updates[#updates + 1] = function()
            dropdown:GenerateMenu()
            dropdown:SetEnabled(on())
        end
        addTooltip(row, option.name, description, dropdown)
    end
end

-- A row with a button: one of `module.actions`, the module's notice, or the way to its own page.
-- `title` heads its tooltip when `text` isn't plain.
local function addButtonRow(view, text, on, shown, button, fn, tooltip, title)
    local row = addRow(view, text, 0, on, shown)
    local control = newButton(row, button, min(180, view:GetWidth() - CONTROL_LEFT - 16), fn)
    control:SetPoint("LEFT", CONTROL_LEFT + 6, 0)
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

-- Scrolls the view to the option `key` and lights its row up for a moment, as the search does.
local FLASH = 1.5 -- seconds
local function goToOption(view, key)
    local entry = view.optionRows[key]
    if not (entry and page) then
        return
    end
    scrollTo(page.pane, page.paneContent, entry.row, nil, view.shelf)
    entry.highlight:Show()
    if C_Timer then
        C_Timer.After(FLASH, function()
            entry.highlight:SetShown(filter and entry.text:find(filter, 1, true) ~= nil or false)
        end)
    end
end

-- Opens another module and goes to its option `key`: a conflict's button, or a notice's `goTo`.
local function goToModuleOption(name, key)
    selectModule(name)
    local otherView = page and page.views[name]
    if otherView then
        goToOption(otherView, key)
    end
end

-- The option `key` of module `name`, for a button's "Go to" name.
local function findOption(name, key)
    local other = ns.modules[name]
    for _, each in ipairs(other and other.options or {}) do
        if each.key == key then
            return each
        end
    end
end

-- Under an option, a gray row for each of its `conflicts` ({ key, when = fn(db), text }) while
-- `when` is true: it and the option `key` can't both work as set. A button goes to that one,
-- unless it's within two rows above or below (`options` in the order they're drawn, with this one
-- at `index`), where it's in sight and the line alone is enough. With `module` (another module's
-- name), `key` is that module's option, `when(db, otherDB)` gets its settings too, the row shows only while that
-- module is on, and the button opens it there.
local function addConflictRows(view, module, options, index)
    local option = options[index]
    for _, conflict in ipairs(option.conflicts or {}) do
        local beside = false
        local other
        local otherModule = conflict.module and ns.modules[conflict.module]
        for i, each in ipairs(otherModule and otherModule.options or options) do
            if each.key == conflict.key then
                other, beside = each, not otherModule and i ~= index and abs(i - index) <= 2
            end
        end
        if other and otherModule then
            local function shown()
                return module.db.enabled and otherModule.db.enabled
                    and conflict.when(module.db, otherModule.db) and true or false
            end
            addGrayRow(view, conflict.text, shown, format(L.SETTINGS_CONFLICT_GO, other.name), function()
                goToModuleOption(conflict.module, conflict.key)
            end)
        elseif other then
            local function shown()
                return module.db.enabled and conflict.when(module.db) and true or false
            end
            addGrayRow(view, conflict.text, shown, not beside and format(L.SETTINGS_CONFLICT_GO, other.name) or nil,
                function()
                    goToOption(view, conflict.key)
                end)
        end
    end
end

-- A line of text across the view: a section's header, a smaller one inside it, or "no options".
local function addLine(view, font, text, gap)
    local row = CreateFrame("Frame", nil, view)
    row:SetSize(view:GetWidth(), font == "GameFontHighlightLarge" and 24 or ROW_HEIGHT)
    local line = row:CreateFontString(nil, "OVERLAY", font)
    line:SetPoint("LEFT", 4, 0)
    line:SetText(text)
    addEntry(view, row, nil, gap or 16)
end

-- The module's rows, under its title, category and description: its notice, then its options and
-- buttons in the order it lists them, or a line saying it has none. Each change of `section`
-- starts a header with its name; options before the first section get an Options header. Inside a
-- section, each change of `subsection` (a part's own sections) starts a smaller one.
local function addModuleRows(view, module)
    local name = module.name
    local function on()
        return module.db.enabled and not module.locked and true or false
    end
    -- A gray row while `shown()` is true (always without one), such as a Blizzard setting the
    -- module needs being off, with a button that fixes it. ns.CVars.OffNotice makes one for a CVar.
    -- One without a `button` only says so, across the whole row: a warning kept out of the
    -- description. `module.notice` is a list of them by now (ns.Start).
    local notices = module.notice
    -- A module with its own page: the sidebar can't be drawn again from here (see updatePage), so
    -- say the page comes and goes once another page is picked.
    if pages[name] and not module.alwaysOn then
        local list = { { text = format(L.SETTINGS_PAGE_NOTE, module.pageTitle or module.title or name) } }
        for _, notice in ipairs(notices or {}) do
            list[#list + 1] = notice
        end
        notices = list
    end
    for _, notice in ipairs(notices or {}) do
        -- A notice about another module's option being off ({ module, key } in `goTo`) gets a
        -- button that opens that module at the option, as a conflict row's does.
        local target = notice.goTo and not notice.button and findOption(notice.goTo.module, notice.goTo.key)
        local row
        if target then
            row = addGrayRow(view, notice.text, notice.shown, format(L.SETTINGS_CONFLICT_GO, target.name),
                function()
                    goToModuleOption(notice.goTo.module, notice.goTo.key)
                end, notice.description)
        else
            row = addGrayRow(view, notice.text, notice.shown, notice.button, function()
                notice.fn()
                refreshModule(name)
                -- A CVar can change a moment later (ns.CVars waits out combat).
                if C_Timer then
                    C_Timer.After(0.2, function() refreshModule(name) end)
                end
            end, notice.description)
        end
        -- Highlighted while the search finds it, as an option's row is.
        addFound(view, row, noticeText(notice))
    end
    -- A locked module (one the game broke) shows only why: none of its options or buttons can do
    -- anything while it can't be turned on.
    if module.locked then
        return
    end
    local options, byKey, done = {}, {}, {}
    -- A part with no options of its own (`plain`) is one checkbox or dropdown row with no header of
    -- its own. Those rows sit together after everything else, and a section only they share (Item
    -- Tooltips' More Lines) gets one header over them.
    local own, plainOnes = {}, {}
    for _, option in ipairs(module.options or {}) do
        if option.part and not option.debug then
            own[option.part] = true
        end
    end
    local function plain(option)
        return option.toggle and not own[option.key]
    end
    for _, option in ipairs(module.options or {}) do
        if not option.debug then
            local list = plain(option) and plainOnes or options
            list[#list + 1] = option
            byKey[option.key] = option
        end
    end
    for _, option in ipairs(plainOnes) do
        options[#options + 1] = option
    end
    local rowsIn = {}
    for _, option in ipairs(options) do
        if option.section then
            rowsIn[option.section] = (rowsIn[option.section] or 0) + 1
        end
    end
    -- Whether the option's section gets a header: not a plain part's alone.
    local function headed(option)
        return option.section ~= nil and not (plain(option) and rowsIn[option.section] == 1)
    end
    -- A module's own page needs no button here: it's in the sidebar while the module is on (the
    -- Debug module's rows are on its page, S.BuildDebugPage).
    if #options == 0 and not module.actions then
        if not pages[name] then
            addLine(view, "GameFontDisable", L.SETTINGS_NO_OPTIONS)
        end
        return
    end
    -- A button with a `section` sits at the top of that section, under its header, before its
    -- options; the rest come after every option.
    local actionsIn, loose = {}, {}
    for i, action in ipairs(module.actions or {}) do
        local list = action.section and actionsIn[action.section] or nil
        if action.section and not list then
            list = {}
            actionsIn[action.section] = list
        end
        local entry = { action = action, index = i }
        if list then
            list[#list + 1] = entry
        else
            loose[#loose + 1] = entry
        end
    end
    local function addActions(list)
        for _, entry in ipairs(list or {}) do
            local action = entry.action
            -- A part's button is greyed out while the part is off, as its options are.
            local live = on
            if action.part then
                live = function()
                    return on() and ns.PartOn(module, action.part)
                end
            end
            addButtonRow(view, action.name, live, nil, action.button, actionFn(module, action, entry.index),
                action.description)
        end
    end
    local section, subsection
    -- The first row always has a header over it: Options, when its own section draws none.
    if not (options[1] and headed(options[1])) then
        addLine(view, "GameFontHighlightLarge", L.SETTINGS_OPTIONS)
    end
    for i, option in ipairs(options) do
        local pending
        if option.section and option.section ~= section then
            section, subsection = option.section, nil
            if headed(option) then
                addLine(view, "GameFontHighlightLarge", section)
            end
            -- A section's buttons go at its top: after a part's own checkbox, which heads it.
            pending = actionsIn[section]
            actionsIn[section] = nil
            if not option.toggle then
                addActions(pending)
                pending = nil
            end
        end
        if option.subsection and option.subsection ~= subsection then
            subsection = option.subsection
            addLine(view, "GameFontHighlight", subsection, 8)
        end
        if not done[option.key] then
            addOptionRow(view, module, option, byKey, done)
            addConflictRows(view, module, options, i)
        end
        addActions(pending)
    end
    -- Buttons of a section no option is in, under its own header, then the rest.
    for _, action in ipairs(module.actions or {}) do
        local list = action.section and actionsIn[action.section]
        if list then
            addLine(view, "GameFontHighlightLarge", action.section)
            addActions(list)
            actionsIn[action.section] = nil
        end
    end
    addActions(loose)
end
S.addOptionRow, S.addButtonRow, S.addLine = addOptionRow, addButtonRow, addLine

-- The module on the right: its title, its category, its description in DESCRIPTION_LINES, and its
-- Enabled checkbox in a row like its options', over its rows.
local function buildView(name)
    local module = ns.modules[name]
    local title = module.title or name
    local width = page.paneWidth
    local view = Kit.NewView(page.paneContent, width)
    view:SetPoint("TOPLEFT")

    local heading = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
    heading:SetPoint("TOPLEFT", 4, -4)
    heading:SetJustifyH("LEFT")
    heading:SetWordWrap(false)
    heading:SetText(title)
    view.updates[#view.updates + 1] = newMark(view, heading, width - 12, name)

    local group = view:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    group:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
    group:SetText(CATEGORY_NAMES[categoryOf(module)])
    local description = view:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    description:SetPoint("TOPLEFT", group, "BOTTOMLEFT", 0, -10)
    description:SetWidth(width - 12)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    -- The height of DESCRIPTION_LINES lines of this font, measured.
    description:SetText(("X\n"):rep(DESCRIPTION_LINES - 1) .. "X")
    local height = description:GetStringHeight()
    description:SetHeight(height)
    if description.SetMaxLines then
        description:SetMaxLines(DESCRIPTION_LINES) -- longer text ends in "..."
    end
    description:SetText(module.description or "")
    -- The whole description in a tooltip when it's cut short. Probe: IsTruncated is Mainline's.
    if description.IsTruncated then
        local hit = CreateFrame("Frame", nil, view)
        hit:SetAllPoints(description)
        hit:EnableMouse(true)
        hit:SetScript("OnEnter", function()
            if description:IsTruncated() then
                showTooltip(hit, title, module.description)
            end
        end)
        hit:SetScript("OnLeave", Kit.HideTooltip)
    end
    view.top = 4 + heading:GetStringHeight() + 4 + group:GetStringHeight() + 10 + height + 6

    local row = addRow(view, L.SETTINGS_ENABLED, 0)
    local box = newModuleCheck(row, name, 30)
    box:SetPoint("LEFT", CONTROL_LEFT, 0)
    -- A sample of what the module changes, drawn by its own code (Lib/Previews.lua), over its rows.
    if ns.Previews.Has(module) and not module.locked then
        addLine(view, "GameFontHighlightLarge", L.PREVIEW_TITLE)
        local shelf = ns.Previews.NewShelf(view, module, width)
        addEntry(view, shelf)
        view.shelf = shelf
        -- A live preview grows and shrinks to what it shows: the rows under it move with it.
        function shelf.OnResize()
            if page.views[selected] == view then
                layoutStack(view)
                page.paneContent:SetHeight(view:GetHeight())
            end
        end
        view.updates[#view.updates + 1] = shelf.Refresh
    end
    addModuleRows(view, module)
    bind(name, view.Refresh)
    return view
end

---Draws the Debug module's own page, in the sidebar while it's on: the rows Debug.lua adds (its
---tools, and every module's debug options and buttons, under their sections), scrolling, in the
---same rows as the Modules page's, so they look and work the same.
---@param frame table the empty page
function S.BuildDebugPage(frame)
    local module = ns.modules.Debug
    Kit.AddPageTitle(frame, module.pageTitle or module.title)
    local scroll = Kit.NewScroll(frame)
    scroll:SetPoint("TOPLEFT", 4, -60)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    local width = frame:GetWidth()
    width = (width > 0 and width or 615) - 40
    local view = Kit.NewView(scroll, width)
    scroll:SetScrollChild(view)
    S.AddDebugRows(view, function()
        return module.db.enabled and true or false
    end)
    local function update()
        view.Refresh()
        layoutStack(view)
    end
    bind(module.name, update)
    for other in pairs(view.follows) do
        if other ~= module.name then
            bind(other, update)
        end
    end
    frame:HookScript("OnShow", update)
end

-- The module list ------------------------------------------------------------------------------

-- Highlights the options of `view` the search finds. With `reveal`, scrolls the first of them into
-- sight when it's below what shows.
local function markFound(view, reveal)
    local first
    for _, entry in ipairs(view.found) do
        local found = filter and entry.text:find(filter, 1, true) ~= nil
        entry.highlight:SetShown(found)
        first = first or found and entry.row
    end
    if reveal then
        scrollTo(page.pane, page.paneContent, first, true, view.shelf)
    end
end

-- Keeps the shown module's preview at the top of the pane once the page scrolls past it, so it
-- stays in view beside the options it shows.
local function pinShelf()
    local view = selected and page.views[selected]
    local shelf = view and view.shelf
    if shelf then
        shelf.Place()
    end
end

-- Shows `name` on the right (nil for none).
local function choose(name)
    selected = name
    for _, row in pairs(page.rows) do
        paint(row)
    end
    for other, view in pairs(page.views) do
        view:SetShown(other == name)
    end
    if name then
        local view = page.views[name]
        if not view then
            view = buildView(name)
            page.views[name] = view
        end
        layoutStack(view)
        page.paneContent:SetHeight(view:GetHeight())
        page.pane:SetVerticalScroll(0)
        pinShelf()
        markFound(view, true)
    end
    -- Last, since moving on from a module with labels redraws the page.
    if newOrder and onModulesPage() then
        moveOn(name)
    end
end

-- Shows `name` on the right and scrolls the list to it, opening its category if it's folded.
function selectModule(name)
    local group = categoryOf(ns.modules[name])
    if folded(group) then
        setFolded(group, false)
        layoutStack(page.list)
    end
    choose(name)
    scrollTo(page.listScroll, page.list, page.rows[name])
end

-- The first listed module with an option the player hasn't seen yet, or nil.
local function firstNew()
    for _, name in ipairs(listed) do
        if newRows[ns.modules[name]] then
            return name
        end
    end
end

local RED = RED_FONT_COLOR

-- A row of the list: the module's checkbox and its name, white while it's on and grey while it's
-- off, red while it can't work (`module:Problem()`, its notice says why; on or off, since a module
-- can turn itself off for it), with a NEW label while it's new. Clicking it selects the module.
local function newListRow(name)
    local module = ns.modules[name]
    local row = newListButton(page.list, function() return selected == name end)
    local box = newModuleCheck(row, name, 22)
    box:SetPoint("LEFT", 0, 0)
    -- The checkbox takes the mouse from the row, so it keeps the row's highlight.
    box:HookScript("OnEnter", function() hover(row, true) end)
    box:HookScript("OnLeave", function() hover(row, false) end)
    local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("LEFT", box, "RIGHT", 2, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    text:SetText(module.title or name)
    local mark = newMark(row, text, LIST_WIDTH - 26, name, module)
    -- The whole title in a tooltip when the list cuts it short (a longer translation), as the
    -- description does. The list keeps its width, so the options beside it keep theirs. Probe:
    -- IsTruncated is Mainline's.
    if text.IsTruncated then
        row:HookScript("OnEnter", function()
            if text:IsTruncated() then
                showTooltip(row, module.title or name)
            end
        end)
        row:HookScript("OnLeave", Kit.HideTooltip)
    end
    bind(name, function()
        local font = module.db.enabled and not module.locked and GameFontHighlight or GameFontDisable
        text:SetFontObject(font)
        -- The color is set either way, since a color set on the text outlasts a change of font
        -- object.
        if RED and module.Problem and module:Problem() then
            text:SetTextColor(RED:GetRGB())
        else
            text:SetTextColor(font:GetTextColor())
        end
        mark()
    end)
    row:SetScript("OnClick", function()
        if selected ~= name then
            choose(name)
        end
    end)
    return row
end

-- Lays out the modules the search shows, keeps the selection on one of them (the first, when it
-- hides the selected one), and lays out the selected module's rows.
-- `reveal` scrolls the first option the search finds into sight (see markFound).
local function relayout(reveal)
    if not page then
        return
    end
    if newOnly and not anyNew() then
        page.empty.text:SetText(L.SETTINGS_NOTHING_NEW)
    else
        page.empty.text:SetText(format(L.SETTINGS_NO_MATCH, filterText or ""))
    end
    layoutStack(page.list)
    if not (selected and matches(selected)) then
        local first
        for _, name in ipairs(listed) do
            if matches(name) then
                first = name
                break
            end
        end
        choose(first)
    elseif page.views[selected] then
        layoutStack(page.views[selected])
        page.paneContent:SetHeight(page.views[selected]:GetHeight())
        markFound(page.views[selected], reveal)
    end
end

function refreshModule(name)
    for _, fn in ipairs(bound[name] or {}) do
        fn()
    end
    relayout()
end

function refreshAll()
    for _, list in pairs(bound) do
        for _, fn in ipairs(list) do
            fn()
        end
    end
    relayout()
end

-- A category's gold label, with Blizzard's minus and plus button before it: clicking the label
-- folds its modules away and opens them again. Folded, it says how many modules are in it. While
-- a search or the New checkbox narrows the list, every category is open and a click does nothing.
local function newCategoryLabel(group)
    local label = CreateFrame("Button", nil, page.list)
    label:SetSize(LIST_WIDTH, 16)
    local button = label:CreateTexture(nil, "ARTWORK")
    button:SetSize(14, 14)
    button:SetPoint("BOTTOMLEFT", 0, 1)
    local glow = label:CreateTexture(nil, "HIGHLIGHT")
    glow:SetTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
    glow:SetBlendMode("ADD")
    glow:SetAllPoints(button)
    local text = label:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("LEFT", button, "RIGHT", 3, 0)
    local count = label:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    count:SetPoint("LEFT", text, "RIGHT", 4, 0)
    text:SetText(CATEGORY_NAMES[group])
    local names = {}
    for _, name in ipairs(listed) do
        if categoryOf(ns.modules[name]) == group then
            names[#names + 1] = name
        end
    end
    -- NEW after the count while folded over a module marked NEW, which would show otherwise.
    local showNew = newLabel(label, count, 60)
    local function anyNewIn()
        for _, name in ipairs(names) do
            if isNew(name) then
                return true
            end
        end
        return false
    end
    function label.draw()
        local fold = folded(group)
        button:SetTexture("Interface\\Buttons\\UI-" .. (fold and "Plus" or "Minus") .. "Button-Up")
        button:SetDesaturated((filter or newOnly) and true or false)
        count:SetText(fold and format("(%d)", #names) or "")
        showNew(fold and anyNewIn())
    end
    label:SetScript("OnClick", function()
        if filter or newOnly then
            return
        end
        setFolded(group, not folded(group))
        relayout()
    end)
    return label
end

-- The Modules page's search: the list narrows to the modules whose title or description has the
-- text, or an option's name or description, and those options are highlighted on the right.
local function searchModules(text)
    filter = text ~= "" and strlower(text) or nil
    filterText = text
    relayout(true)
end

-- A New checkbox left of the search box that narrows the list to the modules marked NEW, with the
-- search on top. It's off each time Settings opens, so the whole list is what the page opens on.
-- Without NEW labels on this client (trackNew didn't run), there's nothing to show, so no checkbox.
local function addNewOnly(frame, anchor)
    if not newOrder then
        return
    end
    local box = Kit.AddLabeledCheck(frame, anchor, L.SETTINGS_NEW_ONLY, function(checked)
        newOnly = checked or nil
        relayout()
    end)
    SettingsPanel:HookScript("OnShow", function()
        box:SetChecked(false)
        if newOnly then
            newOnly = nil
            relayout()
        end
    end)
end

-- While the Modules page is shown, the modules with a `cvar` option follow that CVar when it changes
-- somewhere else (Blizzard's own panel, a console command), once however many change at a time.
-- CVAR_UPDATE is heard only then; OnShow's refreshAll covers changes made while it was hidden.
local function followCVars(frame)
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

-- "Profile: Raid" beside the Modules page's title while there is more than one profile, so the
-- player knows which one the checkboxes change.
local function addProfileNote(frame, title)
    local note = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    note:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 12, 2)
    local Profiles = ns.Profiles
    local function update()
        note:SetShown(Profiles.Count() > 1)
        note:SetText(format(L.PROFILES_MODULES_NOTE, Profiles.Name(Profiles.Current())))
    end
    update()
    frame:HookScript("OnShow", update)
    Profiles.OnChanged(update)
end

local function buildModules(frame)
    addProfileNote(frame, Kit.AddPageTitle(frame, L.MODULES))
    page = newSplit(frame, LIST_WIDTH)
    page.rows, page.views = {}, {}
    page.pane:HookScript("OnVerticalScroll", pinShelf)

    local defaults = addPageDefaults(frame)
    page.search = addSearchBox(frame, defaults, L.SETTINGS_SEARCH, searchModules)
    addNewOnly(frame, page.search or defaults)

    -- "No modules match" while the search hides them all, or "Nothing new" while the New checkbox
    -- is on and nothing is marked.
    local empty = newEmptyRow(page.list, LIST_WIDTH)
    page.empty = empty
    addEntry(page.list, empty, function() return not anyMatch() end)
    local group
    for _, name in ipairs(listed) do
        local current = categoryOf(ns.modules[name])
        if current ~= group then
            group = current
            local label = newCategoryLabel(current)
            addEntry(page.list, label, function()
                label.draw()
                return anyMatch(current)
            end, 12)
        end
        page.rows[name] = newListRow(name)
        addEntry(page.list, page.rows[name], function() return matches(name) and not folded(current) end)
    end

    -- Opens on the module ns.OpenSettings asked for, or the first with a new option to see, or
    -- else the first.
    selected = selected or firstNew()
    if selected then
        selectModule(selected)
    end
    relayout()
    -- After /fpp or a preset changed things while the page was closed, and for notices.
    frame:HookScript("OnShow", refreshAll)
    followCVars(frame)
end

-- Puts the version last seen back to the release before this one, so the Modules page marks what a
-- player updating from it would see, and opens it the way it would open for them: on the first
-- module with a marked option. A module's marks go once it's been clicked, as they do after an
-- update. Once this version is released it's the last release itself, so it can't be the one.
function S.resetSeen()
    ns.db.seenVersion = lastRelease(ns.version)
    wipe(ns.db.seenModules)
    markNew()
    if page then
        selected = firstNew()
        refreshAll()
        if selected then
            selectModule(selected)
        end
    end
    open(modulesCategory)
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
    local subpages = Settings.RegisterCanvasLayoutSubcategory ~= nil
    local order = byTitle()
    trackNew(order)
    -- Modules by category, then title: the order of the Modules page and of the tool pages.
    local grouped = {}
    for _, group in ipairs(CATEGORIES) do
        for _, name in ipairs(order) do
            if categoryOf(ns.modules[name]) == group[1] then
                grouped[#grouped + 1] = name
            end
        end
    end
    for _, name in ipairs(grouped) do
        local module = ns.modules[name]
        if not module.alwaysOn then
            listed[#listed + 1] = name
            local text = { strlower(format("%s\n%s", module.title or name,
                module.description or "")) }
            for _, option in ipairs(module.options or {}) do
                if not option.debug then
                    text[#text + 1] = optionText(option)
                end
            end
            for _, notice in ipairs(noticesOf(module)) do
                text[#text + 1] = noticeText(notice)
            end
            if name == "Debug" and S.DebugSearchText then
                text[#text + 1] = S.DebugSearchText()
            end
            searchText[name] = concat(text, "\n")
        end
    end

    -- The top Forever++ entry is the Modules page; without subpages it's the only one.
    local category = Settings.RegisterCanvasLayoutCategory(canvasFrame(buildModules), ns.title)
    modulesCategory = category
    if not subpages then
        Settings.RegisterAddOnCategory(category)
        return
    end

    -- Profiles first, right after the Modules entry.
    pagesBefore[1] = addCanvasPage(category, L.PROFILES, S.BuildProfiles)
    -- Pages modules draw themselves (tools such as Console Variables): the players' by title, then
    -- the developers', Debug last (Kit.PageOrder).
    local withPage = {}
    for _, name in ipairs(order) do
        if ns.modules[name].BuildPage then
            withPage[#withPage + 1] = ns.modules[name]
        end
    end
    for _, module in ipairs(Kit.PageOrder(withPage)) do
        local name = module.name
        pages[name] = addCanvasPage(category, module.pageTitle or module.title or name, function(frame)
            module:BuildPage(frame)
        end)
        pageOrder[#pageOrder + 1] = name
    end
    for _, name in ipairs(pageOrder) do
        updatePage(name)
    end
    pagesAfter[1] = addCanvasPage(category, L.CHANGELOG, S.BuildChangelog)
    aboutCategory = addCanvasPage(category, L.ABOUT, S.BuildAbout)
    pagesAfter[2] = aboutCategory
    Settings.RegisterAddOnCategory(category)
end

---Opens the Forever++ Modules page in Settings, or a module: its own page, or the Modules page
---with it selected (after combat, if the player is in combat).
---@param name? string a module
---@return boolean opened false when this client's Settings can't open to it
function ns.OpenSettings(name)
    if name and pages[name] and pageShown(name) then
        return open(pages[name])
    end
    if name and searchText[name] then
        if page then
            -- Searching for something else would hide it.
            if not matches(name) and page.search then
                page.search:SetText("")
            end
            selectModule(name)
        else
            selected = name -- the page opens on it
        end
    end
    return open(modulesCategory)
end

---Opens the Forever++ About page in Settings (after combat, if the player is in combat).
---@return boolean opened false when this client's Settings can't open to it
function ns.OpenAbout()
    return open(aboutCategory)
end

---Updates a module's controls after it changed somewhere else (/fpp toggle, set, a preset).
---@param name string
function ns.RefreshSetting(name)
    refreshModule(name)
    updatePage(name)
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
