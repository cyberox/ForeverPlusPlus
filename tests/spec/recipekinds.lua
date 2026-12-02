-- Recipe kinds (Sort Recipe List's By Kind and Hide Outdated Ranks): a group kept together where its
-- first recipe falls in Blizzard's order, its recipes in their place order; a recipe of no group
-- left where it was; a gray rank hidden only once a known recipe outclasses it, and never while it
-- gives skill-ups or is a favorite; and the generated kinds holding the issue's cases.
local T = ...
local ns, eq, ok = T.ns, T.eq, T.ok

local Professions = ns.Professions
local TRIVIAL, EASY = Professions.DIFFICULTY.TRIVIAL, Professions.DIFFICULTY.EASY

local function recipe(id, name, gray)
    return { recipeID = id, categoryID = 1, name = name, maxTrivialLevel = gray, itemLevel = 10 }
end

-- Blizzard's order is by gray level, highest first: Greater Agility (300), Stoneshield (270),
-- Bomb (260), Agility (245), Defense (255) ... as below.
local greaterAgility = recipe(11, "Elixir of Greater Agility", 300)
local stoneshield = recipe(21, "Lesser Stoneshield Potion", 270)
local bomb = recipe(99, "Iron Grenade", 260)
local defense = recipe(22, "Elixir of Defense", 255)
local agility = recipe(12, "Elixir of Agility", 245)
local minorAgility = recipe(13, "Elixir of Minor Agility", 120)
local minorDefense = recipe(23, "Elixir of Minor Defense", 95)

local kinds = {
    [11] = { 11, 1 }, [12] = { 11, 2, 11 }, [13] = { 11, 3, 11, 12 },
    [21] = { 21, 1 }, [22] = { 21, 2 }, [23] = { 21, 3, 22 },
}
local function kindOf(info)
    return Professions.RecipeKind(info.recipeID, kinds)
end

local function sorted(list, order)
    local copy = {}
    for i, item in ipairs(list) do
        copy[i] = item
    end
    table.sort(copy, order)
    local out = {}
    for i, item in ipairs(copy) do
        out[i] = item.recipeID
    end
    return table.concat(out, " ")
end

local all = { minorDefense, bomb, agility, greaterAgility, defense, stoneshield, minorAgility }
local order = Professions.KindOrder(all, kindOf)
eq(sorted(all, order), "11 12 13 21 22 23 99",
    "order: each group together where its first recipe was, in place order")
eq(sorted({ bomb, minorAgility, defense }, order), "13 22 99", "order: a part of the list keeps the same order")
ok(not order(agility, agility), "order: a recipe isn't before itself")
local stranger = recipe(50, "Not In The List", 400)
eq(sorted({ stranger, agility }, order), "12 50", "order: a recipe not given goes after those given")
eq(sorted({ bomb, defense }, Professions.KindOrder({ bomb, defense }, function() return nil end)), "99 22",
    "order: without kinds, Blizzard's order")

-- Through the category tree, as Sort Recipe List gives it.
local tree = Professions.RecipeTree(all, function(id)
    return { categoryID = id, name = "Elixirs" }
end, false, order)
eq(tree[1].recipes[1].recipeID, 11, "tree: the groups' order")
eq(tree[1].recipes[7].recipeID, 99, "tree: a recipe of no group where Blizzard has it")

eq(select(2, Professions.RecipeKind(12, kinds)), 2, "kind: the place")
eq(Professions.RecipeKind(99, kinds), nil, "kind: none")
eq(Professions.RecipeKind(nil, kinds), nil, "kind: no recipe")

-- Hide Outdated Ranks.
local knownIDs = { [12] = true }
local function known(id)
    return knownIDs[id] == true
end
local function info(id, difficulty, favorite)
    return { recipeID = id, relativeDifficulty = difficulty, favorite = favorite }
end
ok(Professions.IsOutdatedRank(info(13, TRIVIAL), known, kinds), "outdated: gray, and a stronger one known")
ok(not Professions.IsOutdatedRank(info(13, EASY), known, kinds), "outdated: never while it gives skill-ups")
ok(not Professions.IsOutdatedRank(info(13, TRIVIAL, true), known, kinds), "outdated: never a favorite")
ok(not Professions.IsOutdatedRank(info(12, TRIVIAL), known, kinds), "outdated: not while the stronger isn't known")
ok(not Professions.IsOutdatedRank(info(23, TRIVIAL), known, kinds), "outdated: only by its own kind")
ok(not Professions.IsOutdatedRank(info(99, TRIVIAL), known, kinds), "outdated: a recipe of no group")
ok(not Professions.IsOutdatedRank(nil, known, kinds), "outdated: nothing")

-- The generated kinds (build 1.60.1.71139), for the cases the request named.
local function group(id)
    return (Professions.RecipeKind(id))
end
local function outclassedBy(id, by)
    return Professions.IsOutdatedRank(info(id, TRIVIAL), function(known)
        return known == by
    end)
end
eq(group(2331), group(17580), "data: Minor and Major Mana Potion are one group")
ok(outclassedBy(2331, 3173), "data: Lesser Mana Potion outclasses Minor")
ok(not outclassedBy(3173, 2331), "data: not the other way")
eq(group(11450), group(4942), "data: Elixir of Defense stands with Lesser Stoneshield Potion")
ok(not outclassedBy(11450, 4942) and not outclassedBy(11450, 17570), "data: a potion isn't an elixir's rank")
ok(group(7257) ~= group(7258), "data: Fire Protection isn't Frost Protection")
ok(not outclassedBy(24367, 6624) and not outclassedBy(6624, 24367),
    "data: Free Action and Living Action Potion differ in more than time")
ok(not outclassedBy(3450, 1250783), "data: a stronger but shorter elixir outclasses nothing")
