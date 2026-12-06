-- Quest Pins' turn-ins: which quests in the player's log are ready to hand in, and where, from
-- QuestieDB's finishers (the NPCs and objects a quest is turned in to) and their spawns. Map.lua
-- draws them as a second layer, a ? at each.
--
-- Blizzard's own map marks a finished quest's turn-in itself, but only for a quest the game has
-- map data for (C_QuestLog.GetQuestsOnMap), only on zone maps, and only while the questPOI CVar
-- is on (Blizzard_SharedMapDataProviders/QuestDataProvider.lua). On Forever that's a handful of
-- its own quests (docs/forever-api.md). Where Blizzard's mark is drawn, ours steps aside
-- (BlizzardMarks), so one quest never gets two ? on the same map.
local _, ns = ...

local ipairs, type = ipairs, type
local C_QuestLog, C_Map, C_CVar, C_SuperTrack = C_QuestLog, C_Map, C_CVar, C_SuperTrack

local QuestieDB = ns.QuestieDB
local module = ns.modules.QuestPins
local internal = module.internal

---The quests in the player's log that are ready to hand in, in the log's order, leaving out the
---ones the player hid.
---@return number[]
function internal.ReadyQuests()
    local ready = {}
    local count = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
    local hidden = module.db.hidden
    for i = 1, count do
        local info = C_QuestLog.GetInfo(i)
        local id = info and not info.isHeader and info.questID
        if type(id) == "number" and id > 0 and not hidden[id] and ns.Quests.IsReady(id) then
            ready[#ready + 1] = id
        end
    end
    return ready
end

---Where quests are handed in, map by map: each finisher of each quest (QuestieDB.TurnInSpots), with
---all its spawns on that map and the quests it takes, as a source `{ kind, id, map, xs, ys, quests,
---friendly }` like the givers Index.lua makes.
---@param ready number[] quest IDs
---@return table<number, table[]> byMap
function internal.TurnInSources(ready)
    local byMap, sources = {}, {}
    local spawnsFrom = {} -- finisher -> the quest whose spots gave its spawns, so they're added once
    for _, questID in ipairs(ready) do
        for _, spot in ipairs(QuestieDB.TurnInSpots(questID) or {}) do
            local finisher = spot.source .. ":" .. spot.id
            spawnsFrom[finisher] = spawnsFrom[finisher] or questID
            local key = finisher .. ":" .. spot.uiMapID
            local source = sources[key]
            if not source then
                source = { kind = spot.source, id = spot.id, map = spot.uiMapID, xs = {}, ys = {}, quests = {},
                    friendly = spot.friendly }
                sources[key] = source
                local list = byMap[spot.uiMapID]
                if not list then
                    list = {}
                    byMap[spot.uiMapID] = list
                end
                list[#list + 1] = source
            end
            if spawnsFrom[finisher] == questID then
                source.xs[#source.xs + 1] = spot.x
                source.ys[#source.ys + 1] = spot.y
            end
            if source.quests[#source.quests] ~= questID then
                source.quests[#source.quests + 1] = questID
            end
        end
    end
    return byMap
end

---The quests Blizzard's own map marks on a map, which our ? leaves to it: while the questPOI CVar
---is on, every quest C_QuestLog.GetQuestsOnMap gives on a map below a continent's, and on a
---continent only the super-tracked quest (QuestDataProviderMixin:ShouldShowQuest).
---@param mapID number
---@return table<number, boolean>
function internal.BlizzardMarks(mapID)
    local marks = {}
    local info = C_Map.GetMapInfo(mapID)
    local mapType = info and info.mapType
    if type(mapType) ~= "number" or mapType < Enum.UIMapType.Continent then
        return marks
    end
    if not (C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("questPOI") == "1") then
        return marks
    end
    local only -- on a continent, the one quest Blizzard draws there
    if mapType == Enum.UIMapType.Continent then
        only = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()
        if type(only) ~= "number" or only <= 0 then
            return marks
        end
    end
    local list = C_QuestLog.GetQuestsOnMap and C_QuestLog.GetQuestsOnMap(mapID)
    for _, entry in ipairs(type(list) == "table" and list or {}) do
        local id = type(entry) == "table" and entry.questID
        if type(id) == "number" and not entry.isMapIndicatorQuest and (not only or id == only) then
            marks[id] = true
        end
    end
    return marks
end
