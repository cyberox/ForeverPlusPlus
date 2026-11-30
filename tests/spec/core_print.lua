-- Core: what a module says in chat by itself (module:Print), its Chat Messages checkbox, and
-- ns.QuietModules quieting every module at once without changing any module's setting.
local T = ...
local eq = T.eq

local c = T.Core()
local core = c.ns
local said = {}
core.Print = function(text) said[#said + 1] = text end

local talker = core.NewModule("Talker", "test", { enabled = true, chat = true })
talker.options = { core.ChatOption({ description = "Says things." }) }
c.Login()

local function say(text)
    local before = #said
    talker:Print(text)
    return #said > before
end

eq(say("hello"), true, "print: a module says its line")
core.SetOption("Talker", "chat", false)
eq(say("hello"), false, "print: its Chat Messages off keeps it quiet")
core.SetOption("Talker", "chat", true)

core.QuietModules(true)
eq(say("hello"), false, "print: quiet keeps every module's lines out")
eq(talker.db.chat, true, "print: quiet leaves the module's own checkbox as set")
core.Print("reply")
eq(said[#said], "reply", "print: a reply to a command still shows while quiet")
core.QuietModules(false)
eq(say("hello"), true, "print: no longer quiet, the module speaks again")

core.SetOption("Talker", "chat", false)
core.QuietModules(true)
core.QuietModules(false)
eq(say("hello"), false, "print: after quiet, a module whose checkbox is off stays quiet")
