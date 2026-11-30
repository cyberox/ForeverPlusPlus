-- Shared Edit Mode Layout: every character uses the Edit Mode layout picked last on any of them.
-- Blizzard keeps which layout is in use for each character, so a layout picked, made, or renamed on
-- one leaves the others on their old one. This remembers, for the account, the layout last in use
-- on any character, and at login switches to it when this character uses another.
--
-- Only layouts every character has are shared: Blizzard's presets and Account layouts. A Character
-- layout belongs to the one character that made it, so picking one changes nothing for the others,
-- and a character that uses one keeps it at login: that's this character's own choice. A layout
-- that's gone (deleted, or renamed while another character was on it) is left alone until another
-- is picked. A choice is kept for each interface (Lib/EditMode.lua's `ToFollow`), as Blizzard
-- offers a layout only on the one it was made for.
--
-- What's in use is read from EDIT_MODE_LAYOUTS_UPDATED, which the game sends whenever the layouts
-- or the one in use change: a pick in Edit Mode, a new layout (Blizzard makes it the one in use in
-- C code, not through SetActiveLayout), a rename, a deletion. The switch is C_EditMode's own
-- SetActiveLayout (Lib/EditMode's `SetLayout`), as picking one in Edit Mode does, out of combat.
local _, ns = ...

local ipairs, format = ipairs, string.format

local L = ns.L
local EditMode, Gamepad = ns.EditMode, ns.Gamepad

local module = ns.NewModule("SharedEditModeLayout", L.SHAREDEDITMODE_DESC, {
    enabled = false,
    chat = true,
    -- Interface ("gamepad" or "mkb") -> the key of the layout last in use on it. Data, for the
    -- account, since the point is every character.
    shared = {},
})
module.title = L.SHAREDEDITMODE_TITLE
module.category = "interface"
module.added = "1.11.0"

module.options = {
    ns.ChatOption({ description = L.SHAREDEDITMODE_CHAT_DESC }),
}

function module:IsAvailable()
    local C = _G.C_EditMode
    return C ~= nil and C.GetLayouts ~= nil and C.SetActiveLayout ~= nil
end

local seen -- the key of the layout in use when last looked, this session; nil until the first look

local function style()
    return Gamepad.On() and "gamepad" or "mkb"
end

-- The layout in use, remembered when it can be shared and it changed since the last look: a
-- character's own layout as it logs in isn't a pick, so the first look only switches.
local function remember(layouts, active)
    if active == nil or active == seen then
        return
    end
    seen = active
    local kind, key = EditMode.ToShare(layouts, active)
    if kind then
        module.db.shared[kind] = key
    end
end

-- The first look this session: switch to the shared layout when this character uses another.
local function follow(layouts, active)
    seen = active
    local key = EditMode.ToFollow(layouts, active, module.db.shared, style())
    if not key then
        return
    end
    EditMode.SetLayout(key)
    for _, layout in ipairs(layouts) do
        if layout.key == key then
            module:Print(format(L.SHAREDEDITMODE_SWITCHED, layout.name))
            break
        end
    end
end

local function onLayouts()
    local layouts, active = EditMode.Layouts()
    if #layouts == 0 then
        return
    end
    if seen == nil then
        follow(layouts, active)
    else
        remember(layouts, active)
    end
end

-- A frame later, never inside the event: switching sends the event again at once, before
-- Blizzard's Edit Mode has read the one it's in.
local look = ns.Frames.Coalesce(onLayouts, 0, module)

-- `seen` outlives OnDisable, so a profile switch that turns the module off and on again doesn't
-- count as logging in.
function module:OnEnable()
    self:On("EDIT_MODE_LAYOUTS_UPDATED", look)
    -- At login the game may not have its layouts yet; the event above brings them.
    look()
end

-- Turned on while playing, not at login (this comes before the look above): the layout this
-- character uses now is the one to share, rather than one remembered from before.
ns.OnModuleChanged(function(name, key)
    if name == module.name and key == nil and module.enabled then
        seen = false -- anything but a key, so the layout in use counts as a change
        local layouts, active = EditMode.Layouts()
        if #layouts > 0 then
            remember(layouts, active)
        end
    end
end)
