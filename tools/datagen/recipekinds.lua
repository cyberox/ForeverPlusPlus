-- Lib/Generated/RecipeKinds.lua: the recipes that do the same thing, for Professions' Sort Recipe
-- List By Kind and Hide Outdated Ranks. Each recipe spell in a group of two or more gets its group,
-- its place in the group (strongest first), and the recipes that outclass it.
--
-- What a recipe does is read from the tables, never from names, so it holds in every language:
--   - A recipe that enchants (SpellEffect Effect 53) does what its SpellItemEnchantment does, on the
--     gear its SpellEquippedItems row allows (its slot).
--   - A recipe that makes a consumable (Effect 24, Item ClassID 0) does what the item's use spell does
--     (ItemXItemEffect -> ItemEffect TriggerType 0 -> SpellEffect), its form being the item's subclass
--     (potion, elixir, flask, food, bandage, ...). An item with more than one use spell is left out.
--   - Anything else (gear, trade goods, an item that is only a dummy) has no kind.
-- Each effect is a key and an amount (EffectBasePointsF, or an enchantment's EffectPointsMin):
-- an aura by its aura and misc value ("a29:1" is Agility, "a22:4" Fire Resistance), a heal, a power
-- restored by its power type, damage by its school, and anything else by its effect and misc value.
-- An effect that casts another spell (Effect 64, or auras 23, 42, 226, 227 with a trigger spell) is
-- read as that spell's effects, one level down; an enchantment's equip spell (its effect type 3) as
-- that spell's effects, and its stats (type 5) and resistances (type 4) as the auras that give them
-- (STAT_AURA, RESISTANCE_AURA), so a stat an enchant gives either way groups alike.
--
-- Two recipes are the same KIND when they're of one profession and form and their effects have the
-- same keys: all Elixirs of Agility, or all Mana Potions. A potion and an elixir with the same effect
-- aren't ranks of each other, and Fire Protection isn't Frost Protection (another misc value).
-- Their GROUP, what the list keeps together, is the kind less the form for a made item (the Elixirs
-- of Defense with the Stoneshield Potions), and the kind itself for an enchant (stat inside slot).
-- A kind needs one effect that says something: an aura other than a dummy, a heal, a power, damage,
-- or an enchantment's stat or damage. Otherwise (only dummies, scripts, summons) it has none.
--
-- Within a group, recipes go by form, then strongest first: the sum of their amounts, then their
-- duration (SpellMisc DurationIndex -> SpellDuration), then the recipe spell. One recipe OUTCLASSES
-- another of its kind when each of its amounts and its duration is at least the other's and one is
-- more: a stronger rank. One that's stronger but shorter (Elixir of Fortitude's 200 health for 30
-- minutes, Lesser Fortitude's 120 for an hour) outclasses nothing.
local CSV = require("csv")
local Lua = require("luaout")

local M = {
    path = "ForeverPlusPlus/Lib/Generated/RecipeKinds.lua",
    tables = { "SkillLineAbility", "SkillLine", "SpellEffect", "SpellMisc", "SpellDuration", "SpellName",
        "ItemEffect", "ItemXItemEffect", "Item", "SpellItemEnchantment", "SpellEquippedItems" },
}

local Int, Number = CSV.Int, CSV.Number

local ENCHANT_ITEM, CREATE_ITEM, TEMP_ENCHANT = 53, 24, 54 -- SpellEffect.Effect
local APPLY_AURA, AREA_AURA_PARTY, AREA_AURA_RAID = 6, 35, 65
local SCHOOL_DAMAGE, DUMMY, HEAL, ENERGIZE, TRIGGER_SPELL = 2, 3, 10, 30, 64
local TRIGGER_AURAS = { [23] = true, [42] = true, [226] = true, [227] = true } -- cast EffectTriggerSpell
local DUMMY_AURA = 4
local ON_USE = 0 -- ItemEffect.TriggerType
local CONSUMABLE = 0 -- Item.ClassID

-- SpellItemEnchantment Effect_n
local ENCH_DAMAGE, ENCH_EQUIP_SPELL, ENCH_RESISTANCE, ENCH_STAT = 2, 3, 4, 5
-- An enchantment's stat (its EffectArg for type 5, the game's item stat number) as the aura key an
-- equip spell gives the same stat with, for the stats Enchanting has both ways (build 1.60.1.71139:
-- "Agility +3" is spell 7778, aura 29 misc 1; "Agility +$k1" is type 5, stat 3). A stat not listed
-- keeps a key of its own ("stat:45"), so it groups only with enchants that give it the same way.
local STAT_AURA = {
    [3] = "a29:1", -- Agility
    [4] = "a29:0", -- Strength
    [5] = "a29:3", -- Intellect
    [6] = "a29:4", -- Spirit
    [7] = "a29:2", -- Stamina
    [12] = "a30:95", -- Defense (the skill)
    [51] = "a22:4", -- Fire Resistance
}
-- A resistance (type 4) gives the school in EffectArg (0 is armor); aura 22's misc is a school mask.
local function resistanceKey(school)
    return "a22:" .. 2 ^ school
end

-- For summary.lua: a recipe line's key (its spell ID) and the line itself.
function M.Entry(line)
    local id = line:match("^    %[(%d+)%] = {")
    if id then
        return "recipe " .. id, line
    end
end

-- The tables read into what the rules need.
local function read(t)
    local effects = {} -- spell -> its effects (DifficultyID 0), by EffectIndex
    for _, row in ipairs(CSV.Records(t.SpellEffect, "SpellEffect", { "SpellID", "DifficultyID", "EffectIndex",
        "Effect", "EffectAura", "EffectMiscValue_0", "EffectBasePointsF", "EffectTriggerSpell", "EffectItemType" })) do
        if Int(row.DifficultyID, "DifficultyID") == 0 then
            local spell = Int(row.SpellID, "SpellEffect.SpellID")
            effects[spell] = effects[spell] or {}
            table.insert(effects[spell], {
                index = Int(row.EffectIndex, "EffectIndex"),
                effect = Int(row.Effect, "Effect"),
                aura = Int(row.EffectAura, "EffectAura"),
                misc = Int(row.EffectMiscValue_0, "EffectMiscValue_0"),
                amount = math.floor(Number(row.EffectBasePointsF, "EffectBasePointsF") + 0.5),
                trigger = Int(row.EffectTriggerSpell, "EffectTriggerSpell"),
                item = Int(row.EffectItemType, "EffectItemType"),
            })
        end
    end
    for _, list in pairs(effects) do
        table.sort(list, function(a, b)
            return a.index < b.index
        end)
    end

    local durations = {} -- SpellDuration ID -> milliseconds
    for _, row in ipairs(CSV.Records(t.SpellDuration, "SpellDuration", { "ID", "Duration" })) do
        durations[Int(row.ID, "SpellDuration.ID")] = Int(row.Duration, "Duration")
    end
    local misc = {} -- spell -> { duration, school }
    for _, row in ipairs(CSV.Records(t.SpellMisc, "SpellMisc", { "SpellID", "DifficultyID", "DurationIndex",
        "SchoolMask" })) do
        if Int(row.DifficultyID, "SpellMisc.DifficultyID") == 0 then
            misc[Int(row.SpellID, "SpellMisc.SpellID")] = {
                duration = math.max(0, durations[Int(row.DurationIndex, "DurationIndex")] or 0),
                school = Int(row.SchoolMask, "SchoolMask"),
            }
        end
    end

    local useEffects = {} -- ItemEffect ID -> its on-use spell
    for _, row in ipairs(CSV.Records(t.ItemEffect, "ItemEffect", { "ID", "TriggerType", "SpellID" })) do
        if Int(row.TriggerType, "TriggerType") == ON_USE then
            useEffects[Int(row.ID, "ItemEffect.ID")] = Int(row.SpellID, "ItemEffect.SpellID")
        end
    end
    local uses = {} -- item -> its on-use spells
    for _, row in ipairs(CSV.Records(t.ItemXItemEffect, "ItemXItemEffect", { "ItemEffectID", "ItemID" })) do
        local spell = useEffects[Int(row.ItemEffectID, "ItemEffectID")]
        if spell then
            local item = Int(row.ItemID, "ItemID")
            uses[item] = uses[item] or {}
            uses[item][spell] = true
        end
    end
    local items = {} -- item -> { class, subclass }
    for _, row in ipairs(CSV.Records(t.Item, "Item", { "ID", "ClassID", "SubclassID" })) do
        items[Int(row.ID, "Item.ID")] = { class = Int(row.ClassID, "ClassID"), subclass = Int(row.SubclassID, "SubclassID") }
    end

    local enchants = {} -- SpellItemEnchantment ID -> its effects { type, amount, arg }, and its `name`
    local columns = { "ID", "Name_lang" }
    for i = 0, 2 do
        columns[#columns + 1] = "Effect_" .. i
        columns[#columns + 1] = "EffectPointsMin_" .. i
        columns[#columns + 1] = "EffectArg_" .. i
    end
    for _, row in ipairs(CSV.Records(t.SpellItemEnchantment, "SpellItemEnchantment", columns)) do
        local list = {}
        for i = 0, 2 do
            local kind = Int(row["Effect_" .. i], "Effect_" .. i)
            if kind ~= 0 then
                list[#list + 1] = {
                    type = kind,
                    amount = Int(row["EffectPointsMin_" .. i], "EffectPointsMin_" .. i),
                    arg = Int(row["EffectArg_" .. i], "EffectArg_" .. i),
                }
            end
        end
        list.name = row.Name_lang
        enchants[Int(row.ID, "SpellItemEnchantment.ID")] = list
    end

    local slots = {} -- spell -> the gear it goes on, as text
    for _, row in ipairs(CSV.Records(t.SpellEquippedItems, "SpellEquippedItems", { "SpellID", "EquippedItemClass",
        "EquippedItemInvTypes", "EquippedItemSubclass" })) do
        local class = Int(row.EquippedItemClass, "EquippedItemClass")
        local inv = Int(row.EquippedItemInvTypes, "EquippedItemInvTypes")
        local sub = Int(row.EquippedItemSubclass, "EquippedItemSubclass")
        -- A shield enchant is written two ways: armor subclass 6 alone (mask 64), or the shield's
        -- inventory type (14, mask 16384) alone. Both are the shield.
        if class == 4 and inv == 0 and sub == 64 then
            inv, sub = 16384, 0
        end
        -- Armor by where it's worn; a subclass mask there only says which armor types.
        if class == 4 and inv ~= 0 then
            sub = 0
        end
        slots[Int(row.SpellID, "SpellEquippedItems.SpellID")] = class .. "/" .. inv .. "/" .. sub
    end

    local names = {}
    for _, row in ipairs(CSV.Records(t.SpellName, "SpellName", { "ID", "Name_lang" })) do
        names[Int(row.ID, "SpellName.ID")] = row.Name_lang
    end
    local lines = {}
    for _, row in ipairs(CSV.Records(t.SkillLine, "SkillLine", { "ID", "DisplayName_lang" })) do
        lines[Int(row.ID, "SkillLine.ID")] = row.DisplayName_lang
    end
    return { effects = effects, misc = misc, uses = uses, items = items, enchants = enchants, slots = slots,
        names = names, lines = lines }
end

-- What a spell does: a list of { key, amount, says } (says: an effect that tells what it is),
-- following a spell it casts one level down.
local function spellParts(data, spell, out, depth)
    for _, e in ipairs(data.effects[spell] or {}) do
        local effect = e.effect
        if (effect == TRIGGER_SPELL or ((effect == APPLY_AURA or effect == AREA_AURA_PARTY)
            and TRIGGER_AURAS[e.aura])) and e.trigger > 0 and depth < 1 and data.effects[e.trigger] then
            -- The cast itself too: its amount can be the strength (Forever's foods give one Well Fed
            -- spell, its aura 227's amount 1, 10, or 15 by the food's level).
            out[#out + 1] = { key = "cast" .. (effect == TRIGGER_SPELL and "" or e.aura), amount = e.amount,
                says = false }
            spellParts(data, e.trigger, out, depth + 1)
        elseif effect == APPLY_AURA or effect == AREA_AURA_PARTY or effect == AREA_AURA_RAID then
            out[#out + 1] = { key = "a" .. e.aura .. ":" .. e.misc, amount = e.amount,
                says = e.aura ~= 0 and e.aura ~= DUMMY_AURA }
        elseif effect == HEAL then
            out[#out + 1] = { key = "heal", amount = e.amount, says = true }
        elseif effect == ENERGIZE then
            out[#out + 1] = { key = "power:" .. e.misc, amount = e.amount, says = true }
        elseif effect == SCHOOL_DAMAGE then
            local school = data.misc[spell] and data.misc[spell].school or 0
            out[#out + 1] = { key = "damage:" .. school, amount = e.amount, says = true }
        elseif effect == DUMMY then
            out[#out + 1] = { key = "dummy", amount = e.amount, says = false }
        elseif effect ~= 0 then
            out[#out + 1] = { key = "e" .. effect .. ":" .. e.misc, amount = e.amount, says = false }
        end
    end
    return out
end

-- What an enchantment does, as spellParts gives it.
local function enchantParts(data, id)
    local list = data.enchants[id]
    if not list then
        return nil
    end
    local out = {}
    for _, e in ipairs(list) do
        if e.type == ENCH_EQUIP_SPELL then
            spellParts(data, e.arg, out, 0)
        elseif e.type == ENCH_STAT then
            out[#out + 1] = { key = STAT_AURA[e.arg] or ("stat:" .. e.arg), amount = e.amount, says = true }
        elseif e.type == ENCH_RESISTANCE then
            out[#out + 1] = { key = resistanceKey(e.arg), amount = e.amount, says = true }
        elseif e.type == ENCH_DAMAGE then
            out[#out + 1] = { key = "weapon damage", amount = e.amount, says = true }
        else
            -- A proc (type 1) or anything else: its own spell, so it never matches another enchant.
            out[#out + 1] = { key = "enchant" .. e.type .. ":" .. e.arg, amount = e.amount, says = false }
        end
    end
    -- The name players see ("Defense +5") against the amounts: where its number is none of them,
    -- which is right isn't known, so the enchant has no kind (build 1.60.1.71139: Enchant Bracer -
    -- Lesser Deflection's "Defense +5" casts spell 13930, whose aura gives 2). A name with a
    -- placeholder ("Agility +$k1") is filled in by the game, so it's not compared.
    local shown = not list.name:find("$", 1, true) and tonumber(list.name:match("%d+"))
    if shown then
        for _, p in ipairs(out) do
            if p.amount == shown then
                return out
            end
        end
        return nil
    end
    return out
end

-- A recipe's kind: { form, group = what the list keeps together, key, amounts, duration }, or nil.
local function kindOf(data, spell)
    local parts, form, duration, isEnchant
    for _, e in ipairs(data.effects[spell] or {}) do
        if e.effect == ENCHANT_ITEM then
            parts = enchantParts(data, e.misc)
            form = "slot " .. (data.slots[spell] or "?")
            duration, isEnchant = 0, true
            break
        elseif e.effect == CREATE_ITEM and e.item > 0 then
            local item = data.items[e.item]
            local spells = {}
            for use in pairs(data.uses[e.item] or {}) do
                spells[#spells + 1] = use
            end
            if item and item.class == CONSUMABLE and #spells == 1 then
                local use = spells[1]
                parts = {}
                for _, p in ipairs(data.effects[use] or {}) do
                    if p.effect == TEMP_ENCHANT then
                        for _, q in ipairs(enchantParts(data, p.misc) or {}) do
                            parts[#parts + 1] = q
                        end
                    end
                end
                if #parts == 0 then
                    spellParts(data, use, parts, 0)
                end
                -- A weapon buff's form says which weapons it goes on (a weightstone's blunt, a
                -- sharpening stone's bladed), from the use spell's SpellEquippedItems.
                form = "item " .. item.subclass .. (data.slots[use] and (" " .. data.slots[use]) or "")
                duration = data.misc[use] and data.misc[use].duration or 0
            end
            break
        end
    end
    if not parts then
        return nil
    end
    local says = false
    for _, p in ipairs(parts) do
        says = says or p.says
    end
    if not says then
        return nil
    end
    table.sort(parts, function(a, b)
        if a.key ~= b.key then
            return a.key < b.key
        end
        return a.amount < b.amount
    end)
    local keys, amounts = {}, {}
    for i, p in ipairs(parts) do
        keys[i], amounts[i] = p.key, p.amount
    end
    local key = table.concat(keys, " ")
    return {
        form = form, key = key, amounts = amounts, duration = duration,
        group = isEnchant and (form .. " " .. key) or key,
    }
end

local function sum(list)
    local total = 0
    for _, v in ipairs(list) do
        total = total + v
    end
    return total
end

-- Whether `a` outclasses `b`, both of one kind: at least as much of every amount and as long, and
-- more of one amount. Lasting longer alone isn't enough: Living Action Potion's 5 seconds read the
-- same as Free Action Potion's 30 but for the time, and it does what its effects don't say (its
-- description in the Spell table: it also frees you of what already holds you).
local function outclasses(a, b)
    local more = false
    if a.duration < b.duration then
        return false
    end
    for i, amount in ipairs(a.amounts) do
        if amount < b.amounts[i] then
            return false
        end
        more = more or amount > b.amounts[i]
    end
    return more
end

---Every recipe's kind, for Build and for checking by hand: a list of groups (two or more recipes),
---each `{ line, id, recipes }` with recipes in their order, each `{ spell, name, form, key,
---amounts, duration, by = { outclassing spells } }`.
function M.Groups(t)
    local data = read(t)
    local byGroup = {} -- line .. group -> recipes
    local seen = {}
    for _, row in ipairs(CSV.Records(t.SkillLineAbility, "SkillLineAbility", { "SkillLine", "Spell",
        "TrivialSkillLineRankLow", "TrivialSkillLineRankHigh" })) do
        local spell = Int(row.Spell, "Spell")
        local yellow = Int(row.TrivialSkillLineRankLow, "TrivialSkillLineRankLow")
        local gray = Int(row.TrivialSkillLineRankHigh, "TrivialSkillLineRankHigh")
        local line = Int(row.SkillLine, "SkillLine")
        if gray > 0 and yellow > 0 and yellow <= gray and not seen[spell] then
            seen[spell] = true
            local kind = kindOf(data, spell)
            if kind then
                kind.spell, kind.line, kind.name = spell, line, data.names[spell] or "?"
                local id = line .. "|" .. kind.group
                byGroup[id] = byGroup[id] or {}
                table.insert(byGroup[id], kind)
            end
        end
    end
    local groups = {}
    for _, recipes in pairs(byGroup) do
        if #recipes > 1 then
            table.sort(recipes, function(a, b)
                if a.form ~= b.form then
                    return a.form < b.form
                end
                local sa, sb = sum(a.amounts), sum(b.amounts)
                if sa ~= sb then
                    return sa > sb
                end
                if a.duration ~= b.duration then
                    return a.duration > b.duration
                end
                return a.spell < b.spell
            end)
            local lowest = recipes[1].spell
            for _, a in ipairs(recipes) do
                lowest = math.min(lowest, a.spell)
                a.by = {}
                for _, b in ipairs(recipes) do
                    if b.form == a.form and b.key == a.key and outclasses(b, a) then
                        a.by[#a.by + 1] = b.spell
                    end
                end
                table.sort(a.by)
            end
            groups[#groups + 1] = { line = recipes[1].line, id = lowest, recipes = recipes,
                lineName = data.lines[recipes[1].line] or "?" }
        end
    end
    table.sort(groups, function(a, b)
        if a.line ~= b.line then
            return a.line < b.line
        end
        return a.id < b.id
    end)
    return groups
end

function M.Build(t, build, script)
    local out = {
        "-- The recipes that do the same thing, by recipe spell (a recipe info's recipeID): { group, place,",
        "-- outclassed by... }. Group is the lowest recipe spell of the group, place its order there (1 first,",
        "-- by form, then strongest first), and the rest the recipes of its own kind that are stronger in",
        "-- every way. Only recipes in a group of two or more are here. Worked out from what each recipe's",
        "-- item does when used, or what its enchantment does, in the game's tables:",
        "-- tools/datagen/recipekinds.lua has the rules.",
        "--",
        "-- Generated by " .. script .. " from wago.tools' tables for build " .. build .. ".",
        "-- Don't edit it by hand: run the script again after a patch.",
        "local _, ns = ...",
        "",
        "ns.TableData = ns.TableData or {}",
        "ns.TableData.recipeKinds = {",
    }
    local line
    for _, group in ipairs(M.Groups(t)) do
        if group.line ~= line then
            line = group.line
            out[#out + 1] = ("    -- %s (%d)"):format(Lua.Comment(group.lineName), line)
        end
        for place, recipe in ipairs(group.recipes) do
            local fields = { group.id, place }
            for _, spell in ipairs(recipe.by) do
                fields[#fields + 1] = spell
            end
            out[#out + 1] = ("    [%d] = { %s }, -- %s"):format(recipe.spell, table.concat(fields, ", "),
                Lua.Comment(recipe.name))
        end
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

return M
