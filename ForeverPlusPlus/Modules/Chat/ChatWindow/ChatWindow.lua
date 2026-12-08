-- Chat Window: what's changed about the chat windows themselves, in parts: Chat Font (another of
-- the game's fonts, and one size), Chat Border (a border in the game's frame art), the tabs
-- (Resizable Tabs, Hide Tabs, Combat Log Tab), the buttons beside the chat (Chat Buttons on Every
-- Tab, Hide Chat Buttons, Social Button), the box chat is typed in (Edit Box on Top, Undimmed Edit
-- Box), Keep Chat Visible (text that doesn't fade out), and Chat Toggle (a button that hides the
-- chat). Each part is a file in this folder, written as the module it was; they share nothing but
-- this page.
--
-- Up to 1.10.0 twelve of these were modules: ChatFont, ChatBorder, PersistentChat (Keep Chat
-- Visible), ChatTabResize (Resizable Chat Tabs), HideChatTabs, HideCombatLogTab,
-- MovableCombatLogTab, ChatButtonsEveryTab, HideChatButtons, SocialButton, EditBoxOnTop, and
-- UndimmedEditBox; Chat Toggle is new in 2.0.0. Two rounds of moves bring them here. Layouts 12 to
-- 14 made three modules of parts that were never released: Chat Tabs (ChatTabResize), Chat Buttons
-- (ChatButtonsEveryTab), and Chat Edit Box (EditBoxOnTop). Layout 41 opens those out: their parts
-- become parts of this module beside the others, each on when its module and that part of it both
-- were.
local _, ns = ...

local _G, ipairs = _G, ipairs

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("ChatWindow", L.CHATWINDOW_DESC, {
    enabled = true,
})
module.title = L.CHATWINDOW_TITLE
module.group = "chat"
-- No `added`: its parts are older than it.
-- Blizzard hides the chat buttons itself with the controller interface on, so the three parts
-- that change them have nothing to change.
do
    local notice = ns.Gamepad.HidesNotice()
    local controller = notice.shown
    notice.shown = function()
        return controller() and (ns.PartOn(module, "everyTab") or ns.PartOn(module, "hideButtons")
            or ns.PartOn(module, "socialButton"))
    end
    module.notice = notice
end

function module:IsAvailable()
    return _G.ChatFrame1 ~= nil
end

-- Layout 12: Resizable Chat Tabs, Hide Chat Tabs, Hide Combat Log Tab, and Movable Combat Log Tab
-- become parts of ChatTabResize, then titled Chat Tabs. It is on when any of them was, and each
-- part is on as its old module was, so nothing the player had off turns on. Two combat log modules
-- on at once left the tab hidden (hidden wins: a tab of no size can't be dragged), so that's
-- Hidden. That module is gone now, as the two below are, so each value is written whatever it is,
-- for layout 41 to read.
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
    -- Each one's entry in a table kept by module name goes to its own part, which layout 41 then
    -- takes to Chat Window's. Without this they'd all land on Resizable Tabs.
    for old, part in pairs({ HideChatTabs = "hideTabs", HideCombatLogTab = "combatLog",
        MovableCombatLogTab = "combatLog" }) do
        Store.Rekey(root, old, "ChatTabResize:" .. part)
        Store.MoveModule(root, old, "ChatTabResize", {}, db)
    end
end)

-- Layout 13: Chat Buttons on Every Tab, Hide Chat Buttons, and Social Button become parts of
-- ChatButtonsEveryTab, then titled Chat Buttons, the same way.
Store.Move(13, function(root, db)
    local everyTab = Store.Was(root, "ChatButtonsEveryTab", "enabled", true, { off = false })
    local hide = Store.Was(root, "HideChatButtons", "enabled", false, { off = false })
    local social = Store.Was(root, "SocialButton", "enabled", true, { off = false })
    local on = everyTab or hide or social
    Store.Put(root, "ChatButtonsEveryTab", "enabled", on and true or false)
    if on then
        Store.Put(root, "ChatButtonsEveryTab", "everyTab", everyTab and true or false)
        Store.Put(root, "ChatButtonsEveryTab", "hideButtons", hide and true or false)
        Store.Put(root, "ChatButtonsEveryTab", "socialButton", social and true or false)
    end
    Store.Rekey(root, "HideChatButtons", "ChatButtonsEveryTab:hideButtons")
    Store.Rekey(root, "SocialButton", "ChatButtonsEveryTab:socialButton")
    Store.MoveModule(root, "HideChatButtons", "ChatButtonsEveryTab", {}, db)
    Store.MoveModule(root, "SocialButton", "ChatButtonsEveryTab", {}, db)
end)

-- Layout 14: Edit Box on Top and Undimmed Edit Box become parts of EditBoxOnTop, then titled Chat
-- Edit Box, the same way. Both were off by default.
Store.Move(14, function(root, db)
    local onTop = Store.Was(root, "EditBoxOnTop", "enabled", false, { off = false })
    local undimmed = Store.Was(root, "UndimmedEditBox", "enabled", false, { off = false })
    local on = onTop or undimmed
    Store.Put(root, "EditBoxOnTop", "enabled", on and true or false)
    if on then
        Store.Put(root, "EditBoxOnTop", "onTop", onTop and true or false)
        Store.Put(root, "EditBoxOnTop", "undimmed", undimmed and true or false)
    end
    Store.Rekey(root, "UndimmedEditBox", "EditBoxOnTop:undimmed")
    Store.MoveModule(root, "UndimmedEditBox", "EditBoxOnTop", {}, db)
end)

-- Layout 41: Chat Tabs, Chat Buttons, and Chat Edit Box open out, and Chat Font, Chat Border, and
-- Keep Chat Visible become parts. Chat Border and Chat Edit Box were off by default, as their
-- parts are. Chat Font's and Chat Border's settings had plain names (`size`, `color`, `fade`), so
-- they take their part's; Resizable Tabs' Save to Edit Mode and the edit box's two parts too.
Store.Move(41, function(root, db)
    Store.MergeParts(root, "ChatWindow", {
        { old = "ChatFont", part = "chatFont",
            keys = { "font", "fontSize", fontInputBox = "inputBox", fontResize = "size",
                fontOutline = "outline", fontSmooth = "smooth" } },
        { old = "ChatBorder", part = "chatBorder", default = false,
            keys = { borderStyle = "style", borderColor = "color", borderOpacity = "opacity",
                borderFade = "fade", borderFadeOpacity = "fadeOpacity", borderEditBox = "editBox",
                borderEditBoxChannel = "editBoxChannel" } },
        { old = "ChatTabResize", part = "resize",
            opens = {
                { part = "resize" },
                { part = "hideTabs", default = false },
                { part = "combatLog", choice = true, default = "off" },
            },
            keys = { resizeSave = "save" } },
        { old = "ChatButtonsEveryTab", part = "everyTab",
            opens = {
                { part = "everyTab" },
                { part = "hideButtons", default = false },
                { part = "socialButton" },
            } },
        { old = "EditBoxOnTop", part = "editBoxOnTop", default = false,
            opens = {
                { part = "editBoxOnTop", was = "onTop" },
                { part = "undimmedEditBox", was = "undimmed", default = false },
            } },
        { old = "PersistentChat", part = "keepVisible" },
    }, db)
end)

-- Layout 48: Combat Log Tab, a dropdown part (Default, Movable, Hidden) since layout 12, becomes a
-- checkbox part with its Tab dropdown (Movable, Hidden) under it. Default was the part off.
Store.Move(48, function(root)
    local settings = type(root.settings) == "table" and root.settings.ChatWindow
    local choice = type(settings) == "table" and settings.combatLog
    if type(choice) ~= "string" then
        return
    end
    settings.combatLog = nil
    if next(settings) == nil then
        root.settings.ChatWindow = nil -- layout 41 wrote only "off": nothing the player chose
    end
    Store.Put(root, "ChatWindow", "combatLog", choice == "movable" or choice == "hidden")
    if choice == "hidden" then
        Store.Put(root, "ChatWindow", "combatLogMode", "hidden")
    end
end)

Store.ModuleMoved("ChatFont", { module = "ChatWindow", part = "chatFont",
    title = "CHATFONT_TITLE", description = "CHATFONT_DESC",
    options = { font = "font", inputBox = "fontInputBox", size = "fontResize", fontSize = "fontSize",
        outline = "fontOutline", smooth = "fontSmooth" } })
Store.ModuleMoved("ChatBorder", { module = "ChatWindow", part = "chatBorder",
    title = "CHATBORDER_TITLE", description = "CHATBORDER_DESC",
    options = { style = "borderStyle", color = "borderColor", opacity = "borderOpacity",
        fade = "borderFade", fadeOpacity = "borderFadeOpacity", editBox = "borderEditBox",
        editBoxChannel = "borderEditBoxChannel" } })
-- 1.10.0's Keep Chat Visible had no options, nor had any below but Resizable Chat Tabs.
Store.ModuleMoved("PersistentChat", { module = "ChatWindow", part = "keepVisible",
    title = "PERSISTENTCHAT_TITLE", description = "PERSISTENTCHAT_DESC" })
Store.ModuleMoved("ChatTabResize", { module = "ChatWindow", part = "resize",
    title = "CHATTABRESIZE_TITLE", description = "CHATTABRESIZE_DESC", options = { save = "resizeSave" } })
Store.ModuleMoved("HideChatTabs", { module = "ChatWindow", part = "hideTabs",
    title = "HIDECHATTABS_TITLE", description = "HIDECHATTABS_DESC" })
-- The two combat log modules both lead to the one part: on while it is, whichever its Tab says.
Store.ModuleMoved("HideCombatLogTab", { module = "ChatWindow", part = "combatLog",
    title = "HIDECOMBATLOGTAB_TITLE", description = "HIDECOMBATLOGTAB_DESC" })
Store.ModuleMoved("MovableCombatLogTab", { module = "ChatWindow", part = "combatLog",
    title = "MOVABLECOMBATLOGTAB_TITLE", description = "MOVABLECOMBATLOGTAB_DESC" })
Store.ModuleMoved("ChatButtonsEveryTab", { module = "ChatWindow", part = "everyTab",
    title = "CHATBUTTONSEVERYTAB_TITLE", description = "CHATBUTTONSEVERYTAB_DESC" })
Store.ModuleMoved("HideChatButtons", { module = "ChatWindow", part = "hideButtons",
    title = "HIDECHATBUTTONS_TITLE", description = "HIDECHATBUTTONS_DESC" })
Store.ModuleMoved("SocialButton", { module = "ChatWindow", part = "socialButton",
    title = "SOCIALBUTTON_TITLE", description = "SOCIALBUTTON_DESC" })
Store.ModuleMoved("EditBoxOnTop", { module = "ChatWindow", part = "editBoxOnTop",
    title = "EDITBOXONTOP_TITLE", description = "EDITBOXONTOP_DESC" })
Store.ModuleMoved("UndimmedEditBox", { module = "ChatWindow", part = "undimmedEditBox",
    title = "UNDIMMEDEDITBOX_TITLE", description = "UNDIMMEDEDITBOX_DESC" })
