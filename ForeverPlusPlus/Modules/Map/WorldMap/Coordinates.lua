-- Coordinates, a part of World Map: the player's and the cursor's coordinates on the world map.
-- Forever's map already has them (Blizzard's coordinates panel, shown by its own checkboxes under
-- Settings > Gameplay > Interface > Coordinates), so this leaves which ones show, and tenths, to
-- those, and moves Blizzard's text into the map's title bar: the player's on the left, the
-- cursor's on the right, either side of the title. Ideas from Leatrix Maps' coordinates; none of
-- its code.
local _, ns = ...

local ipairs, max, min, floor, format, setmetatable = ipairs, math.max, math.min, math.floor, string.format, setmetatable
local CreateFrame, GetCVarBool = CreateFrame, GetCVarBool

local L = ns.L

-- Blizzard's checkboxes for the player's and the cursor's coordinates on the map, and tenths.
local MAP_CVARS = ns.WorldMap.COORDS_CVARS

-- Defaults here are for a client without the CVars; Core reads the client's own.
local module = ns.modules.WorldMap:NewPart({
    key = "coordinates", name = L.COORDS_TITLE, description = L.COORDS_DESC,
    section = L.COORDS_TITLE,
}, {
    coordsPlayer = true,
    coordsCursor = true,
    coordsTenths = false,
    coordsOutline = "global", -- our lines: ns.Fonts.GLOBAL, Text Style's, else the game font's own
    coordsSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})

-- Blizzard's own checkboxes, here too: each reads and sets the CVar (`cvar`), so this part's rows
-- follow them and there's nothing of ours to keep in step.
module:AddOptions({
    { key = "coordsPlayer", name = L.COORDS_PLAYER, description = L.COORDS_PLAYER_DESC,
        cvar = MAP_CVARS[1], added = "1.0.0" },
    { key = "coordsCursor", name = L.COORDS_CURSOR, description = L.COORDS_CURSOR_DESC,
        cvar = MAP_CVARS[2], added = "1.0.0" },
    { key = "coordsTenths", name = L.COORDS_TENTHS, description = L.COORDS_TENTHS_DESC,
        cvar = "coordsByTenths", added = "1.0.0" },
    -- The look of our lines in the title bar, which are ours, not Blizzard's.
    ns.Fonts.TextOptions("coords", { added = "2.0.0" }),
})

local INSET = 8 -- from the title bar's ends
local GAP = 12 -- the least room kept either side of the title
local THROTTLE = 0.05

-- The title bar ------------------------------------------------------------------------------

local coords -- Blizzard's panel, once found
local bar -- ours: two lines over the title bar

-- A line at one end of the bar: `point` is its side, against `edge`'s other side.
local function newLine(frame, point, edge, relativePoint, x)
    local line = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    line:SetPoint(point, edge, relativePoint, x, -1)
    line:SetJustifyH(point)
    line:SetWordWrap(false)
    return line
end

-- Our frame covers the title bar, a level above it so the text draws over its art. The title bar
-- is anchored to the map's frame, so it widens with the quest log and when the map is maximized,
-- and our lines follow. The cursor's stops short of the maximize button.
local function newBar(border)
    local title = border.TitleContainer
    local frame = CreateFrame("Frame", nil, border)
    frame:SetFrameLevel(title:GetFrameLevel() + 1)
    frame:SetAllPoints(title)
    frame.player = newLine(frame, "LEFT", frame, "LEFT", INSET)
    local button = border.MaximizeMinimizeFrame
    if button then
        frame.cursor = newLine(frame, "RIGHT", button, "LEFT", -INSET)
    else
        frame.cursor = newLine(frame, "RIGHT", frame, "RIGHT", -INSET)
    end
    return frame
end

-- The part's page: our two lines in the sample map window's title bar, made by the same newBar,
-- with the sample's player arrow's coordinates and a made-up spot for the cursor, in the game's
-- own words and as Blizzard's checkboxes are set. Nothing while the part is off: where Blizzard's
-- panel then sits on the map isn't drawn.
local SAMPLE_CURSOR = { 0.42, 0.65 } -- Goldshire
local sampleBars = setmetatable({}, { __mode = "k" }) -- a stage's window -> our bar on it

local function sampleText(decimal, whole, tenths, spot)
    local form = tenths and decimal or whole
    if not ns.IsText(form, true) then
        return ""
    end
    local x, y = spot[1] * 100, spot[2] * 100
    if not tenths then
        x, y = floor(x + 0.5), floor(y + 0.5)
    end
    return format(form, x, y)
end

module.preview = {
    stage = "worldmap",
    situations = {}, -- no key changes the lines
    paint = function(stage, on)
        local window = stage.window
        if not (window and window.TitleContainer) then
            return -- a client without the window's template
        end
        local sample = sampleBars[window]
        if not sample then
            if not on then
                return
            end
            sample = newBar(window)
            sampleBars[window] = sample
        end
        sample:SetShown(on)
        if not on then
            return
        end
        local tenths = GetCVarBool("coordsByTenths")
        local db = module.db
        for _, line in ipairs({ sample.player, sample.cursor }) do
            ns.Fonts.Apply(line, nil, nil, db.coordsOutline, db.coordsSmooth)
        end
        sample.player:SetShown(GetCVarBool(MAP_CVARS[1]))
        sample.player:SetText(sampleText(_G.WORLD_MAP_PLAYER_COORDS, _G.WORLD_MAP_PLAYER_COORDS_INTEGER,
            tenths, { stage.player.x, stage.player.y }))
        sample.cursor:SetShown(GetCVarBool(MAP_CVARS[2]))
        sample.cursor:SetText(sampleText(_G.WORLD_MAP_CURSOR_COORDS, _G.WORLD_MAP_CURSOR_COORDS_INTEGER,
            tenths, SAMPLE_CURSOR))
    end,
}

local textWidth = ns.Text.Width

-- What each of our lines shows now, so a line whose text and room are the same isn't measured
-- again 20 times a second.
local shownText, shownRoom = {}, {}

-- One line from a row of Blizzard's: its text, which already has the tenths setting and, off the
-- player's map, the player's zone, cut short with "..." before it reaches the title.
local function copy(line, row, room)
    if not row:IsShown() then
        line:Hide()
        shownText[line] = nil
        return
    end
    local text = row.Label:GetText()
    local same = ns.IsText(text) and shownText[line] == text and shownRoom[line] == room
    if same and line:IsShown() then
        return
    end
    line:SetWidth(0)
    line:SetText(text)
    line:SetWidth(min(textWidth(line), max(room, 0)))
    line:Show()
    shownText[line], shownRoom[line] = ns.IsText(text) and text or nil, room
end

local function update()
    local titleText = WorldMapFrame.BorderFrame.TitleContainer.TitleText
    local titleWidth = titleText and textWidth(titleText) or 0
    -- Half the bar beside the title, less the ends and the maximize button's width on the right.
    local half = (bar:GetWidth() - titleWidth) / 2 - GAP - INSET
    local button = WorldMapFrame.BorderFrame.MaximizeMinimizeFrame
    copy(bar.player, coords.PlayerCoords, half)
    -- With the controller interface on, Blizzard's cursor row is its crosshair's (CrosshairCoords,
    -- WorldMapTemplates, build 70938; read, not seen in game), and the mouse's is wherever it was left.
    local cursor = ns.Gamepad.On() and coords.CrosshairCoords or coords.CursorCoords
    copy(bar.cursor, cursor, half - (button and button:GetWidth() or 0))
end

local onUpdate = ns.Frames.Throttled(THROTTLE, ns.Profiler.Wrap(module, update))

-- Ours in the title bar, or Blizzard's panel as it comes. Blizzard's text is only faded out, so
-- it keeps updating for ours to copy. Ours is the border frame's child, so it stops with the map.
local function restyle()
    local on = module.enabled and true or false
    coords:SetAlpha(on and 0 or 1)
    bar:SetShown(on)
    bar:SetScript("OnUpdate", on and onUpdate or nil)
    if on then
        for _, line in ipairs({ bar.player, bar.cursor }) do
            ns.Fonts.Apply(line, nil, nil, module.db.coordsOutline, module.db.coordsSmooth)
            shownText[line] = nil -- measured again in its new look
        end
        update()
    end
end

ns.Fonts.Follow(module, function()
    if bar then
        restyle()
    end
end)

function module:OnOptionChanged(key)
    if bar and (key == "coordsOutline" or key == "coordsSmooth") then
        restyle()
    end
end

local function attach(map)
    if not bar then
        local border = map.BorderFrame
        coords = ns.WorldMap.CoordsPanel()
        if not (coords and border and border.TitleContainer) then
            return -- a client without Blizzard's panel; its coordinates stay where they are
        end
        bar = newBar(border)
    end
    restyle()
end

function module:OnEnable()
    ns.WorldMap.WhenLoaded(attach)
end

function module:OnDisable()
    ns.WorldMap.Cancel(attach)
    if bar then
        restyle()
    end
end
