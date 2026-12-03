-- Chat Text's Quest Links (a module of its own, QuestLinks, up to 1.10.0): a quest someone typed as
-- Questie writes one, [[34] A Grim Task (304)], becomes one of Blizzard's own quest links, [[34] A
-- Grim Task], which shows the quest when clicked. Questie
-- links a quest as its own hyperlink, which the server turns into plain text for everyone else, so
-- only players with Questie could click it; the ID in it is all a quest link needs, so no quest
-- database is needed. A line is rewritten through the chat frame's own TransformMessages, a frame
-- after it arrives, as Chat Levels does, and found by what it holds rather than its exact text, so
-- other modules rewriting the same line (Short Channel Names) see it first and don't stop it.
-- Text already inside a link (Questie's own, when it's loaded) is left alone, and so are lines the
-- game marks secret.
--
-- Show Quest Levels puts the quest's tag, "[60+] ", before each of the game's quest links, as the
-- tracker writes it. Forever's quest links carry no level (|Hquest:180:0|h[Name]|h, the level 0,
-- seen in chat that Chat History saved), so the level is the game's for the quest, then the quest
-- log's, then QuestieDB's; a quest the client hasn't cached is asked for and tagged once it loads.
-- The tag goes before the link, inside its color, never into the link's text: a Shift click on a
-- link in chat puts its shown text back into the edit box (SetItemRef, GetFixedLink and
-- HandleModifiedItemClick, ItemRef.lua on the forever branch), and a link whose text isn't the
-- game's may not survive being sent. So the link the player sends or links again stays the game's.
local _, ns = ...

local ipairs, pairs, next, setmetatable, max = ipairs, pairs, next, setmetatable, math.max
local tonumber, gsub, find, sub, format, match = tonumber, string.gsub, string.find, string.sub, string.format,
    string.match
local C_QuestLog = C_QuestLog

local L = ns.L
local Chat = ns.Chat
local Quests = ns.Quests

local module = ns.modules.ChatText:NewPart({
    key = "questLinks", name = L.QUESTLINKS_TITLE, description = L.QUESTLINKS_DESC,
    section = L.QUESTLINKS_TITLE,
}, {
    levels = false, -- the quest's level before each quest link
})
module.added = "1.5.0"
module:AddOptions({
    { key = "levels", name = L.QUESTLINKS_LEVELS, description = L.QUESTLINKS_LEVELS_DESC, added = "1.10.0" },
})

-- Questie's text: [[level] name (id)], the level maybe with a letter or + after it (34+ elite,
-- 34D dungeon). The position is to skip one already inside a link.
local PLAIN = "()%[%[(%d+[^%]]*)%] ([^%]|]-) %((%d+)%)%]"
-- Our link, to take it out again: the color, quest:id:level, and the shown text.
local LINK = "|cffffff00|Hquest:(%d+):%d+|h%[%[([^%]]*)%] ([^%]|]-)%]|h|r"
-- One of the game's quest links: where it starts, the quest's ID, the rest of its data, and its text.
local QUEST_LINK = "()|Hquest:(%d+)([^|]*)|h%[([^|]-)%]|h"
-- A tag of ours before a quest link, to take it off again: the tag, and the link's ID.
local TAGGED = "(%[%d+%+?%] )(|Hquest:(%d+))"

local tagged = {} -- "questID tag" -> true for each tag we put before a link, to know ours
local asked = {} -- questID -> true once the client was asked to load it
local waiting = {} -- questID -> true while the client loads it
local questieLevels = {} -- questID -> QuestieDB's level, or false when it has none

---A chat line with each of Questie's plain quests made a quest link.
---@param text string
---@return string
local function linkQuestie(text)
    if not find(text, "[[", 1, true) then
        return text
    end
    return (gsub(text, PLAIN, function(at, level, name, id)
        if sub(text, at - 2, at - 1) == "|h" then
            return nil -- already a link's text
        end
        return format("|cffffff00|Hquest:%s:%d|h[[%s] %s]|h|r", id, tonumber(level:match("%d+")), level, name)
    end))
end

-- QuestieDB's level for a quest, read once, or nil.
local function questieLevel(questID)
    local known = questieLevels[questID]
    if known == nil and ns.QuestieDB.IsReady() then
        local quest = ns.QuestieDB.Quest(questID)
        known = quest and quest.level or false
        questieLevels[questID] = known
    end
    return known or nil
end

---A quest's tag, "[60+]", or nil while no level is known; then the client is asked for the quest.
---@param questID number
---@param linkLevel number? the level in the link's data, 0 on Forever
---@return string?
local function tagFor(questID, linkLevel)
    local fallback = linkLevel and linkLevel > 0 and linkLevel or questieLevel(questID)
    local level = Quests.DifficultyLevel(questID, fallback)
    if level then
        return Quests.LevelTag(questID, level)
    end
    if not asked[questID] and C_QuestLog.RequestLoadQuestByID then
        asked[questID] = true
        waiting[questID] = true
        C_QuestLog.RequestLoadQuestByID(questID)
    end
end

---A chat line with the quest's tag before each of the game's quest links that has none.
---@param text string
---@return string
local function tagLevels(text)
    if not find(text, "|Hquest:", 1, true) then
        return text
    end
    return (gsub(text, QUEST_LINK, function(at, id, data, name)
        if find(name, "^%[%d") then
            return nil -- Questie's, made a link above: its text has the level already
        end
        if find(sub(text, max(1, at - 10), at - 1), "%[%d+%+?%] $") then
            return nil -- tagged already
        end
        local questID = tonumber(id)
        local tag = tagFor(questID, tonumber(match(data, "^:(%d+)")))
        if not tag then
            return nil
        end
        tagged[id .. " " .. tag] = true
        return tag .. " " .. format("|Hquest:%s%s|h[%s]|h", id, data, name)
    end))
end

---A chat line with every change this module makes.
---@param text string
---@return string
local function rewrite(text)
    text = linkQuestie(text)
    if module.db.levels then
        text = tagLevels(text)
    end
    return text
end

module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        for _, line in ipairs(stage.lines) do
            line.text = rewrite(line.text)
        end
    end,
}

---A chat line with our quest links back as the plain text they came from.
---@param text string
---@return string
local function restore(text)
    return (gsub(text, LINK, "[[%2] %3 (%1)]"))
end

---A chat line with the tags we put before quest links taken off.
---@param text string
---@return string
local function untag(text)
    return (gsub(text, TAGGED, function(tag, link, id)
        if tagged[id .. " " .. sub(tag, 1, -2)] then
            return link
        end
    end))
end

-- Whether a line has something left to change. A line already changed doesn't match again: our
-- links' text has no ID, and a tagged link has its tag.
local function linkable(message)
    return (find(message, "[[", 1, true) ~= nil or find(message, "|Hquest:", 1, true) ~= nil)
        and rewrite(message) ~= message
end

local pending = setmetatable({}, { __mode = "k" }) -- chat window -> true while it has a line to link

local function linkPending()
    for frame in pairs(pending) do
        pending[frame] = nil
        Chat.Transform(frame, linkable, rewrite)
    end
end

local linkSoon = ns.Frames.Coalesce(linkPending, nil, module)

-- Every window looks again: a quest's level came in, or Show Quest Levels turned on.
local function linkAll()
    for _, frame in ipairs(Chat.Frames()) do
        pending[frame] = true
    end
    linkSoon()
end

local function onMessage(frame, text)
    if rewrite(text) == text then
        return
    end
    pending[frame] = true
    linkSoon()
end

local function onQuestLoaded(_, questID)
    if waiting[questID] then
        waiting[questID] = nil
        linkAll()
    end
end

module:OnWhile("levels", { QUEST_DATA_LOAD_RESULT = onQuestLoaded })

-- Takes our tags off every window's lines.
local function untagAll()
    if next(tagged) == nil then
        return
    end
    for _, frame in ipairs(Chat.Frames()) do
        Chat.Transform(frame, function(message)
            return untag(message) ~= message
        end, untag)
    end
    tagged = {}
end

function module:IsAvailable()
    return ChatFrame1 ~= nil and ChatFrame1.TransformMessages ~= nil
end

function module:OnEnable()
    Chat.OnMessage(self, onMessage)
    if self.db.levels then
        linkAll() -- what chat already shows
    end
end

function module:OnOptionChanged(key)
    if key == "levels" then
        if self.db.levels then
            linkAll()
        else
            untagAll()
        end
    end
end

-- Lines already linked go back to plain text and lose their tags, so turning the module off undoes it.
function module:OnDisable()
    -- A queued linkSoon is dropped by Core, which owns it for the module.
    for frame in pairs(pending) do
        pending[frame] = nil
    end
    untagAll()
    for _, frame in ipairs(Chat.Frames()) do
        Chat.Transform(frame, function(message)
            return restore(message) ~= message
        end, restore)
    end
end
