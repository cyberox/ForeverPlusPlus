-- Console Variables' Save and Restore: Save keeps the value of every CVar the page lists, and
-- Restore, after showing what changed since, puts those back. For testing an addon, or anything
-- else that changes CVars, and rolling it all back. The page's Since Saved group lists the changes.
--
-- - The snapshot is the module's data (`snapshot`, per profile), so every character on a profile
--   restores the same one: a way to give an alt the CVars another character saved, those the
--   game keeps for each character among them. It keeps `time` and `values`,
--   only the CVars not at their default (ns.CVars.Snapshot), so it's a few hundred lines at most.
-- - Only the CVars the page lists: read-only ones are left out of both, so a Restore never tries
--   them. One the game refuses or takes as something else is counted and named in chat.
-- - A CVar a Forever++ module holds at a value of its own (ns.CVars.Track: Fishing Key's Interact
--   Key while fishing, an option tied to a CVar with Bind) is saved and compared at the player's
--   own value (ns.CVars.Own), so the module's hold isn't a change. Restoring one changes that kept
--   value (ns.CVars.SetOwn) and leaves the module's: the module puts the saved value back when it
--   lets go, rather than its old one undoing the restore.
-- - A locked CVar's lock moves to the restored value, as a change typed on the page moves it.
-- - In combat Restore waits for it to end (many CVars can't change in it), and then works out the
--   changes again, so it sets only what still differs.
local _, ns = ...

local ipairs, format, tostring, concat = ipairs, string.format, tostring, table.concat
local strlower, strsub, time, InCombatLockdown = string.lower, string.sub, time, InCombatLockdown
local max, min = math.max, math.min
local L = ns.L
local module = ns.modules.ConsoleVariables
local internal = module.internal

local LINES = 10 -- the changes Restore's question lists; the rest are counted
local NAMES = 5 -- the CVars named in chat when some couldn't be set
local VALUE_LENGTH = 24 -- a value longer than this is cut short in the question

-- { name, value (the player's own), default } for every CVar the page lists that can change.
local function current()
    local list = {}
    for _, entry in ipairs(internal.Entries()) do
        local _, default, flags = internal.Read(entry.name)
        if not flags.readOnly then
            list[#list + 1] = { name = entry.name, value = ns.CVars.Own(entry.name), default = default }
        end
    end
    return list
end

---Whether this character has saved its CVars.
---@return boolean
function internal.HasSnapshot()
    return module.db.snapshot.values ~= nil
end

---How long ago the snapshot was taken, in seconds, or nil without one.
---@return number|nil
function internal.SnapshotAge()
    local saved = module.db.snapshot.time
    return saved and max(time() - saved, 0) or nil
end

---The value Restore would put back for a CVar, or nil when there's no snapshot.
---@param name string
---@return string|nil
function internal.SavedValue(name)
    local values = module.db.snapshot.values
    if not values then
        return nil
    end
    local _, default = internal.Read(name)
    return ns.CVars.SavedValue(values, name, default)
end

---Whether a CVar's value isn't the one saved (its player's own value, while a module holds it).
---@param name string
---@return boolean
function internal.ChangedSinceSaved(name)
    local saved = internal.SavedValue(name)
    if saved == nil then
        return false
    end
    local now = ns.CVars.Own(name)
    return now ~= nil and not ns.CVars.Same(now, saved)
end

local function changes()
    local values = module.db.snapshot.values
    return values and ns.CVars.Changes(values, current()) or {}
end

local function save()
    module.db.snapshot = { time = time(), values = ns.CVars.Snapshot(current()) }
    ns.Print(L.CONSOLEVARIABLES_SAVE_DONE)
    internal.Refresh()
end

---Saves every listed CVar's value, asking first when that replaces a snapshot.
function internal.Save()
    if internal.HasSnapshot() then
        ns.Confirm("CONSOLEVARIABLES_SAVE_REPLACE", L.CONSOLEVARIABLES_SAVE_REPLACE, save)
    else
        save()
    end
end

local function short(value)
    value = tostring(value)
    if #value > VALUE_LENGTH then
        return strsub(value, 1, VALUE_LENGTH - 3) .. "..."
    end
    return value
end

-- Puts each change back and says in chat how it went.
local function restore()
    local list = changes()
    local restored, held, failed = 0, 0, {}
    for _, change in ipairs(list) do
        local name, saved = change.name, change.saved
        if ns.CVars.SetOwn(name, saved) then
            held = held + 1
        else
            local key = strlower(name)
            local locked = internal.IsLocked(key)
            if locked then
                internal.PauseLock(key)
            end
            -- Out of combat here, so Hold runs at once and the counts are whole after the loop.
            ns.CVars.Hold(name, saved, function(result, now)
                if locked and internal.IsLocked(key) and now ~= nil then
                    internal.Lock(name, now)
                end
                if result == "set" or result == "held" then
                    restored = restored + 1
                else
                    failed[#failed + 1] = name
                end
            end)
        end
    end
    if restored > 0 then
        ns.Print(format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORED, restored), restored))
    end
    if held > 0 then
        ns.Print(format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_HELD, held), held))
    end
    if #failed > 0 then
        local names = {}
        for i = 1, min(#failed, NAMES) do
            names[i] = failed[i]
        end
        local text = concat(names, ", ")
        if #failed > NAMES then
            text = text .. ", " .. format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_MORE, #failed - NAMES),
                #failed - NAMES)
        end
        ns.Print(format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_FAILED, #failed), #failed, text))
    end
    if restored + held + #failed == 0 then
        ns.Print(L.CONSOLEVARIABLES_RESTORE_NOTHING)
    end
    internal.Refresh()
end

---Shows what changed since the snapshot and, once the player says yes, puts it back (after combat,
---if the player is in combat).
function internal.Restore()
    local list = changes()
    if #list == 0 then
        ns.Print(L.CONSOLEVARIABLES_RESTORE_NOTHING)
        return
    end
    local lines = { format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_CONFIRM, #list), #list), "" }
    for i = 1, min(#list, LINES) do
        local change = list[i]
        lines[#lines + 1] = format(L.CONSOLEVARIABLES_RESTORE_LINE, change.name, short(change.now),
            short(change.saved))
    end
    if #list > LINES then
        lines[#lines + 1] = format(ns.Text.Plural(L.CONSOLEVARIABLES_RESTORE_MORE, #list - LINES), #list - LINES)
    end
    ns.Confirm("CONSOLEVARIABLES_RESTORE", "%s", function()
        if InCombatLockdown() then
            ns.Print(L.CONSOLEVARIABLES_RESTORE_AFTER_COMBAT)
        end
        -- Our own wait, so a module turned off meanwhile sets nothing after it.
        ns.AfterCombat(function()
            if module.enabled then
                restore()
            end
        end)
    end, concat(lines, "\n"))
end
