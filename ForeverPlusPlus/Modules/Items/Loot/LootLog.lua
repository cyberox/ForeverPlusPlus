-- Loot's Loot Log (a module of its own, LootLog, up to 1.10.0): what you loot, as a few lines on
-- screen with each item's icon, like a small chat window of loot alone, that fade out one at a
-- time. Its place, scale, and text look are `log...` keys, since Loot Rolls has a frame too. It
-- reads the game's own loot lines in chat
-- (CHAT_MSG_LOOT, CHAT_MSG_CURRENCY, CHAT_MSG_MONEY, through ns.Loot), so it shows the same loot
-- the chat window does, however it was taken: with Fast Loot, by hand, or from a quest. Hide Loot
-- in Chat then takes those lines out of the chat windows. By default the log is click-through, so
-- it never catches a click meant for the world behind it. Tooltips makes its lines, and only its
-- lines, take the mouse: pointing at one shows its item's or currency's tooltip and holds it up
-- until the mouse leaves, and a Shift click links it in chat.
--
-- Reputation and Experience add lines that aren't loot: reputation from its own chat lines
-- (CHAT_MSG_COMBAT_FACTION_CHANGE, ns.Loot too), and experience from how much the player's own
-- changed (PLAYER_XP_UPDATE), so no chat text is read for it.
--
-- Attach to Chat Window anchors the log to the main chat window (ChatFrame1), on top of its tabs
-- or at its right, so it follows the window as it moves and resizes. Meanwhile it's out of Edit
-- Mode's frames, and its own place (logX, logY) is kept for when it's Off again.
local _, ns = ...

local ipairs, format, tremove, GetTime = ipairs, string.format, table.remove, GetTime
local max, abs = math.max, math.abs
local CreateFrame, UIParent, C_Item, C_CurrencyInfo = CreateFrame, UIParent, C_Item, C_CurrencyInfo
local GameTooltip, IsModifiedClick, GRAY_FONT_COLOR = GameTooltip, IsModifiedClick, GRAY_FONT_COLOR
local UnitXP, UnitXPMax = UnitXP, UnitXPMax

local L = ns.L

local module = ns.modules.Loot:NewPart({
    key = "lootLog", name = L.LOOTLOG_TITLE, description = L.LOOTLOG_DESC,
    section = L.LOOTLOG_TITLE,
}, {
    lootLog = false,
    items = true,
    quality = 0, -- the lowest item quality shown, Enum.ItemQuality (0 Poor to 4 Epic)
    currency = true,
    money = true,
    group = false, -- party and raid members' items too
    reputation = false,
    experience = false,
    fade = true,
    duration = 10, -- seconds a line shows before it fades
    keep = false, -- an item of keepQuality or better shows for keepDuration instead
    keepDuration = 30, -- seconds
    keepQuality = 3, -- Enum.ItemQuality: Rare
    lines = 8,
    mouse = false, -- the lines take the mouse, for tooltips and Shift click
    total = false, -- how many of the item the bags hold now, after its line
    value = "off", -- what your own item is worth, at the line's far side: "vendor" or "auction"
    sound = "off", -- a key of ns.Sounds.CHOICES, for an item of soundQuality or better
    soundQuality = 3, -- Enum.ItemQuality: Rare
    width = 300, -- pixels
    logGrow = "up", -- where a new line comes in: "up" from the bottom, or "down" from the top
    align = "left", -- the side the lines start from: "left", or "right" with the icon last
    hideInChat = false,
    logOutline = "global", -- ns.Fonts.GLOBAL: Text Style's, else the chat font's own
    logSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
    -- Seen through, like a chat window: no border and no background, unlike the 80% other styled
    -- boxes start at, since the log sits over the world.
    border = false,
    borderStyle = "tooltip", -- the border's look: a tooltip's, or "hud", the player frame's bronze rim
    borderSize = 100, -- percent: its thickness, the art's own at 100
    background = 0,
    logScale = 100, -- percent
    logX = -450, -- the log's offset from the center of the screen: by default, above the chat window
    logY = -60,
    -- Attach to Chat Window: "top" (above the main chat window's tabs, as wide as it) or "right"
    -- (beside it); logX and logY are kept meanwhile and used again when it's "off".
    chatDock = "off",
})
module.quickToggle = "loot"
module.added = "1.10.0"

local QUALITIES = {
    { 0, L.LOOTLOG_QUALITY_POOR },
    { 1, L.LOOTLOG_QUALITY_COMMON },
    { 2, L.LOOTLOG_QUALITY_UNCOMMON },
    { 3, L.LOOTLOG_QUALITY_RARE },
    { 4, L.LOOTLOG_QUALITY_EPIC },
}

module:AddOptions(ns.Options({
    { key = "items", name = L.LOOTLOG_ITEMS, description = L.LOOTLOG_ITEMS_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    {
        key = "quality", name = L.LOOTLOG_QUALITY, description = L.LOOTLOG_QUALITY_DESC,
        requires = "items", section = L.LOOTLOG_SECTION_SHOW, choices = QUALITIES,
    },
    { key = "group", name = L.LOOTLOG_GROUP, description = L.LOOTLOG_GROUP_DESC,
        requires = "items", section = L.LOOTLOG_SECTION_SHOW },
    { key = "currency", name = L.LOOTLOG_CURRENCY, description = L.LOOTLOG_CURRENCY_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    { key = "money", name = L.LOOTLOG_MONEY, description = L.LOOTLOG_MONEY_DESC,
        section = L.LOOTLOG_SECTION_SHOW },
    { key = "reputation", name = L.LOOTLOG_REPUTATION, description = L.LOOTLOG_REPUTATION_DESC,
        section = L.LOOTLOG_SECTION_SHOW, added = "2.0.0" },
    { key = "experience", name = L.LOOTLOG_EXPERIENCE, description = L.LOOTLOG_EXPERIENCE_DESC,
        section = L.LOOTLOG_SECTION_SHOW, added = "2.0.0" },
    { key = "fade", name = L.LOOTLOG_FADE, description = L.LOOTLOG_FADE_DESC, slider = "duration",
        section = L.LOOTLOG_SECTION_LINES },
    {
        key = "duration", name = L.LOOTLOG_DURATION, description = L.LOOTLOG_DURATION_DESC,
        requires = "fade", min = 5, max = 60, step = 5, format = ns.Text.Seconds,
        section = L.LOOTLOG_SECTION_LINES,
    },
    { key = "keep", name = L.LOOTLOG_KEEP, description = L.LOOTLOG_KEEP_DESC, slider = "keepDuration",
        requires = "fade", section = L.LOOTLOG_SECTION_LINES, added = "2.0.0" },
    {
        key = "keepDuration", name = L.LOOTLOG_KEEP, description = L.LOOTLOG_KEEP_DESC,
        requires = "keep", min = 15, max = 300, step = 15, format = ns.Text.Seconds,
        section = L.LOOTLOG_SECTION_LINES, added = "2.0.0",
    },
    { key = "keepQuality", name = L.LOOTLOG_KEEP_QUALITY, description = L.LOOTLOG_KEEP_QUALITY_DESC,
        requires = "keep", section = L.LOOTLOG_SECTION_LINES, choices = QUALITIES, added = "2.0.0" },
    { key = "lines", name = L.LOOTLOG_LINES, description = L.LOOTLOG_LINES_DESC,
        min = 3, max = 20, step = 1, format = "%d", section = L.LOOTLOG_SECTION_LINES },
    { key = "mouse", name = L.LOOTLOG_MOUSE, description = L.LOOTLOG_MOUSE_DESC,
        section = L.LOOTLOG_SECTION_LINES },
    { key = "total", name = L.LOOTLOG_TOTAL, description = L.LOOTLOG_TOTAL_DESC,
        section = L.LOOTLOG_SECTION_LINES, added = "2.0.0" },
    { key = "value", name = L.LOOTLOG_VALUE, description = L.LOOTLOG_VALUE_DESC,
        section = L.LOOTLOG_SECTION_LINES, added = "2.0.0",
        choices = { { "off", L.LOOTLOG_VALUE_OFF }, { "vendor", L.LOOTLOG_VALUE_VENDOR },
            { "auction", L.LOOTLOG_VALUE_AUCTION } } },
    ns.Fonts.TextOptions("log", { section = L.LOOTLOG_SECTION_LINES, added = "2.0.0" }),
    ns.Sounds.Option("sound", { description = L.LOOTLOG_SOUND_DESC,
        section = L.LOOTLOG_SECTION_LINES, added = "2.0.0" }),
    { key = "soundQuality", name = L.LOOTLOG_SOUND_QUALITY, description = L.LOOTLOG_SOUND_QUALITY_DESC,
        requires = "sound", section = L.LOOTLOG_SECTION_LINES, choices = QUALITIES, added = "2.0.0" },
    -- The frame: its scale (Edit Mode's slider too), its shape, and the box's look.
    ns.EditMode.ScaleOption("logScale", { section = L.EDITMODE_SECTION }),
    { key = "chatDock", name = L.LOOTLOG_CHAT_DOCK, description = L.LOOTLOG_CHAT_DOCK_DESC,
        section = L.EDITMODE_SECTION, added = "2.0.0",
        choices = { { "off", L.LOOTLOG_CHAT_DOCK_OFF }, { "top", L.POSITION_TOP },
            { "right", L.POSITION_RIGHT } } },
    { key = "width", name = L.COMPASSBAR_WIDTH, description = L.LOOTLOG_WIDTH_DESC,
        min = 150, max = 500, step = 10, format = L.ICONMARK_PIXELS,
        section = L.EDITMODE_SECTION, added = "2.0.0" },
    { key = "logGrow", name = L.LOOTLOG_GROW, description = L.LOOTLOG_GROW_DESC,
        section = L.EDITMODE_SECTION, added = "2.0.0",
        choices = { { "up", L.POSITION_BOTTOM }, { "down", L.POSITION_TOP } } },
    { key = "align", name = L.TOOLTIP_ALIGN, description = L.LOOTLOG_ALIGN_DESC,
        section = L.EDITMODE_SECTION, added = "2.0.0",
        choices = { { "left", L.POSITION_LEFT }, { "right", L.POSITION_RIGHT } } },
    ns.Frames.BoxOptions(nil, { section = L.EDITMODE_SECTION, style = { added = "2.0.0" } }),
    { key = "hideInChat", name = L.LOOTLOG_HIDE_CHAT, description = L.LOOTLOG_HIDE_CHAT_DESC,
        section = L.SECTION_CHAT },
}))

local LINE_HEIGHT, ICON = 16, 14
local PAD = 6 -- inside the box, so a border doesn't touch the lines
local FADE = 2 -- seconds a line takes to fade out
local MERGE = 10 -- seconds: the same loot again within this adds to its line instead
local COIN_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
-- The icons of a reputation line and an experience line, which have none of their own.
local REPUTATION_ICON = "Interface\\Icons\\Achievement_Reputation_01"
local EXPERIENCE_ICON = "Interface\\Icons\\XP_Icon"
-- The chat line each of those would be, for its colour (ChatTypeInfo).
local CHAT_TYPE = { reputation = "COMBAT_FACTION_CHANGE", experience = "COMBAT_XP_GAIN" }

local EVENTS = { "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY", "CHAT_MSG_MONEY", "CHAT_MSG_COMBAT_FACTION_CHANGE" }
local XP_CHAT = "CHAT_MSG_COMBAT_XP_GAIN" -- hidden with Hide Loot in Chat while Experience is on

-- Value needs prices only for the auction's.
module.notice = {
    text = L.AUCTIONPRICES_NEEDED,
    description = L.LOOTLOG_NO_PRICES_DESC,
    goTo = { module = "AuctionHouse", key = "auctionPrices" },
    shown = function()
        return module.db.value == "auction" and not ns.Prices.Available()
    end,
}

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
    elseif entry.kind == "reputation" then
        return db.reputation
    elseif entry.kind == "experience" then
        return db.experience
    end
    if not db.items or (entry.who and not db.group) then
        return false
    end
    local quality = itemInfo(entry.link)
    -- Not known yet: shown, rather than lost.
    return not (ns.IsNumber(quality) and quality < (db.quality or 0))
end

-- How long a line of this loot shows before it fades: Show For, or Keep Good Items' longer time
-- for an item of its quality or better.
local function showFor(entry)
    local db = module.db
    if db.keep and ns.IsNumber(entry.quality) and entry.quality >= db.keepQuality then
        return max(db.duration, db.keepDuration)
    end
    return db.duration
end

-- What your own item's line is worth by Value, in copper: one's price times how many. Nil for
-- anything else, and for an item with no price.
local function worth(entry)
    local how = module.db.value
    if how == "off" or entry.kind ~= "item" or entry.who then
        return nil
    end
    local each
    if how == "vendor" then
        each = ns.Prices.Vendor(entry.link)
    else
        local id = C_Item.GetItemInfoInstant(entry.link)
        each = id and ns.Prices.Auction(id)
    end
    return ns.IsNumber(each) and each > 0 and each * entry.count or nil
end

-- The lines ---------------------------------------------------------------------------------------

local frame
local shown = {} -- the lines up, oldest first
local pool = {}
local hovered -- the line under the mouse, with Tooltips on: held up, unfaded, until it leaves

-- The real log's width: Width, or the chat window's while it's attached along its top.
local logWidth

-- Puts a line in a box, `back` lines from the newest: up from the bottom, or down from the top
-- with New Lines At on Top, and as wide as the box is inside.
local function anchor(line, box, back)
    local db = module.db
    line:SetWidth((box == frame and logWidth or db.width) - PAD * 2)
    line:ClearAllPoints()
    if db.logGrow == "down" then
        line:SetPoint("TOPLEFT", box, "TOPLEFT", PAD, -(PAD + back * LINE_HEIGHT))
    else
        line:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", PAD, PAD + back * LINE_HEIGHT)
    end
end

local function layout()
    for i, line in ipairs(shown) do
        anchor(line, frame, #shown - i)
    end
end

-- A box's size for the settings: the real log's, and the sample's.
local function boxSize()
    return module.db.width, module.db.lines * LINE_HEIGHT + PAD * 2
end

-- Attach to Chat Window: the main chat window and the side the log sits on, or nil while the log
-- has its own place. Only our frame is anchored to it; the chat window is never touched.
local function dockedTo()
    local side, chat = module.db.chatDock, _G.ChatFrame1
    if (side == "top" or side == "right") and chat then
        return chat, side
    end
end

local function size()
    local width, height = boxSize()
    local chat, side = dockedTo()
    if side == "top" then
        -- As wide as the chat window, its text lined up with the chat's.
        width = chat:GetWidth() * chat:GetEffectiveScale() / frame:GetEffectiveScale() + PAD * 2
    end
    logWidth = width
    frame:SetSize(width, height)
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
        line.alpha:SetStartDelay(showFor(line.entry))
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
    line:SetSize(1, LINE_HEIGHT) -- as wide as its box, once it's put in one (anchor)
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(ICON, ICON)
    line.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- the icon's own edge trimmed, as the bags do
    line.text = line:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    line.text:SetWordWrap(false)
    -- Value: what the item is worth, at the far side. As wide as its text, so nothing when empty.
    line.value = line:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    line.value:SetWordWrap(false)
end

-- A line's two texts in Outline and Smooth Text as set.
local function styleLine(line)
    ns.Fonts.Apply(line.text, nil, nil, module.db.logOutline, module.db.logSmooth)
    ns.Fonts.Apply(line.value, nil, nil, module.db.logOutline, module.db.logSmooth)
end

-- The icon and text on the side Alignment says: the icon first on the left, last on the right,
-- and the value at the other side, the text stopping short of it.
local function alignLine(line)
    local right = module.db.align == "right"
    if line.right == right then
        return
    end
    line.right = right
    local icon, text, value = line.icon, line.text, line.value
    icon:ClearAllPoints()
    text:ClearAllPoints()
    value:ClearAllPoints()
    if right then
        icon:SetPoint("RIGHT")
        value:SetPoint("LEFT")
        text:SetPoint("RIGHT", icon, "LEFT", -4, 0)
        text:SetPoint("LEFT", value, "RIGHT", 6, 0)
        text:SetJustifyH("RIGHT")
    else
        icon:SetPoint("LEFT")
        value:SetPoint("RIGHT")
        text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        text:SetPoint("RIGHT", value, "LEFT", -6, 0)
        text:SetJustifyH("LEFT")
    end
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
    elseif CHAT_TYPE[entry.kind] then
        -- Reputation by its faction, experience by the word, then how much, in the colour chat
        -- writes that line in.
        local label = entry.kind == "experience" and L.LOOTLOG_EXPERIENCE or entry.name
        text = format(entry.count < 0 and L.LOOTLOG_LOSS or L.LOOTLOG_GAIN, label,
            ns.Text.Number(abs(entry.count)))
        local types = _G.ChatTypeInfo
        local color = types and types[CHAT_TYPE[entry.kind]]
        if color and color.r then
            text = ns.Colors.Text(color, text)
        end
    else
        text = entry.link
        if entry.count > 1 then
            text = format(L.LOOTLOG_COUNT, text, entry.count)
        end
        if entry.who then
            text = format(L.LOOTLOG_WHO, entry.who, text)
        elseif module.db.total and entry.kind == "item" then
            -- Bag Total: what the bags hold now (a made-up line brings its own). A line
            -- written before the loot reached the bags is written again as it does.
            local total = entry.total or C_Item.GetItemCount(entry.link)
            if ns.IsNumber(total) and total > 0 then
                text = format(L.LOOTLOG_TOTAL_TEXT, text, total)
            end
        end
    end
    alignLine(line)
    styleLine(line)
    line.text:SetText(text)
    local copper = worth(entry)
    line.value:SetText(copper and ns.Colors.Text(GRAY_FONT_COLOR, ns.Money(copper)) or "")
    line.icon:SetTexture(entry.icon or 134400) -- the question mark icon, INV_Misc_QuestionMark
end

-- The lines up now in Outline and Smooth Text as set (a line taken from the pool gets them as it's
-- painted).
local function restyle()
    for _, line in ipairs(shown) do
        styleLine(line)
    end
end
ns.Fonts.Follow(module, restyle)

-- Every line up written again: its side, and with Bag Total what the bags hold now.
local function repaint()
    for _, line in ipairs(shown) do
        paint(line)
    end
end
-- Loot reaches the bags after the chat line that tells of it.
module:OnWhile("total", { BAG_UPDATE_DELAYED = repaint })

-- The line already up for the same loot, added to within MERGE seconds.
local function sameLine(entry)
    for i = #shown, 1, -1 do
        local line = shown[i]
        local other = line.entry
        if other.kind == entry.kind and other.link == entry.link and other.who == entry.who
            and other.name == entry.name and GetTime() - line.at <= MERGE and not line.sample then
            return line
        end
    end
end

-- A line's own copy of a loot entry, with the icon it shows.
local function lineEntry(entry)
    local own = {
        kind = entry.kind, link = entry.link, count = entry.count, who = entry.who,
        copper = entry.copper, money = entry.money, total = entry.total, name = entry.name,
    }
    if entry.kind == "item" then
        own.quality, own.icon = itemInfo(entry.link)
    elseif entry.kind == "reputation" then
        own.icon = REPUTATION_ICON
    elseif entry.kind == "experience" then
        own.icon = EXPERIENCE_ICON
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
    -- The sound, for your own item of Sound From's quality or better.
    if not sample and entry.kind == "item" and not entry.who and module.db.sound ~= "off" then
        local quality = itemInfo(entry.link)
        if ns.IsNumber(quality) and quality >= module.db.soundQuality then
            ns.Sounds.Play(module.db.sound)
        end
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

-- Experience counts what was gained, not chat's lines of it, so with it on they all go.
local function xpFilter()
    return module.db.experience and true or false
end

local function setChatFilter(on)
    for _, event in ipairs(EVENTS) do
        if on then
            ns.Chat.AddFilter(event, chatFilter)
        else
            ns.Chat.RemoveFilter(event, chatFilter)
        end
    end
    if on then
        ns.Chat.AddFilter(XP_CHAT, xpFilter)
    else
        ns.Chat.RemoveFilter(XP_CHAT, xpFilter)
    end
end

-- Experience: how much the player's own went up since it was last read. Across a level it starts
-- again from nothing, so what was left of the old level counts too.
local lastXP, lastTop

local function readXP()
    local now, top = UnitXP("player"), UnitXPMax("player")
    if ns.IsNumber(now) and ns.IsNumber(top) then
        return now, top
    end
end

local function onXP()
    local now, top = readXP()
    if not now then
        return
    end
    local gain = lastXP and now - lastXP or 0
    if gain < 0 then
        gain = gain + lastTop
    end
    lastXP, lastTop = now, top
    if gain > 0 then
        add({ kind = "experience", count = gain })
    end
end
module:OnWhile("experience", { PLAYER_XP_UPDATE = onXP })

-- The look ----------------------------------------------------------------------------------------

local function newFrame()
    -- The box Flight Timer's bar is drawn in. It takes no mouse, even with Tooltips on, when only
    -- the lines do: the world behind it gets the click.
    local f = ns.Frames.StyledBox(UIParent)
    f:EnableMouse(false)
    f:Hide()
    return f
end

local DOCK_GAP = 4 -- between the chat window's tabs, or its right edge, and the log's box

-- Puts the log on the chat window: above its tabs, its text lined up with the chat's, or at its
-- right, the bottom lines level. The anchor follows the window as it moves and resizes by itself.
local function dock(chat, side)
    local ratio = chat:GetEffectiveScale() / frame:GetEffectiveScale()
    frame:ClearAllPoints()
    if side == "top" then
        local tab = _G.ChatFrame1Tab
        local above = tab and tab:GetHeight() * tab:GetEffectiveScale() / frame:GetEffectiveScale() or 0
        frame:SetPoint("BOTTOMLEFT", chat, "TOPLEFT", -PAD, above + DOCK_GAP)
    else
        frame:SetPoint("BOTTOMLEFT", chat, "BOTTOMRIGHT", DOCK_GAP * ratio + PAD, -PAD)
    end
end

-- In Edit Mode the log shows made-up loot, so it can be placed (below, with the samples).
local editMode, place

-- On its own, the log is one of Edit Mode's frames; attached, it follows the chat window, which
-- Edit Mode moves, so it isn't one, and a drag can't write over its own place.
local function registerEditMode()
    if dockedTo() then
        ns.EditMode.Unregister(frame)
        if ns.EditMode.IsActive() then
            editMode(true)
        end
    else
        ns.EditMode.RegisterModule(module, frame, L.LOOTLOG_TITLE, place, editMode,
            { x = "logX", y = "logY", scale = "logScale" })
    end
end

function place()
    frame:SetScale(module.db.logScale / 100)
    size()
    ns.Frames.StyleBox(frame, module.db.border, module.db.background, module.db.borderStyle,
        module.db.borderSize)
    local chat, side = dockedTo()
    if chat then
        dock(chat, side)
    else
        ns.EditMode.Place(frame, module.db.logX, module.db.logY)
    end
    while #shown > module.db.lines do
        release(shown[1])
    end
    repaint()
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

-- The log on the module's page: a second box that made-up loot keeps coming into, a line every
-- FEED_EVERY seconds, as the options have it: only what Show lets through, as many lines as
-- Lines allows, each fading after Show For, and with Tooltips on a line shows its item's tooltip
-- under the mouse. Loot of every kind the options tell apart: a gray item, common ones, a rare
-- and an epic, a group member's, coin, reputation, and experience.
local FEED = {
    { id = ns.Previews.ITEM.junk, count = 3 },
    { id = SAMPLES[1].id, count = 4 },
    { copper = SAMPLE_COPPER },
    { experience = 340 },
    { id = ns.GameData.Item(12784, "Arcanite Reaper") },
    { id = SAMPLES[3].id, count = 2, who = true },
    -- Argent Dawn, faction 529 (Faction table, build 1.60.1.71139). Left out if the client
    -- hasn't it.
    { faction = 529, count = 25 },
    { id = ns.GameData.Item(12640, "Lionheart Helm") },
    { id = SAMPLES[2].id, count = 2 },
}
local FEED_EVERY = 1.5

-- One of FEED as a loot entry, or nil while the client hasn't its item yet.
local function feedEntry(sample)
    if sample.copper then
        return { kind = "money", copper = sample.copper }
    elseif sample.experience then
        return { kind = "experience", count = sample.experience }
    elseif sample.faction then
        local reputation = _G.C_Reputation
        local data = reputation and reputation.GetFactionDataByID
            and reputation.GetFactionDataByID(sample.faction)
        local name = data and data.name
        return ns.IsText(name, true) and { kind = "reputation", name = name, count = sample.count } or nil
    end
    local _, link = C_Item.GetItemInfo(sample.id)
    if not link then
        return nil
    end
    local count = sample.count or 1
    local held = C_Item.GetItemCount(sample.id)
    return { kind = "item", link = link, count = count,
        who = sample.who and ns.Previews.SPEAKERS[2].name or nil,
        -- Bag Total as it would read had this just been looted.
        total = (ns.IsNumber(held) and held or 0) + count }
end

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

-- The sample box's lines for what's up in it now (`box.up`, oldest first, each { entry, at }):
-- those past their fade and those more than Lines allows go, and each is as faded as its age.
local function drawSample(box)
    local db, now = module.db, GetTime()
    local up = box.up
    for index = #up, 1, -1 do
        if db.fade and now - up[index].at >= showFor(up[index].entry) + FADE then
            tremove(up, index)
        end
    end
    while #up > db.lines do
        tremove(up, 1)
    end
    local count = #up
    for index = 1, max(count, #box.lines) do
        local line = box.lines[index]
        local loot = up[index]
        if not loot then
            line:Hide()
        else
            if not line then
                line = CreateFrame("Frame", nil, box)
                dressLine(line)
                line:SetScript("OnEnter", sampleEnter)
                line:SetScript("OnLeave", sampleLeave)
                box.lines[index] = line
            end
            -- Written again only when it's another loot's line now, or the look changed.
            if line.entry ~= loot.entry or box.restyle then
                line.entry = loot.entry
                paint(line)
            end
            line:EnableMouse(db.mouse)
            anchor(line, box, count - index)
            local late = db.fade and now - loot.at - showFor(loot.entry) or 0
            line:SetAlpha(late > 0 and max(0, 1 - late / FADE) or 1)
            line:Show()
        end
    end
    box.restyle = nil
end

-- The next of FEED the options let through comes into the box, if any does.
local function feed(box)
    for _ = 1, #FEED do
        box.next = (box.next or 0) % #FEED + 1
        local entry = feedEntry(FEED[box.next])
        if entry and wanted(entry) then
            box.up[#box.up + 1] = { entry = lineEntry(entry), at = GetTime() }
            return
        end
    end
end

module.preview = {
    stage = "frame",
    side = true, -- a tall box: beside the options where the page has the room
    build = function(parent)
        local box = ns.Frames.StyledBox(parent)
        box.lines, box.up, box.wait = {}, {}, 0
        loadSamples()
        if C_Item.RequestLoadItemDataByID then
            for _, sample in ipairs(FEED) do
                if sample.id then
                    C_Item.RequestLoadItemDataByID(sample.id)
                end
            end
        end
        -- Ours, and only while the page shows it.
        box:SetScript("OnUpdate", function(self, elapsed)
            self.wait = self.wait - elapsed
            if self.wait <= 0 then
                self.wait = FEED_EVERY
                feed(self)
            end
            drawSample(self)
        end)
        return box
    end,
    paint = function(stage)
        local box, db = stage.sample, module.db
        box:SetScale(db.logScale / 100)
        box:SetSize(boxSize())
        ns.Frames.StyleBox(box, db.border, db.background, db.borderStyle, db.borderSize)
        -- What Show no longer lets through leaves at once.
        for index = #box.up, 1, -1 do
            if not wanted(box.up[index].entry) then
                tremove(box.up, index)
            end
        end
        box.restyle = true
        drawSample(box)
    end,
}

function editMode(active)
    if active then
        showSamples()
    else
        clear()
    end
end

-- Attached, the log shows its made-up loot while Edit Mode is open too, beside the chat window
-- being placed.
local function onEditModeShown()
    if dockedTo() then
        editMode(true)
    end
end

local function onEditModeHidden()
    if dockedTo() then
        editMode(false)
    end
end

-- A wider or narrower chat window makes the log along its top as wide.
local function onChatSized()
    local _, side = dockedTo()
    if frame and side == "top" then
        size()
        layout()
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
    lastXP, lastTop = readXP()
    for _, event in ipairs(EVENTS) do
        if ns.HasEvent(event) then
            self:On(event, onLoot)
        end
    end
    setChatFilter(self.db.hideInChat)
    self:HookScript(_G.ChatFrame1, "OnSizeChanged", onChatSized)
    self:HookScript(_G.EditModeManagerFrame, "OnShow", onEditModeShown)
    self:HookScript(_G.EditModeManagerFrame, "OnHide", onEditModeHidden)
    registerEditMode()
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
    elseif option == "sound" then
        ns.Sounds.Play(self.db.sound)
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
    elseif option == "experience" then
        lastXP, lastTop = readXP() -- counted from now
    elseif option == "fade" or option == "duration" or option == "keep" or option == "keepDuration"
        or option == "keepQuality" then
        for _, line in ipairs(shown) do
            restart(line)
        end
    elseif option == "logOutline" or option == "logSmooth" then
        restyle()
    elseif frame then
        place()
        if option == "chatDock" and self.enabled then
            registerEditMode()
        end
    end
end
