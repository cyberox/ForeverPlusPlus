-- Mail: the mailbox, in parts, each off by default: Express Clicks (Shift+click a mail to take
-- everything in it, Ctrl+click to return it, Alt+click a bag item to attach it), Recipients (a menu
-- beside To: of your characters, friends, guildmates, and recent recipients), Select (a checkbox on
-- each mail, and Open Selected and Return Selected), and Mail Summary (what a visit took, said in
-- chat). Each part is a file in this folder; Rules.lua has the rules they share, with no frames,
-- so the offline tests run them.
--
-- The game's own Open All Mail stays the game's. Forever's mail frame redraws through its mixins
-- (InboxMixin:Update, OpenMailMixin:Update, build 70338 on; Gethe/wow-ui-source `forever` branch,
-- Blizzard_MailFrame/MailFrame.lua), not Classic's InboxFrame_Update, and it isn't load on demand:
-- InboxFrame and its rows (MailItem1 to MailItem7) are there when we load.
local _, ns = ...

local _G, pairs, next, type = _G, pairs, next, type
local GetInboxHeaderInfo, GetInboxItem, HasInboxItem = GetInboxHeaderInfo, GetInboxItem, HasInboxItem
local InboxItemCanDelete, GetInboxNumItems = InboxItemCanDelete, GetInboxNumItems

local L = ns.L

local module = ns.NewModule("Mail", L.MAIL_DESC, {
    enabled = false,
})
module.title = L.MAIL_TITLE
module.group = "items"
module.added = "2.0.0"
module.internal = {}
local internal = module.internal

-- How many mails a page of the inbox shows, and the most attachments a mail holds (the game's
-- INBOXITEMS_TO_DISPLAY and ATTACHMENTS_MAX_RECEIVE, MailFrame.lua).
function internal.PerPage()
    return _G.INBOXITEMS_TO_DISPLAY or 7
end

local function attachmentsMax()
    return _G.ATTACHMENTS_MAX_RECEIVE or 16
end

---How many mails the inbox has now (the ones the client holds, not the ones still on the server).
---@return number
function internal.Count()
    local count = GetInboxNumItems and GetInboxNumItems()
    return ns.IsNumber(count) and count or 0
end

---A mail as Rules.lua reads one, from the game, or nil when the index holds none.
---@param index number
---@return table? mail
function internal.Header(index)
    if not GetInboxHeaderInfo or index < 1 or index > internal.Count() then
        return nil
    end
    local _, stationery, sender, subject, money, cod, days, itemCount, _, wasReturned, _, canReply,
        isGM = GetInboxHeaderInfo(index)
    local mail = {
        index = index, sender = sender, subject = subject, stationery = stationery,
        money = ns.IsNumber(money) and money or 0, cod = ns.IsNumber(cod) and cod or 0,
        days = ns.IsNumber(days) and days or nil, itemCount = ns.IsNumber(itemCount) and itemCount or 0,
        wasReturned = wasReturned and true or false, canReply = canReply and true or false,
        isGM = isGM and true or false,
        canDelete = InboxItemCanDelete and InboxItemCanDelete(index) and true or false,
        attachments = {},
    }
    if mail.itemCount > 0 and GetInboxItem then
        for slot = 1, attachmentsMax() do
            if not HasInboxItem or HasInboxItem(index, slot) then
                local name, itemID, _, count = GetInboxItem(index, slot)
                if name then
                    mail.attachments[#mail.attachments + 1] = { slot = slot, itemID = itemID,
                        count = ns.IsNumber(count) and count or 1 }
                end
            end
        end
    end
    return mail
end

---The inbox index a row of the page shows (MailItem1 to MailItem7).
---@param row number
---@return number index
function internal.IndexOf(row)
    local inbox = _G.InboxFrame
    return ((inbox and inbox.pageNum or 1) - 1) * internal.PerPage() + row
end

---Each row of the inbox page: `fn(row, frame, button)`, frame MailItemN and button its icon
---button (MailItemNButton), whose click opens the mail.
---@param fn fun(row: number, frame: table, button: table)
function internal.EachRow(fn)
    for row = 1, internal.PerPage() do
        local frame, button = _G["MailItem" .. row], _G["MailItem" .. row .. "Button"]
        if frame and button then
            fn(row, frame, button)
        end
    end
end

-- Calls the game may refuse ------------------------------------------------------------------------
-- Taking, returning, and attaching are plain calls Postal and Blizzard's own buttons make, but a
-- client may refuse one from an addon. Each is noted just before it goes out (Lib/Errors.lua), so
-- Error Catcher can name it, and a call the game refused isn't made again until /reload.

local noted, refused = {}, {} -- label -> true

module.notice = {
    text = L.MAIL_REFUSED, description = L.MAIL_REFUSED_DESC,
    shown = function()
        return next(refused) ~= nil
    end,
}

function module:Problem()
    return next(refused) ~= nil
end

---Makes a mail call the game may refuse, unless it refused that one already: notes it, then calls
---`fn(...)`. False when it wasn't made.
---@param label string what's called, in English: "Mail: TakeInboxItem"
---@param fn function?
---@return boolean made
function internal.Call(label, fn, ...)
    if refused[label] or type(fn) ~= "function" then
        return false
    end
    noted[label] = true
    ns.Errors.Note(label)
    fn(...)
    return true
end

---For each part's ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN: the calls of ours the game just
---refused stop.
function internal.OnRefused(_, addon)
    local any = false
    for label in pairs(noted) do
        if not refused[label] and ns.Errors.Refused(addon, label) then
            refused[label] = true
            any = true
        end
    end
    if any then
        ns.RefreshSetting(module.name)
    end
end

---Hears the game refuse a call, for a part's OnEnable.
---@param part table
function internal.ListenRefused(part)
    part:On("ADDON_ACTION_BLOCKED", internal.OnRefused)
    part:On("ADDON_ACTION_FORBIDDEN", internal.OnRefused)
end

-- A run of Select's going through mails, which Express Clicks leaves alone (Select.lua sets it).
internal.running = false

---How many bag slots are free for an item from the mail, as Blizzard's Open All counts them.
---@return number
function internal.FreeSlots()
    local container = _G.C_Container
    local free = container and container.CalculateTotalNumberOfFreeBagSlots
        and container.CalculateTotalNumberOfFreeBagSlots()
    if ns.IsNumber(free) then
        return free
    end
    return ns.Bags.FreeSlots()
end
