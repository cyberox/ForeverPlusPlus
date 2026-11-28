-- Quest Tracker's additions to the header of the tracker's Quests section (QuestObjectiveTracker's
-- Header, Blizzard's ObjectiveTrackerModuleHeaderTemplate): the quest count beside its collapse
-- button, a menu of the quest log's zones on a click, and a button that switches the game's NPC
-- Names setting. Everything here is a region or frame of our own on that header; nothing of
-- Blizzard's is moved, resized, or written to. QuestTracker.lua turns it on and off.
local _, ns = ...

local type, ipairs = type, ipairs
local C_QuestLog, Constants, C_CVar = C_QuestLog, Constants, C_CVar
local CreateFrame, GameTooltip, InCombatLockdown = CreateFrame, GameTooltip, InCombatLockdown

local L = ns.L
local module = ns.modules.QuestTracker
local internal = module.internal

---The Quests section's header, or nil on a client whose tracker isn't built this way.
---@return table?
local function header()
    local section = QuestObjectiveTracker
    local frame = type(section) == "table" and section.Header
    return type(frame) == "table" and frame.CreateFontString and frame or nil
end

local namesButton, namesIcon -- the NPC Names button and its icon, below; made the first time it's needed

---What the count and the zone button sit to the left of: the NPC Names button while it shows,
---else the header's collapse button. Nil when the header has neither.
---@param frame table the header
---@return table?
local function rightmost(frame)
    if namesButton and namesButton:IsShown() then
        return namesButton
    end
    return frame.MinimizeButton
end

-- NPC Names button --------------------------------------------------------------------------------
-- A small button left of the collapse button that switches the game's own NPC Names setting
-- (Options > Gameplay > Nameplates > Names) between Quest NPCs and All NPCs, so a quest NPC's
-- name stands out from afar. It sets exactly what Blizzard's dropdown sets for those two choices
-- (Blizzard_SettingsDefinitions_Frame/Nameplates.lua, "NPC Names", SetValue 1 and 4), so the
-- Options page always shows one of its own choices. It reads the CVars for the current choice
-- the way that dropdown's GetValue does, and saves nothing: only the player's click changes the
-- setting, never turning the module or the option on or off. From a choice other than those two
-- (Hostile and Quest NPCs, the one with Interactive NPCs, None), a click goes to Quest NPCs, the
-- one this button is for. With the controller interface on it isn't shown (the header is one of
-- the controller's stops), but its key binding still works.

local NAMES_BUTTON = "ForeverPlusPlusNPCNamesButton" -- named for its key binding in Bindings.xml
local NAMES_BINDING = "CLICK " .. NAMES_BUTTON .. ":LeftButton"
local NAMES_SIZE = 16 -- the size of the header's collapse button (ObjectiveTrackerModuleMinimizeButtonTemplate)
local NAMES_GAP = 2 -- pixels between it and the collapse button

-- Blizzard's Key Bindings reads this name when it lists Bindings.xml's keys.
BINDING_HEADER_FOREVERPLUSPLUS = ns.title
_G["BINDING_NAME_" .. NAMES_BINDING] = L.QUESTTRACKER_NPCNAMES_BINDING

-- The CVars the game's dropdown sets, and what it sets each to for the two choices this switches
-- between (build 1.60.1.71139). "UnitNameHostleNPC" is the game's own spelling.
local NAME_CVARS = {
    "UnitNameFriendlySpecialNPCName", "UnitNameNPC", "UnitNameHostleNPC", "UnitNameInteractiveNPC",
    "ShowQuestUnitCircles",
}
local QUEST_NPCS = { "1", "0", "0", "0", "0" }
local ALL_NPCS = { "0", "1", "0", "0", "1" }

-- The game's name of each choice of its dropdown.
local CHOICE_TEXT = {
    quest = L.QUESTTRACKER_NPCNAMES_QUEST,
    hostile = L.QUESTTRACKER_NPCNAMES_HOSTILE,
    interactive = L.QUESTTRACKER_NPCNAMES_INTERACTIVE,
    all = L.QUESTTRACKER_NPCNAMES_ALL,
    none = L.QUESTTRACKER_NPCNAMES_NONE,
}

-- Whether a CVar is on, as GetCVarBool reads it: anything but "0" or nothing.
local function cvarOn(name)
    local value = C_CVar.GetCVar(name)
    return value ~= nil and value ~= "0"
end

---The game's NPC Names choice, read as its dropdown reads it.
---@return string choice "quest", "hostile", "interactive", "all", or "none"
local function namesChoice()
    if cvarOn("UnitNameNPC") then
        return "all"
    end
    local special, hostile = cvarOn("UnitNameFriendlySpecialNPCName"), cvarOn("UnitNameHostleNPC")
    if special and hostile and cvarOn("UnitNameInteractiveNPC") then
        return "interactive"
    elseif special and hostile then
        return "hostile"
    elseif special then
        return "quest"
    end
    return "none"
end

local function updateNamesLook()
    if namesIcon then
        -- In full color while only quest NPCs' names show, gray otherwise.
        namesIcon:SetDesaturated(namesChoice() ~= "quest")
    end
end

local function onNamesEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip_SetTitle(GameTooltip, L.QUESTTRACKER_NPCNAMES_TITLE)
    local choice = namesChoice()
    GameTooltip:AddLine(CHOICE_TEXT[choice], HIGHLIGHT_FONT_COLOR:GetRGB())
    local hint = choice == "quest" and L.QUESTTRACKER_NPCNAMES_TO_ALL or L.QUESTTRACKER_NPCNAMES_TO_QUEST
    GameTooltip:AddLine(hint, GREEN_FONT_COLOR:GetRGB())
    if InCombatLockdown() then
        GameTooltip:AddLine(L.QUESTTRACKER_NPCNAMES_COMBAT, GRAY_FONT_COLOR:GetRGB())
    end
    GameTooltip:Show()
end

local function onNamesLeave()
    GameTooltip:Hide()
end

-- Sets Blizzard's choice: All NPCs from Quest NPCs, else Quest NPCs. What it is now is read as it
-- runs, so a click in combat switches from the choice there is once combat ends.
local function switchNames()
    local values = namesChoice() == "quest" and ALL_NPCS or QUEST_NPCS
    for i, name in ipairs(NAME_CVARS) do
        if C_CVar.GetCVar(name) ~= nil then
            C_CVar.SetCVar(name, values[i])
        end
    end
    updateNamesLook()
end

-- In combat a click waits, since these may be among the CVars the game keeps from changing then;
-- a second click before it ends takes the first back.
local waiting, queued = false, false

local function onNamesClick(self)
    if not (module.enabled and module.db.npcNames) then
        return -- the key binding can still click it after the option turns off
    end
    if not InCombatLockdown() then
        switchNames()
    else
        waiting = not waiting
        if not queued then
            queued = true
            ns.AfterCombat(function()
                queued = false
                if waiting then
                    waiting = false
                    switchNames()
                end
            end)
        end
    end
    if GameTooltip:IsOwned(self) then
        onNamesEnter(self)
    end
end

local function updateNamesButton()
    local frame = header()
    if not (module.enabled and module.db.npcNames and frame) then
        if namesButton then
            namesButton:Hide()
        end
        return
    end
    if not namesButton then -- made with the controller interface on too, for its key binding
        namesButton = CreateFrame("Button", NAMES_BUTTON, frame)
        namesButton:SetSize(NAMES_SIZE, NAMES_SIZE)
        if frame.MinimizeButton then
            namesButton:SetPoint("RIGHT", frame.MinimizeButton, "LEFT", -NAMES_GAP, 0)
        else
            namesButton:SetPoint("RIGHT", frame, "RIGHT", -NAMES_GAP, 0)
        end
        namesIcon = namesButton:CreateTexture(nil, "ARTWORK")
        namesIcon:SetAtlas("questnormal")
        namesIcon:SetAllPoints()
        -- The header's buttons' own highlight.
        namesButton:SetHighlightAtlas("ui-questtrackerbutton-yellow-highlight", "ADD")
        namesButton:RegisterForClicks("LeftButtonUp")
        namesButton:SetScript("OnClick", onNamesClick)
        namesButton:SetScript("OnEnter", onNamesEnter)
        namesButton:SetScript("OnLeave", onNamesLeave)
    end
    updateNamesLook()
    namesButton:SetShown(not ns.Gamepad.On())
end

-- The setting can change in the game's Options, by a macro, or by this button's key.
module:OnWhile("npcNames", { CVAR_UPDATE = updateNamesLook })

-- Quest count -------------------------------------------------------------------------------------
-- "12/25": the quests in the log against how many it holds, the numbers Forever's quest log shows
-- above its list (QuestLogQuests_ShowQuestCount, Camelot/QuestMapFrameUtils.lua on the forever
-- branch). In the header's own font, at the right beside the collapse button, and red once the
-- log is full.

local COUNT_GAP = 6 -- pixels between the count and the collapse button
local count -- our font string on the header, made the first time it's needed

-- How many quests the log holds: Blizzard's constant, as the quest log reads it.
local function questLimit()
    local consts = Constants and rawget(Constants, "QuestLogConsts")
    local limit = consts and consts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT
    if type(limit) ~= "number" and C_QuestLog.GetMaxNumQuestsCanAccept then
        limit = C_QuestLog.GetMaxNumQuestsCanAccept()
    end
    return type(limit) == "number" and limit > 0 and limit or nil
end

local function updateCount()
    local frame = header()
    if not (module.enabled and module.db.count and frame) then
        if count then
            count:Hide()
        end
        return
    end
    local _, quests = C_QuestLog.GetNumQuestLogEntries()
    local limit = questLimit()
    if type(quests) ~= "number" or not limit then
        if count then
            count:Hide()
        end
        return
    end
    if not count then
        count = frame:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerHeaderFont")
        count:SetJustifyH("RIGHT")
    end
    -- Left of the NPC Names button while it shows, so it moves as that one comes and goes.
    local beside = rightmost(frame)
    count:ClearAllPoints()
    if beside then
        count:SetPoint("RIGHT", beside, "LEFT", -COUNT_GAP, 0)
    else
        count:SetPoint("RIGHT", frame, "RIGHT", -COUNT_GAP, 0)
    end
    count:SetFormattedText("%d/%d", quests, limit)
    if quests >= limit and RED_FONT_COLOR then
        count:SetTextColor(RED_FONT_COLOR:GetRGB())
    elseif frame.Text and frame.Text.GetTextColor then
        count:SetTextColor(frame.Text:GetTextColor()) -- the header's own color, whatever it is
    end
    count:Show()
end

local requestCount = ns.Frames.Coalesce(updateCount, nil, module)

module:OnWhile("count", { QUEST_LOG_UPDATE = requestCount })

-- Zone menu ---------------------------------------------------------------------------------------
-- Zone Menu makes the header a dropdown: a click on it opens a menu of the zones in the quest log
-- (its headers), each a checkbox that tracks or untracks every quest of that zone, with Track All
-- and Untrack All under them. Real zone headers inside the list aren't possible without laying
-- the tracker out ourselves: a block's place is the sum of the heights before it
-- (ObjectiveTrackerModuleMixin:InternalAddBlock), so room for a header means writing Blizzard's
-- layout fields, which the quest item buttons' layout then reads as ours. This only changes what
-- is tracked, through C_QuestLog, the way the tracker's own right click menu does.
-- The click goes to a button of our own over the header's title, which Blizzard gives no click.
-- Not with the controller interface on, where the header is one of the controller's stops.

local zoneButton -- our button over the header's title, made the first time it's needed

-- The zones of the quest log in its own order: { title, quests = { questID, ... } }, without the
-- ones that list no quest (an empty or collapsed header).
local function logZones()
    local list, byTitle, zone = {}, {}, nil
    for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
        local info = C_QuestLog.GetInfo(i)
        if info and info.isHeader then
            zone = nil
            if ns.IsText(info.title, true) then
                zone = byTitle[info.title]
                if not zone then
                    zone = { title = info.title, quests = {} }
                    byTitle[info.title] = zone
                end
            end
        elseif info and zone and info.questID and not (info.isHidden or info.isTask or info.isBounty) then
            if #zone.quests == 0 then
                list[#list + 1] = zone
            end
            zone.quests[#zone.quests + 1] = info.questID
        end
    end
    return list
end

-- Whether every quest of a zone is tracked.
local function allTracked(zone)
    local watched = internal.watchedQuests()
    for _, questID in ipairs(zone.quests) do
        if not watched[questID] then
            return false
        end
    end
    return true
end

-- How many quests the tracker takes, or nil when the client doesn't say.
local function watchLimit()
    local consts = Constants and Constants.QuestWatchConsts
    local limit = consts and consts.MAX_QUEST_WATCHES
    return type(limit) == "number" and limit or nil
end

---Tracks or untracks a list of quests, once combat ends, as every change this module makes to
---the watch list waits. Says so when the tracker is full before they're all on it.
---@param quests number[]
---@param track boolean
local function setTracked(quests, track)
    ns.AfterCombat(function()
        if not module.enabled then
            return
        end
        local watched = internal.watchedQuests()
        if track then
            local limit = watchLimit()
            for _, questID in ipairs(quests) do
                if not watched[questID] then
                    if limit and C_QuestLog.GetNumQuestWatches() >= limit then
                        ns.Print(L.QUESTTRACKER_ZONES_FULL:format(limit))
                        break
                    end
                    C_QuestLog.AddQuestWatch(questID)
                end
            end
            return
        end
        -- Untracking a quest can drop it as the quest the map and arrow follow, so keep that one.
        local super = ns.Quests.Selected()
        for _, questID in ipairs(quests) do
            if watched[questID] then
                C_QuestLog.RemoveQuestWatch(questID)
            end
        end
        internal.keepFollowed(super)
    end)
end

local function zoneMenu(_, root)
    root:CreateTitle(L.QUESTTRACKER_ZONES_TITLE)
    local zones = logZones()
    local all = {}
    for _, zone in ipairs(zones) do
        for _, questID in ipairs(zone.quests) do
            all[#all + 1] = questID
        end
        root:CreateCheckbox(L.QUESTTRACKER_ZONES_ENTRY:format(zone.title, #zone.quests), function()
            return allTracked(zone)
        end, function()
            setTracked(zone.quests, not allTracked(zone))
        end)
    end
    if #zones == 0 then
        root:CreateButton(L.QUESTTRACKER_ZONES_NONE):SetEnabled(false)
        return
    end
    root:CreateDivider()
    root:CreateButton(L.QUESTTRACKER_ZONES_ALL, function() setTracked(all, true) end)
    root:CreateButton(L.QUESTTRACKER_ZONES_CLEAR, function() setTracked(all, false) end)
end

local function onZoneEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip_SetTitle(GameTooltip, L.QUESTTRACKER_ZONES_TITLE)
    GameTooltip:AddLine(L.QUESTTRACKER_ZONES_HINT, GREEN_FONT_COLOR:GetRGB())
    GameTooltip:Show()
end

local function onZoneLeave()
    GameTooltip:Hide()
end

local function onZoneClick(self)
    if module.enabled and module.db.zones and not ns.Gamepad.On() then
        GameTooltip:Hide()
        ns.Menus.Open(self, zoneMenu)
    end
end

local function updateZoneButton()
    local frame = header()
    if not (module.enabled and module.db.zones and frame) or ns.Gamepad.On() then
        if zoneButton then
            zoneButton:Hide()
        end
        return
    end
    if not zoneButton then
        zoneButton = CreateFrame("Button", nil, frame)
        zoneButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        zoneButton:SetScript("OnClick", onZoneClick)
        zoneButton:SetScript("OnEnter", onZoneEnter)
        zoneButton:SetScript("OnLeave", onZoneLeave)
    end
    -- Up to the NPC Names button while it shows, so the two never overlap.
    local beside = rightmost(frame)
    zoneButton:ClearAllPoints()
    zoneButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    if beside then
        zoneButton:SetPoint("BOTTOMRIGHT", beside, "BOTTOMLEFT", 0, 0)
    else
        zoneButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    end
    zoneButton:Show()
end

-- For QuestTracker.lua -----------------------------------------------------------------------------

---Shows or hides what the header gets, as the module or one of these options turns on or off.
---The NPC Names button first, since the count and the zone button sit beside it.
function internal.updateHeader()
    updateNamesButton()
    updateCount()
    updateZoneButton()
end
