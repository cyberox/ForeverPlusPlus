-- Action Bars' Spell Ranks (a module of its own, SpellRanks, up to 1.10.0): marks the spells on
-- your action bars that have a higher rank you already know, so a rank 1 Fireball left on the bar
-- after leveling stands out. A small warning badge (or a red
-- tint) sits over the button, and spell tooltips say which rank is the best you know. /fpp ranks
-- lists them in chat. Action buttons are protected, so the marks are our own frames and textures
-- on them and we only read which spell is in each slot. The game has no combat log for addons, and none is
-- needed: slots and spells change out of combat, and the marks refresh after a short wait.
local _, ns = ...

local ipairs, pairs, format, pcall = ipairs, pairs, string.format, pcall
local C_Spell, InCombatLockdown = C_Spell, InCombatLockdown
local GetCursorInfo, PlaceAction, ClearCursor = GetCursorInfo, PlaceAction, ClearCursor
local Enum, GameTooltip = Enum, GameTooltip

local L = ns.L
local readable = ns.IsReadable
local Frames = ns.Frames
local ActionButtons, Spellbook, ItemButtons = ns.ActionButtons, ns.Spellbook, ns.ItemButtons

local module = ns.modules.ActionBars:NewPart({
    key = "spellRanks", name = L.SPELLRANKS_TITLE, description = L.SPELLRANKS_DESC,
    section = L.SPELLRANKS_TITLE,
}, {
    style = "badge", -- "badge" or "tint"
    corner = "TOPRIGHT", -- where the badge sits on the button
    rankSize = 18, -- the badge's size, in pixels, like every mark's
    padding = 1, -- how far the badge sits in from its corner, in pixels
    tooltip = true, -- say the best known rank in spell tooltips
    replace = false, -- put the best rank on the bars when a spell is learned
    spellRanksChat = "global",
})
module.chatKey = "spellRanksChat"

-- The badge's corner, size, and padding matter only while the mark is the badge.
local function hasBadge(db)
    return db.style == "badge"
end

module:AddOptions(ns.Options({
    {
        key = "style", name = L.SPELLRANKS_STYLE, description = L.SPELLRANKS_STYLE_DESC,
        choices = {
            { "badge", L.SPELLRANKS_STYLE_BADGE },
            { "tint", L.SPELLRANKS_STYLE_TINT },
        },
    },
    -- On action buttons, where no other mark goes; few enough options for no sections.
    ItemButtons.MarkOptions(module, {
        section = false, shown = hasBadge, added = "1.2.0",
        corner = { description = L.SPELLRANKS_CORNER_DESC },
        size = { key = "rankSize", name = L.SPELLRANKS_SIZE },
    }),
    { key = "tooltip", name = L.SPELLRANKS_TOOLTIP, description = L.SPELLRANKS_TOOLTIP_DESC },
    { key = "replace", name = L.SPELLRANKS_REPLACE, description = L.SPELLRANKS_REPLACE_DESC, added = "1.7.0" },
    ns.ChatOption({ key = "spellRanksChat", description = L.SPELLRANKS_CHAT_DESC }),
}))

local DELAY = 0.2 -- seconds to wait for a burst of changes to settle
local ACTION_BUTTON = 45 -- a standard action button's width (ActionBarButtonTemplate)

local ALERT_ATLAS = "services-icon-warning" -- Blizzard's yellow warning triangle, when it exists
local ALERT_FILE = "Interface\\DialogFrame\\DialogAlertIcon" -- and its older art

local known -- spell name -> the highest rank known, or nil until scanned
local bestID = {} -- spell name -> that rank's spell ID
local lowSlots = {} -- { bar, slot, spellID, rank, best } for every marked button, in bar order
local lastCount = 0

-- A spell ID's name and rank don't change between spellbook scans, so they're kept until the next
-- one (dropped wherever `known` is): spellID -> { name, rank }.
local rankOf = {}

-- The spell's name and rank, or nil while the game hasn't loaded its data (it is asked for, and
-- SPELL_DATA_LOAD_RESULT refreshes us).
local function spellRank(spellID)
    local hit = rankOf[spellID]
    if hit then
        return hit[1], hit[2]
    end
    local name, text = C_Spell.GetSpellName(spellID), C_Spell.GetSpellSubtext(spellID)
    if not name or text == nil then
        if C_Spell.RequestLoadSpellData then
            C_Spell.RequestLoadSpellData(spellID)
        end
        return nil
    end
    if not readable(text) then
        return name, nil
    end
    local rank = Spellbook.Rank(spellID)
    rankOf[spellID] = { name, rank }
    return name, rank
end

-- Forever's own answer to whether a spell is the highest rank you know, which its action bars use
-- to light up spells missing from them (C_ActionBar.IsHighestSpellRank, build 70755, Camelot's
-- ActionButtonUtilOverrides.lua). Its argument can't be secret for us (AllowedWhenUntainted), so
-- only a readable ID is asked. Nil when the client has no such call or can't say.
local isHighest = C_ActionBar and C_ActionBar.IsHighestSpellRank
local function gameSaysHighest(spellID)
    if not (isHighest and readable(spellID)) then
        return nil
    end
    local ok, top = pcall(isHighest, spellID)
    if ok and readable(top) then
        return top and true or false
    end
    return nil
end

-- The spell's name, rank, and the best rank known when a higher one is known, or nil. The
-- spellbook scan gives the number; the game's own check, where it has one, has the last word, so
-- a spell the game calls the highest (another spell with the same name, a rank text we read
-- wrong) is never marked.
local function lowerRank(spellID)
    local name, rank = spellRank(spellID)
    local best = name and rank and known and known[name]
    if not (best and rank < best) or gameSaysHighest(spellID) then
        return nil
    end
    return name, rank, best
end

-- Every spell in your spellbook's highest rank by name (Spellbook.Ranks leaves out passives and
-- the other spec's spells, which can't be put on the bar).
local function scan()
    local best = {}
    bestID = {}
    local ranks, complete = Spellbook.Ranks()
    for name, list in pairs(ranks) do
        best[name] = list[#list].rank
        bestID[name] = list[#list].id
    end
    return best, complete
end

-- The spell a button's slot holds, or nil for an empty slot or an item, or a macro with no spell.
local function slotSpell(button)
    local kind, id, subType = ActionButtons.Content(button)
    if not (kind and id) then
        return nil
    end
    if kind == "macro" then
        -- A macro that shows a spell gives that spell's ID, not the macro's index (Mainline).
        return readable(subType) and subType == "spell" and id or nil
    end
    return kind == "spell" and id or nil
end

-- A mark or tint is made out of combat only (Lib/ActionButtons.lua). The badge is a frame over the
-- button, on top of everything; the tint is red laid over the icon in its rounded shape, under the
-- button's frame, cooldown, and text.
local marks = ActionButtons.Marks(function(frame)
    frame.badge = frame:CreateTexture(nil, "OVERLAY", nil, 2)
    if Frames.HasAtlas(ALERT_ATLAS) then
        frame.badge:SetAtlas(ALERT_ATLAS)
    else
        frame.badge:SetTexture(ALERT_FILE)
    end
end)
local tints = ActionButtons.Tints({ 1, 0.1, 0.1, 0.4 })

local function mark(button, on)
    local tint = module.db.style == "tint"
    tints.Set(button, on and tint)
    local badge = on and not tint
    local frame = badge and marks.Get(button) or marks.Find(button)
    if not frame then
        return
    end
    frame:SetShown(badge)
    -- Inside the button's corner: past its edge, the next button over draws on top of it. Badge
    -- Size is a standard action button's; smaller or bigger bars get it in proportion.
    local db = module.db
    local size = ItemButtons.MarkSize(frame, db.rankSize, ACTION_BUTTON)
    frame.badge:SetSize(size, size)
    ItemButtons.PlaceInCorner(frame.badge, frame, db.corner, db.padding)
end

-- The sample bar (Lib/Previews.lua): the mark on the one button that stands for a lower rank.
module.preview = {
    stage = "actionbar",
    situations = {}, -- a rank is the same in or out of range, so the mark shows alone
    paint = function(stage, on)
        for _, button in ipairs(stage.buttons) do
            mark(button, on and button.sample.lowRank or false)
        end
    end,
}

-- Highest Rank on Bars: puts the best rank known in the button's slot in place of the lower one, as
-- dragging it there from the spellbook would. Only a slot that holds the spell itself: a macro
-- names its own rank. The cursor has to be empty, since the spell goes through it, and the lower
-- rank the slot hands back is dropped. True when the slot now holds the best rank.
-- **Unverified** in game: C_Spell.PickupSpell and PlaceAction from an event, out of combat.
local function replace(button, name)
    local action, id = button.action, bestID[name]
    local pickup = C_Spell.PickupSpell
    if not (id and pickup and PlaceAction and ClearCursor and readable(action) and action)
        or ActionButtons.Content(button) ~= "spell" or GetCursorInfo() then
        return false
    end
    local ok = pcall(function()
        pickup(id)
        if GetCursorInfo() == "spell" then
            PlaceAction(action)
        end
        ClearCursor()
    end)
    local kind, now = ActionButtons.Content(button)
    return ok and kind == "spell" and now == id
end

-- The spellbook scan's own row on the Profiler page. Profiler.Call keeps one result, so the
-- scan's two come back as a pair.
local Profiler = ns.Profiler
local PART_SCAN = Profiler.Part(module, L.SPELLRANKS_PART_SCAN)
local scanned = {}

local function scanBoth()
    scanned[1], scanned[2] = scan()
    return scanned
end

-- A line said in chat about `count` spells: `forms` SPELLRANKS_REPLACED or SPELLRANKS_FOUND.
local function countText(forms, count)
    return format(ns.Text.Plural(forms, count), count)
end

-- The Settings page's example: a level up's new ranks, put on the bars with Highest Rank on Bars
-- on, else counted.
function module:example()
    return countText(self.db.replace and L.SPELLRANKS_REPLACED or L.SPELLRANKS_FOUND, 3)
end

local function refresh()
    if not module.enabled then
        return
    end
    if not known then
        local result = Profiler.Call(PART_SCAN, scanBoth)
        local complete
        known, complete = result[1], result[2]
        -- Usable as it is; when data was still loading, SPELL_DATA_LOAD_RESULT scans again.
        module.incomplete = not complete
    end
    lowSlots = {}
    local replaced = 0
    -- Highest Rank on Bars, once after a spell is learned; in combat it waits for the next refresh.
    local replacing = module.replace and module.db.replace and not InCombatLockdown()
    ActionButtons.Each(function(button, bar, slotNumber)
        local low = false
        local spellID = slotSpell(button)
        if spellID then
            local name, rank, best = lowerRank(spellID)
            if best and replacing and replace(button, name) then
                replaced = replaced + 1
            elseif best then
                low = true
                lowSlots[#lowSlots + 1] = { bar = bar, slot = slotNumber,
                    spellID = spellID, rank = rank, best = best }
            end
        end
        mark(button, low)
    end)
    if not InCombatLockdown() then
        module.replace = false
    end
    if replaced > 0 then
        module:Print(countText(L.SPELLRANKS_REPLACED, replaced))
    end
    -- Say it once when a level or a new spell adds marks, not on every bar change.
    if #lowSlots > lastCount and module.announce then
        module:Print(countText(L.SPELLRANKS_FOUND, #lowSlots))
    end
    lastCount = #lowSlots
    module.announce = false
end

local schedule = Frames.Coalesce(refresh, DELAY, module)

local function queue()
    if module.enabled then
        schedule()
    end
end

local function onSpellsChanged()
    known, rankOf = nil, {}
    queue()
end

-- Only a new spell or a level is worth a chat line; SPELLS_CHANGED also fires at every login.
local function onLearned()
    module.announce = true
    module.replace = true
    onSpellsChanged()
end

local function onLoaded()
    if module.incomplete then
        known, rankOf = nil, {}
    end
    queue()
end

-- Adds "Higher Rank Known: Rank 7" to a spell's tooltip when a higher rank than this one is
-- known, shaped like our item tooltip lines (white label, value at the right edge) so it doesn't
-- read as part of the gold spell description.
local function onTooltip(tooltip, data)
    if not (module.db.tooltip and known and tooltip == GameTooltip
        and data and readable(data.id) and data.id) then
        return
    end
    local _, _, best = lowerRank(data.id)
    if best then
        tooltip:AddDoubleLine(L.SPELLRANKS_BEST, format(L.SPELLRANKS_BEST_RANK, best), 1, 1, 1, 1, 1, 1)
    end
end

function module:OnEnable()
    if not Spellbook.Available() then
        return
    end
    self:On("SPELLS_CHANGED", onSpellsChanged)
    self:On("LEARNED_SPELL_IN_SKILL_LINE", onLearned)
    self:On("PLAYER_LEVEL_UP", onLearned)
    self:On("ACTIONBAR_SLOT_CHANGED", queue)
    self:On("ACTIONBAR_PAGE_CHANGED", queue)
    self:On("UPDATE_BONUS_ACTIONBAR", queue)
    self:On("UPDATE_SHAPESHIFT_FORM", queue)
    self:On("PLAYER_REGEN_ENABLED", queue) -- buttons created late, when we were in combat
    ActionButtons.Watch(self, queue) -- the controller interface's bars changing page
    self:On("SPELL_DATA_LOAD_RESULT", onLoaded)
    self:TooltipPostCall(Enum.TooltipDataType and Enum.TooltipDataType.Spell, onTooltip)
    known, rankOf = nil, {}
    lastCount = 0
    queue()
end

function module:OnDisable()
    marks.HideAll()
    tints.HideAll()
    known, lowSlots, rankOf = nil, {}, {}
end

function module:OnOptionChanged(key)
    if key == "replace" and self.db.replace and self.enabled then
        module.replace = true -- turning it on replaces what's on the bars now
        queue()
    end
    if (key == "style" or key == "corner" or key == "rankSize" or key == "padding") and self.enabled then
        queue()
    end
end

ns.AddCommand("ranks", "", L.SPELLRANKS_COMMAND, function()
    if not module.enabled then
        ns.Print(L.SPELLRANKS_OFF)
        return
    end
    if #lowSlots == 0 then
        ns.Print(L.SPELLRANKS_NONE)
        return
    end
    for _, entry in ipairs(lowSlots) do
        local link = C_Spell.GetSpellLink(entry.spellID) or C_Spell.GetSpellName(entry.spellID)
        ns.Print(format(L.SPELLRANKS_LINE, entry.bar, entry.slot, link, entry.rank, entry.best))
    end
end, "ActionBars")
