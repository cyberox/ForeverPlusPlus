-- Item Marks' Bind on Equip Marks: marks the items that bind when equipped and aren't bound to
-- the character yet, the ones that can still be traded or sold at auction, in your bags and
-- bank and in the loot window and loot rolls, each with its own checkbox. The mark is the letters
-- "BoE" or a coin, in a corner of the item's icon (bottom left by default, free of the other
-- marks on gear: Item Levels and Upgrade Arrows top left, Appearance Icons top right, Disenchant
-- Icons bottom right). Off by default. Asked for by xh43k, back on Blizzard's bags from a bag
-- addon that marked them (2026-12-03).
--
-- "Binds when equipped" is the item's own bind type (Lib/Equipment.lua's `BindsOnEquip`), and
-- "not bound yet" the bag slot's `isBound`; an item in the loot window isn't anyone's yet. Gray
-- and white items are left out unless Poor and Common Items is on: most of those are a vendor's.
-- Nothing is written onto Blizzard's frames: our own font string or texture sits on the icon.
local _, ns = ...

local wipe = wipe
local C_Item, C_Container = C_Item, C_Container

local L = ns.L
local ItemButtons = ns.ItemButtons
local Equipment = ns.Equipment

-- Its settings' prefix in Item Marks' (`bindCorner`, `bindBags`).
local PREFIX = "bind"
local UNCOMMON = 2 -- Enum.ItemQuality.Uncommon

local module = ns.modules.ItemMarks:NewPart({
    key = "bindMarks", name = L.BINDMARKS_TITLE, description = L.BINDMARKS_DESC,
    section = L.BINDMARKS_TITLE, added = "2.0.0",
}, {
    bindMarks = false,
    bindStyle = "text", -- "text" (the letters) or "coin"
    bindCommon = false, -- gray and white items too
    bindCorner = "BOTTOMLEFT",
    bindSize = 12, -- the text's height, or the coin's size, in pixels in the bags
    bindPadding = 1, -- how far the mark sits in from its corner, in pixels
    bindOutline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the font's own
    bindSmooth = "global",
    bindBags = true,
    bindBank = true,
    bindLoot = true,
})

-- Blizzard's coin from the loot roll's Greed button: something to sell.
local COIN_FILE = "Interface\\Buttons\\UI-GroupLoot-Coin-Up"

local function isText(db)
    return db.bindStyle == "text"
end

module:AddOptions(ns.Options({
    {
        key = "bindStyle", name = L.BINDMARKS_STYLE, description = L.BINDMARKS_STYLE_DESC,
        section = L.ICONMARK_SECTION_MARK,
        choices = {
            { "text", L.BINDMARKS_STYLE_TEXT },
            { "coin", L.BINDMARKS_STYLE_COIN },
        },
    },
    ItemButtons.MarkOptions(module, {
        prefix = PREFIX,
        corner = { description = L.BINDMARKS_CORNER_DESC },
        size = { name = L.BINDMARKS_SIZE },
        mark = { marks = { gear = true }, text = L.BINDMARKS_CONFLICT },
    }),
    ns.Fonts.TextOptions(PREFIX, { section = L.ICONMARK_SECTION_MARK, shown = isText }),
    {
        key = "bindCommon", name = L.BINDMARKS_COMMON, description = L.BINDMARKS_COMMON_DESC,
        section = L.ICONMARK_SECTION_SHOW,
    },
    ItemButtons.PlaceOption("bags", { description = L.BINDMARKS_BAGS_DESC }, PREFIX),
    ItemButtons.PlaceOption("bank", { description = L.BINDMARKS_BANK_DESC }, PREFIX),
    ItemButtons.PlaceOption("loot", { description = L.BINDMARKS_LOOT_DESC }, PREFIX),
}))

local waiting = {} -- itemID -> true while the game doesn't have the item yet

-- Whether the item in a bag or bank slot is bound to the character already.
local function boundIn(bag, slot)
    local info = bag and slot and C_Container and C_Container.GetContainerItemInfo
        and C_Container.GetContainerItemInfo(bag, slot)
    return info and ns.IsTrue(info.isBound) or false
end

-- Marks -----------------------------------------------------------------------------------------

local texts = ItemButtons.Overlays(function(icon)
    local text = icon:GetParent():CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    text:SetDrawLayer("OVERLAY", 7)
    text:SetTextColor(1, 1, 1)
    text:SetText(L.BINDMARKS_TEXT)
    return text
end)

local coins = ItemButtons.Overlays(function(icon)
    local coin = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
    coin:SetTexture(COIN_FILE)
    return coin
end)

local walk = ItemButtons.Walk(module, function(icon, link, place, a, b)
    local db = module.db
    local marked = false
    if link and place == "preview" then
        marked = a.boe or false -- a sample item (Lib/Previews.lua) says so itself
    elseif link then
        local binds, quality = Equipment.BindsOnEquip(link)
        if binds == nil then
            local itemID = C_Item.GetItemInfoInstant(link)
            if itemID then
                waiting[itemID] = true
            end
        elseif binds and (db.bindCommon or (quality or 0) >= UNCOMMON) then
            if place == "snapshot" then
                marked = not a.bound -- the Bank Snapshot window's slot, as it was when seen
            else
                marked = place == "loot" or place == "journal" or place == "polestar" or not boundIn(a, b)
            end
        end
    end
    local asText = isText(db)
    local text = texts:Set(icon, marked and asText)
    if text then
        local size = ItemButtons.MarkSize(icon, db.bindSize)
        ns.Fonts.Apply(text, size, nil, db.bindOutline, db.bindSmooth)
        ItemButtons.PlaceInCorner(text, icon, db.bindCorner, db.bindPadding)
    end
    local coin = coins:Set(icon, marked and not asText)
    if coin then
        ItemButtons.PlaceMark(coin, icon, db, nil, PREFIX)
    end
end, {
    places = { "bags", "bank", "snapshot", "loot", "journal", "polestar" },
    prefix = PREFIX,
})
module.preview = walk:Preview()

-- Module ----------------------------------------------------------------------------------------

local function refresh()
    walk:Refresh()
end
ns.Fonts.Follow(module, refresh)

local refreshSoon = ns.Frames.Coalesce(refresh, 0.5, module)

-- Item data arrives a little after a window opens: look again, only for an item we couldn't
-- answer for yet.
local function onItemInfo(_, itemID)
    if itemID and waiting[itemID] then
        waiting[itemID] = nil
        refreshSoon()
    end
end

function module:OnEnable()
    walk:Hook()
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
    refresh()
end

function module:OnDisable()
    walk:Stop()
    texts:HideAll()
    coins:HideAll()
    wipe(waiting)
end

function module:OnOptionChanged()
    if self.enabled then
        refresh()
    end
end
