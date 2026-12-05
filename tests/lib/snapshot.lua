-- What the player can see and has saved, as lines of text: every module (name, title, group,
-- whether it starts on), its parts, every option (kind, default, choices or range, its part), every
-- other saved setting, and the data it keeps. tests/data/Snapshot.txt is the record; the `snapshot`
-- spec fails when the addon no longer matches it, so a rename, a changed default, or a dropped
-- option is never an accident. `lua tests/snapshot.lua --update` records a change that was meant.
-- The public API's function names are held by the `api` spec, not here.
local Snapshot = {}

local format, tostring, type, pairs, ipairs, sort, concat = string.format, tostring, type, pairs, ipairs,
    table.sort, table.concat

Snapshot.PATH = "tests/data/Snapshot.txt"

local function show(value)
    if type(value) == "string" then
        return format("%q", value)
    end
    return tostring(value)
end

-- A list of options with its groups opened out (as ns.Options does).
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
Snapshot.Flat = flat

local function has(set, key)
    return type(set) == "table" and set[key] == true
end

-- One option's line, after "option Name.key | ".
local function describe(option, default)
    local parts = {}
    if option.cvar then
        parts[1] = "cvar " .. tostring(option.cvar)
    elseif option.linked then
        parts[1] = "linked"
    elseif option.choices then
        local values = {}
        if type(option.choices) == "table" then
            for _, choice in ipairs(option.choices) do
                values[#values + 1] = tostring(choice[1])
            end
        end
        if option.swatches then
            values[#values + 1] = "#rrggbb" -- a color option also takes a color of the player's own
        end
        parts[1] = "dropdown " .. show(default) .. " of " .. concat(values, ",")
    elseif option.min then
        parts[1] = format("slider %s in %s..%s step %s", show(default), tostring(option.min), tostring(option.max),
            tostring(option.step))
    else
        parts[1] = "checkbox " .. show(default)
    end
    if option.part then
        parts[#parts + 1] = "part " .. option.part
    end
    if option.debug then
        parts[#parts + 1] = "debug"
    end
    return concat(parts, " | ")
end

---The addon as lines, sorted.
---@param ns table the whole addon, loaded (T.Whole)
---@return string[] lines
function Snapshot.Lines(ns)
    local lines = {}
    for name, module in pairs(ns.modules) do
        local start = module.alwaysOn and "always" or (module.locked and "locked")
            or (module.defaults.enabled and "on" or "off")
        lines[#lines + 1] = format("module %s | %s | %s | %s", name, tostring(module.title), tostring(module.group), start)
        local seen = { enabled = true }
        for _, option in ipairs(flat(module.options)) do
            if option.key ~= nil then
                seen[option.key] = true
                lines[#lines + 1] = format("%s %s.%s | %s", option.toggle and "part" or "option", name,
                    tostring(option.key), describe(option, module.defaults[option.key]))
            end
        end
        for key, default in pairs(module.defaults) do
            if type(default) == "table" then
                local where = has(module.perCharacter, key) and "character" or (has(module.perProfile, key) and "profile")
                    or "account"
                lines[#lines + 1] = format("data %s.%s | %s", name, tostring(key), where)
            elseif not seen[key] then
                lines[#lines + 1] = format("setting %s.%s | %s", name, tostring(key), show(default))
            end
        end
    end
    sort(lines)
    return lines
end

---The recorded lines, or an empty list when nothing is recorded yet.
---@param read fun(path: string): string?
---@return string[] lines
function Snapshot.Recorded(read)
    local lines = {}
    for line in (read(Snapshot.PATH) or ""):gmatch("[^\r\n]+") do
        if line:sub(1, 1) ~= "#" then
            lines[#lines + 1] = line
        end
    end
    return lines
end

---What differs between the record and the addon: lines only one of them has.
---@param recorded string[]
---@param now string[]
---@return string[] gone lines the record has and the addon doesn't
---@return string[] new lines the addon has and the record doesn't
function Snapshot.Diff(recorded, now)
    local was, is = {}, {}
    for _, line in ipairs(recorded) do
        was[line] = true
    end
    for _, line in ipairs(now) do
        is[line] = true
    end
    local gone, new = {}, {}
    for _, line in ipairs(recorded) do
        if not is[line] then
            gone[#gone + 1] = line
        end
    end
    for _, line in ipairs(now) do
        if not was[line] then
            new[#new + 1] = line
        end
    end
    return gone, new
end

return Snapshot
