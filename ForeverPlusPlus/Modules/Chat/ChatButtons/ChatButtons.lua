-- Chat Buttons: the column of buttons beside the chat window, in parts: Chat Buttons on Every Tab
-- (they stay whichever tab is in front), Hide Chat Buttons (out of sight until the mouse is over
-- the chat), and Social Button (the Quick Join button moved into the column). Each part is a file
-- in this folder. Chat Toggle, which hides the whole chat, stays a module of its own.
--
-- Up to 1.10.0 these were three modules: Chat Buttons on Every Tab (this module's internal name,
-- ChatButtonsEveryTab, kept so its settings stay put), Hide Chat Buttons, and Social Button. The
-- move below (layout 13) gives each old module's on/off to its part.
local _, ns = ...

local _G = _G

local L = ns.L
local Store = ns.Store

local module = ns.NewModule("ChatButtonsEveryTab", L.CHATBUTTONS_DESC, {
    enabled = true,
})
module.title = L.CHATBUTTONS_TITLE
module.category = "chat"
-- No `added`: Social Button, the oldest of the three, came before modules were marked new.
module.notice = ns.Gamepad.HidesNotice() -- Blizzard hides the chat buttons itself then

function module:IsAvailable()
    return _G.ChatFrame1 ~= nil and ns.Chat.Anchor() ~= nil
end

-- The sample window's column of buttons as each part leaves the real one: still there with
-- another tab in front, out of sight while the mouse is away, and the social button in it.
module.preview = {
    stage = "chat",
    paint = function(stage, on)
        if not on then
            return
        end
        if ns.PartOn(module, "everyTab") then
            stage.columnShown = true
        end
        if ns.PartOn(module, "hideButtons") and not stage.situation.mouseover then
            stage.buttonAlpha = 0
        end
        if ns.PartOn(module, "socialButton") then
            stage.socialInColumn = true
        end
    end,
}

-- Layout 13: the three modules become this one's parts. The module is on when any of them was,
-- and each part is on as its old module was, so nothing the player had off turns on.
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
    Store.MoveModule(root, "HideChatButtons", "ChatButtonsEveryTab", {}, db)
    Store.MoveModule(root, "SocialButton", "ChatButtonsEveryTab", {}, db)
end)
Store.ModuleMoved("HideChatButtons", { module = "ChatButtonsEveryTab", part = "hideButtons",
    title = "HIDECHATBUTTONS_TITLE", description = "HIDECHATBUTTONS_DESC" })
Store.ModuleMoved("SocialButton", { module = "ChatButtonsEveryTab", part = "socialButton",
    title = "SOCIALBUTTON_TITLE", description = "SOCIALBUTTON_DESC" })
