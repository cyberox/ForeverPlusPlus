-- Errors: Error Catcher's counts and window, for the minimap button.
local T = ...
local ns, eq = T.ns, T.eq

local Errors = ns.Errors

-- Calls the game may refuse, noted just before they're made.
do
    local same = T.same
    ns.name = ns.name or "ForeverPlusPlus"
    T.game.now = 100
    same(Errors.Recent(5), {}, "errors: nothing noted at first")
    Errors.Note("A: one")
    T.game.now = 101
    Errors.Note("B: two")
    Errors.Note("B: two")
    T.game.now = 103
    same(Errors.Recent(5), { "B: two", "A: one" }, "errors: recent calls, newest first, each once")
    same(Errors.Recent(2), { "B: two" }, "errors: only those in the time asked")
    eq(Errors.Refused(ns.name, "B: two"), true, "errors: a refusal blamed on us is of a call just made")
    eq(Errors.Refused(ns.name, "A: one"), false, "errors: not of one made longer ago")
    eq(Errors.Refused(ns.name, "A: one", 5), true, "errors: unless asked that far back")
    eq(Errors.Refused("OtherAddon", "B: two"), false, "errors: nor one blamed on another addon")
    eq(Errors.Refused(nil, "B: two"), false, "errors: nor one that names none")
    for i = 1, 20 do
        Errors.Note("C: " .. i)
    end
    eq(#Errors.Recent(5), 8, "errors: only the last few are kept")
end
local heard, toggled = 0, 0
Errors.OnChanged(function()
    heard = heard + 1
end)
eq(Errors.IsOn(), false, "errors off at first")
eq(Errors.SessionCount(), 0, "no count while off")
Errors.Toggle() -- does nothing while off
Errors.Provide({
    session = function() return 3 end,
    saved = function() return 7 end,
    toggle = function() toggled = toggled + 1 end,
    clearSession = function() toggled = toggled + 10 end,
})
eq(Errors.IsOn(), true, "errors on once provided")
eq(Errors.Report("x"), false, "a provider that takes no reports keeps none")
eq(heard, 1, "providing tells listeners")
eq(Errors.SessionCount(), 3, "session count")
eq(Errors.SavedCount(), 7, "saved count")
Errors.Toggle()
eq(toggled, 1, "toggle opens the window")
Errors.ClearSession()
eq(toggled, 11, "clear session reaches error catcher")
Errors.Changed()
eq(heard, 2, "changes tell listeners")
local reported
Errors.Provide({ report = function(message) reported = message end })
eq(Errors.Report("Tainted: a"), true, "a report reaches error catcher")
eq(reported, "Tainted: a", "with its message")
Errors.Provide(nil)
eq(Errors.Report("x"), false, "no report while off")
eq(Errors.IsOn(), false, "errors off again")
eq(Errors.SavedCount(), 0, "no saved count while off")
eq(heard, 4, "a new provider and turning off each tell listeners")
