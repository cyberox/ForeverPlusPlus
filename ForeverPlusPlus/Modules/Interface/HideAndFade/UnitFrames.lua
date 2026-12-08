-- Hide and Fade's Hide Unit Frames (a module of its own, HideUnitFrames, up to 1.10.0): Blizzard's
-- player and target frames out of sight until the mouse is over them, fading in and out, for a
-- player who watches the personal resource display and nameplates instead. Asked for on GitHub
-- (#62), after Hide Bag and Menu Bars.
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
-- bring it back.
--
-- Show with a Target is Fade Action Bars' option of that name, so frames and bars can be set to
-- show by the same rules (asked for by a tester, 2026-12-07). The poll reads it, as it does the
-- mouse; no event is needed.
--
-- Show When Hurt compares health when it reads. A player reported the frame hiding while hurt out
-- of combat (GitHub #73), so health looks to be secret there too, as mana is; then the player
-- frame's alpha goes through a step curve the client evaluates (UnitHealthPercent), as a secret
-- power's does below.
--
-- Show for Mana, Rage, or Energy shows the player frame while a power is away from where it
-- rests: mana or energy below full, or any rage. A Druid's mana counts in every form, beside the
-- form's own rage or energy. The player's own mana is secret even out of combat on Forever
-- (docs/forever-api.md), so Lua can't tell whether it's full. A power that reads is compared
-- here; for one that's secret, the player frame's alpha goes through a step curve the client
-- evaluates (UnitPowerPercent): 1 away from rest, and the alpha we'd give it otherwise at rest. A
-- fade below 1 then never dims a frame the power is keeping shown. One alpha takes one curve, so
-- with two secret powers (a Druid in a form) mana's is the one used. Asked for on GitHub (#73).
--
-- Secret health and a secret power are two curves for the one alpha, and nothing an addon may
-- call joins two secrets (a curve's points can't be secret from addon code). So which one the
-- alpha follows goes by which is changing: UNIT_HEALTH and the power events come while each
-- regenerates and stop once it rests. Health changing alone: health's curve. Both changing: the
-- frame is shown outright. Otherwise the power's, as before.
local _, ns = ...

local _G, ipairs, setmetatable, pcall, floor = _G, ipairs, setmetatable, pcall, math.floor
local CreateFrame, InCombatLockdown, GetTime, UnitExists = CreateFrame, InCombatLockdown, GetTime, UnitExists
local UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax = UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax
local UnitPowerPercent, UnitPowerType, UnitHealthPercent = UnitPowerPercent, UnitPowerType, UnitHealthPercent

local L = ns.L

local module = ns.modules.HideAndFade:NewPart({
    key = "unitFrames", name = L.HIDEFRAMES_TITLE, description = L.HIDEUNITFRAMES_DESC,
    section = L.HIDEFRAMES_TITLE, added = "1.10.0",
}, {
    unitFrames = false,
    unitPlayer = true,
    unitTarget = true,
    unitCombat = true, -- shown all through a fight
    unitWithTarget = false, -- shown while there's a target, as Fade Action Bars' Show with a Target
    unitHurt = true, -- the player frame shown while health isn't full
    unitPower = true, -- and while mana or energy isn't full, or there's any rage
    unitAlpha = 0, -- percent of a hidden frame that still shows
})
-- Show When Hurt's limit is always there: in combat the game can keep health from addons.
module.notice = { text = L.HIDEUNITFRAMES_NOTICE, description = L.HIDEUNITFRAMES_NOTICE_DESC }

module:AddOptions({
    { key = "unitPlayer", name = L.HIDEUNITFRAMES_PLAYER, description = L.HIDEUNITFRAMES_PLAYER_DESC },
    { key = "unitTarget", name = L.HIDEUNITFRAMES_TARGET, description = L.HIDEUNITFRAMES_TARGET_DESC },
    { key = "unitCombat", name = L.HIDEUNITFRAMES_COMBAT, description = L.HIDEUNITFRAMES_COMBAT_DESC },
    { key = "unitWithTarget", name = L.HIDEUNITFRAMES_WITHTARGET, description = L.HIDEUNITFRAMES_WITHTARGET_DESC,
        added = "2.0.0" },
    { key = "unitHurt", name = L.HIDEUNITFRAMES_HURT, description = L.HIDEUNITFRAMES_HURT_DESC,
        requires = "unitPlayer" },
    { key = "unitPower", name = L.HIDEUNITFRAMES_POWER, description = L.HIDEUNITFRAMES_POWER_DESC,
        requires = "unitPlayer", added = "2.0.0" },
    ns.Frames.OpacityOption("unitAlpha", { name = L.HIDEUNITFRAMES_ALPHA,
        description = L.HIDEUNITFRAMES_ALPHA_DESC, min = 0, max = 90 }),
})

-- Seconds to fade in and out, and to wait after the mouse leaves or the fight ends, as Hide Damage
-- Meter does.
local FADE_IN, FADE_OUT, HOLD = 0.15, 0.2, 1
local POLL = 0.1 -- seconds between looks at where the mouse is
local RECENT = 3 -- seconds health or a power counts as changing after its last event (a regen tick is 2)
local HEALTH, BOTH = -1, -2 -- what the alpha follows, beside a power's number (0 and up)
local POWERS = Enum and Enum.PowerType or {}
local MANA = POWERS.Mana or 0
-- The powers that count, and whether each rests at empty (rage) or at full.
local EMPTY = { [MANA] = false, [POWERS.Energy or 3] = false, [POWERS.Rage or 1] = true }

-- The two frames, by the option that hides each. `alpha` is where it is now, `goal` where it's
-- fading to, and `away` how long it has had no reason to show.
local frames = {
    { key = "unitPlayer", frame = function() return _G.PlayerFrame end },
    { key = "unitTarget", frame = function() return _G.TargetFrame end },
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
    if entry.key == "unitTarget" then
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

-- Whether the player's health is known to be below full. A secret value counts as full here, and
-- goes through a curve instead.
local function hurt()
    local health, most = UnitHealth("player"), UnitHealthMax("player")
    return ns.IsNumber(health) and ns.IsNumber(most) and health < most
end

local function healthSecret()
    return not (ns.IsNumber(UnitHealth("player")) and ns.IsNumber(UnitHealthMax("player")))
end

-- When the player's health and power last changed (GetTime), from their events.
local healthAt, powerAt = -RECENT, -RECENT

local function onHealth()
    healthAt = GetTime()
end

local function onPower()
    powerAt = GetTime()
end

-- The powers that count now: mana when the player has any (a readable max above 0, which a
-- Warrior's or Rogue's isn't), and the bar's own when that's rage or energy.
local function powers()
    local most = UnitPowerMax("player", MANA)
    local mana = ns.IsNumber(most) and most > 0 and MANA or nil
    local own = UnitPowerType and UnitPowerType("player")
    if not ns.IsNumber(own) or own == MANA or EMPTY[own] == nil then
        own = nil
    end
    return mana, own
end

-- Whether a power is away from where it rests, or nil when it's secret.
local function away(kind)
    local now, most = UnitPower("player", kind), UnitPowerMax("player", kind)
    if ns.IsNumber(now) and ns.IsNumber(most) then
        if EMPTY[kind] then
            return now > 0
        end
        return most > 0 and now < most
    end
    return nil
end

-- Whether a power that reads is away from rest. A secret one goes through a curve instead.
local function powerAway()
    local mana, own = powers()
    return (mana ~= nil and away(mana) == true) or (own ~= nil and away(own) == true)
end

local function hidden()
    return (module.db.unitAlpha or 0) / 100
end

-- Step curves for UnitPowerPercent, by where the power rests and the alpha at rest in twentieths
-- (the Hidden Opacity slider's steps, and fine enough for a fade): false where this client has no
-- curves.
local curves = { [true] = {}, [false] = {} }
local curvesFailed = false -- UnitPowerPercent or SetAlpha refused a curve once; numbers from then on

local function restCurve(kind, rest)
    local empty = EMPTY[kind] or false -- health rests at full
    local step = floor(rest * 20 + 0.5)
    local curve = curves[empty][step]
    if curve == nil then
        if empty then
            curve = ns.EmptyStepCurve(step / 20, 1) or false
        else
            curve = ns.HealthStepCurve(1, step / 20) or false
        end
        curves[empty][step] = curve
    end
    return curve or nil
end

-- The power the player frame's alpha goes through: the first that counts now and is secret, mana
-- before the bar's own. Nil when the option is off or every one reads.
local function secretPower()
    if not UnitPowerPercent or not module.db.unitPower then
        return nil
    end
    local mana, own = powers()
    if mana ~= nil and away(mana) == nil then
        return mana
    end
    if own ~= nil and away(own) == nil then
        return own
    end
    return nil
end

-- What the player frame's alpha follows while it would be hidden: a secret power's number, HEALTH
-- for secret health, BOTH while both are changing, or nil when nothing that counts is secret.
local function secretDriver(entry)
    if entry.key ~= "unitPlayer" or curvesFailed then
        return nil
    end
    local power = secretPower()
    if not (module.db.unitHurt and UnitHealthPercent and healthSecret()) then
        return power
    end
    if power == nil then
        return HEALTH
    end
    local now = GetTime()
    if now - healthAt < RECENT then
        return now - powerAt < RECENT and BOTH or HEALTH
    end
    return power
end

local function setPowerAlpha(frame, kind, curve)
    if kind == HEALTH then
        frame:SetAlpha(UnitHealthPercent("player", true, curve))
    else
        frame:SetAlpha(UnitPowerPercent("player", kind, false, curve))
    end
end

-- Gives a frame `value`, or for the player frame watching secret health or a secret power, 1
-- while that is away from rest.
local function show(entry, frame, value)
    local kind = value < 1 and secretDriver(entry)
    if kind == BOTH then
        frame:SetAlpha(1)
        return
    end
    if kind then
        local curve = restCurve(kind, value)
        if curve then
            if pcall(setPowerAlpha, frame, kind, curve) then
                return
            end
            curvesFailed = true
        end
    end
    frame:SetAlpha(value)
end

-- Whether a frame shows, by the options and what's so: `forced` (Edit Mode, a controller), in
-- combat, with a target, the player hurt or with a power away from rest, the mouse over it. The
-- real frames and the Settings page's sample both go by this.
local function shows(key, forced, combat, target, isHurt, power, mouse)
    local db = module.db
    return (forced or mouse or (db.unitCombat and combat) or (db.unitWithTarget and target)
        or (key == "unitPlayer" and ((db.unitHurt and isHurt) or (db.unitPower and power)))) and true or false
end

local function wanted(entry, frame)
    -- A target that may be there counts, as Fade Action Bars' does: the frame showing for nothing
    -- costs less than missing one.
    return shows(entry.key, ns.EditMode.IsActive() or ns.Gamepad.On(), InCombatLockdown(),
        ns.IsTrueOrSecret(UnitExists("target")), hurt(), powerAway(), mouseOver(entry, frame))
end

-- The sample player and target frames, hidden and shown as the real ones would be in the
-- sample's situations: in combat, hurt and short of mana, the mouse over one. Picking the part
-- puts the sample out of combat at full health and mana, where the frames fade.
module.preview = {
    stage = "unitframes",
    situations = { "combat", "full" },
    show = { combat = false, full = true },
    paint = function(stage, on)
        -- On Hide and Fade's page only: another module's page keeps the frames it draws on.
        on = on and stage.page == ns.modules.HideAndFade
        for _, entry in ipairs(frames) do
            local sample = entry.key == "unitPlayer" and stage.player or stage.target
            local shown = not (on and module.db[entry.key])
                or shows(entry.key, false, stage.situation.combat, true, not stage.full, not stage.full,
                    stage.hovered == sample)
            sample:SetAlpha(shown and 1 or hidden())
        end
    end,
}

-- The player and target frames on Hide and Fade's sketch of the screen, by the same rule. The
-- sketch's player is at full health and power, with no target, as Fade Action Bars' sketch has.
local SKETCH = { unitPlayer = "player", unitTarget = "target" }
module.module.internal.sketch.unitFrames = function(stage, on)
    for _, entry in ipairs(frames) do
        local key = SKETCH[entry.key]
        if on and module.db[entry.key]
            and not shows(entry.key, false, stage.situation.combat, false, false, false, stage.Over(key)) then
            stage.Fade(key, hidden())
        end
    end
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
            -- Between fades, a secret's curve is read again here, as often as the mouse is.
            if entry.alpha == entry.goal and entry.alpha < 1 and secretDriver(entry) then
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
    self:OnUnit("UNIT_HEALTH", { "player" }, onHealth)
    self:OnUnit("UNIT_POWER_UPDATE", { "player" }, onPower)
    if ns.HasEvent("UNIT_POWER_FREQUENT") then
        self:OnUnit("UNIT_POWER_FREQUENT", { "player" }, onPower)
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
