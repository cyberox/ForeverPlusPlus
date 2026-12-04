-- The screen stage of Lib/Previews.lua: a small sketch of the whole screen, each of Blizzard's
-- frames a labeled box where it sits by default, for the Settings pages of the modules that hide,
-- fade, or show those frames, which their own code decides for. Its own file, since Previews.lua
-- is at Lua's limit of 200 locals.
--
-- The sketch is 16 by 9, with the boxes where Mainline's Modern layout puts the frames on a 1920 by
-- 1080 screen (Blizzard_EditMode's preset layouts, from memory of Mainline, and Forever's own
-- frames, the swing timer and the bug report button, where they show in game): Unverified to the
-- pixel, and a frame moved in Edit Mode is still drawn at its default place. Each box is softly
-- outlined and named with the words the modules already use for it; a faint outline stays where it
-- is when a module hides it, so the place still reads.
--
-- What our code draws on:
-- - `stage.boxes`, each box by its key: `minimap`, `tracker`, `chat`, `bar1` and `bar2` (Action
--   Bars 1 and 2), `stance`, `player`, `target`, `micro`, `bags`, `meter` (the damage meter),
--   `swing`, `zone`, `errors`, and `beta` (the bug report button, only on a client that has it).
-- - `stage.Fade(key, alpha)` dims a box: what several modules give one box multiplies, as an alpha
--   of ours does over Blizzard's own showing and hiding. `reset` puts every box back at 1.
-- - `stage.Over(key)`: whether the mouse counts as over a box, the real mouse or Mouse Over.
-- - `stage.zoneLines`, the zone text's three lines by Hide Zone Text's keys (`textZone`,
--   `textSubzone`, `textPvp`), and `stage.errorLines`, three red errors as the game words them,
--   each `{ id, text, fontString }`: one of using an ability, one of another kind, and one always
--   worth seeing. A module fades a line with its font string's alpha.
-- - `stage.EditBoxes()`: Edit Mode's box over every frame, as Blizzard draws them while Edit Mode
--   is open (Lib/EditMode's `SampleBox`, the minimap's picked), shown until the next `reset`.
-- Mouse Over and In Combat are the situations, both off at first.
local _, ns = ...

local _G, ipairs, pairs, type, format = _G, ipairs, pairs, type, string.format
local CreateFrame, C_Map = CreateFrame, C_Map

local L = ns.L

local WIDTH, HEIGHT = 400, 225
local SCREEN_W, SCREEN_H = 384, 216 -- the sketch, 16 by 9
local GHOST = 0.12 -- the outline left where a hidden box is
local EDIT_SCALE = 0.4 -- Edit Mode's box art, on the sketch's small boxes

-- Each box: its key, where it is as shares of the screen (left, top, width, height), and its
-- name. The zone text and the errors are named by their lines.
local BOXES = {
    { "minimap", 0.885, 0.015, 0.105, 0.2, name = L.MINIMAP_TITLE },
    { "tracker", 0.84, 0.26, 0.15, 0.36, name = L.FOREVERQUESTICONS_TRACKER },
    { "chat", 0.015, 0.68, 0.23, 0.22, name = L.CHATWINDOW_TITLE },
    { "bar2", 0.35, 0.87, 0.3, 0.045, name = format(L.LAYOUTVIS_ACTION_BAR, 2) },
    { "bar1", 0.35, 0.925, 0.3, 0.05, name = format(L.LAYOUTVIS_ACTION_BAR, 1) },
    { "stance", 0.35, 0.82, 0.11, 0.04, name = L.PREVIEW_STANCE_BAR },
    { "player", 0.225, 0.675, 0.12, 0.095, name = L.HIDEUNITFRAMES_PLAYER },
    { "target", 0.655, 0.675, 0.12, 0.095, name = L.HIDEUNITFRAMES_TARGET },
    { "micro", 0.82, 0.945, 0.17, 0.04, name = L.HIDEMENUBARS_MICRO },
    { "bags", 0.885, 0.895, 0.105, 0.04, name = L.HIDEMENUBARS_BAGS },
    { "meter", 0.8, 0.66, 0.15, 0.2, name = L.LAYOUTVIS_DAMAGE_METER },
    { "swing", 0.44, 0.6, 0.12, 0.03, name = L.LAYOUTVIS_SWING_TIMER },
    { "zone", 0.3, 0.12, 0.4, 0.11 },
    { "errors", 0.3, 0.27, 0.4, 0.1 },
    { "beta", 0.015, 0.03, 0.07, 0.07, name = L.HIDEBETAFEEDBACK_BUTTON },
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

local function outline(frame, alpha, layer)
    local edges = {}
    for index, points in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
        { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local edge = frame:CreateTexture(nil, layer or "BORDER")
        edge:SetColorTexture(1, 1, 1, alpha)
        edge:SetPoint(points[1])
        edge:SetPoint(points[2])
        if index <= 2 then
            edge:SetHeight(1)
        else
            edge:SetWidth(1)
        end
        edges[index] = edge
    end
    return edges
end

-- The mouse over a box: it says so, and the sketch is drawn again.
local function hoverable(stage, box)
    box:EnableMouse(true)
    box:SetScript("OnEnter", function(self)
        stage.hovered = self
        ns.Previews.Paint(stage.name)
    end)
    box:SetScript("OnLeave", function(self)
        if stage.hovered == self then
            stage.hovered = nil
        end
        ns.Previews.Paint(stage.name)
    end)
end

local function newLines(box, count)
    local lines = {}
    for index = 1, count do
        local text = box:CreateFontString(nil, "OVERLAY")
        text:SetFontObject(smallFont())
        text:SetPoint("TOP", box, "TOP", 0, -3 - (index - 1) * 11)
        text:SetWidth(box:GetWidth() - 4)
        text:SetWordWrap(false)
        lines[index] = text
    end
    return lines
end

local function build(stage, frame)
    local screen = CreateFrame("Frame", nil, frame)
    screen:SetSize(SCREEN_W, SCREEN_H)
    screen:SetPoint("CENTER")
    local back = screen:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.1, 0.12, 0.1, 0.9)
    outline(screen, 0.25)

    stage.boxes = {}
    for _, def in ipairs(BOXES) do
        local key, name = def[1], def.name
        local x, y, w, h = def[2] * SCREEN_W, def[3] * SCREEN_H, def[4] * SCREEN_W, def[5] * SCREEN_H
        -- Where it is, outlined faintly, under the box: left when the box is hidden.
        local ghost = CreateFrame("Frame", nil, screen)
        ghost:SetSize(w, h)
        ghost:SetPoint("TOPLEFT", x, -y)
        outline(ghost, GHOST)
        local box = CreateFrame("Frame", nil, screen)
        box:SetSize(w, h)
        box:SetPoint("TOPLEFT", x, -y)
        box:SetFrameLevel(ghost:GetFrameLevel() + 1)
        local fill = box:CreateTexture(nil, "BACKGROUND")
        fill:SetAllPoints()
        fill:SetColorTexture(1, 1, 1, 0.07)
        outline(box, 0.4)
        if name then
            local label = box:CreateFontString(nil, "OVERLAY")
            label:SetFontObject(smallFont())
            label:SetTextColor(0.85, 0.85, 0.85)
            label:SetPoint("CENTER")
            label:SetWidth(w + 16)
            label:SetText(name)
        end
        box.ghost = ghost
        box.alpha = 1
        hoverable(stage, box)
        stage.boxes[key] = box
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

    ---Dims a box by `alpha`, over what other modules gave it.
    ---@param key string
    ---@param alpha number
    function stage.Fade(key, alpha)
        local box = stage.boxes[key]
        if box then
            box.alpha = box.alpha * alpha
            box:SetAlpha(box.alpha)
        end
    end

    ---Whether the mouse counts as over a box: it is, or Mouse Over is ticked.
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

-- The screen as Blizzard draws it: every box and line there, and no Edit Mode. The bug report
-- button only on a client that has it.
local function reset(stage)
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
