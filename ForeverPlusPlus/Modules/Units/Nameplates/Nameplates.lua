-- Nameplates: what's drawn on, and changed about, Blizzard's nameplates, in parts: Player
-- Nameplates, NPC Nameplates, Quest Nameplates, Nameplate Colors, Nameplate Combo Points, Nameplate
-- Highlight, and Dungeon Nameplates. Each part is a file in this folder, written as the module it
-- was. They share this page and the nameplate preview; Player and NPC Nameplates also share the
-- friendly plates' code (Lib/FriendlyPlates.lua, Lib/PlateLabel.lua).
--
-- Up to 1.10.0 each was a module: PlayerNameplates, NpcNameplates, QuestNameplates,
-- NameplateColors, NameplateComboPoints, and DungeonNameplates (Nameplate Highlight was never
-- released as one). Their settings had the same plain names (`healthBar`, `nameSize`, `outline`,
-- `size`, `icon`, `preview`, and the `saved` table of the player's own CVar values), so every
-- setting takes its part's prefix here (ns.Prefixed: Player Nameplates' `healthBar` is
-- `playerHealthBar`), and each part goes on reading its plain names through a view of them. The
-- move below (layout 44) gives each old module's on/off to its part and its settings and data to
-- this module.
local _, ns = ...

local ipairs = ipairs

local L = ns.L
local Store = ns.Store
local Key = ns.Prefixed.Key

local module = ns.NewModule("Nameplates", L.NAMEPLATES_DESC, {
    enabled = true,
})
module.title = L.NAMEPLATES_TITLE
module.category = "units"
-- No `added`: its parts are older than it.

-- What every friendly plate module had (Lib/FriendlyPlates.lua's Defaults, as 1.10.0 had them).
local PLATE = { "healthBar", "nameSize", "level", "levelFrame", "levelSize", "buffs", "centerLine" }

-- Each old module: its part, its prefix, whether it was on by default, and its settings, the ones
-- 1.10.0 had first (`released` of them), then those added since, which only a tester has saved.
-- `data` is the table of the player's own CVar values a part holds while it's on, which must come
-- along: dropped, a CVar it had set would never be put back.
local OLD = {
    { old = "PlayerNameplates", part = "players", prefix = "player", plate = true, released = 29,
        title = "PLAYERNAMEPLATES_TITLE", description = "PLAYERNAMEPLATES_DESC",
        keys = { "nameColor", "lightRogue", "titles", "roleplayName", "roleplayColor", "roleplayIcon", "dimOthers",
            "dimAmount", "iconSize", "classIcon", "classIconStyle", "classIconOrder", "recentAllies", "groupColor",
            "groupBar", "friendColor", "friendBar", "enemyColor", "enemyBar", "enemyFlagged", "enemyClassIcon",
            "guildNames", "guildColor", "guildHighlight", "socialIcons", "groupIcon", "iconSide", "instanceNames",
            "testIcons", "outline" },
        data = { "saved" } },
    { old = "NpcNameplates", part = "npcs", prefix = "npc", plate = true, released = 6,
        title = "NPCNAMEPLATES_TITLE", description = "NPCNAMEPLATES_DESC",
        keys = { "nameColor", "titles", "titleColor", "skipPets", "skipTotems", "skipCompanions", "outline" },
        data = { "saved" } },
    { old = "QuestNameplates", part = "quests", prefix = "quest", released = 12,
        title = "QUESTNAMEPLATES_TITLE", description = "QUESTNAMEPLATES_DESC",
        keys = { "progress", "party", "completed", "completedCount", "drops", "icon", "side", "size", "spacing",
            "color", "outline", "testIcons", "smooth" } },
    { old = "NameplateColors", part = "colors", prefix = "color", released = 5, default = false,
        title = "NAMEPLATECOLORS_TITLE", description = "NAMEPLATECOLORS_DESC",
        keys = { "boss", "rare", "elite", "caster", "preview" } },
    { old = "NameplateComboPoints", part = "comboPoints", prefix = "combo", released = 4,
        title = "NAMEPLATECOMBO_TITLE", description = "NAMEPLATECOMBO_DESC",
        keys = { "icon", "position", "size", "preview" } },
    -- Never released as a module, so nothing answers for its name: only a tester has it saved.
    { old = "NameplateHighlight", part = "highlight", prefix = "highlight", released = 0, default = false,
        keys = { "strength" } },
    { old = "DungeonNameplates", part = "dungeons", prefix = "dungeon", released = 5, default = false,
        title = "DUNGEONPLATES_TITLE", description = "DUNGEONNAMEPLATES_DESC",
        keys = { "friendlyPlayers", "friendlyNpcs", "minions", "minorEnemies", "battlegrounds" },
        data = { "saved" } },
}

-- An old module's settings as a list, the friendly plates' own first.
local function settingsOf(each)
    local keys = {}
    for _, key in ipairs(each.plate and PLATE or {}) do
        keys[#keys + 1] = key
    end
    for _, key in ipairs(each.keys) do
        keys[#keys + 1] = key
    end
    return keys, #keys - #each.keys + each.released
end

Store.Move(44, function(root, db)
    local parts = {}
    for _, each in ipairs(OLD) do
        local keys = {}
        for _, key in ipairs(settingsOf(each)) do
            keys[Key(each.prefix, key)] = key
        end
        for _, key in ipairs(each.data or {}) do
            keys[Key(each.prefix, key)] = key
        end
        parts[#parts + 1] = { old = each.old, part = each.part, default = each.default, keys = keys }
    end
    Store.MergeParts(root, "Nameplates", parts, db)
end)

for _, each in ipairs(OLD) do
    if each.title then
        local keys, released = settingsOf(each)
        local options = {}
        for i = 1, released do
            options[keys[i]] = Key(each.prefix, keys[i])
        end
        Store.ModuleMoved(each.old, { module = "Nameplates", part = each.part, title = each.title,
            description = each.description, options = options })
    end
end
