-- Chat Sounds: a sound when someone else writes in guild, officer, party, or raid chat, or whispers
-- the player, each kind a checkbox with its own sound. Blizzard's chat plays its own sound for a
-- whisper (TELL_MESSAGE, in its chat frame's message handler) and nothing turns that off, so while
-- Whispers is on that sound is muted (ns.Sounds.MuteWhisper) and the one picked plays instead.
local _, ns = ...

local GetTime, UnitGUID = GetTime, UnitGUID

local L = ns.L

local module = ns.NewModule("ChatSounds", L.CHATSOUNDS_DESC, {
    enabled = false,
    guild = true,
    officer = false,
    party = false,
    raid = false,
    whisper = false,
    -- Keys of ns.Sounds.CHOICES.
    guildSound = "whisper",
    officerSound = "gm",
    partySound = "whisper",
    raidSound = "whisper",
    whisperSound = "readycheck",
})
module.title = L.CHATSOUNDS_TITLE
module.category = "chat"
module.added = "1.9.0"

-- Each kind of chat: its checkbox's key (its dropdown's is that with "Sound"), and its events.
local KINDS = {
    { key = "guild", events = { "CHAT_MSG_GUILD" } },
    { key = "officer", events = { "CHAT_MSG_OFFICER" } },
    { key = "party", events = { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER" } },
    { key = "raid", events = { "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER" } },
    -- Whispers to the player, from a character or a Battle.net friend (the ones the game's own
    -- sound plays for), never the player's own, which are _INFORM.
    { key = "whisper", events = { "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER" }, added = "1.11.0" },
}

module.options = {}
for _, kind in ipairs(KINDS) do
    local upper = kind.key:upper()
    module.options[#module.options + 1] = {
        key = kind.key,
        name = L["CHATSOUNDS_" .. upper],
        description = L["CHATSOUNDS_" .. upper .. "_DESC"],
        added = kind.added,
    }
    module.options[#module.options + 1] = ns.Sounds.Option(kind.key .. "Sound",
        { description = L.CHATSOUNDS_SOUND_DESC, requires = kind.key, added = kind.added })
end

-- Seconds after a sound before the next, so a burst of lines plays one.
local THROTTLE = 2

-- When each kind may sound again: the chats share one, and whispers have their own, so a whisper
-- just after a guild line, which the game's own sound no longer marks, is still heard.
local quietUntil = { chat = 0, whisper = 0 }

-- Plays `key`'s sound for a line from someone else. A line whose sender can't be read (secret, in
-- an encounter) counts as someone else's.
local function heard(key, guid)
    if ns.IsText(guid, true) and guid == UnitGUID("player") then
        return
    end
    local now, group = GetTime(), key == "whisper" and "whisper" or "chat"
    if now < quietUntil[group] then
        return
    end
    quietUntil[group] = now + THROTTLE
    ns.Sounds.Play(module.db[key .. "Sound"])
end

for _, kind in ipairs(KINDS) do
    local key = kind.key
    -- A chat event's twelfth value is its sender's GUID.
    local function onMessage(_, _, _, _, _, _, _, _, _, _, _, _, guid)
        heard(key, guid)
    end
    local events = {}
    for _, event in ipairs(kind.events) do
        events[event] = onMessage
    end
    module:OnWhile(key, events)
end

-- The game's whisper sound is muted while Whispers is on.
local function muteWhisper(on)
    ns.Sounds.MuteWhisper(module.name, on)
end

function module:OnEnable()
    muteWhisper(self.db.whisper)
end

function module:OnDisable()
    muteWhisper(false)
end

function module:OnOptionChanged(key)
    if key == "whisper" then
        muteWhisper(self.enabled and self.db.whisper)
    elseif key:find("Sound$") then
        ns.Sounds.Play(self.db[key]) -- hear the one picked
    end
end
