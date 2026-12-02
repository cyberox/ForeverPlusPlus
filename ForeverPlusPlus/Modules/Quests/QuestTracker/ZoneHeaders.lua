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

local type, pairs, ceil, format, setmetatable, wipe = type, pairs, math.ceil, string.format, setmetatable, wipe
local CreateFrame = CreateFrame
local HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR = HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR
local L = ns.L
local Quests = ns.Quests
local module = ns.modules.QuestTracker
local internal = module.internal

-- Pixels between a header and its zone's first quest before Space Below Zones: the quest's map
-- button rises 5 above the quest (see The look), and 3 more keep a name off the button's art.
local BUTTON_RISE = 8

-- The room under a name, down to its zone's first quest.
local function gapBelow()
    return BUTTON_RISE + module.db.zoneBelow
end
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

-- The look ---------------------------------------------------------------------------------------
-- A header is the zone's name with a thin line beside it across the tracker, as a list's group
-- title is drawn: the name in the quests' own font (ObjectiveTrackerLineFont, which the module
-- styles and Edit Mode's Text Size sizes) at a percent of its size, in a color apart from the
-- titles' difficulty colors, at the tracker's left edge, in line with the quest names, or
-- centered with a line either side.

-- A quest's map button sits left of its title and a little above it (its TOPRIGHT 7 px left of
-- the title's TOPLEFT and 5 px up, Blizzard_ObjectiveTrackerQuestPOIBlock.lua on the `forever`
-- branch, checked 2026-12-02; the button about 22 px wide, measured on a screenshot). So a name at the left starts where the
-- buttons' art does (a few pixels inside the button), and the room under a name (BUTTON_RISE)
-- clears the button's top.
local ICON_REACH = 25 -- how far left of a quest's title its map button's art starts
local LINE_GAP = 6 -- pixels between a name and its line
local LINE_ALPHA = 0.3 -- the line, in the name's color
local EDGE = 4 -- pixels a line stops short of the tracker's right edge

local COLORS = {
    white = HIGHLIGHT_FONT_COLOR,
    gold = NORMAL_FONT_COLOR,
    gray = { r = 0.7, g = 0.7, b = 0.7 }, -- between the objectives' two grays, so it reads as neither
}

---Our nth header, made the first time it's needed, styled as the options say: its text, and a
---line for each side of it.
---@param frame table the section
---@param n number
---@return table text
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
        text.left = holder:CreateTexture(nil, "ARTWORK")
        text.right = holder:CreateTexture(nil, "ARTWORK")
        texts[n] = text
    end
    local db = module.db
    -- The quests' font as it is now, then our size of it: the font object again first, so a
    -- change of its face or outline since reaches a header at 100% too.
    local font = _G.ObjectiveTrackerLineFont
    text:SetFontObject(font)
    local file, size, flags = font:GetFont()
    if file and size and db.zoneSize ~= 100 then
        text:SetFont(file, size * db.zoneSize / 100, flags)
    end
    local color = COLORS[db.zoneColor] or COLORS.white
    text:SetTextColor(color.r, color.g, color.b)
    text.left:SetColorTexture(color.r, color.g, color.b, LINE_ALPHA)
    text.right:SetColorTexture(color.r, color.g, color.b, LINE_ALPHA)
    return text
end

---Puts a header over the first quest of its zone, `inset` pixels in from the section's left edge
---for the quests' own, and draws its lines in the room the name leaves.
---@param text table from headerText, its text already set
---@param block table the zone's first quest
---@param inset number how far the quests sit from the section's left edge
local function placeHeader(text, block, inset)
    local db = module.db
    local align = db.zoneAlign
    local width, name = holder:GetWidth(), text:GetStringWidth()
    local left, right = text.left, text.right
    text:ClearAllPoints()
    left:ClearAllPoints()
    right:ClearAllPoints()
    local leftRoom, rightRoom = 0, 0
    if align == "center" then
        text:SetPoint("BOTTOM", block, "TOP", -inset / 2, gapBelow())
        leftRoom = (width - name) / 2 - LINE_GAP
        rightRoom = leftRoom - EDGE
    else
        local at = align == "quest" and inset or inset - ICON_REACH
        text:SetPoint("BOTTOMLEFT", block, "TOPLEFT", at - inset, gapBelow())
        rightRoom = width - at - name - LINE_GAP - EDGE
    end
    text:Show()
    local lines = db.zoneLine
    left:SetShown(lines and leftRoom >= LINE_GAP)
    if left:IsShown() then
        left:SetSize(leftRoom, 1)
        left:SetPoint("RIGHT", text, "LEFT", -LINE_GAP, 0)
    end
    right:SetShown(lines and rightRoom >= LINE_GAP)
    if right:IsShown() then
        right:SetSize(rightRoom, 1)
        right:SetPoint("LEFT", text, "RIGHT", LINE_GAP, 0)
    end
end

local function hideHeader(text)
    text:Hide()
    text.left:Hide()
    text.right:Hide()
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
            room = ceil(text:GetStringHeight()) + module.db.zoneSpace + gapBelow()
        end
        used = used + 1
    end
    -- How many quests each header stands over, for Zone Quest Count: the entries with a zone
    -- from its start to the next.
    local counts
    if used > 0 and module.db.zoneCount then
        counts = {}
        local start
        for i = 1, count do
            if starts[i] then
                start = i
                counts[start] = 0
            end
            if start and zones[i] then
                counts[start] = counts[start] + 1
            end
        end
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
            text:SetText(counts and format(L.QUESTTRACKER_ZONE_COUNT_FORMAT, title, counts[i]) or title)
            placeHeader(text, current, current.offsetX or frame.blockOffsetX or 20)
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
        hideHeader(texts[i])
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
