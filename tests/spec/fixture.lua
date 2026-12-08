-- Fixture: a saved file as 1.10.0 wrote it, with every setting changed from its default
-- (tests/data/Saved-1.10.0.lua, made by tests/fixture.lua), brought up to date by the real steps
-- and moves, and read back. Whatever a module merge does, every one of those settings must still
-- be read with the value the player chose, where the code now says it lives: under the same name,
-- or where Store.ModuleMoved and Store.OptionMoved say it went. And every module name 1.10.0 had
-- must still lead somewhere, for `/fpp` and the public API. The same holds for the Default profile,
-- for another profile, and for the settings imported as a 1.10.0 export.
--
-- A setting that is meant to be gone or to read differently is listed below with why. An entry
-- that no longer applies fails too, so the lists stay true.
local T = ...
local eq = T.eq

local ns, _, broken = T.Whole()
eq(table.concat(broken, "\n  "), "", "fixture: every file loads")

local Store = ns.Store
ns.Call = function(fn, ...) return fn(...) end

local fixture = assert(loadfile("tests/data/Saved-1.10.0.lua"))()
eq(#fixture.modules > 100, true, "fixture: the 1.10.0 file is there")

-- Settings 1.10.0 had that are gone on purpose, with nothing to read them back from.
local DROPPED = {
}

-- Settings that are read back with another value on purpose (a checkbox that became a dropdown),
-- and the value each must read.
local CHANGED = {
    -- 1.10.0's Smooth Text checkboxes became dropdowns: true reads On (Fonts.MigrateSmooth).
    ["CharacterWindow.itemLevelSmooth"] = "on",
    ["ChatFont.smooth"] = "on",
    ["CompassBar.smooth"] = "on",
    ["ItemLevels.smooth"] = "on",
    ["QuestTracker.smooth"] = "on",
    -- Compare Crafted Gear's dropdown became a checkbox part (layout 50): "professions" reads on,
    -- with its Recipes dropdown at Your Professions (merges spec).
    ["ItemTooltips.craftedCompare"] = true,
    -- Waylaid Crates' two dropdowns became Bundle Costs and Crate List, checkbox parts (layout 49):
    -- "off" reads unticked.
    ["WaylaidCrates.costs"] = false,
    ["WaylaidCrates.list"] = false,
}

-- Every Chat Messages checkbox became a dropdown (layout 47): false reads Off, true Forever++ Style.
local CHAT_VALUES = { [false] = "off", [true] = "addon" }

-- What a setting saved as `value` must read now at the module's `key`: the same value, but for a
-- Chat Messages dropdown, the choice the checkbox it was became.
local function expected(name, key, value)
    for _, option in ipairs(ns.modules[name].options or {}) do
        if option.key == key and ns.IsChatOption(option) and type(value) == "boolean" then
            return CHAT_VALUES[value]
        end
    end
    return value
end

-- Modules whose on/off is read back differently on purpose.
local SWITCHED = {}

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

-- What a module reads in a profile (nil for Default).
local function read(db, name, id)
    local module = ns.modules[name]
    local saved = Store.profile
    Store.profile = id
    local view = Store.Load(db, {}, name, module.defaults, module.perCharacter, nil, module.perProfile)
    local values = {}
    for key, default in pairs(module.defaults) do
        if type(default) ~= "table" then
            values[key] = view[key]
        end
    end
    Store.profile = saved
    return values
end

-- Where one of a 1.10.0 module's settings is read now: the module and key, or nil.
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

local function show(value)
    return type(value) == "string" and ("%q"):format(value) or tostring(value)
end

-- Checks one saved file (`db`, already up to date) against the fixture, reading profile `id`.
local function check(db, id, label)
    local views = {}
    local function view(name)
        views[name] = views[name] or read(db, name, id)
        return views[name]
    end
    local lost, changed, switched, used = {}, {}, {}, {}
    for _, name in ipairs(fixture.modules) do
        local settings = fixture.settings[name] or {}
        local keys = {}
        for key in pairs(settings) do
            keys[#keys + 1] = key
        end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local value, id2 = settings[key], name .. "." .. key
            if key == "enabled" then
                local module, to, now = ns.modules[name], Store.MovedModule(name), nil
                if module then
                    now = module.alwaysOn or (not module.locked and view(name).enabled)
                elseif to and ns.modules[to.module] then
                    local target = view(to.module)
                    now = Store.MovedOn(to, target.enabled, target)
                end
                if now ~= value then
                    if SWITCHED[name] then
                        used[name] = true
                    else
                        switched[#switched + 1] = ("%s: was %s, is %s"):format(name, show(value), show(now))
                    end
                end
            else
                local newModule, newKey = where(name, key)
                if not newModule then
                    if DROPPED[id2] then
                        used[id2] = true
                    else
                        lost[#lost + 1] = id2
                    end
                elseif view(newModule)[newKey] ~= expected(newModule, newKey, value) then
                    if CHANGED[id2] ~= nil and view(newModule)[newKey] == CHANGED[id2] then
                        used[id2] = true
                    else
                        changed[#changed + 1] = ("%s: was %s, %s.%s reads %s"):format(id2, show(value), newModule,
                            newKey, show(view(newModule)[newKey]))
                    end
                end
            end
        end
    end
    eq(table.concat(lost, "\n    "), "", label .. ": no setting is left with nowhere to read it")
    eq(table.concat(changed, "\n    "), "", label .. ": every setting reads what the player chose")
    eq(table.concat(switched, "\n    "), "", label .. ": every module is on or off as the player had it")
    return used
end

local function upgraded(db)
    Store.Upgrade(db, { version = fixture.version })
    return db
end

-- The Default profile.
local used = check(upgraded({ version = fixture.version, settings = copy(fixture.settings), data = {} }), nil, "fixture")

-- Another profile, with Default untouched.
check(upgraded({ version = fixture.version, settings = {}, data = {},
    profiles = { p = { name = "P", settings = copy(fixture.settings), data = {} } } }), "p", "fixture, a profile")

-- A 1.10.0 export, imported now.
local imported = ns.ProfileShare.Validate({ v = 1, name = "Old", s = copy(fixture.settings) })
eq(type(imported) == "table" and type(imported.settings) == "table", true, "fixture: a 1.10.0 export imports")
check({ version = Store.VERSION, settings = imported.settings, data = {} }, nil, "fixture, an import")

-- Every listed exception still applies.
local stale = {}
for _, list in ipairs({ DROPPED, CHANGED, SWITCHED }) do
    for id2 in pairs(list) do
        if not used[id2] then
            stale[#stale + 1] = id2
        end
    end
end
table.sort(stale)
eq(table.concat(stale, ", "), "", "fixture: no exception is listed that no longer applies")

-- Every module name 1.10.0 had leads to a module, or to a part or option of one.
local nowhere = {}
for _, name in ipairs(fixture.modules) do
    local to = Store.MovedModule(name)
    local fine = ns.modules[name] ~= nil
    if not fine and to then
        local target = ns.modules[to.module]
        local key = to.part or to.option
        fine = target ~= nil and (key == nil or target.defaults[key] ~= nil)
    end
    if not fine then
        nowhere[#nowhere + 1] = name
    end
end
eq(table.concat(nowhere, ", "), "", "fixture: every 1.10.0 module name still leads somewhere")
