-- Chat: colored lines, timestamps, offsets between colored and plain text, the hook on each
-- window's messages, and quieting harmless "Interface action failed" lines.
local T = ...
local ns, eq = T.ns, T.eq

-- Chat.Colored, Chat.Uncolor, and offsets between them
local Chat = ns.Chat
eq(Chat.Colored("hi", 1, 0, 0), "|cffff0000hi|r", "colored line")
eq(Chat.Colored("hi"), "hi", "colored without a color")
eq(Chat.Colored("[|cff00ff00Bob|r]: hi", 0, 0, 1),
    "|cff0000ff[|r|cff00ff00Bob|r|cff0000ff]: hi|r", "colored keeps a name's color apart from the line's")
eq(Chat.Colored("|Hplayer:Bob|h[|cff00ff00Bob|r]|h: |cnIQ4:|Hitem:1|h[Axe]|h|r", 1, 1, 1),
    "|cffffffff[|r|cff00ff00Bob|r|cffffffff]: |r|cnIQ4:[Axe]|r|cffffffff|r",
    "colored keeps link colors apart from the line's")
ITEM_QUALITY_COLORS = { [4] = { r = 1, g = 0.5, b = 0 } }
eq(Chat.Colored("|cnIQ4:[Axe]|r |cnIQ9:[Odd]|r"), "|cffff8000[Axe]|r |cnIQ9:[Odd]|r",
    "colored turns item quality into a color code")
ITEM_QUALITY_COLORS = nil
eq(Chat.Colored("|Hplayer:Bob|h[Bob]|h |TIcon:0|tx", 1, 1, 1), "|cffffffff[Bob] x|r",
    "colored drops links and textures")
eq(Chat.Colored("a||rb", 1, 1, 1), "|cffffffffa||rb|r", "colored keeps an escaped pipe")
-- Chat.HasTooltip: only the kinds of link the game's tooltip shows
eq(Chat.HasTooltip("item:6948:0:0:0:0:0:0:0:60"), true, "has tooltip: an item")
eq(Chat.HasTooltip("spell:133"), true, "has tooltip: a spell")
eq(Chat.HasTooltip("quest:783:1"), true, "has tooltip: a quest")
eq(Chat.HasTooltip("enchant:7418"), true, "has tooltip: an enchant")
eq(Chat.HasTooltip("player:Bob:12:WHISPER:BOB"), false, "has tooltip: not a player")
eq(Chat.HasTooltip("channel:CHANNEL:1"), false, "has tooltip: not a channel")
eq(Chat.HasTooltip("addon:Other:copy"), false, "has tooltip: not an addon's link")
eq(Chat.HasTooltip("urlIndex:24"), false, "has tooltip: not a URL")
eq(Chat.HasTooltip("garrmission:1"), false, "has tooltip: not a kind the click hands elsewhere")
eq(Chat.HasTooltip("item"), false, "has tooltip: a kind with nothing after it")
eq(Chat.HasTooltip("itemx:1"), false, "has tooltip: the whole kind, not its start")
eq(Chat.HasTooltip(""), false, "has tooltip: empty")
eq(Chat.HasTooltip(nil), false, "has tooltip: nil")
T.game.secret = "<secret>"
eq(Chat.HasTooltip(T.game.secret), false, "has tooltip: a secret link is left alone")
T.game.secret = nil
-- Chat.TimestampFormat and Chat.Stamp, as Blizzard's chat setting and BetterDate give them
eq(Chat.Stamp(), "", "no stamp while chat timestamps are off")
time, date = function() return 0 end, function(fmt) return "D(" .. fmt .. ")" end
ChatFrameUtil = { GetTimestampFormat = function() return "[%H:%M] " end }
eq(Chat.TimestampFormat(), "[%H:%M] ", "timestamp format from the chat setting")
eq(Chat.Stamp(), "D([%H:%M] )", "stamp without BetterDate")
TimeUtil = { BetterDate = function(fmt, t) return "B(" .. fmt .. t .. ")" end }
eq(Chat.Stamp(), "B([%H:%M] 0)", "stamp through BetterDate, like Blizzard's")
ChatFrameUtil.GetTimestampFormat = function() return nil end
eq(Chat.TimestampFormat(), nil, "timestamps off")
eq(Chat.Stamp(), "", "no stamp while off")
ChatFrameUtil, TimeUtil, time, date = nil, nil, nil, nil
local colored = "|cffff0000ab|cnRED:cd|r||e|r"
eq(Chat.Uncolor(colored), "abcd|e", "uncolor")
eq(Chat.Uncolor(Chat.Colored("[|cff00ff00Bob|r]: 5||6", 1, 0, 0)), "[Bob]: 5|6", "uncolor colored")
eq(Chat.PlainOffset(colored, 0), 0, "plain offset start")
eq(Chat.PlainOffset(colored, 12), 2, "plain offset after ab")
eq(Chat.PlainOffset(colored, 5), 0, "plain offset inside a code")
eq(Chat.PlainOffset(colored, #colored), 6, "plain offset end")
eq(Chat.ColoredOffset(colored, 0), 0, "colored offset start")
eq(Chat.ColoredOffset(colored, 2), 12, "colored offset after ab")
eq(Chat.ColoredOffset(colored, 3), 20, "colored offset after a code")
eq(Chat.ColoredOffset(colored, 5), 25, "colored offset after an escaped pipe")
eq(Chat.ColoredOffset(colored, 6), 26, "colored offset end, before the last code")

-- Chat.TimestampPattern
local function stamp(format, line)
    local _, finish = line:find(Chat.TimestampPattern(format))
    return finish and line:sub(1, finish)
end
eq(stamp("%I:%M ", "09:41 [Bob]: hi"), "09:41 ", "timestamp hours and minutes")
eq(stamp("[%H:%M:%S] ", "[21:05:09] hi"), "[21:05:09] ", "timestamp in brackets")
eq(stamp("%I:%M %p ", "9:41 PM hi"), "9:41 PM ", "timestamp with AM or PM")
eq(stamp("%I:%M ", "|Haddon:x|h09:41 |h hi"), nil, "timestamp not inside a link")
eq(stamp("%H:%M ", "[Bob]: 12:30 tonight"), nil, "timestamp only at the start")

-- Chat.FadeStep and Chat.FadeAmount: following Blizzard's fade of a chat window
eq(Chat.FadeStep(0, 1, 0.05, 0.1, 2), 0.5, "fade step: half a fade in")
eq(Chat.FadeStep(0.9, 1, 0.05, 0.1, 2), 1, "fade step: a fade in stops at its goal")
eq(Chat.FadeStep(1, 0, 0.5, 0.1, 2), 0.75, "fade step: a fade out at its own speed")
eq(Chat.FadeStep(0.1, 0, 0.5, 0.1, 2), 0, "fade step: a fade out stops at its goal")
eq(Chat.FadeStep(0, 1, 0.01, 0, 2), 1, "fade step: no time to fade in gets there at once")
eq(Chat.FadeStep(1, 0, 0.01, 0.1, 0), 0, "fade step: no time to fade out gets there at once")
eq(Chat.FadeStep(1, 1, 0.5, 0.1, 2), 1, "fade step: nothing to do at the goal")
eq(Chat.FadeAmount({ hasBeenFaded = true }), 1, "fade amount: a window Blizzard has faded in")
eq(Chat.FadeAmount({}), 0, "fade amount: a window the mouse is away from")

-- Chat.OnMessage: one hook a function on each window, called only with text that can be read.
do
    T.game.secret = "<secret>"
    local windows = { {}, {} }
    Chat.EachWindow = function(_, fn)
        for _, window in ipairs(windows) do
            fn(window)
        end
    end
    local hooks, seen, visited = {}, {}, 0
    local watcher = { Hook = function(_, frame, method, fn) hooks[frame] = method == "AddMessage" and fn end }
    local function onMessage(frame, text) seen[#seen + 1] = text end
    Chat.OnMessage(watcher, onMessage, function() visited = visited + 1 end)
    eq(visited, 2, "on message: the module's own work on each window")
    local first = hooks[windows[1]]
    eq(first ~= nil and first == hooks[windows[2]], true, "on message: the same hook on every window")
    first(windows[1], "hello")
    first(windows[1], T.game.secret)
    first(windows[1], nil)
    eq(table.concat(seen, ","), "hello", "on message: a line the game hides is skipped")
    Chat.OnMessage(watcher, onMessage)
    eq(hooks[windows[1]], first, "on message: turned on again, the same hook, so it's hooked once")
    T.game.secret = nil
end

-- Chat.EmptyLines: a line is taken out by emptying it in place, its color and the rest kept, never
-- by rebuilding the window's list of lines.
do
    local Chat = ns.Chat
    T.game.secret = "<secret>"
    local entries = {
        { "keep", 1, 1, 1 },
        { "gone", 1, 0, 0, 7 },
        { T.game.secret, 1, 1, 1 },
        { "gone", 0, 1, 0 },
    }
    local window = {
        TransformMessages = function(_, test, rewrite)
            for i, entry in ipairs(entries) do
                if test(unpack(entry)) then
                    entries[i] = { rewrite(unpack(entry)) }
                end
            end
        end,
        RemoveMessagesByPredicate = function() error("RemoveMessagesByPredicate taints the window") end,
    }
    Chat.EmptyLines(window, function(line)
        return line == "gone"
    end)
    eq(#entries, 4, "empty lines: every line stays in the window's list")
    T.same(entries[2], { "", 1, 0, 0, 7 }, "empty lines: a line emptied keeps its color and the rest")
    T.same(entries[4], { "", 0, 1, 0 }, "empty lines: every line the test takes")
    eq(entries[1][1], "keep", "empty lines: another line is left alone")
    eq(entries[3][1], T.game.secret, "empty lines: a secret line is never tested")
    Chat.EmptyLines({}, function() return true end)
    eq(entries[1][1], "keep", "empty lines: nothing on a client without TransformMessages")
    T.game.secret = nil
end

-- The yellow "Interface action failed" line: which refusals are harmless, and emptying the line.
do
    local Chat = ns.Chat
    local controller = false
    ns.Gamepad = { On = function() return controller end }
    local NAV = "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SmartNavigation.lua]:84: in function"
    local LIST = NAV .. "\n[Interface/AddOns/Blizzard_Settings_Shared/Blizzard_CategoryList.lua]:120:"
    eq(Chat.HarmlessRefusal(NAV), true, "refusal: the controller navigation, controller interface off")
    eq(Chat.HarmlessRefusal("[Interface/AddOns/Other/Other.lua]:5:"), false, "refusal: anything else is real")
    eq(Chat.HarmlessRefusal(nil), false, "refusal: no stack")
    controller = true
    eq(Chat.HarmlessRefusal(NAV), false, "refusal: with the controller interface on it's worth knowing")
    eq(Chat.HarmlessRefusal(LIST), true, "refusal: but not the Settings sidebar's")
    eq(Chat.HarmlessRefusal(NAV .. "\n[Interface/AddOns/Blizzard_Settings_Shared/Blizzard_SettingsPanel.lua]:1041:"),
        true, "refusal: nor picking a page in Settings")
    controller = false

    local stack, hook = NAV, nil
    local lines = {}
    INTERFACE_ACTION_BLOCKED = "Interface action failed because of an AddOn"
    ChatFrameUtil = { AddSystemMessage = function() end }
    hooksecurefunc = function(_, _, fn) hook = fn end
    debugstack = function() return stack end
    DEFAULT_CHAT_FRAME = {
        TransformMessages = function(_, test, rewrite)
            for i, line in ipairs(lines) do
                if test(line) then
                    lines[i] = (rewrite(line))
                end
            end
        end,
        -- Rebuilding the window's list of lines from our code taints it (Chat.EmptyLines).
        RemoveMessagesByPredicate = function() error("RemoveMessagesByPredicate taints the window") end,
    }
    Chat.QuietRefusals()
    local first = hook
    Chat.QuietRefusals()
    eq(hook, first, "quiet: hooked once")
    lines = { "hello", INTERFACE_ACTION_BLOCKED }
    hook(INTERFACE_ACTION_BLOCKED)
    eq(table.concat(lines, ","), "hello,", "quiet: a harmless refusal's line is emptied where it is")
    stack = "[Interface/AddOns/Other/Other.lua]:5:"
    lines = { "hello", INTERFACE_ACTION_BLOCKED }
    hook(INTERFACE_ACTION_BLOCKED)
    eq(#lines, 2, "quiet: a real one stays")
    stack = NAV
    hook("Something else")
    eq(#lines, 2, "quiet: another system message is left alone")
end

-- Chat.LinePatterns and Chat.MatchLine: the client's own lines by its format strings
do
    ERR_LEARN_SPELL_S = "You have learned a new spell: %s."
    DUEL_WINNER_RETREAT = "%2$s has fled from %1$s in a duel"
    CHAT_YOU_JOINED_NOTICE = "Joined Channel: |Hchannel:%d|h[%s]|h"
    MARKED_AFK = "You are now Away."
    local patterns = Chat.LinePatterns({ "ERR_LEARN_SPELL_S", "NOT_A_STRING_HERE", "DUEL_WINNER_RETREAT" })
    eq(#patterns, 2, "line patterns: a name the client lacks is left out")
    local link = "|cff71d5ff|Hspell:133:0|h[Fireball (Rank 2)]|h|r"
    local found = Chat.MatchLine("You have learned a new spell: " .. link .. ".", patterns)
    eq(found and found[1], link, "match line: a learned spell, its link captured")
    eq(Chat.MatchLine("You have learned a new spell: Fireball. Extra", patterns), nil,
        "match line: the whole line, not its start")
    eq(Chat.MatchLine("Bob says: You have learned a new spell: x.", patterns), nil,
        "match line: the whole line, not its end")
    found = Chat.MatchLine("Ann has fled from Bob in a duel", patterns)
    eq(found and found[1] .. "," .. found[2], "Ann,Bob", "match line: reordered arguments captured in order")
    local notice = Chat.LinePatterns({ "CHAT_YOU_JOINED_NOTICE" })
    found = Chat.MatchLine("Joined Channel: |Hchannel:2|h[2. Trade - City]|h", notice)
    eq(found and found[2], "2. Trade - City", "match line: a channel notice and its link")
    local plain = Chat.LinePatterns({ "MARKED_AFK" })
    found = Chat.MatchLine("You are now Away.", plain)
    eq(found and found[1], "You are now Away.", "match line: no captures gives the line")
    eq(Chat.MatchLine("You are now Awayx", plain), nil, "match line: a dot is a dot")
    eq(Chat.MatchLine(nil, plain), nil, "match line: nothing")
    eq(Chat.MatchLine("", plain), nil, "match line: empty")
    T.game.secret = "You are now Away."
    eq(Chat.MatchLine(T.game.secret, plain), nil, "match line: a secret line is left alone")
    T.game.secret = nil
    ChatFrameUtil = { GetTimestampFormat = function() return "[%H:%M] " end }
    found = Chat.MatchLine("[12:34] You are now Away.", plain)
    eq(found and found[1], "You are now Away.", "match line: a timestamp in front is skipped")
    ChatFrameUtil = nil
    ERR_LEARN_SPELL_S, DUEL_WINNER_RETREAT, CHAT_YOU_JOINED_NOTICE, MARKED_AFK = nil, nil, nil, nil
end
