-- The label friendly nameplate modules draw in place of Blizzard's name while the bar is hidden:
-- the name centered on the plate at the bar's height, a "<Subtitle>" line under it (a guild or an
-- NPC's title), the level beside it, and for players the group and friend icons. While the bar is
-- up, a second name of ours sits centered above the bar (Blizzard's stays hidden, since it sits at
-- the bar's left), with the icons after it and the subtitle under the bar.
--
-- A plate module decides what goes in the label through a `style` (see ns.FriendlyPlates):
--   style.db               its settings: level ("before"/"after"/"off"), levelFrame
--                          ("none"/"badge"/"round"), nameSize and levelSize (percents of
--                          Blizzard's name and level sizes), outline (an Outline choice,
--                          PlateLabel.OutlineOption), centerLine, and for the icons
--                          iconSize (a percent like nameSize; nameSize without it),
--                          socialIcons, groupIcon ("role"/"looking"), iconSide
--                          ("after"/"before" the name) and testIcons
--   style.Name(unit)       the name to write in place of Blizzard's (optional; nil for Blizzard's)
--   style.NameColor(unit)  r, g, b for the name
--   style.BarNameColor(unit)  r, g, b for the name while the bar is up (optional; NameColor)
--   style.Subtitle(unit)   the subtitle text (nil for none; may be secret) and when it shows:
--                          "always", "hidden" (only without the bar), or "off"
--   style.SubtitleColor(unit)  { r, g, b }
--   style.icons            true to show the group, friend, and recent ally icons
--   style.ShowAllyIcon(unit)  whether this unit gets the recent ally icon (optional)
--   style.classIcons       true to show the class icon where db.classIcon says ("off"/"before"/
--                          "after"): next to the name, inside the level and the other icons, in
--                          db.classIconStyle's look ("ring"/"round"/"square"), and past the
--                          level instead when it's on the same side and db.classIconOrder is
--                          "outside"
--   style.RoleplayIcon(unit, texture)  sets `texture` to the unit's roleplay profile icon and
--                          returns true, or false for none (optional): it sits with the other
--                          icons, nearest the name
--   style.OwnsRoleplayIcon()  whether that icon is ours to draw now (optional): FriendlyPlates
--                          hides the roleplay addon's own while it is
--   style.Alpha(unit)      how opaque the name and what's beside it are, 0 to 1 (optional; 1)
-- Labels are kept per Blizzard unit frame and shared by every module, since plates are pooled.
local _, ns = ...

local ipairs, setmetatable, unpack, floor = ipairs, setmetatable, unpack, math.floor
local tinsert = table.insert
local type, lower, format = type, string.lower, string.format
local CreateFrame, UnitLevel, UnitClass = CreateFrame, UnitLevel, UnitClass
local UnitGroupRolesAssigned, GetTexCoordsForRoleSmallCircle =
    UnitGroupRolesAssigned, GetTexCoordsForRoleSmallCircle

local readable = ns.IsReadable
local Units, Nameplates = ns.Units, ns.Nameplates

local L = ns.L

local PlateLabel = {}
ns.PlateLabel = PlateLabel

-- Dropdown choices for the settings every plate module has.
PlateLabel.LEVEL_CHOICES = {
    { "before", L.PLATES_BEFORE_NAME },
    { "after", L.PLATES_AFTER_NAME },
    { "off", L.PLATES_LEVEL_OFF },
}
-- What the level sits in (placeLevel draws them).
PlateLabel.LEVEL_FRAME_CHOICES = {
    { "none", L.PLATES_LEVEL_FRAME_NONE },
    { "badge", L.PLATES_LEVEL_FRAME_BADGE },
    { "round", L.PLATES_LEVEL_FRAME_ROUND },
}
-- Where Blizzard's buff row sits while the bar is hidden (FriendlyPlates places it).
PlateLabel.BUFF_CHOICES = {
    { "above", L.PLATES_BUFFS_ABOVE },
    { "before", L.PLATES_BEFORE_NAME },
    { "after", L.PLATES_AFTER_NAME },
    { "blizzard", L.POSITION_DEFAULT },
}
PlateLabel.SUBTITLE_CHOICES = {
    { "always", L.PLATES_SUBTITLE_ALWAYS },
    { "hidden", L.PLATES_SUBTITLE_HIDDEN },
    { "off", L.PLATES_SUBTITLE_OFF },
}

---The Name Size slider every plate module has (setting `nameSize`, a percent). A new table each
---call, so each module's list has its own.
---@param extra? table more fields (`section`)
---@return table option
function PlateLabel.NameSizeOption(extra)
    return ns.Frames.ScaleOption("nameSize", ns.OptionWith({
        name = L.PLATES_NAME_SIZE, description = L.PLATES_NAME_SIZE_DESC,
    }, extra))
end

---The Outline dropdown every plate module has (setting `outline`, default ns.Fonts.GLOBAL): the
---label's text in a nameplate font family (ns.Nameplates.FONTS), Default being Blizzard's own.
---No Smooth Text or font: those SetFont one file, which drops the family's other alphabets, and
---the plate families are already Slug. Thick is a family without Slug (Nameplates.FONTS), so it
---draws thick and needs no Thick-in-Slug row.
---@param extra? table more fields (`section`)
---@return table option
function PlateLabel.OutlineOption(extra)
    return ns.Fonts.OutlineOption("outline", ns.OptionWith({
        choices = ns.Fonts.WithGlobal(ns.Fonts.OutlineChoices(true, Nameplates.HasOutlineFont)),
        conflicts = {},
        added = "2.0.0",
    }, extra))
end

local SUBTITLE_OWN = { show = true, color = true } -- SubtitleOptions' fields for one option only

---The subtitle Color's own choices (ns.Colors.Option), Gray and Green, for a module to read its
---value with `ns.Colors.Read`. A `first` of the module's own isn't in it, and reads nil.
PlateLabel.SUBTITLE_COLORS = {
    { "gray", L.PLATES_COLOR_GRAY, ns.Colors.GRAY[1], ns.Colors.GRAY[2], ns.Colors.GRAY[3] },
    { "green", L.PLATES_COLOR_GREEN, ns.Colors.GUILD_GREEN[1], ns.Colors.GUILD_GREEN[2], ns.Colors.GUILD_GREEN[3] },
}

---A plate's subtitle line (a player's guild, an NPC's title) as one group for `ns.Options`, the
---same in every plate module: its dropdown (`SUBTITLE_CHOICES`), then its Color nested under it,
---a color option (ns.Colors.Option) of Gray and Green. `extra`'s fields go on both (`section`);
---`extra.show` on the dropdown (its `name` and `description`), and `extra.color` on the Color (its
---`key`, `name`, `description`, and `first`, a choice of the module's own listed before Gray, such
---as the name's color, with its `rule`).
---@param key string the dropdown's key
---@param extra table
---@return table group
function PlateLabel.SubtitleOptions(key, extra)
    local all = ns.FieldsExcept(extra, SUBTITLE_OWN)
    local color = ns.OptionWith(ns.OptionWith({ requires = key, swatches = true }, all), extra.color)
    color.choices = { PlateLabel.SUBTITLE_COLORS[1], PlateLabel.SUBTITLE_COLORS[2] }
    if color.first then
        tinsert(color.choices, 1, color.first)
        color.first = nil
    end
    return {
        ns.OptionWith(ns.OptionWith({ key = key, choices = PlateLabel.SUBTITLE_CHOICES }, all), extra.show),
        color,
    }
end

local GAP = 3 -- the least pixels between the name, the level, and the icons
local GAP_SCALE = 0.3 -- and the gap against the name's font size, so it grows with a bigger name
local SUBTITLE_SCALE = 0.9 -- the subtitle is a touch smaller than the name

-- Icons ---------------------------------------------------------------------------------------
-- Friends get the Battle.net logo; group members get their role, or the Looking for Group icon;
-- recent allies get the icon Blizzard's Recent Allies tab uses.

-- `round` crops a spell-style icon round, like a minimap button; `role` picks that role from
-- Blizzard's round role icons; `atlas` is an atlas, the first of the list this client has.
local ART = {
    ally = { atlases = { "friendslist-recentallies-yellow", "friendslist-recentallies" } },
    battlenet = { file = "Interface\\FriendsFrame\\Battlenet-Battleneticon" },
    looking = { file = "Interface\\Icons\\INV_Misc_GroupLooking", round = true },
    TANK = { file = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", role = "TANK" },
    HEALER = { file = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", role = "HEALER" },
    DAMAGER = { file = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES", role = "DAMAGER" },
}
local ORDER = { "group", "friend", "ally" }
local ICON_SCALE = 1.4 -- icon size against the name's font size
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- Which art an icon uses for this unit.
local function artFor(kind, unit, db)
    if kind == "friend" then
        return "battlenet"
    elseif kind == "ally" then
        return "ally"
    end
    if db.groupIcon ~= "looking" then
        local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
        -- No role (or not in a group, while testing) falls back to the LFG icon.
        return readable(role) and ART[role] and role or "looking"
    end
    return "looking"
end

-- The first of an art's atlases this client has (probed: atlas names change between builds).
local function findAtlas(art)
    if art.atlas == nil then
        art.atlas = ns.Frames.FirstAtlas(unpack(art.atlases)) or false
    end
    return art.atlas
end

-- Sets an icon's art; only does the work when it changed.
local function setArt(icon, key)
    if icon.art == key then
        return
    end
    icon.art = key
    local art = ART[key]
    if art.atlases then
        local atlas = findAtlas(art)
        if atlas then
            icon:SetAtlas(atlas, false)
        else
            icon:SetTexture(nil)
        end
        icon:SetTexCoord(0, 1, 0, 1)
    else
        icon:SetTexture(art.file)
        if art.role and GetTexCoordsForRoleSmallCircle then
            icon:SetTexCoord(GetTexCoordsForRoleSmallCircle(art.role))
        elseif art.round then
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else
            icon:SetTexCoord(0, 1, 0, 1)
        end
    end
    if art.round and not icon.masked then
        icon:AddMaskTexture(icon.mask)
        icon.masked = true
    elseif not art.round and icon.masked then
        icon:RemoveMaskTexture(icon.mask)
        icon.masked = false
    end
end

local function shouldShow(kind, unit, style)
    local db = style.db
    if kind == "ally" then
        return style.icons and style.ShowAllyIcon and style.ShowAllyIcon(unit) or false
    end
    if not (style.icons and db.socialIcons) then
        return false
    end
    if db.testIcons == kind then
        return true
    end
    if kind == "group" then
        return Units.InGroup(unit)
    end
    return Units.IsFriend(unit)
end

-- One set of icons (hidden) on `parent`: kind -> texture.
local function createIcons(parent)
    local icons = {}
    for _, kind in ipairs(ORDER) do
        local icon = parent:CreateTexture(nil, "OVERLAY")
        icon.mask = parent:CreateMaskTexture()
        icon.mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        icon.mask:SetAllPoints(icon)
        icon:Hide()
        icons[kind] = icon
    end
    return icons
end

-- Shows the icons this unit gets, in a row going away from `anchor` (leftward when `left`), and
-- returns the width they take.
local function placeIcons(icons, anchor, left, size, gap, unit, style)
    local previous, width = anchor, 0
    for _, kind in ipairs(ORDER) do
        local icon = icons[kind]
        local show = shouldShow(kind, unit, style)
        icon:ClearAllPoints()
        if show then
            setArt(icon, artFor(kind, unit, style.db))
            icon:SetSize(size, size)
            if left then
                icon:SetPoint("RIGHT", previous, "LEFT", -gap, 0)
            else
                icon:SetPoint("LEFT", previous, "RIGHT", gap, 0)
            end
            previous = icon
            width = width + size + gap
        end
        icon:SetShown(show)
    end
    return width
end

-- The roleplay profile icon (style.RoleplayIcon), the size of the other icons and first of them
-- beside `anchor` (left of it when `left`); returns the width it takes, 0 for a unit with none.
-- A profile's icon is mostly a spell-style one, so its border is cropped as Blizzard crops those;
-- set first, since an icon that's an atlas brings its own coordinates.
local function placeRoleplay(icon, anchor, left, size, gap, unit, style)
    icon:ClearAllPoints()
    if not style.RoleplayIcon then
        icon:Hide()
        return 0
    end
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if not style.RoleplayIcon(unit, icon) then
        icon:Hide()
        return 0
    end
    icon:SetSize(size, size)
    if left then
        icon:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
    else
        icon:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
    end
    icon:Show()
    return size + gap
end

-- The class icon, the same size as the other icons, in one of Blizzard's looks: the square class
-- art, the round art of Retail's class portraits, or the group finder's icon in a ring (Forever's
-- own -c60 one first). Each falls back to the others, since atlas names change between builds.
-- (Names from wago.tools' UiTextureAtlasMember for 1.60.1.70790, all nine classes.)
local CLASS_ATLASES = {
    square = { "classicon-%s" },
    round = { "ui-hud-unitframe-player-portrait-classicon-%s-2x" },
    ring = { "groupfinder-icon-class-%s-c60", "groupfinder-icon-class-%s" },
}
local CLASS_FALLBACK = { "classicon-%s", "groupfinder-icon-class-%s" }
-- How big each look is drawn against the other icons, so the three read about the same size: the
-- square art fills its corners (it looked much bigger than the others), and the ring's class art
-- sits inside the ring, at about two thirds of it. (Measured from the 70790 textures.)
local CLASS_SCALE = { ring = 1.1, round = 1, square = 0.88 }
local classAtlases = {} -- "style:TOKEN" -> atlas, or false without one

local function classAtlas(unit, look)
    local _, token = UnitClass(unit)
    if not (readable(token) and token) then
        return nil
    end
    look = CLASS_ATLASES[look] and look or "square"
    local key = look .. ":" .. token
    local atlas = classAtlases[key]
    if atlas == nil then
        local name = lower(token)
        local names = {}
        for _, list in ipairs({ CLASS_ATLASES[look], CLASS_FALLBACK }) do
            for _, pattern in ipairs(list) do
                names[#names + 1] = format(pattern, name)
            end
        end
        atlas = ns.Frames.FirstAtlas(unpack(names)) or false
        classAtlases[key] = atlas
    end
    return atlas or nil
end

-- A class icon texture on `parent`, with the round mask the "round" look cuts it with: that atlas
-- is drawn square, and Blizzard's portraits mask it themselves.
local function newClassIcon(parent)
    local icon = parent:CreateTexture(nil, "OVERLAY")
    icon.mask = parent:CreateMaskTexture()
    icon.mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    icon.mask:SetAllPoints(icon)
    icon:Hide()
    return icon
end

-- Shows the class icon beside `anchor` (left of it when `left`), cut round when `round`, or hides
-- it without an atlas; returns the width it takes.
local function placeClass(icon, anchor, left, size, gap, atlas, round)
    icon:ClearAllPoints()
    if not atlas then
        icon:Hide()
        return 0
    end
    if icon.atlas ~= atlas then
        icon.atlas = atlas
        icon:SetAtlas(atlas, false)
    end
    if round and not icon.masked then
        icon:AddMaskTexture(icon.mask)
        icon.masked = true
    elseif not round and icon.masked then
        icon:RemoveMaskTexture(icon.mask)
        icon.masked = false
    end
    icon:SetSize(size, size)
    if left then
        icon:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
    else
        icon:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
    end
    icon:Show()
    return size + gap
end

-- Label ---------------------------------------------------------------------------------------

local labels = setmetatable({}, { __mode = "k" }) -- Blizzard unit frame -> our label on it

local function newText(parent)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFontObject("SystemFont_NamePlate")
    text:SetJustifyH("CENTER")
    text:SetWordWrap(false)
    return text
end

local function createLabel(frame)
    local label = CreateFrame("Frame", nil, frame)
    label:SetAllPoints(frame)
    -- Empty frames to center on: the bar's row (see placeRow), and the cast bar's (placeSubtitle).
    label.row = CreateFrame("Frame", nil, label)
    label.castRow = CreateFrame("Frame", nil, label)
    -- Debug (Player or NPC Plate Center Line): a thin line down the middle of the row, on a frame
    -- of its own so it shows with or without the bar.
    label.debugFrame = CreateFrame("Frame", nil, frame)
    label.debugFrame:SetAllPoints(frame)
    label.centerLine = label.debugFrame:CreateTexture(nil, "OVERLAY")
    label.centerLine:SetColorTexture(1, 0.2, 0.2, 0.9)
    label.centerLine:SetSize(1, 40)
    label.centerLine:SetPoint("CENTER", label.row, "CENTER")
    label.centerLine:Hide()
    label.name = newText(label)
    label.subtitle = newText(label)
    -- A separate frame so it can fade in with the bar while the rest of the label fades out.
    label.barFrame = CreateFrame("Frame", nil, frame)
    label.barFrame:SetAllPoints(frame)
    label.barSubtitle = newText(label.barFrame)
    -- Our own name for the bar view too: Blizzard's sits at the bar's left, off the unit's center.
    label.barName = newText(label.barFrame)
    label.barRow = CreateFrame("Frame", nil, label.barFrame)
    -- Our copy of the level badge, which sits beside the name instead of at the bar's end.
    label.level = CreateFrame("Frame", nil, label)
    label.level.text = label.level:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label.level.text:SetPoint("CENTER")
    -- Its Level Frame art, behind the number (placeLevel).
    label.level.frame = label.level:CreateTexture(nil, "BACKGROUND")
    label.level.frame:SetAllPoints(label.level)
    label.level.frame:Hide()
    -- One set of icons for each view: beside our name, and beside our bar-view name.
    label.icons = createIcons(label)
    label.barIcons = createIcons(label.barFrame)
    label.classIcon = newClassIcon(label)
    label.barClassIcon = newClassIcon(label.barFrame)
    label.roleplayIcon = label:CreateTexture(nil, "OVERLAY")
    label.roleplayIcon:Hide()
    label.barRoleplayIcon = label.barFrame:CreateTexture(nil, "OVERLAY")
    label.barRoleplayIcon:Hide()
    return label
end

---Our label on a Blizzard unit frame, made the first time and shown. Plates are pooled, so it's
---reused.
---@param frame table plate.UnitFrame
---@return table label
function PlateLabel.Show(frame)
    local label = labels[frame]
    if not label then
        label = createLabel(frame)
        labels[frame] = label
    end
    label:Show()
    label.barFrame:Show()
    label.debugFrame:Show()
    return label
end

---Hides a label as its plate goes back to the pool.
---@param label table
function PlateLabel.Hide(label)
    label.lit = nil -- the plate goes to another unit, which Layout colors afresh
    label:Hide()
    label.barFrame:Hide()
    label.debugFrame:Hide()
end

---Hides the label on a frame, if it has one: a sample plate's (Lib/Previews.lua) as its stage is
---drawn again.
---@param frame table
function PlateLabel.Clear(frame)
    local label = labels[frame]
    if label then
        PlateLabel.Hide(label)
    end
end

-- Use the size Blizzard's name is drawn at, not its font object's (nameplates set the size on the
-- string). Blizzard shrinks a long name's font to fit its plate, so every label uses the largest
-- size seen: the normal one. A nameplate CVar change (plate size among them) measures it again,
-- so a smaller size takes effect too.
local fullSize = 0
local watchingSize = false
-- The size Blizzard draws the level at (UnitFrame.LevelFrame.LevelText), which ours scales from
-- like the name, so a bigger Name Size makes the level bigger too. Measured again with the name.
local levelSize = 0

local function onCVarUpdate(_, name)
    if type(name) == "string" and lower(name):find("^nameplate") then
        fullSize, levelSize = 0, 0
    end
end

-- Blizzard's nameplate font is a font family: a font per alphabet, so Chinese, Korean, and
-- Cyrillic names draw with fonts that have those glyphs. SetFont with the one file GetFont
-- returns (the roman one) dropped the rest, and those names came out blank. So, like Blizzard's
-- own plates, we take its font object and set only the height, which keeps the whole family.
local function setFont(text, base, size)
    text:SetFontObject(base)
    if text.SetFontHeight then
        text:SetFontHeight(size)
    else
        text:SetTextHeight(size) -- older clients: scales the text instead, a touch softer
    end
end

-- `scale` is the module's Name Size (1 = Blizzard's name size). Icons and the subtitle size from
-- this too, and the layout measures the text, so they fit around whatever size it is. `outline`
-- is the module's Outline choice: its family, or Blizzard's at Default.
local function matchFont(label, name, scale, outline, sample)
    local _, size = name:GetFont()
    local base = Nameplates.OutlineFont(outline) or name:GetFontObject() or _G.SystemFont_NamePlate
    if not (size and base) then
        return
    end
    if sample then
        -- A sample plate's name (Lib/Previews.lua) is no measure of Blizzard's: it's sized from
        -- the largest seen on a real plate, or its own before any was.
        size = floor((fullSize > 0 and fullSize or size) * scale * 10 + 0.5) / 10
    else
        if not watchingSize then
            watchingSize = true
            ns.On("CVAR_UPDATE", onCVarUpdate)
        end
        if size > fullSize then
            fullSize = size
        end
        size = floor(fullSize * scale * 10 + 0.5) / 10
    end
    if label.nameSize == size and label.fontBase == base then
        return
    end
    label.nameSize, label.fontBase = size, base
    setFont(label.name, base, size)
    setFont(label.subtitle, base, size * SUBTITLE_SCALE)
    setFont(label.barSubtitle, base, size * SUBTITLE_SCALE)
    setFont(label.barName, base, size)
end

-- The level's number in Blizzard's level font (UnitFrame.LevelFrame.LevelText, which has no art
-- of its own on Forever) at `scale` of the size Blizzard draws it, or the Outline choice's family;
-- returns that size.
local function matchLevelFont(label, levelFrame, scale, outline, sample)
    local text = label.level.text
    local blizzard = levelFrame.LevelText
    local base = Nameplates.OutlineFont(outline)
        or blizzard and blizzard:GetFontObject() or _G.SystemFont_NamePlateLevel
    if blizzard and not sample then
        local _, blizzardSize = blizzard:GetFont()
        if readable(blizzardSize) and blizzardSize and blizzardSize > levelSize then
            levelSize = blizzardSize
        end
    end
    local size = floor((levelSize > 0 and levelSize or 10) * scale * 10 + 0.5) / 10
    if base and (label.levelSize ~= size or label.levelBase ~= base) then
        label.levelSize, label.levelBase = size, base
        setFont(text, base, size)
        -- The font object brings its own color; the level stays gold.
        local color = _G.NORMAL_FONT_COLOR
        if color then
            text:SetTextColor(color:GetRGB())
        else
            text:SetTextColor(1, 0.82, 0)
        end
    end
    return label.levelSize or size
end

-- Class icons on plates that aren't ours ----------------------------------------------------------
-- A plate Blizzard draws whole (an enemy player's) can still get the class icon, beside
-- Blizzard's own name: a texture of ours on a frame of ours over the plate.

local plateIcons = setmetatable({}, { __mode = "k" }) -- Blizzard unit frame -> our icon's frame

-- Puts `icon` beside the text Blizzard's name shows, not the font string's edge: the string can be
-- as wide as the bar with a short name at one end of it. Without a width Lua can read (a secret
-- name), it goes at the string's edge.
local function besideText(icon, name, left, gap)
    local width, justify = name:GetStringWidth(), name:GetJustifyH()
    icon:ClearAllPoints()
    local known = readable(width) and readable(justify) and width and width > 0
    if known and justify == "CENTER" then
        local reach = width / 2 + gap
        if left then
            icon:SetPoint("RIGHT", name, "CENTER", -reach, 0)
        else
            icon:SetPoint("LEFT", name, "CENTER", reach, 0)
        end
    elseif known and justify == "RIGHT" and left then
        icon:SetPoint("RIGHT", name, "RIGHT", -(width + gap), 0)
    elseif known and justify == "LEFT" and not left then
        icon:SetPoint("LEFT", name, "LEFT", width + gap, 0)
    elseif left then
        icon:SetPoint("RIGHT", name, "LEFT", -gap, 0)
    else
        icon:SetPoint("LEFT", name, "RIGHT", gap, 0)
    end
end

---Shows the unit's class icon beside Blizzard's own name on a plate we don't draw, on the side,
---in the look, and at the size the module's class icon settings say (`classIcon`,
---`classIconStyle`, `iconSize`). A class that can't be read keeps the icon this plate had.
---Call it again after the name's text or a setting changes, and HideClassIcon as the plate leaves.
---@param frame table plate.UnitFrame
---@param name table Blizzard's name font string on it
---@param unit string
---@param db table the module's settings
---@return boolean shown
function PlateLabel.ShowClassIcon(frame, name, unit, db)
    local holder = plateIcons[frame]
    local where = db.classIcon
    local atlas = where ~= "off" and classAtlas(unit, db.classIconStyle) or nil
    if not atlas and where ~= "off" and holder and holder.unit == unit then
        atlas = holder.atlas
    end
    if not atlas then
        if holder then
            holder:Hide()
        end
        return false
    end
    if not holder then
        holder = CreateFrame("Frame", nil, frame)
        holder:SetAllPoints(frame)
        holder.icon = newClassIcon(holder)
        plateIcons[frame] = holder
    end
    holder.unit, holder.atlas = unit, atlas
    local _, fontSize = name:GetFont()
    if readable(fontSize) and fontSize and fontSize > fullSize then
        fullSize = fontSize
    end
    local base = fullSize > 0 and fullSize or 12
    local gap = base * GAP_SCALE
    gap = floor((gap > GAP and gap or GAP) + 0.5)
    local size = base * ICON_SCALE * (db.iconSize or 100) / 100 * (CLASS_SCALE[db.classIconStyle] or 1)
    local left = where == "before"
    placeClass(holder.icon, name, left, size, gap, atlas, db.classIconStyle == "round")
    besideText(holder.icon, name, left, gap)
    holder:Show()
    return true
end

---Hides the class icon ShowClassIcon put on a plate, as it leaves or the setting turns off.
---@param frame table plate.UnitFrame
function PlateLabel.HideClassIcon(frame)
    local holder = plateIcons[frame]
    if holder then
        holder.unit, holder.atlas = nil, nil
        holder:Hide()
    end
end

-- Level Frame: what the number sits in, each sized against the number's font size: `height`
-- tall and `wide` times that across, growing for a wide number to its width plus `pad`, and
-- the number moved by `nudge` (x, y) to sit in the art's middle (digits sit low in their line
-- and their shadow falls right). Forever's own nameplate level badges (the c60 art first, then
-- Retail's): the rounded box its player level badge uses, and the round one, which stays round.
-- (The health bar's own level box, the end of the classic nameplate border, has no fill of its
-- own, so it's not one of these.) (Atlas names from wago.tools' UiTextureAtlasMember for
-- 1.60.1.70790.)
local LEVEL_FRAMES = {
    badge = { atlases = { "ui-hud-nameplates-levelindicator-rectangle-c60",
        "ui-hud-nameplates-levelindicator-rectangle" }, height = 2, wide = 1.3, pad = 1.2,
        nudge = { 0.06, 0.12 } },
    round = { atlases = { "ui-hud-nameplates-levelindicator-c60",
        "ui-hud-nameplates-levelindicator" }, height = 1.7, wide = 1, pad = 0.6, round = true,
        nudge = { 0.06, 0.12 } },
}

-- Sets the badge's frame art; false when this client has none of it.
local function setLevelArt(badge, frame)
    local atlas = findAtlas(frame)
    if not atlas then
        return false
    end
    if badge.frameArt ~= frame then
        badge.frameArt = frame
        badge.frame:SetAtlas(atlas, false)
    end
    return true
end

-- Puts the level beside `anchor` (the name, or the class icon on its side); returns the width it
-- takes (0 when it can't be read) and whether it shows.
local function placeLevel(label, record, unit, db, where, anchor, gap)
    local badge = label.level
    if not record.levelFrame or where == "off" then
        badge:Hide()
        return 0, false
    end
    local fontSize = matchLevelFont(label, record.levelFrame, (db.levelSize or 100) / 100, db.outline,
        record.sample)
    local level = UnitLevel(unit)
    if readable(level) and level <= 0 then
        badge.text:SetText("??")
    else
        badge.text:SetText(level)
    end
    local textWidth = badge.text:GetStringWidth()
    if not (readable(textWidth) and textWidth > 0) then
        textWidth = fontSize * 1.2
    end
    local frame = LEVEL_FRAMES[db.levelFrame]
    -- The width set here, not read back: beside a secret name (a player's), GetWidth read as
    -- secret, the level counted as no width, and the raid icon past the row sat on it.
    local width
    if frame and setLevelArt(badge, frame) then
        badge.frame:Show()
        local height = fontSize * frame.height
        width = height * frame.wide
        if textWidth + fontSize * frame.pad > width then
            width = textWidth + fontSize * frame.pad
        end
        if frame.round then
            height = width
        end
        badge:SetSize(width, height)
        badge.text:SetPoint("CENTER", badge, "CENTER", fontSize * frame.nudge[1], fontSize * frame.nudge[2])
    else
        -- Just the number, so it's as wide as the number.
        badge.frame:Hide()
        width = textWidth
        badge:SetSize(textWidth, fontSize * 1.4)
        badge.text:SetPoint("CENTER", badge, "CENTER", 0, 0)
    end
    width = width + gap
    badge:ClearAllPoints()
    if where == "after" then
        badge:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
    else
        badge:SetPoint("RIGHT", anchor, "LEFT", -gap, 0)
    end
    badge:Show()
    return width, true
end

-- Sets a row frame to `target`'s height and the label's width.
local function span(row, target, label)
    row:ClearAllPoints()
    row:SetPoint("TOP", target, "TOP")
    row:SetPoint("BOTTOM", target, "BOTTOM")
    row:SetPoint("LEFT", label, "LEFT")
    row:SetPoint("RIGHT", label, "RIGHT")
end

-- The row our label is centered on: the bar's height, but the unit frame's width (the label covers
-- it), since the bar sits left of center with the level badge on its right end. Never anchor to
-- the nameplate base frame (NamePlateN) itself: on 12.x that fails with "anchor family
-- connection" and also breaks Blizzard's own nameplate anchors.
local function placeRow(label, record, style)
    local row = label.row
    span(row, record.container, label)
    label.centerLine:SetShown(style.db.centerLine)
    return row
end

local function placeSubtitle(label, record, unit, style, shift)
    local row = placeRow(label, record, style)
    local text, mode = style.Subtitle(unit)
    -- How far the name sits off the row's center, so things above it can center on the whole row.
    label.nameShift = shift
    label.name:ClearAllPoints()
    label.subtitle:ClearAllPoints()
    label.barSubtitle:ClearAllPoints()
    if mode == "off" or not (readable(text) and text and text ~= "") then
        label.name:SetPoint("CENTER", row, "CENTER", shift, 0)
        label.subtitle:Hide()
        label.barSubtitle:Hide()
        return
    end
    local color = style.SubtitleColor(unit)
    label.subtitle:SetTextColor(color[1], color[2], color[3])
    label.barSubtitle:SetTextColor(color[1], color[2], color[3])
    label.name:SetPoint("BOTTOM", row, "CENTER", shift, 1)
    -- While a cast bar is showing (under the bar), the subtitle moves below it, and back once the
    -- bar hides. Only then: friendly plates can hide cast bars, which left a gap under the name.
    local castBar = record.castBar
    if Nameplates.IsCastBarShown(castBar) then
        -- Centered on the unit like the row, at the cast bar's height.
        local castRow = label.castRow
        span(castRow, castBar, label)
        label.subtitle:SetPoint("TOP", castRow, "BOTTOM", 0, -1)
        label.barSubtitle:SetPoint("TOP", castRow, "BOTTOM", 0, -1)
    else
        label.subtitle:SetPoint("TOP", row, "CENTER", 0, 0)
        label.barSubtitle:SetPoint("TOP", row, "BOTTOM", 0, -2)
    end
    label.subtitle:SetFormattedText("<%s>", text)
    label.subtitle:Show()
    label.barSubtitle:SetFormattedText("<%s>", text)
    label.barSubtitle:SetShown(mode == "always")
end

-- The name in its color, moved toward white by `label.lit` (0 to 1) while the plate is highlighted.
local function paintName(label)
    local r, g, b, lit = label.nameR, label.nameG, label.nameB, label.lit
    if not (ns.IsNumber(r) and ns.IsNumber(g) and ns.IsNumber(b)) then
        return
    end
    if lit then
        r, g, b = r + (1 - r) * lit, g + (1 - g) * lit, b + (1 - b) * lit
    end
    label.name:SetTextColor(r, g, b)
end

---Brightens the name of our label on a plate, for a highlight of the plate under the mouse: the
---name's own color moved toward white. Only the name view's name; the bar view has the bar to light.
---@param frame table plate.UnitFrame
---@param amount number|nil 0 to 1, or nil to put the name's color back
---@return boolean labelled whether the plate has a label of ours showing
function PlateLabel.Highlight(frame, amount)
    local label = labels[frame]
    if not (label and label:IsShown()) then
        return false
    end
    if label.lit ~= amount then
        label.lit = amount
        paintName(label)
    end
    return true
end

---Lays the label out for this unit: name, color, level, icons, subtitle.
---@param label table from PlateLabel.Show
---@param record table the plate: container, name (Blizzard's), levelFrame, castBar
---@param unit string
---@param style table see the top of this file
function PlateLabel.Layout(label, record, unit, style)
    -- Blizzard's own text may be secret, so it's only ever passed on.
    local own = style.Name and style.Name(unit)
    if own then
        label.name:SetText(own)
    else
        label.name:SetText(record.name:GetText())
    end
    matchFont(label, record.name, (style.db.nameSize or 100) / 100, style.db.outline, record.sample)
    label.nameR, label.nameG, label.nameB = style.NameColor(unit)
    paintName(label)
    -- Out from the name on each side: the class icon, then the level (or the other way round, with
    -- Icon and Level on Icon Past Level), then the other icons, on whichever side each one's
    -- setting puts it. The name then shifts by half the difference, so the whole row is centered
    -- over the bar. The subtitle stays centered.
    local db = style.db
    local fontSize = label.nameSize or 12
    -- The space between the parts grows with the name, so a big name isn't crowded.
    local gap = fontSize * GAP_SCALE
    gap = floor((gap > GAP and gap or GAP) + 0.5)
    local classWhere = style.classIcons and db.classIcon or "off"
    local atlas = classWhere ~= "off" and classAtlas(unit, db.classIconStyle) or nil
    local round = db.classIconStyle == "round"
    local classLeft = classWhere == "before"
    local where = db.level
    local levelLeft = where ~= "after"
    local iconsLeft = db.iconSide == "before"
    -- Icon Size, against Blizzard's name size like Name Size (a module without it follows the name).
    local size = (fullSize > 0 and fullSize or 12) * ICON_SCALE * (db.iconSize or db.nameSize or 100) / 100
    local classSize = size * (CLASS_SCALE[db.classIconStyle] or 1)
    local sameSide = atlas and classLeft == levelLeft
    local outside = sameSide and db.classIconOrder == "outside"
    local classWidth, levelWidth, levelShown
    if outside then
        levelWidth, levelShown = placeLevel(label, record, unit, db, where, label.name, gap)
        classWidth = placeClass(label.classIcon, levelShown and label.level or label.name, classLeft,
            classSize, gap, atlas, round)
    else
        classWidth = placeClass(label.classIcon, label.name, classLeft, classSize, gap, atlas, round)
        levelWidth, levelShown = placeLevel(label, record, unit, db, where,
            sameSide and label.classIcon or label.name, gap)
    end
    -- The other icons go past whichever of the two is outermost on their side.
    local classHere = atlas and classLeft == iconsLeft
    local levelHere = levelShown and levelLeft == iconsLeft
    local anchor = label.name
    if classHere and levelHere then
        anchor = outside and label.classIcon or label.level
    elseif levelHere then
        anchor = label.level
    elseif classHere then
        anchor = label.classIcon
    end
    local roleplayWidth = placeRoleplay(label.roleplayIcon, anchor, iconsLeft, size, gap, unit, style)
    local iconsWidth = roleplayWidth + placeIcons(label.icons,
        roleplayWidth > 0 and label.roleplayIcon or anchor, iconsLeft, size, gap, unit, style)
    local leftWidth, rightWidth = 0, 0
    local function add(left, width)
        if left then
            leftWidth = leftWidth + width
        else
            rightWidth = rightWidth + width
        end
    end
    add(classLeft, classWidth)
    add(levelLeft, levelWidth)
    add(iconsLeft, iconsWidth)
    label.gap = gap -- FriendlyPlates places Blizzard's raid icon this far past the row
    -- With the bar up: our bar-view name centered on the plate just above the bar, the class
    -- icon and other icons beside it, all shifted so they're centered together. Blizzard's level
    -- stays on the bar.
    if own then
        label.barName:SetText(own)
    else
        label.barName:SetText(record.name:GetText())
    end
    label.barName:SetTextColor((style.BarNameColor or style.NameColor)(unit))
    local barClassWidth = placeClass(label.barClassIcon, label.barName, classLeft, classSize, gap,
        atlas, round)
    local barAnchor = atlas and classLeft == iconsLeft and label.barClassIcon or label.barName
    local barRoleplayWidth = placeRoleplay(label.barRoleplayIcon, barAnchor, iconsLeft, size, gap,
        unit, style)
    local barIconsWidth = barRoleplayWidth + placeIcons(label.barIcons,
        barRoleplayWidth > 0 and label.barRoleplayIcon or barAnchor, iconsLeft, size, gap, unit, style)
    local barLeft = (classLeft and barClassWidth or 0) + (iconsLeft and barIconsWidth or 0)
    local barRight = (classLeft and 0 or barClassWidth) + (iconsLeft and 0 or barIconsWidth)
    local barRow = label.barRow
    span(barRow, record.container, label)
    label.barName:ClearAllPoints()
    label.barNameShift = (barLeft - barRight) / 2
    label.barName:SetPoint("BOTTOM", barRow, "TOP", label.barNameShift, 2)
    -- What sits beside the name on each side, so things placed beside the row can clear it.
    label.leftWidth, label.rightWidth = leftWidth, rightWidth
    placeSubtitle(label, record, unit, style, (leftWidth - rightWidth) / 2)
    -- Dimmed (Player Nameplates' Dim Other Players): every part of both views. The views' own
    -- alpha is FriendlyPlates' fade, so this is set on what's inside them.
    local alpha = style.Alpha and style.Alpha(unit) or 1
    if label.alpha ~= alpha then
        label.alpha = alpha
        for _, region in ipairs({ label.name, label.subtitle, label.level, label.classIcon,
            label.barName, label.barSubtitle, label.barClassIcon, label.roleplayIcon,
            label.barRoleplayIcon }) do
            region:SetAlpha(alpha)
        end
        for _, kind in ipairs(ORDER) do
            label.icons[kind]:SetAlpha(alpha)
            label.barIcons[kind]:SetAlpha(alpha)
        end
    end
end
