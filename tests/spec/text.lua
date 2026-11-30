-- Text: numbers, clocks, durations, yards, versions, "ago", plain text, format patterns,
-- splitting chat, and a bar's status text.
local T = ...
local ns, eq = T.ns, T.eq

eq(ns.Text.Number(12345), "big:12345", "Number uses the client's separators")
eq(ns.Text.Lower("Raid NIGHT"), "raid night", "Lower: A to Z")
-- The Cyrillic alphabet's capitals in its three runs (Ё, А..П, Р..Я) and the German umlauts.
eq(ns.Text.Lower("\208\129\208\144\208\159\208\160\208\175"), "\209\145\208\176\208\191\209\128\209\143",
    "Lower: Cyrillic capitals")
eq(ns.Text.Lower("\209\145\208\176\209\143"), "\209\145\208\176\209\143", "Lower: Cyrillic lowercase stays")
eq(ns.Text.Lower("\195\132\195\150\195\156\195\159"), "\195\164\195\182\195\188\195\159", "Lower: umlauts, and ss stays")
eq(ns.Text.Lower("2\195\1513"), "2\195\1513", "Lower: the multiplication sign isn't a letter")
eq(ns.Text.Lower("\234\176\128\228\189\160"), "\234\176\128\228\189\160", "Lower: Korean and Chinese stay")
eq(ns.Text.Decimal(4.6), "4.6", "Decimal drops trailing zeros")
eq(ns.Text.Decimal(4.1666), "4.17", "Decimal rounds to two places")
eq(ns.Text.Decimal(5), "5", "Decimal drops the point")
eq(ns.Text.Decimal(100), "100", "Decimal keeps a whole number's zeros")
eq(ns.Text.Decimal(-0.001), "0", "Decimal never says -0")
eq(ns.Text.Decimal(0.12345, 3), "0.123", "Decimal takes the places")
eq(ns.Text.Decimal(-9.3478), "-9.35", "Decimal keeps the sign")
eq(ns.Text.Clock(0), "0:00", "Clock zero")
eq(ns.Text.Clock(42), "0:42", "Clock seconds")
eq(ns.Text.Clock(725), "12:05", "Clock minutes")
eq(ns.Text.Clock(41.6), "0:42", "Clock rounds")
eq(ns.Text.Clock(3599.6), "1:00:00", "Clock rounds up to an hour")
eq(ns.Text.Clock(3725), "1:02:05", "Clock hours")
eq(ns.Text.Clock(-0.6), "0:00", "Clock never goes below zero")
eq(ns.Text.Seconds(1), "1 Second", "one second")
eq(ns.Text.Seconds(5), "5 Seconds", "seconds")
eq(ns.Text.Minutes(1), "1 Minute", "one minute")
eq(ns.Text.Minutes(10), "10 Minutes", "minutes")
eq(ns.Text.Hours(1), "1 Hour", "one hour")
eq(ns.Text.Hours(12), "12 Hours", "hours")
do
    local one, two, three = { "a" }, { "one", "many" }, { "one", "few", "many" }
    local Plural = ns.Text.Plural
    eq(Plural(one, 1) .. Plural(one, 7), "aa", "Plural: one form is used for every number")
    eq(Plural(two, 1), "one", "Plural: two forms, 1")
    eq(Plural(two, 0) .. Plural(two, 2) .. Plural(two, 21), "manymanymany", "Plural: two forms, the rest")
    local got = {}
    for _, n in ipairs({ 1, 21, 101, 2, 4, 23, 5, 11, 12, 14, 20, 111, 0 }) do
        got[#got + 1] = Plural(three, n)
    end
    eq(table.concat(got, " "), "one one one few few few many many many many many many many",
        "Plural: three forms follow the Slavic rule")
end
eq(ns.Text.Yards(119.6), "120 yds", "Yards rounds")
eq(ns.Text.Yards(1500), "1500 yds", "Yards without the client's short numbers")
AbbreviateNumbers = function(n) return (n / 1000) .. "K" end
IN_GAME_NAVIGATION_RANGE = "%s yards"
eq(ns.Text.Yards(1500), "1.5K yards", "Yards in the game's words, shortened")
eq(ns.Text.Yards(999), "999 yards", "Yards under 1000 aren't shortened")
IN_GAME_NAVIGATION_RANGE = "%s |4yd:yds" -- Forever's own, its plural escape left open
eq(ns.Text.Yards(120), "120 |4yd:yds;", "Yards closes the game's open plural escape")
IN_GAME_NAVIGATION_RANGE = "%s |4yd:yds;"
eq(ns.Text.Yards(120), "120 |4yd:yds;", "Yards leaves a closed plural escape alone")
IN_GAME_NAVIGATION_RANGE = "%s |4yd:yds; away"
eq(ns.Text.Yards(120), "120 |4yd:yds; away", "Yards leaves text after a closed escape alone")
AbbreviateNumbers, IN_GAME_NAVIGATION_RANGE = nil, nil
eq(ns.Text.NewerVersion("0.8.0", "0.7.0"), true, "newer version")
eq(ns.Text.NewerVersion("0.10.0", "0.9.2"), true, "newer version by number, not text")
eq(ns.Text.NewerVersion("0.7.0", "0.7.0"), false, "same version")
eq(ns.Text.NewerVersion("0.7", "0.7.0"), false, "missing part is zero")
eq(ns.Text.NewerVersion("0.7.0", "0"), true, "anything after 0")
eq(ns.Text.NewerVersion("1.0.0", "1.0.0-beta.1"), true, "release after its pre-release")
eq(ns.Text.NewerVersion("1.0.0-beta.1", "1.0.0"), false, "pre-release before its release")
eq(ns.Text.NewerVersion("1.0.0-beta.2", "1.0.0-beta.1"), true, "later pre-release")
eq(ns.Text.NewerVersion("1.0.0-beta.1", "0.10.0"), true, "pre-release after the last release")
eq(ns.Text.NewerVersion("1.0.0-beta.1", "1.0.0-beta.1"), false, "same pre-release")
eq(ns.Text.Ago(5), "just now", "ago now")
eq(ns.Text.Ago(60), "1m ago", "ago minute")
eq(ns.Text.Ago(3599), "59m ago", "ago last minute")
eq(ns.Text.Ago(3600), "1h ago", "ago hour")
eq(ns.Text.Ago(86400 * 2 + 5), "2d ago", "ago days")
-- Known only to the day (Auctionator's prices): under a day is today, never just now.
eq(ns.Text.Ago(0, true), "today", "ago whole days: seen today")
eq(ns.Text.Ago(3600 * 5, true), "today", "ago whole days: hours are still today")
eq(ns.Text.Ago(86400, true), "1d ago", "ago whole days: a day")
eq(ns.Text.Ago(86400 * 2 + 5, true), "2d ago", "ago whole days: days as before")
eq(ns.Text.Plain("|cffff0000red|r text"), "red text", "plain color")
eq(ns.Text.Plain("|cnCOLOR:named|r"), "named", "plain named color")
eq(ns.Text.Plain("|Hplayer:Bob:1|h[Bob]|h: hi"), "[Bob]: hi", "plain link keeps its text")
eq(ns.Text.Plain("a |TInterface\\Icon:0|t b |A:Raid:14:14|a c"), "a  b  c", "plain textures")
eq(ns.Text.Plain("100||"), "100|", "plain escaped pipe")
eq(ns.Text.Plain("Requires Mining (75)"), "Requires Mining (75)", "plain text without codes is kept")
eq(ns.Text.Plain("a||rb ||cffffffffc |cff00ff00d|r"), "a|rb |cffffffffc d",
    "plain escaped pipe before a code letter")

local function matches(formatString, text, capture)
    return text:match("^" .. ns.Text.FormatPattern(formatString, capture) .. "$")
end
eq(matches("Requires %s (%d)", "Requires Mining (75)", true), "Mining", "format pattern captures")
eq(select(2, matches("Requires %s (%d)", "Requires Mining (75)", true)), "75",
    "format pattern captures numbers")
eq(matches("%2$s from %1$s.", "Axe from Bob.", true), "Axe", "format pattern reordered")
eq(matches("Collected (%d/%d)", "Collected (1/3)") ~= nil, true, "format pattern without captures")
eq(matches("Collected (%d/%d)", "Collected (a/3)"), nil, "format pattern %d needs digits")
eq(matches("Press %s to submit", "Press [F1] to submit") ~= nil, true, "format pattern escapes")

-- Fill and FormatArgs, with the client's own level line strings (build 1.60.1.71139).
do
    local Fill, Args = ns.Text.Fill, ns.Text.FormatArgs
    local LEVEL = { pattern = "[%d%?]+" }
    eq(Fill("Level %s %s", { "52", "Gnome" }), "Level 52 Gnome", "Fill in order")
    eq(Fill("%2$s %1$s-го уровня", { "52", "Гном" }), "Гном 52-го уровня", "Fill reordered")
    eq(Fill("100%% of %d", { 7 }), "100% of 7", "Fill keeps a percent sign")
    eq(Fill("Level %s |c%s%s %s|r", { "52", "ffffffff", "Gnome", "Mage" }),
        "Level 52 |cffffffffGnome Mage|r", "Fill PLAYER_LEVEL")

    local args = Args("Level %s %s (%s)", "Level 52 Night Elf (Player)", { [1] = LEVEL, [3] = "Player" })
    eq(args and args[1], "52", "FormatArgs: the level")
    eq(args and args[2], "Night Elf", "FormatArgs: a race of two words")
    eq(args and args[3], "Player", "FormatArgs: a known argument comes back")
    args = Args("Level %s %s (%s)", "Level ?? Orc (Player)", { [1] = LEVEL, [3] = "Player" })
    eq(args and args[1], "??", "FormatArgs: a level far above")
    eq(Args("Level %s %s (%s)", "Level 52 Beast (Elite)", { [1] = LEVEL, [3] = "Player" }), nil,
        "FormatArgs: a line not filled with the known text")
    eq(Args("Level %s %s (%s)", "Level 52 Gnome", { [1] = LEVEL, [3] = "Player" }), nil,
        "FormatArgs: a line of another format")
    args = Args("%2$s %1$s-го уровня (%3$s)", "Ночной эльф 52-го уровня (игрок)", { [1] = LEVEL, [3] = "игрок" })
    eq(args and args[1], "52", "FormatArgs reordered: the level")
    eq(args and args[2], "Ночной эльф", "FormatArgs reordered: the race")
    args = Args("等级 %s %s（%s）", "等级 52 侏儒（玩家）", { [1] = LEVEL, [3] = "玩家" })
    eq(args and args[2], "侏儒", "FormatArgs with full-width brackets")
    eq(Args("Collected (%d/%d)", "Collected (1/3)")[2], "3", "FormatArgs %d")

    -- Level Line's two rewrites, from what the game's line held.
    eq(Fill("%2$s %1$s-го уровня", { "52", "Гном" }), "Гном 52-го уровня", "without (Player), ruRU")
    eq(ns.Text.Plain(Fill("|c%2$s%4$s (%3$s)|r %1$s-го уровня", { "52", "ffffffff", "Гном", "Маг" })),
        "Маг (Гном) 52-го уровня", "with the class, ruRU")
end

local split = ns.Text.Split("short one", 20)
eq(#split, 1, "split leaves a short message whole")
eq(split[1], "short one", "split short text")
split = ns.Text.Split("aaaa bbbb cccc dddd", 10)
eq(#split, 2, "split long text in two")
eq(split[1], "aaaa bbbb", "split between words")
eq(split[2], "cccc dddd", "split rest")
split = ns.Text.Split("abcdefghijkl", 5)
eq(split[1], "abcde", "split a long word at the limit")
eq(#split, 3, "split a long word in pieces")
local link = "|cff1eff00|Hitem:123|h[Sword]|h|r"
split = ns.Text.Split("buy " .. link .. " now", 35) -- the link is 33 bytes
eq(split[1], "buy", "split keeps a link whole")
eq(split[2], link, "split puts the link in one piece")
eq(split[3], "now", "split after the link")
split = ns.Text.Split("buy " .. link, 20)
eq(split[2], link, "split keeps a link longer than the limit whole")
for i, piece in ipairs(ns.Text.Split(("word "):rep(200), 255)) do
    eq(#piece <= 255, true, "split piece " .. i .. " fits")
end

-- A bar's status text, as Blizzard's mana bar writes it for each statusTextDisplay.
local function status(...)
    return table.concat({ ns.Text.StatusText(...) }, "|")
end
eq(status(1234, 2000, "NUMERIC"), "big:1234 / big:2000||", "status text: numeric in the middle")
eq(status(1234, 2000, "NONE"), "big:1234 / big:2000||", "status text: None is numeric too, as Blizzard's")
eq(status(1234, 2000, "PERCENT"), "62%||", "status text: percent rounds up")
eq(status(1234, 2000, "BOTH"), "|62%|big:1234", "status text: both is percent left, value right")
eq(status(0, 2000, "PERCENT"), "0%||", "status text: empty")
AbbreviateLargeNumbers = function(n) return "short:" .. n end
eq(status(1234, 2000, "NUMERIC"), "short:1234 / short:2000||", "status text: abbreviated where the client can")
