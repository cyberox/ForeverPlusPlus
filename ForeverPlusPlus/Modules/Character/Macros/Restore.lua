-- Macros' Health and Mana: two macros, Health and Mana, that use the best item in your bags for
-- each, as Lib/Consumables.lua picks it. In combat: a healthstone (or mana gem), then a potion;
-- out of combat: a Mage's conjured food (or water), then plain food or drink, never one that makes
-- you Well Fed. Each is the strongest your level can use.
--
-- A macro can't change in combat, so the switch is in the macro itself:
--
--   #showtooltip
--   /use [combat] item:STONE; item:FOOD
--   /use [combat] item:POTION
--
-- A press in combat tries the stone, then the potion. The two are on cooldowns of their own (the
-- client's tables give potions one category and healthstones, mana gems, and a few roots
-- another), so a stone used up or cooling down leaves the potion to the second line. #showtooltip
-- shows the first line's item, so the button keeps showing the stone after it's used. Whether one
-- press of the two lines uses a ready stone and a ready potion together is Unverified.
--
-- Potion After the Stone (off by default) writes the two as a sequence instead:
--
--   #showtooltip
--   /castsequence [combat] reset=combat item:STONE, item:POTION
--   /use [nocombat] item:FOOD
--
-- One press uses the stone, the next the potion, and the button shows the one the next press
-- uses; the sequence starts over when combat ends. A sequence only moves on when its item is
-- used, so a stone still cooling down (another gem on the shared cooldown) would hold it up: a
-- rewrite while the stone cools leaves it out, potion alone, and writes it back once it's ready.
--
-- Conjure When Out (off by default, Mages only): with nothing at all to eat (or drink) in the
-- bags, the out-of-combat line casts the best rank of Conjure Food (or Conjure Water) you know
-- instead, so the same button makes some and, once the bags change, eats it:
--
--   /use [combat] item:STONE; Conjure Water(Rank 7)
--
-- (/use casts a spell as /cast does.) Only when there's nothing to use: bought or cooked food in
-- the bags is still eaten first, and the combat lines never change.
--
-- The macro is rewritten out of combat whenever the bags or your level change (and, with Conjure
-- When Out, the spells you know); a change in combat waits for it to end. With nothing to use,
-- its buttons show a red X. The Mana macro uses nothing on a character without mana.
local _, ns = ...

local ipairs, format, concat = ipairs, string.format, table.concat
local UnitLevel, UnitPowerMax, UnitClass, Enum, GetTime = UnitLevel, UnitPowerMax, UnitClass, Enum, GetTime
local C_Container, C_Spell = C_Container, C_Spell

local L = ns.L
local Consumables = ns.Consumables
local Spellbook = ns.Spellbook

-- Conjure When Out's spells by each macro's stat, as their first rank: Classic's IDs, which build
-- 1.60.1.71139's SkillLineAbility keeps for a Mage (Lib/Generated/ClassSpells.lua). Every rank
-- shares the name, so the rank you know is found in the spellbook by the name the game gives.
local CONJURE = {
    health = ns.GameData.Spell(587, "Conjure Food"),
    mana = ns.GameData.Spell(5504, "Conjure Water"),
}

local macros = ns.modules.Macros
local internal = macros.internal
local module = macros:NewPart({
    key = "restore", name = L.MACROS_RESTORE, description = L.MACROS_RESTORE_DESC,
    section = L.MACROS_RESTORE, added = "1.10.0",
}, {
    restore = false,
    restoreHealth = true, -- keep the Health macro
    restoreMana = true, -- keep the Mana macro
    restoreStones = true, -- a healthstone or mana gem before a potion in combat
    restoreSequence = false, -- the stone on one press, the potion on the next
    restoreConjured = true, -- a Mage's food or water before any other out of combat
    restoreConjure = false, -- a Mage with nothing to eat or drink conjures some out of combat
})

local function isMage()
    local _, class = UnitClass("player")
    return ns.IsText(class) and class == "MAGE"
end

module:AddOptions({
    { key = "restoreHealth", name = L.MACROS_RESTORE_HEALTH, description = L.MACROS_RESTORE_HEALTH_DESC },
    { key = "restoreMana", name = L.MACROS_RESTORE_MANA, description = L.MACROS_RESTORE_MANA_DESC },
    { key = "restoreStones", name = L.MACROS_RESTORE_STONES, description = L.MACROS_RESTORE_STONES_DESC },
    {
        key = "restoreSequence", name = L.MACROS_RESTORE_SEQUENCE,
        description = L.MACROS_RESTORE_SEQUENCE_DESC, requires = "restoreStones", added = "2.0.0",
    },
    {
        key = "restoreConjured", name = L.MACROS_RESTORE_CONJURED,
        description = L.MACROS_RESTORE_CONJURED_DESC,
    },
    {
        key = "restoreConjure", name = L.MACROS_RESTORE_CONJURE,
        description = L.MACROS_RESTORE_CONJURE_DESC, available = isMage, needs = L.SETTINGS_NEEDS_CLASS,
        added = "2.0.0",
    },
})

local DELAY = 0.2 -- seconds for a burst of bag changes to settle
-- Each macro: what it gives back, its name (at most 16 letters), and the option that keeps it.
local MACROS = {
    { stat = "health", name = L.MACROS_RESTORE_HEALTH_MACRO, key = "restoreHealth" },
    { stat = "mana", name = L.MACROS_RESTORE_MANA_MACRO, key = "restoreMana" },
}

local MIN_COOLDOWN = 2 -- seconds; shorter is the global cooldown, not the stone's own
local written = {} -- macro name -> the text refresh last wrote, so our own edit's UPDATE_MACROS passes
local levelSeen = 0 -- PLAYER_LEVEL_UP's level, which UnitLevel can lag behind
local ready = ns.Frames.Timer(module) -- a rewrite once a cooling stone is ready

-- The seconds until an item's cooldown is over, or nil when it isn't cooling down (or can't be
-- read).
local function cooldownLeft(itemID)
    if not (C_Container and C_Container.GetItemCooldown) then
        return nil
    end
    local start, duration, enable = C_Container.GetItemCooldown(itemID)
    if not (ns.IsNumber(start) and ns.IsNumber(duration) and ns.IsReadable(enable))
        or enable == 0 or enable == false or start <= 0 or duration <= MIN_COOLDOWN then
        return nil
    end
    local left = start + duration - GetTime()
    return left > 0 and left or nil
end

-- Whether you have mana at all. A Druid in a form still has it. Unknown (secret) counts as yes:
-- the macro then only finds nothing to use.
local function hasMana()
    local mana = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
    local most = UnitPowerMax("player", mana)
    return not (ns.IsNumber(most) and most == 0)
end

local function level()
    local now = UnitLevel("player")
    now = ns.IsNumber(now) and now or 0
    return now > levelSeen and now or levelSeen
end

-- What a line uses: an item, or Conjure When Out's spell.
local function use(entry)
    return entry.cast or "item:" .. entry.id
end

local spellsLoading = false -- the last spellbook read found spell data still loading

-- Conjure When Out's spell for `stat` at the best rank you know, as `{ cast }` for the macro, or
-- nil when you know none. `ranks` is the spellbook (Spellbook.Ranks), read once a refresh.
local function conjure(stat, ranks)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(CONJURE[stat])
    if not ns.IsText(name, true) then
        spellsLoading = true
        return nil
    end
    local list = ranks[name]
    local best = list and list[#list]
    if not best then
        return nil
    end
    -- A spell without ranks is cast by its name alone, as Smart Buff does.
    local cast = best.rank > 0 and best.subtext ~= "" and format("%s(%s)", name, best.subtext) or name
    return { cast = cast, kind = "conjure" }
end

-- The macro's text: in combat `first` then `second` (with `sequence`, one a press), out of combat
-- `rest`. Well under the game's 255 letters: three IDs and the conditions.
local function body(first, second, rest, sequence)
    local lines = { "#showtooltip" }
    if sequence and first and second then
        lines[#lines + 1] = format("/castsequence [combat] reset=combat %s, %s", use(first), use(second))
        if rest then
            lines[#lines + 1] = "/use [nocombat] " .. use(rest)
        end
        return concat(lines, "\n")
    end
    if first and rest then
        lines[#lines + 1] = format("/use [combat] %s; %s", use(first), use(rest))
    elseif first then
        lines[#lines + 1] = "/use [combat] " .. use(first)
    elseif rest then
        lines[#lines + 1] = "/use [nocombat] " .. use(rest)
    end
    if second then
        lines[#lines + 1] = "/use [combat] " .. use(second)
    end
    return concat(lines, "\n")
end

local function refresh()
    if not module.enabled or not internal.Ready() then
        return
    end
    local db = module.db
    local items = Consumables.InBags()
    local options = { stones = db.restoreStones, conjured = db.restoreConjured }
    local sequence = db.restoreStones and db.restoreSequence
    local canConjure = db.restoreConjure and isMage() and Spellbook.Available()
    local ranks
    spellsLoading = false
    local soonest
    for _, macro in ipairs(MACROS) do
        if db[macro.key] then
            internal.Want(macro.name)
            local first, second, rest
            if macro.stat == "health" or hasMana() then
                first, second, rest = Consumables.Plan(items, macro.stat, level(), options)
                if not rest and canConjure then
                    if not ranks then
                        local complete
                        ranks, complete = Spellbook.Ranks()
                        spellsLoading = spellsLoading or not complete
                    end
                    rest = conjure(macro.stat, ranks)
                end
            end
            -- A cooling stone would hold the sequence up: the potion alone until it's ready.
            local wait = sequence and first and first.kind == "stone" and cooldownLeft(first.id)
            if wait then
                first, second = second, nil
                soonest = soonest and soonest < wait and soonest or wait
            end
            local text = body(first, second, rest, sequence)
            if internal.Write(macro.name, text) then
                written[macro.name] = text
                internal.Mark(macro.name, not (first or second or rest) and "none" or nil)
            end
        end
    end
    if soonest then
        ready:Start(soonest + 0.5, refresh)
    end
end

local queue = ns.Frames.Coalesce(refresh, DELAY, module)

-- A spell's data arrived: read again only when the last read was missing some.
local function onSpellData()
    if spellsLoading then
        queue()
    end
end

-- Conjure When Out: a new rank learned, or the spellbook changed.
local function onSpells()
    queue()
end

module:OnWhile("restoreConjure", {
    SPELLS_CHANGED = onSpells,
    LEARNED_SPELL_IN_SKILL_LINE = onSpells,
    SPELL_DATA_LOAD_RESULT = onSpellData,
})

-- Deleted or edited by hand: made again. Our own EditMacro fires this too, and needs nothing.
local function onMacros()
    for _, macro in ipairs(MACROS) do
        local text = written[macro.name]
        if module.db[macro.key] and not (text and internal.Holds(macro.name, text)) then
            queue()
            return
        end
    end
end

local function onLevel(_, newLevel)
    if ns.IsNumber(newLevel) then
        levelSeen = newLevel
    end
    queue()
end

function module:OnReady()
    queue()
end

function module:OnEnable()
    written, levelSeen = {}, 0
    -- Now, not once written: turned off and on in combat, the delete waiting for combat to end
    -- would otherwise empty the macros' action bar slots.
    for _, macro in ipairs(MACROS) do
        if self.db[macro.key] then
            internal.Want(macro.name)
        end
    end
    self:On("BAG_UPDATE_DELAYED", queue)
    self:On("PLAYER_LEVEL_UP", onLevel)
    self:On("PLAYER_REGEN_ENABLED", queue)
    self:On("UPDATE_MACROS", onMacros)
    queue()
end

function module:OnDisable()
    written = {}
    for _, macro in ipairs(MACROS) do
        internal.Delete(macro.name)
    end
end

function module:OnOptionChanged(key)
    for _, macro in ipairs(MACROS) do
        if key == macro.key then
            if self.db[key] then
                internal.Want(macro.name)
            else
                written[macro.name] = nil
                internal.Delete(macro.name)
            end
        end
    end
    queue()
end

for _, macro in ipairs(MACROS) do
    macros.actions[#macros.actions + 1] = {
        name = macro.stat == "health" and L.MACROS_RESTORE_HEALTH or L.MACROS_RESTORE_MANA,
        button = L.MACROS_PICKUP_BUTTON,
        description = macro.stat == "health" and L.MACROS_RESTORE_HEALTH_PICKUP_DESC
            or L.MACROS_RESTORE_MANA_PICKUP_DESC,
        section = module.section, -- atop the part's rows
        fn = function()
            internal.Pickup(macro.name, refresh)
        end,
    }
end
