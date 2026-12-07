-- English text for the unit modules: unit frames, nameplates, and target markers.
-- Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- Nameplates
L.NAMEPLATES_TITLE = "Nameplates"
L.NAMEPLATES_DESC = "What's drawn on the game's nameplates: friendly players' and NPCs' names with the "
    .. "health bar only while it matters, quest progress, bar colors for bosses, rares, elites, and "
    .. "casters, combo points, a highlight under the mouse, and simpler plates in dungeons."

-- DungeonNameplates
L.DUNGEONPLATES_TITLE = "Dungeon Nameplates"
L.DUNGEONNAMEPLATES_TITLE = "Simplified Dungeon Nameplates" -- the module's title up to 1.10.0, for the changelog
-- [quotes: UNIT_NAMEPLATES_SIMPLIFIED]
L.DUNGEONNAMEPLATES_DESC = "Turn on the game's Simplify Nameplates only inside dungeons and raids, "
    .. "for the kinds you pick, so a crowded fight is easier to read."
-- [quotes: UNIT_NAMEPLATES_SIMPLIFIED]
L.DUNGEONNAMEPLATES_NOTICE = "This changes the game's Simplify Nameplates setting while you're inside."
-- [quotes: UNIT_NAMEPLATES_SIMPLIFIED]
L.DUNGEONNAMEPLATES_NOTICE_DESC = "The game's Simplify Nameplates is one setting for everywhere: the "
    .. "kinds ticked here are added to yours inside, and yours comes back when you leave."
-- Shown where the client lacks Blizzard's own names for these.
L.DUNGEONNAMEPLATES_FRIENDLY_PLAYERS = "Friendly Players" -- [game: UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_PLAYERS]
L.DUNGEONNAMEPLATES_FRIENDLY_NPCS = "Friendly NPCs" -- [game: UNIT_NAMEPLATES_SIMPLIFIED_FRIENDLY_NPCS]
L.DUNGEONNAMEPLATES_MINIONS = "Minions" -- [game: UNIT_NAMEPLATES_SIMPLIFIED_MINIONS]
L.DUNGEONNAMEPLATES_MINOR_ENEMIES = "Minor Enemies"
L.DUNGEONNAMEPLATES_FRIENDLY_PLAYERS_DESC = "Simplify friendly players' nameplates inside."
L.DUNGEONNAMEPLATES_FRIENDLY_NPCS_DESC = "Simplify friendly NPCs' nameplates inside."
L.DUNGEONNAMEPLATES_MINIONS_DESC = "Simplify the nameplates of pets, totems, and other minions inside."
L.DUNGEONNAMEPLATES_MINOR_ENEMIES_DESC = "Simplify the nameplates of minor enemies inside."
L.DUNGEONNAMEPLATES_NAMES_ONLY = "Player Nameplates' Only Names in Dungeons already hides friendly "
    .. "players' bars inside, so this adds nothing for them."
L.DUNGEONNAMEPLATES_BATTLEGROUNDS = "In Battlegrounds Too"
L.DUNGEONNAMEPLATES_BATTLEGROUNDS_DESC = "Also simplify them in battlegrounds and arenas."

-- UnitFrames
L.UNITFRAMES_TITLE = "Unit Frames"
L.UNITFRAMES_DESC = "Add to Blizzard's unit frames: class colors, a druid's mana bar, portrait dragons, "
    .. "the size of the party frames' text, and frames left out of click casting."

-- ClickCastExceptions
L.CLICKCAST_TITLE = "Click Cast Exceptions"
L.CLICKCAST_DESC = "Leave the frames you pick, such as your own and your target's, out of Blizzard's "
    .. "click casting, so a left click targets and a right click opens the menu there."
-- A gray row atop the module, always shown
L.CLICKCAST_NOTICE = "Changes wait for combat to end."
L.CLICKCAST_NOTICE_DESC = "Blizzard's unit frames are secure, so a change made in combat takes hold "
    .. "once combat ends. On these frames, clicks with Shift, Ctrl, or Alt and the other mouse buttons "
    .. "still cast. Raid frames and raid-style party frames aren't changed."
-- The checkboxes use the client's own names for the frames (HUD_EDIT_MODE_PLAYER_FRAME_LABEL,
-- _PET_FRAME_, _TARGET_FRAME_, _FOCUS_FRAME_, _PARTY_FRAMES_LABEL), as each translation does.
L.CLICKCAST_PLAYER = "Player Frame"
L.CLICKCAST_PLAYER_DESC = "Make a left click on the player frame target you, and a right click open "
    .. "your menu."
L.CLICKCAST_PET = "Pet Frame"
L.CLICKCAST_PET_DESC = "Make a left click on your pet's frame target it, and a right click open its menu."
L.CLICKCAST_TARGET = "Target Frame"
L.CLICKCAST_TARGET_DESC = "Make a left click on the target frame target again, and a right click open "
    .. "its menu."
L.CLICKCAST_TOT = "Target of Target" -- [game: SHOW_TARGET_OF_TARGET_TEXT]
L.CLICKCAST_TOT_DESC = "The same for the small frames of your target's target and your focus's target."
L.CLICKCAST_FOCUS = "Focus Frame"
L.CLICKCAST_FOCUS_DESC = "Make a left click on the focus frame target your focus, and a right click "
    .. "open its menu."
L.CLICKCAST_PARTY = "Party Frames"
L.CLICKCAST_PARTY_DESC = "The same for the party frames. Raid-style party frames aren't changed."

-- DruidManaBar
L.DRUIDMANABAR_TITLE = "Druid Mana Bar"
-- [quotes: STATUS_TEXT]
L.DRUIDMANABAR_DESC = "Show your mana under the energy or rage bar on the player frame while in "
    .. "Cat or Bear Form. Its text follows the game's Status Text setting."
L.DRUIDMANABAR_CLASS = "This character doesn't change form, so nothing shows."
L.DRUIDMANABAR_EVERY_FORM = "Show in Every Form"
L.DRUIDMANABAR_EVERY_FORM_DESC = "Show the mana bar in caster, Travel, and Aquatic Form too, where "
    .. "the player frame's own bar is already mana, so your mana is always in the same place."
L.DRUIDMANABAR_TEXT = "Mana Text"
-- [quotes: STATUS_TEXT]
L.DRUIDMANABAR_TEXT_DESC ="Show your mana on the bar as the game's Status Text setting does on "
    .. "the other bars, and under the mouse. Off, the bar never shows text."
L.DRUIDMANABAR_FORM_COLOR = "Lighter Blue"
L.DRUIDMANABAR_FORM_COLOR_DESC = "Fill the mana bar a lighter blue, so it never looks like the "
    .. "player frame's own mana bar above it."
-- PlayerPortrait (Portrait Dragons)
L.PORTRAITDRAGONS_TITLE = "Portrait Dragons"
L.PLAYERPORTRAIT_TITLE = "Player Portrait" -- the module's title up to 1.10.0, for the changelog
L.PLAYERPORTRAIT_DESC = "Put the dragon the target frame shows around an elite or rare enemy "
    .. "around your own portrait, and around a player you target, and draw the level circle on the "
    .. "player or target frame smaller."
L.PLAYERPORTRAIT_CHAIN = "Dragon"
L.PLAYERPORTRAIT_CHAIN_DESC = "Which of the target frame's dragons to show around your portrait. "
    .. "It isn't shown while you're in a vehicle."
L.PLAYERPORTRAIT_CHAIN_OFF = "None"
L.PLAYERPORTRAIT_CHAIN_ELITE = "Elite" -- [game: ELITE]
L.PLAYERPORTRAIT_CHAIN_RARE = "Rare" -- [game: MAP_LEGEND_RARE]
L.PLAYERPORTRAIT_CHAIN_RAREELITE = "Rare Elite" -- [game: MAP_LEGEND_RAREELITE]
L.PLAYERPORTRAIT_LEVEL_SIZE = "Level Size"
L.PLAYERPORTRAIT_LEVEL_SIZE_DESC = "How big the level circle and number on the player frame are, "
    .. "compared with the game's own size."
L.PLAYERPORTRAIT_TARGET_CHAIN = "Target Dragon"
L.PLAYERPORTRAIT_TARGET_CHAIN_DESC = "Which of the dragons to show around the portrait of a player "
    .. "you target. A creature keeps the dragon the game gives it."
L.PLAYERPORTRAIT_TARGET_LEVEL_SIZE = "Target Level Size"
L.PLAYERPORTRAIT_TARGET_LEVEL_SIZE_DESC = "How big the level circle and number on the target frame "
    .. "are, compared with the game's own size."
L.PLAYERPORTRAIT_TARGET_LEVEL_PLAYERS = "Target Level Size Only on Players"
L.PLAYERPORTRAIT_TARGET_LEVEL_PLAYERS_DESC = "Use Target Level Size only while your target is a "
    .. "player. A creature's level keeps the game's own size."
-- PartyFrames (Party Frame Text)
L.PARTYFRAMETEXT_TITLE = "Party Frame Text"
L.PARTYFRAMES_TITLE = "Party Frames" -- the module's title up to 1.10.0, for the changelog
L.PARTYFRAMES_DESC = "Resize the text on the health and mana bars of Blizzard's own party frames, "
    .. "the regular ones with portraits."
L.PARTYFRAMES_TEXT_SIZE = "Bar Text Size"
L.PARTYFRAMES_TEXT_SIZE_DESC = "How big the numbers on each party member's health and mana bars "
    .. "are, compared with the game's own size."
-- [quotes: STATUS_TEXT]
L.PARTYFRAMES_STATUS_TEXT_OFF = "Status Text is off." -- a gray row atop the module, with a button
-- [quotes: STATUS_TEXT]
L.PARTYFRAMES_STATUS_TEXT_OFF_DESC = "The game's Status Text setting is off, so the bars show "
    .. "their numbers only under the mouse."
L.PARTYFRAMES_NOTICE = "Changes wait for combat to end." -- a gray row atop the module, always shown
L.PARTYFRAMES_NOTICE_DESC = "The text sits on Blizzard's secure party frames, so a change made in "
    .. "combat shows once combat ends. Raid-style party frames aren't changed."
-- HideUnitFrames
L.HIDEFRAMES_TITLE = "Hide Unit Frames"
L.HIDEUNITFRAMES_TITLE = "Hide Player and Target Frames" -- the module's title up to 1.10.0, for the changelog
L.HIDEUNITFRAMES_DESC = "Hide Blizzard's player and target frames until the mouse is over them, "
    .. "and fade them in and out."
-- A gray row atop the module, always shown
L.HIDEUNITFRAMES_NOTICE = "In combat, Show When Hurt goes by Show in Combat."
L.HIDEUNITFRAMES_NOTICE_DESC = "The game can keep your health from addons in a fight."
-- The two checkboxes use the client's own names for the frames (HUD_EDIT_MODE_PLAYER_FRAME_LABEL,
-- HUD_EDIT_MODE_TARGET_FRAME_LABEL), as each translation does.
L.HIDEUNITFRAMES_PLAYER = "Player Frame"
L.HIDEUNITFRAMES_PLAYER_DESC = "Hide the player frame, and your pet's frame with it."
L.HIDEUNITFRAMES_TARGET = "Target Frame"
L.HIDEUNITFRAMES_TARGET_DESC = "Hide the target frame, with its buffs and debuffs and your "
    .. "target's target."
L.HIDEUNITFRAMES_COMBAT = "Show in Combat"
L.HIDEUNITFRAMES_COMBAT_DESC = "Show the frames all through a fight, and hide them again a moment "
    .. "after the fight ends."
L.HIDEUNITFRAMES_WITHTARGET = "Show with a Target"
L.HIDEUNITFRAMES_WITHTARGET_DESC = "Show the frames while you have a target, and hide them again a "
    .. "moment after you clear it."
L.HIDEUNITFRAMES_HURT = "Show When Hurt"
L.HIDEUNITFRAMES_HURT_DESC = "Show the player frame while your health isn't full."
L.HIDEUNITFRAMES_POWER = "Show for Mana, Rage, or Energy"
L.HIDEUNITFRAMES_POWER_DESC = "Show the player frame while your mana or energy isn't full, or while "
    .. "you have any rage."
L.HIDEUNITFRAMES_ALPHA = "Hidden Opacity"
L.HIDEUNITFRAMES_ALPHA_DESC = "How solid a hidden frame is. Lower lets the world show through, and "
    .. "at 0% it's out of sight until the mouse is over it."
-- ClassColors
L.CLASSCOLORS_TITLE = "Class Colors" -- [game: CLASS_COLORS]
L.CLASSCOLORS_DESC = "Show players' health bars and names in their class color on the player, "
    .. "target, focus, party, and target-of-target frames, NPCs' bars by reaction, and names in "
    .. "the friends and who lists."
L.CLASSCOLORS_FRIENDLY_BARS_OFF = "Friendly nameplate bars aren't in class colors." -- a gray row, with a button
L.CLASSCOLORS_FRIENDLY_BARS_OFF_DESC = "Blizzard's nameplates show friendly players' health bars in "
    .. "blue, not their class color."
L.CLASSCOLORS_ENEMY_BARS_OFF = "Enemy nameplate bars aren't in class colors." -- a gray row, with a button
L.CLASSCOLORS_ENEMY_BARS_OFF_DESC = "Blizzard's nameplates show enemy players' health bars in red or "
    .. "blue, not their class color."
L.CLASSCOLORS_PLATE_NAMES_OFF = "Blizzard's nameplate names aren't in class colors." -- a gray row, with a button
L.CLASSCOLORS_PLATE_NAMES_OFF_DESC = "Blizzard's nameplates show friendly players' names in white, "
    .. "not their class color. (Player Nameplates colors its own names, so this doesn't show "
    .. "while it's on.)"
L.CLASSCOLORS_SECTION_PARTS = "Bars and Names"
L.CLASSCOLORS_SECTION_FRAMES = "Frames"
L.CLASSCOLORS_BARS = "Health Bars"
L.CLASSCOLORS_BARS_DESC = "Color a player's health bar by their class."
L.CLASSCOLORS_NPC_BARS = "NPC Health Bars"
L.CLASSCOLORS_NPC_BARS_DESC = "Color an NPC's health bar red when it's hostile, yellow when it's "
    .. "neutral, and gray when someone else has tagged it. Friendly NPCs stay green."
L.CLASSCOLORS_BRIGHT_FILL = "Bright Fill"
L.CLASSCOLORS_BRIGHT_FILL_DESC = "Color health bars on the game's plain bar art. Off, the green art "
    .. "is grayed and colored, which draws every color much darker."
L.CLASSCOLORS_LIFT = "Brighten Dark Colors"
L.CLASSCOLORS_LIFT_DESC = "Make a dark class color brighter on health bars, keeping its hue, so "
    .. "the filled part stands out from the empty part. Light class colors stay as they are."
L.CLASSCOLORS_NAMES = "Name Color"
L.CLASSCOLORS_NAMES_DESC = "The color of the name on these frames. Class color applies to players "
    .. "only; other names keep Blizzard's color."
L.CLASSCOLORS_NAMES_DEFAULT = "Default"
L.CLASSCOLORS_NAMES_WHITE = "White"
L.CLASSCOLORS_NAMES_CLASS = "Class Color"
L.CLASSCOLORS_NAME_BG = "Name Backgrounds"
L.CLASSCOLORS_NAME_BG_DESC = "Color the bar behind a player's name by their class instead of "
    .. "Blizzard's faction color. Target and focus frames only."
L.CLASSCOLORS_SOCIAL = "Friends and Who List"
L.CLASSCOLORS_SOCIAL_DESC = "Show online friends' names in the friends list and names in the "
    .. "who list in their class color."
L.CLASSCOLORS_OFFLINE = "Offline Friends"
L.CLASSCOLORS_OFFLINE_DESC = "Show offline friends' names in the class Forever++ last saw them "
    .. "as, from your group, guild, chat, and players nearby."
L.CLASSCOLORS_PLAYER = "Player"
L.CLASSCOLORS_PLAYER_DESC = "Your own frame."
L.CLASSCOLORS_TARGET = "Target"
L.CLASSCOLORS_TARGET_DESC = "Your target's frame."
L.CLASSCOLORS_FOCUS = "Focus"
L.CLASSCOLORS_FOCUS_DESC = "Your focus's frame."
L.CLASSCOLORS_PARTY = "Party"
L.CLASSCOLORS_PARTY_DESC = "Your party members' frames. Raid-style party frames have their own "
    .. "class color setting in Blizzard's options."
L.CLASSCOLORS_TOT = "Target of Target" -- [game: SHOW_TARGET_OF_TARGET_TEXT]
L.CLASSCOLORS_TOT_DESC = "The small frames for your target's target and your focus's target."

-- Friendly nameplates (Lib/PlateLabel.lua and both plate modules)
L.PLATES_BLIZZARD_OFF = "Blizzard's nameplates are off." -- a gray row atop the module's options, with a button
-- Headers over the plate modules' options in Settings
L.PLATES_SECTION_NAME = "Name"
L.PLAYERNAMEPLATES_SECTION_GUILD = "Guild"
L.NPCNAMEPLATES_SECTION_TITLE = "Title"
L.NPCNAMEPLATES_SECTION_SUMMONS = "Pets and Summons"
L.PLATES_HEALTH_BAR = "Health Bar"
L.PLATES_HEALTH_BAR_ALWAYS = "Always"
L.PLATES_HEALTH_BAR_HURT = "When Hurt or in Combat"
L.PLATES_HEALTH_BAR_COMBAT = "Only in Combat"
L.PLATES_HEALTH_BAR_NEVER = "Never"
L.PLATES_NAME_COLOR = "Name Color"
L.PLATES_NAME_SIZE = "Name Size"
L.PLATES_NAME_SIZE_DESC = "How big names are, compared with the game's own size. The line under "
    .. "the name grows with it."
L.PLATES_LEVEL = "Level"
L.PLATES_LEVEL_DESC = "Where the level shows while the health bar is hidden."
-- Beside a character's name, for every choice on a nameplate. Not L.POSITION_BEFORE_NAME, an
-- item's name: some languages have a different word for each.
L.PLATES_BEFORE_NAME = "Before Name"
L.PLATES_AFTER_NAME = "After Name"
L.PLATES_LEVEL_OFF = "Off"
L.PLATES_LEVEL_FRAME = "Level Frame"
L.PLATES_LEVEL_FRAME_DESC = "What the level sits in: just the number, or one of Forever's own "
    .. "nameplate level badges."
L.PLATES_LEVEL_FRAME_NONE = "None"
L.PLATES_LEVEL_FRAME_BADGE = "Badge"
L.PLATES_LEVEL_FRAME_ROUND = "Round Badge"
L.PLATES_LEVEL_SIZE = "Level Size"
L.PLATES_LEVEL_SIZE_DESC = "How big the level is, compared with the game's own size. Its frame "
    .. "grows with it."
L.PLATES_BUFFS = "Buffs"
L.PLATES_BUFFS_DESC = "Where the buffs show while the health bar is hidden. With the bar up, Above "
    .. "Name stays above the name and the others sit beside the bar."
L.PLATES_BUFFS_ABOVE = "Above Name"
-- When a <Guild> or <Title> line shows.
L.PLATES_SUBTITLE_ALWAYS = "Always"
L.PLATES_SUBTITLE_HIDDEN = "Without Health Bar"
L.PLATES_SUBTITLE_OFF = "Never"
L.PLATES_COLOR_WHITE = "White"
L.PLATES_COLOR_GRAY = "Gray"
L.PLATES_COLOR_GREEN = "Green"
L.PLATES_COLOR_RED = "Red"
L.PLATES_COLOR_ORANGE = "Orange"
L.PLATES_COLOR_YELLOW = "Yellow"
L.PLATES_COLOR_REACTION = "Reaction"
L.PLATES_COLOR_BLUE = "Blue"
L.PLATES_COLOR_PURPLE = "Purple"
L.PLATES_COLOR_PINK = "Pink"
-- Both modules' options sit together under Layout on the Debug page, so their names say which
-- plates.
L.PLATES_CENTER_LINE_NPC = "NPC Plate Center Line"
L.PLATES_CENTER_LINE_PLAYER = "Player Plate Center Line"
L.PLATES_CENTER_LINE_DESC = "Draw a thin red line through the middle of each nameplate, to check "
    .. "the name sits centered over the unit."

-- PlayerNameplates
L.PLAYERNAMEPLATES_TITLE = "Player Nameplates"
L.PLAYERNAMEPLATES_BLIZZARD_OFF_DESC = "Blizzard's friendly player nameplates are off, so there's "
    .. "nothing to show."
L.PLAYERNAMEPLATES_DESC = "Always show friendly players' names, with their guild. Their health bar "
    .. "appears only when they're hurt or in combat, unless you change Health Bar."
L.PLAYERNAMEPLATES_HEALTH_BAR_DESC = "When a player's health bar shows: always, while they're "
    .. "missing health or in combat, only in combat, or never. Without it, only their name shows."
L.PLAYERNAMEPLATES_INSTANCE_NAMES = "Only Names in Dungeons"
-- [quotes: UNIT_NAMEPLATES_FRIENDLY_PLAYER_SHOW_ONLY_NAME]
L.PLAYERNAMEPLATES_INSTANCE_NAMES_DESC = "In dungeons and raids, show only friendly players' names, "
    .. "with the game's Only Show Names. Yours comes back when you leave."
-- A gray row atop the module's options, always shown.
L.PLAYERNAMEPLATES_INSTANCES = "Blizzard draws these plates in dungeons and raids."
L.PLAYERNAMEPLATES_INSTANCES_DESC = "The game doesn't let addons change friendly nameplates in "
    .. "dungeons and raids, so there they're Blizzard's own, and Only Names in Dungeons is all that "
    .. "reaches them."
L.PLAYERNAMEPLATES_NAME_COLOR_DESC ="The color of a player's name while the health bar is hidden."
L.PLAYERNAMEPLATES_NAME_COLOR_CLASS = "Class"
L.PLAYERNAMEPLATES_TITLES = "Earned Titles"
L.PLAYERNAMEPLATES_TITLES_DESC = "Write a player's name with the title they chose, as the game does, "
    .. "like \"Name, Master Angler\". A name from Total RP 3 Names is used over it."
L.PLAYERNAMEPLATES_ROLEPLAY_NAME = "Total RP 3 Names"
L.PLAYERNAMEPLATES_ROLEPLAY_NAME_DESC = "Write a player's name as the Total RP 3 addon does, from "
    .. "their roleplay profile, as its own nameplate settings say."
L.PLAYERNAMEPLATES_ROLEPLAY_COLOR = "Total RP 3 Name Colors"
L.PLAYERNAMEPLATES_ROLEPLAY_COLOR_DESC = "Color a player's name as the Total RP 3 addon does, with "
    .. "the color on their roleplay profile, where its own name color setting is on. Other "
    .. "players keep the color chosen above."
L.PLAYERNAMEPLATES_ROLEPLAY_ICON = "Total RP 3 Icons"
L.PLAYERNAMEPLATES_ROLEPLAY_ICON_DESC = "Show the icon on a player's roleplay profile beside their "
    .. "name, as the Total RP 3 addon does, where its own icon setting is on. It sits with the "
    .. "other icons, at their size."
L.PLAYERNAMEPLATES_LIGHT_ROGUE = "Lighter Rogue Yellow"
L.PLAYERNAMEPLATES_LIGHT_ROGUE_DESC = "With Name Color on Class, show rogues in a pale yellow, so "
    .. "they don't look like neutral NPCs, whose names are yellow too."
L.PLAYERNAMEPLATES_DIM = "Dim Other Players"
L.PLAYERNAMEPLATES_DIM_DESC = "Fade the names of players who aren't in your group or guild, your "
    .. "friends, or recent allies, so NPCs stand out in a crowd. Your target stays bright."
L.PLAYERNAMEPLATES_DIM_AMOUNT = "Dim Amount"
L.PLAYERNAMEPLATES_DIM_AMOUNT_DESC = "How much fainter other players' names are."
L.PLAYERNAMEPLATES_ICON_SIZE = "Icon Size"
L.PLAYERNAMEPLATES_ICON_SIZE_DESC = "How big the class, group, friend, and recent ally icons are, "
    .. "compared with the game's own size of names."
L.PLAYERNAMEPLATES_CLASS_ICON = "Class Icon"
L.PLAYERNAMEPLATES_CLASS_ICON_DESC = "Show a player's class icon before or after their name, next "
    .. "to it, inside the level and the other icons."
L.PLAYERNAMEPLATES_CLASS_ICON_OFF = "Off"
L.PLAYERNAMEPLATES_CLASS_ICON_STYLE = "Icon Shape"
L.PLAYERNAMEPLATES_CLASS_ICON_STYLE_DESC = "How the class icon looks: the group finder's icon in a "
    .. "ring, the game's class art cut round, or the same art square."
L.PLAYERNAMEPLATES_CLASS_ICON_SQUARE = "Square"
L.PLAYERNAMEPLATES_CLASS_ICON_ROUND = "Round"
L.PLAYERNAMEPLATES_CLASS_ICON_RING = "Ring"
L.PLAYERNAMEPLATES_CLASS_ICON_ORDER = "Icon and Level"
L.PLAYERNAMEPLATES_CLASS_ICON_ORDER_DESC = "With the level on the same side, whether the class icon "
    .. "sits next to the name, with the level past it, or past the level."
L.PLAYERNAMEPLATES_CLASS_ICON_INSIDE = "Icon Next to Name"
L.PLAYERNAMEPLATES_CLASS_ICON_OUTSIDE = "Icon Past Level"
L.PLAYERNAMEPLATES_RECENT_ALLIES = "Recent Allies" -- [game: SOCIAL_UI_RECENT_ALLIES_TAB_NAME]
L.PLAYERNAMEPLATES_RECENT_ALLIES_DESC = "How to mark players on your Recent Allies list: the "
    .. "Recent Allies icon beside their name, or their name in the game's light blue instead of "
    .. "the Name Color."
L.PLAYERNAMEPLATES_RECENT_ALLIES_OFF = "None"
L.PLAYERNAMEPLATES_RECENT_ALLIES_COLOR = "Colored Name"
L.PLAYERNAMEPLATES_RECENT_ALLIES_ICON = "Icon"
L.PLAYERNAMEPLATES_COLOR_OFF = "None"
L.PLAYERNAMEPLATES_GROUP_COLOR = "Group Member Names"
L.PLAYERNAMEPLATES_GROUP_COLOR_DESC = "Show the names of players in your party or raid in a color "
    .. "you pick, or their class color, instead of the Name Color."
L.PLAYERNAMEPLATES_GROUP_BAR_DESC = "Color group members' health bars the same way."
L.PLAYERNAMEPLATES_ENEMY_COLOR = "Enemy Player Names"
L.PLAYERNAMEPLATES_FRIEND_COLOR = "Friend Names"
L.PLAYERNAMEPLATES_FRIEND_COLOR_DESC = "Show the names of players on your friends list, and your "
    .. "Battle.net friends, in a color you pick, or their class color. A group member's color "
    .. "comes first."
L.PLAYERNAMEPLATES_FRIEND_BAR_DESC = "Color friends' health bars the same way."
L.PLAYERNAMEPLATES_ENEMY_COLOR_DESC = "Show enemy players' names on their nameplates in a color "
    .. "you pick, their class color, or the color of their level against yours. NPCs keep the "
    .. "game's colors."
L.PLAYERNAMEPLATES_ENEMY_BAR_DESC = "Color enemy players' health bars the same way."
L.PLAYERNAMEPLATES_COLOR_LEVEL = "Level"
L.PLAYERNAMEPLATES_ENEMY_FLAGGED = "Only Flagged Enemies"
L.PLAYERNAMEPLATES_ENEMY_FLAGGED_DESC = "Color only enemy players who are flagged for PvP, and "
    .. "show the enemy class icon only on them."
L.PLAYERNAMEPLATES_ENEMY_CLASS_ICON = "On Enemy Players Too"
L.PLAYERNAMEPLATES_ENEMY_CLASS_ICON_DESC = "Show the class icon beside enemy players' names on "
    .. "their nameplates too."
L.PLAYERNAMEPLATES_ENEMY_OFF = "Blizzard's enemy nameplates are off." -- a gray row, with a button
L.PLAYERNAMEPLATES_ENEMY_OFF_DESC = "Blizzard's enemy nameplates are off, so enemy players have no "
    .. "name, health bar, or class icon to change."
L.PLAYERNAMEPLATES_ENEMY_CLASS_BARS = "Blizzard already colors enemy bars by class." -- a gray row
L.PLAYERNAMEPLATES_ENEMY_CLASS_BARS_DESC = "The game's own nameplate setting shows enemy players' "
    .. "health bars in their class color, so Health Bar Too changes nothing for them while Enemy "
    .. "Player Names is on Class."
L.PLAYERNAMEPLATES_COLOR_BAR = "Health Bar Too"
L.PLAYERNAMEPLATES_GUILD_NAMES = "Guild Names"
L.PLAYERNAMEPLATES_GUILD_NAMES_DESC = "When to show a player's <Guild> under their name."
L.PLAYERNAMEPLATES_GUILD_COLOR = "Guild Name Color"
L.PLAYERNAMEPLATES_GUILD_COLOR_DESC = "The color of a player's <Guild> line."
L.PLAYERNAMEPLATES_GUILD_HIGHLIGHT = "Highlight Guildmates"
L.PLAYERNAMEPLATES_GUILD_HIGHLIGHT_DESC = "Show the <Guild> line of players in your own guild in "
    .. "the green of guild chat. With Guild Name Color on Green, your guild shows in white instead."
L.PLAYERNAMEPLATES_SOCIAL_ICONS = "Group and Friend Icons"
L.PLAYERNAMEPLATES_SOCIAL_ICONS_DESC = "Show an icon beside the names of your group members, and "
    .. "the Battle.net logo beside your friends."
L.PLAYERNAMEPLATES_ICON_SIDE = "Icon Position"
L.PLAYERNAMEPLATES_ICON_SIDE_DESC = "Which side of a name the group, friend, and recent ally icons "
    .. "sit on."
L.PLAYERNAMEPLATES_GROUP_ICON = "Group Icon"
L.PLAYERNAMEPLATES_GROUP_ICON_DESC = "Which icon group members get. With roles, members who have "
    .. "none get the Looking for Group icon."
L.PLAYERNAMEPLATES_GROUP_ICON_ROLE = "Their Role (Tank, Healer, Damage)"
L.PLAYERNAMEPLATES_GROUP_ICON_LOOKING = "Looking for Group"
L.PLAYERNAMEPLATES_TEST_ICONS = "Preview Group and Friend Icons"
L.PLAYERNAMEPLATES_TEST_ICONS_DESC = "Show an icon on every friendly player, as if they were all "
    .. "in your group or all your friends, to check how the icons look."
L.PLAYERNAMEPLATES_TEST_ICONS_OFF = "Off"
L.PLAYERNAMEPLATES_TEST_ICONS_GROUP = "Everyone in Group"
L.PLAYERNAMEPLATES_TEST_ICONS_FRIEND = "Everyone a Friend"

-- NpcNameplates
L.NPCNAMEPLATES_TITLE = "NPC Nameplates"
L.NPCNAMEPLATES_BLIZZARD_OFF_DESC = "Blizzard's friendly NPC nameplates are off, so there's nothing "
    .. "to show."
L.NPCNAMEPLATES_MINIONS_OFF = "Blizzard's nameplates for pets are off."
L.NPCNAMEPLATES_MINIONS_OFF_DESC = "The game's Minions setting under Friendly Player Nameplates is "
    .. "off, so players' pets, minions, and guardians have no nameplate to show."
L.NPCNAMEPLATES_DESC ="Always show friendly NPCs' names, with their title. Their health bar appears "
    .. "only when they're hurt or in combat, unless you change Health Bar."
L.NPCNAMEPLATES_HEALTH_BAR_DESC = "When an NPC's health bar shows: always, while it's missing "
    .. "health or in combat, only in combat, or never. Without it, only its name shows."
L.NPCNAMEPLATES_SKIP_PETS = "Skip Pets"
L.NPCNAMEPLATES_SKIP_PETS_DESC = "Leave players' pets, minions, and guardians with Blizzard's own "
    .. "nameplate instead of a name and title."
L.NPCNAMEPLATES_SKIP_TOTEMS = "Skip Totems"
L.NPCNAMEPLATES_SKIP_TOTEMS_DESC = "Leave totems with Blizzard's own nameplate instead of a name "
    .. "and title."
L.NPCNAMEPLATES_SKIP_COMPANIONS = "Skip Companions"
L.NPCNAMEPLATES_SKIP_COMPANIONS_DESC = "Leave players' companion pets with Blizzard's own nameplate "
    .. "instead of a name and title."
L.NPCNAMEPLATES_NAME_COLOR_DESC = "The color of an NPC's name while the health bar is hidden. "
    .. "Reaction colors it by how the NPC regards you, as its tooltip does."
L.NPCNAMEPLATES_TITLES = "Titles"
L.NPCNAMEPLATES_TITLES_DESC = "When to show an NPC's title, like <Innkeeper>, under its name."
L.NPCNAMEPLATES_TITLE_COLOR = "Title Color"
L.NPCNAMEPLATES_TITLE_COLOR_DESC = "The color of an NPC's <Title> line."
L.NPCNAMEPLATES_TITLE_COLOR_NAME = "Same as Name"
-- The quick toggle of the game's Friendly NPC Nameplates checkbox, in the Minimap Button's menu
L.NPCNAMEPLATES_SHOW = "Friendly NPC Nameplates" -- [game: UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS]
L.NPCNAMEPLATES_SHOW_ON = "Shown"
L.NPCNAMEPLATES_SHOW_OFF = "Hidden"
L.NPCNAMEPLATES_SHOW_TO_OFF = "<Click to hide them>"
L.NPCNAMEPLATES_SHOW_TO_ON = "<Click to show them>"
L.NPCNAMEPLATES_SHOW_COMBAT = "Changes once combat ends"
-- Its tooltip title and the key the player bound to it, "Friendly NPC Nameplates (Alt-N)"
L.NPCNAMEPLATES_SHOW_TITLE_KEY = "%s (%s)"
-- [quotes: UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS]
L.NPCNAMEPLATES_SHOW_BINDING = "Switch Friendly NPC Nameplates" -- in Blizzard's Key Bindings
-- The yellow line in the middle of the screen after a switch, worded as the game's own for its
-- nameplate keys ("Enemy Nameplates Turned Off", NAMEPLATES_MESSAGE_ENEMY_OFF).
-- [quotes: UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS]
L.NPCNAMEPLATES_SHOW_MESSAGE_ON = "Friendly NPC Nameplates Turned On"
-- [quotes: UNIT_NAMEPLATES_SHOW_FRIENDLY_NPCS]
L.NPCNAMEPLATES_SHOW_MESSAGE_OFF = "Friendly NPC Nameplates Turned Off"

-- NameplateColors
L.NAMEPLATECOLORS_TITLE = "Nameplate Colors"
L.NAMEPLATECOLORS_DESC = "Color the health bar of an enemy NPC's nameplate by what it is: a boss, a rare, "
    .. "an elite, or a caster, each in a color you pick."
L.NAMEPLATECOLORS_BOSS = "Bosses"
L.NAMEPLATECOLORS_BOSS_DESC = "The color for world and raid bosses."
L.NAMEPLATECOLORS_RARE = "Rares"
L.NAMEPLATECOLORS_RARE_DESC = "The color for rare and rare elite mobs."
L.NAMEPLATECOLORS_ELITE = "Elites"
L.NAMEPLATECOLORS_ELITE_DESC = "The color for elite mobs. A dungeon's bosses are elites to the game."
L.NAMEPLATECOLORS_CASTER = "Casters"
L.NAMEPLATECOLORS_CASTER_DESC = "The color for mobs with mana that are none of the above. Some that only "
    .. "fight in melee have mana too."
L.NAMEPLATECOLORS_OFF = "None" -- a kind that isn't colored
L.NAMEPLATECOLORS_LIGHT_BLUE = "Light Blue"
-- A gray row atop the module
L.NAMEPLATECOLORS_THREAT = "The game's own colors come first."
-- [quotes: UNIT_NAMEPLATES_THREAT_DISPLAY_HEALTHBAR_COLOR, UNIT_NAMEPLATES_THREAT_DISPLAY, NAMEPLATES_LABEL]
L.NAMEPLATECOLORS_THREAT_DESC = "A mob another player tapped stays gray, and a mob you have threat on "
    .. "keeps the game's threat color while you're in a group, when Health Bar Color is on under "
    .. "Aggro Display in the game's Nameplates options."
-- [english]
L.NAMEPLATECOLORS_PREVIEW = "Preview All Mobs As"
L.NAMEPLATECOLORS_PREVIEW_DESC = "Color every enemy NPC's nameplate as the one kind picked here, whatever "
    .. "it is, to see that kind's color without finding one. A kind set to None shows in the color it "
    .. "starts with."
L.NAMEPLATECOLORS_PRINT = "Mob Type of Target"
L.NAMEPLATECOLORS_PRINT_BUTTON = "Print"
L.NAMEPLATECOLORS_PRINT_DESC = "Print what the game says about your target, with \"secret\" for what it "
    .. "won't let an addon read, and the kind Nameplate Colors makes of it. For checking in a "
    .. "dungeon and in combat."
-- classification, boss, has mana, tapped, attackable, a player, Blizzard's bar color is a threat color, our kind
L.NAMEPLATECOLORS_PRINT_LINE = "Target: classification %s, boss %s, mana %s, tapped %s, attackable %s, "
    .. "player %s, threat color %s, kind %s"
L.NAMEPLATECOLORS_PRINT_NONE = "No target."
-- [/english]

-- NameplateComboPoints
L.NAMEPLATECOMBO_TITLE = "Nameplate Combo Points"
L.NAMEPLATECOMBO_DESC = "Show your combo points on your target's nameplate, one dot for each point "
    .. "and nothing with none. For Rogues, and Druids in Cat Form."
L.NAMEPLATECOMBO_CLASS = "This character has no combo points, so nothing shows."
L.NAMEPLATECOMBO_ICON = "Icon"
L.NAMEPLATECOMBO_ICON_DESC = "What each point looks like."
L.NAMEPLATECOMBO_ICON_CLASSIC = "Classic Point" -- the nameplates' older combo point art: a red point in a dark socket
L.NAMEPLATECOMBO_ICON_ROGUE = "Rogue Point, Red" -- the modern Rogue bar's combo point art
L.NAMEPLATECOMBO_ICON_ROGUE_BLUE = "Rogue Point, Blue"
L.NAMEPLATECOMBO_POSITION = "Position"
L.NAMEPLATECOMBO_POSITION_DESC = "Where the dots sit on the nameplate."
L.NAMEPLATECOMBO_POSITION_ABOVE = "Above the Name"
L.NAMEPLATECOMBO_POSITION_BELOW = "Below the Health Bar"
L.NAMEPLATECOMBO_SIZE = "Point Size"
L.NAMEPLATECOMBO_SIZE_DESC = "How big the dots are, compared with the game's own size."
L.NAMEPLATECOMBO_OFFSET = "Offset"
L.NAMEPLATECOMBO_OFFSET_DESC = "Move the dots further from the nameplate, clear of the debuffs above it or the cast bar below it."
-- [english]
L.NAMEPLATECOMBO_PREVIEW = "Preview Combo Points"
L.NAMEPLATECOMBO_PREVIEW_DESC = "Count made-up combo points up on your target's nameplate, one more each "
    .. "second, to see where the dots sit. Works on any class: with Debug on at login the module is "
    .. "there for all of them."
L.NAMEPLATECOMBO_PRINT = "Combo Points Read"
L.NAMEPLATECOMBO_PRINT_BUTTON = "Print"
L.NAMEPLATECOMBO_PRINT_DESC = "Print what the game gives for your combo points on your target, with "
    .. "\"secret\" when an addon can't read the number, and whether the target has a nameplate."
L.NAMEPLATECOMBO_PRINT_LINE = "Combo points %s, most %d, target has a nameplate: %s" -- count, most, true or false
-- [/english]

-- NameplateHighlight
L.NAMEPLATEHIGHLIGHT_TITLE = "Nameplate Highlight"
L.NAMEPLATEHIGHLIGHT_DESC = "Brighten the health bar of the nameplate under the mouse a little, or its "
    .. "name while only the name shows, so you can see which one you're pointing at."
L.NAMEPLATEHIGHLIGHT_STRENGTH = "Highlight Opacity"
L.NAMEPLATEHIGHLIGHT_STRENGTH_DESC = "How solid the highlight is. Lower lets the bar's own color show through."
L.NAMEPLATEHIGHLIGHT_NOTICE = "Friendly nameplates in dungeons and raids aren't lit."
L.NAMEPLATEHIGHLIGHT_NOTICE_DESC = "The game keeps them from addons there, so only enemies' nameplates "
    .. "light up inside."

-- TargetMarkers
L.TARGETMARKERS_TITLE = "Target Markers"
L.TARGETMARKERS_DESC = "Open a ring of the raid icons at your mouse with a key, and mark your target "
    .. "or the ground by pointing at one. Works in combat."
L.TARGETMARKERS_BINDING = "Marker Ring" -- in Blizzard's Key Bindings
L.TARGETMARKERS_NO_KEY = "No key is bound yet." -- a gray row atop the module, with a button
-- [quotes: KEY_BINDINGS]
L.TARGETMARKERS_NO_KEY_DESC = "The ring opens with a key you choose in Key Bindings, under Forever++."
L.TARGETMARKERS_BIND = "Key Bindings" -- [game: KEY_BINDINGS]
L.TARGETMARKERS_MOUSEOVER = "Mark What's under the Mouse"
L.TARGETMARKERS_MOUSEOVER_DESC = "When your mouse is over a unit as you press the key, target it, so "
    .. "it's the one marked. Off, the ring always marks your current target."
L.TARGETMARKERS_SCALE = "Ring Size"
L.TARGETMARKERS_SCALE_DESC = "How big the ring is, compared with the game's own size."
L.TARGETMARKERS_CLEAR_ALL = "Clear All World Markers"
L.TARGETMARKERS_ON_GROUND = "%s on the Ground" -- a raid icon's name, with Shift held: a world marker
L.TARGETMARKERS_SHIFT_HINT = "Hold Shift to place a world marker" -- under the ring, in a group

-- RareAlert
L.RAREALERT_TITLE = "Rare Alert"
L.RAREALERT_DESC = "Play a sound and say in chat when a rare or rare elite is near, with where it is, "
    .. "and show its name at the top of the screen."
L.RAREALERT_NOTICE = "Stays quiet in dungeons, raids, and battlegrounds." -- a gray row atop the module
L.RAREALERT_NOTICE_DESC = "A rare found by its nameplate or the mouse is placed where you stand, since "
    .. "the game doesn't tell addons where it is."
L.RAREALERT_PLATES_OFF_DESC = "Blizzard's enemy nameplates are off, so no rare shows a nameplate to "
    .. "find it by."
L.RAREALERT_NAMEPLATE = "Nameplates"
L.RAREALERT_NAMEPLATE_DESC = "Alert when a rare's nameplate shows."
L.RAREALERT_TARGET = "Target and Mouseover"
L.RAREALERT_TARGET_DESC = "Alert when you target a rare or point at one with the mouse."
L.RAREALERT_VIGNETTE = "Minimap Markers"
L.RAREALERT_VIGNETTE_DESC = "Alert when the game marks a rare on your minimap. Not every rare is marked."
L.RAREALERT_ELITE_ONLY = "Rare Elites Only"
L.RAREALERT_ELITE_ONLY_DESC = "Alert only for rare elites, and leave plain rares alone."
L.RAREALERT_MINUTES = "Alert Again After"
L.RAREALERT_MINUTES_DESC = "How long before the same rare alerts again."
L.RAREALERT_SECTION_ALERT = "Alert"
L.RAREALERT_SOUND_DESC = "Play a sound with the alert."
L.RAREALERT_WARNING = "Raid Warning" -- [game: RAID_WARNING]
L.RAREALERT_WARNING_DESC = "Show the rare's name in large text at the top of the screen, where the game "
    .. "shows a raid warning."
L.RAREALERT_PIN = "Map Pin" -- [game: MAP_PIN]
L.RAREALERT_PIN_DESC = "Put your map pin on the rare's spot, in place of the one you had."
L.RAREALERT_CHAT_DESC = "Say in chat which rare it is, and where it is as map coordinates."
L.RAREALERT_RARE = "Rare" -- [game: MAP_LEGEND_RARE]
L.RAREALERT_RAREELITE = "Rare Elite" -- [game: MAP_LEGEND_RAREELITE]
L.RAREALERT_FOUND = "%s: %s" -- the kind of rare, then its name: "Rare Elite: Name"
L.RAREALERT_LINE = "%s at %s" -- the line above, then map coordinates: "45.2, 67.8"
L.RAREALERT_SAMPLE_NAME = "Rare Name" -- the made-up rare in the example line and the preview
L.RAREALERT_TEST = "Preview Alert"
L.RAREALERT_TEST_BUTTON = "Play"
L.RAREALERT_TEST_DESC = "Play the alert for a made-up rare, without finding one."
