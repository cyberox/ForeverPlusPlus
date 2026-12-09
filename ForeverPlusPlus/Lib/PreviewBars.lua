-- The bag, action bar, and buff stages of Lib/Previews.lua: a bag's item buttons, a row of
-- action buttons, and a row of buffs, for the Settings pages of the modules that draw on them.
-- Their own file, since Previews.lua was at Lua's limit of 200 locals.
local _, ns = ...

local ipairs, pairs, floor, max = ipairs, pairs, math.floor, math.max
local CreateFrame, GetTime, C_Item, GetBindingText = CreateFrame, GetTime, C_Item, GetBindingText

local L = ns.L
local Frames, Previews = ns.Frames, ns.Previews
local hoverable = Previews.Hoverable

-- The bag stage -----------------------------------------------------------------------------------
-- Twelve bag slots, ten with an item. `stage.items` lists them: `icon` (the texture a mark goes
-- on), `link`, and what a module would otherwise ask the character: `known` (a recipe you know),
-- `upgrade`, `downgrade`, `unusable`,`appearance` (a look you haven't collected), `disenchant`, `boe`
-- (not bound yet), `equipmentSet` (in one of your equipment sets). A module that
-- marks items through ItemButtons.Walk paints them with `walk:Preview()`.

local BAG_ICON = ns.ItemButtons.BAG_ICON
local BAG_GAP, BAG_COLUMNS = 4, 6
local SLOT_ATLAS = "bags-item-slot64" -- the empty slot of Mainline's bags
local SLOT_FILE = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local BORDER_FILE = "Interface\\Common\\WhiteIconFrame" -- an item button's quality border
-- An item button's art under the mouse and while pressed (ItemButtonTemplate).
local BAG_HIGHLIGHT = "Interface\\Buttons\\ButtonHilight-Square"
local BAG_PUSHED = "Interface\\Buttons\\UI-Quickslot-Depress"

local Item = ns.GameData.Item
-- Classic items Forever has (the same ones Loot Rolls' examples use, checked by Self Test), with
-- the quality their border shows. False is an empty slot. Each is in the client's ItemSparse
-- (build 1.60.1.71139, wago.tools): Brutality Blade and Ironfoe, here before, have an Item row
-- but none there, so the item tooltip stage stayed at "Retrieving item information" (in game,
-- 2026-12-02).
local BAG_ITEMS = {
    { id = Item(12784, "Arcanite Reaper"), quality = 3, upgrade = true, disenchant = true, boe = true }, -- rare on Forever
    { id = Item(12640, "Lionheart Helm"), quality = 4, unusable = true },
    { id = Item(810, "Hammer of the Northern Wind"), quality = 4, appearance = true, downgrade = true },
    { id = Item(19019, "Thunderfury, Blessed Blade of the Windseeker"), quality = 5, equipmentSet = true },
    { id = Item(6325, "Recipe: Brilliant Smallfish"), quality = 1, known = true },
    { id = Item(6948, "Hearthstone"), quality = 1 },
    { id = Item(2589, "Linen Cloth"), quality = 1, count = 20 },
    { id = Item(2770, "Copper Ore"), quality = 1, count = 8 },
    { id = Item(2318, "Light Leather"), quality = 1, count = 12 },
    false,
    false,
    false,
}

local function buildBag(stage, frame)
    stage.items = {}
    for index, item in ipairs(BAG_ITEMS) do
        -- A button for its highlight and pressed art, as an item button has; a click does nothing.
        local button = CreateFrame("Button", nil, frame)
        button:SetHighlightTexture(BAG_HIGHLIGHT, "ADD")
        button:SetPushedTexture(BAG_PUSHED)
        button:SetSize(BAG_ICON, BAG_ICON)
        local column, row = (index - 1) % BAG_COLUMNS, floor((index - 1) / BAG_COLUMNS)
        button:SetPoint("TOPLEFT", column * (BAG_ICON + BAG_GAP), -row * (BAG_ICON + BAG_GAP))
        local slot = button:CreateTexture(nil, "BACKGROUND")
        slot:SetAllPoints()
        Frames.SetArt(slot, SLOT_ATLAS, SLOT_FILE)
        local icon = button:CreateTexture(nil, "BORDER")
        icon:SetAllPoints()
        local sample = { icon = icon }
        if item then
            for key, value in pairs(item) do
                sample[key] = value
            end
            sample.link = "item:" .. item.id
            icon:SetTexture(C_Item.GetItemIconByID(item.id))
            -- Asked for now, so its level is there to read; GET_ITEM_INFO_RECEIVED paints again.
            if C_Item.RequestLoadItemDataByID then
                C_Item.RequestLoadItemDataByID(item.id)
            end
            local border = button:CreateTexture(nil, "OVERLAY")
            border:SetAllPoints()
            border:SetTexture(BORDER_FILE)
            local color = ns.Colors.Quality(item.quality)
            border:SetVertexColor(color.r, color.g, color.b)
            if item.count then
                local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
                count:SetPoint("BOTTOMRIGHT", -5, 2)
                count:SetText(tostring(item.count))
            end
        end
        stage.items[index] = sample
        -- The item's own tooltip, which our tooltip modules add to as to any.
        hoverable(stage, button, sample.link and function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(sample.link)
            GameTooltip:Show()
        end)
    end
end

Previews.NewStage("bag", {
    tab = L.BAGS_TITLE,
    width = BAG_COLUMNS * BAG_ICON + (BAG_COLUMNS - 1) * BAG_GAP,
    height = 2 * BAG_ICON + BAG_GAP,
    build = buildBag,
    reset = function() end, -- nothing of Blizzard's changes on a bag's icons
    events = { "GET_ITEM_INFO_RECEIVED" },
})

-- The action bar stage ----------------------------------------------------------------------------
-- Six action buttons, laid out as ActionButtonTemplate lays its own (Blizzard_ActionBar's
-- Mainline ActionButtonTemplate.xml, forever branch, read 2026-12-02): a 45 square icon in the
-- bar's rounded mask, the frame art over it, the cooldown 3 pixels inside the icon, and the key
-- label at the top right. `stage.buttons` lists them, each with what our modules read off a real
-- button (`icon`, `HotKey`, `cooldown`) and `sample`: `key` (the raw key its label stands for,
-- which ActionButtons.LabelKey answers with), and which situation it is in while that one is on
-- (`range`, `mana`, `cooldown` with its seconds), `lowRank` (a higher rank is known), and `macro`
-- (a macro's name, which the button writes along its bottom as `Name`, as Blizzard's do).

local ACTION = 45
local ACTION_GAP = 4
local MASK_ATLAS, MASK = "UI-HUD-ActionBar-IconFrame-Mask", 64
local FRAME_ATLAS = "UI-HUD-ActionBar-IconFrame"
local BACK_ATLAS = "UI-HUD-ActionBar-IconFrame-Background"
local ICONS = "Interface\\Icons\\"

-- The frame art under the mouse and while pressed (ActionButtonTemplate's HighlightTexture and
-- PushedTexture).
local HOVER_ATLAS, DOWN_ATLAS = "UI-HUD-ActionBar-IconFrame-Mouseover", "UI-HUD-ActionBar-IconFrame-Down"

-- `spell` is the spell a button's tooltip is of (SpellName, build 1.60.1.71139, wago.tools).
local Spell = ns.GameData.Spell
local ACTIONS = {
    { key = "1", icon = "Spell_Fire_FlameBolt", spell = Spell(133, "Fireball") },
    { key = "2", icon = "Spell_Frost_FrostBolt02", spell = Spell(116, "Frostbolt"), range = true },
    { key = "SHIFT-3", icon = "Spell_Frost_FrostNova", spell = Spell(122, "Frost Nova"), cooldown = 25 },
    { key = "BUTTON4", icon = "Spell_Nature_Polymorph", spell = Spell(118, "Polymorph"), mana = true },
    { key = "NUMPAD1", icon = "Spell_Fire_Fireball", spell = Spell(2136, "Fire Blast"), lowRank = true },
    { key = "CTRL-F", icon = "Spell_Holy_MagicalSentry", spell = Spell(1459, "Arcane Intellect"),
        cooldown = 90, macro = L.PREVIEW_MACRO },
}

-- Blizzard's own colors: the key label's gray, its red out of range (ActionButton_
-- UpdateRangeIndicator), and the icon's blue short of mana (UpdateUsable).
local KEY_GRAY, KEY_RED = { 0.6, 0.6, 0.6 }, { 1, 0.1, 0.1 }
local NO_MANA = { 0.5, 0.5, 1 }

local function buildBar(stage, frame)
    stage.buttons = {}
    for index, sample in ipairs(ACTIONS) do
        local button = CreateFrame("Button", nil, frame)
        button:SetSize(ACTION, ACTION)
        button:SetPoint("TOPLEFT", (index - 1) * (ACTION + ACTION_GAP), 0)
        button.sample = sample
        if Frames.HasAtlas(HOVER_ATLAS) then
            button:SetHighlightAtlas(HOVER_ATLAS)
        end
        if Frames.HasAtlas(DOWN_ATLAS) then
            button:SetPushedAtlas(DOWN_ATLAS)
        end
        hoverable(stage, button, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetSpellByID(sample.spell)
            GameTooltip:Show()
        end)
        if Frames.HasAtlas(BACK_ATLAS) then
            local back = button:CreateTexture(nil, "BACKGROUND", nil, -1)
            back:SetAllPoints()
            back:SetAtlas(BACK_ATLAS)
        end
        local icon = button:CreateTexture(nil, "BACKGROUND")
        icon:SetAllPoints()
        icon:SetTexture(ICONS .. sample.icon)
        button.icon = icon
        if button.CreateMaskTexture and Frames.HasAtlas(MASK_ATLAS) then
            local mask = button:CreateMaskTexture()
            mask:SetAtlas(MASK_ATLAS)
            mask:SetSize(MASK, MASK)
            mask:SetPoint("CENTER", icon)
            icon:AddMaskTexture(mask)
        end
        if Frames.HasAtlas(FRAME_ATLAS) then
            local art = button:CreateTexture(nil, "ARTWORK")
            art:SetAtlas(FRAME_ATLAS)
            art:SetSize(ACTION + 1, ACTION)
            art:SetPoint("TOPLEFT")
        end
        local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
        cooldown:SetPoint("TOPLEFT", icon, "TOPLEFT", 3, -3)
        cooldown:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -3, 3)
        cooldown:SetDrawBling(false)
        cooldown:SetDrawEdge(false)
        cooldown:SetSwipeColor(0, 0, 0, 0.64)
        -- Ours, so it has no script to replace: the sample's cooldown starts over as it ends.
        cooldown:SetScript("OnCooldownDone", function()
            if stage.situation.cooldown then
                cooldown:SetCooldown(GetTime(), sample.cooldown)
            end
        end)
        button.cooldown = cooldown
        -- A macro's name, as ActionButtonTemplate's Name.
        if sample.macro then
            local name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmallOutline")
            name:SetSize(36, 10)
            name:SetPoint("BOTTOM", 0, 2)
            name:SetText(sample.macro)
            button.Name = name
        end
        -- A click casts nothing, but a spell with a cooldown starts it, once.
        if sample.cooldown then
            button:SetScript("OnClick", function()
                cooldown:SetCooldown(GetTime(), sample.cooldown)
            end)
        end
        -- The key label, above the cooldown and a mark's frame, as Blizzard's text overlay is.
        local overlay = CreateFrame("Frame", nil, button)
        overlay:SetAllPoints()
        overlay:SetFrameLevel(button:GetFrameLevel() + 30)
        local hotkey = overlay:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
        hotkey:SetSize(32, 10)
        hotkey:SetJustifyH("RIGHT")
        hotkey:SetPoint("TOPRIGHT", -4, -5)
        button.HotKey = hotkey
        ns.ActionButtons.SampleKey(button, sample.key)
        stage.buttons[index] = button
    end
end

local function resetBar(stage)
    local situation = stage.situation
    for _, button in ipairs(stage.buttons) do
        local sample = button.sample
        local color = situation.mana and sample.mana and NO_MANA
        button.icon:SetVertexColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1)
        local key = situation.range and sample.range and KEY_RED or KEY_GRAY
        -- With 1, as Blizzard's UpdateHotkeys asks for the short text ("s-3"); wowlua-ls expects
        -- a string there.
        button.HotKey:SetText(GetBindingText(sample.key, 1))
        button.HotKey:SetVertexColor(key[1], key[2], key[3])
        if button.Name then
            button.Name:SetAlpha(1)
        end
        local running = situation.cooldown and sample.cooldown and true or false
        if running ~= (button.running or false) then
            button.running = running
            if running then
                button.cooldown:SetCooldown(GetTime(), sample.cooldown)
            else
                button.cooldown:Clear()
            end
        end
    end
end

Previews.NewStage("actionbar", {
    tab = L.CATEGORY_ACTIONBARS,
    width = #ACTIONS * ACTION + (#ACTIONS - 1) * ACTION_GAP,
    height = ACTION,
    situations = {
        { "range", L.PREVIEW_RANGE },
        { "mana", L.PREVIEW_MANA },
        { "cooldown", L.PREVIEW_COOLDOWN },
    },
    build = buildBar,
    reset = resetBar,
})

-- The buff stage --------------------------------------------------------------------------------
-- A row of the player's buffs as Blizzard's buff frame lays them out: growing leftward from the
-- right end, each icon with Blizzard's rounded time left under it ("2 m"), counting down. One
-- runs out soon and starts over, one has hours left, and one is a tracking buff with no end.
-- `stage.buffs` lists the buttons in Blizzard's order, each with what our module reads off a real
-- one (`Duration`, `timeLeft`: nil for no end) and `sample` (`tracking` for the tracking buff);
-- `stage.place(button, slot)` puts one in a slot, the first at the right end.

local BUFF, BUFF_GAP, BUFF_TEXT = 30, 5, 14
local BUFF_EVERY = 0.25 -- seconds between drawing the row again, for the countdown

-- `spell` is the spell a buff's tooltip is of (SpellName, build 1.60.1.71139, wago.tools); `left`
-- the seconds it starts with, and `loop` the seconds after which a short one starts over.
local BUFFS = {
    { icon = "INV_Potion_62", spell = Spell(17626, "Flask of the Titans"), left = 6720 },
    { icon = "Spell_Holy_Renew", spell = Spell(139, "Renew"), left = 12, loop = 15 },
    { icon = "INV_Misc_Flower_02", spell = Spell(2383, "Find Herbs"), tracking = true },
    { icon = "Spell_Nature_Regeneration", spell = Spell(1126, "Mark of the Wild"), left = 1650 },
    { icon = "Spell_Holy_FistOfJustice", spell = Spell(19740, "Blessing of Might"), left = 250 },
}

local function buildBuffs(stage, frame)
    stage.buffs = {}
    stage.buffsSince = GetTime()
    local width = #BUFFS * BUFF + (#BUFFS - 1) * BUFF_GAP
    function stage.place(button, slot)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", width - slot * BUFF - (slot - 1) * BUFF_GAP, 0)
    end
    for index, sample in ipairs(BUFFS) do
        ---@type table
        local button = CreateFrame("Frame", nil, frame)
        button:SetSize(BUFF, BUFF)
        button.sample = sample
        local icon = button:CreateTexture(nil, "BACKGROUND")
        icon:SetAllPoints()
        icon:SetTexture(ICONS .. sample.icon)
        button.Duration = button:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
        button.Duration:SetPoint("TOP", button, "BOTTOM")
        hoverable(stage, button, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            GameTooltip:SetSpellByID(sample.spell)
            GameTooltip:Show()
        end)
        stage.buffs[index] = button
    end
    -- Ours, and only while a page shows the stage.
    local wait = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        wait = wait - elapsed
        if wait <= 0 then
            wait = BUFF_EVERY
            Previews.Paint(stage.name)
        end
    end)
end

-- Each buff in Blizzard's place with Blizzard's text: gold, and white in its last half minute.
local function resetBuffs(stage)
    local elapsed = GetTime() - stage.buffsSince
    local abbreviate = _G.SecondsToTimeAbbrev
    for index, button in ipairs(stage.buffs) do
        local sample = button.sample
        local left
        if sample.loop then
            left = (sample.left - elapsed) % sample.loop
        elseif sample.left then
            left = max(1, sample.left - elapsed % 120)
        end
        button.timeLeft = left
        stage.place(button, index)
        button:SetAlpha(1)
        button:EnableMouse(true)
        local duration = button.Duration
        duration:SetAlpha(1)
        if left and abbreviate then
            duration:SetFormattedText(abbreviate(left))
            local color = left < (_G.BUFF_DURATION_WARNING_TIME or 31) and HIGHLIGHT_FONT_COLOR
                or NORMAL_FONT_COLOR
            duration:SetVertexColor(color.r, color.g, color.b)
        else
            duration:SetText("")
        end
    end
end

Previews.NewStage("buffs", {
    width = #BUFFS * BUFF + (#BUFFS - 1) * BUFF_GAP,
    height = BUFF + BUFF_TEXT,
    build = buildBuffs,
    reset = resetBuffs,
})
