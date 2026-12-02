-- Quest Item Button: a key that uses the item of the quest you're closest to, and a button showing
-- which item that is, which Edit Mode moves. The key is in Blizzard's Key Bindings (Bindings.xml,
-- under Forever++).
--
-- The items: what the quest log gives a quest (GetQuestLogSpecialItemInfo, the item Blizzard's
-- quest tracker puts beside it), and with Quest Items in Your Bags, usable items in the bags that
-- are quest items or that QuestieDB says a quest in the log gives or asks you to use. Classic's
-- quests may flag no item for the log, which is why the bags are read too.
--
-- Which one: the selected (super-tracked) quest's, with that option on; else the quest nearest
-- you, by the game's distance to it (C_QuestLog.GetDistanceSqToQuest), its spot on the map
-- (Lib/WorldMap.lua), or the nearest spawn on your zone's map of what QuestieDB says its
-- objectives are; then a quest with an item but no distance known; then a quest item matched to
-- no quest. The choice is made again as the log, the bags, or the zone change, and every few
-- seconds as you move while there's more than one.
--
-- With Only Near Its Quest, a quest known to be far is left out, the selected one too: further
-- than the slider's yards, on another continent by the game's word, with every place QuestieDB
-- lists for it on another map than your zone's, or a dungeon or raid quest while you're outside
-- an instance. A quest nothing gives a place for stays in, and so does every quest where your
-- own place can't be read, as in a dungeon. Items With No Known Place off leaves those out as
-- well (an item used anywhere, an item matched to no quest), but never the selected quest's, and
-- never where your own place can't be read, where every item would have none.
--
-- A quest ready to hand in keeps its log item only while the log says to show it then, as
-- Blizzard's tracker does (GetQuestLogSpecialItemInfo's showItemWhenComplete). With Skip Finished
-- Quests, a bag item matched to a quest ready to hand in is left out too, as the game says
-- nothing about those; a bag item that matches a finished quest and an unfinished one goes with
-- the unfinished one.
--
-- The button looks as an action button does: its key label red while the target is out of the
-- item's range (or the action bar's dot, with no key bound), and its icon gray while the item
-- can't be used, or blue while there isn't the mana for it; with Action Bar Colors on, its icon
-- takes that module's red and blue too (its "actionBarColors" provider). Range is the quest log's
-- (IsQuestLogSpecialItemInRange) for a log item, as the tracker's button reads it, else
-- C_Item.IsItemInRange. In combat neither is asked about a unit you can't attack: the client
-- blocks an addon's item range check on one then (LibRangeCheck-3.0's InCombatLockdownRestriction).
--
-- An item the player hid (Shift right click on the button) is never a candidate, so the key and
-- the button go to the next one. The game can't say that an item used anywhere (an Arcane
-- Censer) isn't wanted up all the time, so the player says it. Hidden items are kept for each
-- character, as Quest Pins' hidden pins are: they're that character's quests.
--
-- The key clicks a secure action button whose `item` is the item's ID. Its attributes can only be
-- set out of combat, so in combat the key and the button keep the item they had; both pick again
-- once combat ends. The button only shows and hides out of combat for the same reason: it's faded
-- out instead while there's nothing to use or Button on Screen is off, and never hidden while the
-- module is on, so the key always has a button to click. A left click with any modifier (the key)
-- and a plain right click use the item; a Shift right click has no secure action at all, so the
-- PostClick that hides the item never meets one.
local _, ns = ...

local format, ipairs, pairs, next, select, wipe = string.format, ipairs, pairs, next, select, wipe
local min, sqrt, sort = math.min, math.sqrt, table.sort
local CreateFrame, UIParent = CreateFrame, UIParent
local GetBindingKey, GetBindingText = GetBindingKey, GetBindingText
local InCombatLockdown, IsShiftKeyDown, GameTooltip = InCombatLockdown, IsShiftKeyDown, GameTooltip
local UnitExists, UnitCanAttack = UnitExists, UnitCanAttack
local C_QuestLog, C_Item, C_Container = C_QuestLog, C_Item, C_Container

local L = ns.L
local WorldMap, QuestieDB = ns.WorldMap, ns.QuestieDB
local isNumber, readable, isTrue = ns.IsNumber, ns.IsReadable, ns.IsTrue

local module = ns.NewModule("QuestItemButton", L.QUESTITEMBUTTON_DESC, {
    enabled = false,
    button = true, -- show the item on a button, not only on the key
    iconStyle = "action", -- how its icon is drawn (Lib/IconStyle.lua)
    glow = "none", -- a glow while it shows an item
    selected = true, -- the selected quest's item first, before a closer quest's
    bags = true, -- quest items in the bags, not only the quest log's
    near = true, -- leave out a quest known to be further than nearYards, or in another zone
    nearYards = 500,
    nowhere = true, -- with near, still use an item whose quest has no known place
    finished = true, -- leave out a bag item whose quest is ready to hand in
    scale = 100, -- percent
    x = 0, -- the button's offset from the center of the screen
    y = -150,
    hidden = {}, -- item ID -> true: items the player keeps off the button
})
module.perCharacter = { hidden = true }
module.title = L.QUESTITEMBUTTON_TITLE
module.category = "quests"
module.added = "1.10.0"

-- The button the key clicks, named for its binding in Bindings.xml.
local BUTTON = "ForeverPlusPlusQuestItemButton"
local BINDING = "CLICK " .. BUTTON .. ":LeftButton"

-- Blizzard's Key Bindings read these names when it lists Bindings.xml's keys.
BINDING_HEADER_FOREVERPLUSPLUS = ns.title
_G["BINDING_NAME_" .. BINDING] = L.QUESTITEMBUTTON_BINDING

local QUEST_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local DELAY = 0.5 -- seconds for a burst of log and bag updates to settle
local RECHECK = 3 -- seconds between looks at which quest is nearest, while there's a choice
local MAX_SPOTS = 400 -- the most QuestieDB spawns kept for one quest
local MAX_SOURCES = 8 -- the most creatures or objects read for one item objective
local ICON_SIZE = 36 -- drawn as Icon Style and Glow say (Lib/IconStyle.lua)
local SAMPLE_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local RANGE_TICK = 0.2 -- seconds between range looks, as the tracker's button (TOOLTIP_UPDATE_TIME)
-- Blizzard's action button colors (ActionButton.lua): the key label's, red out of range, and the
-- icon's while it can't be used (ActionBarActionButtonMixin:UpdateUsable).
local USABLE = { 1, 1, 1 }
local NO_MANA = { 0.5, 0.5, 1 }
local UNUSABLE = { 0.4, 0.4, 0.4 }

module.notice = {
    {
        text = L.QUESTITEMBUTTON_NO_KEY, description = L.QUESTITEMBUTTON_NO_KEY_DESC,
        button = L.QUESTITEMBUTTON_BIND, fn = ns.Keys.OpenBindings,
        shown = function() return module.db.enabled and not GetBindingKey(BINDING) end,
    },
    { text = L.QUESTITEMBUTTON_COMBAT, description = L.QUESTITEMBUTTON_COMBAT_DESC },
}

module.options = {
    { key = "button", name = L.QUESTITEMBUTTON_BUTTON, description = L.QUESTITEMBUTTON_BUTTON_DESC },
    { key = "selected", name = L.QUESTITEMBUTTON_SELECTED, description = L.QUESTITEMBUTTON_SELECTED_DESC },
    { key = "bags", name = L.QUESTITEMBUTTON_BAGS, description = L.QUESTITEMBUTTON_BAGS_DESC },
    {
        key = "finished", name = L.QUESTITEMBUTTON_FINISHED, description = L.QUESTITEMBUTTON_FINISHED_DESC,
        requires = "bags", added = "1.11.0",
    },
    {
        key = "near", name = L.QUESTITEMBUTTON_NEAR, description = L.QUESTITEMBUTTON_NEAR_DESC,
        slider = "nearYards",
    },
    {
        key = "nearYards", name = L.QUESTITEMBUTTON_NEAR_YARDS,
        description = L.QUESTITEMBUTTON_NEAR_YARDS_DESC, requires = "near",
        min = 100, max = 2000, step = 100, format = ns.Text.Yards,
    },
    {
        key = "nowhere", name = L.QUESTITEMBUTTON_NOWHERE, description = L.QUESTITEMBUTTON_NOWHERE_DESC,
        requires = "near",
    },
    -- The button's frame: its scale (Edit Mode's slider too) and its look.
    ns.EditMode.ScaleOption(nil, { requires = "button", section = L.EDITMODE_SECTION }),
    ns.IconStyle.StyleOption("iconStyle", { requires = "button", section = L.EDITMODE_SECTION, added = "1.11.0" }),
    ns.IconStyle.GlowOption("glow", { requires = "button", section = L.EDITMODE_SECTION, added = "1.11.0" }),
}

local button -- the secure button, made once
local current -- the item ID the button uses now, or nil
local currentQuest -- the quest it's for, or nil
local currentFromLog -- whether the quest log gave it
local wanted -- what the last choice picked, set on the button once out of combat
local wantedQuest, wantedFromLog
local keyText = "" -- the key label as last drawn, "" with no key bound
local candidates = {} -- { itemID, questID? } in the order found: the quest log's, then the bags'
local quests = {} -- quest ID -> QuestieDB's quest, or false: read once while the module is on
local points = {} -- quest ID -> its map point (WorldMap.QuestPoint), or false
local spots = {} -- quest ID -> QuestieDB spawns on spotsMap, or false
local elsewhere = {} -- quest ID -> true when QuestieDB lists places for it, and none on spotsMap
local spotsMap -- the zone map spots and points were worked out on
local recheck = ns.Frames.Timer(module)

-- Items ------------------------------------------------------------------------------------------

local function itemOf(link)
    local id = C_Item.GetItemInfoInstant(link)
    return isNumber(id) and id or nil
end

-- Whether an item does something when used: its tooltip has a "Use:" line (Equipment.HasUse).
-- The item's spell alone isn't enough: the game names one for some quest items that nothing
-- sets off (Ancient Moonstone Seal, which you only carry to the Ancient Flame). An answer is kept,
-- since it's the item's; no answer yet (not cached) is asked again next time.
local uses = {} -- item ID -> true or false

local function usable(itemID)
    local use = uses[itemID]
    if use == nil then
        use = ns.Equipment.HasUse("item:" .. itemID)
        if use == nil then
            return false
        end
        uses[itemID] = use
    end
    return use
end

local function questOf(questID)
    local quest = quests[questID]
    if quest == nil then
        quest = QuestieDB.IsReady() and QuestieDB.Quest(questID) or false
        if quest or QuestieDB.IsReady() then
            quests[questID] = quest
        end
    end
    return quest or nil
end

-- The quests in the log, quest ID -> its place, and the log's own items added as candidates. And
-- the quests ready to hand in, quest ID -> true.
local function readLog(add)
    local log, done = {}, {}
    local count = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
    local special = GetQuestLogSpecialItemInfo
    for index = 1, count do
        local info = C_QuestLog.GetInfo(index)
        local questID = info and not info.isHeader and not info.isHidden and info.questID or nil
        if questID and isNumber(questID) and questID > 0 then
            log[questID] = index
            local complete = isTrue(C_QuestLog.IsComplete(questID))
            done[questID] = complete or nil
            if special then
                -- As Blizzard's tracker: a finished quest's item only when it says to keep showing it.
                local link, _, _, whenComplete = special(index)
                if ns.IsText(link, true) and (isTrue(whenComplete) or not complete) then
                    add(itemOf(link), questID, true)
                end
            end
        end
    end
    return log, done
end

-- Keeps `questID` as the item's quest unless it already has one, or the one it has is finished
-- and this one isn't.
local function match(found, itemID, questID, done)
    local had = found[itemID]
    if not had or (done[had] and not done[questID]) then
        found[itemID] = questID
    end
end

-- Item ID -> the quest in the log QuestieDB says gives it (its source item) or has you use it (a
-- spell objective's item), an unfinished one first.
local function questieItems(log, done)
    local found = {}
    if not QuestieDB.IsReady() then
        return found
    end
    for questID in pairs(log) do
        local quest = questOf(questID)
        if quest then
            if quest.sourceItemID then
                match(found, quest.sourceItemID, questID, done)
            end
            for _, objective in ipairs(quest.objectives) do
                if objective.kind == "spell" and objective.itemID then
                    match(found, objective.itemID, questID, done)
                end
            end
        end
    end
    return found
end

-- A quest in the log that QuestieDB lists the item as part of, an unfinished one first.
local function relatedQuest(itemID, log, done)
    local item = QuestieDB.IsReady() and QuestieDB.Item(itemID)
    local found = {}
    for _, questID in ipairs(item and item.relatedQuests or {}) do
        if log[questID] then
            match(found, itemID, questID, done)
        end
    end
    return found[itemID]
end

-- Each item is looked at once, in its first stack; `add` leaves out what the log already gave.
-- With Skip Finished Quests, an item whose quest is ready to hand in is left out.
local function readBags(log, done, add)
    if not module.db.finished then
        done = {}
    end
    local given = questieItems(log, done)
    local questInfo = C_Container.GetContainerItemQuestInfo
    local looked = {}
    ns.Bags.Each(function(bag, slot, info)
        local itemID = info and info.itemID
        if not (isNumber(itemID) and not looked[itemID]) then
            return
        end
        looked[itemID] = true
        if not usable(itemID) then
            return
        end
        local quest = questInfo and questInfo(bag, slot)
        local classID = select(6, C_Item.GetItemInfoInstant(itemID))
        local isQuest = (quest and quest.isQuestItem == true) or classID == QUEST_CLASS
        -- The game's quest for it, else QuestieDB's: also when the game's is finished, as the
        -- item may be another quest's too.
        local questID = quest and isNumber(quest.questID) and log[quest.questID] and quest.questID or nil
        if not questID or done[questID] then
            questID = given[itemID] or (isQuest and relatedQuest(itemID, log, done)) or questID
        end
        if questID and done[questID] then
            return
        end
        if questID or isQuest then
            add(itemID, questID)
        end
    end)
end

local function collect()
    wipe(candidates)
    local seen = {}
    local hidden = module.db.hidden
    -- `fromLog`: the quest log gave it, so its range is the log's.
    local function add(itemID, questID, fromLog)
        if itemID and not seen[itemID] and not hidden[itemID] then
            seen[itemID] = true
            candidates[#candidates + 1] = { itemID = itemID, questID = questID, fromLog = fromLog }
        end
    end
    local log, done = readLog(add)
    if module.db.bags then
        readBags(log, done, add)
    end
    wipe(points)
end

-- Distance ---------------------------------------------------------------------------------------

-- What QuestieDB says the quest has you go to (its creatures and objects, those that drop its
-- items, and its extra objectives' places and creatures), as spawns on `mapID`. And whether it's
-- elsewhere: QuestieDB lists a place for it, on a map or inside a dungeon, and none of them is on
-- `mapID`.
local function questieSpots(questID, mapID)
    local quest = questOf(questID)
    if not quest then
        return false, false
    end
    local list, known = {}, false
    local function addSpawns(entity)
        if not entity then
            return
        end
        if (entity.spawns and #entity.spawns > 0) or (entity.instances and #entity.instances > 0) then
            known = true
        end
        for _, spawn in ipairs(entity.spawns or {}) do
            if #list >= MAX_SPOTS then
                return
            end
            if spawn.uiMapID == mapID then
                list[#list + 1] = spawn
            end
        end
    end
    for _, objective in ipairs(quest.objectives) do
        local kind = objective.kind
        if kind == "npc" then
            addSpawns(QuestieDB.Npc(objective.id))
        elseif kind == "object" then
            addSpawns(QuestieDB.Object(objective.id))
        elseif kind == "killCredit" then
            for _, id in ipairs(objective.ids or {}) do
                addSpawns(QuestieDB.Npc(id))
            end
        elseif kind == "item" then
            local item = QuestieDB.Item(objective.id)
            if item then
                for i = 1, min(#item.npcDrops, MAX_SOURCES) do
                    addSpawns(QuestieDB.Npc(item.npcDrops[i]))
                end
                for i = 1, min(#item.objectDrops, MAX_SOURCES) do
                    addSpawns(QuestieDB.Object(item.objectDrops[i]))
                end
            end
        end
    end
    -- What the quest's item is used on, which its objectives may not say: an item objective made
    -- by using it on a creature (a Caged Worg Pup) is dropped by nothing.
    for _, extra in ipairs(quest.extras) do
        addSpawns(extra)
        for i = 1, min(#extra.npcs, MAX_SOURCES) do
            addSpawns(QuestieDB.Npc(extra.npcs[i]))
        end
        for i = 1, min(#extra.objects, MAX_SOURCES) do
            addSpawns(QuestieDB.Object(extra.objects[i]))
        end
    end
    return #list > 0 and list or false, known and #list == 0
end

-- How far the quest is in yards, or nil when nothing says, and then true when it's known to be
-- far all the same: on another continent, or all of it on other maps than the player's zone.
-- `here` is where the player stands on their zone's map: { mapID, x, y, width, height }, or nil
-- where it can't be read.
local function distance(questID, here)
    local get = C_QuestLog.GetDistanceSqToQuest
    local offContinent = false
    if get then
        local squared, onContinent = get(questID)
        if isNumber(squared) and squared > 0 then
            if ns.IsReadable(onContinent) and onContinent == false then
                offContinent = true
            else
                return sqrt(squared)
            end
        end
    end
    -- Not for a quest on another continent: its point is the way there (a boat), not the quest.
    if not offContinent then
        local point = points[questID]
        if point == nil then
            point = WorldMap.QuestPoint(questID) or false
            points[questID] = point
        end
        local yards = point and WorldMap.FromPlayer(point)
        if yards then
            return yards
        end
    end
    if not (here and here.width and QuestieDB.IsReady()) then
        return nil, offContinent
    end
    local list = spots[questID]
    if list == nil then
        list, elsewhere[questID] = questieSpots(questID, here.mapID)
        spots[questID] = list
    end
    if not list then
        return nil, offContinent or elsewhere[questID] == true
    end
    local best
    for _, spot in ipairs(list) do
        local east, south = (spot.x - here.x) * here.width, (spot.y - here.y) * here.height
        local squared = east * east + south * south
        if not best or squared < best then
            best = squared
        end
    end
    return best and sqrt(best)
end

local function whereAmI()
    local mapID, x, y = WorldMap.PlayerZonePosition()
    if mapID ~= spotsMap then
        spotsMap = mapID
        wipe(spots)
        wipe(elsewhere)
        wipe(points)
    end
    if not mapID then
        return nil
    end
    local width, height = WorldMap.Size(mapID)
    return { mapID = mapID, x = x, y = y, width = width, height = height }
end

-- Whether a quest is done in a dungeon or raid: the client's tag, else QuestieDB's raid flag.
local function instanceQuest(questID)
    local tagged = ns.Quests.IsInstance(questID)
    if tagged ~= nil then
        return tagged
    end
    local quest = questOf(questID)
    return quest ~= nil and quest.raid == true
end

-- The candidate to use: the selected quest's, then the nearest quest's, then one with no distance
-- known, then an item with no quest, each in the order found. With Only Near Its Quest, never
-- one whose quest is known to be far, nor a dungeon or raid quest's while you're outside one.
-- With Items With No Known Place off as well, nor one nothing gives a place for (a quest's with
-- no distance, or an item matched to no quest), unless it's the selected quest's: only while
-- you're outside an instance and your own place can be read, as otherwise every item has none.
local function choose()
    local selected = module.db.selected and ns.Quests.Selected()
    local limit = module.db.near and module.db.nearYards or nil
    local outside = limit and not ns.Instances.Here()
    local several = #candidates > 1
    local here = (several or limit) and whereAmI() or nil
    local placeless = outside and here ~= nil and not module.db.nowhere
    local best, bestRank, bestYards
    for _, candidate in ipairs(candidates) do
        local questID = candidate.questID
        local rank, yards, far = 4, nil, nil
        if questID then
            if outside and instanceQuest(questID) then
                far = true
            -- The selected quest's distance only matters to the limit, and a lone quest's too.
            elseif limit or (several and questID ~= selected) then
                yards, far = distance(questID, here)
            end
            rank = questID == selected and 1 or (yards and 2 or 3)
        end
        local tooFar = limit and (far or (yards and yards > limit))
        local unplaced = placeless and not yards and not (questID ~= nil and questID == selected)
        if not tooFar and not unplaced and (not best or rank < bestRank
            or (rank == bestRank and yards and bestYards and yards < bestYards)) then
            best, bestRank, bestYards = candidate, rank, yards
        end
    end
    return best
end

-- Whether moving can change the choice: there's more than one to choose from, or a quest's item
-- that Only Near Its Quest may take away or bring back.
local function moves()
    if #candidates > 1 then
        return true
    end
    return module.db.near and candidates[1] ~= nil and candidates[1].questID ~= nil
end

-- The button --------------------------------------------------------------------------------------

local function bindingText()
    local key = GetBindingKey(BINDING)
    if not key then
        return ""
    end
    -- As on action buttons: the game's abbreviated text ("s-C"), cut off at the button's width,
    -- or in short ("SC") while Short Keybinds is on. A controller button keeps the game's icon.
    local short = ns.Providers.Get("shortKeybinds") and ns.Keys.Short(key)
    return short or GetBindingText(key, nil, true)
end

local editing = false -- Edit Mode is open: the button shows, to be placed

local function shownAlpha()
    if editing then
        return 1
    end
    return (module.enabled and module.db.button and current) and 1 or 0
end

-- Whether the target is out of the item's range: true or false, or nil when there's no range to
-- tell (no target, an item with no range, a result the game keeps secret, or a unit the client
-- won't let an addon check in combat).
local function outOfRange()
    if not (current and isTrue(UnitExists("target"))) then
        return nil
    end
    if InCombatLockdown() and not isTrue(UnitCanAttack("player", "target")) then
        return nil
    end
    -- The log's own check for its item, as the tracker's button: 1 in range, 0 out of it.
    local index = currentFromLog and currentQuest and C_QuestLog.GetLogIndexForQuestID
        and C_QuestLog.GetLogIndexForQuestID(currentQuest)
    if isNumber(index) and IsQuestLogSpecialItemInRange then
        local valid = IsQuestLogSpecialItemInRange(index)
        if not isNumber(valid) then
            return nil
        end
        return valid == 0
    end
    if not C_Item.IsItemInRange then
        return nil
    end
    local inRange = C_Item.IsItemInRange(current, "target")
    if inRange == nil or not readable(inRange) then
        return nil
    end
    return not inRange
end

local function colorOf(global, fallback)
    local color = _G[global]
    if color and color.GetRGB then
        return color:GetRGB()
    end
    return fallback[1], fallback[2], fallback[3]
end

-- The key label and icon colors an action button would have: the label red out of range, and the
-- icon gray while the item can't be used, blue short of mana, or Action Bar Colors' tints while
-- it's on. Looked at every RANGE_TICK while the button shows an item, in combat too.
local function drawState()
    if not button then
        return
    end
    local out = outOfRange()
    local label = button.HotKey
    if keyText == "" then
        -- With no key, the action bar's dot, shown only while there's a range to tell.
        label:SetText(out ~= nil and (_G.RANGE_INDICATOR or "") or "")
    end
    if out then
        label:SetVertexColor(colorOf("RED_FONT_COLOR", { 1, 0.1, 0.1 }))
    else
        label:SetVertexColor(colorOf("ACTIONBAR_HOTKEY_FONT_COLOR", { 0.6, 0.6, 0.6 }))
    end
    local usable, noMana
    if current and C_Item.IsUsableItem then
        usable, noMana = C_Item.IsUsableItem(current)
    end
    if not (readable(usable) and readable(noMana)) then
        usable, noMana = nil, nil
    end
    local tints = ns.Providers.Get("actionBarColors")
    local color = (out and tints and tints.Range())
        or (current and usable == false and noMana and tints and tints.Resource())
        or (current and usable == false and (noMana and NO_MANA or UNUSABLE))
        or USABLE
    button.icon:SetVertexColor(color[1], color[2], color[3])
end

-- What the button shows: the item it uses, its count, cooldown, and key. Plain textures and text,
-- which may change in combat.
local function draw()
    if not button then
        return
    end
    local itemID = current
    local icon = itemID and C_Item.GetItemIconByID(itemID)
    button.icon:SetTexture(icon or SAMPLE_ICON)
    local count = itemID and C_Item.GetItemCount(itemID) or 0
    button.Count:SetText(isNumber(count) and count > 1 and count or "")
    button.icon:SetDesaturated(itemID ~= nil and isNumber(count) and count == 0)
    local start, duration, enable
    if itemID and C_Container.GetItemCooldown then
        start, duration, enable = C_Container.GetItemCooldown(itemID)
    end
    local ticking = ns.IsReadable(enable) and enable ~= 0 and enable ~= false
    if ticking and isNumber(start) and isNumber(duration) and duration > 0 then
        button.cooldown:SetCooldown(start, duration)
    else
        button.cooldown:Clear()
    end
    keyText = bindingText()
    button.HotKey:SetText(keyText)
    local alpha = shownAlpha()
    button:SetAlpha(alpha)
    button.style:Set(module.db.iconStyle, module.db.glow)
    button.style:Glow(alpha > 0)
    -- Range and usable looked at while it shows an item.
    button.watcher:SetShown(module.enabled and current ~= nil and alpha > 0)
    drawState()
end

-- The real button's tooltip, and the sample's on the module's page, which with no quest item to
-- show has the module's name for the item's.
local function onEnter(self)
    if self == button and (not current or self:GetAlpha() == 0) then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if current then
        GameTooltip:SetItemByID(current)
    else
        GameTooltip:SetText(module.title)
    end
    local title = current and currentQuest and ns.Quests.Title(currentQuest)
    if title then
        GameTooltip:AddDoubleLine(L.QUESTITEMBUTTON_FOR, title, 1, 1, 1, 1, 1, 1)
    end
    local green = _G.GREEN_FONT_COLOR
    GameTooltip:AddLine(L.QUESTITEMBUTTON_HINT_HIDE, green.r, green.g, green.b)
    GameTooltip:Show()
end

local function onLeave()
    GameTooltip:Hide()
end

local hide -- set below, once refresh is

-- After the secure click: a Shift right click, which has no secure action, hides the item. On
-- release only, as clicks come on press too.
local function onPostClick(_, mouseButton, down)
    if not down and mouseButton == "RightButton" and IsShiftKeyDown() and current then
        hide(current)
    end
end

local function place()
    if not button or InCombatLockdown() then
        return
    end
    button:SetScale(module.db.scale / 100)
    ns.EditMode.Place(button, module.db.x, module.db.y)
end

-- What a button is drawn with: its icon, cooldown, art, count, and key label. The real button's,
-- and the sample's on the module's page.
local function dress(button)
    button:SetSize(ICON_SIZE, ICON_SIZE)
    button.icon = button:CreateTexture(nil, "BORDER")
    button.icon:SetAllPoints()
    -- Its numbers sized as Cooldown Numbers says while it's on.
    button.cooldown = ns.Cooldowns.New(button, ICON_SIZE)
    button.cooldown:SetAllPoints()
    -- The frame art, highlight, and glow; the count and key on its text frame, over the art, the
    -- glow, and the cooldown.
    button.style = ns.IconStyle.New(button, button.icon, ICON_SIZE)
    local text = button.style.text
    button.Count = text:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.Count:SetPoint("BOTTOMRIGHT", -2, 2)
    button.HotKey = text:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
    button.HotKey:SetPoint("TOPRIGHT", -2, -3)
    -- One line no wider than the button, as Blizzard's action buttons keep their key label.
    button.HotKey:SetSize(ICON_SIZE - 4, 10)
    button.HotKey:SetJustifyH("RIGHT")
    button.HotKey:SetWordWrap(false)
    ns.Keys.Label(button.HotKey, 10) -- Keybind Text's size and look, or Text Style's
end

-- The button on the module's page: the item it would use now, or a sample one, with its key and
-- the look Icon Style and Glow give it. A click on it does nothing.
module.preview = {
    stage = "frame",
    build = function(parent)
        local sample = CreateFrame("Button", nil, parent)
        dress(sample)
        -- Hovered as the real one is: its highlight and its tooltip.
        sample:SetScript("OnEnter", onEnter)
        sample:SetScript("OnLeave", onLeave)
        return sample
    end,
    paint = function(stage)
        local sample, db = stage.sample, module.db
        sample:SetScale(db.scale / 100)
        sample.icon:SetTexture(current and C_Item.GetItemIconByID(current) or SAMPLE_ICON)
        sample.HotKey:SetText(bindingText())
        sample.style:Set(db.iconStyle, db.glow)
        sample.style:Glow(true)
    end,
}

local function build()
    button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
    button:SetFrameStrata("MEDIUM")
    -- Down and up, so it acts on whichever the player's "Cast action keybinds on key down" says.
    button:RegisterForClicks("AnyUp", "AnyDown")
    dress(button)
    -- Not the secure button's own OnUpdate: a plain frame of ours, shown while there's an item.
    button.watcher = ns.Frames.Watcher(module, RANGE_TICK, drawState)
    button:SetScript("OnEnter", onEnter)
    button:SetScript("OnLeave", onLeave)
    button:SetScript("PostClick", onPostClick)
    button:SetAlpha(0)
end

-- Puts the chosen item on the button, out of combat.
local applying = false
local function apply()
    if applying then
        return
    end
    applying = true
    ns.AfterCombat(function()
        applying = false
        if not button then
            return
        end
        local on = module.enabled
        local itemID = on and wanted or nil
        if itemID ~= current then
            -- A left click with any modifier, and a plain right click; nothing for a Shift right
            -- click, which hides the item instead (onPostClick).
            local kind = itemID and "item" or nil
            button:SetAttribute("*type1", kind)
            button:SetAttribute("type2", kind)
            button:SetAttribute("item", itemID and ("item:" .. itemID) or nil)
        end
        current, currentQuest = itemID, on and wantedQuest or nil
        currentFromLog = on and wantedFromLog or nil
        button:EnableMouse(shownAlpha() > 0)
        button:SetShown(on)
        draw()
    end)
end

local function update()
    if not module.enabled then
        return
    end
    local best = choose()
    wanted, wantedQuest = best and best.itemID, best and best.questID
    wantedFromLog = best and best.fromLog or nil
    if wanted ~= current or wantedQuest ~= currentQuest or wantedFromLog ~= currentFromLog then
        apply()
    end
    if moves() then
        recheck:Start(RECHECK, update)
    else
        recheck:Cancel()
    end
end

local function refresh()
    collect()
    update()
end

local queue = ns.Frames.Coalesce(refresh, DELAY, module)

-- Hidden items -----------------------------------------------------------------------------------

-- An item's link for chat, or "Item 1234" while the game hasn't loaded it yet.
local function itemText(itemID)
    local link = select(2, C_Item.GetItemInfo(itemID))
    return ns.IsText(link, true) and link or format(L.QUESTITEMBUTTON_ITEM, itemID)
end

-- Keeps an item off the button and the key for this character. In combat too: the button keeps
-- its item until combat ends, as it does for any other change.
hide = function(itemID)
    if not module.enabled or module.db.hidden[itemID] then
        return
    end
    module.db.hidden[itemID] = true
    GameTooltip:Hide()
    ns.Print(format(L.QUESTITEMBUTTON_HID, itemText(itemID)))
    refresh()
end

-- An item's name for the menu (its icon goes beside it), or "Item 1234".
local function itemName(itemID)
    local name = C_Item.GetItemNameByID(itemID)
    return ns.IsText(name, true) and name or format(L.QUESTITEMBUTTON_ITEM, itemID)
end

local function changed()
    if module.enabled then
        refresh()
    end
end

local function unhide(itemID)
    if module.db.hidden[itemID] then
        module.db.hidden[itemID] = nil
        ns.Print(format(L.QUESTITEMBUTTON_RESTORED_ONE, itemText(itemID)))
        changed()
    end
end

local function unhideAll()
    local count = 0
    for _ in pairs(module.db.hidden) do
        count = count + 1
    end
    module.db.hidden = {}
    ns.Print(format(ns.Text.Plural(L.QUESTITEMBUTTON_RESTORED, count), count))
    changed()
end

-- The hidden items, by name: one picked shows again, or all of them at once.
local function hiddenMenu(_, root)
    local ids = {}
    for itemID in pairs(module.db.hidden) do
        ids[#ids + 1] = itemID
    end
    local names = {}
    for _, itemID in ipairs(ids) do
        names[itemID] = itemName(itemID)
    end
    sort(ids, function(a, b)
        return names[a] < names[b]
    end)
    root:CreateTitle(L.QUESTITEMBUTTON_RESET)
    for _, itemID in ipairs(ids) do
        local icon = C_Item.GetItemIconByID(itemID)
        local label = icon and ("|T" .. icon .. ":0|t " .. names[itemID]) or names[itemID]
        local entry = root:CreateButton(label, function()
            unhide(itemID)
        end)
        entry:SetTooltip(function(tooltip)
            tooltip:SetItemByID(itemID)
        end)
    end
    root:CreateDivider()
    root:CreateButton(L.QUESTITEMBUTTON_SHOW_ALL, unhideAll)
end

module.actions = {
    {
        name = L.QUESTITEMBUTTON_RESET,
        button = L.QUESTITEMBUTTON_RESET_BUTTON,
        description = L.QUESTITEMBUTTON_RESET_DESC,
        fn = function()
            if next(module.db.hidden) == nil then
                ns.Print(L.QUESTITEMBUTTON_NONE_HIDDEN)
                return
            end
            ns.Menus.Open(UIParent, hiddenMenu)
        end,
    },
}

local function onQuestieReady()
    if module.enabled then
        wipe(quests)
        wipe(spots)
        wipe(elsewhere)
        queue()
    end
end

-- Edit Mode shows the button, with a question mark while there's no item, so it can be placed.
local function onEditMode(active)
    editing = active and true or false
    if button and not InCombatLockdown() then
        button:EnableMouse(shownAlpha() > 0)
    end
    draw()
end

-- QuestieDB matches bag items to quests, and says where a quest is when the game doesn't, so
-- it's asked for (and loaded, if it loads on demand) only while Quest Items in Your Bags or Only
-- Near Its Quest is on.
local function wantQuestie()
    if module.db.bags or module.db.near then
        QuestieDB.OnReady(onQuestieReady)
    else
        QuestieDB.Cancel(onQuestieReady)
    end
end

-- Short Keybinds turned on or off: the key label follows it.
ns.Providers.OnChanged("shortKeybinds", function()
    if module.enabled then
        draw()
    end
end)

-- Action Bar Colors turned on or off, or its options changed: the icon's tint follows it.
ns.Providers.OnChanged("actionBarColors", function()
    if module.enabled then
        drawState()
    end
end)

function module:OnEnable()
    self:On("QUEST_LOG_UPDATE", queue)
    self:On("BAG_UPDATE_DELAYED", queue)
    self:On("SUPER_TRACKING_CHANGED", update)
    self:On("ZONE_CHANGED_NEW_AREA", queue)
    self:On("PLAYER_REGEN_ENABLED", update)
    self:On("BAG_UPDATE_COOLDOWN", draw)
    self:On("UPDATE_BINDINGS", draw)
    self:On("PLAYER_TARGET_CHANGED", drawState)
    wantQuestie()
    -- The button is secure: made, placed, and given to Edit Mode out of combat.
    ns.AfterCombat(function()
        if not module.enabled then
            return
        end
        if not button then
            build()
        end
        place()
        ns.EditMode.RegisterModule(module, button, L.QUESTITEMBUTTON_TITLE, place, onEditMode)
    end)
    apply()
    queue()
end

function module:OnDisable()
    QuestieDB.Cancel(onQuestieReady)
    wipe(candidates)
    wipe(quests)
    wipe(points)
    wipe(spots)
    wipe(elsewhere)
    spotsMap, wanted, wantedQuest, wantedFromLog, editing = nil, nil, nil, nil, false
    if button then
        button:SetAlpha(0)
        button.watcher:Hide()
    end
    ns.AfterCombat(function()
        if button and not module.enabled then
            ns.EditMode.Unregister(button)
        end
    end)
    apply()
end

function module:OnOptionChanged(key)
    if key == "bags" then
        wantQuestie()
        queue()
    elseif key == "near" then
        wantQuestie()
        update()
    elseif key == "finished" then
        queue()
    elseif key == "selected" or key == "nearYards" or key == "nowhere" then
        update()
    else
        apply()
    end
end
