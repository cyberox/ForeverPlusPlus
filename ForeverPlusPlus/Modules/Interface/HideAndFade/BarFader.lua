-- Hide and Fade's action bar fader, for its two parts that fade Blizzard's action bars: Layout
-- Visibility (Action Bar 1, by the Edit Mode layout in use) and Fade Action Bars (any bar until
-- it's wanted). One fader, so the two agree on a bar both fade: a part holding it says, bar by
-- bar, how solid it wants the bar now, or nothing, and the least solid wins. So Layout
-- Visibility's Hidden and In Combat are never undone by the mouse over a bar Fade Action Bars
-- fades too.
--
-- A bar holds secure buttons, so it's faded, never hidden: nothing in Blizzard_ActionBar,
-- Blizzard_ActionBarController, or Edit Mode sets an action bar's own alpha (the forever branch,
-- read 2026-12-02 and 2026-12-06; Edit Mode's Opacity is the unit frames', auras', and others'),
-- and an alpha can be set at any time, also in combat. It's held with Frames.HoldAlpha, so ours
-- stays whatever sets it meanwhile, and let go when no part fades the bar. While a bar is faded
-- out entirely and a part says nothing it shows the bar for goes through the mouse, the bar and
-- what takes the mouse in it stop taking the mouse, as Hide Stance Bar does, so nothing invisible
-- is clicked or blocks a click on the world; that waits out combat, which PLAYER_REGEN_DISABLED
-- usually comes just before. Its keys in Key Bindings don't go through the mouse and work as before.
--
-- Every bar a part fades shows anyway, as Blizzard's own Visible setting gives way
-- (EditModeActionBarMixin:UpdateVisibility): in Edit Mode; while something is on the cursor to be
-- put on a button (ACTIONBAR_SHOWGRID); while Blizzard shows every button of the bar (its
-- `showAllButtons`, which the spellbook sets on bars 2 to 8 while it's open, so spells can be
-- dragged to them: PlayerSpellsFrame's OnShow, MultiActionBar_ShowAllGrids, ActionBarMixin:
-- SetShowGrid), and every bar, Action Bar 1 and the pet bar too, while the spellbook is open
-- (PlayerSpellsFrame shown); and while a spell flyout opened from one of its buttons is open, since the flyout
-- is made that button's child (FlyoutPopupMixin:AttachToButton) and would fade with it. Fades take
-- a moment each way, as Hide Unit Frames' do.
local _, ns = ...

local _G, ipairs, pairs, next, type, setmetatable = _G, ipairs, pairs, next, type, setmetatable
local min, max = math.min, math.max
local CreateFrame, InCombatLockdown = CreateFrame, InCombatLockdown

local Frames = ns.Frames

local parent = ns.modules.HideAndFade

local Fader = {}
parent.internal.barFader = Fader

local FADE_IN, FADE_OUT = 0.15, 0.2 -- seconds to fade in and out, as Hide Unit Frames does
local POLL = 0.1 -- seconds between looks at what each bar's holders want
local DEPTH = 3 -- how deep what takes the mouse sits in a bar: a button is in a container
local UP = 4 -- how far above a spell flyout its bar can be: the button, its container, the bar

-- The bars, in the order Edit Mode numbers them (Action Bar 4 is MultiBarRight, 5 MultiBarLeft),
-- and the pet bar, by the keys the parts and Hide and Fade's sketch name them by. `alpha` is
-- where a bar is now, `goal` where it's fading to (nil while no part fades it), `mouseOff`
-- whether it should take no mouse, and `noMouse` what in it we turned the mouse off for.
Fader.BARS = {
    { key = "bar1", frame = "MainActionBar" },
    { key = "bar2", frame = "MultiBarBottomLeft" },
    { key = "bar3", frame = "MultiBarBottomRight" },
    { key = "bar4", frame = "MultiBarRight" },
    { key = "bar5", frame = "MultiBarLeft" },
    { key = "bar6", frame = "MultiBar5" },
    { key = "bar7", frame = "MultiBar6" },
    { key = "bar8", frame = "MultiBar7" },
    { key = "pet", frame = "PetActionBar" },
}
local byKey = {}
for _, bar in ipairs(Fader.BARS) do
    bar.alpha, bar.mouseOff = 1, false
    byKey[bar.key] = bar
end

---One of `BARS` by its key ("bar1" to "bar8", "pet").
---@param key string
---@return table?
function Fader.Bar(key)
    return byKey[key]
end

---Blizzard's frame for a bar, when this client has it and it can be faded.
---@param bar table one of `BARS`
---@return table?
function Fader.Frame(bar)
    local frame = _G[bar.frame]
    if type(frame) == "table" and frame.SetAlpha and frame.EnableMouse then
        return frame
    end
end

local holders = {} -- a part -> its function saying what it wants of a bar (see Fader.Hold)
local dragging = false -- between ACTIONBAR_SHOWGRID and ACTIONBAR_HIDEGRID
local watcher -- our Frames.Watcher, shown while any part holds the fader
local fader -- our frame whose OnUpdate runs the fades; hidden between them

-- Whether Blizzard shows every button of the bar: something dragged, or the spellbook open. Its
-- own field, read only; on a client without it, never.
local function showsAll(frame)
    local count = frame.showAllButtons
    return type(count) == "number" and count > 0
end

-- Whether a spell flyout opened from one of the bar's buttons is open.
local function flyoutOn(frame)
    local flyout = _G.SpellFlyout
    if not (type(flyout) == "table" and flyout.GetParent and ns.IsTrue(flyout:IsShown())) then
        return false
    end
    local at = flyout:GetParent()
    for _ = 1, UP do
        if at == nil then
            return false
        elseif at == frame then
            return true
        end
        at = at.GetParent and at:GetParent() or nil
    end
    return false
end

-- Whether the spellbook and talents window is open. Blizzard sets `showAllButtons` only on bars 2
-- to 8 for it (MultiActionBar_ShowAllGrids leaves MainActionBar out), so Action Bar 1 would stay
-- faded while the rest showed; every bar shows for it instead.
local function spellbookOpen()
    local window = _G.PlayerSpellsFrame
    return type(window) == "table" and window.IsShown ~= nil and ns.IsTrue(window:IsShown())
end

local function forced(frame)
    return dragging or ns.EditMode.IsActive() or showsAll(frame) or spellbookOpen() or flyoutOn(frame)
end

-- How solid a bar should be now, the least any holder wants, and whether it should take no
-- mouse: faded out entirely, with a holder that wants it so saying nothing it shows the bar for
-- goes through the mouse. Nil while no holder fades it.
local function wanted(bar, frame)
    local goal, mouseOff = nil, false
    for _, fn in pairs(holders) do
        local alpha, noMouse = fn(bar)
        if alpha ~= nil then
            if goal == nil or alpha < goal then
                goal = alpha
            end
            if alpha <= 0 and noMouse then
                mouseOff = true
            end
        end
    end
    if goal ~= nil and forced(frame) then
        return 1, false
    end
    return goal, goal ~= nil and goal <= 0 and mouseOff
end

-- Adds what takes the mouse under `frame` to `list`. Edit Mode's selection boxes are left out:
-- they're Edit Mode's, and the bar shows in Edit Mode anyway.
local function collect(frame, list, depth)
    for _, child in ipairs({ frame:GetChildren() }) do
        if child ~= frame.Selection then
            if child.IsMouseEnabled and child.EnableMouse and child:IsMouseEnabled() then
                list[#list + 1] = child
            end
            if depth > 1 then
                collect(child, list, depth - 1)
            end
        end
    end
end

-- Out of combat only: the bars hold secure buttons.
local function setMice()
    for _, bar in ipairs(Fader.BARS) do
        local frame = Fader.Frame(bar)
        if frame and bar.mouseOff and not bar.noMouse then
            bar.noMouse = {}
            if frame:IsMouseEnabled() then
                bar.noMouse[1] = frame
            end
            collect(frame, bar.noMouse, DEPTH)
            for _, each in ipairs(bar.noMouse) do
                each:EnableMouse(false)
            end
        elseif not bar.mouseOff and bar.noMouse then
            for _, each in ipairs(bar.noMouse) do
                each:EnableMouse(true)
            end
            bar.noMouse = nil
        end
    end
end

local miceLater = false -- whether setMice waits for combat to end
local function syncMice()
    if not InCombatLockdown() then
        setMice()
    elseif not miceLater then
        miceLater = true
        ns.AfterCombat(function()
            miceLater = false
            setMice()
        end)
    end
end

-- Takes each bar toward what its holders want now, or with `snap` straight there.
local function update(snap)
    local moving, mice = false, false
    for _, bar in ipairs(Fader.BARS) do
        local frame = Fader.Frame(bar)
        if frame then
            local goal, mouseOff = wanted(bar, frame)
            bar.mouseOff = mouseOff and true or false
            if bar.mouseOff ~= (bar.noMouse ~= nil) then
                mice = true
            end
            if goal == nil then
                if bar.goal ~= nil then
                    Frames.ReleaseAlpha(frame)
                end
                bar.goal, bar.alpha = nil, 1
            else
                bar.goal = goal
                if snap then
                    bar.alpha = goal
                end
                moving = moving or bar.alpha ~= goal
                if Frames.HeldAlpha(frame) ~= bar.alpha then
                    Frames.HoldAlpha(frame, bar.alpha)
                end
            end
        end
    end
    if fader then
        fader:SetShown(moving)
    end
    if mice then
        syncMice()
    end
end

local function onFade(self, elapsed)
    local moving = false
    for _, bar in ipairs(Fader.BARS) do
        local goal, alpha = bar.goal, bar.alpha
        local frame = goal ~= nil and alpha ~= goal and Fader.Frame(bar)
        if frame then
            local step = elapsed / (goal > alpha and FADE_IN or FADE_OUT)
            alpha = goal > alpha and min(alpha + step, goal) or max(alpha - step, goal)
            bar.alpha = alpha
            Frames.HoldAlpha(frame, alpha)
            moving = moving or alpha ~= goal
        end
    end
    if not moving then
        self:Hide()
    end
end

-- Each holder's own handlers, made once: two parts giving the same function to `On` would share
-- one listener, which the first to turn off would take from both, and a hook can't be undone.
local listeners = setmetatable({}, { __mode = "k" })

local function listen(part)
    local own = listeners[part]
    if not own then
        own = {
            grid = function(event)
                dragging = event == "ACTIONBAR_SHOWGRID"
                update(false)
            end,
            -- Again once the world is in, in case the game set the bars up after this at a
            -- first login.
            world = function()
                update(true)
            end,
            editMode = function()
                update(false)
            end,
        }
        listeners[part] = own
    end
    part:On("ACTIONBAR_SHOWGRID", own.grid)
    part:On("ACTIONBAR_HIDEGRID", own.grid)
    part:On("PLAYER_ENTERING_WORLD", own.world)
    -- Probe: Edit Mode is Mainline's.
    local manager = _G.EditModeManagerFrame
    if manager then
        part:HookScript(manager, "OnShow", own.editMode)
        part:HookScript(manager, "OnHide", own.editMode)
    end
end

---Has `part` fade bars while it's on, from its OnEnable: `fn(bar)`, for one of `BARS`, gives how
---solid the part wants it now (0 to 1) and, at 0, whether nothing the part shows it for goes
---through the mouse; or nil to leave the bar alone. Asked a few times a second and on every
---`Update`, until `Release`. Every bar goes straight to what's wanted.
---@param part table
---@param fn fun(bar: table): number?, boolean?
function Fader.Hold(part, fn)
    if not watcher then
        watcher = Frames.Watcher(parent, POLL, function()
            update(false)
        end)
        fader = CreateFrame("Frame")
        fader:Hide()
        fader:SetScript("OnUpdate", ns.Profiler.Wrap(parent, onFade))
    end
    holders[part] = fn
    listen(part)
    watcher:Show()
    update(true)
end

---Stops `part` fading bars, from its OnDisable: a bar no other part fades gets its alpha back.
---@param part table
function Fader.Release(part)
    holders[part] = nil
    if watcher and next(holders) == nil then
        watcher:Hide()
        dragging = false
    end
    update(true)
end

---Takes each bar toward what's wanted now, after a holder's wants changed; with `snap`, straight
---there (an option changed).
---@param snap boolean?
function Fader.Update(snap)
    update(snap)
end

---Whether a holder other than `part` fades the bar keyed `key` now: for a row saying two parts
---both set it.
---@param part table
---@param key string
---@return boolean
function Fader.SharedBy(part, key)
    local bar = byKey[key]
    for holder, fn in pairs(holders) do
        if holder ~= part and bar and fn(bar) ~= nil then
            return true
        end
    end
    return false
end
