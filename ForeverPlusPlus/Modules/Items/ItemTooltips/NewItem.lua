-- Item Tooltips' New in Forever line: says so, just above the prices, on an item Classic never
-- had (ns.NewItems).
local _, ns = ...

local GREEN_FONT_COLOR = GREEN_FONT_COLOR

local L = ns.L
local ItemTooltip, NewItems = ns.ItemTooltip, ns.NewItems

local module = ns.modules.ItemTooltips:NewPart({
    key = "newItem", name = L.NEWITEM_TITLE, description = L.NEWITEM_DESC,
    section = L.SECTION_MORE_LINES, added = "1.9.0",
}, {
    newItem = false,
})
-- On the page's item tooltip: picking the part, or turning it on, shows an item Classic never had.
module.preview = { stage = "itemtooltip", start = { item = ns.Previews.ITEM.newItem } }

-- One word in Blizzard's green, as the game's own tags on an item are ("Heroic").
local function addLine(tooltip, data)
    if not module.enabled then
        return
    end
    if NewItems.Has(ItemTooltip.ItemID(data)) then
        local color = GREEN_FONT_COLOR
        tooltip:AddLine(L.NEWITEM_LINE, color.r, color.g, color.b)
    end
end

function module:OnEnable()
    -- The hook can't be removed; addLine checks the part is on.
    ItemTooltip.OnInfo(addLine, module)
end
