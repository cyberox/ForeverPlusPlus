-- Quest Pins on the world map: a layer of Lib/MapPins.lua with a ! at each place quests the player
-- can take start, on the zone map shown and, on a continent map, the zones below it. Spawns of one
-- giver that lie close together share a pin (up to clusterLimit a giver), and pins on the same
-- spot stack into one that lists every quest. Ctrl+click puts Blizzard's map pin on the pin's
-- nearest spawn, Shift+right-click hides its quests for this character. Holding Shift over a pin
-- adds each quest's details from QuestieDB: its objectives, who takes it back, and what it leads to.
-- A second layer puts a ? where each quest in the log that's ready is handed in (TurnIns.lua).
local _, ns = ...

local type, pairs, ipairs, format, tostring = type, pairs, ipairs, string.format, tostring
local sort = table.sort
local C_Map = C_Map
local GetQuestDifficultyColor, HIGHLIGHT_FONT_COLOR = GetQuestDifficultyColor, HIGHLIGHT_FONT_COLOR
local UnitLevel, GetMaxPlayerLevel, max = UnitLevel, GetMaxPlayerLevel, math.max

local L = ns.L
local QuestieDB = ns.QuestieDB
local MapPins, MapTooltip, WorldMap = ns.MapPins, ns.MapTooltip, ns.WorldMap

local module = ns.modules.QuestPins
local internal = module.internal

local PIN_PIXELS = 24 -- a pin's size on screen at 100%
local CLUSTER_RADIUS = 48 -- pixels of the map's canvas: spawns closer than this share a pin
local SAME_SPOT = 0.002 -- of the map: pins this close stack

-- Pin colors, tinting Blizzard's plain quest ! (it's yellow): the kinds that aren't normal.
local TINT = {
    holiday = { 1, 0.55, 0.85 },
    instance = { 1, 0.32, 0.08 },
    repeatable = { 0.12, 0.72, 1 },
    profession = { 1, 0.65, 0.2 },
}

-- Where the pins' tooltip names what kind they are, at the right of the title.
local KIND_NAME = {
    holiday = L.QUESTPINS_KIND_HOLIDAY,
    instance = L.QUESTPINS_KIND_INSTANCE, class = L.QUESTPINS_KIND_CLASS,
    profession = L.QUESTPINS_KIND_PROFESSION, repeatable = L.QUESTPINS_KIND_REPEATABLE,
    pvp = L.QUESTPINS_KIND_PVP, -- named, but no tint of its own
}

-- Clusters ----------------------------------------------------------------------------------------

local function canvasSize()
    local map = WorldMap.Get()
    local canvas = map and map.GetCanvas and map:GetCanvas()
    local width, height = canvas and canvas:GetWidth(), canvas and canvas:GetHeight()
    if ns.IsNumber(width) and ns.IsNumber(height) and width >= 1 and height >= 1 then
        return width, height
    end
    return 1000, 667
end

-- Points `{ x, y }` (0 to 1 on the shown map) grouped by nearness, into at most `limit` groups:
-- the nearest two groups join until it fits.
local function cluster(points, width, height, limit)
    local groups = {}
    local radius2 = CLUSTER_RADIUS * CLUSTER_RADIUS
    for _, point in ipairs(points) do
        local joined
        for g = #groups, 1, -1 do
            local group = groups[g]
            for _, other in ipairs(group) do
                local dx, dy = (point.x - other.x) * width, (point.y - other.y) * height
                if dx * dx + dy * dy <= radius2 then
                    if joined then
                        for _, moved in ipairs(group) do
                            joined[#joined + 1] = moved
                        end
                        table.remove(groups, g)
                    else
                        group[#group + 1] = point
                        joined = group
                    end
                    break
                end
            end
        end
        if not joined then
            groups[#groups + 1] = { point }
        end
    end
    while #groups > limit do
        local bi, bj, best
        for i = 1, #groups - 1 do
            for j = i + 1, #groups do
                local a, b = groups[i][1], groups[j][1]
                local dx, dy = (a.x - b.x) * width, (a.y - b.y) * height
                local d = dx * dx + dy * dy
                if not best or d < best then
                    bi, bj, best = i, j, d
                end
            end
        end
        for _, moved in ipairs(groups[bj]) do
            groups[bi][#groups[bi] + 1] = moved
        end
        table.remove(groups, bj)
    end
    return groups
end

-- The point of a group nearest a spot.
local function nearest(group, x, y)
    local best, bestD
    for _, point in ipairs(group) do
        local d = (point.x - x) ^ 2 + (point.y - y) ^ 2
        if not bestD or d < bestD then
            best, bestD = point, d
        end
    end
    return best
end

-- The maps whose sources show on a map: itself and everything below it.
local function mapsFor(mapID)
    local maps = { mapID }
    local below = C_Map.GetMapChildrenInfo and C_Map.GetMapChildrenInfo(mapID, nil, true)
    for _, info in ipairs(below or {}) do
        maps[#maps + 1] = info.mapID
    end
    return maps
end

-- Art ---------------------------------------------------------------------------------------------

-- The color and the kind of a pin from its quests: the first kind every quest is of, else a plain
-- pin. Pin Colors can color it by how hard its first quest is instead, or not at all.
local ORDER = { "holiday", "pvp", "instance", "class", "profession", "repeatable" }

local function kindOf(quests)
    for _, kind in ipairs(ORDER) do
        local all = true
        for _, id in ipairs(quests) do
            if internal.Category(id) ~= kind then
                all = false
                break
            end
        end
        if all then
            return kind
        end
    end
    return nil
end

-- The color of a pin of a kind (nil for a plain one) whose first quest is of level `level`.
local function colorOf(kind, level)
    local mode = module.db.color
    if mode == "plain" then
        return nil
    elseif mode == "difficulty" then
        local color = level and GetQuestDifficultyColor(level)
        return color and { color.r, color.g, color.b } or nil
    end
    if kind == "class" then
        local color = ns.Colors.Class("player")
        return color and { color:GetRGB() } or nil
    end
    return kind and TINT[kind] or nil
end

local function look(quests)
    local kind = kindOf(quests)
    return kind, colorOf(kind, internal.Level(quests[1]))
end

-- A ! pin's art in `info`, as Lib/MapPins takes it: in `color` at Icon Size and Opacity. One of
-- only upcoming or low-level quests (`faded`, its first quest's note from internal.Check) is
-- faded, and a low-level one gray, as the game draws a quest too low to matter.
local function pinArt(info, color, faded)
    local db = module.db
    if faded == "low" then
        color = nil
    end
    info.atlas, info.size, info.color = "QuestNormal", PIN_PIXELS * db.size / 100, color
    info.desaturated = color ~= nil or faded == "low"
    info.alpha = (faded and db.fadeAlpha or db.alpha) / 100
    return info
end

-- The minimap's pins (Minimap.lua) look as these do.
internal.PinLook, internal.PinArt = look, pinArt

-- Tooltip -----------------------------------------------------------------------------------------

-- A quest's title with its level, and the color of how hard it is for the player. `id` gives
-- the level's tag (nil for the sample's made-up quests).
local function titled(title, level, id)
    if not level then
        return title, HIGHLIGHT_FONT_COLOR
    end
    return format("%s %s", ns.Quests.LevelTag(id, level), title), GetQuestDifficultyColor(level)
end

local function questTitle(id)
    return titled(internal.Title(id), internal.Level(id), id)
end
internal.Titled = titled

local function questLine(id)
    return { questTitle(id) }
end

local function giverName(info)
    local record = info.giverKind == "npc" and QuestieDB.Npc(info.giverID) or QuestieDB.Object(info.giverID)
    return record and record.name
end

-- The name of who or what a quest is turned in to, from QuestieDB: its first NPC, else its first object.
local function finisherName(quest)
    local npc = quest.finishers.npcs[1]
    local record = npc and QuestieDB.Npc(npc)
    if not record then
        local object = quest.finishers.objects[1]
        record = object and QuestieDB.Object(object)
    end
    return record and record.name
end

-- The experience a quest gives the character at their level (Lib/QuestieDB.lua's estimate), or
-- nil: none known, or a character at the level cap, who gets none.
local function questXP(id)
    local level = UnitLevel("player")
    local cap = GetMaxPlayerLevel and GetMaxPlayerLevel()
    if not ns.IsNumber(level) or (ns.IsNumber(cap) and level >= cap) then
        return nil
    end
    return QuestieDB.QuestXP(id, level)
end

-- The experience of a quest and those it leads to, one after the other: the rest of a chain.
local CHAIN_MOST = 30 -- a chain that loops, or runs longer than any does, stops here
local function chainXP(id)
    local total, seen = 0, {}
    for _ = 1, CHAIN_MOST do
        if not id or seen[id] then
            break
        end
        seen[id] = true
        total = total + (questXP(id) or 0)
        local quest = QuestieDB.Quest(id)
        id = quest and quest.next
    end
    return total > 0 and total or nil
end

-- Quest Details: what one quest asks, in QuestieDB's words (its objectives text, in the player's
-- language), who takes it back, and the quest it leads to.
local function addDetails(lines, id, info)
    local required = info.upcoming[id] == "upcoming" and internal.RequiredLevel(id)
    if required then
        lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_REQUIRES_LEVEL, required))
    end
    local quest = QuestieDB.Quest(id)
    if not quest then
        return
    end
    local db = module.db
    if db.detailObjectives then
        for _, text in ipairs(quest.objectivesText) do
            if type(text) == "string" and text ~= "" then
                lines[#lines + 1] = MapTooltip.Detail(ns.Quests.Text(text))
            end
        end
    end
    local finisher = db.detailTurnIn and finisherName(quest)
    if finisher then
        lines[#lines + 1] = MapTooltip.Pair(L.QUESTPINS_DETAIL_TURN_IN, finisher)
    end
    local xp = db.detailXP and questXP(id)
    if xp then
        lines[#lines + 1] = MapTooltip.Pair(L.QUESTPINS_DETAIL_XP, tostring(ns.Text.Number(xp)))
    end
    if db.detailNext and quest.next then
        -- As a quest's own line: its level, and the color of how hard it is for the player.
        local title, color = questTitle(quest.next)
        lines[#lines + 1] = MapTooltip.Pair(L.QUESTPINS_DETAIL_NEXT, title, color)
        -- And what the quests after this one give together, down the chain.
        local after = db.detailXP and chainXP(quest.next)
        if after then
            lines[#lines + 1] = MapTooltip.Pair(L.QUESTPINS_DETAIL_CHAIN_XP,
                tostring(ns.Text.Number(after)))
        end
    end
end

local function tooltipLines(info)
    local db = module.db
    local lines = {}
    local most = db.tooltipMax
    -- The most quests of one pin that get their details; the rest are a title each.
    local DETAILED = db.detailCount
    -- Shift (or the controller interface, as every map tooltip's extra lines) gives each quest its
    -- details under its title, the pin's own title being the first quest's. Details Without Shift
    -- gives them always.
    if db.tooltipDetails and (db.detailsAlways or ns.Keys.Detail()) then
        for i, id in ipairs(info.quests) do
            if i > most then
                lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_MORE, #info.quests - most))
                break
            end
            if i > 1 then
                -- A gap after each quest's details, and so before the first plain title too.
                if i <= DETAILED + 1 then
                    lines[#lines + 1] = " "
                end
                lines[#lines + 1] = questLine(id)
            end
            if i <= DETAILED then
                addDetails(lines, id, info)
            end
        end
        if #info.quests > 1 then
            lines[#lines + 1] = " "
        end
    else
        for i = 2, #info.quests do
            if i > most then
                lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_MORE, #info.quests - most))
                break
            end
            lines[#lines + 1] = questLine(info.quests[i])
        end
        -- An upcoming quest says the level it waits for.
        for i, id in ipairs(info.quests) do
            local required = i <= most and info.upcoming[id] == "upcoming" and internal.RequiredLevel(id)
            if required then
                lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_REQUIRES_LEVEL, required))
            end
        end
    end
    local name = db.tooltipGiver and giverName(info)
    if name then
        lines[#lines + 1] = MapTooltip.Detail(name)
    end
    if info.count > 1 then
        lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_SPAWNS, info.count))
    end
    if module.db.debug then
        for _, id in ipairs(info.quests) do
            lines[#lines + 1] = MapTooltip.Note(format("quest %d (%s)", id, internal.Category(id)))
        end
        lines[#lines + 1] = MapTooltip.Note(format("%s %s, map %s %.1f, %.1f", tostring(info.giverKind),
            tostring(info.giverID), tostring(info.anchorMap), info.anchorX * 100, info.anchorY * 100))
    end
    return lines
end

-- Shift+right-click hides the pin's quests.
local function shiftClick(pin, button)
    local info = pin.info
    if not info or button ~= "RightButton" then
        return
    end
    local ids = {}
    for i, id in ipairs(info.quests) do
        ids[i] = id
    end
    internal.Hide(ids)
end

-- Ctrl+click puts Blizzard's map pin on the giver, as the game's own Ctrl+click drops one.
local function ctrlClick(pin)
    local info = pin.info
    if not info then
        return
    end
    -- Named after the giver, for what shows the pin (the Waypoint arrow, the Compass Bar).
    local ok, why = WorldMap.SetWaypoint(info.anchorMap, info.anchorX, info.anchorY, giverName(info))
    if not ok then
        ns.Print(why == "map" and L.QUESTPINS_NO_PIN_HERE or L.QUESTPINS_NO_PINS)
    end
end

-- Drawing -----------------------------------------------------------------------------------------

-- Adds to `pins` a source's pins on the shown map: its spawns there (on a zone below it, moved
-- onto it), in groups of nearby ones up to `limit` (nil for one pin), each at the spawn of its
-- group nearest the player.
local function addPins(pins, source, quests, zone, mapID, px, py, width, height, explored, limit)
    local points = {}
    for i = 1, #source.xs do
        local x, y = source.xs[i], source.ys[i]
        -- Asked of the spawn's own zone map, so a continent map hides the same ones.
        if explored and not WorldMap.Explored(zone, x, y) then
            x = nil
        elseif zone ~= mapID then
            x, y = MapPins.Translate(zone, mapID, x, y)
        end
        if x then
            points[#points + 1] = { x = x, y = y, sx = source.xs[i], sy = source.ys[i] }
        end
    end
    if #points == 0 then
        return
    end
    local groups = limit and cluster(points, width, height, limit) or { points }
    for _, group in ipairs(groups) do
        local at = nearest(group, px, py)
        pins[#pins + 1] = { x = at.x, y = at.y, quests = quests, count = #group,
            map = zone, sx = at.sx, sy = at.sy, kind = source.kind, id = source.id }
    end
end

-- Pins on the same spot become one with all their quests.
local function stack(pins)
    local stacked = {}
    for _, pin in ipairs(pins) do
        local into
        for _, other in ipairs(stacked) do
            if (other.x - pin.x) ^ 2 + (other.y - pin.y) ^ 2 < SAME_SPOT ^ 2 then
                into = other
                break
            end
        end
        if into then
            local have = {}
            for _, id in ipairs(into.quests) do
                have[id] = true
            end
            local merged = { unpack(into.quests) }
            for _, id in ipairs(pin.quests) do
                if not have[id] then
                    merged[#merged + 1] = id
                end
            end
            into.quests = merged
        else
            stacked[#stacked + 1] = pin
        end
    end
    return stacked
end

-- Whether a layer draws on a map: a zone's or below, and a continent's when `continents` is on.
-- The world and cosmic maps are too wide for pins.
local function drawsOn(mapID, continents)
    local info = C_Map.GetMapInfo(mapID)
    local types = Enum.UIMapType
    return info ~= nil and info.mapType >= types.Continent and (info.mapType ~= types.Continent or continents)
end

-- Objective Areas (Objectives.lua) draws on the same maps.
internal.DrawsOn, internal.MapsFor = drawsOn, mapsFor

local function fill(mapID, add)
    local db = module.db
    if not (module.enabled and db.pins and internal.ready) then
        return
    end
    if not drawsOn(mapID, db.worldMap) then
        return
    end
    local _, px, py = WorldMap.PlayerPosition(mapID)
    px, py = px or 0.5, py or 0.5
    local width, height = canvasSize()
    local checked = {}
    local upcoming = {} -- quest ID -> "upcoming" (shown ahead of its level) or "low" (far under the player's)
    local pins = {}
    for _, zone in ipairs(mapsFor(mapID)) do
        for _, source in ipairs(internal.byMap[zone] or {}) do
            local quests = {}
            if internal.FriendlyToPlayer(source.friendly) then
                for _, id in ipairs(source.quests) do
                    if checked[id] == nil then
                        local ok, note = internal.Check(id)
                        checked[id] = ok
                        upcoming[id] = ok and note or nil
                    end
                    if checked[id] then
                        quests[#quests + 1] = id
                    end
                end
            end
            if #quests > 0 then
                addPins(pins, source, quests, zone, mapID, px, py, width, height,
                    db.explored, db.clusters and db.clusterLimit or nil)
            end
        end
    end
    for _, pin in ipairs(stack(pins)) do
        -- Quests worth taking now before upcoming and low-level ones, each by ID.
        sort(pin.quests, function(a, b)
            if (upcoming[a] or false) ~= (upcoming[b] or false) then
                return not upcoming[a]
            end
            return a < b
        end)
        local kind, color = look(pin.quests)
        -- A pin of only upcoming or low-level quests is faded; one quest worth taking now makes
        -- it whole.
        add(pin.x, pin.y, pinArt({
            upcoming = upcoming,
            title = questLine(pin.quests[1]), kind = kind and KIND_NAME[kind] or nil,
            lines = tooltipLines, ctrlClick = ctrlClick, shiftClick = shiftClick,
            shiftHint = L.QUESTPINS_HINT_HIDE, quests = pin.quests, count = pin.count,
            anchorMap = pin.map, anchorX = pin.sx, anchorY = pin.sy,
            giverKind = pin.kind, giverID = pin.id,
        }, color, upcoming[pin.quests[1]]))
    end
end

local layer = MapPins.New(fill)

-- Turn-ins ----------------------------------------------------------------------------------------
-- A ? where each quest in the log that's ready is handed in (TurnIns.lua), in Blizzard's own
-- turn-in art, the quest-giver ! pins' size and opacity, and its own On Continent Maps choice.
-- Unexplored areas and the kinds of quest don't hide them: the player has the quest already.

-- Blizzard's yellow ? for a quest to hand in, beside the QuestNormal ! of the other layer.
local TURN_IN_ATLAS = MapPins.Atlas("QuestTurnin", "UI-QuestIcon-TurnIn-Normal")

-- A ? pin's art in `info`: at the ! pins' Icon Size and Opacity.
local function turnInArt(info)
    local db = module.db
    info.atlas, info.size, info.alpha = TURN_IN_ATLAS, PIN_PIXELS * db.size / 100, db.alpha / 100
    return info
end
internal.TurnInArt = turnInArt
local TURN_IN_GROUPS = 6 -- the most pins one finisher gets on a map, as Group Nearby Spawns' default

local function turnInLines(info)
    local db = module.db
    local lines = {}
    for i = 2, #info.quests do
        if i > db.tooltipMax then
            lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_MORE, #info.quests - db.tooltipMax))
            break
        end
        lines[#lines + 1] = questLine(info.quests[i])
    end
    local name = db.tooltipGiver and giverName(info)
    if name then
        lines[#lines + 1] = MapTooltip.Detail(name)
    end
    if info.count > 1 then
        lines[#lines + 1] = MapTooltip.Note(format(L.QUESTPINS_SPAWNS, info.count))
    end
    if db.debug then
        for _, id in ipairs(info.quests) do
            lines[#lines + 1] = MapTooltip.Note(format("quest %d (turn in)", id))
        end
        lines[#lines + 1] = MapTooltip.Note(format("%s %s, map %s %.1f, %.1f", tostring(info.giverKind),
            tostring(info.giverID), tostring(info.anchorMap), info.anchorX * 100, info.anchorY * 100))
    end
    return lines
end

local function fillTurnIns(mapID, add)
    local db = module.db
    if not (module.enabled and db.turnIns and internal.ready) or not drawsOn(mapID, db.turnInsWorldMap) then
        return
    end
    local ready = internal.ReadyQuests()
    if #ready == 0 then
        return
    end
    local blizzard = internal.BlizzardMarks(mapID)
    local byMap = internal.TurnInSources(ready)
    local _, px, py = WorldMap.PlayerPosition(mapID)
    px, py = px or 0.5, py or 0.5
    local width, height = canvasSize()
    local pins = {}
    for _, zone in ipairs(mapsFor(mapID)) do
        for _, source in ipairs(byMap[zone] or {}) do
            local quests = {}
            if internal.FriendlyToPlayer(source.friendly) then
                for _, id in ipairs(source.quests) do
                    if not blizzard[id] then
                        quests[#quests + 1] = id
                    end
                end
            end
            if #quests > 0 then
                addPins(pins, source, quests, zone, mapID, px, py, width, height, false, TURN_IN_GROUPS)
            end
        end
    end
    for _, pin in ipairs(stack(pins)) do
        sort(pin.quests)
        add(pin.x, pin.y, turnInArt({
            title = questLine(pin.quests[1]), kind = L.QUESTPINS_KIND_TURN_IN,
            lines = turnInLines, ctrlClick = ctrlClick, quests = pin.quests, count = pin.count,
            anchorMap = pin.map, anchorX = pin.sx, anchorY = pin.sy,
            giverKind = pin.kind, giverID = pin.id,
        }))
    end
end

local turnInLayer = MapPins.New(fillTurnIns)

-- The page's sample ---------------------------------------------------------------------------
-- Made-up quests about Elwynn Forest on the Settings page's sample map, so the pins show without
-- QuestieDB's data: each kind's ! in its color, a quest coming up and a low-level one, and a ?
-- for the tracker sample's quest that's ready. Which show, and how, goes by the rules and the art
-- the real pins go by (internal.KindShown, UpcomingShown, LevelShown; colorOf, pinArt,
-- turnInArt). Their levels are against a character of at least level 10.
local SAMPLE_QUESTS = {
    { title = L.PREVIEW_QUEST_1, kind = "normal", level = 0, x = 0.476, y = 0.418 },
    { title = L.PREVIEW_QUEST_2, kind = "class", level = 1, x = 0.52, y = 0.6 },
    { title = L.PREVIEW_QUEST_4, kind = "normal", level = 3, required = 2, x = 0.645, y = 0.7 },
    { title = L.PREVIEW_QUEST_5, kind = "repeatable", level = 0, x = 0.84, y = 0.66 },
    { title = L.PREVIEW_QUEST_6, kind = "profession", level = 0, x = 0.3, y = 0.66 },
    { title = L.PREVIEW_QUEST_7, kind = "instance", level = 4, x = 0.56, y = 0.52 },
    { title = L.PREVIEW_QUEST_8, kind = "normal", level = -8, x = 0.43, y = 0.83 },
}
local SAMPLE_TURN_IN = { title = L.PREVIEW_QUEST_3, level = -4, x = 0.49, y = 0.655 }

local function sampleFill(_, add)
    local player = max(UnitLevel("player") or 0, 10)
    for _, quest in ipairs(SAMPLE_QUESTS) do
        local level, required = player + quest.level, quest.required and player + quest.required
        local shown, low = internal.KindShown(quest.kind), nil
        if shown and required then
            shown = internal.UpcomingShown(player, required)
        end
        if shown then
            shown, low = internal.LevelShown(player, level)
        end
        if shown then
            local lines
            if required then
                lines = { MapTooltip.Note(format(L.QUESTPINS_REQUIRES_LEVEL, required)) }
            end
            add(quest.x, quest.y, pinArt({
                title = { titled(quest.title, level) }, kind = KIND_NAME[quest.kind], lines = lines,
            }, colorOf(quest.kind, level), required and "upcoming" or low))
        end
    end
end

local function sampleTurnIns(_, add)
    local quest = SAMPLE_TURN_IN
    local level = max(UnitLevel("player") or 0, 10) + quest.level
    add(quest.x, quest.y, turnInArt({ title = { titled(quest.title, level) }, kind = L.QUESTPINS_KIND_TURN_IN }))
end

module.preview = {
    stage = "worldmap",
    situations = {}, -- Shift adds nothing to the sample quests' tooltips
    paint = function(stage, on)
        local db = module.db
        if on and db.pins then
            stage.Pins("questPins"):Draw(sampleFill)
        end
        if on and db.turnIns then
            stage.Pins("questPinsTurnIns"):Draw(sampleTurnIns)
        end
    end,
}

local function applyLayer(which, on)
    if on then
        which:Enable()
        which:Refresh()
    else
        which:Disable()
    end
end

local function apply()
    applyLayer(layer, module.enabled and module.db.pins)
    applyLayer(turnInLayer, module.enabled and module.db.turnIns)
end

---Takes the pins off the map, when the module turns off.
function internal.MapOff()
    layer:Disable()
    turnInLayer:Disable()
end

internal.OnChanged(apply)

-- The world map's filter menu ---------------------------------------------------------------------
-- A checkbox after Blizzard's own entries, the same switch as Quest Pins in Settings. Added
-- once at load: the entry checks whether the module is on each time the menu opens.
local MENU_KINDS = {
    { key = "normal", name = L.QUESTPINS_NORMAL },
    { key = "repeatable", name = L.QUESTPINS_REPEATABLE },
    { key = "class", name = L.QUESTPINS_CLASS },
    { key = "profession", name = L.QUESTPINS_PROFESSION },
    { key = "dungeon", name = L.QUESTPINS_DUNGEON },
    { key = "pvp", name = L.QUESTPINS_PVP },
    { key = "holiday", name = L.QUESTPINS_HOLIDAY },
    { key = "warEffort", name = L.QUESTPINS_WAR_EFFORT },
}

-- Its submenu: a checkbox for each kind of quest, the same switches as in Settings.
for _, kind in ipairs(MENU_KINDS) do
    kind.get = function()
        return module.db[kind.key]
    end
    kind.set = function(on)
        ns.SetOption(module.name, kind.key, on)
    end
end

-- Under the Forever++ title (Lib/WorldMap's AddFilter), after World Map's, while Quest Pins is on.
WorldMap.AddFilter(2, function()
    return module.enabled and true or false
end, function(root)
    WorldMap.FilterLayer(root, L.QUESTPINS_FILTER, function()
        return module.db.pins
    end, function(on)
        ns.SetOption(module.name, "pins", on)
    end, MENU_KINDS)
    -- The ? pins: a checkbox of their own, the same switch as Turn-In Pins.
    WorldMap.FilterLayer(root, L.QUESTPINS_FILTER_TURN_INS, function()
        return module.db.turnIns
    end, function(on)
        ns.SetOption(module.name, "turnIns", on)
    end, {})
    -- Quest Objective Areas' dots (Objectives.lua), with its kinds.
    if internal.FilterAreas then
        internal.FilterAreas(root)
    end
end)
