-- Macros' Smart Buff with Summon Your Pet on: which spell brings back a Hunter's pet or a Warlock's
-- demon, or why none. Only the rules, with no frames and no calls to the game, so the offline tests
-- run them; SmartBuff.lua reads the pet, the player, and the spellbook and hands them here.
--
-- A class pet can only be summoned by the player's own press (a spell cast is protected), so this
-- is what the macro and its Reminder Button cast, never something cast by itself. It wants nothing
-- while the pet is out and alive, while the player is dead, mounted, on a flight, or in a vehicle,
-- or after the pet was dismissed on purpose, until it's out again. A Hunter gets Revive Pet once
-- the pet is known dead, else Call Pet, and only once it's known they have a pet at all. A Warlock
-- gets the demon summoned last when they know it and can pay for it, else the one that costs no
-- reagent.
local _, ns = ...

local ipairs = ipairs

local internal = ns.modules.Macros.internal

---The spell that brings the pet back, or nil and why not.
---@param pets table Data/Buffs.lua's smartBuffPets
---@param state table what SmartBuff.lua read: `class`, `busy` (dead, mounted, on a flight, in a
---vehicle), `out` (a pet is out), `dead` (the pet is known dead), `dismissed` (dismissed on purpose),
---`hasPet` (a Hunter is known to have one), `demon` (the summon cast last), `known(id)` (the
---player knows the spell), and `usable(id)` (it can be paid for now)
---@return number? spellID
---@return string? why "class", "dismissed", "busy", "out", "none", or "unknown"
function internal.PetSpell(pets, state)
    local class = pets[state.class]
    if not class then
        return nil, "class"
    end
    if state.dismissed then
        return nil, "dismissed"
    end
    if state.busy then
        return nil, "busy"
    end
    if state.out and not state.dead then
        return nil, "out"
    end
    if class.call then
        if not state.hasPet then
            return nil, "none"
        end
        local id = state.dead and class.revive or class.call
        if state.known(id) then
            return id
        end
        return nil, "unknown"
    end
    local demon = state.demon
    local remembered = false
    for _, id in ipairs(class.demons or {}) do
        if id == demon then
            remembered = true
        end
    end
    if remembered and state.known(demon) and state.usable(demon) then
        return demon
    end
    if class.free and state.known(class.free) then
        return class.free
    end
    return nil, "unknown"
end
