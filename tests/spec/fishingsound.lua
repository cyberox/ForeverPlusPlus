-- FishingSound: Louder Bobber shared by Fishing Cast and Fishing Key. One module keeps the
-- player's volumes, hands them to another still fishing when it lets go, and the last one out puts
-- them back, so two modules on at once never change the volumes twice or put them back too soon.
local T = ...
local ns, eq = T.ns, T.eq

local cvars = { Sound_EnableSFX = "0", Sound_SFXVolume = "0.5", Sound_MusicVolume = "0.6" }
C_CVar = {
    GetCVar = function(name) return cvars[name] end,
    SetCVar = function(name, value)
        cvars[name] = value
        return true
    end,
}
local inCombat, queued = false, {}
ns.AfterCombat = function(fn)
    if inCombat then
        queued[#queued + 1] = fn
    else
        fn()
    end
end
ns.On = function() end
ns.Off = function() end
ns.L.SETTINGS_TURN_ON = "Turn On"
T.load("Lib/CVars")
T.load("Lib/FishingSound")
local Sound = ns.FishingSound

local function player()
    return cvars.Sound_EnableSFX .. " " .. cvars.Sound_SFXVolume .. " " .. cvars.Sound_MusicVolume
end
local function count(t)
    local n = 0
    for _ in pairs(t) do
        n = n + 1
    end
    return n
end

local cast = { db = { saved = {}, musicVolume = 10 } }
local key = { db = { saved = {}, musicVolume = 20 } }

-- One module fishing: effects on and full, music down, the player's values kept in its saved.
Sound.Hold(cast, true)
eq(player(), "1 1 0.1", "fishingsound: louder while one module fishes")
eq(cast.db.saved.Sound_MusicVolume, "0.6", "fishingsound: the player's music is kept")

-- A second one joins: nothing kept twice, and the quietest music asked for stays.
Sound.Hold(key, true)
eq(count(key.db.saved), 0, "fishingsound: a second module keeps nothing")
eq(player(), "1 1 0.1", "fishingsound: the quietest music of the two")

-- The first lets go while the second still fishes: the volumes stay, and its values move over.
Sound.Hold(cast, false)
eq(count(cast.db.saved), 0, "fishingsound: the one letting go keeps nothing")
eq(key.db.saved.Sound_SFXVolume, "0.5", "fishingsound: the values move to the one still fishing")
eq(player(), "1 1 0.2", "fishingsound: the music follows the one still fishing")

-- The last lets go: the player's own values come back.
Sound.Hold(key, false)
eq(player(), "0 0.5 0.6", "fishingsound: the player's volumes come back")
eq(count(key.db.saved), 0, "fishingsound: nothing is left kept")

-- Letting go twice, or when nothing holds, changes nothing.
Sound.Hold(key, false)
eq(player(), "0 0.5 0.6", "fishingsound: letting go again changes nothing")

-- Music the player keeps quieter than the slider is left alone, and put back as theirs.
cvars.Sound_MusicVolume = "0.05"
Sound.Hold(cast, true)
eq(cvars.Sound_MusicVolume, "0.05", "fishingsound: quieter music is left alone")
eq(cast.db.saved.Sound_MusicVolume, nil, "fishingsound: quieter music isn't kept")
Sound.Hold(cast, false)
eq(player(), "0 0.5 0.05", "fishingsound: effects back, music untouched")

-- The slider raised past the player's own music while fishing gives theirs back.
cvars.Sound_MusicVolume = "0.3"
Sound.Hold(cast, true)
eq(cvars.Sound_MusicVolume, "0.1", "fishingsound: music down")
cast.db.musicVolume = 40
Sound.Hold(cast, true)
eq(cvars.Sound_MusicVolume, "0.3", "fishingsound: a slider above their music puts theirs back")
cast.db.musicVolume = 10
Sound.Hold(cast, false)
eq(player(), "0 0.5 0.3", "fishingsound: all back after a slider change")

-- In combat everything waits, in order.
inCombat = true
Sound.Hold(cast, true)
Sound.Hold(cast, false)
eq(player(), "0 0.5 0.3", "fishingsound: nothing changes in combat")
inCombat = false
local run = queued
queued = {}
for _, fn in ipairs(run) do
    fn()
end
eq(player(), "0 0.5 0.3", "fishingsound: on and off after combat leaves the player's values")
eq(count(cast.db.saved), 0, "fishingsound: and nothing kept")

-- Two parts of one module (Fishing's), sharing its db and so one `saved`: handing over keeps the
-- values in it while the other still fishes, and the last out puts them back.
local shared = { saved = {}, musicVolume = 10 }
local doubleClick, modeKey = { db = shared }, { db = shared }
cvars.Sound_MusicVolume = "0.6"
Sound.Hold(doubleClick, true)
Sound.Hold(modeKey, true)
Sound.Hold(doubleClick, false)
eq(player(), "1 1 0.1", "fishingsound: parts sharing a db: louder while the other still fishes")
eq(shared.saved.Sound_MusicVolume, "0.6", "fishingsound: the player's values stay kept")
Sound.Hold(modeKey, false)
eq(player(), "0 0.5 0.6", "fishingsound: and come back when the last lets go")
eq(count(shared.saved), 0, "fishingsound: nothing is left kept")

-- The options are the same for every module, the slider under the checkbox.
ns.L.FISHINGSOUND_LOUDER = "Louder Bobber"
local group = Sound.Options({ volume = { added = "1.10.0" } })
local louder, volume = group[1], group[2]
eq(#group, 2, "fishingsound: one group of the two")
eq(louder.added, nil, "fishingsound: extra.volume is the slider's only")
eq(louder.key .. "/" .. louder.slider, "louderBobber/musicVolume", "fishingsound: checkbox with its slider")
eq(volume.requires, "louderBobber", "fishingsound: the slider needs the checkbox")
eq(volume.added, "1.10.0", "fishingsound: the slider can be marked new")
eq(louder.name, "Louder Bobber", "fishingsound: names read when asked")
