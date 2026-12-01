-- Fast Loot: with auto loot on, take every item the moment the loot is ready instead of waiting
-- for the loot window to open and empty one slot at a time. It follows the game's own auto loot
-- setting and its modifier key, so looting by hand still works the same way.
--
-- Hide Loot Window: when the server opens the loot before our pass has emptied it, Blizzard's
-- LootFrame still opens and slides each item out, the flash players see. While our pass is taking
-- everything, the window's own pieces (its children and regions) are made see-through, and put
-- back as soon as anything is left to loot by hand or the window closes. Not LootFrame itself:
-- its ShowAnim and HideAnim are alpha animations on the frame, and they'd fight our alpha there
-- (Blizzard_UIPanels_Game/Mainline/ScrollingFlatPanel.xml, Gethe `forever` branch). Nothing of
-- Blizzard's is stopped, unregistered, or called: the window opens, closes, and plays its sounds
-- as it always does, only unseen. LootFrame isn't a protected frame, so this works in combat.
local _, ns = ...

local GetTime, GetNumLootItems, LootSlot = GetTime, GetNumLootItems, LootSlot
local IsModifiedClick, C_CVar = IsModifiedClick, C_CVar
local ipairs, pairs = ipairs, pairs

local L = ns.L

local module = ns.NewModule("FastLoot", L.FASTLOOT_DESC, { enabled = true, hideWindow = true })
module.title = L.FASTLOOT_TITLE
module.category = "automation"
module.quickToggle = "loot"

-- With the game's auto loot off, only loot taken while holding its modifier is fast, which looks
-- like the module doing nothing.
module.notice = ns.CVars.OffNotice(module, "autoLootDefault", L.FASTLOOT_BLIZZARD_OFF,
    L.FASTLOOT_BLIZZARD_OFF_DESC)

module.options = {
    { key = "hideWindow", name = L.FASTLOOT_HIDE_WINDOW, description = L.FASTLOOT_HIDE_WINDOW_DESC,
        added = "1.11.0" },
}

-- LOOT_READY can fire more than once for the same corpse; loot it once.
local DELAY = 0.3
local last = 0

-- LOOT_OPENED follows LOOT_READY at once; one later than this isn't our pass's.
local OPENED_WITHIN = 1
-- Shown again once this long passes with no slot taken: what's left needs a click (a roll, master
-- loot, an item the game holds back). Each slot taken waits this long again.
local STALLED = 0.4
-- After LOOT_CLOSED Blizzard fades the window out over 0.1 seconds and hides it; OnHide shows our
-- pieces again then. This is in case it never hides (Edit Mode keeps it shown).
local CLOSING = 0.5

local passAt = 0 -- when our pass last ran with Hide Loot Window on
local hidden -- each piece made see-through, and its alpha before, while the window is hidden
local timer = ns.Frames.Timer(module)

local function each(list, fn)
    for _, piece in ipairs(list) do
        fn(piece)
    end
end

local function hide()
    if hidden then
        return
    end
    hidden = {}
    local function keep(piece)
        hidden[piece] = piece:GetAlpha()
        piece:SetAlpha(0)
    end
    each({ LootFrame:GetChildren() }, keep)
    each({ LootFrame:GetRegions() }, keep)
end

-- Puts the window's pieces back as they were.
local function show()
    timer:Cancel()
    if not hidden then
        return
    end
    for piece, alpha in pairs(hidden) do
        piece:SetAlpha(alpha)
    end
    hidden = nil
end

local function onLootReady()
    local now = GetTime()
    if now - last < DELAY then
        return
    end
    -- Auto loot is the CVar, flipped while the auto loot modifier (Shift by default) is held.
    if C_CVar.GetCVarBool("autoLootDefault") == IsModifiedClick("AUTOLOOTTOGGLE") then
        passAt = 0
        return
    end
    last = now
    -- With the controller interface on, Blizzard moves the controller's focus to the window, which
    -- mustn't land on one that can't be seen.
    passAt = (module.db.hideWindow and not ns.Gamepad.On()) and now or 0
    -- Last slot first, so taking one doesn't shift the ones still to take.
    for i = GetNumLootItems(), 1, -1 do
        LootSlot(i)
    end
end

-- After Blizzard's own handler, so LOOT_OPENED has already shown the window, before it's drawn.
-- A loot addon that takes LootFrame's events away, or replaces it, leaves this nothing to do.
local function onLootFrameEvent(_, event)
    if not module.db.hideWindow then
        return
    end
    if event == "LOOT_OPENED" then
        local ours = GetTime() - passAt < OPENED_WITHIN
        passAt = 0
        if ours and LootFrame:IsShown() then
            hide()
            timer:Start(STALLED, show)
        end
    elseif not hidden then
        return
    elseif event == "LOOT_SLOT_CLEARED" then
        timer:Start(STALLED, show)
    elseif event == "LOOT_CLOSED" then
        timer:Start(CLOSING, show)
    end
end

-- Something the player has to see to: a bind on pickup item to confirm, or bags too full to take
-- the rest.
local function onError(_, _, message)
    if hidden and ns.IsText(message) and (message == ERR_INV_FULL or message == ERR_ITEM_MAX_COUNT) then
        show()
    end
end

module:OnWhile("hideWindow", {
    LOOT_BIND_CONFIRM = show,
    UI_ERROR_MESSAGE = onError,
})

local function hookLootFrame()
    if module.db.hideWindow and LootFrame then
        module:HookScript(LootFrame, "OnEvent", onLootFrameEvent)
        module:HookScript(LootFrame, "OnHide", show)
    end
end

function module:OnEnable()
    self:On("LOOT_READY", onLootReady)
    hookLootFrame()
end

function module:OnDisable()
    show()
    passAt = 0
end

function module:OnOptionChanged(key)
    if key == "hideWindow" then
        if self.db.hideWindow then
            hookLootFrame()
        else
            show()
            passAt = 0
        end
    end
end
