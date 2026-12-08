local _, ns = ...
local L = ns.NewLocale("deDE")
if not L then
    return
end

-- Lib/Text.lua: lengths of time, for slider labels and price lines
L.TEXT_SECONDS = { "%d Sekunde", "%d Sekunden" }
L.TEXT_MINUTES = { "%d Minute", "%d Minuten" }
L.TEXT_HOURS = { "%d Stunde", "%d Stunden" }
L.TEXT_AGO_NOW = "gerade eben"
L.TEXT_AGO_MINUTES = "vor %d Min." -- minutes
L.TEXT_AGO_HOURS = "vor %d Std." -- hours
L.TEXT_AGO_DAYS = "vor %d T." -- days
L.TEXT_AGO_TODAY = "heute"
L.TEXT_YARDS = "%s m" -- a distance; the game's own words are used when it has them
L.SLIDER_YARDS = "%d m" -- a slider's value in yards, worded like TEXT_YARDS

-- Lib/ItemStats.lua: an Equip: bonus written as a plain stat, an amount and the stat's name
L.ITEMSTATS_SHORT = "+%s %s"
L.ITEMSTATS_SHORT_PERCENT = "+%s%% %s"
L.ITEMSTATS_SHORT_AND = "%s und %s" -- two short stats of one line

-- Lib/Fonts.lua: the game's fonts, in every font dropdown
L.FONT_FRIZQT = "Friz Quadrata"
L.FONT_ARIALN = "Arial Narrow"
L.FONT_SKURRI = "Skurri"
L.FONT_MORPHEUS = "Morpheus"

L.FONT_OUTLINE = "Umriss"
L.FONT_OUTLINE_DESC = "Ein Umriss um die Buchstaben, damit sie auf hellem Grund lesbar sind."
L.FONT_OUTLINE_DEFAULT = "Standard"
L.FONT_OUTLINE_NONE = "Keiner"
L.FONT_OUTLINE_THIN = "Dünn"
L.FONT_OUTLINE_THICK = "Dick"
L.FONT_OUTLINE_THICK_SLUG = "Ist Glatte Schrift an, wird Dick als Dünn gezeichnet: Die glatte Schrift "
    .. "des Spiels hat nur den dünnen Umriss."
L.FONT_SMOOTH = "Glatte Schrift"
L.FONT_SMOOTH_DESC = "Die Buchstaben mit dem Slug-Textrenderer des Spiels zeichnen, wie bei Blizzards "
    .. "Namensplaketten: glattere Kanten, vor allem mit Umriss."
L.FONT_SMOOTH_ON = "An"
L.FONT_SMOOTH_OFF = "Aus"
L.FONT_GLOBAL = "Global"
L.FONT_FACE_DEFAULT = "Standard"

-- Lib/Frames.lua: our windows' titles
L.FRAMES_WINDOW_TITLE = "%s %s" -- the addon's name (in gray), the window's title
-- Lib/Frames.lua: a box's look (Flight Timer's bar, Smart Buff's Reminder Button, and more)
L.FRAMES_BORDER = "Rahmen"
L.FRAMES_BORDER_ANY_DESC = "Zeichnet einen dünnen Rahmen darum, im Stil, den Rahmenstil wählt."
L.FRAMES_BORDER_STYLE = "Rahmenstil"
L.FRAMES_BORDER_STYLE_DESC = "Spielerrahmen: der dünne Bronzerand um die Leisten des "
    .. "Spielerrahmens und die Zauberleiste, auf Schwarz. Tooltip: der dünne Rahmen der Tooltips "
    .. "des Spiels, auf ihrem Dunkelblau."
L.FRAMES_BORDER_STYLE_HUD = "Spielerrahmen"
L.FRAMES_BORDER_STYLE_TOOLTIP = "Tooltip"
L.FRAMES_BORDER_SIZE = "Rahmenstärke"
L.FRAMES_BORDER_SIZE_DESC = "Wie dick der Rahmen ist. Ein dickerer wächst nach außen, sodass der "
    .. "Inhalt darin seinen Platz behält."
L.FRAMES_BACKGROUND = "Hintergrunddeckkraft"
L.FRAMES_BACKGROUND_DESC = "Wie deckend der Hintergrund ist. Bei niedrigeren Werten scheint das "
    .. "Spiel durch."

-- Lib/IconStyle.lua: how a module's own icon button looks (Smart Buff's Reminder Button, Quest
-- Item Button, Fishing Key's button)
L.ICONSTYLE_STYLE = "Symbolstil"
L.ICONSTYLE_STYLE_DESC = "Aktionsknopf: abgerundet, im Rahmen der Knöpfe auf Eurer Hauptaktionsleiste. "
    .. "Zugeschnitten: quadratisch, ohne den dünnen Rand, den das Symbol selbst mitbringt. Schlicht: "
    .. "das Symbol so, wie das Spiel es zeichnet."
L.ICONSTYLE_ACTION = "Aktionsknopf"
L.ICONSTYLE_CROPPED = "Zugeschnitten"
L.ICONSTYLE_PLAIN = "Schlicht"
L.ICONSTYLE_GLOW = "Leuchten"
L.ICONSTYLE_GLOW_DESC = "Ein Leuchten am Knopf, solange er zu sehen ist. Rand: der goldene Rand, der an "
    .. "einem Aktionsknopf aufleuchtet. Zauberalarm: das bewegte Leuchten um einen Aktionsknopf, "
    .. "dessen Zauber gerade benutzbar geworden ist."
L.ICONSTYLE_GLOW_NONE = "Keins"
L.ICONSTYLE_GLOW_EDGE = "Rand"
L.ICONSTYLE_GLOW_ALERT = "Zauberalarm"

-- Lib/Keys.lua: modifier keys, in every key dropdown
L.KEY_SHIFT = "Umschalt"
L.KEY_CTRL = "Strg"
L.KEY_ALT = "Alt"
L.KEY_NONE = "Keine"
-- Added to a key dropdown's description with the controller interface on; each %s is a trigger
-- as the player's controller shows it
L.KEY_PAD_NOTE = "Mit der Controller-Oberfläche haltet Ihr stattdessen %s oder %s gedrückt."
L.SKIP_KEY = "Taste zum Überspringen" -- the option of every module that a held key skips
-- A key binding in short, as a label in the corner of an action button: the modifiers, then the
-- key, run together ("SC" for Shift-C, "CM4" for Ctrl and mouse button 4). Keep each to a few
-- letters: the button is about four characters wide.
L.KEY_SHORT_SHIFT = "S"
L.KEY_SHORT_CTRL = "C"
L.KEY_SHORT_ALT = "A"
L.KEY_SHORT_META = "M" -- the Command key, on a Mac
L.KEY_SHORT_MOUSE = "M%s" -- a mouse button, by its number: M4, M5
L.KEY_SHORT_MOUSE_MIDDLE = "MMT" -- the middle mouse button
L.KEY_SHORT_WHEEL_UP = "RO" -- the mouse wheel rolled up
L.KEY_SHORT_WHEEL_DOWN = "RU"
L.KEY_SHORT_NUMPAD = "Z%s" -- a number pad key, by its digit or sign: N1, N+
L.KEY_SHORT_SPACE = "Leer"
L.KEY_SHORT_PAGEUP = "BAuf"
L.KEY_SHORT_PAGEDOWN = "BAb"
L.KEY_SHORT_INSERT = "Einfg"
L.KEY_SHORT_DELETE = "Entf"
L.KEY_SHORT_HOME = "Pos1"
L.KEY_SHORT_END = "Ende"
L.KEY_SHORT_BACKSPACE = "Rück"
L.KEY_SHORT_ESCAPE = "Esc"
L.KEY_SHORT_ENTER = "Eing"
L.KEY_SHORT_TAB = "Tab"
L.KEY_SHORT_CAPSLOCK = "Fest"
L.KEY_SHORT_UP = "Ob" -- the arrow keys
L.KEY_SHORT_DOWN = "Un"
L.KEY_SHORT_LEFT = "Li"
L.KEY_SHORT_RIGHT = "Re"

-- Lib/MapPins.lua: icons on the world map.
-- Click hints are written as Blizzard's instruction lines are: in angle brackets, the keys and the
-- click as separate words with no hyphen or plus, no full stop. One click to a line.
L.MAPPINS_HINT_WAYPOINT = "<Strg-Klick, um eine Kartenmarkierung zu setzen>"
-- The options of icons on the world map: their size, opacity, and whether continent maps show
-- them, the same in every module that has them.
L.MAPPINS_SIZE = "Symbolgröße"
L.MAPPINS_SIZE_DESC = "Wie groß die Symbole im Vergleich zu ihrer normalen Größe sind."
L.MAPPINS_OPACITY = "Deckkraft"
L.MAPPINS_OPACITY_DESC = "Wie deckend die Symbole sind. Bei niedrigeren Werten scheint die Karte "
    .. "durch."
L.MAPPINS_CONTINENTS = "Auf Kontinentkarten"
L.MAPPINS_CONTINENTS_DESC = "Zeigt sie auch auf den Kontinent- und Weltkarten an, nicht nur auf den "
    .. "Gebietskarten."
L.MAPPINS_MINIMAP = "Auf Minikarte zeigen"
L.TOOLTIP_ALIGN ="Ausrichtung"
L.TOOLTIP_ALIGN_RIGHT = "Rechter Rand"
L.TOOLTIP_ALIGN_INLINE = "Hinter der Beschriftung"
-- Lib/Sounds.lua: the alert sounds, in every Sound dropdown
L.SOUND_NAME = "Sound"
L.SOUND_PICK_PLAYS = "Bei der Auswahl wird der Sound abgespielt."
L.SOUND_OFF = "Aus"
L.SOUND_BUZZ = "Fehlersummer"
L.SOUND_DENIED = "Abgelehnt"
L.SOUND_HORN = "Kriegshorn"
L.SOUND_BOSS = "Bosswarnung"
L.SOUND_GM = "GM-Hinweis"
L.SOUND_ALARM = "Wecker"
L.SOUND_WHISPER = "Flüstern"

-- Core: /fpp and chat
L.ON = "an"
L.OFF = "aus"
L.MODULE_STATE = "%s ist %s." -- module name, on/off
L.MODULE_ALWAYS_ON = "%s ist ein Werkzeug und immer an." -- module title, such as Self Test
L.NO_MODULE = "Kein Modul mit dem Namen %s"
L.COMMAND_NEEDS_MODULE = "/fpp %s benötigt das Modul „%s“, das in den Einstellungen aus ist." -- command, title
L.SLASH_MODULES = "Module (/fpp toggle <name>, /fpp list):"
L.SLASH_OPEN = "öffnet die Einstellungen"
L.SLASH_LIST = "listet die Module auf und ob sie an sind"
L.SLASH_TOGGLE = "schaltet ein Modul oder eines seiner Kontrollkästchen an oder aus"
L.SLASH_RESET = "setzt alle Einstellungen zurück und lädt das Interface neu"
L.RESET_CONFIRM = "Alle Einstellungen von Forever++ auf Standard zurücksetzen und alles Gespeicherte "
    .. "löschen, etwa Auktionspreise und Flugzeiten? Das Interface wird dabei neu geladen."
L.SLASH_OPTIONS = "listet seine Optionen und ihre Werte auf"
L.SLASH_SET = "ändert eine davon (on/off, eine Auswahl oder eine Zahl)"
L.SLASH_TAKEN = "%s gehört schon einem anderen Addon, deshalb überlässt Forever++ es diesem Addon."

-- Core: /fpp options and /fpp set. The values typed (on, off, choice keys) stay as they are.
L.OPTIONS_HEADER = "%s ist %s. Optionen (/fpp set %s <option> <value>):" -- module, on/off, module
L.OPTIONS_NONE = "keine"
L.OPTIONS_DEBUG = ", Debug"
L.SET_USAGE = "Verwendung: /fpp set <module> <option> [value]"
L.MODULE_STATE_ALLOWED = "%s ist %s (on, off)." -- module name, on/off
L.NO_OPTION = "%s hat keine Option %s. /fpp options %s listet sie auf." -- module, option, module
L.OPTION_STATE = "%s %s ist %s." -- module, option, value
L.OPTION_STATE_ALLOWED = "%s %s ist |cffffd100%s|r (%s)." -- module, option, value, allowed values
L.CHAT_MESSAGES = "Chatnachrichten" -- a module's dropdown for what it says in chat by itself
L.CHAT_MESSAGES_GLOBAL = "Global" -- Chat Messages' choice: whatever the Text Style module's Chat Messages Style sets
L.CHAT_MESSAGES_OFF = "Aus" -- Chat Messages' choice that says nothing
L.CHAT_MESSAGES_ADDON = "Forever++-Stil" -- Chat Messages' choice: the line with the addon's name in front
L.CHAT_MESSAGES_GAME = "Wie das Spiel" -- Chat Messages' choice: the line as the game's own system messages, yellow

-- Lib/Profiles.lua: profiles, and /fpp profiles
L.PROFILES_DEFAULT = "Standard" -- the profile everyone starts with, which is always there
L.PROFILES_NAME_EMPTY = "Ein Profil braucht einen Namen."
L.PROFILES_NAME_TAKEN = "Es gibt schon ein Profil mit dem Namen %s." -- name
L.PROFILES_DEFAULT_ALWAYS = "Standard ist immer vorhanden und kann weder umbenannt noch gelöscht "
    .. "werden."
L.SLASH_PROFILE = "listet die Profile auf oder wechselt das Profil dieses Charakters"
L.PROFILES_HEADER = "Profile (/fpp profiles <name> zum Wechseln):"
L.PROFILES_CHARACTERS = { "%d Charakter", "%d Charaktere" } -- how many use a profile
L.PROFILES_SWITCHED = "Aktives Profil: %s" -- profile name
L.PROFILES_AFTER_COMBAT = "Wechsel zum Profil %s nach dem Kampf." -- profile name
L.PROFILES_NO_SUCH = "Kein Profil mit dem Namen %s. /fpp profiles listet sie auf." -- what was typed

-- Settings
-- The Modules page's groups of modules.
L.CATEGORY_CHARACTER = "Charakter"
L.CATEGORY_CHAT = "Chat"
L.CATEGORY_INTERFACE = "Interface"
L.CATEGORY_ITEMS = "Gegenstände"
L.CATEGORY_MAP = "Karte"
L.CATEGORY_QUESTS = "Quests"
L.CATEGORY_SYSTEM = "System"
L.CATEGORY_UNITS = "Einheiten" -- unit frames and nameplates
L.CATEGORY_OTHER = "Sonstiges"
L.CATEGORY_DEVELOPER = "Entwickler"
L.GROUP_BLURB_INTERFACE = "Leisten, Fenster und was auf dem Bildschirm ist"
L.GROUP_BLURB_UNITS = "Einheitenfenster, Namensplaketten und Einheiten-Tooltips"
L.GROUP_BLURB_ITEMS = "Taschen, Beute, Händler und das Auktionshaus"
L.GROUP_BLURB_MAP = "Weltkarte, Minikarte und Unterwegssein"
L.GROUP_BLURB_QUESTS = "Questverfolgung, Questlog und Questgeber"
L.GROUP_BLURB_CHAT = "Chatfenster, Nachrichten und Einladungen"
L.GROUP_BLURB_CHARACTER = "Eure Ausrüstung, Zauber und Berufe"
L.GROUP_BLURB_SYSTEM = "Forever++ selbst und der Spielclient"
L.GROUP_BLURB_DEVELOPER = "Werkzeuge zur Fehlersuche"
L.DEBUG = "Debug"
L.SETTINGS_AFTER_COMBAT = "Die Einstellungen öffnen sich nach dem Kampf."
L.ABOUT = "Über" -- the page with the version, links, credits, and commands
-- What a greyed-out option needs (`needs`), in red in its tooltip: an addon's or module's name
L.SETTINGS_NEEDS_ADDON = "Benötigt das Addon %s."
L.SETTINGS_NEEDS_MODULE = "Benötigt das eingeschaltete Modul „%s“."
L.SETTINGS_NEEDS_CLIENT = "Dieser Version des Spiels fehlt, was dafür nötig ist."
L.SETTINGS_NEEDS_LANGUAGE = "Nicht in der Sprache Eures Spiels: Nur die eigene Schrift des Spiels hat all ihre Buchstaben."
L.SETTINGS_NEEDS_CLASS = "Eure Klasse hat das nicht."
-- A notice on a module whose Blizzard frame the controller interface hides (ns.Gamepad.HidesNotice).
L.SETTINGS_CONTROLLER_HIDDEN = "Wirkungslos mit der Controller-Oberfläche."
L.SETTINGS_CONTROLLER_HIDDEN_DESC = "Die Controller-Oberfläche blendet aus, was dies ändert, und zeigt "
    .. "stattdessen ihr eigenes an. Solange sie an ist, bewirkt dies nichts."
-- And on one that needs a mouse, a held key, or a window its cursor can't reach (LimitedNotice).
L.SETTINGS_CONTROLLER_LIMITED = "Eingeschränkt mit der Controller-Oberfläche."
L.SETTINGS_CONTROLLER_LIMITED_DESC = "Manches oder alles hiervon braucht einen Mausklick, ein Ziehen, "
    .. "eine gehaltene Taste oder ein Fenster, das der Cursor des Controllers nicht erreicht, und "
    .. "bewirkt nichts, solange die Controller-Oberfläche an ist."
-- An option XP Bar Text and Reputation Bar Text share (Lib/StatusBars.lua)
L.STATUSBARS_SOLID = "Durchgehende Leiste"
L.STATUSBARS_SOLID_DESC = "Entfernt die Trennlinien, sodass die Leiste durchgehend ist."
-- The tooltip of the padlock in a locked module's checkbox's place
L.SETTINGS_LOCKED = "Ausgeschaltet und gesperrt: Das Spiel hat beschädigt, was dieses Modul tut. "
    .. "Seine Einstellungen sagen mehr dazu."
L.SETTINGS_OPTIONS = "Optionen" -- the header over its options
L.SETTINGS_NO_OPTIONS = "Dieses Modul hat keine Optionen."
L.SETTINGS_CONFLICT_GO = "Zu: %s" -- an option's name
L.PREVIEW_TITLE = "Vorschau" -- the header over it
L.PREVIEW_DESC = "Ein Beispiel mit erfundenem Inhalt, so gezeichnet, wie Eure Einstellungen gerade sind. Euer eigenes Interface bleibt, wie es ist."
L.PREVIEW_COMPARE = "Zum Vergleichen halten" -- a button
L.PREVIEW_COMPARE_DESC = "Haltet die Taste gedrückt, um das Beispiel ohne Forever++ zu sehen."
L.PREVIEW_EXAMPLE = "Beispiel im Chat:" -- over a line with made-up numbers: what a module that acts by itself says in chat
L.PREVIEW_RANGE = "Außer Reichweite" -- a checkbox: the sample target is too far away
L.PREVIEW_MANA = "Nicht genug Mana" -- a checkbox: the sample spell costs more mana than you have
L.PREVIEW_COOLDOWN = "Abklingzeit läuft" -- a checkbox: the sample spells are on cooldown
L.PREVIEW_MACRO = "Buff"
L.PREVIEW_LIVE_DESC = "Ein echter Tooltip, so gezeichnet, wie Eure Einstellungen gerade sind."
L.PREVIEW_TARGET = "Euer Ziel" -- a checkbox: the tooltip is your target's while you have one, else your own
L.PREVIEW_MOUSEOVER = "Unter dem Mauszeiger" -- a checkbox: the mouse is over one of the sample nameplates
L.PREVIEW_OTHER_TAB = "Anderer Reiter vorn" -- a checkbox: the sample chat window is shown with a tab other than General selected
L.PREVIEW_PLATE_QUEST = "Questgegner"
L.PREVIEW_PLATE_ENEMY = "Gegner"
L.PREVIEW_PLATE_CASTER = "Zauberwirker"
L.PREVIEW_PLATE_ELITE = "Elite"
L.PREVIEW_PLATE_RARE = "Rar"
L.PREVIEW_PLATE_BOSS = "Boss"
L.PREVIEW_PLATE_PLAYER = "Spieler"
L.PREVIEW_PLATE_HURT = "Verletzter Spieler"
L.PREVIEW_PLATE_NPC = "Freundlicher NSC"
L.PREVIEW_COMBAT = "Im Kampf" -- a checkbox: the sample is shown as it looks while you're in combat
L.PREVIEW_FULL = "Volle Gesundheit und volles Mana" -- a checkbox: the sample player has lost no health or mana
L.PREVIEW_DUNGEON = "In einem Dungeon" -- a checkbox: the sample is shown as it looks inside a dungeon
L.PREVIEW_AFTER_WHILE = "Nach einer Weile" -- a checkbox: the sample chat is shown once nothing new has been said for a while, when its lines fade out
L.PREVIEW_SHIFT_HELD = "Umschalt gehalten" -- a checkbox: the sample world map is shown as with the Shift key held down (its icons' tooltips show more)
L.PREVIEW_DETAIL_HELD = "Detailtaste gehalten" -- a checkbox: the sample world map is shown as with Zone Info's Detail Key held down (L.ZONEINFO_DETAIL_KEY)
L.PREVIEW_STANCE_BAR = "Haltungsleiste" -- a box on a sketch of the screen: where Blizzard's stance bar (stances, forms, auras) sits
L.PREVIEW_QUEST_1 = "Wölfe vor der Tür"
L.PREVIEW_QUEST_1_A = "%d/%d Wölfe getötet"
L.PREVIEW_QUEST_1_B = "%d/%d Wolfspelze"
L.PREVIEW_QUEST_2 = "Die verlorene Lieferung"
L.PREVIEW_QUEST_2_A = "%d/%d Kisten geborgen"
L.PREVIEW_QUEST_3 = "Ein Brief zum Überbringen"
L.PREVIEW_QUEST_4 = "Die Mine säubern"
L.PREVIEW_QUEST_4_A = "%d/%d Kobolde getötet"
L.PREVIEW_QUEST_5 = "Mehr Brot für die Taverne"
L.PREVIEW_QUEST_6 = "Kräuter für die Heilerin"
L.PREVIEW_QUEST_7 = "Ärger in der Tiefe"
L.PREVIEW_QUEST_8 = "Ein verlorener Ring"
-- A mark on an item or action button icon (Lib/ItemButtons.lua): its corner, size, and padding,
-- the same in every module that has one.
L.POSITION_TOPLEFT = "Oben links"
L.POSITION_TOPRIGHT = "Oben rechts"
L.POSITION_BOTTOMLEFT = "Unten links"
L.POSITION_BOTTOMRIGHT = "Unten rechts"
L.POSITION_TOP = "Oben"
L.POSITION_BOTTOM = "Unten"
L.POSITION_LEFT = "Links"
L.POSITION_RIGHT = "Rechts"
L.POSITION_CENTER = "Mitte"
L.POSITION_BEFORE_NAME = "Vor dem Namen"
L.POSITION_AFTER_NAME = "Nach dem Namen"
L.POSITION_DEFAULT = "Standardstelle"
L.POSITION_RESET = "Zurücksetzen"
L.NOTICE_OUT_OF_COMBAT = "Wirkt nur außerhalb des Kampfes."
L.NOTICE_WAITS_COMBAT = "Wartet auf das Ende des Kampfes."
L.ICONMARK_CORNER = "Ecke"
L.ICONMARK_PIXELS = "%d px" -- a size or padding slider's value
L.ICONMARK_SIZE_DESC = "Wie groß die Markierung auf einem Symbol voller Größe ist. Kleinere Symbole, "
    .. "etwa die des Auktionshauses, bekommen sie kleiner."
L.ICONMARK_PADDING = "Abstand"
L.ICONMARK_PADDING_DESC = "Wie weit die Markierung von ihrer Ecke nach innen rückt: Bei 2 rückt "
    .. "eine Markierung oben links 2 Pixel nach rechts und 2 nach unten."
-- Under a mark's Corner option while Upgrade Arrows has an arrow in the same corner
L.ICONMARK_CONFLICT_ARROW = "Verbesserungspfeile setzt seinen Pfeil ebenfalls in diese Ecke, "
    .. "sodass sich beide überdecken. Wählt für eines davon eine andere Ecke."
L.ICONMARK_CONFLICT_DOWN = "Verbesserungspfeile setzt seinen Abwärtspfeil ebenfalls in diese Ecke, "
    .. "sodass sich beide überdecken. Wählt für eines davon eine andere Ecke."
L.ICONMARK_SECTION_SHOW = "Anzeigen in" -- the header over the places a module marks items in
L.ICONMARK_SECTION_MARK = "Markierung"
L.ICONMARK_PLACE_BAGS = "Taschen"
L.ICONMARK_PLACE_MERCHANT = "Händler"
L.ICONMARK_PLACE_AUCTION = "Auktionshaus"
L.ICONMARK_PLACE_LOOT = "Beute"
L.ICONMARK_PLACE_QUESTS = "Questbelohnungen"
L.ICONMARK_PLACE_JOURNAL = "DungeonJournal" -- the addon's name
L.ICONMARK_PLACE_JOURNAL_DESC = "In den Beutelisten des Addons DungeonJournal."
L.ICONMARK_PLACE_POLESTAR = "Polestar" -- the addon's name
L.ICONMARK_PLACE_POLESTAR_DESC = "Auf den Gegenständen im Fenster des Addons Polestar: den Belohnungen eines Guides, den Questbelohnungen und der Bossbeute eines Dungeons und dem Gegenstand, den die Suche zeigt."
L.SETTINGS_TURN_ON = "Einschalten" -- the button on a "Blizzard's ... is off" row
L.SETTINGS_RESET = "Auf Standard zurücksetzen" -- the arrow at the end of an option's row while it's changed
L.SETTINGS_RESET_TO = "Standard: %s" -- what the option goes back to
L.SETTINGS_RESET_PAIR = "%s, %s" -- a checkbox's default, then its slider's, in one row
L.SETTINGS_CHECKED = "Angehakt" -- a checkbox's default
L.SETTINGS_UNCHECKED = "Nicht angehakt"
L.COLOR_CUSTOM_PICK = "Eigene..." -- a color dropdown's last entry, which opens the color picker
L.COLOR_CUSTOM = "Eigene" -- that entry, and the dropdown, once the player picked a color of their own
L.SETTINGS_NO_MATCH = "Nichts passt zu „%s“." -- the search text
L.SETTINGS_MORE_RESULTS = "und %d weitere" -- under a search's results: how many more it found than it lists
-- The Settings page: a tab per group, a module's head, and its parts
L.SETTINGS_GROUP_COUNT = "Module an: %d von %d" -- in a group tab's tooltip
L.SETTINGS_PARTS_ON = "%d von %d an" -- beside a module's title: how many of its parts are on
L.SETTINGS_OPTION_COUNT = { "%d Option", "%d Optionen" } -- at the end of a part's row
L.SETTINGS_MATCH_COUNT = { "%d Treffer", "%d Treffer" } -- on a module's bar in a search's results: how many of its parts and options were found
L.SETTINGS_OPEN_PAGE = "Seite öffnen" -- a button: opens the module's own page (CPU Profiler's, Debug's)
L.SETTINGS_OPEN = "Öffnen" -- a button beside the name of a part's own page
L.SETTINGS_EXAMPLES = "Beispiele" -- a checkbox in a module's head: shows or hides every module's previews and chat examples
L.SETTINGS_EXAMPLES_DESC = "Zeigt auf der Seite jedes Moduls eine Vorschau dessen, was es ändert, und was es im Chat schreibt."
L.SETTINGS_TOOLS = "Werkzeuge"
L.SETTINGS_TOOLS_BLURB = "Jede eigene Seite eines Moduls, an einem Ort" -- the tab's tooltip
L.SETTINGS_TOOL_NEEDS = "Schalte „%s“ ein, um diese Seite zu öffnen." -- a module's name, or "Module > Part"
-- The two places the Settings page is drawn: a window of our own, and the game's options.
L.SETTINGS_MODULE_DEFAULTS_ASK = "Die Optionen dieses Moduls auf die Standardwerte zurücksetzen?\n\n%s" -- the module's name
-- The states the Settings page's search can be narrowed to
L.SETTINGS_STATE_ALL = "Alle"
L.SETTINGS_STATE_ON = "An"
L.SETTINGS_STATE_OFF = "Aus"
L.SETTINGS_STATE_CHANGED = "Geändert"
L.SETTINGS_STATE_NEW = "Neu"
-- The section headers on the Debug module's page and the Debug module's own buttons stay English
-- (an [english] block in enUS).

-- Settings: the Profiles page
L.PROFILES = "Profile"
L.PROFILES_USES = "Profil von %s" -- a character's name, before the dropdown of its profile
L.PROFILES_USES_TITLE = "Profil dieses Charakters"
L.PROFILES_USES_DESC = "Das Profil, das %s verwendet. Was Ihr in Forever++ ändert, wird darin "
    .. "gespeichert, für jeden Charakter, der es verwendet." -- character
L.PROFILES_NEW_CHARACTERS = "Neue Charaktere verwenden"
L.PROFILES_NEW_CHARACTERS_DESC = "Das Profil, mit dem ein Charakter bei seiner ersten Anmeldung "
    .. "beginnt."
L.PROFILES_NEW = "Neues Profil"
L.PROFILES_NEW_DESC = "Erstellt ein Profil: als Kopie des gewählten, aus den Standardwerten oder aus "
    .. "der Vorlage: %s" -- a preset's name, or PRESETS_A_PRESET
L.PROFILES_NEW_ASK = "Benennt das neue Profil."
L.PROFILES_NEW_FROM = "Neues Profil: %s\nAls Kopie von %s, aus den Standardwerten oder aus der "
    .. "Vorlage: %s?" -- new name, selected profile, a preset's name or PRESETS_A_PRESET
L.PROFILES_PRESET = "Basiert auf" -- beside the dropdown of the preset a profile follows
L.PROFILES_PRESET_NONE = "Keiner" -- a profile based on no preset
L.PROFILES_PRESET_DESC = "Die Vorlage, der %s bei jeder Einstellung folgt, die Ihr nicht geändert "
    .. "habt. „Keiner“ behält die Einstellungen, wie sie sind, und folgt keiner mehr." -- profile
L.PROFILES_PRESET_AFTER_COMBAT = "Die Grundlage von %s wird nach dem Kampf geändert." -- profile
L.PRESETS_A_PRESET = "eine Vorlage" -- in PROFILES_NEW_DESC and PROFILES_NEW_FROM, with more than one
L.PRESETS_MORE = "Vorlagen ..." -- a popup button that opens a menu of every preset
L.PRESETS_NO_SUCH = "Keine Vorlage mit dem Namen %s." -- what was asked for
L.PRESETS_DEVELOPER_DESC = "Die Standardwerte, dazu die Module und Optionen, die der Entwickler "
    .. "verwendet."
L.PRESETS_OFF = "Alle Module aus" -- a preset: every module off, beside Recommended Defaults
L.PRESETS_OFF_DESC = "Jedes Modul aus. Forever++ ändert nichts, bis du Module einschaltest."
L.PRESETS_WELCOME = "Willkommen bei Forever++. Der empfohlene Standard ändert einiges an Blizzards "
    .. "eigenem Chat, an Tooltips, Stärkungszaubern und Einheitenfenstern und kann sich mit einem "
    .. "UI-Ersatz wie ElvUI überschneiden."
L.PROFILES_COPY_OF = "Kopie von %s" -- a profile
L.PROFILES_FROM_DEFAULTS = "Aus Standardwerten"
L.PROFILES_IN_USE = "Von diesem Charakter verwendet"
L.PROFILES_SUMMARY = "%d Module an, %d Einstellungen gegenüber Standard geändert."
L.PROFILES_USED_BY = "Verwendet von: %s" -- character names
L.PROFILES_UNUSED = "Kein Charakter verwendet es."
L.PROFILES_USE = "Für diesen Charakter"
L.PROFILES_USE_DESC = "Wechselt %s sofort und ohne Neuladen zum Profil %s." -- character, profile
L.PROFILES_RENAME = "Umbenennen"
L.PROFILES_RENAME_DESC = "Gibt %s einen anderen Namen." -- profile
L.PROFILES_RENAME_ASK = "%s umbenennen in:" -- profile
L.PROFILES_DELETE = "Löschen"
L.PROFILES_DELETE_DESC = "Löscht %s. Charaktere, die es verwenden, wechseln zurück zu Standard." -- profile
L.PROFILES_DELETE_ASK = "%s löschen? Charaktere, die es verwenden, wechseln zurück zu Standard." -- profile
L.PROFILES_CHARACTERS_HEADER = "Charaktere"
L.PROFILES_CHARACTER_LINE = "Stufe %d %s" -- level, class
L.PROFILES_THIS_CHARACTER = "dieser Charakter"
L.PROFILES_USES_OTHER = "verwendet %s" -- the profile another character uses
L.PROFILES_CHECK_DESC = "Anhaken, damit %s das Profil %s verwendet." -- character, profile
L.PROFILES_UNCHECK_DESC = "Abwählen, um %s zurück auf Standard zu setzen." -- character
L.PROFILES_ON_DEFAULT_DESC = "Jeder Charakter verwendet ein Profil. Um %s von Standard wegzunehmen, "
    .. "hakt ihn bei einem anderen Profil an." -- character
L.PROFILES_FORGET_HINT = "Rechtsklicken, um diesen Charakter zu vergessen."
L.PROFILES_FORGET_ASK = "%s vergessen? Er verschwindet aus dieser Liste, bis er sich wieder "
    .. "anmeldet." -- character
L.PROFILES_NOTE = "Ein Profil umfasst, welche Module an sind, ihre Einstellungen, wo Ihr die Rahmen "
    .. "von Forever++ im Bearbeitungsmodus und Fenster mit „Bewegliche Fenster“ platziert habt, und "
    .. "die Schnellschalter des Minikartenknopfs. Auktionspreise, Sammelvorkommen, gesehene Spieler "
    .. "und was jeder Charakter für sich behält, etwa Talentpläne, gehören nicht dazu."
L.PROFILES_SHARE = "Teilen"
L.PROFILES_EXPORT = "Exportieren"
L.PROFILES_EXPORT_DESC = "Zeigt %s als Textzeile zum Kopieren, zum Teilen oder Aufbewahren." -- profile
L.PROFILES_EXPORT_ASK = "%s als Text. Kopiert es mit Strg+C und schickt es jemandem oder behaltet "
    .. "es als Sicherung." -- profile
L.PROFILES_IMPORT = "Importieren"
L.PROFILES_IMPORT_DESC = "Fügt ein Profil ein, das jemand exportiert hat, als neues Profil oder "
    .. "anstelle von %s." -- profile
L.PROFILES_IMPORT_ASK = "Fügt mit Strg+V ein Profil ein, das jemand exportiert hat."
-- What the pasted text holds: name, Forever++ version, modules on, settings changed
L.PROFILES_IMPORT_FOUND = "%s, erstellt mit Forever++ %s.\n%d Module an, %d Einstellungen "
    .. "gegenüber Standard geändert."
L.PROFILES_IMPORT_NEW = "Als neues importieren"
L.PROFILES_IMPORT_REPLACE = "Ersetzen: %s" -- the selected profile
L.PROFILES_IMPORT_BAD = "Das ist kein Profil von Forever++. Kopiert die ganze Zeile und fügt sie "
    .. "erneut ein."
L.PROFILES_IMPORT_CANT = "Dieser Client kann komprimierte Profile nicht lesen."
L.PROFILES_IMPORT_NEWER = "Dieses Profil stammt aus einer neueren Version von Forever++. "
    .. "Aktualisiert, um es zu importieren."
L.PROFILES_IMPORTED = "Importiertes Profil" -- the name of an import whose own name is empty
L.PROFILES_IMPORT_DONE = "Importiert: %s" -- profile
L.PROFILES_MODULES_NOTE = "Profil: %s" -- beside the Modules page's title, with more than one
L.DEFAULTS_ASK_PROFILE = "Die Einstellungen von Forever++ im Profil %s auf Standard zurücksetzen? "
    .. "Jeder Charakter, der es verwendet, ändert sich mit." -- profile

-- Lib/Characters.lua: this account's characters, for Item Count's Other Characters and
-- Currency Bar's All Characters
L.CHARACTERS_FORGET = "Charakter vergessen"
L.CHARACTERS_FORGET_BUTTON = "Vergessen"
L.CHARACTERS_FORGET_DESC = "Wählt einen Eurer anderen Charaktere, etwa einen gelöschten, damit "
    .. "sein Gold und seine Gegenstände nicht mehr angezeigt werden. Er erscheint wieder, wenn er "
    .. "sich erneut anmeldet."
L.CHARACTERS_FORGET_ASK = "%s vergessen? Sein Gold und seine Gegenstände werden nicht mehr "
    .. "angezeigt, bis er sich wieder anmeldet." -- character
L.CHARACTERS_NONE = "Noch sind keine anderen Charaktere bekannt. Meldet Euch mit jedem einmal "
    .. "an, um ihn hinzuzufügen."
L.CHARACTERS_OTHER_REALM = "%s (%s)" -- a character's name, its realm

-- Settings: Changelog page. The notes themselves are in Changelog.lua.
L.CHANGELOG = "Änderungen"
L.CHANGELOG_RELEASE = "%s (%s)" -- version, date
L.CHANGELOG_UNRELEASED = "Unveröffentlicht"
L.CHANGELOG_SEARCH = "Änderungen suchen" -- gray text in the Changelog page's empty search box
L.CHANGELOG_BY_MODULE = "Nach Modul" -- checkbox that groups a release's notes under their modules
L.CHANGELOG_GENERAL = "Allgemein" -- heading, with By Module on, for notes about no one module
L.CHANGELOG_NO_MATCH = "Keine Änderungen passen zu „%s“." -- the search text
L.CHANGELOG_CHANGES = { "%d Änderung", "%d Änderungen" } -- how many entries a release has
L.CHANGELOG_ADDED = "Neu"
L.CHANGELOG_CHANGED = "Geändert"
L.CHANGELOG_FIXED = "Behoben"
L.CHANGELOG_REMOVED = "Entfernt"
L.CHANGELOG_CONTROLLER = "Controller-Oberfläche"
L.CHANGELOG_SETTINGS = "Einstellungen"
L.CHANGELOG_COMMANDS = "Befehle"

-- Settings: the About page
L.HOME_TAGLINE = "Kleine Ergänzungen und Änderungen am Standard-Interface für WoW Forever."
L.HOME_DEFAULTS = "Standard"
-- The popup of the Defaults button at the top right of the Modules, Changelog, and About pages
L.DEFAULTS_ASK = "Alle Einstellungen von Forever++ auf Standard zurücksetzen? Die übrigen "
    .. "Einstellungen des Spiels bleiben, wie sie sind."
L.DEFAULTS_DEVELOPER = "Standard des Entwicklers"
L.DEFAULTS_RECOMMENDED = "Empfohlener Standard"
L.DEFAULTS_RECOMMENDED_DESC = "Die Module, die die meisten Spieler wollen. Einige ändern Blizzards "
    .. "eigenen Chat, Tooltips, Stärkungszauber und Einheitenfenster und können sich mit einem "
    .. "UI-Ersatz wie ElvUI oder einem Addon für Einheitenfenster überschneiden."
L.HOME_MODULES_ON = "%d von %d Modulen an" -- on, total
L.HOME_GAME_BUILD = "Spiel %s (%s)" -- version, build
-- The Language dropdown on the About page. A language's own name is never translated (Core.lua).
L.LANGUAGE = "Sprache"
L.LANGUAGE_CLIENT = "Spielclient: %s" -- the client's language, as the dropdown names it
L.LANGUAGE_DESC = "Die Sprache der Texte von Forever++. „Spielclient“ folgt der Sprache des Spiels. Eine "
    .. "Änderung lädt das Interface neu."
L.LANGUAGE_WARNING = "Eine Sprache, in der das Spiel nicht läuft, wird womöglich nicht überall "
    .. "dargestellt: Zeichen können als Kästchen erscheinen, und die spieleigenen Begriffe in Forever++ "
    .. "bleiben englisch."
L.LANGUAGE_RELOAD = "Forever++ auf %s anzeigen? Das Interface wird dabei neu geladen." -- the language's name
L.HOME_LINKS = "Links"
L.HOME_LINK_CURSEFORGE = "CurseForge"
L.HOME_LINK_WAGO = "Wago"
L.HOME_LINK_SOURCE = "Quellcode"
L.HOME_LINK_RELEASES = "Versionen"
L.HOME_LINK_BUG = "Fehler melden"
L.HOME_LINK_REQUEST = "Wunsch"
L.HOME_LINK_HINT = "Klickt auf einen, um seinen Link zu kopieren."
L.HOME_COPY = "Drückt Strg+C, um den Link zu kopieren."
L.HOME_CREDITS = "Mitwirkende"
L.HOME_AUTHOR = "Autor"
L.HOME_FIXES = "Fehlerbehebungen" -- what someone in the credits added
L.HOME_RUSSIAN = "Russische Übersetzung" -- what someone in the credits added
L.HOME_TESTING = "Fehlermeldungen und Tests" -- what someone in the credits added
L.HOME_EVERYONE = "Alle" -- the last name in the credits: the players
L.HOME_EVERYONE_THANKS = "Danke für die vielen Fehlermeldungen, Wünsche und Rückmeldungen."
L.HOME_WORKS_WITH = "Funktioniert mit"
L.HOME_QUEST_DATA = "Questdaten für %s" -- the modules that read QuestieDB
L.HOME_SUPPORT = "Zusätzliche Unterstützung in %s" -- the module or option another addon adds to
L.HOME_COMMANDS = "Befehle"
L.HOME_COMMANDS_GENERAL = "Allgemein" -- the commands no one module owns
L.HOME_COMMANDS_SEARCH = "Suchen"
L.HOME_COMMANDS_HINT = "<Klicken, um einen Befehl in den Chat zu schreiben>"

-- Edit Mode dialog for our own frames (Lib/EditMode.lua)
L.EDITMODE_SCALE = "Skalierung"
L.EDITMODE_SCALE_DESC = "Wie groß es auf dem Bildschirm ist, dieselbe wie seine „Skalierung“ im "
    .. "Bearbeitungsmodus." -- a frame's Scale on its Settings page
L.EDITMODE_SECTION = "Rahmen" -- the section with a frame's scale, layout, and look on its Settings page
L.SECTION_TOOLTIPS = "Tooltips"
L.SECTION_TEXT = "Text"
L.SECTION_ICONS = "Symbole"
L.SECTION_MINIMAP = "Minikarte"
L.SECTION_CHAT = "Chat"
L.SECTION_NAMECOLORS = "Namensfarben"
L.SECTION_BAR_TOOLTIP = "Leiste und Tooltip"
L.SECTION_MORE_LINES = "Weitere Zeilen"
L.SWAP_CLICKS = "Klick und Rechtsklick tauschen"

-- The gray row on a module another addon adds (Lib/Plugins.lua)
L.PLUGIN_NOTICE = "Von einem anderen Addon hinzugefügt."
L.PLUGIN_NOTICE_ADDON = "Vom Addon %s hinzugefügt." -- the addon's folder name
L.PLUGIN_NOTICE_DESC = "Dieses Modul gehört nicht zu Forever++: Ein anderes Addon fügt es hier "
    .. "hinzu. Meldet Probleme damit dem Autor jenes Addons."
-- Gray rows on a module that reads the QuestieDB addon's data (Lib/QuestieDB.lua)
L.QUESTIEDB_NEEDED = "Benötigt das Addon QuestieDB."
L.QUESTIEDB_NEEDED_DESC = "Seine Daten zu Quests, Kreaturen, Gegenständen und Objekten kommen aus "
    .. "QuestieDB, einem eigenen Addon. Ladet es herunter, installiert es, schaltet es in der "
    .. "Addon-Liste ein und ladet neu. Bis dahin lässt sich dieses Modul nicht einschalten."
L.QUESTIEDB_LOCKED = "Gesperrt: Dieses Modul benötigt das Addon QuestieDB. Ladet es herunter und "
    .. "ladet neu."
L.QUESTIEDB_PROBLEM = "Diese Version von QuestieDB passt nicht zu Forever++."
L.QUESTIEDB_PROBLEM_DESC = "QuestieDB ist an, antwortet aber nicht so, wie Forever++ es liest. "
    .. "Aktualisiert das ältere der beiden."
L.QUESTIEDB_UNUSED = "QuestieDB ist unter Kompatible Addons ausgeschaltet."
L.QUESTIEDB_UNUSED_DESC = "QuestieDB ist installiert, aber Kompatible Addons oder sein Teil QuestieDB "
    .. "ist aus, also wird nichts daraus gelesen."
