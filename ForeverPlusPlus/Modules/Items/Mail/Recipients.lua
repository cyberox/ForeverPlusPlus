-- Mail's Recipients: a button beside Send Mail's To: box that opens a menu of names to send to:
-- this realm's other characters of the account (Lib/Characters.lua, listened to only while this is
-- on), the recipients you sent to last on this realm, your friends, and your guildmates. A pick
-- fills in To: and moves on to Subject. Postal's BlackBook does the same
-- (curseforge.com/wow/addons/postal); none of its code is here.
--
-- On Forever a name is only one character with its surname: two characters may share a first
-- name (docs/forever-api.md, "Realms, names, and game rules"), and the game fixed mail ignoring
-- surnames on 2026-09-24 (Blizzard's beta development notes). So a character of the account is
-- offered as the game writes a full name, first name and surname with the separator between
-- (NameUtil.FormatUnitNameForDisplay), and the friends list and guild roster as the game gives
-- them. That the mail takes a name written so is Unverified in game. A recent recipient is what
-- was typed, kept once the game said the mail went (MAIL_SEND_SUCCESS).
local _, ns = ...

local _G, ipairs, type, rawget, strtrim = _G, ipairs, type, rawget, strtrim
local CreateFrame, GameTooltip, UnitName = CreateFrame, GameTooltip, UnitName

local L = ns.L
local parent = ns.modules.Mail
local internal = parent.internal
local Characters = ns.Characters

local module = parent:NewPart({
    key = "recipients", name = L.MAIL_RECIPIENTS_TITLE, description = L.MAIL_RECIPIENTS_DESC,
    section = L.MAIL_RECIPIENTS_TITLE,
}, {
    recipients = false,
    recentRecipients = {}, -- realm -> the names last sent to there, the newest first
})

local button -- ours, beside To:
local sent -- the name the last SendMail went to, until the game says whether it arrived

local function realm()
    return Characters.Realm() or "?"
end

-- The separator the game writes between a first name and a surname.
local function separator()
    local constants = _G.Constants
    local consts = type(constants) == "table" and rawget(constants, "CharacterNameSeparatorConsts")
    local sep = type(consts) == "table" and consts.CHARACTERNAME_REALMNAME_SEPARATOR
    return type(sep) == "string" and sep or "-"
end

local function recent()
    local all = module.db.recentRecipients
    local list = type(all) == "table" and all[realm()]
    return type(list) == "table" and list or {}
end

local function clearRecent()
    local all = module.db.recentRecipients
    if type(all) == "table" then
        all[realm()] = nil
    end
end

module.actions = {
    {
        name = L.MAIL_RECIPIENTS_CLEAR, button = L.MAIL_RECIPIENTS_CLEAR_BUTTON,
        description = L.MAIL_RECIPIENTS_CLEAR_DESC, confirm = L.MAIL_RECIPIENTS_CLEAR_ASK, fn = clearRecent,
    },
}

-- The friends list's names, online or not: mail reaches either.
local function friends()
    local list, api = {}, _G.C_FriendList
    if not (api and api.GetNumFriends and api.GetFriendInfoByIndex) then
        return list
    end
    for i = 1, api.GetNumFriends() or 0 do
        local info = api.GetFriendInfoByIndex(i)
        if type(info) == "table" and ns.IsText(info.name, true) then
            list[#list + 1] = info.name
        end
    end
    return list
end

-- The guild roster's names, as the client last heard it.
local function guildmates()
    local list = {}
    local inGuild, count, info = _G.IsInGuild, _G.GetNumGuildMembers, _G.GetGuildRosterInfo
    if not (inGuild and inGuild() and count and info) then
        return list
    end
    for i = 1, count() or 0 do
        local name = info(i)
        if ns.IsText(name, true) then
            list[#list + 1] = name
        end
    end
    return list
end

local function pick(name)
    local to, subject = _G.SendMailNameEditBox, _G.SendMailSubjectEditBox
    if to then
        to:SetText(name)
        if subject then
            subject:SetFocus()
        end
    end
end

-- A list of names under a title, or as a submenu of a button when it may be long.
local function addNames(root, title, names, submenu)
    if #names == 0 then
        return
    end
    local into = root
    if submenu then
        into = root:CreateButton(title)
        if #names > 20 and into.SetScrollMode then
            into:SetScrollMode(20 * 20)
        end
    else
        root:CreateTitle(title)
    end
    for _, name in ipairs(names) do
        into:CreateButton(name, function()
            pick(name)
        end)
    end
end

local function generate(_, root)
    local here, sep = Characters.Realm(), separator()
    local me, surname = UnitName("player")
    local skip = {}
    if ns.IsText(me, true) then
        skip[me:lower()] = true
        if ns.IsText(surname, true) then
            skip[internal.FullName(me, surname, sep):lower()] = true
        end
    end
    local any = false
    local own = internal.OwnCharacters(Characters.List(), here, sep)
    if #own > 0 then
        any = true
        root:CreateTitle(L.MAIL_RECIPIENTS_CHARACTERS)
        for _, entry in ipairs(own) do
            skip[entry.name:lower()] = true
            root:CreateButton(Characters.Label(entry.character, here), function()
                pick(entry.name)
            end)
        end
    end
    local last = {}
    for _, name in ipairs(recent()) do
        if type(name) == "string" and not skip[name:lower()] then
            last[#last + 1] = name
        end
    end
    if #last > 0 then
        any = true
        root:CreateTitle(L.MAIL_RECIPIENTS_RECENT)
        for _, name in ipairs(last) do
            root:CreateButton(name, function()
                pick(name)
            end)
        end
    end
    local friendNames, guildNames = internal.Names(friends(), skip), internal.Names(guildmates(), skip)
    if #friendNames > 0 or #guildNames > 0 then
        any = true
        root:CreateDivider()
        addNames(root, L.MAIL_RECIPIENTS_FRIENDS, friendNames, true)
        addNames(root, L.MAIL_RECIPIENTS_GUILD, guildNames, true)
    end
    if not any then
        root:CreateTitle(L.MAIL_RECIPIENTS_NONE)
    elseif #last > 0 then
        root:CreateDivider()
        root:CreateButton(L.MAIL_RECIPIENTS_CLEAR_MENU, clearRecent)
    end
end

local function onEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MAIL_RECIPIENTS_TITLE)
    GameTooltip:AddLine(L.MAIL_RECIPIENTS_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end

local function makeButton()
    local box = _G.SendMailNameEditBox
    if button or not box then
        return
    end
    button = CreateFrame("Button", nil, box:GetParent() or box)
    button:SetSize(24, 24)
    button:SetPoint("LEFT", box, "RIGHT", 0, 0)
    -- The game's own small down arrow and its mouse-over light (the old dropdown button's art).
    button:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    button:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
    button:SetDisabledTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    button:SetScript("OnEnter", onEnter)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        ns.Menus.Open(self, generate)
    end)
end

local function onSendMail(name)
    sent = type(name) == "string" and strtrim(name) or nil
end

local function onSent()
    if sent and sent ~= "" then
        local all = module.db.recentRecipients
        if type(all) == "table" then
            all[realm()] = internal.Remember(recent(), sent)
        end
    end
    sent = nil
end

local function onFailed()
    sent = nil
end

-- The guild roster is the client's from its last update; ask for a fresh one at the mailbox.
local function onMailShow()
    local guild = _G.C_GuildInfo
    if guild and guild.GuildRoster and _G.IsInGuild and _G.IsInGuild() then
        guild.GuildRoster()
    end
end

function module:OnEnable()
    Characters.Use(self)
    makeButton()
    if button then
        button:Show()
    end
    self:Hook("SendMail", onSendMail)
    self:On("MAIL_SEND_SUCCESS", onSent)
    self:On("MAIL_FAILED", onFailed)
    self:On("MAIL_SHOW", onMailShow)
end

function module:OnDisable()
    Characters.Release(self)
    if button then
        button:Hide()
    end
    sent = nil
end
