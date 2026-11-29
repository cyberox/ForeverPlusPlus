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
