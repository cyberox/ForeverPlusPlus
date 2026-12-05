-- The hit that never misses, in percent, for Lib/HitCap.lua. The game says it itself: the
-- character window's Hit Chance tooltip ends with CR_<CLASS>_HIT_CAP_TOOLTIP (or
-- CR_DEFAULT_HIT_CAP_TOOLTIP), and Lib/HitCap.lua reads the numbers from that text first. This
-- is what it says for build 1.60.1.71139 (wago.tools GlobalStrings, every language we ship, read
-- 2026-12-05; ForeverLevelingBiS's Hit.lua read the same numbers in game on build 70959), for
-- when the text can't be read. `boss` is a raid boss, `level` a target of the player's level;
-- `dual` is a dual wielder's auto attacks, which the Warrior's, Rogue's, and Hunter's text
-- lists (the others' only melee and spells), and ranged is melee's ("Melee/Ranged").
local _, ns = ...

ns.Data = ns.Data or {}

ns.Data.HitCaps = {
    boss = { melee = 8, ranged = 8, spell = 17, dual = 27 },
    level = { melee = 5, ranged = 5, spell = 4, dual = 24 },
}
