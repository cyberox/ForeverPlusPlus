-- Hide Unit Frames:Blizzard's player and target frames out of sight until the mouse
-- is over them, fading in and out, for a player who watches the personal resource display and
-- nameplates instead. Asked for on GitHub (#62), after Hide Bag and Menu Bars.
--
-- Both are secure unit buttons (Blizzard_UnitFrame, wow-ui-source's `forever` branch), so they're
-- never shown, hidden, moved, or given a mouse setting of ours: only their alpha changes, which
-- isn't one of the things combat locks. A faded frame still takes the mouse and its clicks, so it
-- can be pointed at, clicked, and right clicked as before. Blizzard sets the alpha of parts inside
-- them (the portrait's low health pulse, the rest glow) but never of PlayerFrame or TargetFrame
-- themselves; Edit Mode's Opacity setting is for the party, raid, and arena frames only. So that
-- alpha is ours, and the one each had before goes back when the module turns off.
--
-- One alpha covers what sits inside each: the pet frame and the class bars below the player frame
-- are its children, and the target's buffs, debuffs, cast bar, and target of target are the target
-- frame's. Where the mouse is gets checked a few times a second while the module is on, by each
-- frame's box and its shown children's (IsMouseOver), and by the target's aura buttons. A frame
-- shows in Edit Mode, where it's moved, and with the controller interface on, where no mouse can
-- bring it back. Health and mana are read only for Show When Hurt, and only when readable: in
-- combat they can be secret, and Show in Combat covers that time.
--
-- The player's own mana is secret even out of combat on Forever (docs/forever-api.md), so Lua
-- can't tell whether it's full. Instead, while Show When Hurt is on and the player has mana, the
-- player frame's alpha goes through a step curve the client evaluates (UnitPowerPercent): 1 below
-- full mana, and the alpha we'd give it otherwise at full. A fade below 1 then never dims a frame
-- that mana is keeping shown. Only mana counts, never rage, energy, or focus, whose resting state
-- isn't full; a Druid's mana counts in any form. Asked for on GitHub (#73).
local _, ns = ...

local _G, ipairs, setmetatable, pcall, floor = _G, ipairs, setmetatable, pcall, math.floor
local CreateFrame, InCombatLockdown = CreateFrame, InCombatLockdown
local UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax = UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax
local UnitPowerPercent = UnitPowerPercent

local L = ns.L

local module = ns.NewModule("HideUnitFrames", L.HIDEUNITFRAMES_DESC, {
    enabled = false,
    player = true,
    target = true,
    combat = true, -- shown all through a fight
    hurt = true, -- the player frame shown while health or mana isn't full
    alpha = 0, -- percent of a hidden frame that still shows
})
module.title = L.HIDEFRAMES_TITLE
module.category = "units"
module.added = "1.10.0"
-- Show When Hurt's limit is always there: in combat the game can keep health from addons.
module.notice = {
    ns.Gamepad.LimitedNotice(),
    { text = L.HIDEUNITFRAMES_NOTICE, description = L.HIDEUNITFRAMES_NOTICE_DESC },
}

module.options = {
    { key = "player", name = L.HIDEUNITFRAMES_PLAYER, description = L.HIDEUNITFRAMES_PLAYER_DESC },
    { key = "target", name = L.HIDEUNITFRAMES_TARGET, description = L.HIDEUNITFRAMES_TARGET_DESC },
    { key = "combat", name = L.HIDEUNITFRAMES_COMBAT, description = L.HIDEUNITFRAMES_COMBAT_DESC },
    { key = "hurt", name = L.HIDEUNITFRAMES_HURT, description = L.HIDEUNITFRAMES_HURT_DESC,
        requires = "player" },
    ns.Frames.OpacityOption("alpha", { name = L.HIDEUNITFRAMES_ALPHA, description = L.HIDEUNITFRAMES_ALPHA_DESC,
        min = 0, max = 90 }),
}

-- Seconds to fade in and out, and to wait after the mouse leaves or the fight ends, as Hide Damage
-- Meter does.
local FADE_IN, FADE_OUT, HOLD = 0.15, 0.2, 1
local POLL = 0.1 -- seconds between looks at where the mouse is
local MANA = Enum and Enum.PowerType and Enum.PowerType.Mana or 0

-- The two frames, by the option that hides each. `alpha` is where it is now, `goal` where it's
-- fading to, and `away` how long it has had no reason to show.
local frames = {
    { key = "player", frame = function() return _G.PlayerFrame end },
    { key = "target", frame = function() return _G.TargetFrame end },
}
for _, entry in ipairs(frames) do
    entry.alpha, entry.goal, entry.away = 1, 1, HOLD
end

local watcher -- our Frames.Watcher, shown while the module is on
local fader -- our frame whose OnUpdate runs the fades; hidden between them
local saved = setmetatable({}, { __mode = "k" }) -- a frame -> its alpha before we faded it

function module:IsAvailable()
    local player = _G.PlayerFrame
    return player ~= nil and player.SetAlpha ~= nil
end

local function over(region)
    return region and region.IsVisible and region:IsVisible() and ns.IsTrue(region:IsMouseOver())
end

-- Whether the mouse is over the frame, one of its shown children (the pet frame, the target of
-- target, the cast bar), or one of the target's aura buttons, which sit below its box.
local function mouseOver(entry, frame)
    if ns.IsTrue(frame:IsMouseOver()) then
        return true
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if over(child) then
            return true
        end
    end
    if entry.key == "target" then
        -- Blizzard's parentKeys, read only.
        local content = frame.TargetFrameContent
        local contextual = content and content.TargetFrameContentContextual
        local auras = contextual and contextual.Auras
        if auras and auras.GetChildren and auras:IsVisible() then
            for _, aura in ipairs({ auras:GetChildren() }) do
                if over(aura) then
                    return true
                end
            end
        end
    end
    return false
end

-- Whether the player's health or mana is known to be below full. A secret value counts as full.
local function hurt()
    local health, most = UnitHealth("player"), UnitHealthMax("player")
    if ns.IsNumber(health) and ns.IsNumber(most) and health < most then
        return true
    end
    local mana, full = UnitPower("player", MANA), UnitPowerMax("player", MANA)
    return ns.IsNumber(mana) and ns.IsNumber(full) and full > 0 and mana < full
end

local function hidden()
    return (module.db.alpha or 0) / 100
end

-- Step curves for UnitPowerPercent, by the alpha at full mana in twentieths (the Hidden Opacity
-- slider's steps, and fine enough for a fade): false where this client has no curves.
local manaCurves = {}
local curvesFailed = false -- UnitPowerPercent or SetAlpha refused a curve once; numbers from then on

local function manaCurve(full)
    local step = floor(full * 20 + 0.5)
    local curve = manaCurves[step]
    if curve == nil then
        curve = ns.HealthStepCurve(1, step / 20) or false
        manaCurves[step] = curve
    end
    return curve or nil
end

-- Whether the player frame's alpha goes through mana: Show When Hurt is on and the player has
-- mana (a readable max above 0, which a Warrior's or Rogue's isn't).
local function watchesMana(entry)
    if entry.key ~= "player" or curvesFailed or not UnitPowerPercent or not module.db.hurt then
        return false
    end
    local most = UnitPowerMax("player", MANA)
    return ns.IsNumber(most) and most > 0
end

local function setManaAlpha(frame, curve)
    frame:SetAlpha(UnitPowerPercent("player", MANA, false, curve))
end

-- Gives a frame `value`, or for the player frame watching mana, 1 while mana isn't full.
local function show(entry, frame, value)
    if value < 1 and watchesMana(entry) then
        local curve = manaCurve(value)
        if curve then
            if pcall(setManaAlpha, frame, curve) then
                return
            end
            curvesFailed = true
        end
    end
    frame:SetAlpha(value)
end

local function wanted(entry, frame)
    local db = module.db
    return ns.EditMode.IsActive() or ns.Gamepad.On()
        or (db.combat and InCombatLockdown())
        or (entry.key == "player" and db.hurt and hurt())
        or mouseOver(entry, frame)
end

local function set(entry, value)
    entry.alpha = value
    local frame = entry.frame()
    if frame and saved[frame] ~= nil then
        show(entry, frame, value)
    end
end

local function onFade(self, elapsed)
    local moving = false
    for _, entry in ipairs(frames) do
        local alpha, goal = entry.alpha, entry.goal
        if alpha ~= goal then
            local step = elapsed / (goal > alpha and FADE_IN or FADE_OUT)
            if goal > alpha then
                set(entry, alpha + step < goal and alpha + step or goal)
            else
                set(entry, alpha - step > goal and alpha - step or goal)
            end
            moving = moving or entry.alpha ~= goal
        end
    end
    if not moving then
        self:Hide()
    end
end

local function fadeTo(entry, value)
    if entry.goal ~= value then
        entry.goal = value
        if entry.alpha ~= value then
            fader:Show()
        end
    end
end

local function poll()
    for _, entry in ipairs(frames) do
        local frame = entry.frame()
        if frame and saved[frame] ~= nil and frame:IsVisible() then
            if wanted(entry, frame) then
                entry.away = 0
                fadeTo(entry, 1)
            else
                entry.away = entry.away + POLL
                if entry.away >= HOLD then
                    fadeTo(entry, hidden())
                end
            end
            -- Between fades, mana's curve is read again here, as often as the mouse is.
            if entry.alpha == entry.goal and entry.alpha < 1 and watchesMana(entry) then
                show(entry, frame, entry.alpha)
            end
        end
    end
end

-- Gives a frame its alpha from before and lets it go.
local function release(entry)
    local frame = entry.frame()
    if frame and saved[frame] ~= nil then
        frame:SetAlpha(saved[frame])
        saved[frame] = nil
    end
    entry.alpha, entry.goal, entry.away = 1, 1, HOLD
end

-- Takes the frames whose options are on, straight to where each should be, without a fade first.
local function apply()
    for _, entry in ipairs(frames) do
        local frame = entry.frame()
        if module.db[entry.key] and frame and frame.SetAlpha then
            if saved[frame] == nil then
                saved[frame] = frame:GetAlpha()
            end
            local shown = wanted(entry, frame)
            local value = shown and 1 or hidden()
            entry.alpha, entry.goal, entry.away = value, value, shown and 0 or HOLD
            show(entry, frame, value)
        else
            release(entry)
        end
    end
end

function module:OnEnable()
    if not watcher then
        watcher = ns.Frames.Watcher(self, POLL, poll)
        fader = CreateFrame("Frame")
        fader:Hide()
        fader:SetScript("OnUpdate", ns.Profiler.Wrap(self, onFade))
    end
    apply()
    watcher:Show()
end

function module:OnDisable()
    watcher:Hide()
    fader:Hide()
    for _, entry in ipairs(frames) do
        release(entry)
    end
end

function module:OnOptionChanged()
    if self.enabled and fader then
        fader:Hide()
        apply()
    end
end
