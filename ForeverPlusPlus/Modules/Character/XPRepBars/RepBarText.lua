-- XP and Reputation Bars' Reputation Bar Text (a module of its own, RepBarText, up to 1.10.0): the
-- reputation bar shows its numbers all the time, not only under the
-- mouse, with the percent and your standing, and gets a tooltip, which Blizzard's has none of.
-- Done as XP Bar Text does it: Blizzard's bar text's frame is hidden and a font string of ours,
-- in the same font and spot, shows ours instead. Each status bar container (Edit Mode's two) has
-- its own reputation bar, so both get one. The bars come from Blizzard_StatusTrackingBar
-- (Shared/ReputationBar.lua, Forever build 70938).
--
-- Watch Faction You Gain With moves the bar to the faction whose reputation last went up.
local _, ns = ...

local ipairs, floor, format, wipe, type, pcall = ipairs, math.floor, string.format, wipe, type, pcall
local GetTime, GameTooltip, InCombatLockdown = GetTime, GameTooltip, InCombatLockdown
local C_Reputation, C_GossipInfo = C_Reputation, C_GossipInfo

local L = ns.L
local isNumber = ns.IsNumber
local number = ns.Text.Number

local module = ns.modules.XPRepBars:NewPart({
    key = "repText", name = L.REPBARTEXT_TITLE, description = L.REPBARTEXT_DESC,
    section = L.REPBARTEXT_TITLE,
}, {
    repAlways = true, -- false: only while the mouse is over the bar, like Blizzard's
    repPercent = true,
    standing = true,
    repRate = false,
    repTooltip = true,
    autoWatch = false,
    repClick = false, --a click on the bar opens the Reputation tab at the watched faction
    repSolid = false, -- no divider lines over the bar
    repOutline = "global", -- the bar's text: ns.Fonts.GLOBAL, Text Style's, else its own
    repSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.presets = { developer = { options = { repSolid = true } } } -- Solid Bar
module.added = "1.8.0"

module:AddOptions(ns.Options({
    { key = "autoWatch", name = L.REPBARTEXT_AUTO_WATCH, description = L.REPBARTEXT_AUTO_WATCH_DESC },
    { key = "repClick", name = L.REPBARTEXT_CLICK, description = L.REPBARTEXT_CLICK_DESC, added = "2.0.0" },
    -- The same sections as XP Bar Text's.
    { key = "repAlways", name = L.REPBARTEXT_ALWAYS, description = L.REPBARTEXT_ALWAYS_DESC,
        section = L.SECTION_TEXT },
    { key = "repPercent", name = L.REPBARTEXT_PERCENT, description = L.REPBARTEXT_PERCENT_DESC,
        section = L.SECTION_TEXT },
    { key = "standing", name = L.REPBARTEXT_STANDING, description = L.REPBARTEXT_STANDING_DESC,
        section = L.SECTION_TEXT },
    { key = "repRate", name = L.REPBARTEXT_RATE, description = L.REPBARTEXT_RATE_DESC,
        section = L.SECTION_TEXT },
    ns.Fonts.TextOptions("rep", { section = L.SECTION_TEXT, added = "2.0.0" }),
    { key = "repTooltip", name = L.REPBARTEXT_TOOLTIP, description = L.REPBARTEXT_TOOLTIP_DESC,
        section = L.SECTION_BAR_TOOLTIP },
    ns.StatusBars.SolidOption({ key = "repSolid", section = L.SECTION_BAR_TOOLTIP }),
}))
ns.StatusBars.Solid(module, "Reputation", "repSolid")

local ADDON = "Blizzard_StatusTrackingBar"
local EXALTED = 8 -- the last standing (Blizzard's MAX_REPUTATION_REACTION)
local RATE_AFTER = 60 -- seconds of watching a faction before its pace shows

-- Blizzard's reputation bars, once found, and each one's font string of ours (StatusBars.Texts).
local bars, texts = {}, {}

-- "Friendly", in the player's gender where the language has two.
local function standingName(reaction)
    local key = "FACTION_STANDING_LABEL" .. reaction
    return GetText and GetText(key, UnitSex("player")) or _G[key]
end

-- Whether the faction counts some other way than the eight standings (paragon, renown, a
-- friendship): Mainline's kinds, which Forever isn't known to have. Blizzard's own text stays.
local function special(id)
    if C_Reputation.IsFactionParagonForCurrentPlayer and C_Reputation.IsFactionParagonForCurrentPlayer(id) then
        return true
    end
    if C_Reputation.IsMajorFaction and C_Reputation.IsMajorFaction(id) then
        return true
    end
    local friend = C_GossipInfo and C_GossipInfo.GetFriendshipReputation
        and C_GossipInfo.GetFriendshipReputation(id)
    local friendID = friend and friend.friendshipFactionID
    return isNumber(friendID) and friendID > 0
end

-- The watched faction: its ID, name, standing (1 to 8), how far into the standing you are
-- (`value` of `max`), and your reputation in all (`total`). Nil with none watched, one counted
-- another way, or values that can't be read.
local function read()
    -- Probe: C_Reputation is Mainline's.
    local data = C_Reputation and C_Reputation.GetWatchedFactionData
        and C_Reputation.GetWatchedFactionData()
    if not data then
        return nil
    end
    local id, reaction = data.factionID, data.reaction
    local low, high, total = data.currentReactionThreshold, data.nextReactionThreshold, data.currentStanding
    if not (isNumber(id) and id ~= 0 and ns.IsText(data.name, true) and isNumber(reaction)
        and isNumber(low) and isNumber(high) and isNumber(total)) or special(id) then
        return nil
    end
    return {
        id = id, name = data.name, reaction = reaction, total = total,
        value = total - low, max = high - low,
        capped = reaction >= EXALTED or high <= low,
    }
end

-- "2,100 (42%)", or just the number with Percent off.
local function amount(n, max)
    if module.db.repPercent and max > 0 then
        return format(L.REPBARTEXT_AMOUNT, number(n), floor(n / max * 100))
    end
    return number(n)
end

-- The session ----------------------------------------------------------------------------------

-- Each faction's reputation when it was first seen and when that was, for what this session
-- gained and at what pace. Not saved.
local session = {} -- faction ID -> { start = time, first = reputation }

local function note(id, total)
    if not session[id] then
        session[id] = { start = GetTime(), first = total }
    end
end

-- What the session gained with the faction, and that per hour (nil in its first minute and with
-- nothing gained).
local function pace(info)
    local seen = session[info.id]
    if not seen then
        return 0, nil
    end
    local gained = info.total - seen.first
    local elapsed = GetTime() - seen.start
    if elapsed < RATE_AFTER or gained <= 0 then
        return gained, nil
    end
    return gained, gained / elapsed * 3600
end

-- Watch Faction You Gain With ------------------------------------------------------------------

local known = {} -- faction ID -> its reputation at the last look

-- Walks the reputation list and gives the faction that went up the most since the last look, or
-- nil. A faction under a collapsed header isn't in the list, so it isn't seen.
local function gainedWith()
    if not (C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then
        return nil
    end
    local best, bestGain
    for index = 1, (C_Reputation.GetNumFactions()) do
        local data = C_Reputation.GetFactionDataByIndex(index)
        local id, total = data and data.factionID, data and data.currentStanding
        if isNumber(id) and id ~= 0 and isNumber(total) and (not data.isHeader or data.isHeaderWithRep) then
            local old = known[id]
            known[id] = total
            if old and total > old then
                -- The session counts from before this gain, not after it.
                note(id, old)
                if not bestGain or total - old > bestGain then
                    best, bestGain = id, total - old
                end
            end
        end
    end
    return best
end

-- The text and tooltip -------------------------------------------------------------------------

-- The watched faction with what the session gained and its pace (`gained`, `rate`): what the text
-- and tooltip are drawn from, as the made-up faction on the module's page is.
local function liveInfo()
    local info = read()
    if info then
        info.gained, info.rate = pace(info)
    end
    return info
end

-- Our text for the bar.
local function barText(info)
    local db = module.db
    local text = info.name
    local standing = db.standing and standingName(info.reaction)
    if standing then
        text = format(L.REPBARTEXT_NAME_STANDING, text, standing)
    end
    if info.capped then
        return text
    end
    text = format(L.REPBARTEXT_REP, text, number(info.value), number(info.max))
    if db.repPercent then
        text = format(L.REPBARTEXT_WITH_PERCENT, text, floor(info.value / info.max * 100))
    end
    local rate = info.rate
    local nextName = db.repRate and rate and standingName(info.reaction + 1)
    if nextName then
        text = text .. "    " .. format(L.REPBARTEXT_RATE_TEXT, number(floor(rate)),
            ns.Text.Clock((info.max - info.value) / rate * 3600), nextName)
    end
    return text
end

-- Blizzard's bar has a tooltip only for a paragon reward, so this one is ours alone: the
-- standing, what's left to the next, and what the session gained and at what pace.
local function fillTooltip(bar, info)
    GameTooltip_SetDefaultAnchor(GameTooltip, bar)
    GameTooltip:SetText(info.name, 1, 1, 1)
    local function line(label, value)
        GameTooltip:AddDoubleLine(label, value, 1, 1, 1, 1, 1, 1)
    end
    local standing = standingName(info.reaction)
    if standing then
        line(L.REPBARTEXT_TIP_STANDING, standing)
    end
    local nextName = not info.capped and standingName(info.reaction + 1)
    if nextName then
        line(format(L.REPBARTEXT_TIP_LEFT, nextName), amount(info.max - info.value, info.max))
    end
    local gained, rate = info.gained, info.rate
    if gained ~= 0 then
        local sign = gained > 0 and "+" or "-"
        line(L.REPBARTEXT_TIP_SESSION, sign .. number(gained > 0 and gained or -gained))
    end
    if rate then
        line(L.REPBARTEXT_TIP_RATE, number(floor(rate)))
        if nextName then
            line(format(L.REPBARTEXT_TIP_TIME, nextName),
                ns.Text.Clock((info.max - info.value) / rate * 3600))
        end
    end
    GameTooltip:Show()
end

-- Click to Open Reputation: a left click on the bar opens the character window's Reputation tab
-- and scrolls its list to the watched faction (asked for by xh43k, 2026-12-03). Out of combat
-- only, since it's Blizzard's own function that opens the window. Unverified in game: that the
-- bar takes clicks (it takes the mouse for its text), and that the list's rows carry `factionID`
-- (Mainline's ReputationFrame.ScrollBox); without it the tab opens where it was.
local function onClick(_, button)
    if not module.db.repClick or button ~= "LeftButton" or InCombatLockdown() then
        return
    end
    local toggle, frame = _G.ToggleCharacter, _G.ReputationFrame
    if not toggle then
        return
    end
    if not (frame and frame:IsVisible()) then
        toggle("ReputationFrame")
        frame = _G.ReputationFrame
    end
    local data = C_Reputation and C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
    local id = data and data.factionID
    local box = frame and frame.ScrollBox
    if isNumber(id) and box and box.ScrollToElementDataByPredicate then
        pcall(box.ScrollToElementDataByPredicate, box, function(row)
            return type(row) == "table" and row.factionID == id
        end)
    end
end

local function showTooltip(bar)
    local info = module.db.repTooltip and liveInfo()
    if info then
        fillTooltip(bar, info)
    end
end

local function hideTooltip(bar)
    if GameTooltip:GetOwner() == bar then
        GameTooltip:Hide()
    end
end

local sampleTexts = setmetatable({}, { __mode = "k" }) -- a sample bar on our page -> our font string

-- Draws a bar's text from `info`. With nil (the module off, or nothing of ours to show) ours goes
-- and Blizzard's own text stays.
local function draw(bar, info)
    local ours = texts[bar] or sampleTexts[bar]
    if not ours then
        return
    end
    if not info then
        ours:Hide()
        bar.OverlayFrame:Show()
        return
    end
    bar.OverlayFrame:Hide()
    ns.Fonts.Apply(ours, nil, nil, module.db.repOutline, module.db.repSmooth)
    ours:SetText(barText(info))
    ours:SetShown(module.db.repAlways or (bar.ShouldBarTextBeDisplayed
        and bar:ShouldBarTextBeDisplayed()) or false)
end

local function update(bar)
    local info = module.enabled and liveInfo() or nil
    draw(bar, info)
    if info and texts[bar] then
        note(info.id, info.total)
    end
end

-- The sample reputation bar on the module's page, drawn as the real ones are from the stage's
-- made-up faction.
local function sampleTooltip(bar)
    fillTooltip(bar, ns.Previews.STATUS.reputation)
end

module.preview = {
    stage = "statusbar",
    paint = function(stage, on)
        local bar = stage.reputation
        sampleTexts[bar] = sampleTexts[bar] or ns.StatusBars.NewText(bar, true)
        draw(bar, on and ns.Previews.STATUS.reputation or nil)
        if on then
            ns.StatusBars.FitSample(stage, sampleTexts[bar])
        end
        ns.StatusBars.SampleSolid(module, bar, on)
        bar.tooltip = on and module.db.repTooltip and sampleTooltip or nil
    end,
}

local function updateAll()
    for _, bar in ipairs(bars) do
        update(bar)
    end
end
ns.Fonts.Follow(module, updateAll)

-- UPDATE_FACTION often comes several times for one gain: look once, a frame later.
local function onFaction()
    local id = module.db.autoWatch and gainedWith()
    if id and C_Reputation.SetWatchedFactionByID then
        local watched = C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
        if not (watched and watched.factionID == id) then
            -- Blizzard's bars follow by themselves, and update() comes from their own Update.
            C_Reputation.SetWatchedFactionByID(id)
        end
    end
    updateAll()
end
local onFactionSoon = ns.Frames.Coalesce(onFaction, nil, module)

-- The pace on the bar drifts down while no reputation comes in, and first shows a minute in:
-- redrawn each minute while it's on, not only when reputation changes.
local rateTimer = ns.Frames.Timer(module)
local function tickRate()
    if module.db.repRate then
        updateAll()
        rateTimer:Start(60, tickRate)
    else
        rateTimer:Cancel()
    end
end

-- Finds each container's reputation bar and gives it our text, once.
local function setUp()
    if not module.enabled then
        return
    end
    local found, made = ns.StatusBars.Texts("Reputation")
    if not found then
        return
    end
    bars, texts = found, made
    for _, bar in ipairs(bars) do
        -- Blizzard sets its text in Update and on mouseover, and shows it on mouseover.
        module:Hook(bar, "Update", update)
        module:Hook(bar, "UpdateCurrentText", update)
        module:Hook(bar, "UpdateTextVisibility", update)
        module:HookScript(bar, "OnEnter", showTooltip)
        module:HookScript(bar, "OnLeave", hideTooltip)
        module:HookScript(bar, "OnMouseUp", onClick)
    end
    updateAll()
    ns.StatusBars.Refresh()
end

function module:OnEnable()
    ns.AddOns.WhenLoaded(ADDON, setUp)
    wipe(session)
    wipe(known)
    gainedWith() -- the first look only remembers where each faction stands
    self:On("UPDATE_FACTION", onFactionSoon)
    self:On("PLAYER_ENTERING_WORLD", onFactionSoon)
    tickRate()
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, setUp)
    for _, bar in ipairs(bars) do
        texts[bar]:Hide()
        bar.OverlayFrame:Show()
    end
    ns.StatusBars.Refresh()
end

function module:OnOptionChanged(key)
    if key == "repRate" then
        tickRate()
    elseif key == "autoWatch" then
        -- Start from where each faction stands now, not from an old look.
        wipe(known)
        gainedWith()
    elseif key == "repSolid" then
        ns.StatusBars.Refresh()
    end
    updateAll()
end
