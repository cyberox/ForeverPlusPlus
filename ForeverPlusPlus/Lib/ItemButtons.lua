-- Blizzard's item buttons, for modules that mark items on them: the bag windows and their buttons,
-- the bank's (and our Bank Snapshot window's), the merchant's buttons, the auction house's browse
-- list, the loot window and loot rolls, quest reward choices, our own textures laid over their
-- icons, and an item's tooltip lines. Nothing is written onto Blizzard's frames: what a module
-- lays on an icon is kept in a weak table of its own.
local _, ns = ...

local _G, ipairs, pairs, type, setmetatable, floor = _G, ipairs, pairs, type, setmetatable, math.floor
local next, tonumber, rawget, concat, format = next, tonumber, rawget, table.concat, string.format
local C_TooltipInfo, GetTime = C_TooltipInfo, GetTime

local ItemButtons = {}
ns.ItemButtons = ItemButtons

local function weak()
    return setmetatable({}, { __mode = "k" })
end

-- Marks on icons --------------------------------------------------------------------------------
-- Every module that puts a mark on an item or action button icon (Upgrade Arrows, Appearance
-- Icons, Already Known, Spell Ranks) offers the same options for it, in this order: its style if
-- it has one, Corner, a size in pixels (step 2, up to 32), and Padding (0 to 10 pixels, 1 by
-- default).

local L = ns.L

---The corners a mark can sit in, as a dropdown's choices, named as every position dropdown names them.
ItemButtons.CORNERS = {
    { "TOPLEFT", L.POSITION_TOPLEFT },
    { "TOPRIGHT", L.POSITION_TOPRIGHT },
    { "BOTTOMLEFT", L.POSITION_BOTTOMLEFT },
    { "BOTTOMRIGHT", L.POSITION_BOTTOMRIGHT },
}

-- Each option here has a fixed key and takes `extra`, fields laid over it (`section`, `added`,
-- `shown`, `conflicts`, a different `min`, and a `name` or `description` in the module's words).
local withExtra = ns.OptionWith

---The Corner dropdown (key `corner`), the same for every mark. Give it a `description` in `extra`:
---what sits in the corner, in the module's words.
---@param extra table
---@return table option
function ItemButtons.CornerOption(extra)
    return withExtra({
        key = "corner", name = L.ICONMARK_CORNER, choices = ItemButtons.CORNERS,
    }, extra)
end

---The mark's size slider (key `size`): 8 to 32 pixels in steps of 2 unless `extra` says otherwise.
---Give it a `name` ("Arrow Size", "Check Size") in `extra`. Its description is the same for every
---mark (the size on a full-size icon, smaller on smaller ones), unless `extra` gives its own.
---@param extra table
---@return table option
function ItemButtons.SizeOption(extra)
    return withExtra({
        key = "size", min = 8, max = 32, step = 2, format = L.ICONMARK_PIXELS,
        description = L.ICONMARK_SIZE_DESC,
    }, extra)
end

---The Padding slider (key `padding`), 0 to 10 pixels, the same for every mark.
---@param extra? table
---@return table option
function ItemButtons.PaddingOption(extra)
    return withExtra({
        key = "padding", name = L.ICONMARK_PADDING, description = L.ICONMARK_PADDING_DESC,
        min = 0, max = 10, step = 1, format = L.ICONMARK_PIXELS,
    }, extra)
end

-- Marks that share a corner ----------------------------------------------------------------------
-- Each mark's corner registers here (ItemButtons.MarkCorner), and the Corner option of whichever
-- of two marks shipped later gets the gray row saying the other is in that corner too (its
-- `conflicts`, which Settings shows only while both modules are on, and here only while both
-- parts are, for marks that are parts), so no module lists another by hand. Two marks meet only
-- on a kind of item both mark, and a mark shown in one place only (Best Quest Reward's quest
-- rewards) only while the other marks that place too.
local corners = {}

---A mark's option key with its part's prefix: `corner` is `knownCorner` for the prefix "known".
---Marks that are parts of one module (Item Marks) each keep their own Corner, size, Padding, and
---Show On checkboxes this way.
---@param prefix string? nil or "" for the plain key
---@param key string
---@return string
function ItemButtons.Key(prefix, key)
    return ns.Prefixed.Key(prefix, key)
end

-- Whether a registered mark's part is on (a mark of a module that isn't a part's always is: the
-- module's own on and off is Settings').
local function partOn(entry)
    local module = entry.part and ns.modules[entry.module]
    return not module or ns.PartOn(module, entry.part)
end

local function overlap(a, b)
    for kind in pairs(a.marks) do
        if b.marks[kind] then
            return true
        end
    end
    return false
end

-- The row on `newer`'s Corner while `older` sits in the same corner.
local function conflictWith(newer, older)
    return {
        module = older.module, key = older.key, text = older.text,
        when = function(db, other)
            return partOn(newer) and partOn(older)
                and (not newer.shows or newer.shows(db)) and (not older.shows or older.shows(other))
                and db[newer.key] == other[older.key]
                and (not newer.place or other[ItemButtons.Key(older.prefix, newer.place)])
                and (not older.place or db[ItemButtons.Key(newer.prefix, older.place)])
                and true or false
        end,
    }
end

---Registers a corner a mark can sit in, for the rows that say another mark shares it, and returns
---those rows for the Corner option's `conflicts`: the list fills as other marks register.
---@param module table
---@param mark table `key` (its corner option); `marks`, the kinds of item it marks as a set (`gear`,
---`known`: two marks meet only on a kind both mark); `text`, the row another mark's Corner shows
---while this one is in the same corner; `shows(db)`, whether it's in that corner as set; `place`,
---the one place key it marks, if only one; `prefix`, its part's prefix on the Show On keys
---(`ItemButtons.Key`), when it has one; and `since`, the version its corner first shipped (the
---module's `added` unless given), which decides whose Corner gets the row. `module` can be a
---part: two parts of one module are two marks, and the row shows only while both are on.
---@return table conflicts
function ItemButtons.MarkCorner(module, mark)
    local toggle = module.toggle
    local entry = {
        module = module.name, part = toggle and module.key or nil, key = mark.key, marks = mark.marks or {},
        text = mark.text, shows = mark.shows, place = mark.place, prefix = mark.prefix,
        since = mark.since or module.added or (toggle and toggle.added) or "0", conflicts = {},
    }
    for _, other in ipairs(corners) do
        if (other.module ~= entry.module or other.part ~= entry.part) and overlap(entry, other) then
            -- The one registered later is the newer when both shipped in the same version.
            local newer, older = entry, other
            if ns.Text.NewerVersion(other.since, entry.since) then
                newer, older = other, entry
            end
            if older.text then
                newer.conflicts[#newer.conflicts + 1] = conflictWith(newer, older)
            end
        end
    end
    corners[#corners + 1] = entry
    return entry.conflicts
end

-- The fields of MarkOptions' `extra` that are for one of its options, not all.
local MARK_OWN = { corner = true, size = true, padding = true, mark = true, prefix = true }

---A mark's look as one group for `ns.Options`, the same set and order for every mark: Corner, its
---size, and Padding, under the Mark section unless `extra.section` names the module's own (or is
---false, for none). `extra`'s other fields go on all three (`shown`, `added`); `extra.corner`,
---`extra.size`, and `extra.padding` on one (the Corner's `description`, the size's `name`,
---`description`, and `min`); `extra.mark` registers the corner (`ItemButtons.MarkCorner`), with
---the Corner's `added` as its `since`. With `extra.prefix` the three keys take it
---(`ItemButtons.Key`: `knownCorner`, `knownSize`, `knownPadding`), for a mark that is one part of
---a module of marks; `ItemButtons.PlaceMark` reads them with the same prefix.
---@param module table the module, or the part the mark is
---@param extra table
---@return table group
function ItemButtons.MarkOptions(module, extra)
    local all = ns.FieldsExcept(extra, MARK_OWN)
    if all.section == nil then
        all.section = L.ICONMARK_SECTION_MARK
    end
    local prefix = extra.prefix
    local function own(key)
        local option = withExtra(withExtra({}, all), extra[key])
        if prefix and option.key == nil then
            option.key = ItemButtons.Key(prefix, key)
        end
        return option
    end
    local corner = own("corner")
    corner.conflicts = ItemButtons.MarkCorner(module,
        withExtra({ key = corner.key or "corner", since = corner.added, prefix = prefix }, extra.mark))
    return {
        ItemButtons.CornerOption(corner),
        ItemButtons.SizeOption(own("size")),
        ItemButtons.PaddingOption(own("padding")),
    }
end

-- The places a module can mark items in, by their option keys, with the same names everywhere.
local PLACE_NAMES = {
    bags = L.ICONMARK_PLACE_BAGS,
    bank = L.ICONMARK_PLACE_BANK,
    merchant = L.ICONMARK_PLACE_MERCHANT,
    auction = L.ICONMARK_PLACE_AUCTION,
    loot = L.ICONMARK_PLACE_LOOT,
    mail = L.ICONMARK_PLACE_MAIL,
    quests = L.ICONMARK_PLACE_QUESTS,
}

---A place's checkbox in a mark's Show On section (key `place`): its name is the same in every
---module, its description says what that module does there. List them bags, bank, merchant,
---auction, loot, then the module's own (mail, quests). Give it a `description` in `extra`. With
---`prefix`, its key takes it (`ItemButtons.Key`: `knownBags`), as a mark that is a part's does.
---Another addon's window (journal, polestar) has no checkbox here: those are in the Compatible
---Addons module, under the addon's part (Lib/OtherAddons.lua).
---@param place string bags, bank, merchant, auction, loot, mail, or quests
---@param extra? table
---@param prefix? string
---@return table option
function ItemButtons.PlaceOption(place, extra, prefix)
    local option = {
        key = ItemButtons.Key(prefix, place), name = PLACE_NAMES[place], section = L.ICONMARK_SECTION_SHOW,
    }
    return withExtra(option, extra)
end

-- A bag slot's icon (ContainerFrameItemButtonTemplate, 37 square): a mark's Size option is its
-- size there.
ItemButtons.BAG_ICON = 37

---A mark's size on `icon`: `size` pixels on an icon `reference` wide (a bag icon unless given),
---in proportion to this icon's own width, so a mark looks the same on a loot roll, a merchant's
---item, or the auction house's small icons. `size` itself while the icon has no width yet.
---@param icon table? the region the mark sits on
---@param size number
---@param reference? number
---@return number
function ItemButtons.MarkSize(icon, size, reference)
    local width = icon and icon.GetWidth and icon:GetWidth()
    if ns.IsNumber(width) and width > 0 then
        return floor(size * width / (reference or ItemButtons.BAG_ICON) + 0.5)
    end
    return size
end

---Puts a mark in a corner of an icon (or any region), `padding` pixels in from it: right and down
---from the top left, left and up from the bottom right.
---@param mark table a Texture
---@param icon table the region it sits on
---@param corner string TOPLEFT, TOPRIGHT, BOTTOMLEFT, or BOTTOMRIGHT
---@param padding? number
function ItemButtons.PlaceInCorner(mark, icon, corner, padding)
    padding = padding or 0
    local x = corner:find("LEFT") and padding or -padding
    local y = corner:find("TOP") and -padding or padding
    mark:ClearAllPoints()
    mark:SetPoint(corner, icon, corner, x, y)
end

---Sizes and places a mark as its module's Size, Corner, and Padding options say (`db.size`,
---`db.corner`, `db.padding`, or with `prefix` the keys `MarkOptions` made with it): the size in
---proportion to the icon, in from the corner picked.
---@param mark table a Texture
---@param icon table the region it sits on
---@param db table the module's settings
---@param reference? number the icon width `db.size` is for (a bag icon unless given)
---@param prefix? string the mark's prefix on those keys (`ItemButtons.Key`)
function ItemButtons.PlaceMark(mark, icon, db, reference, prefix)
    local key = ItemButtons.Key
    local size = ItemButtons.MarkSize(icon, db[key(prefix, "size")], reference)
    mark:SetSize(size, size)
    ItemButtons.PlaceInCorner(mark, icon, db[key(prefix, "corner")], db[key(prefix, "padding")])
end

local bagFrames

---Blizzard's bag windows that are there: the combined bags, then one per bag. FrameXML makes
---them at load, so the list is made once; don't change it.
---@return table[]
function ItemButtons.Frames()
    if not bagFrames then
        bagFrames = { _G.ContainerFrameCombinedBags }
        for i = 1, _G.NUM_CONTAINER_FRAMES or 13 do
            bagFrames[#bagFrames + 1] = _G["ContainerFrame" .. i]
        end
    end
    return bagFrames
end

---An item button's icon texture: `icon` (Mainline's ItemButton), `Icon`, or the one named after
---the button (a plain Button from the template, as GW2 UI makes on some clients).
---@param button table
---@return table?
function ItemButtons.ButtonIcon(button)
    local icon = button.icon or button.Icon
    if not icon and button.GetName then
        local name = button:GetName()
        icon = name and _G[name .. "IconTexture"]
    end
    return icon
end

---Calls `fn(button, icon, bag, slot)` for each item button in a bag window.
---@param frame table a bag window from `ItemButtons.Frames`
---@param fn function
function ItemButtons.EachBagButton(frame, fn)
    if not frame.EnumerateValidItems then
        return
    end
    for _, button in frame:EnumerateValidItems() do
        local bag = button.GetBagID and button:GetBagID() or button:GetParent():GetID()
        fn(button, button.icon or button.Icon, bag, button:GetID())
    end
end

---`update(frame)` at most once a frame for each bag window: the first call in a frame runs at
---once, and any more for that window in the same frame run it once more on the next. Blizzard's
---bags call UpdateItems once per bag, so the combined bags opening drew every slot five times
---over in one frame, for each module that marks them: the hitch a player saw opening the bags.
---The run on the next frame still sees what the later calls changed. Its runs are charged to
---`module` and dropped while it's off (`Frames.Coalesce`).
---@param module table
---@param update fun(frame: table)
---@return fun(frame: table) draw
function ItemButtons.OncePerFrame(module, update)
    local ranAt = weak() -- frame -> GetTime() of its last run, the same for the whole of a frame
    local again = weak() -- frame -> true while it waits for the next frame
    local flush = ns.Frames.Coalesce(function()
        local frames = {}
        for frame in pairs(again) do
            frames[#frames + 1] = frame
        end
        for _, frame in ipairs(frames) do
            if again[frame] then
                again[frame] = nil
                ranAt[frame] = GetTime()
                update(frame)
            end
        end
    end, nil, module)
    return function(frame)
        local now = GetTime()
        if ranAt[frame] == now then
            again[frame] = true
            flush()
            return
        end
        ranAt[frame], again[frame] = now, nil
        update(frame)
    end
end

local bagDraws = weak() -- update -> its OncePerFrame, the same one every OnEnable (module:Hook hooks
-- once per function, and a new one would hook again each time the module turns on)

---Runs `update(frame)` as each bag window draws its items, at most once a frame for each
---(`OncePerFrame`), through a hook on `module` (so it stops when the module turns off).
---@param module table
---@param update fun(frame: table)
function ItemButtons.HookBags(module, update)
    local draw = bagDraws[update]
    if not draw then
        draw = ItemButtons.OncePerFrame(module, update)
        bagDraws[update] = draw
    end
    for _, frame in ipairs(ItemButtons.Frames()) do
        module:Hook(frame, "UpdateItems", draw) -- skipped on a window without it
    end
end

---Calls `update(frame)` for each bag window that's open.
---@param update fun(frame: table)
function ItemButtons.EachOpenBag(update)
    for _, frame in ipairs(ItemButtons.Frames()) do
        if frame:IsShown() then
            update(frame)
        end
    end
end

-- Bag addons ------------------------------------------------------------------------------------
-- Baganator's and GW2 UI's own bag buttons (Lib/BagAddons.lua), for while one of them draws the
-- bags instead of Blizzard's windows above.

---Calls `fn(button, icon, bag, slot, bank)` for each item button a bag addon shows for the
---player's own items, `bank` true for one in its bank. Does nothing without a bag addon.
---@param fn fun(button: table, icon: table?, bag: number, slot: number, bank: boolean)
function ItemButtons.EachAddonBagButton(fn)
    ns.BagAddons.EachButton(function(button, bag, slot, bank, art)
        fn(button, ItemButtons.ButtonIcon(art or button), bag, slot, bank)
    end)
end

local addonBagUpdates = weak() -- update -> it coalesced, the same one every OnEnable

---Runs `update()` on the next frame whenever a bag addon's bags show, hide, or lay their items
---out again, while `module` is on. Call it from OnEnable.
---@param module table
---@param update fun()
function ItemButtons.HookAddonBags(module, update)
    local coalesced = addonBagUpdates[update]
    if not coalesced then
        coalesced = ns.Frames.Coalesce(update, nil, module)
        addonBagUpdates[update] = coalesced
    end
    ns.BagAddons.Watch(module, coalesced)
end

-- Bank --------------------------------------------------------------------------------------------

---Calls `fn(icon, tab, slot)` for each item button of the bank's shown tab, with its bag (tab)
---and slot for C_Container (nil when the button can't say). Forever's bank is Blizzard's
---BankPanel with tabs (Blizzard_UIPanels_Game, Camelot BankFrame).
---@param fn fun(icon: table?, tab: number?, slot: number?)
function ItemButtons.EachBankButton(fn)
    local panel = _G.BankPanel
    if not (panel and panel.EnumerateValidItems) then
        return
    end
    for button in panel:EnumerateValidItems() do
        local tab, slot
        if button.GetBankTabID and button.GetContainerSlotID then
            tab, slot = button:GetBankTabID(), button:GetContainerSlotID()
        end
        fn(button.icon, tab, slot)
    end
end

---Runs `update()` as the bank draws its shown tab's items, through `module` (so it stops when the
---module turns off).
---@param module table
---@param update fun()
function ItemButtons.HookBank(module, update)
    module:Hook(_G.BankPanel, "RefreshAllItemsForSelectedTab", update)
    module:Hook(_G.BankPanel, "GenerateItemSlotsForSelectedTab", update)
end

-- Merchant ----------------------------------------------------------------------------------------

---The icon of the merchant's `i`th button on the page, or nil.
---@param i number
---@return table?
function ItemButtons.MerchantIcon(i)
    local button = _G["MerchantItem" .. i .. "ItemButton"]
    return button and (button.icon or _G["MerchantItem" .. i .. "ItemButtonIconTexture"])
end

---Calls `fn(icon, index)` for each button on the merchant's page, with the merchant item index it
---shows (for GetMerchantItemLink). Does nothing without the merchant window.
---@param fn function
function ItemButtons.EachMerchantItem(fn)
    local frame = _G.MerchantFrame
    if not (frame and _G.GetMerchantItemLink) then
        return
    end
    local perPage = _G.MERCHANT_ITEMS_PER_PAGE or 10
    for i = 1, perPage do
        fn(ItemButtons.MerchantIcon(i), ((frame.page or 1) - 1) * perPage + i)
    end
end

---Whether the merchant window shows its Merchant tab: Buyback shows its items on the same buttons.
---@return boolean
function ItemButtons.MerchantShown()
    local frame = _G.MerchantFrame
    return frame and frame:IsShown() and (frame.selectedTab or 1) == 1 or false
end

local clearers = weak() -- clear -> the function hooked for it, the same one every OnEnable, since
-- module:Hook hooks once per function and a new one would hook again each time the module turns on

---Marks the merchant's items while a module is on: `update()` when the Merchant tab draws, and
---`clear(icon)` on each button when the Buyback tab draws on the same buttons.
---@param module table
---@param update fun()
---@param clear fun(icon: table)
function ItemButtons.HookMerchant(module, update, clear)
    module:Hook("MerchantFrame_UpdateMerchantInfo", update)
    local clearAll = clearers[clear]
    if not clearAll then
        clearAll = function()
            ItemButtons.EachMerchantItem(clear)
        end
        clearers[clear] = clearAll
    end
    module:Hook("MerchantFrame_UpdateBuybackInfo", clearAll)
end

-- Auction house -----------------------------------------------------------------------------------

-- The browse list's scroll box. Its rows are read as we see them, never Blizzard's category
-- tables: adding to those taints the auction house.
local function browseList()
    local frame = _G.AuctionHouseFrame
    local results = frame and frame.BrowseResultsFrame
    return results and results.ItemList and results.ItemList.ScrollBox
end

---Calls `fn(icon, itemID, link)` for each row the auction house's browse list shows. `itemID` is
---nil for a row without an item. `link` is the item with the row's random suffix ("of the Boar"),
---which changes its stats; a row gives no full link, so it's made from the two.
---@param fn fun(icon: table, itemID: number?, link: string?)
function ItemButtons.EachAuctionRow(fn)
    -- Nothing to mark while the window is closed: its rows hold the last search, and the list's
    -- Update hook (HookAuction) marks them when it opens.
    local frame = _G.AuctionHouseFrame
    local box = frame and frame:IsShown() and browseList()
    if not (box and box.ScrollTarget) then
        return
    end
    for _, row in ipairs({ box.ScrollTarget:GetChildren() }) do
        local itemKey = row.rowData and row.rowData.itemKey
        local cell = row.cells and row.cells[2]
        if itemKey and cell and cell.Icon then
            local id, suffix = itemKey.itemID, itemKey.itemSuffix
            local link = id and "item:" .. id
            if link and type(suffix) == "number" and suffix ~= 0 then
                -- item:ID:enchant:gem:gem:gem:gem:suffix
                link = link .. "::::::" .. suffix
            end
            fn(cell.Icon, id, link)
        end
    end
end

local auctionHooks = {} -- update -> the function waiting for the auction house to load

---Runs `update()` as the auction house's browse list redraws, through `module` (so it stops when
---the module turns off), from now or once the load-on-demand auction house has loaded. Call
---`ItemButtons.CancelAuction(update)` from OnDisable.
---@param module table
---@param update fun()
function ItemButtons.HookAuction(module, update)
    local hook = auctionHooks[update]
    if not hook then
        hook = function()
            local box = browseList()
            if box and type(box.Update) == "function" then
                module:Hook(box, "Update", update)
                update()
            end
        end
        auctionHooks[update] = hook
    end
    ns.AddOns.WhenLoaded("Blizzard_AuctionHouseUI", hook)
end

---Stops waiting for the auction house to hook `update`.
---@param update fun()
function ItemButtons.CancelAuction(update)
    local hook = auctionHooks[update]
    if hook then
        ns.AddOns.Cancel("Blizzard_AuctionHouseUI", hook)
    end
end

-- DungeonJournal --------------------------------------------------------------------------------
-- The loot lists of the DungeonJournal addon (ForeverDungeonJournal 3.0.1, read from its source
-- 2026-12-03): a row is a child of ForeverDungeonJournalFrame.lootContent with `icon`, its
-- texture, and `item`, a list that starts with the item's ID, set again each time the list is
-- drawn. The addon makes its window the first time it opens, and nothing of it says when a list
-- was drawn. So a frame of ours inside the list looks a few times a second, only while the list
-- shows, and the marks are drawn again only when the items in it changed.

local JOURNAL = "ForeverDungeonJournal"

local function journalContent()
    local frame = rawget(_G, "ForeverDungeonJournalFrame") -- another addon's: not always there
    local content = type(frame) == "table" and frame.lootContent
    if type(content) == "table" and type(content.GetChildren) == "function" then
        return content
    end
end

---Whether the DungeonJournal addon is there, whatever the Compatible Addons module says of it: for
---that module's part, which says so without the addon.
---@return boolean
function ItemButtons.JournalInstalled()
    -- Asked of the client itself: `ns.AddOns.IsLoaded` counts everything as loaded on a client
    -- that can't say, and this is "is it really there".
    local addons = _G.C_AddOns
    return addons and addons.IsAddOnLoaded and addons.IsAddOnLoaded(JOURNAL) and true or false
end

---Whether the DungeonJournal addon is there and we work with it (the Compatible Addons module's
---DungeonJournal part).
---@return boolean
function ItemButtons.HasJournal()
    return ns.OtherAddons.On("journal") and ItemButtons.JournalInstalled()
end

---Calls `fn(icon, itemID)` for each row of the DungeonJournal addon's loot list. `itemID` is nil
---for a row that isn't showing an item now.
---@param fn fun(icon: table, itemID: number?)
function ItemButtons.EachJournalRow(fn)
    local content = journalContent()
    if not content then
        return
    end
    local visible = content:IsVisible()
    for _, row in ipairs({ content:GetChildren() }) do
        local icon, item = row.icon, row.item
        if type(icon) == "table" and type(icon.GetDrawLayer) == "function" then
            local id = visible and row:IsShown() and type(item) == "table" and tonumber(item[1])
            fn(icon, id or nil)
        end
    end
end

local journalUpdates = {} -- update -> true, for each walk marking the list
local journalWatcher, journalFinder, journalSeen

local function journalLook()
    local ids = {}
    ItemButtons.EachJournalRow(function(_, id)
        ids[#ids + 1] = id or 0
    end)
    local now = concat(ids, ",")
    if now ~= journalSeen then
        journalSeen = now
        for update in pairs(journalUpdates) do
            update()
        end
    end
end

-- Our frame in the list, once the addon has made its window. Returns whether it has.
local function journalAttach()
    local content = journalContent()
    if not content then
        return false
    end
    if not journalWatcher then
        journalWatcher = _G.CreateFrame("Frame", nil, content)
        journalWatcher:SetScript("OnUpdate", ns.Frames.Throttled(0.25, journalLook))
    end
    journalWatcher:Show()
    return true
end

---Runs `update()` as the DungeonJournal addon's loot list shows other items, until
---`ItemButtons.CancelJournal(update)`. Nothing without the addon.
---@param update fun()
function ItemButtons.HookJournal(update)
    -- Whether or not its part is on now: a hook isn't made again when it's turned on later, and
    -- the walk asks before it marks anything.
    if not (ItemButtons.JournalInstalled() and _G.C_Timer) then
        return
    end
    journalUpdates[update] = true
    if not journalAttach() and not journalFinder then
        -- Its window isn't made yet: look for it once a second until it is.
        journalFinder = _G.C_Timer.NewTicker(1, function(ticker)
            if journalAttach() or not next(journalUpdates) then
                ticker:Cancel()
                journalFinder = nil
            end
        end)
    end
end

---Stops running `update` for the DungeonJournal addon's loot list.
---@param update fun()
function ItemButtons.CancelJournal(update)
    journalUpdates[update] = nil
    if not next(journalUpdates) and journalWatcher then
        journalWatcher:Hide()
        journalSeen = nil
    end
end

-- Polestar ----------------------------------------------------------------------------------------
-- The item tiles of the Polestar addon's window (Polestar 0.4.4.2, read from its source
-- 2026-12-05, github.com/fitzforge/polestar): a guide's rewards in its details pane, a dungeon's
-- quest rewards, a boss's drops, and an attunement's item, and the icon of the item Lookup has
-- picked. Its namespace is the global `Polestar`, and each tile is a button with `Icon`, its
-- texture, and the item's ID on a field of the tile, set again each time it's painted. None of
-- that is promised (its docs: everything outside Polestar.API "may change in any release"), so
-- every step is checked and a field that moved means no tiles, never an error. As with the
-- DungeonJournal addon, its window is made the first time it opens and nothing says when a tile
-- was painted, so a frame of ours in its window looks a few times a second while it shows.

local POLESTAR = "Polestar"

local function field(from, key)
    local value = type(from) == "table" and from[key]
    return type(value) == "table" and value or nil
end

-- Its window (the global frame PolestarPicker), once it has made it.
local function polestarWindow()
    local frame = rawget(_G, "PolestarPicker") -- another addon's: not always there
    if type(frame) == "table" and type(frame.IsVisible) == "function" then
        return frame
    end
end

---Whether the Polestar addon is there, whatever the Compatible Addons module says of it: for that
---module's part, which says so without the addon.
---@return boolean
function ItemButtons.PolestarInstalled()
    local addons = _G.C_AddOns
    return addons and addons.IsAddOnLoaded and addons.IsAddOnLoaded(POLESTAR) and true or false
end

---Whether the Polestar addon is there and we work with it (the Compatible Addons module's Polestar
---part).
---@return boolean
function ItemButtons.HasPolestar()
    return ns.OtherAddons.On("polestar") and ItemButtons.PolestarInstalled()
end

---Calls `fn(icon, itemID)` for each item tile of the Polestar addon's window. `itemID` is nil
---for a tile that isn't showing an item now (hidden, or showing a spell or a line of text).
---@param fn fun(icon: table, itemID: number?)
function ItemButtons.EachPolestarRow(fn)
    local ui = field(rawget(_G, POLESTAR), "UI")
    if not ui then
        return
    end
    local done = {} -- a list of tiles can be reached two ways (a boss's drops)
    local function tile(frame, icon, id)
        if type(icon) == "table" and type(icon.GetDrawLayer) == "function" and not done[icon]
            and type(frame.IsVisible) == "function" then
            done[icon] = true
            id = frame:IsVisible() and type(id) == "number" and id or nil
            fn(icon, id)
        end
    end
    local function tiles(list, read)
        if type(list) ~= "table" then
            return
        end
        for _, each in ipairs(list) do
            if type(each) == "table" then
                tile(each, each.Icon, read(each))
            end
        end
    end
    local function byID(each)
        return each.psID
    end
    -- A guide's rewards: a tile's entry has `item`, or a spell or text.
    tiles(field(field(field(ui, "Picker"), "details"), "Rewards"), function(each)
        return type(each.psReward) == "table" and each.psReward.item
    end)
    -- Dungeons: each quest block's rewards, the open boss's drops, each attunement's item.
    local dungeons = field(ui, "DungeonsSection")
    for _, block in ipairs(field(dungeons, "blocks") or {}) do
        tiles(field(block, "Tiles"), byID)
    end
    tiles(field(dungeons, "bossLootTiles"), byID)
    for _, head in ipairs(field(dungeons, "atts") or {}) do
        tiles(field(head, "Tiles"), byID)
    end
    -- Lookup: the picked result's icon, an item's only while its well says so.
    local details = field(field(ui, "Lookup"), "details")
    local well = field(details, "Well")
    if well then
        tile(well, details.Icon, well.psItem)
    end
end

local polestarUpdates = {} -- update -> true, for each walk marking the tiles
local polestarWatcher, polestarFinder, polestarSeen

local function polestarLook()
    local ids = {}
    ItemButtons.EachPolestarRow(function(_, id)
        ids[#ids + 1] = id or 0
    end)
    local now = concat(ids, ",")
    if now ~= polestarSeen then
        polestarSeen = now
        for update in pairs(polestarUpdates) do
            update()
        end
    end
end

-- Our frame in its window, once the addon has made it. Returns whether it has.
local function polestarAttach()
    local window = polestarWindow()
    if not window then
        return false
    end
    if not polestarWatcher then
        polestarWatcher = _G.CreateFrame("Frame", nil, window)
        polestarWatcher:SetScript("OnUpdate", ns.Frames.Throttled(0.25, polestarLook))
    end
    polestarWatcher:Show()
    return true
end

---Runs `update()` as the Polestar addon's window shows other items, until
---`ItemButtons.CancelPolestar(update)`. Nothing without the addon.
---@param update fun()
function ItemButtons.HookPolestar(update)
    if not (ItemButtons.PolestarInstalled() and _G.C_Timer) then -- as HookJournal
        return
    end
    polestarUpdates[update] = true
    if not polestarAttach() and not polestarFinder then
        -- Its window isn't made yet: look for it once a second until it is.
        polestarFinder = _G.C_Timer.NewTicker(1, function(ticker)
            if polestarAttach() or not next(polestarUpdates) then
                ticker:Cancel()
                polestarFinder = nil
            end
        end)
    end
end

---Stops running `update` for the Polestar addon's window.
---@param update fun()
function ItemButtons.CancelPolestar(update)
    polestarUpdates[update] = nil
    if not next(polestarUpdates) and polestarWatcher then
        polestarWatcher:Hide()
        polestarSeen = nil
    end
end

-- Bank Snapshot ---------------------------------------------------------------------------------
-- Bags' Bank Snapshot window shows a bank as last seen on item buttons of our own, not Blizzard's.
-- It hands its slots here each time it draws them (`SnapshotDrawn`), and every walk marks them as
-- it marks the bank, by the bank's Show On checkbox: the window never knows which modules mark
-- items, and they never know the window.

local snapshotSlots -- each(fn), walking the window's slots, once it has drawn them
local snapshotUpdates = {} -- update -> the module whose walk it is

---For the Bank Snapshot window, each time it draws its slots: `each(fn)` calls
---`fn(icon, item)` for each slot it shows, with `item` the slot as kept (`Characters.BankSlots`'s
---`{ id, count, link?, ... }`, nil for an empty one), and nothing while the window is hidden. Every
---walk marking the bank marks them now, and again as it refreshes.
---@param each fun(fn: fun(icon: table, item: table?))
function ItemButtons.SnapshotDrawn(each)
    snapshotSlots = each
    for update, module in pairs(snapshotUpdates) do
        if module.enabled then
            ns.Call(update)
        end
    end
end

---Calls `fn(icon, item)` for each slot the Bank Snapshot window shows (`SnapshotDrawn`).
---@param fn fun(icon: table, item: table?)
function ItemButtons.EachSnapshotSlot(fn)
    if snapshotSlots then
        snapshotSlots(fn)
    end
end

---Runs `update()` as the Bank Snapshot window draws its slots, while `module` is on, until
---`ItemButtons.CancelSnapshot(update)`.
---@param module table
---@param update fun()
function ItemButtons.HookSnapshot(module, update)
    snapshotUpdates[update] = module
end

---Stops running `update` for the Bank Snapshot window.
---@param update fun()
function ItemButtons.CancelSnapshot(update)
    snapshotUpdates[update] = nil
end

-- Loot ------------------------------------------------------------------------------------------

-- A loot window row's icon, its loot slot, and the item's link.
local function lootSlot(frame, elementData, fn)
    local item = frame.Item
    local icon = item and (item.icon or item.Icon)
    local slot = elementData and elementData.slotIndex
    if type(slot) ~= "number" then
        fn(icon, nil, nil)
        return
    end
    fn(icon, slot, _G.GetLootSlotLink and _G.GetLootSlotLink(slot))
end

local lootHooked = {} -- fn -> true once its callback is on the loot window
local lootHooks = {} -- fn -> the function that puts its callback on the loot window

---Calls `fn(icon, slot, link)` for each row of the loot window as it shows, while `module` is on.
---Call it from OnEnable: it tries now and again on each LOOT_OPENED while the module is on, since
---the loot window may not be made yet. Once per `fn`: the callback can't come off. Probe: the
---scroll box and the callback are Mainline's, and this is unverified on Forever.
---@param module table
---@param fn fun(icon: table?, slot: number?, link: string?)
function ItemButtons.HookLoot(module, fn)
    local hook = lootHooks[fn]
    if not hook then
        hook = function()
            local box = _G.LootFrame and _G.LootFrame.ScrollBox
            if lootHooked[fn] or not (box and _G.ScrollUtil and _G.ScrollUtil.AddAcquiredFrameCallback) then
                return
            end
            lootHooked[fn] = true
            _G.ScrollUtil.AddAcquiredFrameCallback(box, function(_, frame, elementData)
                if module.enabled then
                    lootSlot(frame, elementData, fn)
                end
            end, module, false)
            -- Not iterateExisting: it calls back without the owner argument, so rows showing now
            -- are marked here instead.
            if module.enabled then
                ItemButtons.EachLootSlot(fn)
            end
        end
        lootHooks[fn] = hook
    end
    hook()
    module:On("LOOT_OPENED", hook)
end

---Calls `fn(icon, slot, link)` for each row of the loot window while it's open.
---@param fn fun(icon: table?, slot: number?, link: string?)
function ItemButtons.EachLootSlot(fn)
    local loot = _G.LootFrame
    local box = loot and loot.ScrollBox
    if loot and loot:IsShown() and box and box.ForEachFrame then
        box:ForEachFrame(function(frame, elementData)
            lootSlot(frame, elementData, fn)
        end)
    end
end

-- Loot rolls: GroupLootFrame1..4 (Mainline's, which Forever loads), each showing its rollID's item
-- on IconFrame.Icon.
local ROLL_FRAMES = _G.NUM_GROUP_LOOT_FRAMES or 4

local function roll(frame, fn)
    local icon = frame.IconFrame and frame.IconFrame.Icon
    local rollID = frame.rollID
    fn(icon, rollID and _G.GetLootRollItemLink and _G.GetLootRollItemLink(rollID))
end

-- With the controller interface on, rolls show in a list of their own instead
-- (GamepadGroupLootRollFrame): a scroll box of cards from the same base template, each with its
-- rollID, IconFrame, Timer, and Need, Greed, and Pass buttons, filled again by DoFullRefresh each
-- time a roll comes or goes (Blizzard_UIPanels_Game/Mainline/GroupLootFrame.lua and .xml, build
-- 70938; read, not seen in game).

local padRefreshHooks = weak() -- fn -> its hook on the list's DoFullRefresh

---Calls `fn(card)` for each roll the controller interface's roll list shows.
---@param fn fun(card: table)
function ItemButtons.EachPadRoll(fn)
    local list = _G.GamepadGroupLootRollFrame
    local box = list and list:IsShown() and list.ScrollBox
    if box and box.ForEachFrame then
        box:ForEachFrame(function(card)
            fn(card)
        end)
    end
end

---Calls `fn()` a frame after the controller interface's roll list fills its cards again, through
---`module` (so it stops when the module turns off). A frame later, since the scroll box may not
---have laid its cards out yet.
---@param module table
---@param fn fun()
function ItemButtons.HookPadRolls(module, fn)
    local list = _G.GamepadGroupLootRollFrame
    if not (list and list.DoFullRefresh) then
        return
    end
    -- One hook per `fn`, however often its module turns on: module:Hook hooks once per function.
    local hook = padRefreshHooks[fn]
    if not hook then
        hook = function()
            C_Timer.After(0, function()
                if module.enabled then
                    fn()
                end
            end)
        end
        padRefreshHooks[fn] = hook
    end
    module:Hook(list, "DoFullRefresh", hook)
end

local rollHooks = weak() -- fn -> its OnShow handler
local padHooks = weak() -- fn -> what marks the controller's roll list with it
local rollOwners = {} -- fn -> the module that hooked it, for example rolls (MarkExampleRoll)

---Calls `fn(icon, link)` for a loot roll as its frame shows, before the player picks Need,
---through `module` (so it stops when the module turns off).
---@param module table
---@param fn fun(icon: table?, link: string?)
function ItemButtons.HookRolls(module, fn)
    local onShow = rollHooks[fn]
    if not onShow then
        onShow = function(frame)
            roll(frame, fn)
        end
        rollHooks[fn] = onShow
    end
    rollOwners[fn] = module
    for i = 1, ROLL_FRAMES do
        module:HookScript(_G["GroupLootFrame" .. i], "OnShow", onShow)
    end
    local onPad = padHooks[fn]
    if not onPad then
        onPad = function()
            ItemButtons.EachPadRoll(onShow)
        end
        padHooks[fn] = onPad
    end
    ItemButtons.HookPadRolls(module, onPad)
end

---Marks an example loot roll of our own (Loot Rolls' Edit Mode preview) as every module marking
---loot rolls marks a real one, while each of those is on, so the preview shows what a roll will.
---@param icon table the example's item icon texture
---@param link string? its item
function ItemButtons.MarkExampleRoll(icon, link)
    for fn, module in pairs(rollOwners) do
        if module.enabled then
            ns.Call(fn, icon, link)
        end
    end
end

---Calls `fn(icon, link)` for each loot roll that shows.
---@param fn fun(icon: table?, link: string?)
function ItemButtons.EachRoll(fn)
    for i = 1, ROLL_FRAMES do
        local frame = _G["GroupLootFrame" .. i]
        if frame and frame:IsShown() then
            roll(frame, fn)
        end
    end
    ItemButtons.EachPadRoll(function(card)
        roll(card, fn)
    end)
end

-- Quest rewards ---------------------------------------------------------------------------------
-- The reward buttons are Blizzard's (QuestInfo_Display fills them, both for a quest giver and the
-- quest log). Probe: those names are Mainline's, unverified on Forever.

---A quest reward button's icon region, where a mark on it goes (the button itself without one).
---@param button table
---@return table
function ItemButtons.RewardIcon(button)
    return button.Icon or button.icon or button
end

---Calls `fn(button, index, link, questLog)` for each item choice a quest's rewards frame shows:
---its choice index, its item link (nil while the game doesn't have it), and whether it's the
---quest log's rather than a quest giver's. Hides `overlays`' texture on every reward button
---first, when given, so a module clears its marks in the same walk.
---@param rewardsFrame table? such as QuestInfoFrame.rewardsFrame
---@param fn fun(button: table, index: number, link: string?, questLog: boolean?)
---@param overlays? table a set from `ItemButtons.Overlays`
---@return boolean walked false when there's no rewards frame with buttons to walk
function ItemButtons.EachRewardChoice(rewardsFrame, fn, overlays)
    local info = _G.QuestInfoFrame
    local buttons = rewardsFrame and rewardsFrame.RewardButtons
    if not (info and type(buttons) == "table") then
        return false
    end
    local questLog = info.questLog
    for _, button in ipairs(buttons) do
        if overlays then
            overlays:Set(button, false)
        end
        -- Currency choices aren't items; objectType is Mainline's, so missing means item.
        local object = button.objectType
        if button:IsShown() and button.type == "choice" and (object == nil or object == "item") then
            local index = button:GetID()
            local link
            if questLog then
                link = _G.GetQuestLogItemLink and _G.GetQuestLogItemLink("choice", index)
            else
                link = _G.GetQuestItemLink and _G.GetQuestItemLink("choice", index)
            end
            fn(button, index, link, questLog)
        end
    end
    return true
end

-- Overlays --------------------------------------------------------------------------------------

local Overlays = {}
Overlays.__index = Overlays

---Shows the texture over `key` (an icon or a button), made the first time it's needed, or hides
---it. Returns it while it shows.
---@param key table?
---@param on any
---@return table? texture
function Overlays:Set(key, on)
    if not key then
        return nil
    end
    local texture = self.made[key]
    if not on then
        if texture then
            texture:Hide()
        end
        return nil
    end
    if not texture then
        texture = self.make(key)
        self.made[key] = texture
    end
    texture:Show()
    return texture
end

---Hides every texture made, for OnDisable.
function Overlays:HideAll()
    for _, texture in pairs(self.made) do
        texture:Hide()
    end
end

---A set of our own textures, one per icon (or button), each made by `make(key)` the first time
---it's shown: `set:Set(key, on)` shows or hides it, `set:HideAll()` hides them all. Kept in a weak
---table, never on Blizzard's frames.
---@param make fun(key: table): table
---@return table set
function ItemButtons.Overlays(make)
    return setmetatable({ make = make, made = weak() }, Overlays)
end

---Gives `texture`, laid over `icon`, the masks the icon has, so it takes the icon's shape: the
---rounded IconMask of an action button (Blizzard_ActionBar's Mainline ActionButtonTemplate), the
---near-square `common-iconmask` of a bag item button. Only a mask on the texture's own frame, which
---is where the icon's are, as a texture is masked only by a mask of its own frame. The mask stays
---Blizzard's: adding it to our texture writes nothing on it. Call it as the texture is made; masks
---put on the icon later aren't followed. A mask only takes away alpha, so it shapes a "BLEND"
---texture and never a "MOD" one, which multiplies by its color whatever its alpha.
---@param texture table our Texture, on the icon's frame
---@param icon table the icon Texture
---@return number masks how many masks the texture has now
function ItemButtons.MatchShape(texture, icon)
    if not (icon.GetNumMaskTextures and icon.GetMaskTexture and texture.AddMaskTexture) then
        return 0
    end
    local parent = texture:GetParent()
    local added = 0
    for i = 1, icon:GetNumMaskTextures() do
        local mask = icon:GetMaskTexture(i)
        if mask and mask:GetParent() == parent then
            texture:AddMaskTexture(mask)
            added = added + 1
        end
    end
    if texture.GetNumMaskTextures then
        return texture:GetNumMaskTextures()
    end
    return added
end

---A new texture just above an icon, in the icon's shape (`MatchShape`), that multiplies it by a
---color (MOD blend), so it looks like a vertex color without touching the icon's own, which
---Blizzard sets itself. With `blend` "BLEND", `color` is { r, g, b, a } laid over the icon instead.
---It's on the icon's own frame and layer, so the button's border, cooldown, and text stay above
---it. The caller keeps it. A MOD tint fills the icon's whole square, masks or not (`MatchShape`),
---so it's for a square icon: a bag item's, whose frame covers its slightly rounded corners. A
---rounded icon takes a "BLEND" tint (`ActionButtons.Tints`).
---@param icon table a Texture
---@param color number[] { r, g, b } or, with "BLEND", { r, g, b, a }
---@param blend? string "MOD" (the default) or "BLEND"
---@return table texture
---@return number masks how many of the icon's masks it took
function ItemButtons.Tint(icon, color, blend)
    local layer, sublevel = icon:GetDrawLayer()
    sublevel = sublevel or 0
    local tint = icon:GetParent():CreateTexture(nil, layer, nil, sublevel < 7 and sublevel + 1 or 7)
    tint:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    tint:SetBlendMode(blend or "MOD")
    tint:SetAllPoints(icon)
    return tint, ItemButtons.MatchShape(tint, icon)
end

-- Every place at once ----------------------------------------------------------------------------

local PLACES = { "bags", "bank", "snapshot", "merchant", "auction", "loot", "journal", "polestar" }
-- Another addon's window: on by its part in the Compatible Addons module and the mark's checkbox
-- there (Lib/OtherAddons.lua), never by a Show On checkbox of the mark's own.
local ADDON_PLACES = { journal = true, polestar = true }
-- A place with no Show On checkbox of its own, on by another's: the Bank Snapshot window is the
-- bank as last seen, so it's marked while the bank is.
local SHOWS_AS = { snapshot = "bank" }

---One walk over every place a module marks items in, so each module writes only what its mark
---is. `mark(icon, link, place, a, b)` is called for each item button as its window draws: `link`
---is the item's link, or false or nil for an empty slot or a place that is off (take the mark
---off), and `place` is bags (`a`, `b` the bag and slot), bank (the tab and slot), snapshot (the
---Bank Snapshot window's slots, a bank as last seen, on while the bank's checkbox is: `a` the slot
---as kept, `Characters.BankSlots`'s item, with `bound` when it was bound then), merchant (`a` the
---merchant's item index; false too when the Buyback tab draws on the same buttons), auction (the
---link with the row's random suffix, `a` the item ID), or loot (`a` the loot slot, nil for a loot
---roll), or journal (the DungeonJournal addon's loot lists: the plain item, `a` its ID), or
---polestar (the Polestar addon's item tiles, the same). Those two are on by the Compatible
---Addons module (`ns.OtherAddons.Shows(place, opts.prefix)`). Another place is on while `module.db[place]` is, the key its Show On checkbox has
---(`PlaceOption`, with `opts.prefix` when the checkboxes have one), unless `opts.shows(place)`
---answers. With `opts.addonBags`, a bag addon's bags
---and bank are marked only while it answers true, for a mark the bag addon may draw itself (an
---item's level). Make it once, as the file loads.
---
---`walk:Hook()` from OnEnable hooks each window; `walk:Refresh()` marks what's open, then and
---after the answers or the options changed; `walk:Stop()` from OnDisable stops waiting for the
---auction house. Taking the marks off then is the module's (`Overlays:HideAll`).
---@param module table
---@param mark fun(icon: table?, link: string|false|nil, place: string, a?: any, b?: any)
---@param opts? { places: string[]?, shows: (fun(place: string): any)?, addonBags: (fun(): any)?, prefix: string? } `places` for fewer than all of them (a list without "snapshot" leaves the Bank Snapshot window unmarked)
---@return table walk
function ItemButtons.Walk(module, mark, opts)
    local has, keys = {}, {}
    for _, place in ipairs(opts and opts.places or PLACES) do
        has[place] = true
        keys[place] = ItemButtons.Key(opts and opts.prefix, place)
    end
    local own = opts and opts.shows or function(place)
        return module.db[keys[place]]
    end
    local prefix = opts and opts.prefix
    local function shows(place)
        if ADDON_PLACES[place] then
            return ns.OtherAddons.Shows(place, prefix)
        end
        return own(SHOWS_AS[place] or place)
    end

    local function updateBag(frame)
        local on, linkOf = shows("bags"), _G.C_Container.GetContainerItemLink
        ItemButtons.EachBagButton(frame, function(_, icon, bag, slot)
            mark(icon, on and linkOf(bag, slot), "bags", bag, slot)
        end)
    end
    local function updateBank()
        local on, linkOf = shows("bank"), _G.C_Container.GetContainerItemLink
        ItemButtons.EachBankButton(function(icon, tab, slot)
            mark(icon, on and tab and linkOf(tab, slot), "bank", tab, slot)
        end)
    end
    -- A bag addon's buttons (Lib/BagAddons.lua): its bags as bags, its bank as the bank, each
    -- with its bag and slot. Marked again each time it lays them out, since its buttons can show
    -- another slot then.
    local function updateAddonBags()
        local bags, bank, linkOf = shows("bags"), shows("bank"), _G.C_Container.GetContainerItemLink
        -- Left to the bag addon: off there as an unchecked place is, so a mark made before goes.
        if opts and opts.addonBags and not opts.addonBags() then
            bags, bank = false, false
        end
        -- The Compatible Addons module's Bag Addons part is off: the same, so the marks come off.
        if not ns.OtherAddons.On("bagAddons") then
            bags, bank = false, false
        end
        ItemButtons.EachAddonBagButton(function(_, icon, bag, slot, inBank)
            local place = inBank and "bank" or "bags"
            if has[place] then
                local on = inBank and bank or bags
                mark(icon, on and linkOf(bag, slot), place, bag, slot)
            end
        end)
    end
    -- The Bank Snapshot window's slots, with the item as kept: a link when the bank gave one, so
    -- a random suffix's stats count, else the plain item.
    local function updateSnapshot()
        local on = shows("snapshot")
        ItemButtons.EachSnapshotSlot(function(icon, item)
            mark(icon, on and item and (item.link or "item:" .. item.id), "snapshot", item)
        end)
    end
    local function updateMerchant()
        local on = shows("merchant")
        ItemButtons.EachMerchantItem(function(icon, index)
            mark(icon, on and _G.GetMerchantItemLink(index), "merchant", index)
        end)
    end
    local function clearMerchant(icon)
        mark(icon, false, "merchant")
    end
    local function updateAuction()
        local on = shows("auction")
        ItemButtons.EachAuctionRow(function(icon, itemID, link)
            mark(icon, on and link, "auction", itemID)
        end)
    end
    local function markLoot(icon, slot, link)
        mark(icon, shows("loot") and link, "loot", slot)
    end
    local function markRoll(icon, link)
        mark(icon, shows("loot") and link, "loot")
    end
    local function updateJournal()
        local on = shows("journal")
        ItemButtons.EachJournalRow(function(icon, itemID)
            mark(icon, on and itemID and "item:" .. itemID, "journal", itemID)
        end)
    end
    local function updatePolestar()
        local on = shows("polestar")
        ItemButtons.EachPolestarRow(function(icon, itemID)
            mark(icon, on and itemID and "item:" .. itemID, "polestar", itemID)
        end)
    end

    local walk = {}

    -- The player turned an addon's part on or off, or a mark's checkbox under it: mark again.
    ns.OtherAddons.OnChanged(function()
        if module.enabled then
            walk:Refresh()
        end
    end)

    function walk:Hook()
        if has.merchant then
            ItemButtons.HookMerchant(module, updateMerchant, clearMerchant)
        end
        if has.bags then
            ItemButtons.HookBags(module, updateBag)
        end
        if has.bank then
            ItemButtons.HookBank(module, updateBank)
        end
        if has.bags or has.bank then
            ItemButtons.HookAddonBags(module, updateAddonBags)
        end
        if has.snapshot then
            ItemButtons.HookSnapshot(module, updateSnapshot)
        end
        if has.loot then
            ItemButtons.HookLoot(module, markLoot)
            ItemButtons.HookRolls(module, markRoll)
        end
        if has.auction then
            ItemButtons.HookAuction(module, updateAuction)
        end
        if has.journal then
            ItemButtons.HookJournal(updateJournal)
        end
        if has.polestar then
            ItemButtons.HookPolestar(updatePolestar)
        end
    end

    function walk:Refresh()
        if has.bags then
            ItemButtons.EachOpenBag(updateBag)
        end
        local bank = _G.BankFrame
        if has.bank and bank and bank:IsShown() then
            updateBank()
        end
        if has.bags or has.bank then
            updateAddonBags() -- nothing without a bag addon
        end
        if has.snapshot then
            updateSnapshot() -- nothing while the window is hidden
        end
        if has.merchant and ItemButtons.MerchantShown() then
            updateMerchant()
        end
        if has.auction then
            updateAuction()
        end
        if has.loot then
            ItemButtons.EachLootSlot(markLoot)
            ItemButtons.EachRoll(markRoll)
        end
        if has.journal then
            updateJournal()
        end
        if has.polestar then
            updatePolestar()
        end
    end

    function walk:Stop()
        ItemButtons.CancelAuction(updateAuction)
        ItemButtons.CancelJournal(updateJournal)
        ItemButtons.CancelPolestar(updatePolestar)
        ItemButtons.CancelSnapshot(updateSnapshot)
    end

    ---The module's `preview` on the bag stage (Lib/Previews.lua): each sample item marked by
    ---`mark` as a real one is, with the place "preview", whatever the Show On checkboxes say,
    ---and the sample itself as `a`. What the module would ask the character it reads off the
    ---sample instead (`known`, `upgrade`, `unusable`, `appearance`, `disenchant`).
    ---@return table preview
    function walk:Preview()
        return {
            stage = "bag",
            paint = function(stage, on)
                for _, sample in ipairs(stage.items) do
                    mark(sample.icon, on and sample.link, "preview", sample)
                end
            end,
        }
    end

    return walk
end

-- Whether the client has an item's data yet, asking for it when not, so GET_ITEM_INFO_RECEIVED
-- follows. An item the player hasn't seen this session (the bank's, before it first opens) isn't
-- loaded, and its tooltip then is "Retrieving item information" or the name alone: no line says
-- what it needs, which would read as "nothing red", and a module that keeps answers would keep
-- that one until a /reload. True when the client can't say (IsItemDataCachedByID is Mainline's).
local function itemLoaded(link)
    local C_Item = _G.C_Item
    if not (C_Item and C_Item.IsItemDataCachedByID and C_Item.GetItemInfoInstant) then
        return true
    end
    local itemID = C_Item.GetItemInfoInstant(link)
    if not itemID or C_Item.IsItemDataCachedByID(itemID) then
        return true
    end
    if C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return false
end

---An item's tooltip lines, or nil while the game has no tooltip for it yet (its data isn't
---loaded, or the tooltip is still "Retrieving item information"), so that isn't taken for an
---answer. GET_ITEM_INFO_RECEIVED fires for the item once its data is in.
---@param link string
---@return table[]?
function ItemButtons.TooltipLines(link)
    if not itemLoaded(link) then
        return nil
    end
    local data = C_TooltipInfo and C_TooltipInfo.GetHyperlink(link)
    local lines = data and ns.IsReadable(data) and data.lines
    if type(lines) ~= "table" or #lines == 0 then
        return nil
    end
    local first = lines[1]
    local text = ns.IsReadable(first) and first.leftText
    local retrieving = _G.RETRIEVING_ITEM_INFO
    if retrieving and ns.IsText(text) and text == retrieving then
        return nil
    end
    return lines
end

-- Blizzard's red (1, 0.125, 0.125), with room for rounding: a tooltip line for something the
-- character lacks (a class, armor skill, level, or profession).
local function isRed(color)
    if not (color and ns.IsReadable(color)) then
        return false
    end
    local r, g, b = color.r, color.g, color.b
    if not (ns.IsNumber(r) and type(g) == "number" and type(b) == "number") then
        return false
    end
    local red = _G.RED_FONT_COLOR
    local rr, rg, rb = red and red.r or 1, red and red.g or 0.125, red and red.b or 0.125
    return r > rr - 0.05 and g < rg + 0.05 and b < rb + 0.05
end

---Whether a tooltip line (from `TooltipLines`) is in Blizzard's red, on its left or right text.
---@param line table
---@return boolean
function ItemButtons.IsRedLine(line)
    if not ns.IsReadable(line) then
        return false
    end
    return isRed(line.leftColor) or (line.rightText ~= nil and isRed(line.rightColor))
end
