-- Fixture, the rest of what 1.10.0 saved: the `fixture` spec reads back every option, and this one
-- the settings that are no option (a frame's place and scale in Edit Mode, Whisper Invite's word:
-- the file's `others`) and every module's data (its `data`: what was kept for the account, the
-- profile, or each character). Both go through the real steps and moves with the file's settings,
-- and must still be read by a module now. A merge that leaves out a frame's `x` or a data key, or
-- forgets the character step for per-character data, loses it with nothing else to show it.
--
-- A setting found under its own name, or where Store.ModuleMoved and Store.OptionMoved say it
-- went, must read the same; one a move renamed for its part (Loot Log's `x` is Loot's `logX`) is
-- found by its value, which is the fixture's alone. Data is a table of the spec's own, found by
-- the mark inside it. What a step takes apart on purpose is listed with why; an entry that no
-- longer applies fails too.
local T = ...
local eq = T.eq

local ns, _, broken = T.Whole()
eq(table.concat(broken, "\n  "), "", "fixture kept: every file loads")

local Store = ns.Store
ns.Call = function(fn, ...) return fn(...) end

local fixture = assert(loadfile("tests/data/Saved-1.10.0.lua"))()
eq(type(fixture.others) == "table" and type(fixture.data) == "table", true,
    "fixture kept: the 1.10.0 file lists its other settings and its data")

-- Data a step takes apart on purpose, so no one table of it is left to find.
local TAKEN_APART = {
    -- Layout 15 adds the CVar values Fishing Cast kept to Fishing's own `saved`, one by one.
    ["FishingCast.saved"] = true,
    -- Layout 46 takes Item Count's bank counts into the account's list of characters, by GUID
    -- (Lib/Characters.lua).
    ["ItemTooltips.banks"] = true,
    -- Layout 10 takes Save's snapshot from the character to the profile only when it holds values.
    ["ConsoleVariables.snapshot"] = true,
}

local function copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for key, each in pairs(value) do
        out[key] = copy(each)
    end
    return out
end

local function sorted(t)
    local keys = {}
    for key in pairs(t) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

-- The file's settings with its other settings among them, as 1.10.0 saved both.
local function settings()
    local out = copy(fixture.settings)
    for name, values in pairs(fixture.others) do
        out[name] = out[name] or {}
        for key, value in pairs(values) do
            out[name][key] = value
        end
    end
    return out
end

-- Every module's view now, in profile `id` (nil for Default).
local function views(db, char, id)
    local saved = Store.profile
    Store.profile = id
    local out = {}
    for name, module in pairs(ns.modules) do
        out[name] = Store.Load(db, char, name, module.defaults, module.perCharacter, nil, module.perProfile)
    end
    Store.profile = saved
    return out
end

-- Reads one view's setting in profile `id`.
local function get(view, key, id)
    local saved = Store.profile
    Store.profile = id
    local value = view[key]
    Store.profile = saved
    return value
end

-- Where one of a 1.10.0 module's settings is read now, by name: the module and key, or nil.
local function where(name, key)
    local module = ns.modules[name]
    if module and module.defaults[key] ~= nil then
        return name, key
    end
    local newModule, newKey = Store.MovedOption(name, key)
    if newModule then
        return newModule, newKey
    end
    local to = Store.MovedModule(name)
    if to then
        local moved = to.options and to.options[key] or key
        local target = ns.modules[to.module]
        if target and target.defaults[moved] ~= nil then
            return to.module, moved
        end
    end
end

-- The key of a module's settings that reads `value` now, or nil.
local function byValue(view, name, value, id)
    for _, key in ipairs(sorted(ns.modules[name].defaults)) do
        if type(ns.modules[name].defaults[key]) ~= "table" and get(view, key, id) == value then
            return key
        end
    end
end

-- Checks the other settings in profile `id`.
local function checkOthers(db, id, label)
    local all = views(db, {}, id)
    local lost = {}
    for _, name in ipairs(sorted(fixture.others)) do
        for _, key in ipairs(sorted(fixture.others[name])) do
            local value = fixture.others[name][key]
            local module, newKey = where(name, key)
            local found = module and get(all[module], newKey, id) == value
            if not found then
                local to = Store.MovedModule(name)
                module = to and ns.modules[to.module] and to.module or (ns.modules[name] and name)
                found = module ~= nil and byValue(all[module], module, value, id) ~= nil
            end
            if not found then
                lost[#lost + 1] = ("%s.%s (%s)"):format(name, key, tostring(value))
            end
        end
    end
    eq(table.concat(lost, "\n    "), "", label .. ": every setting that is no option reads what the player had")
end

local function upgraded(db, char)
    Store.Upgrade(db, char or { version = fixture.version })
    return db
end

-- The Default profile, another profile, and a 1.10.0 export imported now.
checkOthers(upgraded({ version = fixture.version, settings = settings(), data = {} }), nil, "fixture kept")
checkOthers(upgraded({ version = fixture.version, settings = {}, data = {},
    profiles = { p = { name = "P", settings = settings(), data = {} } } }), "p", "fixture kept, a profile")
local imported = ns.ProfileShare.Validate({ v = 1, name = "Old", s = settings() })
eq(type(imported) == "table" and type(imported.settings) == "table", true, "fixture kept: a 1.10.0 export imports")
checkOthers({ version = Store.VERSION, settings = imported.settings, data = {} }, nil, "fixture kept, an import")

-- Data: each key a table of its own with its name in it, kept where 1.10.0 kept it. A profile's
-- data is also saved in another profile, to be found there.
local db = { version = fixture.version, settings = settings(), data = {},
    profiles = { p = { name = "P", settings = {}, data = {} } } }
local char = { version = fixture.version, data = {} }
local marks = {}
for _, name in ipairs(sorted(fixture.data)) do
    for _, key in ipairs(sorted(fixture.data[name])) do
        local kind, id = fixture.data[name][key], name .. "." .. key
        local homes = kind == "character" and { char } or kind == "profile" and { db, db.profiles.p } or { db }
        for _, home in ipairs(homes) do
            home.data[name] = home.data[name] or {}
            home.data[name][key] = { fixture = id }
        end
        marks[#marks + 1] = { id = id, profile = kind == "profile" }
    end
end
upgraded(db, char)

-- Where the table marked `id` is read now, in profile `p` or Default: "Module.key", or nil.
local function find(all, id)
    for _, name in ipairs(sorted(all)) do
        for _, key in ipairs(sorted(ns.modules[name].defaults)) do
            if type(ns.modules[name].defaults[key]) == "table" then
                local value = all[name][key]
                if type(value) == "table" and value.fixture == id then
                    return name .. "." .. key
                end
            end
        end
    end
end

local default, profile = views(db, char, nil), nil
local lost, used = {}, {}
for _, mark in ipairs(marks) do
    if TAKEN_APART[mark.id] then
        used[mark.id] = true
        eq(find(default, mark.id), nil, "fixture kept: " .. mark.id .. " is still taken apart")
    else
        if not find(default, mark.id) then
            lost[#lost + 1] = mark.id
        end
        if mark.profile then
            local saved = Store.profile
            Store.profile = "p"
            profile = profile or views(db, char, "p")
            local found = find(profile, mark.id)
            Store.profile = saved
            if not found then
                lost[#lost + 1] = mark.id .. " (in another profile)"
            end
        end
    end
end
eq(table.concat(lost, "\n    "), "", "fixture kept: every module's data is still read")

local stale = {}
for id in pairs(TAKEN_APART) do
    if not used[id] then
        stale[#stale + 1] = id
    end
end
table.sort(stale)
eq(table.concat(stale, ", "), "", "fixture kept: no data is listed as taken apart that 1.10.0 didn't have")
