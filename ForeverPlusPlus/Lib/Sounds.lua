-- Sounds: the alert sounds a module's Sound dropdown offers (Error Catcher, Durability Warning,
-- Flight Timer, Combat Alert), so each offers the same choices under the same names, the
-- dropdown itself (Sounds.Option), and playing the one picked. And the game's own whisper sound,
-- muted while a module plays one of these for whispers in its place (Sounds.MuteWhisper).
local _, ns = ...

local L = ns.L

local Sounds = {}
ns.Sounds = Sounds

-- Blizzard's own error and alert sounds, by SOUNDKIT name (SoundKitConstants.lua, `forever`
-- branch), read when played since a patch can drop one (it then plays nothing). The keys are
-- what modules save, so keep them.
local KITS = {
    buzz = "UI_GARRISON_ARCHITECT_TABLE_BUILDING_PLACEMENT_ERROR",
    denied = "LFG_DENIED",
    horn = "UI_GARRISON_TOAST_INVASION_ALERT",
    boss = "RAID_BOSS_EMOTE_WARNING",
    raidwarning = "RAID_WARNING",
    gm = "GM_CHAT_WARNING",
    alarm = "ALARM_CLOCK_WARNING_3",
    whisper = "TELL_MESSAGE",
    readycheck = "READY_CHECK",
}

-- Key, then name, as a dropdown's `choices` take them, "off" first.
Sounds.CHOICES = {
    { "off", L.SOUND_OFF },
    { "buzz", L.SOUND_BUZZ },
    { "denied", L.SOUND_DENIED },
    { "horn", L.SOUND_HORN },
    { "boss", L.SOUND_BOSS },
    { "raidwarning", L.SOUND_RAIDWARNING },
    { "gm", L.SOUND_GM },
    { "alarm", L.SOUND_ALARM },
    { "whisper", L.SOUND_WHISPER },
    { "readycheck", L.SOUND_READYCHECK },
}

---The choices without "off", for a dropdown under a checkbox that already turns the sound off.
---@return table[] choices
function Sounds.Sounds()
    local list = {}
    for i = 2, #Sounds.CHOICES do
        list[#list + 1] = Sounds.CHOICES[i]
    end
    return list
end

---A module's Sound dropdown, so each is named and filled alike. Its default in the module's
---defaults is a key of Sounds.CHOICES. Under a checkbox that already turns the sound off
---(`extra.requires`), it leaves Off out. Its description ends with the one sentence every Sound
---dropdown has, that picking a sound plays it, so the module's own needn't say so.
---@param key string the option's key
---@param extra table its `description`, and more option fields (`requires`, `added`, `section`, a
---`name` of its own)
---@return table option
function Sounds.Option(key, extra)
    local option = ns.OptionWith({ key = key, name = L.SOUND_NAME }, extra)
    option.choices = option.requires and Sounds.Sounds() or Sounds.CHOICES
    option.description = option.description and option.description .. " " .. L.SOUND_PICK_PLAYS
        or L.SOUND_PICK_PLAYS
    return option
end

-- The game's own whisper sound. Blizzard's chat plays TELL_MESSAGE for every whisper and Battle.net
-- whisper, with no setting to stop it (ChatFrameMixin's message handler, Mainline's
-- ChatFrameOverrides.lua, wow-ui-source `forever` branch, checked 2026-12-01). A module that plays
-- a sound of the player's choosing for whispers mutes it instead: that kit is this one file
-- (SoundKitEntry, kit 3081, build 1.60.1.71139, wago.tools), which MuteSoundFile silences
-- however it's played until UnmuteSoundFile. Our own Whisper choice is that file too, so it's
-- unmuted for the moment it's played (see Play).
local WHISPER_FILE = 567421
local whisperHolds = {} -- who mutes the game's whisper sound: a module's name -> true
local whisperMuted = false

---Mutes the game's own whisper sound while any holder asks, for a module that plays its own sound
---for whispers. Nothing on a client without MuteSoundFile.
---@param holder string who asks, a module's name
---@param mute boolean
function Sounds.MuteWhisper(holder, mute)
    whisperHolds[holder] = mute and true or nil
    local want = next(whisperHolds) ~= nil
    if want == whisperMuted or not (MuteSoundFile and UnmuteSoundFile) then
        return
    end
    whisperMuted = want
    if want then
        MuteSoundFile(WHISPER_FILE)
    else
        UnmuteSoundFile(WHISPER_FILE)
    end
end

---Plays the sound `key` (a key of Sounds.CHOICES) on the Master channel, so it's heard with
---sound effects off. Nothing for "off", or a sound this client doesn't have.
---@param key string?
function Sounds.Play(key)
    local kit = key and KITS[key]
    local id = kit and SOUNDKIT and SOUNDKIT[kit]
    if not (id and PlaySound) then
        return
    end
    local muted = key == "whisper" and whisperMuted
    if muted then
        UnmuteSoundFile(WHISPER_FILE)
    end
    PlaySound(id, "Master")
    if muted then
        MuteSoundFile(WHISPER_FILE)
    end
end
