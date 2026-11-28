-- Writes the addon's data files that come from the client's database tables, as wago.tools
-- publishes them for a build of Forever (product wowf). Lua 5.1 and curl, from the repo root:
--
--   lua5.1 tools/datagen/generate.lua [build]   every generated file, for build (default: latest)
--   lua5.1 tools/datagen/generate.lua [build] --terrain   the same, and the files worked out from
--                                               the continents' map files (Zone Crossings)
--   lua5.1 tools/datagen/generate.lua --latest  print the latest wowf build
--   lua5.1 tools/datagen/generate.lua --paths   print the files it writes
--   lua5.1 tools/datagen/generate.lua --self-test  run the CSV reader's own checks
--
-- .github/workflows/table-data.yml runs it daily and opens a pull request for a new build.
--
-- Tables are saved under tools/datagen/cache/<build>/ (not committed), so a rerun downloads
-- nothing. The build the files came from is written to tools/datagen/BUILD. Output is sorted and
-- formatted the same every time: the same build gives the same bytes.
--
-- A generator with `terrain = true` reads the continents' map files, not tables: some 3,900
-- files (each tile's root ADT, and the tex0 and obj0 of each tile near a border) fetched one at
-- a time from wago.tools, about four hours the first time, and wowdev's listfile for the
-- textures' names. So it runs only with --terrain, and otherwise its file is left as it is
-- (its header names the build it came from). What it reads of each map tile is cached as text
-- under cache/<build>/terrain/.
local dir = (arg and arg[0] or ""):match("^(.*)[/\\][^/\\]*$") or "."
package.path = dir .. "/?.lua;" .. package.path

local CSV = require("csv")

local SCRIPT = "tools/datagen/generate.lua"
local ROOT = dir .. "/../.."
local CACHE = dir .. "/cache"
local BUILD_FILE = dir .. "/BUILD"
local PRODUCT = "wowf"
-- The Classic a generator compares Forever with (its `classic` tables): the last Classic Era
-- build before Season of Discovery (wago.tools' build list, read 2026-11-19). Fixed, so the
-- output only changes with the Forever build.
local CLASSIC_BUILD = "1.14.4.51829"
local AGENT = "Mozilla/5.0 (compatible; db2-table-fetch/1.0)"
local WINDOWS = package.config:sub(1, 1) == "\\"

-- What it writes. Each takes the tables it lists (as CSV text by name) and returns the file.
local GENERATORS = require("generators")

local function fail(message)
    io.stderr:write("datagen: ", message, "\n")
    os.exit(1)
end

local function isBuild(text)
    return type(text) == "string" and text:match("^%d+%.%d+%.%d+%.%d+$") ~= nil
end

local function readFile(path)
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local text = file:read("*a")
    file:close()
    return text
end

local function writeFile(path, text)
    local file, err = io.open(path, "wb")
    if not file then
        fail("can't write " .. path .. ": " .. tostring(err))
    end
    file:write(text)
    file:close()
end

local function makeDir(path)
    if WINDOWS then
        os.execute('mkdir "' .. path:gsub("/", "\\") .. '" 2>nul')
    else
        os.execute("mkdir -p '" .. path .. "'")
    end
end

-- Runs curl; the URL is built from checked parts only (a table name and a build number).
local function curl(url, path)
    local command = ('curl -fsSL --retry 2 --max-time 120 -A "%s" -o "%s" "%s"'):format(AGENT, path, url)
    local status = os.execute(command)
    return status == 0 or status == true
end

local function latestBuild()
    local url = "https://wago.tools/api/builds/" .. PRODUCT .. "/latest"
    local pipe = io.popen(('curl -fsSL --retry 2 --max-time 60 -A "%s" "%s"'):format(AGENT, url))
    local body = pipe and pipe:read("*a") or ""
    if pipe then
        pipe:close()
    end
    local product = body:match('"product"%s*:%s*"([^"]*)"')
    local version = body:match('"version"%s*:%s*"([^"]*)"')
    if product ~= PRODUCT or not isBuild(version) then
        return nil
    end
    return version
end

-- The languages the addon has text in: enUS, then each other folder the TOC loads from Locales/.
local function languages()
    local list, seen = { "enUS" }, { enUS = true }
    for line in (readFile(ROOT .. "/ForeverPlusPlus/ForeverPlusPlus.toc") or ""):gmatch("[^\r\n]+") do
        local code = line:match("^Locales[/\\](%a%a%u%u)[/\\]")
        if code and not seen[code] then
            seen[code] = true
            list[#list + 1] = code
        end
    end
    return list
end

-- A table's CSV for a build, from the cache or else downloaded into it. With `locale` it's the
-- table in that language (a generator's `localized` tables); without, the site's default, enUS.
local function getTable(name, build, locale)
    if not name:match("^%w+$") or (locale and not locale:match("^%a%a%u%u$")) then
        fail("bad table name " .. name)
    end
    local folder = CACHE .. "/" .. build
    local path = folder .. "/" .. name .. (locale and "." .. locale or "") .. ".csv"
    local text = readFile(path)
    if text then
        return text
    end
    makeDir(folder)
    local url = ("https://wago.tools/db2/%s/csv?build=%s"):format(name, build)
        .. (locale and "&locale=" .. locale or "")
    io.stderr:write("datagen: downloading ", name, " for ", build, "\n")
    local part = path .. ".part"
    if not curl(url, part) then
        os.remove(part)
        fail("couldn't download " .. url)
    end
    text = readFile(part)
    if not text or not text:match("^[^\n]*,") then
        os.remove(part)
        fail(url .. " didn't return a CSV table")
    end
    os.remove(path)
    os.rename(part, path)
    return text
end

-- The client's files by file ID, through wago.tools' CASC API, for a `terrain` generator: Get
-- gives a file's bytes (cached), Tile a map tile as terrain.lua's text (only the text cached).
-- wago.tools turns away quick requests (429), which curl waits out and retries.
local function filesFor(build)
    local Terrain = require("terrain")
    local folder = CACHE .. "/" .. build .. "/terrain"
    makeDir(folder)
    local function fetch(id, path)
        local url = ("https://wago.tools/api/casc/%d?version=%s"):format(id, build)
        -- --retry-all-errors: a long run meets the odd dropped connection too, not just 429s.
        local command = ('curl -fsSL --retry 20 --retry-delay 3 --retry-all-errors --max-time 120 -A "%s" -o "%s" "%s"')
            :format(AGENT, path, url)
        local status = os.execute(command)
        if not (status == 0 or status == true) then
            fail("couldn't download file " .. id .. " from " .. url)
        end
    end
    local files = {}
    function files.Get(id)
        local path = folder .. "/" .. id .. ".bin"
        local bytes = readFile(path)
        if not bytes then
            fetch(id, path .. ".part")
            os.rename(path .. ".part", path)
            bytes = readFile(path) or fail("file " .. id .. " is empty")
        end
        return bytes
    end
    -- One of a tile's files as text, cached under `suffix`: fetched, read by `extract`, and
    -- only the text kept.
    local fetched = 0
    local function tileText(map, y, x, id, suffix, what, extract)
        local path = ("%s/%d_%d_%d%s.txt"):format(folder, map, y, x, suffix)
        local text = readFile(path)
        if text then
            return text
        end
        local part = path .. ".adt"
        fetch(id, part)
        text = extract(readFile(part) or fail(what .. " " .. id .. " is empty"))
        os.remove(part)
        writeFile(path, text)
        fetched = fetched + 1
        if fetched % 100 == 0 then
            io.stderr:write("datagen: ", fetched, " map tile files read\n")
        end
        return text
    end
    function files.Tile(map, y, x, id)
        return tileText(map, y, x, id, "", "map tile", Terrain.Extract)
    end
    -- A tile's ground textures (Terrain.Textures), from its tex0 file.
    function files.Ground(map, y, x, id, big)
        return tileText(map, y, x, id, ".tex", "tex0", function(bytes)
            return Terrain.Textures(bytes, big)
        end)
    end
    -- Where a tile's textures lie in ribbons (Terrain.Ribbons), from Ground's text: a minute's
    -- work for the lot, so cached too. A change to Terrain.RIBBON needs these files deleted.
    function files.Ribbons(map, y, x, id, big)
        local path = ("%s/%d_%d_%d.rib.txt"):format(folder, map, y, x)
        local text = readFile(path)
        if not text then
            text = Terrain.Ribbons(files.Ground(map, y, x, id, big))
            writeFile(path, text)
        end
        return text
    end
    -- The buildings on a tile (Terrain.Objects), from its obj0 file.
    function files.Objects(map, y, x, id)
        return tileText(map, y, x, id, ".obj", "obj0", Terrain.Objects)
    end
    -- The ground textures' file names, "fileID;path" a line: the client's files carry no names,
    -- so they come from wowdev's verified listfile (names checked against the client's own
    -- hashes). Only the tileset lines are kept, under cache/.
    function files.Textures()
        local path = CACHE .. "/tilesets.csv"
        local text = readFile(path)
        if text then
            return text
        end
        local part = CACHE .. "/verified-listfile.csv.part"
        local url = "https://github.com/wowdev/wow-listfile/releases/latest/download/verified-listfile.csv"
        local status = os.execute(('curl -fsSL --retry 2 --max-time 900 -A "%s" -o "%s" "%s"')
            :format(AGENT, part, url))
        if not (status == 0 or status == true) then
            os.remove(part)
            fail("couldn't download " .. url)
        end
        local lines = {}
        for line in io.lines(part) do
            if line:find("^%d+;tileset/") then
                lines[#lines + 1] = line
            end
        end
        os.remove(part)
        if #lines == 0 then
            fail(url .. " had no ground textures")
        end
        text = table.concat(lines, "\n") .. "\n"
        writeFile(path, text)
        return text
    end
    return files
end

local withTerrain = false
for i = #arg, 1, -1 do
    if arg[i] == "--terrain" then
        withTerrain = true
        table.remove(arg, i)
    end
end

local command = arg[1]
if command == "--latest" then
    local build = latestBuild()
    if not build then
        fail("couldn't read the latest " .. PRODUCT .. " build from wago.tools")
    end
    print(build)
    os.exit(0)
elseif command == "--paths" then
    for _, generator in ipairs(GENERATORS) do
        print(generator.path)
    end
    print("tools/datagen/BUILD")
    os.exit(0)
elseif command == "--self-test" then
    print(("datagen: %d CSV checks passed"):format(CSV.SelfTest()))
    os.exit(0)
end

local build = command
if build == nil then
    build = latestBuild()
    if not build then
        fail("couldn't read the latest " .. PRODUCT .. " build from wago.tools; give one")
    end
elseif not isBuild(build) then
    fail("a build looks like 1.60.1.70888, not " .. tostring(build))
end

local tables = { languages = languages() }
local running = {}
for _, generator in ipairs(GENERATORS) do
    if generator.terrain and not withTerrain then
        print("datagen: kept " .. generator.path .. " (it reads the map files: run with --terrain)")
    else
        running[#running + 1] = generator
    end
end
GENERATORS = running
local files = withTerrain and filesFor(build) or nil
for _, generator in ipairs(GENERATORS) do
    for _, name in ipairs(generator.tables) do
        tables[name] = tables[name] or getTable(name, build)
    end
    for _, name in ipairs(generator.localized or {}) do
        for _, code in ipairs(tables.languages) do
            local key = code .. "." .. name
            tables[key] = tables[key] or getTable(name, build, code)
        end
    end
    for _, name in ipairs(generator.classic or {}) do
        local key = "Classic." .. name
        tables[key] = tables[key] or getTable(name, CLASSIC_BUILD)
    end
end
-- Every file is made before any is written, so a failure leaves the tree as it was.
local texts = {}
for i, generator in ipairs(GENERATORS) do
    local ok, text = pcall(generator.Build, tables, build, SCRIPT, ROOT, CLASSIC_BUILD, files)
    if not ok then
        fail(generator.path .. ": " .. tostring(text))
    end
    if text:find("[\128-\255]") then
        fail(generator.path .. ": output isn't ASCII")
    end
    texts[i] = text
end
for i, generator in ipairs(GENERATORS) do
    writeFile(ROOT .. "/" .. generator.path, texts[i])
    print("datagen: wrote " .. generator.path)
end
writeFile(BUILD_FILE, build .. "\n")
print("datagen: build " .. build)
