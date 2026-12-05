-- Auction House's Recipe Shopping (a module of its own, RecipeShopping, up to 1.10.0): beside the
-- auction house, the materials the recipes you track (the professions window's Track Recipe box)
-- still need, added up across recipes, less what you have as Blizzard's recipe tracker counts it (Lib/Professions.lua). Each row says how many are still needed and the
-- lowest price known, and has a Buy button; a click on the row searches Blizzard's Buy tab for it
-- by name, as typing it in the search box would (a Shift click links it in a chat box being typed
-- in instead: AuctionSearch.Click, as Quick Post's rows), and a right click keeps it off the list.
--
-- Buying takes two clicks, and nothing is bought without the second, on a box that shows the
-- real total first:
--   - A commodity (what most materials are): the first click asks the game for a price quote for
--     the amount (C_AuctionHouse.StartCommoditiesPurchase, restricted to a click), the answer
--     (COMMODITY_PRICE_UPDATED) puts the total in the box, and Buy Now confirms that quote
--     (ConfirmCommoditiesPurchase) while the game still holds it, as Blizzard's own buy dialog
--     does (Blizzard_AuctionHouseBuyDialog.lua, `forever` branch). A quote that changes before or
--     after Buy Now shows the new total and waits for another click.
--   - Anything else: the first click searches for the item (Lib/AuctionSearch.lua), the box shows
--     the cheapest auction someone else listed with a buyout, and Buy Now buys out that one
--     auction (PlaceBid with its buyout, restricted to a click), as Blizzard's Buy tab does.
-- Blizzard's own buy dialog and popups are never opened or called: the box is our own frame in
-- the dialog's border, a child of our panel, so it goes when the panel or the house does.
--
-- Materials a vendor sells (QuestieDB's item data, when it's installed) have Blizzard's vendor bag
-- on their icon's corner, out of the way of the name, price, and button, and a line saying so in
-- their tooltips; an option leaves them out.
--
-- The Recipes button lists the tracked recipes, each with Blizzard's number spinner (the one by
-- the professions window's Create All) for how many crafts to shop for: the list is what that many
-- still need. One craft is the default, so with nothing set the list is the tracker's. A count is
-- the player's own, kept per character, and forgotten when the recipe is untracked. Blizzard's
-- recipe tracker under the quest tracker counts to the same number (see The tracker).
local _, ns = ...

local L = ns.L

local ipairs, pairs, next, sort, format, time, min, abs, concat, wipe = ipairs, pairs, next, table.sort,
    string.format, time, math.min, math.abs, table.concat, wipe
local C_AuctionHouse, C_Item = C_AuctionHouse, C_Item
local CreateFrame, GetMoney, GameTooltip = CreateFrame, GetMoney, GameTooltip
local GREEN_FONT_COLOR, RED_FONT_COLOR = GREEN_FONT_COLOR, RED_FONT_COLOR

local Prices, Professions, QuestieDB = ns.Prices, ns.Professions, ns.QuestieDB
local AuctionPanel, AuctionSearch = ns.AuctionPanel, ns.AuctionSearch

local WIDTH = AuctionPanel.WIDTH
local ANSWER_WAIT = 10 -- seconds to wait for the game's answer to a quote or a purchase
local CHECK_AGE = 120 -- seconds a checked price and amount listed stay good
local CHECK_ATLAS = "common-icon-checkmark" -- Blizzard's check mark, beside a checked price
-- Blizzard's vendor bag, the icon the gossip window shows beside "Let me browse your goods"
-- (Interface\GossipFrame\VendorGossipIcon, a file ID Auto Gossip reads off gossip options on this
-- client). Build 1.60.1.71139's atlas table (UiTextureAtlasMember, wago.tools) has no vendor or
-- merchant atlas; its "banker" money bag would read as the bank.
local VENDOR_ICON = 132060
local VENDOR_SIZE = 16
local SPINNER = "NumericInputSpinnerTemplate" -- the professions window's Create All count

local module = ns.modules.AuctionHouse:NewPart({
    key = "recipeShopping", name = L.RECIPESHOPPING_TITLE, description = L.RECIPESHOPPING_DESC,
    section = L.RECIPESHOPPING_TITLE,
}, {
    recipeShopping = false,
    shopVendor = true, -- list materials a vendor sells (marked); false leaves them out
    shopHave = false, -- list materials the player has enough of too, after those to buy
    -- Data, not settings: [itemID] = true for each material kept off the list, per character.
    shopHidden = {},
    -- Data, not settings: [recipeID] = how many crafts to shop for, per character; none is one.
    crafts = {},
})
module.presets = { developer = { enabled = true } }
module.added = "1.10.0"
module.perCharacter = { shopHidden = true, crafts = true }

-- Its searches' owner in Lib/AuctionSearch.lua and its view's name in Lib/AuctionPanel.lua: the
-- part's own, since `module.name` is Auction House's, which Quick Post shares.
local OWNER = "RecipeShopping"

module:AddOptions({
    { key = "shopVendor", name = L.RECIPESHOPPING_VENDOR, description = L.RECIPESHOPPING_VENDOR_DESC,
        available = function() return QuestieDB.IsAvailable() end,
        needs = format(L.SETTINGS_NEEDS_ADDON, "QuestieDB") },
    { key = "shopHave", name = L.RECIPESHOPPING_HAVE_ALL, description = L.RECIPESHOPPING_HAVE_ALL_DESC,
        added = "2.0.0" },
})

module.notice = {
    { text = L.RECIPESHOPPING_LIMITS, description = L.RECIPESHOPPING_LIMITS_DESC },
    ns.Gamepad.LimitedNotice(), -- hiding a material is a right click
}

-- Probe: the tracked recipes and Mainline's auction house buying, which Forever has.
function module:IsAvailable()
    local tradeSkill = _G.C_TradeSkillUI
    return tradeSkill and tradeSkill.GetRecipesTracked and tradeSkill.GetRecipeSchematic
        and C_AuctionHouse and C_AuctionHouse.StartCommoditiesPurchase
        and C_AuctionHouse.ConfirmCommoditiesPurchase and C_AuctionHouse.CancelCommoditiesPurchase
        and C_AuctionHouse.PlaceBid and C_AuctionHouse.SendSearchQuery and true or false
end

-- State ----------------------------------------------------------------------------------------

local panel -- our view's content in the shared panel, once it's built
local parts = {} -- its summary, list, buttons, and buy box
local view -- our view of the shared panel
local open = false -- the auction house is open
local showing -- nil for the shopping list, or "hidden" or "recipes"
local checked = {} -- [itemID] = { at, price (false for none listed), available, commodity, results }
local failed = {} -- [itemID] = true when its last check got no answer
local rescan -- { done, total, items } while a rescan runs
---@class RecipeShoppingPurchase
---@field total number|nil the price the box shows, once known
---@field previous number|nil the total quoted before this one
---@field estimate number|nil what a fresh check said it would cost
---@field auctionID number|nil the auction a buyout takes

---@type RecipeShoppingPurchase|table|nil
local purchase -- what the buy box is buying, while it's up (see Buying)
local vendorSold = {} -- [itemID] = true or false, from QuestieDB
local answerTimer = ns.Frames.Timer(module)
local expiryTimer = ns.Frames.Timer(module)
local queueRefresh, refreshButtons, updateBox

local function freshCheck(itemID, now)
    local check = checked[itemID]
    if check and (now or time()) - check.at <= CHECK_AGE then
        return check
    end
    return nil
end

local function soldByVendor(itemID)
    if not QuestieDB.IsReady() then
        return false
    end
    local sold = vendorSold[itemID]
    if sold == nil then
        local item = QuestieDB.Item(itemID)
        sold = item and item.vendors and #item.vendors > 0 or false
        vendorSold[itemID] = sold
    end
    return sold
end

local function itemName(itemID)
    return C_Item.GetItemNameByID(itemID) or format(L.RECIPESHOPPING_ITEM, itemID)
end

-- By name, those the player has enough of (Materials You Have) after those to buy.
local function byName(a, b)
    if (a.need == 0) ~= (b.need == 0) then
        return b.need == 0
    elseif a.name ~= b.name then
        return a.name < b.name
    end
    return a.itemID < b.itemID
end

-- What's missing -------------------------------------------------------------------------------

local tracked = 0 -- reagent slots of tracked recipes when last read

-- Every material still short for the crafts asked for, by name, less those kept off the list (and
-- vendor ones, by option). With Materials You Have, those the player has enough of come after
-- them (`need` 0): nothing to buy, so no price.
local function shoppingList()
    local slots = Professions.TrackedReagents(module.db.crafts)
    tracked = #slots
    local list, now, hidden = {}, time(), module.db.shopHidden
    for _, entry in ipairs(Professions.Missing(slots, Professions.ReagentCount, module.db.shopHave)) do
        local itemID = entry.itemID
        entry.vendor = soldByVendor(itemID)
        if not hidden[itemID] and not (entry.vendor and not module.db.shopVendor) then
            entry.name = itemName(itemID)
            entry.icon = C_Item.GetItemIconByID(itemID)
            entry.quality = C_Item.GetItemQualityByID(itemID)
            if entry.need > 0 then
                local check = freshCheck(itemID, now)
                entry.check = check
                if check then
                    entry.price = check.price or nil
                else
                    entry.price, entry.seenAt = Prices.Auction(itemID)
                end
            end
            list[#list + 1] = entry
        end
    end
    sort(list, byName)
    return list
end

local function hiddenList()
    local list = {}
    for itemID in pairs(module.db.shopHidden) do
        list[#list + 1] = {
            itemID = itemID, hidden = true, name = itemName(itemID), icon = C_Item.GetItemIconByID(itemID),
            quality = C_Item.GetItemQualityByID(itemID),
        }
    end
    sort(list, byName)
    return list
end

-- The tracked recipes, each with how many crafts to shop for. Counts of recipes no longer tracked
-- go here too, in case one was untracked while the module was off.
local function recipeList()
    local recipes, crafts = Professions.TrackedRecipes(), module.db.crafts
    if next(crafts) then
        Professions.ForgetUntracked(crafts, recipes)
    end
    for _, recipe in ipairs(recipes) do
        recipe.crafts = Professions.CraftCount(crafts[recipe.recipeID]) or 1
    end
    return recipes
end

-- How many crafts -------------------------------------------------------------------------------
-- Blizzard's number spinner: the box with arrows either side that the professions window's Create
-- All count is (InputBoxTemplates.xml, `forever` branch). The box is 31 px wide, its left arrow 23
-- px and 6 px off its left edge, its right arrow 23 px against its right edge.

local SPINNER_LEFT, SPINNER_RIGHT = 29, 23 -- how far the arrows reach past the box's edges

local drawing = false -- a spinner is being set from what's saved, not by the player
local updateForm, rewriteTracker

local function craftsOf(recipeID)
    return Professions.CraftCount(module.db.crafts[recipeID]) or 1
end

-- One craft, the default, is kept as nothing.
local function setCrafts(recipeID, value)
    local count = Professions.CraftCount(value) or 1
    module.db.crafts[recipeID] = count > 1 and count or nil
    rewriteTracker()
end

local function showSpinnerTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.RECIPESHOPPING_CRAFTS)
    GameTooltip:AddLine(L.RECIPESHOPPING_CRAFTS_DESC, 1, 1, 1, true)
    GameTooltip:Show()
end

-- A spinner from 1 to MAX_CRAFTS, or nil on a client without the template. `onChange(value)` hears
-- only the player's changes: typing, the arrows, or the mouse wheel over it.
local function newSpinner(parent, onChange)
    if not ns.Frames.HasTemplate(SPINNER) then
        return nil
    end
    local spinner = CreateFrame("EditBox", nil, parent, SPINNER)
    spinner:SetMinMaxValues(1, Professions.MAX_CRAFTS)
    spinner:SetOnValueChangedCallback(function(_, value)
        if not drawing then
            onChange(value)
        end
    end)
    -- Our own frame's scripts: the box, and the template's frame over the arrows for the wheel.
    for _, part in ipairs({ spinner, spinner.MouseWheelCatcher, spinner.IncrementButton, spinner.DecrementButton }) do
        part:HookScript("OnEnter", function() showSpinnerTooltip(spinner) end)
        part:HookScript("OnLeave", GameTooltip_Hide)
    end
    return spinner
end

local function showSpinner(spinner, value)
    drawing = true
    spinner:SetValue(value)
    drawing = false
end

-- A recipe untracked, anywhere: its count goes, so tracking it again starts at one craft.
local function onTrackedChanged(_, recipeID, isTracked)
    if isTracked == false and recipeID then
        module.db.crafts[recipeID] = nil
    end
    updateForm()
end

-- The professions window: the count beside Blizzard's Track Recipe checkbox, while the recipe the
-- window shows is tracked. A child of the checkbox, so it goes wherever Blizzard hides the box
-- (the controller interface, a recipe that can't be tracked, someone else's recipes).
local formSpinner -- nil until the window has loaded, false on a client without the template
local formRecipeID -- the recipe Blizzard's form last showed

function updateForm()
    if not formSpinner then
        return
    end
    local tradeSkill = _G.C_TradeSkillUI
    local id = formRecipeID
    local tracked = module.enabled and id and tradeSkill and tradeSkill.IsRecipeTracked
        and (tradeSkill.IsRecipeTracked(id, false) or tradeSkill.IsRecipeTracked(id, true)) or false
    formSpinner:SetShown(tracked)
    if tracked then
        showSpinner(formSpinner, craftsOf(id))
    end
end

local function onFormInit(_, recipeInfo)
    formRecipeID = recipeInfo and recipeInfo.recipeID
    updateForm()
end

local function onProfessionsLoaded()
    local form = Professions.RecipeForm()
    local box = form and form.TrackRecipeCheckbox
    if not box then
        return
    end
    if formSpinner == nil then
        formSpinner = newSpinner(box, function(value)
            if formRecipeID then
                setCrafts(formRecipeID, value)
                queueRefresh()
            end
        end) or false
        if formSpinner then
            formSpinner:SetPoint("RIGHT", box, "LEFT", -(SPINNER_RIGHT + 10), 0)
            local label = formSpinner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            label:SetPoint("RIGHT", formSpinner, "LEFT", -(SPINNER_LEFT + 4), 0)
            label:SetTextColor((_G.LIGHTGRAY_FONT_COLOR or _G.GRAY_FONT_COLOR):GetRGB()) -- as Track Recipe's
            label:SetText(L.RECIPESHOPPING_CRAFTS)
            formSpinner:Hide()
        end
    end
    module:Hook(form, "Init", onFormInit)
    updateForm()
end

-- The tracker ----------------------------------------------------------------------------------
-- Blizzard's recipe tracker under the quest tracker (ProfessionsRecipeTracker,
-- Blizzard_ProfessionsRecipeTracker.lua on the `forever` branch) writes each tracked recipe's
-- materials for one craft, "3/5 Linen Cloth". For a recipe with a count above one, the same lines
-- say what that many crafts need, "3/50 Linen Cloth", so the tracker and the shopping list agree.
--
-- When: after each of the section's own updates (a hook on its Update, which the container
-- calls), and when a count changes. How: its blocks are keyed by recipe ID (negative for a
-- recraft) and a block's lines by the reagent slot's index in the recipe's schematic, so a line's
-- slot is read straight from the schematic and its text written again in Blizzard's own format
-- strings. Only slots the shopping list counts are touched (required, basic, an item, a fixed
-- quantity); the rest stay Blizzard's.
--
-- A material Blizzard ticked off for one craft but still short for the count gets the unfinished
-- look back: the dash for the check mark, the normal gray for the finished one. Blizzard sets a
-- line's dash and color only when its own style for the line changes, so those are put back from
-- the styles it keeps (line.dashStyle, Text.colorStyle) once we let go of a line. The text is
-- never made taller than the line Blizzard laid out: one that would wrap keeps Blizzard's.

local TRACKER_ADDON = "Blizzard_ObjectiveTracker"
local DASH_SHOWN = 1 -- OBJECTIVE_DASH_STYLE_SHOW (Blizzard_ObjectiveTrackerShared.lua)
local BASIC_REAGENT = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
local trackerOn = false -- the tracker's lines follow the counts
local rewritten = setmetatable({}, { __mode = "k" }) -- line -> true: one whose text is ours
local passed = {} -- line -> true: the lines of the pass under way

-- The dash and color Blizzard's own styles for the line say.
local function restoreLine(line)
    local text, dash = line.Text, line.Dash
    local style = text and text.colorStyle
    if type(style) == "table" and style.r then
        text:SetTextColor(style.r, style.g, style.b)
    end
    if dash then
        dash:SetShown(line.dashStyle == DASH_SHOWN)
    end
end

---Writes one tracker line for `times` crafts. False for a slot the shopping list doesn't count.
---@param line table one of a recipe block's lines
---@param slot table|nil its reagent slot's schematic
---@param times number
---@return boolean written
local function writeLine(line, slot, times)
    local text = line.Text
    local countFormat, lineFormat = _G.PROFESSIONS_TRACKER_REAGENT_COUNT_FORMAT, _G.PROFESSIONS_TRACKER_REAGENT_FORMAT
    if not (text and countFormat and lineFormat and type(slot) == "table" and slot.required
        and slot.reagentType == BASIC_REAGENT and not (slot.variableQuantities and #slot.variableQuantities > 0)) then
        return false
    end
    local first = slot.reagents and slot.reagents[1]
    local name = first and first.itemID and first.itemID ~= 0 and C_Item.GetItemNameByID(first.itemID)
    if not name then
        return false
    end
    local have = 0
    for _, reagent in ipairs(slot.reagents) do
        if reagent.itemID and reagent.itemID ~= 0 then
            have = have + Professions.ReagentCount(reagent.itemID)
        end
    end
    local one = slot.quantityRequired or 1
    local need = one * times
    text:SetText(format(lineFormat, format(countFormat, have, need), name))
    if times > 1 and text:GetStringHeight() > line:GetHeight() + 1 then
        need = one
        text:SetText(format(lineFormat, format(countFormat, have, need), name))
    end
    restoreLine(line)
    local done = have >= need
    if have >= one then -- Blizzard's look is the finished one
        if line.Icon then
            line.Icon:SetShown(done)
        end
        if not done then
            local normal = _G.OBJECTIVE_TRACKER_COLOR and _G.OBJECTIVE_TRACKER_COLOR.Normal
            if normal then
                text:SetTextColor(normal.r, normal.g, normal.b)
            end
            if line.Dash then
                line.Dash:Show()
            end
        end
    end
    return true
end

function rewriteTracker()
    local tracker, tradeSkill = _G.ProfessionsRecipeTracker, _G.C_TradeSkillUI
    if not (tracker and tracker.EnumerateActiveBlocks and tradeSkill and tradeSkill.GetRecipeSchematic) then
        return
    end
    tracker:EnumerateActiveBlocks(function(block)
        local id, lines = block.id, block.usedLines
        if type(id) ~= "number" or type(lines) ~= "table" then
            return
        end
        local recipeID, isRecraft = abs(id), id < 0
        local times = trackerOn and craftsOf(recipeID) or 1
        local schematic
        for key, line in pairs(lines) do
            -- A line of ours whose count went back to one is written once more, as Blizzard's.
            if times > 1 or rewritten[line] then
                schematic = schematic or tradeSkill.GetRecipeSchematic(recipeID, isRecraft)
                local slots = schematic and schematic.reagentSlotSchematics
                if writeLine(line, slots and slots[key], times) then
                    passed[line] = true
                    rewritten[line] = times > 1 or nil
                end
            end
        end
    end)
    -- A line the section freed, or one no longer ours to write, keeps our dash and color until
    -- something else styles it.
    for line in pairs(rewritten) do
        if not passed[line] then
            restoreLine(line)
            rewritten[line] = nil
        end
    end
    wipe(passed)
end

local function onTrackerLoaded()
    module:Hook(_G.ProfessionsRecipeTracker, "Update", rewriteTracker)
    rewriteTracker()
end

-- Whether an item is a commodity: what a check found, or the item key's info once it's loaded.
-- Stackable is the guess until then: a wrong guess only costs a failed quote, which checks it.
local function isCommodity(itemID)
    local check = checked[itemID]
    if check and check.commodity ~= nil then
        return check.commodity
    end
    local info = C_AuctionHouse.GetItemKeyInfo(C_AuctionHouse.MakeItemKey(itemID))
    if info then
        return info.isCommodity
    end
    local stack = C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)
    return (stack or 1) > 1
end

-- Checking prices ------------------------------------------------------------------------------

local function queued(itemID)
    return AuctionSearch.IsQueued(OWNER, itemID)
end

local function keepCheck(itemID, answer)
    checked[itemID] = { at = time(), price = answer.price, available = answer.available,
        commodity = answer.commodity, results = answer.results }
    if answer.price then
        Prices.Learn(itemID, answer.price)
    end
end

local function finishCheck(request, answer)
    local itemID = request.itemID
    if answer == nil then
        failed[itemID] = true
    else
        failed[itemID] = nil
        keepCheck(itemID, answer)
    end
    if rescan and rescan.items[itemID] then
        rescan.done = rescan.done + 1
        if rescan.done >= rescan.total then
            rescan = nil
        end
    end
    queueRefresh()
end

local function queueCheck(entry, first)
    AuctionSearch.Queue({ owner = OWNER, itemID = entry.itemID, done = finishCheck,
        sent = function() if refreshButtons then refreshButtons() end end }, first)
    if refreshButtons then
        refreshButtons()
    end
end

local function stopChecks()
    AuctionSearch.Stop(OWNER)
    rescan = nil
end

local function toggleRescan()
    if rescan then
        stopChecks()
        queueRefresh()
        return
    end
    if not open or showing then
        return
    end
    rescan = { done = 0, total = 0, items = {} }
    for _, entry in ipairs(shoppingList()) do
        if entry.need > 0 then
            rescan.items[entry.itemID] = true
            rescan.total = rescan.total + 1
            queueCheck(entry)
        end
    end
    if rescan and rescan.total == 0 then
        rescan = nil
    end
    queueRefresh()
end

-- Buying ---------------------------------------------------------------------------------------
-- `purchase` is { itemID, name, icon, quality, need, quantity, commodity, state, total, previous,
-- estimate, auctionID, note }, and `state` one of:
--   "waiting"  a quote (commodity) or a search (item) is out
--   "quoted"   the total is shown and Buy Now buys at it
--   "expired"  the game stopped holding a commodity's quote; Get Price asks again
--   "buying"   Buy Now was clicked and the answer is out
--   "failed"   it didn't work: `note` says why, and Get Price tries again

local BUY_OWNER = OWNER .. ":buy" -- the buy box's search, apart from the row checks

-- Blizzard's own purchase in progress: its buy dialog, or its buyout and bid popups.
local function blizzardBuying()
    local frame = _G.AuctionHouseFrame
    if frame and frame.BuyDialog and frame.BuyDialog:IsShown() then
        return true
    end
    local find = _G.StaticPopup_FindVisible
    return find and (find("BUYOUT_AUCTION") or find("BID_AUCTION")) and true or false
end

-- Why a Buy click can't go now, or nil.
local function buyBlocked(entry)
    if purchase then
        return L.RECIPESHOPPING_BUSY_BOX
    end
    if blizzardBuying() then
        return L.RECIPESHOPPING_BUSY_BLIZZARD
    end
    if not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return L.RECIPESHOPPING_BUSY
    end
    local check = entry and freshCheck(entry.itemID)
    if check and check.available == 0 then
        return L.RECIPESHOPPING_NONE_LISTED
    end
    return nil
end

-- No search goes out while a quote or a purchase of ours is out.
local function purchaseOut()
    return purchase ~= nil and (purchase.state == "buying" or (purchase.commodity and purchase.state == "waiting"))
end

local function setState(state, note)
    purchase.state, purchase.note = state, note
    answerTimer:Cancel()
    if state == "waiting" or state == "buying" then
        local mine = purchase
        answerTimer:Start(ANSWER_WAIT, function()
            if purchase == mine and (mine.state == "waiting" or mine.state == "buying") then
                setState("failed", L.RECIPESHOPPING_NO_ANSWER)
            end
        end)
    end
    if updateBox then
        updateBox()
    end
    if refreshButtons then
        refreshButtons()
    end
end

-- Takes the box down. A commodity quote that may still be held is let go (Blizzard's dialog does
-- the same each time it hides, held or not), unless Blizzard's own dialog has one up now: there's
-- one quote at a time, and cancelling would end theirs.
local function closePurchase()
    local was = purchase
    if not was then
        return
    end
    purchase = nil
    answerTimer:Cancel()
    AuctionSearch.Stop(BUY_OWNER)
    if was.commodity and not blizzardBuying() then
        C_AuctionHouse.CancelCommoditiesPurchase()
    end
    if parts.box and parts.box:IsShown() then
        parts.box:Hide()
    end
    if refreshButtons then
        refreshButtons()
    end
    queueRefresh()
end

local requestPrice

-- An item's search answered: the cheapest auction someone else listed with a buyout.
local function onItemAnswer(_, answer)
    local p = purchase
    if not (p and p.state == "waiting" and not p.commodity) then
        return
    end
    if not answer then
        setState("failed", L.RECIPESHOPPING_NO_ANSWER)
        return
    end
    keepCheck(p.itemID, answer)
    if answer.commodity then
        -- A commodity after all: its quote needs a click of its own.
        p.commodity = true
        p.quantity = min(p.need, answer.available)
        setState("failed", answer.available > 0 and L.RECIPESHOPPING_RETRY or L.RECIPESHOPPING_NONE_LISTED)
        return
    end
    local auction = AuctionSearch.Cheapest(answer.results)
    if not auction then
        setState("failed", L.RECIPESHOPPING_NONE_LISTED)
        return
    end
    p.auctionID, p.total, p.quantity = auction.auctionID, auction.buyoutAmount, auction.quantity
    setState("quoted")
end

-- Asks for the price: a commodity's quote, from a click (StartCommoditiesPurchase is restricted
-- to one), or an item's search. Every click on Get Price comes here.
function requestPrice()
    local p = purchase
    if not (p and open) or blizzardBuying() or not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return
    end
    p.total, p.auctionID = nil, nil
    if p.commodity then
        local check = freshCheck(p.itemID)
        p.estimate = nil
        if check and check.results then
            local filled, total = AuctionSearch.Cost(check.results, p.quantity)
            if filled == p.quantity then
                p.estimate = total
            end
        end
        setState("waiting")
        C_AuctionHouse.StartCommoditiesPurchase(p.itemID, p.quantity)
    else
        setState("waiting")
        AuctionSearch.Stop(BUY_OWNER)
        AuctionSearch.Queue({ owner = BUY_OWNER, itemID = p.itemID, commodity = false, done = onItemAnswer }, true)
    end
end

-- Buy Now: buys at the total the box shows, from the click.
local function buyNow()
    local p = purchase
    local total = p and p.total
    if not (p and open and p.state == "quoted" and total) or blizzardBuying()
        or GetMoney() < total or not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return
    end
    local auctionID = p.auctionID
    if p.commodity then
        setState("buying")
        C_AuctionHouse.ConfirmCommoditiesPurchase(p.itemID, p.quantity)
    elseif auctionID then
        setState("buying")
        C_AuctionHouse.PlaceBid(auctionID, total)
    end
end

-- The row's Buy button: opens the box for what's still needed, as many as a fresh check found
-- listed, and asks for the price in the same click.
local function startPurchase(entry)
    if not open or buyBlocked(entry) then
        return
    end
    local check = freshCheck(entry.itemID)
    local quantity = entry.need
    if check and check.available and check.available > 0 then
        quantity = min(quantity, check.available)
    end
    purchase = {
        itemID = entry.itemID, name = entry.name, icon = entry.icon, quality = entry.quality,
        need = entry.need, quantity = quantity, commodity = isCommodity(entry.itemID), state = "waiting",
    }
    parts.box:Show()
    requestPrice()
end

local function succeeded()
    checked[purchase.itemID] = nil -- the listings changed
    if _G.PlaySound and _G.SOUNDKIT and _G.SOUNDKIT.LOOT_WINDOW_COIN_SOUND then
        _G.PlaySound(_G.SOUNDKIT.LOOT_WINDOW_COIN_SOUND)
    end
    closePurchase()
end

-- The game's answers, heard while the house is open. Blizzard's own dialog takes the same events
-- for its purchase, so while it's up they're its, and our box goes.
local function onPriceUpdated(_, unitPrice, totalPrice)
    local p = purchase
    if not (p and p.commodity) or (p.state ~= "waiting" and p.state ~= "quoted" and p.state ~= "buying") then
        return
    end
    if blizzardBuying() then
        closePurchase()
        return
    end
    p.previous = p.total
    p.unit, p.total = unitPrice, totalPrice
    setState("quoted")
end

local function onPriceUnavailable()
    local p = purchase
    if p and p.commodity and (p.state == "waiting" or p.state == "buying") and not blizzardBuying() then
        -- Usually fewer listed than asked for: a check finds how many, and the next price asks for those.
        AuctionSearch.Queue({ owner = BUY_OWNER, itemID = p.itemID, done = function(_, answer)
            if purchase == p and answer then
                keepCheck(p.itemID, answer)
                if answer.available > 0 and answer.available < p.quantity then
                    p.quantity = answer.available
                end
                queueRefresh()
                if updateBox then
                    updateBox()
                end
            end
        end }, true)
        setState("failed", L.RECIPESHOPPING_UNAVAILABLE)
    end
end

local function onCommoditySucceeded()
    if purchase and purchase.commodity and purchase.state == "buying" then
        succeeded()
    end
end

local function onCommodityFailed()
    if purchase and purchase.commodity and purchase.state == "buying" then
        setState("failed", L.RECIPESHOPPING_FAILED)
    end
end

local function onItemPurchased(_, auctionID)
    if purchase and not purchase.commodity and purchase.state == "buying" and auctionID == purchase.auctionID then
        succeeded()
    end
end

local function onShowError()
    if purchase and not purchase.commodity and purchase.state == "buying" then
        setState("failed", L.RECIPESHOPPING_FAILED)
    end
end

-- The buy box ----------------------------------------------------------------------------------

local function boxOnUpdate(box, elapsed)
    box.since = (box.since or 0) + elapsed
    if box.since < 0.25 then
        return
    end
    box.since = 0
    local p = purchase
    if p and p.commodity and p.state == "quoted" and C_AuctionHouse.GetQuoteDurationRemaining
        and C_AuctionHouse.GetQuoteDurationRemaining() <= 0 then
        setState("expired", L.RECIPESHOPPING_EXPIRED)
    end
end

function updateBox()
    local box, p = parts.box, purchase
    if not (box and p) then
        return
    end
    box.icon:SetTexture(p.icon or 134400)
    local color = ns.Colors.Quality(p.quality)
    box.item:SetText(format(L.RECIPESHOPPING_BOX_ITEM, p.name, p.quantity))
    box.item:SetTextColor(color.r, color.g, color.b)

    local notes, red = {}, false
    if p.quantity < p.need and p.state ~= "failed" then
        notes[#notes + 1] = format(L.RECIPESHOPPING_ONLY_LISTED, p.quantity, p.need)
    end
    local primary, enabled = L.RECIPESHOPPING_BUY_NOW, false
    if p.state == "waiting" then
        box.total:SetText(L.RECIPESHOPPING_WAITING)
    elseif p.state == "buying" then
        box.total:SetText(ns.Money(p.total or 0))
        notes[#notes + 1] = L.RECIPESHOPPING_BUYING
    elseif p.state == "quoted" then
        local total = p.total or 0
        box.total:SetText(ns.Money(total))
        local before = p.previous or p.estimate
        if before and total > before then
            notes[#notes + 1] = format(L.RECIPESHOPPING_RAISED, ns.Money(total - before))
        end
        if GetMoney() < total then
            notes[#notes + 1] = L.RECIPESHOPPING_NO_MONEY
            red = true
        end
        enabled = total > 0 and GetMoney() >= total and C_AuctionHouse.IsThrottledMessageSystemReady()
            and not blizzardBuying()
    else -- expired, failed
        box.total:SetText("")
        notes[#notes + 1] = p.note
        red = p.state == "failed"
        primary = L.RECIPESHOPPING_GET_PRICE
        enabled = C_AuctionHouse.IsThrottledMessageSystemReady() and not blizzardBuying()
    end
    box.note:SetText(concat(notes, "\n"))
    if red then
        box.note:SetTextColor(RED_FONT_COLOR:GetRGB())
    else
        box.note:SetTextColor(_G.NORMAL_FONT_COLOR:GetRGB())
    end
    box.buy:SetText(primary)
    box.buy:SetEnabled(enabled)
    box:SetScript("OnUpdate", (p.commodity and p.state == "quoted") and boxOnUpdate or nil)
end

-- Our own box in the border of Blizzard's buy dialog (DialogBorderDarkTemplate), over our list.
local function buildBox(content)
    local box = ns.Frames.TemplateBox(content, "DialogBorderDarkTemplate")
    box:SetSize(WIDTH - 30, 132)
    box:SetPoint("CENTER", content, "CENTER", 0, 10)
    -- A strata of its own: a scroll list gives each row a higher frame level than the one before,
    -- so a long list's rows passed any level given here and took the box's clicks (GitHub #80).
    box:SetFrameStrata("DIALOG")
    box:EnableMouse(true)
    box:Hide()
    local bg = box:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetPoint("TOPLEFT", 6, -6)
    bg:SetPoint("BOTTOMRIGHT", -6, 6)
    bg:SetColorTexture(0, 0, 0, 0.85)

    box.icon = box:CreateTexture(nil, "ARTWORK")
    box.icon:SetSize(24, 24)
    box.icon:SetPoint("TOPLEFT", 16, -16)
    box.item = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    box.item:SetPoint("LEFT", box.icon, "RIGHT", 6, 0)
    box.item:SetPoint("RIGHT", -16, 0)
    box.item:SetJustifyH("LEFT")
    box.item:SetWordWrap(false)
    box.total = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    box.total:SetPoint("TOP", 0, -48)
    box.note = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    box.note:SetPoint("TOPLEFT", 16, -66)
    box.note:SetPoint("TOPRIGHT", -16, -66)
    box.note:SetJustifyH("CENTER")

    box.buy = ns.Frames.Button(box, L.RECIPESHOPPING_BUY_NOW, 104, function()
        if purchase and (purchase.state == "failed" or purchase.state == "expired") then
            requestPrice()
        else
            buyNow()
        end
    end)
    box.buy:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -3, 14)
    box.cancel = ns.Frames.Button(box, L.RECIPESHOPPING_CANCEL, 104, closePurchase)
    box.cancel:SetPoint("BOTTOMLEFT", box, "BOTTOM", 3, 14)
    -- The box goes with the panel, a tab switch, or the house: so does the purchase.
    box:SetScript("OnHide", closePurchase)
    parts.box = box
end

-- The panel ------------------------------------------------------------------------------------

local checkIcon

local function checkMark()
    if checkIcon == nil then
        checkIcon = ns.Frames.HasAtlas(CHECK_ATLAS) and format("|A:%s:0:0|a", CHECK_ATLAS) or false
    end
    return checkIcon
end

local function toggleHidden(entry)
    local hidden = module.db.shopHidden
    hidden[entry.itemID] = not hidden[entry.itemID] or nil
    queueRefresh()
end

local function addLine(label, value)
    GameTooltip:AddDoubleLine(label, value, 1, 1, 1, 1, 1, 1)
end

local function red(text)
    GameTooltip:AddLine(text, RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b, true)
end

-- The Buy button's tooltip: what the click will do, before it's clicked.
local function showBuyTooltip(button)
    local entry = button:GetParent().entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    if entry.hidden then
        GameTooltip:SetText(L.RECIPESHOPPING_UNHIDE_MENU)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetText(entry.name)
    addLine(format(L.PRICE_INFO_LINE, L.RECIPESHOPPING_NEED), entry.need)
    addLine(format(L.PRICE_INFO_LINE, L.RECIPESHOPPING_HAVE), entry.have)
    local now = time()
    local check = freshCheck(entry.itemID, now)
    if entry.price then
        addLine(format(L.PRICE_INFO_LINE, L.RECIPESHOPPING_LOWEST), ns.Money(entry.price))
    end
    if check then
        addLine(format(L.PRICE_INFO_LINE, L.RECIPESHOPPING_LISTED), check.available)
        addLine(format(L.PRICE_INFO_LINE, L.RECIPESHOPPING_CHECKED), ns.Text.Ago(now - check.at))
    elseif entry.seenAt then
        addLine(format(L.PRICE_INFO_LINE, L.RECIPESHOPPING_SEEN), Prices.AgeText(now - entry.seenAt))
    end
    if entry.recipes and #entry.recipes > 0 then
        GameTooltip:AddLine(format(L.RECIPESHOPPING_FOR, concat(entry.recipes, ", ")), 1, 1, 1, true)
    end
    if entry.vendor then
        GameTooltip:AddLine(L.RECIPESHOPPING_VENDOR_NOTE, 1, 1, 1, true)
    end
    if queued(entry.itemID) then
        GameTooltip:AddLine(L.RECIPESHOPPING_CHECKING, 1, 1, 1, true)
    elseif failed[entry.itemID] then
        red(L.RECIPESHOPPING_NO_ANSWER)
    end
    local reason = buyBlocked(entry)
    if reason then
        red(reason)
    else
        GameTooltip:AddLine(L.RECIPESHOPPING_HINT_BUY, GREEN_FONT_COLOR:GetRGB())
    end
    GameTooltip:Show()
end

local function onRowEnter(row)
    local entry = row.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if entry.recipeID then
        if entry.itemID then
            GameTooltip:SetItemByID(entry.itemID)
        else
            GameTooltip:SetText(entry.name)
        end
        GameTooltip:AddLine(L.RECIPESHOPPING_CRAFTS_DESC, 1, 1, 1, true)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetItemByID(entry.itemID)
    if entry.vendor and not entry.hidden then
        GameTooltip:AddLine(L.RECIPESHOPPING_VENDOR_NOTE, 1, 1, 1, true)
    end
    if entry.sample then -- the Settings page's: no click does anything there
        GameTooltip:Show()
        return
    end
    if not entry.hidden then
        GameTooltip:AddLine(L.RECIPESHOPPING_HINT_SEARCH, GREEN_FONT_COLOR:GetRGB())
    end
    GameTooltip:AddLine(entry.hidden and L.RECIPESHOPPING_HINT_UNHIDE or L.RECIPESHOPPING_HINT_HIDE,
        GREEN_FONT_COLOR:GetRGB())
    GameTooltip:Show()
end

local function onRowClick(row, button)
    local entry = row.entry
    if not entry or entry.recipeID then
        return
    end
    if button ~= "RightButton" then
        if open and not entry.hidden then
            AuctionSearch.Click(entry.itemID)
        end
        return
    end
    ns.Menus.Open(row, function(_, root)
        root:CreateTitle(entry.name)
        if not entry.hidden then
            root:CreateButton(L.RECIPESHOPPING_SEARCH_MENU, function()
                if open then
                    AuctionSearch.Browse(entry.itemID)
                end
            end)
        end
        root:CreateButton(entry.hidden and L.RECIPESHOPPING_UNHIDE_MENU or L.RECIPESHOPPING_HIDE_MENU, function()
            toggleHidden(entry)
        end)
    end)
end

local function onBuyClick(button)
    local entry = button:GetParent().entry
    if not entry then
        return
    end
    if entry.hidden then
        toggleHidden(entry)
    else
        startPurchase(entry)
    end
end

-- A row's parts and scripts. A sample's row (the Settings page's) shows its item's tooltip but
-- takes no click, and its count changes nothing that's kept.
local function buildRow(row, sample)
    row:SetScript("OnEnter", onRowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    if not sample then
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", onRowClick)
    end
    AuctionPanel.BuildRow(row, L.RECIPESHOPPING_BUY)
    -- On the icon's bottom right corner, where Blizzard's item buttons put a mark: nothing in the
    -- row's text can push it out of sight.
    row.vendor = row:CreateTexture(nil, "OVERLAY")
    row.vendor:SetSize(VENDOR_SIZE, VENDOR_SIZE)
    row.vendor:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 3, -3)
    row.vendor:SetTexture(VENDOR_ICON)
    row.vendor:Hide()
    if not sample then
        row.button:SetScript("OnClick", onBuyClick)
        row.button:SetScript("OnEnter", showBuyTooltip)
        row.button:SetScript("OnLeave", GameTooltip_Hide)
    end
    -- A recipe's count, in the button column: centered on it, the arrows reaching a little past.
    row.count = newSpinner(row, function(value)
        local entry = row.entry
        if entry and entry.recipeID and not sample then
            setCrafts(entry.recipeID, value)
            entry.crafts = craftsOf(entry.recipeID)
            row.info:SetText(format(ns.Text.Plural(L.RECIPESHOPPING_CRAFTS_INFO, entry.crafts), entry.crafts))
            updateForm()
        end
    end)
    if row.count then
        row.count:SetPoint("CENTER", row, "RIGHT",
            -4 - AuctionPanel.BUTTON_WIDTH / 2 + (SPINNER_LEFT - SPINNER_RIGHT) / 2, 0)
        row.count:Hide()
    end
end

local function updateBuyButton(row)
    local entry = row.entry
    if not entry or entry.recipeID then
        return
    end
    if entry.hidden then
        row.button:SetText(L.RECIPESHOPPING_UNHIDE)
        row.button:SetEnabled(true)
    else
        row.button:SetText(L.RECIPESHOPPING_BUY)
        row.button:SetEnabled(entry.sample or not buyBlocked(entry))
    end
    if GameTooltip:IsOwned(row.button) then
        showBuyTooltip(row.button)
    end
end

local function initRow(row, entry)
    if not row.icon then
        buildRow(row)
    end
    row.entry = entry
    row.icon:SetTexture(entry.icon or 134400) -- the question mark, while the item loads
    row.name:SetText(entry.name)
    if entry.recipeID then
        row.name:SetTextColor(_G.NORMAL_FONT_COLOR:GetRGB())
        row.vendor:Hide()
        row.button:Hide()
        row.info:SetText(format(ns.Text.Plural(L.RECIPESHOPPING_CRAFTS_INFO, entry.crafts), entry.crafts))
        if row.count then
            row.count:Show()
            showSpinner(row.count, entry.crafts)
        end
        return
    end
    local have = not entry.hidden and entry.need == 0 -- enough of it: nothing to buy
    row.button:SetShown(not have)
    if row.count then
        row.count:Hide()
    end
    local color = ns.Colors.Quality(entry.quality)
    row.name:SetTextColor(color.r, color.g, color.b)
    row.vendor:SetShown(entry.vendor and not entry.hidden or false)
    if have then
        AuctionPanel.SetInfo(row, ns.Colors.Text(GREEN_FONT_COLOR,
            format(L.RECIPESHOPPING_ROW_HAVE, entry.have, entry.required)))
        return
    elseif entry.hidden then
        row.info:SetText(L.RECIPESHOPPING_HIDDEN_INFO)
    else
        local text, short
        if entry.check and entry.check.available == 0 then
            text = format(L.RECIPESHOPPING_ROW_NONE, entry.need)
        elseif entry.price then
            text = format(L.RECIPESHOPPING_ROW_INFO, entry.need, ns.Money(entry.price))
            short = format(L.RECIPESHOPPING_ROW_INFO, entry.need, ns.MoneyShort(entry.price))
        else
            text = format(L.RECIPESHOPPING_ROW_NO_PRICE, entry.need)
        end
        local mark = entry.check and checkMark()
        if mark then
            text = text .. " " .. mark
            short = short and short .. " " .. mark
        end
        AuctionPanel.SetInfo(row, text, short)
    end
    updateBuyButton(row)
end

local function updateRescan()
    local button = parts.rescan
    AuctionPanel.FitButton(button, rescan and L.RECIPESHOPPING_STOP or L.RECIPESHOPPING_RESCAN, 72)
    button:SetEnabled(rescan ~= nil or not showing)
end

function refreshButtons()
    if panel and open then
        parts.scrollBox:ForEachFrame(updateBuyButton)
        updateRescan()
        updateBox()
    end
end

-- The shopping list's summary in a view's top row (`into`, the real view's parts or a sample's):
-- how many materials, and what those with a price cost in all.
local function shoppingSummary(into, list)
    local total, priced, short = 0, 0, 0
    for _, entry in ipairs(list) do
        if entry.need > 0 then
            short = short + 1
        end
        if entry.price then
            total = total + entry.price * entry.need
            priced = priced + 1
        end
    end
    if short > 0 then
        local first = format(ns.Text.Plural(L.RECIPESHOPPING_SUMMARY, short), short)
        into.setSummary(first, priced > 0 and format(L.RECIPESHOPPING_SUMMARY_TOTAL, ns.Money(total)) or nil)
    else
        into.setSummary()
    end
end

-- The bottom row under the shopping list: Recipes and Hidden, each with its count.
local function listButtons(into, recipes, hidden)
    AuctionPanel.FitButton(into.recipes, format(L.RECIPESHOPPING_RECIPES, recipes), 80)
    AuctionPanel.FitButton(into.toggle, format(L.RECIPESHOPPING_HIDDEN, hidden), 80)
    into.toggle:Show()
end

local function refresh()
    if not (panel and open and AuctionPanel.Shows(view)) then
        return
    end
    local recipes = recipeList()
    local list = showing == "hidden" and hiddenList() or showing == "recipes" and recipes or shoppingList()
    parts.scrollBox:SetDataProvider(_G.CreateDataProvider(list), _G.ScrollBoxConstants.RetainScrollPosition)
    local count = 0
    for _ in pairs(module.db.shopHidden) do
        count = count + 1
    end
    if showing == "hidden" then
        parts.setSummary(format(ns.Text.Plural(L.RECIPESHOPPING_HIDDEN_SUMMARY, #list), #list))
        parts.empty:SetText(#list == 0 and L.RECIPESHOPPING_HIDDEN_EMPTY or "")
    elseif showing == "recipes" then
        parts.setSummary(#list > 0 and format(ns.Text.Plural(L.RECIPESHOPPING_RECIPES_SUMMARY, #list), #list) or nil)
        parts.empty:SetText(#list == 0 and L.RECIPESHOPPING_EMPTY_UNTRACKED or "")
    else
        local soonest, now = nil, time()
        for _, entry in ipairs(list) do
            if entry.check then
                local left = entry.check.at + CHECK_AGE - now
                soonest = soonest and min(soonest, left) or left
            end
        end
        -- When a checked price goes stale, the row goes back to the price last seen.
        expiryTimer:Cancel()
        if soonest then
            expiryTimer:Start((soonest > 0 and soonest or 0) + 0.5, queueRefresh)
        end
        if rescan then
            parts.setSummary(format(L.RECIPESHOPPING_RESCANNING, rescan.done, rescan.total))
        else
            shoppingSummary(parts, list)
        end
        if #list > 0 then
            parts.empty:SetText("")
        elseif tracked == 0 then
            parts.empty:SetText(L.RECIPESHOPPING_EMPTY_UNTRACKED)
        else
            parts.empty:SetText(L.RECIPESHOPPING_EMPTY_DONE)
        end
    end
    -- The bottom row: Recipes and Hidden on the list, Back on the others.
    if showing then
        AuctionPanel.FitButton(parts.recipes, L.RECIPESHOPPING_BACK, 80)
        parts.toggle:Hide()
    else
        listButtons(parts, #recipes, count)
    end
    updateRescan()
end
queueRefresh = ns.Frames.Coalesce(refresh, 0.1, module)

local function showRescanTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.RECIPESHOPPING_RESCAN)
    GameTooltip:AddLine(L.RECIPESHOPPING_RESCAN_DESC, 1, 1, 1, true)
    if AuctionSearch.ListingsShown() then
        red(L.RECIPESHOPPING_CHECK_LISTINGS)
    end
    GameTooltip:Show()
end

-- A sample's row: built as a sample's the first time, then drawn as any row.
local function initSampleRow(row, entry)
    if not row.icon then
        buildRow(row, true)
    end
    initRow(row, entry)
end

-- The view's top row, list, and bottom row in `content`, kept in `into`: the real view's, or with
-- `sample` the Settings page's, whose buttons do nothing and which has no buy box.
local function buildContent(content, into, sample)
    local rescanButton, setTop = AuctionPanel.TopRow(content, L.RECIPESHOPPING_RESCAN,
        not sample and toggleRescan or nil)
    if not sample then
        rescanButton:SetScript("OnEnter", showRescanTooltip)
        rescanButton:SetScript("OnLeave", GameTooltip_Hide)
    end
    into.rescan, into.setSummary = rescanButton, setTop
    into.scrollBox, into.empty = AuctionPanel.List(content, sample and initSampleRow or initRow)

    -- The bottom row, in line with the top row, clear of the border: Recipes (Back off the list)
    -- and Hidden beside it.
    local recipes = ns.Frames.Button(content, nil, 80, not sample and function()
        showing = not showing and "recipes" or nil
        refresh()
    end or nil)
    recipes:SetPoint("BOTTOMLEFT", 11, 7)
    into.recipes = recipes
    local toggle = ns.Frames.Button(content, nil, 80, not sample and function()
        showing = "hidden"
        refresh()
    end or nil)
    toggle:SetPoint("LEFT", recipes, "RIGHT", 4, 0)
    into.toggle = toggle
end

local function build(content)
    buildContent(content, parts)
    buildBox(content)
    panel = content
end

-- The panel on the module's page: a second one, built as the real one is, with made-up tracked
-- recipes' materials at made-up prices, drawn by the real rows. One of them a vendor sells, which
-- Include Vendor Materials leaves out, and one with a price a check just found.
local SAMPLE_ROWS = 4
local SAMPLE_RECIPES, SAMPLE_HIDDEN = 2, 0
local SAMPLE = {
    { id = ns.Previews.ITEM.cloth, need = 12, have = 3, price = 140 },
    { id = ns.Previews.ITEM.bar, need = 6, have = 0, price = 2250, checked = 18 },
    { id = ns.Previews.ITEM.herb, need = 8, have = 2, price = 95 },
    { id = ns.Previews.ITEM.thread, need = 4, have = 0, price = 10, vendor = true },
}

-- The made-up list as Include Vendor Materials has it, by name as the real one is.
local function sampleList()
    local list, now = {}, time()
    for _, sample in ipairs(SAMPLE) do
        if not (sample.vendor and not module.db.shopVendor) then
            list[#list + 1] = {
                sample = true, itemID = sample.id, name = itemName(sample.id), need = sample.need,
                have = sample.have, price = sample.price, vendor = sample.vendor,
                icon = C_Item.GetItemIconByID(sample.id), quality = C_Item.GetItemQualityByID(sample.id),
                check = sample.checked and { at = now - sample.checked, price = sample.price, available = 40 },
            }
        end
    end
    sort(list, byName)
    return list
end

module.preview = {
    stage = "frame",
    side = true, -- a tall panel: beside the options where the page has the room
    build = function(parent)
        local shell = AuctionPanel.NewShell(parent)
        local ROW = AuctionPanel.ROW_HEIGHT
        -- As tall as the top row, SAMPLE_ROWS rows, and the bottom row (AuctionPanel.List).
        shell:SetHeight(AuctionPanel.TOP + ROW * (SAMPLE_ROWS + 1) + 2 + 6 + 34)
        if shell.CloseButton then
            shell.CloseButton:EnableMouse(false) -- it would hide the sample
        end
        AuctionPanel.SetTitle(shell, L.RECIPESHOPPING_TITLE)
        local content = CreateFrame("Frame", nil, shell)
        content:SetAllPoints(shell)
        shell.parts = {}
        buildContent(content, shell.parts, true)
        if C_Item.RequestLoadItemDataByID then
            for _, sample in ipairs(SAMPLE) do
                C_Item.RequestLoadItemDataByID(sample.id)
            end
        end
        return shell
    end,
    paint = function(stage)
        local into, list = stage.sample.parts, sampleList()
        into.scrollBox:SetDataProvider(_G.CreateDataProvider(list))
        into.empty:SetText("")
        shoppingSummary(into, list)
        listButtons(into, SAMPLE_RECIPES, SAMPLE_HIDDEN)
        AuctionPanel.FitButton(into.rescan, L.RECIPESHOPPING_RESCAN, 72)
    end,
}

-- Opening and closing --------------------------------------------------------------------------

local OPEN_EVENTS = {
    BAG_UPDATE_DELAYED = function() queueRefresh() end,
    TRACKED_RECIPE_UPDATE = function() queueRefresh() end,
    GET_ITEM_INFO_RECEIVED = function() queueRefresh() end,
    PLAYER_MONEY = function() refreshButtons() end,
    AUCTION_HOUSE_THROTTLED_SYSTEM_READY = function() refreshButtons() end,
    AUCTION_HOUSE_THROTTLED_MESSAGE_SENT = function() refreshButtons() end,
    COMMODITY_PRICE_UPDATED = onPriceUpdated,
    COMMODITY_PRICE_UNAVAILABLE = onPriceUnavailable,
    COMMODITY_PURCHASE_SUCCEEDED = onCommoditySucceeded,
    COMMODITY_PURCHASE_FAILED = onCommodityFailed,
    AUCTION_HOUSE_PURCHASE_COMPLETED = onItemPurchased,
    AUCTION_HOUSE_SHOW_ERROR = onShowError,
}

local function onQuestieReady()
    wipe(vendorSold)
    queueRefresh()
end

local function onOpen()
    open = true
    showing = nil
    for event, fn in pairs(OPEN_EVENTS) do
        module:On(event, fn)
    end
    AuctionSearch.Hold(BUY_OWNER, purchaseOut)
    QuestieDB.OnReady(onQuestieReady)
end

local function onClose()
    closePurchase()
    open = false
    stopChecks()
    AuctionSearch.Hold(BUY_OWNER, nil)
    expiryTimer:Cancel()
    for event, fn in pairs(OPEN_EVENTS) do
        module:Off(event, fn)
    end
end

view = {
    name = OWNER,
    title = L.RECIPESHOPPING_TITLE,
    order = 2,
    build = build,
    open = onOpen,
    close = onClose,
    refresh = refresh,
}

-- Blizzard's listings showing or going hold back checks; the queue looks again by itself, and a
-- tab change in the house also redraws our buttons.
local onTabChanged = ns.Frames.Coalesce(function()
    if open then
        refreshButtons()
        AuctionSearch.Poke()
    end
end, 0.1, module)

local function onLoaded()
    local frame = _G.AuctionHouseFrame
    if frame then
        module:Hook(frame, "SetDisplayMode", onTabChanged)
    end
end

function module:OnEnable()
    ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", onLoaded)
    ns.AddOns.WhenLoaded("Blizzard_Professions", onProfessionsLoaded)
    trackerOn = true
    ns.AddOns.WhenLoaded(TRACKER_ADDON, onTrackerLoaded)
    self:On("TRACKED_RECIPE_UPDATE", onTrackedChanged)
    AuctionPanel.Add(view)
end

function module:OnDisable()
    ns.AddOns.Cancel("Blizzard_AuctionHouseUI", onLoaded)
    ns.AddOns.Cancel("Blizzard_Professions", onProfessionsLoaded)
    ns.AddOns.Cancel(TRACKER_ADDON, onTrackerLoaded)
    trackerOn = false
    rewriteTracker() -- the lines go back to one craft
    if formSpinner then
        formSpinner:Hide()
    end
    QuestieDB.Cancel(onQuestieReady)
    AuctionPanel.Remove(view)
    onClose()
end

function module:OnOptionChanged(key)
    if (key == "shopVendor" or key == "shopHave") and open then
        queueRefresh()
    end
end
