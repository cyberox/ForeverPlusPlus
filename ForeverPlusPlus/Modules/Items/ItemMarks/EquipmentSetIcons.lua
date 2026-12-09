-- Item Marks' Equipment Set Icons: marks the items in your bags and bank that are in one of the
-- character's equipment sets (Blizzard's Equipment Manager) with a small gold shield in a corner
-- of the item's icon, bottom left by default, so set gear isn't sold, banked, or disenchanted by
-- mistake. Off by default. Asked for by xh43k, missing Baganator's mark on Blizzard's bags
-- (2026-12-09).
--
-- Which slots are in a set is Lib/Equipment.lua's (`InSet`): by the item's place, so a second copy
-- of a set's item isn't marked, and kept until the sets or the bags change. The Bank Snapshot
-- window isn't marked: it shows a bank as it was, maybe another character's, and its slots don't
-- say where they were. Nothing is written onto Blizzard's frames: our own texture sits on the icon.
local _, ns = ...

local ipairs = ipairs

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
    -- Where Baganator puts its shield, which the player asked for; Bind on Equip Marks' corner too,
    -- whose Corner then says so. Set gear is mostly bound already, so the two seldom meet.
    setCorner = "BOTTOMLEFT",
    setSize = 14, -- the shield's width in the bags, in pixels; other places scale from it
    setPadding = 1, -- how far the shield sits in from its corner, in pixels
    setBags = true,
    setBank = true,
})

-- The art. Baganator draws a gold shield of its own (its assets/equipment-set-shield, 15 square,
-- seen in its API/ItemButton.lua, 2026-12-09); the nearest of Blizzard's is the achievement
-- frame's gold points shield (63x56), in this client's UiTextureAtlasMember (build 1.60.1.71346).
-- Drawn at that shape, not square. How it looks this small is **unverified** in game.
local ATLAS = "ui-achievement-shield-1"
local SHAPE = 56 / 63 -- height over width

module:AddOptions(ns.Options({
    -- Its shield lands on gear, where Bind on Equip Marks' mark and the other gear marks go.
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

local shields = ItemButtons.Overlays(function(icon)
    local shield = icon:GetParent():CreateTexture(nil, "OVERLAY", nil, 7)
    ns.Frames.SetArt(shield, ATLAS)
    return shield
end)

local walk = ItemButtons.Walk(module, function(icon, link, place, a, b)
    local marked = false
    if link and place == "preview" then
        marked = a.equipmentSet or false -- a sample item (Lib/PreviewBars.lua) says so itself
    elseif link and a and b then
        marked = Equipment.InSet(a, b, link)
    end
    local shield = shields:Set(icon, marked)
    if shield then
        local db = module.db
        local width = ItemButtons.MarkSize(icon, db.setSize)
        shield:SetSize(width, width * SHAPE)
        ItemButtons.PlaceInCorner(shield, icon, db.setCorner, db.setPadding)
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
    shields:HideAll()
end

function module:OnOptionChanged()
    if self.enabled then
        refresh()
    end
end
