-- AuctionSearch: what a search for one item's results hold: how many others have listed, what a
-- quantity of a commodity costs cheapest first, and the cheapest item auction to buy out.
local T = ...
local ns, eq = T.ns, T.eq

T.load("Lib/AuctionSearch")
local Search = ns.AuctionSearch

-- Commodity listings: unitPrice and quantity, with the player's own in numOwnerItems.
local commodities = {
    { unitPrice = 50, quantity = 3, numOwnerItems = 0 },
    { unitPrice = 20, quantity = 2, numOwnerItems = 0 },
    { unitPrice = 30, quantity = 5, numOwnerItems = 2 }, -- 2 of these are ours
}
eq(Search.Available(commodities), 8, "auctionsearch: others' commodities, less our own")
eq(Search.Available({}), 0, "auctionsearch: nothing listed")
eq(Search.Available(nil), 0, "auctionsearch: no results")

local filled, total = Search.Cost(commodities, 4)
eq(filled, 4, "auctionsearch: four can be had")
eq(total, 2 * 20 + 2 * 30, "auctionsearch: cheapest first, skipping our own")
filled, total = Search.Cost(commodities, 20)
eq(filled, 8, "auctionsearch: no more than others listed")
eq(total, 2 * 20 + 3 * 30 + 3 * 50, "auctionsearch: everything others listed")
filled, total = Search.Cost({}, 3)
eq(filled, 0, "auctionsearch: none to buy")
eq(total, 0, "auctionsearch: costs nothing")
filled = Search.Cost({ { unitPrice = 10, quantity = 4, numOwnerItems = 4 } }, 2)
eq(filled, 0, "auctionsearch: only our own listed")

-- Item auctions: one auction each, a buyout for it, ours marked.
local items = {
    { auctionID = 1, quantity = 1, buyoutAmount = 900 },
    { auctionID = 2, quantity = 1, buyoutAmount = 500, containsOwnerItem = true },
    { auctionID = 3, quantity = 1, minBid = 100 }, -- bid only
    { auctionID = 4, quantity = 2, buyoutAmount = 700 },
}
eq(Search.Available(items), 3, "auctionsearch: others' auctions with a buyout")
eq(Search.Cheapest(items).auctionID, 4, "auctionsearch: cheapest buyout that isn't ours")
eq(Search.Cheapest({ items[2], items[3] }), nil, "auctionsearch: none to buy out")
eq(Search.Cheapest({}), nil, "auctionsearch: nothing listed to buy out")
