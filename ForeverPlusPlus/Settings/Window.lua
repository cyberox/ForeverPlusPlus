-- The Forever++ window: the Settings page (Page.lua) in a window of our own, bigger than Blizzard's
-- panel gives it, opened by /fpp and the Minimap Button. Blizzard's panel keeps the same page, so
-- its search and the game menu's AddOns list still reach us, and both are drawn from the same
-- data. Which of the two /fpp opens is the player's: a button on Home in each leads to the other,
-- and that one opens from then on (`ns.db.settingsWindow.panel`, kept for the account with where
-- the window was left).
--
-- Nothing is made until the window is first opened. Profiles, the Changelog, and About stay
-- Blizzard's pages: the buttons under the window open them there.
local _, ns = ...

local type = type
local CreateFrame = CreateFrame
local L = ns.L
local S = ns.SettingsUI
local Kit = ns.SettingsKit

local NAME = "ForeverPlusPlusSettings" -- a global name, so Escape closes it
local WIDTH, HEIGHT = 1060, 700
local TOP, BOTTOM, SIDE = 62, 28, 8 -- the window's art around the page: its title and portrait, its button strip
local window, page

-- Where the window was left, and which of the two /fpp opens.
local function saved()
    if type(ns.db.settingsWindow) ~= "table" then
        ns.db.settingsWindow = {}
    end
    return ns.db.settingsWindow
end

---Whether /fpp, the Minimap Button, and a notice's Go To open the window, not Blizzard's panel.
---@return boolean
function S.prefersWindow()
    return not saved().panel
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
        -- The pages that stay Blizzard's, in the strip under the page.
        local about = Kit.NewButton(window, L.ABOUT, 110, function()
            window:Hide()
            ns.OpenAbout()
        end)
        about:SetPoint("BOTTOMRIGHT", -SIDE, 4)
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

---Goes to the other of the two places the page is drawn, which opens from then on.
---@param toWindow boolean
function S.switchHost(toWindow)
    saved().panel = not toWindow or nil
    if toWindow then
        S.showWindow()
    else
        S.hideWindow()
        ns.OpenSettings()
    end
end
