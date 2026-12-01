-- Core and Lib/Frames.lua: a window's saved size, and timers a module or a part owns.
local T = ...
local eq = T.eq

local c = T.Core()
local core, wait, heard = c.ns, c.wait, c.heard
local Frames = core.Frames
local m = c.Modules()
local plainTimer, plainQueue, dropTimer = m.plainTimer, m.plainQueue, m.dropTimer
c.Login()

-- A window's saved size: kept within its bounds, the default when none (or junk) was saved.
eq(Frames.WindowSize(nil, 640, 480, 1200), 640, "window: no saved size is the default")
eq(Frames.WindowSize("wide", 640, 480, 1200), 640, "window: nor is one that isn't a number")
eq(Frames.WindowSize(700, 640, 480, 1200), 700, "window: a saved size is kept")
eq(Frames.WindowSize(100, 640, 480, 1200), 480, "window: not below the least")
eq(Frames.WindowSize(5000, 640, 480, 1200), 1200, "window: nor above the most")
eq(Frames.WindowSize(5000, 640), 5000, "window: no bounds, no clamp")

-- An option list opens its groups out in place, nested ones too.
local function keys(list)
    local out = {}
    for i, option in ipairs(list) do
        out[i] = option.key
    end
    return table.concat(out, " ")
end
eq(keys(core.Options({ { key = "a" }, { { key = "b" }, { { key = "c" } } }, { key = "d" } })), "a b c d",
    "options: groups open out in order")

-- A styled box's options: the same four in the same order, Style and Size under the Border.
local box = Frames.BoxOptions(nil, { section = "S", requires = "on", added = "1.0.0" })
eq(keys(box), "border borderStyle borderSize background", "box: the plain keys, in order")
eq(box[1].requires .. box[2].requires .. box[3].requires .. box[4].requires, "onborderborderon",
    "box: Style and Size nest under the Border, the rest under the module's checkbox")
eq(box[2].section .. box[4].added, "S1.0.0", "box: shared fields go on every option")
box = Frames.BoxOptions("bar", { style = { added = "2.0.0" }, background = { key = "own" } })
eq(keys(box), "barBorder barBorderStyle barBorderSize own", "box: a prefix, and a key of its own")
eq(tostring(box[1].added) .. box[2].added .. box[3].added, "nil2.0.02.0.0", "box: style fields on Style and Size")
eq(keys(Frames.BoxOptions("x", { background = false })), "xBorder xBorderStyle xBorderSize",
    "box: no background when the module has its own")

-- A box's background: black in the Player Frame look, the template's in the tooltip's, and the
-- module's own color in either.
local NAVY = { 0.09, 0.09, 0.19 }
eq(table.concat({ Frames.BoxBackground("hud", false, unpack(NAVY)) }, " "), "0 0 0",
    "box: the Player Frame look is on black, not the tooltip's blue")
eq(table.concat({ Frames.BoxBackground("tooltip", false, unpack(NAVY)) }, " "), "0.09 0.09 0.19",
    "box: the tooltip look keeps the tooltip's color")
eq(table.concat({ Frames.BoxBackground("hud", true, 0.2, 0.1, 0) }, " "), "0.2 0.1 0",
    "box: a module's own background color wins in the Player Frame look")

-- Every size slider (and Edit Mode's scale, EditMode.Scale): 50 to 200 percent in steps of 10.
local size = Frames.ScaleOption("size", { name = "Size", description = "How big.", section = "S" })
eq(("%s %d %d %d %s %s"):format(size.key, size.min, size.max, size.step, size.format, size.section),
    "size 50 200 10 %d%% S", "scale: the shared range, step, and format, with the module's fields")

-- Every opacity slider: a percent in steps of 5, 10 to 100 unless the module stops it sooner.
local opacity = Frames.OpacityOption("alpha", { name = "Opacity", description = "How solid." })
eq(("%s %d %d %d %s"):format(opacity.key, opacity.min, opacity.max, opacity.step, opacity.format),
    "alpha 10 100 5 %d%%", "opacity: the shared range, step, and format")
opacity = Frames.OpacityOption("fade", { name = "Fade", description = "How faded.", min = 0, max = 80 })
eq(opacity.min .. " " .. opacity.max, "0 80", "opacity: a module's own range")
eq(Frames.BackgroundOption("bg").min, 0, "opacity: a box's background goes down to clear")

-- Owned timers stop with the module, and don't run while it's off.
local ran = 0
plainTimer:Start(1, function() ran = ran + 1 end)
plainQueue()
core.SetEnabled("Plain", false)
eq(plainTimer:IsPending(), false, "lifecycle: module off: timer cancelled")
wait(2)
eq(ran, 0, "lifecycle: cancelled timer didn't run")
eq(heard.coalesced, nil, "lifecycle: cancelled Coalesce didn't run")
plainTimer:Start(1, function() ran = ran + 1 end)
plainQueue()
wait(2)
eq(ran, 0, "lifecycle: a timer doesn't run while its module is off")
eq(heard.coalesced, nil, "lifecycle: a Coalesce doesn't run while its module is off")
core.SetEnabled("Plain", true)
plainTimer:Start(1, function() ran = ran + 1 end)
plainQueue()
plainQueue()
wait(2)
eq(ran, 1, "lifecycle: timer runs while on")
eq(heard.coalesced, 1, "lifecycle: Coalesce runs once while on")

-- A part's timer stops when its part turns off.
dropTimer:Start(1, function() ran = ran + 10 end)
core.SetOption("Host", "where", "off")
wait(2)
eq(ran, 1, "lifecycle: a part's timer stops with the part")
