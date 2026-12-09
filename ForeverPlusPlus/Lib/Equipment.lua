-- What the player wears, and what a piece of gear would replace: a piece of gear's level, the
-- inventory slots an item's type goes in, the worn item in each, which item a link is (ItemKey),
-- putting gear on from the bags and taking it off (Swap, Unequip), whether the character can use
-- an item, an armor piece's type and the heaviest the character can wear (ArmorType,
-- HeaviestArmor, IsLighterArmor), whether an item has a Use: effect (HasUse), and the worn items
-- an item competes with (rings and trinkets against the weaker, a two-hander against both hands,
-- a one-hander against either hand when dual wielding, a hand item only where the character's
-- way of fighting puts it: HandStyle, HandSlots), asked of the client's own item
-- comparison first (C_TooltipComparison, the "Equipped" tooltips' source; it answers addon code
-- on Forever, Gear Probe, build 70425) and worked out from the slot rules when it doesn't answer.
-- Nothing is cached: the worn links are cheap to read, and they change under us. The one
-- exception is which bag slots hold an equipment set's items (InSet), kept until an event says
-- the sets or the bags changed.
local _, ns = ...

local _G, ipairs, pairs, type, pcall, select, format = _G, ipairs, pairs, type, pcall, select, string.format
local next, floor = next, math.floor
local GetWeaponEnchantInfo = GetWeaponEnchantInfo
local GetInventoryItemLink, UnitLevel = GetInventoryItemLink, UnitLevel
local CanDualWield, GetInventoryItemID = CanDualWield, GetInventoryItemID
local CursorHasItem, ClearCursor, PickupInventoryItem = CursorHasItem, ClearCursor, PickupInventoryItem
local IsInventoryItemLocked, concat = IsInventoryItemLocked, table.concat
local C_Item, C_PlayerInfo, Enum = C_Item, C_PlayerInfo, Enum
local C_Container, C_PaperDollInfo = C_Container, C_PaperDollInfo

local Equipment = {
    WEAPON = 2, -- Enum.ItemClass.Weapon
    ARMOR = 4, -- Enum.ItemClass.Armor
    FISHING_POLE = 20, -- Enum.ItemWeaponSubclass.Fishingpole
}
ns.Equipment = Equipment

-- Each item type's inventory slots. Shirts, tabards, bags, quivers, and ammo aren't gear worth a
-- score, so they're left out and `Slots` gives nil for them.
local SLOTS = {
    INVTYPE_HEAD = { 1 },
    INVTYPE_NECK = { 2 },
    INVTYPE_SHOULDER = { 3 },
    INVTYPE_CHEST = { 5 },
    INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_2HWEAPON = { 16 },
    INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 },
    INVTYPE_THROWN = { 18 },
    INVTYPE_RELIC = { 18 },
}

---The inventory slots an item type (INVTYPE_*) goes in, or nil for something that isn't gear.
---@param invType string?
---@return number[]?
function Equipment.Slots(invType)
    return invType and SLOTS[invType] or nil
end

-- Gear whose level says nothing: a shirt and a tabard are armor, but cosmetic.
local NO_LEVEL = { INVTYPE_BODY = true, INVTYPE_TABARD = true }

---An item's level and quality, for gear only: a weapon or a piece of armor that's worn (a fishing
---pole too, not a shirt or a tabard, a bag, a quiver, or ammo). False for anything else, and nil
---while the game doesn't have the item yet (GET_ITEM_INFO_RECEIVED follows).
---@param link string an item link or "item:ID"
---@return number|false|nil level
---@return number? quality Enum.ItemQuality, with a level
function Equipment.ItemLevel(link)
    if not (ns.IsText(link, true) and C_Item.GetItemInfoInstant) then
        return false
    end
    local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(link)
    if not (classID == Equipment.WEAPON or classID == Equipment.ARMOR)
        or not ns.IsText(equipLoc, true) or NO_LEVEL[equipLoc] then
        return false
    end
    local _, _, quality, itemLevel = C_Item.GetItemInfo(link)
    if not quality then
        return nil
    end
    -- The level the item is, with its upgrades or scaling, where the client says.
    local level = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link) or itemLevel
    if not (ns.IsNumber(level) and level > 0) then
        return false
    end
    return level, quality
end

---Whether an item binds when equipped, and its quality. That says nothing of whether this copy
---is bound already: a bag slot's `isBound` does (C_Container.GetContainerItemInfo). False for
---any other item, and nil while the game doesn't have the item yet (GET_ITEM_INFO_RECEIVED
---follows).
---@param link string an item link or "item:ID"
---@return boolean? binds
---@return number? quality Enum.ItemQuality, with true
function Equipment.BindsOnEquip(link)
    if not (ns.IsText(link, true) and C_Item.GetItemInfo) then
        return false
    end
    local name, _, quality, _, _, _, _, _, _, _, _, _, _, bindType = C_Item.GetItemInfo(link)
    if not name then
        return nil
    end
    local onEquip = Enum and Enum.ItemBind and Enum.ItemBind.OnEquip or 2
    if bindType ~= onEquip then
        return false
    end
    return true, quality
end

---The link of the item worn in a slot, or nil.
---@param slot number
---@return string?
function Equipment.Worn(slot)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
    return ns.IsText(link, true) and link or nil
end

---The part of a link that names the item with its suffix and enchant (`item:6541::...:12734`),
---without the color, the name, or trailing empty fields, so two links to the same item read the
---same whoever made them (a tooltip's and GetInventoryItemLink's differ in their tails). A
---string that isn't a link is returned as it is.
---@param link string
---@return string
function Equipment.LinkKey(link)
    local key = type(link) == "string" and link:match("item:[^|]+")
    if not key then
        return link
    end
    return (key:gsub(":+$", ""))
end

---Which item a link is, the same however it's linked and whatever level the character is: the
---item, its enchant, gems, and suffix (`6541:12734:0:0:0:0:0`). Not the whole link, whose level
---field changes on a level up, so a record of gear put on survives one. Nil for something that
---isn't an item link.
---@param link string
---@return string?
function Equipment.ItemKey(link)
    local body = ns.IsText(link, true) and link:match("item:([^|]+)")
    if not body then
        return nil
    end
    local key, count = {}, 0
    for value in (body .. ":"):gmatch("([^:]*):") do
        count = count + 1
        if count > 7 then
            break
        end
        key[count] = value == "" and "0" or value
    end
    for i = count + 1, 7 do
        key[i] = "0"
    end
    return concat(key, ":")
end

---Swaps the item in a bag slot with what's worn in an inventory slot (or puts it in an empty one),
---as Blizzard's equipment manager does: pick up the bag item, then the inventory slot, so the worn
---item lands where the other came from and full bags don't matter. False when the client
---wouldn't (the item can't go there, one of them is locked, or the item is still on the cursor
---after the inventory slot's pick up, which the client refused), with the cursor left empty. Not
---in combat: the caller waits for it to end.
---@param bag number
---@param bagSlot number
---@param invSlot number
---@return boolean
function Equipment.Swap(bag, bagSlot, invSlot)
    C_Container.PickupContainerItem(bag, bagSlot)
    if not CursorHasItem() then
        return false
    end
    local fits = not C_PaperDollInfo or not C_PaperDollInfo.CursorCanGoInSlot
        or ns.IsTrue(C_PaperDollInfo.CursorCanGoInSlot(invSlot))
    if not fits or ns.IsTrueOrSecret(IsInventoryItemLocked(invSlot)) then
        ClearCursor()
        return false
    end
    PickupInventoryItem(invSlot)
    if CursorHasItem() then
        -- Still held: the client refused the swap, so nothing moved.
        ClearCursor()
        return false
    end
    return true
end

---Takes off what's worn in an inventory slot into the first free slot of a bag that takes
---anything (Bags.FreeSlot). True when it went, "full" when there's no room, false when the client
---refused (the cursor is left empty). Not in combat.
---@param invSlot number
---@return boolean|string
function Equipment.Unequip(invSlot)
    local bag, bagSlot = ns.Bags.FreeSlot()
    if not bag then
        return "full"
    end
    PickupInventoryItem(invSlot)
    if not CursorHasItem() then
        return false
    end
    C_Container.PickupContainerItem(bag, bagSlot)
    if CursorHasItem() then
        ClearCursor()
        return false
    end
    return true
end

---Whether this exact item (by link, suffix and enchant included) is worn.
---@param link string
---@return boolean
function Equipment.IsWorn(link)
    local key = Equipment.LinkKey(link)
    for slot = 1, 19 do
        local worn = Equipment.Worn(slot)
        if worn and Equipment.LinkKey(worn) == key then
            return true
        end
    end
    return false
end

---Whether the item with this GUID is worn: its location is an equipment slot. False when the
---client can't say.
---@param guid string
---@return boolean
function Equipment.IsWornGUID(guid)
    if not (ns.IsText(guid, true) and C_Item and C_Item.GetItemLocation) then
        return false
    end
    local ok, location = pcall(C_Item.GetItemLocation, guid)
    return ok and type(location) == "table" and location.IsEquipmentSlot
        and ns.IsTrue(location:IsEquipmentSlot()) or false
end

---The item type (INVTYPE_*) of what's worn in a slot, or nil.
---@param slot number
---@return string?
function Equipment.WornType(slot)
    local link = Equipment.Worn(slot)
    local equipLoc
    if link then
        -- Not `link and f()`: that keeps only f's first value.
        equipLoc = select(4, C_Item.GetItemInfoInstant(link))
    end
    return ns.IsText(equipLoc, true) and equipLoc or nil
end

---The weapon subclass (Enum.ItemWeaponSubclass) of what's worn in a slot, or nil when it holds no
---weapon.
---@param slot number
---@return number?
function Equipment.WeaponSubclass(slot)
    local itemID = GetInventoryItemID and GetInventoryItemID("player", slot)
    if not (itemID and C_Item.GetItemInfoInstant) then
        return nil
    end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    if classID ~= Equipment.WEAPON then
        return nil
    end
    return subclassID
end

---Milliseconds left on the temporary buff (a sharpening stone's, an oil's, a poison's) of the
---weapon in a slot (16 or 17), 0 for one whose time can't be read, or nil when it has none.
---@param slot number
---@return number?
function Equipment.WeaponBuffLeft(slot)
    local left
    if C_Item.GetWeaponEnchantInfo then
        -- Forever's buff frame reads it this way: a list per weapon slot, 0 for the main hand.
        local enchants = C_Item.GetWeaponEnchantInfo(slot - 16)
        for _, enchant in pairs(enchants or {}) do
            -- A secret flag counts as a buff whose time we can't read.
            if ns.IsTrueOrSecret(enchant.hasEnchant) then
                local timeLeft = enchant.timeLeft or 0
                if not ns.IsReadable(timeLeft) then
                    return 0 -- there is a buff, but not how long it has
                end
                if not left or timeLeft < left then
                    left = timeLeft
                end
            end
        end
    elseif C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local info = C_PaperDollInfo.GetTemporaryEnchantmentInfo(slot)
        left = info and (info.remainingTimeMs or 0)
    elseif GetWeaponEnchantInfo then
        local hasMain, mainLeft, _, _, hasOff, offLeft = GetWeaponEnchantInfo()
        if slot == 16 then
            left = hasMain and (mainLeft or 0) or nil
        else
            left = hasOff and (offLeft or 0) or nil
        end
    end
    if left ~= nil and not ns.IsReadable(left) then
        return 0 -- there is a buff, but not how long it has
    end
    return left
end

---Whether the character can dual wield now (Rogues and Hunters, Warriors and Shamans with the
---talent). False when the client can't say.
---@return boolean
function Equipment.CanDualWield()
    return ns.IsTrue(CanDualWield and CanDualWield())
end

-- For gear the character is too low level for: whether anything but the level stops them, by a
-- red line in its tooltip other than "Requires Level N". C_PlayerInfo.CanUseItem counts the level
-- too, so it says no to all of it (a level 17 Warrior's level 18 mail chest). False while the
-- tooltip isn't loaded.
local function usableButForLevel(link, minLevel)
    local ItemButtons = ns.ItemButtons
    local lines = ItemButtons.TooltipLines(link)
    if not lines then
        return false
    end
    local levelText = _G.ITEM_MIN_LEVEL and format(_G.ITEM_MIN_LEVEL, minLevel)
    for i = 2, #lines do -- line 1 is the name, in its quality color
        local line = lines[i]
        local text = ns.IsReadable(line) and line.leftText
        if not (levelText and ns.IsText(text) and text == levelText) and ItemButtons.IsRedLine(line) then
            return false
        end
    end
    return true
end

---Whether the character can use an item: its class and proficiencies by the client's own check,
---and its level requirement against the character's level. True when the client can't say.
---@param link string
---@param minLevel? number the item's level requirement
---@param ahead? number levels below the requirement the character may still be (gear to grow into)
---@return boolean
function Equipment.CanUse(link, minLevel, ahead)
    local tooLow = false
    if minLevel and minLevel > 0 then
        local level = UnitLevel and UnitLevel("player")
        if ns.IsNumber(level) then
            if level + (ahead or 0) < minLevel then
                return false
            end
            tooLow = level < minLevel
        end
    end
    if C_PlayerInfo and C_PlayerInfo.CanUseItem and C_Item and C_Item.GetItemInfoInstant then
        local itemID = C_Item.GetItemInfoInstant(link)
        if itemID then
            local ok, usable = pcall(C_PlayerInfo.CanUseItem, itemID)
            if ok and ns.IsReadable(usable) and usable == false then
                return tooLow and usableButForLevel(link, minLevel)
            end
        end
    end
    return true
end

-- Armor types --------------------------------------------------------------------------------------
-- The armor proficiencies, lightest first, each with the armor subclass it lets the character wear
-- (Enum.ItemArmorSubclass: Cloth 1, Leather 2, Mail 3, Plate 4). Their spells are the ones on the
-- armor skill lines, Cloth 415, Leather 414, Mail 413, and Plate Mail 293 (SkillLineAbility, build
-- 1.60.1.71139). Warriors and Paladins learn Plate Mail at 40, and Hunters and Shamans Mail, from
-- their class trainer (Data/TrainerSpells.lua), so the heaviest a character wears changes with it.
local PROFICIENCIES = {
    { ns.GameData.Spell(9078, "Cloth"), 1 },
    { ns.GameData.Spell(9077, "Leather"), 2 },
    { ns.GameData.Spell(8737, "Mail"), 3 },
    { ns.GameData.Spell(750, "Plate Mail"), 4 },
}

-- The item types whose armor has a type that matters. A cloak is cloth for every class, and a
-- shirt, a tabard, a ring, a neck, a trinket, a shield, and an off-hand item have none.
local TYPED_SLOTS = {
    INVTYPE_HEAD = true, INVTYPE_SHOULDER = true, INVTYPE_CHEST = true, INVTYPE_ROBE = true,
    INVTYPE_WAIST = true, INVTYPE_LEGS = true, INVTYPE_FEET = true, INVTYPE_WRIST = true,
    INVTYPE_HAND = true,
}

---An item's armor type (1 Cloth, 2 Leather, 3 Mail, 4 Plate) when it's worn in a slot where the
---type matters (head, shoulders, chest, wrists, hands, waist, legs, feet), else nil: a cloak, a
---ring, a weapon, a shield, or armor of another subclass (Miscellaneous).
---@param equipLoc string? the item's INVTYPE_*
---@param classID number? the item's class (Enum.ItemClass)
---@param subclassID number? the item's subclass
---@return number?
function Equipment.ArmorType(equipLoc, classID, subclassID)
    if classID ~= Equipment.ARMOR or not (equipLoc and TYPED_SLOTS[equipLoc]) then
        return nil
    end
    if subclassID == 1 or subclassID == 2 or subclassID == 3 or subclassID == 4 then
        return subclassID
    end
    return nil
end

-- Whether the character knows a spell, by either of the client's answers: the spell book's, and
-- IsPlayerSpell, which also counts a passive the spell book may leave out.
local function knows(spellID)
    local C_SpellBook, IsPlayerSpell = _G.C_SpellBook, _G.IsPlayerSpell
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok and ns.IsTrue(known) then
            return true
        end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and ns.IsTrue(known) then
            return true
        end
    end
    return false
end

---The heaviest armor type the character can wear now (1 Cloth to 4 Plate), by the armor
---proficiencies they know, or nil when the client says they know none (every class knows Cloth,
---so the client couldn't say).
---@param known? fun(spellID: number): boolean whether the character knows a spell (the client by default)
---@return number?
function Equipment.HeaviestArmor(known)
    known = known or knows
    for i = #PROFICIENCIES, 1, -1 do
        local entry = PROFICIENCIES[i]
        if known(entry[1]) then
            return entry[2]
        end
    end
    return nil
end

---Whether an item is armor lighter than `heaviest`, the heaviest type the character can wear
---(Equipment.HeaviestArmor): leather for a Warrior, say. False for an item whose type doesn't
---matter (Equipment.ArmorType), and when `heaviest` is nil.
---@param equipLoc string?
---@param classID number?
---@param subclassID number?
---@param heaviest number?
---@return boolean
function Equipment.IsLighterArmor(equipLoc, classID, subclassID, heaviest)
    local armorType = Equipment.ArmorType(equipLoc, classID, subclassID)
    return armorType ~= nil and heaviest ~= nil and armorType < heaviest
end

---Whether an item has a "Use:" effect, the kind a click sets off and that starts a cooldown when
---it's put on. Its tooltip says it: a line starting with ITEM_SPELL_TRIGGER_ONUSE ("Use:"), which
---an "Equip:" or chance on hit line never does. Without a tooltip yet (not cached), the item's
---spell says yes (C_Item.GetItemSpell, which may also name an Equip: spell, so it's never trusted
---for that alone once the tooltip is there), and nil means the client can't say yet.
---@param link string
---@return boolean?
function Equipment.HasUse(link)
    if not ns.IsText(link, true) then
        return false
    end
    local use = _G.ITEM_SPELL_TRIGGER_ONUSE
    local lines = use and ns.ItemButtons.TooltipLines(link)
    if lines then
        for i = 2, #lines do -- line 1 is the name
            local line = lines[i]
            local text = ns.IsReadable(line) and line.leftText
            if ns.IsText(text) and text:sub(1, #use) == use then
                return true
            end
        end
        return false
    end
    if C_Item and C_Item.GetItemSpell and C_Item.GetItemSpell(link) ~= nil then
        return true
    end
    return nil
end

-- Rivals ------------------------------------------------------------------------------------------
-- What an item would replace, as alternatives: each a list of worn links whose scores add up
-- (a two-hander replaces both hands), and the alternative worth least is the rival (either ring).
-- An empty alternative is an empty slot.

-- The link an item GUID names, or nil.
local function linkOf(guid)
    if not (ns.IsText(guid, true) and C_Item and C_Item.GetItemLinkByGUID) then
        return nil
    end
    local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
    return ok and ns.IsText(link, true) and link or nil
end

-- A comparison item's link, or nil for nothing worn there.
local function comparedLink(entry)
    return type(entry) == "table" and ns.IsReadable(entry) and linkOf(entry.guid) or nil
end

-- The client's own answer: the item it would show under "Equipped" and the others it cycles
-- through, or, for a two-hander, the pair it would replace. Nil when the client doesn't answer.
-- For a one-hander or an off hand against a worn two-hander, the client pairs it with a hand
-- item from the bags (WithBagMainHandItem, WithBagOffHandItem): then `additionalItems` are those
-- bag items, worn together with it, not rivals (Blizzard's TooltipComparisonManager, forever
-- branch), and come back as the second value.
local function clientRivals(link)
    local api = _G.C_TooltipComparison
    if not (api and api.GetItemComparisonInfo) then
        return nil
    end
    local ok, info = pcall(api.GetItemComparisonInfo, { hyperlink = link })
    if not (ok and type(info) == "table" and ns.IsReadable(info)) then
        return nil
    end
    local method = ns.IsReadable(info.method) and info.method or 0
    local both = Enum and Enum.TooltipComparisonMethod and Enum.TooltipComparisonMethod.WithBothHands or 1
    local first = comparedLink(info.item)
    local extra = ns.IsReadable(info.additionalItems) and type(info.additionalItems) == "table"
        and info.additionalItems or {}
    if method == both then
        local pair = {}
        pair[#pair + 1] = first
        for _, entry in ipairs(extra) do
            pair[#pair + 1] = comparedLink(entry)
        end
        return { pair }
    end
    local methods = Enum and Enum.TooltipComparisonMethod
    local bagMain = methods and methods.WithBagMainHandItem or 2
    local bagOff = methods and methods.WithBagOffHandItem or 3
    if method == bagMain or method == bagOff then
        local partners = {}
        for _, entry in ipairs(extra) do
            local partner = type(entry) == "table" and ns.IsReadable(entry)
                and (linkOf(entry.guid) or ns.IsText(entry.hyperlink, true) and entry.hyperlink) or nil
            partners[#partners + 1] = partner
        end
        return { { first } }, partners
    end
    local alternatives = { { first } }
    for _, entry in ipairs(extra) do
        alternatives[#alternatives + 1] = { comparedLink(entry) }
    end
    return alternatives
end

-- What an item in the off hand is: a shield, a weapon, or an off-hand frill (an orb, a tome).
local OFF_KIND = { INVTYPE_SHIELD = "shield", INVTYPE_WEAPON = "weapon", INVTYPE_WEAPONOFFHAND = "weapon",
    INVTYPE_HOLDABLE = "frill" }
-- The off hand each way of fighting wants.
local STYLE_OFF = { shield = "shield", dual = "weapon" }

---How a set of stat weights fights with its hands: "shield" when they price block (block chance
---or block value counts only with a shield: Protection Warriors and Paladins), "dual" when they
---price an off-hand weapon's damage (Fury, the Rogues), or nil when they say neither, or both.
---@param weights table? stat key -> weight
---@return string? style
function Equipment.HandStyle(weights)
    if type(weights) ~= "table" then
        return nil
    end
    local function priced(key)
        return type(weights[key]) == "number" and weights[key] > 0
    end
    local shield = priced("BLOCK") or priced("BLOCKVALUE")
    local dual = priced("DPS_OFF")
    if shield == dual then
        return nil
    end
    return shield and "shield" or "dual"
end

-- Whether an item of an off-hand kind may take the off hand from what's there, for a way of
-- fighting. `either` for a one-hander, which has the main hand to go to. With no style, what's
-- worn decides alone: a one-hander takes only a free off hand or another weapon's; an off-hand-only
-- item takes whatever's there (a caster switching a shield for an orb). With a style, the kind it
-- wants, or the same kind as what's worn (like for like is no change of style): so a Protection
-- Warrior is never offered a weapon for a shield, even while no shield is on, and Fury never a
-- shield.
local function offFits(kind, style, offType, either)
    local worn = OFF_KIND[offType]
    if not style then
        return not either or worn == nil or worn == "weapon"
    end
    return kind == STYLE_OFF[style] or worn == kind
end

---Which slots a hand item may replace, as alternatives (each a list of slots whose items it
---replaces together), for a way of fighting (HandStyle) and what the hands hold. Nil for an item
---that isn't a hand item; an empty list when it isn't a candidate at all (a two-hander for a
---shield user holding a one-hander, a weapon for a shield user's off hand). Pure, for tests.
---@param invType string the candidate's INVTYPE_*
---@param style string? "shield", "dual", or nil
---@param mainType string? the main hand's INVTYPE_*, nil when empty
---@param offType string? the off hand's INVTYPE_*, nil when empty
---@param canDual boolean whether the character can dual wield now
---@return table? alternatives
function Equipment.HandSlots(invType, style, mainType, offType, canDual)
    if style == "dual" and not canDual then
        style = nil -- Fury's weights before Dual Wield is learned: the off hand can't hold a weapon
    end
    local twoHanded = mainType == "INVTYPE_2HWEAPON"
    if invType == "INVTYPE_2HWEAPON" then
        if style == "shield" and not twoHanded then
            return {} -- never a two-hander for weapon and shield
        end
        return { { 16, 17 } }
    elseif invType == "INVTYPE_WEAPONMAINHAND" then
        return { { 16 } }
    elseif invType == "INVTYPE_WEAPON" then
        -- A worn two-hander fills the off hand too: a one-hander takes its place, not an empty hand.
        if canDual and not twoHanded and offFits("weapon", style, offType, true) then
            return { { 16 }, { 17 } }
        end
        return { { 16 } }
    end
    local kind = OFF_KIND[invType]
    if not kind then
        return nil
    elseif not offFits(kind, style, twoHanded and nil or offType) then
        return {}
    elseif twoHanded then
        return { { 16 } } -- a shield or off-hand item means taking the two-hander off
    end
    return { { 17 } }
end

-- Which slots an item type competes for, by the rules, each a list of slots.
local function ruleSlots(invType, style)
    local slots = SLOTS[invType]
    if not slots then
        return {}
    end
    local hands = Equipment.HandSlots(invType, style, Equipment.WornType(16), Equipment.WornType(17),
        Equipment.CanDualWield())
    if hands then
        return hands
    elseif #slots == 2 then
        return { { slots[1] }, { slots[2] } } -- rings and trinkets: either
    end
    return { { slots[1] } }
end

---The rules alone, for tests and for a client without the comparison API: the alternatives an
---item type competes with as worn links, read through `worn(slot)`. Hand items still ask the
---client what the hands hold and whether the character can dual wield.
---@param invType string
---@param worn fun(slot: number): string?
---@param style? string how the character fights (HandStyle)
---@return table alternatives lists of links
function Equipment.RuleRivals(invType, worn, style)
    local alternatives = {}
    for _, slots in ipairs(ruleSlots(invType, style)) do
        local links = {}
        for _, slot in ipairs(slots) do
            links[#links + 1] = worn(slot)
        end
        alternatives[#alternatives + 1] = links
    end
    return alternatives
end

---The worn items an item would replace, as alternatives (lists of links whose scores add up; an
---empty list is an empty slot; no alternatives at all when it's no candidate for how the
---character fights). From the client's own comparison when it answers, else the rules. Hand items
---follow the rules and `style`: the client compares a one-hander with both hands whenever the
---character can dual wield, the shield too. Second, for a hand item against a worn two-hander,
---the bag items the client would wear with it in the other hand (any one of them), or nil.
---@param link string
---@param invType string the item's INVTYPE_*
---@param style? string how the character fights (HandStyle)
---@return table alternatives
---@return string[]? partners
function Equipment.Rivals(link, invType, style)
    local hands = Equipment.HandSlots(invType, style, Equipment.WornType(16), Equipment.WornType(17),
        Equipment.CanDualWield())
    if hands and #hands == 0 then
        return {}
    end
    local alternatives, partners = clientRivals(link)
    if partners then
        return alternatives, partners
    end
    if not alternatives or hands then
        return Equipment.RuleRivals(invType, Equipment.Worn, style)
    end
    -- An empty slot the item could take (the second ring or trinket) beats any rival; the client
    -- compares with what's worn, so offer it too.
    for _, slots in ipairs(ruleSlots(invType)) do
        if #slots == 1 and not Equipment.Worn(slots[1]) then
            alternatives[#alternatives + 1] = {}
        end
    end
    return alternatives
end

-- Equipment sets ------------------------------------------------------------------------------
-- The sets the player saves in Blizzard's Equipment Manager. Forever has C_EquipmentSet (another
-- installed addon lists and saves sets with it, 1.60.1); UseEquipmentSet is Mainline's and
-- **unverified** in game here, so everything probes.

---Whether this client has equipment sets an addon can put on.
---@return boolean
function Equipment.HasSets()
    local sets = _G.C_EquipmentSet
    return sets ~= nil and sets.GetEquipmentSetIDs ~= nil and sets.GetEquipmentSetInfo ~= nil
        and sets.UseEquipmentSet ~= nil
end

---The character's equipment sets, in the Equipment Manager's order.
---@return { id: number, name: string, icon: any, worn: boolean }[]
function Equipment.Sets()
    local out = {}
    if not Equipment.HasSets() then
        return out
    end
    local sets = _G.C_EquipmentSet
    for _, id in ipairs(sets.GetEquipmentSetIDs() or {}) do
        local name, icon, _, worn = sets.GetEquipmentSetInfo(id)
        if ns.IsText(name, true) then
            out[#out + 1] = { id = id, name = name, icon = icon, worn = worn == true }
        end
    end
    return out
end

---Puts an equipment set on, by its name. The game changes no gear in combat (weapons aside), so
---call it out of combat.
---@param name string
---@return boolean? asked true when the game was asked, false when the set is worn already, nil when there's no such set
function Equipment.UseSet(name)
    for _, set in ipairs(Equipment.Sets()) do
        if set.name == name then
            if set.worn then
                return false
            end
            _G.C_EquipmentSet.UseEquipmentSet(set.id)
            return true
        end
    end
    return nil
end

-- Items in equipment sets -------------------------------------------------------------------------
-- Which bag and bank slots hold an item one of the character's sets uses, for a mark on it
-- (Equipment Set Icons). By the item's place, so of two copies of an item only the set's is marked:
-- C_EquipmentSet.GetItemLocations gives each set's items as places packed into a number, as
-- Blizzard's EquipmentManager_GetLocationData reads them (Gethe `forever` branch,
-- Blizzard_FrameXML/Shared/EquipmentManager.lua and Blizzard_FrameXMLBase/Constants.lua, read
-- 2026-12-09). Read here rather than by calling Blizzard's function, so it's checked offline.
-- Without GetItemLocations, Mainline's per-slot C_Container.GetContainerItemEquipmentSetInfo; without
-- that too, any copy of an item a set lists (GetItemIDs). That GetItemLocations answers on Forever
-- and how it packs a bank tab's slot are **unverified** in game, so each step probes.
--
-- Worked out once and kept until the sets or the items in the bags change: the events below forget
-- it, listened to from the first question on.

-- ITEM_INVENTORY_LOCATION_PLAYER, _BAGS, _BANK, and 2 ^ ITEM_INVENTORY_BAG_BIT_OFFSET (8).
local LOCATION_PLAYER, LOCATION_BAGS, LOCATION_BANK = 0x100000, 0x200000, 0x400000
local BAG_SHIFT = 256
-- The bags before the first bank tab (ITEM_INVENTORY_BANK_BAG_OFFSET, the equipped bags and the
-- reagent bag), when the client doesn't say.
local BANK_BAG_OFFSET = 5
local SET_EVENTS = { "EQUIPMENT_SETS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED",
    "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED" }

local function hasFlag(location, flag)
    return floor(location / flag) % 2 == 1
end

---Where a set's item is, from a number C_EquipmentSet.GetItemLocations gives: worn (`slot` its
---inventory slot), or in a bag or bank tab (`bag` and `slot` for C_Container). Nil for a number
---that is no place: -1 (the item wasn't found), 0 (the set empties the slot), 1 (it ignores it).
---@param location any
---@param bankOffset number the bags before the first bank tab
---@return { worn: boolean, bank: boolean, bag: number?, slot: number }?
function Equipment.UnpackLocation(location, bankOffset)
    if not (ns.IsNumber(location) and location >= LOCATION_PLAYER) then
        return nil
    end
    local bags, bank = hasFlag(location, LOCATION_BAGS), hasFlag(location, LOCATION_BANK)
    local slot = location % LOCATION_PLAYER -- every flag is above the place
    if not bags then
        return { worn = not bank and hasFlag(location, LOCATION_PLAYER), bank = bank, slot = slot }
    end
    local bag = floor(slot / BAG_SHIFT)
    return { worn = false, bank = bank, bag = bank and bag + bankOffset or bag, slot = slot % BAG_SHIFT }
end

---The bag and bank slots in sets, from each set's GetItemLocations table: bag -> slot -> true.
---Worn items and numbers that are no place are left out.
---@param lists table[] one GetItemLocations answer per set
---@param bankOffset number
---@return table<number, table<number, boolean>>
function Equipment.SetSlots(lists, bankOffset)
    local out = {}
    for _, locations in ipairs(lists) do
        for _, location in pairs(locations) do
            local place = Equipment.UnpackLocation(location, bankOffset)
            if place and place.bag then
                local slots = out[place.bag] or {}
                out[place.bag] = slots
                slots[place.slot] = true
            end
        end
    end
    return out
end

local inSets -- what's in a set, worked out on the first question: { slots, perSlot?, ids? }
local setsListening = false

local function forgetSets()
    inSets = nil
end

local function bankOffset()
    local offset = _G.ITEM_INVENTORY_BANK_BAG_OFFSET or _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS
    return ns.IsNumber(offset) and offset or BANK_BAG_OFFSET
end

local function readSets()
    local out = { slots = {} }
    local api = _G.C_EquipmentSet
    local ids = api and api.GetEquipmentSetIDs and api.GetEquipmentSetIDs()
    if type(ids) ~= "table" or not next(ids) then
        return out
    end
    if api.GetItemLocations then
        local lists = {}
        for _, id in ipairs(ids) do
            local locations = api.GetItemLocations(id)
            lists[#lists + 1] = type(locations) == "table" and locations or {}
        end
        out.slots = Equipment.SetSlots(lists, bankOffset())
    elseif _G.C_Container and _G.C_Container.GetContainerItemEquipmentSetInfo then
        out.perSlot = {} -- "bag:slot" -> the game's answer, asked as each slot is
    elseif api.GetItemIDs then
        -- By item only: every copy of an item a set holds is marked.
        out.ids = {}
        for _, id in ipairs(ids) do
            for _, itemID in pairs(api.GetItemIDs(id) or {}) do
                if ns.IsNumber(itemID) and itemID > 0 then
                    out.ids[itemID] = true
                end
            end
        end
    end
    return out
end

---Whether the item in a bag or bank slot is in one of the character's equipment sets. Kept until
---the sets or the bags change, so it's cheap to ask for every slot each time a bag draws.
---@param bag number
---@param slot number
---@param link string? the slot's item, read only when the client can answer by item alone
---@return boolean
function Equipment.InSet(bag, slot, link)
    if not setsListening then
        setsListening = true
        for _, event in ipairs(SET_EVENTS) do
            if ns.HasEvent(event) then
                ns.On(event, forgetSets)
            end
        end
    end
    inSets = inSets or readSets()
    local slots = inSets.slots[bag]
    if slots and slots[slot] then
        return true
    end
    local perSlot = inSets.perSlot
    if perSlot then
        local key = bag .. ":" .. slot
        local answer = perSlot[key]
        if answer == nil then
            answer = _G.C_Container.GetContainerItemEquipmentSetInfo(bag, slot) and true or false
            perSlot[key] = answer
        end
        return answer
    end
    if inSets.ids and link then
        local itemID = C_Item.GetItemInfoInstant(link)
        return itemID ~= nil and inSets.ids[itemID] == true
    end
    return false
end
