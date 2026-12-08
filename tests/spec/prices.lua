-- Prices: auction prices from a source, Auctionator, prices as they're saved, and what a vendor
-- pays.
local T = ...
local ns, eq, near, game = T.ns, T.eq, T.near, T.game

local Prices = ns.Prices
game.cachedItems["Strange Dust"] = 10940
eq(Prices.Available(), false, "no prices without a source")
eq(Prices.Auction(10940), nil, "no auction price without a source")
eq(Prices.ItemByName("Strange Dust"), 10940, "item cache finds a name without a source")
eq(Prices.ItemByName("Bolt of Silk Cloth"), nil, "unknown name without a source")
eq(Prices.Inline(), false, "price lines at the edge without a source")
Prices.SetSource({
    price = function(itemID)
        return itemID == 4305 and 120 or nil
    end,
    itemByName = function(name)
        return name == "Bolt of Silk Cloth" and 4305 or nil
    end,
    inline = function()
        return true
    end,
})
eq(Prices.Available(), true, "prices with a source")
eq(Prices.Auction(4305), 120, "source's price")
eq(Prices.Auction(10940), nil, "item the source has no price for")
eq(Prices.ItemByName("Bolt of Silk Cloth"), 4305, "source finds a name the cache doesn't")
eq(Prices.ItemByName("Strange Dust"), 10940, "item cache first")
eq(Prices.Inline(), true, "source's alignment")
eq(Prices.AgeColor(60), "gray", "a source without an age color gives gray")
Prices.SetSource(nil)
eq(Prices.Auction(4305), nil, "no prices once the source goes")
eq(Prices.AgeColor(60), "gray", "no source, a gray age")
Prices.SetSource({
    price = function() return nil end,
    itemByName = function() return nil end,
    inline = function() return false end,
    ageColor = function(seconds) return seconds > 100 and { 1, 0, 0 } or "white" end,
})
eq(Prices.AgeColor(10), "white", "the source's age color, by name")
eq(Prices.AgeColor(200)[1], 1, "or as a color")
Prices.SetSource(nil)

-- Auctionator's prices, while the player chose them and it's loaded.
local chooseAuctionator = false
Prices.SetSource({
    price = function(itemID)
        if itemID == 4305 then
            return 120, 1000
        end
    end,
    itemByName = function() end,
    inline = function()
        return false
    end,
    auctionator = function()
        return chooseAuctionator
    end,
})
local ownPrice, ownSeen = Prices.Auction(4305)
eq(ownPrice, 120, "auctionator: our price while it isn't chosen")
eq(ownSeen, 1000, "auctionator: and when ours was seen")
chooseAuctionator = true
eq(Prices.AuctionatorLoaded(), false, "auctionator: not loaded")
eq(Prices.UsingAuctionator(), false, "auctionator: chosen but not loaded")
eq(Prices.Auction(4305), 120, "auctionator: our price while it isn't loaded")
local callers = {}
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, itemID)
        callers[#callers + 1] = caller
        if type(itemID) ~= "number" then
            error("bad item ID")
        end
        return ({ [4305] = 300, [10940] = 50, [10938] = 200 })[itemID]
    end,
} } }
game.clock = 10 * 86400
eq(Prices.AuctionatorLoaded(), true, "auctionator: loaded")
eq(Prices.UsingAuctionator(), true, "auctionator: in use")
local theirPrice, theirSeen = Prices.Auction(4305)
eq(theirPrice, 300, "auctionator: its price")
eq(theirSeen, nil, "auctionator: no age without its age call")
eq(callers[1], "Forever++", "auctionator: our caller ID")
eq(Prices.Auction(2589), nil, "auctionator: an item it has no price for")
eq(Prices.Auction("x"), nil, "auctionator: its error is caught")
Auctionator.API.v1.GetAuctionAgeByItemID = function(_, itemID)
    return itemID == 4305 and 2 or nil
end
theirPrice, theirSeen = Prices.Auction(4305)
eq(theirSeen, 8 * 86400, "auctionator: seen its age in days ago")
theirPrice, theirSeen = Prices.Auction(10940)
eq(theirPrice, 50, "auctionator: a price without an age")
eq(theirSeen, nil, "auctionator: and no age for it")
-- Its age is whole days, 0 for seen today: that reads "today", not "just now" hours later.
Auctionator.API.v1.GetAuctionAgeByItemID = function(_, itemID)
    return itemID == 4305 and 0 or nil
end
theirPrice, theirSeen = Prices.Auction(4305)
eq(theirSeen, time(), "auctionator: seen today is now, to the day")
eq(Prices.AgeText(time() - theirSeen), "today", "auctionator: seen today reads today")
eq(Prices.AgeText(3 * 3600), "today", "auctionator: hours later it's still today")
eq(Prices.AgeText(2 * 86400), "2d ago", "auctionator: days old reads in days")
-- Disenchant prices its materials through Prices.Auction: 0.8 x 1.5 x 50 + 0.2 x 1.5 x 200.
local deValue, deMissing = ns.Disenchant.Value(ns.Disenchant.Outcomes(2, 5, false), Prices.Auction)
near(deValue, 120, "auctionator: disenchant value from its prices")
eq(deMissing, 0, "auctionator: every disenchant outcome priced")
chooseAuctionator = false
eq(Prices.Auction(4305), 120, "auctionator: back to ours when it's turned off")
eq(Prices.AgeText(30), "just now", "prices: our own price's age is to the minute")
eq(Prices.AgeText(3 * 3600), "3h ago", "prices: our own price's age in hours")
chooseAuctionator = true
Prices.SetSource(nil)
eq(Prices.UsingAuctionator(), false, "auctionator: not in use without a source")
eq(Prices.Auction(4305), nil, "auctionator: no prices without a source")
Auctionator = nil

-- Saved prices ------------------------------------------------------------------------------------

local packed = Prices.Pack(4800, 1791836472)
eq(packed, "4800,1530607", "prices: a saved price is copper and minutes")
local copper, seenAt = Prices.Unpack(packed)
eq(copper, 4800, "prices: unpacked copper")
eq(seenAt, 1791836420, "prices: unpacked time, to the minute")
eq(Prices.Pack(10000000000, 1792175033), "10000000000,1536250", "prices: a price past 2^31 copper")
eq((Prices.Unpack(Prices.Pack(10000000000, 1792175033))), 10000000000,
    "prices: a price past 2^31 copper comes back")
eq(Prices.Unpack(nil), nil, "prices: nothing saved")
eq(Prices.Unpack({ price = 1 }), nil, "prices: an old table isn't a saved price")
copper, seenAt = Prices.Unpack(Prices.Pack(700, 0))
eq(copper, 700, "prices: a price seen before the epoch keeps its copper")
eq(seenAt <= 0, true, "prices: and a time before the epoch")

-- A house from 0.7.0 to 0.8.4, and one from before 0.7.0.
local newer = { scannedAt = 1791836000, items = { [1] = { price = 50, seenAt = 1791836472 },
    [2] = "60,1530600", [3] = { broken = true } } }
Prices.PackHouse(newer)
eq(newer.items[1], Prices.Pack(50, 1791836472), "prices: a saved table is packed")
eq(newer.items[2], "60,1530600", "prices: a packed price stays")
eq(newer.items[3], nil, "prices: a broken entry goes")
local older = { scannedAt = 1790781485, prices = { [7] = 4800, [8] = 700 } }
Prices.PackHouse(older)
eq(older.prices, nil, "prices: the old price list goes")
copper, seenAt = Prices.Unpack(older.items[7])
eq(copper, 4800, "prices: an old price is kept")
eq(math.abs(seenAt - 1790781485) < 60, true, "prices: aged from the house's scan")
local unscanned = { prices = { [7] = 4800 } }
Prices.PackHouse(unscanned)
eq(unscanned.prices, nil, "prices: an unscanned house's old list goes")
eq(unscanned.items[7], nil, "prices: and its prices with it, having no age")
local zeroScan = { scannedAt = 0, prices = { [7] = 4800 } }
Prices.PackHouse(zeroScan)
eq(zeroScan.items[7], nil, "prices: a house scanned at 0 drops its old prices")

-- What a vendor pays: the eleventh value of the item's info, nil until the game has it.
eq(Prices.Vendor(2589), nil, "vendor: nothing on a client without item info")
local sells = { [2589] = 13, [6948] = 0 }
C_Item.GetItemInfo = function(item)
    local price = sells[item]
    if price then
        return "name", "link", 1, 1, 1, "type", "subtype", 20, "", 0, price
    end
end
eq(Prices.Vendor(2589), 13, "vendor: an item's sell price")
eq(Prices.Vendor(6948), 0, "vendor: 0 for an item that doesn't sell, not nil")
eq(Prices.Vendor(999), nil, "vendor: nil while the item isn't loaded")
eq(Prices.Vendor(nil), nil, "vendor: nil for no item")

-- Selling at auction: the house's cut, and the price an item is worth posting at.
eq(Prices.AfterCut(100), 95, "cut: a sale pays 95% of its price")
local NOW = 1800000000
eq(Prices.PostPrice(120, NOW - 60, 13, NOW, true), 120, "post: the lowest price seen, when it beats a vendor")
eq(Prices.PostPrice(120.4, NOW, 13, NOW, true), 120, "post: whole copper")
eq(Prices.PostPrice(100, NOW, 95, NOW, true), nil, "post: not when the cut leaves no more than a vendor pays")
eq(Prices.PostPrice(100, NOW, 94, NOW, true), 100, "post: when the cut still leaves more")
eq(Prices.PostPrice(5000, NOW, 0, NOW, true), 5000, "post: an item a vendor won't buy")
eq(Prices.PostPrice(nil, NOW, 13, NOW, true), nil, "post: not without a price")
eq(Prices.PostPrice(0, NOW, 0, NOW, true), nil, "post: not at nothing")
eq(Prices.PostPrice(120, nil, 13, NOW, true), nil, "post: not without knowing when the price was seen")
eq(Prices.PostPrice(120, NOW, nil, NOW, true), nil, "post: not while the vendor price isn't known")
eq(Prices.PostPrice(120, NOW - Prices.POST_AGE, 13, NOW, true), 120, "post: a price a day old still counts")
eq(Prices.PostPrice(120, NOW - Prices.POST_AGE - 1, 13, NOW, true), nil, "post: an older one doesn't")
eq(Prices.PostPrice(120, NOW, 13, NOW, false), 200, "post: up to whole silver where copper can't be posted")
eq(Prices.PostPrice(300, NOW, 13, NOW, false), 300, "post: whole silver stays")
eq(Prices.PostPrice(150, NOW, 200, NOW, false), nil, "post: whole silver is still judged against a vendor")
eq(Prices.PostPrice(120, NOW - 121, 13, NOW, true, 120), nil, "post: a shorter age limit, when given")
eq(Prices.PostPrice(120, NOW - 120, 13, NOW, true, 120), 120, "post: a price just inside it")
eq(Prices.PostPrice(120, NOW - 9 * Prices.POST_AGE, 13, NOW, true, math.huge), 120, "post: any age with no limit")

-- The lowest price in one item's search results.
eq(Prices.LowestListing({}), nil, "listing: none in no results")
eq(Prices.LowestListing({ { unitPrice = 90 }, { unitPrice = 70 }, { unitPrice = 80 } }), 70,
    "listing: a commodity's lowest unit price")
eq(Prices.LowestListing({ { buyoutAmount = 500, quantity = 1 }, { bidAmount = 100, quantity = 1 },
    { buyoutAmount = 450, quantity = 1 } }), 450, "listing: an item's lowest buyout, skipping bid-only auctions")
eq(Prices.LowestListing({ { bidAmount = 100 } }), nil, "listing: none when nothing has a buyout")
eq(Prices.LowestListing({ { unitPrice = 0 }, { unitPrice = 5 } }), 5, "listing: nothing free counts")

-- Learning a price from a search for one item, into a source that keeps prices.
local learned = {}
local changes = 0
Prices.OnChanged(function()
    changes = changes + 1
end)
Prices.Learn(4305, 99) -- no source: nothing happens
eq(changes, 0, "learn: nothing without a source")
Prices.SetSource({
    price = function(itemID) return learned[itemID] end,
    itemByName = function() return nil end,
    inline = function() return false end,
    learn = function(itemID, copper) learned[itemID] = copper end,
})
changes = 0
Prices.Learn(4305, 99)
eq(learned[4305], 99, "learn: the source keeps it")
eq(changes, 1, "learn: listeners hear of it")
Prices.Learn(4305, 0)
eq(learned[4305], 99, "learn: not a price of nothing")
Prices.SetSource({
    price = function() return nil end,
    itemByName = function() return nil end,
    inline = function() return false end,
})
changes = 0
Prices.Learn(4305, 99)
eq(changes, 0, "learn: nothing from a source that keeps no prices")
Prices.SetSource(nil)

-- A scan of the whole house that ran to its end.
local scans = 0
Prices.OnScanned(function() scans = scans + 1 end)
Prices.Scanned()
eq(scans, 1, "scanned: listeners hear of a finished scan")

-- Our own stand-in for Auctionator (API Compatibility's) isn't Auctionator: its prices are
-- ours, so reading them as Auctionator's would go round in a circle.
Auctionator = nil
local standIn = { API = { v1 = { GetAuctionPriceByItemID = function() return 1 end } } }
ns.StandIns.Claim("Auctionator", standIn)
eq(Prices.AuctionatorLoaded(), false, "auctionator: our stand-in doesn't count as it")
ns.StandIns.Release("Auctionator")
Auctionator = standIn
eq(Prices.AuctionatorLoaded(), true, "auctionator: the same table set by someone else does")
Auctionator = nil

-- What an item is worth posting at, and which items in the bags are (Quick Post's list, and Mail's
-- Bank Alt's), by the same rule.
local same = T.same
T.game.clock = NOW
local seen = {
    [2589] = { 120, NOW - 60 }, -- Linen Cloth, worth posting
    [2592] = { 500, NOW - 60 }, -- Wool Cloth, worth posting
    [6948] = { 300, NOW - 3 * Prices.POST_AGE }, -- worth posting at a price too old to post at
    [100] = { 10, NOW }, -- a vendor pays more
    [555] = { 1000, NOW }, -- a quest item
}
sells[2592], sells[100], sells[555] = 50, 20, 1
Prices.SetSource({
    price = function(id)
        local s = seen[id]
        if s then
            return s[1], s[2]
        end
    end,
    itemByName = function() return nil end,
    inline = function() return false end,
})
same({ Prices.Worth(2589, 13, NOW, true) }, { 120, NOW - 60 }, "worth: the price seen")
local worth, worthSeen, worthStale = Prices.Worth(6948, 0, NOW, true)
same({ worth == nil, worthSeen, worthStale }, { true, NOW - 3 * Prices.POST_AGE, 300 }, "worth: too old, as stale")
worth, worthSeen, worthStale = Prices.Worth(100, 20, NOW, true)
same({ worth == nil, worthStale == nil }, { true, true }, "worth: not when a vendor pays more")

C_Item.GetItemNameByID = function(id)
    return "Item " .. id
end
local bagSlots = {
    [0] = { { itemID = 2589, stackCount = 20, hyperlink = "[Linen Cloth]" }, { itemID = 2592, stackCount = 5,
        isBound = true }, { itemID = 2589, stackCount = 7 }, false },
    [1] = { { itemID = 6948, stackCount = 1 }, { itemID = 100, stackCount = 3 }, { itemID = 2592, stackCount = 4 },
        { itemID = 2592, stackCount = 1, isLocked = true }, { itemID = 555, stackCount = 1 } },
}
C_Container = {
    GetContainerNumSlots = function(bag) return bagSlots[bag] and #bagSlots[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return bagSlots[bag][slot] or nil end,
    GetContainerItemQuestInfo = function(bag, slot)
        return bag == 1 and slot == 5 and { isQuestItem = true } or nil
    end,
}
T.load("Lib/Bags", ns)
local list, stale = Prices.BagItems()
same({ #list, list[1].itemID, list[2].itemID }, { 2, 2589, 2592 }, "bag items: worth posting, most worth first")
same({ list[1].count, #list[1].stacks, list[1].stacks[2].slot, list[1].link, list[1].name },
    { 27, 2, 3, "[Linen Cloth]", "Item 2589" }, "bag items: every stack of an item counted together")
same({ list[2].count, list[2].bag, list[2].slot }, { 4, 1, 3 }, "bag items: bound and locked stacks left out")
same({ #stale, stale[1].itemID, stale[1].price, stale[1].stale }, { 1, 6948, 300, true },
    "bag items: a price too old to post at comes apart")
list = Prices.BagItems({ hidden = { [2589] = true }, quest = true })
same({ #list, list[1].itemID, list[2].itemID }, { 2, 2592, 555 }, "bag items: hidden ones out, quest items in when asked")
list = Prices.BagItems({
    price = function(id) return id == 100 and 25 or nil, NOW end,
    keep = function(entry, bag, slot) entry.extra = bag .. ":" .. slot end,
})
same({ #list, list[1].itemID, list[1].extra }, { 1, 100, "1:2" }, "bag items: a price of the caller's, and its keep")
list = Prices.BagItems({ keep = function() return false end })
eq(#list, 0, "bag items: keep passes a stack over")
Prices.SetSource(nil)
