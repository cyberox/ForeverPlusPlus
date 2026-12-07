-- English text for the system modules. Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- ErrorCatcher
L.ERRORCATCHER_TITLE = "Error Catcher"
L.ERRORCATCHER_DESC = "Catch Lua errors and blocked actions quietly instead of in Blizzard's error "
    .. "window, and read them later in a window you can copy from."
L.ERRORCATCHER_CHAT_DESC = "Say in chat when an error is caught."
L.ERRORCATCHER_SOUND_DESC = "Play a sound when an error is caught, at most every 10 seconds."
L.ERRORCATCHER_SHOW = "Errors"
L.ERRORCATCHER_SHOW_BUTTON = "Show"
L.ERRORCATCHER_SHOW_DESC = "Open the window with the errors caught so far."
L.ERRORCATCHER_CLEAR = "Clear"
L.ERRORCATCHER_CLEAR_NAME = "Saved Errors"
L.ERRORCATCHER_CLEAR_DESC = "Forget every saved error, from every session."
L.ERRORCATCHER_CLEAR_CONFIRM = "Forget every saved error?"
L.ERRORCATCHER_COMMAND = "show the caught Lua errors"
L.ERRORCATCHER_CAUGHT = "Caught an error: %s Type /fpp errors to see it." -- first line of the error
L.ERRORCATCHER_CAUGHT_LOADING = "Caught %d errors while logging in. Type /fpp errors to see them."
L.ERRORCATCHER_OTHER_HANDLER = "Another addon, such as BugGrabber, is catching Lua errors, so "
    .. "Error Catcher sees only blocked actions and warnings."
L.ERRORCATCHER_OTHER_HANDLER_DESC = "Lua errors go to that addon instead, such as BugSack's window. "
    .. "Blizzard's error window and its blocked action popup are left to it too."
L.ERRORCATCHER_BLOCKED = "%s: %s tried to call the protected function %s." -- event, addon, function
L.ERRORCATCHER_BLOCKED_OTHER = "Addon the game blames: %s (not Forever++)"
-- Where: the first few of Blizzard's functions on the stack, such as "SmartNavigation.lua:84 < Menu.lua:2143"
L.ERRORCATCHER_BLOCKED_SILENT = "The game said \"Interface action failed because of an AddOn\" "
    .. "without naming one, at %s."
L.ERRORCATCHER_SECRET ="(The game hid this error's text.)"
L.ERRORCATCHER_UNKNOWN = "unknown"
L.ERRORCATCHER_THIS_SESSION = "This Session"
L.ERRORCATCHER_LAST_SESSION = "Previous Session"
L.ERRORCATCHER_ALL = "All Sessions"
L.ERRORCATCHER_FILTER = "%s (%d)" -- a filter above, how many errors it shows
L.ERRORCATCHER_SUMMARY = "%d this session, %d saved" -- errors this session, errors saved
L.ERRORCATCHER_NONE = "No errors caught."
L.ERRORCATCHER_KIND_ERROR = "Lua Error" -- [game: LUA_ERROR]
L.ERRORCATCHER_KIND_BLOCKED = "Blocked Action"
L.ERRORCATCHER_KIND_WARNING = "Lua Warning" -- [game: LUA_WARNING]
L.ERRORCATCHER_KIND_TAINT = "Taint"
L.ERRORCATCHER_POSITION = "%d of %d" -- this one, how many
L.ERRORCATCHER_ROW_INFO = "%dx, %s" -- times seen, how long ago ("12m ago")
-- times, session, first and last time it happened, how long ago ("12m ago")
-- The forms go by the times.
L.ERRORCATCHER_META = {
    "Seen %d time in session %d, first at %s, last at %s (%s).",
    "Seen %d times in session %d, first at %s, last at %s (%s).",
}
L.ERRORCATCHER_STACK = "Stack:"
L.ERRORCATCHER_LOCALS = "Locals:"
L.ERRORCATCHER_NO_STACK = "No stack: blocked actions and warnings don't come with one."
-- What was going on when an action was blocked, in place of a stack.
L.ERRORCATCHER_CONTEXT = "When it happened:"
L.ERRORCATCHER_CONTEXT_COMBAT = "In combat: %s"
L.ERRORCATCHER_CONTEXT_INSTANCE = "Instance: %s" -- none, party, raid, pvp, arena, scenario
L.ERRORCATCHER_CONTEXT_MOUSE = "Mouse over: %s" -- a frame's name, such as TargetFrame
L.ERRORCATCHER_CONTEXT_MENUS = "Menus open: %s" -- menu tags, such as MENU_UNIT_TARGET
L.ERRORCATCHER_CONTEXT_GAMEPAD = "Controller interface: %s"
L.ERRORCATCHER_CONTEXT_TAINT_LOG = "Taint log on: %s"
-- The calls Forever++ made just before that the game may refuse, each by its English name.
L.ERRORCATCHER_CONTEXT_CALLS = "Forever++ had just called: %s"
-- Values in the controller navigation's tables that addon code wrote, each on a line of its own.
L.ERRORCATCHER_CONTEXT_STATE = "Controller state written by an addon: %s"
-- The value's name, the addon, the time first seen, and the windows open then.
L.ERRORCATCHER_CONTEXT_STATE_LINE = "  %s by %s, first seen %s, windows open: %s"
-- A value's name, and how many more beside it in the same table were written at the same time.
L.ERRORCATCHER_CONTEXT_STATE_MORE = "%s (and %d more beside it)"
-- When the watch began: a value first seen at this time was already written before it.
L.ERRORCATCHER_CONTEXT_STATE_SINCE = "  (watching since %s)"
L.ERRORCATCHER_CONTEXT_YES = "yes"
L.ERRORCATCHER_CONTEXT_NO = "no"
L.ERRORCATCHER_CONTEXT_NONE = "none"
L.ERRORCATCHER_TAINT_HINT = "Turn on Taint Log on Forever++'s Debug page, and the next time this "
    .. "happens the game writes which addon's code caused it to Logs\\taint.log in the game folder."
L.ERRORCATCHER_TAINT_LOG = "Taint Log"
L.ERRORCATCHER_TAINT_LOG_DESC = "One of the game's own settings: it writes which addon's code was "
    .. "behind each blocked action to Logs\\taint.log. Turn it off after, since the file grows quickly."
L.ERRORCATCHER_COPY = "Copy Bug Report"
L.ERRORCATCHER_COPY_HINT = "Selected. Press Ctrl+C to copy."
-- [english]
L.ERRORCATCHER_REPORT_HEADER = "Forever++ %s bug report" -- the addon's version
L.ERRORCATCHER_REPORT_CLIENT = "Client: %s, build %s, interface %s, %s" -- version, build, interface, locale
L.ERRORCATCHER_REPORT_DATE = "Date: %s"
L.ERRORCATCHER_REPORT_MODULES = "Modules on (%d): %s"
L.ERRORCATCHER_REPORT_ADDONS = "Other addons (%d): %s"
L.ERRORCATCHER_REPORT_NONE = "none"
-- [/english]
L.ERRORCATCHER_TEST = "Test Error"
L.ERRORCATCHER_TEST_BUTTON = "Throw"
L.ERRORCATCHER_TEST_DESC = "Raise a Lua error on purpose, to check that Error Catcher (or, "
    .. "with it off, Blizzard's error window) catches it."
L.ERRORCATCHER_TEST_MESSAGE = "Forever++ test error. Nothing is wrong."

-- AddOnsList
L.ADDONSLIST_TITLE = "AddOns List"
L.ADDONSLIST_DESC = "Show the AddOns list without category headers, with enabled addons first."
L.ADDONSLIST_ENABLEDFIRST = "Enabled First"
L.ADDONSLIST_ENABLEDFIRST_DESC = "List the addons you have enabled above the disabled ones."
L.ADDONSLIST_UNGROUP = "Ungroup Disabled"
L.ADDONSLIST_UNGROUP_DESC = "Move disabled addons out of their group to the disabled part of the "
    .. "list, so a group only shows the addons that are on."
L.ADDONSLIST_NOTES = "Search Notes"
L.ADDONSLIST_NOTES_DESC = "Let the search box also find words in an addon's notes."
L.ADDONSLIST_SETS = "AddOn Sets"
L.ADDONSLIST_SETS_DESC = "Add a Sets dropdown beside Disable All, to save which addons are on "
    .. "under a name and turn that set back on later."
L.ADDONSLIST_SETS_BUTTON = "Sets"
L.ADDONSLIST_SETS_NONE = "No saved sets"
L.ADDONSLIST_SETS_SAVE = "Save Current Set..."
L.ADDONSLIST_SETS_SAVE_PROMPT = "Save the addons that are on now as a set named:"
L.ADDONSLIST_SETS_REPLACE_CONFIRM = "Replace the AddOn set \"%s\" with the addons that are on now?"
L.ADDONSLIST_SETS_DELETE = "Delete Set"
L.ADDONSLIST_SETS_DELETE_CONFIRM = "Delete the AddOn set \"%s\"?"
L.ADDONSLIST_SETS_SAVED = "Saved the AddOn set %s."
L.ADDONSLIST_SETS_MISSING = "Addons in the AddOn set %s that aren't installed: %d."
L.ADDONSLIST_CHAT_DESC = "Say in chat when a set is saved, and how many of a set's addons aren't "
    .. "installed when you turn it on."

-- MinimapButton
L.MINIMAPBUTTON_TITLE = "Minimap Button"
L.MINIMAPBUTTON_DESC = "Put a Forever++ button on the minimap or in the addon compartment, for "
    .. "quick toggles, settings, and caught errors."
L.MINIMAPBUTTON_SECTION_BUTTON = "Button"
L.MINIMAPBUTTON_SECTION_TOGGLES = "Quick Toggles"
L.MINIMAPBUTTON_SECTION_ERRORS = "Errors"
L.MINIMAPBUTTON_WHERE = "Show In"
L.MINIMAPBUTTON_WHERE_DESC = "Where the button goes: on the minimap, in the addon compartment "
    .. "under it, or both. Drag the minimap button to move it around the minimap."
L.MINIMAPBUTTON_WHERE_MINIMAP = "Minimap"
L.MINIMAPBUTTON_WHERE_COMPARTMENT = "Addon Compartment"
L.MINIMAPBUTTON_WHERE_BOTH = "Both"
L.MINIMAPBUTTON_ON_EDGE = "Keep On Edge"
L.MINIMAPBUTTON_ON_EDGE_DESC = "Keep the minimap button on the minimap's border: dragging it slides it "
    .. "around the edge instead of putting it anywhere."
L.MINIMAPBUTTON_COMPARTMENT_COUNT = "%s (%d)" -- Forever++, errors this session
L.MINIMAPBUTTON_TIP_SESSION = "Errors This Session"
L.MINIMAPBUTTON_TIP_SAVED = "Saved Errors"
L.MINIMAPBUTTON_TIP_NONE = "None" -- a count of 0 errors
-- The quick toggles' groups, by what you're doing (Menu Order's Activity).
L.MINIMAPBUTTON_GROUP_LOOT = "Vendors and Loot"
L.MINIMAPBUTTON_GROUP_NPCS = "NPCs and Quests"
L.MINIMAPBUTTON_GROUP_WORLD = "Out in the World"
L.MINIMAPBUTTON_GROUP_NAMEPLATES = "Nameplates"
L.MINIMAPBUTTON_GROUP_GATHERING = "Gathering"
L.MINIMAPBUTTON_GATHERING_SHOWS = "Gathering Map Shows" -- over its kinds' checkboxes: Herbs, Ore...
L.MINIMAPBUTTON_GROUP_OTHER = "Other"
-- Over the game's own settings in the quick toggles (NPC Names, Enable Interact Key), and the
-- Customize submenu of them
L.MINIMAPBUTTON_GROUP_GAME = "Game Settings"
-- The button in the module's settings that picks the quick toggles: a menu with a submenu per
-- module category, with checkboxes; and the line at the bottom of the quick toggles that opens it.
L.MINIMAPBUTTON_CUSTOMIZE_NAME = "Quick Toggles"
L.MINIMAPBUTTON_CUSTOMIZE = "Customize"
L.MINIMAPBUTTON_CUSTOMIZE_DESC = "Pick which modules and game settings the button's quick toggles "
    .. "offer, by category."
L.MINIMAPBUTTON_CUSTOMIZE_OPEN = "Customize..."
-- The quick toggles' submenu of profiles, with more than one: the profile in use
L.MINIMAPBUTTON_PROFILE = "Profile: %s"
L.MINIMAPBUTTON_CUSTOMIZE_OPEN_DESC = "Pick which modules and game settings this menu offers, in the "
    .. "Minimap Button's settings."
L.MINIMAPBUTTON_CUSTOMIZE_RESET = "Reset to Default"
L.MINIMAPBUTTON_MENU_CUSTOMIZE = "Customize in Menu"
L.MINIMAPBUTTON_MENU_CUSTOMIZE_DESC = "Show Customize... at the bottom of the quick toggles. Off, "
    .. "pick them with the Customize button below."
L.MINIMAPBUTTON_MENU_PROFILES = "Profiles in Menu"
L.MINIMAPBUTTON_MENU_PROFILES_DESC = "Show the Profile submenu in the quick toggles, for switching "
    .. "profiles, once you have more than one."
L.MINIMAPBUTTON_WEIGHTS = "Stat Weights: %s" -- the tree Upgrade Arrows judges gear by, or Auto
L.MINIMAPBUTTON_MENU_WEIGHTS = "Stat Weights in Menu"
L.MINIMAPBUTTON_MENU_WEIGHTS_DESC = "Show the Stat Weights submenu in the quick toggles, for switching "
    .. "the talent tree Upgrade Arrows judges gear by."
-- The tooltip's hints: what a click does, then the click.
L.MINIMAPBUTTON_HINT_SETTINGS = "Open Settings"
L.MINIMAPBUTTON_HINT_WELCOME = "About Forever++"
L.MINIMAPBUTTON_HINT_TOGGLES = "Quick Toggles"
L.MINIMAPBUTTON_HINT_ERRORS = "Show Errors"
L.MINIMAPBUTTON_HINT_CLEAR = "Clear Session Errors"
L.MINIMAPBUTTON_HINT_CLEAR_ALL = "Clear All Errors"
L.MINIMAPBUTTON_HINT_MOVE = "Move Button"
L.MINIMAPBUTTON_PLACE_NAME = "Button Position"
L.MINIMAPBUTTON_PLACE_RESET_DESC = "Put the minimap button back on the minimap's edge, where it starts. "
    .. "Drag it to put it anywhere on or around the minimap."
-- The tooltip's legend: what each click does, the click at the right in green. Named as Blizzard's
-- instruction lines name clicks ("Ctrl click", "Right click"): separate words, no hyphen.
L.MINIMAPBUTTON_LEFT_CLICK = "Click"
L.MINIMAPBUTTON_RIGHT_CLICK = "Right click"
L.MINIMAPBUTTON_KEY_LEFT_CLICK = "%s click" -- a key, such as Shift
L.MINIMAPBUTTON_KEY_RIGHT_CLICK = "%s right click" -- the same, with Swap Click and Right Click on
L.MINIMAPBUTTON_SWAP_DESC = "A click opens the quick toggles and a right-click opens settings. "
    .. "Off, it's the other way round."
L.MINIMAPBUTTON_KEYS_LEFT = "Error Keys on Click"
L.MINIMAPBUTTON_KEYS_LEFT_DESC = "Keep the error keys on a click, such as Shift+click to "
    .. "show the errors, instead of moving them to the right-click with settings."
L.MINIMAPBUTTON_MENU_SIDE = "Menu Side"
L.MINIMAPBUTTON_MENU_SIDE_DESC = "Which way the quick toggles open from the cursor: as Blizzard "
    .. "opens its menus, or to the left or right of it."
L.MINIMAPBUTTON_MENU_SIDE_AUTO = "Auto"
L.MINIMAPBUTTON_MENU_ORDER = "Menu Order"
L.MINIMAPBUTTON_MENU_ORDER_DESC = "How the quick toggles are laid out: in groups by what you're doing "
    .. "(Vendors and Loot, NPCs and Quests, and so on), under the Settings page's categories, or "
    .. "in one list from A to Z."
L.MINIMAPBUTTON_MENU_ORDER_GROUPS = "Activity"
L.MINIMAPBUTTON_MENU_ORDER_CATEGORY = "Category"
L.MINIMAPBUTTON_MENU_ORDER_TITLE = "A to Z"
L.MINIMAPBUTTON_LEFT_DRAG = "Drag"
L.MINIMAPBUTTON_ERRORS_KEY = "Show Errors Key"
L.MINIMAPBUTTON_ERRORS_KEY_DESC = "The key to hold while clicking the button to show the "
    .. "errors, while Error Catcher is on."
L.MINIMAPBUTTON_CLEAR_KEY = "Clear Session Key"
L.MINIMAPBUTTON_CLEAR_KEY_DESC = "The key to hold while clicking the button to clear this "
    .. "session's errors, while Error Catcher is on."
L.MINIMAPBUTTON_CLEAR_ALL_KEY = "Clear All Key"
L.MINIMAPBUTTON_CLEAR_ALL_KEY_DESC = "The key to hold while clicking the button to clear every "
    .. "saved error, from every session, while Error Catcher is on. It asks first."

-- Commands
L.COMMANDS_TITLE = "Slash Commands"
L.COMMANDS_DESC = "Add short slash commands: /rl to reload the UI, /clear to empty a chat "
    .. "window, /kb to bind keys, and /pull to start a pull timer. /way is in Waypoints."
L.COMMANDS_RELOAD = "/rl"
L.COMMANDS_RELOAD_DESC = "/rl reloads the UI, like /reload. Left to another addon that already "
    .. "has /rl."
L.COMMANDS_RELOAD_HELP = "reload the UI" -- a line of /fpp help, like the SLASH_ ones
L.COMMANDS_CLEAR_HELP = "empty the chat window it's typed in"
L.COMMANDS_CLEAR = "/clear"
L.COMMANDS_CLEAR_DESC = "/clear empties the chat window you type it in. Left to another addon "
    .. "that already has /clear."
L.COMMANDS_KEYBIND = "/kb"
-- [quotes: QUICK_KEYBIND_MODE]
L.COMMANDS_KEYBIND_DESC = "/kb opens Quick Keybind Mode, as its button in the game's Key Bindings "
    .. "does: point at an action button and press a key. Out of combat only. Left to "
    .. "another addon that already has /kb."
L.COMMANDS_KEYBIND_HELP = "open Quick Keybind Mode" -- [quotes: QUICK_KEYBIND_MODE]
-- [quotes: QUICK_KEYBIND_MODE]
L.COMMANDS_KEYBIND_BLOCKED = "Quick Keybind Mode can't be opened in combat or while Edit Mode is open."
L.COMMANDS_PULL = "/pull"
L.COMMANDS_PULL_DESC = "/pull 10 starts the game's pull timer, the countdown /countdown starts, "
    .. "for 10 seconds, or 10 when you leave the number out. /pull 0 stops it. Left to a boss mod "
    .. "or another addon that already has /pull."
L.COMMANDS_PULL_HELP = "start the game's pull countdown, 10 seconds if no number is given"
L.COMMANDS_PULL_USAGE = "Type /pull and the seconds to count down, such as /pull 10, or /pull 0 to stop it."

-- HideBetaFeedback
L.HIDEBETAFEEDBACK_TITLE = "Hide Beta Feedback"
L.HIDEBETAFEEDBACK_DESC = "Hide the beta's \"Press F6 to submit an issue\" line on tooltips and its "
    .. "bug report button. F6 still reports an issue."
L.HIDEBETAFEEDBACK_TOOLTIP = "Tooltip Line"
L.HIDEBETAFEEDBACK_TOOLTIP_DESC = "Hide the \"Press F6 to submit an issue\" line on tooltips."
L.HIDEBETAFEEDBACK_BUTTON = "Bug Report Button"
L.HIDEBETAFEEDBACK_BUTTON_DESC = "Hide the floating bug report button."
L.HIDEBETAFEEDBACK_QUEST = "Quest Feedback Buttons"
L.HIDEBETAFEEDBACK_QUEST_DESC = "Hide the feedback buttons on quest windows."

-- KeepAudioSynced
L.FOLLOWSOUNDDEVICE_TITLE = "Follow Sound Device"
L.KEEPAUDIOSYNCED_TITLE = "Keep Audio Synced" -- the module's title up to 1.10.0, for the changelog
L.KEEPAUDIOSYNCED_DESC = "Restart the game's sound when your computer's default sound device "
    .. "changes, as when you plug in headphones, so it plays on the new device instead of the old one."
-- [quotes: AUDIO_OUTPUT_DEVICE]
L.KEEPAUDIOSYNCED_NOT_DEFAULT = "Needs \"Output Device\" set to the system default."
L.KEEPAUDIOSYNCED_NOT_DEFAULT_DESC = "Set to a device by name, the game's sound stays on that "
    .. "device, so there is nothing to follow."
L.KEEPAUDIOSYNCED_USE_DEFAULT = "Use System Default"
-- [english]
L.KEEPAUDIOSYNCED_LOG = "Log Device Events"
L.KEEPAUDIOSYNCED_LOG_DESC = "Print in chat, with timestamps, each sound device event the game sends, "
    .. "whether a device list changed, and whether Follow Sound Device restarted the sound."
L.KEEPAUDIOSYNCED_LOG_LINE = "Follow Sound Device %.3f: %s" -- GetTime(), what happened
-- Whether each event was in the burst, whether a list changed, and whether each list exists.
L.KEEPAUDIOSYNCED_LOG_EVENTS = "SOUND_DEVICE_UPDATE %s, VOICE_CHAT_OUTPUT_DEVICES_UPDATED %s, "
    .. "list changed %s (voice list %s, game list %s)"
L.KEEPAUDIOSYNCED_LOG_OWN = "ignored, just after our own restart"
L.KEEPAUDIOSYNCED_LOG_WARMUP = "ignored, nothing changed and the module only just turned on"
L.KEEPAUDIOSYNCED_LOG_SAME = "ignored, the lists are the same"
L.KEEPAUDIOSYNCED_LOG_WAITING = "restart waits for the cinematic, movie, or loading screen to end"
L.KEEPAUDIOSYNCED_LOG_NOT_DEFAULT = "no restart, Sound_OutputDriverIndex is %s" -- the CVar's value
L.KEEPAUDIOSYNCED_LOG_RESTART = "restarting the sound"
-- [/english]

-- MovableFramerate
L.MOVABLEFRAMERATE_TITLE = "Movable Framerate"
L.MOVABLEFRAMERATE_DESC = "Move and resize the framerate text (Ctrl+R) in Edit Mode, like "
    .. "Blizzard's own frames. Until you move it, it stays where Blizzard puts it."

-- CompatibleAddons. Baganator, GW2 UI, Bagnon, Bagnonium, BetterBags, ArkInventory,
-- DungeonJournal, Forever Leveling BiS, OpenMap, Polestar, QuestieDB, and Total RP 3 are other
-- addons' names, and most of its parts' names as they are. None is translated.
L.COMPATIBLEADDONS_TITLE = "Compatible Addons"
L.COMPATIBLEADDONS_DESC = "Put Forever++'s item marks and map icons in the windows of the bag, map, and "
    .. "loot addons you have, and read the quest and roleplay data of QuestieDB and Total RP 3."
L.COMPATIBLEADDONS_BAGS_TITLE = "Bag Addons"
L.COMPATIBLEADDONS_BAGS_DESC = "Put Item Marks' marks, and the right-click of parts such as Auto Weapon "
    .. "Buff and Quick Disenchant, on the items of Baganator, GW2 UI, Bagnon, Bagnonium, BetterBags, and "
    .. "ArkInventory. Each mark's own Show On checkboxes say whether it shows there."
L.COMPATIBLEADDONS_BAGS_NEEDS = "Needs one of those bag addons."
L.COMPATIBLEADDONS_JOURNAL_DESC = "Let Points of Interest's Dungeon Maps open a dungeon in the "
    .. "DungeonJournal addon, and show the item marks checked below on its loot lists."
L.COMPATIBLEADDONS_OPENMAP_DESC = "Show every Forever++ icon from the zones beside the one in the middle "
    .. "of the OpenMap addon's map too, not only that zone's: quests, gathering nodes, townsfolk, and "
    .. "points of interest."
L.COMPATIBLEADDONS_POLESTAR_DESC = "Show the item marks checked below on the items in the Polestar "
    .. "addon's window: a guide's rewards, a dungeon's quest rewards and boss drops, and the item Lookup "
    .. "shows."
L.COMPATIBLEADDONS_QUESTIEDB_DESC = "Read quest, creature, item, and object data from the QuestieDB addon "
    .. "for the modules and options that need it, such as Quest Pins, Quest Nameplates, and Item "
    .. "Tooltips' Quests."
L.COMPATIBLEADDONS_QUESTIEDB_WARNING = "QuestieDB's data is its authors' own, not the game's."
L.COMPATIBLEADDONS_QUESTIEDB_WARNING_DESC = "Where a quest, a creature, or a drop is missing or in the "
    .. "wrong place, it is that way in QuestieDB, and an update of QuestieDB is what mends it. Experience "
    .. "from a quest is an estimate."
L.COMPATIBLEADDONS_TRP3_DESC = "Read the roleplay names, name colors, and icons players set in the Total "
    .. "RP 3 addon, for the Total RP 3 options of Nameplates' Player Nameplates."
L.COMPATIBLEADDONS_LEVELINGBIS_DESC = "Judge Item Marks' Upgrade Arrows by the stat weights the Forever "
    .. "Leveling BiS addon uses for your spec, level, and weapons, so both addons judge upgrades alike."
L.COMPATIBLEADDONS_LEVELINGBIS_NEEDS = "Needs Item Marks' Upgrade Arrows."
L.COMPATIBLEADDONS_LEVELINGBIS_NEEDS_DESC = "Forever Leveling BiS's weights only decide which items get "
    .. "Upgrade Arrows' arrows."

-- Another addon doing the same job as a module or one of its parts (Data/Overlaps.lua): a gray row
-- under it while both are on.
L.OVERLAP_NOTICE = "%s does this too, so turn one of them off." -- the other addon's name
L.OVERLAP_NOTICE_DESC = "Both do the same job, so it's done twice or one undoes the other. Forever++ "
    .. "changes nothing in either addon."

-- APICompatibility. Auctionator, Pawn, TomTom, Cheap Upgrades, and Questie are other addons' names,
-- and its parts' names as they are; Forever++ is the name of the one Pawn scale. None is translated.
L.APICOMPAT_TITLE = "API Compatibility"
L.APICOMPAT_DESC = "Stand in for Auctionator, Pawn, or TomTom while it isn't installed, so addons made "
    .. "for them, such as Cheap Upgrades and Questie, use Forever++'s auction prices, stat weights, "
    .. "and map pin instead."
L.AUCTIONATORCOMPAT_TITLE = "Auctionator"
L.AUCTIONATORCOMPAT_DESC = "Stand in for the Auctionator addon while it isn't installed, so other addons "
    .. "made to read Auctionator's prices read Auction House's Auction Prices instead."
L.AUCTIONATORCOMPAT_INSTALLED = "Auctionator is installed, so there is nothing to stand in for."
L.AUCTIONATORCOMPAT_INSTALLED_DESC = "Other addons read Auctionator itself."
L.AUCTIONATORCOMPAT_NO_PRICES_DESC = "Without auction prices there is nothing to give other addons."
L.AUCTIONATORCOMPAT_LIMITS = "Other addons see Auctionator as installed, with its prices only."
L.AUCTIONATORCOMPAT_LIMITS_DESC = "Auctionator's searches and shopping lists aren't here, so an addon "
    .. "that uses them may show an error. After turning this on, /reload so addons that look for "
    .. "Auctionator at login find it."
L.PAWNCOMPAT_TITLE = "Pawn"
L.PAWNCOMPAT_DESC = "Stand in for the Pawn addon while it isn't installed, so other addons made to read "
    .. "Pawn's stat weights and upgrades read Upgrade Arrows' instead, as one Pawn scale called Forever++."
L.PAWNCOMPAT_INSTALLED = "Pawn is installed, so there is nothing to stand in for."
L.PAWNCOMPAT_INSTALLED_DESC = "Other addons read Pawn itself."
L.PAWNCOMPAT_NEEDS = "Needs Item Marks' Upgrade Arrows."
L.PAWNCOMPAT_NEEDS_DESC = "Without Upgrade Arrows there are no stat weights or upgrades to give other addons."
L.PAWNCOMPAT_LIMITS = "Other addons see Pawn as installed, with one scale."
L.PAWNCOMPAT_LIMITS_DESC = "Pawn's window, its own scales, and gems aren't here, so an addon that uses "
    .. "them may show an error."
L.TOMTOMCOMPAT_TITLE = "TomTom"
L.TOMTOMCOMPAT_DESC = "Stand in for the TomTom addon while it isn't installed, so other addons that "
    .. "send waypoints to TomTom, such as Questie, put the map pin there instead, for Waypoints' arrow "
    .. "to follow."
L.TOMTOMCOMPAT_INSTALLED = "TomTom, or an addon standing in for it, is installed, so there is nothing "
    .. "to stand in for."
L.TOMTOMCOMPAT_INSTALLED_DESC = "Other addons send their waypoints to it."
L.TOMTOMCOMPAT_NO_ARROW = "Waypoints is off, so no arrow points to the map pin."
L.TOMTOMCOMPAT_NO_ARROW_DESC = "The map pin is still set, with the game's own marker in the world."
L.TOMTOMCOMPAT_LIMITS = "Other addons see TomTom as installed, with one waypoint at a time."
L.TOMTOMCOMPAT_LIMITS_DESC = "Each waypoint an addon sends takes the map pin's place. TomTom's own arrow, "
    .. "waypoint list, and options aren't here, so an addon that uses them may show an error. After "
    .. "turning this on, /reload so addons that look for TomTom at login find it. Polestar's TomTom "
    .. "options work only with TomTom itself installed, so they do nothing here."
