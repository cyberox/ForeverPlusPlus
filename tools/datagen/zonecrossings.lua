-- Lib/Generated/ZoneCrossings.lua: where a zone can be walked out of into the next one, worked out
-- from the ground itself (terrain.lua's cells, read from each continent's map files), for Points
-- of Interest's zone crossing arrows. Nothing in the client's tables says where the ways between
-- zones are (docs/forever-api.md), but the map files say which zone every 33-yard chunk is in and
-- how high the ground is everywhere, and that is enough to find the way a road would take:
--
-- 1. A step from a cell (8.3 yards) to its neighbour is as steep as the steeper of the two cells
--    crossed that way (terrain.lua's gentlest line through each; their lines meet at the shared
--    edge). A hole (a building's floor stands there) has a set steepness. Water deeper than
--    wading is a swim, if it's near gentle dry ground (a river or a lake shore, not open sea).
-- 2. A zone's core is its biggest stretch of ground joined by gentle steps: where it's played.
-- 3. For each two zones that share a border, the way between their cores, over their ground
--    only, with the fewest steps steeper than gentle, and of those the shortest. That is a road
--    through the mountains if there is one, or a ford. No step may be steeper than the game
--    lets a character walk, and a way with more than a few dozen yards of steep steps is a climb
--    over the mountains, not a road: the border is closed.
-- 4. Where it crosses the border is the crossing. Its arrow on each zone's map is a little back
--    along the way, pointing where the ground leads on into the next zone.
-- 5. The border is then closed around that crossing and the search done again, for a second way
--    with no steep step at all (two zones with a long open border).
--
-- What the ground can't show: bridges and tunnels (buildings, not ground), walls and gates
-- standing on open ground, and invisible walls. A river crossed by a bridge comes out as a ford
-- somewhere along the river; a tunnel through a mountain isn't found. docs/forever-api.md has the
-- in-game checks.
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
    -- Deepest water (yards) walked through, not swum.
    wade = 1.5,
    -- How far (cells) water may be from gentle dry ground and still be swum: a river or a shore.
    shore = 4,
    -- Most ways between two zones.
    ways = 3,
    -- How far (cells) around a crossing the border is closed before looking for another.
    apart = 48,
    -- How far (cells) along the way the arrow sits back from the border, and how far on into
    -- the next zone the way is followed to aim it.
    back = 4, lead = 24,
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
    local parent = {}
    for _, row in ipairs(CSV.Records(t.AreaTable, "AreaTable", { "ID", "ParentAreaID" })) do
        parent[Int(row.ID, "AreaTable.ID")] = Int(row.ParentAreaID, "ParentAreaID")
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
    return zones, zoneOfArea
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
-- it's a hole, and whether it's under deeper water than wading.
local SIDE = 64 * 64
local EAST, SOUTH = 1, SIDE
local NEIGHBOURS = { -SIDE, SIDE, -1, 1 }

local function readCells(continent, files, zoneOfArea)
    local cells = { zone = {}, height = {}, east = {}, south = {}, hole = {}, wet = {}, count = 0 }
    local wade = M.LIMITS.wade
    for _, tile in ipairs(Terrain.Tiles(files.Get(continent.wdt))) do
        local ty, tx = tile[1], tile[2]
        for _, chunk in ipairs(Terrain.Read(files.Tile(continent.id, ty, tx, tile[3]))) do
            local z = zoneOfArea[chunk.area]
            if z and z.continent == continent.id then
                for i, cell in ipairs(chunk.cells) do
                    local cy, cx = floor((i - 1) / 4), (i - 1) % 4
                    local index = (ty * 64 + chunk.iy * 4 + cy) * SIDE + tx * 64 + chunk.ix * 4 + cx
                    cells.zone[index] = z.id
                    cells.height[index] = cell[1]
                    cells.east[index], cells.south[index] = cell[2], cell[3]
                    cells.hole[index] = cell[4] == 1 or nil
                    cells.wet[index] = cell[5] > wade or nil
                    cells.count = cells.count + 1
                end
            end
        end
    end
    return cells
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
    -- a gentle step costs 1, a steep one 1 + `climb`.
    local penalty = 1 + limits.climb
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
                                local nd = d + (c > limits.core and penalty or 1)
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

-- Where the ground leads from a cell into its zone: walking out from it `lead` steps at most as
-- steep as `steep`, the cells reached last. Down a pass that's along the road; onto open ground,
-- straight on from the border.
local function aheadOf(cells, start, steep)
    local zone = cells.zone
    local z = zone[start]
    local seen, frontier = { [start] = true }, { start }
    local last = frontier
    for _ = 1, M.LIMITS.lead do
        local nextFrontier = {}
        for _, at in ipairs(frontier) do
            for _, d in ipairs(NEIGHBOURS) do
                local to = at + d
                if not seen[to] and zone[to] == z then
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
-- step `at` (the first cell over it). It sits `back` cells before the border and points from the
-- border to where the ground leads on into the next zone. { x, y, angle }: world yards, and
-- degrees counterclockwise from north.
local function arrowOf(cells, path, at, steep)
    local limits = M.LIMITS
    local here = path[max(1, at - 1 - limits.back)]
    local bx, by = worldOf(path[at - 1])
    local ax, ay = middleOf(aheadOf(cells, path[at], max(steep, limits.core)))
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
    for n = 1, limits.ways do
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
        -- A second way only where the border is as open as the cores themselves.
        if climb > (n == 1 and limits.climbs or 0) then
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
        ways[#ways + 1] = { steep = steep, path = path, cross = cross, ford = ford, climb = climb }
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

-- Every crossing of every continent, by zone map: { x, y, to, angle, steep } each, x and y in
-- percent of the map and steep the way's steepest step (rise over run, or the swim's cost).
-- `log(text)` hears progress; `keep`, when given, gets each continent's cells and cores.
function M.Find(t, files, log, keep)
    local zones, zoneOfArea = zonesOf(t)
    local byMap = {}
    for _, continent in ipairs(continentsOf(t, zones)) do
        local cells = readCells(continent, files, zoneOfArea)
        swimmable(cells)
        local cores = coresOf(cells)
        if keep then
            keep[continent.id] = { cells = cells, cores = cores }
        end
        local found = 0
        for _, pair in ipairs(bordersOf(cells)) do
            local a, b = pair[1], pair[2]
            for _, way in ipairs(waysOf(cells, cores, a, b)) do
                local path, cross = way.path, way.cross
                -- b's side is the same way walked backwards.
                local reversed = {}
                for i = #path, 1, -1 do
                    reversed[#reversed + 1] = path[i]
                end
                local sides = {
                    { zones[a], zones[b], arrowOf(cells, path, cross, way.steep) },
                    { zones[b], zones[a], arrowOf(cells, reversed, #path - cross + 2, way.steep) },
                }
                for _, side in ipairs(sides) do
                    local own, other, arrow = side[1], side[2], side[3]
                    local x, y = onMap(own, arrow.x, arrow.y)
                    if x then
                        byMap[own.id] = byMap[own.id] or {}
                        table.insert(byMap[own.id], { x, y, other.id, floor(arrow.angle + 0.5) % 360,
                            way.steep, name = other.name, ford = way.ford, climb = way.climb })
                        found = found + 1
                    end
                end
            end
        end
        if log then
            log(("%s: %d cells, %d arrows"):format(continent.name, cells.count, found))
        end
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
        "-- from the ground in the client's map files (which zone each spot is in and how steep it",
        "-- is), not kept by hand: tools/datagen/zonecrossings.lua says how. Each comment says how",
        "-- steep the way's steepest step is, or that it fords water.",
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
            if c.ford then
                how = how .. ", through water"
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
