-- Unexplored Areas, a part of World Map: the parts of zone maps you haven't explored yet, drawn in
-- the same art as the ones you have, on the world map and the zone map. They're tinted by default
-- so the two stand apart. The game only knows the explored areas, so the art of the rest is in
-- Data.lua. Blizzard's own explored areas are left alone: these are our own textures on our own
-- frame, under a data provider of our own, on each map's canvas.
local _, ns = ...

local ipairs, pairs, setmetatable, type = ipairs, pairs, setmetatable, type
local CreateFrame, C_Map, C_MapExplorationInfo = CreateFrame, C_Map, C_MapExplorationInfo

local L = ns.L

local module = ns.modules.WorldMap:NewPart({
    key = "unexploredAreas", name = L.UNEXPLORED_TITLE, description = L.UNEXPLORED_DESC,
    section = L.UNEXPLORED_TITLE,
}, {
    tint = true,
    tintStrength = 70, -- percent of the full color
    tintColor = "gray",
})

-- The tint colors at full strength. Gray by default: unexplored areas read as faded, not colored.
local COLORS = {
    gray = { 0.5, 0.5, 0.5 },
    blue = { 0.4, 0.55, 1 },
    gold = { 1, 0.8, 0.35 },
    green = { 0.5, 1, 0.45 },
    red = { 1, 0.4, 0.35 },
    purple = { 0.75, 0.45, 1 },
}

module:AddOptions({
    { key = "tint", name = L.UNEXPLORED_TINT, description = L.UNEXPLORED_TINT_DESC,
        slider = "tintStrength" },
    {
        key = "tintStrength", name = L.UNEXPLORED_STRENGTH,
        description = L.UNEXPLORED_STRENGTH_DESC, requires = "tint", min = 10, max = 100, step = 10, format = "%d%%",
        changed = "0.8.0", -- named Tint Strength
    },
    {
        key = "tintColor", name = L.UNEXPLORED_COLOR, description = L.UNEXPLORED_COLOR_DESC,
        requires = "tint",
        choices = {
            { "gray", L.UNEXPLORED_GRAY },
            { "blue", L.UNEXPLORED_BLUE },
            { "gold", L.UNEXPLORED_GOLD },
            { "green", L.UNEXPLORED_GREEN },
            { "red", L.UNEXPLORED_RED },
            { "purple", L.UNEXPLORED_PURPLE },
        },
    },
})

-- Shared with Data.lua: `overlays`, by map art ID.
local internal = {}
ns.modules.WorldMap.internal.unexploredAreas = internal

-- The vertex color for unexplored areas: white untinted, or the tint color mixed with white by
-- its strength.
local function tintColor()
    local db = module.db
    if not db.tint then
        return 1, 1, 1
    end
    local color = COLORS[db.tintColor] or COLORS.gray
    local strength = db.tintStrength / 100
    return 1 - (1 - color[1]) * strength, 1 - (1 - color[2]) * strength,
        1 - (1 - color[3]) * strength
end

-- The maps it draws on, with the load-on-demand Blizzard addon each comes with. `frame` is only
-- asked once that addon has loaded.
local MAPS = {
    { addon = "Blizzard_WorldMap", frame = function() return WorldMapFrame end },
    { addon = "Blizzard_BattlefieldMap", frame = function() return BattlefieldMapFrame end },
}

-- One area as a number, to match the game's explored areas against Data.lua's. Sizes and
-- offsets are under 2048 map pixels.
local function areaKey(width, height, x, y)
    return ((width * 2048 + height) * 2048 + x) * 2048 + y
end

-- Areas Data.lua lacks (a patch's new or redrawn ones), saved for the account by map art ID as the
-- game listed them for a character who had explored them, so every other character sees them
-- unexplored too. Each is an area as in Data.lua.
local LEARNED = ns.GameData.New("unexploredAreas", {}, { label = "Unexplored areas" })

-- Data.lua's areas of a map art ID with the saved ones after them.
local function areasOf(artID)
    local seed, learned = internal.overlays[artID], LEARNED:Get(artID)
    if not learned then
        return seed or {}
    end
    local all = {}
    for _, area in ipairs(seed or {}) do
        all[#all + 1] = area
    end
    for _, area in ipairs(learned) do
        all[#all + 1] = area
    end
    return all
end

-- Saves the explored areas the game lists that neither Data.lua nor an earlier save has.
local function learn(artID, textures)
    if not textures or #textures == 0 then
        return
    end
    local known = {}
    for _, area in ipairs(areasOf(artID)) do
        known[areaKey(area[1], area[2], area[3], area[4])] = true
    end
    local added = {}
    for _, info in ipairs(textures) do
        local width, height, x, y = info.textureWidth, info.textureHeight, info.offsetX, info.offsetY
        local files = info.fileDataIDs
        if width and height and x and y and type(files) == "table" and #files > 0
            and not info.isShownByMouseOver and not known[areaKey(width, height, x, y)] then
            local area = { width, height, x, y }
            for _, file in ipairs(files) do
                area[#area + 1] = file
            end
            added[#added + 1] = area
            known[areaKey(width, height, x, y)] = true
        end
    end
    if #added > 0 then
        local list = {}
        for _, area in ipairs(LEARNED:Get(artID) or {}) do
            list[#list + 1] = area
        end
        for _, area in ipairs(added) do
            list[#list + 1] = area
        end
        LEARNED:Learn(artID, list)
    end
end

-- Drawing on one map -----------------------------------------------------------------------------

local Overlay = {}
Overlay.__index = Overlay

-- Hides every texture and keeps it for the next map.
function Overlay:Release()
    for i = 1, self.count do
        self.textures[i]:Hide()
    end
    self.count = 0
end

function Overlay:Texture()
    self.count = self.count + 1
    local texture = self.textures[self.count]
    if not texture then
        texture = self.frame:CreateTexture(nil, "ARTWORK")
        -- The map's own mask, so the areas stay inside the map when it's zoomed in.
        if self.map.AddMaskableTexture then
            self.map:AddMaskableTexture(texture)
        end
        self.textures[self.count] = texture
    end
    return texture
end

-- One area (as in Data.lua), in its tiles, as Blizzard draws an explored one.
function Overlay:Add(area, tileWidth, tileHeight, r, g, b)
    self.next = self.next or function()
        return self:Texture()
    end
    ns.WorldMap.DrawArea(self.next, area, tileWidth, tileHeight, r, g, b)
end

-- The map's art ID and its art layer shown now, or nil.
function Overlay:Layer()
    local map = self.map
    local mapID = map:GetMapID()
    local artID = mapID and C_Map.GetMapArtID(mapID)
    if not artID then
        return nil
    end
    self.layerIndex = map:GetCanvasContainer():GetCurrentLayerIndex()
    local layers = C_Map.GetMapArtLayers(mapID)
    local layer = layers and layers[self.layerIndex]
    if layer then
        return artID, layer
    end
end

-- Draws the unexplored areas of the map it shows now.
function Overlay:Draw()
    self:Release()
    local artID, layer = self:Layer()
    if not artID then
        return
    end
    local explored = {}
    local textures = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures(self.map:GetMapID())
    for _, info in ipairs(textures or {}) do
        explored[areaKey(info.textureWidth, info.textureHeight, info.offsetX, info.offsetY)] = true
    end
    learn(artID, textures)
    self:DrawAreas(artID, layer, explored)
end

-- Draws every area of the map art `artID` that isn't in `explored` (a set of areaKey's), in the
-- tiles of its art layer `layer`.
function Overlay:DrawAreas(artID, layer, explored)
    local map = self.map
    local areas = areasOf(artID)
    -- Just under Blizzard's explored areas: above the map art, and below the explored art, so an
    -- unexplored area's rectangle never covers the edge of an explored one that overlaps it.
    local manager = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
    if manager then
        self.frame:SetFrameLevel(manager:GetValidFrameLevel("PIN_FRAME_LEVEL_MAP_EXPLORATION") - 1)
    end
    local r, g, b = tintColor()
    for _, area in ipairs(areas) do
        if not explored[areaKey(area[1], area[2], area[3], area[4])] then
            self:Add(area, layer.tileWidth, layer.tileHeight, r, g, b)
        end
    end
end

-- The data provider the map calls as it changes maps and zooms.
local function newProvider(overlay)
    return ns.WorldMap.NewProvider({
        RemoveAllData = function() overlay:Release() end,
        RefreshAllData = function() overlay:Draw() end,
        -- Zooming can switch to another layer of map art, with other tile sizes.
        OnCanvasScaleChanged = function()
            local container = overlay.map:GetCanvasContainer()
            if overlay.layerIndex ~= container:GetCurrentLayerIndex() then
                overlay:Draw()
            end
        end,
        -- The map fades while the player moves, if they chose that; fade with it.
        OnGlobalAlphaChanged = function()
            if overlay.map.GetGlobalAlpha then
                overlay.frame:SetAlpha(overlay.map:GetGlobalAlpha())
            end
        end,
    })
end

-- An overlay on a map's canvas; with `sample`, on the Settings page's sample map, which no data
-- provider draws.
local function newOverlay(map, sample)
    local frame = CreateFrame("Frame", nil, map:GetCanvas())
    frame:SetAllPoints()
    local overlay = setmetatable({ map = map, frame = frame, textures = {}, count = 0 }, Overlay)
    if not sample then
        overlay.provider = newProvider(overlay)
    end
    return overlay
end

-- The part's page: the sample map's areas its character hasn't explored (the east of Elwynn
-- Forest, and any of the west they haven't been to), drawn by the overlay that draws the real
-- map's, in the tint chosen.
local sampleOverlay

module.preview = {
    stage = "worldmap",
    situations = {}, -- no key changes the areas
    paint = function(stage, on)
        if not (sampleOverlay or on) then
            return
        end
        sampleOverlay = sampleOverlay or newOverlay(stage.map, true)
        sampleOverlay:Release()
        if on and stage.artID and stage.layer then
            local explored = {}
            for _, area in ipairs(stage.exploredAreas) do
                explored[areaKey(area[1], area[2], area[3], area[4])] = true
            end
            sampleOverlay:DrawAreas(stage.artID, stage.layer, explored)
        end
    end,
}

-- Turning on and off ------------------------------------------------------------------------------

-- An overlay per map frame, made the first time it's attached.
local overlays = {}
-- The overlays on their maps now.
local attached = {}

-- Only called once the map's addon has loaded (from ns.AddOns.WhenLoaded).
local function attach(entry)
    local map = entry.frame()
    if not map or attached[entry] then
        return
    end
    overlays[entry] = overlays[entry] or newOverlay(map)
    local overlay = overlays[entry]
    attached[entry] = overlay
    map:AddDataProvider(overlay.provider)
    -- Adding a provider doesn't draw it; the map only asks when it shows or changes map.
    if map:IsShown() then
        overlay:Draw()
    end
end

-- One map's attach, kept so a wait for its addon can be cancelled.
local attachers = {}

local function attacher(entry)
    attachers[entry] = attachers[entry] or function()
        attach(entry)
    end
    return attachers[entry]
end

local function redraw()
    for _, overlay in pairs(attached) do
        if overlay.map:IsShown() then
            overlay:Draw()
        end
    end
end

function module:OnEnable()
    -- The zone map loads when it's first opened.
    for _, entry in ipairs(MAPS) do
        ns.AddOns.WhenLoaded(entry.addon, attacher(entry))
    end
    -- A newly explored area now comes from Blizzard; stop drawing it.
    self:On("MAP_EXPLORATION_UPDATED", redraw)
end

function module:OnDisable()
    for _, entry in ipairs(MAPS) do
        ns.AddOns.Cancel(entry.addon, attacher(entry))
    end
    for entry, overlay in pairs(attached) do
        overlay.map:RemoveDataProvider(overlay.provider)
        overlay:Release()
        attached[entry] = nil
    end
end

function module:OnOptionChanged()
    redraw()
end
