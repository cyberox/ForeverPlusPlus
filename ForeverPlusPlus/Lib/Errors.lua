-- What Error Catcher shares while it's on, so another module (the minimap button) can show its
-- counts and open its window without reaching into it. Error Catcher provides; others read and
-- listen. Nothing is provided while Error Catcher is off. And the calls the game may refuse,
-- noted by the modules that make them (see below).
local _, ns = ...

local ipairs, type, GetTime = ipairs, type, GetTime

local call = ns.Call -- so one listener's error doesn't stop the others

local Errors = {}
ns.Errors = Errors

local source -- { session, saved, toggle, clearSession, clearAll } functions while Error Catcher is on
local listeners = {}

---Tells the listeners that the counts changed, or that Error Catcher came or went.
function Errors.Changed()
    for _, fn in ipairs(listeners) do
        call(fn)
    end
end

---Error Catcher's side: its counts and window while it's on, or nil when it turns off.
---@param provider? { session: (fun(): number), saved: (fun(): number), toggle: fun(), clearSession: fun(), clearAll: fun(), report: (fun(message: string))? }
function Errors.Provide(provider)
    source = provider
    Errors.Changed()
end

---Whether Error Catcher is on to show errors.
---@return boolean
function Errors.IsOn()
    return source ~= nil
end

---How many different errors this session caught, or 0 with Error Catcher off.
---@return number
function Errors.SessionCount()
    return source and source.session() or 0
end

---How many errors are saved, from every session, or 0 with Error Catcher off.
---@return number
function Errors.SavedCount()
    return source and source.saved() or 0
end

---Opens or closes Error Catcher's window, if it's on.
function Errors.Toggle()
    if source then
        source.toggle()
    end
end

---Forgets this session's errors, keeping earlier sessions', if Error Catcher is on.
function Errors.ClearSession()
    if source then
        source.clearSession()
    end
end

---Forgets every saved error, from every session, if Error Catcher is on. Asks first, as Error
---Catcher's own Clear button does.
function Errors.ClearAll()
    if source then
        source.clearAll()
    end
end

---Adds an entry to Error Catcher's list that isn't a Lua error: a value of Blizzard's an addon
---wrote, from Taint Watcher. Error Catcher adds what was going on.
---@param message string
---@return boolean kept false with Error Catcher off
function Errors.Report(message)
    if source and source.report then
        source.report(message)
        return true
    end
    return false
end

-- Calls the game may refuse ------------------------------------------------------------------------
-- A module that calls something the game may refuse an addon (taking loot, using a bag item, by
-- itself) notes it here just before. ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN come after
-- the call, with no stack and often no function name, so the notes are the only way to say which
-- call it was: Error Catcher writes the recent ones into the entry, and the module that made one
-- stops repeating it (`Refused`). Kept whether Error Catcher is on or not.

local noted = {} -- { label, at }, oldest first
local NOTES = 8

---Notes a call the game may refuse, just before it's made.
---@param label string what's called and for what, in English: "Fast Loot: LootSlot"
function Errors.Note(label)
    if #noted >= NOTES then
        table.remove(noted, 1)
    end
    noted[#noted + 1] = { label = label, at = GetTime() }
end

---The calls noted in the last `seconds`, newest first, each once.
---@param seconds number
---@return string[] labels
function Errors.Recent(seconds)
    local now, labels, seen = GetTime(), {}, {}
    for i = #noted, 1, -1 do
        local note = noted[i]
        if now - note.at <= seconds and not seen[note.label] then
            seen[note.label] = true
            labels[#labels + 1] = note.label
        end
    end
    return labels
end

---For a module's ADDON_ACTION_BLOCKED or ADDON_ACTION_FORBIDDEN handler: whether the refusal is
---of the call it noted as `label`, which is true when the game blames us and that call was made
---in the last `seconds`. The event doesn't say which call, so two modules that each made one in
---that time both stop, which errs the safe way.
---@param addon any the event's addon name
---@param label string
---@param seconds? number 2 unless given
---@return boolean
function Errors.Refused(addon, label, seconds)
    if type(addon) ~= "string" or addon ~= ns.name then
        return false
    end
    for _, recent in ipairs(Errors.Recent(seconds or 2)) do
        if recent == label then
            return true
        end
    end
    return false
end

---Calls `fn()` whenever the counts change or Error Catcher turns on or off. Add it once.
---@param fn fun()
function Errors.OnChanged(fn)
    listeners[#listeners + 1] = fn
end
