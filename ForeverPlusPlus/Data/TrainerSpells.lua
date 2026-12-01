-- Trainer Spells: what the game's tables get wrong about the spells a class trainer sells, by class
-- token. Lib/Generated/ClassSpells.lua lists every spell on a class's skill lines; this says which
-- of those no trainer sells, which a quest teaches instead, and the few a trainer sells from
-- another skill line.
--
-- How the lists were made (build 1.60.1.71139, 2026-12-01): the generated list for each class was
-- compared with What's Training 11.4.11's Forever trainer lists (Classes/Camelot/, MIT, read only
-- as a check; their lists come from Forever's trainer windows). A spell of ours they don't list was
-- looked up in the client's tables (SpellName, Spell's rank and description, SkillLineAbility) and
-- put under one reason:
--   book: a rank a book or a drop teaches (Ahn'Qiraj's and Molten Core's tomes, Classic's last ranks)
--   effect: a spell another one casts (a trap's fire, a shield's proc, a form's passive aura)
--   rune: a rune's spell (Engraving)
--   form: comes with a Druid form's quest, never sold alone
--   not sold: no trainer has it, and none of the above says why
-- A spell left out that a trainer turns out to sell is put back by Lib/TrainerSpells.lua the first
-- time a trainer window lists it.
--   notSold: spell ID -> true, left out
--   quest: spell ID -> true, taught by a quest: listed with "Quest" for its cost
--   extra: { spell ID, level } a class trainer sells from a weapon, armor, or Defense line, or a
--     class quest teaches from a line of its own (marked in quest too)
-- A Paladin's mount quests and Sense Undead aren't extras: their SkillLineAbility rows give them to
-- some races only (Summon Warhorse's mask has a third race beside What's Training's Human and
-- Dwarf; Sense Undead's has no level), so which Paladins get them here is unclear.
--   level: spell ID -> the level a trainer sells it at, where the tables say otherwise
--   follows: spell ID -> the spell it replaces under another name
local _, ns = ...

ns.Data = ns.Data or {}

ns.Data.TrainerSpells = {
    DRUID = {
        notSold = {
            [1079] = true, -- Rip rank 1: form (Cat Form)
            [1082] = true, -- Claw rank 1: form (Cat Form)
            [5215] = true, -- Prowl rank 1: form (Cat Form)
            [6807] = true, -- Maul rank 1: form (Bear Form)
            [6795] = true, -- Growl: form (Bear Form)
            [1178] = true, -- Bear Form (Passive): effect
            [21178] = true, -- Bear Form (Passive2): effect
            [9635] = true, -- Dire Bear Form (Passive): effect
            [3025] = true, -- Cat Form (Passive): effect
            [5421] = true, -- Aquatic Form (Passive): effect
            [3137] = true, -- Abolish Poison Effect: effect
            [21849] = true, -- Gift of the Wild rank 1: not sold
            [21850] = true, -- Gift of the Wild rank 2: not sold
            [25297] = true, -- Healing Touch rank 11: book
            [25298] = true, -- Starfire rank 7: book
            [25299] = true, -- Rejuvenation rank 11: book
            [31018] = true, -- Ferocious Bite rank 6: book
        },
        quest = {
            [5487] = true, -- Bear Form
            [768] = true, -- Cat Form
            [1066] = true, -- Aquatic Form
            [8946] = true, -- Cure Poison
            [18960] = true, -- Teleport: Moonglade
        },
        follows = {
            [9634] = 5487, -- Dire Bear Form replaces Bear Form
        },
    },
    HUNTER = {
        notSold = {
            [13481] = true, -- Tame Beast: effect (the cast's own)
            [13797] = true, -- Immolation Trap rank 1: effect (the trap's fire)
            [14298] = true, -- Immolation Trap rank 2: effect
            [14299] = true, -- Immolation Trap rank 3: effect
            [14300] = true, -- Immolation Trap rank 4: effect
            [14301] = true, -- Immolation Trap rank 5: effect
            [13812] = true, -- Explosive Trap rank 1: effect
            [14314] = true, -- Explosive Trap rank 2: effect
            [14315] = true, -- Explosive Trap rank 3: effect
            [19801] = true, -- Tranquilizing Shot: book (Molten Core)
            [25295] = true, -- Serpent Sting rank 9: book
            [25296] = true, -- Aspect of the Hawk rank 7: book
            [409580] = true, -- Heart of the Lion: rune
            [415423] = true, -- Aspect of the Viper: rune
            [3674] = true, -- Black Arrow rank 1: not sold
            [14296] = true, -- Black Arrow rank 2: not sold
            [24118] = true, -- Lacerate rank 1: not sold
            [24119] = true, -- Lacerate rank 2: not sold
            [24120] = true, -- Lacerate rank 3: not sold
            [1299332] = true, -- Lacerate rank 4: not sold
            [469145] = true, -- Aspect of the Falcon: not sold
            [1221404] = true, -- Enchanted Flare: not sold
        },
        quest = {
            [1515] = true, -- Tame Beast
            [883] = true, -- Call Pet
            [2641] = true, -- Dismiss Pet
            [6991] = true, -- Feed Pet
            [982] = true, -- Revive Pet
            [5149] = true, -- Beast Training
        },
        extra = {
            { 5149, 10 }, -- Beast Training: the Beast Training line (SpellLevels says 10)
            { 3127, 8 }, -- Parry
            { 674, 20 }, -- Dual Wield
            { 8737, 40 }, -- Mail
        },
    },
    MAGE = {
        notSold = {
            [12484] = true, -- Chilled: effect (Frost Armor's)
            [12536] = true, -- Clearcasting: effect
            [24530] = true, -- Felfire: effect
            [1302508] = true, -- Study: effect (Comprehension's own)
            [23028] = true, -- Arcane Brilliance: book
            [25304] = true, -- Frostbolt rank 11: book
            [25306] = true, -- Fireball rank 12: book
            [25345] = true, -- Arcane Missiles rank 8: book
            [28609] = true, -- Frost Ward rank 5: book
            [28612] = true, -- Conjure Food rank 7: book
            [28270] = true, -- Polymorph: Cow: book
            [28271] = true, -- Polymorph: Turtle: book
            [468766] = true, -- Conjure Water rank 8: not sold
            [1297659] = true, -- Teleport: Dalaran: not sold
        },
        quest = {
            [28272] = true, -- Polymorph: Pig
            [10140] = true, -- Conjure Water rank 7
        },
    },
    PALADIN = {
        notSold = {
            [21084] = true, -- Seal of Righteousness rank 1: every Paladin starts with it
            [25290] = true, -- Blessing of Wisdom rank 6: book
            [25291] = true, -- Blessing of Might rank 7: book
            [25292] = true, -- Holy Light rank 9: book
            [407632] = true, -- Hammer of the Righteous: rune
            [1310897] = true, -- Voice of Truth: not sold
        },
        quest = {
            [635] = true, -- Holy Light rank 1
            [7328] = true, -- Redemption rank 1
        },
        extra = {
            { 3127, 8 }, -- Parry
            { 750, 40 }, -- Plate Mail
        },
    },
    PRIEST = {
        notSold = {
            [2943] = true, -- Touch of Weakness rank 1: effect (the curse's hit)
            [19249] = true, -- Touch of Weakness rank 2: effect
            [19251] = true, -- Touch of Weakness rank 3: effect
            [19252] = true, -- Touch of Weakness rank 4: effect
            [19253] = true, -- Touch of Weakness rank 5: effect
            [19254] = true, -- Touch of Weakness rank 6: effect
            [28377] = true, -- Shadowguard rank 1: effect (the shield's hit)
            [28378] = true, -- Shadowguard rank 2: effect
            [28379] = true, -- Shadowguard rank 3: effect
            [28380] = true, -- Shadowguard rank 4: effect
            [28381] = true, -- Shadowguard rank 5: effect
            [28382] = true, -- Shadowguard rank 6: effect
            [23455] = true, -- Holy Nova rank 1: effect (the heal)
            [23458] = true, -- Holy Nova rank 2: effect
            [23459] = true, -- Holy Nova rank 3: effect
            [27803] = true, -- Holy Nova rank 4: effect
            [27804] = true, -- Holy Nova rank 5: effect
            [27805] = true, -- Holy Nova rank 6: effect
            [21562] = true, -- Prayer of Fortitude rank 1: book
            [21564] = true, -- Prayer of Fortitude rank 2: book
            [27683] = true, -- Prayer of Shadow Protection: book
            [25314] = true, -- Greater Heal rank 5: book
            [25315] = true, -- Renew rank 10: book
            [25316] = true, -- Prayer of Healing rank 5: book
            [401977] = true, -- Shadowfiend: rune
            [724] = true, -- Lightwell rank 1: not sold
            [27870] = true, -- Lightwell rank 2: not sold
            [27871] = true, -- Lightwell rank 3: not sold
            [7001] = true, -- Lightwell Renew rank 1: not sold
            [27873] = true, -- Lightwell Renew rank 2: not sold
            [27874] = true, -- Lightwell Renew rank 3: not sold
        },
        quest = {
            [13908] = true, -- Desperate Prayer rank 1
            [13896] = true, -- Feedback rank 1
            [10797] = true, -- Starshards rank 1
            [2651] = true, -- Elune's Grace
            [2652] = true, -- Touch of Weakness rank 1
            [9035] = true, -- Hex of Weakness rank 1
            [18137] = true, -- Shadowguard rank 1
            [1277370] = true, -- Divine Grace rank 1
            [1277331] = true, -- Chastise rank 1
            [1277324] = true, -- Dark Sacrifice rank 1
            [1277455] = true, -- Confounding Flash
            [1277462] = true, -- Contingency Plan rank 1
        },
    },
    ROGUE = {
        notSold = {
            [25300] = true, -- Backstab rank 9: book
            [25302] = true, -- Feint rank 5: book
            [31016] = true, -- Eviscerate rank 9: book
            [25347] = true, -- Deadly Poison V: book
            [438040] = true, -- Redirect: rune
            [439500] = true, -- Sebacious Poison: rune
            [439503] = true, -- Atrophic Poison: rune
            [439505] = true, -- Numbing Poison: rune
            [458822] = true, -- Occult Poison I: not sold
            [1214168] = true, -- Occult Poison II: not sold
        },
        quest = {
            [2842] = true, -- Poisons
        },
        extra = {
            { 3127, 12 }, -- Parry
            { 674, 10 }, -- Dual Wield
        },
        level = {
            [1804] = 16, -- Pick Lock: its SpellLevels row says 1
        },
    },
    SHAMAN = {
        notSold = {
            [26364] = true, -- Lightning Shield rank 1: effect (the shield's hit)
            [26365] = true, -- Lightning Shield rank 2: effect
            [26366] = true, -- Lightning Shield rank 3: effect
            [26367] = true, -- Lightning Shield rank 4: effect
            [26369] = true, -- Lightning Shield rank 5: effect
            [26370] = true, -- Lightning Shield rank 6: effect
            [26363] = true, -- Lightning Shield rank 7: effect
            [21169] = true, -- Reincarnation: effect (the rebirth)
            [25357] = true, -- Healing Wave rank 10: book
            [25359] = true, -- Grace of Air Totem rank 3: book
            [25361] = true, -- Strength of Earth Totem rank 5: book
            [29228] = true, -- Flame Shock rank 6: book
        },
        quest = {
            [8071] = true, -- Stoneskin Totem rank 1
            [3599] = true, -- Searing Totem rank 1
            [5394] = true, -- Healing Stream Totem rank 1
        },
        extra = {
            { 8737, 40 }, -- Mail
        },
    },
    WARLOCK = {
        notSold = {
            [18093] = true, -- Pyroclasm: effect
            [18662] = true, -- Bane of Doom Effect: effect
            [25307] = true, -- Shadow Bolt rank 10: book
            [25309] = true, -- Immolate rank 8: book
            [25311] = true, -- Corruption rank 7: book
            [28610] = true, -- Shadow Ward rank 4: book
            [437169] = true, -- Portal of Summoning: rune
        },
        quest = {
            [688] = true, -- Summon Imp
            [697] = true, -- Summon Voidwalker
            [712] = true, -- Summon Succubus
            [713] = true, -- Summon Incubus
            [691] = true, -- Summon Felhunter
            [1122] = true, -- Inferno
            [18540] = true, -- Ritual of Doom
            [5784] = true, -- Summon Felsteed
            [23161] = true, -- Summon Dreadsteed
        },
        extra = {
            { 5784, 40 }, -- Summon Felsteed: the Mounts line, every race (SpellLevels says 40)
            { 23161, 60 }, -- Summon Dreadsteed: the same (SpellLevels says 60)
        },
    },
    WARRIOR = {
        notSold = {
            [7376] = true, -- Defensive Stance Passive: effect
            [7381] = true, -- Berserker Stance Passive: effect
            [25286] = true, -- Heroic Strike rank 9: book
            [25288] = true, -- Revenge rank 6: book
            [25289] = true, -- Battle Shout rank 7: book
        },
        quest = {
            [71] = true, -- Defensive Stance
            [355] = true, -- Taunt
            [7386] = true, -- Sunder Armor rank 1
            [2458] = true, -- Berserker Stance
            [20252] = true, -- Intercept rank 1
        },
        extra = {
            { 3127, 6 }, -- Parry
            { 674, 20 }, -- Dual Wield
            { 750, 40 }, -- Plate Mail
        },
    },
}
