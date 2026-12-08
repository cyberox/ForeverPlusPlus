-- Vendors' Auto Sell Junk: sells the gray items in your bags when a merchant opens. Hold the Skip
-- Key (Shift by default) while opening the merchant to skip it. A module of its own (AutoSellJunk)
-- up to 1.10.0. It says nothing of what the junk sold for: the game's own receipt
-- (Blizzard_MoneyReceipt) says "You gained:" as the merchant closes, so ours only repeated it. It
-- says only what the game doesn't: junk left unsold for want of room on the buyback list.
local _, ns = ...

local format = string.format
local C_Container, C_Item = C_Container, C_Item
local GetNumBuybackItems, GetBuybackItemLink = GetNumBuybackItems, GetBuybackItemLink

local L = ns.L
local Plural = ns.Text.Plural

local BUYBACK_SLOTS = 12 -- the merchant's buyback list holds this many; older sales fall off it

local module = ns.modules.Vendors:NewPart({
    key = "sellJunk", name = L.AUTOSELLJUNK_TITLE, description = L.AUTOSELLJUNK_DESC,
    section = L.AUTOSELLJUNK_TITLE,
}, {
    sellJunk = false,
    buybackOnly = true,
    sellJunkSkipKey = "shift",
    sellJunkChat = "global",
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

-- The line a visit says in chat: how many were left for want of room on the buyback list. Nil
-- when none were.
local function leftText(left)
    if left > 0 then
        return format(Plural(L.AUTOSELLJUNK_FULL, left), left)
    end
end

-- The Settings page's example: made-up junk left unsold, the one thing it says (nil without Keep
-- Everything Buyable Back, which is what leaves junk unsold).
function module:example()
    return self.db.buybackOnly and leftText(3) or nil
end

local function onMerchantShow()
    if ns.Keys.IsDown(module.db.sellJunkSkipKey) then
        return
    end
    local limit = module.db.buybackOnly and buybackRoom() or nil
    -- Past the limit, junk is counted instead of sold, so the player hears what was left.
    local sold, left = 0, 0
    ns.Bags.Each(function(bag, slot, info) -- the reagent bag too
        if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue
            and not info.isLocked then
            if limit and sold >= limit then
                left = left + 1
            else
                sold = sold + 1
                C_Container.UseContainerItem(bag, slot)
            end
        end
    end, true)
    local text = leftText(left)
    if text then
        module:Print(text)
    end
end

function module:OnEnable()
    self:On("MERCHANT_SHOW", onMerchantShow)
end
