-- Changing game settings (CVars) from a module, putting the player's own values back, keeping
-- one at a value the player chose (Hold), the player's own choice while a module holds one
-- (Own, Choose, SetOwn), letting go of one a module no longer sets (Forget, Release), and snapshots of many CVars to put back later (Snapshot, Changes).
-- Each module keeps the originals in its own saved table (usually a field of module.db), so they
-- survive a reload and two modules don't lose each other's. Many CVars (nameplates among them)
-- can't change in combat, so changes made then wait for it to end, in order (ns.AfterCombat).
local _, ns = ...

local type, pairs, ipairs, next, tonumber, C_CVar = type, pairs, ipairs, next, tonumber, C_CVar
local strlower, sort = string.lower, table.sort

local CVars = {}
ns.CVars = CVars

-- The first of `names` this client knows. CVars get renamed between patches, so callers can list
-- the names a setting has had, newest first.
local function find(names)
    if type(names) == "string" then
        names = { names }
    end
    for i = 1, #names do
        if C_CVar.GetCVar(names[i]) ~= nil then
            return names[i]
        end
    end
end

---Whether a CVar is on ("1"), trying its names newest first. False when this client has none.
---@param names string|string[]
---@return boolean
function CVars.IsOn(names)
    local name = find(names)
    return name ~= nil and C_CVar.GetCVar(name) == "1"
end

---A module's settings `notice` for a Blizzard setting it needs: a gray row saying so while the
---module is on and the CVar is off, with a button that turns the CVar on. Never shown on a client
---without the CVar, where the button couldn't do anything.
---@param module table
---@param names string|string[] the CVar, or its names newest first
---@param text string the row's short gray label
---@param description string its tooltip: what doesn't work while the CVar is off
---@return table notice for `module.notice`
function CVars.OffNotice(module, names, text, description)
    return {
        text = text,
        description = description,
        button = ns.L.SETTINGS_TURN_ON,
        fn = function()
            local name = find(names)
            if name then
                CVars.Apply(name, "1")
            end
        end,
        shown = function()
            return module.db.enabled and find(names) ~= nil and not CVars.IsOn(names)
        end,
    }
end

---Sets a CVar, remembering the player's value in `saved` the first time.
---@param saved table the owner's saved originals (CVar -> value)
---@param names string|string[] the CVar, or its names newest first
---@param value string
function CVars.Set(saved, names, value)
    ns.AfterCombat(function()
        local name = find(names)
        if not name then
            return
        end
        local current = C_CVar.GetCVar(name)
        if current ~= value then
            if saved[name] == nil then
                saved[name] = current
            end
            C_CVar.SetCVar(name, value)
        end
    end)
end

---Sets a CVar to a value the player chose, so nothing is remembered to put back. `done(ok)` is
---called once it has been tried (after combat, if the player is in combat).
---@param name string
---@param value string
---@param done? fun(ok: boolean)
function CVars.Apply(name, value, done)
    ns.AfterCombat(function()
        local ok = false
        if C_CVar.GetCVar(name) ~= nil then
            -- SetCVar returns false when the client refuses; treat no answer as done.
            ok = C_CVar.SetCVar(name, value) ~= false
        end
        if done then
            done(ok)
        end
    end)
end

---Whether a CVar holds `wanted`: the same text, or the same number. The game writes numbers back
---its own way ("0.65" reads back as "0.650000"), so comparing text alone would see a change.
---@param value string|nil
---@param wanted string|nil
---@return boolean
function CVars.Same(value, wanted)
    if value == wanted then
        return true
    end
    local a, b = tonumber(value), tonumber(wanted)
    return a ~= nil and a == b
end

---Keeps a CVar at `value`: sets it if it's something else (after combat, if the player is in
---combat) and leaves it alone if it already is. `done(result, now)` says how it went, with the
---value the CVar has after: "held" (it already was), "set", "kept" (the game took another value,
---`now`: one past its range, rounded), "refused" (SetCVar said no), or "missing" (this client
---has no such CVar, `now` nil).
---@param name string
---@param value string
---@param done? fun(result: string, now: string|nil)
function CVars.Hold(name, value, done)
    ns.AfterCombat(function()
        local now = C_CVar.GetCVar(name)
        local result
        if now == nil then
            result = "missing"
        elseif CVars.Same(now, value) then
            result = "held"
        elseif C_CVar.SetCVar(name, value) == false then
            result = "refused"
        else
            now = C_CVar.GetCVar(name)
            result = CVars.Same(now, value) and "set" or "kept"
        end
        if done then
            done(result, now)
        end
    end)
end

---Ties a module's checkbox options to the game settings behind them, keeping the player's own
---values in `module.db.saved` (a `saved = {}` default). `map` is { option = cvar, ... } (each
---cvar a name or a list of names, newest first). An option that's on sets its CVar to "1"; one
---that's off puts the player's value back.
---  local cvars = ns.CVars.Bind(module, { player = "worldMapShowPlayerCoords" })
---  OnEnable: cvars.ApplyAll()   OnDisable: cvars.Restore()   OnOptionChanged: cvars.Apply(key)
---@param module table
---@param map table<string, string|string[]>
---@return table bound Apply(key), ApplyAll(), Restore()
function CVars.Bind(module, map)
    CVars.Track(module)
    local bound = {}
    ---Applies one option, if it's one of the mapped ones.
    function bound.Apply(key)
        local names = map[key]
        if not names then
            return
        end
        if module.db[key] then
            CVars.Set(module.db.saved, names, "1")
        else
            CVars.Restore(module.db.saved, names)
        end
    end
    ---Applies every mapped option.
    function bound.ApplyAll()
        for key in pairs(map) do
            bound.Apply(key)
        end
    end
    ---Puts every CVar the module changed back to the player's value.
    function bound.Restore()
        CVars.RestoreAll(module.db.saved)
    end
    return bound
end

---Puts one CVar back to the player's value, if `saved` changed it.
---@param saved table
---@param names string|string[]
function CVars.Restore(saved, names)
    ns.AfterCombat(function()
        local name = find(names)
        if name and saved[name] ~= nil then
            C_CVar.SetCVar(name, saved[name])
            saved[name] = nil
        end
    end)
end

---Puts back every CVar in `saved`.
---@param saved table
function CVars.RestoreAll(saved)
    ns.AfterCombat(function()
        for name, value in pairs(saved) do
            C_CVar.SetCVar(name, value)
            saved[name] = nil
        end
    end)
end

-- Letting go of a CVar a module no longer sets ------------------------------------------------------
-- A module that once held a CVar at a value and no longer sets it (the player's to choose now) may
-- still keep the player's value from then. Anything but the held value in the CVar now is the
-- player's own choice since, which stands: the kept value is forgotten, never put back over it.

---Forgets the player's value `saved` kept for a CVar once the CVar no longer holds `held`.
---@param saved table
---@param names string|string[]
---@param held string the value the module held it at
function CVars.Forget(saved, names, held)
    ns.AfterCombat(function()
        local name = find(names)
        if name and saved[name] ~= nil and not CVars.Same(C_CVar.GetCVar(name), held) then
            saved[name] = nil
        end
    end)
end

---Lets go of a CVar a module held at `held`: puts the player's kept value back only while the CVar
---still holds `held`, and keeps nothing either way.
---@param saved table
---@param names string|string[]
---@param held string
function CVars.Release(saved, names, held)
    ns.AfterCombat(function()
        local name = find(names)
        if name and saved[name] ~= nil then
            if CVars.Same(C_CVar.GetCVar(name), held) then
                C_CVar.SetCVar(name, saved[name])
            end
            saved[name] = nil
        end
    end)
end

-- Putting values back after a /reload in combat ----------------------------------------------------
-- A module turned off in combat waits for combat to end to put the player's values back (RestoreAll
-- through ns.AfterCombat). A /reload before then forgets that, and the module, off at the next
-- login, never runs OnDisable again. So once the player is in the world, a tracked module that's off
-- but still holds saved values puts them back.

local tracked = {} -- modules (or parts) whose `db.saved` holds the player's CVar values
local savedKeys = {} -- module or part -> the key of its table, for one that isn't `saved`

-- The table a tracked module keeps the player's values in, or nil before its settings are there.
local function savedOf(module)
    local db = module.db
    return db and db[savedKeys[module] or "saved"]
end

---Puts `module.db.saved` back at login whenever the module is off then, in case it was turned off
---in combat just before a /reload. Bind does this itself; call it for a module that uses Set and
---RestoreAll directly. Parts of one module share its settings, so two parts that each hold CVars
---each name a table of their own with `key` (Nameplates' `playerSaved` and `npcSaved`): one part
---turning off must never put back what the other still holds.
---@param module table a module or a part
---@param key? string the data key of its table, `saved` without one
function CVars.Track(module, key)
    tracked[#tracked + 1] = module
    savedKeys[module] = key
end

-- The player's own choice while a module holds a CVar ---------------------------------------------
-- A module that holds a CVar at a value of its own (Fishing Key's Interact Key while fishing) keeps
-- the player's value in its `saved` to put back. A control of ours that shows or sets the player's
-- choice (a quick toggle) reads that kept value, not the module's, and a click there is the
-- player's new choice: every holder forgets the value it kept, so putting it back later can't undo
-- the click. Only holders listed with Track (or Bind) are seen.

-- The key a holder's `saved` keeps a CVar under, or nil. CVar names don't care about case, and the
-- client's command list can spell one otherwise than the module that holds it.
local function heldKey(saved, name)
    if type(saved) ~= "table" then
        return nil
    end
    if saved[name] ~= nil then
        return name
    end
    local wanted = strlower(name)
    for key in pairs(saved) do
        if type(key) == "string" and strlower(key) == wanted then
            return key
        end
    end
end

---The player's own value of a CVar: the one a tracked module kept while it holds the CVar at a
---value of its own, else the CVar's value now. Nil on a client without it.
---@param name string
---@return string|nil
function CVars.Own(name)
    for _, module in pairs(tracked) do
        local saved = savedOf(module)
        local key = heldKey(saved, name)
        if key then
            return saved[key]
        end
    end
    return C_CVar.GetCVar(name)
end

---Makes `value` the player's own value of a CVar that tracked modules hold at a value of their
---own, so each puts that back when it lets go, and leaves the CVar as they hold it. False when
---no module holds it, and then the caller sets the CVar itself.
---@param name string
---@param value string
---@return boolean held
function CVars.SetOwn(name, value)
    local held = false
    for _, module in pairs(tracked) do
        local saved = savedOf(module)
        local key = heldKey(saved, name)
        if key then
            saved[key] = value
            held = true
        end
    end
    return held
end

---Sets a CVar to a value the player chose themselves, as Apply does (after combat, if the player
---is in combat), and makes every tracked module that holds it forget the value it kept, so its
---Restore leaves the player's choice alone.
---@param name string
---@param value string
---@param done? fun(ok: boolean)
function CVars.Choose(name, value, done)
    ns.AfterCombat(function()
        for _, module in pairs(tracked) do
            local saved = savedOf(module)
            local key = heldKey(saved, name)
            if key then
                saved[key] = nil
            end
        end
        CVars.Apply(name, value, done)
    end)
end

-- Snapshots ----------------------------------------------------------------------------------------
-- A set of CVar values to put back later (Console Variables' Save and Restore). It keeps only the
-- values not at their default, by lowercase name, so a snapshot of the client's few thousand CVars
-- is a few hundred lines. One it doesn't have was at its default then, or didn't exist yet; either
-- way its default is what puts it back.

---A snapshot of `list`: lowercase name -> value, for each CVar not at its default (and each one
---with no default to compare with).
---@param list table[] { name, value, default } each
---@return table<string, string> values
function CVars.Snapshot(list)
    local values = {}
    for _, cvar in ipairs(list) do
        if cvar.value ~= nil and not CVars.Same(cvar.value, cvar.default) then
            values[strlower(cvar.name)] = cvar.value
        end
    end
    return values
end

---The value a snapshot holds for a CVar: its own, or its default when it was at it. Nil when it
---has neither.
---@param values table<string, string> from Snapshot
---@param name string
---@param default string|nil
---@return string|nil
function CVars.SavedValue(values, name, default)
    local value = values[strlower(name)]
    if value == nil then
        return default
    end
    return value
end

---What differs from a snapshot: { name, now, saved } for each CVar of `list` whose value isn't the
---one saved, sorted by name. One with nothing to put back (no saved value and no default) is left
---out, and so is one the snapshot has but `list` doesn't (a patch dropped it).
---@param values table<string, string> from Snapshot
---@param list table[] { name, value, default } each
---@return table[] changes
function CVars.Changes(values, list)
    local changes = {}
    for _, cvar in ipairs(list) do
        local saved = CVars.SavedValue(values, cvar.name, cvar.default)
        if saved ~= nil and cvar.value ~= nil and not CVars.Same(cvar.value, saved) then
            changes[#changes + 1] = { name = cvar.name, now = cvar.value, saved = saved }
        end
    end
    sort(changes, function(a, b) return strlower(a.name) < strlower(b.name) end)
    return changes
end

local function restoreLeftovers()
    ns.Off("PLAYER_ENTERING_WORLD", restoreLeftovers)
    for _, module in pairs(tracked) do
        local saved = savedOf(module)
        if not module.enabled and type(saved) == "table" and next(saved) ~= nil then
            CVars.RestoreAll(saved)
        end
    end
end

-- After PLAYER_LOGIN, when ns.Start has turned the modules on.
ns.On("PLAYER_ENTERING_WORLD", restoreLeftovers)
