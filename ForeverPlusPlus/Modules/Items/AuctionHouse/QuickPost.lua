-- Auction House's Quick Post (a module of its own, QuickPost, up to 1.10.0): a narrow panel at the
-- auction house's right edge listing the items in the bags that sell there for more than a vendor
-- pays, after the house's cut, each with a Post button that puts it up at the lowest price seen.
-- A click or Shift click on a row searches Blizzard's Buy tab for
-- the item, to see every listing (a Shift click links it in a chat box being typed in instead:
-- AuctionSearch.Click, as Recipe Shopping's rows). A right click keeps an item off the list (for
-- this character), and the Hidden button at the bottom lists those to bring one back. Quest items
-- are left out unless the Quest Items option is on: one a quest still needs shouldn't be a click
-- from sold, but a player keeping a quest may have no more use for what it gave.
--
-- Posting goes straight through C_AuctionHouse.PostItem / PostCommodity from our own button's
-- click. Both are restricted to a hardware event, and the click is one, so one click posts one
-- thing and nothing ever posts by itself. Blizzard's Sell tab isn't used: putting the item in it
-- means calling its frame's SetPostItem from our code, which taints what that frame does next and
-- still leaves a second click on its own button. Its price is Blizzard's; ours is the one the row
-- and the button's tooltip show. A commodity posts all of it unless the player lowers the number
-- in its row's quantity box (see The quantity box).
--
-- When the game wants a post confirmed (AUCTION_HOUSE_POST_WARNING: on this client, the weekly
-- maintenance warning), Blizzard's own popup shows, and its Accept confirms only what its sell
-- frames hold. A hook on that Accept confirms ours, still inside the player's click.
--
-- The price is the one last seen (Lib/Prices.lua), or, with Post Price set to Check Price First,
-- one checked just now: the first click on a row searches for that item, and the next posts at
-- what the search found. A search's answer comes later as an event, so one click can't do both.
-- The Rescan button at the top checks every listed item, and items whose price is too old to be
-- listed, one search each (Lib/AuctionSearch.lua). A checked price is used in either mode while
-- it's fresh (CHECK_AGE). The panel is the one beside the auction house our modules share
-- (Lib/AuctionPanel.lua), as one view of it.
local _, ns = ...

local L = ns.L

local ipairs, pairs, sort, format, time, tonumber, unpack, min, max, select = ipairs, pairs, table.sort,
    string.format, time, tonumber, unpack, math.min, math.max, select
local huge = math.huge
local C_AuctionHouse, C_Container, C_Item, C_CVar = C_AuctionHouse, C_Container, C_Item, C_CVar
local GetMoney, GameTooltip = GetMoney, GameTooltip
local Enum, GREEN_FONT_COLOR, RED_FONT_COLOR = Enum, GREEN_FONT_COLOR, RED_FONT_COLOR

local Prices, AuctionPanel, AuctionSearch = ns.Prices, ns.AuctionPanel, ns.AuctionSearch

local ADDON = "Blizzard_AuctionHouseUI"
local POPUP = "AUCTION_HOUSE_POST_WARNING" -- Blizzard's popup for a post the game wants confirmed
local DURATION_CVAR = "auctionHouseDurationDropdown" -- the duration last picked on the Sell tab
local WIDTH = AuctionPanel.WIDTH
local POST_WAIT = 10 -- seconds to wait for the game's answer to a post before taking clicks again
-- Seconds a checked price stays good to post at: long enough to post several stacks of one item
-- after one check (each post waits for its answer, about a second), short enough that the market
-- rarely moves in between.
local CHECK_AGE = 120
local CHECK_ATLAS = "common-icon-checkmark" -- Blizzard's check mark, beside a checked price

local PRICE_CHOICES = {
    { "seen", L.QUICKPOST_PRICE_SEEN },
    { "check", L.QUICKPOST_PRICE_CHECK },
}

local module = ns.modules.AuctionHouse:NewPart({
    key = "quickPost", name = L.QUICKPOST_TITLE, description = L.QUICKPOST_DESC,
    section = L.QUICKPOST_TITLE,
}, {
    quickPost = false,
    postPrice = "seen", -- "seen": post at the price last seen; "check": check it first
    postQuest = false, -- list quest items too; off, one a quest may still need never shows
    tipCut = true, -- the Post tooltip's Auction House Cut line
    tipVendor = true, -- the Post tooltip's Vendor Price line
    -- Data, not settings: [itemID] = true for each item kept off the list. Per character, since
    -- what's kept depends on that character's professions and gear.
    postHidden = {},
})
module.presets = { developer = { enabled = true } }
module.added = "1.10.0"
module.perCharacter = { postHidden = true }

-- Its searches' owner in Lib/AuctionSearch.lua and its view's name in Lib/AuctionPanel.lua: the
-- part's own, since `module.name` is Auction House's, which Recipe Shopping shares.
local OWNER = "QuickPost"

module:AddOptions({
    { key = "postPrice", name = L.QUICKPOST_PRICE, description = L.QUICKPOST_PRICE_DESC, choices = PRICE_CHOICES },
    { key = "postQuest", name = L.QUICKPOST_QUEST, description = L.QUICKPOST_QUEST_DESC, added = "2.0.0" },
    { key = "tipCut", name = L.QUICKPOST_TIP_CUT, description = L.QUICKPOST_TIP_CUT_DESC, added = "2.0.0" },
    { key = "tipVendor", name = L.QUICKPOST_VENDOR, description = L.QUICKPOST_VENDOR_DESC, added = "2.0.0" },
})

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
        text = L.AUCTIONPRICES_NEEDED,
        description = L.QUICKPOST_NO_PRICES_DESC,
        goTo = { module = "AuctionHouse", key = "auctionPrices" },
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
    return module.db.postPrice == "check" and not freshCheck(entry.itemID)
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

-- How many of a commodity the player chose to post, by item, from the row's quantity box: nil
-- for all of them, the default. Kept only while the auction house is open, as Blizzard's Sell
-- tab starts each item afresh.
local chosen = {}

-- How many a click posts now: the player's choice, from 1 up to what postQuantity allows.
local function quantityOf(entry)
    local most = postQuantity(entry)
    local want = entry.commodity and chosen[entry.itemID]
    if want then
        return max(1, min(want, most))
    end
    return most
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
    local hidden, listQuest = module.db.postHidden, module.db.postQuest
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
        if not (price or old) or (not listQuest and isQuestItem(bag, slot, itemID)) then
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
    for itemID in pairs(module.db.postHidden) do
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

local panel -- our view's content in the shared panel, once it's built
local parts = {} -- the panel's summary, empty text, buttons, dropdown, and list, once it's built
local open = false -- the auction house is open
local showingHidden = false -- the panel lists the hidden items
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
    local cost = deposit(entry, quantityOf(entry))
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
    local quantity = quantityOf(entry)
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
-- A check is one search for the item (Lib/AuctionSearch.lua), which waits while a post of ours is
-- out and while Blizzard's own list of one item's auctions shows (the tooltips say why).

local failed = {} -- [itemID] = true when its last check got no answer
local rescan -- { done, total, items = { [itemID] = true } } while a rescan runs

local listingsShown = AuctionSearch.ListingsShown

local function queued(itemID)
    return AuctionSearch.IsQueued(OWNER, itemID)
end

-- A check's answer: `answer.price` is the lowest found, false for nobody else selling; no answer
-- at all leaves the check failed.
local function finishCheck(request, answer)
    local itemID = request.itemID
    if answer == nil then
        failed[itemID] = true
    else
        checked[itemID] = { at = time(), price = answer.price }
        if answer.price then
            Prices.Learn(itemID, answer.price)
        end
    end
    if rescan and rescan.items[itemID] then
        rescan.done = rescan.done + 1
        if rescan.done >= rescan.total then
            rescan = nil
        end
    end
    queueRefresh()
end

local function onCheckSent(request)
    failed[request.itemID] = nil
    if refreshButtons then
        refreshButtons()
    end
end

-- Puts an item's check in line: first for the player's click on its row, last for a rescan. The
-- key is read from the bag slot as the search goes, since the bags can change while it waits.
function queueCheck(entry, first)
    AuctionSearch.Queue({
        owner = OWNER,
        itemID = entry.itemID,
        commodity = entry.commodity,
        key = function()
            local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
            return info and info.itemID == entry.itemID
                and C_AuctionHouse.GetItemKeyFromItem(newLocation(entry.bag, entry.slot)) or nil
        end,
        done = finishCheck,
        sent = onCheckSent,
    }, first)
    if refreshButtons then
        refreshButtons()
    end
end

-- Drops every check waiting or out; an answer still coming is ignored.
local function stopChecks()
    AuctionSearch.Stop(OWNER)
    rescan = nil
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
    AuctionSearch.Poke()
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
    local hidden = module.db.postHidden
    hidden[entry.itemID] = not hidden[entry.itemID] or nil
    queueRefresh()
end

local ColorText = ns.ItemTooltip.ColorText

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
    local db = module.db
    local quantity = quantityOf(entry)
    local total = entry.price * quantity
    local now = time()
    local check = freshCheck(entry.itemID, now)
    -- The post: how many, at what price, for how long. The price's age sits before it, as on
    -- Auction Prices' lines: a checked price's with the row's check mark, a seen one's in the
    -- player's Scan Age Color.
    local age
    if check and check.price then
        local mark = checkMark()
        age = ColorText(ns.Text.Ago(now - check.at), "gray")
        age = mark and (mark .. " " .. age) or age
    elseif entry.seenAt then
        age = ColorText(Prices.AgeText(now - entry.seenAt), Prices.AgeColor(now - entry.seenAt))
    end
    local unit = ns.Money(entry.price)
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_QUANTITY), quantity)
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_UNIT_PRICE), age and (age .. "  " .. unit) or unit)
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_DURATION), DURATIONS[duration()])
    -- The money: what it sells for, what the house keeps, what that leaves, and what posting costs.
    -- The deposit is the game's own answer (deposit), so a patch's change to it shows here.
    GameTooltip:AddLine(" ")
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_TOTAL_PRICE), ns.Money(total))
    if db.tipCut then
        addLine(L.QUICKPOST_CUT, ns.Money(total - Prices.AfterCut(total)))
    end
    addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_RECEIVE), ns.Money(Prices.AfterCut(total)))
    local cost = deposit(entry, quantity)
    if cost then
        addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_DEPOSIT), ns.Money(cost))
    end
    -- What a vendor pays for the same, to compare: always less, or the item wouldn't be listed.
    if db.tipVendor and entry.vendor then
        GameTooltip:AddLine(" ")
        addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_VENDOR), ns.Money(entry.vendor * quantity))
    end
    if check and not check.price then
        GameTooltip:AddLine(L.QUICKPOST_NO_LISTINGS, 1, 1, 1, true)
    end
    if queued(entry.itemID) then
        GameTooltip:AddLine(L.QUICKPOST_CHECKING, 1, 1, 1, true)
    elseif failed[entry.itemID] then
        GameTooltip:AddLine(L.QUICKPOST_NO_ANSWER, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b, true)
    end
    local reason
    if needsCheck(entry) then
        reason = listingsShown() and L.QUICKPOST_CHECK_LISTINGS
        if not (reason or queued(entry.itemID)) then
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
        GameTooltip:AddLine(L.QUICKPOST_HINT_SEARCH, GREEN_FONT_COLOR:GetRGB())
    end
    GameTooltip:AddLine(entry.hidden and L.QUICKPOST_HINT_UNHIDE or L.QUICKPOST_HINT_HIDE, GREEN_FONT_COLOR:GetRGB())
    GameTooltip:Show()
end

local function onRowClick(row, button)
    local entry = row.entry
    if not entry then
        return
    end
    if button ~= "RightButton" then
        if open and not entry.hidden then
            AuctionSearch.Click(entry.itemID, entry.link)
        end
        return
    end
    ns.Menus.Open(row, function(_, root)
        root:CreateTitle(entry.name)
        if not entry.hidden then
            root:CreateButton(L.QUICKPOST_SEARCH_MENU, function()
                if open then
                    AuctionSearch.Browse(entry.itemID)
                end
            end)
        end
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
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", onRowClick)
    row:SetScript("OnEnter", onRowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    AuctionPanel.BuildRow(row, L.QUICKPOST_POST)
    row.button:SetScript("OnClick", onPostClick)
    row.button:SetScript("OnEnter", showPostTooltip)
    row.button:SetScript("OnLeave", GameTooltip_Hide)
end

-- The button says what a click does: Show for a hidden item, Check while its price needs
-- checking (greyed out while the check waits or can't go), and Post.
local function updatePostButton(row)
    local entry = row.entry
    if not entry then
        return
    end
    if entry.hidden then
        row.button:SetText(L.QUICKPOST_UNHIDE)
        row.button:SetEnabled(true)
    elseif needsCheck(entry) then
        row.button:SetText(L.QUICKPOST_CHECK)
        row.button:SetEnabled(not (queued(entry.itemID) or listingsShown()))
    else
        row.button:SetText(L.QUICKPOST_POST)
        row.button:SetEnabled(not blocked(entry))
    end
    if GameTooltip:IsOwned(row.button) then
        showPostTooltip(row.button)
    end
end

-- The quantity box -----------------------------------------------------------------------------
-- A commodity row with more than one starts its info line with how many to post: a box of
-- Blizzard's (InputBoxTemplate, as the Sell tab's Quantity box is), then "/ 20" for how many are
-- in the bags. It starts at all of them, so a player who never touches it posts as before; typing
-- or the mouse wheel over it changes it, from 1 to all. Anything else is one auction a click
-- already, so its row has no box. The post itself stays in the Post button's click.

local BOX_TEMPLATE = "InputBoxTemplate"
local BOX_WIDTH, BOX_HEIGHT = 34, 16
-- The template's art reaches 5 px left of the box; the box sits so that art lines up with the
-- name, and the info line's text starts 4 px after it. BOX_INDENT is the room that takes.
local BOX_LEFT = 6 + 5
local BOX_INDENT = 5 + BOX_WIDTH + 4

local filling = false -- a box is being written from its row, not typed in

local function showQuantityTooltip(box)
    GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.QUICKPOST_QUANTITY)
    GameTooltip:AddLine(L.QUICKPOST_QUANTITY_DESC, 1, 1, 1, true)
    GameTooltip:Show()
end

-- Writes what a click posts now into the row's box.
local function fillBox(box, entry)
    filling = true
    box:SetText(format("%d", quantityOf(entry)))
    filling = false
end

-- The player's number for the row's item, kept from 1 to all, and all kept as nothing. The Post
-- button and its tooltip follow (the deposit is for the new number).
local function choose(row, value)
    local entry = row.entry
    if not (entry and entry.commodity and not entry.hidden and value) then
        return
    end
    local most = postQuantity(entry)
    value = max(1, min(value, most))
    chosen[entry.itemID] = value < most and value or nil
    updatePostButton(row)
end

-- The row's box, or false on a client without the template. Our own frame: its scripts are hooked
-- over the template's (which clear focus on Escape and highlight the text on focus).
local function newQuantityBox(row)
    if not ns.Frames.HasTemplate(BOX_TEMPLATE) then
        return false
    end
    local box = CreateFrame("EditBox", nil, row, BOX_TEMPLATE)
    box:SetSize(BOX_WIDTH, BOX_HEIGHT)
    box:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", BOX_LEFT, -1)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(5)
    box:SetJustifyH("CENTER")
    box:SetFontObject("GameFontHighlightSmall")
    box:HookScript("OnTextChanged", function(self, userInput)
        if userInput and not filling then
            choose(row, tonumber(self:GetText()))
        end
    end)
    -- Leaving it shows the number a click posts: an empty box, or one past all, is set right.
    box:HookScript("OnEditFocusLost", function(self)
        if row.entry and not row.entry.hidden then
            fillBox(self, row.entry)
        end
    end)
    box:HookScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    box:EnableMouseWheel(true)
    box:HookScript("OnMouseWheel", function(self, delta)
        local entry = row.entry
        if entry and not entry.hidden then
            choose(row, quantityOf(entry) + (delta > 0 and 1 or -1))
            fillBox(self, entry)
        end
    end)
    box:HookScript("OnEnter", showQuantityTooltip)
    box:HookScript("OnLeave", GameTooltip_Hide)
    box:Hide()
    return box
end

-- Shows the box on a commodity row with more than one, and puts the info line after it, or where
-- BuildRow put it.
local function placeBox(row, entry)
    local box = row.quantity
    local boxed = box and not entry.hidden and entry.commodity and entry.count > 1 or false
    if box then
        -- A row the list gave another item: what was being typed was for the one before.
        if box:HasFocus() and (not boxed or row.boxItem ~= entry.itemID) then
            box:ClearFocus()
        end
        box:SetShown(boxed)
        if boxed and not box:HasFocus() then
            fillBox(box, entry)
        end
        row.boxItem = entry.itemID
    end
    row.info:ClearAllPoints()
    if boxed then
        row.info:SetPoint("LEFT", box, "RIGHT", 4, 0)
    else
        row.info:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 6, 1)
    end
    row.info:SetPoint("RIGHT", row.button, "LEFT", -6, 0)
    return boxed
end

local function initRow(row, entry)
    if not row.icon then
        buildRow(row)
        row.quantity = newQuantityBox(row)
    end
    row.entry = entry
    row.icon:SetTexture(entry.icon or 134400) -- the question mark, while the item loads
    row.name:SetText(entry.name)
    local color = ns.Colors.Quality(entry.quality)
    row.name:SetTextColor(color.r, color.g, color.b)
    local boxed = placeBox(row, entry)
    if entry.hidden then
        row.info:SetText(format(L.QUICKPOST_HIDDEN_INFO, entry.count or 0))
    else
        local line = boxed and L.QUICKPOST_ROW_INFO_OF or L.QUICKPOST_ROW_INFO
        local text = format(line, entry.count, ns.Money(entry.price))
        local short = format(line, entry.count, ns.MoneyShort(entry.price))
        local mark = entry.check and checkMark()
        if mark then
            text, short = text .. " " .. mark, short .. " " .. mark
        end
        AuctionPanel.SetInfo(row, text, short, boxed and BOX_INDENT or nil)
    end
    updatePostButton(row)
end

local fitButton = AuctionPanel.FitButton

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

-- The top row's text (AuctionPanel.TopRow): one line, or two with the total under the first.
local function setSummary(first, second)
    parts.setSummary(first, second)
end

local view -- our view of the shared panel

local function refresh()
    if not (panel and open and AuctionPanel.Shows(view)) then
        return
    end
    local list = showingHidden and hiddenItems() or worthPosting()
    parts.scrollBox:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.RetainScrollPosition)
    local count = 0
    for _ in pairs(module.db.postHidden) do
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
    ns.SetOption(module.name, "postPrice", value)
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
    local stepper
    local dropdown = ns.SettingsKit.NewDropdown(parent, nil, function()
        return PRICE_CHOICES
    end, function()
        return module.db.postPrice
    end, setPrice, function()
        stepper = ns.Frames.Button(parent, priceName(module.db.postPrice), 140, function()
            setPrice(module.db.postPrice == "check" and "seen" or "check")
        end)
        stepper.update = function(self)
            self:SetText(priceName(module.db.postPrice))
        end
        return stepper
    end)
    ---@cast dropdown table
    if not stepper then
        dropdown.update = function(self)
            self:GenerateMenu()
        end
    end
    dropdown:HookScript("OnEnter", showPriceTooltip)
    dropdown:HookScript("OnLeave", GameTooltip_Hide)
    return dropdown
end

-- Our view's content, once, in the shared panel (Lib/AuctionPanel.lua).
local function build(f)
    -- The top row: the summary, or a rescan's progress, beside the Rescan button.
    local rescanButton, setTop = AuctionPanel.TopRow(f, L.QUICKPOST_RESCAN, toggleRescan)
    rescanButton:SetScript("OnEnter", showRescanTooltip)
    rescanButton:SetScript("OnLeave", GameTooltip_Hide)
    parts.rescan = rescanButton
    parts.setSummary = setTop

    parts.scrollBox, parts.empty = AuctionPanel.List(f, initRow)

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
    panel = f
end

-- Opening and closing --------------------------------------------------------------------------

-- Listened to only while the auction house is open.
local OPEN_EVENTS = {
    BAG_UPDATE_DELAYED = function() queueRefresh() end,
    ITEM_LOCK_CHANGED = function() queueRefresh() end, -- a failed post unlocks its slot
    GET_ITEM_INFO_RECEIVED = function() queueRefresh() end,
    PLAYER_MONEY = function() refreshButtons() end,
    AUCTION_HOUSE_THROTTLED_SYSTEM_READY = function() refreshButtons() end,
    AUCTION_HOUSE_THROTTLED_MESSAGE_SENT = function() refreshButtons() end,
    AUCTION_HOUSE_AUCTION_CREATED = onPostAnswered,
    AUCTION_HOUSE_SHOW_ERROR = onPostAnswered,
}

-- No search goes out while a post of ours waits for its answer.
local function postOut()
    return busy or pending ~= nil
end

local function onOpen()
    open = true
    showingHidden = false
    for event, fn in pairs(OPEN_EVENTS) do
        module:On(event, fn)
    end
    AuctionSearch.Hold(OWNER, postOut)
end

-- Checks stop with the auction house; prices checked stay fresh for their two minutes.
local function onClose()
    open, pending = false, nil
    chosen = {} -- the next visit starts at all of each item again
    stopChecks()
    AuctionSearch.Hold(OWNER, nil)
    expiryTimer:Cancel()
    setBusy(false)
    for event, fn in pairs(OPEN_EVENTS) do
        module:Off(event, fn)
    end
end

view = {
    name = OWNER,
    title = L.QUICKPOST_TITLE,
    order = 1,
    build = build,
    open = onOpen,
    close = onClose,
    refresh = refresh,
}

-- After Blizzard's call, not in it: the buttons follow, and a check held back may go.
local onTabChanged = ns.Frames.Coalesce(function()
    if open then
        refreshButtons()
        AuctionSearch.Poke()
    end
end, 0.1, module)

local function onLoaded()
    local frame = _G.AuctionHouseFrame
    if not frame then
        return
    end
    -- Blizzard's listings showing or going (listingsShown) have no event: these are what change it.
    module:Hook(frame, "SetDisplayMode", onTabChanged)
    module:Hook(frame.AuctionsFrame, "SetDisplayMode", onTabChanged)
    module:Hook(frame.ItemSellFrame, "SetItem", onTabChanged)
    module:Hook(frame.CommoditiesSellFrame, "SetItem", onTabChanged)
    local dialog = _G.StaticPopupDialogs and _G.StaticPopupDialogs[POPUP]
    module:Hook(dialog, "OnAccept", onWarningAccept)
    module:Hook(dialog, "OnHide", onWarningHide)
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
    AuctionPanel.Add(view)
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, onLoaded)
    AuctionPanel.Remove(view) -- closes our view first when the house is open
    onClose()
end

-- Post Price, from Settings or the panel's dropdown: the buttons and the dropdown follow.
function module:OnOptionChanged(key)
    if key == "postPrice" and panel then
        parts.price:update()
        if open then
            queueRefresh()
        end
    elseif key == "postQuest" and open then
        queueRefresh()
    end
end
