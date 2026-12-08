-- Vendors' Auto Restock: at a merchant, buys more of the ammo in the ammo slot and of the reagents
-- the character's known spells use up (ns.Reagents), up to the amounts the player picks: only what
-- the merchant sells for gold, what fits in the bags (ns.Bags.Room), and no more than the Spend
-- Limit for the visit. Says in chat what it bought and what it cost, and what the limit or the
-- player's money left. Hold the Skip Key (Shift by default) while opening the merchant to skip it.
-- Never in combat: a merchant opened in combat is left alone, and combat starting stops it.
--
-- A merchant sells at most GetMerchantItemMaxStack of an item in one purchase, so it buys a lot at
-- a time, each once the one before has reached the bags, as Bulk Buy does, working out the next
-- lot from the bags as they are then: two items never count the same free slot. Each purchase is
-- noted with ns.Errors first, and a purchase the game refuses stops it until a reload. The ammo
-- slot may empty once its last shot is fired, so the ammo last seen there is kept for each
-- character, to buy more of it after running out.
local _, ns = ...

local format, concat, min, max, select, ipairs, next, tonumber, tostring = string.format, table.concat,
    math.min, math.max, select, ipairs, next, tonumber, tostring
local GetMoney, InCombatLockdown = GetMoney, InCombatLockdown
local C_Item, C_MerchantFrame = C_Item, C_MerchantFrame
local GetMerchantItemLink, GetMerchantItemMaxStack = GetMerchantItemLink, GetMerchantItemMaxStack
local BuyMerchantItem = BuyMerchantItem

local L = ns.L
local money = ns.Money
local Reagents = ns.Reagents

local module = ns.modules.Vendors:NewPart({
    key = "restock", name = L.RESTOCK_TITLE, description = L.RESTOCK_DESC,
    section = L.RESTOCK_TITLE,
}, {
    restock = false,
    restockAmmo = true,
    restockAmmoCount = 1000, -- arrows or bullets to carry: five stacks
    restockReagents = true,
    restockStacks = 1, -- full stacks of each reagent to carry
    restockLimit = "100000", -- copper one visit may spend; "0" is no limit
    restockSkipKey = "shift",
    restockChat = "global",
    restockLast = {}, -- data, per character: { ammo = the item ID last seen in the ammo slot }
})
module.added = "2.0.0"
module.quickToggle = "loot"
module.chatKey = "restockChat"
module.perCharacter = { restockLast = true }
module.notice = {
    { text = L.NOTICE_OUT_OF_COMBAT, description = L.RESTOCK_NOTICE_DESC },
}

module:AddOptions({
    {
        key = "restockAmmo", name = L.RESTOCK_AMMO, description = L.RESTOCK_AMMO_DESC,
        slider = "restockAmmoCount",
    },
    {
        key = "restockAmmoCount", name = L.RESTOCK_AMMO_COUNT, description = L.RESTOCK_AMMO_COUNT_DESC,
        requires = "restockAmmo", min = 200, max = 4000, step = 200, format = "%d",
    },
    {
        key = "restockReagents", name = L.RESTOCK_REAGENTS, description = L.RESTOCK_REAGENTS_DESC,
        slider = "restockStacks",
    },
    {
        key = "restockStacks", name = L.RESTOCK_STACKS, description = L.RESTOCK_STACKS_DESC,
        requires = "restockReagents", min = 1, max = 5, step = 1,
        format = function(value)
            return format(ns.Text.Plural(L.RESTOCK_STACKS_VALUE, value), value)
        end,
    },
    {
        key = "restockLimit", name = L.RESTOCK_LIMIT, description = L.RESTOCK_LIMIT_DESC,
        choices = {
            { "10000", money(10000) },
            { "50000", money(50000) },
            { "100000", money(100000) },
            { "500000", money(500000) },
            { "0", L.RESTOCK_LIMIT_NONE },
        },
    },
    ns.Keys.Option("restockSkipKey", { name = L.SKIP_KEY, description = L.RESTOCK_KEY_DESC }),
    ns.ChatOption({ key = "restockChat", description = L.RESTOCK_CHAT_DESC }),
})

local WAIT = 5 -- seconds a lot may take to reach the bags before buying stops
local GAP = 0.2 -- seconds between one lot arriving and buying the next
local NOTE = "Auto Restock: BuyMerchantItem" -- for ns.Errors

local timer = ns.Frames.Timer(module)
local run -- this visit's buying: { wants, at, budget, spent, broke, pending, before, cost }
local visit -- "waiting" while a merchant is open and nothing is bought yet, "done" once it started
-- (or was skipped), nil while no merchant is open
local refused -- the game refused a purchase: none until a reload

-- Chat lines ---------------------------------------------------------------------------------------

-- "[Rune of Teleportation] x10, [Jagged Arrow] x1000" for `items`, each { link, count }.
local function listText(items)
    local parts = {}
    for i, item in ipairs(items) do
        local count = item.count or 1
        parts[i] = count > 1 and format(L.RESTOCK_COUNT, item.link, count) or item.link
    end
    return concat(parts, ", ")
end

-- The lines a visit says: what was bought for how much, and what the Spend Limit or the player's
-- money left (`held`, with `broke` true when it was the money). Nil each when there's nothing.
local function visitText(bought, spent, held, broke)
    local line, heldLine
    if #bought > 0 then
        line = format(L.RESTOCK_BOUGHT, listText(bought), money(spent))
    end
    if #held > 0 then
        heldLine = format(broke and L.RESTOCK_NO_MONEY or L.RESTOCK_LIMIT_LEFT, listText(held))
    end
    return line, heldLine
end

local ARCANE_POWDER = ns.GameData.Item(17020, "Arcane Powder")
local ROUGH_ARROW = ns.GameData.Item(2512, "Rough Arrow")

-- The Settings page's example: made-up reagents and ammo bought, once the client has the items.
function module:example()
    local powder, arrow = ns.Previews.ItemLink(ARCANE_POWDER), ns.Previews.ItemLink(ROUGH_ARROW)
    if not (powder and arrow) then
        return nil
    end
    return (visitText({ { link = arrow, count = 1000 }, { link = powder, count = 20 } }, 22000, {}))
end

-- The merchant ---------------------------------------------------------------------------------------

-- The item at a merchant slot when it can be bought with gold: its ID, link, how many come in one
-- purchase, the most one purchase takes, what one purchase costs, and how many purchases the
-- merchant has left (-1 for no limit).
local function slotInfo(index)
    local info = C_MerchantFrame and C_MerchantFrame.GetItemInfo and C_MerchantFrame.GetItemInfo(index)
    if not (info and info.isPurchasable) or info.hasExtendedCost then
        return nil
    end
    local link = GetMerchantItemLink and GetMerchantItemLink(index)
    local itemID = _G.GetMerchantItemID and _G.GetMerchantItemID(index)
        or (link and C_Item.GetItemInfoInstant(link))
    if not ns.IsNumber(itemID) then
        return nil
    end
    local bundle = info.stackCount and info.stackCount > 0 and info.stackCount or 1
    local lot = GetMerchantItemMaxStack and GetMerchantItemMaxStack(index) or bundle
    return {
        index = index, itemID = itemID, link = link, bundle = bundle,
        lot = max(lot - lot % bundle, bundle), price = info.price or 0,
        available = info.numAvailable or -1,
    }
end

-- The merchant's items by ID, the first slot of each.
local function merchantItems()
    local items = {}
    for index = 1, (_G.GetMerchantNumItems and _G.GetMerchantNumItems() or 0) do
        local item = slotInfo(index)
        if item and not items[item.itemID] then
            items[item.itemID] = item
        end
    end
    return items
end

-- What to buy -------------------------------------------------------------------------------------

-- The ammo to carry more of: what's in the ammo slot now, else what was last, while the ranged
-- weapon fires ammo.
local function ammoItem()
    if not ns.Ammo.UsesAmmo() then
        return nil
    end
    local itemID = select(2, ns.Ammo.Count())
    local last = module.db.restockLast
    if itemID then
        last.ammo = itemID
    end
    return itemID or last.ammo
end

-- What this visit could buy, in order: the ammo first, then each reagent, each { itemID, target }
-- for one the merchant sells.
local function wants(items)
    local db, list = module.db, {}
    local ammo = db.restockAmmo and ammoItem()
    if ammo and items[ammo] then
        list[#list + 1] = { itemID = ammo, target = db.restockAmmoCount }
    end
    if db.restockReagents then
        for _, reagent in ipairs(Reagents.Needed()) do
            local stack = reagent.sold and items[reagent.itemID] and Reagents.StackSize(reagent.itemID)
            if stack then
                list[#list + 1] = { itemID = reagent.itemID, target = stack * db.restockStacks }
            elseif reagent.sold and items[reagent.itemID] and C_Item.RequestLoadItemDataByID then
                C_Item.RequestLoadItemDataByID(reagent.itemID) -- its stack size is there next visit
            end
        end
    end
    return list
end

-- Buying ------------------------------------------------------------------------------------------

-- An item's link for the chat line: the merchant's, else the game's, else its name or ID.
local function linkOf(want)
    local link = want.link or (C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(want.itemID)))
    if ns.IsText(link, true) then
        return link
    end
    local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(want.itemID)
    return ns.IsText(name, true) and name or tostring(want.itemID)
end

local function finish()
    timer:Cancel()
    if not run then
        return
    end
    local bought, held = {}, {}
    for _, want in ipairs(run.wants) do
        if want.bought > 0 then
            bought[#bought + 1] = { link = linkOf(want), count = want.bought }
        end
        if want.held then
            held[#held + 1] = { link = linkOf(want) }
        end
    end
    local line, heldLine = visitText(bought, run.spent, held, run.broke)
    run = nil
    if line then
        module:Print(line)
    end
    if heldLine then
        module:Print(heldLine)
    end
end

-- Buys the next lot: of the want at `run.at`, worked out from the bags and the merchant as they
-- are now, or the next want once that one has all it needs.
local function nextLot()
    if not run or refused or InCombatLockdown() then
        finish()
        return
    end
    local want = run.wants[run.at]
    if not want then
        finish()
        return
    end
    local item = slotInfo(want.index)
    if not (item and item.itemID == want.itemID) then -- the merchant's list changed
        run.at = run.at + 1
        nextLot()
        return
    end
    local stack = Reagents.StackSize(item.itemID) or item.bundle
    local cash = GetMoney()
    local budget = run.budget and min(run.budget - run.spent, cash) or cash
    local items, _, short = Reagents.ToBuy({
        have = Reagents.Count(item.itemID) or 0, target = want.target,
        room = ns.Bags.Room(item.itemID, stack), bundle = item.bundle, price = item.price,
        budget = budget, available = item.available,
    })
    if short then
        want.held = true
        run.broke = not run.budget or cash < run.budget - run.spent
    end
    local amount = min(items, item.lot)
    if amount <= 0 then
        run.at = run.at + 1
        nextLot()
        return
    end
    want.link = ns.IsText(item.link, true) and item.link or want.link
    run.pending, run.before = amount, Reagents.Count(item.itemID) or 0
    run.cost = amount / item.bundle * item.price
    ns.Errors.Note(NOTE)
    BuyMerchantItem(item.index, amount)
    timer:Start(WAIT, finish)
end

-- A lot arrived once the bags hold that many more of the item.
local function onBagUpdate()
    local want = run and run.pending and run.wants[run.at]
    if not want or (Reagents.Count(want.itemID) or 0) - run.before < run.pending then
        return
    end
    want.bought = want.bought + run.pending
    run.spent = run.spent + run.cost
    run.pending = nil
    timer:Start(GAP, nextLot)
end

-- The game refused the purchase just made: it stops here, and buys nothing more until a reload.
local function onRefused(_, addon)
    if run and run.pending and ns.Errors.Refused(addon, NOTE) then
        refused = true
        run.pending = nil
        finish()
    end
end

local function start()
    if visit ~= "waiting" or refused or InCombatLockdown() then
        return
    end
    local items = merchantItems()
    if not next(items) then
        return -- the merchant's list isn't there yet: MERCHANT_UPDATE tries again
    end
    visit = "done"
    local list = wants(items)
    if #list == 0 then
        return
    end
    for _, want in ipairs(list) do
        local item = items[want.itemID]
        want.index, want.bought = item.index, 0
        want.link = ns.IsText(item.link, true) and item.link or nil
    end
    local limit = tonumber(module.db.restockLimit) or 0
    run = { wants = list, at = 1, budget = limit > 0 and limit or nil, spent = 0 }
    nextLot()
end

local function onMerchantShow()
    visit = ns.Keys.IsDown(module.db.restockSkipKey) and "done" or "waiting"
    start()
end

local function onMerchantClosed()
    visit = nil
    finish()
end

-- An error while a lot is on its way ("Inventory is full", "You don't have enough money") stops it.
local function onError()
    if run and run.pending then
        run.pending = nil
        finish()
    end
end

-- Turning off ends a visit's buying: its events and timer stop with the part.
function module:OnEnable()
    visit, run = nil, nil
    self:On("MERCHANT_SHOW", onMerchantShow)
    self:On("MERCHANT_UPDATE", start)
    self:On("MERCHANT_CLOSED", onMerchantClosed)
    self:On("BAG_UPDATE_DELAYED", onBagUpdate)
    self:On("UI_ERROR_MESSAGE", onError)
    self:On("PLAYER_REGEN_DISABLED", finish)
    self:On("ADDON_ACTION_BLOCKED", onRefused)
    self:On("ADDON_ACTION_FORBIDDEN", onRefused)
end

function module:OnDisable()
    run, visit = nil, nil
end
