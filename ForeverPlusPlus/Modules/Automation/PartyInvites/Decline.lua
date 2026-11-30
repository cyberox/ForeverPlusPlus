-- Party Invites' Decline Other Invites (Auto Decline's Party Invites up to 1.10.0): turns down the
-- party invites the module doesn't accept, closes the popup, and says in chat who asked. With
-- Except Friends and Guildmates, an invite from one of those is left to the player instead.
--
-- Through ns.GroupInvites as a decliner of its own (this part, not the module), so the module's
-- accepting, an accepter, is asked first whichever turned on first: an invite it accepts or leaves
-- to the player (in a queue, with roles) never gets here. Blizzard's popup is up for an instant and
-- is closed here. An invite let through keeps Blizzard's popup as it is.
local _, ns = ...

local format = string.format
local DeclineGroup = DeclineGroup

local L = ns.L
local GroupInvites, Units = ns.GroupInvites, ns.Units

local parent = ns.modules.AutoAcceptInvites
local module = parent:NewPart({
    key = "declineOthers", name = L.PARTYINVITES_DECLINE, description = L.PARTYINVITES_DECLINE_DESC,
    section = L.PARTYINVITES_DECLINE,
}, {
    declineOthers = false,
    spareFriends = false,
})
module:AddOptions({
    { key = "spareFriends", name = L.AUTODECLINE_ALLOW_FRIENDS, description = L.PARTYINVITES_SPARE_DESC },
})
-- The module's Chat Messages, last, for what both say.
parent.options[#parent.options + 1] = ns.ChatOption({ description = L.PARTYINVITES_CHAT_DESC,
    section = L.SECTION_CHAT })

-- The name can't be read (secret) or is missing: say "someone" rather than skip the message.
local function who(name)
    if ns.IsText(name, true) then
        return name
    end
    return L.AUTODECLINE_SOMEONE
end

local function onInvite(invite)
    if module.db.spareFriends and (GroupInvites.FromFriend(invite) or GroupInvites.FromGuildmate(invite)) then
        return false
    end
    DeclineGroup()
    GroupInvites.Close()
    module:Print(format(L.AUTODECLINE_DECLINED_INVITE, who(invite.name)))
    return true
end

-- At a fresh login the player isn't in a guild yet when the part turns on, so the roster is asked
-- for again once the guild is known.
local function onGuild()
    if module.db.spareFriends then
        Units.RequestGuildRoster()
    end
end

function module:OnEnable()
    GroupInvites.Add(self, GroupInvites.DECLINE, onInvite)
    self:On("PLAYER_GUILD_UPDATE", onGuild)
    onGuild()
end

function module:OnDisable()
    GroupInvites.Remove(self)
end

function module:OnOptionChanged(key)
    if key == "spareFriends" then
        onGuild()
    end
end
