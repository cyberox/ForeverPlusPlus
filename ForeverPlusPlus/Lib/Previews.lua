-- Previews: a sample of one of Blizzard's frames on a module's Settings page, which the module's
-- own code draws on, so the player sees what an option does without finding the real thing. A
-- stage is a look-alike of our own with made-up content (a row of action buttons, a bag's item
-- buttons): plain frames in Blizzard's art, never Blizzard's templates, whose scripts would run in
-- our tainted call, and nothing protected, so it draws in combat too. The player's own interface
-- is never touched.
--
-- A module paints a stage by declaring `module.preview = { stage = "actionbar", paint = fn }`, and
-- a part of one the same way on itself (`part.preview`): it paints with its module's others on
-- that stage, with `on` true while the part is. A module's page shows the module's own preview,
-- else its first part's (`Previews.Of`), or one part's by its key.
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

local ipairs, pairs, floor, min, CreateFrame, GetTime = ipairs, pairs, math.floor, math.min, CreateFrame, GetTime
local max, ceil = math.max, math.ceil
local C_Item, GetBindingText, UnitExists = C_Item, GetBindingText, UnitExists
local UnitLevel = UnitLevel

local L = ns.L
local Frames, Kit = ns.Frames, ns.SettingsKit

local Previews = {}
ns.Previews = Previews

local stages = {} -- name -> stage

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
    stages[name] = stage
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
---does (`preview.side`, for a tall frame of a module's own on the `frame` stage).
---@param module table
---@param part? string a part's key
---@return boolean
function Previews.Tall(module, part)
    local _, declared = Previews.Of(module, part)
    if not declared then
        return false
    end
    return (declared.side or stages[declared.stage].def.tall) and true or false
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

---The keys of a module's parts that have a preview of their own, in order, for a page that lets
---the player pick which one its shelf shows.
---@param module table
---@return string[] keys
function Previews.Parts(module)
    local keys = {}
    for _, entry in ipairs(previewsOf(module)) do
        if entry.owner ~= module and usable(entry.preview) then
            keys[#keys + 1] = entry.owner.key
        end
    end
    return keys
end

local bare = setmetatable({}, { __mode = "k" }) -- a live stage's tooltip -> true while compared

---Whether a tooltip is a live stage's shown without us (Hold to Compare), so a tooltip hook of ours
---leaves it as the game drew it.
---@param tooltip table
---@return boolean
function Previews.Bare(tooltip)
    return bare[tooltip] or false
end

---Draws a stage again while it shows: as Blizzard would have it, then each module's part.
---@param name string
function Previews.Paint(name)
    local stage = stages[name]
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
-- and with `repaint` the stage is drawn again as the mouse comes and goes.
local function hoverable(stage, frame, tooltip, repaint)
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
-- OnEnter would end at each of them: its rectangle is asked every frame instead.
local function followMouse(stage, frame)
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

local function paintShown()
    for name, stage in pairs(stages) do
        -- A dropdown's text may be an item's name that has only now loaded.
        if stage.sync and stage.frame and stage.frame:IsVisible() then
            stage.sync()
        end
        -- The same content drawn again as its data comes in: a live stage keeps its fit.
        stage.again = true
        Previews.Paint(name)
        stage.again = nil
    end
end
-- An item's data arriving, or Text Style changing, after the modules drew.
local paintSoon = Frames.Coalesce(paintShown, 0.3)
ns.Fonts.OnGlobalChanged(paintSoon)

-- The shelf ---------------------------------------------------------------------------------------

local PAD = 10

---Whether a module's preview (or its part's) can go in a column `width` wide beside the options:
---a tall one (Previews.Tall), or one whose stage fits the column at four fifths of its own size or
---more (a window, the minimap, the map), where a wide one (the action bar) would be drawn too
---small to read.
---@param module table
---@param part? string a part's key
---@param width number the column's
---@return boolean
function Previews.Beside(module, part, width)
    local _, declared = Previews.Of(module, part)
    if not declared then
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

---A module's preview for its Settings page: a box `width` wide with the stage it paints, the
---stage's situations as checkboxes under it, and a button that shows the sample without us while
---it's held. The stage's frame is one, moved to whichever shelf shows. `shelf.Refresh()` draws it
---again, after an option changed.
---
---On top of a page the box can be folded to a strip by the button in its corner, for every
---preview at once and kept for the account (`ns.db.previewFolded`). With `side`, the shelf is a
---column beside the options instead: `parent` is a frame that doesn't scroll, the box is the
---shelf's own and never folds, and a stage wider than the column is drawn smaller to fit it.
---@param parent table
---@param module table one `Previews.Has` is true for
---@param width number
---@param part? string the key of the part whose preview it shows (see Previews.Of)
---@param side? boolean
---@return table shelf
function Previews.NewShelf(parent, module, width, part, side)
    local owner, declared = Previews.Of(module, part)
    local stage = stages[declared.stage]
    local def = stage.def
    -- The one stage frame is drawn at this shelf's scale while this shelf shows it.
    local scale = side and min(1, (width - 8 - 2 * PAD) / def.width) or 1
    local FOLDED = 28 -- a folded box's height (here: the file is at Lua's limit of 200 locals)
    local function folded()
        return not side and ns.db ~= nil and ns.db.previewFolded == true
    end
    -- The shelf is only the box's place in the page. The box itself is over the page, a child of
    -- a frame over the scroll frame (overlayOf) and not of anything that scrolls: it follows the
    -- shelf down to the top of the page and stays there (shelf.Place), over the rows that go on
    -- scrolling under it, and a live stage's tooltip can be its child, since nothing measures it
    -- there. On a page that doesn't scroll it is the shelf's own child.
    local shelf = CreateFrame("Frame", nil, parent)
    local overlay = not side and overlayOf(parent) or nil
    local box = Frames.StyledBox(overlay or shelf)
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
    end
    ---Whether the box stays at the top of the page once the shelf scrolls past it. Not a box
    ---that would take most of the page (a tall tooltip's): that one scrolls away with its shelf,
    ---or there would be no room left for the options it shows.
    ---@return boolean
    function shelf.Holds()
        if not overlay then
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
        end)
    else
        box:SetPoint("TOPLEFT", 4, 0)
        box:SetPoint("BOTTOMRIGHT", -4, 0)
    end

    -- The situations this module's page shows: those its preview lists, or all of them. A page
    -- of a whole module shows those of every part of it that paints the same stage, since they
    -- all draw on the one sample.
    local listed = declared.situations
    if part == nil and listed then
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

    -- The shelf and its box as tall as the stage is now (`stage.height`: a live stage grows and
    -- shrinks to what it shows, stage.resize), with the controls under it. Returns whether the
    -- height changed.
    -- Folded, it's a strip with the word Preview and the button that opens it again.
    local fold, foldLabel
    if not side then
        fold = CreateFrame("Button", nil, box)
        fold:SetSize(16, 16)
        fold:SetPoint("TOPRIGHT", -6, -6)
        fold:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
        foldLabel = box:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        foldLabel:SetPoint("LEFT", box, "TOPLEFT", PAD, -FOLDED / 2)
        foldLabel:SetText(L.PREVIEW_TITLE)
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
        local closed = folded()
        local height = (stage.height or def.height) * scale
        local key = closed and "folded" or height
        if key == laidOut then
            return false
        end
        laidOut = key
        local total = FOLDED
        if not closed then
            local bottom = controls[1] and flow(box, controls, PAD + height + PAD, width - 8) or PAD + height
            total = bottom + PAD
        end
        for _, control in ipairs(controls) do
            control:SetShown(not closed)
        end
        if stage.shelf == shelf and stage.frame then
            stage.frame:SetShown(not closed)
        end
        if fold then
            fold:SetNormalTexture(closed and "Interface\\Buttons\\UI-PlusButton-Up"
                or "Interface\\Buttons\\UI-MinusButton-Up")
            fold:SetPushedTexture(closed and "Interface\\Buttons\\UI-PlusButton-Down"
                or "Interface\\Buttons\\UI-MinusButton-Down")
            foldLabel:SetShown(closed)
        end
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
        stage.frame:SetShown(not folded())
        function stage.sync()
            for _, control in ipairs(controls) do
                if type(control.Sync) == "function" then
                    control.Sync()
                end
            end
        end
        stage.sync()
        for _, event in ipairs(def.events or {}) do
            ns.On(event, paintSoon)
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
            -- Folded or opened from another module's page since.
            if layout() and shelf.OnResize then
                shelf.OnResize()
            end
            Previews.Paint(stage.name)
        else
            attach()
        end
    end
    if fold then
        fold:SetScript("OnClick", function()
            ns.db.previewFolded = not folded() or nil
            if layout() and shelf.OnResize then
                shelf.OnResize()
            end
            Previews.Paint(stage.name)
        end)
    end

    shelf:HookScript("OnShow", attach)
    shelf:HookScript("OnHide", function()
        if stage.shelf == shelf then
            stage.shelf = nil
            for _, event in ipairs(def.events or {}) do
                ns.Off(event, paintSoon)
            end
        end
    end)
    return shelf
end

-- The bag stage -----------------------------------------------------------------------------------
-- Twelve bag slots, ten with an item. `stage.items` lists them: `icon` (the texture a mark goes
-- on), `link`, and what a module would otherwise ask the character: `known` (a recipe you know),
-- `upgrade`, `unusable`, `appearance` (a look you haven't collected), `disenchant`. A module that
-- marks items through ItemButtons.Walk paints them with `walk:Preview()`.

local BAG_ICON = ns.ItemButtons.BAG_ICON
local BAG_GAP, BAG_COLUMNS = 4, 6
local SLOT_ATLAS = "bags-item-slot64" -- the empty slot of Mainline's bags
local SLOT_FILE = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local BORDER_FILE = "Interface\\Common\\WhiteIconFrame" -- an item button's quality border
-- An item button's art under the mouse and while pressed (ItemButtonTemplate).
local BAG_HIGHLIGHT = "Interface\\Buttons\\ButtonHilight-Square"
local BAG_PUSHED = "Interface\\Buttons\\UI-Quickslot-Depress"

local Item = ns.GameData.Item
-- Classic items Forever has (the same ones Loot Rolls' examples use, checked by Self Test), with
-- the quality their border shows. False is an empty slot. Each is in the client's ItemSparse
-- (build 1.60.1.71139, wago.tools): Brutality Blade and Ironfoe, here before, have an Item row
-- but none there, so the item tooltip stage stayed at "Retrieving item information" (in game,
-- 2026-12-02).
local BAG_ITEMS = {
    { id = Item(12784, "Arcanite Reaper"), quality = 3, upgrade = true, disenchant = true, boe = true }, -- rare on Forever
    { id = Item(12640, "Lionheart Helm"), quality = 4, unusable = true },
    { id = Item(810, "Hammer of the Northern Wind"), quality = 4, appearance = true },
    { id = Item(19019, "Thunderfury, Blessed Blade of the Windseeker"), quality = 5 },
    { id = Item(6325, "Recipe: Brilliant Smallfish"), quality = 1, known = true },
    { id = Item(6948, "Hearthstone"), quality = 1 },
    { id = Item(2589, "Linen Cloth"), quality = 1, count = 20 },
    { id = Item(2770, "Copper Ore"), quality = 1, count = 8 },
    { id = Item(2318, "Light Leather"), quality = 1, count = 12 },
    false,
    false,
    false,
}

local function buildBag(stage, frame)
    stage.items = {}
    for index, item in ipairs(BAG_ITEMS) do
        -- A button for its highlight and pressed art, as an item button has; a click does nothing.
        local button = CreateFrame("Button", nil, frame)
        button:SetHighlightTexture(BAG_HIGHLIGHT, "ADD")
        button:SetPushedTexture(BAG_PUSHED)
        button:SetSize(BAG_ICON, BAG_ICON)
        local column, row = (index - 1) % BAG_COLUMNS, floor((index - 1) / BAG_COLUMNS)
        button:SetPoint("TOPLEFT", column * (BAG_ICON + BAG_GAP), -row * (BAG_ICON + BAG_GAP))
        local slot = button:CreateTexture(nil, "BACKGROUND")
        slot:SetAllPoints()
        if Frames.HasAtlas(SLOT_ATLAS) then
            slot:SetAtlas(SLOT_ATLAS)
        else
            slot:SetTexture(SLOT_FILE)
        end
        local icon = button:CreateTexture(nil, "BORDER")
        icon:SetAllPoints()
        local sample = { icon = icon }
        if item then
            for key, value in pairs(item) do
                sample[key] = value
            end
            sample.link = "item:" .. item.id
            icon:SetTexture(C_Item.GetItemIconByID(item.id))
            -- Asked for now, so its level is there to read; GET_ITEM_INFO_RECEIVED paints again.
            if C_Item.RequestLoadItemDataByID then
                C_Item.RequestLoadItemDataByID(item.id)
            end
            local border = button:CreateTexture(nil, "OVERLAY")
            border:SetAllPoints()
            border:SetTexture(BORDER_FILE)
            local color = ns.Colors.Quality(item.quality)
            border:SetVertexColor(color.r, color.g, color.b)
            if item.count then
                local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
                count:SetPoint("BOTTOMRIGHT", -5, 2)
                count:SetText(tostring(item.count))
            end
        end
        stage.items[index] = sample
        -- The item's own tooltip, which our tooltip modules add to as to any.
        hoverable(stage, button, sample.link and function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(sample.link)
            GameTooltip:Show()
        end)
    end
end

Previews.NewStage("bag", {
    tab = L.BAGS_TITLE,
    width = BAG_COLUMNS * BAG_ICON + (BAG_COLUMNS - 1) * BAG_GAP,
    height = 2 * BAG_ICON + BAG_GAP,
    build = buildBag,
    reset = function() end, -- nothing of Blizzard's changes on a bag's icons
    events = { "GET_ITEM_INFO_RECEIVED" },
})

-- The action bar stage ----------------------------------------------------------------------------
-- Six action buttons, laid out as ActionButtonTemplate lays its own (Blizzard_ActionBar's
-- Mainline ActionButtonTemplate.xml, forever branch, read 2026-12-02): a 45 square icon in the
-- bar's rounded mask, the frame art over it, the cooldown 3 pixels inside the icon, and the key
-- label at the top right. `stage.buttons` lists them, each with what our modules read off a real
-- button (`icon`, `HotKey`, `cooldown`) and `sample`: `key` (the raw key its label stands for,
-- which ActionButtons.LabelKey answers with), and which situation it is in while that one is on
-- (`range`, `mana`, `cooldown` with its seconds), and `lowRank` (a higher rank is known).

local ACTION = 45
local ACTION_GAP = 4
local MASK_ATLAS, MASK = "UI-HUD-ActionBar-IconFrame-Mask", 64
local FRAME_ATLAS = "UI-HUD-ActionBar-IconFrame"
local BACK_ATLAS = "UI-HUD-ActionBar-IconFrame-Background"
local ICONS = "Interface\\Icons\\"

-- The frame art under the mouse and while pressed (ActionButtonTemplate's HighlightTexture and
-- PushedTexture).
local HOVER_ATLAS, DOWN_ATLAS = "UI-HUD-ActionBar-IconFrame-Mouseover", "UI-HUD-ActionBar-IconFrame-Down"

-- `spell` is the spell a button's tooltip is of (SpellName, build 1.60.1.71139, wago.tools).
local Spell = ns.GameData.Spell
local ACTIONS = {
    { key = "1", icon = "Spell_Fire_FlameBolt", spell = Spell(133, "Fireball") },
    { key = "2", icon = "Spell_Frost_FrostBolt02", spell = Spell(116, "Frostbolt"), range = true },
    { key = "SHIFT-3", icon = "Spell_Frost_FrostNova", spell = Spell(122, "Frost Nova"), cooldown = 25 },
    { key = "BUTTON4", icon = "Spell_Nature_Polymorph", spell = Spell(118, "Polymorph"), mana = true },
    { key = "NUMPAD1", icon = "Spell_Fire_Fireball", spell = Spell(2136, "Fire Blast"), lowRank = true },
    { key = "CTRL-F", icon = "Spell_Holy_MagicalSentry", spell = Spell(1459, "Arcane Intellect"),
        cooldown = 90 },
}

-- Blizzard's own colors: the key label's gray, its red out of range (ActionButton_
-- UpdateRangeIndicator), and the icon's blue short of mana (UpdateUsable).
local KEY_GRAY, KEY_RED = { 0.6, 0.6, 0.6 }, { 1, 0.1, 0.1 }
local NO_MANA = { 0.5, 0.5, 1 }

local function buildBar(stage, frame)
    stage.buttons = {}
    for index, sample in ipairs(ACTIONS) do
        local button = CreateFrame("Button", nil, frame)
        button:SetSize(ACTION, ACTION)
        button:SetPoint("TOPLEFT", (index - 1) * (ACTION + ACTION_GAP), 0)
        button.sample = sample
        if Frames.HasAtlas(HOVER_ATLAS) then
            button:SetHighlightAtlas(HOVER_ATLAS)
        end
        if Frames.HasAtlas(DOWN_ATLAS) then
            button:SetPushedAtlas(DOWN_ATLAS)
        end
        hoverable(stage, button, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetSpellByID(sample.spell)
            GameTooltip:Show()
        end)
        if Frames.HasAtlas(BACK_ATLAS) then
            local back = button:CreateTexture(nil, "BACKGROUND", nil, -1)
            back:SetAllPoints()
            back:SetAtlas(BACK_ATLAS)
        end
        local icon = button:CreateTexture(nil, "BACKGROUND")
        icon:SetAllPoints()
        icon:SetTexture(ICONS .. sample.icon)
        button.icon = icon
        if button.CreateMaskTexture and Frames.HasAtlas(MASK_ATLAS) then
            local mask = button:CreateMaskTexture()
            mask:SetAtlas(MASK_ATLAS)
            mask:SetSize(MASK, MASK)
            mask:SetPoint("CENTER", icon)
            icon:AddMaskTexture(mask)
        end
        if Frames.HasAtlas(FRAME_ATLAS) then
            local art = button:CreateTexture(nil, "ARTWORK")
            art:SetAtlas(FRAME_ATLAS)
            art:SetSize(ACTION + 1, ACTION)
            art:SetPoint("TOPLEFT")
        end
        local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
        cooldown:SetPoint("TOPLEFT", icon, "TOPLEFT", 3, -3)
        cooldown:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -3, 3)
        cooldown:SetDrawBling(false)
        cooldown:SetDrawEdge(false)
        cooldown:SetSwipeColor(0, 0, 0, 0.64)
        -- Ours, so it has no script to replace: the sample's cooldown starts over as it ends.
        cooldown:SetScript("OnCooldownDone", function()
            if stage.situation.cooldown then
                cooldown:SetCooldown(GetTime(), sample.cooldown)
            end
        end)
        button.cooldown = cooldown
        -- A click casts nothing, but a spell with a cooldown starts it, once.
        if sample.cooldown then
            button:SetScript("OnClick", function()
                cooldown:SetCooldown(GetTime(), sample.cooldown)
            end)
        end
        -- The key label, above the cooldown and a mark's frame, as Blizzard's text overlay is.
        local overlay = CreateFrame("Frame", nil, button)
        overlay:SetAllPoints()
        overlay:SetFrameLevel(button:GetFrameLevel() + 30)
        local hotkey = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
        hotkey:SetSize(32, 10)
        hotkey:SetJustifyH("RIGHT")
        hotkey:SetPoint("TOPRIGHT", -4, -5)
        button.HotKey = hotkey
        ns.ActionButtons.SampleKey(button, sample.key)
        stage.buttons[index] = button
    end
end

local function resetBar(stage)
    local situation = stage.situation
    for _, button in ipairs(stage.buttons) do
        local sample = button.sample
        local color = situation.mana and sample.mana and NO_MANA
        button.icon:SetVertexColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1)
        local key = situation.range and sample.range and KEY_RED or KEY_GRAY
        -- With 1, as Blizzard's UpdateHotkeys asks for the short text ("s-3"); wowlua-ls expects
        -- a string there.
        button.HotKey:SetText(GetBindingText(sample.key, 1))
        button.HotKey:SetVertexColor(key[1], key[2], key[3])
        local running = situation.cooldown and sample.cooldown and true or false
        if running ~= (button.running or false) then
            button.running = running
            if running then
                button.cooldown:SetCooldown(GetTime(), sample.cooldown)
            else
                button.cooldown:Clear()
            end
        end
    end
end

Previews.NewStage("actionbar", {
    tab = L.CATEGORY_ACTIONBARS,
    width = #ACTIONS * ACTION + (#ACTIONS - 1) * ACTION_GAP,
    height = ACTION,
    situations = {
        { "range", L.PREVIEW_RANGE },
        { "mana", L.PREVIEW_MANA },
        { "cooldown", L.PREVIEW_COOLDOWN },
    },
    build = buildBar,
    reset = resetBar,
})

-- The buff stage --------------------------------------------------------------------------------
-- A row of the player's buffs as Blizzard's buff frame lays them out: growing leftward from the
-- right end, each icon with Blizzard's rounded time left under it ("2 m"), counting down. One
-- runs out soon and starts over, one has hours left, and one is a tracking buff with no end.
-- `stage.buffs` lists the buttons in Blizzard's order, each with what our module reads off a real
-- one (`Duration`, `timeLeft`: nil for no end) and `sample` (`tracking` for the tracking buff);
-- `stage.place(button, slot)` puts one in a slot, the first at the right end.

local BUFF, BUFF_GAP, BUFF_TEXT = 30, 5, 14
local BUFF_EVERY = 0.25 -- seconds between drawing the row again, for the countdown

-- `spell` is the spell a buff's tooltip is of (SpellName, build 1.60.1.71139, wago.tools); `left`
-- the seconds it starts with, and `loop` the seconds after which a short one starts over.
local BUFFS = {
    { icon = "INV_Potion_62", spell = Spell(17626, "Flask of the Titans"), left = 6720 },
    { icon = "Spell_Holy_Renew", spell = Spell(139, "Renew"), left = 12, loop = 15 },
    { icon = "INV_Misc_Flower_02", spell = Spell(2383, "Find Herbs"), tracking = true },
    { icon = "Spell_Nature_Regeneration", spell = Spell(1126, "Mark of the Wild"), left = 1650 },
    { icon = "Spell_Holy_FistOfJustice", spell = Spell(19740, "Blessing of Might"), left = 250 },
}

local function buildBuffs(stage, frame)
    stage.buffs = {}
    stage.buffsSince = GetTime()
    local width = #BUFFS * BUFF + (#BUFFS - 1) * BUFF_GAP
    function stage.place(button, slot)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", width - slot * BUFF - (slot - 1) * BUFF_GAP, 0)
    end
    for index, sample in ipairs(BUFFS) do
        ---@type table
        local button = CreateFrame("Frame", nil, frame)
        button:SetSize(BUFF, BUFF)
        button.sample = sample
        local icon = button:CreateTexture(nil, "BACKGROUND")
        icon:SetAllPoints()
        icon:SetTexture(ICONS .. sample.icon)
        button.Duration = button:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
        button.Duration:SetPoint("TOP", button, "BOTTOM")
        hoverable(stage, button, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            GameTooltip:SetSpellByID(sample.spell)
            GameTooltip:Show()
        end)
        stage.buffs[index] = button
    end
    -- Ours, and only while a page shows the stage.
    local wait = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - elapsed
        if wait <= 0 then
            wait = BUFF_EVERY
            Previews.Paint(stage.name)
        end
    end)
end

-- Each buff in Blizzard's place with Blizzard's text: gold, and white in its last half minute.
local function resetBuffs(stage)
    local elapsed = GetTime() - stage.buffsSince
    local abbreviate = _G.SecondsToTimeAbbrev
    for index, button in ipairs(stage.buffs) do
        local sample = button.sample
        local left
        if sample.loop then
            left = (sample.left - elapsed) % sample.loop
        elseif sample.left then
            left = max(1, sample.left - elapsed % 120)
        end
        button.timeLeft = left
        stage.place(button, index)
        button:SetAlpha(1)
        button:EnableMouse(true)
        local duration = button.Duration
        duration:SetAlpha(1)
        if left and abbreviate then
            duration:SetFormattedText(abbreviate(left))
            local color = left < (_G.BUFF_DURATION_WARNING_TIME or 31) and HIGHLIGHT_FONT_COLOR
                or NORMAL_FONT_COLOR
            duration:SetVertexColor(color.r, color.g, color.b)
        else
            duration:SetText("")
        end
    end
end

Previews.NewStage("buffs", {
    width = #BUFFS * BUFF + (#BUFFS - 1) * BUFF_GAP,
    height = BUFF + BUFF_TEXT,
    build = buildBuffs,
    reset = resetBuffs,
})

-- The nameplate stage -------------------------------------------------------------------------------
-- Six enemy NPCs' plates and three friendly ones (`sample.friendly`: two players, one hurt, and
-- an NPC with a `title`), each shaped as Blizzard's UnitFrame is where Nameplates.Parts and our
-- modules look: `name`, `HealthBarsContainer` with its `healthBar` (on the plate too),
-- `classificationIndicator`, the dragon at the bar's left end of an elite, rare, or boss, and on
-- a friendly one `LevelFrame` with its `LevelText`. `stage.target` is the one targeted: the
-- sample's `target` at first, then whichever the player clicks.
-- `stage.plates` lists them, each with `sample`: `classification` (as UnitClassification gives
-- it), `caster`, `quest` ({ current, needed, kind, percent }, an objective's progress), and
-- `hover` (the one under the mouse while Mouse Over is ticked). `Previews.PlateHovered` says
-- whether a plate is under the mouse: the real mouse, or else that one.

-- Smaller than a real plate, so three fit across the page with room between the bars for what a
-- module puts beside one. A mark a module sizes for a real plate (Quest Nameplates' icon and
-- count) is drawn at `stage.markScale` of that, or it's big beside these bars; wider bars pushed
-- the marks out of the box.
local PLATE_WIDTH, PLATE_HEIGHT, PLATE_COLUMNS = 110, 46, 3
local PLATE_BAR_WIDTH, PLATE_BAR_HEIGHT = 60, 10
-- The whole sample a little bigger than laid out, as far as the page has room: at its own size
-- the name-only friendly plates were hard to read. The marks stay the size they were on the page.
local PLATE_SCALE = 1.05
local PLATE_MARK_SCALE = 0.75 / PLATE_SCALE
local PLATE_BAR = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
local DRAGONS = { elite = "nameplates-icon-elite-gold", worldboss = "nameplates-icon-elite-gold",
    rare = "nameplates-icon-elite-silver" }

local PLATES = {
    { name = L.PREVIEW_PLATE_QUEST, health = 1, quest = { 3, 8, "monster" } },
    { name = L.PREVIEW_PLATE_ENEMY, health = 0.7, hover = true },
    { name = L.PREVIEW_PLATE_CASTER, health = 1, caster = true, quest = { 8, 8, "done" } },
    { name = L.PREVIEW_PLATE_ELITE, health = 0.85, classification = "elite", quest = { 5, 10, "item" } },
    { name = L.PREVIEW_PLATE_RARE, health = 1, classification = "rare", target = true },
    { name = L.PREVIEW_PLATE_BOSS, health = 0.55, classification = "worldboss" },
    { name = L.PREVIEW_PLATE_PLAYER, health = 1, friendly = "player" },
    { name = L.PREVIEW_PLATE_HURT, health = 0.6, friendly = "player" },
    { name = L.PREVIEW_PLATE_NPC, health = 1, friendly = "npc", title = L.TOWNSFOLK_INNKEEPER },
}
-- Blizzard's bar colors: a hostile NPC's red, a friendly player's blue, a friendly NPC's green.
local PLATE_COLORS = { player = { 0, 0, 1 }, npc = { 0, 1, 0 } }

local function buildPlates(stage, frame)
    stage.plates = {}
    stage.markScale = PLATE_MARK_SCALE
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetScale(PLATE_SCALE)
    holder:SetSize(PLATE_COLUMNS * PLATE_WIDTH, 3 * PLATE_HEIGHT)
    holder:SetPoint("TOPLEFT")
    frame = holder
    for index, sample in ipairs(PLATES) do
        local plate = CreateFrame("Frame", nil, frame)
        plate:SetSize(PLATE_WIDTH, PLATE_HEIGHT)
        local column, row = (index - 1) % PLATE_COLUMNS, floor((index - 1) / PLATE_COLUMNS)
        plate:SetPoint("TOPLEFT", column * PLATE_WIDTH, -row * PLATE_HEIGHT)
        plate.sample = sample
        local container = CreateFrame("Frame", nil, plate)
        container:SetSize(PLATE_BAR_WIDTH, PLATE_BAR_HEIGHT)
        local dragon = DRAGONS[sample.classification]
        dragon = dragon and Frames.HasAtlas(dragon) and dragon
        -- A dragon hangs off the bar's left end, so its plate sits right by half of what shows of
        -- it: bar and dragon together are then in the middle of the cell, as the other rows are.
        container:SetPoint("CENTER", dragon and 6 or 0, -7)
        local back = container:CreateTexture(nil, "BACKGROUND")
        back:SetPoint("TOPLEFT", -1, 1)
        back:SetPoint("BOTTOMRIGHT", 1, -1)
        back:SetColorTexture(0, 0, 0, 0.7)
        local bar = CreateFrame("StatusBar", nil, container)
        bar:SetAllPoints()
        bar:SetStatusBarTexture(PLATE_BAR)
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(sample.health)
        container.healthBar = bar
        plate.healthBar = bar
        plate.HealthBarsContainer = container
        local name = plate:CreateFontString(nil, "OVERLAY")
        -- The family Blizzard's plates give a name on Forever (Lib/Nameplates.lua).
        name:SetFontObject(ns.Nameplates.FONTS.OUTLINE)
        name:SetPoint("BOTTOM", container, "TOP", 0, 3)
        name:SetText(sample.name)
        plate.name = name
        if sample.friendly then
            -- The level at the bar's end, which a friendly plate module draws beside the name.
            local level = CreateFrame("Frame", nil, plate)
            level:SetSize(16, PLATE_BAR_HEIGHT)
            level:SetPoint("LEFT", container, "RIGHT", 3, 0)
            level.LevelText = level:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            level.LevelText:SetPoint("LEFT")
            plate.LevelFrame = level
        end
        if dragon then
            local mark = container:CreateTexture(nil, "OVERLAY")
            mark:SetAtlas(dragon)
            mark:SetSize(16, 16)
            mark:SetPoint("RIGHT", container, "LEFT", 3, 0)
            plate.classificationIndicator = mark
        end
        -- The plate under the real mouse is `stage.hovered`, and a click targets one.
        hoverable(stage, plate, nil, true)
        plate:SetScript("OnMouseUp", function(self)
            stage.target = self
            Previews.Paint(stage.name)
        end)
        if sample.target then
            stage.target = plate
        end
        stage.plates[index] = plate
    end
end

-- An enemy NPC's bar in Blizzard's hostile red, and its name white. A friendly one's in its own
-- color with the character's level at its end, and without the label a plate module gave it.
local function resetPlates(stage)
    for _, plate in ipairs(stage.plates) do
        local color = PLATE_COLORS[plate.sample.friendly]
        plate.HealthBarsContainer:SetScale(1)
        if color then
            plate.healthBar:SetStatusBarColor(color[1], color[2], color[3])
            ns.PlateLabel.Clear(plate)
            plate.HealthBarsContainer:SetAlpha(1)
            plate.name:SetAlpha(1)
            plate.LevelFrame:SetAlpha(1)
            plate.LevelFrame.LevelText:SetText(UnitLevel("player"))
        else
            plate.healthBar:SetStatusBarColor(1, 0, 0)
        end
        plate.name:SetTextColor(1, 1, 1)
    end
end

---Whether a sample plate is the one under the mouse: the one the real mouse is over, or with it
---on none of them the sample's own while Mouse Over is ticked.
---@param stage table the nameplate stage
---@param plate table one of `stage.plates`
---@return boolean
function Previews.PlateHovered(stage, plate)
    if stage.hovered then
        return stage.hovered == plate
    end
    return stage.situation.mouseover and plate.sample.hover or false
end

Previews.NewStage("nameplate", {
    tab = L.NAMEPLATES_TITLE,
    tall = true,
    width = ceil(PLATE_COLUMNS * PLATE_WIDTH * PLATE_SCALE),
    height = ceil(3 * PLATE_HEIGHT * PLATE_SCALE),
    situations = {
        { "mouseover", L.PREVIEW_MOUSEOVER },
        { "dungeon", L.PREVIEW_DUNGEON },
    },
    build = buildPlates,
    reset = resetPlates,
})

-- The chat stage ----------------------------------------------------------------------------------
-- A chat window with a few lines from made-up players. `stage.lines` lists them: `text`, the line
-- as the game writes it into a window (its links and color codes in it), which a module rewrites
-- in place with the function that rewrites a real window's lines; `kind` ("notice", "channel",
-- "guild", "party", "system", and "history", an empty line hidden until a module writes into it
-- the line it adds after lines from before); `hidden`, set by a module that takes the line out;
-- and `fontString`, for one that styles the text. `stage.levels` has the speakers' levels by name,
-- which a real line gives through its sender, and `stage.window` is the window, with the
-- `Background` a real one has and a real one's `SetFading` and `GetFading`: while the After a
-- While situation is on and the window fades, its lines are faded out as Blizzard's are once
-- nothing new has come in for a while. The mouse over a link in a line calls `stage.linkEnter(window,
-- link)` and leaving it `stage.linkLeave(window)`, which a module sets as it paints, as a real
-- window's OnHyperlinkEnter and OnHyperlinkLeave.
-- Each line is the client's own format string filled in, so the modules' patterns find it in any
-- language. The lines are laid out once every module has painted (`after`), and the stage is as
-- tall as they are.
--
-- Around the window is what a real one has (FloatingChatFrame.xml, ChatFrameEditBox.xml, and
-- QuickJoinToast.xml on wow-ui-source's `forever` branch, read 2026-12-02):
--   * `stage.tabs`, each { key ("general", "combatlog", "trade"), tab, hidden }: a tab in
--     Blizzard's own tab art with the regions a real one has (`Left`, `ActiveLeft`, `Text`, ...),
--     dimmed as Blizzard dims them while the mouse is away. A module sets `hidden` to take one out.
--   * `window.editBox`, the box chat is typed in, under the window where Blizzard anchors it, with
--     its `focusLeft`, `focusMid`, and `focusRight`, and its other art listed in `art`, a real
--     one's being found by name. A module moves it as it moves a real one; the stage makes room
--     wherever it ends up.
--   * The column of buttons beside it: Blizzard's channel and chat menu buttons, and the social
--     button over them. `stage.ShowButton(key, order, texture)` adds one of ours under Blizzard's,
--     lowest order first, as Chat.AddButton does, and returns it (with `icon`).
--     `stage.socialInColumn` puts the social button there too, `stage.buttonAlpha` is how much of
--     them all shows, `stage.columnShown` whether they're there at all (Blizzard's go with the
--     main window while another tab is in front, the Another Tab in Front situation), and
--     `stage.toggleArt` the texture of a button under the chat menu button.
-- Each of those is put back before the modules paint.

local CHAT_WIDTH = 400
local CHAT_INSET = 8 -- around the window, room for a border around it
local CHAT_PAD, CHAT_LINE_GAP = 6, 1
local CHAT_BACKGROUND = 0.25 -- a chat window's background as it comes (DEFAULT_CHATFRAME_ALPHA)
local CHAT_BUTTON, CHAT_BUTTON_GAP = 32, 2 -- a chat button's size, and the gap between two
local CHAT_COLUMN = CHAT_BUTTON + CHAT_BUTTON_GAP -- the room the column takes beside the window
local CHAT_TABS = CHAT_BUTTON + CHAT_BUTTON_GAP -- over the window: the tabs, and the social button
-- How much of a tab shows: the one in front and the others, with the mouse over the chat and
-- away (CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA and the three beside it, ChatFrameUtil).
local TAB_ALPHA = { [true] = { [true] = 1, [false] = 0.6 }, [false] = { [true] = 0.4, [false] = 0.2 } }
local TAB_ACTIVE = { "ActiveLeft", "ActiveMiddle", "ActiveRight" }
-- An edit box left on screen while nothing is typed, with Chat Style on IM Style
-- (ChatFrameEditBoxMixin:Deactivate).
local CHAT_BOX_DIMMED = 0.35

---The made-up players who speak in sample chat.
---@type { name: string, class: string, level: number }[]
Previews.SPEAKERS = {
    { name = "Testy Moonwhisper", class = "DRUID", level = 60 },
    { name = "Brannoc Stonefist", class = "WARRIOR", level = 24 },
    { name = "Mirelle Dawnbrook", class = "PRIEST", level = 8 },
    { name = "Gorrik Ashpaw", class = "HUNTER", level = 41 },
}
local SPEAKERS = Previews.SPEAKERS

-- A quest a line links, as Questie writes one and as the game does. The name is read from the
-- game, with the English behind it.
local CHAT_QUEST, CHAT_QUEST_NAME, CHAT_QUEST_LEVEL = 304, "A Grim Task", 34
local CHAT_SPELL = ns.GameData.Spell(116, "Frostbolt")

-- One of the client's strings, or `fallback` (its English, build 1.60.1.71139) without it.
local function clientText(name, fallback)
    local text = _G[name]
    return type(text) == "string" and text ~= "" and text or fallback
end

-- A speaker's name link as chat writes it: the name in its class color, and a line ID after it.
local function speakerLink(index, chatType)
    local speaker = SPEAKERS[index]
    local color = ns.Colors.ClassToken(speaker.class)
    local shown = color and ns.Colors.Text(color, speaker.name) or speaker.name
    return "|Hplayer:" .. speaker.name .. ":" .. index .. ":" .. chatType .. "|h[" .. shown .. "]|h"
end

-- The sample lines: { kind, the chat type its color is ChatTypeInfo's for, text }.
local function chatLines()
    local zone = GetRealZoneText and GetRealZoneText()
    local general = clientText("GENERAL", "General")
    if ns.IsText(zone, true) then
        general = general .. " - " .. zone
    end
    local trade = clientText("TRADE", "Trade")
    local said = clientText("CHAT_CHANNEL_GET", "%s: ")
    local log = C_QuestLog
    local quest = log and log.GetTitleForQuestID and log.GetTitleForQuestID(CHAT_QUEST)
    if not ns.IsText(quest, true) then
        quest = CHAT_QUEST_NAME
    end
    local spell = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(CHAT_SPELL)
    if not ns.IsText(spell, true) then
        spell = "Frostbolt"
    end
    local function channel(number, name, speaker, text)
        return "|Hchannel:channel:" .. number .. "|h[" .. number .. ". " .. name .. "]|h "
            .. format(said, speakerLink(speaker, "CHANNEL:" .. number)) .. text
    end
    return {
        { "notice", "CHANNEL_NOTICE", format(clientText("CHAT_YOU_JOINED_NOTICE",
            "Joined Channel: |Hchannel:%d|h[%s]|h"), 1, "1. " .. general) },
        { "channel", "CHANNEL1", channel(1, general, 1, L.CHATLEVELS_TEST_1) },
        { "channel", "CHANNEL2", channel(2, trade, 2, L.CHATLEVELS_TEST_2) },
        { "guild", "GUILD", format(clientText("CHAT_GUILD_GET", "|Hchannel:GUILD|h[Guild]|h %s: "),
            speakerLink(3, "GUILD")) .. L.CHATLEVELS_TEST_3 },
        -- The quest twice: as Questie's plain text, and as the game's own link.
        { "party", "PARTY", format(clientText("CHAT_PARTY_GET", "|Hchannel:PARTY|h[Party]|h %s: "),
            speakerLink(4, "PARTY")) .. format("[[%d] %s (%d)] |cffffff00|Hquest:%d:0|h[%s]|h|r",
            CHAT_QUEST_LEVEL, quest, CHAT_QUEST, CHAT_QUEST, quest) },
        -- Where a line a module adds after the lines from before goes (Chat History's divider).
        { "history", nil, "" },
        { "system", "SYSTEM", format(clientText("ERR_LEARN_SPELL_S", "You have learned a new spell: %s."),
            spell) },
        { "system", "SYSTEM", format(clientText("DUEL_WINNER_KNOCKOUT", "%1$s has defeated %2$s in a duel"),
            SPEAKERS[2].name, SPEAKERS[4].name) },
        { "system", "SYSTEM", format(clientText("ERR_FRIEND_ONLINE_SS", "|Hplayer:%s|h[%s]|h has come online."),
            SPEAKERS[3].name, SPEAKERS[3].name) },
    }
end

-- A chat tab: Blizzard's art alone (ChatTabArtTemplate has no scripts), and the name a real tab
-- has as its button text.
local function newChatTab(window, text)
    local tab = CreateFrame("Button", nil, window,
        Frames.HasTemplate("ChatTabArtTemplate") and "ChatTabArtTemplate" or nil)
    -- Lit under the mouse as a real tab is (ChatTabTemplate's HighlightTexture).
    tab:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight", "ADD")
    local light = tab:GetHighlightTexture()
    if light then
        light:ClearAllPoints()
        light:SetPoint("TOPLEFT", 0, -7)
        light:SetPoint("BOTTOMRIGHT", 0, -7)
    end
    if not tab.Text then
        local name = tab:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        name:SetPoint("CENTER", 0, -5)
        tab.Text = name
    end
    tab.Text:SetText(text)
    tab:SetSize(ceil(tab.Text:GetStringWidth()) + 34, 32)
    return tab
end

-- A button of the column: lit under the mouse and pressed in as a real one, and a click does
-- nothing.
local function newChatButton(window)
    local button = CreateFrame("Button", nil, window)
    button:SetSize(CHAT_BUTTON, CHAT_BUTTON)
    return button
end

-- The art the channel button and ours share (ChatFrameChannelButton, Chat.NewButton).
local function chatButtonArt(button)
    button:SetNormalAtlas("chatframe-button-up")
    if Frames.HasAtlas("chatframe-button-down") then
        button:SetPushedAtlas("chatframe-button-down")
    end
    if Frames.HasAtlas("chatframe-button-highlight") then
        button:SetHighlightAtlas("chatframe-button-highlight", "ADD")
    end
end

-- One of ours, as Chat.NewButton draws it: the chat buttons' art with an icon on it.
local function newOwnButton(window, texture)
    local button = newChatButton(window)
    chatButtonArt(button)
    local icon = button:CreateTexture(nil, "OVERLAY")
    icon:SetTexture(texture)
    icon:SetSize(16, 16)
    icon:SetPoint("CENTER")
    button.icon = icon
    return button
end

-- Blizzard's channel button: the same art, with the icon the real one has now.
local function newChannelButton(window)
    local button = newChatButton(window)
    chatButtonArt(button)
    local real = _G.ChatFrameChannelButton
    local atlas = real and real.Icon and real.Icon.GetAtlas and real.Icon:GetAtlas()
    if not ns.IsText(atlas, true) then
        atlas = "chatframe-button-icon-voicechat"
    end
    if Frames.HasAtlas(atlas) then
        local icon = button:CreateTexture(nil, "OVERLAY")
        icon:SetAtlas(atlas, true)
        icon:SetPoint("CENTER")
    end
    return button
end

-- The box chat is typed in: its three pieces of art, the three that light up with focus (never
-- here), and the chat it's set to before the text.
local function newChatEditBox(window)
    local box = CreateFrame("Frame", nil, window)
    box:SetHeight(32)
    local function piece(side, shown)
        local texture = box:CreateTexture(nil, "BACKGROUND")
        texture:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder" .. side)
        texture:SetShown(shown)
        return texture
    end
    local function place(left, right, mid)
        left:SetSize(32, 32)
        left:SetPoint("LEFT")
        right:SetSize(32, 32)
        right:SetPoint("RIGHT")
        mid:SetHeight(32)
        mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
        mid:SetPoint("TOPRIGHT", right, "TOPLEFT")
        mid:SetHorizTile(true)
    end
    local left, right, mid = piece("-Left2", true), piece("-Right2", true), piece("-Mid2", true)
    place(left, right, mid)
    box.art = { left, mid, right }
    box.focusLeft, box.focusRight = piece("Focus-Left", false), piece("Focus-Right", false)
    box.focusMid = piece("Focus-Mid", false)
    place(box.focusLeft, box.focusRight, box.focusMid)
    local header = box:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
    header:SetPoint("LEFT", 15, 0)
    header:SetText(clientText("CHAT_SAY_SEND", "Say: "))
    local color = ChatTypeInfo and ChatTypeInfo.SAY
    if color then
        header:SetTextColor(color.r, color.g, color.b)
    end
    box.header = header
    return box
end

local function buildChat(stage, frame)
    local window = CreateFrame("Frame", nil, frame)
    -- A place from the start, which the layout moves: what hangs off it is measured from it.
    window:SetPoint("TOPLEFT", frame, "TOPLEFT", CHAT_INSET + CHAT_COLUMN, -(CHAT_INSET + CHAT_TABS))
    window:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -CHAT_INSET, -(CHAT_INSET + CHAT_TABS))
    window:SetHeight(100)
    local background = window:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, CHAT_BACKGROUND)
    window.Background = background
    -- A real window's fading of old lines (ScrollingMessageFrame's), which resetChat turns on.
    function window.SetFading(self, fading)
        self.fading = fading and true or false
    end
    function window.GetFading(self)
        return self.fading
    end
    -- The links in the lines answer the mouse as a real window's do.
    window:EnableMouse(true)
    window:SetHyperlinksEnabled(true)
    window:SetScript("OnHyperlinkEnter", function(self, link)
        if stage.linkEnter then
            stage.linkEnter(self, link)
        end
    end)
    window:SetScript("OnHyperlinkLeave", function(self)
        if stage.linkLeave then
            stage.linkLeave(self)
        elseif GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    stage.window = window
    stage.levels = {}
    for _, speaker in ipairs(SPEAKERS) do
        stage.levels[speaker.name] = speaker.level
    end
    stage.lines = {}
    local colors = ChatTypeInfo
    for index, sample in ipairs(chatLines()) do
        local region = window:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
        region:SetJustifyH("LEFT")
        region:SetWidth(CHAT_WIDTH - 2 * (CHAT_INSET + CHAT_PAD) - CHAT_COLUMN)
        local color = colors and colors[sample[2]]
        if color then
            region:SetTextColor(color.r, color.g, color.b)
        end
        stage.lines[index] = { kind = sample[1], base = sample[3], text = sample[3], fontString = region }
    end

    stage.tabs = {
        { key = "general", tab = newChatTab(window, clientText("GENERAL", "General")) },
        { key = "combatlog", tab = newChatTab(window, clientText("COMBAT_LOG", "Combat Log")) },
        { key = "trade", tab = newChatTab(window, clientText("TRADE", "Trade")) },
    }
    window.editBox = newChatEditBox(window)

    local channel, menu, social = newChannelButton(window), newChatButton(window), newChatButton(window)
    -- Each with the pressed and lit art its real one has (ChatFrameMenuButton, QuickJoinToastButton).
    local glow = "Interface\\Buttons\\UI-Common-MouseHilight"
    menu:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Up")
    menu:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-Chat-Down")
    menu:SetHighlightTexture(glow, "ADD")
    if Frames.HasAtlas("quickjoin-button-friendslist-up") then
        social:SetNormalAtlas("quickjoin-button-friendslist-up")
    end
    if Frames.HasAtlas("quickjoin-button-friendslist-down") then
        social:SetPushedAtlas("quickjoin-button-friendslist-down")
    end
    social:SetHighlightTexture(glow, "ADD")
    local toggle = newChatButton(window)
    toggle:SetHighlightTexture(glow, "ADD")

    -- A click on a tab brings it to the front, as Another Tab in Front does for Trade.
    for _, entry in ipairs(stage.tabs) do
        entry.tab:SetScript("OnClick", function()
            stage.front = entry.key
            stage.chosen.othertab = entry.key ~= "general"
            if stage.apply then
                stage.apply()
            end
            stage.other = stage.situation.othertab
            if stage.sync then
                stage.sync()
            end
            Previews.Paint(stage.name)
        end)
    end
    -- The real mouse over the chat is Mouse Over.
    followMouse(stage, frame)
    stage.column = { channel = channel, menu = menu, social = social, toggle = toggle, own = {} }

    function stage.ShowButton(key, order, texture)
        local own = stage.column.own
        local entry
        for _, known in ipairs(own) do
            if known.key == key then
                entry = known
            end
        end
        if not entry then
            entry = { key = key, button = newOwnButton(window, texture) }
            own[#own + 1] = entry
        end
        entry.order, entry.shown = order, true
        return entry.button
    end
end

-- Every line as the game wrote it, in the chat font at the size the main chat window has.
local function resetChat(stage)
    local file, size, flags = ChatFontNormal:GetFont()
    local main = DEFAULT_CHAT_FRAME
    if main and main.GetFont then
        local _, mainSize = main:GetFont()
        if ns.IsNumber(mainSize) then
            size = mainSize
        end
    end
    for _, line in ipairs(stage.lines) do
        line.text, line.hidden = line.base, line.kind == "history"
        if file and size then
            line.fontString:SetFont(file, size, flags)
        end
    end

    -- Lines fade as a window's do by default, and no module's link tooltips yet.
    stage.window:SetFading(true)
    stage.linkEnter, stage.linkLeave = nil, nil

    -- The tabs as Blizzard dims them, the one in front lit.
    local window, mouse = stage.window, stage.situation.mouseover and true or false
    -- The tab in front: the one clicked, or Trade or General as Another Tab in Front was last set.
    local other = stage.situation.othertab and true or false
    if other ~= (stage.other or false) then
        stage.other, stage.front = other, other and "trade" or "general"
    end
    local front = stage.front or "general"
    for _, entry in ipairs(stage.tabs) do
        local selected = entry.key == front
        entry.hidden = false
        entry.tab:SetAlpha(TAB_ALPHA[mouse][selected])
        for _, key in ipairs(TAB_ACTIVE) do
            if entry.tab[key] then
                entry.tab[key]:SetShown(selected)
            end
        end
    end

    -- The edit box under the window, where FloatingChatFrame.xml anchors it: two under, and as
    -- wide as the window's background and one more to the right. Dimmed as one left on screen is.
    local box = window.editBox
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", window, "BOTTOMLEFT", -3, -2)
    box:SetPoint("TOPRIGHT", window, "BOTTOMRIGHT", 1, -2)
    local style = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("chatStyle")
    box:SetAlpha(style == "im" and CHAT_BOX_DIMMED or 1)

    local column = stage.column
    for _, entry in ipairs(column.own) do
        entry.shown = false
    end
    stage.socialInColumn, stage.buttonAlpha, stage.toggleArt = false, 1, nil
    stage.columnShown = front == "general"
end

-- How far `part`'s edge is past the window's, by the screen: what a module that moved the edit
-- box left. Nil while either has no place yet.
local function chatOverhang(window, part, top)
    local a, b
    if top then
        a, b = part:GetTop(), window:GetTop()
    else
        a, b = window:GetBottom(), part:GetBottom()
    end
    return ns.IsNumber(a) and ns.IsNumber(b) and a - b or nil
end

local function byOrder(a, b)
    return a.order < b.order
end

-- The column of buttons as the modules left it. Returns the window height it needs.
local function layoutChatColumn(stage)
    local window, column = stage.window, stage.column
    local shown, alpha = stage.columnShown, stage.buttonAlpha
    local function draw(button, visible)
        button:SetShown(visible)
        button:SetAlpha(alpha)
    end
    column.channel:ClearAllPoints()
    column.channel:SetPoint("TOPRIGHT", window, "TOPLEFT", -CHAT_BUTTON_GAP, 0)
    draw(column.channel, shown)
    column.menu:ClearAllPoints()
    column.menu:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", -CHAT_BUTTON_GAP, 0)
    draw(column.menu, shown)

    local previous, count = column.channel, 2
    local function under(button)
        button:ClearAllPoints()
        button:SetPoint("TOP", previous, "BOTTOM", 0, -CHAT_BUTTON_GAP)
        previous, count = button, count + 1
    end
    column.social:ClearAllPoints()
    if stage.socialInColumn then
        under(column.social)
        draw(column.social, shown)
    else
        -- Over the column on its own, where it stays whichever tab is in front.
        column.social:SetPoint("BOTTOM", column.channel, "TOP", 0, CHAT_BUTTON_GAP)
        draw(column.social, true)
    end
    table.sort(column.own, byOrder)
    for _, entry in ipairs(column.own) do
        if entry.shown then
            under(entry.button)
        end
        draw(entry.button, entry.shown and shown)
    end

    -- Chat Toggle's, under the chat menu button and never faded with the others.
    local toggle = column.toggle
    toggle:SetShown(stage.toggleArt ~= nil)
    if stage.toggleArt then
        toggle:SetNormalTexture(stage.toggleArt)
        toggle:ClearAllPoints()
        toggle:SetPoint("TOP", column.menu, "BOTTOM", 0, 2)
    end
    return count * CHAT_BUTTON + (count - 1) * CHAT_BUTTON_GAP
end

-- The lines the modules left, top to bottom, with the tabs, buttons, and edit box around them, and
-- the stage as tall as it all is.
local function layoutChat(stage)
    local window = stage.window
    -- After a While, with the window fading: the older lines gone and the newest two on their way
    -- out, as Blizzard fades each line once it has shown for its time (a look-alike of a moment
    -- of that fade: the sample's lines are never old).
    local fading = stage.situation.aged and window:GetFading()
    local left = 0
    for _, line in ipairs(stage.lines) do
        if not line.hidden then
            left = left + 1
        end
    end
    local y = CHAT_PAD
    for _, line in ipairs(stage.lines) do
        local region = line.fontString
        region:SetShown(not line.hidden)
        if not line.hidden then
            region:SetAlpha(fading and (left == 1 and 0.6 or left == 2 and 0.3 or 0) or 1)
            left = left - 1
            region:SetText(line.text)
            region:ClearAllPoints()
            region:SetPoint("TOPLEFT", window, "TOPLEFT", CHAT_PAD, -y)
            y = y + region:GetStringHeight() + CHAT_LINE_GAP
        end
    end

    local x = 2
    for _, entry in ipairs(stage.tabs) do
        local tab = entry.tab
        tab:SetShown(not entry.hidden)
        if not entry.hidden then
            tab:ClearAllPoints()
            tab:SetPoint("BOTTOMLEFT", window, "TOPLEFT", x, 0)
            x = x + tab:GetWidth() + 1
        end
    end

    local tall = max(ceil(y + CHAT_PAD), layoutChatColumn(stage))
    -- Room over and under the window for what hangs there: the tabs and the social button, the
    -- edit box wherever a module left it, and Chat Toggle's button.
    local box = window.editBox
    local over = max(CHAT_TABS, ceil(chatOverhang(window, box, true) or 0))
    local under = max(0, ceil(chatOverhang(window, box, false) or CHAT_BUTTON + CHAT_BUTTON_GAP))
    if stage.toggleArt then
        under = max(under, CHAT_BUTTON)
    end
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", stage.frame, "TOPLEFT", CHAT_INSET + CHAT_COLUMN, -(CHAT_INSET + over))
    window:SetPoint("TOPRIGHT", stage.frame, "TOPRIGHT", -CHAT_INSET, -(CHAT_INSET + over))
    window:SetHeight(tall)
    local height = tall + over + under + 2 * CHAT_INSET
    if stage.resize and height ~= stage.height then
        stage.resize(height)
    end
end

Previews.NewStage("chat", {
    tab = L.CHATWINDOW_TITLE,
    tall = true,
    width = CHAT_WIDTH,
    height = 150,
    situations = {
        { "mouseover", L.PREVIEW_MOUSEOVER },
        { "othertab", L.PREVIEW_OTHER_TAB, false },
        { "aged", L.PREVIEW_AFTER_WHILE, false },
    },
    build = buildChat,
    reset = resetChat,
    after = layoutChat,
    -- A quest's level arriving, for Quest Links' Show Quest Levels.
    events = ns.HasEvent("QUEST_DATA_LOAD_RESULT") and { "QUEST_DATA_LOAD_RESULT" } or nil,
})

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

-- The status bar stage ----------------------------------------------------------------------------
-- Blizzard's experience and reputation bars, one over the other, with a made-up character's
-- numbers (`Previews.STATUS`): rested, with quests in the log, and partway into Honored with a
-- faction. Each is shaped as Blizzard's bar is where our modules reach into it: `StatusBar` (the
-- fill), `OverlayFrame` with Blizzard's `Text`, and `ShouldBarTextBeDisplayed`, true under the
-- mouse, as Blizzard's text shows only there. `bar.dividers` are the lines Solid Bar takes off,
-- and a module gives `bar.tooltip` what its tooltip for the bar is.

local STATUS_WIDTH, STATUS_HEIGHT, STATUS_GAP = 380, 11, 16
local STATUS_DIVIDERS = 19 -- the lines over a bar, as Blizzard's has

---The made-up numbers the status bar stage shows, for the modules that write their own text from
---them. Experience: `current` of `max`, `rested`, the quest XP `ready` to turn in and in `all`
---the log, and the XP per hour (`rate`). Reputation: `value` of `max` into standing `reaction`,
---`total` in all, and what the session `gained` and at what `rate`; `name` once the stage is up.
Previews.STATUS = {
    experience = { current = 41200, max = 98000, rested = 14700, ready = 6500, all = 15900, rate = 24600 },
    -- Honored (5) with Argent Dawn, faction 529 (Faction table, build 1.60.1.71139).
    reputation = { id = 529, reaction = 5, value = 4200, max = 12000, total = 13200, gained = 350,
        rate = 1400 },
}

local function statusAtlas(texture, atlas, r, g, b, a)
    if Frames.HasAtlas(atlas) then
        texture:SetAtlas(atlas)
    else
        texture:SetColorTexture(r, g, b, a or 1)
    end
end

local function statusTooltip(bar)
    if bar.tooltip then
        bar.tooltip(bar)
    end
end

local function newStatusBar(stage, parent, value, top, fillAtlas, r, g, b)
    ---@type table
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(STATUS_WIDTH, STATUS_HEIGHT)
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetPoint("TOPLEFT", -1, 1)
    back:SetPoint("BOTTOMRIGHT", 1, -1)
    back:SetColorTexture(0, 0, 0, 0.7)
    local status = CreateFrame("StatusBar", nil, bar)
    status:SetAllPoints()
    status:SetStatusBarTexture(Frames.HasAtlas(fillAtlas) and fillAtlas
        or "Interface\\TargetingFrame\\UI-StatusBar")
    if not Frames.HasAtlas(fillAtlas) then
        status:SetStatusBarColor(r, g, b)
    end
    status:SetMinMaxValues(0, top)
    status:SetValue(value)
    bar.StatusBar = status
    -- The lines, over the fill and anything a module fills on after it.
    local lines = CreateFrame("Frame", nil, bar)
    lines:SetAllPoints()
    lines:SetFrameLevel(status:GetFrameLevel() + 3)
    bar.dividers = {}
    for index = 1, STATUS_DIVIDERS do
        local line = lines:CreateTexture(nil, "OVERLAY")
        line:SetSize(2, STATUS_HEIGHT)
        line:SetPoint("CENTER", bar, "LEFT", index * STATUS_WIDTH / (STATUS_DIVIDERS + 1), 0)
        line:SetColorTexture(0, 0, 0, 0.55)
        bar.dividers[index] = line
    end
    local overlay = CreateFrame("Frame", nil, bar)
    overlay:SetAllPoints()
    overlay:SetFrameLevel(status:GetFrameLevel() + 4)
    overlay.Text = overlay:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
    overlay.Text:SetPoint("CENTER")
    bar.OverlayFrame = overlay
    function bar:ShouldBarTextBeDisplayed()
        return stage.hovered == self
    end
    hoverable(stage, bar, statusTooltip, true)
    return bar
end

-- The game's bars are wider than the page (571 to our 380), and a module's text can need all of
-- that. So the bars are as wide as the page until a module asks for more (`stage.Widen`), and a
-- wider pair slides slowly from end to end behind the stage's edges, at its real size: shrunk to
-- fit, the text couldn't be read, and broken in two it wasn't the bar's.
local STATUS_PAN = 12 -- seconds from one end to the other and back

-- Makes both bars `width` wide, with their lines and the rested XP to match.
local function sizeStatus(stage, width)
    stage.barWidth = width
    stage.strip:SetWidth(width)
    for _, bar in ipairs({ stage.reputation, stage.experience }) do
        bar:SetWidth(width)
        for index, line in ipairs(bar.dividers) do
            line:SetPoint("CENTER", bar, "LEFT", index * width / (STATUS_DIVIDERS + 1), 0)
        end
    end
    local xp = Previews.STATUS.experience
    stage.rested:SetWidth(width * xp.rested / xp.max)
end

local function buildStatus(stage, frame)
    local xp, rep = Previews.STATUS.experience, Previews.STATUS.reputation
    local reputation = _G.C_Reputation
    local data = reputation and reputation.GetFactionDataByID and reputation.GetFactionDataByID(rep.id)
    rep.name = data and ns.IsText(data.name, true) and data.name or _G.REPUTATION or ""

    -- The bars are on a strip that slides behind the stage's edges while it's wider than them.
    frame:SetClipsChildren(true)
    local strip = CreateFrame("Frame", nil, frame)
    strip:SetSize(STATUS_WIDTH, STATUS_HEIGHT * 2 + STATUS_GAP + 4)
    strip:SetPoint("TOPLEFT")
    stage.strip = strip
    stage.reputation = newStatusBar(stage, strip, rep.value, rep.max,
        "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Green", 0.1, 0.7, 0.1)
    stage.reputation:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, -2)
    stage.experience = newStatusBar(stage, strip, xp.current, xp.max,
        "UI-HUD-ExperienceBar-Fill-Rested", 0, 0.39, 0.88)
    stage.experience:SetPoint("TOPLEFT", stage.reputation, "BOTTOMLEFT", 0, -STATUS_GAP)
    -- Rested XP ahead of the fill, as Blizzard's bar shows it (ExhaustionLevelFillBar).
    local status = stage.experience.StatusBar
    local rested = status:CreateTexture(nil, "ARTWORK")
    statusAtlas(rested, "UI-HUD-ExperienceBar-Fill-Rested", 0, 0.39, 0.88)
    rested:SetAlpha(0.45)
    rested:SetPoint("TOPLEFT", status:GetStatusBarTexture(), "TOPRIGHT")
    rested:SetPoint("BOTTOMLEFT", status:GetStatusBarTexture(), "BOTTOMRIGHT")
    stage.rested = rested
    sizeStatus(stage, STATUS_WIDTH)

    ---Makes the bars at least `width` wide for this painting, for text that needs it. Returns
    ---whether they grew, for a module to draw again what it sized to the bar.
    ---@param width number
    ---@return boolean
    function stage.Widen(width)
        if ns.IsNumber(width) and width > stage.barWidth then
            sizeStatus(stage, ceil(width))
            return true
        end
        return false
    end

    -- Slides a wider strip from end to end, easing at each, and holds still under the mouse.
    local at = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        local over = stage.barWidth - STATUS_WIDTH
        local x = 0
        if over > 0 then
            if not stage.hovered then
                at = at + elapsed
            end
            x = over * (0.5 - 0.5 * math.cos(at / STATUS_PAN * 2 * math.pi))
        end
        strip:SetPoint("TOPLEFT", frame, "TOPLEFT", -x, 0)
    end)
end

-- Each bar as Blizzard draws it: its lines on, and its own text only under the mouse.
local function resetStatus(stage)
    sizeStatus(stage, STATUS_WIDTH)
    local xp, rep = Previews.STATUS.experience, Previews.STATUS.reputation
    local progress = _G.REPUTATION_PROGRESS_FORMAT or "%s / %s"
    stage.experience.OverlayFrame.Text:SetFormattedText(_G.XP_STATUS_BAR_TEXT or "XP: %d/%d",
        xp.current, xp.max)
    stage.reputation.OverlayFrame.Text:SetText(rep.name .. " " .. progress:format(rep.value, rep.max))
    for _, bar in ipairs({ stage.experience, stage.reputation }) do
        bar.tooltip = nil
        bar.OverlayFrame:Show()
        bar.OverlayFrame.Text:SetShown(stage.hovered == bar)
        for _, line in ipairs(bar.dividers) do
            line:SetAlpha(1)
        end
    end
end

Previews.NewStage("statusbar", {
    width = STATUS_WIDTH,
    height = STATUS_HEIGHT * 2 + STATUS_GAP + 4,
    build = buildStatus,
    reset = resetStatus,
})

-- The unit frames stage ---------------------------------------------------------------------------
-- Blizzard's player and target frames and two party members, at the sizes and places of
-- Blizzard_UnitFrame's Mainline/PlayerFrame.xml, TargetFrame.xml, and PartyFrameTemplates.xml with
-- Camelot's PlayerFrame.lua and TargetFrame.lua over them (wow-ui-source's `forever` branch, read
-- 2026-12-02), and with the parts our modules reach into under the names the real frames have:
--   * `stage.player`: `PlayerFrameContainer` (`PlayerPortrait`, `FrameTexture`) and
--     `PlayerFrameContent.PlayerFrameContentMain` (`LevelBackgroundCircle`, `LevelText`, which
--     the real frame has as the global PlayerLevelText, `HealthBarsContainer`, and
--     `ManaBarArea.ManaBar`).
--   * `stage.target`: `TargetFrameContainer` (`Portrait`, `FrameTexture`) and
--     `TargetFrameContent.TargetFrameContentMain` (`ReputationColor`, `Name`,
--     `LevelBackgroundCircle`, `LevelText`, `HealthBarsContainer`, `ManaBar`).
--   * `stage.party`, two members: `Portrait`, `Texture`, `Name`, `HealthBarContainer` and
--     `ManaBar`, each with `CenterText`, `LeftText`, and `RightText`.
-- Each also has what UnitFrame_Initialize gives a real one (`name`, `healthbar`, with the bar's
-- `unitFrame`), a `unit` that is nobody's, and `sample`: `part` (the frame it stands for:
-- "player", "target", "party"), `name`, `level`, and `class`, or for an NPC `reaction` ("hostile",
-- or none for a friendly one). `stage.frames` lists all four. The player is the character, and a
-- druid is in Cat Form, with `mana` and `manaMax` to show; the others are made up, the target
-- whichever the one situation picks: a player, an enemy, or a friendly NPC.
-- The bars' text follows the game's Status Text settings as Blizzard's does: always with it on,
-- else under the mouse (`stage.TextShown(frame)`).

local UNIT_SCALE = 0.85 -- of Blizzard's own size, so the player and target fit side by side
local UNIT_WIDTH, UNIT_HEIGHT = 232, 100 -- PlayerFrame's and TargetFrame's
local PARTY_WIDTH, PARTY_HEIGHT, PARTY_GAP = 120, 53, 12 -- a PartyMemberFrameTemplate's
local UNIT_ROW = 92 -- how far down the party members start: under the big frames' art
local UNIT_FILL = "Interface\\TargetingFrame\\UI-StatusBar" -- a bar's fill without its atlas
local UNIT_ART = "UI-HUD-UnitFrame-"
local UNIT_CIRCLE = "UI-HUD-UnitFrame-SmallCircle"
-- A power's fill art by name, and Blizzard's color for it (PowerBarColor) without the art.
local POWER = {
    MANA = { "Mana", 0, 0, 1 },
    RAGE = { "Rage", 1, 0, 0 },
    ENERGY = { "Energy", 1, 1, 0 },
}
-- The power a class's bar shows; a druid's as in Cat Form. Mana for the rest.
local CLASS_POWER = { WARRIOR = "RAGE", ROGUE = "ENERGY", DRUID = "ENERGY" }
-- UnitSelectionColor's, for the strip behind the target's name.
local SELECTION = { player = { 0, 0, 1 }, hostile = { 1, 0, 0 }, friendly = { 0, 1, 0 } }

-- Forever draws its unit frames from its own sheet, through the `-c60` atlases
-- (docs/forever-api.md, "Unit frames"); Mainline's are behind in case a patch drops one.
local function unitAtlas(name)
    return Frames.FirstAtlas((UNIT_ART .. name):lower() .. "-c60", UNIT_ART .. name)
end

local function unitArt(texture, name)
    local atlas = unitAtlas(name)
    if atlas then
        texture:SetAtlas(atlas, true)
    end
end

-- A bar with Blizzard's fill, or a plain one in its color on a client without the art.
local function newUnitBar(parent, width, height, art, r, g, b)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(width, height)
    local atlas = unitAtlas(art)
    bar:SetStatusBarTexture(atlas or UNIT_FILL)
    if not atlas then
        bar:SetStatusBarColor(r, g, b)
    end
    bar:SetMinMaxValues(0, 1)
    return bar
end

local function newPowerBar(parent, width, height, art, power)
    local info = POWER[power] or POWER.MANA
    return newUnitBar(parent, width, height, art .. "-Bar-" .. info[1], info[2], info[3], info[4])
end

-- Blizzard's mask over a bar's fill, which rounds its ends into the frame art.
local function maskUnitBar(bar, owner, art, anchor, x, y, width, height)
    local atlas = unitAtlas(art)
    if not atlas then
        return
    end
    local mask = owner:CreateMaskTexture()
    mask:SetAtlas(atlas, true)
    if width then
        mask:SetWidth(width)
    end
    if height then
        mask:SetHeight(height)
    end
    mask:SetPoint("TOPLEFT", anchor, "TOPLEFT", x, y)
    bar:GetStatusBarTexture():AddMaskTexture(mask)
end

-- A bar's three texts, named on `holder` as Blizzard's are (a health bar's container, a mana bar
-- itself) and placed on it, but made on the frame's overlay so they draw over the fill
-- (Blizzard's bars are at their parent's frame level, which gives the same), and listed for the
-- stage to write.
local function unitTexts(frame, bar, holder, keys, value, top, leftX, rightX, centerX)
    local texts = {}
    for index, point in ipairs({ "CENTER", "LEFT", "RIGHT" }) do
        local text = frame.overlay:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
        text:SetPoint(point, holder, point, index == 1 and (centerX or 0) or index == 2 and leftX or rightX, 0)
        holder[keys[index]] = text
        texts[index] = text
    end
    frame.bars[#frame.bars + 1] = { bar = bar, texts = texts, value = value, max = top }
    bar:SetValue(value / top)
end

local function newUnitPortrait(owner, size, point, x, y)
    local portrait = owner:CreateTexture(nil, "BACKGROUND", nil, 1)
    portrait:SetSize(size, size)
    portrait:SetPoint(point, x, y)
    local mask = owner:CreateMaskTexture()
    if Frames.HasAtlas("CircleMask") then
        mask:SetAtlas("CircleMask")
    else
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    end
    mask:SetAllPoints(portrait)
    portrait:AddMaskTexture(mask)
    return portrait
end

-- The character's own portrait, a made-up player's class icon, or the silhouette for an NPC.
local function setUnitPortrait(texture, sample)
    local icon = sample.class and "classicon-" .. sample.class:lower()
    texture:SetTexCoord(0, 1, 0, 1)
    if sample.unit then
        _G.SetPortraitTexture(texture, sample.unit)
    elseif icon and Frames.HasAtlas(icon) then
        texture:SetAtlas(icon)
    else
        texture:SetTexture("Interface\\CharacterFrame\\TempPortrait")
    end
end

local function newUnitFrame(stage, parent, width, height, sample)
    ---@type table
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(width, height)
    frame.sample, frame.unit, frame.bars = sample, "none", {}
    frame.overlay = CreateFrame("Frame", nil, frame)
    frame.overlay:SetAllPoints()
    frame.overlay:SetFrameLevel(frame:GetFrameLevel() + 6)
    -- The mouse over a frame shows its bars' text, as on Blizzard's.
    hoverable(stage, frame, nil, true)
    return frame
end

-- The two frames a big unit frame is made of: its art, and over it its content.
local function unitLayers(frame)
    local level = frame:GetFrameLevel()
    local container = CreateFrame("Frame", nil, frame)
    container:SetAllPoints()
    container:SetFrameLevel(level + 1)
    local content = CreateFrame("Frame", nil, frame)
    content:SetAllPoints()
    content:SetFrameLevel(level + 2)
    local main = CreateFrame("Frame", nil, content)
    main:SetAllPoints()
    main:SetFrameLevel(level + 3)
    return container, content, main
end

-- The level in its circle, as Camelot's PlayerFrame_OnLoad and TargetFrameMixin:OnLoad place it.
local function unitLevel(main, point, x, y)
    local circle = main:CreateTexture(nil, "OVERLAY", nil, 3)
    if Frames.HasAtlas(UNIT_CIRCLE) then
        circle:SetAtlas(UNIT_CIRCLE, true)
    else
        circle:SetSize(39, 39)
    end
    circle:SetPoint(point, x, y)
    main.LevelBackgroundCircle = circle
    local text = main:CreateFontString(nil, "OVERLAY",
        _G.WhiteLargeNumberFont and "WhiteLargeNumberFont" or "GameFontNormalSmall")
    text:SetDrawLayer("OVERLAY", 4)
    text:SetPoint("CENTER", circle, "CENTER", 0, -0.5)
    main.LevelText = text
end

local function buildPlayerFrame(stage, parent, sample)
    local frame = newUnitFrame(stage, parent, UNIT_WIDTH, UNIT_HEIGHT, sample)
    local container, content, main = unitLayers(frame)
    frame.PlayerFrameContainer, frame.PlayerFrameContent = container, content
    content.PlayerFrameContentMain = main
    container.PlayerPortrait = newUnitPortrait(container, 60, "TOPLEFT", 24, -19)
    container.FrameTexture = container:CreateTexture(nil, "BACKGROUND", nil, 2)
    container.FrameTexture:SetPoint("CENTER")
    unitArt(container.FrameTexture, "Player-PortraitOn")

    frame.name = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.name:SetSize(116, 12)
    frame.name:SetJustifyH("CENTER")
    frame.name:SetPoint("CENTER", main, "TOPLEFT", 149, -37)
    unitLevel(main, "BOTTOMLEFT", 13, 7)

    -- Camelot's PlayerFrame_UpdateHealthBarVisuals and PlayerFrame_UpdateManaBarVisuals.
    ---@type table
    local health = CreateFrame("Frame", nil, main)
    health:SetSize(124, 15)
    health:SetPoint("TOPLEFT", 87, -46)
    local bar = newUnitBar(health, 124, 20, "Player-PortraitOn-Bar-Health", 0, 1, 0)
    bar:SetPoint("TOPLEFT", health, "TOPLEFT", 0, 3)
    maskUnitBar(bar, health, "Player-PortraitOn-Bar-Health-Mask", bar, -2, 6, nil, 32)
    health.HealthBar, main.HealthBarsContainer = bar, health
    frame.healthbar, bar.unitFrame, bar.unit = bar, frame, frame.unit
    unitTexts(frame, bar, health,{ "HealthBarText", "LeftText", "RightText" },
        sample.health, sample.healthMax, 2, -2)
    ---@type table
    local mana = newPowerBar(main, 124, 10, "Player-PortraitOn", sample.power)
    mana:SetPoint("TOPLEFT", 87, -61)
    maskUnitBar(mana, mana, "Player-PortraitOn-Bar-Mana-Mask", mana, -2, 2, 128)
    main.ManaBarArea = { ManaBar = mana }
    unitTexts(frame, mana, mana, { "ManaBarText", "LeftText", "RightText" },
        sample.powerValue, sample.powerMax, 2, -2)
    return frame
end

local function buildTargetFrame(stage, parent, sample)
    local frame = newUnitFrame(stage, parent, UNIT_WIDTH, UNIT_HEIGHT, sample)
    local container, content, main = unitLayers(frame)
    frame.TargetFrameContainer, frame.TargetFrameContent = container, content
    content.TargetFrameContentMain, content.TargetFrameContentContextual = main, {}
    container.Portrait = newUnitPortrait(container, 58, "TOPRIGHT", -26, -19)
    container.FrameTexture = container:CreateTexture(nil, "BACKGROUND", nil, 2)
    container.FrameTexture:SetPoint("CENTER")
    unitArt(container.FrameTexture, "Target-PortraitOn")

    -- The strip behind the name, and the name on it, where Camelot's OnLoad moves them.
    local strip = main:CreateTexture(nil, "BACKGROUND")
    strip:SetPoint("TOPRIGHT", main, "TOPRIGHT", -82, -26)
    unitArt(strip, "Target-PortraitOn-Type")
    main.ReputationColor = strip
    main.Name = main:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    main.Name:SetSize(117, 12)
    main.Name:SetJustifyH("CENTER")
    main.Name:SetPoint("TOPLEFT", strip, "TOPRIGHT", -126, -4)
    frame.name = main.Name
    unitLevel(main, "BOTTOMRIGHT", -13, 7)

    -- Camelot's TargetFrameMixin:UpdateHealthBarVisuals and OnLoad.
    ---@type table
    local health = CreateFrame("Frame", nil, main)
    health:SetSize(126, 15)
    health:SetPoint("BOTTOMRIGHT", container, "LEFT", 147, -9)
    local bar = newUnitBar(health, 126, 20, "Target-PortraitOn-Bar-Health", 0, 1, 0)
    bar:SetPoint("TOPLEFT", health, "TOPLEFT", 0, 3)
    maskUnitBar(bar, health, "Target-PortraitOn-Bar-Health-Mask", health, -1, 9)
    health.HealthBar, main.HealthBarsContainer = bar, health
    frame.healthbar, bar.unitFrame, bar.unit = bar, frame, frame.unit
    unitTexts(frame, bar, health,{ "HealthBarText", "LeftText", "RightText" },
        sample.health, sample.healthMax, 2, -3)
    ---@type table
    local mana = newPowerBar(main, 134, 10, "Target-PortraitOn", "MANA")
    mana:SetPoint("TOPRIGHT", health, "BOTTOMRIGHT", 4, -1)
    maskUnitBar(mana, mana, "Target-PortraitOn-Bar-Mana-Mask", mana, -61, 3)
    main.ManaBar = mana
    unitTexts(frame, mana, mana, { "ManaBarText", "LeftText", "RightText" },
        sample.powerValue, sample.powerMax, 6, -7)
    return frame
end

-- PartyMemberFrameMixin.ArtLayoutInfo.Player's numbers.
local function buildPartyFrame(stage, parent, sample)
    local frame = newUnitFrame(stage, parent, PARTY_WIDTH, PARTY_HEIGHT, sample)
    frame.Portrait = newUnitPortrait(frame, 37, "TOPLEFT", 7, -6)
    frame.Texture = frame:CreateTexture(nil, "ARTWORK")
    frame.Texture:SetPoint("TOPLEFT", 1, -2)
    unitArt(frame.Texture, "Party-PortraitOn")
    frame.Name = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.Name:SetSize(57, 12)
    frame.Name:SetJustifyH("LEFT")
    frame.Name:SetPoint("TOPLEFT", 46, -6)
    frame.name = frame.Name

    ---@type table
    local health = CreateFrame("Frame", nil, frame)
    health:SetSize(70, 10)
    health:SetPoint("TOPLEFT", 45, -19)
    local bar = newUnitBar(health, 70, 10, "Party-PortraitOn-Bar-Health", 0, 1, 0)
    bar:SetPoint("TOPLEFT")
    maskUnitBar(bar, health, "Party-PortraitOn-Bar-Health-Mask", health, -29, 3)
    health.HealthBar, frame.HealthBarContainer = bar, health
    frame.healthbar, bar.unitFrame, bar.unit = bar, frame, frame.unit
    unitTexts(frame, bar, health,{ "CenterText", "LeftText", "RightText" },
        sample.health, sample.healthMax, 0, 0)
    ---@type table
    local mana = newPowerBar(frame, 74, 7, "Party-PortraitOn", sample.power)
    mana:SetPoint("TOPLEFT", 41, -30)
    maskUnitBar(mana, mana, "Party-PortraitOn-Bar-Mana-Mask", frame, 14, -26)
    frame.ManaBar = mana
    unitTexts(frame, mana, mana, { "CenterText", "LeftText", "RightText" },
        sample.powerValue, sample.powerMax, 4, 0, 2)
    return frame
end

-- The character as the player frame shows it, with made-up health and power.
local function playerSample()
    local name = _G.UnitName("player")
    local _, class = _G.UnitClass("player")
    local level = UnitLevel("player")
    class = ns.IsText(class, true) and class or "WARRIOR"
    local power = CLASS_POWER[class] or "MANA"
    return {
        part = "player", unit = "player", class = class,
        name = ns.IsText(name, true) and name or L.PREVIEW_PLATE_PLAYER,
        level = ns.IsNumber(level) and level or 60,
        health = 2840, healthMax = 3420,
        power = power,
        powerValue = power == "MANA" and 2140 or 85,
        powerMax = power == "MANA" and 3560 or 100,
        mana = 2140, manaMax = 3560,
    }
end

local function speakerSample(index, part, health, power)
    local speaker = SPEAKERS[index]
    power = power or CLASS_POWER[speaker.class] or "MANA"
    return {
        part = part, class = speaker.class, name = speaker.name, level = speaker.level,
        health = health, healthMax = 3100,
        power = power,
        powerValue = power == "MANA" and 1890 or 40,
        powerMax = power == "MANA" and 2700 or 100,
    }
end

local function buildUnits(stage, frame)
    ---@type table
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetScale(UNIT_SCALE)
    holder:SetSize(UNIT_WIDTH * 2, UNIT_ROW + PARTY_HEIGHT)
    holder:SetPoint("TOP")
    local level = ns.IsNumber(UnitLevel("player")) and UnitLevel("player") or 60
    -- The targets the one situation picks from: a druid out of form, and two NPCs with mana.
    stage.targets = {
        player = speakerSample(1, "target", 3100, "MANA"),
        enemy = { part = "target", reaction = "hostile", name = L.PREVIEW_PLATE_ENEMY, level = level,
            health = 1650, healthMax = 2300, powerValue = 900, powerMax = 1200 },
        friendly = { part = "target", name = L.PREVIEW_PLATE_NPC, level = level,
            health = 2300, healthMax = 2300, powerValue = 1200, powerMax = 1200 },
    }
    stage.player = buildPlayerFrame(stage, holder, playerSample())
    stage.player:SetPoint("TOPLEFT")
    stage.target = buildTargetFrame(stage, holder, stage.targets.player)
    stage.target:SetPoint("TOPRIGHT")
    stage.party = {
        buildPartyFrame(stage, holder, speakerSample(2, "party", 2480)),
        buildPartyFrame(stage, holder, speakerSample(4, "party", 1350)),
    }
    stage.party[1]:SetPoint("TOPRIGHT", holder, "TOP", -PARTY_GAP / 2, -UNIT_ROW)
    stage.party[2]:SetPoint("TOPLEFT", holder, "TOP", PARTY_GAP / 2, -UNIT_ROW)
    stage.frames = { stage.player, stage.target, stage.party[1], stage.party[2] }
    ---Whether a sample frame's bars show their text now, as Blizzard's Status Text decides.
    ---@param unitFrame table one of `stage.frames`
    ---@return boolean
    function stage.TextShown(unitFrame)
        return stage.hovered == unitFrame or C_CVar.GetCVar("statusText") == "1"
    end
end

local function unitPortraitOf(frame)
    return frame.Portrait or (frame.PlayerFrameContainer and frame.PlayerFrameContainer.PlayerPortrait)
        or frame.TargetFrameContainer.Portrait
end

-- A frame's level text and its circle, or nil for a party member, which has none.
local function unitLevelOf(frame)
    local content = frame.PlayerFrameContent or frame.TargetFrameContent
    local main = content and (content.PlayerFrameContentMain or content.TargetFrameContentMain)
    if main then
        return main.LevelText, main.LevelBackgroundCircle
    end
end

-- Each frame as Blizzard draws it: who it is, the level (the player's white, an enemy's yellow as
-- one of your level is, anyone else's gold), the strip behind the target's name in its
-- selection color, and the bars' text by the game's Status Text settings.
local function resetUnits(stage)
    local target = stage.targets[stage.situation.target] or stage.targets.player
    stage.target.sample = target
    for index, bar in ipairs(stage.target.bars) do
        bar.value = index == 1 and target.health or target.powerValue
        bar.max = index == 1 and target.healthMax or target.powerMax
        bar.bar:SetValue(bar.value / bar.max)
    end
    -- The player hurt and short of mana, or with both full (`stage.full`, for a module that
    -- draws by it).
    stage.full = stage.situation.full and true or false
    for _, bar in ipairs(stage.player.bars) do
        bar.base = bar.base or bar.value
        bar.value = stage.full and bar.max or bar.base
        bar.bar:SetValue(bar.value / bar.max)
    end
    for _, frame in ipairs(stage.frames) do
        frame:SetAlpha(1)
    end
    local selection = SELECTION[target.class and "player" or target.reaction or "friendly"]
    stage.target.TargetFrameContent.TargetFrameContentMain.ReputationColor:SetVertexColor(
        selection[1], selection[2], selection[3])

    local mode = C_CVar.GetCVar("statusTextDisplay")
    for _, frame in ipairs(stage.frames) do
        local sample = frame.sample
        frame.name:SetText(sample.name)
        setUnitPortrait(unitPortraitOf(frame), sample)
        local level, circle = unitLevelOf(frame)
        if level then
            level:SetText(sample.level)
            if sample.part == "player" then
                level:SetVertexColor(1, 1, 1)
            elseif sample.reaction == "hostile" then
                level:SetVertexColor(1, 1, 0)
            else
                level:SetVertexColor(NORMAL_FONT_COLOR:GetRGB())
            end
            level:SetAlpha(1)
            circle:SetAlpha(1)
        end
        local shown = stage.TextShown(frame)
        for _, bar in ipairs(frame.bars) do
            local middle, left, right = "", "", ""
            if shown then
                middle, left, right = ns.Text.StatusText(bar.value, bar.max, mode)
            end
            bar.texts[1]:SetText(middle)
            bar.texts[2]:SetText(left)
            bar.texts[3]:SetText(right)
        end
    end
end

local function unitTargets()
    return {
        { "player", L.PREVIEW_PLATE_PLAYER },
        { "enemy", L.PREVIEW_PLATE_ENEMY },
        { "friendly", L.PREVIEW_PLATE_NPC },
    }
end

Previews.NewStage("unitframes", {
    tab = L.UNITFRAMES_TITLE,
    tall = true,
    width = ceil(UNIT_WIDTH * 2 * UNIT_SCALE),
    height = ceil((UNIT_ROW + PARTY_HEIGHT) * UNIT_SCALE),
    situations = {
        { "target", choices = unitTargets, default = "player", width = 160 },
        { "combat", L.PREVIEW_COMBAT, false },
        { "full", L.PREVIEW_FULL },
    },
    build = buildUnits,
    reset = resetUnits,
    events = { "CVAR_UPDATE" }, -- Status Text turned on or off
})

-- The quest tracker stage -------------------------------------------------------------------------
-- The objective tracker's Quests section with four tracked quests of two zones, shaped as
-- Blizzard's own section is where our modules read it (Blizzard_ObjectiveTrackerModule.lua and
-- Blizzard_ObjectiveTrackerBlock.lua on the `forever` branch), so their code runs on it as it is:
-- `stage.section` has `Header` (with `Text` and `MinimizeButton`), `ContentsFrame`, `firstBlock`,
-- and the numbers its layout goes by (`contentsHeight`, `availableHeight`, `fromHeaderOffsetY`,
-- `fromBlockOffsetY`, `blockOffsetX`); a block has `id`, `HeaderText`, `usedLines` (each `Text`
-- and `objectiveKey`), and `nextBlock`. `stage.blocks` lists them as they were tracked, each with
-- `sample`: `level`, `zone`, `complete`, and `objectives` as C_QuestLog.GetQuestObjectives gives
-- them. `stage.headers` is each quest's zone by ID and `stage.zoneOrder` the zones' order, as
-- Quests.LogHeaders gives the quest log's, and `stage.here` the zone the character is in.
-- `stage.Arrange(blocks)` lays the given blocks out in that order, as the section's own layout
-- anchors them, for a module that sorts or leaves some out. In Combat is the one situation.
-- One quest's ID is past original Classic's last, for Quest Names' Forever icon. The quests have
-- no map buttons.

local TRACKER_WIDTH = 248 -- near the tracker's own, less the room its map buttons take
local TRACKER_INSET = 36 -- around the section: a box's padding and border reach past it
local TRACKER_HEADER, TRACKER_LINE_GAP, TRACKER_DASH = 25, 2, 12
local TRACKER_HEADER_ATLAS = "ui-questtracker-secondary-objective-header"
local TRACKER_COLLAPSE_ATLAS = "ui-questtrackerbutton-secondary-collapse"
-- OBJECTIVE_TRACKER_COLOR's Header, Normal, and Complete.
local TRACKER_TITLE, TRACKER_TEXT, TRACKER_DONE = { 0.75, 0.61, 0 }, { 0.8, 0.8, 0.8 }, { 0.6, 0.6, 0.6 }

-- The quests as tracked: a title, the zone it's in (1 or 2), its level against the character's,
-- and its objectives, { text, have, need } each. One without is ready to turn in.
local TRACKER_QUESTS = {
    { id = -1, title = L.PREVIEW_QUEST_1, zone = 1, level = 0, objectives = {
        { L.PREVIEW_QUEST_1_A, 3, 8 }, { L.PREVIEW_QUEST_1_B, 6, 6 } } },
    { id = 100000001, title = L.PREVIEW_QUEST_2, zone = 2, level = 3, objectives = {
        { L.PREVIEW_QUEST_2_A, 1, 5 } } },
    { id = -2, title = L.PREVIEW_QUEST_3, zone = 1, level = -4 },
    { id = -3, title = L.PREVIEW_QUEST_4, zone = 2, level = -1, objectives = {
        { L.PREVIEW_QUEST_4_A, 7, 10 } } },
}
local TRACKER_ZONES = {
    { map = ns.GameData.Map(1429, "Elwynn Forest"), name = "Elwynn Forest" },
    { map = ns.GameData.Map(1436, "Westfall"), name = "Westfall" },
}

-- One of the tracker's font objects, or the font it's made from on a client without it.
local function trackerFont(name)
    return _G[name] or _G.GameFontNormal
end

local function trackerText(parent, font)
    local text = parent:CreateFontString(nil, "ARTWORK")
    text:SetFontObject(trackerFont(font))
    text:SetJustifyH("LEFT")
    text.font = font
    return text
end

-- A quest under the mouse has its title and objectives brighter, by as much as the tracker's
-- highlight colors are over its plain ones (OBJECTIVE_TRACKER_COLOR's HeaderHighlight over
-- Header, a third more), whatever color a module gave them. `block.lit` keeps the colors to put
-- back; a paint forgets it, having put every color back itself.
local TRACKER_LIFT = 4 / 3

local function lightBlock(block, on)
    if on == (block.lit ~= nil) then
        return
    end
    if not on then
        for text, color in pairs(block.lit) do
            text:SetTextColor(color[1], color[2], color[3])
        end
        block.lit = nil
        return
    end
    block.lit = {}
    local function lift(text)
        local r, g, b = text:GetTextColor()
        block.lit[text] = { r, g, b }
        text:SetTextColor(min(1, r * TRACKER_LIFT), min(1, g * TRACKER_LIFT), min(1, b * TRACKER_LIFT))
    end
    lift(block.HeaderText)
    for _, line in ipairs(block.usedLines) do
        lift(line.Text)
        if line.Dash then
            lift(line.Dash)
        end
    end
end

local function buildTracker(stage, frame)
    local section = CreateFrame("Frame", nil, frame)
    section:SetPoint("TOP", 0, -TRACKER_INSET)
    section:SetWidth(TRACKER_WIDTH)
    section.fromHeaderOffsetY, section.fromBlockOffsetY, section.blockOffsetX = -10, -10, 20
    section.bottomSpacing, section.availableHeight = 0, 10000
    local header = CreateFrame("Frame", nil, section)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(TRACKER_HEADER)
    if Frames.HasAtlas(TRACKER_HEADER_ATLAS) then
        local art = header:CreateTexture(nil, "BACKGROUND")
        art:SetAtlas(TRACKER_HEADER_ATLAS)
        art:SetPoint("TOPLEFT", -6, 4)
        art:SetPoint("BOTTOMRIGHT", 6, -8)
    end
    header.Text = trackerText(header, "ObjectiveTrackerHeaderFont")
    header.Text:SetPoint("LEFT", 7, 0)
    local quests = _G.TRACKER_HEADER_QUESTS
    header.Text:SetText(ns.IsText(quests, true) and quests or "Quests")
    local minimize = CreateFrame("Frame", nil, header)
    minimize:SetSize(16, 16)
    minimize:SetPoint("RIGHT", -4, 0)
    if Frames.HasAtlas(TRACKER_COLLAPSE_ATLAS) then
        local art = minimize:CreateTexture(nil, "ARTWORK")
        art:SetAtlas(TRACKER_COLLAPSE_ATLAS)
        art:SetAllPoints()
    end
    header.MinimizeButton = minimize
    section.Header = header
    local contents = CreateFrame("Frame", nil, section)
    contents:SetPoint("TOPLEFT", header, "BOTTOMLEFT")
    contents:SetPoint("BOTTOMRIGHT")
    section.ContentsFrame = contents
    stage.section = section
    stage.texts = { header.Text } -- every text in a tracker font, with `font`, the object's name

    local zones = {}
    stage.zoneOrder = {}
    for index, zone in ipairs(TRACKER_ZONES) do
        zones[index] = ns.WorldMap.MapName(zone.map, zone.name)
        stage.zoneOrder[zones[index]] = index
    end
    stage.here = zones[1]
    stage.headers = {}
    stage.blocks = {}
    local base = max(UnitLevel("player") or 0, 10)
    local ready = _G.QUEST_WATCH_QUEST_READY
    local width = TRACKER_WIDTH - section.blockOffsetX
    for index, quest in ipairs(TRACKER_QUESTS) do
        local block = CreateFrame("Frame", nil, contents)
        block.id = quest.id
        block:EnableMouse(true)
        block:SetScript("OnEnter", function(self)
            lightBlock(self, true)
        end)
        block:SetScript("OnLeave", function(self)
            lightBlock(self, false)
        end)
        local level = base + quest.level
        local sample = { level = level, zone = zones[quest.zone], complete = not quest.objectives,
            title = ns.Quests.LevelTag(nil, level) .. " " .. quest.title, objectives = {} }
        block.sample = sample
        stage.headers[quest.id] = sample.zone
        local title = trackerText(block, "ObjectiveTrackerHeaderFont")
        title:SetPoint("TOPLEFT")
        title:SetWidth(width)
        title:SetWordWrap(false)
        block.HeaderText = title
        stage.texts[#stage.texts + 1] = title
        block.usedLines = {}
        local lines = quest.objectives or { { ns.IsText(ready, true) and ready or "Ready for turn-in" } }
        for key, objective in ipairs(lines) do
            local have, need = objective[2], objective[3]
            local text = trackerText(block, "ObjectiveTrackerLineFont")
            text:SetWidth(width - TRACKER_DASH)
            local line = { Text = text, base = need and format(objective[1], have, need) or objective[1] }
            if need then
                line.objectiveKey = key
                line.Dash = trackerText(block, "ObjectiveTrackerLineFont")
                line.Dash:SetText("-")
                stage.texts[#stage.texts + 1] = line.Dash
                sample.objectives[key] = { numFulfilled = have, numRequired = need, finished = have >= need }
            end
            block.usedLines[key] = line
            stage.texts[#stage.texts + 1] = text
        end
        stage.blocks[index] = block
    end

    ---Lays `blocks` out in that order as the section's own layout does, and hides the rest.
    ---@param blocks table[]
    function stage.Arrange(blocks)
        for _, block in ipairs(stage.blocks) do
            block:Hide()
            block.nextBlock = nil
        end
        section.firstBlock = blocks[1]
        local height = TRACKER_HEADER
        local above
        for index, block in ipairs(blocks) do
            block.nextBlock = blocks[index + 1]
            local y = block.HeaderText:GetStringHeight()
            for key = 1, #block.usedLines do
                local line = block.usedLines[key]
                y = y + TRACKER_LINE_GAP
                line.Text:ClearAllPoints()
                line.Text:SetPoint("TOPLEFT", TRACKER_DASH, -y)
                if line.Dash then
                    line.Dash:ClearAllPoints()
                    line.Dash:SetPoint("TOPLEFT", 0, -y)
                end
                y = y + line.Text:GetStringHeight()
            end
            block:SetHeight(y)
            block:ClearAllPoints()
            local offset = above and section.fromBlockOffsetY or section.fromHeaderOffsetY
            block:SetPoint("TOP", above or contents, above and "BOTTOM" or "TOP", 0, offset)
            block:SetPoint("LEFT", section.blockOffsetX, 0)
            block:SetPoint("RIGHT")
            block:Show()
            height = height - offset + y
            above = block
        end
        section.contentsHeight = height
        section:SetHeight(height + section.bottomSpacing)
    end
end

-- Every quest as Blizzard draws it: titles in the tracker's gold, or their difficulty's color
-- with the game's own setting on, and each text in its font object as that is now.
local function resetTracker(stage)
    for _, text in ipairs(stage.texts) do
        local font = trackerFont(text.font)
        text:SetFontObject(font)
        local file, size, flags = font:GetFont()
        if file and size then
            text:SetFont(file, size, flags)
        end
        text:SetAlpha(1)
    end
    local byDifficulty = C_CVar.GetCVarBool("showQuestDifficultyColor") and GetQuestDifficultyColor
    for _, block in ipairs(stage.blocks) do
        local sample = block.sample
        local title = block.HeaderText
        block.lit = nil
        title:SetText(sample.title)
        local color = byDifficulty and GetQuestDifficultyColor(sample.level)
        if color then
            title:SetTextColor(color.r, color.g, color.b)
        else
            title:SetTextColor(TRACKER_TITLE[1], TRACKER_TITLE[2], TRACKER_TITLE[3])
        end
        for key, line in ipairs(block.usedLines) do
            local objective = sample.objectives[key]
            local gray = objective and objective.finished and TRACKER_DONE or TRACKER_TEXT
            line.Text:SetText(line.base)
            line.Text:SetTextColor(gray[1], gray[2], gray[3])
            if line.Dash then
                line.Dash:SetTextColor(gray[1], gray[2], gray[3])
            end
        end
    end
    stage.section:SetAlpha(1)
    stage.Arrange(stage.blocks)
end

Previews.NewStage("questtracker", {
    tab = L.QUESTTRACKER_TITLE,
    tall = true,
    width = 400,
    height = 300,
    situations = {
        { "combat", L.PREVIEW_COMBAT, false },
    },
    build = buildTracker,
    reset = resetTracker,
    -- The stage as tall as the section the modules left: fewer quests, or headers between them.
    after = function(stage)
        local height = ceil(stage.section:GetHeight()) + 2 * TRACKER_INSET
        if stage.resize and height ~= stage.height then
            stage.resize(height)
        end
        -- The quest under the mouse is lit again, over whatever colors the modules left.
        for _, block in ipairs(stage.blocks) do
            if block:IsShown() and block:IsMouseOver() then
                lightBlock(block, true)
            end
        end
    end,
})

-- The tooltip stages --------------------------------------------------------------------------------
-- Live stages: a GameTooltip of our own on the shelf, filled by the game with a real unit or item,
-- so the tooltip modules' hooks (and another addon's) draw on it as on any tooltip. It is named,
-- since a tooltip's lines are found by its name. A tooltip taller or wider than the stage is
-- scaled down to fit it, when its size can be read.
--
-- The tooltip must never be inside what a page scrolls. A unit tooltip's size is secret (Forever
-- 1.60.1, seen 2026-12-02), and a scroll frame measures its range by everything in its scroll
-- child, so one in there made the page's range secret and Blizzard's scroll code failed on it.
-- The shelf's box, and so the stage, is over the page and no part of what scrolls (NewShelf), so
-- the tooltip is the stage's own child, through a frame the stage's size that cuts it off: one
-- taller than the stage that can't be scaled to fit (a secret size) never lies over the
-- checkboxes and Hold to Compare under it. Kept outside the scroll child as a child of a frame
-- of its own with a level set by hand, it went under the box each time the box's level moved.

local TIP_WIDTH = 400 -- a legendary's long name is wider than most tooltips

local windows = setmetatable({}, { __mode = "k" }) -- stage frame -> the clipping frame on it

local function tooltipParent(frame)
    local window = windows[frame]
    if not window then
        window = CreateFrame("Frame", nil, frame)
        window:SetAllPoints(frame)
        window:SetClipsChildren(true)
        windows[frame] = window
    end
    return window
end

-- The height of a tooltip's lines as its font strings say, with its padding: its own GetHeight
-- stayed short of a tooltip that lines were added to after the game's (in game, 2026-12-02: a
-- recipe's ran off the stage unscaled), so the taller of the two is what it's fitted by. 0 when
-- the lines can't be read.
local TIP_PADDING, TIP_LINE_GAP, TIP_MARGIN = 24, 2, 8
-- How short and how tall a tooltip's stage gets: room for a name and a line, and no more of the
-- page than leaves its options a few rows.
local TIP_MIN, TIP_MAX = 60, 380
local function linesHeight(tooltip)
    local name, count = tooltip:GetName(), tooltip:NumLines()
    if not (name and ns.IsNumber(count)) then
        return 0
    end
    local total = TIP_PADDING
    for index = 1, count do
        local line = _G[name .. "TextLeft" .. index]
        local height = line and line:IsShown() and line:GetStringHeight()
        if ns.IsNumber(height) then
            total = total + height + TIP_LINE_GAP
        end
    end
    return total
end

-- Fits the stage to its tooltip, not the tooltip to the stage: the stage, and the shelf's box
-- with it, is as tall as the tooltip, between TIP_MIN and TIP_MAX, and the page is laid out
-- again around it (stage.resize). Only a tooltip taller than TIP_MAX or wider than the stage is
-- scaled down. Asked every frame it shows (tooltipBuilder), since lines come to it for several
-- frames after it's filled (a price, an inspect).
--
-- The height it needs only ever grows for the same content (fillTooltip): filled again as an
-- item's data comes in, it is short for a frame before our lines are back on it, and fitted to
-- that it flickered between two sizes (in game, 2026-12-02). A tooltip whose size and lines are
-- both secret (a unit's can be) leaves the stage at its own `def.height`.
local function fitTooltip(stage)
    local tooltip, def = stage.tooltip, stage.def
    local width, height = tooltip:GetWidth(), tooltip:GetHeight()
    local need = linesHeight(tooltip)
    if ns.IsNumber(height) and height > need then
        need = height
    end
    local scale, want = 1, def.height
    if need > 0 then
        need = max(need, stage.tipNeed or 0)
        stage.tipNeed = need
        local spare = TIP_MARGIN + (def.below or 0)
        want = min(TIP_MAX, max(TIP_MIN, ceil(need) + spare))
        scale = min(1, (TIP_MAX - spare) / need)
    end
    if ns.IsNumber(width) and width > 0 then
        scale = min(scale, def.width / width)
    end
    local tall = stage.height or def.height
    if stage.resize and (want - tall > 1 or tall - want > 1) then
        stage.resize(want)
    end
    -- Asked of the tooltip, not remembered: showing it again can put its scale back.
    local now = tooltip:GetScale()
    if not ns.IsNumber(now) or now - scale > 0.005 or scale - now > 0.005 then
        tooltip:SetScale(scale)
    end
end

-- Fills the stage's tooltip again: `set(tooltip)` gives it its unit or item, and `key` says which,
-- so the same one filled again as its data arrives keeps the size it was fitted to.
local function fillTooltip(stage, set, key)
    local tooltip, frame = stage.tooltip, stage.frame
    key = tostring(key)
    if not stage.again or stage.tipKey ~= key then
        stage.tipKey, stage.tipNeed = key, nil
    end
    bare[tooltip] = stage.compare or nil
    tooltip:SetParent(tooltipParent(frame))
    tooltip:ClearAllPoints()
    tooltip:SetPoint("TOP", frame, "TOP")
    tooltip:SetOwner(frame, "ANCHOR_PRESERVE")
    -- In the page's strata, not the tooltips': under the panel's menus and real tooltips.
    tooltip:SetFrameStrata(frame:GetFrameStrata())
    set(tooltip)
    -- A picture only: the mouse and its wheel go through it to the page, which scrolls under it.
    tooltip:EnableMouse(false)
    tooltip:EnableMouseWheel(false)
    tooltip:Show()
    -- Its parent's child in level too: a new owner or strata can give it a level of its own.
    if tooltip.SetFixedFrameLevel then
        tooltip:SetFixedFrameLevel(false)
    end
    tooltip:SetFrameLevel(tooltip:GetParent():GetFrameLevel() + 1)
    fitTooltip(stage)
end

local function tooltipBuilder(name)
    return function(stage, frame)
        local tooltip = CreateFrame("GameTooltip", name, frame, "GameTooltipTemplate")
        stage.tooltip = tooltip
        frame:SetScript("OnHide", function()
            tooltip:Hide()
        end)
        -- Fitted again every frame it shows (fitTooltip), and kept just over its parent: the
        -- game can give a tooltip a level of its own as it's shown.
        frame:SetScript("OnUpdate", function()
            if not tooltip:IsShown() then
                return
            end
            local level = tooltip:GetParent():GetFrameLevel() + 1
            if tooltip:GetFrameLevel() ~= level then
                tooltip:SetFrameLevel(level)
            end
            fitTooltip(stage)
        end)
    end
end

Previews.NewStage("unittooltip", {
    tab = L.TOOLTIPS_TITLE,
    live = true,
    tall = true,
    description = L.PREVIEW_LIVE_DESC,
    width = TIP_WIDTH,
    -- Its size is secret, so the stage is fitted to its lines where those can be read
    -- (fitTooltip). Where they can't, this: room for a player's with our lines, and a taller one
    -- is cut off at the stage's edge (tooltipParent).
    height = 140,
    below = 14, -- its health bar, which hangs under the tooltip's own frame
    situations = {
        { "target", L.PREVIEW_TARGET },
    },
    build = tooltipBuilder("ForeverPlusPlusUnitPreview"),
    reset = function(stage)
        local unit = stage.situation.target and ns.IsTrue(UnitExists("target")) and "target" or "player"
        fillTooltip(stage, function(tooltip)
            tooltip:SetUnit(unit)
        end, unit)
    end,
    events = { "PLAYER_TARGET_CHANGED" },
})

-- The items the item tooltip stage offers, one of each kind our tooltip lines differ on: gear with
-- stats, a crafted piece, a legendary, a recipe, a potion, cloth and an essence (stacks with
-- auction prices), a bag, and one that sells for nothing. Each is in the client's ItemSparse
-- (build 1.60.1.71139, wago.tools). The dropdown names each as the game does, in its language.
local TIP_ITEMS = {
    Item(12784, "Arcanite Reaper"),
    Item(12640, "Lionheart Helm"),
    Item(19019, "Thunderfury, Blessed Blade of the Windseeker"),
    Item(6325, "Recipe: Brilliant Smallfish"),
    Item(13446, "Major Healing Potion"),
    Item(2589, "Linen Cloth"),
    Item(16203, "Greater Eternal Essence"),
    Item(14155, "Mooncloth Bag"),
    Item(6948, "Hearthstone"),
}

---Items of the list that one module's lines are about, for its preview to start on
---(`preview.start = { item = ... }`): a locked box and a herb, for Gathering Skill Tooltips, and
---a Waylaid Crate. And a gray item (in ItemSparse, build 1.60.1.71139), not in the list, for a
---module's example of a chat line about junk (`module.example`).
Previews.ITEM = {
    lockbox = Item(4633, "Heavy Bronze Lockbox"),
    herb = Item(2447, "Peacebloom"),
    crate = Item(210771, "Waylaid Supplies: Copper Bars"),
    junk = Item(7074, "Chipped Claw"),
    -- Crafting materials, for Recipe Shopping's made-up list (in ItemSparse, build 1.60.1.71139).
    cloth = TIP_ITEMS[6], -- Linen Cloth
    bar = Item(2840, "Copper Bar"),
    thread = Item(2320, "Coarse Thread"),
    -- Rewards a quest might offer, for Best Quest Reward's made-up choice.
    reaper = TIP_ITEMS[1], -- Arcanite Reaper
    helm = TIP_ITEMS[2], -- Lionheart Helm
    potion = TIP_ITEMS[5], -- Major Healing Potion
}

---An item's link as chat shows it, for a module's example of a chat line (`module.example`), or
---nil while the client hasn't loaded the item yet (it's asked for, so a later look has it).
---@param id number
---@return string? link
function Previews.ItemLink(id)
    local link = C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(id))
    if ns.IsText(link, true) then
        return link
    end
    if C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(id)
    end
    return nil
end
for _, key in ipairs({ "lockbox", "herb", "crate" }) do
    TIP_ITEMS[#TIP_ITEMS + 1] = Previews.ITEM[key]
end

-- The dropdown's choices: each item by its name, or the game's own "Retrieving item information"
-- until it has loaded (GET_ITEM_INFO_RECEIVED draws the dropdown again).
local function tipItems()
    local list = {}
    for index, id in ipairs(TIP_ITEMS) do
        local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        if not name and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(id)
        end
        list[index] = { id, name or RETRIEVING_ITEM_INFO }
    end
    return list
end

Previews.NewStage("itemtooltip", {
    tab = L.ITEMTOOLTIPS_TITLE,
    live = true,
    tall = true,
    description = L.PREVIEW_LIVE_DESC,
    width = TIP_WIDTH,
    height = 240,
    situations = {
        { "item", choices = tipItems, default = TIP_ITEMS[1], width = 220 },
    },
    build = tooltipBuilder("ForeverPlusPlusItemPreview"),
    reset = function(stage)
        local item = stage.situation.item or TIP_ITEMS[1]
        fillTooltip(stage, function(tooltip)
            tooltip:SetHyperlink("item:" .. item)
        end, item)
    end,
    events = { "GET_ITEM_INFO_RECEIVED" },
})
