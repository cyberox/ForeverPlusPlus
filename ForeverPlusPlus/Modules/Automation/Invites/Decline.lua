-- Party Invites' Decline Other Invites (Auto Decline's Party Invites up to 1.10.0): turns down the
-- party invites the part doesn't accept, closes the popup, and says in chat who asked. With
-- Except Friends and Guildmates, an invite from one of those is left to the player instead.
--
-- Through ns.GroupInvites as a decliner of its own (`owner`, not the part), so the part's
-- accepting, an accepter, is asked first whichever turned on first: an invite it accepts or leaves
-- to the player (in a queue, with roles) never gets here. Blizzard's popup is up for an instant and
-- is closed here. An invite let through keeps Blizzard's popup as it is.
local _, ns = ...

local format = string.format
local DeclineGroup = DeclineGroup

local L = ns.L
local GroupInvites = ns.GroupInvites

local module = ns.modules.Invites.partsByKey.partyInvites
local internal = ns.modules.Invites.internal.partyInvites

-- ns.GroupInvites asks an owner only while its `enabled` is true.
local owner = { enabled = false }

-- The name can't be read (secret) or is missing: say "someone" rather than skip the message.
local function who(name)
    if ns.IsText(name, true) then
        return name
    end
    return L.AUTODECLINE_SOMEONE
end

---The line an invite turned down says in chat, for the part's example too.
---@param name string?
---@return string
function internal.DeclinedText(name)
    return format(L.AUTODECLINE_DECLINED_INVITE, who(name))
end

local function onInvite(invite)
    if module.db.spareFriends and (GroupInvites.FromFriend(invite) or GroupInvites.FromGuildmate(invite)) then
        return false
    end
    DeclineGroup()
    GroupInvites.Close()
    module:Print(internal.DeclinedText(invite.name))
    return true
end

---Starts or stops the declining: on while Party Invites and its Decline Other Invites are.
---@param on boolean?
function internal.SetDecline(on)
    on = on and true or false
    if on == owner.enabled then
        return
    end
    owner.enabled = on
    if on then
        GroupInvites.Add(owner, GroupInvites.DECLINE, onInvite)
    else
        GroupInvites.Remove(owner)
    end
end
