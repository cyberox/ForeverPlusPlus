-- Chat Tabs: the chat windows' tabs, in parts: Resizable Tabs (drag the General tab to size the
-- main window), Hide Tabs (out of sight until the mouse is over the chat), and Combat Log Tab
-- (movable among the other tabs, or hidden). Each part is a file in this folder.
--
-- Up to 1.10.0 these were four modules: Resizable Chat Tabs (this module's internal name,
-- ChatTabResize, kept so its settings stay put), Hide Chat Tabs, Hide Combat Log Tab, and Movable
-- Combat Log Tab. The move below (layout 12) gives each old module's on/off to its part.
local _, ns = ...

local _G, ipairs = _G, ipairs

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("ChatTabResize", L.CHATTABS_DESC, {
    enabled = true,
})
module.title = L.CHATTABS_TITLE
module.category = "chat"
module.added = "1.7.0" -- Hide Combat Log Tab's, the oldest of the four
module.notice = {
    {
        text = L.CHATTABRESIZE_NOTICE, description = L.CHATTABRESIZE_NOTICE_DESC,
        shown = function()
            return ns.PartOn(module, "resize") and not module.db.save
        end,
    },
    {
        text = L.CHATTABRESIZE_PRESET, description = L.CHATTABRESIZE_PRESET_DESC,
        shown = function()
            return ns.PartOn(module, "resize") and module.db.save and ns.EditMode.OwnLayout() == false
        end,
    },
    ns.Gamepad.LimitedNotice(), -- dragging a tab needs a mouse
}

function module:IsAvailable()
    return _G.ChatFrame1 ~= nil and _G.ChatFrame1Tab ~= nil
end

-- Layout 12: the four modules become this one's parts. The module is on when any of them was,
-- and each part is on as its old module was, so nothing the player had off turns on. Two combat
-- log modules on at once left the tab hidden (hidden wins: a tab of no size can't be dragged), so
-- that's Hidden.
Store.Move(12, function(root, db)
    local resize = Store.Was(root, "ChatTabResize", "enabled", true, { off = false })
    local hide = Store.Was(root, "HideChatTabs", "enabled", false, { off = false })
    local hideLog = Store.Was(root, "HideCombatLogTab", "enabled", false, { off = false })
    local moveLog = Store.Was(root, "MovableCombatLogTab", "enabled", false, { off = false })
    local on = resize or hide or hideLog or moveLog
    Store.Put(root, "ChatTabResize", "enabled", on and true or false)
    if on then
        Store.Put(root, "ChatTabResize", "resize", resize and true or false)
        Store.Put(root, "ChatTabResize", "hideTabs", hide and true or false)
        Store.Put(root, "ChatTabResize", "combatLog", hideLog and "hidden" or moveLog and "movable" or "off")
    end
    for _, old in ipairs({ "HideChatTabs", "HideCombatLogTab", "MovableCombatLogTab" }) do
        Store.MoveModule(root, old, "ChatTabResize", {}, db)
    end
end)
Store.ModuleMoved("HideChatTabs", { module = "ChatTabResize", part = "hideTabs",
    title = "HIDECHATTABS_TITLE", description = "HIDECHATTABS_DESC" })
Store.ModuleMoved("HideCombatLogTab", { module = "ChatTabResize", option = "combatLog", value = "hidden",
    title = "HIDECOMBATLOGTAB_TITLE", description = "HIDECOMBATLOGTAB_DESC" })
Store.ModuleMoved("MovableCombatLogTab", { module = "ChatTabResize", option = "combatLog", value = "movable",
    title = "MOVABLECOMBATLOGTAB_TITLE", description = "MOVABLECOMBATLOGTAB_DESC" })
