-- The Settings page (docs/settings-layout.md): a tab per group across the top with a search box
-- at its end, the picked group's modules in a list on the left with the picked module's parts open
-- under it, and that module's page on the right: a head (its checkbox and title, how many parts
-- are on, Defaults, and Open Page for a module with a tool page), then, scrolling,
-- its description, notices, preview, its own options under their headers, and a band per part.
--
-- What it shows is Model.lua's to say; this file only draws it, with the rows Settings.lua has. One
-- page is one S.NewPage(frame, form): everything it keeps is in that call, so the same code draws
-- it in Blizzard's panel and, later, in a window of our own, each at its form's sizes.
--
-- A search shows what it finds in the page's place, the list dimmed behind it, and a result opens
-- where it is. Every tool page (`BuildPage`) is on the Tools tab after the groups' (Model.Tools):
-- in our window a list of them in the list's place, in the panel a row of small tabs over the
-- page, which hasn't the width for both, and the picked page beside or under it. Every way to a
-- tool page opens it there.
--
-- Drawn in Blizzard's own Settings panel art (Kit.ART): the list's category header and buttons,
-- the page title's font and divider, a part's band as the expand bar, and the rows' hover wash.
-- The list's minus and a band's bar fold for the session only, nothing saved.
local _, ns = ...

local ipairs, pairs, format, type = ipairs, pairs, string.format, type
local min, max, floor, sort, wipe, concat = math.min, math.max, math.floor, table.sort, wipe, table.concat
local CreateFrame = CreateFrame
local C_Timer = C_Timer
local L = ns.L
local S = ns.SettingsUI
local Kit = ns.SettingsKit
local Model = ns.SettingsModel
local newCheckbox, newButton = Kit.NewCheckbox, Kit.NewButton
local addEntry, layoutStack = Kit.AddEntry, Kit.Layout

-- The sizes of each form the page is drawn in. `list` is the module list's width, `control` the
-- column an option's control sits in at the page's right, `row` and `part` the list's row heights.
local FORMS = {
    panel = { list = 196, control = 170, row = 22, part = 19, tabFont = "GameFontNormalSmall", tabPad = 14,
        search = 130 },
    -- Our own window (Settings/Window.lua): wider, so every tab is at full size.
    window = { list = 250, control = 190, row = 24, part = 20, tabFont = "GameFontNormal", tabPad = 22,
        search = 180, window = true },
}

-- How wide the control column of a view `wide` across is: the form's, or up to CONTROL_WIDE on a
-- wide view, so a slider has room for its value beside it ("Until Reload") and every row's control
-- still starts at the one column. Seen in game (2026-12-07): a slider in the window's 190 was a stub.
-- The control column follows only the page's width, never what a page holds, so every page at a
-- size lines its controls up at the same place. CONTROL_SLIDER fits a checkbox's slider beside it
-- with its value; CONTROL_NAME is the least an option's name keeps when the page is too narrow.
local CONTROL_SHARE, CONTROL_WIDE, CONTROL_SLIDER, CONTROL_NAME = 0.45, 330, 260, 150
local function controlColumn(form, wide)
    local column = max(form.control, CONTROL_SLIDER, min(CONTROL_WIDE, floor(wide * CONTROL_SHARE)))
    return max(form.control, min(column, wide - S.RESET_SIZE - CONTROL_NAME))
end

-- Our window's own pages, tabs at the right end of its tab row: a key, the tab's string, and the
-- function of ns.SettingsUI that draws the page (set by a file that loads after this one).
local EXTRAS = {
    { "profiles", "PROFILES", "BuildProfiles" },
    { "changelog", "CHANGELOG", "BuildChangelog" },
    { "about", "ABOUT", "BuildAbout" },
}

-- The tabs over a page's preview where it has more than one (its own, and a part's on another
-- stage): one each, named for the module or the part, the one showing in gold over a gold line.
-- `row.paint(at)` marks the one showing. Where they don't fit `width`, each gets an equal share
-- and its name is cut short.
local PREVIEW_TABS = 20
local function newPreviewTabs(parent, width, previews, onPick)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, PREVIEW_TABS)
    local tabs, total = {}, 0
    for i, preview in ipairs(previews) do
        local tab = Kit.NewTab(row, preview.label, "GameFontHighlightSmall", 14, PREVIEW_TABS, 1)
        tab.text:SetWordWrap(false)
        total = total + tab.wide + 2
        tab:SetScript("OnClick", function()
            if PlaySound and SOUNDKIT then
                PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
            end
            onPick(i)
        end)
        tabs[i] = tab
    end
    local share = total > width and math.floor((width - 4) / #tabs) - 2 or nil
    local left = 4
    for _, tab in ipairs(tabs) do
        local wide = share and min(tab.wide, share) or tab.wide
        tab:SetSize(wide, PREVIEW_TABS)
        tab.text:SetWidth(wide - 8)
        tab:SetPoint("LEFT", left, 0)
        left = left + wide + 2
    end
    function row.paint(at)
        for i, tab in ipairs(tabs) do
            tab.SetOpen(i == at)
        end
    end
    return row
end

-- A tool page is drawn once, by its owner's `BuildPage`, whichever page first opens it, and moved
-- to the page that shows it: a module draws one page and keeps its widgets. It fills the room it's
-- shown in, anchored to its edges, so it follows our window as that's resized, and is laid out
-- again at the other one's size when it moves (each page keeps to its frame's edges, or follows
-- its frame's OnSizeChanged).
local toolPages = setmetatable({}, { __mode = "k" }) -- the BuildPage's owner -> its frame
local TOOL_WIDTH, TOOL_HEIGHT = 615, 560 -- the panel's canvas, where it can't be measured

local TAB_TOP, TAB_HEIGHT = 6, 24 -- the tab row, from the page's top
local TAB_MIN_PAD = 6 -- the least room around a tab's label, where the row is short of room
local SEARCH_MIN = 90 -- the panel's search box, at its narrowest, so every tab fits beside it
local BODY_TOP = 40 -- where the list and the page start, under the tabs
local STRIP = 22 -- the panel's row of tool pages' tabs, over the page on the Tools tab
local HEAD = 66 --the module's head: its title's line, and its buttons' under it
local HEAD_LINE = 40 -- the title's line alone, where the buttons are on it (our window)
local HEAD_TOP = 5 -- the room over the title's line, so the large title isn't tight under the tabs
local HEAD_BUTTONS = 84 + 8 + 110 + 8 -- Defaults and Open Page, where they're on the title's line
local BAND_INDENT = 8 -- a part's rows, in from its band's checkbox
local BAR_HEIGHT = 26 -- a part's expand bar, in its band
local TOGGLE = 16 -- the plus and minus before a module's checkbox in the list, and the room it takes
-- A tall preview's column at the pane's right in our window, the room between it and the options,
-- and the least width the options keep (a label, a control, and the undo arrow) for it to go there.
local SIDE_WIDTH, SIDE_GAP, SIDE_OPTIONS = 360, 12, 400
local BAND_COLUMN_TOP = 6 -- a part's own column, under its band's bar
local DESCRIPTION_LINES = 4 -- a description is cut off after these, with the rest in its tooltip
local MAX_RESULTS = 30 -- a search shows this many, and says how many more there are

-- A module's color in a list or a head: red while it can't work (`Problem`, its notice says why;
-- on or off, since a module can turn itself off for it), `onColor` while it's on (white without
-- one: the head's title; the list's names are gold, as Blizzard's category buttons), gray while not.
local function moduleColor(module, onColor)
    if RED_FONT_COLOR and module.Problem and module:Problem() then
        return RED_FONT_COLOR:GetRGB()
    elseif module.db.enabled and not module.locked then
        return (onColor or HIGHLIGHT_FONT_COLOR):GetRGB()
    end
    return DISABLED_FONT_COLOR:GetRGB()
end

-- Puts a module back to what a reset gives (Model.ResetModule), and what shows it.
local function resetModule(name)
    Model.ResetModule(name)
    ns.RefreshSetting(name)
end

-- The states the search can be narrowed to, in the order of their chips.
local STATES = {
    { "all", L.SETTINGS_STATE_ALL }, { "on", L.SETTINGS_STATE_ON }, { "off", L.SETTINGS_STATE_OFF },
    { "changed", L.SETTINGS_STATE_CHANGED }, { "new", L.SETTINGS_STATE_NEW },
}

local RESULT_INDENT = 18 -- a search result's row, in from its module's bar

---Draws a Settings page in `frame` and returns it: `Open(name, partKey, key)` shows a module,
---scrolled to a part or an option of it; `OpenTool(name, partKey)` shows its tool page, or a
---part's, on the Tools tab; `Relayout()` lays it out again after something changed.
---@param frame table the empty frame, at its size
---@param formName string one of the forms above
---@return table page
function S.NewPage(frame, formName)
    local form = FORMS[formName] or FORMS.panel
    local page = {}
    local width = frame:GetWidth()
    width = width > 0 and width or TOOL_WIDTH
    local paneLeft = 7 + form.list + 26
    local pad = form.window and 6 or 0 -- room under the top edge of the boxes our window draws
    local paneRight = 28 -- the page's right edge, in from the frame's: its scroll bar's room
    local paneWidth = width - paneLeft - paneRight -- changes with the frame's width (page.Resize)
    -- How wide the view being built is: the pane's, or what a preview at its side leaves (buildView).
    local viewWidth = paneWidth

    local group -- the tab that's open: a group's key
    local selected -- the module on the right
    local lastIn = {} -- group -> the module last picked in it
    local viewing -- the module the player is looking at, to call seen once they move on
    local searching -- the search text while there is one
    local onTools = false -- the Tools tab is open
    local toolKey -- the tool page picked on it, for the session (Model.ToolKey)
    local tabs, lists, rows, views = {}, {}, {}, {}
    -- What's folded, for the session only: a module whose parts the list doesn't show (its minus
    -- clicked), and per module the parts whose bands are folded on its page (name -> key -> true).
    local listFolded, bandsFolded = {}, {}
    -- A module's preview, for the session: `big` while its column is made wider by its corner
    -- button, and `at`, which of its previews shows. Kept here since the view is built again.
    local previewState = {}
    local choose, setGroup, arrange, drawHead, openTools

    -- Places -----------------------------------------------------------------------------------
    -- A list of places on the page (Model.SearchLayout's items), laid out by where they are: a
    -- small heading per group; under it a bar per module (Blizzard's expand bar, as a part's band:
    -- the module's checkbox and its name, which opens it, how many of its parts and options were
    -- found, and its undo arrow after it; a click on the bar folds its rows for the session); and
    -- under that each part and option found, a row that works where it is, an option's part after
    -- its name in gray. A click on a row, off its controls, opens it on its module's page. Each is
    -- made the first time it's listed and kept, so a list that changes only shows and orders what
    -- it has. `resized()` is called after its height changes by itself (a bar folded).
    local resultsFolded = {} -- [module name] = true while its bar is folded; kept past a Resize
    local function newPlaces(parent, wide, resized)
        local view = Kit.NewView(parent, wide)
        view.controlLeft = wide - controlColumn(form, wide) - S.RESET_SIZE
        view.top, view.bottom = 2, 6
        local places = { view = view }
        local at, made, bound, listed, bands = {}, {}, {}, {}, {}
        local note, onNote = nil, nil
        local NONE = {}
        local function follow(name)
            if not bound[name] then
                bound[name] = true
                S.bind(name, view.Refresh)
            end
        end
        local function tag(key, from, shown)
            for i = from + 1, #view.entries do
                local entry = view.entries[i]
                entry.key, entry.order, entry.shown = key, i, shown
            end
            made[key] = true
        end
        local function makeGroup(item, key)
            local from = #view.entries
            local heading = CreateFrame("Frame", nil, view)
            heading:SetSize(wide, 18)
            local text = heading:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            text:SetPoint("BOTTOMLEFT", 4, 2)
            text:SetText(item.name)
            addEntry(view, heading, nil, 8)
            tag(key, from, function() return at[key] ~= nil end)
        end
        local function makeModule(item, key)
            local name = item.name
            local module = ns.modules[name]
            local from = #view.entries
            local band = CreateFrame("Frame", nil, view)
            band:SetSize(wide, BAR_HEIGHT + 2)
            local bar = Kit.NewExpandBar(band, BAR_HEIGHT)
            bar:SetPoint("LEFT")
            bar:SetPoint("RIGHT", -(S.RESET_SIZE + 4), 0)
            bar:SetScript("OnClick", function()
                resultsFolded[name] = not resultsFolded[name] or nil
                bar.SetOpen(not resultsFolded[name])
                if PlaySound and SOUNDKIT then
                    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
                end
                places.Layout()
            end)
            local box = S.newModuleCheck(bar, name, 20)
            box:SetPoint("LEFT", 7, 0)
            -- Its name: gold on the bar as a part's band has it, white over the plain line, and a
            -- button of its own, which opens the module.
            local lit = bar.art and NORMAL_FONT_COLOR or HIGHLIGHT_FONT_COLOR
            local open = CreateFrame("Button", nil, bar)
            local title = open:CreateFontString(nil, "OVERLAY", bar.art and "GameFontNormal" or "GameFontHighlightLarge")
            title:SetPoint("LEFT")
            title:SetJustifyH("LEFT")
            title:SetWordWrap(false)
            title:SetText(item.title)
            open:SetPoint("LEFT", box, "RIGHT", 5, 0)
            open:SetSize(min(ns.Text.Width(title) + 4, wide - 180), BAR_HEIGHT - 6)
            title:SetWidth(open:GetWidth())
            local function paint()
                local on = module.db.enabled and not module.locked
                title:SetTextColor((on and lit or DISABLED_FONT_COLOR):GetRGB())
            end
            open:SetScript("OnEnter", function() title:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB()) end)
            open:SetScript("OnLeave", paint)
            open:SetScript("OnClick", function()
                page.Open(name)
            end)
            local count = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            count:SetPoint("RIGHT", -(bar.capWidth + 4), 0)
            local function base()
                return ns.BaseValue(module, "enabled") and true or false
            end
            local reset = not module.locked and Kit.NewResetButton(band, S.RESET_SIZE, function()
                ns.SetEnabled(name, base())
                module.db.enabled = nil -- at its base: forgotten, not a choice
                ns.RefreshSetting(name)
            end)
            view.updates[#view.updates + 1] = function()
                paint()
                if reset then
                    reset:SetShown((module.db.enabled and true or false) ~= base())
                end
            end
            Kit.AddTooltip(bar, item.title, module.description, box)
            bands[name] = { bar = bar, count = count }
            addEntry(view, band, nil, 4)
            follow(name)
            tag(key, from, function() return at[key] ~= nil end)
        end
        local function makeRow(result, key)
            local name = result.name
            local module = ns.modules[name]
            local from = #view.entries
            if result.kind == "page" then
                -- A tool page: its title and an Open button. The button, or a click on the row,
                -- opens it on the Tools tab, which says what to turn on while it can't open.
                local function open()
                    page.OpenTool(name, result.partKey)
                end
                local row = S.addButtonRow(view, result.title, function() return true end, nil, L.SETTINGS_OPEN,
                    open, L.SETTINGS_OPEN_PAGE, nil, RESULT_INDENT)
                row:HookScript("OnMouseUp", open)
                follow(name)
                tag(key, from, function() return listed[key] == true and not resultsFolded[name] end)
                return
            end
            local option = Model.Option(module, result.key or result.partKey)
            local part = result.kind == "option" and result.partKey and Model.Option(module, result.partKey)
            local label = part and part.name and format("%s  |cff808080%s|r", option.name, part.name) or nil
            local row = S.addOptionRow(view, module, option, NONE, {}, nil, RESULT_INDENT, label)
            if row then
                row:HookScript("OnMouseUp", function()
                    page.Open(name, result.partKey, result.key)
                end)
            end
            follow(name)
            tag(key, from, function() return listed[key] == true and not resultsFolded[name] end)
        end

        ---Stops following the modules it listed: for a list that's being thrown away.
        function places.Release()
            for name in pairs(bound) do
                S.unbind(name, view.Refresh)
            end
            view:Hide()
        end
        -- A line under the rows: that there are none, or how many more there are.
        local last = CreateFrame("Button", nil, view)
        last:SetSize(wide, 24)
        local lastText = last:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        lastText:SetPoint("LEFT", 4, 0)
        lastText:SetWidth(wide - 8)
        lastText:SetJustifyH("LEFT")
        last:SetScript("OnClick", function()
            if onNote then
                onNote()
            end
        end)
        -- Lit under the mouse while a click does something, as a result's path is.
        last:SetScript("OnEnter", function()
            if onNote then
                lastText:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
            end
        end)
        last:SetScript("OnLeave", function()
            lastText:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
        end)
        addEntry(view, last, function() return note ~= nil end)

        ---Shows `items` (Model.SearchLayout's) up to `cap` rows of parts and options, the modules
        ---after the one that reaches it left out, and under them what `noteFor(shown)` gives:
        ---a line of text (nil for none) and what a click on it does. `shown` is how many results
        ---are listed, a module found by itself counting as one.
        function places.Set(items, cap, noteFor)
            wipe(at)
            wipe(listed)
            local rows, shown, emptyGroup = 0, 0, nil
            for i, item in ipairs(items) do
                if item.kind == "group" then
                    emptyGroup = "g:" .. item.key
                    at[emptyGroup] = i
                    if not made[emptyGroup] then
                        makeGroup(item, emptyGroup)
                    end
                elseif item.kind == "module" then
                    if rows >= cap then
                        break
                    end
                    emptyGroup = nil
                    local key = "m:" .. item.name
                    at[key] = i
                    if not made[key] then
                        makeModule(item, key)
                    end
                    local band = bands[item.name]
                    band.count:SetText(item.count > 0
                        and format(ns.Text.Plural(L.SETTINGS_MATCH_COUNT, item.count), item.count) or "")
                    band.bar.SetOpen(not resultsFolded[item.name])
                    if item.matched then
                        shown = shown + 1
                    end
                elseif rows < cap then
                    rows, shown = rows + 1, shown + 1
                    -- A page's apart from its part's, which has the same key.
                    local key = format("%s%s:%s", item.kind == "page" and "p:" or "", item.name,
                        item.key or item.partKey or "")
                    at[key], listed[key] = i, true
                    if not made[key] then
                        makeRow(item, key)
                    end
                end
            end
            if emptyGroup then
                at[emptyGroup] = nil -- its first module is past the cap: no heading over nothing
            end
            local text
            text, onNote = noteFor(shown)
            note = text
            -- In the list's order, each place's rows together, what isn't listed after them.
            local huge = math.huge
            for i, entry in ipairs(view.entries) do
                entry.order = entry.order or i
                entry.rank = entry.key and (at[entry.key] or huge) or huge
            end
            sort(view.entries, function(a, b)
                if a.rank ~= b.rank then
                    return a.rank < b.rank
                end
                return a.order < b.order
            end)
            lastText:SetText(text or "")
            lastText:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
            view.Refresh()
            layoutStack(view)
        end

        ---Lays its rows out again, as they are.
        function places.Layout()
            layoutStack(view)
            if resized then
                resized()
            end
        end
        return places
    end

    -- The tabs ---------------------------------------------------------------------------------
    -- One row, never wrapping: where a longer language doesn't fit, it scrolls sideways with the
    -- mouse wheel, and the open tab is brought into sight.
    local search
    -- "tools" while a search was started on the Tools tab, so clearing it goes back there; nil
    -- once something else is opened.
    local searchedFrom
    local gold = NORMAL_FONT_COLOR
    -- In our window, three more tabs at the row's right end: the pages that are Blizzard's
    -- sidebar entries in the panel, each shown in the page's place.
    local extra -- which of them shows: its key in EXTRAS
    local extrasWidth = 0
    if form.window then
        local right = -28
        for i = #EXTRAS, 1, -1 do
            local key = EXTRAS[i][1]
            local tab = Kit.NewTab(frame, L[EXTRAS[i][2]], form.tabFont, form.tabPad, TAB_HEIGHT, 2)
            tab:SetPoint("TOPRIGHT", right, -TAB_TOP)
            right = right - tab:GetWidth()
            function tab.paint()
                tab.SetOpen(extra == key)
            end
            tab:SetScript("OnClick", function()
                page.OpenExtra(key)
            end)
            tabs[key] = tab
        end
        extrasWidth = -28 - right
    end
    -- The group tabs' room: short of the search box where it's in the row, or of those tabs.
    local searchWidth = form.search -- made narrower where the tabs need it (fitTabs)
    local function roomForTabs()
        if form.window then
            return width - 7 - extrasWidth - 28 - 16
        end
        return width - 7 - searchWidth - 44
    end
    local tabRoom = roomForTabs()
    local tabScroll = CreateFrame("ScrollFrame", nil, frame)
    tabScroll:SetPoint("TOPLEFT", 7, -TAB_TOP)
    tabScroll:SetSize(tabRoom, TAB_HEIGHT)
    local tabRow = CreateFrame("Frame", nil, tabScroll)
    tabRow:SetHeight(TAB_HEIGHT)
    tabScroll:SetScrollChild(tabRow)
    local tabsWidth = 0
    local rowTabs = {} -- the row's tabs in order, laid out by fitTabs
    local function newRowTab(label)
        local tab = Kit.NewTab(tabRow, label, form.tabFont, form.tabPad, TAB_HEIGHT, 2)
        tab.label = tab.wide - form.tabPad -- its label's width
        rowTabs[#rowTabs + 1] = tab
        return tab
    end
    for _, entry in ipairs(Kit.GROUPS) do
        local key, label, blurb = entry[1], entry[2], entry[3]
        local tab = newRowTab(label)
        local text = tab.text
        -- A small dot at the label's top right while a module in the group is marked NEW (the
        -- list's marks go with it). Probe: without the atlas, no dot.
        local dot
        if ns.Frames.HasAtlas(Kit.ART.newDot) then
            dot = tab:CreateTexture(nil, "OVERLAY")
            dot:SetAtlas(Kit.ART.newDot)
            dot:SetSize(12, 12)
            dot:SetPoint("CENTER", text, "TOPRIGHT", 3, -1)
        end
        function tab.paint()
            local open = group == key and not searching and not extra and not onTools
            if dot then
                dot:SetShown(Model.GroupNew(key))
            end
            tab.SetOpen(open)
        end
        tab:SetScript("OnClick", function()
            searchedFrom = nil
            if search then
                search:SetText("") -- a tab is a way out of a search
            end
            searching, onTools, extra = nil, false, nil
            setGroup(key)
        end)
        tab:SetScript("OnEnter", function(self)
            local on, total = Model.GroupCount(key)
            Kit.ShowTooltip(self, label, format("%s\n%s", blurb, format(L.SETTINGS_GROUP_COUNT, on, total)))
        end)
        tab:SetScript("OnLeave", Kit.HideTooltip)
        tabs[key] = tab
    end
    -- The Tools tab, after the groups': every tool page, not a group of modules (Model.Tools). No
    -- NEW dot: a page has nothing of its own to mark. Made where any page could be listed, and
    -- shown while one is (a Developer group page only while its module is on; arrange).
    if #Model.Tools(true) > 0 then
        local tab = newRowTab(L.SETTINGS_TOOLS)
        function tab.paint()
            tab.SetOpen(onTools and not searching and not extra)
        end
        tab:SetScript("OnClick", function()
            openTools()
        end)
        Kit.AddTooltip(tab, L.SETTINGS_TOOLS, L.SETTINGS_TOOLS_BLURB)
        tab:SetShown(#Model.Tools() > 0)
        tabs.tools = tab
    end
    -- Lays the row out, its shown tabs: each its label and the form's room around it, less room
    -- where that doesn't fit (down to TAB_MIN_PAD each), and in the panel the search box narrower
    -- after that (down to SEARCH_MIN), so every tab shows in every language; scrolling the row is
    -- what's left for a row that still doesn't fit. Again when the Tools tab shows or hides.
    local function fitTabs()
        local text, count = 0, 0
        for _, tab in ipairs(rowTabs) do
            if tab:IsShown() then
                text, count = text + tab.label, count + 1
            end
        end
        local function padFor(room)
            return min(form.tabPad, max(TAB_MIN_PAD, math.floor((room - text) / count)))
        end
        if not form.window then
            searchWidth = form.search
            tabRoom = roomForTabs()
        end
        local pad = padFor(tabRoom)
        if not form.window and text + count * pad > tabRoom then
            searchWidth = max(SEARCH_MIN, form.search - (text + count * pad - tabRoom))
            tabRoom = roomForTabs()
            pad = padFor(tabRoom)
        end
        tabScroll:SetWidth(tabRoom)
        if search then
            search:SetWidth(searchWidth)
        end
        tabsWidth = 0
        for _, tab in ipairs(rowTabs) do
            if tab:IsShown() then
                tab:SetSize(tab.label + pad, TAB_HEIGHT)
                tab:ClearAllPoints()
                tab:SetPoint("LEFT", tabsWidth, 0)
                tab.left = tabsWidth
                tabsWidth = tabsWidth + tab:GetWidth()
            end
        end
        tabRow:SetWidth(max(tabsWidth, 1))
    end
    fitTabs()
    local function scrollTabs(to)
        tabScroll:SetHorizontalScroll(min(max(to, 0), max(tabsWidth - tabRoom, 0)))
    end
    -- Scrolls the row so a tab is in sight, where the row doesn't fit.
    local function bringTab(tab)
        if tab.left < tabScroll:GetHorizontalScroll() then
            scrollTabs(tab.left)
        elseif tab.left + tab:GetWidth() > tabScroll:GetHorizontalScroll() + tabRoom then
            scrollTabs(tab.left + tab:GetWidth() - tabRoom)
        end
    end
    tabScroll:EnableMouseWheel(true)
    tabScroll:SetScript("OnMouseWheel", function(self, delta)
        scrollTabs(self:GetHorizontalScroll() - delta * 40)
    end)
    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(gold.r, gold.g, gold.b, 0.25)
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", 7, -(TAB_TOP + TAB_HEIGHT + 1))
    divider:SetPoint("TOPRIGHT", -28, -(TAB_TOP + TAB_HEIGHT + 1))

    -- The list ---------------------------------------------------------------------------------
    local listScroll = Kit.NewScroll(frame, true)
    listScroll:SetPoint("TOPLEFT", 7, -(BODY_TOP + 4 + pad))
    listScroll:SetPoint("BOTTOMLEFT", 7, form.window and 8 or 26) -- the panel's has the profile under it
    listScroll:SetWidth(form.list)
    local listContent = CreateFrame("Frame", nil, listScroll)
    listContent:SetSize(form.list, 1)
    listScroll:SetScrollChild(listContent)
    local edge = frame:CreateTexture(nil, "ARTWORK")
    edge:SetColorTexture(gold.r, gold.g, gold.b, 0.25)
    edge:SetWidth(1)
    edge:SetPoint("TOPLEFT", paneLeft - 10, -(BODY_TOP + 6))
    edge:SetPoint("BOTTOMLEFT", paneLeft - 10, 14)
    -- In our own window the list and the page each sit in one of Blizzard's sunken boxes, as the
    -- lists in the game's own windows do, in place of the line between them: the panel has
    -- Blizzard's background behind it, the window nothing.
    if form.window then
        edge:SetAlpha(0)
        local function box(shade)
            local inset = ns.Frames.Inset(frame)
            inset:SetFrameLevel(max(frame:GetFrameLevel() - 1, 0)) -- under everything the page draws
            -- No marble: a little more black over the window's own see-through black, so a box
            -- is darker than the window around it, as the inner frame of Blizzard's panel is.
            if inset.Bg and inset.Bg.SetColorTexture then
                inset.Bg:SetColorTexture(0, 0, 0, shade)
            end
            return inset
        end
        local listBox, pageBox = box(0.4), box(0.25)
        listBox:SetPoint("TOPLEFT", 2, -(BODY_TOP - 2))
        listBox:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", paneLeft - 14, 2)
        pageBox:SetPoint("TOPLEFT", paneLeft - 10, -(BODY_TOP - 2))
        pageBox:SetPoint("BOTTOMRIGHT", -2, 2)
    end

    -- "Profile: Raid" while there is more than one profile, so the player knows which one the
    -- checkboxes change: under the list in the panel, and in our window at the top left, in the
    -- strip under its title.
    local profile = frame:CreateFontString(nil, "OVERLAY", form.window and "GameFontNormal" or "GameFontDisableSmall")
    if form.window then
        profile:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 60, 10)
    else
        profile:SetPoint("BOTTOMLEFT", 9, 9)
    end
    profile:SetWidth(form.window and 320 or form.list)
    profile:SetJustifyH("LEFT")
    profile:SetWordWrap(false)
    local function drawProfile()
        local Profiles = ns.Profiles
        profile:SetShown(Profiles.Count() > 1)
        profile:SetText(format(L.PROFILES_MODULES_NOTE, Profiles.Name(Profiles.Current())))
    end
    ns.Profiles.OnChanged(drawProfile)

    -- The page ---------------------------------------------------------------------------------
    local head = CreateFrame("Frame", nil, frame)
    head:SetPoint("TOPLEFT", paneLeft, -(BODY_TOP + 2 + pad))
    head:SetSize(paneWidth, HEAD)
    local pane = Kit.NewScroll(frame)
    pane:SetPoint("BOTTOMRIGHT", -paneRight, 8)
    -- The page starts under the head: under its one line where the form has the room to put the
    -- head's buttons on the title's line (our window), so the description comes right after the
    -- title, and under both lines otherwise, and for a search, whose chips are the second line.
    local headLines -- 1 or 2, as the pane is placed
    local function placePane(lines)
        if lines ~= headLines then
            headLines = lines
            pane:SetPoint("TOPLEFT", paneLeft, -(BODY_TOP + pad + (lines == 1 and HEAD_LINE or HEAD) + 6))
        end
    end
    placePane(2)
    local content = CreateFrame("Frame", nil, pane)
    content:SetSize(paneWidth, 1)
    pane:SetScrollChild(content)
    -- Keeps the shown module's preview at the top of the pane once the page scrolls past it, so it
    -- stays in view beside the options it shows.
    pane:HookScript("OnVerticalScroll", function()
        -- Not under a search's results: the module's page is hidden then, and placing its preview
        -- would show the preview's backing over them.
        local view = not searching and selected and views[selected]
        if view and view.shelf then
            view.shelf.Place()
        end
    end)

    -- Scrolls the page to a part's band, or an option's row, and lights it for a moment: an option
    -- of a part (`partKey`) whose band is folded opens it first.
    local function goTo(key, partKey)
        local view = selected and views[selected]
        if not (view and key) then
            return
        end
        local folds = bandsFolded[selected]
        if partKey and folds and folds[partKey] then
            folds[partKey] = nil
            view.Refresh()
            arrange()
        end
        if partKey and view.ShowPreview then
            view.ShowPreview(partKey)
        end
        S.goToOption(view, key)
    end

    -- The head: one for the page, drawn again for whichever module shows.
    local headBox = newCheckbox(head, 26, function(checked)
        if selected then
            S.setEnabled(selected, checked)
        end
    end)
    headBox:SetPoint("TOPLEFT", 0, -HEAD_TOP)
    local headLock = S.newLock(head, headBox, 26)
    headBox:HookScript("OnEnter", function(self)
        local module = selected and ns.modules[selected]
        if module and module.locked then
            Kit.ShowTooltip(self, module.title or selected, module.lockedText or L.SETTINGS_LOCKED)
        end
    end)
    headBox:HookScript("OnLeave", Kit.HideTooltip)
    -- In Blizzard's Settings page title's font, with its divider along the pane's top, under the
    -- head whichever line the pane starts under. Probe: without the atlas, a faint gold line.
    local headTitle = head:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
    headTitle:SetPoint("LEFT", headBox, "RIGHT", 4, 0)
    local headDivider = head:CreateTexture(nil, "ARTWORK")
    if ns.Frames.HasAtlas(Kit.ART.divider) then
        headDivider:SetAtlas(Kit.ART.divider, true)
    else
        headDivider:SetColorTexture(gold.r, gold.g, gold.b, 0.25)
        headDivider:SetHeight(1)
    end
    headDivider:SetPoint("BOTTOMLEFT", pane, "TOPLEFT", 0, 1)
    headDivider:SetPoint("BOTTOMRIGHT", pane, "TOPRIGHT", 0, 1)
    headTitle:SetJustifyH("LEFT")
    headTitle:SetWordWrap(false)
    local headCount = head:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    headCount:SetPoint("RIGHT", head, "TOPRIGHT", -4, -(HEAD_TOP + 13))
    -- Examples: every page's samples on or off at once (its previews, and what a module says in
    -- chat), for the account (ns.db.hideExamples), for a player who knows what the options do.
    -- A page is built again when it's next shown with the other choice (choose). On the title's
    -- line in our window, before the buttons there; in the panel, which hasn't the room, at the
    -- right of the line under it.
    local examples = newCheckbox(head, 22, function(checked)
        ns.db.hideExamples = not checked or nil
        if selected then
            choose(selected)
        end
    end)
    local examplesLabel = head:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    examplesLabel:SetText(L.SETTINGS_EXAMPLES)
    examplesLabel:SetPoint("LEFT", examples, "RIGHT", 2, 0)
    local examplesWidth = 22 + 2 + ns.Text.Width(examplesLabel)
    examples:SetHitRectInsets(0, -(examplesWidth - 22), 0, 0)
    Kit.AddTooltip(examples, L.SETTINGS_EXAMPLES, L.SETTINGS_EXAMPLES_DESC)
    if not form.window then
        examples:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", -(examplesWidth - 22 + 4), 2)
    end
    -- The title's room: short of the count, and of what's on its line (Defaults, and in our
    -- window Open Page and Examples too). `wide`, without the count: the panel drops it for a
    -- title that doesn't fit beside it, since the list's row has it too.
    local function titleRoom(wide)
        return paneWidth - 34 - (wide and 8 or 110 + 24)
            - (form.window and HEAD_BUTTONS + examplesWidth + 10 or 84 + 8)
    end
    -- An info icon after the title for a module with limits (Model.Limits), each a line of its
    -- tooltip: what it waits for or can't do, which is the same whatever is set, kept out of the
    -- rows over the options.
    local headInfo = CreateFrame("Button", nil, head)
    headInfo:SetSize(22, 22)
    headInfo:SetNormalTexture("Interface\\common\\help-i")
    headInfo:SetHighlightTexture("Interface\\common\\help-i", "ADD")
    headInfo:SetScript("OnEnter", function(self)
        local module = selected and ns.modules[selected]
        if not module then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(module.title or selected, 1, 1, 1)
        for _, notice in ipairs(Model.Limits(module)) do
            GameTooltip:AddLine(notice.text, gold.r, gold.g, gold.b, true)
            if notice.description then
                GameTooltip:AddLine(notice.description, 0.6, 0.6, 0.6, true)
            end
        end
        GameTooltip:Show()
    end)
    headInfo:SetScript("OnLeave", Kit.HideTooltip)
    local headNew = S.newLabel(head, headTitle, titleRoom()) -- made again by page.Resize
    local headNewWide = S.newLabel(head, headTitle, titleRoom(true)) -- the same, without the count
    -- The whole search's results are named here in the head's place.
    local resultsTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    resultsTitle:SetPoint("TOPLEFT", head, "TOPLEFT", 4, -6)
    resultsTitle:SetWidth(paneWidth - 8)
    resultsTitle:SetJustifyH("LEFT")
    resultsTitle:SetWordWrap(false)
    resultsTitle:Hide()

    local defaults = newButton(head, SETTINGS_DEFAULTS or L.HOME_DEFAULTS, 84, function()
        local name = selected
        local module = name and ns.modules[name]
        if module then
            ns.Confirm("MODULE_DEFAULTS", format(L.SETTINGS_MODULE_DEFAULTS_ASK, module.title or name),
                function() resetModule(name) end)
        end
    end)
    local openPage = newButton(head, L.SETTINGS_OPEN_PAGE, 110, function()
        if selected then
            page.OpenTool(selected)
        end
    end)
    -- Defaults on the title's line, at its right, with the count before it. Open Page beside it
    -- in our window, and on a line of its own under the title in the panel, which hasn't the room.
    defaults:SetPoint("TOPRIGHT", 0, -(HEAD_TOP + 2))
    if form.window then
        openPage:SetPoint("RIGHT", defaults, "LEFT", -8, 0)
    else
        openPage:SetPoint("BOTTOMLEFT", 0, 2)
    end
    -- The module's own tool page, which the head's Open Page button opens.
    local function ownPage(module)
        local own = module and Model.Pages(module)[1]
        return own and not own.part and own or nil
    end

    function drawHead()
        local module = selected and ns.modules[selected]
        head:SetShown(module ~= nil and not searching and not onTools and not extra)
        if not module then
            return
        end
        local locked = module.locked and true or false
        headBox:SetChecked(module.db.enabled and true or false)
        headBox:SetAlpha(locked and 0 or 1)
        headBox:SetEnabled(not locked)
        headLock:SetShown(locked)
        headTitle:SetText(module.title or selected)
        headTitle:SetTextColor(moduleColor(module))
        local own = ownPage(module)
        local on, total = Model.PartCount(module)
        -- The panel drops the count for a title too long to fit beside it.
        local isNew = Model.ModuleNew(selected)
        local tight = not form.window and total ~= nil
            and ns.Text.Width(headTitle) + (isNew and 44 or 0) + 2 > titleRoom()
        headNew(false)
        headNewWide(false)
        local after = (tight and headNewWide or headNew)(isNew)
        headCount:SetShown(not tight)
        headCount:ClearAllPoints()
        if form.window then
            examples:ClearAllPoints()
            examples:SetPoint("RIGHT", own and openPage or defaults, "LEFT", -(examplesWidth - 22 + 10), 0)
            headCount:SetPoint("RIGHT", examples, "LEFT", -10, 0)
        else
            headCount:SetPoint("RIGHT", defaults, "LEFT", -10, 0)
        end
        examples:SetChecked(not ns.db.hideExamples)
        headInfo:SetShown(#Model.Limits(module) > 0)
        headInfo:ClearAllPoints()
        headInfo:SetPoint("LEFT", headTitle, "LEFT",
            min(ns.Text.Width(headTitle), headTitle:GetWidth()) + after + 4, 0)
        headCount:SetText(total and format(L.SETTINGS_PARTS_ON, on, total) or "")
        defaults:SetEnabled(not locked)
        openPage:SetShown(own ~= nil)
        openPage:SetEnabled(Model.PageOpen(module))
    end

    -- A module's rows ----------------------------------------------------------------------------

    -- The description, in at most DESCRIPTION_LINES lines, with the whole of it in a tooltip when
    -- it's cut short.
    local function addDescription(view, module)
        local row = CreateFrame("Frame", nil, view)
        local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("TOPLEFT", 4, 0)
        text:SetWidth(viewWidth - 12)
        text:SetJustifyH("LEFT")
        text:SetJustifyV("TOP")
        -- The height of DESCRIPTION_LINES lines of this font, measured.
        text:SetText(("X\n"):rep(DESCRIPTION_LINES - 1) .. "X")
        local most = text:GetStringHeight()
        text:SetText(module.description or "")
        local height = min(text:GetStringHeight(), most)
        text:SetHeight(height)
        if text.SetMaxLines then
            text:SetMaxLines(DESCRIPTION_LINES) -- longer text ends in "..."
        end
        row:SetSize(viewWidth, height + 4)
        -- Probe: IsTruncated is Mainline's.
        if text.IsTruncated then
            row:EnableMouse(true)
            row:SetScript("OnEnter", function(self)
                if text:IsTruncated() then
                    Kit.ShowTooltip(self, module.title or module.name, module.description)
                end
            end)
            row:SetScript("OnLeave", Kit.HideTooltip)
        end
        addEntry(view, row)
    end

    -- A gray row while `shown()` is true (always without one), such as a Blizzard setting the
    -- module needs being off, with a button that fixes it. ns.CVars.OffNotice makes one for a
    -- CVar. One without a `button` only says so, across the whole row. A notice about another
    -- module's option being off ({ module, key } in `goTo`) gets a button that opens that module
    -- at the option.
    -- The module's own are at the top of its page, less its limits, which the head's info icon
    -- holds (Model.Limits); a part's (`partKey`) are under that part's band.
    local function addNotice(view, module, notice, shown)
        local name = module.name
        local target = notice.goTo and not notice.button
            and Model.Option(ns.modules[notice.goTo.module], notice.goTo.key)
        if target then
            S.addGrayRow(view, notice.text, shown, format(L.SETTINGS_CONFLICT_GO, target.name),
                function()
                    page.Open(Model.Resolve(notice.goTo.module, notice.goTo.key))
                end, notice.description)
        else
            S.addGrayRow(view, notice.text, shown, notice.button, function()
                notice.fn()
                ns.RefreshSetting(name)
                -- A CVar can change a moment later (ns.CVars waits out combat).
                if C_Timer then
                    C_Timer.After(0.2, function() ns.RefreshSetting(name) end)
                end
            end, notice.description)
        end
    end

    -- One about a single option (`notice.option`) is under that option's row (a `notice` row of
    -- Model.Rows), unless the option isn't on the page (a Debug one, or gone).
    local function addNotices(view, module, partKey)
        local limits = {}
        for _, notice in ipairs(Model.Limits(module)) do
            limits[notice] = true
        end
        for _, notice in ipairs(Model.Notices(module)) do
            local option = notice.option ~= nil and Model.Option(module, notice.option)
            local under = option and not option.debug
            if notice.part == partKey and not limits[notice] and not under then
                addNotice(view, module, notice, notice.shown)
            end
        end
    end

    -- What a module that acts by itself says in chat, as an example with made-up values
    -- (Model.Example): a small gray label, then each line as chat shows it, the addon's name in
    -- front, in the chat font and wrapped to the view. Hidden while it would say nothing as set;
    -- dimmed while `live()` is false (the module off, or a part's band's part).
    local function addExample(view, module, partKey, live)
        local owner = module
        if partKey ~= nil then
            owner = module.partsByKey and module.partsByKey[partKey]
        end
        if module.locked or ns.db.hideExamples or not (owner and owner.example) then
            return
        end
        local indent = partKey and BAND_INDENT or 0
        local row = CreateFrame("Frame", nil, view)
        row:SetWidth(viewWidth)
        local label = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        label:SetPoint("TOPLEFT", 4 + indent, -2)
        label:SetText(L.PREVIEW_EXAMPLE)
        local font = ChatFontNormal and "ChatFontNormal" or "GameFontHighlightSmall"
        local text = row:CreateFontString(nil, "OVERLAY", font)
        text:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -3)
        text:SetWidth(viewWidth - 12 - indent)
        text:SetJustifyH("LEFT")
        local said = {}
        addEntry(view, row, function() return #said > 0 end, 6)
        view.updates[#view.updates + 1] = function()
            local style
            said, style = Model.Example(module, partKey)
            local lines = {}
            for i, line in ipairs(said) do
                lines[i] = ns.ChatText(line, style)
            end
            text:SetText(concat(lines, "\n"))
            row:SetHeight(label:GetStringHeight() + 3 + text:GetStringHeight() + 4)
            row:SetAlpha(live() and 1 or 0.5)
        end
    end

    -- Whether a part's band is folded on its module's page, and folding or opening it.
    local function bandFolded(name, partKey)
        return partKey ~= nil and bandsFolded[name] ~= nil and bandsFolded[name][partKey] == true
    end
    local function foldBand(name, partKey, fold)
        bandsFolded[name] = bandsFolded[name] or {}
        bandsFolded[name][partKey] = fold or nil
    end

    -- A part's band: Blizzard's expand bar (Kit.NewExpandBar) with its checkbox and name in gold
    -- (a dropdown part's name, and its dropdown in the control column), NEW, and how many options
    -- are under it toward its right, the undo arrow after it. A click on the bar, not on its
    -- controls, folds the part's rows away and opens them again, its arrow following.
    local function addBand(view, module, row)
        local part, option = row.part, row.part.option
        local band = CreateFrame("Frame", nil, view)
        band:SetSize(viewWidth, 32)
        band:EnableMouse(true)
        local bar = Kit.NewExpandBar(band, BAR_HEIGHT)
        bar:SetPoint("LEFT", 0, -2)
        bar:SetPoint("RIGHT", -(S.RESET_SIZE + 4), -2)
        bar:SetScript("OnClick", function()
            local fold = not bandFolded(module.name, part.key)
            foldBand(module.name, part.key, fold)
            bar.SetOpen(not fold)
            if PlaySound and SOUNDKIT then
                PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
            end
            arrange()
        end)
        local function on()
            return ns.OptionOn(module, option)
        end
        -- Gold on the bar, as Blizzard's; white over the plain line where the client hasn't it.
        local title = bar:CreateFontString(nil, "OVERLAY", bar.art and "GameFontNormal" or "GameFontHighlightLarge")
        title:SetJustifyH("LEFT")
        title:SetWordWrap(false)
        title:SetText(part.name)
        local count = bar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        count:SetPoint("RIGHT", -(bar.capWidth + 4), 0)
        local box, dropdown
        local room = viewWidth - 34 - 110
        if part.dropdown then
            title:SetPoint("LEFT", 8, 0)
            room = view.controlLeft - 12
            dropdown = S.newDropdown(bar, module, option, min(180, form.control - 16))
            if dropdown then
                dropdown:SetPoint("LEFT", band, "LEFT", view.controlLeft + 6, -2)
            end
        else
            -- Smaller than the bar, with room around it: the bar's own height pressed on it.
            box = newCheckbox(bar, 20, function(checked)
                S.setOption(module, option, checked)
                -- Turned on: the sample shows where the part changes something, as picking it does.
                if checked and view.ShowPreview then
                    view.ShowPreview(part.key)
                end
            end)
            box:SetPoint("LEFT", 7, 0)
            title:SetPoint("LEFT", box, "RIGHT", 5, 0)
            if row.count > 0 then
                count:SetText(format(ns.Text.Plural(L.SETTINGS_OPTION_COUNT, row.count), row.count))
            end
        end
        local mark = S.newMark(bar, title, room, function() return Model.PartNew(module, part.key) end)
        S.addResetButton(view, band, module, option, nil, on)
        Kit.AddTooltip(bar, part.name, S.optionDescription(option), box or dropdown)
        view.updates[#view.updates + 1] = function()
            local live = on()
            if box then
                box:SetChecked(module.db[part.key] and true or false)
                box:SetEnabled(live)
            end
            if dropdown then
                dropdown:GenerateMenu()
                dropdown:SetEnabled(live)
            end
            if module.db.enabled and not module.locked and ns.PartOn(module, part.key) then
                title:SetTextColor((bar.art and gold or HIGHLIGHT_FONT_COLOR):GetRGB())
            else
                title:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
            end
            bar.SetOpen(not bandFolded(module.name, part.key))
            mark()
        end
        addEntry(view, band, nil, 14)
        -- Lit on the bar, over its art (the band's own texture would be under the bar).
        local found = S.addFound(view, bar)
        found.highlight:SetDrawLayer("BORDER")
        view.optionRows[part.key] = found
    end

    -- The module on the right: its description, notices, and preview, then its rows as the model
    -- gives them.
    local function buildView(name)
        local module = ns.modules[name]
        -- A sample of what the module changes, drawn by its own code (Lib/Previews.lua), where it
        -- belongs (Previews.Places): one of the whole page (the module's own, or a stage several
        -- of its parts paint) in the page's one place, and one that is a part's alone in that
        -- part's band, over its options, so a page never shows one part's sample over another's.
        -- A tall one of the page's (the quest tracker, a tooltip) goes in a column at the pane's
        -- right where our window leaves the options the room, and stays there while they scroll
        -- beside it: over them it pushed them off the page. The view is made that much narrower.
        local listedParts = {}
        for _, part in ipairs(Model.Parts(module)) do
            listedParts[part.key] = true
        end
        local pagePreviews, bandPreviews = ns.Previews.Places(module, listedParts)
        -- None while the head's Examples is off, which builds the page again (choose).
        local examplesShown = not ns.db.hideExamples
        if module.locked or not examplesShown then
            pagePreviews, bandPreviews = {}, {}
        end
        local preview = #pagePreviews > 0
        -- Beside only when every one of them goes there: they share the one place, so a short
        -- one would otherwise be drawn small in the column whenever its tab is picked.
        local side = preview and form.window and paneWidth - SIDE_WIDTH - SIDE_GAP >= SIDE_OPTIONS
        for _, each in ipairs(pagePreviews) do
            if side and not ns.Previews.Beside(module, each.part, SIDE_WIDTH) then
                side = false
            end
        end
        -- The column's width: made bigger by the box's corner button, all the options can spare
        -- (they keep SIDE_OPTIONS, so everything can still be set beside the bigger sample).
        local state = previewState[name] or {}
        previewState[name] = state
        local column = SIDE_WIDTH
        if side and state.big then
            column = max(SIDE_WIDTH, paneWidth - SIDE_OPTIONS - SIDE_GAP)
        end
        viewWidth = side and paneWidth - column - SIDE_GAP or paneWidth
        local view = Kit.NewView(content, viewWidth)
        view:SetPoint("TOPLEFT")
        view.examples = examplesShown
        view.controlLeft = viewWidth - controlColumn(form, viewWidth) - S.RESET_SIZE
        view.scroll, view.scrollContent = pane, content
        view.top = 8 -- room between the head's divider and the description
        addDescription(view, module)
        addNotices(view, module)
        -- An example of what it says in chat goes right under its Chat Messages row, the
        -- dropdown that picks how the line shows, or turns it off. Only one with no such row keeps the old place: the
        -- module's here, a part's under its band.
        local rows = Model.Rows(module)
        local chatRows = {} -- by part key, false for the module's own
        local function chatKey(partKey)
            local part = partKey and module.partsByKey and module.partsByKey[partKey]
            return part and part.chatKey or not part and (module.chatKey or "chat") or nil
        end
        for _, row in ipairs(rows) do
            if row.kind == "option" and row.option.key == chatKey(row.partKey) then
                chatRows[row.partKey or false] = true
            end
        end
        if not chatRows[false] then
            addExample(view, module, nil, function()
                return module.db.enabled and not module.locked and true or false
            end)
        end
        -- The whole page's previews (Previews.Places: the module's own, then each stage more than
        -- one of its parts paints, once, since a stage is one frame). They share the one place,
        -- the page's own, with a tab each over it where there's more than one, and the one
        -- picked shows (for the session). A part's alone is in its band instead (addBandShelf).
        local previews, shelves = {}, {}
        -- Each is named for what its sample is (Previews.TabOf: the Quest Tracker), since more
        -- than one part draws on it. One with no name of its own is the whole module's, and named
        -- for it.
        for _, each in ipairs(pagePreviews) do
            local key = each.part
            previews[#previews + 1] = { part = key, stage = ns.Previews.StageOf(module, key),
                label = ns.Previews.TabOf(module, key) or module.title or name }
        end
        view.previewAt = previews[state.at or 1] and state.at or 1
        local function relayout()
            if views[selected] == view then
                layoutStack(view)
                content:SetHeight(view:GetHeight())
            end
        end
        local previewTabs
        local function showPreview(at)
            if at == view.previewAt or not shelves[at] then
                return
            end
            view.previewAt = at
            state.at = at
            if view.shelf then
                view.shelf = shelves[at]
            end
            relayout()
            view.Refresh()
        end
        if #previews > 1 then
            previewTabs = newPreviewTabs(view, side and column or paneWidth, previews, showPreview)
        end
        ---Shows the preview a part draws on, where the page has more than one: its own, or the
        ---one on the stage it paints, in the situations where the part changes something
        ---(shelf.ShowPart). Not for a part whose sample is in its band.
        function view.ShowPreview(partKey)
            if bandPreviews[partKey] then
                return
            end
            local stage = ns.Previews.Has(module, partKey) and ns.Previews.StageOf(module, partKey)
            for at, each in ipairs(previews) do
                if each.part == partKey or (stage and each.stage == stage) then
                    showPreview(at)
                    if shelves[at] and shelves[at].ShowPart then
                        shelves[at].ShowPart(partKey)
                    end
                    return
                end
            end
        end
        if side then
            -- In the scroll frame but not in what it scrolls, and cut off at its edges.
            local holder = CreateFrame("Frame", nil, pane)
            holder:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, -2)
            holder:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
            holder:SetWidth(column)
            holder:SetClipsChildren(true)
            holder:SetFrameLevel(pane:GetFrameLevel() + 10)
            holder:Hide()
            local top = 0
            if previewTabs then
                previewTabs:SetParent(holder)
                previewTabs:SetPoint("TOPLEFT")
                top = PREVIEW_TABS + 2
            end
            for at, each in ipairs(previews) do
                local shelf = ns.Previews.NewShelf(holder, module, column, each.part, true)
                shelf:SetPoint("TOPRIGHT", 0, -top)
                shelf:SetShown(at == view.previewAt)
                shelves[at] = shelf
                -- The box's corner button makes the column bigger, with the sample drawn as big
                -- as fits it (up to twice its size), and small again: for the session, and for a
                -- look at a sample too small in the column (the world map). The options keep
                -- their least width beside it, so the page is built again at the new widths.
                if state.big and column > SIDE_WIDTH then
                    if shelf.SetExpanded then
                        shelf.SetExpanded(true)
                    end
                    shelf.Fit(column, 2, (pane:GetHeight() or 0) > 0 and pane:GetHeight() - top or nil)
                end
                function shelf.OnExpand(on)
                    state.big = on or nil
                    S.unbind(name, view.Refresh)
                    view:Hide()
                    views[name] = nil
                    if selected == name then
                        choose(name)
                    end
                end
            end
            view:HookScript("OnShow", function() holder:Show() end)
            view:HookScript("OnHide", function() holder:Hide() end)
            view.updates[#view.updates + 1] = function()
                holder:SetShown(view:IsVisible())
                for at, shelf in ipairs(shelves) do
                    shelf:SetShown(at == view.previewAt)
                end
                if previewTabs then
                    previewTabs.paint(view.previewAt)
                end
                shelves[view.previewAt].Refresh()
            end
        elseif preview then
            if previewTabs then
                addEntry(view, previewTabs, nil, 8)
            end
            for at, each in ipairs(previews) do
                local shelf = ns.Previews.NewShelf(view, module, paneWidth, each.part)
                addEntry(view, shelf, function() return at == view.previewAt end, previewTabs and 2 or 10)
                -- A live preview grows and shrinks to what it shows: the rows under it move with it.
                shelf.OnResize = relayout
                shelves[at] = shelf
            end
            view.shelf = shelves[view.previewAt]
            view.updates[#view.updates + 1] = function()
                if previewTabs then
                    previewTabs.paint(view.previewAt)
                end
                shelves[view.previewAt].Refresh()
            end
        end
        local function on()
            return module.db.enabled and not module.locked and true or false
        end
        local byKey, done = {}, {}
        for _, option in ipairs(module.options or {}) do
            if not option.debug then
                byKey[option.key] = option
            end
        end
        -- The band being made whose part has a sample of its own (`sample`): its key, its bar's
        -- entry and its first row's, its shelf, and whether that's in a column at its right.
        -- Once its last row is made it's finished (endBand).
        local sample
        local fullWidth = viewWidth
        local function narrow(to)
            viewWidth = to
            view:SetWidth(to)
            view.controlLeft = to - controlColumn(form, to) - S.RESET_SIZE
        end
        -- A big sample of a part's alone (Previews.Beside) is in a column at its band's right where
        -- our window leaves the rows the room, and not where the page's own sample already has the
        -- pane's right. Then every row on the page is made that narrower, not only that band's, so
        -- each control lines up with the ones above and below it: one column down the page's
        -- right, each band's sample in it beside its band. Bars, headers, and the text above the
        -- rows keep the full width.
        local bandColumns = false
        if form.window and not side and fullWidth - SIDE_WIDTH - SIDE_GAP >= SIDE_OPTIONS then
            for partKey in pairs(bandPreviews) do
                if ns.Previews.Beside(module, partKey, SIDE_WIDTH) then
                    bandColumns = true
                end
            end
        end
        local rowWidth = bandColumns and fullWidth - SIDE_WIDTH - SIDE_GAP or fullWidth
        narrow(rowWidth)
        local function endBand()
            local band = sample
            sample = nil
            if not band then
                return
            end
            local first, last = band.first, #view.entries
            -- Where the band ends on screen: its last row that shows (an empty one ends with
            -- its bar), for a sample held at its top to go no lower than.
            local function bandBottom(to)
                for i = to, band.bar, -1 do
                    local frame = view.entries[i].frame
                    if frame:IsShown() then
                        return frame:GetBottom()
                    end
                end
            end
            if not band.column then
                band.shelf.BandBottom = function()
                    return bandBottom(last)
                end
                return
            end
            local shelf = ns.Previews.NewShelf(view, module, SIDE_WIDTH, band.key, true)
            shelf.OnResize = relayout
            view.updates[#view.updates + 1] = shelf.Refresh
            -- Room under the rows for the column where they're shorter than it, so it never
            -- reaches the next band; and the column goes while the band is folded.
            local spacer = CreateFrame("Frame", nil, view)
            spacer:SetSize(1, 1)
            addEntry(view, spacer, function()
                local open = not bandFolded(name, band.key)
                shelf:SetShown(open)
                if not open then
                    return false
                end
                local used = 0
                for i = first, last do
                    local entry = view.entries[i]
                    if entry.frame:IsShown() then
                        used = used + (entry.gap or view.gap) + entry.frame:GetHeight()
                    end
                end
                local need = shelf:GetHeight() + BAND_COLUMN_TOP - used
                spacer:SetHeight(max(1, need))
                return need > 0
            end, 0)
            local spacerAt = #view.entries
            -- At the band's top, under its bar; held at the pane's top (under the page's box held
            -- there) while its rows scroll by, and pushed up with the band's end once that comes.
            -- Each band has its own, so nothing changes size under the mouse as the page scrolls.
            local placedY
            shelf:SetScript("OnUpdate", function(self)
                local viewTop, start, paneTop = view:GetTop(), view.entries[band.bar].frame:GetBottom(), pane:GetTop()
                local tall = self:GetHeight()
                if not (viewTop and start and paneTop and tall) then
                    return
                end
                local from = viewTop - start + BAND_COLUMN_TOP
                local held = view.shelf and view.shelf.HeldHeight and view.shelf.HeldHeight() or 0
                local y = max(from, viewTop - paneTop + held)
                local floor = bandBottom(spacerAt)
                if floor then
                    y = max(from, min(y, viewTop - floor - tall))
                end
                if y ~= placedY then
                    placedY = y
                    self:ClearAllPoints()
                    self:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, -y)
                end
            end)
            shelf:SetPoint("TOPRIGHT", view, "TOPRIGHT", 0, -1)
        end
        for _, row in ipairs(rows) do
            local kind = row.kind
            local indent = row.partKey and BAND_INDENT or 0
            if sample and row.partKey ~= sample.key then
                endBand()
            end
            local from = #view.entries -- what this row adds, after it
            -- A part's rows grey out with it.
            local live = on
            if row.partKey then
                live = function()
                    return on() and ns.PartOn(module, row.partKey)
                end
            end
            if kind == "header" then
                narrow(fullWidth)
                S.addLine(view, row.small and "GameFontHighlight" or "GameFontHighlightLarge", row.text,
                    row.small and 8 or nil, indent)
                narrow(rowWidth)
            elseif kind == "band" then
                local partKey = row.part.key
                narrow(fullWidth)
                addBand(view, module, row)
                narrow(rowWidth)
                -- A sample that is this part's alone (Previews.Places) goes with its band, and
                -- goes while the band is folded, as its rows do. Its stage is drawn the first
                -- time the band shows, and kept. Where the page has a column (bandColumns), every
                -- band's that fits it is there (Previews.Fits: a small one too, beside rows that
                -- would leave the room empty); else it's over its options.
                if bandPreviews[partKey] then
                    sample = { key = partKey, bar = #view.entries }
                    sample.column = bandColumns and ns.Previews.Fits(module, partKey, SIDE_WIDTH) or nil
                    sample.first = #view.entries + 1
                end
                addNotices(view, module, partKey)
                if not chatRows[partKey] then
                    addExample(view, module, partKey, function()
                        return on() and ns.PartOn(module, partKey)
                    end)
                end
                if sample and not sample.column then
                    local shelf = ns.Previews.NewShelf(view, module, viewWidth, partKey, nil, true)
                    addEntry(view, shelf, nil, 8)
                    shelf.OnResize = relayout
                    view.updates[#view.updates + 1] = shelf.Refresh
                    sample.shelf = shelf
                end
            elseif kind == "option" then
                S.addOptionRow(view, module, row.option, byKey, done, nil, indent)
                if row.option.key == chatKey(row.partKey) then
                    addExample(view, module, row.partKey, live)
                end
            elseif kind == "conflict" then
                local to = row.otherModule or name
                S.addGrayRow(view, row.conflict.text, function()
                    return Model.ConflictShown(module, row)
                end, not row.beside and format(L.SETTINGS_CONFLICT_GO, row.other.name) or nil, function()
                    page.Open(Model.Resolve(to, row.conflict.key))
                end)
            elseif kind == "notice" then
                local notice = row.notice
                addNotice(view, module, notice, function()
                    return Model.OptionNoticeShown(module, notice)
                end)
            elseif kind == "action" then
                local action = row.action
                S.addButtonRow(view, action.name, live, nil, action.button, S.actionFn(module, action, row.index),
                    action.description, nil, indent)
            elseif kind == "page" then
                S.addButtonRow(view, row.page.title, live, nil, L.SETTINGS_OPEN, function()
                    page.OpenTool(name, row.partKey)
                end, nil, nil, indent)
            elseif kind == "text" and row.partKey then
                local line = S.addGrayRow(view, row.text)
                line:SetHeight(max(line:GetHeight() - 6, 20))
            elseif kind == "text" then
                S.addLine(view, "GameFontDisable", row.text)
            end
            -- A part's rows (its notices, example, options, Open row, and buttons) go
            -- while its band is folded: all but the band itself.
            local partKey = row.partKey
            if partKey then
                for i = from + 1, #view.entries do
                    local entry = view.entries[i]
                    if not (kind == "band" and i == from + 1) then
                        local shown = entry.shown
                        entry.shown = function()
                            return not bandFolded(name, partKey) and (not shown or shown())
                        end
                    end
                end
            end
        end
        endBand()
        -- The view is as wide as the pane's room again, so each band's column is at its right.
        narrow(fullWidth)
        S.bind(name, view.Refresh)
        viewWidth = paneWidth
        return view
    end

    -- The list's rows ----------------------------------------------------------------------------

    -- The whole of a title in a tooltip when the list cuts it short (a longer translation). The
    -- list keeps its width, so the options beside it keep theirs. Probe: IsTruncated is Mainline's.
    local function addCutTooltip(row, text, title)
        if text.IsTruncated then
            row:HookScript("OnEnter", function()
                if text:IsTruncated() then
                    Kit.ShowTooltip(row, title)
                end
            end)
            row:HookScript("OnLeave", Kit.HideTooltip)
        end
    end

    -- Whether the list shows a module's parts under it: while it's the one picked, and its minus
    -- hasn't folded them away.
    local function partsListed(name)
        local set = listFolded[name]
        if set ~= nil then
            return not set
        end
        return selected == name
    end
    local toggles = {} -- a module's list toggle -> its module, put right in arrange

    -- A row of a list on the left, as Blizzard's category buttons: the plus and minus's room at its
    -- left, then `box` (a checkbox made for it by `newBox(row, size)`, or its room left empty), its
    -- name in gold, and a small gray text at its right (`row.count`). A group's module rows and the
    -- Tools tab's page rows are both this, so they line up and look alike. Lit while
    -- `isSelected()`, and under the mouse, its checkbox's too.
    local TEXT_LEFT = TOGGLE + 1 + form.row + 2 -- the name, after the checkbox's room
    local function newListRow(stack, isSelected, label, newBox)
        local row = Kit.NewListButton(stack, isSelected)
        row:SetHeight(form.row)
        -- Nil without one, never false: a row's tooltip takes it as a second frame.
        local box = newBox and newBox(row, form.row) or nil
        if box then
            box:SetPoint("LEFT", TOGGLE + 1, 0)
            -- The checkbox takes the mouse from the row, so it keeps the row's highlight.
            box:HookScript("OnEnter", function() Kit.Hover(row, true) end)
            box:HookScript("OnLeave", function() Kit.Hover(row, false) end)
        end
        local text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("LEFT", TEXT_LEFT, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(label)
        local count = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        count:SetPoint("RIGHT", -4, 0)
        row.text, row.count, row.box = text, count, box
        return row
    end

    -- A module's row (newListRow): a plus or minus for a module with parts (the minus while its
    -- parts are listed under it, the plus otherwise; the same room left empty without), its
    -- checkbox, its name (gold while it's on, gray while off, red while it can't work), NEW while
    -- something in it is, and its parts on of its parts. Clicking it shows the module, and lists
    -- its parts again.
    local function newModuleRow(stack, name)
        local module = ns.modules[name]
        local row = newListRow(stack, function() return selected == name end, module.title or name,
            function(parent, size) return S.newModuleCheck(parent, name, size) end)
        local text, count = row.text, row.count
        -- Picking it lists its parts again, folded or not before.
        local function pick()
            local folded = listFolded[name]
            if folded then
                listFolded[name] = nil
            end
            if selected ~= name then
                choose(name)
            elseif folded then
                arrange()
            end
        end
        if #Model.Parts(module) > 0 then
            -- Only lists the parts or folds them away: it never shows the module, picked or not.
            local toggle = Kit.NewListToggle(row, TOGGLE, function()
                listFolded[name] = partsListed(name)
                arrange()
            end)
            toggle:SetPoint("LEFT", 1, 0)
            toggle:HookScript("OnEnter", function() Kit.Hover(row, true) end)
            toggle:HookScript("OnLeave", function() Kit.Hover(row, false) end)
            toggles[toggle] = name
        end
        local room = form.list - TEXT_LEFT - 36 -- the count's
        local mark = S.newMark(row, text, room, function() return Model.IsNew(name) end)
        addCutTooltip(row, text, module.title or name)
        S.bind(name, function()
            text:SetTextColor(moduleColor(module, gold))
            local on, total = Model.PartCount(module)
            count:SetText(total and format("%d/%d", on, total) or "")
            mark()
        end)
        row:SetScript("OnClick", pick)
        return row
    end

    -- A part's row under its module: its checkbox and name. Clicking it scrolls the page to its
    -- band.
    local function newPartRow(stack, name, part)
        local module = ns.modules[name]
        local row = Kit.NewListButton(stack, function() return false end)
        row:SetHeight(form.part)
        local indent = TOGGLE + 1 + 14 -- in from its module's checkbox, past the plus and minus
        local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(part.name)
        local box
        if part.dropdown then
            text:SetPoint("LEFT", indent + form.part + 2, 0)
        else
            box = newCheckbox(row, form.part, function(checked) S.setOption(module, part.option, checked) end)
            box:SetPoint("LEFT", indent, 0)
            box:HookScript("OnEnter", function() Kit.Hover(row, true) end)
            box:HookScript("OnLeave", function() Kit.Hover(row, false) end)
            text:SetPoint("LEFT", box, "RIGHT", 2, 0)
        end
        local mark = S.newMark(row, text, form.list - indent - form.part - 8,
            function() return Model.PartNew(module, part.key) end)
        Kit.AddTooltip(row, part.name, S.optionDescription(part.option), box)
        S.bind(name, function()
            if box then
                box:SetChecked(module.db[part.key] and true or false)
                box:SetEnabled(ns.OptionOn(module, part.option))
            end
            if module.db.enabled and not module.locked and ns.PartOn(module, part.key) then
                text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
            else
                text:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
            end
            mark()
        end)
        row:SetScript("OnClick", function()
            if selected == name then
                goTo(part.key, part.key)
            else
                -- Listed under a module that isn't the one shown (its plus): shows it there.
                local listed = listFolded[name]
                page.Open(name, part.key)
                listFolded[name] = listed
                arrange()
            end
        end)
        return row
    end

    -- A group's list, made the first time its tab opens: Blizzard's category header naming the
    -- group (Kit.NewListHeader, the tab's own label; a search leaves the group's list dimmed
    -- under its results, so it keeps naming it), then each module, with its parts under it while
    -- they're listed (partsListed).
    local function listOf(key)
        local stack = lists[key]
        if stack then
            return stack
        end
        stack = Kit.NewStack(listContent, form.list, 1)
        stack:SetPoint("TOPLEFT")
        stack.bottom = 8
        local plate = Kit.NewListHeader(stack, form.list)
        plate.Label:SetText(Kit.GROUP_NAMES[key])
        addEntry(stack, plate)
        for _, name in ipairs(Model.Modules(key)) do
            rows[name] = newModuleRow(stack, name)
            addEntry(stack, rows[name], nil, 2)
            for _, part in ipairs(Model.Parts(ns.modules[name])) do
                addEntry(stack, newPartRow(stack, name, part), function() return partsListed(name) end)
            end
        end
        lists[key] = stack
        return stack
    end

    -- Search -----------------------------------------------------------------------------------
    -- What a search finds, in the page's place: a list of places (newPlaces), so a module or a
    -- part can be turned on and an option set right there. The chips over it narrow it to a
    -- state. It's drawn a moment after the last key, so typing a word draws its results once.
    local found -- made again by page.Resize
    local function newFound()
        found = newPlaces(content, paneWidth, function()
            if found and searching then
                content:SetHeight(found.view:GetHeight())
            end
        end)
        found.view:SetPoint("TOPLEFT")
        found.view:Hide()
    end
    newFound()
    local state -- the state the search is narrowed to (one of STATES), nil for any
    -- The results are ranked best first (Model.Search); past the first MAX_RESULTS, "and N more"
    -- lists the rest when clicked, until the text or the chip changes.
    local showAll = false
    local chipRow = CreateFrame("Frame", nil, frame)
    chipRow:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 2)
    chipRow:SetSize(paneWidth, 20)
    chipRow:Hide()
    local chips, drawResults = {}, nil
    local chipLeft = 0
    for _, entry in ipairs(STATES) do
        local key, label = entry[1], entry[2]
        local chip = Kit.NewTab(chipRow, label, "GameFontHighlightSmall", 14, 20, 1)
        chip:SetPoint("LEFT", chipLeft, 0)
        chipLeft = chipLeft + chip:GetWidth() + 2
        function chip.paint()
            chip.SetOpen((state or "all") == key)
        end
        chip:SetScript("OnClick", function()
            state = key ~= "all" and key or nil
            showAll = false
            pane:SetVerticalScroll(0)
            drawResults()
        end)
        chips[#chips + 1] = chip
    end
    -- After them, a chip for each group with something found, with how many: a click narrows the
    -- list to that group, and a second one widens it again. None while only one group has any.
    local groupKey -- the group the search is narrowed to, nil for all
    local groupChips = {}
    for _, entry in ipairs(Kit.GROUPS) do
        local key = entry[1]
        local chip = Kit.NewTab(chipRow, entry[2], "GameFontHighlightSmall", 14, 20, 1)
        chip.key = key
        chip:SetScript("OnClick", function()
            groupKey = groupKey ~= key and key or nil
            showAll = false
            pane:SetVerticalScroll(0)
            drawResults()
        end)
        chip:Hide()
        groupChips[#groupChips + 1] = chip
    end
    -- With their counts while they all fit the row, by name alone otherwise, and those that still
    -- don't fit left out (the headings in the list name every group all the same).
    local function placeGroupChips(groups)
        local byKey = {}
        for _, group in ipairs(groups) do
            byKey[group.key] = group
        end
        local function lay(counted)
            local x = chipLeft + 12
            for _, chip in ipairs(groupChips) do
                local group = byKey[chip.key]
                if group then
                    chip.text:SetText(counted and format("%s |cff808080%d|r", group.name, group.count) or group.name)
                    chip:SetWidth(ns.Text.Width(chip.text) + 14)
                    chip.left = x
                    x = x + chip:GetWidth() + 2
                end
            end
            return x
        end
        if lay(true) > paneWidth then
            lay(false)
        end
        for _, chip in ipairs(groupChips) do
            local shown = #groups > 1 and byKey[chip.key] ~= nil and chip.left + chip:GetWidth() <= paneWidth
            chip:SetShown(shown)
            if shown then
                chip:ClearAllPoints()
                chip:SetPoint("LEFT", chip.left, 0)
                chip.SetOpen(groupKey == chip.key)
            end
        end
    end

    function drawResults()
        local list = searching and Model.Search(searching, state) or {}
        local items, groups = Model.SearchLayout(list, groupKey)
        local total = #list
        if groupKey then
            total = nil
            for _, group in ipairs(groups) do
                if group.key == groupKey then
                    total = group.count
                end
            end
            if not total then -- nothing in that group any more: every group again
                groupKey = nil
                items = Model.SearchLayout(list)
                total = #list
            end
        end
        found.Set(items, showAll and math.huge or MAX_RESULTS, function(shown)
            if total == 0 then
                return format(L.SETTINGS_NO_MATCH, searching or "")
            elseif shown < total then
                return format(L.SETTINGS_MORE_RESULTS, total - shown), function()
                    showAll = true
                    drawResults()
                end
            end
        end)
        resultsTitle:SetText(format("%s (%d)", _G.SEARCH or "", total))
        content:SetHeight(found.view:GetHeight())
        for _, chip in ipairs(chips) do
            chip.paint()
        end
        placeGroupChips(groups)
    end
    local settle = ns.Frames.Coalesce(function()
        if searching then
            drawResults()
        end
    end, 0.2)

    -- Our window's own pages ------------------------------------------------------------------------
    -- One of our window's own Profiles, Changelog, and About pages (EXTRAS), drawn the first time
    -- its tab is clicked by the function that draws Blizzard's sidebar entry of it: a second one
    -- of the page, as wide as this one, laid out by `shape` as this page is, a list in the left
    -- box and the rest in the right one. Made again after the window's width changes (Resize).
    local extras = {}
    local function extraFrame(key)
        local holder = extras[key]
        if holder then
            return holder
        end
        holder = CreateFrame("Frame", nil, frame)
        holder:SetPoint("TOPLEFT", 0, -BODY_TOP)
        holder:SetPoint("BOTTOMRIGHT", 0, 0)
        holder:Hide()
        local build
        for _, entry in ipairs(EXTRAS) do
            if entry[1] == key then
                build = entry[3]
            end
        end
        -- Where the list and the page beside it are, so the page puts its own list and pane there.
        local shape = { list = form.list, row = form.row, top = 4 + pad, paneLeft = paneLeft,
            paneRight = paneRight }
        local inner = S.canvasFrame(function(self)
            S[build](self, shape)
        end)
        inner:SetParent(holder)
        inner:SetAllPoints(holder)
        -- Sized here too: the page is made at its frame's width, which anchors alone give late.
        inner:SetSize(width, max(frame:GetHeight() - BODY_TOP, 1))
        holder.inner = inner
        extras[key] = holder
        return holder
    end

    -- The Tools tab -----------------------------------------------------------------------------
    -- Every tool page the tab lists (Model.Tools) and the one picked. In our window, a list of
    -- them in the list's place, under a plate naming the tab, in the group lists' own rows
    -- (newListRow), with the picked page beside it in the page's box. In the panel, whose canvas
    -- hasn't the width for both, a row of small tabs over the page instead. A page other than a
    -- Developer group one has its module's (or part's) checkbox in its row, and while it's off its
    -- place says what to turn on, with a button that does; a Developer group page is listed only
    -- while its module is on. Made the first time the tab opens.
    --
    -- The page fills the place it's in. In our window that's the page's box, its title on the
    -- line a module's title is on and its rows starting where a module's description does; in the
    -- panel, the canvas under the row of tabs.
    local toolHolder = CreateFrame("Frame", nil, frame)
    local TOOL_TOP = form.window and BODY_TOP + pad - 12 or BODY_TOP + STRIP
    local TOOL_LEFT = form.window and paneLeft - 6 or 0
    local TOOL_BOTTOM = form.window and 2 or 0
    toolHolder:SetPoint("TOPLEFT", TOOL_LEFT, -TOOL_TOP)
    toolHolder:SetPoint("BOTTOMRIGHT", 0, TOOL_BOTTOM)
    toolHolder:Hide()
    local toolStack -- our window's list of them
    local toolRows = {} -- a page's key -> its row in that list, or its tab in the panel's row
    local toolOff -- what shows in the place of a page that can't open

    -- The holder's size, worked out from the frame's: anchors alone give it a frame late, and a
    -- page is made at its frame's size.
    local function holderSize()
        local height = frame:GetHeight()
        height = height > 0 and height or TOOL_HEIGHT
        return max(width - TOOL_LEFT, 1), max(height - TOOL_TOP - TOOL_BOTTOM, 1)
    end
    -- A frame filling the holder, following it as it's resized.
    local function fill(inner)
        inner:ClearAllPoints()
        inner:SetPoint("TOPLEFT")
        inner:SetPoint("BOTTOMRIGHT")
        inner:SetSize(holderSize())
    end

    -- A page's frame, drawn the first time it shows (one for both Settings pages), taken into
    -- this page's holder (the other Settings page may have had it), and so laid out again at this
    -- one's size.
    local function takeTool(tool)
        local inner = toolPages[tool.owner]
        if not inner then
            inner = S.canvasFrame(function(self)
                tool.owner:BuildPage(self)
            end)
            toolPages[tool.owner] = inner
        end
        if inner:GetParent() == toolHolder then
            inner:Show()
            return
        elseif not frame:IsVisible() then
            return -- the page that's on screen keeps it
        end
        inner:Hide() -- so showing it draws it, the first time
        inner:SetParent(toolHolder)
        fill(inner)
        inner:Show()
    end

    -- The place of a page that can't open: its title, as the page would draw it, a gray line
    -- saying what to turn on (Model.ToolNeeds), and Turn On, which turns those on as its row's
    -- checkbox and their own checkboxes do (Model.TurnOnTool) and so shows the page. The panel's
    -- row of tabs has no room for a checkbox, so there this is the way to turn a page on.
    local function offFrame()
        if toolOff then
            return toolOff
        end
        toolOff = CreateFrame("Frame", nil, toolHolder)
        fill(toolOff)
        toolOff.title = Kit.AddPageTitle(toolOff, "")
        local line = toolOff:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        line:SetPoint("TOPLEFT", 9, -66)
        line:SetPoint("RIGHT", -40, 0)
        line:SetJustifyH("LEFT")
        toolOff.line = line
        toolOff.button = newButton(toolOff, L.SETTINGS_TURN_ON, 110, function()
            local tool = Model.Tool(toolKey)
            if tool then
                Model.TurnOnTool(tool)
                ns.RefreshSetting(tool.name)
            end
        end)
        toolOff.button:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -10)
        return toolOff
    end

    -- Picks a page on the tab.
    local function pickTool(key)
        if PlaySound and SOUNDKIT then
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end
        toolKey = key
        arrange()
    end

    -- A page's row in our window's list, a group list's row (newListRow) so the two line up: its
    -- checkbox where a module's is (Model.SetToolOn: the same switch as its module's, or its
    -- part's), or that room left empty for a Developer group page, which is listed only while on;
    -- its title, gold while it can open and gray while not (red while its module can't work); and
    -- its module's or part's name small at the right where that isn't its title too. Its tooltip
    -- says where its module is, or what to turn on while it can't open.
    local function newToolRow(stack, tool)
        local module = ns.modules[tool.name]
        local row = newListRow(stack, function() return toolKey == tool.key end, tool.title,
            tool.check and function(parent, size)
                return newCheckbox(parent, size, function(checked)
                    Model.SetToolOn(tool, checked)
                    ns.RefreshSetting(tool.name)
                end)
            end)
        local text, owner, box = row.text, row.count, row.box
        owner:SetWordWrap(false)
        owner:SetText(tool.ownerTitle or "")
        local ownerWidth = tool.ownerTitle and min(ns.Text.Width(owner) + 2, form.list / 2) or 0
        owner:SetWidth(max(ownerWidth, 1))
        text:SetWidth(min(ns.Text.Width(text) + 2, form.list - TEXT_LEFT - 4 - (ownerWidth > 0 and ownerWidth + 6 or 0)))
        local where = Model.Path(module, tool.part)
        Kit.AddTooltip(row, tool.title, function()
            return Model.ToolNeeds(tool) or where
        end, box)
        function row.paint()
            local on = Model.ToolOn(tool)
            if box then
                box:SetChecked(on)
            end
            if on then
                text:SetTextColor(moduleColor(module, gold))
            else
                text:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
            end
            Kit.Paint(row)
        end
        -- In step with the module's other checkboxes wherever it changes (/fpp toggle, a profile).
        S.bind(tool.name, row.paint)
        row:SetScript("OnClick", function()
            pickTool(tool.key)
        end)
        return row
    end

    -- A page's tab in the panel's row, the same: gold under its line while it's the one picked,
    -- white while it can open, gray while not. No checkbox: the row hasn't the room, so a page
    -- that's off says so in its place, with Turn On. Only the pages listed now show, each an equal
    -- share of the row where they don't all fit, its title cut short (strip.Layout).
    local function newToolStrip()
        local strip = CreateFrame("Frame", nil, frame)
        strip:SetPoint("TOPLEFT", 7, -BODY_TOP)
        strip:SetSize(width - 7 - paneRight, STRIP - 2)
        local list = {}
        for _, tool in ipairs(Model.Tools(true)) do
            local module = ns.modules[tool.name]
            local tab = Kit.NewTab(strip, tool.title, "GameFontHighlightSmall", 14, STRIP - 2, 1)
            tab.text:SetWordWrap(false)
            tab.key = tool.key
            local where = Model.Path(module, tool.part)
            tab:SetScript("OnEnter", function(self)
                Kit.ShowTooltip(self, tool.title, Model.ToolNeeds(tool) or where)
            end)
            tab:SetScript("OnLeave", Kit.HideTooltip)
            tab:SetScript("OnClick", function()
                pickTool(tool.key)
            end)
            function tab.paint()
                local picked = toolKey == tool.key
                tab.SetOpen(picked)
                if not picked and not Model.PageOpen(module, tool.part) then
                    tab.text:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
                end
            end
            list[#list + 1] = tab
            toolRows[tool.key] = tab
        end
        function strip.Layout()
            local shown, total = {}, 0
            for _, tab in ipairs(list) do
                local listed = Model.Tool(tab.key) ~= nil
                tab:SetShown(listed)
                if listed then
                    shown[#shown + 1] = tab
                    total = total + tab.wide + 2
                end
            end
            local room = strip:GetWidth()
            local share = total > room and #shown > 0 and math.floor(room / #shown) - 2 or nil
            local left = 0
            for _, tab in ipairs(shown) do
                local wide = share and min(tab.wide, share) or tab.wide
                tab:SetSize(wide, STRIP - 2)
                tab.text:SetWidth(wide - 8)
                tab:ClearAllPoints()
                tab:SetPoint("LEFT", left, 0)
                left = left + wide + 2
            end
        end
        return strip
    end

    -- The picker the form has, made the first time the tab opens: a row for every page the tab
    -- can list (Model.Tools(true)), each shown while it's listed now.
    local toolStrip
    local function toolPicker()
        if form.window then
            if not toolStack then
                toolStack = Kit.NewStack(listContent, form.list, 1)
                toolStack:SetPoint("TOPLEFT")
                toolStack.bottom = 8
                -- The group lists' plate, naming the tab as theirs names the group (listOf).
                local plate = Kit.NewListHeader(toolStack, form.list)
                plate.Label:SetText(L.SETTINGS_TOOLS)
                addEntry(toolStack, plate)
                for _, tool in ipairs(Model.Tools(true)) do
                    local key = tool.key
                    toolRows[key] = newToolRow(toolStack, tool)
                    addEntry(toolStack, toolRows[key], function() return Model.Tool(key) ~= nil end, 2)
                end
            end
            return toolStack
        end
        toolStrip = toolStrip or newToolStrip()
        return toolStrip
    end

    -- Shows the Tools tab as it is: the picker, and the picked page or what it needs. A page
    -- picked that's no longer listed (a Developer group one whose module was turned off) gives
    -- way to the first that can open.
    local function showTools()
        local tool = Model.Tool(toolKey)
        if not tool then
            tool = Model.ToolToOpen(toolKey)
            toolKey = tool and tool.key
        end
        local picker = toolPicker()
        picker:Show()
        if picker == toolStack then
            layoutStack(toolStack)
            listContent:SetHeight(toolStack:GetHeight())
        else
            toolStrip.Layout()
        end
        for _, row in pairs(toolRows) do
            row.paint()
        end
        toolHolder:Show()
        for _, inner in pairs(toolPages) do
            if inner:GetParent() == toolHolder then
                inner:Hide()
            end
        end
        if toolOff then
            toolOff:Hide()
        end
        if not tool then
            return
        end
        local needs, canTurnOn = Model.ToolNeeds(tool)
        if not needs then
            takeTool(tool)
            return
        end
        local off = offFrame()
        off.title:SetText(tool.title)
        off.line:SetText(needs)
        off.button:SetShown(canTurnOn)
        off:Show()
    end

    ---Opens the Tools tab on a page (a key, Model.ToolKey), else the one picked last this session,
    ---else the first that can open (Model.ToolToOpen).
    ---@param key? string
    function openTools(key)
        searchedFrom = nil
        if search and searching then
            search:SetText("")
        end
        searching, extra, onTools = nil, nil, true
        local tool = Model.Tool(key) or Model.ToolToOpen(toolKey)
        toolKey = tool and tool.key
        arrange()
        local tab = tabs.tools
        if onTools and tab and tab:IsShown() and tab.left then
            bringTab(tab)
        end
    end

    -- Showing ----------------------------------------------------------------------------------

    -- The module being looked at, nil while the page is hidden or shows something else. Moving on
    -- from one that had NEW marks saves that it's been seen, and drops them.
    local function look(name)
        local left = viewing
        viewing = name
        if left and left ~= name and Model.See(left) then
            S.refreshAll()
        end
    end

    -- Shows what the page is on: one of our window's own pages, the Tools tab, a search's
    -- results, or the list and the module.
    function arrange()
        -- The Tools tab while it lists a page: never with nothing to open on (a client with none
        -- of the players' pages, and every Developer group module off).
        local toolsTab = tabs.tools
        if toolsTab then
            local any = #Model.Tools() > 0
            if any ~= (toolsTab:IsShown() and true or false) then
                toolsTab:SetShown(any)
                fitTabs()
                scrollTabs(tabScroll:GetHorizontalScroll())
            end
            if not any and onTools then
                onTools = false
                setGroup(group) -- arranges again
                return
            end
        end
        for _, holder in pairs(extras) do
            holder:Hide()
        end
        local tools = onTools and not extra
        local plain = not tools and not extra -- the list and the page beside it
        -- Our window's Tools tab lists its pages in the list's place.
        local listed = plain or (tools and form.window)
        listScroll:SetShown(listed)
        edge:SetShown(plain)
        pane:SetShown(plain)
        toolHolder:SetShown(tools)
        if toolStack then
            toolStack:SetShown(tools)
        end
        if toolStrip then
            toolStrip:SetShown(tools)
        end
        -- One line, but for a search (its chips are the second) and in the panel, whose Examples
        -- checkbox (and a module's Open Page button) is under the title.
        local second = searching or not form.window
        placePane(second and 2 or 1)
        profile:SetAlpha((plain or form.window) and 1 or 0)
        listScroll:SetAlpha(searching and 0.4 or 1)
        resultsTitle:SetShown(plain and searching ~= nil)
        chipRow:SetShown(plain and searching ~= nil)
        for _, tab in pairs(tabs) do
            tab.paint()
        end
        drawHead()
        if extra then
            local holder = extraFrame(extra)
            holder:Show()
            holder.inner:Show()
            look(nil)
            return
        elseif tools then
            for _, stack in pairs(lists) do
                stack:Hide()
            end
            showTools()
            look(nil)
            return
        end
        for key, stack in pairs(lists) do
            stack:SetShown(key == group)
        end
        local stack = listOf(group)
        stack:Show()
        for toggle, name in pairs(toggles) do
            toggle.SetOpen(partsListed(name))
        end
        layoutStack(stack)
        listContent:SetHeight(stack:GetHeight())
        for name, view in pairs(views) do
            view:SetShown(name == selected and not searching)
        end
        found.view:SetShown(searching ~= nil)
        if searching then
            found.Layout()
            content:SetHeight(found.view:GetHeight())
            look(nil)
            return
        end
        local view = selected and views[selected]
        if view then
            layoutStack(view)
            content:SetHeight(view:GetHeight())
            if view.shelf then
                view.shelf.Place()
            end
        end
        look(frame:IsVisible() and selected or nil)
    end

    -- Shows `name` on the right (nil for none), and its parts under it in the list.
    function choose(name)
        selected = name
        if name then
            lastIn[group] = name
            ns.db.settingsModule = name
            -- One built with Examples the other way (the head's, here or on the other page) is
            -- built again.
            local view = views[name]
            if view and view.examples ~= not ns.db.hideExamples then
                S.unbind(name, view.Refresh)
                view:Hide()
                views[name] = nil
            end
            if not views[name] then
                views[name] = buildView(name)
            end
            views[name].Refresh()
        end
        for _, row in pairs(rows) do
            Kit.Paint(row)
        end
        pane:SetVerticalScroll(0)
        arrange()
    end

    -- Opens a group's tab, on the module last picked in it, or its first.
    function setGroup(key, name)
        group = key
        ns.db.settingsGroup = key
        bringTab(tabs[key])
        listOf(key)
        listScroll:SetVerticalScroll(0)
        choose(name or lastIn[key] or Model.Modules(key)[1])
    end

    local function searchFor(text)
        searching = text ~= "" and text or nil
        showAll = false
        if searching then
            -- Its results show in the page's place from any tab, as from a group's.
            if onTools then
                searchedFrom = "tools"
            end
            onTools, extra = false, nil
            pane:SetVerticalScroll(0)
            settle()
        elseif searchedFrom == "tools" then
            searchedFrom = nil
            onTools = true -- cleared: back to the page it was started on
        end
        arrange()
    end
    -- Our window's Defaults for everything (the popup: Recommended Defaults or a preset), at the
    -- right of the strip under its title, on every tab. A module's own is in its head.
    local allDefaults
    if form.window then
        allDefaults = S.addPageDefaults(frame)
        allDefaults:ClearAllPoints()
        allDefaults:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -30, 7)
    end
    search = Kit.AddSearchBox(frame, nil, _G.SEARCH or "", searchFor)
    if search then
        search:ClearAllPoints()
        if allDefaults then
            -- Over the page, left of Defaults in that strip.
            search:SetPoint("RIGHT", allDefaults, "LEFT", -12, 0)
        else
            search:SetPoint("TOPRIGHT", -30, -(TAB_TOP + 2))
        end
        search:SetWidth(searchWidth)
    end

    ---Shows a module, scrolled to one of its parts or options, which lights up for a moment.
    ---@param name string a module on the page
    ---@param partKey? string
    ---@param key? string an option's
    function page.Open(name, partKey, key)
        local module = name and ns.modules[name]
        if not (module and Model.Listed(module)) then
            return
        end
        searchedFrom = nil
        if search and searching then
            search:SetText("")
        end
        searching, onTools, extra = nil, false, nil
        listFolded[name] = nil
        setGroup(Kit.GroupOf(module), name)
        goTo(key or partKey, partKey)
    end

    ---Shows one of our window's own pages in the page's place: "profiles", "changelog", or
    ---"about". Nothing in a form without them (the panel, where they're Blizzard's entries).
    ---@param key string
    ---@return boolean shown
    function page.OpenExtra(key)
        if not (form.window and tabs[key]) then
            return false
        end
        searchedFrom = nil
        if search and searching then
            search:SetText("")
        end
        searching, onTools, extra = nil, false, key
        arrange()
        return true
    end

    ---Shows a module's tool page, or its part's, on the Tools tab: the page while it can open,
    ---and what to turn on for it while it can't. A page the tab doesn't list now (a Developer
    ---group one whose module is off) opens its module instead, where it's turned on.
    ---@param name string
    ---@param partKey? string
    function page.OpenTool(name, partKey)
        local key = Model.ToolKey(name, partKey)
        if Model.Tool(key) then
            openTools(key)
        else
            page.Open(name, partKey)
        end
    end

    ---Lays the page out again, after a module changed or something a row shows by did.
    function page.Relayout()
        drawProfile()
        arrange()
    end

    ---Fits the page to its frame's width after that changed (our window, resized). Every row is
    ---made at the page's width, so the modules' views and the search's list are thrown away and
    ---made again as each is next shown. The frame's height needs nothing: the list and the page
    ---are anchored to its bottom.
    function page.Resize()
        local now = frame:GetWidth()
        if now <= 0 or now == width then
            return
        end
        width = now
        paneWidth = width - paneLeft - paneRight
        viewWidth = paneWidth
        tabRoom = roomForTabs()
        tabScroll:SetWidth(tabRoom)
        fitTabs()
        scrollTabs(tabScroll:GetHorizontalScroll())
        head:SetWidth(paneWidth)
        content:SetWidth(paneWidth)
        resultsTitle:SetWidth(paneWidth - 8)
        chipRow:SetWidth(paneWidth)
        headNew(false)
        headNew = S.newLabel(head, headTitle, titleRoom())
        headNewWide(false)
        headNewWide = S.newLabel(head, headTitle, titleRoom(true))
        for name, view in pairs(views) do
            S.unbind(name, view.Refresh)
            view:Hide()
        end
        wipe(views)
        for _, holder in pairs(extras) do
            holder:Hide()
            S.dropPage(holder.inner)
        end
        wipe(extras)
        found.Release()
        newFound()
        if searching then
            drawResults()
        end
        choose(selected)
    end

    -- Opens where the player last was, or on the first module with something new to see.
    local first = Model.FirstNew() or ns.db.settingsModule
    local module = first and ns.modules[first]
    if module and Model.Listed(module) then
        setGroup(Kit.GroupOf(module), first)
    else
        setGroup(Kit.GROUP_NAMES[ns.db.settingsGroup] and ns.db.settingsGroup or Kit.GROUPS[1][1])
    end
    drawProfile()
    -- After /fpp or a preset changed things while the page was closed, and for notices.
    frame:HookScript("OnShow", function()
        S.refreshAll()
        -- Examples turned the other way on the other page since this one was built.
        local view = selected and views[selected]
        if view and view.examples ~= not ns.db.hideExamples then
            choose(selected)
        end
    end)
    frame:HookScript("OnHide", function()
        look(nil)
    end)
    S.followCVars(frame)
    return page
end
