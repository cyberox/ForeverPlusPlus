-- Loot's Fast Loot (a module of its own, FastLoot, up to 1.10.0): with auto loot on, take every
-- item the moment the loot is ready instead of waiting for the loot window to open and empty one
-- slot at a time. It follows the game's own auto loot setting and its modifier key, so looting by
-- hand still works the same way.
--
-- Hide Loot Window: when the server opens the loot before the items are gone, Blizzard's LootFrame
-- still opens and slides each item out, the flash players see. While the loot is being taken
-- automatically, the window's own pieces (its children and regions) are made see-through, and put
-- back as soon as anything is left to loot by hand or the window closes.
--
-- The order, from the `forever` branch of Gethe/wow-ui-source (2026-12-01):
-- 1. LOOT_READY: Fast Loot's pass calls LootSlot on every slot. LootFrame doesn't listen to it.
-- 2. LOOT_OPENED (autoLoot, isFromItem), a SynchronousEvent like the rest of them
--    (LootDocumentation.lua): LootFrameMixin:OnEvent fills its ScrollBox (SetDataProvider), then
--    shows itself, by ShowUIPanel (FramePositionDelegate:SetAttribute("panel-show"), handled in
--    the same call) or, with Loot Under Mouse or the controller interface, a plain Show. OnShow
--    fires inside that, then ScrollingFlatPanelMixin.Open plays ShowAnim on the frame's own alpha.
--    Our OnEvent hook runs right after, in the same event, before anything is drawn. The rows are
--    frames the ScrollBox's view acquires under its ScrollTarget, so they're under the ScrollBox
--    and take its alpha.
-- 3. LOOT_SLOT_CLEARED per slot as the server answers (registered by OnShow): each row slides out.
-- 4. LOOT_CLOSED: Close plays HideAnim (0.1 seconds), whose OnFinished hides the frame (OnHide).
-- The decision is made at LOOT_OPENED from its own autoLoot flag, not from when our pass ran, so
-- it holds whichever of LOOT_READY and LOOT_OPENED comes first, and when the pass skipped a second
-- corpse inside its 0.3 seconds. Not LootFrame's own alpha: ShowAnim and HideAnim set it and keep
-- their final value (setToFinalAlpha, ScrollingFlatPanel.xml). And while hidden, a frame of ours
-- looks every frame for a piece that isn't see-through (one Blizzard showed again, or one made
-- after we hid) and hides it too, so a late piece can't show for more than the frame it came in.
-- Nothing of Blizzard's is stopped, unregistered, or called: the window opens, closes, and plays
-- its sounds as it always does, only unseen. LootFrame isn't a protected frame, so this works in
-- combat.
local _, ns = ...

local GetTime, GetNumLootItems, LootSlot = GetTime, GetNumLootItems, LootSlot
local IsModifiedClick, C_CVar, GetNetStats = IsModifiedClick, C_CVar, GetNetStats
local CreateFrame, ipairs, pairs, format, tostring, math = CreateFrame, ipairs, pairs, format, tostring, math

local L = ns.L

local module = ns.modules.Loot:NewPart({
    key = "fastLoot", name = L.FASTLOOT_TITLE, description = L.FASTLOOT_DESC,
    section = L.FASTLOOT_TITLE,
}, { hideWindow = false, fastLootLog = false })
module.quickToggle = "loot"

-- With the game's auto loot off, only loot taken while holding its modifier is fast, which looks
-- like the module doing nothing.
module.notice = ns.CVars.OffNotice(module, "autoLootDefault", L.FASTLOOT_BLIZZARD_OFF,
    L.FASTLOOT_BLIZZARD_OFF_DESC)

module:AddOptions({
    { key = "hideWindow", name = L.FASTLOOT_HIDE_WINDOW, description = L.FASTLOOT_HIDE_WINDOW_DESC,
        added = "2.0.0" },
    { key = "fastLootLog", name = L.FASTLOOT_LOG, description = L.FASTLOOT_LOG_DESC, debug = true,
        debugSection = L.DEBUG_SECTION_LOGGING, added = "2.0.0" },
})

-- LOOT_READY can fire more than once for the same corpse; loot it once.
local DELAY = 0.3
local last = 0

-- Shown again once this long passes with no slot taken: what's left needs a click (a roll, master
-- loot, an item the game holds back). Each slot taken waits this long again. The first slot comes
-- a round trip to the server after our pass, so the player's latency is added, twice over.
local STALLED = 0.4
local STALLED_MAX = 1.2
-- After LOOT_CLOSED Blizzard fades the window out over 0.1 seconds and hides it; OnHide shows our
-- pieces again then. This is in case it never hides.
local CLOSING = 0.5

local hidden -- each piece made see-through, and the alpha to give it back, while the window is hidden
local sweeper -- our frame whose OnUpdate keeps the pieces see-through, made the first time
local timer = ns.Frames.Timer(module)

local function log(text, ...)
    if module.db.fastLootLog then
        ns.Print(format(L.FASTLOOT_LOG_LINE, GetTime(), format(text, ...)))
    end
end

local function stalled()
    local _, _, home, world = GetNetStats()
    local latency = math.max(home or 0, world or 0) / 1000
    return math.min(STALLED + 2 * latency, STALLED_MAX)
end

-- Makes see-through each piece that isn't, keeping the alpha Blizzard last gave it. Returns how
-- many it hid.
local function sweep()
    local count = 0
    local function keep(piece)
        local alpha = piece:GetAlpha()
        if alpha > 0 then
            if hidden[piece] and module.db.fastLootLog then
                log(L.FASTLOOT_LOG_AGAIN, piece:GetDebugName(), alpha)
            end
            hidden[piece] = alpha
            piece:SetAlpha(0)
            count = count + 1
        end
    end
    for _, piece in ipairs({ LootFrame:GetChildren() }) do
        keep(piece)
    end
    for _, piece in ipairs({ LootFrame:GetRegions() }) do
        keep(piece)
    end
    return count
end

local function onUpdate()
    if hidden then
        sweep()
    end
end

local function hide()
    if hidden then
        return
    end
    hidden = {}
    log(L.FASTLOOT_LOG_HIDE, sweep())
    sweeper = sweeper or CreateFrame("Frame")
    sweeper:SetScript("OnUpdate", onUpdate)
end

-- Puts the window's pieces back as they were.
local function show(why)
    timer:Cancel()
    if not hidden then
        return
    end
    sweeper:SetScript("OnUpdate", nil)
    for piece, alpha in pairs(hidden) do
        piece:SetAlpha(alpha)
    end
    hidden = nil
    log(L.FASTLOOT_LOG_SHOW, why)
end

local function showStalled()
    show(L.FASTLOOT_LOG_WHY_STALLED)
end

local function showClosing()
    show("LOOT_CLOSED")
end

-- This loot is left to the game, until it closes: the game refused our pass (seen 2026-12-05,
-- ADDON_ACTION_FORBIDDEN 26 times in four seconds over an item's loot), or a pass took nothing
-- and the loot came ready again, which would only repeat it. The game's own auto loot still
-- takes it, a slot at a time.
local NOTE = "Fast Loot: LootSlot"
local stopped -- true for the loot that's open
local pending -- a pass ran and no slot has been taken since

local function stop(why)
    stopped = true
    show(why)
end

local function onSlotCleared()
    pending = nil
end

local function onLootClosed()
    stopped, pending = nil, nil
end

local function onRefused(event, addon)
    if ns.Errors.Refused(addon, NOTE) then
        stop(event)
    end
end

local function onLootReady(_, autoLoot)
    local now = GetTime()
    if stopped then
        return
    end
    if now - last < DELAY then
        log(L.FASTLOOT_LOG_READY, tostring(autoLoot), GetNumLootItems(), L.FASTLOOT_LOG_TOO_SOON)
        return
    end
    if pending then
        stop("LOOT_READY")
        return
    end
    -- Auto loot is the CVar, flipped while the auto loot modifier (Shift by default) is held.
    if C_CVar.GetCVarBool("autoLootDefault") == IsModifiedClick("AUTOLOOTTOGGLE") then
        log(L.FASTLOOT_LOG_READY, tostring(autoLoot), GetNumLootItems(), L.FASTLOOT_LOG_BY_HAND)
        return
    end
    last = now
    log(L.FASTLOOT_LOG_READY, tostring(autoLoot), GetNumLootItems(), L.FASTLOOT_LOG_LOOTING)
    local count = GetNumLootItems()
    if count < 1 then
        return
    end
    pending = true
    ns.Errors.Note(NOTE)
    -- Last slot first, so taking one doesn't shift the ones still to take.
    for i = count, 1, -1 do
        LootSlot(i)
    end
end

-- Whether to hide the window LOOT_OPENED has just shown: the game is taking the loot by itself
-- (its autoLoot flag is the auto loot setting and key, as our pass reads them), and not with the
-- controller interface on, where Blizzard moves the controller's focus to the window, which mustn't
-- land on one that can't be seen, nor in Edit Mode, which shows the window to place it.
local function shouldHide(autoLoot)
    return ns.IsTrue(autoLoot) and LootFrame:IsShown() and not LootFrame.isInEditMode
        and not ns.Gamepad.On()
end

-- After Blizzard's own handler, in the same event, before the window is drawn. A loot addon that
-- takes LootFrame's events away, or replaces it, leaves this nothing to do.
local function onLootFrameEvent(_, event, autoLoot)
    if not module.db.hideWindow then
        return
    end
    if event == "LOOT_OPENED" then
        log(L.FASTLOOT_LOG_OPENED, tostring(autoLoot), GetNumLootItems(),
            tostring(LootFrame:IsShown()))
        if shouldHide(autoLoot) then
            hide()
            timer:Start(stalled(), showStalled)
        end
    elseif not hidden then
        return
    elseif event == "LOOT_SLOT_CLEARED" then
        timer:Start(stalled(), showStalled)
    elseif event == "LOOT_CLOSED" then
        log(L.FASTLOOT_LOG_CLOSED)
        timer:Start(CLOSING, showClosing)
    end
end

local function onShown()
    log(L.FASTLOOT_LOG_SHOWN, tostring(hidden ~= nil))
end

local function onHidden()
    show("OnHide")
end

-- Something the player has to see to: a bind on pickup item to confirm, or bags too full to take
-- the rest.
local function onBind()
    show("LOOT_BIND_CONFIRM")
end

local function onError(_, _, message)
    if hidden and ns.IsText(message) and (message == ERR_INV_FULL or message == ERR_ITEM_MAX_COUNT) then
        show("UI_ERROR_MESSAGE")
    end
end

module:OnWhile("hideWindow", {
    LOOT_BIND_CONFIRM = onBind,
    UI_ERROR_MESSAGE = onError,
})

local function hookLootFrame()
    if module.db.hideWindow and LootFrame then
        module:HookScript(LootFrame, "OnEvent", onLootFrameEvent)
        module:HookScript(LootFrame, "OnShow", onShown)
        module:HookScript(LootFrame, "OnHide", onHidden)
    end
end

function module:OnEnable()
    self:On("LOOT_READY", onLootReady)
    self:On("LOOT_SLOT_CLEARED", onSlotCleared)
    self:On("LOOT_CLOSED", onLootClosed)
    self:On("ADDON_ACTION_BLOCKED", onRefused)
    self:On("ADDON_ACTION_FORBIDDEN", onRefused)
    hookLootFrame()
end

function module:OnDisable()
    show(L.FASTLOOT_LOG_WHY_OFF)
    stopped, pending = nil, nil
end

function module:OnOptionChanged(key)
    if key == "hideWindow" then
        if self.db.hideWindow then
            hookLootFrame()
        else
            show(L.FASTLOOT_LOG_WHY_OFF)
        end
    end
end
