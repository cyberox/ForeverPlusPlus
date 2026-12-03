-- Trainers' Trainer Spells: a panel beside the spellbook listing the class spells a trainer
-- teaches, as available now, coming at later levels, and already known, with each one's level and,
-- once a class trainer's window has shown it, its cost. The spells and the rules are
-- ns.TrainerSpells'; TrainerSpellsPanel.lua draws them.
--
-- The panel is ours, parented to Blizzard's PlayerSpellsFrame and shown beside its spellbook, with
-- a tab of ours after the spellbook's category tabs that shows and hides it. It is
-- never a tab inside that window: adding one is Blizzard's CategoryTabSystem:AddIconTab, which run
-- from our code would taint the spellbook the player casts from.
local _, ns = ...

local C_AddOns = C_AddOns

local L = ns.L
local TrainerSpells = ns.TrainerSpells

local ADDON = "Blizzard_PlayerSpells" -- the spellbook's load-on-demand addon

-- A part of Trainers.
local module = ns.modules.Trainers:NewPart({
    key = "trainerSpells", name = L.TRAINERSPELLS_TITLE, description = L.TRAINERSPELLS_DESC,
    section = L.TRAINERSPELLS_TITLE,
}, {
    trainerSpells = false,
    available = true,
    upcoming = true,
    known = false,
    outranked = false,
    closed = {}, -- `on` while this character has closed the panel, until the spellbook's button
})
module.perCharacter = { closed = true }
module.added = "2.0.0"
module.internal = {}
local internal = module.internal

-- Whether the What's Training addon is on, which lists the same spells.
local function whatsTraining()
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("WhatsTraining") and true or false
end

module.notice = {
    { text = L.TRAINERSPELLS_NOTICE_COSTS, description = L.TRAINERSPELLS_NOTICE_COSTS_DESC },
    {
        text = L.TRAINERSPELLS_NOTICE_WHATSTRAINING,
        description = L.TRAINERSPELLS_NOTICE_WHATSTRAINING_DESC,
        shown = whatsTraining,
    },
}

module:AddOptions({
    { key = "available", name = L.TRAINERSPELLS_AVAILABLE, description = L.TRAINERSPELLS_AVAILABLE_DESC },
    { key = "upcoming", name = L.TRAINERSPELLS_UPCOMING, description = L.TRAINERSPELLS_UPCOMING_DESC },
    { key = "known", name = L.TRAINERSPELLS_KNOWN, description = L.TRAINERSPELLS_KNOWN_DESC },
    {
        key = "outranked", name = L.TRAINERSPELLS_OUTRANKED, description = L.TRAINERSPELLS_OUTRANKED_DESC,
        requires = "known",
    },
})

-- Redraws the panel once a burst of events is over (Panel.lua sets internal.Refresh).
local queueRefresh = ns.Frames.Coalesce(function()
    if internal.Refresh then
        internal.Refresh()
    end
end, 0.2, module)
internal.queueRefresh = queueRefresh

-- A class trainer's window: keep its costs, and redraw when one is new.
local function onTrainer()
    if TrainerSpells.ReadTrainer() then
        queueRefresh()
    end
end

-- A spell's name or rank finished loading: redraw if the panel was waiting for it.
local function onSpellData(_, spellID)
    if internal.waiting and ns.IsNumber(spellID) and internal.waiting[spellID] then
        internal.waiting[spellID] = nil
        queueRefresh()
    end
end

local function attach()
    if internal.Attach then
        internal.Attach()
    end
end

function module:OnEnable()
    self:On("TRAINER_SHOW", onTrainer)
    self:On("TRAINER_UPDATE", onTrainer)
    self:On("SPELLS_CHANGED", queueRefresh)
    self:On("PLAYER_LEVEL_UP", queueRefresh)
    self:On("SPELL_DATA_LOAD_RESULT", onSpellData)
    -- A spell's text (its rank) can arrive after its data; Blizzard's spellbook redraws on this.
    if ns.HasEvent("SPELL_TEXT_UPDATE") then
        self:On("SPELL_TEXT_UPDATE", function(_, spellID)
            if internal.askedRank and ns.IsNumber(spellID) and internal.askedRank[spellID] then
                queueRefresh()
            end
        end)
    end
    ns.AddOns.WhenLoaded(ADDON, attach)
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, attach)
    if internal.panel then
        internal.panel:Hide()
    end
    if internal.toggle then
        internal.toggle:Hide()
    end
end

function module:OnOptionChanged()
    queueRefresh()
end
