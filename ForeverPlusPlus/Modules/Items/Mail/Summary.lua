-- Mail's Mail Summary: once you leave the mailbox, a line in chat of the items you took there,
-- however they were taken (Open All Mail, a click, Express Clicks, Select). Not the gold: the
-- game's own receipt (Blizzard_MoneyReceipt) already says "You gained:" with it as the mailbox
-- closes, so ours only repeated it.
--
-- An item counts once it
-- reached the bags: each take (TakeInboxItem, AutoLootMailItem) is noted with how many of the item
-- the bags must then hold (Rules.lua's Expect), and counted when they do (Arrived), so a take the
-- game refused (full bags, MAIL_FAILED) never counts.
local _, ns = ...

local _G, ipairs, format, concat = _G, ipairs, string.format, table.concat

local L = ns.L
local Plural = ns.Text.Plural
local parent = ns.modules.Mail
local internal = parent.internal

local module = parent:NewPart({
    key = "summary", name = L.MAIL_SUMMARY_TITLE, description = L.MAIL_SUMMARY_DESC,
    section = L.MAIL_SUMMARY_TITLE,
}, {
    summary = false,
    summaryChat = "global",
})
module.chatKey = "summaryChat"

module:AddOptions({
    ns.ChatOption({ key = "summaryChat", description = L.MAIL_SUMMARY_CHAT_DESC }),
})

local MOST = 6 -- items named in the line; the rest are counted

local visit -- { items, pending } while the mailbox is open

---The line a visit says: each item with how many, or nil when no item was taken.
---@param items table[] { link, count } in the order first taken
---@return string?
local function summaryText(items)
    local parts = {}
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

-- The Settings page's example: two made-up stacks, once the client has the items.
function module:example()
    local cloth = ns.Previews.ItemLink(ns.Previews.ITEM.cloth)
    local bar = ns.Previews.ItemLink(ns.Previews.ITEM.bar)
    if not (cloth and bar) then
        return nil
    end
    return summaryText({ { link = cloth, count = 40 }, { link = bar, count = 1 } })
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

local function onFailed(_, itemID)
    if visit and ns.IsNumber(itemID) then
        internal.Failed(visit.pending, itemID)
    end
end

local function onShow()
    if not visit then
        visit = { items = {}, pending = {} }
    end
end

local function onClosed()
    if not visit then
        return -- MAIL_CLOSED can come twice
    end
    settle()
    local text = summaryText(visit.items)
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
