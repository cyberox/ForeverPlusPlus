-- Text Style: one Font, Outline, and Smooth Text for the text Forever++ draws or styles, so they're
-- set once instead of in every module. Each module's own Font, Outline, and Smooth Text default to
-- Global, which reads these (ns.Fonts.Global); a module set to anything else keeps its own. Off, or
-- at these defaults, Global is each text's own look, so nothing changes until the player picks.
-- Chat Font's Font is the chat's own choice, so it doesn't follow this one.
local _, ns = ...

local L = ns.L
local Fonts = ns.Fonts

local module = ns.NewModule("TextStyle", L.TEXTSTYLE_DESC, {
    enabled = false,
    font = "default", -- Fonts.KEEP: each text's own face
    outline = "default", -- Fonts.KEEP: each text's own outline
    smooth = false,
})
module.title = L.TEXTSTYLE_TITLE
module.category = "interface"
module.added = "1.11.0"

module.options = {
    {
        key = "font", name = L.TEXTSTYLE_FONT, description = L.TEXTSTYLE_FONT_DESC,
        choices = Fonts.ChoicesAfter({ Fonts.KEEP, L.FONT_FACE_DEFAULT }),
        available = Fonts.CanChange, needs = L.SETTINGS_NEEDS_LANGUAGE,
    },
    Fonts.OutlineOption("outline", nil, { description = L.TEXTSTYLE_OUTLINE_DESC,
        choices = Fonts.OutlineChoices(true) }),
    { key = "smooth", name = L.FONT_SMOOTH, description = L.TEXTSTYLE_SMOOTH_DESC },
}

Fonts.SetGlobal(function()
    if module.enabled then
        local db = module.db
        return { font = db.font, outline = db.outline, smooth = db.smooth }
    end
end)

function module:OnEnable()
    Fonts.GlobalChanged()
end

function module:OnDisable()
    Fonts.GlobalChanged()
end

function module:OnOptionChanged()
    if self.enabled then
        Fonts.GlobalChanged()
    end
end
