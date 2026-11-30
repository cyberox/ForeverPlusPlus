-- Short Keybinds: the key label in the corner of each action button in short, so it fits: "SC" in
-- place of "s-C", "MMB" in place of "Middle Mouse", "N1" in place of "Num Pad 1". The usual
-- action bars, the pet bar, and the extra action button.
--
-- Blizzard writes the label each time the bindings change, as GetBindingText(key, 1) on its HotKey
-- font string, in a method of each button's own (ns.ActionButtons.EachLabeled), so each is hooked,
-- and after Blizzard's the label gets the short text, built from the binding's raw key ("SHIFT-C")
-- by ns.Keys.Short rather than from the game's text, which differs in every language. A font
-- string isn't protected, so this works in combat too. Only the label's text is ours: Blizzard's
-- range check reads it back only to compare it with its range dot, which a button with no key
-- shows, and those are left alone. Controller buttons keep the game's own icons.
local _, ns = ...

local pairs, setmetatable = pairs, setmetatable
local GetBindingText = GetBindingText

local L = ns.L
local Keys, ActionButtons = ns.Keys, ns.ActionButtons

local module = ns.NewModule("ShortKeybinds", L.SHORTKEYBINDS_DESC, {
    enabled = false,
})
module.title = L.SHORTKEYBINDS_TITLE
module.presets = { developer = { enabled = true } }
module.category = "actionbars"
module.added = "1.10.0"

local provider = {} -- offered while the module is on; being there is all it says

local shortened = setmetatable({}, { __mode = "k" }) -- buttons whose label is ours now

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

function module:OnEnable()
    ActionButtons.EachLabeled(function(button, method)
        self:Hook(button, method, shorten)
        shorten(button)
    end)
    -- For a button of our own with a key label (Quest Item Button's), which follows this module.
    ns.Providers.Set("shortKeybinds", provider)
end

-- Blizzard's own text back, as its method writes it, on the labels we changed. GetBindingText is
-- called with 1 as Blizzard's UpdateHotkeys calls it (wowlua-ls expects a string there), which
-- gives the abbreviated "s-C".
function module:OnDisable()
    ns.Providers.Set("shortKeybinds", nil)
    for button in pairs(shortened) do
        local key = ActionButtons.LabelKey(button)
        if key then
            button.HotKey:SetText(GetBindingText(key, 1))
        end
        shortened[button] = nil
    end
end
