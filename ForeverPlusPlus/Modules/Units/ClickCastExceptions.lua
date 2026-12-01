-- Click Cast Exceptions: Blizzard's unit frames the player picks (the player frame and the target
-- frame by default) leave Blizzard's click casting out, so a plain left click targets and a plain
-- right click opens the menu there, while the party and raid frames keep their healing clicks. A
-- panel of ours beside Blizzard's click casting window has a checkbox per frame, the same as the
-- options in Settings. Asked for on Discord by xh43k (2026-12-01).
--
-- How click casting reaches a frame (wow-ui-source `forever` branch, checked 2026-12-01): there is
-- no list of frames. Every frame made from SecureUnitButtonTemplate runs SecureUnitButton_OnClick
-- (Blizzard_FrameXML/SecureTemplates.lua), which asks C_ClickBindings.GetBindingType about every
-- click and casts the binding itself (C_ClickBindings.ExecuteBinding) before the frame's own
-- `type` attributes are read. So a frame can't be taken out of it from outside: that would mean a
-- new OnClick on Blizzard's secure frame, which taints it and can't be undone.
--
-- What this does instead: a secure button of ours (SecureActionButtonTemplate, whose OnClick
-- never asks C_ClickBindings) lies over each ignored frame, as its child so it shows and hides
-- with it and follows Edit Mode's place and scale, sized to the frame's own clickable box (its hit
-- rect insets). Its attributes: an unmodified left click is `target`, an unmodified right click
-- is `togglemenu` (Blizzard's own action for a unit's menu), and every other click (`*type*`, so a
-- modifier key or another mouse button) is `click` on Blizzard's frame underneath, which then runs
-- its click casting as before. Nothing of Blizzard's is written or called: our button's attributes
-- are set out of combat only (ns.AfterCombat), and the secure click code reads them.
--
-- Mouse motion goes on to Blizzard's frame (SetPropagateMouseMotion), so its tooltip and highlight
-- still show. While Edit Mode is open the buttons are hidden, so Blizzard's frames can be picked
-- and dragged. A frame inside another (the pet frame in the player frame's, the target of target
-- in the target frame's) gets a button of ours whenever the outer one has, passing every click on
-- when it isn't ignored itself, so the outer frame's button never covers it.
local _, ns = ...

local _G, ipairs, pairs, pcall, format, setmetatable = _G, ipairs, pairs, pcall, string.format, setmetatable
local CreateFrame, UIParent = CreateFrame, UIParent

local L = ns.L

local ADDON = "Blizzard_ClickBindingUI" -- the click casting window's load-on-demand addon

local module = ns.NewModule("ClickCastExceptions", L.CLICKCAST_DESC, {
    enabled = false,
    player = true,
    pet = false,
    target = true,
    tot = false,
    focus = false,
    party = false,
})
module.title = L.CLICKCAST_TITLE
module.category = "units"
module.added = "1.11.0"

module.notice = {
    { text = L.CLICKCAST_NOTICE, description = L.CLICKCAST_NOTICE_DESC },
}

-- The checkboxes, in the order the panel and Settings list them.
local KEYS = { "player", "pet", "target", "tot", "focus", "party" }
local NAMES = {
    player = L.CLICKCAST_PLAYER,
    pet = L.CLICKCAST_PET,
    target = L.CLICKCAST_TARGET,
    tot = L.CLICKCAST_TOT,
    focus = L.CLICKCAST_FOCUS,
    party = L.CLICKCAST_PARTY,
}
local DESCRIPTIONS = {
    player = L.CLICKCAST_PLAYER_DESC,
    pet = L.CLICKCAST_PET_DESC,
    target = L.CLICKCAST_TARGET_DESC,
    tot = L.CLICKCAST_TOT_DESC,
    focus = L.CLICKCAST_FOCUS_DESC,
    party = L.CLICKCAST_PARTY_DESC,
}

module.options = {}
for _, key in ipairs(KEYS) do
    module.options[#module.options + 1] = { key = key, name = NAMES[key], description = DESCRIPTIONS[key] }
end

-- Blizzard's frames, by global name (the `forever` branch's Blizzard_UnitFrame: PlayerFrame.xml,
-- PetFrame.xml, TargetFrame.xml, and TargetFrameMixin:CreateTargetofTarget's "<name>ToT"), each
-- with the option that ignores it, its unit, and the option of the frame it sits inside.
local FRAMES = {
    { key = "player", name = "PlayerFrame", unit = "player" },
    { key = "pet", name = "PetFrame", unit = "pet", inside = "player" },
    { key = "target", name = "TargetFrame", unit = "target" },
    { key = "tot", name = "TargetFrameToT", unit = "targettarget", inside = "target" },
    { key = "focus", name = "FocusFrame", unit = "focus" },
    { key = "tot", name = "FocusFrameToT", unit = "focustarget", inside = "focus" },
}
-- The party frames (not the raid-style ones): PartyFrame's pool of four, each kept under its
-- parentKey MemberFrame1 to 4 (Shared/PartyFrame.lua, InitializePartyMemberFrames).
for i = 1, 4 do
    FRAMES[#FRAMES + 1] = { key = "party", party = i, unit = "party" .. i }
end

-- How far above Blizzard's frame our button sits: over the bars and portrait inside it. The same
-- for every frame, so a frame inside another keeps its button above the outer one's.
local LEVEL = 20

-- Blizzard's frame -> our secure button over it, once made. By frame, not by entry: PartyFrame
-- hands its pooled member frames out again as the group changes, and a button stays with its frame.
local buttons = setmetatable({}, { __mode = "k" })

local function frameOf(entry)
    if entry.party then
        local party = _G.PartyFrame
        return party and party["MemberFrame" .. entry.party] -- Blizzard's parentKey, read only
    end
    return _G[entry.name]
end

function module:IsAvailable()
    return _G.C_ClickBindings ~= nil and _G.PlayerFrame ~= nil
end

local function editing()
    return ns.EditMode.IsActive()
end

-- Our button over one frame, made the first time it's needed. Out of combat only.
local function newButton(frame)
    local button = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
    button:SetAllPoints(frame)
    button:RegisterForClicks("AnyUp")
    -- On the button's release, as Blizzard's unit frames act, whatever ActionButtonUseKeyDown is.
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("*type*", "click")
    button:SetAttribute("clickbutton", frame)
    if button.SetPropagateMouseMotion then
        button:SetPropagateMouseMotion(true)
    end
    return button
end

-- Puts one frame's button as the options say: over the frame and ignoring click casting, over it
-- and passing every click on, or hidden.
local function applyOne(entry)
    local frame = frameOf(entry)
    if not frame then
        return
    end
    local db = module.db
    local on = module.enabled and not editing()
    local ignore = on and db[entry.key] == true
    local cover = ignore or (on and entry.inside ~= nil and db[entry.inside] == true)
    local button = buttons[frame]
    if not cover then
        if button then
            button:Hide()
        end
        return
    end
    if not button then
        button = newButton(frame)
        buttons[frame] = button
    end
    local unit = frame:GetAttribute("unit")
    button:SetAttribute("unit", ns.IsText(unit) and unit or entry.unit)
    button:SetAttribute("type1", ignore and "target" or nil)
    button:SetAttribute("type2", ignore and "togglemenu" or nil)
    local left, right, top, bottom = frame:GetHitRectInsets()
    if ns.IsNumber(left) then
        button:SetHitRectInsets(left, right, top, bottom)
    end
    button:SetFrameLevel(frame:GetFrameLevel() + LEVEL)
    button:Show()
end

local function applyAll()
    for _, entry in ipairs(FRAMES) do
        applyOne(entry)
    end
end

-- Our buttons are secure, so they change only out of combat; a change in combat waits for its end.
local function queueApply()
    ns.AfterCombat(applyAll)
end

-- The panel beside Blizzard's click casting window -------------------------------------------

local WIDTH = 220
local PAD = 16 -- the content's inset from the panel's sides
local ROW = 28 -- a checkbox row's height

local panel
local checks = {} -- option key -> its checkbox in the panel
local window -- ClickBindingFrame, once its addon has loaded

local function refreshPanel()
    if not panel then
        return
    end
    for key, box in pairs(checks) do
        box:SetChecked(module.db[key] == true)
    end
end

-- Beside the window, or beside the spellbook or macro window Blizzard opens next to it (its
-- focusedFrame, read only), on the right where there's room and else on the window's left.
local function place()
    if not (panel and window) then
        return
    end
    local beside = window
    local focused = window.focusedFrame
    if focused and focused.IsShown and focused:IsShown() then
        local wRight, fLeft = window:GetRight(), focused:GetLeft()
        if ns.IsNumber(wRight) and ns.IsNumber(fLeft) and fLeft >= wRight - 1 then
            beside = focused
        end
    end
    panel:ClearAllPoints()
    local right, screen = beside:GetRight(), UIParent:GetRight()
    local scale = beside:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if ns.IsNumber(right) and ns.IsNumber(screen) and (right + WIDTH) * scale > screen then
        panel:SetPoint("TOPRIGHT", window, "TOPLEFT", -2, 0)
        panel:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", -2, 0)
    else
        panel:SetPoint("TOPLEFT", beside, "TOPRIGHT", 2, 0)
        panel:SetPoint("BOTTOMLEFT", beside, "BOTTOMRIGHT", 2, 0)
    end
end

-- Blizzard lays its panels out as they open, so the place is worked out a moment after.
local queuePlace = ns.Frames.Coalesce(place, 0.05, module)

local function newCheck(parent, key, y)
    local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    box:SetSize(26, 26)
    box:SetPoint("TOPLEFT", PAD, y)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", box, "RIGHT", 2, 1)
    label:SetPoint("RIGHT", parent, "RIGHT", -PAD, 0)
    label:SetJustifyH("LEFT")
    label:SetText(NAMES[key])
    box:SetHitRectInsets(0, -(WIDTH - PAD * 2 - 26), 0, 0) -- the label clicks it too
    box:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if _G.PlaySound and _G.SOUNDKIT then
            _G.PlaySound(checked and _G.SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON
                or _G.SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        end
        ns.SetOption(module.name, key, checked)
    end)
    box:SetScript("OnEnter", function(self)
        local tip = _G.GameTooltip
        tip:SetOwner(self, "ANCHOR_RIGHT")
        tip:SetText(NAMES[key], 1, 1, 1)
        tip:AddLine(DESCRIPTIONS[key], nil, nil, nil, true)
        tip:Show()
    end)
    box:SetScript("OnLeave", function()
        _G.GameTooltip:Hide()
    end)
    checks[key] = box
end

local function build()
    local ok, frame = pcall(CreateFrame, "Frame", nil, window, "ButtonFrameTemplate")
    if not (ok and frame) then
        frame = CreateFrame("Frame", nil, window, "BasicFrameTemplateWithInset")
    end
    panel = frame
    panel:SetWidth(WIDTH)
    if _G.ButtonFrameTemplate_HidePortrait then
        pcall(_G.ButtonFrameTemplate_HidePortrait, panel)
    end
    local gray = ns.Colors.GRAY
    local title = format(L.FRAMES_WINDOW_TITLE, ns.Colors.Code(gray[1], gray[2], gray[3]) .. ns.title .. "|r",
        L.CLICKCAST_TITLE)
    if panel.SetTitle then
        panel:SetTitle(title)
    elseif panel.TitleText then
        panel.TitleText:SetText(title)
    end
    -- The panel opens and closes with Blizzard's window; its own close button would go through the
    -- panel manager.
    if panel.CloseButton then
        panel.CloseButton:Hide()
    end

    local header = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOPLEFT", PAD, -36)
    header:SetPoint("RIGHT", panel, "RIGHT", -PAD, 0)
    header:SetJustifyH("LEFT")
    header:SetText(L.CLICKCAST_PANEL_HEADER)

    local y = -58
    for _, key in ipairs(KEYS) do
        newCheck(panel, key, y)
        y = y - ROW
    end

    local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", PAD, y - 12)
    note:SetPoint("RIGHT", panel, "RIGHT", -PAD, 0)
    note:SetJustifyH("LEFT")
    note:SetJustifyV("TOP")
    note:SetTextColor(gray[1], gray[2], gray[3])
    note:SetText(L.CLICKCAST_PANEL_NOTE)

    panel:SetScript("OnShow", function() -- our own frame
        refreshPanel()
        queuePlace()
    end)
end

-- Builds the panel once Blizzard's click casting window has loaded.
local function attach()
    window = _G.ClickBindingFrame
    if not window or not module.enabled then
        return
    end
    if not panel then
        build()
    end
    panel:Show()
    -- The spellbook or macro window Blizzard opens beside it moves the panel along.
    module:Hook(window, "SetFocusedFrame", queuePlace)
    module:Hook(window, "ClearFocusedFrame", queuePlace)
    module:HookScript(window, "OnShow", queuePlace)
    refreshPanel()
    queuePlace()
end

function module:OnEnable()
    if _G.EditModeManagerFrame then
        self:Hook(_G.EditModeManagerFrame, "EnterEditMode", queueApply)
        self:Hook(_G.EditModeManagerFrame, "ExitEditMode", queueApply)
    end
    -- PartyFrame makes its member frames again when the group's layout changes.
    self:On("GROUP_ROSTER_UPDATE", queueApply)
    queueApply()
    ns.AddOns.WhenLoaded(ADDON, attach)
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, attach)
    queueApply()
    if panel then
        panel:Hide()
    end
end

function module:OnOptionChanged()
    queueApply()
    refreshPanel()
end
