-- Trainer Spells' panel: Blizzard's framed window beside the spellbook, with a scrolling list of
-- headers (Available Now with the total cost, each later level, Known) and a row per spell: its
-- icon, name, rank, the level it needs, and its cost or "Quest". Hovering a row shows the spell's
-- own tooltip. Until a class trainer's window has shown the costs, a note under Available Now says
-- so, rather than a total of the few known. A button of ours at the spellbook's bottom left shows
-- and hides the panel, and a character that closed it keeps it closed until that button.
--
-- It reads as another page of the book: the spellbook's own page art, its dark brown text, its
-- divider under each section, and its framed icons, sized down for a narrow column. Measures are
-- the spellbook's (the `forever` UI source, Blizzard_PlayerSpells: SpellBookItem.xml's 40 px
-- button with a 36 px icon, SystemFont_Large names over SystemFont_Med1 subtitles, and
-- SpellBookTemplates.xml's header) scaled to a 32 px icon.
--
-- Probes: ButtonFrameTemplate (else BasicFrameTemplateWithInset), the scroll box templates, and
-- PlayerSpellsFrame.SpellBookFrame, as What's Training's Forever panel finds them; a client without
-- one gets no panel. Each atlas is probed, with a plain look where one is missing.
local _, ns = ...

local ipairs, pcall, format = ipairs, pcall, string.format
local CreateFrame, UIParent, GameTooltip, C_Spell = CreateFrame, UIParent, GameTooltip, C_Spell

local L = ns.L
local TrainerSpells = ns.TrainerSpells
local HasAtlas = ns.Frames.HasAtlas

local module = ns.modules.TrainerSpells
local internal = module.internal

-- Blizzard's art for the spellbook, `forever` UI source: the page (Camelot
-- SpellBookTemplates.xml's SpellBookBGRightTemplate, which What's Training's Forever page uses
-- too), the divider under a header (SpellBookHeaderTemplate), and an icon's mask and frame
-- (SpellBookItemMixin.ArtSet.Square).
local PAGE = "spellbook-Page-Right-C60"
local DIVIDER = "spellbook-divider"
local ICON_MASK = "spellbook-item-spellicon-mask"
local ICON_FRAME = "spellbook-item-iconframe"
local ICON_FRAME_DIM = "spellbook-item-iconframe-inactive"

-- The page's ink, SPELLBOOK_FONT_COLOR, read from the game; the fallback is its color as the
-- spellbook draws it (sampled from a screenshot, 2026-12-01).
local INK = { 0.15, 0.075, 0.027 }
local PARCHMENT = { 0.80, 0.65, 0.41 } -- the page's color, where its art is missing
local DIM = 0.6 -- what the spellbook fades an unlearned spell's text to (unlearnedTextAlpha)

local WIDTH = 320
-- Inside the frame: Bg's own inset (ButtonFrameBaseTemplate: 2 at the sides, 21 under the title,
-- 2 at the bottom), then the page's curled edge before the list starts.
local PAGE_LEFT, PAGE_TOP, PAGE_RIGHT, PAGE_BOTTOM = 2, -21, -2, 2
local LIST_LEFT, LIST_TOP, LIST_RIGHT, LIST_BOTTOM = 16, -40, -30, 24
local BAR_GAP = 8 -- the scroll bar's gap from the list, which leaves it inside the page's edge

local HEADER_INSET = 4 -- headers' text from the list's left
local ROW_INSET = 12 -- a row's icon from the list's left: indented under its header
local ICON_BOX = 36 -- the spellbook's 40 px button, scaled to a 32 px icon
local ICON = 32
local TEXT_GAP = 8 -- between the icon box and the text
local CELL_GAP = 4 -- between a row's columns, and the cost from the right

local ROW_HEIGHT = 46 -- the icon box and its frame's shadow, 5 px each side
local HEADER_HEIGHT = 44 -- 20 px text with air above, the divider just under it
local SUBHEADER_HEIGHT = 28 -- 16 px text, 10 px above it
local NOTE_HEIGHT = 36 -- two lines of 12 px text

internal.waiting = {} -- spell ID -> true while its name or rank is loading

-- The button that shows and hides the panel: in line with the spellbook's page arrows (Camelot's
-- PagingControls at the page's bottom right, 40 px up, about 32 tall, so centered near 56) and
-- level with its spell grid's left edge (PagedSpellsView1Template, 85 px in), on the page's empty
-- bottom left in both the one-page and two-page book.
local TOGGLE_LEFT, TOGGLE_BOTTOM = 85, 45
local TOGGLE_PADDING, TOGGLE_MIN_WIDTH = 24, 100

local panel, scrollBox
local holder, toggle -- the button's frame over the spellbook, and the button

-- Whether this character closed the panel: it stays closed, through a reload, until the
-- spellbook's button opens it again.
local function isClosed()
    local closed = module.db and module.db.closed
    return type(closed) == "table" and closed.on == true
end

local function setClosed(on)
    local closed = module.db and module.db.closed
    if type(closed) == "table" then
        closed.on = on or nil
    end
end

local function ink()
    local color = _G.SPELLBOOK_FONT_COLOR
    if color and color.GetRGB then
        return color:GetRGB()
    end
    return INK[1], INK[2], INK[3]
end

-- A font string in one of the spellbook's fonts and its ink.
local function setFont(text, font, alpha)
    text:SetFontObject(_G[font] or _G.GameFontNormal)
    text:SetTextColor(ink())
    text:SetShadowColor(0, 0, 0, 0)
    text:SetAlpha(alpha or 1)
end

-- What the list shows, as elements: { header, total }, { subheader }, { note }, or { entry, kind }.
local function elements()
    local class, player = TrainerSpells.Player()
    if not class then
        return {}
    end
    local sets = TrainerSpells.List(class, player, TrainerSpells.IsKnown)
    local db, out = module.db, {}
    if db.available then
        local total, complete = TrainerSpells.Total(sets.available)
        out[#out + 1] = {
            header = L.TRAINERSPELLS_AVAILABLE,
            total = complete and total > 0 and total or nil,
        }
        if not complete then
            out[#out + 1] = { note = L.TRAINERSPELLS_NOTICE_COSTS }
        end
        for _, entry in ipairs(sets.available) do
            out[#out + 1] = { entry = entry, kind = "available" }
        end
        if #sets.available == 0 then
            out[#out + 1] = { note = L.TRAINERSPELLS_EMPTY }
        end
    end
    if db.upcoming and #sets.upcoming > 0 then
        out[#out + 1] = { header = L.TRAINERSPELLS_UPCOMING }
        local level
        for _, entry in ipairs(sets.upcoming) do
            if entry.level ~= level then
                level = entry.level
                out[#out + 1] = { subheader = format(L.TRAINERSPELLS_LEVEL, level) }
            end
            out[#out + 1] = { entry = entry, kind = "upcoming" }
        end
    end
    if db.known then
        local shown = {}
        for _, entry in ipairs(sets.known) do
            if db.outranked or not entry.outranked then
                shown[#shown + 1] = entry
            end
        end
        if #shown > 0 then
            out[#out + 1] = { header = L.TRAINERSPELLS_KNOWN }
            for _, entry in ipairs(shown) do
                out[#out + 1] = { entry = entry, kind = "known" }
            end
        end
    end
    return out
end

-- A spell's name and rank, asking the game to load them when it hasn't yet.
local function spellText(id)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    local rank = C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
    if (not name or rank == nil) and C_Spell and C_Spell.RequestLoadSpellData then
        internal.waiting[id] = true
        C_Spell.RequestLoadSpellData(id)
    end
    return ns.IsText(name) and name or "", ns.IsText(rank) and rank or ""
end

local function showTooltip(row)
    local element = row.element
    if not (element and element.entry) then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    -- isPet, showSubtext: the rank at the title's right, as the spellbook's own tooltip has it.
    -- SetSpellByID alone leaves the subtext off (EmbeddedItemTooltip passes true the same way).
    GameTooltip:SetSpellByID(element.entry.id, false, true)
    GameTooltip:Show()
end

local function hideTooltip(row)
    if GameTooltip:IsOwned(row) then
        GameTooltip:Hide()
    end
end

-- The spellbook's frame around an icon, its anchors scaled from the 40 px button to ours.
local function setIconFrame(row, dim)
    local atlas = dim and ICON_FRAME_DIM or ICON_FRAME
    if not HasAtlas(atlas) then
        row.frame:Hide()
        return
    end
    row.frame:SetAtlas(atlas)
    row.frame:ClearAllPoints()
    if dim then
        row.frame:SetPoint("TOPLEFT", row.iconBox, "TOPLEFT", -9, 1)
        row.frame:SetPoint("BOTTOMRIGHT", row.iconBox, "BOTTOMRIGHT", 2, -4)
    else
        row.frame:SetPoint("TOPLEFT", row.iconBox, "TOPLEFT", -10, 1)
        row.frame:SetPoint("BOTTOMRIGHT", row.iconBox, "BOTTOMRIGHT", 1, -6)
    end
    row.frame:Show()
end

-- A row's parts, made once per frame the scroll box hands out (it reuses them across kinds).
local function buildRow(row)
    -- A wash of the page's ink: Blizzard's list hover is a light bar made for a dark ground.
    local r, g, b = ink()
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(r, g, b, 0.12)

    row.iconBox = CreateFrame("Frame", nil, row)
    row.iconBox:SetSize(ICON_BOX, ICON_BOX)
    row.iconBox:SetPoint("LEFT", ROW_INSET, 0)
    row.icon = row.iconBox:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("CENTER")
    if HasAtlas(ICON_MASK) then
        local mask = row.iconBox:CreateMaskTexture()
        mask:SetAtlas(ICON_MASK)
        mask:SetAllPoints(row.icon)
        row.icon:AddMaskTexture(mask)
    else
        row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- the icon's own border cropped
    end
    row.frame = row.iconBox:CreateTexture(nil, "OVERLAY")

    -- Every font string is made with a font: one with none errors on its first SetText ("Font
    -- not set"), which a row's setup calls before it picks the row's own fonts, and that error
    -- left every row blank. setFont gives each its real font and the page's ink after.
    row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.cost:SetJustifyH("RIGHT")
    -- The name and the rank and level under it, centered on the icon as one block: the name's
    -- bottom 1 px over the row's middle, the line under it 1 px below. Every point of a line is
    -- on that same edge, so none pulls it to another height.
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.name:SetPoint("BOTTOMLEFT", row.iconBox, "RIGHT", TEXT_GAP, 1)
    row.name:SetPoint("BOTTOMRIGHT", row.cost, "LEFT", -TEXT_GAP, 1)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.rank = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.rank:SetPoint("TOPLEFT", row.iconBox, "RIGHT", TEXT_GAP, -1)
    row.rank:SetJustifyH("LEFT")
    row.rank:SetWordWrap(false)
    row.info = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.info:SetJustifyH("LEFT")
    row.info:SetWordWrap(false)
    -- A header's or note's words, and a header's divider.
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.title:SetJustifyH("LEFT")
    row.line = row:CreateTexture(nil, "ARTWORK")
    row.line:SetPoint("BOTTOMLEFT", 0, 0)
    row.line:SetPoint("BOTTOMRIGHT", 0, 0)
    if HasAtlas(DIVIDER) then
        row.line:SetAtlas(DIVIDER)
        row.line:SetHeight(11) -- SpellBookHeaderTemplate's
    else
        row.line:SetColorTexture(r, g, b, 0.35)
        row.line:SetHeight(1)
    end
    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", hideTooltip)
    row.built = true
end

-- A header, level, or note row: the words at the headers' inset, a section's total at the right.
local function initText(row, element)
    row.title:ClearAllPoints()
    row.cost:ClearAllPoints()
    if element.header then
        -- The words 2 px over the divider, the total on their baseline at the right.
        setFont(row.title, "SystemFont_Huge1")
        setFont(row.cost, "SystemFont_Med1")
        row.cost:SetPoint("BOTTOMRIGHT", -CELL_GAP, 15)
        row.title:SetPoint("BOTTOMLEFT", HEADER_INSET, 13)
        row.title:SetPoint("BOTTOMRIGHT", row.cost, "BOTTOMLEFT", -CELL_GAP, -2)
    elseif element.subheader then
        setFont(row.title, "SystemFont_Large")
        row.title:SetPoint("BOTTOMLEFT", HEADER_INSET, 2)
        row.title:SetPoint("BOTTOMRIGHT", -CELL_GAP, 2)
    else
        -- A note sits with the rows, at their indent.
        setFont(row.title, "SystemFont_Med1", 0.8)
        row.title:SetPoint("TOPLEFT", ROW_INSET, -4)
        row.title:SetPoint("TOPRIGHT", -CELL_GAP, -4)
    end
    row.title:SetWordWrap(element.note ~= nil)
    row.title:SetText(element.header or element.subheader or element.note)
    if element.total then
        row.cost:SetText(ns.Money(element.total))
    end
end

local function initRow(row, element)
    if not row.built then
        buildRow(row)
    end
    row.element = element
    local entry = element.entry
    local isSpell = entry ~= nil
    row.iconBox:SetShown(isSpell)
    row.name:SetShown(isSpell)
    row.rank:SetShown(isSpell)
    row.info:SetShown(isSpell)
    row.title:SetShown(not isSpell)
    row.line:SetShown(element.header ~= nil)
    row:EnableMouse(isSpell)
    row.cost:SetText("")
    if not isSpell then
        initText(row, element)
        return
    end
    -- Known spells fade as the spellbook fades what it can't cast yet: there's nothing to do.
    local known = element.kind == "known"
    local alpha = known and DIM or 1
    local name, rank = spellText(entry.id)
    row.icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(entry.id) or nil)
    row.icon:SetDesaturated(known)
    row.icon:SetAlpha(alpha)
    setIconFrame(row, known)
    setFont(row.name, "SystemFont_Med3", alpha)
    setFont(row.rank, "SystemFont_Med1", alpha)
    setFont(row.info, "SystemFont_Med1", alpha)
    setFont(row.cost, "SystemFont_Med1", alpha)
    row.cost:ClearAllPoints()
    row.cost:SetPoint("RIGHT", -CELL_GAP, 0)
    row.name:SetText(name)
    row.rank:SetText(rank)
    row.info:ClearAllPoints()
    if rank ~= "" then
        row.info:SetPoint("TOPLEFT", row.rank, "TOPRIGHT", TEXT_GAP, 0)
    else
        row.info:SetPoint("TOPLEFT", row.iconBox, "RIGHT", TEXT_GAP, -1)
    end
    row.info:SetPoint("TOPRIGHT", row.cost, "LEFT", -TEXT_GAP, -1)
    row.info:SetText(format(L.TRAINERSPELLS_LEVEL, entry.level))
    if entry.quest then
        row.cost:SetText(L.TRAINERSPELLS_QUEST)
    elseif entry.cost then
        row.cost:SetText(ns.Money(entry.cost))
    end
end

-- Beside the window, on the side with room for it.
local function place()
    local window = PlayerSpellsFrame
    panel:ClearAllPoints()
    local right, screen = window:GetRight(), UIParent:GetRight()
    local scale = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if right and screen and (right + WIDTH) * scale > screen then
        panel:SetPoint("TOPRIGHT", window, "TOPLEFT", -2, 0)
        panel:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", -2, 0)
    else
        panel:SetPoint("TOPLEFT", window, "TOPRIGHT", 2, 0)
        panel:SetPoint("BOTTOMLEFT", window, "BOTTOMRIGHT", 2, 0)
    end
end

---Draws the list again, while the panel shows.
function internal.Refresh()
    if not (panel and panel:IsShown() and scrollBox) then
        return
    end
    local provider = _G.CreateDataProvider(elements())
    local retain = _G.ScrollBoxConstants and _G.ScrollBoxConstants.RetainScrollPosition
    scrollBox:SetDataProvider(provider, retain)
end

-- Shows the button while the spellbook does (not the talents), and the panel too unless the player
-- closed it.
local function sync()
    if not panel then
        return
    end
    local book = PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
    local open = module.enabled and book and book:IsVisible() and true or false
    local shown = open and not isClosed()
    if shown and not panel:IsShown() then
        place()
    end
    holder:SetShown(open)
    panel:SetShown(shown)
    if shown then
        internal.Refresh()
    end
end
internal.Sync = sync

local function showToggleTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.TRAINERSPELLS_TITLE, 1, 1, 1)
    GameTooltip:AddLine(L.TRAINERSPELLS_TOGGLE_DESC, nil, nil, nil, true)
    GameTooltip:Show()
end

-- Our own frame over the spellbook, holding the button: never a field or child of Blizzard's.
-- Above the book's page (its frame level) so the button draws over the parchment.
local function buildToggle(window, book)
    holder = CreateFrame("Frame", nil, window)
    holder:SetAllPoints(book)
    holder:SetFrameLevel(book:GetFrameLevel() + 20)
    holder:Hide()
    internal.toggle = holder
    toggle = ns.Frames.Button(holder, L.TRAINERSPELLS_TITLE, TOGGLE_MIN_WIDTH, function()
        setClosed(not isClosed())
        sync()
    end)
    local label = toggle:GetFontString()
    local width = label and label:GetStringWidth() or 0
    toggle:SetWidth(width + TOGGLE_PADDING > TOGGLE_MIN_WIDTH and width + TOGGLE_PADDING or TOGGLE_MIN_WIDTH)
    toggle:SetPoint("BOTTOMLEFT", TOGGLE_LEFT, TOGGLE_BOTTOM)
    toggle:SetScript("OnEnter", showToggleTooltip)
    toggle:SetScript("OnLeave", hideTooltip)
end

-- The spellbook's page in place of the template's dark ground and sunken inset, under the
-- frame's border (the NineSlice is a child frame, so it draws over the panel's own textures).
local function paintPage(frame)
    if frame.Inset then
        frame.Inset:Hide()
    end
    if frame.TopTileStreaks then
        frame.TopTileStreaks:Hide() -- BORDER layer: it would draw over the page
    end
    local page = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    page:SetPoint("TOPLEFT", PAGE_LEFT, PAGE_TOP)
    page:SetPoint("BOTTOMRIGHT", PAGE_RIGHT, PAGE_BOTTOM)
    if HasAtlas(PAGE) then
        page:SetAtlas(PAGE)
    else
        page:SetColorTexture(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3], 1)
    end
end

local function build(window, book)
    buildToggle(window, book)
    local ok, frame = pcall(CreateFrame, "Frame", nil, window, "ButtonFrameTemplate")
    if not (ok and frame) then
        frame = CreateFrame("Frame", nil, window, "BasicFrameTemplateWithInset")
    end
    panel = frame
    internal.panel = frame
    panel:SetWidth(WIDTH)
    panel:Hide()
    if _G.ButtonFrameTemplate_HidePortrait then
        pcall(_G.ButtonFrameTemplate_HidePortrait, panel)
    end
    local gray = ns.Colors.GRAY
    local title = format(L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title .. "|r",
        L.TRAINERSPELLS_TITLE)
    if panel.SetTitle then
        panel:SetTitle(title)
    elseif panel.TitleText then
        panel.TitleText:SetText(title)
    end
    if panel.CloseButton then
        -- Ours to set: the template's own click goes through Blizzard's panel manager.
        panel.CloseButton:SetScript("OnClick", function()
            setClosed(true)
            sync()
        end)
    end
    paintPage(panel)

    if not (_G.CreateScrollBoxListLinearView and _G.ScrollUtil and _G.CreateDataProvider) then
        return
    end
    local okBox, box = pcall(CreateFrame, "Frame", nil, panel, "WowScrollBoxList")
    local okBar, bar = pcall(CreateFrame, "EventFrame", nil, panel, "MinimalScrollBar")
    if not (okBox and box and okBar and bar) then
        return
    end
    box:SetPoint("TOPLEFT", LIST_LEFT, LIST_TOP)
    box:SetPoint("BOTTOMRIGHT", LIST_RIGHT, LIST_BOTTOM)
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", BAR_GAP, 0)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", BAR_GAP, 0)
    local view = _G.CreateScrollBoxListLinearView()
    view:SetElementInitializer("Button", initRow)
    view:SetElementExtentCalculator(function(_, element)
        if element.entry then
            return ROW_HEIGHT
        end
        return element.header and HEADER_HEIGHT or element.note and NOTE_HEIGHT or SUBHEADER_HEIGHT
    end)
    _G.ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
    scrollBox = box
end

---Builds the panel once Blizzard's spellbook has loaded, and follows the spellbook from then on.
function internal.Attach()
    local window = PlayerSpellsFrame
    local book = window and window.SpellBookFrame
    if not book then
        return
    end
    -- The spellbook may be protected in combat; make our child of its window after.
    ns.AfterCombat(function()
        if not module.enabled then
            return
        end
        if not panel then
            build(window, book)
        end
        module:HookScript(book, "OnShow", sync)
        module:HookScript(book, "OnHide", sync)
        sync()
    end)
end
