-- Buff Timers: the time left under your buff and debuff icons as a clock (1:23) instead of
-- Blizzard's rounded "2 m". Blizzard's text keeps running underneath at no alpha and ours sits on
-- top, so when a time can't be read (a secret value in combat) Blizzard's shows again as it was.
-- Sort Buffs moves Blizzard's buff buttons between the places Blizzard laid them out in, and Hide
-- Tracking Buffs leaves minimap tracking out of them.
local _, ns = ...

local ipairs, pairs, type, setmetatable, floor, pcall = ipairs, pairs, type, setmetatable, math.floor, pcall
local sort, huge = table.sort, math.huge
local GetCVarBool = C_CVar and C_CVar.GetCVarBool or GetCVarBool
local C_UnitAuras = C_UnitAuras

local L = ns.L
local readable = ns.IsReadable
local clock = ns.Text.Clock
local Frames = ns.Frames

local module = ns.NewModule("BuffTimers", L.BUFFTIMERS_DESC, {
    enabled = true,
    limit = "10m", -- "1m", "10m", "hour", or "all": which auras get a clock
    sort = "off", -- "off", "left", or "right": where the buff that runs out next sits
    hideTracking = false, -- leave minimap tracking (Find Herbs) off the buff bar
    outline = "global", -- the clocks: ns.Fonts.GLOBAL, Text Style's, else Blizzard's duration font's own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.title = L.BUFFTIMERS_TITLE
module.category = "character"
module.presets = { developer = { options = { hideTracking = true } } }
module.added = "0.8.0"
-- Blizzard shows its own Duration text only with this CVar on, and so do we (see below); and
-- secret aura times in combat, which we can't show.
module.notice = {
    ns.CVars.OffNotice(module, "buffDurations", L.BUFFTIMERS_BLIZZARD_OFF, L.BUFFTIMERS_BLIZZARD_OFF_DESC),
    { text = L.BUFFTIMERS_NOTICE, description = L.BUFFTIMERS_NOTICE_DESC },
    {
        text = L.BUFFTIMERS_SORT_NOTICE, description = L.BUFFTIMERS_SORT_NOTICE_DESC,
        shown = function() return module.db.sort ~= "off" end,
    },
    {
        text = L.BUFFTIMERS_HIDE_NOTICE, description = L.BUFFTIMERS_HIDE_NOTICE_DESC,
        shown = function() return module.db.hideTracking end,
    },
}

module.options = ns.Options({
    {
        key = "limit", name = L.BUFFTIMERS_LIMIT, description = L.BUFFTIMERS_LIMIT_DESC,
        changed = "0.8.2",
        choices = {
            { "1m", L.BUFFTIMERS_LIMIT_1M },
            { "10m", L.BUFFTIMERS_LIMIT_10M },
            { "hour", L.BUFFTIMERS_LIMIT_1H },
            { "all", L.BUFFTIMERS_LIMIT_ALL },
        },
    },
    {
        key = "sort", name = L.BUFFTIMERS_SORT, description = L.BUFFTIMERS_SORT_DESC,
        added = "1.2.0",
        choices = {
            { "off", L.BUFFTIMERS_SORT_OFF },
            { "left", L.BUFFTIMERS_SORT_LEFT },
            { "right", L.BUFFTIMERS_SORT_RIGHT },
        },
    },
    {
        key = "hideTracking", name = L.BUFFTIMERS_HIDE_TRACKING, description = L.BUFFTIMERS_HIDE_TRACKING_DESC,
        added = "1.3.0",
    },
    ns.Fonts.TextOptions(nil, { added = "1.11.0" }),
})

local LIMITS = { ["1m"] = 60, ["10m"] = 600, hour = 3600 }
local WARNING = 31 -- Blizzard's BUFF_DURATION_WARNING_TIME, if it's missing

local weak = { __mode = "k" }
local texts = setmetatable({}, weak) -- aura button -> our FontString
-- Aura button -> what its clock shows (the rounded seconds and the color, as one number), or nil
-- while Blizzard's text shows. The clock changes once a second; it's looked at ten times a second.
local showing = setmetatable({}, weak)

-- Blizzard's own text is on: read at turning on and when the CVar changes, not every frame.
local durationsOn = false

local function readCVar()
    durationsOn = GetCVarBool("buffDurations") and true or false
end

local function restore(button)
    local text = texts[button]
    if text then
        text:Hide()
    end
    button.Duration:SetAlpha(1)
    showing[button] = nil
end

-- Sets a button's clock from the time left Blizzard keeps on it. Blizzard shows its Duration text
-- only with the "buffDurations" CVar on, so we do too; a `sample` on the module's page shows its
-- time whatever the CVar says.
local function update(button, timeLeft, sample)
    local limit = LIMITS[module.db.limit]
    if not (readable(timeLeft) and timeLeft and (durationsOn or sample)
        and (not limit or timeLeft < limit)) then
        if showing[button] then
            restore(button)
        end
        return
    end
    -- Blizzard's colors: white in the last half minute, gold before.
    local warn = timeLeft < (BUFF_DURATION_WARNING_TIME or WARNING)
    local shown = floor(timeLeft + 0.5) * 2 + (warn and 1 or 0)
    local duration = button.Duration
    if showing[button] == shown then
        duration:SetAlpha(0) -- in case Blizzard showed its text again; the rest is as it was
        return
    end
    showing[button] = shown
    local text = texts[button]
    if not text then
        text = button:CreateFontString(nil, "OVERLAY")
        text:SetPoint("TOP", duration, "TOP")
        text:SetFontObject(duration:GetFontObject())
        ns.Fonts.Apply(text, nil, nil, module.db.outline, module.db.smooth)
        texts[button] = text
    end
    text:SetText(clock(timeLeft))
    local color = warn and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
    text:SetTextColor(color.r, color.g, color.b)
    text:Show()
    duration:SetAlpha(0)
end

local function onCVarUpdate(_, name)
    if type(name) == "string" and name:lower() == "buffdurations" then
        readCVar()
    end
end

-- An aura with no end hides Blizzard's text and stops counting without UpdateDuration.
-- A secret time left (in combat) leaves Blizzard's own text, as `update` does.
local function expiration(button)
    local timeLeft = button.timeLeft
    if not readable(timeLeft) or not timeLeft then
        restore(button)
    end
end

-- Blizzard's buff and debuff buttons (made once when the frames load) and the big deadly debuff.
local function buttons()
    local list = {}
    for _, frame in ipairs({ BuffFrame, DebuffFrame }) do
        for _, button in ipairs(frame and frame.auraFrames or {}) do
            list[#list + 1] = button
        end
    end
    if DeadlyDebuffFrame then
        list[#list + 1] = DeadlyDebuffFrame.Debuff
    end
    return list
end

-- The clocks are set a few times a second, not after each of Blizzard's own updates: each button
-- counting down runs AuraButtonMixin:OnUpdate every frame, writing `button.timeLeft` (nil for an
-- aura with no end) and calling UpdateDuration (Blizzard_BuffFrame/BuffFrame.lua, `forever`
-- branch), so a hook on UpdateDuration ran ~360 times a second with a few buffs up (the Profiler,
-- 2026-11-29). The clock shows whole seconds, so a tenth of a second late is never seen.
local TICK = 0.1
local auraButtons = {} -- the buttons whose clocks we set, read at turning on
local ticker

local function tick()
    for _, button in ipairs(auraButtons) do
        if button:IsShown() then
            update(button, button.timeLeft)
        elseif showing[button] then
            restore(button)
        end
    end
end

-- Edit Mode's example auras, and buttons left without an aura, don't count down through
-- UpdateDuration, so our clock would stay as it was.
local function afterAuraButtons(frame)
    for _, button in ipairs(frame.auraFrames or {}) do
        if texts[button] and (button.isExample or not button:IsShown()) then
            restore(button)
        end
    end
end

-- Sort Buffs. Blizzard gives BuffFrame.auraFrames[i] the i-th buff and lays the buttons out in
-- that order (AuraContainerMixin:UpdateGridLayout, Blizzard_BuffFrame/BuffFrame.lua on the
-- `forever` branch). Sorting Blizzard's auraInfo would taint the buttonInfo a right-click cancels
-- with, so instead we keep the places Blizzard put each button in and move the buttons between
-- them: SetPoint only, on plain buttons that aren't protected, so right-click still cancels.
local slots = {} -- i -> the anchor points Blizzard gave auraFrames[i]
local placed = setmetatable({}, weak) -- button -> the slot it's in now, while not its own
-- Whether the buttons are anchored to each other instead of to their container, as an interface
-- addon that lays the buffs out itself does: ShestakUI's hook on UpdateGridLayout anchors each to
-- the one before it, and the first of a row to the first of the row above (its
-- Modules/Auras/BuffFrame.lua, read 2026-11-27). A slot is then "beside the button in that slot",
-- not a fixed place, and copying it as it stands can anchor a button to itself, which the game
-- refuses with an error. `arrange` lays such a chain out again in the new order instead.
local chained = false
local slotIndex = setmetatable({}, weak) -- button -> the slot that was its own when last read

-- Read right after Blizzard (and any addon hooked there before us) laid the buttons out, when each
-- is in its own place.
local function readSlots()
    slots = {}
    chained = false
    for button in pairs(slotIndex) do
        slotIndex[button] = nil
    end
    local frames = BuffFrame and BuffFrame.auraFrames or {}
    for i, button in ipairs(frames) do
        slotIndex[button] = i
    end
    for i, button in ipairs(frames) do
        slots[i] = Frames.GetPoints(button)
        for _, point in ipairs(slots[i]) do
            if slotIndex[point[2]] then
                chained = true
            end
        end
    end
    for button in pairs(placed) do
        placed[button] = nil
    end
end

local function place(button, i, own)
    local points = slots[i]
    if (placed[button] or own) ~= i and points and points[1] then
        Frames.SetPoints(button, points)
        placed[button] = i ~= own and i or nil
    end
end

-- Puts each of `frames` in the slot `target` gives it (its own without one). Blizzard's slots are
-- places on the container, so each button moves by itself. A chain's slots name the button beside
-- them, so every button is taken off and put back, each anchored to whichever button is now in the
-- slot its own slot leaned on: the same rows and gaps, in the new order.
local function arrange(frames, target)
    if not chained then
        for i, button in ipairs(frames) do
            place(button, target[button] or i, i)
        end
        return
    end
    local occupant, changed = {}, false
    for i, button in ipairs(frames) do
        local slot = target[button] or i
        occupant[slot] = button
        changed = changed or (placed[button] or i) ~= slot
    end
    if not changed then
        return
    end
    for _, button in ipairs(frames) do
        button:ClearAllPoints()
    end
    for i, button in ipairs(frames) do
        local slot = target[button] or i
        for _, point in ipairs(slots[slot] or {}) do
            local to = point[2]
            local leansOn = slotIndex[to]
            if leansOn then
                to = occupant[leansOn]
            end
            if to ~= button then -- never to itself: a slot that leans on its own would be a loop
                button:SetPoint(point[1], to, point[3], point[4], point[5])
            end
        end
        placed[button] = slot ~= i and slot or nil
    end
end

-- Hide Tracking Buffs. A hidden button goes to no alpha with its mouse off, so it can't be
-- right-clicked away unseen, and the buttons after it close up the gap through `place`.
local hidden = setmetatable({}, weak) -- button -> true while we hide it

-- Every time: Blizzard's UpdateExpirationTime sets a buff that never runs out back to full alpha
-- on each update (Blizzard_BuffFrame/BuffFrame.lua, `forever` branch).
local function hide(button)
    hidden[button] = true
    button:SetAlpha(0)
    button:EnableMouse(false)
end

local function unhide(button)
    if hidden[button] then
        hidden[button] = nil
        button:SetAlpha(1)
        button:EnableMouse(true)
    end
end

-- The minimap's tracking spells (Find Herbs, Find Minerals, a hunter's tracks), read when turned on
-- and as spells are learned. GetTrackingInfo has no secret values.
local trackingSpells = {}

local function readTracking()
    trackingSpells = {}
    ns.MinimapPins.EachTracking(function(info)
        local spellID = info.spellID
        if spellID and spellID > 0 then
            trackingSpells[spellID] = true
        end
    end)
end

-- Whether one of Blizzard's buff infos (a button's buttonInfo, or BuffFrame.auraInfo) is a tracking
-- spell, or nil when the game won't say (a secret, in combat). The info keeps the aura's instance,
-- not its spell, so the spell is looked up.
local function isTracking(info)
    local id = info and info.auraInstanceID
    if not id then
        return false -- a weapon enchant
    end
    -- While auras are secret (in combat, and in Edit Mode's layout pass at login) the lookup throws
    -- instead of giving back a secret value: check first, and catch it in case it throws anyway.
    if not readable(id) or not C_UnitAuras.GetAuraDataByAuraInstanceID or not ns.AurasReadable() then
        return nil
    end
    local ok, aura = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id)
    if not ok then
        return nil
    end
    local spellID = aura and aura.spellId
    if not readable(spellID) then
        return nil
    end
    return spellID and trackingSpells[spellID] or false
end

-- Blizzard's arrow folds away buffs that never run out or have long left, and shows while there
-- are any. When those are only tracking buffs we hide, it has nothing to fold, so it goes too.
local arrowHidden = false

local function showArrow(shown)
    local arrow = BuffFrame and BuffFrame.CollapseAndExpandButton
    if not arrow or shown == not arrowHidden then
        return
    end
    arrowHidden = not shown
    arrow:SetAlpha(shown and 1 or 0)
    arrow:EnableMouse(shown)
end

-- Whether every buff the arrow would fold is a tracking buff; false while any can't be read.
local function onlyTrackingFolds()
    local any = false
    for _, info in ipairs(BuffFrame and BuffFrame.auraInfo or {}) do
        local folds = info.hideUnlessExpanded
        if not readable(folds) then
            return false
        end
        if folds then
            if not isTracking(info) then
                return false
            end
            any = true
        end
    end
    return any
end

-- Every button back in Blizzard's place, and shown.
local function unsort()
    local frames = BuffFrame and BuffFrame.auraFrames or {}
    for _, button in ipairs(frames) do
        unhide(button)
    end
    arrange(frames, {})
    showArrow(true)
end

-- When a buff runs out: never (0 or no time) sorts after every timed one.
local function endsAt(info)
    local duration, expires = info.duration, info.expirationTime
    if not (readable(duration) and readable(expires)) then
        return nil
    end
    if type(expires) ~= "number" or expires <= 0 or duration == 0 then
        return huge
    end
    return expires
end

-- Which slot each of `all` (the buttons in Blizzard's order, `order[button]` its place there) goes
-- to: those shown from slot 1, sorted by when they end (`ends`) with a `side` to sort to ("left"
-- or "right", else Blizzard's order), and with `hiding` the tracking ones (`tracked`) after them.
-- Returns button -> slot, the shown buttons, and the hidden. For Blizzard's buttons and for the
-- sample ones on the module's page.
local function slotsFor(all, ends, tracked, order, side, hiding, leftFirst)
    local list, rest = {}, {}
    for _, button in ipairs(all) do
        if hiding and tracked[button] then
            rest[#rest + 1] = button
        else
            list[#list + 1] = button
        end
    end
    if side then
        sort(list, function(a, b)
            if ends[a] ~= ends[b] then
                return ends[a] < ends[b]
            end
            return order[a] < order[b]
        end)
    end
    local n = #list
    local reverse = side and (side == "left") ~= leftFirst
    local target = {} -- button -> its slot; the buttons past Blizzard's shown ones keep their own
    for k, button in ipairs(list) do
        target[button] = reverse and n + 1 - k or k
    end
    for k, button in ipairs(rest) do
        target[button] = n + k
    end
    return target, list, rest
end

-- Lays out the buff buttons: sorted with Sort Buffs, and without tracking buffs with Hide Tracking
-- Buffs, in the places Blizzard laid them out, the shown ones from slot 1 and the hidden after.
local function layout()
    local frames = BuffFrame and BuffFrame.auraFrames
    local container = BuffFrame and BuffFrame.AuraContainer
    local side = module.db.sort
    -- Not with the controller interface on: its cursor still lands on a buff at no alpha, and its
    -- cancel button would take the unseen buff off (Blizzard_BuffFrame's gamepad branch).
    local sorting, hiding = side ~= "off", module.db.hideTracking and not ns.Gamepad.On()
    if not (frames and container) or not (sorting or hiding) then
        unsort()
        return
    end
    -- Blizzard's shown buttons come first, in its order; Edit Mode's examples stay as they are.
    local all, ends, order, tracked = {}, {}, {}, {}
    for i, button in ipairs(frames) do
        if not button.hasValidInfo or button.isExample then
            break
        end
        all[i], order[button] = button, i
        if sorting then
            ends[button] = button.buttonInfo and endsAt(button.buttonInfo)
            -- A secret time (in combat): Blizzard's order until it can be read.
            sorting = ends[button] ~= nil
        end
        if hiding then
            tracked[button] = isTracking(button.buttonInfo)
            -- Which is which is secret (in combat): show them all until it can be read.
            hiding = tracked[button] ~= nil
        end
    end
    if not (sorting or hiding) then
        unsort()
        return
    end
    -- Slot 1 is the corner the buffs grow from: the right end unless Edit Mode's Icon Direction
    -- says right, and the top of a vertical bar unless it says up.
    local leftFirst
    if container.isHorizontal then
        leftFirst = container.addIconsToRight and true or false
    else
        leftFirst = not container.addIconsToTop
    end
    local target, list, rest = slotsFor(all, ends, tracked, order, sorting and side, hiding, leftFirst)
    for _, button in ipairs(list) do
        unhide(button)
    end
    for _, button in ipairs(rest) do
        hide(button)
    end
    for i = #all + 1, #frames do
        unhide(frames[i])
    end
    arrange(frames, target)
    showArrow(not (hiding and onlyTrackingFolds()))
end

local function onSpellsChanged()
    readTracking()
    layout()
end
module:OnWhile("hideTracking", { SPELLS_CHANGED = onSpellsChanged })

-- Blizzard just put every button back in its own place, maybe new ones (Edit Mode's settings).
local function afterGridLayout()
    readSlots()
    layout()
end

-- The sample buffs on the module's page: each one's clock set by `update` from the time the stage
-- counts down, and with Sort Buffs or Hide Tracking Buffs the row put in the order `slotsFor`
-- gives, the hidden ones at no alpha.
module.preview = {
    stage = "buffs",
    paint = function(stage, on)
        local db = module.db
        local all, ends, tracked, order = {}, {}, {}, {}
        for index, button in ipairs(stage.buffs) do
            if on then
                update(button, button.timeLeft, true)
            else
                restore(button)
            end
            all[index], order[button] = button, index
            ends[button] = button.timeLeft or huge
            tracked[button] = button.sample.tracking or false
        end
        local side = db.sort ~= "off" and db.sort
        if not on or not (side or db.hideTracking) then
            return
        end
        local target, _, rest = slotsFor(all, ends, tracked, order, side, db.hideTracking, false)
        for button, slot in pairs(target) do
            stage.place(button, slot)
        end
        for _, button in ipairs(rest) do
            button:SetAlpha(0)
            button:EnableMouse(false) -- no tooltip for a buff that isn't seen
        end
    end,
}

function module:OnEnable()
    readCVar()
    self:On("CVAR_UPDATE", onCVarUpdate)
    auraButtons = {}
    for _, button in ipairs(buttons()) do
        if type(button.UpdateDuration) == "function" and button.Duration then
            auraButtons[#auraButtons + 1] = button
            self:Hook(button, "UpdateExpirationTime", expiration)
        end
    end
    ticker = ticker or Frames.Watcher(self, TICK, tick)
    ticker:Show()
    self:Hook(BuffFrame, "UpdateAuraButtons", afterAuraButtons)
    self:Hook(DebuffFrame, "UpdateAuraButtons", afterAuraButtons)
    if BuffFrame and BuffFrame.auraFrames and BuffFrame.AuraContainer then
        self:Hook(BuffFrame.AuraContainer, "UpdateGridLayout", afterGridLayout)
        self:Hook(BuffFrame, "UpdateAuraButtons", layout)
        readSlots() -- off until now, so every button is where Blizzard put it
        readTracking()
        layout()
    end
end

-- Every clock made so far, at the Outline and Smooth Text set now.
local function styleTexts()
    for _, text in pairs(texts) do
        ns.Fonts.Apply(text, nil, nil, module.db.outline, module.db.smooth)
    end
end
ns.Fonts.Follow(module, styleTexts)

function module:OnOptionChanged(key)
    if key == "outline" or key == "smooth" then
        styleTexts()
    end
    if key == "hideTracking" then
        readTracking()
    end
    if key == "sort" or key == "hideTracking" then
        layout()
    end
end

function module:OnDisable()
    if ticker then
        ticker:Hide()
    end
    for button in pairs(texts) do
        restore(button)
    end
    unsort()
end
