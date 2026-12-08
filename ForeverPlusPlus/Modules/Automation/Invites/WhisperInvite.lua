-- Invites' Whisper Invite (a module of its own, WhisperInvite, up to 1.10.0): invites a player to
-- the group when they whisper "inv" (or "invite", or the player's own keyword), if they're someone
-- the From setting allows and the player may invite. WhisperRules.lua has the rules; this file
-- reads the whisper and the group, and invites.
--
-- A whisper's text, sender, and GUID are secret while chat is locked down
-- (SecretInChatMessagingLockdown in the forever branch's ChatInfoDocumentation.lua: an encounter,
-- a PvP match, a dungeon or raid map), and one we can't read is left alone. Nothing is whispered
-- back: an addon that sends words in the player's name is a bigger step than one that invites.
--
-- A full party is left alone unless Convert to Raid is on. Then the party is made a raid, and the
-- invite goes once the game says it's a raid (GROUP_ROSTER_UPDATE), or not at all after a moment.
local _, ns = ...

local format, match, type, wipe = string.format, string.match, type, wipe
local GetTime, IsInRaid = GetTime, IsInRaid

local L = ns.L
local GroupInvites, Units = ns.GroupInvites, ns.Units

local module = ns.modules.Invites:NewPart({
    key = "whisperInvite", name = L.WHISPERINVITE_TITLE, description = L.WHISPERINVITE_DESC,
    section = L.WHISPERINVITE_TITLE,
}, {
    whisperInvite = false, -- it acts on other players' messages
    from = "known",
    keyword = "", -- the player's own, besides inv and invite; set with the button
    convert = false, -- most quests don't count kills or loot in a raid group
    whisperInviteChat = "global",
})
module.quickToggle = "other"
module.added = "1.10.0"
module.chatKey = "whisperInviteChat"
local internal = ns.modules.Invites.internal.whisperInvite

module:AddOptions({
    {
        key = "from",
        name = L.WHISPERINVITE_FROM,
        description = L.WHISPERINVITE_FROM_DESC,
        choices = {
            { "known", L.WHISPERINVITE_FROM_KNOWN },
            { "friends", L.WHISPERINVITE_FROM_FRIENDS },
            { "anyone", L.WHISPERINVITE_FROM_ANYONE },
        },
    },
    { key = "convert", name = L.WHISPERINVITE_CONVERT, description = L.WHISPERINVITE_CONVERT_DESC },
    ns.ChatOption({ key = "whisperInviteChat", description = L.WHISPERINVITE_CHAT_DESC }),
})

local function setKeyword(text)
    local keyword = match(text or "", "^%s*(.-)%s*$") or ""
    -- Blank goes back to none: a setting put back sets nil, never the default.
    module.db.keyword = keyword ~= "" and keyword or nil
    if keyword ~= "" then
        ns.Print(format(L.WHISPERINVITE_KEYWORD_SET, keyword))
    else
        ns.Print(L.WHISPERINVITE_KEYWORD_CLEARED)
    end
end

module.actions = {
    {
        name = L.WHISPERINVITE_KEYWORD,
        button = L.WHISPERINVITE_KEYWORD_BUTTON,
        description = L.WHISPERINVITE_KEYWORD_DESC,
        fn = function()
            ns.Prompt("WHISPERINVITE_KEYWORD", L.WHISPERINVITE_KEYWORD_PROMPT, module.db.keyword or "",
                setKeyword)
        end,
    },
}

-- How long a party made a raid waits for the game to say so before the invite is dropped.
local CONVERT_WAIT = 5

local seen = {} -- sender (lowercased) -> when they were last answered, this session
local timer = ns.Frames.Timer(module)
local converting -- { invite = fn, name = string } while a party is being made a raid

local function stopConverting()
    converting = nil
    timer:Cancel()
    module:Off("GROUP_ROSTER_UPDATE", internal.OnRoster)
end

function internal.OnRoster()
    if not (converting and ns.IsTrue(IsInRaid())) then
        return
    end
    local pending = converting
    stopConverting()
    pending.invite()
    module:Print(format(L.WHISPERINVITE_CONVERTED, pending.name))
end

-- The line an invite sent says in chat.
local function invitedText(name)
    return format(L.WHISPERINVITE_INVITED, name)
end

-- The Settings page's example: a made-up player whispered and was invited.
function module:example()
    return invitedText(ns.Previews.SPEAKERS[3].name)
end

-- Whether the player named `name` (as the group knows them: no realm on the player's own) is in
-- the group already.
local function inGroup(name)
    return Units.InGroup(Ambiguate and Ambiguate(name, "none") or name)
end

-- Answers a whisper that asked, from `name`, whom `invite()` invites.
local function answer(name, friend, guildmate, invite)
    local db = module.db
    if not internal.Allowed(db.from, friend, guildmate) then
        return
    end
    if not internal.Answer(seen, ns.Text.Lower(name), GetTime()) then
        return
    end
    local group = GroupInvites.Group()
    local here = ns.Instances.Here()
    local action, reason = internal.Decide({
        member = group.group and inGroup(name),
        pvp = here == "pvp" or here == "arena",
        canInvite = GroupInvites.CanInvite(),
        group = group.group,
        raid = group.raid,
        leader = group.leader,
        full = group.full,
        convert = db.convert,
    })
    local shown = match(name, "^([^%-]+)") or name
    if action == "invite" then
        invite()
        module:Print(invitedText(shown))
    elseif action == "convert" then
        if GroupInvites.ConvertToRaid() then
            stopConverting()
            converting = { invite = invite, name = shown }
            module:On("GROUP_ROSTER_UPDATE", internal.OnRoster)
            timer:Start(CONVERT_WAIT, stopConverting)
        else
            module:Print(format(L.WHISPERINVITE_FULL, shown))
        end
    elseif reason == "full" then
        module:Print(format(L.WHISPERINVITE_FULL, shown))
    end
end

-- CHAT_MSG_WHISPER: text, playerName ("Name-Realm"), ..., guid (the 12th).
local function onWhisper(_, text, sender, _, _, _, _, _, _, _, _, _, guid)
    if not (ns.IsText(sender, true) and internal.Asks(ns.IsText(text) and text or nil, module.db.keyword)) then
        return
    end
    local readableGuid = ns.IsText(guid, true) and guid or nil
    local friend = Units.IsFriendGUID(readableGuid) or Units.IsFriendName(sender)
    local guildmate = Units.IsGuildmateGUID(readableGuid) or Units.IsGuildmateName(sender)
    answer(sender, friend, guildmate, function()
        GroupInvites.Invite(sender)
    end)
end

-- CHAT_MSG_BN_WHISPER: the same, with bnSenderID (the 13th) in place of a character. A Battle.net
-- friend is invited only while they play WoW on this game's realm, the character they're on.
local function onBattleNetWhisper(_, text, _, _, _, _, _, _, _, _, _, _, _, bnSenderID)
    if not (ns.IsNumber(bnSenderID) and internal.Asks(ns.IsText(text) and text or nil, module.db.keyword)) then
        return
    end
    local info = C_BattleNet and C_BattleNet.GetAccountInfoByID and C_BattleNet.GetAccountInfoByID(bnSenderID)
    local game = type(info) == "table" and info.gameAccountInfo
    if not (type(game) == "table" and ns.IsTrue(game.isOnline) and ns.IsText(game.characterName, true)
        and ns.IsNumber(game.gameAccountID)) then
        return
    end
    if BNET_CLIENT_WOW and game.clientProgram ~= BNET_CLIENT_WOW then
        return
    end
    local realm = GetRealmName and GetRealmName()
    if ns.IsText(game.realmName, true) and ns.IsText(realm, true) and game.realmName ~= realm then
        return
    end
    local name, id = game.characterName, game.gameAccountID
    answer(name, true, false, function()
        GroupInvites.InviteGameAccount(id, name)
    end)
end

-- At a fresh login the player isn't in a guild yet when the module turns on, so the roster (for a
-- whisper whose GUID can't be read) is asked for again once the guild is known.
local function onGuild()
    if module.db.from ~= "friends" then
        Units.RequestGuildRoster()
    end
end

function module:OnEnable()
    self:On("CHAT_MSG_WHISPER", onWhisper)
    if ns.HasEvent("CHAT_MSG_BN_WHISPER") then
        self:On("CHAT_MSG_BN_WHISPER", onBattleNetWhisper)
    end
    self:On("PLAYER_GUILD_UPDATE", onGuild)
    onGuild()
end

function module:OnDisable()
    stopConverting()
    wipe(seen)
end

function module:OnOptionChanged(key)
    if key == "from" then
        onGuild()
    end
end
