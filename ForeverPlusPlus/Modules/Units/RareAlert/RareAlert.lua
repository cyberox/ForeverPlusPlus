-- Rare Alert: says when a rare or a rare elite is near, with a sound, a line in chat naming it and
-- where it is, its name where the game shows a raid warning, and, if the player likes, the map pin
-- on its spot. Three ways find one, each an option: its nameplate showing (ns.Nameplates), the
-- player targeting it or pointing at it with the mouse, and the game marking it on the minimap (a
-- vignette, VIGNETTE_MINIMAP_UPDATED). Each mob alerts once for the minutes the player picks, known
-- by its NPC ID and by its name, so a rare found two ways alerts once. RareRules.lua holds the
-- decisions on plain values, for the offline tests.
--
-- A unit's classification, GUID, name, and state are read through ns.IsReadable, as Nameplate
-- Colors reads them: a rare whose classification or name can't be read doesn't alert, and a dead,
-- tapped, or unattackable one doesn't either. Nothing alerts in a dungeon, raid, or battleground
-- (ns.Instances.Here).
--
-- Where a rare is: a vignette's spot on the zone map is the game's (C_VignetteInfo). A unit's isn't
-- given to addons, so one found by its nameplate or the mouse is placed where the player stands,
-- a nameplate's reach from it at most.
--
-- The raid warning is ns.Frames.RaidWarning, a line of ours in its look: Blizzard's own
-- RaidWarningFrame:AddMessage would taint the frame and move the private aura anchor in combat.
--
-- **Unverified** on Forever (docs/forever-api.md): whether the Classic rares have vignettes at all,
-- which atlas they carry (VignetteKill, VignetteKillElite), and whether their objectGUID reads.
local _, ns = ...

local GetTime, type = GetTime, type
local UnitExists, UnitIsPlayer, UnitCanAttack, UnitClassification = UnitExists, UnitIsPlayer, UnitCanAttack, UnitClassification
local UnitIsDead, UnitIsTapDenied, UnitGUID, UnitName = UnitIsDead, UnitIsTapDenied, UnitGUID, UnitName
local C_VignetteInfo = C_VignetteInfo

local L = ns.L
local readable = ns.IsReadable
local WorldMap = ns.WorldMap

local module = ns.NewModule("RareAlert", L.RAREALERT_DESC, {
    enabled = false,
    nameplate = true,
    target = true, -- the target and the unit under the mouse
    vignette = true,
    eliteOnly = false,
    minutes = 10, -- before the same rare alerts again
    sound = "raidwarning", -- a key of ns.Sounds.CHOICES
    warning = true,
    pin = false, -- it takes the place of the player's own pin, so they choose it
    chat = "global",
})
module.title = L.RAREALERT_TITLE
module.group = "units"
module.added = "2.0.0"
module.quickToggle = "world"

-- Shared with RareRules.lua, which fills it.
module.internal = {}
local internal = module.internal

-- Whether this client tells of rares on the minimap: the event and the two reads.
local function hasVignettes()
    return C_VignetteInfo ~= nil and C_VignetteInfo.GetVignetteInfo ~= nil
        and C_VignetteInfo.GetVignettePosition ~= nil and ns.HasEvent("VIGNETTE_MINIMAP_UPDATED")
end

module.options = {
    { key = "nameplate", name = L.RAREALERT_NAMEPLATE, description = L.RAREALERT_NAMEPLATE_DESC },
    { key = "target", name = L.RAREALERT_TARGET, description = L.RAREALERT_TARGET_DESC },
    { key = "vignette", name = L.RAREALERT_VIGNETTE, description = L.RAREALERT_VIGNETTE_DESC,
        available = hasVignettes, needs = L.SETTINGS_NEEDS_CLIENT },
    { key = "eliteOnly", name = L.RAREALERT_ELITE_ONLY, description = L.RAREALERT_ELITE_ONLY_DESC },
    {
        key = "minutes", name = L.RAREALERT_MINUTES, description = L.RAREALERT_MINUTES_DESC,
        min = 1, max = 60, step = 1, format = ns.Text.Minutes,
    },
    ns.Sounds.Option("sound", { description = L.RAREALERT_SOUND_DESC, section = L.RAREALERT_SECTION_ALERT }),
    { key = "warning", name = L.RAREALERT_WARNING, description = L.RAREALERT_WARNING_DESC,
        section = L.RAREALERT_SECTION_ALERT },
    { key = "pin", name = L.RAREALERT_PIN, description = L.RAREALERT_PIN_DESC,
        section = L.RAREALERT_SECTION_ALERT, available = WorldMap.CanWaypoint, needs = L.SETTINGS_NEEDS_CLIENT },
    ns.ChatOption({ description = L.RAREALERT_CHAT_DESC, section = L.RAREALERT_SECTION_ALERT }),
}

-- Nameplates show only while Blizzard's enemy nameplates are on: said under Nameplates, with a
-- button, while that's on and they're off.
local enemyPlates = ns.CVars.OffNotice(module, "nameplateShowEnemies", L.PLAYERNAMEPLATES_ENEMY_OFF,
    L.RAREALERT_PLATES_OFF_DESC)
local enemyPlatesOff = enemyPlates.shown
enemyPlates.option = "nameplate"
enemyPlates.shown = function()
    return enemyPlatesOff() and module.db.nameplate
end

module.notice = {
    { text = L.RAREALERT_NOTICE, description = L.RAREALERT_NOTICE_DESC },
    enemyPlates,
}

-- The alert's line on its page, and its raid warning as a preview, with a made-up rare.
local SAMPLE_X, SAMPLE_Y = 0.452, 0.678

function module:example()
    return internal.Line("rareelite", L.RAREALERT_SAMPLE_NAME, SAMPLE_X, SAMPLE_Y)
end

module.preview = {
    stage = "frame",
    build = function(parent)
        return ns.Frames.NewRaidWarning(parent)
    end,
    paint = function(stage)
        ns.Frames.SetRaidWarning(stage.sample, internal.Title("rareelite", L.RAREALERT_SAMPLE_NAME))
    end,
}

-- Each key of internal.Keys -> GetTime() when it last alerted.
local seen = {}

-- A value read, or nil when it's secret.
local function read(value)
    if readable(value) then
        return value
    end
    return nil
end

-- The sound, the raid warning, the map pin, and the line in chat for a rare. `x` and `y` are on
-- `mapID`, nil where it isn't known.
local function alert(kind, name, mapID, x, y)
    local db = module.db
    ns.Sounds.Play(db.sound)
    if db.warning then
        ns.Frames.RaidWarning(internal.Title(kind, name))
    end
    if db.pin and mapID and x and y then
        WorldMap.SetWaypoint(mapID, x, y, name)
    end
    module:Print(internal.Line(kind, name, x, y))
end

-- Alerts for a sighting (internal.ShouldAlert's) if it should, and remembers it.
local function consider(sighting, name, where)
    local now = GetTime()
    if not internal.ShouldAlert(sighting, module.db, seen, now) then
        return
    end
    internal.Note(seen, sighting.keys, now, module.db.minutes)
    alert(sighting.kind, name, where())
end

local function inInstance()
    return ns.Instances.Here() ~= nil
end

-- A unit seen by `source` (an option's key): an NPC the client says is a rare or rare elite.
local function sightUnit(unit, source)
    if read(UnitExists(unit)) ~= true or read(UnitIsPlayer(unit)) ~= false then
        return
    end
    local kind = read(UnitClassification(unit))
    if not internal.IsRare(kind) then
        return
    end
    local name = read(UnitName(unit))
    if not ns.IsText(name, true) then
        return
    end
    local guid = UnitGUID(unit)
    consider({
        source = source,
        kind = kind,
        dead = read(UnitIsDead(unit)),
        tapped = read(UnitIsTapDenied(unit)),
        attackable = read(UnitCanAttack("player", unit)),
        instance = inInstance(),
        keys = internal.Keys(ns.IsText(guid, true) and guid or nil, name),
    }, name, WorldMap.PlayerZonePosition)
end

local plateHandlers = {
    OnAdded = function(unit)
        sightUnit(unit, "nameplate")
    end,
}

local function syncPlates()
    if module.enabled and module.db.nameplate then
        ns.Nameplates.Register(module, plateHandlers)
    else
        ns.Nameplates.Unregister(module)
    end
end

module:OnWhile("target", {
    PLAYER_TARGET_CHANGED = function()
        sightUnit("target", "target")
    end,
    UPDATE_MOUSEOVER_UNIT = function()
        sightUnit("mouseover", "target")
    end,
})

-- A vignette's spot on the zone the player is in, or nil.
local function vignetteSpot(guid)
    local mapID = WorldMap.PlayerZonePosition()
    if not mapID then
        return nil
    end
    local position = C_VignetteInfo.GetVignettePosition(guid, mapID)
    local x, y = position and read(position.x), position and read(position.y)
    if not (ns.IsNumber(x) and ns.IsNumber(y)) then
        return mapID
    end
    return mapID, x, y
end

-- A vignette that came onto the minimap: a rare when its object is a creature, or its art a kill.
module:OnWhile(function(db)
    return db.vignette and hasVignettes()
end, {
    VIGNETTE_MINIMAP_UPDATED = function(_, guid, onMinimap)
        if read(onMinimap) ~= true or not ns.IsText(guid, true) then
            return
        end
        local info = C_VignetteInfo.GetVignetteInfo(guid)
        if type(info) ~= "table" then
            return
        end
        local name = read(info.name)
        if not ns.IsText(name, true) then
            return
        end
        local object = ns.IsText(info.objectGUID, true) and info.objectGUID or nil
        consider({
            source = "vignette",
            kind = internal.VignetteKind(internal.GuidKind(object), read(info.atlasName)),
            dead = read(info.isDead),
            instance = inInstance(),
            keys = internal.Keys(object, name),
        }, name, function()
            return vignetteSpot(guid)
        end)
    end,
})

-- Debug's Preview Alert: a made-up rare's sound, raid warning, and line, with nothing remembered
-- and no map pin (it has no map).
module.debugActions = {
    {
        name = L.RAREALERT_TEST, button = L.RAREALERT_TEST_BUTTON,
        description = L.RAREALERT_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS,
        fn = function()
            alert("rareelite", L.RAREALERT_SAMPLE_NAME, nil, SAMPLE_X, SAMPLE_Y)
        end,
    },
}

function module:OnEnable()
    syncPlates()
end

function module:OnDisable()
    ns.Nameplates.Unregister(self)
end

-- Picking a sound plays it, as every Sound dropdown's description says.
function module:OnOptionChanged(key)
    if key == "nameplate" then
        syncPlates()
    elseif key == "sound" then
        ns.Sounds.Play(self.db.sound)
    end
end
