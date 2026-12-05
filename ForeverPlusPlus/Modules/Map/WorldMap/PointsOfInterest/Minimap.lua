-- Points of Interest on the minimap: dungeon and raid entrances (Show on Minimap under Dungeons and
-- Raids) and the boats, zeppelins, and Deeprun Tram stations (Show on Minimap under Travel), each
-- kind while its own checkbox is on, as a layer of Lib/MinimapPins.lua. From the same data as the
-- world map's: the player's map's points, and on a zone, its capital's dungeons and tram station.
--
-- The game marks none of these on the minimap itself: its tracking menu has flight masters
-- (TaxiNode) but nothing for an entrance, a dock, or a tram, and Forever's minimap draws no
-- entrance of its own (docs/forever-api.md), so nothing here doubles one of the game's. The icons
-- are small and take no mouse, so a blip or a party member under one can still be hovered.
local _, ns = ...

local ipairs, pairs, abs = ipairs, pairs, math.abs
local C_EncounterJournal = C_EncounterJournal

local internal = ns.modules.WorldMap.internal.pointsOfInterest
local module = internal.module
local KINDS = internal.KINDS

local PIXELS = 14 -- an icon's size on the minimap

local TRAVEL = { ship = true, zeppelin = true, tram = true }

-- The atlas a point is drawn with on the minimap, or nil when it isn't: its Show on Minimap and
-- its kind's checkbox both on, and a travel point of the player's side (or Other Faction).
local function atlasFor(point)
    local db = module.db
    local kindName = point[1]
    if internal.isInstance(point) then
        if not db.minimapInstances then
            return nil
        end
        -- A place with dungeons and raids (Blackrock Mountain) shows with either, as on the map.
        local instance = internal.instances[point[4]]
        local dungeons, raids = internal.shows(KINDS.dungeon), internal.shows(KINDS.raid)
        if kindName == "dungeon" and instance and instance.raids then
            return (dungeons or raids) and (dungeons and KINDS.dungeon.atlas or KINDS.raid.atlas) or nil
        end
        return internal.shows(KINDS[kindName]) and KINDS[kindName].atlas or nil
    elseif TRAVEL[kindName] then
        local kindInfo = KINDS[kindName]
        if db.minimapTravel and internal.shows(kindInfo) and internal.forPlayer(point[4]) then
            return internal.atlasOf(kindInfo)
        end
    end
    return nil
end

-- The icons on a map, `{ x, y, atlas }`, made once a map until an option changes.
local byMap = {}

local function iconsOf(mapID)
    local icons = byMap[mapID]
    if icons then
        return icons
    end
    icons = {}
    local listed = {} -- the instances placed, so the game's own list adds only the others
    local function addPoint(point, fromMap)
        local atlas = atlasFor(point)
        local x, y = point[2] / 100, point[3] / 100
        if atlas and fromMap ~= mapID then
            x, y = internal.translate(fromMap, mapID, x, y)
        end
        if atlas and x then
            icons[#icons + 1] = { x = x, y = y, atlas = atlas }
            if internal.isInstance(point) then
                listed[#listed + 1] = icons[#icons]
            end
        end
    end
    for _, point in ipairs(internal.pointsOf(mapID)) do
        addPoint(point, mapID)
    end
    -- On a capital's zone, the city's dungeons and tram station too, where the city sits on it.
    for cityMap, city in pairs(internal.cities) do
        if city.zone == mapID then
            for _, point in ipairs(internal.points[cityMap] or {}) do
                addPoint(point, cityMap)
            end
        end
    end
    -- The entrances the game lists that the data doesn't place (Forever's new dungeons), as the
    -- world map adds them.
    local db = module.db
    if db.minimapInstances and C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap then
        for _, entrance in ipairs(C_EncounterJournal.GetDungeonEntrancesForMap(mapID) or {}) do
            local x, y = entrance.position:GetXY()
            local raid = (entrance.atlasName or ""):lower():find("raid") ~= nil
            local kindInfo = KINDS[raid and "raid" or "dungeon"]
            local near = false
            for _, icon in ipairs(listed) do
                if abs(icon.x - x) * 100 < internal.NEAR and abs(icon.y - y) * 100 < internal.NEAR then
                    near = true
                end
            end
            if internal.shows(kindInfo) and not near and not internal.placedByUs(entrance.name) then
                icons[#icons + 1] = { x = x, y = y,
                    atlas = entrance.atlasName ~= "" and entrance.atlasName or kindInfo.atlas }
            end
        end
    end
    byMap[mapID] = icons
    return icons
end

local art = {}

local layer = ns.MinimapPins.NewLayer(module, {
    level = 1,
    levels = 1,
    find = function(v, add)
        for _, icon in ipairs(iconsOf(v.mapID)) do
            add(icon, icon.x, icon.y)
        end
    end,
    size = function()
        return PIXELS
    end,
    style = function(pin, icon, _, size)
        art.atlas = icon.atlas
        ns.MapPins.SetArt(pin, art)
        pin:SetSize(size, size)
    end,
})

---Shows or hides the icons on the minimap as the part and its options say, made anew.
function internal.minimap()
    byMap = {}
    local db = module.db
    layer:Set(module.enabled and (db.minimapInstances or db.minimapTravel))
    layer:Refresh()
end
