-- Chat helpers the Chat modules share: the chat windows, rewriting their lines, chat lines in their
-- colors for an edit box, filters that hide lines, and the column of small buttons beside the main
-- chat window (Blizzard's menu and channel buttons, then ours).
local _, ns = ...

local _G, ipairs, type, tonumber, gsub, format = _G, ipairs, type, tonumber, string.gsub, string.format
local select, pairs, next = select, pairs, next
local setmetatable, CreateFrame, UIParent, hooksecurefunc = setmetatable, CreateFrame, UIParent, hooksecurefunc
local byte, find, match, sub = string.byte, string.find, string.match, string.sub
local lower = string.lower
local min, max, concat, sort = math.min, math.max, table.concat, table.sort

local Chat = {}
ns.Chat = Chat

---The chat windows that exist, in order: the numbered ones (ChatFrame1 to 10), then the
---temporary ones Blizzard makes for a whisper popped out into its own tab (ChatFrame11 and up,
---listed in CHAT_FRAMES), unless `numbered`.
---@param numbered? boolean only the numbered windows
---@return table[]
function Chat.Frames(numbered)
    local frames, seen = {}, {}
    local function add(frame)
        if type(frame) == "table" and not seen[frame] then
            seen[frame] = true
            frames[#frames + 1] = frame
        end
    end
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        add(_G["ChatFrame" .. i])
    end
    if not numbered and type(CHAT_FRAMES) == "table" then
        for _, name in ipairs(CHAT_FRAMES) do
            add(_G[name])
        end
    end
    return frames
end

---The chat windows that show a kind of message, as the player set them up in each window's
---settings: those whose list of message groups has `group` ("SYSTEM", "LOOT"), where the game
---sends a line of that kind. Read from the window's own list, calling none of Blizzard's code.
---@param group string a key of ChatTypeGroup
---@return table[]
function Chat.FramesFor(group)
    local frames = {}
    for _, frame in ipairs(Chat.Frames()) do
        local groups = frame.messageTypeList
        if type(groups) == "table" then
            for _, each in ipairs(groups) do
                if each == group then
                    frames[#frames + 1] = frame
                    break
                end
            end
        end
    end
    return frames
end

local eachWindow = setmetatable({}, { __mode = "k" }) -- module -> its fn for Chat.EachWindow

---Calls `fn` with each chat window now, and again whenever windows are added or reset, while the
---module is on. Call it from `OnEnable`, once: a second call replaces the module's `fn`.
---@param module table
---@param fn fun(frame: table)
function Chat.EachWindow(module, fn)
    local function all()
        for _, frame in ipairs(Chat.Frames()) do
            fn(frame)
        end
    end
    all()
    module:On("UPDATE_CHAT_WINDOWS", all)
    module:On("UPDATE_FLOATING_CHAT_WINDOWS", all)
    -- A temporary window comes with no chat window event. The hook can't be handed the window it
    -- made, so every window gets `fn` again. Hooked once per module, running its latest `fn`.
    local hooked = eachWindow[module] ~= nil
    eachWindow[module] = fn
    if not hooked then
        module:Hook("FCF_OpenTemporaryWindow", function()
            local current = eachWindow[module]
            for _, frame in ipairs(Chat.Frames()) do
                current(frame)
            end
        end)
    end
end

-- The kinds of link the game's tooltip shows. A click on any other kind does something else
-- (whispers a player, opens a channel or a window, copies a URL), or the link is an addon's own.
-- Every kind here falls through Blizzard's link handlers to ItemRefTooltip:SetHyperlink when it's
-- clicked, as SetItemRef does (ItemRefHandlers.lua and ItemRefHandlersShared.lua, wow-ui-source's
-- `forever` branch, read 2026-11-27). Battle pets get a tooltip of their own, and Forever has none.
local TOOLTIP_LINKS = {
    item = true, spell = true, enchant = true, quest = true, achievement = true, talent = true,
    currency = true, instancelock = true,
}

---Whether a chat link (the part between |H and |h, as OnHyperlinkEnter is given it) is of a kind
---the game's tooltip shows: an item, spell, enchant, quest, achievement, talent, currency, or
---instance lock. False for a player, a channel, an addon's link, or a link that can't be read.
---@param link any
---@return boolean
function Chat.HasTooltip(link)
    if not ns.IsText(link, true) then
        return false
    end
    local kind = match(link, "^([^:]+):")
    return kind ~= nil and TOOLTIP_LINKS[kind] == true
end

-- Blizzard's fade --------------------------------------------------------------------------------
-- Blizzard fades a chat window's tabs, background, and scroll bar in as the mouse comes over it
-- and out again a second after it leaves: FCF_OnUpdate calls FCF_FadeInChatFrame and
-- FCF_FadeOutChatFrame, for every docked window when the one in front fades, and keeps
-- `hasBeenFaded` on the window while it's faded in (FloatingChatFrame.lua, wow-ui-source's
-- `forever` branch). Something of ours that should fade along follows those two calls here,
-- with a step of our own at Blizzard's two speeds: its own fades run on Blizzard's frames in
-- UIFrameFade, which nothing of ours can join.

local fadeFns = setmetatable({}, { __mode = "k" }) -- module -> its fn for Chat.OnFade
local fades = setmetatable({}, { __mode = "k" }) -- window -> { value, goal }, 0 faded out to 1 in
local fadeDriver -- our frame whose OnUpdate runs the fades; hidden between them

---One step of a fade: `value` moved toward `goal` by `elapsed` seconds, a whole fade in taking
---`fadeIn` seconds and a whole fade out `fadeOut`. A time of 0 gets there at once.
---@param value number 0 to 1
---@param goal number 0 or 1
---@param elapsed number
---@param fadeIn number
---@param fadeOut number
---@return number
function Chat.FadeStep(value, goal, elapsed, fadeIn, fadeOut)
    if goal > value then
        return fadeIn > 0 and min(value + elapsed / fadeIn, goal) or goal
    elseif goal < value then
        return fadeOut > 0 and max(value - elapsed / fadeOut, goal) or goal
    end
    return value
end

local function fadeState(frame)
    local state = fades[frame]
    if not state then
        -- Blizzard's own note of whether the window is faded in now.
        local now = frame.hasBeenFaded and 1 or 0
        state = { value = now, goal = now }
        fades[frame] = state
    end
    return state
end

local function fadeNotify(frame, value)
    for module, fn in pairs(fadeFns) do
        if module.enabled then
            fn(frame, value)
        end
    end
end

local function fadeUpdate(self, elapsed)
    -- Blizzard's times, read each step: the No Mouseover Delay setting makes the fade in instant
    -- (SetChatMouseOverDelay).
    local fadeIn, fadeOut = _G.CHAT_FRAME_FADE_TIME, _G.CHAT_FRAME_FADE_OUT_TIME
    fadeIn = type(fadeIn) == "number" and fadeIn or 0.15
    fadeOut = type(fadeOut) == "number" and fadeOut or 2
    local running = false
    for frame, state in pairs(fades) do
        if state.value ~= state.goal then
            state.value = Chat.FadeStep(state.value, state.goal, elapsed, fadeIn, fadeOut)
            fadeNotify(frame, state.value)
            running = running or state.value ~= state.goal
        end
    end
    if not running then
        self:Hide()
    end
end

local function fadeTo(frame, goal)
    local state = fadeState(frame)
    state.goal = goal
    if state.value ~= goal then
        fadeDriver:Show()
    end
end

local function onFadeIn(frame)
    fadeTo(frame, 1)
end

local function onFadeOut(frame)
    fadeTo(frame, 0)
end

---How far a chat window is faded in right now: 0 while the mouse is away, 1 while it's over the
---window, and between the two during a fade. Only moves while a module follows the fade
---(`Chat.OnFade`).
---@param frame table a chat window
---@return number
function Chat.FadeAmount(frame)
    return fadeState(frame).value
end

---Calls `fn(frame, amount)` as Blizzard fades a chat window in and out, while the module is on:
---`amount` goes from 0 (the mouse away) to 1 (over the window) at Blizzard's own speeds, and `fn`
---runs at every step of it. Call it from `OnEnable`, once: a second call replaces the module's
---`fn`. A window met later reads where it is with `Chat.FadeAmount`.
---@param module table
---@param fn fun(frame: table, amount: number)
function Chat.OnFade(module, fn)
    if not fadeDriver then
        fadeDriver = CreateFrame("Frame")
        fadeDriver:Hide()
        fadeDriver:SetScript("OnUpdate", fadeUpdate)
    end
    -- With nobody following, the two calls went unheard, so what's remembered may be out of date.
    local following = false
    for other in pairs(fadeFns) do
        following = following or (other ~= module and other.enabled == true)
    end
    if not following then
        for frame in pairs(fades) do
            fades[frame] = nil
        end
    end
    fadeFns[module] = fn
    module:Hook("FCF_FadeInChatFrame", onFadeIn)
    module:Hook("FCF_FadeOutChatFrame", onFadeOut)
end

local readers = setmetatable({}, { __mode = "k" }) -- fn -> its hook, so each is hooked once

---Calls `fn(frame, text)` after each line a chat window adds, in every window (and ones added
---later), while the module is on. Only for a line that can be read: one the game hides is
---skipped. Call it from `OnEnable`. It uses Chat.EachWindow, which a module has one of, so what
---else the module does to each window goes in `each`.
---@param module table
---@param fn fun(frame: table, text: string)
---@param each? fun(frame: table)
function Chat.OnMessage(module, fn, each)
    local hook = readers[fn]
    if not hook then
        hook = function(frame, text)
            if ns.IsText(text) then
                fn(frame, text)
            end
        end
        readers[fn] = hook
    end
    Chat.EachWindow(module, function(frame)
        module:Hook(frame, "AddMessage", hook)
        if each then
            each(frame)
        end
    end)
end

---Rewrites the lines a chat window already shows: each readable line `test` accepts becomes
---`rewrite(line)`, keeping its color and links. Does nothing on a client without TransformMessages.
---Each rewritten line counts as new, so one that had faded out shows again until it fades; there's
---no way to keep its time. Rewrite only when the change needs it.
---@param frame table
---@param test fun(line: string): boolean
---@param rewrite fun(line: string): string
function Chat.Transform(frame, test, rewrite)
    if not frame.TransformMessages then
        return
    end
    frame:TransformMessages(function(message)
        return ns.IsText(message) and test(message)
    end, function(message, ...)
        return rewrite(message), ...
    end)
end

local function empty()
    return ""
end

---Takes out the lines a chat window already shows that `test` accepts, by emptying each where it
---is. Never RemoveMessagesByPredicate: it builds the window's list of lines again, reading every
---line, and a line any addon wrote (a print is enough) taints the new list until the next /reload,
---whoever called it. After that, whatever adds a line to the window carries on tainted, and
---Blizzard's battleground join and leave summary errors and prints its line again every frame
---(docs/forever-api.md). Emptying rewrites the lines in place and leaves the list alone. Does
---nothing on a client without TransformMessages.
---@param frame table
---@param test fun(line: string): boolean
function Chat.EmptyLines(frame, test)
    Chat.Transform(frame, test, empty)
end

---A pattern that finds a chat timestamp at the start of a line, for one of Blizzard's chat
---timestamp formats ("%I:%M ", "[%H:%M:%S] ", "%I:%M %p "). Its numbers can be any digits, so it
---finds the stamp of a line from any time.
---@param stampFormat string a `date` format, as the chat timestamp setting holds it
---@return string
function Chat.TimestampPattern(stampFormat)
    local pieces, i = { "^" }, 1
    while i <= #stampFormat do
        local c = sub(stampFormat, i, i)
        local spec = c == "%" and sub(stampFormat, i + 1, i + 1) or ""
        if spec == "p" then
            -- AM or PM in the player's language.
            pieces[#pieces + 1] = "[^%s%d]+"
            i = i + 2
        elseif spec == "%" then
            pieces[#pieces + 1] = "%%"
            i = i + 2
        elseif spec ~= "" then
            pieces[#pieces + 1] = "%d+"
            i = i + 2
        else
            pieces[#pieces + 1] = find(c, "[%^%$%(%)%%%.%[%]%*%+%-%?]") and "%" .. c or c
            i = i + 1
        end
    end
    return concat(pieces)
end

---The chat timestamp format the player picked in Blizzard's chat settings, or nil while
---timestamps are off.
---@return string?
function Chat.TimestampFormat()
    local util, stampFormat = _G.ChatFrameUtil, nil
    if util and util.GetTimestampFormat then
        stampFormat = util.GetTimestampFormat()
    else
        stampFormat = _G.CHAT_TIMESTAMP_FORMAT
    end
    if type(stampFormat) == "string" and stampFormat ~= "" then
        return stampFormat
    end
end

---The timestamp Blizzard puts in front of a chat line from an event, for the time now, or "" while
---timestamps are off. Blizzard's own is plain text in the line's color, made with BetterDate,
---so this is too. print() and AddMessage don't stamp a line by themselves.
---@return string
function Chat.Stamp()
    local stampFormat = Chat.TimestampFormat()
    if not stampFormat then
        return ""
    end
    local util = _G.TimeUtil
    local betterDate = util and util.BetterDate or _G.BetterDate
    if betterDate then
        return betterDate(stampFormat, _G.time())
    end
    return _G.date(stampFormat, _G.time())
end

-- Colored lines -----------------------------------------------------------------------------------
-- A chat line as an edit box can show it in its chat colors: the line's color around it, its own
-- color codes (names, links) kept, and links, textures, and atlases gone. Copying from an edit box
-- copies its raw text, codes and all, so Chat.Uncolor and the offsets below turn colored text and
-- positions in it into plain ones.

local PIPE, LOWER_C, LOWER_R = 124, 99, 114

local hexCode = ns.Colors.Code

---A named color (|cnIQ4: for an item's quality, |cnNAME: for a color global) as a plain color
---code, which edit boxes show; nil when the name isn't known.
---@param name string
---@return string?
local function namedCode(name)
    local quality = tonumber(match(name, "^IQ(%d+)$"))
    local color
    if quality then
        color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    else
        color = _G[name]
    end
    if type(color) ~= "table" then
        return nil
    end
    local r, g, b = color.r, color.g, color.b
    if type(r) == "number" and type(g) == "number" and type(b) == "number" then
        return hexCode(r, g, b)
    end
end

---A chat line in its chat colors, for an edit box. Nothing here may be given a secret value.
---@param text string
---@param r number?
---@param g number?
---@param b number?
---@return string
function Chat.Colored(text, r, g, b)
    text = gsub(text, "|H[^|]*|h(.-)|h", "%1")
    text = gsub(text, "|T[^|]*|t", "")
    text = gsub(text, "|A[^|]*|a", "")
    -- Item links color their names with |cnIQ1: and the like.
    text = gsub(text, "(|+)cn([^:|]*):", function(pipes, name)
        local code = #pipes % 2 == 1 and namedCode(name)
        if code then
            return sub(pipes, 2) .. code
        end
    end)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
        return text
    end
    local color = hexCode(r, g, b)
    -- An edit box keeps the first color until a |r and ignores a color code inside it, so the
    -- line's color ends before each color of its own (a name, a link) and comes back after it.
    -- An even run of pipes before the letter is escaped pipes, not a code.
    text = gsub(text, "(|+)([cr])", function(pipes, letter)
        if #pipes % 2 == 1 then
            local escaped = sub(pipes, 2)
            if letter == "r" then
                return escaped .. "|r" .. color
            end
            return escaped .. "|r|c"
        end
    end)
    return color .. text .. "|r"
end

---The length of the color code at byte i, or nil when there isn't one.
---@param text string
---@param i number
---@return number?
local function codeLength(text, i)
    if byte(text, i) ~= PIPE then
        return nil
    end
    local nextByte = byte(text, i + 1)
    if nextByte == LOWER_R then
        return 2
    elseif nextByte == LOWER_C then
        local _, last = find(text, "^|c%x%x%x%x%x%x%x%x", i)
        if not last then
            _, last = find(text, "^|cn[^:|]*:", i)
        end
        return last and last - i + 1
    end
end

---Walks colored text: a color code shows nothing and "||" shows one "|". Stops after `rawStop`
---bytes of it or once `shownStop` bytes show, and returns the bytes walked and the bytes shown.
---@param text string
---@param rawStop number?
---@param shownStop number?
---@param pieces table? gets the shown text
---@return number raw
---@return number shown
local function walk(text, rawStop, shownStop, pieces)
    local length = #text
    local i, shown = 1, 0
    while i <= length and not (rawStop and i > rawStop) and not (shownStop and shown >= shownStop) do
        local pipe = find(text, "|", i, true) or length + 1
        if pipe > i then
            local run = pipe - i
            if rawStop then
                run = min(run, rawStop - i + 1)
            end
            if shownStop then
                run = min(run, shownStop - shown)
            end
            if pieces then
                pieces[#pieces + 1] = sub(text, i, i + run - 1)
            end
            i, shown = i + run, shown + run
        else
            local code = codeLength(text, i)
            if code then
                i = i + code
            else
                if pieces then
                    pieces[#pieces + 1] = "|"
                end
                i, shown = i + (byte(text, i + 1) == PIPE and 2 or 1), shown + 1
            end
        end
    end
    return i - 1, shown
end

---Colored text as the plain text it shows.
---@param text string
---@return string
function Chat.Uncolor(text)
    local pieces = {}
    walk(text, nil, nil, pieces)
    return concat(pieces)
end

---Where a position in colored text falls in its plain text (both count bytes before it).
---@param text string colored text
---@param offset number
---@return number
function Chat.PlainOffset(text, offset)
    local _, shown = walk(text, offset)
    return shown
end

---Where a position in plain text falls in its colored text, before any codes there.
---@param text string colored text
---@param offset number
---@return number
function Chat.ColoredOffset(text, offset)
    return (walk(text, nil, offset))
end

-- Words and web addresses in a line ---------------------------------------------------------------
-- What a line says as text, for a module that recolors or links part of it: the text outside its
-- links, textures, and escape codes. A link's text is the game's or another addon's (a name, an
-- item), and a code shows nothing or isn't a letter, so neither is ever matched. Each finder gives
-- byte spans of the line, { from, to }, in order and apart, for Chat.ReplaceSpans. Nothing here may
-- be given a secret value.

-- The end of each escape that runs to a closing code, by the letter after the pipe: a link (the
-- second |h, after its text), a texture, an atlas, a Battle.net name, and a grammar escape.
local ESCAPE_ENDS = { T = "|t", A = "|a", K = "|k", ["1"] = ";", ["4"] = ";" }

---The stretches of a chat line that show as plain text: outside links, textures, atlases,
---Battle.net names, and every escape code. An escape left open hides the rest of the line.
---@param text string
---@return table[] spans each { from, to }, bytes of `text`
function Chat.PlainSpans(text)
    local spans, length, start = {}, #text, 1
    while start <= length do
        local pipe = find(text, "|", start, true)
        if not pipe then
            spans[#spans + 1] = { start, length }
            break
        end
        if pipe > start then
            spans[#spans + 1] = { start, pipe - 1 }
        end
        local letter = sub(text, pipe + 1, pipe + 1)
        local stop
        if letter == "H" then
            local data = find(text, "|h", pipe + 2, true)
            stop = data and select(2, find(text, "|h", data + 2, true))
        elseif ESCAPE_ENDS[letter] then
            stop = select(2, find(text, ESCAPE_ENDS[letter], pipe + 2, true))
        elseif letter == "c" then
            local code = codeLength(text, pipe)
            stop = code and pipe + code - 1 or pipe + 1
        else
            stop = pipe + 1 -- |r, an escaped pipe, |n, and any other code of two
        end
        start = (stop or length) + 1
    end
    return spans
end

local PLAIN_LETTER_END = 223 -- the last lead byte of a two-byte UTF-8 letter

-- Whether the letter starting at byte i is part of a word: an ASCII letter or digit, or a
-- two-byte UTF-8 letter (accented Latin, Cyrillic). Chinese and Korean letters are three bytes and
-- have no spaces between words (a Korean name takes its particle straight after it), so they
-- never join one.
local function wordStart(text, i)
    local b = byte(text, i)
    if not b then
        return false
    elseif b < 128 then
        return find(text, "^%w", i) ~= nil
    end
    return b >= 192 and b <= PLAIN_LETTER_END
end

-- Whether the letter ending at byte i, no further back than `first`, is part of a word.
local function wordEnd(text, i, first)
    while i > first and (byte(text, i) or 0) >= 128 and byte(text, i) < 192 do
        i = i - 1 -- back over a letter's continuation bytes to its lead
    end
    return i >= first and wordStart(text, i)
end

local function inside(spans, from, to)
    for _, span in ipairs(spans) do
        if from <= span[2] and to >= span[1] then
            return true
        end
    end
    return false
end

-- Spans in order of where they start, the longest first of two at one place, with any that
-- overlap one before it left out.
local function apart(spans)
    sort(spans, function(a, b)
        if a[1] ~= b[1] then
            return a[1] < b[1]
        end
        return a[2] > b[2]
    end)
    local kept, last = {}, 0
    for _, span in ipairs(spans) do
        if span[1] > last then
            kept[#kept + 1] = span
            last = span[2]
        end
    end
    return kept
end

-- A web address: http:// or https:// with a host after it, or www. with a dotted name after it.
-- It starts after a space or punctuation (not inside a word, an address, or an email) and runs to
-- the next space, quote, bracket, or letter outside ASCII (Chinese has no space after one), less a
-- full stop or other mark that ends the sentence.
local URL_STARTS = { "https?://", "www%." }
local URL_VALID = { "^https?://[%w%-]", "^www%.[%w%-]+%.%w" }
local URL_BODY = "^[^%s%c\128-\255\"<>%[%]{}]+"
local URL_TRAIL = "[%.,;:!%?'\"%)]"
local URL_BEFORE = "[%w%.%-/@:]"

---Where a chat line's plain text (Chat.PlainSpans) has a web address: http://, https://, or www.,
---any case, up to the next space, without a mark that ends the sentence. Text already in a link
---is never one.
---@param text string
---@return table[] spans each { from, to }, bytes of `text`
function Chat.FindURLs(text)
    local found = {}
    if not (find(text, "://", 1, true) or find(lower(text), "www.", 1, true)) then
        return found
    end
    local lowered = lower(text)
    for _, span in ipairs(Chat.PlainSpans(text)) do
        local at, last = span[1], span[2]
        while at <= last do
            local from, kind
            for index, pattern in ipairs(URL_STARTS) do
                local s = find(lowered, pattern, at)
                if s and s <= last and (not from or s < from) then
                    from, kind = s, index
                end
            end
            if not from then
                break
            end
            local _, to = find(text, URL_BODY, from)
            to = min(to or from, last)
            while to > from and find(sub(text, to, to), URL_TRAIL) do
                to = to - 1
            end
            local after = from == span[1] or not find(sub(text, from - 1, from - 1), URL_BEFORE)
            if after and find(sub(lowered, from, to), URL_VALID[kind]) then
                found[#found + 1] = { from, to }
                at = to + 1
            else
                at = from + 1
            end
        end
    end
    return found
end

---Where a chat line's plain text (Chat.PlainSpans) has any of `words` as a whole word, ignoring
---case (ns.Text.Lower). A word may be several ("LFM BRD"). Never inside a link or a web address
---(Chat.FindURLs). Where two overlap, the one that starts first, then the longer, is kept.
---@param text string
---@param words string[]
---@return table[] spans each { from, to }, bytes of `text`
function Chat.FindWords(text, words)
    local wanted = {}
    for _, word in ipairs(words) do
        if type(word) == "string" and word ~= "" then
            wanted[#wanted + 1] = ns.Text.Lower(word)
        end
    end
    if #wanted == 0 then
        return {}
    end
    -- Lower keeps every letter's length, so a place in it is the same place in the line.
    local lowered = ns.Text.Lower(text)
    local found, urls
    for _, word in ipairs(wanted) do
        if find(lowered, word, 1, true) then
            found = found or {}
            urls = urls or Chat.FindURLs(text)
            for _, span in ipairs(Chat.PlainSpans(text)) do
                local at = span[1]
                while true do
                    local from, to = find(lowered, word, at, true)
                    if not from or to > span[2] then
                        break
                    end
                    if not wordEnd(text, from - 1, span[1]) and not (to < span[2] and wordStart(text, to + 1))
                        and not inside(urls, from, to) then
                        found[#found + 1] = { from, to }
                    end
                    at = from + 1
                end
            end
        end
    end
    return found and apart(found) or {}
end

---A chat line with each span (in order and apart, as the finders above give them) replaced by
---`fn(piece)`, the text it covers.
---@param text string
---@param spans table[]
---@param fn fun(piece: string): string
---@return string
function Chat.ReplaceSpans(text, spans, fn)
    if #spans == 0 then
        return text
    end
    local pieces, at = {}, 1
    for _, span in ipairs(spans) do
        pieces[#pieces + 1] = sub(text, at, span[1] - 1)
        pieces[#pieces + 1] = fn(sub(text, span[1], span[2]))
        at = span[2] + 1
    end
    pieces[#pieces + 1] = sub(text, at)
    return concat(pieces)
end

-- Message filters --------------------------------------------------------------------------------
-- A filter decides, for each chat window, whether a chat event's line shows there: it returns
-- true to hide it. Probe: ChatFrameUtil's on Mainline, the older global on other clients.

local function filterApi(utilName, globalName)
    local util = _G.ChatFrameUtil
    if type(util) == "table" and type(util[utilName]) == "function" then
        return util[utilName]
    end
    local legacy = _G[globalName]
    if type(legacy) == "function" then
        return legacy
    end
end

-- The yellow "Interface action failed because of an AddOn" line ---------------------------------
-- Forever's controller navigation prints it whenever addon code reaches it (EnsureIsSecure in
-- Blizzard_GamepadSmartNavigation), which opening Settings to one of our pages does every time:
-- SettingsPanel focuses its list through SmartNavigation:EnterFocusGroup. With the controller
-- interface off, what it refused is only where a controller's focus goes, which nobody is using,
-- so the line reports nothing the player can act on. Picking one of our pages in the sidebar does
-- it too, however Settings was opened (seen in game, build 70888, 2026-11-14).

---Whether a stack is the controller navigation refusing addon code where nothing is lost: inside
---Blizzard's Settings panel, or any refusal while the controller interface is off. The panel
---lists every addon's entry, so its sidebar and the page it shows are tainted whoever's turn it
---is: picking a page (SettingsPanelMixin:FocusContainer, Blizzard_Settings_Shared) or drawing the
---sidebar again (Blizzard_CategoryList.lua) is refused for any addon with a Settings entry.
---@param stack any
---@return boolean
function Chat.HarmlessRefusal(stack)
    if not (ns.IsText(stack) and find(stack, "Blizzard_GamepadSmartNavigation", 1, true)) then
        return false
    end
    return find(stack, "Blizzard_Settings", 1, true) ~= nil
        or find(stack, "Blizzard_CategoryList.lua", 1, true) ~= nil or not ns.Gamepad.On()
end

local quieted = false

---Keeps that line out of chat when it's a harmless refusal (`HarmlessRefusal`), from the first
---call on. The game writes it straight into the chat window with no event, so no filter sees it:
---it's emptied right after it's added (`EmptyLines`). Any other cause still shows. The game writes
---the line only the first time in a session, so after a harmless one is emptied, a later real one
---isn't written either; Error Catcher still catches those.
function Chat.QuietRefusals()
    local util = _G.ChatFrameUtil
    if quieted or not (util and util.AddSystemMessage and _G.hooksecurefunc and _G.debugstack) then
        return
    end
    quieted = true
    _G.hooksecurefunc(util, "AddSystemMessage", function(message)
        local line, frame = _G.INTERFACE_ACTION_BLOCKED, _G.DEFAULT_CHAT_FRAME
        if not (line and frame and frame.TransformMessages and ns.IsText(message) and message == line) then
            return
        end
        if Chat.HarmlessRefusal(_G.debugstack(2)) then
            Chat.EmptyLines(frame, function(text)
                return text == line
            end)
        end
    end)
end

---Hides chat lines of `event` for which `fn(frame, event, ...)` returns true, in every chat
---window. Adding the same `fn` twice changes nothing. Returns false on a client without filters.
---@param event string such as "CHAT_MSG_WHISPER"
---@param fn function
---@return boolean
function Chat.AddFilter(event, fn)
    local add = filterApi("AddMessageEventFilter", "ChatFrame_AddMessageEventFilter")
    if not add then
        return false
    end
    add(event, fn)
    return true
end

---Takes away a filter added with Chat.AddFilter.
---@param event string
---@param fn function
function Chat.RemoveFilter(event, fn)
    local remove = filterApi("RemoveMessageEventFilter", "ChatFrame_RemoveMessageEventFilter")
    if remove then
        remove(event, fn)
    end
end

-- Lines by the client's own text ------------------------------------------------------------------
-- The game's own chat lines ("You have learned a new spell: %s.") are its format strings filled
-- in, so a line is found by the format string's name and matches in any language.

local stampPatterns = {} -- a timestamp format -> its Chat.TimestampPattern

---Patterns for the client's own chat lines, from the names of its format strings
---(ERR_LEARN_SPELL_S), in the player's language. Each matches a whole line and captures what each
---%s and %d stands for. A name this client doesn't have is left out.
---@param names string[]
---@return string[]
function Chat.LinePatterns(names)
    local patterns = {}
    for _, name in ipairs(names) do
        local text = _G[name]
        if type(text) == "string" and text ~= "" then
            patterns[#patterns + 1] = "^" .. ns.Text.FormatPattern(text, true) .. "$"
        end
    end
    return patterns
end

---What a chat line's first matching pattern captured (the line itself for a pattern with no
---captures), or nil when it matches none. A chat timestamp in front of the line is skipped. Nil for
---a line that can't be read (secret).
---@param text any
---@param patterns string[] from Chat.LinePatterns
---@return table? captures the strings captured, in order
function Chat.MatchLine(text, patterns)
    if not ns.IsText(text, true) then
        return nil
    end
    local stampFormat = Chat.TimestampFormat()
    if stampFormat then
        local stamp = stampPatterns[stampFormat]
        if not stamp then
            stamp = Chat.TimestampPattern(stampFormat)
            stampPatterns[stampFormat] = stamp
        end
        text = gsub(text, stamp, "", 1)
    end
    for _, pattern in ipairs(patterns) do
        local found = { match(text, pattern) }
        if found[1] then
            return found
        end
    end
end

-- The main window's margins ---------------------------------------------------------------------
-- Edit Mode keeps the main chat window clear of every screen edge by as much as its selection box
-- reaches past it (EditModeSystemMixin's UpdateClampOffsets, and the box's anchors in
-- EditModeChatFrameSystemTemplate: 32 left for the buttons, 60 up for the tabs, 25 right, 32 down
-- for the edit box; build 1.60.1.70205). A module that takes one of those away from the window
-- takes the margin with it. Only ChatFrame1 is an Edit Mode system: the other windows have none.

---How far past the window its background reaches (FloatingBorderedFrame's Background), so a
---margin of this puts the background on the screen's edge.
Chat.MARGIN = { left = -2, bottom = -6 }

local SIDES = { left = 1, right = 2, top = 3, bottom = 4 }
local margins = {} -- side -> the margin a module asked for
local theirs = {} -- side -> Blizzard's own, to give back
local marginsHooked

-- Sets the margins asked for. Also after Blizzard works its own out again, as it does each time
-- Edit Mode lays the window's selection box out.
local function applyMargins()
    local frame = _G.ChatFrame1
    if not (next(margins) and frame and frame.GetClampRectInsets and frame.SetClampRectInsets) then
        return
    end
    local insets = { frame:GetClampRectInsets() }
    local changed = false
    for side, value in pairs(margins) do
        local i = SIDES[side]
        if insets[i] ~= value then
            theirs[side] = insets[i]
            insets[i] = value
            changed = true
        end
    end
    if changed then
        frame:SetClampRectInsets(insets[1], insets[2], insets[3], insets[4])
    end
end

---Sets how far the main chat window stays from one edge of the screen, in place of the margin
---Edit Mode keeps there, or gives Blizzard's back with nil. One module to a side.
---@param side string "left", "right", "top" or "bottom"
---@param value? number as SetClampRectInsets takes it: negative keeps the window that far in
function Chat.SetMargin(side, value)
    local frame = _G.ChatFrame1
    if not (SIDES[side] and frame and frame.GetClampRectInsets and frame.SetClampRectInsets) then
        return
    end
    if value ~= nil then
        margins[side] = value
        -- Hooked once, since a hook can't be taken off; it does nothing with no margin asked for.
        if not marginsHooked and hooksecurefunc and frame.UpdateClampOffsets then
            marginsHooked = true
            hooksecurefunc(frame, "UpdateClampOffsets", applyMargins)
        end
        applyMargins()
        return
    end
    local ours, was = margins[side], theirs[side]
    margins[side], theirs[side] = nil, nil
    if ours ~= nil and was ~= nil then
        local insets = { frame:GetClampRectInsets() }
        if insets[SIDES[side]] == ours then
            insets[SIDES[side]] = was
            frame:SetClampRectInsets(insets[1], insets[2], insets[3], insets[4])
        end
    end
end

-- The button column ----------------------------------------------------------------------------
-- Each module that adds a button gives it a key and an order; they stack under Blizzard's own
-- buttons, lowest order first, so two modules never put theirs in the same spot.

local column = {} -- { key, button, order, label }, sorted by order
local laying
local laidOut = {} -- callbacks after each layout (Chat.OnLayout)
local ours = setmetatable({}, { __mode = "k" }) -- the buttons Chat.NewButton made, to their label
-- The buttons that don't fit above Blizzard's chat menu button (a short chat window, issue #2):
-- hidden, with an entry in that button's menu instead, by key.
local folded = {}

-- The frame holding Blizzard's chat buttons, which ours join so they show and fade with them. Read
-- from the buttons each time, since another addon (Leatrix Plus' Hide chat buttons) can move them
-- out of the chat window's button frame.
local function host()
    local anchor = Chat.Anchor()
    local parent = anchor and anchor:GetParent()
    if parent then
        return parent
    end
    local frame = _G.ChatFrame1
    return frame and (frame.buttonFrame or frame.ButtonFrame) or UIParent
end

---The docked chat window in front, when it isn't the main one. Blizzard's chat buttons are in the
---main window's button frame (ChatFrame1ButtonFrame, FloatingChatFrame.xml), which hides with the
---main window while another tab is in front, so they, and ours with them, are only there on the
---first tab. Every docked window is laid over the main one (FCFDock_AddChatFrame's SetAllPoints)
---and has a button frame of its own (`buttonFrame`) at full alpha, in the same place.
---@return table? window
function Chat.FrontTab()
    -- The dock is made as the chat loads (FloatingChatFrame.lua), so by name, not as a field.
    local dock, main = _G["GENERAL_CHAT_DOCK"], _G.ChatFrame1
    local front = dock and dock.selected
    if front and main and front ~= main and front.isDocked and front.buttonFrame then
        return front
    end
    return nil
end

---The chat window the player is looking at: the tab they last clicked while it's still on screen,
---else the docked window in front, else the main one. SELECTED_CHAT_FRAME changes only when a tab
---is clicked (FCF_Tab_OnClick), and closing that window (FCF_Close) leaves it there, so after a
---whisper tab is read and closed it still names that hidden window. A docked window that isn't in
---front is hidden too, so it gives way to the dock's choice.
---@return table? window
function Chat.Selected()
    local clicked, dock = _G.SELECTED_CHAT_FRAME, _G["GENERAL_CHAT_DOCK"]
    if clicked and clicked.IsShown and clicked:IsShown() then
        return clicked
    end
    return dock and dock.selected or _G.ChatFrame1
end

---A small button in the art of Blizzard's chat menu and channel buttons, with an icon on it, for
---the column (Chat.AddButton). It sits in the frame that holds them, so it fades with them.
---@param texture string the icon's texture path
---@param onClick function
---@param title string the tooltip's first line
---@param text string the tooltip's description
---@return table button with `.icon`
function Chat.NewButton(texture, onClick, title, text)
    local b = CreateFrame("Button", nil, host())
    ours[b] = format("|T%s:16:16|t %s", texture, title)
    local template = Chat.Anchor()
    b:SetSize(template and template:GetWidth() or 32, template and template:GetHeight() or 32)
    b:SetNormalAtlas("chatframe-button-up")
    b:SetPushedAtlas("chatframe-button-down")
    b:SetHighlightAtlas("chatframe-button-highlight")
    local icon = b:CreateTexture(nil, "OVERLAY")
    icon:SetTexture(texture)
    icon:SetSize(16, 16)
    icon:SetPoint("CENTER")
    b.icon = icon
    b:SetScript("OnMouseDown", function()
        icon:SetPoint("CENTER", 1, -1)
    end)
    b:SetScript("OnMouseUp", function()
        icon:SetPoint("CENTER", 0, 0)
    end)
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

---The last of Blizzard's own chat buttons, which ours go under.
---@return table?
function Chat.Anchor()
    return _G.ChatFrameChannelButton or _G.ChatFrameMenuButton
end

---Whether Blizzard's chat buttons can't be seen, so ours can't either: most likely another chat
---addon hid them or put its own chat in place of Blizzard's (issue #2). Also true for a moment
---while the chat window itself is hidden.
---@return boolean
function Chat.ButtonsHidden()
    local anchor = Chat.Anchor()
    if anchor and anchor:IsShown() and Chat.FrontTab() then
        return false -- only behind another tab, which is Blizzard's own doing
    end
    return not (anchor and anchor:IsVisible())
end

---Whether the button `key` added is in the chat menu button's menu, since the chat window is too
---short for it in the column.
---@param key string
---@return boolean
function Chat.Folded(key)
    return folded[key] ~= nil
end

---The notices for a module with a button in the column: a gray row while Blizzard's chat buttons are
---hidden, saying what still works without the button, and one while the chat window is too short
---for it, saying where it went.
---@param key string the key its button was added with (the module's name)
---@param text string
---@param description string
---@param shown? function only while this is true as well (the button's option is on). Settings calls
---a notice's `shown` with nothing, so it reads the module's settings itself (issue #5).
---@return table notices for `module.notice`
function Chat.HiddenNotice(key, text, description, shown)
    return {
        {
            text = text, description = description,
            shown = function()
                return (not shown or shown()) and Chat.ButtonsHidden() and not ns.Gamepad.On()
            end,
        },
        -- With the controller interface on it's Blizzard that hides them (FloatingChatFrame.lua).
        ns.Gamepad.HidesNotice(),
        {
            text = ns.L.CHAT_BUTTON_FOLDED, description = ns.L.CHAT_BUTTON_FOLDED_DESC,
            shown = function()
                return (not shown or shown()) and not Chat.ButtonsHidden() and Chat.Folded(key)
            end,
        },
    }
end

-- Blizzard's voice Deafen and Mute buttons sit under the channel button while in a voice channel
-- (FloatingChatFrameVoiceChat.xml), so the column starts below them then, and moves when they
-- show or hide.
local voiceHooked
local function top()
    local mute, deafen = _G.ChatFrameToggleVoiceMuteButton, _G.ChatFrameToggleVoiceDeafenButton
    if not voiceHooked then
        voiceHooked = true
        for _, button in ipairs({ deafen or false, mute or false }) do
            if button and button.HookScript then
                button:HookScript("OnShow", Chat.Layout)
                button:HookScript("OnHide", Chat.Layout)
            end
        end
    end
    if mute and mute:IsShown() then
        return mute
    elseif deafen and deafen:IsShown() then
        return deafen
    end
    return Chat.Anchor()
end

-- How low the column can reach, in screen pixels: the top of Blizzard's chat menu button (the
-- speech bubble), which sits at the bottom of the button frame (FloatingChatFrame.xml), so a short
-- chat window doesn't push our buttons under it (issue #2). Nil when it isn't under the column:
-- hidden, or moved by another addon.
local function lowest(above)
    local menu = _G.ChatFrameMenuButton
    if not (menu and menu:IsShown()) then
        return nil
    end
    local menuTop, menuLeft, menuRight = menu:GetTop(), menu:GetLeft(), menu:GetRight()
    local aboveBottom, aboveLeft, aboveRight = above:GetBottom(), above:GetLeft(), above:GetRight()
    if not (menuTop and menuLeft and menuRight and aboveBottom and aboveLeft and aboveRight) then
        return nil
    end
    local scale, aboveScale = menu:GetEffectiveScale(), above:GetEffectiveScale()
    menuTop = menuTop * scale
    if menuTop > aboveBottom * aboveScale or menuLeft * scale >= aboveRight * aboveScale
        or menuRight * scale <= aboveLeft * aboveScale then
        return nil
    end
    return menuTop
end

local function show(button, shown)
    button:SetAlpha(shown and 1 or 0)
    button:EnableMouse(shown)
end

-- The chat window's size and the menu button change what fits, so the column is laid out again
-- then, and once more on the next frame, when every button's place has caught up with the new
-- size. Hooked once for each frame, since a hook can't be taken off.
local again
local function layoutAgain()
    again = nil
    Chat.Layout()
end
local function onResize()
    Chat.Layout()
    if not again and C_Timer then
        again = true
        C_Timer.After(0, layoutAgain)
    end
end
local watched = setmetatable({}, { __mode = "k" })
local function watch(frame, ...)
    if frame and not watched[frame] and frame.HookScript then
        watched[frame] = true
        for i = 1, select("#", ...) do
            frame:HookScript((select(i, ...)), onResize)
        end
    end
end

-- What a button has waiting (Whisper Window's unread whispers), by key: shown on the button by
-- its module, and on the chat menu button and in its menu while the button is folded there.
local badges = {}
local menuBadge -- our glow and count over the chat menu button, made when first needed

local function updateMenuBadge()
    local total = 0
    for key, count in pairs(badges) do
        if folded[key] then
            total = total + count
        end
    end
    local menu = _G.ChatFrameMenuButton
    if total == 0 or not menu then
        if menuBadge then
            menuBadge.pulse:Stop()
            menuBadge:Hide()
        end
        return
    end
    if not menuBadge then
        -- Like Whisper Window's own button: the chat buttons' highlight pulsing, and the count.
        menuBadge = CreateFrame("Frame", nil, menu)
        menuBadge:SetAllPoints()
        menuBadge:SetFrameLevel(menu:GetFrameLevel() + 2)
        local glow = menuBadge:CreateTexture(nil, "OVERLAY")
        glow:SetAllPoints()
        glow:SetAtlas("chatframe-button-highlight")
        glow:SetBlendMode("ADD")
        local pulse = glow:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(0.1)
        fade:SetToAlpha(1)
        fade:SetDuration(0.8)
        fade:SetSmoothing("IN_OUT")
        menuBadge.pulse = pulse
        menuBadge.count = menuBadge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        menuBadge.count:SetPoint("BOTTOMRIGHT", 0, 0)
    end
    menuBadge.count:SetText(total)
    menuBadge:Show()
    if not menuBadge.pulse:IsPlaying() then
        menuBadge.pulse:Play()
    end
end

---Says how many things the button `key` added has waiting (0 for none). While the button is in the
---chat menu, the chat menu button glows with the count, and the button's line shows it.
---@param key string
---@param count number
function Chat.SetBadge(key, count)
    badges[key] = count and count > 0 and count or nil
    updateMenuBadge()
end

-- The folded buttons at the end of Blizzard's chat menu, after a line, in the column's order.
local function addFolded(_, root)
    local any = false
    for _, entry in ipairs(column) do
        if folded[entry.key] then
            if not any then
                any = true
                root:CreateDivider()
            end
            local button = entry.button
            local label = entry.label or entry.key
            if badges[entry.key] then
                label = format("%s |cffffd200(%d)|r", label, badges[entry.key])
            end
            root:CreateButton(label, function()
                button:Click()
            end)
        end
    end
end

local menuAdded
local function addToMenu()
    -- Probe: Menu.ModifyMenu and the menu's tag are Mainline's (ChatFrameMenuButton.lua).
    if not menuAdded and Menu and Menu.ModifyMenu then
        menuAdded = true
        Menu.ModifyMenu("MENU_CHAT_SHORTCUTS", addFolded)
    end
end

---Puts the buttons in the column back in place. Modules call it again when something moves one.
---Those that don't fit above the chat menu button are hidden and listed in its menu instead.
function Chat.Layout()
    if not column[1] then
        return
    end
    local previous = top()
    if not previous then
        return
    end
    laying = true
    local parent = host()
    watch(parent, "OnSizeChanged")
    watch(_G.ChatFrameMenuButton, "OnShow", "OnHide")
    local bottom = lowest(previous)
    local y = bottom and previous:GetBottom() * previous:GetEffectiveScale()
    for _, entry in ipairs(column) do
        local button = entry.button
        -- Ours follow Blizzard's buttons if an addon moved them; Social Button moves its own.
        if ours[button] and button:GetParent() ~= parent then
            button:SetParent(parent)
        end
        button:ClearAllPoints()
        button:SetPoint("TOP", previous, "BOTTOM", 0, -2)
        previous = button
        local fits = true
        if y then
            -- Where it really is now, read back; where it should be when that isn't known yet.
            local scale = button:GetEffectiveScale()
            y = y - (2 + button:GetHeight()) * scale
            local real = button:GetBottom()
            fits = (real and real * scale or y) >= bottom
        end
        if not fits and not folded[entry.key] then
            folded[entry.key] = button
            show(button, false)
            addToMenu()
        elseif fits and folded[entry.key] then
            folded[entry.key] = nil
            show(button, true)
        end
    end
    laying = false
    updateMenuBadge()
    for _, fn in ipairs(laidOut) do
        fn()
    end
end

---Calls `fn` after every layout of the column: a button was added, taken away, folded into the
---menu, or brought back, each at the alpha the column gives it. For a module that sets the
---buttons' alpha itself (Hide Chat Buttons), to set it again. A callback can't be taken away, so
---`fn` checks whether its module is on. Add it once, as the file loads.
---@param fn function
function Chat.OnLayout(fn)
    laidOut[#laidOut + 1] = fn
end

---Whether a button of the column is folded into the chat menu now, so it stays unseen.
---@param button table
---@return boolean
function Chat.IsFoldedButton(button)
    for _, other in pairs(folded) do
        if other == button then
            return true
        end
    end
    return false
end

---Whether the column is being laid out right now, so a hook on SetPoint can ignore our own moves.
---@return boolean
function Chat.IsLaying()
    return laying == true
end

---Adds a button to the column (or moves it, when the key is already there).
---@param key string the module's name
---@param button table
---@param order number
---@param label? string its line in the chat menu while it doesn't fit (Chat.NewButton's has one)
function Chat.AddButton(key, button, order, label)
    Chat.RemoveButton(key, true)
    column[#column + 1] = { key = key, button = button, order = order, label = label or ours[button] }
    table.sort(column, function(a, b)
        return a.order < b.order
    end)
    Chat.Layout()
end

---Takes a button out of the column. It stays where it is; the caller puts it back or hides it.
---@param key string
---@param quiet? boolean skip laying out the rest
function Chat.RemoveButton(key, quiet)
    for i, entry in ipairs(column) do
        if entry.key == key then
            table.remove(column, i)
            if folded[key] then
                folded[key] = nil
                show(entry.button, true)
            end
            break
        end
    end
    badges[key] = nil
    updateMenuBadge()
    if not quiet then
        Chat.Layout()
    end
end
