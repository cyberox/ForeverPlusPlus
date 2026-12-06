-- Rare Alert's rules: whether a rare seen should alert, what a vignette on the minimap is, which
-- mob a GUID names, and the words said about it. Only plain values in and out, with no calls to the
-- game, so the offline tests run them (rarealert spec); RareAlert.lua reads the game and hands them
-- here.
local _, ns = ...

local format, match, find = string.format, string.match, string.find
local type, ipairs, pairs, tonumber = type, ipairs, pairs, tonumber

local L = ns.L

local internal = ns.modules.RareAlert.internal

-- UnitClassification's answers that are rares.
local RARE = { rare = true, rareelite = true }

---Whether a classification (UnitClassification's, or VignetteKind's) is a rare or a rare elite.
---@param kind any
---@return boolean
function internal.IsRare(kind)
    return type(kind) == "string" and RARE[kind] == true
end

---The kind of thing a GUID names, its first field: "Creature", "Vehicle", "GameObject", "Player".
---@param guid any
---@return string?
function internal.GuidKind(guid)
    if type(guid) ~= "string" then
        return nil
    end
    return match(guid, "^(%a+)%-")
end

---A creature's NPC ID, from its GUID ("Creature-0-5250-0-12-61-0000ABCDEF" is 61), or nil for
---anything else.
---@param guid any
---@return number?
function internal.NpcID(guid)
    if type(guid) ~= "string" then
        return nil
    end
    local kind, id = match(guid, "^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then
        return tonumber(id)
    end
    return nil
end

---What a mob is remembered by: its NPC ID and its name, so one found by its nameplate and then by
---its minimap marker counts as one, and a respawn of it too. Empty when neither is known.
---@param guid string? its GUID, nil when unknown
---@param name string? its name, nil when unknown
---@return string[] keys
function internal.Keys(guid, name)
    local keys = {}
    local id = internal.NpcID(guid)
    if id then
        keys[#keys + 1] = "npc:" .. id
    end
    if type(name) == "string" and name ~= "" then
        keys[#keys + 1] = "name:" .. name
    end
    return keys
end

---What a vignette on the minimap is, as a classification: "rareelite" for a creature's with an
---elite's art (VignetteKillElite), "rare" for another creature's, and nil for a treasure or
---anything else. A creature is told by its object's GUID, or, where that isn't known, by the
---kill art the game gives a mob to hunt.
---@param guidKind string? GuidKind of the vignette's objectGUID
---@param atlas string? its atlasName
---@return string?
function internal.VignetteKind(guidKind, atlas)
    if guidKind == "GameObject" then
        return nil
    end
    atlas = type(atlas) == "string" and atlas or ""
    if not (guidKind == "Creature" or guidKind == "Vehicle" or find(atlas, "Kill", 1, true)) then
        return nil
    end
    return find(atlas, "Elite", 1, true) and "rareelite" or "rare"
end

---Whether a rare seen should alert. Each flag is true, false, or nil where the game wouldn't say;
---only a known true (or a known false for `attackable`) stops it.
---@param sighting table `source` (the option that found it: "nameplate", "target", or
---"vignette"), `kind` (its classification), `dead`, `tapped`, `attackable`, `instance` (the player
---is in one), and `keys` (Keys)
---@param db table the module's settings: the three sources, `eliteOnly`, and `minutes`
---@param seen table each key -> when it last alerted
---@param now number seconds, on the clock `seen` is on
---@return boolean
function internal.ShouldAlert(sighting, db, seen, now)
    if not db[sighting.source] or sighting.instance then
        return false
    end
    local kind = sighting.kind
    if not internal.IsRare(kind) or (db.eliteOnly and kind ~= "rareelite") then
        return false
    end
    if sighting.dead == true or sighting.tapped == true or sighting.attackable == false then
        return false
    end
    local keys = sighting.keys
    if not (keys and keys[1]) then
        return false
    end
    local wait = db.minutes * 60
    for _, key in ipairs(keys) do
        local at = seen[key]
        if at and now >= at and now - at < wait then
            return false
        end
    end
    return true
end

---Remembers that `keys` alerted at `now`, and forgets what's older than the wait, so the table
---stays small however many rares a session sees.
---@param seen table
---@param keys string[]
---@param now number
---@param minutes number the wait
function internal.Note(seen, keys, now, minutes)
    local wait = minutes * 60
    for key, at in pairs(seen) do
        if now < at or now - at >= wait then
            seen[key] = nil
        end
    end
    for _, key in ipairs(keys) do
        seen[key] = now
    end
end

---A spot on a map (0 to 1) as the game's coordinates, to a tenth: "45.2, 67.8". Nil without one.
---@param x number?
---@param y number?
---@return string?
function internal.Coords(x, y)
    if type(x) ~= "number" or type(y) ~= "number" then
        return nil
    end
    return format("%.1f, %.1f", x * 100, y * 100)
end

---What a rare is called in an alert: "Rare Elite: Name".
---@param kind string "rare" or "rareelite"
---@param name string
---@return string
function internal.Title(kind, name)
    return format(L.RAREALERT_FOUND, kind == "rareelite" and L.RAREALERT_RAREELITE or L.RAREALERT_RARE, name)
end

---The line said in chat: the title, and where it is when that's known.
---@param kind string
---@param name string
---@param x number?
---@param y number?
---@return string
function internal.Line(kind, name, x, y)
    local title = internal.Title(kind, name)
    local coords = internal.Coords(x, y)
    return coords and format(L.RAREALERT_LINE, title, coords) or title
end
