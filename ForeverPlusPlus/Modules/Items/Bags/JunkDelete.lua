-- Bags' Delete Junk for Loot (a module of its own, JunkDelete, up to 1.10.0): while the loot window
-- still holds an item the bags have no room for, a button on it destroys the gray stack worth least to a vendor (ns.Bags.CheapestJunk), so there's
-- room to take the loot. White Junk Too lets the pick be a white item the game files as junk
-- (ns.Bags.IsJunk says which), cheapest across gray and white. It asks nothing more than for a
-- gray one: the rule is narrow, Confirm before Deleting is on by default, and the stack's name is
-- in its quality's color in the tooltip and the popup, so a white one shows as white before
-- the click. By default it's a small red button in the loot window's top left corner, the
-- mirror of its close button, in Blizzard's own delete button art. Or a panel button below the
-- window: short, no wider than the loot window (Item on the Button writes the stack and its value
-- on its face instead, as wide as they need). Either one's tooltip, above it, names the stack
-- and its value. One click destroys that stack and no other: the slot is read again at the
-- click, and nothing happens if it changed. Its Settings page shows the button as Place has it on a
-- sample loot window, made by the same functions as the real one.
--
-- DeleteCursorItem has restrictions (Blizzard_APIDocumentationGenerated/GameCursorDocumentation.lua,
-- wow-ui-source `forever` branch): it needs a click, so it runs only from the button's own OnClick,
-- or the Yes of the popup the Confirm before Deleting option asks first, as Blizzard's own delete
-- popup does. It isn't protected, so a plain button may call it. **Unverified** in game.
local _, ns = ...

local _G, ipairs, format, min, max, select = _G, ipairs, string.format, math.min, math.max, select
local C_Container, C_Item, CreateFrame = C_Container, C_Item, CreateFrame
local GetNumLootItems, GetLootSlotType = GetNumLootItems, GetLootSlotType
local GetLootSlotLink, GetLootSlotInfo = GetLootSlotLink, GetLootSlotInfo
local GetCursorInfo, CursorHasItem, ClearCursor = GetCursorInfo, CursorHasItem, ClearCursor
local DeleteCursorItem, InCombatLockdown, GameTooltip = DeleteCursorItem, InCombatLockdown, GameTooltip

local L = ns.L

local module = ns.modules.Bags:NewPart({
    key = "junkDelete", name = L.DELETEJUNK_TITLE, description = L.JUNKDELETE_DESC,
    section = L.DELETEJUNK_TITLE,
}, {
    junkDelete = false,
    common = false, -- white items the game files as junk too (ns.Bags.IsJunk)
    confirm = true,
    place = "corner", -- "corner" (the loot window's top left) or "below" it
    onButton = false,
    junkDeleteChat = "global",
})
module.presets = { developer = { enabled = true } }
module.added = "1.10.0"
module.quickToggle = "loot"
module.chatKey = "junkDeleteChat"
module.notice = {
    { text = L.NOTICE_OUT_OF_COMBAT, description = L.JUNKDELETE_NOTICE_DESC },
    ns.Gamepad.LimitedNotice(), -- a plain button the controller's cursor doesn't reach
}

module:AddOptions({
    { key = "common", name = L.JUNKDELETE_COMMON, description = L.JUNKDELETE_COMMON_DESC },
    { key = "confirm", name = L.JUNKDELETE_CONFIRM, description = L.JUNKDELETE_CONFIRM_DESC },
    {
        key = "place", name = L.JUNKDELETE_PLACE, description = L.JUNKDELETE_PLACE_DESC,
        choices = {
            { "corner", L.JUNKDELETE_PLACE_CORNER },
            { "below", L.JUNKDELETE_PLACE_BELOW },
        },
    },
    {
        key = "onButton", name = L.JUNKDELETE_ONBUTTON, description = L.JUNKDELETE_ONBUTTON_DESC,
        shown = function(db)
            return db.place == "below"
        end,
    },
    ns.ChatOption({ key = "junkDeleteChat", description = L.JUNKDELETE_CHAT_DESC }),
})

-- MAX_WIDTH is Item on the Button's; the short label is kept to the loot window's width, or
-- LOOT_WIDTH when that can't be read.
local MIN_WIDTH, MAX_WIDTH, LOOT_WIDTH, PADDING = 100, 320, 200, 40

-- Blizzard's red square button with a delete mark (the character list's, buttonArtKit
-- "128-redbutton-delete"), in Forever's own gold-edged drawing of it where the client has that.
local ART = "128-redbutton-delete"
local CORNER_SIZE = 24 -- the close button's, when its own size can't be read
-- How the corner button differs from a plain mirror of the close button, so the two look alike
-- (see placeCorner): how much bigger its frame is, and how far right and up it sits.
local FIT, NUDGE_X, NUDGE_Y = 1.08, 3.6, 2.3

local button -- ours, below the loot window, made the first time it's needed
local corner -- ours, in the loot window's top left corner, made with it
local target -- { bag, slot, link, count, itemID, value, name }: the stack the button names, or nil

-- Whether the bags take the item in a loot slot: true or false, or nil when the game doesn't
-- say what it is yet. By the item, not by a count of free slots: a stack of the same thing with
-- room takes it with no slot free, a quiver or a herb bag takes only its own kind, and the
-- reagent bag takes a reagent (ns.Bags.Room).
local function lootFits(index)
    local link = GetLootSlotLink and GetLootSlotLink(index)
    if not ns.IsText(link, true) then
        return nil
    end
    local itemID = C_Item.GetItemInfoInstant(link)
    -- Probe: GetItemMaxStackSizeByID is Mainline's; GetItemInfo's eighth value is the same.
    local stack = itemID and (C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)
        or select(8, C_Item.GetItemInfo(link)))
    if not (itemID and ns.IsNumber(stack) and stack > 0) then
        return nil
    end
    local quantity = GetLootSlotInfo and select(3, GetLootSlotInfo(index))
    if not (ns.IsNumber(quantity) and quantity > 0) then
        quantity = 1
    end
    return ns.Bags.Room(itemID, stack) >= quantity
end

-- Whether the loot window still holds an item the bags won't take, which is when deleting junk
-- helps. Money and currency need no room. An item the game doesn't name yet goes by whether any
-- slot is free at all. The button showed with free slots when this only asked whether the
-- ordinary bags had none (reported 2026-11-27): they can have none while the loot still fits.
local function lootNeedsRoom()
    local kind = Enum and Enum.LootSlotType and Enum.LootSlotType.Item
    local count = GetNumLootItems()
    if not (kind and ns.IsNumber(count)) then
        return false
    end
    local full -- no free slot in the ordinary bags; asked once, and only when it's needed
    for i = 1, count do
        if GetLootSlotType(i) == kind then
            local fits = lootFits(i)
            if fits == nil then
                if full == nil then
                    full = ns.Bags.FreeSlots() == 0
                end
                fits = not full
            end
            if not fits then
                return true
            end
        end
    end
    return false
end

local function wanted()
    local loot = _G.LootFrame
    return module.enabled and loot ~= nil and loot:IsShown() and not InCombatLockdown()
        and not ns.Gamepad.On() and lootNeedsRoom()
end

-- The tooltip of a button naming `want` (a target, see above): the real one's, or the sample's.
local function showTooltip(self, want)
    if not want then
        return
    end
    -- Above the button, so it covers neither the loot window nor the button.
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(want.name)
    -- Item Tooltips' price line: "Sell Price x3:" in white, the whole stack's value at the right.
    local quantity = GRAY_FONT_COLOR:WrapTextInColorCode(format(L.PRICE_QUANTITY, want.count))
    GameTooltip:AddDoubleLine(format(L.PRICE_LINE, L.SELLPRICE_TITLE, quantity), ns.Money(want.value),
        1, 1, 1, 1, 1, 1)
    local green = GREEN_FONT_COLOR
    GameTooltip:AddLine(L.JUNKDELETE_HINT, green.r, green.g, green.b)
    GameTooltip:Show()
end

-- A stack's name as the tooltip's title and the button's face show it: in its quality's color
-- (gray, or white for White Junk Too), after its icon.
local function stackName(name, quality, icon)
    local color = _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
    if color and color.hex then
        name = color.hex .. name .. "|r"
    end
    if icon then
        name = format("|T%s:0|t %s", icon, name)
    end
    return name
end

-- The corner button's highlight: the close button's own art for it (read from the close button,
-- so it's whichever this client gives it), as big as the close button, and over our button as
-- the close button's is over it. Our frame is FIT times the close button's and NUDGE_Y higher
-- for the same rows of button (see placeCorner), so the glow is the close button's size, in the
-- middle across, and NUDGE_Y down from our top. Without that art the delete art's own highlight
-- stays. `corner.atlas` is the atlas its highlight has now.
local function placeHighlight(corner, close, width, height)
    local theirs = close.GetHighlightTexture and close:GetHighlightTexture()
    local atlas = theirs and theirs.GetAtlas and theirs:GetAtlas()
    if not ns.IsText(atlas, true) then
        atlas = ns.Frames.FirstAtlas("redbutton-highlight-c60", "RedButton-Highlight")
    end
    if not atlas then
        return
    end
    if atlas ~= corner.atlas then
        corner:SetHighlightAtlas(atlas, "ADD")
        corner.atlas = atlas
    end
    local highlight = corner:GetHighlightTexture()
    if highlight then
        highlight:ClearAllPoints()
        highlight:SetSize(width, height)
        highlight:SetPoint("TOP", corner, "TOP", 0, -NUDGE_Y)
    end
end

-- Puts the corner button where the close button is, mirrored: as big on screen, as far in from
-- the window's left edge as the close button is from its right, and level with it. Read from
-- where the close button is on screen each time, since the window places it.
--
-- A plain mirror (the close button's own size, the same distance from the frame's edge) doesn't
-- look like one. Measured on screenshots of this client, pixel by pixel (2026-11-27):
--   - at the same frame size the delete art's button is 29 by 28 pixels where the close art's is
--     32 by 30: it has a wider clear margin in its image. So ours is FIT times the size;
--   - the plain mirror's button began 2 pixels outside the window's left border and 2 below the
--     close button's top, where the close button ends 1 inside the right border: the window's
--     art doesn't sit the same on both sides of its frame. So ours goes NUDGE_X right and
--     NUDGE_Y up, which also takes back what the bigger frame adds to its margins.
-- The glow under the mouse is the close button's own (placeHighlight above), not the delete
-- art's, which lit the whole button, border and all, where the close button's glows inside its
-- border (in game, 2026-11-27).
--
-- A nudge of 8 right was 6 pixels too many (in game, 2026-11-27). At 2.7 the two red faces were
-- exact mirrors and the same size, top and bottom on the same rows, but our lit left edge stood
-- a pixel outside the window border's own lit line: one more pixel right (about 0.9 here, a unit
-- being some 1.15 pixels in those screenshots) puts it on that line, as the close button's
-- right edge sits on the border's pixels.
-- `loot` is the loot window, or the Settings page's sample of it, and `corner` the button on it.
local function placeCorner(corner, loot)
    local close = loot and loot.ClosePanelButton
    if not (close and close:IsShown()) then
        return
    end
    -- Its art where that has a place of its own, else its frame: they measured the same here.
    local art = close.GetNormalTexture and close:GetNormalTexture()
    local shown = art and art:GetRight() and art or close
    local scale, closeScale = loot:GetEffectiveScale(), close:GetEffectiveScale()
    local right, top = loot:GetRight(), loot:GetTop()
    local closeRight, closeTop = shown:GetRight(), shown:GetTop()
    local width, height = shown:GetSize()
    if not (scale and scale > 0 and closeScale and right and top and closeRight and closeTop
        and width and width > 0 and height and height > 0) then
        return
    end
    -- The close button's edges and size in the loot window's own units.
    local ratio = closeScale / scale
    corner:SetSize(width * ratio * FIT, height * ratio * FIT)
    corner:ClearAllPoints()
    corner:SetPoint("TOPLEFT", loot, "TOPLEFT", right - closeRight * ratio + NUDGE_X,
        closeTop * ratio - top + NUDGE_Y)
    placeHighlight(corner, close, width * ratio, height * ratio)
end

-- The panel button's face for `want`, and its width: the short label no wider than the loot
-- window `loot`, or with Item on the Button the stack and its value, as wide as they need.
local function dress(below, want, loot)
    local widest = MAX_WIDTH
    if module.db.place ~= "below" then
        widest = MIN_WIDTH -- unseen: the corner button is the one showing
    elseif module.db.onButton then
        below:SetText(format(L.JUNKDELETE_BUTTON, want.name, ns.Money(want.value)))
    else
        below:SetText(L.JUNKDELETE_LABEL)
        local lootWidth = loot:GetWidth()
        widest = ns.IsNumber(lootWidth) and lootWidth > MIN_WIDTH and lootWidth or LOOT_WIDTH
    end
    below:SetWidth(min(widest, max(MIN_WIDTH, below:GetTextWidth() + PADDING)))
end

-- Shows the button Place says, on `loot`, while there's a stack to name; the other one hides.
local function showButtons(below, cornerButton, loot, want)
    local isBelow = module.db.place == "below"
    if want then
        dress(below, want, loot)
    end
    below:SetShown(want ~= nil and isBelow)
    if want and not isBelow then
        placeCorner(cornerButton, loot)
    end
    cornerButton:SetShown(want ~= nil and not isBelow)
end

local function refresh()
    if not button then
        return
    end
    target = nil
    if wanted() then
        local bag, slot, info, value = ns.Bags.CheapestJunk(ns.Prices.Vendor, module.db.common)
        if bag then
            target = {
                bag = bag, slot = slot, link = info.hyperlink, count = info.stackCount,
                itemID = info.itemID, value = value,
                name = stackName(C_Item.GetItemNameByID(info.itemID) or info.hyperlink, info.quality,
                    info.iconFileID),
            }
        end
    end
    showButtons(button, corner, _G.LootFrame, target)
    local owner = GameTooltip:GetOwner()
    if owner == button or owner == corner then
        if target and owner:IsShown() then
            showTooltip(owner, target)
        else
            GameTooltip:Hide()
        end
    end
end

-- The line a stack destroyed says in chat: its link, and what a vendor would have paid.
local function deletedText(link, value)
    return format(L.JUNKDELETE_DELETED, link, ns.Money(value))
end

-- The Settings page's example: a made-up gray stack, once the client has the item.
function module:example()
    local link = ns.Previews.ItemLink(ns.Previews.ITEM.junk)
    return link and deletedText(link, 87) or nil
end

-- Destroys the stack the button names, only if its slot still holds it, unlocked, and it's what
-- lands on the cursor. Anything else puts it back and looks again. It runs from a click: the
-- button's, or the Yes of the popup the Confirm option asks first.
local function destroy(want)
    target = nil
    if not module.enabled or InCombatLockdown() or CursorHasItem() then
        refresh()
        return
    end
    local info = C_Container.GetContainerItemInfo(want.bag, want.slot)
    if not ns.Bags.IsJunk(want.bag, want.slot, info, module.db.common) or info.hyperlink ~= want.link
        or info.stackCount ~= want.count then
        refresh()
        return
    end
    C_Container.PickupContainerItem(want.bag, want.slot)
    local kind, itemID = GetCursorInfo()
    if kind ~= "item" or itemID ~= want.itemID then
        ClearCursor()
        refresh()
        return
    end
    DeleteCursorItem()
    if CursorHasItem() then
        -- The game refused it: put the stack back where it was.
        ClearCursor()
        refresh()
        return
    end
    button:Hide() -- until the bags answer (BAG_UPDATE_DELAYED)
    corner:Hide()
    module:Print(deletedText(want.link, want.value))
end

local function onClick()
    local want = target
    if not want then
        refresh()
        return
    end
    if module.db.confirm then
        -- The popup names the stack asked about; destroy() checks the slot still holds it.
        ns.Confirm("JUNKDELETE_CONFIRM", L.JUNKDELETE_CONFIRM_TEXT, function()
            destroy(want)
        end, want.link)
        return
    end
    destroy(want)
end

-- The two buttons on `loot`: the panel button below it and the corner button, the close button's
-- mirror (placed each time it shows, placeCorner). Children of the loot window, so they show and
-- hide with it. `click` is what a click does, and `want()` the stack their tooltip names: the real
-- ones' on the loot window, a second pair's on the Settings page's sample of it.
local function newButtons(loot, click, want)
    local function enter(self)
        showTooltip(self, want())
    end
    local function leave()
        GameTooltip:Hide()
    end
    local below = ns.Frames.Button(loot, nil, MIN_WIDTH, click)
    below:SetPoint("TOP", loot, "BOTTOM", 0, -4)
    below:SetScript("OnEnter", enter)
    below:SetScript("OnLeave", leave)
    below:Hide()

    local cornerButton = CreateFrame("Button", nil, loot)
    local close = loot.ClosePanelButton
    if close then
        cornerButton:SetFrameLevel(close:GetFrameLevel())
    end
    cornerButton:SetSize(CORNER_SIZE, CORNER_SIZE)
    cornerButton:SetPoint("TOPLEFT", loot, "TOPLEFT", 2, 1)
    local own = ns.Frames.HasAtlas(ART .. "-c60") and "-c60" or ""
    cornerButton:SetNormalAtlas(ART .. own)
    cornerButton:SetPushedAtlas(ART .. "-pressed" .. own)
    cornerButton:SetHighlightAtlas(ART .. "-highlight", "ADD")
    if click then
        cornerButton:SetScript("OnClick", click)
    end
    cornerButton:SetScript("OnEnter", enter)
    cornerButton:SetScript("OnLeave", leave)
    cornerButton:Hide()
    return below, cornerButton
end

local function build()
    local loot = _G.LootFrame
    if button or not loot then
        return
    end
    button, corner = newButtons(loot, onClick, function() return target end)
end

-- The Settings page's preview: a sample loot window with a stack the bags have no room for, and
-- the buttons, made and shown by the functions that make and show the real ones, naming a
-- made-up stack of gray junk. A click on them does nothing.
local SAMPLE_WIDTH, SAMPLE_HEIGHT = 200, 112 -- the sample loot window
local SAMPLE_BELOW = 4 + 22 -- room under it for the panel button
local SAMPLE_COUNT, SAMPLE_VALUE = 3, 87 -- the made-up stack, and what a vendor pays for it
-- What the sample window holds: Classic items Forever has (Previews.ITEM).
local SAMPLE_LOOT = { { "cloth", 1 }, { "herb", 1 } }
local QUALITY_BORDER = "Interface\\Common\\WhiteIconFrame"

local sampleWant -- the made-up stack the sample's buttons name

local function newSample(parent)
    local holder = CreateFrame("Frame", nil, parent)
    -- Mainline's loot window is a ScrollingFlatPanelTemplate, which is DefaultPanelFlatTemplate
    -- with a list (docs/forever-api.md): its frame and close button, where the corner button's
    -- place is read from. Probe: a plain frame with a close button where it isn't.
    local ok, loot = pcall(CreateFrame, "Frame", nil, holder, "DefaultPanelFlatTemplate")
    if not (ok and loot) then
        loot = CreateFrame("Frame", nil, holder, "BasicFrameTemplate")
        loot.ClosePanelButton = loot.CloseButton
    end
    loot:SetSize(SAMPLE_WIDTH, SAMPLE_HEIGHT)
    loot:SetPoint("TOP")
    if loot.SetTitle then
        loot:SetTitle(_G.ITEMS or "")
    end
    -- A sample: its close button closes nothing.
    if loot.ClosePanelButton then
        loot.ClosePanelButton:EnableMouse(false)
    end
    loot.rows = {}
    for index = 1, #SAMPLE_LOOT do
        local row = CreateFrame("Frame", nil, loot)
        row:SetSize(SAMPLE_WIDTH - 24, 36)
        row:SetPoint("TOPLEFT", 12, -30 - (index - 1) * 40)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(32, 32)
        row.icon:SetPoint("LEFT")
        row.border = row:CreateTexture(nil, "OVERLAY")
        row.border:SetAllPoints(row.icon)
        row.border:SetTexture(QUALITY_BORDER)
        row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.name:SetPoint("RIGHT")
        row.name:SetJustifyH("LEFT")
        loot.rows[index] = row
    end
    holder.loot = loot
    holder.below, holder.corner = newButtons(loot, nil, function() return sampleWant end)
    return holder
end

local function paintSample(stage)
    local holder = stage.sample
    local loot = holder.loot
    for index, row in ipairs(loot.rows) do
        local id = ns.Previews.ITEM[SAMPLE_LOOT[index][1]]
        row.icon:SetTexture(C_Item.GetItemIconByID(id) or 134400)
        local quality = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
        local color = ns.IsNumber(quality) and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[quality]
        row.name:SetText(C_Item.GetItemNameByID(id) or "")
        if color then
            row.name:SetTextColor(color.r, color.g, color.b)
            row.border:SetVertexColor(color.r, color.g, color.b)
        end
    end
    local id = ns.Previews.ITEM.junk
    sampleWant = {
        count = SAMPLE_COUNT, value = SAMPLE_VALUE,
        name = stackName(C_Item.GetItemNameByID(id) or "", 0, C_Item.GetItemIconByID(id)),
    }
    showButtons(holder.below, holder.corner, loot, sampleWant)
    local below = module.db.place == "below"
    local width = below and max(SAMPLE_WIDTH, holder.below:GetWidth()) or SAMPLE_WIDTH
    holder:SetSize(width, SAMPLE_HEIGHT + (below and SAMPLE_BELOW or 0))
end

-- A window, beside its options where the page has the room (`side`), as a loot window's sample
-- over them pushed them down by its whole height.
module.preview = { stage = "frame", build = newSample, paint = paintSample, side = true }

local function onLoot()
    build()
    refresh()
end

function module:IsAvailable()
    return DeleteCursorItem ~= nil and C_Container ~= nil and C_Container.PickupContainerItem ~= nil
        and GetNumLootItems ~= nil
end

function module:OnOptionChanged()
    refresh()
end

function module:OnEnable()
    self:On("LOOT_OPENED", onLoot)
    self:On("LOOT_SLOT_CLEARED", refresh)
    self:On("LOOT_SLOT_CHANGED", refresh)
    self:On("LOOT_CLOSED", refresh)
    self:On("BAG_UPDATE_DELAYED", refresh)
    -- Before the lockdown starts, so InCombatLockdown is still false here.
    self:On("PLAYER_REGEN_DISABLED", function()
        target = nil
        if button then
            button:Hide()
            corner:Hide()
        end
    end)
    self:On("PLAYER_REGEN_ENABLED", refresh)
    onLoot()
end

function module:OnDisable()
    target = nil
    if button then
        button:Hide()
        corner:Hide()
    end
end
