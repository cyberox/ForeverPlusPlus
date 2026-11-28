-- Zone Crossings: the generated arrows' shape, and the generator itself (tools/datagen's
-- terrain.lua, which reads the map files, and zonecrossings.lua, which finds the ways) on a
-- made-up continent whose one way through is known.
local T = ...
local ns, eq, near, ok = T.ns, T.eq, T.near, T.ok

-- The shipped data: { x, y, map it leads to, angle } on each zone map.
T.load("Lib/Generated/ZoneCrossings")
local data = ns.TableData.zoneCrossings
ok(type(data) == "table" and next(data) ~= nil, "zonecrossings: data loaded")
local bad, count = 0, 0
for mapID, list in pairs(data) do
    for _, c in ipairs(list) do
        count = count + 1
        if #c ~= 4 or c[1] < 0 or c[1] > 100 or c[2] < 0 or c[2] > 100 or c[3] == mapID
            or c[4] ~= math.floor(c[4]) or c[4] < 0 or c[4] >= 360 then
            bad = bad + 1
        end
    end
end
ok(count > 0, "zonecrossings: has arrows")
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
    maid[#maid + 1] = u32(id) .. string.rep("\0", 8) .. u32(id == 0 and 0 or id + 100)
        .. string.rep("\0", 16)
end
local wdt = chunk("MVER", u32(18)) .. chunk("MPHD", u32(0x80) .. string.rep("\0", 28))
    .. chunk("MAID", table.concat(maid))
local tiles = Terrain.Tiles(wdt)
eq(#tiles, 2, "terrain: WDT tiles")
eq(tiles[1][1], 32, "terrain: tile row")
eq(tiles[2][2], 33, "terrain: tile column")
eq(tiles[2][3], 778, "terrain: tile file")
eq(tiles[2][4], 878, "terrain: tile's tex0 file")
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
    local roads = Terrain.ReadRoads(Terrain.Roads(tex0, function(id) return id == 12 end, true))
    ok(roads[0] ~= nil, "terrain: a chunk with road")
    eq(roads[0][1], 1, "terrain: road over the north half")
    eq(roads[0][16], 0, "terrain: none over the south half")
    local none = Terrain.ReadRoads(Terrain.Roads(tex0, function() return false end, true))
    eq(next(none), nil, "terrain: no road textures, no road")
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

-- A continent of two tiles side by side: zone West on the west tile, zone East on the east.
-- A wall of steep ground runs down the border, but for a gap 16 cells (133 yards) wide in the
-- middle. One way through, at the gap, pointing east from West and west from East.
local function tileText(tx, area)
    local lines = {}
    for iy = 0, 15 do
        for ix = 0, 15 do
            local cells = {}
            for cy = 0, 3 do
                for cx = 0, 3 do
                    local col = tx * 64 + ix * 4 + cx -- the cell's column on the continent
                    local row = 32 * 64 + iy * 4 + cy
                    local wall = (col == 32 * 64 + 63 or col == 33 * 64)
                        and not (row >= 32 * 64 + 24 and row < 32 * 64 + 40)
                    cells[#cells + 1] = wall and "0 300 300 0 0" or "0 10 10 0 0"
                end
            end
            lines[#lines + 1] = ("%d %d %d 0 0 %s"):format(ix, iy, area, table.concat(cells, " "))
        end
    end
    return table.concat(lines, "\n") .. "\n"
end

local tables = {
    UiMap = "ID,Name_lang,Type,System\n101,West,3,0\n102,East,3,0\n",
    UiMapAssignment = "UiMapID,MapID,AreaID,Region_0,Region_1,Region_3,Region_4,OrderIndex\n"
        .. "101,5000,1,-533.3333,-1066.6667,0,0,0\n"
        .. "102,5000,2,-533.3333,-1066.6667,0,0,0\n",
    AreaTable = "ID,ParentAreaID,ZoneName,AreaName_lang\n1,0,West,West\n2,0,East,East\n"
        .. "3,1,WestWood,West Wood\n4,1,Pass,The Pass\n5,2,Pass,The Pass\n",
    Map = "ID,WdtFileDataID,MapName_lang\n5000,1,Testland\n",
}
local files = {
    Get = function()
        return wdt
    end,
    Tile = function(_, _, tx)
        return tileText(tx, tx == 32 and 3 or 2) -- West's ground is a sub-area of it
    end,
}
local byMap = Crossings.Find(tables, files)
eq(#(byMap[101] or {}), 1, "crossings: one way out of West")
eq(#(byMap[102] or {}), 1, "crossings: one way out of East")
local west, east = byMap[101][1], byMap[102][1]
eq(west[3], 102, "crossings: West's leads to East")
eq(east[3], 101, "crossings: East's leads to West")
-- The border is halfway across the two tiles' map; the gap is halfway down.
ok(west[1] < 50 and west[1] > 35, "crossings: West's arrow west of the border")
ok(east[1] > 50 and east[1] < 65, "crossings: East's arrow east of the border")
ok(west[2] > 35 and west[2] < 65, "crossings: at the gap")
ok(math.abs(west[4] - 270) <= 20, "crossings: West's points east")
ok(math.abs(east[4] - 90) <= 20, "crossings: East's points west")

-- With the border's whole chunk columns as steep as the wall, the gap is closed: no way at all.
local walled = {
    Get = files.Get,
    Tile = function(_, _, tx)
        local lines = {}
        for line in tileText(tx, tx == 32 and 3 or 2):gmatch("[^\n]+") do
            local ix = tonumber(line:match("^(%d+)"))
            if (tx == 32 and ix == 15) or (tx == 33 and ix == 0) then
                line = line:gsub("0 10 10 0 0", "0 300 300 0 0")
            end
            lines[#lines + 1] = line
        end
        return table.concat(lines, "\n") .. "\n"
    end,
}
local none = Crossings.Find(tables, walled)
eq(next(none), nil, "crossings: no way through a wall")

-- The same wall, but the chunks either side of it in row 8 are the two halves of one twin, The
-- Pass: an area the game files under both zones by one name. One way, through the wall there.
local tunnel = {
    Get = files.Get,
    Tile = function(map, y, tx)
        local lines = {}
        for line in walled.Tile(map, y, tx):gmatch("[^\n]+") do
            local ix, iy = line:match("^(%d+) (%d+)")
            ix, iy = tonumber(ix), tonumber(iy)
            if iy == 8 and ((tx == 32 and ix >= 14) or (tx == 33 and ix <= 1)) then
                line = line:gsub("^(%d+ %d+ )%d+", "%1" .. (tx == 32 and 4 or 5))
            end
            lines[#lines + 1] = line
        end
        return table.concat(lines, "\n") .. "\n"
    end,
}
local named = Crossings.Find(tables, tunnel)
eq(#(named[101] or {}), 1, "crossings: a way by the twin out of West")
eq(#(named[102] or {}), 1, "crossings: and out of East")
eq(named[101] and named[101][1].by, "The Pass", "crossings: named for the twin")
ok(named[101] and math.abs(named[101][1][4] - 270) <= 20, "crossings: through it, east")
ok(named[101] and math.abs(named[101][1][2] - 54.7) < 4, "crossings: at the twin's row")

-- The open gap again, with a road along row 36 of both tiles: the way takes the road, and the
-- arrows sit on it. Without road textures the same ground gives the gap's middle or anywhere.
local paved = {
    Get = files.Get,
    Tile = files.Tile,
    Textures = function()
        return "1;tileset/test/testroad.blp\n"
    end,
    Roads = function()
        local lines = {}
        for ix = 0, 15 do
            lines[#lines + 1] = (9 * 16 + ix) .. " 10 10 10 10 0 0 0 0 0 0 0 0 0 0 0 0"
        end
        return table.concat(lines, "\n") .. "\n"
    end,
}
local onRoad = Crossings.Find(tables, paved)
eq(#(onRoad[101] or {}), 1, "crossings: one way out of West on the road")
local roadY = (36 + 0.5) / 64 * 100
ok(onRoad[101] and math.abs(onRoad[101][1][2] - roadY) < 1, "crossings: West's arrow on the road")
ok(onRoad[102] and math.abs(onRoad[102][1][2] - roadY) < 1, "crossings: East's arrow on the road")
ok(onRoad[101] and onRoad[101][1].road, "crossings: marked as a road")
ok(onRoad[101] and math.abs(onRoad[101][1][4] - 270) <= 10, "crossings: along the road, east")
