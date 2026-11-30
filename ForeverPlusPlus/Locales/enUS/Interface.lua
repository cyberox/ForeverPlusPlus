-- English text for the interface modules. Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- Tooltips
L.TOOLTIPS_TITLE = "Tooltips"
L.TOOLTIPS_DESC = "Color unit and item tooltips: borders and names by class, reaction, or "
    .. "quality, with colored guild, level, and class, player titles, and who a unit is targeting."
L.TOOLTIPS_COLOR_CLASS = "Class (Reaction for NPCs)"
L.TOOLTIPS_COLOR_REACTION = "Reaction"
L.TOOLTIPS_COLOR_OFF = "Blizzard Default"
L.TOOLTIPS_SECTION_BORDERS = "Borders"
L.TOOLTIPS_SECTION_TEXT = "Text Colors"
L.TOOLTIPS_SECTION_LINES = "Extra Lines"
L.TOOLTIPS_BORDER = "Unit Border Color"
L.TOOLTIPS_BORDER_DESC = "Color the border of player and NPC tooltips by class, or by whether "
    .. "they're hostile, neutral, or friendly."
L.TOOLTIPS_ITEM_BORDER = "Item Quality Border"
L.TOOLTIPS_ITEM_BORDER_DESC = "Color the border of item tooltips by the item's quality."
L.TOOLTIPS_NAME_COLOR = "Name Color"
L.TOOLTIPS_NAME_COLOR_DESC = "Color the name in player and NPC tooltips by class, or by whether "
    .. "they're hostile, neutral, or friendly. Item names already show their quality."
L.TOOLTIPS_GUILD_COLOR = "Guild Name Color"
L.TOOLTIPS_GUILD_COLOR_DESC = "Color a player's <Guild> line: your own guild in the green "
    .. "of guild chat, and optionally other guilds gray."
L.TOOLTIPS_GUILD_COLOR_MINE = "Your Guild Green"
L.TOOLTIPS_GUILD_COLOR_ALL = "Your Guild Green, Others Gray"
L.TOOLTIPS_LEVEL_COLOR = "Level Color"
L.TOOLTIPS_LEVEL_COLOR_DESC = "Color the level by how hard the unit is for you, as quest levels "
    .. "are colored."
L.TOOLTIPS_CLASS_COLOR = "Class Name Color"
L.TOOLTIPS_CLASS_COLOR_DESC = "Color a player's class name in its class color."
L.TOOLTIPS_FACTION_COLOR = "Faction Color"
L.TOOLTIPS_FACTION_COLOR_DESC = "Color the Horde or Alliance line on a unit red or blue, as on the world map."
L.TOOLTIPS_FRIENDS = "Friends List" -- [game: FRIENDS_LIST]
L.TOOLTIPS_FRIENDS_DESC = "Color a friend's tooltip in the friends list the same way: their "
    .. "character's name, level, class, and side, as the options above are set."
L.TOOLTIPS_PLAYER_TITLE = "Player Titles" -- [game: SHOW_PLAYER_TITLES]
L.TOOLTIPS_PLAYER_TITLE_DESC = "Show a player's title with their name."
L.TOOLTIPS_TARGET = "Target"
L.TOOLTIPS_TARGET_DESC = "Add a line with who the unit is targeting, colored by class or "
    .. "reaction, or \"You\" in red when it's you."
L.TOOLTIPS_DROP_CHANCE = "Quest Item Drop Chance"
L.TOOLTIPS_DROP_CHANCE_DESC = "Show the chance a creature drops a quest's item after its line on "
    .. "the creature's tooltip, like \"0/1 Intact Hailstrider Beak (35%)\". The chances are the "
    .. "QuestieDB addon's, from Classic, so treat them as an estimate. A quest that's new to "
    .. "Forever, or an item QuestieDB has no chance for, shows none."
L.TOOLTIPS_DROP_CHANCE_FORMAT = "(%s%%)"
L.TOOLTIPS_TARGET_LINE = "Target:"
L.TOOLTIPS_TARGET_YOU = "You"
L.TOOLTIPS_ITEM_LEVEL = "Item Level" -- [game: STAT_AVERAGE_ITEM_LEVEL]
L.TOOLTIPS_ITEM_LEVEL_DESC = "Add a line with a player's average item level. For another player "
    .. "the game is asked when you point at them, out of combat and close by, and the answer is "
    .. "kept for a few minutes, so the line shows a moment after the tooltip."
L.TOOLTIPS_ITEM_LEVEL_COLOR = "Color by Gear Quality"
L.TOOLTIPS_ITEM_LEVEL_COLOR_DESC = "Color the item level like an item of the quality most of their "
    .. "gear is: purple for mostly epic gear, blue for mostly rare."
L.TOOLTIPS_SPEC = "Specialization" -- [game: SPECIALIZATION]
L.TOOLTIPS_SPEC_DESC = "Add a line with a player's specialization: the talent tree they've spent "
    .. "the most points in. Another player's talents are asked for as their item level is."
L.TOOLTIPS_SPEC_TEXT = "Specialization Text"
L.TOOLTIPS_SPEC_TEXT_DESC = "What the specialization line shows: the tree's name with the points "
    .. "in each tree, in the trees' order, as \"Enhancement (17/26/8)\", the name alone, the "
    .. "tree's icon with the points, or the points alone. The name is the game's, so it's never "
    .. "cut short."
L.TOOLTIPS_SPEC_TEXT_BOTH = "Name and Points"
L.TOOLTIPS_SPEC_TEXT_NAME = "Name"
L.TOOLTIPS_SPEC_TEXT_ICON = "Icon and Points"
L.TOOLTIPS_SPEC_TEXT_POINTS = "Points"
-- [quotes: STAT_AVERAGE_ITEM_LEVEL]
L.TOOLTIPS_ITEM_LEVEL_LINE = "Item Level:"
-- [quotes: SPECIALIZATION]
L.TOOLTIPS_SPEC_LINE = "Specialization:"
-- Short Labels' forms of the two lines above: the shortest a player of the language reads at a
-- glance, or the same as above where there's none.
L.TOOLTIPS_ITEM_LEVEL_SHORT = "iLvl:"
L.TOOLTIPS_SPEC_SHORT = "Spec:"
L.TOOLTIPS_LINE_INLINE = "%s %s" -- label, value: a line with Alignment set to After the Label
L.TOOLTIPS_SECTION_TIDY = "Tidy"
L.TOOLTIPS_NAME_ICON = "Icon by Name"
L.TOOLTIPS_NAME_ICON_DESC = "Show an icon before the name in the tooltip of an item, toy, spell, "
    .. "buff, mount, or companion pet, and of a macro that shows one."
L.TOOLTIPS_LEVEL_LINE = "Level Line"
-- [quotes: PLAYER]
L.TOOLTIPS_LEVEL_LINE_DESC = "How a player's level line reads. Without (Player) leaves "
    .. "\"(Player)\" off it, and With Class also puts their class in it, in place of the line "
    .. "with their class alone: \"Level 52 Gnome Mage\". In combat, when the game hides a "
    .. "player's lines from addons, it stays as the game writes it."
L.TOOLTIPS_LEVEL_LINE_GAME = "As the Game Writes It"
-- [quotes: PLAYER]
L.TOOLTIPS_LEVEL_LINE_RACE = "Without (Player)"
L.TOOLTIPS_LEVEL_LINE_CLASS = "With Class"
L.TOOLTIPS_SIDE_ICON = "Side Icon by Name"
L.TOOLTIPS_SIDE_ICON_DESC = "Show a player's side as the Alliance or Horde emblem after their "
    .. "name, the one by your portrait while PvP is on, in place of the line that names it. In "
    .. "combat, when the game hides a player's lines from addons, the line stays."
L.TOOLTIPS_HIDE_CLASS = "Hide Class Line"
L.TOOLTIPS_HIDE_CLASS_DESC = "Leave the line with a player's class off their tooltip. With Name "
    .. "Color set by class, their name still shows it. In combat, when the game hides a player's "
    .. "lines from addons, the line stays."
L.TOOLTIPS_HIDE_CLASS_CONFLICT = "With this on, Level Line's With Class leaves the class out too."
L.TOOLTIPS_CLASS_SIDE_CONFLICT ="With this on, Class and Side on One Row has no class and side "
    .. "rows to join."
L.TOOLTIPS_CLASS_SIDE = "Class and Side on One Row"
L.TOOLTIPS_CLASS_SIDE_DESC = "Put a player's class and their side (Alliance or Horde) on one "
    .. "row, the class at the left and the side at the right, in place of two rows. In combat, "
    .. "when the game hides a player's lines from addons, they stay as two."
L.TOOLTIPS_SHORT_LABELS = "Short Labels"
L.TOOLTIPS_SHORT_LABELS_DESC = "Write the labels of the item level and specialization lines short, "
    .. "as \"iLvl:\" and \"Spec:\", so the tooltip is narrower."
L.TOOLTIPS_LINE_ALIGN = "Alignment"
L.TOOLTIPS_LINE_ALIGN_DESC = "Where the value of the target, item level, and specialization lines "
    .. "goes: at the tooltip's right edge, or right after the label, which leaves out the gap "
    .. "between them and makes the tooltip narrower."
L.TOOLTIPS_LINE_ALIGN_RIGHT = "Right Edge"
L.TOOLTIPS_LINE_ALIGN_INLINE = "After the Label"
L.TOOLTIPS_QUEST_COUNTS = "Objective Counts at the Right"
L.TOOLTIPS_QUEST_COUNTS_DESC = "Write a quest objective on a player's, NPC's, or object's "
    .. "tooltip with its count at the right edge: \"Tough Wolf Meat\" and \"6 / 8\" in place of "
    .. "\"6/8 Tough Wolf Meat\"."
L.TOOLTIPS_SECTION_BEHAVIOR = "Behavior"
L.TOOLTIPS_SCALE = "Scale"
L.TOOLTIPS_SCALE_DESC = "How big tooltips are, with the item links you click and the tooltips that "
    .. "compare gear."
L.TOOLTIPS_ANCHOR_CURSOR = "Anchor to Cursor"
L.TOOLTIPS_ANCHOR_CURSOR_DESC = "Show tooltips at your mouse instead of their usual spot in the "
    .. "corner. To move that spot, drag HUD Tooltip in the game's Edit Mode."
L.TOOLTIPS_HIDE_IN_COMBAT = "Hide Unit Tooltips in Combat"
L.TOOLTIPS_HIDE_IN_COMBAT_DESC = "Don't show player and NPC tooltips while you're in combat. Item "
    .. "and spell tooltips still show."
L.TOOLTIPS_HIDE_FISHING = "Hide Bobber Tooltip"
L.TOOLTIPS_HIDE_FISHING_DESC = "Don't show the fishing bobber's tooltip while you fish, so it "
    .. "doesn't cover the bobber. Most useful with Anchor to Cursor."
L.TOOLTIPS_HIDE_CLICK_HINT = "Hide Right-Click Hints"
L.TOOLTIPS_HIDE_CLICK_HINT_DESC = "Leave the \"Right click for Frame Settings\" line off the tooltips of "
    .. "the player, target, focus, party, and raid frames, and the \"Right click for tab settings\" "
    .. "line off the chat tabs'."
L.TOOLTIPS_HIDE_TAB_TOOLTIP = "Hide Chat Tab Tooltips"
L.TOOLTIPS_HIDE_TAB_TOOLTIP_DESC = "Show no tooltip over a chat window's tab, which only repeats "
    .. "its name."
L.TOOLTIPS_HEALTH_TEXT = "Health Text"
L.TOOLTIPS_HEALTH_TEXT_DESC = "Write a unit's health on the health bar under its tooltip, as a "
    .. "percentage, as a number, or both."
L.TOOLTIPS_HEALTH_TEXT_OFF = "None" -- [game: NONE]
L.TOOLTIPS_HEALTH_TEXT_PERCENT = "Percentage" -- [game: STATUS_TEXT_PERCENT]
L.TOOLTIPS_HEALTH_TEXT_VALUE = "Numeric Value" -- [game: STATUS_TEXT_VALUE]
L.TOOLTIPS_HEALTH_TEXT_BOTH = "Both" -- [game: STATUS_TEXT_BOTH]
L.TOOLTIPS_HEALTH_TEXT_CONFLICT = "Hide Health Bar hides the health text with the bar."
L.TOOLTIPS_HEALTH_FIT = "If the Text Doesn't Fit"
L.TOOLTIPS_HEALTH_FIT_DESC = "What to do when the health text is wider than a small tooltip's bar. "
    .. "Shorten Text writes it shorter, such as 4.4K for 4,365, then leaves out the maximum, down to "
    .. "the percentage alone. Widen Tooltip makes the tooltip wide enough for the text."
L.TOOLTIPS_HEALTH_FIT_SHORTEN = "Shorten Text"
L.TOOLTIPS_HEALTH_FIT_WIDEN = "Widen Tooltip"
L.TOOLTIPS_HIDE_HEALTH_BAR = "Hide Health Bar"
L.TOOLTIPS_HIDE_HEALTH_BAR_DESC = "Hide the green health bar under player and NPC tooltips."
L.TOOLTIPS_QUEST_LINES = "Quest Lines"
L.TOOLTIPS_QUEST_LINES_DESC = "Show or hide the quest lines (a quest's name, its objectives like "
    .. "\"- Boars slain: 0/8\", and in a group whose they are) on player and NPC tooltips, and on "
    .. "objects such as chests."
L.TOOLTIPS_QUEST_LINES_SHOW = "Show"
L.TOOLTIPS_QUEST_LINES_UNITS = "Hide on Players and NPCs"
L.TOOLTIPS_QUEST_LINES_ALL = "Hide on Players, NPCs, and Objects"

-- RecipeColors, a part of Professions since 1.5.0: its title stays for its notes in the changelog.
L.RECIPECOLORS_TITLE = "Recipe Colors"

-- ActionBarColors
L.ACTIONBARCOLORS_TITLE = "Action Bar Colors"
L.ACTIONBARCOLORS_DESC = "Tint a whole action button red while your target is out of its range, and "
    .. "blue while you can't pay its cost, in place of only the red key and the faint blue the game "
    .. "shows. Out of range comes first. The pet bar gets the red too."
L.ACTIONBARCOLORS_RANGE = "Out of Range"
L.ACTIONBARCOLORS_RANGE_DESC = "Tint a button red while your target is out of its range."
L.ACTIONBARCOLORS_RESOURCE = "Not Enough Resources"
L.ACTIONBARCOLORS_RESOURCE_DESC = "Tint a button blue while you can't pay its cost, deeper than the "
    .. "game's own faint blue."

-- HideStanceBar
L.HIDESTANCEBAR_TITLE = "Hide Stance Bar"
-- [quotes: KEY_BINDINGS]
L.HIDESTANCEBAR_DESC ="Hide the stance bar: your stances, forms, auras, or stealth. Their keys in "
    .. "Key Bindings still work."
L.HIDESTANCEBAR_MOUSEOVER = "Show on Mouseover"
L.HIDESTANCEBAR_MOUSEOVER_DESC = "Show the stance bar while the mouse is over it, where you can "
    .. "click it as usual."

-- HideSwingTimer
L.HIDESWINGTIMER_TITLE = "Hide Swing Timer" -- [quotes: SWING_TIMER_LABEL]
-- [quotes: SWING_TIMER_LABEL]
L.HIDESWINGTIMER_DESC = "Hide the Swing Timer on characters that don't fight in melee: Mages, "
    .. "Priests, Warlocks, and Druids out of Cat and Bear Form. Each character on a profile goes by "
    .. "its own class."
L.HIDESWINGTIMER_HUNTERS = "Hide on Hunters"
L.HIDESWINGTIMER_HUNTERS_DESC = "Hide it on Hunters too. It shows on them by default, since it times "
    .. "their Auto Shot."
-- [quotes: SWING_TIMER_LABEL]
L.HIDESWINGTIMER_OFF = "The game's Swing Timer is off" -- a gray row atop the module, with a button
L.HIDESWINGTIMER_OFF_DESC = "No character shows it while the setting is off, so there's nothing to "
    .. "hide."

-- WideVendor
L.WIDEVENDOR_TITLE = "Wide Vendor Window"
L.WIDEVENDOR_DESC = "Show 20 items on each page of a vendor's window instead of 10, in a window about "
    .. "twice as wide."
L.WIDEVENDOR_NOTICE = "Shows the next time a vendor window opens" -- a gray row atop the module
L.WIDEVENDOR_NOTICE_DESC = "Turned on or off while a vendor's window is open, the window changes "
    .. "once it closes."
L.WIDEVENDOR_CONTROLLER = "Off with the controller interface"
L.WIDEVENDOR_CONTROLLER_DESC = "The controller's cursor moves through a vendor's items by itself, so "
    .. "the window keeps its usual size while the controller interface is on."

-- HideZoneText
L.HIDEZONETEXT_TITLE = "Hide Zone Text"
L.HIDEZONETEXT_DESC = "Hide the names that appear at the top of the screen when you enter a zone or "
    .. "a place in it. The zone's name is still on the minimap."
L.HIDEZONETEXT_ZONE = "Zone Name"
L.HIDEZONETEXT_ZONE_DESC = "Hide the zone's name, such as Elwynn Forest."
L.HIDEZONETEXT_SUBZONE = "Area Name"
L.HIDEZONETEXT_SUBZONE_DESC = "Hide the name of the place in the zone, such as Goldshire."
L.HIDEZONETEXT_PVP = "Territory Line"
L.HIDEZONETEXT_PVP_DESC = "Hide the line under the name that says whose territory it is, such as "
    .. "Contested Territory or Sanctuary."

-- ShortKeybinds
L.SHORTKEYBINDS_TITLE = "Short Keybinds"
L.SHORTKEYBINDS_DESC = "Write the keys on your action buttons in short, so they fit: SC for Shift-C, "
    .. "MMB for the middle mouse button, N1 for number pad 1. On the action bars, the pet bar, and "
    .. "the extra action button."

-- KeybindText
L.KEYBINDTEXT_TITLE = "Keybind Text"
L.KEYBINDTEXT_DESC = "Change the size of the keys on your action buttons, and give them an outline "
    .. "or Smooth Text. On the action bars, the pet bar, the extra action button, and Forever++'s "
    .. "own buttons."
L.KEYBINDTEXT_SIZE = "Text Size"
L.KEYBINDTEXT_SIZE_DESC = "How big the keys are, compared with the game's own size. A long key may "
    .. "not fit at a bigger size: Short Keybinds shortens it."

-- HideMenuBars
L.HIDEMENUBARS_TITLE ="Hide Bag and Menu Bars"
-- [quotes: KEY_BINDINGS]
L.HIDEMENUBARS_DESC ="Hide the bag bar and the micro menu until the mouse is over them. Their keys "
    .. "in Key Bindings still work, and both show in Edit Mode."
L.HIDEMENUBARS_BAGS = "Bag Bar"
L.HIDEMENUBARS_BAGS_DESC = "Hide the bag bar."
L.HIDEMENUBARS_MICRO = "Micro Menu"
L.HIDEMENUBARS_MICRO_DESC = "Hide the micro menu: Character, Spellbook, Talents, and the rest."
L.HIDEMENUBARS_MOUSEOVER = "Show on Mouseover"
L.HIDEMENUBARS_MOUSEOVER_DESC = "Show a hidden bar while the mouse is over it, where you can click it "
    .. "as usual. Off, it stays hidden."

-- HideDamageMeter
-- [quotes: DAMAGE_METER_LABEL]
L.HIDEDAMAGEMETER_TITLE = "Hide Damage Meter"
-- [quotes: DAMAGE_METER_LABEL, HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY]
L.HIDEDAMAGEMETER_DESC = "Hide Blizzard's Damage Meter until the mouse is over it. Its Visibility "
    .. "setting in Edit Mode still decides when it can show, and it shows in Edit Mode."
L.HIDEDAMAGEMETER_COMBAT = "Show in Combat"
L.HIDEDAMAGEMETER_COMBAT_DESC = "Show the damage meter all through a fight, and hide it again a moment "
    .. "after the fight ends."

-- HideErrors
L.HIDEERRORS_TITLE = "Hide Error Messages"
L.HIDEERRORS_DESC = "Keep the red errors that repeat while you fight, like Out of range and Not "
    .. "enough energy, off the top of the screen, along with their sounds."
L.HIDEERRORS_HIDE = "Hide"
L.HIDEERRORS_HIDE_DESC = "Ability Errors hides the ones from using abilities and attacking: not "
    .. "ready yet, out of range, not enough mana, rage, or energy, no target or the wrong one, and "
    .. "facing the wrong way. All Errors hides every red error except a few worth seeing, like full "
    .. "bags and a full quest log."
L.HIDEERRORS_HIDE_ABILITY = "Ability Errors"
L.HIDEERRORS_HIDE_ALL = "All Errors"

-- EditModeGlow
L.EDITMODEGLOW_TITLE = "Edit Mode Glow"
L.EDITMODEGLOW_DESC = "Dim the blue and gold boxes Edit Mode draws over each frame, so their edges "
    .. "are easier to see and line up. The boxes of Forever++'s own frames dim too."
L.EDITMODEGLOW_OPACITY = "Glow Opacity"
L.EDITMODEGLOW_OPACITY_DESC = "How strongly the boxes show. At 0% they're gone, but each frame can "
    .. "still be clicked and dragged."
L.EDITMODEGLOW_PANEL = "Controls in Edit Mode"
L.EDITMODEGLOW_PANEL_DESC = "A Show Glow checkbox and this slider under the Edit Mode window. "
    .. "Unchecking Show Glow hides the boxes until Edit Mode closes."
L.EDITMODEGLOW_SHOW = "Show Glow" -- the checkbox under the Edit Mode window

-- SharedEditModeLayout
L.SHAREDEDITMODE_TITLE = "Shared Edit Mode Layout"
L.SHAREDEDITMODE_DESC = "Use the same Edit Mode layout on every character: the one you last picked, "
    .. "made, or renamed on any of them, switched to as you log in. Account wide layouts and the "
    .. "presets are shared. A character using a character specific layout keeps it."
L.SHAREDEDITMODE_CHAT_DESC = "Say in chat when it switches to the layout your other characters use."
-- in chat as a character logs in; %s is the layout's name
L.SHAREDEDITMODE_SWITCHED = "Switched to the Edit Mode layout %s, the one your other characters use."

-- CombatAlert
L.COMBATALERT_TITLE = "Combat Alert"
L.COMBATALERT_DESC = "Show a line of text that floats up and fades when you enter or leave "
    .. "combat. Move and resize it in Edit Mode."
L.COMBATALERT_ENTER_TEXT = "Entering Combat" -- [game: ENTERING_COMBAT]
L.COMBATALERT_LEAVE_TEXT = "Leaving Combat" -- [game: LEAVING_COMBAT]
L.COMBATALERT_TEST = "Test Alerts"
L.COMBATALERT_TEST_BUTTON = "Play"
L.COMBATALERT_TEST_DESC = "Show the entering combat alert, then the leaving one, without a fight."
L.COMBATALERT_ENTERING = "Entering Combat"
L.COMBATALERT_ENTERING_DESC = "Show a red alert when you enter combat."
L.COMBATALERT_LEAVING = "Leaving Combat"
L.COMBATALERT_LEAVING_DESC = "Show a green alert when you leave combat."
L.COMBATALERT_DURATION = "Duration"
L.COMBATALERT_DURATION_DESC = "How long the text stays up before it has faded away."
L.COMBATALERT_SOUND = "Play Sound"
L.COMBATALERT_SOUND_DESC = "Play a sound with each alert, for when you're looking somewhere else."
L.COMBATALERT_ENTER_SOUND = "Entering Sound"
L.COMBATALERT_ENTER_SOUND_DESC = "The sound played as you enter combat."
L.COMBATALERT_LEAVE_SOUND = "Leaving Sound"
L.COMBATALERT_LEAVE_SOUND_DESC = "The sound played as you leave combat."

-- MacroIconSearch
L.MACROICONSEARCH_TITLE = "Macro Icon Search"
L.MACROICONSEARCH_DESC = "Add a search box to the macro window's icon picker. Type part of a spell's "
    .. "or item's name to see the icons of your spells and of the items you carry or wear that match."
L.MACROICONSEARCH_BOX = "Spell or Item"
L.MACROICONSEARCH_TIP = "Shows the icons of the spells you know and the items you carry or wear "
    .. "whose name has this in it. Clear it to see every icon again."

-- MovableWindows
L.MOVABLEWINDOWS_TITLE = "Movable Windows"
L.MOVABLEWINDOWS_DESC = "Hold the move key and drag Blizzard's windows, like your character, "
    .. "spellbook, professions, friends, and bags, to put them where you want."
L.MOVABLEWINDOWS_NOTICE = "Drag a window anywhere but on a button, box, slider, or list." -- a gray row atop the module
L.MOVABLEWINDOWS_NOTICE_DESC = "Buttons and lists inside a window take the click themselves. A "
    .. "window with action buttons or other protected parts in it moves only out of combat."
L.MOVABLEWINDOWS_OPENMAP = "The world map is left to OpenMap, which moves and sizes it itself." -- a gray row atop the module
L.MOVABLEWINDOWS_OPENMAP_DESC = "With the OpenMap addon, this module doesn't move or resize the "
    .. "world map, so OpenMap keeps its place and size and can put them back. Resize it in OpenMap's "
    .. "settings. A place or size you gave it here comes back if OpenMap is gone."
L.MOVABLEWINDOWS_KEY = "Move Key"
L.MOVABLEWINDOWS_KEY_DESC = "The key to hold while you drag a window. With None, dragging with "
    .. "the left button alone moves it."
L.MOVABLEWINDOWS_AREA = "Drag From"
L.MOVABLEWINDOWS_AREA_DESC = "Where a window can be grabbed: anywhere in it that isn't a button, "
    .. "list, or model, or only its title bar at the top."
L.MOVABLEWINDOWS_AREA_ANYWHERE = "Anywhere"
L.MOVABLEWINDOWS_AREA_TITLE = "Title Bar Only"
L.MOVABLEWINDOWS_REMEMBER = "Remember Position"
L.MOVABLEWINDOWS_REMEMBER_DESC = "Where a window opens after you've moved it."
L.MOVABLEWINDOWS_REMEMBER_ALWAYS = "Always" -- kept across sessions
L.MOVABLEWINDOWS_REMEMBER_SESSION = "After Closing" -- kept until logout or /reload
L.MOVABLEWINDOWS_REMEMBER_NEVER = "Never" -- back to Blizzard's place when it closes
L.MOVABLEWINDOWS_RESET_CLICK = "Reset Click"
L.MOVABLEWINDOWS_RESET_CLICK_DESC = "Click a window with this button, while holding the reset key, "
    .. "to put it back in its usual place. A left click with the move key drags instead."
L.MOVABLEWINDOWS_CLICK_RIGHT = "Right Click"
L.MOVABLEWINDOWS_CLICK_MIDDLE = "Middle Click"
L.MOVABLEWINDOWS_CLICK_LEFT = "Left Click"
L.MOVABLEWINDOWS_CLICK_OFF = "Off"
L.MOVABLEWINDOWS_RESET_KEY = "Reset Key"
L.MOVABLEWINDOWS_RESET_KEY_DESC = "The key to hold while you click to reset a window. With None, "
    .. "the click alone resets it."
L.MOVABLEWINDOWS_RESET_IS_MOVE = "Left Click with the move key drags the window, so it can't "
    .. "reset it too. Pick another Reset Key or Reset Click."
L.MOVABLEWINDOWS_SCALE_KEY = "Resize Key"
L.MOVABLEWINDOWS_SCALE_KEY_DESC = "Hold this key and scroll the mouse wheel over a window to make "
    .. "it bigger or smaller, from 50% to 200% of its usual size. The size is remembered the way "
    .. "its position is, and the reset click puts it back. The world map keeps its usual size "
    .. "while it's maximized."
L.MOVABLEWINDOWS_RESET = "Window Positions"
L.MOVABLEWINDOWS_RESET_BUTTON = "Reset"
L.MOVABLEWINDOWS_RESET_DESC = "Put every moved or resized window back where Blizzard places it, at its usual size."
L.MOVABLEWINDOWS_RESET_DONE = "Every window is back in its usual place, at its usual size."

-- CurrencyBar
L.CURRENCYBAR_TITLE = "Currency Bar"
L.CURRENCYBAR_DESC = "Show your gold and the currencies you track in a small box, so they are "
    .. "always in view. Move and resize it in Edit Mode."
-- [quotes: SHOW_ON_BACKPACK, CURRENCY]
L.CURRENCYBAR_HINT = "Track currencies by ticking Show on Backpack in the Currency tab."
L.CURRENCYBAR_MONEY = "Gold"
L.CURRENCYBAR_MONEY_DESC = "Show how much gold, silver, and copper you carry."
L.CURRENCYBAR_PER_HOUR = "Gold per Hour"
L.CURRENCYBAR_PER_HOUR_DESC = "Show in the tooltip how much you've earned per hour this session, "
    .. "in green, or lost, in red. It shows after the first minute."
L.CURRENCYBAR_PER_HOUR_LINE = "Per Hour"
L.CURRENCYBAR_PER_HOUR_VALUE = "%s/h" -- a session's gold per hour, such as 3g 20s/h
L.CURRENCYBAR_CURRENCIES = "Currencies"
L.CURRENCYBAR_TOOLTIP = "Tooltip"
L.CURRENCYBAR_TOOLTIP_DESC = "Show your gold and tracked currencies when you hover the box."
L.CURRENCYBAR_SESSION = "Session"
L.CURRENCYBAR_SESSION_DESC = "Show what you gained or spent this session in the tooltip."
-- [quotes: SHOW_ON_BACKPACK]
L.CURRENCYBAR_CURRENCIES_DESC ="Show the currencies you have ticked Show on Backpack in the "
    .. "Currency tab."
L.CURRENCYBAR_VERTICAL = "Vertical"
L.CURRENCYBAR_VERTICAL_DESC = "Stack the gold and currencies in a column instead of a row."
L.CURRENCYBAR_MOUSEOVER = "Show on Mouseover"
L.CURRENCYBAR_MOUSEOVER_DESC = "Hide the box until the mouse is over where it sits. It still shows "
    .. "in Edit Mode."

-- LocalTime
L.LOCALTIME_TITLE = "Local Time"
L.LOCALTIME_DESC = "Show the calendar's times in your own time instead of the realm's, while the "
    .. "clock uses local time. Guild events in the Communities window and Guild News, and when "
    .. "auction money arrives in the mail, follow too."
L.LOCALTIME_CLOCK = "Use Local Time" -- [game: TIMEMANAGER_LOCALTIME]
-- [quotes: TIMEMANAGER_LOCALTIME]
L.LOCALTIME_CLOCK_DESC ="The clock's own Use Local Time setting: your computer's time instead of "
    .. "the realm's. The calendar follows it, so the clock and the calendar always agree."
L.LOCALTIME_NOTICE = "Events stay on the realm's day in the calendar."
L.LOCALTIME_NOTICE_DESC = "A time with +1 after it is the next day in your time, and -1 the day "
    .. "before. The time you pick for a new event is still the realm's, with yours under it."
L.LOCALTIME_NEXT_DAY = "%s +1" -- a time that falls on the next day in the player's time
L.LOCALTIME_PREVIOUS_DAY = "%s -1" -- a time that falls on the day before
L.LOCALTIME_YOUR_TIME = "Your time: %s" -- under the create event window's date

-- LootRolls
L.LOOTROLLS_TITLE = "Loot Rolls" -- [game: LOOT_ROLLS]
L.LOOTROLLS_DESC = "Place the Need, Greed, and Pass rolls in Edit Mode, and have them stack up, down, "
    .. "left, or right. Shows the seconds left and how many have picked each."
L.LOOTROLLS_GROW = "Grow" -- Edit Mode: which way more rolls stack
L.LOOTROLLS_GROW_DESC = "Which way more rolls stack from the first."
L.LOOTROLLS_GROW_UP = "Up"
L.LOOTROLLS_GROW_DOWN = "Down"
L.LOOTROLLS_GROW_LEFT = "Left"
L.LOOTROLLS_GROW_RIGHT = "Right"
L.LOOTROLLS_SPACING = "Spacing"
L.LOOTROLLS_SPACING_DESC = "The gap between rolls."
L.LOOTROLLS_PREVIEW = "Preview Rolls"
L.LOOTROLLS_PREVIEW_DESC = "How many example rolls show while Edit Mode is open."
L.LOOTROLLS_TIMER = "Time Left"
L.LOOTROLLS_TIMER_DESC = "Show the seconds left to roll above each roll's timer bar."
L.LOOTROLLS_TIMER_TEXT = "%ds" -- seconds left to roll
L.LOOTROLLS_COUNTS = "Roll Counts"
L.LOOTROLLS_COUNTS_DESC = "Show how many in your group have picked Need, Greed, and Pass on each "
    .. "button, from the game's loot history."
L.LOOTROLLS_NAMES = "Roller Names"
L.LOOTROLLS_NAMES_DESC = "Point at a roll's Need, Greed, or Pass button to see who in your group has "
    .. "picked it, from the game's loot history."
-- the rest of the names on a Need, Greed, or Pass button's tooltip, past the ones listed
L.LOOTROLLS_NAMES_MORE = { "and %d more", "and %d more" }

-- TextStyle
L.TEXTSTYLE_TITLE = "Text Style"
L.TEXTSTYLE_DESC = "Set one font, outline, and Smooth Text for the text Forever++ draws, instead of in "
    .. "each module. A module's Font, Outline, or Smooth Text set to Global follows these."
L.TEXTSTYLE_FONT = "Font"
L.TEXTSTYLE_FONT_DESC = "The font of Forever++'s text. Default keeps each text's own. Chat Font keeps "
    .. "the font it sets."
L.TEXTSTYLE_OUTLINE_DESC = "An outline around Forever++'s text, to read it over bright ground. Default "
    .. "keeps each text's own."
L.TEXTSTYLE_SMOOTH_DESC = "Draw Forever++'s text with the game's Slug text renderer, as Blizzard's "
    .. "nameplates are: smoother edges, above all with an outline."
