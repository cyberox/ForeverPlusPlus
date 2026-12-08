-- Edit Mode's Shared Edit Mode Layout: every character uses the Edit Mode layout picked last on any of them.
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
-- A Layout for Each Profile, off by default, remembers the layout for the Forever++ profile in use
-- instead, so characters on one profile share a layout, and switching profile switches to the
-- layout last in use on that one: a profile and its layout become one setup.
--
-- What's in use is read from EDIT_MODE_LAYOUTS_UPDATED, which the game sends whenever the layouts
-- or the one in use change: a pick in Edit Mode, a new layout (Blizzard makes it the one in use in
-- C code, not through SetActiveLayout), a rename, a deletion. The switch is C_EditMode's own
-- SetActiveLayout (Lib/EditMode's `SetLayout`), as picking one in Edit Mode does, out of combat.
local _, ns = ...

local ipairs, format = ipairs, string.format

local L = ns.L
local EditMode, Gamepad = ns.EditMode, ns.Gamepad

local module = ns.modules.EditMode:NewPart({
    key = "sharedLayout", name = L.SHAREDEDITMODE_TITLE, description = L.SHAREDEDITMODE_DESC,
    section = L.SHAREDEDITMODE_TITLE,
}, {
    sharedLayout = false,
    byProfile = false, -- a layout for each Forever++ profile, switched to with the profile
    sharedLayoutChat = "global",
    -- Interface ("gamepad" or "mkb") -> the key of the layout last in use on it. Data, for the
    -- account, since the point is every character.
    shared = {},
    -- The same for each profile, by its id, while A Layout for Each Profile is on. For the account
    -- too, not `perProfile`: a profile's layout is the same on every character that uses it.
    profiles = {},
})
module.added = "2.0.0"
module.chatKey = "sharedLayoutChat"

module:AddOptions({
    { key = "byProfile", name = L.SHAREDEDITMODE_BY_PROFILE, description = L.SHAREDEDITMODE_BY_PROFILE_DESC },
    ns.ChatOption({ key = "sharedLayoutChat", description = L.SHAREDEDITMODE_CHAT_DESC }),
})

function module:IsAvailable()
    local C = _G.C_EditMode
    return C ~= nil and C.GetLayouts ~= nil and C.SetActiveLayout ~= nil
end

local seen -- the key of the layout in use when last looked, this session; nil until the first look
local remembered

local function style()
    return Gamepad.On() and "gamepad" or "mkb"
end

-- Where the layout in use is remembered: for the account, or with A Layout for Each Profile, for
-- the profile in use.
function remembered()
    local db = module.db
    if not db.byProfile then
        return db.shared
    end
    local id = ns.Profiles.Current()
    local own = db.profiles[id]
    if not own then
        own = {}
        db.profiles[id] = own
    end
    return own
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
        remembered()[kind] = key
    end
end

-- The line a switch says in chat: `text` SHAREDEDITMODE_SWITCHED, or _PROFILE for a profile's.
local function switchedText(text, name)
    return format(text, name)
end

-- The Settings page's example: a switch to the first of the player's layouts (a preset), as A
-- Layout for Each Profile says it.
function module:example()
    for _, layout in ipairs((EditMode.Layouts())) do
        if layout.name then
            return switchedText(self.db.byProfile and L.SHAREDEDITMODE_SWITCHED_PROFILE
                or L.SHAREDEDITMODE_SWITCHED, layout.name)
        end
    end
end

-- Switch to the remembered layout when this character uses another, saying so with `text`. True
-- when one was remembered and is in use or switched to.
local function follow(layouts, active, text)
    seen = active
    local key = EditMode.ToFollow(layouts, active, remembered(), style())
    if not key then
        return false
    end
    EditMode.SetLayout(key)
    for _, layout in ipairs(layouts) do
        if layout.key == key then
            module:Print(switchedText(text, layout.name))
            break
        end
    end
    return true
end

local function onLayouts()
    local layouts, active = EditMode.Layouts()
    if #layouts == 0 then
        return
    end
    if seen == nil then
        follow(layouts, active, L.SHAREDEDITMODE_SWITCHED)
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

-- The layout in use counts as picked just now, for wherever it's remembered.
local function rememberNow()
    seen = false -- anything but a key, so the layout in use counts as a change
    local layouts, active = EditMode.Layouts()
    if #layouts > 0 then
        remember(layouts, active)
    end
end

-- With A Layout for Each Profile, this character switching to another profile switches to that
-- profile's layout. A profile with none yet takes the one in use. The modules are back on by now
-- (Profiles.Switch), so `enabled` and the option are the new profile's.
ns.Profiles.OnChanged(function(switched)
    if not (switched and module.enabled and module.db.byProfile and seen ~= nil) then
        return
    end
    local layouts, active = EditMode.Layouts()
    if #layouts > 0 and not follow(layouts, active, L.SHAREDEDITMODE_SWITCHED_PROFILE) then
        rememberNow()
    end
end)

function module:OnOptionChanged(key)
    -- Either way it's turned, the layout in use is the one to remember where it now goes.
    if key == "byProfile" and self.enabled then
        rememberNow()
    end
end

-- Turned on while playing, not at login (this comes before the look above), by its own checkbox
-- or with Edit Mode: the layout this character uses now is the one to share, rather than one
-- remembered from before.
ns.OnModuleChanged(function(name, key)
    if name == "EditMode" and (key == nil or key == "sharedLayout") and module.enabled then
        rememberNow()
    end
end)
