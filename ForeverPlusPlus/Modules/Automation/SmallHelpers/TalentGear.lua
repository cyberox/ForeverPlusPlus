-- Small Helpers' Talent Gear Sets: puts on one of the character's equipment sets (Blizzard's
-- Equipment Manager) when they switch between their primary and secondary talents. A set is
-- picked for each of the two, by name, and kept per character, since sets are a character's own.
--
-- Asked for by xh43k (2026-12-04). **Unverified** in game: which event tells of the switch on
-- Forever, and that C_EquipmentSet.UseEquipmentSet works from an addon here. So it listens to
-- every talent event the client has and only acts when the set in use (ns.Talents.Group) is
-- another than last time, looking once more a second later in case the game still answers with
-- the old one while the event fires. Gear can't be changed in combat, so the set waits for the
-- fight to end.
local _, ns = ...

local ipairs, format = ipairs, string.format

local L = ns.L
local Equipment, Talents = ns.Equipment, ns.Talents

-- A dropdown's value for a set is its name behind this, so no set's name can be the None choice.
local NONE = "none"
local PREFIX = "set:"

local module = ns.modules.SmallHelpers:NewPart({
    key = "talentGear", name = L.TALENTGEAR_TITLE, description = L.TALENTGEAR_DESC,
    section = L.TALENTGEAR_TITLE,
}, {
    talentGear = false,
    talentGearPrimary = NONE, -- shown from talentGearSets[1]
    talentGearSecondary = NONE, -- shown from talentGearSets[2]
    talentGearChat = "global",
    talentGearSets = {}, -- [1] and [2]: the set's name for the primary and the secondary talents
})
module.added = "2.0.0"
module.perCharacter = { talentGearSets = true }
module.chatKey = "talentGearChat"

function module:IsAvailable()
    return Equipment.HasSets()
end

module.notice = { text = L.TALENTGEAR_NOTICE }

-- The picks, or nil before the saved settings are read.
local function picks()
    local db = module.db
    return db and db.talentGearSets
end

-- Both dropdowns' choices: None, the character's sets, and a picked set that's gone (or not read
-- yet at login), so a pick always shows. One table, filled again in place, since Settings keeps it.
local choices = { { NONE, L.TALENTGEAR_NONE } }
local function fill()
    for i = #choices, 2, -1 do
        choices[i] = nil
    end
    local seen = {}
    for _, set in ipairs(Equipment.Sets()) do
        if not seen[set.name] then
            seen[set.name] = true
            choices[#choices + 1] = { PREFIX .. set.name, set.name }
        end
    end
    local picked = picks()
    for group = 1, 2 do
        local name = picked and picked[group]
        if name and not seen[name] then
            seen[name] = true
            choices[#choices + 1] = { PREFIX .. name, name }
        end
    end
end

local function setOption(key, group, name)
    return {
        key = key,
        name = name,
        description = L.TALENTGEAR_SET_DESC,
        choices = choices,
        linked = {
            get = function()
                fill()
                local picked = picks()
                local set = picked and picked[group]
                return set and PREFIX .. set or NONE
            end,
            set = function(value)
                local picked = picks()
                if picked then
                    picked[group] = ns.IsText(value) and value ~= NONE and value:sub(#PREFIX + 1) or nil
                end
            end,
        },
    }
end

module:AddOptions({
    setOption("talentGearPrimary", 1, L.TALENTGEAR_PRIMARY),
    setOption("talentGearSecondary", 2, L.TALENTGEAR_SECONDARY),
    ns.ChatOption({ key = "talentGearChat", description = L.TALENTGEAR_CHAT_DESC }),
})

-- The Settings page's example: the set picked for the talents in use, or for the others.
function module:example()
    local picked = picks()
    local name = picked and (picked[Talents.Group()] or picked[1] or picked[2])
    return name and format(L.TALENTGEAR_EQUIPPED, name) or nil
end

local last -- the talent set in use as last seen

local function look()
    local group = Talents.Group()
    if group == last then
        return
    end
    last = group
    ns.AfterCombat(function()
        -- By the end of a fight the part may be off, or the talents switched back.
        local picked = picks()
        local name = picked and picked[group]
        if not (module.enabled and name) or Talents.Group() ~= group then
            return
        end
        if Equipment.UseSet(name) then
            module:Print(format(L.TALENTGEAR_EQUIPPED, name))
        end
    end)
end

local lookLater = ns.Frames.Coalesce(look, 1, module)
local function onTalentsChanged()
    look()
    lookLater()
end

-- A set made, renamed, or deleted: the dropdowns list them again.
local function onSetsChanged()
    fill()
    ns.RefreshSetting("SmallHelpers")
end

-- Whatever is worn at login, after a loading screen, or when the part turns on stays: only a
-- switch changes gear. The game may not say which talents are in use until the world is entered.
local function remember()
    last = Talents.Group()
end

function module:OnEnable()
    remember()
    self:On("PLAYER_ENTERING_WORLD", remember)
    for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE",
        "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED" }) do
        if ns.HasEvent(event) then
            self:On(event, onTalentsChanged)
        end
    end
    if ns.HasEvent("EQUIPMENT_SETS_CHANGED") then
        self:On("EQUIPMENT_SETS_CHANGED", onSetsChanged)
    end
end
