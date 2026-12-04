-- Vendors' Auto Sell Junk: sells the gray items in your bags when a merchant opens, and says in
-- chat what they sold for. Hold the Skip Key (Shift by default) while opening the merchant to skip
-- it. A module of its own (AutoSellJunk) up to 1.10.0.
local _, ns = ...

local format = string.format
local C_Container, C_Item = C_Container, C_Item
local GetNumBuybackItems, GetBuybackItemLink = GetNumBuybackItems, GetBuybackItemLink

local L = ns.L
local money = ns.Money
local Plural = ns.Text.Plural

local BUYBACK_SLOTS = 12 -- the merchant's buyback list holds this many; older sales fall off it

local module = ns.modules.Vendors:NewPart({
    key = "sellJunk", name = L.AUTOSELLJUNK_TITLE, description = L.AUTOSELLJUNK_DESC,
    section = L.AUTOSELLJUNK_TITLE,
}, {
    sellJunk = false,
    buybackOnly = true,
    sellJunkSkipKey = "shift",
    sellJunkChat = true,
})
module.presets = { developer = { enabled = true } }
module.quickToggle = "loot"
module.chatKey = "sellJunkChat"

-- Hold Shift to Skip was a checkbox, 0.8.4 and before, while this was the AutoSellJunk module (the
-- names it's saved under until layout 19's move).
ns.Migrate(1, function(db)
    local saved = db.modules or {}
    ns.Keys.MigrateShift(saved, "AutoSellJunk", "shiftSkips", "skipKey")
end)

module:AddOptions({
    {
        key = "buybackOnly",
        name = L.AUTOSELLJUNK_BUYBACK,
        description = L.AUTOSELLJUNK_BUYBACK_DESC,
        changed = "0.9.0",
    },
    ns.Keys.Option("sellJunkSkipKey", { name = L.SKIP_KEY, description = L.AUTOSELLJUNK_KEY_DESC, changed = "0.9.0" }),
    ns.ChatOption({ key = "sellJunkChat", description = L.AUTOSELLJUNK_CHAT_DESC }),
})

-- How many gray items can be sold without pushing anything else off the buyback list: the room
-- left beside the items there that aren't gray, so one sold by mistake stays buyable.
local function buybackRoom()
    local kept = 0
    for i = 1, (GetNumBuybackItems and GetNumBuybackItems() or 0) do
        local link = GetBuybackItemLink(i)
        local quality = link and C_Item.GetItemQualityByID(link)
        if quality ~= Enum.ItemQuality.Poor then
            kept = kept + 1
        end
    end
    return BUYBACK_SLOTS - kept
end

-- The line a visit says in chat: how many were sold and for how much, and how many were left for
-- want of room on the buyback list. Nil when there was no junk.
local function soldText(sold, total, left)
    if sold > 0 and left > 0 then
        return format(Plural(L.AUTOSELLJUNK_SOLD_FULL, sold), sold, money(total), left)
    elseif sold > 0 then
        return format(Plural(L.AUTOSELLJUNK_SOLD, sold), sold, money(total))
    elseif left > 0 then
        return format(Plural(L.AUTOSELLJUNK_FULL, left), left)
    end
end

-- The Settings page's example: made-up junk sold.
function module:example()
    return soldText(7, 1385, 0)
end

local function onMerchantShow()
    if ns.Keys.IsDown(module.db.sellJunkSkipKey) then
        return
    end
    local limit = module.db.buybackOnly and buybackRoom() or nil
    -- Past the limit, junk is counted instead of sold, so the player hears what was left.
    local sold, left, total = 0, 0, 0
    ns.Bags.Each(function(bag, slot, info) -- the reagent bag too
        if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue
            and not info.isLocked then
            if limit and sold >= limit then
                left = left + 1
            else
                local price = ns.Prices.Vendor(info.hyperlink) or 0
                total = total + price * (info.stackCount or 1)
                sold = sold + 1
                C_Container.UseContainerItem(bag, slot)
            end
        end
    end, true)
    local text = soldText(sold, total, left)
    if text then
        module:Print(text)
    end
end

function module:OnEnable()
    self:On("MERCHANT_SHOW", onMerchantShow)
end
