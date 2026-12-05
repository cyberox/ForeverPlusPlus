-- Item Marks' Unusable Items Tint (a module of its own, UnusableItemsTint, up to 1.10.0): tints
-- red the icons of items you can't use, in your bags, the bank, at merchants, in the auction
-- house, and in the loot window and loot rolls, the way Blizzard tints them in a merchant's list.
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
-- such change and nothing between. In combat, while auras are secret, the read gives nothing (it
-- throws: "Auras cannot be accessed when secret while tainted"), so the player's own bandage cast
-- (UNIT_SPELLCAST_SUCCEEDED with a bandage's use spell, Consumables.IsBandageSpell) puts the tint
-- on for the debuff's minute, timed by us; it comes off at the time it wears off, and is checked
-- again as combat ends. A bandage on a friendly target bandages them, not you; the tint only says
-- whether you can be, so a cast on someone else (UNIT_SPELLCAST_SENT's target) isn't counted.
local _, ns = ...

local _G, wipe, select, pairs, max = _G, wipe, select, pairs, math.max
local C_Item, GetTime, UnitName, UnitLevel = C_Item, GetTime, UnitName, UnitLevel

local L = ns.L
local ItemButtons, ActionButtons, Consumables = ns.ItemButtons, ns.ActionButtons, ns.Consumables

-- Its settings' prefix in Item Marks' (`unusableBags`).
local PREFIX = "unusable"

local module = ns.modules.ItemMarks:NewPart({
    key = "unusableTint", name = L.UNUSABLEITEMSTINT_TITLE, description = L.UNUSABLEITEMSTINT_DESC,
    section = L.UNUSABLEITEMSTINT_TITLE, added = "0.8.0",
}, {
    unusableBandages = true,
    unusableBags = true,
    unusableBank = true,
    unusableMerchant = true,
    unusableAuction = false,
    unusableLoot = false,
    unusableJournal = true,
})

module:AddOptions({
    { key = "unusableBandages", name = L.UNUSABLEITEMSTINT_BANDAGES,
        description = L.UNUSABLEITEMSTINT_BANDAGES_DESC, added = "2.0.0" },
    ItemButtons.PlaceOption("bags", { description = L.UNUSABLEITEMSTINT_BAGS_DESC }, PREFIX),
    ItemButtons.PlaceOption("bank", { description = L.UNUSABLEITEMSTINT_BANK_DESC }, PREFIX),
    ItemButtons.PlaceOption("merchant", { description = L.UNUSABLEITEMSTINT_MERCHANT_DESC }, PREFIX),
    ItemButtons.PlaceOption("auction", { description = L.UNUSABLEITEMSTINT_AUCTION_DESC, added = "0.9.0" }, PREFIX),
    ItemButtons.PlaceOption("loot", { description = L.UNUSABLEITEMSTINT_LOOT_DESC, added = "0.9.0" }, PREFIX),
    ItemButtons.PlaceOption("journal", nil, PREFIX),
})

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

-- A "Requires Cooking (25)" line is the recipe's own wherever the tooltip puts it: a food has a
-- "Use:" line and blank lines of its own, so where the item a recipe makes ends can't be told
-- for every recipe, and a recipe whose skill line fell inside it was taken for one you can learn
-- (a vendor's cooking recipes needing 25, at 24). The pattern is the client's own string, so it
-- matches in any language.
local skillPattern
local function isSkillLine(text)
    if not ns.IsText(text) then
        return false
    end
    if not skillPattern then
        skillPattern = "^%s*" .. ns.Text.FormatPattern(_G.ITEM_MIN_SKILL or "Requires %s (%d)") .. "%s*$"
    end
    return text:find(skillPattern) ~= nil
end

-- Whether the item's own level is above the player's: the game's data for the item, so a
-- recipe with a level of its own doesn't depend on where its "Requires Level" line is either.
local function tooLowLevel(link)
    local minLevel = C_Item.GetItemInfo and select(5, C_Item.GetItemInfo(link))
    local level = UnitLevel("player")
    return ns.IsNumber(minLevel) and ns.IsNumber(level) and level < minLevel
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
    if recipe and tooLowLevel(link) then
        return true
    end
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
        if (not crafted or isSkillLine(text))
            and not (alreadyKnown and ns.IsReadable(text) and text == alreadyKnown)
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
    return bandaged and module.db.unusableBandages
end

-- `a` is the merchant's item index, the auction row's item ID, or the loot slot (ItemButtons.Walk).
local walk = ItemButtons.Walk(module, function(icon, link, place, a)
    if not link then
        -- An empty slot, a place that's off, or the buyback tab, whose items Blizzard tints itself.
        tints:Set(icon, false)
        return
    end
    if place == "preview" then
        -- A sample item (Lib/Previews.lua) says whether it's unusable; the character isn't asked.
        tints:Set(icon, a.unusable)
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
end, { prefix = PREFIX })
module.preview = walk:Preview()

-- Bandages on the action bars --------------------------------------------------------------------

-- The bags' red multiplied into the button's icon, in its rounded shape, so a bandage looks the
-- same on a bar as in a bag (`ActionButtons.Tints` with no alpha draws the icon's picture again in
-- the color, which the bar's mask can shape; a color multiplied in couldn't be kept inside the
-- rounded frame). A tint is made out of combat only (Lib/ActionButtons.lua), so every button
-- holding a bandage gets one as the bars change, and in combat only showing or hiding it is left.
local barTints = ActionButtons.Tints(TINT)

-- Whether a button's slot holds a bandage: the item itself, or a macro showing it.
local function holdsBandage(button)
    local kind, id, subType = ActionButtons.Content(button)
    if kind == "macro" then
        return ns.IsReadable(subType) and subType == "item" and Consumables.IsBandage(id)
    end
    return kind == "item" and Consumables.IsBandage(id)
end

-- Made for every button holding a bandage, shown or not, so one is there to show in combat.
local function markButton(button)
    local bandage = holdsBandage(button)
    barTints.Set(button, bandage and bandagesTinted() or false, bandage)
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

-- The player's own bandage, for while the debuff can't be read. `onOther` is whether the bandage
-- being cast is on someone else, from the cast's target name: none, or the player's own, is the
-- player. A target that can't be read counts as the player, the usual case alone in combat.
local onOther = false

local function onSent(_, _, target, _, spellID)
    if Consumables.IsBandageSpell(spellID) then
        local me = UnitName("player")
        onOther = ns.IsText(target, true) and ns.IsText(me) and target ~= me or false
    end
end

local function onCast(_, _, _, spellID)
    if not Consumables.IsBandageSpell(spellID) then
        return
    end
    local other = onOther
    onOther = false
    if other then
        return
    end
    -- When it can be read, UNIT_AURA says so itself.
    if Consumables.Bandaged() == nil then
        setBandaged(true, GetTime() + Consumables.BANDAGED_TIME)
    end
end

-- The bandages in the bags, read so their use spells are known before one is used in combat (the
-- bars' are read as they're marked).
local learnBags = ns.Frames.Coalesce(function()
    ns.Bags.Each(function(_, _, info)
        local itemID = info and info.itemID
        if itemID then
            Consumables.IsBandage(itemID)
        end
    end)
end, 1, module)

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
    bandaged, bandagedUntil, onOther = false, nil, false
    barTints.HideAll()
end

-- Listens only while the Bandages option is on: the player's auras, the bars, and combat's end.
-- Core stops these by itself as the module turns off.
local function syncBandages()
    local on = module.enabled and module.db.unusableBandages and true or false
    if on == listening then
        return
    end
    if on then
        listening = true
        module:OnUnit("UNIT_AURA", { "player" }, onAura)
        module:OnUnit("UNIT_SPELLCAST_SENT", { "player" }, onSent)
        module:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onCast)
        module:On("BAG_UPDATE_DELAYED", learnBags)
        for _, event in pairs(BAR_EVENTS) do
            if ns.HasEvent(event) then
                module:On(event, markBars)
            end
        end
        module:On("PLAYER_REGEN_ENABLED", onCombatEnd)
        ActionButtons.Watch(module, markBars) -- the controller interface's bars changing page
        check()
        markBars()
        learnBags()
    else
        module:Off("UNIT_AURA", onAura)
        module:Off("UNIT_SPELLCAST_SENT", onSent)
        module:Off("UNIT_SPELLCAST_SUCCEEDED", onCast)
        module:Off("BAG_UPDATE_DELAYED", learnBags)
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
    if key == "unusableBandages" then
        syncBandages()
    end
    if self.enabled then
        refresh()
    end
end
