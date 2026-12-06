-- CVars: changing game settings for a module and putting the player's own values back, waiting out
-- combat, CVars renamed between patches, Bind's options, the off notice, and values left over by
-- a /reload in combat. A bug here leaves the player's game settings changed, so it's worth the care.
local T = ...
local ns, eq = T.ns, T.eq

-- The client's CVars, and every SetCVar call in order.
local cvars = { nameplateShowFriendlyPlayers = "0", coords = "1", locked = "0" }
local sets = {}
local refuse = {} -- names SetCVar says no to
C_CVar = {
    GetCVar = function(name) return cvars[name] end,
    SetCVar = function(name, value)
        sets[#sets + 1] = name .. "=" .. tostring(value)
        if refuse[name] then
            return false
        end
        cvars[name] = value
        return true
    end,
}
-- Combat: AfterCombat runs at once out of it, and queues in order in it, as Core's does.
local inCombat, queued = false, {}
ns.AfterCombat = function(fn)
    if inCombat then
        queued[#queued + 1] = fn
    else
        fn()
    end
end
local function leaveCombat()
    inCombat = false
    local run = queued
    queued = {}
    for _, fn in ipairs(run) do
        fn()
    end
end
local handlers = {}
ns.On = function(event, fn) handlers[event] = fn end
ns.Off = function(event) handlers[event] = nil end
ns.L.SETTINGS_TURN_ON = "Turn On"
T.load("Lib/CVars") -- it caches C_CVar
local CVars = ns.CVars
local function log()
    local text = table.concat(sets, ",")
    sets = {}
    return text
end

-- Names newest first: the first the client knows is used.
eq(CVars.IsOn({ "nameplateShowFriendlyPlayerUnits", "nameplateShowFriendlyPlayers" }), false,
    "cvars: an older name is used when the newest is missing")
eq(CVars.IsOn("coords"), true, "cvars: on is \"1\"")
eq(CVars.IsOn("missing"), false, "cvars: one this client doesn't have is off")

-- Set keeps the player's first value, and changes nothing that's already right.
local saved = {}
CVars.Set(saved, { "newName", "nameplateShowFriendlyPlayers" }, "1")
eq(log(), "nameplateShowFriendlyPlayers=1", "cvars: set under the name the client has")
eq(saved.nameplateShowFriendlyPlayers, "0", "cvars: the player's value is kept")
CVars.Set(saved, "nameplateShowFriendlyPlayers", "1")
eq(log(), "", "cvars: setting what it already is does nothing")
cvars.nameplateShowFriendlyPlayers = "2" -- something else changed it since
CVars.Set(saved, "nameplateShowFriendlyPlayers", "1")
eq(saved.nameplateShowFriendlyPlayers, "0", "cvars: the first value is kept, not ours")
CVars.Set(saved, "missing", "1")
eq(log() == "nameplateShowFriendlyPlayers=1" and saved.missing == nil, true,
    "cvars: a CVar the client lacks is left alone")

-- Restore puts one back and forgets it; RestoreAll puts back the rest.
CVars.Set(saved, "coords", "0")
log()
CVars.Restore(saved, "nameplateShowFriendlyPlayers")
eq(log(), "nameplateShowFriendlyPlayers=0", "cvars: restore puts the player's value back")
eq(saved.nameplateShowFriendlyPlayers, nil, "cvars: and forgets it")
CVars.Restore(saved, "nameplateShowFriendlyPlayers")
eq(log(), "", "cvars: restoring again does nothing")
CVars.RestoreAll(saved)
eq(log() == "coords=1" and next(saved) == nil, true, "cvars: restore all puts back the rest")

-- In combat everything waits, and runs in order once it ends.
inCombat = true
CVars.Set(saved, "coords", "0")
CVars.Restore(saved, "coords")
eq(log(), "", "cvars: nothing changes in combat")
leaveCombat()
eq(log(), "coords=0,coords=1", "cvars: after combat, in the order asked")
eq(next(saved), nil, "cvars: and nothing is left saved")

-- Apply: the player's own choice, nothing remembered, and told how it went.
local results = {}
CVars.Apply("locked", "1", function(ok) results[#results + 1] = tostring(ok) end)
refuse.coords = true
CVars.Apply("coords", "0", function(ok) results[#results + 1] = tostring(ok) end)
CVars.Apply("missing", "1", function(ok) results[#results + 1] = tostring(ok) end)
eq(table.concat(results, ","), "true,false,false", "cvars: apply says whether the client took it")
refuse.coords = nil
log()

-- Same: the same text, or the same number written the game's way.
eq(CVars.Same("0.650000", "0.65"), true, "same: a number the game wrote its own way")
eq(CVars.Same("1", "1"), true, "same: the same text")
eq(CVars.Same("inline", "popout"), false, "same: different text")
eq(CVars.Same("0.3", "0.65"), false, "same: different numbers")
eq(CVars.Same(nil, "1"), false, "same: a CVar with no value")

-- Hold: sets only what's different, and says how it went.
local held = {}
local function hold(name, value)
    CVars.Hold(name, value, function(result, now) held[#held + 1] = result .. ":" .. tostring(now) end)
end
cvars.scale = "0.300000"
hold("scale", "0.65")
eq(log() .. "|" .. held[#held], "scale=0.65|set:0.65", "hold: sets one that's different")
cvars.scale = "0.650000"
hold("scale", "0.65")
eq(log() .. "|" .. held[#held], "|held:0.650000", "hold: leaves one that already is, written its way")
hold("missing", "1")
eq(log() .. "|" .. held[#held], "|missing:nil", "hold: one this client lacks is left alone")
refuse.scale = true
cvars.scale = "0.3"
hold("scale", "0.65")
eq(held[#held], "refused:0.3", "hold: one the client says no to")
refuse.scale = nil
local realSet = C_CVar.SetCVar
C_CVar.SetCVar = function(name, value)
    return realSet(name, name == "scale" and "2.0" or value) -- held at the end of its range
end
hold("scale", "5")
eq(held[#held], "kept:2.0", "hold: one the game takes as something else says what it kept")
C_CVar.SetCVar = realSet
log()
inCombat = true
cvars.scale = "0.3"
hold("scale", "0.65")
local before = #held
eq(log(), "", "hold: waits for combat to end")
leaveCombat()
eq(log() .. "|" .. #held - before, "scale=0.65|1", "hold: and then sets it")

-- Bind: an option that's on sets its CVar to "1", off puts the player's value back.
cvars.locked = "0"
local module = { db = { enabled = true, saved = {}, lock = false, show = true } }
local bound = CVars.Bind(module, { lock = "locked", show = { "newShow", "coords" } })
bound.ApplyAll()
eq(cvars.locked == "0" and module.db.saved.locked == nil, true, "bind: an option that's off leaves it")
module.db.lock = true
bound.Apply("lock")
eq(cvars.locked == "1" and module.db.saved.locked == "0", true, "bind: on sets it and keeps the player's")
bound.Apply("unmapped")
module.db.lock = false
bound.Apply("lock")
eq(cvars.locked, "0", "bind: off puts the player's back")
module.db.lock = true
bound.Apply("lock")
bound.Restore()
eq(cvars.locked == "0" and next(module.db.saved) == nil, true, "bind: restore puts everything back")

-- The notice: shown while the module is on and the CVar is off, and its button turns it on.
cvars.coords = "0"
local notice = CVars.OffNotice(module, { "newShow", "coords" }, "Coordinates are off.", "Why.")
eq(notice.button, "Turn On", "notice: its button")
eq(notice.shown(), true, "notice: shown while the CVar is off")
module.db.enabled = false
eq(notice.shown(), false, "notice: not while the module is off")
module.db.enabled = true
notice.fn()
eq(cvars.coords == "1" and notice.shown() == false, true, "notice: the button turns it on")
eq(CVars.OffNotice(module, "missing", "x", "y").shown(), false, "notice: never for a CVar the client lacks")

-- At login, a module that's off but still holds values (a /reload in combat) puts them back.
local leftover = { enabled = false, db = { saved = { locked = "0" } } }
local stillOn = { enabled = true, db = { saved = { coords = "0" } } }
cvars.locked, cvars.coords = "1", "1"
CVars.Track(leftover)
CVars.Track(stillOn)
eq(type(handlers.PLAYER_ENTERING_WORLD), "function", "leftovers: checked when the player enters the world")
handlers.PLAYER_ENTERING_WORLD()
eq(cvars.locked == "0" and next(leftover.db.saved) == nil, true, "leftovers: an off module's values go back")
eq(cvars.coords, "1", "leftovers: a module that's on keeps its changes")
eq(handlers.PLAYER_ENTERING_WORLD, nil, "leftovers: only once")

-- Own and Choose: a quick toggle shows the player's own value while a module holds the CVar, and
-- a click is the player's new choice, which the module's restore then leaves alone.
local holder = { enabled = true, db = { saved = {} } }
CVars.Track(holder)
cvars.softTargetInteract = "1"
CVars.Set(holder.db.saved, "softTargetInteract", "3")
log()
eq(cvars.softTargetInteract .. "|" .. CVars.Own("softTargetInteract"), "3|1",
    "own: the player's value while a module holds it")
cvars.free = "0"
eq(CVars.Own("free"), "0", "own: the value now when nothing holds it")
eq(CVars.Own("missing"), nil, "own: nil for a CVar the client lacks")
CVars.Choose("softTargetInteract", "3")
eq(holder.db.saved.softTargetInteract, nil, "choose: the holder forgets the value it kept")
CVars.Restore(holder.db.saved, "softTargetInteract")
eq(cvars.softTargetInteract, "3", "choose: the holder's restore leaves the player's choice")
CVars.Set(holder.db.saved, "softTargetInteract", "3") -- the player's own now, so nothing to hold
eq(holder.db.saved.softTargetInteract, nil, "choose: holding what the player chose keeps nothing")
cvars.softTargetInteract = "1"
CVars.Set(holder.db.saved, "softTargetInteract", "3")
log()
CVars.Choose("softTargetInteract", "1")
eq(log() .. "|" .. tostring(holder.db.saved.softTargetInteract), "softTargetInteract=1|nil",
    "choose: off while held sets it now and keeps nothing to put back")
inCombat = true
CVars.Choose("softTargetInteract", "3")
eq(log(), "", "choose: waits for combat to end")
leaveCombat()
eq(log(), "softTargetInteract=3", "choose: and then sets it")

-- SetOwn: a restore of a CVar a module holds becomes the player's own value, which the module
-- puts back when it lets go, and the CVar stays as the module holds it. Case doesn't matter.
cvars.softTargetInteract = "1"
CVars.Set(holder.db.saved, "softTargetInteract", "3")
log()
eq(CVars.SetOwn("SoftTargetInteract", "2"), true, "setown: true while a module holds it")
eq(log() .. "|" .. holder.db.saved.softTargetInteract .. "|" .. CVars.Own("softtargetinteract"), "|2|2",
    "setown: the kept value changes and the CVar doesn't")
CVars.Restore(holder.db.saved, "softTargetInteract")
eq(cvars.softTargetInteract, "2", "setown: the module puts the new value back")
eq(CVars.SetOwn("free", "1") or cvars.free ~= "0", false, "setown: false, and nothing set, when nothing holds it")

-- Two parts of one module share its settings, so each names a table of its own (Nameplates'
-- `playerSaved` and `npcSaved`): what one holds is never taken for the other's.
local shared = { playerSaved = {}, npcSaved = {} }
local players, npcs = { enabled = true, db = shared }, { enabled = true, db = shared }
CVars.Track(players, "playerSaved")
CVars.Track(npcs, "npcSaved")
cvars.showPlayers, cvars.showNpcs = "0", "0"
CVars.Set(shared.playerSaved, "showPlayers", "1")
CVars.Set(shared.npcSaved, "showNpcs", "1")
eq(CVars.Own("showPlayers") .. CVars.Own("showNpcs"), "00", "track: a part's own table is read by its key")
CVars.RestoreAll(shared.playerSaved)
eq(cvars.showPlayers .. cvars.showNpcs, "01", "track: one part letting go leaves what the other holds")
CVars.Choose("showNpcs", "0")
eq(next(shared.npcSaved), nil, "track: the player's own choice is forgotten in the part's table")
eq(cvars.showNpcs, "0", "track: and set")

-- Forget and Release: a module that once held a CVar (friendly plates shown, up to 1.10.0) and no
-- longer sets it never puts its kept value back over what the player chose since.
local old = {}
cvars.showPlates = "0"
CVars.Set(old, "showPlates", "1") -- as 1.10.0 did, keeping the player's 0
log()
cvars.showPlates = "0" -- the player turned them off with the game's key
CVars.Forget(old, "showPlates", "1")
eq(log() .. "|" .. tostring(old.showPlates) .. "|" .. cvars.showPlates, "|nil|0",
    "forget: a CVar the player changed since is theirs, and nothing is kept")
old.showPlates, cvars.showPlates = "0", "1"
CVars.Forget(old, "showPlates", "1")
eq(log() .. "|" .. tostring(old.showPlates), "|0", "forget: still as held, the kept value stays to put back")
CVars.Release(old, "showPlates", "1")
eq(log() .. "|" .. tostring(old.showPlates), "showPlates=0|nil", "release: still as held, the kept value goes back")
old.showPlates, cvars.showPlates = "1", "0"
CVars.Release(old, "showPlates", "0.000") -- the same number as held
eq(log() .. "|" .. cvars.showPlates, "showPlates=1|1", "release: held compares as a number")
old.showPlates, cvars.showPlates = "0", "0"
CVars.Release(old, "showPlates", "1")
eq(log() .. "|" .. tostring(old.showPlates) .. "|" .. cvars.showPlates, "|nil|0",
    "release: changed by the player since, nothing is set and nothing kept")
CVars.Release(old, "missing", "1")
eq(log(), "", "release: nothing for a CVar the client lacks")
old.showPlates, cvars.showPlates = "0", "0"
inCombat = true
CVars.Forget(old, "showPlates", "1")
eq(old.showPlates, "0", "forget: waits for combat to end")
leaveCombat()
eq(old.showPlates, nil, "forget: and then forgets")

-- Snapshots: only values off their default are kept, by lowercase name, and the changes since are
-- what isn't the saved value, or the default for one that was at it.
local snap = CVars.Snapshot({
    { name = "farClip", value = "1000", default = "1000" },
    { name = "Gamma", value = "1.2", default = "1.0" },
    { name = "zoom", value = "2.000000", default = "2" }, -- the same number
    { name = "noDefault", value = "x" },
    { name = "gone" },
})
local keys = {}
for key, value in pairs(snap) do
    keys[#keys + 1] = key .. "=" .. value
end
table.sort(keys)
eq(table.concat(keys, ","), "gamma=1.2,nodefault=x", "snapshot: only values off their default, by lowercase name")
eq(CVars.SavedValue(snap, "GAMMA", "1.0") .. "|" .. CVars.SavedValue(snap, "farClip", "1000"), "1.2|1000",
    "snapshot: its value, or the default for one at it")
local changes = CVars.Changes(snap, {
    { name = "gamma", value = "1.20", default = "1.0" }, -- the same number as saved
    { name = "farClip", value = "500", default = "1000" }, -- back to its default
    { name = "Alpha", value = "1", default = "0" }, -- new since, or at its default then
    { name = "noDefault", value = "y" },
    { name = "unknown", value = "1" }, -- no default and not saved: nothing to put back
})
local lines = {}
for _, change in ipairs(changes) do
    lines[#lines + 1] = change.name .. ":" .. change.now .. ">" .. change.saved
end
eq(table.concat(lines, ","), "Alpha:1>0,farClip:500>1000,noDefault:y>x", "changes: what differs, sorted by name")
eq(#CVars.Changes(snap, {}), 0, "changes: one the client dropped is left out")
