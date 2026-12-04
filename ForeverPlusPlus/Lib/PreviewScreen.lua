-- The screen stage of Lib/Previews.lua: a small sketch of the whole screen, each of Blizzard's
-- frames drawn in miniature where it sits by default, for the Settings pages of the modules that
-- hide, fade, or show those frames, which their own code decides for. Its own file, since
-- Previews.lua is at Lua's limit of 200 locals.
--
-- The sketch is 16 by 9, with the frames where Mainline's Modern layout puts them on a 1920 by
-- 1080 screen (Blizzard_EditMode's preset layouts, from memory of Mainline, and Forever's own
-- frames, the swing timer and the bug report button, where they show in game): Unverified to the
-- pixel, and a frame moved in Edit Mode is still drawn at its default place. A frame is drawn as
-- what it is, not as a named box: a row of slots for a bar, a portrait and two bars for a unit
-- frame, lines for the chat and the tracker. Its name is its tooltip. Seen in game (2026-12-03),
-- names written in the boxes were too big for the small ones and ran over their neighbours. A
-- faint copy stays where a frame is when a module hides it, so the place still reads.
--
-- Every piece is placed on whole screen pixels (`PixelUtil`), again whenever the sketch's scale
-- changes: a page draws the stage at its own scale, where a line one unit thick would come out
-- one pixel here and two there.
--
-- What our code draws on:
-- - `stage.boxes`, each frame by its key: `minimap`, `tracker`, `chat`, `bar1` and `bar2` (Action
--   Bars 1 and 2), `stance`, `player`, `target`, `micro`, `bags`, `meter` (the damage meter),
--   `swing`, `zone`, `errors`, and `beta` (the bug report button, only on a client that has it).
-- - `stage.Fade(key, alpha)` dims one: what several modules give one frame multiplies, as an alpha
--   of ours does over Blizzard's own showing and hiding. `reset` puts every one back at 1.
-- - `stage.Over(key)`: whether the mouse counts as over one, the real mouse or Mouse Over.
-- - `stage.zoneLines`, the zone text's three lines by Hide Zone Text's keys (`textZone`,
--   `textSubzone`, `textPvp`), and `stage.errorLines`, three red errors as the game words them,
--   each `{ id, text, fontString }`: one of using an ability, one of another kind, and one always
--   worth seeing. A module fades a line with its font string's alpha.
-- - `stage.EditBoxes()`: Edit Mode's box over every frame, as Blizzard draws them while Edit Mode
--   is open (Lib/EditMode's `SampleBox`, the minimap's picked), shown until the next `reset`.
-- Mouse Over and In Combat are the situations, both off at first.
local _, ns = ...

local _G, ipairs, pairs, type, format = _G, ipairs, pairs, type, string.format
local CreateFrame, C_Map, GameTooltip = CreateFrame, C_Map, GameTooltip

local L = ns.L

local WIDTH, HEIGHT = 400, 225
local SCREEN_W, SCREEN_H = 384, 216 -- the sketch, 16 by 9
local GHOST = 0.16 -- the copy left where a hidden frame is
local EDIT_SCALE = 0.4 -- Edit Mode's box art, on the sketch's small frames
local LINE_HEIGHT = 11 -- a line of the zone text or the errors
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- What each frame is drawn as: `draw(put, width, height)`, with `put(x, y, width, height, r, g, b,
-- a, round)` a piece of it, from its top left corner.

-- A row of `count` slots, square unless given a width.
local function slots(count, slot)
    return function(put, width, height)
        local size = slot or height
        local gap = (width - count * size) / (count - 1)
        for index = 0, count - 1 do
            put(index * (size + gap), 0, size, height, 0.8, 0.8, 0.8, 0.4)
        end
    end
end

-- A unit frame: its portrait, and the health and power bars beside it. The target's is mirrored.
local function unit(mirrored)
    return function(put, width, height)
        local bars = width - height - 2
        local x = mirrored and 0 or height + 2
        put(mirrored and width - height or 0, 0, height, height, 0.8, 0.8, 0.8, 0.45, true)
        put(x, height * 0.2, bars, height * 0.3, 0.1, 0.75, 0.1, 0.85)
        put(x, height * 0.56, bars, height * 0.22, 0.2, 0.4, 0.95, 0.85)
    end
end

local function minimap(put, width, height)
    put(0, 0, width, height, 0.85, 0.7, 0.3, 0.9, true)
    put(2, 2, width - 4, height - 4, 0.2, 0.3, 0.18, 1, true)
end

-- Two quests: a gold title each, and their objectives.
local function tracker(put, width)
    local y = 0
    for _ = 1, 2 do
        put(0, y, width * 0.7, 3, 1, 0.82, 0, 0.75)
        y = y + 8
        for _, share in ipairs({ 0.9, 0.6, 0.75 }) do
            put(5, y, (width - 5) * share, 2, 0.9, 0.9, 0.9, 0.45)
            y = y + 6
        end
        y = y + 6
    end
end

-- The chat window: its tab, its dark ground, and some lines.
local function chat(put, width, height)
    put(0, -6, 26, 5, 1, 1, 1, 0.2)
    put(0, 0, width, height, 0, 0, 0, 0.4)
    for index, share in ipairs({ 0.75, 0.5, 0.85, 0.4, 0.65 }) do
        put(4, 1 + index * 7, (width - 8) * share, 2, 0.9, 0.9, 0.9, 0.45)
    end
end

-- The damage meter: its header, and a bar per player in their class's color.
local METER_BARS = {
    { 1, 0.78, 0.61, 0.43 },
    { 0.8, 0.25, 0.78, 0.92 },
    { 0.55, 0.67, 0.83, 0.45 },
    { 0.35, 1, 0.96, 0.41 },
}
local function meter(put, width, height)
    put(0, 0, width, height, 0, 0, 0, 0.4)
    put(0, 0, width, 6, 1, 1, 1, 0.18)
    for index, bar in ipairs(METER_BARS) do
        put(2, 1 + index * 8, (width - 4) * bar[1], 6, bar[2], bar[3], bar[4], 0.75)
    end
end

local function swing(put, width, height)
    put(0, 0, width, height, 0, 0, 0, 0.5)
    put(0, 0, width * 0.6, height, 1, 1, 1, 0.65)
end

local function button(put, width, height)
    put(0, 0, width, height, 0.9, 0.75, 0.2, 0.55)
end

-- Each frame: its key, where it is on the sketch (`at`: left, top, width, height), its name, and
-- what it's drawn as. The zone text and the errors are their lines.
local BOXES = {
    { "minimap", at = { 338, 6, 38, 38 }, name = L.MINIMAP_TITLE, draw = minimap },
    { "tracker", at = { 322, 56, 56, 70 }, name = L.FOREVERQUESTICONS_TRACKER, draw = tracker },
    { "chat", at = { 6, 150, 92, 44 }, name = L.CHATWINDOW_TITLE, draw = chat },
    { "bar2", at = { 134, 186, 116, 8 }, name = format(L.LAYOUTVIS_ACTION_BAR, 2), draw = slots(12) },
    { "bar1", at = { 134, 197, 116, 8 }, name = format(L.LAYOUTVIS_ACTION_BAR, 1), draw = slots(12) },
    { "stance", at = { 134, 175, 28, 7 }, name = L.PREVIEW_STANCE_BAR, draw = slots(3) },
    { "player", at = { 88, 142, 52, 18 }, name = L.HIDEUNITFRAMES_PLAYER, draw = unit(false) },
    { "target", at = { 244, 142, 52, 18 }, name = L.HIDEUNITFRAMES_TARGET, draw = unit(true) },
    { "micro", at = { 316, 203, 62, 7 }, name = L.HIDEMENUBARS_MICRO, draw = slots(10, 5) },
    { "bags", at = { 338, 191, 40, 7 }, name = L.HIDEMENUBARS_BAGS, draw = slots(5) },
    { "meter", at = { 310, 138, 56, 42 }, name = L.LAYOUTVIS_DAMAGE_METER, draw = meter },
    { "swing", at = { 170, 128, 44, 5 }, name = L.LAYOUTVIS_SWING_TIMER, draw = swing },
    { "zone", at = { 72, 20, 240, 3 * LINE_HEIGHT } },
    { "errors", at = { 72, 60, 240, 3 * LINE_HEIGHT } },
    { "beta", at = { 6, 6, 14, 14 }, name = L.HIDEBETAFEEDBACK_BUTTON, draw = button },
}
-- Hide Zone Text's lines, by its option names, in the zone text's colors (ZoneText.lua's).
local ZONE_LINES = {
    { "textZone", L.HIDEZONETEXT_ZONE, { 1, 0.82, 0 } },
    { "textSubzone", L.HIDEZONETEXT_SUBZONE, { 1, 0.82, 0 } },
    { "textPvp", L.HIDEZONETEXT_PVP, { 1, 0.1, 0.1 } },
}
-- The errors, by the names the game knows them by: out of range (an ability's), not while mounted
-- (another kind), and a full inventory (one worth seeing).
local ERRORS = { "ERR_SPELL_OUT_OF_RANGE", "ERR_NOT_WHILE_MOUNTED", "ERR_INV_FULL" }

-- A font a little smaller than Blizzard's small one where the client has it.
local function smallFont()
    return _G.GameFontHighlightExtraSmall or _G.GameFontHighlightSmall
end

-- A region's place on `parent`, kept so it can be put on whole pixels (snap).
local function place(stage, region, parent, x, y, width, height)
    stage.placed[#stage.placed + 1] = { region, parent, x, y, width, height }
end

-- Every placed region on whole screen pixels, at the scale the sketch is drawn at now.
local function snap(stage)
    local scale = stage.screen:GetEffectiveScale()
    if scale == stage.snapped then
        return
    end
    stage.snapped = scale
    local util = _G.PixelUtil
    for _, entry in ipairs(stage.placed) do
        local region, parent, x, y, width, height = entry[1], entry[2], entry[3], entry[4], entry[5], entry[6]
        if util then
            util.SetPoint(region, "TOPLEFT", parent, "TOPLEFT", x, -y)
            util.SetSize(region, width, height, 1, 1)
        else
            region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
            region:SetSize(width, height)
        end
    end
end

-- A frame's pieces on `frame`, by its `draw`.
local function drawOn(stage, frame, def)
    local level = 0
    def.draw(function(x, y, width, height, r, g, b, a, round)
        -- In the order they're put: a later piece is over an earlier one.
        local texture = frame:CreateTexture(nil, "ARTWORK", nil, level < 7 and level or 7)
        level = level + 1
        texture:SetColorTexture(r, g, b, a)
        if round then
            local mask = frame:CreateMaskTexture()
            mask:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetAllPoints(texture)
            texture:AddMaskTexture(mask)
        end
        place(stage, texture, frame, x, y, width, height)
    end, def.at[3], def.at[4])
end

-- The mouse over a frame: it says so, the sketch is drawn again, and its name is its tooltip.
local function hoverable(stage, box, name)
    box:EnableMouse(true)
    box:SetScript("OnEnter", function(self)
        stage.hovered = self
        ns.Previews.Paint(stage.name)
        if name then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(name, 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    box:SetScript("OnLeave", function(self)
        if stage.hovered == self then
            stage.hovered = nil
        end
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
        ns.Previews.Paint(stage.name)
    end)
end

local function newLines(box, count)
    local lines = {}
    for index = 1, count do
        local text = box:CreateFontString(nil, "OVERLAY")
        text:SetFontObject(smallFont())
        text:SetPoint("TOP", box, "TOP", 0, -(index - 1) * LINE_HEIGHT)
        text:SetSize(box:GetWidth(), LINE_HEIGHT)
        text:SetWordWrap(false)
        lines[index] = text
    end
    return lines
end

local function build(stage, frame)
    local screen = CreateFrame("Frame", nil, frame)
    screen:SetSize(SCREEN_W, SCREEN_H)
    screen:SetPoint("CENTER")
    stage.screen, stage.placed = screen, {}
    local back = screen:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.08, 0.1, 0.08, 0.9)
    -- The screen's edge, a pixel thick.
    for _, edge in ipairs({ { 0, 0, SCREEN_W, 1 }, { 0, SCREEN_H - 1, SCREEN_W, 1 }, { 0, 0, 1, SCREEN_H },
        { SCREEN_W - 1, 0, 1, SCREEN_H } }) do
        local line = screen:CreateTexture(nil, "BORDER")
        line:SetColorTexture(1, 1, 1, 0.25)
        place(stage, line, screen, edge[1], edge[2], edge[3], edge[4])
    end

    stage.boxes = {}
    for _, def in ipairs(BOXES) do
        -- Where it is, faintly, under the frame: left when the frame is hidden.
        local at = def.at
        local ghost = CreateFrame("Frame", nil, screen)
        ghost:SetAlpha(GHOST)
        place(stage, ghost, screen, at[1], at[2], at[3], at[4])
        local box = CreateFrame("Frame", nil, screen)
        box:SetFrameLevel(ghost:GetFrameLevel() + 1)
        box:SetSize(at[3], at[4]) -- for what's laid out in it before the first snap
        place(stage, box, screen, at[1], at[2], at[3], at[4])
        if def.draw then
            drawOn(stage, ghost, def)
            drawOn(stage, box, def)
        end
        box.ghost = ghost
        box.alpha = 1
        hoverable(stage, box, def.name)
        stage.boxes[def[1]] = box
    end

    stage.zoneLines = {}
    for index, text in ipairs(newLines(stage.boxes.zone, #ZONE_LINES)) do
        local line = ZONE_LINES[index]
        text:SetText(line[2])
        text:SetTextColor(line[3][1], line[3][2], line[3][3])
        stage.zoneLines[line[1]] = text
    end
    -- The zone's own name on its line where the game has it.
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(ns.GameData.Map(1429, "Elwynn Forest"))
    if info and info.name then
        stage.zoneLines.textZone:SetText(info.name)
    end

    stage.errorLines = {}
    for index, text in ipairs(newLines(stage.boxes.errors, #ERRORS)) do
        local id = ERRORS[index]
        local message = _G[id]
        text:SetText(type(message) == "string" and message or id)
        text:SetTextColor(1, 0.1, 0.1)
        stage.errorLines[index] = { id = id, text = message, fontString = text }
    end

    ---Dims a frame by `alpha`, over what other modules gave it.
    ---@param key string
    ---@param alpha number
    function stage.Fade(key, alpha)
        local box = stage.boxes[key]
        if box then
            box.alpha = box.alpha * alpha
            box:SetAlpha(box.alpha)
        end
    end

    ---Whether the mouse counts as over a frame: it is, or Mouse Over is ticked.
    ---@param key string
    ---@return boolean
    function stage.Over(key)
        return stage.situation.mouseover and true or (stage.hovered ~= nil and stage.hovered == stage.boxes[key])
    end

    local editBoxes
    ---Edit Mode's box over every frame, as Blizzard draws them while Edit Mode is open, the
    ---minimap's picked (gold). Shown until the next reset.
    ---@return table[] selections
    function stage.EditBoxes()
        if not editBoxes then
            editBoxes = {}
            for _, def in ipairs(BOXES) do
                editBoxes[#editBoxes + 1] = ns.EditMode.SampleBox(stage.boxes[def[1]], def[1] == "minimap",
                    EDIT_SCALE)
            end
        end
        for _, selection in ipairs(editBoxes) do
            selection:Show()
        end
        return editBoxes
    end
    function stage.HideEditBoxes()
        for _, selection in ipairs(editBoxes or {}) do
            selection:Hide()
        end
    end
end

-- The screen as Blizzard draws it: every frame and line there, and no Edit Mode. The bug report
-- button only on a client that has it.
local function reset(stage)
    snap(stage)
    for _, box in pairs(stage.boxes) do
        box.alpha = 1
        box:SetAlpha(1)
    end
    local beta = _G.PTR_IssueReporter ~= nil
    stage.boxes.beta:SetShown(beta)
    stage.boxes.beta.ghost:SetShown(beta)
    for _, text in pairs(stage.zoneLines) do
        text:SetAlpha(1)
    end
    for _, line in ipairs(stage.errorLines) do
        line.fontString:SetAlpha(1)
    end
    stage.HideEditBoxes()
end

ns.Previews.NewStage("screen", {
    width = WIDTH,
    height = HEIGHT,
    situations = {
        { "mouseover", L.PREVIEW_MOUSEOVER, false },
        { "combat", L.PREVIEW_COMBAT, false },
    },
    build = build,
    reset = reset,
})
