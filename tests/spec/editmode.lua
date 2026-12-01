-- EditMode: Blizzard's layouts as Layouts lists them, and which one a character switches to so
-- every character uses the one picked last (Shared Edit Mode Layout).
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

NORMAL_FONT_COLOR = { GetRGB = function() return 1, 0.82, 0 end }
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
EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return game.presets end }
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

-- A client without layouts.
C_EditMode = nil
layouts, active = EditMode.Layouts()
eq(#layouts == 0 and active == nil, true, "editmode: none on a client without them")

-- A frame fitted to its text (FitText): the text's size at its scale, with room around it.
same({ EditMode.FitSize(100, 20, 16, 1) }, { 108, 28 }, "editmode: fit adds the room on each side")
same({ EditMode.FitSize(100, 20, 16, 1.5, 0) }, { 150, 30 }, "editmode: fit follows the text's scale")
same({ EditMode.FitSize(100, 0, 16, 1, 0) }, { 100, 16 }, "editmode: a font not loaded yet is its size tall")
same({ EditMode.FitSize(0, 0, nil, 1, 0) }, { 1, 12 }, "editmode: an empty string still has a box")
