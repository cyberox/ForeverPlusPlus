-- Auction Search: searches of the auction house for one item, one at a time, for the modules that
-- check a price there (Quick Post's price check, Recipe Shopping's). A search is the one
-- Blizzard's Sell tab sends for an item: by the item's key for a commodity or anything not gear
-- (SendSearchQuery), by its item ID across item levels for gear (SendSellSearchQuery), cheapest
-- first. Searching isn't restricted, so it needs no click of its own; the answer comes as
-- COMMODITY_ / ITEM_SEARCH_RESULTS_UPDATED. One search is out at a time across every module, sent
-- only while the auction house's message throttle is ready and no module holds the line (a post or
-- a purchase waiting for its answer).
--
-- Blizzard's own lists of an item's auctions (the Sell tab with an item in its box, an item picked
-- on the Buy or Auctions tab) redraw on every search answer, whoever asked, and the Sell tab picks
-- its price from it. So no search goes out while one of those shows: it waits. The Browse list is
-- a separate set of results that a search for one item doesn't touch.
--
-- The answer's own event says what the item is: a commodity's search answers with
-- COMMODITY_SEARCH_RESULTS_*, anything else's with ITEM_SEARCH_RESULTS_UPDATED.
--
-- A row's click in our panel searches Blizzard's Buy tab instead (`Browse`), for the player to see
-- every listing: the name in its search box and its own search, as a Shift click on an item link
-- does with the house open. It waits for the throttle too, and a Shift click with a chat box being
-- typed in links the item there, as Blizzard's does (`Click`).
local _, ns = ...

local ipairs, pairs, type, sort, tinsert, tremove, wipe, select = ipairs, pairs, type, table.sort, table.insert,
    table.remove, wipe, select

local AuctionSearch = {}
ns.AuctionSearch = AuctionSearch

local WAIT = 10 -- seconds to wait for a search's answer before giving up on it
local RETRY = 1 -- seconds between looks while searches are held back

local queue = {} -- requests waiting, in order
local current -- the request whose search is out
local holds = {} -- [owner] = fn: true while that owner wants no search sent
local waitTimer -- the answer's time limit (a C_Timer handle)
local retryTimer -- the next look while held back
local browsing -- the item ID a Buy tab search waits for the throttle with
local listening = false
local sendNext
local browseNow

-- Pure logic -----------------------------------------------------------------------------------

---How many of an item others have listed in a search's results: a commodity listing's quantity
---less the player's own in it, and every item auction with a buyout that isn't the player's.
---@param results table[] CommoditySearchResultInfo or ItemSearchResultInfo
---@return number
function AuctionSearch.Available(results)
    local count = 0
    for _, result in ipairs(results or {}) do
        if type(result) == "table" and type(result.quantity) == "number" then
            if result.unitPrice then
                count = count + result.quantity - (result.numOwnerItems or 0)
            elseif result.buyoutAmount and not result.containsOwnerItem then
                count = count + result.quantity
            end
        end
    end
    return count > 0 and count or 0
end

---What `quantity` of a commodity costs at its listings, cheapest first, as Blizzard's Buy tab adds
---it up: how many can be had (at most `quantity`) and their total, in copper. The player's own
---are left out.
---@param results table[] CommoditySearchResultInfo
---@param quantity number
---@return number filled
---@return number total copper
function AuctionSearch.Cost(results, quantity)
    local listings = {}
    for _, result in ipairs(results or {}) do
        if type(result) == "table" and type(result.unitPrice) == "number" and type(result.quantity) == "number" then
            listings[#listings + 1] = result
        end
    end
    sort(listings, function(a, b)
        return a.unitPrice < b.unitPrice
    end)
    local filled, total = 0, 0
    for _, listing in ipairs(listings) do
        local take = listing.quantity - (listing.numOwnerItems or 0)
        if take > quantity - filled then
            take = quantity - filled
        end
        if take > 0 then
            filled = filled + take
            total = total + take * listing.unitPrice
        end
        if filled >= quantity then
            break
        end
    end
    return filled, total
end

---The cheapest item auction someone else listed with a buyout, or nil: what one click of Buy
---Now on Blizzard's Buy tab would take.
---@param results table[] ItemSearchResultInfo
---@return table|nil result
function AuctionSearch.Cheapest(results)
    local best
    for _, result in ipairs(results or {}) do
        local price = type(result) == "table" and result.buyoutAmount
        if type(price) == "number" and price > 0 and result.auctionID and not result.containsOwnerItem
            and (not best or price < best.buyoutAmount) then
            best = result
        end
    end
    return best
end

-- Blizzard's window ----------------------------------------------------------------------------

---Whether Blizzard's window shows one item's auctions, which a search's answer would redraw.
---Probed: when the window's modes can't be read, nothing is taken to show.
---@return boolean
function AuctionSearch.ListingsShown()
    local frame, modes = _G.AuctionHouseFrame, _G.AuctionHouseFrameDisplayMode
    if not (frame and modes and frame.GetDisplayMode) then
        return false
    end
    local mode = frame:GetDisplayMode()
    if mode == modes.ItemBuy or mode == modes.CommoditiesBuy then
        return true
    end
    if mode == modes.Auctions then
        local auctions, auctionModes = frame.AuctionsFrame, _G.AuctionsFrameDisplayMode
        local shown = auctions and auctionModes and auctions.GetDisplayMode and auctions:GetDisplayMode()
        return shown ~= nil and (shown == auctionModes.Item or shown == auctionModes.Commodity)
    end
    local sellFrame = (mode == modes.ItemSell and frame.ItemSellFrame)
        or (mode == modes.CommoditiesSell and frame.CommoditiesSellFrame)
    return sellFrame and sellFrame.GetItem and sellFrame:GetItem() ~= nil or false
end

local function houseOpen()
    local frame = _G.AuctionHouseFrame
    return frame and frame:IsShown() or false
end

-- The line -------------------------------------------------------------------------------------

local function held()
    for _, fn in pairs(holds) do
        if fn() then
            return true
        end
    end
    return false
end

local function cancelTimers()
    if waitTimer then
        waitTimer:Cancel()
        waitTimer = nil
    end
    if retryTimer then
        retryTimer:Cancel()
        retryTimer = nil
    end
end

local EVENTS -- set below, once the handlers exist

local function listen(on)
    if on == listening then
        return
    end
    listening = on
    for event, fn in pairs(EVENTS) do
        if on then
            ns.On(event, fn)
        else
            ns.Off(event, fn)
        end
    end
end

local function results(kind, key)
    local C_AuctionHouse = _G.C_AuctionHouse
    local list = {}
    if kind == "commodity" then
        for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(key) do
            list[#list + 1] = C_AuctionHouse.GetCommoditySearchResultInfo(key, i)
        end
    else
        for i = 1, C_AuctionHouse.GetNumItemSearchResults(key) do
            list[#list + 1] = C_AuctionHouse.GetItemSearchResultInfo(key, i)
        end
    end
    return list
end

-- The search that's out got its answer, or none (`answer` nil).
local function finish(answer)
    local request = current
    current = nil
    if waitTimer then
        waitTimer:Cancel()
        waitTimer = nil
    end
    if request then
        request.done(request, answer)
    end
    sendNext()
end

local function answered(kind, key)
    local list = results(kind, key)
    finish({
        commodity = kind == "commodity",
        itemKey = kind == "item" and key or nil,
        price = ns.Prices.LowestListing(list) or false,
        available = AuctionSearch.Available(list),
        results = list,
    })
end

-- UPDATED can come before the results are in; RECEIVED says they are, with no item, so it's
-- taken for ours only once the client has results for our item.
local function onCommodityResults(_, itemID)
    local C_AuctionHouse = _G.C_AuctionHouse
    if current and current.commodity ~= false and itemID == current.itemID
        and C_AuctionHouse.GetNumCommoditySearchResults(itemID) > 0 then
        answered("commodity", itemID)
    end
end

local function onCommodityReceived()
    local C_AuctionHouse = _G.C_AuctionHouse
    if current and current.commodity ~= false
        and C_AuctionHouse.HasSearchResults(C_AuctionHouse.MakeItemKey(current.itemID)) then
        answered("commodity", current.itemID)
    end
end

local function onItemResults(_, itemKey)
    if current and current.commodity ~= true and type(itemKey) == "table" and itemKey.itemID == current.itemID then
        answered("item", itemKey)
    end
end

local function onClosed()
    AuctionSearch.Stop()
end

EVENTS = {
    COMMODITY_SEARCH_RESULTS_UPDATED = onCommodityResults,
    COMMODITY_SEARCH_RESULTS_RECEIVED = onCommodityReceived,
    ITEM_SEARCH_RESULTS_UPDATED = onItemResults,
    -- The player's Buy tab search goes before our next check; that one waits for the next READY.
    AUCTION_HOUSE_THROTTLED_SYSTEM_READY = function()
        if browsing then
            local itemID = browsing
            browsing = nil
            browseNow(itemID)
            if #queue == 0 and not current then
                listen(false)
            end
            return
        end
        sendNext()
    end,
    AUCTION_HOUSE_CLOSED = onClosed,
}

local function send(request)
    local C_AuctionHouse, Enum = _G.C_AuctionHouse, _G.Enum
    local sortOrder = Enum.AuctionHouseSortOrder
    local key = request.key
    if type(key) == "function" then
        key = key()
    end
    key = key or C_AuctionHouse.MakeItemKey(request.itemID)
    local keyInfo = C_AuctionHouse.GetItemKeyInfo(key)
    local commodity = request.commodity
    if commodity == nil and keyInfo then
        commodity = keyInfo.isCommodity
    end
    if commodity then
        C_AuctionHouse.SendSearchQuery(key, { { sortOrder = sortOrder.Price, reverseSort = false } }, false)
        return
    end
    local sorts = { { sortOrder = sortOrder.Buyout, reverseSort = false } }
    if keyInfo and keyInfo.isEquipment then
        -- Its doc: the key's item level and suffix cleared, for every one of the item.
        C_AuctionHouse.SendSellSearchQuery(C_AuctionHouse.MakeItemKey(request.itemID), sorts, false)
    else
        C_AuctionHouse.SendSearchQuery(key, sorts, false)
    end
end

-- Sends the next search, or waits: for the answer that's out, a hold, the throttle
-- (AUCTION_HOUSE_THROTTLED_SYSTEM_READY calls this again), or Blizzard's listings to close, which
-- has no event of its own, so that looks again in a moment.
function sendNext()
    if retryTimer then
        retryTimer:Cancel()
        retryTimer = nil
    end
    if current then
        return
    end
    local request = queue[1]
    if not request or not houseOpen() then
        if not (request or browsing) then
            listen(false)
        end
        return
    end
    if browsing or held() or AuctionSearch.ListingsShown() or not _G.C_AuctionHouse.IsThrottledMessageSystemReady() then
        retryTimer = _G.C_Timer.NewTimer(RETRY, sendNext)
        return
    end
    tremove(queue, 1)
    current = request
    waitTimer = _G.C_Timer.NewTimer(WAIT, function()
        if current == request then
            finish(nil)
        end
    end)
    send(request)
    if request.sent then
        request.sent(request)
    end
end

-- The API --------------------------------------------------------------------------------------

---Puts a search for one item in line: first (for the player's click), or last. `request` is
---`{ owner, itemID, done = fn(request, answer), key?, commodity?, sent? }`: `owner` a module's
---name, `key` an item key or a function returning one at the time of sending (by default the
---item ID's), `commodity` true or false when known. `done` gets nil when no answer came, or
---`{ price = lowest for one or false for none listed, available, commodity, results, itemKey }`.
---Returns false when that owner's search for the item already waits or is out.
---@param request table
---@param first? boolean
---@return boolean
function AuctionSearch.Queue(request, first)
    if AuctionSearch.IsQueued(request.owner, request.itemID) then
        return false
    end
    if first then
        tinsert(queue, 1, request)
    else
        queue[#queue + 1] = request
    end
    listen(true)
    sendNext()
    return true
end

---Whether that owner's search for the item waits or is out.
---@param owner string
---@param itemID number
---@return boolean
function AuctionSearch.IsQueued(owner, itemID)
    if current and current.owner == owner and current.itemID == itemID then
        return true
    end
    for _, request in ipairs(queue) do
        if request.owner == owner and request.itemID == itemID then
            return true
        end
    end
    return false
end

---Drops every search an owner has waiting, and ignores its answer still coming; with no owner,
---everyone's (the auction house closed).
---@param owner? string
function AuctionSearch.Stop(owner)
    if not owner then
        wipe(queue)
        current, browsing = nil, nil
        cancelTimers()
        listen(false)
        return
    end
    for i = #queue, 1, -1 do
        if queue[i].owner == owner then
            tremove(queue, i)
        end
    end
    if current and current.owner == owner then
        current = nil -- its answer, when it comes, matches no request
        if waitTimer then
            waitTimer:Cancel()
            waitTimer = nil
        end
        sendNext()
    end
end

---Holds back every search while `fn()` is true: an owner's post or purchase waiting for its
---answer. Nil takes the hold away.
---@param owner string
---@param fn function|nil
function AuctionSearch.Hold(owner, fn)
    holds[owner] = fn
    if not fn and #queue > 0 then
        sendNext()
    end
end

---Looks again at once whether the next search can go (a hold or Blizzard's listings changed).
function AuctionSearch.Poke()
    if #queue > 0 and not current then
        sendNext()
    end
end

-- Searching Blizzard's Buy tab -----------------------------------------------------------------
-- What Blizzard's own code does to search for an item from outside the window (Shift click on a
-- link with the house open, and the professions window's reagent search with a controller:
-- ChatFrameUtilOverrides.lua and Blizzard_ProfessionsFrame.lua, `forever` branch): the name in the
-- search box, then the search box's own search. From the Sell or Auctions tab the Buy tab comes
-- first, and a category picked in the list is cleared so it doesn't hide the item, as Waylaid
-- Crates does. Nothing here is protected, and the house has no combat lockdown.

function browseNow(itemID)
    local frame = _G.AuctionHouseFrame
    local name = _G.C_Item.GetItemNameByID(itemID)
    local bar = frame and frame.SearchBar
    if not (houseOpen() and name and frame.SetSearchText and bar and bar.StartSearch) then
        return
    end
    if not frame:SetSearchText(name) then
        local modes = _G.AuctionHouseFrameDisplayMode
        if not (modes and modes.Buy and frame.SetDisplayMode) then
            return
        end
        frame:SetDisplayMode(modes.Buy)
        if not frame:SetSearchText(name) then
            return
        end
    end
    local categories = frame.CategoriesList
    if categories and categories.SetSelectedCategory then
        categories:SetSelectedCategory(nil)
    end
    bar:StartSearch()
end

---Searches Blizzard's Buy tab for the item by name, as typing it in the search box would, so the
---player sees every listing. While the throttle isn't ready it waits for it, ahead of any check;
---a later call takes the place of one waiting.
---@param itemID number
function AuctionSearch.Browse(itemID)
    if not houseOpen() then
        return
    end
    if _G.C_AuctionHouse.IsThrottledMessageSystemReady() then
        browsing = nil
        browseNow(itemID)
        return
    end
    browsing = itemID
    listen(true)
end

---A list row's click on an item, as Blizzard's Shift click on an item link goes with the house
---open: a Shift click while a chat box (or the macro text) is being typed in links the item
---there, and anything else searches the Buy tab for it (`Browse`).
---@param itemID number
---@param link? string the item's link, for the chat box; looked up when nil
function AuctionSearch.Click(itemID, link)
    local util = _G.ChatFrameUtil
    if _G.IsModifiedClick("CHATLINK") and util and util.InsertLink then
        local typing = util.GetActiveWindow and util.GetActiveWindow()
        local macro = _G.MacroFrameText
        if typing or (macro and macro:HasFocus()) then
            link = link or select(2, _G.C_Item.GetItemInfo(itemID))
            if link then
                util.InsertLink(link)
            end
            return
        end
    end
    AuctionSearch.Browse(itemID)
end
