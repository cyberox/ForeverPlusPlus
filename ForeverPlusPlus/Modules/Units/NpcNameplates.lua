-- NPC Nameplates: friendly NPCs always show their name, with their title (<Innkeeper>) and level
-- beside it, and the health bar only shows while they're hurt or in combat. Players' pets,
-- totems, and companions can keep Blizzard's plate instead, each kind with its own option.
-- The plates themselves are ns.FriendlyPlates; this module picks the colors and the title line.
local _, ns = ...

local L = ns.L
local Units = ns.Units

local module = ns.NewModule("NpcNameplates", L.NPCNAMEPLATES_DESC, ns.FriendlyPlates.Defaults({
    nameColor = "reaction", -- "reaction" (as its tooltip), "green" (as in the world), or "white"
    titles = "always", -- "always", "hidden" (only without the bar), or "off"
    titleColor = "name", -- "name" (the name's color), "gray", or "green"
    -- Players' summons left to Blizzard's plate, by kind (see Units.SummonKind)
    skipPets = false, -- pets, minions, and guardians
    skipTotems = false,
    skipCompanions = false,
}))
module.title = L.NPCNAMEPLATES_TITLE
module.category = "units"
module.quickToggle = "nameplates"

-- Health Bar When Hurt (a checkbox) became Health Bar, with Never: off meant only in combat.
ns.Migrate(5, function(db)
    ns.FriendlyPlates.MigrateHealthBar(db.settings and db.settings.NpcNameplates)
end)

-- Laid out like Player Nameplates: general, the name, then the title line, then summons.
module.options = ns.FriendlyPlates.Options(L.NPCNAMEPLATES_HEALTH_BAR_DESC, {
    {
        key = "nameColor", name = L.PLATES_NAME_COLOR, description = L.NPCNAMEPLATES_NAME_COLOR_DESC,
        choices = {
            { "green", L.PLATES_COLOR_GREEN },
            { "white", L.PLATES_COLOR_WHITE },
            { "reaction", L.PLATES_COLOR_REACTION },
        },
        section = L.PLATES_SECTION_NAME, changed = "1.10.0",
    },
    ns.PlateLabel.NameSizeOption(L.PLATES_SECTION_NAME),
    {
        key = "titles", name = L.NPCNAMEPLATES_TITLES, description = L.NPCNAMEPLATES_TITLES_DESC,
        choices = ns.PlateLabel.SUBTITLE_CHOICES, section = L.NPCNAMEPLATES_SECTION_TITLE,
    },
    {
        key = "titleColor", name = L.NPCNAMEPLATES_TITLE_COLOR, description = L.NPCNAMEPLATES_TITLE_COLOR_DESC,
        choices = {
            { "name", L.NPCNAMEPLATES_TITLE_COLOR_NAME },
            { "gray", L.PLATES_COLOR_GRAY },
            { "green", L.PLATES_COLOR_GREEN },
        },
        requires = "titles", section = L.NPCNAMEPLATES_SECTION_TITLE,
    },
    {
        key = "skipPets", name = L.NPCNAMEPLATES_SKIP_PETS, description = L.NPCNAMEPLATES_SKIP_PETS_DESC,
        section = L.NPCNAMEPLATES_SECTION_SUMMONS, added = "0.9.0",
    },
    {
        key = "skipTotems", name = L.NPCNAMEPLATES_SKIP_TOTEMS,
        description = L.NPCNAMEPLATES_SKIP_TOTEMS_DESC, section = L.NPCNAMEPLATES_SECTION_SUMMONS,
        added = "0.9.0",
    },
    {
        key = "skipCompanions", name = L.NPCNAMEPLATES_SKIP_COMPANIONS,
        description = L.NPCNAMEPLATES_SKIP_COMPANIONS_DESC, section = L.NPCNAMEPLATES_SECTION_SUMMONS,
        added = "0.9.0",
    },
    {
        key = "centerLine", name = L.PLATES_CENTER_LINE_NPC, description = L.PLATES_CENTER_LINE_DESC,
        debug = true, section = L.DEBUG_SECTION_LAYOUT,
    },
})

local NAME_COLORS = {
    green = { 0.1, 1, 0.1 }, -- the green of friendly NPC names in the world
    white = { 1, 1, 1 },
}
local TITLE_COLORS = ns.FriendlyPlates.SUBTITLE_COLORS
local UnitSelectionColor = UnitSelectionColor

-- r, g, b for the name. Reaction is the color the game's tooltip gives the NPC's name (orange for
-- an unfriendly Timbermaw furbolg, not the green every friendly plate gets). While that reaction
-- is secret, the game's own selection color, which the default nameplates' names use, goes to the
-- font string as it is: the same hues, and a widget setter takes a secret.
local function nameColor(unit)
    local choice = module.db.nameColor
    if choice == "reaction" and unit then
        local color = ns.Colors.Reaction(unit)
        if color then
            return color.r, color.g, color.b
        elseif UnitSelectionColor then
            local r, g, b = UnitSelectionColor(unit)
            return r, g, b
        end
    end
    local color = NAME_COLORS[choice] or NAME_COLORS.green
    return color[1], color[2], color[3]
end

local style = { icons = false }

style.NameColor = nameColor

function style.Subtitle(unit)
    local mode = module.db.titles
    if mode == "off" then
        return nil, mode
    end
    return Units.Title(unit), mode
end

function style.SubtitleColor(unit)
    return TITLE_COLORS[module.db.titleColor] or { nameColor(unit) }
end

-- Blizzard's friendly NPC nameplates can be turned off after this module turns them on, and then
-- there are no plates to draw on.
local SHOW_NPCS = { "nameplateShowFriendlyNpcs", "nameplateShowFriendlyNPCs" }
-- Players' pets, minions, and guardians have a plate only with Blizzard's Minions setting under
-- Friendly Player Nameplates on, which is off by default (Blizzard_SettingsDefinitions_Frame's
-- Nameplates.lua). Without it they keep the game's blue name in the world, whatever Skip Pets
-- says. The player's choice, so a notice with a button and not a CVar we set.
local SHOW_MINIONS = "nameplateShowFriendlyPlayerMinions"
module.notice = {
    ns.CVars.OffNotice(module, SHOW_NPCS, L.PLATES_BLIZZARD_OFF, L.NPCNAMEPLATES_BLIZZARD_OFF_DESC),
    ns.CVars.OffNotice(module, SHOW_MINIONS, L.NPCNAMEPLATES_MINIONS_OFF, L.NPCNAMEPLATES_MINIONS_OFF_DESC),
}

local plates = ns.FriendlyPlates.New(module, {
    players = false,
    cvars = {
        { names = SHOW_NPCS, value = "1" },
    },
    style = style,
    -- A player's pet or summon has the player's name in its title ("Thrall's Minion"), which
    -- reads as clutter on a name-only plate.
    Skip = function(unit)
        local db = module.db
        if not (db.skipPets or db.skipTotems or db.skipCompanions) then
            return false
        end
        local kind = Units.SummonKind(unit)
        return kind == "pet" and db.skipPets or kind == "totem" and db.skipTotems
            or kind == "companion" and db.skipCompanions or false
    end,
})

-- A reputation that crosses into another standing changes the reaction of every NPC of that
-- faction on screen. A single unit's reaction changing (UNIT_FACTION) lays its plate out again in
-- ns.FriendlyPlates.
module:OnWhile(function(db) return db.nameColor == "reaction" end, {
    UPDATE_FACTION = function() plates:Refresh() end,
})
