-- Macros' Smart Buff: one macro that casts the buff your friendly target (or you, with no friendly
-- target) should get from you, at the best rank you know that they can take. Each class has its
-- own buffs in the order it prefers them, and some go only to those who use mana (Arcane
-- Intellect, Blessing of Wisdom) or only to those who don't (Blessing of Might); for yourself,
-- a Paladin's or Druid's talent tree decides. With every buff that suits them on, they get one they
-- may not use, but never one that would replace one of yours. A buff they already have, from
-- anyone, is skipped unless it's about to run out or is someone else's lower rank, and so is one
-- whose stronger version they have (a Greater Blessing, Prayer of Fortitude, Arcane Brilliance,
-- Gift of the Wild). A Blessing is skipped when they have one of yours already, since each
-- Paladin's Blessings replace each other. When they can't get anything from you, it buffs you
-- instead; with nothing left for either, its buttons show a red X over your class's buff. When it
-- buffs you or your group, a buff only worth casting on a tank (Thorns) goes only on whom Tank
-- Buffs says, by default those marked a tank (their role, or a raid's main tank), or you when
-- nobody is. A friendly target you chose gets it whatever that says. A friendly target that isn't
-- a player (an NPC, or anyone's pet) counts as no target, unless Buff NPCs and Pets is on.
--
-- The macro is rewritten out of combat whenever the target, an aura, a rank, or the talents
-- change. In combat it can't be, and auras can't be read either: a new target there gets what the
-- macro last held, and when that's the wrong buff for them, the buttons show a warning and the
-- game's red error text says so. The same for an NPC targeted there while the macro holds a buff
-- for your last target: no macro condition tells a player from an NPC, so it gets that buff.
--
-- With Buff Your Group on, the macro's fallback isn't only you: it's whoever in your party or raid
-- SmartBuffGroup.lua picks, you first, among those alive, in sight, and in range of the buff, whose
-- auras can be read. Group Buffs there casts a buff's group version when enough of them would get
-- it. Range changes with no event, so the group is looked at again every few seconds out of combat.
-- The Reminder Button shows what a press would cast now and on whom, and casts it when clicked: a
-- secure button whose attributes change only out of combat, under a frame the game itself hides in
-- combat, so it never shows a stale buff there. With Background on, it sits in a box whose border
-- is the player frame's thin bronze rim or a tooltip's, as Border, Border Style, and Border Size
-- say, at Background Opacity (Frames.StyledBox). A right click on it hides the buff it shows, for everyone, for Dismiss For's
-- minutes: it shows the next buff the macro would cast that isn't hidden, while the macro itself
-- still casts what it always would. Only the left button casts (its `*type2` is the no-op "").
--
-- With Summon Your Pet on, a Hunter or Warlock whose pet isn't out gets the spell that brings it
-- back as the macro's fallback, before their own buffs and the group's (SmartBuffPet.lua's rules):
-- the game lets only the player's press cast it. What's learned of the pet is kept for each
-- character: the demon summoned last, whether a Hunter has a pet (seen out, or the stables say so,
-- until it's abandoned or the game says there's none to call), and a dismiss on purpose (Dismiss
-- Pet, or the pet frame's Dismiss), which holds until the pet is out again. A Hunter's pet is known
-- dead from the game's own error when Call Pet fails, or when it reads dead while still out.
--
-- With Recast In Combat on, a macro with nothing to cast still holds, behind [combat], your buff
-- that runs out or is used up mid-fight (Battle Shout, Lightning Shield, Inner Fire), so a press in
-- combat casts it again (SmartBuffCombat.lua's rule). Out of combat that clause does nothing.
local _, ns = ...

local ipairs, pairs, format, huge = ipairs, pairs, string.format, math.huge
local sort, concat, unpack = table.sort, table.concat, unpack
local tonumber, tostring, min, max = tonumber, tostring, math.min, math.max
local UnitClass, UnitLevel, UnitExists, UnitCanAssist = UnitClass, UnitLevel, UnitExists, UnitCanAssist
local UnitIsDeadOrGhost, UnitIsUnit, InCombatLockdown = UnitIsDeadOrGhost, UnitIsUnit, InCombatLockdown
local UnitName, CreateFrame, UnitIsPlayer = UnitName, CreateFrame, UnitIsPlayer
local GetTime, C_Spell = GetTime, C_Spell
local GetBindingKey, GetBindingText = GetBindingKey, GetBindingText
local UnitPowerType, Enum = UnitPowerType, Enum
local IsInGroup, IsInRaid, GetNumGroupMembers = IsInGroup, IsInRaid, GetNumGroupMembers
local UnitIsConnected, UnitIsVisible = UnitIsConnected, UnitIsVisible
local RegisterStateDriver, UIParent, GameTooltip = RegisterStateDriver, UIParent, GameTooltip
local UnitGroupRolesAssigned, GetPartyAssignment = UnitGroupRolesAssigned, GetPartyAssignment
local GREEN_FONT_COLOR = GREEN_FONT_COLOR
local IsMounted, UnitOnTaxi, UnitInVehicle, UnitIsDead = IsMounted, UnitOnTaxi, UnitInVehicle, UnitIsDead
local C_StableInfo, pcall, type = C_StableInfo, pcall, type

local L = ns.L
local Frames, Spellbook, Talents = ns.Frames, ns.Spellbook, ns.Talents
local readable, isTrue = ns.IsReadable, ns.IsTrue

local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
    key = "smartBuff", name = L.MACROS_SMARTBUFF, description = L.MACROS_SMARTBUFF_DESC,
    section = L.MACROS_SMARTBUFF,
}, {
    smartBuff = true,
    smartBuffRecast = 50, -- percent of a buff's full length left below which it counts as missing
    smartBuffNPCs = false, -- a targeted NPC or pet is buffed, not skipped
    smartBuffTanks = "tanksOrYou", -- who gets a buff only worth casting on a tank (Thorns)
    smartBuffPet = false, --a Hunter's or Warlock's missing pet is brought back first
    -- What's learned of the pet, for each character: { demon = the summon cast last, hasPet =
    -- a Hunter has one (true, false, or nil unknown), dismissed = dismissed on purpose }.
    smartBuffPetState = {},
    smartBuffCombat = false, -- with nothing missing, a press in combat recasts a buff that drops mid-fight
    smartBuffGroup = false, -- the fallback buffs your party or raid too, not only you
    smartBuffWide = true, -- a buff's group version when enough in the group would get it
    smartBuffWideMin = 3, -- how many
    smartBuffReminder = false, -- a button showing what the macro casts next
    smartBuffReminderWhen = "always", -- or "group" / "solo": when the button may show
    smartBuffBackground = true, -- the button in a tooltip's box
    smartBuffBorder = true, -- that box's thin border
    smartBuffBorderStyle = "hud", -- the player frame's bronze rim, or "tooltip"
    smartBuffBorderSize = 100, -- percent: that border's thickness, the art's own at 100
    smartBuffOpacity = 80, -- percent: that box's background, TooltipBorderedFrameTemplate's own 80%
    smartBuffKey = true, -- the macro's key on the button's icon
    smartBuffIconStyle = "action", -- how that icon is drawn (Lib/IconStyle.lua)
    smartBuffGlow = "none", -- a glow on it while the button shows
    smartBuffOutline = "global", -- its text: ns.Fonts.GLOBAL, Text Style's, else the game font's own
    smartBuffSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    smartBuffDismiss = 5, -- minutes a right click hides the button's buff for
    smartBuffX = 0, -- the Reminder Button's offset from the center of the screen
    smartBuffY = -180,
    smartBuffScale = 100, -- percent
})

local DISMISS_RELOAD = 31 -- Dismiss For's last step: hidden until the reload, not for 31 minutes

local function playersText(value)
    return format(ns.Text.Plural(L.MACROS_SMARTBUFF_WIDE_MIN_FORMAT, value), value)
end

-- Whether your class has a buff only worth casting on a tank, so Tank Buffs means something.
local function hasTankBuffs()
    local _, class = UnitClass("player")
    for _, entry in ipairs(readable(class) and ns.Data.smartBuffs[class] or {}) do
        if entry.tanks then
            return true
        end
    end
    return false
end

-- Whether your class has a pet Summon Your Pet brings back.
local function hasPetClass()
    local _, class = UnitClass("player")
    return readable(class) and ns.Data.smartBuffPets[class] ~= nil or false
end

-- Whether your class has a buff that runs out mid-fight, so Recast In Combat means something.
local function hasCombatBuffs()
    local _, class = UnitClass("player")
    for _, entry in ipairs(readable(class) and ns.Data.smartBuffs[class] or {}) do
        if entry.combat then
            return true
        end
    end
    return false
end

-- Kept for each character: another's pet isn't yours.
macros.perCharacter = macros.perCharacter or {}
macros.perCharacter.smartBuffPetState = true

module:AddOptions({
    {
        key = "smartBuffRecast", name = L.MACROS_SMARTBUFF_RECAST,
        description = L.MACROS_SMARTBUFF_RECAST_DESC,
        min = 0, max = 90, step = 5,
        format = function(value) return L.MACROS_SMARTBUFF_RECAST_FORMAT:format(value) end,
    },
    {
        key = "smartBuffNPCs", name = L.MACROS_SMARTBUFF_NPCS,
        description = L.MACROS_SMARTBUFF_NPCS_DESC, added = "1.10.0",
    },
    {
        key = "smartBuffTanks", name = L.MACROS_SMARTBUFF_TANKS,
        description = L.MACROS_SMARTBUFF_TANKS_DESC, available = hasTankBuffs, needs = L.SETTINGS_NEEDS_CLASS,
        added = "1.10.0",
        choices = {
            { "tanksOrYou", L.MACROS_SMARTBUFF_TANKS_OR_YOU },
            { "tanksAndYou", L.MACROS_SMARTBUFF_TANKS_AND_YOU },
            { "you", L.MACROS_SMARTBUFF_TANKS_YOU },
            { "everyone", L.MACROS_SMARTBUFF_TANKS_EVERYONE },
        },
    },
    {
        key = "smartBuffPet", name = L.MACROS_SMARTBUFF_PET,
        description = L.MACROS_SMARTBUFF_PET_DESC, available = hasPetClass, needs = L.SETTINGS_NEEDS_CLASS,
        added = "2.0.0",
    },
    {
        key = "smartBuffCombat", name = L.MACROS_SMARTBUFF_COMBAT,
        description = L.MACROS_SMARTBUFF_COMBAT_DESC, available = hasCombatBuffs, needs = L.SETTINGS_NEEDS_CLASS,
        added = "2.0.0",
    },
    -- Who the macro buffs besides a target, under a Group subsection (a part's section is a
    -- subsection).
    {
        key = "smartBuffGroup", name = L.MACROS_SMARTBUFF_GROUP,
        description = L.MACROS_SMARTBUFF_GROUP_DESC, section = L.MACROS_SMARTBUFF_SECTION_GROUP,
        added = "1.10.0",
    },
    {
        key = "smartBuffWide", name = L.MACROS_SMARTBUFF_WIDE,
        description = L.MACROS_SMARTBUFF_WIDE_DESC, requires = "smartBuffGroup",
        slider = "smartBuffWideMin", section = L.MACROS_SMARTBUFF_SECTION_GROUP, added = "1.10.0",
    },
    {
        key = "smartBuffWideMin", name = L.MACROS_SMARTBUFF_WIDE_MIN,
        description = L.MACROS_SMARTBUFF_WIDE_MIN_DESC, requires = "smartBuffWide",
        min = 2, max = 10, step = 1, format = playersText, section = L.MACROS_SMARTBUFF_SECTION_GROUP,
        added = "1.10.0",
    },
    -- The Reminder Button: its checkbox heads its own subsection, named as the checkbox is.
    {
        key = "smartBuffReminder", name = L.MACROS_SMARTBUFF_REMINDER,
        description = L.MACROS_SMARTBUFF_REMINDER_DESC, section = L.MACROS_SMARTBUFF_REMINDER,
        added = "1.10.0",
    },
    {
        key = "smartBuffReminderWhen", name = L.MACROS_SMARTBUFF_REMINDER_WHEN,
        description = L.MACROS_SMARTBUFF_REMINDER_WHEN_DESC, requires = "smartBuffReminder",
        section = L.MACROS_SMARTBUFF_REMINDER, added = "2.0.0",
        choices = {
            { "always", L.MACROS_SMARTBUFF_REMINDER_ALWAYS },
            { "group", L.MACROS_SMARTBUFF_REMINDER_GROUP },
            { "solo", L.MACROS_SMARTBUFF_REMINDER_SOLO },
        },
    },
    {
        key = "smartBuffKey", name = L.MACROS_SMARTBUFF_KEY,
        description = L.MACROS_SMARTBUFF_KEY_DESC, requires = "smartBuffReminder",
        section = L.MACROS_SMARTBUFF_REMINDER, added = "1.10.0",
    },
    {
        key = "smartBuffDismiss", name = L.MACROS_SMARTBUFF_DISMISS,
        description = L.MACROS_SMARTBUFF_DISMISS_DESC, requires = "smartBuffReminder",
        -- One step past 30 minutes: until the reload, as long as the session lasts.
        min = 1, max = DISMISS_RELOAD, step = 1, section = L.MACROS_SMARTBUFF_REMINDER,
        format = function(minutes)
            return minutes >= DISMISS_RELOAD and L.MACROS_SMARTBUFF_DISMISS_RELOAD or ns.Text.Minutes(minutes)
        end,
        added = "1.10.0", changed = "2.0.0",
    },
    -- The Reminder Button's frame, last under its own Frame header: its scale (Edit Mode's
    -- slider too), its icon's look, and its box.
    ns.EditMode.ScaleOption("smartBuffScale", { requires = "smartBuffReminder", section = L.EDITMODE_SECTION }),
    ns.Fonts.TextOptions("smartBuff", {
        requires = "smartBuffReminder", section = L.EDITMODE_SECTION, added = "2.0.0",
    }),
    ns.IconStyle.StyleOption("smartBuffIconStyle", {
        requires = "smartBuffReminder", section = L.EDITMODE_SECTION, added = "2.0.0",
    }),
    ns.IconStyle.GlowOption("smartBuffGlow", {
        requires = "smartBuffReminder", section = L.EDITMODE_SECTION, added = "2.0.0",
    }),
    {
        key = "smartBuffBackground", name = L.MACROS_SMARTBUFF_BACKGROUND,
        description = L.MACROS_SMARTBUFF_BACKGROUND_DESC, requires = "smartBuffReminder",
        section = L.EDITMODE_SECTION, added = "1.10.0",
    },
    Frames.BoxOptions("smartBuff", {
        requires = "smartBuffBackground", section = L.EDITMODE_SECTION, added = "1.10.0",
        style = { added = "2.0.0" },
        background = { key = "smartBuffOpacity" }, -- 1.10.0's key
    }),
})

local NAME = L.MACROS_SMARTBUFF_MACRO -- the macro's name, at most 16 letters
local BUTTON_NAME = "ForeverPlusPlusSmartBuffButton" -- a global name, since /click needs one
local DELAY = 0.1 -- seconds to wait for a burst of changes to settle
local GROUP_DELAY = 0.5 -- the same for the group's auras, which a raid changes often
local RANGE_RECHECK = 2 -- seconds between looks at who in the group is in range, out of combat
local ICON_SIZE = 28
local PAD = 7 -- between the Reminder Button's edge and its icon, inside the box's border
local GAP = 8 -- between the icon and the text
local SAMPLE_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Each class's buffs, the one it prefers first, with `who` can get each, its `group`, and the
-- `stronger` buffs that count as having it. Kept by hand in Data/Buffs.lua, which explains them.
local BUFFS = ns.Data.smartBuffs

-- Every buff's spell ID, made a set only so Self Test checks the client still has them.
do
    local spells = {}
    for _, list in pairs(BUFFS) do
        for _, entry in ipairs(list) do
            spells[entry.id] = entry.name
        end
    end
    for id, name in pairs(ns.Data.smartBuffStronger) do
        spells[id] = name
    end
    for id, name in pairs(ns.Data.smartBuffPetNames) do
        spells[id] = name
    end
    ns.GameData.New("smartBuffSpells", spells, { kind = "spell", label = L.MACROS_SMARTBUFF })
end

-- The level of buffs the game doesn't give a learned level for (Data/Buffs.lua). A buff can go on
-- someone up to 10 levels below it.
local LEVELS = ns.GameData.New("smartBuffLevels", ns.Data.smartBuffLevels,
    { kind = "spell", label = L.MACROS_SMARTBUFF })

-- Classes that don't use mana; anyone else gets the mana buffs.
local PHYSICAL = { WARRIOR = true, ROGUE = true }
-- For yourself, the talent trees that make a hybrid physical, and what an untalented one is.
local OWN_TREES = {
    PALADIN = { physical = { [2] = true, [3] = true }, untalented = "physical" },
    DRUID = { physical = { [2] = true }, untalented = "mana" },
}

local playerClass
local ranks -- spell name -> its known ranks (Lib/Spellbook.lua), or nil until read
local incomplete = false
-- What the macro holds: { target = the target's single cast or false, self = the fallback's cast
-- or false, selfUnit = whom the fallback buffs }.
local written
local lastBody -- the text refresh last wrote, so our own edit's UPDATE_MACROS is let pass
local checkTimer = Frames.Timer(module)
local rangeTimer = Frames.Timer(module)
local button -- ours, clicked by the macro (explain)
-- What the Reminder Button shows and casts: what a press casts now, { cast, unit, id, buff }, or
-- the next one that isn't hidden; nil with nothing to show.
local shown

local function classOf(unit)
    local _, class = UnitClass(unit)
    return readable(class) and class or nil
end

-- Whether the unit is a player: false for an NPC or a pet, nil when it's secret.
local function isPlayer(unit)
    local player = UnitIsPlayer(unit)
    if not readable(player) then
        return nil
    end
    return player and true or false
end

local function nameOf(id)
    local name = C_Spell.GetSpellName(id)
    return ns.IsText(name, true) and name or nil
end

local function spellName(entry)
    return nameOf(entry.id)
end

-- Whether the class has buffs for others, so the macro aims at a friendly target at all.
local function givesOthers()
    for _, entry in ipairs(BUFFS[playerClass] or {}) do
        if entry.who ~= "self" then
            return true
        end
    end
    return false
end

-- Whether the unit uses mana, by its class.
local function usesMana(unit, isSelf)
    local class = isSelf and playerClass or classOf(unit)
    if class then
        return not PHYSICAL[class]
    end
    -- A class we can't read (secret, mostly in combat): its power type, and no mana buffs without it.
    local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
    local power = UnitPowerType(unit)
    return readable(power) and power == mana or false
end

-- "physical" or "mana": what kind of buffs the unit wants. For yourself as a hybrid, your talents.
local function kindOf(unit, isSelf)
    local trees = isSelf and OWN_TREES[playerClass]
    if trees then
        local tab, total = Talents.Dominant()
        if not tab or total == 0 then
            return trees.untalented
        end
        return trees.physical[tab.index] and "physical" or "mana"
    end
    return usesMana(unit, isSelf) and "mana" or "physical"
end

local function fits(entry, kind, isSelf)
    if entry.who == "self" then
        return isSelf
    end
    return entry.who == "any" or entry.who == kind
end

-- The group's unit tokens but yours, in the order the game lists them.
local function groupUnits()
    local list = {}
    if IsInRaid() then
        local count = GetNumGroupMembers()
        count = readable(count) and tonumber(count) or 0
        for i = 1, count do
            list[#list + 1] = "raid" .. i
        end
    elseif IsInGroup() then
        for i = 1, 4 do
            list[#list + 1] = "party" .. i
        end
    end
    local units = {}
    for _, unit in ipairs(list) do
        -- Identity can be secret; unknown counts as you, and is skipped. Only players: an NPC
        -- the game puts in the group (an escort) is never buffed by itself.
        if isTrue(UnitExists(unit)) and not ns.IsTrueOrSecret(UnitIsUnit(unit, "player"))
            and isPlayer(unit) ~= false then
            units[#units + 1] = unit
        end
    end
    return units
end

-- Whether the unit is marked a tank: the Tank role (Set Role in a group member's menu, or the
-- group finder's), or a raid's Main Tank. Both are secret where unit identity is (an instance, in
-- combat): unknown isn't a tank. Most groups mark nobody (docs/forever-api.md).
local function isTank(unit)
    local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
    if readable(role) and role == "TANK" then
        return true
    end
    return GetPartyAssignment and IsInRaid() and isTrue(GetPartyAssignment("MAINTANK", unit)) or false
end

-- Whether anyone in your group, you too, is marked a tank. Read once a frame (GetTime holds still
-- within one), since a raid's refresh asks for every member.
local tankStamp, tankAny
local function anyTank()
    local now = GetTime()
    if tankStamp ~= now then
        tankStamp, tankAny = now, false
        if IsInGroup() then
            tankAny = isTank("player")
            if not tankAny then
                for _, unit in ipairs(groupUnits()) do
                    if isTank(unit) then
                        tankAny = true
                        break
                    end
                end
            end
        end
    end
    return tankAny
end

-- Whether the entry goes on the unit at all: a buff only worth casting on a tank goes on whom Tank
-- Buffs says (SmartBuffGroup.lua's rule); any other, on anyone. Tank Buffs is for you and for the
-- group the macro buffs by itself: a friendly target is the player's own choice, and gets it as it
-- always has.
local function forUnit(entry, unit, isSelf)
    if not entry.tanks or unit == "target" then
        return true
    end
    return internal.TankBuffFor(module.db.smartBuffTanks, isSelf, isTank(isSelf and "player" or unit),
        anyTank())
end

-- The unit's buffs by name: { mine = cast by you, left = seconds left or huge, length = its full
-- length or 0, rank = its rank or nil }. Nil while auras can't be read (in combat, mostly), so
-- nothing counts as there.
local function aurasOf(unit)
    if not ns.AurasReadable() then
        return nil
    end
    local found, now = {}, GetTime()
    local listed = ns.EachAura(unit, "HELPFUL", function(aura)
        local name, expires, source = aura.name, aura.expirationTime, aura.sourceUnit
        if ns.IsText(name, true) then
            local left = readable(expires) and tonumber(expires) or 0
            local length = readable(aura.duration) and tonumber(aura.duration) or 0
            local id = aura.spellId
            found[name] = {
                rank = readable(id) and id and Spellbook.Rank(id) or nil,
                -- Only your own cast: isFromPlayerOrPlayerPet is true for any player's, not just yours.
                mine = ns.IsText(source, true) and isTrue(UnitIsUnit(source, "player")),
                left = left > 0 and left - now or huge,
                length = length,
            }
        end
    end)
    return listed and found or nil
end

-- The level a rank is learned at, or nil when neither the game nor LEVELS says.
local function spellLevel(id)
    local learned = Spellbook.LevelLearned(id)
    if learned and learned > 0 then
        return learned
    end
    return LEVELS:Get(id)
end

-- The best rank of `name` you know the unit can take ({ id, rank, subtext }): a buff's rank can go
-- on someone up to 10 levels below the level it's learned at. Nil, "low" when every rank is too
-- high for them, so another buff goes first instead of one the game refuses.
local function bestRank(name, unit)
    local list = ranks and ranks[name]
    if not (list and #list > 0) then
        return nil
    end
    local level = UnitLevel(unit)
    level = readable(level) and tonumber(level) or 0
    if level <= 0 then
        return list[#list] -- a level we can't read: the best, and the game says if it's too high
    end
    for i = #list, 1, -1 do
        local learned = spellLevel(list[i].id)
        if not learned or learned - 10 <= level then
            return list[i]
        end
    end
    return nil, "low"
end

-- The macro text that casts that rank. A spell without ranks (Blessing of Kings) is cast by its
-- name alone: its subtext, if any, isn't a rank /cast understands.
local function castText(name, unit)
    local best = bestRank(name, unit)
    if not best then
        return nil
    end
    if best.rank > 0 and best.subtext ~= "" then
        return format("%s(%s)", name, best.subtext)
    end
    return name
end

-- What the unit should get from you: the macro text that casts it, or nil when there's nothing
-- left to give. With `auras`, buffs they have are skipped; the second result is when the soonest
-- of those runs low (seconds from now), to look again then, the third the name of the first buff
-- that suits them they already have, and the fourth the buff's entry in Data/Buffs.lua. `trace`
-- (for /fpp buffs) is filled with how each was judged. A buff in `skip` (its entry's id -> true,
-- the Reminder Button's hidden ones) is passed over as one not wanted.
local function pick(unit, isSelf, auras, trace, skip)
    local list = BUFFS[playerClass]
    if not list then
        return nil
    end
    local kind = kindOf(unit, isSelf)
    local percent = (module.db.smartBuffRecast or 0) / 100
    local soonest = huge
    local function live(aura)
        -- A share of the buff's own length, so one setting fits 5 and 30 minute buffs alike; one
        -- without a length never runs low.
        local margin = aura and aura.length > 0 and aura.length * percent or 0
        if aura and aura.left > margin then
            soonest = min(soonest, aura.left - margin)
            return aura
        end
        return nil
    end
    -- The unit's aura that counts as the entry's buff, and its name: the buff itself by its exact
    -- name, unless someone else's lower rank (yours goes over it), or a stronger version from
    -- anyone (a Greater Blessing, a Prayer).
    local function has(entry)
        local name = spellName(entry)
        if not (name and auras) then
            return nil
        end
        local aura = auras[name]
        if aura and not aura.mine and aura.rank then
            local best = bestRank(name, unit)
            if best and best.rank > aura.rank then
                aura = nil
            end
        end
        if live(aura) then
            return aura, name
        end
        for _, id in ipairs(entry.stronger or {}) do
            local stronger = nameOf(id)
            if stronger and live(auras[stronger]) then
                return auras[stronger], stronger
            end
        end
        return nil
    end
    -- A group the unit has one of yours from (a Greater Blessing too) is full: another would
    -- replace it. Unless yours doesn't suit them (Might on a caster): then one that does goes over it.
    local full = {}
    for _, entry in ipairs(list) do
        if entry.group then
            local aura, matched = has(entry)
            if aura and aura.mine then
                full[entry.group] = { name = matched, suits = fits(entry, kind, isSelf) }
            end
        end
    end
    -- The buffs that suit them first. Nothing that suits them: a buff they may not use, but never
    -- one that would replace one of yours (a full group), and never a mana buff for someone
    -- without mana. A caster with Wisdom from another Paladin gets your Might; a Rogue never gets
    -- Wisdom. A buff only worth casting on a tank is never cast on anyone Tank Buffs leaves out.
    local mana = usesMana(unit, isSelf)
    local cast, blocked -- what to cast, or the first buff that suits them they already have
    local chosen -- the entry `cast` casts
    for pass = 1, 2 do
        for _, entry in ipairs(list) do
            local suits = fits(entry, kind, isSelf)
            local wanted = (pass == 1 and suits or pass == 2 and not suits and entry.who ~= "self"
                and (entry.who ~= "mana" or mana)) and forUnit(entry, unit, isSelf)
                and not (skip and skip[entry.id])
            local name = wanted and spellName(entry)
            if name then
                local _, matched = has(entry)
                local held = entry.group and full[entry.group]
                if held and (pass == 2 or held.suits) then
                    matched = matched or held.name
                end
                if not matched then
                    cast = castText(name, unit)
                    chosen = cast and entry
                elseif pass == 1 then
                    blocked = blocked or matched
                end
            end
            if cast then
                break
            end
        end
        if cast then
            break
        end
    end
    if trace then
        trace.kind, trace.mana, trace.full, trace.cast = kind, mana, full, cast
        for _, entry in ipairs(list) do
            local name = spellName(entry)
            local aura, matched = has(entry)
            local best, low
            if name then
                best, low = bestRank(name, unit)
            end
            trace[#trace + 1] = { name = name or tostring(entry.id), rank = best and best.rank,
                low = low, matched = matched, mine = aura and aura.mine, suits = fits(entry, kind, isSelf),
                notFor = not forUnit(entry, unit, isSelf) }
        end
    end
    return cast, soonest, blocked, chosen
end

-- The group --------------------------------------------------------------------------------------

-- The name of an entry's group version, when it has one that reaches others (Data/Buffs.lua).
local function wideName(entry)
    local id = entry.reach and entry.stronger and entry.stronger[1]
    return id and nameOf(id) or nil, id
end

-- Whether the game lets you cast a spell you know now, or refuses it only for mana: false when a
-- reagent is missing, mostly.
local function affordable(name)
    if not C_Spell.IsSpellUsable then
        return true
    end
    local usable, noMana = C_Spell.IsSpellUsable(name)
    if readable(usable) and usable then
        return true
    end
    return readable(noMana) and noMana == true
end

-- Whether you can cast an entry's group version now: you know it, and the game doesn't refuse it
-- for anything but mana, which the single buff needs too.
local function canWide(entry)
    local name = wideName(entry)
    if not (name and ranks and ranks[name]) then
        return false
    end
    return affordable(name)
end

-- Whether the unit is in range of the spell. Unknown counts as in range: the game says if not.
local function inRange(name, unit)
    if not (name and C_Spell.IsSpellInRange) then
        return true
    end
    local result = C_Spell.IsSpellInRange(name, unit)
    return not (readable(result) and result == false)
end

-- Whether the macro buffs the group: Buff Your Group on, in a group, as a class with buffs for others.
local function buffsGroup()
    return module.db.smartBuffGroup and IsInGroup() and givesOthers()
end

-- With Buff Your Group: you and the group, each as SmartBuffGroup.lua wants them, with `cast` the
-- single buff the macro would give them. A member whose auras can't be read gets nothing: better
-- to skip them than to buff them again. Also when the soonest of their buffs runs low. `skip` as
-- pick's.
local function readGroup(ownCast, ownEntry, skip)
    local members = {
        { unit = "player", cast = ownCast, entry = ownEntry, class = playerClass, ready = ownEntry ~= nil },
    }
    local soonest = huge
    for _, unit in ipairs(groupUnits()) do
        local member = { unit = unit, class = classOf(unit), ready = false }
        if isTrue(UnitIsConnected(unit)) and not ns.IsTrueOrSecret(UnitIsDeadOrGhost(unit)) then
            local auras = aurasOf(unit)
            if auras then
                local cast, soon, _, entry = pick(unit, false, auras, nil, skip)
                soonest = min(soonest, soon or huge)
                member.cast, member.entry = cast, entry
                member.ready = entry ~= nil and isTrue(UnitIsVisible(unit))
                    and inRange(spellName(entry), unit)
            end
        end
        members[#members + 1] = member
    end
    return members, soonest
end

-- The group version of `entry` cast on `unit`, as { cast, unit, id, buff }, when it's in range and
-- they can take a rank you know. `id` is the spell cast, `buff` the entry's own id, the same for
-- every rank and the group version, so the Reminder Button hides them as one.
local function wideCast(entry, unit)
    local name, id = wideName(entry)
    local cast = name and inRange(name, unit) and castText(name, unit)
    return cast and { cast = cast, unit = unit, id = id, buff = entry.id } or nil
end

-- With Buff Your Group: what the macro casts with no target to buff, as { cast, unit, id, buff } or
-- nil, when the soonest buff in the group runs low, and the group with which of them are better
-- buffed with a group version, for the target. `skip` as pick's.
local function planGroup(ownCast, ownEntry, skip)
    local members, soonest = readGroup(ownCast, ownEntry, skip)
    local db = module.db
    local minimum = db.smartBuffWide and db.smartBuffWideMin or nil
    local index, wide, wideFor = internal.PlanGroup(members, minimum, canWide)
    local member = index and members[index]
    if not member then
        return nil, soonest, members, wideFor
    end
    local choice = wide and wideCast(member.entry, member.unit)
    return choice or { cast = member.cast, unit = member.unit, id = member.entry.id,
        buff = member.entry.id }, soonest,
        members, wideFor
end

-- The target's buff as its group version, when the target is in the group and enough of those it
-- would reach are missing it.
local function wideForTarget(entry, members, wideFor)
    for index, member in ipairs(members) do
        if wideFor[index] and member.entry == entry and member.unit ~= "player"
            and isTrue(UnitIsUnit("target", member.unit)) then
            return wideCast(entry, "target")
        end
    end
    return nil
end

-- The pet ----------------------------------------------------------------------------------------

local PETS = ns.Data.smartBuffPets
-- A Hunter's pet is known dead: the game said so when Call Pet failed, or it read dead while out.
-- Not saved: after a reload, the next Call Pet's error says it again.
local petDead = false
-- Until when (GetTime) a pet that just went away isn't asked for: a mount, a flight, or a vehicle
-- ended, and a Hunter's pet may come back by itself.
local petSettle = 0
local PET_SETTLE = 2 -- seconds

local function petState()
    return module.db.smartBuffPetState
end

local function knows(id)
    local name = nameOf(id)
    return name and ranks and ranks[name] and true or false
end

local function canPay(id)
    local name = nameOf(id)
    return name and affordable(name) or false
end

-- Whether no pet can be out now: you're dead, mounted, on a flight, or in a vehicle. Unknown
-- counts as yes, so it never asks for a pet it can't be sure of.
local function petBusy()
    return ns.IsTrueOrSecret(UnitIsDeadOrGhost("player")) or ns.IsTrueOrSecret(IsMounted())
        or ns.IsTrueOrSecret(UnitOnTaxi("player"))
        or (UnitInVehicle and ns.IsTrueOrSecret(UnitInVehicle("player"))) or false
end

-- Whether a Hunter has a pet: as learned, else whether the stables' current pet slot holds one
-- (CURRENT_PET_SLOT, 1, in Blizzard_StableUI/Camelot). Whether that answers away from a stable
-- master on Forever is unverified; when it doesn't, a pet seen out teaches it.
local function hunterHasPet(state)
    if state.hasPet ~= nil then
        return state.hasPet
    end
    if C_StableInfo and C_StableInfo.GetStablePetInfo then
        local ok, info = pcall(C_StableInfo.GetStablePetInfo, 1)
        if ok and readable(info) and type(info) == "table" then
            state.hasPet = true
            return true
        end
    end
    return false
end

-- What brings your pet back, as { cast, unit, id, buff }, or nil and why not (SmartBuffPet.lua's
-- reasons, or "off"). Out of combat only, where the pet and you can be read. `skip` as pick's.
local function petChoice(skip)
    if not (module.db.smartBuffPet and PETS[playerClass]) then
        return nil, "off"
    end
    local state = petState()
    local out = ns.IsTrueOrSecret(UnitExists("pet"))
    if out and playerClass == "HUNTER" then
        petDead = isTrue(UnitIsDead("pet"))
    end
    local id, why = internal.PetSpell(PETS, {
        class = playerClass, busy = petBusy() or GetTime() < petSettle, out = out, dead = petDead,
        dismissed = state.dismissed, hasPet = playerClass == "HUNTER" and hunterHasPet(state),
        demon = state.demon, known = knows, usable = canPay,
    })
    if not id or (skip and skip[id]) then
        return nil, why
    end
    local cast = castText(nameOf(id), "player")
    return cast and { cast = cast, unit = "player", id = id, buff = id } or nil, why
end

-- Whether the target is a friendly unit other than you, alive: one the macro's
-- [@target,help,nodead] casts on.
local function assistTarget()
    -- Unit identity can be secret; unknown counts as you, so the macro buffs you (its fallback).
    return UnitExists("target") and not ns.IsTrueOrSecret(UnitIsUnit("target", "player"))
        and isTrue(UnitCanAssist("player", "target")) and not isTrue(UnitIsDeadOrGhost("target"))
end

-- Whether the target is someone the macro buffs: that, and a player unless Buff NPCs and Pets is
-- on. An NPC or a pet otherwise counts as no target, so the macro buffs you or your group.
local function friendlyTarget()
    return assistTarget() and internal.BuffsTarget(isPlayer("target"), module.db.smartBuffNPCs)
end

-- Your class's first buff you know, for the macro's icon when it has nothing to cast: the button
-- keeps that buff's icon under its red X instead of a question mark.
local function iconSpell()
    for _, entry in ipairs(BUFFS[playerClass] or {}) do
        local name = spellName(entry)
        if name and ranks and ranks[name] then
            return name
        end
    end
    return nil
end

-- With Recast In Combat: the buff a press in combat casts again when nothing is missing now, as
-- { cast, name }, or nil. Of your buffs that run out mid-fight that you know, the one with the
-- least time left (SmartBuffCombat.lua). Your auras are read now, out of combat.
local function combatChoice()
    if not module.db.smartBuffCombat then
        return nil
    end
    local auras = aurasOf("player")
    local candidates = {}
    for _, entry in ipairs(BUFFS[playerClass] or {}) do
        local name = entry.combat and spellName(entry)
        if name and ranks and ranks[name] then
            local aura = auras and auras[name]
            candidates[#candidates + 1] = { entry = entry, name = name, left = aura and aura.left or nil }
        end
    end
    local chosen = internal.CombatBuff(candidates)
    local cast = chosen and castText(chosen.name, "player")
    return cast and { cast = cast, name = chosen.name } or nil
end

-- The macro: the target's buff on a friendly target that can get one, else the fallback's (yours
-- on you, or with Buff Your Group one of the group's), else in combat `combat`'s (Recast In
-- Combat, only with no fallback). Each press clicks our button first, which says on screen why it
-- can't buff them.
local function body(target, fallback, combat)
    local click = "\n/click " .. BUTTON_NAME
    local inCombat = not fallback and combat and format("[combat,@player] %s", combat.cast)
    if target then
        return format("#showtooltip%s\n/cast [@target,help,nodead] %s%s", click, target,
            fallback and format("; [@%s] %s", fallback.unit, fallback.cast)
                or inCombat and "; " .. inCombat or "")
    end
    if fallback then
        return format("#showtooltip%s\n/cast [@%s] %s", click, fallback.unit, fallback.cast)
    end
    if inCombat then
        -- Its icon out of combat too, where the clause casts nothing.
        return format("#showtooltip %s%s\n/cast %s", combat.name, click, inCombat)
    end
    local icon = iconSpell()
    return (icon and format("#showtooltip %s", icon) or "#showtooltip") .. click
end

-- Says on screen why the macro can't buff your target (or you), when it's pressed.
local function explain()
    if not module.enabled then
        return
    end
    local own = written and written.self
    -- The fallback buffs someone in your group, not you: the messages say so.
    local group = own and written.selfUnit ~= "player"
    -- Only a friendly, living target is someone to buff. An enemy, a dead one, or none: the macro
    -- buffs you, so it says something only when you have everything.
    if givesOthers() and friendlyTarget() then
        local auras = aurasOf("target") -- nil in combat: then only "can't use them" is known
        local cast, _, blocked = pick("target", false, auras)
        if cast then
            return -- it buffs them
        end
        local name = UnitName("target")
        name = ns.IsText(name, true) and name or L.MACROS_SMARTBUFF_TARGET
        if blocked then -- the buff that suits them most, already on them
            local text = group and L.MACROS_SMARTBUFF_HAS_GROUP
                or own and L.MACROS_SMARTBUFF_HAS_SELF or L.MACROS_SMARTBUFF_HAS
            Frames.ErrorMessage(format(text, name, blocked))
            return
        end
        local text
        if pick("target", false, nil) then -- what they'd get if they had none of your buffs
            text = group and L.MACROS_SMARTBUFF_HAS_ALL_GROUP
                or own and L.MACROS_SMARTBUFF_HAS_ALL_SELF or L.MACROS_SMARTBUFF_HAS_ALL
        else
            text = group and L.MACROS_SMARTBUFF_CANT_GROUP
                or own and L.MACROS_SMARTBUFF_CANT_SELF or L.MACROS_SMARTBUFF_CANT
        end
        Frames.ErrorMessage(format(text, name))
    elseif not own and not (written and written.combat and InCombatLockdown()) then
        -- Recast In Combat's clause casts in combat; out of it, nothing is cast.
        Frames.ErrorMessage(buffsGroup() and L.MACROS_SMARTBUFF_NOTHING_GROUP
            or L.MACROS_SMARTBUFF_NOTHING)
    end
end

-- The Reminder Button ----------------------------------------------------------------------------

local holder -- hidden by the game in combat, so the button never needs hiding there
local reminder -- the secure button, made once
local editing = false -- Edit Mode is open: the button shows, to be placed
-- The buffs a right click hid: entry id -> the GetTime() it may show again. Never saved, and
-- forgotten when Reminder Button or Smart Buff turns off.
local dismissed = {}
local dismissTimer = Frames.Timer(module)

local function reminderOn()
    return module.enabled and module.db.smartBuffReminder
end

-- Whether Show When lets the button show now: in a party or raid, or alone.
local function reminderWanted()
    local when = module.db.smartBuffReminderWhen
    if when == "always" then
        return true
    end
    return (when == "group") == (IsInGroup() and true or false)
end

-- The buffs hidden now, as a set for pick's `skip` (nil with none), and the seconds until the first
-- of them may show again. Those whose time is up are forgotten.
local function hiddenBuffs()
    local now, set, soonest = GetTime(), nil, huge
    for id, back in pairs(dismissed) do
        if back <= now then
            dismissed[id] = nil
        else
            set = set or {}
            set[id] = true
            soonest = min(soonest, back - now)
        end
    end
    return set, soonest
end

-- Who `unit` is, for the button: "You", or their name in their class's color.
local function unitText(unit)
    if unit == "player" then
        return L.MACROS_SMARTBUFF_YOU
    end
    local name = UnitName(unit)
    if not ns.IsText(name, true) then
        return L.MACROS_SMARTBUFF_TARGET
    end
    local color = ns.Colors.Class(unit)
    return color and ns.Colors.Text(color, name) or name
end

-- The key that casts it, for the icon's corner: that of the action button holding the Smart Buff
-- macro, else one bound to a click on the macro's own button. As on action buttons: the game's
-- abbreviated text, or in short while Short Keybinds is on. Empty with none, or Key Label off.
local function keyText()
    if not module.db.smartBuffKey then
        return ""
    end
    local key = ns.ActionButtons.MacroKey(NAME) or GetBindingKey("CLICK " .. BUTTON_NAME .. ":LeftButton")
    if not key then
        return ""
    end
    local short = ns.Providers.Get("shortKeybinds") and ns.Keys.Short(key)
    return short or GetBindingText(key, nil, true)
end

-- What the button shows: the spell's icon, whom it's for over the spell's name, and with
-- Background on, the tooltip's box around them. It also sizes the secure button to the text, so
-- it runs only out of combat, from syncReminder.
local function drawFace(reminder)
    local choice = shown
    local face = reminder.face
    local icon = choice and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(choice.id)
    face.icon:SetTexture(readable(icon) and icon or SAMPLE_ICON)
    face.who:SetText(choice and unitText(choice.unit) or L.MACROS_SMARTBUFF_YOU)
    face.spell:SetText(choice and nameOf(choice.id) or L.MACROS_SMARTBUFF)
    face.key:SetText(keyText())
    for _, text in ipairs({ face.who, face.spell }) do
        ns.Fonts.Apply(text, nil, nil, module.db.smartBuffOutline, module.db.smartBuffSmooth)
    end
    -- It shows only with a buff to cast (or in Edit Mode), so its glow is on whenever it is.
    face.style:Set(module.db.smartBuffIconStyle, module.db.smartBuffGlow)
    face.style:Glow(true)
    reminder.box:SetShown(module.db.smartBuffBackground and true or false)
    Frames.StyleBox(reminder.box, module.db.smartBuffBorder, module.db.smartBuffOpacity,
        module.db.smartBuffBorderStyle, module.db.smartBuffBorderSize)
    local width = max(face.who:GetStringWidth(), face.spell:GetStringWidth())
    reminder:SetWidth(PAD + ICON_SIZE + GAP + width + PAD + 2)
end

local function drawReminder()
    drawFace(reminder)
end

local function placeReminder()
    if not reminder or InCombatLockdown() then
        return
    end
    reminder:SetScale(module.db.smartBuffScale / 100)
    ns.EditMode.Place(reminder, module.db.smartBuffX, module.db.smartBuffY)
end

local function onReminderEnter(self)
    self.face.style:SetHover(true)
    -- The sample on the module's page, with no buff to cast, has the button's name for the spell.
    if not shown and self == reminder then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if shown then
        GameTooltip:SetSpellByID(shown.id)
    else
        GameTooltip:SetText(L.MACROS_SMARTBUFF)
    end
    local minutes = module.db.smartBuffDismiss
    GameTooltip:AddLine(minutes >= DISMISS_RELOAD and L.MACROS_SMARTBUFF_DISMISS_HINT_RELOAD
        or format(ns.Text.Plural(L.MACROS_SMARTBUFF_DISMISS_HINT, minutes), minutes),
        GREEN_FONT_COLOR:GetRGB())
    GameTooltip:Show()
end

local function onReminderLeave(self)
    self.face.style:SetHover(false)
    GameTooltip:Hide()
end

local onReminderClick -- after refresh, which it calls
local dressReminder -- under buildReminder, which it draws for

-- The secure button, with two plain frames on it that take no clicks: the styled box
-- (Frames.StyledBox, drawn as Border Style says), and above it the face with the icon and text, since a child frame draws over its parent's regions.
local function buildReminder()
    holder = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    RegisterStateDriver(holder, "visibility", "[combat] hide; show")
    reminder = CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
    reminder:SetFrameStrata("MEDIUM")
    -- Down and up, so it acts on whichever the player's "Cast action keybinds on key down" says.
    reminder:RegisterForClicks("AnyUp", "AnyDown")
    -- Only the left button casts: a right click, with any modifier, finds "*type2" before "type",
    -- and "" (ATTRIBUTE_NOOP) there is no action (SecureTemplates.lua). PostClick, ours, sees it.
    reminder:SetAttribute("*type2", "")
    reminder:SetScript("PostClick", function(self, button, down)
        onReminderClick(self, button, down)
    end)
    dressReminder(reminder)
    reminder:SetScript("OnEnter", onReminderEnter)
    reminder:SetScript("OnLeave", onReminderLeave)
    reminder:Hide()
end

-- What a button is drawn with: the styled box, and above it the face with the icon and text. The
-- real button's, and the sample's on the module's page.
function dressReminder(reminder)
    reminder:SetSize(160, ICON_SIZE + 2 * PAD)
    local box = Frames.StyledBox(reminder)
    box:SetAllPoints(reminder)
    reminder.box = box
    local face = CreateFrame("Frame", nil, reminder)
    face:SetAllPoints(reminder)
    face:SetFrameLevel(box:GetFrameLevel() + 1)
    reminder.face = face
    face.icon = face:CreateTexture(nil, "ARTWORK")
    face.icon:SetSize(ICON_SIZE, ICON_SIZE)
    face.icon:SetPoint("LEFT", PAD, 0)
    -- The icon's frame art, highlight (shown from OnEnter, as the face isn't the button), and glow.
    face.style = ns.IconStyle.New(face, face.icon, ICON_SIZE)
    -- The key, as an action button shows its own: small and gray in the icon's top right corner,
    -- cut off at the icon's width, on the style's text frame over the art and glow.
    face.key = face.style.text:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
    face.key:SetPoint("TOPRIGHT", face.icon, "TOPRIGHT", -1, -2)
    face.key:SetSize(ICON_SIZE - 2, 10)
    face.key:SetJustifyH("RIGHT")
    face.key:SetWordWrap(false)
    ns.Keys.Label(face.key, 10) -- Keybind Text's size and look, or Text Style's
    -- Whom it's for in the game's gold (or their class color), and the spell under it in gray.
    face.who = face:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    face.who:SetPoint("TOPLEFT", face.icon, "TOPRIGHT", GAP, -1)
    face.spell = face:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    face.spell:SetPoint("BOTTOMLEFT", face.icon, "BOTTOMRIGHT", GAP, 2)
    face.spell:SetTextColor(unpack(ns.Colors.GRAY))
end

-- Smart Buff's preview, in its band: its Reminder Button, with the buff it would cast now or a
-- sample one, in the look its options give it. A click on it does nothing.
module.preview = {
    stage = "frame",
    build = function(parent)
        local sample = CreateFrame("Frame", nil, parent)
        dressReminder(sample)
        -- Hovered as the real one is: its highlight and its tooltip.
        sample:EnableMouse(true)
        sample:SetScript("OnEnter", onReminderEnter)
        sample:SetScript("OnLeave", onReminderLeave)
        return sample
    end,
    paint = function(stage)
        stage.sample:SetScale(module.db.smartBuffScale / 100)
        drawFace(stage.sample)
    end,
}

-- Puts what a press casts now on the button, out of combat: a macro of one /cast, as the Smart
-- Buff macro's, so its ranks read the same.
local function syncReminder()
    ns.AfterCombat(function()
        if not reminder then
            return
        end
        local choice = reminderOn() and shown or nil
        local text = choice and format("/cast [@%s] %s", choice.unit, choice.cast) or nil
        reminder:SetAttribute("type", text and "macro" or nil)
        reminder:SetAttribute("macrotext", text)
        drawReminder()
        reminder:SetShown(reminderOn() and (editing or choice ~= nil and reminderWanted()))
    end)
end

-- Text Style's change restyles the button's text, and its width follows (out of combat).
ns.Fonts.Follow(module, function()
    if reminder then
        syncReminder()
    end
end)

-- Edit Mode shows the button, with a question mark while nobody needs a buff, so it can be placed.
local function onEditMode(active)
    editing = active and true or false
    syncReminder()
end

-- The button made, placed, and given to Edit Mode, or taken from it, as Reminder Button says.
local function wantReminder()
    ns.AfterCombat(function()
        if reminderOn() then
            if not reminder then
                buildReminder()
            end
            placeReminder()
            ns.EditMode.Register(reminder, L.MACROS_SMARTBUFF_REMINDER, function(x, y)
                module.db.smartBuffX, module.db.smartBuffY = x, y
            end, {
                onChange = onEditMode,
                reset = function()
                    -- Forgotten: the default spot, today's or a later one.
                    module.db.smartBuffX, module.db.smartBuffY = nil, nil
                    placeReminder()
                end,
                scale = ns.EditMode.Scale(function() return module.db.smartBuffScale end,
                    function(value)
                        module.db.smartBuffScale = value
                        placeReminder()
                    end),
            })
        elseif reminder then
            ns.EditMode.Unregister(reminder)
            editing = false
        end
        syncReminder()
    end)
end

-- Refreshing the macro -----------------------------------------------------------------------------

local refresh

local function lookAgain(seconds)
    if seconds < huge then
        checkTimer:Start(seconds + 0.5, function() refresh() end)
    else
        checkTimer:Cancel()
    end
end

-- In combat: the macro can't change, so say when it now casts the wrong thing.
-- Only on a target change: auras can't be read, so a check for the same target would wrongly
-- count the buffs it already has as missing.
local function checkInCombat()
    if not written then
        return
    end
    local state
    if givesOthers() and friendlyTarget() then
        -- The macro casts its target buff on whoever is targeted now, or yours on you without one,
        -- so only a wrong buff for them is stale.
        local should = pick("target", false, nil)
        if should and should ~= (written.target or nil) then
            state = "stale"
            Frames.ErrorMessage(L.MACROS_SMARTBUFF_STALE)
        end
    elseif written.target and assistTarget() then
        -- An NPC or a pet left out: the macro's [@target,help,nodead] still casts the last
        -- target's buff on it, since no macro condition tells a player apart.
        state = "stale"
        Frames.ErrorMessage(L.MACROS_SMARTBUFF_STALE)
    end
    if not state and not written.target and not written.self and not written.combat then
        state = "none"
    end
    internal.Mark(NAME, state)
end

-- Recast In Combat: as combat begins, the red X of "nothing to cast" comes off a macro whose
-- [combat] clause now casts; PLAYER_REGEN_ENABLED's refresh puts it back.
module:OnWhile("smartBuffCombat", {
    PLAYER_REGEN_DISABLED = function()
        if written and written.combat and not written.target and not written.self then
            internal.Mark(NAME, nil)
        end
    end,
})

-- What a press casts, as { cast, unit, id, buff }: the target's buff (or nil) and the fallback's
-- (your missing pet, else yours, or with Buff Your Group the group's), the target's single cast,
-- and when the soonest buff runs low. `skip` as pick's, for the Reminder Button's hidden buffs.
local function choose(skip)
    local target, soonTarget, targetEntry = nil, huge, nil
    if givesOthers() and friendlyTarget() then
        local _
        target, soonTarget, _, targetEntry = pick("target", false, aurasOf("target"), nil, skip)
    end
    local own, soonOwn, _, ownEntry = pick("player", true, aurasOf("player"), nil, skip)
    local fallback = own and { cast = own, unit = "player", id = ownEntry.id, buff = ownEntry.id }
        or nil
    local targetChoice = target
        and { cast = target, unit = "target", id = targetEntry.id, buff = targetEntry.id } or nil
    local soonGroup = huge
    if buffsGroup() then
        local members, wideFor
        fallback, soonGroup, members, wideFor = planGroup(own, ownEntry, skip)
        targetChoice = target and wideForTarget(targetEntry, members, wideFor) or targetChoice
    end
    -- A missing pet comes before your buffs and the group's: a friendly target still goes first.
    fallback = petChoice(skip) or fallback
    return targetChoice, fallback, target, min(soonTarget or huge, soonOwn or huge, soonGroup)
end

function refresh(targetChanged)
    if not module.enabled or not playerClass then
        return
    end
    if InCombatLockdown() then
        if targetChanged then
            checkInCombat()
        end
        return
    end
    if not internal.Ready() then
        return
    end
    if not ranks then
        local complete
        ranks, complete = Spellbook.Ranks()
        incomplete = not complete
    end
    local targetChoice, fallback, target, soonest = choose(nil)
    if buffsGroup() then
        rangeTimer:Start(RANGE_RECHECK, function() refresh() end)
    else
        rangeTimer:Cancel()
    end
    local combat = not fallback and combatChoice() or nil
    local text = body(targetChoice and targetChoice.cast, fallback, combat)
    if internal.Write(NAME, text) then
        lastBody = text
        written = { target = target or false, self = fallback and fallback.cast or false,
            selfUnit = fallback and fallback.unit, combat = combat and combat.cast or false }
        internal.Mark(NAME, not (target or fallback) and "none" or nil)
    end
    -- The Reminder Button: the same, unless a right click hid that buff. Then the next one the
    -- macro would cast with every hidden buff left out, which the button's own macro casts.
    shown = targetChoice or fallback
    local hidden = reminder and shown and hiddenBuffs()
    if hidden and hidden[shown.buff] then
        local hiddenTarget, hiddenFallback, _, soonHidden = choose(hidden)
        shown = hiddenTarget or hiddenFallback
        soonest = min(soonest, soonHidden)
    end
    if reminder then
        syncReminder()
    end
    lookAgain(soonest)
end

-- The buffs hidden for their time, the first of them shown again when it's up (once combat ends,
-- in combat, by PLAYER_REGEN_ENABLED's refresh).
local function watchHidden()
    local set, soonest = hiddenBuffs()
    -- Only those hidden until the reload: nothing to wait for.
    if set and soonest < huge then
        dismissTimer:Start(soonest + 0.1, function()
            watchHidden()
            refresh()
        end)
    else
        dismissTimer:Cancel()
    end
end

-- A right click on the Reminder Button hides its buff, on the press's up only: it hears both.
-- Never in combat, where the game hides it.
function onReminderClick(self, button, down)
    if button ~= "RightButton" or down or not shown or not reminderOn() or InCombatLockdown() then
        return
    end
    local minutes = module.db.smartBuffDismiss
    dismissed[shown.buff] = minutes >= DISMISS_RELOAD and huge or GetTime() + minutes * 60
    watchHidden()
    refresh()
    -- The tooltip follows: the next buff's, or none with nothing left to show.
    if GameTooltip:IsOwned(self) then
        if shown then
            onReminderEnter(self)
        else
            GameTooltip:Hide()
        end
    end
end

local function forgetHidden()
    dismissed = {}
    dismissTimer:Cancel()
end

local queue = Frames.Coalesce(refresh, DELAY, module)

-- Slots change in bursts (a stance, a drag), and only the button's key text cares.
local keyChanged = Frames.Coalesce(function()
    if reminder and module.db.smartBuffKey then
        syncReminder()
    end
end, 0.2, module)

-- Deleted or edited by hand: made again. Our own EditMacro fires this too, and needs nothing.
local function onMacros()
    if not (lastBody and internal.Holds(NAME, lastBody)) then
        queue()
    end
end

local function onTarget()
    if InCombatLockdown() then
        refresh(true) -- the warning has to come with the target, not after a wait
    else
        queue()
    end
end

local AURA_UNITS = { "player", "target" }

local function onAura()
    queue()
end

local function onSpells()
    ranks = nil
    queue()
end

local function onLoaded()
    if incomplete then
        ranks = nil
        queue()
    end
end

-- Summon Your Pet: what the game tells of your pet.

-- A pet came out or went away. Out: whatever was learned of it being gone is over.
local function onPet()
    if isTrue(UnitExists("pet")) then
        local state = petState()
        state.dismissed = nil
        if playerClass == "HUNTER" then
            state.hasPet = true
            petDead = isTrue(UnitIsDead("pet"))
        end
    end
    queue()
end

-- The summon you cast is the one remembered; Dismiss Pet is a dismiss on purpose.
local function onPetCast(_, _, _, spellID)
    if not ns.IsNumber(spellID) then
        return
    end
    local class, state = PETS[playerClass], petState()
    if spellID == class.dismiss then
        state.dismissed = true
    elseif spellID == class.revive then
        petDead = false
    else
        for _, id in ipairs(class.demons or {}) do
            if id == spellID then
                state.demon = id
            end
        end
    end
    queue()
end

-- The pet frame's Dismiss for a Warlock's demon (UnitPopupPetDismissButtonMixin: PetDismiss, or
-- Dismiss Pet's cast for a Hunter, heard above).
local function onPetDismiss()
    petState().dismissed = true
    queue()
end

-- Abandoned: a Hunter has no pet until one is seen out again.
local function onPetAbandon()
    local state = petState()
    state.dismissed = nil
    if playerClass == "HUNTER" then
        state.hasPet = false
    end
    queue()
end

-- The game's own red errors when Call Pet or Revive Pet fails, in the player's language
-- (GlobalStrings, wowf build 1.60.1.71139): the pet is dead, there's none to call, or it isn't dead.
local function onPetError(_, _, message)
    if playerClass ~= "HUNTER" or not (ns.IsText(message, true)) then
        return
    end
    if message == PETTAME_DEAD or message == ERR_PET_SPELL_DEAD
        or message == SPELL_FAILED_CUSTOM_ERROR_63 then
        petDead = true
    elseif message == PETTAME_NOTDEAD then
        petDead = false
    elseif message == PETTAME_NOPETAVAILABLE then
        petState().hasPet = false
    else
        return
    end
    queue()
end

-- When you can't have a pet out: dead, mounted, on a flight, in a vehicle. And a Warlock's Soul
-- Shards, which pay for a demon.
local PET_EVENTS = { "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_MOUNT_DISPLAY_CHANGED",
    "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE",
    "PLAYER_ENTERING_WORLD" }
local settleTimer = Frames.Timer(module)

-- Each of those gives the pet a moment to come back by itself before it's asked for, and looks
-- again once that's over.
local function onPetBusy()
    petSettle = GetTime() + PET_SETTLE
    settleTimer:Start(PET_SETTLE + 0.1, function() refresh() end)
    queue()
end

local function watchPet(self)
    if not PETS[playerClass] then
        return
    end
    onPetBusy() -- at login, the pet comes out a moment after you
    self:OnUnit("UNIT_PET", { "player" }, onPet)
    self:OnUnit("UNIT_SPELLCAST_SUCCEEDED", { "player" }, onPetCast)
    self:On("UI_ERROR_MESSAGE", onPetError)
    self:Hook("PetDismiss", onPetDismiss)
    self:Hook("PetAbandon", onPetAbandon)
    for _, event in ipairs(PET_EVENTS) do
        if ns.HasEvent(event) then
            self:On(event, onPetBusy)
        end
    end
    if playerClass == "WARLOCK" then
        self:On("BAG_UPDATE_DELAYED", queue)
    end
end

-- With Buff Your Group: the group's auras and members coming back online. Slower to settle than
-- your own, since a raid's auras change all the time. Members joining and leaving, and who is
-- marked a tank, are heard either way: Tank Buffs' "you with no tank" hangs on them.
local queueGroup = Frames.Coalesce(refresh, GROUP_DELAY, module)

local function onRoster()
    queueGroup()
end

local function onGroupAura(_, unit)
    -- Unfiltered, so the unit token itself is checked: a party or raid member's, not yours.
    if ns.IsText(unit, true) and (unit:sub(1, 5) == "party" or unit:sub(1, 4) == "raid") then
        queueGroup()
    end
end

module:OnWhile("smartBuffGroup", {
    UNIT_AURA = onGroupAura,
    UNIT_CONNECTION = queueGroup,
})

function module:OnReady()
    queue()
end

function module:OnEnable()
    if not (Spellbook.Available() and C_Spell.GetSpellName) then
        return
    end
    -- Now, not once it's written: turned off and on in combat, the delete waiting for combat to end
    -- would otherwise empty the macro's action bar slots.
    internal.Want(NAME)
    playerClass = classOf("player")
    ranks, written, lastBody = nil, nil, nil
    -- A plain button, not a secure one: it only shows text, so a click in combat is fine, and the
    -- /cast after it in the macro still works. Made once; it does nothing while the part is off.
    if not button then
        button = CreateFrame("Button", BUTTON_NAME)
        button:SetScript("OnClick", explain)
    end
    self:On("PLAYER_TARGET_CHANGED", onTarget)
    self:OnUnit("UNIT_AURA", AURA_UNITS, onAura)
    self:OnUnit("UNIT_LEVEL", AURA_UNITS, onAura)
    self:On("SPELLS_CHANGED", onSpells)
    self:On("LEARNED_SPELL_IN_SKILL_LINE", onSpells)
    self:On("PLAYER_LEVEL_UP", onSpells)
    self:On("SPELL_DATA_LOAD_RESULT", onLoaded)
    self:On("PLAYER_REGEN_ENABLED", queue)
    self:On("UPDATE_MACROS", onMacros)
    -- The key on the Reminder Button: rebound, or the macro moved to another action button.
    self:On("UPDATE_BINDINGS", keyChanged)
    self:On("ACTIONBAR_SLOT_CHANGED", keyChanged)
    if ns.HasEvent("TRAIT_CONFIG_UPDATED") then
        self:On("TRAIT_CONFIG_UPDATED", queue)
    end
    -- A raid's Main Tank is set with a roster update; a role has its own event.
    self:On("GROUP_ROSTER_UPDATE", onRoster)
    if ns.HasEvent("PLAYER_ROLES_ASSIGNED") then
        self:On("PLAYER_ROLES_ASSIGNED", onRoster)
    end
    watchPet(self)
    wantReminder()
    queue()
end

function module:OnDisable()
    written, ranks, lastBody, shown = nil, nil, nil, nil
    forgetHidden()
    internal.Delete(NAME)
    wantReminder()
end

function module:OnOptionChanged(key)
    if key == "smartBuffReminder" then
        forgetHidden()
        wantReminder()
        queue()
    elseif key == "smartBuffBackground" or key == "smartBuffBorder" or key == "smartBuffOpacity"
        or key == "smartBuffBorderStyle" or key == "smartBuffBorderSize"
        or key == "smartBuffKey" or key == "smartBuffReminderWhen"
        or key == "smartBuffIconStyle" or key == "smartBuffGlow"
        or key == "smartBuffOutline" or key == "smartBuffSmooth" then
        if reminder then
            syncReminder()
        end
    elseif key == "smartBuffScale" then
        -- Set on the Settings page; Edit Mode's slider places it by itself.
        if reminder then
            placeReminder()
        end
    elseif key == "smartBuffRecast" or key == "smartBuffGroup" or key == "smartBuffWide"
        or key == "smartBuffWideMin" or key == "smartBuffTanks" or key == "smartBuffNPCs"
        or key == "smartBuffPet" or key == "smartBuffCombat" then
        queue()
    end
end

-- Why Summon Your Pet casts nothing, for /fpp buffs.
local PET_WHY = {
    off = L.MACROS_SMARTBUFF_DIAG_PET_OFF,
    out = L.MACROS_SMARTBUFF_DIAG_PET_OUT,
    busy = L.MACROS_SMARTBUFF_DIAG_PET_BUSY,
    dismissed = L.MACROS_SMARTBUFF_DIAG_PET_DISMISSED,
    none = L.MACROS_SMARTBUFF_DIAG_PET_NONE,
    unknown = L.MACROS_SMARTBUFF_DIAG_PET_UNKNOWN,
}

-- /fpp buffs: how Smart Buff judges your friendly target (or you), to find why it picks what it does.
ns.AddCommand("buffs", "", L.MACROS_SMARTBUFF_COMMAND, function()
    if not (module.enabled and playerClass) then
        ns.Print(L.MACROS_SMARTBUFF_DIAG_OFF)
        return
    end
    if not ranks then
        ranks = Spellbook.Ranks()
    end
    local unit = givesOthers() and friendlyTarget() and "target" or "player"
    local isSelf = unit == "player"
    local auras = aurasOf(unit)
    local trace = {}
    pick(unit, isSelf, auras, trace)
    local name = UnitName(unit)
    name = ns.IsText(name, true) and name or unit
    ns.Print(format(L.MACROS_SMARTBUFF_DIAG_UNIT, name, classOf(unit) or "?", trace.kind or "?",
        trace.mana and L.MACROS_SMARTBUFF_DIAG_MANA or L.MACROS_SMARTBUFF_DIAG_NO_MANA))
    for _, line in ipairs(trace) do
        local state = line.matched
            and format(line.mine and L.MACROS_SMARTBUFF_DIAG_HAS_MINE or L.MACROS_SMARTBUFF_DIAG_HAS,
                line.matched)
            or line.notFor and L.MACROS_SMARTBUFF_DIAG_NOT_FOR
            or L.MACROS_SMARTBUFF_DIAG_MISSING
        ns.Print(format(L.MACROS_SMARTBUFF_DIAG_BUFF, line.name,
            line.low and L.MACROS_SMARTBUFF_DIAG_TOO_LOW
                or line.rank == 0 and L.MACROS_SMARTBUFF_DIAG_NO_RANKS
                or line.rank and format(L.MACROS_SMARTBUFF_DIAG_RANK, line.rank)
                or L.MACROS_SMARTBUFF_DIAG_UNKNOWN,
            line.suits and L.MACROS_SMARTBUFF_DIAG_SUITS or L.MACROS_SMARTBUFF_DIAG_FALLBACK, state))
    end
    for group, held in pairs(trace.full or {}) do
        -- Yours that doesn't suit them is replaced only when the macro casts something now.
        local text = held.suits and L.MACROS_SMARTBUFF_DIAG_FULL
            or trace.cast and L.MACROS_SMARTBUFF_DIAG_REPLACE or L.MACROS_SMARTBUFF_DIAG_KEEP
        ns.Print(format(text, group, held.name))
    end
    ns.Print(format(L.MACROS_SMARTBUFF_DIAG_CASTS, trace.cast or L.MACROS_SMARTBUFF_DIAG_NOTHING))
    if PETS[playerClass] then
        local pet, why = petChoice(nil)
        ns.Print(format(L.MACROS_SMARTBUFF_DIAG_PET, pet and pet.cast or PET_WHY[why] or tostring(why)))
    end
    if not auras then
        ns.Print(L.MACROS_SMARTBUFF_DIAG_NO_AURAS)
        return
    end
    local names = {}
    for aura in pairs(auras) do
        names[#names + 1] = aura
    end
    sort(names)
    ns.Print(format(L.MACROS_SMARTBUFF_DIAG_AURAS, #names > 0 and concat(names, ", ")
        or L.MACROS_SMARTBUFF_DIAG_NOTHING))
end, "Macros")

macros.actions[#macros.actions + 1] = {
    name = L.MACROS_SMARTBUFF_PICKUP, button = L.MACROS_PICKUP_BUTTON,
    description = L.MACROS_SMARTBUFF_PICKUP_DESC, section = module.section, -- atop the part's rows
    fn = function()
        internal.Pickup(NAME, function()
            ranks = nil
            refresh()
        end)
    end,
}
