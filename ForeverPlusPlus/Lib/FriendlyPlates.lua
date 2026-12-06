-- Friendly nameplates that always show the unit's name, and the health bar only while it's hurt or
-- in combat (or always, only in combat, or never: the module's Health Bar setting). Built on
-- Blizzard's own nameplates: the bar fades, Blizzard's name hides, and our label (ns.PlateLabel)
-- shows instead. Player Nameplates and NPC Nameplates each run one of these for
-- their own kind of unit:
--
--   local plates = ns.FriendlyPlates.New(module, {
--       players = true,             -- friendly players, or false for friendly NPCs
--       cvars = { { names = { "cvarName", "olderName" }, value = "1" }, ... }, -- value may be fn(db)
--       shows = { "cvarName", "olderName" }, -- the CVar that shows these plates: never set here
--       style = { NameColor = fn, Subtitle = fn, SubtitleColor = fn, icons = bool },
--       -- and optionally style.Name, style.RoleplayIcon and style.OwnsRoleplayIcon (see
--       -- ns.PlateLabel)
--       OnEnable = fn(module), -- optional: more to do when the module turns on
--       OnDisable = fn(module), -- optional: and when it turns off
--       OnOptionChanged = fn(module, key), -- optional: and when an option changes while it's on
--       Skip = fn(unit),       -- optional: true leaves this unit's plate to Blizzard
--       Roleplay = fn(db),     -- optional: true while its settings use Total RP 3's plate data
--   })
--   plates:Refresh() -- after a setting the plates draw from changed
--   plates:Recheck() -- after a setting Skip reads changed
--   plates:ApplyCVars(true) -- after what a CVar's value function reads changed
--
-- In dungeons and raids friendly plates are forbidden to addons: Blizzard draws its own there
-- (FORBIDDEN_NAME_PLATE_UNIT_ADDED, never seen by ns.Nameplates), from the same CVars, so a CVar
-- set here still reaches them, but nothing else does.
--
-- Whether the plates show at all (`shows`: Show Friendly Nameplates, Friendly NPC Nameplates) is
-- the player's, set with the game's own keys and options: the module draws on them while they're
-- shown, and its notice offers to turn them on. Up to 1.10.0 the modules set it to 1 at every
-- turning on, so a login turned back on plates the player had turned off; the value they kept
-- from then is let go (ns.CVars.Forget, Release), never put back over the player's choice since.
--
-- New gives the module its OnEnable, OnDisable and OnOptionChanged (unless it has its own
-- OnDisable or OnOptionChanged). The module's defaults go through FriendlyPlates.Defaults, which
-- adds the settings these plates read (healthBar, level, levelFrame, levelSize, buffs, nameSize,
-- centerLine, and `saved` for the CVars). FriendlyPlates.Options puts the General options at the
-- top of the module's list.
local _, ns = ...

local pairs, ipairs, setmetatable, hooksecurefunc, type = pairs, ipairs, setmetatable, hooksecurefunc, type
local getmetatable, next, wipe = getmetatable, next, wipe
local CreateFrame, C_Timer = CreateFrame, C_Timer
local UnitIsPlayer, UnitIsFriend, UnitIsUnit = UnitIsPlayer, UnitIsFriend, UnitIsUnit
local UnitAffectingCombat, UnitHealthPercent = UnitAffectingCombat, UnitHealthPercent
local UnitHealth, UnitHealthMax, pcall, max, floor = UnitHealth, UnitHealthMax, pcall, math.max, math.floor

local readable = ns.IsReadable
local Nameplates, PlateLabel = ns.Nameplates, ns.PlateLabel

local FriendlyPlates = {}
ns.FriendlyPlates = FriendlyPlates

local Plates = {}
local active = {} -- the plates of modules that are on -> true
Plates.__index = Plates

local weak = { __mode = "k" }
-- Blizzard name font string -> { plates, unit } while one of ours shows on its plate
local mirrored = setmetatable({}, weak)
local hookedNames = setmetatable({}, weak)
local curve -- health fraction -> alpha: 1 below full health, 0 at full
local inverse -- the opposite: 0 below full health, 1 at full

local EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_FLAGS", "UNIT_NAME_UPDATE", "UNIT_LEVEL" }
-- When a group, friend (Battle.net ones too), or guild changes, so the icons and colors follow.
local SOCIAL_EVENTS = { "GROUP_ROSTER_UPDATE", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED",
    "BN_FRIEND_LIST_SIZE_CHANGED", "PLAYER_GUILD_UPDATE" }

local hasEvent = ns.HasEvent

-- Blizzard sets the name text (with surname) itself; our label copies it and lays itself out
-- again as it changes.
local function onNameSet(fontString)
    local entry = mirrored[fontString]
    if entry then
        entry[1]:Layout(entry[2])
    end
end

-- A color set with an alpha sets the font string's alpha too, which shows a name we hid. Blizzard
-- sets three numbers, but Total RP 3 (Modules/NamePlates/NamePlatesBlizzard.lua) puts the name's
-- color back with the alpha it read before we hid it, whenever it updates a plate.
local function onNameColored(fontString)
    if mirrored[fontString] then
        fontString:SetAlpha(0)
    end
end

local sharedHooked

-- Total RP 3 calls the widget's own method off its metatable, past any hook on the font string
-- itself, so these hooks go on the methods every font string shares: the color, and the text,
-- which it sets to the name with its out of character mark, for our label to copy. Only with
-- Total RP 3 loaded (probe: its global), since that's the one addon known to do it; each costs a
-- table lookup for every font string colored or written.
local function hookShared(name)
    if sharedHooked or not _G.TRP3_BlizzardNamePlates then
        return
    end
    local meta = getmetatable(name)
    local methods = meta and meta.__index
    if type(methods) == "table" and methods.SetVertexColor and methods.SetText then
        sharedHooked = true
        hooksecurefunc(methods, "SetVertexColor", onNameColored)
        hooksecurefunc(methods, "SetText", onNameSet)
    end
end

-- Total RP 3 ------------------------------------------------------------------------------------
-- What Total RP 3 works out for a unit's plate (the roleplay name, its out of character mark, the
-- profile's color and icon) comes from its nameplate core, TRP3_NamePlates, which tells whoever
-- listens each time a plate's data changes: the way its own Plater and Platynator support get it
-- (Modules/NamePlates/NamePlatesCore.lua, 3.5.5). So ours works with its Blizzard Nameplates
-- module off, which players turn off for the errors it gives on Forever. The core is marked
-- private there, so everything read from it is probed, and its calls go through pcall.
local roleplay = {} -- unit -> its display info, as last told
local roleplayUsers = {} -- the plates that want it -> true
local listening = false
local listener = {}

local function roleplayCore()
    local core = _G.TRP3_NamePlates
    return type(core) == "table" and core.RegisterCallback and core.UnregisterCallback and core or nil
end

-- Called by the core, as it calls its own listeners: (event, nameplate, unit, display info).
function listener:OnNamePlateDataUpdated(_, _, unit, info)
    if type(unit) ~= "string" then
        return
    end
    roleplay[unit] = type(info) == "table" and info or nil
    for plates in pairs(active) do
        if plates.records[unit] then
            plates:Layout(unit)
        end
    end
end

-- Listens while any of our plates wants it, and stops when none does. The core turns itself on
-- for its first listener and tells it about every plate on screen.
local function syncRoleplay()
    local want = next(roleplayUsers) ~= nil
    local core = roleplayCore()
    if want == listening or not core then
        return
    end
    if pcall(want and core.RegisterCallback or core.UnregisterCallback, listener, "OnNamePlateDataUpdated") then
        listening = want
    end
    if not listening then
        wipe(roleplay)
        for plates in pairs(active) do
            plates:Refresh()
        end
    end
end

-- A frame later: Total RP 3 starts itself at login too, and its core can't be listened to before.
local function useRoleplay(plates, on)
    -- Not while the Compatible Addons module's Total RP 3 part is off.
    roleplayUsers[plates] = on and ns.OtherAddons.On("totalRP3") or nil
    C_Timer.After(0, syncRoleplay)
end

---Whether the Total RP 3 addon's nameplate data is here, whatever the Compatible Addons module says
---of it: for that module's part, which says so without the addon.
---@return boolean
function FriendlyPlates.RoleplayInstalled()
    return roleplayCore() ~= nil
end

---Whether the Total RP 3 addon's nameplate data is here and we use it (the Compatible Addons module's
---Total RP 3 part), for an option that needs it.
---@return boolean
function FriendlyPlates.HasRoleplay()
    return ns.OtherAddons.On("totalRP3") and roleplayCore() ~= nil
end

-- The Total RP 3 part turned on or off: each of our plates asks again whether it listens.
ns.OtherAddons.OnChanged(function(key)
    if key == "totalRP3" then
        for plates in pairs(active) do
            plates:SyncRoleplay()
        end
    end
end)

---The name Total RP 3 gives a unit: the one on the player's roleplay profile, as its own name
---settings write it, with its out of character mark where that setting is on. Nil without the
---addon or for a unit it gives no name.
---@param unit string
---@return string? name
function FriendlyPlates.RoleplayName(unit)
    local info = roleplay[unit]
    local name = info and info.name
    if not ns.IsText(name, true) then
        return nil
    end
    local util = _G.TRP3_NamePlatesUtil
    if info.roleplayStatus and type(util) == "table" and util.PrependRoleplayStatusToText then
        local ok, marked = pcall(util.PrependRoleplayStatusToText, name, info.roleplayStatus)
        if ok and ns.IsText(marked, true) then
            name = marked
        end
    end
    return name
end

---The color Total RP 3 gives a unit's name: the one on the player's roleplay profile, where its
---own Name Colors setting is on. Nil without the addon or for a unit it doesn't color.
---@param unit string
---@return number? r
---@return number? g
---@return number? b
function FriendlyPlates.RoleplayColor(unit)
    local info = roleplay[unit]
    local color = info and info.shouldColorName and info.color
    if type(color) == "table" and color.GetRGB then
        return color:GetRGB()
    end
end

---Sets `texture` to the icon Total RP 3 gives a unit's plate: the one on the player's roleplay
---profile, where its own icon setting is on. False without the addon or for a unit it gives no
---icon; the texture is left as it was then.
---@param unit string
---@param texture table a texture of ours
---@return boolean set
function FriendlyPlates.RoleplayIcon(unit, texture)
    local info = roleplay[unit]
    local icon = info and info.icon
    local util = _G.TRP3_IconUtil
    if not (icon and type(util) == "table" and util.SetTextureToIcon) then
        return false
    end
    -- Its own call, so a profile's icon is found the way it finds it (a file or an atlas).
    return pcall(util.SetTextureToIcon, texture, icon) and true or false
end

-- Total RP 3's own icon on a plate (UnitFrame.TRP3_Icon, its texture) hangs off Blizzard's name,
-- which we hide and which sits at the bar's left: hidden while our label draws the icon, and
-- shown again as the plate is given back.
local function fadeRoleplayIcon(record, alpha)
    local theirs = record.frame and record.frame.TRP3_Icon
    if type(theirs) == "table" and theirs.SetAlpha then
        theirs:SetAlpha(alpha)
    end
end

local function hookName(name)
    if not hookedNames[name] then
        hookedNames[name] = true
        hooksecurefunc(name, "SetText", onNameSet)
    end
    hookShared(name)
end

-- Blizzard unit frame -> { plates, unit } while one of ours shows on it
local anchoredFrames = setmetatable({}, weak)
local hookedFrames = setmetatable({}, weak)

-- Blizzard places its plate's parts again (NamePlateUnitFrameMixin:UpdateAnchors, as it sets the
-- plate up, maybe after we took it): what we placed, the raid icon and the buff row, went back to
-- Blizzard's places, so place ours again.
local function onAnchors(frame)
    local entry = anchoredFrames[frame]
    local record = entry and entry[1].records[entry[2]]
    if not record then
        return
    end
    record.raidWhere, record.buffsWhere = nil, "stale"
    entry[1]:PlaceBuffs(entry[2], record.buffsInCombat)
end

local function hookAnchors(frame)
    if not hookedFrames[frame] and frame.UpdateAnchors then
        hookedFrames[frame] = true
        hooksecurefunc(frame, "UpdateAnchors", onAnchors)
    end
end

-- Blizzard's level at the bar's end. Which of the two frames draws the badge players see isn't
-- known yet (LevelFrame alone left it showing), so both fade with the bar.
local function fadeLevel(record, alpha)
    if record.levelFrame then
        record.levelFrame:SetAlpha(alpha)
    end
    if record.levelDiffFrame then
        record.levelDiffFrame:SetAlpha(alpha)
    end
end

-- Blizzard's buff row (UnitFrame.AurasFrame.BuffListFrame) sits beside the bar, to the left of its
-- classification icon, so on a name-only plate it floats far left of the name. There it moves to
-- the module's Buffs setting (`buffs`): above the whole row (level, name, and icons; and above the
-- bar view's name while the bar shows), or beside it past the level, icons, and guild/title line,
-- so it never covers them. Beside, it goes back beside the bar while the bar shows. The buff row
-- sizes itself to its icons.
-- The row is a restricted region: its anchors can be set but never read, so we put back
-- Blizzard's anchor from its XML (Blizzard_NamePlates.xml; Lua never changes it). pcall, so a
-- client that refuses the anchor can't stop the fade around it.
local BUFF_ABOVE_GAP = 6
local BUFF_SIDE_GAP = 4
-- While the bar shows: left of the bar itself, with room between. (Blizzard anchors past the
-- classification icon instead, which sat the row too close; a bigger offset from that icon
-- moved it inward on Forever, so the icon isn't where its XML suggests.)
local BUFF_BAR_GAP = 8

local aboveCurves = {} -- the name's rise -> a health curve giving the above row's y offset

-- How far the bar view's name (above the bar) sits above the name-only one, from sizes alone:
-- positions can't be read here, the plate's frames anchor to restricted ones.
local function nameRise(label)
    local ok, rowHeight = pcall(label.row.GetHeight, label.row)
    if not ok then
        return 0
    end
    local barHeight, nameHeight = label.barName:GetStringHeight(), label.name:GetStringHeight()
    if not (readable(rowHeight) and readable(barHeight) and readable(nameHeight)) then
        return 0
    end
    local barTop = rowHeight / 2 + 2 + barHeight -- see PlateLabel.Layout
    local nameTop = label.subtitle:IsShown() and 1 + nameHeight or nameHeight / 2
    return max(barTop - nameTop, 0)
end

-- Sets the buff row's anchor; run through pcall by anchorBuffs. A plain function rather than a
-- closure, since health changes call it often.
local function setBuffAnchor(record, label, where, x, y, secretY)
    local buffs = record.buffs
    buffs:ClearAllPoints()
    if where == "above" then
        -- A client that won't take a secret offset gets the bar view's height: clear of the
        -- bar, a little high over a name-only plate.
        local target = label.barName
        if not (secretY and pcall(buffs.SetPoint, buffs, "BOTTOM", target, "TOP", x, y)) then
            buffs:SetPoint("BOTTOM", target, "TOP", x, secretY and BUFF_ABOVE_GAP or y)
        end
    elseif where == "before" then
        buffs:SetPoint("RIGHT", label.name, "LEFT", x, 0)
    elseif where == "after" then
        buffs:SetPoint("LEFT", label.name, "RIGHT", x, 0)
    elseif where == "bar" then
        buffs:SetPoint("RIGHT", record.container, "LEFT", -BUFF_BAR_GAP, 0)
    else
        buffs:SetPoint("RIGHT", record.classification, "LEFT", -5, 0)
    end
end

---@param where string "above", "before", "after", "bar" (beside the bar), or "blizzard"
---(Blizzard's own anchor, for giving the plate back)
---@param unit string?
---@param state string? for "above": "bar" (showing), "name" (hidden), or "unsure" (it shows when
---the unit is hurt, but its health can't be read: the client picks the height from it)
local function anchorBuffs(record, where, unit, state)
    local buffs, label = record.buffs, record.label
    if not (buffs and record.classification and label) then
        return
    end
    local x, y
    local shift = label.nameShift or 0
    if where == "above" then
        -- Above the bar view's name, centered on the row; on a name-only plate, lowered to just
        -- above our name. Unsure, the client lowers it from the health (a secret we can't read).
        x = -(label.barNameShift or 0)
        -- Measured at each layout (Plates:Layout), not on every health tick.
        local rise = label.rise or nameRise(label)
        if state == "bar" then
            y = BUFF_ABOVE_GAP
        elseif state == "unsure" and unit and curve then
            local above = aboveCurves[rise]
            if not above then
                above = ns.HealthStepCurve(BUFF_ABOVE_GAP, BUFF_ABOVE_GAP - rise)
                aboveCurves[rise] = above
            end
            y = UnitHealthPercent(unit, true, above)
        else
            y = BUFF_ABOVE_GAP - rise
        end
    elseif where == "before" or where == "after" then
        -- Past the level and icons on that side, or past the guild/title line under the name if
        -- that reaches further (it's centered on the row, and often longer than the name).
        local before = where == "before"
        local reach = (before and label.leftWidth or label.rightWidth) or 0
        if label.subtitle:IsShown() then
            local nameWidth, subWidth = label.name:GetStringWidth(), label.subtitle:GetStringWidth()
            if readable(nameWidth) and readable(subWidth) then
                local overhang = (subWidth - nameWidth) / 2 + (before and shift or -shift)
                reach = max(reach, overhang)
            end
        end
        x = (before and -1 or 1) * (reach + BUFF_SIDE_GAP)
    end
    -- Untouched plates stay untouched, and an unchanged spot isn't set again (a secret height
    -- can't be compared, so that one is always set).
    local secretY = not readable(y)
    if not secretY and (record.buffsWhere or "blizzard") == where and record.buffsX == x
        and record.buffsY == y then
        return
    end
    record.buffsWhere, record.buffsX, record.buffsY = where, x, (not secretY) and y or nil
    pcall(setBuffAnchor, record, label, where, x, y, secretY)
end

-- Blizzard's raid icon sits at the bar's left end, so on a name-only plate it was far from our
-- centered name. Without the bar it goes just left of our row (the level and icons there), and
-- with it back at the bar's left end, as Blizzard places it (NamePlateUnitFrameMixin:
-- UpdateAnchors). Moved rather than drawn again: which icon a unit has can be secret (a friendly
-- player's was), and Blizzard's own frame shows it whatever it is. Its anchors are set, never
-- read: like the buff row, reading them threw, and the icon never moved.
-- How far left of our name the icon's right edge goes: past the level and icons on that side, then
-- twice the row's own gap and a little more (at one gap it nearly touched the level).
local function raidReach(label)
    return (label.leftWidth or 0) + (label.gap or 3) * 2 + 2
end

local function setRaidAnchor(record, where, y)
    local icon, label = record.raidTarget, record.label
    icon:ClearAllPoints()
    if where == "name" then
        icon:SetPoint("RIGHT", label.name, "LEFT", -raidReach(label), 0)
    elseif where == "unsure" then
        -- "unsure" passes the client's height: level with the name, or up with it over the bar.
        -- With a secret height the sideways offset beside it was lost and the icon sat on the
        -- level, so the sideways part goes on a spot of ours and the icon takes only the height.
        local spot = label.raidSpot
        if not spot then
            spot = CreateFrame("Frame", nil, label)
            spot:SetSize(1, 1)
            label.raidSpot = spot
        end
        spot:ClearAllPoints()
        spot:SetPoint("RIGHT", label.name, "LEFT", -raidReach(label), 0)
        icon:SetPoint("RIGHT", spot, "RIGHT", 0, y)
    else
        icon:SetPoint("RIGHT", record.container, "LEFT", 0, 0)
    end
end

-- Heights by health, as step curves (cached by height): hurt (the bar shows) up by how far the
-- name rises over the bar, full (only the name shows) level with it.
local raidCurves = {}

-- How far the bar view's name sits above the name-only one, middle to middle (the icon is centered
-- on the name), like nameRise. A player's name can be secret, and then so are its text heights:
-- the font size stands in for them, and a bar's usual height for the row's.
local ROW_HEIGHT = 12
local function raidRise(label)
    local ok, rowHeight = pcall(label.row.GetHeight, label.row)
    if not (ok and readable(rowHeight) and rowHeight) then
        rowHeight = ROW_HEIGHT
    end
    local size = label.nameSize or 12
    local barHeight, nameHeight = label.barName:GetStringHeight(), label.name:GetStringHeight()
    if not readable(barHeight) then
        barHeight = size
    end
    if not readable(nameHeight) then
        nameHeight = size
    end
    local barMiddle = rowHeight / 2 + 2 + barHeight / 2 -- see PlateLabel.Layout
    local nameMiddle = label.subtitle:IsShown() and 1 + nameHeight / 2 or 0
    return max(barMiddle - nameMiddle, 0)
end

---@param where string "name" (the bar is hidden: beside our name), "unsure" (the bar shows when
---the unit is hurt, but its health is secret: the client picks between the two from it), or
---"blizzard" (at the bar's left end, Blizzard's place)
---@param unit string?
local function anchorRaidTarget(record, where, unit)
    if not (record.raidTarget and record.label) then
        return
    end
    if where == "unsure" then
        -- A friendly player's health reads as secret, so their plate is usually unsure. Where
        -- things sit on it can be secret too (a player's name was), so nothing is read from the
        -- plate: the icon stays beside our name, and the client raises it with the name over the
        -- bar when it shows (raidRise). A client that won't take the height puts it at the bar's
        -- end, clear of the bar.
        local rise = floor(raidRise(record.label) + 0.5)
        if unit and curve and rise > 0 then
            local stepped = raidCurves[rise]
            if not stepped then
                stepped = ns.HealthStepCurve(rise, 0)
                raidCurves[rise] = stepped
            end
            -- A secret height can't be compared, so this one is set every time.
            record.raidWhere, record.raidX = "unsure", nil
            if stepped and pcall(setRaidAnchor, record, "unsure", UnitHealthPercent(unit, true, stepped)) then
                return
            end
        end
        where = "blizzard"
    end
    local x = where == "name" and record.label.leftWidth or nil
    if record.raidWhere == where and record.raidX == x then
        return
    end
    record.raidWhere, record.raidX = where, x
    pcall(setRaidAnchor, record, where)
end

---Friendly plates for one module (see the top of this file).
---@param module table
---@param spec table players, cvars, style, and optional OnEnable, OnDisable, OnOptionChanged, Skip, and `prefix`, what a part's settings are under (`player`: `playerHealthBar`)
---@return table plates
function FriendlyPlates.New(module, spec)
    local self = setmetatable({ module = module, spec = spec, style = spec.style, records = {} }, Plates)
    -- The module's settings by the plain names this file and ns.PlateLabel read (`healthBar`,
    -- `nameSize`): a part of Nameplates keeps them under `spec.prefix` (ns.Prefixed).
    self.db = ns.Prefixed.View(module, spec.prefix)
    self.style.db = self.db
    -- Its CVars come back at login if it was turned off in combat.
    ns.CVars.Track(module, ns.Prefixed.Key(spec.prefix, "saved"))
    self.onAdded = function(unit, frame) self:Add(unit, frame) end
    self.onRemoved = function(unit) self:Remove(unit) end
    self.onUnitEvent = function(event, unit)
        -- A unit can come under a player's control (or leave it) with the plate still up.
        if event == "UNIT_FLAGS" and spec.Skip then
            self.onFaction(event, unit)
        end
        if self.records[unit] then
            if event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL" then
                self:Layout(unit)
            end
            self:Fade(unit)
        end
    end
    self.onPlayerCombat = function()
        for unit in pairs(self.records) do
            self:Fade(unit)
        end
    end
    -- A unit turned hostile (a duel, a quest NPC) or friendly without its plate being added again:
    -- give the plate back to Blizzard, or take it over. Unknown (secret) changes nothing. One
    -- that stays ours is laid out again, for a name colored by its reaction.
    self.onFaction = function(event, unit)
        local frame = Nameplates.FrameFor(unit)
        local ours = frame and self:IsOurs(unit)
        if ours == nil then
            return
        end
        if ours and not self.records[unit] then
            self:Add(unit, frame)
        elseif not ours and self.records[unit] then
            self:Remove(unit)
        elseif ours and event == "UNIT_FACTION" then
            self:Layout(unit)
        end
    end
    -- Group, friends, or guild changed: the icons and colors may need to change.
    self.onSocialChange = function()
        for unit in pairs(self.records) do
            self:Layout(unit)
        end
    end
    -- Text Style's outline changing lays every label out again in it.
    ns.Fonts.Follow(module, function()
        self:Refresh()
    end)
    -- Turning on and off and option changes are the same for every plate module (see the top).
    function module.OnEnable(mod)
        self:Enable()
        if spec.OnEnable then
            spec.OnEnable(mod)
        end
    end
    module.OnDisable = module.OnDisable or function(mod)
        self:Disable()
        if spec.OnDisable then
            spec.OnDisable(mod)
        end
    end
    module.OnOptionChanged = module.OnOptionChanged or function(mod, key)
        if mod.enabled then
            self:SyncRoleplay()
            self:ApplyCVars(true)
            self:Recheck()
            self:Refresh()
            if spec.OnOptionChanged then
                spec.OnOptionChanged(mod, key)
            end
        end
    end
    return self
end

---The settings every friendly plate part has, with `extra` (the part's own) added, each under
---`prefix` (ns.Prefixed), for `module:NewPart`.
---@param extra table
---@param prefix? string the part's, as it gives FriendlyPlates.New
---@return table defaults
function FriendlyPlates.Defaults(extra, prefix)
    extra.healthBar = "hurt" -- when the bar shows: "always", "hurt" (or in combat), "combat", or "never"
    extra.nameSize = 80 -- percent of Blizzard's name size
    extra.outline = "global" -- ns.Fonts.GLOBAL: Text Style's, else Blizzard's own (PlateLabel)
    extra.level = "before" -- "before", "after", or "off"
    extra.levelFrame = "none" -- what the level sits in: see PlateLabel.LEVEL_FRAME_CHOICES
    extra.levelSize = 100 -- percent of Blizzard's level size
    extra.buffs = "above" -- where the buff row sits without the bar: see PlateLabel.BUFF_CHOICES
    extra.centerLine = false -- debug: a line through each plate's center
    extra.saved = {} -- CVar -> the player's own value, put back when the part turns off
    return ns.Prefixed.Defaults(prefix, extra)
end

---For a module's migration step: its saved Health Bar When Hurt checkbox (`barWhenHurt`, through
---1.0.2) as the Health Bar setting it became. Off meant the bar showed only in combat.
---@param saved table|nil the module's saved settings
function FriendlyPlates.MigrateHealthBar(saved)
    if saved and saved.barWhenHurt ~= nil and saved.healthBar == nil then
        saved.healthBar = saved.barWhenHurt and "hurt" or "combat"
    end
end

---Whether a module's plates ever show without the bar (Health Bar isn't Always), for the `shown`
---of an option that only changes that name-only view.
---@param db table the module's settings
---@return boolean
function FriendlyPlates.HasNameView(db)
    return db.healthBar ~= "always"
end

---The general options for the settings in Defaults, as one group for `ns.Options`, first in the
---module's list, under the page's own Options header.
---@param barDescription string the Health Bar description, which names the kind of unit
---@return table group
function FriendlyPlates.Options(barDescription)
    local L = ns.L
    return { {
        key = "healthBar", name = L.PLATES_HEALTH_BAR, description = barDescription,
        choices = {
            { "always", L.PLATES_HEALTH_BAR_ALWAYS },
            { "hurt", L.PLATES_HEALTH_BAR_HURT },
            { "combat", L.PLATES_HEALTH_BAR_COMBAT },
            { "never", L.PLATES_HEALTH_BAR_NEVER },
        },
        changed = "1.6.0",
    },
    -- Our level is part of the name-only view (the bar has Blizzard's own), so its options are
    -- only there while that view can show.
    {
        key = "level", name = L.PLATES_LEVEL, description = L.PLATES_LEVEL_DESC,
        choices = PlateLabel.LEVEL_CHOICES,
        shown = FriendlyPlates.HasNameView,
    },
    {
        key = "levelFrame", name = L.PLATES_LEVEL_FRAME, description = L.PLATES_LEVEL_FRAME_DESC,
        choices = PlateLabel.LEVEL_FRAME_CHOICES, requires = "level",
        added = "1.1.0", shown = FriendlyPlates.HasNameView,
    },
    ns.Frames.ScaleOption("levelSize", {
        name = L.PLATES_LEVEL_SIZE, description = L.PLATES_LEVEL_SIZE_DESC, requires = "level",
        added = "1.1.0", shown = FriendlyPlates.HasNameView,
    }),
    {
        key = "buffs", name = L.PLATES_BUFFS, description = L.PLATES_BUFFS_DESC,
        -- Sharing a side with the level is fine: the buffs go past it (Plates:PlaceBuffs).
        choices = PlateLabel.BUFF_CHOICES,
    } }
end

-- Colors for the line under the name (an NPC's title, a player's guild).
FriendlyPlates.SUBTITLE_COLORS = {
    gray = ns.Colors.GRAY,
    green = ns.Colors.GUILD_GREEN,
}

-- Whether this is one of ours: a friendly player (or NPC). The personal resource display is a
-- friendly player too, so leave out ourselves, and any the module's Skip turns down (one it can't
-- tell about stays ours). Nil when the game won't say (secret values).
function Plates:IsOurs(unit)
    local isPlayer, isFriend, isSelf = UnitIsPlayer(unit), UnitIsFriend("player", unit),
        UnitIsUnit(unit, "player")
    if not (readable(isPlayer) and readable(isFriend) and readable(isSelf)) then
        return nil
    end
    if not (isFriend and not isSelf and (isPlayer and true or false) == self.spec.players) then
        return false
    end
    return not (self.spec.Skip and self.spec.Skip(unit))
end

---Takes over or gives back each plate on screen, after a setting the module's Skip reads changed.
function Plates:Recheck()
    if self.spec.Skip then
        Nameplates.ForEach(function(unit) self.onFaction(nil, unit) end)
    end
end

function Plates:Layout(unit)
    local record = self.records[unit]
    if record and record.label then
        local style = self.style
        fadeRoleplayIcon(record, style.OwnsRoleplayIcon and style.OwnsRoleplayIcon() and 0 or 1)
        PlateLabel.Layout(record.label, record, unit, style)
        record.label.rise = nameRise(record.label)
        -- The row may be wider or narrower now; keep the raid icon just past it.
        if record.raidWhere == "name" or record.raidWhere == "unsure" then
            anchorRaidTarget(record, record.raidWhere, unit)
        end
        -- The name, level, or icons may have moved; keep the buffs placed against them.
        if record.buffsWhere and record.buffsWhere ~= "blizzard" then
            self:PlaceBuffs(unit, record.buffsInCombat)
        end
    end
end

-- Fades the bar (and Blizzard's level with it) in when the unit is hurt or in combat (as the
-- module's Health Bar setting says), and our label in when it isn't.
function Plates:Fade(unit)
    local record = self.records[unit]
    if not record then
        return
    end
    local inCombat = UnitAffectingCombat(unit)
    if not readable(inCombat) then
        inCombat = UnitAffectingCombat("player")
    end
    local mode = self.db.healthBar
    local shown, hidden
    if mode == "never" then
        shown, hidden = 0, 1
    elseif inCombat or mode == "always" then
        shown, hidden = 1, 0
    elseif mode ~= "hurt" then
        shown, hidden = 0, 1
    elseif not curve then
        shown, hidden = 1, 0
    else
        -- The percent can be secret in combat, so the client maps it to an alpha, not Lua.
        shown, hidden = UnitHealthPercent(unit, true, curve), UnitHealthPercent(unit, true, inverse)
    end
    record.container:SetAlpha(shown)
    local label = record.label
    if label then
        fadeLevel(record, shown)
        -- Blizzard's name is always hidden: our label draws the name in both views.
        record.name:SetAlpha(0)
        label.barFrame:SetAlpha(shown)
        label:SetAlpha(hidden)
    end
    self:PlaceBuffs(unit, inCombat)
end

-- Places the buff row for the bar's state. The alpha in Fade can be secret, so this asks again in
-- plain terms: "bar", "name", or "unsure". Friendly health reads as secret even out of combat,
-- so a plate that shows its bar when hurt is usually unsure.
function Plates:PlaceBuffs(unit, inCombat)
    local record = self.records[unit]
    if not record then
        return
    end
    local db = self.db
    local mode = db.healthBar
    local state
    if mode == "never" then
        state = "name"
    elseif inCombat or mode == "always" or not curve and mode == "hurt" then
        state = "bar"
    elseif mode ~= "hurt" then
        state = "name"
    else
        local health, maxHealth = UnitHealth(unit), UnitHealthMax(unit)
        if readable(health) and readable(maxHealth) then
            state = health < maxHealth and "bar" or "name"
        else
            state = "unsure"
        end
    end
    record.buffsInCombat = inCombat
    anchorRaidTarget(record, state == "bar" and "blizzard" or state, unit)
    local where = db.buffs
    -- Beside the name would sit on the bar. (Unsure, it stays beside the name: that's the usual
    -- case on a name-only plate, and a sideways move can't follow a secret like a height can.)
    if where ~= "above" and where ~= "blizzard" and state == "bar" then
        where = "bar"
    end
    anchorBuffs(record, where, unit, state)
end

function Plates:Add(unit, frame)
    local parts = Nameplates.Parts(frame)
    if not (parts.container and self:IsOurs(unit)) then
        return
    end
    local record = { container = parts.container }
    local name = parts.name
    if name and name.SetText then
        record.name = name
        record.levelFrame = parts.level
        record.levelDiffFrame = parts.levelDiff
        record.castBar = parts.castBar
        record.buffs = parts.buffs
        record.classification = parts.classification
        record.raidTarget = parts.raidTarget
        record.label = PlateLabel.Show(frame)
        hookName(name)
        mirrored[name] = { self, unit }
        record.frame = frame
        anchoredFrames[frame] = { self, unit }
        hookAnchors(frame)
    end
    self.records[unit] = record
    self:Layout(unit)
    self:Fade(unit)
end

-- Plates are pooled, so everything we changed goes back as the plate leaves.
function Plates:Remove(unit)
    local record = self.records[unit]
    if not record then
        return
    end
    self.records[unit] = nil
    roleplay[unit] = nil -- the unit's name goes to another unit; Total RP 3 says who as it's added
    anchorBuffs(record, "blizzard")
    record.container:SetAlpha(1)
    fadeLevel(record, 1)
    if record.name then
        record.name:SetAlpha(1)
        mirrored[record.name] = nil
    end
    anchorRaidTarget(record, "blizzard")
    fadeRoleplayIcon(record, 1)
    if record.frame then
        anchoredFrames[record.frame] = nil
    end
    if record.label then
        PlateLabel.Hide(record.label)
    end
end

---Lays out and fades every plate again, after a setting changed.
function Plates:Refresh()
    for unit in pairs(self.records) do
        self:Layout(unit)
        self:Fade(unit)
    end
end

---A plate module's `module.preview`: its label drawn on the nameplate stage's friendly samples
---(Lib/Previews.lua) of its kind, by PlateLabel.Layout as on a real plate. The character stands
---in for the unit, so the class, level, guild, and icons are the player's own; a sample's `title`
---is its subtitle (an NPC's). The bar shows as Health Bar says for the sample's health.
---@return table preview
function Plates:PreviewSpec()
    local plates = self
    local kind = self.spec.players and "player" or "npc"
    local function paint(stage, on)
        if not on then
            return -- the stage has already drawn every sample as Blizzard would
        end
        local style = plates.style
        local mode = plates.db.healthBar
        for _, plate in ipairs(stage.plates) do
            local sample = plate.sample
            if sample.friendly == kind then
                local shown = style
                if sample.title then
                    shown = setmetatable({
                        Subtitle = function(unit)
                            local _, when = style.Subtitle(unit)
                            return sample.title, when
                        end,
                    }, { __index = style })
                end
                local label = PlateLabel.Show(plate)
                PlateLabel.Layout(label, {
                    container = plate.HealthBarsContainer, name = plate.name,
                    levelFrame = plate.LevelFrame, sample = true,
                }, "player", shown)
                local bar = (mode == "always" or mode == "hurt" and sample.health < 1) and 1 or 0
                plate.HealthBarsContainer:SetAlpha(bar)
                plate.LevelFrame:SetAlpha(bar)
                plate.name:SetAlpha(0)
                label.barFrame:SetAlpha(bar)
                label:SetAlpha(1 - bar)
            end
        end
    end
    return { stage = "nameplate", situations = {}, paint = paint }
end

---Sets the module's CVars (the player's own values kept in `db.saved`). A CVar whose `value` is a
---function, of the module's settings, depends on them or on where the player is: `changing` sets
---only those again, after a setting changed or the player moved, and leaves the fixed ones as the
---player may have set them since (Blizzard's own checkbox, a keybind).
---@param changing? boolean
function Plates:ApplyCVars(changing)
    local db = self.db
    for _, entry in ipairs(self.spec.cvars) do
        local value = entry.value
        if type(value) == "function" then
            ns.CVars.Set(db.saved, entry.names, value(db))
        elseif not changing then
            ns.CVars.Set(db.saved, entry.names, value)
        end
    end
end

---Listens to Total RP 3 while the module's settings use what it says (`spec.Roleplay(db)`).
function Plates:SyncRoleplay()
    local wants = self.spec.Roleplay
    useRoleplay(self, wants and wants(self.db) or false)
end

---Sets the CVars, and starts handling plates and their events (the events through module:On, so
---they stop by themselves when the module turns off).
function Plates:Enable()
    active[self] = true
    local module = self.module
    if not curve then
        curve, inverse = ns.HealthStepCurve(1, 0), ns.HealthStepCurve(0, 1)
    end
    self:SyncRoleplay()
    if self.spec.shows then
        ns.CVars.Forget(self.db.saved, self.spec.shows, "1")
    end
    self:ApplyCVars()
    for _, event in ipairs(EVENTS) do
        module:On(event, self.onUnitEvent)
    end
    if self.style.icons then
        for _, event in ipairs(SOCIAL_EVENTS) do
            if hasEvent(event) then
                module:On(event, self.onSocialChange)
            end
        end
    end
    module:On("UNIT_FACTION", self.onFaction)
    -- UNIT_FLAGS covers other units' combat; these cover the fallback to our own.
    module:On("PLAYER_REGEN_DISABLED", self.onPlayerCombat)
    module:On("PLAYER_REGEN_ENABLED", self.onPlayerCombat)
    Nameplates.Register(self, {
        OnAdded = self.onAdded,
        OnRemoved = self.onRemoved,
        OnCastBar = function(unit) self:Layout(unit) end,
    })
end

---Gives every plate back to Blizzard and puts the player's CVars back.
function Plates:Disable()
    active[self] = nil
    useRoleplay(self, false)
    Nameplates.Unregister(self)
    if self.spec.shows then
        ns.CVars.Release(self.db.saved, self.spec.shows, "1")
    end
    ns.CVars.RestoreAll(self.db.saved)
end

---Whether a module's friendly plates draw friendly players' names now (Player Nameplates is on),
---for another module that would otherwise change Blizzard's own (Class Colors) without reading
---that module.
---@return boolean
function FriendlyPlates.DrawsPlayers()
    for plates in pairs(active) do
        if plates.spec.players then
            return true
        end
    end
    return false
end
