-- World Map: what Forever++ adds to the world map, in one module with a part for each: Points of
-- Interest, Zone Info, Unexplored Areas, and Coordinates. Each part is in its own file and has its
-- own checkbox heading its section in Settings; they share nothing but this module.
local _, ns = ...

local ipairs = ipairs

local L = ns.L

local module = ns.NewModule("WorldMap", L.WORLDMAP_DESC, {
    enabled = true,
    openMap = true, -- with the OpenMap addon, every Forever++ icon from the zones beside the view's too
})
module.title = L.WORLDMAP_TITLE
module.category = "map"
-- Zone Info's dungeons and all four professions only while the detail key is held, and Points of
-- Interest's zone crossings.
module.presets = { developer = { options = {
    zoneDungeons = "key", fishing = "key", herbs = "key", ore = "key", skinning = "key",
    crossings = true,
} } }
module.added = "0.8.0"

-- Before 0.8.0 each part was a module of its own. World Map is on if any of them was, each part's
-- checkbox is its old module's, and its options and data (learned flight points, ley lines found,
-- the player's own coordinate settings) come along.
local MOVED = {
    { "PointsOfInterest", "pointsOfInterest", { "dungeons", "dungeonSize", "dungeonsWorld", "raids",
        "raidSize", "raidsWorld", "capitals", "capitalSize", "capitalsWorld", "flightMasters",
        "flightSize", "flightMastersWorld", "ships", "shipSize", "shipsWorld", "zeppelins",
        "zeppelinSize", "zeppelinsWorld", "spiritHealers", "spiritSize", "spiritHealersWorld",
        "otherFaction", "leyLines", "leyLineSize", "leyLinesWorld", "chat", "learnedNodes",
        "leyLineSpots" } },
    { "ZoneInfo", "zoneInfo", { "corner", "hover", "hideLabel", "levels", "faction",
        zoneDungeons = "dungeons", "detailKey", "fishing", "herbs", "ore", "skinning", "scale" } },
    { "UnexploredAreas", "unexploredAreas", { "tint", "tintStrength", "tintColor" } },
    { "Coordinates", "coordinates", { "player", "cursor", "tenths", "minimap", "titleBar", "saved" } },
}

ns.Migrate(1, function(db)
    local saved = db.modules or {}
    local db
    for _, moved in ipairs(MOVED) do
        local name, toggle, keys = moved[1], moved[2], moved[3]
        local old = saved[name]
        if old then
            if not db then
                db = saved.WorldMap or {}
                saved.WorldMap = db
                db.enabled = false
            end
            ns.MoveSettings(old, db, keys)
            db[toggle] = old.enabled ~= false
            db.enabled = db.enabled or db[toggle]
            saved[name] = nil
        end
    end
end)

-- 0.8.4's Coordinates forced Blizzard's map coordinate CVars on and kept the player's own values
-- in `saved`. 0.9.0 dropped the key without putting them back, so do it here (after the step
-- above has moved `saved` into WorldMap).
ns.Migrate(1, function(db)
    local old = db.modules and db.modules.WorldMap
    if old and type(old.saved) == "table" then
        local saved = old.saved
        old.saved = nil
        ns.CVars.RestoreAll(saved)
    end
end)

-- Each part's own shared table, by its checkbox's key, for its files to share.
module.internal = {}

-- The OpenMap addon's map shows many zones at once, and ns.MapPins draws every layer's icons
-- over all of them (Quest Pins', Gathering Map's, and Townsfolk's too, not only this module's).
-- The checkbox is here since this is the world map's module, and only shows with OpenMap
-- installed. With this module off, the icons are drawn as they are with it checked.
module.options = {
    {
        key = "openMap", name = L.WORLDMAP_OPENMAP, description = L.WORLDMAP_OPENMAP_DESC, added = "1.10.0",
        shown = function()
            return ns.WorldMap.OpenMap() ~= nil
        end,
    },
}

function module:OnEnable()
    ns.MapPins.SetSeamless(self.db.openMap)
end

function module:OnDisable()
    ns.MapPins.SetSeamless(true)
end

function module:OnOptionChanged(key)
    if key == "openMap" then
        ns.MapPins.SetSeamless(self.db.openMap)
    end
end
