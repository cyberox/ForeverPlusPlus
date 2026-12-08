-- Mail's Bank Alt: a panel beside Send Mail, shaped as Quick Post's beside the auction house (the
-- layout Lib/AuctionPanel.lua keeps for both), listing the items in the bags worth posting at
-- auction by Quick Post's own rule (Prices.BagItems, Lib/Prices.lua), to mail them to a bank alt
-- first. The bank alt is one of this account's characters on this realm (Lib/Characters.lua, kept
-- while this is on), picked in the panel's bottom row and kept for the realm.
--
-- A row's click, or its Attach button, attaches every stack of the item that fits to the mail being
-- written, and puts the bank alt in To: while it's empty. Send mails the list, a mail of up to
-- ATTACHMENTS_MAX_SEND (12) stacks a click: one click attaches the next mail's stacks and sends it,
-- and the next click waits until the game said the last one went (MAIL_SEND_SUCCESS) or didn't
-- (MAIL_FAILED). Sending is never chained from those events: whether the game lets an addon send
-- mail outside a click is Unverified on Forever, and one click a mail sends nothing the player
-- didn't ask for. A right click keeps an item out of Send for this character (it stays listed, at
-- the bottom, to attach by hand or bring back).
--
-- Bound items are never listed (the game won't mail them), and the panel sends nothing while the
-- character playing is the bank alt. Whether the attachment the game takes from
-- ClickSendMailItemButton shows in HasSendMailItem at once is Unverified: when it does, the click
-- that attached sends at once; when not, the mail waits in the form and the next click on Send (or
-- the game's own Send) sends it. Attaching goes to free slots read before the first item goes, one
-- each, so a slot not yet showing its item is never clicked again (that would swap it back out).
local _, ns = ...

local _G, ipairs, pairs, format, type, min = _G, ipairs, pairs, string.format, type, math.min
local CreateFrame, GameTooltip, UnitName, GetMoney = CreateFrame, GameTooltip, UnitName, GetMoney
local C_Container, C_Item = C_Container, C_Item

local L = ns.L
local parent = ns.modules.Mail
local internal = parent.internal
local Characters, Prices, AuctionPanel = ns.Characters, ns.Prices, ns.AuctionPanel

local module = parent:NewPart({
    key = "bankAlt", name = L.MAIL_BANKALT_TITLE, description = L.MAIL_BANKALT_DESC,
    section = L.MAIL_BANKALT_TITLE,
}, {
    bankAlt = false,
    bankAltQuest = false, -- list quest items too; off, one a quest may still need never goes
    -- Data: realm key (internal.RealmKey) -> the bank alt's key in Lib/Characters.lua.
    bankAltTo = {},
    -- Data, per character: [itemID] = true for each item kept out of Send.
    bankAltKept = {},
})
module.perCharacter = { bankAltKept = true }

module:AddOptions({
    { key = "bankAltQuest", name = L.MAIL_BANKALT_QUEST, description = L.MAIL_BANKALT_QUEST_DESC },
})

local ATTACH, SEND = "Mail: ClickSendMailItemButton", "Mail: SendMail"

-- Probe: the mail calls this sends with, Mainline's and Classic's alike.
function module:IsAvailable()
    return _G.SendMail and _G.ClickSendMailItemButton and _G.HasSendMailItem and C_Container
        and C_Container.PickupContainerItem and true or false
end

module.notice = {
    {
        text = L.AUCTIONPRICES_NEEDED,
        description = L.MAIL_BANKALT_NO_PRICES_DESC,
        goTo = { module = "AuctionHouse", key = "auctionPrices" },
        shown = function()
            return not Prices.Available()
        end,
    },
    { text = L.MAIL_BANKALT_LIMITS, description = L.MAIL_BANKALT_LIMITS_DESC },
    ns.Gamepad.LimitedNotice(), -- keeping an item out is a right click
}

local function perMail()
    return _G.ATTACHMENTS_MAX_SEND or 12
end

-- The bank alt -----------------------------------------------------------------------------------

-- The bank alt's name to send to, or nil and why not ("none", "self", "realm").
local function bankAlt()
    return internal.BankAlt(module.db.bankAltTo, Characters.List(), Characters.Realm(), Characters.Separator())
end

local function pickedKey()
    local saved = module.db.bankAltTo
    return type(saved) == "table" and saved[internal.RealmKey(Characters.Realm())] or nil
end

local queueRefresh

local function setBankAlt(key)
    local saved = module.db.bankAltTo
    if type(saved) == "table" then
        saved[internal.RealmKey(Characters.Realm())] = key
    end
    queueRefresh()
end

-- The menu of this realm's other characters, the pick checked.
local function openPicker(owner)
    ns.Menus.Open(owner, function(_, root)
        local here = Characters.Realm()
        local own = internal.OwnCharacters(Characters.List(), here, Characters.Separator())
        root:CreateTitle(L.MAIL_RECIPIENTS_CHARACTERS)
        if #own == 0 then
            root:CreateTitle(L.MAIL_BANKALT_NO_CHARACTERS)
        end
        for _, entry in ipairs(own) do
            local key = entry.character.key
            root:CreateRadio(Characters.Label(entry.character, here), function()
                return pickedKey() == key
            end, function()
                setBankAlt(key)
            end)
        end
        if pickedKey() then
            root:CreateDivider()
            root:CreateButton(L.MAIL_BANKALT_CLEAR, function()
                setBankAlt(nil)
            end)
        end
    end)
end

-- Whether a name is the character playing.
local function isMe(name)
    local me, surname = UnitName("player")
    return internal.IsSelf(name, ns.IsText(me, true) and me or nil, ns.IsText(surname, true) and surname or nil,
        Characters.Separator())
end

-- The mail being written ----------------------------------------------------------------------------

local ours = 0 -- attachments of ours in the mail being written, since it was last empty
local waiting = false -- a mail of ours went, and the game hasn't said whether it arrived
local waitTimer = ns.Frames.Timer(module)

-- How many attachment slots of the mail being written hold an item, and the free ones in order.
local function form()
    local has, filled, free = _G.HasSendMailItem, 0, {}
    for slot = 1, perMail() do
        if has and has(slot) then
            filled = filled + 1
        else
            free[#free + 1] = slot
        end
    end
    return filled, free
end

-- Send Mail shows: read from the frame, since whether MAIL_SHOW fires on Forever is Unverified.
local function sending()
    local frame = _G.SendMailFrame
    return frame and frame:IsVisible() and true or false
end

local function pending()
    local mail = _G.C_Mail
    return waiting or (mail and mail.IsCommandPending and mail.IsCommandPending()) and true or false
end

-- Puts a bag stack in an attachment slot, from a click. Nothing when the slot no longer holds that
-- item unbound and unlocked, or the cursor holds something; an item the game won't take goes back.
local function attachStack(stack, itemID, slot)
    local info = C_Container.GetContainerItemInfo(stack.bag, stack.slot)
    if not (info and info.itemID == itemID and not info.isBound and not info.isLocked) or _G.CursorHasItem() then
        return false
    end
    C_Container.PickupContainerItem(stack.bag, stack.slot)
    if not _G.CursorHasItem() then
        return false
    end
    internal.Call(ATTACH, _G.ClickSendMailItemButton, slot)
    if _G.CursorHasItem() then
        _G.ClearCursor()
        return false
    end
    ours = ours + 1
    return true
end

-- The bank alt in To: while it's empty.
local function fillTo(name)
    local box = _G.SendMailNameEditBox
    local text = box and box:GetText()
    if box and name and (text == nil or text == "") then
        box:SetText(name)
    end
end

-- Why the row's Attach can't go now, or nil.
local function attachBlocked()
    if pending() then
        return L.MAIL_BANKALT_BUSY
    end
    local _, free = form()
    if #free == 0 then
        return L.MAIL_BANKALT_FULL
    end
    return nil
end

-- Attaches every stack of a row's item that fits, from the click on it.
local function attach(entry)
    if not (entry and entry.stacks and sending()) or attachBlocked() then
        return
    end
    local _, free = form()
    local used = 0
    for _, stack in ipairs(entry.stacks) do
        if used >= #free then
            break
        end
        if attachStack(stack, entry.itemID, free[used + 1]) then
            used = used + 1
        end
    end
    if used > 0 then
        local name = bankAlt()
        fillTo(name)
    end
    queueRefresh()
end

-- What's listed --------------------------------------------------------------------------------

-- The items worth posting (any price age: the bank alt's Quick Post checks before it posts), most
-- worth first, those kept out of Send after the rest.
local function listItems()
    local kept = module.db.bankAltKept
    local list, stale = Prices.BagItems({ quest = module.db.bankAltQuest })
    local send, keep = {}, {}
    for _, group in ipairs({ list, stale }) do
        for _, entry in ipairs(group) do
            entry.kept = kept[entry.itemID] or nil
            local into = entry.kept and keep or send
            into[#into + 1] = entry
        end
    end
    for _, entry in ipairs(keep) do
        send[#send + 1] = entry
    end
    return send
end

local panel -- the panel beside the mailbox, once it's built
local parts = {} -- its summary, buttons, and list
local closed = false -- the player closed it for this visit
local items = {} -- what the list shows now
local mails = {} -- internal.Batches of it

-- Why Send can't go now, or nil. `nothing` is true when there's simply nothing to send.
local function sendBlocked()
    local name, why = bankAlt()
    if not name then
        return why == "self" and L.MAIL_BANKALT_IS_SELF or L.MAIL_BANKALT_NO_ALT
    end
    if pending() then
        return L.MAIL_BANKALT_BUSY
    end
    local filled = form()
    if filled > ours then
        return L.MAIL_BANKALT_FORM_USED
    end
    if filled > 0 then
        local price = _G.GetSendMailPrice and _G.GetSendMailPrice()
        if ns.IsNumber(price) and price > GetMoney() then
            return L.MAIL_BANKALT_NO_POSTAGE
        end
        return nil
    end
    if #mails == 0 then
        return nil, true
    end
    return nil
end

local refreshButtons

local function setWaiting(on)
    waiting = on
    waitTimer:Cancel()
    if on then
        waitTimer:Start(internal.TIMEOUT, function()
            setWaiting(false)
        end)
    end
    if refreshButtons then
        refreshButtons()
    end
end

-- Sends what's in the mail being written to the bank alt, when every attachment is ours.
local function sendForm(name, subject)
    local filled = form()
    if filled == 0 or filled > ours or isMe(name) then
        return
    end
    local box, subjectBox = _G.SendMailNameEditBox, _G.SendMailSubjectEditBox
    if box then
        box:SetText(name)
    end
    subject = subject or (subjectBox and subjectBox:GetText())
    if not subject or subject == "" then
        subject = L.MAIL_BANKALT_TITLE
    end
    if subjectBox then
        subjectBox:SetText(subject)
    end
    if internal.Call(SEND, _G.SendMail, name, subject, "") then
        setWaiting(true)
    end
end

-- Send's click: the mail being written when it holds ours, or else the next mail's stacks attached
-- and, when the game shows them at once, sent in the same click.
local function sendNext()
    local blocked, nothing = sendBlocked()
    if blocked or nothing or not sending() then
        return
    end
    local name = bankAlt()
    if not name or isMe(name) then
        return
    end
    if form() > 0 then
        sendForm(name)
        return
    end
    local batch = mails[1]
    local _, free = form()
    local first
    for i, stack in ipairs(batch) do
        if not free[i] then
            break
        end
        if attachStack(stack, stack.itemID, free[i]) then
            first = first or stack
        end
    end
    if not first then
        queueRefresh()
        return
    end
    if form() > 0 then
        sendForm(name, C_Item.GetItemNameByID(first.itemID))
    else
        fillTo(name)
        queueRefresh()
    end
end

-- The panel ----------------------------------------------------------------------------------------

local function hint(text)
    GameTooltip:AddLine(text, _G.GREEN_FONT_COLOR:GetRGB())
end

local function red(text)
    local color = _G.RED_FONT_COLOR
    GameTooltip:AddLine(text, color.r, color.g, color.b, true)
end

local function showSendTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MAIL_BANKALT_SEND)
    local name = bankAlt()
    local blocked = sendBlocked()
    if name then
        local filled = form()
        local count = filled > 0 and filled or (mails[1] and #mails[1] or 0)
        if count > 0 then
            GameTooltip:AddLine(format(ns.Text.Plural(L.MAIL_BANKALT_SEND_NEXT, count), count, name), 1, 1, 1, true)
            local left = #mails - (filled > 0 and 0 or 1)
            if left > 0 then
                GameTooltip:AddLine(format(ns.Text.Plural(L.MAIL_BANKALT_SEND_LEFT, left), left), 1, 1, 1, true)
            end
        end
    end
    if blocked then
        red(blocked)
    end
    GameTooltip:Show()
end

local function showAttachTooltip(button)
    local entry = button:GetParent().entry
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MAIL_BANKALT_ATTACH)
    GameTooltip:AddLine(L.MAIL_BANKALT_ATTACH_TIP, 1, 1, 1, true)
    local blocked = entry and not entry.sample and attachBlocked()
    if blocked then
        red(blocked)
    end
    GameTooltip:Show()
end

local function showPickTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText(L.MAIL_BANKALT_PICK)
    GameTooltip:AddLine(L.MAIL_BANKALT_PICK_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end

local function onRowEnter(row)
    local entry = row.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if entry.sample then
        GameTooltip:SetItemByID(entry.itemID)
    else
        GameTooltip:SetBagItem(entry.bag, entry.slot)
    end
    if not ns.Gamepad.On() then
        hint(entry.kept and L.MAIL_BANKALT_HINT_SEND or L.MAIL_BANKALT_HINT_KEEP)
    end
    GameTooltip:Show()
end

local function toggleKept(entry)
    local kept = module.db.bankAltKept
    kept[entry.itemID] = not kept[entry.itemID] or nil
    queueRefresh()
end

-- Shift click links the item in a chat box being typed in, as a bag item's does.
local function linkInChat(entry)
    local util = _G.ChatFrameUtil
    if not (_G.IsModifiedClick("CHATLINK") and util and util.InsertLink and entry.link) then
        return false
    end
    local typing = util.GetActiveWindow and util.GetActiveWindow()
    if not typing then
        return false
    end
    util.InsertLink(entry.link)
    return true
end

local function onRowClick(row, button)
    local entry = row.entry
    if not entry or entry.sample then
        return
    end
    if button == "RightButton" then
        toggleKept(entry)
    elseif not linkInChat(entry) then
        attach(entry)
    end
end

local function onAttachClick(button)
    local entry = button:GetParent().entry
    if entry and not entry.sample then
        attach(entry)
    end
end

local function initRow(row, entry)
    if not row.icon then
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", onRowClick)
        row:SetScript("OnEnter", onRowEnter)
        row:SetScript("OnLeave", _G.GameTooltip_Hide)
        AuctionPanel.BuildRow(row, L.MAIL_BANKALT_ATTACH)
        row.button:SetScript("OnClick", onAttachClick)
        row.button:SetScript("OnEnter", showAttachTooltip)
        row.button:SetScript("OnLeave", _G.GameTooltip_Hide)
    end
    row.entry = entry
    row.icon:SetTexture(entry.icon or 134400) -- the question mark, while the item loads
    row.icon:SetDesaturated(entry.kept and true or false)
    row.name:SetText(entry.name)
    local color = entry.kept and ns.Colors.Quality(0) or ns.Colors.Quality(entry.quality)
    row.name:SetTextColor(color.r, color.g, color.b)
    if entry.kept then
        row.info:SetText(format(L.MAIL_BANKALT_KEPT_INFO, entry.count))
    else
        AuctionPanel.SetInfo(row, format(L.MAIL_BANKALT_ROW_INFO, entry.count, ns.Money(entry.price)),
            format(L.MAIL_BANKALT_ROW_INFO, entry.count, ns.MoneyShort(entry.price)))
    end
    row.button:SetEnabled(entry.sample and true or not attachBlocked())
    if GameTooltip:IsOwned(row.button) then
        showAttachTooltip(row.button)
    end
end

local function updateRow(row)
    if row.entry then
        row.button:SetEnabled(row.entry.sample and true or not attachBlocked())
    end
end

-- The top row and the bottom row for a list: the summary of what Send sends, and the bank alt.
local function drawSummary(into, list, name)
    local count, total, kept = 0, 0, {}
    for _, entry in ipairs(list) do
        if entry.kept then
            kept[entry.itemID] = true
        else
            count = count + 1
            total = total + entry.price * entry.count
        end
    end
    if count > 0 then
        local batches = internal.Batches(list, kept, perMail())
        into.setSummary(format(ns.Text.Plural(L.MAIL_BANKALT_SUMMARY, count), count),
            format(ns.Text.Plural(L.MAIL_BANKALT_MAILS, #batches), #batches, ns.Money(total)))
    else
        into.setSummary()
    end
    into.pick:SetText(name and format(L.MAIL_BANKALT_TO, name) or L.MAIL_BANKALT_PICK)
end

function refreshButtons()
    if not (panel and panel:IsShown()) then
        return
    end
    local blocked, nothing = sendBlocked()
    parts.send:SetEnabled(not (blocked or nothing))
    if GameTooltip:IsOwned(parts.send) then
        showSendTooltip(parts.send)
    end
    parts.scrollBox:ForEachFrame(updateRow)
end

local function refresh()
    if not (panel and panel:IsShown()) then
        return
    end
    if form() == 0 then
        ours = 0
    end
    local name, why = bankAlt()
    if why == "self" then
        items, mails = {}, {}
    else
        items = listItems()
        mails = internal.Batches(items, module.db.bankAltKept, perMail())
    end
    parts.scrollBox:SetDataProvider(_G.CreateDataProvider(items), _G.ScrollBoxConstants.RetainScrollPosition)
    drawSummary(parts, items, name)
    if why == "self" then
        parts.empty:SetText(L.MAIL_BANKALT_IS_SELF)
    elseif #items > 0 then
        parts.empty:SetText("")
    else
        parts.empty:SetText(Prices.Available() and L.MAIL_BANKALT_EMPTY or L.MAIL_BANKALT_EMPTY_NO_PRICES)
    end
    refreshButtons()
end
queueRefresh = ns.Frames.Coalesce(refresh, 0.1, module)

-- The panel's content, for the real panel and the Settings page's sample (`sample`: its buttons
-- do nothing).
local function buildContent(content, into, sample)
    local send, setSummary = AuctionPanel.TopRow(content, L.MAIL_BANKALT_SEND, not sample and sendNext or nil)
    if not sample then
        send:SetScript("OnEnter", showSendTooltip)
        send:SetScript("OnLeave", _G.GameTooltip_Hide)
    end
    into.send, into.setSummary = send, setSummary
    into.scrollBox, into.empty = AuctionPanel.List(content, initRow)
    -- The bottom row: the bank alt, as wide as the row, in line with the top row.
    local pick = ns.Frames.Button(content, nil, AuctionPanel.WIDTH - 22)
    pick:SetPoint("BOTTOMLEFT", 11, 7)
    if not sample then
        pick:SetScript("OnClick", openPicker)
        pick:SetScript("OnEnter", showPickTooltip)
        pick:SetScript("OnLeave", _G.GameTooltip_Hide)
    end
    into.pick = pick
end

local function build()
    local mail = _G.MailFrame
    if panel or not mail then
        return
    end
    local shell = AuctionPanel.NewShell(mail)
    shell:SetPoint("TOPLEFT", mail, "TOPRIGHT", 0, 0)
    shell:SetPoint("BOTTOMLEFT", mail, "BOTTOMRIGHT", 0, 0)
    AuctionPanel.SetTitle(shell, L.MAIL_BANKALT_TITLE)
    if shell.CloseButton then
        shell.CloseButton:HookScript("OnClick", function()
            closed = true
        end)
    end
    local content = CreateFrame("Frame", nil, shell)
    content:SetAllPoints(shell)
    buildContent(content, parts)
    panel = shell
end

-- Listened to only while the panel shows.
local SHOWN_EVENTS = {
    BAG_UPDATE_DELAYED = function() queueRefresh() end,
    ITEM_LOCK_CHANGED = function() queueRefresh() end,
    GET_ITEM_INFO_RECEIVED = function() queueRefresh() end,
    MAIL_SEND_INFO_UPDATE = function() queueRefresh() end,
    PLAYER_MONEY = function() refreshButtons() end,
}
local listening = false

local function listen(on)
    if on == listening then
        return
    end
    listening = on
    for event, fn in pairs(SHOWN_EVENTS) do
        if on then
            module:On(event, fn)
        else
            module:Off(event, fn)
        end
    end
end

-- Shows the panel while Send Mail does, unless the player closed it this visit.
local function update()
    local show = module.enabled and sending() and not closed
    if show then
        build()
    end
    if panel then
        panel:SetShown(show and true or false)
    end
    listen(show and panel ~= nil)
    if show and panel then
        refresh()
    end
end

local function onSent()
    ours = 0
    setWaiting(false)
    queueRefresh()
end

local function onFailed()
    setWaiting(false)
    queueRefresh()
end

local function onMailClosed()
    closed, ours = false, 0
    setWaiting(false)
    update()
end

-- Prices change while the auction house is browsed, and their coming or going changes the notice.
local hadPrices
Prices.OnChanged(function()
    if not module.enabled then
        return
    end
    local has = Prices.Available()
    if has ~= hadPrices then
        hadPrices = has
        ns.RefreshSetting(parent.name)
    end
    queueRefresh()
end)

-- The preview ----------------------------------------------------------------------------------
-- The panel on the part's band: a second one, built by the real panel's builder, with made-up
-- items at made-up prices drawn by the real rows, one of them kept out of Send.

local SAMPLE_ROWS = 4
local SAMPLE = {
    { id = ns.Previews.ITEM.bar, count = 40, price = 2250 },
    { id = ns.Previews.ITEM.cloth, count = 60, price = 140 },
    { id = ns.Previews.ITEM.herb, count = 20, price = 95 },
    { id = ns.Previews.ITEM.potion, count = 5, price = 1800, kept = true },
}

local function sampleList()
    local list = {}
    for i, sample in ipairs(SAMPLE) do
        list[i] = {
            sample = true, itemID = sample.id, count = sample.count, price = sample.price, kept = sample.kept,
            name = C_Item.GetItemNameByID(sample.id) or "", icon = C_Item.GetItemIconByID(sample.id),
            quality = C_Item.GetItemQualityByID(sample.id),
            stacks = { { bag = 0, slot = i, count = min(sample.count, 20) } },
        }
    end
    return list
end

module.preview = {
    stage = "frame",
    side = true, -- a tall panel: beside the options where the page has the room
    build = function(at)
        local shell = AuctionPanel.NewShell(at)
        local ROW = AuctionPanel.ROW_HEIGHT
        -- As tall as the top row, SAMPLE_ROWS rows, and the bottom row (AuctionPanel.List).
        shell:SetHeight(AuctionPanel.TOP + ROW * (SAMPLE_ROWS + 1) + 2 + 6 + 34)
        if shell.CloseButton then
            shell.CloseButton:EnableMouse(false) -- it would hide the sample
        end
        AuctionPanel.SetTitle(shell, L.MAIL_BANKALT_TITLE)
        local content = CreateFrame("Frame", nil, shell)
        content:SetAllPoints(shell)
        shell.parts = {}
        buildContent(content, shell.parts, true)
        if C_Item.RequestLoadItemDataByID then
            for _, sample in ipairs(SAMPLE) do
                C_Item.RequestLoadItemDataByID(sample.id)
            end
        end
        return shell
    end,
    paint = function(stage)
        local into, list = stage.sample.parts, sampleList()
        into.scrollBox:SetDataProvider(_G.CreateDataProvider(list))
        into.empty:SetText("")
        local name = bankAlt()
        drawSummary(into, list, name)
        into.send:SetEnabled(true)
    end,
}

function module:OnEnable()
    Characters.Use(self)
    hadPrices = Prices.Available()
    local send = _G.SendMailFrame
    if send then
        self:HookScript(send, "OnShow", update)
        self:HookScript(send, "OnHide", update)
    end
    local mail = _G.MailFrame
    if mail then
        self:HookScript(mail, "OnHide", onMailClosed) -- as MAIL_CLOSED, which may not fire
    end
    self:On("MAIL_CLOSED", onMailClosed)
    self:On("MAIL_SEND_SUCCESS", onSent)
    self:On("MAIL_FAILED", onFailed)
    internal.ListenRefused(self)
    update()
end

function module:OnDisable()
    Characters.Release(self)
    listen(false)
    if panel then
        panel:Hide()
    end
    ours, closed = 0, false
    setWaiting(false)
end
