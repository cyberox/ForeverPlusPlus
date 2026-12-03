-- Invites: answering what other players ask of you, in parts: Party Invites (accepting a friend's
-- or guildmate's party invite, and turning down the rest), Whisper Invite (inviting whoever
-- whispers for one), and Auto Decline (duels, guild invites, and guild charters turned down). Each
-- part is a file in this folder, written as the module it was.
--
-- Up to 1.10.0 these were three modules, AutoAcceptInvites, WhisperInvite, and AutoDecline, and
-- declining party invites was Auto Decline's Party Invites checkbox. The move below (layout 29)
-- gives each old module's on/off to its part and its settings to this module.
local _, ns = ...

local type = type

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("Invites", L.INVITES_DESC, {
    enabled = true,
})
module.title = L.INVITES_TITLE
module.category = "automation"
-- No `added`: its parts are older than it.

-- Each part's own shared table, by its checkbox's key, for its files to share.
module.internal = { partyInvites = {}, whisperInvite = {} }

-- Layout 29: the three modules become this one's parts, each with its own Chat Messages.
--
-- First, Auto Decline's Party Invites checkbox as 1.10.0 had it becomes Party Invites' Decline
-- Other Invites, and its Except Friends and Guildmates, for party invites, that option's own
-- (Auto Decline keeps its own, for duels). Party Invites is on when Auto Accept Invites was, or
-- Auto Decline was with Party Invites on. A player who only declined must not start accepting:
-- with Auto Accept Invites off, Friends and Guildmates go off, so only the declining goes on.
Store.Move(29, function(root, db)
    local settings = type(root.settings) == "table" and root.settings or {}
    local old = settings.AutoDecline
    if type(old) == "table" and old.partyInvites ~= nil then
        local off = { off = false }
        local accept = Store.Was(root, "AutoAcceptInvites", "enabled", false, off)
        local decline = Store.Was(root, "AutoDecline", "enabled", false, off) and old.partyInvites
        old.partyInvites = nil
        if decline then
            local own = type(settings.AutoAcceptInvites) == "table" and settings.AutoAcceptInvites or {}
            settings.AutoAcceptInvites = own
            if not accept then
                own.enabled, own.friends = true, false
                if own.guild then
                    own.guild = false
                end
            end
            own.declineOthers = true
            if old.allowFriends then
                own.spareFriends = true
            end
        end
    end
    Store.MergeParts(root, "Invites", {
        { old = "AutoAcceptInvites", part = "partyInvites", default = false,
            keys = { "friends", "guild", "declineOthers", "spareFriends", partyInvitesChat = "chat" } },
        { old = "WhisperInvite", part = "whisperInvite", default = false,
            keys = { "from", "keyword", "convert", whisperInviteChat = "chat" } },
        { old = "AutoDecline", part = "autoDecline", default = false,
            keys = { "duels", "guildInvites", "guildCharters", "allowFriends", autoDeclineChat = "chat" } },
    }, db)
end)
Store.ModuleMoved("AutoAcceptInvites", { module = "Invites", part = "partyInvites",
    title = "PARTYINVITES_TITLE", description = "PARTYINVITES_DESC",
    options = { friends = "friends", guild = "guild", chat = "partyInvitesChat" } })
Store.ModuleMoved("WhisperInvite", { module = "Invites", part = "whisperInvite",
    title = "WHISPERINVITE_TITLE", description = "WHISPERINVITE_DESC",
    options = { from = "from", convert = "convert", chat = "whisperInviteChat" } })
Store.ModuleMoved("AutoDecline", { module = "Invites", part = "autoDecline",
    title = "AUTODECLINE_TITLE", description = "AUTODECLINE_DESC",
    options = { duels = "duels", guildInvites = "guildInvites", guildCharters = "guildCharters",
        allowFriends = "allowFriends", chat = "autoDeclineChat", partyInvites = "declineOthers" } })
