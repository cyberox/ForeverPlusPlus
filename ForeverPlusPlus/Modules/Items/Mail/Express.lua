-- Mail's Express Clicks: Shift+click a mail in the inbox takes everything in it, its money and
-- its items, and Ctrl+click sends it back; Alt+click an item in the bags while Send Mail is open
-- attaches it. A mail's tooltip says which clicks do what, and lists every item in a mail of more
-- than one. Postal's Express does the same (curseforge.com/wow/addons/postal); none of its code is
-- here.
--
-- Blizzard's own row click runs first and opens the mail; this runs after it (a hook on the row's
-- OnClick, never a replacement). The game's own Shift+click (the Mail Auto Loot modified click,
-- MAILAUTOLOOTTOGGLE, Shift unless the player moved it) already takes a mail that has no C.O.D.
-- (InboxFrame_OnModifiedClick), so Shift+click only takes here while that's bound elsewhere. A
-- C.O.D. mail is never taken: paying is the game's own confirm, on the open mail. Nor is a GM's,
-- as Blizzard's Open All leaves those to be read.
local _, ns = ...

local _G, ipairs, type, setmetatable, format = _G, ipairs, type, setmetatable, string.format
local IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown = IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown
local IsModifiedClick, CursorHasItem, ClearCursor = IsModifiedClick, CursorHasItem, ClearCursor
local GameTooltip = GameTooltip

local L = ns.L
local parent = ns.modules.Mail
local internal = parent.internal

local module = parent:NewPart({
    key = "expressClicks", name = L.MAIL_EXPRESS_TITLE, description = L.MAIL_EXPRESS_DESC,
    section = L.MAIL_EXPRESS_TITLE,
}, {
    expressClicks = false,
    expressItemList = true, -- every item of a mail of more than one, in its inbox tooltip
})

module:AddOptions({
    { key = "expressItemList", name = L.MAIL_EXPRESS_ITEMS, description = L.MAIL_EXPRESS_ITEMS_DESC },
})

local TAKE, RETURN, ATTACH = "Mail: AutoLootMailItem", "Mail: ReturnInboxItem", "Mail: ClickSendMailItemButton"

local rows = setmetatable({}, { __mode = "k" }) -- a row's icon button -> its row on the page

-- Only the one modifier: Shift+Ctrl and the like are left to the game and other addons.
local function only(key)
    local shift, ctrl, alt = IsShiftKeyDown(), IsControlKeyDown(), IsAltKeyDown()
    if key == "shift" then
        return shift and not ctrl and not alt
    elseif key == "ctrl" then
        return ctrl and not shift and not alt
    end
    return alt and not shift and not ctrl
end

-- The inbox -------------------------------------------------------------------------------------

local function onRowClick(button, mouse)
    if mouse ~= "LeftButton" or not rows[button] or ns.Gamepad.On() then
        return
    end
    local index = internal.IndexOf(rows[button])
    local mail = internal.Header(index)
    if not mail or internal.running then
        return
    end
    if only("shift") then
        -- The game's own modified click took it already.
        if not IsModifiedClick("MAILAUTOLOOTTOGGLE") and internal.CanTake(mail) then
            internal.Call(TAKE, _G.AutoLootMailItem, index)
        end
    elseif only("ctrl") then
        if internal.CanReturn(mail) then
            internal.Call(RETURN, _G.ReturnInboxItem, index)
        end
    end
end

local function hint(text)
    local green = _G.GREEN_FONT_COLOR
    if green and green.GetRGB then
        GameTooltip:AddLine(text, green:GetRGB())
    else
        GameTooltip:AddLine(text, 0.1, 1, 0.1)
    end
end

-- Blizzard's row tooltip (InboxFrameItem_OnEnter) is drawn again every frame while it's up, from
-- the row's OnUpdate, so these lines are added again each time.
local function onRowEnter(button)
    if not rows[button] or not GameTooltip:IsOwned(button) then
        return
    end
    local index = internal.IndexOf(rows[button])
    local mail = internal.Header(index)
    if not mail then
        return
    end
    local added = false
    if module.db.expressItemList and #mail.attachments > 1 then
        local link = _G.GetInboxItemLink
        for _, attachment in ipairs(mail.attachments) do
            local _, _, texture = _G.GetInboxItem(index, attachment.slot)
            local text = link and link(index, attachment.slot)
            if text then
                if attachment.count > 1 then
                    text = format(L.MAIL_ITEM_COUNT, text, attachment.count)
                end
                if texture then
                    text = format("|T%s:0|t %s", texture, text)
                end
                GameTooltip:AddLine(text)
                added = true
            end
        end
    end
    if not ns.Gamepad.On() then
        if internal.CanTake(mail) then
            hint(L.MAIL_EXPRESS_HINT_TAKE)
            added = true
        end
        if internal.CanReturn(mail) then
            hint(L.MAIL_EXPRESS_HINT_RETURN)
            added = true
        end
    end
    if added then
        GameTooltip:Show()
    end
end

-- The bags ------------------------------------------------------------------------------------------

local function sending()
    local frame = _G.SendMailFrame
    return frame and frame:IsVisible() and true or false
end

-- Whether Send Mail has a free attachment slot.
local function roomToAttach()
    local has = _G.HasSendMailItem
    if not has then
        return true
    end
    for slot = 1, _G.ATTACHMENTS_MAX_SEND or 12 do
        if not has(slot) then
            return true
        end
    end
    return false
end

-- Blizzard's bag item button calls HandleModifiedItemClick(link, itemLocation) on a modified click
-- (ContainerFrameItemButtonMixin:OnModifiedClick, Mainline ContainerFrame.lua, which Forever
-- uses); `itemLocation` is the bag and slot. A bag addon that calls it the same way works too.
local function onItemClick(_, location)
    if not (only("alt") and sending()) or CursorHasItem() or ns.Gamepad.On() then
        return
    end
    local clicked = _G.GetMouseButtonClicked and _G.GetMouseButtonClicked()
    if clicked and clicked ~= "LeftButton" then
        return
    end
    if type(location) ~= "table" or not (location.IsBagAndSlot and location:IsBagAndSlot()) then
        return
    end
    local bag, slot = location:GetBagAndSlot()
    local container = _G.C_Container
    if not (bag and slot and container and container.PickupContainerItem and roomToAttach()) then
        return
    end
    container.PickupContainerItem(bag, slot)
    if CursorHasItem() then
        internal.Call(ATTACH, _G.ClickSendMailItemButton)
        -- The game wouldn't take it (soulbound, a quest item): back to its slot.
        if CursorHasItem() then
            ClearCursor()
        end
    end
end

-- The hint on a bag item's tooltip while Send Mail is open: Blizzard's bag buttons only, which
-- have their bag (ContainerFrameItemButtonMixin:GetBagID).
local function onItemTooltip(tooltip)
    if tooltip ~= GameTooltip or not sending() or ns.Gamepad.On() or CursorHasItem() then
        return
    end
    local owner = tooltip.GetOwner and tooltip:GetOwner()
    if type(owner) == "table" and type(owner.GetBagID) == "function" then
        hint(L.MAIL_EXPRESS_HINT_ATTACH)
    end
end

function module:OnEnable()
    internal.EachRow(function(row, _, button)
        rows[button] = row
        self:HookScript(button, "OnClick", onRowClick)
    end)
    self:Hook("InboxFrameItem_OnEnter", onRowEnter)
    self:Hook("HandleModifiedItemClick", onItemClick)
    local types = _G.Enum and _G.Enum.TooltipDataType
    if types and types.Item then
        self:TooltipPostCall(types.Item, onItemTooltip)
    end
    internal.ListenRefused(self)
end
