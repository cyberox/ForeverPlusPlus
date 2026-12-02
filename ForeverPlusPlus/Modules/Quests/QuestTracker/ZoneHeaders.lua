-- Quest Tracker's Zone Headers: the tracker's Quests section (QuestObjectiveTracker) with the
-- quests of each zone under the zone's name, as the quest log groups them. A quest's zone is the
-- quest log header it's under (ns.Quests.LogHeaders): the game's own text, so a class, profession,
-- or holiday the log files a quest under is a header of its own too, and a quest under none goes
-- last, under Other. QuestTracker.lua keeps each zone's quests together on the watch list (its
-- sort, the way Sort Quests reorders it), so each zone has one header.
--
-- Making room. Blizzard places each quest's block from Lua fields it adds up as it lays out (a
-- block's `height`, the section's `contentsHeight`, ObjectiveTrackerModuleMixin:InternalAddBlock),
-- and writing any of them would hand our values to the layout that also sets up the quest item
-- buttons, whose clicks need it untainted. So nothing of Blizzard's is written. After each update
-- of the section (a hook on its own Update, as the line styling uses), the first quest of each
-- zone is anchored lower, by the room for its header, the way AnchorBlock anchors it (to the
-- quest above's bottom, or to the section's contents at the top) with that much more offset; the
-- quests after it follow, each anchored to the one above. The section's frame is then made that
-- much taller than Blizzard's UpdateHeight made it, so the sections below and the tracker's own
-- background move down with it. These are widget calls on frames that aren't protected, and
-- every layout of Blizzard's anchors the blocks and sizes the section again from its own fields,
-- so nothing of ours lasts past the next update without this putting it back.
-- Blizzard decides how many quests fit from its own sums, without our headers, so the headers
-- show only while the room it has left under the section, less what the sections below take
-- (roomBelow), holds them all; otherwise there are none, and the tracker looks as Blizzard lays
-- it out. While the section slides open, Blizzard anchors its first quest itself each frame
-- (AdjustSlideAnchor), so the first header sits over the section's title until the slide's update. Turning the option off puts the blocks back
-- where AnchorBlock puts them and the section's height back to what UpdateHeight sets.
-- A quest leaving with its turn-in animation, and the quest popups above the quests, join the run
-- above them and never start a header. Headers aren't clickable: collapsing a zone would mean
-- untracking its quests, the only way to make a block go without laying the tracker out ourselves.
local _, ns = ...

local type, pairs, ceil, setmetatable, wipe = type, pairs, math.ceil, setmetatable, wipe
local CreateFrame = CreateFrame

local L = ns.L
local Quests = ns.Quests
local module = ns.modules.QuestTracker
local internal = module.internal

local GAP_ABOVE = 4 -- pixels a header adds above it, past Blizzard's own space between two quests
local GAP_BELOW = 4 -- pixels between a header and its zone's first quest
local MAX_BLOCKS = 200 -- a walk down the blocks stops here, whatever their links say

local holder -- our frame on the section's contents, for the headers' text
local texts = {} -- our header font strings, reused in order
local shifted = setmetatable({}, { __mode = "k" }) -- block -> true: one we anchored lower
local extended = false -- we made the section taller than Blizzard did

---The Quests section, or nil on a client whose tracker isn't built this way.
---@return table?
local function section()
    local frame = QuestObjectiveTracker
    if type(frame) == "table" and type(frame.ContentsFrame) == "table" and frame.SetHeight then
        return frame
    end
    return nil
end

---Anchors a block as ObjectiveTrackerModuleMixin:AnchorBlock does, `extra` pixels lower.
---@param frame table the section
---@param block table
---@param above table? the block above it, nil for the first
---@param extra number
local function anchor(frame, block, above, extra)
    local relative, point, offsetY
    if above then
        relative, point, offsetY = above, "BOTTOM", frame.fromBlockOffsetY or -10
    else
        relative, point, offsetY = frame.ContentsFrame, "TOP", frame.fromHeaderOffsetY or -10
    end
    block:ClearAllPoints()
    block:SetPoint("TOP", relative, point, 0, offsetY - extra)
    block:SetPoint("LEFT", block.offsetX or frame.blockOffsetX or 20, 0)
    if not block.fixedWidth then
        block:SetPoint("RIGHT")
    end
end

---The section's height as ObjectiveTrackerModuleMixin:UpdateHeight sets it.
---@param frame table
---@return number
local function blizzardHeight(frame)
    local height = (frame.contentsHeight or 0) + (frame.bottomSpacing or 0)
    if type(frame.heightModifiers) == "table" then
        for _, modifier in pairs(frame.heightModifiers) do
            if type(modifier) == "number" then
                height = height + modifier
            end
        end
    end
    return height
end

---The room the sections under this one take, as they were last laid out. The container gives
---them what this section's own sum leaves (ObjectiveTrackerContainerMixin:Update), which doesn't
---count our headers, so the headers must fit in what those sections leave too, or the last of
---them would run past the tracker's bottom. Sections with display priority are laid out first
---and already out of the room this one is given.
---@param frame table the section
---@return number
local function roomBelow(frame)
    local container = frame.parentContainer
    local modules = type(container) == "table" and container.modules
    if type(modules) ~= "table" then
        return 0
    end
    local spacing = type(container.moduleSpacing) == "number" and container.moduleSpacing or 0
    local below, past = 0, false
    for i = 1, #modules do
        local other = modules[i]
        if other == frame then
            past = true
        elseif past and type(other) == "table" and not other.hasDisplayPriority
            and other.IsShown and other:IsShown() and type(other.contentsHeight) == "number" then
            below = below + other.contentsHeight + spacing
        end
    end
    return below
end

---Our nth header text, made the first time it's needed. In the font of the quests' titles
---(ObjectiveTrackerLineFont, which the module styles and Edit Mode's Text Size sizes), in white,
---apart from the titles' gold and the objectives' gray.
---@param frame table the section
---@param n number
---@return table
local function headerText(frame, n)
    if not holder then
        holder = CreateFrame("Frame", nil, frame.ContentsFrame)
        holder:SetAllPoints()
    end
    local text = texts[n]
    if not text then
        text = holder:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerLineFont")
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetMaxLines(1)
        text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
        texts[n] = text
    end
    return text
end

-- One pass's blocks in order, their zones, and the blocks it saw, reused.
local blocks, zones, seen = {}, {}, {}

---Lays the headers out, or takes them away, as the option and the section are now.
---@param available number? the room Blizzard gave the section at this update
local function layout(available)
    local frame = section()
    if not frame then
        return
    end
    -- Every block is walked, off too, so the ones moved before go back.
    local count = 0
    local on = module.enabled and module.db.zoneHeaders and not frame.isCollapsed
    local headers = on and Quests.LogHeaders()
    local template = frame.blockTemplate
    local block = frame.firstBlock
    while type(block) == "table" and count < MAX_BLOCKS do
        count = count + 1
        blocks[count] = block
        local id = block.id
        local zone = false
        if headers and type(id) == "number" and not block.cached
            and (not template or block.template == template) then
            zone = headers[id] or L.QUESTTRACKER_ZONE_HEADERS_OTHER
        end
        zones[count] = zone
        block = block.nextBlock
    end
    local starts = on and count > 0 and Quests.ZoneStarts(zones, count) or {}
    -- The room every header takes, measured from the first one's text, and whether they all fit
    -- in what Blizzard has left under the section.
    local room, used = 0, 0
    for _, title in pairs(starts) do
        if room == 0 then
            local text = headerText(frame, 1)
            text:SetText(title)
            room = ceil(text:GetStringHeight()) + GAP_ABOVE + GAP_BELOW
        end
        used = used + 1
    end
    if used > 0 then
        available = available or frame.availableHeight or 0
        if frame.hasSkippedBlocks
            or used * room > available - (frame.contentsHeight or 0) - roomBelow(frame) then
            starts, used = {}, 0
        end
    end
    -- Each zone's first quest lower, and any block moved before and not a first now put back.
    local n, above = 0, nil
    for i = 1, count do
        local current = blocks[i]
        local title = starts[i]
        if title then
            anchor(frame, current, above, room)
            shifted[current] = true
            n = n + 1
            local text = headerText(frame, n)
            text:SetText(title)
            text:ClearAllPoints()
            -- Its left edge at the section's, left of the quests' map buttons, as the quest log
            -- sets a zone left of its quests.
            text:SetPoint("BOTTOMLEFT", current, "TOPLEFT", -(current.offsetX or frame.blockOffsetX or 20), GAP_BELOW)
            text:SetPoint("RIGHT", frame.ContentsFrame, "RIGHT")
            text:Show()
        elseif shifted[current] then
            anchor(frame, current, above, 0)
            shifted[current] = nil
        end
        seen[current] = true
        above = current
        blocks[i], zones[i] = nil, nil
    end
    -- A block no longer in the list was let go: Blizzard anchors it again when it's used.
    for block in pairs(shifted) do
        if not seen[block] then
            shifted[block] = nil
        end
    end
    wipe(seen)
    for i = n + 1, #texts do
        texts[i]:Hide()
    end
    if n > 0 then
        frame:SetHeight(blizzardHeight(frame) + n * room)
        extended = true
    elseif extended then
        frame:SetHeight(blizzardHeight(frame))
        extended = false
    end
    internal.requestFit()
end

-- After each update of the section, with the room it was given.
local function onSectionUpdate(_, available)
    if module.db.zoneHeaders or extended then
        layout(type(available) == "number" and available or nil)
    end
end

---Lays the headers out or takes them away, as the module or Zone Headers turns on or off.
function internal.updateZoneHeaders()
    local frame = section()
    if not frame then
        return
    end
    if module.enabled and module.db.zoneHeaders then
        module:Hook(frame, "Update", onSectionUpdate)
    end
    layout(nil)
end
