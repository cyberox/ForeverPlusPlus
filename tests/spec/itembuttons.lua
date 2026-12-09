-- Lib/ItemButtons.lua: a bag window drawn at most once a frame (OncePerFrame, what HookBags hooks
-- UpdateItems through), since Blizzard's bags call UpdateItems once per bag as they open.
local T = ...
local eq = T.eq

-- GetTime is the frame's time, the same for every call in one frame. ItemButtons keeps it at load.
local frameTime = 100
GetTime = function() return frameTime end

local c = T.Core()
local core, wait = c.ns, c.wait
T.load("Lib/OtherAddons", core)
T.load("Lib/ItemButtons", core)
local ItemButtons = core.ItemButtons

local marks = core.NewModule("Marks", "Marks items.", { enabled = true })
c.Login()

-- The next frame: the clock and the frame's time move on together.
local function nextFrame()
    frameTime = frameTime + 0.016
    wait(0)
end

local drawn = {}
local function update(frame)
    drawn[#drawn + 1] = frame
end
local draw = ItemButtons.OncePerFrame(marks, update)
local combined, single = {}, {}

-- The combined bags opening: UpdateItems once per bag, all in one frame.
for _ = 1, 5 do
    draw(combined)
end
eq(#drawn, 1, "once a frame: the first call draws at once")
nextFrame()
eq(#drawn, 2, "once a frame: the calls after it draw once more on the next frame")
nextFrame()
eq(#drawn, 2, "once a frame: and only once")

-- One call in a frame draws at once and nothing follows.
drawn = {}
nextFrame()
draw(combined)
eq(#drawn, 1, "once a frame: a lone call draws at once")
nextFrame()
eq(#drawn, 1, "once a frame: with nothing on the next frame")

-- Each window on its own: a second window in the same frame draws at once too.
drawn = {}
nextFrame()
draw(combined)
draw(single)
eq(#drawn, 2, "once a frame: each window's first call draws")
eq(drawn[2], single, "once a frame: the second window")
draw(single)
draw(combined)
nextFrame()
eq(#drawn, 4, "once a frame: each window's later calls draw once each on the next frame")

-- A call on the next frame, before the queued draw runs, draws at once and takes its place.
drawn = {}
nextFrame()
draw(combined)
draw(combined)
frameTime = frameTime + 0.016 -- the next frame, its timers not run yet
draw(combined)
eq(#drawn, 2, "once a frame: a new frame's call draws at once")
wait(0)
eq(#drawn, 2, "once a frame: and the queued draw has nothing left to do")

-- Off, the queued draw is dropped.
drawn = {}
nextFrame()
draw(combined)
draw(combined)
core.SetEnabled("Marks", false)
nextFrame()
eq(#drawn, 1, "once a frame: a queued draw is dropped while the module is off")
