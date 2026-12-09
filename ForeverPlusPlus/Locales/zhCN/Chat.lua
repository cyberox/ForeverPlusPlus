local _, ns = ...
local L = ns.NewLocale("zhCN")
if not L then
    return
end

-- ChatTools (its parts are ChatCopy, below, ChatHistory, and ChatArrowKeys)
L.CHATTOOLS_TITLE = "聊天工具"
L.CHATTOOLS_DESC = "把聊天或其中的网址复制为文本，登录后保留最近的聊天内容，并且不用按住Alt就能在聊天输入框中使用方向键。"

-- ChatCopy
L.CHATCOPY_TITLE = "复制聊天"
L.CHATCOPY_DESC = "在聊天窗口旁加入一个按钮，把聊天内容打开为可以选择和复制的文本。"
L.CHATCOPY_TOOLTIP = "复制聊天"
L.CHATCOPY_TOOLTIP_DESC = "把聊天内容打开为可以选择和复制的文本。"
L.CHATCOPY_STAMPS = "点击时间戳"
L.CHATCOPY_STAMPS_DESC = "点击聊天行的时间戳即可复制该行。需要开启游戏的聊天时间戳。"
L.CHATCOPY_STAMPS_PROMPT = "按Ctrl+C复制这一行聊天。"
L.CHATCOPY_BUTTON_HIDDEN = "聊天按钮已被隐藏，因此它的按钮无法显示。"
L.CHATCOPY_BUTTON_HIDDEN_DESC = "聊天窗口旁暴雪的按钮已被隐藏，很可能是其他聊天插件所为，而“复制聊天”的按钮与它们在"
    .. "一起。“点击时间戳”仍然有效。"
L.CHATCOPY_HIDDEN = "（已被游戏隐藏）"
L.CHATCOPY_EMPTY = "（还没有聊天内容）"
L.CHATCOPY_SELECT_ALL = "全选" -- [game: MENU_EDIT_SELECT_ALL]
L.CHATCOPY_SELECT_HINT = "按Ctrl+C复制。"

-- ChatSounds
L.CHATSOUNDS_TITLE = "聊天声音"
L.CHATSOUNDS_DESC = "其他人在公会、官员、小队或团队聊天中发言，或对你说悄悄话时播放声音。"
L.CHATSOUNDS_GUILD = "公会"
L.CHATSOUNDS_GUILD_DESC = "有人在公会聊天中发言时播放声音。"
L.CHATSOUNDS_OFFICER = "官员"
L.CHATSOUNDS_OFFICER_DESC = "有人在官员聊天中发言时播放声音。"
L.CHATSOUNDS_PARTY = "小队"
L.CHATSOUNDS_PARTY_DESC = "有人在小队聊天中发言时播放声音。"
L.CHATSOUNDS_RAID = "团队"
L.CHATSOUNDS_RAID_DESC = "有人在团队聊天中发言时播放声音。团队通知已经会播放游戏自己的声音。"
L.CHATSOUNDS_WHISPER = "悄悄话"
L.CHATSOUNDS_WHISPER_DESC = "有人对你说悄悄话时播放声音，代替游戏自己的悄悄话声音；开启时游戏的声音会被静音。"
L.CHATSOUNDS_SOUND_DESC = "播放的声音。在一次声音后两秒内出现的消息不会播放声音。"

-- ChatText
L.CHATTEXT_TITLE = "聊天文字"
L.CHATTEXT_DESC = "改变聊天行的内容：玩家等级、简短频道名称、链接的提示信息、任务链接、为你的名字着色，并挡住游戏自身的杂讯。"

-- ChatLevels
L.CHATLEVELS_TITLE = "聊天等级"
L.CHATLEVELS_DESC = "在聊天中每个玩家的名字前显示其等级，按同等级任务的颜色着色。"
L.CHATLEVELS_LOOKUP = "查询等级"
L.CHATLEVELS_LOOKUP_DESC = "在聊天中名字的右键菜单里加入“查询等级”：它会发送/who，收到回复后显示等级。"
    .. "Shift+点击名字也一样。"
L.CHATLEVELS_TEST = "预览聊天等级"
L.CHATLEVELS_TEST_BUTTON = "显示"
L.CHATLEVELS_TEST_DESC = "在你的第一个聊天窗口中加入几行虚构玩家的虚构交易频道消息，带有他们的等级和职业颜色。"
    .. "其他人看不到。"
L.CHATLEVELS_TEST_LINE = "[2. 交易] %s：%s" -- after a short trade channel, the name link and the line
L.CHATLEVELS_TEST_1 = "血色修道院缺治疗，来了就走"
L.CHATLEVELS_TEST_2 = "收魔纹布，价格从优"
L.CHATLEVELS_TEST_3 = "有人知道迪菲亚在哪儿吗？"
L.CHATLEVELS_TEST_4 = "出售重皮，20组，密我"

-- ShortChannelNames
L.SHORTCHANNELNAMES_TITLE = "简短频道名称"
L.SHORTCHANNELNAMES_DESC = "把聊天频道显示为[1]、[综]或[1. 综]，而不是[1. 综合]。"
L.SHORTCHANNELNAMES_STYLE = "样式"
L.SHORTCHANNELNAMES_STYLE_DESC = "频道的显示方式：编号、第一个字、首字母缩写（例如LookingForGroup为LFG）、去掉区域的"
    .. "名称，或编号加上其中之一。"
L.SHORTCHANNELNAMES_NUMBER = "编号：[1]"
L.SHORTCHANNELNAMES_LETTER = "首字：[综]"
L.SHORTCHANNELNAMES_INITIALS = "缩写：[LFG]"
L.SHORTCHANNELNAMES_NAME = "名称：[综合]"
L.SHORTCHANNELNAMES_BOTH = "编号和首字：[1. 综]"
L.SHORTCHANNELNAMES_NUMBER_INITIALS = "编号和缩写：[1. LFG]"
L.SHORTCHANNELNAMES_NUMBER_NAME = "编号和名称：[1. 综合]"
L.SHORTCHANNELNAMES_CHAT_TYPES = "公会、小队和团队"
L.SHORTCHANNELNAMES_CHAT_TYPES_DESC = "也把[公会]、[官员]、[小队]、[团队]、[团队通知]和[副本]缩写为[公]、[官]、[队]、"
    .. "[团]、[通]和[副]，它们的领袖缩写为[队长]、[团长]和[副长]，小队向导缩写为[向导]。"
L.SHORTCHANNELNAMES_GUILD = "公"
L.SHORTCHANNELNAMES_OFFICER = "官"
L.SHORTCHANNELNAMES_PARTY = "队"
L.SHORTCHANNELNAMES_PARTY_LEADER = "队长"
L.SHORTCHANNELNAMES_PARTY_GUIDE = "向导"
L.SHORTCHANNELNAMES_RAID = "团"
L.SHORTCHANNELNAMES_RAID_LEADER = "团长"
L.SHORTCHANNELNAMES_RAID_WARNING = "通"
L.SHORTCHANNELNAMES_INSTANCE = "副"
L.SHORTCHANNELNAMES_INSTANCE_LEADER = "副长"

-- QuestLinks
L.QUESTLINKS_TITLE = "任务链接"
L.QUESTLINKS_DESC = "把使用Questie的玩家在聊天中链接的任务（例如[[34] 严峻的任务 (304)]）变成可点击查看的任务链接，"
    .. "就像他们是从任务日志中链接的一样。"
L.QUESTLINKS_LEVELS = "任务等级"
L.QUESTLINKS_LEVELS_DESC = "在聊天中每个任务链接前显示任务等级，例如精英任务的[60+]。只有你能看到。"

-- ChatHistory
L.CHATHISTORY_TITLE = "聊天记录"
L.CHATHISTORY_DESC = "登出或重新加载时保留聊天窗口最近的消息，登录时重新显示。悄悄话不会保留。"
L.CHATHISTORY_LINES = "保存行数"
L.CHATHISTORY_LINES_DESC = "每个聊天窗口保留多少行最近的消息。"
L.CHATHISTORY_DIVIDER = "-- 之前的聊天 --"
L.CHATHISTORY_DIVIDER_OPTION = "之前聊天分隔线"
L.CHATHISTORY_DIVIDER_DESC = "在恢复的聊天和新聊天之间显示一条灰色分隔线。"

-- ChatArrowKeys
L.CHATARROWKEYS_TITLE = "聊天方向键"
L.CHATARROWKEYS_DESC = "在聊天中使用方向键而无需按住Alt：上下键可调出你之前发送的内容，左右键可在文字间移动。"
    .. "聊天框打开时，方向键不会移动你的角色。"

-- WebLinks
L.WEBLINKS_TITLE = "网址链接"
L.WEBLINKS_DESC = "把聊天中的网址变成链接，点击即可复制网址。"
L.WEBLINKS_PROMPT = "按Ctrl+C复制这个网址。"

-- SocialButton
L.SOCIALBUTTON_TITLE = "社交按钮"
L.SOCIALBUTTON_DESC = "把社交（快速加入）按钮移到下方，与聊天窗口的其他按钮放在一起。"
L.SOCIALBUTTON_MENU = "社交"
-- The column of chat buttons (Lib/Chat.lua), for every module with a button in it.
L.CHAT_BUTTON_FOLDED = "聊天窗口太矮，放不下它的按钮，因此它被放进了聊天菜单。"
L.CHAT_BUTTON_FOLDED_DESC = "该按钮在聊天窗口旁的对话气泡按钮上方放不下，因此改为列在那个按钮菜单的底部。把聊天"
    .. "窗口调高即可恢复。"

-- ChatButtonsEveryTab (Chat Buttons)
L.CHATBUTTONS_TITLE = "聊天按钮"
L.CHATBUTTONSEVERYTAB_TITLE = "每个标签都显示聊天按钮"
L.CHATBUTTONSEVERYTAB_DESC = "无论当前是哪个聊天标签，都让聊天窗口旁的按钮留在原处：游戏自带的聊天菜单和频道按钮，"
    .. "以及 Forever++ 添加的按钮。游戏只在第一个标签显示它们。"

-- ChatFilters
L.CHATFILTERS_TITLE = "聊天过滤"
L.CHATFILTERS_DESC = "把游戏自身的各类聊天杂讯挡在聊天窗口之外。"
L.CHATFILTERS_SECTION_GAME = "游戏信息"
L.CHATFILTERS_LEARNED = "学会的法术"
L.CHATFILTERS_LEARNED_DESC = "隐藏你或你的宠物学会或遗忘法术、技能和新等级的信息，例如拜访训练师之后。配方仍会显示。"
L.CHATFILTERS_DUELS = "其他玩家的决斗"
L.CHATFILTERS_DUELS_DESC = "隐藏附近决斗的胜负信息。你自己的决斗仍会显示。"
L.CHATFILTERS_CHANNELS = "频道通知"
L.CHATFILTERS_CHANNELS_DESC = "隐藏加入、离开和更换频道的信息，例如在区域之间移动时的综合和交易频道。"
L.CHATFILTERS_DRUNK = "其他玩家喝酒"
L.CHATFILTERS_DRUNK_DESC = "隐藏附近有人微醺、喝醉或清醒过来的信息。你自己的仍会显示。"
L.CHATFILTERS_ONLINE = "好友上线和下线"
L.CHATFILTERS_ONLINE_DESC = "隐藏好友或公会成员上线或下线的信息。"
L.CHATFILTERS_AWAY = "离开和忙碌"
L.CHATFILTERS_AWAY_DESC = "隐藏你进入或解除离开、忙碌状态的信息。"
L.CHATFILTERS_SECTION_ADDON = "本插件"
L.CHATFILTERS_ADDON = "Forever++ 信息"
L.CHATFILTERS_ADDON_DESC = "一次隐藏 Forever++ 各模块自行发到聊天中的所有内容。/fpp 命令的回复仍会显示。"

-- ChatWindow
L.CHATWINDOW_TITLE = "聊天窗口"
L.CHATWINDOW_DESC = "调整聊天窗口本身：字体、边框、标签、旁边的按钮、输入框、留在屏幕上的文字，以及隐藏聊天的按钮。"

-- ChatFont
L.CHATFONT_TITLE = "聊天字体"
L.CHATFONT_DESC = "用游戏的另一种字体显示聊天窗口，也可以让所有窗口的文字使用同一字号。"
L.CHATFONT_FONT = "字体"
L.CHATFONT_FONT_DESC = "聊天窗口使用的字体。"
L.CHATFONT_INPUT = "聊天输入框"
L.CHATFONT_INPUT_DESC = "你在聊天框中输入的文字也使用该字体。字号保持不变。"
L.CHATFONT_SIZE_SLIDER = "大小"
L.CHATFONT_SIZE = "文字大小"
L.CHATFONT_SIZE_DESC = "一次把所有聊天窗口的文字设为这个字号，包括密语窗口和新窗口。关闭后每个窗口保持现有字号。"

-- ChatBorder
L.CHATBORDER_TITLE = "聊天边框"
L.CHATBORDER_DESC = "用游戏自己的框体美术为每个聊天窗口绘制边框，无论窗口的背景如何设置。"
L.CHATBORDER_STYLE = "边框"
L.CHATBORDER_STYLE_DESC = "聊天窗口周围的边框，使用游戏自己的美术。"
L.CHATBORDER_STYLE_THIN = "纤细" -- the tooltip border
L.CHATBORDER_STYLE_STONE = "石质" -- the dialog border
L.CHATBORDER_STYLE_GOLD = "金色" -- the gold dialog border
L.CHATBORDER_COLOR = "颜色"
L.CHATBORDER_COLOR_DESC = "边框的颜色。“默认”保持游戏绘制的原样。"
L.CHATBORDER_COLOR_DEFAULT = "默认"
L.CHATBORDER_COLOR_CLASS = "职业颜色"
L.CHATBORDER_COLOR_GOLD = "金色"
L.CHATBORDER_COLOR_GRAY = "灰色"
L.CHATBORDER_COLOR_BLACK = "黑色"
L.CHATBORDER_COLOR_BLUE = "蓝色"
L.CHATBORDER_COLOR_GREEN = "绿色"
L.CHATBORDER_COLOR_RED = "红色"
L.CHATBORDER_OPACITY = "不透明度"
L.CHATBORDER_OPACITY_DESC = "边框的不透明程度。数值越低，越能透过它看到游戏画面。"
L.CHATBORDER_FADE = "随聊天淡化"
L.CHATBORDER_FADE_DESC = "像游戏淡化窗口标签那样，鼠标离开聊天窗口时淡化边框，鼠标回到聊天上时恢复。"
L.CHATBORDER_SECTION_EDITBOX = "输入框"
L.CHATBORDER_EDITBOX = "包括输入框"
L.CHATBORDER_EDITBOX_DESC = "用同样的边框绘制你输入聊天的框，与聊天窗口的边框相连，代替游戏自己的输入框。"
L.CHATBORDER_EDITBOX_CHANNEL = "输入时显示聊天颜色"
L.CHATBORDER_EDITBOX_CHANNEL_DESC = "输入时，按你正在使用的聊天类型为输入框边框着色，例如公会为绿色、悄悄话为粉色，"
    .. "就像游戏点亮自己的输入框那样。"
L.CHATBORDER_FADE_OPACITY = "淡化后不透明度"
L.CHATBORDER_FADE_OPACITY_DESC = "鼠标离开聊天时边框的不透明程度。数值越低，越能透过它看到游戏画面。"

-- PersistentChat
L.PERSISTENTCHAT_TITLE = "聊天保持显示" -- Persistent Chat up to 1.4.0
L.PERSISTENTCHAT_DESC = "让聊天文字在屏幕上停留得比游戏的两分钟更久，或一直保留。"
L.PERSISTENTCHAT_FOR = "保留时间"
L.PERSISTENTCHAT_FOR_DESC = "聊天文字淡出前停留多久。拉到最后一档“始终”时永不淡出。"
L.PERSISTENTCHAT_ALWAYS = "始终" -- Keep For's last step

-- HideCombatLogTab
L.HIDECOMBATLOGTAB_TITLE = "隐藏战斗记录标签"
L.HIDECOMBATLOGTAB_DESC = "战斗记录停靠在聊天窗口中时，去掉它的标签。战斗记录本身仍然正常工作。"

-- MovableCombatLogTab
L.MOVABLECOMBATLOGTAB_TITLE = "可移动战斗记录标签"
L.MOVABLECOMBATLOGTAB_DESC = "让战斗记录的标签可以拖到聊天标签中的任意位置，甚至在你创建的标签之后，而不是固定在"
    .. "“综合”之后。"

-- ChatTabResize (Chat Tabs)
L.CHATTABS_TITLE = "聊天标签"
L.CHATTABS_RESIZE = "拖动标签调整大小"
L.CHATTABS_HIDE = "隐藏标签"
L.CHATTABS_COMBATLOG = "战斗记录标签"
L.CHATTABS_COMBATLOG_DESC = "让战斗记录标签可以拖到聊天标签中的任意位置，或将其隐藏。"
    .. "战斗记录本身仍然正常工作。"
L.CHATTABS_COMBATLOG_MODE = "标签"
L.CHATTABS_COMBATLOG_MODE_DESC = "可移动：可以把标签拖到聊天标签中的任意位置，包括你创建的标签之后。"
    .. "隐藏：战斗记录停靠在聊天窗口时，将标签从聊天窗口上移除。"
L.CHATTABS_COMBATLOG_MOVABLE = "可移动"
L.CHATTABS_COMBATLOG_HIDDEN = "隐藏"
L.CHATTABRESIZE_TITLE = "拖动标签调整聊天大小"
L.CHATTABRESIZE_DESC = "上下拖动“综合”聊天标签，让主聊天窗口变高或变矮。"
L.CHATTABRESIZE_NOTICE = "新的高度只保持到重新载入。"
L.CHATTABRESIZE_NOTICE_DESC = "编辑模式保存着聊天窗口的高度，在/reload或更换布局后会恢复它。要保留高度，"
    .. "请在编辑模式中设置。"
L.CHATTABRESIZE_SAVE = "保存到编辑模式"
L.CHATTABRESIZE_SAVE_DESC = "松开标签时，把新的高度保存到你的编辑模式布局中，这样它会像在编辑模式中设置的高度一样"
    .. "保留下来。战斗中会在战斗结束后保存。"
L.CHATTABRESIZE_PRESET = "高度无法保存到游戏自带的布局中。"
L.CHATTABRESIZE_PRESET_DESC = "你的编辑模式布局是游戏自带的，无法更改，所以新的高度只保持到重新载入。在编辑模式中"
    .. "创建自己的布局，高度就会保存在其中。"

-- HideChatButtons
L.HIDECHATBUTTONS_TITLE = "隐藏聊天按钮"
L.HIDECHATBUTTONS_DESC = "隐藏聊天窗口旁的按钮，直到鼠标指向聊天，并随其标签淡入淡出。"

-- HideChatTabs
L.HIDECHATTABS_TITLE = "隐藏聊天标签"
L.HIDECHATTABS_DESC = "隐藏聊天窗口的标签，直到鼠标指向聊天，并像游戏调暗它们那样淡入淡出。有新消息的标签仍会"
    .. "闪烁，隐藏的标签仍可点击。"

-- ChatToggle
L.CHATTOGGLE_TITLE = "聊天开关"
L.CHATTOGGLE_DESC = "在聊天按钮下方添加一个按钮，用来隐藏聊天窗口、它们的标签和旁边的按钮，并再次显示它们。"
L.CHATTOGGLE_HIDE = "隐藏聊天"
L.CHATTOGGLE_SHOW = "显示聊天"
L.CHATTOGGLE_BINDING = "隐藏或显示聊天"

-- EditBoxOnTop (Chat Edit Box)
L.CHATEDITBOX_TITLE = "聊天输入框"
L.EDITBOXONTOP_TITLE = "输入框置顶"
L.EDITBOXONTOP_DESC = "把你输入聊天的框放在聊天窗口的标签上方，而不是窗口下方。"

-- UndimmedEditBox
L.UNDIMMEDEDITBOX_TITLE = "输入框不变暗"
L.UNDIMMEDEDITBOX_DESC = "不输入时，让聊天输入框保持完全显示，而不是变暗。"
L.UNDIMMEDEDITBOX_NOT_IM = "需要将“聊天风格”设为“即时通讯风格”。"
L.UNDIMMEDEDITBOX_NOT_IM_DESC = "使用其他聊天风格时，游戏会在你输入前隐藏输入框，因此无需保持明亮。"

-- ChatLinkTooltips
L.CHATLINKTOOLTIPS_TITLE = "聊天链接提示"
L.CHATLINKTOOLTIPS_DESC = "鼠标指向聊天中的物品、法术、任务或其他链接时，显示它的提示信息，无需点击。"
L.CHATLINKTOOLTIPS_POSITION = "位置"
L.CHATLINKTOOLTIPS_POSITION_DESC = "提示信息显示的位置：鼠标处，或游戏显示提示信息的位置。"
L.CHATLINKTOOLTIPS_AT_CURSOR = "跟随鼠标"

-- Mentions
L.MENTIONS_TITLE = "提及提醒"
L.MENTIONS_DESC = "其他玩家在频道、说、喊、公会、小队、团队或副本聊天中写到你的名字或你的关键词时，为它们着色并播放声音。"
L.MENTIONS_NAME = "你的名字"
L.MENTIONS_NAME_DESC = "也为你角色的名字着色，而不只是关键词。"
L.MENTIONS_WORDS = "关键词"
L.MENTIONS_WORDS_BUTTON = "设置关键词"
L.MENTIONS_WORDS_DESC = "除你的名字外要着色的词，例如“治疗”或“LFM BRD”。只算完整的词，不区分大小写。"
L.MENTIONS_WORDS_PROMPT = "要在聊天中着色的关键词，用逗号分隔。留空则不设。"
L.MENTIONS_WORDS_SET = "提及提醒：在聊天中为%s着色。"
L.MENTIONS_WORDS_CLEARED = "提及提醒：现在没有关键词。"
L.MENTIONS_COLOR = "颜色"
L.MENTIONS_COLOR_DESC = "你的名字和关键词在聊天行中的颜色。"
L.MENTIONS_COLOR_ORANGE = "橙色"
L.MENTIONS_COLOR_GOLD = "金色"
L.MENTIONS_COLOR_RED = "红色"
L.MENTIONS_COLOR_GREEN = "绿色"
L.MENTIONS_COLOR_WHITE = "白色"
L.MENTIONS_SOUND_DESC = "有人提到你时播放的声音。在一次声音后两秒内的提及不会播放声音。"
L.MENTIONS_FLASH = "闪烁任务栏"
L.MENTIONS_FLASH_DESC = "游戏在后台时，有人提到你就让任务栏上的游戏图标闪烁。"
L.MENTIONS_SAMPLE = "%s，一起去死亡矿井吗？攻略在 www.wowhead.com"

-- WhisperWindow
L.WHISPERWINDOW_TITLE = "悄悄话窗口"
L.WHISPERWINDOW_DESC = "把悄悄话放在单独的窗口中，每人一个对话，并带有回复框。对话会为每个角色保存。"
L.WHISPERWINDOW_WINDOW_TITLE = "悄悄话"
L.WHISPERWINDOW_SECTION_WINDOW = "窗口"
L.WHISPERWINDOW_SECTION_OPACITY = "不透明度"
L.WHISPERWINDOW_OPEN = "收到悄悄话时打开"
L.WHISPERWINDOW_OPEN_DESC = "收到悄悄话，或你从聊天中发送悄悄话时打开窗口。战斗中会等到战斗结束。"
L.WHISPERWINDOW_HIDE = "在聊天中隐藏悄悄话"
L.WHISPERWINDOW_HIDE_DESC = "悄悄话窗口收到悄悄话后，不再在聊天窗口中显示它们以及离开和忙碌的自动回复。游戏隐藏了"
    .. "文字的悄悄话仍会在聊天中显示。"
L.WHISPERWINDOW_BUTTON = "聊天按钮"
L.WHISPERWINDOW_BUTTON_DESC = "在聊天窗口旁加入一个按钮，用来打开悄悄话窗口并显示未读悄悄话的数量。"
L.WHISPERWINDOW_BUTTON_HIDDEN = "聊天按钮已被隐藏，因此“聊天按钮”无法显示。"
L.WHISPERWINDOW_BUTTON_HIDDEN_DESC = "聊天窗口旁暴雪的按钮已被隐藏，很可能是其他聊天插件所为，而“聊天按钮”与它们在一起。"
    .. "可以用/fpp whispers或下面的“显示”打开窗口。"
L.WHISPERWINDOW_ALPHA = "静止时"
L.WHISPERWINDOW_ALPHA_DESC = "你静止不动、鼠标指向窗口或在其中输入时，窗口的不透明程度。数值越低，越能透过它看到游戏画面。"
L.WHISPERWINDOW_MOVING = "移动时"
L.WHISPERWINDOW_MOVING_DESC = "非战斗状态下你移动时窗口的不透明程度。"
L.WHISPERWINDOW_COMBAT = "战斗中"
L.WHISPERWINDOW_COMBAT_DESC = "战斗中窗口的不透明程度。"
L.WHISPERWINDOW_SHOW = "悄悄话"
L.WHISPERWINDOW_SHOW_BUTTON = "显示"
L.WHISPERWINDOW_SHOW_DESC = "打开悄悄话窗口。"
L.WHISPERWINDOW_CLEAR = "清除"
L.WHISPERWINDOW_CLEAR_NAME = "已保存的对话"
L.WHISPERWINDOW_CLEAR_DESC = "忘记此角色的所有对话。"
L.WHISPERWINDOW_CLEAR_CONFIRM = "忘记此角色的所有对话？"
L.WHISPERWINDOW_COMMAND = "打开悄悄话窗口，可指定名字打开与其的对话"
L.WHISPERWINDOW_COMMAND_USAGE = "[name]"
L.WHISPERWINDOW_TOOLTIP = "悄悄话"
L.WHISPERWINDOW_TOOLTIP_DESC = "打开你的对话。"
L.WHISPERWINDOW_SUMMARY = { "%d个对话" } -- how many
L.WHISPERWINDOW_SUMMARY_UNREAD = "%s，%d条未读" -- "3 conversations", unread whispers
L.WHISPERWINDOW_PREVIEW_YOU = "你：%s" -- your last whisper, in the list
L.WHISPERWINDOW_REPLY_HINT = "对%s说悄悄话" -- name
L.WHISPERWINDOW_UNREAD = "%d条新消息" -- unread whispers in a conversation
L.WHISPERWINDOW_NONE = "未选择对话。"
L.WHISPERWINDOW_YOU = "你"
L.WHISPERWINDOW_LINE = "%s %s：%s" -- time, who, the whisper
L.WHISPERWINDOW_INFO_LINE = "%s %s" -- time, what happened
L.WHISPERWINDOW_FULL_NAME = "%s %s" -- first name, surname
L.WHISPERWINDOW_LEVEL = "等级%d"
L.WHISPERWINDOW_PLAYING = "正在玩%s" -- a Battle.net friend's character
L.WHISPERWINDOW_GUILD_NAME = "<%s>" -- their guild, as Blizzard's tooltips show it
L.WHISPERWINDOW_FRIEND = "好友"
L.WHISPERWINDOW_GUILD = "公会"
L.WHISPERWINDOW_OFFLINE = "离线"
L.WHISPERWINDOW_UNKNOWN = "好友、公会成员和附近的玩家会显示等级和所在区域。"
L.WHISPERWINDOW_AFK = "离开：%s" -- the away message
L.WHISPERWINDOW_DND = "忙碌：%s" -- the busy message
L.WHISPERWINDOW_INVITE = "邀请"
L.WHISPERWINDOW_MENU_COMBAT = "战斗结束后显示更多" -- a gray line in the short menu a name gets in combat
L.WHISPERWINDOW_REMOVE = "移除对话"
L.WHISPERWINDOW_REMOVE_CONFIRM = "忘记你与%s的对话？" -- name
L.WHISPERWINDOW_NEW = "新悄悄话"
L.WHISPERWINDOW_NEW_PROMPT = "对谁说悄悄话？"
L.WHISPERWINDOW_LOCKED = "此处目前限制聊天。"
L.WHISPERWINDOW_TEST = "预览对话"
L.WHISPERWINDOW_TEST_BUTTON = "发送"
L.WHISPERWINDOW_TEST_DESC = "在悄悄话窗口中加入一段虚构的对话，与一位暗夜精灵德鲁伊来回几句悄悄话，用来查看外观。它不会"
    .. "打开窗口，因此这些悄悄话在聊天按钮上算作未读。对它的回复不会发给任何人。"
L.WHISPERWINDOW_TEST_NAME = "测试·月语"
L.WHISPERWINDOW_TEST_RACE = "暗夜精灵"
L.WHISPERWINDOW_TEST_CLASS = "德鲁伊"
L.WHISPERWINDOW_SAMPLE_1 = "嗨，你们还缺治疗吗？"
L.WHISPERWINDOW_SAMPLE_2 = "缺！目前有一个坦克和两个输出。"
L.WHISPERWINDOW_SAMPLE_3 = "太好了，我19级，可以吗？"
L.WHISPERWINDOW_SAMPLE_4 = "没问题，马上邀请你。"
L.WHISPERWINDOW_SAMPLE_5 = "谢谢！我这就过去。"
L.WHISPERWINDOW_SAMPLE_6 = "要一起做任务吗？"
L.WHISPERWINDOW_SAMPLE_7 = "我在旅店，你准备好了就来。"
L.WHISPERWINDOW_SAMPLE_8 = "谢谢你的增益！"
L.WHISPERWINDOW_SAMPLE_9 = "不客气，祝你好运！"
L.WHISPERWINDOW_BNET_OFFLINE = "这位战网好友不在线。"
