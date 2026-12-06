-- The window stage of Lib/Previews.lua: one of Blizzard's windows with a list of rows in it (a
-- profession's recipes, a quest giver's quests, the mailbox's mail), for the Settings pages of the modules that draw
-- on those rows, which their own code draws on. Its own file, since Previews.lua is at Lua's limit
-- of 200 locals.
--
-- A window holds what the page's module declares, so the stage is the page's (`def.paged`): only
-- the page's module and its parts paint it, each with `on` as it is, and Hold to Compare draws it
-- with all of them off, as Blizzard would. A module declares
-- `preview = { stage = "window", kind = "recipe", title = text, rows = fn(), paint = fn }`, and
-- each part of it that draws on the same rows the same, with the same `rows` (the page shows the
-- first one's). `title` is the window's title, or a function giving it; `rows()` gives the rows'
-- made-up content, asked again each paint (an item's name may have loaded since). A part that
-- paints another stage too gives its paint for this one in `preview.also.window`. Each row is a frame of ours shaped as Blizzard's row of that kind where
-- our code reads it, so a module's row code runs on it as it is:
-- - `recipe`, a row of the professions window's recipe list (ProfessionsRecipeListRecipeMixin, the
--   `forever` UI source's Blizzard_ProfessionsTemplates): `Label`, `Count`, `SkillUps`,
--   `LockedIcon`, `SelectedOverlay`, `HighlightOverlay`, and `GetElementData()`, a node whose
--   `GetData()` is `{ recipeInfo = spec.info }`. A spec is `{ info, count, selected }`: `info` a
--   made-up recipe info (`recipeID`, `name`, `learned`, `relativeDifficulty`, `canSkillUp`,
--   `maxTrivialLevel`, ...), `count` how many the bags make, `selected` the row picked. Drawn as
--   Blizzard draws it: the name in the recipe color, an unlearned one's in DISABLED_FONT_COLOR.
-- - `gossip`, a quest in a quest giver's list (GossipSharedQuestButtonMixin, Blizzard_GossipFrame):
--   `Icon`, its font string (`GetFontString()`), Blizzard's `UpdateTitleForQuest`, and
--   `GetElementData()`, `{ buttonType, info = spec.info }`. A spec is `{ info, active }`: `info` as
--   C_GossipInfo gives a quest (`questID`, `title`, `questLevel`, `isTrivial`, `isComplete`), and
--   `active` for one the character has taken.
-- - `slot`, a worn item's slot of the character frame (PaperDollItemSlotButtonTemplate), with the
--   item's name beside it: `Button`, a 37 pixel square with `icon` and `IconBorder`, and `Name`.
--   A spec is `{ id, quality }`, with what a module reads of the item (its link, durability).
-- - `inbox`, a mail in the mailbox's inbox (MailItemTemplate, Blizzard_MailFrame/MailFrame.xml): its
--   bordered row 45 high with `Button` (the 37 pixel icon, with `Icon` and `IconBorder`), `Sender`,
--   `Subject`, and `ExpireTime`. A spec is `{ sender, subject, days, item, count, checked }`:
--   `item` the ID whose icon it shows (a letter without one), `checked` for a module that marks it.
-- A spec with `added` is a row only a module adds (an unlearned recipe): hidden as Blizzard draws
-- the list, and shown by the module that adds it. Every spec's other fields are what a module
-- would otherwise ask the game about the row (the character's skill, a recipe's profit), read by
-- its paint.
--
-- What our code draws on: `stage.rows`, the rows of the page's list in order, each with `spec`
-- and `info` (its spec's). The rows a paint leaves shown are stacked from the top, and the stage
-- is as tall as they are. A row under the mouse is lit as Blizzard's is, and drawn again as the
-- mouse leaves it. There are no situations.
local _, ns = ...

local _G, ipairs, pairs, type, tostring, format = _G, ipairs, pairs, type, tostring, string.format
local CreateFrame, UnitLevel, C_Item = CreateFrame, UnitLevel, C_Item


local WIDTH = 320
local WINDOW_PAD = 10 -- around the window on the stage
local TITLE = 28 -- the title bar
local INSET = 6 -- the inset's edge to its rows
local ROW_HEIGHT = { recipe = 20, gossip = 20, slot = 43, inbox = 45 }
local SLOT_SIZE = 37 -- the character frame's item slots (PaperDollItemSlotButtonTemplate)
local SLOT_EMPTY = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local QUALITY_BORDER = "Interface\\Common\\WhiteIconFrame" -- an item button's quality border
-- A mail row's border and a letter's icon (MailItemTemplate's, MailFrame.xml).
local MAIL_BORDER = "Interface\\MailFrame\\MailItemBorder"
local MAIL_LETTER = "Interface\\Icons\\INV_Misc_Note_01"

-- Blizzard's art for a recipe row's selection and mouse-over (ProfessionsRecipeListTemplates.xml)
-- and the old quest title highlight, which every client has, where the atlas is missing.
local RECIPE_SELECTED, RECIPE_HOVER = "Professions_Recipe_Active", "Professions_Recipe_Hover"
local TITLE_HIGHLIGHT = "Interface\\QuestFrame\\UI-QuestTitleHighlight"
-- A quest giver's icons (QuestUtil's): one to take, one ready to hand in, one still in progress.
local ICON_AVAILABLE = "Interface\\GossipFrame\\AvailableQuestIcon"
local ICON_COMPLETE = "Interface\\GossipFrame\\ActiveQuestIcon"
local ICON_PROGRESS = "SideInProgressquesticon"
-- The parchment a quest giver's list is on, and the plain one where that atlas is missing.
local PARCHMENT_ATLAS, PARCHMENT_FILE = "QuestBG-Parchment", "Interface\\QuestFrame\\QuestBG"
-- The inset's backdrop under a recipe list (ButtonFrameTemplate's inset).
local MARBLE = "Interface\\FrameGeneral\\UI-Background-Marble"

local setArt = ns.Frames.SetArt -- Blizzard's atlas, or a file where this client hasn't it

local function color(name, r, g, b)
    local c = _G[name]
    if c and c.GetRGB then
        return c:GetRGB()
    end
    return r, g, b
end

-- Recipe rows ----------------------------------------------------------------------------------

local function newRecipeRow(stage, parent)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_HEIGHT.recipe)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", 12, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    row.Label = label
    local count = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    count:SetPoint("LEFT", label, "RIGHT", 0, 0)
    row.Count = count
    -- Blizzard's skill-up arrow, which Forever's recipes leave empty, and the lock of a recipe
    -- that can't be made: neither on a sample.
    local skillUps = CreateFrame("Frame", nil, row)
    skillUps:SetSize(1, 1)
    skillUps:SetPoint("LEFT", count, "RIGHT")
    skillUps:Hide()
    row.SkillUps = skillUps
    local lock = row:CreateTexture(nil, "ARTWORK")
    lock:SetSize(16, 16)
    lock:SetPoint("RIGHT", -2, 0)
    lock:Hide()
    row.LockedIcon = lock
    local selected = row:CreateTexture(nil, "BACKGROUND")
    selected:SetAllPoints()
    setArt(selected, RECIPE_SELECTED, TITLE_HIGHLIGHT)
    row.SelectedOverlay = selected
    local hover = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    hover:SetAllPoints()
    setArt(hover, RECIPE_HOVER, TITLE_HIGHLIGHT)
    hover:SetBlendMode("ADD")
    hover:Hide()
    row.HighlightOverlay = hover
    local node = {}
    function node.GetData()
        return { recipeInfo = row.info }
    end
    function row.GetElementData()
        return node
    end
    -- Blizzard's OnEnter: the name white and the row lit; its OnLeave puts them back, and the
    -- modules' hooks after it draw again.
    row:SetScript("OnEnter", function(self)
        self.HighlightOverlay:Show()
        self.Label:SetVertexColor(color("HIGHLIGHT_FONT_COLOR", 1, 1, 1))
        self.Count:SetVertexColor(color("HIGHLIGHT_FONT_COLOR", 1, 1, 1))
    end)
    row:SetScript("OnLeave", function(self)
        self.HighlightOverlay:Hide()
        ns.Previews.Paint(stage.name)
    end)
    return row
end

-- A recipe row as Blizzard's Init draws it: the name in the recipe color (an unlearned one's in
-- DISABLED_FONT_COLOR), the craftable count after it, as wide as the row leaves the name.
local function drawRecipe(row, spec, width)
    local info = spec.info
    row.Label:SetText(info.name or "")
    row.Count:SetText(spec.count and spec.count > 0 and format(" [%d]", spec.count) or "")
    row.Count:SetShown(spec.count ~= nil and spec.count > 0)
    local r, g, b
    if not info.learned or info.disabled then
        r, g, b = color("DISABLED_FONT_COLOR", 0.5, 0.5, 0.5)
    else
        r, g, b = color("PROFESSION_RECIPE_COLOR", 1, 1, 1)
    end
    row.Label:SetTextColor(1, 1, 1)
    row.Label:SetVertexColor(r, g, b)
    row.Count:SetTextColor(1, 1, 1)
    row.Count:SetVertexColor(r, g, b)
    for _, key in ipairs({ "SelectedOverlay", "HighlightOverlay" }) do
        row[key]:SetDesaturated(false)
        row[key]:SetVertexColor(1, 1, 1)
    end
    row.SelectedOverlay:SetShown(spec.selected and true or false)
    row.HighlightOverlay:SetShown(row:IsMouseOver())
    local room = width - 12 - 10 - (row.Count:IsShown() and row.Count:GetStringWidth() or 0)
    local full = row.Label:GetStringWidth()
    row.Label:SetWidth(full < room and full or room)
end

-- Quest rows -------------------------------------------------------------------------------------

local function newGossipRow(_, parent)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_HEIGHT.gossip)
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", 3, 0)
    row.Icon = icon
    local text = row:CreateFontString(nil, "ARTWORK")
    text:SetFontObject(_G.QuestFontNormalSmall or _G.GameFontBlack or _G.GameFontNormal)
    text:SetPoint("LEFT", 23, 0)
    text:SetPoint("RIGHT", -4, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    row:SetFontString(text)
    row:SetHighlightTexture(TITLE_HIGHLIGHT, "ADD")
    local data = {}
    function row.GetElementData()
        return data
    end
    row.data = data
    ---Blizzard's GossipSharedQuestButtonMixin:UpdateTitleForQuest: the title in the list's color,
    ---gray with "(low level)" for a trivial quest, as the client's own format strings write it.
    function row:UpdateTitleForQuest(_, titleText, isIgnored, isTrivial)
        local display = isIgnored and _G.IGNORED_QUEST_DISPLAY or isTrivial and _G.TRIVIAL_QUEST_DISPLAY
            or _G.NORMAL_QUEST_DISPLAY
        self:SetText(ns.IsText(display, true) and format(display, titleText) or titleText)
    end
    return row
end

-- A quest row as Blizzard's Setup draws it: its icon and its title, which its font string fits
-- to the row's width.
local function drawGossip(row, spec, _)
    local info = spec.info
    row.data.buttonType = spec.active and _G.GOSSIP_BUTTON_TYPE_ACTIVE_QUEST or _G.GOSSIP_BUTTON_TYPE_AVAILABLE_QUEST
    row.data.info = info
    row.Icon:SetAlpha(1)
    row.Icon:SetDesaturated(false)
    if not spec.active then
        row.Icon:SetTexture(ICON_AVAILABLE)
    elseif info.isComplete then
        row.Icon:SetTexture(ICON_COMPLETE)
    else
        setArt(row.Icon, ICON_PROGRESS, ICON_AVAILABLE)
    end
    row:UpdateTitleForQuest(info.questID, info.title or "", info.isIgnored, info.isTrivial)
end

-- Gear slots -------------------------------------------------------------------------------------

local function newSlotRow(_, parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(ROW_HEIGHT.slot)
    local button = CreateFrame("Frame", nil, row)
    button:SetSize(SLOT_SIZE, SLOT_SIZE)
    button:SetPoint("LEFT", 2, 0)
    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetTexture(SLOT_EMPTY)
    local icon = button:CreateTexture(nil, "BORDER")
    icon:SetAllPoints()
    button.icon = icon
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetAllPoints()
    border:SetTexture(QUALITY_BORDER)
    button.IconBorder = border
    row.Button = button
    local name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    name:SetPoint("LEFT", button, "RIGHT", 12, 0)
    name:SetPoint("RIGHT", -4, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    row.Name = name
    return row
end

-- A worn item as the character frame's slot draws it: its icon in the quality's border, and its
-- name beside it in the quality's color.
local function drawSlot(row, spec, _)
    local icon = C_Item.GetItemIconByID(spec.id)
    row.Button.icon:SetTexture(icon)
    local color = ns.Colors.Quality(spec.quality)
    row.Button.IconBorder:SetVertexColor(color.r, color.g, color.b)
    local name = C_Item.GetItemNameByID(spec.id)
    if not name and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(spec.id)
    end
    row.Name:SetText(name or "")
    row.Name:SetTextColor(color.r, color.g, color.b)
end

-- Inbox mails -------------------------------------------------------------------------------------

local function newInboxRow(_, parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(ROW_HEIGHT.inbox)
    -- Blizzard's border in two pieces, the left one round the icon.
    local left = row:CreateTexture(nil, "BACKGROUND")
    left:SetTexture(MAIL_BORDER)
    left:SetTexCoord(0, 0.1640625, 0, 0.75)
    left:SetSize(42, 48)
    left:SetPoint("TOPLEFT")
    local right = row:CreateTexture(nil, "BACKGROUND")
    right:SetTexture(MAIL_BORDER)
    right:SetTexCoord(0.1640625, 1, 0, 0.75)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT", 0, -3)
    local button = CreateFrame("Frame", nil, row)
    button:SetSize(SLOT_SIZE, SLOT_SIZE)
    button:SetPoint("TOPLEFT", 4, -3)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    button.Icon = icon
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetAllPoints()
    border:SetTexture(QUALITY_BORDER)
    button.IconBorder = border
    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    count:SetPoint("BOTTOMRIGHT", -5, 2)
    button.Count = count
    row.Button = button
    local sender = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    sender:SetPoint("TOPLEFT", 47, -4)
    sender:SetPoint("RIGHT", -100, 0)
    sender:SetJustifyH("LEFT")
    sender:SetWordWrap(false)
    row.Sender = sender
    local subject = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subject:SetPoint("TOPLEFT", sender, "BOTTOMLEFT", 0, -2)
    subject:SetPoint("RIGHT", -4, 0)
    subject:SetJustifyH("LEFT")
    subject:SetWordWrap(false)
    row.Subject = subject
    local expire = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmallRight")
    expire:SetPoint("TOPRIGHT", -4, -6)
    row.ExpireTime = expire
    return row
end

-- A mail as the inbox draws it: the first item's icon (a letter's without one) and how many, whom
-- it's from, what about, and the days left in green.
local function drawInbox(row, spec, _)
    local icon = spec.item and C_Item.GetItemIconByID(spec.item)
    row.Button.Icon:SetTexture(icon or MAIL_LETTER)
    row.Button.Count:SetText(spec.count and spec.count > 1 and spec.count or "")
    row.Sender:SetText(spec.sender or "")
    row.Subject:SetText(spec.subject or "")
    local days = _G.DAYS_ABBR and format(_G.DAYS_ABBR, spec.days or 30) or tostring(spec.days or 30)
    row.ExpireTime:SetText(days)
    row.ExpireTime:SetTextColor(color("GREEN_FONT_COLOR", 0.1, 1, 0.1))
end

local KINDS = {
    recipe = { new = newRecipeRow, draw = drawRecipe },
    gossip = { new = newGossipRow, draw = drawGossip },
    slot = { new = newSlotRow, draw = drawSlot },
    inbox = { new = newInboxRow, draw = drawInbox },
}

-- The stage ------------------------------------------------------------------------------------------

local function build(stage, frame)
    -- The window: a tooltip's border round a solid background, and over it, above the border's
    -- pieces, its title and the inset the rows are in.
    local box = ns.Frames.StyledBox(frame)
    box:SetPoint("TOPLEFT", WINDOW_PAD, -WINDOW_PAD)
    box:SetPoint("BOTTOMRIGHT", -WINDOW_PAD, WINDOW_PAD)
    ns.Frames.StyleBox(box, true, 100)
    local window = CreateFrame("Frame", nil, box)
    window:SetAllPoints()
    window:SetFrameLevel(box:GetFrameLevel() + 5)
    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -8)
    title:SetPoint("LEFT", 12, 0)
    title:SetPoint("RIGHT", -12, 0)
    title:SetWordWrap(false)
    stage.titleText = title
    local inset = CreateFrame("Frame", nil, window)
    inset:SetPoint("TOPLEFT", 8, -TITLE)
    inset:SetPoint("BOTTOMRIGHT", -8, 8)
    local back = inset:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    stage.insetBack = back
    stage.inset = inset
    stage.pools = {} -- kind -> its rows, made as a page needs them
    stage.rows = {}
end

-- The page's rows as Blizzard draws its list: every one of them there and drawn by its spec, but
-- those only a module adds.
local function reset(stage)
    local preview = stage.preview or {}
    local kind = KINDS[preview.kind] and preview.kind or "recipe"
    local specs = type(preview.rows) == "function" and preview.rows() or {}
    for _, pool in pairs(stage.pools) do
        for _, row in ipairs(pool) do
            row:Hide()
        end
    end
    local pool = stage.pools[kind] or {}
    stage.pools[kind] = pool
    stage.rows = {}
    local width = WIDTH - 2 * WINDOW_PAD - 16 - 2 * INSET
    for index, spec in ipairs(specs) do
        local row = pool[index]
        if not row then
            row = KINDS[kind].new(stage, stage.inset)
            pool[index] = row
        end
        row:SetWidth(width)
        row.spec, row.info = spec, spec.info
        KINDS[kind].draw(row, spec, width)
        row:SetShown(not spec.added)
        stage.rows[index] = row
    end
    local title = preview.title
    if type(title) == "function" then
        title = title()
    end
    stage.titleText:SetText(ns.IsText(title, true) and title or "")
    if kind == "gossip" then
        setArt(stage.insetBack, PARCHMENT_ATLAS, PARCHMENT_FILE)
        stage.insetBack:SetVertexColor(1, 1, 1, 1)
    else
        stage.insetBack:SetTexture(MARBLE, "REPEAT", "REPEAT")
        stage.insetBack:SetHorizTile(true)
        stage.insetBack:SetVertTile(true)
        stage.insetBack:SetVertexColor(1, 1, 1, 1)
    end
    stage.kind = kind
end

-- The rows the modules left shown, from the top, and the stage as tall as they are.
local function after(stage)
    local y, step = INSET, ROW_HEIGHT[stage.kind] or 20
    for _, row in ipairs(stage.rows) do
        if row:IsShown() then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", stage.inset, "TOPLEFT", INSET, -y)
            y = y + step
        end
    end
    local height = 2 * WINDOW_PAD + TITLE + 8 + y + INSET
    if stage.resize and height ~= stage.height then
        stage.resize(height)
    end
end

-- A quest giver's quests ----------------------------------------------------------------------------
-- The made-up quests of the questtracker stage's kind (Previews.lua), as a quest giver offers them,
-- for every part that draws on a quest giver's list: one at the character's level, one a little
-- above it and new to Forever (its ID past original Classic's last), one taken and still in
-- progress, and one so far below it that the game calls it trivial. Levels follow the character's.
-- The others' IDs are under original Classic's last, so no module takes them for Forever's; what a
-- module would ask the quest log about them comes from here instead.
local GIVER_QUESTS = {
    { questID = 7, title = ns.L.PREVIEW_QUEST_5, level = 0 },
    { questID = 100000002, title = ns.L.PREVIEW_QUEST_6, level = 2 },
    { questID = 8, title = ns.L.PREVIEW_QUEST_7, level = 1, active = true },
    { questID = 9, title = ns.L.PREVIEW_QUEST_8, level = -8, isTrivial = true },
}

---The rows of a quest giver's list for a `gossip` preview: `{ info, active }` each, `info` as
---C_GossipInfo gives a quest (`questID`, `title`, `questLevel`, `isTrivial`, `isComplete`).
---@return table[]
function ns.Previews.GiverQuests()
    local level = UnitLevel("player")
    local base = ns.IsNumber(level) and level > 10 and level or 10
    local rows = {}
    for index, quest in ipairs(GIVER_QUESTS) do
        rows[index] = {
            active = quest.active,
            info = { questID = quest.questID, title = quest.title, questLevel = base + quest.level,
                isTrivial = quest.isTrivial or false, isComplete = false, isIgnored = false },
        }
    end
    return rows
end

---A quest giver's window's title: the game's own word for quests.
---@return string?
function ns.Previews.GiverTitle()
    return _G.QUESTS_LABEL or _G.TRACKER_HEADER_QUESTS
end

ns.Previews.NewStage("window", {
    paged = true,
    width = WIDTH,
    height = 180,
    build = build,
    reset = reset,
    after = after,
    -- A row's name may be an item's, which comes in after the first paint.
    events = { "GET_ITEM_INFO_RECEIVED" },
})
