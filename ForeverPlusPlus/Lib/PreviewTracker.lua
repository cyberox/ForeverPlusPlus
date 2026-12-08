-- The quest tracker stage of Lib/Previews.lua: a sample quest tracker, for the Settings pages
-- of the modules that draw on it. Its own file, since Previews.lua was at Lua's limit of 200
-- locals.
local _, ns = ...

local ipairs, pairs, ceil, min, max = ipairs, pairs, math.ceil, math.min, math.max
local CreateFrame, UnitLevel = CreateFrame, UnitLevel

local L = ns.L
local Frames, Previews = ns.Frames, ns.Previews

-- The quest tracker stage -------------------------------------------------------------------------
-- The objective tracker's Quests section with four tracked quests of two zones, shaped as
-- Blizzard's own section is where our modules read it (Blizzard_ObjectiveTrackerModule.lua and
-- Blizzard_ObjectiveTrackerBlock.lua on the `forever` branch), so their code runs on it as it is:
-- `stage.section` has `Header` (with `Text` and `MinimizeButton`), `ContentsFrame`, `firstBlock`,
-- and the numbers its layout goes by (`contentsHeight`, `availableHeight`, `fromHeaderOffsetY`,
-- `fromBlockOffsetY`, `blockOffsetX`); a block has `id`, `HeaderText`, `usedLines` (each `Text`
-- and `objectiveKey`), and `nextBlock`. `stage.blocks` lists them as they were tracked, each with
-- `sample`: `level`, `zone`, `complete`, and `objectives` as C_QuestLog.GetQuestObjectives gives
-- them. `stage.headers` is each quest's zone by ID and `stage.zoneOrder` the zones' order, as
-- Quests.LogHeaders gives the quest log's, and `stage.here` the zone the character is in.
-- `stage.Arrange(blocks)` lays the given blocks out in that order, as the section's own layout
-- anchors them, for a module that sorts or leaves some out. In Combat is the one situation.
-- The first quest's ID is past original Classic's last, for Quest Details' Forever Quest Icons: in
-- the zone the character is in and not finished, so Current Zone Only and Hide Completed Quests
-- keep it in the sample. The quests have no map buttons.

local TRACKER_WIDTH = 248 -- near the tracker's own, less the room its map buttons take
local TRACKER_INSET = 36 -- around the section: a box's padding and border reach past it
local TRACKER_HEADER, TRACKER_LINE_GAP, TRACKER_DASH = 25, 2, 12
local TRACKER_HEADER_ATLAS = "ui-questtracker-secondary-objective-header"
local TRACKER_COLLAPSE_ATLAS = "ui-questtrackerbutton-secondary-collapse"
-- OBJECTIVE_TRACKER_COLOR's Header, Normal, and Complete.
local TRACKER_TITLE, TRACKER_TEXT, TRACKER_DONE = { 0.75, 0.61, 0 }, { 0.8, 0.8, 0.8 }, { 0.6, 0.6, 0.6 }

-- The quests as tracked: a title, the zone it's in (1 or 2), its level against the character's,
-- and its objectives, { text, have, need } each. One without is ready to turn in.
local TRACKER_QUESTS = {
    { id = 100000001, title = L.PREVIEW_QUEST_1, zone = 1, level = 0, objectives = {
        { L.PREVIEW_QUEST_1_A, 3, 8 }, { L.PREVIEW_QUEST_1_B, 6, 6 } } },
    { id = -1, title = L.PREVIEW_QUEST_2, zone = 2, level = 3, objectives = {
        { L.PREVIEW_QUEST_2_A, 1, 5 } } },
    { id = -2, title = L.PREVIEW_QUEST_3, zone = 1, level = -4 },
    { id = -3, title = L.PREVIEW_QUEST_4, zone = 2, level = -1, objectives = {
        { L.PREVIEW_QUEST_4_A, 7, 10 } } },
}
local TRACKER_ZONES = {
    { map = ns.GameData.Map(1429, "Elwynn Forest"), name = "Elwynn Forest" },
    { map = ns.GameData.Map(1436, "Westfall"), name = "Westfall" },
}

-- One of the tracker's font objects, or the font it's made from on a client without it.
local function trackerFont(name)
    return _G[name] or _G.GameFontNormal
end

local function trackerText(parent, font)
    local text = parent:CreateFontString(nil, "ARTWORK")
    text:SetFontObject(trackerFont(font))
    text:SetJustifyH("LEFT")
    text.font = font
    return text
end

-- A quest under the mouse has its title and objectives brighter, by as much as the tracker's
-- highlight colors are over its plain ones (OBJECTIVE_TRACKER_COLOR's HeaderHighlight over
-- Header, a third more), whatever color a module gave them. `block.lit` keeps the colors to put
-- back; a paint forgets it, having put every color back itself.
local TRACKER_LIFT = 4 / 3

local function lightBlock(block, on)
    if on == (block.lit ~= nil) then
        return
    end
    if not on then
        for text, color in pairs(block.lit) do
            text:SetTextColor(color[1], color[2], color[3])
        end
        block.lit = nil
        return
    end
    block.lit = {}
    local function lift(text)
        local r, g, b = text:GetTextColor()
        block.lit[text] = { r, g, b }
        text:SetTextColor(min(1, r * TRACKER_LIFT), min(1, g * TRACKER_LIFT), min(1, b * TRACKER_LIFT))
    end
    lift(block.HeaderText)
    for _, line in ipairs(block.usedLines) do
        lift(line.Text)
        if line.Dash then
            lift(line.Dash)
        end
    end
end

local function buildTracker(stage, frame)
    local section = CreateFrame("Frame", nil, frame)
    section:SetPoint("TOP", 0, -TRACKER_INSET)
    section:SetWidth(TRACKER_WIDTH)
    section.fromHeaderOffsetY, section.fromBlockOffsetY, section.blockOffsetX = -10, -10, 20
    section.bottomSpacing, section.availableHeight = 0, 10000
    local header = CreateFrame("Frame", nil, section)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(TRACKER_HEADER)
    if Frames.HasAtlas(TRACKER_HEADER_ATLAS) then
        local art = header:CreateTexture(nil, "BACKGROUND")
        art:SetAtlas(TRACKER_HEADER_ATLAS)
        art:SetPoint("TOPLEFT", -6, 4)
        art:SetPoint("BOTTOMRIGHT", 6, -8)
    end
    header.Text = trackerText(header, "ObjectiveTrackerHeaderFont")
    header.Text:SetPoint("LEFT", 7, 0)
    local quests = _G.TRACKER_HEADER_QUESTS
    header.Text:SetText(ns.IsText(quests, true) and quests or "Quests")
    local minimize = CreateFrame("Frame", nil, header)
    minimize:SetSize(16, 16)
    minimize:SetPoint("RIGHT", -4, 0)
    if Frames.HasAtlas(TRACKER_COLLAPSE_ATLAS) then
        local art = minimize:CreateTexture(nil, "ARTWORK")
        art:SetAtlas(TRACKER_COLLAPSE_ATLAS)
        art:SetAllPoints()
    end
    header.MinimizeButton = minimize
    section.Header = header
    local contents = CreateFrame("Frame", nil, section)
    contents:SetPoint("TOPLEFT", header, "BOTTOMLEFT")
    contents:SetPoint("BOTTOMRIGHT")
    section.ContentsFrame = contents
    stage.section = section
    stage.texts = { header.Text } -- every text in a tracker font, with `font`, the object's name

    local zones = {}
    stage.zoneOrder = {}
    for index, zone in ipairs(TRACKER_ZONES) do
        zones[index] = ns.WorldMap.MapName(zone.map, zone.name)
        stage.zoneOrder[zones[index]] = index
    end
    stage.here = zones[1]
    stage.headers = {}
    stage.blocks = {}
    local base = max(UnitLevel("player") or 0, 10)
    local ready = _G.QUEST_WATCH_QUEST_READY
    local width = TRACKER_WIDTH - section.blockOffsetX
    for index, quest in ipairs(TRACKER_QUESTS) do
        local block = CreateFrame("Frame", nil, contents)
        block.id = quest.id
        block:EnableMouse(true)
        block:SetScript("OnEnter", function(self)
            lightBlock(self, true)
        end)
        block:SetScript("OnLeave", function(self)
            lightBlock(self, false)
        end)
        local level = base + quest.level
        local sample = { level = level, zone = zones[quest.zone], complete = not quest.objectives,
            title = ns.Quests.LevelTag(nil, level) .. " " .. quest.title, objectives = {} }
        block.sample = sample
        stage.headers[quest.id] = sample.zone
        local title = trackerText(block, "ObjectiveTrackerHeaderFont")
        title:SetPoint("TOPLEFT")
        title:SetWidth(width)
        title:SetWordWrap(false)
        block.HeaderText = title
        stage.texts[#stage.texts + 1] = title
        block.usedLines = {}
        local lines = quest.objectives or { { ns.IsText(ready, true) and ready or "Ready for turn-in" } }
        for key, objective in ipairs(lines) do
            local have, need = objective[2], objective[3]
            local text = trackerText(block, "ObjectiveTrackerLineFont")
            text:SetWidth(width - TRACKER_DASH)
            local line = { Text = text, base = need and format(objective[1], have, need) or objective[1] }
            if need then
                line.objectiveKey = key
                line.Dash = trackerText(block, "ObjectiveTrackerLineFont")
                line.Dash:SetText("-")
                stage.texts[#stage.texts + 1] = line.Dash
                sample.objectives[key] = { numFulfilled = have, numRequired = need, finished = have >= need }
            end
            block.usedLines[key] = line
            stage.texts[#stage.texts + 1] = text
        end
        stage.blocks[index] = block
    end

    ---Lays `blocks` out in that order as the section's own layout does, and hides the rest.
    ---@param blocks table[]
    function stage.Arrange(blocks)
        for _, block in ipairs(stage.blocks) do
            block:Hide()
            block.nextBlock = nil
        end
        section.firstBlock = blocks[1]
        local height = TRACKER_HEADER
        local above
        for index, block in ipairs(blocks) do
            block.nextBlock = blocks[index + 1]
            local y = block.HeaderText:GetStringHeight()
            for key = 1, #block.usedLines do
                local line = block.usedLines[key]
                y = y + TRACKER_LINE_GAP
                line.Text:ClearAllPoints()
                line.Text:SetPoint("TOPLEFT", TRACKER_DASH, -y)
                if line.Dash then
                    line.Dash:ClearAllPoints()
                    line.Dash:SetPoint("TOPLEFT", 0, -y)
                end
                y = y + line.Text:GetStringHeight()
            end
            block:SetHeight(y)
            block:ClearAllPoints()
            local offset = above and section.fromBlockOffsetY or section.fromHeaderOffsetY
            block:SetPoint("TOP", above or contents, above and "BOTTOM" or "TOP", 0, offset)
            block:SetPoint("LEFT", section.blockOffsetX, 0)
            block:SetPoint("RIGHT")
            block:Show()
            height = height - offset + y
            above = block
        end
        section.contentsHeight = height
        section:SetHeight(height + section.bottomSpacing)
    end
end

-- Every quest as Blizzard draws it: titles in the tracker's gold, or their difficulty's color
-- with the game's own setting on, and each text in its font object as that is now.
local function resetTracker(stage)
    for _, text in ipairs(stage.texts) do
        local font = trackerFont(text.font)
        text:SetFontObject(font)
        local file, size, flags = font:GetFont()
        if file and size then
            text:SetFont(file, size, flags)
        end
        text:SetAlpha(1)
    end
    local byDifficulty = C_CVar.GetCVarBool("showQuestDifficultyColor") and GetQuestDifficultyColor
    for _, block in ipairs(stage.blocks) do
        local sample = block.sample
        local title = block.HeaderText
        block.lit = nil
        title:SetText(sample.title)
        local color = byDifficulty and GetQuestDifficultyColor(sample.level)
        if color then
            title:SetTextColor(color.r, color.g, color.b)
        else
            title:SetTextColor(TRACKER_TITLE[1], TRACKER_TITLE[2], TRACKER_TITLE[3])
        end
        for key, line in ipairs(block.usedLines) do
            local objective = sample.objectives[key]
            local gray = objective and objective.finished and TRACKER_DONE or TRACKER_TEXT
            line.Text:SetText(line.base)
            line.Text:SetTextColor(gray[1], gray[2], gray[3])
            if line.Dash then
                line.Dash:SetTextColor(gray[1], gray[2], gray[3])
            end
        end
    end
    stage.section:SetAlpha(1)
    stage.Arrange(stage.blocks)
end

Previews.NewStage("questtracker", {
    tab = L.QUESTTRACKER_TITLE,
    tall = true,
    width = 400,
    height = 300,
    situations = {
        { "combat", L.PREVIEW_COMBAT, false },
    },
    build = buildTracker,
    reset = resetTracker,
    -- The stage as tall as the section the modules left: fewer quests, or headers between them.
    after = function(stage)
        local height = ceil(stage.section:GetHeight()) + 2 * TRACKER_INSET
        if stage.resize and height ~= stage.height then
            stage.resize(height)
        end
        -- The quest under the mouse is lit again, over whatever colors the modules left.
        for _, block in ipairs(stage.blocks) do
            if block:IsShown() and block:IsMouseOver() then
                lightBlock(block, true)
            end
        end
    end,
})
