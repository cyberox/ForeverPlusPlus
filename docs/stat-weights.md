# Upgrade Arrows stat weights

The default weights Upgrade Arrows judges gear by, for all 27 talent trees and the Feral Bear profile, and where each number comes from. The code is `ForeverPlusPlus/Modules/Items/ItemMarks/UpgradeWeights.lua` (templates and per-tree nudges) and `ForeverPlusPlus/Lib/ItemStats.lua` (reading gear and the game's conversions). Reviewed 2026-10-22; one school's damage and Spell Piercing added 2026-12-07.

These are Forever++'s own numbers, worked out from Classic 1.x mechanics and Forever's own conversions. No other addon's weight table was used. Only the defaults change: weights a player set or imported are saved apart and stay as they are.

## What a weight means

- A weight is what one point of a stat is worth, or 1% of a chance stat (hit, crit, haste, expertise, dodge, parry, block). An item's score is its stats times the weights, added up.
- The scale, so numbers compare across stats:
  - Melee and Hunters: 1 attack power is 0.5, so 1 Strength is 1.0 for a class that gets 2 attack power from it.
  - Casters: 1 spell damage is 1.0. Healers: 1 healing is 1.0. Tanks: 1 Stamina is 1.0.
- Strength, Agility, Stamina, and Intellect aren't set by hand for your own class. They're worked out from what the game says one point gives your character (attack power, crit, dodge, armor, shield block value, health, spell crit, mana) times those stats' weights, and change as you level. The tables below show them at Classic level 60 rates.
- Two stats on gear count toward two weights each, since each gives both: Spell Power ("damage and healing") toward Spell Damage and Healing, and plain Attack Power toward Attack Power and Ranged Attack Power. So a Hunter's 0.1 for Attack Power is only its melee half, and the stat weights page says so under the Spells and Ranged headers. That plain Attack Power is ranged too is read from the item table (build 71139: Hunter mail has it, only 20 items have Ranged Attack Power, none has both), not yet seen on a Hunter's sheet.
- Damage of one school ("Increases damage done by Fire spells and effects by up to 23") is a stat of its own for each of the six schools, and counts only toward its own weight: a tree weighs it by the share of its spell damage that school does. Spell Piercing (spell penetration) is a stat of its own too. Both are weighed from 2026-12-07; before, they counted for nothing (below).
- Weights are linear: they don't know about caps. Hit is worth less once you reach 8% (melee) or 17% (spells) against raid bosses, and Defense less past being uncrittable.
- Upgrade Arrows' Hit Cap option (off by default) puts the hit cap on top of the weights: an item's hit counts at its weight only up to the cap against raid bosses (the game's own Hit Chance tooltip, `Lib/HitCap.lua`), counted on top of the hit you have without the item it would replace, and the replaced item's hit is counted the same way. So with exactly 8% from two pieces, a piece that swaps one of them keeps all of its hit's worth, and a third piece's hit is worth nothing. It caps the hit the character goes by: melee's (`HIT`), ranged's for a Hunter, or spells' (`SPELLHIT`) for a caster, a Druid by the profile's tree. A dual wielder's cap is the dual wielding one (27%), since hit past 8% still lands white hits; the weights for Fury and Combat already price that (above). An item's own score (the public API's `GetItemScore`, Pawn's value) has no worn gear to count against and keeps all of its hit.

## What was wrong

1. **Hit and crit on gear counted about 10 times too much.** Forever's gear carries ratings (10 hit is 1%, 14 crit is 1%) though tooltips show percent, and the weights were per 1%. A ring with 0.4% hit scored as 4%, which made everything else on an item look worthless next to it. Gear's ratings are now turned into percent with the game's own conversion (Forever's level 60 table when the game doesn't answer).
2. **Agility and Intellect never used the game's conversions.** The crit-per-Agility and spell-crit-per-Intellect calls were made without the stat's amount and raised errors (Gear Probe, build 70425), and dodge was read as a percent when the game gives a fraction. So Agility and Intellect fell back to fixed guesses, and Intellect was worth 0 for Retribution and Protection Paladins. They're now called the way Forever's character sheet calls them.
3. **Casters and healers ignored hit and crit gear.** Forever has one Hit and one Critical Strike stat for melee and spells; casters only weighted spell hit and spell crit, which gear never carries. The one stat now counts for both sides.
4. **Healers counted Spell Power at 0.3.** On Forever "Increases damage and healing done by magical spells" reads as Spell Power. It now counts as healing too.
5. **Weapon DPS was worth too little.** 14 attack power is 1 DPS, so a main hand's DPS is worth 7 (Strength 1.0 scale) before talents that hit with the weapon. It was 3 to 5, and off hands 1.5 to 2.5.
6. **Feral Druids counted weapon DPS**, which does nothing in Cat or Bear Form, and Cat Form's 1 attack power per Agility was missing out of form.
7. **Strength's shield block value** wasn't counted for tanks (1 per 20 Strength).
8. **One school's damage and Spell Piercing counted for nothing** (fixed 2026-12-07, after a CurseForge comment asked for "the stat weights added in Forever"). Upgrade Arrows read them only to color tooltip lines, so a Fire Mage's Inferno Robe (+23 Fire Damage) scored as bare cloth. See [Every stat on Forever's gear](#every-stat-on-forevers-gear) for how the missing ones were found.

## Every stat on Forever's gear

Which item stats build 71139's items carry, against what Upgrade Arrows reads. The count is of items in `ItemSparse` with that stat in a `StatModifier_bonusStat` column; the names are Blizzard's `Enum.BonusStatIndex` (`Blizzard_APIDocumentationGenerated/ItemConstantsDocumentation.lua`, `forever` branch), whose game keys `C_Item.GetItemStats` reports as `ITEM_MOD_<name>_SHORT`.

| Stat (index) | Items | Our key | Weighed |
| --- | --- | --- | --- |
| Mana (0), Health (1) | 1 each (test rings) | MANA, HEALTH | yes |
| Agility, Strength, Intellect, Spirit, Stamina (3 to 7) | 1,097 to 3,528 | STR, AGI, STA, INT, SPI | yes |
| Defense (12), Dodge (13), Parry (14), Block (15) | 121, 68, 10, 13 | DEF, DODGE, PARRY, BLOCK | yes |
| Hit (31), Critical Strike (32) | 191, 536 | HIT and SPELLHIT, CRIT and SPELLCRIT | yes |
| Haste (36), Expertise (37) | 4, 8 | HASTE, EXPERTISE | yes |
| Attack Power (38), Ranged Attack Power (39) | 285, 20 | AP and RAP, RAP | yes |
| Spell Healing (41), Spell Damage (42), Spell Power (45) | 396, 325, 1,078 | HEAL, SP, SP and HEAL | yes |
| Mana Regeneration (43), Health Regen (46) | 244, 32 | MP5, HP5 | yes |
| Spell Penetration (47) | 24 | SPELLPEN | **from 2026-12-07** |
| Block Value (48), Bonus Armor (50) | 12, 315 | BLOCKVALUE, ARMOR | yes |
| Fire, Frost, Holy, Shadow, Nature, Arcane Resistance (51 to 56) | 107, 106, 1 (test), 76, 115, 42 | RES_* (Holy has none) | 0 by default |
| Holy, Fire, Nature, Frost, Shadow, Arcane Damage (84 to 89) | 18, 47, 7, 75, 52, 22 | SP_HOLY, SP_FIRE, SP_NATURE, SP_FROST, SP_SHADOW, SP_ARCANE | **from 2026-12-07** |
| Physical Damage (83) | 2 (Might of Cenarius, Molten Heart of the Mountain) | none: its line is colored as attack power | no |
| Weapon skills (90 to 105) | 9, and 1 test item | none: its line is colored as a skill | no |
| Profession skills (106 to 118) | 12 | none | no |
| One school's penetration (119 to 123) | 4, all test items | none | no |
| All resistances (124) | 4 (Staff of Protection, the Obsidian belts and shield) | none | no |
| Attack Power and Spell Damage against a creature type (125 to 140) | 26 | none: colored as attack power or spell damage | no |

Not weighed, and why: a weapon skill (on 9 items here: Death's Sting's daggers, Bladewind's two-handed swords) is worth a lot to the class that uses that weapon and nothing to the rest, which a weight per tree can't say; Physical Damage is on two items and what it does isn't known; damage against one creature type is a quest or a dungeon's gear; profession skills aren't for fighting. The six schools' damage and Spell Penetration were the stats on more than a handful of items that Upgrade Arrows didn't weigh. Forever Leveling BiS weighs the same seven (its `Equipped.lua` maps the same game keys), which agrees; its numbers weren't used.

## Mechanics used

| Mechanic | Value | Source |
| --- | --- | --- |
| Attack power per Strength | 2 for Warriors, Paladins, Shamans, Druids; 1 for others | foreverdb.net/stats; Forever's character sheet (live, `GetAttackPowerForStat`) |
| Attack power per Agility | 1 for Rogues, Hunters, and Druids in Cat Form; 2 ranged for Warriors, Hunters, Rogues | foreverdb.net/stats; Icy Veins Classic Hunter |
| Weapon DPS | 14 attack power is 1 DPS | foreverdb.net/stats; Classic rule |
| Crit per Agility at 60 | 1% per 20 (most classes), 29 (Rogue), 53 (Hunter) | rankedboost Forever Agility page; vanilla-wow wiki Critical strike; Icy Veins Classic pages |
| Health, mana | 10 per Stamina, 15 per Intellect | foreverdb.net/stats; Icy Veins Classic Paladin pages |
| Block value | 1 per 20 Strength (Warriors, Paladins, Shamans) | foreverdb.net/stats; `BLOCK_VALUE_PER_STRENGTH` in the character sheet |
| Defense | each point 0.04% dodge, parry, block, miss, and less crit taken; 440 to be uncrittable | foreverdb.net/stats; Icy Veins Classic Protection Paladin |
| Gear ratings per 1% at 60 | hit 10, crit 14, haste 10, expertise 10, dodge 12, parry 15, block 5 | wowsims/forever PR #571; foreverdb.net/stats; NaowhForever PR #137 (in game) |
| Hit to never miss a boss | 8% melee and ranged, 17% spells, 27% dual wield white hits | foreverdb.net/stats |
| Hit and crit | one stat each for melee, ranged, and spells | outputlag.com (Blizzard's Forever panel); NaowhForever PR #137 |
| Resistance and Spell Piercing | each point of a target's resistance takes 0.75 / (level x 5) of spell damage on average (0.25% at 60); Spell Piercing takes a creature's below 0, and each point below adds half that to spell damage taken (0.125% at 60) | Forever's character sheet: `PaperDollFrame_SetSpellPenetration` in `Camelot/PaperDollFrame.lua`, and `SPELL_PENETRATION_TOOLTIP` (build 71139) |
| One school's damage | counts only for spells of that school | `ITEM_MOD_<SCHOOL>_DAMAGE_DONE` ("Increases fire damage done by up to %s"), as Classic's |

## How the root numbers were worked out

- **Melee hit and crit (10 per 1%).** 1% more crit or hit is about 1% more damage. With level 50 to 60 gear (about 800 attack power and a 50 DPS weapon) a swing's damage is about 50 + 800/14 = 107 DPS, so 1% is about 1.07 DPS, or 15 attack power; Flurry, Deep Wounds, and rage from crits make it about 20 attack power, so 10 on the Strength scale. Arms and Retribution crit 11 (Deep Wounds, Impale, Vengeance), Fury and Combat hit 11 (dual wielding misses 27% of white swings, so hit past 8% still counts). It's worth less while leveling and more in raid gear.
- **Hunter hit and crit (12, Marksmanship crit 13).** Icy Veins' Classic Hunter page puts 1% of either at about 32 ranged attack power at 60 (16 on this scale) with raid gear; 12 sits between that and leveling gear. Mortal Shots makes crits count more for Marksmanship.
- **Weapon DPS.** 1 DPS is 14 attack power, so 7. Two-handers for Arms (Mortal Strike), Retribution (Seal of Command), and Enhancement (Windfury) 8, since specials add the weapon's damage. Off hands do half damage, so 3.5, and 4.5 with Dual Wield Specialization (Fury, Combat). Hunters' ranged weapon 7.5 (8 for Marksmanship), since Aimed Shot and Multi-Shot add its damage. Feral 0.
- **Haste and expertise (melee 7 and 8, casters 6, healers 3).** Not in Classic; Forever's sheet has them. 1% haste is a little under 1% more swings, and 1% expertise takes 1% off the target's dodge, close to 1% hit. A judgment, kept a bit under hit and crit.
- **Casters.** Spell hit 10 and crit 7 per 1% against 1 spell damage, with the crit trees higher (Fire and Destruction 9, Elemental 9, Frost and Balance 8). Unchanged from before; what changed is that gear's Hit and Crit now reach them.
- **Healers.** 1 healing is 1; Spell Power heals too, and its damage part is 0.1 (0.2 for Priests, who Smite while leveling). Mana per 5 is 1.5 (Resto Shaman 1.7, Holy Paladin 2, since Spirit does little for Paladins). Holy Paladin crit 8 per 1%: Illumination gives a crit's mana back, about 6 mana a cast per 1% on Holy Light.
- **Tanks.** 1 Stamina is 1, so 1 health is 0.1. Defense 1.5 a point (0.16% avoidance and 0.04% less crit taken), dodge 8 and parry 7 per 1%, block 3 (3.5 for Protection Paladins, with Redoubt and Holy Shield), block value 0.3, armor 0.04 (about 100 armor is 1% less damage taken at 60, worth about 4 Stamina). Threat: hit 6 and crit 3 per 1%, weapon DPS 2. Protection Paladins add spell damage 0.5 (Holy Shield, Consecration, Seal of Righteousness, and Retribution Aura threat), spell hit 2, mana 0.03 a point, and mana per 5 1. Bears weight armor 0.1, since Dire Bear Form multiplies item armor.
- **Which hand.** The weights also say how a tree fights, and so what a hand item is compared with (`Equipment.HandStyle`): block or block value priced is a shield (Protection Warriors and Paladins), so a one-hander is weighed against the main hand only and no two-hander against weapon and shield; off-hand weapon damage priced is dual wielding (Fury, the Rogues), so a shield is never weighed against the off-hand weapon. Weights changed on the page, or Forever Leveling BiS's, say it the same way.
- **One school's damage.** The tree's spell damage weight times the share of its spell damage that school does, so it never beats Spell Damage, which every school takes. The shares are a judgment from each tree's spells while leveling and at 60: a Paladin's damage spells are all Holy (Seal of Command, Judgement, Consecration, Holy Shield, Exorcism), a Shadow Priest's all Shadow in Shadowform, a Fire Mage's nearly all Fire (Fireball, Scorch, Fire Blast, Pyroblast, Flamestrike: Fire 0.9, Frost 0.05 for Frost Nova and Cone of Cold, Arcane 0.05 for Arcane Explosion), a Frost Mage's Frostbolt and Blizzard with Fire Blast (Frost 0.85, Fire 0.1, Arcane 0.05), an Arcane Mage's Arcane Missiles and Arcane Explosion with Frostbolt and Fireball between (Arcane 0.5, Frost 0.35, Fire 0.15), Elemental's Lightning Bolt, Chain Lightning, and Earth Shock with Flame Shock and fire totems (Nature 0.8, Fire 0.15, Frost 0.05), Balance's Starfire and Moonfire against Wrath and Insect Swarm (0.5 each), and a Warlock's Shadow Bolt, Corruption, curses, and drains against Immolate (Affliction 0.85 and 0.15, Demonology 0.8 and 0.2, Destruction 0.7 and 0.3, with Conflagrate and Searing Pain). Healers and hybrids split their small spell damage weight the same way: Discipline and Holy Priests 0.1 Holy and 0.1 Shadow (Smite and Holy Fire, Mind Blast and Shadow Word: Pain), Restoration Shamans 0.08 Nature and 0.02 Fire, Restoration Druids 0.05 each of Nature and Arcane, Enhancement 0.08 Nature, 0.05 Fire, 0.02 Frost (shocks). Hunters, Warriors, Rogues, and Feral Druids weigh none.
- **Spell Piercing (0.8 of spell damage).** At 60 each point is 0.125% more spell damage against a creature with no resistance (Forever's own rule, above), and more against one that resists (0.25% a point until it reaches 0). One spell damage on a 3 second Frostbolt (about 535 damage, 0.814 of spell damage added) with 150 to 300 spell damage is 0.10% to 0.12% more damage. So a point of Piercing is worth about one of spell damage; 0.8, since the rule is read from the character sheet's tooltip and not yet seen in play, and it does nothing against players below 0. Every tree gets 0.8 times its spell damage weight: casters 0.8, Protection Paladins 0.4 (a threat stat, so Tank Damage leans it), Retribution 0.2, Priest healers 0.16, Enhancement 0.12, other healers 0.08.
- **Damage dealers' Stamina and armor.** Stamina 0.3 (health 0.03) for melee and casters, and armor 0.01 for melee (100 armor is worth 1 Strength), so plate and mail count for a little while leveling.
- **Paladin mana.** Retribution weights mana 0.015 a point (Intellect about 0.24), mana per 5 0.5, and spell damage 0.25 (Seal of Command, Judgement, Consecration); Enhancement Shamans mana 0.01 and spell damage 0.15 (shocks).

## Warrior and Paladin, before and after

"Before" is what the profiles used in play: Agility and Intellect fell back to fixed guesses (0.6 Agility, 0 Intellect for Paladin melee and tanks), and hit and crit gear counted per point of rating, so 1% of hit was really worth 10 times the weight shown (100 for Arms) and 1% of crit 14 times. That, more than any weight, is why other stats looked worth nothing beside them.

| Tree | Hit per 1% | Crit per 1% | Weapon DPS | Agility | Intellect | Other |
| --- | --- | --- | --- | --- | --- | --- |
| Arms | 10 (was 10) | 11 (was 9) | 8 (was 5) | 0.57 (was 0.6 guess) | 0 | haste 7, expertise 8, armor 0.01 |
| Fury | 11 (was 11) | 10 (was 8) | 7, off hand 4.5 (was 4, 2.5) | 0.52 (was 0.6) | 0 | haste 7, expertise 8, armor 0.01 |
| Protection Warrior | 6 (was 4) | 3 (was 2) | 2 (was 1) | 0.63 (was 0.7) | 0 | Strength 0.52 with block value; Stamina 1 is the scale (was 1.2) |
| Holy Paladin | | spell crit 8 (was 4, and missed gear crit) | | | 0.75 (was 0.7 guess) | Spell Power counts as healing (was 0.3); mana per 5 2 (was 1.5); Spirit 0.15 (was 0.5) |
| Protection Paladin | 6, spell hit 2 | 3 | 1 | 0.63 | 0.45 (was 0) | spell damage 0.5 (was 0.3), mana per 5 1, block 3.5 |
| Retribution | 10 + spell 1 | 11 + spell 1 | 8 (was 5) | 0.57 | 0.24 (was 0) | spell damage 0.25 (was 0.2), mana per 5 0.5 |

## Every tree

The weights each tree starts with, with Strength, Agility, Stamina, and Intellect at Classic level 60 rates for that tree's own class (the game's own rates replace them in play). An empty cell is 0.

### Melee and ranged

| Tree | STR | AGI | STA | AP | RAP | HIT | CRIT | HASTE | EXPERTISE | ARMOR | DPS | DPS_OFF | DPS_RANGED | INT | SP | SPELLHIT | SPELLCRIT | MP5 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Warrior Arms | 1 | 0.57 | 0.3 | 0.5 |  | 10 | 11 | 7 | 8 | 0.01 | 8 |  |  |  |  |  |  |  |
| Warrior Fury | 1 | 0.52 | 0.3 | 0.5 |  | 11 | 10 | 7 | 8 | 0.01 | 7 | 4.5 |  |  |  |  |  |  |
| Paladin Retribution | 1 | 0.57 | 0.3 | 0.5 |  | 10 | 11 | 7 | 8 | 0.01 | 8 |  |  | 0.24 | 0.25 | 1 | 1 | 0.5 |
| Hunter Beast Mastery | 0.1 | 1.35 | 0.3 | 0.1 | 0.5 | 12 | 12 | 7 |  | 0.01 | 0.2 |  | 7.5 | 0.38 |  |  |  | 0.3 |
| Hunter Marksmanship | 0.1 | 1.47 | 0.3 | 0.1 | 0.55 | 12 | 13 | 7 |  | 0.01 | 0.2 |  | 8 | 0.3 |  |  |  | 0.3 |
| Hunter Survival | 0.1 | 1.35 | 0.3 | 0.1 | 0.5 | 12 | 12 | 7 |  | 0.01 | 0.2 |  | 7.5 | 0.3 |  |  |  | 0.3 |
| Rogue Assassination | 0.5 | 0.9 | 0.3 | 0.5 |  | 10 | 11 | 7 | 8 | 0.01 | 7 | 3.5 |  |  |  |  |  |  |
| Rogue Combat | 0.5 | 0.86 | 0.3 | 0.5 |  | 11 | 10 | 7 | 8 | 0.01 | 7 | 4.5 |  |  |  |  |  |  |
| Rogue Subtlety | 0.5 | 0.86 | 0.3 | 0.5 |  | 10 | 10 | 7 | 8 | 0.01 | 7.5 | 3.5 |  |  |  |  |  |  |
| Shaman Enhancement | 1 | 0.57 | 0.3 | 0.5 |  | 10 | 11 | 7 | 8 | 0.01 | 8 | 0.5 |  | 0.15 | 0.15 |  |  |  |
| Druid Feral (cat) | 1 | 1.07 | 0.3 | 0.5 |  | 10 | 11 | 7 | 8 | 0.01 |  |  |  |  |  |  |  |  |

### Casters and healers

| Tree | SP | HEAL | SPELLHIT | SPELLCRIT | HASTE | INT | SPI | MP5 | STA | DPS_RANGED |
|---|---|---|---|---|---|---|---|---|---|---|
| Paladin Holy | 0.1 | 1 |  | 8 | 3 | 0.75 | 0.15 | 2 | 0.2 | 0.5 |
| Priest Discipline | 0.2 | 1 |  | 3 | 3 | 0.65 | 0.9 | 1.5 | 0.2 | 0.5 |
| Priest Holy | 0.2 | 1 |  | 4 | 3 | 0.67 | 0.9 | 1.5 | 0.2 | 0.5 |
| Priest Shadow | 1 |  | 11 | 7 | 6 | 0.42 | 0.4 | 0.6 | 0.3 | 1.2 |
| Shaman Elemental | 1 |  | 10 | 9 | 6 | 0.45 | 0.15 | 0.6 | 0.3 | 1.2 |
| Shaman Restoration | 0.1 | 1 |  | 4 | 3 | 0.67 | 0.5 | 1.7 | 0.2 | 0.5 |
| Mage Arcane | 1 |  | 10 | 6 | 6 | 0.55 | 0.15 | 0.6 | 0.3 | 1.2 |
| Mage Fire | 1 |  | 10 | 9 | 6 | 0.45 | 0.15 | 0.6 | 0.3 | 1.2 |
| Mage Frost | 1 |  | 10 | 8 | 6 | 0.43 | 0.3 | 0.6 | 0.3 | 1.2 |
| Warlock Affliction | 1 |  | 10 | 7 | 6 | 0.42 | 0.25 | 0.2 | 0.3 | 1.2 |
| Warlock Demonology | 1 |  | 10 | 7 | 6 | 0.42 | 0.15 | 0.2 | 0.4 | 1.2 |
| Warlock Destruction | 1 |  | 10 | 9 | 6 | 0.45 | 0.15 | 0.2 | 0.3 | 1.2 |
| Druid Balance | 1 |  | 10 | 8 | 6 | 0.43 | 0.3 | 0.6 | 0.3 | 1.2 |
| Druid Restoration | 0.1 | 1 |  | 3 | 3 | 0.65 | 0.9 | 1.5 | 0.2 | 0.5 |

### One school's damage and Spell Piercing

The trees that weigh any. SPELLPEN is Spell Piercing; an empty cell is 0.

| Tree | ARCANE | FIRE | FROST | HOLY | NATURE | SHADOW | SPELLPEN |
|---|---|---|---|---|---|---|---|
| Paladin Holy |  |  |  | 0.1 |  |  | 0.08 |
| Paladin Protection |  |  |  | 0.5 |  |  | 0.4 |
| Paladin Retribution |  |  |  | 0.25 |  |  | 0.2 |
| Priest Discipline |  |  |  | 0.1 |  | 0.1 | 0.16 |
| Priest Holy |  |  |  | 0.1 |  | 0.1 | 0.16 |
| Priest Shadow |  |  |  |  |  | 1 | 0.8 |
| Shaman Elemental |  | 0.15 | 0.05 |  | 0.8 |  | 0.8 |
| Shaman Enhancement |  | 0.05 | 0.02 |  | 0.08 |  | 0.12 |
| Shaman Restoration |  | 0.02 |  |  | 0.08 |  | 0.08 |
| Mage Arcane | 0.5 | 0.15 | 0.35 |  |  |  | 0.8 |
| Mage Fire | 0.05 | 0.9 | 0.05 |  |  |  | 0.8 |
| Mage Frost | 0.05 | 0.1 | 0.85 |  |  |  | 0.8 |
| Warlock Affliction |  | 0.15 |  |  |  | 0.85 | 0.8 |
| Warlock Demonology |  | 0.2 |  |  |  | 0.8 | 0.8 |
| Warlock Destruction |  | 0.3 |  |  |  | 0.7 | 0.8 |
| Druid Balance | 0.5 |  |  |  | 0.5 |  | 0.8 |
| Druid Restoration | 0.05 |  |  |  | 0.05 |  | 0.08 |

### Tanks

| Tree | STA | DEF | DODGE | PARRY | BLOCK | BLOCKVALUE | ARMOR | STR | AGI | AP | HIT | CRIT | EXPERTISE | SP | SPELLHIT | INT | MP5 | DPS |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Warrior Protection | 1 | 1.5 | 8 | 7 | 3 | 0.3 | 0.04 | 0.52 | 0.63 | 0.25 | 6 | 3 | 4 |  |  |  |  | 2 |
| Paladin Protection | 1 | 1.5 | 8 | 7 | 3.5 | 0.35 | 0.04 | 0.52 | 0.63 | 0.25 | 6 | 3 | 4 | 0.5 | 2 | 0.45 | 1 | 1 |
| Druid Feral Bear | 1 | 1 | 8 |  |  |  | 0.1 | 0.4 | 0.75 | 0.2 | 5 | 3 |  |  |  |  |  |  |

### Tank Damage

Upgrade Arrows' Tank Damage slider (50% to 200%, 100% by default) leans the three tank profiles above toward survival or damage. It multiplies the threat stats by its percent: attack power, hit, crit, expertise, haste, weapon damage, and a Protection Paladin's spell damage, Holy damage, spell hit, Spell Piercing, mana, and mana per 5 (`ItemStats.THREAT`). The survival stats stay as they are: Stamina, health, Defense, dodge, parry, block, block value, and armor. So 1 Stamina is still 1, and scores stay on the same scale. Strength and Agility are worked out after the lean, so they follow the attack power, crit, dodge, and block value that make them up. At 100% the weights are exactly the table above.

Examples for a Protection Warrior, with Strength and Agility at the level 60 rates above:

| Tank Damage | AP | HIT | CRIT | EXPERTISE | DPS | STR | AGI | Survival stats |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50% | 0.13 | 3 | 1.5 | 2 | 1 | 0.28 | 0.56 | unchanged |
| 100% | 0.25 | 6 | 3 | 4 | 2 | 0.52 | 0.63 | unchanged |
| 200% | 0.5 | 12 | 6 | 8 | 4 | 1.01 | 0.78 | unchanged |

The slider shows only while a tank profile's own weights judge gear. While Compatible Addons' Forever Leveling BiS part is on, that addon's weights are used, and it has a damage and survival slider of its own.

The idea came from Forever Leveling BiS's damage and survival tuner (its `Weights.lua`, read 2026-12-07). That tuner reweights a modelled survival part of each weight by a threat share from 20% to 80%. We don't have that model. Our weights already keep threat stats and survival stats apart, so ours scales the threat stats and nothing else. Neither the code nor the numbers were taken from that addon.

## Still to check in game

- That `C_Item.GetItemStats` gives gear's hit as a rating: on an item whose tooltip says "+0.5% hit", `/dump C_Item.GetItemStats(link)` should show `ITEM_MOD_HIT_RATING_SHORT = 5`. If it shows 0.5, the rating conversion in `Lib/ItemStats.lua` (`RATINGS`) must go.
- What Gear Probe's new "rating rates" lines say: whether the client answers the conversion itself (`client`) or the level 60 table is used (`seed`), and whether ratings convert differently below 60.
- That a gear Hit line raises spell hit too (`GetSpellHitModifier` or `GetCombatRatingBonus(CR_HIT_SPELL)` before and after equipping).
- How a Forever healing item ("healing by up to 42 and damage by up to 14") splits into keys.
- That `C_Item.GetItemStats` names one school's damage and Spell Piercing by the keys `Lib/ItemStats.lua` reads (`ITEM_MOD_FIRE_DAMAGE_DONE_SHORT`, `ITEM_MOD_SPELL_PENETRATION_SHORT`): `/dump C_Item.GetItemStats(link)` on Inferno Robe (2231) and a Field Marshal's Silk Spaulders (16444). Forever Leveling BiS reads the same keys from the same call, which suggests they are.
- That Spell Piercing takes a creature's resistance below 0 in play, as the character sheet's tooltip says: a Mage's Frostbolt on the same mob with and without a piercing item.
- Pawn-format strings name hit and crit "HitRating" and "CritRating"; ours write and read them per 1%, as before. A string from a sim that weighs per rating point needs its hit and crit multiplied by 10 and 14.

## Sources

- Forever's character sheet: [Gethe/wow-ui-source `forever`, Blizzard_UIPanels_Game/Camelot/PaperDollFrameStats.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/PaperDollFrameStats.lua) (read 2026-10-22).
- Forever's character sheet's Spell Penetration: [Gethe/wow-ui-source `forever`, Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua) (`PaperDollFrame_SetSpellPenetration`), and its stat list, `Camelot/PaperDollFrameConstants.lua` (read 2026-12-07).
- The item stats' names: `Enum.BonusStatIndex` in [Blizzard_APIDocumentationGenerated/ItemConstantsDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemConstantsDocumentation.lua) (`forever`, read 2026-12-07); which items have each, wago.tools `ItemSparse`, build 1.60.1.71139; the stat strings, wago.tools `GlobalStrings`, same build.
- Forever Leveling BiS 1.13.0's `Equipped.lua` and API.md (installed, read 2026-12-07): it reads the six schools' damage and spell penetration from `C_Item.GetItemStats` by the same keys. Facts only; its weights weren't used.
- Gear Probe log, build 70425, level 20 Mage (2026-10-16): stat keys, strings, and the conversion calls' errors.
- [foreverdb.net/stats](https://foreverdb.net/stats): Forever's ratings, attack power per stat by class, block value, Defense, hit to cap.
- [wowsims/forever PR #571](https://github.com/wowsims/forever/pull/571): the level 60 rating table.
- [NaowhForever PR #137](https://github.com/nwh-gaming-ab/NaowhForever/pull/137): gear hit is a rating, checked in game (Pyrewood Signet Ring, 4 hit is 0.4%); one hit and crit for melee and spells. Facts only; its weights weren't used.
- [rankedboost: Agility in WoW Forever](https://rankedboost.com/world-of-warcraft/forever/stats/agility/) and [Critical Strike in WoW Forever](https://rankedboost.com/world-of-warcraft/forever/stats/crit/): Agility per 1% crit by class.
- [outputlag.com: Forever unifies hit and crit](https://outputlag.com/news/world-of-warcraft-forever-unifies-hit-and-crit-stats-and-gives-healing-gear-bonus-damage/) and [method.gg: hit chance in WoW Forever](https://www.method.gg/wow-forever/how-does-hit-chance-work-in-wow-forever).
- Icy Veins Classic stat priorities: [Retribution](https://www.icy-veins.com/wow-classic/retribution-paladin-dps-pve-stat-priority), [Protection Paladin](https://icy-veins.com/wow-classic/protection-paladin-tank-pve-stat-priority), [Holy Paladin](https://icy-veins.com/wow-classic/holy-paladin-healer-pve-stat-priority), [Hunter](https://icy-veins.com/wow-classic/hunter-dps-pve-stat-priority) (1% hit or crit about 32 attack power at 60).
- [vanilla-wow wiki: Critical strike](https://vanilla-wow.fandom.com/wiki/Critical_strike): Classic Agility per crit by class.
