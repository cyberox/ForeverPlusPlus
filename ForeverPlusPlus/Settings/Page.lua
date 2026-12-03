-- The Settings page (docs/settings-layout.md): a tab per group across the top with a search box
-- at its end, the picked group's modules in a list on the left with the picked module's parts open
-- under it, and that module's page on the right: a head (its checkbox and title, how many parts
-- are on, On This Page, Defaults, and Open Page for a module with a tool page), then, scrolling,
-- its description, notices, preview, its own options under their headers, and a band per part.
--
-- What it shows is Model.lua's to say; this file only draws it, with the rows Settings.lua has. One
-- page is one S.NewPage(frame, form): everything it keeps is in that call, so the same code draws
-- it in Blizzard's panel and, later, in a window of our own, each at its form's sizes.
--
-- A search shows what it finds in the page's place, the list dimmed behind it, and a result opens
-- where it is. A tool page (`BuildPage`) takes the whole page under the tabs, with a Back button.
--
-- Home is the first tab, in the list's and the page's place: blocks that fold (You Changed, Browse
-- the Nine Groups, New Since, Favorites, Profile and Presets). A star in a module's head and on a
-- part's band makes it a Favorite. Tour What's New, on New Since, walks the NEW marks one page at a
-- time, with a bar under the page for Next and Done.
local _, ns = ...

local ipairs, pairs, format, type = ipairs, pairs, string.format, type
local min, max, sort, concat, wipe = math.min, math.max, table.sort, table.concat, wipe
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
        search = 180, window = true, rail = 150 },
}

-- A tool page is drawn once, by its owner's `BuildPage`, whichever page first opens it, and moved
-- to the page that shows it: a module draws one page and keeps its widgets. It's the size the
-- panel gives it in either, so it's laid out the same in both.
local toolPages = setmetatable({}, { __mode = "k" }) -- the BuildPage's owner -> its frame
local TOOL_WIDTH, TOOL_HEIGHT = 615, 560 -- the panel's canvas, where it can't be measured

local TAB_TOP, TAB_HEIGHT = 6, 24 -- the tab row, from the page's top
local BODY_TOP = 40 -- where the list and the page start, under the tabs
local BACK_ROOM = 18 -- a tool page's Back button, over the page
local HOME = "home" -- the first tab's key, beside the groups'
local HOME_ROWS = 8 -- You Changed lists this many until its last line is clicked
local HEAD = 56 --the module's head: its title's line, and its buttons' under it
local BAND_INDENT = 8 -- a part's rows, in from its band's checkbox
local DESCRIPTION_LINES = 4 -- a description is cut off after these, with the rest in its tooltip
local MAX_RESULTS = 30 -- a search shows this many, and says how many more there are
local PLUS = "Interface\\Buttons\\UI-PlusButton-Up" -- a folded block's, and an open one's
local MINUS = "Interface\\Buttons\\UI-MinusButton-Up"
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask" -- Mainline's portrait mask
local STAR_ON, STAR_OFF = "auctionhouse-icon-favorite", "auctionhouse-icon-favorite-off" -- the auction house's
local STAR = 16

-- A star that says whether a module or a part of one is a Favorite (Model.IsFavorite), and makes it
-- one or not with a click. `which()` gives the module's name and the part's key it's for now.
local function newStar(parent, which, size, changed)
    local star = CreateFrame("Button", nil, parent)
    star:SetSize(size or STAR, size or STAR)
    star:SetHighlightAtlas(STAR_ON, "ADD")
    function star.paint()
        local name, partKey = which()
        star:SetNormalAtlas(name and Model.IsFavorite(name, partKey) and STAR_ON or STAR_OFF)
    end
    star:SetScript("OnClick", function()
        local name, partKey = which()
        if name then
            Model.SetFavorite(name, partKey, not Model.IsFavorite(name, partKey))
            star.paint()
            if changed then
                changed()
            end
        end
    end)
    star:SetScript("OnEnter", function(self)
        Kit.ShowTooltip(self, L.SETTINGS_FAVORITE, L.SETTINGS_FAVORITE_DESC)
    end)
    star:SetScript("OnLeave", Kit.HideTooltip)
    return star
end

-- A module's color in a list or a head: red while it can't work (`Problem`, its notice says why;
-- on or off, since a module can turn itself off for it), white while it's on, gray while not.
local function moduleColor(module)
    if RED_FONT_COLOR and module.Problem and module:Problem() then
        return RED_FONT_COLOR:GetRGB()
    elseif module.db.enabled and not module.locked then
        return HIGHLIGHT_FONT_COLOR:GetRGB()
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

-- A module's row in a list of places: its name, its checkbox in the control column, and the undo
-- arrow while it isn't on or off as the profile starts it.
local function addModuleRow(view, module)
    local name = module.name
    local row = CreateFrame("Frame", nil, view)
    row:EnableMouse(true)
    row:SetSize(view:GetWidth(), 26)
    local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", 4, 0)
    label:SetWidth(view.controlLeft - 8)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(module.title or name)
    local box = S.newModuleCheck(row, name, 30)
    box:SetPoint("LEFT", view.controlLeft, 0)
    local function base()
        return ns.BaseValue(module, "enabled") and true or false
    end
    local reset = not module.locked and Kit.NewResetButton(row, S.RESET_SIZE, function()
        ns.SetEnabled(name, base())
        module.db.enabled = nil -- at its base: forgotten, not a choice
        ns.RefreshSetting(name)
    end)
    view.updates[#view.updates + 1] = function()
        label:SetFontObject(module.db.enabled and not module.locked and "GameFontNormal" or "GameFontDisable")
        if reset then
            reset:SetShown((module.db.enabled and true or false) ~= base())
        end
    end
    Kit.AddTooltip(row, module.title or name, module.description, box)
    addEntry(view, row)
end

---Draws a Settings page in `frame` and returns it: `Open(name, partKey, key)` shows a module,
---scrolled to a part or an option of it; `OpenTool(name, partKey)` shows its tool page, or a
---part's; `Relayout()` lays it out again after something changed.
---@param frame table the empty frame, at its size
---@param formName string one of the forms above
---@return table page
function S.NewPage(frame, formName)
    local form = FORMS[formName] or FORMS.panel
    local page = {}
    local width = frame:GetWidth()
    width = width > 0 and width or TOOL_WIDTH
    if not form.window then
        local height = frame:GetHeight()
        S.panelSize = { width = width, height = height > 0 and height or TOOL_HEIGHT }
    end
    local paneLeft = 7 + form.list + 26
    -- The page's right edge: in from the frame's, by a rail of part names where the form has one.
    local paneRight = 28 + (form.rail and form.rail + 16 or 0)
    local paneWidth = width - paneLeft - paneRight

    local group -- the tab that's open: a group's key, or HOME
    local listGroup = Kit.GROUPS[1][1] -- the group whose list shows: the one last open
    local selected -- the module on the right
    local lastIn = {} -- group -> the module last picked in it
    local viewing -- the module the player is looking at, to call seen once they move on
    local searching -- the search text while there is one
    local tool -- the tool page that shows in the page's place: one of Model.Pages
    local tour -- a tour of what's new while one runs: { stops = Model.Tour(), at = the stop shown }
    local tabs, lists, rows, views, tools = {}, {}, {}, {}, {}
    local choose, setGroup, arrange, drawHead, tourNext

    -- Places -----------------------------------------------------------------------------------
    -- A list of places on the page (Model.Search's results, Model.ChangedList's): each a row that
    -- works where it is, a module's or a part's checkbox or an option's own control with its undo
    -- arrow, and under it where it is, which opens it there. For a search's results and Home's
    -- lists. A row is made the first time its place is listed and kept, so a list that changes
    -- only shows and orders what it has. With `starred`, each has its Favorite star too.
    local function newPlaces(parent, wide, starred)
        local view = Kit.NewView(parent, wide)
        view.controlLeft = wide - form.control - S.RESET_SIZE
        view.top, view.bottom = 2, 6
        local places = { view = view }
        local at, made, bound = {}, {}, {}
        local limit, note, onNote = 0, nil, nil
        local NONE = {}
        local function tag(key, from)
            for i = from + 1, #view.entries do
                local entry = view.entries[i]
                entry.key, entry.order = key, i
                entry.shown = function()
                    local index = at[key]
                    return index ~= nil and index <= limit
                end
            end
        end
        local function make(result, key)
            local module = ns.modules[result.name]
            local from = #view.entries
            if result.kind == "module" then
                addModuleRow(view, module)
            else
                S.addOptionRow(view, module, Model.Option(module, result.key or result.partKey), NONE, {})
            end
            view.entries[#view.entries].gap = 6
            -- Where it is, under it: a click opens it there.
            local path = CreateFrame("Button", nil, view)
            path:SetSize(wide, 13)
            local text = path:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            text:SetPoint("LEFT", 14, 2)
            text:SetWidth(wide - 20)
            text:SetJustifyH("LEFT")
            text:SetWordWrap(false)
            text:SetText(result.path)
            path:SetScript("OnEnter", function() text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB()) end)
            path:SetScript("OnLeave", function() text:SetTextColor(DISABLED_FONT_COLOR:GetRGB()) end)
            path:SetScript("OnClick", function()
                page.Open(result.name, result.partKey, result.key)
            end)
            if starred then
                local star = newStar(path, function()
                    return result.name, result.kind == "part" and result.partKey or nil
                end, 13, function() arrange() end)
                star:SetPoint("RIGHT", -4, 2)
                text:SetWidth(wide - 40)
                view.updates[#view.updates + 1] = star.paint
            end
            addEntry(view, path, nil, -3)
            tag(key, from)
            made[key] = true
            if not bound[result.name] then
                bound[result.name] = true
                S.bind(result.name, view.Refresh)
            end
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
        addEntry(view, last, function() return note ~= nil end)

        ---Shows `results`, the first `cap` of them, and `text` under them (nil for none), which
        ---calls `click` when clicked.
        function places.Set(results, cap, text, click)
            wipe(at)
            limit, note, onNote = cap or #results, text, click
            for i, result in ipairs(results) do
                local key = format("%s:%s", result.name, result.key or result.partKey or "")
                at[key] = i
                if i <= limit and not made[key] then
                    make(result, key)
                end
            end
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
            view.Refresh()
            layoutStack(view)
        end

        ---Lays its rows out again, as they are.
        function places.Layout()
            layoutStack(view)
        end
        return places
    end

    -- The tabs ---------------------------------------------------------------------------------
    -- One row, never wrapping: where a longer language doesn't fit, it scrolls sideways with the
    -- mouse wheel, and the open tab is brought into sight.
    local search
    local tabRoom = width - 7 - form.search - 44
    local tabScroll = CreateFrame("ScrollFrame", nil, frame)
    tabScroll:SetPoint("TOPLEFT", 7, -TAB_TOP)
    tabScroll:SetSize(tabRoom, TAB_HEIGHT)
    local tabRow = CreateFrame("Frame", nil, tabScroll)
    tabRow:SetHeight(TAB_HEIGHT)
    tabScroll:SetScrollChild(tabRow)
    local tabsWidth = 0
    local gold = NORMAL_FONT_COLOR
    local tabList = { { HOME, L.SETTINGS_HOME, L.SETTINGS_HOME_BLURB } }
    for _, entry in ipairs(Kit.GROUPS) do
        tabList[#tabList + 1] = entry
    end
    for _, entry in ipairs(tabList) do
        local key, label, blurb = entry[1], entry[2], entry[3]
        local tab = CreateFrame("Button", nil, tabRow)
        local text = tab:CreateFontString(nil, "OVERLAY", form.tabFont)
        text:SetPoint("CENTER")
        text:SetText(label)
        tab:SetSize(ns.Text.Width(text) + form.tabPad, TAB_HEIGHT)
        tab:SetPoint("LEFT", tabsWidth, 0)
        tab.left = tabsWidth
        tabsWidth = tabsWidth + tab:GetWidth()
        local line = tab:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(gold.r, gold.g, gold.b, 1)
        line:SetHeight(2)
        line:SetPoint("BOTTOMLEFT", 4, 0)
        line:SetPoint("BOTTOMRIGHT", -4, 0)
        local glow = tab:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        function tab.paint()
            local open = group == key and not searching
            line:SetShown(open)
            if open then
                text:SetTextColor(gold:GetRGB())
            else
                text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
            end
        end
        tab:SetScript("OnClick", function()
            if search then
                search:SetText("") -- a tab is a way out of a search
            end
            searching, tool, tour = nil, nil, nil -- and out of a tour
            setGroup(key)
        end)
        tab:SetScript("OnEnter", function(self)
            if key == HOME then
                Kit.ShowTooltip(self, label, blurb)
                return
            end
            local on, total = Model.GroupCount(key)
            Kit.ShowTooltip(self, label, format("%s\n%s", blurb, format(L.SETTINGS_GROUP_COUNT, on, total)))
        end)
        tab:SetScript("OnLeave", Kit.HideTooltip)
        tabs[key] = tab
    end
    tabRow:SetWidth(max(tabsWidth, 1))
    local function scrollTabs(to)
        tabScroll:SetHorizontalScroll(min(max(to, 0), max(tabsWidth - tabRoom, 0)))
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
    listScroll:SetPoint("TOPLEFT", 7, -(BODY_TOP + 4))
    listScroll:SetPoint("BOTTOMLEFT", 7, 26)
    listScroll:SetWidth(form.list)
    local listContent = CreateFrame("Frame", nil, listScroll)
    listContent:SetSize(form.list, 1)
    listScroll:SetScrollChild(listContent)
    local edge = frame:CreateTexture(nil, "ARTWORK")
    edge:SetColorTexture(gold.r, gold.g, gold.b, 0.25)
    edge:SetWidth(1)
    edge:SetPoint("TOPLEFT", paneLeft - 10, -(BODY_TOP + 6))
    edge:SetPoint("BOTTOMLEFT", paneLeft - 10, 14)

    -- "Profile: Raid" under the list while there is more than one profile, so the player knows
    -- which one the checkboxes change.
    local profile = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    profile:SetPoint("BOTTOMLEFT", 9, 9)
    profile:SetWidth(form.list)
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
    head:SetPoint("TOPLEFT", paneLeft, -(BODY_TOP + 2))
    head:SetSize(paneWidth, HEAD)
    local pane = Kit.NewScroll(frame)
    pane:SetPoint("TOPLEFT", paneLeft, -(BODY_TOP + HEAD + 6))
    pane:SetPoint("BOTTOMRIGHT", -paneRight, 8)
    local content = CreateFrame("Frame", nil, pane)
    content:SetSize(paneWidth, 1)
    pane:SetScrollChild(content)
    -- Keeps the shown module's preview at the top of the pane once the page scrolls past it, so it
    -- stays in view beside the options it shows.
    pane:HookScript("OnVerticalScroll", function()
        local view = selected and views[selected]
        if view and view.shelf then
            view.shelf.Place()
        end
    end)

    -- Scrolls the page to a part's band, or an option's row, and lights it for a moment.
    local function goTo(key)
        local view = selected and views[selected]
        if view and key then
            S.goToOption(view, key)
        end
    end

    -- The head: one for the page, drawn again for whichever module shows.
    local headBox = newCheckbox(head, 26, function(checked)
        if selected then
            S.setEnabled(selected, checked)
        end
    end)
    headBox:SetPoint("TOPLEFT", 0, 0)
    local headLock = S.newLock(head, headBox, 26)
    headBox:HookScript("OnEnter", function(self)
        local module = selected and ns.modules[selected]
        if module and module.locked then
            Kit.ShowTooltip(self, module.title or selected, module.lockedText or L.SETTINGS_LOCKED)
        end
    end)
    headBox:HookScript("OnLeave", Kit.HideTooltip)
    local headTitle = head:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    headTitle:SetPoint("LEFT", headBox, "RIGHT", 4, 0)
    headTitle:SetJustifyH("LEFT")
    headTitle:SetWordWrap(false)
    local headCount = head:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    local headStar = newStar(head, function() return selected end)
    headStar:SetPoint("RIGHT", head, "TOPRIGHT", -4, -13)
    headCount:SetPoint("RIGHT", headStar, "LEFT", -6, 0)
    local headNew = S.newLabel(head, headTitle, paneWidth - 34 - 110)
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
    defaults:SetPoint("BOTTOMRIGHT", 0, 2)
    -- The panel has no room for a rail of part names, so a dropdown scrolls to one.
    local onThisPage = Kit.NewMenuDropdown(head, 150, function(_, root)
        local module = selected and ns.modules[selected]
        for _, part in ipairs(module and Model.Parts(module) or {}) do
            root:CreateButton(part.name, function()
                goTo(part.key)
            end)
        end
    end)
    if onThisPage then
        onThisPage:SetPoint("RIGHT", defaults, "LEFT", -8, 0)
        if onThisPage.SetDefaultText then
            onThisPage:SetDefaultText(L.SETTINGS_ON_THIS_PAGE)
        end
    end
    local openPage = newButton(head, L.SETTINGS_OPEN_PAGE, 110, function()
        if selected then
            page.OpenTool(selected)
        end
    end)
    openPage:SetPoint("BOTTOMLEFT", 0, 2)

    -- Where there's room (our window), the part names are a rail beside the page in the
    -- dropdown's place: a click scrolls to the part's band, and one that's off is gray.
    local drawRail
    if form.rail then
        if onThisPage then
            onThisPage:Hide()
        end
        local rail = CreateFrame("Frame", nil, head)
        rail:SetPoint("TOPLEFT", head, "TOPRIGHT", 16, -4)
        rail:SetSize(form.rail, 20)
        local railTitle = rail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        railTitle:SetPoint("TOPLEFT", 6, 0)
        railTitle:SetText(L.SETTINGS_ON_THIS_PAGE)
        local railRows = {}
        local function railRow(i)
            local row = railRows[i]
            if not row then
                row = CreateFrame("Button", nil, rail)
                row:SetSize(form.rail, form.part)
                row:SetPoint("TOPLEFT", 0, -(18 + (i - 1) * form.part))
                row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.text:SetPoint("LEFT", 6, 0)
                row.text:SetWidth(form.rail - 10)
                row.text:SetJustifyH("LEFT")
                row.text:SetWordWrap(false)
                local glow = row:CreateTexture(nil, "HIGHLIGHT")
                glow:SetAllPoints()
                glow:SetColorTexture(1, 1, 1, 0.06)
                row:SetScript("OnClick", function(self)
                    goTo(self.key)
                end)
                railRows[i] = row
            end
            return row
        end
        function drawRail(module)
            local parts = not module.locked and Model.Parts(module) or {}
            rail:SetShown(#parts > 0)
            for i, part in ipairs(parts) do
                local row = railRow(i)
                row.key = part.key
                row.text:SetText(part.name)
                if module.db.enabled and ns.PartOn(module, part.key) then
                    row.text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
                else
                    row.text:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
                end
                row:Show()
            end
            for i = #parts + 1, #railRows do
                railRows[i]:Hide()
            end
        end
    end

    function drawHead()
        local module = selected and ns.modules[selected]
        head:SetShown(module ~= nil and not searching and not tool and group ~= HOME)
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
        headNew(Model.ModuleNew(selected))
        headStar.paint()
        local on, total = Model.PartCount(module)
        headCount:SetText(total and format(L.SETTINGS_PARTS_ON, on, total) or "")
        if drawRail then
            drawRail(module)
        elseif onThisPage then
            onThisPage:SetShown(total ~= nil and not locked)
        end
        defaults:SetEnabled(not locked)
        local own = Model.Pages(module)[1]
        own = own and not own.part and own or nil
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
        text:SetWidth(paneWidth - 12)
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
        row:SetSize(paneWidth, height + 4)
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
    local function addNotices(view, module)
        local name = module.name
        for _, notice in ipairs(Model.Notices(module)) do
            local target = notice.goTo and not notice.button
                and Model.Option(ns.modules[notice.goTo.module], notice.goTo.key)
            if target then
                S.addGrayRow(view, notice.text, notice.shown, format(L.SETTINGS_CONFLICT_GO, target.name),
                    function()
                        page.Open(Model.Resolve(notice.goTo.module, notice.goTo.key))
                    end, notice.description)
            else
                S.addGrayRow(view, notice.text, notice.shown, notice.button, function()
                    notice.fn()
                    ns.RefreshSetting(name)
                    -- A CVar can change a moment later (ns.CVars waits out combat).
                    if C_Timer then
                        C_Timer.After(0.2, function() ns.RefreshSetting(name) end)
                    end
                end, notice.description)
            end
        end
    end

    -- A part's band: a faint line, its checkbox and name (a dropdown part's name, and its
    -- dropdown in the control column), and how many options are under it.
    local function addBand(view, module, row)
        local part, option = row.part, row.part.option
        local band = CreateFrame("Frame", nil, view)
        band:SetSize(paneWidth, 32)
        band:EnableMouse(true)
        local line = band:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(gold.r, gold.g, gold.b, 0.2)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", 0, 0)
        line:SetPoint("TOPRIGHT", 0, 0)
        local function on()
            return ns.OptionOn(module, option)
        end
        local title = band:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        title:SetJustifyH("LEFT")
        title:SetWordWrap(false)
        title:SetText(part.name)
        local count = band:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        local star = newStar(band, function() return module.name, part.key end)
        star:SetPoint("RIGHT", -(S.RESET_SIZE + 6), -2)
        count:SetPoint("RIGHT", star, "LEFT", -6, 0)
        local box, dropdown
        local room = paneWidth - 34 - 110 - STAR - 6
        if part.dropdown then
            title:SetPoint("LEFT", 4, -2)
            room = view.controlLeft - 12
            -- Short of the star at the band's right.
            dropdown = S.newDropdown(band, module, option, min(160, form.control - 16 - STAR - 6))
            if dropdown then
                dropdown:SetPoint("LEFT", view.controlLeft + 6, -2)
            end
        else
            box = newCheckbox(band, 26, function(checked) S.setOption(module, option, checked) end)
            box:SetPoint("LEFT", 0, -2)
            title:SetPoint("LEFT", box, "RIGHT", 4, 0)
            if row.count > 0 then
                count:SetText(format(ns.Text.Plural(L.SETTINGS_OPTION_COUNT, row.count), row.count))
            end
        end
        local mark = S.newMark(band, title, room, function() return Model.PartNew(module, part.key) end)
        S.addResetButton(view, band, module, option, nil, on)
        Kit.AddTooltip(band, part.name, S.optionDescription(option), box or dropdown)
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
                title:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
            else
                title:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
            end
            mark()
            star.paint()
        end
        addEntry(view, band, nil, 14)
        view.optionRows[part.key] = S.addFound(view, band)
    end

    -- The module on the right: its description, notices, and preview, then its rows as the model
    -- gives them.
    local function buildView(name)
        local module = ns.modules[name]
        local view = Kit.NewView(content, paneWidth)
        view:SetPoint("TOPLEFT")
        view.controlLeft = paneWidth - form.control - S.RESET_SIZE
        view.scroll, view.scrollContent = pane, content
        view.top = 2
        addDescription(view, module)
        addNotices(view, module)
        -- A sample of what the module changes, drawn by its own code (Lib/Previews.lua).
        if ns.Previews.Has(module) and not module.locked then
            local shelf = ns.Previews.NewShelf(view, module, paneWidth)
            addEntry(view, shelf, nil, 10)
            view.shelf = shelf
            -- A live preview grows and shrinks to what it shows: the rows under it move with it.
            function shelf.OnResize()
                if views[selected] == view then
                    layoutStack(view)
                    content:SetHeight(view:GetHeight())
                end
            end
            view.updates[#view.updates + 1] = shelf.Refresh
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
        for _, row in ipairs(Model.Rows(module)) do
            local kind = row.kind
            local indent = row.partKey and BAND_INDENT or 0
            -- A part's rows grey out with it.
            local live = on
            if row.partKey then
                live = function()
                    return on() and ns.PartOn(module, row.partKey)
                end
            end
            if kind == "header" then
                S.addLine(view, row.small and "GameFontHighlight" or "GameFontHighlightLarge", row.text,
                    row.small and 8 or nil, indent)
            elseif kind == "band" then
                addBand(view, module, row)
            elseif kind == "option" then
                S.addOptionRow(view, module, row.option, byKey, done, nil, indent)
            elseif kind == "conflict" then
                local to = row.otherModule or name
                S.addGrayRow(view, row.conflict.text, function()
                    return Model.ConflictShown(module, row)
                end, not row.beside and format(L.SETTINGS_CONFLICT_GO, row.other.name) or nil, function()
                    page.Open(Model.Resolve(to, row.conflict.key))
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
        end
        S.bind(name, view.Refresh)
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

    -- A module's row: its checkbox, its name (white while it's on, gray while off, red while it
    -- can't work), a gold dot while something of it differs from the profile's base, NEW while
    -- something in it is, and its parts on of its parts. Clicking it shows the module.
    local function newModuleRow(stack, name)
        local module = ns.modules[name]
        local row = Kit.NewListButton(stack, function() return selected == name end)
        row:SetHeight(form.row)
        local box = S.newModuleCheck(row, name, form.row)
        box:SetPoint("LEFT", 0, 0)
        -- The checkbox takes the mouse from the row, so it keeps the row's highlight.
        box:HookScript("OnEnter", function() Kit.Hover(row, true) end)
        box:HookScript("OnLeave", function() Kit.Hover(row, false) end)
        local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("LEFT", box, "RIGHT", 2, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(module.title or name)
        local count = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        count:SetPoint("RIGHT", -4, 0)
        local dot = row:CreateTexture(nil, "OVERLAY")
        dot:SetSize(7, 7)
        dot:SetColorTexture(gold.r, gold.g, gold.b, 1)
        if row.CreateMaskTexture then
            local mask = row:CreateMaskTexture()
            mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetAllPoints(dot)
            dot:AddMaskTexture(mask)
        end
        local room = form.list - form.row - 2 - 46 -- the dot's and the count's
        local mark = S.newMark(row, text, room, function() return Model.IsNew(name) end)
        addCutTooltip(row, text, module.title or name)
        S.bind(name, function()
            text:SetTextColor(moduleColor(module))
            local on, total = Model.PartCount(module)
            count:SetText(total and format("%d/%d", on, total) or "")
            local reach = mark()
            dot:ClearAllPoints()
            dot:SetPoint("LEFT", text, "LEFT", min(ns.Text.Width(text), text:GetWidth()) + reach + 5, 0)
            dot:SetShown(Model.Changed(module))
        end)
        row:SetScript("OnClick", function()
            if selected ~= name then
                choose(name)
            end
        end)
        return row
    end

    -- A part's row under its module: its checkbox and name. Clicking it scrolls the page to its
    -- band.
    local function newPartRow(stack, name, part)
        local module = ns.modules[name]
        local row = Kit.NewListButton(stack, function() return false end)
        row:SetHeight(form.part)
        local indent = 14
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
            goTo(part.key)
        end)
        return row
    end

    -- A group's list, made the first time its tab opens: each module, with its parts under it
    -- while it's the one picked.
    local function listOf(key)
        local stack = lists[key]
        if stack then
            return stack
        end
        stack = Kit.NewStack(listContent, form.list, 1)
        stack:SetPoint("TOPLEFT")
        stack.bottom = 8
        for _, name in ipairs(Model.Modules(key)) do
            rows[name] = newModuleRow(stack, name)
            addEntry(stack, rows[name], nil, 2)
            for _, part in ipairs(Model.Parts(ns.modules[name])) do
                addEntry(stack, newPartRow(stack, name, part), function() return selected == name end)
            end
        end
        lists[key] = stack
        return stack
    end

    -- Search -----------------------------------------------------------------------------------
    -- What a search finds, in the page's place: a list of places (newPlaces), so a module or a
    -- part can be turned on and an option set right there. The chips over it narrow it to a
    -- state. It's drawn a moment after the last key, so typing a word draws its results once.
    local found = newPlaces(content, paneWidth)
    found.view:SetPoint("TOPLEFT")
    found.view:Hide()
    local state -- the state the search is narrowed to (one of STATES), nil for any
    local chipRow = CreateFrame("Frame", nil, frame)
    chipRow:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 2)
    chipRow:SetSize(paneWidth, 20)
    chipRow:Hide()
    local chips, drawResults = {}, nil
    local chipLeft = 0
    for _, entry in ipairs(STATES) do
        local key, label = entry[1], entry[2]
        local chip = CreateFrame("Button", nil, chipRow)
        local text = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("CENTER")
        text:SetText(label)
        chip:SetSize(ns.Text.Width(text) + 14, 20)
        chip:SetPoint("LEFT", chipLeft, 0)
        chipLeft = chipLeft + chip:GetWidth() + 2
        local line = chip:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(gold.r, gold.g, gold.b, 1)
        line:SetHeight(1)
        line:SetPoint("BOTTOMLEFT", 4, 0)
        line:SetPoint("BOTTOMRIGHT", -4, 0)
        local glow = chip:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        function chip.paint()
            local on = (state or "all") == key
            line:SetShown(on)
            if on then
                text:SetTextColor(gold:GetRGB())
            else
                text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
            end
        end
        chip:SetScript("OnClick", function()
            state = key ~= "all" and key or nil
            pane:SetVerticalScroll(0)
            drawResults()
        end)
        chips[#chips + 1] = chip
    end

    function drawResults()
        local list = searching and Model.Search(searching, state) or {}
        local text
        if #list == 0 then
            text = format(L.SETTINGS_NO_MATCH, searching or "")
        elseif #list > MAX_RESULTS then
            text = format(L.SETTINGS_MORE_RESULTS, #list - MAX_RESULTS)
        end
        found.Set(list, MAX_RESULTS, text)
        resultsTitle:SetText(format("%s (%d)", _G.SEARCH or "", #list))
        content:SetHeight(found.view:GetHeight())
        for _, chip in ipairs(chips) do
            chip.paint()
        end
    end
    local settle = ns.Frames.Coalesce(function()
        if searching then
            drawResults()
        end
    end, 0.2)

    -- Home -------------------------------------------------------------------------------------
    -- The first tab, in the list's and the page's place: blocks that fold, each a header (a click
    -- folds it) over its rows. You Changed and New Since list places (newPlaces) as they were when
    -- Home was opened, so a row stays to be changed back after its undo.
    local homeWidth = width - 7 - 28 - 16
    local homeScroll = Kit.NewScroll(frame, true)
    homeScroll:SetPoint("TOPLEFT", 7, -(BODY_TOP + 4))
    homeScroll:SetPoint("BOTTOMRIGHT", -28, 8)
    homeScroll:Hide()
    local home = Kit.NewStack(homeScroll, homeWidth, 6)
    home.bottom = 12
    homeScroll:SetScrollChild(home)
    local blocks, drawHome = {}, nil
    local newOpen = false -- New Since is open this time: something is new
    local function isOpen(key)
        local saved = ns.db.settingsHome
        if type(saved) == "table" and saved[key] ~= nil then
            return saved[key]
        end
        return key == "changed" or key == "browse" or key == "favorites" or (key == "new" and newOpen)
    end
    local function addBlock(key, body)
        local header = Kit.NewListButton(home, function() return false end)
        header:SetHeight(26)
        local fold = header:CreateTexture(nil, "ARTWORK")
        fold:SetSize(14, 14)
        fold:SetPoint("LEFT", 4, 0)
        local block = { body = body }
        block.title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        block.title:SetPoint("LEFT", fold, "RIGHT", 6, 0)
        block.summary = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        block.summary:SetPoint("RIGHT", -6, 0)
        header:SetScript("OnClick", function()
            if type(ns.db.settingsHome) ~= "table" then
                ns.db.settingsHome = {}
            end
            ns.db.settingsHome[key] = not isOpen(key)
            drawHome()
        end)
        function block.paint()
            fold:SetTexture(isOpen(key) and MINUS or PLUS)
        end
        addEntry(home, header, nil, 8)
        addEntry(home, body, function() return isOpen(key) end, 2)
        block.header = header
        blocks[key] = block
        return block
    end

    -- You Changed: everything that isn't at the profile's base, each with its control and undo.
    local changedPlaces = newPlaces(home, homeWidth)
    local changedList, newList, favoriteList, showAll = {}, {}, {}, false
    local changed = addBlock("changed", changedPlaces.view)
    local function snapshot()
        changedList, newList, showAll = Model.ChangedList(), {}, false
        favoriteList = Model.Favorites()
        for _, result in ipairs(Model.Search(nil, "new")) do
            if result.kind ~= "option" then
                newList[#newList + 1] = result
            end
        end
    end
    local undoAll = newButton(changed.header, L.HOME_UNDO_ALL, 90, function()
        ns.Confirm("HOME_UNDO_ALL", L.HOME_UNDO_ALL_ASK, function()
            Model.UndoAll()
            snapshot()
            S.refreshAll()
        end)
    end)
    undoAll:SetPoint("RIGHT", -4, 0)

    -- Browse the Nine Groups: a row each, which opens its tab.
    local browse = Kit.NewStack(home, homeWidth, 1)
    local browseRows = {}
    for _, entry in ipairs(Kit.GROUPS) do
        local key = entry[1]
        local row = Kit.NewListButton(browse, function() return false end)
        row:SetHeight(form.row)
        local name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        name:SetPoint("LEFT", 24, 0)
        name:SetText(entry[2])
        local blurb = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        blurb:SetPoint("LEFT", 140, 0)
        blurb:SetWidth(homeWidth - 140 - 90)
        blurb:SetJustifyH("LEFT")
        blurb:SetWordWrap(false)
        blurb:SetText(entry[3])
        row.count = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        row.count:SetPoint("RIGHT", -6, 0)
        row:SetScript("OnClick", function()
            setGroup(key)
        end)
        browseRows[key] = row
        addEntry(browse, row)
    end
    layoutStack(browse)
    addBlock("browse", browse).title:SetText(L.HOME_BROWSE)

    -- New Since the last release: the modules and parts with something marked NEW.
    local newPlaces_ = newPlaces(home, homeWidth)
    local newBlock = addBlock("new", newPlaces_.view)
    -- Tour What's New: every NEW mark in turn, each on its own page (the bar under the page).
    local tourButton = newButton(newBlock.header, L.HOME_TOUR, 10, function()
        tour = { stops = Model.Tour(), at = 0 }
        tourNext()
    end)
    tourButton:SetWidth(max(110, ns.Text.Width(tourButton:GetFontString()) + 24))
    tourButton:SetPoint("RIGHT", -4, 0)

    -- Favorites: the modules and parts the player starred, each with its checkbox and its star, as
    -- they were when Home was opened, so one whose star was clicked off stays to be starred again.
    local favoritePlaces = newPlaces(home, homeWidth, true)
    local favoriteBlock = addBlock("favorites", favoritePlaces.view)
    favoriteBlock.summary:SetWidth(homeWidth - 240)
    favoriteBlock.summary:SetJustifyH("RIGHT")
    favoriteBlock.summary:SetWordWrap(false)

    -- Profile and Presets: the profile in use, and the ways to the Defaults popup and Profiles.
    local profileBody = CreateFrame("Frame", nil, home)
    profileBody:SetSize(homeWidth, 62)
    local profileLabel = profileBody:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    profileLabel:SetPoint("TOPLEFT", 24, -8)
    profileLabel:SetText(L.HOME_PROFILE_LABEL)
    local profileDropdown = Kit.NewDropdown(profileBody, 200, function()
        local list = {}
        for i, id in ipairs(ns.Profiles.List()) do
            list[i] = { id, ns.Profiles.Name(id) }
        end
        return list
    end, ns.Profiles.Current, ns.Profiles.SwitchAndSay)
    if profileDropdown then
        profileDropdown:SetPoint("TOPLEFT", 140, -2)
    end
    local homeDefaults = newButton(profileBody, SETTINGS_DEFAULTS or L.HOME_DEFAULTS, 110, S.askDefaults)
    homeDefaults:SetPoint("TOPLEFT", 140, -34)
    local homeProfiles = newButton(profileBody, L.PROFILES, 110, function() S.openProfiles() end)
    homeProfiles:SetPoint("LEFT", homeDefaults, "RIGHT", 8, 0)
    -- The way to the other of the two places this page is drawn, which /fpp opens from then on.
    local toWindow = not form.window
    local homeHost = newButton(profileBody, toWindow and L.SETTINGS_OPEN_WINDOW or L.SETTINGS_OPEN_PANEL, 10,
        function() S.switchHost(toWindow) end)
    homeHost:SetWidth(max(110, ns.Text.Width(homeHost:GetFontString()) + 24))
    homeHost:SetPoint("LEFT", homeProfiles, "RIGHT", 8, 0)
    Kit.AddTooltip(homeHost, toWindow and L.SETTINGS_OPEN_WINDOW or L.SETTINGS_OPEN_PANEL,
        toWindow and L.SETTINGS_OPEN_WINDOW_DESC or L.SETTINGS_OPEN_PANEL_DESC)
    addBlock("profile", profileBody).title:SetText(L.HOME_PROFILE)

    function drawHome()
        local count = #Model.ChangedList()
        changed.title:SetText(format(L.HOME_CHANGED, count))
        undoAll:SetEnabled(count > 0)
        local cap = showAll and #changedList or HOME_ROWS
        local text, click
        if #changedList == 0 then
            text = L.HOME_CHANGED_NONE
        elseif #changedList > cap then
            text = format(L.SETTINGS_MORE_RESULTS, #changedList - cap)
            click = function()
                showAll = true
                drawHome()
            end
        end
        changedPlaces.Set(changedList, cap, text, click)
        local on, total = 0, 0
        for _, entry in ipairs(Kit.GROUPS) do
            local groupOn, groupTotal = Model.GroupCount(entry[1])
            browseRows[entry[1]].count:SetText(format(L.SETTINGS_PARTS_ON, groupOn, groupTotal))
            on, total = on + groupOn, total + groupTotal
        end
        blocks.browse.summary:SetText(format(L.HOME_BROWSE_COUNT, on, total))
        blocks.new.title:SetText(format(L.HOME_NEW, Model.LastRelease(), #newList))
        newPlaces_.Set(newList, nil, #newList == 0 and L.HOME_NEW_NONE or nil)
        tourButton:SetEnabled(#Model.Tour() > 0)
        local starred, names = Model.Favorites(), {}
        for i, result in ipairs(starred) do
            names[i] = result.title
        end
        favoriteBlock.title:SetText(format(L.HOME_FAVORITES, #starred))
        favoriteBlock.summary:SetText(concat(names, ", "))
        favoritePlaces.Set(favoriteList, nil, #favoriteList == 0 and L.HOME_FAVORITES_NONE or nil)
        local Profiles = ns.Profiles
        local id = Profiles.Current()
        local preset = Profiles.Preset(id)
        blocks.profile.summary:SetText(format(L.HOME_PROFILE_SUMMARY, Profiles.Name(id) or "",
            preset and ns.Presets.Title(preset) or L.DEFAULTS_RECOMMENDED))
        if profileDropdown then
            profileDropdown:GenerateMenu()
        end
        for _, block in pairs(blocks) do
            block.paint()
        end
        layoutStack(home)
    end

    -- Another profile has its own changes and Favorites: Home lists them afresh.
    ns.Profiles.OnChanged(function()
        if group == HOME then
            snapshot()
            if homeScroll:IsShown() then
                drawHome()
            end
        end
    end)

    -- The tour ---------------------------------------------------------------------------------
    -- A walk over what's marked NEW (Model.Tour), started from Home: each stop is the real page,
    -- opened at the module, part, or option, with a bar under it that says where the tour is and
    -- has Next and Done. A tab or a search ends it; the list doesn't, so a look around can go on.
    local TOUR_BAR = 28
    local tourBar = CreateFrame("Frame", nil, frame)
    tourBar:SetPoint("BOTTOMLEFT", paneLeft, 6)
    tourBar:SetPoint("BOTTOMRIGHT", -28, 6)
    tourBar:SetHeight(TOUR_BAR - 4)
    tourBar:Hide()
    local tourLine = tourBar:CreateTexture(nil, "ARTWORK")
    tourLine:SetColorTexture(gold.r, gold.g, gold.b, 0.25)
    tourLine:SetHeight(1)
    tourLine:SetPoint("TOPLEFT", 0, 3)
    tourLine:SetPoint("TOPRIGHT", 0, 3)
    local tourDone = newButton(tourBar, _G.DONE or "", 70, function()
        tour = nil
        arrange()
    end)
    tourDone:SetPoint("RIGHT", 0, 0)
    local tourNextButton = newButton(tourBar, _G.NEXT or "", 70, function()
        tourNext()
    end)
    tourNextButton:SetPoint("RIGHT", tourDone, "LEFT", -6, 0)
    local tourText = tourBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tourText:SetPoint("LEFT", 4, 0)
    tourText:SetPoint("RIGHT", tourNextButton, "LEFT", -8, 0)
    tourText:SetJustifyH("LEFT")
    tourText:SetWordWrap(false)

    -- Opens the tour's next stop. A stop whose module has gone from the page since is passed by.
    function tourNext()
        local running = tour
        while running and running.at < #running.stops do
            running.at = running.at + 1
            local stop = running.stops[running.at]
            local module = ns.modules[stop.name]
            if module and Model.Listed(module) then
                page.Open(stop.name, stop.partKey, stop.key)
                return
            end
        end
        tour = nil
        arrange()
    end

    -- The bar as the tour stands, and the page's room over it.
    local function drawTour(shown)
        tourBar:SetShown(shown)
        pane:SetPoint("BOTTOMRIGHT", -paneRight, shown and 8 + TOUR_BAR or 8)
        if shown then
            local stop = tour.stops[tour.at]
            tourText:SetText(format(L.HOME_TOUR_STOP, tour.at, #tour.stops, stop.title))
            tourNextButton:SetEnabled(tour.at < #tour.stops)
        end
    end

    -- Tool pages ---------------------------------------------------------------------------------
    -- A page a module or a part draws itself (`BuildPage`), in the whole page under the tabs, made
    -- the first time it's opened: Back at its top left, over the title it draws for itself.
    local function toolFrame(entry)
        local made = tools[entry.owner]
        if made then
            return made
        end
        local holder = CreateFrame("Frame", nil, frame)
        holder:SetPoint("TOPLEFT", 0, -BODY_TOP)
        holder:SetPoint("BOTTOMRIGHT", 0, 0)
        holder:Hide()
        local inner = toolPages[entry.owner]
        if not inner then
            inner = S.canvasFrame(function(self)
                entry.owner:BuildPage(self)
            end)
            toolPages[entry.owner] = inner
        end
        local back = newButton(holder, L.SETTINGS_BACK, 70, function()
            tool = nil
            arrange()
        end)
        back:SetPoint("TOPLEFT", 7, -2)
        ---Takes the page's frame into this holder (the other Settings page may have had it).
        function holder.Take()
            if inner:GetParent() == holder then
                inner:Show()
                return
            elseif not frame:IsVisible() then
                return -- the page that's on screen keeps it
            end
            local size = S.panelSize
            inner:Hide() -- so showing it draws it, the first time
            inner:SetParent(holder)
            inner:ClearAllPoints()
            inner:SetPoint("TOPLEFT", 0, -BACK_ROOM)
            inner:SetSize(size and size.width or TOOL_WIDTH,
                (size and size.height or TOOL_HEIGHT) - BODY_TOP - BACK_ROOM)
            inner:Show()
        end
        tools[entry.owner] = holder
        return holder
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

    -- Shows what the page is on: a tool page, a search's results, or the list and the module.
    function arrange()
        -- A tool page of something since turned off closes.
        if tool and not Model.PageOpen(ns.modules[tool.name], tool.part) then
            tool = nil
        end
        for _, holder in pairs(tools) do
            holder:Hide()
        end
        local plain = not tool
        local atHome = plain and group == HOME and not searching
        local split = plain and not atHome -- the list and the page beside it
        listScroll:SetShown(split)
        edge:SetShown(split)
        pane:SetShown(split)
        homeScroll:SetShown(atHome)
        profile:SetAlpha(split and 1 or 0)
        listScroll:SetAlpha(searching and 0.4 or 1)
        drawTour(tour ~= nil and tour.at > 0 and split and not searching)
        resultsTitle:SetShown(plain and searching ~= nil)
        chipRow:SetShown(plain and searching ~= nil)
        for _, tab in pairs(tabs) do
            tab.paint()
        end
        drawHead()
        if tool then
            local holder = toolFrame(tool)
            holder:Show()
            holder.Take()
            look(nil)
            return
        elseif atHome then
            drawHome()
            look(nil)
            return
        end
        -- A search from Home has the list of the group last open behind it.
        for key, stack in pairs(lists) do
            stack:SetShown(key == listGroup)
        end
        local stack = listOf(listGroup)
        stack:Show()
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
        local tab = tabs[key]
        if tab.left < tabScroll:GetHorizontalScroll() then
            scrollTabs(tab.left)
        elseif tab.left + tab:GetWidth() > tabScroll:GetHorizontalScroll() + tabRoom then
            scrollTabs(tab.left + tab:GetWidth() - tabRoom)
        end
        if key == HOME then
            snapshot()
            homeScroll:SetVerticalScroll(0)
            arrange()
            return
        end
        listGroup = key
        listOf(key)
        listScroll:SetVerticalScroll(0)
        choose(name or lastIn[key] or Model.Modules(key)[1])
    end

    local function searchFor(text)
        searching = text ~= "" and text or nil
        if searching then
            tool, tour = nil, nil
            pane:SetVerticalScroll(0)
            settle()
        end
        arrange()
    end
    search = Kit.AddSearchBox(frame, nil, _G.SEARCH or "", searchFor)
    if search then
        search:ClearAllPoints()
        search:SetPoint("TOPRIGHT", -30, -(TAB_TOP + 2))
        search:SetWidth(form.search)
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
        if search and searching then
            search:SetText("")
        end
        searching, tool = nil, nil
        setGroup(Kit.GroupOf(module), name)
        goTo(key or partKey)
    end

    ---Shows a module's tool page, or its part's, while that is on; its module otherwise.
    ---@param name string
    ---@param partKey? string
    function page.OpenTool(name, partKey)
        local module = name and ns.modules[name]
        if not (module and Model.Listed(module)) then
            return
        end
        for _, entry in ipairs(Model.Pages(module)) do
            if entry.part == partKey and Model.PageOpen(module, partKey) then
                searching = nil
                tool = { name = name, part = partKey, owner = entry.owner }
                arrange()
                return
            end
        end
    end

    ---Lays the page out again, after a module changed or something a row shows by did.
    function page.Relayout()
        drawProfile()
        arrange()
    end

    -- Opens on Home the first time, and whenever something is new, with New Since open; else
    -- where the player last was.
    local last = ns.db.settingsModule
    local module = last and ns.modules[last]
    newOpen = Model.FirstNew() ~= nil
    if newOpen or not Kit.GROUP_NAMES[ns.db.settingsGroup] then
        setGroup(HOME)
    elseif module and Model.Listed(module) then
        setGroup(Kit.GroupOf(module), last)
    else
        setGroup(ns.db.settingsGroup)
    end
    drawProfile()
    -- After /fpp or a preset changed things while the page was closed, and for notices.
    frame:HookScript("OnShow", function()
        if group == HOME then
            snapshot()
        end
        S.refreshAll()
    end)
    frame:HookScript("OnHide", function()
        look(nil)
    end)
    S.followCVars(frame)
    return page
end
