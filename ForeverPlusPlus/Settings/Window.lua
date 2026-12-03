-- The Forever++ window: the Settings page (Page.lua) in a window of our own, bigger than Blizzard's
-- panel gives it, opened by /fpp and the Minimap Button. Blizzard's panel keeps the same page, so
-- its search and the game menu's AddOns list still reach us, and both are drawn from the same
-- data. Where the window was left is kept for the account (`ns.db.settingsWindow`).
--
-- Nothing is made until the window is first opened. Profiles, the Changelog, and About stay
-- Blizzard's pages: the buttons over the page, under the window's title, open them there.
local _, ns = ...

local type = type
local CreateFrame = CreateFrame
local L = ns.L
local S = ns.SettingsUI
local Kit = ns.SettingsKit

local NAME = "ForeverPlusPlusSettings" -- a global name, so Escape closes it
local WIDTH, HEIGHT = 1060, 700
local TOP, BOTTOM, SIDE = 62, 10, 8 -- the window's art around the page: its title, portrait, and button strip
local BUTTONS_TOP = 30 -- the buttons, in the strip between the title and the page
local window, page

-- Where the window was left.
local function saved()
    if type(ns.db.settingsWindow) ~= "table" then
        ns.db.settingsWindow = {}
    end
    return ns.db.settingsWindow
end

---Whether the window is on screen.
---@return boolean
function S.windowShown()
    return window ~= nil and window:IsShown() and true or false
end

---Hides the window, if it's there.
function S.hideWindow()
    if window then
        window:Hide()
    end
end

---Shows the window, made the first time, and returns its page (S.NewPage's).
---@return table page
function S.showWindow()
    if not window then
        window = ns.Frames.PortraitWindow(NAME, L.CHANGELOG_SETTINGS, {
            width = WIDTH,
            height = HEIGHT,
            strata = "HIGH", -- as Blizzard's panel is: under the popups and menus the page opens
            layout = saved,
        })
        local content = CreateFrame("Frame", nil, window)
        content:SetPoint("TOPLEFT", SIDE, -TOP)
        content:SetSize(WIDTH - SIDE * 2, HEIGHT - TOP - BOTTOM)
        page = S.NewPage(content, "window")
        S.addLive(page)
        -- The pages that stay Blizzard's, in the strip over the page.
        local about = Kit.NewButton(window, L.ABOUT, 110, function()
            window:Hide()
            ns.OpenAbout()
        end)
        about:SetPoint("TOPRIGHT", -(SIDE + 28), -BUTTONS_TOP)
        local changelog = Kit.NewButton(window, L.CHANGELOG, 110, function()
            window:Hide()
            S.openChangelog()
        end)
        changelog:SetPoint("RIGHT", about, "LEFT", -6, 0)
        local profiles = Kit.NewButton(window, L.PROFILES, 110, function()
            S.openProfiles()
        end)
        profiles:SetPoint("RIGHT", changelog, "LEFT", -6, 0)
    end
    window:Show()
    return page
end
