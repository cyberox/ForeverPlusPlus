-- Fishing: two ways to fish, as parts that can both be on: Double-Click Cast (double right-click in
-- the world casts Fishing) and Fishing Mode Key (a key or button that turns a fishing mode on and
-- off). Louder Bobber (Lib/FishingSound.lua) is one option for both, and the player's own CVar
-- values either part changes are kept in one `saved`, which this file puts back: at login while the
-- module is off (ns.CVars.Track), as it turns on (left from a reload mid-cast), and as it turns off,
-- after both parts have let go.
--
-- Up to 1.10.0 these were two modules: Fishing Key (this module's internal name, FishingKey, kept
-- so its settings, its per-character `worn`, its bound button ForeverPlusPlusFishingButton, and its
-- place in Edit Mode stay put) and Fishing Cast. The move below (layout 15) gives each old module's
-- on/off to its part.
local _, ns = ...

local pairs, ipairs, next, type = pairs, ipairs, next, type

local L = ns.L
local Store = ns.Store
local FishingSound = ns.FishingSound

local module = ns.NewModule("FishingKey", L.FISHING_DESC, {
    enabled = false,
    louderBobber = FishingSound.LOUDER, -- sound effects up and music down while either part fishes
    musicVolume = FishingSound.MUSIC_VOLUME,
    saved = {}, -- CVar -> the player's own value while a part has changed it
})
module.title = L.FISHING_TITLE
module.group = "character"
module.quickToggle = "gathering"
-- Developer's Defaults had Fishing Cast on and Fishing Key off, with Fishing Key's button on.
module.presets = { developer = { enabled = true, options = { modeKey = false, button = true } } }
-- No `added`: Fishing Cast, the older of the two, came before modules were marked new.
-- The cast is a double right click. Fishing Mode Key adds its own after it (ModeKey.lua).
module.notice = { ns.Gamepad.LimitedNotice() }
-- A reload, logout, or disconnect mid-cast or in fishing mode leaves the changed settings behind:
-- put them back at login if the module is off then (OnEnable does it when it's on).
ns.CVars.Track(module)

module.options = ns.Options({
    FishingSound.Options(),
})

function module:OnEnable()
    -- Neither part is fishing yet, so anything still saved is left from a reload or logout.
    ns.CVars.RestoreAll(self.db.saved)
end

function module:OnDisable()
    -- Both parts have let go by now (they turn off first).
    ns.CVars.RestoreAll(self.db.saved)
end

-- A part hears only its own options, so Louder Bobber's go to each part that's on.
function module:OnOptionChanged(key)
    if key == "louderBobber" or key == "musicVolume" then
        for _, part in ipairs(self.parts or {}) do
            if part.enabled and part.OnSoundChanged then
                part:OnSoundChanged(key)
            end
        end
    end
end

-- Layout 15: the two modules become this one's parts, and can both be on. The module is on when
-- either was, and each part is on as its old module was. Louder Bobber was an option of each: the
-- one of the module that was on, and with both on, on if either had it, at the music volume of the
-- one that had it (Fishing Key's when both did). The player's CVar values each kept go into one
-- `saved`, the first kept for each CVar winning, so none is lost.
Store.Move(15, function(root, db)
    local cast = Store.Was(root, "FishingCast", "enabled", false, { developer = true, off = false })
    local key = Store.Was(root, "FishingKey", "enabled", false, { off = false })
    local castLouder = Store.Was(root, "FishingCast", "louderBobber", FishingSound.LOUDER)
    local keyLouder = Store.Was(root, "FishingKey", "louderBobber", FishingSound.LOUDER)
    local castVolume = Store.Was(root, "FishingCast", "musicVolume", FishingSound.MUSIC_VOLUME)
    local keyVolume = Store.Was(root, "FishingKey", "musicVolume", FishingSound.MUSIC_VOLUME)
    local on = cast or key
    Store.Put(root, "FishingKey", "enabled", on and true or false)
    if on then
        Store.Put(root, "FishingKey", "doubleClick", cast and true or false)
        Store.Put(root, "FishingKey", "modeKey", key and true or false)
        local louder, volume = keyLouder, keyVolume
        if cast and not key then
            louder, volume = castLouder, castVolume
        elseif cast and key and castLouder and not keyLouder then
            louder, volume = true, castVolume
        end
        Store.Put(root, "FishingKey", "louderBobber", louder and true or false)
        Store.Put(root, "FishingKey", "musicVolume", volume)
    end
    -- The CVar values Fishing Cast kept, beside Fishing Key's (only the account's data has them).
    local data = root.data
    local from = type(data.FishingCast) == "table" and data.FishingCast.saved
    if type(from) == "table" and next(from) ~= nil then
        local own = type(data.FishingKey) == "table" and data.FishingKey or {}
        local into = type(own.saved) == "table" and own.saved or {}
        for name, value in pairs(from) do
            if into[name] == nil then
                into[name] = value
            end
        end
        own.saved = into
        data.FishingKey = own
    end
    -- Each one's entry in a table kept by module name goes to its part. Fishing Key's too: the
    -- name is the whole module's now.
    Store.Rekey(root, "FishingKey", "FishingKey:modeKey")
    Store.Rekey(root, "FishingCast", "FishingKey:doubleClick")
    Store.MoveModule(root, "FishingCast", "FishingKey", { "speed", "combatWarning" }, db)
end)
Store.ModuleMoved("FishingCast", { module = "FishingKey", part = "doubleClick",
    title = "FISHINGCAST_TITLE", description = "FISHINGCAST_DESC",
    options = { speed = "speed", combatWarning = "combatWarning", louderBobber = "louderBobber",
        musicVolume = "musicVolume" } })
