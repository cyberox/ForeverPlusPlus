-- The player's talent tabs and where their points are. Forever's talents are Classic trees on the
-- trait system: one CamelotCombat config with one tree, whose display groups are the tabs, and
-- C_Traits.GetGroupCurrencyInfo says what's spent in each (a tab with nothing spent is left out
-- of its answer). C_SpecializationInfo can't tell the tabs apart here: it names the class and
-- counts no points (docs/forever-api.md, Talents). Nothing is cached, so read on a change.
local _, ns = ...

local ipairs, type, sort, concat, format = ipairs, type, table.sort, table.concat, string.format
local C_ClassTalents, C_Traits = C_ClassTalents, C_Traits

local Talents = {}
ns.Talents = Talents

local readable = ns.IsReadable

-- The points spent in a display group, 0 when the game lists none.
local function spentIn(configID, groupID)
    local ok, result = pcall(C_Traits.GetGroupCurrencyInfo, configID, { groupID })
    local entry = ok and type(result) == "table" and result[1]
    local currency = entry and type(entry.currencyInfos) == "table" and entry.currencyInfos[1]
    local spent = currency and currency.spent
    return ns.IsNumber(spent) and spent or 0
end

---The config another player's talents are in after the server answers an inspect
---(Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID, -1 in the client's API docs), for Tabs.
Talents.INSPECT = -1

---The player's talent tabs in order: `{ index, groupID, name, icon, order, spent }` each (`icon` a
---file ID, or nil when the game gives none), or nil
---while the client has no talent data yet (early at login, or a client without trait trees).
---With `configID` (Talents.INSPECT), the tabs of that config instead: the player last inspected.
---@param configID number?
---@return table[]?
function Talents.Tabs(configID)
    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits
        and C_Traits.GetConfigInfo and C_Traits.GetGroupDisplayInfoByTreeID
        and C_Traits.GetGroupCurrencyInfo) then
        return nil
    end
    configID = configID or C_ClassTalents.GetActiveConfigID()
    local info = configID and C_Traits.GetConfigInfo(configID)
    local trees = info and readable(info.treeIDs) and info.treeIDs
    local treeID = type(trees) == "table" and trees[1]
    if not treeID then
        return nil
    end
    local tabs = {}
    for _, group in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}) do
        if type(group) == "table" and readable(group.groupID) then
            local icon = group.icon
            tabs[#tabs + 1] = {
                groupID = group.groupID,
                name = ns.IsText(group.displayName) and group.displayName or "",
                -- The tab's art, a file ID in the group's display info (docs/forever-api.md).
                icon = ns.IsNumber(icon) and icon > 0 and icon or nil,
                order = readable(group.orderIndex) and group.orderIndex or 0,
                spent = spentIn(configID, group.groupID),
            }
        end
    end
    if #tabs == 0 then
        return nil
    end
    sort(tabs, function(a, b)
        return a.order < b.order
    end)
    for i, tab in ipairs(tabs) do
        tab.index = i
    end
    return tabs
end

---The tab with the most points, and the points spent in all. The first tab in order wins a tie.
---Nil while there's no talent data. `configID` as for Tabs; or pass the `tabs` Tabs gave.
---@param configID number?
---@param tabs table[]?
---@return table? tab
---@return number total
function Talents.Dominant(configID, tabs)
    tabs = tabs or Talents.Tabs(configID)
    if not tabs then
        return nil, 0
    end
    local best, total = nil, 0
    for _, tab in ipairs(tabs) do
        total = total + tab.spent
        if not best or tab.spent > best.spent then
            best = tab
        end
    end
    return best, total
end

---The talent set in use, as the talent window's Primary and Secondary tabs: 1, or 2 on the
---second (dual specialization). Probe: Mainline's names; 1 without them. That its numbers match
---the window's tab keys is Unverified (docs/forever-api.md, Talents).
---@return number
function Talents.Group()
    local get = C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup or GetActiveSpecGroup
    local group = get and get()
    return ns.IsNumber(group) and group or 1
end

---The points in each tab, in the tabs' order, joined with slashes: "17/26/8".
---@param tabs table[] what Tabs gave
---@return string
function Talents.Points(tabs)
    local points = {}
    for i, tab in ipairs(tabs) do
        points[i] = tab.spent
    end
    return concat(points, "/")
end

---A tab's icon as text at the height of the text around it, or nil when it has none.
---@param tab table one of Tabs' tabs
---@return string?
function Talents.Icon(tab)
    return tab.icon and format("|T%d:0|t", tab.icon) or nil
end
