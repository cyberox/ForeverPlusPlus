-- Auction House's Auction Prices (Item Tooltips' `auction` part up to 1.10.0): shows the lowest
-- buyout in item tooltips, under the sell price, with how long ago it was seen. Like the sell
-- price, it counts the stack (Shift for one), or the other way round, and sits where Item
-- Tooltips' Alignment puts a price (ns.ItemTooltip.Style). Its prices are every module's through
-- ns.Prices: the Professions module's Crafting Costs and Bundle Costs read them there. The
-- auction house scan that finds them is in Scan.lua, which shares this part and its saved prices
-- through `internal.auction`.
local _, ns = ...

local pairs, format, time = pairs, string.format, time
local GetTime = GetTime
local GetRealmName, UnitFactionGroup = GetRealmName, UnitFactionGroup
local C_Item, Enum = C_Item, Enum

local L = ns.L
local ItemTooltip = ns.ItemTooltip

local auctionHouse = ns.modules.AuctionHouse
local module = auctionHouse:NewPart({
    key = "auctionPrices", name = L.AUCTIONPRICES_TITLE, description = L.AUCTIONPRICES_DESC,
    section = L.AUCTIONPRICES_TITLE,
}, {
    auctionColor = "gold",
    hideJunk = false, -- no price on gray items (they do sell at auction on Forever)
    -- "price" (beside the auction price), "right" or "inline" (a line of its own, placed as the
    -- price line's alignment places a value), or "off"
    scanAge = "right",
    scanAgeColor = "age", -- "age" (green when fresh to red when old), "gray", "white", or "gold"
    scanAgeRedHours = 12, -- hours old at which "age" is fully red
    scanOnOpen = true,
    scanInterval = 15, -- minutes between automatic scans (15 is what Auctionator waits)
    scanButton = false, -- a button in the auction house's title bar that scans now
    auctionator = false, -- Auctionator's prices instead of our scans, while it's loaded
    scanChat = "global",
    -- Data, not settings: it isn't in the options.
    -- Per auction house ("Realm-Faction"): { scannedAt = time(), items = { [itemID] =
    -- ns.Prices.Pack(copper, seenAt) } }. scannedAt is the last full scan and decides when to scan
    -- again; seenAt is when that item's price was last seen, which the tooltip's age shows, since
    -- an item missing from a scan keeps its older price.
    houses = {},
})

-- What Scan.lua shares with this file: the part, its auction house, and the calls between them.
local auction = { part = module }
auctionHouse.internal.auction = auction
module.chatKey = "scanChat"
-- No price on gray items in Developer's Defaults.
module.presets = { developer = { options = { hideJunk = true } } }
-- A stack of Linen Cloth's tooltip with this part's price line, in this part's band: the tooltip
-- is one part of Auction House, not the whole module, so it isn't the page's preview. A crate is
-- in its item dropdown for Bundle Costs' prices beside each bundle, since a page shows the item
-- tooltip once.
module.preview = { stage = "itemtooltip", start = { item = ns.Previews.ITEM.cloth } }

local unpackPrice = ns.Prices.Unpack

-- Layout version 4 saves each price as one short string instead of a table. Houses saved before
-- 0.7.0 kept `prices` (copper by item) with only the house's scan time; they become items seen then.
-- The prices were Item Tooltips' data then, and up to layout 40.
ns.Migrate(4, function(db)
    local houses = db.data and db.data.ItemTooltips and db.data.ItemTooltips.houses
    for _, house in pairs(houses or {}) do
        ns.Prices.PackHouse(house)
    end
end)

-- The price line, then its age, then scanning, then Chat Messages.
module:AddOptions({
    ns.Colors.Option("auctionColor", ItemTooltip.COLOR_CHOICES, {
        name = L.PRICE_COLOR, description = L.PRICE_COLOR_DESC,
    }),
    { key = "hideJunk", name = L.AUCTIONPRICES_JUNK, description = L.AUCTIONPRICES_JUNK_DESC, added = "1.0.1" },
    {
        key = "scanAge", name = L.AUCTIONPRICES_SCAN_AGE, description = L.AUCTIONPRICES_SCAN_AGE_DESC,
        changed = "1.10.0",
        choices = {
            { "right", L.TOOLTIP_ALIGN_RIGHT },
            { "inline", L.TOOLTIP_ALIGN_INLINE },
            { "price", L.AUCTIONPRICES_SCAN_AGE_PRICE },
            { "off", L.AUCTIONPRICES_SCAN_AGE_OFF },
        },
    },
    ns.Colors.Option("scanAgeColor", {
        -- By age, green to red: a rule, its square those colors.
        { "age", L.AUCTIONPRICES_SCAN_AGE_COLOR_AGE, rule = { { 0, 1, 0 }, { 1, 1, 0 }, { 1, 0, 0 } } },
        ItemTooltip.COLOR_CHOICES[1], ItemTooltip.COLOR_CHOICES[2], ItemTooltip.COLOR_CHOICES[3],
    }, {
        name = L.AUCTIONPRICES_SCAN_AGE_COLOR, description = L.AUCTIONPRICES_SCAN_AGE_COLOR_DESC,
        requires = "scanAge",
    }),
    {
        key = "scanAgeRedHours", name = L.AUCTIONPRICES_SCAN_AGE_RED,
        description = L.AUCTIONPRICES_SCAN_AGE_RED_DESC, requires = "scanAge",
        shown = function(db) return db.scanAgeColor == "age" end,
        min = 1, max = 48, step = 1, format = ns.Text.Hours,
    },
    { key = "scanOnOpen", name = L.AUCTIONPRICES_SCAN_ON_OPEN, description = L.AUCTIONPRICES_SCAN_ON_OPEN_DESC },
    {
        key = "scanInterval", name = L.AUCTIONPRICES_SCAN_INTERVAL,
        description = L.AUCTIONPRICES_SCAN_INTERVAL_DESC, requires = "scanOnOpen", added = "1.7.0",
        min = 15, max = 120, step = 15, format = ns.Text.Minutes,
    },
    {
        key = "scanButton", name = L.AUCTIONPRICES_SCAN_BUTTON_OPTION,
        description = L.AUCTIONPRICES_SCAN_BUTTON_DESC, added = "1.7.0",
    },
    {
        key = "auctionator", name = L.AUCTIONPRICES_AUCTIONATOR, description = L.AUCTIONPRICES_AUCTIONATOR_DESC,
        available = ns.Prices.AuctionatorLoaded, added = "1.0.0-beta.1",
        needs = L.SETTINGS_NEEDS_ADDON:format("Auctionator"),
    },
    ns.ChatOption({ key = "scanChat", description = L.AUCTIONPRICES_CHAT_DESC }),
})

-- The auction house this character sees. Realms share one per faction. Kept once found, since
-- every item tooltip asks and neither changes while logged in.
local houseData

local function house()
    if houseData then
        return houseData
    end
    local faction = UnitFactionGroup("player")
    local key = format("%s-%s", GetRealmName(), faction or "")
    local data = module.db.houses[key]
    if not (data and data.items) then
        data = { scannedAt = 0, items = {} } -- first visit to this auction house
        module.db.houses[key] = data
    end
    if faction then
        houseData = data -- without a faction yet (early in login), look again next time
    end
    return data
end
auction.House = house

-- Reset: forgets this auction house's prices, after the player confirms in a popup.
local function resetPrices()
    local data = house()
    data.items = {}
    data.scannedAt = 0
    ns.Prices.Changed()
    ns.Print(L.AUCTIONPRICES_RESET_DONE)
end

local RESET_POPUP = "AUCTIONPRICES_RESET"

local function confirmReset()
    ns.Confirm(RESET_POPUP, L.AUCTIONPRICES_RESET_CONFIRM, resetPrices)
end
ns.AddCommand("resetprices", "", L.AUCTIONPRICES_RESET_COMMAND, confirmReset, "AuctionHouse")

-- The reset button, after the options.
module.actions = {
    {
        name = L.AUCTIONPRICES_RESET,
        button = L.AUCTIONPRICES_RESET_BUTTON,
        description = L.AUCTIONPRICES_RESET_DESC,
        fn = resetPrices,
        confirm = L.AUCTIONPRICES_RESET_CONFIRM,
        key = RESET_POPUP, -- the same popup /fpp resetprices asks
    },
}

-- Tooltips -----------------------------------------------------------------------------------

-- The color of a price `seconds` old, as Scan Age Color says: with "age", green when just scanned,
-- yellow halfway, red at Red After (hours); otherwise the quantity color it names.
local function ageColor(seconds)
    local db = module.db
    if db.scanAgeColor ~= "age" then
        return db.scanAgeColor
    end
    local t = seconds / (db.scanAgeRedHours * 3600)
    t = t > 1 and 1 or t
    if t < 0.5 then
        return { t * 2, 1, 0 }
    end
    return { 1, (1 - t) * 2, 0 }
end

-- Prices for other modules -----------------------------------------------------------------------
-- ns.Prices hands our prices to other modules while this part is on, with the Scan Age Color
-- the player picked (Crafting Costs colors its Oldest Price by it), and this file reads its own
-- through it too, so Use Auctionator's Prices switches them all. Waylaid Crates finds items
-- by name, since a crate's tooltip gives names, not IDs: among the names of items with a saved
-- price, when the client's item cache doesn't know them.

local nameIDs = {} -- item name -> itemID
local named = {} -- itemIDs already in nameIDs (or given up on), so each is only asked once
local tries = {} -- itemID -> looks it had no name in
local nextLook = 0 -- GetTime() the saved prices may next be looked through for names
local LOADING_AGAIN = 0.5 -- seconds, while some saved items' names are still loading
local LOOK_AGAIN = 60 -- seconds, once every saved item has its name
local GIVE_UP = 5 -- looks an item may come back without a name before it stops counting as loading

---A newly priced item came in (Scan.lua): look through the names again at the next ask.
function auction.NameSoon()
    nextLook = 0
end

-- The saved prices can hold thousands of items, and a tooltip draws many times while it's up,
-- so after a look through them every name not found waits for the next. Asking for a name the
-- client doesn't have yet loads it, and the first look at a crate is usually before they've come
-- in: look again soon while any are loading, or the bundles show No price until the long wait is
-- over. An item whose name never comes (gone from the game) stops counting after a few looks.
local function itemByName(name)
    local id = nameIDs[name]
    if id or not C_Item.GetItemNameByID then
        return id
    end
    local now = GetTime()
    if now < nextLook then
        return nil
    end
    local loading = false
    for itemID in pairs(house().items) do
        if not named[itemID] then
            local itemName = C_Item.GetItemNameByID(itemID) -- nil until the client has the item
            if itemName then
                named[itemID] = true
                nameIDs[itemName] = itemID
            else
                tries[itemID] = (tries[itemID] or 0) + 1
                if tries[itemID] >= GIVE_UP then
                    named[itemID] = true
                else
                    loading = true
                end
            end
        end
    end
    nextLook = now + (loading and LOADING_AGAIN or LOOK_AGAIN)
    return nameIDs[name]
end

local priceSource = {
    price = function(itemID)
        return unpackPrice(house().items[itemID])
    end,
    itemByName = itemByName,
    inline = function()
        local _, align = ItemTooltip.Style()
        return align == "inline"
    end,
    auctionator = function()
        return module.db.auctionator
    end,
    ageColor = ageColor,
    -- A price a search for one item found (Quick Post's check), kept as a browse would keep it.
    learn = function(itemID, copper)
        local items = house().items
        if not items[itemID] then
            auction.NameSoon()
        end
        items[itemID] = ns.Prices.Pack(copper, time())
    end,
}

local auctionPrice = ns.Prices.Auction

-- The item whose tooltip this is, unless its price lines are off: the part is off, or it's a gray
-- item and Hide on Junk is on. An item the client hasn't loaded yet has no quality and counts.
local function tooltipItem(data)
    local itemID = module.enabled and ItemTooltip.ItemID(data)
    if itemID and module.db.hideJunk and C_Item.GetItemQualityByID
        and C_Item.GetItemQualityByID(itemID) == Enum.ItemQuality.Poor then
        return nil
    end
    return itemID
end

local function addAuctionPrice(tooltip, data)
    local itemID = tooltipItem(data)
    if not itemID then
        return
    end
    local price, seenAt = auctionPrice(itemID)
    if not price then
        return
    end
    local db = module.db
    -- Beside the Price: the scan's age goes in front of the coins, not on a line of its own.
    local note
    if db.scanAge == "price" and seenAt then
        local age = time() - seenAt
        note = ItemTooltip.ColorText(ns.Prices.AgeText(age), ageColor(age))
    end
    local mode, align = ItemTooltip.Style()
    ItemTooltip.AddPrice(tooltip, data, L.AUCTIONPRICES_LINE, price, mode, align, db.auctionColor, note)
end

-- When this item's price was last seen, by a scan or the player's own search: an item missing
-- from the last scan keeps its older price and age. Auctionator may not say. After every price
-- line (OnPriceNotes), so other prices priced from this one, like Disenchant, sit above it.
local function addScanAge(tooltip, data)
    local itemID = tooltipItem(data)
    if not itemID then
        return
    end
    local price, seenAt = auctionPrice(itemID)
    local db = module.db
    if price and (db.scanAge == "right" or db.scanAge == "inline") and seenAt then
        local age = time() - seenAt
        ItemTooltip.AddInfo(tooltip, L.AUCTIONPRICES_SCAN_AGE_LINE, ns.Prices.AgeText(age), db.scanAge, ageColor(age))
    end
end

function module:OnEnable()
    ns.Prices.SetSource(priceSource)
    auction.EnableScan()
    -- The hooks can't be removed; addAuctionPrice and addScanAge check the part is on instead.
    ItemTooltip.OnPrices(addAuctionPrice, module)
    ItemTooltip.OnPriceNotes(addScanAge, module)
    -- The price changes from the stack to one item with Shift.
    ItemTooltip.RedrawOnShift(self, true)
end

function module:OnDisable()
    ItemTooltip.RedrawOnShift(self, false)
    ns.Prices.SetSource(nil)
    auction.DisableScan()
end

function module:OnOptionChanged(key)
    if key == "auctionator" then
        ns.Prices.Changed() -- every price now comes from the other source
        -- A scan running when Auctionator's prices take over stops, keeping what it saw. Either
        -- way the scan button follows whose prices they are (StopScan does nothing with no scan).
        auction.StopScan()
    elseif key == "scanButton" then
        auction.UpdateScanButton()
    end
end
