-- Chat Window's Chat Font (a module of its own, ChatFont, up to 1.10.0): draws the chat windows in a font from the game's own set, and with Text Size, every
-- window at one size. Blizzard keeps the size (and outline) per window, so the font option only
-- swaps the file and gives it back when the module turns off.
-- SetFont takes a single file, so the alphabets the game's chat font covers with fallbacks (Korean,
-- Chinese, Cyrillic) would draw blank; on clients in those languages the font options are greyed
-- out and only Text Size works.
-- Text Size sets each window the way Blizzard's own font size menu does (FCF_SetChatWindowFontSize,
-- FloatingChatFrame.lua, wow-ui-source's `forever` branch, read 2026-11-29): SetFont at the new
-- size, the same for GMChatFrame and the communities chat with the main window, and
-- SetChatWindowSize so the game saves it. We do those ourselves instead of calling Blizzard's
-- function, which would run in our tainted call. The game saves any size it's given, so turning
-- this off leaves each window at the size it has; Blizzard's menu offers 12 and up
-- (CHAT_FONT_HEIGHTS) to pick another.
-- Outline and Smooth Text set the flags of the same windows (and the input box with Chat Input),
-- through ns.Fonts. Blizzard's size menu reads the flags back, so they stay, and it copies the main
-- window's onto GMChatFrame and the communities chat, so those get them too. Turning them off, or
-- the module, gives each its own flags back. The text's drop shadow is Blizzard's, left as it is,
-- as the Quest Tracker's outline leaves its own.
local _, ns = ...

local _G, ipairs, setmetatable, floor = _G, ipairs, setmetatable, math.floor

local L = ns.L
local Chat = ns.Chat

local module = ns.modules.ChatWindow:NewPart({
    key = "chatFont", name = L.CHATFONT_TITLE, description = L.CHATFONT_DESC,
    section = L.CHATFONT_TITLE,
}, {
    font = "Fonts\\FRIZQT__.TTF",
    fontInputBox = true,
    fontResize = false,
    fontSize = 12,
    fontOutline = "global", -- ns.Fonts.GLOBAL: Text Style's, else Blizzard's own
    fontSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
-- Its Font is the chat's own choice, so only Outline and Smooth Text follow Text Style. The move
-- is layout 11's, when this was the module ChatFont with a `smooth`.
ns.Fonts.MigrateSmooth("ChatFont", "smooth")
ns.Fonts.Follow(module, function(self)
    self:OnOptionChanged("fontOutline")
end)

-- The game's chat font sizes stop at 27 (CHAT_FONT_HEIGHTS, build 1.60.1.71139); its smallest is 12.
local MIN_SIZE, MAX_SIZE = 8, 27

module:AddOptions(ns.Options({
    {
        key = "font",
        name = L.CHATFONT_FONT,
        description = L.CHATFONT_FONT_DESC,
        choices = ns.Fonts.CHOICES,
        available = ns.Fonts.CanChange,
        needs = L.SETTINGS_NEEDS_LANGUAGE,
    },
    {
        key = "fontInputBox",
        name = L.CHATFONT_INPUT,
        description = L.CHATFONT_INPUT_DESC,
        available = ns.Fonts.CanChange,
        needs = L.SETTINGS_NEEDS_LANGUAGE,
    },
    {
        key = "fontResize",
        name = L.CHATFONT_SIZE,
        description = L.CHATFONT_SIZE_DESC,
        slider = "fontSize",
        added = "1.10.0",
    },
    {
        key = "fontSize",
        name = L.CHATFONT_SIZE_SLIDER,
        description = L.CHATFONT_SIZE_DESC,
        requires = "fontResize",
        min = MIN_SIZE,
        max = MAX_SIZE,
        step = 1,
        format = L.ICONMARK_PIXELS,
        added = "1.10.0",
    },
    ns.Fonts.TextOptions("font", { added = "1.10.0" }),
}))

-- The font file each window or input box had before we changed it, to give back.
local original = setmetatable({}, { __mode = "k" })

---Sets a font string or edit box to the given font, keeping its size and outline.
---@param region table
---@param font string
local function setFont(region, font)
    local file, size, flags = region:GetFont()
    if not file then
        return
    end
    if original[region] == nil then
        original[region] = file
    end
    if file ~= font then
        region:SetFont(font, size, flags)
    end
end

---Gives a region back the font it had before we changed it.
---@param region table
local function restore(region)
    local file = original[region]
    if file then
        local _, size, flags = region:GetFont()
        region:SetFont(file, size, flags)
        original[region] = nil
    end
end

---The input box of a chat window, and the prompt text beside it ("Say:").
---@param frame table
---@return table[]
local function inputParts(frame)
    local box = frame.editBox
    if not box then
        return {}
    end
    return { box, box.header, box.headerSuffix }
end

-- Blizzard's FCF_SetChatWindowFontSize copies ChatFrame1's font file (ours) onto these too.
local function copiedFrames()
    local communities = _G.CommunitiesFrame
    return { _G.GMChatFrame, communities and communities.Chat and communities.Chat.MessageFrame }
end

---Sets a font string's size, keeping its file and outline; true when it changed.
---@param region table?
---@param size number
---@return boolean
local function setSize(region, size)
    if not (region and region.GetFont) then
        return false
    end
    local file, current, flags = region:GetFont()
    if not file or (ns.IsNumber(current) and floor(current + 0.5) == size) then
        return false
    end
    region:SetFont(file, size, flags)
    return true
end

---Puts a chat window at Text Size's size, as Blizzard's font size menu does, so the game saves it.
---@param frame table
local function applySize(frame)
    local size = module.db.fontSize
    if not setSize(frame, size) then
        return
    end
    if frame == _G.DEFAULT_CHAT_FRAME then
        local frames = copiedFrames()
        for i = 1, 2 do
            setSize(frames[i], size)
        end
    end
    -- Only the numbered windows are saved; a temporary one takes the main window's size.
    local id = frame.GetID and frame:GetID()
    if SetChatWindowSize and ns.IsNumber(id) and id >= 1 and id <= (NUM_CHAT_WINDOWS or 10) then
        SetChatWindowSize(id, size)
    end
end

-- Whether Outline or Smooth Text changes anything; at Default and off, Blizzard's flags stay.
local function styled()
    return ns.Fonts.Changes(nil, module.db.fontOutline, module.db.fontSmooth)
end

---Sets a region's outline and Smooth Text, or gives it its own flags back while neither is set.
---@param region table?
local function applyStyle(region)
    if not (region and region.GetFont) then
        return
    end
    if styled() then
        ns.Fonts.Set(region, nil, nil, module.db.fontOutline, module.db.fontSmooth)
    else
        ns.Fonts.Restore(region)
    end
end

---Gives GMChatFrame or the communities chat back the main window's own flags: Blizzard copies the
---main window's onto them, so theirs may be ours by the time we first see them.
---@param frame table?
---@param base string? the main window's own flags, or nil if we never changed them
local function restoreCopied(frame, base)
    if not (frame and frame.GetFont) then
        return
    end
    ns.Fonts.Restore(frame)
    local file, size = frame:GetFont()
    if base and file and size then
        frame:SetFont(file, size, base)
    end
end

---Sets a window, and with the option its input box, to the chosen font, outline, and Smooth Text,
---and to Text Size's size.
---@param frame table
local function apply(frame)
    local isMain = frame == _G.DEFAULT_CHAT_FRAME
    local mainBase = isMain and ns.Fonts.BaseFlags(frame) or nil
    local inputBox = module.db.fontInputBox and ns.Fonts.CanChange()
    if ns.Fonts.CanChange() then
        setFont(frame, module.db.font)
        for _, part in ipairs(inputParts(frame)) do
            if inputBox then
                setFont(part, module.db.font)
            else
                restore(part)
            end
        end
    end
    applyStyle(frame)
    for _, part in ipairs(inputParts(frame)) do
        if inputBox then
            applyStyle(part)
        else
            ns.Fonts.Restore(part)
        end
    end
    if isMain then
        local frames = copiedFrames()
        for i = 1, 2 do
            if styled() then
                applyStyle(frames[i])
            else
                restoreCopied(frames[i], mainBase)
            end
        end
    end
    if module.db.fontResize then
        applySize(frame)
    end
end

local function applyAll()
    for _, frame in ipairs(Chat.Frames()) do
        apply(frame)
    end
end

-- The sample's lines in the font, size, and style a window's get. The stage gives each its own
-- font back before every pass, so nothing is kept to restore.
module.preview = {
    stage = "chat",
    situations = {},
    paint = function(stage, on)
        if not on then
            return
        end
        for _, line in ipairs(stage.lines) do
            local region = line.fontString
            if ns.Fonts.CanChange() then
                local _, size, flags = region:GetFont()
                if size then
                    region:SetFont(module.db.font, size, flags)
                end
            end
            if module.db.fontResize then
                setSize(region, module.db.fontSize)
            end
            if styled() then
                ns.Fonts.Set(region, nil, nil, module.db.fontOutline, module.db.fontSmooth)
            end
        end
    end,
}

function module:OnEnable()
    -- Blizzard changes a window's size with SetFont on the file it reads back, which is ours by now;
    -- this covers a window that was reset or added later, and puts Text Size back after Blizzard's
    -- menu or a reset changes one window's size.
    Chat.EachWindow(self, apply)
    self:Hook("FCF_SetChatWindowFontSize", applyAll)
end

function module:OnDisable()
    local blizzard = original[ChatFrame1]
    local frames = copiedFrames()
    local mainBase = ns.Fonts.BaseFlags(ChatFrame1)
    for i = 1, 2 do
        local frame = frames[i]
        restoreCopied(frame, mainBase)
        local file, size, flags
        if blizzard and frame and frame.GetFont then
            file, size, flags = frame:GetFont()
        end
        if file and file == self.db.font then
            frame:SetFont(blizzard, size, flags)
        end
    end
    for _, frame in ipairs(Chat.Frames()) do
        restore(frame)
        ns.Fonts.Restore(frame)
        for _, part in ipairs(inputParts(frame)) do
            restore(part)
            ns.Fonts.Restore(part)
        end
    end
end

function module:OnOptionChanged(key)
    if (key == "font" or key == "fontInputBox" or key == "fontResize" or key == "fontSize"
        or key == "fontOutline" or key == "fontSmooth") and self.enabled then
        applyAll()
    end
end
