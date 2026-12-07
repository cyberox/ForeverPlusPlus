-- Hand-kept lists of items a module acts on. Each module makes its list a ns.GameData set, so
-- Self Test checks the client still has the items and play can teach more; a fix to a list is
-- made here. A list the client's tables can give is generated instead (Lib/Generated/).
local _, ns = ...

ns.Data = ns.Data or {}

-- Auto Open Containers: containers left for the player to open, unless Open Special Containers
-- is on. What's inside is rolled on or traded in a raid, is a holiday gift, or is a quest's or a
-- recipe's one chance. From Open Sesame's default ignore list for Forever (Data/Camelot/
-- Default-Ignore-Items-Camelot.lua, MIT, hand-picked by its maintainer, read 2026-11-11).
ns.Data.autoOpenKept = {
    [17962] = true, -- Blue Sack of Gems (world bosses, Nefarian)
    [17963] = true, -- Green Sack of Gems
    [17964] = true, -- Gray Sack of Gems
    [17965] = true, -- Yellow Sack of Gems
    [17969] = true, -- Red Sack of Gems
    [13874] = true, -- Heavy Crate (Gahz'ranka)
    [11937] = true, -- Fat Sack of Coins (Fire Opal Necklace)
    [6352] = true, -- Waterlogged Crate (Hammer of the Vesper)
    [8049] = true, -- Gnarlpine Necklace (Tallonkai's Jewel)
    [9276] = true, -- Pirate's Footlocker (Ship Schedule, map fragments)
    [21150] = true, -- Iron Bound Trunk (Weather-Beaten Journal)
    [21228] = true, -- Mithril Bound Trunk (Weather-Beaten Journal)
    [20708] = true, -- Tightly Sealed Trunk (Weather-Beaten Journal)
    [21113] = true, -- Watertight Trunk (Weather-Beaten Journal)
    [20767] = true, -- Scum Covered Bag (Plans: Wicked Mithril Blade)
    [21979] = true, -- Gift of Adoration: Darnassus (Love is in the Air)
    [21980] = true, -- Gift of Adoration: Ironforge
    [22164] = true, -- Gift of Adoration: Orgrimmar
    [21981] = true, -- Gift of Adoration: Stormwind
    [22165] = true, -- Gift of Adoration: Thunder Bluff
    [22166] = true, -- Gift of Adoration: Undercity
    [22155] = true, -- Pledge of Adoration: Darnassus
    [22154] = true, -- Pledge of Adoration: Ironforge
    [22156] = true, -- Pledge of Adoration: Orgrimmar
    [21975] = true, -- Pledge of Adoration: Stormwind
    [22158] = true, -- Pledge of Adoration: Thunder Bluff
    [22157] = true, -- Pledge of Adoration: Undercity
}

-- Character Window's enchant marks: the items a permanent enchant can go on, by item type
-- (INVTYPE_*), and weapons by subclass ("weapon:" .. Enum.ItemWeaponSubclass), so a fishing pole,
-- a wand, or a thrown weapon isn't marked. Read from the spells with a SpellEffect of Effect 53
-- (enchant item, permanent) and their SpellEquippedItems rows, build 1.60.1.71139: Enchanting,
-- the Arcanums and Librams, the shoulder inscriptions, armor kits, spurs, shield spikes, weapon
-- chains, and Engineering's scopes. Forever adds Enchanting's necklace and off-hand enchants.
-- Rings, trinkets, shirts, and tabards take none. Belts take only Engineering's tinkers, so a
-- belt without one isn't marked; false keeps play from teaching otherwise.
ns.Data.enchantable = {
    INVTYPE_HEAD = true,
    INVTYPE_NECK = true,
    INVTYPE_SHOULDER = true,
    INVTYPE_CLOAK = true,
    INVTYPE_CHEST = true,
    INVTYPE_ROBE = true,
    INVTYPE_WRIST = true,
    INVTYPE_HAND = true,
    INVTYPE_WAIST = false,
    INVTYPE_LEGS = true,
    INVTYPE_FEET = true,
    INVTYPE_SHIELD = true,
    INVTYPE_HOLDABLE = true,
    ["weapon:0"] = true, -- one-handed axes
    ["weapon:1"] = true, -- two-handed axes
    ["weapon:2"] = true, -- bows (scopes)
    ["weapon:3"] = true, -- guns (scopes)
    ["weapon:4"] = true, -- one-handed maces
    ["weapon:5"] = true, -- two-handed maces
    ["weapon:6"] = true, -- polearms
    ["weapon:7"] = true, -- one-handed swords
    ["weapon:8"] = true, -- two-handed swords
    ["weapon:10"] = true, -- staves
    ["weapon:13"] = true, -- fist weapons
    ["weapon:14"] = true, -- miscellaneous
    ["weapon:15"] = true, -- daggers
    ["weapon:17"] = true, -- spears
    ["weapon:18"] = true, -- crossbows (scopes)
}

-- Mount Speed Gear: what makes a mount faster, and goes on when the player mounts up. Trinkets by
-- item ID. Enchants by SpellItemEnchantment ID, to the inventory type that carries them: the ID is
-- the EffectMiscValue of the enchanting spell's Enchant Item effect (SpellEffect, build
-- 1.60.1.71139). Carrot on a Stick is in that build's Item table (a trinket) but not ItemSparse.
ns.Data.mountSpeedTrinkets = {
    [11122] = true, -- Carrot on a Stick (Equip: mount speed +3%)
}
ns.Data.mountSpeedEnchants = {
    [930] = "INVTYPE_HAND", -- Enchant Gloves - Riding Skill (spell 13947)
    [464] = "INVTYPE_FEET", -- Mithril Spurs (item 7969, spell 9783)
}

-- Smart Macros' Sleeping Bag: the items whose use unrolls a sleeping bag to rest in for an
-- experience bonus. Cozy Sleeping Bag (use spell Unroll Bag, 429961, which gives Well-Rested,
-- 429959, stacking to 3) is in build 1.60.1.71139's ItemSparse and ItemXItemEffect tables
-- (wago.tools, read 2026-12-07). It came with Season of Discovery; whether Forever players can get
-- it is Unverified (a tester says they can).
ns.Data.sleepingBags = {
    [211527] = true, -- Cozy Sleeping Bag
}

-- Auto Restock and Low Reagents Warning (through Lib/Reagents.lua): the reagents each class's
-- spells use up, by class token and item ID, each with the spells that use it. From the client's
-- SpellReagents rows for the class spells in Lib/Generated/ClassSpells.lua, and ItemSparse for the
-- names and stacks (wago.tools, build 1.60.1.71139, read 2026-12-06).
--   (the list) the spells that use it: knowing any of them makes it a reagent this character needs.
--   outranked: the higher ranks of the same spell, which take another reagent: once one of them is
--     known this one isn't needed any more (Rebirth's seeds, Gift of the Wild, Prayer of
--     Fortitude's candles).
--   sold = false: no vendor sells it (its BuyPrice is 0), so Auto Restock leaves it and only the
--     warning counts it.
-- Left out: a Rogue's poisons and the spell that makes Blinding Powder, crafted from reagents as
-- a profession's recipes are, and the oils and arrows that use a reagent here but are crafts.
ns.Data.classReagents = {
    DRUID = {
        [17034] = { 20484, outranked = { 20739, 20742, 20747, 20748 } }, -- Maple Seed: Rebirth 1
        [17035] = { 20739, outranked = { 20742, 20747, 20748 } }, -- Stranglethorn Seed: Rebirth 2
        [17036] = { 20742, outranked = { 20747, 20748 } }, -- Ashwood Seed: Rebirth 3
        [17037] = { 20747, outranked = { 20748 } }, -- Hornbeam Seed: Rebirth 4
        [17038] = { 20748 }, -- Ironwood Seed: Rebirth 5
        [17021] = { 21849, outranked = { 21850 } }, -- Wild Berries: Gift of the Wild 1
        [17026] = { 21850 }, -- Wild Thornroot: Gift of the Wild 2
    },
    MAGE = {
        -- Light Feather: Slow Fall, and Study (Comprehension's research, new in Forever)
        [17056] = { 130, 1302508 },
        -- Rune of Teleportation: the Teleports, Dalaran's too
        [17031] = { 3561, 3562, 3563, 3565, 3566, 3567, 1297659 },
        [17032] = { 10059, 11416, 11417, 11418, 11419, 11420 }, -- Rune of Portals: the Portals
        [17020] = { 23028 }, -- Arcane Powder: Arcane Brilliance
    },
    PALADIN = {
        [17033] = { 19752 }, -- Symbol of Divinity: Divine Intervention
        -- Symbol of Kings: the Greater Blessings (Might and Wisdom have two ranks), sold 20 at a time
        [21177] = { 25782, 25916, 25894, 25918, 25898 },
    },
    PRIEST = {
        [17056] = { 1706 }, -- Light Feather: Levitate
        [17028] = { 21562, outranked = { 21564 } }, -- Holy Candle: Prayer of Fortitude 1
        -- Sacred Candle: Prayer of Fortitude 2, Prayer of Spirit, Prayer of Shadow Protection
        [17029] = { 21564, 27681, 27683 },
    },
    ROGUE = {
        [5140] = { 1856, 1857 }, -- Flash Powder: Vanish
        [5530] = { 2094 }, -- Blinding Powder: Blind
    },
    SHAMAN = {
        [17057] = { 131 }, -- Shiny Fish Scales: Water Breathing
        [17058] = { 546 }, -- Fish Oil: Water Walking
        [17030] = { 20608, 21169 }, -- Ankh: Reincarnation (the passive and its cast)
    },
    WARLOCK = {
        -- Soul Shard: the summons but the Imp's, the stones, Shadowburn, Soul Fire, Subjugate
        -- Demon, and the rituals of summoning. Made by Drain Soul, sold by no vendor.
        [6265] = {
            697, 712, 713, 691, 6201, 6202, 5699, 11729, 11730, 693, 20752, 20755, 20756, 20757,
            6366, 17951, 17952, 17953, 2362, 17727, 17728, 18867, 18868, 18869, 18870, 18871, 6353,
            17924, 1098, 11725, 11726, 698, 437169,
            sold = false,
        },
        [5565] = { 1122 }, -- Infernal Stone: Inferno
        [16583] = { 18540 }, -- Demonic Figurine: Ritual of Doom
    },
}
