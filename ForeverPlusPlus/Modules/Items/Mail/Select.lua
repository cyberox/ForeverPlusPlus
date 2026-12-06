-- Mail's Select: a checkbox on each mail in the inbox, and Open Selected and Return Selected over
-- the list. Open Selected takes the money and items of every mail checked; Return Selected sends
-- each back. Shift+click a checkbox checks every mail from the last one checked to it, and
-- Ctrl+click checks (or clears) every mail from the same sender. Postal's Select does the same
-- (curseforge.com/wow/addons/postal); none of its code is here.
--
-- A run is paced as Blizzard's Open All Mail paces its takes (OpenAllMailMixin, MailFrame.lua): one
-- call at a time, the next only once the game has none pending (C_Mail.IsCommandPending) and the
-- inbox has shown the last one's result, 0.15 seconds apart (Rules.lua's Ready). It skips what
-- Open All skips (C.O.D. and GM mail, Rules.lua's CanTake) and stops when the bags are full or a
-- call went unanswered, or when the inbox changed under it in a way that could make an index name
-- another mail (Rules.lua's Resume). The checkboxes and buttons are frames of ours on Blizzard's
-- rows; Blizzard's rows are never moved, and Open All stays the game's.
local _, ns = ...

local _G, ipairs, pairs, next, rawget, wipe, remove, setmetatable = _G, ipairs, pairs, next, rawget, wipe,
    table.remove, setmetatable
local CreateFrame, GetTime, IsShiftKeyDown, IsControlKeyDown = CreateFrame, GetTime, IsShiftKeyDown,
    IsControlKeyDown

local L = ns.L
local parent = ns.modules.Mail
local internal = parent.internal

local module = parent:NewPart({
    key = "select", name = L.MAIL_SELECT_TITLE, description = L.MAIL_SELECT_DESC,
    section = L.MAIL_SELECT_TITLE,
}, {
    select = false,
})

local TAKE_MONEY, TAKE_ITEM, RETURN = "Mail: TakeInboxMoney", "Mail: TakeInboxItem", "Mail: ReturnInboxItem"

local selected = {} -- inbox index -> true
local selectedCount -- the inbox's size when the first was checked; a change clears them
local last -- the index checked last, for Shift+click
local boxes = {} -- row -> our checkbox
local openButton, returnButton
local run -- the run at work: { mode, jobs, count, started, acted, actedAt, updated, failed }
local timer = ns.Frames.Timer(module)

local function anySelected()
    return next(selected) ~= nil
end

local function clearSelection()
    wipe(selected)
    selectedCount, last = nil, nil
end

local step -- below

-- Drawing ------------------------------------------------------------------------------------------

local function refresh()
    local count = internal.Count()
    for row, box in pairs(boxes) do
        local index = internal.IndexOf(row)
        box:SetShown(module.enabled and index <= count)
        box:SetChecked(selected[index] and true or false)
        box:SetEnabled(not run)
    end
    if not openButton then
        return
    end
    local show = module.enabled and (anySelected() or run ~= nil)
    openButton:SetShown(show)
    returnButton:SetShown(show)
    openButton:SetText(run and run.mode == "open" and L.MAIL_SELECT_STOP or L.MAIL_SELECT_OPEN)
    returnButton:SetText(run and run.mode == "return" and L.MAIL_SELECT_STOP or L.MAIL_SELECT_RETURN)
    openButton:SetEnabled(not run or run.mode == "open")
    returnButton:SetEnabled(not run or run.mode == "return")
end

-- The run ------------------------------------------------------------------------------------------

local function finish()
    run = nil
    internal.running = false
    timer:Cancel()
    clearSelection()
    refresh()
end

-- The mail at an index as Resume compares it.
local function look(index)
    local mail = internal.Header(index)
    if mail then
        return internal.Signature(mail), mail.days
    end
end

local function later(seconds)
    timer:Start(seconds or internal.DELAY, step)
end

-- One call out, its result awaited.
local function acted()
    run.acted, run.actedAt, run.updated = true, GetTime(), false
    later()
end

-- The next call of the run, or the run's end. Every mail it can't do anything more with is left
-- (and its checkbox cleared) and the next looked at, in one go.
function step()
    if not run then
        return
    end
    local mailApi = _G.C_Mail
    local pending = mailApi and mailApi.IsCommandPending and ns.IsTrue(mailApi.IsCommandPending()) or false
    local ready = internal.Ready(run, GetTime(), pending)
    if ready == "timeout" then
        return finish()
    elseif ready == "wait" then
        return later()
    end
    run.actedAt = nil
    while true do
        local job = internal.Resume(run, internal.Count(), look, GetTime())
        if not job then
            return finish()
        end
        local mail = internal.Header(job.index)
        if run.mode == "open" then
            local kind, slot = internal.NextTake(mail, internal.FreeSlots(), run.failed)
            if kind == "money" then
                if not internal.Call(TAKE_MONEY, _G.TakeInboxMoney, job.index) then
                    return finish()
                end
                return acted()
            elseif kind == "item" then
                for _, attachment in ipairs(mail.attachments) do
                    if attachment.slot == slot then
                        run.item = attachment.itemID
                    end
                end
                if not internal.Call(TAKE_ITEM, _G.TakeInboxItem, job.index, slot) then
                    return finish()
                end
                return acted()
            elseif slot == "full" then
                return finish()
            end
        elseif internal.CanReturn(mail) then
            if not internal.Call(RETURN, _G.ReturnInboxItem, job.index) then
                return finish()
            end
            return acted()
        end
        -- Nothing more to do with this one.
        selected[job.index] = nil
        remove(run.jobs, 1)
    end
end

local function start(mode)
    if run then
        return finish()
    end
    local inbox = _G.InboxFrame
    local openAll = inbox and rawget(inbox, "OpenAllMail")
    if openAll and not openAll:IsEnabled() then
        return -- Blizzard's Open All is at work
    end
    local count = internal.Count()
    local jobs = {}
    for _, index in ipairs(internal.Plan(selected, count)) do
        local sig, days = look(index)
        if sig then
            jobs[#jobs + 1] = { index = index, sig = sig, days = days }
        end
    end
    if #jobs == 0 then
        clearSelection()
        return refresh()
    end
    run = { mode = mode, jobs = jobs, count = count, started = GetTime(), failed = {} }
    internal.running = true
    refresh()
    step()
end

local function onInboxUpdate()
    if run then
        run.updated = true
        return refresh()
    end
    if selectedCount and internal.Count() ~= selectedCount then
        clearSelection()
    end
    refresh()
end

local function onFailed(_, itemID)
    if run and ns.IsNumber(itemID) then
        run.failed[itemID] = true
    end
end

-- The game's own error line says why; the run only needs to know whether to stop.
local function onError(_, _, message)
    if not run or not ns.IsText(message) then
        return
    end
    if message == _G.ERR_INV_FULL then
        finish()
    elseif message == _G.ERR_ITEM_MAX_COUNT and run.item then
        run.failed[run.item] = true -- a unique item the bags already hold one of
    end
end

local function onClosed()
    if run then
        finish()
    else
        clearSelection()
    end
end

-- The checkboxes and buttons -------------------------------------------------------------------------

local function onBoxClick(box)
    local index = internal.IndexOf(box.row)
    local on = box:GetChecked() and true or false
    if not selectedCount then
        selectedCount = internal.Count()
    end
    if IsShiftKeyDown() and last then
        for _, each in ipairs(internal.Range(last, index)) do
            selected[each] = true
        end
    elseif IsControlKeyDown() then
        local mail = internal.Header(index)
        for each = 1, internal.Count() do
            local other = internal.Header(each)
            if mail and other and other.sender == mail.sender then
                selected[each] = on or nil
            end
        end
    else
        selected[index] = on or nil
    end
    last = on and index or nil
    if not anySelected() then
        clearSelection()
    end
    refresh()
end

---A checkbox on one of the inbox's rows (or a preview's row of that shape): ours, at the row's
---right end beside the subject, where Blizzard's row has nothing.
---@param frame table the row (MailItemN)
---@return table box
function internal.NewCheckbox(frame)
    local box = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    box:SetSize(22, 22)
    box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 2)
    box:SetHitRectInsets(0, 0, 0, 0)
    return box
end

local function build()
    if openButton or not _G.InboxFrame then
        return
    end
    internal.EachRow(function(row, frame)
        local box = internal.NewCheckbox(frame)
        box.row = row
        box:SetScript("OnClick", onBoxClick)
        boxes[row] = box
    end)
    local inbox = _G.InboxFrame
    openButton = ns.Frames.Button(inbox, L.MAIL_SELECT_OPEN, 112, function()
        start("open")
    end)
    returnButton = ns.Frames.Button(inbox, L.MAIL_SELECT_RETURN, 112, function()
        start("return")
    end)
    -- Over the list, clear of the portrait, where Blizzard's inbox has nothing but its "too much
    -- mail" line while the inbox is overfull.
    openButton:SetPoint("TOPRIGHT", inbox, "TOP", 18, -32)
    returnButton:SetPoint("LEFT", openButton, "RIGHT", 6, 0)
end

-- The preview: four made-up mails in the inbox, two of them checked, each checkbox made by the
-- function that makes the real ones.
local SAMPLE = {
    { item = ns.Previews.ITEM.cloth, count = 20, days = 29, checked = true },
    { item = ns.Previews.ITEM.bar, count = 6, days = 27, checked = true },
    { item = ns.Previews.ITEM.potion, count = 5, days = 12 },
    { item = ns.Previews.ITEM.lockbox, count = 1, days = 3 },
}
local sampleBoxes = setmetatable({}, { __mode = "k" }) -- a sample row -> its checkbox

module.preview = {
    stage = "window",
    kind = "inbox",
    title = function()
        return _G.INBOX
    end,
    rows = function()
        local rows = {}
        for index, mail in ipairs(SAMPLE) do
            local speaker = ns.Previews.SPEAKERS[index]
            rows[index] = { sender = speaker and speaker.name, subject = _G.C_Item.GetItemNameByID(mail.item),
                item = mail.item, count = mail.count, days = mail.days, checked = mail.checked }
        end
        return rows
    end,
    paint = function(stage, shown)
        for _, row in ipairs(stage.rows) do
            local box = sampleBoxes[row]
            if not box then
                box = internal.NewCheckbox(row)
                sampleBoxes[row] = box
            end
            box:SetShown(shown)
            box:SetChecked(row.spec.checked and true or false)
        end
    end,
}

function module:OnEnable()
    build()
    self:Hook(_G.InboxFrame, "Update", refresh)
    self:On("MAIL_INBOX_UPDATE", onInboxUpdate)
    self:On("MAIL_FAILED", onFailed)
    self:On("UI_ERROR_MESSAGE", onError)
    self:On("MAIL_CLOSED", onClosed)
    internal.ListenRefused(self)
    refresh()
end

function module:OnDisable()
    if run then
        finish()
    end
    clearSelection()
    refresh()
end
