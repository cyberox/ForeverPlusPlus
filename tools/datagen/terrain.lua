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

-- A WDT's tiles: { y, x, fileID, tex0ID } for each the continent has, from its MAID chunk (of
-- the eight file IDs each tile has, the first is its root ADT and the fourth its tex0, the
-- ground's textures). y and x are the tile's row and column. Also whether the alpha maps are
-- 8-bit (MPHD flag 0x4 or 0x80).
function M.Tiles(wdt)
    local tiles, big
    chunks(wdt, 1, #wdt, function(magic, at)
        if magic == "MPHD" then
            local flags = u32(wdt, at)
            big = floor(flags / 4) % 2 == 1 or floor(flags / 128) % 2 == 1
        elseif magic == "MAID" then
            tiles = {}
            for i = 0, 4095 do
                local file = u32(wdt, at + i * 32)
                if file ~= 0 then
                    tiles[#tiles + 1] = { floor(i / 64), i % 64, file, u32(wdt, at + i * 32 + 12) }
                end
            end
        end
    end)
    tiles.big = big or false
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

-- A layer's 64 by 64 alpha map from a tex0 ADT's MCAL, as 4096 values 0 to 255: compressed
-- (MCLY flag 0x200: runs of a byte repeated or bytes copied), 8-bit (the WDT's MPHD flag 0x4 or
-- 0x80, every wowf continent's), or 4-bit, two to a byte.
local function readAlpha(s, at, compressed, big)
    local out = {}
    if compressed then
        local n = 0
        while n < 4096 do
            local b = u8(s, at)
            at = at + 1
            local count = b % 128
            if b >= 128 then
                local v = u8(s, at)
                at = at + 1
                for _ = 1, count do
                    n = n + 1
                    out[n] = v
                end
            else
                for k = 0, count - 1 do
                    out[n + 1 + k] = u8(s, at + k)
                end
                n, at = n + count, at + count
            end
            if count == 0 then
                break
            end
        end
    elseif big then
        for i = 1, 4096 do
            out[i] = u8(s, at + i - 1)
        end
    else
        for i = 0, 2047 do
            local b = u8(s, at + i)
            out[i * 2 + 1], out[i * 2 + 2] = (b % 16) * 17, floor(b / 16) * 17
        end
    end
    return out
end

-- How much of each cell is road, from a tile's tex0 ADT: its MDID chunk lists the ground
-- textures by file ID, each MCNK's MCLY its layers (texture, flags, alpha map offset) and MCAL
-- their alpha maps; a layer is painted over the ones below it. `isRoad(fileID)` says which
-- textures are road. As text: a line per chunk with any road, "index" (iy * 16 + ix) then 16
-- cells' road share in tenths. `big` is the WDT's 8-bit alpha flag.
function M.Roads(tex0, isRoad, big)
    local textures, lines, index = {}, {}, 0
    chunks(tex0, 1, #tex0, function(magic, at, size)
        if magic == "MDID" then
            for i = 0, size / 4 - 1 do
                textures[i] = u32(tex0, at + i * 4)
            end
        elseif magic == "MCNK" then
            local layers, alphaAt = {}, nil
            chunks(tex0, at, at + size - 1, function(sub, subAt, subSize)
                if sub == "MCLY" then
                    for l = 0, subSize / 16 - 1 do
                        local b = subAt + l * 16
                        layers[#layers + 1] = { road = isRoad(textures[u32(tex0, b)]) == true,
                            flags = u32(tex0, b + 4), offset = u32(tex0, b + 8) }
                    end
                elseif sub == "MCAL" then
                    alphaAt = subAt
                end
            end)
            local any = false
            for _, layer in ipairs(layers) do
                any = any or layer.road
            end
            if any then
                local alphas = {}
                for l = 2, #layers do
                    local layer = layers[l]
                    if alphaAt and floor(layer.flags / 256) % 2 == 1 then
                        alphas[l] = readAlpha(tex0, alphaAt + layer.offset,
                            floor(layer.flags / 512) % 2 == 1, big)
                    end
                end
                local shares = {}
                for cy = 0, 3 do
                    for cx = 0, 3 do
                        -- Every other pixel of the cell's 16 by 16 is plenty.
                        local road, n = 0, 0
                        for py = cy * 16, cy * 16 + 15, 2 do
                            for px = cx * 16, cx * 16 + 15, 2 do
                                local p = py * 64 + px + 1
                                local left, share = 1, 0
                                for l = #layers, 1, -1 do
                                    local a = l == 1 and 1 or (alphas[l] and alphas[l][p] or 0) / 255
                                    if layers[l].road then
                                        share = share + left * a
                                    end
                                    left = left * (1 - a)
                                end
                                road, n = road + share, n + 1
                            end
                        end
                        shares[#shares + 1] = floor(road / n * 10 + 0.5)
                    end
                end
                lines[#lines + 1] = index .. " " .. table.concat(shares, " ")
            end
            index = index + 1
        end
    end)
    return table.concat(lines, "\n") .. "\n"
end

-- Roads' text back: road[chunk index][cell 1 to 16] as a share 0 to 1, for chunks with any.
function M.ReadRoads(text)
    local roads = {}
    for line in text:gmatch("[^\n]+") do
        local n = {}
        for v in line:gmatch("%S+") do
            n[#n + 1] = tonumber(v)
        end
        local cells = {}
        for i = 1, 16 do
            cells[i] = n[i + 1] / 10
        end
        roads[n[1]] = cells
    end
    return roads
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
