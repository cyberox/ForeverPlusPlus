-- Other Addons' Auctionator: off by default. Stands in for the Auctionator addon while it isn't
-- installed, so an addon made to read Auctionator's prices reads Auction House's Auction Prices
-- instead. It sets the global `Auctionator` (through Lib/StandIns.lua, never over the real one)
-- with the price half of Auctionator's public API, `Auctionator.API.v1` (Auctionator 358,
-- Source/API/v1): an item's price, its age in days, whether there is one, the vendor's price, the
-- disenchant value, and RegisterForDBUpdate. Searches and shopping lists aren't ours to give, so
-- those functions are absent.
--
-- Cheap Upgrades (0.18.20) reads no price from that API. It takes Auctionator's scan as it
-- finishes, from three things inside Auctionator, which are here for it:
--   Auctionator.EventBus:Register(listener, { Auctionator.IncrementalScan.Events.ScanComplete }),
--     told with the scan's browse results, which our own scan gives when it has run to its end;
--   Auctionator.State.FullScanFrameRef:CanInitiate() and :InitiateScan(), which its Scan button
--     calls when Auctionator is there. Auctionator's sends C_AuctionHouse.ReplicateItems, and so
--     does this, so the button does what it did.
-- It registers at its own login, which comes before ours, so the global is set as this file
-- loads when the saved file says the part is on, and taken away again at login if it isn't.
local _, ns = ...

local type, error, time, floor = type, error, time, math.floor
local C_Item, C_AuctionHouse = C_Item, C_AuctionHouse

local L = ns.L
local Prices, StandIns = ns.Prices, ns.StandIns

local parent = ns.modules.OtherAddons
local KEY = "auctionator"
local module = parent:NewPart({
    key = KEY, name = L.AUCTIONATORCOMPAT_TITLE, description = L.AUCTIONATORCOMPAT_DESC,
    section = L.AUCTIONATORCOMPAT_TITLE,
}, {
    [KEY] = false,
})

local GLOBAL = "Auctionator"

-- The real Auctionator is here, so there's nothing to stand in for; or there are no prices to give.
function module:Problem()
    return StandIns.Taken(GLOBAL) or not Prices.Available()
end

module.notice = {
    {
        text = L.AUCTIONATORCOMPAT_INSTALLED,
        description = L.AUCTIONATORCOMPAT_INSTALLED_DESC,
        shown = function()
            return StandIns.Taken(GLOBAL)
        end,
    },
    {
        text = L.AUCTIONPRICES_NEEDED,
        description = L.AUCTIONATORCOMPAT_NO_PRICES_DESC,
        goTo = { module = "AuctionHouse", key = "auctionPrices" },
        shown = function()
            return not StandIns.Taken(GLOBAL) and not Prices.Available()
        end,
    },
    { text = L.AUCTIONATORCOMPAT_LIMITS, description = L.AUCTIONATORCOMPAT_LIMITS_DESC },
}

-- The stand-in ------------------------------------------------------------------------------------
-- One table for the session, so an addon that kept it, or registered on its bus, before a profile
-- switch turned the part off and on is still heard after. While the part is off every
-- function answers as Auctionator does with no data: nil.

local active = false
local bus = StandIns.NewBus()
local EVENTS = {
    ScanComplete = "forever_plus_plus_scan_complete",
    PricesProcessed = "forever_plus_plus_prices_processed",
}

local api = {}

-- Auctionator raises an error for a call made wrong, and so do we, so a caller's mistake shows
-- the same with either.
local function verify(callerID, ok, usage)
    if type(callerID) ~= "string" or callerID == "" then
        error("Invalid callerID. Use the name of your add-on.", 3)
    end
    if not ok then
        error("Contact the maintainer of " .. callerID .. " to resolve this problem. Details: Usage "
            .. usage, 3)
    end
end

local function itemOf(link)
    return C_Item and C_Item.GetItemInfoInstant and (C_Item.GetItemInfoInstant(link)) or nil
end

local function price(itemID)
    if not (active and type(itemID) == "number") then
        return nil
    end
    local copper, seenAt = Prices.Auction(itemID)
    if type(copper) ~= "number" or copper <= 0 then
        return nil
    end
    return copper, seenAt
end

local function age(itemID)
    local copper, seenAt = price(itemID)
    return copper and StandIns.AuctionAge(seenAt, time()) or nil
end

local function vendor(item)
    local copper = active and Prices.Vendor(item)
    return type(copper) == "number" and copper > 0 and copper or nil
end

-- What an item's disenchant materials sell for at auction on average, nil for an item that
-- can't be disenchanted or whose materials have no price.
local function disenchant(item)
    if not (active and C_Item and C_Item.GetItemInfo) then
        return nil
    end
    local _, _, quality, itemLevel, _, _, _, _, equipLoc, _, _, classID = C_Item.GetItemInfo(item)
    if type(quality) ~= "number" or type(itemLevel) ~= "number" then
        return nil
    end
    local outcomes = ns.Disenchant.ForItem(classID, quality, equipLoc, itemLevel)
    if not outcomes then
        return nil
    end
    local total = ns.Disenchant.Value(outcomes, function(itemID)
        return (price(itemID))
    end)
    return total > 0 and floor(total) or nil
end

function api.GetAuctionPriceByItemID(callerID, itemID)
    verify(callerID, type(itemID) == "number", "Auctionator.API.v1.GetAuctionPriceByItemID(string, number)")
    return (price(itemID))
end

function api.GetAuctionPriceByItemLink(callerID, itemLink)
    verify(callerID, type(itemLink) == "string", "Auctionator.API.v1.GetAuctionPriceByItemLink(string, string)")
    return (price(itemOf(itemLink)))
end

function api.GetAuctionAgeByItemID(callerID, itemID)
    verify(callerID, type(itemID) == "number", "Auctionator.API.v1.GetAuctionAgeByItemID(string, number)")
    return age(itemID)
end

function api.GetAuctionAgeByItemLink(callerID, itemLink)
    verify(callerID, type(itemLink) == "string", "Auctionator.API.v1.GetAuctionAgeByItemLink(string, string)")
    return age(itemOf(itemLink))
end

function api.IsAuctionDataExactByItemID(callerID, itemID)
    verify(callerID, type(itemID) == "number", "Auctionator.API.v1.IsAuctionDataExactByItemID(string, number)")
    return price(itemID) ~= nil
end

function api.IsAuctionDataExactByItemLink(callerID, itemLink)
    verify(callerID, type(itemLink) == "string", "Auctionator.API.v1.IsAuctionDataExactByItemLink(string, string)")
    return price(itemOf(itemLink)) ~= nil
end

function api.GetVendorPriceByItemID(callerID, itemID)
    verify(callerID, type(itemID) == "number", "Auctionator.API.v1.GetVendorPriceByItemID(string, number)")
    return vendor(itemID)
end

function api.GetVendorPriceByItemLink(callerID, itemLink)
    verify(callerID, type(itemLink) == "string", "Auctionator.API.v1.GetVendorPriceByItemLink(string, string)")
    return vendor(itemLink)
end

function api.GetDisenchantPriceByItemID(callerID, itemID)
    verify(callerID, type(itemID) == "number", "Auctionator.API.v1.GetDisenchantPriceByItemID(string, number)")
    return disenchant(itemID)
end

function api.GetDisenchantPriceByItemLink(callerID, itemLink)
    verify(callerID, type(itemLink) == "string", "Auctionator.API.v1.GetDisenchantPriceByItemLink(string, string)")
    return disenchant(itemLink)
end

function api.RegisterForDBUpdate(callerID, callback)
    verify(callerID, type(callback) == "function", "Auctionator.API.v1.RegisterForDBUpdate(string, function)")
    bus:Register({
        ReceiveEvent = function()
            callback()
        end,
    }, { EVENTS.PricesProcessed, EVENTS.ScanComplete })
end

local standIn = {
    API = { v1 = api },
    EventBus = bus,
    IncrementalScan = { Events = EVENTS },
    FullScan = { Events = EVENTS },
    State = {
        -- Cheap Upgrades' Scan button, with Auctionator there (see the top of the file).
        FullScanFrameRef = {
            CanInitiate = function()
                return active and C_AuctionHouse ~= nil and C_AuctionHouse.ReplicateItems ~= nil
            end,
            InitiateScan = function(self)
                if self:CanInitiate() then
                    C_AuctionHouse.ReplicateItems()
                end
            end,
        },
    },
}

-- Telling listeners -------------------------------------------------------------------------------

-- Prices change with every page of a browse, so the listeners hear once it has settled.
local tellPrices = ns.Frames.Coalesce(function()
    if active then
        bus:Fire(EVENTS.PricesProcessed)
    end
end, 1, module)

local listening = false

local function listen()
    if listening then
        return
    end
    listening = true
    local had = Prices.Available()
    Prices.OnChanged(function()
        if active and bus:Heard(EVENTS.PricesProcessed) then
            tellPrices()
        end
        if had ~= Prices.Available() then -- Auction Prices turned on or off: the name's red, or not
            had = Prices.Available()
            ns.RefreshSetting(parent.name)
        end
    end)
    -- Our scan is the browse of everything that Auctionator's own scan is, so its results are
    -- the rows a listener to Auctionator's expects: { itemKey, minPrice, totalQuantity, ... }.
    Prices.OnScanned(function()
        if active and bus:Heard(EVENTS.ScanComplete) and C_AuctionHouse and C_AuctionHouse.GetBrowseResults then
            bus:Fire(EVENTS.ScanComplete, C_AuctionHouse.GetBrowseResults())
        end
    end)
end

-- Lifecycle ---------------------------------------------------------------------------------------

-- Before login, for an addon that looks for Auctionator at its own (see the top of the file).
-- The saved variables are loaded by now (the TOC's LoadSavedVariablesFirst).
-- The module is on unless the saved file says off.
if ns.Store.SavedOn(_G.ForeverPlusPlusDB, _G.ForeverPlusPlusCharDB, parent.name, KEY, true) then
    StandIns.Claim(GLOBAL, standIn)
end

function module:OnLoad()
    if not (self.db.enabled and ns.PartOn(parent, KEY)) then
        StandIns.Release(GLOBAL) -- the saved file said on, and the profile in use says off
    end
end

function module:OnEnable()
    listen()
    active = StandIns.Claim(GLOBAL, standIn)
end

function module:OnDisable()
    active = false
    StandIns.Release(GLOBAL)
end
