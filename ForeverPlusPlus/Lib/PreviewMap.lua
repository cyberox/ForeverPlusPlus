-- The world map stage of Lib/Previews.lua: a small zone map for the Settings pages of the modules
-- that draw on the world map, which their own code draws on. Its own file, since Previews.lua is
-- at Lua's limit of 200 locals.
--
-- The map is Elwynn Forest's own art, as the world map draws it: its art layer's tiles
-- (C_Map.GetMapArtLayers and GetMapArtLayerTextures, plain data calls, which the OpenMap addon
-- draws Forever's maps with), and over them the areas the character has explored
-- (C_MapExplorationInfo.GetExploredMapTextures) drawn as Blizzard's exploration layer draws them
-- (WorldMap.DrawArea). The sample character has been only to the west of the zone so far: an
-- explored area in the east is left off, so Unexplored Areas has something to draw on any
-- character. A client without the art gets plain parchment. Round it is the world map's own
-- window, from Blizzard's template (drawWindow).
--
-- `stage.canvas` is the map's canvas in map pixels (the art layer's size, 1002 by 668 for a
-- Classic zone), scaled down to the stage, and `stage.map` answers what our code asks of the world
-- map (GetCanvas, GetMapID, GetCanvasScale, GetPinFrameLevelsManager, GetCanvasContainer), so a
-- module's layer of icons draws on it through MapPins.NewSample: `stage.Pins(key)` is a sample
-- layer of the module's own, its pins taken off before each paint, and a module paints with
-- `stage.Pins(key):Draw(fill)`, its real fill handed made-up data where the real data could be
-- missing. Icons are their size on screen, as on the real map, over a map smaller than the real
-- one. `stage.exploredAreas` lists the explored areas drawn, each { width, height, x, y } in map
-- pixels, and `stage.artID` and `stage.layer` are the art they're from. `stage.player` is where
-- the player's arrow stands, x and y from 0 to 1, on the road east of Goldshire;
-- `stage.SetPlayerSize(size)` draws it that many pixels on screen, `stage.PLAYER_SIZE` at first.
-- `stage.window` is the map window's frame (nil without its template), with Blizzard's
-- `TitleContainer`, for what a module puts in the title bar (Coordinates).
-- `stage.container` is a frame over the map where the map window's own frames go, as the world
-- map's ScrollContainer is, scaled down less than the map, so their text can still be read.
--
-- On the real map, held keys change what our modules show: Shift adds the icons' tooltip lines
-- and click hints (Lib/MapPins.lua), and Zone Info's detail key its rows. The sample answers to
-- the real keys too, drawn again as one goes up or down, and its situations hold one for the
-- sample alone: Shift Held (`stage.map.shiftHeld`, which MapPins counts as Shift on a sample's
-- icons) and Detail Key Held (Zone Info's).
local _, ns = ...

local ipairs, pairs, type, ceil, floor = ipairs, pairs, type, math.ceil, math.floor
local CreateFrame, C_Map, C_MapExplorationInfo = CreateFrame, C_Map, C_MapExplorationInfo

local WorldMap, MapPins = ns.WorldMap, ns.MapPins

local WIDTH, HEIGHT = 400, 276
local MAP_HEIGHT = 250 -- the map on the stage, 375 wide: as big as fits inside its window
-- The map window round it, a little smaller than life so its title bar doesn't take the page, but
-- big enough that the title and what a module writes beside it can be read (at 0.6 they
-- couldn't, 2026-12-04): the real
-- window is 702 wide round a map of 698. In its own units, the map starts WINDOW_TOP under its top
-- (the title bar's height, where the template's own background starts) and WINDOW_SIDE inside its
-- left, right, and bottom (Blizzard_WorldMap.xml, wow-ui-source's `forever` branch, read
-- 2026-12-04).
local WINDOW_SCALE, WINDOW_TOP, WINDOW_SIDE = 0.8, 21, 2
local WINDOW_BOTTOM = 4 -- the map's bottom above the stage's
-- Elwynn Forest, the quest tracker stage's first zone too: towns, roads, a capital, and art every
-- client has.
local ZONE = ns.GameData.Map(1429, "Elwynn Forest")
local ART_WIDTH, ART_HEIGHT = 1002, 668 -- a Classic zone's art layer, when the game doesn't say
local TILE = 256
local PARCHMENT = { 0.75, 0.66, 0.48 }
-- The share of the map's width the sample character has explored, from the west.
local EXPLORED_WEST = 0.55
local PLAYER_X, PLAYER_Y = 0.53, 0.72 -- on the road east of Goldshire
local PLAYER_SIZE = 24 -- the arrow, pixels on screen
local PLAYER_FACING = 2.4 -- radians counterclockwise from north: toward Northshire
local PLAYER_ATLAS = "UI-WorldMapArrow" -- the group members pin's own art (as the OpenMap addon uses)
local PLAYER_FILE = "Interface\\WorldMap\\WorldMapArrow"
-- Frame levels over the canvas, as the world map's pin frame levels manager gives them: the
-- explored areas, our icons (a dungeon entrance's), and the player's arrow over all of them.
local LEVELS = { PIN_FRAME_LEVEL_MAP_EXPLORATION = 3, PIN_FRAME_LEVEL_DUNGEON_ENTRANCE = 6 }
local OTHER_LEVEL, PLAYER_LEVEL = 5, 12
local CONTAINER_SCALE = 0.75 -- `stage.container`'s

-- The art layer the map is drawn from, or nil.
local function artLayer()
    local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(ZONE)
    return layers and layers[1]
end

-- The base art: the layer's tiles by row, each a full tile cut off at the canvas's edge.
local function drawArt(canvas, layer)
    local files = layer and C_Map.GetMapArtLayerTextures and C_Map.GetMapArtLayerTextures(ZONE, 1)
    if not (files and #files > 0) then
        local plain = canvas:CreateTexture(nil, "BACKGROUND")
        plain:SetAllPoints()
        plain:SetColorTexture(PARCHMENT[1], PARCHMENT[2], PARCHMENT[3])
        return
    end
    local tileWidth, tileHeight = layer.tileWidth or TILE, layer.tileHeight or TILE
    local columns = ceil(canvas:GetWidth() / tileWidth)
    for index, file in ipairs(files) do
        local tile = canvas:CreateTexture(nil, "BACKGROUND")
        tile:SetTexture(file, nil, nil, "TRILINEAR")
        tile:SetSize(tileWidth, tileHeight)
        local row, column = floor((index - 1) / columns), (index - 1) % columns
        tile:SetPoint("TOPLEFT", column * tileWidth, -row * tileHeight)
    end
end

-- The explored areas the game lists, in the west of the map only, as Blizzard's exploration
-- layer draws them. Returns them, { width, height, x, y } each.
local function drawExplored(stage, frame, layer)
    local listed = layer and C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
        and C_MapExplorationInfo.GetExploredMapTextures(ZONE)
    local drawn, textures = {}, {}
    local function texture()
        local made = frame:CreateTexture(nil, "ARTWORK")
        textures[#textures + 1] = made
        return made
    end
    local west = stage.canvas:GetWidth() * EXPLORED_WEST
    for _, info in ipairs(listed or {}) do
        local width, height, x, y = info.textureWidth, info.textureHeight, info.offsetX, info.offsetY
        local files = info.fileDataIDs
        if width and height and x and y and type(files) == "table" and #files > 0
            and not info.isShownByMouseOver and x + width / 2 < west then
            local area = { width, height, x, y }
            for _, file in ipairs(files) do
                area[#area + 1] = file
            end
            WorldMap.DrawArea(texture, area, layer.tileWidth or TILE, layer.tileHeight or TILE, 1, 1, 1)
            drawn[#drawn + 1] = { width, height, x, y }
        end
    end
    return drawn
end

-- The map window round the map: Blizzard's own frame of the world map (WorldMapFrame.BorderFrame,
-- a PortraitFrameTemplate titled "Map & Quest Log"), made from its template at WINDOW_SCALE, in
-- the border the maximized map has, with no portrait (WorldMapMixin:Maximize), and the map right
-- under its title bar. The real window has its navigation bar between the two, which isn't drawn:
-- with the portrait and the room left for the bar, the sample had a wide empty band over the map
-- (2026-12-04). Over the map, as Blizzard's is, with its background moved under (as
-- WorldMapMixin:OnLoad does), and deaf to the mouse: its close button would hide it. Probe: a
-- client without the template or that border gets the map alone.
local function drawWindow(frame, area, level)
    local ok, border = pcall(CreateFrame, "Frame", nil, frame, "PortraitFrameTemplate")
    if not (ok and border) then
        return
    end
    if not (border.SetBorder and border.SetPortraitShown
            and pcall(border.SetBorder, border, "ButtonFrameTemplateNoPortrait")) then
        border:Hide()
        return
    end
    border:SetPortraitShown(false)
    border:SetScale(WINDOW_SCALE)
    border:SetFrameLevel(level)
    border:SetSize(area:GetWidth() / WINDOW_SCALE + 2 * WINDOW_SIDE,
        area:GetHeight() / WINDOW_SCALE + WINDOW_TOP + WINDOW_SIDE)
    border:SetPoint("TOPLEFT", area, "TOPLEFT", -WINDOW_SIDE, WINDOW_TOP)
    border:EnableMouse(false)
    if border.CloseButton then
        border.CloseButton:EnableMouse(false)
    end
    if border.Bg then
        border.Bg:SetParent(frame)
    end
    if border.TopTileStreaks then
        border.TopTileStreaks:Hide()
    end
    local title = _G.MAP_AND_QUEST_LOG or _G.WORLD_MAP
    if border.SetTitle and ns.IsText(title, true) then
        border:SetTitle(title)
    end
    return border
end

local function build(stage, frame)
    local layer = artLayer()
    local artWidth = layer and layer.layerWidth or ART_WIDTH
    local artHeight = layer and layer.layerHeight or ART_HEIGHT
    local scale = MAP_HEIGHT / artHeight
    stage.layer = layer
    stage.artID = C_Map.GetMapArtID and C_Map.GetMapArtID(ZONE)

    -- Where the map is on the stage, black under it as under the world map's.
    local area = CreateFrame("Frame", nil, frame)
    area:SetSize(artWidth * scale, MAP_HEIGHT)
    area:SetPoint("BOTTOM", 0, WINDOW_BOTTOM)
    local under = area:CreateTexture(nil, "BACKGROUND")
    under:SetAllPoints()
    under:SetColorTexture(0, 0, 0, 1)

    local canvas = CreateFrame("Frame", nil, area)
    canvas:SetSize(artWidth, artHeight)
    canvas:SetScale(scale)
    canvas:SetPoint("CENTER")
    canvas:SetClipsChildren(true)
    stage.canvas = canvas
    drawArt(canvas, layer)

    local base = canvas:GetFrameLevel()
    local manager = {
        GetValidFrameLevel = function(_, name)
            return base + (LEVELS[name] or OTHER_LEVEL)
        end,
    }
    local layers = {
        GetCurrentLayerIndex = function()
            return 1
        end,
    }
    stage.map = {
        GetCanvas = function() return canvas end,
        GetMapID = function() return ZONE end,
        GetCanvasScale = function() return scale end,
        GetPinFrameLevelsManager = function() return manager end,
        GetCanvasContainer = function() return layers end,
    }

    -- Over the map, where the map window's own frames go (Zone Info's panel), at a scale that
    -- makes the map the width of a map window a little smaller than the real one: on the
    -- stage's map at the real window's, the panel's text would be too small to read.
    local container = CreateFrame("Frame", nil, area)
    container:SetScale(CONTAINER_SCALE)
    container:SetSize(artWidth * scale / CONTAINER_SCALE, MAP_HEIGHT / CONTAINER_SCALE)
    container:SetPoint("CENTER")
    container:SetFrameLevel(base + PLAYER_LEVEL + 2)
    container:SetClipsChildren(true)
    stage.container = container
    stage.window = drawWindow(frame, area, base + PLAYER_LEVEL + 4)

    local explored = CreateFrame("Frame", nil, canvas)
    explored:SetAllPoints()
    explored:SetFrameLevel(base + LEVELS.PIN_FRAME_LEVEL_MAP_EXPLORATION)
    stage.exploredAreas = drawExplored(stage, explored, layer)

    local player = CreateFrame("Frame", nil, canvas)
    player:SetFrameLevel(base + PLAYER_LEVEL)
    stage.PLAYER_SIZE = PLAYER_SIZE
    ---Draws the player's arrow `size` pixels on screen.
    ---@param size number
    function stage.SetPlayerSize(size)
        player:SetSize(size / scale, size / scale)
    end
    stage.SetPlayerSize(PLAYER_SIZE)
    player:SetPoint("CENTER", canvas, "TOPLEFT", artWidth * PLAYER_X, -artHeight * PLAYER_Y)
    local arrow = player:CreateTexture(nil, "ARTWORK")
    arrow:SetAllPoints()
    ns.Frames.SetArt(arrow, PLAYER_ATLAS, PLAYER_FILE)
    arrow:SetRotation(PLAYER_FACING)
    stage.player = { x = PLAYER_X, y = PLAYER_Y }

    local samples = {} -- a module's key -> its sample layer
    stage.samples = samples
    ---A module's own layer of icons on the map, made the first time it's asked for.
    ---@param key string the module's or part's key
    ---@return table sample MapPins.NewSample's
    function stage.Pins(key)
        local sample = samples[key]
        if not sample then
            sample = MapPins.NewSample(stage.map)
            samples[key] = sample
        end
        return sample
    end
end

-- The map as Blizzard draws it: none of our icons, and the arrow at its own size.
local function reset(stage)
    for _, sample in pairs(stage.samples) do
        sample:Release()
    end
    stage.SetPlayerSize(PLAYER_SIZE)
    -- Shift Held: the icons' tooltips as with Shift held (MapPins reads it).
    stage.map.shiftHeld = stage.situation.shift and true or false
end

ns.Previews.NewStage("worldmap", {
    tab = ns.L.SECTION_WORLDMAP,
    width = WIDTH,
    height = HEIGHT,
    -- The keys held over the map: what a module shows only while one is. Each counts as held for
    -- the sample alone, on top of the real key, which works on the sample too.
    situations = {
        { "shift", ns.L.PREVIEW_SHIFT_HELD, false },
        { "detail", ns.L.PREVIEW_DETAIL_HELD, false },
    },
    build = build,
    reset = reset,
    -- A key going up or down: a module reads the real keys as it paints (Zone Info's detail key).
    events = { "MODIFIER_STATE_CHANGED" },
})
