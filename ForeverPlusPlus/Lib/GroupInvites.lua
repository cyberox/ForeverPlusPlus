-- Party invites, for the modules that answer one by themselves (Party Invites, and its Decline
-- Other Invites part, an owner of its own).
-- One listener hears PARTY_INVITE_REQUEST for all of them and asks the accepters before the
-- decliners, whichever module turned on first, so with both on a friend's invite is accepted
-- before anything can turn it down. The first answer that takes the invite ends it; one that
-- leaves the popup to the player takes it too, so nothing after it answers.
--
-- Blizzard_Game shows the invite (StaticPopup "PARTY_INVITE", or LFGInvitePopup for a group
-- finder invite with roles) on the same event, before ours runs: it registered first.
--
-- And invites the player sends (Whisper Invite, Whisper Window's Invite button): whether they may
-- invite, whether the group is full, and the invite itself. C_PartyInfo.InviteUnit and
-- C_BattleNet.InviteFriend have no HasRestrictions flag in the forever branch's API docs, so they
-- go at once, in combat too; C_PartyInfo.ConvertToRaid has one. An invite the game wants
-- confirmed (into a quest session, or one that drops a queue) shows Blizzard's own popup.
local _, ns = ...

local ipairs, pcall, sort = ipairs, pcall, table.sort

local GroupInvites = {}
ns.GroupInvites = GroupInvites

-- The order answers are asked in: every accepter, then every decliner.
GroupInvites.ACCEPT = 1
GroupInvites.DECLINE = 2

local answers = {} -- { owner, order, fn, n }, in the order they're asked
local added = 0 -- breaks ties in the order they were added, since table.sort isn't stable

-- name, tank, healer, damage, isXRealm, isXShard, allowMultipleRoles, inviterGuid,
-- isQuestSessionActive, as Blizzard_Game's Mainline HandlePartyInviteRequest reads them.
local function onRequest(_, name, tank, healer, damage, _, _, _, guid, questSession)
    local invite = {
        name = ns.IsText(name, true) and name or nil,
        guid = ns.IsText(guid, true) and guid or nil,
        -- A flag the game hides counts as set, so an invite we can't read is left to the player.
        roles = ns.IsTrueOrSecret(tank) or ns.IsTrueOrSecret(healer) or ns.IsTrueOrSecret(damage),
        questSession = ns.IsTrueOrSecret(questSession),
    }
    for _, answer in ipairs(answers) do
        if answer.owner.enabled and answer.fn(invite) then
            return
        end
    end
end

-- Puts `list` in the order answers are asked, and listens while it holds any.
local function use(list)
    sort(list, function(a, b)
        if a.order ~= b.order then
            return a.order < b.order
        end
        return a.n < b.n
    end)
    if #list > 0 and #answers == 0 then
        ns.On("PARTY_INVITE_REQUEST", onRequest)
    elseif #list == 0 and #answers > 0 then
        ns.Off("PARTY_INVITE_REQUEST", onRequest)
    end
    -- A new list rather than one changed in place: an answer may add or remove one while
    -- onRequest is still going over the old.
    answers = list
end

-- Every answer but `owner`'s.
local function without(owner)
    local list = {}
    for _, answer in ipairs(answers) do
        if answer.owner ~= owner then
            list[#list + 1] = answer
        end
    end
    return list
end

---Answers party invites while `owner` is on: `fn(invite)` returns true when it took the invite,
---which ends it. `invite` holds `name` and `guid` (nil when the game hides them or gives none),
---and `roles` (a group finder invite, which asks for a role) and `questSession` (an invite into a
---quest session, which opens a window of its own). Call it in OnEnable, and `Remove` in
---OnDisable; adding again replaces the owner's answer.
---@param owner table the module answering
---@param order number GroupInvites.ACCEPT or GroupInvites.DECLINE
---@param fn fun(invite: table): boolean?
function GroupInvites.Add(owner, order, fn)
    local list = without(owner)
    added = added + 1
    list[#list + 1] = { owner = owner, order = order, fn = fn, n = added }
    use(list)
end

---Stops `owner`'s answer.
---@param owner table
function GroupInvites.Remove(owner)
    use(without(owner))
end

---Whether the invite is from someone on the player's friends list or a Battle.net friend: by GUID
---when the event gave one, which needs no list loaded, then by name.
---@param invite table
---@return boolean
function GroupInvites.FromFriend(invite)
    return ns.Units.IsFriendGUID(invite.guid)
        or (invite.name ~= nil and ns.Units.IsFriendName(invite.name))
end

---Whether the invite is from someone in the player's guild: by GUID, which asks the server, then
---by name from the roster the client has.
---@param invite table
---@return boolean
function GroupInvites.FromGuildmate(invite)
    return ns.Units.IsGuildmateGUID(invite.guid)
        or (invite.name ~= nil and ns.Units.IsGuildmateName(invite.name))
end

---Whether accepting an invite now would take the player out of a queue: the dungeon finder, a
---group finder application, or a battleground. Blizzard_LFGUtil's WillAcceptInviteRemoveQueues
---is what adds that warning to the invite popup; it only reads. An error, or an answer the game
---hides, counts as yes, so a queue is never dropped on a guess. Probe: a client without it has
---none of those queues to drop.
---@return boolean
function GroupInvites.WouldLeaveQueue()
    if not WillAcceptInviteRemoveQueues then
        return false
    end
    local ok, leaves = pcall(WillAcceptInviteRemoveQueues)
    return not ok or ns.IsTrueOrSecret(leaves)
end

---Closes the invite popups, Blizzard's PARTY_INVITE and the group finder's. Its PARTY_INVITE
---declines as it hides unless its own Accept was clicked (OnHide in GameDialogDefs.lua), so an
---accepted invite's is closed only once the player is in the group. False when it couldn't be
---closed (the controller interface is on: ns.ClosePopup).
---@return boolean
function GroupInvites.Close()
    local closed = ns.ClosePopup("PARTY_INVITE")
    if LFGInvitePopup then
        ns.ClosePopup(LFGInvitePopup)
    end
    return closed
end

-- Sending invites ---------------------------------------------------------------------------------

-- How many a party and a raid hold, as Blizzard's MAX_PARTY_MEMBERS + 1 and MAX_RAID_MEMBERS.
local PARTY_SIZE, RAID_SIZE = 5, 40

---Whether the player may invite someone now: out of a group, or its leader, or a raid assistant.
---C_PartyInfo.CanInvite says when the client has it and answers; an answer the game hides counts
---as no.
---@return boolean
function GroupInvites.CanInvite()
    if C_PartyInfo and C_PartyInfo.CanInvite then
        local ok, allowed = pcall(C_PartyInfo.CanInvite)
        if ok and ns.IsReadable(allowed) then
            return allowed and true or false
        end
        return false
    end
    if not ns.IsTrue(IsInGroup()) then
        return true
    end
    return ns.IsTrue(UnitIsGroupLeader("player"))
        or (ns.IsTrue(IsInRaid()) and ns.IsTrue(UnitIsGroupAssistant("player")))
end

---The player's group as an invite sees it: `group` (in one), `raid`, `leader`, and `full` (five in
---a party, forty in a raid). A count the game hides counts as full.
---@return { group: boolean, raid: boolean, leader: boolean, full: boolean }
function GroupInvites.Group()
    local group, raid = ns.IsTrue(IsInGroup()), ns.IsTrue(IsInRaid())
    local count = GetNumGroupMembers()
    local full
    if not ns.IsNumber(count) then
        full = group
    else
        full = count >= (raid and RAID_SIZE or PARTY_SIZE)
    end
    return {
        group = group,
        raid = raid,
        leader = not group or ns.IsTrue(UnitIsGroupLeader("player")),
        full = full,
    }
end

---Invites a player by name: "Name" on the player's realm, or "Name-Realm". Probe: InviteUnit is
---the older global.
---@param name string
function GroupInvites.Invite(name)
    if C_PartyInfo and C_PartyInfo.InviteUnit then
        C_PartyInfo.InviteUnit(name)
    elseif InviteUnit then
        InviteUnit(name)
    end
end

---Invites a Battle.net friend's game account, or by `name` on a client without InviteFriend.
---@param gameAccountID number
---@param name string the character's name
function GroupInvites.InviteGameAccount(gameAccountID, name)
    if C_BattleNet and C_BattleNet.InviteFriend then
        C_BattleNet.InviteFriend(gameAccountID)
    else
        GroupInvites.Invite(name)
    end
end

---Makes the party a raid. True when the client let it ask: the player leads a party and the game
---allows the change (C_PartyInfo.AllowedToDoPartyConversion, when it's there).
---@return boolean
function GroupInvites.ConvertToRaid()
    local convert = C_PartyInfo and C_PartyInfo.ConvertToRaid
    if not convert then
        return false
    end
    if C_PartyInfo.AllowedToDoPartyConversion then
        local ok, allowed = pcall(C_PartyInfo.AllowedToDoPartyConversion, true)
        if not (ok and ns.IsTrue(allowed)) then
            return false
        end
    end
    convert()
    return true
end
