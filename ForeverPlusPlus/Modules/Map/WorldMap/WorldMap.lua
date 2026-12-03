-- World Map: what Forever++ adds to the world map, in one module with a part for each: Points of
-- Interest, Zone Info, Unexplored Areas, Coordinates, Game Icons, and Hide Filter Reset. Each part is in its own file and has its
-- own checkbox heading its section in Settings; they share nothing but this module.
local _, ns = ...

local ipairs, type, getmetatable = ipairs, type, getmetatable
local GetTime, IsPlayerMoving, GetCVarBool = GetTime, IsPlayerMoving, GetCVarBool

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("WorldMap", L.WORLDMAP_DESC, {
    enabled = true,
    openMap = true, -- with the OpenMap addon, every Forever++ icon from the zones beside the view's too
    fadeOpacity = 50, -- percent of the map that shows while it's faded for moving; 50 is the game's
})
module.title = L.WORLDMAP_TITLE
module.category = "map"

-- Before the parts' own, so they sit under Options at the top. Fade Map When Moving is the game's
-- own checkbox (its CVar `mapFade`); how faded is ours.
module.options = {
    { key = "mapFade", name = L.WORLDMAP_FADE, description = L.WORLDMAP_FADE_DESC, cvar = "mapFade",
        added = "2.0.0" },
    ns.Frames.OpacityOption("fadeOpacity", { name = L.WORLDMAP_FADE_OPACITY,
        description = L.WORLDMAP_FADE_OPACITY_DESC, requires = "mapFade", max = 90, added = "2.0.0" }),
}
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

-- Layout 27: Hide Filter Reset, a module of its own up to 1.10.0, becomes a part. With World Map
-- off and Hide Filter Reset on, World Map comes on with only that part, so the button stays hidden
-- and nothing else shows.
local OLDER_PARTS = { "pointsOfInterest", "zoneInfo", "unexploredAreas", "coordinates", "gameIcons" }
Store.Move(27, function(root, db)
    local presets = { off = false }
    local hide = Store.Was(root, "HideFilterReset", "enabled", true, presets) and true or false
    local map = Store.Was(root, "WorldMap", "enabled", true, presets)
    if hide and not map then
        for _, part in ipairs(OLDER_PARTS) do
            Store.Put(root, "WorldMap", part, false)
        end
        Store.Put(root, "WorldMap", "enabled", true)
    end
    Store.Put(root, "WorldMap", "hideFilterReset", hide)
    Store.Rekey(root, "HideFilterReset", "WorldMap:hideFilterReset")
    Store.MoveModule(root, "HideFilterReset", "WorldMap", {}, db)
end)
Store.ModuleMoved("HideFilterReset", { module = "WorldMap", part = "hideFilterReset",
    title = "HIDEFILTERRESET_TITLE", description = "HIDEFILTERRESET_DESC", options = {} })

-- Each part's own shared table, by its checkbox's key, for its files to share.
module.internal = {}

-- The OpenMap addon's map shows many zones at once, and ns.MapPins draws every layer's icons
-- over all of them (Quest Pins', Gathering Map's, and Townsfolk's too, not only this module's).
-- The setting is the world map's module's; its checkbox sits in Points of Interest
-- (PointsOfInterest.lua) and only shows with OpenMap installed. With this module off, the icons
-- are drawn as they are with it checked.

-- Faded Opacity ------------------------------------------------------------------------------------
-- The game fades the map to half while the player moves with it open (WorldMapMixin:OnShow gives
-- it to PlayerMovementFrameFader with .5, wow-ui-source `forever`, read 2026-12-02), and that
-- fader sets the map's alpha every frame it shows, faded or not. So no fade of ours can run beside
-- it, and giving it another number means calling Blizzard's fader from our code, which the map's
-- own OnShow would then read tainted. Instead we follow its SetAlpha: right after each one, the
-- map gets our own alpha, moving at the fader's pace toward Faded Opacity while the game would
-- fade it and toward 1 otherwise. Ours is always the last one set in a frame, so nothing flickers,
-- and at 50% the game's fade is left as it is.
local GAME_FADE = 50
local PACE = 6 -- of the way there each second: the fader's DeltaLerp of .1 a frame at 60
local STALE = 0.5 -- seconds without a SetAlpha after which the map counts as opened again
local rawSetAlpha -- the widget's own SetAlpha, under our hook
local alpha, last -- our fade's alpha, and when it was last set

local function onSetAlpha(map)
    local want = module.db.fadeOpacity
    -- Held at an alpha by someone else (Movable Windows, while the map is dragged): theirs.
    if want == GAME_FADE or not map:IsShown() or ns.Frames.HeldAlpha(map) then
        alpha = nil
        return
    end
    local now = GetTime()
    local elapsed = last and now - last or 0
    if alpha == nil or elapsed > STALE then
        alpha, elapsed = 1, 0
    end
    last = now
    local fade = IsPlayerMoving() and GetCVarBool("mapFade") and not map:IsMouseOver()
    local step = elapsed * PACE
    alpha = alpha + ((fade and want / 100 or 1) - alpha) * (step < 1 and step or 1)
    rawSetAlpha(map, alpha)
end

local function follow(map)
    local meta = getmetatable(map)
    local methods = meta and meta.__index
    rawSetAlpha = type(methods) == "table" and methods.SetAlpha or nil
    if rawSetAlpha then
        module:Hook(map, "SetAlpha", onSetAlpha)
    end
end

function module:OnEnable()
    ns.MapPins.SetSeamless(self.db.openMap)
    ns.WorldMap.WhenLoaded(follow)
end

function module:OnDisable()
    ns.MapPins.SetSeamless(true)
    ns.WorldMap.Cancel(follow)
end

function module:OnOptionChanged(key)
    if key == "openMap" then
        ns.MapPins.SetSeamless(self.db.openMap)
    end
end
