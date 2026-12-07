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
-- background move down with it. These are widget calls on frames that aren't protected (the quest
-- item button is a plain Button on this client), and every layout of Blizzard's anchors the
-- blocks and sizes the section again from its own fields, so nothing of ours lasts past the next
-- update without this putting it back.
-- Blizzard decides how many quests fit from its own sums, without our headers, so when the room
-- it has left under the section, less what the sections below take (roomBelow), can't hold them
-- all, the quests at the bottom are hidden until the rest fit with their headers, as Blizzard
-- leaves out the quests it has no room for, rather than the headers all going with a dozen quests
-- tracked. Only when not even the first quest fits with its header
-- are there none, and the tracker looks as Blizzard lays it out. While the section slides open, Blizzard anchors its first quest itself each frame
-- (AdjustSlideAnchor), so the first header sits over the section's title until the slide's
-- update. Turning the option off puts the blocks back where AnchorBlock puts them and the
-- section's height back to what UpdateHeight sets.
-- A quest leaving with its turn-in animation, and the quest popups above the quests, join the run
-- above them and never start a header.
--
-- Collapsing a zone (Collapse Zones) goes the same way, the other direction: the zone's quests
-- stay tracked, their blocks are hidden (Blizzard shows each again at its next layout, and this
-- hides it again after), the next zone's first quest is anchored up under the collapsed header,
-- and the section is made that much shorter. Which zones are collapsed is kept per character, by
-- the zone's name.
local _, ns = ...

local type, pairs, ceil, format, setmetatable, wipe = type, pairs, math.ceil, string.format, setmetatable, wipe
local CreateFrame, PlaySound, SOUNDKIT = CreateFrame, PlaySound, SOUNDKIT
local L = ns.L
local Quests = ns.Quests
local module = ns.modules.QuestTracker
local internal = module.internal

-- Pixels between a header and its zone's first quest before Space Below Zones: the quest's map
-- button rises 5 above the quest (see The look), and 3 more keep a name off the button's art.
local BUTTON_RISE = 8
local MAX_BLOCKS = 200 -- a walk down the blocks stops here, whatever their links say

-- The room under a name, down to its zone's first quest.
local function gapBelow()
    return BUTTON_RISE + module.db.zoneBelow
end

-- What we keep for a section, apart from its frame: Blizzard's Quests section, and the sample of
-- it a Settings preview shows (Lib/Previews.lua's questtracker stage), which is laid out by the
-- same code. `holder` is our frame on the section's contents, for the headers; `texts` our
-- headers (each its name's font string, with its other parts on it), reused in order; `shifted`
-- the blocks we anchored lower and `hidden` those of a collapsed zone we hid; `extended` whether
-- we gave the section a height other than Blizzard's. A sample's also has `headers` (each
-- quest's zone, in place of the quest log's), `collapsed` (its own collapsed zones, so a click
-- on it changes nothing of the character's), `off` (drawn without us), and `onChange`.
local views = setmetatable({}, { __mode = "k" })
local layout

local function viewOf(frame)
    local view = views[frame]
    if not view then
        view = {
            texts = {},
            shifted = setmetatable({}, { __mode = "k" }),
            hidden = setmetatable({}, { __mode = "k" }),
            extended = false,
        }
        views[frame] = view
    end
    return view
end

---The Quests section, or nil on a client whose tracker isn't built this way.
---@return table?
local function section()
    local frame = QuestObjectiveTracker
    if type(frame) == "table" and type(frame.ContentsFrame) == "table" and frame.SetHeight then
        return frame
    end
    return nil
end

---Anchors a block as ObjectiveTrackerModuleMixin:AnchorBlock does, `extra` pixels lower: under
---`relative`'s `point` by `base`, or under the section's contents at the top with no `relative`.
---@param frame table the section
---@param block table
---@param relative table? what it hangs from, nil for the first block
---@param point string? `relative`'s point
---@param base number? the offset from that point, before `extra`
---@param extra number
local function anchor(frame, block, relative, point, base, extra)
    if not relative then
        relative, point, base = frame.ContentsFrame, "TOP", frame.fromHeaderOffsetY or -10
    end
    block:ClearAllPoints()
    block:SetPoint("TOP", relative, point, 0, base - extra)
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
-- centered with a line either side. At its right end, from the edge in: the collapse button
-- (the art of the section's own, Blizzard_ObjectiveTrackerModule.xml), then the count of the
-- zone's tracked quests when that's set to the right.

-- A quest's map button sits left of its title and a little above it (its TOPRIGHT 7 px left of
-- the title's TOPLEFT and 5 px up, Blizzard_ObjectiveTrackerQuestPOIBlock.lua on the `forever`
-- branch, checked 2026-12-02; the button about 22 px wide, measured on a screenshot). So a name
-- at the left starts where the buttons' art does (a few pixels inside the button), and the room
-- under a name (BUTTON_RISE) clears the button's top.
local ICON_REACH = 25 -- how far left of a quest's title its map button's art starts
local LINE_GAP = 6 -- pixels between a name and its line, and between the parts at the right
local LINE_ALPHA = 0.3 -- the line, in the name's color
local EDGE = 4 -- pixels the header stops short of the tracker's right edge
local TOGGLE = 14 -- the collapse button's art, a little under the section's own 16
local ART_GAP = 4 -- pixels between that art and the name, when it's at the left
local ATLAS_OPEN = "ui-questtrackerbutton-secondary-collapse" -- shown while the zone is open
local ATLAS_SHUT = "ui-questtrackerbutton-secondary-expand"
local ATLAS_GLOW = "ui-questtrackerbutton-yellow-highlight"


-- A click on a header: its zone collapses or opens again.
local function onHeaderClick(button)
    local zone = button.zone
    if not zone then
        return
    end
    local view = button.view
    local shut = view.collapsed or module.db.zoneCollapsed
    shut[zone] = not shut[zone] or nil
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) -- as the section's own button
    end
    if view.onChange then
        view.onChange()
    else
        layout(nil)
    end
end

---Our nth header, made the first time it's needed, styled as the options say: its name, a line
---for each side of it, the count for the right, and the button over the row that collapses it.
---@param frame table the section
---@param view table the section's, from viewOf
---@param n number
---@return table text
local function headerText(frame, view, n)
    local holder = view.holder
    if not holder then
        holder = CreateFrame("Frame", nil, frame.ContentsFrame)
        holder:SetAllPoints()
        view.holder = holder
    end
    local texts = view.texts
    local text = texts[n]
    if not text then
        text = holder:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerLineFont")
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetMaxLines(1)
        text.left = holder:CreateTexture(nil, "ARTWORK")
        text.right = holder:CreateTexture(nil, "ARTWORK")
        text.count = holder:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerLineFont")
        local button = CreateFrame("Button", nil, holder)
        button:SetScript("OnClick", onHeaderClick)
        button.view = view
        button.art = button:CreateTexture(nil, "ARTWORK")
        button.art:SetSize(TOGGLE, TOGGLE)
        if ns.Frames.HasAtlas(ATLAS_GLOW) then
            local glow = button:CreateTexture(nil, "HIGHLIGHT")
            glow:SetAtlas(ATLAS_GLOW)
            glow:SetBlendMode("ADD")
            glow:SetAllPoints(button.art)
        end
        text.button = button
        texts[n] = text
    end
    local db = module.db
    -- The quests' font as it is now (the font object again first, for its shadow), then our size
    -- of it with the headers' own Outline and Smooth Text over the tracker text's, which the
    -- font object's flags already carry: so Global here is the tracker's own look.
    local font = _G.ObjectiveTrackerLineFont
    local file, size, flags = font:GetFont()
    local r, g, b = ns.Colors.Read(internal.ZONE_COLORS, db.zoneColor)
    if not r then
        r, g, b = ns.Colors.Read(internal.ZONE_COLORS, "gold")
    end
    for _, part in pairs({ text, text.count }) do
        part:SetFontObject(font)
        if file and size then
            part:SetFont(file, size * db.zoneSize / 100, ns.Fonts.Flags(flags, db.zoneOutline, db.zoneSmooth))
        end
        part:SetTextColor(r, g, b)
    end
    text.left:SetColorTexture(r, g, b, LINE_ALPHA)
    text.right:SetColorTexture(r, g, b, LINE_ALPHA)
    return text
end

---Puts a header over the first quest of its zone and draws the rest of it in the room the name
---leaves.
---@param holder table the frame the headers are on
---@param text table from headerText
---@param block table the zone's first quest
---@param inset number how far the quests sit from the section's left edge
---@param title string the zone's name
---@param quests number? how many of its quests are tracked, when the count shows
---@param shut boolean the zone is collapsed
local function placeHeader(holder, text, block, inset, title, quests, shut)
    local db = module.db
    local align, counting = db.zoneAlign, quests and db.zoneCount
    local left, right, count, button = text.left, text.right, text.count, text.button
    text:SetText(counting == "name" and format(L.QUESTTRACKER_ZONE_COUNT_FORMAT, title, quests)
        or counting == "before" and format(L.QUESTTRACKER_ZONE_COUNT_BEFORE_FORMAT, quests, title) or title)
    local width, name = holder:GetWidth(), text:GetStringWidth()
    text:ClearAllPoints()
    left:ClearAllPoints()
    right:ClearAllPoints()
    count:ClearAllPoints()
    button:ClearAllPoints()
    -- Everything else hangs from the name by one point each, a distance along the row worked
    -- out from where the name's left edge is in the section.
    -- The collapse button's art: at the row's right end, or just left of the name, which makes
    -- room for it (`lead`).
    local side = db.zoneCollapse
    local atlas = shut and ATLAS_SHUT or ATLAS_OPEN
    local art = button.art
    local drawn = side ~= "off" and ns.Frames.HasAtlas(atlas)
    local lead = drawn and side == "left" and TOGGLE + ART_GAP or 0
    local textLeft
    if align == "center" then
        text:SetPoint("BOTTOM", block, "TOP", (lead - inset) / 2, gapBelow())
        textLeft = (width - name + lead) / 2
    else
        textLeft = (align == "quest" and inset or inset - ICON_REACH) + lead
        text:SetPoint("BOTTOMLEFT", block, "TOPLEFT", textLeft - inset, gapBelow())
    end
    text:Show()
    -- The right end, from the edge in.
    local rightEnd = width - EDGE
    button:SetShown(side ~= "off")
    if side ~= "off" then
        button.zone = title
        button:SetPoint("LEFT", text, "LEFT", -textLeft, 0)
        button:SetSize(width, text:GetStringHeight() + 6)
        art:SetShown(drawn)
        if drawn then
            art:SetAtlas(atlas)
            art:ClearAllPoints()
            if side == "left" then
                art:SetPoint("RIGHT", text, "LEFT", -ART_GAP, 0)
            else
                art:SetPoint("RIGHT", text, "LEFT", rightEnd - textLeft, 0)
                rightEnd = rightEnd - TOGGLE - LINE_GAP
            end
        end
    end
    count:SetShown(counting == "right")
    if count:IsShown() then
        count:SetText(quests)
        count:SetPoint("RIGHT", text, "LEFT", rightEnd - textLeft, 0)
        rightEnd = rightEnd - count:GetStringWidth() - LINE_GAP
    end
    local lines = db.zoneLine
    local leftRoom = align == "center" and textLeft - lead - LINE_GAP or 0
    local rightRoom = rightEnd - (textLeft + name) - LINE_GAP
    left:SetShown(lines and leftRoom >= LINE_GAP)
    if left:IsShown() then
        left:SetSize(leftRoom, 1)
        left:SetPoint("RIGHT", text, "LEFT", -LINE_GAP - lead, 0)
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
    text.count:Hide()
    text.button:Hide()
end

-- One pass's blocks in order, their zones, and the blocks it saw, reused.
local blocks, zones, seen = {}, {}, {}

---Lays the headers out, or takes them away, as the options and the section are now.
---@param available number? the room Blizzard gave the section at this update
---@param sample table? a preview's sample section, in place of Blizzard's
function layout(available, sample)
    local frame = sample or section()
    if not frame then
        return
    end
    local view = viewOf(frame)
    local shifted, hiddenBlocks = view.shifted, view.hidden
    local db = module.db
    -- Every block is walked, off too, so the ones moved or hidden before go back.
    local count = 0
    local on = module.enabled and db.zoneHeaders and not frame.isCollapsed and not view.off
    local headers = on and (view.headers or Quests.LogHeaders())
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
            local text = headerText(frame, view, 1)
            text:SetText(title)
            room = ceil(text:GetStringHeight()) + db.zoneSpace + gapBelow()
        end
        used = used + 1
    end
    -- Hide a Lone Zone: one header over everything tracked says nothing the quests don't.
    if used == 1 and db.zoneLone then
        starts, used = {}, 0
    end
    -- How many quests each header stands over, for Zone Quest Count: the entries with a zone
    -- from its start to the next. Worked out before the quests that don't fit are cut, so a zone
    -- cut short still counts all its tracked quests.
    local counts
    if used > 0 and db.zoneCount ~= "off" then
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
    local shutZones = used > 0 and db.zoneCollapse ~= "off" and (view.collapsed or db.zoneCollapsed) or nil
    local between = -(frame.fromBlockOffsetY or -10)
    -- What fits. Blizzard filled the room it gave the section without our headers, so with many
    -- quests tracked the headers can't all fit as well. Rather than drop the headers, the quests
    -- at the bottom are cut, as Blizzard cuts those it has no room for: `last` is the last block
    -- shown, the most that fit with their headers in what Blizzard left under the section and the
    -- sections below take. A collapsed zone's hidden quests give their room back first. When not
    -- even the first block fits with its header, there are no headers, as Blizzard lays it out.
    local last = count
    if used > 0 then
        available = available or frame.availableHeight or 0
        local budget = available - (frame.contentsHeight or 0) - roomBelow(frame)
        local heights, after = {}, 0
        for i = 1, count do
            heights[i] = blocks[i]:GetHeight() + between
            after = after + heights[i]
        end
        local extra, shutHere, best = 0, false, nil
        for i = 1, count do
            local title = starts[i]
            if title then
                extra = extra + room
                shutHere = shutZones and shutZones[title] and true or false
            end
            if shutHere then
                extra = extra - heights[i]
            end
            after = after - heights[i]
            -- The height ours adds to Blizzard's with the blocks after this one cut: a collapsed
            -- zone at the end gives back one gap less (see `saved` below).
            if extra + (shutHere and between or 0) - after <= budget then
                best = i
            end
        end
        if not best then
            starts, used = {}, 0
        else
            last = best
            for i = last + 1, count do
                starts[i] = nil
            end
        end
    end
    -- Each zone's first quest lower, any block moved before and not a first now put back, and a
    -- collapsed zone's blocks hidden with the next zone brought up under its header. What the
    -- next block hangs from: the block above's bottom, or a collapsed zone's first block's top,
    -- which is where that zone's quests would have started. The blocks after `last` are hidden,
    -- and the section ends above them (`cut`).
    local n, saved, cut = 0, 0, 0
    local relative, point, base
    local shut = false
    for i = 1, count do
        local current = blocks[i]
        local title = starts[i]
        if i > last then
            -- Hidden, so where it hangs doesn't matter: Blizzard anchors it again at its next layout.
            cut = cut + current:GetHeight() + between
            shifted[current] = nil
            current:Hide()
            hiddenBlocks[current] = true
        else
            if title then
                anchor(frame, current, relative, point, base, room)
                shifted[current] = true
                n = n + 1
                shut = shutZones and shutZones[title] and true or false
                local text = headerText(frame, view, n) -- first: it makes the holder
                placeHeader(view.holder, text, current, current.offsetX or frame.blockOffsetX or 20, title,
                    counts and counts[i], shut)
                if shut then
                    relative, point, base = current, "TOP", 0
                end
            elseif shifted[current] then
                anchor(frame, current, relative, point, base, 0)
                shifted[current] = nil
            end
            if shut then
                saved = saved + current:GetHeight() + between
                current:Hide()
                hiddenBlocks[current] = true
            else
                if hiddenBlocks[current] then
                    current:Show()
                    hiddenBlocks[current] = nil
                end
                relative, point, base = current, "BOTTOM", -between
            end
        end
        seen[current] = true
        blocks[i], zones[i] = nil, nil
    end
    -- The last zone shown collapsed: nothing comes up under it, so the section ends at its header.
    if shut and saved > 0 then
        saved = saved - between
    end
    -- A block no longer in the list was let go: Blizzard anchors and shows it again when it's used.
    for old in pairs(shifted) do
        if not seen[old] then
            shifted[old] = nil
        end
    end
    for old in pairs(hiddenBlocks) do
        if not seen[old] then
            hiddenBlocks[old] = nil
        end
    end
    wipe(seen)
    local texts = view.texts
    for i = n + 1, #texts do
        hideHeader(texts[i])
    end
    if n > 0 then
        frame:SetHeight(blizzardHeight(frame) + n * room - saved - cut)
        view.extended = true
    elseif view.extended then
        frame:SetHeight(blizzardHeight(frame))
        view.extended = false
    end
    internal.requestFit()
end

-- After each update of the section, with the room it was given.
local function onSectionUpdate(frame, available)
    if module.db.zoneHeaders or viewOf(frame).extended then
        layout(type(available) == "number" and available or nil)
    end
end

---Lays the headers out on a preview's sample section, with the code that lays out Blizzard's.
---@param frame table the sample section, shaped as Blizzard's
---@param headers table<number, string> each sample quest's zone, by its ID
---@param on boolean false to draw the sample without us
---@param onChange fun() called after a click on a header collapsed or opened its zone
function internal.previewZoneHeaders(frame, headers, on, onChange)
    local view = viewOf(frame)
    view.headers, view.off, view.onChange = headers, not on, onChange
    view.collapsed = view.collapsed or {}
    layout(nil, frame)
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
