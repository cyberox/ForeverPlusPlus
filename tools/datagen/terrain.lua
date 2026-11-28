-- The ground of a continent, read from the client's own map files: a WDT (which of the 64 by 64
-- tiles a continent has, and the file of each) and each tile's root ADT (its 16 by 16 chunks,
-- each with the area it's in, its heights, its holes, and its water). Not a table, so not in
-- wago.tools' CSVs: the files come from its CASC file API by file ID. Lua 5.1 has no string.unpack,
-- so the binary is read byte by byte.
--
-- Each chunk is 100/3 yards across. A chunk's 9 by 9 outer heights (and the 8 by 8 between them)
-- are read into a 4 by 4 grid of cells, each 25/3 yards across. A cell keeps its middle height,
-- how steep it is to cross east-west and north-south (rise over run along the gentlest of the
-- three lines of heights across it that way), whether it's a hole (cut away for a building or
-- cave, which stands there instead), and how deep the water over it is.
--
-- Extract(adt) gives a tile as text, a line per chunk, which zonecrossings.lua reads with Read.
-- The text, not the ADT, is what's cached: 1/30 the size.
local M = {}

local byte, sub, ldexp, floor, max, abs = string.byte, string.sub, math.ldexp, math.floor,
    math.max, math.abs

-- Yards across a tile, a chunk, a cell, and between two of a chunk's outer heights.
M.TILE = 1600 / 3
M.CHUNK = M.TILE / 16
M.CELL = M.CHUNK / 4
local STEP = M.CHUNK / 8

local function u8(s, i)
    return byte(s, i)
end

local function u16(s, i)
    local a, b = byte(s, i, i + 1)
    return a + b * 256
end

local function u32(s, i)
    local a, b, c, d = byte(s, i, i + 3)
    return a + b * 256 + c * 65536 + d * 16777216
end

-- An IEEE 754 single, little-endian.
local function f32(s, i)
    local a, b, c, d = byte(s, i, i + 3)
    local sign = d >= 128 and -1 or 1
    local exponent = (d % 128) * 2 + floor(c / 128)
    local mantissa = (c % 128) * 65536 + b * 256 + a
    if exponent == 0 then
        return sign * ldexp(mantissa, -149)
    elseif exponent == 255 then
        return mantissa == 0 and sign * math.huge or 0 -- NaN is no height; 0 will do
    end
    return sign * ldexp(1 + mantissa / 8388608, exponent - 127)
end
M.f32, M.u32 = f32, u32

-- The chunks of a file, from byte `from` (1-based) to `to`: fn(magic, dataStart, size) for each.
-- The magic is stored reversed ("REVM" for MVER).
local function chunks(s, from, to, fn)
    local at = from
    while at + 7 <= to do
        local magic = sub(s, at, at + 3):reverse()
        local size = u32(s, at + 4)
        fn(magic, at + 8, size)
        at = at + 8 + size
    end
end
M.chunks = chunks

-- A WDT's tiles: { y, x, fileID } for each the continent has, from its MAID chunk (the first of
-- the eight file IDs each tile has is its root ADT). y and x are the tile's row and column.
function M.Tiles(wdt)
    local tiles
    chunks(wdt, 1, #wdt, function(magic, at)
        if magic == "MAID" then
            tiles = {}
            for i = 0, 4095 do
                local file = u32(wdt, at + i * 32)
                if file ~= 0 then
                    tiles[#tiles + 1] = { floor(i / 64), i % 64, file }
                end
            end
        end
    end)
    if not tiles then
        error("WDT has no MAID chunk")
    end
    return tiles
end

-- The water over each cell of each chunk, from the tile's MH2O chunk: water[chunk][cell] is the
-- surface's height, for the cells any water covers. The highest layer's top is used: a cell is
-- 1/16 of a chunk, and water is flat or near it across that.
local function readWater(s, at)
    local water = {}
    for index = 0, 255 do
        local header = at + index * 12
        local first, layers = u32(s, header), u32(s, header + 4)
        for layer = 0, layers - 1 do
            local inst = at + first + layer * 24
            local top = f32(s, inst + 8)
            local x0, y0, width, height = u8(s, inst + 12), u8(s, inst + 13), u8(s, inst + 14),
                u8(s, inst + 15)
            local bitmap = u32(s, inst + 16)
            -- The water's 8 by 8 sub-cells (a chunk's), into our 4 by 4 cells.
            for row = 0, height - 1 do
                for col = 0, width - 1 do
                    local bit = row * width + col
                    local has = true
                    if bitmap ~= 0 then
                        local b = u8(s, at + bitmap + floor(bit / 8))
                        has = floor(b / 2 ^ (bit % 8)) % 2 == 1
                    end
                    if has then
                        local cell = floor((y0 + row) / 2) * 4 + floor((x0 + col) / 2) + 1
                        local list = water[index + 1] or {}
                        water[index + 1] = list
                        list[cell] = max(list[cell] or -math.huge, top)
                    end
                end
            end
        end
    end
    return water
end

-- A tile as text: a line per chunk, "ix iy area x y" then 16 cells "height east south hole
-- depth" (height in tenths of a yard, steepness east-west and north-south as rise over run in
-- hundredths, hole 0 or 1, depth of water in tenths, 0 for none). x and y are the world position
-- of the chunk's north-west corner.
function M.Extract(adt)
    local water = {}
    local lines = {}
    chunks(adt, 1, #adt, function(magic, at, size)
        if magic == "MH2O" then
            water = readWater(adt, at)
        elseif magic == "MCNK" then
            local flags, ix, iy = u32(adt, at), u32(adt, at + 4), u32(adt, at + 8)
            local area = u32(adt, at + 0x34)
            -- Holes: with flag 0x10000 (every chunk on wowf), 8 bytes at 0x14, a row of the
            -- chunk's 8 by 8 squares to a byte, a square to a bit, lowest first; else the old
            -- 4 by 4 bits at 0x3C, a bit to one of our cells.
            local hiRes = floor(flags / 65536) % 2 == 1
            local holes = hiRes and 0 or u16(adt, at + 0x3C)
            local holeRows = {}
            if hiRes then
                for r = 0, 7 do
                    holeRows[r] = u8(adt, at + 0x14 + r)
                end
            end
            local wx, wy, wz = f32(adt, at + 0x68), f32(adt, at + 0x6C), f32(adt, at + 0x70)
            local heights
            chunks(adt, at + 0x80, at + size - 1, function(sub, subAt)
                if sub == "MCVT" then
                    heights = {}
                    for i = 0, 144 do
                        heights[i + 1] = wz + f32(adt, subAt + i * 4)
                    end
                end
            end)
            if not heights then
                return
            end
            -- Outer height at row r, column c (0 to 8), and inner (0 to 7): rows of 9 and 8 by
            -- turns, 17 in all.
            local function outer(r, c)
                return heights[r * 17 + c + 1]
            end
            local function inner(r, c)
                return heights[r * 17 + 9 + c + 1]
            end
            local cells = {}
            local wet = water[iy * 16 + ix + 1]
            for cy = 0, 3 do
                for cx = 0, 3 do
                    -- The cell's 3 by 3 of the chunk's outer heights. Across it east to west
                    -- (and north to south) there are three lines of heights; the gentlest
                    -- line's steepest step is how steep the cell is to cross that way. A road
                    -- along a canyon is gentle along it however steep the sides.
                    local r0, c0 = cy * 2, cx * 2
                    local east, south = math.huge, math.huge
                    for k = 0, 2 do
                        local alongRow = max(abs(outer(r0 + k, c0) - outer(r0 + k, c0 + 1)),
                            abs(outer(r0 + k, c0 + 1) - outer(r0 + k, c0 + 2)))
                        local alongCol = max(abs(outer(r0, c0 + k) - outer(r0 + 1, c0 + k)),
                            abs(outer(r0 + 1, c0 + k) - outer(r0 + 2, c0 + k)))
                        east, south = math.min(east, alongRow), math.min(south, alongCol)
                    end
                    east, south = east / STEP, south / STEP
                    local sum = 0
                    for dy = 0, 1 do
                        for dx = 0, 1 do
                            sum = sum + inner(r0 + dy, c0 + dx)
                        end
                    end
                    local h = sum / 4
                    local cell = cy * 4 + cx
                    local hole = floor(holes / 2 ^ cell) % 2
                    if hiRes then
                        -- Any of the cell's 2 by 2 squares cut away.
                        for r = r0, r0 + 1 do
                            local bits = floor(holeRows[r] / 2 ^ c0) % 4
                            if bits ~= 0 then
                                hole = 1
                            end
                        end
                    end
                    local depth = 0
                    local top = wet and wet[cell + 1]
                    if top and top > h then
                        depth = floor((top - h) * 10 + 0.5)
                    end
                    cells[#cells + 1] = ("%d %d %d %d %d"):format(floor(h * 10 + 0.5),
                        math.min(floor(east * 100 + 0.5), 9999),
                        math.min(floor(south * 100 + 0.5), 9999), hole, depth)
                end
            end
            lines[#lines + 1] = ("%d %d %d %.2f %.2f %s"):format(ix, iy, area, wx, wy,
                table.concat(cells, " "))
        end
    end)
    return table.concat(lines, "\n") .. "\n"
end

-- A tile's text back: a list of chunks { ix, iy, area, x, y, cells = { { h, east, south, hole,
-- depth } x16 } }, heights in yards, steepness as rise over run, depth in yards.
function M.Read(text)
    local list = {}
    for line in text:gmatch("[^\n]+") do
        local n = {}
        for v in line:gmatch("%S+") do
            n[#n + 1] = tonumber(v)
        end
        local cells = {}
        for i = 0, 15 do
            local b = 6 + i * 5
            cells[i + 1] = { n[b] / 10, n[b + 1] / 100, n[b + 2] / 100, n[b + 3], n[b + 4] / 10 }
        end
        list[#list + 1] = { ix = n[1], iy = n[2], area = n[3], x = n[4], y = n[5], cells = cells }
    end
    return list
end

return M
