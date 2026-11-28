-- Zone Crossings: the generated arrows' shape, and the generator itself (tools/datagen's
-- terrain.lua, which reads the map files, and zonecrossings.lua, which finds the ways) on a
-- made-up continent whose one way through is known.
local T = ...
local ns, eq, near, ok = T.ns, T.eq, T.near, T.ok

-- The shipped data: { x, y, map it leads to, angle } on each zone map, with 1 after it for a
-- rough way.
T.load("Lib/Generated/ZoneCrossings")
local data = ns.TableData.zoneCrossings
ok(type(data) == "table" and next(data) ~= nil, "zonecrossings: data loaded")
local bad, count, sure = 0, 0, 0
for mapID, list in pairs(data) do
    for _, c in ipairs(list) do
        count = count + 1
        sure = sure + (c[5] and 0 or 1)
        if #c < 4 or #c > 5 or c[1] < 0 or c[1] > 100 or c[2] < 0 or c[2] > 100 or c[3] == mapID
            or c[4] ~= math.floor(c[4]) or c[4] < 0 or c[4] >= 360 or (c[5] ~= nil and c[5] ~= 1) then
            bad = bad + 1
        end
    end
end
ok(count > 0, "zonecrossings: has arrows")
ok(sure > count / 2, "zonecrossings: most of them not rough")
eq(bad, 0, "zonecrossings: every arrow on its map, to another map, angle 0 to 359")

package.path = "tools/datagen/?.lua;" .. package.path
local Terrain = dofile("tools/datagen/terrain.lua")
package.loaded.terrain = Terrain
local Crossings = dofile("tools/datagen/zonecrossings.lua")

-- Binary: little-endian singles and whole numbers.
eq(Terrain.f32("\0\0\128\63", 1), 1.0, "terrain: 1.0")
eq(Terrain.f32("\0\0\32\192", 1), -2.5, "terrain: -2.5")
eq(Terrain.f32("\0\0\0\0", 1), 0, "terrain: 0")
eq(Terrain.u32("\1\2\0\0", 1), 513, "terrain: u32")

local function u32(n)
    local b = {}
    for i = 1, 4 do
        b[i] = string.char(n % 256)
        n = math.floor(n / 256)
    end
    return table.concat(b)
end

-- A single that's exact in binary (whole numbers and halves will do here).
local function f32(v)
    if v == 0 then
        return "\0\0\0\0"
    end
    local sign = v < 0 and 128 or 0
    v = math.abs(v)
    local m, e = math.frexp(v) -- v = m * 2^e, m in [0.5, 1)
    local exponent = e - 1 + 127
    local mantissa = (m * 2 - 1) * 8388608
    return string.char(mantissa % 256, math.floor(mantissa / 256) % 256,
        math.floor(mantissa / 65536) % 128 + (exponent % 2) * 128, sign + math.floor(exponent / 2))
end
eq(Terrain.f32(f32(1.5), 1), 1.5, "terrain: encoder for the checks")
eq(Terrain.f32(f32(-36), 1), -36, "terrain: encoder, negative")

local function chunk(magic, body)
    return magic:reverse() .. u32(#body) .. body
end

-- A WDT with two tiles: (row 32, column 32) and (32, 33).
local maid = {}
for i = 0, 4095 do
    local id = (i == 32 * 64 + 32) and 777 or (i == 32 * 64 + 33) and 778 or 0
    maid[#maid + 1] = u32(id) .. u32(id == 0 and 0 or id + 200) .. u32(0)
        .. u32(id == 0 and 0 or id + 100) .. string.rep("\0", 16)
end
local wdt = chunk("MVER", u32(18)) .. chunk("MPHD", u32(0x80) .. string.rep("\0", 28))
    .. chunk("MAID", table.concat(maid))
local tiles = Terrain.Tiles(wdt)
eq(#tiles, 2, "terrain: WDT tiles")
eq(tiles[1][1], 32, "terrain: tile row")
eq(tiles[2][2], 33, "terrain: tile column")
eq(tiles[2][3], 778, "terrain: tile file")
eq(tiles[2][4], 878, "terrain: tile's tex0 file")
eq(tiles[2][5], 978, "terrain: tile's obj0 file")
eq(tiles.big, true, "terrain: 8-bit alpha maps")

-- A tex0 of one chunk: a grass base and a road layer over it, whose compressed alpha map is
-- full over the chunk's north half and empty over its south half.
do
    local runs = {}
    for _, v in ipairs({ 255, 0 }) do
        local left = 2048
        while left > 0 do
            local n = math.min(127, left)
            runs[#runs + 1] = string.char(128 + n, v)
            left = left - n
        end
    end
    local mcly = u32(0) .. u32(0) .. u32(0) .. u32(0) .. u32(1) .. u32(0x300) .. u32(0) .. u32(0)
    local tex0 = chunk("MVER", u32(18)) .. chunk("MDID", u32(11) .. u32(12))
        .. chunk("MCNK", chunk("MCLY", mcly) .. chunk("MCAL", table.concat(runs)))
    local layers = Terrain.ReadTextures(Terrain.Textures(tex0, true))
    eq(#layers, 2, "terrain: both textures of the chunk")
    local grass, road = layers[1], layers[2]
    eq(grass.file, 11, "terrain: the base texture's file")
    eq(road.file, 12, "terrain: the layer's file")
    eq(road.shares[1], 1, "terrain: the layer over the north half")
    eq(road.shares[16], 0, "terrain: none of it over the south half")
    eq(grass.shares[1], 0, "terrain: the base hidden under it")
    eq(grass.shares[16], 1, "terrain: the base where nothing covers it")
    local only = Terrain.ReadTextures(Terrain.Textures(tex0, true), function(file) return file == 12 end)
    eq(#only, 1, "terrain: only the textures asked for")
end

-- Ribbons: a strip two cells wide right across a tile is one, a filled block isn't.
do
    local lines = {}
    for ix = 0, 15 do
        lines[#lines + 1] = (5 * 16 + ix) .. " 7 20 20 20 20 20 20 20 20 0 0 0 0 0 0 0 0"
    end
    for iy = 10, 13 do
        for ix = 4, 7 do
            lines[#lines + 1] = (iy * 16 + ix) .. " 8" .. string.rep(" 20", 16)
        end
    end
    local ribbons = Terrain.ReadRibbons(Terrain.Ribbons(table.concat(lines, "\n") .. "\n"))
    eq(#ribbons, 2, "terrain: both textures measured")
    eq(ribbons[1].file, 7, "terrain: the strip's texture")
    eq(ribbons[1].cells, 128, "terrain: the strip's cells")
    eq(#ribbons[1].ribbon, 128, "terrain: a strip is all ribbon")
    eq(ribbons[2].cells, 256, "terrain: the block's cells")
    eq(#ribbons[2].ribbon, 0, "terrain: a block is none")
end

-- The buildings of an obj0: one MODF entry, its box turned into cells.
do
    local entry = u32(4242) .. u32(77) .. string.rep(f32(0), 6)
        .. f32(100) .. f32(5) .. f32(200) .. f32(150) .. f32(25) .. f32(250)
        .. string.rep("\0", 8)
    local objects = Terrain.ReadObjects(Terrain.Objects(chunk("MVER", u32(18)) .. chunk("MODF", entry)))
    eq(#objects, 1, "terrain: one building")
    eq(objects[1].file, 4242, "terrain: its model")
    eq(objects[1].id, 77, "terrain: its unique ID")
    near(objects[1].row0, 200 / Terrain.CELL, "terrain: its box's north edge, in cells", 0.1)
    near(objects[1].col1, 150 / Terrain.CELL, "terrain: its box's east edge, in cells", 0.1)
end
local roadNames = Crossings.roadTextures("5;tileset/durotar/durotarroad.blp\n"
    .. "6;tileset/elwynn/elwynngrassbase.blp\n7;tileset/elwynn/elwynncobblestonebase_s.blp\n")
ok(roadNames[5] and roadNames[7] and not roadNames[6], "crossings: road textures by name")

-- An ADT of one chunk: area 12, ground that rises 1 yard every 25/6 yards eastward, its
-- north-west square cut away (a high-res hole), and water 3 yards deep over its south-east cell.
do
    local header = {}
    header[#header + 1] = u32(65536) .. u32(0) .. u32(0) -- flags (high-res holes), ix, iy
    header[#header + 1] = u32(0) .. u32(0) -- layers, doodad refs
    header[#header + 1] = string.char(1) .. string.rep("\0", 7) -- holes: row 0, column 0
    header[#header + 1] = string.rep("\0", 0x34 - 0x1C)
    header[#header + 1] = u32(12) -- area
    header[#header + 1] = string.rep("\0", 0x68 - 0x38)
    header[#header + 1] = f32(-512) .. f32(-256) .. f32(10) -- x, y, z
    header[#header + 1] = string.rep("\0", 0x80 - 0x74)
    local heights = {}
    for row = 0, 16 do
        local outer = row % 2 == 0
        for col = 0, outer and 8 or 7 do
            heights[#heights + 1] = f32(outer and col or col + 0.5)
        end
    end
    local mcnk = table.concat(header) .. chunk("MCVT", table.concat(heights))
    -- Water: one instance over the chunk's last 2 by 2 squares, its top 3 yards over the
    -- ground there (10 + 7 + 3).
    local mh2o = {}
    mh2o[1] = u32(256 * 12) .. u32(1) .. u32(0)
    for _ = 2, 256 do
        mh2o[#mh2o + 1] = u32(0) .. u32(0) .. u32(0)
    end
    mh2o[#mh2o + 1] = string.char(5, 0, 0, 0) .. f32(20) .. f32(20)
        .. string.char(6, 6, 2, 2) .. u32(0) .. u32(0)
    local adt = chunk("MVER", u32(18)) .. chunk("MH2O", table.concat(mh2o)) .. chunk("MCNK", mcnk)
    local read = Terrain.Read(Terrain.Extract(adt))
    eq(#read, 1, "terrain: one chunk")
    local c = read[1]
    eq(c.area, 12, "terrain: area")
    near(c.x, -512, "terrain: chunk x", 0.01)
    near(c.cells[2][2], 1 / (Terrain.CHUNK / 8), "terrain: steepness east", 0.01)
    eq(c.cells[2][3], 0, "terrain: flat north to south")
    eq(c.cells[1][4], 1, "terrain: cut-away cell")
    eq(c.cells[2][4], 0, "terrain: whole cell")
    near(c.cells[16][5], 3.0, "terrain: water depth", 0.2)
    eq(c.cells[15][5], 0, "terrain: dry cell")
end

-- A made-up continent of two tiles side by side, 64 cells down and 128 across, for the checks
-- below. `spec` says what it's made of, by cell (row 0 to 63, column 0 to 127) or by chunk (four
-- cells to a side: row 0 to 15, column 0 to 31):
--   area(chunkRow, chunkCol)  the chunk's area ID
--   ground(row, col)          the cell as terrain.lua writes it ("height east south hole
--                             depth"), or nil for flat dry ground
--   road(row, col)            whether the cell is painted with the road texture
--   objects                   the buildings, as Terrain.Objects writes them
-- West is area 1 (and its sub-areas), East area 2, South area 6: zone maps 101, 102, 103, each
-- showing the whole continent, 1,067 yards across. So an arrow sits 4 cells inside its zone
-- (3 percent of the map's width).
local FLAT, WALL = "0 10 10 0 0", "0 300 300 0 0"
local tables = {
    UiMap = "ID,Name_lang,Type,System\n101,West,3,0\n102,East,3,0\n103,South,3,0\n",
    UiMapAssignment = "UiMapID,MapID,AreaID,Region_0,Region_1,Region_3,Region_4,OrderIndex\n"
        .. "101,5000,1,-533.3333,-1066.6667,0,0,0\n"
        .. "102,5000,2,-533.3333,-1066.6667,0,0,0\n"
        .. "103,5000,6,-533.3333,-1066.6667,0,0,0\n",
    AreaTable = "ID,ParentAreaID,ZoneName,AreaName_lang\n1,0,West,West\n2,0,East,East\n"
        .. "3,1,WestWood,West Wood\n4,1,Pass,The Pass\n5,2,Pass,The Pass\n6,0,South,South\n",
    Map = "ID,WdtFileDataID,MapName_lang\n5000,1,Testland\n",
}

local function world(spec)
    local files = {}
    function files.Get()
        return wdt
    end
    function files.Tile(_, _, tx)
        local lines = {}
        for iy = 0, 15 do
            for ix = 0, 15 do
                local cells = {}
                for cy = 0, 3 do
                    for cx = 0, 3 do
                        local row, col = iy * 4 + cy, (tx - 32) * 64 + ix * 4 + cx
                        cells[#cells + 1] = spec.ground and spec.ground(row, col) or FLAT
                    end
                end
                lines[#lines + 1] = ("%d %d %d 0 0 %s"):format(ix, iy,
                    spec.area(iy, (tx - 32) * 16 + ix), table.concat(cells, " "))
            end
        end
        return table.concat(lines, "\n") .. "\n"
    end
    if spec.road then
        function files.Textures()
            return "1;tileset/test/testroad.blp\n"
        end
        function files.Ground(_, _, tx)
            local lines = {}
            for iy = 0, 15 do
                for ix = 0, 15 do
                    local shares, any = {}, false
                    for cy = 0, 3 do
                        for cx = 0, 3 do
                            local on = spec.road(iy * 4 + cy, (tx - 32) * 64 + ix * 4 + cx)
                            shares[#shares + 1] = on and 20 or 0
                            any = any or on
                        end
                    end
                    if any then
                        lines[#lines + 1] = (iy * 16 + ix) .. " 1 " .. table.concat(shares, " ")
                    end
                end
            end
            return table.concat(lines, "\n") .. "\n"
        end
        function files.Ribbons(map, y, tx)
            return Terrain.Ribbons(files.Ground(map, y, tx))
        end
    end
    if spec.objects then
        function files.Objects(_, _, tx)
            return tx == 32 and spec.objects or ""
        end
    end
    return files
end

-- West on the west tile (as a sub-area of it), East on the east.
local function halves(_, chunkCol)
    return chunkCol < 16 and 3 or 2
end
-- A wall of steep ground down the border, with a gap from row `from` to row `to` if given.
local function wall(from, to)
    return function(row, col)
        if (col == 63 or col == 64) and not (from and row >= from and row <= to) then
            return WALL
        end
    end
end
-- An arrow of one zone's map that leads to another, or nil.
local function arrow(byMap, map, to)
    for _, c in ipairs(byMap[map] or {}) do
        if c[3] == to then
            return c
        end
    end
end
-- Where a cell's middle is on the map, in percent.
local function across(col)
    return (col + 0.5) / 128 * 100
end
local function down(row)
    return (row + 0.5) / 64 * 100
end

-- A gap 16 cells (133 yards) wide in the wall: one way through, at the gap, each side's arrow 4
-- cells inside its own zone, pointing east from West and west from East.
do
    local byMap = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39) }))
    eq(#(byMap[101] or {}), 1, "crossings: one way out of West")
    eq(#(byMap[102] or {}), 1, "crossings: one way out of East")
    local west, east = byMap[101][1], byMap[102][1]
    eq(west[3], 102, "crossings: West's leads to East")
    eq(east[3], 101, "crossings: East's leads to West")
    near(west[1], across(63 - 4), "crossings: West's arrow 4 cells inside West", 1)
    near(east[1], across(64 + 4), "crossings: East's arrow 4 cells inside East", 1)
    ok(west[2] > down(24) and west[2] < down(39), "crossings: at the gap")
    eq(west[4], 270, "crossings: West's points east")
    eq(east[4], 90, "crossings: East's points west")
    ok(not west.rough, "crossings: level ground isn't rough")
end

-- No gap: no way at all.
do
    local byMap = Crossings.Find(tables, world({ area = halves, ground = wall() }))
    eq(next(byMap), nil, "crossings: no way through a wall")
end

-- The wall whole, but the chunks either side of it in chunk row 8 are the two halves of one
-- twin, The Pass: an area the game files under both zones by one name. One way, there.
do
    local byMap = Crossings.Find(tables, world({ ground = wall(), area = function(chunkRow, chunkCol)
        if chunkRow == 8 and (chunkCol == 14 or chunkCol == 15) then
            return 4
        elseif chunkRow == 8 and (chunkCol == 16 or chunkCol == 17) then
            return 5
        end
        return halves(chunkRow, chunkCol)
    end }))
    eq(#(byMap[101] or {}), 1, "crossings: a way by the twin out of West")
    eq(#(byMap[102] or {}), 1, "crossings: and out of East")
    eq(byMap[101] and byMap[101][1].by, "The Pass", "crossings: named for the twin")
    eq(byMap[101] and byMap[101][1][4], 270, "crossings: through it, east")
    ok(byMap[101] and math.abs(byMap[101][1][2] - down(33.5)) < 4, "crossings: at the twin's rows")
end

-- The open gap again, with a road along row 36 right across: the way is the road's, and each
-- arrow sits on it, 4 cells back from the border, pointing along it.
do
    local byMap = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39),
        road = function(row) return row == 36 end }))
    eq(#(byMap[101] or {}), 1, "crossings: one way out of West, the road")
    eq(#(byMap[102] or {}), 1, "crossings: one way out of East, the road")
    local west, east = byMap[101][1], byMap[102][1]
    ok(west.road and east.road, "crossings: marked as a road")
    near(west[2], down(36), "crossings: West's arrow on the road", 0.1)
    near(east[2], down(36), "crossings: East's arrow on the road", 0.1)
    -- From the road's last cells before the border, which can be one in from it.
    near(west[1], across(63 - 4), "crossings: 4 cells back along the road in West", 1)
    near(east[1], across(64 + 4), "crossings: 4 cells back along the road in East", 1)
    eq(west[4], 270, "crossings: West's points along the road, east")
    eq(east[4], 90, "crossings: East's points along the road, west")
end

-- The same road with a dungeon's icon (24 pixels) where West's arrow would stand, and a
-- flight master's (18) where East's would: each arrow moves to the nearest spot clear of the
-- icon, on a map window 700 pixels across (the arrow is 22), no more than an arrow and a half
-- away, still in its own zone, no nearer the border than half an arrow, and pointing the same
-- way. It stays by the border: no further from where the road crosses than it moved.
do
    local icons = { [101] = { { across(59), down(36), 24 } }, [102] = { { across(68), down(36), 18 } } }
    local byMap = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39),
        road = function(row) return row == 36 end }), nil, nil, icons)
    local west, east = byMap[101][1], byMap[102][1]
    local function apart(arrow, icon)
        return math.sqrt(((arrow[1] - icon[1]) / 100 * 700) ^ 2
            + ((arrow[2] - icon[2]) / 100 * 700 * 2 / 3) ^ 2)
    end
    local westBorder, eastBorder = { across(63.5), down(36) }, { across(63.5), down(36) }
    ok(apart(west, icons[101][1]) >= (22 + 24) / 2, "crossings: West's arrow clear of the dungeon icon")
    ok(apart(east, icons[102][1]) >= (22 + 18) / 2, "crossings: East's clear of the flight master")
    ok(apart(west, icons[101][1]) <= 22 * 1.5 + 1, "crossings: West's moved no more than an arrow and a half")
    ok(apart(east, icons[102][1]) <= 22 * 1.5 + 1, "crossings: East's too")
    ok(west[1] < across(63.5) and east[1] > across(63.5), "crossings: each still in its own zone")
    ok(apart(west, westBorder) >= 11 - 1, "crossings: West's not on the border")
    ok(apart(west, westBorder) <= apart({ across(59), down(36) }, westBorder)
        + apart(west, icons[101][1]), "crossings: West's kept by the border, not sent deep into West")
    ok(apart(east, eastBorder) <= apart({ across(68), down(36) }, eastBorder)
        + apart(east, icons[102][1]), "crossings: East's too")
    eq(west[4], 270, "crossings: West's still points east")
    eq(east[4], 90, "crossings: East's still points west")
    -- Icons all round the arrow, further than it may move: it stays where it was, and the
    -- addon draws it under them.
    local ring = {}
    for i = 0, 15 do
        local a = 2 * math.pi * i / 16
        ring[#ring + 1] = { across(59) + math.cos(a) * 3.5, down(36) + math.sin(a) * 5.2, 24 }
    end
    ring[#ring + 1] = { across(59), down(36), 24 }
    local stuck = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39),
        road = function(row) return row == 36 end }), nil, nil, { [101] = ring })
    near(stuck[101][1][1], across(63 - 4), "crossings: an arrow with no clear spot near stays", 1)
    near(stuck[101][1][2], down(36), "crossings: on its road", 0.1)
    -- An icon nowhere near moves nothing.
    local far = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39),
        road = function(row) return row == 36 end }), nil, nil, { [101] = { { 5, 5, 24 } } })
    near(far[101][1][1], across(63 - 4), "crossings: an icon elsewhere leaves the arrow be", 1)
    -- A capital's icon (28 pixels) is in the middle of the city's place on its zone's map, and
    -- the city's dungeon where the city's map puts it on the zone's: an arrow keeps off both.
    local x, y = across(59) / 100, down(36) / 100
    local city = { zone = 101, pixels = 28, rect = { x - 0.02, x + 0.02, y - 0.02, y + 0.02 } }
    local capital = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39),
        road = function(row) return row == 36 end }), nil, nil, { cities = { [999] = city } })
    ok(apart(capital[101][1], { across(59), down(36) }) >= (22 + 28) / 2,
        "crossings: West's arrow clear of a capital's icon")
    city.rect, city.points = { x - 0.1, x + 0.1, y - 0.3, y + 0.1 }, { { 50, 75, 24 } }
    local inCity = Crossings.Find(tables, world({ area = halves, ground = wall(24, 39),
        road = function(row) return row == 36 end }), nil, nil, { cities = { [999] = city } })
    ok(apart(inCity[101][1], { across(59), down(36) }) >= (22 + 24) / 2,
        "crossings: and clear of a city's dungeon shown on the zone's map")
end

-- A road whose paint stops at the wall and starts again beyond it (a gate): it's joined up,
-- and crosses there, though the wall is whole.
do
    local byMap = Crossings.Find(tables, world({ area = halves, ground = wall(),
        road = function(row, col) return row == 20 and (col < 60 or col > 67) end }))
    local west = arrow(byMap, 101, 102)
    ok(west and west.road, "crossings: a road through a gate crosses the wall")
    near(west and west[2], down(20), "crossings: at the gate", 0.1)
    ok(arrow(byMap, 102, 101), "crossings: and the gate has its arrow on the far side")
end

-- A corner where three zones meet: East is north of chunk row 9 on the east tile and South the
-- rest of it. A road runs east through West, clips three cells of East's corner, turns south,
-- and runs on east through South. It leads from West into South, not into East, and both ends
-- of it have their arrow.
do
    local byMap = Crossings.Find(tables, world({
        area = function(chunkRow, chunkCol)
            return chunkCol < 16 and 3 or (chunkRow < 9 and 2 or 6)
        end,
        ground = wall(),
        road = function(row, col)
            return (row == 34 and col >= 20 and col <= 66) or (col == 66 and row >= 34 and row <= 38)
                or (row == 38 and col >= 66 and col <= 110)
        end,
    }))
    local toSouth = arrow(byMap, 101, 103)
    ok(toSouth and toSouth.road, "crossings: the road out of West leads to South")
    eq(arrow(byMap, 101, 102), nil, "crossings: not to East, whose corner it only clips")
    eq(#(byMap[101] or {}), 1, "crossings: and West has that one arrow")
    near(toSouth and toSouth[2], down(34), "crossings: West's arrow on its road", 0.1)
    ok(arrow(byMap, 103, 101), "crossings: South has the arrow back to West")
    eq(arrow(byMap, 102, 101), nil, "crossings: East has none to West")
end

-- A tunnel: one building over the whole wall, with a hole cut in the ground under it on each
-- side. And a cave: the same building with its one hole in West only.
do
    local box = ("900 1 %d %d %d %d 0 20\n"):format(32 * 64 + 28, 32 * 64 + 54, 32 * 64 + 36, 32 * 64 + 74)
    local function holes(both)
        return function(row, col)
            if row == 32 and (col == 58 or (both and col == 70)) then
                return "0 10 10 1 0"
            end
            return wall()(row, col)
        end
    end
    local byMap = Crossings.Find(tables, world({ area = halves, ground = holes(true), objects = box }))
    local west, east = arrow(byMap, 101, 102), arrow(byMap, 102, 101)
    ok(west and west.tunnel, "crossings: a tunnel out of West")
    ok(east and east.tunnel, "crossings: and out of East")
    near(west and west[1], across(58), "crossings: at West's mouth", 0.1)
    near(east and east[1], across(70), "crossings: at East's mouth", 0.1)
    local cave = Crossings.Find(tables, world({ area = halves, ground = holes(false), objects = box }))
    eq(next(cave), nil, "crossings: a cave with one mouth is no tunnel")
end

-- A gap in the wall that's steep but walkable. Level with the ground either side it's a ramp;
-- thirty yards above it, a climb over a ridge, and rough.
do
    local function gap(height)
        return function(row, col)
            if (col == 63 or col == 64) and row >= 30 and row <= 33 then
                return height .. " 90 90 0 0"
            end
            return wall()(row, col)
        end
    end
    local ramp = Crossings.Find(tables, world({ area = halves, ground = gap(0) }))
    ok(arrow(ramp, 101, 102) and not arrow(ramp, 101, 102).rough, "crossings: a ramp isn't rough")
    local ridge = Crossings.Find(tables, world({ area = halves, ground = gap(300) }))
    ok(arrow(ridge, 101, 102) and arrow(ridge, 101, 102).rough, "crossings: a way over a ridge is")
    ok(arrow(ridge, 102, 101) and arrow(ridge, 102, 101).rough, "crossings: from both sides")

    -- The same ridge with a road that runs up to it through West and stops ten cells short:
    -- the road says it's a way, and West's arrow sits on the road.
    local led = Crossings.Find(tables, world({ area = halves, ground = gap(300),
        road = function(row, col) return row == 31 and col >= 10 and col <= 53 end }))
    local west = arrow(led, 101, 102)
    ok(west and not west.rough, "crossings: a road that leads up to it makes it a way")
    near(west and west[2], down(31), "crossings: its arrow on the road", 0.1)
    ok(arrow(led, 102, 101) and not arrow(led, 102, 101).rough, "crossings: on the far side too")
end

-- The build's text: a rough way's entry has 1 for its fifth field.
do
    local text = Crossings.Build(tables, "1.0.0.1", "test", nil, nil, world({ area = halves,
        ground = function(row, col)
            if (col == 63 or col == 64) and row >= 30 and row <= 33 then
                return "300 90 90 0 0"
            end
            return wall()(row, col)
        end }))
    ok(text:find("%[101%] = { %-%- West", 1) ~= nil, "crossings: the file lists West's map")
    ok(text:find(", 102, 270, 1 }", 1, true) ~= nil, "crossings: a rough way is marked in the file")
end
