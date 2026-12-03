-- Chat Text's Chat Filters (a module of its own, ChatFilters, up to 1.10.0): keeps kinds of the
-- game's own chat noise out of the chat windows, each kind a checkbox. Lines are found by the client's format strings (Chat.LinePatterns), so they match in
-- the player's language, and a line that can't be read (secret) always shows.
--
-- System lines are dropped by a chat filter. Channel notices can't be: Blizzard's handler does its
-- bookkeeping for one (YOU_LEFT clears the window's channel list, YOU_CHANGED adds a regional
-- channel no window has) only after the filters let it through (ChatFrameOverrides.lua,
-- wow-ui-source's `forever` branch, read 2026-11-29). So a notice's filter only marks the window,
-- and the line is emptied as soon as that window adds it (Chat.EmptyLines, which leaves the
-- window untainted).
--
-- Forever++ Messages quiets every module's own lines through Core (ns.QuietModules), leaving each
-- module's Chat Messages checkbox as the player set it.
--
-- "Auction created." isn't here: the auction house writes it straight into chat
-- (ChatFrameUtil.AddSystemMessage, Blizzard_AuctionHouseFrame.lua) with no event a filter sees.
local _, ns = ...

local ipairs, pairs, setmetatable, UnitName = ipairs, pairs, setmetatable, UnitName

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatText:NewPart({
    key = "chatFilters", name = L.CHATFILTERS_TITLE, description = L.CHATFILTERS_DESC,
    section = L.CHATFILTERS_TITLE,
}, {
    chatFilters = false,
    learned = true,
    duels = true,
    channels = true,
    drunk = true,
    online = false,
    away = false,
    addon = false,
})
module.added = "1.10.0"

-- Each kind of system line: its checkbox's key and the names of the client's format strings for
-- it (each checked in GlobalStrings, build 1.60.1.71139). Rank lines ("Frostbolt (Rank 2)") are
-- learned spells too.
local SYSTEM = {
    { key = "learned", names = { "ERR_LEARN_SPELL_S", "ERR_LEARN_ABILITY_S", "ERR_LEARN_PASSIVE_S",
        "ERR_SPELL_UNLEARNED_S", "ERR_PET_LEARN_SPELL_S", "ERR_PET_LEARN_ABILITY_S",
        "ERR_PET_SPELL_UNLEARNED_S" } },
    -- Only duels the player isn't in: see `others`.
    { key = "duels", names = { "DUEL_WINNER_KNOCKOUT", "DUEL_WINNER_RETREAT" }, others = true },
    { key = "drunk", names = { "DRUNK_MESSAGE_OTHER1", "DRUNK_MESSAGE_OTHER2", "DRUNK_MESSAGE_OTHER3",
        "DRUNK_MESSAGE_OTHER4", "DRUNK_MESSAGE_ITEM_OTHER1", "DRUNK_MESSAGE_ITEM_OTHER2",
        "DRUNK_MESSAGE_ITEM_OTHER3", "DRUNK_MESSAGE_ITEM_OTHER4" } },
    { key = "online", names = { "ERR_FRIEND_ONLINE_SS", "ERR_FRIEND_OFFLINE_S" } },
    { key = "away", names = { "MARKED_AFK", "CLEARED_AFK", "MARKED_DND", "CLEARED_DND" } },
}

-- The channel notices zoning brings, by the notice's own name (a CHAT_MSG_CHANNEL_NOTICE's first
-- value, the same in every language), with the format string each is written in.
local NOTICES = {
    YOU_JOINED = "CHAT_YOU_JOINED_NOTICE",
    YOU_LEFT = "CHAT_YOU_LEFT_NOTICE",
    YOU_CHANGED = "CHAT_YOU_CHANGED_NOTICE",
    SUSPENDED = "CHAT_SUSPENDED_NOTICE",
}

local options = {}
for _, key in ipairs({ "learned", "duels", "channels", "drunk", "online", "away" }) do
    local upper = key:upper()
    options[#options + 1] = {
        key = key,
        name = L["CHATFILTERS_" .. upper],
        description = L["CHATFILTERS_" .. upper .. "_DESC"],
        section = L.CHATFILTERS_SECTION_GAME,
    }
end
-- Every module's own lines (module:Print), through Core, so no module's Chat Messages changes.
options[#options + 1] = {
    key = "addon",
    name = L.CHATFILTERS_ADDON,
    description = L.CHATFILTERS_ADDON_DESC,
    section = L.CHATFILTERS_SECTION_ADDON,
}
module:AddOptions(options)

-- Built when the module turns on, since the strings are the client's.
local patterns = {} -- a kind's key -> its line patterns
local noticePatterns = {}

local playerName

---Whether any of a line's captures is the player's name, with a link's codes taken off.
---@param found string[]
---@return boolean
local function namesPlayer(found)
    if not ns.IsText(playerName, true) then
        return false
    end
    for _, capture in ipairs(found) do
        if ns.Text.Plain(capture) == playerName then
            return true
        end
    end
    return false
end

-- The system kinds that hide this line.
local function systemFilter(_, _, text)
    for _, kind in ipairs(SYSTEM) do
        if module.db[kind.key] then
            local found = Chat.MatchLine(text, patterns[kind.key])
            if found and not (kind.others and namesPlayer(found)) then
                return true
            end
        end
    end
    return false
end

local pending = setmetatable({}, { __mode = "k" }) -- window -> a notice it's about to add

-- Marks the window for the notice's line, and lets it through.
local function noticeFilter(frame, _, notice)
    if module.db.channels and ns.IsText(notice) and NOTICES[notice] then
        pending[frame] = true
    end
    return false
end

-- The line a marked window adds next is the notice, when it reads as one: empty it.
-- Anything else clears the mark, so a notice Blizzard didn't write can't take another line.
local function onLine(frame, text)
    if not pending[frame] then
        return
    end
    pending[frame] = nil
    if Chat.MatchLine(text, noticePatterns) then
        Chat.EmptyLines(frame, function(line)
            return line == text
        end)
    end
end

local filtered = false

local function setFilters(on)
    if on == filtered then
        return
    end
    filtered = on
    if on then
        Chat.AddFilter("CHAT_MSG_SYSTEM", systemFilter)
        Chat.AddFilter("CHAT_MSG_CHANNEL_NOTICE", noticeFilter)
    else
        Chat.RemoveFilter("CHAT_MSG_SYSTEM", systemFilter)
        Chat.RemoveFilter("CHAT_MSG_CHANNEL_NOTICE", noticeFilter)
    end
end

function module:OnEnable()
    playerName = UnitName("player")
    for _, kind in ipairs(SYSTEM) do
        patterns[kind.key] = Chat.LinePatterns(kind.names)
    end
    local names = {}
    for _, name in pairs(NOTICES) do
        names[#names + 1] = name
    end
    noticePatterns = Chat.LinePatterns(names)
    setFilters(true)
    Chat.OnMessage(self, onLine)
    ns.QuietModules(self.db.addon)
end

-- The sample's system lines and channel notice go as a real window's would. The patterns are
-- made when the module turns on, and the sample is only painted on while it is.
module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        for _, line in ipairs(stage.lines) do
            if line.kind == "system" then
                line.hidden = line.hidden or systemFilter(nil, nil, line.text)
            elseif line.kind == "notice" and module.db.channels
                and Chat.MatchLine(line.text, noticePatterns) then
                line.hidden = true
            end
        end
    end,
}

function module:OnDisable()
    setFilters(false)
    for frame in pairs(pending) do
        pending[frame] = nil
    end
    ns.QuietModules(false)
end

function module:OnOptionChanged(key)
    if key == "addon" and self.enabled then
        ns.QuietModules(self.db.addon)
    end
end
