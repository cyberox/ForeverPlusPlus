-- EditMode: Blizzard's layouts as Layouts lists them, and which one a character switches to so
-- every character uses the one picked last (Shared Edit Mode Layout).
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

NORMAL_FONT_COLOR = { GetRGB = function() return 1, 0.82, 0 end }
InCombatLockdown = function() return false end
ns.Call = function(fn, ...) return fn(...) end
Enum = {
    EditModeLayoutType = { Preset = 0, Account = 1, Character = 2, Server = 3 },
    InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 },
}
local game = {
    presets = {
        { layoutName = "Modern", layoutType = 0, interfaceStyle = 0 },
        { layoutName = "Classic", layoutType = 0, interfaceStyle = 0 },
        { layoutName = "Gamepad", layoutType = 0, interfaceStyle = 1 },
    },
    saved = {
        { layoutName = "Raid", layoutType = 1 },
        { layoutName = "Pad", layoutType = 1, interfaceStyle = 1 },
        { layoutName = "Alt", layoutType = 2 },
    },
    active = 4,
}
EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function()
    local copy = {} -- a new list each time, as the game's is: SaveSettings adds to it
    for i, layout in ipairs(game.presets) do
        copy[i] = layout
    end
    return copy
end }
C_EditMode = {
    GetLayouts = function() return { layouts = game.saved, activeLayout = game.active } end,
}
T.load("Lib/EditMode")
local EditMode = ns.EditMode

local layouts, active = EditMode.Layouts()
eq(#layouts, 6, "editmode: presets then saved layouts")
eq(active, "1:Raid", "editmode: the one in use, by type and name")
local shared, pads = {}, {}
for _, layout in ipairs(layouts) do
    shared[#shared + 1] = tostring(layout.shared)
    pads[#pads + 1] = tostring(layout.gamepad)
end
eq(table.concat(shared, ","), "true,true,true,true,true,false",
    "editmode: presets and Account layouts are shared, a Character one isn't")
eq(table.concat(pads, ","), "false,false,true,false,true,false", "editmode: which are for the controller")

-- What to remember: the layout in use, under its interface, unless only this character has it.
same({ EditMode.ToShare(layouts, "1:Raid") }, { "mkb", "1:Raid" }, "editmode: an Account layout is shared")
same({ EditMode.ToShare(layouts, "0:Classic") }, { "mkb", "0:Classic" }, "editmode: so is a preset")
same({ EditMode.ToShare(layouts, "1:Pad") }, { "gamepad", "1:Pad" }, "editmode: under the controller's")
eq(EditMode.ToShare(layouts, "2:Alt"), nil, "editmode: a Character layout isn't")
eq(EditMode.ToShare(layouts, nil), nil, "editmode: nor is none")
eq(EditMode.ToShare(layouts, "1:Gone"), nil, "editmode: nor one not in the list")

-- What to switch to at login.
local follow = EditMode.ToFollow
eq(follow(layouts, "0:Modern", {}, "mkb"), nil, "editmode: nothing shared yet")
eq(follow(layouts, "0:Modern", { mkb = "1:Raid" }, "mkb"), "1:Raid", "editmode: switch to the shared one")
eq(follow(layouts, "1:Raid", { mkb = "1:Raid" }, "mkb"), nil, "editmode: in use already")
eq(follow(layouts, "1:Raid", { mkb = "0:Classic" }, "mkb"), "0:Classic", "editmode: a preset is followed")
eq(follow(layouts, "2:Alt", { mkb = "1:Raid" }, "mkb"), nil, "editmode: a Character layout stays")
eq(follow(layouts, "0:Modern", { mkb = "1:Renamed" }, "mkb"), nil, "editmode: one that's gone is left")
eq(follow(layouts, "0:Modern", { mkb = "2:Alt" }, "mkb"), nil, "editmode: never to a Character layout")
eq(follow(layouts, "0:Modern", { gamepad = "1:Pad" }, "mkb"), nil,
    "editmode: the controller's choice isn't keyboard and mouse's")
eq(follow(layouts, "0:Gamepad", { mkb = "1:Raid", gamepad = "1:Pad" }, "gamepad"), "1:Pad",
    "editmode: each interface follows its own")
eq(follow(layouts, "0:Modern", { mkb = "1:Pad" }, "mkb"), nil,
    "editmode: nor to a layout made for the other interface")
eq(follow(layouts, nil, { mkb = "1:Raid" }, "mkb"), "1:Raid", "editmode: with none known in use")

-- A layout's settings, read and written by system and by a system's number.
game.presets[1].systems = { { system = 20, systemIndex = 1, settings = { { setting = 6, value = 2 } } } }
game.saved[1].systems = {
    { system = 0, systemIndex = 2, settings = { { setting = 5, value = 0 }, { setting = 1, value = 4 } } },
    { system = 0, systemIndex = 3, settings = { { setting = 5, value = 1 } } },
    { system = 23, settings = { { setting = 0, value = 3 } } },
}
local layout, own = EditMode.ActiveLayout()
eq(layout == game.saved[1] and own, true, "editmode: the layout in use, the player's own")
eq(EditMode.Setting(layout, 0, 3, 5), 1, "editmode: a setting of one of a system's frames")
eq(EditMode.Setting(layout, 0, nil, 5), 0, "editmode: with no number, the system's first")
eq(EditMode.Setting(layout, 23, nil, 0), 3, "editmode: a system with one frame has no number")
eq(EditMode.Setting(layout, 0, 4, 5), nil, "editmode: no such frame")
eq(EditMode.Setting(layout, 0, 2, 9), nil, "editmode: no such setting")
eq(EditMode.Setting(nil, 0, 2, 5), nil, "editmode: no layout")
local savedWith, activated
C_EditMode.SaveLayouts = function(info) savedWith = info end
C_EditMode.SetActiveLayout = function(index) activated = index end
eq(EditMode.SaveSettings(0, { [5] = 3 }, { 2, 3 }), true, "editmode: one value written into two frames")
eq(EditMode.Setting(layout, 0, 2, 5) == 3 and EditMode.Setting(layout, 0, 3, 5) == 3, true,
    "editmode: both have it")
eq(EditMode.Setting(layout, 0, 2, 1), 4, "editmode: a setting not named is left")
eq(#savedWith.layouts == 6 and activated == 4, true, "editmode: saved with the presets first, then made active")
savedWith = nil
eq(EditMode.SaveSettings(0, { [5] = 0 }, { 2, 4 }), nil, "editmode: a frame the layout hasn't")
eq(savedWith == nil and EditMode.Setting(layout, 0, 2, 5) == 3, true, "editmode: and then nothing is written")
eq(EditMode.SaveSettings(23, { [0] = 2 }), true, "editmode: a system by itself")
eq(EditMode.Setting(layout, 23, nil, 0), 2, "editmode: is written")
game.active = 1
layout, own = EditMode.ActiveLayout()
eq(layout == game.presets[1] and own, false, "editmode: a preset in use isn't the player's")
eq(EditMode.Setting(layout, 20, 1, 6), 2, "editmode: a preset's settings read too")
eq(EditMode.SaveSettings(20, { [6] = 0 }, 1), false, "editmode: but a preset can't be written")
game.active = 4

-- A client without layouts.
C_EditMode = nil
layouts, active = EditMode.Layouts()
eq(#layouts == 0 and active == nil, true, "editmode: none on a client without them")

-- A frame fitted to its text (FitText): the text's size at its scale, with room around it.
same({ EditMode.FitSize(100, 20, 16, 1) }, { 108, 28 }, "editmode: fit adds the room on each side")
same({ EditMode.FitSize(100, 20, 16, 1.5, 0) }, { 150, 30 }, "editmode: fit follows the text's scale")
same({ EditMode.FitSize(100, 0, 16, 1, 0) }, { 100, 16 }, "editmode: a font not loaded yet is its size tall")
same({ EditMode.FitSize(0, 0, nil, 1, 0) }, { 1, 12 }, "editmode: an empty string still has a box")

-- Snapping (Magnet), by Blizzard's magnetism rules, on a 1000 by 800 screen, 8 units of reach.
-- Rects are { left, right, bottom, top }.
local function magnet(rect, frames, grid)
    return { EditMode.Magnet(rect, frames or {}, 1000, 800, 8, grid) }
end
local chat = { 20, 420, 100, 300 }
same(magnet({ 100, 200, 100, 200 }), { 0, 0 }, "editmode: nothing near, no snap")
same(magnet({ 5, 105, 300, 380 }), { -5, 0, 0 }, "editmode: snaps to the screen's left edge")
same(magnet({ 5, 105, 3, 103 }), { -5, -3, 0, 0 }, "editmode: the screen's edges snap both ways")
same(magnet({ 445, 545, 500, 600 }), { 5, 0, 500 }, "editmode: a left edge to the screen's middle")
same(magnet({ 425, 525, 150, 250 }, { chat }), { -5, 0, 420 }, "editmode: edge to edge beside a frame")
same(magnet({ 425, 525, 203, 303 }, { chat }), { -5, -3, 420, 300 }, "editmode: a corner near a corner snaps to it")
same(magnet({ 425, 525, 297, 370 }, { chat }), { -5, 0, 420 }, "editmode: but never to the opposite corner")
same(magnet({ 423, 523, 5, 105 }, { chat }), { -3, 0, 420 },
    "editmode: a frame and the screen: only the nearer")
same(magnet({ 300, 400, 150, 250 }, { chat }), { 0, 0 }, "editmode: a frame it overlaps doesn't pull")
same(magnet({ 432, 532, 150, 250 }, { chat }), { 0, 0 }, "editmode: a frame out of reach doesn't pull")
same(magnet({ 95, 195, 500, 600 }), { 0, 0 }, "editmode: no grid, no grid line")
same(magnet({ 95, 195, 500, 600 }, nil, { vertical = { 100 } }), { 5, 0, 100 }, "editmode: snaps to a grid line")
