-- Sounds: the Sound dropdown's choices and playing the one picked.
local T = ...
local ns, eq = T.ns, T.eq

local played = {}
SOUNDKIT = { RAID_WARNING = 8959 }
PlaySound = function(id, channel)
    played[#played + 1] = id .. ":" .. channel
end
T.load("Lib/Sounds")
local Sounds = ns.Sounds

eq(Sounds.CHOICES[1][1], "off", "sounds: Off comes first")
local named = true
for _, choice in ipairs(Sounds.CHOICES) do
    named = named and type(choice[2]) == "string"
end
eq(named, true, "sounds: every choice has a name")

-- The dropdown every module's Sound option is.
local option = Sounds.Option("sound", { description = "what it's for", added = "1.0.0" })
eq(option.key .. ":" .. option.name .. ":" .. option.added, "sound:" .. ns.L.SOUND_NAME .. ":1.0.0",
    "option: named Sound, with what the module adds")
eq(option.choices, Sounds.CHOICES, "option: every choice, Off among them")
eq(option.description, "what it's for " .. ns.L.SOUND_PICK_PLAYS, "option: the shared last sentence")
local under = Sounds.Option("kind", { description = "which", requires = "sound", name = "Entering Sound" })
eq(under.name, "Entering Sound", "option: a name of its own when given")
eq(under.choices[1][1] ~= "off" and #under.choices, #Sounds.CHOICES - 1,
    "option: no Off under a checkbox that already turns it off")

Sounds.Play("raidwarning")
eq(played[1], "8959:Master", "sounds: plays on the Master channel")
Sounds.Play("off")
Sounds.Play("gm") -- not in this client's SOUNDKIT
Sounds.Play(nil)
eq(#played, 1, "sounds: nothing for off, a missing kit, or nil")

-- The game's whisper sound, muted while any module asks.
local calls = {}
MuteSoundFile = function(file) calls[#calls + 1] = "mute:" .. file end
UnmuteSoundFile = function(file) calls[#calls + 1] = "unmute:" .. file end
SOUNDKIT.TELL_MESSAGE = 3081
Sounds.MuteWhisper("A", true)
Sounds.MuteWhisper("B", true)
eq(table.concat(calls, ","), "mute:567421", "whisper: muted once, however many ask")
Sounds.MuteWhisper("A", false)
eq(#calls, 1, "whisper: stays muted while one still asks")
Sounds.Play("whisper")
eq(table.concat(calls, ",", 2), "unmute:567421,mute:567421", "whisper: our own Whisper unmuted to play")
eq(played[#played], "3081:Master", "whisper: and played")
Sounds.Play("raidwarning")
eq(#calls, 3, "whisper: other sounds leave the mute alone")
Sounds.MuteWhisper("B", false)
eq(calls[#calls], "unmute:567421", "whisper: unmuted when the last lets go")
Sounds.MuteWhisper("B", false)
eq(#calls, 4, "whisper: letting go twice does nothing")

-- With PlaySoundFile, the kit's file at full volume (a kit's own volume can be half).
PlaySoundFile = function(file, channel)
    played[#played + 1] = "file:" .. file .. ":" .. channel
end
SOUNDKIT.UI_GARRISON_ARCHITECT_TABLE_BUILDING_PLACEMENT_ERROR = 47355
Sounds.Play("buzz")
eq(played[#played], "file:567415:Master", "file: Error Buzz's file, on the Master channel")
local before = #played
Sounds.Play("gm") -- not in this client's SOUNDKIT
eq(#played, before, "file: nothing for a kit this client doesn't have")
PlaySoundFile = nil
