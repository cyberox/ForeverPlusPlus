-- Lib/Generated/ZoneCrossings.lua: where a zone can be walked out of into the next one, worked out
-- from the ground itself (terrain.lua's cells, read from each continent's map files), for Points
-- of Interest's zone crossing arrows. Nothing in the client's tables says where the ways between
-- zones are (docs/forever-api.md), but the map files say which zone every 33-yard chunk is in and
-- how high the ground is everywhere, and where it's painted as a road, and that is enough to find
-- the way a road takes:
--
-- 1. A step from a cell (8.3 yards) to its neighbour is as steep as the steeper of the two cells
--    crossed that way (terrain.lua's gentlest line through each; their lines meet at the shared
--    edge). A hole (a building's floor stands there) has a set steepness. Water deeper than
--    wading is a swim, if it's near gentle dry ground (a river or a lake shore, not open sea).
-- 2. Roads: near the borders, the cells painted with a road texture (each tile's tex0 file, the
--    textures known by their file names). Where a road stops at water or a gate and starts again
--    in line beyond it, it crosses by a bridge or through the gate, and the cells between are road.
-- 3. A zone's core is its biggest stretch of ground joined by gentle steps: where it's played.
-- 4. For each two zones that share a border, the way between their cores, over their ground
--    only, that costs least: a steep step as much as 21 gentle ones, and a step off the road as
--    much as 3 along it. That is the road through if there is one, or the lowest pass, or a
--    ford. No step may be steeper than the game lets a character walk, and a way with more than
--    a few dozen yards of steep steps is a climb over the mountains, not a road: the border is
--    closed.
-- 5. Where it crosses the border is the crossing. Its arrow on each zone's map sits a little way
--    into the zone, along the road if it came in on one, pointing where the way leads on.
-- 6. The border is then closed around that crossing and the search done again, for a second way
--    with no steep step at all (two zones with a long open border), on a road if the first was.
-- 7. Ways the ground can't show (tunnels, lifts, a mountain's halls) the game names: an area it
--    files under both zones by one name, Dun Algaz in the Wetlands and in Loch Modan, is a way
--    between them, its arrow where the two halves come nearest (twinCrossing). Not one that runs
--    along the border instead (a river, a lake, a wall).
-- 8. Repeats go: two arrows on one map into the same zone too close to be two ways, and a climb
--    beside a gentle way into another zone (withoutRepeats).
--
-- What it can't show: a way that's neither ground nor road nor named in both zones (a tunnel only
-- one zone names, a city inside a mountain), walls and gates on open ground, and invisible walls.
-- docs/forever-api.md has the in-game checks.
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
    -- How much of a cell must be painted with a road texture to be road, and what a step off
    -- the road costs against one along it.
    -- A road's paint is often thin at its edges and where it fades into the ground beside it.
    road = 0.3, offroad = 3,
    -- The longest bridge or gate (cells) between two ends of a road in line.
    bridge = 16,
    -- Deepest water (yards) walked through, not swum.
    wade = 1.5,
    -- How far (cells) water may be from gentle dry ground and still be swum: a river or a shore.
    shore = 4,
    -- Most ways between two zones.
    ways = 3,
    -- How far apart (cells) a twin's two areas may be and still be one way (a tunnel's length),
    -- and what share of an area's cells may be under water before it's a river, not a way.
    -- How many cells of a twin's two halves may touch, against the smaller half's breadth (the
    -- square root of its cells), before it runs along the border instead of across it.
    twin = 72, twinWet = 0.5, twinAlong = 3,
    -- How far (cells) around a crossing the border is closed before looking for another, and
    -- how near two arrows into the same zone may be and still be two ways (withoutRepeats).
    apart = 48,
    -- How near (cells) a climb may be to a gentle way into another zone and still be a way.
    merge = 20,
    -- How far (cells) into its zone from the border the arrow sits (67 yards: off the border's
    -- line, where the map shows it inside the zone), along the road if there is one, and how far
    -- on into the next zone the way is followed to aim it.
    back = 8, lead = 24,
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

local function readCells(continent, files, zoneOfArea, marked)
    local cells = { zone = {}, height = {}, east = {}, south = {}, hole = {}, wet = {}, twin = {},
        count = 0 }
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
-- lochmodanbrickroadbase, dreamforestpath). ROADS names the rule for files.Roads' cache.
M.ROADS = "1"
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

-- The road cells near the borders: cells.road[index] is true where `road` or more of the cell
-- is painted with a road texture. Only the tiles a border runs through and those around them
-- are read (their tex0 files are fetched as the map tiles were). Without files.Roads, none.
local function readRoads(cells, continent, files, isRoad)
    cells.road = {}
    if not (files.Roads and isRoad) then
        return
    end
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
    local tiles = Terrain.Tiles(files.Get(continent.wdt))
    local limit = M.LIMITS.road
    for _, tile in ipairs(tiles) do
        local ty, tx = tile[1], tile[2]
        if near[ty * 64 + tx] and tile[4] ~= 0 then
            local text = files.Roads(continent.id, ty, tx, tile[4], function(id)
                return isRoad[id]
            end, tiles.big, M.ROADS)
            for chunk, shares in pairs(Terrain.ReadRoads(text)) do
                local iy, ix = floor(chunk / 16), chunk % 16
                for i, share in ipairs(shares) do
                    if share >= limit then
                        local cy, cx = floor((i - 1) / 4), (i - 1) % 4
                        cells.road[(ty * 64 + iy * 4 + cy) * SIDE + tx * 64 + ix * 4 + cx] = true
                    end
                end
            end
        end
    end
end

-- Bridges and gates the road texture doesn't reach: where a road stops, and on in line within
-- `bridge` cells it starts again, east-west, north-south, or on either diagonal, with water or a
-- hole in the ground (a building stands there) between, it crosses there; the road's paint
-- often stops a few yards short of the bank. The cells between are made a flat dry
-- road, so a way takes the bridge, not a ford beside it. A diagonal's steps are joined by the
-- cell north of each, as a way walks only north, south, east, and west.
local function bridges(cells)
    local road, wet, hole, zone = cells.road, cells.wet, cells.hole, cells.zone
    local span = M.LIMITS.bridge
    local list = {}
    for index in pairs(road) do
        list[#list + 1] = index
    end
    table.sort(list)
    local function deck(index)
        if zone[index] and not road[index] then
            road[index], wet[index], hole[index] = true, nil, nil
            cells.east[index], cells.south[index] = 0, 0
        end
    end
    for _, index in ipairs(list) do
        for _, d in ipairs({ EAST, SOUTH, SOUTH + EAST, SOUTH - EAST }) do
            local diagonal = d ~= EAST and d ~= SOUTH
            local at, gap, crosses = index + d, {}, false
            while #gap < span and not road[at] and zone[at] do
                crosses = crosses or wet[at] or hole[at] or false
                gap[#gap + 1] = at
                at = at + d
            end
            if crosses and road[at] then
                for _, g in ipairs(gap) do
                    deck(g)
                    if diagonal then
                        deck(g - SOUTH)
                    end
                end
                if diagonal then
                    deck(at - SOUTH)
                end
            end
        end
    end
end

-- A cell's world position (yards; x north, y west), from its index: tile 32 is the middle.
local function worldOf(index)
    local row, col = floor(index / SIDE), index % SIDE
    return (32 * 64 - row - 0.5) * Terrain.CELL, (32 * 64 - col - 0.5) * Terrain.CELL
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

-- The way a road would take between zone a's core and zone b's, over their cells only and not
-- through `closed` ones: the path (cell indexes from a's core to b's) with the fewest steps
-- steeper than gentle, and of those the shortest. No step may be steeper than `walk`. Nil when
-- there's no way at all.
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
    for _, index in ipairs(coreA.list) do
        if not closed[index] then
            dist[index], from[index] = 0, false
            table.insert(queues[0], index)
        end
    end
    local d, reached = 0, nil
    local last = 0
    while d <= last and not reached do
        local queue = queues[d]
        if queue then
            local i = 1
            while i <= #queue do
                local at = queue[i]
                i = i + 1
                if dist[at] == d then
                    if coreB.set[at] and d > 0 then
                        reached = at
                        break
                    end
                    for _, step in ipairs(NEIGHBOURS) do
                        local to = at + step
                        local zt = zone[to]
                        if (zt == a or zt == b) and not closed[to] then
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

-- The middle of some cells in world yards.
local function middleOf(indexes)
    local sx, sy = 0, 0
    for _, index in ipairs(indexes) do
        local x, y = worldOf(index)
        sx, sy = sx + x, sy + y
    end
    return sx / #indexes, sy / #indexes
end

-- Where the ground leads from a cell into its zone: walking out from it `steps` steps at most as
-- steep as `steep`, the cells reached last. From a road, along the road while there's road to
-- walk. Down a pass that's along the road; onto open ground, straight on from the border.
local function aheadOf(cells, start, steep, steps)
    local zone = cells.zone
    local z = zone[start]
    local road = cells.road or {}
    local onRoad = road[start]
    local seen, frontier = { [start] = true }, { start }
    local last = frontier
    for _ = 1, steps do
        local nextFrontier = {}
        for _, at in ipairs(frontier) do
            for _, d in ipairs(NEIGHBOURS) do
                local to = at + d
                if not seen[to] and zone[to] == z and (not onRoad or road[to]) then
                    local c = cost(cells, at, to)
                    if c and c <= steep then
                        seen[to] = true
                        nextFrontier[#nextFrontier + 1] = to
                    end
                end
            end
        end
        if #nextFrontier == 0 then
            break
        end
        frontier, last = nextFrontier, nextFrontier
    end
    return last
end

-- The arrow for one side of a crossing: `path` runs from this zone's side through the border at
-- step `at` (the first cell over it). It sits `back` steps into this zone from the border, along
-- the road if the way comes in on one (where the ground leads back from the border, the cell of
-- it nearest its middle), and points from the border to where the ground leads on into the next
-- zone. { x, y, angle }: world yards, and degrees counterclockwise from north.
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

local function arrowOf(cells, path, at, steep)
    local limits = M.LIMITS
    steep = max(steep, limits.core)
    local behind = aheadOf(cells, path[at - 1], steep, limits.back)
    local here = nearestTo(behind, middleOf(behind))
    local bx, by = worldOf(path[at - 1])
    local ax, ay = middleOf(aheadOf(cells, path[at], steep, limits.lead))
    local dx, dy = ax - bx, ay - by
    if dx * dx + dy * dy < 1 then
        local cx, cy = worldOf(path[at])
        dx, dy = cx - bx, cy - by
    end
    local x, y = worldOf(here)
    return { x = x, y = y, angle = math.deg(atan2(dy, dx)) % 360 }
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
local function waysOf(cells, cores, a, b)
    local limits = M.LIMITS
    local ways, closed = {}, {}
    local road = cells.road or {}
    -- Open ground beside a road isn't a second way: when the first way comes in on a road, a
    -- second or third must too. One that doesn't is closed off like a way, and the search goes
    -- on. When the first isn't on a road (a gate or a bridge the road texture doesn't reach),
    -- neither need the others be.
    local needRoad = false
    for _ = 1, limits.ways * 3 do
        local n = #ways + 1
        if n > limits.ways then
            break
        end
        local path = wayBetween(cells, cores, a, b, closed)
        if not path then
            break
        end
        local steep, climb, ford = 0, 0, false
        for i, index in ipairs(path) do
            ford = ford or cells.wet[index] == true
            if i > 1 then
                local c = cost(cells, path[i - 1], index)
                steep = max(steep, c)
                if c > limits.core then
                    climb = climb + 1
                end
            end
        end
        -- A second way only where the border is nearly as open as the cores themselves.
        if climb > (n == 1 and limits.climbs or limits.again) then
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
        local onRoad = (road[path[cross]] and road[path[cross - 1]]) == true
        if n == 1 then
            needRoad = onRoad
        end
        if onRoad or not needRoad then
            ways[#ways + 1] = { steep = steep, path = path, cross = cross, ford = ford,
                climb = climb, road = onRoad }
        end
        -- Close the border around it, on both sides, and look again.
        local row, col = floor(path[cross] / SIDE), path[cross] % SIDE
        for r = row - limits.apart, row + limits.apart do
            for c = col - limits.apart, col + limits.apart do
                closed[r * SIDE + c] = true
            end
        end
    end
    return ways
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

-- An arrow at cell `from` pointing to cell `to`, as arrowOf gives.
local function arrowAt(from, to)
    local x, y = worldOf(from)
    local tx, ty = worldOf(to)
    return { x = x, y = y, angle = math.deg(atan2(ty - y, tx - x)) % 360 }
end

-- Whether two cells are within `apart` of each other, row and column.
local function nearCell(i, j)
    local apart = M.LIMITS.apart
    return math.abs(floor(i / SIDE) - floor(j / SIDE)) <= apart
        and math.abs(i % SIDE - j % SIDE) <= apart
end

-- How sure a crossing is, best first: named for both zones, on a road, gentle all through, then
-- by how many steep steps it climbs.
local function rank(c)
    if c.by then
        return 0
    elseif c.road then
        return 1
    elseif c.climb == 0 then
        return 2
    end
    return 3 + c.climb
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
            if (k.c[3] == c[3] and d < limits.apart)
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

-- Every crossing of every continent, by zone map: { x, y, to, angle, steep } each, x and y in
-- percent of the map and steep the way's steepest step (rise over run, or the swim's cost).
-- `log(text)` hears progress; `keep`, when given, gets each continent's cells and cores.
-- `entry` fields beyond the arrow: steep, ford, climb, and `by`, the twin's name when the game's
-- own names placed it.
function M.Find(t, files, log, keep)
    local zones, zoneOfArea, twins = zonesOf(t)
    local marked = {}
    for _, twin in ipairs(twins) do
        marked[twin[1]], marked[twin[2]] = true, true
    end
    local byMap = {}
    local isRoad = files.Textures and roadTextures(files.Textures())
    for _, continent in ipairs(continentsOf(t, zones)) do
        local cells = readCells(continent, files, zoneOfArea, marked)
        readRoads(cells, continent, files, isRoad)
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
        -- The twins' crossings by zone pair, "a>b" with a the lower map ID.
        local named = {}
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
        local function add(own, other, arrow, entry)
            local x, y = onMap(own, arrow.x, arrow.y)
            if x then
                byMap[own.id] = byMap[own.id] or {}
                table.insert(byMap[own.id], { x, y, other.id, floor(arrow.angle + 0.5) % 360,
                    entry.steep, name = other.name, ford = entry.ford, climb = entry.climb,
                    by = entry.by, road = entry.road, wx = arrow.x, wy = arrow.y })
                found = found + 1
            end
        end
        for _, pair in ipairs(bordersOf(cells)) do
            local a, b = pair[1], pair[2]
            local twinsHere = named[a .. ">" .. b] or {}
            local kept = {}
            for i, crossing in ipairs(twinsHere) do
                kept[crossing] = true
                for j = 1, i - 1 do
                    if kept[twinsHere[j]] and nearCell(crossing.at, twinsHere[j].at) then
                        kept[crossing] = nil
                    end
                end
            end
            for _, way in ipairs(waysOf(cells, cores, a, b)) do
                -- Near a twin, the ground's way wins if it's gentle all through, else the
                -- twin's: the game named the way there, and the ground missed its road.
                local show = true
                for _, crossing in ipairs(twinsHere) do
                    local at = way.path[way.cross]
                    if nearCell(at, crossing.at) or nearCell(at, crossing.to) then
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
                    add(zones[a], zones[b], arrowOf(cells, path, cross, way.steep), way)
                    add(zones[b], zones[a], arrowOf(cells, reversed, #path - cross + 2, way.steep), way)
                end
            end
            for _, crossing in ipairs(twinsHere) do
                if kept[crossing] then
                    local entry = { steep = 0, climb = 0, ford = false, by = crossing.name }
                    add(zones[a], zones[b], arrowAt(crossing.at, crossing.to), entry)
                    add(zones[b], zones[a], arrowAt(crossing.to, crossing.at), entry)
                end
            end
        end
        if log then
            log(("%s: %d cells, %d arrows"):format(continent.name, cells.count, found))
        end
    end
    local before, after = 0, 0
    for id, list in pairs(byMap) do
        byMap[id] = withoutRepeats(list)
        before, after = before + #list, after + #byMap[id]
    end
    if log then
        log(("%d arrows, %d once repeats are taken out"):format(before, after))
    end
    return byMap, zones
end

function M.Build(t, build, script, _, _, files)
    local byMap, zones = M.Find(t, files)
    local maps = {}
    for id in pairs(byMap) do
        maps[#maps + 1] = id
    end
    table.sort(maps)
    local out = {
        "-- Where each zone can be walked out of into the next: for each zone map, an arrow at each",
        "-- crossing, { x, y, map it leads to, angle }, x and y in percent of the map and the angle",
        "-- the way it points, in degrees counterclockwise from north (up on the map). Worked out",
        "-- from the client's map files (which zone each spot is in, how steep it is, and where a",
        "-- road is painted) and the areas the game names in two zones, not kept by hand:",
        "-- tools/datagen/zonecrossings.lua says how. Each comment says how steep the way's steepest",
        "-- step is, whether it comes in on a road or fords water, or the area it's named for.",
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
            if c.by then
                how = "by " .. Lua.Comment(c.by) .. ", named for both zones"
            else
                if c.road then
                    how = how .. ", on a road"
                end
                if c.ford then
                    how = how .. ", through water"
                end
            end
            out[#out + 1] = ("        { %.1f, %.1f, %d, %d }, -- %s, %s"):format(c[1], c[2],
                c[3], c[4], Lua.Comment(c.name), how)
        end
        out[#out + 1] = "    },"
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

return M
