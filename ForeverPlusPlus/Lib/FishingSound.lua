-- Louder Bobber, the sound options of Fishing, for both its parts (Double-Click Cast and Fishing
-- Mode Key, each a holder here, sharing the module's `db`): while a module or part says the
-- player fishes, sound effects go on at full volume and the music goes down to the quietest volume
-- any of them asks for; once none does, the player's own values come back.
--
-- One module at a time keeps the player's values, in its own `db.saved` (the table ns.CVars.Track
-- puts back at login after a reload mid-cast). When it lets go while another still fishes, the
-- values move to that one, so two modules on at once never change the volumes twice or put them
-- back while the other is still fishing. Everything waits out combat in order (ns.AfterCombat),
-- like Lib/CVars.lua.
local _, ns = ...

local pairs, ipairs, next, tonumber, tostring, min = pairs, ipairs, next, tonumber, tostring, math.min
local C_CVar = C_CVar

local FishingSound = {}
ns.FishingSound = FishingSound

-- The game's Sound Effects checkbox and slider and its Music slider (Blizzard_SettingsDefinitions_
-- Shared/Audio.lua, `forever` branch): the sliders run 0 to 1.
local SFX_ON, SFX_VOLUME, MUSIC = "Sound_EnableSFX", "Sound_SFXVolume", "Sound_MusicVolume"
local NAMES = { SFX_ON, SFX_VOLUME, MUSIC }

---The defaults each module using this puts in its own defaults table.
FishingSound.LOUDER = false
FishingSound.MUSIC_VOLUME = 10 -- percent

local holders = {} -- module -> true while it fishes with Louder Bobber on
local keeper -- the holder whose db.saved has the player's values, or nil

---The two options as one group for `ns.Options`, the same in every module that uses them:
---`louderBobber` with its `musicVolume` slider in its row. `extra`'s fields go on both (`section`),
---and `extra.louder` and `extra.volume` on one only (`volume = { added = ... }` marks the slider NEW
---in a module that had only the checkbox before).
---@param extra? table
---@return table group
function FishingSound.Options(extra)
    local L = ns.L
    extra = extra or {}
    local both = {}
    for field, value in pairs(extra) do
        if field ~= "louder" and field ~= "volume" then
            both[field] = value
        end
    end
    local with = ns.OptionWith
    return {
        with(with({
            key = "louderBobber", name = L.FISHINGSOUND_LOUDER, description = L.FISHINGSOUND_LOUDER_DESC,
            slider = "musicVolume",
        }, both), extra.louder),
        with(with({
            key = "musicVolume", name = L.FISHINGSOUND_MUSIC, description = L.FISHINGSOUND_MUSIC_DESC,
            requires = "louderBobber", min = 0, max = 50, step = 5, format = "%d%%",
        }, both), extra.volume),
    }
end

-- The quietest music any holder asks for, 0 to 1.
local function quietest()
    local quiet
    for module in pairs(holders) do
        local volume = tonumber(module.db.musicVolume) or FishingSound.MUSIC_VOLUME
        quiet = quiet and min(quiet, volume) or volume
    end
    return (quiet or FishingSound.MUSIC_VOLUME) / 100
end

-- The keeper let go: its values move to a holder still fishing, or go back when there's none.
local function handOver()
    local from = keeper.db.saved
    keeper = next(holders)
    for _, name in ipairs(NAMES) do
        local value = from[name]
        if value ~= nil then
            from[name] = nil
            if keeper then
                if keeper.db.saved[name] == nil then
                    keeper.db.saved[name] = value
                end
            else
                C_CVar.SetCVar(name, value)
            end
        end
    end
end

local function apply()
    if keeper and not holders[keeper] then
        handOver()
    end
    keeper = keeper or next(holders)
    if not keeper then
        return
    end
    local saved = keeper.db.saved
    ns.CVars.Set(saved, SFX_ON, "1")
    ns.CVars.Set(saved, SFX_VOLUME, "1")
    -- Only ever lower the music: a player who keeps it quieter keeps their value.
    local own = tonumber(saved[MUSIC] or C_CVar.GetCVar(MUSIC) or "")
    local quiet = quietest()
    if own and own > quiet then
        ns.CVars.Set(saved, MUSIC, tostring(quiet))
    else
        ns.CVars.Restore(saved, MUSIC)
    end
end

---Says whether `module` fishes with Louder Bobber on now. Call it again after its Music Volume
---changes. False lets go: the player's values come back once no module holds them.
---@param module table a module with `db.saved`, `db.musicVolume`, and ns.CVars.Track
---@param on boolean
function FishingSound.Hold(module, on)
    ns.AfterCombat(function()
        holders[module] = on and true or nil
        apply()
    end)
end
