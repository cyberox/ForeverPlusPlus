-- Core: what a module says in chat by itself (module:Print), in the style its Chat Messages
-- dropdown picks, and ns.QuietModules quieting every module at once without changing any module's
-- setting.
local T = ...
local eq = T.eq

local c = T.Core()
local core = c.ns
local said, system = {}, {}
core.Print = function(text) said[#said + 1] = text end
core.PrintSystem = function(text) system[#system + 1] = text end

local talker = core.NewModule("Talker", "test", { enabled = true, chat = "addon" })
talker.options = { core.ChatOption({ description = "Says things." }) }
-- A plugin's Chat Messages is still a checkbox, and a module with none speaks as before.
local plugged = core.NewModule("Plugged", "test", { enabled = true, chat = true })
local unplugged = core.NewModule("Unplugged", "test", { enabled = true, chat = false })
local plain = core.NewModule("Plain", "test", { enabled = true })
c.Login()

local function say(text)
    local before, beforeSystem = #said, #system
    talker:Print(text)
    return #said > before, #system > beforeSystem
end

eq(core.IsChatOption(talker.options[1]), true, "print: Chat Messages is known by its choices")
eq(core.IsChatOption({ key = "chat", choices = { { "off", "Off" } } }), false, "print: another dropdown isn't it")
eq(say("hello"), true, "print: a module says its line, in Forever++ Style by default")
core.SetOption("Talker", "chat", "game")
eq(select(2, say("hello")), true, "print: Game Style says it as the game's system lines")
eq(say("hello"), false, "print: Game Style puts no name in front")
eq(talker:ChatOn(), true, "print: Game Style is on")
core.SetOption("Talker", "chat", "off")
local named, asSystem = say("hello")
eq(named or asSystem, false, "print: its Chat Messages off keeps it quiet")
eq(talker:ChatOn(), false, "print: Off is off")
core.SetOption("Talker", "chat", "addon")

core.QuietModules(true)
eq(say("hello"), false, "print: quiet keeps every module's lines out")
core.SetOption("Talker", "chat", "game")
eq(select(2, say("hello")), false, "print: quiet keeps Game Style's lines out too")
core.SetOption("Talker", "chat", "addon")
eq(talker.db.chat, "addon", "print: quiet leaves the module's own choice as set")
core.Print("reply")
eq(said[#said], "reply", "print: a reply to a command still shows while quiet")
core.QuietModules(false)
eq(say("hello"), true, "print: no longer quiet, the module speaks again")

core.SetOption("Talker", "chat", "off")
core.QuietModules(true)
core.QuietModules(false)
eq(say("hello"), false, "print: after quiet, a module whose Chat Messages is off stays quiet")

eq(plugged:ChatStyle(), "addon", "print: a checkbox ticked is Forever++ Style")
eq(unplugged:ChatStyle(), nil, "print: a checkbox unticked is off")
eq(plain:ChatStyle(), "addon", "print: a module with no Chat Messages says its lines")

-- Global, every module's default: Text Style's Chat Messages Style while it gives one, else
-- Forever++ Style, so it changes nothing until the player sets it.
eq(talker.options[1].choices[1][1], core.CHAT_GLOBAL, "print: Global is Chat Messages' first choice")
core.SetOption("Talker", "chat", core.CHAT_GLOBAL)
eq(talker:ChatStyle(), "addon", "print: Global with nothing to follow is Forever++ Style")
local globalStyle
core.SetChatGlobal(function() return globalStyle end)
eq(talker:ChatStyle(), "addon", "print: Global with Text Style off is Forever++ Style")
globalStyle = "game"
eq(talker:ChatStyle(), "game", "print: Global follows Text Style's Game Style")
eq(select(2, say("hello")), true, "print: Global's Game Style says it as the game's system lines")
eq(plugged:ChatStyle(), "addon", "print: a plugin's ticked checkbox stays Forever++ Style")
eq(unplugged:ChatStyle(), nil, "print: a plugin's unticked checkbox stays off")
eq(plain:ChatStyle(), "addon", "print: a module with no Chat Messages stays Forever++ Style")
core.SetOption("Talker", "chat", "addon")
eq(talker:ChatStyle(), "addon", "print: a module's own Forever++ Style beats Global")
core.SetOption("Talker", "chat", "off")
eq(talker:ChatStyle(), nil, "print: a module's own Off beats Global")
globalStyle = "addon"
core.SetOption("Talker", "chat", core.CHAT_GLOBAL)
eq(say("hello"), true, "print: Global's Forever++ Style puts the name in front")
core.SetChatGlobal(nil)

-- The Settings page's example of a line, in each style.
eq(core.ChatText("hi", "addon"), core.PrintText("hi"), "print: Forever++ Style's example has the name")
eq(core.ChatText("hi", "game"):match("^|cff%x%x%x%x%x%xhi|r$") ~= nil, true,
    "print: Game Style's example is in the System color, with no name")
