-- Trainer Spells: the class spells in three sets for a player (available, upcoming, known), with
-- the hand lists laid over the generated ones, talents gating, ranks outranked, race and faction,
-- and costs learned from a trainer's window.
local T = ...
local ns, eq, same, ok = T.ns, T.eq, T.same, T.ok

-- The shipped files: every hand-listed spell is one the generated list has, or an extra.
local shipped = { TableData = {}, Data = {} }
T.load("Lib/Generated/ClassSpells", shipped)
T.load("Data/TrainerSpells", shipped)
local classes = 0
for class, lists in pairs(shipped.Data.TrainerSpells) do
    classes = classes + 1
    local listed, extras = {}, {}
    for _, row in ipairs(shipped.TableData.classSpells[class] or {}) do
        listed[row[1]] = true
    end
    for _, extra in ipairs(lists.extra or {}) do
        eq(listed[extra[1]], nil, ("trainerspells: %s extra %d isn't generated already"):format(class, extra[1]))
        extras[extra[1]] = true
    end
    for _, name in ipairs({ "notSold", "quest", "level" }) do
        for id in pairs(lists[name] or {}) do
            ok(listed[id] or name == "quest" and extras[id],
                ("trainerspells: %s %s %d is a generated spell (or a quest's extra)"):format(class, name, id))
        end
    end
end
eq(classes, 9, "trainerspells: hand lists for all nine classes")

-- A made-up class to test the rules on. Bolt has three ranks (rank 3 a book's, left out); Blast is
-- a talent's spell with a trainer rank 2; Portal is one faction's; Prayer is one race's; Stance a
-- quest's; Bear and Dire Bear replace each other; Parry comes from another skill line.
ns.TableData = { classSpells = { TEST = {
    { 1, 1, rank = 1 }, -- Bolt
    { 2, 10, rank = 2, after = 1 }, -- Bolt
    { 3, 20, rank = 1, after = 99, talent = 99 }, -- Blast rank 2, the talent 99 is rank 1
    { 4, 20, faction = "Alliance" }, -- Portal
    { 5, 20, faction = "Horde" }, -- Portal
    { 6, 10, races = { 3, 7 } }, -- Prayer
    { 7, 10 }, -- Stance
    { 8, 10 }, -- Bear
    { 9, 40 }, -- Dire Bear
    { 10, 60, rank = 3, after = 2 }, -- Bolt rank 3, a book's
    { 11, 30 }, -- Sold under a wrong level
}, SHIELD = { -- a spell whose effect's ranks sit between its own, as Lightning Shield's do
    { 21, 8, rank = 1 },
    { 22, 8, rank = 1, after = 21 }, -- the effect, left out
    { 23, 16, rank = 2, after = 22 },
}, MOUNT = {} } }
ns.Data = { TrainerSpells = { TEST = {
    notSold = { [10] = true },
    quest = { [7] = true },
    extra = { { 12, 8 } },
    level = { [11] = 24 },
    follows = { [9] = 8 },
}, SHIELD = {
    notSold = { [22] = true },
}, MOUNT = { -- a quest's spell from a line of its own, as a Warlock's Felsteed
    quest = { [31] = true },
    extra = { { 31, 40 } },
} } }
T.load("Lib/Spellbook")
T.load("Lib/TrainerSpells")
local TS = ns.TrainerSpells

local function ids(list)
    local out = {}
    for i, entry in ipairs(list) do
        out[i] = entry.id
    end
    return out
end
local function knowing(set)
    return function(id)
        return set[id] == true
    end
end

local spells = TS.Spells("TEST")
same(ids(spells), { 1, 12, 2, 6, 7, 8, 3, 4, 5, 11, 9 },"trainerspells: spells in level order, the book left out, the extra in")
eq(spells[10].level, 24, "trainerspells: a hand level wins over the table's")
eq(spells[11].after, 8, "trainerspells: Dire Bear follows Bear")
same(TS.Spells("NOBODY"), {}, "trainerspells: a class with no data has no spells")
eq(TS.Spells("SHIELD")[2].after, 21, "trainerspells: a rank follows the one before a left-out one")
local shield = TS.List("SHIELD", { level = 20 }, knowing({ [23] = true }))
same(ids(shield.available), {}, "trainerspells: rank 1 is outranked through a left-out rank between")
eq(TS.Spells("MOUNT")[1].quest, true, "trainerspells: an extra a quest teaches is marked")

local human = { level = 10, race = 1, faction = "Alliance" }
local sets = TS.List("TEST", human, knowing({ [1] = true }))
same(ids(sets.known), { 1 }, "trainerspells: known")
same(ids(sets.available), { 12, 2, 7, 8 }, "trainerspells: available: level 10 and under, not another race's")
same(ids(sets.upcoming), { 4, 11, 9 }, "trainerspells: upcoming: not the other faction's, not a talent's not taken")
eq(sets.available[3].quest, true,"trainerspells: a quest's spell is marked")
eq(sets.known[1].outranked, nil, "trainerspells: rank 1 isn't outranked while rank 2 isn't known")

sets = TS.List("TEST", { level = 60, race = 3, faction = "Horde" }, knowing({ [1] = true, [2] = true, [99] = true, [9] = true }))
same(ids(sets.known), { 1, 2, 9 }, "trainerspells: known at 60")
eq(sets.known[1].outranked, true, "trainerspells: rank 1 is outranked once rank 2 is known")
eq(sets.known[2].outranked, nil, "trainerspells: the highest known rank isn't")
same(ids(sets.available), { 12, 6, 7, 3, 5, 11 },
    "trainerspells: the race's spell, the talent's rank, the faction's; Bear left out once Dire Bear is known")

-- Costs: learned from a trainer's rows, only the class's own, and a left-out spell a trainer sells
-- comes back.
eq(TS.Record("TEST", { { id = 2, cost = 100 }, { id = 7, cost = 0 }, { id = 500, cost = 9 }, { id = "x" } }),
    true, "trainerspells: recording costs changes something")
eq(TS.Cost(2), 100, "trainerspells: a cost kept")
eq(TS.Cost(500), nil, "trainerspells: another class's spell isn't kept")
eq(TS.Record("TEST", { { id = 2, cost = 100 } }), false, "trainerspells: the same cost again changes nothing")
sets = TS.List("TEST", human, knowing({ [1] = true }))
eq(sets.available[2].cost, 100, "trainerspells: an entry carries its cost")
eq(sets.available[3].cost, nil, "trainerspells: a quest's spell has no cost")
local total, complete = TS.Total(sets.available)
eq(total, 100, "trainerspells: total of the costs known")
eq(complete, false, "trainerspells: not every cost is known yet")
TS.Record("TEST", { { id = 8, cost = 50 }, { id = 12, cost = 25 } })
total, complete = TS.Total(TS.List("TEST", human, knowing({ [1] = true })).available)
eq(total, 175, "trainerspells: total with every cost")
eq(complete, true, "trainerspells: complete once each cost is known, quests costing nothing")

eq(TS.Record("TEST", { { id = 10, cost = 900 } }), true, "trainerspells: a left-out spell sold by a trainer")
ok(#TS.Spells("TEST") == 12, "trainerspells: the left-out spell is back in the list")
