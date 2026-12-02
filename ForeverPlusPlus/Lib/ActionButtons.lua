-- Blizzard's action buttons and what their slots hold, for modules that mark buttons with frames of
-- their own or tint their icons. The buttons are protected, so we only read them, and a mark is our
-- own child frame, made out of combat (a child of a protected button can't be made in combat;
-- showing and hiding one we already made is fine). A tint is our own texture, made out of combat too.
local _, ns = ...

local _G, ipairs, pairs, setmetatable = _G, ipairs, pairs, setmetatable
local CreateFrame, GetActionInfo, InCombatLockdown = CreateFrame, GetActionInfo, InCombatLockdown
local C_ActionBar, GetActionText, EventRegistry = C_ActionBar, GetActionText, EventRegistry
local GetBindingKey = GetBindingKey

local ActionButtons = {}
ns.ActionButtons = ActionButtons

local readable = ns.IsReadable

-- Blizzard's action bars, in the order /fpp ranks numbers them: the button name prefix of each.
local BARS = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button",
    "MultiBar7Button",
}
local BUTTONS = 12
-- Levels above the button: past its cooldown, flash, and the other child frames Blizzard stacks
-- on it, so a mark is never drawn under them.
local LEVELS_ABOVE = 20

-- The controller interface's bars, which stand in for every bar above while it's on (Blizzard
-- hides those): four bars of eight buttons, and the stance's own slots. They're real action
-- buttons with slots of their own, kept in `GamepadMainActionBarFrame.PageUnit.actionBars[key]
-- .actionButtons` (Blizzard_GamepadActionBars' PageUnit.lua and ActionBar.lua, build 70938; read,
-- not seen in game). The targeting and shortcut bars, and the top bar's Interact, Inspect, Back,
-- and Jump, hold no action: their slot is 0, which Content gives nil for.
local PAD_BARS = { "topBar", "leftBar", "rightBar", "bottomBar", "stanceBar" }

local function eachPadButton(fn)
    local frame = GamepadMainActionBarFrame
    local unit = frame and frame.PageUnit
    local bars = unit and unit.actionBars
    if not bars then
        return
    end
    for bar, key in ipairs(PAD_BARS) do
        local buttons = bars[key] and bars[key].actionButtons
        if buttons then
            for index, button in ipairs(buttons) do
                fn(button, bar, index)
            end
        end
    end
end

---Calls `fn(button, bar, index)` for every button of Blizzard's usual action bars, whether in use
---or not (the controller interface hides them while it's on).
---@param fn fun(button: table, bar: number, index: number)
function ActionButtons.EachBar(fn)
    for bar, prefix in ipairs(BARS) do
        for index = 1, BUTTONS do
            local button = _G[prefix .. index]
            if button then
                fn(button, bar, index)
            end
        end
    end
end

---Calls `fn(button, bar, index)` for every Blizzard action button in use: the controller
---interface's while it's on, the usual bars' otherwise. With `all`, both sets, for hooking every
---button once (bar numbers then repeat between the two).
---@param fn fun(button: table, bar: number, index: number)
---@param all boolean?
function ActionButtons.Each(fn, all)
    local pad = ns.Gamepad.On()
    if all or not pad then
        ActionButtons.EachBar(fn)
    end
    if all or pad then
        eachPadButton(fn)
    end
end

local watchers = {} -- module -> fn
local watching = false

---Calls `fn()` while `module` is on, each time a button's slot changes without one of the action
---bar events: the controller interface's bars change page by giving each button another slot,
---and say so only through EventRegistry's "ActionButton.OnActionChanged". Coalesce what it does.
---@param module table
---@param fn fun()
function ActionButtons.Watch(module, fn)
    watchers[module] = fn
    -- Only with the controller interface on, so nothing is heard without it: turning it on or
    -- off takes a reload (the swap needs one "to achieve proper input handling", Blizzard's own
    -- note in Blizzard_Kiosk's ColdSwap.lua), and modules ask again as they turn on after it.
    if watching or not ns.Gamepad.On() or not (EventRegistry and EventRegistry.RegisterCallback) then
        return
    end
    watching = true
    EventRegistry:RegisterCallback("ActionButton.OnActionChanged", function()
        for watcher, changed in pairs(watchers) do
            if watcher.enabled then
                changed()
            end
        end
    end, ActionButtons)
end

---What the button's slot holds: its kind ("spell", "macro", "item") and ID, or nil for an empty
---slot or one that can't be read now. A macro's ID is the spell or item it shows, not its index,
---and its subtype says which ("spell" for a spell; it may be secret, so check it's readable);
---ActionButtons.MacroName tells which macro it is.
---@param button table
---@return string? kind
---@return number? id
---@return string? subType
function ActionButtons.Content(button)
    local action = button.action
    if not (action and readable(action)) or action == 0 then
        return nil
    end
    local kind, id, subType = GetActionInfo(action)
    if not (kind and readable(kind) and readable(id)) then
        return nil
    end
    return kind, id, subType
end

---The name of the macro in the button's slot, or nil when it holds none or can't be read now.
---@param button table
---@return string?
function ActionButtons.MacroName(button)
    local action = button.action
    local get = C_ActionBar and C_ActionBar.GetActionText or GetActionText
    if not (get and action and readable(action)) then
        return nil
    end
    local name = get(action)
    return ns.IsText(name, true) and name or nil
end

---The key bound to the button as the game stores it ("SHIFT-C"), or nil for none. Found as the
---button's own key text is: its `bindingAction`, else a click binding on it
---(ActionBarActionButtonMixin:UpdateHotkeys, Blizzard_ActionBar/Shared/ActionButton.lua on the
---forever branch, read 2026-11-28).
---@param button table
---@return string?
function ActionButtons.Key(button)
    local command = button.bindingAction
    local key = ns.IsText(command, true) and GetBindingKey(command) or nil
    if not key then
        local name = button.GetName and button:GetName()
        key = name and GetBindingKey("CLICK " .. name .. ":LeftButton") or nil
    end
    return key
end

-- Key labels -------------------------------------------------------------------------------------
-- The key label in a button's corner (its HotKey font string) is written by the button's own
-- method each time the bindings change: UpdateHotkeys on the usual bars and the extra action
-- button, SetHotkeys on the pet bar (Blizzard_ActionBar's ActionButton.lua and PetActionBar.lua,
-- build 70205). Each button carries its own copy of the method (a mixin is copied into it), so a
-- module hooks it on each button. The stance bar has no labels, and the controller interface's
-- own bars draw icons.

local PET_BUTTONS = 10 -- PetActionBar's numButtons (NUM_PET_ACTION_SLOTS)
local pet = setmetatable({}, { __mode = "k" }) -- the pet bar's buttons

---Calls `fn(button, method)` for every button with a key label: the usual bars, the extra action
---button, and the pet bar, with the name of the method that writes the label.
---@param fn fun(button: table, method: string)
function ActionButtons.EachLabeled(fn)
    ActionButtons.EachBar(function(button)
        fn(button, "UpdateHotkeys")
    end)
    if _G.ExtraActionButton1 then
        fn(_G.ExtraActionButton1, "UpdateHotkeys")
    end
    for index = 1, PET_BUTTONS do
        local button = _G["PetActionButton" .. index]
        if button then
            pet[button] = true
            fn(button, "SetHotkeys")
        end
    end
end

local sampleKeys = setmetatable({}, { __mode = "k" }) -- a preview's sample button -> its raw key

---Says which raw key a sample button of a preview (Lib/Previews.lua) stands for, so `LabelKey`
---answers for it as for a real button and a module labels it with the code that labels those.
---@param button table our own frame, with a `HotKey` font string
---@param key string
function ActionButtons.SampleKey(button, key)
    sampleKeys[button] = key
end

---The raw key a labeled button's label shows ("SHIFT-C"), looked up as Blizzard looks it up for
---the label, or nil for none.
---@param button table
---@return string?
function ActionButtons.LabelKey(button)
    if sampleKeys[button] then
        return sampleKeys[button]
    end
    if pet[button] then
        return GetBindingKey("BONUSACTIONBUTTON" .. button:GetID())
    end
    return ActionButtons.Key(button)
end

---Whether `key` is a controller's button, whose label the game draws as its icon.
---@param key string
---@return boolean
function ActionButtons.IsPadKey(key)
    local forPad = _G.IsBindingForGamePad
    return forPad and forPad(key) and true or false
end

---The key of the first action button with a key that holds the macro named `name`, or nil.
---@param name string
---@return string?
function ActionButtons.MacroKey(name)
    local found
    ActionButtons.Each(function(button)
        if not found and ActionButtons.MacroName(button) == name then
            found = ActionButtons.Key(button)
        end
    end)
    return found
end

---A set of marks: one frame of ours over each action button that needs one, made the first time
---it's asked for out of combat. `build(frame)` adds the frame's regions.
---@param build fun(frame: table)
---@return table marks with `Get(button)` (the button's frame, made if it can be, or nil), `Find(button)` (only one already made), and `HideAll()`
function ActionButtons.Marks(build)
    local frames = setmetatable({}, { __mode = "k" }) -- button -> our frame
    local marks = {}

    function marks.Find(button)
        return frames[button]
    end

    function marks.Get(button)
        local frame = frames[button]
        if frame or InCombatLockdown() then
            return frame
        end
        frame = CreateFrame("Frame", nil, button)
        frame:SetAllPoints()
        frame:SetFrameLevel(button:GetFrameLevel() + LEVELS_ABOVE)
        frame:EnableMouse(false)
        build(frame)
        frames[button] = frame
        return frame
    end

    function marks.HideAll()
        for _, frame in pairs(frames) do
            frame:Hide()
        end
    end

    return marks
end

-- The bars' rounded icon: Blizzard's IconMask, `UI-HUD-ActionBar-IconFrame-Mask`, 64 wide for a
-- 45 icon and centered on it (Mainline ActionButtonTemplate.xml), and the cooldown swipe's inset
-- from the icon, Blizzard's own square that stays inside the frame (the same file).
local MASK_ATLAS = "UI-HUD-ActionBar-IconFrame-Mask"
local MASK, ICON, INSET = 64, 45, 3

-- Shapes a tint the icon's masks didn't reach: our own copy of the bar's mask on the button, sized
-- to the icon as Blizzard's is, or, on a client without the mask, the swipe's square inside the
-- frame's edge. Made out of combat with the tint.
local function shapeTint(tint, button, icon)
    local size = icon:GetWidth()
    if not (ns.IsNumber(size) and size > 0) then
        size = ICON
    end
    if tint.AddMaskTexture and button.CreateMaskTexture and ns.Frames.HasAtlas(MASK_ATLAS) then
        local mask = button:CreateMaskTexture()
        mask:SetAtlas(MASK_ATLAS)
        mask:SetSize(MASK * size / ICON, MASK * size / ICON)
        mask:SetPoint("CENTER", icon, "CENTER", 0, 0)
        tint:AddMaskTexture(mask)
        return
    end
    local inset = INSET * size / ICON
    tint:ClearAllPoints()
    tint:SetPoint("TOPLEFT", icon, "TOPLEFT", inset, -inset)
    tint:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -inset, inset)
end

---A set of tints: one texture over each action button's icon that needs one, in the icon's own
---rounded shape and just above it, so the frame art, cooldown, and key and count text stay on top
---(`ItemButtons.Tint`). Never a mark's frame for a tint: a frame over the button covers all of
---those. A tint is a color laid over the icon ("BLEND") and never multiplied in ("MOD"): a mask
---only takes away alpha, which MOD ignores, so a MOD tint fills the icon's whole square and colors
---the corners outside the rounded frame. It takes the icon's own masks (`ItemButtons.MatchShape`),
---or, when none reach it, a copy of the bar's mask of its own. A tint is a texture on Blizzard's
---button, made the first time it's asked for out of combat; showing or hiding it is fine in combat,
---as it isn't protected.
---
---A color with no alpha, { r, g, b }, is multiplied in all the same, as the bags' tint is: the tint
---is then a second copy of the icon's own picture in that vertex color, drawn over the icon. A
---picture is laid over like any other, so the mask shapes it, and it looks as MOD would.
---@param color number[] { r, g, b, a } laid over the icon, or { r, g, b } multiplied into it
---@return table tints with `Set(button, on, make)` (shows or hides it, made if it can be when `on` or `make`, so it's there to show in combat; returns it while it shows) and `HideAll()`
function ActionButtons.Tints(color)
    local made = setmetatable({}, { __mode = "k" }) -- button -> our texture
    local tints = {}
    local multiply = color[4] == nil

    -- The icon's picture as it is now, in our color. Its file and coords go straight from the
    -- icon to our texture, never read: with no picture ours draws nothing.
    local function copyIcon(tint, icon)
        tint:SetTexture(icon:GetTexture())
        tint:SetTexCoord(icon:GetTexCoord())
        tint:SetVertexColor(color[1], color[2], color[3])
    end

    function tints.Set(button, on, make)
        local tint = made[button]
        if not tint and (on or make) and not InCombatLockdown() then
            local icon = button.icon or button.Icon
            if icon then
                local masks
                tint, masks = ns.ItemButtons.Tint(icon, color, "BLEND")
                if masks == 0 then
                    shapeTint(tint, button, icon)
                end
                made[button] = tint
            end
        end
        if not tint then
            return nil
        end
        if on and multiply then
            local icon = button.icon or button.Icon
            if icon then
                copyIcon(tint, icon)
            end
        end
        tint:SetShown(on and true or false)
        return on and tint or nil
    end

    function tints.HideAll()
        for _, tint in pairs(made) do
            tint:Hide()
        end
    end

    return tints
end
