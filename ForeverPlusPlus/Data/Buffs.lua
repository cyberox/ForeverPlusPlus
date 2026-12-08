-- Hand-kept data for the Smart Buff macro: each class's buffs and the spells behind them. A fix
-- is made here; Macros' SmartBuff.lua has Self Test check every ID.
local _, ns = ...

ns.Data = ns.Data or {}

-- Each class's buffs, the one it prefers first, by its first rank's spell ID (build 70374,
-- Classic's IDs; the spellbook gives the other ranks by name).
--   who: who can get it: "any", "mana" (those who use mana), "physical" (those who don't, or a
--     Paladin or Druid of a melee tree), or "self".
--   group: a unit holds one of a group from each caster: a Paladin's Blessings, a Mage's or
--     Warlock's armor.
--   stronger: buffs that count as having it: its group version, from anyone.
--   reach: who the group version (the first of `stronger`) buffs, for Smart Buff's Group Versions:
--     "all", every party and raid member, or "class", those of the target's class. From the
--     spells' descriptions in the client's Spell table (wago.tools, build 1.60.1.71139): Prayer of
--     Fortitude and Spirit and Gift of the Wild "all party and raid members", Arcane Brilliance
--     "the target's party and raid", a Greater Blessing "all members of the raid or group that
--     share the same class with the target".
--   tanks: only worth casting on whoever is taking the hits, so when the macro buffs you or your
--     group it goes on those Smart Buff's Tank Buffs setting says: by default those marked a tank,
--     or you with none. A friendly target you chose gets it either way. Only Thorns, which
--     does nothing unless its wearer is struck in melee. The other buffs here help everyone of
--     their `who`.
--   combat: a buff of your own that runs out or is used up mid-fight, which Smart Buff's Recast In
--     Combat leaves in the macro for a press in combat. From the wowf client's tables (wago.tools,
--     build 1.60.1.71139): Battle Shout lasts 3 minutes (SpellMisc's DurationIndex, SpellDuration
--     180000), Lightning Shield and Inner Fire 10 but with 3 and 20 charges that hits use up
--     (SpellAuraOptions' ProcCharges). None has SpellMisc's "not in combat" attribute. The other
--     buffs last 10 minutes or more with no charges (Thorns goes on others).
--   power: a buff of your own paid for with a power that only builds in combat, by its
--     Enum.PowerType name: "Rage". Out of combat you have none to pay with, so Smart Buff never
--     offers it there; the macro always casts it in combat (behind [combat]), and the Reminder
--     Button shows it there while it's missing or running low, lit once you have its cost, which
--     is read from the game (C_Spell.GetSpellPowerCost). Only Battle Shout.
--   length: how long such a buff lasts, in seconds, for when your cast of it in combat can't be
--     read there (and wasn't read on you out of combat before): Battle Shout's 3 minutes
--     (SpellMisc's DurationIndex, SpellDuration 180000, build 1.60.1.71139, as `combat` says). A
--     talent that lengthens it makes the Reminder Button show it a little early, never late.
ns.Data.smartBuffs = {
    PALADIN = {
        -- Kings first: 10% of every stat beats Might or Wisdom once it's learned.
        { id = 20217, name = "Blessing of Kings", who = "any", group = "blessing", stronger = { 25898 },
            reach = "class" },
        { id = 19740, name = "Blessing of Might", who = "physical", group = "blessing", stronger = { 25782 },
            reach = "class" },
        { id = 19742, name = "Blessing of Wisdom", who = "mana", group = "blessing", stronger = { 25894 },
            reach = "class" },
    },
    PRIEST = {
        { id = 1243, name = "Power Word: Fortitude", who = "any", stronger = { 21562 }, reach = "all" },
        { id = 14752, name = "Divine Spirit", who = "mana", stronger = { 27681 }, reach = "all" },
        { id = 588, name = "Inner Fire", who = "self", combat = true },
    },
    MAGE = {
        { id = 1459, name = "Arcane Intellect", who = "mana", stronger = { 23028 }, reach = "all" },
        { id = 7302, name = "Ice Armor", who = "self", group = "armor" },
        { id = 168, name = "Frost Armor", who = "self", group = "armor" },
    },
    DRUID = {
        { id = 1126, name = "Mark of the Wild", who = "any", stronger = { 21849 }, reach = "all" },
        { id = 467, name = "Thorns", who = "physical", tanks = true },
        { id = 16864, name = "Omen of Clarity", who = "self" },
    },
    WARLOCK = {
        { id = 706, name = "Demon Armor", who = "self", group = "armor" },
        { id = 687, name = "Demon Skin", who = "self", group = "armor" },
    },
    SHAMAN = { { id = 324, name = "Lightning Shield", who = "self", combat = true } },
    WARRIOR = { { id = 6673, name = "Battle Shout", who = "self", combat = true, power = "Rage", length = 180 } },
    HUNTER = { { id = 19506, name = "Trueshot Aura", who = "self" } },
}

-- The stronger versions named above (Classic's IDs, first rank).
ns.Data.smartBuffStronger = {
    [25782] = "Greater Blessing of Might",
    [25894] = "Greater Blessing of Wisdom",
    [25898] = "Greater Blessing of Kings",
    [21562] = "Prayer of Fortitude",
    [27681] = "Prayer of Spirit",
    [23028] = "Arcane Brilliance",
    [21849] = "Gift of the Wild",
}

-- The spells that bring back a class pet, for Smart Buff's Summon Your Pet (Classic's IDs, in the
-- wowf client's SpellName table, build 1.60.1.71139; SpellReagents gives Summon Voidwalker,
-- Succubus, and Felhunter one Soul Shard, item 6265, and the Imp none). Forever's Hunter has one
-- Call Pet, as in Classic: Mainline's Call Pet 2 to 5 (83242-83245) aren't in that table, and its
-- stables are Classic's, a current pet and stabled ones (Blizzard_StableUI/Camelot). Incubus (713)
-- is listed by the WhatsTraining addon's Forever (Camelot) data.
--   call, revive, dismiss: the Hunter's Call Pet, Revive Pet, and Dismiss Pet.
--   demons: the Warlock's summons, a remembered one used when known and affordable.
--   free: the summon that costs no reagent, for a Warlock out of Soul Shards.
ns.Data.smartBuffPets = {
    HUNTER = { call = 883, revive = 982, dismiss = 2641 },
    WARLOCK = { demons = { 688, 697, 712, 713, 691 }, free = 688 },
}

-- Their names as of that build, for Self Test.
ns.Data.smartBuffPetNames = {
    [883] = "Call Pet",
    [982] = "Revive Pet",
    [2641] = "Dismiss Pet",
    [688] = "Summon Imp",
    [697] = "Summon Voidwalker",
    [712] = "Summon Succubus",
    [713] = "Summon Incubus",
    [691] = "Summon Felhunter",
}

-- The level of buffs the game doesn't give a learned level for, since a talent isn't learned from
-- a trainer (Classic's spell levels; Forever refused Kings on a level 7 on 2026-10-20).
ns.Data.smartBuffLevels = {
    [20217] = 20, -- Blessing of Kings
}
