-- Quick toggles for the game's own settings (NPC Names, Enable Interact Key): a module declares one
-- as its file loads, with how to read the setting the way the game's own control reads it and how
-- to switch it the way that control sets it. Anything may then offer it (a button of the module's,
-- its key binding, the Minimap Button's menu through List) without knowing whose it is, and every
-- click goes through Click, so the combat wait lives here once. A toggle saves nothing: the setting
-- is the game's, and only the player's click or key changes it.
-- A module's own choice the player flips often (Waypoints' Show As) can be one too, declared with
-- `game = false`: its Switch sets the module's option as the player's choice (ns.SetOption), and
-- the Minimap Button's Game Settings leave it out. A choice of more than two goes the same way:
-- Switch takes the next one, and IsOn is only whether it's off the first. One whose button does a
-- second thing on a right click names that toggle as its `right` (Waypoints' Show Waypoints, with
-- Show As as its right click). The player can swap a button's click and right click (Quest
-- Tracker's Swap Click and Right Click, through `SwapClicks`), one with no `right` then switching
-- on a right click and doing nothing on a click: a button asks `ClickedBy` which toggle a mouse
-- button clicks, and the toggle's Tooltip asks `IsClick` which hint goes with which click, so the
-- two always agree. Its key clicks the toggle itself, swapped or not. A toggle whose state changes
-- by something that isn't a game event or an option (Show Waypoints' saved data) calls `Changed`,
-- and whatever shows it hears that through `OnChanged`.
-- Keys: a toggle with a `button` name gets a key in Blizzard's Key Bindings (its line in
-- Bindings.xml clicks that button by name). The button is ours, made here at login: hidden, with
-- no art, and only ever a target for the key. So the key works whatever shows (no button on the
-- tracker, the declaring module off), as the Minimap Button's menu does: the setting is the
-- game's, and the player bound the key. We never bind one.
local _, ns = ...

local ipairs, setmetatable, InCombatLockdown = ipairs, setmetatable, InCombatLockdown
local CreateFrame, GetBindingKey, GetBindingText = CreateFrame, GetBindingKey, GetBindingText

local GameToggles = {}
ns.GameToggles = GameToggles

local list, byKey = {}, {}
local loggedIn = false

-- The title of our section in Blizzard's Key Bindings: every key in Bindings.xml has this global's
-- name as its category, and the client titles a category with _G[category].
BINDING_HEADER_FOREVERPLUSPLUS = ns.title

local Toggle = {}
Toggle.__index = Toggle

-- The named button a toggle's key clicks, made once. A plain Button, not a secure one, so it can
-- be made at any time; hidden, since a binding's click doesn't need it shown.
local function makeKeyButton(toggle)
    if not toggle.button or _G[toggle.button] then
        return
    end
    local button = CreateFrame("Button", toggle.button, UIParent)
    button:Hide()
    button:RegisterForClicks("LeftButtonUp") -- once a press, not on both the press and the release
    button:SetScript("OnClick", function()
        toggle:Click()
    end)
end

---Declares a toggle. `def` holds:
---  key: unique name. text: the menu's label, in the game's words.
---  IsOn(): whether it's on, read as the game's control reads it.
---  Switch(): turns it the other way; only ever called out of combat.
---  Available()?: false while it can't be used here (the setting isn't on this client); true if nil.
---  Tooltip(tooltip)?: adds the setting's state to a tooltip, under its title.
---  button?: the global name of the button its key clicks (a line in Bindings.xml), and
---  binding?: the key's name in Blizzard's Key Bindings.
---  game?: false for a module's own option rather than a game setting.
---  inCombat?: true when Switch may run in combat (it changes nothing the game protects).
---  Icon()?: the atlas a button shows for it now, in place of a fixed one; it still grays while
---  off.
---  right?: another toggle its button's right click clicks; this one's Tooltip says what both
---  clicks do. Set after both are declared.
---@param def table
---@return table toggle
function GameToggles.New(def)
    local toggle = setmetatable(def, Toggle)
    toggle.waiting, toggle.queued, toggle.swapped = false, false, false
    list[#list + 1] = toggle
    byKey[def.key] = toggle
    if def.button then
        -- Blizzard's Key Bindings reads this name when it lists Bindings.xml's keys.
        local BINDING = "CLICK " .. def.button .. ":LeftButton"
        toggle.action = BINDING
        _G["BINDING_NAME_" .. BINDING] = def.binding
        if loggedIn then
            makeKeyButton(toggle)
        end
    end
    return toggle
end

-- The key buttons of the toggles declared as the addon loaded.
local function onLogin()
    ns.Off("PLAYER_LOGIN", onLogin)
    loggedIn = true
    for _, toggle in ipairs(list) do
        makeKeyButton(toggle)
    end
end
ns.On("PLAYER_LOGIN", onLogin)

---The key the player bound to it, as the game writes it ("ALT-Q" as "Alt-Q"), or nil.
---@return string|nil
function Toggle:Key()
    local key = self.action and GetBindingKey(self.action)
    if not key then
        return nil
    end
    return GetBindingText(key) or key
end

---The toggle declared under `key`, or nil.
---@param key string
---@return table|nil
function GameToggles.Get(key)
    return byKey[key]
end

---Every toggle, in the order they were declared.
---@return table[]
function GameToggles.List()
    local copy = {}
    for i, toggle in ipairs(list) do
        copy[i] = toggle
    end
    return copy
end

local listeners = {}

---Calls `fn(toggle)` whenever a toggle says it changed (`toggle:Changed()`), for a button that
---shows it to draw it again.
---@param fn fun(toggle: table)
function GameToggles.OnChanged(fn)
    listeners[#listeners + 1] = fn
end

---Whether a click of its button with `mouseButton` clicks the toggle itself: for its Tooltip, to
---say which click its hint is for.
---@param mouseButton string
---@return boolean
function Toggle:IsClick(mouseButton)
    return self:ClickedBy(mouseButton) == self
end

---Says it changed, for one whose state no game event or option change tells of.
function Toggle:Changed()
    for _, fn in ipairs(listeners) do
        fn(self)
    end
end

---Swaps what its button's click and right click do, or puts them back: one without a `right` then
---switches on a right click, and a click does nothing. Says it changed when that changes, so
---whatever shows it draws its hints again.
---@param on boolean
function Toggle:SwapClicks(on)
    on = on == true
    if on ~= self.swapped then
        self.swapped = on
        self:Changed()
    end
end

---The toggle a click of its button with `mouseButton` clicks: itself on a click and its `right` on
---a right click, the other way round while swapped. Nil for a click it doesn't take.
---@param mouseButton string "LeftButton" or "RightButton"
---@return table|nil
function Toggle:ClickedBy(mouseButton)
    local left, right = self, self.right
    if self.swapped then
        left, right = right, left
    end
    if mouseButton == "LeftButton" then
        return left
    elseif mouseButton == "RightButton" then
        return right
    end
    return nil
end

---Whether it can be used now.
---@return boolean
function Toggle:Usable()
    return self.Available == nil or self.Available() == true
end

---Whether a click made in combat is waiting for it to end.
---@return boolean
function Toggle:Waiting()
    return self.waiting
end

---The player's click: switches it now, or once combat ends (the game keeps some settings from
---changing then). A second click before combat ends takes the first back. What it is now is read
---when the switch runs, so a click in combat switches from what it is once combat ends.
function Toggle:Click()
    if not self:Usable() then
        return
    end
    if self.inCombat or not InCombatLockdown() then
        self.Switch()
        return
    end
    self.waiting = not self.waiting
    if self.queued then
        return
    end
    self.queued = true
    ns.AfterCombat(function()
        self.queued = false
        if self.waiting then
            self.waiting = false
            if self:Usable() then
                self.Switch()
            end
        end
    end)
end
