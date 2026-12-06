-- Item Marks' Item Levels (a module of its own, ItemLevels, in 1.10.0): the level of weapons and
-- armor on their icons, in the color of their quality, in your bags and bank (a bag addon's too, unless it shows item levels itself, as Baganator and
-- BetterBags do: then only with In a Bag Addon's Bags Too), at merchants, in the auction house,
-- and in the loot window and loot rolls, each with its own checkbox. Top left by default, as most item level
-- addons put it, where Upgrade Arrows' arrow also goes (it's off by default; a conflict row says
-- so). Off by default.
--
-- What counts as gear and its level are Lib/Equipment.lua's (`Equipment.ItemLevel`), which the
-- Character Window's item levels read too. No enchant mark here: an item in the bags is rarely
-- enchanted, so nearly every piece would be marked, and a merchant's items never are.
-- Nothing is written onto Blizzard's frames: our own font string sits on the icon.
local _, ns = ...

local _G, wipe = _G, wipe
local C_Item = C_Item

local L = ns.L
local ItemButtons = ns.ItemButtons

-- Its settings' prefix in Item Marks' (`levelCorner`, `levelBags`).
local PREFIX = "level"

local module = ns.modules.ItemMarks:NewPart({
    key = "itemLevels", name = L.ITEMLEVELS_TITLE, description = L.ITEMLEVELS_DESC,
    section = L.ITEMLEVELS_TITLE, added = "1.10.0",
}, {
    itemLevels = false,
    levelCorner = "TOPLEFT", -- clear of Appearance Icons (top right) and a stack's count (bottom right)
    levelPadding = 1, -- how far the level sits in from its corner, in pixels
    levelSize = 14, -- the text's height in pixels; Blizzard's number font is 14
    levelOutline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the number font's own
    levelSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    levelBags = true,
    levelBank = true,
    levelMerchant = true,
    levelAuction = false, -- its icons are small
    levelLoot = true,
    levelOverAddon = false, -- in the bags of a bag addon that draws item levels itself, too
})
module.presets = { developer = { options = { levelCorner = "BOTTOMLEFT" } } }
-- By the module's old name and key: this runs at layout 11, before Item Marks takes them (43).
ns.Fonts.MigrateSmooth("ItemLevels", "smooth")

-- A bag addon that's drawing the bags draws item levels on its buttons itself: its overlaps in
-- Data/Overlaps.lua, which say no notice, since this part keeps to the rest of the bags then.
local function drawnByBagAddon()
    return ns.OtherAddons.Overlap("ItemMarks", "itemLevels") ~= nil
end

module:AddOptions(ns.Options({
    -- Gear only, so Already Known never shares its corner. Its text's look goes with the mark.
    ItemButtons.MarkOptions(module, {
        prefix = PREFIX,
        corner = { description = L.ITEMLEVELS_CORNER_DESC },
        size = { name = L.ITEMLEVELS_SIZE },
        mark = { marks = { gear = true } },
    }),
    ns.Fonts.TextOptions(PREFIX, { section = L.ICONMARK_SECTION_MARK }),
    ItemButtons.PlaceOption("bags", { description = L.ITEMLEVELS_BAGS_DESC }, PREFIX),
    ItemButtons.PlaceOption("bank", { description = L.ITEMLEVELS_BANK_DESC }, PREFIX),
    ItemButtons.PlaceOption("merchant", { description = L.ITEMLEVELS_MERCHANT_DESC }, PREFIX),
    ItemButtons.PlaceOption("auction", { description = L.ITEMLEVELS_AUCTION_DESC }, PREFIX),
    ItemButtons.PlaceOption("loot", { description = L.ITEMLEVELS_LOOT_DESC }, PREFIX),
    {
        -- Only with a bag addon that has item levels of its own: there's nothing to choose without.
        key = "levelOverAddon", name = L.ITEMLEVELS_OVER_ADDON, description = L.ITEMLEVELS_OVER_ADDON_DESC,
        section = L.ICONMARK_SECTION_SHOW,
        shown = function()
            return drawnByBagAddon()
        end,
    },
}))

-- Below this width an icon gets text two pixels smaller: the auction house's list icons.
local SMALL_ICON = 30
local SMALLEST = 8 -- the least a small icon's text shrinks to, the slider's own least

local waiting = {} -- itemID -> true while the game doesn't have the item yet

-- Marks -----------------------------------------------------------------------------------------

-- Blizzard's number font, over the icon and its quality border.
local marks = ItemButtons.Overlays(function(icon)
    local text = icon:GetParent():CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    text:SetDrawLayer("OVERLAY", 7)
    return text
end)

local walk = ItemButtons.Walk(module, function(icon, link)
    local level, quality
    if link then
        level, quality = ns.Equipment.ItemLevel(link)
        if level == nil then
            local itemID = C_Item.GetItemInfoInstant(link)
            if itemID then
                waiting[itemID] = true
            end
        end
    end
    local text = marks:Set(icon, level)
    if not text then
        return
    end
    local width = icon:GetWidth()
    local small = ns.IsNumber(width) and width > 0 and width < SMALL_ICON
    -- Blizzard's number font, at the player's size and outline.
    local db = module.db
    local size = db.levelSize
    if small and size - 2 >= SMALLEST then
        size = size - 2
    end
    ns.Fonts.Apply(text, size, nil, db.levelOutline, db.levelSmooth)
    local color = ns.Colors.Quality(quality)
    text:SetTextColor(color.r, color.g, color.b)
    text:SetText(level)
    ItemButtons.PlaceInCorner(text, icon, db.levelCorner, db.levelPadding)
end, {
    prefix = PREFIX,
    -- A bag addon that draws item levels itself (Baganator, BetterBags) keeps its bags to its
    -- own, with its own size and place, unless the player asks for ours there too: by default
    -- both sat in the top left corner, one over the other (issue #44).
    addonBags = function()
        return module.db.levelOverAddon or not drawnByBagAddon()
    end,
})
module.preview = walk:Preview()

-- Module ----------------------------------------------------------------------------------------

local function refresh()
    walk:Refresh()
end
ns.Fonts.Follow(module, refresh)

local refreshSoon = ns.Frames.Coalesce(refresh, 0.5, module)

-- Item data arrives a little after a window opens; look again once it has, only for an item we
-- couldn't answer for yet, or while a merchant is open, whose links are missing until it loads.
local function onItemInfo(_, itemID)
    local merchant = _G.MerchantFrame
    if not ((itemID and waiting[itemID]) or (merchant and merchant:IsShown())) then
        return
    end
    if itemID then
        waiting[itemID] = nil
    end
    refreshSoon()
end

function module:OnEnable()
    walk:Hook()
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
    refresh()
end

function module:OnDisable()
    walk:Stop()
    marks:HideAll()
    wipe(waiting)
end

function module:OnOptionChanged()
    if self.enabled then
        refresh()
    end
end
