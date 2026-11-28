-- Lib/Generated/ZoneCrossings.lua: where a zone can be walked out of into the next one, for
-- Points of Interest's zone crossing arrows. Nothing in the client's tables says where the ways
-- between zones are (docs/forever-api.md), but each continent's map files do, read by
-- terrain.lua: which zone every 33-yard chunk is in, how high the ground is, where it's painted
-- as road, where it's cut away, and where the buildings stand. From those, in this order:
--
-- 1. Roads (readRoads, bridges). A cell is road where a texture named for a road is painted, or
--    one that's laid down in long thin ribbons as only a road is. A road that stops at a
--    riverbank, a gate, or a border and starts again in line beyond it is joined up.
-- 2. Where a road crosses a border (roadCrossings) is a crossing, into the zone the road is in
--    some way further on: at a corner where three zones meet, each road gets its own arrow to
--    its own zone, and a road that only clips a zone's corner gets none into it.
-- 3. Tunnels (tunnelsOf): a building with a hole cut in the ground under it in two zones joins
--    them (Dun Algaz, the Talondeep Path, Timbermaw Hold).
-- 4. Twins (zonesOf, twinCrossing): an area the game files under two zones by one name is a way
--    between them (Thandol Span, the Great Lift), unless it runs along the border (a river).
-- 5. Open ground (waysOf): for each two zones that share a border, the way between their cores
--    that costs least, away from the roads already found: a steep step costs as much as 21
--    gentle ones and a step off a road as much as 3 along it, and none may be steeper than a
--    character can walk. A zone's core is its biggest stretch of ground joined by gentle steps.
--    A way with a steep step or a swim is `rough` (the addon shows those only when asked),
--    unless it's a ramp or a road leads up to it (Find).
-- 6. A road that runs up to a border and stops (roadEnds), for two zones with nothing surer
--    between them: a pass or a gate whose far side paints no road.
-- 7. Each arrow sits a short way inside its zone, the same on every map, back along the road
--    and pointing along it toward the border (roadArrow, groundArrow, twinArrow). Repeats go
--    (withoutRepeats).
-- 8. An arrow that would stand on another of the map's icons (M.Icons: the dungeons, flight
--    masters, boats, zeppelins, tram, spirit healers, and capitals the addon places by hand in
--    Data/PointsOfInterest.lua) moves to the nearest spot clear of them, still in its zone and
--    by its border: beside the icon along the border before deeper into the zone, and never
--    more than an arrow and a half on screen. One with no such spot stays, and the addon draws
--    it under the icon (onIcon, clearSpot).
--
-- What it can't show: a way into a city that has no ground of its own (Ironforge, Undercity), a
-- city's lift, a portal, walls on open ground, and invisible walls. Those, and an arrow of its
-- own that's wrong, are mended by hand in the addon's Data/ZoneCrossings.lua, never here or in
-- its output. docs/forever-api.md has the in-game checks.
local CSV = require("csv")
local Lua = require("luaout")
local Terrain = require("terrain")

local M = {
    path = "ForeverPlusPlus/Lib/Generated/ZoneCrossings.lua",
    tables = { "UiMap", "UiMapAssignment", "AreaTable", "Map" },
    terrain = true, -- reads the continents' map files, through Build's `files`
}

local Int, Number = CSV.Int, CSV.Number
local floor, atan2, max, min = math.floor, math.atan2, math.max, math.min

-- Every limit, as rise over run (1.0 is 45 degrees) unless it says otherwise. On M so a tool can
-- try others; Find reads them.
M.LIMITS = {
    -- A gentle step: a zone's core is joined by these, and a second way between two zones must be
    -- no steeper. Roads and open ground are gentler than this; most mountainsides aren't.
    core = 0.6,
    -- The steepest step a way between zones may have. The game lets a character climb up to
    -- about 50 degrees (1.19), but a way that needs that is a climb, not a road.
    walk = 1.2,
    -- What a swim costs: more than any gentle step, so a dry way is always taken first.
    swim = 0.8,
    -- What a step onto or off a hole in the ground costs (a building stands there).
    hole = 0.7,
    -- What a step steeper than gentle costs on top of a gentle one's 1, so a way goes a long way
    -- round to stay on a road; and how many such steps (8.3 yards each) a way between zones may
    -- have and still be a road: a road has a few short rises, a climb over a ridge dozens.
    climb = 20,
    climbs = 18,
    -- How many steep steps a second or third way between the same two zones may have.
    again = 0,
    -- A ramp: at most this many steep steps, and never more than `hump` yards above both its
    -- ends (Find's `rough`).
    ramp = 8, hump = 10,
    -- How much of a cell must be painted with a road texture to be road (the paint is thin at a
    -- road's edges), how little still counts when it's joined to such a cell, and what a step
    -- off the road costs against one along it.
    road = 0.3, faint = 0.1, offroad = 3,
    -- What share of the cells a texture covers must lie in ribbons, and how many must, for the
    -- texture to be a road's by its shape, and how long (cells) one of its ribbons must be
    -- (readRoads). The textures named for roads score 0.6 and over; from 0.5 down they're a mix
    -- of real roads with brush, rubble, and cracked rock (docs/forever-api.md).
    ribbon = 0.6, ribbonCells = 150, ribbonLong = 24,
    -- The longest bridge or gate (cells) between two ends of a road in line, and how near
    -- (cells) water, a hole, or a border a road's end must be to be one.
    bridge = 16, bank = 8,
    -- Deepest water (yards) walked through, not swum.
    wade = 1.5,
    -- How far (cells) water may be from gentle dry ground and still be swum: a river or a shore.
    shore = 4,
    -- Most ways between two zones.
    ways = 3,
    -- How far apart (cells) a twin's two areas may be and still be one way (a tunnel's length);
    -- what share of an area's cells may be under water before it's a river, not a way; and how
    -- many cells of its two halves may touch, against the smaller half's breadth (the square
    -- root of its cells), before it runs along the border instead of across it.
    twin = 72, twinWet = 0.5, twinAlong = 3,
    -- How far apart (cells) a building's two holes in the ground must be to be a tunnel's two
    -- mouths, not one mouth on the border.
    mouths = 6,
    -- How far (cells) around a crossing the border is closed before looking for another, and
    -- how near two arrows into the same zone may be and still be two ways (withoutRepeats).
    apart = 48,
    -- How near (cells) two things are the same thing: a climb and the gentle way beside it,
    -- two crossings of one road, a tunnel's mouth and a road through it.
    merge = 20,
    -- How far into its zone from the border an arrow sits, as a share of the map's width (about
    -- an arrow's own length on screen), along the road if there is one; how many cells nearer
    -- the border the spot it points at is; and how near (cells) a road must come to a gate, a
    -- bridge's end, or a named pass for the arrow to sit on it.
    back = 0.03, aim = 4, reach = 24,
    -- How far (cells) a road must run on either side of a border to be a crossing of it, and
    -- how near (cells) two of a road's border cells are one crossing.
    follow = 24, stub = 6, join = 3,
    -- How far (cells) short of a border a road may stop and still lead to it (roadEnds).
    short = 16,
    -- Keeping an arrow off the map's other icons (onIcon, clearSpot): the map window's width on
    -- screen at its smaller size and an arrow's size, in pixels (Points of Interest draws it at
    -- 22), and how far it may move to clear one, in arrows. Further than that it would stand
    -- away from its crossing (2 sent Tanaris' arrow to Thousand Needles south of Gadgetzan,
    -- three arrows from the border), so it stays and is drawn under the icon.
    screen = 700, arrow = 22, slide = 1.5,
    -- How much further back, as a share of `back`, each next arrow of one road stands when the
    -- road leads into more than one zone (a fork just over the border).
    row = 1.25,
}

-- For summary.lua: a crossing's key (its map, the map it leads to, and where) and the line.
function M.Entry(line, state)
    local map = line:match("^    %[(%d+)%] = {")
    if map then
        state.map = map
        return
    end
    local x, y, to = line:match("^        { ([%d.]+), ([%d.]+), (%d+),")
    if x and state.map then
        return ("crossing %s>%s %s,%s"):format(state.map, to, x, y), line
    end
end

-- Zone maps by ID with their rectangle in world yards and continent, and which zone map each
-- area is in (through its parents).
local function zonesOf(t)
    local types = {}
    for _, row in ipairs(CSV.Records(t.UiMap, "UiMap", { "ID", "Name_lang", "Type", "System" })) do
        types[Int(row.ID, "UiMap.ID")] = {
            name = row.Name_lang, type = Int(row.Type, "Type"), system = Int(row.System, "System"),
        }
    end
    local zones, byArea = {}, {}
    for _, row in ipairs(CSV.Records(t.UiMapAssignment, "UiMapAssignment", { "UiMapID", "MapID",
        "AreaID", "Region_0", "Region_1", "Region_3", "Region_4", "OrderIndex" })) do
        local id = Int(row.UiMapID, "UiMapID")
        local info = types[id]
        if info and info.type == 3 and info.system == 0 and Int(row.OrderIndex) == 0 then
            local zone = {
                id = id, name = info.name, continent = Int(row.MapID, "MapID"),
                area = Int(row.AreaID, "AreaID"),
                minX = Number(row.Region_0), minY = Number(row.Region_1),
                maxX = Number(row.Region_3), maxY = Number(row.Region_4),
            }
            -- How far inside the zone its arrows sit, in cells: a share of its map's width, so
            -- they stand the same short way in from the border on every map, a city's or the
            -- Barrens'.
            zone.back = max(3, floor(M.LIMITS.back * (zone.maxY - zone.minY) / Terrain.CELL + 0.5))
            zones[id] = zone
            if zone.area ~= 0 then
                byArea[zone.area] = zone
            end
        end
    end
    local parent, areas = {}, {}
    for _, row in ipairs(CSV.Records(t.AreaTable, "AreaTable", { "ID", "ParentAreaID", "ZoneName",
        "AreaName_lang" })) do
        local id = Int(row.ID, "AreaTable.ID")
        parent[id] = Int(row.ParentAreaID, "ParentAreaID")
        areas[id] = { key = row.ZoneName, name = row.AreaName_lang }
    end
    -- An area's zone map: the nearest of it and its parents that a zone map is assigned.
    local zoneOfArea = setmetatable({}, { __index = function(cache, area)
        local at, found, steps = area, false, 0
        while at and at ~= 0 and steps < 10 do
            if byArea[at] then
                found = byArea[at]
                break
            end
            at, steps = parent[at], steps + 1
        end
        cache[area] = found
        return found
    end })
    -- Twins: two sub-areas the game gives one internal name (AreaTable.ZoneName), each filed
    -- under a different zone of the same continent. That's how the game names a way the two
    -- zones share, on each zone's side of it: Thandol Span in the Arathi Highlands and in the
    -- Wetlands, Dun Algaz in the Wetlands and Loch Modan, the Great Lift at the top and the
    -- bottom. A river, lake, or sea named on both sides is a twin too; Find drops those as water.
    local byKey = {}
    for id, area in pairs(areas) do
        local zone = zoneOfArea[id]
        if parent[id] ~= 0 and zone and zone.area ~= id and area.key ~= "" then
            byKey[area.key] = byKey[area.key] or {}
            table.insert(byKey[area.key], { id = id, zone = zone })
        end
    end
    local twins = {}
    for _, list in pairs(byKey) do
        table.sort(list, function(x, y) return x.id < y.id end)
        for i = 1, #list do
            for j = i + 1, #list do
                local x, y = list[i], list[j]
                if x.zone.id ~= y.zone.id and x.zone.continent == y.zone.continent then
                    twins[#twins + 1] = { x.id, y.id, x.zone, y.zone, name = areas[x.id].name }
                end
            end
        end
    end
    table.sort(twins, function(x, y) return x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]) end)
    return zones, zoneOfArea, twins
end

-- The continents to read: every map two zone maps or more are assigned to, with its WDT.
local function continentsOf(t, zones)
    local wdt = {}
    for _, row in ipairs(CSV.Records(t.Map, "Map", { "ID", "WdtFileDataID", "MapName_lang" })) do
        wdt[Int(row.ID, "Map.ID")] = { file = Int(row.WdtFileDataID, "WdtFileDataID"), name = row.MapName_lang }
    end
    local count = {}
    for _, zone in pairs(zones) do
        count[zone.continent] = (count[zone.continent] or 0) + 1
    end
    local list = {}
    for mapID, n in pairs(count) do
        if n >= 2 and wdt[mapID] and wdt[mapID].file ~= 0 then
            list[#list + 1] = { id = mapID, wdt = wdt[mapID].file, name = wdt[mapID].name }
        end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

-- One continent's cells, as flat tables by cell index (row * SIDE + column, 64 cells to a tile
-- side): the zone map, its height, how steep it is to cross east-west and north-south, whether
-- it's a hole, and whether it's under deeper water than wading; and for the cells of a twin
-- area (`marked`), which area.
local SIDE = 64 * 64
local EAST, SOUTH = 1, SIDE
local NEIGHBOURS = { -SIDE, SIDE, -1, 1 }

-- A cell's world position (yards; x north, y west), from its index: tile 32 is the middle.
local function worldOf(index)
    local row, col = floor(index / SIDE), index % SIDE
    return (32 * 64 - row - 0.5) * Terrain.CELL, (32 * 64 - col - 0.5) * Terrain.CELL
end

-- The middle of some cells in world yards.
local function middleOf(indexes)
    local sx, sy = 0, 0
    for _, index in ipairs(indexes) do
        local x, y = worldOf(index)
        sx, sy = sx + x, sy + y
    end
    return sx / #indexes, sy / #indexes
end

-- The cell of some nearest a spot in world yards; of two as near, the first.
local function nearestTo(indexes, x, y)
    local best, found = math.huge, indexes[1]
    for _, index in ipairs(indexes) do
        local ix, iy = worldOf(index)
        local d = (ix - x) ^ 2 + (iy - y) ^ 2
        if d < best then
            best, found = d, index
        end
    end
    return found
end

local function readCells(continent, files, zoneOfArea, marked)
    local cells = { zone = {}, height = {}, east = {}, south = {}, hole = {}, wet = {}, water = {},
        twin = {}, count = 0 }
    local wade = M.LIMITS.wade
    for _, tile in ipairs(Terrain.Tiles(files.Get(continent.wdt))) do
        local ty, tx = tile[1], tile[2]
        for _, chunk in ipairs(Terrain.Read(files.Tile(continent.id, ty, tx, tile[3]))) do
            local z = zoneOfArea[chunk.area]
            if z and z.continent == continent.id then
                local twin = marked[chunk.area] and chunk.area or nil
                for i, cell in ipairs(chunk.cells) do
                    local cy, cx = floor((i - 1) / 4), (i - 1) % 4
                    local index = (ty * 64 + chunk.iy * 4 + cy) * SIDE + tx * 64 + chunk.ix * 4 + cx
                    cells.zone[index] = z.id
                    cells.height[index] = cell[1]
                    cells.east[index], cells.south[index] = cell[2], cell[3]
                    cells.hole[index] = cell[4] == 1 or nil
                    cells.wet[index] = cell[5] > wade or nil
                    cells.water[index] = cell[5] > 0 or nil
                    cells.twin[index] = twin
                    cells.count = cells.count + 1
                end
            end
        end
    end
    return cells
end

-- Which ground textures are road, from their file names: each zone's road, cobblestone,
-- brick, and path textures are named so (durotarroad, elwynncobblestonebase,
-- lochmodanbrickroadbase, dreamforestpath).
local ROAD_WORDS = { "road", "cobble", "brick", "street", "paved", "path" }

local function roadTextures(text)
    local road = {}
    for id, name in text:gmatch("(%d+);([^\n]*)") do
        local base = name:lower():match("([^/]+)$") or ""
        for _, word in ipairs(ROAD_WORDS) do
            if base:find(word, 1, true) then
                road[tonumber(id)] = true
                break
            end
        end
    end
    return road
end
M.roadTextures = roadTextures

-- The tiles a border runs through and those around them, as a set of row * 64 + column: the
-- only ones whose roads and buildings are read (each is a file more to fetch).
local function borderTiles(cells)
    local zone = cells.zone
    local near = {}
    for index, z in pairs(zone) do
        for _, d in ipairs({ EAST, SOUTH }) do
            local other = zone[index + d]
            if other and other ~= z then
                local ty, tx = floor(index / SIDE / 64), floor(index % SIDE / 64)
                for dy = -1, 1 do
                    for dx = -1, 1 do
                        near[(ty + dy) * 64 + tx + dx] = true
                    end
                end
            end
        end
    end
    return near
end

-- The road cells near the borders: cells.road[index] is true where the cell is painted as
-- road. Two things say so:
-- * The texture's name (`isRoad`, roadTextures): a cell with `road` or more of such a texture.
-- * The texture's shape: about one zone in four paints its roads with a texture named for
--   something else (Dun Morogh's is "ironforgerock09browncracks", Winterspring's
--   "winterspringdirt"). A texture that's laid down mostly as ribbons (`ribbon` or more of the
--   cells it covers lie in one, of `ribbonCells` cells or more; Terrain.Ribbons) is a road
--   texture too, but only where it is a ribbon: the same texture also fills a yard or a camp.
-- A road's paint thins along stretches of it, to a tenth of a cell and less. So a cell with
-- only `faint` of a texture that's road by its name is road too if a road cell is joined to it
-- through such cells: the thin stretches of a road, but not a stray fleck. (Not of one that's
-- road by its shape: its thin cells are as likely the edge of a riverbed.) Without
-- files.Ground, none.
local function readRoads(cells, continent, files, isRoad, near)
    cells.road = {}
    if not files.Ground then
        return
    end
    isRoad = isRoad or {}
    local limits = M.LIMITS
    local tiles, wanted = Terrain.Tiles(files.Get(continent.wdt)), {}
    for _, tile in ipairs(tiles) do
        if near[tile[1] * 64 + tile[2]] and tile[4] ~= 0 then
            wanted[#wanted + 1] = tile
        end
    end
    -- The textures that are road by their shape, and their ribbons' cells.
    local total, inRibbon, ribbons = {}, {}, {}
    for _, tile in ipairs(wanted) do
        local ty, tx = tile[1], tile[2]
        for _, entry in ipairs(Terrain.ReadRibbons(files.Ribbons(continent.id, ty, tx, tile[4], tiles.big))) do
            local file = entry.file
            total[file] = (total[file] or 0) + entry.cells
            inRibbon[file] = (inRibbon[file] or 0) + #entry.ribbon
            if not isRoad[file] and #entry.ribbon > 0 then
                ribbons[file] = ribbons[file] or {}
                for _, cell in ipairs(entry.ribbon) do
                    table.insert(ribbons[file], (ty * 64 + floor(cell / 64)) * SIDE + tx * 64 + cell % 64)
                end
            end
        end
    end
    local byShape = {}
    for file, n in pairs(inRibbon) do
        if not isRoad[file] and n >= limits.ribbonCells and n >= limits.ribbon * total[file] then
            byShape[file] = true
        end
    end
    cells.roadTextures = byShape
    -- Of such a texture's ribbons, the long ones: a road runs on for hundreds of yards, where a
    -- strip of brush or a crack in the rock is a few dozen. A ribbon is its cells that touch
    -- (or nearly: a cell's gap is stepped over), and it's long when it spans `ribbonLong` cells
    -- north to south or east to west. Never within two cells of water: a riverbed is a ribbon
    -- too, and so is the edging of a bank or a shore, as long as any road. Those keep to the
    -- water; a road only meets it at a ford or a bridge, which `bridges` joins up again.
    local strong, weak = {}, {}
    local files_ = {}
    for file in pairs(byShape) do
        files_[#files_ + 1] = file
    end
    table.sort(files_)
    for _, file in ipairs(files_) do
        local set = {}
        for _, index in ipairs(ribbons[file]) do
            local wet = false
            for dr = -2, 2 do
                for dc = -2, 2 do
                    wet = wet or cells.water[index + dr * SIDE + dc] or false
                end
            end
            if not wet then
                set[index] = true
            end
        end
        table.sort(ribbons[file])
        for _, index in ipairs(ribbons[file]) do
            if set[index] then
                local members, head = { index }, 1
                set[index] = nil
                local r0, r1, c0, c1 = math.huge, -math.huge, math.huge, -math.huge
                while head <= #members do
                    local at = members[head]
                    head = head + 1
                    local row, col = floor(at / SIDE), at % SIDE
                    r0, r1, c0, c1 = min(r0, row), max(r1, row), min(c0, col), max(c1, col)
                    for dr = -2, 2 do
                        for dc = -2, 2 do
                            local to = at + dr * SIDE + dc
                            if set[to] then
                                set[to] = nil
                                members[#members + 1] = to
                            end
                        end
                    end
                end
                if max(r1 - r0, c1 - c0) >= limits.ribbonLong then
                    for _, member in ipairs(members) do
                        strong[#strong + 1] = member
                    end
                end
            end
        end
    end
    local limit, faint = limits.road, limits.faint
    for _, tile in ipairs(wanted) do
        local ty, tx = tile[1], tile[2]
        local text = files.Ground(continent.id, ty, tx, tile[4], tiles.big)
        -- A cell's road share is the sum of its road textures'.
        local share = {}
        for _, entry in ipairs(Terrain.ReadTextures(text, function(file)
            return isRoad[file]
        end)) do
            local iy, ix = floor(entry.chunk / 16), entry.chunk % 16
            for i, s in ipairs(entry.shares) do
                if s > 0 then
                    local cy, cx = floor((i - 1) / 4), (i - 1) % 4
                    local index = (ty * 64 + iy * 4 + cy) * SIDE + tx * 64 + ix * 4 + cx
                    share[index] = (share[index] or 0) + s
                end
            end
        end
        for index, s in pairs(share) do
            if s >= limit then
                strong[#strong + 1] = index
            elseif s >= faint then
                weak[index] = true
            end
        end
    end
    table.sort(strong)
    local road = cells.road
    for _, index in ipairs(strong) do
        road[index] = true
    end
    local head = 1
    while head <= #strong do
        local at = strong[head]
        head = head + 1
        for dr = -1, 1 do
            for dc = -1, 1 do
                local to = at + dr * SIDE + dc
                if weak[to] and not road[to] then
                    road[to] = true
                    strong[#strong + 1] = to
                end
            end
        end
    end
end

-- The tunnels: a building (the tiles' obj0 files list each with the box it fills) is a tunnel
-- between two zones when the ground under it is cut away in both. A hole is cut where a
-- building's floor goes below the ground: a tunnel's mouth, a cave's, a cellar's. A cave or a
-- mine under a border has its one mouth in one zone; a tunnel through the mountain between two
-- has one in each (Dun Algaz, the Talondeep Path, Timbermaw Hold with three). A mouth is a
-- patch of holes that touch, in the zone most of it lies in, under the smallest building whose
-- box holds it, and the two must be `mouths` cells apart, as one mouth on the border itself is
-- no tunnel. { a, b, at, to } each: the
-- zones (a the lower map ID) and the cell of each one's mouth nearest its middle. Only the
-- tiles near a border are read. Without files.Objects, none.
local function tunnelsOf(cells, continent, files, near)
    local found = {}
    if not files.Objects then
        return found
    end
    local hole, zone = cells.hole, cells.zone
    local seen, buildings = {}, {}
    for _, tile in ipairs(Terrain.Tiles(files.Get(continent.wdt))) do
        local ty, tx = tile[1], tile[2]
        if near[ty * 64 + tx] and tile[5] ~= 0 then
            for _, object in ipairs(Terrain.ReadObjects(files.Objects(continent.id, ty, tx, tile[5]))) do
                if not seen[object.id] then
                    seen[object.id] = true
                    buildings[#buildings + 1] = object
                end
            end
        end
    end
    -- Smallest box first: a hole under two buildings' boxes (a den inside the box of the big
    -- cave beside it) is the smaller one's.
    local function area(o)
        return (o.row1 - o.row0) * (o.col1 - o.col0)
    end
    table.sort(buildings, function(x, y)
        local ax, ay = area(x), area(y)
        return ax < ay or (ax == ay and x.id < y.id)
    end)
    local apart = M.LIMITS.mouths
    local patchOf = {}
    for _, building in ipairs(buildings) do
        -- The patches of holes under it, each with the zone most of its cells are in.
        local patches = {}
        for row = floor(building.row0), floor(building.row1) do
            for col = floor(building.col0), floor(building.col1) do
                local index = row * SIDE + col
                if hole[index] and zone[index] and not patchOf[index] then
                    local members, head, count = { index }, 1, {}
                    patchOf[index] = true
                    while head <= #members do
                        local at = members[head]
                        head = head + 1
                        count[zone[at]] = (count[zone[at]] or 0) + 1
                        for dr = -1, 1 do
                            for dc = -1, 1 do
                                local to = at + dr * SIDE + dc
                                if hole[to] and zone[to] and not patchOf[to] then
                                    patchOf[to] = true
                                    members[#members + 1] = to
                                end
                            end
                        end
                    end
                    local own, most = nil, 0
                    for z, n in pairs(count) do
                        if n > most or (n == most and z < own) then
                            own, most = z, n
                        end
                    end
                    patches[#patches + 1] = { zone = own, at = nearestTo(members, middleOf(members)) }
                end
            end
        end
        -- For each two zones, their two nearest mouths.
        local best = {}
        for i = 1, #patches do
            for j = i + 1, #patches do
                local p, q = patches[i], patches[j]
                if p.zone ~= q.zone then
                    if p.zone > q.zone then
                        p, q = q, p
                    end
                    local dr = floor(p.at / SIDE) - floor(q.at / SIDE)
                    local dc = p.at % SIDE - q.at % SIDE
                    local d = dr * dr + dc * dc
                    local key = p.zone .. ">" .. q.zone
                    if d >= apart * apart and (not best[key] or d < best[key].d) then
                        best[key] = { a = p.zone, b = q.zone, at = p.at, to = q.at, d = d }
                    end
                end
            end
        end
        local keys = {}
        for key in pairs(best) do
            keys[#keys + 1] = key
        end
        table.sort(keys)
        for _, key in ipairs(keys) do
            found[#found + 1] = best[key]
        end
    end
    return found
end

-- Bridges and gates the road texture doesn't reach. The paint stops at a riverbank or a gate
-- (often a few yards short of it) and starts again beyond, and at a border where one zone's
-- road texture gives way to the next's. Where a road cell by water, a hole in the ground (a
-- building stands there), or a border has another within `bridge` cells, straight on with no
-- road between, over water or holes or from one zone into another, and each road runs on
-- behind its end along the same line (so a road along one bank isn't joined to one along the
-- other), the road crosses there. The cells between are made a flat dry road, so a way takes
-- the bridge, not a ford beside it. Each end joins the nearest such end only.
local function bridges(cells)
    local road, wet, hole, zone = cells.road, cells.wet, cells.hole, cells.zone
    local span = M.LIMITS.bridge
    local list = {}
    for index in pairs(road) do
        list[#list + 1] = index
    end
    table.sort(list)
    -- The road cells with water, a hole, or another zone within `bank` cells: where a bridge
    -- or a gate can start (the paint often stops some yards short of the bank).
    local ends, isEnd = {}, {}
    local bank = M.LIMITS.bank
    for _, index in ipairs(list) do
        local by, own = false, zone[index]
        for dr = -bank, bank do
            for dc = -bank, bank do
                local to = index + dr * SIDE + dc
                by = by or wet[to] or hole[to] or (zone[to] and zone[to] ~= own) or false
            end
        end
        if by then
            ends[#ends + 1] = index
            isEnd[index] = true
        end
    end
    local function roadNear(row, col)
        row, col = floor(row + 0.5), floor(col + 0.5)
        for dr = -2, 2 do
            for dc = -2, 2 do
                if road[(row + dr) * SIDE + col + dc] then
                    return true
                end
            end
        end
        return false
    end
    -- The cells straight from one cell to another, not counting the two, or nil if one of them
    -- is road or off the continent, or none is water or a hole.
    local function straight(from, to)
        local r0, c0 = floor(from / SIDE), from % SIDE
        local dr, dc = floor(to / SIDE) - r0, to % SIDE - c0
        local steps = max(math.abs(dr), math.abs(dc))
        -- Between two zones the paint needs no water to stop for: one zone's road texture
        -- ends at the border and the next zone's starts some yards on.
        local line, crosses, last = {}, zone[from] ~= zone[to], from
        for k = 1, steps - 1 do
            local row, col = floor(r0 + dr * k / steps + 0.5), floor(c0 + dc * k / steps + 0.5)
            local index = row * SIDE + col
            if road[index] or not zone[index] then
                return nil
            end
            crosses = crosses or wet[index] or hole[index] or false
            -- A step that changes row and column takes the corner cell too, as a way walks
            -- only north, south, east, and west.
            if floor(last / SIDE) ~= row and last % SIDE ~= col then
                line[#line + 1] = floor(last / SIDE) * SIDE + col
            end
            line[#line + 1] = index
            last = index
        end
        if floor(last / SIDE) ~= floor(to / SIDE) and last % SIDE ~= to % SIDE then
            line[#line + 1] = floor(last / SIDE) * SIDE + to % SIDE
        end
        return crosses and line or nil
    end
    local decks = {}
    for _, from in ipairs(ends) do
        local r0, c0 = floor(from / SIDE), from % SIDE
        local best, found = math.huge, nil
        for dr = -span, span do
            for dc = -span, span do
                local to = from + dr * SIDE + dc
                local d = dr * dr + dc * dc
                if isEnd[to] and d >= 9 and d <= span * span and (d < best or (d == best and to < found)) then
                    -- Each road must run on behind its end: road four cells further back
                    -- along the line.
                    local length = math.sqrt(d)
                    local ur, uc = dr / length, dc / length
                    if roadNear(r0 - 4 * ur, c0 - 4 * uc)
                        and roadNear(r0 + dr + 4 * ur, c0 + dc + 4 * uc) then
                        local line = straight(from, to)
                        if line then
                            best, found = d, to
                            decks[from] = line
                        end
                    end
                end
            end
        end
    end
    for _, from in ipairs(ends) do
        for _, index in ipairs(decks[from] or {}) do
            if zone[index] and not road[index] then
                road[index], wet[index], hole[index] = true, nil, nil
                cells.east[index], cells.south[index] = 0, 0
            end
        end
    end
end

-- The water that can be swum: within `shore` cells of gentle dry ground.
local function swimmable(cells)
    local limits = M.LIMITS
    local near, frontier = {}, {}
    for index in pairs(cells.zone) do
        if not cells.wet[index] and not cells.hole[index]
            and min(cells.east[index], cells.south[index]) <= limits.core then
            for _, d in ipairs(NEIGHBOURS) do
                local to = index + d
                if cells.wet[to] and not near[to] then
                    near[to] = true
                    frontier[#frontier + 1] = to
                end
            end
        end
    end
    for _ = 2, limits.shore do
        local nextFrontier = {}
        for _, at in ipairs(frontier) do
            for _, d in ipairs(NEIGHBOURS) do
                local to = at + d
                if cells.wet[to] and not near[to] then
                    near[to] = true
                    nextFrontier[#nextFrontier + 1] = to
                end
            end
        end
        frontier = nextFrontier
    end
    cells.swim = near
end

-- What a step from cell a to its neighbour b costs, or nil when it can't be taken.
local function cost(cells, a, b)
    if not cells.zone[b] then
        return nil
    end
    if cells.road[a] and cells.road[b] then
        -- A painted road is walked, whatever the ground under it measures at this scale (a
        -- switchback up a cliff, a ramp cut into a canyon's wall).
        return 0
    end
    if cells.hole[a] or cells.hole[b] then
        -- Cut away for a building that stands there, whose floor is walked instead: a gate, a
        -- bridge's end, a cave's mouth. Its ground says nothing, so it costs a set amount.
        return M.LIMITS.hole
    end
    local wetA, wetB = cells.wet[a], cells.wet[b]
    local slope = (b - a == EAST or a - b == EAST) and cells.east or cells.south
    if wetA or wetB then
        -- Into, through, or out of water: a swim, and climbing out of it as steep as the bank.
        if (wetA and not cells.swim[a]) or (wetB and not cells.swim[b]) then
            return nil
        end
        local c = M.LIMITS.swim
        if not wetA then
            c = max(c, slope[a])
        end
        if not wetB then
            c = max(c, slope[b])
        end
        return c
    end
    -- The two cells' lines meet at their shared edge, so their slopes cover the step between
    -- them; their middle heights would count a canyon's walls.
    return max(slope[a], slope[b])
end

-- Each zone's core: its biggest stretch of cells joined by gentle steps. By zone map ID, a set
-- of cell indexes.
local function coresOf(cells)
    local gentle = M.LIMITS.core
    local zone = cells.zone
    local seen, best = {}, {}
    for index, z in pairs(zone) do
        if not seen[index] and not cells.hole[index] and not cells.wet[index] then
            local queue, head = { index }, 1
            seen[index] = true
            while head <= #queue do
                local at = queue[head]
                head = head + 1
                for _, d in ipairs(NEIGHBOURS) do
                    local to = at + d
                    if not seen[to] and zone[to] == z then
                        local c = cost(cells, at, to)
                        if c and c <= gentle and not cells.wet[to] then
                            seen[to] = true
                            queue[#queue + 1] = to
                        end
                    end
                end
            end
            if not best[z] or #queue > #best[z] then
                best[z] = queue
            end
        end
    end
    local cores = {}
    for z, list in pairs(best) do
        local set = {}
        for _, index in ipairs(list) do
            set[index] = true
        end
        cores[z] = { set = set, list = list }
    end
    return cores
end

-- The zones that share a border, as "a>b" (a the lower map ID) with their cells.
local function bordersOf(cells)
    local zone = cells.zone
    local pairsFound = {}
    for index, z in pairs(zone) do
        for _, d in ipairs({ EAST, SOUTH }) do
            local other = zone[index + d]
            if other and other ~= z then
                local a, b = min(z, other), max(z, other)
                pairsFound[a .. ">" .. b] = { a, b }
            end
        end
    end
    local list = {}
    for _, pair in pairs(pairsFound) do
        list[#list + 1] = pair
    end
    table.sort(list, function(x, y) return x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]) end)
    return list
end

-- Whether a cell is within `apart` cells, row and column, of any of the cells in `centres`.
local function nearAny(index, centres)
    local apart = M.LIMITS.apart
    local row, col = floor(index / SIDE), index % SIDE
    for _, centre in ipairs(centres) do
        if math.abs(floor(centre / SIDE) - row) <= apart and math.abs(centre % SIDE - col) <= apart then
            return true
        end
    end
    return false
end

-- The way a road would take between zone a's core and zone b's, over their cells only and not
-- within `apart` of the `closed` cells: the path (cell indexes from a's core to b's) with the
-- fewest steps steeper than gentle, and of those the shortest. No step may be steeper than
-- `walk`. Nil when there's no way at all.
local function wayBetween(cells, cores, a, b, closed)
    local limits = M.LIMITS
    local zone = cells.zone
    local coreA, coreB = cores[a], cores[b]
    if not (coreA and coreB) then
        return nil
    end
    -- Dijkstra with whole-number costs, so a list of cells for each distance does for a queue:
    -- a gentle step along a road costs 1 and off it `offroad`, and a steep one 1 + `climb`
    -- times that. So a way takes the road where one crosses the border, and the arrow sits on it.
    local penalty = 1 + limits.climb
    local road, offroad = cells.road or {}, limits.offroad
    local dist, from, queues = {}, {}, { [0] = {} }
    -- Whether a cell is closed, worked out once for each cell it's asked of.
    local shut = {}
    local function isClosed(index)
        local known = shut[index]
        if known == nil then
            known = nearAny(index, closed)
            shut[index] = known
        end
        return known
    end
    if #closed == 0 then
        isClosed = function()
            return false
        end
    end
    -- Two cores often touch all along an open border, and then any step over it is as good as
    -- another. So a way that starts off a road, or ends off one, costs `stray` more: where a
    -- road comes within reach of the border on either side, the way runs from it or to it, and
    -- the arrow can sit on it.
    local stray = offroad * limits.reach
    queues[stray] = {}
    for _, index in ipairs(coreA.list) do
        if not isClosed(index) then
            local start = road[index] and 0 or stray
            dist[index], from[index] = start, false
            table.insert(queues[start], index)
        end
    end
    local d, reached, best = 0, nil, math.huge
    local last = stray
    while d <= last and d < best do
        local queue = queues[d]
        if queue then
            local i = 1
            while i <= #queue do
                local at = queue[i]
                i = i + 1
                if dist[at] == d then
                    if coreB.set[at] and from[at] ~= false then
                        local whole = d + (road[at] and 0 or stray)
                        if whole < best then
                            best, reached = whole, at
                        end
                    end
                    for _, step in ipairs(NEIGHBOURS) do
                        local to = at + step
                        local zt = zone[to]
                        if (zt == a or zt == b) and not isClosed(to) then
                            local c = cost(cells, at, to)
                            if c and c <= limits.walk then
                                local base = (road[at] and road[to]) and 1 or offroad
                                local nd = d + base * (c > limits.core and penalty or 1)
                                if not dist[to] or nd < dist[to] then
                                    dist[to], from[to] = nd, at
                                    local q = queues[nd]
                                    if not q then
                                        q = {}
                                        queues[nd] = q
                                    end
                                    q[#q + 1] = to
                                    last = max(last, nd)
                                end
                            end
                        end
                    end
                end
            end
            queues[d] = nil
        end
        d = d + 1
    end
    if not reached then
        return nil
    end
    local path = {}
    local at = reached
    while at do
        table.insert(path, 1, at)
        at = from[at] or nil
    end
    return path
end

-- A walk along the road from a road cell: every road cell `allow(zone)` lets it onto, out to
-- `limit` cells along the road, with how far along each is (`depth`) and the cell it was reached
-- from (`parent`). The paint has gaps a cell or two wide (a gate's threshold, a worn stretch),
-- so a step may skip up to two cells, and counts as many cells as it covers.
local RING = {}
for dr = -3, 3 do
    for dc = -3, 3 do
        if dr ~= 0 or dc ~= 0 then
            RING[#RING + 1] = { dr * SIDE + dc, max(math.abs(dr), math.abs(dc)) }
        end
    end
end

local function roadWalk(cells, start, allow, limit)
    local road, zone = cells.road, cells.zone
    local depth, parent, layers = { [start] = 0 }, {}, { [0] = { start } }
    local deepest = 0
    for d = 0, limit do
        local layer = layers[d]
        if layer then
            table.sort(layer)
            for _, at in ipairs(layer) do
                if depth[at] == d then
                    deepest = d
                    for _, offset in ipairs(RING) do
                        local to, nd = at + offset[1], d + offset[2]
                        if nd <= limit and road[to] and allow(zone[to])
                            and (depth[to] == nil or nd < depth[to]) then
                            depth[to], parent[to] = nd, at
                            layers[nd] = layers[nd] or {}
                            table.insert(layers[nd], to)
                        end
                    end
                end
            end
        end
    end
    return depth, parent, deepest
end

-- The cell of a road walk that's `far` along the road (or as far as it goes), and of several
-- that are (a fork, a wide road) the one furthest from the start as the crow flies: the road
-- that runs straightest. Ties go to the lowest index, so the answer never changes.
local function alongRoad(depth, start, far, deepest)
    far = min(far, deepest)
    local sx, sy = worldOf(start)
    local best, found = -1, start
    for index, d in pairs(depth) do
        if d == far then
            local x, y = worldOf(index)
            local away = (x - sx) ^ 2 + (y - sy) ^ 2
            if away > best or (away == best and index < found) then
                best, found = away, index
            end
        end
    end
    return found
end

-- An arrow at cell `from` pointing to cell `to`: { x, y, angle }, world yards, and degrees
-- counterclockwise from north.
local function arrowAt(from, to)
    local x, y = worldOf(from)
    local tx, ty = worldOf(to)
    return { x = x, y = y, angle = math.deg(atan2(ty - y, tx - x)) % 360 }
end

-- The arrow for a way that leaves its zone along a road at road cell `exit`, `gone` cells of
-- the way already behind the border (0 at the border itself) and `beyond` the next cell on.
-- It sits `back` cells inside the zone, back along the road, and points along the road toward
-- the exit: at the cell `aim` steps nearer the border than it stands.
local function roadArrow(cells, exit, beyond, back, gone)
    local own = cells.zone[exit]
    local far = max(0, back - gone)
    local depth, parent, deepest = roadWalk(cells, exit, function(z) return z == own end, far)
    local here = alongRoad(depth, exit, far, deepest)
    local toward = here
    for _ = 1, M.LIMITS.aim do
        toward = parent[toward] or toward
    end
    if toward == here then
        toward = beyond
    end
    return arrowAt(here, toward)
end

-- The arrow for a way over open ground: `path` runs from this zone's side through the border at
-- step `at` (the first cell over it). If the way came along a road that stops short of the
-- border (a gate or a bridge's end the paint doesn't reach), it sits on the road, as roadArrow
-- puts it. Else it points the way the path runs over the border (from `aim` steps before it to
-- `aim` after, which evens out a path's stair steps), and sits `back` cells straight behind
-- the border on that line, or as far back as the zone's own walkable ground goes.
local function groundArrow(cells, path, at, steep, back)
    local limits = M.LIMITS
    local border = path[at - 1]
    for gone = 0, min(limits.reach, at - 2) do
        local index = path[at - 1 - gone]
        if cells.road[index] then
            return roadArrow(cells, index, path[at - gone], back, gone)
        end
    end
    local from, to = path[max(1, at - 1 - limits.aim)], path[min(#path, at + limits.aim)]
    local dr, dc = floor(to / SIDE) - floor(from / SIDE), to % SIDE - from % SIDE
    local length = math.sqrt(dr * dr + dc * dc)
    dr, dc = dr / length, dc / length
    local own = cells.zone[border]
    local row, col = floor(border / SIDE), border % SIDE
    local here = border
    steep = max(steep, limits.core)
    for k = back, 1, -1 do
        local index = floor(row - k * dr + 0.5) * SIDE + floor(col - k * dc + 0.5)
        if cells.zone[index] == own and not cells.wet[index] and not cells.hole[index]
            and min(cells.east[index], cells.south[index]) <= steep then
            here = index
            break
        end
    end
    local x, y = worldOf(here)
    -- A row further on is a cell south and a column a cell east: north and west are negative.
    return { x = x, y = y, angle = math.deg(atan2(-dc, -dr)) % 360 }
end

-- A world position on a zone's map, in percent, or nil when it's off the map.
local function onMap(zone, x, y)
    local mx = (zone.maxY - y) / (zone.maxY - zone.minY) * 100
    local my = (zone.maxX - x) / (zone.maxX - zone.minX) * 100
    if mx < 0 or mx > 100 or my < 0 or my > 100 then
        return nil
    end
    return floor(mx * 10 + 0.5) / 10, floor(my * 10 + 0.5) / 10
end

-- The ways between two zones that share a border: { steep, climb, ford, path, cross } each:
-- the steepest step, how many steps are steeper than gentle, whether it goes through water, and
-- `cross` the step of the path where it first goes from a's cells to b's. A way that climbs more
-- than `climbs` steps is a climb over the mountains, not a road, and the border is closed there.
-- `roads` are the cells where roads cross this border: the border is closed around each, as
-- open ground beside a road isn't a way of its own. With a road between the two zones, or
-- after the first way found, another way must be as open as the cores themselves: no steep
-- step and no swim. So must one near where a road crosses into a third zone (`others`): at a
-- corner where three zones meet, a climb or a ford beside the road is the road's own bank, but
-- level ground that leads on into the other zone is a way (a road whose paint has worn away).
local function waysOf(cells, cores, a, b, roads, others)
    local limits = M.LIMITS
    local ways, closed = {}, {}
    for i, index in ipairs(roads) do
        closed[i] = index
    end
    local hasRoad = #roads > 0
    for _ = 1, limits.ways * 2 do
        if #ways >= limits.ways then
            break
        end
        local path = wayBetween(cells, cores, a, b, closed)
        if not path then
            break
        end
        local steep, climb, ford, top = 0, 0, false, -math.huge
        for i, index in ipairs(path) do
            ford = ford or cells.wet[index] == true
            top = max(top, cells.height[index])
            if i > 1 then
                local c = cost(cells, path[i - 1], index)
                steep = max(steep, c)
                if c > limits.core then
                    climb = climb + 1
                end
            end
        end
        -- How far (yards) the way rises above the higher of its two ends: nothing for a ramp
        -- down into a crater or a pass that only climbs, a ridge's height for a way over one.
        local hump = top - max(cells.height[path[1]], cells.height[path[#path]])
        if climb > ((hasRoad or #ways > 0) and limits.again or limits.climbs) then
            break
        end
        local cross
        for i = 2, #path do
            if cells.zone[path[i - 1]] == a and cells.zone[path[i]] == b then
                cross = i
                break
            end
        end
        if not cross then
            break
        end
        -- A way that steps over the border along a road goes where the road goes. If that
        -- road only clips this zone's corner on its way into a third (it's out of the zone
        -- again within `follow` cells), it isn't a way into this one; roadCrossings has marked
        -- where it does lead. A road that just stops inside the zone (its paint worn away)
        -- is a way like any other.
        local clips = false
        if cells.road[path[cross - 1]] and cells.road[path[cross]] then
            local depth = roadWalk(cells, path[cross], function(z)
                return z and z ~= a
            end, limits.follow)
            for index in pairs(depth) do
                clips = clips or cells.zone[index] ~= b
            end
        end
        if not clips and (climb <= limits.again or not nearAny(path[cross], others)) then
            ways[#ways + 1] = { steep = steep, path = path, cross = cross, ford = ford,
                climb = climb, hump = hump }
        end
        -- Close the border around it, on both sides, and look again.
        closed[#closed + 1] = path[cross]
    end
    return ways
end

-- The crossings of the road that leaves zone `edge.from` at its road cell `exit` for zone
-- `edge.over`: one for each zone the road runs on into, { from, to, exit, beyond, nth } (`nth`
-- counts them from 0, nearest first). None if it isn't a road that crosses there.
local function crossingsAt(cells, edge, exit)
    local limits = M.LIMITS
    local road, zone = cells.road, cells.zone
    local found = {}
    local ex, ey = worldOf(exit)
    local beyond, nearest = nil, math.huge
    for _, offset in ipairs(RING) do
        local to = exit + offset[1]
        if road[to] and zone[to] == edge.over then
            local x, y = worldOf(to)
            local d = (x - ex) ^ 2 + (y - ey) ^ 2
            if d < nearest then
                beyond, nearest = to, d
            end
        end
    end
    -- A step that skips cells counts them, so a walk can stop two short of `follow`.
    local far = limits.follow - 2
    local _, _, back = roadWalk(cells, exit, function(z) return z == edge.from end, limits.follow)
    -- The road must run on `follow` cells on one side of the border and at least `stub` on the
    -- other: its paint often gives out some way into a zone that paints its roads differently,
    -- but a road that only clips a zone's corner has a cell or two in it.
    if not beyond or back < limits.stub then
        return found
    end
    -- Every zone the road reaches within `follow` cells of the border, and where it enters
    -- each: the zone over the border, and any it forks or runs on into.
    local depth = roadWalk(cells, beyond, function(z) return z and z ~= edge.from end, limits.follow)
    local entered, order = {}, {}
    for at, d in pairs(depth) do
        local z = zone[at]
        local known = entered[z]
        if not known then
            entered[z] = { zone = z, at = at, depth = d }
            order[#order + 1] = entered[z]
        elseif d < known.depth or (d == known.depth and at < known.at) then
            known.at, known.depth = at, d
        end
    end
    table.sort(order, function(x, y)
        return x.depth < y.depth or (x.depth == y.depth and x.zone < y.zone)
    end)
    for _, entry in ipairs(order) do
        local _, _, on = roadWalk(cells, entry.at, function(z) return z == entry.zone end,
            limits.follow)
        if on >= limits.stub and (on >= far or back >= far) then
            found[#found + 1] = { from = edge.from, to = entry.zone, exit = exit, beyond = beyond,
                nth = #found }
        end
    end
    return found
end

-- Where the roads cross the borders: { from, to, exit, beyond, nth } each, a road that leaves
-- zone `from` at its road cell `exit` for `beyond`, and goes on into zone `to`. A road crosses
-- where a road cell of one zone has a road cell of another within a step of a walk along it
-- (roadWalk). It's a crossing if the road runs on both ways: back into its own zone, and on
-- beyond the border without coming back. `to` is each zone it's in within `follow` cells: the
-- zone beyond the border, and one it forks into just past it; or, when the road only clips
-- the next zone's corner on its way into a third, the third alone. So at a corner where three
-- zones meet, each road gets its own arrow to its own zone, and a road that dips over a border
-- and back gets none.
local function roadCrossings(cells)
    local limits = M.LIMITS
    local road, zone = cells.road, cells.zone
    local list = {}
    for index in pairs(road) do
        if zone[index] then
            list[#list + 1] = index
        end
    end
    table.sort(list)
    -- The road cells at a border, by "from>beyond zone".
    local edges, keys = {}, {}
    for _, index in ipairs(list) do
        local own, seen = zone[index], nil
        for _, offset in ipairs(RING) do
            local other = zone[index + offset[1]]
            if other and other ~= own and road[index + offset[1]] and not (seen and seen[other]) then
                seen = seen or {}
                seen[other] = true
                local key = own .. ">" .. other
                if not edges[key] then
                    edges[key] = { from = own, over = other }
                    keys[#keys + 1] = key
                end
                table.insert(edges[key], index)
            end
        end
    end
    table.sort(keys)
    local crossings = {}
    for _, key in ipairs(keys) do
        local edge = edges[key]
        -- Border cells that touch are one crossing: the cell nearest their middle stands for it.
        local group, groups = {}, 0
        for _, index in ipairs(edge) do
            group[index] = false
        end
        for _, index in ipairs(edge) do
            if group[index] == false then
                groups = groups + 1
                local members, head = { index }, 1
                group[index] = groups
                while head <= #members do
                    local at = members[head]
                    head = head + 1
                    for dr = -limits.join, limits.join do
                        for dc = -limits.join, limits.join do
                            local to = at + dr * SIDE + dc
                            if group[to] == false then
                                group[to] = groups
                                members[#members + 1] = to
                            end
                        end
                    end
                end
                -- The cell nearest their middle stands for them, or the next nearest that the
                -- road really crosses at: a patch of paint beside a gate can share its border
                -- cells without being the road.
                local mx, my = middleOf(members)
                local function off(index)
                    local x, y = worldOf(index)
                    return (x - mx) ^ 2 + (y - my) ^ 2
                end
                table.sort(members, function(p, q)
                    local dp, dq = off(p), off(q)
                    return dp < dq or (dp == dq and p < q)
                end)
                for _, exit in ipairs(members) do
                    local found = crossingsAt(cells, edge, exit)
                    if #found > 0 then
                        for _, crossing in ipairs(found) do
                            crossings[#crossings + 1] = crossing
                        end
                        break
                    end
                end
            end
        end
    end
    return crossings
end

-- Where a road runs up to a border and stops: { from, over, exit, beyond } each, the road's
-- last cell in zone `from` and the nearest cell of zone `over`. The next zone may paint no
-- roads (a city whose streets are a building's floor, a pass through bare rock), and then the
-- road's end is all there is to say a way goes on. Find takes these only for two zones it
-- found no other way between. The road must run `follow` cells back from its end, and its
-- end must point at the border: straight on the way its last cells run, the next zone begins
-- within `short` cells with no more road before it. So a road that runs along a border, by a
-- river's bank, isn't one, nor is a road that bends away before it.
local function roadEnds(cells)
    local limits = M.LIMITS
    local road, zone = cells.road, cells.zone
    local short = limits.short
    local list = {}
    for index in pairs(road) do
        if zone[index] then
            list[#list + 1] = index
        end
    end
    table.sort(list)
    local found = {}
    for _, index in ipairs(list) do
        -- Zones are laid out in chunks four cells across, so every fourth cell is enough to
        -- tell whether another zone is near.
        local own, near = zone[index], false
        for dr = -short, short, 4 do
            for dc = -short, short, 4 do
                local other = zone[index + dr * SIDE + dc]
                near = near or (other and other ~= own) or false
            end
        end
        if near then
            -- The way the road runs here: from the cell six back along it to this one.
            local depth, _, deepest = roadWalk(cells, index, function(z) return z == own end, 6)
            local behind = alongRoad(depth, index, 6, deepest)
            local dr = floor(index / SIDE) - floor(behind / SIDE)
            local dc = index % SIDE - behind % SIDE
            local length = math.sqrt(dr * dr + dc * dc)
            if deepest >= 4 and length >= 3 then
                dr, dc = dr / length, dc / length
                local row, col = floor(index / SIDE), index % SIDE
                for k = 1, short do
                    local at = floor(row + k * dr + 0.5) * SIDE + floor(col + k * dc + 0.5)
                    local other = zone[at]
                    if road[at] then
                        break
                    elseif other and other ~= own then
                        found[#found + 1] = { from = own, over = other, exit = index, beyond = at,
                            gap = k }
                        break
                    elseif not other then
                        break
                    end
                end
            end
        end
    end
    -- Of a road's last few cells, the one nearest the border stands for it.
    table.sort(found, function(x, y)
        return x.gap < y.gap or (x.gap == y.gap and x.exit < y.exit)
    end)
    local ends, taken = {}, {}
    for _, stop in ipairs(found) do
        local key = stop.from .. ">" .. stop.over
        taken[key] = taken[key] or {}
        local again = false
        for _, exit in ipairs(taken[key]) do
            again = again or (math.abs(floor(exit / SIDE) - floor(stop.exit / SIDE)) <= limits.merge
                and math.abs(exit % SIDE - stop.exit % SIDE) <= limits.merge)
        end
        if not again then
            local _, _, back = roadWalk(cells, stop.exit, function(z) return z == stop.from end,
                limits.follow)
            if back >= limits.follow - 2 then
                table.insert(taken[key], stop.exit)
                ends[#ends + 1] = stop
            end
        end
    end
    return ends
end

-- Whether a twin runs along the border instead of across it. A river, lake, or wall named on
-- both sides touches its other half all the way along the border; a pass, a bridge, or a lift
-- crosses it, and its halves touch over a short stretch, if at all. Touching cells against the
-- smaller half's breadth (the square root of its cells) tells them apart: 0 to 2.2 for the
-- passes, 4.3 to 7.1 for the rivers and walls (build 71139).
local function runsAlong(cells, twin, byArea)
    local counts, touching = { 0, 0 }, 0
    for side = 1, 2 do
        local zone = twin[side + 2].id
        for _, index in ipairs(byArea[twin[side]] or {}) do
            if cells.zone[index] == zone then
                counts[side] = counts[side] + 1
                if side == 1 then
                    for _, d in ipairs(NEIGHBOURS) do
                        local to = index + d
                        if cells.twin[to] == twin[2] and cells.zone[to] == twin[4].id then
                            touching = touching + 1
                            break
                        end
                    end
                end
            end
        end
    end
    local smaller = min(counts[1], counts[2])
    return smaller > 0 and touching / math.sqrt(smaller) > M.LIMITS.twinAlong
end

-- Where a twin (zonesOf) joins its two zones: the cell of each area nearest the other's, on its
-- zone's core where the area has any (a tunnel's mouth, a bridge's or a lift's end, not the
-- mountain over it). Nil when either is mostly water (a river or a lake named on both sides),
-- or the two are further apart than `twin` cells. { at, to }: a's cell and b's. `byArea` has
-- each twin area's cells.
local function twinCrossing(cells, cores, twin, byArea)
    local limits = M.LIMITS
    local lists = {}
    for side = 1, 2 do
        local area, zone = twin[side], twin[side + 2].id
        local all, core, wet = {}, {}, 0
        local set = cores[zone] and cores[zone].set or {}
        for _, index in ipairs(byArea[area] or {}) do
            if cells.zone[index] == zone then
                all[#all + 1] = index
                if set[index] then
                    core[#core + 1] = index
                end
                if cells.wet[index] then
                    wet = wet + 1
                end
            end
        end
        if #all == 0 or wet > #all * limits.twinWet then
            return nil
        end
        lists[side] = #core > 0 and core or all
    end
    local best, at, to = math.huge, nil, nil
    for _, i in ipairs(lists[1]) do
        local ri, ci = floor(i / SIDE), i % SIDE
        for _, j in ipairs(lists[2]) do
            local dr, dc = floor(j / SIDE) - ri, j % SIDE - ci
            local d = dr * dr + dc * dc
            if d < best then
                best, at, to = d, i, j
            end
        end
    end
    if best > limits.twin * limits.twin then
        return nil
    end
    return { at = at, to = to }
end

-- The arrow for one side of a twin's crossing, from its cell `at` to the other side's `to`: on
-- the road that leads to it, if one comes within `reach` cells, as roadArrow puts it; else at
-- the cell itself, pointing across.
local function twinArrow(cells, at, to, back)
    local reach = M.LIMITS.reach
    local own = cells.zone[at]
    local row, col = floor(at / SIDE), at % SIDE
    local best, found = math.huge, nil
    for r = row - reach, row + reach do
        for c = col - reach, col + reach do
            local index = r * SIDE + c
            if cells.road[index] and cells.zone[index] == own then
                local d = (r - row) ^ 2 + (c - col) ^ 2
                if d < best then
                    best, found = d, index
                end
            end
        end
    end
    if not found then
        return arrowAt(at, to)
    end
    return roadArrow(cells, found, found ~= at and at or to, back, floor(math.sqrt(best) + 0.5))
end

-- Whether two cells are within `apart` of each other (or `within`), row and column.
local function nearCell(i, j, within)
    local apart = within or M.LIMITS.apart
    return math.abs(floor(i / SIDE) - floor(j / SIDE)) <= apart
        and math.abs(i % SIDE - j % SIDE) <= apart
end

-- How sure a crossing is, best first: named for both zones, on a road, gentle all through, then
-- by how many steep steps it climbs.
local function rank(c)
    if c.by or c.tunnel then
        return 0
    elseif c.road then
        return 1
    elseif not c.rough then
        return 2 + c.climb
    end
    return 100 + c.climb
end

-- One zone map's arrows with the repeats taken out, the surer of two kept: a second arrow into
-- the same zone closer than `apart` cells is the same way, and a climb within `merge` cells of a
-- gentle way into another zone is that way's hillside, not a way of its own.
local function withoutRepeats(list)
    local limits = M.LIMITS
    local order = {}
    for i, c in ipairs(list) do
        order[i] = { c = c, i = i, rank = rank(c) }
    end
    table.sort(order, function(x, y) return x.rank < y.rank or (x.rank == y.rank and x.i < y.i) end)
    local kept = {}
    for _, o in ipairs(order) do
        local c, repeat_ = o.c, false
        for _, k in ipairs(kept) do
            local d = math.sqrt((c.wx - k.c.wx) ^ 2 + (c.wy - k.c.wy) ^ 2) / Terrain.CELL
            -- Two roads into one zone are two ways unless they're the same road over again (a
            -- road that crosses a winding border twice).
            local same = (c.road and k.c.road) and limits.merge or limits.apart
            if (k.c[3] == c[3] and d < same)
                or (k.c[3] ~= c[3] and d < limits.merge and c.climb > 0 and k.c.climb == 0) then
                repeat_ = true
                break
            end
        end
        if not repeat_ then
            kept[#kept + 1] = o
        end
    end
    table.sort(kept, function(x, y) return x.i < y.i end)
    local out = {}
    for i, o in ipairs(kept) do
        out[i] = o.c
    end
    return out
end

-- Whether an arrow (world yards) would be drawn over one of a map's other icons: `list` is
-- { x, y, pixels } each, in percent of the map and the icon's size on screen at 100 percent.
-- Icons keep their size whatever the map's, so it's reckoned on the map window at its smaller
-- size, `screen` pixels across and two thirds of that down, where they crowd most.
local function onIcon(zone, arrow, list)
    local limits = M.LIMITS
    local ax = (zone.maxY - arrow.y) / (zone.maxY - zone.minY)
    local ay = (zone.maxX - arrow.x) / (zone.maxX - zone.minX)
    for _, icon in ipairs(list) do
        local dx = (ax - icon[1] / 100) * limits.screen
        local dy = (ay - icon[2] / 100) * limits.screen * 2 / 3
        local clear = (limits.arrow + icon[3]) / 2
        if dx * dx + dy * dy < clear * clear then
            return true
        end
    end
    return false
end

-- How many directions clearSpot tries at each distance, and how far apart (pixels) its rings are.
local SPOT_TURNS, SPOT_RING = 24, 2

-- Where an arrow that would stand on one of `list`'s icons goes instead: the clear spot that
-- moves it least, in pixels on the map window as onIcon reckons them, with each pixel further
-- from `exit` (the world spot where its way crosses the border) counted twice, so a spot beside
-- the icon along the border wins over one deeper in the zone. A spot must be in the arrow's own
-- zone, and no nearer the border than half an arrow (or than it started), so the arrow doesn't
-- stand on the border. Tried: `arrowFor(far)` for each `far` from `back` on (along its road,
-- pointing along it), and rings around it, pointing the same way. Nil when none within `slide`
-- arrows is clear.
local function clearSpot(cells, own, start, back, arrowFor, list, exit)
    local limits = M.LIMITS
    local wide, tall = own.maxY - own.minY, own.maxX - own.minX
    local across, down = limits.screen, limits.screen * 2 / 3
    local function apart(a, b)
        local dx, dy = (a.y - b.y) / wide * across, (a.x - b.x) / tall * down
        return math.sqrt(dx * dx + dy * dy)
    end
    local reach = limits.arrow * limits.slide
    local fromExit = apart(start, exit)
    local nearest = min(limits.arrow / 2, fromExit)
    local best, bestScore
    local function try(spot)
        local moved = apart(spot, start)
        if moved > reach then
            return
        end
        local out = apart(spot, exit)
        if out < nearest - 0.5 then
            return
        end
        local score = moved + max(0, out - fromExit)
        if bestScore and score >= bestScore then
            return
        end
        local row = floor(32 * 64 - spot.x / Terrain.CELL)
        local col = floor(32 * 64 - spot.y / Terrain.CELL)
        if cells.zone[row * SIDE + col] ~= own.id or onIcon(own, spot, list) then
            return
        end
        best, bestScore = spot, score
    end
    for far = back + 1, back + max(1, floor(reach / across * wide / Terrain.CELL + 0.5)) do
        try(arrowFor(far))
    end
    for ring = SPOT_RING, reach, SPOT_RING do
        for turn = 0, SPOT_TURNS - 1 do
            local a = 2 * math.pi * turn / SPOT_TURNS
            try({ angle = start.angle,
                x = start.x - ring * math.sin(a) / down * tall,
                y = start.y - ring * math.cos(a) / across * wide })
        end
    end
    return best
end

-- The icons with each capital's added to its zone's: the city's own icon, in the middle of the
-- city's map, and the city's dungeons, each where the city's map puts it on the zone's.
-- `icons.cities` is by city map, { zone, pixels, rect, points }: `rect` is the city's place on
-- the zone's map (left, right, top, bottom, 0 to 1) where the addon keeps one by hand, and
-- `points` the city's icons that show on the zone's map too.
local function withCities(icons, zones)
    local out = {}
    for mapID, list in pairs(icons) do
        if mapID ~= "cities" then
            out[mapID] = list
        end
    end
    for cityMap, city in pairs(icons.cities or {}) do
        local zone, own = zones[city.zone], zones[cityMap]
        local rect = city.rect
        if zone and own and not rect then
            rect = {
                (zone.maxY - own.maxY) / (zone.maxY - zone.minY),
                (zone.maxY - own.minY) / (zone.maxY - zone.minY),
                (zone.maxX - own.maxX) / (zone.maxX - zone.minX),
                (zone.maxX - own.minX) / (zone.maxX - zone.minX),
            }
        end
        if rect then
            local list = {}
            for i, icon in ipairs(out[city.zone] or {}) do
                list[i] = icon
            end
            local function put(x, y, pixels)
                list[#list + 1] = {
                    (rect[1] + (rect[2] - rect[1]) * x / 100) * 100,
                    (rect[3] + (rect[4] - rect[3]) * y / 100) * 100,
                    pixels,
                }
            end
            put(50, 50, city.pixels)
            for _, point in ipairs(city.points or {}) do
                put(point[1], point[2], point[3])
            end
            out[city.zone] = list
        end
    end
    return out
end

-- Every crossing of every continent, by zone map: { x, y, to, angle, steep } each, x and y in
-- percent of the map and steep the way's steepest step (rise over run, or the swim's cost).
-- `log(text)` hears progress; `keep`, when given, gets each continent's cells and cores.
-- `entry` fields beyond the arrow: steep, ford, climb, and `by`, the twin's name when the game's
-- own names placed it. `icons`, when given, is each zone map's other icons, { x, y, pixels }
-- each, which an arrow is kept off (onIcon).
function M.Find(t, files, log, keep, icons)
    local limits = M.LIMITS
    local zones, zoneOfArea, twins = zonesOf(t)
    icons = icons and withCities(icons, zones)
    local marked = {}
    for _, twin in ipairs(twins) do
        marked[twin[1]], marked[twin[2]] = true, true
    end
    local byMap = {}
    local isRoad = files.Textures and roadTextures(files.Textures())
    -- A continent's cells fill most of the memory a 32-bit Lua has, and each search throws
    -- away tables nearly as big. Left alone, the collector waits for memory to double before
    -- it runs, which is past the end: so it's told to keep close behind, and each continent
    -- starts clean.
    local pause, step = collectgarbage("setpause", 110), collectgarbage("setstepmul", 400)
    for _, continent in ipairs(continentsOf(t, zones)) do
        collectgarbage()
        local cells = readCells(continent, files, zoneOfArea, marked)
        local near = borderTiles(cells)
        readRoads(cells, continent, files, isRoad, near)
        -- Only the roads needed to know of shallow water; a continent's cells fill most of
        -- the memory a 32-bit Lua has.
        cells.water = nil
        collectgarbage()
        -- Before the bridges, which make whole ground of the holes under them.
        local tunnels = tunnelsOf(cells, continent, files, near)
        bridges(cells)
        swimmable(cells)
        local cores = coresOf(cells)
        if keep then
            keep[continent.id] = { cells = cells, cores = cores }
        end
        local byArea = {}
        for index, area in pairs(cells.twin) do
            byArea[area] = byArea[area] or {}
            table.insert(byArea[area], index)
        end
        for _, list in pairs(byArea) do
            table.sort(list)
        end
        -- The tunnels' and the twins' crossings by zone pair, "a>b" with a the lower map ID.
        -- Tunnels first: of a tunnel and a twin at one place (Dun Algaz is both), the tunnel's
        -- mouths are the surer spot.
        local named = {}
        for _, tunnel in ipairs(tunnels) do
            local key = tunnel.a .. ">" .. tunnel.b
            named[key] = named[key] or {}
            table.insert(named[key], { at = tunnel.at, to = tunnel.to, tunnel = true })
            if log then
                log(("%s: %s and %s by a tunnel"):format(continent.name, zones[tunnel.a].name,
                    zones[tunnel.b].name))
            end
        end
        -- An area that runs along the border with any of its twins is a river or a wall, and
        -- none of its twins is a way (a river's halves that don't touch included).
        local along = {}
        for _, twin in ipairs(twins) do
            if twin[3].continent == continent.id and runsAlong(cells, twin, byArea) then
                along[twin[1]], along[twin[2]] = true, true
            end
        end
        for _, twin in ipairs(twins) do
            if twin[3].continent == continent.id and not along[twin[1]] and not along[twin[2]] then
                local crossing = twinCrossing(cells, cores, twin, byArea)
                if crossing then
                    local a, b = twin[3].id, twin[4].id
                    if a > b then
                        a, b = b, a
                        crossing.at, crossing.to = crossing.to, crossing.at
                    end
                    crossing.name = twin.name
                    if log then
                        log(("%s: %s and %s by %s"):format(continent.name, zones[a].name,
                            zones[b].name, twin.name))
                    end
                    local key = a .. ">" .. b
                    named[key] = named[key] or {}
                    table.insert(named[key], crossing)
                end
            end
        end
        local found = 0
        -- `at` is the cell where the way leaves the zone: `exitX` and `exitY` are that spot on
        -- the map, for a tool that checks the arrows against the crossings themselves.
        -- `arrowFor(back)` gives the arrow that far inside the zone. One that would sit on one
        -- of the map's other icons (`icons`: a dungeon's entrance at a tunnel's mouth, a flight
        -- master by a gate) moves to the nearest clear spot by its border (clearSpot). If
        -- there's none, it stays where it is, and the addon draws it under the icon.
        local function add(own, other, back, arrowFor, entry, at)
            local arrow = arrowFor(back)
            local list = icons and icons[own.id]
            if list and onIcon(own, arrow, list) then
                local ex, ey = worldOf(at)
                arrow = clearSpot(cells, own, arrow, back, arrowFor, list, { x = ex, y = ey })
                    or arrow
            end
            local x, y = onMap(own, arrow.x, arrow.y)
            if x then
                local exitX, exitY = onMap(own, worldOf(at))
                byMap[own.id] = byMap[own.id] or {}
                table.insert(byMap[own.id], { x, y, other.id, floor(arrow.angle + 0.5) % 360,
                    entry.steep, name = other.name, ford = entry.ford, climb = entry.climb,
                    by = entry.by, tunnel = entry.tunnel, road = entry.road, wx = arrow.x,
                    wy = arrow.y, exitX = exitX, exitY = exitY, rough = entry.rough,
                    path = entry.path })
                found = found + 1
            end
        end
        -- The roads first: an arrow on its own zone's map for each crossing.
        local roads = roadCrossings(cells)
        local roadStops = roadEnds(cells)
        local mouthUses = {}
        for _, crossing in ipairs(roads) do
            local from, to = zones[crossing.from], zones[crossing.to]
            -- The arrows of a road that leads into two zones stand one behind the other.
            local back = floor(from.back * (1 + limits.row * crossing.nth) + 0.5)
            add(from, to, back, function(far)
                return roadArrow(cells, crossing.exit, crossing.beyond, far, 0)
            end, { steep = 0, climb = 0, ford = false, road = true,
                path = { crossing.exit, crossing.beyond } }, crossing.exit)
            if log then
                local x, y = onMap(from, worldOf(crossing.exit))
                log(("road: %s to %s at %s, %s"):format(from.name, to.name, tostring(x), tostring(y)))
            end
        end
        for _, pair in ipairs(bordersOf(cells)) do
            local a, b = pair[1], pair[2]
            local key = a .. ">" .. b
            local twinsHere = named[key] or {}
            local kept = {}
            for i, crossing in ipairs(twinsHere) do
                kept[crossing] = true
                for j = 1, i - 1 do
                    if kept[twinsHere[j]] and nearCell(crossing.at, twinsHere[j].at) then
                        kept[crossing] = nil
                    end
                end
            end
            -- The roads of either zone: the border is closed around them for the ways over
            -- open ground, and a twin a road already crosses at isn't marked again.
            local near, others = {}, {}
            for _, crossing in ipairs(roads) do
                if min(crossing.from, crossing.to) == a and max(crossing.from, crossing.to) == b then
                    near[#near + 1] = crossing.exit
                    for _, twin in ipairs(twinsHere) do
                        if nearCell(crossing.exit, twin.at, limits.merge)
                            or nearCell(crossing.exit, twin.to, limits.merge) then
                            kept[twin] = nil
                        end
                    end
                elseif crossing.from == a or crossing.from == b or crossing.to == a
                    or crossing.to == b then
                    others[#others + 1] = crossing.exit
                end
            end
            -- Whether a way between the two has been found that's surely one.
            local sure = #near > 0
            for _, way in ipairs(waysOf(cells, cores, a, b, near, others)) do
                -- Near a twin, the ground's way wins if it's gentle all through, else the
                -- twin's: the game named the way there, and the ground missed its road. A
                -- tunnel's mouths are exact, so only a way right at one is the same way.
                local show = true
                for _, crossing in ipairs(twinsHere) do
                    local at = way.path[way.cross]
                    local within = crossing.tunnel and limits.merge or limits.apart
                    if nearCell(at, crossing.at, within) or nearCell(at, crossing.to, within) then
                        if way.climb == 0 then
                            kept[crossing] = nil
                        else
                            show = false
                        end
                    end
                end
                if show then
                    local path, cross = way.path, way.cross
                    -- b's side is the same way walked backwards.
                    local reversed = {}
                    for i = #path, 1, -1 do
                        reversed[#reversed + 1] = path[i]
                    end
                    -- A way with a steep step or a swim in it may be a real way or only a
                    -- hillside the search got over. Two things say it's real. A road runs up
                    -- to the border and stops there (roadEnds: a pass whose far side paints
                    -- no road): it's where the road goes. Or it's a ramp: dry, with only a
                    -- few steep steps (`ramp`), and never more than `hump` yards above both
                    -- its ends (down into Un'Goro Crater, up a pass), where a way over a
                    -- ridge climbs and comes down again. Any other is `rough`.
                    local led = false
                    for _, stop in ipairs(roadStops) do
                        if (stop.from == a and stop.over == b) or (stop.from == b and stop.over == a) then
                            led = led or nearCell(stop.exit, path[cross], limits.merge)
                        end
                    end
                    local ramp = not way.ford and way.climb <= limits.ramp
                        and way.hump <= limits.hump
                    way.rough = way.climb > 0 and not led and not ramp
                    sure = sure or not way.rough
                    add(zones[a], zones[b], zones[a].back, function(far)
                        return groundArrow(cells, path, cross, way.steep, far)
                    end, way, path[cross - 1])
                    add(zones[b], zones[a], zones[b].back, function(far)
                        return groundArrow(cells, reversed, #path - cross + 2, way.steep, far)
                    end, way, path[cross])
                end
            end
            for _, crossing in ipairs(twinsHere) do
                if kept[crossing] then
                    local entry = { steep = 0, climb = 0, ford = false, by = crossing.name,
                        tunnel = crossing.tunnel }
                    -- A tunnel with three mouths leads two ways from each: the two arrows
                    -- stand one behind the other, as a forking road's do.
                    local function back(zone, at)
                        local nth = mouthUses[at] or 0
                        mouthUses[at] = nth + 1
                        return floor(zone.back * (1 + limits.row * nth) + 0.5)
                    end
                    add(zones[a], zones[b], back(zones[a], crossing.at), function(far)
                        return twinArrow(cells, crossing.at, crossing.to, far)
                    end, entry, crossing.at)
                    add(zones[b], zones[a], back(zones[b], crossing.to), function(far)
                        return twinArrow(cells, crossing.to, crossing.at, far)
                    end, entry, crossing.to)
                    sure = true
                end
            end
            -- With nothing surer between the two, a road that runs up to their border and
            -- stops is the way: its arrow as a road's, and on the far side one where the
            -- ground leads back to it.
            if not sure then
                local used = {}
                for _, stop in ipairs(roadStops) do
                    if (stop.from == a and stop.over == b) or (stop.from == b and stop.over == a) then
                        if not nearAny(stop.exit, used) then
                            used[#used + 1] = stop.exit
                            local from, over = zones[stop.from], zones[stop.over]
                            if log then
                                log(("road's end: %s to %s"):format(from.name, over.name))
                            end
                            local entry = { steep = 0, climb = 0, ford = false, road = true,
                                path = { stop.exit, stop.beyond } }
                            add(from, over, from.back, function(far)
                                return roadArrow(cells, stop.exit, stop.beyond, far, 0)
                            end, entry, stop.exit)
                            add(over, from, over.back, function(far)
                                return groundArrow(cells, { stop.beyond, stop.exit }, 2, 0, far)
                            end, entry, stop.beyond)
                        end
                    end
                end
            end
        end
        if log then
            log(("%s: %d cells, %d arrows"):format(continent.name, cells.count, found))
        end
    end
    collectgarbage("setpause", pause)
    collectgarbage("setstepmul", step)
    local before, after = 0, 0
    for id, list in pairs(byMap) do
        byMap[id] = withoutRepeats(list)
        before, after = before + #list, after + #byMap[id]
    end
    if log then
        log(("%d arrows, %d once repeats are taken out"):format(before, after))
        -- A way has an arrow on each side's map. One without its other side within reach is
        -- worth a look: a road that only one zone paints, or a repeat dropped on one side.
        for id, list in pairs(byMap) do
            for _, c in ipairs(list) do
                local other = false
                for _, o in ipairs(byMap[c[3]] or {}) do
                    if o[3] == id and math.sqrt((c.wx - o.wx) ^ 2 + (c.wy - o.wy) ^ 2) / Terrain.CELL
                        <= limits.apart + 2 * (zones[id].back + zones[c[3]].back) then
                        other = true
                    end
                end
                if not other then
                    log(("one-sided: %s to %s at %.1f, %.1f"):format(zones[id].name, c.name, c[1], c[2]))
                end
            end
        end
    end
    return byMap, zones
end

-- The icons Points of Interest draws on each zone map, from the hand-kept Data file it reads
-- (a plain Lua table, loaded as the addon loads it, with stand-ins for what it reads of `ns`):
-- { x, y, pixels } each, the size being its kind's in the module (its KINDS) at 100 percent.
local ICON_PIXELS = { dungeon = 24, raid = 24, flight = 18, ship = 22, zeppelin = 24, tram = 22,
    spirit = 22 }
local CAPITAL_PIXELS = 28

function M.Icons(root)
    local chunk = loadfile(root .. "/ForeverPlusPlus/Data/PointsOfInterest.lua")
    if not chunk then
        return nil
    end
    local ns = { L = setmetatable({}, { __index = function(_, key) return key end }) }
    chunk("ForeverPlusPlus", ns)
    local icons = {}
    for mapID, points in pairs(ns.Data.poiPoints or {}) do
        local list = {}
        for _, point in ipairs(points) do
            if ICON_PIXELS[point[1]] then
                list[#list + 1] = { point[2], point[3], ICON_PIXELS[point[1]] }
            end
        end
        icons[mapID] = list
    end
    -- A capital's icon and its dungeons show on its zone's map too (M.Find's withCities).
    icons.cities = {}
    for cityMap, city in pairs(ns.Data.poiCities or {}) do
        local points = {}
        for _, point in ipairs(ns.Data.poiPoints[cityMap] or {}) do
            if point[1] == "dungeon" or point[1] == "raid" then
                points[#points + 1] = { point[2], point[3], ICON_PIXELS[point[1]] }
            end
        end
        icons.cities[cityMap] = { zone = city.zone, rect = city.rect, pixels = CAPITAL_PIXELS,
            points = points }
    end
    return icons
end

function M.Build(t, build, script, root, _, files)
    local byMap, zones = M.Find(t, files, nil, nil, root and M.Icons(root))
    local maps = {}
    for id in pairs(byMap) do
        maps[#maps + 1] = id
    end
    table.sort(maps)
    local out = {
        "-- Where each zone can be walked out of into the next: for each zone map, an arrow at each",
        "-- crossing, { x, y, map it leads to, angle, rough }, x and y in percent of the map and the",
        "-- angle the way it points, in degrees counterclockwise from north (up on the map). `rough`",
        "-- is 1 for a way with no road that takes a steep step or a swim: a ramp or a ford, or",
        "-- only a hillside. Worked out from the client's map files (which zone each spot is in, how",
        "-- steep it is, where a road is painted, and where a tunnel stands) and the areas the game",
        "-- names in two zones, not kept by hand: tools/datagen/zonecrossings.lua says how. Each",
        "-- comment says what the way is: on a road, through a tunnel, by a named pass, or over",
        "-- open ground with its steepest step.",
        "--",
        "-- Generated by " .. script .. " from the map files of build " .. build .. ".",
        "-- Don't edit it by hand: run the script again after a patch.",
        "local _, ns = ...",
        "",
        "ns.TableData = ns.TableData or {}",
        "ns.TableData.zoneCrossings = {",
    }
    for _, id in ipairs(maps) do
        local list = byMap[id]
        table.sort(list, function(a, b)
            if a[3] ~= b[3] then
                return a[3] < b[3]
            end
            return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
        end)
        out[#out + 1] = ("    [%d] = { -- %s"):format(id, Lua.Comment(zones[id].name))
        for _, c in ipairs(list) do
            local how = ("%d degrees at most"):format(floor(math.deg(math.atan(c[5])) + 0.5))
            if c.tunnel then
                how = "through a tunnel"
            elseif c.by then
                how = "by " .. Lua.Comment(c.by) .. ", named for both zones"
            else
                if c.road then
                    how = how .. ", on a road"
                end
                if c.ford then
                    how = how .. ", through water"
                end
            end
            out[#out + 1] = ("        { %.1f, %.1f, %d, %d%s }, -- %s, %s"):format(c[1], c[2],
                c[3], c[4], c.rough and ", 1" or "", Lua.Comment(c.name),
                how .. (c.rough and ", rough" or ""))
        end
        out[#out + 1] = "    },"
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

return M
