-- WorldMap: the map tree, the player's position, map sizes, zones by name, the map pin, a quest's
-- and the corpse's spot, the player's side, and Toward.
local T = ...
local ns, eq, near, game, player = T.ns, T.eq, T.near, T.game, T.player

local WorldMap = ns.WorldMap
eq(WorldMap.IsContinent({ mapType = 2 }), true, "continent")
eq(WorldMap.IsContinent({ mapType = 1 }), true, "world")
eq(WorldMap.IsContinent({ mapType = 3 }), false, "zone")
eq(WorldMap.IsContinent({ mapType = 0 }), false, "cosmic off by default")
eq(WorldMap.IsContinent({ mapType = 0 }, true), true, "cosmic when asked")
eq(WorldMap.IsContinent(nil), false, "no info")

-- A map tree: Azeroth (world) > Kalimdor (continent) > Durotar (zone) > a cave (dungeon).
local maps = {
    [947] = { mapID = 947, name = "Azeroth", mapType = 1, parentMapID = 0 },
    [12] = { mapID = 12, name = "Kalimdor", mapType = 2, parentMapID = 947 },
    [1411] = { mapID = 1411, name = "Durotar", mapType = 3, parentMapID = 12 },
    [9001] = { mapID = 9001, name = "Cave", mapType = 4, parentMapID = 1411 },
}
local here = { mapID = 1411, x = 0.25, y = 0.75 }
C_Map = {
    GetMapInfo = function(id)
        return maps[id]
    end,
    GetBestMapForUnit = function()
        return here.mapID
    end,
    GetPlayerMapPosition = function(id)
        return id == here.mapID and { x = here.x, y = here.y } or nil
    end,
}
local walked = {}
for mapID in WorldMap.Up(9001) do
    walked[#walked + 1] = mapID
end
eq(table.concat(walked, ","), "9001,1411,12", "Up stops at the continent")
walked = {}
for mapID in WorldMap.Up(947) do
    walked[#walked + 1] = mapID
end
eq(table.concat(walked, ","), "947", "Up from the world is just the world")
walked = {}
for mapID, info in WorldMap.Up(5) do
    walked[#walked + 1] = mapID .. (info and "" or "?")
end
eq(table.concat(walked, ","), "5?", "Up stops at a map without info")
eq(WorldMap.Up(nil)(), nil, "Up from no map")
eq(WorldMap.Root(9001), 947, "Root")
eq(WorldMap.Root(5), nil, "Root of an unknown map")
eq(WorldMap.MapName(1411, "?"), "Durotar", "MapName")
eq(WorldMap.MapName(5, "?"), "?", "MapName fallback")
local id, x, y = WorldMap.PlayerPosition()
eq(id == 1411 and x == 0.25 and y == 0.75, true, "PlayerPosition on the player's map")
eq(WorldMap.PlayerPosition(12), nil, "PlayerPosition off the map")
game.now = game.now + 1
game.secret = 0.25
eq(WorldMap.PlayerPosition(), nil, "PlayerPosition while secret")
game.secret = nil

-- Each read makes about 1.3 KB of garbage, so a spot is kept a moment: a twentieth of a second
-- while moving, half a second standing still.
do
    local reads = 0
    local read = C_Map.GetPlayerMapPosition
    C_Map.GetPlayerMapPosition = function(...)
        reads = reads + 1
        return read(...)
    end
    game.now = game.now + 1
    WorldMap.PlayerPosition()
    here.x = 0.3
    local _, kept = WorldMap.PlayerPosition()
    eq(reads == 1 and kept == 0.25, true, "PlayerPosition: kept while moving, within the moment")
    game.now = game.now + 0.06
    local _, moved = WorldMap.PlayerPosition()
    eq(reads == 2 and moved == 0.3, true, "PlayerPosition: read again once moving's moment is past")
    GetUnitSpeed = function()
        return 0
    end
    here.x = 0.35
    game.now = game.now + 0.3
    _, kept = WorldMap.PlayerPosition()
    eq(reads == 2 and kept == 0.3, true, "PlayerPosition: kept longer standing still")
    game.now = game.now + 0.3
    _, moved = WorldMap.PlayerPosition()
    eq(reads == 3 and moved == 0.35, true, "PlayerPosition: looked at again standing still (a boat)")
    eq(WorldMap.PlayerPosition(12), nil, "PlayerPosition: each map kept apart")
    eq(reads, 4, "PlayerPosition: another map is read")
    GetUnitSpeed = nil
    C_Map.GetPlayerMapPosition = read
    here.x = 0.25
    game.now = game.now + 1
end

eq(WorldMap.Zone(9001), 1411, "Zone above a cave")
eq(WorldMap.Zone(1411), 1411, "Zone of a zone")
eq(WorldMap.Zone(12), nil, "Zone of a continent")

-- Each map's zone is kept once the walk is sure, since the walk makes garbage; a walk that met a
-- map without info is asked again.
do
    local infos = 0
    local info = C_Map.GetMapInfo
    C_Map.GetMapInfo = function(...)
        infos = infos + 1
        return info(...)
    end
    eq(WorldMap.Zone(9001), 1411, "Zone: kept, the same answer")
    eq(WorldMap.Zone(12), nil, "Zone: none above zones, kept too")
    eq(infos, 0, "Zone: a kept map isn't walked again")
    eq(WorldMap.Zone(424242), nil, "Zone: a map the game doesn't know")
    WorldMap.Zone(424242)
    eq(infos, 2, "Zone: a walk that met a map without info isn't kept")
    C_Map.GetMapInfo = info
end

-- A map's size in yards, asked once per map.
local asked = 0
C_Map.GetMapWorldSize = function(id)
    asked = asked + 1
    if id == 1411 then
        return 5000, 3000
    end
    return 0, 0
end
local width, height = WorldMap.Size(1411)
eq(width == 5000 and height == 3000, true, "Size")
WorldMap.Size(1411)
eq(asked, 1, "Size asks once")
eq(WorldMap.Size(12), nil, "Size of a map with none")
WorldMap.Size(12)
eq(asked, 2, "Size remembers a map with none")

-- Zones by name, under the root above the player's map, and the map pin.
maps[1413] = { mapID = 1413, name = "The Barrens", mapType = 3, parentMapID = 12 }
maps[1412] = { mapID = 1412, name = "Durotar", mapType = 5, parentMapID = 12 } -- not a zone
local pin
C_Map.GetMapChildrenInfo = function(root)
    if root ~= 947 then
        return {}
    end
    return { maps[1412], maps[1411], maps[1413], maps[9001] }
end
C_Map.CanSetUserWaypointOnMap = function(mapID)
    return mapID ~= 9001
end
C_Map.SetUserWaypoint = function(point)
    pin = point
end
UiMapPoint = { CreateFromCoordinates = function(mapID, px, py)
    return { uiMapID = mapID, position = { x = px, y = py } }
end }
eq(WorldMap.FindMap("Durotar"), 1411, "FindMap: a zone before another map of the name")
eq(WorldMap.FindMap("the barrens"), 1413, "FindMap: any case and spacing")
eq(WorldMap.FindMap("Barr"), nil, "FindMap: a start must match the start")
eq(WorldMap.FindMap("TheBar"), 1413, "FindMap: the start of a zone's name")
eq(WorldMap.FindMap("#12"), 12, "FindMap: a map ID")
eq(WorldMap.FindMap("#5"), nil, "FindMap: an unknown map ID")
eq(WorldMap.FindMap("Nowhere"), nil, "FindMap: no such zone")
eq(WorldMap.CanWaypoint(), true, "CanWaypoint")
eq(WorldMap.SetWaypoint(1411, 0.5, 0.25), true, "SetWaypoint")
eq(pin and pin.uiMapID == 1411 and pin.position.y == 0.25, true, "SetWaypoint sets the pin")
eq(WorldMap.WaypointNote(pin), nil, "WaypointNote: a pin set without a name has none")
WorldMap.SetWaypoint(1411, 0.5, 0.25, "Ragefire Chasm")
eq(WorldMap.WaypointNote(pin), "Ragefire Chasm", "WaypointNote: the name the pin was set with")
eq(WorldMap.WaypointNote({ uiMapID = 1411, position = { x = 0.6, y = 0.25 } }), nil,
    "WaypointNote: a pin moved elsewhere isn't that one")
eq(WorldMap.WaypointNote({ uiMapID = 1413, position = { x = 0.5, y = 0.25 } }), nil,
    "WaypointNote: nor one on another map")
WorldMap.SetWaypoint(1411, 0.5, 0.25, "")
eq(WorldMap.WaypointNote(pin), nil, "WaypointNote: an empty name is none")
local ok, why = WorldMap.SetWaypoint(1411, 1.5, 0)
eq(ok == false and why, "range", "SetWaypoint: outside the map")
ok, why = WorldMap.SetWaypoint(9001, 0.5, 0.5)
eq(ok == false and why, "map", "SetWaypoint: a map without pins")

-- Points: a quest's and the corpse's spot, and how far and which way one is from the player, who
-- stands at 0.25, 0.75 on Durotar (5000 by 3000 yards).
C_QuestLog = { GetQuestsOnMap = function(mapID)
    if mapID == 1411 then
        return { { questID = 7, x = 0.25, y = 0.55 } }
    end
end }
local point = WorldMap.QuestPoint(7)
eq(point and point.uiMapID == 1411 and point.position.y == 0.55, true, "QuestPoint on the player's map")
eq(WorldMap.QuestPoint(8), nil, "QuestPoint of a quest without a spot")
C_QuestLog.GetNextWaypoint = function()
    return 12, 0.5, 0.5
end
eq(WorldMap.QuestPoint(7).uiMapID, 12, "QuestPoint: the next stop the game routes through first")
C_QuestLog = nil
eq(WorldMap.QuestPoint(7), nil, "QuestPoint without the quest log")
C_DeathInfo = { GetCorpseMapPosition = function(mapID)
    return mapID == 12 and { x = 0.1, y = 0.2 } or nil
end }
eq(WorldMap.CorpsePoint().uiMapID, 12, "CorpsePoint on a map above the player's")
C_DeathInfo = nil
eq(WorldMap.CorpsePoint(), nil, "CorpsePoint without one")
local fromYards, fromAngle = WorldMap.FromPlayer(point)
near(fromYards, 600, "FromPlayer: 0.2 of 3000 yards")
near(fromAngle, 0, "FromPlayer: north")
eq(WorldMap.FromPlayer({ uiMapID = 1413, position = { x = 0.5, y = 0.5 } }), nil,
    "FromPlayer: a map the player isn't on")
eq(WorldMap.FromPlayer(nil), nil, "FromPlayer: no point")
-- Explored: Durotar's art has areas to explore, a city's has none.
do
    local savedTable, savedVector = ns.TableData, CreateVector2D
    ns.TableData = { explorableMaps = { [2169] = true } }
    C_Map.GetMapArtID = function(id)
        return id == 1411 and 2169 or id == 1454 and 2200 or nil
    end
    CreateVector2D = function(x, y)
        return { x = x, y = y, SetXY = function(self, nx, ny) self.x, self.y = nx, ny end }
    end
    eq(WorldMap.Explored(1411, 0.5, 0.5), true, "Explored: the game can't say")
    C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function(_, at)
        return at.x < 0.5 and { 14 } or nil
    end }
    eq(WorldMap.Explored(1411, 0.2, 0.5), true, "Explored: an area the game lists")
    eq(WorldMap.Explored(1411, 0.8, 0.5), false, "Explored: nothing listed there")
    eq(WorldMap.Explored(1454, 0.8, 0.5), true, "Explored: a city has nothing to explore")
    eq(WorldMap.Explored(9001, 0.8, 0.5), true, "Explored: a map with no art")
    C_MapExplorationInfo, CreateVector2D, ns.TableData = nil, savedVector, savedTable
end
UiMapPoint = nil
C_Map = nil
eq(WorldMap.PlayerSide(), "H", "Horde side")
player.faction = "Alliance"
eq(WorldMap.PlayerSide(), "A", "Alliance side")
player.faction = "Pandaren"
eq(WorldMap.PlayerSide(), nil, "neutral side")
eq(WorldMap.SideName("A"), "Alliance", "side name")
eq(WorldMap.SideName("X"), nil, "unknown side name")

-- Toward: on a 1000 by 500 yard map, from the middle.
local yards, angle = WorldMap.Toward(1000, 500, 0.5, 0.5, 0.5, 0.3)
near(yards, 100, "north distance")
near(angle, 0, "north is 0")
yards, angle = WorldMap.Toward(1000, 500, 0.5, 0.5, 0.4, 0.5)
near(yards, 100, "west distance uses width")
near(angle, math.pi / 2, "west is a quarter turn left")
_, angle = WorldMap.Toward(1000, 500, 0.5, 0.5, 0.5, 0.7)
near(angle, math.pi, "south is half a turn")
_, angle = WorldMap.Toward(1000, 500, 0.5, 0.5, 0.6, 0.5)
near(angle, 3 * math.pi / 2, "east is three quarters")
yards = WorldMap.Toward(1000, 500, 0.2, 0.2, 0.2, 0.2)
near(yards, 0, "same spot")

-- TileSize: an area 600 wide in 256 pixel tiles is two full tiles and 88 pixels in a 128 file.
local function tile(...)
    return table.concat({ WorldMap.TileSize(...) }, ",")
end
eq(tile(600, 256, 1, 3), "256,256", "tile: a full one fills its file")
eq(tile(600, 256, 3, 3), "88,128", "tile: the last is what's left, in a power of two")
eq(tile(512, 256, 2, 2), "256,256", "tile: a last one that fits exactly is whole")
eq(tile(10, 256, 1, 1), "10,16", "tile: no file under 16")
