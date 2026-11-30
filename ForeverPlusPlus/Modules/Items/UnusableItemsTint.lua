-- Unusable Items Tint: tints red the icons of items you can't use, in your bags, the bank, at
-- merchants, in the auction house, and in the loot window and loot rolls, the way Blizzard tints
-- them in a merchant's list.
--
-- "Can't use" is what the game's own item tooltip says: any line in Blizzard's red, such as a
-- class, armor or weapon type, level, profession skill, or reputation you don't have. That
-- covers more than C_PlayerInfo.CanUseItem, which doesn't say whether it checks level. "Already
-- known" is red too but left out: that's Already Known's mark, not "can't use". A recipe is
-- judged by its own lines only, not those of the item it makes.
--
-- The tint is our own texture over the icon, multiplying it (MOD blend), so it looks like
-- Blizzard's red vertex color without touching the icon: bags set the icon's color themselves
-- on every cooldown update, which would wipe a color we set.
--
-- Bandages: for the minute after a bandage the player can't be bandaged again (Recently Bandaged),
-- yet nothing in the game says a bandage can't be used: C_Item.IsUsableItem and the action
-- button's IsUsableAction don't look at the debuff, so Blizzard's button stays white. With the
-- Bandages option, bandages on the action bars (and in the bags, with Bags on) get the same red
-- while the player has it. Only the player's own aura is read (Consumables.Bandaged), on
-- UNIT_AURA for "player" when an aura was added or taken off, so it costs one aura lookup per
-- such change and nothing between. In combat, while auras are secret, the read gives nothing: the
-- tint stays as it was, comes off at the time it wears off when that was read, and is checked
-- again as combat ends. A bandage on a friendly target bandages them, not you; the tint only says
-- whether you can be.
local _, ns = ...

local _G, wipe, select, pairs, max = _G, wipe, select, pairs, math.max
local C_Item, GetTime = C_Item, GetTime

local L = ns.L
local ItemButtons, ActionButtons, Consumables = ns.ItemButtons, ns.ActionButtons, ns.Consumables

local module = ns.NewModule("UnusableItemsTint", L.UNUSABLEITEMSTINT_DESC, {
    enabled = true,
    bandages = true,
    bags = true,
    bank = true,
    merchant = true,
    auction = false,
    loot = false,
})
module.title = L.UNUSABLEITEMSTINT_TITLE
module.category = "items"
module.added = "0.8.0"

module.options = {
    { key = "bandages", name = L.UNUSABLEITEMSTINT_BANDAGES, description = L.UNUSABLEITEMSTINT_BANDAGES_DESC,
        added = "1.11.0" },
    ItemButtons.PlaceOption("bags", { description = L.UNUSABLEITEMSTINT_BAGS_DESC }),
    ItemButtons.PlaceOption("bank", { description = L.UNUSABLEITEMSTINT_BANK_DESC }),
    ItemButtons.PlaceOption("merchant", { description = L.UNUSABLEITEMSTINT_MERCHANT_DESC }),
    ItemButtons.PlaceOption("auction", { description = L.UNUSABLEITEMSTINT_AUCTION_DESC, added = "0.9.0" }),
    ItemButtons.PlaceOption("loot", { description = L.UNUSABLEITEMSTINT_LOOT_DESC, added = "0.9.0" }),
}

local TINT = { 0.9, 0, 0 } -- Blizzard's merchant tint for an item you can't use

-- Is it usable ------------------------------------------------------------------------------------

local RECIPE = 9 -- Enum.ItemClass.Recipe

-- A recipe's tooltip has the item it makes inside it, from a blank line after the recipe's name
-- to its "Use: Teaches you how to craft" line; the recipe's reagents and "Requires
-- Blacksmithing (85)" come after. That item's armor type or level in red says nothing about
-- whether you can learn the recipe, so those lines are skipped.
local function isBlank(text)
    return ns.IsReadable(text) and text == ""
end

local function isUse(text)
    local use = _G.ITEM_SPELL_TRIGGER_ONUSE
    return use and ns.IsText(text) and text:sub(1, #use) == use or false
end

-- True when a line is red, false when none is, nil while the game has no tooltip for the item
-- yet (not cached), so that isn't taken for "usable".
local function tooltipUnusable(link)
    local lines = ItemButtons.TooltipLines(link)
    if not lines then
        return nil
    end
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(link)
    local recipe = classID == RECIPE
    local crafted = false -- inside a recipe's crafted item
    local alreadyKnown = _G.ITEM_SPELL_KNOWN
    for i = 2, #lines do -- line 1 is the name, in its quality color
        local line = lines[i]
        local text = line.leftText
        if recipe then
            if isUse(text) then
                crafted = false
            elseif isBlank(text) then
                crafted = true
            end
        end
        if not crafted and not (alreadyKnown and ns.IsReadable(text) and text == alreadyKnown)
            and ItemButtons.IsRedLine(line) then
            return true
        end
    end
    return false
end

-- The lookups' own row on the Profiler page: reading an item's tooltip is the costly part.
local Profiler = ns.Profiler
local PART_LOOKUP = Profiler.Part(module, L.UNUSABLEITEMSTINT_PART_LOOKUP)

local results = {} -- itemID -> true (can't use) or false, until the player changes
local waiting = {} -- itemID -> true while the game has no tooltip for it yet

---Whether an item link is one the player can't use. False for no item, or one not loaded yet.
local function unusable(link)
    if not link then
        return false
    end
    local itemID = C_Item.GetItemInfoInstant(link)
    if not itemID then
        return false
    end
    local result = results[itemID]
    if result == nil then
        result = Profiler.Call(PART_LOOKUP, tooltipUnusable, link)
        results[itemID] = result
        if result == nil then
            waiting[itemID] = true
        end
    end
    return result or false
end

-- Tints -----------------------------------------------------------------------------------------

local tints = ItemButtons.Overlays(function(icon)
    return ItemButtons.Tint(icon, TINT)
end)

-- Bags, bank, merchants, the auction house, loot, and loot rolls -----------------------------------

-- Whether Blizzard already tints this merchant item red, so ours isn't laid on top of it.
local function blizzardTinted(index)
    local info = _G.C_MerchantFrame and _G.C_MerchantFrame.GetItemInfo
        and _G.C_MerchantFrame.GetItemInfo(index)
    return info and (info.isPurchasable == false or info.isUsable == false)
end

-- Whether the player has Recently Bandaged, as last read, and when it wears off when known.
local bandaged, bandagedUntil = false, nil

-- Whether bandages get the tint now.
local function bandagesTinted()
    return bandaged and module.db.bandages
end

-- `a` is the merchant's item index, the auction row's item ID, or the loot slot (ItemButtons.Walk).
local walk = ItemButtons.Walk(module, function(icon, link, place, a)
    if not link then
        -- An empty slot, a place that's off, or the buyback tab, whose items Blizzard tints itself.
        tints:Set(icon, false)
        return
    end
    if place == "bags" and bandagesTinted() and Consumables.IsBandage(link) then
        tints:Set(icon, true)
        return
    end
    if place == "merchant" then
        link = not blizzardTinted(a) and link
    elseif place == "auction" then
        link = a and "item:" .. a -- usable is the item's, whatever its random suffix
    elseif place == "loot" then
        -- Blizzard tints a slot you can't loot (locked) red itself, so ours isn't laid on top of it.
        local locked = a and _G.GetLootSlotInfo and select(6, _G.GetLootSlotInfo(a))
        link = not locked and link
    end
    tints:Set(icon, link and unusable(link))
end)

-- Bandages on the action bars --------------------------------------------------------------------

-- The same red as the bags' over the button's icon, multiplying it. A mark is made out of combat
-- only (Lib/ActionButtons.lua), so every button holding a bandage gets one as the bars change, and
-- in combat only showing or hiding it is left.
local marks = ActionButtons.Marks(function(frame)
    local button = frame:GetParent()
    local icon = button.icon or button.Icon
    frame.tint = frame:CreateTexture(nil, "OVERLAY")
    frame.tint:SetColorTexture(TINT[1], TINT[2], TINT[3])
    frame.tint:SetBlendMode("MOD")
    frame.tint:SetAllPoints(icon or frame)
end)

-- Whether a button's slot holds a bandage: the item itself, or a macro showing it.
local function holdsBandage(button)
    local kind, id, subType = ActionButtons.Content(button)
    if kind == "macro" then
        return ns.IsReadable(subType) and subType == "item" and Consumables.IsBandage(id)
    end
    return kind == "item" and Consumables.IsBandage(id)
end

local function markButton(button)
    local bandage = holdsBandage(button)
    local frame = bandage and marks.Get(button) or marks.Find(button)
    if frame then
        frame:SetShown(bandage and bandagesTinted() or false)
    end
end

local listening -- whether the Bandages option's events are on (below)

-- Both sets of bars, the controller interface's too, so their marks are made out of combat.
local markBars = ns.Frames.Coalesce(function()
    if listening then
        ActionButtons.Each(markButton, true)
    end
end, nil, module)

-- The debuff ------------------------------------------------------------------------------------

local expiry = ns.Frames.Timer(module)
local check

local function setBandaged(on, untilTime)
    bandagedUntil = on and untilTime or nil
    if on and untilTime then
        -- Comes off when it wears off, even if combat keeps the aura from being read then.
        expiry:Start(max(untilTime - GetTime(), 0) + 0.1, check)
    else
        expiry:Cancel()
    end
    if on == bandaged then
        return
    end
    bandaged = on
    markBars()
    walk:Refresh()
end

-- Reads the debuff. While it can't be read, the last answer stands, unless its time is up.
function check()
    local on, untilTime = Consumables.Bandaged()
    if on == nil then
        if bandaged and bandagedUntil and GetTime() >= bandagedUntil then
            setBandaged(false)
        end
        return
    end
    setBandaged(on, untilTime)
end

-- Whether an aura update can have added or taken off the debuff: a full update, or one that adds
-- or removes an aura. Most updates only change an aura's time or stacks. One that can't be read
-- counts.
local function matters(info)
    if not ns.IsReadable(info) or not info then
        return true
    end
    local full, added, removed = info.isFullUpdate, info.addedAuras, info.removedAuraInstanceIDs
    if not (ns.IsReadable(full) and ns.IsReadable(added) and ns.IsReadable(removed)) then
        return true
    end
    return full or (bandaged and removed or not bandaged and added) and true or false
end

local function onAura(_, _, info)
    if matters(info) then
        check()
    end
end

-- Combat's end: the debuff can be read again, and a button paged in combat can get its mark.
local function onCombatEnd()
    check()
    markBars()
end

local BAR_EVENTS = { "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
    "UPDATE_SHAPESHIFT_FORM" }

local function stopBandages()
    listening = false
    expiry:Cancel()
    bandaged, bandagedUntil = false, nil
    marks.HideAll()
end

-- Listens only while the Bandages option is on: the player's auras, the bars, and combat's end.
-- Core stops these by itself as the module turns off.
local function syncBandages()
    local on = module.enabled and module.db.bandages and true or false
    if on == listening then
        return
    end
    if on then
        listening = true
        module:OnUnit("UNIT_AURA", { "player" }, onAura)
        for _, event in pairs(BAR_EVENTS) do
            if ns.HasEvent(event) then
                module:On(event, markBars)
            end
        end
        module:On("PLAYER_REGEN_ENABLED", onCombatEnd)
        ActionButtons.Watch(module, markBars) -- the controller interface's bars changing page
        check()
        markBars()
    else
        module:Off("UNIT_AURA", onAura)
        for _, event in pairs(BAR_EVENTS) do
            module:Off(event, markBars)
        end
        module:Off("PLAYER_REGEN_ENABLED", onCombatEnd)
        stopBandages()
        walk:Refresh()
    end
end

-- Module ----------------------------------------------------------------------------------------

local function refresh()
    walk:Refresh()
end

local forget

-- Leveling, training, and skill-ups only ever make an item usable, so only the "can't use"
-- answers can be wrong now. Forgetting just those spares a tooltip read per item on every skill
-- point.
local function forgetUnusable()
    for itemID, result in pairs(results) do
        if result then
            results[itemID] = nil
        end
    end
end

-- Item data arrives a little after a window opens, and what you can use changes as you level
-- and train: look again shortly, once for a burst of events. The answers are forgotten then
-- too, not at the event, since the tooltip can still say the old level for a moment.
local refreshSoon = ns.Frames.Coalesce(function()
    if forget then
        forget = false
        forgetUnusable()
    end
    if module.enabled then
        refresh()
    end
end, 0.5, module)

local function onPlayerChanged()
    forget = true
    refreshSoon()
end

-- Only items we couldn't answer for yet are worth another look; this fires for every item.
local function onItemInfo(_, itemID)
    if itemID and waiting[itemID] then
        waiting[itemID] = nil
        refreshSoon()
    end
end

function module:OnEnable()
    walk:Hook()
    self:On("GET_ITEM_INFO_RECEIVED", onItemInfo) -- items without a tooltip yet weren't kept
    self:On("PLAYER_LEVEL_UP", onPlayerChanged)
    self:On("SKILL_LINES_CHANGED", onPlayerChanged)
    self:On("LEARNED_SPELL_IN_SKILL_LINE", onPlayerChanged)
    syncBandages()
    refresh()
end

function module:OnDisable()
    walk:Stop()
    forget = false
    wipe(results) -- you may level while it's off
    wipe(waiting)
    tints:HideAll()
    stopBandages()
end

function module:OnOptionChanged(key)
    if key == "bandages" then
        syncBandages()
    end
    if self.enabled then
        refresh()
    end
end
