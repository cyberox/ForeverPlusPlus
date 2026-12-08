-- Lib/Generated/BuffItems.lua: the elixirs and weapon stones Smart Buff's Elixirs and Stones uses
-- (Lib/Consumables.lua), with the level each needs and its item level, so the best one in the
-- bags can be picked.
--
-- An item's use spell is ItemXItemEffect -> ItemEffect (TriggerType 0, on use) -> SpellID.
--
-- An elixir is an Item of class 0 (Consumable), subclass 2 (Elixir), whose use spell's effects
-- (SpellEffect) all apply an aura to you (Effect 6) of a kind in STATS, or a critical strike aura
-- (290) beside one. Each kind is written as a word: the stat, armor, health, spell power (all
-- schools, or one school's), healing, mana or health regeneration, attack power. The use spell is
-- the aura you then have. Left out, so the macro never drinks them for a buff: anything with
-- another effect, such as Water Breathing, Detect Undead, Giant Growth's size (aura 61),
-- Noggenfogger, or an experience bonus.
--
-- A weapon stone is an item whose use spell puts a temporary buff on a weapon (Effect 54, as
-- weaponbuffs.lua) and whose name (enUS, the tables' default) says it's a sharpening stone or a
-- weightstone: Rough to Dense, Elemental, Blackfathom. The enchantment's name tells a stone that
-- only works against one kind of creature ("+100 Attack Power vs Undead", the Consecrated
-- Sharpening Stone), which is left out. What's written is the weapons it goes on: the
-- SpellEquippedItems subclass mask, as weaponbuffs.lua writes it.
--
-- Left out of both: items ItemSparse has no row for, worn items, deprecated ones (Flags_0 0x10),
-- and test items.
local CSV = require("csv")
local Lua = require("luaout")

local M = {
    path = "ForeverPlusPlus/Lib/Generated/BuffItems.lua",
    tables = { "Item", "ItemSparse", "ItemEffect", "ItemXItemEffect", "SpellEffect", "SpellEquippedItems",
        "SpellItemEnchantment" },
}

local Int = CSV.Int

local ON_USE = 0 -- ItemEffect.TriggerType
local CONSUMABLE, ELIXIR = 0, 2 -- Item.ClassID, SubclassID
local DEPRECATED = 0x10 -- ItemSparse.Flags_0
local APPLY_AURA = 6 -- SpellEffect.Effect
local TEMPORARY = 54 -- SpellEffect.Effect: enchant item, temporary
local WEAPON = 2 -- Enum.ItemClass.Weapon
local CRIT = 290 -- EffectAura: critical strike chance, only beside a stat

-- EffectAura -> the kind's word, or a function of EffectMiscValue_0 giving it (nil: not ours).
local STAT_NAMES = { [0] = "str", [1] = "agi", [2] = "sta", [3] = "int", [4] = "spi" }
local SCHOOLS = { [1] = "damage", [2] = "holy", [4] = "fire", [8] = "nature", [16] = "frost", [32] = "shadow",
    [64] = "arcane", [126] = "spell", [127] = "spell" }
local STATS = {
    [29] = function(misc) return STAT_NAMES[misc] end, -- a stat
    [13] = function(misc) return SCHOOLS[misc] end, -- damage done by school: spell power
    [34] = "health", -- most health
    [674] = "armor",
    [135] = "healing",
    [85] = "mp5", -- mana every 5 seconds
    [161] = "regen", -- health regeneration
    [99] = "ap", -- attack power
}

local function test(name)
    return name:find("^%[DNT%]") or name:find("^Deprecated") or name:find("Test") or name:find("DONOTREUSE")
end

local function has(flags, flag)
    return math.floor(flags / flag) % 2 == 1
end

-- For summary.lua: an item's line, keyed by its ID (an item is an elixir or a stone, never both).
function M.Entry(line)
    local id = line:match("^    %[(%d+)%] = {")
    if id then
        return "item " .. id, line
    end
end

function M.Build(t, build, script)
    -- Each spell's effects: the elixir kinds it gives (false once an effect isn't one), and the
    -- enchantment a temporary weapon buff makes.
    local kinds, enchants = {}, {}
    for _, row in ipairs(CSV.Records(t.SpellEffect, "SpellEffect",
        { "SpellID", "Effect", "EffectAura", "EffectMiscValue_0" })) do
        local spell = Int(row.SpellID, "SpellEffect.SpellID")
        local effect = Int(row.Effect, "Effect")
        if effect == TEMPORARY then
            enchants[spell] = Int(row.EffectMiscValue_0, "EffectMiscValue_0")
        end
        if kinds[spell] ~= false then
            local aura = Int(row.EffectAura, "EffectAura")
            local kind = STATS[aura]
            if type(kind) == "function" then
                kind = kind(Int(row.EffectMiscValue_0, "EffectMiscValue_0"))
            end
            if effect ~= APPLY_AURA or not (kind or aura == CRIT) then
                kinds[spell] = false
            elseif kind then
                kinds[spell] = kinds[spell] or {}
                kinds[spell][kind] = true
            end
        end
    end

    local enchantNames = {}
    for _, row in ipairs(CSV.Records(t.SpellItemEnchantment, "SpellItemEnchantment", { "ID", "Name_lang" })) do
        enchantNames[Int(row.ID, "SpellItemEnchantment.ID")] = row.Name_lang
    end
    local masks = {} -- spell ID -> the weapon subclasses it goes on
    for _, row in ipairs(CSV.Records(t.SpellEquippedItems, "SpellEquippedItems",
        { "SpellID", "EquippedItemClass", "EquippedItemSubclass" })) do
        local spell = Int(row.SpellID, "SpellEquippedItems.SpellID")
        local mask = Int(row.EquippedItemSubclass, "EquippedItemSubclass")
        if enchants[spell] and Int(row.EquippedItemClass, "EquippedItemClass") == WEAPON and mask > 0 then
            masks[spell] = mask
        end
    end

    local uses = {} -- item effect ID -> its on-use spell
    for _, row in ipairs(CSV.Records(t.ItemEffect, "ItemEffect", { "ID", "TriggerType", "SpellID" })) do
        if Int(row.TriggerType, "TriggerType") == ON_USE then
            uses[Int(row.ID, "ItemEffect.ID")] = Int(row.SpellID, "ItemEffect.SpellID")
        end
    end
    local itemSpell = {} -- item ID -> its on-use spell (the first)
    for _, row in ipairs(CSV.Records(t.ItemXItemEffect, "ItemXItemEffect", { "ItemEffectID", "ItemID" })) do
        local spell = uses[Int(row.ItemEffectID, "ItemEffectID")]
        local id = Int(row.ItemID, "ItemID")
        if spell and not itemSpell[id] then
            itemSpell[id] = spell
        end
    end

    local elixirClass = {} -- item ID -> true for an elixir
    for _, row in ipairs(CSV.Records(t.Item, "Item", { "ID", "ClassID", "SubclassID" })) do
        if Int(row.ClassID, "ClassID") == CONSUMABLE and Int(row.SubclassID, "SubclassID") == ELIXIR then
            elixirClass[Int(row.ID, "Item.ID")] = true
        end
    end

    local elixirs, stones = {}, {}
    for _, row in ipairs(CSV.Records(t.ItemSparse, "ItemSparse",
        { "ID", "Display_lang", "InventoryType", "Flags_0", "RequiredLevel", "ItemLevel" })) do
        local id = Int(row.ID, "ItemSparse.ID")
        local spell = itemSpell[id]
        local name = row.Display_lang
        if spell and Int(row.InventoryType, "InventoryType") == 0
            and not has(Int(row.Flags_0, "Flags_0"), DEPRECATED) and not test(name) then
            local entry = { id = id, name = name, spell = spell,
                level = math.max(Int(row.RequiredLevel, "RequiredLevel"), 0),
                itemLevel = math.max(Int(row.ItemLevel, "ItemLevel"), 0) }
            if elixirClass[id] and kinds[spell] then
                local words = {}
                for kind in pairs(kinds[spell]) do
                    words[#words + 1] = kind
                end
                table.sort(words)
                entry.kinds = table.concat(words, " ")
                elixirs[#elixirs + 1] = entry
            end
            local enchant = enchants[spell] and enchantNames[enchants[spell]]
            if masks[spell] and enchant and not enchant:find(" vs ")
                and (name:find("Sharpening Stone$") or name:find("Weightstone$")) then
                entry.mask = masks[spell]
                stones[#stones + 1] = entry
            end
        end
    end
    local function byID(a, b)
        return a.id < b.id
    end
    table.sort(elixirs, byID)
    table.sort(stones, byID)

    local out = {
        "-- The elixirs Smart Buff's Elixirs and Stones drinks, by item ID: { level, itemLevel, spell,",
        "-- kinds }, the level the item needs, its item level, the aura it gives you, and what that aura",
        "-- raises, as words (a stat, armor, health, spell power, ...). And the weapon stones it puts on: {",
        "-- level, itemLevel, mask }, the mask the weapons it goes on (bit n is Enum.ItemWeaponSubclass n).",
        "-- From the game's Item, ItemSparse, ItemEffect, SpellEffect, SpellEquippedItems, and",
        "-- SpellItemEnchantment tables (tools/datagen/buffitems.lua says which count).",
        "--",
        "-- Generated by " .. script .. " from wago.tools' tables for build " .. build .. ".",
        "-- Don't edit it by hand: run the script again after a patch.",
        "local _, ns = ...",
        "",
        "ns.TableData = ns.TableData or {}",
        "ns.TableData.elixirs = {",
    }
    for _, entry in ipairs(elixirs) do
        out[#out + 1] = ("    [%d] = { %d, %d, %d, %s }, -- %s"):format(entry.id, entry.level, entry.itemLevel,
            entry.spell, Lua.String(entry.kinds), Lua.Comment(entry.name))
    end
    out[#out + 1] = "}"
    out[#out + 1] = "ns.TableData.weaponStones = {"
    for _, entry in ipairs(stones) do
        out[#out + 1] = ("    [%d] = { %d, %d, %d }, -- %s"):format(entry.id, entry.level, entry.itemLevel,
            entry.mask, Lua.Comment(entry.name))
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

return M
