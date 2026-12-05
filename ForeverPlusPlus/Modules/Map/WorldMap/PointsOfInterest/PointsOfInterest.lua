-- Points of Interest, a part of World Map: icons on the world map for dungeons, raids, capital
-- cities, flight masters, boats, zeppelins, the Deeprun Tram, zone crossings, spirit healers, and
-- Skyborne ley lines, each with a tooltip saying what and where it is. Every kind has its own checkbox (a
-- dropdown for capital cities and ley lines), icon size, and whether it also shows on the
-- continent and world maps, not just zone maps. Travel points of the other faction are off unless
-- asked for. Where the points are is in Data/PointsOfInterest.lua, except ley lines, saved as
-- they're found, and flight points a flight master shows, which take the place of the data's.
-- This file has the
-- part, its options, and drawing the points; Flights.lua the flight points flight masters show,
-- LeyLines.lua the ley lines, and BlizzardIcons.lua hiding the game's own icons where ours show.
local _, ns = ...

local ipairs, pairs, format, rawget, unpack, abs = ipairs, pairs, string.format, rawget, unpack,
    math.abs
local select, floor, rad, deg, tremove = select, math.floor, math.rad, math.deg, table.remove
local C_Map, C_EncounterJournal = C_Map, C_EncounterJournal

local L = ns.L

local module = ns.modules.WorldMap:NewPart({
    key = "pointsOfInterest", name = L.POI_TITLE, description = L.POI_DESC, section = L.POI_TITLE,
}, {
    -- For each kind: shown, its size in percent of normal, and shown on continent maps too.
    dungeons = true,
    dungeonSize = 90,
    dungeonsWorld = true,
    raids = true,
    raidSize = 80,
    raidsWorld = true,
    dungeonMaps = true, -- a click on a dungeon or raid shows its map
    dungeonMapsFirst = "game", -- which map when both have one: the "game"'s art or the "journal"'s
    capitals = "ours", -- "ours" (and Blizzard's city icons hidden), "blizzard", or "off"
    capitalSize = 50,
    capitalsWorld = true,
    flightMasters = true,
    flightSize = 80,
    flightGray = false, --flight masters the game calls undiscovered, in gray
    flightMastersWorld = false,
    ships = true,
    shipSize = 80,
    shipsWorld = false,
    trams = true, -- the Deeprun Tram's stations, at the boats' size
    -- On the minimap too (Minimap.lua): the dungeons and raids, and the boats, zeppelins, and tram,
    -- each kind while its own checkbox is on.
    minimapInstances = false,
    minimapTravel = false,
    -- Arrows where a zone can be walked out of into the next. Off until checked in game: the
    -- points are worked out from the ground (Lib/Generated/ZoneCrossings.lua), not seen.
    crossings = false,
    crossingSize = 100,
    crossingIcon = "gold", -- the arrow's art: "gold", "green", or "large" (KINDS.crossing)
    crossingAlpha = 100,
    -- Also the ways with no road that take a steep climb or a swim: some are real ramps and
    -- fords, some only hillsides, and the map files can't say which.
    crossingRough = false,
    travelClicks = true, -- a click on a boat, zeppelin, or the tram shows its next stop's map
    zeppelins = true,
    zeppelinSize = 80,
    zeppelinsWorld = false,
    spiritHealers = true,
    spiritSize = 70,
    spiritHealersWorld = false,
    otherFaction = false, -- also the other faction's flight masters, boats, and zeppelins
    leyLines = "skyborne", -- who sees ley lines: "skyborne" (their own kind), "everyone", or "off"
    leyLineSize = 80,
    leyLinesWorld = false,
    leyLineIcon = "portal", -- "portal" (the minimap's blue swirl) or "orb" (the purple ball)
    chat = true, -- say so in chat when a ley line is saved
    -- Flight points this character has seen learned at a flight master, by node ID. Data, not a
    -- setting, saved per character.
    learnedNodes = {},
    -- Ley lines and elemental convergences found, by map ID: { kind, x, y } in percent. For the
    -- whole account, so every character sees what one found. Data, not a setting.
    leyLineSpots = {},
})
ns.modules.WorldMap.perCharacter = { learnedNodes = true }

-- Shared with this part's other files: `points` (by map ID), `instances` (by key), and `cities`
-- (by map ID), from Data/PointsOfInterest.lua; the part as `module`; and the helpers they call
-- each other's.
local internal = { module = module, points = ns.Data.poiPoints, cities = ns.Data.poiCities }
ns.modules.WorldMap.internal.pointsOfInterest = internal

-- Dungeons and raids by key: the ones in Lib/Instances.lua, and the places only the map has. An
-- entrance of an instance with several reads the instance's entry, so levels the dungeon finder
-- corrects reach it.
do
    local byKey = ns.Instances.byKey
    local instances = {}
    for key, place in pairs(ns.Data.poiPlaces) do
        if place.instance then
            instances[key] = setmetatable({ part = place.part, wing = place.wing },
                { __index = byKey[place.instance] })
        else
            instances[key] = place
        end
    end
    internal.instances = setmetatable(instances, { __index = byKey })
end

-- So Self Test lists a map ID the client no longer has.
ns.GameData.New("poiPoints", internal.points, { kind = "map", label = "Points of Interest maps" })
ns.GameData.New("poiCities", internal.cities, { kind = "map", label = "Points of Interest cities" })

-- How far (in percent of the map) a row that drops a generated arrow reaches for it.
local DROP_REACH = 5

-- The generated arrows with the hand-kept ones laid over them (Data/ZoneCrossings.lua): each
-- `drop` row takes out the generated arrow into its zone nearest its spot, then the `add` rows
-- go in. Also returns the drop rows that found nothing, { mapID, row } each, for the tests.
function internal.mergeCrossings(generated, hand)
    local out, missed = {}, {}
    for mapID, list in pairs(generated) do
        local copy = {}
        for i, crossing in ipairs(list) do
            copy[i] = crossing
        end
        out[mapID] = copy
    end
    for mapID, rows in pairs(hand.drop or {}) do
        local list = out[mapID] or {}
        for _, row in ipairs(rows) do
            local best, bestAt = DROP_REACH * DROP_REACH, nil
            for i, crossing in ipairs(list) do
                local dx, dy = crossing[1] - row[2], crossing[2] - row[3]
                local apart = dx * dx + dy * dy
                if crossing[3] == row[1] and apart <= best then
                    best, bestAt = apart, i
                end
            end
            if bestAt then
                tremove(list, bestAt)
            else
                missed[#missed + 1] = { mapID, row }
            end
        end
    end
    for mapID, rows in pairs(hand.add or {}) do
        local list = out[mapID] or {}
        out[mapID] = list
        for _, row in ipairs(rows) do
            list[#list + 1] = row
        end
    end
    return out, missed
end

-- Zone Crossings' arrows by zone map, worked out from the ground by tools/datagen and mended
-- by hand.
internal.crossings = internal.mergeCrossings(ns.TableData.zoneCrossings or {},
    ns.Data.zoneCrossings or {})
ns.GameData.New("zoneCrossings", internal.crossings, { kind = "map", label = "Zone Crossings maps" })

-- A checkbox for a kind with the slider for its size in the same row, and under it whether it
-- shows on continents. Without a name, the kind's switch is a dropdown listed before it.
---@param key string
---@param sizeKey string
---@param name? string
---@param description? string
local function kind(key, sizeKey, name, description)
    local layer = { size = sizeKey, continents = key .. "World" }
    if not name then
        return ns.MapPins.LayerOptions(key, layer)
    end
    return ns.MapPins.LayerOptions({ key = key, name = name, description = description, slider = sizeKey }, layer)
end

-- Each row's options go under its `section`, a smaller header in the part's section in Settings.
local options = {}
local INSTANCES, CITIES, TRAVEL, OTHER = L.POI_SECTION_INSTANCES, L.POI_SECTION_CITIES,
    L.POI_SECTION_TRAVEL, L.POI_SECTION_OTHER
local chat = ns.ChatOption({ description = L.POI_CHAT_DESC, requires = "leyLines" })
-- World Map's own setting (its default and its change are WorldMap.lua's), first in Points of
-- Interest with no header of its own: it's about map icons, and alone it would be a section of one.
-- It shows only with OpenMap installed.
local openMap = {
    key = "openMap", name = L.WORLDMAP_OPENMAP, description = L.WORLDMAP_OPENMAP_DESC, added = "1.10.0",
    shown = function()
        return ns.WorldMap.OpenMap() ~= nil
    end,
}
for _, rows in ipairs({
    { openMap },
    { section = INSTANCES, kind("dungeons", "dungeonSize", L.POI_DUNGEONS, L.POI_DUNGEONS_DESC) },
    { section = INSTANCES, kind("raids", "raidSize", L.POI_RAIDS, L.POI_RAIDS_DESC) },
    { section = INSTANCES, {
        key = "minimapInstances", name = L.MAPPINS_MINIMAP, description = L.POI_MINIMAP_INSTANCES_DESC,
        added = "2.0.0",
    } },
    -- The client has no dungeon maps to open, so a click shows the dungeon's art in our own view,
    -- or hands the dungeon to the addon that draws them.
    { section = INSTANCES, {
        key = "dungeonMaps", name = L.POI_DUNGEON_MAPS, description = L.POI_DUNGEON_MAPS_DESC,
        added = "1.6.0", changed = "1.6.1", available = ns.DungeonMaps.Has,
        needs = format(L.SETTINGS_NEEDS_ADDON, "DungeonJournal"),
    }, {
        -- Ours first unless the player would sooner have DungeonJournal's, which has bosses on
        -- it. Either way the other is used for a dungeon the first has no map of.
        key = "dungeonMapsFirst", name = L.POI_DUNGEON_MAPS_FIRST,
        description = L.POI_DUNGEON_MAPS_FIRST_DESC, requires = "dungeonMaps", added = "1.6.1",
        choices = {
            { "game", L.POI_DUNGEON_MAPS_FIRST_GAME },
            { "journal", L.POI_DUNGEON_MAPS_FIRST_JOURNAL },
        },
        available = ns.DungeonMaps.HasJournal,
        needs = format(L.SETTINGS_NEEDS_ADDON, "DungeonJournal"),
    } },
    -- Ours, Blizzard's, or none: ours hide Blizzard's city icons, so there's no checkbox.
    { section = CITIES, {
        key = "capitals", name = L.POI_CAPITALS, description = L.POI_CAPITALS_DESC,
        choices = {
            { "ours", L.POI_CAPITALS_OURS },
            { "blizzard", L.POI_CAPITALS_BLIZZARD },
            { "off", L.POI_CAPITALS_OFF },
        },
    }, kind("capitals", "capitalSize") },
    { section = TRAVEL, kind("flightMasters", "flightSize", L.POI_FLIGHT, L.POI_FLIGHT_DESC) },
    { section = TRAVEL, {
        key = "flightGray", name = L.POI_FLIGHT_GRAY, description = L.POI_FLIGHT_GRAY_DESC,
        requires = "flightMasters", added = "2.0.0",
    } },
    { section = TRAVEL, kind("ships", "shipSize", L.POI_SHIPS, L.POI_SHIPS_DESC) },
    { section = TRAVEL, kind("zeppelins", "zeppelinSize", L.POI_ZEPPELINS, L.POI_ZEPPELINS_DESC) },
    { section = TRAVEL, {
        key = "trams", name = L.POI_TRAMS, description = L.POI_TRAMS_DESC, added = "1.6.1",
    }, {
        key = "minimapTravel", name = L.MAPPINS_MINIMAP, description = L.POI_MINIMAP_TRAVEL_DESC,
        added = "2.0.0",
    } },
    -- Zone maps only: on a continent every zone's arrows at once would be clutter, two at each
    -- crossing (one on each side of the border), so there's no On Continent Maps.
    { section = TRAVEL, ns.MapPins.LayerOptions({
        key = "crossings", name = L.POI_CROSSINGS, description = L.POI_CROSSINGS_DESC,
        slider = "crossingSize",
    }, { size = "crossingSize", opacity = "crossingAlpha", added = "1.10.0" }), {
        key = "crossingIcon", name = L.POI_CROSSING_ICON, description = L.POI_CROSSING_ICON_DESC,
        requires = "crossings", added = "1.10.0",
        choices = {
            { "gold", L.POI_CROSSING_ICON_GOLD },
            { "green", L.POI_CROSSING_ICON_GREEN },
            { "large", L.POI_CROSSING_ICON_LARGE },
        },
    }, {
        key = "crossingRough", name = L.POI_CROSSING_ROUGH, description = L.POI_CROSSING_ROUGH_DESC,
        requires = "crossings", added = "1.10.0",
    } },
    -- As Dungeon Maps is for dungeons: the click can be turned off, for a map that stays put.
    { section = TRAVEL, {
        key = "travelClicks", name = L.POI_TRAVEL_CLICKS, description = L.POI_TRAVEL_CLICKS_DESC,
        added = "1.6.1",
    } },
    -- After the travel points it's about.
    { section = TRAVEL,
        { key = "otherFaction", name = L.POI_OTHER_FACTION, description = L.POI_OTHER_FACTION_DESC } },
    { section = OTHER, kind("spiritHealers", "spiritSize", L.POI_SPIRIT, L.POI_SPIRIT_DESC) },
    -- Who sees them, so like Capital Cities there's no checkbox.
    { section = OTHER, {
        key = "leyLines", name = L.POI_LEYLINES, description = L.POI_LEYLINES_DESC, added = "0.8.0",
        choices = {
            { "skyborne", L.POI_LEYLINES_SKYBORNE },
            { "everyone", L.POI_LEYLINES_EVERYONE },
            { "off", L.POI_LEYLINES_OFF },
        },
    }, kind("leyLines", "leyLineSize") },
    { section = OTHER, {
        key = "leyLineIcon", name = L.POI_LEYLINE_ICON, description = L.POI_LEYLINE_ICON_DESC,
        requires = "leyLines", added = "0.9.0",
        choices = {
            { "portal", L.POI_LEYLINE_ICON_PORTAL },
            { "orb", L.POI_LEYLINE_ICON_ORB },
        },
    } },
    -- Said only when a ley line is saved, so under them.
    { section = OTHER, chat },
}) do
    for _, option in ipairs(ns.Options(rows)) do
        option.section = rows.section
        options[#options + 1] = option
    end
end
module:AddOptions(options)

-- Each kind of point: the checkbox, size, and continent settings for it, its normal size in
-- pixels, and its icon. The boat, zeppelin, graveyard, and town icons are in Retail's atlas list,
-- but not confirmed on Forever, so the first the client has is chosen the first time the map
-- draws; the plain colored balls after them are ones Leatrix Maps uses on Forever.
local KINDS = {
    dungeon = { show = "dungeons", size = "dungeonSize", pixels = 24, atlas = "Dungeon" },
    raid = { show = "raids", size = "raidSize", pixels = 24, atlas = "Raid" },
    capital = { show = "capitals", size = "capitalSize", pixels = 28,
        atlases = { "poi-town", "Vehicle-TempleofKotmogu-PurpleBall" } },
    flight = { show = "flightMasters", size = "flightSize", pixels = 18 },
    ship = { show = "ships", size = "shipSize", pixels = 22,
        atlases = { "FlightMasterFerry", "Vehicle-TempleofKotmogu-CyanBall" } },
    -- The Deeprun Tram's two stations, with a checkbox of their own and the boats' size: a mine
    -- cart, the nearest thing to a tram in the client's icons (UiTextureAtlasMember, wago.tools,
    -- build 70938). Both are on city maps, so there's nothing to ask about continents.
    tram = { show = "trams", size = "shipSize", pixels = 22,
        atlases = { "Vehicle-SilvershardMines-Minecart", "Vehicle-Carriage",
            "Vehicle-TempleofKotmogu-CyanBall" } },
    zeppelin = { show = "zeppelins", size = "zeppelinSize", pixels = 24,
        atlases = { "Vehicle-Air-Horde", "Vehicle-TempleofKotmogu-CyanBall" } },
    -- The gold arrow the minimap turns toward a quest at its edge, in the same atlas file as the
    -- ley line icon (UiTextureAtlasMember, build 71139), pointing up before it's turned; the blue
    -- one beside it if it's missing. Not `poi-traveldirections-arrow`, which curves up and left.
    -- Arrow Style can pick instead the green arrow of a garrison follower's upgrade (33 by 39) or
    -- the new player tutorial's big arrow (64 by 64, with room around it for its glow); both
    -- point straight up, so they turn as the gold one does (UiTextureAtlasMember, build 71139).
    -- How they look on Forever is Unverified.
    crossing = { show = "crossings", size = "crossingSize", pixels = 22,
        atlases = { "minimap-questarrow", "minimap-vignettearrow" },
        styles = {
            green = { pixels = 20, atlases = { "Garr_LevelUpgradeArrow", "minimap-questarrow" } },
            large = { pixels = 30, atlases = { "npe_arrowup", "minimap-questarrow" } },
        } },
    -- A glowing spirit, so it isn't mistaken for the corpse marker; the tombstone if it's missing.
    spirit = { show = "spiritHealers", size = "spiritSize", pixels = 22,
        atlases = { "poi-soulspiritghost", "poi-graveyard-neutral", "Vehicle-TempleofKotmogu-GreenBall" } },
    -- Skyborne spots: ley lines purple, convergences orange. Both are Kotmogu balls like the cyan
    -- and green ones, but Unverified on Forever. With Ley Line Icon on Portal (`portal`), a ley
    -- line is the blue swirl the minimap shows for one, MagePortalAlliance in the minimap's object
    -- icons (UiTextureAtlasMember, wago.tools, build 70338; picked 2026-10-14). The
    -- same on either side: the minimap's icon is the ley line's own, not the player's faction's.
    leyline = { show = "leyLines", size = "leyLineSize", pixels = 18,
        atlases = { "Vehicle-TempleofKotmogu-PurpleBall", "Vehicle-TempleofKotmogu-CyanBall" },
        portal = { pixels = 20,
            atlases = { "MagePortalAlliance", "Vehicle-TempleofKotmogu-PurpleBall" } } },
    convergence = { show = "leyLines", size = "leyLineSize", pixels = 18,
        atlases = { "Vehicle-TempleofKotmogu-OrangeBall", "Vehicle-TempleofKotmogu-PurpleBall",
            "Vehicle-TempleofKotmogu-CyanBall" } },
}
for _, kindInfo in pairs(KINDS) do
    kindInfo.world = kindInfo.show .. "World" -- the kind's On Continent Maps checkbox
end
KINDS.tram.world = "shipsWorld" -- it has none of its own
KINDS.crossing.world = nil -- zone maps only
internal.KINDS = KINDS

-- A flight master not learned yet (or not known to be): the flight point icon in its faction's
-- color, which on Forever is bronze.
local TAXI = { A = "TaxiNode_Alliance", H = "TaxiNode_Horde", N = "TaxiNode_Neutral" }

-- A learned one: the white flight master icon the minimap shows, or the faction's icon without
-- it. In Retail's atlas list; Unverified on Forever.
local learnedIcon
local function learnedAtlas(faction)
    if learnedIcon == nil then
        learnedIcon = ns.Frames.HasAtlas("FlightMaster") and "FlightMaster" or false
    end
    return learnedIcon or TAXI[faction]
end

local function atlasOf(kindInfo)
    if not kindInfo.atlas then
        kindInfo.atlas = ns.MapPins.Atlas(unpack(kindInfo.atlases))
    end
    return kindInfo.atlas
end
internal.atlasOf = atlasOf

-- A place name from the data, in the player's language when a locale file translates it
-- (L["Booty Bay"] = ...). Place names aren't in Locales/enUS/: the English is the name itself.
local function place(name)
    return rawget(L, name) or name
end

-- A zone's name in the player's language, from the game.
local function zoneName(mapID)
    return ns.WorldMap.MapName(mapID, "")
end
internal.zoneName = zoneName

-- An instance's name in the player's language, and which entrance it is.
local function instanceName(instance)
    local name = ns.Instances.Name(instance)
    if instance.part then
        name = format(L.POI_PART, name, instance.part)
    end
    return name
end

local MapTooltip = ns.MapTooltip

-- The lines of a tooltip from the ones given, leaving out the nils.
local function linesOf(...)
    local lines = {}
    for i = 1, select("#", ...) do
        local line = select(i, ...)
        if line then
            lines[#lines + 1] = line
        end
    end
    return lines
end
internal.linesOf = linesOf

-- The tooltip of a dungeon or raid: one instance (its kind, then its level range colored against
-- the player's), or a place with several (Blackrock Mountain), a row each. Also the rows alone,
-- for a city's tooltip that takes them in. With `dungeons` and `raids`, a place's rows are only of
-- the kinds that show (its dungeons hidden while Dungeons is off).
local function instanceTooltip(kindName, key, dungeons, raids)
    local instance = internal.instances[key]
    if not instance.parts then
        local row = MapTooltip.Detail(ns.Instances.Line(instance, instanceName(instance)))
        return instanceName(instance), { kindName, MapTooltip.Detail(ns.Instances.Levels(instance)) },
            { row }
    end
    local rows = {}
    for _, partKey in ipairs(instance.parts) do
        local part = internal.instances[partKey]
        local isRaid = part[5] and true or false
        if (dungeons == nil or (isRaid and raids) or (not isRaid and dungeons)) then
            rows[#rows + 1] = MapTooltip.Detail(ns.Instances.Line(part, instanceName(part)))
        end
    end
    return place(instance.name), rows, rows
end

-- Dungeon Maps: the instances of a dungeon or raid icon that a map can be shown of, each
-- { name (English), id (the instance's), wing (of it, if it has them), title (the player's
-- language, for a menu) }. A place lists its parts.
local function mapsOf(key)
    local found = {}
    if not module.db.dungeonMaps then
        return found
    end
    local instance = internal.instances[key]
    local seen = {}
    for _, partKey in ipairs(instance.parts or { key }) do
        local part = internal.instances[partKey]
        local name = part[2]
        if not seen[name] and ns.DungeonMaps.Can(name, part[1]) then
            seen[name] = true
            local title = ns.Instances.Name(part)
            local wings = ns.DungeonMaps.Wings(part[1])
            if module.db.dungeonMapsFirst == "journal" and ns.DungeonMaps.InJournal(name) then
                -- DungeonJournal's map of it, which has every wing in one.
                found[#found + 1] = { name = name, id = part[1], wing = part.wing, title = title,
                    journal = true }
            elseif part.wing or not wings then
                -- One map: the instance's, or the wing this entrance leads to (Dire Maul's
                -- three have an icon each).
                found[#found + 1] = { name = name, id = part[1], wing = part.wing, title = title }
            else
                -- One icon for every wing (Scarlet Monastery): a map each, to pick from.
                for _, wing in ipairs(wings) do
                    found[#found + 1] = { name = name, id = part[1], wing = wing.key,
                        title = format(L.DUNGEONMAPS_WING, title, wing.name) }
                end
            end
        end
    end
    return found
end

-- A click on a dungeon or raid icon: its map, or a menu of them for a place with several.
local function openMaps(pin, maps, title)
    if #maps == 1 or not ns.Menus.Available() then
        ns.DungeonMaps.Open(maps[1].name, maps[1].id, maps[1].wing, maps[1].journal)
        return
    end
    ns.Menus.Open(pin, function(_, root)
        root:CreateTitle(title)
        for _, map in ipairs(maps) do
            root:CreateButton(map.title, function()
                ns.DungeonMaps.Open(map.name, map.id, map.wing, map.journal)
            end)
        end
    end)
end

-- Whether a travel point of this faction shows for the player.
local function forPlayer(faction)
    return faction == "N" or faction == ns.WorldMap.PlayerSide() or module.db.otherFaction
end
internal.forPlayer = forPlayer

-- How close (in percent of the map) a point the game knows is to one in the data for the two to
-- be the same.
local NEAR = 3
internal.NEAR = NEAR

-- Whether a kind shows, on a continent map (`world`) or a zone map.
local function shows(kindInfo, world)
    local db = module.db
    local on = db[kindInfo.show]
    return (on == true or on == "ours") and (not world or db[kindInfo.world])
end
internal.shows = shows

-- The pin for one point of the data on the map `mapID` it's listed for, or nil when its settings
-- hide it. `world` when it's being drawn on a continent map.
local function pinFor(point, mapID, world)
    local kindName = point[1]
    local kindInfo = KINDS[kindName]
    local db = module.db
    -- A place with dungeons and raids (Blackrock Mountain) shows with either: as a raid while only
    -- Raids is on, and its tooltip lists only the kinds that show.
    local mixed = kindName == "dungeon" and internal.instances[point[4]].raids
    local dungeonsOn, raidsOn
    if mixed then
        dungeonsOn, raidsOn = shows(KINDS.dungeon, world), shows(KINDS.raid, world)
        if not (dungeonsOn or raidsOn) then
            return nil
        end
        if not dungeonsOn then
            kindName, kindInfo = "raid", KINDS.raid
        end
    elseif not shows(kindInfo, world) then
        return nil
    end
    local info = { size = kindInfo.pixels * db[kindInfo.size] / 100 }
    if kindName == "capital" then
        local city = internal.cities[point[4]]
        info.atlas = atlasOf(kindInfo)
        info.title = zoneName(point[4])
        info.lines = linesOf(L.POI_CAPITAL, MapTooltip.Side(city.faction))
    elseif kindName == "dungeon" or kindName == "raid" then
        info.atlas = kindInfo.atlas
        info.title, info.lines, info.rows = instanceTooltip(
            kindName == "raid" and L.POI_RAID or L.POI_DUNGEON, point[4], dungeonsOn, raidsOn)
        local maps = mapsOf(point[4])
        if #maps > 0 then
            local title = info.title
            info.click = function(pin)
                openMaps(pin, maps, title)
            end
            info.clickHint = L.POI_DUNGEON_MAPS_HINT
        end
    elseif kindName == "flight" then
        if not forPlayer(point[4]) then
            return nil
        end
        info.title = place(point[5])
        info.lines = linesOf(L.POI_FLIGHT_MASTER, MapTooltip.Side(point[4]),
            MapTooltip.Detail(zoneName(mapID)))
        -- Learned ones look like the minimap's; the rest keep the bronze flight point icon.
        local state = internal.learned(point)
        if state then
            info.atlas = learnedAtlas(point[4])
        else
            info.atlas = TAXI[point[4]]
            if state == false then
                info.lines[#info.lines + 1] = MapTooltip.Note(L.POI_FLIGHT_UNLEARNED)
                -- Gray, with Gray Out Unlearned: only one the game calls undiscovered, never one
                -- we merely haven't seen at a flight master yet (asked for by xh43k, 2026-12-03).
                info.desaturated = module.db.flightGray
            end
        end
    elseif kindName == "ship" or kindName == "zeppelin" or kindName == "tram" then
        if not forPlayer(point[4]) then
            return nil
        end
        info.atlas = atlasOf(kindInfo)
        if kindName == "tram" then
            -- It goes to a city, which is the zone as well: named once, by the game.
            info.title = format(L.POI_TRAM_TO, zoneName(point[6]))
            info.lines = linesOf(MapTooltip.Side(point[4]))
        else
            info.title = format(kindName == "ship" and L.POI_SHIP_TO or L.POI_ZEPPELIN_TO,
                place(point[5]))
            info.lines = linesOf(MapTooltip.Side(point[4]),
                MapTooltip.Detail(zoneName(point[6] or mapID)),
                point.via and MapTooltip.Note(format(L.POI_VIA, place(point.via))))
        end
        -- A click shows the map of its next stop: where it goes, or where it stops first on a
        -- round of several (clicking on from there goes round them all). Not one that stays on
        -- this map.
        local nextMap = point.viaMap or point[6]
        if module.db.travelClicks and nextMap and nextMap ~= mapID then
            info.click = function()
                ns.WorldMap.Show(nextMap)
            end
            info.clickHint = L.POI_TRAVEL_HINT
        end
    else
        info.atlas = atlasOf(kindInfo)
        info.title = L.POI_SPIRIT_HEALER
    end
    return info
end

local function listedNear(listed, x, y)
    for _, point in ipairs(listed) do
        if abs(point[2] - x) < NEAR and abs(point[3] - y) < NEAR then
            return true
        end
    end
    return false
end

local function isInstance(point)
    return point[1] == "dungeon" or point[1] == "raid"
end
internal.isInstance = isInstance

-- The instances the data places somewhere, by their entry in Lib/Instances.lua, once asked. The
-- rest (Forever dungeons whose entrance isn't known) are left to the game's own icons.
local placed

local function placedByUs(name)
    if not placed then
        placed = {}
        for _, points in pairs(internal.points) do
            for _, point in ipairs(points) do
                if isInstance(point) then
                    local instance = internal.instances[point[4]]
                    for _, key in ipairs(instance.parts or { point[4] }) do
                        local found = ns.Instances.ByName(internal.instances[key][2])
                        if found then
                            placed[found] = true
                        end
                    end
                end
            end
        end
    end
    local instance = ns.Instances.ByName(name)
    return instance ~= nil and placed[instance] == true, instance
end
internal.placedByUs = placedByUs

-- Dungeon and raid entrances the game itself has for the map (Blizzard's own entrance list, which
-- its map hides behind a CVar), for ones the data doesn't place, such as Forever's new dungeons.
-- Probe: which entrances Forever lists there is Unverified.
local function gameEntrances(mapID, listed, add)
    if not (C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap) then
        return
    end
    local db = module.db
    for _, entrance in ipairs(C_EncounterJournal.GetDungeonEntrancesForMap(mapID) or {}) do
        local x, y = entrance.position:GetXY()
        local raid = (entrance.atlasName or ""):lower():find("raid") ~= nil
        local kindInfo = KINDS[raid and "raid" or "dungeon"]
        -- Not one the data has, by place or by name: the Ruins of Lordaeron's entrance is listed
        -- on the Undercity's map, so the game's, on Tirisfal Glades, would be a second icon.
        local ours, instance = placedByUs(entrance.name)
        if db[kindInfo.show] and not listedNear(listed, x * 100, y * 100) and not ours then
            local lines = { raid and L.POI_RAID or L.POI_DUNGEON }
            if instance then
                lines[2] = MapTooltip.Detail(ns.Instances.Levels(instance))
            elseif entrance.description and entrance.description ~= "" then
                lines[2] = MapTooltip.Detail(entrance.description)
            end
            add(x, y, {
                atlas = entrance.atlasName ~= "" and entrance.atlasName or kindInfo.atlas,
                size = kindInfo.pixels * db[kindInfo.size] / 100,
                title = entrance.name,
                lines = lines,
            })
        end
    end
end

-- A point on one map (0 to 1) as a point on another that shows it: a city on its zone, or a zone
-- or city on a continent. For a city the game can't place, the place the data gives it on its
-- zone.
local function translate(fromMap, toMap, x, y)
    local tx, ty = ns.MapPins.Translate(fromMap, toMap, x, y)
    local city = internal.cities[fromMap]
    if tx or not (city and city.rect) then
        return tx, ty
    end
    local rect = city.rect
    x, y = rect[1] + (rect[2] - rect[1]) * x, rect[3] + (rect[4] - rect[3]) * y
    if city.zone == toMap then
        return x, y
    end
    return ns.MapPins.Translate(city.zone, toMap, x, y)
end
internal.translate = translate

-- A point on a map (0 to 1) in percent, to a tenth, as saved flight points and ley lines are.
function internal.percent(value)
    return floor(value * 1000 + 0.5) / 10
end

-- A capital's icon, in the middle of its own map.
local function capitalPoint(cityMap)
    return { "capital", 50, 50, cityMap }
end

-- A point listed for `fromMap`, drawn on `mapID`.
local function addFrom(fromMap, mapID, point, world, add)
    local info = pinFor(point, fromMap, world)
    if not info then
        return
    end
    local x, y = translate(fromMap, mapID, point[2] / 100, point[3] / 100)
    if x then
        add(x, y, info)
    end
end

-- How close (in percent of the map) a city's dungeon is to the city's own icon for the dungeon to
-- go in the city's tooltip instead of on top of it (the Hall of Thanes under Ironforge).
local MERGE = 2

-- A capital's icon and its dungeons, on a map outside the city.
local function addCity(cityMap, mapID, world, add, listed)
    local capital = pinFor(capitalPoint(cityMap), cityMap, world)
    local cx, cy
    if capital then
        cx, cy = translate(cityMap, mapID, 0.5, 0.5)
    end
    for _, point in ipairs(internal.points[cityMap] or {}) do
        local info = isInstance(point) and pinFor(point, cityMap, world)
        local x, y
        if info then
            x, y = translate(cityMap, mapID, point[2] / 100, point[3] / 100)
        end
        if x then
            if listed then
                listed[#listed + 1] = { point[1], x * 100, y * 100 }
            end
            if cx and abs(x - cx) * 100 < MERGE and abs(y - cy) * 100 < MERGE then
                for _, row in ipairs(info.rows) do
                    capital.lines[#capital.lines + 1] = row
                end
            else
                add(x, y, info)
            end
        end
    end
    if cx then
        add(cx, cy, capital)
    end
end

-- Zone Crossings: an arrow at each place the zone can be walked out of, turned toward where the
-- way leads, named for the zone it leads into; a click shows that zone's map.
local function addCrossings(mapID, add)
    local db = module.db
    if not db.crossings then
        return
    end
    local kindInfo = KINDS.crossing
    local look = kindInfo.styles[db.crossingIcon] or kindInfo
    local atlas, size = atlasOf(look), look.pixels * db[kindInfo.size] / 100
    local alpha = db.crossingAlpha / 100
    for _, crossing in ipairs(internal.crossings[mapID] or {}) do
        -- A fifth field (1) marks a rough path: shown only when asked for, and named as one.
        local rough = crossing[5] == 1
        if db.crossingRough or not rough then
            local to = crossing[3]
            add(crossing[1] / 100, crossing[2] / 100, {
                atlas = atlas,
                size = size,
                alpha = alpha,
                rotation = rad(crossing[4]),
                below = true, -- under a dungeon's or a flight master's icon it can't get clear of
                title = zoneName(to),
                lines = { rough and L.POI_CROSSING_ROUGH_KIND or L.POI_CROSSING },
                click = function()
                    ns.WorldMap.Show(to)
                end,
                clickHint = L.POI_CROSSING_HINT,
            })
        end
    end
end

-- A zone map: its own points, and the capitals in it with their dungeons.
local function fillZone(mapID, add)
    internal.readTaxiNodes(mapID)
    local listed = {} -- this map's dungeons and raids in the data, shown or not
    for _, point in ipairs(internal.pointsOf(mapID)) do
        if isInstance(point) then
            listed[#listed + 1] = point
        end
        local info = pinFor(point, mapID)
        if info then
            add(point[2] / 100, point[3] / 100, info)
        end
    end
    for cityMap, city in pairs(internal.cities) do
        if city.zone == mapID then
            addCity(cityMap, mapID, false, add, listed)
        end
    end
    gameEntrances(mapID, listed, add)
    internal.addSpots(mapID, false, add)
    addCrossings(mapID, add)
end

-- A continent or world map: every kind whose On Continent Maps is on, from every zone and city
-- the game can place on it.
local function fillContinent(mapID, add)
    local flights = shows(KINDS.flight, true)
    for fromMap, points in pairs(internal.allPoints()) do
        if flights then
            internal.readTaxiNodes(fromMap)
        end
        for _, point in ipairs(points) do
            -- A city's dungeons come with the city, below.
            if not (internal.cities[fromMap] and isInstance(point)) then
                addFrom(fromMap, mapID, point, true, add)
            end
        end
    end
    for cityMap in pairs(internal.cities) do
        addCity(cityMap, mapID, true, add)
    end
    internal.addSpots(mapID, true, add)
end

local function isContinent(mapID)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    return ns.WorldMap.IsContinent(info)
end
internal.isContinent = isContinent

local function fill(mapID, add)
    -- Every icon takes Ctrl+click for Blizzard's map pin on its own spot, as the game's Ctrl+click
    -- on the map drops one: a dungeon's icon takes its clicks, so the game's never got through
    -- there, and on the others the pin lands on the dock or flight master, not beside it.
    local function addPin(x, y, info)
        info.waypoint = true
        add(x, y, info)
    end
    if isContinent(mapID) then
        fillContinent(mapID, addPin)
    else
        fillZone(mapID, addPin)
    end
end

-- The part's page: its icons on the sample map, drawn by the fill that draws the real map's, from
-- the same data for the sample's zone, so each kind's checkbox, size, and opacity show as they
-- would there. Elwynn Forest has Stormwind's icon and the Stockade's, spirit healers, and its
-- zone crossings.
module.preview = {
    stage = "worldmap",
    situations = { "shift" }, -- the click hints on an icon's tooltip
    paint = function(stage, on)
        if on then
            stage.Pins("pointsOfInterest"):Draw(fill)
        end
    end,
}

local layer

internal.refresh = function()
    layer:Refresh()
end

-- The player's casts, while ley lines are shown and the character is Skyborne, the only ones who
-- can find them. Not `OnWhile`, which can't listen to one unit; this does the same from OnEnable
-- and OnOptionChanged.
local CASTER = { "player" }

local function listenForLeyLines(self)
    if self.db.leyLines ~= "off" and internal.ownKind(true) then
        self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", CASTER, internal.onCast)
    else
        self:Off("UNIT_SPELLCAST_SUCCEEDED", internal.onCast)
    end
end

-- Debug's Find New Dungeons: every dungeon or raid the game knows that the data doesn't place, so
-- Forever's new ones can be added. In chat: each entrance the game puts on a zone's map, with its
-- spot, then each one the dungeon finder lists with no entrance anywhere.
local function findDungeons()
    ns.Instances.Refresh()
    local found, seen = 0, {}
    if C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap and C_Map.GetMapInfo then
        for mapID = 1, 3000 do
            local info = C_Map.GetMapInfo(mapID)
            if info and Enum.UIMapType and info.mapType == Enum.UIMapType.Zone then
                for _, entrance in ipairs(C_EncounterJournal.GetDungeonEntrancesForMap(mapID) or {}) do
                    local name = entrance.name
                    if ns.IsText(name, true) and not placedByUs(name) then
                        local x, y = entrance.position:GetXY()
                        ns.Print(format(L.POI_FIND_ENTRANCE, name, info.name or mapID, x * 100, y * 100))
                        seen[name] = true
                        found = found + 1
                    end
                end
            end
        end
    end
    for _, instance in pairs(ns.Instances.byKey) do
        local name = ns.Instances.Name(instance)
        if name and not seen[name] and not placedByUs(name) then
            seen[name] = true
            ns.Print(format(L.POI_FIND_FINDER, name, ns.Instances.Levels(instance)))
            found = found + 1
        end
    end
    -- The Group Finder's browse list (C_LFGList activities) in its Dungeons and Raids categories.
    -- Its "Show all level ranges" box only filters what it draws, so this reads them all. Forever's
    -- new dungeons are listed here (seen in game, 2026-11-07), not in the dungeon finder above.
    if C_LFGList and C_LFGList.GetAvailableCategories and C_LFGList.GetAvailableActivities
        and C_LFGList.GetActivityInfoTable and C_LFGList.GetLfgCategoryInfo then
        -- Matched by instance ID, since its names differ from ours ("Scarlet Monastery - Library",
        -- "Hall of Thanes"); ones we know but don't place were listed just above.
        local known = {}
        for _, instance in pairs(ns.Instances.byKey) do
            if instance[1] then
                known[instance[1]] = true
            end
        end
        local wanted = { [DUNGEONS or "Dungeons"] = true, [RAIDS or "Raids"] = true }
        local categories, any = C_LFGList.GetAvailableCategories() or {}, false
        for _, categoryID in ipairs(categories) do
            local category = C_LFGList.GetLfgCategoryInfo(categoryID)
            any = any or (category and wanted[category.name]) or false
        end
        -- Names that don't match (another language's, or Forever's own) mean every category.
        for _, categoryID in ipairs(categories) do
            local category = C_LFGList.GetLfgCategoryInfo(categoryID)
            if category and (wanted[category.name] or not any) then
                for _, activityID in ipairs(C_LFGList.GetAvailableActivities(categoryID) or {}) do
                    local info = C_LFGList.GetActivityInfoTable(activityID)
                    local name = info and (info.fullName or info.shortName)
                    if ns.IsText(name, true) and not seen[name] and not known[info.mapID]
                        and not placedByUs(name) then
                        seen[name] = true
                        local low, high = info.minLevelSuggestion or 0, info.maxLevelSuggestion or 0
                        ns.Print(format(L.POI_FIND_ACTIVITY, name, category.name, low, high,
                            info.mapID or 0))
                        found = found + 1
                    end
                end
            end
        end
    end
    if found == 0 then
        ns.Print(L.POI_FIND_NONE)
    end
end

-- Debug: where the player stands and the way they face, as a row for Data/ZoneCrossings.lua's
-- `add`. The map it leads to is the one the world map shows, when that isn't the player's own.
local function crossingRow()
    local mapID, x, y = ns.WorldMap.PlayerZonePosition()
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not (mapID and ns.IsNumber(facing)) then
        ns.Print(L.POI_CROSSING_ROW_NONE)
        return
    end
    local map = ns.WorldMap.Get()
    local shown = map and map:IsShown() and map:GetMapID()
    local to = shown and ns.WorldMap.Zone(shown)
    if to == mapID then
        to = nil
    end
    ns.Print(format(L.POI_CROSSING_ROW_LINE, mapID, zoneName(mapID), x * 100, y * 100,
        to and tostring(to) or "?", floor(deg(facing) + 0.5) % 360, to and zoneName(to) or "?"))
end

ns.modules.WorldMap.debugActions = {
    {
        name = L.POI_FIND, button = L.POI_FIND_BUTTON, description = L.POI_FIND_DESC,
        debugSection = L.DEBUG_SECTION_TOOLS, whileOff = true, fn = findDungeons,
    },
    {
        name = L.POI_CROSSING_ROW, button = L.POI_CROSSING_ROW_BUTTON,
        description = L.POI_CROSSING_ROW_DESC, debugSection = L.DEBUG_SECTION_TOOLS, whileOff = true,
        fn = crossingRow,
    },
}

-- What the public API reads while this is on (API.lua's GetKnownFlightPoints, which copies it):
-- the flight points this character has seen as learned at a flight master, which Forever's own
-- map list can't say.
local flightPoints = {
    Known = function()
        return module.db.learnedNodes
    end,
}

function module:OnEnable()
    layer = layer or ns.MapPins.New(fill)
    layer:Enable()
    ns.MapPins.OnAcquire(internal.onAcquire)
    ns.MapPins.RefreshMap() -- hide Blizzard's city icons already on it
    -- A flight master's map: which flight points are learned, and new ones learned there.
    self:On("TAXIMAP_OPENED", function()
        internal.rememberLearned()
        internal.learnFlights()
    end)
    self:On("TAXIMAP_CLOSED", function() layer:Refresh() end)
    listenForLeyLines(self)
    ns.Providers.Set("flightPoints", flightPoints)
    internal.minimap()
end

function module:OnDisable()
    ns.Providers.Set("flightPoints", nil)
    layer:Disable()
    internal.minimap()
    ns.MapPins.RefreshMap() -- Blizzard's city icons back
end

function module:OnOptionChanged(key)
    if key == "leyLines" then
        listenForLeyLines(self)
    end
    internal.minimap()
    if key:find("^capital") or key:find("^dungeon") or key:find("^raid") then
        ns.MapPins.RefreshMap() -- ours and Blizzard's, both redrawn
    else
        layer:Refresh()
    end
end
