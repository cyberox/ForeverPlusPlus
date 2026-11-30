-- GameToggles: game setting toggles a module declares, listed in order, and the player's click,
-- which waits out combat and is taken back by a second click before combat ends.
local T = ...
local eq = T.eq

local inCombat, queued = false, {}
T.env.InCombatLockdown = function() return inCombat end
-- Frames made by name, and the keys bound to actions.
local made = {}
T.env.UIParent = {}
T.env.CreateFrame = function(_, name)
    local frame = { scripts = {}, shown = true }
    function frame:Hide() self.shown = false end
    function frame:RegisterForClicks(...) self.clicks = { ... } end
    function frame:SetScript(script, fn) self.scripts[script] = fn end
    made[#made + 1] = name
    if name then
        T.env[name] = frame
    end
    return frame
end
local bound = {}
T.env.GetBindingKey = function(action) return bound[action] end
T.env.GetBindingText = function(key) return (key:gsub("ALT%-", "Alt-")) end
local handlers = {}
local ns = { title = "Forever++" }
ns.On = function(event, fn) handlers[event] = fn end
ns.Off = function(event) handlers[event] = nil end
ns.AfterCombat = function(fn)
    if inCombat then
        queued[#queued + 1] = fn
    else
        fn()
    end
end
local function leaveCombat()
    inCombat = false
    local run = queued
    queued = {}
    for _, fn in ipairs(run) do
        fn()
    end
end
T.load("Lib/GameToggles", ns)
local G = ns.GameToggles

local on, switches, usable = false, 0, true
local toggle = G.New({
    key = "test",
    text = "Test",
    IsOn = function() return on end,
    Switch = function()
        switches = switches + 1
        on = not on
    end,
    Available = function() return usable end,
    button = "TestToggleButton",
    binding = "Switch Test",
})
local other = G.New({ key = "other", text = "Other", IsOn = function() return false end, Switch = function() end })

eq(G.Get("test") == toggle and G.Get("missing") == nil, true, "gametoggles: found by key")
local list = G.List()
eq(#list == 2 and list[1] == toggle and list[2] == other, true, "gametoggles: listed in order")
list[1] = nil
eq(#G.List(), 2, "gametoggles: the list is a copy")
eq(other:Usable(), true, "gametoggles: usable without an Available")

toggle:Click()
eq(on and switches == 1, true, "gametoggles: a click out of combat switches now")

inCombat = true
toggle:Click()
eq(switches == 1 and toggle:Waiting(), true, "gametoggles: in combat it waits")
leaveCombat()
eq(switches == 2 and not on and not toggle:Waiting(), true, "gametoggles: and switches once combat ends")

inCombat = true
toggle:Click()
toggle:Click()
eq(toggle:Waiting(), false, "gametoggles: a second click in combat takes the first back")
leaveCombat()
eq(switches, 2, "gametoggles: so nothing changes")

inCombat = true
toggle:Click()
toggle:Click()
toggle:Click()
leaveCombat()
eq(switches, 3, "gametoggles: a third click waits again, and switches once")

usable = false
toggle:Click()
eq(switches, 3, "gametoggles: one that can't be used here does nothing")
inCombat = true
usable = true
toggle:Click()
usable = false
leaveCombat()
eq(switches, 3, "gametoggles: nor once combat ends if it can't be used by then")
usable = true

-- Keys: named in Key Bindings as it's declared, a button of the Lib's for each made at login, and
-- a press of it is the same click, whatever shows or is on.
local G_ = T.env._G or T.env
eq(G_["BINDING_NAME_CLICK TestToggleButton:LeftButton"], "Switch Test", "keys: named for Key Bindings")
eq(G_.BINDING_HEADER_FOREVERPLUSPLUS, "Forever++", "keys: under Forever++")
eq(#made, 0, "keys: no frame as the file loads")
eq(type(handlers.PLAYER_LOGIN), "function", "keys: made at login")
handlers.PLAYER_LOGIN()
local key = G_.TestToggleButton
eq(#made == 1 and key ~= nil and key.shown == false, true, "keys: one hidden button, for the toggle with a key")
eq(key.clicks and #key.clicks == 1 and key.clicks[1] == "LeftButtonUp", true, "keys: once a press")
eq(handlers.PLAYER_LOGIN, nil, "keys: only once")
local before = switches
key.scripts.OnClick(key, "LeftButton")
eq(switches, before + 1, "keys: a press switches it")
G.New({ key = "late", text = "Late", IsOn = function() return false end, Switch = function() end,
    button = "LateToggleButton", binding = "Switch Late" })
eq(G_.LateToggleButton ~= nil, true, "keys: one declared after login gets its button at once")
eq(toggle:Key(), nil, "keys: nothing bound reads nil")
bound["CLICK TestToggleButton:LeftButton"] = "ALT-Q"
eq(toggle:Key(), "Alt-Q", "keys: the bound key as the game writes it")
eq(other:Key(), nil, "keys: a toggle without a key has none")

-- Changed: every listener hears which toggle said it changed.
local heard = {}
G.OnChanged(function(t) heard[#heard + 1] = t.key end)
G.OnChanged(function(t) heard[#heard + 1] = t.key .. "!" end)
other:Changed()
eq(table.concat(heard, " "), "other other!", "changed: each listener hears the toggle")

-- Swapped clicks: a button's click and right click the other way round, and one with a click alone
-- then switching on a right click and nothing on a click.
toggle.right = other
eq(toggle:ClickedBy("LeftButton") == toggle and toggle:ClickedBy("RightButton") == other, true,
    "swap: a click is the toggle, a right click its right")
eq(other:ClickedBy("LeftButton") == other and other:ClickedBy("RightButton") == nil, true,
    "swap: one without a right takes no right click")
eq(toggle:ClickedBy("MiddleButton"), nil, "swap: nor any other button")
heard = {}
toggle:SwapClicks(true)
eq(toggle:ClickedBy("LeftButton") == other and toggle:ClickedBy("RightButton") == toggle, true,
    "swap: swapped, the click is its right and the right click the toggle")
eq(toggle:IsClick("LeftButton") == false and toggle:IsClick("RightButton") == true, true,
    "swap: IsClick says which click is the toggle's")
eq(table.concat(heard, " "), "test test!", "swap: says it changed")
toggle:SwapClicks(true)
eq(#heard, 2, "swap: and not again for the same")
other:SwapClicks(true)
eq(other:ClickedBy("LeftButton") == nil and other:ClickedBy("RightButton") == other, true,
    "swap: one without a right switches on a right click and nothing on a click")
before = switches
key.scripts.OnClick(key, "LeftButton")
eq(switches, before + 1, "swap: its key still clicks the toggle itself")
toggle:SwapClicks(false)
other:SwapClicks(nil)
eq(toggle:ClickedBy("LeftButton") == toggle and other:ClickedBy("LeftButton") == other, true,
    "swap: put back")
toggle.right = nil
