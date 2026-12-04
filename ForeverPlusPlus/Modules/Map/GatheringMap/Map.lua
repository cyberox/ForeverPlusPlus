-- Gathering Map's icons on the world map: a layer of Lib/MapPins.lua with an icon for each node on
-- the zone map shown, and on a continent map the nodes of its zones too while On Continent Maps
-- is on.
local _, ns = ...

local pairs, ipairs, select, time = pairs, ipairs, select, time
local C_Map = C_Map

local module = ns.modules.GatheringMap
local internal = module.internal
local MapPins = ns.MapPins

local MAP_PIXELS = 14 -- an icon's size on screen at 100%
local CONTINENT = 0.75 -- smaller on a continent map, where many zones' nodes crowd together

local continents = {} -- zone map ID -> its continent's, or false: the map tree doesn't change

local function continentOf(zone)
    local found = continents[zone]
    if found == nil then
        found = false
        for id, info in ns.WorldMap.Up(zone) do
            if ns.WorldMap.IsContinent(info) then
                found = id
            end
        end
        continents[zone] = found
    end
    return found
end

-- The tables pins are given, kept from one draw to the next, one for each node: a draw can ask
-- for more than one map (Lib/MapPins.lua, with the OpenMap addon), so they aren't kept by count.
local infos = setmetatable({}, { __mode = "k" })

-- Ctrl+click puts Blizzard's map pin on the node, as the game's own Ctrl+click drops one (on its
-- zone map, where the node is, also from a continent map); Shift+right-click forgets it.
local function ctrlClick(pin)
    local info = pin.info
    if info and info.node then
        ns.WorldMap.SetWaypoint(info.zone, info.node.x, info.node.y, info.node.name)
    end
end

local function shiftClick(pin, button)
    local info = pin.info
    if info and info.node and button == "RightButton" then
        internal.Forget(info.zone, info.node)
    end
end

-- A pin's tooltip lines, worked out when it's shown so Shift can change them (`held`, from
-- Lib/MapPins.lua).
local function linesFor(info, held)
    return internal.TooltipLines(info.node, nil, held and true or false)
end

local function infoFor(node, size, zone)
    local info = infos[node]
    if not info then
        info = { ctrlClick = ctrlClick, shiftClick = shiftClick, shiftHint = ns.L.GATHERINGMAP_FORGET_HINT }
        infos[node] = info
    end
    info.node, info.zone = node, zone
    internal.Look(node, info, "world")
    info.size = size
    local db = module.db
    info.alpha = info.just and select(2, internal.JustLook("world")) or db.mapAlpha / 100
    info.title = internal.Title(node)
    info.lines = linesFor
    return info
end

local function fill(mapID, add)
    local db = module.db
    local shown = internal.ShownOnWorld
    local own = db.nodes[mapID]
    if own then
        local size = MAP_PIXELS * db.mapSize / 100
        for _, node in pairs(own) do
            if shown(node) then
                add(node.x, node.y, infoFor(node, size, mapID))
            end
        end
    end
    if not db.mapContinents then
        return
    end
    local info = C_Map.GetMapInfo(mapID)
    if not ns.WorldMap.IsContinent(info) then
        return
    end
    local size = MAP_PIXELS * db.mapSize / 100 * CONTINENT
    for zone, list in pairs(db.nodes) do
        if zone ~= mapID and continentOf(zone) == mapID then
            for _, node in pairs(list) do
                if shown(node) then
                    local x, y = MapPins.Translate(zone, mapID, node.x, node.y)
                    if x then
                        add(x, y, infoFor(node, size, zone))
                    end
                end
            end
        end
    end
end

local layer = MapPins.New(fill)

-- The page's sample: made-up nodes of Elwynn Forest on the Settings page's sample map, so the
-- icons show before any are found, each shown and drawn as a real node is (internal.ShownOnWorld,
-- infoFor): herbs, Copper Veins by the mines, a chest, and a Peacebloom gathered two minutes ago.
-- Named by Data/Professions.lua's English names, which the skill and item are found by. `ago` is
-- how many seconds since it was last gathered.
local SAMPLE = {
    { name = "Peacebloom", kind = "herb", x = 0.25, y = 0.7, count = 4, ago = 3 * 3600 },
    { name = "Silverleaf", kind = "herb", x = 0.62, y = 0.82, count = 2, ago = 86400 },
    { name = "Peacebloom", kind = "herb", x = 0.72, y = 0.56, count = 1, ago = 120 },
    { name = "Copper Vein", kind = "ore", x = 0.61, y = 0.49, count = 3, ago = 2 * 3600 },
    { name = "Copper Vein", kind = "ore", x = 0.39, y = 0.79, count = 1, ago = 5 * 86400 },
    { name = "Battered Chest", kind = "treasure", x = 0.27, y = 0.86, count = 1, ago = 2 * 86400 },
}

local function sampleFill(mapID, add)
    local size = MAP_PIXELS * module.db.mapSize / 100
    local now = time()
    for _, node in ipairs(SAMPLE) do
        node.time = now - node.ago
        if internal.ShownOnWorld(node) then
            add(node.x, node.y, infoFor(node, size, mapID))
        end
    end
end

module.preview = {
    stage = "worldmap",
    situations = { "shift" }, -- a node's tooltip lines With Shift, and its click hints
    paint = function(stage, on)
        if on and module.db.worldMap then
            stage.Pins("gatheringMap"):Draw(sampleFill)
        end
    end,
}

local function apply()
    if module.enabled and module.db.worldMap then
        layer:Enable()
        layer:Refresh()
    else
        layer:Disable()
    end
end

function internal.EnableMap()
    apply()
end

function internal.DisableMap()
    layer:Disable()
end

-- A new node, or an option: draw again if the map is open on it.
internal.OnChanged(function()
    if module.enabled then
        apply()
    end
end)
