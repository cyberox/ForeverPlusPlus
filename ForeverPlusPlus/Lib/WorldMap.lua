-- The world map, which comes with a load-on-demand Blizzard addon: whether it has loaded, code to
-- run once it has, and the parts of it more than one module finds. Nothing is listened to until a
-- module waits for it.
local _, ns = ...

local ipairs, pairs, tonumber, setmetatable = ipairs, pairs, tonumber, setmetatable
local sqrt, atan2, pi, ceil = math.sqrt, math.atan2, math.pi, math.ceil
local sort, concat = table.sort, table.concat
local UnitFactionGroup, CreateFromMixins = UnitFactionGroup, CreateFromMixins
local InCombatLockdown, GetTime = InCombatLockdown, GetTime
local FACTION_ALLIANCE, FACTION_HORDE = FACTION_ALLIANCE, FACTION_HORDE

local WorldMap = {}
ns.WorldMap = WorldMap

local ADDON = "Blizzard_WorldMap"

---The world map, once its addon has loaded, or nil. Probe: it's loaded at login on Mainline, but
---it's a load-on-demand Blizzard addon, so don't count on it.
---@return table?
function WorldMap.Get()
    return ns.AddOns.IsLoaded(ADDON) and WorldMapFrame or nil
end

---Whether the world map shows the OpenMap addon's stitched map now: one view over many zones,
---drawn over Blizzard's map, which it keeps on the zone or continent under the middle of the view.
---So zoomed out the map underneath is a continent, and icons kept to zone maps would be gone.
---Through its public API (`OpenMapAPI.IsStitched`, its docs/api.md). False without the addon.
---@return boolean
function WorldMap.Stitched()
    local api = WorldMap.OpenMap()
    if not api then
        return false
    end
    local ok, stitched = pcall(api.IsStitched)
    return ok and stitched and true or false
end

---The OpenMap addon's public API (`OpenMapAPI`, major version 1), or nil without the addon.
---@return table?
function WorldMap.OpenMap()
    local api = _G.OpenMapAPI
    if type(api) == "table" and api.major == 1 and type(api.IsStitched) == "function" then
        return api
    end
end

---A point of one map (x and y from 0 to 1) on the map under OpenMap's stitched view, `hostMap`,
---through the stitched world (`WorldFromMap`, then `MapFromWorld`): outside 0 to 1 where the point
---is past that map's edges, which the view shows too. Nil when OpenMap can't place it, or its
---stitched map isn't up.
---@param fromMap number
---@param hostMap number
---@param x number
---@param y number
---@return number? x
---@return number? y
function WorldMap.OnStitched(fromMap, hostMap, x, y)
    local api = WorldMap.OpenMap()
    if not (api and type(api.WorldFromMap) == "function" and type(api.MapFromWorld) == "function") then
        return nil
    end
    local ok, u, v = pcall(api.WorldFromMap, fromMap, x, y)
    if not (ok and u and v) then
        return nil
    end
    local hx, hy
    ok, hx, hy = pcall(api.MapFromWorld, hostMap, u, v)
    if ok and hx and hy then
        return hx, hy
    end
end

---Shows another map in the world map, as picking it in the map's own dropdown does. Not in
---combat: the map it then lays out has pins the game protects there.
---
---The game is asked to open the map on it (C_Map.OpenWorldMap, which tells the map with an event,
---WORLD_MAP_OPEN, so the change is made by Blizzard's own handler: Blizzard_WorldMap.lua, build
---70938), never the map's own SetMapID: that runs in our call and leaves the map's mapID and the
---quest log beside it tainted (Taint Watcher, a click on a boat, 2026-11-26), and with the
---controller interface on the controller's code then refuses to close the map ("action blocked",
---seen in game 2026-11-16). Seen in game 2026-11-16, on a controller: a travel click changed the
---map and it closed after with no error.
---@param mapID number
---@return boolean shown
function WorldMap.Show(mapID)
    if not (WorldMap.Get() and mapID and C_Map and C_Map.OpenWorldMap) or InCombatLockdown() then
        return false
    end
    C_Map.OpenWorldMap(mapID)
    return true
end

local waiting = {} -- fn -> the function waiting on the addon for it

---Calls `fn(map)` now if the world map has loaded, or else once it does. Waiting with the same
---`fn` again doesn't call it twice; `WorldMap.Cancel(fn)` stops the wait, for a module turned off
---before the map loaded.
---@param fn fun(map: table)
function WorldMap.WhenLoaded(fn)
    local map = WorldMap.Get()
    if map then
        fn(map)
        return
    end
    waiting[fn] = waiting[fn] or function()
        waiting[fn] = nil
        if WorldMapFrame then
            fn(WorldMapFrame)
        end
    end
    ns.AddOns.WhenLoaded(ADDON, waiting[fn])
end

---Stops waiting to call `fn` when the world map loads.
---@param fn function
function WorldMap.Cancel(fn)
    if waiting[fn] then
        ns.AddOns.Cancel(ADDON, waiting[fn])
        waiting[fn] = nil
    end
end


---A data provider for a map to draw our own things on: what the map calls as it changes maps,
---zooms or resizes. `handlers` may have RemoveAllData, RefreshAllData, OnCanvasScaleChanged,
---OnCanvasSizeChanged and OnGlobalAlphaChanged, each called with the provider. Add it with
---`map:AddDataProvider`. Only call this once the map has loaded, since the mixin comes with it.
---@param handlers table<string, fun(provider: table)>
---@return table provider
function WorldMap.NewProvider(handlers)
    local provider = CreateFromMixins(MapCanvasDataProviderMixin)
    for name, fn in pairs(handlers) do
        provider[name] = fn
    end
    return provider
end

---Whether a map (`C_Map.GetMapInfo` of it) is a continent or the world map, as against a zone.
---@param info table?
---@param cosmic? boolean count the cosmic map (Azeroth and beyond) too
---@return boolean
function WorldMap.IsContinent(info, cosmic)
    local types = Enum and Enum.UIMapType
    if not (info and types) then
        return false
    end
    local kind = info.mapType
    return kind == types.Continent or kind == types.World or (cosmic and kind == types.Cosmic) or false
end

-- The map tree --------------------------------------------------------------------------------

---Walks up the map tree from `mapID` to its continent: `for mapID, info in WorldMap.Up(id)`
---gives each map and its `C_Map.GetMapInfo`, the continent (or the world, or a map without info)
---last.
---@param mapID number?
---@return function iterator
function WorldMap.Up(mapID)
    local continent = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
    local done = false
    return function()
        if done or not mapID or mapID == 0 then
            return nil
        end
        local current = mapID
        local info = C_Map.GetMapInfo(current)
        if not info or (info.mapType and info.mapType <= continent) then
            done = true
        else
            mapID = info.parentMapID
        end
        return current, info
    end
end

---The zone `mapID` is in: the map itself when it's a zone, else the first zone above it (for a
---cave or a city's district), or nil above zones.
-- Each map's zone, or false for none, once a walk up the tree has said for sure: the tree doesn't
-- change, and the walk makes garbage (a new C_Map.GetMapInfo table each step, and the iterator),
-- which Gathering Map's minimap icons, asking every frame the player moves, made at ~120 KB a
-- second (the Profiler, 2026-11-29). A walk that met a map without info isn't kept.
---@type table<number, number|false>
local zoneOf = {}

---@param mapID number?
---@return number?
function WorldMap.Zone(mapID)
    local key = ns.IsNumber(mapID) and mapID or nil
    local known = key and zoneOf[key]
    if known ~= nil then
        return known or nil
    end
    local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local found, sure = nil, true
    for id, info in WorldMap.Up(mapID) do
        if not info then
            sure = false
            break
        elseif info.mapType == zone then
            found = id
            break
        end
    end
    if key and sure then
        zoneOf[key] = found or false
    end
    return found
end

---The top map above `mapID` (the world, or Azeroth), under which every zone is.
---@param mapID number?
---@return number?
function WorldMap.Root(mapID)
    local info = mapID and C_Map.GetMapInfo(mapID)
    while info and info.parentMapID and info.parentMapID ~= 0 do
        local parent = C_Map.GetMapInfo(info.parentMapID)
        if not parent then
            break
        end
        info = parent
    end
    return info and info.mapID or nil
end

-- Forever's Azeroth map (Classic map IDs: Kalimdor 1414, Eastern Kingdoms 1415), for finding a
-- zone by name where the player has no map, like in a dungeon.
local AZEROTH = ns.GameData.Map(947, "Azeroth")
WorldMap.AZEROTH = AZEROTH

-- A name made easy to compare: lowercase letters and digits only.
local function plain(text)
    return (text:lower():gsub("[^%w]", ""))
end

---The map called `name`: a zone before any other kind of map with that name, then the first
---zone whose name starts with it, under the top map above the player's (or Azeroth). "#1429" is a
---map ID, as TomTom takes it. Nil when there's none.
---@param name string
---@return number? mapID
function WorldMap.FindMap(name)
    local id = tonumber(name:match("^#(%d+)$"))
    if id then
        return C_Map.GetMapInfo(id) and id or nil
    end
    local wanted = plain(name)
    if wanted == "" or not C_Map.GetMapChildrenInfo then
        return nil
    end
    local root = WorldMap.Root(C_Map.GetBestMapForUnit("player")) or AZEROTH
    local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone
    local exact, other, partial
    for _, info in ipairs(C_Map.GetMapChildrenInfo(root, nil, true) or {}) do
        local have = plain(info.name or "")
        if have == wanted then
            if info.mapType == zone then
                exact = exact or info.mapID
            else
                other = other or info.mapID
            end
        elseif not partial and info.mapType == zone and have:sub(1, #wanted) == wanted then
            partial = info.mapID
        end
    end
    return exact or other or partial
end

---Whether this client lets addons place the map pin (the user waypoint).
---@return boolean
function WorldMap.CanWaypoint()
    return C_Map and C_Map.SetUserWaypoint and C_Map.CanSetUserWaypointOnMap and true or false
end

-- The pin's name. Blizzard's map pin has no label, so what a pin was set on (a node, a quest
-- giver, a dungeon, the note typed after /way) is kept here, with the spot it was set for. It's
-- the pin's name only while the pin is still at that spot, so a pin the player moves or sets by
-- hand has none, and nothing needs clearing. Not saved: it lasts until a /reload.
---@type { mapID: number, x: number, y: number, text: string }?
local note

-- How far apart (0 to 1) the pin and the note's spot may be and still be the same pin, for the
-- rounding the game's pin may do.
local SAME_PIN = 0.0001

-- Whether `pin` (C_Map.GetUserWaypoint's) is on `mapID` at x, y.
local function pinAt(pin, mapID, x, y)
    if not (pin and pin.uiMapID == mapID and pin.position) then
        return false
    end
    local px, py = pin.position.x, pin.position.y
    return ns.IsNumber(px) and ns.IsNumber(py) and math.abs(px - x) < SAME_PIN
        and math.abs(py - y) < SAME_PIN
end

---The name the map pin was given when it was set (WorldMap.SetWaypoint's `text`), or nil for a
---pin with none, one set another way, or no pin.
---@param pin? table the pin (C_Map.GetUserWaypoint's), read now when not given
---@return string?
function WorldMap.WaypointNote(pin)
    if not note then
        return nil
    end
    if pin == nil then
        pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
    end
    if pinAt(pin, note.mapID, note.x, note.y) then
        return note.text
    end
    return nil
end

---Whether the map pin is on `mapID` at x, y (0 to 1), allowing for the rounding the game's pin
---may do: for something that set the pin there and wants to know it's still there.
---@param mapID number
---@param x number
---@param y number
---@return boolean
function WorldMap.PinAt(mapID, x, y)
    local pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
    return pinAt(pin, mapID, x, y)
end

---Puts Blizzard's map pin on `mapID` at x, y (0 to 1) and tracks it, so the game draws the pin
---and its marker in the world. False with why not: "unavailable" (this client can't), "range"
---(x or y outside 0 to 1), or "map" (no pin allowed on that map, like inside a dungeon). With
---`text`, the pin has that name (WorldMap.WaypointNote) for whatever shows the pin.
---@param mapID number
---@param x number
---@param y number
---@param text? string
---@return boolean ok
---@return string? reason
function WorldMap.SetWaypoint(mapID, x, y, text)
    if not WorldMap.CanWaypoint() then
        return false, "unavailable"
    end
    if x < 0 or x > 1 or y < 0 or y > 1 then
        return false, "range"
    end
    if not C_Map.CanSetUserWaypointOnMap(mapID) then
        return false, "map"
    end
    local point
    if UiMapPoint and UiMapPoint.CreateFromCoordinates then
        point = UiMapPoint.CreateFromCoordinates(mapID, x, y)
    else
        point = { uiMapID = mapID, position = CreateVector2D(x, y) }
    end
    -- Before the pin, whose USER_WAYPOINT_UPDATED redraws what shows it, with the name.
    note = ns.IsText(text, true) and { mapID = mapID, x = x, y = y, text = text } or nil
    C_Map.SetUserWaypoint(point)
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        -- On Forever the pin /way set wasn't tracked a moment later, though the same call made by
        -- hand then took (docs/forever-api.md): asked again on the next frame if it didn't stick.
        local isTracked = C_SuperTrack.IsSuperTrackingUserWaypoint
        if isTracked and C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if C_Map.HasUserWaypoint and ns.IsTrue(C_Map.HasUserWaypoint())
                    and not ns.IsTrueOrSecret(isTracked()) then
                    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
                end
            end)
        end
    end
    return true
end

---A map's name, or `fallback` for a map the game doesn't know.
---@param mapID number
---@param fallback? string
---@return string?
function WorldMap.MapName(mapID, fallback)
    local info = mapID and C_Map.GetMapInfo(mapID)
    return info and info.name or fallback
end

-- C_Map.GetPlayerMapPosition makes a new Vector2D each call, with Vector2DMixin's sixteen methods
-- copied into it (CreateVector2D, Blizzard_SharedXML/Vector2D.lua on the `forever` branch): about
-- 1.3 KB of garbage a call. The Waypoints arrow asks every frame and Gathering Map's minimap
-- icons every frame while the player moves, which came to around 100 KB a second (issue #62). So
-- a spot read is kept for each map and given again for MOVING_EVERY seconds while the player
-- moves, which is less than a pixel on the minimap even when riding, and for STILL_EVERY while they
-- stand still (looked at again now and then all the same: on a boat the speed reads 0).
local MOVING_EVERY = 0.05
local STILL_EVERY = 0.5
local spots = {} -- mapID -> { x, y, at = GetTime() it was read }, one table per map, reused

local function moving()
    local speed = GetUnitSpeed and GetUnitSpeed("player")
    return not (ns.IsNumber(speed) and speed == 0)
end

---Where the player stands on `mapID` (the map they're on, by default): the map and x, y from 0
---to 1. Nil when it can't be read, as in an instance or while it's secret. It can be up to a
---twentieth of a second old while the player moves, and half a second while they stand still.
---@param mapID? number
---@return number? mapID
---@return number? x
---@return number? y
function WorldMap.PlayerPosition(mapID)
    if not (C_Map and C_Map.GetPlayerMapPosition) then
        return nil
    end
    mapID = mapID or (C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
    if not (ns.IsReadable(mapID) and mapID) then
        return nil
    end
    local now = GetTime()
    local spot = spots[mapID]
    if spot and now - spot.at < (moving() and MOVING_EVERY or STILL_EVERY) and now >= spot.at then
        return mapID, spot[1], spot[2]
    end
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    local x, y = position and position.x, position and position.y
    if not (ns.IsReadable(x) and ns.IsReadable(y) and x and y) then
        if spot then
            spot.at = -1 -- not on this map now, or secret: read it again next time
        end
        return nil
    end
    if not spot then
        spot = {}
        spots[mapID] = spot
    end
    spot[1], spot[2], spot.at = x, y, now
    return mapID, x, y
end

---Where the player stands on their zone's map, so a spot in a district or below ground goes on
---the zone's map with the rest: the zone map ID, x, y, or nil where it can't be read.
---@return number? mapID
---@return number? x
---@return number? y
function WorldMap.PlayerZonePosition()
    local mapID, x, y = WorldMap.PlayerPosition()
    local zone = mapID and WorldMap.Zone(mapID)
    if zone and zone ~= mapID then
        return WorldMap.PlayerPosition(zone)
    end
    return mapID, x, y
end

local spot -- one vector for every Explored call, made at the first

---Whether this character has explored a spot of a map (`x`, `y` from 0 to 1). True on a map with
---nothing to explore, as a city's or a dungeon's (Lib/Generated/ExplorableMaps.lua), and where
---the game can't say.
---@param mapID number
---@param x number
---@param y number
---@return boolean
function WorldMap.Explored(mapID, x, y)
    local at = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition
    local art = at and mapID and C_Map and C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
    local explorable = ns.TableData and ns.TableData.explorableMaps
    if not (art and explorable and explorable[art]) then
        return true
    end
    spot = spot or CreateVector2D(0, 0)
    spot:SetXY(x, y)
    local areas = at(mapID, spot)
    return type(areas) == "table" and #areas > 0
end

-- Map art ----------------------------------------------------------------------------------------

---A tile's size on the map and in its file, as Blizzard draws an explored area's tiles: a full
---tile (`index` under `count`) fills its file; the last in a row or column is what's left of
---`total`, in a file rounded up to a power of two.
---@param total number the area's width (or height) in map pixels
---@param tile number the map's tile width (or height)
---@param index number which tile along it, from 1
---@param count number how many tiles it takes
---@return number size in map pixels
---@return number file the file's size
function WorldMap.TileSize(total, tile, index, count)
    if index < count then
        return tile, tile
    end
    local size = total % tile
    if size == 0 then
        size = tile
    end
    local file = 16
    while file < size do
        file = file * 2
    end
    return size, file
end

---Draws one area of a zone's map art in its tiles, tinted `r`, `g`, `b`: an explored area as the
---world map draws it, or one Unexplored Areas draws. `area` is { width, height, x, y, file IDs... },
---its size and top left corner in map pixels and its tiles' files by row. `texture()` gives the
---next texture to draw a tile with, on a frame the size of the map's canvas. Unexplored Areas and
---the Settings page's sample map (Lib/PreviewMap.lua) both draw with it.
---@param texture fun(): table
---@param area table
---@param tileWidth number
---@param tileHeight number
---@param r number
---@param g number
---@param b number
function WorldMap.DrawArea(texture, area, tileWidth, tileHeight, r, g, b)
    local width, height, x, y = area[1], area[2], area[3], area[4]
    local wide, tall = ceil(width / tileWidth), ceil(height / tileHeight)
    for row = 1, tall do
        local pixelHeight, fileHeight = WorldMap.TileSize(height, tileHeight, row, tall)
        for column = 1, wide do
            local pixelWidth, fileWidth = WorldMap.TileSize(width, tileWidth, column, wide)
            local tile = texture()
            tile:SetTexture(area[4 + (row - 1) * wide + column], nil, nil, "TRILINEAR")
            tile:SetSize(pixelWidth, pixelHeight)
            tile:SetTexCoord(0, pixelWidth / fileWidth, 0, pixelHeight / fileHeight)
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", x + tileWidth * (column - 1), -(y + tileHeight * (row - 1)))
            tile:SetVertexColor(r, g, b)
            tile:Show()
        end
    end
end

local sizes = {} -- mapID -> { width, height } in yards, or false: a map's size never changes

---A map's size in yards (C_Map.GetMapWorldSize), or nil when the game can't say, as for a map
---with no place in the world. Asked once per map.
---@param mapID number
---@return number? width
---@return number? height
function WorldMap.Size(mapID)
    if mapID == nil then
        return nil
    end
    local size = sizes[mapID]
    if size == nil then
        size = false
        local width, height
        if C_Map and C_Map.GetMapWorldSize then
            width, height = C_Map.GetMapWorldSize(mapID)
        end
        if ns.IsNumber(width) and ns.IsNumber(height) and width > 0 and height > 0 then
            size = { width, height }
        end
        sizes[mapID] = size
    end
    if size then
        return size[1], size[2]
    end
end

-- Directions ----------------------------------------------------------------------------------

---How far and which way one spot on a map is from another, for an arrow. Spots are 0 to 1 across
---and down the map, as C_Map gives them, and `width` and `height` are the map's size in yards
---(C_Map.GetMapWorldSize). The angle is counter-clockwise from north in radians, 0 to 2 pi, like
---GetPlayerFacing, so an arrow pointing ahead turns by `angle - facing`.
---@param width number yards
---@param height number yards
---@param fromX number
---@param fromY number
---@param toX number
---@param toY number
---@return number yards
---@return number angle
function WorldMap.Toward(width, height, fromX, fromY, toX, toY)
    local east = (toX - fromX) * width
    local south = (toY - fromY) * height
    return sqrt(east * east + south * south), atan2(-east, -south) % (2 * pi)
end

-- Points ----------------------------------------------------------------------------------------
-- A point is a spot on a map the way the map pin (C_Map.GetUserWaypoint) is one:
-- { uiMapID = mapID, position = { x = x, y = y } }, x and y from 0 to 1.

---The spot of a list nearest a place on the same map, and how far it is in yards: spots `{ x, y }`
---0 to 1 across and down a map `width` by `height` yards (WorldMap.Size), and the place `x`, `y`
---the same way. Nil for an empty list.
---@param spots table[]
---@param width number
---@param height number
---@param x number
---@param y number
---@return table? spot
---@return number? yards
function WorldMap.Nearest(spots, width, height, x, y)
    local best, bestSquared
    for _, spot in ipairs(spots) do
        local east, south = (spot.x - x) * width, (spot.y - y) * height
        local squared = east * east + south * south
        if not bestSquared or squared < bestSquared then
            best, bestSquared = spot, squared
        end
    end
    return best, bestSquared and sqrt(bestSquared)
end

-- The game's own spot for a quest: its next waypoint, else its icon on the player's map or above.
local function gameQuestPoint(questID)
    if C_QuestLog.GetNextWaypoint then
        local mapID, x, y = C_QuestLog.GetNextWaypoint(questID)
        if mapID and x and y then
            return { uiMapID = mapID, position = { x = x, y = y } }
        end
    end
    if not C_QuestLog.GetQuestsOnMap then
        return nil
    end
    for mapID in WorldMap.Up(C_Map.GetBestMapForUnit("player")) do
        for _, quest in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
            if quest.questID == questID and quest.x and quest.y then
                return { uiMapID = mapID, position = { x = quest.x, y = quest.y } }
            end
        end
    end
    return nil
end

-- QuestieDB's estimate, for the quests the game has no map data for (all but a few of Forever's
-- own, docs/forever-api.md): who takes a ready quest back, else the nearest spawn on the player's
-- zone map of what its unfinished objectives have the player go to (Lib/QuestieDB.lua's
-- TurnInSpots and QuestSpots). Where the zone has none, the first of them on another map, so an
-- arrow still points the way. Kept for each quest: its spots while the player's zone, whether
-- it's ready, and which objectives are done stay the same; and the spot picked, looked at again
-- each ESTIMATE_EVERY seconds, which another takes over from only once it's clearly nearer, so the
-- point doesn't jump back and forth between two as the player walks between them. The same spot
-- gives the same point table, so its route (FromPlayer) is worked out once.
local ESTIMATE_EVERY = 2 -- seconds
local SWITCH = 0.8 -- another spot takes over once it's nearer than this much of the picked one's yards
local estimates = {} -- quest ID -> { map, state, spots, spot, point, at }

-- What decides a quest's spots besides the map: "ready", or which objectives are finished.
local function questState(questID)
    if ns.Quests.IsReady(questID) then
        return "ready"
    end
    local done = {}
    for index in pairs(ns.QuestieDB.FinishedObjectives(questID)) do
        done[#done + 1] = index
    end
    sort(done)
    return "done:" .. concat(done, ",")
end

-- The spots a quest's point is picked from on `mapID`, and the one to use where there are none.
local function estimateSpots(questID, mapID, state)
    local QuestieDB = ns.QuestieDB
    if state == "ready" then
        local here = QuestieDB.TurnInSpots(questID, mapID)
        if here then
            return here
        end
        local anywhere = QuestieDB.TurnInSpots(questID)
        return nil, anywhere and anywhere[1]
    end
    local done = QuestieDB.FinishedObjectives(questID)
    local function open(list)
        local out = {}
        for _, spot in ipairs(list or {}) do
            if not (spot.objective and done[spot.objective]) then
                out[#out + 1] = spot
            end
        end
        return out
    end
    local here = open(QuestieDB.QuestSpots(questID, mapID))
    if #here > 0 then
        return here
    end
    return nil, open(QuestieDB.QuestSpots(questID))[1]
end

local function pointAt(spot)
    return { uiMapID = spot.uiMapID, position = { x = spot.x, y = spot.y } }
end

local function estimate(questID)
    if not (ns.QuestieDB and ns.OtherAddons.On("questieDB") and ns.QuestieDB.IsReady()) then
        return nil
    end
    local mapID, px, py = WorldMap.PlayerZonePosition()
    if not mapID then
        return nil -- in an instance, where QuestieDB's spots are no help
    end
    local now = GetTime()
    local kept = estimates[questID]
    if kept and kept.map == mapID and now >= kept.at and now - kept.at < ESTIMATE_EVERY then
        return kept.point
    end
    local state = questState(questID)
    if not (kept and kept.map == mapID and kept.state == state) then
        local spots, away = estimateSpots(questID, mapID, state)
        kept = { map = mapID, state = state, spots = spots, point = away and pointAt(away) or nil }
        estimates[questID] = kept
    end
    kept.at = now
    local width, height = WorldMap.Size(mapID)
    if kept.spots and not width then
        kept.point = kept.point or pointAt(kept.spots[1])
    elseif kept.spots then
        local best, yards = WorldMap.Nearest(kept.spots, width, height, px, py)
        local held = kept.spot
        if held and best ~= held then
            local east, south = (held.x - px) * width, (held.y - py) * height
            if yards >= SWITCH * sqrt(east * east + south * south) then
                best = held
            end
        end
        if best ~= held then
            kept.spot, kept.point = best, pointAt(best)
        end
    end
    return kept.point
end

---Where a quest is, as a point: the next stop the game routes through to get there (a quest in
---another zone), or else its spot on the player's map or a map above it, up to the continent.
---Both are the quest's own map icon, from Mainline's C_QuestLog. Where the game has none, as for
---nearly every Classic quest, QuestieDB's estimate while Compatible Addons' QuestieDB is on: who
---takes a ready quest back, else the nearest spawn on the player's zone map of what its unfinished
---objectives ask for (or, with none there, one on another map). `from` asks for one of them alone:
---`"game"`, or `"questie"` for the estimate. Nil when neither has one.
---@param questID number
---@param from? string `"game"` or `"questie"`
---@return table? point
function WorldMap.QuestPoint(questID, from)
    if not C_QuestLog then
        return nil
    end
    if from ~= "questie" then
        local point = gameQuestPoint(questID)
        if point or from == "game" then
            return point
        end
    end
    return estimate(questID)
end

---Forgets QuestPoint's estimates, for the tests.
function WorldMap.ResetEstimates()
    estimates = {}
end

---Where the player's corpse is, as a point: on the player's map or the first map above it that
---has it (a corpse in the next zone), up to the continent. Blizzard's map draws its tombstone
---from the same call. Nil while there's no corpse.
---@return table? point
function WorldMap.CorpsePoint()
    if not (C_DeathInfo and C_DeathInfo.GetCorpseMapPosition) then
        return nil
    end
    for mapID in WorldMap.Up(C_Map.GetBestMapForUnit("player")) do
        local position = C_DeathInfo.GetCorpseMapPosition(mapID)
        if position then
            return { uiMapID = mapID, position = position }
        end
    end
    return nil
end

-- The maps a point can be pointed at on, from its own up to its continent, each with the point's
-- spot on it and the map's size: { mapID, target, width, height }. Worked out once per point
-- (weak keys: gone with the point), so each look only reads where the player is.
local routes = setmetatable({}, { __mode = "k" })

local function route(point)
    local steps = {}
    local pinMap = point.uiMapID
    local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
    local continent, world
    if C_Map.GetWorldPosFromMapPos then
        continent, world = C_Map.GetWorldPosFromMapPos(pinMap, point.position)
    end
    for mapID, info in WorldMap.Up(pinMap) do
        if not info or (info.mapType and info.mapType < continentType) then
            break -- past the continent: another continent's point has no direction from here
        end
        local target = point.position
        if mapID ~= pinMap then
            target = nil
            if world and C_Map.GetMapPosFromWorldPos then
                local _, pos = C_Map.GetMapPosFromWorldPos(continent, world, mapID)
                target = pos
            end
        end
        local width, height = WorldMap.Size(mapID)
        steps[#steps + 1] = { mapID = mapID, target = target, width = width, height = height }
    end
    return steps
end

---How far a point is from the player in yards and its direction (WorldMap.Toward's angle), on
---the point's own map or the first map above it the player is also on, so a pin in the next zone
---still points the right way. Nil when the game can't say: no point, in an instance, another
---continent. Keep the same point table between calls, so its route is worked out once.
---@param point table?
---@return number? yards
---@return number? angle
function WorldMap.FromPlayer(point)
    if not (point and point.uiMapID and point.position) then
        return nil
    end
    local steps = routes[point]
    if not steps then
        steps = route(point)
        routes[point] = steps
    end
    for _, step in ipairs(steps) do
        local _, px, py = WorldMap.PlayerPosition(step.mapID)
        if px then
            local target, width, height = step.target, step.width, step.height
            if target and width and not (px == 0 and py == 0) then
                -- Read x and y, not GetXY: on Forever the waypoint's position is a plain table.
                local tx, ty = target.x, target.y
                if ns.IsReadable(tx) and ns.IsReadable(ty) then
                    return WorldMap.Toward(width, height, px, py, tx, ty)
                end
            end
        end
    end
    return nil
end

-- Sides -----------------------------------------------------------------------------------------
-- Map data marks what belongs to a faction with "A" (Alliance) or "H" (Horde).

local SIDES = { Alliance = "A", Horde = "H" }
local SIDE_NAMES = { A = FACTION_ALLIANCE, H = FACTION_HORDE }

---The player's side, "A" or "H", or nil when the game doesn't say.
---@return string?
function WorldMap.PlayerSide()
    return SIDES[UnitFactionGroup("player") or ""]
end

---A side's faction name in the player's language ("Horde"), or nil for any other letter.
---@param side string
---@return string?
function WorldMap.SideName(side)
    return SIDE_NAMES[side]
end

-- The filter menu -------------------------------------------------------------------------------
-- The funnel at the world map's top right. Every module's entries go under one Forever++ title,
-- after Blizzard's own, in one fixed order, so the menu reads as one addon's whatever is on.
-- Blizzard's menus can't take an addition back, so ours is made once, at the first AddFilter, and
-- asks each module whether it has anything to show each time the menu opens. Probe: Menu.ModifyMenu
-- and the checkbox API are Mainline's.

-- Blizzard's tag for the menu (WorldMapTrackingOptionsButtonMixin:SetupMenu,
-- Blizzard_WorldMapTemplates.lua: rootDescription:SetTag).
local FILTER_TAG = "MENU_WORLD_MAP_TRACKING"

local filters = {} -- { order, shown, build }, in order
local filterAdded = false

local function buildFilters(_, root)
    local titled = false
    for _, filter in ipairs(filters) do
        if filter.shown() then
            if not titled then
                titled = true
                root:CreateDivider()
                root:CreateTitle(ns.title)
            end
            filter.build(root)
        end
    end
end

---Adds a module's entries to the world map's filter menu, under the Forever++ title. Call it once,
---as the file loads: `shown()` says each time the menu opens whether the module has entries now
---(it's on), and `build(root)` adds them. `order` places them among the other modules' (lowest
---first).
---@param order number
---@param shown fun(): boolean
---@param build fun(root: table)
function WorldMap.AddFilter(order, shown, build)
    filters[#filters + 1] = { order = order, shown = shown, build = build }
    table.sort(filters, function(a, b)
        return a.order < b.order
    end)
    if not filterAdded and Menu and Menu.ModifyMenu then
        filterAdded = true
        Menu.ModifyMenu(FILTER_TAG, buildFilters)
    end
end

---A filter menu entry for a layer of icons: a checkbox that shows or hides the layer, with a
---submenu of a checkbox for each kind of icon in it. Picking a kind keeps the menu open, to switch
---several. A kind is `{ name, get = fn, set = fn(on), disabled = text? }`; with `disabled`, it's
---greyed out and its tooltip says that text.
---@param root table the menu, as `build` gets it
---@param name string
---@param get fun(): boolean
---@param set fun(on: boolean)
---@param kinds table[]
function WorldMap.FilterLayer(root, name, get, set, kinds)
    local box = root:CreateCheckbox(name, function()
        return get() and true or false
    end, function()
        set(not get())
    end)
    for _, kind in ipairs(kinds) do
        local entry = box:CreateCheckbox(kind.name, function()
            return kind.get() and true or false
        end, function()
            kind.set(not kind.get())
            return MenuResponse and MenuResponse.Refresh or nil
        end)
        if kind.disabled and entry.SetEnabled then
            entry:SetEnabled(false)
            if entry.SetTooltip then
                entry:SetTooltip(function(tooltip)
                    GameTooltip_SetTitle(tooltip, kind.name)
                    GameTooltip_AddNormalLine(tooltip, kind.disabled)
                end)
            end
        end
    end
end

-- Blizzard's panels ---------------------------------------------------------------------------

-- The CVars of Blizzard's checkboxes for the player's and the cursor's coordinates on the map
-- (Settings > Gameplay > Interface > Coordinates). Forever only; see docs/forever-api.md.
WorldMap.COORDS_CVARS = { "worldMapShowPlayerCoords", "worldMapShowCursorCoords" }

local coords -- false once looked for and not there

---Blizzard's coordinates panel: the map's overlay frame with a CursorCoords row and a
---PlayerCoords row, or nil before the map loads or on a client without it. It has no name, so
---it's found by its parts.
---@return table?
function WorldMap.CoordsPanel()
    if coords == nil then
        local map = WorldMap.Get()
        if not map then
            return nil
        end
        coords = false
        for _, frame in ipairs(map.overlayFrames or {}) do
            if frame.CursorCoords and frame.PlayerCoords then
                coords = frame
                break
            end
        end
    end
    return coords or nil
end
