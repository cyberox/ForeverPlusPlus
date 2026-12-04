-- Trainer Spells' panel: Blizzard's framed window beside the spellbook, with a scrolling list of
-- headers (Available Now with the total cost, each later level, Known) and a row per spell: its
-- icon, name, rank, the level it needs, and its cost or "Quest". Hovering a row shows the spell's
-- own tooltip. Until a class trainer's window has shown the costs, a note under Available Now says
-- so, rather than a total of the few known. A tab of ours after the spellbook's own category tabs
-- shows and hides the panel, lit while it's open, and a character that closed it keeps it closed
-- until that tab.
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

local module = ns.modules.Trainers.partsByKey.trainerSpells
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

-- The paper inside the page atlas, in its own 810 x 682 pixels (UiTextureAtlasMember for build
-- 1.60.1.71139, and the texture, file 8116698, read from wago.tools on 2026-12-01). Its top 56 px
-- are the spellbook's dark tab bar and the rest is framed by the book's cover, so drawn whole the
-- page left a dark band under the title. The paper runs from 13 (the spine side) to 792 (the curled
-- outer edge) across and from 64 to 673 down, its curled outline included (read pixel by pixel:
-- above 64 the cover's dark blue shows between the curls);
-- the panel shows a strip of it as tall as the paper, taken from the curled edge, so nothing is
-- stretched out of shape.
local ATLAS_WIDTH, ATLAS_HEIGHT = 810, 682
local PAPER_LEFT, PAPER_RIGHT, PAPER_TOP, PAPER_BOTTOM = 13, 792, 64, 673

local WIDTH = 320
-- Inside the frame: Bg's own inset (ButtonFrameBaseTemplate: 2 at the sides, 21 under the title,
-- 2 at the bottom). The list starts under the paper's curled top (about 17 px at this size) with
-- some air, so the first header isn't cut by it, and ends just over its curled bottom; its scroll
-- bar sits inside the curled side.
local PAGE_LEFT, PAGE_TOP, PAGE_RIGHT, PAGE_BOTTOM = 2, -21, -2, 2
local LIST_LEFT, LIST_TOP, LIST_RIGHT, LIST_BOTTOM = 16, -58, -30, 10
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

-- The tab that shows and hides the panel, drawn as the spellbook's own category tabs are: a
-- square icon tab (TabSystemButtonArtTemplate in square mode, shared TabSystemTemplates.xml and
-- .lua, `forever` UI source): 32 tall, a 36 x 35 icon at the bottom in the SquareMask, the frame
-- art over it 1 px up, and the glow art for the selected tab. 44 wide with 1 px between tabs
-- (TabSystemTemplate's spacing), which is the 45 px pitch the tabs have in a screenshot.
local TAB_ICON = 133739 -- Interface\Icons\INV_Misc_Book_07 (wowdev's listfile); What's Training's is _09
local TAB_ART = "spellbook-Tab-Frame-C60"
local TAB_ART_ACTIVE = "spellbook-Tab-Frame-Glow-C60"
local TAB_ART_GLOW = "spellbook-Tab-Frame-glow-gradient-C60"
local TAB_MASK = "SquareMask"
local TAB_WIDTH, TAB_HEIGHT, TAB_ICON_WIDTH, TAB_ICON_HEIGHT = 44, 32, 36, 35
local TAB_SPACING = 1
-- The search box keeps 10 px from the tabs (SpellBookFrameMixin's SEARCH_BOX_LEFT_SPACING) and
-- Camelot takes 60 more off it with a mouse, so a fifth tab fits beside four or five. Where it
-- doesn't (a controller's wider box, or What's Training's launcher there first), the tab hangs
-- under the tab row as a bookmark, upside down and smaller, as What's Training's own does.
local TAB_ROOM = TAB_SPACING + TAB_WIDTH + 8
local BOOKMARK_SCALE, BOOKMARK_GAP, BOOKMARK_RISE = 0.8, 8, 4

local panel, scrollBox, page
local pageMirrored = false -- the panel is left of the window: the page's curled edge on the left
local holder, tab -- our frame over the spellbook, and the tab on it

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
-- For the character, or for `class`, `player`, and `isKnown` as TrainerSpells.List takes them (a
-- Settings preview's made-up character).
local function elements(class, player, isKnown)
    if not class then
        class, player = TrainerSpells.Player()
    end
    if not class then
        return {}
    end
    local sets = TrainerSpells.List(class, player, isKnown or TrainerSpells.IsKnown)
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

-- Spells whose rank text was asked for once it came back empty, so one the game has no rank
-- text for is asked for once and never again.
local askedRank = {}
internal.askedRank = askedRank

-- A spell's name and rank, asking the game to load them when it hasn't yet. The rank text of a
-- spell not seen this session comes back empty, not nil, while its name is already there
-- (higher ranks showed no rank, seen 2026-12-02), so a spell the tables give a rank is asked for
-- on an empty one too.
local function spellText(id, ranked)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    local rank = C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
    local empty = ranked and rank == "" and not askedRank[id]
    if (not name or rank == nil or empty) and C_Spell and C_Spell.RequestLoadSpellData then
        if empty then
            askedRank[id] = true
        end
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
    local name, rank = spellText(entry.id, entry.rank ~= nil)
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
    -- An upcoming spell sits under its level's header, which already says it.
    row.info:SetText(element.kind == "upcoming" and "" or format(L.TRAINERSPELLS_LEVEL, entry.level))
    if entry.quest then
        row.cost:SetText(L.TRAINERSPELLS_QUEST)
    elseif entry.cost then
        row.cost:SetText(ns.Money(entry.cost))
    end
end

-- The strip of paper the page shows: as tall as the paper, as wide as the panel's shape asks,
-- from the curled outer edge (mirrored when the panel is on the window's left, so the curl is on
-- the outside there too). Coordinates are the atlas file's, from its place in the file.
local function fitTexture(texture, mirrored)
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(PAGE)
    local width, height = texture:GetSize()
    if not (info and info.leftTexCoord and width and height and width > 0 and height > 0) then
        return
    end
    local scale = height / (PAPER_BOTTOM - PAPER_TOP)
    local span = width / scale
    if span > PAPER_RIGHT - PAPER_LEFT then
        span = PAPER_RIGHT - PAPER_LEFT
    end
    local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    local function u(x)
        return l + (r - l) * x / ATLAS_WIDTH
    end
    local function v(y)
        return t + (b - t) * y / ATLAS_HEIGHT
    end
    local left, right = u(PAPER_RIGHT - span), u(PAPER_RIGHT)
    if mirrored then
        left, right = right, left
    end
    texture:SetTexCoord(left, right, v(PAPER_TOP), v(PAPER_BOTTOM))
end

local function fitPage()
    if page then
        fitTexture(page, pageMirrored)
    end
end

-- Beside the window, on the side with room for it.
local function place()
    local window = PlayerSpellsFrame
    panel:ClearAllPoints()
    local right, screen = window:GetRight(), UIParent:GetRight()
    local scale = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
    pageMirrored = right and screen and (right + WIDTH) * scale > screen or false
    if pageMirrored then
        panel:SetPoint("TOPRIGHT", window, "TOPLEFT", -2, 0)
        panel:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", -2, 0)
    else
        panel:SetPoint("TOPLEFT", window, "TOPRIGHT", 2, 0)
        panel:SetPoint("BOTTOMLEFT", window, "BOTTOMRIGHT", 2, 0)
    end
    fitPage()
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
    tab:SetLit(shown)
    if open then
        internal.queuePlaceTab()
    end
    if shown then
        internal.Refresh()
    end
end
internal.Sync = sync

-- One of the tab's art layers, set for the row (point at the bottom, as Blizzard's) or for a
-- bookmark hanging under it (upside down, point at the top).
local function setTabArt(texture, atlas, y, hanging)
    texture:SetAtlas(atlas, true)
    texture:ClearAllPoints()
    if hanging then
        local ulx, uly, llx, lly, urx, ury, lrx, lry = texture:GetTexCoord()
        texture:SetTexCoord(llx, lly, ulx, uly, lrx, lry, urx, ury)
        texture:SetPoint("TOP", 0, -y)
    else
        texture:SetPoint("BOTTOM", 0, y)
    end
end

local function setTabHanging(hanging)
    if tab.hanging == hanging then
        return
    end
    tab.hanging = hanging
    tab:SetScale(hanging and BOOKMARK_SCALE or 1)
    tab.icon:ClearAllPoints()
    tab.icon:SetPoint(hanging and "TOP" or "BOTTOM")
    for _, art in ipairs(tab.art) do
        setTabArt(art.texture, art.atlas, art.y, hanging)
    end
end

-- After the spellbook's last category tab, read from where its tab row ends; after What's
-- Training's launcher when that's there (it sits in the same place), and hanging under the row
-- when the search box leaves no room. Only read: nothing of Blizzard's is moved or added to.
local function placeTab()
    local book = PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
    local tabs = book and book.CategoryTabSystem
    if not (tab and tabs) then
        return
    end
    local launcher = _G.WhatsTrainingLauncher
    local after = launcher and launcher.IsVisible and launcher:IsVisible() and launcher or tabs
    local hanging
    local afterTop, tabsBottom = after:GetTop(), tabs:GetBottom()
    if after ~= tabs and afterTop and tabsBottom and afterTop <= tabsBottom then
        hanging = true -- What's Training's launcher hangs as a bookmark: hang beside it
    else
        local right = after:GetRight()
        local search = book.SearchBox and book.SearchBox:IsShown() and book.SearchBox:GetLeft()
        hanging = right and search and search - right < TAB_ROOM or false
    end
    setTabHanging(hanging)
    tab:ClearAllPoints()
    if not hanging then
        tab:SetPoint("BOTTOMLEFT", after, "BOTTOMRIGHT", TAB_SPACING, 0)
    elseif after ~= tabs then
        tab:SetPoint("TOPLEFT", after, "TOPRIGHT", TAB_SPACING, 0)
    else
        tab:SetPoint("TOPLEFT", tabs, "BOTTOMRIGHT", BOOKMARK_GAP, BOOKMARK_RISE)
    end
end
-- Placed a moment after the spellbook shows or its tab row or search box resizes, so What's
-- Training's launcher, which places itself on the same show, is where it ends up.
internal.queuePlaceTab = ns.Frames.Coalesce(placeTab, 0.05, module)

local function showTabTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT", -12, -6) -- Blizzard's tabs' anchor
    GameTooltip:SetText(L.TRAINERSPELLS_TITLE, 1, 1, 1)
    GameTooltip:AddLine(L.TRAINERSPELLS_TOGGLE_DESC, nil, nil, nil, true)
    GameTooltip:Show()
end

-- Our own frame over the spellbook, holding the tab: never a field or child of Blizzard's, and
-- above the book (its frame level) so the tab draws over the tab bar and, hanging, the page.
local function buildTab(window, book)
    holder = CreateFrame("Frame", nil, window)
    holder:SetAllPoints(book)
    holder:SetFrameLevel(book:GetFrameLevel() + 20)
    holder:Hide()
    internal.toggle = holder
    tab = CreateFrame("Button", nil, holder)
    tab:SetSize(TAB_WIDTH, TAB_HEIGHT)
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetSize(TAB_ICON_WIDTH, TAB_ICON_HEIGHT)
    tab.icon:SetPoint("BOTTOM")
    tab.icon:SetTexture(TAB_ICON)
    if HasAtlas(TAB_MASK) then
        local mask = tab:CreateMaskTexture()
        mask:SetAtlas(TAB_MASK)
        mask:SetPoint("TOPLEFT", tab.icon, "TOPLEFT", 0, -2)
        mask:SetPoint("BOTTOMRIGHT", tab.icon, "BOTTOMRIGHT", -2, 0)
        tab.icon:AddMaskTexture(mask)
    end
    tab.art = {}
    for _, art in ipairs({
        { atlas = TAB_ART, y = 1, lit = false },
        { atlas = TAB_ART_ACTIVE, y = 1, lit = true },
        { atlas = TAB_ART_GLOW, y = 0, lit = true },
    }) do
        if HasAtlas(art.atlas) then
            art.texture = tab:CreateTexture(nil, "ARTWORK", nil, 1)
            setTabArt(art.texture, art.atlas, art.y, false)
            tab.art[#tab.art + 1] = art
        end
    end
    tab.hanging = false
    -- Lit as a selected tab while the panel is open.
    function tab:SetLit(on)
        for _, art in ipairs(self.art) do
            art.texture:SetShown(art.lit == (on and true or false))
        end
    end
    tab:SetScript("OnClick", function()
        setClosed(not isClosed())
        if _G.PlaySound and _G.SOUNDKIT and _G.SOUNDKIT.IG_CHARACTER_INFO_TAB then
            _G.PlaySound(_G.SOUNDKIT.IG_CHARACTER_INFO_TAB) -- TabSystemTemplate's own sound
        end
        sync()
    end)
    tab:SetScript("OnEnter", showTabTooltip)
    tab:SetScript("OnLeave", hideTooltip)
    tab:SetLit(false)
    local tabs = book.CategoryTabSystem
    if tabs then
        module:HookScript(tabs, "OnSizeChanged", internal.queuePlaceTab)
    end
    if book.SearchBox then
        module:HookScript(book.SearchBox, "OnSizeChanged", internal.queuePlaceTab)
    end
end

-- How tall an element's row is.
local function extentOf(element)
    if element.entry then
        return ROW_HEIGHT
    end
    return element.header and HEADER_HEIGHT or element.note and NOTE_HEIGHT or SUBHEADER_HEIGHT
end

-- The page's texture on `frame`, inside its border. Returns it, and whether it's the paper's art,
-- whose coordinates follow its size (fitTexture), and not the plain color where that's missing.
local function pageTexture(frame)
    local texture = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    texture:SetPoint("TOPLEFT", PAGE_LEFT, PAGE_TOP)
    texture:SetPoint("BOTTOMRIGHT", PAGE_RIGHT, PAGE_BOTTOM)
    if HasAtlas(PAGE) and C_Texture and C_Texture.GetAtlasInfo then
        -- The atlas for its file, then coordinates of our own within that file (fitTexture): an
        -- atlas texture takes file coordinates from SetTexCoord, as What's Training's mirrored
        -- tabs rely on.
        texture:SetAtlas(PAGE)
        return texture, true
    end
    texture:SetColorTexture(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3], 1)
    return texture, false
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
    local texture, paper = pageTexture(frame)
    if paper then
        page = texture
        frame:SetScript("OnSizeChanged", fitPage) -- our own frame
    end
end

-- The panel's title: "Forever++: Trainer Spells", the addon's name in gray.
local function panelTitle()
    local gray = ns.Colors.GRAY
    return format(L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title .. "|r",
        L.TRAINERSPELLS_TITLE)
end

local function build(window, book)
    buildTab(window, book)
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
    local title = panelTitle()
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
        return extentOf(element)
    end)
    _G.ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
    scrollBox = box
end

-- The preview ----------------------------------------------------------------------------------
-- A second panel on Settings' frame stage (Lib/Previews.lua): its title and page in a plain frame
-- (the template's border and close button aren't drawn), and the list's first rows drawn by
-- initRow, laid out as the scroll box lays them. The list is the one this part's options make for
-- a made-up character of the player's class and race at level 20, who knows every spell trainers
-- teach before level 18; costs are those class trainers showed, as the real panel's are.

local SAMPLE_LEVEL, SAMPLE_KNOWN_BELOW = 20, 18
local SAMPLE_ROWS = 6 -- the list's first rows
local TITLE_HEIGHT = 21 -- the template's title bar, over the page (PAGE_TOP)

local function sampleElements()
    local class, player = TrainerSpells.Player()
    if not class then
        return {}
    end
    local levels = {}
    for _, spell in ipairs(TrainerSpells.Spells(class)) do
        levels[spell.id] = spell.level
    end
    local made = { level = SAMPLE_LEVEL, race = player.race, faction = player.faction }
    local list = elements(class, made, function(id)
        return (levels[id] or SAMPLE_LEVEL) < SAMPLE_KNOWN_BELOW
    end)
    local shown = {}
    for index = 1, #list < SAMPLE_ROWS and #list or SAMPLE_ROWS do
        shown[index] = list[index]
    end
    return shown
end

module.preview = {
    stage = "frame",
    side = true, -- a tall panel: beside the options where the page has room
    build = function(parent)
        local frame = CreateFrame("Frame", nil, parent)
        frame:SetWidth(WIDTH)
        local bar = frame:CreateTexture(nil, "BACKGROUND")
        bar:SetPoint("TOPLEFT")
        bar:SetPoint("TOPRIGHT")
        bar:SetHeight(TITLE_HEIGHT)
        bar:SetColorTexture(0, 0, 0, 0.85)
        local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOP", 0, -5)
        title:SetText(panelTitle())
        local texture, paper = pageTexture(frame)
        if paper then
            frame:SetScript("OnSizeChanged", function()
                fitTexture(texture, false)
            end)
        end
        frame.rows = {}
        return frame
    end,
    paint = function(stage)
        local frame, list = stage.sample, sampleElements()
        local y = -LIST_TOP
        for index, element in ipairs(list) do
            local row = frame.rows[index]
            if not row then
                row = CreateFrame("Button", nil, frame)
                frame.rows[index] = row
            end
            local height = extentOf(element)
            row:SetSize(WIDTH - LIST_LEFT + LIST_RIGHT, height)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", LIST_LEFT, -y)
            initRow(row, element)
            row:Show()
            y = y + height
        end
        for index = #list + 1, #frame.rows do
            frame.rows[index]:Hide()
        end
        frame:SetHeight(y + LIST_BOTTOM)
    end,
}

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
