-- StandIns: another addon's globals set only where nothing is, our weights and stats in Pawn's
-- names, a price's age as Auctionator counts it, and the event bus shaped as Auctionator's.
local T = ...
local ns, eq, near = T.ns, T.eq, T.near

local StandIns = ns.StandIns

-- Globals: claimed where nothing is, never over another addon's, released only while still ours.
do
    local ours, theirs = {}, {}
    eq(StandIns.Taken("FPPTestAddon"), false, "globals: nothing there")
    eq(StandIns.Claim("FPPTestAddon", ours), true, "globals: claimed where nothing is")
    eq(_G.FPPTestAddon, ours, "globals: set")
    eq(StandIns.Owns("FPPTestAddon"), true, "globals: ours")
    eq(StandIns.Taken("FPPTestAddon"), false, "globals: ours isn't taken")
    eq(StandIns.Claim("FPPTestAddon", ours), true, "globals: claimed again while ours")
    StandIns.Release("FPPTestAddon")
    eq(_G.FPPTestAddon, nil, "globals: released")
    eq(StandIns.Owns("FPPTestAddon"), false, "globals: not ours once released")

    _G.FPPTestAddon = theirs
    eq(StandIns.Taken("FPPTestAddon"), true, "globals: the real addon's is taken")
    eq(StandIns.Claim("FPPTestAddon", ours), false, "globals: never over the real addon's")
    eq(_G.FPPTestAddon, theirs, "globals: theirs stays")
    StandIns.Release("FPPTestAddon")
    eq(_G.FPPTestAddon, theirs, "globals: releasing what we never set changes nothing")
    _G.FPPTestAddon = nil

    -- Replaced after we set it (a hook's wrapper, or the real addon loading late): left alone.
    StandIns.Claim("FPPTestAddon", ours)
    _G.FPPTestAddon = theirs
    eq(StandIns.Owns("FPPTestAddon"), false, "globals: not ours once replaced")
    StandIns.Release("FPPTestAddon")
    eq(_G.FPPTestAddon, theirs, "globals: a replacement isn't taken away")
    _G.FPPTestAddon = nil

    eq(StandIns.Claim("FPPTestNumber", 2.5), true, "globals: a number")
    StandIns.Release("FPPTestNumber")
    eq(_G.FPPTestNumber, nil, "globals: a number released")
end

-- Pawn's names: a scale of our weights times an item's stats is the score ItemStats gives.
do
    local weights = { STR = 1, AGI = 0.5, HIT = 12, SP = 0.8, HEAL = 0.4, DPS = 3, DPS_OFF = 1.5, DPS_RANGED = 2,
        STA = 0, UNKNOWN_KEY = 9 }
    local values = StandIns.PawnValues(weights)
    eq(values.Strength, 1, "pawn: strength")
    eq(values.HitRating, 12, "pawn: hit, per 1% as ours is")
    eq(values.SpellDamage, 0.8, "pawn: spell power under one name")
    eq(values.SpellPower, nil, "pawn: and not a second one, which a reader would add to it")
    eq(values.Healing, 0.4, "pawn: healing")
    eq(values.MeleeDps, 3, "pawn: main hand DPS")
    eq(values.OffHandDps, 1.5, "pawn: off-hand DPS")
    eq(values.RangedDps, 2, "pawn: ranged DPS")
    eq(values.Dps, nil, "pawn: no plain DPS, which would count for every weapon")
    eq(values.Stamina, nil, "pawn: a weight of nothing is left out")
    local count = 0
    for _ in pairs(values) do
        count = count + 1
    end
    eq(count, 8, "pawn: a key Pawn has no name for is left out")

    local names = {}
    for key, name in pairs(StandIns.PAWN_KEYS) do
        eq(names[name], nil, "pawn: " .. name .. " names one stat of ours (" .. key .. ")")
        names[name] = key
    end

    local sword = { STR = 10, HIT = 1.5, DPS = 40 }
    for _, slot in ipairs({ "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_RANGED" }) do
        local stats = StandIns.PawnStats(sword, slot)
        near(StandIns.PawnValue(stats, values), ns.ItemStats.Score(ns.ItemStats.Slotted(sword, slot), weights),
            "pawn: " .. slot .. " is worth our score", 0.0001)
    end
    eq(StandIns.PawnStats(sword, "INVTYPE_WEAPONOFFHAND").OffHandDps, 40, "pawn: an off-hand's DPS by its slot")
    eq(StandIns.PawnStats(sword, "INVTYPE_WEAPONOFFHAND").MeleeDps, nil, "pawn: and not as a main hand's")
    eq(StandIns.PawnValue({ Strength = 10, Odd = "text" }, { Strength = 2, Odd = 5 }), 20,
        "pawn: a stat that isn't a number counts nothing")
    eq(StandIns.PawnValue({}, values), 0, "pawn: no stats, no value")
end

-- A price's age in whole days, as Auctionator gives it.
do
    local now, day = 2000000000, 86400
    eq(StandIns.AuctionAge(now - 60, now), 0, "age: seen today")
    eq(StandIns.AuctionAge(now - day - 1, now), 1, "age: a day ago")
    eq(StandIns.AuctionAge(now - 21 * day, now), 21, "age: three weeks ago")
    eq(StandIns.AuctionAge(now - 22 * day, now), nil, "age: older than three weeks says nothing")
    eq(StandIns.AuctionAge(nil, now), nil, "age: never seen")
    eq(StandIns.AuctionAge(0, now), nil, "age: no time kept")
    eq(StandIns.AuctionAge(now + 500, now), 0, "age: a clock that moved back is today")
end

-- The bus: listeners by event, told through ReceiveEvent, one erroring not costing the others.
do
    local bus = StandIns.NewBus()
    local heard = {}
    local listener = {
        ReceiveEvent = function(self, event, payload)
            heard[#heard + 1] = event .. "=" .. tostring(payload) .. (self.tag or "")
        end,
        tag = "!",
    }
    eq(bus:Heard("scan"), false, "bus: nobody listens yet")
    bus:Register(listener, { "scan", "prices" })
    bus:Register(listener, { "scan" })
    eq(bus:Heard("scan"), true, "bus: someone listens")
    bus:Fire("scan", 7)
    bus:Fire("prices")
    bus:Fire("other", 1)
    eq(table.concat(heard, " "), "scan=7! prices=nil!", "bus: told once per event, with itself and what was sent")

    local broken = { ReceiveEvent = function() error("boom") end }
    local after = {}
    bus:Register(broken, { "scan" })
    bus:Register({ ReceiveEvent = function() after[#after + 1] = true end }, { "scan" })
    local reported = 0
    local call = ns.Call
    ns.Call = function(fn, ...)
        local ok = pcall(fn, ...)
        if not ok then
            reported = reported + 1
        end
    end
    bus:Fire("scan", 8)
    ns.Call = call
    eq(reported, 1, "bus: a listener's error is caught")
    eq(#after, 1, "bus: and the next still hears")
    bus:Unregister(broken, { "scan" })

    bus:Unregister(listener, { "scan" })
    heard = {}
    bus:Fire("scan", 9)
    bus:Fire("prices", 2)
    eq(table.concat(heard, " "), "prices=2!", "bus: unregistered from one event only")
    bus:Register({}, { "scan" })
    bus:Register("text", { "scan" })
    eq(pcall(bus.Fire, bus, "scan"), true, "bus: something that can't listen is never registered")
end
