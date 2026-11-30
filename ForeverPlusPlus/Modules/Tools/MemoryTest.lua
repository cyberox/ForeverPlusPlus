-- Memory Test: a Debug module button (and `/fpp memtest`) that finds which module makes Forever++'s
-- memory climb. The Profiler page counts the memory each call makes from the Lua heap before and
-- after it, which undercounts badly when the game's collector runs during the call, and doesn't
-- see code that doesn't come through it. This asks the game instead: how fast Forever++'s own
-- memory grows (GetAddOnMemoryUsage), with every module on, then with each module off in turn
-- (ns.Suspend: never saved, so a /reload in the middle finds them all as they were), and says
-- which modules it grows slower without.
-- Growth is the sum of the rises between samples half a second apart, so a collection in the
-- middle doesn't read as negative growth; a collection inside a sample still hides some, the same
-- for every measurement. The base is measured again every few modules, as what the player does
-- changes. Not in combat: modules turning off and on wait out combat for protected frames.
-- Developer output, so it stays in English.
local _, ns = ...

local ipairs, pairs, format, sort, floor, min = ipairs, pairs, string.format, table.sort, math.floor, math.min
local InCombatLockdown = InCombatLockdown
local L = ns.L

local module = ns.NewModule("MemoryTest", L.MEMORYTEST_DESC, { enabled = true })
module.title = L.MEMORYTEST_TITLE
module.alwaysOn = true -- a debugging tool, not a change to the game

local SAMPLE = 0.5 -- seconds between readings of the addon's memory
local WINDOW = 8 -- seconds measured each time
local SETTLE = 2 -- seconds after a module turns off before measuring: its turning off makes memory too
local BASE_EVERY = 8 -- modules between measurements with every module on
local SHOWN = 8 -- modules listed at the end at most
local CLEAR = 0.25 -- a module listed makes at least this share of the base's growth

-- Modules left on: the tools, and Debug, which this runs under.
local SKIP = { Debug = true }

local timer = ns.Frames.Timer(module)
local run -- the test running, or nil

local function memory()
    local _, _, kb = ns.Profiler.AddOn()
    return kb
end

-- The modules to try: on, and turnable off, by title.
local function candidates()
    local list = {}
    for name, m in pairs(ns.modules) do
        if m.enabled and not m.alwaysOn and not m.locked and not SKIP[name] then
            list[#list + 1] = name
        end
    end
    sort(list, function(a, b)
        return (ns.modules[a].title or a) < (ns.modules[b].title or b)
    end)
    return list
end

local function stop(message)
    timer:Cancel()
    if run and run.off then
        ns.Suspend(run.off, false)
    end
    run = nil
    if message then
        ns.Print(message)
    end
end

local measure -- defined below; each measurement calls `done(rate)` when it ends

-- Samples the addon's memory until `seconds` have passed, adding up each rise.
local function sample()
    if not run then
        return
    end
    if InCombatLockdown() then
        stop(L.MEMORYTEST_COMBAT)
        return
    end
    local m = run.measuring
    local kb = memory()
    if kb and m.last and kb > m.last then
        m.grown = m.grown + (kb - m.last)
    end
    m.last = kb
    m.left = m.left - SAMPLE
    if m.left > 0 then
        timer:Start(SAMPLE, sample)
        return
    end
    run.measuring = nil
    m.done(m.grown / WINDOW)
end

function measure(wait, done)
    run.measuring = { grown = 0, left = WINDOW, done = done }
    timer:Start(wait, function()
        if run then
            run.measuring.last = memory()
            timer:Start(SAMPLE, sample)
        end
    end)
end

-- A module is listed only when the addon grew slower without it by more than the measurements
-- with every module on differ among themselves: the collector freeing memory inside a sample makes
-- any one measurement noisy, most of all while little is happening (an AFK run listed modules
-- "making" five times the whole addon's growth between them, in game 2026-11-29).
local function report()
    local bases = run.bases
    local base, low, high = 0, nil, nil
    for _, rate in ipairs(bases) do
        base = base + rate
        low = (not low or rate < low) and rate or low
        high = (not high or rate > high) and rate or high
    end
    base = base / #bases
    local spread = (high or 0) - (low or 0)
    ns.Print(format(L.MEMORYTEST_BASE, base, low or 0, high or 0))
    local found = {}
    for name, rate in pairs(run.rates) do
        local less = base - rate
        if less > base * CLEAR and less > spread then
            found[#found + 1] = { name = name, less = less }
        end
    end
    sort(found, function(a, b) return a.less > b.less end)
    if #found == 0 then
        ns.Print(L.MEMORYTEST_NONE)
    end
    for i = 1, min(#found, SHOWN) do
        local entry = found[i]
        ns.Print(format(L.MEMORYTEST_LINE, ns.modules[entry.name].title or entry.name, entry.less))
    end
    run = nil
end

local nextModule

local function measureBase(after)
    measure(SETTLE, function(rate)
        run.bases[#run.bases + 1] = rate
        after()
    end)
end

function nextModule()
    if not run then
        return
    end
    run.index = run.index + 1
    local name = run.list[run.index]
    if not name then
        measureBase(report) -- once more at the end, as things may have changed since the start
        return
    end
    if run.index > 1 and (run.index - 1) % BASE_EVERY == 0 and run.based ~= run.index then
        run.based = run.index -- once for this module, which comes next
        ns.Print(format(L.MEMORYTEST_PROGRESS, run.index - 1, #run.list))
        run.index = run.index - 1 -- the module is tried after the base
        measureBase(nextModule)
        return
    end
    if not ns.modules[name].enabled then
        nextModule() -- turned off by the player meanwhile
        return
    end
    run.off = name
    ns.Suspend(name, true)
    measure(SETTLE, function(rate)
        ns.Suspend(name, false)
        run.off = nil
        run.rates[name] = rate
        nextModule()
    end)
end

---Starts the test, or stops the one running.
function module.Run()
    if run then
        stop(L.MEMORYTEST_STOPPED)
        return
    end
    if not memory() then
        ns.Print(L.MEMORYTEST_UNAVAILABLE)
        return
    end
    if InCombatLockdown() then
        ns.Print(L.MEMORYTEST_COMBAT)
        return
    end
    local list = candidates()
    run = { list = list, index = 0, bases = {}, rates = {} }
    local measurements = #list + floor(#list / BASE_EVERY) + 2
    ns.Print(format(ns.Text.Plural(L.MEMORYTEST_START, #list), #list,
        ns.Text.Clock(measurements * (WINDOW + SETTLE))))
    measureBase(nextModule)
end

-- Shown in the Debug module's settings (Settings/Debug.lua).
module.debugActions = {
    {
        name = L.MEMORYTEST_TITLE,
        button = L.MEMORYTEST_BUTTON,
        description = L.MEMORYTEST_BUTTON_DESC,
        fn = module.Run,
        debugSection = L.DEBUG_SECTION_TOOLS,
    },
}

ns.AddCommand("memtest", "", L.MEMORYTEST_COMMAND, module.Run, "Debug")
