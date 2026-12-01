-- The class spells a trainer teaches, for the player as they are: available now, coming at a later
-- level, and already known. The spells are the generated Lib/Generated/ClassSpells.lua with
-- Data/TrainerSpells.lua laid over it (left out, taught by quests, sold from another skill line).
--
-- No client table has a trainer's prices, so costs are learned: while a class trainer's window is
-- open, `ReadTrainer` keeps what each of the player's class spells costs there, for every
-- character, in an ns.GameData set. What's kept is the cost the window shows, which takes off any
-- discount the player's reputation earns (10% at Honored on Forever), so another character can
-- see a slightly different price. A spell Data/TrainerSpells.lua leaves out that a trainer turns
-- out to sell is put back the same way.
--
-- Probes: GetTrainerServiceInfo, GetTrainerServiceCost, and C_TooltipInfo.GetTrainerService are
-- what What's Training reads Forever's trainer window with (its Forever/Trainer.lua); a client
-- without one learns nothing, and the lists still work without costs.
local _, ns = ...

local pairs, ipairs, type, sort, select = pairs, ipairs, type, table.sort, select
local UnitClass, UnitRace, UnitLevel, UnitFactionGroup = UnitClass, UnitRace, UnitLevel, UnitFactionGroup
local GetNumTrainerServices, GetTrainerServiceInfo = GetNumTrainerServices, GetTrainerServiceInfo
local GetTrainerServiceCost, IsTradeskillTrainer = GetTrainerServiceCost, IsTradeskillTrainer
local C_Trainer, C_TooltipInfo, Enum = C_Trainer, C_TooltipInfo, Enum

local TrainerSpells = {}
ns.TrainerSpells = TrainerSpells

local generated = ns.TableData and ns.TableData.classSpells or {}
local hand = ns.Data and ns.Data.TrainerSpells or {}

-- Every class's left-out spells as one set, so Self Test checks them and a trainer that sells one
-- puts it back (learned false).
local leftOutSeed = {}
for _, lists in pairs(hand) do
    for id in pairs(lists.notSold or {}) do
        leftOutSeed[id] = true
    end
end
local LEFT_OUT = ns.GameData.New("trainerSpellsLeftOut", leftOutSeed,
    { kind = "spell", label = "Trainer Spells left out" })
-- Spell ID -> copper, as a class trainer's window showed it.
local COSTS = ns.GameData.New("trainerCosts", {}, { label = "Trainer costs" })

local cache = {} -- class -> the list Spells made, until something is learned

---The spells a class's trainers teach, in level order: each { id, level, rank, after, talent,
---faction, races, quest }. Generated, less what Data/TrainerSpells.lua leaves out, with its quests
---marked, its levels fixed, and its spells from other skill lines added.
---@param class string a class token, such as "MAGE"
---@return table[] spells shared: don't change them
function TrainerSpells.Spells(class)
    if cache[class] then
        return cache[class]
    end
    local lists = hand[class] or {}
    local quest, levels, follows = lists.quest or {}, lists.level or {}, lists.follows or {}
    local rows = generated[class] or {}
    local afterOf = {}
    for _, row in ipairs(rows) do
        afterOf[row[1]] = row.after
    end
    -- The rank a spell follows, passing over left-out ones: Lightning Shield's effect ranks sit
    -- between its own, and knowing rank 4 must still outrank 1 to 3.
    local function previous(id)
        local after, steps = afterOf[id], 0
        while after and LEFT_OUT:Get(after) and steps < 50 do
            after, steps = afterOf[after], steps + 1
        end
        return after
    end
    local list = {}
    for _, row in ipairs(rows) do
        local id = row[1]
        if not LEFT_OUT:Get(id) then
            list[#list + 1] = {
                id = id, level = levels[id] or row[2], rank = row.rank, after = previous(id) or follows[id],
                talent = row.talent, faction = row.faction, races = row.races, quest = quest[id] or nil,
            }
        end
    end
    for _, extra in ipairs(lists.extra or {}) do
        list[#list + 1] = { id = extra[1], level = extra[2], quest = quest[extra[1]] or nil }
    end
    sort(list, function(a, b)
        if a.level ~= b.level then
            return a.level < b.level
        end
        return a.id < b.id
    end)
    cache[class] = list
    return list
end

-- Whether a spell is the player's own race's and faction's.
local function forPlayer(spell, player)
    if spell.faction and spell.faction ~= player.faction then
        return false
    end
    if spell.races then
        for _, race in ipairs(spell.races) do
            if race == player.race then
                return true
            end
        end
        return false
    end
    return true
end

---The spells in three sets for a player: `available` (their level or under, not known), `upcoming`
---(a higher level), and `known`. Each entry is { id, level, rank, quest, cost, outranked }, in level
---order. A spell a talent gates is listed only once the talent is known. A spell is outranked
---when a later rank of it (or the spell that replaces it, Dire Bear Form) is known: a known one is
---marked `outranked`, and one not known is left out, since nothing needs it any more.
---@param class string
---@param player { level: number, race: number?, faction: string? }
---@param isKnown fun(id: number): boolean
---@return { available: table[], upcoming: table[], known: table[] }
function TrainerSpells.List(class, player, isKnown)
    local spells = {}
    for _, spell in ipairs(TrainerSpells.Spells(class)) do
        if forPlayer(spell, player) then
            spells[#spells + 1] = spell
        end
    end
    local known, outranked = {}, {}
    for _, spell in ipairs(spells) do
        if isKnown(spell.id) then
            known[spell.id] = true
        end
    end
    -- What each spell follows, to walk back from each known one.
    local before = {}
    for _, spell in ipairs(spells) do
        if spell.after then
            before[spell.id] = spell.after
        end
    end
    for id in pairs(known) do
        local previous, steps = before[id], 0
        while previous and not outranked[previous] and steps < 50 do
            outranked[previous] = true
            previous, steps = before[previous], steps + 1
        end
    end
    local sets = { available = {}, upcoming = {}, known = {} }
    for _, spell in ipairs(spells) do
        local entry = {
            id = spell.id, level = spell.level, rank = spell.rank, quest = spell.quest,
            cost = not spell.quest and COSTS:Get(spell.id) or nil, outranked = outranked[spell.id] or nil,
        }
        if known[spell.id] then
            local list = sets.known
            list[#list + 1] = entry
        elseif not outranked[spell.id] and not (spell.talent and not isKnown(spell.talent)) then
            local list = spell.level <= player.level and sets.available or sets.upcoming
            list[#list + 1] = entry
        end
    end
    return sets
end

---What a list of entries costs together, and whether every cost in it is known (a quest's costs
---nothing).
---@param entries table[]
---@return number copper
---@return boolean complete
function TrainerSpells.Total(entries)
    local total, complete = 0, true
    for _, entry in ipairs(entries) do
        if entry.cost then
            total = total + entry.cost
        elseif not entry.quest then
            complete = false
        end
    end
    return total, complete
end

---What a spell costs at a trainer, as last seen, or nil.
---@param id number
---@return number?
function TrainerSpells.Cost(id)
    return COSTS:Get(id)
end

-- Every spell a class's trainer may list: the generated ones (left out or not) and the extras.
local function classSpellIDs(class)
    local ids = {}
    for _, row in ipairs(generated[class] or {}) do
        ids[row[1]] = true
    end
    for _, extra in ipairs((hand[class] or {}).extra or {}) do
        ids[extra[1]] = true
    end
    return ids
end

---Keeps what a trainer showed: `rows` is { { id = spell ID, cost = copper }, ... }. Only the
---class's own spells are kept, and a left-out one a trainer sells is put back.
---@param class string
---@param rows table[]
---@return boolean changed whether a cost or a list changed
function TrainerSpells.Record(class, rows)
    local ids, changed = classSpellIDs(class), false
    for _, row in ipairs(rows) do
        local id, cost = row.id, row.cost
        if type(id) == "number" and ids[id] then
            if type(cost) == "number" and cost >= 0 and COSTS:Learn(id, cost) then
                changed = true
            end
            if LEFT_OUT:Get(id) then
                LEFT_OUT:Learn(id, false)
                cache[class] = nil
                changed = true
            end
        end
    end
    return changed
end

-- Whether the open trainer is a class trainer: not a profession's or a pet's. Probes.
local function classTrainer()
    if IsTradeskillTrainer and IsTradeskillTrainer() then
        return false
    end
    local general = Enum and Enum.TrainerType and Enum.TrainerType.General
    if general ~= nil and C_Trainer and C_Trainer.GetTrainerType then
        return C_Trainer.GetTrainerType() == general
    end
    return true
end

---Reads the open trainer window and keeps the player's class spells' costs (Record). Does nothing
---when it isn't a class trainer or the client lacks a call it needs.
---@return boolean changed
function TrainerSpells.ReadTrainer()
    if not (GetNumTrainerServices and GetTrainerServiceInfo and GetTrainerServiceCost and C_TooltipInfo
        and C_TooltipInfo.GetTrainerService) or not classTrainer() then
        return false
    end
    local class = select(2, UnitClass("player"))
    if not class then
        return false
    end
    local rows = {}
    for index = 1, GetNumTrainerServices() or 0 do
        local name, kind = GetTrainerServiceInfo(index)
        if name and kind ~= "header" then
            ---@type table?
            local data = C_TooltipInfo.GetTrainerService(index)
            local id = data and data.id
            if ns.IsNumber(id) then
                local cost = GetTrainerServiceCost(index)
                rows[#rows + 1] = { id = id, cost = ns.IsNumber(cost) and cost or nil }
            end
        end
    end
    return TrainerSpells.Record(class, rows)
end

---Whether the player knows a spell (a talent too), as the spell book answers (ns.Spellbook).
---**Unverified** on Forever: that it answers true for a passive (Detect Traps), a talent, and a
---Rogue's poison recipes.
---@param id number
---@return boolean
function TrainerSpells.IsKnown(id)
    return ns.Spellbook.IsKnown(id) == true
end

---The player as List needs them: class token, level, race ID, and faction ("Alliance", "Horde").
---@return string? class
---@return table player
function TrainerSpells.Player()
    local class = select(2, UnitClass("player"))
    return class, {
        level = UnitLevel("player") or 1,
        race = select(3, UnitRace("player")),
        faction = UnitFactionGroup("player"),
    }
end
