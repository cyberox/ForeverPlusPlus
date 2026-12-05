-- Colors: color codes, faction colors, and level ranges against the player's level.
local T = ...
local ns, eq, player = T.ns, T.eq, T.player

eq(ns.Colors.Code(1, 0, 0), "|cffff0000", "Code red")
eq(ns.Colors.Code(0.5, 0.5, 0.5), "|cff808080", "Code rounds")
eq(ns.Colors.Text({ r = 0, g = 1, b = 0 }, "hi"), "|cff00ff00hi|r", "Text wraps")
eq(ns.Colors.Faction("A").b > ns.Colors.Faction("A").r, true, "Alliance is blue")
eq(ns.Colors.Faction("H").r > ns.Colors.Faction("H").b, true, "Horde is red")
eq(ns.Colors.Faction("?"), ns.Colors.Faction(nil), "unknown side is neutral")
eq(ns.Colors.ClassToken(nil), nil, "no class token, no color")

-- Luminance, and lifting a dark color keeping its hue.
local function near(a, b, what)
    eq(math.abs(a - b) < 0.005, true, what .. " (" .. a .. " ~ " .. b .. ")")
end
near(ns.Colors.Luminance(1, 1, 1), 1, "white's luminance")
near(ns.Colors.Luminance(0, 0, 0), 0, "black's luminance")
near(ns.Colors.Luminance(1, 0, 0), 0.2126, "red's luminance")
near(ns.Colors.Luminance(0.78, 0.61, 0.43), 0.369, "the warrior's tan is mid")
local r, g, b = ns.Colors.Lift(0.78, 0.61, 0.43, 0.5)
near(ns.Colors.Luminance(r, g, b), 0.5, "a dark color lifts to the target")
near(r / b, 0.78 / 0.43, "lifting keeps the hue")
near(r, 0.89, "the warrior's tan lifted")
r, g, b = ns.Colors.Lift(0, 0.44, 0.87, 0.5)
near(b, 1, "a lift stops at the brightest channel")
near(g, 0.44 / 0.87, "and keeps the hue there")
r, g, b = ns.Colors.Lift(0.67, 0.83, 0.45, 0.5)
eq(r == 0.67 and g == 0.83 and b == 0.45, true, "a light color stays as it is")
r, g, b = ns.Colors.Lift(1, 0, 0, 0.5)
eq(r == 1 and g == 0 and b == 0, true, "a color at full strength stays")
r, g, b = ns.Colors.Lift(0, 0, 0, 0.5)
eq(r == 0 and g == 0 and b == 0, true, "black has no hue to lift")

player.level = 10 -- below the range: colored by its low end
eq(ns.Colors.LevelRange(20, 30).r, 20, "range above you uses low")
player.level = 25 -- inside
eq(ns.Colors.LevelRange(20, 30).r, "difficult", "range you are in")
player.level = 40 -- outleveled: two below the top
eq(ns.Colors.LevelRange(20, 30).r, 28, "outleveled uses high - 2")
eq(ns.Colors.LevelRange(29, 30).r, 29, "outleveled never goes under low")

-- The table Colors kept at load, so the hardest color can be told from a level's.
QuestDifficultyColors.impossible = { r = "impossible", g = 0, b = 0 }
eq(ns.Colors.Difficulty(33).r, 33, "a level gets its difficulty color")
eq(ns.Colors.Difficulty(-1).r, "impossible", "a skull level is the hardest")
eq(ns.Colors.Difficulty(0).r, "impossible", "so is level 0")

-- An item quality's color is Blizzard's, read at the call, and white without one.
eq(ns.Colors.Quality(3).r, 1, "no quality colors yet: white")
ITEM_QUALITY_COLORS = { [3] = { r = 0, g = 0.44, b = 0.87 } }
eq(ns.Colors.Quality(3).b, 0.87, "a quality gets Blizzard's color")
eq(ns.Colors.Quality(9).r, 1, "a quality without a color: white")
eq(ns.Colors.Quality(nil).g, 1, "no quality: white")
ITEM_QUALITY_COLORS = nil

-- An NPC's reaction color is Blizzard's FACTION_BAR_COLORS for UnitReaction, read at the call.
local game = T.game
game.reactions.npc = 3
eq(ns.Colors.Reaction("npc"), nil, "no reaction colors yet: nil")
FACTION_BAR_COLORS = { [3] = { r = 0.75, g = 0.27, b = 0 }, [5] = { r = 0, g = 0.6, b = 0.1 } }
eq(ns.Colors.Reaction("npc").r, 0.75, "unfriendly is the game's orange")
game.reactions.npc = 5
eq(ns.Colors.Reaction("npc").g, 0.6, "friendly is the game's green")
eq(ns.Colors.Reaction("nobody"), nil, "no reaction: nil")
game.secret = "hidden"
game.reactions.npc = "hidden"
eq(ns.Colors.Reaction("npc"), nil, "a secret reaction: nil, never a lookup")
game.secret = nil
game.dead.npc = true
eq(ns.Colors.Reaction("npc").r, 0.5, "a dead NPC is gray")
game.dead.npc, game.reactions.npc = nil, nil
FACTION_BAR_COLORS = nil

-- Color options: a color of the player's own as "#rrggbb", read back, and each choice's square.
local C = ns.Colors
local function rgb(...)
    local r, g, b = ...
    return r and string.format("%.2f %.2f %.2f", r, g, b) or "nil"
end
eq(rgb(C.ParseCustom("#ff8000")), "1.00 0.50 0.00", "ParseCustom reads #rrggbb")
eq(rgb(C.ParseCustom("#FF8000")), "1.00 0.50 0.00", "ParseCustom takes either case")
for _, bad in ipairs({ "ff8000", "#ff800", "#ff80000", "#gg8000", "gold", "", 12, false }) do
    eq(C.ParseCustom(bad), nil, "ParseCustom refuses " .. tostring(bad))
end
eq(C.CustomValue(1, 0.5, 0), "#ff8000", "CustomValue writes #rrggbb, lowercase")
eq(C.CustomValue(2, -1, 0.2), "#ff0033", "CustomValue brings channels into range")
eq(rgb(C.ParseCustom(C.CustomValue(0.25, 0.5, 0.75))), "0.25 0.50 0.75", "a color round-trips")
eq(C.IsCustom("#000000") and not C.IsCustom("black"), true, "IsCustom")

local choices = {
    { "gold", "Gold", 1, 0.82, 0 },
    { "live", "Live", rgb = function() return 0, 0, 1 end },
    { "gone", "Gone", rgb = function() return nil end },
    { "class", "By Class", rule = C.RULE_CLASS },
    { "art", "Art" },
}
local option = C.Option("tint", choices, { name = "Tint", section = "Look" })
eq(option.key .. option.name .. option.section, "tintTintLook", "Option takes the key and extra's fields")
eq(option.swatches and option.choices == choices, true, "Option is a dropdown of its choices with swatches")
eq(rgb(C.Read(choices, "gold")), "1.00 0.82 0.00", "Read: a choice's own color")
eq(rgb(C.Read(option, "live")), "0.00 0.00 1.00", "Read: one read when needed, from the option too")
eq(rgb(C.Read(choices, "class")), "nil", "Read: a rule is the module's to work out")
eq(rgb(C.Read(choices, "art")), "nil", "Read: as is a choice with no color")
eq(rgb(C.Read(choices, "#0000ff")), "0.00 0.00 1.00", "Read: a color of the player's own")
eq(rgb(C.Read(choices, "nope")), "nil", "Read: nothing for a value that is neither")

eq(ns.IsChoice(option, "gold") and ns.IsChoice(option, "#a0b0c0"), true, "IsChoice: a choice and a color")
eq(ns.IsChoice(option, "#a0b0c"), false, "IsChoice: not a broken color")
eq(ns.IsChoice({ choices = choices }, "#a0b0c0"), false, "IsChoice: a dropdown without swatches takes no color")

local function squares(text)
    local n = 0
    for _ in text:gmatch("|T") do
        n = n + 1
    end
    return n
end
eq(C.ChoiceText(choices[1]), "|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:255:209:0|t Gold",
    "ChoiceText: a color's square, tinted, before its name")
eq(squares(C.ChoiceText(choices[4])), 3, "ChoiceText: a rule's square is a stripe of each color")
eq(C.ChoiceText(choices[3]), "Gone", "ChoiceText: a color that can't be read has no square")
eq(C.ChoiceText(choices[5]), "Art", "ChoiceText: nor does a choice with no color")
local widths = 0
for width in C.Swatch(C.RULE_CLASS):gmatch(":12:(%d+):0:0:") do
    widths = widths + tonumber(width)
end
eq(widths, 12, "Swatch: the stripes make one square")
