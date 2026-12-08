local _, ns = ...
local L = ns.NewLocale("zhTW")
if not L then
    return
end

-- Lib/Text.lua: lengths of time, for slider labels and price lines
L.TEXT_SECONDS = { "%d秒" }
L.TEXT_MINUTES = { "%d分鐘" }
L.TEXT_HOURS = { "%d小時" }
L.TEXT_AGO_NOW = "剛剛"
L.TEXT_AGO_MINUTES = "%d分鐘前" -- minutes
L.TEXT_AGO_HOURS = "%d小時前" -- hours
L.TEXT_AGO_DAYS = "%d天前" -- days
L.TEXT_AGO_TODAY = "今天"
L.TEXT_YARDS = "%s碼" -- a distance; the game's own words are used when it has them
L.SLIDER_YARDS = "%d碼" -- a slider's value in yards, worded like TEXT_YARDS

-- Lib/ItemStats.lua: an Equip: bonus written as a plain stat, an amount and the stat's name
L.ITEMSTATS_SHORT = "+%s %s"
L.ITEMSTATS_SHORT_PERCENT = "+%s%% %s"
L.ITEMSTATS_SHORT_AND = "%s和%s" -- two short stats of one line

-- Lib/Fonts.lua: the game's fonts, in every font dropdown
L.FONT_FRIZQT = "Friz Quadrata"
L.FONT_ARIALN = "Arial Narrow"
L.FONT_SKURRI = "Skurri"
L.FONT_MORPHEUS = "Morpheus"

L.FONT_OUTLINE = "外框"
L.FONT_OUTLINE_DESC = "文字周圍的外框，讓文字在明亮的背景上也能看清楚。"
L.FONT_OUTLINE_DEFAULT = "預設"
L.FONT_OUTLINE_NONE = "無"
L.FONT_OUTLINE_THIN = "細"
L.FONT_OUTLINE_THICK = "粗"
L.FONT_OUTLINE_THICK_SLUG = "開啟平滑文字時，「粗」會以「細」繪製：遊戲的平滑文字只有細的外框。"
L.FONT_SMOOTH = "平滑文字"
L.FONT_SMOOTH_DESC = "以遊戲的Slug文字渲染器繪製文字，與暴雪名條相同：邊緣更平滑，搭配外框時尤其明顯。"
L.FONT_SMOOTH_ON = "開啟"
L.FONT_SMOOTH_OFF = "關閉"
L.FONT_GLOBAL = "全域"
L.FONT_FACE_DEFAULT = "預設"

-- Lib/Frames.lua: our windows' titles
L.FRAMES_WINDOW_TITLE = "%s %s" -- the addon's name (in gray), the window's title
-- Lib/Frames.lua: a box's look (Flight Timer's bar, Smart Buff's Reminder Button, and more)
L.FRAMES_BORDER = "邊框"
L.FRAMES_BORDER_ANY_DESC = "在周圍繪製細邊框，樣式由「邊框樣式」決定。"
L.FRAMES_BORDER_STYLE = "邊框樣式"
L.FRAMES_BORDER_STYLE_DESC = "玩家框架：玩家框架的條與施法條周圍的細青銅邊，黑色背景。滑鼠提示：遊戲滑鼠提示的細邊框，深藍色背景。"
L.FRAMES_BORDER_STYLE_HUD = "玩家框架"
L.FRAMES_BORDER_STYLE_TOOLTIP = "滑鼠提示"
L.FRAMES_BORDER_SIZE = "邊框粗細"
L.FRAMES_BORDER_SIZE_DESC = "邊框有多粗。較粗的邊框向外延伸，裡面的內容不會被擠壓。"
L.FRAMES_BACKGROUND = "背景不透明度"
L.FRAMES_BACKGROUND_DESC = "背景有多不透明。數值越低，越能透過它看見遊戲畫面。"

-- Lib/IconStyle.lua: how a module's own icon button looks (Smart Buff's Reminder Button, Quest
-- Item Button, Fishing Key's button)
L.ICONSTYLE_STYLE = "圖示樣式"
L.ICONSTYLE_STYLE_DESC = "快捷列按鈕：圓角圖示，套上你主快捷列上按鈕的邊框。裁切：方形，去掉圖示圖案自帶的細邊框。"
    .. "原樣：照遊戲繪製的樣子顯示圖示。"
L.ICONSTYLE_ACTION = "快捷列按鈕"
L.ICONSTYLE_CROPPED = "裁切"
L.ICONSTYLE_PLAIN = "原樣"
L.ICONSTYLE_GLOW = "發光"
L.ICONSTYLE_GLOW_DESC = "按鈕顯示時為它加上光效。邊緣：快捷列按鈕亮起的金色邊緣。法術警示：快捷列按鈕的法術剛變為"
    .. "可用時環繞它的動態光效。"
L.ICONSTYLE_GLOW_NONE = "無"
L.ICONSTYLE_GLOW_EDGE = "邊緣"
L.ICONSTYLE_GLOW_ALERT = "法術警示"

-- Lib/Keys.lua: modifier keys, in every key dropdown
L.KEY_SHIFT = "Shift"
L.KEY_CTRL = "Ctrl"
L.KEY_ALT = "Alt"
L.KEY_NONE = "無"
-- Added to a key dropdown's description with the controller interface on; each %s is a trigger
-- as the player's controller shows it
L.KEY_PAD_NOTE = "開啟控制器介面時，改為按住%s或%s。"
L.SKIP_KEY = "略過按鍵" -- the option of every module that a held key skips
-- A key binding in short, as a label in the corner of an action button: the modifiers, then the
-- key, run together ("SC" for Shift-C, "CM4" for Ctrl and mouse button 4). Keep each to a few
-- letters: the button is about four characters wide.
L.KEY_SHORT_SHIFT = "S"
L.KEY_SHORT_CTRL = "C"
L.KEY_SHORT_ALT = "A"
L.KEY_SHORT_META = "M" -- the Command key, on a Mac
L.KEY_SHORT_MOUSE = "M%s" -- a mouse button, by its number: M4, M5
L.KEY_SHORT_MOUSE_MIDDLE = "M3" -- the middle mouse button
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
-- click as separate words with no hyphen or plus ("Ctrl click"), no full stop. One click to a line.
L.MAPPINS_HINT_WAYPOINT = "<按住Ctrl鍵點擊以設定地圖標記>"
-- The options of icons on the world map: their size, opacity, and whether continent maps show
-- them, the same in every module that has them.
L.MAPPINS_SIZE = "圖示大小"
L.MAPPINS_SIZE_DESC = "圖示相對於正常大小的比例。"
L.MAPPINS_OPACITY = "透明度"
L.MAPPINS_OPACITY_DESC = "圖示的不透明程度。數值越低，越能看見底下的地圖。"
L.MAPPINS_CONTINENTS = "顯示於大陸地圖"
L.MAPPINS_CONTINENTS_DESC = "除了區域地圖，也在大陸地圖和世界地圖上顯示。"
L.MAPPINS_MINIMAP = "顯示於小地圖"
L.TOOLTIP_ALIGN = "對齊"
L.TOOLTIP_ALIGN_RIGHT = "右側邊緣"
L.TOOLTIP_ALIGN_INLINE = "標籤之後"
-- Lib/Sounds.lua: the alert sounds, in every Sound dropdown
L.SOUND_NAME = "音效"
L.SOUND_PICK_PLAYS = "選擇音效時會播放一次。"
L.SOUND_OFF = "關閉"
L.SOUND_BUZZ = "錯誤提示音"
L.SOUND_DENIED = "拒絕"
L.SOUND_HORN = "戰爭號角"
L.SOUND_BOSS = "首領警告"
L.SOUND_GM = "GM提醒"
L.SOUND_ALARM = "鬧鐘"
L.SOUND_WHISPER = "悄悄話"

-- Core: /fpp and chat
L.ON = "開啟"
L.OFF = "關閉"
L.MODULE_STATE = "%s：%s。" -- module name, on/off
L.MODULE_ALWAYS_ON = "%s是工具，永遠開啟。" -- module title, such as Self Test
L.NO_MODULE = "沒有名為%s的模組"
L.COMMAND_NEEDS_MODULE = "/fpp %s需要「%s」，但它在設定中是關閉的。" -- command, title
L.SLASH_MODULES = "模組（/fpp toggle <name>、/fpp list）："
L.SLASH_OPEN = "開啟設定"
L.SLASH_LIST = "列出所有模組及其開關狀態"
L.SLASH_TOGGLE = "開啟或關閉一個模組，或其中一個核取方塊"
L.SLASH_RESET = "將所有設定恢復為預設值（會重新載入）"
L.RESET_CONFIRM = "要將Forever++的所有設定恢復為預設值，並清除它儲存的所有資料，"
    .. "例如拍賣價格和飛行時間嗎？這會重新載入介面。"
L.SLASH_OPTIONS = "列出它的選項和目前的值"
L.SLASH_SET = "變更一個選項（on/off、選項值或數字）"
L.SLASH_TAKEN = "%s已被其他插件使用，因此Forever++將它留給該插件。"

-- Core: /fpp options and /fpp set. The values typed (on, off, choice keys) stay as they are.
L.OPTIONS_HEADER = "%s：%s。選項（/fpp set %s <option> <value>）：" -- module, on/off, module
L.OPTIONS_NONE = "無"
L.OPTIONS_DEBUG = "，偵錯"
L.SET_USAGE = "用法：/fpp set <module> <option> [value]"
L.MODULE_STATE_ALLOWED = "%s：%s（on、off）。" -- module name, on/off
L.NO_OPTION = "%s沒有名為%s的選項。輸入/fpp options %s可列出所有選項。" -- module, option, module
L.OPTION_STATE = "%s %s：%s。" -- module, option, value
L.OPTION_STATE_ALLOWED = "%s %s：|cffffd100%s|r（%s）。" -- module, option, value, allowed values
L.CHAT_MESSAGES = "聊天訊息" -- a module's dropdown for what it says in chat by itself
L.CHAT_MESSAGES_GLOBAL = "全域" -- Chat Messages' choice: whatever the Text Style module's Chat Messages Style sets
L.CHAT_MESSAGES_OFF = "關閉" -- Chat Messages' choice that says nothing
L.CHAT_MESSAGES_ADDON = "Forever++ 樣式" -- Chat Messages' choice: the line with the addon's name in front
L.CHAT_MESSAGES_GAME = "遊戲樣式" -- Chat Messages' choice: the line as the game's own system messages, yellow

-- Lib/Profiles.lua: profiles, and /fpp profiles
L.PROFILES_DEFAULT = "預設" -- the profile everyone starts with, which is always there
L.PROFILES_NAME_EMPTY = "設定檔需要一個名稱。"
L.PROFILES_NAME_TAKEN = "已經有名為%s的設定檔。" -- name
L.PROFILES_DEFAULT_ALWAYS = "「預設」設定檔永遠存在，無法重新命名或刪除。"
L.SLASH_PROFILE = "列出所有設定檔，或將此角色切換至其中一個"
L.PROFILES_HEADER = "設定檔（/fpp profiles <name>可切換）："
L.PROFILES_CHARACTERS = { "%d個角色" } -- how many use a profile
L.PROFILES_SWITCHED = "現在使用%s設定檔。" -- profile name
L.PROFILES_AFTER_COMBAT = "戰鬥結束後將切換至%s設定檔。" -- profile name
L.PROFILES_NO_SUCH = "沒有名為%s的設定檔。輸入/fpp profiles可列出所有設定檔。" -- what was typed

-- Settings
-- The Modules page's groups of modules.
L.CATEGORY_CHARACTER = "角色"
L.CATEGORY_CHAT = "聊天"
L.CATEGORY_INTERFACE = "介面"
L.CATEGORY_ITEMS = "物品"
L.CATEGORY_MAP = "地圖"
L.CATEGORY_QUESTS = "任務"
L.CATEGORY_SYSTEM = "系統"
L.CATEGORY_UNITS = "單位"
L.CATEGORY_OTHER = "其他"
L.CATEGORY_DEVELOPER = "開發者"
L.GROUP_BLURB_INTERFACE = "快捷列、視窗和畫面上的內容"
L.GROUP_BLURB_UNITS = "單位框架、名條和單位提示資訊"
L.GROUP_BLURB_ITEMS = "背包、戰利品、商人和拍賣場"
L.GROUP_BLURB_MAP = "世界地圖、小地圖和移動"
L.GROUP_BLURB_QUESTS = "任務追蹤器、任務日誌和任務給予者"
L.GROUP_BLURB_CHAT = "聊天視窗、訊息和邀請"
L.GROUP_BLURB_CHARACTER = "你的裝備、法術和專業技能"
L.GROUP_BLURB_SYSTEM = "Forever++ 本身和遊戲客戶端"
L.GROUP_BLURB_DEVELOPER = "找出問題的工具"
L.DEBUG = "偵錯"
L.SETTINGS_AFTER_COMBAT = "設定將在戰鬥結束後開啟。"
L.ABOUT = "關於" -- the page with the version, links, credits, and commands
-- What a greyed-out option needs (`needs`), in red in its tooltip: an addon's or module's name
L.SETTINGS_NEEDS_ADDON = "需要%s插件。"
L.SETTINGS_NEEDS_MODULE = "需要開啟「%s」模組。"
L.SETTINGS_NEEDS_CLIENT = "這個版本的遊戲缺少它所需的功能。"
L.SETTINGS_NEEDS_LANGUAGE = "不適用於你的遊戲語言：只有遊戲自己的字型包含它的全部文字。"
L.SETTINGS_NEEDS_CLASS = "你的職業沒有這一項。"
-- A notice on a module whose Blizzard frame the controller interface hides (ns.Gamepad.HidesNotice).
L.SETTINGS_CONTROLLER_HIDDEN = "在控制器介面下無作用。"
L.SETTINGS_CONTROLLER_HIDDEN_DESC = "控制器介面會隱藏這個模組所變更的內容，並以自己的介面取代，"
    .. "因此控制器介面開啟時，這個模組沒有作用。"
-- And on one that needs a mouse, a held key, or a window its cursor can't reach (LimitedNotice).
L.SETTINGS_CONTROLLER_LIMITED = "在控制器介面下功能受限。"
L.SETTINGS_CONTROLLER_LIMITED_DESC = "這個模組的部分或全部功能需要滑鼠點擊、拖曳、按住按鍵，"
    .. "或是控制器游標無法觸及的視窗，因此控制器介面開啟時無作用。"
-- An option XP Bar Text and Reputation Bar Text share (Lib/StatusBars.lua)
L.STATUSBARS_SOLID = "完整進度條"
L.STATUSBARS_SOLID_DESC = "移除進度條上的分隔線，讓它成為一條完整的進度條。"
-- The tooltip of the padlock in a locked module's checkbox's place
L.SETTINGS_LOCKED = "已關閉並鎖定：遊戲使這個模組的功能失效。詳情請見它的設定。"
L.SETTINGS_OPTIONS = "選項" -- the header over its options
L.SETTINGS_NO_OPTIONS = "這個模組沒有選項。"
L.SETTINGS_CONFLICT_GO = "前往%s" -- an option's name
L.PREVIEW_TITLE = "預覽" -- the header over it
L.PREVIEW_DESC = "一個內容虛構的範例，依你目前的設定繪製。你自己的介面保持不變。"
L.PREVIEW_COMPARE = "按住比較" -- a button
L.PREVIEW_COMPARE_DESC = "按住可查看沒有 Forever++ 時的範例。"
L.PREVIEW_EXAMPLE = "聊天中的範例：" -- over a line with made-up numbers: what a module that acts by itself says in chat
L.PREVIEW_RANGE = "超出範圍" -- a checkbox: the sample target is too far away
L.PREVIEW_MANA = "法力不足" -- a checkbox: the sample spell costs more mana than you have
L.PREVIEW_COOLDOWN = "冷卻中" -- a checkbox: the sample spells are on cooldown
L.PREVIEW_MACRO = "增益"
L.PREVIEW_LIVE_DESC = "一個真實的滑鼠提示，依你目前的設定繪製。"
L.PREVIEW_TARGET = "你的目標" -- a checkbox: the tooltip is your target's while you have one, else your own
L.PREVIEW_MOUSEOVER = "滑鼠指向" -- a checkbox: the mouse is over one of the sample nameplates
L.PREVIEW_OTHER_TAB = "目前是其他分頁" -- a checkbox: the sample chat window is shown with a tab other than General selected
L.PREVIEW_PLATE_QUEST = "任務怪"
L.PREVIEW_PLATE_ENEMY = "敵人"
L.PREVIEW_PLATE_CASTER = "施法者"
L.PREVIEW_PLATE_ELITE = "精英"
L.PREVIEW_PLATE_RARE = "稀有"
L.PREVIEW_PLATE_BOSS = "首領"
L.PREVIEW_PLATE_PLAYER = "玩家"
L.PREVIEW_PLATE_HURT = "受傷的玩家"
L.PREVIEW_PLATE_NPC = "友方NPC"
L.PREVIEW_COMBAT = "戰鬥中" -- a checkbox: the sample is shown as it looks while you're in combat
L.PREVIEW_FULL = "生命力和法力全滿" -- a checkbox: the sample player has lost no health or mana
L.PREVIEW_DUNGEON = "在地城中" -- a checkbox: the sample is shown as it looks inside a dungeon
L.PREVIEW_AFTER_WHILE = "一段時間後" -- a checkbox: the sample chat is shown once nothing new has been said for a while, when its lines fade out
L.PREVIEW_SHIFT_HELD = "按住Shift" -- a checkbox: the sample world map is shown as with the Shift key held down (its icons' tooltips show more)
L.PREVIEW_DETAIL_HELD = "按住詳細資訊鍵" -- a checkbox: the sample world map is shown as with Zone Info's Detail Key held down (L.ZONEINFO_DETAIL_KEY)
L.PREVIEW_STANCE_BAR = "形態列" -- a box on a sketch of the screen: where Blizzard's stance bar (stances, forms, auras) sits
L.PREVIEW_QUEST_1 = "狼群逼近"
L.PREVIEW_QUEST_1_A = "消滅野狼：%d/%d"
L.PREVIEW_QUEST_1_B = "狼皮：%d/%d"
L.PREVIEW_QUEST_2 = "遺失的貨物"
L.PREVIEW_QUEST_2_A = "找回貨箱：%d/%d"
L.PREVIEW_QUEST_3 = "送一封信"
L.PREVIEW_QUEST_4 = "清理礦坑"
L.PREVIEW_QUEST_4_A = "消滅狗頭人：%d/%d"
L.PREVIEW_QUEST_5 = "再給旅店送些麵包"
L.PREVIEW_QUEST_6 = "醫者的草藥"
L.PREVIEW_QUEST_7 = "地下的麻煩"
L.PREVIEW_QUEST_8 = "遺失的戒指"
-- A mark on an item or action button icon (Lib/ItemButtons.lua): its corner, size, and padding,
-- the same in every module that has one.
L.POSITION_TOPLEFT = "左上"
L.POSITION_TOPRIGHT = "右上"
L.POSITION_BOTTOMLEFT = "左下"
L.POSITION_BOTTOMRIGHT = "右下"
L.POSITION_TOP = "上方"
L.POSITION_BOTTOM = "下方"
L.POSITION_LEFT = "左側"
L.POSITION_RIGHT = "右側"
L.POSITION_CENTER = "中央"
L.POSITION_BEFORE_NAME = "名稱前"
L.POSITION_AFTER_NAME = "名稱後"
L.POSITION_DEFAULT = "預設位置"
L.POSITION_RESET = "重置"
L.NOTICE_OUT_OF_COMBAT = "只在非戰鬥中有作用。"
L.NOTICE_WAITS_COMBAT = "等到戰鬥結束。"
L.ICONMARK_CORNER = "角落"
L.ICONMARK_PIXELS = "%d像素" -- a size or padding slider's value
L.ICONMARK_SIZE_DESC = "標示在全尺寸圖示上的大小。較小的圖示上（例如拍賣場的）會更小。"
L.ICONMARK_PADDING = "內邊距"
L.ICONMARK_PADDING_DESC = "標示與所在角落的距離：設為2時，左上角的標示會向右移2像素、向下移2像素。"
-- Under a mark's Corner option while Upgrade Arrows has an arrow in the same corner
L.ICONMARK_CONFLICT_ARROW = "「升級箭頭」也會在這個角落顯示箭頭，兩者會重疊。請為其中一個選擇其他角落。"
L.ICONMARK_CONFLICT_DOWN = "「升級箭頭」也會在這個角落顯示降級箭頭，兩者會重疊。請為其中一個選擇其他角落。"
L.ICONMARK_SECTION_SHOW = "顯示位置" -- the header over the places a module marks items in
L.ICONMARK_SECTION_MARK = "標示"
L.ICONMARK_PLACE_BAGS = "背包"
L.ICONMARK_PLACE_MERCHANT = "商人"
L.ICONMARK_PLACE_AUCTION = "拍賣場"
L.ICONMARK_PLACE_LOOT = "拾取"
L.ICONMARK_PLACE_QUESTS = "任務獎勵"
L.ICONMARK_PLACE_JOURNAL = "DungeonJournal" -- the addon's name
L.ICONMARK_PLACE_JOURNAL_DESC = "在DungeonJournal插件的掉落列表中。"
L.ICONMARK_PLACE_POLESTAR = "Polestar" -- the addon's name
L.ICONMARK_PLACE_POLESTAR_DESC = "在Polestar插件視窗的物品上：指南的獎勵、地城的任務獎勵和首領掉落，以及查詢所顯示的物品。"
L.SETTINGS_TURN_ON = "開啟" -- the button on a "Blizzard's ... is off" row
L.SETTINGS_RESET = "重置為預設" -- the arrow at the end of an option's row while it's changed
L.SETTINGS_RESET_TO = "預設值：%s" -- what the option goes back to
L.SETTINGS_RESET_PAIR = "%s，%s" -- a checkbox's default, then its slider's, in one row
L.SETTINGS_CHECKED = "已勾選" -- a checkbox's default
L.SETTINGS_UNCHECKED = "未勾選"
L.COLOR_CUSTOM_PICK = "自訂..." -- a color dropdown's last entry, which opens the color picker
L.COLOR_CUSTOM = "自訂" -- that entry, and the dropdown, once the player picked a color of their own
L.SETTINGS_NO_MATCH = "沒有符合「%s」的內容。" -- the search text
L.SETTINGS_MORE_RESULTS = "還有%d項" -- under a search's results: how many more it found than it lists
-- The Settings page: a tab per group, a module's head, and its parts
L.SETTINGS_GROUP_COUNT = "已開啟的模組：%d/%d" -- in a group tab's tooltip
L.SETTINGS_PARTS_ON = "已開啟%d/%d" -- beside a module's title: how many of its parts are on
L.SETTINGS_OPTION_COUNT = { "%d個選項" } -- at the end of a part's row
L.SETTINGS_MATCH_COUNT = { "%d項相符" } -- on a module's bar in a search's results: how many of its parts and options were found
L.SETTINGS_OPEN_PAGE = "開啟頁面" -- a button: opens the module's own page (CPU Profiler's, Debug's)
L.SETTINGS_OPEN = "開啟" -- a button beside the name of a part's own page
L.SETTINGS_EXAMPLES = "範例" -- a checkbox in a module's head: shows or hides every module's previews and chat examples
L.SETTINGS_EXAMPLES_DESC = "在每個模組的頁面上顯示它所改變內容的預覽，以及它在聊天中發送的內容。"
L.SETTINGS_TOOLS = "工具"
L.SETTINGS_TOOLS_BLURB = "各模組自己的頁面，集中在一處" -- the tab's tooltip
L.SETTINGS_TOOL_NEEDS = "開啟「%s」後才能開啟此頁面。" -- a module's name, or "Module > Part"
-- The two places the Settings page is drawn: a window of our own, and the game's options.
L.SETTINGS_MODULE_DEFAULTS_ASK = "要將這個模組的選項重置為預設值嗎？\n\n%s" -- the module's name
-- The states the Settings page's search can be narrowed to
L.SETTINGS_STATE_ALL = "全部"
L.SETTINGS_STATE_ON = "開啟"
L.SETTINGS_STATE_OFF = "關閉"
L.SETTINGS_STATE_CHANGED = "已更改"
L.SETTINGS_STATE_NEW = "新"

-- Settings: the Profiles page
L.PROFILES = "設定檔"
L.PROFILES_USES = "%s使用" -- a character's name, before the dropdown of its profile
L.PROFILES_USES_TITLE = "此角色的設定檔"
L.PROFILES_USES_DESC = "%s使用的設定檔。你在Forever++中所做的變更都會儲存到這個設定檔，"
    .. "所有使用它的角色都會套用。" -- character
L.PROFILES_NEW_CHARACTERS = "新角色使用"
L.PROFILES_NEW_CHARACTERS_DESC = "角色第一次登入時使用的設定檔。"
L.PROFILES_NEW = "新增設定檔"
L.PROFILES_NEW_DESC = "建立設定檔：複製目前選擇的設定檔、從預設值建立，或從%s建立。" -- a preset's name, or PRESETS_A_PRESET
L.PROFILES_NEW_ASK = "為新設定檔命名。"
L.PROFILES_NEW_FROM = "要將%s建立為%s的複本、從預設值建立，還是從%s建立？" -- new name, selected profile, a preset's name or PRESETS_A_PRESET
L.PROFILES_PRESET = "基於" -- beside the dropdown of the preset a profile follows
L.PROFILES_PRESET_NONE = "無" -- a profile based on no preset
L.PROFILES_PRESET_DESC = "%s在你沒有變更的每項設定上依循的範本。選擇「無」會保留目前的設定，"
    .. "並不再依循範本。" -- profile
L.PROFILES_PRESET_AFTER_COMBAT = "戰鬥結束後將變更%s所基於的範本。" -- profile
L.PRESETS_A_PRESET = "範本" -- in PROFILES_NEW_DESC and PROFILES_NEW_FROM, with more than one
L.PRESETS_MORE = "範本..." -- a popup button that opens a menu of every preset
L.PRESETS_NO_SUCH = "沒有名為%s的範本。" -- what was asked for
L.PRESETS_DEVELOPER_DESC = "在預設值之上，加上開發者自己使用的模組和選項。"
L.PRESETS_OFF = "關閉所有模組" -- a preset: every module off, beside Recommended Defaults
L.PRESETS_OFF_DESC = "所有模組都關閉。在你開啟模組之前，Forever++不做任何變更。"
L.PRESETS_WELCOME = "歡迎使用Forever++。建議的預設值會變更暴雪本身的部分聊天、浮動提示、增益效果"
    .. "和單位框架，可能與ElvUI這類介面替換插件重疊。"
L.PROFILES_COPY_OF = "%s的複本" -- a profile
L.PROFILES_FROM_DEFAULTS = "從預設值"
L.PROFILES_IN_USE = "此角色正在使用"
L.PROFILES_SUMMARY = "已開啟%d個模組，%d項設定與預設值不同。"
L.PROFILES_USED_BY = "使用者：%s。" -- character names
L.PROFILES_UNUSED = "沒有角色使用。"
L.PROFILES_USE = "此角色使用"
L.PROFILES_USE_DESC = "立即將%s切換為%s，不需重新載入。" -- character, profile
L.PROFILES_RENAME = "重新命名"
L.PROFILES_RENAME_DESC = "為%s取另一個名稱。" -- profile
L.PROFILES_RENAME_ASK = "將%s重新命名為：" -- profile
L.PROFILES_DELETE = "刪除"
L.PROFILES_DELETE_DESC = "刪除%s。使用它的角色會改回「預設」。" -- profile
L.PROFILES_DELETE_ASK = "要刪除%s嗎？使用它的角色會改回「預設」。" -- profile
L.PROFILES_CHARACTERS_HEADER = "角色"
L.PROFILES_CHARACTER_LINE = "等級%d %s" -- level, class
L.PROFILES_THIS_CHARACTER = "此角色"
L.PROFILES_USES_OTHER = "使用%s" -- the profile another character uses
L.PROFILES_CHECK_DESC = "勾選以讓%s使用%s。" -- character, profile
L.PROFILES_UNCHECK_DESC = "取消勾選以讓%s改回「預設」。" -- character
L.PROFILES_ON_DEFAULT_DESC = "每個角色都會使用一個設定檔。若要讓%s不再使用「預設」，"
    .. "請在其他設定檔中勾選它。" -- character
L.PROFILES_FORGET_HINT = "右鍵點擊以忘記這個角色。"
L.PROFILES_FORGET_ASK = "要忘記%s嗎？它會從這個清單中移除，直到再次登入。" -- character
L.PROFILES_NOTE = "設定檔包含哪些模組開啟、模組的設定、你在編輯模式中放置Forever++框架的位置、"
    .. "以「可移動視窗」移動的視窗位置，以及小地圖按鈕的快速切換。"
    .. "拍賣價格、採集點、見過的玩家，以及每個角色各自保存的內容（例如天賦規劃）不包含在內。"
L.PROFILES_SHARE = "分享"
L.PROFILES_EXPORT = "匯出"
L.PROFILES_EXPORT_DESC = "將%s顯示為一行文字，複製後可分享或保存。" -- profile
L.PROFILES_EXPORT_ASK = "%s的文字內容。按Ctrl+C複製後傳給別人，或保存作為備份。" -- profile
L.PROFILES_IMPORT = "匯入"
L.PROFILES_IMPORT_DESC = "貼上別人匯出的設定檔，作為新設定檔，或覆蓋%s。" -- profile
L.PROFILES_IMPORT_ASK = "按Ctrl+V貼上別人匯出的設定檔。"
-- What the pasted text holds: name, Forever++ version, modules on, settings changed
L.PROFILES_IMPORT_FOUND = "%s，以Forever++ %s製作。\n已開啟%d個模組，%d項設定與預設值不同。"
L.PROFILES_IMPORT_NEW = "匯入為新設定檔"
L.PROFILES_IMPORT_REPLACE = "取代%s" -- the selected profile
L.PROFILES_IMPORT_BAD = "這不是Forever++設定檔。請複製完整的一行後再貼上一次。"
L.PROFILES_IMPORT_CANT = "這個用戶端無法讀取壓縮的設定檔。"
L.PROFILES_IMPORT_NEWER = "這個設定檔來自較新版本的Forever++。請更新後再匯入。"
L.PROFILES_IMPORTED = "匯入的設定檔" -- the name of an import whose own name is empty
L.PROFILES_IMPORT_DONE = "已匯入%s。" -- profile
L.PROFILES_MODULES_NOTE = "設定檔：%s" -- beside the Modules page's title, with more than one
L.DEFAULTS_ASK_PROFILE = "要將%s設定檔的Forever++設定恢復為預設值嗎？所有使用它的角色也會跟著改變。" -- profile

-- Lib/Characters.lua: this account's characters, for Item Count's Other Characters and
-- Currency Bar's All Characters
L.CHARACTERS_FORGET = "忘記角色"
L.CHARACTERS_FORGET_BUTTON = "忘記"
L.CHARACTERS_FORGET_DESC = "選擇你的另一個角色（例如已刪除的角色），不再顯示它的金錢和物品。它再次登入後會重新出現。"
L.CHARACTERS_FORGET_ASK = "要忘記%s嗎？在它再次登入前，不再顯示它的金錢和物品。" -- character
L.CHARACTERS_NONE = "還沒有記住其他角色。登入每個角色即可加入。"
L.CHARACTERS_OTHER_REALM = "%s (%s)" -- a character's name, its realm

-- Settings: Changelog page. The notes themselves are in Changelog.lua.
L.CHANGELOG = "更新記錄"
L.CHANGELOG_RELEASE = "%s（%s）" -- version, date
L.CHANGELOG_UNRELEASED = "尚未發布"
L.CHANGELOG_SEARCH = "搜尋更新內容" -- gray text in the Changelog page's empty search box
L.CHANGELOG_BY_MODULE = "依模組分類" -- checkbox that groups a release's notes under their modules
L.CHANGELOG_GENERAL = "一般" -- heading, with By Module on, for notes about no one module
L.CHANGELOG_NO_MATCH = "沒有符合「%s」的更新內容。" -- the search text
L.CHANGELOG_CHANGES = { "%d項變更" } -- how many entries a release has
L.CHANGELOG_ADDED = "新增"
L.CHANGELOG_CHANGED = "變更"
L.CHANGELOG_FIXED = "修正"
L.CHANGELOG_REMOVED = "移除"
L.CHANGELOG_CONTROLLER = "控制器介面"
L.CHANGELOG_SETTINGS = "設定"
L.CHANGELOG_COMMANDS = "指令"

-- Settings: the About page
L.HOME_TAGLINE = "為WoW Forever的預設介面帶來各種小小的增添與改變。"
L.HOME_DEFAULTS = "預設值"
-- The popup of the Defaults button at the top right of the Modules, Changelog, and About pages
L.DEFAULTS_ASK = "要將Forever++的所有設定恢復為預設值嗎？遊戲的其他設定維持不變。"
L.DEFAULTS_DEVELOPER = "開發者的預設值"
L.DEFAULTS_RECOMMENDED = "建議的預設值"
L.DEFAULTS_RECOMMENDED_DESC = "大多數玩家需要的模組。其中一些會變更暴雪本身的聊天、浮動提示、增益效果"
    .. "和單位框架，可能與ElvUI這類介面替換插件或單位框架插件重疊。"
L.HOME_MODULES_ON = "已開啟%d個模組，共%d個" -- on, total
L.HOME_GAME_BUILD = "遊戲 %s（%s）" -- version, build
-- The Language dropdown on the About page. A language's own name is never translated (Core.lua).
L.LANGUAGE = "語言"
L.LANGUAGE_CLIENT = "遊戲用戶端：%s" -- the client's language, as the dropdown names it
L.LANGUAGE_DESC = "Forever++文字使用的語言。「遊戲用戶端」表示跟隨遊戲本身的語言。變更後會重新載入介面。"
L.LANGUAGE_WARNING = "選擇遊戲用戶端以外的語言時，部分文字可能無法正常顯示（會變成方塊），"
    .. "而且Forever++中的遊戲內建名稱仍為英文。"
L.LANGUAGE_RELOAD = "以%s顯示Forever++？這會重新載入介面。" -- the language's name
L.HOME_LINKS = "連結"
L.HOME_LINK_CURSEFORGE = "CurseForge"
L.HOME_LINK_WAGO = "Wago"
L.HOME_LINK_SOURCE = "原始碼"
L.HOME_LINK_RELEASES = "版本發布"
L.HOME_LINK_BUG = "回報錯誤"
L.HOME_LINK_REQUEST = "功能建議"
L.HOME_LINK_HINT = "點擊一個連結以複製網址。"
L.HOME_COPY = "按Ctrl+C複製連結。"
L.HOME_CREDITS = "製作人員"
L.HOME_AUTHOR = "作者"
L.HOME_FIXES = "錯誤修正" -- what someone in the credits added
L.HOME_RUSSIAN = "俄文翻譯" -- what someone in the credits added
L.HOME_TESTING = "錯誤回報與測試" -- what someone in the credits added
L.HOME_EVERYONE = "所有人" -- the last name in the credits: the players
L.HOME_EVERYONE_THANKS = "感謝你們持續不斷的錯誤回報、建議與意見回饋。"
L.HOME_WORKS_WITH = "相容插件"
L.HOME_QUEST_DATA = "%s的任務資料" -- the modules that read QuestieDB
L.HOME_SUPPORT = "在%s中提供額外支援" -- the module or option another addon adds to
L.HOME_COMMANDS = "指令"
L.HOME_COMMANDS_GENERAL = "一般" -- the commands no one module owns
L.HOME_COMMANDS_SEARCH = "搜尋"
L.HOME_COMMANDS_HINT = "<點擊以在聊天中輸入指令>"

-- Edit Mode dialog for our own frames (Lib/EditMode.lua)
L.EDITMODE_SCALE = "比例"
L.EDITMODE_SCALE_DESC = "它在畫面上的大小，與編輯模式中的比例相同。" -- a frame's Scale on its Settings page
L.EDITMODE_SECTION = "框架" -- the section with a frame's scale, layout, and look on its Settings page
L.SECTION_TOOLTIPS = "提示資訊"
L.SECTION_TEXT = "文字"
L.SECTION_ICONS = "圖示"
L.SECTION_MINIMAP = "小地圖"
L.SECTION_CHAT = "聊天"
L.SECTION_NAMECOLORS = "名稱顏色"
L.SECTION_BAR_TOOLTIP = "進度條和提示資訊"
L.SECTION_MORE_LINES = "更多行"
L.SWAP_CLICKS = "交換點擊與右鍵點擊"

-- The gray row on a module another addon adds (Lib/Plugins.lua)
L.PLUGIN_NOTICE = "由其他插件新增。"
L.PLUGIN_NOTICE_ADDON = "由%s插件新增。" -- the addon's folder name
L.PLUGIN_NOTICE_DESC = "這個模組不屬於Forever++：是其他插件將它加到這裡的。"
    .. "如有問題，請告知該插件的作者。"
-- Gray rows on a module that reads the QuestieDB addon's data (Lib/QuestieDB.lua)
L.QUESTIEDB_NEEDED = "需要QuestieDB插件。"
L.QUESTIEDB_NEEDED_DESC = "它的任務、生物、物品和物件資料來自QuestieDB，這是另一個獨立的插件。"
    .. "請下載並安裝，在插件清單中開啟它，然後重新載入。在此之前，這個模組無法開啟。"
L.QUESTIEDB_LOCKED = "已鎖定：這個模組需要QuestieDB插件。請下載後重新載入。"
L.QUESTIEDB_PROBLEM = "這個版本的QuestieDB與Forever++不相容。"
L.QUESTIEDB_PROBLEM_DESC = "QuestieDB已開啟，但它回應的方式與Forever++讀取的方式不符。"
    .. "請更新兩者中較舊的那一個。"
L.QUESTIEDB_UNUSED = "QuestieDB已在「相容插件」中關閉。"
L.QUESTIEDB_UNUSED_DESC = "QuestieDB已安裝，但「相容插件」或它的QuestieDB部分已關閉，因此不會從中讀取任何資料。"
