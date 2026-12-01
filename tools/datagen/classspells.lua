-- Lib/Generated/ClassSpells.lua: the spells each class's trainers teach, as far as the tables say.
-- The client has no Trainer or TrainerSpell table, so this is the class's skill lines instead:
--   SkillLine rows with CategoryID 7 and the class flag (1024) are the class lines (Arcane, Fire,
--   Frost, ...), each given its class by SkillRaceClassInfo's ClassMask. Pet lines lack the flag.
--   CategoryID 9 lines that SkillRaceClassInfo gives to one class alone are class lines too: a
--   Rogue's Poisons and Lockpicking, a Mage's Comprehension.
--   SkillLineAbility rows on those lines with AcquireMethod 0 (not learned by themselves, not a
--   rune) are the class's spells; a row's own ClassMask, when it has one, narrows the class.
--   RaceMasks_0 and RaceMasks_1 are one 64-bit mask of ChrRaces.PlayableRaceBit (Skyborne are bits
--   32 and 33, so the second half matters): a mask of every Alliance or Horde race is written as
--   that faction, any other as its races.
--   SpellLevels.BaseLevel (DifficultyID 0) is the level, or SpellLevel where BaseLevel is 0 (the
--   utility spells: Detect Invisibility, poisons, weapon imbues); a spell with neither isn't trained.
--   TraitDefinition.SpellID are Forever's talents: never sold, so left out, but they gate the
--   trainer's ranks of a spell of the same name (Blast Wave's ranks 2 to 5, Holy Shock's 2 and 3).
--   The Talent table is Classic's and stale: Forever's trainers sell spells it lists (Aimed Shot,
--   Consecration, Nature's Grasp), so it isn't read.
--   Ranks are grouped by spell name and ordered by Spell.NameSubtext_lang's "Rank N" (or a
--   poison's numeral, "Instant Poison II"), then level: SkillLineAbility.SupercedesSpell is 0 on
--   Forever.
-- What the tables can't tell apart (a rank a book or a drop teaches, a talent's effect that sits on
-- a class line) is left to Data/TrainerSpells.lua, and Reference.txt lists each class's count and
-- the passive spells among them as candidates to check.
local CSV = require("csv")
local Lua = require("luaout")

local M = {
    path = "ForeverPlusPlus/Lib/Generated/ClassSpells.lua",
    tables = { "SkillLine", "SkillLineAbility", "SkillRaceClassInfo", "SpellLevels", "TraitDefinition",
        "SpellName", "Spell", "SpellMisc", "ChrClasses", "ChrRaces" },
}

local Int = CSV.Int

local CLASS_CATEGORY = 7 -- SkillLine.CategoryID: class and pet lines
local SKILL_CATEGORY = 9 -- SkillLine.CategoryID: secondary skills, some a class's own
local CLASS_FLAG_BIT = 10 -- SkillLine.Flags 1024: a class's own line, not a pet's
local PASSIVE_BIT = 6 -- SpellMisc.Attributes_0 64: a passive spell
local ROMAN = { I = 1, II = 2, III = 3, IV = 4, V = 5, VI = 6, VII = 7, VIII = 8, IX = 9, X = 10 }
local CLASSES = { -- ChrClasses.ID of the classes Forever has
    [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [7] = true, [8] = true, [9] = true,
    [11] = true,
}

-- Whether bit `n` (0 up) is set in a 32-bit mask the CSV gives signed.
local function hasBit(mask, n)
    if mask < 0 then
        mask = mask + 4294967296
    end
    return math.floor(mask / 2 ^ n) % 2 == 1
end

-- For summary.lua: a spell line's key (its class and ID) and the line itself.
function M.Entry(line, state)
    local class = line:match("^    (%u+) = {")
    if class then
        state.class = class
        return
    end
    local id = state.class and line:match("^        { (%d+),")
    if id then
        return state.class .. " " .. id, line
    end
end

---Every class's trainer spells: { [token] = { { id, level, rank, after, talent, faction, races,
---name, passive }, ... } } in level, then ID, order, and the class tokens sorted.
---@param t table the tables by name
---@return table byClass
---@return string[] tokens
function M.Collect(t)
    local tokens = {}
    for _, row in ipairs(CSV.Records(t.ChrClasses, "ChrClasses", { "ID", "Filename" })) do
        local id = Int(row.ID, "ChrClasses.ID")
        if CLASSES[id] then
            tokens[id] = row.Filename
        end
    end

    local lines, skills = {}, {}
    for _, row in ipairs(CSV.Records(t.SkillLine, "SkillLine", { "ID", "CategoryID", "Flags" })) do
        local category = Int(row.CategoryID, "CategoryID")
        if category == CLASS_CATEGORY and hasBit(Int(row.Flags, "SkillLine.Flags"), CLASS_FLAG_BIT) then
            lines[Int(row.ID, "SkillLine.ID")] = {}
        elseif category == SKILL_CATEGORY then
            skills[Int(row.ID, "SkillLine.ID")] = {}
        end
    end
    -- A secondary skill is a class line while every row gives it the same one class.
    local shared = {}
    for _, row in ipairs(CSV.Records(t.SkillRaceClassInfo, "SkillRaceClassInfo", { "SkillID", "ClassMask" })) do
        local skill = Int(row.SkillID, "SkillID")
        local line = lines[skill] or skills[skill]
        if line then
            local mask = Int(row.ClassMask, "SkillRaceClassInfo.ClassMask")
            local count = 0
            for id in pairs(tokens) do
                if hasBit(mask, id - 1) then
                    line[id] = true
                    count = count + 1
                end
            end
            if count ~= 1 then
                shared[skill] = true
            end
        end
    end
    for skill, classes in pairs(skills) do
        local count = 0
        for _ in pairs(classes) do
            count = count + 1
        end
        if count == 1 and not shared[skill] then
            lines[skill] = classes
        end
    end

    -- Races by mask bit, and the bits of each faction's races.
    local raceOfBit, factionBits = {}, { Alliance = {}, Horde = {} }
    for _, row in ipairs(CSV.Records(t.ChrRaces, "ChrRaces", { "ID", "PlayableRaceBit", "Alliance" })) do
        local bit = Int(row.PlayableRaceBit, "PlayableRaceBit")
        if bit >= 0 then
            raceOfBit[bit] = Int(row.ID, "ChrRaces.ID")
            local side = Int(row.Alliance, "Alliance")
            local faction = side == 0 and "Alliance" or side == 1 and "Horde" or nil
            if faction then
                factionBits[faction][bit] = true
            end
        end
    end
    -- A row's mask as nil (every race), a faction, or a sorted list of race IDs.
    local function races(low, high)
        if (low == -1 and high == -1) or (low == 0 and high == 0) then
            return nil
        end
        local set = {}
        for bit in pairs(raceOfBit) do
            if bit < 32 and hasBit(low, bit) or bit >= 32 and hasBit(high, bit - 32) then
                set[bit] = true
            end
        end
        for faction, bits in pairs(factionBits) do
            local same = true
            for bit in pairs(bits) do
                same = same and set[bit] == true
            end
            for bit in pairs(set) do
                same = same and bits[bit] == true
            end
            if same then
                return faction
            end
        end
        local list = {}
        for bit in pairs(set) do
            list[#list + 1] = raceOfBit[bit]
        end
        table.sort(list)
        return list
    end

    local names, ranks, levels, gates, passive = {}, {}, {}, {}, {}
    for _, row in ipairs(CSV.Records(t.SpellName, "SpellName", { "ID", "Name_lang" })) do
        names[Int(row.ID, "SpellName.ID")] = row.Name_lang
    end
    for _, row in ipairs(CSV.Records(t.Spell, "Spell", { "ID", "NameSubtext_lang" })) do
        local rank = row.NameSubtext_lang:match("^Rank (%d+)$")
        if rank then
            ranks[Int(row.ID, "Spell.ID")] = tonumber(rank)
        end
    end
    for _, row in ipairs(CSV.Records(t.SpellLevels, "SpellLevels", { "SpellID", "DifficultyID", "BaseLevel",
        "SpellLevel" })) do
        if Int(row.DifficultyID, "DifficultyID") == 0 then
            local level = Int(row.BaseLevel, "BaseLevel")
            levels[Int(row.SpellID, "SpellLevels.SpellID")] = level > 0 and level
                or Int(row.SpellLevel, "SpellLevel")
        end
    end
    for _, row in ipairs(CSV.Records(t.TraitDefinition, "TraitDefinition", { "SpellID" })) do
        local id = Int(row.SpellID, "TraitDefinition.SpellID")
        if id > 0 then
            gates[id] = true
        end
    end
    for _, row in ipairs(CSV.Records(t.SpellMisc, "SpellMisc", { "SpellID", "DifficultyID", "Attributes_0" })) do
        if Int(row.DifficultyID, "SpellMisc.DifficultyID") == 0
            and hasBit(Int(row.Attributes_0, "Attributes_0"), PASSIVE_BIT) then
            passive[Int(row.SpellID, "SpellMisc.SpellID")] = true
        end
    end

    -- Each class's spells by name: the talents among them gate the rest, and are dropped.
    local byName, seen = {}, {}
    for _, row in ipairs(CSV.Records(t.SkillLineAbility, "SkillLineAbility", { "SkillLine", "Spell",
        "ClassMask", "AcquireMethod", "RaceMasks_0", "RaceMasks_1" })) do
        local line = lines[Int(row.SkillLine, "SkillLineAbility.SkillLine")]
        local id = Int(row.Spell, "SkillLineAbility.Spell")
        local name = names[id]
        if line and name and Int(row.AcquireMethod, "AcquireMethod") == 0 then
            local mask = Int(row.ClassMask, "SkillLineAbility.ClassMask")
            for class in pairs(line) do
                if (mask == 0 or hasBit(mask, class - 1)) and not seen[class .. ":" .. id] then
                    seen[class .. ":" .. id] = true
                    byName[class] = byName[class] or {}
                    -- A Rogue's poisons count their ranks in the name: "Instant Poison II".
                    local base, numeral = name:match("^(.-) ([IVX]+)$")
                    local key = numeral and ROMAN[numeral] and base or name
                    local group = byName[class][key] or {}
                    byName[class][key] = group
                    group[#group + 1] = {
                        id = id, name = name, level = levels[id], rank = ranks[id], gate = gates[id],
                        passive = passive[id], order = ranks[id] or numeral and ROMAN[numeral],
                        races = races(Int(row.RaceMasks_0, "RaceMasks_0"), Int(row.RaceMasks_1, "RaceMasks_1")),
                    }
                end
            end
        end
    end

    local result, order = {}, {}
    for class, groups in pairs(byName) do
        local list = {}
        for _, group in pairs(groups) do
            table.sort(group, function(a, b)
                if (a.order or 0) ~= (b.order or 0) then
                    return (a.order or 0) < (b.order or 0)
                end
                if (a.level or 0) ~= (b.level or 0) then
                    return (a.level or 0) < (b.level or 0)
                end
                return a.id < b.id
            end)
            -- The talent a group's trainer ranks need: its first talent rank.
            local talent
            for _, spell in ipairs(group) do
                if spell.gate then
                    talent = talent or spell.id
                end
            end
            -- Each rank follows the one before it among the spells of its own races, talents
            -- included (Blast Wave's rank 2 follows the talent's rank 1); a spell that isn't
            -- trained (no level) is skipped over. Only ranked spells chain: Forever names
            -- Polymorph: Pig and Turtle plain "Polymorph", with no rank, and they replace nothing.
            local last = {}
            for _, spell in ipairs(group) do
                local key = type(spell.races) == "table" and table.concat(spell.races, ",")
                    or spell.races or ""
                -- Not trained: a talent rank, a spell with no level, a passive at level 1 (Classic's
                -- talents Forever dropped: Improved Battle Shout), and a talent's own effect (Impact,
                -- Master of Elements: no rank, or passive).
                local trained = not spell.gate and spell.level and spell.level > 0
                    and not (spell.passive and spell.level <= 1)
                    and not (talent and (not spell.rank or spell.passive))
                if spell.order and (trained or spell.gate) then
                    spell.after = last[key] or last[""]
                    last[key] = spell.id
                end
                if trained then
                    spell.talent = talent
                    list[#list + 1] = spell
                end
            end
        end
        table.sort(list, function(a, b)
            if a.level ~= b.level then
                return a.level < b.level
            end
            return a.id < b.id
        end)
        local token = tokens[class]
        result[token] = list
        order[#order + 1] = token
    end
    table.sort(order)
    return result, order
end

-- A spell's fields after its ID and level, as Lua.
local function fields(spell)
    local out = {}
    if spell.rank then
        out[#out + 1] = "rank = " .. spell.rank
    end
    if spell.after then
        out[#out + 1] = "after = " .. spell.after
    end
    if spell.talent then
        out[#out + 1] = "talent = " .. spell.talent
    end
    if type(spell.races) == "string" then
        out[#out + 1] = "faction = " .. Lua.String(spell.races)
    elseif spell.races then
        out[#out + 1] = "races = { " .. table.concat(spell.races, ", ") .. " }"
    end
    return out
end

function M.Build(t, build, script)
    local byClass, order = M.Collect(t)
    local out = {
        "-- The spells each class's trainers teach as far as the game's tables say, by class token: each is",
        "-- { spell ID, level, rank = N, after = the rank before it, talent = the talent it needs,",
        "-- faction = \"Alliance\" or \"Horde\", races = { ChrRaces IDs } }, in level order. From",
        "-- SkillLineAbility on each class's skill lines, SpellLevels, and TraitDefinition for the talents",
        "-- (see tools/datagen/classspells.lua). Data/TrainerSpells.lua says which no trainer sells.",
        "--",
        "-- Generated by " .. script .. " from wago.tools' tables for build " .. build .. ".",
        "-- Don't edit it by hand: run the script again after a patch.",
        "local _, ns = ...",
        "",
        "ns.TableData = ns.TableData or {}",
        "ns.TableData.classSpells = {",
    }
    for _, token in ipairs(order) do
        out[#out + 1] = "    " .. token .. " = {"
        for _, spell in ipairs(byClass[token]) do
            local extra = fields(spell)
            out[#out + 1] = ("        { %d, %d%s }, -- %s"):format(spell.id, spell.level,
                #extra > 0 and ", " .. table.concat(extra, ", ") or "", Lua.Comment(spell.name))
        end
        out[#out + 1] = "    },"
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

return M
