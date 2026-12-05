-- API Compatibility's Pawn: off by default. Stands in for the Pawn addon while it isn't installed, so
-- an addon made to read Pawn's stat weights and upgrades reads Item Marks' Upgrade Arrows instead.
-- It sets Pawn's globals (through Lib/StandIns.lua, never over the real ones): the saved table
-- `PawnCommon` with one scale, "Forever++", whose Values are the stat weights in use in Pawn's stat
-- names, and the functions other addons call (Pawn 2.14.13, Pawn.lua), each answering from
-- Upgrade Arrows' own scores and comparisons:
--   scales     PawnIsReady, PawnGetAllScales, PawnGetAllScalesEx, PawnDoesScaleExist,
--              PawnIsScaleVisible, PawnGetScaleLocalizedName, PawnGetScaleColor, PawnGetStatValue
--   items      PawnCanItemHaveStats, PawnGetItemData, PawnGetItemDataForInventorySlot,
--              PawnGetItemValue, PawnGetSingleValueFromItem
--   upgrades   PawnIsItemAnUpgrade, PawnIsItemIDAnUpgrade, PawnIsItemDefinitivelyAnUpgrade,
--              PawnShouldItemLinkHaveUpgradeArrow (and its Unbudgeted twin)
--   refreshing PawnInvalidateBestItems and PawnResetTooltips, which do nothing here and are
--              called when our scores change, so an addon that hooks them to redraw still does.
-- Pawn's window, its own scales, its tooltip lines, and gems aren't ours to give.
--
-- Cheap Upgrades (0.18.20, PawnLink.lua) reads PawnCommon.Scales, asks PawnIsScaleVisible and
-- PawnGetScaleLocalizedName, and values an item with PawnGetItemData's UnenchantedStats and Level
-- through PawnGetItemValue. A scale of the player's own (no Provider), shown, and the only one,
-- is the one it picks by itself. It looks each time it needs them, so nothing is set before login.
local _, ns = ...

local type, pairs, ipairs, select, wipe = type, pairs, ipairs, select, wipe
local C_Item, UnitClass, UnitName = C_Item, UnitClass, UnitName

local L = ns.L
local StandIns, ItemStats, Equipment = ns.StandIns, ns.ItemStats, ns.Equipment

local parent = ns.modules.APICompatibility
local module = parent:NewPart({
    key = "pawn", name = L.PAWNCOMPAT_TITLE, description = L.PAWNCOMPAT_DESC,
    section = L.PAWNCOMPAT_TITLE,
}, {
    pawn = false,
})

local SCALE = ns.title -- the scale's name in Pawn's list, and what it's shown as
local VERSION = 2.1413 -- Pawn's own number for the version this was read from (2.14.13)
local COLOR = "ffd100" -- the game's gold, as Pawn keeps a scale's color
-- How much of an upgrade Pawn calls an item for an empty slot: nothing to be a percentage of.
local EMPTY_SLOT = 100

-- The real Pawn's saved table or version is here.
local function taken()
    return StandIns.Taken("PawnCommon") or StandIns.Taken("PawnVersion")
end

local function upgrades()
    return ns.Providers.Get("upgrades")
end

function module:Problem()
    return taken() or upgrades() == nil
end

module.notice = {
    {
        text = L.PAWNCOMPAT_INSTALLED,
        description = L.PAWNCOMPAT_INSTALLED_DESC,
        shown = taken,
    },
    {
        text = L.PAWNCOMPAT_NEEDS,
        description = L.PAWNCOMPAT_NEEDS_DESC,
        goTo = { module = "ItemMarks", key = "upgradeArrows" },
        shown = function()
            return not taken() and upgrades() == nil
        end,
    },
    { text = L.PAWNCOMPAT_LIMITS, description = L.PAWNCOMPAT_LIMITS_DESC },
}

-- The scale ---------------------------------------------------------------------------------------
-- One table for the session, changed in place, so an addon that kept it reads today's weights.

local active = false
local scale = { Values = {}, LocalizedName = SCALE, Color = COLOR, PerCharacterOptions = {} }
local common = { Scales = {} }

-- The weights in use into the scale, and the scale into Pawn's list only while there are any.
local function readWeights()
    local provider = active and upgrades()
    local profile = provider and provider.Profile()
    wipe(scale.Values)
    if not profile then
        common.Scales[SCALE] = nil
        return
    end
    for name, value in pairs(StandIns.PawnValues(profile.weights)) do
        scale.Values[name] = value
    end
    scale.ClassID = select(3, UnitClass("player"))
    local character = UnitName("player")
    if ns.IsText(character, true) then
        scale.PerCharacterOptions[character] = { Visible = true }
    end
    common.Scales[SCALE] = scale
end

local function hasScale(name)
    return active and name == SCALE and common.Scales[SCALE] ~= nil
end

-- Items -------------------------------------------------------------------------------------------

local function valueOf(stats)
    return StandIns.PawnValue(stats, scale.Values)
end

-- An item as Pawn's item table, with the fields other addons read. Nil for something that
-- isn't gear, or that the game hasn't loaded yet.
local function itemData(link)
    if not (active and ns.IsText(link, true)) then
        return nil
    end
    local info = ItemStats.Get(link)
    if not info or info.slot == "" then
        return nil
    end
    local stats = StandIns.PawnStats(info.stats, info.slot)
    local name, _, quality, _, _, _, _, _, _, texture = C_Item.GetItemInfo(link)
    local item = {
        Link = link, PrettyLink = link, Name = name, ID = info.id, Rarity = quality, Texture = texture,
        Level = info.level, InvType = info.slot,
        Stats = stats, UnenchantedStats = stats, SocketBonusStats = {}, UnenchantedSocketBonusStats = {},
    }
    if hasScale(SCALE) then
        local value = valueOf(stats)
        item.Values = { { SCALE, value, value, false, SCALE } }
    end
    return item
end

-- Upgrade Arrows' result for a link: a table, false for what can't be an upgrade, nil for an
-- item the game hasn't loaded or while there's nothing to judge by.
local function evaluate(link)
    local provider = active and upgrades()
    if not (provider and ns.IsText(link, true)) then
        return nil
    end
    return provider.Evaluate(link)
end

-- Pawn's UpgradeInfo for a result that is an upgrade: one row, since there's one scale.
local function upgradeInfo(result)
    if not (result and result.upgrade) then
        return nil
    end
    return { {
        ScaleName = SCALE,
        LocalizedScaleName = SCALE,
        PercentUpgrade = result.percent and result.percent / 100 or EMPTY_SLOT,
    } }
end

-- Pawn's functions --------------------------------------------------------------------------------

local pawn = {}

function pawn.PawnIsReady()
    return active
end

function pawn.PawnGetAllScales()
    return hasScale(SCALE) and { SCALE } or {}
end

function pawn.PawnGetAllScalesEx()
    if not hasScale(SCALE) then
        return {}
    end
    return { { Name = SCALE, LocalizedName = SCALE, Header = SCALE, IsVisible = true, IsProvider = false } }
end

function pawn.PawnDoesScaleExist(name)
    return hasScale(name)
end

function pawn.PawnIsScaleVisible(name)
    if not hasScale(name) then
        return nil
    end
    return true
end

function pawn.PawnGetScaleLocalizedName(name)
    return name
end

function pawn.PawnGetScaleColor(name)
    if not hasScale(name) then
        return nil
    end
    return "|cff" .. COLOR, 1, 0.82, 0
end

function pawn.PawnGetStatValue(name, stat)
    if not hasScale(name) then
        return nil
    end
    return scale.Values[stat]
end

function pawn.PawnCanItemHaveStats(link)
    if not ns.IsText(link, true) then
        return false
    end
    local info = ItemStats.Get(link)
    return info ~= nil and info.slot ~= ""
end

pawn.PawnGetItemData = itemData

function pawn.PawnGetItemDataForInventorySlot(slot)
    return itemData(type(slot) == "number" and Equipment.Worn(slot) or nil)
end

-- Pawn's: the stats table, the item's level, its socket bonus, the scale, then three switches
-- (debug messages, no normalization, no reforging) that change nothing here. It gives the value
-- and what the sockets add to it, which is nothing.
function pawn.PawnGetItemValue(stats, _, _, name)
    if type(stats) ~= "table" or not hasScale(name) then
        return nil
    end
    return valueOf(stats), 0, 0
end

function pawn.PawnGetSingleValueFromItem(item, name)
    if type(item) ~= "table" or type(item.Stats) ~= "table" or not hasScale(name) then
        return nil, nil
    end
    local value = valueOf(item.Stats)
    return value, value
end

function pawn.PawnIsItemAnUpgrade(item)
    if type(item) ~= "table" then
        return nil
    end
    return upgradeInfo(evaluate(item.Link))
end

function pawn.PawnIsItemIDAnUpgrade(itemID)
    if type(itemID) ~= "number" then
        return nil
    end
    return upgradeInfo(evaluate("item:" .. itemID))
end

-- True for an upgrade, false for gear that isn't one, nil for what isn't gear or isn't loaded.
function pawn.PawnIsItemDefinitivelyAnUpgrade(link)
    local result = evaluate(link)
    if not result then
        return nil
    end
    return result.upgrade and true or false
end

-- True for an upgrade, false for anything that isn't, nil to be asked again (not loaded yet).
function pawn.PawnShouldItemLinkHaveUpgradeArrow(link)
    local result = evaluate(link)
    if result == nil then
        return nil
    end
    return result and result.upgrade and true or false
end
pawn.PawnShouldItemLinkHaveUpgradeArrowUnbudgeted = pawn.PawnShouldItemLinkHaveUpgradeArrow

function pawn.PawnInvalidateBestItems() end

function pawn.PawnResetTooltips() end

-- Telling listeners -------------------------------------------------------------------------------

-- An addon that draws Pawn's arrows hooks these two to know when to draw again. Called by their
-- global names, so a hook put over ours is what runs.
local tellChanged = ns.Frames.Coalesce(function()
    if not active then
        return
    end
    for _, name in ipairs({ "PawnInvalidateBestItems", "PawnResetTooltips" }) do
        local fn = _G[name]
        if type(fn) == "function" then
            ns.Call(fn)
        end
    end
end, 0.5, module)

local listening = false

local function listen()
    if listening then
        return
    end
    listening = true
    local had = upgrades() ~= nil
    ns.Providers.OnChanged("upgrades", function()
        if active then
            readWeights()
            tellChanged()
        end
        if had ~= (upgrades() ~= nil) then -- Upgrade Arrows turned on or off: the name's red, or not
            had = upgrades() ~= nil
            ns.RefreshSetting(parent.name)
        end
    end)
end

-- Lifecycle ---------------------------------------------------------------------------------------

function module:OnEnable()
    listen()
    if taken() then
        return -- the real Pawn: nothing of ours is set
    end
    active = true
    StandIns.Claim("PawnCommon", common)
    StandIns.Claim("PawnVersion", VERSION)
    for name, fn in pairs(pawn) do
        StandIns.Claim(name, fn)
    end
    readWeights()
end

function module:OnDisable()
    active = false
    wipe(scale.Values)
    common.Scales[SCALE] = nil
    StandIns.Release("PawnCommon")
    StandIns.Release("PawnVersion")
    for name in pairs(pawn) do
        StandIns.Release(name)
    end
end
