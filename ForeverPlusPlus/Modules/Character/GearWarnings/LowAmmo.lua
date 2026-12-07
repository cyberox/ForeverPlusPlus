-- Gear Warnings' Low Ammo Warning: says once when the ammo in the ammo slot, counted across the bags, drops below
-- the count the player picks, and once more when it runs out, so they restock before a pull. It
-- looks and works as Durability Warning does: a chat line naming the ammo, red text in the middle
-- of the screen where the game says "Inventory is full" (ns.Frames.ErrorMessage), and a sound
-- from ns.Sounds, each its own option. And, since those are gone in a moment, a line of its own
-- that stays on screen while the ammo is low (Keep on Screen), placed in Edit Mode.
--
-- It warns only when the level gets worse (ns.Ammo.ShouldWarn): low, then out. Buying or looting
-- more brings the level back up, and the next drop warns again; putting other ammo in the slot
-- that's low too warns again for it. Firing changes the bags with every shot, so a look waits
-- for them to settle. Nothing is said while the ranged weapon fires no ammo (ns.Ammo.UsesAmmo):
-- a wand, a thrown weapon, or none. After logging in, ammo that's already low gets one quiet
-- warning once the world has loaded; a reload or a loading screen says nothing new.
local _, ns = ...

local format, select = string.format, select
local GetInventoryItemLink, CreateFrame, UIParent = GetInventoryItemLink, CreateFrame, UIParent
local UnitClass = UnitClass

local L = ns.L
local Ammo = ns.Ammo
local Colors = ns.Colors

local module = ns.modules.GearWarnings:NewPart({
    key = "lowAmmo", name = L.LOWAMMOWARNING_TITLE, description = L.LOWAMMOWARNING_DESC,
    section = L.LOWAMMOWARNING_TITLE,
}, {
    lowAmmo = false,
    lowAmmoThreshold = 200, -- a stack of arrows or bullets
    out = true,
    lowAmmoAlert = true,
    keep = true, -- the count stays on screen while the ammo is low
    lowAmmoSound = "off", -- a key of ns.Sounds.CHOICES
    lowAmmoChat = "off",
    scale = 100, -- percent, the kept line's
    x = 0, -- its offset from the center of the screen
    y = 200,
    outline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the font's own
    smooth = "global",
})
module.added = "2.0.0"
module.chatKey = "lowAmmoChat"

module:AddOptions(ns.Options({
    {
        key = "lowAmmoThreshold", name = L.LOWAMMOWARNING_THRESHOLD,
        description = L.LOWAMMOWARNING_THRESHOLD_DESC,
        min = 50, max = 1000, step = 50, format = "%d",
    },
    { key = "out", name = L.LOWAMMOWARNING_OUT, description = L.LOWAMMOWARNING_OUT_DESC },
    { key = "lowAmmoAlert", name = L.LOWAMMOWARNING_ALERT, description = L.LOWAMMOWARNING_ALERT_DESC },
    -- Under On-Screen Alert: the alert is one or the other, the game's red line that fades or our
    -- line that stays, never both at once (a player's report of the warning showing twice).
    {
        key = "keep", name = L.LOWAMMOWARNING_KEEP, description = L.LOWAMMOWARNING_KEEP_DESC,
        requires = "lowAmmoAlert",
    },
    ns.Sounds.Option("lowAmmoSound", { description = L.LOWAMMOWARNING_SOUND_DESC }),
    ns.ChatOption({ key = "lowAmmoChat", description = L.LOWAMMOWARNING_CHAT_DESC }),
    -- The kept line's frame: its scale (Edit Mode's slider too) and its text's look.
    ns.EditMode.ScaleOption(nil, { section = L.EDITMODE_SECTION, requires = "keep" }),
    ns.Fonts.TextOptions(nil, { section = L.EDITMODE_SECTION, requires = "keep" }),
}))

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
    -- An empty ammo slot is news only to someone who shoots: a Hunter, or anyone who has had ammo
    -- in the slot since logging in. A Warrior or Rogue wearing a gun for its stats never put any
    -- in, and would otherwise read "Out of ammo" for good.
    if itemID == nil and lastItem == nil and select(2, UnitClass("player")) ~= "HUNTER" then
        return "ok"
    end
    return Ammo.Level(count, module.db.lowAmmoThreshold, module.db.out), count, itemID
end

-- The kept line ---------------------------------------------------------------------------------
-- The on-screen alert is the game's own error line, gone in a few seconds. This is a line of ours
-- that stays while the ammo is low (Keep on Screen), placed and scaled in Edit Mode: gold while
-- low, red once out, as Blizzard's durability figure goes yellow and then red.

local frame
local editing = false

local function newFrame(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(1, 1) -- fitted to the text, so its Edit Mode box is as big as what shows
    f:SetFrameStrata("MEDIUM")
    -- The text sits in a child that takes the scale, so the frame's own size and position stay
    -- in screen units for Edit Mode.
    f.inner = CreateFrame("Frame", nil, f)
    f.inner:SetSize(1, 1)
    f.inner:SetPoint("CENTER")
    f.text = f.inner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.text:SetPoint("CENTER")
    f:Hide()
    return f
end

-- Anchored by its center and fitted to its text at the scale now, so the text stays put.
local function place()
    frame.inner:SetScale(module.db.scale / 100)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", module.db.x, module.db.y)
    ns.EditMode.FitText(frame, frame.text)
end

-- Writes the line for `level` and `count` on a frame, and fits the frame to it.
local function draw(f, level, count)
    local db = module.db
    ns.Fonts.Apply(f.text, nil, nil, db.outline, db.smooth)
    if level == "out" or (count or 0) <= 0 then
        f.text:SetText(L.LOWAMMOWARNING_ALERT_OUT)
        f.text:SetTextColor(Colors.RED[1], Colors.RED[2], Colors.RED[3])
    else
        f.text:SetText(format(ns.Text.Plural(L.LOWAMMOWARNING_ALERT_LOW, count), count))
        f.text:SetTextColor(1, 0.82, 0) -- NORMAL_FONT_COLOR
    end
    ns.EditMode.FitText(f, f.text)
end

---The line for `level` and `count`, or hidden at "ok" or with Keep on Screen off. In Edit Mode it
---shows a sample, so it can be placed.
local function keep(level, count)
    if not frame then
        return
    end
    local db = module.db
    local kept = db.lowAmmoAlert and db.keep
    if editing and kept and level == "ok" then
        level, count = "low", db.lowAmmoThreshold - 1
    end
    if not kept or level == "ok" then
        frame:Hide()
        return
    end
    draw(frame, level, count)
    frame:Show()
end

-- The line Keep on Screen keeps, on the module's page: one under the count it warns at, as Edit
-- Mode's sample is.
module.preview = {
    stage = "frame",
    build = newFrame,
    paint = function(stage)
        stage.sample.inner:SetScale(module.db.scale / 100)
        draw(stage.sample, "low", module.db.lowAmmoThreshold - 1)
    end,
}

-- The ammo's link, or the last one seen once the slot is empty. Read only while ns.Ammo finds ammo
-- in the slot, since an empty one may still answer an item.
local function ammoLink()
    if not select(2, Ammo.Count()) then
        return lastLink
    end
    local link = GetInventoryItemLink("player", Ammo.SLOT)
    if ns.IsText(link, true) then
        lastLink = link
    end
    return lastLink
end

-- The chat line for `level` ("out" or low), naming the ammo when its link can be read.
local function chatText(level, link, count)
    if level == "out" then
        return link and format(L.LOWAMMOWARNING_OUT_ITEM, link) or L.LOWAMMOWARNING_OUT_AMMO
    end
    return link and format(ns.Text.Plural(L.LOWAMMOWARNING_LOW_ITEM, count), link, count)
        or format(ns.Text.Plural(L.LOWAMMOWARNING_LOW_AMMO, count), count)
end

-- The Settings page's example: one under the count it warns at, as the preview's kept line is.
function module:example()
    return chatText("low", nil, self.db.lowAmmoThreshold - 1)
end

---Says the warning for `level` in every way the player turned on; `quiet` (the first look after
---logging in) only in chat, or on screen when chat is off, and without the sound.
local function warn(level, count, quiet)
    local db = module.db
    count = count or 0
    local chat = chatText(level, ammoLink(), count)
    local alert
    if level == "out" then
        alert = L.LOWAMMOWARNING_ALERT_OUT
    else
        alert = format(ns.Text.Plural(L.LOWAMMOWARNING_ALERT_LOW, count), count)
    end
    module:Print(chat) -- nothing while Chat Messages is off
    -- With Keep on Screen the kept line is the alert, so the game's red line isn't shown as well.
    if db.lowAmmoAlert and not db.keep and not (quiet and module:ChatOn()) then
        ns.Frames.ErrorMessage(alert)
    end
    if not quiet then
        ns.Sounds.Play(db.lowAmmoSound)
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
    keep(level, count)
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
    keep(level, count)
end

-- Edit Mode opened or closed: a sample while it's open, what's true once it closes.
local function onEditMode(active)
    editing = active
    if last ~= nil or active then
        local level, count = current()
        keep(level, count)
    end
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
    frame = frame or newFrame(UIParent)
    place()
    ns.EditMode.RegisterModule(self, frame, L.LOWAMMOWARNING_TITLE, place, onEditMode)
    self:On("PLAYER_ENTERING_WORLD", onEnteringWorld)
    self:On("BAG_UPDATE_DELAYED", queueLook)
    self:On("PLAYER_EQUIPMENT_CHANGED", queueLook)
    self:OnUnit("UNIT_INVENTORY_CHANGED", { "player" }, queueLook)
    -- Turned on live, no PLAYER_ENTERING_WORLD follows; at login this run is replaced by its own.
    firstTimer:Start(FIRST_LOOK, firstLook)
end

function module:OnDisable()
    last, lastItem, lastLink = nil, nil, nil
    if frame then
        ns.EditMode.Unregister(frame)
        frame:Hide()
    end
end

-- Picking a sound plays it. A new threshold, or Warn when Out, takes the level as it is now
-- without warning, so changing them doesn't set one off; the next drop past it does.
function module:OnOptionChanged(key)
    if key == "lowAmmoSound" then
        ns.Sounds.Play(self.db.lowAmmoSound)
    elseif (key == "lowAmmoThreshold" or key == "out") and last ~= nil then
        last = current()
    end
    -- The kept line follows every option: on or off, the threshold, its scale, its text's look.
    if frame then
        place()
        if last ~= nil or editing then
            local level, count = current()
            keep(level, count)
        end
    end
end

-- Debug's Test Warning: the low warning as it would come now, in every way turned on.
module.debugActions = {
    {
        name = L.LOWAMMOWARNING_TEST, button = L.LOWAMMOWARNING_TEST_BUTTON,
        description = L.LOWAMMOWARNING_TEST_DESC, debugSection = L.DEBUG_SECTION_PREVIEWS,
        fn = function()
            local count = Ammo.Count()
            warn("low", count and count > 0 and count or module.db.lowAmmoThreshold - 1)
        end,
    },
    -- What the client answers for the ammo, so a player can tell us when a count is wrong.
    {
        name = L.LOWAMMOWARNING_PROBE, button = L.LOWAMMOWARNING_PROBE_BUTTON,
        description = L.LOWAMMOWARNING_PROBE_DESC, debugSection = L.DEBUG_SECTION_DIAGNOSTICS,
        whileOff = true,
        fn = function()
            local p = Ammo.Probe()
            ns.Print(format(L.LOWAMMOWARNING_PROBE_LINE, p.ranged, p.slot, p.slotByName, p.texture,
                p.itemID, p.class, p.slotCount, p.bagCount))
            ns.Print(format(L.LOWAMMOWARNING_PROBE_RESULT, p.usesAmmo, p.ammoNeeded, p.uses, p.count))
        end,
    },
}
