-- Hide and Fade's Hide Zone Text (a module of its own, HideZoneText, up to 1.10.0): the names that
-- fade in at the top middle of the screen on entering a zone or a place in it, and the line under
-- them saying whose territory it is, out of sight. The zone's name is still on the minimap.
--
-- Blizzard's two frames (ZoneTextFrame, SubZoneTextFrame; Blizzard_FrameXML/Mainline/ZoneText.lua,
-- build 70938) fade by setting their own alpha every frame, so that isn't ours to set, and they
-- read each other's IsShown to pick what to say, so hiding one changes the other. The words
-- themselves are four font strings whose alpha nothing else sets: those are faded, and Blizzard's
-- frames go on as before, showing nothing.
local _, ns = ...

local ipairs, pairs = ipairs, pairs

local L = ns.L

local module = ns.modules.HideAndFade:NewPart({
    key = "zoneText", name = L.HIDEZONETEXT_TITLE, description = L.HIDEZONETEXT_DESC,
    section = L.HIDEZONETEXT_TITLE, added = "1.8.0",
}, {
    zoneText = false,
    textZone = true,
    textSubzone = true,
    textPvp = true,
})

module:AddOptions({
    { key = "textZone", name = L.HIDEZONETEXT_ZONE, description = L.HIDEZONETEXT_ZONE_DESC },
    { key = "textSubzone", name = L.HIDEZONETEXT_SUBZONE, description = L.HIDEZONETEXT_SUBZONE_DESC },
    { key = "textPvp", name = L.HIDEZONETEXT_PVP, description = L.HIDEZONETEXT_PVP_DESC },
})

-- Each option's font strings, by their global names.
local PARTS = {
    textZone = { "ZoneTextString" },
    textSubzone = { "SubZoneTextString" },
    textPvp = { "PVPInfoTextString", "PVPArenaTextString" },
}

-- Whether the words of an option's key are hidden. The real ones and Hide and Fade's sketch go by
-- this.
local function hides(key)
    return module.db[key] and true or false
end

-- The zone text's lines on Hide and Fade's sketch of the screen.
module.module.internal.sketch.zoneText = function(stage, on)
    for key in pairs(PARTS) do
        local line = stage.zoneLines[key]
        if on and line and hides(key) then
            line:SetAlpha(0)
        end
    end
end

local function apply()
    for key, names in pairs(PARTS) do
        local hide = module.enabled and hides(key)
        for _, name in ipairs(names) do
            local text = _G[name]
            if text and text.SetAlpha then
                text:SetAlpha(hide and 0 or 1)
            end
        end
    end
end

module.OnEnable = apply
module.OnDisable = apply
module.OnOptionChanged = apply
