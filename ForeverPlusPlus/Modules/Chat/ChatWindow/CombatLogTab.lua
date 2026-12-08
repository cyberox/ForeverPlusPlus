-- Chat Window's Combat Log Tab (two modules of their own, MovableCombatLogTab and HideCombatLogTab,
-- up to 1.10.0): while it's on, the Combat Log's tab movable anywhere among the chat tabs, or
-- hidden (its Tab dropdown). Off, the tab is where the game has it, right after General.
--
-- Movable: Blizzard draws two kinds of docked tab (FCFDock_UpdateTabs): fixed ones, General and
-- the Combat Log, which XML marks `isStaticDocked`, and then every other window's in a strip after
-- the last fixed one. So whatever order the dock's list holds, the log is drawn second. Clearing
-- that mark makes the log's tab one of the strip's, drawn in the list's order, which Blizzard
-- already saves and restores when a tab is dropped (FCF_SaveDock). It also scrolls and shrinks like
-- the others. This is the one field we write on a Blizzard frame: there's no other way in, and the
-- chat window isn't secure. Tested in game in and out of combat (2026-11-17). Only XML's OnLoad
-- sets the mark, so it stays cleared until Movable is left, which puts it back.
--
-- Hidden: Blizzard shows the tab and fades its alpha whenever the mouse nears the chat window
-- (FCFDock_UpdateTabs, FCF_FadeInChatFrame), so neither hiding it nor an alpha of 0 lasts. Its
-- scale is never set by Blizzard: at almost nothing the tab takes no room and can't be seen, and
-- the next tab, anchored to its right edge, sits where it was. Leatrix Plus hides it the same way
-- on other clients; none of its code. Only while the log is docked: a log window of its own needs
-- its tab to be moved or docked again.
local _, ns = ...

local _G, ipairs = _G, ipairs
local tinsert, min = table.insert, math.min

local L = ns.L

local module = ns.modules.ChatWindow:NewPart({
    key = "combatLog", name = L.CHATTABS_COMBATLOG, description = L.CHATTABS_COMBATLOG_DESC,
    section = L.CHATTABS_TITLE,
}, {
    combatLog = false,
    combatLogMode = "movable", -- "movable" or "hidden"
})
module:AddOptions({
    { key = "combatLogMode", name = L.CHATTABS_COMBATLOG_MODE, description = L.CHATTABS_COMBATLOG_MODE_DESC,
        choices = {
            { "movable", L.CHATTABS_COMBATLOG_MOVABLE },
            { "hidden", L.CHATTABS_COMBATLOG_HIDDEN },
        } },
})

-- What the part does as things are set: nil, "movable", or "hidden".
local function wanted()
    if module.enabled then
        return module.db.combatLogMode == "hidden" and "hidden" or "movable"
    end
end

-- Movable ---------------------------------------------------------------------------------------

-- The tab of the last fixed window in the dock, which the strip of the other tabs starts after.
local function lastFixedTab(dock)
    local tab
    for _, docked in ipairs(_G.FCFDock_GetChatFrames(dock)) do
        if docked.isStaticDocked then
            tab = _G[docked:GetName() .. "Tab"] or tab
        end
    end
    return tab
end

-- The log fixed again: back to its own place in the dock's list, right after the other fixed
-- windows. A fixed tab is drawn there wherever the list has it, but the list is what the
-- controller's LB and RB step through and what a dropped tab's place is counted in, so a log left
-- third in the list was shown second and reached third (seen in game, 2026-11-20).
local function putBack(dock, frame)
    local frames = _G.FCFDock_GetChatFrames(dock)
    local at, want = nil, 1
    for index, docked in ipairs(frames) do
        if docked == frame then
            at = index
        elseif docked.isStaticDocked then
            want = want + 1
        end
    end
    if not at or at == want then
        _G.FCF_DockUpdate()
        return
    end
    if not ns.Gamepad.On() then
        local selected = _G.FCFDock_GetSelectedWindow(dock) == frame
        _G.FCF_UnDockFrame(frame)
        _G.FCF_DockFrame(frame, want, selected)
        return
    end
    -- With the controller interface on, moving it in the list is what breaks the controller (see
    -- `applyMovable`). So only the saved order is put right, as FCF_SaveDock writes it, which the
    -- game reads at the next load; until then LB and RB reach the log where it was left.
    local save = _G.SetChatWindowDocked
    if save then
        local order = {}
        for _, docked in ipairs(frames) do
            if docked ~= frame then
                order[#order + 1] = docked
            end
        end
        tinsert(order, min(want, #order + 1), frame)
        for index, docked in ipairs(order) do
            save(docked:GetID(), index)
        end
    end
    _G.FCF_DockUpdate()
end

local function applyMovable()
    local frame, dock = _G.ChatFrame2, _G.GENERAL_CHAT_DOCK
    if not (frame and dock and _G.FCF_DockUpdate) then
        return
    end
    local fixed = wanted() ~= "movable"
    if (frame.isStaticDocked and true or false) == fixed then
        return
    end
    frame.isStaticDocked = fixed or nil
    -- Redrawing as it is would loop the anchors: the strip of tabs sits at the log tab's right
    -- edge, and the log's tab would go into that strip, so the redraw stops halfway and both
    -- vanish. So the strip is moved to the last fixed tab's edge first, as the redraw then does
    -- itself.
    --
    -- Not by taking the log out of the dock and putting it back (FCF_UnDockFrame, FCF_DockFrame),
    -- which does the same: that writes the dock's list of windows in our name. With the controller
    -- interface on the dock makes its LB and RB bindings again from that list, and from then on
    -- the controller's own code is refused: the game menu, bags, and
    -- SetPreferredGamepadInteractTarget, until a /reload (Error Catcher's controller state, seen
    -- in game, build 70959, 2026-11-19: ChatFrame2.dock and GENERAL_CHAT_DOCK.footer.bindings ours
    -- a second after login).
    local strip = dock.scrollFrame
    if not fixed then
        if strip then
            local tab = lastFixedTab(dock)
            if tab then
                strip:SetPoint("LEFT", tab, "RIGHT")
            else
                strip:SetPoint("LEFT")
            end
        end
        _G.FCF_DockUpdate()
        return
    end
    putBack(dock, frame)
end

-- Hidden ----------------------------------------------------------------------------------------

local TINY = 0.01 -- a scale can't be 0

local original -- the tab's own scale while ours is on it

local function applyHidden()
    local frame, tab = _G.ChatFrame2, _G.ChatFrame2Tab
    if not (frame and tab) then
        return
    end
    local hide = wanted() == "hidden" and frame.isDocked and true or false
    if hide == (original ~= nil) then
        return
    end
    if hide then
        original = tab:GetScale()
        tab:SetScale(TINY)
    else
        tab:SetScale(original)
        original = nil
    end
    tab:EnableMouse(not hide)
end

-- Both, each undoing itself when it isn't the choice. Movable waits out combat, as it always has.
local function apply()
    applyHidden()
    ns.AfterCombat(applyMovable)
end

-- The sample's Combat Log tab gone with Hidden. Movable has nothing to show.
module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not (on and module.db.combatLogMode == "hidden") then
            return
        end
        for _, entry in ipairs(stage.tabs) do
            if entry.key == "combatlog" then
                entry.hidden = true
            end
        end
    end,
}

function module:IsAvailable()
    return _G.ChatFrame1Tab ~= nil
end

function module:OnEnable()
    -- Also after a window is docked or pulled out of the dock, and when the windows are reset.
    ns.Chat.EachWindow(self, applyHidden)
    self:Hook("FCF_DockFrame", applyHidden)
    self:Hook("FCF_UnDockFrame", applyHidden)
    ns.AfterCombat(applyMovable)
end

function module:OnDisable()
    apply()
end

function module:OnOptionChanged(key)
    if key == "combatLogMode" then
        apply()
    end
end
