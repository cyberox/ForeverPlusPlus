-- Text Style: one Font, Outline, and Smooth Text for the text Forever++ draws or styles, so they're
-- set once instead of in every module. Each module's own Font, Outline, and Smooth Text default to
-- Global, which reads these (ns.Fonts.Global); a module set to anything else keeps its own. Off, or
-- at these defaults, Global is each text's own look, so nothing changes until the player picks.
-- Chat Font's Font is the chat's own choice, so it doesn't follow this one.
-- Chat Messages Style is the same for what modules say in chat: every module's Chat Messages
-- defaults to Global, which reads it (ns.ChatGlobal) while this module is on, else Forever++ Style.
local _, ns = ...

local ipairs, CreateFrame = ipairs, CreateFrame

local L = ns.L
local Fonts = ns.Fonts

local module = ns.NewModule("TextStyle", L.TEXTSTYLE_DESC, {
    enabled = false,
    font = "default", -- Fonts.KEEP: each text's own face
    outline = "default", -- Fonts.KEEP: each text's own outline
    smooth = false,
    chatStyle = "addon", -- Chat Messages' Global: "addon" (Forever++ Style) or "game" (Game Style)
})
module.title = L.TEXTSTYLE_TITLE
module.group = "interface"
module.added = "2.0.0"

module.options = {
    {
        key = "font", name = L.TEXTSTYLE_FONT, description = L.TEXTSTYLE_FONT_DESC,
        choices = Fonts.ChoicesAfter({ Fonts.KEEP, L.FONT_FACE_DEFAULT }),
        available = Fonts.CanChange, needs = L.SETTINGS_NEEDS_LANGUAGE,
    },
    Fonts.OutlineOption("outline", { description = L.TEXTSTYLE_OUTLINE_DESC,
        choices = Fonts.OutlineChoices(true) }),
    { key = "smooth", name = L.FONT_SMOOTH, description = L.TEXTSTYLE_SMOOTH_DESC },
    -- Not a look of text but how Forever++'s lines read in chat: set once here, as the font is.
    {
        key = "chatStyle", name = L.TEXTSTYLE_CHAT_STYLE, description = L.TEXTSTYLE_CHAT_STYLE_DESC,
        added = "2.0.0",
        choices = { { "addon", L.CHAT_MESSAGES_ADDON }, { "game", L.CHAT_MESSAGES_GAME } },
    },
}

-- A few lines of text on the module's page in the Font, Outline, and Smooth Text picked: a title,
-- a sentence, and numbers, each in a font of the game's that our texts start from.
local SAMPLE_WIDTH = 360
local SAMPLE_LINES = {
    { "GameFontNormalLarge", L.TEXTSTYLE_TITLE },
    { "GameFontHighlight", L.TEXTSTYLE_DESC },
    { "NumberFontNormal", "1234567890" },
}

module.preview = {
    stage = "frame",
    build = function(parent)
        local sample = CreateFrame("Frame", nil, parent)
        sample.lines = {}
        for index, line in ipairs(SAMPLE_LINES) do
            local text = sample:CreateFontString(nil, "OVERLAY", line[1])
            text:SetWidth(SAMPLE_WIDTH)
            text:SetJustifyH("CENTER")
            text:SetText(line[2])
            sample.lines[index] = text
        end
        return sample
    end,
    paint = function(stage)
        local sample, db = stage.sample, module.db
        local y = 0
        for _, text in ipairs(sample.lines) do
            Fonts.Restore(text)
            Fonts.Apply(text, nil, db.font, db.outline, db.smooth)
            text:ClearAllPoints()
            text:SetPoint("TOP", 0, -y)
            y = y + text:GetStringHeight() + 6
        end
        sample:SetSize(SAMPLE_WIDTH, y - 6)
    end,
}

Fonts.SetGlobal(function()
    if module.enabled then
        local db = module.db
        return { font = db.font, outline = db.outline, smooth = db.smooth }
    end
end)

ns.SetChatGlobal(function()
    if module.enabled then
        return module.db.chatStyle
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
