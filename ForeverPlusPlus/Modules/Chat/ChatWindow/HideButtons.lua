-- Chat Window's Hide Chat Buttons (a module of its own, HideChatButtons, up to 1.10.0): the
-- buttons beside the chat window (Blizzard's menu, channels, and social
-- buttons, and ours: Chat Copy's, Whisper Window's) can't be seen until the mouse is over the
-- chat, and fade in and out with its tabs.
--
-- Blizzard fades the tabs on FCF_FadeInChatFrame and FCF_FadeOutChatFrame, which FCF_OnUpdate calls
-- as the mouse comes over the chat window, its tabs, or its buttons and leaves again. It fades the
-- button frame too, but only of a window that isn't docked, and never below a fifth
-- (FloatingChatFrame.lua, wow-ui-source's forever branch). So the buttons themselves are faded
-- here, after the same two calls: an alpha on each, which multiplies with whatever Blizzard gives
-- the frame they sit in. A faded button still takes clicks, and the mouse over it fades it in.
--
-- The main chat window is also let over to the left edge of the screen (Chat.SetMargin): Edit Mode
-- keeps 32 there for the buttons, which is an empty strip while they're hidden (a CurseForge
-- comment). Nothing moves by itself; it's the player who drags the window there. With it against
-- the edge the buttons are off the screen while Blizzard has them on the left, which it decides
-- as the chat loads (FCF_UpdateButtonSide: on the right when the window's left is at the edge).
local _, ns = ...

local _G, ipairs = _G, ipairs
local CreateFrame = CreateFrame

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatWindow:NewPart({
    key = "hideButtons", name = L.HIDECHATBUTTONS_TITLE, description = L.HIDECHATBUTTONS_DESC,
    section = L.CHATBUTTONS_TITLE,
}, {
    hideButtons = false,
})

function module:IsAvailable()
    return Chat.Anchor() ~= nil
end

-- The sample window's column of buttons out of sight while the mouse is away (Mouse Over).
module.preview = {
    stage = "chat",
    situations = { "mouseover" },
    show = { mouseover = false }, -- picking the part shows the mouse away, where the buttons go
    paint = function(stage, on)
        if on and not stage.situation.mouseover then
            stage.buttonAlpha = 0
        end
    end,
}

-- Seconds to fade in and out, as Blizzard's tabs do (CHAT_FRAME_FADE_TIME, CHAT_FRAME_FADE_OUT_TIME).
local FADE_IN, FADE_OUT = 0.15, 2

local driver -- our frame whose OnUpdate runs a fade; hidden between fades
local alpha, goal = 1, 1

-- The buttons now: everything in the frame that holds Blizzard's chat buttons, which ours join
-- (Lib/Chat.lua), and the social button where it's still above the chat window.
local function buttons()
    local list = {}
    local anchor = Chat.Anchor()
    local host = anchor and anchor:GetParent()
    if host then
        list = { host:GetChildren() }
    end
    local social = _G.QuickJoinToastButton
    if social and social:GetParent() ~= host then
        list[#list + 1] = social
    end
    return list
end

local function set(value)
    alpha = value
    for _, button in ipairs(buttons()) do
        -- One folded into the chat menu stays unseen (Lib/Chat.lua).
        button:SetAlpha(Chat.IsFoldedButton(button) and 0 or value)
    end
end

-- A button made or brought back since the last fade (Whisper Window's turns on after this part,
-- and the column gives it full alpha) joins the others.
Chat.OnLayout(function()
    if module.enabled then
        set(alpha)
    end
end)

local function onUpdate(self, elapsed)
    local step = elapsed / (goal > alpha and FADE_IN or FADE_OUT)
    if goal > alpha then
        set(alpha + step < goal and alpha + step or goal)
    else
        set(alpha - step > goal and alpha - step or goal)
    end
    if alpha == goal then
        self:Hide()
    end
end

local function fadeTo(value)
    goal = value
    -- Set once now as well, so a button added since the last fade joins the others.
    set(alpha)
    driver:SetShown(alpha ~= goal)
end

-- Blizzard calls these for every docked window when the one in front fades, so the main window's
-- call comes whichever tab is in front.
local function onFadeIn(frame)
    if frame == _G.ChatFrame1 then
        fadeTo(1)
    end
end

local function onFadeOut(frame)
    if frame == _G.ChatFrame1 then
        fadeTo(0)
    end
end

function module:OnEnable()
    if not driver then
        driver = CreateFrame("Frame")
        driver:Hide()
        driver:SetScript("OnUpdate", onUpdate)
    end
    self:Hook("FCF_FadeInChatFrame", onFadeIn)
    self:Hook("FCF_FadeOutChatFrame", onFadeOut)
    -- Blizzard's own note of whether the window is faded in now.
    fadeTo(_G.ChatFrame1.hasBeenFaded and 1 or 0)
    -- Again once the world is in: buttons made after this part turned on at login.
    self:On("PLAYER_ENTERING_WORLD", function()
        set(alpha)
    end)
    Chat.SetMargin("left", Chat.MARGIN.left)
end

function module:OnDisable()
    Chat.SetMargin("left", nil)
    driver:Hide()
    goal = 1
    set(1)
end
