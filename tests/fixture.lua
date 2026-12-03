-- Makes a saved file as one release writes it, with every setting changed from its default, for the
-- `fixture` spec to bring up to date and read back. Run it in a checkout of that release (its own
-- addon folder and tests/lib), with this file from main, and keep what it prints:
--
--   git archive v1.10.0 ForeverPlusPlus tests | tar -x -C <folder>
--   cd <folder> && lua <main>/tests/fixture.lua 1.10.0 <main>/tests/data/Saved-1.10.0.lua
--
-- Every module that can be turned off has `enabled` flipped; every checkbox is flipped, every
-- dropdown is on its first choice that isn't the default, every slider at its top (or bottom, when
-- the top is the default), and every other true-or-false setting flipped. Data (prices, positions)
-- is left out: its shape is each module's own, and each merge's own spec covers moving it.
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
out[#out + 1] = "    settings = {"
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
    for key, default in pairs(module.defaults) do
        if values[key] == nil and not elsewhere[key] and type(default) == "boolean" and key ~= "enabled" then
            values[key] = not default
        end
    end
    local keys = {}
    for key in pairs(values) do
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
out[#out + 1] = "}"
local file = assert(io.open(path, "wb"))
file:write(table.concat(out, "\n"), "\n")
file:close()
