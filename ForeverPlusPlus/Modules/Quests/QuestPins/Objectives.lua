-- Quest Objective Areas, a part of Quest Pins: dots on the world map where the quests in the log
-- have the player go, from the QuestieDB addon's data (Lib/QuestieDB.lua's QuestSpots): the
-- creatures to kill, the objects to use and places to go, and what drops the items a quest asks
-- for. One dot for each group of spawns close together (Lib/MapPins.lua's Spread), in each
-- quest's own color or one color for all, with the quest and its objective in the tooltip.
-- Objectives the quest log says are finished are left out, and so is a quest ready to hand in,
-- whose turn-in Turn-In Pins marks. Show For keeps them to the tracked quests or the selected one,
-- and Show on Minimap draws them there too. Blizzard's own map draws a quest's areas only for the
-- few quests the client has map data for (docs/forever-api.md), so this is where a Classic quest's
-- are.
--
-- The dots of a map are made the first time it's drawn after anything that decides them changed
-- (the log, the watch list, the selected quest, an option), and kept until the next change: a
-- quest's spots are read once (Lib/QuestieDB.lua keeps them), and grouping them is the only work.
local _, ns = ...

local ipairs, format, concat, tostring = ipairs, string.format, table.concat, tostring
local max, cos, sin = math.max, math.cos, math.sin
local UnitLevel = UnitLevel

local L = ns.L
local QuestieDB, MapPins, MapTooltip, WorldMap, Colors = ns.QuestieDB, ns.MapPins, ns.MapTooltip,
    ns.WorldMap, ns.Colors

local parent = ns.modules.QuestPins
local internal = parent.internal

local module = parent:NewPart({
    key = "objectiveAreas", name = L.QUESTPINS_AREAS, description = L.QUESTPINS_AREAS_DESC,
    section = L.QUESTPINS_AREAS, added = "2.0.0",
}, {
    objectiveAreas = false,
    areasQuests = "all", -- "all" the log's quests, the "tracked" ones, or the "selected" one
    areasKills = true, -- creatures to kill, and those a quest's item is used on
    areasObjects = true, -- objects to use, and places to go
    areasDrops = true, -- creatures and objects that drop the items a quest asks for
    areasWorldMap = false, -- on continent maps too
    areasMinimap = false,
    areasMinimapOwnSize = false, -- the minimap's dots sized by areasMinimapSize, not areasSize
    areasMinimapSize = 100, -- percent of MINIMAP_PIXELS
    areasSize = 100, -- percent of DOT_PIXELS
    areasAlpha = 80, -- percent
    areasColor = "quest", -- "quest" (each quest its own), one of COLORS, or "#rrggbb"
    areasGroup = "medium", -- how far apart spawns share a dot (SPACING), or "off" for a dot each
    areasLimit = 10, -- the most dots one objective gets on a map
})

-- Each quest's color while Dot Colors is Each Quest, by its place in the log: bright enough to
-- read on the map's parchment and apart from each other.
local PALETTE = {
    { 1, 0.82, 0 }, { 0.3, 0.65, 1 }, { 1, 0.35, 0.3 }, { 0.35, 0.9, 0.35 },
    { 0.8, 0.45, 1 }, { 1, 0.55, 0.15 }, { 0.2, 0.9, 0.9 }, { 1, 0.45, 0.75 },
}
-- Dot Colors' choices (ns.Colors.Option).
local COLORS = {
    { "quest", L.QUESTPINS_AREAS_COLOR_QUEST, rule = { PALETTE[1], PALETTE[2], PALETTE[3] } },
    { "gold", L.QUESTPINS_AREAS_COLOR_GOLD, 1, 0.82, 0 },
    { "red", L.QUESTPINS_AREAS_COLOR_RED, 1, 0.35, 0.3 },
    { "blue", L.QUESTPINS_AREAS_COLOR_BLUE, 0.3, 0.65, 1 },
    { "green", L.QUESTPINS_AREAS_COLOR_GREEN, 0.35, 0.9, 0.35 },
    { "purple", L.QUESTPINS_AREAS_COLOR_PURPLE, 0.8, 0.45, 1 },
}
local ICONS = L.SECTION_ICONS

module:AddOptions({
    {
        key = "areasQuests", name = L.QUESTPINS_AREAS_QUESTS, description = L.QUESTPINS_AREAS_QUESTS_DESC,
        choices = {
            { "all", L.QUESTPINS_AREAS_QUESTS_ALL },
            { "tracked", L.QUESTPINS_AREAS_QUESTS_TRACKED },
            { "selected", L.QUESTPINS_AREAS_QUESTS_SELECTED },
        },
    },
    { key = "areasKills", name = L.QUESTPINS_AREAS_KILLS, description = L.QUESTPINS_AREAS_KILLS_DESC },
    { key = "areasObjects", name = L.QUESTPINS_AREAS_OBJECTS, description = L.QUESTPINS_AREAS_OBJECTS_DESC },
    { key = "areasDrops", name = L.QUESTPINS_AREAS_DROPS, description = L.QUESTPINS_AREAS_DROPS_DESC },
    MapPins.ContinentOption("areasWorldMap", { description = L.QUESTPINS_AREAS_CONTINENTS_DESC }),
    { key = "areasMinimap", name = L.MAPPINS_MINIMAP, description = L.QUESTPINS_AREAS_MINIMAP_DESC },
    { key = "areasMinimapOwnSize", name = L.QUESTPINS_AREAS_MINIMAP_SIZE,
        description = L.QUESTPINS_AREAS_MINIMAP_SIZE_DESC, requires = "areasMinimap",
        slider = "areasMinimapSize", added = "2.0.0" },
    ns.Frames.ScaleOption("areasMinimapSize", { name = L.MAPPINS_SIZE,
        description = L.QUESTPINS_AREAS_MINIMAP_SIZE_SLIDER_DESC, requires = "areasMinimapOwnSize",
        added = "2.0.0" }),
    MapPins.SizeOption("areasSize", { description = L.QUESTPINS_AREAS_SIZE_DESC, section = ICONS }),
    MapPins.OpacityOption("areasAlpha", { description = L.QUESTPINS_AREAS_ALPHA_DESC, section = ICONS }),
    Colors.Option("areasColor", COLORS, {
        name = L.QUESTPINS_AREAS_COLOR, description = L.QUESTPINS_AREAS_COLOR_DESC, section = ICONS,
    }),
    {
        key = "areasGroup", name = L.QUESTPINS_AREAS_GROUP, description = L.QUESTPINS_AREAS_GROUP_DESC,
        choices = {
            { "small", L.QUESTPINS_AREAS_GROUP_SMALL },
            { "medium", L.QUESTPINS_AREAS_GROUP_MEDIUM },
            { "large", L.QUESTPINS_AREAS_GROUP_LARGE },
            { "off", L.QUESTPINS_AREAS_GROUP_OFF },
        },
        section = ICONS,
    },
    { key = "areasLimit", name = L.QUESTPINS_AREAS_LIMIT, description = L.QUESTPINS_AREAS_LIMIT_DESC,
        requires = "areasGroup", min = 1, max = 30, step = 1, format = "%d", section = ICONS },
})

local DOT_PIXELS = 14 -- a dot's size on the map at 100%
local MINIMAP_PIXELS = 8 -- and on the minimap
-- Spacing is in pixels of a map's own art (a Classic zone's is 1002 by 668), whatever size the map
-- is shown at, so a map's dots are the same on the world map, the minimap, and the sample.
local ART_WIDTH, ART_HEIGHT = 1002, 668
local SPACING = { small = 16, medium = 32, large = 64 }
-- The game's round party dot, which takes a tint (Unverified on Forever: docs/forever-api.md).
-- Without either atlas, a round white square is tinted instead.
local DOT_ATLAS = ns.Frames.FirstAtlas("PlayerPartyBlip", "WhiteCircle-RaidBlips")
local DOT_TEXTURE = "Interface\\Buttons\\WHITE8X8"

-- The quests shown -----------------------------------------------------------------------------------

local quests -- { id, color, done, log } for each quest shown, in the log's order; nil when stale
local dotsByMap = {} -- map ID -> its dots, made the first time it's drawn after a change

-- The quests the tracker shows, quest ID -> true.
local function tracked()
    local log = C_QuestLog
    local set = {}
    local count = log.GetNumQuestWatches and log.GetNumQuestWatches() or 0
    for i = 1, ns.IsNumber(count) and count or 0 do
        local id = log.GetQuestIDForQuestWatchIndex and log.GetQuestIDForQuestWatchIndex(i)
        if ns.IsNumber(id) then
            set[id] = true
        end
    end
    return set
end

-- The log's quests that Show For picks, each with its color by its place in the log, the
-- objectives the log says are done, and the log's own objective lines matched to QuestieDB's.
-- Ready quests are left out: their turn-in is the place to go.
local function readQuests()
    local list = {}
    local log = C_QuestLog
    if not (log and log.GetNumQuestLogEntries and log.GetInfo) then
        return list
    end
    local which = module.db.areasQuests
    local only = which == "selected" and ns.Quests.Selected() or nil
    if which == "selected" and not only then
        return list
    end
    local watched = which == "tracked" and tracked() or nil
    local place = 0
    for index = 1, (log.GetNumQuestLogEntries()) do
        local info = log.GetInfo(index)
        local id = info and not info.isHeader and not info.isHidden and info.questID or 0
        if ns.IsNumber(id) and id > 0 then
            place = place + 1
            if (not only or id == only) and (not watched or watched[id]) and not ns.Quests.IsReady(id) then
                list[#list + 1] = { id = id, color = PALETTE[(place - 1) % #PALETTE + 1],
                    done = QuestieDB.FinishedObjectives(id), log = QuestieDB.LogObjectives(id) }
            end
        end
    end
    return list
end

-- Whether a spot's kind is shown: an extra objective's creature as a creature, its object or its
-- own place as an object.
local function shown(spot, db)
    local kind = spot.kind
    if kind == "kill" or (kind == "extra" and spot.source == "npc") then
        return db.areasKills
    elseif kind == "drop" then
        return db.areasDrops
    end
    return db.areasObjects
end

-- A map's dots: for each quest, each objective's spots on the map and the zones under it (moved
-- onto it), grouped as Group Spawns says. Each dot is { x, y, quest, spot, points }, `spot` the
-- spawn it stands at on its own zone's map, `points` every spawn it stands for.
local function dotsOn(mapID)
    local dots = dotsByMap[mapID]
    if dots then
        return dots
    end
    dots = {}
    dotsByMap[mapID] = dots
    if not QuestieDB.IsReady() then
        return dots
    end
    local db = module.db
    quests = quests or readQuests()
    local zones = internal.MapsFor(mapID)
    local spacing = SPACING[db.areasGroup]
    for _, quest in ipairs(quests) do
        local groups, order = {}, {}
        for _, zone in ipairs(zones) do
            for _, spot in ipairs(QuestieDB.QuestSpots(quest.id, zone) or {}) do
                if shown(spot, db) and not (spot.objective and quest.done[spot.objective]) then
                    local x, y = spot.x, spot.y
                    if zone ~= mapID then
                        x, y = MapPins.Translate(zone, mapID, x, y)
                    end
                    if x then
                        local key = spot.objective or -spot.extra
                        local group = groups[key]
                        if not group then
                            group = {}
                            groups[key] = group
                            order[#order + 1] = key
                        end
                        group[#group + 1] = { x = x, y = y, spot = spot }
                    end
                end
            end
        end
        for _, key in ipairs(order) do
            for _, group in ipairs(MapPins.Spread(groups[key], ART_WIDTH, ART_HEIGHT, spacing,
                spacing and db.areasLimit or nil)) do
                dots[#dots + 1] = { x = group.x, y = group.y, quest = quest, spot = group.point.spot,
                    points = group.points }
            end
        end
    end
    return dots
end

-- Art and tooltip --------------------------------------------------------------------------------

local function colorOf(quest)
    local value = module.db.areasColor
    if value ~= "quest" then
        local r, g, b = Colors.Read(COLORS, value)
        if r then
            return { r, g, b }
        end
    end
    return quest.color
end

-- A dot's art in `info`, as Lib/MapPins takes it, at `pixels` for 100% of `percent` (Icon Size's
-- unless given).
local function dotArt(info, color, pixels, percent)
    local db = module.db
    if DOT_ATLAS then
        info.atlas, info.texture, info.round = DOT_ATLAS, nil, nil
    else
        info.atlas, info.texture, info.round = nil, DOT_TEXTURE, true
    end
    info.size, info.color, info.alpha = pixels * (percent or db.areasSize) / 100, color, db.areasAlpha / 100
    return info
end

-- The minimap's dots' size in percent: Minimap Dot Size's own, or Icon Size's while that's off,
-- so a small Icon Size for the world map needn't leave them too small to see there.
local function minimapPercent()
    local db = module.db
    return db.areasMinimapOwnSize and db.areasMinimapSize or db.areasSize
end

-- What kind of place a dot is, at the right of its tooltip's title: the checkbox that shows it.
local function kindName(spot)
    if spot.kind == "drop" then
        return L.QUESTPINS_AREAS_DROPS
    elseif spot.kind == "kill" or spot.source == "npc" then
        return L.QUESTPINS_AREAS_KILLS
    end
    return L.QUESTPINS_AREAS_OBJECTS
end

-- A quest's title as Quest Pins writes one: its level, in the color of how hard it is. Kept with
-- the quest until the next change.
local function questTitle(quest)
    if not quest.title then
        local record = QuestieDB.Quest(quest.id)
        local level = ns.Quests.DifficultyLevel(quest.id, record and record.level)
        quest.title = { internal.Titled(ns.Quests.Title(quest.id, record and record.name or tostring(quest.id)),
            level, quest.id) }
    end
    return quest.title
end

-- The names of what a dot stands for, each once, in the order found.
local function namesOf(points)
    local names, seen = {}, {}
    for _, point in ipairs(points) do
        local name = point.spot.source and point.spot.name
        if name and not seen[name] then
            seen[name] = true
            names[#names + 1] = name
        end
    end
    return names
end

-- The tooltip under the quest's title: the objective as the quest log words it, with how far along
-- it is (QuestieDB's words while the log's can't be matched), who or what it's at, and how many
-- spawns the dot stands for.
local function dotLines(info)
    local dot = info.dot
    local spot = dot.spot
    local lines = {}
    local entry = spot.objective and dot.quest.log and dot.quest.log[spot.objective]
    local text = entry and ns.IsText(entry.text, true) and entry.text or nil
    if not text then
        if spot.kind == "drop" then
            text = spot.itemName
        elseif spot.kind == "extra" then
            text = spot.text
        else
            text = spot.name
        end
    end
    if text then
        lines[#lines + 1] = MapTooltip.Detail(text)
    end
    local names = namesOf(dot.points)
    if #names > 0 then
        local list = concat(names, ", ")
        if spot.kind == "drop" then
            lines[#lines + 1] = MapTooltip.Pair(L.QUESTPINS_AREAS_DROPPED_BY, list)
        elseif not (text and #names == 1 and text:find(names[1], 1, true)) then
            lines[#lines + 1] = MapTooltip.Detail(list)
        end
    end
    if #dot.points > 1 then
        lines[#lines + 1] = MapTooltip.Note(format(ns.Text.Plural(L.QUESTPINS_AREAS_SPAWNS, #dot.points),
            #dot.points))
    end
    return lines
end

-- Ctrl+click puts Blizzard's map pin on the spawn the dot stands at, named for it.
local function ctrlClick(pin)
    local dot = pin.info and pin.info.dot
    if not dot then
        return
    end
    local spot = dot.spot
    local ok, why = WorldMap.SetWaypoint(spot.uiMapID, spot.x, spot.y, spot.name or spot.text)
    if not ok then
        ns.Print(why == "map" and L.QUESTPINS_NO_PIN_HERE or L.QUESTPINS_NO_PINS)
    end
end

local function fill(mapID, add)
    local db = module.db
    if not (module.enabled and QuestieDB.IsReady() and internal.DrawsOn(mapID, db.areasWorldMap)) then
        return
    end
    for _, dot in ipairs(dotsOn(mapID)) do
        add(dot.x, dot.y, dotArt({
            title = questTitle(dot.quest), kind = kindName(dot.spot), lines = dotLines,
            ctrlClick = ctrlClick, dot = dot, below = true,
        }, colorOf(dot.quest), DOT_PIXELS))
    end
end

local layer = MapPins.New(fill)

-- The minimap ------------------------------------------------------------------------------------
-- The same dots on the player's map, smaller, taking no mouse, under the game's own marks.

local art = {}

local minimap = ns.MinimapPins.NewLayer(module, {
    level = 1,
    levels = 1,
    find = function(v, add)
        for _, dot in ipairs(dotsOn(v.mapID)) do
            add(dot, dot.x, dot.y)
        end
    end,
    size = function()
        return MINIMAP_PIXELS * minimapPercent() / 100
    end,
    style = function(pin, dot, _, size)
        dotArt(art, colorOf(dot.quest), MINIMAP_PIXELS, minimapPercent())
        MapPins.SetArt(pin, art)
        pin:SetSize(size, size)
    end,
})

-- The world map's filter menu: a checkbox of its own after the ? pins', the same switch as this
-- part's, with its kinds in a submenu (Map.lua's entry calls it).
local MENU_KINDS = {
    { key = "areasKills", name = L.QUESTPINS_AREAS_KILLS },
    { key = "areasObjects", name = L.QUESTPINS_AREAS_OBJECTS },
    { key = "areasDrops", name = L.QUESTPINS_AREAS_DROPS },
}
for _, kind in ipairs(MENU_KINDS) do
    kind.get = function()
        return module.db[kind.key]
    end
    kind.set = function(on)
        ns.SetOption(module.name, kind.key, on)
    end
end

function internal.FilterAreas(root)
    WorldMap.FilterLayer(root, L.QUESTPINS_AREAS, function()
        return ns.PartOn(parent, module.key)
    end, function(on)
        ns.SetOption(module.name, module.key, on)
    end, MENU_KINDS)
end

-- The page's sample -----------------------------------------------------------------------------
-- Made-up objectives about Elwynn Forest, the sample map's zone, drawn by the same grouping and art:
-- the wolves of the tracker sample's first quest and the pelts they drop, its second quest's crates,
-- and its fourth quest's kobolds. Show For Selected Quest keeps to the first.
-- `quest` is the made-up quest's place in the log, for its color.
local SAMPLE = {
    { quest = 1, title = L.PREVIEW_QUEST_1, level = 0, kind = "kill", text = L.PREVIEW_QUEST_1_A, have = 3,
        need = 8, at = { 0.33, 0.62 }, spread = 0.07 },
    { quest = 1, title = L.PREVIEW_QUEST_1, level = 0, kind = "drop", text = L.PREVIEW_QUEST_1_B, have = 2,
        need = 5, at = { 0.33, 0.62 }, spread = 0.07 },
    { quest = 2, title = L.PREVIEW_QUEST_2, level = 1, kind = "object", text = L.PREVIEW_QUEST_2_A, have = 1,
        need = 4, at = { 0.72, 0.4 }, spread = 0.05 },
    { quest = 3, title = L.PREVIEW_QUEST_4, level = 3, kind = "kill", text = L.PREVIEW_QUEST_4_A, have = 6,
        need = 10, at = { 0.4, 0.82 }, spread = 0.04 },
}

-- The same made-up spawns each time: a ring of them round each objective's place.
local function sampleSpots(objective)
    local spots = {}
    for i = 1, 24 do
        local turn, reach = i * 2.4, objective.spread * ((i % 6) + 1) / 6
        spots[#spots + 1] = { x = objective.at[1] + reach * cos(turn),
            y = objective.at[2] + reach * sin(turn) * 1.5 }
    end
    return spots
end

local function sampleFill(_, add)
    local db = module.db
    local player = max(UnitLevel("player") or 0, 10)
    local spacing = SPACING[db.areasGroup]
    for _, objective in ipairs(SAMPLE) do
        local kindOn = (objective.kind == "kill" and db.areasKills) or (objective.kind == "drop" and db.areasDrops)
            or (objective.kind == "object" and db.areasObjects)
        if kindOn and (db.areasQuests ~= "selected" or objective.quest == 1) then
            local quest = { color = PALETTE[objective.quest] }
            local level = player + objective.level
            local text = format(objective.text, objective.have, objective.need)
            for _, group in ipairs(MapPins.Spread(sampleSpots(objective), ART_WIDTH, ART_HEIGHT, spacing,
                spacing and db.areasLimit or nil)) do
                local lines = { MapTooltip.Detail(text) }
                if #group.points > 1 then
                    lines[2] = MapTooltip.Note(format(ns.Text.Plural(L.QUESTPINS_AREAS_SPAWNS, #group.points),
                        #group.points))
                end
                add(group.x, group.y, dotArt({
                    title = { internal.Titled(objective.title, level) },
                    kind = objective.kind == "drop" and L.QUESTPINS_AREAS_DROPS
                        or objective.kind == "kill" and L.QUESTPINS_AREAS_KILLS or L.QUESTPINS_AREAS_OBJECTS,
                    lines = lines, below = true,
                }, colorOf(quest), DOT_PIXELS))
            end
        end
    end
end

module.preview = {
    stage = "worldmap",
    situations = {}, -- Shift adds nothing to the sample dots' tooltips
    paint = function(stage, on)
        if on then
            stage.Pins("questObjectiveAreas"):Draw(sampleFill)
        end
    end,
}

-- Starting and stopping ----------------------------------------------------------------------------

-- Anything that decides the dots: make them again where they're drawn.
local function changed()
    quests, dotsByMap = nil, {}
    if not module.enabled then
        return
    end
    layer:Refresh()
    minimap:Set(module.db.areasMinimap)
    minimap:Refresh()
end

local changedSoon = ns.Frames.Coalesce(changed, 0.2, module)

function module:OnEnable()
    for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_WATCH_LIST_CHANGED",
        "SUPER_TRACKING_CHANGED" }) do
        self:On(event, changedSoon)
    end
    layer:Enable()
    changed()
    if not QuestieDB.IsReady() then
        QuestieDB.OnReady(changed)
    end
end

function module:OnDisable()
    QuestieDB.Cancel(changed)
    layer:Disable()
    minimap:Set(false)
    quests, dotsByMap = nil, {}
end

function module:OnOptionChanged()
    changed()
end
