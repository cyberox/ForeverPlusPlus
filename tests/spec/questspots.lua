-- Where a quest is: QuestieDB's spots for a quest's objectives and its turn-in (Lib/QuestieDB.lua),
-- the quest log's finished objectives matched to them, and WorldMap.QuestPoint's estimate from
-- them for a quest the game has no map data for (Lib/WorldMap.lua). A made-up QuestieDB, as a stub
-- of LibQuestieDB in the shape of its public API (docs/questiedb.md), on a made-up map.
local T = ...
local ns, eq, same, ok, game = T.ns, T.eq, T.same, T.ok, T.game

T.load("Lib/QuestieDB")
local Q, WorldMap = ns.QuestieDB, ns.WorldMap

local SCHEMA = {
    Quest = { "name", "startedBy", "finishedBy", "requiredLevel", "questLevel", "requiredRaces",
        "requiredClasses", "objectivesText", "objectives", "sourceItemId", "preQuestGroup",
        "preQuestSingle", "childQuests", "exclusiveTo", "zoneOrSort", "requiredSkill", "requiredMinRep",
        "requiredMaxRep", "requiredSourceItems", "nextQuestInChain", "questFlags", "specialFlags",
        "parentQuest", "breadcrumbForQuestId", "extraObjectives", "requiredMaxLevel" },
    Npc = { "name", "minLevel", "maxLevel", "rank", "spawns", "zoneID", "questStarts", "questEnds",
        "friendlyToFaction", "subName", "npcFlags" },
    Item = { "name", "npcDrops", "objectDrops", "itemDrops", "startQuest", "questRewards", "itemLevel",
        "requiredLevel", "class", "subClass", "vendors", "relatedQuests", "teachesSpell" },
    Object = { "name", "questStarts", "questEnds", "spawns", "zoneID" },
}

-- Area 10 is Durotar (map 1411), 20 Mulgore (map 1412), and 30 a dungeon with no map.
local many = {}
for i = 1, 450 do
    many[i] = { i / 10, 50 }
end
local DATA = {
    Quest = {
        [1] = {
            name = "Boars and Bits",
            objectives = {
                { { 101, nil, 0 } }, -- creatures to kill
                { { 201, nil, 0 } }, -- an object to use
                { { 301, nil, 0 } }, -- an item two others drop
                nil,
                { { { 103 }, 104, "Scout found", 0 } }, -- kill credit
            },
            finishedBy = { { 109 }, { 209 } },
            -- What its item is used on: a place of its own, and a creature.
            extraObjectives = { { { [10] = { { 95, 95 } } }, 1, "Use the horn here.", 1, { { "monster", 105 } } } },
        },
        [2] = { name = "Down Below", objectives = { { { 106, nil, 0 } } }, finishedBy = { { 109 } } },
        [3] = { name = "Nowhere", objectives = {}, finishedBy = {} },
        [4] = { name = "Ride Back", objectives = {}, finishedBy = { { 109 } } },
        [5] = { name = "Everywhere", objectives = { { { 107, nil, 0 } } }, finishedBy = {} },
    },
    Npc = {
        [101] = { name = "Boar", spawns = { [10] = { { 10, 10 }, { 12, 11 }, { 80, 80 } }, [20] = { { 50, 50 } } } },
        [102] = { name = "Quilboar", spawns = { [10] = { { 60, 20 } } } },
        [103] = { name = "Lost Scout", spawns = { [10] = { { 30, 70 } } } },
        [104] = { name = "Scout Credit" },
        [105] = { name = "Old Totem", spawns = { [10] = { { 90, 10 } } } },
        [106] = { name = "Deep Lurker", spawns = { [30] = { { -1, -1 } } } },
        [107] = { name = "Swarm", spawns = { [10] = many } },
        [109] = { name = "Gar the Keeper", spawns = { [20] = { { 40, 40 } } }, friendlyToFaction = "H" },
    },
    Item = {
        [301] = { name = "Bristly Tusk", npcDrops = { 102 }, objectDrops = { 202 } },
    },
    Object = {
        [201] = { name = "Supply Crate", spawns = { [10] = { { 20, 20 } } } },
        [202] = { name = "Tusk Barrel", spawns = { [10] = { { 70, 30 } } } },
        [209] = { name = "Message Box", spawns = { [10] = { { 55, 55 } } } },
    },
}

local function entity(kind)
    local keys = {}
    for i, field in ipairs(SCHEMA[kind]) do
        keys[field] = i
    end
    return {
        GetAll = function(id, fields)
            local row = DATA[kind][id]
            if not row then
                return nil
            end
            local out = {}
            for i, field in ipairs(fields) do
                assert(keys[field], "no field " .. field)
                out[i] = row[field]
            end
            return out
        end,
        GetAllIds = function() return {} end,
    }, keys
end

local lib = { Meta = {} }
for kind in pairs(SCHEMA) do
    local e, keys = entity(kind)
    lib[kind] = e
    lib.Meta[kind] = { keys = keys }
end
lib.RequireContract = function() return true end
lib.Support = { Get = function(name)
    if name == "ZoneDB" then
        return { private = { areaIdToUiMapId = { [10] = 1411, [20] = 1412 } } }
    end
end }
LibQuestieDB = lib
Q.Reset()
eq(Q.IsReady(), true, "questspots: the stub is read")

-- A quest's spots --------------------------------------------------------------------------------

local function where(list)
    local out = {}
    for i, spot in ipairs(list or {}) do
        out[i] = string.format("%s %s %.2f,%.2f", spot.kind or spot.source, tostring(spot.id), spot.x, spot.y)
    end
    return out
end

local spots, elsewhere = Q.QuestSpots(1, 1411)
same(where(spots), {
    "kill 101 0.10,0.10", "kill 101 0.12,0.11", "kill 101 0.80,0.80",
    "object 201 0.20,0.20",
    "drop 102 0.60,0.20", "drop 202 0.70,0.30",
    "kill 103 0.30,0.70",
    "extra nil 0.95,0.95", "extra 105 0.90,0.10",
}, "questspots: every objective's spawns on the zone's map, in the quest's order")
eq(elsewhere, false, "questspots: a quest with spots here isn't elsewhere")
local drop = spots[5]
same({ drop.objective, drop.source, drop.name, drop.itemID, drop.itemName, drop.uiMapID },
    { 3, "npc", "Quilboar", 301, "Bristly Tusk", 1411 }, "questspots: a drop names its item and who drops it")
same({ spots[7].objective, spots[8].extra, spots[8].name, spots[9].name },
    { 4, 1, "Use the horn here.", "Old Totem" }, "questspots: kill credit and extra objectives")
eq(Q.QuestSpots(1, 1411), spots, "questspots: read once and kept")
same(where(Q.QuestSpots(1, 1412)), { "kill 101 0.50,0.50" }, "questspots: another map's")
eq(#Q.QuestSpots(1), 10, "questspots: every map's without one")
spots, elsewhere = Q.QuestSpots(2, 1411)
eq(spots == nil and elsewhere, true, "questspots: only inside a dungeon is elsewhere")
spots, elsewhere = Q.QuestSpots(3, 1411)
eq(spots == nil and elsewhere == false, true, "questspots: no place at all isn't elsewhere")
spots, elsewhere = Q.QuestSpots(1, 1413)
eq(spots == nil and elsewhere, true, "questspots: none on a map with others elsewhere")
eq(Q.QuestSpots(99, 1411), nil, "questspots: an unknown quest")
eq(#Q.QuestSpots(5, 1411), 400, "questspots: at most 400 on a map")

same(where(Q.TurnInSpots(1)), { "npc 109 0.40,0.40", "object 209 0.55,0.55" },
    "questspots: turn-ins on every map, NPCs first")
same(where(Q.TurnInSpots(1, 1411)), { "object 209 0.55,0.55" }, "questspots: turn-ins on one map")
eq(Q.TurnInSpots(1, 1411)[1].name, "Message Box", "questspots: a turn-in is named")
eq(Q.TurnInSpots(1)[1].friendly, "H", "questspots: an NPC's side")
eq(Q.TurnInSpots(3, 1411), nil, "questspots: no turn-in known")

-- Finished objectives, from the quest log ---------------------------------------------------------

local log = {} -- quest ID -> C_QuestLog.GetQuestObjectives
local ready = {}
C_QuestLog = {
    GetQuestObjectives = function(id) return log[id] end,
    IsComplete = function(id) return ready[id] == true end,
    GetQuestsOnMap = function() return {} end,
}
same(Q.FinishedObjectives(1), {}, "questspots: nothing finished while the log has none")
log[1] = {
    { type = "monster", text = "Scout found: 1/1", finished = true },
    { type = "monster", text = "Boar slain: 3/10", finished = false },
    { type = "object", text = "Crate opened: 1/1", finished = true },
    { type = "item", text = "Bristly Tusk: 5/5", finished = true },
}
same(Q.FinishedObjectives(1), { [2] = true, [3] = true, [4] = true },
    "questspots: matched by name, else by place among the log's of that type")
game.secret = true
log[1][3].finished = game.secret
eq(Q.FinishedObjectives(1)[2], nil, "questspots: a secret flag isn't finished")
game.secret = nil
log[1][3].finished = true
local matched = Q.LogObjectives(1)
eq(matched[1], log[1][2], "questspots: a creature's log line, matched by name")
eq(matched[3], log[1][4], "questspots: an item's log line")
eq(matched[4], log[1][1], "questspots: a kill credit's log line, by its text")
same(Q.LogObjectives(2), {}, "questspots: no log lines for a quest the log doesn't have")

-- The nearest spot --------------------------------------------------------------------------------

local list = { { x = 0.1, y = 0.1 }, { x = 0.5, y = 0.5 }, { x = 0.12, y = 0.11 } }
local best, yards = WorldMap.Nearest(list, 1000, 500, 0.13, 0.11)
eq(best, list[3], "questspots: Nearest")
T.near(yards, 10, "questspots: Nearest's yards")
eq(WorldMap.Nearest({}, 1000, 500, 0, 0), nil, "questspots: Nearest of none")

-- QuestPoint's estimate ---------------------------------------------------------------------------
-- Durotar is 1000 yards square, in Kalimdor; the player stands on it unless a case moves them.

local maps = {
    [12] = { mapID = 12, mapType = 2, parentMapID = 0 },
    [1411] = { mapID = 1411, mapType = 3, parentMapID = 12 },
    [1412] = { mapID = 1412, mapType = 3, parentMapID = 12 },
}
local here = { mapID = 1411, x = 0.13, y = 0.11 }
C_Map = {
    GetMapInfo = function(id) return maps[id] end,
    GetBestMapForUnit = function() return here.mapID end,
    GetPlayerMapPosition = function(id)
        return here.mapID and id == here.mapID and { x = here.x, y = here.y } or nil
    end,
    GetMapWorldSize = function(id) return maps[id] and 1000, maps[id] and 1000 end,
}
local function moveTo(x, y)
    here.x, here.y = x, y
    game.now = game.now + 3 -- past the estimate's ESTIMATE_EVERY, and the position's own cache
end
local function at(point)
    return point and string.format("%d %.2f,%.2f", point.uiMapID, point.position.x, point.position.y) or "none"
end

-- The boars, the crate, and the tusks are done: the scout, though a boar is nearer.
log[1][2].finished = true
log[1][1].finished = false
local point = WorldMap.QuestPoint(1)
eq(at(point), "1411 0.30,0.70", "questspots: the nearest open objective, finished ones left out")
log[1][2].finished = false
moveTo(0.13, 0.11)
point = WorldMap.QuestPoint(1)
eq(at(point), "1411 0.12,0.11", "questspots: an objective open again counts again")
moveTo(0.131, 0.111)
eq(WorldMap.QuestPoint(1), point, "questspots: the same spot gives the same point")
eq(WorldMap.QuestPoint(1, "game"), nil, "questspots: the game has none")
eq(WorldMap.QuestPoint(1, "questie"), point, "questspots: QuestieDB's alone")
-- Between two boars, a little nearer the other: the one picked holds until another is clearly nearer.
moveTo(0.109, 0.105)
eq(WorldMap.QuestPoint(1), point, "questspots: a spot only a little nearer doesn't take over")
moveTo(0.1, 0.1)
eq(at(WorldMap.QuestPoint(1)), "1411 0.10,0.10", "questspots: one clearly nearer does")

-- Ready: who takes it back, here or on another map.
ready[1] = true
moveTo(0.1, 0.1)
eq(at(WorldMap.QuestPoint(1)), "1411 0.55,0.55", "questspots: a ready quest's turn-in")
log[4] = {}
eq(at(WorldMap.QuestPoint(4)), "1412 0.40,0.40", "questspots: a turn-in only on another map")
eq(at(WorldMap.QuestPoint(2)), "none", "questspots: only inside a dungeon has no point")
ready[1] = nil
-- With no objective spot on the player's zone, the first open one on another map.
DATA.Npc[101].spawns[20] = nil
local here1412 = Q.QuestSpots(1, 1412)
eq(here1412 ~= nil, true, "questspots: kept, so a change on QuestieDB's side waits for a reload")
here.mapID = 1412
moveTo(0.2, 0.2)
eq(at(WorldMap.QuestPoint(1)), "1412 0.50,0.50", "questspots: on the player's own zone map")
here.mapID = 1411

-- The game's own spot comes first.
C_QuestLog.GetQuestsOnMap = function(mapID)
    return mapID == 1411 and { { questID = 1, x = 0.4, y = 0.4 } } or {}
end
moveTo(0.1, 0.1)
eq(at(WorldMap.QuestPoint(1)), "1411 0.40,0.40", "questspots: the game's spot first")
eq(at(WorldMap.QuestPoint(1, "questie")), "1411 0.10,0.10", "questspots: QuestieDB's alone even so")
C_QuestLog.GetQuestsOnMap = function() return {} end

-- In an instance, where the player's place can't be read: no estimate.
here.mapID = nil
moveTo(0, 0)
eq(WorldMap.QuestPoint(1), nil, "questspots: none where the player's place can't be read")
here.mapID = 1411

-- Compatible Addons' QuestieDB off: nothing read, no estimate.
local realModules, realPartOn = ns.modules, ns.PartOn
ns.modules = { CompatibleAddons = { db = { enabled = true, questieDB = false } } }
ns.PartOn = function(module, key) return module.db[key] end
ns.OtherAddons.Ready()
moveTo(0.1, 0.1)
eq(WorldMap.QuestPoint(1), nil, "questspots: none with QuestieDB's part off")
eq(Q.QuestSpots(1, 1411), nil, "questspots: no spots with QuestieDB's part off")
ns.modules, ns.PartOn = realModules, realPartOn
ns.OtherAddons.Reset()
moveTo(0.1, 0.1)
ok(WorldMap.QuestPoint(1), "questspots: back with it on")
