-- English text for the character modules. Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- CharacterWindow
L.CHARACTERWINDOW_TITLE = "Character Window"
L.CHARACTERWINDOW_DESC = "Tidy the Character window: side tabs for Equipment, Titles, and Pet, "
    .. "stats from the top, your level and name in your class color, and a durability bar beside "
    .. "each item."
L.CHARACTERWINDOW_SIDETABS = "Side Tabs"
L.CHARACTERWINDOW_SIDETABS_DESC = "Move the Equipment, Titles, and Pet tabs beside the Reputation, "
    .. "Skills, and other tabs, and remove the portrait above the stats so they start at the top. "
    .. "They work like the other tabs: pick the Character tab to go back to the stats."
L.CHARACTERWINDOW_COLORTITLE = "Colored Title"
L.CHARACTERWINDOW_COLORTITLE_DESC = "Show your level, in gold, before your name, in your class color, "
    .. "in the window's title, in place of the game's level line at the top of the window."
L.CHARACTERWINDOW_TITLE_FORMAT = "%s %s" -- level, name
L.CHARACTERWINDOW_DURABILITY = "Durability Bars"
L.CHARACTERWINDOW_DURABILITY_DESC = "A small bar beside each item with how worn it is, from green "
    .. "to red, and which items get one. Items without durability never do."
L.CHARACTERWINDOW_DURABILITY_ALWAYS = "Always"
L.CHARACTERWINDOW_DURABILITY_WORN = "Only When Worn"
L.CHARACTERWINDOW_DURABILITY_HALF = "Below 50%"
L.CHARACTERWINDOW_DURABILITY_QUARTER = "Below 25%"
L.CHARACTERWINDOW_DURABILITY_OFF = "Off"
L.CHARACTERWINDOW_WEAPONSKILLS = "Equipped Weapon Skills"
L.CHARACTERWINDOW_WEAPONSKILLS_DESC = "On the Skills tab, color the bars of the weapon skills for "
    .. "the weapons you have equipped green instead of blue."
L.CHARACTERWINDOW_SECTION_ITEMS = "Items"
L.CHARACTERWINDOW_ITEMLEVEL = "Equipped Item Levels" -- not "Item Levels": that's the module for bags
L.CHARACTERWINDOW_ITEMLEVEL_DESC = "Show each equipped item's level on its icon, in the color of its quality."
L.CHARACTERWINDOW_ITEMLEVEL_SIZE = "Text Size"
L.CHARACTERWINDOW_ITEMLEVEL_SIZE_DESC = "How big the item levels' text is."
L.CHARACTERWINDOW_ENCHANTS = "Enchant Marks"
L.CHARACTERWINDOW_ENCHANTS_DESC = "Mark each item that can be enchanted, in the corner nearest your "
    .. "character: green when it is, red when it isn't. Rings, trinkets, shirts, and tabards take no "
    .. "enchant and aren't marked, and a belt is marked only when it has one."
L.CHARACTERWINDOW_ENCHANT_MARK = "E" -- one letter for "enchant", on the item's icon
L.CHARACTERWINDOW_INSPECT = "Inspect Window"
L.CHARACTERWINDOW_INSPECT_DESC = "Show them on the items of a player you inspect too."

-- Durability Warning
L.DURABILITYWARNING_TITLE = "Durability Warning"
L.DURABILITYWARNING_DESC = "Warn you once when your most worn equipped item drops below the "
    .. "durability you pick, and again when one breaks, so you repair in time. It warns again only "
    .. "after a repair."
L.DURABILITYWARNING_THRESHOLD = "Warn Below"
L.DURABILITYWARNING_THRESHOLD_DESC = "Warn when an item you wear drops below this much durability."
L.DURABILITYWARNING_BROKEN = "Warn When Broken"
L.DURABILITYWARNING_BROKEN_DESC = "Warn once more when an item you wear breaks and stops giving "
    .. "its stats."
L.DURABILITYWARNING_ALERT = "On-Screen Alert"
L.DURABILITYWARNING_ALERT_DESC = "Show the warning in red in the middle of the screen, where the "
    .. "game says \"Inventory is full\"."
L.DURABILITYWARNING_SOUND_DESC = "Play a sound with the warning. Picking one plays it."
L.DURABILITYWARNING_CHAT_DESC = "Say in chat which item is worn and how much is left. Gear that's "
    .. "already worn when you log in gets only this line, once you've loaded in."
L.DURABILITYWARNING_LOW_ITEM = "%s is at %d%% durability. Repair it soon." -- item link, percent
L.DURABILITYWARNING_LOW_GEAR = "Your gear is at %d%% durability. Repair it soon." -- percent
L.DURABILITYWARNING_BROKEN_ITEM = "%s is broken. Repair it to get its stats back." -- item link
L.DURABILITYWARNING_BROKEN_GEAR = "An item you wear is broken. Repair it to get its stats back."
L.DURABILITYWARNING_ALERT_LOW = "Your gear is at %d%% durability" -- percent
L.DURABILITYWARNING_ALERT_BROKEN = "An item you wear is broken"
L.DURABILITYWARNING_TEST = "Test Warning"
L.DURABILITYWARNING_TEST_BUTTON = "Test"
L.DURABILITYWARNING_TEST_DESC = "Give the low durability warning now, in every way turned on."

-- Talent Planner
L.TALENTPLANNER_TITLE = "Talent Planner"
L.TALENTPLANNER_DESC = "Add a Plan Talents button to the talent window: place talents freely, in "
    .. "order, up to the points you have at a level you choose, and follow the plan as you level."
L.TALENTPLANNER_GLOW = "Highlight Next Talent"
L.TALENTPLANNER_GLOW_DESC = "Make the plan's next talent glow gold when you have a point to spend."
L.TALENTPLANNER_TOOLTIP = "Tooltip Line"
L.TALENTPLANNER_TOOLTIP_DESC = "Add the levels at which the plan takes a talent to its tooltip."
L.TALENTPLANNER_REMINDER = "Level-Up Reminder"
L.TALENTPLANNER_REMINDER_DESC = "When you gain a talent point, say in chat which talent the plan "
    .. "takes next."
-- talent, the rank this point takes it to, its most ranks
L.TALENTPLANNER_REMINDER_LINE = "Talent point ready. Next in your plan: %s (%d/%d)."
L.TALENTPLANNER_PLAN = "Plan Talents"
L.TALENTPLANNER_DONE = "Done Planning"
L.TALENTPLANNER_PLAN_DESC = "Place talents without learning them. Each click adds a point to the "
    .. "plan, in order, so you can follow it as you level. The plan is saved for this character."
-- Shift adds or removes every rank of the talent at once; it doesn't show anything.
L.TALENTPLANNER_CLICK = "<Click to add a point>\n<Right click to remove one>\n<Hold Shift to add or "
    .. "remove every rank>"
L.TALENTPLANNER_CLICK_MAXED = "<Right click to remove one>\n<Hold Shift to remove every rank>" -- at its highest rank
-- With the controller interface on, where there are no clicks
-- Each %s is a button as the player's controller shows it (Gamepad.Label): A, then Y
L.TALENTPLANNER_CLICK_PAD = "<%s to add a point>\n<%s to remove one>"
L.TALENTPLANNER_CLICK_PAD_MAXED = "<%s to remove one>" -- at its highest rank
L.TALENTPLANNER_RANK ="Rank %d/%d" -- planned ranks, most ranks [game: TOOLTIP_TALENT_RANK]
L.TALENTPLANNER_NEXT_RANK = "Next Rank:" -- [game: NEXT_RANK_COLON]
L.TALENTPLANNER_PLANNED = "Planned at Level:"
L.TALENTPLANNER_POINTS = "Points Planned: %d/%d" -- planned, points at the plan's level
L.TALENTPLANNER_MORE = "(%d more after this level)"
L.TALENTPLANNER_NEXT = "Next: %s (Level %d)" -- talent name, level
L.TALENTPLANNER_COMPLETE = "Talent plan complete."
L.TALENTPLANNER_ORDER = "Talent Order"
L.TALENTPLANNER_UPCOMING = "Upcoming Talents"
L.TALENTPLANNER_LEVEL_ONE = "Level %d"
L.TALENTPLANNER_LEVEL_RANGE = "Levels %d-%d" -- first and last level
L.TALENTPLANNER_MORE_LINES = "...and %d more"
L.TALENTPLANNER_LEVEL = "Level"
L.TALENTPLANNER_LEVEL_DESC = "Plan only the talent points a character has at this level."
L.TALENTPLANNER_CLEAR = "Clear"
L.TALENTPLANNER_CLEAR_DESC = "Take every point out of the plan."
L.TALENTPLANNER_CLEAR_CONFIRM = "Clear your talent plan?"
L.TALENTPLANNER_RESET = "Reset"
L.TALENTPLANNER_RESET_DESC = "Start the plan over from the talents you have learned."
L.TALENTPLANNER_RESET_CONFIRM = "Start your talent plan over from the talents you have learned?"
L.TALENTPLANNER_NO_POINTS = "No talent points left at level %d."
L.TALENTPLANNER_MAXED = "That talent is at its highest rank."
L.TALENTPLANNER_TIER = "Requires %d points in %s." -- points, tab name
L.TALENTPLANNER_PREREQ = "Requires %s at its highest rank." -- talent names
L.TALENTPLANNER_NEEDED = "Talents planned after this one need that point."
L.TALENTPLANNER_PLAN_NAME = "Plan %d"
L.TALENTPLANNER_NEW = "New Plan"
L.TALENTPLANNER_NEW_PROMPT = "Name the new talent plan. It starts from the talents you have learned."
L.TALENTPLANNER_RENAME = "Rename Plan"
L.TALENTPLANNER_RENAME_PROMPT = "Rename this talent plan:"
L.TALENTPLANNER_SHARE = "Share Plan"
L.TALENTPLANNER_SHARE_PROMPT = "Press Ctrl+C to copy this talent plan. Import Plan on any character "
    .. "of the same class reads it."
L.TALENTPLANNER_IMPORT = "Import Plan"
L.TALENTPLANNER_IMPORT_DESC = "Paste a talent plan shared from Forever++, or a build link from "
    .. "talentsforever.com or wowforevertalents.com, as a new plan."
L.TALENTPLANNER_IMPORT_PROMPT = "Paste a shared talent plan, or a build link from talentsforever.com "
    .. "or wowforevertalents.com (Ctrl+V):"
L.TALENTPLANNER_IMPORT_BAD = "That isn't a shared talent plan or a build link from "
    .. "talentsforever.com or wowforevertalents.com."
L.TALENTPLANNER_IMPORT_CLASS = "That talent plan is for another class."
L.TALENTPLANNER_IMPORT_INVALID = "That talent plan doesn't fit this talent tree."
-- The %s in these three is the site the link is from, such as talentsforever.com.
L.TALENTPLANNER_IMPORT_OLD = "That link is from an older version of %s. Open it there and copy "
    .. "the link again."
L.TALENTPLANNER_IMPORT_NEW = "That link is from a newer version of %s than this Forever++ can read. "
    .. "Update Forever++ to import it."
L.TALENTPLANNER_IMPORT_TREE = "Your talent tree isn't the one that link was made on %s, so its "
    .. "points can't be placed for sure."
L.TALENTPLANNER_IMPORT_RANK = "That link puts more ranks in a talent than it has."
L.TALENTPLANNER_IMPORT_POINTS = "That link spends %d talent points, more than the %d a character has."
L.TALENTPLANNER_DELETE = "Delete Plan"
L.TALENTPLANNER_DELETE_CONFIRM = "Delete this talent plan?"

-- Macros
L.MACROS_TITLE = "Macros" -- [game: MACROS]
L.MACROS_DESC = "Macros Forever++ makes in your general macros and keeps up to date, each with its own "
    .. "checkbox, deleted when you turn it off. Drag one from the Macros window (/macro) or use its "
    .. "Pick Up button."
L.MACROS_NOTICE = "Macros can't change in combat: they update when combat ends."
L.MACROS_NOTICE_DESC = "The game doesn't let addons make or change macros in combat. Until combat "
    .. "ends, a macro keeps what it last held, and its button shows a warning when that's out of "
    .. "date for your new target."
L.MACROS_FAILED ="Can't make the %s macro: %s" -- the macro's name, then why
L.MACROS_FULL_REASON = "there's no room for another general macro"
L.MACROS_MISSING = "The %s macro isn't made yet"
L.MACROS_IN_COMBAT = "Macros can't be picked up in combat."
L.MACROS_PICKUP_BUTTON = "Pick Up"
L.MACROS_SMARTBUFF = "Smart Buff"
-- The macro's name, at most 16 letters. The same in every language: the module finds its macro
-- by this name, so another name would make a second one.
-- [english]
L.MACROS_SMARTBUFF_MACRO = "Buff - F++"
-- [/english]
L.MACROS_SMARTBUFF_DESC = "A macro that casts the buff your friendly target (or you, with none) "
    .. "should get from you, at the best rank you know that they can take: Blessing of Might or "
    .. "Wisdom by class, Fortitude, Arcane Intellect, Mark of the Wild, and the like, and when none "
    .. "of those suit them, one they may not use, as long as it doesn't replace one of yours. Buffs "
    .. "they already have, or a stronger one like a Greater Blessing or Prayer of Fortitude, are "
    .. "skipped, and when they can't get one from you, it buffs you; with "
    .. "nothing left for either, its button shows a red X. In combat it can't change: a warning "
    .. "shows when it would cast the wrong buff."
L.MACROS_SMARTBUFF_RECAST = "Recast Below"
L.MACROS_SMARTBUFF_RECAST_DESC = "A buff with less than this much of its time left counts as "
    .. "missing, so the macro casts it again: at 50%, a 30 minute buff is recast in its last 15 "
    .. "minutes."
L.MACROS_SMARTBUFF_RECAST_FORMAT = "%d%%"
L.MACROS_SMARTBUFF_NPCS = "Buff NPCs and Pets"
L.MACROS_SMARTBUFF_NPCS_DESC = "With a friendly NPC or anyone's pet targeted, the macro buffs them "
    .. "as it would a player. Off, they count as no target, and it buffs you or your group instead. "
    .. "It never picks an NPC or pet in your group by itself."
L.MACROS_SMARTBUFF_TANKS = "Tank Buffs"
-- [quotes: SET_ROLE, MAINTANK]
L.MACROS_SMARTBUFF_TANKS_DESC = "Who gets a buff that only helps whoever is taking the hits, such "
    .. "as Thorns, when the macro buffs you or your group. A friendly target you choose always gets "
    .. "it. A tank is someone marked one with \"Set Role\" in a group member's menu, or as "
    .. "\"Main Tank\" in a raid."
L.MACROS_SMARTBUFF_TANKS_OR_YOU = "Tanks, or You with None"
L.MACROS_SMARTBUFF_TANKS_AND_YOU = "Tanks and You"
L.MACROS_SMARTBUFF_TANKS_YOU = "Only You"
L.MACROS_SMARTBUFF_TANKS_EVERYONE = "Everyone"
L.MACROS_SMARTBUFF_GROUP = "Buff Your Group"
L.MACROS_SMARTBUFF_GROUP_DESC = "With no friendly target to buff, the macro buffs you first, then "
    .. "each member of your party or raid who is missing a buff from you and is in range."
L.MACROS_SMARTBUFF_WIDE = "Group Buffs"
L.MACROS_SMARTBUFF_WIDE_DESC = "Casts a buff's group version, which buffs your whole group or "
    .. "everyone of a class, when enough in range are missing it and you have its reagent. One for "
    .. "a class is cast only when everyone of that class would get the same buff, since it replaces "
    .. "another of yours."
L.MACROS_SMARTBUFF_WIDE_MIN = "Group Buffs At"
L.MACROS_SMARTBUFF_WIDE_MIN_DESC = "How many in range must be missing a buff before its group version "
    .. "is cast."
L.MACROS_SMARTBUFF_WIDE_MIN_FORMAT = { "%d player", "%d players" }
L.MACROS_SMARTBUFF_REMINDER = "Reminder Button"
L.MACROS_SMARTBUFF_REMINDER_DESC = "Shows a button with the buff the macro would cast next and who "
    .. "gets it, while someone is missing one. Click it to cast that buff. It hides in combat, and "
    .. "you can move it in Edit Mode."
L.MACROS_SMARTBUFF_REMINDER_WHEN = "Show When"
L.MACROS_SMARTBUFF_REMINDER_WHEN_DESC = "Show the button always, only while you're in a party or raid, "
    .. "or only while you're on your own. The macro works the same either way."
L.MACROS_SMARTBUFF_REMINDER_ALWAYS = "Always"
L.MACROS_SMARTBUFF_REMINDER_GROUP = "In a Group"
L.MACROS_SMARTBUFF_REMINDER_SOLO = "Solo"
L.MACROS_SMARTBUFF_BACKGROUND ="Background"
L.MACROS_SMARTBUFF_BACKGROUND_DESC = "Draw the button in a box like a tooltip's, with a thin border "
    .. "and a dark background you can partly see through."
L.MACROS_SMARTBUFF_KEY = "Show Key"
L.MACROS_SMARTBUFF_KEY_DESC = "Show the key of the action button that holds the Smart Buff macro on "
    .. "the button's icon, as action buttons show theirs. Short Keybinds shortens it too."
L.MACROS_SMARTBUFF_DISMISS = "Dismiss For"
L.MACROS_SMARTBUFF_DISMISS_DESC = "How long a right click on the button hides the buff it shows, "
    .. "for everyone: the button shows the next buff instead, or hides with none left. The macro's "
    .. "key still casts that buff."
L.MACROS_SMARTBUFF_DISMISS_HINT = { "<Right click to hide this buff for %d minute>",
    "<Right click to hide this buff for %d minutes>" } -- on the button's tooltip
L.MACROS_SMARTBUFF_YOU = "You"
L.MACROS_SMARTBUFF_TARGET = "Your target"
L.MACROS_SMARTBUFF_HAS = "%s already has %s" -- the target, then the buff
L.MACROS_SMARTBUFF_HAS_SELF = "%s already has %s, buffing you instead"
L.MACROS_SMARTBUFF_HAS_ALL ="%s has all the buffs you can give"
L.MACROS_SMARTBUFF_HAS_ALL_SELF = "%s has all the buffs you can give, buffing you instead"
L.MACROS_SMARTBUFF_CANT = "%s can't be buffed"
L.MACROS_SMARTBUFF_CANT_SELF = "%s can't be buffed, buffing you instead"
L.MACROS_SMARTBUFF_NOTHING = "You have all the buffs you can have"
L.MACROS_SMARTBUFF_HAS_GROUP = "%s already has %s, buffing your group instead"
L.MACROS_SMARTBUFF_HAS_ALL_GROUP = "%s has all the buffs you can give, buffing your group instead"
L.MACROS_SMARTBUFF_CANT_GROUP = "%s can't be buffed, buffing your group instead"
L.MACROS_SMARTBUFF_NOTHING_GROUP = "Nobody in your group near you needs a buff from you"
L.MACROS_SMARTBUFF_COMMAND = "show how Smart Buff judges your friendly target (or you): each of "
    .. "your buffs, which they have, and what it casts"
-- [english]
L.MACROS_SMARTBUFF_DIAG_OFF = "Smart Buff is off."
L.MACROS_SMARTBUFF_DIAG_UNIT = "Smart Buff for %s: class %s, gets %s buffs, %s." -- name, class, kind, mana
L.MACROS_SMARTBUFF_DIAG_MANA = "uses mana"
L.MACROS_SMARTBUFF_DIAG_NO_MANA = "no mana"
L.MACROS_SMARTBUFF_DIAG_BUFF = "%s (%s, %s): %s" -- buff, your rank for them, suits or fallback, state
L.MACROS_SMARTBUFF_DIAG_RANK = "rank %d"
L.MACROS_SMARTBUFF_DIAG_NO_RANKS = "no ranks"
L.MACROS_SMARTBUFF_DIAG_TOO_LOW = "they're too low"
L.MACROS_SMARTBUFF_DIAG_UNKNOWN = "not known"
L.MACROS_SMARTBUFF_DIAG_SUITS = "suits them"
L.MACROS_SMARTBUFF_DIAG_FALLBACK = "fallback"
L.MACROS_SMARTBUFF_DIAG_HAS = "has %s"
L.MACROS_SMARTBUFF_DIAG_HAS_MINE = "has %s, yours"
L.MACROS_SMARTBUFF_DIAG_MISSING = "missing"
L.MACROS_SMARTBUFF_DIAG_NOT_FOR = "not for them (Tank Buffs)"
L.MACROS_SMARTBUFF_DIAG_FULL = "Group %s is full: they have your %s."
L.MACROS_SMARTBUFF_DIAG_REPLACE = "Group %s has your %s, which doesn't suit them: one that does goes "
    .. "over it."
L.MACROS_SMARTBUFF_DIAG_KEEP = "Group %s has your %s, which doesn't suit them, but they already "
    .. "have the ones that do, so it stays."
L.MACROS_SMARTBUFF_DIAG_CASTS = "Casts: %s"
L.MACROS_SMARTBUFF_DIAG_NOTHING = "nothing"
L.MACROS_SMARTBUFF_DIAG_AURAS = "Their buffs: %s"
L.MACROS_SMARTBUFF_DIAG_NO_AURAS = "Their buffs can't be read now (in combat, mostly)."
-- [/english]
L.MACROS_SMARTBUFF_STALE ="Smart Buff can't change in combat"
L.MACROS_SMARTBUFF_PICKUP = "Smart Buff Macro"
L.MACROS_SMARTBUFF_PICKUP_DESC = "Put the Smart Buff macro on your cursor, to drop on an action bar."
-- Health and Mana
L.MACROS_RESTORE = "Health and Mana"
-- [quotes: COOLDOWN_VIEWER_TOOLTIP_POTION_HEALTHSTONE_TITLE]
L.MACROS_RESTORE_DESC = "Two macros, Health and Mana, that use the best item in your bags: in combat "
    .. "a Healthstone or mana gem, then a potion, and out of combat a Mage's conjured food or water, "
    .. "then plain food or drink, never food that also gives a buff. Each picks the strongest your "
    .. "level can use."
-- The macros' names, at most 16 letters. The same in every language: the module finds its macros
-- by these names, so another name would make a second one.
-- [english]
L.MACROS_RESTORE_HEALTH_MACRO = "Health - F++"
L.MACROS_RESTORE_MANA_MACRO = "Mana - F++"
-- [/english]
L.MACROS_RESTORE_HEALTH = "Health Macro"
-- [quotes: COOLDOWN_VIEWER_TOOLTIP_POTION_HEALTHSTONE_TITLE]
L.MACROS_RESTORE_HEALTH_DESC = "Keep the Health macro: a Healthstone, then a healing potion in "
    .. "combat, and food out of combat."
L.MACROS_RESTORE_MANA = "Mana Macro"
L.MACROS_RESTORE_MANA_DESC = "Keep the Mana macro: a mana gem, then a mana potion in combat, and "
    .. "drink out of combat. On a character without mana it uses nothing."
L.MACROS_RESTORE_STONES = "Healthstones and Mana Gems First"
-- [quotes: COOLDOWN_VIEWER_TOOLTIP_POTION_HEALTHSTONE_TITLE]
L.MACROS_RESTORE_STONES_DESC = "In combat, use a Healthstone or mana gem before a potion. They have "
    .. "cooldowns of their own, so the potion is used once the stone is gone or cooling down. Off, "
    .. "only potions are used."
L.MACROS_RESTORE_CONJURED = "Conjured Food First"
L.MACROS_RESTORE_CONJURED_DESC = "Out of combat, use a Mage's conjured food or water before food or "
    .. "drink you bought or cooked. Off, whichever gives back the most."
L.MACROS_RESTORE_HEALTH_PICKUP_DESC = "Put the Health macro on your cursor, to drop on an action bar."
L.MACROS_RESTORE_MANA_PICKUP_DESC = "Put the Mana macro on your cursor, to drop on an action bar."

-- Professions
L.PROFESSIONS_TITLE = "Professions" -- [game: TRADE_SKILLS]
L.PROFESSIONS_DESC = "Add to the professions window: recipes colored by your chance of a skill-up, "
    .. "how many skill-ups each has left, a bar of the levels a recipe changes color at, what "
    .. "a recipe costs to craft against what it makes, and the recipes you don't know yet. "
    .. "Each has its own checkbox."
L.PROFESSIONS_NO_PRICES = "Crafting Costs has no auction prices: Item Tooltips' Show Auction Prices is off."
L.PROFESSIONS_NO_PRICES_DESC = "Without auction prices, Crafting Costs counts only what merchants "
    .. "charge and pay, so most totals say No price and most recipes show no profit."
-- Recipe Colors
L.PROFESSIONS_COLORS = "Recipe Colors"
L.PROFESSIONS_COLORS_DESC = "Color recipes in the recipe list by your chance of a skill-up: orange "
    .. "always, yellow usually, green sometimes, gray never."
L.PROFESSIONS_HIGHLIGHT = "Tint Row Highlights"
L.PROFESSIONS_HIGHLIGHT_DESC = "Color the selected and mouse-over highlight of a recipe to match its name."
L.PROFESSIONS_GRAY = "Gray Out Finished Recipes"
L.PROFESSIONS_GRAY_DESC = "Show recipes you know that can't raise your skill any more in gray."
-- Skill-Ups Left
L.PROFESSIONS_SKILLUPS = "Skill-Ups Left"
L.PROFESSIONS_SKILLUPS_DESC = "Show how long each recipe you know keeps raising your skill: a "
    .. "number on its row and a line under the selected recipe's name."
L.PROFESSIONS_POINTS = "Skill-Ups in Recipe List"
L.PROFESSIONS_POINTS_DESC = "A number at the end of each recipe that can still raise your skill: how many skill-ups are left before it turns gray, or the skill it turns gray at."
L.PROFESSIONS_POINTS_LEFT = "Number Left"
L.PROFESSIONS_POINTS_GRAY = "Gray At"
L.PROFESSIONS_POINTS_OFF = "Off"
L.PROFESSIONS_DETAIL = "Skill-Ups on Selected Recipe"
L.PROFESSIONS_DETAIL_DESC = "Under the selected recipe's name, the skill at which it stops "
    .. "giving skill-ups, and how many are left. Skill Bar's bar takes its place while that shows."
L.PROFESSIONS_DETAIL_UNTIL = "Skill-ups until %d" -- the skill a recipe turns gray at
L.PROFESSIONS_DETAIL_MORE = "Skill-ups until %d %s" -- the skill, then PROFESSIONS_DETAIL_LEFT in gray
L.PROFESSIONS_DETAIL_LEFT = "(%d more)"
L.PROFESSIONS_DETAIL_DONE = "No more skill-ups (gray at %d)"
-- [english]
L.PROFESSIONS_DUMP_LINE = "Skill line %s, parent %s; skill counted from: %s"
L.PROFESSIONS_DUMP = "Recipe Skill-Up Levels"
L.PROFESSIONS_DUMP_BUTTON = "Print"
L.PROFESSIONS_DUMP_DESC = "With a profession window open, print what the game says about its recipes: the skill each turns gray at (maxTrivialLevel), its difficulty, and its skill-ups, then every field of the selected recipe."
L.PROFESSIONS_DUMP_NONE = "Open a profession window first."
L.PROFESSIONS_DUMP_SKILL = "%s: %s (%s), skill %s of %s" -- function, profession, its skill line, skill, its most
L.PROFESSIONS_DUMP_ROW = "%s (%d): maxTrivialLevel %s, relativeDifficulty %s, numSkillUps %s" -- recipe, its ID, then its fields
L.PROFESSIONS_DUMP_FIELDS = "%s: %s" -- recipe, every field as key=value
L.PROFESSIONS_DUMP_COUNT = "maxTrivialLevel is given for %d of the %d recipes you know."
-- [/english]
-- Skill Bar
L.PROFESSIONS_BAR = "Skill Bar"
L.PROFESSIONS_BAR_DESC = "Under the selected recipe's name, a bar of the skill levels it turns "
    .. "yellow, green, and gray at, with your skill marked on it."
L.PROFESSIONS_BAR_STYLE = "Show As"
L.PROFESSIONS_BAR_STYLE_DESC = "The bar, or only its numbers, each in its color: the skill each "
    .. "color starts at, or how many skill points are left until each one. Pointing at the numbers "
    .. "lists the levels as the bar does."
L.PROFESSIONS_BAR_STYLE_BAR = "Bar"
L.PROFESSIONS_BAR_STYLE_LEVELS = "Numbers: Skill Levels"
L.PROFESSIONS_BAR_STYLE_LEFT = "Numbers: Points Left"
L.PROFESSIONS_BAR_LEVELS = "Levels on Bar"
L.PROFESSIONS_BAR_LEVELS_DESC = "Write the skill each color starts at on the bar. Pointing at the bar lists them either way."
L.PROFESSIONS_BAR_ESTIMATE = "Skill Bar's levels are an estimate."
L.PROFESSIONS_BAR_ESTIMATE_DESC = "The game's recipe info gives only where a recipe turns gray. The "
    .. "yellow level comes from the game's data tables, and green is taken as halfway between, as "
    .. "in Classic. A recipe whose levels don't match the color the game shows gets no bar."
L.PROFESSIONS_BAR_YELLOW = "Yellow"
L.PROFESSIONS_BAR_GREEN = "Green"
L.PROFESSIONS_BAR_GRAY = "Gray"
L.PROFESSIONS_BAR_SKILL = "Your Skill"
L.PROFESSIONS_BAR_NOTE = "Yellow and gray are from the game's data; green is halfway between."
-- [english]
L.PROFESSIONS_BAR_DUMP = "Skill Bar Levels"
L.PROFESSIONS_BAR_DUMP_DESC = "With a profession window open, check the game's tables against the color each recipe you know shows, and print the selected recipe's levels."
L.PROFESSIONS_BAR_DUMP_WRONG = "%s (%d): the tables give another color than the game's (%s)" -- recipe, its ID, relativeDifficulty
L.PROFESSIONS_BAR_DUMP_SELECTED = "%s: ability %s, tables yellow %s gray %s; game gray %s, difficulty %s, skill %s"
L.PROFESSIONS_BAR_DUMP_COUNT = "Levels fit %d recipes; %d have no matching table entry; %d show another color."
-- [/english]
-- Unlearned Recipes
L.PROFESSIONS_UNLEARNED = "Unlearned Recipes"
L.PROFESSIONS_UNLEARNED_DESC = "Show Unlearned in the recipe list's Filter menu lists the "
    .. "profession's recipes you don't know yet in the list itself, as the modern game does, with "
    .. "the skill each takes to learn (green now, yellow soon, red later) and, on its page, the "
    .. "recipe item that teaches it. The Unlearned submenu filters them."
-- Shown where the client lacks Blizzard's own strings for these.
L.PROFESSIONS_UNLEARNED_SHOW = "Show Unlearned" -- [game: PROFESSION_RECIPES_SHOW_UNLEARNED]
L.PROFESSIONS_UNLEARNED_MENU = "Unlearned"
L.PROFESSIONS_UNLEARNED_SOURCES = "Sources"
L.PROFESSIONS_UNLEARNED_CHECK_ALL = "Check All" -- [game: CHECK_ALL]
L.PROFESSIONS_UNLEARNED_UNCHECK_ALL = "Uncheck All" -- [game: UNCHECK_ALL]
L.PROFESSIONS_UNLEARNED_LEARNED = "Show Learned" -- [game: PROFESSION_RECIPES_SHOW_LEARNED]
L.PROFESSIONS_UNLEARNED_LEARNED_DESC = "List the recipes you know in the recipe list. Turn it off with "
    .. "Show Unlearned on to see only the ones you don't. The same checkbox is in the list's Filter menu."
L.PROFESSIONS_UNLEARNED_SHOW_DESC = "List the recipes you don't know yet in the recipe list, each in its "
    .. "category among the ones you know. The same checkbox is in the list's Filter menu."
L.PROFESSIONS_UNLEARNED_ITEMS = "Recipe Items"
L.PROFESSIONS_UNLEARNED_ITEMS_DESC = "Recipes a recipe item (plans, patterns, formulas) teaches."
L.PROFESSIONS_UNLEARNED_OTHERS = "Trainers and Others"
L.PROFESSIONS_UNLEARNED_OTHERS_DESC = "Recipes no recipe item teaches: from trainers and the like."
L.PROFESSIONS_UNLEARNED_WHEN = "Can Learn"
L.PROFESSIONS_UNLEARNED_NOW = "Now"
L.PROFESSIONS_UNLEARNED_NOW_DESC = "Recipes your skill is high enough to learn."
L.PROFESSIONS_UNLEARNED_SOON = "Soon"
L.PROFESSIONS_UNLEARNED_SOON_DESC = "Recipes you're a few skill points short of."
L.PROFESSIONS_UNLEARNED_UNKNOWN = "Unknown"
L.PROFESSIONS_UNLEARNED_UNKNOWN_DESC = "Recipes whose skill isn't known yet: mostly trainer recipes, "
    .. "until you've opened a trainer who teaches them."
L.PROFESSIONS_UNLEARNED_WITHIN = "Soon Means Within"
L.PROFESSIONS_UNLEARNED_WITHIN_DESC = "How many skill points away a recipe still counts as one you can learn soon."
L.PROFESSIONS_UNLEARNED_LATER = "Later"
L.PROFESSIONS_UNLEARNED_LATER_DESC = "Recipes further off, or past what your rank allows."
L.PROFESSIONS_UNLEARNED_BAGS = "Recipe in Bags"
L.PROFESSIONS_UNLEARNED_BAGS_DESC = "Only recipes whose recipe item you're carrying."
L.PROFESSIONS_UNLEARNED_LIMITS = "Unlearned Recipes learns a trainer recipe's skill when you open its trainer."
L.PROFESSIONS_UNLEARNED_LIMITS_DESC = "The game's data tables give the skill a recipe item needs, but "
    .. "not the skill a trainer asks. That is remembered for the account from each profession trainer "
    .. "you open, and until then the recipe is listed under Unknown."
L.PROFESSIONS_UNLEARNED_TAUGHT = "Learned From: %s" -- the item, with what follows it
L.PROFESSIONS_UNLEARNED_OWNED = "%s |cff20ff20(in your bags)|r" -- the item's name
L.PROFESSIONS_UNLEARNED_PRICED = "%s  %s" -- the item, its auction price
-- [english]
L.PROFESSIONS_UNLEARNED_DUMP = "Unlearned Recipe Sources"
L.PROFESSIONS_UNLEARNED_DUMP_DESC = "With a profession window open, print what the game says about "
    .. "where the selected unlearned recipe (or else the first) comes from, and how many unlearned recipes it says that for."
L.PROFESSIONS_UNLEARNED_DUMP_RECIPE = "%s (%d): sourceType %s, source text: %s"
L.PROFESSIONS_UNLEARNED_DUMP_TYPES = "Source types any recipe is from: %s; source type filter %s"
L.PROFESSIONS_UNLEARNED_DUMP_COUNT = "%d have a sourceType and %d a source text, of %d unlearned."
-- [/english]
-- Crafting Costs
L.PROFESSIONS_CRAFTING = "Crafting Costs"
L.PROFESSIONS_CRAFTING_DESC = "Show Total Cost, Value, and Estimated Profit (after the auction "
    .. "house's 5% cut) for the selected recipe, with the age of the oldest auction price used. "
    .. "Reagents cost what merchants charge when that's less, and an item with no auction price "
    .. "is worth what a merchant pays."
L.PROFESSIONS_CRAFTING_ROWS = "Profit in Recipe List"
L.PROFESSIONS_CRAFTING_ROWS_DESC = "Show each recipe's Estimated Profit at the right of its row in "
    .. "the recipe list, green for a profit and red for a loss. Enchants, which make no item, show nothing."
L.PROFESSIONS_CRAFTING_SORT = "Sort Recipe List"
L.PROFESSIONS_CRAFTING_SORT_DESC = "Sort the recipes in each category of the recipe list by "
    .. "Estimated Profit, highest first, or by Total Cost, lowest first, and show that number on each "
    .. "row. Recipes missing a price go last. Also in the professions window's Filter menu."
L.PROFESSIONS_CRAFTING_SORT_DEFAULT = "Default"
L.PROFESSIONS_CRAFTING_FLAT = "Without Categories"
L.PROFESSIONS_CRAFTING_FLAT_DESC = "Sort every recipe in one list, with no categories and your "
    .. "favorites among the rest, so the best is at the top. Also in the Filter menu."
L.PROFESSIONS_CRAFTING_TOOLTIP = "Cost to Craft on Recipes"
L.PROFESSIONS_CRAFTING_TOOLTIP_DESC = "Show what crafting a recipe costs on its Plans, Pattern, "
    .. "or Formula's tooltip, before you learn it: the same Total Cost as the professions window."
L.PROFESSIONS_CRAFTING_SELL = "Sell At"
L.PROFESSIONS_CRAFTING_SELL_DESC = "Where Value and Estimated Profit count the crafted item as sold. "
    .. "Higher Price takes the auction house, after its cut, or a merchant, whichever pays more. "
    .. "Under an auction value, Vendor Value shows what a merchant would pay."
L.PROFESSIONS_CRAFTING_SELL_AUCTION = "Auction House"
L.PROFESSIONS_CRAFTING_SELL_VENDOR = "Vendor"
L.PROFESSIONS_CRAFTING_SELL_BEST = "Higher Price"
L.PROFESSIONS_CRAFT_VENDOR_VALUE = "Vendor Value"
L.PROFESSIONS_CRAFTING_WRITS = "Cost to Fill Craftsman's Writs"
L.PROFESSIONS_CRAFTING_WRITS_DESC = "Show on a Craftsman's Writ's tooltip what the item it asks for "
    .. "costs to craft, and to buy at auction."
L.PROFESSIONS_WRIT_BUY = "Cost to Buy"
L.PROFESSIONS_WRIT_COUNT = "for %d"
L.PROFESSIONS_CRAFT_NO_PRICE = "No price"
L.PROFESSIONS_CRAFT_EACH = "%s  %s" -- coins, then a gray note
L.PROFESSIONS_CRAFT_COST = "Total Cost"
L.PROFESSIONS_CRAFT_TOOLTIP = "Cost to Craft"
L.PROFESSIONS_CRAFT_PARTIAL = "not every reagent priced"
L.PROFESSIONS_CRAFT_VALUE = "Value"
L.PROFESSIONS_CRAFT_VALUE_COUNT = "Value x%s" -- how many the recipe makes
L.PROFESSIONS_CRAFT_RANGE = "%d-%d" -- fewest and most the recipe makes
L.PROFESSIONS_CRAFT_VENDOR = "Vendor"
L.PROFESSIONS_CRAFT_PROFIT = "Estimated Profit"
L.PROFESSIONS_CRAFT_AGE = "Oldest Price"

-- SpellRanks
L.SPELLRANKS_TITLE = "Spell Ranks"
L.SPELLRANKS_PART_SCAN = "scanning the spellbook" -- its row on the Profiler page
L.SPELLRANKS_DESC = "Mark the spells on your action bars that have a higher rank you already "
    .. "know, and say the best rank in their tooltips. /fpp ranks lists them."
L.SPELLRANKS_STYLE = "Mark Style"
L.SPELLRANKS_STYLE_DESC = "How an action button with an outdated spell rank is marked."
L.SPELLRANKS_STYLE_BADGE = "Warning Badge"
L.SPELLRANKS_STYLE_TINT = "Red Tint"
L.SPELLRANKS_CORNER_DESC = "Which corner of the action button the warning badge sits in."
L.SPELLRANKS_SIZE = "Badge Size"
L.SPELLRANKS_SIZE_DESC = "How big the warning badge is on a standard action button. On smaller or "
    .. "bigger buttons it keeps in proportion."
L.SPELLRANKS_TOOLTIP = "Tooltip Line"
L.SPELLRANKS_TOOLTIP_DESC = "Add the best rank you know to the tooltip of a spell that has a "
    .. "higher rank."
L.SPELLRANKS_REPLACE = "Use Highest Rank"
L.SPELLRANKS_REPLACE_DESC = "When you learn a spell, and when you turn this on, put the highest "
    .. "rank you know on your action bars in place of every lower one. Out of combat, and not for "
    .. "macros. Leave it off if you keep lower ranks on your bars on purpose."
L.SPELLRANKS_REPLACED = { -- count
    "Put the highest rank of %d spell on your action bars.",
    "Put the highest rank of %d spells on your action bars.",
}
L.SPELLRANKS_CHAT_DESC = "Say in chat how many action bar spells have a higher rank after you "
    .. "learn new spells or level up, and how many Use Highest Rank replaced."
L.SPELLRANKS_BEST = "Higher Rank Known:"
L.SPELLRANKS_BEST_RANK = "Rank %d" -- the best rank known
L.SPELLRANKS_FOUND = { -- count
    "%d action bar spell has a higher rank. /fpp ranks lists it.",
    "%d action bar spells have a higher rank. /fpp ranks lists them.",
}
L.SPELLRANKS_COMMAND = "list the action bar spells that have a higher rank"
L.SPELLRANKS_OFF = "Spell Ranks is off."
L.SPELLRANKS_NONE = "Every spell on your action bars is its highest rank."
L.SPELLRANKS_LINE = "Bar %d, slot %d: %s is Rank %d, and Rank %d is known." -- bar, slot, spell link, ranks

-- TrainAll
L.TRAINALL_TITLE = "Train All"
L.TRAINALL_DESC = "Add a Train All button to the trainer window that learns everything you can "
    .. "learn and afford. A new profession is left for you to choose."
L.TRAINALL_BUTTON = "Train All"
L.TRAINALL_TOOLTIP = { "Learn %d skill for %s.", "Learn %d skills for %s." } -- count, money
L.TRAINALL_NOTHING = "Nothing here that you can learn and afford."

-- BuffTimers
L.BUFFTIMERS_TITLE = "Buff Timers"
L.BUFFTIMERS_DESC = "Show the time left on your buffs and debuffs as a clock, like 1:23, instead "
    .. "of rounded minutes like 2 m. It can also sort your buffs by time left and keep tracking "
    .. "buffs off the bar."
L.BUFFTIMERS_NOTICE = "In combat, Blizzard's own timer may show instead." -- a gray row atop the module
L.BUFFTIMERS_NOTICE_DESC = "In combat the game may hide aura times from addons. Then Blizzard's "
    .. "rounded timer shows until it can read them again."
L.BUFFTIMERS_BLIZZARD_OFF = "Blizzard's buff durations are off" -- a gray row atop the module, with a button
L.BUFFTIMERS_BLIZZARD_OFF_DESC = "Blizzard's buff durations are off, so no time shows under your "
    .. "buffs and debuffs, ours included."
L.BUFFTIMERS_LIMIT = "Show Clock"
L.BUFFTIMERS_LIMIT_DESC = "Which auras get a clock. Longer ones keep Blizzard's timer."
L.BUFFTIMERS_LIMIT_1M = "Under 1 Minute"
L.BUFFTIMERS_LIMIT_10M = "Under 10 Minutes"
L.BUFFTIMERS_LIMIT_1H = "Under 1 Hour"
L.BUFFTIMERS_LIMIT_ALL = "Always"
L.BUFFTIMERS_SORT = "Sort Buffs"
L.BUFFTIMERS_SORT_DESC = "Order your buffs by time left, so the next to run out sits at one end "
    .. "and buffs that never run out at the other. In a vertical bar, left is the top."
L.BUFFTIMERS_SORT_OFF = "Off"
L.BUFFTIMERS_SORT_LEFT = "Shortest on the Left"
L.BUFFTIMERS_SORT_RIGHT = "Shortest on the Right"
L.BUFFTIMERS_SORT_NOTICE = "In combat, buffs may go back to Blizzard's order." -- a gray row atop the module
L.BUFFTIMERS_SORT_NOTICE_DESC = "In combat the game may hide buff times from addons. A buff gained or "
    .. "lost then puts your buffs back in Blizzard's order until the times can be read again."
L.BUFFTIMERS_HIDE_TRACKING = "Hide Tracking Buffs"
L.BUFFTIMERS_HIDE_TRACKING_DESC = "Leave minimap tracking, such as Find Herbs and Find Minerals, off "
    .. "your buff bar. It still tracks, and you change it from the minimap's tracking menu."
L.BUFFTIMERS_HIDE_NOTICE = "In combat, a tracking buff may show again." -- a gray row atop the module
L.BUFFTIMERS_HIDE_NOTICE_DESC = "In combat the game may hide which buff is which from addons. A buff "
    .. "gained or lost then shows the tracking buff until they can be read again."

-- XPBarText
L.XPBARTEXT_TITLE = "XP Bar Text"
L.XPBARTEXT_DESC = "Show your experience on the experience bar all the time, with the percent, your rested "
    .. "XP, and the XP your quests will give, in green once turning them in would level you."
L.XPBARTEXT_ALWAYS = "Always Show Text"
L.XPBARTEXT_ALWAYS_DESC = "Show the text all the time. Turn it off to see it only while the "
    .. "mouse is over the bar, like Blizzard's."
L.XPBARTEXT_PERCENT = "Show Percent"
L.XPBARTEXT_PERCENT_DESC = "Show how far through the level you are, and what rested and quest XP "
    .. "come to, as a percent of the level."
L.XPBARTEXT_RESTED = "Show Rested XP"
L.XPBARTEXT_RESTED_DESC = "Show how much rested XP you have left."
L.XPBARTEXT_QUESTS = "Show Quest XP"
L.XPBARTEXT_QUESTS_DESC = "Show the XP the quests in your log give: only the ones ready to turn "
    .. "in, or all of them."
L.XPBARTEXT_QUESTS_COMPLETE = "Ready to Turn In"
L.XPBARTEXT_QUESTS_ALL = "All Quests"
L.XPBARTEXT_QUESTS_OFF = "Off"
L.XPBARTEXT_QUEST_COLOR = "Green When Quests Level You"
L.XPBARTEXT_QUEST_COLOR_DESC = "Show the quest XP text in green once turning those quests in "
    .. "would level you."
L.XPBARTEXT_RATE = "Show XP per Hour"
L.XPBARTEXT_RATE_DESC = "Show your XP per hour since you logged in and the time to level at that "
    .. "pace, once you've played a minute and gained some XP."
L.XPBARTEXT_QUEST_BAR ="Fill Bar with Ready Quests"
L.XPBARTEXT_QUEST_BAR_DESC = "Carry the bar on past your XP in green by the XP of the quests "
    .. "ready to turn in, the way rested XP is shown."
L.XPBARTEXT_SECTION_TEXT = "Text"
L.XPBARTEXT_SECTION_BAR = "Bar and Tooltip"
L.XPBARTEXT_TOOLTIP ="Detailed Tooltip"
L.XPBARTEXT_TOOLTIP_DESC = "Add to the bar's tooltip the XP left to level, your rested XP, the XP "
    .. "of your quests, and your XP per hour and time to level since you logged in."
L.XPBARTEXT_TIP_LEFT = "To Level:"
L.XPBARTEXT_TIP_RESTED = "Rested:"
L.XPBARTEXT_TIP_READY = "Quests Ready:"
L.XPBARTEXT_TIP_ALL = "All Quests:"
L.XPBARTEXT_TIP_RATE = "XP per Hour:"
L.XPBARTEXT_TIP_TIME = "Time to Level:"
L.XPBARTEXT_XP ="XP: %s / %s" -- current, needed for the level
L.XPBARTEXT_WITH_PERCENT = "%s (%d%%)" -- the XP text, its percent
L.XPBARTEXT_AMOUNT = "%s (%d%%)" -- an amount of XP, as a percent of the level
L.XPBARTEXT_RESTED_TEXT = "Rested: %s"
L.XPBARTEXT_QUESTS_TEXT = "Quests: %s"
L.XPBARTEXT_RATE_TEXT = "%s/hr (%s to level)" -- XP per hour, time to level as a clock

-- RepBarText
L.REPBARTEXT_TITLE = "Reputation Bar Text"
L.REPBARTEXT_DESC = "Show your reputation on the reputation bar all the time, with the percent and "
    .. "your standing. Its tooltip adds what's left to the next standing and what you've gained "
    .. "since you logged in."
L.REPBARTEXT_ALWAYS = "Always Show Text"
L.REPBARTEXT_ALWAYS_DESC = "Show the text all the time. Turn it off to see it only while the "
    .. "mouse is over the bar."
L.REPBARTEXT_PERCENT = "Show Percent"
L.REPBARTEXT_PERCENT_DESC = "Show how far through the standing you are."
L.REPBARTEXT_STANDING = "Show Standing"
L.REPBARTEXT_STANDING_DESC = "Show your standing, such as Friendly, after the faction's name."
L.REPBARTEXT_RATE = "Show Reputation per Hour"
L.REPBARTEXT_RATE_DESC = "Show your reputation per hour since you logged in and the time to the "
    .. "next standing at that pace."
L.REPBARTEXT_TOOLTIP = "Tooltip"
L.REPBARTEXT_TOOLTIP_DESC = "Give the bar a tooltip with your standing, the reputation left to the "
    .. "next one, and what you've gained since you logged in and at what pace."
L.REPBARTEXT_AUTO_WATCH = "Watch Faction You Gain With"
L.REPBARTEXT_AUTO_WATCH_DESC = "Move the bar to a faction when you gain reputation with it. A "
    .. "faction under a collapsed header in the Reputation window isn't seen."
L.REPBARTEXT_NAME_STANDING = "%s (%s)" -- the faction, your standing
L.REPBARTEXT_REP = "%s: %s / %s" -- the faction (and standing), reputation into it, what it needs
L.REPBARTEXT_WITH_PERCENT = "%s (%d%%)" -- the reputation text, its percent
L.REPBARTEXT_AMOUNT = "%s (%d%%)" -- an amount of reputation, as a percent of the standing
L.REPBARTEXT_RATE_TEXT = "%s/hr (%s to %s)" -- reputation per hour, time as a clock, the next standing
L.REPBARTEXT_TIP_STANDING = "Standing:"
L.REPBARTEXT_TIP_LEFT = "To %s:" -- the next standing
L.REPBARTEXT_TIP_SESSION = "This Session:"
L.REPBARTEXT_TIP_RATE = "Reputation per Hour:"
L.REPBARTEXT_TIP_TIME = "Time to %s:" -- the next standing
