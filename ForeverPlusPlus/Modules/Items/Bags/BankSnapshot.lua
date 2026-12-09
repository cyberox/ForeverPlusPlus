-- Bags' Bank Snapshot: a small bank button in Blizzard's bag window that opens a window of the
-- bank as this character last saw it, slot by slot, from anywhere: each item's icon, count,
-- quality border, and tooltip, Shift click to link it, when it was seen ("Last seen 3h ago"), and
-- a dropdown for the account's other characters whose bank was seen while this was on.
--
-- The bank is kept by Lib/Characters.lua (Characters.Use with `bankSlots`), which scans it each
-- time it opens and as its contents change while it's open; this part only draws it. The item
-- marks (Item Marks' item levels, upgrade arrows, the red of Unusable Items Tint, ...) are drawn
-- by their own modules, which mark the window's slots as they mark the bank's through
-- ItemButtons.Walk: the window only hands its slots over each time it draws them. A bag addon
-- that replaces Blizzard's bags hides Blizzard's bag window and the button with it, so the window
-- also opens with `/fpp bank`.
--
-- Where the button sits: Blizzard's bag window (ContainerFrame1, the backpack, or
-- ContainerFrameCombinedBags) has no room beside its search box and Clean Up button: the search
-- box runs from the portrait to within a few pixels of Clean Up (ContainerFrameMixin:
-- SetSearchBoxPoint and UpdateSearchBox, Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua,
-- wow-ui-source `forever` branch, read 2026-12-07). Taking room from Blizzard's search box would
-- mean moving Blizzard's frame, so the button goes in the title row above them instead: at its
-- right end, by the close button, or its left, by the portrait. It's a child of the bag window,
-- above everything Blizzard draws in the title row, and changes nothing of Blizzard's.
--
-- A key in Blizzard's Key Bindings opens the window too (Bindings.xml), for a bag addon's players
-- and anyone who'd rather not open the bags: it clicks a hidden button of ours, made the first
-- time the part turns on.
local _, ns = ...

local _G, ipairs, pairs, format, time, ceil, max, tostring, select, type, wipe = _G, ipairs, pairs,
    string.format, time, math.ceil, math.max, tostring, select, type, wipe
local CreateFrame, GameTooltip, IsModifiedClick, C_Item = CreateFrame, GameTooltip, IsModifiedClick, C_Item

local L = ns.L
local Characters, Frames, ItemButtons = ns.Characters, ns.Frames, ns.ItemButtons

-- The key's button, by name, and its line in Blizzard's Key Bindings.
local KEY_BUTTON = "ForeverPlusPlusBankSnapshotButton"
local BINDING = "CLICK " .. KEY_BUTTON .. ":LeftButton"
_G["BINDING_NAME_" .. BINDING] = L.BANKSNAPSHOT_BINDING

local module = ns.modules.Bags:NewPart({
    key = "bankSnapshot", name = L.BANKSNAPSHOT_TITLE, description = L.BANKSNAPSHOT_DESC,
    section = L.BANKSNAPSHOT_TITLE,
}, {
    bankSnapshot = false,
    bankButton = "topright", -- where the bag window's button sits: "topright", "topleft", or "off"
    bankSnapshotLayout = {}, -- data: where the window was left
})
module.added = "2.0.0"
module.notice = {
    { text = L.BANKSNAPSHOT_NOTICE, description = L.BANKSNAPSHOT_NOTICE_DESC },
    ns.Gamepad.LimitedNotice(), -- a plain button and window the controller's cursor may not reach
}

module:AddOptions({
    {
        key = "bankButton", name = L.BANKSNAPSHOT_BUTTON, description = L.BANKSNAPSHOT_BUTTON_DESC,
        choices = {
            { "topright", L.POSITION_TOPRIGHT },
            { "topleft", L.POSITION_TOPLEFT },
            { "off", L.BANKSNAPSHOT_BUTTON_OFF },
        },
    },
})

-- Laid out as Blizzard's bags lay theirs (ContainerFrameItemButtonTemplate, 37 square, 5 apart),
-- in the bank's 14 columns; each container starts a new row, a little apart from the last.
local SLOT, GAP, COLUMNS, BAG_GAP = 37, 5, 14, 8
local SLOT_ATLAS = "bags-item-slot64" -- the empty slot of Mainline's bags
local SLOT_FILE = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local BORDER_FILE = "Interface\\Common\\WhiteIconFrame" -- an item button's quality border
local HIGHLIGHT = "Interface\\Buttons\\ButtonHilight-Square"
local PUSHED = "Interface\\Buttons\\UI-Quickslot-Depress"
-- The bag window's button: the banker's icon from the minimap's tracking menu.
local BANK_ATLAS, BANK_FILE = "Banker", "Interface\\Minimap\\Tracking\\Banker"
local BUTTON_SIZE = 18
-- The room between it and the close button, whose red X fills its 24 pixel square: 3 pixels read
-- as touching. Blizzard gives a button of another look beside it about 5 (Housing Cornerstone's,
-- x -5 from the CloseButton's left); its own red buttons there (the world map's and professions'
-- Maximize) sit flush, as they share its art. 6 here, as our icon fills its square less.
local CLOSE_GAP = 6
-- Where the close button's left edge is, for a window without one to anchor to: it's 24 square at
-- TOPRIGHT (1, 0) (UIPanelCloseButtonDefaultAnchorsMixin, Blizzard_SharedXML/Mainline/
-- SharedUIPanelTemplates.lua, wow-ui-source `forever` branch, read 2026-12-08).
local CLOSE_LEFT = -23
local WINDOW_NAME = "ForeverPlusPlusBankSnapshot" -- named so Escape closes it
local WIDTH = COLUMNS * SLOT + (COLUMNS - 1) * GAP + 46
local HEIGHT = 460

local window -- made the first time it opens
local viewing -- the key of the character the window shows
local bagButtons = {} -- our button on each of Blizzard's bag windows, by the window
local loading = {} -- itemID -> true: an item of a kept bank whose data the game is still loading

-- The window ------------------------------------------------------------------------------------

local function seenText(seen)
    if not seen then
        return L.BANKSNAPSHOT_NEVER
    end
    return format(L.BANKSNAPSHOT_SEEN, ns.Text.Ago(max(0, time() - seen)))
end

-- A Shift click links the item in the chat box being typed in, the part of
-- HandleModifiedItemClick that links (ItemButtonTemplate.lua, wow-ui-source's `forever` branch).
local function onSlotClick(slot)
    local item = slot.item
    if not (item and IsModifiedClick("CHATLINK")) then
        return
    end
    local link = item.link or (C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(item.id)))
    local util = _G.ChatFrameUtil
    local insert = util and util.InsertLink or _G.ChatEdit_InsertLink
    if ns.IsText(link, true) and insert then
        insert(link)
    end
end

local function onSlotEnter(slot)
    local item = slot.item
    if not item then
        return
    end
    GameTooltip:SetOwner(slot, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(item.link or ("item:" .. item.id))
    GameTooltip:Show()
end

local function onSlotLeave()
    GameTooltip:Hide()
end

-- One slot: a button for its highlight and pressed art, as a bag's item button has.
local function newSlot(parent)
    local slot = CreateFrame("Button", nil, parent)
    slot:SetSize(SLOT, SLOT)
    slot:SetHighlightTexture(HIGHLIGHT, "ADD")
    slot:SetPushedTexture(PUSHED)
    local back = slot:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    Frames.SetArt(back, SLOT_ATLAS, SLOT_FILE)
    slot.icon = slot:CreateTexture(nil, "BORDER")
    slot.icon:SetAllPoints()
    slot.border = slot:CreateTexture(nil, "OVERLAY")
    slot.border:SetAllPoints()
    slot.border:SetTexture(BORDER_FILE)
    slot.count = slot:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    slot.count:SetPoint("BOTTOMRIGHT", -5, 2)
    slot:SetScript("OnClick", onSlotClick)
    slot:SetScript("OnEnter", onSlotEnter)
    slot:SetScript("OnLeave", onSlotLeave)
    return slot
end

local function paintSlot(slot, item)
    slot.item = item
    if not item then
        slot.icon:SetTexture(nil)
        slot.border:Hide()
        slot.count:SetText("")
        return
    end
    slot.icon:SetTexture(item.icon or (C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id)))
    local quality = item.quality
    if quality and quality >= 2 then
        local color = ns.Colors.Quality(quality)
        slot.border:SetVertexColor(color.r, color.g, color.b)
        slot.border:Show()
    else
        slot.border:Hide()
    end
    slot.count:SetText(item.count and item.count > 1 and tostring(item.count) or "")
end

-- Each slot the window shows, for the marks every item mark module draws (ItemButtons.Walk): the
-- same ones as in the bank, by the bank's Show On checkboxes, so an item you can't use is red
-- here as it is there with Unusable Items Tint on. Nothing while the window is hidden.
local function eachSlot(fn)
    if not (window and window:IsShown()) then
        return
    end
    for index = 1, window.used do
        local slot = window.slots[index]
        fn(slot.icon, slot.item)
    end
end

-- Asks the game for the data of each item in a kept bank it doesn't have yet. A bank's items
-- aren't loaded until something asks (the bank isn't open), and the marks need it (an item's
-- level, its tooltip's red lines): asked for once the part turns on, this character's are in by
-- the time the window opens, so the marks are drawn as the window draws; an item still loading
-- then marks the window again as it arrives (onItemInfo). Probe: both are Mainline's.
local function loadItems(bags)
    local isCached, request = C_Item.IsItemDataCachedByID, C_Item.RequestLoadItemDataByID
    if not (isCached and request) then
        return
    end
    for _, bag in ipairs(bags or {}) do
        for _, item in pairs(bag.items) do
            if not loading[item.id] and not isCached(item.id) then
                loading[item.id] = true
                request(item.id)
            end
        end
    end
end

-- Fills the window with the bank of the character it's showing.
local function fill()
    if not window then
        return
    end
    local bags, seen = Characters.BankSlots(viewing)
    loadItems(bags)
    window.seen:SetText(seenText(seen))
    window.empty:SetShown(not bags or #bags == 0)
    local used, y = 0, 0
    for _, bag in ipairs(bags or {}) do
        for index = 1, bag.size do
            used = used + 1
            local slot = window.slots[used] or newSlot(window.content)
            window.slots[used] = slot
            local column, row = (index - 1) % COLUMNS, (index - 1 - (index - 1) % COLUMNS) / COLUMNS
            slot:ClearAllPoints()
            slot:SetPoint("TOPLEFT", column * (SLOT + GAP), -(y + row * (SLOT + GAP)))
            paintSlot(slot, bag.items[index])
            slot:Show()
        end
        local rows = ceil(bag.size / COLUMNS)
        y = y + rows * (SLOT + GAP) - GAP + BAG_GAP
    end
    for index = used + 1, #window.slots do
        window.slots[index]:Hide()
        window.slots[index].item = nil
    end
    window.used = used
    ItemButtons.SnapshotDrawn(eachSlot)
    window.content:SetHeight(max(1, y))
    if window.dropdown and window.dropdown.GenerateMenu then
        window.dropdown:GenerateMenu()
    end
end

-- The characters the dropdown offers: this one, and each other one whose bank was kept by slot.
local function characterChoices()
    local list, here = {}, Characters.Realm()
    for _, character in ipairs(Characters.List()) do
        if character.current or character.bankSeen then
            list[#list + 1] = { character.key, Characters.Label(character, here) }
        end
    end
    return list
end

local function newWindow()
    local f = Frames.PortraitWindow(WINDOW_NAME, L.BANKSNAPSHOT_TITLE, {
        width = WIDTH,
        height = HEIGHT,
        layout = function() return module.db.bankSnapshotLayout end,
    })
    f.slots = {}
    f.used = 0 -- how many of them show

    -- Which character's bank, in Blizzard's dropdown. Probe: Mainline's (Kit.NewDropdown).
    local dropdown = ns.SettingsKit.NewDropdown(f, 180, characterChoices, function()
        return viewing
    end, function(key)
        viewing = key
        fill()
    end)
    if dropdown then
        dropdown:SetPoint("TOPRIGHT", -12, -30)
        f.dropdown = dropdown
    end

    -- The slots in the window's sunken box, below the portrait, scrolled when they don't fit.
    local inset = f.Inset or Frames.Inset(f)
    inset:ClearAllPoints()
    inset:SetPoint("TOPLEFT", 4, -60)
    inset:SetPoint("BOTTOMRIGHT", -6, 28)
    local scroll = CreateFrame("ScrollFrame", nil, inset, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(COLUMNS * SLOT + (COLUMNS - 1) * GAP, 1)
    scroll:SetScrollChild(content)
    f.content = content

    f.empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    f.empty:SetPoint("CENTER")
    f.empty:SetWidth(WIDTH - 80)
    f.empty:SetText(L.BANKSNAPSHOT_EMPTY)

    -- When it was seen, in the strip along the bottom.
    f.seen = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.seen:SetPoint("BOTTOMLEFT", 14, 8)

    f:SetScript("OnShow", fill)
    -- Made shown, as every frame is: hidden here, so the Show that opens it is a change and its
    -- OnShow fills it the first time too.
    f:Hide()
    return f
end

---Shows the window at this character's bank, or hides it when it's open.
local function toggle()
    if window and window:IsShown() then
        window:Hide()
        return
    end
    window = window or newWindow()
    viewing = Characters.Current()
    window:Show() -- its OnShow fills it
end

-- A change to a character's record while the window shows it (this character's bank as it
-- changes at the bank), a moment later for a burst. Made on first use.
local refill

local function onCharacterChanged(key)
    if module.enabled and window and window:IsShown() and (key == nil or key == viewing) then
        refill = refill or Frames.Coalesce(function()
            if window and window:IsShown() then
                fill()
            end
        end, 0.2, module)
        refill()
    end
end

-- An item the window shows came in: mark its slots again, a moment later for a burst. The marks'
-- modules would on their own too, but later. Made on first use.
local remark

local function onItemInfo(_, itemID)
    if not (itemID and loading[itemID]) then
        return
    end
    loading[itemID] = nil
    if window and window:IsShown() then
        remark = remark or Frames.Coalesce(function()
            if window and window:IsShown() then
                ItemButtons.SnapshotDrawn(eachSlot)
            end
        end, 0.05, module)
        remark()
    end
end

-- The bag window's button ----------------------------------------------------------------------

local function onButtonEnter(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.BANKSNAPSHOT_TITLE, 1, 1, 1)
    local _, seen = Characters.BankSlots(Characters.Current())
    local gray = ns.Colors.GRAY
    GameTooltip:AddLine(seenText(seen), gray[1], gray[2], gray[3])
    local green = _G.GREEN_FONT_COLOR
    GameTooltip:AddLine(L.BANKSNAPSHOT_HINT, green and green.r or 0.1, green and green.g or 1,
        green and green.b or 0.1)
    GameTooltip:Show()
end

-- The level that puts our button over the title row: above the window's border (NineSlice, which
-- NineSlicePanelTemplate puts 500 levels over the window, and which draws the title bar) and the
-- title (TitleContainer, 510 over it), both from PortraitFrameBaseTemplate (Blizzard_SharedXML/
-- Mainline/SharedUIPanelTemplates.xml, wow-ui-source `forever` branch, read 2026-12-08). Read from
-- the window, so a patch that moves them moves us too; the button follows the window's level
-- from then on, as a child does.
local function titleLevel(bagWindow)
    local level = bagWindow:GetFrameLevel()
    for _, key in ipairs({ "NineSlice", "TitleContainer" }) do
        local part = bagWindow[key]
        if part and part.GetFrameLevel then
            level = max(level, part:GetFrameLevel())
        end
    end
    return level + 1
end

-- Our button on one of Blizzard's bag windows, made the first time it's needed.
local function buttonOn(bagWindow)
    local button = bagButtons[bagWindow]
    if button then
        return button
    end
    button = CreateFrame("Button", nil, bagWindow)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    Frames.SetArt(icon, BANK_ATLAS, BANK_FILE)
    button:SetHighlightTexture(HIGHLIGHT, "ADD")
    button:SetScript("OnClick", toggle)
    button:SetScript("OnEnter", onButtonEnter)
    button:SetScript("OnLeave", onSlotLeave)
    bagButtons[bagWindow] = button
    return button
end

-- Puts the button where Place says on each bag window that has the search box (the backpack's and
-- the combined one), or hides it.
local function placeButtons()
    local place = module.enabled and module.db.bankButton or "off"
    for _, name in ipairs({ "ContainerFrame1", "ContainerFrameCombinedBags" }) do
        local bagWindow = _G[name]
        if bagWindow then
            if place == "off" then
                if bagButtons[bagWindow] then
                    bagButtons[bagWindow]:Hide()
                end
            else
                local button = buttonOn(bagWindow)
                -- Over the title bar's art, which hid it under the border, and over the title
                -- row's own button, which covers the row to open the bag's menu.
                button:SetFrameLevel(titleLevel(bagWindow))
                button:ClearAllPoints()
                local close = bagWindow.CloseButton
                if place == "topleft" then
                    button:SetPoint("TOPLEFT", bagWindow, "TOPLEFT", 60, -2)
                elseif type(close) == "table" and close.GetObjectType then
                    -- Level with the X, a little apart from it.
                    button:SetPoint("RIGHT", close, "LEFT", -CLOSE_GAP, 0)
                else
                    button:SetPoint("TOPRIGHT", bagWindow, "TOPRIGHT", CLOSE_LEFT - CLOSE_GAP, -3)
                end
                button:Show()
            end
        end
    end
end

-- /fpp bank and the key: the window, from anywhere, for a bag addon's players too.
local function openFromAnywhere()
    if not module.enabled then
        ns.Print(L.BANKSNAPSHOT_OFF)
        return
    end
    toggle()
end
ns.AddCommand("bank", "", L.BANKSNAPSHOT_COMMAND, openFromAnywhere, "Bags")

-- The button the key clicks, made once: hidden, since a binding's click doesn't need it shown,
-- and a plain Button, as the window it opens is ours. It stays once made; off, it says so.
local function makeKeyButton()
    if _G[KEY_BUTTON] then
        return
    end
    local button = CreateFrame("Button", KEY_BUTTON, UIParent)
    button:Hide()
    button:RegisterForClicks("LeftButtonUp") -- once a press, not on both the press and the release
    button:SetScript("OnClick", openFromAnywhere)
end

function module:OnEnable()
    -- Heard for good once added (it can't be taken back), so it checks that this is on.
    Characters.OnChanged(onCharacterChanged)
    Characters.Use(self, { bankSlots = true })
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
    loadItems(Characters.BankSlots(Characters.Current())) -- in before the window first opens
    makeKeyButton()
    placeButtons()
end

function module:OnDisable()
    Characters.Release(self)
    wipe(loading)
    placeButtons()
    if window then
        window:Hide()
    end
end

function module:OnOptionChanged(key)
    if key == "bankButton" then
        placeButtons()
    end
end
