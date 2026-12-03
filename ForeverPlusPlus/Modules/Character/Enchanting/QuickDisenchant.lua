-- Enchanting's Quick Disenchant: point at an item in your bags and press one key to disenchant it, instead of
-- casting Disenchant from the bar and then clicking the item. The key is in Blizzard's Key
-- Bindings, under Forever++ (Bindings.xml).
--
-- A spell's item cursor can only be answered by a hardware event, and Forever forbids addons from
-- answering it themselves (Lib/BagClicks.lua). So the key clicks a secure button of ours whose
-- attributes cast Disenchant and target a bag slot, through Blizzard's own `target-bag` and
-- `target-slot` (as Comprehend Scrolls' and Pick Lock's right clicks do). Which slot is set as the
-- mouse comes onto an item: each item the key may take gets one of Lib/BagClicks.lua's overlays,
-- whose clicks, drags, and tooltip all go through to the bag as before, and whose hover tells us
-- the slot. Attributes change only out of combat, so the key is emptied just before combat starts
-- and does nothing until it ends.
--
-- Never by accident: only an item the game's rule and its tooltip say Enchanting can disenchant
-- now (Lib/Disenchant.lua), no better than the Highest Quality chosen, never one in an equipment
-- set, never in the bank or worn, only while the mouse is still on it when the key goes down, one
-- item per press, and only on a character who knows Disenchant.
local _, ns = ...

local C_Container, C_EquipmentSet, C_Item = C_Container, C_EquipmentSet, C_Item
local ipairs, pairs = ipairs, pairs
local CreateFrame, InCombatLockdown, UIParent = CreateFrame, InCombatLockdown, UIParent
local GetBindingKey, wipe = GetBindingKey, wipe
local _G = _G

local L = ns.L
local Disenchant = ns.Disenchant

-- A part of Enchanting.
local module = ns.modules.Enchanting:NewPart({
    key = "quickDisenchant", name = L.QUICKDISENCHANT_TITLE, description = L.QUICKDISENCHANT_DESC,
    section = L.QUICKDISENCHANT_TITLE,
}, {
    quickDisenchant = false,
    quality = "blue", -- a key of QUALITY: the best quality the key disenchants
})
module.added = "2.0.0"

-- The button the key clicks, named for its binding in Bindings.xml.
local BUTTON = "ForeverPlusPlusDisenchantButton"
local BINDING = "CLICK " .. BUTTON .. ":LeftButton"

-- Blizzard's Key Bindings read these names when it lists Bindings.xml's keys.
BINDING_HEADER_FOREVERPLUSPLUS = ns.title
_G["BINDING_NAME_" .. BINDING] = L.QUICKDISENCHANT_BINDING

local DISENCHANT = ns.Data.Spell("DISENCHANT")

-- Enum.ItemQuality: 2 Uncommon, 3 Rare, 4 Epic, the qualities that disenchant.
local QUALITY = { green = 2, blue = 3, purple = 4 }

module.notice = {
    {
        text = L.QUICKDISENCHANT_NO_KEY, description = L.QUICKDISENCHANT_NO_KEY_DESC,
        button = L.QUICKDISENCHANT_BIND, fn = ns.Keys.OpenBindings,
        shown = function() return not GetBindingKey(BINDING) end, -- while the part is on (ns.JoinParts)
    },
    { text = L.QUICKDISENCHANT_COMBAT, description = L.QUICKDISENCHANT_COMBAT_DESC },
    ns.Gamepad.LimitedNotice(), -- the key acts on the item under the mouse
}

module:AddOptions({
    {
        key = "quality", name = L.QUICKDISENCHANT_QUALITY, description = L.QUICKDISENCHANT_QUALITY_DESC,
        choices = {
            { "green", L.QUICKDISENCHANT_QUALITY_GREEN },
            { "blue", L.QUICKDISENCHANT_QUALITY_BLUE },
            { "purple", L.QUICKDISENCHANT_QUALITY_PURPLE },
        },
    },
})

function module:IsAvailable()
    return ns.BagClicks.IsAvailable() and C_Item and C_Item.GetItemInfo and true or false
end

local knows = false -- whether this character knows Disenchant

-- Which items the key may take ---------------------------------------------------------------------

-- itemID -> true or false, from the rule and the tooltip, until the skill changes. An item whose
-- info or tooltip isn't loaded yet isn't kept, and is looked at again on the next bag update.
local results = {}

local function disenchantable(itemID, link)
    local result = results[itemID]
    if result ~= nil then
        return result
    end
    local _, _, quality, itemLevel, _, _, _, _, equipLoc, _, _, classID = C_Item.GetItemInfo(itemID)
    if not quality then
        return false
    end
    local _, bracket = Disenchant.ForItem(classID, quality, equipLoc, itemLevel)
    if not bracket then
        results[itemID] = false
        return false
    end
    local allows = Disenchant.TooltipAllows(link, true)
    if allows == nil then
        return false
    end
    results[itemID] = allows
    return allows
end

-- Whether the item is in an equipment set, erring on keeping it. Probe: the per-slot check is
-- Mainline's. Without it, any copy of an item one of the sets holds counts; with sets the game has
-- but can't list, every item does; with no sets at all, none.
local function inEquipmentSet(itemID, bag, slot)
    local fn = C_Container.GetContainerItemEquipmentSetInfo
    if fn then
        return fn(bag, slot) and true or false
    end
    local sets = C_EquipmentSet
    if not (sets and sets.GetNumEquipmentSets) or sets.GetNumEquipmentSets() == 0 then
        return false
    end
    if not (sets.GetEquipmentSetIDs and sets.GetItemIDs) then
        return true
    end
    for _, setID in ipairs(sets.GetEquipmentSetIDs() or {}) do
        for _, id in pairs(sets.GetItemIDs(setID) or {}) do
            if id == itemID then
                return true
            end
        end
    end
    return false
end

-- The bags the player carries: never the bank, whose items the game won't disenchant.
local function carried(bag)
    return bag >= 0 and (bag <= ns.Bags.LAST or bag == ns.Bags.REAGENT)
end

local function match(itemID, bag, slot)
    if not carried(bag) then
        return nil
    end
    local link = C_Container.GetContainerItemLink(bag, slot)
    if not (ns.IsText(link) and disenchantable(itemID, link)) then
        return nil
    end
    local _, _, quality = C_Item.GetItemInfo(itemID)
    if not (quality and quality <= (QUALITY[module.db.quality] or QUALITY.blue)) then
        return nil
    end
    if inEquipmentSet(itemID, bag, slot) then
        return nil
    end
    return itemID
end

-- The key's button -------------------------------------------------------------------------------

local button
local hovered -- the overlay the mouse came onto, while it's on an item the key may take

-- Empties the key: it does nothing until the mouse comes onto an item again. Out of combat only.
local function empty()
    hovered = nil
    if button and not InCombatLockdown() then
        button:SetAttribute("type", nil)
        button:SetAttribute("target-bag", nil)
        button:SetAttribute("target-slot", nil)
    end
end

local function onHover(overlay, itemID, bag, slot)
    if not overlay or InCombatLockdown() then
        empty()
        return
    end
    hovered = overlay
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", DISENCHANT)
    button:SetAttribute("target-bag", bag)
    button:SetAttribute("target-slot", slot)
end

-- Just before the secure click acts, and only out of combat: the key is for the item under the
-- mouse now, or nothing. The overlays are laid again on every bag update, so the one entered may
-- now be over another slot than it was then: the slot is read from it again, and the item in it
-- checked again (a swap since may have put one in an equipment set there).
local function onPreClick()
    if InCombatLockdown() then
        return
    end
    local overlay = hovered
    local bag, slot, itemID
    -- Another spell already waiting for an item (an enchant, a sharpening stone) would take the
    -- slot if Disenchant didn't start, so the key does nothing while one is.
    local targeting = _G.SpellIsTargeting and _G.SpellIsTargeting()
    if not targeting and overlay and overlay:IsMouseOver()
        and (not overlay.IsMouseMotionFocus or overlay:IsMouseMotionFocus()) then
        bag, slot, itemID = ns.BagClicks.Slot(overlay)
    end
    if bag and knows and C_Container.GetContainerItemID(bag, slot) == itemID and match(itemID, bag, slot) then
        onHover(overlay, itemID, bag, slot)
    else
        empty()
    end
end

local function build()
    button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
    button:Hide() -- a binding clicks it all the same
    -- Down and up, so it acts on whichever the player's "Cast action keybinds on key down" says.
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetScript("PreClick", onPreClick)
end

-- Module -----------------------------------------------------------------------------------------

local overlays = ns.BagClicks.New(module, match, function()
    return false -- every click goes to the bag as before; only the key disenchants
end, function()
    return knows
end, onHover)

local function onSkillChanged()
    knows = ns.Spellbook.IsKnown(DISENCHANT)
    wipe(results) -- a red skill line may have turned white
    overlays:Refresh()
end

-- Fires just before combat lockdown starts, the last moment the key can be emptied.
local function onCombat()
    empty()
end

function module:OnEnable()
    if not button then
        build()
    end
    knows = ns.Spellbook.IsKnown(DISENCHANT)
    self:On("SKILL_LINES_CHANGED", onSkillChanged)
    self:On("LEARNED_SPELL_IN_SKILL_LINE", onSkillChanged)
    self:On("PLAYER_REGEN_DISABLED", onCombat)
    overlays:Enable()
end

function module:OnDisable()
    overlays:Disable()
    ns.AfterCombat(empty)
    wipe(results)
end

function module:OnOptionChanged()
    if self.enabled then
        overlays:Refresh()
    end
end
