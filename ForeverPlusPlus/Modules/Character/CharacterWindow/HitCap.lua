-- Character Window's Hit Cap: on the character window's Hit Chance tooltip, how far the hit the
-- character goes by is from the cap against raid bosses (ns.HitCap): melee, and dual wielding while
-- the character does, ranged for a Hunter, or spells for a caster. Blizzard's tooltip already lists
-- the hit and every cap; this adds the gap under them, from the same numbers Blizzard's own
-- CharacterHitFrame_OnEnter is given (Camelot's PaperDollFrameStats.lua).
local _, ns = ...

local _G, ipairs, format, min = _G, ipairs, string.format, math.min
local UnitClass, UnitPowerType, IsDualWielding = UnitClass, UnitPowerType, IsDualWielding

local L = ns.L
local Colors = ns.Colors
local HitCap = ns.HitCap

local character = ns.modules.CharacterWindow
local module = character:NewPart({
    key = "hitCap", name = L.CHARACTERWINDOW_HITCAP, description = L.CHARACTERWINDOW_HITCAP_DESC,
    section = L.CHARACTERWINDOW_HITCAP,
}, {
    hitCap = false,
})
module.added = "2.0.0"
module.notice = { text = L.CHARACTERWINDOW_HITCAP_NOTICE, description = L.CHARACTERWINDOW_HITCAP_NOTICE_DESC }

local ADDON = "Blizzard_UIPanels_Game"
local HOOK = "CharacterHitFrame_OnEnter"

local LABELS = {
    melee = L.CHARACTERWINDOW_HITCAP_MELEE,
    dual = L.CHARACTERWINDOW_HITCAP_DUAL,
    ranged = L.CHARACTERWINDOW_HITCAP_RANGED,
    spell = L.CHARACTERWINDOW_HITCAP_SPELL,
}

local function percent(amount)
    return format("%.2f%%", amount)
end

-- The right side of a line: red and how much is missing, or green, with how much is over in gray.
local function stateText(state, amount)
    if state == "short" then
        return Colors.Text(_G.RED_FONT_COLOR, format(L.CHARACTERWINDOW_HITCAP_SHORT, percent(amount)))
    end
    local text = Colors.Text(_G.GREEN_FONT_COLOR, L.CHARACTERWINDOW_HITCAP_CAPPED)
    if state == "over" then
        text = text .. " " .. Colors.Text(_G.GRAY_FONT_COLOR, format(L.CHARACTERWINDOW_HITCAP_OVER, percent(amount)))
    end
    return text
end

-- The talent tab with the most points, or nil while none are spent.
local function mainTab()
    local best, total = ns.Talents.Dominant()
    return best and total > 0 and best.index or nil
end

-- After Blizzard's tooltip: a line for each hit the character goes by. Nothing for a value the
-- game hides (secret), so in combat it may add nothing.
local function addLines(_, meleeHit, rangedHit, spellHit, _, offhandHit)
    local _, class = UnitClass("player")
    if not ns.IsText(class) then
        return
    end
    local dualWielding = ns.IsTrue(IsDualWielding())
    local hits = { melee = meleeHit, dual = meleeHit, ranged = rangedHit, spell = spellHit }
    -- Both hands' auto attacks have to reach the cap; the off hand's hit can differ.
    if dualWielding and ns.IsNumber(meleeHit) and ns.IsNumber(offhandHit) then
        hits.dual = min(meleeHit, offhandHit)
    end
    local kinds = HitCap.Kinds(class, ns.Units.WeaponStyle(class, UnitPowerType("player")), mainTab(), dualWielding)
    local caps = HitCap.Caps(class).boss
    local tooltip = _G.GameTooltip
    local added = false
    for _, kind in ipairs(kinds) do
        local hit, cap = hits[kind], caps[kind]
        if ns.IsNumber(hit) and cap then
            if not added then
                tooltip:AddLine(" ")
                added = true
            end
            tooltip:AddDoubleLine(LABELS[kind], stateText(HitCap.Gap(hit, cap)), 1, 1, 1, 1, 1, 1)
        end
    end
    if added then
        tooltip:Show()
    end
end

local function hook()
    module:Hook(HOOK, addLines)
end

function module:OnEnable()
    if _G[HOOK] then
        hook()
    else
        ns.AddOns.WhenLoaded(ADDON, hook)
    end
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, hook)
end
