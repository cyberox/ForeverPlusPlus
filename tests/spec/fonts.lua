-- Fonts: the Outline choices and Smooth Text turned into SetFont's flags, and a font string's own
-- flags kept to give back.
local T = ...
local ns, eq = T.ns, T.eq

GetLocale = function() return "enUS" end
T.load("Lib/Fonts")
local Fonts = ns.Fonts

-- Every choice's key is a flags string the client takes, and every one has a name.
local valid = { [""] = true, OUTLINE = true, THICKOUTLINE = true }
for _, choice in ipairs(Fonts.OUTLINES) do
    eq(valid[choice[1]], true, "fonts: outline key " .. choice[1] .. " is a flag")
    eq(type(choice[2]), "string", "fonts: outline " .. choice[1] .. " has a name")
    eq(Fonts.Flags("", choice[1], false), choice[1], "fonts: choice " .. choice[1] .. " is its own flags")
end

-- The Quest Tracker's saved values from before the list was shared keep their meaning.
eq(Fonts.Flags("OUTLINE", "default", false), "OUTLINE", "fonts: default keeps the text's own")
eq(Fonts.Flags("OUTLINE", "", false), "", "fonts: none takes the outline off")
eq(Fonts.Flags("", "OUTLINE", false), "OUTLINE", "fonts: thin")
eq(Fonts.Flags("OUTLINE", "THICKOUTLINE", false), "THICKOUTLINE", "fonts: thick replaces thin")
eq(Fonts.Flags("THICK", "OUTLINE", false), "OUTLINE", "fonts: the old THICK spelling is replaced too")

-- Smooth Text adds SLUG once, and off leaves the text's own SLUG alone.
eq(Fonts.Flags("", "OUTLINE", true), "OUTLINE, SLUG", "fonts: smooth with an outline")
eq(Fonts.Flags("", "", true), "SLUG", "fonts: smooth with none")
eq(Fonts.Flags("OUTLINE, SLUG", "default", true), "OUTLINE, SLUG", "fonts: SLUG isn't doubled")
eq(Fonts.Flags("OUTLINE, SLUG", "THICKOUTLINE", false), "SLUG, THICKOUTLINE", "fonts: smooth off keeps Blizzard's SLUG")
eq(Fonts.Flags("MONOCHROME, OUTLINE", "", false), "MONOCHROME", "fonts: other flags stay")
eq(Fonts.Flags(nil, nil, false), "", "fonts: no flags at all")
eq(Fonts.Flags("outline", "default", false), "OUTLINE", "fonts: flags read back in any case")

-- The dropdown: Default first only when asked, and a module can leave out what it can't draw.
local choices = Fonts.OutlineChoices(true)
eq(choices[1][1], Fonts.KEEP, "fonts: Default first")
eq(#choices, #Fonts.OUTLINES + 1, "fonts: every outline after it")
choices = Fonts.OutlineChoices(false, function(key) return key ~= "THICKOUTLINE" end)
eq(#choices, #Fonts.OUTLINES - 1, "fonts: a filter leaves one out")
eq(choices[1][1], "", "fonts: no Default unless asked")
local option = Fonts.OutlineOption("outline", "S", { added = "9.9.9" })
eq(option.key .. option.section .. option.added, "outlineS9.9.9", "fonts: the option takes its extras")
eq(Fonts.SmoothOption("smooth").key, "smooth", "fonts: the Smooth Text option")

-- Set keeps the flags a font string had first, and Restore gives them back.
local region = { file = "F", size = 12, flags = "OUTLINE" }
function region:GetFont() return self.file, self.size, self.flags end
function region:SetFont(file, size, flags) self.file, self.size, self.flags = file, size, flags end
Fonts.Set(region, nil, 14, "", true)
eq(region.flags .. region.size, "SLUG14", "fonts: set the outline and size")
Fonts.Set(region, nil, nil, "THICKOUTLINE", false)
eq(region.flags, "THICKOUTLINE", "fonts: from the first flags, not the last set")
eq(Fonts.BaseFlags(region), "OUTLINE", "fonts: the first flags are kept")
Fonts.Restore(region)
eq(region.flags .. region.size, "OUTLINE14", "fonts: restore keeps the size and gives the flags back")
eq(Fonts.BaseFlags(region), nil, "fonts: restore forgets them")
