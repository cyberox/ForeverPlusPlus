-- The live tooltip stages of Lib/Previews.lua (`unittooltip`, `itemtooltip`): a real tooltip of
-- ours that the game fills in, so the modules' tooltip hooks draw on it, and the items a page's
-- sample can show (`Previews.ITEM`, `ItemLink`). Its own file, since Previews.lua was at Lua's
-- limit of 200 locals.
local _, ns = ...

local ipairs, ceil, min, max = ipairs, math.ceil, math.min, math.max
local CreateFrame, C_Item, UnitExists = CreateFrame, C_Item, UnitExists

local L = ns.L
local Previews = ns.Previews
local Item = ns.GameData.Item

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
-- The least a tooltip on top of a page is drawn smaller so its box stays held (Lib/Previews.lua).
local TIP_HOLD_SCALE = 0.6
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
        -- On top of a page, no taller than keeps its box held while the options scroll
        -- (`stage.holdTall`, the shelf's), where that leaves it readable: smaller still, and it
        -- keeps TIP_MAX and scrolls away with its shelf.
        local most = TIP_MAX
        local hold = stage.holdTall
        if hold and hold < most and hold >= TIP_MIN and (hold - spare) / need >= TIP_HOLD_SCALE then
            most = hold
        end
        want = min(most, max(TIP_MIN, ceil(need) + spare))
        scale = min(1, (most - spare) / need)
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
    Previews.SetBare(tooltip, stage.compare)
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

local samples = setmetatable({}, { __mode = "k" }) -- a live stage's tooltip -> true

---Whether a tooltip is a live stage's sample with our lines on it (not while compared), for a
---tooltip line that reads the character's own data (Item Count's counts): on the sample it puts
---made-up data in where the character has none, so the page shows what the line looks like. The
---made-up data is the line's own, never saved.
---@param tooltip table
---@return boolean
function Previews.IsSample(tooltip)
    return samples[tooltip] and not Previews.Bare(tooltip) or false
end

local function tooltipBuilder(name)
    return function(stage, frame)
        local tooltip = CreateFrame("GameTooltip", name, frame, "GameTooltipTemplate")
        stage.tooltip = tooltip
        samples[tooltip] = true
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
---a Waylaid Crate, in the list for Auction House's Bundle Costs. And a gray item (in ItemSparse, build 1.60.1.71139), not in the list, for a
---module's example of a chat line about junk (`module.example`).
Previews.ITEM = {
    lockbox = Item(4633, "Heavy Bronze Lockbox"),
    herb = Item(2447, "Peacebloom"),
    crate = Item(210771, "Waylaid Supplies: Copper Bars"),
    junk = Item(7074, "Chipped Claw"),
    -- Crafting materials, for Recipe Shopping's made-up list (in ItemSparse, build 1.60.1.71139).
    -- Auction House's page starts on the cloth, a stack with an auction price.
    cloth = TIP_ITEMS[6], -- Linen Cloth
    bar = Item(2840, "Copper Bar"),
    thread = Item(2320, "Coarse Thread"),
    -- Rewards a quest might offer, for Best Quest Reward's made-up choice.
    reaper = TIP_ITEMS[1], -- Arcanite Reaper
    helm = TIP_ITEMS[2], -- Lionheart Helm
    potion = TIP_ITEMS[5], -- Major Healing Potion
    -- A green that binds when equipped, for Auto Roll's example of a chat line (in the
    -- ForeverLevelingBiS addon's item data, 2026-12-06; Self Test checks the ID). In the list
    -- too, and Item Tooltips' page starts on it: an Uncommon weapon's disenchant is known, where
    -- every epic in the list is over item level 60, whose disenchants are only learned in play.
    green = Item(2018, "Skeletal Longsword"),
    -- An item Classic never had, for Item Tooltips' New in Forever, whose part picks it: the
    -- Cozy Sleeping Bag, in Forever's item table and not Classic's (Data/Items.lua's, where it's
    -- kept for Smart Macros' Sleeping Bag). In the list too.
    newItem = next(ns.Data.sleepingBags),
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
for _, key in ipairs({ "green", "lockbox", "herb", "crate", "newItem" }) do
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
