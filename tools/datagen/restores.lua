-- Lib/Generated/Restores.lua: the items that only give back health or mana, for Lib/Consumables.lua
-- (Macros' Health and Mana macros): potions, healthstones and mana gems, and plain food and drink,
-- each with how much it gives and the level it needs.
--
-- An item's use spell is ItemXItemEffect -> ItemEffect (TriggerType 0, on use) -> SpellID. An item
-- is one of these when every effect of its use spell (SpellEffect) gives health or mana and nothing
-- else:
--   - at once: Effect 10 (heal) for health, 30 (energize) with EffectMiscValue_0 0 for mana. A
--     potion, or with the item's conjured flag (ItemSparse Flags_0 0x2) a healthstone or mana gem,
--     unless it's in Item subclass 1 (Potion).
--   - over time while seated: Effect 6 (apply aura) with EffectAura 84 (health regen) or 85 (mana
--     regen). Food and drink, or conjured, a Mage's. The amount is EffectBasePointsF, given every 5
--     seconds, so it compares one food with another but isn't the tooltip's total.
-- Food that makes you Well Fed is left out by that rule: its spell triggers another (Effect 64) or
-- has a periodic trigger aura (EffectAura 23 or 227). So are potions with a cost (the Discolored
-- ones' Effect 3 takes some back over time), a mix of the two (Green Tea Leaf), elixirs and flasks
-- (subclass 2 and 3: a buff, not a drink), and over-time items that aren't food (a scroll): those
-- need Item subclass 5 (Food & Drink) or a use spell named Food or Drink. Also left out: anything
-- but Item class 0 (Consumable; a Demonic Rune is a Reagent and costs health), items ItemSparse has
-- no row for, worn items, deprecated ones (Flags_0 0x10), and test items.
local CSV = require("csv")
local Lua = require("luaout")

local M = {
    path = "ForeverPlusPlus/Lib/Generated/Restores.lua",
    tables = { "Item", "ItemSparse", "ItemEffect", "ItemXItemEffect", "SpellEffect", "SpellName" },
}

local Int, Number = CSV.Int, CSV.Number

local ON_USE = 0 -- ItemEffect.TriggerType
local CONSUMABLE = 0 -- Item.ClassID
local POTION, ELIXIR, FLASK, FOOD = 1, 2, 3, 5 -- Item.SubclassID of a consumable
local HEAL, ENERGIZE, AURA = 10, 30, 6 -- SpellEffect.Effect
local MANA = 0 -- EffectMiscValue_0 of an energize: the power type
local HEALTH_REGEN, MANA_REGEN = 84, 85 -- SpellEffect.EffectAura
local CONJURED, DEPRECATED = 0x2, 0x10 -- ItemSparse.Flags_0

local function test(name)
    return name:find("^%[DNT%]") or name:find("^Deprecated") or name:find("Test") or name:find("DONOTREUSE")
end

local function has(flags, flag)
    return math.floor(flags / flag) % 2 == 1
end

-- For summary.lua: an item line's key (its ID) and the line itself.
function M.Entry(line)
    local id = line:match("^    %[(%d+)%] = {")
    if id then
        return "item " .. id, line
    end
end

-- What a spell's effects give: { health, mana, over } with over true for over time, or nil when an
-- effect does anything else or the two kinds mix.
local function restores(effects)
    if not effects then
        return nil
    end
    local health, mana, now, later = 0, 0, false, false
    for _, row in ipairs(effects) do
        local effect = Int(row.Effect, "Effect")
        local aura = Int(row.EffectAura, "EffectAura")
        local amount = math.floor(Number(row.EffectBasePointsF, "EffectBasePointsF") + 0.5)
        if effect == HEAL then
            health, now = health + amount, true
        elseif effect == ENERGIZE and Int(row.EffectMiscValue_0, "EffectMiscValue_0") == MANA then
            mana, now = mana + amount, true
        elseif effect == AURA and aura == HEALTH_REGEN then
            health, later = health + amount, true
        elseif effect == AURA and aura == MANA_REGEN then
            mana, later = mana + amount, true
        else
            return nil
        end
    end
    if now == later or health + mana <= 0 then
        return nil
    end
    return { health = health, mana = mana, over = later }
end

function M.Build(t, build, script)
    local effects = {} -- spell ID -> its SpellEffect rows
    for _, row in ipairs(CSV.Records(t.SpellEffect, "SpellEffect",
        { "SpellID", "Effect", "EffectAura", "EffectBasePointsF", "EffectMiscValue_0" })) do
        local spell = Int(row.SpellID, "SpellEffect.SpellID")
        effects[spell] = effects[spell] or {}
        effects[spell][#effects[spell] + 1] = row
    end
    local names = {} -- spell ID -> its name
    for _, row in ipairs(CSV.Records(t.SpellName, "SpellName", { "ID", "Name_lang" })) do
        names[Int(row.ID, "SpellName.ID")] = row.Name_lang
    end

    local uses = {} -- item effect ID -> its on-use spell
    for _, row in ipairs(CSV.Records(t.ItemEffect, "ItemEffect", { "ID", "TriggerType", "SpellID" })) do
        if Int(row.TriggerType, "TriggerType") == ON_USE then
            uses[Int(row.ID, "ItemEffect.ID")] = Int(row.SpellID, "ItemEffect.SpellID")
        end
    end
    local spellsOf = {} -- item ID -> its on-use spells
    for _, row in ipairs(CSV.Records(t.ItemXItemEffect, "ItemXItemEffect", { "ItemEffectID", "ItemID" })) do
        local spell = uses[Int(row.ItemEffectID, "ItemEffectID")]
        if spell then
            local id = Int(row.ItemID, "ItemID")
            spellsOf[id] = spellsOf[id] or {}
            spellsOf[id][#spellsOf[id] + 1] = spell
        end
    end

    local subclass = {} -- item ID -> its consumable subclass, for consumables only
    for _, row in ipairs(CSV.Records(t.Item, "Item", { "ID", "ClassID", "SubclassID" })) do
        if Int(row.ClassID, "ClassID") == CONSUMABLE then
            subclass[Int(row.ID, "Item.ID")] = Int(row.SubclassID, "SubclassID")
        end
    end

    local list = {}
    for _, row in ipairs(CSV.Records(t.ItemSparse, "ItemSparse",
        { "ID", "Display_lang", "InventoryType", "Flags_0", "RequiredLevel" })) do
        local id = Int(row.ID, "ItemSparse.ID")
        local sub = subclass[id]
        local flags = Int(row.Flags_0, "Flags_0")
        local spells = spellsOf[id]
        if sub and sub ~= ELIXIR and sub ~= FLASK and spells and #spells == 1
            and Int(row.InventoryType, "InventoryType") == 0 and not has(flags, DEPRECATED)
            and not test(row.Display_lang) then
            local gives = restores(effects[spells[1]])
            local spellName = names[spells[1]]
            if gives and gives.over and not (sub == FOOD or spellName == "Food" or spellName == "Drink") then
                gives = nil
            end
            if gives then
                local conjured = has(flags, CONJURED)
                local kind
                if gives.over then
                    kind = conjured and "conjured" or "food"
                else
                    -- A conjured potion (Perishable Healing Potion) is still a potion, on the
                    -- potions' cooldown.
                    kind = conjured and sub ~= POTION and "stone" or "potion"
                end
                list[#list + 1] = { id = id, name = row.Display_lang, kind = kind, health = gives.health,
                    mana = gives.mana, level = math.max(Int(row.RequiredLevel, "RequiredLevel"), 0) }
            end
        end
    end
    table.sort(list, function(a, b)
        return a.id < b.id
    end)

    local out = {
        "-- The items that only give back health or mana, by item ID: { kind, health, mana, level }. `kind`",
        "-- is \"potion\" (at once), \"stone\" (at once and conjured: a healthstone or mana gem), \"food\" (over",
        "-- time, seated: food or drink, never one that makes you Well Fed), or \"conjured\" (a Mage's food",
        "-- or drink). Health and mana are what the use spell gives, at once or every 5 seconds, and level",
        "-- the level the item needs. From the game's Item, ItemSparse, ItemEffect, and SpellEffect tables.",
        "--",
        "-- Generated by " .. script .. " from wago.tools' tables for build " .. build .. ".",
        "-- Don't edit it by hand: run the script again after a patch.",
        "local _, ns = ...",
        "",
        "ns.TableData = ns.TableData or {}",
        "ns.TableData.restores = {",
    }
    for _, entry in ipairs(list) do
        out[#out + 1] = ('    [%d] = { "%s", %d, %d, %d }, -- %s'):format(entry.id, entry.kind, entry.health,
            entry.mana, entry.level, Lua.Comment(entry.name))
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

return M
