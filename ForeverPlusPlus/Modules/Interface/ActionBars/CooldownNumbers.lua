-- Action Bars' Cooldown Numbers: sizes the game's own cooldown numbers (shown while the game's setting for them
-- is on) so they fit the icon they're on: on the action bars, in the bags and bank (a bag addon's
-- too), and on Forever++'s own buttons. The numbers stay the game's: only the size of the font
-- string the cooldown draws them in changes (Lib/Cooldowns.lua), never their text or time.
--
-- Text Size is a percent of the game's own size. Fit to Icon (on by default) scales it by the
-- button's width against an action button's, so the action bars keep the game's size and a bag's
-- smaller icon (37 wide to 45) gets smaller numbers: the Russian client's "56 min." (with its
-- longer abbreviation) was wider than a bag icon, and the window's edge cut its first digit.
--
-- Action buttons are protected, so theirs are sized out of combat, once as the module turns on or
-- an option changes and again after combat if that came in combat; a scale given stays, as nothing
-- of Blizzard's sets the numbers' font again. Bag and bank buttons aren't, and theirs are sized as
-- each window draws its items (ItemButtons.Walk), in combat too.
local _, ns = ...

local ipairs = ipairs

local L = ns.L
local Cooldowns, ActionButtons, ItemButtons = ns.Cooldowns, ns.ActionButtons, ns.ItemButtons

local module = ns.modules.ActionBars:NewPart({
    key = "cooldownNumbers", name = L.COOLDOWNNUMBERS_TITLE, description = L.COOLDOWNNUMBERS_DESC,
    section = L.COOLDOWNNUMBERS_TITLE,
}, {
    cooldownNumbers = false,
    cooldownSize = 100, -- percent of the game's own size
    fit = true, -- in proportion to the icon's width
})
module.added = "2.0.0"
module.notice = ns.CVars.OffNotice(module, "countdownForCooldowns", L.COOLDOWNNUMBERS_BLIZZARD_OFF,
    L.COOLDOWNNUMBERS_BLIZZARD_OFF_DESC)

module:AddOptions({
    { key = "fit", name = L.COOLDOWNNUMBERS_FIT, description = L.COOLDOWNNUMBERS_FIT_DESC },
    ns.Frames.ScaleOption("cooldownSize", { name = L.COOLDOWNNUMBERS_SIZE,
        description = L.COOLDOWNNUMBERS_SIZE_DESC }),
})

-- The scale the numbers on `button` get as the options say now. One table for every button, in
-- Lib/Cooldowns.lua's own field names, which differ from the part's keys.
local look = {}
local function scaleFor(button)
    local db = module.db
    look.size, look.fit = db.cooldownSize, db.fit
    return Cooldowns.ScaleFor(look, button)
end

-- Bags and bank -----------------------------------------------------------------------------------

-- Every bag and bank button as its window draws, whatever it holds: an empty slot's numbers never
-- show, and the button may hold an item with a cooldown next time.
local walk = ItemButtons.Walk(module, function(icon)
    local button = icon and icon:GetParent()
    local cooldown = Cooldowns.Of(button)
    if cooldown then
        Cooldowns.SetTextScale(cooldown, scaleFor(button))
    end
end, { places = { "bags", "bank" }, shows = function() return true end })

-- Action bars -------------------------------------------------------------------------------------

local function sizeButton(button)
    Cooldowns.SetTextScale(Cooldowns.Of(button), scaleFor(button))
end

local waiting = false

-- Every action button with numbers: the usual bars, the extra action button, and the pet bar, and
-- the controller interface's bars. Out of combat; once it ends when asked in combat.
local function sizeBars()
    if waiting then
        return
    end
    waiting = true
    ns.AfterCombat(function()
        waiting = false
        if module.enabled then
            ActionButtons.EachLabeled(sizeButton)
            ActionButtons.Each(sizeButton, true)
        end
    end)
end

-- The sample bar (Lib/Previews.lua): its buttons aren't protected, so their numbers are sized now.
module.preview = {
    stage = "actionbar",
    situations = { "cooldown" },
    paint = function(stage, on)
        for _, button in ipairs(stage.buttons) do
            Cooldowns.SetTextScale(Cooldowns.Of(button), on and scaleFor(button) or nil)
        end
    end,
}

-- Module ----------------------------------------------------------------------------------------

-- What Forever++'s own buttons' numbers read (Lib/Cooldowns.lua): a new table each time, so its
-- listeners hear of the change.
local function offer()
    local db = module.db
    ns.Providers.Set("cooldownNumbers", { size = db.cooldownSize, fit = db.fit })
end

local function refresh()
    walk:Refresh()
    sizeBars()
    offer()
end

function module:OnEnable()
    walk:Hook()
    ActionButtons.Watch(self, sizeBars) -- the controller interface's bars made or changed
    refresh()
end

function module:OnDisable()
    walk:Stop()
    ns.Providers.Set("cooldownNumbers", nil)
    ns.AfterCombat(function()
        if not module.enabled then
            Cooldowns.ResetAll()
        end
    end)
end

function module:OnOptionChanged()
    if self.enabled then
        refresh()
    end
end
