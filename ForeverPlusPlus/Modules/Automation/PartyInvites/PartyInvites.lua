-- Party Invites (Auto Accept Invites up to 1.10.0): joins the party when a friend or a guildmate
-- invites, closes the invite popup once the player is in the group, and says in chat whose invite
-- it was. Its Decline Other Invites part (Decline.lua, Auto Decline's Party Invites up to 1.10.0)
-- turns down the rest.
--
-- Both answer through ns.GroupInvites, each an owner of its own, which asks accepters before
-- decliners whichever turned on first, so a friend's invite is accepted and a stranger's turned
-- down. An invite this module leaves to the player (in a queue, with roles) is taken too, so the
-- decline part doesn't turn it down either.
--
-- Blizzard's PARTY_INVITE popup declines as it hides unless its own Accept was clicked (OnHide in
-- Blizzard_StaticPopup_Game's GameDialogDefs.lua, wow-ui-source's forever branch), and we mustn't
-- write its inviteAccepted field, so it's closed only once the player is in the group, when no
-- invite is left to decline.
--
-- AcceptGroup isn't marked protected in the forever branch's source, and Blizzard's popup calls it
-- from a click. An invite in combat still waits for combat to end (ns.AfterCombat), since whether
-- the client takes it from an event in combat is **Unverified** in game (docs/forever-api.md).
local _, ns = ...

local format, type, next = string.format, type, next
local AcceptGroup, IsInGroup = AcceptGroup, IsInGroup

local L = ns.L
local Store = ns.Store
local GroupInvites, Units = ns.GroupInvites, ns.Units

local module = ns.NewModule("AutoAcceptInvites", L.PARTYINVITES_DESC, {
    enabled = false,
    friends = true,
    guild = false, -- in a big guild not every invite is one to take without looking
    chat = true,
})
module.title = L.PARTYINVITES_TITLE
module.category = "automation"
module.quickToggle = "other"
module.added = "1.10.0"
module.notice = { text = L.NOTICE_WAITS_COMBAT, description = L.AUTOACCEPT_NOTICE_DESC }

-- Decline.lua adds its part, then the Chat Messages checkbox last.
module.options = {
    { key = "friends", name = L.AUTOACCEPT_FRIENDS, description = L.AUTOACCEPT_FRIENDS_DESC },
    { key = "guild", name = L.AUTOACCEPT_GUILD, description = L.AUTOACCEPT_GUILD_DESC },
}

-- Layout 16: Auto Decline's Party Invites checkbox is this module's Decline Other Invites part,
-- and its Except Friends and Guildmates, for party invites, the part's own checkbox (Auto Decline
-- keeps its own, for duels). The module is on when Auto Accept Invites was, or Auto Decline was
-- with Party Invites on. A player who only declined must not start accepting: with Auto Accept
-- Invites off, Friends and Guildmates go off, so only the declining goes on.
Store.Move(16, function(root)
    local accept = Store.Was(root, "AutoAcceptInvites", "enabled", false, { off = false })
    local decline = Store.Was(root, "AutoDecline", "enabled", false, { off = false })
        and Store.Was(root, "AutoDecline", "partyInvites", false)
    local spare = Store.Was(root, "AutoDecline", "allowFriends", false)
    local on = accept or decline
    Store.Put(root, "AutoAcceptInvites", "enabled", on and true or false)
    if on then
        if not accept then
            Store.Put(root, "AutoAcceptInvites", "friends", false)
            Store.Put(root, "AutoAcceptInvites", "guild", false)
        end
        Store.Put(root, "AutoAcceptInvites", "declineOthers", decline and true or false)
        if decline then
            Store.Put(root, "AutoAcceptInvites", "spareFriends", spare and true or false)
        end
    end
    local old = root.settings.AutoDecline
    if type(old) == "table" then
        old.partyInvites = nil
        if next(old) == nil then
            root.settings.AutoDecline = nil
        end
    end
end)
Store.OptionMoved("AutoDecline", "partyInvites", "AutoAcceptInvites", "declineOthers")

-- How long to wait for the group after accepting. Past it, the popup is left to the player.
local JOIN_WAIT = 10

local timer = ns.Frames.Timer(module)
local pending -- { name = inviter or nil, accepted = boolean } from the invite until the player joins

local function who(name)
    return name or L.AUTOACCEPT_SOMEONE
end

local onRoster, onCancel

local function stop()
    pending = nil
    timer:Cancel()
    module:Off("GROUP_ROSTER_UPDATE", onRoster)
    module:Off("PARTY_INVITE_CANCEL", onCancel)
end

-- The player is in the group: the invite is used up, so closing the popup declines nothing.
function onRoster()
    if not (pending and pending.accepted and ns.IsTrue(IsInGroup())) then
        return
    end
    local name = pending.name
    stop()
    GroupInvites.Close()
    module:Print(format(L.AUTOACCEPT_JOINED, who(name)))
end

-- The inviter took it back, or it timed out.
function onCancel()
    stop()
end

local function accept()
    if not (module.enabled and pending) or pending.accepted then
        return
    end
    -- The player answered the popup themselves while combat lasted.
    if ns.IsTrue(IsInGroup()) then
        stop()
        return
    end
    pending.accepted = true
    module:On("GROUP_ROSTER_UPDATE", onRoster)
    AcceptGroup()
    timer:Start(JOIN_WAIT, stop)
end

local function onInvite(invite)
    local db = module.db
    local known = (db.friends and GroupInvites.FromFriend(invite))
        or (db.guild and GroupInvites.FromGuildmate(invite))
    if not known then
        return false
    end
    -- A group finder invite asks for a role, and one into a quest session opens a window of its
    -- own: both are the player's to answer.
    if invite.roles or invite.questSession then
        return true
    end
    if GroupInvites.WouldLeaveQueue() then
        module:Print(format(L.AUTOACCEPT_QUEUED, who(invite.name)))
        return true
    end
    stop()
    pending = { name = invite.name, accepted = false }
    module:On("PARTY_INVITE_CANCEL", onCancel)
    ns.AfterCombat(accept)
    return true
end

-- At a fresh login the player isn't in a guild yet when the module turns on, so the roster (for
-- an invite whose GUID can't be read) is asked for again once the guild is known.
local function onGuild()
    if module.db.guild then
        Units.RequestGuildRoster()
    end
end

function module:OnEnable()
    GroupInvites.Add(self, GroupInvites.ACCEPT, onInvite)
    self:On("PLAYER_GUILD_UPDATE", onGuild)
    onGuild()
end

function module:OnDisable()
    GroupInvites.Remove(self)
    stop()
end

function module:OnOptionChanged(key)
    if key == "guild" then
        onGuild()
    end
end
