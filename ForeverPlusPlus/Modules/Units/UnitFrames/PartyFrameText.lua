-- Unit Frames' Party Frame Text (a module of its own, PartyFrames, up to 1.10.0): options for
-- Blizzard's own party frames (the regular ones, not raid-style). Today that's the size of the
-- text on their health and mana bars.
--
-- Forever's party frames are Mainline's (Blizzard_UnitFrame/Shared/PartyFrame.lua and
-- Mainline/PartyMemberFrame.lua, PartyFrameTemplates.xml): PartyFrame is a VerticalLayoutFrame that
-- holds four secure PartyMemberFrameTemplate buttons from a pool, with parent keys MemberFrame1 to
-- MemberFrame4. Each has HealthBarContainer and ManaBar, protected frames
-- (SecureFrameParentPropagationTemplate), and on each a CenterText, LeftText, and RightText.
--
-- Only text scale is changed, on those six font strings, through SetTextScale: no frame of
-- Blizzard's is moved, sized, shown, hidden, or reparented, no field is written on one, and no value
-- on the bars is read, so the secure frames aren't touched and secret values never reach us.
-- Blizzard never sets these strings' font or scale itself, so nothing undoes it. It's still done out
-- of combat (ns.AfterCombat), since the strings sit on secure frames.
--
-- What the request also asked for, and why it isn't here (docs/forever-api.md, "Party frames"):
-- width, spacing, and a horizontal layout need Blizzard's protected bars and member frames sized
-- or anchored, which Blizzard redoes on every roster change, in combat too (ToPlayerArt,
-- PartyFrame:Layout); and there's no art for a party frame without its portrait ring.
local _, ns = ...

local ipairs, setmetatable = ipairs, setmetatable

local L = ns.L

local module = ns.modules.UnitFrames:NewPart({
    key = "partyFrameText", name = L.PARTYFRAMETEXT_TITLE, description = L.PARTYFRAMES_DESC,
    section = L.PARTYFRAMETEXT_TITLE,
}, {
    partyFrameText = false,
    textSize = 100, -- percent of Blizzard's text on the bars; 100 leaves Blizzard's alone
})
module.added = "1.10.0"

local MAX_PARTY = 4
local BARS = { "HealthBarContainer", "ManaBar" }
local TEXTS = { "CenterText", "LeftText", "RightText" }

-- Font string -> its scale before we first changed it, so turning off puts back exactly that.
local original = setmetatable({}, { __mode = "k" })

function module:IsAvailable()
    return _G.PartyFrame ~= nil
end

-- The bar text only shows all the time with the game's Status Text setting on; without it, only
-- under the mouse.
module.notice = {
    ns.CVars.OffNotice(module, "statusText", L.PARTYFRAMES_STATUS_TEXT_OFF, L.PARTYFRAMES_STATUS_TEXT_OFF_DESC),
    { text = L.PARTYFRAMES_NOTICE, description = L.PARTYFRAMES_NOTICE_DESC },
}

module:AddOptions({
    ns.Frames.ScaleOption("textSize", { name = L.PARTYFRAMES_TEXT_SIZE, description = L.PARTYFRAMES_TEXT_SIZE_DESC }),
})

-- Sets one string's scale: ours while the module is on and the size isn't 100, else what it was.
local function scaleText(text, scale)
    if not (text and text.SetTextScale and text.GetTextScale) then
        return
    end
    if scale then
        if original[text] == nil then
            original[text] = text:GetTextScale()
        end
        text:SetTextScale(original[text] * scale)
    elseif original[text] ~= nil then
        text:SetTextScale(original[text])
        original[text] = nil
    end
end

-- The six texts of one member frame, at `scale` or back as they were.
local function scaleMember(member, scale)
    for _, barKey in ipairs(BARS) do
        local bar = member[barKey]
        if bar then
            for _, textKey in ipairs(TEXTS) do
                scaleText(bar[textKey], scale)
            end
        end
    end
end

-- The scale the Text Size set gives, or nil for Blizzard's own.
local function wantedScale(on)
    local size = module.db.textSize
    return on and size ~= 100 and size / 100 or nil
end

-- Every member frame Blizzard has made so far. They come from a pool on the party frame's first
-- show, and the same four are used again after that.
local function apply()
    local party = _G.PartyFrame
    if not party then
        return
    end
    local scale = wantedScale(module.enabled)
    for i = 1, MAX_PARTY do
        local member = party["MemberFrame" .. i]
        if member then
            scaleMember(member, scale)
        end
    end
end

-- The module's page: the sample party members' bar text at the size set. It shows as Blizzard's
-- does, always with Status Text on and else under the mouse.
module.preview = {
    stage = "unitframes",
    situations = {},
    paint = function(stage, on)
        for _, member in ipairs(stage.party) do
            scaleMember(member, wantedScale(on))
        end
    end,
}

local function applySoon()
    ns.AfterCombat(apply)
end

function module:OnEnable()
    -- The member frames are made the first time the party frame shows.
    self:HookScript(_G.PartyFrame, "OnShow", applySoon)
    applySoon()
end

function module:OnOptionChanged()
    applySoon()
end

-- module.enabled is already false, so this puts Blizzard's scale back.
function module:OnDisable()
    applySoon()
end
