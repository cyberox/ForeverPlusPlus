-- Blizzard's status tracking bars (experience, reputation): the divider lines over them, which a
-- module can take off its bar. The lines belong to a bar's container, not the bar (Edit Mode's
-- two containers each show one bar at a time), so one place decides for each container: its lines
-- are faded out while the bar it shows is one a module wants solid. Nothing is hooked until a
-- module asks. From Blizzard_StatusTrackingBar (Mainline/StatusTrackingManagerOverrides.lua,
-- Forever build 70938). And a font string of ours over each bar of a kind, for a module that
-- shows its own bar text (see Our text over a bar).
local _, ns = ...

local ipairs, pairs, setmetatable, hooksecurefunc = ipairs, pairs, setmetatable, hooksecurefunc
local abs = math.abs
local CreateFrame = CreateFrame

local L = ns.L

local StatusBars = {}
ns.StatusBars = StatusBars

local wanted = {} -- bar kind ("Experience", "Reputation") -> the module that owns its Solid Bar
local hooked = setmetatable({}, { __mode = "k" }) -- containers and bars already hooked

-- Whether the container shows a bar whose module has Solid Bar on.
local function solid(container)
    local kinds = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
    if not (kinds and container.bars) then
        return false
    end
    for kind, module in pairs(wanted) do
        local bar = kinds[kind] and container.bars[kinds[kind]]
        if bar and bar:IsShown() and module.enabled and module.db.solid then
            return true
        end
    end
    return false
end

local apply

-- At login the lines came back after ours were faded, with nothing of the above run again
-- (in game, 2026-11-16: 19 lines at alpha 1 beside a shown bar with Solid Bar on; reported again
-- 2026-12-02, on a first login). So every change is also looked at a frame later and a second
-- later, the container's own fades say when they start and end, and while a bar is solid a watcher
-- looks twice a second (see watch), so whatever puts the lines back, they don't stay.
local nextFrame = ns.Frames.Coalesce(function() apply() end)
local settled = ns.Frames.Coalesce(function() apply() end, 1)
local function onChange()
    apply()
    nextFrame()
    settled()
end

local WATCH = 0.5 -- seconds between the watcher's looks
local ANIMATIONS = { "FadeInAnimation", "FadeOutAnimation", "MaxLevelFadeOutAnimation" }

local listening
local watcher -- our own frame, shown (so its OnUpdate runs) only while a bar is solid

-- Whether any module that owns a Solid Bar is on with it on.
local function anyWanted()
    for _, module in pairs(wanted) do
        if module.enabled and module.db.solid then
            return true
        end
    end
    return false
end

-- Sets each container's lines to what its bar wants. Only a line that's wrong is written.
local function paint(manager)
    for _, container in ipairs(manager.barContainers) do
        -- Made by UpdateDividers the first time it runs, not in the container's XML.
        local pool = container["HorizontalDividersPool"] ---@type table?
        if pool then
            local alpha = solid(container) and 0 or 1
            for divider in pool:EnumerateActive() do
                if divider:GetAlpha() ~= alpha then
                    divider:SetAlpha(alpha)
                end
            end
        end
    end
end

-- The watcher's look: the lines again, with nothing hooked or queued.
local function watch()
    local manager = StatusTrackingBarManager
    if manager and manager.barContainers then
        paint(manager)
    end
end

local function hook(manager)
    if not hooked[manager] then
        hooked[manager] = true
        -- Blizzard picks each container's bar here, and lays the lines out again here.
        if manager.UpdateBarsShown then
            hooksecurefunc(manager, "UpdateBarsShown", onChange)
        end
        if manager.CheckForLayoutChange then
            hooksecurefunc(manager, "CheckForLayoutChange", onChange)
        end
    end
    for _, container in ipairs(manager.barContainers) do
        if not hooked[container] then
            hooked[container] = true
            -- Blizzard lays the lines out again when the bar's width changes.
            hooksecurefunc(container, "UpdateDividers", onChange)
            -- The bar is swapped inside the container's fades, which outlast a fixed wait.
            for _, key in ipairs(ANIMATIONS) do
                local animation = container[key]
                if animation and animation.HookScript then
                    animation:HookScript("OnPlay", onChange)
                    animation:HookScript("OnFinished", onChange)
                    animation:HookScript("OnStop", onChange)
                end
            end
        end
        -- Each bar by itself: a container found before its bars were made gets them later.
        for _, bar in pairs(container.bars or {}) do
            if not hooked[bar] then
                hooked[bar] = true
                bar:HookScript("OnShow", onChange)
                bar:HookScript("OnHide", onChange)
            end
        end
    end
end

function apply()
    local manager = StatusTrackingBarManager
    if not (manager and manager.barContainers) then
        return
    end
    if not listening then
        listening = true
        -- Blizzard picks and shows the bars here, after the modules have turned on.
        ns.On("PLAYER_ENTERING_WORLD", onChange)
        ns.On("LOADING_SCREEN_DISABLED", onChange)
    end
    hook(manager)
    paint(manager)
    local wants = anyWanted()
    if wants and not watcher then
        watcher = CreateFrame("Frame")
        watcher:SetScript("OnUpdate", ns.Frames.Throttled(WATCH, watch))
    end
    if watcher then
        watcher:SetShown(wants)
    end
end

---Fades each container's divider lines out or back in, for what it shows now. A module calls it
---when it turns on or off and when its Solid Bar option changes.
function StatusBars.Refresh()
    onChange()
end

---Gives a module's bar its Solid Bar option: the bar's divider lines are off while the module is
---on with `module.db.solid` true. The module lists `StatusBars.SolidOption()` in its options and
---calls `StatusBars.Refresh()` as above.
---@param module table
---@param kind string a key of `StatusTrackingBarInfo.BarsEnum`: "Experience" or "Reputation"
function StatusBars.Solid(module, kind)
    wanted[kind] = module
end

-- Our text over a bar ------------------------------------------------------------------------------
-- A module that shows its own text on a bar (XP Bar Text, Reputation Bar Text) hides Blizzard's
-- bar text's frame and shows a font string of ours, in the same font and spot, instead. Each
-- container has its own bar of each kind, so each gets one.

local textsOf = {} -- bar kind -> { bars = the bars found, in order, texts = bar -> our font string }

---A font string of ours over one bar, hidden, in Blizzard's bar text's font and spot: for a bar of
---Blizzard's (`Texts` makes them) and for a sample of one (`Lib/Previews.lua`'s status bar stage).
---@param bar table a bar with `OverlayFrame`
---@param sample? boolean a sample on a Settings page, which stays in the page's strata
---@return table text
function StatusBars.NewText(bar, sample)
    -- Our own frame like Blizzard's OverlayFrame, so that one (holding only Blizzard's
    -- text) can be hidden while ours shows. Hidden, not alpha 0: on Forever something
    -- outside Lua put its alpha back to 1 just after login (2026-10-13).
    local holder = CreateFrame("Frame", nil, bar)
    if not sample then
        holder:SetFrameStrata("MEDIUM") -- Blizzard's bar text's
    end
    holder:SetAllPoints(bar.OverlayFrame)
    -- Above the bar's divider lines and border, as Blizzard's text is.
    holder:SetFrameLevel(bar.OverlayFrame:GetFrameLevel() + 1)
    local ours = holder:CreateFontString(nil, "ARTWORK", "TextStatusBarText")
    ours:SetDrawLayer("ARTWORK", 5)
    ours:SetPoint("CENTER", holder, "CENTER", 0, 0)
    ours:Hide()
    return ours
end

---A sample bar's divider lines off while `module` is `on` with Solid Bar, and on otherwise: the
---status bar stage's bars, in a module's `preview.paint`.
---@param module table
---@param bar table a sample bar with `dividers`
---@param on any whether the module's drawing shows
function StatusBars.SampleSolid(module, bar, on)
    local alpha = on and module.db.solid and 0 or 1
    for _, line in ipairs(bar.dividers) do
        line:SetAlpha(alpha)
    end
end

---Fits a sample bar's text of ours to the bar, where it's wider: a sample bar is narrower than
---the game's, which has room for the longest line. The text stays at its own size, since shrunk
---to fit it couldn't be read: it breaks in two at the gap between its parts (`gap`, the text the
---module joins them with) nearest its middle, the first line over the bar and the second under
---it. Text with no such gap is shrunk instead. In a module's `preview.paint`, after it writes the
---text.
---@param bar table a sample bar
---@param text table the font string `NewText(bar, true)` made
---@param gap? string what joins the text's parts
function StatusBars.FitSample(bar, text, gap)
    local holder = text:GetParent()
    holder:SetScale(1)
    text:ClearAllPoints()
    text:SetPoint("CENTER", holder, "CENTER", 0, 0)
    local wide, room = text:GetStringWidth(), bar:GetWidth()
    if not (ns.IsNumber(wide) and ns.IsNumber(room) and room > 0 and wide > room) then
        return
    end
    local whole = text:GetText()
    local at, best
    if gap and ns.IsText(whole, true) then
        local middle, from = #whole / 2, 1
        while true do
            local first = whole:find(gap, from, true)
            if not first then
                break
            end
            if not best or abs(first - middle) < best then
                at, best = first, abs(first - middle)
            end
            from = first + #gap
        end
    end
    if not at then
        holder:SetScale(room / wide)
        return
    end
    text:SetText(whole:sub(1, at - 1) .. "\n" .. whole:sub(at + #gap))
    -- The first line where the one line was, on the bar's middle.
    local _, size = text:GetFont()
    text:ClearAllPoints()
    text:SetPoint("TOP", holder, "CENTER", 0, (ns.IsNumber(size) and size or 10) / 2)
end
---Our font string over each container's bar of `kind`, made the first time a bar is found, so
---calling it again makes only what's missing. Nil when the bars can't be found yet (before
---Blizzard_StatusTrackingBar has loaded). The tables are the same on every call: the module hooks
---the bars in `bars`, sets and shows its text in `texts[bar]`, and hides it again with
---`bar.OverlayFrame` shown once it turns off.
---@param kind string a key of `StatusTrackingBarInfo.BarsEnum`: "Experience" or "Reputation"
---@param needs? fun(bar: table): any more a bar must have to get one
---@param made? fun(bar: table) called right after a bar gets its font string
---@return table? bars
---@return table? texts
function StatusBars.Texts(kind, needs, made)
    local manager = StatusTrackingBarManager
    local index = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
        and StatusTrackingBarInfo.BarsEnum[kind]
    if not (manager and manager.barContainers and index) then
        return nil, nil
    end
    local own = textsOf[kind]
    if not own then
        own = { bars = {}, texts = setmetatable({}, { __mode = "k" }) }
        textsOf[kind] = own
    end
    local bars, texts = own.bars, own.texts
    for _, container in ipairs(manager.barContainers) do
        local bar = container.bars and container.bars[index]
        if bar and bar.OverlayFrame and bar.OverlayFrame.Text and not texts[bar]
            and (not needs or needs(bar)) then
            texts[bar] = StatusBars.NewText(bar)
            if made then
                made(bar)
            end
            bars[#bars + 1] = bar
        end
    end
    return bars, texts
end

---The Solid Bar checkbox, for a module's options (its default, `solid = false`, in its defaults).
---@param extra? table more fields for the option, such as `section` and `added`
---@return table option
function StatusBars.SolidOption(extra)
    return ns.OptionWith({ key = "solid", name = L.STATUSBARS_SOLID, description = L.STATUSBARS_SOLID_DESC },
        extra)
end
