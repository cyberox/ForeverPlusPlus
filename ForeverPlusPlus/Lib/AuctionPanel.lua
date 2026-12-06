-- Auction Panel: the one narrow panel at the auction house's right edge that our auction house
-- modules share (Quick Post, Recipe Shopping). Each module adds a view while it's on, and the panel
-- shows one at a time: with more than one, a tab for each hangs under the panel as the auction
-- house's own Buy, Sell, and Auctions tabs hang under it. Two panels side by side would run off a
-- smaller screen. A module never knows which other views there are.
--
-- The panel's close button leaves a button under the auction house's right corner, in line with
-- its tabs, to bring it back (not inside the window: the Auctions tab's Cancel Auction button has
-- the bottom right corner). It stays closed until that button or a reload.
--
-- The layout every view shares is here too, so the views line up: a top row as tall as a list
-- row with a two-line summary set in from the border and a button in the rows' button column, the
-- list in Blizzard's sunken box with its scroll bar inside the border, and a bottom row clear of
-- the border.
local _, ns = ...

local _G, ipairs, format, max, sort, tremove, pcall = _G, ipairs, string.format, math.max, table.sort,
    table.remove, pcall
local CreateFrame = CreateFrame

local AuctionPanel = {}
ns.AuctionPanel = AuctionPanel

local ADDON = "Blizzard_AuctionHouseUI"

AuctionPanel.WIDTH = 280
AuctionPanel.ROW_HEIGHT = 38
AuctionPanel.BUTTON_WIDTH = 72 -- the rows' buttons and the top row's, one column: wide enough for each language
AuctionPanel.TOP = 28 -- the title bar's height and a little air: the top row starts under it
local SUMMARY_LEFT = 18 -- the top row's text, set in from the border as Blizzard's panels set theirs
local SUMMARY_MIDDLE = -AuctionPanel.TOP - AuctionPanel.ROW_HEIGHT / 2 -- the top row's middle
local SUMMARY_GAP = 4 -- between the top row's two lines
-- The padding and least width the auction house's own tabs are sized with
-- (Blizzard_AuctionHouseTab.lua, `forever` branch). Not their -15 px gap: PanelTabButtonTemplate's
-- art reaches 8 px past a tab's right edge and 3 px before its left, so at -15 the second tab drew
-- over the first (seen in game). At 4 only the end caps' slanted, mostly clear corners touch.
local TAB_GAP = 4
local TAB_PADDING = 20
local TAB_MIN_WIDTH = 70

local views = {} -- the views added, in order
local panel -- the shell, once built
local reopen -- the button under the auction house that brings a closed panel back
local selected -- the view the panel shows
local open = false -- the auction house is open
local closed = false -- the player closed the panel
local hooked = false

local function frame()
    return _G.AuctionHouseFrame
end

local function byOrder(a, b)
    if (a.order or 0) ~= (b.order or 0) then
        return (a.order or 0) < (b.order or 0)
    end
    return a.name < b.name
end

local function indexOf(view)
    for i, v in ipairs(views) do
        if v == view then
            return i
        end
    end
    return nil
end

---Whether the panel shows this view now.
---@param view table
---@return boolean
function AuctionPanel.Shows(view)
    return open and panel ~= nil and selected == view and panel:IsShown() and not closed or false
end

---Writes a view's title in a panel's title bar, after the addon's name in gray.
---@param shell table the panel, or a sample of it (NewShell)
---@param title string
function AuctionPanel.SetTitle(shell, title)
    local gray = ns.Colors.GRAY
    local text = format(ns.L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title .. "|r", title)
    if shell.SetTitle then
        shell:SetTitle(text)
    elseif shell.TitleText then
        shell.TitleText:SetText(text)
    end
end

local layout

local function selectView(view)
    if selected == view then
        return
    end
    selected = view
    layout()
end

-- A tab of Blizzard's under the panel, or a plain button where the template is missing.
local function newTab(view)
    local ok, tab = pcall(CreateFrame, "Button", nil, panel, "PanelTabButtonTemplate")
    if not (ok and tab) then
        tab = ns.Frames.Button(panel, nil, 100)
    end
    tab:SetText(view.title)
    tab:SetScript("OnClick", function()
        selectView(view)
    end)
    return tab
end

local function setTabSelected(tab, on)
    if tab.LeftActive and _G.PanelTemplates_SelectTab and _G.PanelTemplates_DeselectTab then
        if on then
            _G.PanelTemplates_SelectTab(tab)
        else
            _G.PanelTemplates_DeselectTab(tab)
        end
        if _G.PanelTemplates_TabResize then
            _G.PanelTemplates_TabResize(tab, TAB_PADDING, nil, TAB_MIN_WIDTH)
        end
    else
        tab:SetEnabled(not on)
        AuctionPanel.FitButton(tab, tab:GetText() or "", TAB_MIN_WIDTH)
    end
end

-- Shows the panel or the reopen button, the selected view's content, and the tabs.
function layout()
    if not panel then
        return
    end
    if #views == 0 then
        panel:Hide()
        reopen:Hide()
        return
    end
    if not (selected and indexOf(selected)) then
        selected = views[1]
    end
    AuctionPanel.SetTitle(panel, selected.title)
    local previous
    for _, view in ipairs(views) do
        view.content:SetShown(view == selected)
        if #views > 1 then
            view.tab = view.tab or newTab(view)
            view.tab:ClearAllPoints()
            if previous then
                view.tab:SetPoint("LEFT", previous, "RIGHT", TAB_GAP, 0)
            else
                view.tab:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 12, -28)
            end
            setTabSelected(view.tab, view == selected)
            view.tab:Show()
            previous = view.tab
        elseif view.tab then
            view.tab:Hide()
        end
    end
    AuctionPanel.FitButton(reopen, ns.title, 100) -- the addon's name: it opens whichever view was showing
    panel:SetShown(open and not closed)
    reopen:SetShown(open and closed)
    if AuctionPanel.Shows(selected) and selected.refresh then
        selected.refresh()
    end
end

---The panel's frame, with no view in it: Blizzard's window border and title bar, `WIDTH` wide and
---hidden. The panel beside the auction house is one, and a view's sample on its Settings page
---another, which the caller sizes and places.
---@param parent table
---@return table
function AuctionPanel.NewShell(parent)
    local ok, made = pcall(CreateFrame, "Frame", nil, parent, "ButtonFrameTemplate")
    ---@type table
    local f = ok and made or CreateFrame("Frame", nil, parent, "BasicFrameTemplateWithInset")
    if _G.ButtonFrameTemplate_HidePortrait then
        _G.ButtonFrameTemplate_HidePortrait(f)
    end
    if f.Inset then
        f.Inset:Hide() -- each view has its own
    end
    f:EnableMouse(true)
    -- Our own frame: PanelTabButtonTemplate's OnShow sizes its tabs from these.
    f.tabPadding, f.minTabWidth = TAB_PADDING, TAB_MIN_WIDTH
    f:SetWidth(AuctionPanel.WIDTH)
    f:Hide()
    return f
end

local function build()
    local house = frame()
    if panel or not house then
        return
    end
    local f = AuctionPanel.NewShell(house)
    f:SetPoint("TOPLEFT", house, "TOPRIGHT", 0, 0)
    f:SetPoint("BOTTOMLEFT", house, "BOTTOMRIGHT", 0, 0)
    panel = f

    reopen = ns.Frames.Button(house, nil, 100, function()
        closed = false
        layout()
    end)
    reopen:SetPoint("TOPRIGHT", house, "BOTTOMRIGHT", -4, -2)
    reopen:Hide()
    if f.CloseButton then
        f.CloseButton:HookScript("OnClick", function()
            closed = true
            layout()
        end)
    end
end

local function content(view)
    if not view.content then
        local c = CreateFrame("Frame", nil, panel)
        c:SetAllPoints(panel)
        c:Hide()
        view.content = c
        view.build(c)
    end
    return view.content
end

-- Each view hears the auction house open and close once each way.
local opened = {} -- [view] = true while it's been told the house is open

local function openView(view)
    if not opened[view] then
        opened[view] = true
        if view.open then
            view.open()
        end
    end
end

local function closeView(view)
    if opened[view] then
        opened[view] = nil
        if view.close then
            view.close()
        end
    end
end

-- Our hooks on Blizzard's window can't be removed: with no view added they do nothing.
local function onShow()
    if #views == 0 then
        return
    end
    open = true
    for _, view in ipairs(views) do
        openView(view)
    end
    layout()
end

local function onHide()
    open = false
    for _, view in ipairs(views) do
        closeView(view)
    end
end

-- Built once Blizzard's window has loaded, and again for each view added after.
local function onLoaded()
    build()
    local house = frame()
    if not (panel and house) then
        return
    end
    if not hooked then
        hooked = true
        house:HookScript("OnShow", onShow)
        house:HookScript("OnHide", onHide)
    end
    for _, view in ipairs(views) do
        content(view)
    end
    if house:IsShown() then -- a view added with the auction house already open
        onShow()
    else
        layout()
    end
end

---Adds a module's view, from its OnEnable. `view` is `{ name, title, order?, build = fn(content),
---open = fn(), close = fn(), refresh = fn() }`: `build` lays out its content once (a frame over the
---whole panel), `open` and `close` follow the auction house opening and closing (and the view
---being added or removed while it's open), and `refresh` redraws it when it comes into sight.
---@param view table
function AuctionPanel.Add(view)
    if indexOf(view) then
        return
    end
    views[#views + 1] = view
    sort(views, byOrder)
    ns.AddOns.WhenLoaded(ADDON, onLoaded) -- at once when it has loaded
end

---Takes a module's view away, from its OnDisable.
---@param view table
function AuctionPanel.Remove(view)
    local index = indexOf(view)
    if not index then
        return
    end
    closeView(view)
    tremove(views, index)
    if view.content then
        view.content:Hide()
    end
    if view.tab then
        view.tab:Hide()
    end
    if selected == view then
        selected = nil
    end
    if #views == 0 then
        ns.AddOns.Cancel(ADDON, onLoaded)
        open = false
    end
    layout()
end

-- The shared layout ---------------------------------------------------------------------------

---A button of ours as wide as its text, never under `least`. Returns the width.
---@param button table
---@param text string
---@param least number
---@return number
function AuctionPanel.FitButton(button, text, least)
    button:SetText(text)
    local width = max(least, button:GetTextWidth() + 24)
    button:SetWidth(width)
    return width
end

---The top row's button, in the rows' button column, and its two-line summary beside it. Returns
---the button and `setSummary(first, second)`: one line in white, or two as a row reads, the first
---in the game's gold and the second in white under it, centered on the row. Two font strings,
---not one with line spacing: the game draws an inline texture in a spaced multi-line string too
---high, which put a total's coins above its digits.
---@param content table
---@param text string
---@param onClick function
---@return table button
---@return function setSummary
function AuctionPanel.TopRow(content, text, onClick)
    local ROW_HEIGHT = AuctionPanel.ROW_HEIGHT
    local button = ns.Frames.Button(content, text, AuctionPanel.BUTTON_WIDTH, onClick)
    button:SetPoint("TOPRIGHT", -32, -AuctionPanel.TOP - (ROW_HEIGHT - 22) / 2)
    button:SetMotionScriptsWhileDisabled(true)
    -- The first line (setSummary colors it); a long one wraps once.
    local summary = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", SUMMARY_LEFT, SUMMARY_MIDDLE)
    summary:SetPoint("RIGHT", button, "LEFT", -6, 0)
    summary:SetJustifyH("LEFT")
    summary:SetMaxLines(2)
    -- The second line in white, as a row's info.
    local info = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -SUMMARY_GAP)
    info:SetPoint("RIGHT", button, "LEFT", -6, 0)
    info:SetJustifyH("LEFT")
    info:SetWordWrap(false)
    local function setSummary(first, second)
        summary:SetTextColor((second and _G.NORMAL_FONT_COLOR or _G.HIGHLIGHT_FONT_COLOR):GetRGB())
        summary:SetText(first or "")
        info:SetText(second or "")
        -- Our own strings' heights, so a first line that wraps keeps the block centered.
        local height = summary:GetStringHeight()
        if second then
            height = height + SUMMARY_GAP + info:GetStringHeight()
        end
        summary:SetPoint("TOPLEFT", content, "TOPLEFT", SUMMARY_LEFT, SUMMARY_MIDDLE + height / 2)
    end
    return button, setSummary
end

---The list under the top row: Blizzard's sunken box, a scroll box of rows `ROW_HEIGHT` high made
---by `initRow(row, entry)`, its scroll bar inside the box's border, and a gray line in the middle
---for when it's empty. The bottom row has the 34 px under it.
---@param content table
---@param initRow function
---@return table scrollBox
---@return table empty a font string
function AuctionPanel.List(content, initRow)
    local inset = ns.Frames.Inset(content)
    inset:ClearAllPoints()
    inset:SetPoint("TOPLEFT", 4, -AuctionPanel.TOP - AuctionPanel.ROW_HEIGHT - 2)
    inset:SetPoint("BOTTOMRIGHT", -6, 34)

    local scrollBox = CreateFrame("Frame", nil, inset, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 3, -3)
    scrollBox:SetPoint("BOTTOMRIGHT", -22, 3) -- room for the scroll bar inside the inset's border
    local scrollBar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 5, -4)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 5, 4)
    local view = _G.CreateScrollBoxListLinearView()
    view:SetElementExtent(AuctionPanel.ROW_HEIGHT)
    view:SetElementInitializer("Button", initRow)
    _G.ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

    local empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("LEFT", 16, 0)
    empty:SetPoint("RIGHT", -16, 0)
    empty:SetJustifyH("CENTER")
    return scrollBox, empty
end

---A list row's parts, made once: its icon set in a little from the list's edge, a button in the
---button column (`row.button`), the name in gold beside the icon, and a white line of info under
---it. The row's own scripts are the caller's.
---@param row table
---@param buttonText string
function AuctionPanel.BuildRow(row, buttonText)
    local ROW_HEIGHT = AuctionPanel.ROW_HEIGHT
    ns.Frames.RowTexture(row, "HIGHLIGHT", "Options_List_Hover", 1, 1, 1, 0.08)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 8, ROW_HEIGHT - 8)
    row.icon:SetPoint("LEFT", 7, 0)
    row.button = ns.Frames.Button(row, buttonText, AuctionPanel.BUTTON_WIDTH)
    row.button:SetPoint("RIGHT", -4, 0)
    row.button:SetMotionScriptsWhileDisabled(true) -- a greyed-out button still says why
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, -1)
    row.name:SetPoint("RIGHT", row.button, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.info:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 1)
    row.info:SetPoint("RIGHT", row.button, "LEFT", -6, 0)
    row.info:SetJustifyH("LEFT")
    row.info:SetWordWrap(false)
end

-- The room a row's info line has: the list's width (the panel less the inset's 4 and 6 px, the
-- scroll box's 3 and 22) less the icon's side and the button's. Worked out, not read from the
-- row, which a scroll box may not have laid out yet when it draws one.
local INFO_WIDTH = AuctionPanel.WIDTH - 35 - (7 + AuctionPanel.ROW_HEIGHT - 8 + 6)
    - (4 + AuctionPanel.BUTTON_WIDTH + 6)

---Sets a row's info line, or `short` in its place when the whole text wouldn't fit: a price in
---gold, silver, and copper runs past the line's end, where it would be cut off. `indent` is room
---a view's own control takes at the line's start (Quick Post's quantity box), in pixels.
---@param row table
---@param text string
---@param short? string
---@param indent? number
function AuctionPanel.SetInfo(row, text, short, indent)
    row.info:SetText(text)
    if short and row.info:GetStringWidth() > INFO_WIDTH - (indent or 0) then
        row.info:SetText(short)
    end
end
