-- Whisper Invite's rules: whether a whisper asks for an invite, whether its sender may have one,
-- what to do with the group as it is, and the wait before the same player is answered again. Only
-- plain values in and out, with no calls to the game, so the offline tests run them;
-- WhisperInvite.lua reads the game and hands them here.
local _, ns = ...

local ipairs, type, match, gsub = ipairs, type, string.match, string.gsub

local internal = ns.modules.Invites.internal.whisperInvite

-- What everyone types for an invite, always taken, besides the player's own keyword. Not text
-- for the player to read, so it isn't in the locale files: it's what other players whisper.
internal.KEYWORDS = { "inv", "invite" }

-- Seconds before a player who whispered again is answered again.
internal.WAIT = 10

-- A whisper as it's compared: trimmed, lowercased in any language we ship, and without the
-- punctuation after it ("inv?", "inv!" ask the same).
local function plain(text)
    text = match(text, "^%s*(.-)%s*$") or ""
    text = gsub(text, "[%p%s]+$", "")
    return ns.Text.Lower(text)
end

---Whether a whisper asks for an invite: the whole of it, ignoring case, spaces around it, and
---punctuation after it, is one of KEYWORDS or the player's own `keyword`. "inv" and "Inv " ask;
---"can you inv my friend" doesn't.
---@param text any the whisper; anything but text (a secret value) never asks
---@param keyword string? the player's own, nil or blank for none
---@return boolean
function internal.Asks(text, keyword)
    if type(text) ~= "string" then
        return false
    end
    local said = plain(text)
    if said == "" then
        return false
    end
    for _, word in ipairs(internal.KEYWORDS) do
        if said == word then
            return true
        end
    end
    if type(keyword) == "string" then
        local own = plain(keyword)
        return own ~= "" and said == own
    end
    return false
end

---Whether the sender may be invited, as the From setting says: "known" friends and guildmates,
---"friends" friends only (Battle.net friends too), "anyone" anyone.
---@param from string
---@param friend boolean
---@param guildmate boolean
---@return boolean
function internal.Allowed(from, friend, guildmate)
    if from == "anyone" then
        return true
    elseif from == "friends" then
        return friend
    end
    return friend or guildmate
end

---What to do for a whisper that asks, given the group: "invite", "convert" (make the party a raid
---first), or nil and why not: "member" (already in the group), "pvp" (in a battleground or an
---arena), "rights" (in a group the player can't invite to), "full".
---@param state { member: boolean, pvp: boolean, canInvite: boolean, group: boolean, raid: boolean, leader: boolean, full: boolean, convert: boolean }
---@return string? action
---@return string? reason
function internal.Decide(state)
    if state.member then
        return nil, "member"
    elseif state.pvp then
        return nil, "pvp"
    elseif not state.canInvite then
        return nil, "rights"
    elseif state.group and state.full then
        if state.convert and not state.raid and state.leader then
            return "convert"
        end
        return nil, "full"
    end
    return "invite"
end

---Whether `key` (a sender) is answered at `now`, and if so remembers it in `seen` until WAIT has
---passed, so a player who whispers "inv" three times gets one invite.
---@param seen table<string, number>
---@param key string
---@param now number seconds
---@return boolean
function internal.Answer(seen, key, now)
    local last = seen[key]
    if last and now - last < internal.WAIT then
        return false
    end
    seen[key] = now
    return true
end
