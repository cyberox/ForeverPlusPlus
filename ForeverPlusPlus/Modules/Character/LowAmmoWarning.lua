-- Low Ammo Warning: says once when the ammo in the ammo slot, counted across the bags, drops below
-- the count the player picks, and once more when it runs out, so they restock before a pull. It
-- looks and works as Durability Warning does: a chat line naming the ammo, red text in the middle
-- of the screen where the game says "Inventory is full" (ns.Frames.ErrorMessage), and a sound
-- from ns.Sounds, each its own option.
--
-- It warns only when the level gets worse (ns.Ammo.ShouldWarn): low, then out. Buying or looting
-- more brings the level back up, and the next drop warns again; putting other ammo in the slot
-- that's low too warns again for it. Firing changes the bags with every shot, so a look waits
-- for them to settle. Nothing is said while the ranged weapon fires no ammo (ns.Ammo.UsesAmmo):
-- a wand, a thrown weapon, or none. After logging in, ammo that's already low gets one quiet
-- warning once the world has loaded; a reload or a loading screen says nothing new.
local _, ns = ...

local format = string.format
local GetInventoryItemLink = GetInventoryItemLink

local L = ns.L
local Ammo = ns.Ammo

local module = ns.NewModule("LowAmmoWarning", L.LOWAMMOWARNING_DESC, {
    enabled = false,
    threshold = 200, -- a stack of arrows or bullets
    out = true,
    alert = true,
    sound = "off", -- a key of ns.Sounds.CHOICES
    chat = false,
})
module.title = L.LOWAMMOWARNING_TITLE
module.category = "character"
module.added = "1.11.0"

module.options = {
    {
        key = "threshold", name = L.LOWAMMOWARNING_THRESHOLD,
        description = L.LOWAMMOWARNING_THRESHOLD_DESC,
        min = 50, max = 1000, step = 50, format = "%d",
    },
    { key = "out", name = L.LOWAMMOWARNING_OUT, description = L.LOWAMMOWARNING_OUT_DESC },
    { key = "alert", name = L.LOWAMMOWARNING_ALERT, description = L.LOWAMMOWARNING_ALERT_DESC },
    ns.Sounds.Option("sound", { description = L.LOWAMMOWARNING_SOUND_DESC }),
    ns.ChatOption({ description = L.LOWAMMOWARNING_CHAT_DESC }),
}

local SETTLE = 1 -- seconds of quiet after a bag or gear change before looking
local FIRST_LOOK = 5 -- seconds after loading in (or turning on) before the first look

local last -- the level last seen; nil until the first look after turning on
local lastItem -- the ammo last seen in the slot, so other ammo that's low warns again
local lastLink -- its link, to name it once it has run out and left the slot
local reloading -- this login is a /reload, so the first look only notes the level

---The warning level now, with the count and the ammo's item ID. "ok" while the ranged weapon
---fires no ammo.
local function current()
    if not Ammo.UsesAmmo() then
        return "ok"
    end
    local count, itemID = Ammo.Count()
    return Ammo.Level(count, module.db.threshold, module.db.out), count, itemID
end

-- The ammo's link, or the last one seen once the slot is empty.
local function ammoLink()
    local link = GetInventoryItemLink("player", Ammo.SLOT)
    if ns.IsText(link, true) then
        lastLink = link
    end
    return lastLink
end

---Says the warning for `level` in every way the player turned on; `quiet` (the first look after
---logging in) only in chat, or on screen when chat is off, and without the sound.
local function warn(level, count, quiet)
    local db = module.db
    count = count or 0
    local link = ammoLink()
    local chat, alert
    if level == "out" then
        chat = link and format(L.LOWAMMOWARNING_OUT_ITEM, link) or L.LOWAMMOWARNING_OUT_AMMO
        alert = L.LOWAMMOWARNING_ALERT_OUT
    else
        chat = link and format(ns.Text.Plural(L.LOWAMMOWARNING_LOW_ITEM, count), link, count)
            or format(ns.Text.Plural(L.LOWAMMOWARNING_LOW_AMMO, count), count)
        alert = format(ns.Text.Plural(L.LOWAMMOWARNING_ALERT_LOW, count), count)
    end
    module:Print(chat) -- nothing while Chat Messages is off
    if db.alert and not (quiet and db.chat) then
        ns.Frames.ErrorMessage(alert)
    end
    if not quiet then
        ns.Sounds.Play(db.sound)
    end
end

---Notes what's in the slot now; true when it's other ammo than last seen.
local function swapped(itemID)
    local changed = itemID ~= nil and lastItem ~= nil and itemID ~= lastItem
    if itemID ~= nil then
        lastItem = itemID
    end
    return changed
end

local function look()
    if last == nil then
        return -- the first look hasn't happened yet; it will see this too
    end
    local level, count, itemID = current()
    if swapped(itemID) then
        last = "ok" -- other ammo: its level is news
    end
    if Ammo.ShouldWarn(last, level) then
        warn(level, count)
    end
    last = level
end

local queueLook = ns.Frames.Coalesce(look, SETTLE, module)
local firstTimer = ns.Frames.Timer(module)

local function firstLook()
    local level, count, itemID = current()
    swapped(itemID)
    if not reloading and Ammo.ShouldWarn(nil, level) then
        warn(level, count, true)
    end
    last = level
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
    last, lastItem, lastLink, reloading = nil, nil, nil, false
    self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
    self:On("BAG_UPDATE_DELAYED", queueLook)
    self:On("PLAYER_EQUIPMENT_CHANGED", queueLook)
    self:OnUnit("UNIT_INVENTORY_CHANGED", { "player" }, queueLook)
    -- Turned on live, no PLAYER_ENTERING_WORLD follows; at login this run is replaced by its own.
    firstTimer:Start(FIRST_LOOK, firstLook)
end

function module:OnDisable()
    last, lastItem, lastLink = nil, nil, nil
end

-- Picking a sound plays it. A new threshold, or Warn when Out, takes the level as it is now
-- without warning, so changing them doesn't set one off; the next drop past it does.
function module:OnOptionChanged(key)
    if key == "sound" then
        ns.Sounds.Play(self.db.sound)
    elseif (key == "threshold" or key == "out") and last ~= nil then
        last = current()
    end
end

-- Debug's Test Warning: the low warning as it would come now, in every way turned on.
module.debugActions = {
    {
        name = L.LOWAMMOWARNING_TEST, button = L.LOWAMMOWARNING_TEST_BUTTON,
        description = L.LOWAMMOWARNING_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS,
        fn = function()
            local count = Ammo.Count()
            warn("low", count and count > 0 and count or module.db.threshold - 1)
        end,
    },
}
