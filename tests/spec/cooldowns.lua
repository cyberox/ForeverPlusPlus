-- Cooldowns: the size of the game's own cooldown numbers, finding a button's cooldown frame, and
-- putting the game's size back.
local T = ...
local ns, eq, near = T.ns, T.eq, T.near

ns.IsNumber = function(value) return type(value) == "number" end
T.load("Lib/Cooldowns")
local Cooldowns = ns.Cooldowns

-- The scale: a percent, and with Fit to Icon, the button's width against an action button's.
near(Cooldowns.Scale({ size = 100, fit = false }, 37), 1, "cooldowns: 100% without fit is the game's size")
near(Cooldowns.Scale({ size = 80, fit = false }, 37), 0.8, "cooldowns: a percent")
near(Cooldowns.Scale({ size = 100, fit = true }, 45), 1, "cooldowns: an action button keeps the game's size")
near(Cooldowns.Scale({ size = 100, fit = true }, 37), 37 / 45, "cooldowns: a bag icon gets smaller numbers")
near(Cooldowns.Scale({ size = 150, fit = true }, 37), 1.5 * 37 / 45, "cooldowns: size and fit multiply")
near(Cooldowns.Scale({ size = 100, fit = true }, nil), 1, "cooldowns: no width leaves fit out")
near(Cooldowns.Scale({ size = 100, fit = true }, 0), 1, "cooldowns: no size yet leaves fit out")

-- A countdown font string and a cooldown frame that hands it out.
local function newCooldown()
    local text = { scale = 1 }
    function text:SetTextScale(scale) self.scale = scale end
    local cooldown = {}
    function cooldown:GetCountdownFontString() return text end
    return cooldown, text
end

-- Finding the frame: an action button's `cooldown`, an item button's `Cooldown`, or a named child.
local actionCooldown = newCooldown()
eq(Cooldowns.Of({ cooldown = actionCooldown }), actionCooldown, "cooldowns: an action button's")
local bagCooldown = newCooldown()
eq(Cooldowns.Of({ Cooldown = bagCooldown }), bagCooldown, "cooldowns: an item button's")
local named = newCooldown()
ContainerFrame1Item1Cooldown = named
eq(Cooldowns.Of({ GetName = function() return "ContainerFrame1Item1" end }), named,
    "cooldowns: a child named after the button")
eq(Cooldowns.Of({ cooldown = {} }), nil, "cooldowns: a frame without the countdown isn't one")
eq(Cooldowns.Of(nil), nil, "cooldowns: no button")

-- Sizing and putting back.
local a, textA = newCooldown()
local b, textB = newCooldown()
Cooldowns.SetTextScale(a, 0.8)
Cooldowns.SetTextScale(b, 1.2)
eq(textA.scale, 0.8, "cooldowns: sized")
Cooldowns.SetTextScale(a, nil)
eq(textA.scale, 1, "cooldowns: nil is the game's size again")
textA.scale = "untouched"
Cooldowns.SetTextScale(a, 1)
eq(textA.scale, "untouched", "cooldowns: one never sized is left alone at the game's size")
Cooldowns.ResetAll()
eq(textB.scale, 1, "cooldowns: every one sized is put back")
Cooldowns.SetTextScale({}, 0.5) -- a client without the countdown's font string: nothing happens
