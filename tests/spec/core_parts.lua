-- Core: what a part declares the way a module does (Module:NewPart, ns.JoinParts): its notices,
-- buttons, presets, kept data, NEW mark, availability, lock, problem, OnLoad, and its own Chat
-- Messages checkbox. A module merged into another as a part keeps all of these.
local T = ...
local eq, same = T.eq, T.same

local c = T.Core()
local core = c.ns
local said = {}
core.Print = function(text) said[#said + 1] = text end
core.Presets.Register("dev", { title = "Dev" })

local shop = core.NewModule("Shop", "test", { enabled = true, bought = {} })
shop.notice = { text = "The module's own." }
shop.actions = { { name = "Own", button = "Go", fn = function() end } }
shop.perProfile = { bought = true }
shop.presets = { dev = { options = { own = 1 } } }

-- A part on by default, with everything a module can declare.
local repair = shop:NewPart({ key = "repair", name = "Repair", section = "Repair" },
    { repairChat = "addon", guild = false, costs = {}, places = {} })
repair:AddOptions({ { key = "guild", name = "Guild" },
    core.ChatOption({ key = "repairChat", description = "Says what it cost." }) })
repair.chatKey = "repairChat"
repair.added = "2.0.0"
local noticeShown = true
repair.notice = { text = "Repair's.", shown = function() return noticeShown end }
repair.actions = { { name = "Repair Now", button = "Go", fn = function() end } }
repair.debugActions = { { name = "Log", button = "Go", fn = function() end } }
repair.presets = { dev = { enabled = false, options = { guild = true } } }
repair.perCharacter = { costs = true }
repair.perProfile = { places = true }
local loaded = 0
function repair:OnLoad() loaded = loaded + 1 end
local broken = false
function repair:Problem() return broken end

-- A part off by default that a preset turns on.
local sell = shop:NewPart({ key = "sell", name = "Sell", section = "Sell" }, { sell = false })
sell.notice = { { text = "Sell's first." }, { text = "Sell's second." } }
sell.actions = { { name = "Sell Now", button = "Go", fn = function() end, section = "Elsewhere" } }
sell.presets = { dev = { enabled = true } }

-- A part this client doesn't get.
local beta = shop:NewPart({ key = "beta", name = "Beta", section = "Beta" }, { depth = 1 })
beta:AddOptions({ { key = "depth", name = "Depth", min = 1, max = 3, step = 1 } })
beta.notice = { text = "Beta's." }
beta.actions = { { name = "Beta Now", button = "Go", fn = function() end } }
function beta:IsAvailable() return false end
local betaOn = 0
function beta:OnEnable() betaOn = betaOn + 1 end

-- A part the game broke.
local old = shop:NewPart({ key = "old", name = "Old", section = "Old" })
old.locked = true
old.notice = { text = "Old is broken." }
local oldOn = 0
function old:OnEnable() oldOn = oldOn + 1 end

-- A module whose only problem is a part's, and one with no parts.
local lone = core.NewModule("Lone", "test", { enabled = true })
lone.notice = { text = "Lone's." }

c.Login()

local function texts(list)
    local out = {}
    for i, entry in ipairs(list or {}) do
        out[i] = entry.text or entry.name
    end
    return out
end
local function option(module, key)
    for _, each in ipairs(module.options) do
        if each.key == key then
            return each
        end
    end
end

-- Notices: the module's first, then each part's in order; an unavailable part's are gone.
same(texts(shop.notice), { "The module's own.", "Repair's.", "Sell's first.", "Sell's second.", "Old is broken." },
    "parts: notices join the module's, without an unavailable part's")
eq(shop.notice[2].part, "repair", "parts: a notice knows its part")
eq(shop.notice[1].shown, nil, "parts: the module's own notice is left as it was")
eq(shop.notice[2].shown(), true, "parts: a part's notice shows while the part is on")
noticeShown = false
eq(shop.notice[2].shown(), false, "parts: and its own `shown` still counts")
noticeShown = true
core.SetOption("Shop", "repair", false)
eq(shop.notice[2].shown(), false, "parts: hidden while the part is off")
core.SetOption("Shop", "repair", true)
eq(shop.notice[3].shown(), false, "parts: a part off by default hides its notices")
eq(shop.notice[5].shown(), true, "parts: a locked part's notice shows, saying why")
same(texts(lone.notice), { "Lone's." }, "parts: a module with no parts keeps its notice")

-- Buttons: under the part's section unless they name one, and greyed out by `part`.
same(texts(shop.actions), { "Own", "Repair Now", "Sell Now" }, "parts: buttons join, without an unavailable part's")
eq(shop.actions[2].section, "Repair", "parts: a button goes under its part's section")
eq(shop.actions[3].section, "Elsewhere", "parts: unless it names one")
eq(shop.actions[2].part, "repair", "parts: a button knows its part")
eq(shop.actions[1].part, nil, "parts: the module's own button has none")
same(texts(shop.debugActions), { "Log" }, "parts: Debug buttons join")
eq(shop.debugActions[1].section, nil, "parts: a Debug button gets no Modules page section")

-- Presets: a part's on/off is its checkbox there, and its options join.
same(shop.presets.dev.options, { own = 1, repair = false, guild = true, sell = true }, "parts: presets join")
eq(shop.presets.dev.enabled, true, "parts: a preset that turns a part on turns its module on")
eq(core.Presets.Value("dev", "Shop", "sell"), true, "parts: and Presets reads it")

-- Kept data.
same(shop.perCharacter, { costs = true }, "parts: per-character data joins")
same(shop.perProfile, { bought = true, places = true }, "parts: per-profile data joins")
shop.db.costs.gold = 5
eq(core.charDB.data.Shop.costs.gold, 5, "parts: and is saved with the character")

-- The NEW mark, OnLoad, and joining only once.
eq(option(shop, "repair").added, "2.0.0", "parts: `added` marks the part's checkbox")
eq(loaded, 1, "parts: OnLoad runs at login")
core.JoinParts()
eq(#shop.notice, 5, "parts: joining again adds nothing")

-- A part this client doesn't get: off, and out of the options.
eq(beta.unavailable, true, "parts: IsAvailable false marks it")
eq(betaOn, 0, "parts: it never turns on")
eq(core.PartOn(shop, "beta"), false, "parts: PartOn is false for it, whatever is saved")
eq(option(shop, "beta") == nil and option(shop, "depth") == nil, true, "parts: its checkbox and options are gone")
eq(option(shop, "guild") ~= nil, true, "parts: the other parts' options stay")
core.SetOption("Shop", "beta", true)
eq(betaOn, 0, "parts: setting its checkbox can't turn it on")

-- A locked part: off, its checkbox greyed out.
eq(oldOn, 0, "parts: a locked part stays off")
eq(core.PartOn(shop, "old"), false, "parts: PartOn is false for a locked part")
eq(core.OptionOn(shop, option(shop, "old")), false, "parts: its checkbox is greyed out")
eq(core.OptionOn(shop, option(shop, "repair")), true, "parts: another part's checkbox isn't")
old.locked = nil
core.SetOption("Shop", "old", true)
eq(oldOn, 1, "parts: unlocked, it turns on")

-- A problem: the module's, while the part is on.
eq(shop:Problem(), false, "parts: no problem")
broken = true
eq(shop:Problem(), true, "parts: a part's problem is the module's")
core.SetOption("Shop", "repair", false)
eq(shop:Problem(), false, "parts: not while the part is off")
core.SetOption("Shop", "repair", true)
eq(lone.Problem, nil, "parts: a module with no parts gets no Problem")

-- A part's own Chat Messages dropdown.
local function say(part, text)
    local before = #said
    part:Print(text)
    return #said > before
end
eq(say(repair, "12s"), true, "parts: a part says its line")
core.SetOption("Shop", "repairChat", "off")
eq(say(repair, "12s"), false, "parts: its own Chat Messages off keeps it quiet")
eq(say(sell, "sold"), true, "parts: and another part still talks")

-- Switches (ns.Switches): a module, or one checkbox part of it, to list and flip alike.
repair.quickToggle = "npcs"
local ids = {}
for _, switch in ipairs(core.Switches()) do
    ids[#ids + 1] = switch.id
end
same(ids, { "Shop", "Shop:repair", "Shop:sell", "Shop:beta", "Shop:old", "Lone" },
    "switches: each module, then its checkbox parts")
local shopSwitch, repairSwitch, sellSwitch = core.Switch("Shop"), core.Switch("Shop:repair"), core.Switch("Shop:sell")
eq(core.Switch("Shop:repair"), repairSwitch, "switches: the same one each time")
eq(core.Switch("Shop:nope") == nil and core.Switch("Nope") == nil and core.Switch(nil) == nil, true,
    "switches: none for a name that isn't there")
eq(repairSwitch.Title(), "Repair", "switches: a part's title is its checkbox's")
eq(repairSwitch.Group(), "npcs", "switches: a part's own quick toggle group")
eq(sellSwitch.Group(), nil, "switches: a part doesn't take its module's or another part's")
eq(repairSwitch.part == "repair" and repairSwitch.name == "Shop", true, "switches: a part knows its module")
eq(core.Switch("Shop:beta").Offered(), false, "switches: a part this client doesn't get isn't offered")
eq(repairSwitch.Offered(), true, "switches: one it has is")

core.SetOption("Shop", "sell", true)
eq(repairSwitch.IsOn() and sellSwitch.IsOn(), true, "switches: both parts on")
sellSwitch.Set(false)
eq(sell.enabled, false, "switches: a part's switch turns the part off")
eq(shop.enabled, true, "switches: and leaves its module on")
sellSwitch.Set(true)
eq(sell.enabled, true, "switches: and on again")

-- A part turned on while its module is off: the module comes on for that part alone.
shopSwitch.Set(false)
eq(shop.enabled or repair.enabled or sell.enabled, false, "switches: the module's switch turns everything off")
eq(repairSwitch.IsOn(), false, "switches: a part isn't on while its module is off")
sellSwitch.Set(true)
eq(shop.enabled and sell.enabled, true, "switches: a part's switch turns its module on")
eq(repair.enabled, false, "switches: without the other parts")
eq(shop.db.repair, false, "switches: whose checkboxes now read off")
repairSwitch.Set(true)
eq(repair.enabled and sell.enabled, true, "switches: and each comes back by its own switch")
