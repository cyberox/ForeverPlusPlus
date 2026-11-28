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
local _, ns = ...

local L = ns.L

local ipairs, pairs, sort, format, time, tonumber, unpack, min, select = ipairs, pairs, table.sort, string.format,
    time, tonumber, unpack, math.min, select
local C_AuctionHouse, C_Container, C_Item, C_CVar = C_AuctionHouse, C_Container, C_Item, C_CVar
local CreateFrame, GetMoney, GameTooltip, pcall = CreateFrame, GetMoney, GameTooltip, pcall
local Enum, GREEN_FONT_COLOR, RED_FONT_COLOR = Enum, GREEN_FONT_COLOR, RED_FONT_COLOR

local Prices = ns.Prices

local ADDON = "Blizzard_AuctionHouseUI"
local POPUP = "AUCTION_HOUSE_POST_WARNING" -- Blizzard's popup for a post the game wants confirmed
local DURATION_CVAR = "auctionHouseDurationDropdown" -- the duration last picked on the Sell tab
local WIDTH = 280
local ROW_HEIGHT = 38
local POST_WAIT = 10 -- seconds to wait for the game's answer to a post before taking clicks again

local module = ns.NewModule("QuickPost", L.QUICKPOST_DESC, {
    enabled = false,
    -- Data, not settings: [itemID] = true for each item kept off the list. Per character, since
    -- what's kept depends on that character's professions and gear.
    hidden = {},
})
module.title = L.QUICKPOST_TITLE
module.category = "items"
module.added = "1.10.0"
module.perCharacter = { hidden = true }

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

-- Every item in the bags worth posting, one entry an item: where its first unlocked, unbound
-- stack is, how many there are, and the price to post at (Prices.PostPrice). Most worth first.
local function worthPosting()
    local byItem, list = {}, {}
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
        local auction, seenAt = Prices.Auction(itemID)
        local price = not hidden[itemID] and Prices.PostPrice(auction, seenAt, Prices.Vendor(itemID), now, copperAllowed)
        if not price or isQuestItem(bag, slot, itemID) then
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
            quality = info.quality, count = info.stackCount or 1, price = price, seenAt = seenAt,
            vendor = Prices.Vendor(itemID), commodity = status == commodity.Commodity,
            name = C_Item.GetItemNameByID(itemID) or info.hyperlink or "",
        }
        byItem[itemID] = entry
        list[#list + 1] = entry
    end, true)
    sort(list, function(a, b)
        local va, vb = a.price * a.count, b.price * b.count
        if va ~= vb then
            return va > vb
        end
        return a.name < b.name
    end)
    return list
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
local parts = {} -- the panel's summary, empty text, Hidden button, and list, once it's built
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

-- Posts the row's item at the row's price, from the click on its Post button. The slot is read
-- again first: the bags can change between drawing the list and the click.
local function post(entry)
    if not (open and entry) or blocked(entry) then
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

local function onPostAnswered()
    setBusy(false)
    queueRefresh()
end

-- The panel ------------------------------------------------------------------------------------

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
    if entry.seenAt then
        addLine(format(L.PRICE_INFO_LINE, L.QUICKPOST_SEEN), ns.Text.Ago(time() - entry.seenAt))
    end
    local reason = blocked(entry)
    if reason then
        GameTooltip:AddLine(reason, RED_FONT_COLOR:GetRGB())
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
    row.icon:SetPoint("LEFT", 4, 0)
    row.post = ns.Frames.Button(row, L.QUICKPOST_POST, 64)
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

local function updatePostButton(row)
    local entry = row.entry
    if not entry then
        return
    end
    row.post:SetEnabled(entry.hidden or not blocked(entry))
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
        row.post:SetText(L.QUICKPOST_UNHIDE)
    else
        row.info:SetText(format(L.QUICKPOST_ROW_INFO, entry.count, ns.Money(entry.price)))
        row.post:SetText(L.QUICKPOST_POST)
    end
    updatePostButton(row)
end

function refreshButtons()
    if panel and open then
        parts.scrollBox:ForEachFrame(updatePostButton)
    end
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
    if showingHidden then
        parts.summary:SetText(format(ns.Text.Plural(L.QUICKPOST_HIDDEN_SUMMARY, #list), #list))
        parts.empty:SetText(#list == 0 and L.QUICKPOST_HIDDEN_EMPTY or "")
        parts.toggle:SetText(L.QUICKPOST_BACK)
    else
        local total = 0
        for _, entry in ipairs(list) do
            total = total + entry.price * entry.count
        end
        if #list > 0 then
            parts.summary:SetText(format(ns.Text.Plural(L.QUICKPOST_SUMMARY, #list), #list, ns.Money(total)))
            parts.empty:SetText("")
        else
            parts.summary:SetText("")
            parts.empty:SetText(Prices.Available() and L.QUICKPOST_EMPTY or L.QUICKPOST_EMPTY_NO_PRICES)
        end
        parts.toggle:SetText(format(L.QUICKPOST_HIDDEN, count))
    end
end
queueRefresh = ns.Frames.Coalesce(refresh, 0.1, module)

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

    local summary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", 12, -32)
    summary:SetPoint("RIGHT", -12, 0)
    summary:SetJustifyH("LEFT")
    parts.summary = summary

    local inset = f.Inset or ns.Frames.Inset(f)
    inset:ClearAllPoints()
    inset:SetPoint("TOPLEFT", 4, -50)
    inset:SetPoint("BOTTOMRIGHT", -6, 28)

    local scrollBox = CreateFrame("Frame", nil, inset, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 3, -3)
    scrollBox:SetPoint("BOTTOMRIGHT", -18, 3)
    local scrollBar = CreateFrame("EventFrame", nil, inset, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 6, -2)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 6, 2)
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

    local toggle = ns.Frames.Button(f, nil, 120, function()
        showingHidden = not showingHidden
        refresh()
    end)
    toggle:SetPoint("BOTTOM", 0, 4)
    parts.toggle = toggle

    -- The panel's own close button leaves a button in the auction house's title bar, beside its
    -- close button, to bring the panel back.
    reopen = ns.Frames.Button(frame, L.QUICKPOST_TITLE, 100, function()
        closed = false
        reopen:Hide()
        f:Show()
        refresh()
    end)
    reopen:SetHeight(20)
    local close = frame.CloseButton
    if close then
        reopen:SetPoint("RIGHT", close, "LEFT", -2, 0)
        reopen:SetFrameLevel(close:GetFrameLevel()) -- over the title bar's border, as the close button is
    else
        reopen:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -1)
    end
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
    AUCTION_HOUSE_THROTTLED_SYSTEM_READY = function() refreshButtons() end,
    AUCTION_HOUSE_THROTTLED_MESSAGE_SENT = function() refreshButtons() end,
    AUCTION_HOUSE_AUCTION_CREATED = onPostAnswered,
    AUCTION_HOUSE_SHOW_ERROR = onPostAnswered,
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

local function onHide()
    open, pending = false, nil
    setBusy(false)
    for event, fn in pairs(OPEN_EVENTS) do
        module:Off(event, fn)
    end
end

local function onLoaded()
    build()
    local frame = _G.AuctionHouseFrame
    if not (panel and frame) then
        return
    end
    module:HookScript(frame, "OnShow", onShow)
    module:HookScript(frame, "OnHide", onHide)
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
