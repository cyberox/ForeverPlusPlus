-- Mail's Mail Summary: once you leave the mailbox, a line in chat of the gold and items you took
-- there, however they were taken (Open All Mail, a click, Express Clicks, Select). Postal's Rake
-- says the gold (curseforge.com/wow/addons/postal); none of its code is here.
--
-- The gold is what the character gained while the mailbox was open (PLAYER_MONEY), since only the
-- mail pays out there; what was sent or paid as C.O.D. doesn't take from it. An item counts once it
-- reached the bags: each take (TakeInboxItem, AutoLootMailItem) is noted with how many of the item
-- the bags must then hold (Rules.lua's Expect), and counted when they do (Arrived), so a take the
-- game refused (full bags, MAIL_FAILED) never counts.
local _, ns = ...

local _G, ipairs, format, concat = _G, ipairs, string.format, table.concat
local GetMoney = GetMoney

local L = ns.L
local Plural = ns.Text.Plural
local parent = ns.modules.Mail
local internal = parent.internal

local module = parent:NewPart({
    key = "summary", name = L.MAIL_SUMMARY_TITLE, description = L.MAIL_SUMMARY_DESC,
    section = L.MAIL_SUMMARY_TITLE,
}, {
    summary = false,
    summaryChat = true,
})
module.chatKey = "summaryChat"

module:AddOptions({
    ns.ChatOption({ key = "summaryChat", description = L.MAIL_SUMMARY_CHAT_DESC }),
})

local MOST = 6 -- items named in the line; the rest are counted

local visit -- { money, last, items, pending } while the mailbox is open

---The line a visit says: the gold, then each item with how many, or nil when nothing was taken.
---@param money number copper
---@param items table[] { link, count } in the order first taken
---@return string?
local function summaryText(money, items)
    local parts = {}
    if money > 0 then
        parts[#parts + 1] = ns.Money(money)
    end
    for i, item in ipairs(items) do
        if i > MOST then
            local more = #items - MOST
            parts[#parts + 1] = format(Plural(L.MAIL_SUMMARY_MORE, more), more)
            break
        end
        local link = item.link or "?"
        parts[#parts + 1] = item.count > 1 and format(L.MAIL_ITEM_COUNT, link, item.count) or link
    end
    if #parts == 0 then
        return nil
    end
    return format(L.MAIL_SUMMARY_LINE, concat(parts, ", "))
end

-- The Settings page's example: made-up gold and two made-up stacks, once the client has the items.
function module:example()
    local cloth = ns.Previews.ItemLink(ns.Previews.ITEM.cloth)
    local bar = ns.Previews.ItemLink(ns.Previews.ITEM.bar)
    if not (cloth and bar) then
        return nil
    end
    return summaryText(1234567, { { link = cloth, count = 40 }, { link = bar, count = 1 } })
end

local function countOf(itemID)
    local count = _G.C_Item and _G.C_Item.GetItemCount and _G.C_Item.GetItemCount(itemID)
    return ns.IsNumber(count) and count or 0
end

local function settle()
    if visit then
        internal.Tally(visit.items, internal.Arrived(visit.pending, countOf))
    end
end

-- A take noted as it goes out: hooked after the game's own function, while the mail still holds it.
local function expect(index, slot)
    local name, itemID, _, count = _G.GetInboxItem(index, slot)
    if not (name and ns.IsNumber(itemID)) then
        return
    end
    local link = _G.GetInboxItemLink and _G.GetInboxItemLink(index, slot)
    internal.Expect(visit.pending, itemID, ns.IsNumber(count) and count or 1, countOf(itemID), link)
end

local function onTakeItem(index, slot)
    if visit and ns.IsNumber(index) and ns.IsNumber(slot) then
        expect(index, slot)
    end
end

local function onTakeAll(index)
    local mail = visit and ns.IsNumber(index) and internal.Header(index)
    if mail then
        for _, attachment in ipairs(mail.attachments) do
            expect(index, attachment.slot)
        end
    end
end

local function onMoney()
    if not visit then
        return
    end
    local now = GetMoney()
    if now > visit.last then
        visit.money = visit.money + now - visit.last
    end
    visit.last = now
end

local function onFailed(_, itemID)
    if visit and ns.IsNumber(itemID) then
        internal.Failed(visit.pending, itemID)
    end
end

local function onShow()
    if not visit then
        visit = { money = 0, last = GetMoney(), items = {}, pending = {} }
    end
end

local function onClosed()
    if not visit then
        return -- MAIL_CLOSED can come twice
    end
    onMoney()
    settle()
    local text = summaryText(visit.money, visit.items)
    visit = nil
    if text then
        module:Print(text)
    end
end

function module:OnEnable()
    self:Hook("TakeInboxItem", onTakeItem)
    self:Hook("AutoLootMailItem", onTakeAll)
    -- The events, and the frame itself in case a client opens the mailbox without them.
    self:On("MAIL_SHOW", onShow)
    self:On("MAIL_CLOSED", onClosed)
    self:HookScript(_G.MailFrame, "OnShow", onShow)
    self:HookScript(_G.MailFrame, "OnHide", onClosed)
    self:On("PLAYER_MONEY", onMoney)
    self:On("BAG_UPDATE_DELAYED", settle)
    self:On("MAIL_FAILED", onFailed)
    local mail = _G.MailFrame
    if mail and mail:IsShown() then
        onShow()
    end
end

function module:OnDisable()
    visit = nil
end
