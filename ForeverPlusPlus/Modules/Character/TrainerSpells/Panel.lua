-- Trainer Spells' panel: Blizzard's framed window beside the spellbook, with a scrolling list of
-- headers (Available Now with the total cost, each later level, Known) and a row per spell: its
-- icon, name, rank, the level it needs, and its cost or "Quest". Hovering a row shows the spell's
-- own tooltip. Until a class trainer's window has shown the costs, a note under Available Now says
-- so, rather than a total of the few known.
--
-- Probes: ButtonFrameTemplate (else BasicFrameTemplateWithInset), the scroll box templates, and
-- PlayerSpellsFrame.SpellBookFrame, as What's Training's Forever panel finds them; a client without
-- one gets no panel.
local _, ns = ...

local ipairs, pcall, format = ipairs, pcall, string.format
local CreateFrame, UIParent, GameTooltip, C_Spell = CreateFrame, UIParent, GameTooltip, C_Spell

local L = ns.L
local TrainerSpells = ns.TrainerSpells

local module = ns.modules.TrainerSpells
local internal = module.internal

local WIDTH = 300
local ROW_HEIGHT = 32
local HEADER_HEIGHT = 26
local SUBHEADER_HEIGHT = 20
local NOTE_HEIGHT = 30 -- two lines of small text
local ICON = 24

internal.waiting = {} -- spell ID -> true while its name or rank is loading

local panel, scrollBox
local closed = false -- the player closed it; it comes back with the spellbook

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

-- A row's parts, made once per frame the scroll box hands out (it reuses them across kinds).
local function buildRow(row)
    ns.Frames.RowTexture(row, "HIGHLIGHT", "Options_List_Hover", 1, 1, 1, 0.08)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("LEFT", 6, 0)
    row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.cost:SetPoint("RIGHT", -6, 0)
    row.cost:SetJustifyH("RIGHT")
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    -- Under the name: the rank in gray, then the level it needs.
    row.rank = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.rank:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 0)
    row.rank:SetJustifyH("LEFT")
    row.rank:SetWordWrap(false)
    row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.info:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
    row.info:SetJustifyH("LEFT")
    row.info:SetWordWrap(false)
    -- A header's words, its line under them, and its total.
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.title:SetPoint("LEFT", 6, 0)
    row.title:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
    row.title:SetJustifyH("LEFT")
    row.line = row:CreateTexture(nil, "ARTWORK")
    row.line:SetHeight(1)
    row.line:SetPoint("BOTTOMLEFT", 4, 1)
    row.line:SetPoint("BOTTOMRIGHT", -4, 1)
    row.line:SetColorTexture(1, 0.82, 0, 0.3)
    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", hideTooltip)
    row.built = true
end

local function initRow(row, element)
    if not row.built then
        buildRow(row)
    end
    row.element = element
    local entry = element.entry
    local isSpell = entry ~= nil
    row.icon:SetShown(isSpell)
    row.name:SetShown(isSpell)
    row.rank:SetShown(isSpell)
    row.info:SetShown(isSpell)
    row.title:SetShown(not isSpell)
    row.line:SetShown(element.header ~= nil)
    row:EnableMouse(isSpell)
    row.cost:SetText("")
    if not isSpell then
        local text = element.header or element.subheader or element.note
        row.title:SetFontObject(element.header and "GameFontNormalLarge"
            or element.subheader and "GameFontHighlight" or "GameFontDisableSmall")
        row.title:SetWordWrap(element.note ~= nil)
        row.title:SetText(text)
        if element.total then
            row.cost:SetText(ns.Money(element.total))
        end
        return
    end
    local name, rank = spellText(entry.id)
    local known = element.kind == "known"
    row.icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(entry.id) or nil)
    row.icon:SetDesaturated(known)
    row.name:SetFontObject(known and "GameFontDisable" or "GameFontNormal")
    row.name:SetText(name)
    row.rank:SetText(rank)
    row.info:ClearAllPoints()
    if rank ~= "" then
        row.info:SetPoint("LEFT", row.rank, "RIGHT", 6, 0)
    else
        row.info:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 0)
    end
    row.info:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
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

-- Shows the panel while the spellbook does, unless the player closed it there.
local function sync()
    if not panel then
        return
    end
    local book = PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
    local shown = module.enabled and book and book:IsVisible() and not closed and true or false
    if shown and not panel:IsShown() then
        place()
    end
    panel:SetShown(shown)
    if shown then
        internal.Refresh()
    end
end
internal.Sync = sync

local function onBookHidden()
    closed = false
    sync()
end

local function build(window)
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
            closed = true
            panel:Hide()
        end)
    end
    local inset = panel.Inset or ns.Frames.Inset(panel)
    inset:ClearAllPoints()
    inset:SetPoint("TOPLEFT", 4, -24)
    inset:SetPoint("BOTTOMRIGHT", -6, 6)

    if not (_G.CreateScrollBoxListLinearView and _G.ScrollUtil and _G.CreateDataProvider) then
        return
    end
    local okBox, box = pcall(CreateFrame, "Frame", nil, inset, "WowScrollBoxList")
    local okBar, bar = pcall(CreateFrame, "EventFrame", nil, inset, "MinimalScrollBar")
    if not (okBox and box and okBar and bar) then
        return
    end
    box:SetPoint("TOPLEFT", 3, -3)
    box:SetPoint("BOTTOMRIGHT", -22, 3) -- room for the scroll bar inside the inset's border
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 5, -4)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 5, 4)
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
            build(window)
        end
        module:HookScript(book, "OnShow", sync)
        module:HookScript(book, "OnHide", onBookHidden)
        sync()
    end)
end
