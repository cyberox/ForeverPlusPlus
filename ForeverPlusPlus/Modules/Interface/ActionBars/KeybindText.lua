-- Keybind Text: the key label in the corner of each action button, in short (Short Keybinds) and
-- at another size, outline, and Smooth Text (Slug). The usual action bars, the pet bar, and the
-- extra action button, and the key labels on Forever++'s own buttons, which follow both.
--
-- A part of Action Bars. Up to 1.10.0 this was the module Short Keybinds (ShortKeybinds): a
-- player who had it on has this part on, with Short Keybinds on, its default; the size and look
-- came in 2.0.0.
--
-- Short Keybinds: "SC" in place of "s-C", "MMB" in place of "Middle Mouse", "N1" in place of
-- "Num Pad 1". Blizzard writes the label each time the bindings change, as GetBindingText(key, 1)
-- on its HotKey font string, in a method of each button's own (ns.ActionButtons.EachLabeled), so
-- each is hooked, and after Blizzard's the label gets the short text, built from the binding's raw
-- key ("SHIFT-C") by ns.Keys.Short rather than from the game's text, which differs in every
-- language. A font string isn't protected, so this works in combat too. Only the label's text is
-- ours: Blizzard's range check reads it back only to compare it with its range dot, which a button
-- with no key shows, and those are left alone. Controller buttons keep the game's own icons.
--
-- The size and look: Blizzard never sets the label's font: it inherits NumberFontNormalSmallGray
-- (NumberFontNormalGray on the extra action button), and the button's own method only writes its
-- text and, on the action bars, its size each time the bindings change (ActionBarActionButtonMixin:
-- UpdateHotkeys on the forever branch, read 2026-11-30). So the font is set once through ns.Fonts
-- and stays, and after each of those methods the label's height is set again: Blizzard gives a
-- keyboard key's label a fixed 10 pixels (the pet bar's has the same from ActionButtonTemplate),
-- which would cut off a bigger font. The extra action button's label sizes itself. A font string
-- isn't protected and no Lua value of Blizzard's is written, so the button's secure code is
-- untouched; all of it is still done out of combat, since the label sits on a protected button. A
-- controller's key is drawn as its icon at a size of the game's own and left alone. At 100% with
-- no outline or Smooth Text to give (Global with Text Style off), the font isn't touched at all.
--
-- Hide Macro Names: the macro's name Blizzard writes across the bottom of a button holding one,
-- its Name font string (ActionBarActionButtonMixin:Update writes it from C_ActionBar.GetActionText;
-- nothing of Blizzard's sets its alpha, shows, or hides it: Blizzard_ActionBar's ActionButton.lua
-- and Mainline/ActionButtonTemplate.xml on the forever branch, read 2026-12-06). It's faded out
-- with its alpha, which isn't protected, so this works in combat too, and its alpha goes back when
-- the option or the part turns off. Its text is left as Blizzard writes it. Edit Mode has no
-- setting for it (EditModeSettingDisplayInfo.lua, same branch).
local _, ns = ...

local _G, pairs, ipairs, setmetatable, max, ceil = _G, pairs, ipairs, setmetatable, math.max, math.ceil
local GetBindingText, InCombatLockdown = GetBindingText, InCombatLockdown

local L = ns.L
local Keys, Fonts, ActionButtons = ns.Keys, ns.Fonts, ns.ActionButtons

local module = ns.modules.ActionBars:NewPart({
    key = "keybindText", name = L.KEYBINDTEXT_TITLE, description = L.KEYBINDTEXT_DESC,
    section = L.KEYBINDTEXT_TITLE,
}, {
    keybindText = false,
    short = true, -- Short Keybinds: the keys in short
    keybindSize = 100, -- percent of Blizzard's own size
    keybindOutline = "global", -- ns.Fonts.GLOBAL: Text Style's, else Blizzard's own
    keybindSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    hideMacroNames = false, -- the macro names on the buttons faded out
})
module.presets = { developer = { enabled = true } }
module.added = "1.10.0" -- as Short Keybinds
Fonts.Follow(module, function(self)
    self:OnOptionChanged()
end)

module:AddOptions(ns.Options({
    { key = "short", name = L.SHORTKEYBINDS_TITLE, description = L.SHORTKEYBINDS_DESC },
    ns.Frames.ScaleOption("keybindSize", { name = L.KEYBINDTEXT_SIZE, description = L.KEYBINDTEXT_SIZE_DESC,
        added = "2.0.0" }),
    Fonts.TextOptions("keybind", { added = "2.0.0" }),
    { key = "hideMacroNames", name = L.KEYBINDTEXT_MACRO_NAMES, description = L.KEYBINDTEXT_MACRO_NAMES_DESC,
        added = "2.0.0" },
}))

-- Short Keybinds ---------------------------------------------------------------------------------

local shortProvider = {} -- offered while the keys are in short; being there is all it says

local shortened = setmetatable({}, { __mode = "k" }) -- buttons whose label text is ours now

-- After Blizzard has written the button's label: the short text in its place.
local function shorten(button)
    local hotkey = button.HotKey
    local key = hotkey and ActionButtons.LabelKey(button)
    local short = key and not ActionButtons.IsPadKey(key) and Keys.Short(key)
    if short then
        hotkey:SetText(short)
        shortened[button] = true
    else
        shortened[button] = nil
    end
end

-- Blizzard's own text back, as its method writes it, on the labels we changed. GetBindingText is
-- called with 1 as Blizzard's UpdateHotkeys calls it (wowlua-ls expects a string there), which
-- gives the abbreviated "s-C".
local function unshortenAll()
    for button in pairs(shortened) do
        local key = ActionButtons.LabelKey(button)
        if key then
            button.HotKey:SetText(GetBindingText(key, 1))
        end
        shortened[button] = nil
    end
end

-- Whether the keys are in short now. For a button of our own with a key label (Quest Item
-- Button's, Fishing's, Smart Buff's), which follows it through the provider.
local function shortOn()
    return module.enabled and module.db.short and true or false
end

local function syncShort()
    if shortOn() then
        ActionButtons.EachLabeled(shorten)
        ns.Providers.Set("shortKeybinds", shortProvider)
    else
        ns.Providers.Set("shortKeybinds", nil)
        unshortenAll()
    end
end

-- Size and look -----------------------------------------------------------------------------------

local KEY_HEIGHT = 10 -- the height Blizzard gives a keyboard key's label

-- HotKey -> { size = Blizzard's font size, fixed = its height is Blizzard's KEY_HEIGHT }, while
-- the label's font is ours.
local styled = setmetatable({}, { __mode = "k" })

-- The label back as Blizzard had it. Its height only when `height`: a controller's key has a
-- height of Blizzard's own then.
local function unstyle(hotkey, height)
    local saved = styled[hotkey]
    if not saved then
        return
    end
    styled[hotkey] = nil
    Fonts.Set(hotkey, nil, saved.size, Fonts.KEEP, false)
    Fonts.Restore(hotkey)
    if height and saved.fixed then
        hotkey:SetHeight(KEY_HEIGHT)
    end
end

-- Whether the size and look change anything from Blizzard's own label. Nothing to change leaves
-- the font alone: Short Keybinds on its own never touched it.
local function restyles()
    local db = module.db
    return db.keybindSize ~= 100 or Fonts.Changes(nil, db.keybindOutline, db.keybindSmooth)
end

local restyleLater -- once combat ends

-- After Blizzard has written the button's label, or as an option changes: ours.
local function style(button)
    local hotkey = button.HotKey
    if not (module.enabled and hotkey and hotkey.SetFont) then
        return
    end
    if InCombatLockdown() then
        restyleLater()
        return
    end
    local key = ActionButtons.LabelKey(button)
    local pad = key and ActionButtons.IsPadKey(key)
    if pad or not restyles() then
        unstyle(hotkey, not pad)
        return
    end
    local saved = styled[hotkey]
    if not saved then
        local _, size = hotkey:GetFont()
        if not ns.IsNumber(size) then
            return
        end
        saved = { size = size, fixed = button ~= _G.ExtraActionButton1 }
        styled[hotkey] = saved
    end
    local db = module.db
    local scale = db.keybindSize / 100
    Fonts.Set(hotkey, nil, saved.size * scale, db.keybindOutline, db.keybindSmooth)
    if saved.fixed then
        hotkey:SetHeight(max(KEY_HEIGHT, ceil(KEY_HEIGHT * scale)))
    end
end

local function styleAll()
    ActionButtons.EachLabeled(style)
end

local waiting = false
function restyleLater()
    if waiting then
        return
    end
    waiting = true
    ns.AfterCombat(function()
        waiting = false
        if module.enabled then
            styleAll()
        end
    end)
end

-- What Forever++'s own buttons' key labels read (ns.Keys.Label): a new table each time, so its
-- listeners hear of the change.
local function offer()
    local db = module.db
    ns.Providers.Set("keybindText", { size = db.keybindSize, outline = db.keybindOutline,
        smooth = db.keybindSmooth })
end

-- Both, after Blizzard has written a label.
local function update(button)
    if shortOn() then
        shorten(button)
    end
    style(button)
end

-- Hide Macro Names --------------------------------------------------------------------------------

local hiddenNames = setmetatable({}, { __mode = "k" }) -- a button's Name -> its alpha before we hid it

-- A button's macro name hidden or back, as the option says now.
local function syncName(button)
    local name = button.Name
    if not (name and name.SetAlpha) then
        return
    end
    local hide = module.enabled and module.db.hideMacroNames
    if hide and hiddenNames[name] == nil then
        local before = name:GetAlpha()
        hiddenNames[name] = ns.IsNumber(before) and before or 1
        name:SetAlpha(0)
    elseif not hide and hiddenNames[name] ~= nil then
        name:SetAlpha(hiddenNames[name])
        hiddenNames[name] = nil
    end
end

-- Every action button's, the controller interface's too.
local function syncNames()
    ActionButtons.Each(syncName, true)
end

-- The sample bar (Lib/Previews.lua), whose labels the stage has just written as Blizzard would:
-- ours over them as over a real button's, or the font back while this is off.
module.preview = {
    stage = "actionbar",
    situations = { "range" }, -- the label turns red out of range
    paint = function(stage, on)
        for _, button in ipairs(stage.buttons) do
            if on then
                update(button)
                if module.db.hideMacroNames and button.Name then
                    button.Name:SetAlpha(0)
                end
            else
                unstyle(button.HotKey, true)
            end
        end
    end,
}

function module:OnEnable()
    ActionButtons.EachLabeled(function(button, method)
        self:Hook(button, method, update)
    end)
    syncShort()
    styleAll()
    syncNames()
    offer()
end

function module:OnDisable()
    syncShort()
    syncNames()
    ns.Providers.Set("keybindText", nil)
    ns.AfterCombat(function()
        if module.enabled then
            return
        end
        ActionButtons.EachLabeled(function(button)
            if button.HotKey then
                local key = ActionButtons.LabelKey(button)
                unstyle(button.HotKey, not (key and ActionButtons.IsPadKey(key)))
            end
        end)
    end)
end

function module:OnOptionChanged(key)
    if not self.enabled then
        return
    end
    if key == "short" then
        syncShort()
    elseif key == "hideMacroNames" then
        syncNames()
    else
        styleAll()
        offer()
    end
end
