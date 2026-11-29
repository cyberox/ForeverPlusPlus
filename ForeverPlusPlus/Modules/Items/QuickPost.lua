-- Quick Post: a narrow panel at the auction house's right edge listing the items in the bags that
-- sell there for more than a vendor pays, after the house's cut, each with a Post button that puts
-- it up at the lowest price seen. A right click keeps an item off the list (for this character),
-- and the Hidden button at the bottom lists those to bring one back.
--
-- Posting goes straight through C_AuctionHouse.PostItem / PostCommodity from our own button's
-- click. Both are restricted to a hardware event, and the click is one, so one click posts one
-- thing and nothing ever posts by itself. Blizzard's Sell tab isn't used: putting the item in it
-- means calling its frame's SetPostItem from our code, which taints what that frame does next and
-- still leaves a second click on its own button. Its price is Blizzard's; ours is the one the row
-- and the button's tooltip show.
--
-- When the game wants a post confirmed (AUCTION_HOUSE_POST_WARNING: on this client, the weekly
-- maintenance warning), Blizzard's own popup shows, and its Accept confirms only what its sell
-- frames hold. A hook on that Accept confirms ours, still inside the player's click.
--
-- The price is the one last seen (Lib/Prices.lua), or, with Post Price set to Check Price First,
-- one checked just now: the first click on a row searches for that item, and the next posts at
-- what the search found. A search's answer comes later as an event, so one click can't do both.
-- The Rescan button at the top checks every listed item, and items whose price is too old to be
-- listed, one search each. A checked price is used in either mode while it's fresh (CHECK_AGE).
local _, ns = ...

local L = ns.L

local ipairs, pairs, sort, format, time, tonumber, unpack, min, max, select = ipairs, pairs, table.sort,
    string.format, time, tonumber, unpack, math.min, math.max, select
local tinsert, tremove, wipe, huge = table.insert, table.remove, wipe, math.huge
local C_AuctionHouse, C_Container, C_Item, C_CVar = C_AuctionHouse, C_Container, C_Item, C_CVar
local CreateFrame, GetMoney, GameTooltip, pcall = CreateFrame, GetMoney, GameTooltip, pcall
local Enum, GREEN_FONT_COLOR, RED_FONT_COLOR = Enum, GREEN_FONT_COLOR, RED_FONT_COLOR

local Prices = ns.Prices

local ADDON = "Blizzard_AuctionHouseUI"
local POPUP = "AUCTION_HOUSE_POST_WARNING" -- Blizzard's popup for a post the game wants confirmed
local DURATION_CVAR = "auctionHouseDurationDropdown" -- the duration last picked on the Sell tab
local WIDTH = 280
local ROW_HEIGHT = 38
local BUTTON_WIDTH = 72 -- the rows' buttons and Rescan, one column: wide enough for each language's words
local TOP = 28 -- the title bar's height and a little air: the top row starts under it
local SUMMARY_LEFT = 18 -- the top row's text, set in from the border as Blizzard's panels set theirs
local SUMMARY_MIDDLE = -TOP - ROW_HEIGHT / 2 -- the top row's middle, from the panel's top
local SUMMARY_GAP = 4 -- between the top row's two lines
local POST_WAIT = 10 -- seconds to wait for the game's answer to a post before taking clicks again
-- Seconds a checked price stays good to post at: long enough to post several stacks of one item
-- after one check (each post waits for its answer, about a second), short enough that the market
-- rarely moves in between.
local CHECK_AGE = 120
local CHECK_WAIT = 10 -- seconds to wait for a search's answer before giving up on it
local CHECK_RETRY = 1 -- seconds between looks while checks are held back
local CHECK_ATLAS = "common-icon-checkmark" -- Blizzard's check mark, beside a checked price

local PRICE_CHOICES = {
    { "seen", L.QUICKPOST_PRICE_SEEN },
    { "check", L.QUICKPOST_PRICE_CHECK },
}

local module = ns.NewModule("QuickPost", L.QUICKPOST_DESC, {
    enabled = false,
    price = "seen", -- "seen": post at the price last seen; "check": check it first
    -- Data, not settings: [itemID] = true for each item kept off the list. Per character, since
    -- what's kept depends on that character's professions and gear.
    hidden = {},
})
module.title = L.QUICKPOST_TITLE
module.category = "items"
module.added = "1.10.0"
module.perCharacter = { hidden = true }

module.options = {
    { key = "price", name = L.QUICKPOST_PRICE, description = L.QUICKPOST_PRICE_DESC, choices = PRICE_CHOICES },
}

-- Probe: Mainline's auction house API, which Forever has.
function module:IsAvailable()
    return C_AuctionHouse and C_AuctionHouse.PostItem and C_AuctionHouse.PostCommodity
        and C_AuctionHouse.IsSellItemValid and C_AuctionHouse.GetItemCommodityStatus
        and _G.ItemLocation and true or false
end

-- Without auction prices nothing can be judged worth posting.
function module:Problem()
    return not Prices.Available()
end

module.notice = {
    {
        text = L.QUICKPOST_NO_PRICES,
        description = L.QUICKPOST_NO_PRICES_DESC,
        shown = function()
            return not Prices.Available()
        end,
    },
    { text = L.QUICKPOST_LIMITS, description = L.QUICKPOST_LIMITS_DESC },
    ns.Gamepad.LimitedNotice(), -- hiding an item is a right click
}

-- Checked prices -------------------------------------------------------------------------------

-- Prices checked by a search for the one item, this session: [itemID] = { at = time(), price =
-- copper, or false when nobody else is selling it }.
local checked = {}

-- The item's check, while it's fresh enough to post at.
local function freshCheck(itemID, now)
    local check = checked[itemID]
    if check and (now or time()) - check.at <= CHECK_AGE then
        return check
    end
    return nil
end

-- Whether a click on the item's button checks its price instead of posting.
local function needsCheck(entry)
    return module.db.price == "check" and not freshCheck(entry.itemID)
end

-- What's worth posting -------------------------------------------------------------------------

-- The duration Blizzard's Sell tab last used (1, 2, or 3: 2, 8, or 24 hours on Forever).
local function duration()
    local index = C_CVar and tonumber(C_CVar.GetCVar(DURATION_CVAR))
    if index == 1 or index == 2 or index == 3 then
        return index
    end
    return 2
end

local DURATIONS = { L.QUICKPOST_DURATION_1, L.QUICKPOST_DURATION_2, L.QUICKPOST_DURATION_3 }

local function isQuestItem(bag, slot, itemID)
    local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
    if quest and (quest.isQuestItem or quest.questID) then
        return true
    end
    local classID = select(6, C_Item.GetItemInfoInstant(itemID))
    return classID == (Enum.ItemClass and Enum.ItemClass.Questitem or 12)
end

local function newLocation(bag, slot)
    return _G.ItemLocation:CreateFromBagAndSlot(bag, slot)
end

-- How many a click on the row posts: every one of a commodity, which the house lists together, as
-- far as the game says can go up; one of anything else, one auction a click.
local function postQuantity(entry)
    if not entry.commodity then
        return 1
    end
    local location = newLocation(entry.bag, entry.slot)
    local available = location:IsValid() and C_AuctionHouse.GetAvailablePostCount
        and C_AuctionHouse.GetAvailablePostCount(location)
    if available and available > 0 then
        return min(entry.count, available)
    end
    return entry.count
end

local function deposit(entry, quantity)
    local location = newLocation(entry.bag, entry.slot)
    if not location:IsValid() then
        return nil
    end
    if entry.commodity then
        return C_AuctionHouse.CalculateCommodityDeposit
            and C_AuctionHouse.CalculateCommodityDeposit(entry.itemID, duration(), quantity)
    end
    return C_AuctionHouse.CalculateItemDeposit and C_AuctionHouse.CalculateItemDeposit(location, duration(), quantity)
end

-- The item's price to judge and post at, when it was seen, and its fresh check: the checked price
-- while it's fresh, or else the price last seen. A check that found nobody else selling leaves the
-- price last seen, of any age, since nothing undercuts it.
local function itemPrice(itemID, vendor, now, copperAllowed)
    local check = freshCheck(itemID, now)
    if check and check.price then
        return Prices.PostPrice(check.price, check.at, vendor, now, copperAllowed), check.at, check
    end
    local auction, seenAt = Prices.Auction(itemID)
    local maxAge = check and huge or nil
    local price = Prices.PostPrice(auction, seenAt, vendor, now, copperAllowed, maxAge)
    -- Too old to list, but worth posting at that price: a rescan checks it.
    local stale = not price and Prices.PostPrice(auction, seenAt, vendor, now, copperAllowed, huge)
    return price, seenAt, check, stale
end

-- Every item in the bags worth posting, one entry an item: where its first unlocked, unbound
-- stack is, how many there are, and the price to post at. Most worth first. Then the items whose
-- price is too old to list them, for a rescan to check.
local function worthPosting()
    local byItem, list, stale = {}, {}, {}
    local copperAllowed = not C_AuctionHouse.SupportsCopperValues or C_AuctionHouse.SupportsCopperValues()
    local now = time()
    local hidden = module.db.hidden
    local commodity = Enum.ItemCommodityStatus
    ns.Bags.Each(function(bag, slot, info)
        local itemID = info and info.itemID
        -- A bound or locked stack (one being posted) can't go up; another of the item may.
        if not itemID or info.isBound or info.isLocked or byItem[itemID] == false then
            return
        end
        local entry = byItem[itemID]
        if entry then
            entry.count = entry.count + (info.stackCount or 1)
            return
        end
        local vendor = Prices.Vendor(itemID)
        local price, seenAt, check, old
        if not hidden[itemID] then
            price, seenAt, check, old = itemPrice(itemID, vendor, now, copperAllowed)
        end
        if not (price or old) or isQuestItem(bag, slot, itemID) then
            byItem[itemID] = false
            return
        end
        local location = newLocation(bag, slot)
        local status = C_AuctionHouse.GetItemCommodityStatus(location)
        -- Unknown: the game hasn't loaded the item; GET_ITEM_INFO_RECEIVED draws the list again.
        if status == commodity.Unknown or not C_AuctionHouse.IsSellItemValid(location, false) then
            return
        end
        entry = {
            itemID = itemID, bag = bag, slot = slot, link = info.hyperlink, icon = info.iconFileID,
            quality = info.quality, count = info.stackCount or 1, price = price or old, seenAt = seenAt,
            check = check, vendor = vendor, commodity = status == commodity.Commodity,
            name = C_Item.GetItemNameByID(itemID) or info.hyperlink or "",
        }
        byItem[itemID] = entry
        if price then
            list[#list + 1] = entry
        else
            stale[#stale + 1] = entry
        end
    end, true)
    sort(list, function(a, b)
        local va, vb = a.price * a.count, b.price * b.count
        if va ~= vb then
            return va > vb
        end
        return a.name < b.name
    end)
    return list, stale
end

-- The hidden items, whether or not they're in the bags, by name.
local function hiddenItems()
    local list = {}
    for itemID in pairs(module.db.hidden) do
        list[#list + 1] = {
            itemID = itemID, hidden = true, icon = C_Item.GetItemIconByID(itemID),
            quality = C_Item.GetItemQualityByID(itemID), count = C_Item.GetItemCount(itemID),
            name = C_Item.GetItemNameByID(itemID) or format(L.QUICKPOST_ITEM, itemID),
        }
    end
    sort(list, function(a, b)
        return a.name < b.name
    end)
    return list
end

-- Posting --------------------------------------------------------------------------------------

local panel
local parts = {} -- the panel's summary, empty text, buttons, dropdown, and list, once it's built
local open = false -- the auction house is open
local showingHidden = false -- the panel lists the hidden items
local reopen -- the button under the auction house that brings a closed panel back
local closed = false -- the player closed the panel; it stays closed until that button or a reload
local busy = false -- a post is out, waiting for the game's answer
local pending -- { commodity, args } of a post waiting on Blizzard's confirm popup
local busyTimer = ns.Frames.Timer(module)
local refreshButtons

local function setBusy(value)
    busy = value
    busyTimer:Cancel()
    if value then
        busyTimer:Start(POST_WAIT, function()
            setBusy(false)
        end)
    end
    if refreshButtons then
        refreshButtons()
    end
end

-- Whether one of Blizzard's sell frames still holds a post the game asked to confirm. Its popup's
-- Cancel leaves that post there, and the next time the popup is accepted (for our post too) it's
-- confirmed with ours, so while one waits nothing of ours posts. Read only.
local function sellTabPending()
    local frame = _G.AuctionHouseFrame
    local items, commodities = frame and frame.ItemSellFrame, frame and frame.CommoditiesSellFrame
    return (items and items.pendingPost ~= nil) or (commodities and commodities.pendingPost ~= nil) or false
end

-- Why a post can't go now, or nil when it can: one post at a time, only while the auction house's
-- message throttle is ready (Blizzard's own Post button waits the same way), and with the deposit.
local function blocked(entry)
    local popupUp = _G.StaticPopup_FindVisible and _G.StaticPopup_FindVisible(POPUP)
    local multisell = _G.AuctionHouseMultisellProgressFrame
    if busy or pending or popupUp or (multisell and multisell:IsShown())
        or not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return L.QUICKPOST_BUSY
    end
    if sellTabPending() then
        return L.QUICKPOST_SELL_TAB
    end
    local cost = deposit(entry, postQuantity(entry))
    if cost and GetMoney() < cost then
        return L.QUICKPOST_NO_DEPOSIT
    end
    return nil
end

local queueRefresh
local queueCheck

-- Posts the row's item at the row's price, from the click on its Post button. The slot is read
-- again first: the bags can change between drawing the list and the click. With Check Price
-- First, a price that's no longer fresh is checked instead.
local function post(entry)
    if not (open and entry) or blocked(entry) then
        return
    end
    if needsCheck(entry) then
        queueCheck(entry, true)
        return
    end
    local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
    if not (info and info.itemID == entry.itemID and not info.isLocked and not info.isBound) then
        queueRefresh()
        return
    end
    local location = newLocation(entry.bag, entry.slot)
    if not C_AuctionHouse.IsSellItemValid(location, true) then -- true: the game says why
        return
    end
    local quantity = postQuantity(entry)
    local args, needsConfirm
    if entry.commodity then
        args = { location, duration(), quantity, entry.price }
        needsConfirm = C_AuctionHouse.PostCommodity(location, duration(), quantity, entry.price)
    else
        args = { location, duration(), quantity, nil, entry.price }
        needsConfirm = C_AuctionHouse.PostItem(location, duration(), quantity, nil, entry.price)
    end
    if needsConfirm then
        pending = { commodity = entry.commodity, args = args }
    end
    setBusy(true)
end

-- Blizzard's confirm popup was accepted: confirm our post, if it's ours that's waiting.
local function onWarningAccept()
    local waiting = pending
    pending = nil
    if not waiting then
        return
    end
    if waiting.commodity then
        C_AuctionHouse.ConfirmPostCommodity(unpack(waiting.args, 1, 4))
    else
        C_AuctionHouse.ConfirmPostItem(unpack(waiting.args, 1, 5))
    end
end

-- The popup closed. After Accept, pending is already gone and the post's answer is on its way;
-- after Cancel, our post is dropped and the buttons take clicks again.
local function onWarningHide()
    if pending then
        pending = nil
        setBusy(false)
    end
end

-- Checking prices ------------------------------------------------------------------------------
-- A check is the search Blizzard's Sell tab sends for an item: by the item's key for a commodity
-- or anything not gear (SendSearchQuery), by its item ID across item levels for gear
-- (SendSellSearchQuery), sorted cheapest first. Searching isn't restricted, so the check needs no
-- click of its own; the answer comes as COMMODITY_ / ITEM_SEARCH_RESULTS_UPDATED. One check is out
-- at a time, sent only while the auction house's throttle is ready and no post is waiting.
--
-- Blizzard's own lists of an item's auctions (the Sell tab with an item in its box, an item picked
-- on the Buy or Auctions tab) redraw on every search answer, whoever asked, and the Sell tab picks
-- its price from it. So no check goes out while one of those shows: they wait, and say why. The
-- Browse list is a separate set of results that a search for one item doesn't touch.

local queue = {} -- entries waiting to be checked, in order
local queued = {} -- [itemID] = true while its check waits or is out
local current -- the entry whose check is out
local failed = {} -- [itemID] = true when its last check got no answer
local rescan -- { done, total, items = { [itemID] = true } } while a rescan runs
local checkTimer = ns.Frames.Timer(module) -- the answer's time limit
local retryTimer = ns.Frames.Timer(module) -- looks again while checks are held back
local sendNext

-- Whether Blizzard's window shows one item's auctions, which a search's answer would redraw.
-- Probed: when the window's modes can't be read, nothing is taken to show.
local function listingsShown()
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

local function sendCheck(entry)
    local sortOrder = Enum.AuctionHouseSortOrder
    local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
    local key = info and info.itemID == entry.itemID
        and C_AuctionHouse.GetItemKeyFromItem(newLocation(entry.bag, entry.slot))
        or C_AuctionHouse.MakeItemKey(entry.itemID)
    if entry.commodity then
        C_AuctionHouse.SendSearchQuery(key, { { sortOrder = sortOrder.Price, reverseSort = false } }, false)
        return
    end
    local sorts = { { sortOrder = sortOrder.Buyout, reverseSort = false } }
    local keyInfo = C_AuctionHouse.GetItemKeyInfo(key)
    if keyInfo and keyInfo.isEquipment then
        -- Its doc: the key's item level and suffix cleared, for every one of the item.
        C_AuctionHouse.SendSellSearchQuery(C_AuctionHouse.MakeItemKey(entry.itemID), sorts, false)
    else
        C_AuctionHouse.SendSearchQuery(key, sorts, false)
    end
end

-- The check that's out got its answer: `price` is the lowest found, false for nobody else
-- selling, or nil for no answer.
local function finishCheck(price)
    local entry = current
    current = nil
    checkTimer:Cancel()
    queued[entry.itemID] = nil
    if price == nil then
        failed[entry.itemID] = true
    else
        checked[entry.itemID] = { at = time(), price = price }
        if price then
            Prices.Learn(entry.itemID, price)
        end
    end
    if rescan and rescan.items[entry.itemID] then
        rescan.done = rescan.done + 1
    end
    queueRefresh()
    sendNext()
end

-- Sends the next check, or waits: for the answer that's out, a post, the throttle
-- (AUCTION_HOUSE_THROTTLED_SYSTEM_READY calls this again), or Blizzard's listings to close, which
-- has no event of its own, so that looks again in a moment.
function sendNext()
    retryTimer:Cancel()
    if current or not open then
        return
    end
    local entry = queue[1]
    if not entry then
        if rescan then
            rescan = nil
            queueRefresh()
        end
        return
    end
    if busy or pending or listingsShown() or not C_AuctionHouse.IsThrottledMessageSystemReady() then
        retryTimer:Start(CHECK_RETRY, sendNext)
        return
    end
    tremove(queue, 1)
    current = entry
    failed[entry.itemID] = nil
    checkTimer:Start(CHECK_WAIT, function()
        if current == entry then
            finishCheck(nil)
        end
    end)
    sendCheck(entry)
    if refreshButtons then
        refreshButtons()
    end
end

-- Puts an item's check in line: first for the player's click on its row, last for a rescan.
function queueCheck(entry, first)
    if queued[entry.itemID] then
        return
    end
    queued[entry.itemID] = true
    if first then
        tinsert(queue, 1, entry)
    else
        queue[#queue + 1] = entry
    end
    sendNext()
    if refreshButtons then
        refreshButtons()
    end
end

-- Drops every check waiting or out; an answer still coming is ignored.
local function stopChecks()
    wipe(queue)
    wipe(queued)
    current, rescan = nil, nil
    checkTimer:Cancel()
    retryTimer:Cancel()
end

-- The results of a search for one item: the first page, sorted cheapest first.
local function commodityResults(itemID)
    local results = {}
    for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(itemID) do
        results[#results + 1] = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
    end
    return results
end

local function itemResults(itemKey)
    local results = {}
    for i = 1, C_AuctionHouse.GetNumItemSearchResults(itemKey) do
        results[#results + 1] = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
    end
    return results
end

-- UPDATED can come before the results are in; RECEIVED says they are, with no item, so it's
-- taken for ours only once the client has results for our item.
local function onCommodityResults(_, itemID)
    if current and current.commodity and itemID == current.itemID
        and C_AuctionHouse.GetNumCommoditySearchResults(itemID) > 0 then
        finishCheck(Prices.LowestListing(commodityResults(itemID)) or false)
    end
end

local function onCommodityReceived()
    if current and current.commodity
        and C_AuctionHouse.HasSearchResults(C_AuctionHouse.MakeItemKey(current.itemID)) then
        finishCheck(Prices.LowestListing(commodityResults(current.itemID)) or false)
    end
end

local function onItemResults(_, itemKey)
    if current and not current.commodity and itemKey and itemKey.itemID == current.itemID then
        finishCheck(Prices.LowestListing(itemResults(itemKey)) or false)
    end
end

-- Rescan: checks every item listed, then those whose price is too old to list them. Again to stop.
local function toggleRescan()
    if rescan then
        stopChecks()
        queueRefresh()
        return
    end
    if not open or showingHidden then
        return
    end
    local list, stale = worthPosting()
    rescan = { done = 0, total = 0, items = {} }
    for _, group in ipairs({ list, stale }) do
        for _, entry in ipairs(group) do
            rescan.items[entry.itemID] = true
            rescan.total = rescan.total + 1
            queueCheck(entry) -- an item already waiting keeps its place
        end
    end
    if rescan and rescan.total == 0 then
        rescan = nil
    end
    queueRefresh()
end

local function onPostAnswered()
    setBusy(false)
    queueRefresh()
    sendNext()
end

-- The panel ------------------------------------------------------------------------------------

local checkIcon -- the check mark as text, once looked up; false when the client lacks it

local function checkMark()
    if checkIcon == nil then
        checkIcon = ns.Frames.HasAtlas(CHECK_ATLAS) and format("|A:%s:0:0|a", CHECK_ATLAS) or false
    end
    return checkIcon
end

local function toggleHidden(entry)
    local hidden = module.db.hidden
    hidden[entry.itemID] = not hidden[entry.itemID] or nil
    queueRefresh()
end

local function addLine(label, value)
    GameTooltip:AddDoubleLine(label, value, 1, 1, 1, 1, 1, 1)
end

-- The Post button's tooltip: everything the click will do, before it's clicked.
local function showPostTooltip(button)
    local entry = button:GetParent().entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    if entry.hidden then
        GameTooltip:SetText(L.QUICKPOST_UNHIDE_MENU)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetText(entry.link or entry.name)
    local quantity = postQuantity(entry)
    local total = entry.price * quantity
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_QUANTITY), quantity)
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_UNIT_PRICE), ns.Money(entry.price))
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_TOTAL_PRICE), ns.Money(total))
    addLine(L.QUICKPOST_CUT, ns.Money(total - Prices.AfterCut(total)))
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_SELL_PRICE), ns.Money((entry.vendor or 0) * quantity))
    local cost = deposit(entry, quantity)
    if cost then
        addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_DEPOSIT), ns.Money(cost))
    end
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_DURATION), DURATIONS[duration()])
    local now = time()
    local check = freshCheck(entry.itemID, now)
    if check then
        addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_CHECKED), ns.Text.Ago(now - check.at))
    end
    if entry.seenAt and not (check and check.price) then
        addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_SEEN), ns.Text.Ago(now - entry.seenAt))
    end
    if check and not check.price then
        GameTooltip:AddLine(L.QUICKPOST_NO_LISTINGS, 1, 1, 1, true)
    end
    if queued[entry.itemID] then
        GameTooltip:AddLine(L.QUICKPOST_CHECKING, 1, 1, 1, true)
    elseif failed[entry.itemID] then
        GameTooltip:AddLine(L.QUICKPOST_NO_ANSWER, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b, true)
    end
    local reason
    if needsCheck(entry) then
        reason = listingsShown() and L.QUICKPOST_CHECK_LISTINGS
        if not (reason or queued[entry.itemID]) then
            GameTooltip:AddLine(L.QUICKPOST_HINT_CHECK, GREEN_FONT_COLOR:GetRGB())
        end
    else
        reason = blocked(entry)
    end
    if reason then
        GameTooltip:AddLine(reason, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b, true)
    end
    GameTooltip:Show()
end

local function onRowEnter(row)
    local entry = row.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if entry.hidden then
        GameTooltip:SetItemByID(entry.itemID)
    else
        GameTooltip:SetBagItem(entry.bag, entry.slot)
    end
    GameTooltip:AddLine(entry.hidden and L.QUICKPOST_HINT_UNHIDE or L.QUICKPOST_HINT_HIDE, GREEN_FONT_COLOR:GetRGB())
    GameTooltip:Show()
end

local function onRowClick(row, button)
    local entry = row.entry
    if button ~= "RightButton" or not entry then
        return
    end
    ns.Menus.Open(row, function(_, root)
        root:CreateTitle(entry.name)
        root:CreateButton(entry.hidden and L.QUICKPOST_UNHIDE_MENU or L.QUICKPOST_HIDE_MENU, function()
            toggleHidden(entry)
        end)
    end)
end

local function onPostClick(button)
    local entry = button:GetParent().entry
    if not entry then
        return
    end
    if entry.hidden then
        toggleHidden(entry)
    elseif needsCheck(entry) then
        queueCheck(entry, true)
    else
        post(entry)
    end
end

local function buildRow(row)
    row:RegisterForClicks("RightButtonUp")
    row:SetScript("OnClick", onRowClick)
    row:SetScript("OnEnter", onRowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    ns.Frames.RowTexture(row, "HIGHLIGHT", "Options_List_Hover", 1, 1, 1, 0.08)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 8, ROW_HEIGHT - 8)
    -- Set in from the list's edge, under the top row's text (SUMMARY_LEFT, less the inset's 7).
    row.icon:SetPoint("LEFT", SUMMARY_LEFT - 7, 0)
    row.post = ns.Frames.Button(row, L.QUICKPOST_POST, BUTTON_WIDTH)
    row.post:SetPoint("RIGHT", -4, 0)
    row.post:SetMotionScriptsWhileDisabled(true) -- a greyed-out button still says why
    row.post:SetScript("OnClick", onPostClick)
    row.post:SetScript("OnEnter", showPostTooltip)
    row.post:SetScript("OnLeave", GameTooltip_Hide)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 6, -1)
    row.name:SetPoint("RIGHT", row.post, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.info:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 1)
    row.info:SetPoint("RIGHT", row.post, "LEFT", -6, 0)
    row.info:SetJustifyH("LEFT")
    row.info:SetWordWrap(false)
end

-- The button says what a click does: Show for a hidden item, Check while its price needs
-- checking (greyed out while the check waits or can't go), and Post.
local function updatePostButton(row)
    local entry = row.entry
    if not entry then
        return
    end
    if entry.hidden then
        row.post:SetText(L.QUICKPOST_UNHIDE)
        row.post:SetEnabled(true)
    elseif needsCheck(entry) then
        row.post:SetText(L.QUICKPOST_CHECK)
        row.post:SetEnabled(not (queued[entry.itemID] or listingsShown()))
    else
        row.post:SetText(L.QUICKPOST_POST)
        row.post:SetEnabled(not blocked(entry))
    end
    if GameTooltip:IsOwned(row.post) then
        showPostTooltip(row.post)
    end
end

local function initRow(row, entry)
    if not row.icon then
        buildRow(row)
    end
    row.entry = entry
    row.icon:SetTexture(entry.icon or 134400) -- the question mark, while the item loads
    row.name:SetText(entry.name)
    local color = ns.Colors.Quality(entry.quality)
    row.name:SetTextColor(color.r, color.g, color.b)
    if entry.hidden then
        row.info:SetText(format(L.QUICKPOST_HIDDEN_INFO, entry.count or 0))
    else
        local text = format(L.QUICKPOST_ROW_INFO, entry.count, ns.Money(entry.price))
        local mark = entry.check and checkMark()
        row.info:SetText(mark and text .. " " .. mark or text)
    end
    updatePostButton(row)
end

-- A button of ours as wide as its text, never under `least`.
local function fitButton(button, text, least)
    button:SetText(text)
    local width = max(least, button:GetTextWidth() + 24)
    button:SetWidth(width)
    return width
end

local function updateRescan()
    local button = parts.rescan
    fitButton(button, rescan and L.QUICKPOST_STOP or L.QUICKPOST_RESCAN, 72)
    button:SetEnabled(rescan ~= nil or (not showingHidden and Prices.Available()))
end

function refreshButtons()
    if panel and open then
        parts.scrollBox:ForEachFrame(updatePostButton)
        updateRescan()
    end
end

local expiryTimer = ns.Frames.Timer(module)

-- The top row's text, centered on the row: one line in white, or two as a row reads, the first in
-- the game's gold and the second (the total) in white under it. Two font strings, not one with
-- line spacing: the game draws an inline texture in a spaced multi-line string too high, which put
-- the total's coins above its digits.
local function setSummary(first, second)
    local summary, info = parts.summary, parts.summaryInfo
    summary:SetTextColor((second and _G.NORMAL_FONT_COLOR or _G.HIGHLIGHT_FONT_COLOR):GetRGB())
    summary:SetText(first or "")
    info:SetText(second or "")
    -- Our own strings' heights, so a first line that wraps keeps the block centered.
    local height = summary:GetStringHeight()
    if second then
        height = height + SUMMARY_GAP + info:GetStringHeight()
    end
    summary:SetPoint("TOPLEFT", panel, "TOPLEFT", SUMMARY_LEFT, SUMMARY_MIDDLE + height / 2)
end

local function refresh()
    if not (panel and open and panel:IsShown()) then
        return
    end
    local list = showingHidden and hiddenItems() or worthPosting()
    parts.scrollBox:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.RetainScrollPosition)
    local count = 0
    for _ in pairs(module.db.hidden) do
        count = count + 1
    end
    local toggleText
    if showingHidden then
        setSummary(format(ns.Text.Plural(L.QUICKPOST_HIDDEN_SUMMARY, #list), #list))
        parts.empty:SetText(#list == 0 and L.QUICKPOST_HIDDEN_EMPTY or "")
        toggleText = L.QUICKPOST_BACK
    else
        local total, soonest = 0, nil
        local now = time()
        for _, entry in ipairs(list) do
            total = total + entry.price * entry.count
            if entry.check then
                local left = entry.check.at + CHECK_AGE - now
                soonest = soonest and min(soonest, left) or left
            end
        end
        -- When a checked price goes stale, the row's price and button change back.
        expiryTimer:Cancel()
        if soonest then
            expiryTimer:Start(max(soonest, 0) + 0.5, queueRefresh)
        end
        if rescan then
            setSummary(format(L.QUICKPOST_RESCANNING, rescan.done, rescan.total))
        elseif #list > 0 then
            local text = format(ns.Text.Plural(L.QUICKPOST_SUMMARY, #list), #list, ns.Money(total))
            local first, rest = text:match("^([^\n]*)\n(.*)$")
            setSummary(first or text, rest)
        else
            setSummary()
        end
        if #list > 0 then
            parts.empty:SetText("")
        else
            parts.empty:SetText(Prices.Available() and L.QUICKPOST_EMPTY or L.QUICKPOST_EMPTY_NO_PRICES)
        end
        toggleText = format(L.QUICKPOST_HIDDEN, count)
    end
    -- The dropdown takes the rest of the bottom row, whatever the button's text needs.
    local width = fitButton(parts.toggle, toggleText, 80)
    parts.price:SetWidth(WIDTH - 32 - width)
    updateRescan()
end
queueRefresh = ns.Frames.Coalesce(refresh, 0.1, module)

local function setPrice(value)
    ns.SetOption(module.name, "price", value)
end

local function priceName(value)
    for _, choice in ipairs(PRICE_CHOICES) do
        if choice[1] == value then
            return choice[2]
        end
    end
    return PRICE_CHOICES[1][2]
end

local function showPriceTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(L.QUICKPOST_PRICE)
    GameTooltip:AddLine(L.QUICKPOST_PRICE_DESC, 1, 1, 1, true)
    GameTooltip:Show()
end

local function showRescanTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.QUICKPOST_RESCAN)
    GameTooltip:AddLine(L.QUICKPOST_RESCAN_DESC, 1, 1, 1, true)
    if listingsShown() then
        GameTooltip:AddLine(L.QUICKPOST_CHECK_LISTINGS, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b, true)
    end
    GameTooltip:Show()
end

-- The Post Price dropdown: Blizzard's, or, without its template (Mainline's), a button that steps
-- through the choices. Either sets the option, so it's the same one Settings shows.
local function newPriceDropdown(parent)
    local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    if ok and dropdown and dropdown.SetupMenu then
        ns.Menus.SetupDropdown(dropdown, function(_, root)
            for _, choice in ipairs(PRICE_CHOICES) do
                root:CreateRadio(choice[2], function(value)
                    return module.db.price == value
                end, setPrice, choice[1])
            end
        end)
        dropdown.update = function(self)
            self:GenerateMenu()
        end
    else
        dropdown = ns.Frames.Button(parent, priceName(module.db.price), 140, function()
            setPrice(module.db.price == "check" and "seen" or "check")
        end)
        dropdown.update = function(self)
            self:SetText(priceName(module.db.price))
        end
    end
    dropdown:HookScript("OnEnter", showPriceTooltip)
    dropdown:HookScript("OnLeave", GameTooltip_Hide)
    return dropdown
end

local function build()
    local frame = _G.AuctionHouseFrame
    if panel or not frame then
        return
    end
    local ok, f = pcall(CreateFrame, "Frame", nil, frame, "ButtonFrameTemplate")
    if not (ok and f) then
        f = CreateFrame("Frame", nil, frame, "BasicFrameTemplateWithInset")
    end
    if _G.ButtonFrameTemplate_HidePortrait then
        _G.ButtonFrameTemplate_HidePortrait(f)
    end
    f:EnableMouse(true)
    f:SetWidth(WIDTH)
    f:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
    f:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 0)
    local gray = ns.Colors.GRAY
    local title = format(L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title .. "|r",
        L.QUICKPOST_TITLE)
    if f.SetTitle then
        f:SetTitle(title)
    elseif f.TitleText then
        f.TitleText:SetText(title)
    end

    -- The top row: the summary, or a rescan's progress, beside the Rescan button.
    -- Laid out as one of the list's rows: as tall, and the Rescan button as wide as the rows'
    -- buttons and in their column. The text is placed by setSummary.
    local rescanButton = ns.Frames.Button(f, L.QUICKPOST_RESCAN, BUTTON_WIDTH, toggleRescan)
    rescanButton:SetPoint("TOPRIGHT", -32, -TOP - (ROW_HEIGHT - 22) / 2)
    rescanButton:SetMotionScriptsWhileDisabled(true)
    rescanButton:SetScript("OnEnter", showRescanTooltip)
    rescanButton:SetScript("OnLeave", GameTooltip_Hide)
    parts.rescan = rescanButton

    -- The first line (setSummary colors it); a long one wraps once.
    local summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", SUMMARY_LEFT, SUMMARY_MIDDLE)
    summary:SetPoint("RIGHT", rescanButton, "LEFT", -6, 0)
    summary:SetJustifyH("LEFT")
    summary:SetMaxLines(2)
    parts.summary = summary
    -- The second line in white, as a row's info.
    local summaryInfo = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summaryInfo:SetPoint("TOPLEFT", summary, "BOTTOMLEFT", 0, -SUMMARY_GAP)
    summaryInfo:SetPoint("RIGHT", rescanButton, "LEFT", -6, 0)
    summaryInfo:SetJustifyH("LEFT")
    summaryInfo:SetWordWrap(false)
    parts.summaryInfo = summaryInfo

    local inset = f.Inset or ns.Frames.Inset(f)
    inset:ClearAllPoints()
    inset:SetPoint("TOPLEFT", 4, -TOP - ROW_HEIGHT - 2)
    inset:SetPoint("BOTTOMRIGHT", -6, 34)

    local scrollBox = CreateFrame("Frame", nil, inset, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 3, -3)
    scrollBox:SetPoint("BOTTOMRIGHT", -22, 3) -- room for the scroll bar inside the inset's border
    local scrollBar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 5, -4)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 5, 4)
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW_HEIGHT)
    view:SetElementInitializer("Button", initRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
    parts.scrollBox = scrollBox

    local empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("LEFT", 16, 0)
    empty:SetPoint("RIGHT", -16, 0)
    empty:SetJustifyH("CENTER")
    parts.empty = empty

    -- The bottom row: the Hidden button at the left, and the Post Price dropdown in the rest. In
    -- line with the top row's text and Rescan button, clear of the window's border and the list.
    local toggle = ns.Frames.Button(f, nil, 80, function()
        showingHidden = not showingHidden
        refresh()
    end)
    toggle:SetPoint("BOTTOMLEFT", 11, 7)
    parts.toggle = toggle

    local price = newPriceDropdown(f)
    price:SetPoint("LEFT", toggle, "RIGHT", 8, 0)
    price:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    price:update()
    parts.price = price

    -- The panel's own close button leaves a button under the auction house's right corner, in
    -- line with its tabs, to bring the panel back. Not inside the window: the Auctions tab's
    -- Cancel Auction button has the bottom right corner.
    reopen = ns.Frames.Button(frame, L.QUICKPOST_TITLE, 100, function()
        closed = false
        reopen:Hide()
        f:Show()
        refresh()
    end)
    reopen:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -4, -2)
    reopen:Hide()
    if f.CloseButton then
        f.CloseButton:HookScript("OnClick", function()
            closed = true
            f:Hide()
            reopen:Show()
        end)
    end
    panel = f
end

-- Opening and closing --------------------------------------------------------------------------

-- Listened to only while the auction house is open.
local OPEN_EVENTS = {
    BAG_UPDATE_DELAYED = function() queueRefresh() end,
    ITEM_LOCK_CHANGED = function() queueRefresh() end, -- a failed post unlocks its slot
    GET_ITEM_INFO_RECEIVED = function() queueRefresh() end,
    PLAYER_MONEY = function() refreshButtons() end,
    AUCTION_HOUSE_THROTTLED_SYSTEM_READY = function()
        refreshButtons()
        sendNext()
    end,
    AUCTION_HOUSE_THROTTLED_MESSAGE_SENT = function() refreshButtons() end,
    AUCTION_HOUSE_AUCTION_CREATED = onPostAnswered,
    AUCTION_HOUSE_SHOW_ERROR = onPostAnswered,
    COMMODITY_SEARCH_RESULTS_UPDATED = onCommodityResults,
    COMMODITY_SEARCH_RESULTS_RECEIVED = onCommodityReceived,
    ITEM_SEARCH_RESULTS_UPDATED = onItemResults,
}

local function onShow()
    if not panel then
        return
    end
    open = true
    showingHidden = false
    for event, fn in pairs(OPEN_EVENTS) do
        module:On(event, fn)
    end
    panel:SetShown(not closed)
    reopen:SetShown(closed)
    refresh()
end

-- Checks stop with the auction house; prices checked stay fresh for their two minutes.
local function onHide()
    open, pending = false, nil
    stopChecks()
    expiryTimer:Cancel()
    setBusy(false)
    for event, fn in pairs(OPEN_EVENTS) do
        module:Off(event, fn)
    end
end

-- After Blizzard's call, not in it: the buttons follow, and a check held back may go.
local onTabChanged = ns.Frames.Coalesce(function()
    if open then
        refreshButtons()
        sendNext()
    end
end, 0.1, module)

local function onLoaded()
    build()
    local frame = _G.AuctionHouseFrame
    if not (panel and frame) then
        return
    end
    module:HookScript(frame, "OnShow", onShow)
    module:HookScript(frame, "OnHide", onHide)
    -- Blizzard's listings showing or going (listingsShown) have no event: these are what change it.
    module:Hook(frame, "SetDisplayMode", onTabChanged)
    module:Hook(frame.AuctionsFrame, "SetDisplayMode", onTabChanged)
    module:Hook(frame.ItemSellFrame, "SetItem", onTabChanged)
    module:Hook(frame.CommoditiesSellFrame, "SetItem", onTabChanged)
    local dialog = _G.StaticPopupDialogs and _G.StaticPopupDialogs[POPUP]
    module:Hook(dialog, "OnAccept", onWarningAccept)
    module:Hook(dialog, "OnHide", onWarningHide)
    if frame:IsShown() then -- turned on with the auction house already open
        onShow()
    end
end

-- Prices change often while the house is browsed (coalesced); whether there are any at all
-- changes the module's Problem.
local hadPrices
Prices.OnChanged(function()
    if not module.enabled then
        return
    end
    local has = Prices.Available()
    if has ~= hadPrices then
        hadPrices = has
        ns.RefreshSetting(module.name)
    end
    if open then
        queueRefresh()
    end
end)

function module:OnEnable()
    hadPrices = Prices.Available()
    ns.AddOns.WhenLoaded(ADDON, onLoaded)
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, onLoaded)
    onHide()
    if panel then
        panel:Hide()
        reopen:Hide()
    end
end

-- Post Price, from Settings or the panel's dropdown: the buttons and the dropdown follow.
function module:OnOptionChanged(key)
    if key == "price" and panel then
        parts.price:update()
        if open then
            queueRefresh()
        end
    end
end
