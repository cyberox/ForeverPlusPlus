-- Hit Cap: the caps read from the game's own tooltip text in any language we ship, the seed
-- behind it, which hit a character goes by, and the gap to the cap.
local T = ...
local ns, eq, same = T.ns, T.eq, T.same

T.load("Data/HitCaps")
T.load("Lib/HitCap")
local H = ns.HitCap

-- The client's text for build 71139 (wago.tools GlobalStrings), as Lua globals hold it.
local ROGUE = "\n|cffBCBCBCTo never miss|r |cFFFF5A5ARaid Bosses|r|cffBCBCBC:\n  8.00%% Melee/Ranged\n"
    .. "17.00%% Spells\n27.00%% Dual Wielding\n\nTo never miss|r |cFF52E31ELvl %d Targets/Players|r"
    .. "|cffBCBCBC:\n  5.00%% Melee/Ranged\n  4.00%% Spells\n24.00%% Dual Wielding|r"
local DEFAULT = "\n|cffBCBCBCTo never miss|r |cFFFF5A5ARaid Bosses|r|cffBCBCBC:\n  8.00%% Melee\n"
    .. "17.00%% Spells\n\nTo never miss|r |cFF52E31ELvl %d Targets/Players|r|cffBCBCBC:\n  5.00%% Melee\n"
    .. "  4.00%% Spells|r"
-- deDE writes a decimal comma; koKR puts the number after its label.
local GERMAN = "\n|cffBCBCBCNie verfehlen|r |cFFFF5A5ASchlachtzugbosse|r|cffBCBCBC:\n  8,00%% Nahkampf\n"
    .. "17,00%% Zauber\n\nNie verfehlen|r |cFF52E31EStufe-%d-Ziele/Spielercharaktere|r|cffBCBCBC:\n"
    .. "  5,00%% Nahkampf\n  4,00%% Zauber|r"
local KOREAN = "\n|cffBCBCBC|cFFFF5A5A\234\179\181|r|cffBCBCBC:\nA 8.00%%\nB 17.00%%\nC 27.00%%\n\n|r"
    .. "|cFF52E31E%d|r|cffBCBCBC:\nA 5.00%%\nB 4.00%%\nC 24.00%%|r"

same(H.Parse(ROGUE), {
    boss = { melee = 8, ranged = 8, spell = 17, dual = 27 },
    level = { melee = 5, ranged = 5, spell = 4, dual = 24 },
}, "hitcap: a Rogue's text, with dual wielding")
same(H.Parse(DEFAULT), {
    boss = { melee = 8, ranged = 8, spell = 17 },
    level = { melee = 5, ranged = 5, spell = 4 },
}, "hitcap: the default text, without")
same(H.Parse(GERMAN), H.Parse(DEFAULT), "hitcap: a decimal comma")
same(H.Parse(KOREAN), H.Parse(ROGUE), "hitcap: numbers after their labels")
eq(H.Parse("To never miss: 8%% Melee"), nil, "hitcap: a text of another shape isn't read")
eq(H.Parse(nil), nil, "hitcap: no text")

-- Caps: the class's text, else the default's, and the seed for whatever neither gives.
CR_DEFAULT_HIT_CAP_TOOLTIP = (DEFAULT:gsub("17%.00", "16.00"))
CR_ROGUE_HIT_CAP_TOOLTIP = (ROGUE:gsub("27%.00", "26.00"))
local caps, read = H.Caps("ROGUE")
eq(read, true, "caps: read from the game")
eq(caps.boss.dual, 26, "caps: the class's own text")
caps = H.Caps("MAGE")
eq(caps.boss.spell, 16, "caps: the default text for a class without one")
eq(caps.boss.dual, 27, "caps: its missing dual wielding from the seed")
CR_DEFAULT_HIT_CAP_TOOLTIP, CR_ROGUE_HIT_CAP_TOOLTIP = nil, nil
caps, read = H.Caps("MAGE")
eq(read, false, "caps: no text")
same(caps, ns.Data.HitCaps, "caps: the seed")

-- Kinds: by class, how it fights, its main talent tab, and dual wielding.
same(H.Kinds("HUNTER", "ranged", 1, true), { "ranged" }, "kinds: a Hunter goes by ranged")
same(H.Kinds("WARRIOR", "melee", 2, false), { "melee" }, "kinds: a Warrior with one weapon")
same(H.Kinds("ROGUE", "melee", 2, true), { "melee", "dual" }, "kinds: a Rogue dual wielding")
same(H.Kinds("MAGE", nil, 1, false), { "spell" }, "kinds: a caster")
same(H.Kinds("DRUID", "melee", 2, false), { "melee" }, "kinds: a Druid in Cat Form")
same(H.Kinds("DRUID", nil, 2, false), { "spell" }, "kinds: a Druid out of form")
same(H.Kinds("SHAMAN", "melee", 1, false), { "spell" }, "kinds: an Elemental Shaman")
same(H.Kinds("SHAMAN", "melee", 2, true), { "melee", "dual" }, "kinds: an Enhancement Shaman")
same(H.Kinds("SHAMAN", "melee", nil, false), { "melee" }, "kinds: a Shaman with no points")
same(H.Kinds("PALADIN", "melee", 1, false), { "melee" }, "kinds: a Paladin")

-- Gap, to the hundredth.
same({ H.Gap(6.5, 8) }, { "short", 1.5 }, "gap: short")
same({ H.Gap(8, 8) }, { "capped", 0 }, "gap: capped")
same({ H.Gap(7.999, 8) }, { "capped", 0 }, "gap: a rounding error is capped")
same({ H.Gap(9.25, 8) }, { "over", 1.25 }, "gap: over")
