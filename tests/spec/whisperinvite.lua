-- Whisper Invite's rules: which whispers ask for an invite, whose may be answered, what to do with
-- the group as it is, and the wait before the same player is answered again. The module's own
-- rules file is loaded onto a stand-in module, so these are its real rules.
local T = ...
local ns, eq = T.ns, T.eq

local internal = {}
ns.modules = { Invites = { internal = { whisperInvite = internal } } }
T.load("Modules/Automation/Invites/WhisperRules", ns)

-- Which whispers ask -----------------------------------------------------------------------------

local asks = internal.Asks
eq(asks("inv"), true, "keyword: inv")
eq(asks("invite"), true, "keyword: invite")
eq(asks("Inv "), true, "keyword: capitals and spaces")
eq(asks("  INVITE\t"), true, "keyword: all capitals, tab")
eq(asks("inv?"), true, "keyword: punctuation after it")
eq(asks("inv pls"), false, "keyword: more words")
eq(asks("can you inv my friend later"), false, "keyword: inside a sentence")
eq(asks("invv"), false, "keyword: a longer word")
eq(asks(""), false, "keyword: nothing")
eq(asks("   "), false, "keyword: only spaces")
eq(asks(nil), false, "keyword: no text (a secret one is handed in as nil)")
eq(asks(42), false, "keyword: not text")

eq(asks("123", "123"), true, "own keyword")
eq(asks("123", nil), false, "own keyword: none set")
eq(asks("123", "  "), false, "own keyword: blank is none")
eq(asks("inv", "123"), true, "own keyword: inv still asks")
eq(asks("Plz Inv", "plz inv"), true, "own keyword: of two words, ignoring case")
-- Cyrillic, which plain lower() leaves alone: "ИНВ" and "инв".
eq(asks("\208\152\208\157\208\146", "\208\184\208\189\208\178"), true, "own keyword: Cyrillic capitals")
-- Accented Latin: "Ä" and "ä".
eq(asks("\195\132", "\195\164"), true, "own keyword: accented capitals")
-- Chinese has no case: the same text matches.
eq(asks("\231\187\132", "\231\187\132"), true, "own keyword: Chinese")

-- Whose may be answered --------------------------------------------------------------------------

local allowed = internal.Allowed
eq(allowed("known", true, false), true, "from: known, a friend")
eq(allowed("known", false, true), true, "from: known, a guildmate")
eq(allowed("known", false, false), false, "from: known, a stranger")
eq(allowed("friends", false, true), false, "from: friends, a guildmate")
eq(allowed("friends", true, false), true, "from: friends, a friend")
eq(allowed("anyone", false, false), true, "from: anyone, a stranger")

-- What to do with the group ----------------------------------------------------------------------

local function state(over)
    local s = { member = false, pvp = false, canInvite = true, group = false, raid = false,
        leader = true, full = false, convert = false }
    for k, v in pairs(over or {}) do
        s[k] = v
    end
    return s
end

local decide = internal.Decide
eq(decide(state()), "invite", "group: none, invite")
eq(decide(state({ group = true })), "invite", "group: party with room, invite")
local action, why = decide(state({ group = true, member = true }))
eq(action, nil, "group: already in it")
eq(why, "member", "group: already in it, why")
action, why = decide(state({ pvp = true }))
eq(why, "pvp", "group: battleground or arena")
action, why = decide(state({ group = true, leader = false, canInvite = false }))
eq(why, "rights", "group: not leader or assistant")
eq(decide(state({ group = true, raid = true, leader = false, canInvite = true })), "invite",
    "group: raid assistant may invite")
action, why = decide(state({ group = true, full = true }))
eq(action, nil, "group: full party, convert off")
eq(why, "full", "group: full party, why")
eq(decide(state({ group = true, full = true, convert = true })), "convert", "group: full party, convert on")
action, why = decide(state({ group = true, full = true, convert = true, leader = false }))
eq(why, "full", "group: full party, convert on, not leader")
action, why = decide(state({ group = true, raid = true, full = true, convert = true }))
eq(why, "full", "group: full raid")

-- Once per sender for a while --------------------------------------------------------------------

local seen = {}
eq(internal.Answer(seen, "ann", 100), true, "wait: first whisper")
eq(internal.Answer(seen, "ann", 103), false, "wait: again soon")
eq(internal.Answer(seen, "bob", 103), true, "wait: someone else")
eq(internal.Answer(seen, "ann", 100 + internal.WAIT), true, "wait: after the wait")
eq(internal.Answer(seen, "ann", 100 + internal.WAIT + 1), false, "wait: counted from the last answer")
