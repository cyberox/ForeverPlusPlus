-- Chat Toggle: a button under the chat buttons that hides the chat and shows it again (issue #69):
-- every chat window, its tab, its edit box, and the buttons beside it (Blizzard's and ours, and
-- the social button). The button itself stays, and so does a key in Key Bindings
-- (ns.GameToggles). Whether the chat is hidden is kept for each character, so it lasts through a
-- reload. While the chat is hidden, typing (Enter, a reply, a slash) shows it until the edit box
-- lets go of the chat again.
--
-- Nothing of Blizzard's is hidden: each part is set to alpha 0, and its mouse, mouse wheel, and
-- links are turned off where they were on, so the world under an empty chat takes clicks and the
-- wheel zooms the camera. Blizzard sets some of those alphas itself (a tab's, as it fades the chat
-- in and out, FCFTab_UpdateAlpha; the edit box's, as it's typed in and let go; the button frame
-- of a window that isn't docked), so SetAlpha is hooked on each part and puts 0 back after every
-- call of Blizzard's while the chat is hidden, keeping the alpha Blizzard asked for to give back.
-- None of these frames is protected, so it all works in combat. (FloatingChatFrame.lua,
-- ChatFrameUtil.lua, and ChatFrameEditBox.lua, wow-ui-source's `forever` branch, read 2026-11-30.)
local _, ns = ...

local _G, ipairs, pairs, setmetatable = _G, ipairs, pairs, setmetatable
local CreateFrame = CreateFrame

local L = ns.L
local Chat = ns.Chat

local module = ns.NewModule("ChatToggle", L.CHATTOGGLE_DESC, {
    enabled = false,
    hidden = {}, -- `on` while this character's chat is hidden
})
module.title = L.CHATTOGGLE_TITLE
module.category = "chat"
module.added = "1.11.0"
module.perCharacter = { hidden = true }

-- Blizzard's own art for a chat window's minimize and maximize buttons (FloatingChatFrame.xml).
local HIDE_ART = "Interface\\ChatFrame\\UI-ChatIcon-Minimize-"
local SHOW_ART = "Interface\\ChatFrame\\UI-ChatIcon-Maximize-"

local button -- ours, made when the module first turns on
local peeking = false -- the chat shows while it's typed in, though hidden

-- What each part we've made unseen had before, to give back: its alpha (the last Blizzard asked
-- for), and whether its mouse, mouse wheel, and links were on.
local kept = setmetatable({}, { __mode = "k" })
local setting = false -- our own SetAlpha, which the hook lets through

local function isHidden()
    local hidden = module.db and module.db.hidden
    return type(hidden) == "table" and hidden.on == true
end

-- After any SetAlpha on a part while the chat is hidden: Blizzard's alpha is kept for later.
local function onSetAlpha(part, alpha)
    local was = kept[part]
    if not was or setting then
        return
    end
    was.alpha = alpha
    setting = true
    part:SetAlpha(0)
    setting = false
end

---Makes one part unseen and lets the mouse through it.
---@param part table?
local function conceal(part)
    if not (part and part.SetAlpha and part.GetAlpha) or kept[part] then
        return
    end
    local was = { alpha = part:GetAlpha() }
    if part.IsMouseEnabled and part:IsMouseEnabled() then
        was.mouse = true
        part:EnableMouse(false)
    end
    if part.IsMouseWheelEnabled and part:IsMouseWheelEnabled() then
        was.wheel = true
        part:EnableMouseWheel(false)
    end
    if part.GetHyperlinksEnabled and part:GetHyperlinksEnabled() then
        was.links = true
        part:SetHyperlinksEnabled(false)
    end
    kept[part] = was
    module:Hook(part, "SetAlpha", onSetAlpha)
    setting = true
    part:SetAlpha(0)
    setting = false
end

---Gives one part back what it had.
---@param part table
local function reveal(part)
    local was = kept[part]
    if not was then
        return
    end
    kept[part] = nil
    part:SetAlpha(was.alpha)
    if was.mouse then
        part:EnableMouse(true)
    end
    if was.wheel then
        part:EnableMouseWheel(true)
    end
    if was.links then
        part:SetHyperlinksEnabled(true)
    end
end

---A chat window and everything that goes with it: its tab, edit box, minimized bar, and button
---frame with every button in it (Blizzard's, ours, and the social button where Social Button put it).
---@param frame table a chat window
local function concealWindow(frame)
    conceal(frame)
    local name = frame.GetName and frame:GetName()
    conceal(name and _G[name .. "Tab"])
    conceal(frame.editBox)
    conceal(frame.minFrame)
    local buttons = frame.buttonFrame
    if buttons then
        conceal(buttons)
        for _, child in ipairs({ buttons:GetChildren() }) do
            conceal(child)
        end
    end
end

local function concealAll()
    for _, frame in ipairs(Chat.Frames()) do
        concealWindow(frame)
    end
    -- The dock's button for the tabs that don't fit, and the social button above the chat.
    -- The dock is made as the chat loads (FloatingChatFrame.lua), so by name, not as a field.
    local dock = _G["GENERAL_CHAT_DOCK"]
    conceal(dock and dock.overflowButton)
    conceal(_G.QuickJoinToastButton)
end

local function revealAll()
    for part in pairs(kept) do
        reveal(part)
    end
end

-- Our button's art and the chat, as the saved state and typing say.
local function apply()
    local hidden = isHidden()
    if hidden and not peeking then
        concealAll()
    else
        revealAll()
    end
    if button then
        local art = hidden and SHOW_ART or HIDE_ART
        button:SetNormalTexture(art .. "Up")
        button:SetPushedTexture(art .. "Down")
    end
end

local function onEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(isHidden() and L.CHATTOGGLE_SHOW or L.CHATTOGGLE_HIDE)
    GameTooltip:Show()
end

-- The toggle, for our button and its key in Key Bindings. Only alphas and the mouse of frames
-- nothing protects change, so it switches in combat too.
local toggle
toggle = ns.GameToggles.New({
    key = "chat",
    text = L.CHATTOGGLE_HIDE,
    game = false,
    inCombat = true,
    IsOn = function()
        return not isHidden()
    end,
    Switch = function()
        local hidden = module.db and module.db.hidden
        if type(hidden) ~= "table" then
            return
        end
        hidden.on = not isHidden() or nil
        apply()
        -- The tooltip says what a click does now.
        if button and button:IsShown() and button:IsMouseOver() then
            onEnter(button)
        end
        toggle:Changed()
    end,
    Available = function()
        return module.enabled == true
    end,
    button = "ForeverPlusPlusChatToggleButton", -- its key, in Bindings.xml
    binding = L.CHATTOGGLE_BINDING,
})

-- Under Blizzard's chat menu button (the speech bubble, at the bottom of the column), following it
-- to the right side of the window and wherever another addon moves it.
local function place()
    button:ClearAllPoints()
    local menu = _G.ChatFrameMenuButton
    if menu then
        button:SetPoint("TOP", menu, "BOTTOM", 0, 2)
    else
        button:SetPoint("TOPRIGHT", _G.ChatFrame1, "BOTTOMLEFT", -3, -2)
    end
end

local function makeButton()
    -- On UIParent, not in the chat's button frame, so it stays while everything there is unseen.
    button = CreateFrame("Button", nil, UIParent)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    button:SetScript("OnClick", function()
        toggle:Click()
    end)
    button:SetScript("OnEnter", onEnter)
    button:SetScript("OnLeave", GameTooltip_Hide)
end

-- Typing shows the chat; it's hidden again once no edit box has the chat. Blizzard lets go of
-- the old box before it takes a new one (ChatFrameUtil.ActivateChat), so this runs in between
-- too, and the activate that follows shows it again before anything is drawn.
local function onActivate()
    if isHidden() and not peeking then
        peeking = true
        apply()
    end
end

local function onDeactivate()
    if peeking and not _G.ACTIVE_CHAT_EDIT_BOX then
        peeking = false
        apply()
    end
end

function module:IsAvailable()
    return _G.ChatFrame1 ~= nil
end

-- Its button under the sample window's chat menu button, as it is while the chat shows.
module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if on then
            stage.toggleArt = HIDE_ART .. "Up"
        end
    end,
}

function module:OnEnable()
    if not button then
        makeButton()
    end
    place()
    button:Show()
    self:Hook(_G.ChatFrameUtil, "ActivateChat", onActivate)
    -- Also a window added later (a whisper popped out into a tab of its own), hidden at once if
    -- the chat is.
    Chat.EachWindow(self, function(frame)
        self:Hook(frame.editBox, "Deactivate", onDeactivate)
        if isHidden() and not peeking then
            concealWindow(frame)
        end
    end)
    peeking = false
    apply()
    -- Again once the world is in: a button a module added to the chat's column after this one
    -- turned on at login would stay in sight with the chat hidden.
    self:On("PLAYER_ENTERING_WORLD", apply)
end

function module:OnDisable()
    peeking = false
    revealAll()
    button:Hide()
end
