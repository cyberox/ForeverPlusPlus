-- Quest Pins on the minimap, while Show on Minimap is on: the ! of each place quests start and the
-- ? of each turn-in, as on the world map (each while its layer is on there), as a layer of
-- Lib/MinimapPins.lua. Each spawn is a pin of its own; where two would overlap the nearer shows.
--
-- The game marks quest givers on the minimap itself: a ! or ? over each NPC near enough for the
-- client to know it (Blizzard's minimap draws them; its tracking menu only adds low-level ones,
-- Track Trivial Quests), and the turn-in of a quest it has map data for (Track Quest POIs, always
-- on). Ours would double those, and can't sit under them (the game draws its marks with the map,
-- under every frame on it), so near the player ours steps aside for the game's (GAME_YARDS), and
-- a ? the game marks itself is left to it. Ours show what the game can't: givers past that, and
-- objects. The pins are smaller than the game's marks, and take no mouse.
local _, ns = ...

local ipairs, type, sort = ipairs, type, table.sort
local C_QuestLog = C_QuestLog

local module = ns.modules.QuestPins
local internal = module.internal
local MinimapPins, WorldMap = ns.MinimapPins, ns.WorldMap

local PIXELS = 12 -- a pin's size on the minimap: under the game's own marks
-- Within this many yards of the player the game's own marks show, and ours don't. About how far
-- the client knows NPCs; Unverified on Forever (docs/forever-api.md).
local GAME_YARDS = 100

-- Each map's pins, made when the minimap first looks on it after something that decides the pins
-- changed: `{ x, y, quests, turnIn, color, faded }`.
local byMap = {}

-- The quests the game marks itself on a map (Track Quest POIs): every one it has map data for.
local function gameMarks(mapID)
    local marks = {}
    local list = C_QuestLog.GetQuestsOnMap and C_QuestLog.GetQuestsOnMap(mapID)
    for _, entry in ipairs(type(list) == "table" and list or {}) do
        local id = type(entry) == "table" and entry.questID
        if type(id) == "number" and not entry.isMapIndicatorQuest then
            marks[id] = true
        end
    end
    return marks
end

-- Adds a pin to `pins` at each of a source's spawns, unexplored ones left out with Explored Areas
-- Only (`explored`).
local function addSpawns(pins, source, mapID, explored, make)
    for i = 1, #source.xs do
        local x, y = source.xs[i], source.ys[i]
        if not (explored and not WorldMap.Explored(mapID, x, y)) then
            local pin = make()
            pin.x, pin.y = x, y
            pins[#pins + 1] = pin
        end
    end
end

-- The ! pins of a map: each giver's quests the player can take, worth taking now first, as
-- Map.lua's fill judges them.
local function addGivers(pins, mapID)
    local db = module.db
    local checked, notes = {}, {}
    for _, source in ipairs(internal.byMap[mapID] or {}) do
        local quests = {}
        if internal.FriendlyToPlayer(source.friendly) then
            for _, id in ipairs(source.quests) do
                if checked[id] == nil then
                    local ok, note = internal.Check(id)
                    checked[id] = ok
                    notes[id] = ok and note or nil
                end
                if checked[id] then
                    quests[#quests + 1] = id
                end
            end
        end
        if #quests > 0 then
            sort(quests, function(a, b)
                if (notes[a] or false) ~= (notes[b] or false) then
                    return not notes[a]
                end
                return a < b
            end)
            local _, color = internal.PinLook(quests)
            local faded = notes[quests[1]]
            addSpawns(pins, source, mapID, db.explored, function()
                return { quests = quests, color = color, faded = faded }
            end)
        end
    end
end

-- The ? pins of a map: each finisher of a quest in the log that's ready, but one the game marks.
local function addTurnIns(pins, mapID)
    local ready = internal.ReadyQuests()
    if #ready == 0 then
        return
    end
    local marks = gameMarks(mapID)
    for _, source in ipairs(internal.TurnInSources(ready)[mapID] or {}) do
        local quests = {}
        if internal.FriendlyToPlayer(source.friendly) then
            for _, id in ipairs(source.quests) do
                if not marks[id] then
                    quests[#quests + 1] = id
                end
            end
        end
        if #quests > 0 then
            addSpawns(pins, source, mapID, false, function()
                return { quests = quests, turnIn = true }
            end)
        end
    end
end

local function pinsOf(mapID)
    local pins = byMap[mapID]
    if not pins then
        pins = {}
        local db = module.db
        if internal.ready then
            -- The ? first: one over a ! shows, since the quest in hand comes first.
            if db.turnIns then
                addTurnIns(pins, mapID)
            end
            if db.pins then
                addGivers(pins, mapID)
            end
        end
        byMap[mapID] = pins
    end
    return pins
end

local art = {}

local layer = MinimapPins.NewLayer(module, {
    level = 1,
    levels = 1,
    find = function(v, add)
        for _, pin in ipairs(pinsOf(v.mapID)) do
            add(pin, pin.x, pin.y)
        end
    end,
    size = function()
        return PIXELS
    end,
    -- On the minimap, and past where the game marks quest givers itself.
    place = function(v, _, x, y, right, up, size)
        if MinimapPins.Yards(v, x, y) > GAME_YARDS and MinimapPins.Inside(right, up, size / 2) then
            return right, up
        end
    end,
    style = function(pin, item, _, size)
        art.color, art.desaturated = nil, nil
        if item.turnIn then
            internal.TurnInArt(art)
        else
            internal.PinArt(art, item.color, item.faded)
        end
        ns.MapPins.SetArt(pin, art)
        pin:SetSize(size, size)
    end,
})

-- Anything that decides the pins: make them again, as the world map's are.
internal.OnChanged(function()
    byMap = {}
    local db = module.db
    layer:Set(module.enabled and db.minimap and (db.pins or db.turnIns))
    layer:Refresh()
end)
