-- Chat Text's Mentions: your character's name, and keywords of your own, recolored in what other
-- players write in channels, say, yell, guild, officer, party, raid, and instance chat, with a
-- sound and, if you like, the game's icon flashing on the taskbar. Whole words only, any case
-- (ns.Chat.FindWords), never in a link's text or a web address, and never in your own lines.
-- Blizzard builds the line itself, so it's rewritten through the chat frame's own
-- TransformMessages, a frame after it arrives, as Chat Levels does, so other modules rewriting the
-- same line see it first; a line is found again by the line ID in its name link
-- (|Hplayer:Name:lineID:GROUP:...|h, GetPlayerLink in LinkUtil.lua on the forever branch), whose
-- chat group says where it was said. Who said it is the game's sender GUID for that line ID; a
-- line whose sender can't be read, or one the game marks secret, is left alone.
local _, ns = ...

local ipairs, pairs, next, tonumber, floor, concat = ipairs, pairs, next, tonumber, math.floor, table.concat
local format, gsub, gmatch, match = string.format, string.gsub, string.gmatch, string.match
local GetTime, UnitGUID, UnitName, C_ChatInfo = GetTime, UnitGUID, UnitName, C_ChatInfo

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatText:NewPart({
    key = "mentions", name = L.MENTIONS_TITLE, description = L.MENTIONS_DESC,
    section = L.MENTIONS_TITLE,
}, {
    mentions = false,
    mentionName = true,
    mentionWords = "", -- the player's own, separated by commas; set with the button
    mentionColor = "orange",
    mentionSound = "whisper", -- a key of ns.Sounds.CHOICES
    mentionFlash = false,
})
module.added = "2.0.0"

local COLORS = {
    { "orange", L.MENTIONS_COLOR_ORANGE, 1, 0.5, 0 },
    { "gold", L.MENTIONS_COLOR_GOLD, 1, 0.82, 0 }, -- NORMAL_FONT_COLOR
    { "red", L.MENTIONS_COLOR_RED, 1, 0.25, 0.25 },
    { "green", L.MENTIONS_COLOR_GREEN, 0.25, 1, 0.25 },
    { "white", L.MENTIONS_COLOR_WHITE, 1, 1, 1 },
}

-- FlashClientIcon is the client's (ClientDocumentation.lua on the forever branch), which Blizzard's
-- chat calls for a whisper.
local function canFlash()
    return FlashClientIcon ~= nil
end

module:AddOptions({
    { key = "mentionName", name = L.MENTIONS_NAME, description = L.MENTIONS_NAME_DESC },
    ns.Colors.Option("mentionColor", COLORS, {
        name = L.MENTIONS_COLOR,
        description = L.MENTIONS_COLOR_DESC,
    }),
    ns.Sounds.Option("mentionSound", { description = L.MENTIONS_SOUND_DESC }),
    {
        key = "mentionFlash", name = L.MENTIONS_FLASH, description = L.MENTIONS_FLASH_DESC,
        available = canFlash, needs = L.SETTINGS_NEEDS_CLIENT,
    },
})

---The keywords in what the player typed, each trimmed, separated by commas.
---@param text string?
---@return string[]
local function splitWords(text)
    local list = {}
    for word in gmatch(text or "", "[^,]+") do
        word = match(word, "^%s*(.-)%s*$")
        if word ~= "" then
            list[#list + 1] = word
        end
    end
    return list
end

---The words to find: the character's name, while Your Name is on, and the keywords.
---@return string[]
local function wordList()
    local list = splitWords(module.db.mentionWords)
    if module.db.mentionName then
        local name = UnitName("player")
        if ns.IsText(name, true) then
            list[#list + 1] = name
        end
    end
    return list
end

local function setWords(text)
    local words = concat(splitWords(text), ", ")
    -- Blank goes back to none: a setting put back sets nil, never the default.
    module.db.mentionWords = words ~= "" and words or nil
    if words ~= "" then
        ns.Print(format(L.MENTIONS_WORDS_SET, words))
    else
        ns.Print(L.MENTIONS_WORDS_CLEARED)
    end
end

module.actions = {
    {
        name = L.MENTIONS_WORDS,
        button = L.MENTIONS_WORDS_BUTTON,
        description = L.MENTIONS_WORDS_DESC,
        fn = function()
            ns.Prompt("MENTIONS_WORDS", L.MENTIONS_WORDS_PROMPT, module.db.mentionWords or "", setWords)
        end,
    },
}

-- Our color code. Its capital FF and hex set it apart from the lowercase codes Blizzard writes
-- (a class-colored name, GenerateHexColor), so taking it off again finds only ours.
local function colorCode()
    local r, g, b = ns.Colors.Read(COLORS, module.db.mentionColor)
    if not (r and g and b) then
        r, g, b = 1, 0.5, 0
    end
    return format("|cFF%02X%02X%02X", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

---A chat line with each of `list` in it recolored with `code`.
---@param text string
---@param list string[]
---@param code string
---@return string
local function highlight(text, list, code)
    return Chat.ReplaceSpans(text, Chat.FindWords(text, list), function(word)
        return code .. word .. "|r"
    end)
end

---A chat line with `code` taken off what it recolored.
---@param text string
---@param code string
---@return string
local function unhighlight(text, code)
    return (gsub(text, code .. "([^|]*)|r", "%1"))
end

-- The chat groups a mention counts in, as the name link has them: a leader's line and a raid
-- warning are their group's (CHAT_CATEGORY_LIST, ChatFrameConstants.lua).
local GROUPS = {
    CHANNEL = true, SAY = true, YELL = true, GUILD = true, OFFICER = true, PARTY = true, RAID = true,
    INSTANCE_CHAT = true,
}
-- The speaker's name link: the line ID and the chat group.
local SAID = "|Hplayer:[^:|]*:(%d+):([^:|]*)"

-- Whether a line was said by someone other than the player: only when its sender can be read.
local function fromOther(lineID)
    local info = C_ChatInfo
    if not (info and info.GetChatLineSenderGUID) then
        return false
    end
    local guid, mine = info.GetChatLineSenderGUID(tonumber(lineID)), UnitGUID("player")
    return ns.IsText(guid, true) and ns.IsText(mine, true) and guid ~= mine
end

-- Seconds after a sound before the next, so a burst of mentions plays one.
local THROTTLE = 2
-- Lines remembered as recolored, to take it off again; past this many, the oldest are long gone
-- from every window.
local MAX_MARKED = 1000

local pending = {} -- chat window -> { [lineID] = true } for its lines since the last pass
local marked, markedCount = {}, 0 -- lineID -> true for each line recolored
local applied -- the color code the lines were recolored with
local quietUntil = 0

-- A sound, and the flash, for a line the first time any window recolors it.
local function alert(lineID)
    if marked[lineID] then
        return
    end
    if markedCount >= MAX_MARKED then
        marked, markedCount = {}, 0
    end
    marked[lineID] = true
    markedCount = markedCount + 1
    local now = GetTime()
    if now < quietUntil then
        return
    end
    quietUntil = now + THROTTLE
    ns.Sounds.Play(module.db.mentionSound)
    if module.db.mentionFlash and canFlash() then
        FlashClientIcon()
    end
end

local function markPending()
    local list = wordList()
    applied = applied or colorCode()
    local code = applied
    for frame, lines in pairs(pending) do
        pending[frame] = nil
        if #list > 0 then
            Chat.Transform(frame, function(message)
                local id, group = match(message, SAID)
                return id ~= nil and lines[id] and GROUPS[group] and fromOther(id)
                    and highlight(message, list, code) ~= message
            end, function(message)
                local id = match(message, SAID)
                lines[id] = nil
                alert(id)
                return highlight(message, list, code)
            end)
        end
    end
end

local markSoon = ns.Frames.Coalesce(markPending, nil, module)

local function onMessage(frame, text)
    local id, group = match(text, SAID)
    if not (id and GROUPS[group]) then
        return
    end
    local lines = pending[frame] or {}
    lines[id] = true
    pending[frame] = lines
    markSoon()
end

-- Each recolored line: from the color `from` to `to`, or plain again without one.
local function recolor(from, to)
    if not next(marked) then
        return
    end
    for _, frame in ipairs(Chat.Frames()) do
        Chat.Transform(frame, function(message)
            local id = match(message, SAID)
            return id ~= nil and marked[id] and unhighlight(message, from) ~= message
        end, function(message)
            if to then
                return (gsub(message, from, to))
            end
            return unhighlight(message, from)
        end)
    end
end

-- The sample lines are someone else's, as a real line's sender says.
module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        local list, code = wordList(), colorCode()
        for _, line in ipairs(stage.lines) do
            local _, group = match(line.text, SAID)
            if GROUPS[group] then
                line.text = highlight(line.text, list, code)
            end
        end
    end,
}

function module:OnOptionChanged(key)
    if key == "mentionColor" and applied then
        local code = colorCode()
        recolor(applied, code)
        applied = code
    elseif key == "mentionSound" then
        ns.Sounds.Play(self.db.mentionSound) -- hear the one picked
    end
end

function module:IsAvailable()
    return ChatFrame1 ~= nil and ChatFrame1.TransformMessages ~= nil
end

function module:OnEnable()
    Chat.OnMessage(self, onMessage)
end

-- Lines already recolored go back to plain, so turning it off undoes it.
function module:OnDisable()
    -- A queued markSoon is dropped by Core, which owns it for the module.
    for frame in pairs(pending) do
        pending[frame] = nil
    end
    if applied then
        recolor(applied)
    end
    marked, markedCount, applied = {}, 0, nil
end
