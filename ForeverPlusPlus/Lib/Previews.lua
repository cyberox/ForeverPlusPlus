-- Previews: a sample of one of Blizzard's frames on a module's Settings page, which the module's
-- own code draws on, so the player sees what an option does without finding the real thing. A
-- stage is a look-alike of our own with made-up content (a row of action buttons, a bag's item
-- buttons): plain frames in Blizzard's art, never Blizzard's templates, whose scripts would run in
-- our tainted call, and nothing protected, so it draws in combat too. The player's own interface
-- is never touched.
--
-- A module paints a stage by declaring `module.preview = { stage = "actionbar", paint = fn }`, and
-- a part of one the same way on itself (`part.preview`): it paints with its module's others on
-- that stage, with `on` true while the part is. A module's page shows each where it belongs
-- (`Previews.Places`): the module's own, and a stage all its parts with a preview paint, in the
-- page's one place; a part's alone, or one only some parts paint, in a part's band, over its
-- options.
-- `paint(stage, on)` draws on the stage's samples with the same functions that draw on the real
-- frames, never a copy of them, so the sample can't show what the game won't; with `on` false it
-- takes its drawing off. Only what the module decides from the character (whether an item is
-- known, whether a spell is in range) comes from the sample instead. Every module of a stage
-- paints it, on or off, so a module's page shows the sample as the game would with all of them.
-- A stage whose content is the page's own (`def.paged`: the window stage's rows, a list each
-- module fills its own way) is painted only by the page's module and its parts. A part that draws
-- on a second stage gives its paint for it in `preview.also` (`{ window = fn }`), run after that
-- stage's own previews have painted.
--
-- A stage's situations are the states an option only shows in (out of range, on cooldown), each a
-- checkbox under the sample. Before each pass the stage puts every sample back as Blizzard would
-- draw it in those situations (`reset`), then the modules paint. A module's page shows only the
-- situations its preview lists (`preview.situations`, a list of their keys; all of them without
-- one), and the sample is in none of the others there, so a page shows what its module changes.
-- A module's page shows the situations of every part of it on that stage. `stage.page` is the
-- module whose page the stage is on.
--
-- A live stage (`def.live`) is the real thing instead: a tooltip of our own that the game fills in,
-- so every module's tooltip hooks draw on it as on any tooltip, with nothing to paint. A module
-- declares only `preview = { stage = "unittooltip" }`, and with `start = { item = id }` the item
-- its page starts on (one of `Previews.ITEM`). While Hold to Compare is held the stage is
-- bare (`Previews.Bare`), which Core's tooltip hooks and Lib/ItemTooltip.lua's leave alone.
local _, ns = ...

local ipairs, pairs, min, max, ceil, CreateFrame = ipairs, pairs, math.min, math.max, math.ceil, CreateFrame

local L = ns.L
local Frames, Kit = ns.Frames, ns.SettingsKit

local Previews = {}
ns.Previews = Previews

local stages = {} -- name -> stage
-- A stage of one module's or part's own (`def.own`: the frame stage) has a copy per owner, so two
-- parts' samples on one page each have a frame of their own to show at once (each in its band).
-- Made the first time that owner's preview shows, and kept.
local copies = {} -- name -> { [owner] = stage }

-- A stage's state as it starts: its situations as their defaults.
local function newState(name, def)
    -- `chosen` is what the player ticked; `situation` is that, for the situations the page shows.
    local stage = { name = name, def = def, situation = {}, chosen = {} }
    for _, situation in ipairs(def.situations or {}) do
        if situation.choices then
            stage.chosen[situation[1]] = situation.default
        else
            stage.chosen[situation[1]] = situation[3] ~= false
        end
        stage.situation[situation[1]] = stage.chosen[situation[1]]
    end
    return stage
end

-- The stage a preview of `owner` shows on: the one stage of its name, or its owner's own copy.
local function stageFor(name, owner)
    local stage = stages[name]
    if not stage.def.own then
        return stage
    end
    copies[name] = copies[name] or setmetatable({}, { __mode = "k" })
    local copy = copies[name][owner]
    if not copy then
        copy = newState(name, stage.def)
        copy.owner = owner
        copies[name][owner] = copy
    end
    return copy
end

---Adds a stage. `def.build(stage, frame)` makes its samples in `frame` (`def.width` by
---`def.height`) the first time a shelf shows it; `def.reset(stage)` draws them as Blizzard would in
---`stage.situation` (a set of the keys in `def.situations`, a list of { key, name, on }, on at
---first unless `on` is false; one with `choices`, a function giving { value, text } each, is a
---dropdown `width` wide whose value is the situation's, `default` at first); `def.events` are the
---events that paint it again while it shows, and `def.after(stage)` runs once the modules have
---painted, for a stage that draws from what they left (the chat stage's lines).
---`def.live` is a stage the game fills in, which no module paints, and `def.description` its
---tooltip in place of the shared one. `def.own` is a stage of the page's module or part alone,
---always painted on and with no Hold to Compare; `def.paged` one of the page's module and its
---parts alone, each painted on as it is (see Previews.Paint).
---@param name string
---@param def table
function Previews.NewStage(name, def)
    stages[name] = newState(name, def)
end

-- Whether a declared preview is on a stage there is: one it paints, or a live one.
local function usable(preview)
    local stage = type(preview) == "table" and stages[preview.stage]
    return stage and (preview.paint or stage.def.live) and true or false
end

-- A module's previews: its own, then each of its parts' that declares one (`part.preview`, as a
-- module's). Each is { owner = the module or part, preview = what it declared }.
local function previewsOf(module)
    local list = {}
    if module.preview then
        list[1] = { owner = module, preview = module.preview }
    end
    for _, part in ipairs(module.parts or {}) do
        local preview = rawget(part, "preview")
        if preview then
            list[#list + 1] = { owner = part, preview = preview }
        end
    end
    return list
end

---The preview a module's page shows: the one of its part `part` (the part's key) when given, else
---the module's own, else that of its first part to have one. Nil when there's none on a stage
---there is.
---@param module table
---@param part? string a part's key
---@return table? owner the module or part that declared it
---@return table? preview
function Previews.Of(module, part)
    for _, entry in ipairs(previewsOf(module)) do
        local key = entry.owner ~= module and entry.owner.key or nil
        if (part == nil or part == key) and usable(entry.preview) then
            return entry.owner, entry.preview
        end
    end
end

---Whether a module's preview (or its part's) is a tall one, which a page with the room puts in a
---column beside the options and not over them: a stage that says so (`def.tall`: the quest
---tracker, the tooltips, the chat window, the unit frames, the nameplates), or a preview that
---does (`preview.side`, for a tall frame of a module's own on the `frame` stage). `side = false`
---says the opposite, for a short sample on a tall stage (Auction House's tooltip, a few lines).
---@param module table
---@param part? string a part's key
---@return boolean
function Previews.Tall(module, part)
    local _, declared = Previews.Of(module, part)
    if not declared then
        return false
    end
    if declared.side ~= nil then
        return declared.side and true or false
    end
    return stages[declared.stage].def.tall and true or false
end

---Whether `module`, or its part `part`, has a preview on a stage there is (see Previews.Of).
---@param module table
---@param part? string a part's key
---@return boolean
function Previews.Has(module, part)
    return Previews.Of(module, part) ~= nil
end

---The name of the stage a module's preview (or its part's) is on, or nil with none. A page shows
---a stage once, so a part whose stage the page already shows gets no shelf of its own.
---@param module table
---@param part? string a part's key
---@return string?
function Previews.StageOf(module, part)
    local _, declared = Previews.Of(module, part)
    return declared and declared.stage or nil
end

---The name of a module's preview (or its part's), for its tab on a page with more than one: what
---the sample is, never the part that draws on it, since others do too. The preview's own
---(`preview.tab`: a quest giver's list on the `window` stage), else its stage's (`def.tab`: the
---Quest Tracker), else nil, for a sample only its own module or part makes (the `frame` stage).
---@param module table
---@param part? string a part's key
---@return string?
function Previews.TabOf(module, part)
    local _, declared = Previews.Of(module, part)
    return declared and (declared.tab or stages[declared.stage].def.tab) or nil
end

---Where each of a module's previews goes on its page, so what a shelf shows belongs to what's
---around it. `page` is the previews of the whole page, for its one place (on top, or the column
---beside the options), in order, each `{ part = key }` (nil for the module's own): the module's
---own, then a stage that every part of it with a preview paints (all its marks on the one bag),
---once each. `bands` is the parts with a sample in their band (`[key] = true`), drawn over their
---options: a stage only that part paints on this page, a stage of its own (the frame stage), or a
---stage some of the parts paint but not all, in the first one's band (Quest Details' quest giver
---list, under Quest Levels; Gray Quest Icons, which paints it too, has none of its own). A part
---on the stage of the module's own preview has no shelf of its own.
---`listed`, the parts that have a band on the page (`[key] = true`), leaves the others out.
---@param module table
---@param listed? table
---@return table[] page
---@return table bands
function Previews.Places(module, listed)
    local entries, painters = {}, {}
    for _, entry in ipairs(previewsOf(module)) do
        local part = entry.owner ~= module and entry.owner.key or nil
        if usable(entry.preview) and (part == nil or not listed or listed[part]) then
            entries[#entries + 1] = { part = part, preview = entry.preview }
            local stage = entry.preview.stage
            painters[stage] = (painters[stage] or 0) + 1
            -- A part that draws on another stage too (`preview.also`) shares that one.
            for other in pairs(entry.preview.also or {}) do
                painters[other] = (painters[other] or 0) + 1
            end
        end
    end
    -- The parts with a preview: a stage every one of them paints is the whole page's.
    local parts = 0
    for _, entry in ipairs(entries) do
        if entry.part ~= nil then
            parts = parts + 1
        end
    end
    local page, bands, placed = {}, {}, {}
    for _, entry in ipairs(entries) do
        local stage = entry.preview.stage
        if entry.part == nil then
            page[#page + 1] = { part = nil }
            placed[stage] = true
        elseif stages[stage].def.own or painters[stage] < 2 then
            bands[entry.part] = true
        elseif not placed[stage] then
            placed[stage] = true
            if painters[stage] >= parts then
                page[#page + 1] = { part = entry.part }
            else
                -- Some of the parts paint it, not all: it's in the first one's band, which is
                -- what it's about there (Quest Details' quest giver list, under Quest Levels),
                -- and the others that paint it have none of their own.
                bands[entry.part] = true
            end
        end
    end
    return page, bands
end

local bare = setmetatable({}, { __mode = "k" }) -- a live stage's tooltip -> true while compared

---Whether a tooltip is a live stage's shown without us (Hold to Compare), so a tooltip hook of ours
---leaves it as the game drew it.
---@param tooltip table
---@return boolean
function Previews.Bare(tooltip)
    return bare[tooltip] or false
end

-- Marks a live stage's tooltip as shown without us, or not. The tooltip stages' alone
-- (Lib/PreviewTooltip.lua).
function Previews.SetBare(tooltip, on)
    bare[tooltip] = on or nil
end

---The made-up players who speak in sample chat, and stand in the sample party.
---@type { name: string, class: string, level: number }[]
Previews.SPEAKERS = {
    { name = "Testy Moonwhisper", class = "DRUID", level = 60 },
    { name = "Brannoc Stonefist", class = "WARRIOR", level = 24 },
    { name = "Mirelle Dawnbrook", class = "PRIEST", level = 8 },
    { name = "Gorrik Ashpaw", class = "HUNTER", level = 41 },
}

local paintStage

---Draws a stage again while it shows: as Blizzard would have it, then each module's part. Each
---copy of an owner's own stage that shows too.
---@param name string
function Previews.Paint(name)
    paintStage(stages[name])
    for _, copy in pairs(copies[name] or {}) do
        paintStage(copy)
    end
end

function paintStage(stage)
    local name = stage and stage.name
    -- Not from inside itself: a sample moved or hidden under the mouse as the stage is drawn
    -- tells of the mouse leaving it, which would paint again.
    if not (stage and stage.frame and stage.frame:IsVisible()) or stage.painting then
        return
    end
    stage.painting = true
    ns.Call(stage.def.reset, stage) -- through Call, so an error can't leave `painting` set
    -- First the previews of this stage, then the paints others give for it (`preview.also[name]`,
    -- a part that draws on two stages), over what those drew, as a hook on a frame runs after the
    -- code that set it up.
    for pass = 1, 2 do
        for _, key in ipairs(ns.order) do
            local module = ns.modules[key]
            for _, entry in ipairs(previewsOf(module)) do
                local owner, preview = entry.owner, entry.preview
                local paint
                if pass == 1 then
                    paint = preview.stage == name and preview.paint
                else
                    paint = preview.stage ~= name and preview.also and preview.also[name]
                end
                -- A stage of the page's module or part alone (`def.own`) is painted by that one, on
                -- or off. One of the page's module alone (`def.paged`) is painted by that module
                -- and its parts, each on as it is. A part counts as on while it and its module are.
                if paint and (not stage.def.own or owner == stage.owner)
                    and (not stage.def.paged or module == stage.page) then
                    ns.Call(paint, stage, stage.def.own or not stage.compare and owner.enabled and true or false)
                end
            end
        end
    end
    -- What a stage draws from the modules' work, once they have all had their turn.
    if stage.def.after then
        ns.Call(stage.def.after, stage)
    end
    stage.painting = nil
end

-- The mouse on a sample -----------------------------------------------------------------------
-- A sample answers the mouse as the real thing does, so a page's preview is a demo of it: its
-- highlight, its tooltip, and what a click does where that shows something. `stage.hovered` is the
-- sample under the mouse, for a module that draws by it (Nameplate Highlight).

-- Has `frame` tell the stage of the mouse over it. `tooltip(frame)` fills GameTooltip for it,
-- and with `repaint` the stage is drawn again as the mouse comes and goes. For the stages' files.
function Previews.Hoverable(stage, frame, tooltip, repaint)
    frame:EnableMouse(true)
    frame:SetScript("OnEnter", function(self)
        stage.hovered = self
        if repaint then
            Previews.Paint(stage.name)
        end
        if tooltip then
            tooltip(self)
        end
    end)
    frame:SetScript("OnLeave", function(self)
        if stage.hovered == self then
            stage.hovered = nil
        end
        GameTooltip:Hide()
        if repaint then
            Previews.Paint(stage.name)
        end
    end)
end

-- Follows the mouse over the whole stage (`stage.mouse`), for one whose Mouse Over situation is
-- about all of it (the chat's). The frames on it take the mouse themselves, so the stage's own
-- OnEnter would end at each of them: its rectangle is asked every frame instead. For the stages'
-- files.
function Previews.FollowMouse(stage, frame)
    frame:SetScript("OnUpdate", function(self)
        local over = self:IsMouseOver() and true or false
        if over ~= (stage.mouse or false) then
            stage.mouse = over
            if stage.apply then
                stage.apply()
            end
            Previews.Paint(stage.name)
        end
    end)
end

local function paintAgain(stage)
    -- A dropdown's text may be an item's name that has only now loaded.
    if stage.sync and stage.frame and stage.frame:IsVisible() then
        stage.sync()
    end
    -- The same content drawn again as its data comes in: a live stage keeps its fit.
    stage.again = true
    paintStage(stage)
    stage.again = nil
end
local function paintShown()
    for name, stage in pairs(stages) do
        paintAgain(stage)
        for _, copy in pairs(copies[name] or {}) do
            paintAgain(copy)
        end
    end
end
-- An item's data arriving, or Text Style changing, after the modules drew.
local paintSoon = Frames.Coalesce(paintShown, 0.3)
ns.Fonts.OnGlobalChanged(paintSoon)

-- A stage's events (`def.events`) are heard while any shelf shows it: counted, since two copies
-- of an owner's own stage can show at once and one going mustn't stop the other's.
local listening = {} -- event -> how many shown stages want it
local function listen(def, on)
    for _, event in ipairs(def.events or {}) do
        local count = (listening[event] or 0) + (on and 1 or -1)
        listening[event] = max(count, 0)
        if on and count == 1 then
            ns.On(event, paintSoon)
        elseif not on and count == 0 then
            ns.Off(event, paintSoon)
        end
    end
end

-- The shelf ---------------------------------------------------------------------------------------

local PAD = 10

---Whether a module's preview (or its part's) can go in a column `width` wide beside the options:
---a tall one (Previews.Tall), or one whose stage fits the column at four fifths of its own size or
---more (a window, the minimap, the map), where a wide one (the action bar) would be drawn too
---small to read. Never one that says `side = false`.
---@param module table
---@param part? string a part's key
---@param width number the column's
---@return boolean
function Previews.Beside(module, part, width)
    local _, declared = Previews.Of(module, part)
    if not declared or declared.side == false then
        return false
    end
    if Previews.Tall(module, part) then
        return true
    end
    return (width - 8 - 2 * PAD) / stages[declared.stage].def.width >= 0.8
end

local CHECK = 22
-- The most of the page's height a box may take and still stay at its top (shelf.Holds).
local HOLD_SHARE = 0.5
local HOLD_OVER = 6 -- a held box's backing reaches this far over the page's top, up to the head's buttons
-- A situation's checkbox with its name after it, as one frame, or its dropdown.
local function newSituation(parent, stage, situation, apply)
    local key = situation[1]
    local holder = CreateFrame("Frame", nil, parent)
    if situation.choices then
        local width = situation.width or 180
        local dropdown = Kit.NewDropdown(holder, width, situation.choices, function()
            return stage.chosen[key]
        end, function(value)
            stage.chosen[key] = value
            apply()
            Previews.Paint(stage.name)
        end)
        holder:SetSize(width, CHECK)
        if dropdown then
            dropdown:SetPoint("LEFT")
            -- Its text may be a name the game had still to load when the menu was made.
            function holder.Sync()
                dropdown:GenerateMenu()
            end
        end
        return holder
    end
    local box = Kit.NewCheckbox(holder, CHECK, function(checked)
        stage.chosen[key] = checked
        apply()
        Previews.Paint(stage.name)
    end)
    box:SetPoint("LEFT")
    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", box, "RIGHT", 2, 0)
    label:SetText(situation[2])
    local width = ns.Text.Width(label)
    box:SetHitRectInsets(0, -(width + 2), 0, 0)
    holder:SetSize(CHECK + 2 + width, CHECK)
    function holder.Sync()
        box:SetChecked(stage.chosen[key] and true or false)
    end
    return holder
end

-- The frames left to right from the top left, `top` down, on as many lines as they need. Returns
-- how far down they end.
local function flow(box, frames, top, width)
    local x, y = PAD, top
    for _, frame in ipairs(frames) do
        local w = frame:GetWidth()
        if x > PAD and x + w > width - PAD then
            x, y = PAD, y + CHECK + 4
        end
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", box, "TOPLEFT", x, -y)
        x = x + w + 12
    end
    return y + CHECK
end

local overlays = setmetatable({}, { __mode = "k" }) -- scroll frame -> our frame over it

-- A frame over the scroll frame `frame` is in, over its rows and cut off at its edges, for a
-- shelf's box; nil on a page that doesn't scroll.
local function overlayOf(frame)
    while frame do
        if frame.SetScrollChild then
            local overlay = overlays[frame]
            if not overlay then
                overlay = CreateFrame("Frame", nil, frame)
                overlay:SetAllPoints(frame)
                overlay:SetClipsChildren(true)
                overlay:SetFrameLevel(frame:GetFrameLevel() + 60)
                overlays[frame] = overlay
            end
            return overlay
        end
        frame = frame:GetParent()
    end
end

local clips = setmetatable({}, { __mode = "k" }) -- overlay -> our frame in it for the boxes that scroll
local clipHeld = setmetatable({}, { __mode = "k" }) -- such a frame -> the box held at the top over it

-- A frame filling `overlay` that cuts off the boxes that scroll away with their bands (a part's
-- own, `scrolls`) where a box held at the top of the page starts: they share the overlay with it,
-- so without this one scrolled up under the held box is drawn over it (seen in game, 2026-12-07:
-- Auction Totals' sample over Auction House's tooltip).
local function clipOf(overlay)
    local clip = clips[overlay]
    if not clip then
        clip = CreateFrame("Frame", nil, overlay)
        clip:SetPoint("TOPLEFT")
        clip:SetPoint("BOTTOMRIGHT")
        clip:SetClipsChildren(true)
        clips[overlay] = clip
    end
    return clip
end

local clipTop = setmetatable({}, { __mode = "k" }) -- such a frame -> how far under the overlay's top it starts

-- Starts the clip `top` under the overlay's top: under the held box while `box` is held there (`top`
-- its height and the backing's margin), or at the top again once the box that held it no longer is.
local function holdClip(clip, box, top)
    if top then
        clipHeld[clip] = box
    elseif clipHeld[clip] == box then
        clipHeld[clip] = nil
        top = 0
    else
        return
    end
    if clipTop[clip] ~= top then
        clipTop[clip] = top
        clip:ClearAllPoints()
        clip:SetPoint("TOPLEFT", 0, -top)
        clip:SetPoint("BOTTOMRIGHT")
    end
end

---A module's preview for its Settings page: a box `width` wide with the stage it paints, the
---stage's situations as checkboxes under it, and a button that shows the sample without us while
---it's held. The stage's frame is one (one per owner for a stage of its own, the frame stage),
---moved to whichever shelf shows. `shelf.Refresh()` draws it again, after an option changed.
---
---On top of a page the box stays at the top of the page while its options scroll under it. A
---player who doesn't want the samples turns them all off with the page head's Examples checkbox
---(Settings/Page.lua), which builds the page without shelves. With `scrolls` (a part's own, in its band) it scrolls
---away with its band instead, since the bands under it aren't its part's. With `side`, the shelf
---is a column beside the options instead: `parent` is a frame that doesn't scroll, the box is the
---shelf's own and never folds, and a stage wider than the column is drawn smaller to fit it.
---@param parent table
---@param module table one `Previews.Has` is true for
---@param width number
---@param part? string the key of the part whose preview it shows (see Previews.Of)
---@param side? boolean
---@param scrolls? boolean
---@return table shelf
function Previews.NewShelf(parent, module, width, part, side, scrolls)
    local owner, declared = Previews.Of(module, part)
    local stage = stageFor(declared.stage, owner)
    local def = stage.def
    -- The one stage frame is drawn at this shelf's scale while this shelf shows it.
    local scale = side and min(1, (width - 8 - 2 * PAD) / def.width) or 1
    -- The shelf is only the box's place in the page. The box itself is over the page, a child of
    -- a frame over the scroll frame (overlayOf) and not of anything that scrolls: it follows the
    -- shelf down to the top of the page and stays there (shelf.Place), over the rows that go on
    -- scrolling under it, and a live stage's tooltip can be its child, since nothing measures it
    -- there. On a page that doesn't scroll it is the shelf's own child.
    local shelf = CreateFrame("Frame", nil, parent)
    local overlay = not side and overlayOf(parent) or nil
    local clip = overlay and clipOf(overlay)
    local box = Frames.StyledBox(overlay and (scrolls and clip or overlay) or shelf)
    Frames.StyleBox(box, true, 80)
    box:EnableMouse(true)
    Kit.AddTooltip(box, L.PREVIEW_TITLE, def.description or L.PREVIEW_DESC)
    -- Solid while it's held at the top, so the rows under it don't show through: across the
    -- whole page and a little under the box, since the box is narrower than the page and the
    -- rows would show beside it and over its edge.
    -- It's a frame beside the scroll frame, not in the overlay: seen in game (2026-12-03), rows
    -- show for some pixels above where the overlay starts, and the overlay clips what's in it, so
    -- only something outside it can cover them. Over the rows, under the overlay and the box.
    local backing
    local scroll = overlay and overlay:GetParent()
    local outside = scroll and scroll:GetParent()
    if outside then
        local cover = CreateFrame("Frame", nil, outside)
        cover:SetFrameLevel(scroll:GetFrameLevel() + 59)
        cover:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, HOLD_OVER)
        cover:SetPoint("RIGHT", scroll, "RIGHT", 0, 0)
        cover:SetPoint("BOTTOM", box, "BOTTOM", 0, -4)
        local black = cover:CreateTexture(nil, "BACKGROUND")
        black:SetAllPoints()
        black:SetColorTexture(0, 0, 0, 1)
        backing = cover
    else
        backing = box:CreateTexture(nil, "BACKGROUND", nil, -8)
        backing:SetAllPoints()
        backing:SetColorTexture(0, 0, 0, 1)
    end
    backing:Hide()
    local placedX, placedY
    ---Puts the box where the shelf is, or at the top of the page once the shelf has scrolled
    ---past it. Asked every frame the shelf shows, and by Settings as the page scrolls.
    function shelf.Place()
        if not overlay then
            return
        end
        local top, left, at, x = overlay:GetTop(), overlay:GetLeft(), shelf:GetTop(), shelf:GetLeft()
        if not (top and left and at and x) then
            return
        end
        local below = top - at -- how far under the page's top the shelf is: less than 0, past it
        local held = below < 0 and shelf.Holds()
        local y = held and 0 or below
        x = x - left + 4
        if x ~= placedX or y ~= placedY then
            placedX, placedY = x, y
            box:ClearAllPoints()
            box:SetPoint("TOPLEFT", overlay, "TOPLEFT", x, -y)
        end
        backing:SetShown(held)
        if not scrolls then
            local height = held and box:GetHeight()
            holdClip(clip, box, height and height + 4 or nil)
        end
    end
    ---Whether the box stays at the top of the page once the shelf scrolls past it. Not a box
    ---that would take most of the page (a tall tooltip's): that one scrolls away with its shelf,
    ---or there would be no room left for the options it shows, nor one in a part's band.
    ---@return boolean
    function shelf.Holds()
        if not overlay or scrolls then
            return false
        end
        local room, height = overlay:GetHeight(), box:GetHeight()
        return room ~= nil and height ~= nil and height <= room * HOLD_SHARE
    end
    if overlay then
        box:Hide()
        shelf:SetScript("OnUpdate", shelf.Place)
        shelf:HookScript("OnShow", function()
            shelf.Place()
            box:Show()
        end)
        shelf:HookScript("OnHide", function()
            box:Hide()
            backing:Hide()
            if not scrolls then
                holdClip(clip, box, nil)
            end
        end)
    else
        box:SetPoint("TOPLEFT", 4, 0)
        box:SetPoint("BOTTOMRIGHT", -4, 0)
    end

    -- The situations this module's page shows: those its preview lists, or all of them. A page
    -- of a whole module shows those of every part of it that paints the same stage, since they
    -- all draw on the one sample, whichever part's preview the shelf was made for.
    local listed = declared.situations
    if listed then
        local union = {}
        for _, entry in ipairs(previewsOf(module)) do
            if entry.preview.stage == declared.stage and usable(entry.preview) then
                if not entry.preview.situations then
                    union = nil
                    break
                end
                for _, key in ipairs(entry.preview.situations) do
                    union[#union + 1] = key
                end
            end
        end
        listed = union
    end
    local shows = {}
    for _, situation in ipairs(def.situations or {}) do
        shows[situation[1]] = not listed
    end
    for _, key in ipairs(listed or {}) do
        shows[key] = true
    end
    local function apply()
        for key, shown in pairs(shows) do
            stage.situation[key] = shown and stage.chosen[key] or false
        end
        -- The real mouse over the stage is Mouse Over on any page, ticked or not.
        if stage.mouse then
            stage.situation.mouseover = true
        end
    end

    local controls = {}
    for _, situation in ipairs(def.situations or {}) do
        if shows[situation[1]] then
            controls[#controls + 1] = newSituation(box, stage, situation, apply)
        end
    end
    local compare = Frames.Button(box, L.PREVIEW_COMPARE, 120)
    compare:SetWidth(compare:GetTextWidth() + 24)
    local function setCompare(on)
        if stage.compare ~= on then
            stage.compare = on
            -- The same content with and without us: a live stage keeps its size, so the box
            -- and this button don't move under the mouse while it's held.
            stage.again = true
            Previews.Paint(stage.name)
            stage.again = nil
        end
    end
    compare:HookScript("OnMouseDown", function() setCompare(true) end)
    compare:HookScript("OnMouseUp", function() setCompare(false) end)
    compare:HookScript("OnHide", function() setCompare(false) end)
    -- Its tooltip under it, not up and to the right as a row's is: there it covered the sample
    -- the button is held to look at.
    compare:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(L.PREVIEW_COMPARE, 1, 1, 1)
        local gold = NORMAL_FONT_COLOR
        GameTooltip:AddLine(L.PREVIEW_COMPARE_DESC, gold.r, gold.g, gold.b, true)
        GameTooltip:Show()
    end)
    compare:HookScript("OnLeave", Kit.HideTooltip)
    -- Not under a frame that is all ours: there is nothing of the game's to compare it with.
    if def.own then
        compare:Hide()
    else
        controls[#controls + 1] = compare
    end

    -- A column's box has a button in that corner instead, which the page makes it bigger by
    -- (shelf.Fit): `shelf.OnExpand(expanded)` is the page's, called on its click. Not on a live
    -- stage, whose tooltip sizes itself.
    local expand
    if side and not def.live then
        expand = CreateFrame("Button", nil, box)
        expand:SetSize(22, 22)
        expand:SetPoint("TOPRIGHT", -2, -2)
        expand:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
        expand:SetFrameLevel(box:GetFrameLevel() + 20)
        ---Draws the button as the one that makes the box bigger, or small again.
        function shelf.SetExpanded(on)
            shelf.expanded = on and true or false
            local name = on and "Smaller" or "Bigger"
            expand:SetNormalTexture("Interface\\Buttons\\UI-Panel-" .. name .. "Button-Up")
            expand:SetPushedTexture("Interface\\Buttons\\UI-Panel-" .. name .. "Button-Down")
        end
        shelf.SetExpanded(false)
        expand:SetScript("OnClick", function()
            if shelf.OnExpand then
                shelf.OnExpand(not shelf.expanded)
            end
        end)
    end
    local laidOut
    local function layout()
        local height = (stage.height or def.height) * scale
        if height == laidOut then
            return false
        end
        laidOut = height
        local bottom = controls[1] and flow(box, controls, PAD + height + PAD, width - 8) or PAD + height
        local total = bottom + PAD
        shelf:SetSize(width, total)
        if overlay then
            box:SetSize(width - 8, total)
        end
        return true
    end
    layout()

    ---Makes the shelf `to` wide, its stage drawn as big as fits that, up to `most` times its own
    ---size (1 without it), and no taller than leaves the controls their room in `room`. For a
    ---column the page makes bigger and small again.
    ---@param to number
    ---@param most? number
    ---@param room? number the height there is
    function shelf.Fit(to, most, room)
        width = to
        scale = min(most or 1, (width - 8 - 2 * PAD) / def.width)
        if room then
            scale = max(0.5, min(scale, (room - 4 * PAD - 60) / (stage.height or def.height)))
        end
        laidOut = nil
        local shown = stage.shelf == shelf and stage.frame
        if shown then
            stage.frame:SetScale(scale)
            stage.frame:ClearAllPoints()
            stage.frame:SetPoint("TOP", box, "TOP", 0, -PAD / scale)
        end
        layout()
        if shown then
            Previews.Paint(stage.name)
        end
    end

    -- The one stage frame comes to the shelf that shows.
    local function attach()
        if not stage.frame then
            stage.frame = CreateFrame("Frame", nil, box)
            stage.frame:SetSize(def.width, stage.height or def.height)
            def.build(stage, stage.frame)
        end
        -- A dropdown starts each page on what that page's module asks for (`preview.start`), or
        -- its own default: an item the module's lines are about.
        if stage.shelf ~= shelf then
            local start = declared.start
            for _, situation in ipairs(def.situations or {}) do
                if situation.choices then
                    local key = situation[1]
                    stage.chosen[key] = start and start[key] or situation.default
                end
            end
        end
        stage.shelf, stage.owner, stage.preview = shelf, owner, declared
        -- The module whose page it's on, for a part that changes the whole sample (one that
        -- hides it) and so draws only on its own module's page.
        stage.page = module
        stage.apply = apply
        apply()
        -- The stage's height is the stage's, and this shelf may have last shown it at another.
        ---Makes the stage `height` tall, and the shelf with it; `shelf.OnResize` (Settings') lays
        ---the page out again around it.
        function stage.resize(height)
            stage.height = height
            stage.frame:SetHeight(height)
            if layout() and shelf.OnResize then
                shelf.OnResize()
            end
        end
        if layout() and shelf.OnResize then
            shelf.OnResize()
        end
        stage.frame:SetParent(box)
        stage.frame:SetScale(scale)
        stage.frame:ClearAllPoints()
        -- The offset is in the stage's own, scaled, units.
        stage.frame:SetPoint("TOP", box, "TOP", 0, -PAD / scale)
        stage.frame:Show()
        function stage.sync()
            for _, control in ipairs(controls) do
                if type(control.Sync) == "function" then
                    control.Sync()
                end
            end
        end
        stage.sync()
        if not stage.listening then
            stage.listening = true
            listen(def, true)
        end
        Previews.Paint(stage.name)
    end

    -- A shelf made while its page shows gets no OnShow, so the first refresh brings the stage.
    function shelf.Refresh()
        if not shelf:IsVisible() then
            return
        end
        shelf.Place()
        box:Show()
        if stage.shelf == shelf and stage.frame then
            -- A live stage may have grown or shrunk since.
            if layout() and shelf.OnResize then
                shelf.OnResize()
            end
            Previews.Paint(stage.name)
        else
            attach()
        end
    end

    shelf:HookScript("OnShow", attach)
    shelf:HookScript("OnHide", function()
        if stage.shelf == shelf then
            stage.shelf = nil
            if stage.listening then
                stage.listening = nil
                listen(def, false)
            end
        end
    end)
    return shelf
end

-- The frame stage ---------------------------------------------------------------------------------
-- A frame a module puts on the screen itself (Combat Alert's text, Currency Bar's box), shown on
-- its own page: `preview.build(parent)` makes a second one of it, with the function that makes the
-- real one, and `preview.paint(stage)` draws `stage.sample` as the settings are now, with the
-- function that draws the real one. The frame is all ours, so the stage is the page's module's
-- alone (`def.own`): only that module paints, whether it's on or off, since what it would add is
-- the thing to see, and there is no Hold to Compare. The sample is kept for the next time, sits in
-- the middle of the stage in the page's strata, scaled down if it's wider than the stage, and the
-- stage is as tall as it is.

local FRAME_WIDTH, FRAME_PAD = 400, 12
local FRAME_MIN, FRAME_MAX = 40, 260 -- the stage's least and greatest height

---The widest a frame stage's sample can be and still show at its own scale: wider, and it's
---scaled down to fit. For a module whose frame's width is a setting (Compass Bar), to draw its
---sample no wider than fits instead of small.
Previews.FRAME_ROOM = FRAME_WIDTH - 2 * FRAME_PAD

local function resetFrameStage(stage)
    stage.samples = stage.samples or {}
    for _, sample in pairs(stage.samples) do
        sample:Hide()
    end
    -- The page's module or part, and the preview it declared: each has a sample of its own.
    local owner, preview = stage.owner, stage.preview
    stage.sample = nil
    if not (owner and preview and preview.build) then
        return
    end
    local sample = stage.samples[owner]
    if not sample then
        sample = preview.build(stage.frame)
        if not sample then
            return
        end
        stage.samples[owner] = sample
    end
    -- In the page, whatever strata and place its module gives the real one.
    sample:SetParent(stage.frame)
    sample:SetFrameStrata(stage.frame:GetFrameStrata())
    sample:SetFrameLevel(stage.frame:GetFrameLevel() + 1)
    sample:SetClampedToScreen(false)
    sample:SetScale(1)
    sample:SetAlpha(1)
    sample:Show()
    stage.sample = sample
end

local function layoutFrameStage(stage)
    local sample = stage.sample
    if not sample then
        return
    end
    sample:ClearAllPoints()
    sample:SetPoint("CENTER", stage.frame, "CENTER")
    local width, height = sample:GetWidth(), sample:GetHeight()
    if not (ns.IsNumber(width) and ns.IsNumber(height)) then
        return
    end
    -- The scale its module's paint gave it (one whose Scale is the frame's own), and less where
    -- it wouldn't fit at that.
    local scale = sample:GetScale()
    if not (ns.IsNumber(scale) and scale > 0) then
        scale = 1
    end
    if width > 0 then
        scale = min(scale, (FRAME_WIDTH - 2 * FRAME_PAD) / width)
    end
    if height > 0 then
        scale = min(scale, (FRAME_MAX - 2 * FRAME_PAD) / height)
    end
    sample:SetScale(scale)
    local want = max(FRAME_MIN, ceil(height * scale) + 2 * FRAME_PAD)
    if stage.resize and want ~= stage.height then
        stage.resize(want)
    end
end

Previews.NewStage("frame", {
    own = true,
    width = FRAME_WIDTH,
    height = 60,
    build = function() end,
    reset = resetFrameStage,
    after = layoutFrameStage,
    -- An item or a spell a sample shows arriving (Loot Log's made-up loot, Trainer Spells' list).
    events = { "GET_ITEM_INFO_RECEIVED", "SPELL_DATA_LOAD_RESULT" },
})
