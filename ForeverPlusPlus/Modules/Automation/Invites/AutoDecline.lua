-- Invites' Auto Decline (a module of its own, AutoDecline, up to 1.10.0): turns down duel requests,
-- and optionally guild invites and guild charters, as they arrive, closes the popup, and says in
-- chat who asked. Friends and guildmates can be let through duels. Party invites were an option
-- here up to 1.10.0; they're Party Invites' Decline Other Invites now (Invites.lua moves the
-- setting, layout 29).
local _, ns = ...

local format = string.format
local CancelDuel = CancelDuel

local L = ns.L
local Units = ns.Units

local module = ns.modules.Invites:NewPart({
    key = "autoDecline", name = L.AUTODECLINE_TITLE, description = L.AUTODECLINE_DESC,
    section = L.AUTODECLINE_TITLE,
}, {
    autoDecline = false,
    allowFriends = false,
    duels = true,
    guildInvites = false,
    guildCharters = false,
    autoDeclineChat = true,
})
module.quickToggle = "other"
module.chatKey = "autoDeclineChat"

module:AddOptions({
    { key = "duels", name = L.AUTODECLINE_DUELS, description = L.AUTODECLINE_DUELS_DESC },
    { key = "guildInvites", name = L.AUTODECLINE_GUILD_INVITES, description = L.AUTODECLINE_GUILD_INVITES_DESC,
        added = "0.9.0" },
    { key = "guildCharters", name = L.AUTODECLINE_GUILD_CHARTERS, description = L.AUTODECLINE_GUILD_CHARTERS_DESC,
        added = "0.9.0" },
    { key = "allowFriends", name = L.AUTODECLINE_ALLOW_FRIENDS, description = L.AUTODECLINE_ALLOW_FRIENDS_DESC },
    ns.ChatOption({ key = "autoDeclineChat", description = L.AUTODECLINE_CHAT_DESC }),
})

-- The name can't be read (secret) or is missing: say "someone" rather than skip the message.
local function who(name)
    if ns.IsText(name, true) then
        return name
    end
    return L.AUTODECLINE_SOMEONE
end

-- Blizzard shows the duel popup on the same event, before ours runs (it registered first). A duel
-- gives only a name, so friends and guildmates are found by name.
local function onDuel(_, name)
    if module.db.allowFriends and ns.IsText(name)
        and (Units.IsFriendName(name) or Units.IsGuildmateName(name)) then
        return
    end
    CancelDuel()
    ns.ClosePopup("DUEL_REQUESTED")
    module:Print(format(L.AUTODECLINE_DECLINED, who(name)))
end

-- Friends and guildmates aren't let through: a guild invite from a friend is still a guild
-- invite. Blizzard shows the invite (GuildInviteFrame on Mainline, a GUILD_INVITE popup before
-- it) on the same event, before ours runs, so both are closed here.
local function onGuildInvite(_, name)
    if not DeclineGuild then
        return
    end
    DeclineGuild()
    ns.ClosePopup("GUILD_INVITE")
    if GuildInviteFrame then
        ns.ClosePopup(GuildInviteFrame)
    end
    module:Print(format(L.AUTODECLINE_DECLINED_GUILD_INVITE, who(name)))
end

-- PETITION_SHOW also fires when the player opens a charter of their own, so only a guild charter
-- someone else started is closed. Closing it fires PETITION_CLOSED, which hides Blizzard's frame.
local function onPetition()
    if not (GetPetitionInfo and ClosePetition) then
        return
    end
    local petitionType, _, _, _, originator, isOriginator = GetPetitionInfo()
    if petitionType ~= "guild" or isOriginator then
        return
    end
    ClosePetition()
    module:Print(format(L.AUTODECLINE_DECLINED_CHARTER, who(originator)))
end

-- At a fresh login the player isn't in a guild yet when the module turns on, so the roster is
-- asked for again once the guild is known.
local function onGuild()
    if module.db.allowFriends then
        Units.RequestGuildRoster()
    end
end

-- Each kind of request is listened to only while its checkbox is on. Core turns these on and off
-- with the module and its options, so neither OnEnable nor OnOptionChanged has to.
module:OnWhile("duels", { DUEL_REQUESTED = onDuel })
module:OnWhile("guildInvites", { GUILD_INVITE_REQUEST = onGuildInvite })
module:OnWhile("guildCharters", { PETITION_SHOW = onPetition })

function module:OnEnable()
    self:On("PLAYER_GUILD_UPDATE", onGuild)
    if self.db.allowFriends then
        Units.RequestGuildRoster()
    end
end

function module:OnOptionChanged(key)
    if key == "allowFriends" and self.db.allowFriends then
        Units.RequestGuildRoster()
    end
end
