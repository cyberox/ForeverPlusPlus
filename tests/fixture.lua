-- Makes a saved file as one release writes it, with every setting changed from its default, for the
-- `fixture` spec to bring up to date and read back. Run it in a checkout of that release (its own
-- addon folder and tests/lib), with this file from main, and keep what it prints:
--
--   git archive v1.10.0 ForeverPlusPlus tests | tar -x -C <folder>
--   cd <folder> && lua <main>/tests/fixture.lua 1.10.0 <main>/tests/data/Saved-1.10.0.lua
--
-- Every module that can be turned off has `enabled` flipped; every checkbox is flipped, every
-- dropdown is on its first choice that isn't the default, every slider at its top (or bottom, when
-- the top is the default), and every other true-or-false setting flipped. A setting that is no
-- option (a frame's place and scale in Edit Mode, a word set with a button) goes in `others`: a
-- place (`x`, `y`) a value of its own (1001, 1002, ...), so the spec can find it under whatever
-- name a move gave it, any other number its default plus 10, and a word with " 1.10.0" after it. Data is listed in `data` by module and key with
-- where it was kept ("account", "profile", or "character"): its shape is each module's own, so the
-- spec saves a table of its own there and looks for it after the moves.
local release = assert(arg and arg[1], "the release's version, as its tag has it")
local path = assert(arg[2], "the file to write")

local Env = assert(loadfile("tests/lib/env.lua"))()
local T = Env.New()
local ns, _, broken = T.Whole()
assert(#(broken or {}) == 0, "files didn't load:\n  " .. table.concat(broken or {}, "\n  "))

local function flat(list, out)
    out = out or {}
    for _, option in ipairs(list or {}) do
        if option.key == nil and option[1] ~= nil then
            flat(option, out)
        else
            out[#out + 1] = option
        end
    end
    return out
end

-- A value for an option that isn't its default, or nil when there's none to pick.
local function other(option, default)
    if option.cvar or option.linked then
        return nil
    elseif type(option.choices) == "table" then
        for _, choice in ipairs(option.choices) do
            if choice[1] ~= default then
                return choice[1]
            end
        end
    elseif option.min then
        return default ~= option.max and option.max or option.min
    elseif type(default) == "boolean" then
        return not default
    end
end

local function show(value)
    return type(value) == "string" and ("%q"):format(value) or tostring(value)
end

local names = {}
for name in pairs(ns.modules) do
    names[#names + 1] = name
end
table.sort(names)

local out = {
    "-- A saved file as " .. release .. " writes it, with every setting changed from its default.",
    "-- Written by tests/fixture.lua (its header says how); never edited by hand.",
    "return {",
    ("    release = %q,"):format(release),
    ("    version = %d,"):format(ns.Store.VERSION),
    "    modules = {",
}
for _, name in ipairs(names) do
    out[#out + 1] = ("        %s,"):format(show(name))
end
out[#out + 1] = "    },"
-- A module's list of keys, as a set: `perCharacter` was a set up to 1.10.0 and is a list since.
local function set(keys)
    local out = {}
    for key, value in pairs(keys or {}) do
        out[type(key) == "number" and value or key] = true
    end
    return out
end

-- Writes `values` ({ [module] = { [key] = value } }) as the table `field`.
local function section(field, byModule)
    out[#out + 1] = ("    %s = {"):format(field)
    for _, name in ipairs(names) do
        local values = byModule[name]
        local keys = {}
        for key in pairs(values or {}) do
            keys[#keys + 1] = key
        end
        table.sort(keys)
        if #keys > 0 then
            out[#out + 1] = ("        %s = {"):format(name)
            for _, key in ipairs(keys) do
                out[#out + 1] = ("            %s = %s,"):format(key, show(values[key]))
            end
            out[#out + 1] = "        },"
        end
    end
    out[#out + 1] = "    },"
end

local settings, others, data, counter = {}, {}, {}, 1000
for _, name in ipairs(names) do
    local module = ns.modules[name]
    local values = {}
    if not module.alwaysOn then
        values.enabled = not module.defaults.enabled
    end
    -- A `cvar` or `linked` option saves nothing of ours, whatever default it lists.
    local elsewhere = {}
    for _, option in ipairs(flat(module.options)) do
        local default = option.key ~= nil and module.defaults[option.key]
        if option.key ~= nil and (option.cvar or option.linked) then
            elsewhere[option.key] = true
        elseif option.key ~= nil and type(default) ~= "table" then
            values[option.key] = other(option, default)
        end
    end
    local perCharacter, perProfile = set(module.perCharacter), set(module.perProfile)
    local keys = {}
    for key in pairs(module.defaults) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local default = module.defaults[key]
        if values[key] == nil and not elsewhere[key] and key ~= "enabled" then
            if type(default) == "boolean" then
                values[key] = not default
            elseif type(default) == "number" then
                -- A place on screen can be any number, so each gets one of its own; anything else
                -- (a scale) its default plus 10, which every scale's range has.
                local value = default + 10
                if key == "x" or key == "y" or key:match("[%l%d][XY]$") then
                    counter = counter + 1
                    value = counter
                end
                others[name] = others[name] or {}
                others[name][key] = value
            elseif type(default) == "string" then
                others[name] = others[name] or {}
                others[name][key] = default .. " " .. release
            elseif type(default) == "table" then
                data[name] = data[name] or {}
                data[name][key] = perCharacter[key] and "character" or perProfile[key] and "profile" or "account"
            end
        end
    end
    settings[name] = values
end
section("settings", settings)
section("others", others)
section("data", data)
out[#out + 1] = "}"
local file = assert(io.open(path, "wb"))
file:write(table.concat(out, "\n"), "\n")
file:close()
