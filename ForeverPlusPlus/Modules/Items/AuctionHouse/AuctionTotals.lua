-- Auction House's Auction Totals (a module of its own, AuctionTotals, up to 1.10.0): on the auction
-- house's Auctions page, left of Cancel Auction, what the auctions still up are listed for in all,
-- and the money on its way from the ones that sold. The list, its rows, and the button stay
-- Blizzard's; ours is one line of text on a frame of our own.
local _, ns = ...

local L = ns.L

local C_AuctionHouse, Enum, CreateFrame, format = C_AuctionHouse, Enum, CreateFrame, format

local ADDON = "Blizzard_AuctionHouseUI"
local GAP = 12 -- between our text and the button

local module = ns.modules.AuctionHouse:NewPart({
    key = "auctionTotals", name = L.AUCTIONTOTALS_TITLE, description = L.AUCTIONTOTALS_DESC,
    section = L.AUCTIONTOTALS_TITLE,
}, {
    totalsOutline = "global", -- our line: ns.Fonts.GLOBAL, Text Style's, else the game font's own
    totalsSmooth = "global", -- Slug text on top of the outline: ns.Fonts.GLOBAL, "on", or "off"
})
module.added = "1.9.0"

module:AddOptions(ns.Options({
    ns.Fonts.TextOptions("totals", { added = "2.0.0" }),
}))

-- Probe: the owned auctions list is Mainline's auction house, which Forever has.
function module:IsAvailable()
    return C_AuctionHouse and C_AuctionHouse.GetNumOwnedAuctions and C_AuctionHouse.GetOwnedAuctionInfo
        and true or false
end

local holder, label

---What the auctions still up ask for in all, and what the sold ones are paying, in copper. An
---auction with no buyout counts its bid. A row that's still up holds the price of one of its
---items, so it's multiplied by how many; a sold row already holds the whole amount on its way
---(Blizzard_AuctionHouseTableBuilder.lua shows each the same way).
---@return number listed
---@return number sold
local function totals()
    local soldStatus = Enum.AuctionStatus and Enum.AuctionStatus.Sold
    local listed, sold = 0, 0
    for index = 1, C_AuctionHouse.GetNumOwnedAuctions() do
        local info = C_AuctionHouse.GetOwnedAuctionInfo(index)
        if info then
            local price = info.buyoutAmount or info.bidAmount or 0
            if soldStatus and info.status == soldStatus then
                sold = sold + price
            else
                listed = listed + price * (info.quantity or 1)
            end
        end
    end
    return listed, sold
end

-- Our line for these sums, in the module's font, marked as only part of them while `partial`.
local function draw(fontString, listed, sold, partial)
    ns.Fonts.Apply(fontString, nil, nil, module.db.totalsOutline, module.db.totalsSmooth)
    local white = HIGHLIGHT_FONT_COLOR
    local text = format(L.AUCTIONTOTALS_FORMAT,
        white:WrapTextInColorCode(ns.Money(listed)), white:WrapTextInColorCode(ns.Money(sold)))
    if partial then
        text = format(L.AUCTIONTOTALS_PARTIAL, text)
    end
    fontString:SetText(text)
end

local function refresh()
    if not label then
        return
    end
    local listed, sold = totals()
    -- The game hands the list over a part at a time when it's long; until it has it all, the
    -- sums are of what's here so far.
    local full = C_AuctionHouse.HasFullOwnedAuctionResults
    draw(label, listed, sold, full and not full() and true or false)
end

-- Its preview, on Settings' frame stage (Lib/Previews.lua): the line beside a Cancel Auction
-- button of its own that cancels nothing, greyed out as Blizzard's is with no auction picked, for
-- made-up sums: 12 gold 50 silver still up, and 3 gold 20 silver sold.
local SAMPLE_LISTED, SAMPLE_SOLD = 125000, 32000
local SAMPLE_BUTTON = 140
module.preview = {
    stage = "frame",
    build = function(parent)
        local frame = CreateFrame("Frame", nil, parent)
        frame:SetSize(SAMPLE_BUTTON, 22)
        local cancel = ns.Frames.Button(frame, _G.CANCEL_AUCTION, SAMPLE_BUTTON)
        cancel:SetPoint("RIGHT")
        cancel:Disable()
        local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("RIGHT", cancel, "LEFT", -GAP, 0)
        frame.text = text
        return frame
    end,
    paint = function(stage)
        local frame = stage.sample
        draw(frame.text, SAMPLE_LISTED, SAMPLE_SOLD, false)
        frame:SetWidth(frame.text:GetStringWidth() + GAP + SAMPLE_BUTTON)
    end,
}

-- A child of Cancel Auction, so it shows on the Auctions tab and hides on Bids as the button does.
local function build()
    local frame = _G.AuctionHouseFrame
    local auctions = frame and frame.AuctionsFrame
    local button = auctions and auctions.CancelAuctionButton
    if holder or not button then
        return
    end
    holder = CreateFrame("Frame", nil, button)
    holder:SetSize(1, 1)
    holder:SetPoint("RIGHT", button, "LEFT", -GAP, 0)
    label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("RIGHT")
end

local function onLoaded()
    build()
    if holder then
        holder:Show()
        refresh()
    end
end

ns.Fonts.Follow(module, refresh)

function module:OnOptionChanged()
    refresh()
end

function module:OnEnable()
    self:On("OWNED_AUCTIONS_UPDATED", refresh)
    ns.AddOns.WhenLoaded(ADDON, onLoaded)
end

function module:OnDisable()
    ns.AddOns.Cancel(ADDON, onLoaded)
    if holder then
        holder:Hide()
    end
end
