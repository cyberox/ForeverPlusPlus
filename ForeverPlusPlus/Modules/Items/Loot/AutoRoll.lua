-- Loot's Auto Roll: rolls on group loot by itself where the player set a rule: Greed or Pass on
-- gear the character can't use, and Greed on green items that bind when equipped, and says in chat
-- what it rolled. It never rolls Need, and never on an item that binds when picked up: the game
-- asks the player to confirm that roll (CONFIRM_LOOT_ROLL, which only Blizzard's popup answers,
-- with ConfirmLootRoll). AutoRollRules.lua has the rules; this file reads the roll and the item,
-- and rolls.
--
-- From the `forever` branch of Gethe/wow-ui-source (2026-12-06): START_LOOT_ROLL (rollID, rollTime)
-- opens a roll (LootDocumentation.lua), GetLootRollItemInfo(rollID) gives the item's quality and
-- bindOnPickUp and whether the player may Greed (canGreed; canTransmog shows a Transmog button in
-- its place), and RollOnLoot(rollID, rollType) is what Blizzard's own roll buttons call
-- (GroupLootFrame.xml), with no confirm for anything but a bind on pickup item. Once a roll is
-- made the game takes its frame away (CANCEL_LOOT_ROLL), as after a click. On Mainline RollOnLoot
-- isn't protected and addons call it from START_LOOT_ROLL; on Forever that is **Unverified**, so
-- each call is noted (ns.Errors.Note) and a refusal (ADDON_ACTION_BLOCKED or _FORBIDDEN) stops the
-- part until /reload, with a notice saying so, instead of repeating it on every roll.
local _, ns = ...

local format, pairs, next, huge = string.format, pairs, next, math.huge
local GetLootRollItemInfo, GetLootRollItemLink = GetLootRollItemInfo, GetLootRollItemLink
local RollOnLoot = RollOnLoot
local IsInRaid, C_Item = IsInRaid, C_Item

local L = ns.L
local Equipment = ns.Equipment
local internal = ns.modules.Loot.internal.autoRoll

local module = ns.modules.Loot:NewPart({
    key = "autoRoll", name = L.AUTOROLL_TITLE, description = L.AUTOROLL_DESC,
    section = L.AUTOROLL_TITLE,
}, {
    autoRoll = false, -- it rolls in the player's name
    autoRollUnusable = "greed", -- "greed", "pass", or "off": gear the character can't use
    autoRollGreens = "off", -- "greed" or "off": green items that bind when equipped
    autoRollRaids = true, -- Not in Raids: leave every roll alone in a raid group
    autoRollSkipKey = "shift",
    autoRollChat = "global",
})
module.added = "2.0.0"
module.quickToggle = "loot"
module.chatKey = "autoRollChat"

function module:IsAvailable()
    return RollOnLoot ~= nil and GetLootRollItemInfo ~= nil and GetLootRollItemLink ~= nil
        and C_Item ~= nil and C_Item.GetItemInfo ~= nil
end

local NOTE = "Auto Roll: RollOnLoot"
local refused = false -- the game refused a roll from an addon; stop until /reload

function module:Problem()
    return refused
end

module.notice = {
    { text = L.AUTOROLL_NOTICE, description = L.AUTOROLL_NOTICE_DESC },
    {
        text = L.AUTOROLL_REFUSED,
        description = L.AUTOROLL_REFUSED_DESC,
        shown = function()
            return refused
        end,
    },
}

module:AddOptions({
    {
        key = "autoRollUnusable",
        name = L.AUTOROLL_UNUSABLE,
        description = L.AUTOROLL_UNUSABLE_DESC,
        choices = {
            { "greed", L.AUTOROLL_GREED },
            { "pass", L.AUTOROLL_PASS },
            { "off", L.AUTOROLL_OFF },
        },
    },
    {
        key = "autoRollGreens",
        name = L.AUTOROLL_GREENS,
        description = L.AUTOROLL_GREENS_DESC,
        choices = {
            { "greed", L.AUTOROLL_GREED },
            { "off", L.AUTOROLL_OFF },
        },
    },
    { key = "autoRollRaids", name = L.AUTOROLL_RAIDS, description = L.AUTOROLL_RAIDS_DESC },
    ns.Keys.Option("autoRollSkipKey", { name = L.SKIP_KEY, description = L.AUTOROLL_KEY_DESC }),
    ns.ChatOption({ key = "autoRollChat", description = L.AUTOROLL_CHAT_DESC }),
})

-- The line a roll says in chat: what was rolled on the item, and why.
local function rolledText(rollType, why, link)
    if why == "greens" then
        return format(L.AUTOROLL_GREED_GREEN, link)
    elseif rollType == internal.PASS then
        return format(L.AUTOROLL_PASS_UNUSABLE, link)
    end
    return format(L.AUTOROLL_GREED_UNUSABLE, link)
end

-- The Settings page's example: the roll the options would make first, on a made-up item, once the
-- client has the item.
function module:example()
    local db, Previews = self.db, ns.Previews
    if db.autoRollUnusable ~= "off" then
        local link = Previews.ItemLink(Previews.ITEM.helm)
        local rollType = db.autoRollUnusable == "pass" and internal.PASS or internal.GREED
        return link and rolledText(rollType, "unusable", link) or nil
    elseif db.autoRollGreens == "greed" then
        local link = Previews.ItemLink(Previews.ITEM.green)
        return link and rolledText(internal.GREED, "greens", link) or nil
    end
    return nil
end

-- A flag from the game as true or false, or nil when it can't be read.
local function flag(value)
    if not ns.IsReadable(value) then
        return nil
    end
    return value and true or false
end

-- The roll and its item as AutoRollRules.lua reads them, or nil while the client hasn't loaded
-- the item (GET_ITEM_INFO_RECEIVED follows).
local function readRoll(rollID)
    local _, _, _, quality, bindOnPickUp, _, canGreed = GetLootRollItemInfo(rollID)
    local link = GetLootRollItemLink(rollID)
    if not ns.IsText(link, true) then
        return nil
    end
    local name, _, _, _, minLevel, _, _, _, equipLoc, _, _, classID = C_Item.GetItemInfo(link)
    if not name then
        return nil
    end
    local gear = (classID == Equipment.WEAPON or classID == Equipment.ARMOR)
        and ns.IsText(equipLoc, true) and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE"
    return {
        link = link,
        bindOnPickUp = flag(bindOnPickUp),
        canGreed = flag(canGreed),
        quality = ns.IsNumber(quality) and quality or nil,
        gear = gear,
        -- Gear the character can't use whatever their level: one they're only too low for is theirs.
        usable = not gear or Equipment.CanUse(link, ns.IsNumber(minLevel) and minLevel or nil, huge),
        bindsOnEquip = Equipment.BindsOnEquip(link) == true,
    }
end

local waiting = {} -- rollID -> the state when it opened, for rolls whose item isn't loaded yet
local onItemInfo

local function stopWaiting(rollID)
    waiting[rollID] = nil
    if next(waiting) == nil then
        module:Off("GET_ITEM_INFO_RECEIVED", onItemInfo)
    end
end

-- Rolls on `rollID` as the rules say, with the state it opened in. False while its item isn't
-- loaded yet.
local function try(rollID, state)
    if refused then
        return true
    end
    local item = readRoll(rollID)
    if not item then
        return false
    end
    local db = module.db
    local rollType, why = internal.Decide(item, {
        unusable = db.autoRollUnusable,
        greens = db.autoRollGreens,
        notInRaids = db.autoRollRaids,
    }, state)
    if rollType then
        ns.Errors.Note(NOTE)
        RollOnLoot(rollID, rollType)
        if not refused then
            module:Print(rolledText(rollType, why, item.link))
        end
    end
    return true
end

function onItemInfo()
    for rollID, state in pairs(waiting) do
        if try(rollID, state) then
            stopWaiting(rollID)
        end
    end
end

local function onStart(_, rollID)
    if not ns.IsNumber(rollID) then
        return
    end
    local state = {
        inRaid = ns.IsTrue(IsInRaid()),
        skip = ns.Keys.IsDown(module.db.autoRollSkipKey),
    }
    if state.skip or refused or try(rollID, state) then
        return
    end
    waiting[rollID] = state
    module:On("GET_ITEM_INFO_RECEIVED", onItemInfo)
end

local function onCancel(_, rollID)
    if waiting[rollID] then
        stopWaiting(rollID)
    end
end

local function onCancelAll()
    for rollID in pairs(waiting) do
        stopWaiting(rollID)
    end
end

local function onRefused(_, addon)
    if not refused and ns.Errors.Refused(addon, NOTE) then
        refused = true
        onCancelAll()
        ns.RefreshSetting(module.name)
    end
end

function module:OnEnable()
    self:On("START_LOOT_ROLL", onStart)
    self:On("CANCEL_LOOT_ROLL", onCancel)
    if ns.HasEvent("CANCEL_ALL_LOOT_ROLLS") then
        self:On("CANCEL_ALL_LOOT_ROLLS", onCancelAll)
    end
    self:On("ADDON_ACTION_BLOCKED", onRefused)
    self:On("ADDON_ACTION_FORBIDDEN", onRefused)
end

function module:OnDisable()
    for rollID in pairs(waiting) do
        waiting[rollID] = nil
    end
end
