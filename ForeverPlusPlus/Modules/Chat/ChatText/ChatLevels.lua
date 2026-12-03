-- Chat Text's Chat Levels (a module of its own, ChatLevels, up to 1.10.0): a player's level before
-- their name in chat, [60:Name], in the color of that level against yours, like a quest's. The level is the game's own for the line's GUID when it gives
-- one (12.1.5 and Forever), else the last one Forever++ saw (ns.Players.Level): from your
-- group, guild, friends, who results, and players you target, mouse over, or see nearby, so it
-- shows for people far away too. Blizzard's chat already colors names by class from the GUID.
-- Blizzard builds the name link itself, so the finished line is rewritten through the chat
-- frame's own TransformMessages, a frame after it arrives, as Chat Copy does, so other modules
-- rewriting the same line see it first. Lines the game marks secret are left alone.
local _, ns = ...

local ipairs, pairs, tonumber, gsub, find, match = ipairs, pairs, tonumber, string.gsub, string.find, string.match
local C_ChatInfo, GetQuestDifficultyColor = C_ChatInfo, GetQuestDifficultyColor
local C_FriendList, C_NameUtil, Enum, Menu = C_FriendList, C_NameUtil, Enum, Menu
local _G, format = _G, string.format

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatText:NewPart({
    key = "chatLevels", name = L.CHATLEVELS_TITLE, description = L.CHATLEVELS_DESC,
    section = L.CHATLEVELS_TITLE,
}, {
    chatLevels = false,
    lookup = true,
})
module.added = "1.0.0-beta.1"

module:AddOptions({
    { key = "lookup", name = L.CHATLEVELS_LOOKUP, description = L.CHATLEVELS_LOOKUP_DESC, added = "1.10.0" },
})

-- Blizzard's name link: |Hplayer:Name Surname:lineID:CHANNEL:target|h[Name]|h, the name often in
-- its class color. The surname and the line's GUID keep a namesake's level off it (ns.Players).
local LINK = "(|Hplayer:([^|]*)|h%[)"
-- Our level in a link, to take it out again: a color code, digits, |r, and a colon.
local TAGGED = "(|Hplayer:[^|]*|h%[)|c%x%x%x%x%x%x%x%x%d+|r:"

-- The level of the player a name link is for, or nil.
local function levelOf(data)
    local name, lineID = match(data, "^([^:]*):?(%d*)")
    local guid
    lineID = tonumber(lineID)
    if lineID and C_ChatInfo and C_ChatInfo.GetChatLineSenderGUID then
        guid = C_ChatInfo.GetChatLineSenderGUID(lineID)
    end
    return ns.Players.Level(ns.IsText(guid, true) and guid or nil, name)
end

local function tag(level)
    local color = GetQuestDifficultyColor and GetQuestDifficultyColor(level)
    local code = color and ns.Colors.Code(color.r, color.g, color.b) or "|cffffffff"
    return code .. level .. "|r:"
end

---A chat line with a level put in each player link that has none yet, when it's known.
---@param text string
---@param levelFor? fun(data: string): number? a link's level, in place of the player's own (a preview's)
---@return string
local function rewrite(text, levelFor)
    return (gsub(text, LINK, function(open, data)
        local level = (levelFor or levelOf)(data)
        if level then
            return open .. tag(level)
        end
    end))
end

local function tagged(text)
    return find(text, TAGGED) ~= nil
end

local pending = {} -- chat window -> { [lineID] = true } for its lines since the last pass

local function tagPending()
    for frame, lines in pairs(pending) do
        pending[frame] = nil
        Chat.Transform(frame, function(message)
            local id = match(message, "|Hplayer:[^:|]*:(%d+)")
            return id ~= nil and lines[id] and not tagged(message) and rewrite(message) ~= message
        end, rewrite)
    end
end

local tagSoon = ns.Frames.Coalesce(tagPending, nil, module)

-- Lines already shown whose speaker's level has come since, once a who result has taught some:
-- only player lines (with a line ID, so not the who result itself) that have no level yet.
local function tagShown()
    for _, frame in ipairs(Chat.Frames()) do
        Chat.Transform(frame, function(message)
            return match(message, "|Hplayer:[^:|]*:%d+") ~= nil and not tagged(message)
                and rewrite(message) ~= message
        end, rewrite)
    end
end

local tagShownSoon = ns.Frames.Coalesce(tagShown, nil, module) -- after ns.Players has read the result

-- Look Up Level: a /who for a name in chat, sent as Blizzard's own Shift+click on a name sends it
-- (Mainline ItemRefHandlers.lua). SendWho needs a click, which the menu's is; its answer prints
-- in chat, where ns.Players reads it.
local function lookUp(name)
    local friends = C_FriendList
    if not (friends and friends.SendWho) then
        return
    end
    local names = C_NameUtil
    if names and names.ReplaceSurnameSeparatorWithLinkSeparator then
        name = names.ReplaceSurnameSeparatorWithLinkSeparator(name)
    end
    local origin = Enum and Enum.SocialWhoOrigin
    friends.SendWho((WHO_TAG_EXACT or "") .. name, origin and origin.Item)
end

-- The menu a right click on a name in chat opens (FriendsFrame_ShowDropdown's "FRIEND", which
-- the friends list opens too, with friendsList set and no chat window). Added once at load, since
-- Blizzard's menus can't take an addition back; it checks the module and option on each open.
local function addLookUp(_, root, context)
    if not (module.enabled and module.db.lookup and context and context.chatFrame
        and not context.friendsList and ns.IsText(context.name, true)) then
        return
    end
    local name = context.name
    root:CreateDivider()
    root:CreateButton(L.CHATLEVELS_LOOKUP, function()
        lookUp(name)
    end)
end

if Menu and Menu.ModifyMenu then
    Menu.ModifyMenu("MENU_UNIT_FRIEND", addLookUp)
end

local function onMessage(frame, text)
    local id = match(text, "|Hplayer:[^:|]*:(%d+)")
    if not id then
        return
    end
    local lines = pending[frame] or {}
    lines[id] = true
    pending[frame] = lines
    tagSoon()
end

-- Debug's Test Chat: a few made-up trade chat lines from made-up players, in their class colors
-- with their level, to see (or record) the look without busy chat. Only the first chat window
-- gets them, and nothing is said to anyone.
local TEST_TEXT = { L.CHATLEVELS_TEST_1, L.CHATLEVELS_TEST_2, L.CHATLEVELS_TEST_3, L.CHATLEVELS_TEST_4 }

local function testChat()
    local frame = _G.DEFAULT_CHAT_FRAME or _G.ChatFrame1
    if not frame then
        return
    end
    local info = _G.ChatTypeInfo and _G.ChatTypeInfo.CHANNEL2
    local r, g, b = 1, 0.75, 0.75
    if info then
        r, g, b = info.r, info.g, info.b
    end
    -- The same made-up players as the Settings preview's.
    for index, speaker in ipairs(ns.Previews.SPEAKERS) do
        local name, class, level, text = speaker.name, speaker.class, speaker.level, TEST_TEXT[index]
        local color = ns.Colors.ClassToken(class)
        local shown = color and ns.Colors.Text(color, name) or name
        frame:AddMessage(format(L.CHATLEVELS_TEST_LINE, "|Hplayer:" .. name .. "|h["
            .. tag(level) .. shown .. "]|h", text), r, g, b)
    end
end

module.debugActions = {
    {
        name = L.CHATLEVELS_TEST, button = L.CHATLEVELS_TEST_BUTTON,
        description = L.CHATLEVELS_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS, fn = testChat,
    },
}

-- The sample speakers' levels come from the stage: a real line's come from its sender.
module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        local function levelFor(data)
            return stage.levels[match(data, "^([^:]*)")]
        end
        for _, line in ipairs(stage.lines) do
            -- Only a line someone said, as in a real window: it has a line ID.
            if match(line.text, "|Hplayer:[^:|]*:%d+") then
                line.text = rewrite(line.text, levelFor)
            end
        end
    end,
}

function module:IsAvailable()
    return ChatFrame1 ~= nil and ChatFrame1.TransformMessages ~= nil
end

function module:OnEnable()
    ns.Players.Use(self)
    Chat.OnMessage(self, onMessage)
    -- A who result, printed in chat or in the who list, can give a level to lines already shown.
    self:On("CHAT_MSG_SYSTEM", function(_, text)
        if ns.Players.ParseWho(text) then
            tagShownSoon()
        end
    end)
    self:On("WHO_LIST_UPDATE", tagShownSoon)
end

-- Lines already tagged lose their levels, so turning the module off undoes it.
function module:OnDisable()
    ns.Players.Release(self) -- a queued tagSoon is dropped by Core, which owns it for the module
    for frame in pairs(pending) do
        pending[frame] = nil
    end
    for _, frame in ipairs(Chat.Frames()) do
        Chat.Transform(frame, tagged, function(message)
            return (gsub(message, TAGGED, "%1"))
        end)
    end
end
