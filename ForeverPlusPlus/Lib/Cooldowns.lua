-- The game's own cooldown numbers: the countdown a Cooldown frame draws over an icon while the
-- game's setting for them is on (the countdownForCooldowns CVar). They stay the game's: nothing
-- here reads or writes a time, which can be secret in combat. Only the size of the font string
-- the frame draws them in changes (Cooldown:GetCountdownFontString and FontString:SetTextScale,
-- both in the forever branch's API docs, FrameAPICooldownDocumentation and
-- SimpleFontStringAPIDocumentation, read 2026-12-01). A text scale keeps the font, outline, and
-- centered place the frame gives its numbers, and puts them back at 1.
--
-- Blizzard's buttons keep the frame where their templates put it: `cooldown` on an action button
-- (ActionButtonTemplate, 45 wide), `Cooldown` on a bag or bank item button
-- (ContainerFrameItemButtonTemplate, 37 wide, and BankPanelItemButton), and a bag addon's button
-- made from that template has it too, or a child named after the button. Blizzard never calls
-- SetCountdownFont on any of them (Blizzard_ActionBar, Blizzard_UIPanels_Game, forever branch,
-- read 2026-12-01), so a scale given stays. An action button is protected, so its numbers are
-- sized out of combat only.
--
-- A module's own icon button makes its frame with `Cooldowns.New`, and the numbers on it follow
-- Cooldown Numbers through its "cooldownNumbers" provider (`size`, `fit`), out of combat, since
-- the button may be secure.
local _, ns = ...

local _G, pairs, setmetatable, CreateFrame = _G, pairs, setmetatable, CreateFrame

local Cooldowns = {}
ns.Cooldowns = Cooldowns

-- An action button's width (ActionButtonTemplate): the numbers are the game's own size on it.
Cooldowns.ACTION_BUTTON = 45

local scaled = setmetatable({}, { __mode = "k" }) -- countdown FontString -> true while its scale is ours

---The frame that draws a button's cooldown numbers, or nil when it has none this can size.
---@param button table? an action button, an item button, or a bag addon's
---@return table? cooldown
function Cooldowns.Of(button)
    if not button then
        return nil
    end
    local cooldown = button.cooldown or button.Cooldown
    if not cooldown then
        local name = button.GetName and button:GetName()
        cooldown = name and _G[name .. "Cooldown"]
    end
    if type(cooldown) == "table" and cooldown.GetCountdownFontString then
        return cooldown
    end
    return nil
end

---How much bigger the numbers are as `settings` say: `size` percent of the game's own, and with
---`fit`, in proportion to the button's width, so they're the game's size on an action button and
---smaller on a bag's smaller icon. The button's width is only read when it's a plain number.
---@param settings table `size` (a percent) and `fit` (a boolean)
---@param width number? the button's width
---@return number scale
function Cooldowns.Scale(settings, width)
    local scale = (settings.size or 100) / 100
    if settings.fit and ns.IsNumber(width) and width > 0 then
        scale = scale * width / Cooldowns.ACTION_BUTTON
    end
    return scale
end

---The scale `settings` give the numbers on `button`, from its own width.
---@param settings table
---@param button table
---@return number scale
function Cooldowns.ScaleFor(settings, button)
    return Cooldowns.Scale(settings, button.GetWidth and button:GetWidth())
end

---Sizes the numbers `cooldown` draws: `scale` times the game's own size, or the game's own with
---nil or 1. Does nothing on a client without the countdown's font string or text scale. On an
---action button, or a secure button of ours, call it out of combat.
---@param cooldown table? a Cooldown frame
---@param scale number?
function Cooldowns.SetTextScale(cooldown, scale)
    local text = cooldown and cooldown.GetCountdownFontString and cooldown:GetCountdownFontString()
    if not (text and text.SetTextScale) then
        return
    end
    if scale and scale ~= 1 then
        text:SetTextScale(scale)
        scaled[text] = true
    elseif scaled[text] then
        text:SetTextScale(1)
        scaled[text] = nil
    end
end

---Puts the game's own size back on every cooldown's numbers this has sized. Call it out of
---combat: some are on action buttons.
function Cooldowns.ResetAll()
    for text in pairs(scaled) do
        text:SetTextScale(1)
        scaled[text] = nil
    end
end

-- A module's own buttons -------------------------------------------------------------------------

local own = setmetatable({}, { __mode = "k" }) -- our Cooldown frame -> its button's width
local listening, pending = false, false

-- Each of our own cooldowns sized as Cooldown Numbers says, or back to the game's size while it's
-- off. Once combat ends if it's on now.
local function sizeOwn()
    if pending then
        return
    end
    pending = true
    ns.AfterCombat(function()
        pending = false
        local settings = ns.Providers.Get("cooldownNumbers")
        for cooldown, width in pairs(own) do
            Cooldowns.SetTextScale(cooldown, settings and Cooldowns.Scale(settings, width) or nil)
        end
    end)
end

---Makes the cooldown frame of a module's own icon button, from Blizzard's CooldownFrameTemplate,
---whose numbers follow Cooldown Numbers while it's on, now and whenever it changes. Call it as the
---button is made: on a secure button, out of combat.
---@param parent table the button
---@param width number the button's width as made
---@return table cooldown
function Cooldowns.New(parent, width)
    local cooldown = CreateFrame("Cooldown", nil, parent, "CooldownFrameTemplate")
    own[cooldown] = width
    if not listening then
        listening = true
        ns.Providers.OnChanged("cooldownNumbers", sizeOwn)
    end
    if ns.Providers.Get("cooldownNumbers") then
        sizeOwn()
    end
    return cooldown
end
