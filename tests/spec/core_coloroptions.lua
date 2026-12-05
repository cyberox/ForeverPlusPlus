-- Core and a color option (ns.Colors.Option): a color of the player's own, saved as "#rrggbb" in
-- the option's own key, is a value the option keeps through a reload, a profile switch, and a
-- reset, where a dropdown without `swatches` sends it back to its default.
local T = ...
local eq = T.eq

local c = T.Core()
local core = c.ns
T.load("Lib/Colors", core)
core.Print = function() end

local CHOICES = { { "gold", "Gold", 1, 0.82, 0 }, { "white", "White", 1, 1, 1 } }
local paint = core.NewModule("Paint", "test", { enabled = true, color = "gold", plain = "gold" })
paint.options = {
    core.Colors.Option("color", CHOICES, { name = "Color" }),
    { key = "plain", name = "Plain", choices = CHOICES },
}

-- What the last session saved: a color of the player's own in each, and in a second profile.
c.Login({ version = core.Store.VERSION, settings = { Paint = { color = "#FF8800", plain = "#ff8800" } },
    profiles = { two = { name = "Two", settings = { Paint = { color = "#00ff00" } } },
        three = { name = "Three", settings = { Paint = { color = "#12345" } } } } })
eq(paint.db.color, "#FF8800", "color options: a color of the player's own survives a reload")
eq(paint.db.plain, "gold", "color options: a dropdown without swatches sends it back to its default")
local r, g, b = core.Colors.Read(paint.options[1], paint.db.color)
eq(string.format("%.2f %.2f %.2f", r, g, b), "1.00 0.53 0.00", "color options: and it reads as its color")

eq(core.Profiles.Switch("two"), true, "color options: a profile switch")
eq(paint.db.color, "#00ff00", "color options: reads the other profile's color")
eq(core.Profiles.Switch("default"), true, "color options: and back")
eq(paint.db.color, "#FF8800", "color options: keeps Default's")

eq(core.Profiles.Switch("three"), true, "color options: a profile with a broken color")
eq(paint.db.color, "gold", "color options: a broken color goes back to the default")
eq(core.Profiles.Switch("default"), true, "color options: back to Default")

core.SetOption("Paint", "color", "#123456")
core.ResetOption("Paint", "color")
eq(paint.db.color, "gold", "color options: the undo arrow puts the default back")
eq(ForeverPlusPlusDB.settings.Paint and ForeverPlusPlusDB.settings.Paint.color, nil,
    "color options: and forgets the color")
