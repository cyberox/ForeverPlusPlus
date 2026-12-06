-- Gear Warnings' Low Reagents Warning: says once when a reagent the character's known spells use
-- up (ns.Reagents: Symbol of Kings, Arcane Powder, an Ankh, a Warlock's Soul Shards, ...), counted
-- across the bags, drops below the count the player picks, and once more when it runs out, so they
-- restock before they need it. It looks and works as Low Ammo Warning does: a chat line naming the
-- reagent, red text in the middle of the screen where the game says "Inventory is full"
-- (ns.Frames.ErrorMessage), and a sound from ns.Sounds, each its own option, under this part's
-- own names (lowReagentsAlert, ...).
--
-- Each reagent warns on its own, only when its level gets worse (ns.Reagents.ShouldWarn): low,
-- then out. Buying or looting more brings it back up, and the next drop warns again. A reagent
-- the bags haven't held since logging in (or turning this on) says nothing, so a spell whose
-- reagent the player never carries (a ritual they never cast) doesn't warn at every login. A cast
-- changes the bags, so a look waits for them to settle. After logging in, a reagent that's already
-- low gets one quiet warning once the world has loaded; a reload or a loading screen says nothing
-- new.
local _, ns = ...

local format, ipairs, select = string.format, ipairs, select
local C_Item = C_Item

local L = ns.L
local Reagents = ns.Reagents

local module = ns.modules.GearWarnings:NewPart({
    key = "lowReagents", name = L.LOWREAGENTS_TITLE, description = L.LOWREAGENTS_DESC,
    section = L.LOWREAGENTS_TITLE,
}, {
    lowReagents = false,
    lowReagentsThreshold = 5,
    lowReagentsOut = true,
    lowReagentsAlert = true,
    lowReagentsSound = "off", -- a key of ns.Sounds.CHOICES
    lowReagentsChat = false,
})
module.added = "2.0.0"
module.chatKey = "lowReagentsChat"
module.notice = {
    { text = L.LOWREAGENTS_NOTICE, description = L.LOWREAGENTS_NOTICE_DESC },
}

module:AddOptions({
    {
        key = "lowReagentsThreshold", name = L.LOWREAGENTS_THRESHOLD,
        description = L.LOWREAGENTS_THRESHOLD_DESC,
        min = 1, max = 20, step = 1, format = "%d",
    },
    { key = "lowReagentsOut", name = L.LOWREAGENTS_OUT, description = L.LOWREAGENTS_OUT_DESC },
    { key = "lowReagentsAlert", name = L.LOWREAGENTS_ALERT, description = L.LOWREAGENTS_ALERT_DESC },
    ns.Sounds.Option("lowReagentsSound", { description = L.LOWREAGENTS_SOUND_DESC }),
    ns.ChatOption({ key = "lowReagentsChat", description = L.LOWREAGENTS_CHAT_DESC }),
})

local SETTLE = 1 -- seconds of quiet after a bag or spell change before looking
local FIRST_LOOK = 5 -- seconds after loading in (or turning on) before the first look

local last -- item ID -> the level last seen; nil until the first look after turning on
local seen = {} -- item ID -> true once the bags have held it since turning on
local reloading -- this login is a /reload, so the first look only notes the levels

---Each needed reagent's level now: { itemID, level, count }, in Reagents.Needed's order.
local function current()
    local db, list = module.db, {}
    for _, reagent in ipairs(Reagents.Needed()) do
        local itemID = reagent.itemID
        local count = Reagents.Count(itemID)
        if count and count > 0 then
            seen[itemID] = true
        end
        list[#list + 1] = {
            itemID = itemID, count = count or 0,
            level = Reagents.Level(count, db.lowReagentsThreshold, db.lowReagentsOut, seen[itemID]),
        }
    end
    return list
end

-- The reagent's name for the on-screen line, and its link for chat; the generic word while the
-- client hasn't the item's data (it's asked for).
local function names(itemID)
    local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    local link = C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(itemID))
    if not (ns.IsText(name, true) and ns.IsText(link, true)) then
        if C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        end
        return ns.IsText(name, true) and name or L.LOWREAGENTS_REAGENT,
            ns.IsText(link, true) and link or L.LOWREAGENTS_REAGENT
    end
    return name, link
end

-- The chat line for `level` ("out" or low) of the reagent `link` names.
local function chatText(level, link, count)
    if level == "out" then
        return format(L.LOWREAGENTS_OUT_ITEM, link)
    end
    return format(ns.Text.Plural(L.LOWREAGENTS_LOW_ITEM, count), link, count)
end

local SACRED_CANDLE = ns.GameData.Item(17029, "Sacred Candle")

-- The Settings page's example: one under the count it warns at.
function module:example()
    local link = ns.Previews.ItemLink(SACRED_CANDLE)
    return link and chatText("low", link, self.db.lowReagentsThreshold - 1) or nil
end

---Says the warning for one reagent at `level` in every way the player turned on; `quiet` (the
---first look after logging in) only in chat, or on screen when chat is off, and without a sound.
---Returns whether a sound is due.
local function warn(itemID, level, count, quiet)
    local db = module.db
    local name, link = names(itemID)
    module:Print(chatText(level, link, count)) -- nothing while Chat Messages is off
    if db.lowReagentsAlert and not (quiet and db.lowReagentsChat) then
        if level == "out" then
            ns.Frames.ErrorMessage(format(L.LOWREAGENTS_ALERT_OUT, name))
        else
            ns.Frames.ErrorMessage(format(ns.Text.Plural(L.LOWREAGENTS_ALERT_LOW, count), name, count))
        end
    end
    return not quiet
end

-- Looks at every reagent: each that got worse since the last look warns, with one sound for all.
local function look(quiet)
    local sound = false
    local now = {}
    for _, entry in ipairs(current()) do
        now[entry.itemID] = entry.level
        -- A reagent new to the list (a spell just learned) starts where it is, without a warning.
        local before = last[entry.itemID]
        if before == nil and not quiet then
            before = entry.level
        end
        if Reagents.ShouldWarn(before, entry.level) and not (quiet and reloading) then
            sound = warn(entry.itemID, entry.level, entry.count, quiet) or sound
        end
    end
    last = now
    if sound then
        ns.Sounds.Play(module.db.lowReagentsSound)
    end
end

local queueLook = ns.Frames.Coalesce(function()
    if last ~= nil then -- before the first look, it will see this too
        look(false)
    end
end, SETTLE, module)
local firstTimer = ns.Frames.Timer(module)

local function firstLook()
    last = {}
    look(true)
end

-- At login and /reload the world loads after OnEnable: wait for it, so the item counts and links
-- are there and the chat line isn't lost behind the loading screen. Later loading screens change
-- nothing.
local function onEnteringWorld(_, isInitialLogin, isReloadingUi)
    if last == nil then
        reloading = isReloadingUi and not isInitialLogin
        firstTimer:Start(FIRST_LOOK, firstLook)
    end
end

function module:OnEnable()
    last, reloading = nil, false
    seen = {}
    self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
    self:On("BAG_UPDATE_DELAYED", queueLook)
    self:On("SPELLS_CHANGED", queueLook)
    -- Turned on live, no PLAYER_ENTERING_WORLD follows; at login this run is replaced by its own.
    firstTimer:Start(FIRST_LOOK, firstLook)
end

function module:OnDisable()
    last = nil
end

-- Picking a sound plays it. A new threshold, or Warn when Out, takes the levels as they are now
-- without warning, so changing them doesn't set one off; the next drop past it does.
function module:OnOptionChanged(key)
    if key == "lowReagentsSound" then
        ns.Sounds.Play(self.db.lowReagentsSound)
    elseif (key == "lowReagentsThreshold" or key == "lowReagentsOut") and last ~= nil then
        local now = {}
        for _, entry in ipairs(current()) do
            now[entry.itemID] = entry.level
        end
        last = now
    end
end

-- Debug's Test Warning: the low warning for the first reagent the character needs (or a Sacred
-- Candle), as it would come now, in every way turned on.
module.debugActions = {
    {
        name = L.LOWREAGENTS_TEST, button = L.LOWREAGENTS_TEST_BUTTON,
        description = L.LOWREAGENTS_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS,
        fn = function()
            local first = Reagents.Needed()[1]
            local itemID = first and first.itemID or SACRED_CANDLE
            local count = Reagents.Count(itemID) or 0
            if warn(itemID, "low", count > 0 and count or module.db.lowReagentsThreshold - 1) then
                ns.Sounds.Play(module.db.lowReagentsSound)
            end
        end,
    },
}
