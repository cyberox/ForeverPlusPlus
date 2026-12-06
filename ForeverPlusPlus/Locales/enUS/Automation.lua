-- English text for the automation modules. Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- FastLoot
L.FASTLOOT_TITLE = "Fast Loot"
-- [quotes: AUTO_LOOT_DEFAULT_TEXT]
L.FASTLOOT_DESC = "With the game's Auto Loot on, take everything at once instead of waiting for the "
    .. "loot window."
-- A gray row under the checkbox, with a button. [quotes: AUTO_LOOT_DEFAULT_TEXT]
L.FASTLOOT_BLIZZARD_OFF = "Auto Loot is off."
-- [quotes: AUTO_LOOT_DEFAULT_TEXT]
L.FASTLOOT_BLIZZARD_OFF_DESC = "Blizzard's Auto Loot is off, so only loot you take while holding "
    .. "the auto loot key (Shift) is fast."
L.FASTLOOT_HIDE_WINDOW = "Hide Loot Window"
L.FASTLOOT_HIDE_WINDOW_DESC = "Hide the loot window while everything is taken at once. It shows as "
    .. "soon as anything is left to loot by hand."
-- [english]
L.FASTLOOT_LOG = "Print Loot Window Steps"
L.FASTLOOT_LOG_DESC = "Print in chat, with timestamps, each loot event, when the loot window shows, "
    .. "and when Hide Loot Window hides it, hides a piece again, or shows it again."
L.FASTLOOT_LOG_LINE = "Fast Loot %.3f: %s" -- GetTime(), what happened
L.FASTLOOT_LOG_READY = "LOOT_READY (auto loot %s): %d slots, %s" -- its flag, slots, what we did
L.FASTLOOT_LOG_TOO_SOON = "skipped, too soon after the last"
L.FASTLOOT_LOG_BY_HAND = "skipped, looting by hand"
L.FASTLOOT_LOG_LOOTING = "looting every slot"
L.FASTLOOT_LOG_OPENED = "LOOT_OPENED (auto loot %s): %d slots, window shown %s"
L.FASTLOOT_LOG_SHOWN = "LootFrame OnShow, hidden %s"
L.FASTLOOT_LOG_CLOSED = "LOOT_CLOSED"
L.FASTLOOT_LOG_HIDE = "hid the window: %d pieces"
L.FASTLOOT_LOG_AGAIN = "%s had alpha %.2f again: hid it" -- a piece's name, its alpha
L.FASTLOOT_LOG_SHOW = "showed the window again: %s" -- why
L.FASTLOOT_LOG_WHY_STALLED = "nothing taken for a while"
L.FASTLOOT_LOG_WHY_OFF = "turned off"
-- [/english]

-- AutoRepair
L.AUTOREPAIR_TITLE = "Auto Repair"
L.AUTOREPAIR_DESC = "Repair all your gear when you talk to a merchant who repairs, and say in chat "
    .. "what it cost. Hold the Skip Key to skip it."
L.AUTOREPAIR_FUNDS = "Pay With"
L.AUTOREPAIR_FUNDS_DESC = "Whose money pays for repairs."
L.AUTOREPAIR_FUNDS_GUILD_FIRST = "Guild Bank, Then Your Own"
L.AUTOREPAIR_FUNDS_GUILD = "Only Guild Bank"
L.AUTOREPAIR_FUNDS_OWN = "Only Your Own Money"
L.AUTOREPAIR_MIN_COST = "Minimum Cost"
L.AUTOREPAIR_MIN_COST_DESC = "Only repair when it costs at least this much, so a quick stop at a "
    .. "merchant doesn't spend a few copper each time."
L.AUTOREPAIR_MIN_COST_ANY = "Any Cost"
L.AUTOREPAIR_KEY_DESC = "Hold this key as you talk to the merchant to leave your gear unrepaired."
L.AUTOREPAIR_CHAT_DESC = "Say in chat what repairs cost, or why they couldn't be paid for."
L.AUTOREPAIR_REPAIRED = "Repaired for %s." -- cost
L.AUTOREPAIR_REPAIRED_GUILD = "Repaired for %s from the guild bank." -- cost
L.AUTOREPAIR_NO_MONEY = "Not enough money to repair (%s)." -- cost
L.AUTOREPAIR_NO_GUILD_MONEY = "The guild bank can't pay for repairs (%s)." -- cost

-- AutoOpen
L.AUTOOPEN_TITLE = "Auto Open Containers"
L.AUTOOPEN_DESC = "Open clams, sacks, unlocked lockboxes, and the other containers in your bags by "
    .. "themselves."
L.AUTOOPEN_NOTICE = "Waits out combat, stealth, casting, and open windows." -- a gray row atop the module
L.AUTOOPEN_NOTICE_DESC = "Nothing is opened while you fight, sneak, or cast, or while a loot, "
    .. "merchant, mail, bank, trade, or auction window is open."
L.AUTOOPEN_FREE_SLOTS = "Keep Bag Slots Free"
L.AUTOOPEN_FREE_SLOTS_DESC = "Open nothing while fewer bag slots than this are free, so what's "
    .. "inside has somewhere to go."
L.AUTOOPEN_SPECIAL = "Open Special Containers"
L.AUTOOPEN_SPECIAL_DESC = "Also open the few containers usually left for you to decide on: raid "
    .. "and world boss sacks of gems, holiday gifts, and trunks and crates that hold a quest item, "
    .. "a recipe, or a piece of gear."
L.AUTOOPEN_PICK_LOCKS = "Pick Locks on Right Click"
L.AUTOOPEN_PICK_LOCKS_DESC = "Right-click a locked lockbox in your bags to cast Pick Lock on it, "
    .. "then it's opened."
L.AUTOOPEN_CHAT_DESC ="Say in chat what was opened."
L.AUTOOPEN_OPENED = "Opened %s." -- one or more item links, each maybe with a count
L.AUTOOPEN_COUNT = "%s x%d" -- item link, how many
-- AutoSellJunk
L.AUTOSELLJUNK_TITLE = "Auto Sell Junk"
L.AUTOSELLJUNK_DESC = "Sell the gray items in your bags when you talk to a merchant, and say in "
    .. "chat what they sold for. Hold the Skip Key to skip it."
L.AUTOSELLJUNK_BUYBACK = "Keep Everything Buyable Back"
L.AUTOSELLJUNK_BUYBACK_DESC = "Sell only as much junk as the merchant's buyback list has room for "
    .. "beside what you sold yourself, so you can still buy back anything sold by mistake."
L.AUTOSELLJUNK_KEY_DESC = "Hold this key as you talk to the merchant to leave your junk unsold."
L.AUTOSELLJUNK_CHAT_DESC = "Say in chat how many items were sold and what they sold for, and how "
    .. "many were left unsold because the buyback list was full."
-- count, money; the forms go by the count
L.AUTOSELLJUNK_SOLD = { "Sold %d junk item for %s.", "Sold %d junk items for %s." }
-- count, money, how many were left; the forms go by the first count
L.AUTOSELLJUNK_SOLD_FULL = {
    "Sold %d junk item for %s. Buyback is full: %d left unsold.",
    "Sold %d junk items for %s. Buyback is full: %d left unsold.",
}
L.AUTOSELLJUNK_FULL = { -- count
    "Buyback is full: %d junk item left unsold.",
    "Buyback is full: %d junk items left unsold.",
}
-- Restock (Vendors' part)
L.RESTOCK_TITLE = "Auto Restock"
L.RESTOCK_DESC = "Buy ammo and the reagents your spells use when you talk to a merchant who sells "
    .. "them, up to the amounts you pick, and say in chat what they cost. Hold the Skip Key to skip it."
L.RESTOCK_NOTICE_DESC = "A merchant you talk to in combat is left alone, and buying stops when "
    .. "combat starts."
L.RESTOCK_AMMO = "Ammo"
L.RESTOCK_AMMO_DESC = "Buy more of the arrows or bullets in your ammo slot."
L.RESTOCK_AMMO_COUNT = "Ammo to Carry"
L.RESTOCK_AMMO_COUNT_DESC = "How many arrows or bullets to carry, counted across your bags."
L.RESTOCK_REAGENTS = "Reagents"
L.RESTOCK_REAGENTS_DESC = "Buy more of each reagent that the spells you know use up."
L.RESTOCK_STACKS = "Stacks to Carry"
L.RESTOCK_STACKS_DESC = "How many full stacks of each reagent to carry."
L.RESTOCK_STACKS_VALUE = { "%d stack", "%d stacks" } -- count
L.RESTOCK_LIMIT = "Spend Limit"
L.RESTOCK_LIMIT_DESC = "The most to spend at one merchant. What's left waits for your next visit."
L.RESTOCK_LIMIT_NONE = "No Limit"
L.RESTOCK_KEY_DESC = "Hold this key as you talk to the merchant to buy nothing."
L.RESTOCK_CHAT_DESC = "Say in chat what was bought and what it cost, and what the Spend Limit or "
    .. "your money left unbought."
L.RESTOCK_BOUGHT = "Restocked %s for %s." -- the items bought, money
L.RESTOCK_COUNT = "%s x%d" -- item link, how many
L.RESTOCK_LIMIT_LEFT = "Spend Limit reached: %s left to buy." -- the items
L.RESTOCK_NO_MONEY = "Not enough money to restock %s." -- the items

-- Gathering (its parts are GatheringTracking, below, and ProfessionTooltips, in Items.lua)
L.GATHERING_TITLE = "Gathering"
L.GATHERING_DESC = "Keep Find Minerals or Find Herbs on, and see the skill a herb, vein, skin, or "
    .. "lock needs in its tooltip."

-- GatheringTracking
L.KEEPTRACKING_TITLE = "Keep Tracking On"
L.GATHERINGTRACKING_TITLE = "Gathering Tracking" -- the module's title up to 1.10.0, for the changelog
L.GATHERINGTRACKING_DESC = "Keep Find Minerals or Find Herbs on: turn it back on after logging in, "
    .. "zoning, or dying, and swap between the two if you like. A Dwarf can add Find Treasure."
L.GATHERINGTRACKING_TRACK = "Track"
L.GATHERINGTRACKING_TRACK_DESC = "Which tracking to keep on. The game tracks one at a time, so both "
    .. "take turns."
L.GATHERINGTRACKING_TRACK_BOTH = "Minerals and Herbs"
L.GATHERINGTRACKING_TRACK_MINERALS = "Only Minerals"
L.GATHERINGTRACKING_TRACK_HERBS = "Only Herbs"
L.GATHERINGTRACKING_REAPPLY = "Turn Back On"
L.GATHERINGTRACKING_REAPPLY_DESC = "Turn tracking back on after logging in, zoning, or coming back "
    .. "to life, if nothing is tracked: what was on last, or else what you chose here."
L.GATHERINGTRACKING_TREASURE = "Find Treasure"
L.GATHERINGTRACKING_TREASURE_DESC = "Keep the Dwarf's Find Treasure on too. It takes turns with the "
    .. "tracking chosen above, or is the one kept on if you know neither."
L.GATHERINGTRACKING_SWAP = "Swap between Them"
L.GATHERINGTRACKING_SWAP_DESC = "Swap between the tracking you chose while one of them is on. "
    .. "Waits during combat, casting, and flights."
L.GATHERINGTRACKING_SWAP_EVERY_NAME = "Swap Every"
L.GATHERINGTRACKING_SWAP_EVERY_DESC = "How long to wait between swaps."
L.GATHERINGTRACKING_MUTE_SWAP = "Mute Swap Sound"
L.GATHERINGTRACKING_MUTE_SWAP_DESC = "Turn the game's sound effects off for the moment of each swap, so "
    .. "the tracking spell is silent. Another sound playing right then can be cut short."
L.GATHERINGTRACKING_ANNOUNCE = "Say when Turned Back On"
L.GATHERINGTRACKING_ANNOUNCE_DESC = "Say in chat when tracking has been turned back on for you, once "
    .. "the game shows it as on. Useful with the tracking buff hidden."
L.GATHERINGTRACKING_ANNOUNCED = "%s is back on." -- a tracking spell's name
L.GATHERINGTRACKING_CHAT_DESC = "Say in chat when the game stops it from changing tracking."
L.GATHERINGTRACKING_FAILED = "Keep Tracking On couldn't change tracking: %s" -- error
L.GATHERINGTRACKING_BLOCKED = "The game blocked Keep Tracking On from changing tracking. It stops "
    .. "until /reload."

-- SmallHelpers
L.SMALLHELPERS_TITLE = "Small Helpers"
L.SMALLHELPERS_DESC = "Put your weapons away, release in battlegrounds, skip cinematics, keep a "
    .. "companion pet out, change gear with your talents, and follow your sound device."

-- AutoStow
L.AUTOSTOW_TITLE = "Auto Stow"
L.AUTOSTOW_DESC = "Put your weapons away once they've been out for a few seconds out of "
    .. "combat, whether a fight left them out or you drew them yourself."
L.AUTOSTOW_DELAY = "Delay"
L.AUTOSTOW_DELAY_DESC = "How long your weapons stay out, after combat or after you draw them, "
    .. "before they're put away."
L.AUTOSTOW_OUTSIDE_ONLY = "Only out of Instances"
L.AUTOSTOW_OUTSIDE_ONLY_DESC = "Leave your weapons out in dungeons, raids and battlegrounds, where "
    .. "the next pull is never far off."
-- [english]
L.AUTOSTOW_LOG = "Print Sheath Changes"
L.AUTOSTOW_LOG_DESC = "Print in chat, with timestamps, every change of the sheath state (1 away, "
    .. "2 melee, 3 ranged) out of combat, and every toggle Auto Stow or you make."
L.AUTOSTOW_LOG_LINE = "Auto Stow %.2f: %s" -- GetTime(), what happened
L.AUTOSTOW_LOG_STATE = "state %s" -- sheath state
L.AUTOSTOW_LOG_COMBAT_END = "combat ended, state %s"
L.AUTOSTOW_LOG_COMBAT_START = "combat started, not watching"
L.AUTOSTOW_LOG_TOGGLE = "toggling, state before %s"
L.AUTOSTOW_LOG_TOGGLED = "toggle took, state %s"
L.AUTOSTOW_LOG_AGAIN = "toggle changed nothing, state %s, trying once more"
L.AUTOSTOW_LOG_NO_CHANGE ="toggle changed nothing, leaving state %s until it changes"
L.AUTOSTOW_LOG_GAVE_UP = "still not away after %d toggles, leaving state %s until it changes"
L.AUTOSTOW_LOG_PLAYER = "you pressed Sheath, state %s, delay starts again"
-- [/english]

-- AutoDismount
L.AUTODISMOUNT_TITLE = "Auto Dismount"
L.AUTODISMOUNT_DESC = "Get off your mount or stand up when something fails because you're "
    .. "mounted or sitting, like casting a spell, taking a flight, or looting."
L.AUTODISMOUNT_DISMOUNT = "Dismount"
L.AUTODISMOUNT_DISMOUNT_DESC = "Get off your mount when you cast a spell, talk to a flight master, "
    .. "or attack while mounted."
L.AUTODISMOUNT_STAND = "Stand Up"
L.AUTODISMOUNT_STAND_DESC = "Stand up when you cast a spell, loot, or attack while sitting."
L.AUTODISMOUNT_UNSHIFT = "Leave Shapeshift Form"
L.AUTODISMOUNT_UNSHIFT_DESC = "Leave a shapeshift form, like a druid's Bear or Cat Form, when you "
    .. "cast a spell that can't be cast in it."

-- AutoCompanion
L.AUTOCOMPANION_TITLE = "Auto Summon Companion"
L.AUTOCOMPANION_DESC = "Summon one of your companion pets whenever none is out, such as after "
    .. "logging in, dying, a flight, or getting off your mount. One you dismiss stays away until "
    .. "you change zones."
L.AUTOCOMPANION_PET = "Companion"
L.AUTOCOMPANION_PET_DESC = "Choose which companion to summon. Last Summoned brings back the one you "
    .. "had out, or a random favorite until you've had one out."
L.AUTOCOMPANION_PET_LAST = "Last Summoned"
L.AUTOCOMPANION_PET_FAVORITE = "Random Favorite"
L.AUTOCOMPANION_PET_RANDOM = "Random"
L.AUTOCOMPANION_INSTANCES = "In Dungeons and Raids"
L.AUTOCOMPANION_INSTANCES_DESC = "Summon one in dungeons and raids too."
L.AUTOCOMPANION_NOTICE = "Waits while you're in combat, mounted, stealthed, casting, eating, or "
    .. "targeting an enemy."
L.AUTOCOMPANION_NOTICE_DESC = "Never summons in battlegrounds or arenas, and never right after you "
    .. "dismiss one yourself."
L.AUTOCOMPANION_BLOCKED = "The game blocked Auto Summon Companion from summoning a companion."
L.AUTOCOMPANION_BLOCKED_DESC = "It stops until /reload."

-- TalentGear. Primary Talents, Secondary Talents, and Equipment Manager are the game's own words,
-- taken by hand from its tables (TALENT_SPEC_PRIMARY, TALENT_SPEC_SECONDARY, EQUIPMENT_MANAGER,
-- build 71139).
L.TALENTGEAR_TITLE = "Talent Gear Sets"
L.TALENTGEAR_DESC = "Put on one of your equipment sets when you switch between your primary and "
    .. "secondary talents. Sets are made in the Equipment Manager, and the picks are kept for each "
    .. "character."
L.TALENTGEAR_PRIMARY = "Primary Talents"
L.TALENTGEAR_SECONDARY = "Secondary Talents"
L.TALENTGEAR_SET_DESC = "Choose the equipment set to put on when you switch to these talents."
L.TALENTGEAR_NONE = "None"
L.TALENTGEAR_NOTICE = "Gear can't be changed in combat, so a set goes on once the fight ends."
L.TALENTGEAR_CHAT_DESC = "Say in chat which equipment set was put on."
L.TALENTGEAR_EQUIPPED = "Put on %s."

-- MountGear
L.MOUNTGEAR_TITLE = "Mount Speed Gear"
L.MOUNTGEAR_DESC = "Put on the gear in your bags that makes your mount faster when you mount up, "
    .. "and your own gear back on when you get off."
L.MOUNTGEAR_NOTICE_DESC = "Gear can't be changed in combat, so if you get off your mount in a "
    .. "fight, your own gear goes back on when the fight ends. A trinket put back on can't be used "
    .. "for 30 seconds, as with any trinket you put on. Only gear already bound to you is put on."
L.MOUNTGEAR_TRINKET = "Trinket"
L.MOUNTGEAR_TRINKET_DESC = "Put on Carrot on a Stick."
L.MOUNTGEAR_TRINKET_SLOT = "Trinket Slot"
L.MOUNTGEAR_TRINKET_SLOT_DESC = "Which of your two trinkets Carrot on a Stick takes the place of."
L.MOUNTGEAR_TRINKET_UPPER = "Upper"
L.MOUNTGEAR_TRINKET_LOWER = "Lower"
L.MOUNTGEAR_TRINKET_NO_USE = "Keep Trinkets You Can Use"
L.MOUNTGEAR_TRINKET_NO_USE_DESC = "Replace an empty slot, then a trinket you can't use, before "
    .. "one you can, so that one keeps its cooldown. Otherwise Trinket Slot decides."
L.MOUNTGEAR_GLOVES = "Gloves"
L.MOUNTGEAR_GLOVES_DESC = "Put on gloves enchanted with Riding Skill."
L.MOUNTGEAR_BOOTS = "Boots"
L.MOUNTGEAR_BOOTS_DESC = "Put on boots with Mithril Spurs."
L.MOUNTGEAR_INSTANCES = "In Dungeons and Battlegrounds"
L.MOUNTGEAR_INSTANCES_DESC = "Change gear inside dungeons, raids, and battlegrounds too. Off, your "
    .. "own gear stays on there."
L.MOUNTGEAR_CHAT_DESC = "Say in chat when your own gear couldn't be put back on."
L.MOUNTGEAR_MISSING = "Couldn't put %s back on: it isn't in your bags." -- an item link
L.MOUNTGEAR_BAGS_FULL = "Your bags are full, so %s stays on." -- an item link

-- AutoGossip
L.AUTOGOSSIP_TITLE = "Auto Gossip"
L.AUTOGOSSIP_DESC = "Pick an NPC's only option for you, so the bank, shop, trainer, or flight map "
    .. "opens straight away."
L.AUTOGOSSIP_SECTION_NPCS = "Pick For"
L.AUTOGOSSIP_BANKER = "Bankers"
L.AUTOGOSSIP_BANKER_DESC = "Open the bank."
L.AUTOGOSSIP_VENDOR = "Vendors and Repairs"
L.AUTOGOSSIP_VENDOR_DESC = "Open the shop."
L.AUTOGOSSIP_TRAINER = "Trainers"
L.AUTOGOSSIP_TRAINER_DESC = "Open the trainer's list."
L.AUTOGOSSIP_TAXI = "Flight Masters"
L.AUTOGOSSIP_TAXI_DESC = "Open the flight map."
L.AUTOGOSSIP_STABLE = "Stable Masters"
L.AUTOGOSSIP_STABLE_DESC = "Open the stable."
L.AUTOGOSSIP_OTHER = "Other NPCs"
L.AUTOGOSSIP_OTHER_DESC = "Pick the only option of any other NPC, even one whose text you might "
    .. "want to read. One that costs gold still asks you first, and an inn is never made your home."
L.AUTOGOSSIP_KEY_DESC = "Hold this key as you talk to an NPC to pick its options yourself."
-- [english]
L.AUTOGOSSIP_PRINT = "Print Gossip Options"
L.AUTOGOSSIP_PRINT_DESC = "Print every gossip option in chat with its icon and status, to check "
    .. "which kind of NPC it counts as."
L.AUTOGOSSIP_PRINT_HEADER = "Gossip options (title: %s):" -- NPC's title under the name
-- id, icon, status, flags, spell ID, selectOptionWhenOnlyOption, name
L.AUTOGOSSIP_PRINT_LINE = "  %s  icon=%s status=%s flags=%s spell=%s onlyOption=%s  %s"
L.AUTOGOSSIP_PRINT_FORCE = "  ForceGossip=%s"
L.AUTOGOSSIP_PRINT_RESULT = "  -> %s" -- the kind picked, or why not (debug codes)
L.AUTOGOSSIP_PRINT_LEARNED = "Gossip icon %s learned as %s." -- icon file ID, kind (false: ambiguous)
-- [/english]
-- The title under a stable master's name, exactly as the game shows it: it's matched against the
-- game's text, and no table of the client's has it (it comes from the server). English until
-- someone reads it off a client in the language (/dump GameTooltipTextLeft2:GetText() over one);
-- until then Auto Gossip doesn't know a stable master there.
-- [english]
L.AUTOGOSSIP_TITLE_STABLE = "Stable Master"
-- [/english]

-- Invites (its parts are AutoDecline, below, AutoAcceptInvites, and WhisperInvite)
L.INVITES_TITLE = "Invites"
L.INVITES_DESC = "Answer party invites for you, invite players who whisper you for one, and turn "
    .. "down duels and guild invites."

-- AutoDecline
L.AUTODECLINE_TITLE = "Auto Decline"
L.AUTODECLINE_DESC = "Turn down duel requests, and optionally guild invites and guild charters, as "
    .. "they arrive, so the popup never gets in your way."
L.AUTODECLINE_DUELS = "Duels"
L.AUTODECLINE_DUELS_DESC = "Turn down duel requests."
L.AUTODECLINE_GUILD_INVITES = "Guild Invites"
L.AUTODECLINE_GUILD_INVITES_DESC = "Also turn down guild invites, even from friends."
L.AUTODECLINE_GUILD_CHARTERS = "Guild Charters"
L.AUTODECLINE_GUILD_CHARTERS_DESC = "Also turn down requests to sign a guild charter, even from "
    .. "friends. Your own charter still opens."
L.AUTODECLINE_ALLOW_FRIENDS = "Except Friends and Guildmates"
L.AUTODECLINE_ALLOW_FRIENDS_DESC = "Let duels from your friends, Battle.net friends, and "
    .. "guildmates through."
L.AUTODECLINE_CHAT_DESC = "Say in chat whose duel, invite, or charter was turned down."
L.AUTODECLINE_DECLINED = "Declined a duel from %s." -- player name
L.AUTODECLINE_DECLINED_INVITE = "Declined a party invite from %s." -- player name
L.AUTODECLINE_DECLINED_GUILD_INVITE = "Declined a guild invite from %s." -- player name
L.AUTODECLINE_DECLINED_CHARTER = "Declined a guild charter from %s." -- player name
L.AUTODECLINE_SOMEONE = "someone"

-- AutoAcceptInvites (Party Invites)
L.PARTYINVITES_TITLE = "Party Invites"
L.PARTYINVITES_DESC = "Accept party invites from friends and guildmates, and turn down everyone "
    .. "else's if you like."
L.PARTYINVITES_DECLINE = "Decline Other Invites"
L.PARTYINVITES_DECLINE_DESC = "Turn down the party invites that aren't accepted above, as they "
    .. "arrive, so the popup never gets in your way."
L.PARTYINVITES_SPARE_DESC = "Leave invites from your friends, Battle.net friends, and guildmates "
    .. "for you to answer, when they aren't accepted above."
L.PARTYINVITES_CHAT_DESC = "Say in chat whose invite was accepted or turned down, or left for you "
    .. "because of a queue."
L.AUTOACCEPT_TITLE = "Auto Accept Invites" -- the module's title up to 1.10.0, for the changelog
L.AUTOACCEPT_FRIENDS = "Friends"
L.AUTOACCEPT_FRIENDS_DESC = "Accept invites from your friends list and your Battle.net friends."
L.AUTOACCEPT_GUILD = "Guildmates"
L.AUTOACCEPT_GUILD_DESC = "Accept invites from members of your guild."
L.AUTOACCEPT_NOTICE_DESC = "An invite that comes in a fight is accepted when the fight ends. One "
    .. "that would take you out of a queue, such as for a dungeon or a battleground, or that asks "
    .. "for your role, is left for you to answer."
L.AUTOACCEPT_JOINED = "Accepted a party invite from %s." -- player name
L.AUTOACCEPT_QUEUED = "Left a party invite from %s for you: accepting it would take you out of a "
    .. "queue." -- player name
L.AUTOACCEPT_SOMEONE = "someone"

-- WhisperInvite. "inv" and "invite" are what other players whisper, so they stay as they are in
-- every language.
L.WHISPERINVITE_TITLE = "Whisper Invite"
L.WHISPERINVITE_DESC = "Invite players to your group when they whisper you \"inv\", \"invite\", or "
    .. "a keyword of your own."
L.WHISPERINVITE_FROM = "Invite"
L.WHISPERINVITE_FROM_DESC = "Whose whispers get an invite. Friends are your friends list and your "
    .. "Battle.net friends."
L.WHISPERINVITE_FROM_KNOWN = "Friends and Guildmates"
L.WHISPERINVITE_FROM_FRIENDS = "Only Friends"
L.WHISPERINVITE_FROM_ANYONE = "Anyone"
L.WHISPERINVITE_CONVERT = "Convert to Raid when Full"
L.WHISPERINVITE_CONVERT_DESC = "Make a full party a raid so the player can join. Most quests don't "
    .. "count kills or loot in a raid."
L.WHISPERINVITE_KEYWORD = "Your Own Keyword"
L.WHISPERINVITE_KEYWORD_BUTTON = "Set Keyword"
L.WHISPERINVITE_KEYWORD_DESC = "A word that gets an invite too, besides \"inv\" and \"invite\", "
    .. "such as \"123\". Capitals don't matter. Leave it blank for none."
L.WHISPERINVITE_KEYWORD_PROMPT = "A keyword that gets an invite, besides inv and invite. Leave it "
    .. "blank for none."
L.WHISPERINVITE_KEYWORD_SET = "Whisper Invite: a whisper of \"%s\" gets an invite too." -- the keyword
L.WHISPERINVITE_KEYWORD_CLEARED = "Whisper Invite: only \"inv\" and \"invite\" get an invite now."
L.WHISPERINVITE_CHAT_DESC = "Say in chat whom you invited, and who asked while your group was full."
L.WHISPERINVITE_INVITED = "Invited %s, who whispered for an invite." -- player name
L.WHISPERINVITE_CONVERTED = "Made the party a raid and invited %s." -- player name
L.WHISPERINVITE_FULL = "%s whispered for an invite, but your group is full." -- player name

-- AutoConfirm
L.AUTOCONFIRM_TITLE = "Auto Confirm"
L.AUTOCONFIRM_DESC = "Answer Yes to the popup that asks before an enchant replaces the one an "
    .. "item has, so leveling Enchanting takes one click per enchant. It can also confirm "
    .. "equipping an item that binds to you when it's worn."
L.AUTOCONFIRM_REPLACE = "Replacing an Enchant"
L.AUTOCONFIRM_REPLACE_DESC = "Confirm an enchant that replaces the one the item already has."
L.AUTOCONFIRM_BIND = "Binding the Item"
L.AUTOCONFIRM_BIND_DESC = "Confirm an enchant that binds the item to you. The item can't be "
    .. "traded or sold at auction afterwards."
L.AUTOCONFIRM_TRADEBIND = "Binding in a Trade"
L.AUTOCONFIRM_TRADEBIND_DESC = "Close the warning that an enchant cast in the trade window may "
    .. "bind the item, so the trade can go on."
L.AUTOCONFIRM_EQUIPBIND = "Equipping an Item that Binds"
L.AUTOCONFIRM_EQUIPBIND_DESC = "Confirm the warning that equipping an item will bind it to you, so "
    .. "it goes on at once. The item binds to you without asking: it can't be traded or sold at "
    .. "auction afterwards."

-- AutoRelease
L.AUTORELEASE_TITLE = "Auto Release"
L.AUTORELEASE_DESC = "Release your spirit when you die in a battleground, unless you can "
    .. "resurrect yourself or someone is resurrecting you."
L.AUTORELEASE_DELAY = "Delay"
L.AUTORELEASE_DELAY_DESC = "How long after dying to wait before releasing."
L.AUTORELEASE_NOW = "Right Away"
L.AUTORELEASE_KEY_DESC = "Hold this key while you're dead to stay where you fell."
L.AUTORELEASE_CHAT_DESC = "Say in chat when your spirit was released, or why it wasn't."
L.AUTORELEASE_RELEASED = "Released your spirit."
L.AUTORELEASE_SELF_RES = "Didn't release: you can resurrect yourself."
L.AUTORELEASE_RES_OFFER = "Didn't release: someone is resurrecting you."

-- SkipCinematics
L.SKIPCINEMATICS_TITLE = "Skip Cinematics"
L.SKIPCINEMATICS_DESC = "Skip the game's cinematics and movies, every one or only ones you've "
    .. "already seen."
L.SKIPCINEMATICS_SKIP = "Skip"
L.SKIPCINEMATICS_SKIP_DESC = "Which cinematics and movies to skip. Seen ones count across all your "
    .. "characters."
L.SKIPCINEMATICS_SKIP_SEEN = "Only Seen"
L.SKIPCINEMATICS_SKIP_ALL = "All"
L.SKIPCINEMATICS_KEY = "Watch Key"
L.SKIPCINEMATICS_KEY_DESC = "Hold this key as a cinematic or movie starts to let it play."
L.SKIPCINEMATICS_NOASK = "Skip without Asking"
L.SKIPCINEMATICS_NOASK_DESC = "When you press Escape (or Space in a movie) to skip what's playing, "
    .. "skip it at once, without the game asking if you're sure."
L.SKIPCINEMATICS_CHAT_DESC = "Say in chat when a cinematic or movie is skipped."
L.SKIPCINEMATICS_SKIPPED_CINEMATIC = "Skipped a cinematic."
L.SKIPCINEMATICS_SKIPPED_MOVIE = "Skipped a movie."
L.SKIPCINEMATICS_RESET = "Seen Cinematics"
L.SKIPCINEMATICS_RESET_BUTTON = "Clear"
L.SKIPCINEMATICS_RESET_DESC = "Forget which cinematics and movies you've seen, so each plays once "
    .. "more."
L.SKIPCINEMATICS_RESET_CONFIRM = "Forget which cinematics and movies you've seen?"
L.SKIPCINEMATICS_RESET_DONE = "Seen cinematics cleared."
-- [english]
L.SKIPCINEMATICS_PRINT = "Print Cinematic Keys"
L.SKIPCINEMATICS_PRINT_DESC = "Print each cinematic's or movie's key in chat as it starts, with "
    .. "whether it was seen and skipped."
L.SKIPCINEMATICS_PRINT_LINE = "Cinematic %s: seen=%s skip=%s" -- key (movie ID or map:subzone), seen, skip
-- [/english]


-- FishingKey (Fishing): Double-Click Cast and Fishing Mode Key, its parts
L.FISHING_TITLE = "Fishing"
L.FISHING_DESC = "Cast Fishing with a double right-click in the world, or with a key that turns a "
    .. "fishing mode on and off, and hear the bobber over the music."
L.FISHING_DOUBLECLICK = "Double-Click Cast"
L.FISHING_MODEKEY = "Fishing Mode Key"

-- FishingCast
L.FISHINGCAST_TITLE = "Fishing Cast"
L.FISHINGCAST_DESC = "Double right-click in the world with a fishing pole equipped to cast Fishing."
L.FISHINGCAST_SPEED = "Double-Click Speed"
L.FISHINGCAST_SPEED_DESC = "How quickly the second right-click must follow the first."
L.FISHINGCAST_MS = "%d ms" -- milliseconds
L.FISHINGCAST_COMBAT = "Combat Warning"
L.FISHINGCAST_COMBAT_DESC = "Warn once when combat starts while a fishing pole is equipped."
L.FISHINGCAST_COMBAT_TEXT = "You have a fishing pole equipped."

-- FishingSound (Lib/FishingSound.lua): the sound options Double-Click Cast and Fishing Mode Key share
L.FISHINGSOUND_LOUDER = "Louder Bobber"
L.FISHINGSOUND_LOUDER_DESC = "While you fish, turn sound effects up and music down so the splash is easy to hear. Your own volumes come back after you stop."
L.FISHINGSOUND_MUSIC = "Music Volume while Fishing"
L.FISHINGSOUND_MUSIC_DESC = "How loud the music plays while you fish. If yours is already that low, "
    .. "it's left as it is."

-- FishingKey
L.FISHINGKEY_TITLE = "Fishing Key"
-- [quotes: KEY_BINDINGS]
L.FISHINGKEY_DESC = "Turn a fishing mode on and off with a key set in Key Bindings, under "
    .. "Forever++. It puts your fishing pole on, and Cast and Loot Key casts and loots."
L.FISHINGKEY_BINDING = "Fishing Mode" -- in Blizzard's Key Bindings, and the button's tooltip
L.FISHINGKEY_NO_KEY = "No key is bound yet." -- a gray row atop the module, with a button
-- [quotes: KEY_BINDINGS]
L.FISHINGKEY_NO_KEY_DESC = "Fishing mode turns on and off with a key you choose in Key Bindings, "
    .. "under Forever++, or with the button Button on Screen puts on your screen."
L.FISHINGKEY_BIND = "Key Bindings" -- [game: KEY_BINDINGS]
L.FISHINGKEY_SAME_KEY = "Fishing Mode is bound to the cast key." -- a gray row atop the module, with a button
-- [quotes: KEY_BINDINGS]
L.FISHINGKEY_SAME_KEY_DESC = "Fishing Mode's key in Key Bindings is the key picked here to cast and "
    .. "loot, so fishing mode leaves it alone: it would take over the key that turns the mode off. "
    .. "Pick another key here, or bind Fishing Mode to another."
L.FISHINGKEY_COMBAT = "Changes gear and keys only out of combat."
L.FISHINGKEY_COMBAT_DESC = "The game lets gear and keys change only out of combat. When a fight "
    .. "starts in fishing mode, the cast key does what you bound it to until the fight is over, and "
    .. "turning the mode on or off in a fight changes your gear once it's over."
L.FISHINGKEY_KEY = "Cast and Loot Key"
L.FISHINGKEY_KEY_DESC = "The key that casts Fishing and loots your bobber while fishing mode is on. "
    .. "It's lent only then: when the mode ends, the key does what you bound it to again."
L.FISHINGKEY_KEY_SPACE = "Spacebar" -- [game: KEY_SPACE]
L.FISHINGKEY_KEY_BUTTON3 = "Middle Mouse" -- [game: KEY_BUTTON3]
L.FISHINGKEY_KEY_BUTTON4 = "Mouse Button 4" -- [game: KEY_BUTTON4]
L.FISHINGKEY_KEY_BUTTON5 = "Mouse Button 5" -- [game: KEY_BUTTON5]
L.FISHINGKEY_INTERACT = "Turn On the Interact Key"
-- [quotes: ENABLE_INTERACT_TEXT]
L.FISHINGKEY_INTERACT_DESC = "Turn on the game's Enable Interact Key setting while fishing mode is "
    .. "on, so the key can loot your bobber. Your own setting comes back after."
L.FISHINGKEY_GEAR = "Fishing Gear"
L.FISHINGKEY_GEAR_DESC = "Put on the gear in your bags that's worn for its Fishing bonus, such as a "
    .. "fishing hat, along with the pole. Only gear already bound to you."
L.FISHINGKEY_BUTTON = "Button on Screen"
L.FISHINGKEY_BUTTON_DESC = "Show a button that turns fishing mode on and off. Move it in Edit Mode."
L.FISHINGKEY_GLOW_DESC = "The glow on the button while fishing mode is on."
L.FISHINGKEY_CHAT_DESC = "Say in chat when fishing mode turns on or off, when there's no fishing "
    .. "pole to put on, or when your own gear couldn't be put back on."
L.FISHINGKEY_TOOLTIP_KEY = "Cast and Loot:" -- on the button's tooltip, before the key's name
L.FISHINGKEY_HINT_ON = "<Click to start fishing mode>"
L.FISHINGKEY_HINT_OFF = "<Click to end fishing mode>"
L.FISHINGKEY_ON = "Fishing mode is on: %s casts and loots." -- the key's name
L.FISHINGKEY_OFF = "Fishing mode is off."
L.FISHINGKEY_NO_POLE = "There's no fishing pole in your bags."
L.FISHINGKEY_UNBOUND = "%s would bind to you, so put it on yourself the first time." -- an item link
L.FISHINGKEY_BAGS_FULL = "Your bags are full, so %s stays on." -- an item link
L.FISHINGKEY_MISSING = "Couldn't put %s back on: it isn't in your bags." -- an item link


-- AutoWeaponBuff
L.AUTOWEAPONBUFF_TITLE = "Auto Weapon Buff"
L.AUTOWEAPONBUFF_DESC = "Right-click a sharpening stone, weightstone, oil, poison, or lure in your bags, or use one from an "
    .. "action bar, to put it straight on your weapon: the main hand, or the off hand when only "
    .. "it fits."
L.AUTOWEAPONBUFF_NOTICE_DESC = "The game doesn't let addons change what a bag or action bar click "
    .. "does in combat, so until combat ends they work as Blizzard's do."
L.AUTOWEAPONBUFF_WARN = "Warn when No Weapon Fits"
L.AUTOWEAPONBUFF_WARN_DESC = "When no equipped weapon can take the item, like a weightstone with "
    .. "only blades, say so in red at the top of the screen instead of bringing up a cursor."
L.AUTOWEAPONBUFF_WARN_TEXT = "No equipped weapon can take %s." -- item name
L.AUTOWEAPONBUFF_WARN_TEXT_ANY = "No equipped weapon can take that."
-- [english]
L.AUTOWEAPONBUFF_PRINT = "Print Weapon Checks"
L.AUTOWEAPONBUFF_PRINT_DESC = "Print in chat, each time you use a weapon buff from your bags or a bar, "
    .. "which kind of item it is and which weapon slot was picked, and each time it learns a weapon "
    .. "an item goes on."
-- debug codes: item link, item kind (sharp, blunt, melee, pole, learned), slot picked (16, 17, or nil)
L.AUTOWEAPONBUFF_PRINT_LINE = "Weapon buff: %s kind=%s -> slot %s" -- item link or name, kind, slot
-- [/english]
L.AUTOWEAPONBUFF_LEARNED_LINE = "Weapon buff learned: %s goes on %s." -- item name, weapon type

-- ComprehendScrolls
L.COMPREHENDSCROLLS_TITLE = "Comprehend Scrolls"
L.COMPREHENDSCROLLS_DESC = "Right-click a Mage's scroll in your bags to cast Comprehend Scroll on "
    .. "it, without opening the spellbook first."
L.COMPREHENDSCROLLS_NOTICE_DESC = "The game doesn't let addons change what a bag click does in "
    .. "combat, so until combat ends a right-click works as Blizzard's does."

-- AutoScreenshot
L.AUTOSCREENSHOT_TITLE = "Auto Screenshot"
L.AUTOSCREENSHOT_DESC = "Take a screenshot when you level up, earn an achievement, or defeat a "
    .. "boss, and at other moments worth keeping."
L.AUTOSCREENSHOT_SECTION_EVENTS = "Take a Screenshot When"
L.AUTOSCREENSHOT_HIDE_UI = "Hide Interface"
L.AUTOSCREENSHOT_HIDE_UI_DESC = "Hide the interface for the screenshot, the way Alt+Z does. Not in "
    .. "combat, where the game doesn't allow it."
L.AUTOSCREENSHOT_HIDE_OWN = "Your Own Screenshots Too"
L.AUTOSCREENSHOT_HIDE_OWN_DESC = "Also hide the interface for the screenshots you take with the "
    .. "Screenshot key (Print Screen), even with every moment below off. Not in combat."
L.AUTOSCREENSHOT_NO_HDR = "Turn Off HDR for the Shot"
L.AUTOSCREENSHOT_NO_HDR_DESC = "Turn HDR off while a screenshot is taken, so it isn't washed out. "
    .. "Not in combat."
L.AUTOSCREENSHOT_CHAT_DESC = "Say in chat why a screenshot was taken."
L.AUTOSCREENSHOT_PLAYED_TIME = "Played Time on Level Up"
L.AUTOSCREENSHOT_PLAYED_TIME_DESC = "Show your /played time in chat when you level up, so it's in "
    .. "the screenshot."
L.AUTOSCREENSHOT_TAKEN = "Screenshot taken: %s." -- the checkbox's name, such as Level Up
L.AUTOSCREENSHOT_LEVEL_UP = "Level Up"
L.AUTOSCREENSHOT_LEVEL_UP_DESC = "When you reach a new level."
L.AUTOSCREENSHOT_ACHIEVEMENT = "Achievement"
L.AUTOSCREENSHOT_ACHIEVEMENT_DESC = "When you earn an achievement you didn't already have on another "
    .. "character."
L.AUTOSCREENSHOT_LOOT = "Loot"
L.AUTOSCREENSHOT_LOOT_DESC = "When you receive an item of the quality below or better."
L.AUTOSCREENSHOT_LOOT_QUALITY = "Loot Quality"
L.AUTOSCREENSHOT_LOOT_QUALITY_DESC = "The lowest item quality that takes a screenshot."
L.AUTOSCREENSHOT_QUALITY_RARE = "Rare" -- [game: ITEM_QUALITY3_DESC]
L.AUTOSCREENSHOT_QUALITY_EPIC = "Epic" -- [game: ITEM_QUALITY4_DESC]
L.AUTOSCREENSHOT_QUALITY_LEGENDARY = "Legendary" -- [game: ITEM_QUALITY5_DESC]
L.AUTOSCREENSHOT_BOSS_KILL = "Boss Kill"
L.AUTOSCREENSHOT_BOSS_KILL_DESC = "When your group defeats a dungeon or raid boss."
L.AUTOSCREENSHOT_REPUTATION = "Reputation" -- [game: CHARACTER_FRAME_TAB_REPUTATION]
L.AUTOSCREENSHOT_REPUTATION_DESC = "When you reach Friendly, Honored, Revered, or Exalted with a "
    .. "faction."
L.AUTOSCREENSHOT_PVP_RANK = "PvP Rank"
L.AUTOSCREENSHOT_PVP_RANK_DESC = "When you reach a new PvP rank."
L.AUTOSCREENSHOT_NEW_TITLE = "New Title"
L.AUTOSCREENSHOT_NEW_TITLE_DESC = "When you earn a new title."
L.AUTOSCREENSHOT_BATTLEGROUND = "Battleground Ends"
L.AUTOSCREENSHOT_BATTLEGROUND_DESC = "When a battleground ends, with the scoreboard up."
L.AUTOSCREENSHOT_DEATH = "Death"
L.AUTOSCREENSHOT_DEATH_DESC = "When you die."
