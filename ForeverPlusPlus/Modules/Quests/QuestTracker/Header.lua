-- Quest Tracker's additions to the header of the tracker's Quests section (QuestObjectiveTracker's
-- Header, Blizzard's ObjectiveTrackerModuleHeaderTemplate): the quest count beside its collapse
-- button, a menu of the quest log's zones on a click, and small buttons that switch game settings
-- (NPC Names, Enable Interact Key) and Waypoints' arrow or marker. Everything here is a region or frame of our own on that header;
-- nothing of Blizzard's is moved, resized, or written to. QuestTracker.lua turns it on and off.
-- The two settings are declared as ns.GameToggles as this file loads, with their keys in Key
-- Bindings, so the keys and the Minimap Button's menu work whether or not their buttons show here.
local _, ns = ...

local type, ipairs, tonumber, format = type, ipairs, tonumber, string.format
local C_QuestLog, Constants, C_CVar = C_QuestLog, Constants, C_CVar
local CreateFrame, GameTooltip, InCombatLockdown = CreateFrame, GameTooltip, InCombatLockdown

local L = ns.L
local CVars = ns.CVars
local module = ns.modules.QuestTracker
local internal = module.internal

---The Quests section's header, or nil on a client whose tracker isn't built this way.
---@return table?
local function header()
    local section = QuestObjectiveTracker
    local frame = type(section) == "table" and section.Header
    return type(frame) == "table" and frame.CreateFontString and frame or nil
end

-- Whether a CVar is on, as GetCVarBool reads it: anything but "0" or nothing. The player's own
-- value, not one a module holds it at for now (ns.CVars.Own).
local function cvarOn(name)
    local value = CVars.Own(name)
    return value ~= nil and value ~= "0"
end

-- NPC Names ---------------------------------------------------------------------------------------
-- Switches the game's own NPC Names setting (Options > Gameplay > Nameplates > Names) between
-- Quest NPCs and All NPCs, so a quest NPC's name stands out from afar. It sets exactly what
-- Blizzard's dropdown sets for those two choices (Blizzard_SettingsDefinitions_Frame/Nameplates.lua,
-- "NPC Names", SetValue 1 and 4), so the Options page always shows one of its own choices. It reads
-- the CVars for the current choice the way that dropdown's GetValue does. From a choice other than
-- those two (Hostile and Quest NPCs, the one with Interactive NPCs, None), a click goes to Quest
-- NPCs, the one this is for. On while only quest NPCs' names show.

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

-- A click in combat waits for it to end (ns.GameToggles), the time the game keeps some settings
-- from changing; this line says so.
local function addCombatLine(tooltip, toggle)
    if InCombatLockdown() or toggle:Waiting() then
        tooltip:AddLine(L.QUESTTRACKER_NPCNAMES_COMBAT, GRAY_FONT_COLOR:GetRGB())
    end
end

-- A toggle's tooltip title, with the key the player bound to it after it, as Blizzard's micro
-- buttons show theirs.
local function setTitle(tooltip, toggle, title)
    local key = toggle:Key()
    if key then
        title = format(L.QUESTTRACKER_TOGGLE_TITLE_KEY, title, NORMAL_FONT_COLOR_CODE .. key .. FONT_COLOR_CODE_CLOSE)
    end
    GameTooltip_SetTitle(tooltip, title)
end

local names = ns.GameToggles.New({
    key = "npcNames",
    text = format(L.QUESTTRACKER_TOGGLE_LABEL, L.QUESTTRACKER_NPCNAMES_TITLE, L.QUESTTRACKER_NPCNAMES_QUEST),
    IsOn = function()
        return namesChoice() == "quest"
    end,
    -- All NPCs from Quest NPCs, else Quest NPCs, each CVar set as the player's own choice.
    Switch = function()
        local values = namesChoice() == "quest" and ALL_NPCS or QUEST_NPCS
        for i, name in ipairs(NAME_CVARS) do
            CVars.Choose(name, values[i])
        end
    end,
    Available = function()
        return C_CVar.GetCVar("UnitNameFriendlySpecialNPCName") ~= nil
    end,
    button = "ForeverPlusPlusNPCNamesButton", -- its key, in Bindings.xml
    binding = L.QUESTTRACKER_NPCNAMES_BINDING,
})
function names.Tooltip(tooltip)
    setTitle(tooltip, names, L.QUESTTRACKER_NPCNAMES_TITLE)
    local choice = namesChoice()
    tooltip:AddLine(CHOICE_TEXT[choice], HIGHLIGHT_FONT_COLOR:GetRGB())
    local hint
    if names:IsClick("LeftButton") then
        hint = choice == "quest" and L.QUESTTRACKER_NPCNAMES_TO_ALL or L.QUESTTRACKER_NPCNAMES_TO_QUEST
    else
        hint = choice == "quest" and L.QUESTTRACKER_NPCNAMES_TO_ALL_RIGHT
            or L.QUESTTRACKER_NPCNAMES_TO_QUEST_RIGHT
    end
    tooltip:AddLine(hint, GREEN_FONT_COLOR:GetRGB())
    addCombatLine(tooltip, names)
end

-- Enable Interact Key ------------------------------------------------------------------------------
-- The game's own checkbox (Options > Controls, Blizzard_SettingsDefinitions_Frame/Controls.lua, a
-- proxy setting on `softTargetInteract`): on while the CVar is Enum.SoftTargetEnableFlags.Any (3),
-- and it sets 3 for on and Gamepad (1, the controller only) for off, never 0. It sets nothing else.
-- The icons over what the key would interact with (Interact Key Icons in Accessibility,
-- SoftTargetIconInteract and SoftTargetIconGameObject) come with the soft interact target, so
-- they go with it. Read as the player's own value: while Fishing Key holds it on for fishing, it
-- reads as the player left it, and a click is the player's new choice, which Fishing Key then
-- doesn't undo when fishing ends (ns.CVars.Choose).
-- Not with the controller interface on: Blizzard holds the CVar on for the controller then, as a
-- temporary value (Blizzard_Gamepad/Core.lua, SetTempCVar), and the checkbox's off is still on
-- for the controller, so the switch would show nothing.

local INTERACT = "softTargetInteract"
local INTERACT_ON, INTERACT_OFF = "3", "1" -- Enum.SoftTargetEnableFlags.Any and .Gamepad

local interact = ns.GameToggles.New({
    key = "interactKey",
    text = L.QUESTTRACKER_INTERACT_TITLE,
    IsOn = function()
        return tonumber(CVars.Own(INTERACT) or "") == tonumber(INTERACT_ON)
    end,
    Available = function()
        return C_CVar.GetCVar(INTERACT) ~= nil and not ns.Gamepad.On()
    end,
    button = "ForeverPlusPlusInteractKeyButton", -- its key, in Bindings.xml
    binding = L.QUESTTRACKER_INTERACT_BINDING,
})
function interact.Switch()
    CVars.Choose(INTERACT, interact.IsOn() and INTERACT_OFF or INTERACT_ON)
end
function interact.Tooltip(tooltip)
    setTitle(tooltip, interact, L.QUESTTRACKER_INTERACT_TITLE)
    local on = interact.IsOn()
    tooltip:AddLine(on and L.QUESTTRACKER_INTERACT_ON or L.QUESTTRACKER_INTERACT_OFF, HIGHLIGHT_FONT_COLOR:GetRGB())
    local hint
    if interact:IsClick("LeftButton") then
        hint = on and L.QUESTTRACKER_INTERACT_TO_OFF or L.QUESTTRACKER_INTERACT_TO_ON
    else
        hint = on and L.QUESTTRACKER_INTERACT_TO_OFF_RIGHT or L.QUESTTRACKER_INTERACT_TO_ON_RIGHT
    end
    tooltip:AddLine(hint, GREEN_FONT_COLOR:GetRGB())
    addCombatLine(tooltip, interact)
end

-- Toggle buttons -----------------------------------------------------------------------------------
-- A small button per toggle, each behind its own option, in a row left of the collapse button:
-- the first in the list nearest it, each next one left of the last that shows. In full color while
-- its toggle is on, gray while off. Not with the controller interface on (the header is one of the
-- controller's stops). The toggles' keys are their own (ns.GameToggles), so they work whether or
-- not these show. Another toggle is one more row here and an option.

local BUTTON_SIZE = 16 -- the size of the header's collapse button (ObjectiveTrackerModuleMinimizeButtonTemplate)
local BUTTON_GAP = 2 -- pixels between two of them

-- Waypoints' button: a click shows or hides its arrow and marker, as the others turn their setting
-- on and off, and a right click takes the next Show As (arrow, marker in the world, or both), the
-- toggle's `right`. Both are declared by Waypoints, which loads after this file, so its toggle is
-- found by its key (ns.GameToggles.Get) when its button is first made. Its icon is the art of the
-- Show As in use (the toggle's Icon), gray while they're hidden or it can't be used (Waypoints or
-- its arrow off). Each button's Swap Click and Right Click (its `swap` option) swaps the two, so
-- one with a click alone switches on a right click and does nothing on a click: the toggle holds
-- the swap (SwapClicks), so its tooltip's hints follow it, and it's put back while its button
-- doesn't show. Its key always clicks the toggle itself.
local BUTTONS = {
    { option = "npcNames", swap = "npcNamesSwap", toggle = names, atlas = "questnormal" },
    { option = "interactKey", swap = "interactKeySwap", toggle = interact, atlas = "cursor_interact_32" },
    { option = "waypointStyle", swap = "waypointStyleSwap", key = "waypoints" },
}

---An entry's toggle, looked up by key the first time for one declared elsewhere.
---@return table?
local function toggleOf(entry)
    if not entry.toggle and entry.key then
        entry.toggle = ns.GameToggles.Get(entry.key)
    end
    return entry.toggle
end

local leftmost -- the leftmost of the buttons that show, for the count and the zone button

---What the count and the zone button sit to the left of: the leftmost toggle button that shows,
---else the header's collapse button. Nil when the header has neither.
---@param frame table the header
---@return table?
local function rightmost(frame)
    return leftmost or frame.MinimizeButton
end

local function updateLook(entry)
    local toggle = entry.icon and toggleOf(entry)
    if not toggle then
        return
    end
    if toggle.Icon then
        entry.icon:SetAtlas(toggle.Icon())
        entry.icon:SetDesaturated(not toggle:Usable() or not toggle.IsOn())
    else
        entry.icon:SetDesaturated(not toggle.IsOn())
    end
end

local function updateLooks()
    for _, entry in ipairs(BUTTONS) do
        updateLook(entry)
    end
end

local function onEnter(self, entry)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    entry.toggle.Tooltip(GameTooltip)
    GameTooltip:Show()
end

local function onLeave()
    GameTooltip:Hide()
end

local function onClick(self, entry, mouseButton)
    local toggle = entry.toggle:ClickedBy(mouseButton)
    if toggle then
        toggle:Click()
    end
    updateLook(entry)
    if GameTooltip:IsOwned(self) then
        onEnter(self, entry)
    end
end

local function makeButton(entry, frame)
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    local icon = button:CreateTexture(nil, "ARTWORK")
    if entry.atlas then
        icon:SetAtlas(entry.atlas)
    end
    icon:SetAllPoints()
    -- The header's buttons' own highlight.
    button:SetHighlightAtlas("ui-questtrackerbutton-yellow-highlight", "ADD")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", function(self, mouseButton) onClick(self, entry, mouseButton) end)
    button:SetScript("OnEnter", function(self) onEnter(self, entry) end)
    button:SetScript("OnLeave", onLeave)
    entry.button, entry.icon = button, icon
end

local function updateButtons()
    local frame = header()
    local gamepad = ns.Gamepad.On()
    local anchor = frame and frame.MinimizeButton
    leftmost = nil
    for _, entry in ipairs(BUTTONS) do
        local shows = module.enabled and frame and module.db[entry.option] and toggleOf(entry)
        if entry.toggle then
            entry.toggle:SwapClicks(shows and module.db[entry.swap] or false)
        end
        if shows then
            if not entry.button then
                makeButton(entry, frame)
            end
            updateLook(entry)
            local button = entry.button
            button:ClearAllPoints()
            if anchor then
                button:SetPoint("RIGHT", anchor, "LEFT", -BUTTON_GAP, 0)
            else
                button:SetPoint("RIGHT", frame, "RIGHT", -BUTTON_GAP, 0)
            end
            button:SetShown(not gamepad)
            if not gamepad then
                anchor, leftmost = button, button
            end
        elseif entry.button then
            entry.button:Hide()
        end
    end
end

-- The settings can change in the game's Options, by a macro, by a button's key, or by the
-- Minimap Button's menu.
module:OnWhile(function(db)
    return db.npcNames or db.interactKey
end, { CVAR_UPDATE = updateLooks })

-- Waypoints' choice changes in its settings, by this button, or with Waypoints turning on or off.
-- Any module's change redraws the looks, which costs three icons. Modules turning on at login
-- aren't changes, and Waypoints turns on after this module, so the looks are drawn again once
-- the player is in the world.
module:OnWhile("waypointStyle", { PLAYER_ENTERING_WORLD = updateLooks })
ns.OnModuleChanged(function()
    if module.enabled and module.db.waypointStyle then
        updateLooks()
    end
end)
-- Whether Waypoints' are hidden changes by its key too, which is no option.
ns.GameToggles.OnChanged(function()
    if module.enabled and module.db.waypointStyle then
        updateLooks()
    end
end)

-- Quest count -------------------------------------------------------------------------------------
-- "12/25": the quests in the log against how many it holds, the numbers Forever's quest log shows
-- above its list (QuestLogQuests_ShowQuestCount, Camelot/QuestMapFrameUtils.lua on the forever
-- branch). In the header's own font, at the right beside the collapse button, and red once the
-- log is full. Its font object is ObjectiveTrackerHeaderFont, one the module styles itself
-- (KNOWN_FONTS), so the count takes the module's Font, Outline, and Smooth Text with the header.

local COUNT_GAP = 6 -- pixels between the count and the collapse button
-- Our font string on each header, made the first time it's needed: the Quests section's, and a
-- Settings preview's sample of it.
local counts = setmetatable({}, { __mode = "k" })

-- How many quests the log holds: Blizzard's constant, as the quest log reads it.
local function questLimit()
    local consts = Constants and rawget(Constants, "QuestLogConsts")
    local limit = consts and consts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT
    if type(limit) ~= "number" and C_QuestLog.GetMaxNumQuestsCanAccept then
        limit = C_QuestLog.GetMaxNumQuestsCanAccept()
    end
    return type(limit) == "number" and limit > 0 and limit or nil
end

---Writes the count on a header, or takes it off.
---@param frame table the header
---@param on boolean whether it shows
---@param beside table? what it sits to the left of, the header's right edge without one
local function drawCount(frame, on, beside)
    local count = counts[frame]
    local quests, limit
    if on then
        local _, inLog = C_QuestLog.GetNumQuestLogEntries()
        quests, limit = inLog, questLimit()
    end
    if type(quests) ~= "number" or not limit then
        if count then
            count:Hide()
        end
        return
    end
    if not count then
        count = frame:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerHeaderFont")
        count:SetJustifyH("RIGHT")
        counts[frame] = count
    end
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

local function updateCount()
    local frame = header()
    if frame then
        -- Left of the toggle buttons that show, so it moves as they come and go.
        drawCount(frame, module.enabled and module.db.count and true or false, rightmost(frame))
    end
end

---The count on a preview's sample header, beside its collapse button: the character's own
---numbers. The header's buttons and zone menu switch real settings, and aren't on a sample.
---@param frame table the sample header, shaped as Blizzard's
---@param on boolean false to draw the sample without us
function internal.previewHeader(frame, on)
    drawCount(frame, on and module.db.count and true or false, frame.MinimizeButton)
end

local requestCount = ns.Frames.Coalesce(updateCount, nil, module)

module:OnWhile("count", { QUEST_LOG_UPDATE = requestCount })

-- Zone menu ---------------------------------------------------------------------------------------
-- Zone Menu makes the header a dropdown: a click on it opens a menu of the zones in the quest log
-- (its headers), each a checkbox that tracks or untracks every quest of that zone, with Track All
-- and Untrack All under them. Above them, Current Zone Only and Hide Completed Quests are checkboxes
-- for the module's own options, so they're a click away. This only changes what is tracked,
-- through C_QuestLog, the way the tracker's own right click menu does. The zones as headers in
-- the list are Zone Headers (ZoneHeaders.lua), which makes room for them without writing
-- Blizzard's layout fields.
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

-- A checkbox for one of the module's own options, at the top of the zone menu: set through Core,
-- as Settings sets it, so OnOptionChanged acts on it and Settings shows the new value. Only while
-- the module is on, which the menu itself only opens for.
local function optionCheckbox(root, key, text)
    root:CreateCheckbox(text, function()
        return module.db[key] and true or false
    end, function()
        if module.enabled then
            ns.SetOption(module.name, key, not module.db[key])
        end
    end)
end

local function zoneMenu(_, root)
    optionCheckbox(root, "zone", L.QUESTTRACKER_ZONE)
    optionCheckbox(root, "completed", L.QUESTTRACKER_COMPLETED)
    root:CreateDivider()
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
    -- Up to the toggle buttons that show, so it never covers them.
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
---The toggle buttons first, since the count and the zone button sit beside them.
function internal.updateHeader()
    updateButtons()
    updateCount()
    updateZoneButton()
end
