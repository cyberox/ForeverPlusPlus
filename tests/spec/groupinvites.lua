-- GroupInvites: party invites answered by more than one module. Accepters are asked before
-- decliners whichever was added first, the first that takes an invite ends it, the event is heard
-- only while someone answers, and the event's values are read where Blizzard reads them, with a
-- secret one counting as unknown.
local T = ...
local ns, eq, game = T.ns, T.eq, T.game

local SECRET = "<secret>"
game.secret = SECRET

-- Ann is a friend by GUID, Bob a guildmate by GUID, Cy a friend by name only (no GUID).
C_FriendList = {
    IsFriend = function(guid) return guid == "Player-1-ANN" end,
    GetNumFriends = function() return 1 end,
    GetFriendInfoByIndex = function() return { name = "Cy" } end,
}
IsGuildMember = function(guid) return guid == "Player-1-BOB" end
IsInGuild = function() return false end
T.load("Lib/Units", ns)

local listening = {}
function ns.On(event, fn) listening[event] = fn end
function ns.Off(event, fn)
    if listening[event] == fn then
        listening[event] = nil
    end
end
local closed = {}
function ns.ClosePopup(which)
    closed[#closed + 1] = which
    return true
end
T.load("Lib/GroupInvites", ns)
local GroupInvites = ns.GroupInvites

-- PARTY_INVITE_REQUEST as the client fires it: name, tank, healer, damage, isXRealm, isXShard,
-- allowMultipleRoles, inviterGuid, isQuestSessionActive.
local function invite(name, guid, tank, quest)
    listening.PARTY_INVITE_REQUEST("PARTY_INVITE_REQUEST", name, tank, false, false, false, false,
        true, guid, quest)
end

eq(listening.PARTY_INVITE_REQUEST, nil, "invites: nothing heard before anyone answers")

local heard = {}
local decliner = { enabled = true }
local accepter = { enabled = true }
local takes = { accept = true, decline = true }
GroupInvites.Add(decliner, GroupInvites.DECLINE, function(i)
    heard[#heard + 1] = "decline"
    heard.last = i
    return takes.decline
end)
GroupInvites.Add(accepter, GroupInvites.ACCEPT, function(i)
    heard[#heard + 1] = "accept"
    heard.last = i
    return takes.accept
end)
eq(type(listening.PARTY_INVITE_REQUEST), "function", "invites: heard once someone answers")

invite("Ann", "Player-1-ANN")
T.same(heard, { "accept", last = heard.last }, "invites: the accepter first, and it ends the invite")
eq(heard.last.guid, "Player-1-ANN", "invites: the GUID is the eighth value")
eq(heard.last.name, "Ann", "invites: the name")
eq(heard.last.roles, false, "invites: no roles")
eq(heard.last.questSession, false, "invites: no quest session")

heard = {}
takes.accept = false
invite("Zed", "Player-1-ZED")
T.same(heard, { "accept", "decline", last = heard.last }, "invites: a stranger goes on to the decliner")

heard = {}
accepter.enabled = false
invite("Zed", "Player-1-ZED")
T.same(heard, { "decline", last = heard.last }, "invites: an owner that's off isn't asked")
accepter.enabled = true

heard = {}
invite(SECRET, SECRET, SECRET, SECRET)
eq(heard.last.name, nil, "invites: a secret name is unknown")
eq(heard.last.guid, nil, "invites: a secret GUID is unknown")
eq(heard.last.roles, true, "invites: a secret role flag counts as roles")
eq(heard.last.questSession, true, "invites: a secret quest flag counts as a quest session")

-- Who the invite is from.
eq(GroupInvites.FromFriend({ name = "Ann", guid = "Player-1-ANN" }), true, "invites: a friend by GUID")
eq(GroupInvites.FromFriend({ name = "Cy" }), true, "invites: a friend by name")
eq(GroupInvites.FromFriend({ name = "Bob", guid = "Player-1-BOB" }), false, "invites: a guildmate isn't a friend")
eq(GroupInvites.FromGuildmate({ name = "Bob", guid = "Player-1-BOB" }), true, "invites: a guildmate by GUID")
eq(GroupInvites.FromGuildmate({ name = "Zed", guid = "Player-1-ZED" }), false, "invites: a stranger")
eq(GroupInvites.FromFriend({}), false, "invites: nothing known is no one")

-- Queues: Blizzard's check when it's there, an error counting as a queue.
WillAcceptInviteRemoveQueues = function() return false end
eq(GroupInvites.WouldLeaveQueue(), false, "queues: none")
WillAcceptInviteRemoveQueues = function() return true end
eq(GroupInvites.WouldLeaveQueue(), true, "queues: one")
WillAcceptInviteRemoveQueues = function() error("broken") end
eq(GroupInvites.WouldLeaveQueue(), true, "queues: an error counts as a queue")
WillAcceptInviteRemoveQueues = function() return SECRET end
eq(GroupInvites.WouldLeaveQueue(), true, "queues: a hidden answer counts as a queue")
WillAcceptInviteRemoveQueues = nil
eq(GroupInvites.WouldLeaveQueue(), false, "queues: a client without the check has none")

-- Closing both popups.
LFGInvitePopup = {}
eq(GroupInvites.Close(), true, "close: closed")
T.same(closed, { "PARTY_INVITE", LFGInvitePopup }, "close: Blizzard's popup and the group finder's")

-- Adding again replaces, and the event stops with the last answer.
GroupInvites.Add(decliner, GroupInvites.DECLINE, function() return true end)
GroupInvites.Remove(accepter)
eq(type(listening.PARTY_INVITE_REQUEST), "function", "invites: still heard with one left")
GroupInvites.Remove(decliner)
eq(listening.PARTY_INVITE_REQUEST, nil, "invites: not heard once no one answers")

-- Sending invites --------------------------------------------------------------------------------

local group = { inGroup = false, raid = false, leader = false, assistant = false, count = 0 }
IsInGroup = function() return group.inGroup end
IsInRaid = function() return group.raid end
UnitIsGroupLeader = function() return group.leader end
UnitIsGroupAssistant = function() return group.assistant end
GetNumGroupMembers = function() return group.count end

-- Without C_PartyInfo.CanInvite, from the group.
C_PartyInfo = {}
eq(GroupInvites.CanInvite(), true, "send: out of a group")
group.inGroup, group.count = true, 3
eq(GroupInvites.CanInvite(), false, "send: in a party, not its leader")
group.leader = true
eq(GroupInvites.CanInvite(), true, "send: the party's leader")
group.leader, group.raid, group.assistant = false, true, true
eq(GroupInvites.CanInvite(), true, "send: a raid assistant")
group.assistant = SECRET
eq(GroupInvites.CanInvite(), false, "send: a hidden answer is no")
group.assistant = false

-- With it, its answer.
C_PartyInfo.CanInvite = function() return true end
eq(GroupInvites.CanInvite(), true, "send: CanInvite says yes")
C_PartyInfo.CanInvite = function() return SECRET end
eq(GroupInvites.CanInvite(), false, "send: CanInvite hidden is no")

-- How full the group is.
group.raid, group.count = false, 5
eq(GroupInvites.Group().full, true, "send: five in a party is full")
group.count = 4
eq(GroupInvites.Group().full, false, "send: four in a party has room")
group.raid, group.count = true, 39
eq(GroupInvites.Group().full, false, "send: a raid has room")
group.count = 40
eq(GroupInvites.Group().full, true, "send: forty in a raid is full")
group.count = SECRET
eq(GroupInvites.Group().full, true, "send: a hidden count is full")
group.inGroup, group.raid, group.count = false, false, 0
eq(GroupInvites.Group().leader, true, "send: out of a group counts as leader")

-- The invite and the conversion.
local invited = {}
C_PartyInfo.InviteUnit = function(name) invited[#invited + 1] = name end
GroupInvites.Invite("Ann-Realm")
T.same(invited, { "Ann-Realm" }, "send: invites by name")
C_BattleNet = { InviteFriend = function(id) invited[#invited + 1] = id end }
GroupInvites.InviteGameAccount(7, "Ann")
T.same(invited, { "Ann-Realm", 7 }, "send: a Battle.net friend by game account")
local converted = 0
C_PartyInfo.ConvertToRaid = function() converted = converted + 1 end
C_PartyInfo.AllowedToDoPartyConversion = function() return false end
eq(GroupInvites.ConvertToRaid(), false, "send: conversion not allowed")
C_PartyInfo.AllowedToDoPartyConversion = function(toRaid) return toRaid == true end
eq(GroupInvites.ConvertToRaid(), true, "send: conversion allowed")
eq(converted, 1, "send: converted once")
