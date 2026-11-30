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
eq(Fonts.Flags("OUTLINE, SLUG", "", false), "SLUG", "fonts: smooth off keeps Blizzard's SLUG")

-- Slug text draws a thick outline no thicker than thin (docs/forever-api.md), so it gets thin.
eq(Fonts.Flags("", "THICKOUTLINE", true), "OUTLINE, SLUG", "fonts: thick in smooth text is thin")
eq(Fonts.Flags("", "THICKOUTLINE", Fonts.ON), "OUTLINE, SLUG", "fonts: and with On")
eq(Fonts.Flags("", "THICKOUTLINE", Fonts.OFF), "THICKOUTLINE", "fonts: smooth off keeps thick")
eq(Fonts.Flags("OUTLINE, SLUG", "THICKOUTLINE", false), "SLUG, OUTLINE", "fonts: thick in Blizzard's own SLUG is thin")
eq(Fonts.Flags("THICK", "default", true), "OUTLINE, SLUG", "fonts: a text's own thick goes thin with smooth")
eq(Fonts.Flags("MONOCHROME, THICKOUTLINE", "default", true), "MONOCHROME, OUTLINE, SLUG", "fonts: other flags stay in place")
eq(Fonts.ThickDrawsThin("THICKOUTLINE", Fonts.ON), true, "fonts: thick with smooth draws thin")
eq(Fonts.ThickDrawsThin("THICKOUTLINE", Fonts.OFF), false, "fonts: not without smooth")
eq(Fonts.ThickDrawsThin("OUTLINE", true), false, "fonts: thin is thin anyway")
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
local option = Fonts.OutlineOption("outline", { section = "S", added = "9.9.9" })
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

-- Global: each text's own look until Text Style gives values, then theirs.
eq(Fonts.Outline(Fonts.GLOBAL), Fonts.KEEP, "fonts: Global with no Text Style is the text's own outline")
eq(Fonts.Smooth(Fonts.GLOBAL), false, "fonts: and no Smooth Text")
eq(Fonts.Face(Fonts.GLOBAL), nil, "fonts: and its own face")
eq(Fonts.Changes(Fonts.GLOBAL, Fonts.GLOBAL, Fonts.GLOBAL), false, "fonts: so Global changes nothing")
eq(Fonts.Flags("OUTLINE", Fonts.GLOBAL, Fonts.GLOBAL), "OUTLINE", "fonts: Global flags are the text's own")
local global
Fonts.SetGlobal(function() return global end)
global = { font = "Fonts\\MORPHEUS.TTF", outline = "THICKOUTLINE", smooth = true }
eq(Fonts.Outline(Fonts.GLOBAL), "THICKOUTLINE", "fonts: Global reads Text Style's outline")
eq(Fonts.Smooth(Fonts.GLOBAL), true, "fonts: and its Smooth Text")
eq(Fonts.Face(Fonts.GLOBAL), "Fonts\\MORPHEUS.TTF", "fonts: and its font")
eq(Fonts.Flags("OUTLINE", Fonts.GLOBAL, Fonts.GLOBAL), "OUTLINE, SLUG", "fonts: Global flags are Text Style's, thick thin in Slug")
eq(Fonts.Flags("OUTLINE", Fonts.GLOBAL, Fonts.OFF), "THICKOUTLINE", "fonts: Text Style's thick without smooth")
eq(Fonts.ThickDrawsThin(Fonts.GLOBAL, Fonts.GLOBAL), true, "fonts: Global's thick with Global's smooth draws thin")
eq(Fonts.ThickDrawsThin(Fonts.GLOBAL, Fonts.OFF), false, "fonts: a module's own Off keeps Global's thick")
local conflict = Fonts.OutlineOption("itemLevelOutline").conflicts[1]
eq(conflict.key, "itemLevelSmooth", "fonts: the Outline option's row names its Smooth Text beside it")
eq(conflict.when({ itemLevelOutline = "THICKOUTLINE", itemLevelSmooth = Fonts.GLOBAL }), true,
    "fonts: the row shows for thick with Global's smooth")
eq(Fonts.OutlineOption("outline").conflicts[1].key, "smooth", "fonts: outline pairs with smooth")
eq(Fonts.Flags("OUTLINE", "", Fonts.OFF), "", "fonts: a module's own choice beats Global")
eq(Fonts.Outline(Fonts.KEEP), Fonts.KEEP, "fonts: Default keeps the text's own even with Text Style")
eq(Fonts.Face(Fonts.KEEP), nil, "fonts: and the Default face too")
eq(Fonts.Smooth(Fonts.ON), true, "fonts: On")
eq(Fonts.Smooth(true), true, "fonts: a saved true still reads as on")
eq(Fonts.Smooth(nil), false, "fonts: nil is off, not Global")
eq(Fonts.Outline(nil), Fonts.KEEP, "fonts: a nil outline is the text's own")

-- One alphabet per font file: Text Style's font is left out where the game needs its fallbacks.
GetLocale = function() return "koKR" end
T.load("Lib/Fonts")
ns.Fonts.SetGlobal(function() return global end)
eq(ns.Fonts.Face(Fonts.GLOBAL), nil, "fonts: no Global font on a koKR client")
eq(ns.Fonts.Outline(Fonts.GLOBAL), "THICKOUTLINE", "fonts: but its outline")
GetLocale = function() return "enUS" end
T.load("Lib/Fonts")
Fonts = ns.Fonts
Fonts.SetGlobal(function() return global end)

-- Apply sets Global's face and gives the text's own face back with Restore.
local apply = { file = "Own", size = 12, flags = "" }
apply.GetFont, apply.SetFont = region.GetFont, region.SetFont
Fonts.Apply(apply, 14, nil, Fonts.GLOBAL, Fonts.GLOBAL)
eq(apply.file .. apply.size .. apply.flags, "Fonts\\MORPHEUS.TTF14OUTLINE, SLUG", "fonts: apply follows Global")
global = nil
Fonts.Apply(apply, nil, nil, Fonts.GLOBAL, Fonts.GLOBAL)
eq(apply.file .. apply.flags, "Own", "fonts: and back to the text's own face when Text Style is off")
global = { font = "Fonts\\ARIALN.TTF", outline = "", smooth = false }
Fonts.Apply(apply, nil, Fonts.KEEP, "OUTLINE", Fonts.ON)
eq(apply.file .. apply.flags, "OwnOUTLINE, SLUG", "fonts: a module's own Default face and choices beat Global")
Fonts.Restore(apply)
eq(apply.file .. apply.flags, "Own", "fonts: restore gives the face and flags back")

-- The options: Global first, and Smooth Text a dropdown.
eq(Fonts.OutlineOption("o").choices[1][1], Fonts.GLOBAL, "fonts: Outline offers Global first")
eq(Fonts.OutlineOption("o").choices[2][1], Fonts.KEEP, "fonts: then Default")
local smooth = Fonts.SmoothOption("s").choices
eq(smooth[1][1] .. smooth[2][1] .. smooth[3][1], "globalonoff", "fonts: Smooth Text is Global, On, Off")

-- The pair as one group: shared fields on both, a field of one's own on that one only.
local pair = Fonts.TextOptions(nil, { section = "S", requires = "on", smooth = { added = "2.0.0" } })
eq(pair[1].key .. pair[2].key, "outlinesmooth", "fonts: the plain pair's keys")
eq(pair[1].section .. pair[2].section .. pair[1].requires .. pair[2].requires, "SSonon",
    "fonts: shared fields go on both")
eq(tostring(pair[1].added) .. pair[2].added, "nil2.0.0", "fonts: smooth's own field on Smooth Text only")
eq(pair[1].smooth, nil, "fonts: the per-option tables aren't copied as fields")
eq(pair[1].conflicts[1].key, "smooth", "fonts: Outline's Thick row names its Smooth Text")
pair = Fonts.TextOptions("health")
eq(pair[1].key .. " " .. pair[2].key, "healthOutline healthSmooth", "fonts: a prefix names both")
eq(pair[1].conflicts[1].key, "healthSmooth", "fonts: and the row follows it")

-- A module that follows Global hears of a change only while it's on.
local heard = 0
local on, off = { enabled = true }, { enabled = false }
Fonts.Follow(on, function(m) heard = heard + (m == on and 1 or 100) end)
Fonts.Follow(off, function() heard = heard + 100 end)
Fonts.GlobalChanged()
eq(heard, 1, "fonts: a change reaches each module that's on")
