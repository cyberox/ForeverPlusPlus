-- Item Marks: what's drawn on an item's icon to say something about the item, in parts: Already
-- Known, Unusable Items Tint, Appearance Icons, Upgrade Arrows (with its stat weights page),
-- Disenchant Icons, Item Levels, Bind on Equip Marks, and Equipment Set Icons. Each part is a file in this folder, written as the module it
-- was. They share this page and the bag preview, and nothing else: each walks the item buttons for
-- itself (ItemButtons.Walk) and keeps its own answers.
--
-- Up to 1.10.0 each was a module: AlreadyKnown, UnusableItemsTint, AppearanceIcons, UpgradeArrows,
-- DisenchantIcons, and ItemLevels. Their settings had the same plain names (`corner`, `size`,
-- `padding`, `bags`, `merchant`), so each takes its part's prefix here, the one its part gives
-- ItemButtons (`ItemButtons.Key`: Already Known's `corner` is `knownCorner`). The move below
-- (layout 43) gives each old module's on/off to its part and its settings and data to this module.
local _, ns = ...

local ipairs = ipairs

local L = ns.L
local Store = ns.Store
local Key = ns.ItemButtons.Key

local module = ns.NewModule("ItemMarks", L.ITEMMARKS_DESC, {
    enabled = true,
})
module.title = L.ITEMMARKS_TITLE
module.group = "items"
-- No `added`: its parts are older than it.

-- Each old module: its part, its prefix, whether it was on by default, and its settings, the ones
-- 1.10.0 had first (`released` of them), then those added since, which only a tester has saved.
local OLD = {
    { old = "AlreadyKnown", part = "alreadyKnown", prefix = "known", released = 9,
        title = "ALREADYKNOWN_TITLE", description = "ALREADYKNOWN_DESC",
        keys = { "style", "corner", "size", "padding", "merchant", "auction", "bags", "mail", "loot", "tint" } },
    { old = "UnusableItemsTint", part = "unusableTint", prefix = "unusable", released = 5,
        title = "UNUSABLEITEMSTINT_TITLE", description = "UNUSABLEITEMSTINT_DESC",
        keys = { "bags", "bank", "merchant", "auction", "loot", "bandages" } },
    { old = "AppearanceIcons", part = "appearanceIcons", prefix = "appearance", released = 11,
        title = "APPEARANCEICONS_TITLE", description = "APPEARANCEICONS_DESC",
        keys = { "corner", "size", "padding", "bags", "bank", "merchant", "auction", "loot", "professions",
            "recipeSpot", "hideLine" } },
    { old = "UpgradeArrows", part = "upgradeArrows", prefix = "upgrade", released = 20, default = false,
        presets = { developer = true },
        title = "UPGRADEARROWS_TITLE", description = "UPGRADEARROWS_DESC",
        keys = { "threshold", "corner", "downCorner", "size", "padding", "percent", "tooltip", "scores",
            "downgrades", "higher", "ahead", "later", "tools", "bags", "reagentBag", "bank", "merchant", "loot",
            "quests", "auction", "outline", "smooth", "armorType" },
        -- The weights the player changed, kept under their own names: no other part has such data.
        -- And 1.0.2's one tree for the account, which a character's step still has to take
        -- (UpgradeArrows.lua): every account step runs before any character's.
        data = { "weights", upgradeProfile = "profile" } },
    { old = "DisenchantIcons", part = "disenchantIcons", prefix = "disenchant", released = 13, default = false,
        title = "DISENCHANTICONS_TITLE", description = "DISENCHANTICONS_DESC",
        keys = { "enchanter", "skipSold", "icon", "opacity", "border", "tooltip", "corner", "size", "padding",
            "bags", "bank", "auction", "loot" } },
    { old = "ItemLevels", part = "itemLevels", prefix = "level", released = 11, default = false,
        title = "ITEMLEVELS_TITLE", description = "ITEMLEVELS_DESC",
        keys = { "corner", "padding", "size", "outline", "smooth", "bags", "bank", "merchant", "auction", "loot",
            "overAddon" } },
}

Store.Move(43, function(root, db)
    local parts = {}
    for _, each in ipairs(OLD) do
        local keys = {}
        for _, key in ipairs(each.keys) do
            keys[Key(each.prefix, key)] = key
        end
        for new, key in pairs(each.data or {}) do
            if type(new) == "number" then
                keys[#keys + 1] = key
            else
                keys[new] = key
            end
        end
        parts[#parts + 1] = { old = each.old, part = each.part, default = each.default, presets = each.presets,
            keys = keys }
    end
    Store.MergeParts(root, "ItemMarks", parts, db)
end)
-- The talent tree each character judges gear by.
ns.MigrateCharacter(43, function(char)
    Store.MoveCharacterData(char, "UpgradeArrows", "ItemMarks", { "trees" })
end)

for _, each in ipairs(OLD) do
    local options = {}
    for i = 1, each.released do
        options[each.keys[i]] = Key(each.prefix, each.keys[i])
    end
    Store.ModuleMoved(each.old, { module = "ItemMarks", part = each.part, title = each.title,
        description = each.description, options = options })
end
