-- Macros' reminder buttons for an item: Food Buff's and Sleeping Bag's. Each is a secure button that
-- uses an item when clicked, drawn as Smart Buff's Reminder Button is (an icon in Icon Style's look
-- and Glow, two lines of text, and with Background on a box as Border, Border Style, and Border Size
-- say), placed and scaled in Edit Mode. Smart Buff keeps its own button, which also casts on others
-- and hides a buff on a right click; this is the plainer one, for a part that only uses an item.
--
-- The button sits under a frame the game itself hides in combat, so it never needs hiding there,
-- and its item and its showing change only out of combat (ns.AfterCombat). In Edit Mode it shows,
-- with a sample while there's nothing to use, so it can be placed.
local _, ns = ...

local ipairs, format, max = ipairs, string.format, math.max
local CreateFrame, UIParent, GameTooltip = CreateFrame, UIParent, GameTooltip
local RegisterStateDriver, InCombatLockdown = RegisterStateDriver, InCombatLockdown
local UnitIsDeadOrGhost, UnitLevel, GetMaxPlayerLevel = UnitIsDeadOrGhost, UnitLevel, GetMaxPlayerLevel
local IsXPUserDisabled, C_Item, unpack = IsXPUserDisabled, C_Item, unpack

local L = ns.L
local Frames = ns.Frames

local macros = ns.modules.Macros
local internal = macros.internal

local ICON_SIZE = 28
local PAD = 7 -- between the button's edge and its icon, inside the box's border
local GAP = 8 -- between the icon and the text
local SAMPLE_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

---Whether the character is still leveling: below the level cap, with experience gains on. A level
---that can't be read counts as leveling.
---@return boolean
function internal.Leveling()
    if IsXPUserDisabled and IsXPUserDisabled() then
        return false
    end
    local level = UnitLevel("player")
    local cap = GetMaxPlayerLevel and GetMaxPlayerLevel()
    return not (ns.IsNumber(level) and ns.IsNumber(cap) and level >= cap)
end

---The settings of a reminder button under `prefix`, added to a part's `defaults`: its place, scale,
---and look, as Smart Buff's Reminder Button has them.
---@param prefix string
---@param defaults table
---@param y number its default offset below the center of the screen
---@return table defaults
function internal.ReminderDefaults(prefix, defaults, y)
    local key = function(name) return ns.Prefixed.Key(prefix, name) end
    defaults[key("background")] = true -- the button in a tooltip's box
    defaults[key("border")] = true -- that box's thin border
    defaults[key("borderStyle")] = "hud" -- the player frame's bronze rim, or "tooltip"
    defaults[key("borderSize")] = 100 -- percent: that border's thickness
    defaults[key("opacity")] = 80 -- percent: that box's background
    defaults[key("iconStyle")] = "action" -- how the icon is drawn (Lib/IconStyle.lua)
    defaults[key("glow")] = "none" -- a glow on it while the button shows
    defaults[key("outline")] = ns.Fonts.GLOBAL -- its text: Text Style's, else the game font's own
    defaults[key("smooth")] = ns.Fonts.GLOBAL
    defaults[key("x")] = 0 -- the button's offset from the center of the screen
    defaults[key("y")] = y
    defaults[key("scale")] = 100 -- percent
    return defaults
end

---A reminder button's options under `prefix`, under the Frame header: its scale (Edit Mode's slider
---too), its text, its icon's look, and its box. `requires` is the option that shows the button, or
---nil when the part's own checkbox does.
---@param prefix string
---@param requires? string
---@return table[] options
function internal.ReminderOptions(prefix, requires)
    local key = function(name) return ns.Prefixed.Key(prefix, name) end
    local extra = { requires = requires, section = L.EDITMODE_SECTION }
    return {
        ns.EditMode.ScaleOption(key("scale"), ns.OptionWith({}, extra)),
        ns.Fonts.TextOptions(prefix, ns.OptionWith({}, extra)),
        ns.IconStyle.StyleOption(key("iconStyle"), ns.OptionWith({}, extra)),
        ns.IconStyle.GlowOption(key("glow"), ns.OptionWith({}, extra)),
        ns.OptionWith({
            key = key("background"), name = L.MACROS_SMARTBUFF_BACKGROUND,
            description = L.MACROS_SMARTBUFF_BACKGROUND_DESC,
        }, extra),
        Frames.BoxOptions(prefix, {
            requires = key("background"), section = L.EDITMODE_SECTION,
            background = { key = key("opacity") },
        }),
    }
end

---A reminder button for `part`, made the first time it's wanted. `def`:
---  prefix  its settings' prefix (ReminderDefaults, ReminderOptions)
---  label   its name in Edit Mode
---  on      fun(): whether the button is turned on (its part on, and its option)
---  pick    fun(): what it uses now, { item = itemID, line = text under the item's name }, or nil
---  sample  fun(): { item = itemID or nil, line = text } for Edit Mode and the Settings preview
---It returns a reminder with `Want()` (made and given to Edit Mode, or taken from it, as `on` says),
---`Sync()` (picked again and drawn, out of combat), `OptionChanged(key)` (true when the key was one
---of its own), and `preview` for the part's Settings page.
---@param part table
---@param def table
---@return table reminder
function internal.NewReminder(part, def)
    local prefix = def.prefix
    local function key(name)
        return ns.Prefixed.Key(prefix, name)
    end
    local LOOK = {} -- the option keys that change how it's drawn
    for _, name in ipairs({ "background", "border", "borderStyle", "borderSize", "opacity", "iconStyle",
        "glow", "outline", "smooth" }) do
        LOOK[key(name)] = true
    end
    local SCALE = key("scale")

    local reminder = {}
    local holder, button -- the frame the game hides in combat, and the secure button on it
    local editing = false -- Edit Mode is open: the button shows, to be placed
    local shown -- what the button uses now: { item, line }, or nil

    local function nameOf(item)
        local name = item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item)
        if ns.IsText(name, true) then
            return name
        end
        if item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(item) -- GET_ITEM_INFO_RECEIVED follows; the part syncs again
        end
        return part.toggle.name
    end

    -- The icon, the item's name over a line of gray, and the box, as the options say. It also sizes
    -- the frame to the text, so for the secure button it runs only out of combat.
    local function drawFace(frame, choice)
        local db = part.db
        local face = frame.face
        local icon = choice and choice.item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(choice.item)
        face.icon:SetTexture(ns.IsReadable(icon) and icon or SAMPLE_ICON)
        face.title:SetText(choice and choice.item and nameOf(choice.item) or part.toggle.name)
        face.line:SetText(choice and choice.line or "")
        for _, text in ipairs({ face.title, face.line }) do
            ns.Fonts.Apply(text, nil, nil, db[key("outline")], db[key("smooth")])
        end
        -- It shows only with something to use (or in Edit Mode), so its glow is on whenever it is.
        face.style:Set(db[key("iconStyle")], db[key("glow")])
        face.style:Glow(true)
        frame.box:SetShown(db[key("background")] and true or false)
        Frames.StyleBox(frame.box, db[key("border")], db[key("opacity")], db[key("borderStyle")],
            db[key("borderSize")])
        local width = max(face.title:GetStringWidth(), face.line:GetStringWidth())
        frame:SetWidth(PAD + ICON_SIZE + GAP + width + PAD + 2)
    end

    -- What a button is drawn with: the styled box, and above it the face with the icon and text,
    -- since a child frame draws over its parent's regions. The real button's and the sample's.
    local function dress(frame)
        frame:SetSize(160, ICON_SIZE + 2 * PAD)
        local box = Frames.StyledBox(frame)
        box:SetAllPoints(frame)
        frame.box = box
        local face = CreateFrame("Frame", nil, frame)
        face:SetAllPoints(frame)
        face:SetFrameLevel(box:GetFrameLevel() + 1)
        frame.face = face
        face.icon = face:CreateTexture(nil, "ARTWORK")
        face.icon:SetSize(ICON_SIZE, ICON_SIZE)
        face.icon:SetPoint("LEFT", PAD, 0)
        face.style = ns.IconStyle.New(face, face.icon, ICON_SIZE)
        -- The item's name in the game's gold, and the line under it in gray.
        face.title = face:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        face.title:SetPoint("TOPLEFT", face.icon, "TOPRIGHT", GAP, -1)
        face.line = face:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        face.line:SetPoint("BOTTOMLEFT", face.icon, "BOTTOMRIGHT", GAP, 2)
        face.line:SetTextColor(unpack(ns.Colors.GRAY))
    end

    local function onEnter(self)
        self.face.style:SetHover(true)
        local choice = self == button and shown or def.sample()
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        if choice and choice.item then
            GameTooltip:SetItemByID(choice.item)
        else
            GameTooltip:SetText(part.toggle.name)
        end
        GameTooltip:Show()
    end

    local function onLeave(self)
        self.face.style:SetHover(false)
        GameTooltip:Hide()
    end

    local function place()
        if not button or InCombatLockdown() then
            return
        end
        button:SetScale(part.db[SCALE] / 100)
        ns.EditMode.Place(button, part.db[key("x")], part.db[key("y")])
    end

    local function build()
        holder = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
        RegisterStateDriver(holder, "visibility", "[combat] hide; show")
        button = CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
        button:SetFrameStrata("MEDIUM")
        -- Down and up, so it acts on whichever the player's "Cast action keybinds on key down" says.
        button:RegisterForClicks("AnyUp", "AnyDown")
        dress(button)
        button:SetScript("OnEnter", onEnter)
        button:SetScript("OnLeave", onLeave)
        button:Hide()
    end

    local waiting = false -- a sync asked for in combat, made once it ends

    local function syncNow()
        waiting = false
        shown = def.on() and def.pick() or nil
        if not button then
            return
        end
        local item = shown and shown.item
        button:SetAttribute("type", item and "item" or nil)
        button:SetAttribute("item", item and format("item:%d", item) or nil)
        drawFace(button, shown or (editing and def.sample()) or nil)
        local dead = UnitIsDeadOrGhost("player")
        button:SetShown(def.on() and (editing or shown ~= nil and not ns.IsTrueOrSecret(dead)) or false)
    end

    ---Picks what the button uses again and draws it, out of combat: asked in combat, once it ends,
    ---however many times it was asked.
    function reminder.Sync()
        if InCombatLockdown() then
            if not waiting then
                waiting = true
                ns.AfterCombat(syncNow)
            end
            return
        end
        syncNow()
    end

    local function onEditMode(active)
        editing = active and true or false
        reminder.Sync()
    end

    ---Makes the button and gives it to Edit Mode, or takes it from there, as `on` says.
    function reminder.Want()
        ns.AfterCombat(function()
            if def.on() then
                if not button then
                    build()
                end
                place()
                ns.EditMode.Register(button, def.label, function(x, y)
                    part.db[key("x")], part.db[key("y")] = x, y
                end, {
                    onChange = onEditMode,
                    reset = function()
                        -- Forgotten: the default spot, today's or a later one.
                        part.db[key("x")], part.db[key("y")] = nil, nil
                        place()
                    end,
                    scale = ns.EditMode.Scale(function() return part.db[SCALE] end, function(value)
                        part.db[SCALE] = value
                        place()
                    end),
                })
            elseif button then
                ns.EditMode.Unregister(button)
                editing = false
            end
            reminder.Sync()
        end)
    end

    ---Redraws or places the button for an option of its own. True when `changed` was one.
    ---@param changed string
    ---@return boolean
    function reminder.OptionChanged(changed)
        if LOOK[changed] then
            reminder.Sync()
            return true
        elseif changed == SCALE then
            place() -- set on the Settings page; Edit Mode's slider places it by itself
            return true
        end
        return false
    end

    -- Text Style's change restyles the button's text, and its width follows (out of combat).
    ns.Fonts.Follow(part, function()
        if button then
            reminder.Sync()
        end
    end)

    -- The part's preview: its button, with what it would use now or a sample, in the look its
    -- options give it. A click on it does nothing.
    reminder.preview = {
        stage = "frame",
        build = function(parent)
            local sample = CreateFrame("Frame", nil, parent)
            dress(sample)
            sample:EnableMouse(true)
            sample:SetScript("OnEnter", onEnter)
            sample:SetScript("OnLeave", onLeave)
            return sample
        end,
        paint = function(stage)
            stage.sample:SetScale(part.db[SCALE] / 100)
            drawFace(stage.sample, (def.on() and def.pick()) or def.sample())
        end,
    }

    return reminder
end
