-- English text, and the fallback for every other language: every key the addon uses is in a file
-- under Locales/enUS/. Another language gets a folder of its own (Locales/deDE/, ...) whose files
-- start the same way with its own code, set only the keys they translate, and go in the TOC after
-- these. Splitting by category, as the modules are, is a choice: one file per language works too.
-- A language's files are UTF-8; the ASCII rule is for every other file.
--
-- For a translation:
--   * Keep every %s and %d a string has. To change their order, number every one of them:
--     "%2$s of %1$s". The game's format takes that; plain Lua's doesn't.
--   * A string that counts something is a list of forms, { "%d spot", "%d spots" }, and the number
--     picks one (ns.Text.Plural). Give as many forms as the language has: one, two as English
--     (1, then the rest), or three as Russian (1 and 21, then 2 to 4, then 5 to 20).
--   * The same English under two keys is two places (an option's name and the tooltip line it
--     adds, two dropdowns' "Off"), which another language may word differently. Each key says
--     where it shows in its name or the comment beside it.
--   * A place name on the map (Data/PointsOfInterest.lua) is translated under the English name
--     itself: L["Booty Bay"] = "...", with the name the client gives it.
--
-- Three notes in these files' comments say whose words a string is, and the tests hold every
-- language to them (docs/translations.md has the whole of it):
--   [game: TAG]     The text is the game's own, word for word (TAG is its name in the client's
--                   GlobalStrings table, or Table.ID): a language uses the client's text for it,
--                   never its own wording. Without this note a string is ours to word.
--   [quotes: TAG]   A sentence of ours names something of the game's (a setting, a button): a
--                   language writes the client's text for TAG in it, as the client writes it.
--   [english] ... [/english]
--                   The keys between the two lines stay English everywhere, and a language leaves
--                   them out: what only someone debugging the addon reads (the Debug page, test
--                   buttons, printed logs, the bug report people paste to us), and names another
--                   language mustn't change. Everything outside a block has to be translated.
-- tests/spec/locales.lua checks all of it, with a language's placeholders and forms, and
-- `lua tests/locales.lua` prints what a language still has to do.
-- This file has the core's own text: the Lib helpers, /fpp, and the Settings pages.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- Lib/Text.lua: lengths of time, for slider labels and price lines
L.TEXT_SECONDS = { "%d Second", "%d Seconds" }
L.TEXT_MINUTES = { "%d Minute", "%d Minutes" }
L.TEXT_HOURS = { "%d Hour", "%d Hours" }
L.TEXT_AGO_NOW = "just now"
L.TEXT_AGO_MINUTES = "%dm ago" -- minutes
L.TEXT_AGO_HOURS = "%dh ago" -- hours
L.TEXT_AGO_DAYS = "%dd ago" -- days
L.TEXT_AGO_TODAY = "today" -- seen today, for a time known only to the day (Auctionator's prices)
L.TEXT_YARDS = "%s yds" -- a distance; the game's own words are used when it has them
L.SLIDER_YARDS = "%d yds" -- a slider's value in yards, worded like TEXT_YARDS

-- Lib/ItemStats.lua: an Equip: bonus written as a plain stat, an amount and the stat's name
L.ITEMSTATS_SHORT = "+%s %s"
L.ITEMSTATS_SHORT_PERCENT = "+%s%% %s"
L.ITEMSTATS_SHORT_AND = "%s and %s" -- two short stats of one line: "+20 Spell Healing and +7 Spell Damage"

-- Lib/Fonts.lua: the game's fonts, in every font dropdown
L.FONT_FRIZQT = "Friz Quadrata"
L.FONT_ARIALN = "Arial Narrow"
L.FONT_SKURRI = "Skurri"
L.FONT_MORPHEUS = "Morpheus"

-- Lib/Fonts.lua: the Outline dropdown and Smooth Text checkbox, the same in every module
L.FONT_OUTLINE = "Outline"
L.FONT_OUTLINE_DESC = "An outline around the letters, to read them over bright ground."
L.FONT_OUTLINE_DEFAULT = "Default" -- the outline the text already has
L.FONT_OUTLINE_NONE = "None"
L.FONT_OUTLINE_THIN = "Thin"
L.FONT_OUTLINE_THICK = "Thick"
L.FONT_OUTLINE_THICK_SLUG = "With Smooth Text on, Thick draws as Thin: the game's smooth text has "
    .. "only the thin outline." -- the Outline option's gray row while both are set
L.FONT_SMOOTH = "Smooth Text"
L.FONT_SMOOTH_DESC = "Draw the letters with the game's Slug text renderer, as Blizzard's nameplates "
    .. "are: smoother edges, above all with an outline."
L.FONT_SMOOTH_ON = "On" -- a Smooth Text choice
L.FONT_SMOOTH_OFF = "Off"
L.FONT_GLOBAL = "Global" -- a Font, Outline, or Smooth Text choice: whatever the Text Style module sets
L.FONT_FACE_DEFAULT = "Default" -- the Font choice that keeps the face the text already has

-- Lib/Frames.lua: our windows' titles
L.FRAMES_WINDOW_TITLE = "%s %s" -- the addon's name (in gray), the window's title
-- Lib/Frames.lua: a box's look (Flight Timer's bar, Smart Buff's Reminder Button, and more)
L.FRAMES_BORDER = "Border"
L.FRAMES_BORDER_ANY_DESC = "Draw a thin border around it, in the look Border Style picks."
L.FRAMES_BORDER_STYLE = "Border Style"
L.FRAMES_BORDER_STYLE_DESC = "Player Frame: the thin bronze rim round the player frame's bars and "
    .. "the cast bar, on black. Tooltip: the thin border of the game's tooltips, on their dark blue."
L.FRAMES_BORDER_STYLE_HUD = "Player Frame" -- a Border Style choice: the player frame's look
L.FRAMES_BORDER_STYLE_TOOLTIP = "Tooltip" -- a Border Style choice: a tooltip's look
L.FRAMES_BORDER_SIZE = "Border Size"
L.FRAMES_BORDER_SIZE_DESC = "How thick the border is. A thicker one grows out from the box, so "
    .. "what's inside keeps its room."
L.FRAMES_BACKGROUND = "Background Opacity"
L.FRAMES_BACKGROUND_DESC = "How solid the background is. Lower lets the game show through."

-- Lib/IconStyle.lua: how a module's own icon button looks (Smart Buff's Reminder Button, Quest
-- Item Button, Fishing Mode Key's button)
L.ICONSTYLE_STYLE = "Icon Style"
L.ICONSTYLE_STYLE_DESC = "Action Button: rounded, in the frame the buttons on your main action bar "
    .. "have. Cropped: square, with the thin border of the icon's art trimmed off. Plain: the icon "
    .. "as the game draws it."
L.ICONSTYLE_ACTION = "Action Button" -- an Icon Style choice
L.ICONSTYLE_CROPPED = "Cropped" -- an Icon Style choice
L.ICONSTYLE_PLAIN = "Plain" -- an Icon Style choice
L.ICONSTYLE_GLOW = "Glow"
L.ICONSTYLE_GLOW_DESC = "A glow on the button while it shows. Edge: the gold edge an action button "
    .. "lights up. Spell Alert: the moving glow round an action button whose spell has just become "
    .. "usable."
L.ICONSTYLE_GLOW_NONE = "None" -- a Glow choice
L.ICONSTYLE_GLOW_EDGE = "Edge" -- a Glow choice
L.ICONSTYLE_GLOW_ALERT = "Spell Alert" -- a Glow choice

-- Lib/Keys.lua: modifier keys, in every key dropdown
L.KEY_SHIFT = "Shift"
L.KEY_CTRL = "Ctrl"
L.KEY_ALT = "Alt"
L.KEY_NONE = "None"
-- Added to a key dropdown's description with the controller interface on; each %s is a trigger
-- as the player's controller shows it
L.KEY_PAD_NOTE = "With the controller interface on, hold %s or %s in its place."
L.SKIP_KEY = "Skip Key" -- the option of every module that a held key skips
-- A key binding in short, as a label in the corner of an action button: the modifiers, then the
-- key, run together ("SC" for Shift-C, "CM4" for Ctrl and mouse button 4). Keep each to a few
-- letters: the button is about four characters wide.
L.KEY_SHORT_SHIFT = "S"
L.KEY_SHORT_CTRL = "C"
L.KEY_SHORT_ALT = "A"
L.KEY_SHORT_META = "M" -- the Command key, on a Mac
L.KEY_SHORT_MOUSE = "M%s" -- a mouse button, by its number: M4, M5
L.KEY_SHORT_MOUSE_MIDDLE = "MMB" -- the middle mouse button
L.KEY_SHORT_WHEEL_UP = "WU" -- the mouse wheel rolled up
L.KEY_SHORT_WHEEL_DOWN = "WD"
L.KEY_SHORT_NUMPAD = "N%s" -- a number pad key, by its digit or sign: N1, N+
L.KEY_SHORT_SPACE = "Spc"
L.KEY_SHORT_PAGEUP = "PU"
L.KEY_SHORT_PAGEDOWN = "PD"
L.KEY_SHORT_INSERT = "Ins"
L.KEY_SHORT_DELETE = "Del"
L.KEY_SHORT_HOME = "Hm"
L.KEY_SHORT_END = "End"
L.KEY_SHORT_BACKSPACE = "BS"
L.KEY_SHORT_ESCAPE = "Esc"
L.KEY_SHORT_ENTER = "Ent"
L.KEY_SHORT_TAB = "Tab"
L.KEY_SHORT_CAPSLOCK = "Caps"
L.KEY_SHORT_UP = "Up" -- the arrow keys
L.KEY_SHORT_DOWN = "Dn"
L.KEY_SHORT_LEFT = "Lt"
L.KEY_SHORT_RIGHT = "Rt"

-- Lib/MapPins.lua: icons on the world map.
-- Click hints are written as Blizzard's instruction lines are: in angle brackets, the keys and the
-- click as separate words with no hyphen or plus ("Ctrl click"), no full stop. From the client's
-- own strings, dumped in game (build 70888, 2026-11-13): "<Ctrl click directly on the map>",
-- "<Right Click to show map>", "<Right click for Frame Settings>". One click to a line.
L.MAPPINS_HINT_WAYPOINT = "<Ctrl click to set a map pin>"
-- The options of icons on the world map: their size, opacity, and whether continent maps show
-- them, the same in every module that has them.
L.MAPPINS_SIZE = "Icon Size"
L.MAPPINS_SIZE_DESC = "How big the icons are, compared with their normal size."
L.MAPPINS_OPACITY = "Opacity"
L.MAPPINS_OPACITY_DESC = "How solid the icons are. Lower lets the map show through."
L.MAPPINS_CONTINENTS = "On Continent Maps"
L.MAPPINS_CONTINENTS_DESC = "Also show them on the continent and world maps, not only on zone maps."
L.MAPPINS_MINIMAP = "Show on Minimap"
-- Lib/ItemTooltip.lua: the Alignment dropdown of tooltip lines (Item Tooltips, Tooltips), and
-- its two choices wherever else a tooltip line's value can go
L.TOOLTIP_ALIGN = "Alignment"
L.TOOLTIP_ALIGN_RIGHT = "Right Edge"
L.TOOLTIP_ALIGN_INLINE = "After the Label"
-- Lib/Sounds.lua: the alert sounds, in every Sound dropdown
L.SOUND_NAME = "Sound"
L.SOUND_PICK_PLAYS = "Picking one plays it." -- the last sentence of every Sound dropdown's description
L.SOUND_OFF = "Off"
L.SOUND_BUZZ = "Error Buzz"
L.SOUND_DENIED = "Denied"
L.SOUND_HORN = "War Horn"
L.SOUND_BOSS = "Boss Warning"
L.SOUND_RAIDWARNING = "Raid Warning" -- [game: RAID_WARNING]
L.SOUND_GM = "GM Alert"
L.SOUND_ALARM = "Alarm Clock"
L.SOUND_WHISPER = "Whisper"
L.SOUND_READYCHECK = "Ready Check" -- [game: RADIAL_LABEL_READY_CHECK]

-- Core: /fpp and chat
L.ON = "on"
L.OFF = "off"
L.MODULE_STATE = "%s is %s." -- module name, on/off
L.MODULE_ALWAYS_ON = "%s is a tool and is always on." -- module title, such as Self Test
L.NO_MODULE = "no module called %s"
L.COMMAND_NEEDS_MODULE = "/fpp %s needs %s, which is off in Settings." -- command, title
L.SLASH_MODULES = "modules (/fpp toggle <name>, /fpp list):"
L.SLASH_OPEN = "open the settings"
L.SLASH_LIST = "list the modules and whether each is on"
L.SLASH_TOGGLE = "turn a module, or one of its checkboxes, on or off"
L.SLASH_RESET = "all settings back to defaults (reloads)"
L.RESET_CONFIRM = "Put every Forever++ setting back to its default and clear everything it saved, "
    .. "such as auction prices and flight times? This reloads the UI."
L.SLASH_OPTIONS = "list its options and their values"
L.SLASH_SET = "change one (on/off, a choice, or a number)"
L.SLASH_TAKEN = "%s already belongs to another addon, so Forever++ leaves it to that addon."

-- Core: /fpp options and /fpp set. The values typed (on, off, choice keys) stay as they are.
L.OPTIONS_HEADER = "%s is %s. Options (/fpp set %s <option> <value>):" -- module, on/off, module
L.OPTIONS_NONE = "none"
L.OPTIONS_DEBUG = ", debug"
L.SET_USAGE = "Usage: /fpp set <module> <option> [value]"
L.MODULE_STATE_ALLOWED = "%s is %s (on, off)." -- module name, on/off
L.NO_OPTION = "%s has no option %s. /fpp options %s lists them." -- module, option, module
L.OPTION_STATE = "%s %s is %s." -- module, option, value
L.OPTION_STATE_ALLOWED = "%s %s is |cffffd100%s|r (%s)." -- module, option, value, allowed values
L.CHAT_MESSAGES = "Chat Messages" -- a module's dropdown for what it says in chat by itself
L.CHAT_MESSAGES_GLOBAL = "Global" -- Chat Messages' choice: whatever the Text Style module's Chat Messages Style sets
L.CHAT_MESSAGES_OFF = "Off" -- Chat Messages' choice that says nothing
L.CHAT_MESSAGES_ADDON = "Forever++ Style" -- Chat Messages' choice: the line with the addon's name in front
L.CHAT_MESSAGES_GAME = "Game Style" -- Chat Messages' choice: the line as the game's own system messages, yellow

-- Lib/Profiles.lua: profiles, and /fpp profiles
L.PROFILES_DEFAULT = "Default" -- the profile everyone starts with, which is always there
L.PROFILES_NAME_EMPTY = "A profile needs a name."
L.PROFILES_NAME_TAKEN = "There is already a profile called %s." -- name
L.PROFILES_DEFAULT_ALWAYS = "Default is always there, so it can't be renamed or deleted."
L.SLASH_PROFILE = "list the profiles, or switch this character to one"
L.PROFILES_HEADER = "profiles (/fpp profiles <name> to switch):"
L.PROFILES_CHARACTERS = { "%d character", "%d characters" } -- how many use a profile
L.PROFILES_SWITCHED = "Now using the %s profile." -- profile name
L.PROFILES_AFTER_COMBAT = "Switching to the %s profile once combat ends." -- profile name
L.PROFILES_NO_SUCH = "No profile called %s. /fpp profiles lists them." -- what was typed

-- Settings
-- The Settings page's groups of modules, its tabs. (Action Bars is that module's title, and Other
-- heads the Changelog page's notes of modules that are gone.)
L.CATEGORY_ACTIONBARS = "Action Bars" -- [game: ACTIONBARS_LABEL]
L.CATEGORY_CHARACTER = "Character"
L.CATEGORY_CHAT = "Chat"
L.CATEGORY_INTERFACE = "Interface"
L.CATEGORY_ITEMS = "Items"
L.CATEGORY_MAP = "Map"
L.CATEGORY_QUESTS = "Quests"
L.CATEGORY_SYSTEM = "System"
L.CATEGORY_UNITS = "Units" -- unit frames and nameplates
L.CATEGORY_OTHER = "Other"
L.CATEGORY_DEVELOPER = "Developer" -- tools for finding what's wrong (CPU Profiler, Taint Watcher), listed last
-- What's in each group, in a few words: a tab's tooltip, and beside the group's name on Home.
L.GROUP_BLURB_INTERFACE = "Bars, windows, and what's on screen"
L.GROUP_BLURB_UNITS = "Unit frames, nameplates, and unit tooltips"
L.GROUP_BLURB_ITEMS = "Bags, loot, vendors, and the auction house"
L.GROUP_BLURB_MAP = "World map, minimap, and getting around"
L.GROUP_BLURB_QUESTS = "The tracker, the log, and quest givers"
L.GROUP_BLURB_CHAT = "Chat windows, messages, and invites"
L.GROUP_BLURB_CHARACTER = "Your gear, spells, and professions"
L.GROUP_BLURB_SYSTEM = "Forever++ itself and the game client"
L.GROUP_BLURB_DEVELOPER = "Tools for finding what's wrong"
L.DEBUG = "Debug"
L.SETTINGS_AFTER_COMBAT = "Settings open after combat."
L.ABOUT = "About" -- the page with the version, links, credits, and commands
-- What a greyed-out option needs (`needs`), in red in its tooltip: an addon's or module's name
L.SETTINGS_NEEDS_ADDON = "Needs the %s addon."
L.SETTINGS_NEEDS_MODULE = "Needs the %s module turned on."
L.SETTINGS_NEEDS_CLIENT = "This version of the game doesn't have what it needs."
L.SETTINGS_NEEDS_LANGUAGE = "Not in your game's language: only the game's own font has all its letters."
L.SETTINGS_NEEDS_CLASS = "Your class doesn't have this."
-- A notice on a module whose Blizzard frame the controller interface hides (ns.Gamepad.HidesNotice).
L.SETTINGS_CONTROLLER_HIDDEN = "Does nothing with the controller interface."
L.SETTINGS_CONTROLLER_HIDDEN_DESC = "The controller interface hides what this changes and shows "
    .. "its own in its place, so this does nothing while it's on."
-- And on one that needs a mouse, a held key, or a window its cursor can't reach (LimitedNotice).
L.SETTINGS_CONTROLLER_LIMITED = "Limited with the controller interface."
L.SETTINGS_CONTROLLER_LIMITED_DESC = "Some or all of this needs a mouse click, a drag, a held key, "
    .. "or a window the controller's cursor can't reach, and does nothing while the controller "
    .. "interface is on."
-- An option XP Bar Text and Reputation Bar Text share (Lib/StatusBars.lua)
L.STATUSBARS_SOLID = "Solid Bar"
L.STATUSBARS_SOLID_DESC = "Take the divider lines off the bar, so it's one solid bar."
-- The tooltip of the padlock in a locked module's checkbox's place
L.SETTINGS_LOCKED ="Turned off and locked: the game broke what this module does. Its settings say more."
L.SETTINGS_OPTIONS = "Options" -- the header over its options
L.SETTINGS_NO_OPTIONS = "This module has no options."
L.SETTINGS_CONFLICT_GO = "Go to %s" -- an option's name
-- A module's preview on its Settings page (Lib/Previews.lua): a sample bag or action bar that the
-- module draws on, and the states a sample can be shown in.
L.PREVIEW_TITLE = "Preview" -- the header over it
L.PREVIEW_DESC = "A sample with made-up content, drawn as your settings are now. Your own interface stays as it is."
L.PREVIEW_COMPARE = "Hold to Compare" -- a button
L.PREVIEW_COMPARE_DESC = "Hold to see the sample without Forever++."
L.PREVIEW_EXAMPLE = "Example in chat:" -- over a line with made-up numbers: what a module that acts by itself says in chat
L.PREVIEW_RANGE = "Out of Range" -- a checkbox: the sample target is too far away
L.PREVIEW_MANA = "Out of Mana" -- a checkbox: the sample spell costs more mana than you have
L.PREVIEW_COOLDOWN = "On Cooldown" -- a checkbox: the sample spells are on cooldown
L.PREVIEW_MACRO = "Buff" -- a made-up macro's name on a sample action button, as a player might name one
-- the tooltip of a preview that is a real tooltip, in place of PREVIEW_DESC
L.PREVIEW_LIVE_DESC = "A real tooltip, drawn as your settings are now."
L.PREVIEW_TARGET = "Your Target" -- a checkbox: the tooltip is your target's while you have one, else your own
L.PREVIEW_MOUSEOVER = "Mouse Over" -- a checkbox: the mouse is over one of the sample nameplates
L.PREVIEW_OTHER_TAB = "Another Tab in Front" -- a checkbox: the sample chat window is shown with a tab other than General selected
-- the names on the sample nameplates, each the kind of enemy it stands for
L.PREVIEW_PLATE_QUEST = "Quest Mob"
L.PREVIEW_PLATE_ENEMY = "Enemy"
L.PREVIEW_PLATE_CASTER = "Caster"
L.PREVIEW_PLATE_ELITE = "Elite"
L.PREVIEW_PLATE_RARE = "Rare"
L.PREVIEW_PLATE_BOSS = "Boss"
-- and the friendly ones: a player at full health, a player who has lost health, and an NPC
L.PREVIEW_PLATE_PLAYER = "Player"
L.PREVIEW_PLATE_HURT = "Hurt Player"
L.PREVIEW_PLATE_NPC = "Friendly NPC"
L.PREVIEW_COMBAT = "In Combat" -- a checkbox: the sample is shown as it looks while you're in combat
L.PREVIEW_FULL = "Full Health and Mana" -- a checkbox: the sample player has lost no health or mana
L.PREVIEW_DUNGEON = "In a Dungeon" -- a checkbox: the sample is shown as it looks inside a dungeon
L.PREVIEW_AFTER_WHILE = "After a While" -- a checkbox: the sample chat is shown once nothing new has been said for a while, when its lines fade out
L.PREVIEW_SHIFT_HELD = "Shift Held" -- a checkbox: the sample world map is shown as with the Shift key held down (its icons' tooltips show more)
L.PREVIEW_DETAIL_HELD = "Detail Key Held" -- a checkbox: the sample world map is shown as with Zone Info's Detail Key held down (L.ZONEINFO_DETAIL_KEY)
L.PREVIEW_STANCE_BAR = "Stance Bar" -- a box on a sketch of the screen: where Blizzard's stance bar (stances, forms, auras) sits
-- the sample quest tracker's quests, made up, and their objectives as the tracker writes them
L.PREVIEW_QUEST_1 = "Wolves at the Door"
L.PREVIEW_QUEST_1_A = "%d/%d Wolves slain"
L.PREVIEW_QUEST_1_B = "%d/%d Wolf Pelts"
L.PREVIEW_QUEST_2 = "The Lost Shipment"
L.PREVIEW_QUEST_2_A = "%d/%d Crates recovered"
L.PREVIEW_QUEST_3 = "A Letter to Deliver"
L.PREVIEW_QUEST_4 = "Clearing the Mine"
L.PREVIEW_QUEST_4_A = "%d/%d Kobolds slain"
-- more made-up quests, on the sample world map: one to do again, a profession's, a dungeon's, and
-- an easy one
L.PREVIEW_QUEST_5 = "More Bread for the Inn"
L.PREVIEW_QUEST_6 = "Herbs for the Healer"
L.PREVIEW_QUEST_7 = "Trouble Below"
L.PREVIEW_QUEST_8 = "A Lost Ring"
-- Where something sits, the choices of every corner, side, or position dropdown (a mark's Corner,
-- Bag Slot Counter's Text Position, a recipe icon's place, Zone Info's panel, the Minimap Button's
-- menu side), so each place reads the same.
L.POSITION_TOPLEFT = "Top Left"
L.POSITION_TOPRIGHT = "Top Right"
L.POSITION_BOTTOMLEFT = "Bottom Left"
L.POSITION_BOTTOMRIGHT = "Bottom Right"
L.POSITION_TOP = "Top"
L.POSITION_BOTTOM = "Bottom"
L.POSITION_LEFT = "Left" -- a side, not a direction
L.POSITION_RIGHT = "Right"
L.POSITION_CENTER = "Center"
L.POSITION_BEFORE_NAME = "Before Name"
L.POSITION_AFTER_NAME = "After Name"
L.POSITION_DEFAULT = "Default Spot" -- where the game itself puts it
L.POSITION_RESET = "Reset" -- a button that puts something the player moved back where it starts
-- Gray rows atop a module, the same words wherever they're true
L.NOTICE_OUT_OF_COMBAT = "Works only out of combat."
L.NOTICE_WAITS_COMBAT = "Waits for combat to end."
-- A mark on an item or action button icon (Lib/ItemButtons.lua): its corner, size, and padding,
-- the same in every module that has one.
L.ICONMARK_CORNER = "Corner"
L.ICONMARK_PIXELS = "%d px" -- a size or padding slider's value
L.ICONMARK_SIZE_DESC = "How big the mark is on a full-size icon. Smaller icons, such as the auction "
    .. "house's, get it smaller."
L.ICONMARK_PADDING = "Padding"
L.ICONMARK_PADDING_DESC = "How far in from its corner the mark sits: at 2, a mark in the top left "
    .. "moves 2 pixels right and 2 down."
-- Under a mark's Corner option while Upgrade Arrows has an arrow in the same corner
L.ICONMARK_CONFLICT_ARROW = "Upgrade Arrows puts its arrow in this corner too, so the two "
    .. "overlap. Pick another corner for one of them."
L.ICONMARK_CONFLICT_DOWN = "Upgrade Arrows puts its downgrade arrow in this corner too, so the "
    .. "two overlap. Pick another corner for one of them."
L.ICONMARK_SECTION_SHOW ="Show On" -- the header over the places a module marks items in
L.ICONMARK_SECTION_MARK = "Mark" -- the header over a mark's look: its corner, size, and padding
L.ICONMARK_PLACE_BAGS = "Bags"
L.ICONMARK_PLACE_BANK = "Bank" -- [game: BANK]
L.ICONMARK_PLACE_MERCHANT = "Merchants"
L.ICONMARK_PLACE_AUCTION = "Auction House"
L.ICONMARK_PLACE_LOOT = "Loot"
L.ICONMARK_PLACE_MAIL = "Mail" -- [game: BUTTON_LAG_MAIL]
L.ICONMARK_PLACE_QUESTS = "Quest Rewards"
L.ICONMARK_PLACE_JOURNAL = "DungeonJournal" -- the addon's name
L.ICONMARK_PLACE_JOURNAL_DESC = "On the loot lists of the DungeonJournal addon."
L.ICONMARK_PLACE_POLESTAR = "Polestar" -- the addon's name
L.ICONMARK_PLACE_POLESTAR_DESC = "On the items in the Polestar addon's window: a guide's rewards, a dungeon's quest rewards and boss drops, and the item Lookup shows."
L.SETTINGS_TURN_ON = "Turn On" -- the button on a "Blizzard's ... is off" row
L.SETTINGS_RESET = "Reset to Default" -- the arrow at the end of an option's row while it's changed
L.SETTINGS_RESET_TO = "Default: %s" -- what the option goes back to
L.SETTINGS_RESET_PAIR = "%s, %s" -- a checkbox's default, then its slider's, in one row
L.SETTINGS_CHECKED = "Checked" -- a checkbox's default
L.SETTINGS_UNCHECKED = "Unchecked"
L.COLOR_CUSTOM_PICK = "Custom..." -- a color dropdown's last entry, which opens the color picker
L.COLOR_CUSTOM = "Custom" -- that entry, and the dropdown, once the player picked a color of their own
L.SETTINGS_NO_MATCH = "Nothing matches \"%s\"." -- the search text
L.SETTINGS_MORE_RESULTS = "and %d more" -- under a search's results: how many more it found than it lists
-- The Settings page: a tab per group, a module's head, and its parts
L.SETTINGS_GROUP_COUNT = "Modules on: %d of %d" -- in a group tab's tooltip
L.SETTINGS_PARTS_ON = "%d of %d on" -- beside a module's title: how many of its parts are on
L.SETTINGS_OPTION_COUNT = { "%d option", "%d options" } -- at the end of a part's row
L.SETTINGS_MATCH_COUNT = { "%d match", "%d matches" } -- on a module's bar in a search's results: how many of its parts and options were found
L.SETTINGS_OPEN_PAGE = "Open Page" -- a button: opens the module's own page (CPU Profiler's, Debug's)
L.SETTINGS_OPEN = "Open" -- a button beside the name of a part's own page
L.SETTINGS_EXAMPLES = "Examples" -- a checkbox in a module's head: shows or hides every module's previews and chat examples
L.SETTINGS_EXAMPLES_DESC = "Show a preview of what each module changes, and what it says in chat, on every module's page."
-- The Settings page's tab of every module's page of its own (stat weights, Gathering Map, the
-- developer tools), after the groups' tabs
L.SETTINGS_TOOLS = "Tools"
L.SETTINGS_TOOLS_BLURB = "Every page of its own a module has, in one place" -- the tab's tooltip
L.SETTINGS_TOOL_NEEDS = "To open this page, turn on %s." -- a module's name, or "Module > Part"
-- The two places the Settings page is drawn: a window of our own, and the game's options.
L.SETTINGS_MODULE_DEFAULTS_ASK = "Reset this module's options to their defaults?\n\n%s" -- the module's name
-- The states the Settings page's search can be narrowed to
L.SETTINGS_STATE_ALL = "All"
L.SETTINGS_STATE_ON = "On"
L.SETTINGS_STATE_OFF = "Off"
L.SETTINGS_STATE_CHANGED = "Changed"
L.SETTINGS_STATE_NEW = "New"
-- The section headers on the Debug module's page, in the order they show. Modules put
-- their debug options and buttons in one with `section`.
-- [english]
L.DEBUG_SECTION_NEW = "What's New"
L.DEBUG_SECTION_DIAGNOSTICS = "Diagnostics"
L.DEBUG_SECTION_TOOLS = "Tools"
L.DEBUG_SECTION_PREVIEWS = "Previews"
L.DEBUG_SECTION_LAYOUT = "Layout"
L.DEBUG_SECTION_LOGGING = "Logging"
-- The Debug module's own buttons: Reset Seen Version and Reset Welcome in What's New, Copy Debug
-- Info and Print Module Events in Diagnostics, Reload UI in Tools
L.DEBUG_RESET_SEEN = "Reset Seen Version"
L.DEBUG_RESET_SEEN_BUTTON = "Reset"
L.DEBUG_RESET_SEEN_DESC = "Forget that you've seen this version, as if you just updated from the "
    .. "release before it, and open the Settings page the way a player updating would see it. Its tags go "
    .. "once you leave the page."
L.DEBUG_RESET_WELCOME = "Reset Welcome"
L.DEBUG_RESET_WELCOME_BUTTON = "Reset"
L.DEBUG_RESET_WELCOME_DESC = "Show the welcome again as on a fresh install: the NEW tag on the "
    .. "Minimap Button, which opens the About page once. Keeps all your settings."
L.DEBUG_RESET_WELCOME_DONE = "The welcome shows again. Click the Minimap Button to see it."
L.DEBUG_INFO = "Copy Debug Info"
L.DEBUG_INFO_BUTTON = "Copy"
L.DEBUG_INFO_DESC = "Show one line to copy into a bug report: the Forever++ version, the client "
    .. "build, and the modules that are on."
L.DEBUG_INFO_PROMPT = "Press Ctrl+C to copy the debug info."
-- Forever++ version, game version, build, interface, locale, module count, module names
L.DEBUG_INFO_LINE = "Forever++ %s | Client %s (%s), interface %s, %s | Modules on (%d): %s"
L.DEBUG_EVENTS = "Print Module Events"
L.DEBUG_EVENTS_BUTTON = "Print"
L.DEBUG_EVENTS_DESC = "Print in chat the events each module listens to and how many hooks it has "
    .. "made, to check that a module that's off listens to nothing. Hooks stay once made but do "
    .. "nothing while their module is off."
L.DEBUG_EVENTS_LINE = "%s (%s): %d events: %s; %d hooks" -- module title, On/Off, count, names, hooks
L.DEBUG_EVENTS_CLEAN = "No module that's off is listening to events."
L.DEBUG_EVENTS_LEAKS = "%d modules are off but still listening to events (in red)."
L.DEBUG_RELOAD = "Reload UI"
L.DEBUG_RELOAD_BUTTON = "Reload"
L.DEBUG_RELOAD_DESC = "Reload the interface, like /rl, to load changes to the addon's files."
-- [/english]

-- Settings: the Profiles page
L.PROFILES = "Profiles"
L.PROFILES_USES = "%s Uses" -- a character's name, before the dropdown of its profile
L.PROFILES_USES_TITLE = "This Character's Profile"
L.PROFILES_USES_DESC = "The profile %s uses. What you change in Forever++ saves to it, for every "
    .. "character that uses it." -- character
L.PROFILES_NEW_CHARACTERS = "New Characters Use"
L.PROFILES_NEW_CHARACTERS_DESC = "The profile a character starts on the first time it logs in."
L.PROFILES_NEW = "New Profile"
L.PROFILES_NEW_DESC = "Make a profile, as a copy of the one selected, from the defaults, or from %s." -- a preset's name, or PRESETS_A_PRESET
L.PROFILES_NEW_ASK = "Name the new profile."
L.PROFILES_NEW_FROM = "Make %s as a copy of %s, from the defaults, or from %s?" -- new name, selected profile, a preset's name or PRESETS_A_PRESET
L.PROFILES_PRESET = "Based On" -- beside the dropdown of the preset a profile follows
L.PROFILES_PRESET_NONE = "None" -- a profile based on no preset
L.PROFILES_PRESET_DESC = "The preset %s follows for every setting you haven't changed. None keeps "
    .. "its settings as they are now and stops following one." -- profile
L.PROFILES_PRESET_AFTER_COMBAT = "Changing what %s is based on once combat ends." -- profile
L.PRESETS_A_PRESET = "a preset" -- in PROFILES_NEW_DESC and PROFILES_NEW_FROM, with more than one
L.PRESETS_MORE = "Presets..." -- a popup button that opens a menu of every preset
L.PRESETS_NO_SUCH = "No preset called %s." -- what was asked for
L.PRESETS_DEVELOPER_DESC = "The defaults with the modules and options the developer uses on top."
L.PRESETS_OFF = "All Modules Off" -- a preset: every module off, beside Recommended Defaults
L.PRESETS_OFF_DESC = "Every module off. Forever++ changes nothing until you turn modules on."
-- The one popup a fresh install shows, above its buttons All Modules Off, Recommended Defaults, and
-- Presets...
L.PRESETS_WELCOME = "Welcome to Forever++. Recommended Defaults change some of Blizzard's own chat, "
    .. "tooltips, buffs, and unit frames, and may overlap a UI replacement such as ElvUI."
L.PROFILES_COPY_OF = "Copy of %s" -- a profile
L.PROFILES_FROM_DEFAULTS = "From Defaults"
L.PROFILES_IN_USE = "In use by this character"
L.PROFILES_SUMMARY = "%d modules on, %d settings changed from their defaults."
L.PROFILES_USED_BY = "Used by %s." -- character names
L.PROFILES_UNUSED = "No character uses it."
L.PROFILES_USE = "Use on This Character"
L.PROFILES_USE_DESC = "Switches %s to %s right away, with no reload." -- character, profile
L.PROFILES_RENAME = "Rename"
L.PROFILES_RENAME_DESC = "Give %s another name." -- profile
L.PROFILES_RENAME_ASK = "Rename %s to:" -- profile
L.PROFILES_DELETE = "Delete"
L.PROFILES_DELETE_DESC = "Delete %s. Characters using it go back to Default." -- profile
L.PROFILES_DELETE_ASK = "Delete %s? Characters using it go back to Default." -- profile
L.PROFILES_CHARACTERS_HEADER = "Characters"
L.PROFILES_CHARACTER_LINE = "Level %d %s" -- level, class
L.PROFILES_THIS_CHARACTER = "this character"
L.PROFILES_USES_OTHER = "uses %s" -- the profile another character uses
L.PROFILES_CHECK_DESC = "Check to have %s use %s." -- character, profile
L.PROFILES_UNCHECK_DESC = "Uncheck to put %s back on Default." -- character
L.PROFILES_ON_DEFAULT_DESC = "Every character uses a profile. To move %s off Default, check it on "
    .. "another profile." -- character
L.PROFILES_FORGET_HINT = "Right-click to forget this character."
L.PROFILES_FORGET_ASK = "Forget %s? It leaves this list until it logs in again." -- character
L.PROFILES_NOTE = "A profile is which modules are on, their settings, where you put Forever++'s "
    .. "frames in Edit Mode and windows with Movable Windows, and the Minimap Button's quick toggles. "
    .. "Auction prices, gathering nodes, players seen, and what each character keeps of its own, "
    .. "such as talent plans, aren't part of it."
L.PROFILES_SHARE = "Share"
L.PROFILES_EXPORT = "Export"
L.PROFILES_EXPORT_DESC = "Show %s as a line of text to copy, to share or keep." -- profile
L.PROFILES_EXPORT_ASK = "%s as text. Copy it with Ctrl+C and send it to someone, or keep it as a "
    .. "backup." -- profile
L.PROFILES_IMPORT = "Import"
L.PROFILES_IMPORT_DESC = "Paste a profile someone exported, as a new profile or over %s." -- profile
L.PROFILES_IMPORT_ASK = "Paste a profile someone exported, with Ctrl+V."
-- What the pasted text holds: name, Forever++ version, modules on, settings changed
L.PROFILES_IMPORT_FOUND = "%s, made with Forever++ %s.\n%d modules on, %d settings changed from "
    .. "their defaults."
L.PROFILES_IMPORT_NEW = "Import as New"
L.PROFILES_IMPORT_REPLACE = "Replace %s" -- the selected profile
L.PROFILES_IMPORT_BAD = "That isn't a Forever++ profile. Copy the whole line and paste it again."
L.PROFILES_IMPORT_CANT = "This client can't read compressed profiles."
L.PROFILES_IMPORT_NEWER = "That profile is from a newer Forever++. Update to import it."
L.PROFILES_IMPORTED = "Imported Profile" -- the name of an import whose own name is empty
L.PROFILES_IMPORT_DONE = "Imported %s." -- profile
L.PROFILES_MODULES_NOTE = "Profile: %s" -- beside the Modules page's title, with more than one
L.DEFAULTS_ASK_PROFILE = "Put the %s profile's Forever++ settings back to defaults? Every character "
    .. "using it changes too." -- profile

-- Lib/Characters.lua: this account's characters, for Item Count's Other Characters and
-- Currency Bar's All Characters
L.CHARACTERS_FORGET = "Forget Character"
L.CHARACTERS_FORGET_BUTTON = "Forget"
L.CHARACTERS_FORGET_DESC = "Pick one of your other characters, such as one you deleted, to stop "
    .. "showing its gold and items. It comes back if it logs in again."
L.CHARACTERS_FORGET_ASK = "Forget %s? Its gold and items stop showing until it logs in again." -- character
L.CHARACTERS_NONE = "No other characters are remembered yet. Log in on each one to add it."
L.CHARACTERS_OTHER_REALM = "%s (%s)" -- a character's name, its realm

-- Settings: Changelog page. The notes themselves are in Changelog.lua.
L.CHANGELOG = "Changelog"
L.CHANGELOG_RELEASE = "%s (%s)" -- version, date
L.CHANGELOG_UNRELEASED = "Unreleased"
L.CHANGELOG_SEARCH = "Search changes" -- gray text in the Changelog page's empty search box
L.CHANGELOG_BY_MODULE = "By Module" -- checkbox that groups a release's notes under their modules
L.CHANGELOG_GENERAL = "General" -- heading, with By Module on, for notes about no one module
L.CHANGELOG_NO_MATCH ="No changes match \"%s\"." -- the search text
L.CHANGELOG_CHANGES = { "%d change", "%d changes" } -- how many entries a release has
L.CHANGELOG_ADDED = "Added"
L.CHANGELOG_CHANGED = "Changed"
L.CHANGELOG_FIXED = "Fixed"
L.CHANGELOG_REMOVED = "Removed"
L.CHANGELOG_CONTROLLER = "Controller Interface"
L.CHANGELOG_SETTINGS = "Settings"
L.CHANGELOG_COMMANDS = "Commands"

-- Settings: the About page
L.HOME_TAGLINE = "Small additions and changes to the default UI for WoW Forever."
L.HOME_DEFAULTS = "Defaults"
-- The popup of the Defaults button at the top right of the Modules, Changelog, and About pages
L.DEFAULTS_ASK = "Put all Forever++ settings back to defaults? The rest of the game's settings stay "
    .. "as they are."
L.DEFAULTS_DEVELOPER = "Developer's Defaults"
L.DEFAULTS_RECOMMENDED = "Recommended Defaults"
L.DEFAULTS_RECOMMENDED_DESC = "The modules most players want. A few change Blizzard's own chat, "
    .. "tooltips, buffs, and unit frames, and may overlap a UI replacement such as ElvUI or a unit "
    .. "frame addon."
L.HOME_MODULES_ON = "%d of %d modules on" -- on, total
L.HOME_GAME_BUILD = "Game %s (%s)" -- version, build
-- The Language dropdown on the About page. A language's own name is never translated (Core.lua).
L.LANGUAGE = "Language"
L.LANGUAGE_CLIENT = "Game Client: %s" -- the client's language, as the dropdown names it
L.LANGUAGE_DESC = "The language Forever++'s text is in. Game Client follows the game's own language. "
    .. "A change reloads the interface."
L.LANGUAGE_WARNING = "A language the game isn't in may not draw everywhere: its letters can show as "
    .. "boxes, and the game's own words in Forever++ stay English."
L.LANGUAGE_RELOAD = "Show Forever++ in %s? This reloads the interface." -- the language's name
L.HOME_LINKS = "Links"
L.HOME_LINK_CURSEFORGE = "CurseForge"
L.HOME_LINK_WAGO = "Wago"
L.HOME_LINK_SOURCE = "Source"
L.HOME_LINK_RELEASES = "Releases"
L.HOME_LINK_BUG = "Report a Bug"
L.HOME_LINK_REQUEST = "Request"
L.HOME_LINK_HINT = "Click one for its link to copy."
L.HOME_COPY = "Press Ctrl+C to copy the link."
L.HOME_CREDITS = "Credits"
L.HOME_AUTHOR = "Author"
L.HOME_FIXES = "Bug fixes" -- what someone in the credits added
L.HOME_RUSSIAN = "Russian translation" -- what someone in the credits added
L.HOME_TESTING = "Bug reports and testing" -- what someone in the credits added
L.HOME_EVERYONE = "Everyone" -- the last name in the credits: the players
L.HOME_EVERYONE_THANKS = "Thank you for the constant bug reports, requests, and feedback."
L.HOME_WORKS_WITH = "Works With"
L.HOME_QUEST_DATA ="Quest data for %s" -- the modules that read QuestieDB
L.HOME_SUPPORT = "Extra support in %s" -- the module or option another addon adds to
L.HOME_COMMANDS = "Commands"
L.HOME_COMMANDS_GENERAL = "General" -- the commands no one module owns
L.HOME_COMMANDS_SEARCH = "Search"
L.HOME_COMMANDS_HINT = "<Click to type a command in chat>"

-- Edit Mode dialog for our own frames (Lib/EditMode.lua)
L.EDITMODE_SCALE = "Scale"
L.EDITMODE_SCALE_DESC = "How big it is on the screen, the same as its Scale in Edit Mode." -- a frame's Scale on its Settings page
L.EDITMODE_SECTION = "Frame" -- the section with a frame's scale, layout, and look on its Settings page
-- Section headers more than one module's options sit under, on its Settings page
L.SECTION_TOOLTIPS = "Tooltips" -- what the module adds to tooltips
L.SECTION_TEXT = "Text" -- the look of the module's text
L.SECTION_ICONS = "Icons" -- the look of the module's icons
L.SECTION_MINIMAP = "Minimap" -- what the module shows on the minimap
L.SECTION_WORLDMAP = "World Map" -- [game: WORLDMAP_BUTTON]
L.SECTION_CHAT = "Chat" -- what the module says in chat
L.SECTION_NAMECOLORS = "Name Colors" -- which color names are drawn in, and for whom
L.SECTION_BAR_TOOLTIP = "Bar and Tooltip" -- how a status bar of the game's is drawn, and its tooltip
L.SECTION_MORE_LINES = "More Lines" -- tooltip lines with no options of their own, each one checkbox
-- A checkbox that swaps what a click and a right click on a button of ours do (Quest Tracker's
-- header buttons, the Minimap Button)
L.SWAP_CLICKS = "Swap Click and Right Click"
L.EDITMODE_CLICK_TO_EDIT = "Click To Edit" -- [game: HUD_EDIT_MODE_INSTRUCTIONS_CLICK_TO_EDIT]
L.EDITMODE_RESET_POSITION = "Reset To Default Position" -- [game: HUD_EDIT_MODE_RESET_POSITION]

-- The gray row on a module another addon adds (Lib/Plugins.lua)
L.PLUGIN_NOTICE = "Added by another addon."
L.PLUGIN_NOTICE_ADDON = "Added by the %s addon." -- the addon's folder name
L.PLUGIN_NOTICE_DESC = "This module isn't part of Forever++: another addon adds it here. Tell "
    .. "that addon's author about problems with it."
-- Gray rows on a module that reads the QuestieDB addon's data (Lib/QuestieDB.lua)
L.QUESTIEDB_NEEDED = "Needs the QuestieDB addon."
L.QUESTIEDB_NEEDED_DESC = "Its quest, creature, item, and object data come from QuestieDB, a "
    .. "separate addon. Download and install it, turn it on in the AddOns list, and reload. "
    .. "Until then this module can't be turned on."
L.QUESTIEDB_LOCKED = "Locked: this module needs the QuestieDB addon. Download it and reload."
L.QUESTIEDB_PROBLEM = "This version of QuestieDB doesn't fit Forever++."
L.QUESTIEDB_PROBLEM_DESC = "QuestieDB is on, but it doesn't answer the way Forever++ reads it. "
    .. "Update whichever of the two is older."
L.QUESTIEDB_UNUSED = "QuestieDB is turned off in Compatible Addons."
L.QUESTIEDB_UNUSED_DESC = "QuestieDB is installed, but Compatible Addons or its QuestieDB part is off, "
    .. "so nothing is read from it."
