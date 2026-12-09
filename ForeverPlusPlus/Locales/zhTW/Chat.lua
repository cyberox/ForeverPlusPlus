local _, ns = ...
local L = ns.NewLocale("zhTW")
if not L then
    return
end

-- ChatTools (its parts are ChatCopy, below, ChatHistory, and ChatArrowKeys)
L.CHATTOOLS_TITLE = "聊天工具"
L.CHATTOOLS_DESC = "將聊天或其中的網址複製為文字，登入後保留最近的聊天內容，並且不用按住Alt就能在聊天輸入框中使用方向鍵。"

-- ChatCopy
L.CHATCOPY_TITLE = "聊天複製"
L.CHATCOPY_DESC = "在聊天視窗旁加入一個按鈕，將聊天內容開啟為可選取和複製的文字。"
L.CHATCOPY_TOOLTIP = "複製聊天"
L.CHATCOPY_TOOLTIP_DESC = "將聊天內容開啟為可選取和複製的文字。"
L.CHATCOPY_STAMPS = "點擊時間標記"
L.CHATCOPY_STAMPS_DESC = "點擊聊天訊息的時間標記即可複製該行。需要開啟遊戲的聊天時間標記。"
L.CHATCOPY_STAMPS_PROMPT = "按Ctrl+C複製這行聊天訊息。"
L.CHATCOPY_BUTTON_HIDDEN = "聊天按鈕已隱藏，因此它的按鈕無法顯示。"
L.CHATCOPY_BUTTON_HIDDEN_DESC = "暴雪在聊天視窗旁的按鈕已被隱藏，很可能是其他聊天插件所為，"
    .. "而「聊天複製」的按鈕和它們放在一起。「點擊時間標記」仍可使用。"
L.CHATCOPY_HIDDEN = "（已被遊戲隱藏）"
L.CHATCOPY_EMPTY = "（尚無聊天內容）"
L.CHATCOPY_SELECT_ALL = "全選"
L.CHATCOPY_SELECT_HINT = "按Ctrl+C複製。"

-- ChatSounds
L.CHATSOUNDS_TITLE = "聊天音效"
L.CHATSOUNDS_DESC = "其他人在公會、幹部、隊伍或團隊頻道發言，或對你說悄悄話時播放音效。"
L.CHATSOUNDS_GUILD = "公會"
L.CHATSOUNDS_GUILD_DESC = "有人在公會頻道發言時播放音效。"
L.CHATSOUNDS_OFFICER = "幹部"
L.CHATSOUNDS_OFFICER_DESC = "有人在幹部頻道發言時播放音效。"
L.CHATSOUNDS_PARTY = "隊伍"
L.CHATSOUNDS_PARTY_DESC = "有人在隊伍頻道發言時播放音效。"
L.CHATSOUNDS_RAID = "團隊"
L.CHATSOUNDS_RAID_DESC = "有人在團隊頻道發言時播放音效。團隊警告已經會播放遊戲本身的音效。"
L.CHATSOUNDS_WHISPER = "悄悄話"
L.CHATSOUNDS_WHISPER_DESC = "有人對你說悄悄話時播放音效，取代遊戲本身的悄悄話音效；開啟時遊戲的音效會被靜音。"
L.CHATSOUNDS_SOUND_DESC = "播放的音效。在音效後兩秒內出現的訊息不會再播放。"

-- ChatText
L.CHATTEXT_TITLE = "聊天文字"
L.CHATTEXT_DESC = "改變聊天行的內容：玩家等級、簡短頻道名稱、連結的提示資訊、任務連結、替你的名字上色，並擋住遊戲本身的雜訊。"

-- ChatLevels
L.CHATLEVELS_TITLE = "聊天等級"
L.CHATLEVELS_DESC = "在聊天中每位玩家的名字前顯示其等級，並像該等級的任務一樣著色。"
L.CHATLEVELS_LOOKUP = "查詢等級"
L.CHATLEVELS_LOOKUP_DESC = "在聊天中名字的右鍵選單裡加入「查詢等級」：它會送出/who，收到回覆後顯示等級。"
    .. "Shift+點擊名字也一樣。"
L.CHATLEVELS_TEST = "預覽聊天等級"
L.CHATLEVELS_TEST_BUTTON = "顯示"
L.CHATLEVELS_TEST_DESC = "在你的第一個聊天視窗中加入幾行虛構玩家的虛構交易頻道訊息，"
    .. "附上他們的等級和職業顏色。其他人看不到。"
L.CHATLEVELS_TEST_LINE = "[2. 交] %s：%s" -- after a short trade channel, the name link and the line
L.CHATLEVELS_TEST_1 = "血色修道院缺治療，滿了就出發"
L.CHATLEVELS_TEST_2 = "收魔紋布，價格好談"
L.CHATLEVELS_TEST_3 = "有人知道迪菲亞在哪裡嗎？"
L.CHATLEVELS_TEST_4 = "賣厚皮，20組，密我"

-- ShortChannelNames
L.SHORTCHANNELNAMES_TITLE = "簡短頻道名稱"
L.SHORTCHANNELNAMES_DESC = "將聊天頻道顯示為[1]、[綜]或[1. 綜]，而不是[1. 綜合]。"
L.SHORTCHANNELNAMES_STYLE = "風格"
L.SHORTCHANNELNAMES_STYLE_DESC = "頻道的顯示方式：編號、第一個字、縮寫（LookingForGroup縮寫為LFG）、"
    .. "不含區域的名稱，或編號加上其中一種。"
L.SHORTCHANNELNAMES_NUMBER = "編號：[1]"
L.SHORTCHANNELNAMES_LETTER = "首字：[綜]"
L.SHORTCHANNELNAMES_INITIALS = "縮寫：[LFG]"
L.SHORTCHANNELNAMES_NAME = "名稱：[綜合]"
L.SHORTCHANNELNAMES_BOTH = "編號和首字：[1. 綜]"
L.SHORTCHANNELNAMES_NUMBER_INITIALS = "編號和縮寫：[1. LFG]"
L.SHORTCHANNELNAMES_NUMBER_NAME = "編號和名稱：[1. 綜合]"
L.SHORTCHANNELNAMES_CHAT_TYPES = "公會、隊伍和團隊"
L.SHORTCHANNELNAMES_CHAT_TYPES_DESC = "也將[公會]、[幹部]、[隊伍]、[團隊]、[團隊警告]和[副本]縮短為"
    .. "[公]、[官]、[隊]、[團]、[警]和[副]，隊長、團長和副本隊長縮短為[隊長]、[團長]和[副長]，"
    .. "隊伍嚮導縮短為[嚮導]。"
L.SHORTCHANNELNAMES_GUILD = "公"
L.SHORTCHANNELNAMES_OFFICER = "官"
L.SHORTCHANNELNAMES_PARTY = "隊"
L.SHORTCHANNELNAMES_PARTY_LEADER = "隊長"
L.SHORTCHANNELNAMES_PARTY_GUIDE = "嚮導"
L.SHORTCHANNELNAMES_RAID = "團"
L.SHORTCHANNELNAMES_RAID_LEADER = "團長"
L.SHORTCHANNELNAMES_RAID_WARNING = "警"
L.SHORTCHANNELNAMES_INSTANCE = "副"
L.SHORTCHANNELNAMES_INSTANCE_LEADER = "副長"

-- QuestLinks
L.QUESTLINKS_TITLE = "任務連結"
L.QUESTLINKS_DESC = "將使用Questie的玩家在聊天中連結的任務（例如[[34] A Grim Task (304)]），"
    .. "變成可以點擊查看任務的任務連結，就像他們從任務日誌連結的一樣。"
L.QUESTLINKS_LEVELS = "任務等級"
L.QUESTLINKS_LEVELS_DESC = "在聊天中每個任務連結前顯示任務等級，例如精英任務的[60+]。只有你看得到。"

-- ChatHistory
L.CHATHISTORY_TITLE = "聊天記錄"
L.CHATHISTORY_DESC = "登出或重新載入時保留聊天視窗最近的訊息，並在登入時重新顯示。悄悄話不會保留。"
L.CHATHISTORY_LINES = "保留行數"
L.CHATHISTORY_LINES_DESC = "每個聊天視窗要保留幾行最近的訊息。"
L.CHATHISTORY_DIVIDER = "-- 先前的聊天 --"
L.CHATHISTORY_DIVIDER_OPTION = "先前聊天分隔線"
L.CHATHISTORY_DIVIDER_DESC = "在恢復的聊天和新的聊天之間顯示一條灰色分隔線。"

-- ChatArrowKeys
L.CHATARROWKEYS_TITLE = "聊天方向鍵"
L.CHATARROWKEYS_DESC = "在聊天中使用方向鍵而不必按住Alt：上下鍵能叫回你之前送出的內容，左右鍵可在文字中移動。"
    .. "聊天框開啟時，方向鍵不會移動你的角色。"

-- WebLinks
L.WEBLINKS_TITLE = "網址連結"
L.WEBLINKS_DESC = "把聊天中的網址變成連結，點一下即可複製網址。"
L.WEBLINKS_PROMPT = "按Ctrl+C複製這個網址。"

-- SocialButton
L.SOCIALBUTTON_TITLE = "社交按鈕"
L.SOCIALBUTTON_DESC = "將社交（快速加入）按鈕移到聊天視窗其他按鈕的旁邊。"
L.SOCIALBUTTON_MENU = "社交"

-- The column of chat buttons (Lib/Chat.lua), for every module with a button in it.
L.CHAT_BUTTON_FOLDED = "聊天視窗太矮，放不下它的按鈕，因此它在聊天選單中。"
L.CHAT_BUTTON_FOLDED_DESC = "按鈕放不進聊天視窗旁的對話泡泡按鈕上方，因此改列在該按鈕選單的最下方。"
    .. "將聊天視窗拉高即可讓它回來。"

-- ChatButtonsEveryTab (Chat Buttons)
L.CHATBUTTONS_TITLE = "聊天按鈕"
L.CHATBUTTONSEVERYTAB_TITLE = "每個分頁都顯示聊天按鈕"
L.CHATBUTTONSEVERYTAB_DESC = "無論目前是哪個聊天分頁，都讓聊天視窗旁的按鈕留在原處：遊戲內建的聊天選單和頻道按鈕，"
    .. "以及 Forever++ 加入的按鈕。遊戲只在第一個分頁顯示它們。"

-- ChatFilters
L.CHATFILTERS_TITLE = "聊天過濾"
L.CHATFILTERS_DESC = "把遊戲本身的各類聊天雜訊擋在聊天視窗之外。"
L.CHATFILTERS_SECTION_GAME = "遊戲訊息"
L.CHATFILTERS_LEARNED = "學會的法術"
L.CHATFILTERS_LEARNED_DESC = "隱藏你或你的寵物學會或遺忘法術、技能和新等級的訊息，例如拜訪訓練師之後。配方仍會顯示。"
L.CHATFILTERS_DUELS = "其他玩家的決鬥"
L.CHATFILTERS_DUELS_DESC = "隱藏附近決鬥的勝負訊息。你自己的決鬥仍會顯示。"
L.CHATFILTERS_CHANNELS = "頻道通知"
L.CHATFILTERS_CHANNELS_DESC = "隱藏加入、離開和更換頻道的訊息，例如在區域之間移動時的綜合和交易頻道。"
L.CHATFILTERS_DRUNK = "其他玩家喝酒"
L.CHATFILTERS_DRUNK_DESC = "隱藏附近有人微醺、喝醉或清醒過來的訊息。你自己的仍會顯示。"
L.CHATFILTERS_ONLINE = "好友上線和下線"
L.CHATFILTERS_ONLINE_DESC = "隱藏好友或公會成員上線或下線的訊息。"
L.CHATFILTERS_AWAY = "離開和忙碌"
L.CHATFILTERS_AWAY_DESC = "隱藏你進入或解除離開、忙碌狀態的訊息。"
L.CHATFILTERS_SECTION_ADDON = "本插件"
L.CHATFILTERS_ADDON = "Forever++ 訊息"
L.CHATFILTERS_ADDON_DESC = "一次隱藏 Forever++ 各模組自行發到聊天中的所有內容。/fpp 指令的回覆仍會顯示。"

-- ChatWindow
L.CHATWINDOW_TITLE = "聊天視窗"
L.CHATWINDOW_DESC = "調整聊天視窗本身：字型、邊框、分頁、旁邊的按鈕、輸入框、留在畫面上的文字，以及隱藏聊天的按鈕。"

-- ChatFont
L.CHATFONT_TITLE = "聊天字型"
L.CHATFONT_DESC = "以遊戲的另一種字型顯示聊天視窗，也可以讓所有視窗的文字使用同一大小。"
L.CHATFONT_FONT = "字型"
L.CHATFONT_FONT_DESC = "聊天視窗使用的字型。"
L.CHATFONT_INPUT = "聊天輸入"
L.CHATFONT_INPUT_DESC = "你在聊天框輸入的文字也使用這個字型。大小維持不變。"
L.CHATFONT_SIZE_SLIDER = "大小"
L.CHATFONT_SIZE = "文字大小"
L.CHATFONT_SIZE_DESC = "一次把所有聊天視窗的文字設為這個大小，包括密語視窗和新視窗。關閉後每個視窗維持現有大小。"

-- ChatBorder
L.CHATBORDER_TITLE = "聊天邊框"
L.CHATBORDER_DESC = "以遊戲本身的框架圖案為每個聊天視窗加上邊框，無論視窗背景如何設定。"
L.CHATBORDER_STYLE = "鑲邊"
L.CHATBORDER_STYLE_DESC = "聊天視窗周圍的邊框，使用遊戲本身的圖案。"
L.CHATBORDER_STYLE_THIN = "細" -- the tooltip border
L.CHATBORDER_STYLE_STONE = "石框" -- the dialog border
L.CHATBORDER_STYLE_GOLD = "金框" -- the gold dialog border
L.CHATBORDER_COLOR = "顏色"
L.CHATBORDER_COLOR_DESC = "邊框的顏色。「預設」會維持遊戲原本繪製的圖案。"
L.CHATBORDER_COLOR_DEFAULT = "預設"
L.CHATBORDER_COLOR_CLASS = "職業顏色"
L.CHATBORDER_COLOR_GOLD = "金色"
L.CHATBORDER_COLOR_GRAY = "灰色"
L.CHATBORDER_COLOR_BLACK = "黑色"
L.CHATBORDER_COLOR_BLUE = "藍色"
L.CHATBORDER_COLOR_GREEN = "綠色"
L.CHATBORDER_COLOR_RED = "紅色"
L.CHATBORDER_OPACITY = "透明度"
L.CHATBORDER_OPACITY_DESC = "邊框的不透明程度。數值越低，越能透過它看見遊戲畫面。"
L.CHATBORDER_FADE = "隨聊天淡化"
L.CHATBORDER_FADE_DESC = "像遊戲淡化視窗分頁一樣，滑鼠離開聊天視窗時淡化邊框，滑鼠回到聊天上時再顯示。"
L.CHATBORDER_SECTION_EDITBOX = "輸入框"
L.CHATBORDER_EDITBOX = "包含輸入框"
L.CHATBORDER_EDITBOX_DESC = "以相同的邊框繪製你輸入聊天的輸入框，與聊天視窗的邊框相連，取代遊戲原本的輸入框。"
L.CHATBORDER_EDITBOX_CHANNEL = "輸入時顯示頻道顏色"
L.CHATBORDER_EDITBOX_CHANNEL_DESC = "輸入時，依你正在輸入的頻道為輸入框邊框著色，例如公會為綠色、悄悄話為粉紅色，"
    .. "就像遊戲點亮它自己的輸入框一樣。"
L.CHATBORDER_FADE_OPACITY = "淡化透明度"
L.CHATBORDER_FADE_OPACITY_DESC = "滑鼠離開聊天時邊框的不透明程度。數值越低，越能透過它看見遊戲畫面。"

-- PersistentChat
L.PERSISTENTCHAT_TITLE = "聊天保持可見" -- Persistent Chat up to 1.4.0
L.PERSISTENTCHAT_DESC = "讓聊天文字在畫面上停留得比遊戲的兩分鐘更久，或一直保留。"
L.PERSISTENTCHAT_FOR = "保留時間"
L.PERSISTENTCHAT_FOR_DESC = "聊天文字淡出前停留多久。拉到最後一格「永遠」時永不淡出。"
L.PERSISTENTCHAT_ALWAYS = "永遠" -- Keep For's last step

-- HideCombatLogTab
L.HIDECOMBATLOGTAB_TITLE = "隱藏戰鬥記錄分頁"
L.HIDECOMBATLOGTAB_DESC = "當戰鬥記錄停駐在聊天視窗時，移除它的分頁。記錄本身仍會繼續運作。"

-- MovableCombatLogTab
L.MOVABLECOMBATLOGTAB_TITLE = "可移動戰鬥記錄分頁"
L.MOVABLECOMBATLOGTAB_DESC = "讓戰鬥記錄的分頁可以拖曳到聊天分頁中的任何位置，甚至是你建立的分頁之後，"
    .. "而不是固定在「綜合」之後。"

-- ChatTabResize (Chat Tabs)
L.CHATTABS_TITLE = "聊天分頁"
L.CHATTABS_RESIZE = "拖曳分頁調整大小"
L.CHATTABS_HIDE = "隱藏分頁"
L.CHATTABS_COMBATLOG = "戰鬥記錄分頁"
L.CHATTABS_COMBATLOG_DESC = "讓戰鬥記錄分頁可以拖曳到聊天分頁中的任何位置，或將其隱藏。"
    .. "記錄本身仍會繼續運作。"
L.CHATTABS_COMBATLOG_MODE = "分頁"
L.CHATTABS_COMBATLOG_MODE_DESC = "可移動：可以把分頁拖曳到聊天分頁中的任何位置，包括你建立的分頁之後。"
    .. "隱藏：戰鬥記錄停靠在聊天視窗時，將分頁從聊天視窗上移除。"
L.CHATTABS_COMBATLOG_MOVABLE = "可移動"
L.CHATTABS_COMBATLOG_HIDDEN = "隱藏"
L.CHATTABRESIZE_TITLE = "拖曳分頁調整聊天大小"
L.CHATTABRESIZE_DESC = "上下拖曳「綜合」聊天分頁，讓主聊天視窗變高或變矮。"
L.CHATTABRESIZE_NOTICE = "新的高度只維持到重新載入。"
L.CHATTABRESIZE_NOTICE_DESC = "編輯模式保存著聊天視窗的高度，在/reload或更換版面配置後會恢復它。要保留高度，"
    .. "請在編輯模式中設定。"
L.CHATTABRESIZE_SAVE = "儲存到編輯模式"
L.CHATTABRESIZE_SAVE_DESC = "放開分頁時，把新的高度儲存到你的編輯模式版面配置中，這樣它會像在編輯模式中設定的高度"
    .. "一樣保留下來。戰鬥中會在戰鬥結束後儲存。"
L.CHATTABRESIZE_PRESET = "高度無法儲存到遊戲內建的版面配置中。"
L.CHATTABRESIZE_PRESET_DESC = "你的編輯模式版面配置是遊戲內建的，無法更改，所以新的高度只維持到重新載入。在編輯模式中"
    .. "建立自己的版面配置，高度就會儲存在其中。"

-- HideChatButtons
L.HIDECHATBUTTONS_TITLE = "隱藏聊天按鈕"
L.HIDECHATBUTTONS_DESC = "隱藏聊天視窗旁的按鈕，直到滑鼠指向聊天，並隨著分頁淡入淡出。"

-- HideChatTabs
L.HIDECHATTABS_TITLE = "隱藏聊天分頁"
L.HIDECHATTABS_DESC = "隱藏聊天視窗的分頁，直到滑鼠指向聊天，並像遊戲淡化分頁一樣淡入淡出。"
    .. "有新訊息的分頁仍會閃爍，隱藏的分頁仍可點擊。"

-- ChatToggle
L.CHATTOGGLE_TITLE = "聊天開關"
L.CHATTOGGLE_DESC = "在聊天按鈕下方加入一個按鈕，用來隱藏聊天視窗、它們的分頁和旁邊的按鈕，並再次顯示它們。"
L.CHATTOGGLE_HIDE = "隱藏聊天"
L.CHATTOGGLE_SHOW = "顯示聊天"
L.CHATTOGGLE_BINDING = "隱藏或顯示聊天"

-- EditBoxOnTop (Chat Edit Box)
L.CHATEDITBOX_TITLE = "聊天輸入框"
L.EDITBOXONTOP_TITLE = "輸入框置頂"
L.EDITBOXONTOP_DESC = "將輸入聊天的輸入框放在聊天視窗分頁的上方，而不是視窗下方。"

-- UndimmedEditBox
L.UNDIMMEDEDITBOX_TITLE = "輸入框不變暗"
L.UNDIMMEDEDITBOX_DESC = "未輸入時，讓聊天輸入框保持完整顯示，而不是變暗。"
L.UNDIMMEDEDITBOX_NOT_IM = "需要將「聊天方式」設為「以即時通訊方式」。"
L.UNDIMMEDEDITBOX_NOT_IM_DESC = "使用其他聊天方式時，遊戲會在你輸入前隱藏輸入框，因此無需保持明亮。"

-- ChatLinkTooltips
L.CHATLINKTOOLTIPS_TITLE = "聊天連結提示"
L.CHATLINKTOOLTIPS_DESC = "滑鼠指向聊天中的物品、法術、任務或其他連結時，顯示它的提示資訊，無需點擊。"
L.CHATLINKTOOLTIPS_POSITION = "位置"
L.CHATLINKTOOLTIPS_POSITION_DESC = "提示資訊顯示的位置：滑鼠處，或遊戲顯示提示資訊的位置。"
L.CHATLINKTOOLTIPS_AT_CURSOR = "跟隨游標"

-- Mentions
L.MENTIONS_TITLE = "提及提醒"
L.MENTIONS_DESC = "其他玩家在頻道、說、大喊、公會、隊伍、團隊或副本聊天中寫到你的名字或你的關鍵字時，替它們上色並播放音效。"
L.MENTIONS_NAME = "你的名字"
L.MENTIONS_NAME_DESC = "也替你角色的名字上色，而不只是關鍵字。"
L.MENTIONS_WORDS = "關鍵字"
L.MENTIONS_WORDS_BUTTON = "設定關鍵字"
L.MENTIONS_WORDS_DESC = "除了你的名字之外要上色的字，例如「補師」或「LFM BRD」。只算完整的字詞，不分大小寫。"
L.MENTIONS_WORDS_PROMPT = "要在聊天中上色的關鍵字，用逗號分隔。留空則不設。"
L.MENTIONS_WORDS_SET = "提及提醒：在聊天中替%s上色。"
L.MENTIONS_WORDS_CLEARED = "提及提醒：現在沒有關鍵字。"
L.MENTIONS_COLOR = "顏色"
L.MENTIONS_COLOR_DESC = "你的名字和關鍵字在聊天行中的顏色。"
L.MENTIONS_COLOR_ORANGE = "橘色"
L.MENTIONS_COLOR_GOLD = "金色"
L.MENTIONS_COLOR_RED = "紅色"
L.MENTIONS_COLOR_GREEN = "綠色"
L.MENTIONS_COLOR_WHITE = "白色"
L.MENTIONS_SOUND_DESC = "有人提到你時播放的音效。在音效後兩秒內的提及不會再播放。"
L.MENTIONS_FLASH = "閃爍工作列"
L.MENTIONS_FLASH_DESC = "遊戲在背景時，有人提到你就讓工作列上的遊戲圖示閃爍。"
L.MENTIONS_SAMPLE = "%s，要一起去死亡礦坑嗎？攻略在 www.wowhead.com"

-- WhisperWindow
L.WHISPERWINDOW_TITLE = "悄悄話視窗"
L.WHISPERWINDOW_DESC = "將悄悄話放在專屬的視窗中，每個人一段對話，並附有回覆用的輸入框。對話會為每個角色儲存。"
L.WHISPERWINDOW_WINDOW_TITLE = "悄悄話"
L.WHISPERWINDOW_SECTION_WINDOW = "視窗"
L.WHISPERWINDOW_SECTION_OPACITY = "透明度"
L.WHISPERWINDOW_OPEN = "收到悄悄話時開啟"
L.WHISPERWINDOW_OPEN_DESC = "收到悄悄話，或你從聊天中送出悄悄話時，開啟視窗。戰鬥中會等到戰鬥結束。"
L.WHISPERWINDOW_HIDE = "在聊天中隱藏悄悄話"
L.WHISPERWINDOW_HIDE_DESC = "悄悄話視窗收到悄悄話後，不在聊天視窗中顯示悄悄話，以及暫離和忙碌的自動回覆。"
    .. "遊戲隱藏文字的悄悄話仍會顯示在聊天中。"
L.WHISPERWINDOW_BUTTON = "聊天按鈕"
L.WHISPERWINDOW_BUTTON_DESC = "在聊天視窗旁加入一個按鈕，可開啟悄悄話視窗並計算未讀的悄悄話。"
L.WHISPERWINDOW_BUTTON_HIDDEN = "聊天按鈕已隱藏，因此「聊天按鈕」無法顯示。"
L.WHISPERWINDOW_BUTTON_HIDDEN_DESC = "暴雪在聊天視窗旁的按鈕已被隱藏，很可能是其他聊天插件所為，"
    .. "而「聊天按鈕」和它們放在一起。請用/fpp whispers或下方的「顯示」開啟視窗。"
L.WHISPERWINDOW_ALPHA = "靜止時"
L.WHISPERWINDOW_ALPHA_DESC = "你站著不動、滑鼠指向視窗或在其中輸入時，視窗的不透明程度。數值越低，越能透過它看見遊戲畫面。"
L.WHISPERWINDOW_MOVING = "移動時"
L.WHISPERWINDOW_MOVING_DESC = "非戰鬥狀態下移動時，視窗的不透明程度。"
L.WHISPERWINDOW_COMBAT = "戰鬥中"
L.WHISPERWINDOW_COMBAT_DESC = "戰鬥中視窗的不透明程度。"
L.WHISPERWINDOW_SHOW = "悄悄話"
L.WHISPERWINDOW_SHOW_BUTTON = "顯示"
L.WHISPERWINDOW_SHOW_DESC = "開啟悄悄話視窗。"
L.WHISPERWINDOW_CLEAR = "清除"
L.WHISPERWINDOW_CLEAR_NAME = "已儲存的對話"
L.WHISPERWINDOW_CLEAR_DESC = "忘記此角色的所有對話。"
L.WHISPERWINDOW_CLEAR_CONFIRM = "要忘記此角色的所有對話嗎？"
L.WHISPERWINDOW_COMMAND = "開啟悄悄話視窗，可指定名字開啟與該玩家的對話"
L.WHISPERWINDOW_COMMAND_USAGE = "[name]"
L.WHISPERWINDOW_TOOLTIP = "悄悄話"
L.WHISPERWINDOW_TOOLTIP_DESC = "開啟你的對話。"
L.WHISPERWINDOW_SUMMARY = { "%d段對話" } -- how many
L.WHISPERWINDOW_SUMMARY_UNREAD = "%s，%d則未讀" -- "3 conversations", unread whispers
L.WHISPERWINDOW_PREVIEW_YOU = "你：%s" -- your last whisper, in the list
L.WHISPERWINDOW_REPLY_HINT = "對%s說悄悄話" -- name
L.WHISPERWINDOW_UNREAD = "%d則新訊息" -- unread whispers in a conversation
L.WHISPERWINDOW_NONE = "未選擇對話。"
L.WHISPERWINDOW_YOU = "你"
L.WHISPERWINDOW_LINE = "%s %s：%s" -- time, who, the whisper
L.WHISPERWINDOW_INFO_LINE = "%s %s" -- time, what happened
L.WHISPERWINDOW_FULL_NAME = "%s %s" -- first name, surname
L.WHISPERWINDOW_LEVEL = "等級%d"
L.WHISPERWINDOW_PLAYING = "正在玩%s" -- a Battle.net friend's character
L.WHISPERWINDOW_GUILD_NAME = "<%s>" -- their guild, as Blizzard's tooltips show it
L.WHISPERWINDOW_FRIEND = "好友"
L.WHISPERWINDOW_GUILD = "公會"
L.WHISPERWINDOW_OFFLINE = "離線"
L.WHISPERWINDOW_UNKNOWN = "好友、公會成員和附近的玩家會顯示等級和區域。"
L.WHISPERWINDOW_AFK = "暫離：%s" -- the away message
L.WHISPERWINDOW_DND = "忙碌：%s" -- the busy message
L.WHISPERWINDOW_INVITE = "邀請"
L.WHISPERWINDOW_MENU_COMBAT = "戰鬥後顯示更多" -- a gray line in the short menu a name gets in combat
L.WHISPERWINDOW_REMOVE = "移除對話"
L.WHISPERWINDOW_REMOVE_CONFIRM = "要忘記你與%s的對話嗎？" -- name
L.WHISPERWINDOW_NEW = "新悄悄話"
L.WHISPERWINDOW_NEW_PROMPT = "要對誰說悄悄話？"
L.WHISPERWINDOW_LOCKED = "這裡目前限制聊天。"
L.WHISPERWINDOW_TEST = "預覽對話"
L.WHISPERWINDOW_TEST_BUTTON = "發送"
L.WHISPERWINDOW_TEST_DESC = "在悄悄話視窗中加入一段虛構的對話，與一位夜精靈德魯伊來回幾則悄悄話，看看外觀如何。"
    .. "它不會開啟視窗，所以這些悄悄話在聊天按鈕上會算作未讀。回覆它不會送到任何地方。"
L.WHISPERWINDOW_TEST_NAME = "月語測試員"
L.WHISPERWINDOW_TEST_RACE = "夜精靈"
L.WHISPERWINDOW_TEST_CLASS = "德魯伊"
L.WHISPERWINDOW_SAMPLE_1 = "嗨，你們還缺補師嗎？"
L.WHISPERWINDOW_SAMPLE_2 = "缺！目前有一個坦克和兩個輸出。"
L.WHISPERWINDOW_SAMPLE_3 = "太好了，我19級，可以嗎？"
L.WHISPERWINDOW_SAMPLE_4 = "沒問題，馬上邀請你。"
L.WHISPERWINDOW_SAMPLE_5 = "謝謝！我這就過去。"
L.WHISPERWINDOW_SAMPLE_6 = "要一起解任務嗎？"
L.WHISPERWINDOW_SAMPLE_7 = "我在旅店，你準備好了就來。"
L.WHISPERWINDOW_SAMPLE_8 = "謝謝你的增益！"
L.WHISPERWINDOW_SAMPLE_9 = "不客氣，祝你好運！"
L.WHISPERWINDOW_BNET_OFFLINE = "這位Battle.net好友不在線上。"
