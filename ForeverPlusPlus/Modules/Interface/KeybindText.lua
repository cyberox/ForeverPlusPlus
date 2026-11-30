-- Keybind Text: the key label in the corner of each action button at another size, outline, and
-- Smooth Text (Slug). The usual action bars, the pet bar, and the extra action button, and the key
-- labels on Forever++'s own buttons, which read these settings through ns.Keys.Label.
--
-- The label is the button's HotKey font string. Blizzard never sets its font: it inherits
-- NumberFontNormalSmallGray (NumberFontNormalGray on the extra action button), and the button's own
-- method only writes its text and, on the action bars, its size each time the bindings change
-- (ns.ActionButtons.EachLabeled; ActionBarActionButtonMixin:UpdateHotkeys on the forever branch,
-- read 2026-11-30). So the font is set once through ns.Fonts and stays, and after each of those
-- methods the label's height is set again: Blizzard gives a keyboard key's label a fixed 10 pixels
-- (the pet bar's has the same from ActionButtonTemplate), which would cut off a bigger font. The
-- extra action button's label sizes itself. A font string isn't protected and no Lua value of
-- Blizzard's is written, so the button's secure code is untouched; all of it is still done out of
-- combat, since the label sits on a protected button. A controller's key is drawn as its icon at
-- a size of the game's own and left alone.
local _, ns = ...

local _G, setmetatable, max, ceil = _G, setmetatable, math.max, math.ceil
local InCombatLockdown = InCombatLockdown

local L = ns.L
local Fonts, ActionButtons = ns.Fonts, ns.ActionButtons

local module = ns.NewModule("KeybindText", L.KEYBINDTEXT_DESC, {
    enabled = false,
    size = 100, -- percent of Blizzard's own size
    outline = "global", -- ns.Fonts.GLOBAL: Text Style's, else Blizzard's own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.title = L.KEYBINDTEXT_TITLE
module.category = "interface"
module.added = "1.11.0"
Fonts.Follow(module, function(self)
    self:OnOptionChanged()
end)

module.options = {
    {
        key = "size",
        name = L.KEYBINDTEXT_SIZE,
        description = L.KEYBINDTEXT_SIZE_DESC,
        min = 50, max = 200, step = 10, format = "%d%%",
    },
    Fonts.OutlineOption("outline"),
    Fonts.SmoothOption("smooth"),
}

local KEY_HEIGHT = 10 -- the height Blizzard gives a keyboard key's label

-- HotKey -> { size = Blizzard's font size, fixed = its height is Blizzard's KEY_HEIGHT }, while
-- the label is ours.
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
    if key and ActionButtons.IsPadKey(key) then
        unstyle(hotkey, false)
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
    local scale = db.size / 100
    Fonts.Set(hotkey, nil, saved.size * scale, db.outline, db.smooth)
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
    ns.Providers.Set("keybindText", { size = db.size, outline = db.outline, smooth = db.smooth })
end

function module:OnEnable()
    ActionButtons.EachLabeled(function(button, method)
        self:Hook(button, method, style)
    end)
    styleAll()
    offer()
end

function module:OnDisable()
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

function module:OnOptionChanged()
    if self.enabled then
        styleAll()
        offer()
    end
end
