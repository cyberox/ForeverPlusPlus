-- Item Marks' Equipment Set Icons: marks the items in your bags and bank that are in one of the
-- character's equipment sets (Blizzard's Equipment Manager) with a small shield, or another icon
-- the player picks, in a corner of the item's icon, bottom left by default, so set gear isn't
-- sold, banked, or disenchanted by mistake. Off by default. Asked for by xh43k, missing
-- Baganator's mark on Blizzard's bags (2026-12-09).
--
-- Which slots are in a set is Lib/Equipment.lua's (`InSet`): by the item's place, so a second copy
-- of a set's item isn't marked, and kept until the sets or the bags change. The Bank Snapshot
-- window isn't marked: it shows a bank as it was, maybe another character's, and its slots don't
-- say where they were. Nothing is written onto Blizzard's frames: our own texture sits on the icon.
local _, ns = ...

local ipairs, max, setmetatable = ipairs, math.max, setmetatable
local GetFileIDFromPath = GetFileIDFromPath

local L = ns.L
local ItemButtons = ns.ItemButtons
local Equipment = ns.Equipment

-- Its settings' prefix in Item Marks' (`setCorner`, `setBags`).
local PREFIX = "set"

local module = ns.modules.ItemMarks:NewPart({
    key = "equipmentSetIcons", name = L.EQUIPMENTSETICONS_TITLE, description = L.EQUIPMENTSETICONS_DESC,
    section = L.EQUIPMENTSETICONS_TITLE, added = "2.0.0",
}, {
    equipmentSetIcons = false,
    setIcon = "shield", -- a key of ICONS; set below to one this client has
    setColor = "art", -- a key of COLORS, for an icon with `tint`: "art" leaves its own colors
    -- Where Baganator puts its shield, which the player asked for; Bind on Equip Marks' corner too,
    -- whose Corner then says so. Set gear is mostly bound already, so the two seldom meet.
    setCorner = "BOTTOMLEFT",
    -- The icon's longer side in the bags, in pixels; other places scale from it. 16 draws the
    -- shield at its own 14x16, pixel for pixel.
    setSize = 16,
    setPadding = 1, -- how far the icon sits in from its corner, in pixels
    setBags = true,
    setBank = true,
})
local defaults = module.module.defaults -- the part's are Item Marks'

-- The icons, in the order the dropdown lists them, each drawn at its own shape (`width` by
-- `height`, the art's pixels). The atlases are all in build 1.60.1.71346's UiTextureAtlasMember
-- (wago.tools, 2026-12-09), each looked at there at 14 pixels:
-- - shield: the nameplate's plain gray shield (`nameplates-interruptshield`, 14x16), the nearest
--   of Blizzard's to Baganator's (its assets/equipment-set-shield, 15 square, seen in its
--   API/ItemButton.lua), which the player asked for. Plain art a color suits (`tint`).
-- - manager: the Equipment Manager's own icon, a helm and sword on its tab of the character
--   window (PAPERDOLL_SIDEBARTAB_EQUIPMENTMANAGER in Mainline's PaperDollFrameConstants.lua, Gethe
--   forever branch, which Forever's sidebar uses: a file and its part, no atlas). The file is in
--   that build (wago.tools casc, file 514608). Busy at 14 pixels, but the one players know.
-- - bags: Blizzard's bags' own Equipment category icon (`bags-icon-equipment`, 50x50).
-- - check: the transmogrifier's gold check (`transmog-icon-checkmark`, 28x26).
-- - star: the professions window's gold favorite star (`tradeskills-star`, 20x19).
-- The achievement frame's gold laurel shield (`ui-achievement-shield-1`, 63x56) drew first; at 14
-- pixels its laurels and dark face read as a brown smudge, so it isn't offered.
local MANAGER_FILE = "Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs"
local ICONS = {
    { "shield", L.EQUIPMENTSETICONS_ICON_SHIELD, atlas = "nameplates-interruptshield", width = 14,
        height = 16, tint = true },
    { "manager", L.EQUIPMENTSETICONS_ICON_MANAGER, file = MANAGER_FILE,
        coords = { 0.015625, 0.53125, 0.46875, 0.60546875 }, width = 33, height = 35 },
    { "bags", L.EQUIPMENTSETICONS_ICON_BAGS, atlas = "bags-icon-equipment", width = 50, height = 50 },
    { "check", L.EQUIPMENTSETICONS_ICON_CHECK, atlas = "transmog-icon-checkmark", width = 28, height = 26 },
    { "star", L.EQUIPMENTSETICONS_ICON_STAR, atlas = "tradeskills-star", width = 20, height = 19 },
}
-- Whether this client has an icon's art: an atlas by name, a file by its path.
local function hasArt(icon)
    if icon.atlas then
        return ns.Frames.HasAtlas(icon.atlas)
    end
    return not GetFileIDFromPath or GetFileIDFromPath(icon.file) ~= nil
end
local ICON_BY_KEY, ICON_CHOICES = {}, {}
for _, icon in ipairs(ICONS) do
    if hasArt(icon) then -- probe: only the art this client has
        ICON_BY_KEY[icon[1]] = icon
        ICON_CHOICES[#ICON_CHOICES + 1] = { icon[1], icon[2] }
    end
end
if not ICON_CHOICES[1] then
    -- The Equipment Manager's file is the character window's own, so it stands in for the rest.
    local manager = ICONS[2]
    ICON_BY_KEY[manager[1]] = manager
    ICON_CHOICES[1] = { manager[1], manager[2] }
end
defaults.setIcon = ICON_CHOICES[1][1]

-- Colors for an icon with `tint`, as the texture's vertex color (ns.Colors.Option), as Forever
-- Quest Icons' Color. The art's own has no square. Gold is Blizzard's gold text, NORMAL_FONT_COLOR,
-- which on the gray shield is Baganator's gold one.
local COLORS = {
    { "art", L.EQUIPMENTSETICONS_COLOR_ART },
    { "gold", L.EQUIPMENTSETICONS_COLOR_GOLD, 1, 0.82, 0 },
    { "blue", L.EQUIPMENTSETICONS_COLOR_BLUE, 0.45, 0.65, 1 },
    { "green", L.EQUIPMENTSETICONS_COLOR_GREEN, 0.45, 1, 0.45 },
    { "red", L.EQUIPMENTSETICONS_COLOR_RED, 1, 0.4, 0.4 },
}

local function iconOf(db)
    return ICON_BY_KEY[db.setIcon] or ICON_BY_KEY[defaults.setIcon]
end

module:AddOptions(ns.Options({
    {
        key = "setIcon", name = L.EQUIPMENTSETICONS_ICON, description = L.EQUIPMENTSETICONS_ICON_DESC,
        section = L.ICONMARK_SECTION_MARK, choices = ICON_CHOICES,
    },
    ns.Colors.Option("setColor", COLORS, {
        name = L.EQUIPMENTSETICONS_COLOR, description = L.EQUIPMENTSETICONS_COLOR_DESC,
        section = L.ICONMARK_SECTION_MARK,
        shown = function(db)
            return iconOf(db).tint == true
        end,
    }),
    -- Its icon lands on gear, where Bind on Equip Marks' mark and the other gear marks go.
    ItemButtons.MarkOptions(module, {
        prefix = PREFIX,
        corner = { description = L.EQUIPMENTSETICONS_CORNER_DESC },
        size = { name = L.EQUIPMENTSETICONS_SIZE },
        mark = { marks = { gear = true }, text = L.EQUIPMENTSETICONS_CONFLICT },
    }),
    ItemButtons.PlaceOption("bags", { description = L.EQUIPMENTSETICONS_BAGS_DESC }, PREFIX),
    ItemButtons.PlaceOption("bank", { description = L.EQUIPMENTSETICONS_BANK_DESC }, PREFIX),
}))

-- Marks -----------------------------------------------------------------------------------------

local marks = ItemButtons.Overlays(function(icon)
    return icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
end)

-- The chosen art and color on a mark. Kept per mark so a change shows at the next pass.
local styled = setmetatable({}, { __mode = "k" }) -- mark -> the settings it was drawn with

local function style(mark, icon)
    local db = module.db
    local key = icon[1] .. "|" .. db.setColor
    if styled[mark] == key then
        return
    end
    styled[mark] = key
    if icon.atlas then
        mark:SetAtlas(icon.atlas) -- sets its own part of the file
    else
        mark:SetTexture(icon.file)
        mark:SetTexCoord(icon.coords[1], icon.coords[2], icon.coords[3], icon.coords[4])
    end
    local r, g, b
    if icon.tint then
        r, g, b = ns.Colors.Read(COLORS, db.setColor)
    end
    mark:SetVertexColor(r or 1, g or 1, b or 1)
end

local walk = ItemButtons.Walk(module, function(icon, link, place, a, b)
    local marked = false
    if link and place == "preview" then
        marked = a.equipmentSet or false -- a sample item (Lib/PreviewBars.lua) says so itself
    elseif link and a and b then
        marked = Equipment.InSet(a, b, link)
    end
    local mark = marks:Set(icon, marked)
    if mark then
        local db = module.db
        local art = iconOf(db)
        style(mark, art)
        -- Size is the art's longer side, so every icon fits the same square at its own shape.
        local size = ItemButtons.MarkSize(icon, db.setSize)
        local long = max(art.width, art.height)
        mark:SetSize(size * art.width / long, size * art.height / long)
        ItemButtons.PlaceInCorner(mark, icon, db.setCorner, db.setPadding)
    end
end, {
    places = { "bags", "bank" },
    prefix = PREFIX,
})
module.preview = walk:Preview()

-- Module ----------------------------------------------------------------------------------------

local function refresh()
    walk:Refresh()
end

-- Blizzard's bags draw again as their items change, before Equipment.InSet has forgotten what it
-- knew; one more look a moment later, once it has, covers a whole swap or a set saved.
local refreshSoon = ns.Frames.Coalesce(refresh, 0.2, module)

local EVENTS = { "EQUIPMENT_SETS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED" }

function module:OnEnable()
    walk:Hook()
    for _, event in ipairs(EVENTS) do
        if ns.HasEvent(event) then
            self:On(event, refreshSoon)
        end
    end
    refresh()
end

function module:OnDisable()
    walk:Stop()
    marks:HideAll()
end

function module:OnOptionChanged()
    if self.enabled then
        refresh()
    end
end
