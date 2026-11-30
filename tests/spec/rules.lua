-- Rules: the rules in AGENTS.md a machine can check exactly, over every file the addon loads.
-- Globals come from each file's bytecode (tests/lib/bytecode.lua), so `C_Item.GetItemInfo` and a
-- name in a comment never count. Each rule's exceptions are listed here, with why. ASCII and Lua
-- 5.1 syntax walk the folders as check.yml's own steps do, so a commit that passes here passes there.
local T = ...
local eq = T.eq

local Bytecode = assert(loadfile("tests/lib/bytecode.lua"))()

-- Classic globals the client doesn't have, from docs/forever-api.md ("Removed Classic globals").
-- UnitBuff and UnitDebuff went with UnitAura in Retail 11.0.
local REMOVED = {}
for name in ([[GetItemInfo GetItemInfoInstant GetSpellInfo UnitAura UnitBuff UnitDebuff
    GetContainerItemInfo IsAddOnLoaded GetAddOnMetadata SetDesaturation GetMouseFocus EasyMenu
    GetQuestLogTitle GetNumQuestLogEntries GetSpecialization GetSpecializationInfo GetTalentInfo
    GetTalentTabInfo GetNumTalentTabs GetActiveTalentGroup CombatLogGetCurrentEventInfo
    GetMerchantItemInfo GetItemStats]]):gmatch("%S+") do
    REMOVED[name] = true
end

-- Globals only some files may read: name -> file -> why.
local ONLY = {
    -- Never to detect Forever (an earlier build had Mainline's); probe for the API instead.
    WOW_PROJECT_ID = {
        ["ForeverPlusPlus/Modules/Interface/Tooltips.lua"] = "a friend's game against ours",
        ["ForeverPlusPlus/Lib/Players.lua"] = "a Battle.net friend's game against ours",
        ["ForeverPlusPlus/Modules/Tools/SelfTest.lua"] = "reports it",
    },
    -- Chat goes through ns.Print and module:Print.
    print = { ["ForeverPlusPlus/Core.lua"] = "ns.Print" },
    -- Modules ask ns.Instances.Here, which guards the answer.
    IsInInstance = {
        ["ForeverPlusPlus/Lib/Instances.lua"] = "Instances.Here",
        ["ForeverPlusPlus/Lib/Gathering.lua"] = "needs the first value alone, and whether it's hidden",
        ["ForeverPlusPlus/Modules/System/ErrorCatcher.lua"] = "prints the raw answer with an error",
        ["ForeverPlusPlus/Modules/Tools/SelfTest.lua"] = "reports it",
    },
}

-- What a file's first line of code must be, after comments.
local function firstCode(text)
    local inBlock
    for line in text:gmatch("([^\n]*)\n?") do
        line = line:gsub("\r$", "")
        if inBlock then
            if line:find(inBlock, 1, true) then
                inBlock = nil
            end
        else
            local level = line:match("^%s*%-%-%[(=*)%[")
            if level then
                local close = "]" .. level .. "]"
                if not line:find(close, 1, true) then
                    inBlock = close
                end
            elseif line:match("%S") and not line:match("^%s*%-%-") then
                return line
            end
        end
    end
end

local function headerOk(path, line)
    line = line and line:gsub("%s*%-%-.*$", "")
    return line == "local addonName, ns = ..." or line == "local _, ns = ..."
end

local paths = T.LuaFiles()
for _, path in ipairs(paths) do
    local text = T.Read(path) or ""
    local chunk = loadfile(path)
    local uses, strings = {}, {}
    if chunk then
        uses, strings = Bytecode.Globals(chunk)
    end

    local first = firstCode(text)
    eq(headerOk(path, first), true, "rules: " .. path .. " starts with its addon's ns (" .. tostring(first) .. ")")

    local removed, only = {}, {}
    for _, use in ipairs(uses) do
        if not use.write and REMOVED[use.name] then
            removed[#removed + 1] = ("%s (line %d)"):format(use.name, use.line)
        end
        if ONLY[use.name] and not ONLY[use.name][path] then
            only[#only + 1] = ("%s (line %d)"):format(use.name, use.line)
        end
    end
    table.sort(removed)
    table.sort(only)
    eq(table.concat(removed, ", "), "", "rules: " .. path .. " uses no removed Classic global")
    eq(table.concat(only, ", "), "", "rules: " .. path .. " reads no global kept to other files")
    -- It never fires for addons, and registering it only wastes a frame's time.
    eq(strings.COMBAT_LOG_EVENT_UNFILTERED, nil, "rules: " .. path .. " doesn't use COMBAT_LOG_EVENT_UNFILTERED")

    local tabs, trailing, number = {}, {}, 0
    for line in text:gmatch("([^\n]*)\n?") do
        number = number + 1
        if line:match("^ *\t") then
            tabs[#tabs + 1] = number
        end
        if line:match("[ \t]\r?$") then
            trailing[#trailing + 1] = number
        end
    end
    eq(table.concat(tabs, ", "), "", "rules: " .. path .. " indents with spaces, not tabs (lines)")
    eq(table.concat(trailing, ", "), "", "rules: " .. path .. " has no trailing spaces (lines)")
end
eq(#paths > 150, true, "rules: the scan finds the files (" .. #paths .. ")")

-- The lines of a text with a byte past ASCII in them.
local function nonAscii(text)
    local lines, number = {}, 0
    for line in text:gmatch("([^\n]*)\n?") do
        number = number + 1
        if line:find("[\128-\255]") then
            lines[#lines + 1] = number
        end
    end
    return table.concat(lines, ", ")
end

-- ASCII only, over check.yml's file set: every .lua and .toc file in the addon folder, the TOC's
-- or not, except another language's locale files (Locales/ruRU/, ...), which are UTF-8.
local ascii = {}
for _, pattern in ipairs({ "%.lua$", "%.toc$" }) do
    for _, path in ipairs(T.RepoFiles("ForeverPlusPlus", pattern)) do
        if path:find("^ForeverPlusPlus/Locales/enUS/") or not path:find("^ForeverPlusPlus/Locales/") then
            ascii[#ascii + 1] = path
        end
    end
end
for _, path in ipairs(ascii) do
    eq(nonAscii(T.Read(path) or ""), "", "rules: " .. path .. " is ASCII only (lines)")
end
eq(#ascii > 150, true, "rules: the ASCII scan finds the files (" .. #ascii .. ")")

-- Lua 5.1 syntax, over check.yml's file set: every .lua file in the addon, tests, and tools.
local compiled = 0
for _, folder in ipairs({ "ForeverPlusPlus", "tests", "tools" }) do
    for _, path in ipairs(T.RepoFiles(folder, "%.lua$")) do
        local _, err = loadfile(path)
        eq(err, nil, "rules: " .. path .. " compiles as Lua 5.1")
        compiled = compiled + 1
    end
end
eq(#T.RepoFiles("tools", "%.lua$") > 10, true, "rules: the syntax scan finds tools/")
eq(compiled > 300, true, "rules: the syntax scan finds the files (" .. compiled .. ")")

-- .luarc.json mustn't vouch for a removed global, or the globals spec would let it through.
local listed = {}
local list = (T.Read(".luarc.json") or ""):match('"diagnostics%.globals"%s*:%s*(%b[])') or ""
for name in list:gmatch('"([^"]+)"') do
    if REMOVED[name] then
        listed[#listed + 1] = name
    end
end
eq(table.concat(listed, ", "), "", "rules: .luarc.json lists no removed Classic global")

-- The checks themselves, on code with known answers.
local uses, strings = Bytecode.Globals(assert(loadstring(
    "local C_Item = {}\nlocal a = C_Item.GetItemInfo(1)\nlocal b = GetItemInfo(1)\n-- UnitAura\nf('COMBAT_LOG_EVENT_UNFILTERED')")))
local hits = {}
for _, use in ipairs(uses) do
    if REMOVED[use.name] then
        hits[#hits + 1] = use.name .. ":" .. use.line
    end
end
eq(table.concat(hits, " "), "GetItemInfo:3", "rules: a removed global counts, a C_ method or comment doesn't")
eq(strings.COMBAT_LOG_EVENT_UNFILTERED, true, "rules: an event name in the code is found")
eq(firstCode("-- a\n--[[ b\nc ]]\n\nlocal _, ns = ...\n"), "local _, ns = ...", "rules: comments before the first line are skipped")
eq(nonAscii("a\n-- \208\129\nb\n\195\164"), "2, 4", "rules: a byte past ASCII is found, by line")
