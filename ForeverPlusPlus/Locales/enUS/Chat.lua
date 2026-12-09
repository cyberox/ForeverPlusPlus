-- English text for the chat modules. Locales/enUS/Core.lua says how locale files work.
local _, ns = ...

local L = ns.NewLocale("enUS")
if not L then
    return
end

-- ChatTools (its parts are ChatCopy, below, ChatHistory, and ChatArrowKeys)
L.CHATTOOLS_TITLE = "Chat Tools"
L.CHATTOOLS_DESC = "Copy chat, or a web address in it, as text, keep its latest lines across a login, "
    .. "and use the arrow keys in the chat box without holding Alt."

-- ChatCopy
L.CHATCOPY_TITLE = "Chat Copy"
L.CHATCOPY_DESC = "Add a button beside the chat window that opens the chat as text you can "
    .. "select and copy."
L.CHATCOPY_TOOLTIP = "Copy Chat"
L.CHATCOPY_TOOLTIP_DESC = "Open the chat as text you can select and copy."
L.CHATCOPY_STAMPS = "Click Timestamps"
L.CHATCOPY_STAMPS_DESC = "Click a chat line's timestamp to copy that line. Needs the game's chat "
    .. "timestamps turned on."
L.CHATCOPY_STAMPS_PROMPT = "Press Ctrl+C to copy this chat line."
L.CHATCOPY_BUTTON_HIDDEN = "The chat buttons are hidden, so its button can't show."
L.CHATCOPY_BUTTON_HIDDEN_DESC = "Blizzard's buttons beside the chat window are hidden, most likely "
    .. "by another chat addon, and Chat Copy's button sits with them. Click Timestamps still works."
L.CHATCOPY_HIDDEN ="(hidden by the game)"
L.CHATCOPY_EMPTY = "(no chat yet)"
L.CHATCOPY_SELECT_ALL = "Select All" -- [game: MENU_EDIT_SELECT_ALL]
L.CHATCOPY_SELECT_HINT = "Press Ctrl+C to copy."

-- ChatSounds
L.CHATSOUNDS_TITLE = "Chat Sounds"
L.CHATSOUNDS_DESC = "Play a sound when someone else writes in guild, officer, party, or raid chat, "
    .. "or whispers you."
L.CHATSOUNDS_GUILD = "Guild"
L.CHATSOUNDS_GUILD_DESC = "Play a sound when someone writes in guild chat."
L.CHATSOUNDS_OFFICER = "Officer"
L.CHATSOUNDS_OFFICER_DESC = "Play a sound when someone writes in officer chat."
L.CHATSOUNDS_PARTY = "Party"
L.CHATSOUNDS_PARTY_DESC = "Play a sound when someone writes in party chat."
L.CHATSOUNDS_RAID = "Raid"
L.CHATSOUNDS_RAID_DESC = "Play a sound when someone writes in raid chat. Raid warnings already "
    .. "play the game's own."
L.CHATSOUNDS_WHISPER = "Whispers"
L.CHATSOUNDS_WHISPER_DESC = "Play a sound when someone whispers you, in place of the game's own "
    .. "whisper sound, which is muted while this is on."
L.CHATSOUNDS_SOUND_DESC = "The sound played. Lines that come within two seconds of a sound play "
    .. "nothing."

-- ChatText
L.CHATTEXT_TITLE = "Chat Text"
L.CHATTEXT_DESC = "Change what chat lines say: players' levels, short channel names, tooltips for "
    .. "links, quest links, your name in color, and the game's own noise kept out."

-- ChatLevels
L.CHATLEVELS_TITLE = "Chat Levels"
L.CHATLEVELS_DESC = "Show each player's level before their name in chat, colored like a quest of "
    .. "that level."
L.CHATLEVELS_LOOKUP = "Look Up Level"
L.CHATLEVELS_LOOKUP_DESC = "Add Look Up Level to a name's right-click menu in chat: it sends a /who, "
    .. "and the level shows once it answers. Shift+click a name to do the same."
L.CHATLEVELS_TEST = "Preview Chat Levels"
L.CHATLEVELS_TEST_BUTTON = "Show"
L.CHATLEVELS_TEST_DESC = "Add a few made-up trade chat lines from made-up players, with their "
    .. "levels and class colors, to your first chat window. Nobody else sees them."
L.CHATLEVELS_TEST_LINE = "[2. T] %s: %s" -- after a short trade channel, the name link and the line
L.CHATLEVELS_TEST_1 = "LF healer for Scarlet Monastery, then we go"
L.CHATLEVELS_TEST_2 = "WTB Mageweave Cloth, paying well"
L.CHATLEVELS_TEST_3 = "anyone know where the Defias are?"
L.CHATLEVELS_TEST_4 = "Selling Heavy Leather, 20 stacks, pst"

-- ShortChannelNames
L.SHORTCHANNELNAMES_TITLE = "Short Channel Names"
L.SHORTCHANNELNAMES_DESC = "Show chat channels as [1], [G], or [1. G] instead of [1. General]."
L.SHORTCHANNELNAMES_STYLE = "Style"
L.SHORTCHANNELNAMES_STYLE_DESC = "How a channel shows: its number, its first letter, its initials "
    .. "(LFG for LookingForGroup), its name without the zone, or the number with one of those."
L.SHORTCHANNELNAMES_NUMBER = "Number: [1]"
L.SHORTCHANNELNAMES_LETTER = "Letter: [G]"
L.SHORTCHANNELNAMES_INITIALS = "Initials: [LFG]"
L.SHORTCHANNELNAMES_NAME = "Name: [General]"
L.SHORTCHANNELNAMES_BOTH = "Number and Letter: [1. G]"
L.SHORTCHANNELNAMES_NUMBER_INITIALS = "Number and Initials: [1. LFG]"
L.SHORTCHANNELNAMES_NUMBER_NAME = "Number and Name: [1. General]"
L.SHORTCHANNELNAMES_CHAT_TYPES = "Guild, Party, and Raid"
L.SHORTCHANNELNAMES_CHAT_TYPES_DESC = "Also shorten [Guild], [Officer], [Party], [Raid], [Raid "
    .. "Warning], and [Instance] to [GD], [O], [P], [R], [RW], and [I], their leaders' to [PL], "
    .. "[RL], and [IL], and the party guide's to [PG]."
L.SHORTCHANNELNAMES_GUILD = "GD"
L.SHORTCHANNELNAMES_OFFICER = "O"
L.SHORTCHANNELNAMES_PARTY = "P"
L.SHORTCHANNELNAMES_PARTY_LEADER = "PL"
L.SHORTCHANNELNAMES_PARTY_GUIDE = "PG"
L.SHORTCHANNELNAMES_RAID = "R"
L.SHORTCHANNELNAMES_RAID_LEADER = "RL"
L.SHORTCHANNELNAMES_RAID_WARNING = "RW"
L.SHORTCHANNELNAMES_INSTANCE = "I"
L.SHORTCHANNELNAMES_INSTANCE_LEADER = "IL"

-- QuestLinks
L.QUESTLINKS_TITLE = "Quest Links"
L.QUESTLINKS_DESC = "Make the quests players with Questie link in chat, like [[34] A Grim Task (304)], "
    .. "into quest links you can click to see the quest, as if they'd linked it from their quest log."
L.QUESTLINKS_LEVELS = "Quest Levels"
L.QUESTLINKS_LEVELS_DESC = "Show a quest's level before each quest link in chat, like [60+] for an "
    .. "elite quest. Only you see it."

-- ChatHistory
L.CHATHISTORY_TITLE = "Chat History"
L.CHATHISTORY_DESC = "Keep the chat windows' latest lines when you log out or reload, and "
    .. "show them again when you log in. Whispers aren't kept."
L.CHATHISTORY_LINES = "Lines Saved"
L.CHATHISTORY_LINES_DESC = "How many of each chat window's latest lines are kept."
L.CHATHISTORY_DIVIDER = "-- Earlier chat --"
L.CHATHISTORY_DIVIDER_OPTION = "Earlier Chat Line"
L.CHATHISTORY_DIVIDER_DESC = "Show a gray line between the restored chat and new chat."

-- ChatArrowKeys
L.CHATARROWKEYS_TITLE = "Chat Arrow Keys"
L.CHATARROWKEYS_DESC = "Use the arrow keys in chat without holding Alt: Up and Down bring back what "
    .. "you sent before, and Left and Right move through the text. They don't move your character "
    .. "while the chat box is open."

-- WebLinks
L.WEBLINKS_TITLE = "Web Links"
L.WEBLINKS_DESC = "Turn web addresses in chat into links you can click to copy the address."
L.WEBLINKS_PROMPT = "Press Ctrl+C to copy this web address."

-- SocialButton
L.SOCIALBUTTON_TITLE = "Social Button"
L.SOCIALBUTTON_DESC = "Move the social (Quick Join) button down beside the chat window's other "
    .. "buttons."
L.SOCIALBUTTON_MENU = "Social"

-- The column of chat buttons (Lib/Chat.lua), for every module with a button in it.
L.CHAT_BUTTON_FOLDED = "The chat window is too short for its button, so it's in the chat menu."
L.CHAT_BUTTON_FOLDED_DESC = "The button didn't fit above the speech bubble button beside the chat "
    .. "window, so it's listed at the bottom of that button's menu instead. Make the chat window "
    .. "taller to bring it back."

-- ChatButtonsEveryTab (Chat Buttons)
L.CHATBUTTONS_TITLE = "Chat Buttons" -- the header over Chat Window's three parts for them
L.CHATBUTTONSEVERYTAB_TITLE = "Chat Buttons on Every Tab"
L.CHATBUTTONSEVERYTAB_DESC = "Keep the buttons beside the chat window whichever chat tab is in front: "
    .. "the game's chat menu and channels buttons, and the ones Forever++ adds. The game only shows "
    .. "them on the first tab."

-- ChatFilters
L.CHATFILTERS_TITLE = "Chat Filters"
L.CHATFILTERS_DESC = "Keep kinds of the game's own chat noise out of your chat windows."
L.CHATFILTERS_SECTION_GAME = "Game Messages" -- the header over the kinds of the game's own lines
L.CHATFILTERS_LEARNED = "Learned Spells"
L.CHATFILTERS_LEARNED_DESC = "Hide the lines about spells, abilities, and new ranks you or your pet "
    .. "learned or unlearned, such as after visiting a trainer. Recipes still show."
L.CHATFILTERS_DUELS = "Other Players' Duels"
L.CHATFILTERS_DUELS_DESC = "Hide who won the duels nearby. Your own duels still show."
L.CHATFILTERS_CHANNELS = "Channel Notices"
L.CHATFILTERS_CHANNELS_DESC = "Hide the lines about joining, leaving, and changing channels, "
    .. "such as General and Trade as you move between zones."
L.CHATFILTERS_DRUNK = "Other Players Drinking"
L.CHATFILTERS_DRUNK_DESC = "Hide the lines saying someone nearby looks tipsy, drunk, or sober "
    .. "again. Your own still show."
L.CHATFILTERS_ONLINE = "Friends Online and Offline"
L.CHATFILTERS_ONLINE_DESC = "Hide the lines saying a friend or guildmate came online or went offline."
L.CHATFILTERS_AWAY = "Away and Busy"
L.CHATFILTERS_AWAY_DESC = "Hide the lines saying you're now away or busy, or no longer are."
L.CHATFILTERS_SECTION_ADDON = "This Addon"
L.CHATFILTERS_ADDON = "Forever++ Messages"
L.CHATFILTERS_ADDON_DESC = "Hide everything Forever++'s modules say in chat by themselves, all at "
    .. "once. Replies to /fpp commands still show."

-- ChatWindow
L.CHATWINDOW_TITLE = "Chat Window"
L.CHATWINDOW_DESC = "Change the chat windows themselves: their font, a border, their tabs, the "
    .. "buttons beside them, the box you type in, text that stays on screen, and a button that hides "
    .. "the chat."

-- ChatFont
L.CHATFONT_TITLE = "Chat Font"
L.CHATFONT_DESC = "Draw the chat windows in another of the game's fonts, and if you like, every "
    .. "window's text at one size."
L.CHATFONT_FONT = "Font"
L.CHATFONT_FONT_DESC = "The font the chat windows use."
L.CHATFONT_INPUT = "Chat Input"
L.CHATFONT_INPUT_DESC = "Use the font for the text you type into the chat box too. Its size stays as it is."
L.CHATFONT_SIZE_SLIDER = "Size" -- the slider in Text Size's row
L.CHATFONT_SIZE = "Text Size"
L.CHATFONT_SIZE_DESC = "Set the text of every chat window to this size at once, whisper windows "
    .. "and new ones too. Turned off, each window keeps the size it has."

-- ChatBorder
L.CHATBORDER_TITLE = "Chat Border"
L.CHATBORDER_DESC = "Draw a border around each chat window in the game's own frame art, whatever "
    .. "its background is set to."
L.CHATBORDER_STYLE = "Border"
L.CHATBORDER_STYLE_DESC = "The border around the chat windows, in the game's own art."
L.CHATBORDER_STYLE_THIN = "Thin" -- the tooltip border
L.CHATBORDER_STYLE_STONE = "Stone" -- the dialog border
L.CHATBORDER_STYLE_GOLD = "Gold" -- the gold dialog border
L.CHATBORDER_COLOR = "Color"
L.CHATBORDER_COLOR_DESC = "The border's color. Default leaves the art as the game draws it."
L.CHATBORDER_COLOR_DEFAULT = "Default"
L.CHATBORDER_COLOR_CLASS = "Class Color"
L.CHATBORDER_COLOR_GOLD = "Gold"
L.CHATBORDER_COLOR_GRAY = "Gray"
L.CHATBORDER_COLOR_BLACK = "Black"
L.CHATBORDER_COLOR_BLUE = "Blue"
L.CHATBORDER_COLOR_GREEN = "Green"
L.CHATBORDER_COLOR_RED = "Red"
L.CHATBORDER_OPACITY = "Opacity"
L.CHATBORDER_OPACITY_DESC = "How solid the border is. Lower lets the game show through."
L.CHATBORDER_FADE = "Fade with Chat"
L.CHATBORDER_FADE_DESC = "Fade the border when the mouse leaves the chat window, as the game fades "
    .. "the window's tabs, and bring it back when the mouse comes over the chat again."
L.CHATBORDER_SECTION_EDITBOX = "Edit Box"
L.CHATBORDER_EDITBOX = "Include Edit Box"
L.CHATBORDER_EDITBOX_DESC = "Draw the box you type chat in with the same border, joined to the "
    .. "chat window's, in place of the game's own box."
L.CHATBORDER_EDITBOX_CHANNEL = "Chat Color while Typing"
L.CHATBORDER_EDITBOX_CHANNEL_DESC = "While you type, color the edit box's border for the chat you're "
    .. "typing in, such as green for guild and pink for a whisper, as the game lights its own box."
L.CHATBORDER_FADE_OPACITY = "Faded Opacity"
L.CHATBORDER_FADE_OPACITY_DESC = "How solid the border is while the mouse is away from the chat. "
    .. "Lower lets the game show through."

-- PersistentChat
L.PERSISTENTCHAT_TITLE = "Keep Chat Visible" -- Persistent Chat up to 1.4.0
L.PERSISTENTCHAT_DESC = "Keep chat text on screen for longer than the game's two minutes, or for good."
L.PERSISTENTCHAT_FOR = "Keep For"
L.PERSISTENTCHAT_FOR_DESC = "How long chat text stays before it fades. At its last step, Always, it never fades."
L.PERSISTENTCHAT_ALWAYS = "Always" -- Keep For's last step

-- HideCombatLogTab
L.HIDECOMBATLOGTAB_TITLE = "Hide Combat Log Tab"
L.HIDECOMBATLOGTAB_DESC = "Take the Combat Log's tab off the chat window, while the log is docked "
    .. "there. The log itself keeps working."

-- MovableCombatLogTab
L.MOVABLECOMBATLOGTAB_TITLE = "Movable Combat Log Tab"
L.MOVABLECOMBATLOGTAB_DESC = "Let the Combat Log's tab be dragged anywhere among your chat tabs, "
    .. "even after the ones you made, instead of staying right after General."

-- ChatTabResize (Chat Tabs)
L.CHATTABS_TITLE = "Chat Tabs" -- the header over Chat Window's parts for them
L.CHATTABS_RESIZE = "Resizable Tabs"
L.CHATTABS_HIDE = "Hide Tabs"
L.CHATTABS_COMBATLOG = "Combat Log Tab"
L.CHATTABS_COMBATLOG_DESC = "Let the Combat Log's tab be dragged anywhere among your chat tabs, or "
    .. "hide it. The log itself keeps working."
L.CHATTABS_COMBATLOG_MODE = "Tab"
L.CHATTABS_COMBATLOG_MODE_DESC = "Movable lets you drag the tab anywhere among your chat tabs, even "
    .. "after the ones you made. Hidden takes it off the chat window while the log is docked there."
L.CHATTABS_COMBATLOG_MOVABLE = "Movable"
L.CHATTABS_COMBATLOG_HIDDEN = "Hidden"
L.CHATTABRESIZE_TITLE = "Resizable Chat Tabs" -- the module's title up to 1.10.0, for the changelog
L.CHATTABRESIZE_DESC = "Drag the General chat tab up or down to make the main chat window taller "
    .. "or shorter."
L.CHATTABRESIZE_NOTICE = "The new height lasts until you reload."
L.CHATTABRESIZE_NOTICE_DESC = "Edit Mode keeps the chat window's height, and puts it back after a "
    .. "/reload or a change of layout. Set it in Edit Mode to keep it."
L.CHATTABRESIZE_SAVE = "Save to Edit Mode"
L.CHATTABRESIZE_SAVE_DESC = "Save the new height in your Edit Mode layout when you let go of the tab, "
    .. "so it lasts as a height set in Edit Mode does. In combat it's saved once combat ends."
L.CHATTABRESIZE_PRESET = "The height can't be saved in one of the game's own layouts."
L.CHATTABRESIZE_PRESET_DESC = "Your Edit Mode layout is one that comes with the game, which can't be "
    .. "changed, so the new height lasts until you reload. Make a layout of your own in Edit Mode "
    .. "and the height is saved in it."

-- HideChatButtons
L.HIDECHATBUTTONS_TITLE = "Hide Chat Buttons"
L.HIDECHATBUTTONS_DESC = "Hide the buttons beside the chat window until the mouse is over the "
    .. "chat, fading in and out with its tabs."

-- HideChatTabs
L.HIDECHATTABS_TITLE = "Hide Chat Tabs"
L.HIDECHATTABS_DESC = "Hide the chat windows' tabs until the mouse is over the chat, fading in and "
    .. "out as the game dims them. A tab with a new message still flashes, and a hidden tab still "
    .. "takes clicks."

-- ChatToggle
L.CHATTOGGLE_TITLE = "Chat Toggle"
L.CHATTOGGLE_DESC = "Add a button under the chat buttons that hides the chat windows, their tabs, "
    .. "and the buttons beside them, and shows them again."
L.CHATTOGGLE_HIDE = "Hide Chat" -- the button's tooltip while the chat shows
L.CHATTOGGLE_SHOW = "Show Chat" -- the button's tooltip while the chat is hidden
L.CHATTOGGLE_BINDING = "Hide or Show Chat" -- in Blizzard's Key Bindings

-- EditBoxOnTop (Chat Edit Box)
L.CHATEDITBOX_TITLE = "Chat Edit Box" -- the header over Chat Window's two parts for it
L.EDITBOXONTOP_TITLE = "Edit Box on Top"
L.EDITBOXONTOP_DESC = "Put the box you type chat in above the chat window's tabs instead of under "
    .. "the window."

-- UndimmedEditBox
L.UNDIMMEDEDITBOX_TITLE = "Undimmed Edit Box"
L.UNDIMMEDEDITBOX_DESC = "Keep the box you type chat in at full strength while you aren't typing, "
    .. "instead of dimmed."
-- [quotes: CHAT_STYLE, IM_STYLE]
L.UNDIMMEDEDITBOX_NOT_IM = "Needs \"Chat Style\" set to \"IM Style\"."
L.UNDIMMEDEDITBOX_NOT_IM_DESC = "With another chat style the game hides the edit box until you "
    .. "type, so there is nothing to keep bright."

-- ChatLinkTooltips
L.CHATLINKTOOLTIPS_TITLE = "Chat Link Tooltips"
L.CHATLINKTOOLTIPS_DESC = "Show the tooltip of an item, spell, quest, or other link in chat while "
    .. "the mouse is over it, without clicking it."
L.CHATLINKTOOLTIPS_POSITION = "Position"
L.CHATLINKTOOLTIPS_POSITION_DESC = "Where the tooltip shows: at your mouse, or where the game puts "
    .. "its tooltips."
L.CHATLINKTOOLTIPS_AT_CURSOR = "At the Cursor"

-- Mentions
L.MENTIONS_TITLE = "Mentions"
L.MENTIONS_DESC = "Color your name and keywords of your own when other players write them in channels, "
    .. "say, yell, guild, party, raid, or instance chat, and play a sound."
L.MENTIONS_NAME = "Your Name"
L.MENTIONS_NAME_DESC = "Color your character's name, not only your keywords."
L.MENTIONS_WORDS = "Keywords"
L.MENTIONS_WORDS_BUTTON = "Set Keywords"
L.MENTIONS_WORDS_DESC = "Words to color besides your name, such as \"healer\" or \"LFM BRD\". Only whole "
    .. "words count, and capitals don't matter."
L.MENTIONS_WORDS_PROMPT = "Keywords to color in chat, separated by commas. Leave it blank for none."
L.MENTIONS_WORDS_SET = "Mentions: coloring %s in chat." -- the keywords, separated by commas
L.MENTIONS_WORDS_CLEARED = "Mentions: no keywords now."
L.MENTIONS_COLOR = "Color"
L.MENTIONS_COLOR_DESC = "The color of your name and keywords in a chat line."
L.MENTIONS_COLOR_ORANGE = "Orange"
L.MENTIONS_COLOR_GOLD = "Gold"
L.MENTIONS_COLOR_RED = "Red"
L.MENTIONS_COLOR_GREEN = "Green"
L.MENTIONS_COLOR_WHITE = "White"
L.MENTIONS_SOUND_DESC = "The sound played when someone mentions you. Mentions within two seconds of a "
    .. "sound play nothing."
L.MENTIONS_FLASH = "Flash Taskbar"
L.MENTIONS_FLASH_DESC = "Flash the game's icon on your taskbar when someone mentions you while the game "
    .. "is in the background."
-- a line in the Settings preview's sample chat: your character's name, and a web address to keep as it is
L.MENTIONS_SAMPLE = "%s, are you coming to Deadmines? The guide is at www.wowhead.com"

-- WhisperWindow
L.WHISPERWINDOW_TITLE = "Whisper Window"
L.WHISPERWINDOW_DESC = "Keep whispers in a window of their own, a conversation per person, with a "
    .. "box to reply in. Conversations are saved for each character."
L.WHISPERWINDOW_WINDOW_TITLE = "Whispers"
L.WHISPERWINDOW_SECTION_WINDOW = "Window"
L.WHISPERWINDOW_SECTION_OPACITY = "Opacity"
L.WHISPERWINDOW_OPEN = "Open for Whispers"
L.WHISPERWINDOW_OPEN_DESC = "Open the window when a whisper comes in, or when you send one from "
    .. "chat. In combat, it waits until combat ends."
L.WHISPERWINDOW_HIDE = "Hide Whispers in Chat"
L.WHISPERWINDOW_HIDE_DESC = "Leave whispers, and away and busy replies, out of the chat windows "
    .. "once the Whisper Window has them. A whisper whose text the game hides still shows in chat."
L.WHISPERWINDOW_BUTTON = "Chat Button"
L.WHISPERWINDOW_BUTTON_DESC = "Add a button beside the chat window that opens the Whisper Window "
    .. "and counts unread whispers."
L.WHISPERWINDOW_BUTTON_HIDDEN = "The chat buttons are hidden, so the Chat Button can't show."
L.WHISPERWINDOW_BUTTON_HIDDEN_DESC = "Blizzard's buttons beside the chat window are hidden, most "
    .. "likely by another chat addon, and the Chat Button sits with them. Open the window with "
    .. "/fpp whispers, or Show below."
L.WHISPERWINDOW_ALPHA = "Standing Still"
L.WHISPERWINDOW_ALPHA_DESC = "How solid the window is while you stand still, point at it, or type "
    .. "in it. Lower lets the game show through."
L.WHISPERWINDOW_MOVING = "While Moving"
L.WHISPERWINDOW_MOVING_DESC = "How solid the window is while you move, out of combat."
L.WHISPERWINDOW_COMBAT = "In Combat"
L.WHISPERWINDOW_COMBAT_DESC = "How solid the window is in combat."
L.WHISPERWINDOW_SHOW = "Whispers"
L.WHISPERWINDOW_SHOW_BUTTON = "Show"
L.WHISPERWINDOW_SHOW_DESC = "Open the Whisper Window."
L.WHISPERWINDOW_CLEAR = "Clear"
L.WHISPERWINDOW_CLEAR_NAME = "Saved Conversations"
L.WHISPERWINDOW_CLEAR_DESC = "Forget every conversation of this character."
L.WHISPERWINDOW_CLEAR_CONFIRM = "Forget every conversation of this character?"
L.WHISPERWINDOW_COMMAND = "open the Whisper Window, on a conversation with a name"
L.WHISPERWINDOW_COMMAND_USAGE = "[name]"
L.WHISPERWINDOW_TOOLTIP = "Whispers"
L.WHISPERWINDOW_TOOLTIP_DESC = "Open your conversations."
L.WHISPERWINDOW_SUMMARY = { "%d conversation", "%d conversations" } -- how many
L.WHISPERWINDOW_SUMMARY_UNREAD = "%s, %d unread" -- "3 conversations", unread whispers
L.WHISPERWINDOW_PREVIEW_YOU = "You: %s" -- your last whisper, in the list
L.WHISPERWINDOW_REPLY_HINT = "Whisper %s" -- name
L.WHISPERWINDOW_UNREAD = "%d new" -- unread whispers in a conversation
L.WHISPERWINDOW_NONE = "No conversation picked."
L.WHISPERWINDOW_YOU = "You"
L.WHISPERWINDOW_LINE = "%s %s: %s" -- time, who, the whisper
L.WHISPERWINDOW_INFO_LINE = "%s %s" -- time, what happened
L.WHISPERWINDOW_FULL_NAME = "%s %s" -- first name, surname
L.WHISPERWINDOW_LEVEL = "Level %d"
L.WHISPERWINDOW_PLAYING = "Playing %s" -- a Battle.net friend's character
L.WHISPERWINDOW_GUILD_NAME = "<%s>" -- their guild, as Blizzard's tooltips show it
L.WHISPERWINDOW_FRIEND = "Friend"
L.WHISPERWINDOW_GUILD = "Guild"
L.WHISPERWINDOW_OFFLINE = "Offline"
L.WHISPERWINDOW_UNKNOWN = "Level and zone show for friends, guildmates, and players nearby."
L.WHISPERWINDOW_AFK = "Away: %s" -- the away message
L.WHISPERWINDOW_DND = "Busy: %s" -- the busy message
L.WHISPERWINDOW_INVITE = "Invite"
L.WHISPERWINDOW_MENU_COMBAT = "More after combat" -- a gray line in the short menu a name gets in combat
L.WHISPERWINDOW_REMOVE = "Remove Conversation"
L.WHISPERWINDOW_REMOVE_CONFIRM = "Forget your conversation with %s?" -- name
L.WHISPERWINDOW_NEW = "New Whisper"
L.WHISPERWINDOW_NEW_PROMPT = "Whisper who?"
L.WHISPERWINDOW_LOCKED = "Chat is restricted here right now."
L.WHISPERWINDOW_TEST = "Preview Conversation"
L.WHISPERWINDOW_TEST_BUTTON = "Send"
L.WHISPERWINDOW_TEST_DESC = "Add a made-up conversation to the Whisper Window, a few whispers back "
    .. "and forth with a Night Elf Druid, to see how it looks. It doesn't open the window, so its "
    .. "whispers count as unread on the chat button. Replies to it go nowhere."
L.WHISPERWINDOW_TEST_NAME = "Testy Moonwhisper"
L.WHISPERWINDOW_TEST_RACE = "Night Elf"
L.WHISPERWINDOW_TEST_CLASS = "Druid"
-- Made-up whispers, in the preview on the Settings page and the Preview Conversation. 1 to 5 go
-- back and forth with a level 19 healer (odd ones theirs, even ones yours), 6 and 7 are another
-- player's, unread, and 8 is a third player's, which 9 answers.
L.WHISPERWINDOW_SAMPLE_1 = "Hey, are you still looking for a healer?"
L.WHISPERWINDOW_SAMPLE_2 = "Yes! We have a tank and two DPS so far."
L.WHISPERWINDOW_SAMPLE_3 = "Great, I'm level 19, is that okay?"
L.WHISPERWINDOW_SAMPLE_4 = "Perfect, sending an invite now."
L.WHISPERWINDOW_SAMPLE_5 = "Thanks! On my way."
L.WHISPERWINDOW_SAMPLE_6 = "Want to quest together?"
L.WHISPERWINDOW_SAMPLE_7 = "I'm at the inn whenever you're ready."
L.WHISPERWINDOW_SAMPLE_8 = "Thanks for the buff!"
L.WHISPERWINDOW_SAMPLE_9 = "You're welcome, good luck out there!"
L.WHISPERWINDOW_BNET_OFFLINE ="This Battle.net friend isn't online."
