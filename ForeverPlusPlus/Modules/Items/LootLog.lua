-- Loot Log: what you loot, as a few lines on screen with each item's icon, like a small chat
-- window of loot alone, that fade out one at a time. It reads the game's own loot lines in chat
-- (CHAT_MSG_LOOT, CHAT_MSG_CURRENCY, CHAT_MSG_MONEY, through ns.Loot), so it shows the same loot
-- the chat window does, however it was taken: with Fast Loot, by hand, or from a quest. Hide Loot
-- in Chat then takes those lines out of the chat windows. By default the log is click-through, so
-- it never catches a click meant for the world behind it. Tooltips makes its lines, and only its
-- lines, take the mouse: pointing at one shows its item's or currency's tooltip and holds it up
-- until the mouse leaves, and a Shift click links it in chat.
local _, ns = ...

local ipairs, format, tremove, GetTime = ipairs, string.format, table.remove, GetTime
local max = math.max
local CreateFrame, UIParent, C_Item, C_CurrencyInfo = CreateFrame, UIParent, C_Item, C_CurrencyInfo
local GameTooltip, IsModifiedClick = GameTooltip, IsModifiedClick

local L = ns.L

local module = ns.NewModule("LootLog", L.LOOTLOG_DESC, {
    enabled = false,
    items = true,
    quality = 0, -- the lowest item quality shown, Enum.ItemQuality (0 Poor to 4 Epic)
    currency = true,
    money = true,
    group = false, -- party and raid members' items too
    fade = true,
    duration = 10, -- seconds a line shows before it fades
    lines = 8,
    mouse = false, -- the lines take the mouse, for tooltips and Shift click
    hideInChat = false,
    outline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the chat font's own
    smooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    -- Seen through, like a chat window: no border and no background, unlike the 80% other styled
    -- boxes start at, since the log sits over the world.
    border = false,
    borderStyle = "tooltip", -- the border's look: a tooltip's, or "hud", the player frame's bronze rim
    borderSize = 100, -- percent: its thickness, the art's own at 100
    background = 0,
    scale = 100, -- percent
    x = -450, -- the log's offset from the center of the screen: by default, above the chat window
    y = -60,
})
module.title = L.LOOTLOG_TITLE
module.category = "items"
module.quickToggle = "loot"
module.added = "1.10.0"

module.options = ns.Options({
    { key = "items", name = L.LOOTLOG_ITEMS, description = L.LOOTLOG_ITEMS_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    {
        key = "quality", name = L.LOOTLOG_QUALITY, description = L.LOOTLOG_QUALITY_DESC,
        requires = "items", section = L.LOOTLOG_SECTION_SHOW,
        choices = {
            { 0, L.LOOTLOG_QUALITY_POOR },
            { 1, L.LOOTLOG_QUALITY_COMMON },
            { 2, L.LOOTLOG_QUALITY_UNCOMMON },
            { 3, L.LOOTLOG_QUALITY_RARE },
            { 4, L.LOOTLOG_QUALITY_EPIC },
        },
    },
    { key = "group", name = L.LOOTLOG_GROUP, description = L.LOOTLOG_GROUP_DESC,
        requires = "items", section = L.LOOTLOG_SECTION_SHOW },
    { key = "currency", name = L.LOOTLOG_CURRENCY, description = L.LOOTLOG_CURRENCY_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    { key = "money", name = L.LOOTLOG_MONEY, description = L.LOOTLOG_MONEY_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    { key = "fade", name = L.LOOTLOG_FADE, description = L.LOOTLOG_FADE_DESC, slider = "duration",
        section = L.LOOTLOG_SECTION_LINES },
    {
        key = "duration", name = L.LOOTLOG_DURATION, description = L.LOOTLOG_DURATION_DESC,
        requires = "fade", min = 5, max = 60, step = 5, format = ns.Text.Seconds,
        section = L.LOOTLOG_SECTION_LINES,
    },
    { key = "lines", name = L.LOOTLOG_LINES, description = L.LOOTLOG_LINES_DESC,
        min = 3, max = 20, step = 1, format = "%d", section = L.LOOTLOG_SECTION_LINES },
    { key = "mouse", name = L.LOOTLOG_MOUSE, description = L.LOOTLOG_MOUSE_DESC,
        section = L.LOOTLOG_SECTION_LINES },
    ns.Fonts.TextOptions(nil, { section = L.LOOTLOG_SECTION_LINES, added = "1.11.0" }),
    -- The frame: its scale (Edit Mode's slider too) and the box's look.
    ns.EditMode.ScaleOption(nil, { section = L.EDITMODE_SECTION }),
    ns.Frames.BoxOptions(nil, { section = L.EDITMODE_SECTION, style = { added = "1.11.0" } }),
    { key = "hideInChat", name = L.LOOTLOG_HIDE_CHAT, description = L.LOOTLOG_HIDE_CHAT_DESC,
        section = L.SECTION_CHAT },
})

local WIDTH = 300
local LINE_HEIGHT, ICON = 16, 14
local PAD = 6 -- inside the box, so a border doesn't touch the lines
local FADE = 2 -- seconds a line takes to fade out
local MERGE = 10 -- seconds: the same loot again within this adds to its line instead
local COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"

local EVENTS = { "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY", "CHAT_MSG_MONEY" }

-- What the log shows ----------------------------------------------------------------------------

-- An item's quality and icon, nil while the client hasn't the item yet.
local function itemInfo(link)
    local quality = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(link)
    local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(link)
    return quality, icon
end

-- Whether a loot line read by ns.Loot is one the log shows, by the options.
local function wanted(entry)
    local db = module.db
    if entry.kind == "money" then
        return db.money
    elseif entry.kind == "currency" then
        return db.currency
    end
    if not db.items or (entry.who and not db.group) then
        return false
    end
    local quality = itemInfo(entry.link)
    -- Not known yet: shown, rather than lost.
    return not (ns.IsNumber(quality) and quality < (db.quality or 0))
end

-- The lines ---------------------------------------------------------------------------------------

local frame
local shown = {} -- the lines up, oldest first
local pool = {}
local hovered -- the line under the mouse, with Tooltips on: held up, unfaded, until it leaves

local function layout()
    for i, line in ipairs(shown) do
        line:ClearAllPoints()
        line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, PAD + (#shown - i) * LINE_HEIGHT)
    end
end

local function size()
    frame:SetSize(WIDTH, module.db.lines * LINE_HEIGHT + PAD * 2)
end

-- The mouse is off a line, or the line is going: our tooltip on it goes too.
local function unhover(line)
    if hovered == line then
        hovered = nil
    end
    if GameTooltip:GetOwner() == line then
        GameTooltip:Hide()
    end
end

local function release(line)
    line.fade:Stop()
    unhover(line)
    line:EnableMouse(false)
    line:Hide()
    for i, other in ipairs(shown) do
        if other == line then
            tremove(shown, i)
            break
        end
    end
    pool[#pool + 1] = line
end

local function clear()
    while #shown > 0 do
        release(shown[1])
    end
end

-- Starts a line's fade again from the top, or holds it up when Fade Out is off or the mouse is on
-- it.
local function restart(line)
    line.fade:Stop()
    line:SetAlpha(1)
    if module.db.fade and not line.sample and hovered ~= line then
        line.alpha:SetStartDelay(module.db.duration)
        line.fade:Play()
    end
end

-- Tooltips: only a line of real loot takes the mouse, never the box around the lines, so the
-- world behind gets every click it can. A sample line in Edit Mode takes none, leaving the box's
-- own selection the drag.
local function setMouse(line)
    line:EnableMouse(module.db.mouse and not line.sample or false)
end

-- The link a line's tooltip and Shift click use, between |H and |h; nil for money.
local function lineLink(line)
    local link = line.entry.kind ~= "money" and line.entry.link
    return ns.IsText(link, true) and link:match("|H(.-)|h") or nil
end

-- Pointing at a line holds it up, its fade stopped, and shows its tooltip to the right of the
-- line, as the loot window's items show theirs.
local function onEnter(line)
    hovered = line
    restart(line)
    local link = lineLink(line)
    if link and ns.Chat.HasTooltip(link) then
        GameTooltip:SetOwner(line, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(link)
    end
end

local function onLeave(line)
    unhover(line)
    restart(line)
end

-- A Shift click links the item or currency in the chat box being typed in, the part of
-- HandleModifiedItemClick that links (ItemButtonTemplate.lua, wow-ui-source's `forever` branch):
-- ChatFrameUtil.InsertLink, which does nothing without a box open. Ctrl click's dressing room is
-- left out, as nothing here is worn.
local function onMouseUp(line, button)
    if button ~= "LeftButton" or not IsModifiedClick("CHATLINK") then
        return
    end
    local link = line.entry.kind ~= "money" and line.entry.link
    local util = _G.ChatFrameUtil
    local insert = util and util.InsertLink or _G.ChatEdit_InsertLink
    if ns.IsText(link, true) and insert then
        insert(link)
    end
end

-- What a line is drawn with: its icon and its text. A real line's, and a sample's on the
-- module's page.
local function dressLine(line)
    line:SetSize(WIDTH - PAD * 2, LINE_HEIGHT)
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(ICON, ICON)
    line.icon:SetPoint("LEFT")
    line.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- the icon's own edge trimmed, as the bags do
    line.text = line:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    line.text:SetPoint("LEFT", line.icon, "RIGHT", 4, 0)
    line.text:SetPoint("RIGHT")
    line.text:SetJustifyH("LEFT")
    line.text:SetWordWrap(false)
end

local function newLine()
    ---@type table
    local line = CreateFrame("Frame", nil, frame)
    line:SetScript("OnEnter", onEnter)
    line:SetScript("OnLeave", onLeave)
    line:SetScript("OnMouseUp", onMouseUp)
    line:EnableMouse(false) -- until setMouse, with Tooltips on
    dressLine(line)
    -- The fade: an alpha animation that waits Show For, then fades, then gives the line back. The
    -- game runs it, so nothing of ours ticks while lines are up.
    local group = line:CreateAnimationGroup()
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(0)
    alpha:SetDuration(FADE)
    group:SetScript("OnFinished", function()
        release(line)
        layout()
    end)
    line.fade, line.alpha = group, alpha
    return line
end

local function paint(line)
    local entry = line.entry
    local text
    if entry.kind == "money" then
        text = entry.copper and ns.Money(entry.copper) or entry.money
    else
        text = entry.link
        if entry.count > 1 then
            text = format(L.LOOTLOG_COUNT, text, entry.count)
        end
        if entry.who then
            text = format(L.LOOTLOG_WHO, entry.who, text)
        end
    end
    ns.Fonts.Apply(line.text, nil, nil, module.db.outline, module.db.smooth)
    line.text:SetText(text)
    line.icon:SetTexture(entry.icon or 134400) -- the question mark icon, INV_Misc_QuestionMark
end

-- The lines up now in Outline and Smooth Text as set (a line taken from the pool gets them as it's
-- painted).
local function restyle()
    for _, line in ipairs(shown) do
        ns.Fonts.Apply(line.text, nil, nil, module.db.outline, module.db.smooth)
    end
end
ns.Fonts.Follow(module, restyle)

-- The line already up for the same loot, added to within MERGE seconds.
local function sameLine(entry)
    for i = #shown, 1, -1 do
        local line = shown[i]
        local other = line.entry
        if other.kind == entry.kind and other.link == entry.link and other.who == entry.who
            and GetTime() - line.at <= MERGE and not line.sample then
            return line
        end
    end
end

-- A line's own copy of a loot entry, with the icon it shows.
local function lineEntry(entry)
    local own = {
        kind = entry.kind, link = entry.link, count = entry.count, who = entry.who,
        copper = entry.copper, money = entry.money,
    }
    if entry.kind == "item" then
        local _, icon = itemInfo(entry.link)
        own.icon = icon
    elseif entry.kind == "currency" then
        local info = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfoFromLink
            and C_CurrencyInfo.GetCurrencyInfoFromLink(entry.link)
        own.icon = info and info.iconFileID
    else
        own.icon = COIN_ICON
    end
    return own
end

local function add(entry, sample)
    local line = not sample and sameLine(entry)
    if line then
        -- The same again: one line with the counts summed, moved to the newest place.
        local other = line.entry
        if entry.kind == "money" then
            if other.copper and entry.copper then
                other.copper = other.copper + entry.copper
            else
                other.copper, other.money = entry.copper, entry.money
            end
        else
            other.count = other.count + entry.count
        end
        for i, up in ipairs(shown) do
            if up == line then
                tremove(shown, i)
                break
            end
        end
    else
        line = tremove(pool) or newLine()
        line.entry = lineEntry(entry)
    end
    line.sample = sample
    line.at = GetTime()
    shown[#shown + 1] = line
    while #shown > module.db.lines do
        release(shown[1])
    end
    paint(line)
    line:Show()
    setMouse(line)
    restart(line)
    layout()
end

local function onLoot(event, text)
    local entry = ns.Loot.ParseCached(event, text)
    if entry and wanted(entry) then
        add(entry)
    end
end

-- Hide Loot in Chat: a chat filter that hides a line when the log shows it.
local function chatFilter(_, event, text)
    local entry = ns.Loot.ParseCached(event, text)
    return entry ~= nil and wanted(entry) and true or false
end

local function setChatFilter(on)
    for _, event in ipairs(EVENTS) do
        if on then
            ns.Chat.AddFilter(event, chatFilter)
        else
            ns.Chat.RemoveFilter(event, chatFilter)
        end
    end
end

-- The look ----------------------------------------------------------------------------------------

local function newFrame()
    -- The box Flight Timer's bar is drawn in. It takes no mouse, even with Tooltips on, when only
    -- the lines do: the world behind it gets the click.
    local f = ns.Frames.StyledBox(UIParent)
    f:EnableMouse(false)
    f:Hide()
    return f
end

local function place()
    size()
    frame:SetScale(module.db.scale / 100)
    ns.Frames.StyleBox(frame, module.db.border, module.db.background, module.db.borderStyle,
        module.db.borderSize)
    ns.EditMode.Place(frame, module.db.x, module.db.y)
    while #shown > module.db.lines do
        release(shown[1])
    end
    layout()
end

-- Made-up loot, for Edit Mode and the Screenshots tool: a few cloths and ores and some coin.
local SAMPLES = {
    { id = ns.GameData.Item(2589, "Linen Cloth"), count = 4 },
    { id = ns.GameData.Item(2770, "Copper Ore"), count = 2 },
    { id = ns.GameData.Item(2318, "Light Leather"), count = 1 },
}
local SAMPLE_COPPER = 12345 -- 1 gold, 23 silver, 45 copper

-- The made-up loot as entries, oldest first: the items the client has by now, then the coin.
local function sampleEntries()
    local entries = {}
    for _, sample in ipairs(SAMPLES) do
        local _, link = C_Item.GetItemInfo(sample.id)
        if link then
            entries[#entries + 1] = { kind = "item", link = link, count = sample.count }
        end
    end
    entries[#entries + 1] = { kind = "money", copper = SAMPLE_COPPER }
    return entries
end

local function showSamples()
    clear()
    for _, entry in ipairs(sampleEntries()) do
        add(entry, true)
    end
end

-- Asks the client for the samples' items, so they're there by the time Edit Mode opens.
local function loadSamples()
    if C_Item.RequestLoadItemDataByID then
        for _, sample in ipairs(SAMPLES) do
            C_Item.RequestLoadItemDataByID(sample.id)
        end
    end
end

-- The log on the module's page: a second box with the made-up loot in it, as many lines as
-- Lines allows, in the look the options give it. Its lines don't fade, and with Tooltips on one
-- shows its item's tooltip under the mouse as a real line does.
local function sampleEnter(line)
    local link = module.db.mouse and lineLink(line)
    if link and ns.Chat.HasTooltip(link) then
        GameTooltip:SetOwner(line, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(link)
    end
end

local function sampleLeave(line)
    if GameTooltip:GetOwner() == line then
        GameTooltip:Hide()
    end
end

module.preview = {
    stage = "frame",
    build = function(parent)
        local box = ns.Frames.StyledBox(parent)
        box.lines = {}
        loadSamples()
        return box
    end,
    paint = function(stage)
        local box, db = stage.sample, module.db
        box:SetScale(db.scale / 100)
        box:SetSize(WIDTH, db.lines * LINE_HEIGHT + PAD * 2)
        ns.Frames.StyleBox(box, db.border, db.background, db.borderStyle, db.borderSize)
        local entries = sampleEntries()
        local first = max(1, #entries - db.lines + 1) -- the newest, where there are more than fit
        local count = #entries - first + 1
        for index = 1, max(count, #box.lines) do
            local line = box.lines[index]
            if index > count then
                line:Hide()
            else
                if not line then
                    line = CreateFrame("Frame", nil, box)
                    dressLine(line)
                    line:EnableMouse(true)
                    line:SetScript("OnEnter", sampleEnter)
                    line:SetScript("OnLeave", sampleLeave)
                    box.lines[index] = line
                end
                line.entry = lineEntry(entries[first + index - 1])
                paint(line)
                line:ClearAllPoints()
                line:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", PAD, PAD + (count - index) * LINE_HEIGHT)
                line:Show()
            end
        end
    end,
}

-- In Edit Mode the log shows made-up loot, so it can be placed.
local function editMode(active)
    if active then
        showSamples()
    else
        clear()
    end
end

module.screenshot = {
    id = "lootlog",
    name = L.LOOTLOG_TITLE,
    open = showSamples,
    isShown = function() return frame and frame:IsVisible() and #shown > 0 or false end,
    close = clear,
}

function module:OnEnable()
    frame = frame or newFrame()
    place()
    frame:Show()
    loadSamples()
    for _, event in ipairs(EVENTS) do
        if ns.HasEvent(event) then
            self:On(event, onLoot)
        end
    end
    setChatFilter(self.db.hideInChat)
    ns.EditMode.RegisterModule(self, frame, L.LOOTLOG_TITLE, place, editMode)
end

function module:OnDisable()
    setChatFilter(false)
    if frame then
        ns.EditMode.Unregister(frame)
        clear()
        frame:Hide()
    end
end

function module:OnOptionChanged(option)
    if option == "hideInChat" then
        setChatFilter(self.db.hideInChat)
    elseif option == "mouse" then
        for _, line in ipairs(shown) do
            setMouse(line)
        end
        -- Turned off under the mouse: the line it held lets go and fades as the others do.
        local held = hovered
        if held and not self.db.mouse then
            unhover(held)
            restart(held)
        end
    elseif option == "fade" or option == "duration" then
        for _, line in ipairs(shown) do
            restart(line)
        end
    elseif option == "outline" or option == "smooth" then
        restyle()
    elseif frame then
        place()
    end
end
