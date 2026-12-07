-- Hide and Fade's action bar fader (Modules/Interface/HideAndFade/BarFader.lua): what each bar's
-- alpha and mouse come to when Layout Visibility and Fade Action Bars both fade it. The fader is
-- loaded onto a stand-in Hide and Fade, with stand-in bars and Frames' alpha hold, so these are
-- its real rules: the least solid want wins, a bar shows in Edit Mode and while something is
-- dragged, and only a bar faded out entirely, by a part that says so, stops taking the mouse.
local T = ...
local ns, eq, env = T.ns, T.eq, T.env

local combat, editMode = false, false
env.InCombatLockdown = function() return combat end
env.CreateFrame = function()
    return { Hide = function() end, Show = function() end, SetShown = function() end, SetScript = function() end }
end

-- What Frames' alpha hold did to each frame: its alpha now, and whether it's held.
local held = {}
ns.Frames = {
    HoldAlpha = function(frame, alpha)
        held[frame] = alpha
        frame.alpha = alpha
    end,
    ReleaseAlpha = function(frame)
        held[frame] = nil
        frame.alpha = 1
    end,
    HeldAlpha = function(frame) return held[frame] end,
    Watcher = function() return { Show = function() end, Hide = function() end } end,
}
ns.EditMode = { IsActive = function() return editMode end }
ns.Profiler = { Wrap = function(_, fn) return fn end }
local waiting = {}
ns.AfterCombat = function(fn)
    if combat then
        waiting[#waiting + 1] = fn
    else
        fn()
    end
end
local function endCombat()
    combat = false
    local list = waiting
    waiting = {}
    for _, fn in ipairs(list) do
        fn()
    end
end

-- A bar: a frame taking the mouse, with a button inside a container, as Blizzard's are.
local function newFrame(children)
    local frame = { alpha = 1, mouse = true, children = children or {} }
    frame.SetAlpha = function(self, alpha) self.alpha = alpha end
    frame.EnableMouse = function(self, on) self.mouse = on end
    frame.IsMouseEnabled = function(self) return self.mouse end
    frame.GetChildren = function(self) return unpack(self.children) end
    return frame
end
local button = newFrame()
local container = newFrame({ button })
container.mouse = false
local bar1 = newFrame({ container })
local bar2 = newFrame()
env.MainActionBar, env.MultiBarBottomLeft = bar1, bar2

local internal = { sketch = {} }
ns.modules = { HideAndFade = { internal = internal } }
T.load("Modules/Interface/HideAndFade/BarFader", ns)
local Fader = internal.barFader

-- A part as the fader sees it: its events and hooks go nowhere here.
local function part()
    return { On = function() end, HookScript = function() end }
end
local layout, fade = part(), part()
local wants = { layout = {}, fade = {} } -- a bar's key -> { alpha, noMouse }
local function holder(name)
    return function(bar)
        local want = wants[name][bar.key]
        if want then
            return want[1], want[2]
        end
    end
end

eq(Fader.Frame(Fader.Bar("bar3")), nil, "fader: a bar this client hasn't is no frame")
eq(Fader.Frame(Fader.Bar("bar1")), bar1, "fader: Action Bar 1 is MainActionBar")

-- One part --------------------------------------------------------------------------------------

wants.fade.bar1 = { 0.3, false }
Fader.Hold(fade, holder("fade"))
eq(bar1.alpha, 0.3, "fader: a part's want, straight there as it starts")
eq(held[bar2], nil, "fader: a bar no part fades is left alone")
eq(bar1.mouse, true, "fader: a bar still partly seen keeps the mouse")

wants.fade.bar1 = { 0, false }
Fader.Update(true)
eq(bar1.alpha, 0, "fader: faded out")
eq(bar1.mouse, true, "fader: faded out, but brought back by the mouse: it keeps it")

-- Two parts on one bar --------------------------------------------------------------------------

wants.fade.bar1 = { 1, false } -- the mouse is over it
wants.layout.bar1 = { 0, true } -- the layout hides it
Fader.Hold(layout, holder("layout"))
eq(bar1.alpha, 0, "fader: the least solid want wins: the layout's Hidden over the mouse")
eq(bar1.mouse, false, "fader: hidden by a part with nothing to bring it back: no mouse")
eq(button.mouse, false, "fader: nor its buttons")
eq(container.mouse, false, "fader: what never took the mouse is left as it was")
eq(Fader.SharedBy(fade, "bar1"), true, "fader: the other part fades the bar too")
eq(Fader.SharedBy(fade, "bar2"), false, "fader: but not another bar")

wants.layout.bar1 = { 1 } -- the layout's choice shows it now
Fader.Update(true)
eq(bar1.alpha, 1, "fader: both want it shown")
eq(bar1.mouse, true, "fader: the mouse is back")
eq(button.mouse, true, "fader: on its buttons too")
eq(container.mouse, false, "fader: and only on what had it")

-- What shows every bar --------------------------------------------------------------------------

wants.layout.bar1 = { 0, true }
editMode = true
Fader.Update(true)
eq(bar1.alpha, 1, "fader: shown in Edit Mode")
eq(bar1.mouse, true, "fader: with the mouse in Edit Mode")
editMode = false
bar1.showAllButtons = 4 -- Blizzard's: the spellbook is open
Fader.Update(true)
eq(bar1.alpha, 1, "fader: shown while Blizzard shows all its buttons")
bar1.showAllButtons = 0
Fader.Update(true)
eq(bar1.alpha, 0, "fader: and faded again after")
-- Blizzard leaves MainActionBar's showAllButtons alone for the spellbook: the window itself counts.
local spellbookShown = true
env.PlayerSpellsFrame = { IsShown = function() return spellbookShown end }
Fader.Update(true)
eq(bar1.alpha, 1, "fader: Action Bar 1 shown while the spellbook is open")
spellbookShown = false
Fader.Update(true)
eq(bar1.alpha, 0, "fader: and faded again once it closes")
env.PlayerSpellsFrame = nil

-- Combat ----------------------------------------------------------------------------------------

combat = true
wants.layout.bar1 = { 1 }
Fader.Update(true)
eq(bar1.alpha, 1, "fader: an alpha changes in combat")
eq(bar1.mouse, false, "fader: the mouse waits for combat to end")
endCombat()
eq(bar1.mouse, true, "fader: and comes back after")

-- Letting go ------------------------------------------------------------------------------------

Fader.Release(layout)
eq(Fader.SharedBy(fade, "bar1"), false, "fader: a part let go fades nothing")
wants.fade.bar1 = { 0.5, false }
Fader.Update(true)
eq(bar1.alpha, 0.5, "fader: the other part's want alone")
Fader.Release(fade)
eq(held[bar1], nil, "fader: no part left: the bar's alpha is let go")
eq(bar1.alpha, 1, "fader: back as it was")
