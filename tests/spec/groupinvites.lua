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
