-- English text for the map modules and the map helpers. Locales/enUS/Core.lua says how locale
-- files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- Instances (Lib), shown in map tooltips and panels
L.INSTANCES_LEVEL = "Level %d"
L.INSTANCES_LEVELS = "Level %d-%d" -- lowest, highest
L.INSTANCES_RANGE = "%d-%d" -- lowest, highest

-- WorldMap: one module, a part each for Points of Interest, Zone Info, Unexplored Areas, and
-- Coordinates. Each part's title heads its section in Settings, over its Enabled checkbox.
L.WORLDMAP_TITLE = "World Map" -- [game: WORLDMAP_BUTTON]
L.WORLDMAP_DESC = "Add to the world map: points of interest, a zone info panel, unexplored areas, "
    .. "and coordinates. Each has its own Enabled checkbox below."
L.WORLDMAP_OPENMAP = "Icons Across OpenMap's Map"
L.WORLDMAP_OPENMAP_DESC = "With the OpenMap addon, show every Forever++ icon from the zones beside "
    .. "the one in the middle of its map too, not only that zone's: quests, gathering nodes, "
    .. "townsfolk, and points of interest."

-- PointsOfInterest. Place names on the map come from the game, or from Data/PointsOfInterest.lua.
L.WORLDMAP_FILTER_TRAVEL = "Boats and Zeppelins" -- one checkbox for both, in the world map's filter menu
L.POI_TITLE = "Points of Interest"
-- Debug's button that lists the dungeons the map doesn't place yet
L.POI_FIND = "Find New Dungeons"
L.POI_FIND_BUTTON = "Find"
L.POI_FIND_DESC = "List in chat every dungeon and raid the game knows that the map doesn't show "
    .. "yet: entrances the game places, with their spot, and ones only the dungeon finder or "
    .. "the Group Finder lists."
L.POI_FIND_ENTRANCE = "Entrance: %s, %s %.1f, %.1f" -- dungeon, zone, x, y
L.POI_FIND_FINDER = "Known, but no entrance on the map: %s (%s)" -- dungeon, levels
L.POI_FIND_ACTIVITY = "In the Group Finder: %s (%s, %d-%d, instance %d)" -- name, category, levels, ID
L.POI_FIND_NONE = "Every dungeon and raid the game knows is on the map already."
-- [english]
-- Debug's button that prints a row for Data/ZoneCrossings.lua
L.POI_CROSSING_ROW = "Zone Crossing Row"
L.POI_CROSSING_ROW_BUTTON = "Print"
L.POI_CROSSING_ROW_DESC = "Print where you stand and the way you face as a row for "
    .. "Data/ZoneCrossings.lua. Stand where the arrow should be, face the way out, and open the "
    .. "world map on the zone it leads into so the row names it."
-- map ID, its name, x, y, the map it leads to (or ?), angle, that map's name (or ?)
L.POI_CROSSING_ROW_LINE = "[%d] (%s): { %.1f, %.1f, %s, %d }, -- to %s"
L.POI_CROSSING_ROW_NONE = "Can't tell where you stand or which way you face here."
-- [/english]
-- Smaller headers over its options in Settings
L.POI_SECTION_INSTANCES = "Dungeons and Raids"
L.POI_SECTION_TRAVEL = "Cities and Travel"
L.POI_SECTION_OTHER = "Other"
L.POI_DESC = "Show dungeons, raids, capital cities, flight masters, boats, zeppelins, spirit "
    .. "healers, and Skyborne ley lines on the world map."
L.POI_DUNGEONS = "Dungeons" -- [game: DUNGEONS]
L.POI_DUNGEONS_DESC = "Dungeon entrances, with their level range colored against yours."
L.POI_RAIDS = "Raids" -- [game: RAIDS]
L.POI_RAIDS_DESC = "Raid entrances."
L.POI_DUNGEON_MAPS = "Dungeon Maps"
L.POI_DUNGEON_MAPS_DESC = "Click a dungeon or raid icon to see its map, drawn from the game's own "
    .. "map art. One the game has no art for opens in the DungeonJournal addon, if you have it."
L.POI_DUNGEON_MAPS_HINT = "<Click to see its map>"
L.POI_DUNGEON_MAPS_FIRST = "Map From"
L.POI_DUNGEON_MAPS_FIRST_DESC = "Whose map a click shows when both have one: the game's own art "
    .. "over the world map, or the DungeonJournal addon's, which marks the bosses. The other is "
    .. "used for a dungeon the first has no map of."
L.POI_DUNGEON_MAPS_FIRST_GAME = "The Game's Art"
L.POI_DUNGEON_MAPS_FIRST_JOURNAL = "DungeonJournal"
L.DUNGEONMAPS_PREVIOUS = "Previous" -- the floor before, on a dungeon's map
L.DUNGEONMAPS_NEXT = "Next"
-- With the controller interface on; %s is the button as the player's controller shows it
L.DUNGEONMAPS_NEXT_PAD = "Next %s"
L.DUNGEONMAPS_WING = "%s: %s" -- an instance and one of its wings, "Dire Maul: East"
L.DUNGEONMAPS_DM_EAST = "East"
L.DUNGEONMAPS_DM_WEST = "West"
L.DUNGEONMAPS_DM_NORTH = "North"
L.DUNGEONMAPS_SM_GRAVEYARD = "Graveyard"
L.DUNGEONMAPS_SM_LIBRARY = "Library"
L.DUNGEONMAPS_SM_ARMORY = "Armory"
L.DUNGEONMAPS_SM_CATHEDRAL = "Cathedral"
L.POI_CAPITALS = "Capital Cities"
L.POI_CAPITALS_DESC = "Stormwind, Ironforge, Darnassus, Orgrimmar, Thunder Bluff, and the "
    .. "Undercity: our icons, with the city's dungeons in the tooltip (Blizzard's are then "
    .. "hidden), Blizzard's own city icons, or neither."
L.POI_CAPITALS_OURS = "Forever++"
L.POI_CAPITALS_BLIZZARD = "Blizzard"
L.POI_CAPITALS_OFF = "Off"
L.POI_FLIGHT = "Flight Masters"
L.POI_FLIGHT_DESC = "Flight masters of your faction, and ones that fly for both."
L.POI_SHIPS = "Boats"
L.POI_SHIPS_DESC = "Boat docks, with where the boat goes."
L.POI_ZEPPELINS = "Zeppelins"
L.POI_ZEPPELINS_DESC = "Zeppelin towers, with where the zeppelin goes."
L.POI_TRAMS = "Deeprun Tram" -- [game: DUNGEON_FLOOR_DEEPRUNTRAM1]
L.POI_TRAMS_DESC = "The Deeprun Tram's stations in Stormwind and Ironforge, at the boats' size."
L.POI_CROSSINGS = "Zone Crossings"
L.POI_CROSSINGS_DESC = "Arrows where a road, a tunnel, a pass, or open ground leads out of a zone "
    .. "into the next one, pointing the way. Click one to see that zone's map. Worked out from the "
    .. "game's map files (its roads, its tunnels, and the lie of the land), so a few ways are "
    .. "missed, such as a city's lift or a gate into a city inside a mountain."
L.POI_CROSSING_ICON = "Arrow Style"
L.POI_CROSSING_ICON_DESC = "How the arrows look: the minimap's gold quest arrow, a green arrow, "
    .. "or a large yellow arrow."
L.POI_CROSSING_ICON_GOLD = "Gold"
L.POI_CROSSING_ICON_GREEN = "Green"
L.POI_CROSSING_ICON_LARGE = "Large"
L.POI_CROSSING_ROUGH = "Rough Paths"
L.POI_CROSSING_ROUGH_DESC = "Also mark ways with no road that take a steep climb or a swim. "
    .. "Some are real ramps and fords, and some are only hillsides."
L.POI_TRAVEL_CLICKS = "Click for Next Stop"
L.POI_TRAVEL_CLICKS_DESC = "Click a boat, zeppelin, or the tram to see the map of its next stop."
L.POI_SPIRIT = "Spirit Healers"
L.POI_SPIRIT_DESC = "Spirit healers, where you can come back to life after dying."
L.POI_OTHER_FACTION = "Other Faction"
L.POI_OTHER_FACTION_DESC = "Also show the other faction's flight masters, boats, and zeppelins."
L.POI_LEYLINES = "Ley Lines"
L.POI_LEYLINES_DESC = "Ley lines (High Order Skyborne) and elemental convergences (Windshaper "
    .. "Skyborne), saved where a Skyborne on this account got the 15-minute buff from Read Ley "
    .. "Line or Skysight. Shown to a Skyborne for their own kind, to every character, or to none."
L.POI_LEYLINES_SKYBORNE = "Skyborne"
L.POI_LEYLINES_EVERYONE = "Everyone"
L.POI_LEYLINES_OFF = "Off"
L.POI_LEYLINE_ICON = "Ley Line Icon"
L.POI_LEYLINE_ICON_DESC = "How ley lines look on the map: the blue swirl the minimap shows for "
    .. "one, or a purple orb. Elemental convergences stay an orange orb."
L.POI_LEYLINE_ICON_PORTAL = "Portal"
L.POI_LEYLINE_ICON_ORB = "Orb"
L.POI_CHAT_DESC = "Say in chat when a new ley line or elemental convergence is saved."
L.POI_LEYLINES_FORGET = "Saved Ley Lines"
L.POI_LEYLINES_FORGET_BUTTON = "Clear"
L.POI_LEYLINES_FORGET_DESC = "Forget every ley line and elemental convergence saved on this account."
L.POI_LEYLINES_FORGET_CONFIRM = "Forget every saved ley line and elemental convergence?"
L.POI_LEYLINES_FORGET_DONE = "Saved ley lines and elemental convergences cleared."
L.POI_LEYLINE_SAVED = "Ley line saved on the map in %s." -- a zone
L.POI_CONVERGENCE_SAVED = "Elemental convergence saved on the map in %s." -- a zone
-- Tooltips
L.POI_DUNGEON = "Dungeon"
L.POI_RAID = "Raid"
L.POI_CAPITAL = "Capital City"
L.POI_PART = "%s (%s)" -- an instance, which entrance
L.POI_MAIN_GATE = "Main Gate"
L.POI_SERVICE_GATE = "Service Gate"
L.POI_NORTH = "North"
L.POI_EAST = "East"
L.POI_WEST = "West"
L.POI_FLIGHT_MASTER = "Flight Master" -- [game: MINIMAP_TRACKING_FLIGHTMASTER]
L.POI_FLIGHT_UNLEARNED = "Not learned yet"
L.POI_SHIP_TO = "Boat to %s" -- a place
L.POI_ZEPPELIN_TO = "Zeppelin to %s" -- a place
L.POI_TRAM_TO = "Deeprun Tram to %s" -- a city
L.POI_VIA = "Stops at %s first" -- a place, on a boat's way
L.POI_TRAVEL_HINT = "<Click to see its next stop>"
L.POI_CROSSING = "Zone Crossing"
L.POI_CROSSING_ROUGH_KIND = "Rough Path"
L.POI_CROSSING_HINT = "<Click to see the zone's map>"
L.POI_SPIRIT_HEALER = "Spirit Healer"
L.POI_LEYLINE = "Ley Line"
L.POI_CONVERGENCE = "Elemental Convergence"
L.POI_LEYLINE_CAST = "Cast %s here" -- a spell

-- ZoneInfo
L.ZONEINFO_TITLE = "Zone Info"
-- Smaller headers over its options in Settings
L.ZONEINFO_SECTION_GENERAL = "General"
L.ZONEINFO_SECTION_ZONE = "Zone"
L.ZONEINFO_SECTION_PROFESSIONS = "Professions"
L.ZONEINFO_DESC = "Show a zone's level range, whose territory it is, its dungeons, the fishing skill, "
    .. "and the herbs, ore, and skinning in it, in a corner of the world map."
L.ZONEINFO_POSITION = "Position"
L.ZONEINFO_POSITION_DESC = "Where on the world map the panel sits: a corner, or the middle of an edge. On the right side the icons move to the right and the text lines up on the right."
L.ZONEINFO_TOPLEFT = "Top Left"
L.ZONEINFO_TOP = "Top Center"
L.ZONEINFO_TOPRIGHT = "Top Right"
L.ZONEINFO_LEFT = "Middle Left"
L.ZONEINFO_RIGHT = "Middle Right"
L.ZONEINFO_BOTTOMLEFT = "Bottom Left"
L.ZONEINFO_BOTTOM = "Bottom Center"
L.ZONEINFO_BOTTOMRIGHT = "Bottom Right"
L.ZONEINFO_OPACITY = "Opacity"
L.ZONEINFO_OPACITY_DESC = "How see-through the panel is, so the map shows through it."
L.ZONEINFO_FOLD_BUTTON_SHOW = "Fold Button"
L.ZONEINFO_FOLD_BUTTON_SHOW_DESC = "Show the minus button that folds the panel down, and the plus button that opens it again. Without it the panel is always open."
L.ZONEINFO_FOLD_TO = "When Folded"
L.ZONEINFO_FOLD_TO_DESC = "What the panel keeps after you click its minus button: the zone's name and level range, or only the plus button that opens it again."
L.ZONEINFO_FOLD_TITLE = "Zone Name"
L.ZONEINFO_FOLD_BUTTON = "Only the Button"
L.ZONEINFO_HOVER = "On Continent Maps"
L.ZONEINFO_HOVER_DESC = "On a continent map, show the zone under the cursor."
L.ZONEINFO_HIDE_LABEL = "Hide the Map's Zone Name"
L.ZONEINFO_HIDE_LABEL_DESC = "On a continent map, hide the zone name the game shows at the top of "
    .. "the map while this panel shows the same zone. Names of dungeons and other icons still show."
L.ZONEINFO_LEVELS = "Level Range"
L.ZONEINFO_LEVELS_DESC = "The zone's level range, colored against your level like quests."
L.ZONEINFO_FISHING = "Fishing" -- [game: FISHING]
L.ZONEINFO_FISHING_DESC = "The Fishing skill the zone's waters need: red while yours is lower, green once "
    .. "it's enough."
L.ZONEINFO_HERBS = "Herbs"
L.ZONEINFO_HERBS_DESC = "The herbs in the zone. With Herbalism they're colored against your skill "
    .. "like Gathering Skill Tooltips."
L.ZONEINFO_ORE = "Ore"
L.ZONEINFO_ORE_DESC = "The ore in the zone. With Mining it's colored against your skill."
L.ZONEINFO_SKINNING = "Skinning" -- [game: SKINNING]
L.ZONEINFO_SKINNING_DESC = "The Skinning the zone's beasts need, from its level range."
L.ZONEINFO_SHOW_OFF = "Off"
L.ZONEINFO_SHOW_KNOWN = "With the Profession"
L.ZONEINFO_SHOW_ALWAYS = "Always"
L.ZONEINFO_SHOW_KEY = "Hold Detail Key"
L.ZONEINFO_DETAIL_KEY = "Detail Key"
L.ZONEINFO_DETAIL_KEY_DESC = "The key that shows the rows set to Hold Detail Key while you hold it. Herbs, ore, and skinning still need the profession."
L.ZONEINFO_FACTION = "Territory"
L.ZONEINFO_FACTION_DESC = "Who holds the zone, in the colors the game uses when you enter it: green "
    .. "for your faction, red for the other, orange for contested. On the zone's name, or on a "
    .. "line of its own."
L.ZONEINFO_FACTION_NAME = "Name Color"
L.ZONEINFO_FACTION_LINE = "Own Line"
L.ZONEINFO_TERRITORY_ALLIANCE = "Alliance Territory"
L.ZONEINFO_TERRITORY_HORDE = "Horde Territory"
L.ZONEINFO_CONTESTED = "Contested Territory"
L.ZONEINFO_DUNGEONS = "Dungeons" -- [game: DUNGEONS]
L.ZONEINFO_DUNGEONS_DESC = "The dungeons and raids whose entrance is in the zone, with their level "
    .. "range colored against yours."
L.ZONEINFO_SIZE = "Size"
L.ZONEINFO_SIZE_DESC = "How big the panel is, compared with its normal size."
L.ZONEINFO_FOLD = "Show Less"
L.ZONEINFO_UNFOLD = "Show More"
L.ZONEINFO_TITLE_LEVELS = "%s  %s" -- zone, its levels ("10-20")
L.ZONEINFO_RANGE = "%s-%s" -- lowest, highest
L.ZONEINFO_SKILL = "%s %s" -- profession, skill needed ("Fishing 55")
L.ZONEINFO_FISHING_NAME = "Fishing" -- until the client gives its own name [game: FISHING]
L.ZONEINFO_SKINNING_NAME = "Skinning" -- [game: SKINNING]
L.ZONEINFO_LIST_SEPARATOR = ", "

-- UnexploredAreas
L.UNEXPLORED_TITLE = "Unexplored Areas"
L.UNEXPLORED_DESC = "Show the parts of zone maps you haven't explored yet, on the world map and "
    .. "the zone map."
L.UNEXPLORED_TINT = "Tint"
L.UNEXPLORED_TINT_DESC = "Tint unexplored areas so they stand apart from the ones you've "
    .. "explored. Off shows them just like explored areas."
L.UNEXPLORED_STRENGTH = "Tint Strength"
L.UNEXPLORED_STRENGTH_DESC = "How strong the tint is."
L.UNEXPLORED_COLOR = "Tint Color"
L.UNEXPLORED_COLOR_DESC = "The color of the tint."
L.UNEXPLORED_BLUE = "Blue"
L.UNEXPLORED_GRAY = "Gray"
L.UNEXPLORED_GOLD = "Gold"
L.UNEXPLORED_GREEN = "Green"
L.UNEXPLORED_RED = "Red"
L.UNEXPLORED_PURPLE = "Purple"

-- Coordinates
L.COORDS_TITLE = "Coordinates"
L.COORDS_DESC = "Show the world map's coordinates in its title bar instead of the bottom left "
    .. "corner: yours on the left, the cursor's on the right."
-- These three are Blizzard's own checkboxes, shown here too.
L.COORDS_PLAYER = "Player Coordinates"
L.COORDS_PLAYER_DESC = "Show where you are. This is Blizzard's Player Coordinates setting in its "
    .. "Interface options: changing it here changes it there too."
L.COORDS_CURSOR = "Cursor Coordinates"
L.COORDS_CURSOR_DESC = "Show where the cursor points on the map. This is Blizzard's Cursor "
    .. "Coordinates setting in its Interface options: changing it here changes it there too."
L.COORDS_TENTHS = "Tenths"
L.COORDS_TENTHS_DESC = "Show coordinates to a tenth, like 45.3, 62.8. This is Blizzard's setting "
    .. "in its Interface options: changing it here changes it there too."

-- HideFilterReset
L.HIDEFILTERRESET_TITLE = "Hide Filter Reset"
L.HIDEFILTERRESET_DESC = "Hide the reset button on the world map's filter dropdown, which shows "
    .. "whenever a filter is off."

-- HideMinimapButtons
L.HIDEMINIMAPBUTTONS_TITLE = "Hide Minimap Buttons"
L.HIDEMINIMAPBUTTONS_DESC = "Hide the buttons addons put around the minimap until the mouse is over "
    .. "the minimap or one of them, and fade them in and out."
L.HIDEMINIMAPBUTTONS_OWN = "Forever++'s Button"
L.HIDEMINIMAPBUTTONS_OWN_DESC = "Hide Forever++'s own minimap button the same way. While it stays, "
    .. "the mouse over it shows the other buttons too."
L.HIDEMINIMAPBUTTONS_BLIZZARD = "Blizzard's Buttons"
L.HIDEMINIMAPBUTTONS_BLIZZARD_DESC = "Hide the calendar, tracking, and addon compartment buttons "
    .. "the same way. The mail icon always shows."

-- SquareMinimap
L.SQUAREMINIMAP_TITLE = "Square Minimap"
L.SQUAREMINIMAP_DESC = "Make the minimap square, with a square border in place of its round frame. "
    .. "Minimap buttons and Forever++'s minimap icons follow the square edge."
L.SQUAREMINIMAP_BORDER = "Border"
L.SQUAREMINIMAP_BORDER_DESC = "The border around the square minimap, in Blizzard's own art. Faction "
    .. "is the Alliance or Horde war table's."
L.SQUAREMINIMAP_BORDER_METAL = "Metal" -- the generic metal frame
L.SQUAREMINIMAP_BORDER_DIAMOND = "Diamond" -- the diamond-studded metal of dialogs
L.SQUAREMINIMAP_BORDER_WOOD = "Wood"
L.SQUAREMINIMAP_BORDER_FACTION = "Faction" -- Alliance or Horde, by the player's side
L.SQUAREMINIMAP_BORDER_DRAGON = "Dragon Isles"
L.SQUAREMINIMAP_BORDER_ORIBOS = "Oribos"
L.SQUAREMINIMAP_BORDER_DIALOG = "Stone" -- the dialog border
L.SQUAREMINIMAP_BORDER_GOLD = "Gold" -- the gold dialog border
L.SQUAREMINIMAP_BORDER_ACHIEVEMENT = "Achievement" -- the achievement window's wood border
L.SQUAREMINIMAP_BORDER_TOOLTIP = "Thin" -- the tooltip border
L.SQUAREMINIMAP_BORDER_NONE = "None"
L.SQUAREMINIMAP_BORDER_SCALE = "Border Size"
L.SQUAREMINIMAP_BORDER_SCALE_DESC = "How big the border's art is."
L.SQUAREMINIMAP_GAP = "Space Above"
-- [quotes: HUD_EDIT_MODE_SETTING_MINIMAP_HEADER_UNDERNEATH]
L.SQUAREMINIMAP_GAP_DESC ="How far the map sits from the zone name, tracking, and calendar above it "
    .. "(below it, with Edit Mode's Header Underneath)."
L.SQUAREMINIMAP_SUN = "Day and Night" -- the sun and moon indicator on the minimap
L.SQUAREMINIMAP_SUN_KEY = "Move the Sun"
L.SQUAREMINIMAP_SUN_KEY_DESC = "Hold this key and drag the day and night indicator to move it. "
    .. "Right-click it with the key held to put it back."
L.SQUAREMINIMAP_SUN_OFF = "Off"
L.SQUAREMINIMAP_SUN_HINT = "<Drag to move it>\n<Right click to put it back>"
L.SQUAREMINIMAP_SUN_RESET_NAME = "Day and Night Indicator"
L.SQUAREMINIMAP_SUN_RESET = "Reset Position" -- [game: RESET_POSITION]
L.SQUAREMINIMAP_SUN_RESET_DESC = "Put the day and night indicator back by the minimap's top right "
    .. "corner."
L.SQUAREMINIMAP_MAIL = "Mail Icon"
L.SQUAREMINIMAP_MAIL_DESC = "Where the mail icon sits: in a corner of the square map, or where "
    .. "Blizzard puts it, under the zone name."
L.SQUAREMINIMAP_MAIL_TOPLEFT = "Top Left"
L.SQUAREMINIMAP_MAIL_TOPRIGHT = "Top Right"
L.SQUAREMINIMAP_MAIL_BOTTOMLEFT = "Bottom Left"
L.SQUAREMINIMAP_MAIL_BOTTOMRIGHT = "Bottom Right"
L.SQUAREMINIMAP_MAIL_BLIZZARD = "Blizzard's Place"
L.SQUAREMINIMAP_OTHER ="Another addon shapes the minimap, so this leaves it alone."
L.SQUAREMINIMAP_OTHER_DESC = "That addon decides the minimap's shape. Use its own setting for a "
    .. "square minimap, or turn its shape off and reload."


-- FlightTimer
L.FLIGHTTIMER_TITLE = "Flight Timer"
L.FLIGHTTIMER_DESC = "Time every flight you take, then show how long a flight takes: a bar that "
    .. "counts it down as you fly, and the time on the flight map's tooltip."
L.FLIGHTTIMER_BAR = "Timer Bar"
L.FLIGHTTIMER_BAR_DESC = "A bar with the time left while you fly. Move and resize it in Edit Mode. A flight "
    .. "you haven't taken before counts down its estimate, or counts up without one, and is timed "
    .. "for next time."
L.FLIGHTTIMER_TOOLTIP = "Flight Map Tooltip"
L.FLIGHTTIMER_TOOLTIP_DESC = "How long the flight takes, on a flight point's tooltip on the flight "
    .. "map. Each route is timed on its own."
L.FLIGHTTIMER_TIME = "Flight Time:"
L.FLIGHTTIMER_TIME_LINE = "Flight Time: %s" -- a time like 2:05
L.FLIGHTTIMER_ESTIMATED = "Estimated Time:" -- for a route not flown yet
L.FLIGHTTIMER_ESTIMATED_LINE = "Estimated Time: %s"
L.FLIGHTTIMER_ESTIMATES = "Estimated Times"
L.FLIGHTTIMER_ESTIMATES_DESC = "Before you've flown a route, show the time the game's own flight "
    .. "paths give it, until your own time replaces it: Estimated Time on the tooltip, and ~ "
    .. "before the bar's time. Within a second or two without stops; rougher with stops."
L.FLIGHTTIMER_ESTIMATE_MARK = "~" -- before the bar's time while it's an estimate
L.FLIGHTTIMER_CHECK = "Check Estimates"
L.FLIGHTTIMER_CHECK_BUTTON = "Check"
L.FLIGHTTIMER_CHECK_DESC = "Print how far the estimated times of direct flights are from the times "
    .. "you've flown, to see whether a patch changed how fast flights go."
L.FLIGHTTIMER_CHECK_NONE = "No timed direct flight to check the estimates against."
-- count, median and worst percent off, the worst route ("2>6"), yards a second flown, and the speed
-- estimates use
L.FLIGHTTIMER_CHECK_RESULT = "Estimates against %d timed direct flights: %+.1f%% off (median), "
    .. "worst %+.1f%% (%s). They flew %.1f yards a second; estimates use %d."
L.FLIGHTTIMER_STYLE = "Tooltip Line"
L.FLIGHTTIMER_STYLE_DESC = "How the flight time's line looks. It is always a line of its own, under "
    .. "the cost."
L.FLIGHTTIMER_STYLE_DOUBLE = "Time at the Right Edge"
L.FLIGHTTIMER_STYLE_LINE = "Time After the Label"
L.FLIGHTTIMER_STYLE_GRAY = "Time After the Label, Gray"
L.FLIGHTTIMER_COLOR = "Bar Color"
L.FLIGHTTIMER_COLOR_DESC = "The color of the timer bar."
L.FLIGHTTIMER_COLOR_GOLD = "Gold"
L.FLIGHTTIMER_COLOR_CLASS = "Class Color"
L.FLIGHTTIMER_COLOR_BLUE = "Blue"
L.FLIGHTTIMER_COLOR_GREEN = "Green"
L.FLIGHTTIMER_COLOR_RED = "Red"
L.FLIGHTTIMER_COLOR_PURPLE = "Purple"
L.FLIGHTTIMER_COLOR_GRAY = "Gray"
L.FLIGHTTIMER_LANDING_SOUND = "Sound on Landing"
L.FLIGHTTIMER_LANDING_SOUND_KIND_DESC = "The sound Sound on Landing plays. Picking one plays it."
-- [quotes: ENABLE_BGSOUND]
L.FLIGHTTIMER_LANDING_SOUND_DESC ="Play a sound (the ready check's, unless you pick another) a few seconds before you land, so you "
    .. "can tab out on long flights. Only on a flight you have taken before or, with Estimated "
    .. "Times, one without stops. To hear it while "
    .. "tabbed out, turn on Sound in Background in the game's Audio settings."
L.FLIGHTTIMER_TEST = "Test Flight"
L.FLIGHTTIMER_TEST_BUTTON = "Fly"
L.FLIGHTTIMER_TEST_DESC = "Show the flight bar counting down a made-up 45 second flight, to see "
    .. "how it looks without a flight master. Nothing is learned from it."
L.FLIGHTTIMER_TEST_PLACE = "Ironforge, Dun Morogh" -- the made-up flight's destination
L.FLIGHTTIMER_RESET_TIMES = "Flight Times"
L.FLIGHTTIMER_RESET_TIMES_BUTTON = "Clear"
L.FLIGHTTIMER_RESET_TIMES_DESC = "Forget every flight time. They're timed again as you fly."
L.FLIGHTTIMER_RESET_TIMES_CONFIRM = "Forget every flight time Flight Timer has recorded?"
L.FLIGHTTIMER_RESET_TIMES_DONE = "Flight times cleared."

-- Waypoints
L.WAYPOINTS_TITLE = "Waypoints"
L.WAYPOINTS_DESC = "Put the game's map pin on a spot with /way, and follow it with an arrow on "
    .. "screen that turns toward it as you turn."
L.WAYPOINTS_WAY_HELP = "put the map pin on a spot, or clear or share it" -- a line of /fpp help
L.WAYPOINTS_WAY = "/way"
L.WAYPOINTS_WAY_DESC = "/way [zone] x y [note] puts the game's map pin on a spot and tracks it, in "
    .. "your zone or the one named, with the note under the arrow. /way share puts the pin's link "
    .. "in chat, and /way clear takes it away. Left to TomTom or another addon that already has "
    .. "/way."
L.WAYPOINTS_ARROW = "Waypoint Arrow"
L.WAYPOINTS_ARROW_DESC = "An arrow that points to your map pin, from /way or a click on the map, "
    .. "with how far it is. It goes away when you get there. Move and resize it in Edit Mode."
L.WAYPOINTS_SECTION_ARROW = "Arrow" -- header: what the arrow points to and shows
L.WAYPOINTS_SECTION_HIDING = "Hiding" -- header: hiding the arrow and the marker for a while
L.WAYPOINTS_QUEST ="Follow Selected Quest"
L.WAYPOINTS_QUEST_DESC = "While a quest is selected on the map, the arrow points to that quest "
    .. "instead of your map pin, and back to the pin when none is."
L.WAYPOINTS_QUEST_NAME = "Show Quest Name"
L.WAYPOINTS_QUEST_NAME_DESC = "Show the quest's name under the distance while the arrow points "
    .. "to a quest."
L.WAYPOINTS_QUEST_NAME_SAMPLE = "Quest Name" -- shown under the arrow in Edit Mode
L.WAYPOINTS_CORPSE = "Point to Corpse"
L.WAYPOINTS_CORPSE_DESC = "While you're a ghost, the arrow points to your corpse instead of a "
    .. "quest or your map pin, the same spot as the game's own tombstone marker, and goes back to "
    .. "them once you're alive."
L.WAYPOINTS_CORPSE_LABEL = "Your Corpse" -- shown under the arrow while it points to the corpse
L.WAYPOINTS_CLEAR_ON_ARRIVAL = "Clear Pin on Arrival"
L.WAYPOINTS_CLEAR_ON_ARRIVAL_DESC = "Takes your map pin away once you reach it. Quests and your "
    .. "corpse are left alone."
L.WAYPOINTS_ETA = "Show Time to Arrive"
L.WAYPOINTS_ETA_DESC = "Show how long until you get there after the distance, like \"120 yds, "
    .. "0:45\". It goes by how fast you're closing in, so it's right on a mount or a winding "
    .. "road, and shows nothing while you aren't getting closer."
L.WAYPOINTS_ETA_FORMAT = "%s, %s" -- the distance, the time left: "120 yds, 0:45"
L.WAYPOINTS_DISMISS = "Right Click to Dismiss"
L.WAYPOINTS_DISMISS_DESC = "A right click on the arrow hides it, and the marker with it, for a "
    .. "while, such as when another addon leads the way. Your map pin stays, and a new one shows "
    .. "them again at once."
L.WAYPOINTS_DISMISS_FOR = "Dismiss For"
L.WAYPOINTS_DISMISS_FOR_DESC = "How long a right click on the arrow hides it."
L.WAYPOINTS_DISMISS_TOOLTIP = "Show Tooltip"
L.WAYPOINTS_DISMISS_TOOLTIP_DESC = "Pointing at the arrow shows a tooltip that says what a right "
    .. "click does."
L.WAYPOINTS_DISMISS_HINT = { "<Right click to hide it for %d minute>",
    "<Right click to hide it for %d minutes>" } -- on the arrow's tooltip
L.WAYPOINTS_STYLE = "Show As"
L.WAYPOINTS_STYLE_DESC = "Arrow on Screen is the arrow you place in Edit Mode. Marker in the World "
    .. "puts a marker over the spot itself, where the game's own waypoint marker goes, with the "
    .. "distance under it. It follows what the game tracks: your map pin, the quest selected on the "
    .. "map where the game can lead you to it, and your corpse while you're a ghost. Where the "
    .. "game gives no spot for it, the arrow shows instead. Arrow and Marker shows both, with the "
    .. "distance under the arrow, and the marker only while it's on what the arrow points to."
L.WAYPOINTS_STYLE_ARROW = "Arrow on Screen"
L.WAYPOINTS_STYLE_WORLD = "Marker in the World"
L.WAYPOINTS_STYLE_BOTH = "Arrow and Marker"
L.WAYPOINTS_STYLE_TO_ARROW = "<Right click for Arrow on Screen>"
L.WAYPOINTS_STYLE_TO_WORLD = "<Right click for Marker in the World>"
L.WAYPOINTS_STYLE_TO_BOTH = "<Right click for Arrow and Marker>"
-- The same, while Quest Tracker's Swap Click and Right Click is on.
L.WAYPOINTS_STYLE_CLICK_ARROW = "<Click for Arrow on Screen>"
L.WAYPOINTS_STYLE_CLICK_WORLD = "<Click for Marker in the World>"
L.WAYPOINTS_STYLE_CLICK_BOTH = "<Click for Arrow and Marker>"
L.WAYPOINTS_STYLE_UNUSABLE = "Turn on Waypoint Arrow in Waypoints to use this."
L.WAYPOINTS_MARKER_SIZE = "Marker Size"
L.WAYPOINTS_MARKER_SIZE_DESC = "How big the marker in the world is."
L.WAYPOINTS_HIDE = "Hide Waypoints" -- what the Waypoint Style Button's click switches
L.WAYPOINTS_HIDE_BINDING = "Hide or Show Waypoints" -- in Blizzard's Key Bindings
L.WAYPOINTS_HIDDEN = "Arrow and marker hidden" -- on the Waypoint Style Button's tooltip
L.WAYPOINTS_HINT_HIDE = "<Click to hide the arrow and marker>"
L.WAYPOINTS_HINT_SHOW = "<Click to show the arrow and marker again>"
-- The same, while Quest Tracker's Swap Click and Right Click is on.
L.WAYPOINTS_HINT_HIDE_RIGHT = "<Right click to hide the arrow and marker>"
L.WAYPOINTS_HINT_SHOW_RIGHT = "<Right click to show the arrow and marker again>"
L.WAYPOINTS_HIDE_GAME = "Hide the Game's Marker Too"
-- [quotes: KEY_BINDINGS]
L.WAYPOINTS_HIDE_GAME_DESC = "While the arrow and the marker are hidden, by a click on Quest "
    .. "Tracker's Waypoint Style Button, the Hide or Show Waypoints key in Key Bindings, or Right "
    .. "Click to Dismiss, the game's own waypoint marker is hidden too, so nothing points the way "
    .. "while another addon leads you."
L.WAYPOINTS_MARKER_MISSING = "No marker here, so the arrow shows"
L.WAYPOINTS_MARKER_MISSING_DESC = "The game gives no spot in the world for what you follow right "
    .. "now, so the arrow on screen shows in the marker's place until it does. That happens for a "
    .. "quest the game can't lead you to, a map pin it isn't tracking (click the pin on the world "
    .. "map to track it), and places its navigation doesn't reach."
L.WAYPOINTS_USAGE = "/way [zone] x y [note], such as /way 45.2 67.8 or /way Elwynn Forest 45 67 "
    .. "Hogger. /way share puts the pin's link in chat, and /way clear takes the pin away."
L.WAYPOINTS_SET = "Waypoint set in %s at %.1f, %.1f." -- zone, x, y
L.WAYPOINTS_SET_NOTE = "Waypoint \"%s\" set in %s at %.1f, %.1f." -- the note typed, zone, x, y
L.WAYPOINTS_SHARE_NONE = "There's no map pin to share. Set one with /way or on the map."
L.WAYPOINTS_SHARE_UNAVAILABLE = "This client can't share map pins in chat."
L.WAYPOINTS_CLEARED = "Waypoint cleared."
L.WAYPOINTS_RANGE = "Coordinates go from 0 to 100."
L.WAYPOINTS_NO_ZONE = "No zone called %s." -- what was typed
L.WAYPOINTS_NO_MAP = "There's no map here. Name a zone: /way Elwynn Forest 45 67."
L.WAYPOINTS_NOT_HERE = "Can't put a waypoint on the %s map." -- zone
L.WAYPOINTS_UNAVAILABLE = "This client has no map waypoints."

-- Townsfolk. Each kind is named as the minimap's tracking menu names it.
L.TOWNSFOLK_TITLE = "Townsfolk" -- [game: TOWNSFOLK_TRACKING_TEXT]
L.TOWNSFOLK_DESC = "Icons on the world map for innkeepers, mailboxes, bankers, auctioneers, your "
    .. "class trainers, the trainers of your professions, and more, from the QuestieDB addon's data."
L.TOWNSFOLK_NOTICE = "Only the ones QuestieDB knows of show."
L.TOWNSFOLK_NOTICE_DESC = "Where they stand comes from QuestieDB's data, which may not have every "
    .. "mailbox. A trainer's class or profession is read from the title under its name."
L.TOWNSFOLK_PINS = "Show on World Map"
L.TOWNSFOLK_PINS_DESC = "Show the icons on zone and city maps. The world map's filter menu has the "
    .. "same switch."
L.TOWNSFOLK_CONTINENTS_DESC = "Also show them on continent maps, which is a lot of icons at once. "
    .. "With the OpenMap addon's map they always show there, since zoomed out it is a continent's map."
-- Smaller headers over its options in Settings
L.TOWNSFOLK_SECTION_SERVICES = "Services"
L.TOWNSFOLK_SECTION_TRAINERS = "Trainers"
L.TOWNSFOLK_SECTION_VENDORS = "Vendors"
L.TOWNSFOLK_INNKEEPER = "Innkeeper" -- [game: MINIMAP_TRACKING_INNKEEPER]
L.TOWNSFOLK_INNKEEPER_DESC = "Where to set your hearthstone."
L.TOWNSFOLK_MAILBOX = "Mailbox" -- [game: MINIMAP_TRACKING_MAILBOX]
L.TOWNSFOLK_MAILBOX_DESC = "Where to send and collect mail."
L.TOWNSFOLK_BANKER = "Banker" -- [game: MINIMAP_TRACKING_BANKER]
L.TOWNSFOLK_BANKER_DESC = "Where to open your bank."
L.TOWNSFOLK_AUCTIONEER = "Auctioneer" -- [game: MINIMAP_TRACKING_AUCTIONEER]
L.TOWNSFOLK_AUCTIONEER_DESC = "Where to open the auction house."
L.TOWNSFOLK_STABLE = "Stable Master" -- [game: MINIMAP_TRACKING_STABLEMASTER]
L.TOWNSFOLK_STABLE_DESC = "Where a hunter keeps pets."
L.TOWNSFOLK_BATTLEMASTER = "Battlemaster" -- [game: MINIMAP_TRACKING_BATTLEMASTER]
L.TOWNSFOLK_BATTLEMASTER_DESC = "Where to join a battleground."
L.TOWNSFOLK_CLASS = "Class Trainer" -- [game: MINIMAP_TRACKING_TRAINER_CLASS]
L.TOWNSFOLK_CLASS_DESC = "The trainers of your own class, and a hunter's pet trainers."
L.TOWNSFOLK_PROFESSION = "Profession Trainers" -- [game: MINIMAP_TRACKING_TRAINER_PROFESSION]
L.TOWNSFOLK_PROFESSION_DESC = "The trainers of the professions you have."
L.TOWNSFOLK_ALL_PROFESSIONS = "Every Profession"
L.TOWNSFOLK_ALL_PROFESSIONS_DESC = "Show the trainers of every profession, to find one to learn."
L.TOWNSFOLK_REPAIR = "Repair" -- [game: MINIMAP_TRACKING_REPAIR]
L.TOWNSFOLK_REPAIR_DESC = "Vendors who repair your gear."
L.TOWNSFOLK_FOOD = "Food & Drink" -- [game: MINIMAP_TRACKING_VENDOR_FOOD]
L.TOWNSFOLK_FOOD_DESC = "Vendors of food and drink."
L.TOWNSFOLK_REAGENT = "Reagents" -- [game: MINIMAP_TRACKING_VENDOR_REAGENT]
L.TOWNSFOLK_REAGENT_DESC = "Vendors of the reagents spells use."
L.TOWNSFOLK_POISON = "Poisons" -- [game: MINIMAP_TRACKING_VENDOR_POISON]
L.TOWNSFOLK_POISON_DESC = "Vendors of a rogue's poisons."
L.TOWNSFOLK_AMMO = "Ammunition" -- [game: MINIMAP_TRACKING_VENDOR_AMMO]
L.TOWNSFOLK_AMMO_DESC = "Vendors of arrows and bullets."

-- MinimapNodeIcons, removed after 1.4.0: its title stays for its notes in the changelog.
L.MINIMAPNODEICONS_TITLE = "Minimap Node Icons"

-- GatheringMap
L.GATHERINGMAP_TITLE = "Gathering Map"
L.GATHERINGMAP_DESC = "Remember every herb, vein, treasure chest, and fishing pool you gather, open, "
    .. "or fish, for all your characters, and show them on the world map and the minimap. Gathering one again moves its icon closer to where "
    .. "it really is. Shift+right-click a node's icon to forget it."
-- The gray notice above its options while another gathering map addon is loaded
L.GATHERINGMAP_OTHER = "Another gathering map addon is loaded."
L.GATHERINGMAP_OTHER_DESC = "GatherMate2, GatherLite, or Gatherer draws its own icons for the same "
    .. "nodes, so you'll see two of each. Turn off one addon, or one addon's icons on each map."
L.GATHERINGMAP_ONLY_MINE = "Only My Professions"
L.GATHERINGMAP_ONLY_MINE_DESC = "Show herbs only on a character with Herbalism, ore only with Mining, "
    .. "and fishing pools only with Fishing. Chests show for everyone."
L.GATHERINGMAP_ONLY_TRACKING = "Only While Tracking"
L.GATHERINGMAP_ONLY_TRACKING_DESC = "On the minimap, show herbs only while Find Herbs is on, and "
    .. "ore only while Find Minerals is on. The world map shows them either way."
L.GATHERINGMAP_EXPORT = "Share Nodes"
L.GATHERINGMAP_EXPORT_BUTTON = "Export"
L.GATHERINGMAP_EXPORT_DESC = "Every node remembered, as a line of text to copy and give to someone "
    .. "else, or paste in on another computer."
L.GATHERINGMAP_EXPORT_PROMPT = "%d nodes. Press Ctrl+C to copy them." -- count
L.GATHERINGMAP_EXPORT_NONE = "Gathering Map doesn't remember any nodes yet."
L.GATHERINGMAP_IMPORT = "Add Shared Nodes"
L.GATHERINGMAP_IMPORT_BUTTON = "Import"
L.GATHERINGMAP_IMPORT_DESC = "Paste nodes someone shared. They're added to what's remembered, for "
    .. "all your characters; a node already remembered there counts once."
L.GATHERINGMAP_IMPORT_PROMPT = "Paste the shared nodes (Ctrl+V):"
L.GATHERINGMAP_IMPORT_BAD = "That isn't a Gathering Map share."
L.GATHERINGMAP_IMPORTED = "Added %d nodes; %d were remembered already." -- added, known
L.GATHERINGMAP_FORGET_ZONE = "Nodes in This Zone"
L.GATHERINGMAP_FORGET_ALL = "All Nodes"
L.GATHERINGMAP_FORGET_BUTTON = "Forget"
L.GATHERINGMAP_FORGET_ZONE_DESC = "Forget every node remembered in the zone you're in, for all your "
    .. "characters."
L.GATHERINGMAP_FORGET_ALL_DESC = "Forget every node remembered in every zone, for all your characters."
L.GATHERINGMAP_FORGET_ZONE_CONFIRM = "Forget every node remembered in the zone you're in?"
L.GATHERINGMAP_FORGET_ALL_CONFIRM = "Forget every node Gathering Map remembers, in every zone?"
L.GATHERINGMAP_CLEAR_LEARNED = "Learned Herbs and Veins"
L.GATHERINGMAP_CLEAR_LEARNED_BUTTON = "Clear"
L.GATHERINGMAP_CLEAR_LEARNED_DESC = "Forget the items and skills of the herbs and veins learned in "
    .. "game (Gathering Skill Tooltips uses them too). The nodes you've gathered stay, and they're "
    .. "learned again as you gather them."
L.GATHERINGMAP_CLEAR_LEARNED_CONFIRM = "Forget every herb and vein Forever++ has learned?"
L.GATHERINGMAP_CLEAR_LEARNED_DONE = "Learned herbs and veins cleared."
L.GATHERINGMAP_FORGOT = { "Forgot %d node.", "Forgot %d nodes." } -- count
L.GATHERINGMAP_FORGOT_ONE = "Forgot %s." -- node name
L.GATHERINGMAP_FORGET_HINT = "<Shift right click to forget this node>"
L.GATHERINGMAP_JUST = "Just Gathered"
L.GATHERINGMAP_JUST_DESC = "How a node you just gathered shows on this map while it's likely still "
    .. "gone: its icon faded, an empty ring, hidden, or as usual."
L.GATHERINGMAP_JUST_FADED = "Faded Icon"
L.GATHERINGMAP_JUST_RING = "Empty Ring"
L.GATHERINGMAP_JUST_ALPHA = "Just Gathered Opacity"
L.GATHERINGMAP_JUST_ALPHA_DESC = "How solid a node you just gathered is on this map. Lower is fainter."
L.GATHERINGMAP_JUST_HIDE = "Hidden"
L.GATHERINGMAP_JUST_SHOW = "As Usual"
L.GATHERINGMAP_JUST_MINUTES = "Just Gathered For"
L.GATHERINGMAP_JUST_MINUTES_DESC = "How long a node you gathered counts as just gathered, on both maps. "
    .. "Respawn times vary, so it's a guess."
L.GATHERINGMAP_NEAR = "Show Nodes As"
L.GATHERINGMAP_NEAR_DESC = "How nodes show on the minimap. An empty ring lets the game's gold dot "
    .. "show inside it while the node is up. Chests and fishing pools are always icons."
L.GATHERINGMAP_NEAR_ALL = "Empty Rings Everywhere"
L.GATHERINGMAP_NEAR_RING = "Empty Rings Near You"
L.GATHERINGMAP_NEAR_HIDE = "Hidden Near You"
L.GATHERINGMAP_NEAR_SHOW = "Icons"
L.GATHERINGMAP_NEAR_YARDS = "Near You Distance"
L.GATHERINGMAP_NEAR_YARDS_DESC = "How close counts as near you. Nodes farther out show as icons."
L.GATHERINGMAP_EDGE = "Keep at the Edge"
L.GATHERINGMAP_EDGE_DESC = "Keep a node just past the minimap's edge on the edge, pointing the way to it."
L.GATHERINGMAP_TOOLTIPS = "Minimap Tooltips"
L.GATHERINGMAP_TOOLTIPS_DESC = "Show a node's tooltip when you point at its icon on the minimap."
L.GATHERINGMAP_EMPTY_TIPS = "Tooltips Without a Dot"
L.GATHERINGMAP_EMPTY_TIPS_DESC = "Show the tooltip on herb and vein icons too, not only chests and "
    .. "fishing pools. Turn it off to leave a herb or vein to the game's own tooltip."
-- A node's tooltip: the lines, each a label and its value as Blizzard's Sell Price line
L.GATHERINGMAP_REQUIRES = "Requires %s (%d)" -- profession, skill; Blizzard's ITEM_MIN_SKILL when it has one [game: ITEM_MIN_SKILL]
L.GATHERINGMAP_TIP_GATHERED = "Gathered:"
L.GATHERINGMAP_TIP_ONCE = "Once"
L.GATHERINGMAP_TIP_TIMES = { "%d time", "%d times" } -- count, more than one
L.GATHERINGMAP_TIP_LAST = "Last:"
L.GATHERINGMAP_TIP_ALSO = "Also:"
L.GATHERINGMAP_TIP_ALSO_VALUE = "%s (%d)" -- another vein spawning there, its gathers
L.GATHERINGMAP_TIP_DISTANCE = "Distance:"
-- Its options: when each line shows
L.GATHERINGMAP_TIP_ALWAYS = "Always"
L.GATHERINGMAP_TIP_SHIFT = "With Shift"
L.GATHERINGMAP_TIP_NEVER = "Never"
L.GATHERINGMAP_TIP_SKILL_NAME = "Skill Needed"
L.GATHERINGMAP_TIP_SKILL_DESC = "The skill the node takes, like Requires Herbalism (1), colored "
    .. "against yours. On the game's own yellow dot that line is the game's, which Gathering Skill "
    .. "Tooltips colors."
L.GATHERINGMAP_TIP_GATHERED_NAME = "Times Gathered"
L.GATHERINGMAP_TIP_GATHERED_DESC = "How many times you've gathered the node."
L.GATHERINGMAP_TIP_LAST_NAME = "Last Gathered"
L.GATHERINGMAP_TIP_LAST_DESC = "How long ago you last gathered it."
L.GATHERINGMAP_TIP_ALSO_NAME = "Other Veins"
L.GATHERINGMAP_TIP_ALSO_DESC = "The other vein a spot has spawned (Silver where Tin spawns), with your "
    .. "gathers of it."
L.GATHERINGMAP_TIP_DISTANCE_NAME = "Distance"
L.GATHERINGMAP_TIP_DISTANCE_DESC = "How far the node is from you, on the minimap."
-- Smaller headers over its options in Settings
L.GATHERINGMAP_SECTION_GENERAL = "General"
L.GATHERINGMAP_SECTION_LOOK = "Icons"
L.GATHERINGMAP_TOO_HIGH = "Too High for You"
L.GATHERINGMAP_TOO_HIGH_DESC = "How a node shows while your skill is too low to gather it, like a "
    .. "Silver Vein before Mining 75."
L.GATHERINGMAP_TRIVIAL = "No Skill-Ups"
L.GATHERINGMAP_TRIVIAL_DESC = "How a node shows once gathering it no longer raises your skill (gray "
    .. "on a trainer's list)."
L.GATHERINGMAP_SKILL_SHOW = "As Usual"
L.GATHERINGMAP_SKILL_GRAY = "Gray"
L.GATHERINGMAP_SKILL_HIDE = "Hidden"
L.GATHERINGMAP_SECTION_MINIMAP = "Minimap"
L.GATHERINGMAP_SECTION_WORLDMAP = "World Map" -- [game: WORLDMAP_BUTTON]
L.GATHERINGMAP_SECTION_TOOLTIPS = "Tooltips"
L.GATHERINGMAP_SECTION_NODES = "Remembered Nodes" -- sharing and forgetting them, and Chat Messages
-- Its own page in Settings: every node, with a checkbox to show or hide it
L.GATHERINGMAP_PAGE_NOTE = "Uncheck a node or a whole kind to hide it on both maps for this "
    .. "character. Hidden nodes are still remembered, for all your characters, and come back when "
    .. "you check them again."
L.GATHERINGMAP_PAGE_SEARCH = "Search nodes"
L.GATHERINGMAP_PAGE_HERBS = "Herbs"
L.GATHERINGMAP_PAGE_ORE = "Ore"
L.GATHERINGMAP_PAGE_TREASURE = "Treasure"
L.GATHERINGMAP_PAGE_FISH = "Fishing Pools"
L.GATHERINGMAP_PAGE_KIND_DESC = "Show this kind of node on both maps, for this character."
L.GATHERINGMAP_PAGE_SHOW = "Show on Maps"
L.GATHERINGMAP_PAGE_SUMMARY = "%d nodes, %d spots remembered" -- node count, spot count
L.GATHERINGMAP_PAGE_ZONES = "Zones"
L.GATHERINGMAP_PAGE_NODE_DESC = "Show this node on both maps, for this character."
L.GATHERINGMAP_PAGE_WORLD_DESC = "Show this node on the world map, for this character."
L.GATHERINGMAP_PAGE_MINIMAP_DESC = "Show this node on the minimap, for this character."
L.GATHERINGMAP_PAGE_FORGET = "Forget Spots"
L.GATHERINGMAP_PAGE_FORGET_CONFIRM = "Forget every remembered spot of %s, for all your characters?" -- node name
L.GATHERINGMAP_PAGE_COUNT = "\195\151%d" -- spots remembered, in a list row: "x12" with a times sign
L.GATHERINGMAP_PAGE_LEGEND = "The number in front of a node is the skill it takes, in your "
    .. "trainer's colors. The \195\151 number after it is how many of its spots are remembered."
L.GATHERINGMAP_PAGE_APPRENTICE = "Apprentice" -- [game: APPRENTICE]
L.GATHERINGMAP_PAGE_JOURNEYMAN = "Journeyman" -- [game: JOURNEYMAN]
L.GATHERINGMAP_PAGE_EXPERT = "Expert" -- [game: EXPERT]
L.GATHERINGMAP_PAGE_ARTISAN = "Artisan" -- [game: ARTISAN]
L.GATHERINGMAP_PAGE_PROGRESS = "%d / %d" -- skill, its rank's most: "131 / 150"
L.GATHERINGMAP_PAGE_NONE = "None yet"
L.GATHERINGMAP_PAGE_SPOTS = { "%d spot", "%d spots" } -- count
L.GATHERINGMAP_PAGE_SHOW_ALL = "Show All"
L.GATHERINGMAP_PAGE_HIDE_ALL = "Hide All"
L.GATHERINGMAP_PAGE_EMPTY = "No nodes match the search."
-- The world map's filter menu
L.GATHERINGMAP_FILTER_NO_SKILL = "This character doesn't have the profession, so Only My Professions "
    .. "hides these anyway."
L.GATHERINGMAP_CHAT_DESC = "Say in chat which node Shift+right-click forgot."
L.GATHERINGMAP_ICON = "Icon Style"
L.GATHERINGMAP_ICON_DESC = "Show each node as the icon of what it gives (Copper Ore for a Copper "
    .. "Vein), or as a circle in its kind's color: green herbs, orange ore, gold chests, blue pools. A "
    .. "node whose item isn't known yet is a circle."
L.GATHERINGMAP_ICON_ITEM = "Item Icon"
L.GATHERINGMAP_ICON_CIRCLE = "Circle"
L.GATHERINGMAP_RING = "Gold Ring"
L.GATHERINGMAP_RING_DESC = "Put the minimap's gold ring around each icon, on both maps."
L.GATHERINGMAP_RING_ALPHA = "Empty Ring Opacity"
L.GATHERINGMAP_RING_ALPHA_DESC = "How solid the empty rings of nodes near you are on the minimap."
L.GATHERINGMAP_MINIMAP = "Show on Minimap"
L.GATHERINGMAP_MINIMAP_DESC = "Show remembered nodes on the minimap."
L.GATHERINGMAP_WORLDMAP = "Show on World Map"
L.GATHERINGMAP_WORLDMAP_DESC = "Show remembered nodes on the world map's zone maps."
L.GATHERINGMAP_SIZE = "Icon Size"
L.GATHERINGMAP_MINIMAP_SIZE_DESC = "How big each icon is on the minimap."
L.GATHERINGMAP_MAP_SIZE_DESC = "How big each icon is on the world map, at any zoom."
L.GATHERINGMAP_ALPHA = "Opacity"
L.GATHERINGMAP_ALPHA_DESC = "How solid the icons are. Lower lets the map show through."
L.GATHERINGMAP_CONTINENTS_DESC = "Also show every zone's nodes on its continent's map, smaller."
-- [english]
L.GATHERINGMAP_LOG = "Log Gathers"
L.GATHERINGMAP_LOG_DESC = "Print in chat each gather Gathering Map hears of: the node, what named "
    .. "it, the world object's ID, where you stood, and whether it was saved."
-- node, kind, what named it (target, softinteract, tooltip, none), object ID, where, result
L.GATHERINGMAP_LOG_LINE = "Gathering Map: %s (%s, from %s, object %s) at %s: %s"
-- Each step of hearing a gather, logged too
L.GATHERINGMAP_TRACE_CAST = "Gathering Map: cast %s at %s (gathers: %s)" -- spell and ID, target, kind or -
L.GATHERINGMAP_TRACE_SUCCESS = "Gathering Map: cast done, spell %s; the gather's: %s" -- spell ID, yes/no
L.GATHERINGMAP_TRACE_FAILED = "Gathering Map: the gather's cast failed, spell %s" -- spell ID
L.GATHERINGMAP_TRACE_LOOT = "Gathering Map: loot from %s, %s items, %s" -- source GUID, count, when
L.GATHERINGMAP_TRACE_CATCH = "Gathering Map: a catch from the bobber, pool %s (last hovered %s)" -- pool or -, object or -
L.GATHERINGMAP_TRACE_REFUSED = "Gathering Map: refused, \"%s\", node %s" -- the game's error, node or -
L.GATHERINGMAP_LOG_REQUIRES = "skill too low (needs %d), remembered as not gathered" -- rank
L.GATHERINGMAP_LOG_NEW = "a new node"
L.GATHERINGMAP_LOG_ONCE = "gathered once"
L.GATHERINGMAP_LOG_AGAIN = { "gathered %d time", "gathered %d times" } -- count, more than one
L.GATHERINGMAP_LOG_KIND = "not saved: not a kind it remembers"
L.GATHERINGMAP_LOG_UNNAMED = "not saved: nothing named it"
L.GATHERINGMAP_LOG_NOT_CHEST = "not saved: not a chest it knows"
-- [/english]
L.GATHERINGMAP_LOCKPICKING = "Lockpicking"
-- [english]
L.GATHERINGMAP_LOG_NOWHERE = "not saved: no spot on a map"
-- [/english]
-- A node's tooltip, for one seen but never gathered
L.GATHERINGMAP_SEEN = "Not gathered yet"

-- CompassBar
L.COMPASSBAR_TITLE = "Compass Bar"
L.COMPASSBAR_DESC = "A compass across the top of the screen that turns as you turn, with your "
    .. "selected quest, your map pin, and more on it in the direction they are, and how far away. "
    .. "Move and resize it in Edit Mode."
L.COMPASSBAR_NOTICE = "It hides in dungeons and raids."
L.COMPASSBAR_NOTICE_DESC = "The game doesn't tell addons which way you face in dungeons and "
    .. "raids, or where anything is there."
L.COMPASSBAR_SECTION_BAR = "Bar"
L.COMPASSBAR_SECTION_MARKERS = "Markers"
L.COMPASSBAR_SECTION_TEXT = "Marker Text"
L.COMPASSBAR_SECTION_DISTANCE = "Distance"
L.COMPASSBAR_SECTION_SHOW = "When to Show"
L.COMPASSBAR_OFF = "Off"
L.COMPASSBAR_WIDTH = "Width"
L.COMPASSBAR_WIDTH_DESC = "How wide the bar is."
L.COMPASSBAR_HEIGHT = "Height"
L.COMPASSBAR_HEIGHT_DESC = "How tall the bar is. Its letters grow with it."
L.COMPASSBAR_FOV = "Field of View"
L.COMPASSBAR_FOV_DESC = "How much of the circle around you the bar spans. 180 shows what's beside "
    .. "you; less spreads things out."
L.COMPASSBAR_DEGREES = "%d\194\176" -- degrees, as 180 followed by the degree sign
L.COMPASSBAR_LETTERS = "Letters"
L.COMPASSBAR_LETTERS_DESC = "The directions written on the bar."
L.COMPASSBAR_LETTERS_ALL = "All Eight"
L.COMPASSBAR_LETTERS_CARDINAL = "N, E, S, W"
L.COMPASSBAR_TICKS = "Ticks"
L.COMPASSBAR_TICKS_DESC = "The marks between the letters: a dot every 15 degrees, or a line every 5."
L.COMPASSBAR_TICKS_DOTS = "Dots"
L.COMPASSBAR_TICKS_LINES = "Lines"
L.COMPASSBAR_NUMBERS = "Degree Numbers"
L.COMPASSBAR_NUMBERS_DESC = "Write the degrees every 15 between the letters."
L.COMPASSBAR_HEADING = "Heading"
L.COMPASSBAR_HEADING_DESC = "Write which way you face under the bar, such as NE 42."
L.COMPASSBAR_HEADING_TEXT = "%s %d\194\176" -- the direction's letters and the degrees: NE 42
L.COMPASSBAR_BACKGROUND = "Background"
L.COMPASSBAR_BACKGROUND_DESC = "What's behind the bar: a dark band that fades out at its ends, a "
    .. "box like a tooltip's, or nothing."
L.COMPASSBAR_BACKGROUND_SHADE = "Shade"
L.COMPASSBAR_BACKGROUND_FRAME = "Frame"
L.COMPASSBAR_BACKGROUND_NONE = "None"
L.COMPASSBAR_FADE_EDGES = "Fade Edges"
L.COMPASSBAR_FADE_EDGES_DESC = "Fade the letters and marks out toward the bar's ends."
L.COMPASSBAR_QUESTS = "Quests"
L.COMPASSBAR_QUESTS_DESC = "The quest selected on the map, or every quest the map shows near you."
L.COMPASSBAR_QUESTS_SELECTED = "Selected Only"
L.COMPASSBAR_QUESTS_ALL = "All on Map"
L.COMPASSBAR_PIN = "Map Pin" -- [game: MAP_PIN]
L.COMPASSBAR_PIN_DESC = "Your map pin, from /way or a click on the map."
L.COMPASSBAR_CORPSE = "Corpse"
L.COMPASSBAR_CORPSE_DESC = "Your corpse, while you're a ghost."
L.COMPASSBAR_GROUP = "Group Members"
L.COMPASSBAR_GROUP_DESC = "Your party or raid, in their class colors, where the game says where "
    .. "they are."
L.COMPASSBAR_FLIGHTS = "Flight Masters"
L.COMPASSBAR_FLIGHTS_DESC = "Flight masters of your side in your zone."
L.COMPASSBAR_GATHERING = "Gathering Nodes"
L.COMPASSBAR_GATHERING_DESC = "The herbs, veins, chests, and fishing pools Gathering Map remembers, "
    .. "as it shows them on the minimap. Needs Gathering Map on."
L.COMPASSBAR_RARES = "Rares and Treasures"
L.COMPASSBAR_RARES_DESC = "Rare creatures and treasures the game marks on the minimap."
L.COMPASSBAR_MARKER_SIZE = "Marker Size"
L.COMPASSBAR_MARKER_SIZE_DESC = "How big the markers on the bar are, and the names and distances under them."
L.COMPASSBAR_OPACITY = "Opacity"
L.COMPASSBAR_OPACITY_DESC = "How visible the bar is."
L.COMPASSBAR_MAX_DISTANCE = "Max Distance"
L.COMPASSBAR_MAX_DISTANCE_DESC = "Leave off what's farther than this. Your selected quest, map pin, "
    .. "and corpse show at any distance."
L.COMPASSBAR_DISTANCE_TEXT = "Distance Text"
L.COMPASSBAR_DISTANCE_TEXT_DESC = "Write how far away a marker is under it: only for your selected "
    .. "quest, map pin, and corpse, or for every marker."
L.COMPASSBAR_DISTANCE_SELECTED = "Selected Only"
L.COMPASSBAR_DISTANCE_ALL = "All"
L.COMPASSBAR_NAMES = "Quest Name"
L.COMPASSBAR_NAMES_DESC = "Write your selected quest's name under it."
L.COMPASSBAR_DISTANCE_FADE = "Fade With Distance"
L.COMPASSBAR_DISTANCE_FADE_DESC = "Fade a marker the farther away it is."
L.COMPASSBAR_EDGE_ARROWS = "Edge Arrows"
L.COMPASSBAR_EDGE_ARROWS_DESC = "Keep your selected quest, map pin, and corpse at the end of the bar "
    .. "while they're behind you, with an arrow the way to turn."
L.COMPASSBAR_COMBAT = "In Combat"
L.COMPASSBAR_COMBAT_DESC = "What the bar does while you're in combat: stays as it is, fades to Combat "
    .. "Opacity, or hides."
L.COMPASSBAR_COMBAT_SHOW = "Show"
L.COMPASSBAR_COMBAT_FADE = "Fade"
L.COMPASSBAR_COMBAT_HIDE = "Hide"
L.COMPASSBAR_COMBAT_OPACITY = "Combat Opacity"
L.COMPASSBAR_COMBAT_OPACITY_DESC = "How visible the bar stays while you're in combat."
L.COMPASSBAR_HIDE_EMPTY = "Hide When Empty"
L.COMPASSBAR_HIDE_EMPTY_DESC = "Hide the bar while nothing's on it."
L.COMPASSBAR_HIDE_TAXI = "Hide on Flight Paths"
L.COMPASSBAR_HIDE_TAXI_DESC = "Hide the bar while you fly a flight path."
-- The eight directions on the bar
L.COMPASSBAR_N = "N"
L.COMPASSBAR_NE = "NE"
L.COMPASSBAR_E = "E"
L.COMPASSBAR_SE = "SE"
L.COMPASSBAR_S = "S"
L.COMPASSBAR_SW = "SW"
L.COMPASSBAR_W = "W"
L.COMPASSBAR_NW = "NW"
-- A marker's tooltip: its kind at the right of its name
L.COMPASSBAR_KIND_SELECTED = "Selected Quest"
L.COMPASSBAR_KIND_QUEST = "Quest"
L.COMPASSBAR_KIND_TURNIN = "Ready to Turn In"
L.COMPASSBAR_KIND_PIN = "Map Pin" -- [game: MAP_PIN]
L.COMPASSBAR_KIND_CORPSE = "Corpse"
L.COMPASSBAR_KIND_GROUP = "Group"
L.COMPASSBAR_KIND_FLIGHT = "Flight Master" -- [game: MINIMAP_TRACKING_FLIGHTMASTER]
L.COMPASSBAR_KIND_NODE = "Gathering"
L.COMPASSBAR_KIND_RARE = "Rare"
L.COMPASSBAR_DISTANCE = "Distance:"
L.COMPASSBAR_READY = "Ready to turn in"
L.COMPASSBAR_PIN_TITLE = "Map Pin" -- the map pin's marker's name [game: MAP_PIN]
L.COMPASSBAR_CORPSE_TITLE = "Your Corpse"
L.COMPASSBAR_SAMPLE_QUEST = "Quest Name" -- the example quest marker's name in Edit Mode
