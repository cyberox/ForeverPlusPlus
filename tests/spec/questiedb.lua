-- QuestieDB: reading the QuestieDB addon through a stub of LibQuestieDB with the same shape as its
-- public API (docs/questiedb.md). Every record here is made up.
local T = ...
local ns, eq, same, ok = T.ns, T.eq, T.same, T.ok

-- What Lib/AddOns.lua and the waiting need from Core.
local handlers = {}
ns.On = function(event, fn)
    handlers[event] = fn
end
ns.Off = function(event)
    handlers[event] = nil
end
local afterCombat = {}
ns.AfterCombat = function(fn)
    afterCombat[#afterCombat + 1] = fn
end

-- The addon list: QuestieDB's state in C_AddOns. Set before Lib/AddOns.lua, which caches it.
local addon = { installed = false, loaded = false, enabled = true, onDemand = false }
C_AddOns = {
    IsAddOnLoaded = function(name)
        return name == "QuestieDB" and addon.loaded
    end,
    GetAddOnInfo = function(name)
        if name ~= "QuestieDB" or not addon.installed then
            return name, nil, nil, false, "MISSING"
        end
        if addon.onDemand and not addon.loaded then
            return name, "QuestieDB", "", false, "DEMAND_LOADED"
        end
        return name, "QuestieDB", "", addon.enabled, addon.enabled and nil or "DISABLED"
    end,
    IsAddOnLoadOnDemand = function()
        return addon.onDemand
    end,
    GetAddOnMetadata = function(_, key)
        return key == "Version" and "9.9.9" or nil
    end,
}
-- The client knows only the second quest's tag.
C_QuestLog = { GetQuestTagInfo = function(id) return id == 900002 and { tagID = 81 } or nil end }
T.load("Lib/AddOns")
T.load("Lib/Quests")
T.load("Lib/QuestieDB")
local Q = ns.QuestieDB

-- A made-up database in QuestieDB's shapes: 0-100 coordinates by area ID, packed GetAll values.
local SCHEMA = {
    Quest = { "name", "startedBy", "finishedBy", "requiredLevel", "questLevel", "requiredRaces",
        "requiredClasses", "objectivesText", "triggerEnd", "objectives", "sourceItemId",
        "preQuestGroup", "preQuestSingle", "childQuests", "inGroupWith", "exclusiveTo", "zoneOrSort",
        "requiredSkill", "requiredMinRep", "requiredMaxRep", "requiredSourceItems",
        "nextQuestInChain", "questFlags", "specialFlags", "parentQuest", "reputationReward",
        "breadcrumbForQuestId", "breadcrumbs", "extraObjectives", "requiredSpell",
        "requiredSpecialization", "requiredMaxLevel" },
    Npc = { "name", "minLevelHealth", "maxLevelHealth", "minLevel", "maxLevel", "rank", "spawns",
        "waypoints", "zoneID", "questStarts", "questEnds", "factionID", "friendlyToFaction",
        "subName", "npcFlags" },
    Item = { "name", "npcDrops", "objectDrops", "itemDrops", "startQuest", "questRewards", "flags",
        "foodType", "itemLevel", "requiredLevel", "ammoType", "class", "subClass", "vendors",
        "relatedQuests", "teachesSpell" },
    Object = { "name", "questStarts", "questEnds", "spawns", "zoneID", "factionID", "waypoints" },
}

local DATA = {
    Quest = {
        [900001] = {
            name = "Test Errand", questLevel = 12, requiredLevel = 8, requiredMaxLevel = 0,
            startedBy = { { 800001 }, nil, { 700002 } }, finishedBy = { { 800001 }, { 600001 } },
            objectives = {
                { { 800002, "Grumblers slain", 0 } },
                { { 600001, nil, 0 } },
                { { 700001, "Shiny Bits", 0 } },
                { 55, 3000 },
                { { { 800003, 800004 }, 800002, "Grumbler routed", 0 } },
                { { 12345, "Cast it", 0 } },
            },
            objectivesText = { "Bring the bits." },
            -- A negative prerequisite: QuestieDB's sign, dropped.
            preQuestGroup = { -900000 }, preQuestSingle = nil, nextQuestInChain = 900002, nextQuestInChain = 900002,
            exclusiveTo = nil, zoneOrSort = 10, requiredRaces = 0, requiredClasses = 8,
            sourceItemId = 0, requiredSkill = { 186, 50 }, breadcrumbForQuestId = 0,
            questFlags = 64 + 4096, specialFlags = 0,
            requiredMinRep = { 55, 3000 }, requiredMaxRep = 0,
            childQuests = { 900002, 0 }, parentQuest = 0,
            -- One with a creature (inside a dungeon), an object, and a kind we don't know; one with
            -- a place of its own and no text; one not a row at all.
            extraObjectives = {
                { nil, 3, "Use the cage on it.", 0, { { "monster", 800001 }, { "object", 600001 },
                    { "spell", 5 }, { "monster", 0 } } },
                { { [10] = { { 20, 30 } }, [20] = { { -1, -1 } } }, 1, nil, 1 },
                "junk",
            },
        },
        [900002] = {
            name = "Sorted Errand", questLevel = 15, requiredLevel = 10, requiredMaxLevel = 20,
            startedBy = {}, finishedBy = {}, objectives = {}, zoneOrSort = -61,
            preQuestGroup = { 900001 }, preQuestSingle = { 900001, 0 }, parentQuest = 900001,
            sourceItemId = 700004, requiredSourceItems = { 700003, 0 },
        },
        [900003] = { -- QuestieDB's -1: scales to the player's level
            name = "Scaling Errand", questLevel = -1, requiredLevel = 20,
            startedBy = {}, finishedBy = {}, objectives = {},
        },
    },
    Npc = {
        [800001] = {
            name = "Testy McTest", subName = "Errand Giver", minLevel = 10, maxLevel = 12, rank = 1,
            spawns = { [10] = { { 50, 25 }, { 10, 90, 7 } }, [20] = { { -1, -1 } }, [30] = { { 1, 1 } } },
            zoneID = 10, questStarts = { 900001 }, questEnds = { 900001 }, friendlyToFaction = "AH",
            npcFlags = 2,
            raw = { subName = "Errand Trainer" }, -- its English, under the translated subName
        },
        -- Vendors of the pattern below: one each side, one with no side, one only in a dungeon.
        [800005] = { name = "Hordey Seller", friendlyToFaction = "H", spawns = { [10] = { { 52, 26 } } } },
        [800006] = { name = "Ally Seller", friendlyToFaction = "A",
            spawns = { [10] = { { 90, 90 } }, [30] = { { 5, 5 } } } },
        [800007] = { name = "Far Seller", friendlyToFaction = "A", spawns = { [20] = { { 10, 10 } } } },
        [800008] = { name = "Deep Seller", spawns = { [20] = { { -1, -1 } } } },
    },
    Item = {
        [700001] = {
            name = "Shiny Bits", npcDrops = { 800002, 800003 }, objectDrops = { 600001 }, itemDrops = nil,
            vendors = { 800001 }, questRewards = nil, startQuest = 0, relatedQuests = { 900001 },
            itemLevel = 5, requiredLevel = 0, class = 12, subClass = 0, teachesSpell = 0,
        },
        -- Quests only the item names: one it starts, and one of its related quests.
        [700005] = { name = "Old Letter", startQuest = 900003, relatedQuests = { 900002 } },
        -- The item a quest starts from names it too.
        [700002] = { name = "Torn Note", startQuest = 900001, relatedQuests = { 900001 } },
        -- A recipe item sold, dropped, held, and given: an unknown vendor and dropper left out.
        [700006] = {
            name = "Pattern: Test Cloak", vendors = { 800005, 800007, 800006, 800008, 899999 },
            npcDrops = { 800002, 800001, 899999 }, objectDrops = { 600001 }, itemDrops = { 700001 },
            questRewards = { 900002 },
        },
    },
    Object = {
        [600001] = {
            name = "Test Crate", spawns = { [10] = { { 40, 60 } } }, zoneID = 10,
            questStarts = nil, questEnds = { 900001 },
        },
    },
}

local nameReads = 0
local function entity(kind, data)
    local keys = {}
    for i, field in ipairs(SCHEMA[kind]) do
        keys[field] = i
    end
    local e = {}
    e.GetAll = function(id, fields)
        local row = data[id]
        if not row then
            return nil
        end
        local out = { n = #fields }
        for i, field in ipairs(fields) do
            assert(keys[field], "no field " .. field)
            out[i] = row[field]
        end
        return out
    end
    e.Get = function(id, field)
        assert(keys[field], "no field " .. field)
        return data[id] and data[id][field]
    end
    -- Base data, before translations: a row's `raw` field, else the field itself.
    e.GetRaw = function(id, field)
        local row = data[id]
        return row and (row.raw and row.raw[field] or row[field])
    end
    e.GetAllIds = function()
        local list = {}
        for id in pairs(data) do
            list[#list + 1] = id
        end
        table.sort(list)
        return list
    end
    e.IdsByName = function(name)
        nameReads = nameReads + 1
        local list
        for id, row in pairs(data) do
            if row.name == name then
                list = list or {}
                list[#list + 1] = id
            end
        end
        return list
    end
    return e, keys
end

local function newLib(changes)
    local lib = { Meta = {}, contractVersion = 4, minSupportedContract = 1, readMode = "baked",
        Enum = { npcFlags = { NONE = 0, QUEST_GIVER = 2, TRAINER = 16 } } }
    for kind in pairs(SCHEMA) do
        local e, keys = entity(kind, DATA[kind])
        lib[kind] = e
        lib.Meta[kind] = { keys = keys }
    end
    lib.RequireContract = function(v)
        return v >= lib.minSupportedContract and v <= lib.contractVersion, "mismatch"
    end
    local support = {
        ZoneDB = { private = {
            areaIdToUiMapId = "return { [10] = 1411, [20] = 1581, [30] = 1412 }",
            areaIdToUiMapIdOverride = "return { [30] = 0 }",
        } },
        QuestieClassicItemDrops = {
            wowheadData = "return { [700001] = { [800002] = 25.5, [800003] = 3 } }",
            cmangosData = "return { [700001] = { [800002] = 99 }, [700009] = { [800001] = 1 } }",
        },
        QuestXP = { db = { [900001] = { 20, 1650 }, [900002] = { 20, 0 } } },
    }
    lib.Support = { Get = function(name) return support[name] end }
    for key, value in pairs(changes or {}) do
        lib[key] = value
    end
    return lib
end

local function fresh(lib)
    LibQuestieDB = lib
    Q.Reset()
end

-- Not installed, off, and waiting to load ------------------------------------------------------

fresh(nil)
eq(Q.Status(), "missing", "questiedb: not installed")
eq(Q.IsAvailable(), false, "questiedb: not installed isn't available")
eq(Q.IsReady(), false, "questiedb: not installed isn't ready")
eq(Q.Problem(), false, "questiedb: not installed isn't a problem")
eq(Q.Quest(900001), nil, "questiedb: no quest without it")
same(Q.Ids("Quest"), {}, "questiedb: no IDs without it")
eq(Q.UiMapID(10), nil, "questiedb: no zones without it")
eq(Q.DropRates(700001), nil, "questiedb: no drops without it")
same(Q.QuestsUnlockedBy(900000), {}, "questiedb: no quest links without it")
local needs = {}
Q.Require(needs)
eq(needs.locked == true and needs.lockedText ~= nil and needs:Problem() == true and #needs.notice == 3, true,
    "questiedb: a module that needs it is locked and red without it")
local notices = Q.Notices()
eq(notices[1].shown() and not notices[2].shown(), true, "questiedb: the missing notice shows")
ok(notices[1].text and notices[1].description and notices[2].text, "questiedb: notices have text")

local called = 0
local function onReady()
    called = called + 1
end
Q.OnReady(onReady)
eq(called == 0 and handlers.ADDON_LOADED == nil, true, "questiedb: nothing waits while it's missing")

addon.installed, addon.enabled = true, false
eq(Q.Status(), "off", "questiedb: installed but off")
eq(notices[1].shown(), true, "questiedb: the notice shows while it's off")

addon.enabled, addon.onDemand = true, true
eq(Q.Status(), "waiting", "questiedb: on demand, not loaded yet")
eq(Q.IsAvailable() and not Q.IsReady(), true, "questiedb: waiting is available, not ready")
eq(notices[1].shown(), false, "questiedb: no notice while it can load")
local loads = 0
C_AddOns.LoadAddOn = function(name)
    loads = loads + 1
    addon.loaded = true
    LibQuestieDB = newLib()
    handlers.ADDON_LOADED(nil, name)
end
Q.OnReady(onReady)
Q.OnReady(onReady)
eq(called == 0 and #afterCombat == 1 and handlers.ADDON_LOADED ~= nil, true,
    "questiedb: waits once, and loads it after combat")
afterCombat[1]()
eq(loads == 1 and called == 1, true, "questiedb: ready once loaded")
eq(handlers.ADDON_LOADED, nil, "questiedb: stops listening once loaded")
Q.OnReady(onReady)
eq(called, 2, "questiedb: ready now calls at once")

-- Cancel before it loads.
fresh(nil)
addon.loaded, afterCombat = false, {}
Q.OnReady(onReady)
Q.Cancel(onReady)
eq(handlers.ADDON_LOADED, nil, "questiedb: cancel stops the wait")

-- Wrong shape and contract --------------------------------------------------------------------

addon.onDemand, addon.loaded = false, true
fresh(nil)
eq(Q.Status(), "shape", "questiedb: loaded without its global")
fresh(newLib({ contractVersion = 0 }))
eq(Q.Status() == "contract" and Q.Problem() and not Q.IsReady(), true, "questiedb: a contract without ours")
eq(notices[2].shown() and not notices[1].shown(), true, "questiedb: the problem notice shows")
fresh(newLib({ RequireContract = function() error("boom") end }))
eq(Q.Status(), "shape", "questiedb: a contract check that errors")
local broken = newLib()
broken.Npc = { GetAllIds = broken.Npc.GetAllIds }
fresh(broken)
eq(Q.Status(), "shape", "questiedb: a missing GetAll")
eq(Q.Npc(800001), nil, "questiedb: no reads from the wrong shape")
broken = newLib()
broken.Meta.Quest.keys.objectives = nil
fresh(broken)
eq(Q.Problem(), true, "questiedb: a field gone from the schema")
broken = newLib()
broken.Meta.Item = nil
broken.Meta.ItemMeta = { itemKeys = { } }
fresh(broken)
eq(Q.Status(), "shape", "questiedb: the documented Meta spelling, missing a field")
broken.Meta.ItemMeta.itemKeys = newLib().Meta.Item.keys
fresh(broken)
eq(Q.Status(), "ready", "questiedb: the documented Meta spelling")

-- Reads ---------------------------------------------------------------------------------------

fresh(newLib())
eq(Q.Status() == "ready" and Q.IsReady() and not Q.Problem(), true, "questiedb: ready")
local works = {}
Q.Require(works)
eq(works.locked == nil and works:Problem() == false, true, "questiedb: a module that needs it works with it")

-- Turned off in Compatible Addons: installed, and nothing is read from it. A problem with a notice
-- on the modules that need it, never a lock, since the player turns it back on live.
local realModules, realPartOn = ns.modules, ns.PartOn
ns.modules = { CompatibleAddons = { db = { enabled = true, questieDB = false } } }
ns.PartOn = function(module, key)
    return module.db[key]
end
ns.OtherAddons.Ready()
Q.Reset()
eq(Q.Status(), "unused", "questiedb: turned off in Compatible Addons")
eq(Q.IsReady() or Q.IsAvailable(), false, "questiedb: unused isn't ready or available")
eq(Q.Quest(900001), nil, "questiedb: unused reads no quest")
eq(Q.Unused() and works:Problem(), true, "questiedb: unused is a problem for a module that needs it")
eq(works.locked, nil, "questiedb: unused never locks a module")
local unusedNotices = Q.Notices()
eq(unusedNotices[3].shown() and unusedNotices[3].goTo.module == "CompatibleAddons"
    and unusedNotices[3].goTo.key == "questieDB", true, "questiedb: the unused notice goes to its part")
ns.modules.CompatibleAddons.db.questieDB = true
Q.Reset()
eq(Q.Status() == "ready" and not works:Problem(), true, "questiedb: turned back on, it's read again")
-- The whole module off reads the same as its part off.
ns.modules.CompatibleAddons.db.enabled = false
Q.Reset()
eq(Q.Status(), "unused", "questiedb: Compatible Addons off is unused too")
ns.modules, ns.PartOn = realModules, realPartOn
ns.OtherAddons.Reset()
Q.Reset()
eq(notices[1].shown() or notices[2].shown(), false, "questiedb: no notices while ready")
same(Q.Info(), { status = "ready", version = "9.9.9", contract = 4, minContract = 1, readMode = "baked" },
    "questiedb: info")

local quest = Q.Quest(900001)
same(quest, {
    id = 900001, name = "Test Errand", level = 12, requiredLevel = 8, classes = 8,
    areaID = 10, uiMapID = 1411,
    starters = { npcs = { 800001 }, objects = {}, items = { 700002 } },
    finishers = { npcs = { 800001 }, objects = { 600001 } },
    objectives = {
        { kind = "npc", id = 800002, text = "Grumblers slain" },
        { kind = "object", id = 600001 },
        { kind = "item", id = 700001, text = "Shiny Bits" },
        { kind = "reputation", id = 55, value = 3000 },
        { kind = "killCredit", id = 800002, ids = { 800003, 800004 }, text = "Grumbler routed" },
        { kind = "spell", id = 12345, text = "Cast it" },
    },
    extras = {
        { text = "Use the cage on it.", spawns = {}, instances = {}, npcs = { 800001 },
            objects = { 600001 }, items = {} },
        { spawns = { { uiMapID = 1411, x = 0.2, y = 0.3, areaID = 10 } }, instances = { 20 },
            npcs = {}, objects = {}, items = {} },
    },
    objectivesText = { "Bring the bits." },
    prerequisites = { all = { 900000 }, any = {} },
    next = 900002, children = { 900002 }, exclusiveTo = {}, requiredSkill = { id = 186, value = 50 },
    flags = 4160, specialFlags = 0, repeatable = true, raid = true,
    minRep = { id = 55, value = 3000 },
}, "questiedb: a quest in our shape")
local sorted = Q.Quest(900002)
eq(sorted.sortID == 61 and sorted.areaID == nil and sorted.maxLevel == 20, true, "questiedb: a quest under a category")
same(sorted.prerequisites.any, { 900001 }, "questiedb: any one prerequisite, without 0")
eq(sorted.parent == 900001 and #sorted.children == 0, true, "questiedb: a quest's parent, and no children")
same(sorted.extras, {}, "questiedb: no extra objectives")
eq(sorted.tag == 81 and quest.tag == nil, true, "questiedb: the client's tag, nil while it hasn't said")

same(Q.QuestsUnlockedBy(900001), { 900002 }, "questiedb: the quests a quest unlocks, once though in both lists")
same(Q.QuestsUnlockedBy(900000), { 900001 }, "questiedb: a quest that only others name")
same(Q.QuestsLeadingTo(900002), { 900001 }, "questiedb: the quests that lead to one")
same(Q.QuestsLeadingTo(900001), {}, "questiedb: none lead to it")
same(Q.QuestsUnlockedBy("900001"), {}, "questiedb: links of a quest ID that isn't a number")
local unlocked = Q.QuestsUnlockedBy(900001)
unlocked[1] = 1
same(Q.QuestsUnlockedBy(900001), { 900002 }, "questiedb: links are our own copies")
local scaling = Q.Quest(900003)
eq(scaling.level == nil and scaling.requiredLevel == 20, true, "questiedb: a level of -1 (scales) is no level")
eq(Q.Quest(1), nil, "questiedb: an unknown quest")
eq(Q.Quest("900001"), nil, "questiedb: a quest ID that isn't a number")

local npc = Q.Npc(800001)
table.sort(npc.spawns, function(a, b) return a.x > b.x end)
same(npc, {
    id = 800001, name = "Testy McTest", subName = "Errand Giver", minLevel = 10, maxLevel = 12,
    rank = 1, flags = 2, friendlyTo = "AH", areaID = 10, uiMapID = 1411,
    spawns = {
        { uiMapID = 1411, x = 0.5, y = 0.25, areaID = 10 },
        { uiMapID = 1411, x = 0.1, y = 0.9, areaID = 10, phase = 7 },
    },
    instances = { 20 },
    questStarts = { 900001 }, questEnds = { 900001 },
}, "questiedb: an NPC, spawns 0-1 on a uiMapID, the override's 0 left out")

same(Q.Item(700001), {
    id = 700001, name = "Shiny Bits", level = 5, class = 12, subClass = 0,
    npcDrops = { 800002, 800003 }, objectDrops = { 600001 }, containers = {}, vendors = { 800001 },
    questRewards = {}, relatedQuests = { 900001 },
}, "questiedb: an item")

same(Q.Object(600001), {
    id = 600001, name = "Test Crate", areaID = 10, uiMapID = 1411,
    spawns = { { uiMapID = 1411, x = 0.4, y = 0.6, areaID = 10 } }, instances = {},
    questStarts = {}, questEnds = { 900001 },
}, "questiedb: an object")

-- Where an item comes from: the usable vendors first, then by name.
local function names(list)
    local out = {}
    for i, entry in ipairs(list) do
        out[i] = entry.name
    end
    return out
end
local sources = Q.ItemSources(700006, "A")
same(names(sources.vendors), { "Ally Seller", "Deep Seller", "Far Seller", "Hordey Seller" },
    "questiedb: an item's vendors, the player's side and no side first")
eq(sources.vendors[1].usable and sources.vendors[2].usable and not sources.vendors[4].usable, true,
    "questiedb: a vendor of the other side isn't usable")
same(sources.drops, { { id = 800001, name = "Testy McTest" } }, "questiedb: the named droppers")
eq(sources.dropCount, 3, "questiedb: every dropper counted, named or not")
same(sources.objects, { { id = 600001, name = "Test Crate" } }, "questiedb: what holds it")
eq(sources.objectCount, 1, "questiedb: the objects counted")
same(sources.containers, { { id = 700001, name = "Shiny Bits" } }, "questiedb: what it comes in")
same(sources.quests, { { id = 900002, name = "Sorted Errand" } }, "questiedb: the quests that give it")
eq(names(Q.ItemSources(700006, "H").vendors)[1], "Deep Seller", "questiedb: the other side's vendors first")
eq(#Q.ItemSources(700006).vendors, 4, "questiedb: no side, every vendor usable")
eq(Q.ItemSources(123), nil, "questiedb: an item it doesn't know")

-- In the order to show: on the player's map nearest first, the rest by name, the other side last.
local vendors = Q.SortVendors(Q.ItemSources(700006, "H").vendors, 1411, 0.5, 0.25)
same(names(vendors), { "Hordey Seller", "Deep Seller", "Ally Seller", "Far Seller" },
    "questiedb: vendors on the player's map first, then by name, then the other side")
eq(vendors[1].here and vendors[1].spot.x == 0.52 and not vendors[2].here and vendors[2].spot == nil, true,
    "questiedb: a vendor's spot is its spawn here, none inside a dungeon")
eq(vendors[4].spot.uiMapID, 1581, "questiedb: a vendor elsewhere has its first spawn")
vendors = Q.SortVendors(Q.ItemSources(700006, "A").vendors, 1411, 0.95, 0.95)
same(names(vendors), { "Ally Seller", "Deep Seller", "Far Seller", "Hordey Seller" },
    "questiedb: the usable first even when another is nearer")
vendors = Q.SortVendors(Q.ItemSources(700006, "A").vendors, 1411, 0.5, 0.25)
eq(vendors[1].name == "Ally Seller" and vendors[1].here, true, "questiedb: the only usable one here leads")
vendors = Q.SortVendors({ { id = 2, name = "B", usable = true, spawns = { { uiMapID = 5, x = 0.9, y = 0.5 } } },
    { id = 1, name = "A", usable = true, spawns = { { uiMapID = 5, x = 0.1, y = 0.5 } } } }, 5, 0.6, 0.5, 100, 400)
eq(vendors[1].name, "B", "questiedb: nearest by yards")
vendors = Q.SortVendors(Q.ItemSources(700006, "A").vendors)
eq(vendors[1].name == "Ally Seller" and vendors[1].spot ~= nil, true, "questiedb: without a place, spots only")

-- Copies, not theirs: changing what we got doesn't change the next read.
quest.starters.npcs[1] = 1
eq(Q.Quest(900001).starters.npcs[1], 800001, "questiedb: reads are our own copies")

eq(Q.UiMapID(20), 1581, "questiedb: an area's map")
eq(Q.UiMapID(30), nil, "questiedb: an override of 0 is no map")
eq(Q.UiMapID(99), nil, "questiedb: an unknown area")

same(Q.Ids("Quest"), { 900001, 900002, 900003 }, "questiedb: every quest ID")
same(Q.Ids("Spell"), {}, "questiedb: an unknown kind")
same(Q.IdsByName("Object", "Test Crate"), { 600001 }, "questiedb: IDs by name")
same(Q.IdsByName("Object", "Nothing"), {}, "questiedb: no IDs by name")

eq(Q.NpcFlag("QUEST_GIVER"), 2, "questiedb: an NPC flag's bit")
eq(Q.NpcFlag("NONE"), nil, "questiedb: no bit for NONE")
eq(Q.NpcFlag("INNKEEPER"), nil, "questiedb: a flag it doesn't have")
eq(Q.NpcFlags(800001), 2, "questiedb: an NPC's flags alone")
eq(Q.NpcFlags(1), 0, "questiedb: no flags for an unknown NPC")
eq(Q.HasFlag(2 + 16, 16) and Q.HasFlag(2 + 16, 2) and not Q.HasFlag(2, 16), true, "questiedb: a flag in a mask")
eq(Q.HasFlag(2 ^ 33 + 16, 2 ^ 33), true, "questiedb: a flag past 32 bits")
eq(Q.HasFlag(16, nil), false, "questiedb: no flag is never set")
eq(Q.English("Npc", 800001, "subName"), "Errand Trainer", "questiedb: a field's English")
eq(Q.English("Npc", 800001, "minLevel"), nil, "questiedb: English is text only")
eq(Q.English("Npc", 1, "name"), nil, "questiedb: no English for an unknown NPC")
eq(Q.English("Spell", 1, "name"), nil, "questiedb: no English for an unknown kind")

same(Q.DropRates(700001), { [800002] = 25.5, [800003] = 3 }, "questiedb: Wowhead's drop rates first")
same(Q.DropRates(700009), { [800001] = 1 }, "questiedb: CMaNGOS's for an item Wowhead's lack")
eq(Q.DropRates(1), nil, "questiedb: no drop rates")

eq(Q.QuestXP(900001), 1650, "questiedb: a quest's experience")
eq(Q.QuestXP(900001, 25), 1650, "questiedb: all of it up to five levels over the quest")
eq(Q.QuestXP(900001, 26), 1300, "questiedb: 80 percent six levels over, rounded to 50")
eq(Q.QuestXP(900001, 29), 330, "questiedb: 20 percent nine levels over, rounded to 10")
eq(Q.QuestXP(900001, 40), 170, "questiedb: a tenth from ten levels over")
eq(Q.QuestXP(900002), nil, "questiedb: none for a quest that gives none")
eq(Q.QuestXP(1), nil, "questiedb: no experience for an unknown quest")

same(Q.QuestDrops(900001), {
    { itemID = 700001, name = "Shiny Bits", index = 1, npcs = { [800002] = true, [800003] = true } },
}, "questiedb: the creatures that drop a quest's items")
same(Q.QuestDrops(900002), {}, "questiedb: a quest with no item to drop")
eq(Q.QuestDrops(1), nil, "questiedb: no drops for an unknown quest")

-- Items and their quests, from the quests' side, a few quests at a time.
eq(Q.ItemQuests(700001), nil, "questiedb: no item quests before the index")
eq(Q.IndexItemQuests(2), false, "questiedb: the index isn't whole after two of three quests")
eq(Q.ItemQuests(700001), nil, "questiedb: no item quests while the index is built")
eq(Q.IndexItemQuests(2), true, "questiedb: the index is whole")
eq(Q.IndexItemQuests(2), true, "questiedb: a whole index stays whole")
same(Q.ItemQuests(700001), { { id = 900001, kind = "objective" } },
    "questiedb: an item a quest asks for, once though the item names it too")
same(Q.ItemQuests(700002), { { id = 900001, kind = "starts" } }, "questiedb: an item that starts a quest")
same(Q.ItemQuests(700004), { { id = 900002, kind = "given" } }, "questiedb: an item a quest's giver hands over")
same(Q.ItemQuests(700003), { { id = 900002, kind = "used" } }, "questiedb: an item a quest needs but doesn't count")
same(Q.ItemQuests(700005), { { id = 900002, kind = "related" }, { id = 900003, kind = "starts" } },
    "questiedb: quests only the item names, ascending")
same(Q.ItemQuests(1), {}, "questiedb: an item tied to no quest")
eq(Q.ItemQuests("700001"), nil, "questiedb: an item ID that isn't a number")
local tied = Q.ItemQuests(700001)
tied[1].id = 1
eq(Q.ItemQuests(700001)[1].id, 900001, "questiedb: item quests are our own copies")

-- Race and class masks.
eq(Q.HasRace(nil, 2) and Q.HasClass(nil, 1), true, "questiedb: no mask lets anyone")
eq(Q.HasRace(2, 2) and not Q.HasRace(1, 2), true, "questiedb: a Classic race by its own bit")
eq(Q.HasRace(2 ^ 33, 96) and not Q.HasRace(2 ^ 32, 96), true, "questiedb: a Horde Skyborne by bit 34")
eq(Q.HasRace(2 + 16 + 32 + 128, 96), false, "questiedb: every Classic Horde race isn't a Skyborne")
eq(Q.HasRace(1, 99), true, "questiedb: a race the masks have no bit for")
eq(Q.HasClass(8, 4) and not Q.HasClass(8, 1), true, "questiedb: a class by its bit")

-- A change on their side: errors become nil, and a support table that isn't Lua is no table.
local erring = newLib()
erring.Quest.GetAll = function() error("changed") end
erring.Support = { Get = function() return { private = { areaIdToUiMapId = "this isn't lua" } } end }
fresh(erring)
eq(Q.Quest(900001), nil, "questiedb: an erroring read is nil")
eq(Q.UiMapID(10), nil, "questiedb: a zone table that won't load")
eq(Q.DropRates(700001), nil, "questiedb: no drop table")

-- Support text runs with no globals, so it can only build a table.
local sneaky = newLib()
sneaky.Support = { Get = function(name)
    if name == "ZoneDB" then
        return { private = { areaIdToUiMapId = "C_AddOns = nil return { [10] = 5 }" } }
    end
end }
fresh(sneaky)
eq(Q.UiMapID(10) == 5 and C_AddOns ~= nil, true, "questiedb: support text can't touch our globals")
