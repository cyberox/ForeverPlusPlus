-- Game Icons, a part of World Map: how big and how solid the game's own icons on the world map
-- are, a slider per kind, and the size of the player's arrow and the group's dots.
--
-- A pin's scale is Blizzard's to set (MapCanvasPinMixin:ApplyCurrentScale: the pin's own limits
-- times the map's global pin scale), and the map then places the pin by that scale
-- (MapCanvasMixin:ApplyPinPosition divides the offsets by pin:GetScale()). So we hook each pin's
-- own SetScale and set ours, Blizzard's times the player's percent, right after it with the
-- widget's raw method: Blizzard's placing that follows reads our scale and lands the pin where it
-- belongs. SetAlpha the same way. Nothing of Blizzard's is called or written to.
--
-- The player's arrow and the group's dots aren't pins of their own but one frame over the whole
-- map (GroupMembersPinTemplate, a UnitPositionFrame), sized by GroupMembersPinMixin's
-- SynchronizePinSizes: after it runs we set each unit's size again with the widget's SetPinSize.
local _, ns = ...

local ipairs, pairs, type = ipairs, pairs, type
local getmetatable, setmetatable = getmetatable, setmetatable
local InCombatLockdown = InCombatLockdown

local L = ns.L

-- Each kind of icon, with the templates the world map makes its pins from
-- (Blizzard_SharedMapDataProviders, build 1.60.1.71139), and the settings its sliders keep.
local KINDS = {
    { key = "Quest", name = L.GAMEICONS_QUESTS,
        templates = { "QuestPinTemplate", "BonusObjectivePinTemplate", "ThreatObjectivePinTemplate" } },
    { key = "Giver", name = L.GAMEICONS_GIVERS,
        templates = { "QuestOfferPinTemplate", "QuestHubPinTemplate" } },
    { key = "Pin", name = L.GAMEICONS_PIN,
        templates = { "WaypointLocationPinTemplate", "SuperTrackWaypointPinTemplate" } },
    { key = "Flight", name = L.GAMEICONS_FLIGHTS, templates = { "FlightPointPinTemplate" } },
    { key = "Dungeon", name = L.GAMEICONS_DUNGEONS, templates = { "DungeonEntrancePinTemplate" } },
    { key = "Town", name = L.GAMEICONS_TOWNS,
        templates = { "AreaPOIPinTemplate", "AreaPOIEventPinTemplate", "GossipPinTemplate",
            "MapLinkPinTemplate" } },
    { key = "Rare", name = L.GAMEICONS_RARES,
        templates = { "VignettePinTemplate", "VignettePinPOIButtonTemplate" } },
    { key = "Corpse", name = L.GAMEICONS_CORPSE,
        templates = { "CorpsePinTemplate", "DeathReleasePinTemplate",
            "SelectableGraveyardPinTemplate" } },
}
local GROUP_TEMPLATE = "GroupMembersPinTemplate"

local defaults = { gameIcons = false, gamePlayerSize = 100, gameGroupSize = 100 }
local byTemplate = {} -- template -> its kind
for _, kind in ipairs(KINDS) do
    kind.size, kind.alpha = "game" .. kind.key .. "Size", "game" .. kind.key .. "Alpha"
    defaults[kind.size], defaults[kind.alpha] = 100, 100
    for _, template in ipairs(kind.templates) do
        byTemplate[template] = kind
    end
end

local module = ns.modules.WorldMap:NewPart({
    key = "gameIcons", name = L.GAMEICONS_TITLE, description = L.GAMEICONS_DESC,
    section = L.GAMEICONS_TITLE, added = "2.0.0",
}, defaults)

local options = {}
for _, kind in ipairs(KINDS) do
    options[#options + 1] = ns.Frames.ScaleOption(kind.size, {
        name = kind.name, description = L.MAPPINS_SIZE_DESC, section = L.MAPPINS_SIZE })
end
options[#options + 1] = ns.Frames.ScaleOption("gamePlayerSize", {
    name = L.GAMEICONS_PLAYER, description = L.MAPPINS_SIZE_DESC, section = L.MAPPINS_SIZE })
options[#options + 1] = ns.Frames.ScaleOption("gameGroupSize", {
    name = L.GAMEICONS_GROUP, description = L.MAPPINS_SIZE_DESC, section = L.MAPPINS_SIZE })
for _, kind in ipairs(KINDS) do
    options[#options + 1] = ns.Frames.OpacityOption(kind.alpha, {
        name = kind.name, description = L.MAPPINS_OPACITY_DESC, section = L.MAPPINS_OPACITY })
end
module:AddOptions(options)

-- Pins ----------------------------------------------------------------------------------------

local weak = { __mode = "k" }
local seen = setmetatable({}, weak) -- pin -> its kind, for each pin we've hooked
local baseScale = setmetatable({}, weak) -- pin -> the scale Blizzard last gave it
local baseAlpha = setmetatable({}, weak) -- pin -> the alpha Blizzard last gave it
local groupPin -- the one frame that draws the player's arrow and the group's dots

-- A frame's own widget method, under any hook on the frame: calling pin:SetScale from a hook of
-- SetScale would run the hook again.
local function widget(frame, method)
    local meta = getmetatable(frame)
    local methods = meta and meta.__index
    return type(methods) == "table" and methods[method] or nil
end

-- A pin the game protects can't be sized or faded in combat; it stays as Blizzard has it until
-- the map next sets it.
local function locked(pin)
    return InCombatLockdown() and pin:IsProtected()
end

-- The player's percent for a pin as a factor: 1 while the part is off.
local function factor(pin, setting)
    return module.enabled and module.db[seen[pin][setting]] / 100 or 1
end

-- After Blizzard sets a pin's scale: ours over it. Blizzard places the pin next, by the scale it
-- reads back, so the place needs nothing from us.
local function onSetScale(pin, scale)
    baseScale[pin] = scale
    local by = factor(pin, "size")
    if by ~= 1 and type(scale) == "number" and not locked(pin) then
        widget(pin, "SetScale")(pin, scale * by)
    end
end

local function onSetAlpha(pin, alpha)
    baseAlpha[pin] = alpha
    local by = factor(pin, "alpha")
    if by ~= 1 and type(alpha) == "number" and not locked(pin) then
        widget(pin, "SetAlpha")(pin, alpha * by)
    end
end

-- A pin as its settings say now, outside Blizzard's own sizing: when we first see it, and when a
-- slider moves. The pin is anchored by offsets in its own scale, so a new scale takes new offsets
-- to stay on the same spot.
local function apply(pin)
    if locked(pin) then
        return
    end
    local setScale, setAlpha = widget(pin, "SetScale"), widget(pin, "SetAlpha")
    local old, new = pin:GetScale(), baseScale[pin] * factor(pin, "size")
    if setScale and new > 0 and old > 0 and new ~= old then
        setScale(pin, new)
        local point, relativeTo, relativePoint, x, y = pin:GetPoint(1)
        if point and type(x) == "number" and type(y) == "number" then
            pin:SetPoint(point, relativeTo, relativePoint, x * old / new, y * old / new)
        end
    end
    if setAlpha then
        setAlpha(pin, baseAlpha[pin] * factor(pin, "alpha"))
    end
end

-- The percent a unit's arrow or dot is drawn at: its slider's while the part is on (`on`).
local function unitPercent(unit, on)
    if not on then
        return 100
    end
    return unit == "player" and module.db.gamePlayerSize or module.db.gameGroupSize
end

-- The player's arrow and the group's dots, after Blizzard sizes them: its own sizes (the data
-- provider's) times the player's percents.
local function syncSizes(pin)
    local provider, map = pin.dataProvider, pin:GetMap()
    if not (provider and map and provider.EnumerateUnitPinSizes) or locked(pin) then
        return
    end
    local on, scale = module.enabled, map:GetCanvasScale()
    for unit, size in provider:EnumerateUnitPinSizes() do
        if provider:ShouldShowUnit(unit) then
            pin:SetPinSize(unit, size * unitPercent(unit, on) / 100 / scale)
        end
    end
end

-- The part's page: the sample map's player arrow at Player Arrow's size. The sample has none of
-- Blizzard's other icons to size.
module.preview = {
    stage = "worldmap",
    situations = {}, -- no key changes the arrow
    paint = function(stage, on)
        stage.SetPlayerSize(stage.PLAYER_SIZE * unitPercent("player", on) / 100)
    end,
}

-- Whether every slider is where Blizzard has things: nothing to hook until one moves.
local function idle()
    local db = module.db
    for key in pairs(defaults) do
        if db[key] ~= 100 then
            return false
        end
    end
    return true
end

-- Takes on a pin of a kind we size, the first time it's seen: what Blizzard gave it is read
-- before anything of ours is set.
local function adopt(pin, kind)
    if seen[pin] or not (pin.GetScale and pin.GetAlpha) then
        return
    end
    seen[pin] = kind
    baseScale[pin], baseAlpha[pin] = pin:GetScale(), pin:GetAlpha()
    module:Hook(pin, "SetScale", onSetScale)
    module:Hook(pin, "SetAlpha", onSetAlpha)
    apply(pin)
end

local function adoptGroup(pin)
    if groupPin ~= pin then
        groupPin = pin
        module:Hook(pin, "SynchronizePinSizes", syncSizes)
        syncSizes(pin)
    end
end

local function adoptTemplate(map, template)
    local kind = byTemplate[template]
    if not (kind or template == GROUP_TEMPLATE) or not map.EnumeratePinsByTemplate then
        return
    end
    for pin in map:EnumeratePinsByTemplate(template) do
        if kind then
            adopt(pin, kind)
        else
            adoptGroup(pin)
        end
    end
end

-- After the world map acquires a pin of its own (ns.MapPins.OnAcquire, which can't come off).
local function onAcquire(map, template)
    if module.enabled and not idle() then
        adoptTemplate(map, template)
    end
end

-- Every pin on the map now, and each we know as the sliders say.
local function refresh(map)
    if not idle() then
        for template in pairs(byTemplate) do
            adoptTemplate(map, template)
        end
        adoptTemplate(map, GROUP_TEMPLATE)
    end
    for pin in pairs(seen) do
        apply(pin)
    end
    if groupPin then
        syncSizes(groupPin)
    end
end

function module:OnOptionChanged()
    ns.WorldMap.WhenLoaded(refresh)
end

function module:OnEnable()
    ns.MapPins.OnAcquire(onAcquire)
    ns.WorldMap.WhenLoaded(refresh)
end

-- Off: every pin back as Blizzard had it, and forgotten, since its scale and alpha change unseen
-- while our hooks are quiet. `factor` is 1 by now.
function module:OnDisable()
    ns.WorldMap.Cancel(refresh)
    for pin in pairs(seen) do
        apply(pin)
        seen[pin], baseScale[pin], baseAlpha[pin] = nil, nil, nil
    end
    if groupPin then
        syncSizes(groupPin)
        groupPin = nil
    end
end
