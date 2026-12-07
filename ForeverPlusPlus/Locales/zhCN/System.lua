local _, ns = ...
local L = ns.NewLocale("zhCN")
if not L then
    return
end

-- ErrorCatcher
L.ERRORCATCHER_TITLE = "错误捕获"
L.ERRORCATCHER_DESC = "悄悄捕获Lua错误和被阻止的操作，而不是弹出暴雪的错误窗口，之后可在一个能复制内容的窗口"
    .. "中查看。"
L.ERRORCATCHER_CHAT_DESC = "捕获到错误时在聊天中提示。"
L.ERRORCATCHER_SOUND_DESC = "捕获到错误时播放声音，最多每10秒一次。"
L.ERRORCATCHER_SHOW = "错误"
L.ERRORCATCHER_SHOW_BUTTON = "显示"
L.ERRORCATCHER_SHOW_DESC = "打开显示目前已捕获错误的窗口。"
L.ERRORCATCHER_CLEAR = "清除"
L.ERRORCATCHER_CLEAR_NAME = "已保存的错误"
L.ERRORCATCHER_CLEAR_DESC = "忘记所有已保存的错误，包括每一次登录的。"
L.ERRORCATCHER_CLEAR_CONFIRM = "忘记所有已保存的错误？"
L.ERRORCATCHER_COMMAND = "显示已捕获的Lua错误"
L.ERRORCATCHER_CAUGHT = "捕获到一个错误：%s 输入/fpp errors查看。" -- first line of the error
L.ERRORCATCHER_CAUGHT_LOADING = "登录时捕获到%d个错误。输入/fpp errors查看。"
L.ERRORCATCHER_OTHER_HANDLER = "另一个插件（例如BugGrabber）正在捕获Lua错误，因此“错误捕获”只能看到被阻止的"
    .. "操作和警告。"
L.ERRORCATCHER_OTHER_HANDLER_DESC = "Lua错误会交给那个插件处理，例如BugSack的窗口。暴雪的错误窗口及其被阻止操作的"
    .. "弹出窗口也交由它处理。"
L.ERRORCATCHER_BLOCKED = "%s：%s试图调用受保护的函数%s。" -- event, addon, function
L.ERRORCATCHER_BLOCKED_OTHER = "游戏认定的插件：%s（不是Forever++）"
-- Where: the first few of Blizzard's functions on the stack, such as "SmartNavigation.lua:84 < Menu.lua:2143"
L.ERRORCATCHER_BLOCKED_SILENT = "游戏提示“插件导致界面行为失效”，但没有指明是哪个插件，位置：%s。"
L.ERRORCATCHER_SECRET = "（游戏隐藏了此错误的文字。）"
L.ERRORCATCHER_UNKNOWN = "未知"
L.ERRORCATCHER_THIS_SESSION = "本次登录"
L.ERRORCATCHER_LAST_SESSION = "上次登录"
L.ERRORCATCHER_ALL = "所有登录"
L.ERRORCATCHER_FILTER = "%s（%d）" -- a filter above, how many errors it shows
L.ERRORCATCHER_SUMMARY = "本次登录%d个，已保存%d个" -- errors this session, errors saved
L.ERRORCATCHER_NONE = "未捕获到错误。"
L.ERRORCATCHER_KIND_BLOCKED = "被阻止的操作"
L.ERRORCATCHER_KIND_TAINT = "污染"
L.ERRORCATCHER_POSITION = "%d/%d" -- this one, how many
L.ERRORCATCHER_ROW_INFO = "%d次，%s" -- times seen, how long ago ("12m ago")
-- times, session, first and last time it happened, how long ago ("12m ago")
-- The forms go by the times.
L.ERRORCATCHER_META = {
    "出现%d次，第%d次登录，首次于%s，最近于%s（%s）。",
}
L.ERRORCATCHER_STACK = "调用栈："
L.ERRORCATCHER_LOCALS = "局部变量："
L.ERRORCATCHER_NO_STACK = "没有调用栈：被阻止的操作和警告不附带调用栈。"
-- What was going on when an action was blocked, in place of a stack.
L.ERRORCATCHER_CONTEXT = "发生时："
L.ERRORCATCHER_CONTEXT_COMBAT = "战斗中：%s"
L.ERRORCATCHER_CONTEXT_INSTANCE = "副本：%s" -- none, party, raid, pvp, arena, scenario
L.ERRORCATCHER_CONTEXT_MOUSE = "鼠标指向：%s" -- a frame's name, such as TargetFrame
L.ERRORCATCHER_CONTEXT_MENUS = "打开的菜单：%s" -- menu tags, such as MENU_UNIT_TARGET
L.ERRORCATCHER_CONTEXT_GAMEPAD = "手柄界面：%s"
L.ERRORCATCHER_CONTEXT_TAINT_LOG = "污染日志开启：%s"
L.ERRORCATCHER_CONTEXT_CALLS = "Forever++ 刚刚调用了：%s"
-- Values in the controller navigation's tables that addon code wrote, each on a line of its own.
L.ERRORCATCHER_CONTEXT_STATE = "被插件写入的手柄状态：%s"
-- The value's name, the addon, the time first seen, and the windows open then.
L.ERRORCATCHER_CONTEXT_STATE_LINE = "  %s，由%s写入，首次发现于%s，当时打开的窗口：%s"
-- A value's name, and how many more beside it in the same table were written at the same time.
L.ERRORCATCHER_CONTEXT_STATE_MORE = "%s（同时还有%d个）"
-- When the watch began: a value first seen at this time was already written before it.
L.ERRORCATCHER_CONTEXT_STATE_SINCE = "  （自%s起监视）"
L.ERRORCATCHER_CONTEXT_YES = "是"
L.ERRORCATCHER_CONTEXT_NO = "否"
L.ERRORCATCHER_CONTEXT_NONE = "无"
L.ERRORCATCHER_TAINT_HINT = "在Forever++的“调试”页面上开启“污染日志”，下次再发生时，游戏会把导致它的插件代码写入"
    .. "游戏文件夹中的Logs\\taint.log。"
L.ERRORCATCHER_TAINT_LOG = "污染日志"
L.ERRORCATCHER_TAINT_LOG_DESC = "游戏自己的一项设置：它会把每次被阻止的操作背后是哪个插件的代码写入"
    .. "Logs\\taint.log。用完后关闭，因为这个文件增长得很快。"
L.ERRORCATCHER_COPY = "复制错误报告"
L.ERRORCATCHER_COPY_HINT = "已选中。按Ctrl+C复制。"
L.ERRORCATCHER_TEST = "测试错误"
L.ERRORCATCHER_TEST_BUTTON = "抛出"
L.ERRORCATCHER_TEST_DESC = "故意引发一个Lua错误，检查“错误捕获”（关闭时则是暴雪的错误窗口）能否捕获它。"
L.ERRORCATCHER_TEST_MESSAGE = "Forever++测试错误。一切正常。"

-- AddOnsList
L.ADDONSLIST_TITLE = "插件列表"
L.ADDONSLIST_DESC = "显示没有分类标题的插件列表，已启用的插件排在最前。"
L.ADDONSLIST_ENABLEDFIRST = "已启用的优先"
L.ADDONSLIST_ENABLEDFIRST_DESC = "把已启用的插件排在已禁用的插件上方。"
L.ADDONSLIST_UNGROUP = "取消禁用插件的分组"
L.ADDONSLIST_UNGROUP_DESC = "把已禁用的插件移出其分组，放到列表中已禁用的部分，让分组只显示已开启的插件。"
L.ADDONSLIST_NOTES = "搜索说明"
L.ADDONSLIST_NOTES_DESC = "让搜索框也能在插件的说明中查找文字。"
L.ADDONSLIST_SETS = "插件组合"
L.ADDONSLIST_SETS_DESC = "在“全部禁用”旁加入“组合”下拉菜单，可把当前开启的插件以一个名字保存，之后再重新开启这一组合。"
L.ADDONSLIST_SETS_BUTTON = "组合"
L.ADDONSLIST_SETS_NONE = "没有已保存的组合"
L.ADDONSLIST_SETS_SAVE = "保存当前组合……"
L.ADDONSLIST_SETS_SAVE_PROMPT = "把当前开启的插件保存为组合，名称："
L.ADDONSLIST_SETS_REPLACE_CONFIRM = "用当前开启的插件替换插件组合“%s”？"
L.ADDONSLIST_SETS_DELETE = "删除组合"
L.ADDONSLIST_SETS_DELETE_CONFIRM = "删除插件组合“%s”？"
L.ADDONSLIST_SETS_SAVED = "已保存插件组合%s。"
L.ADDONSLIST_SETS_MISSING = "插件组合%s中未安装的插件：%d个。"
L.ADDONSLIST_CHAT_DESC = "保存组合时，以及开启组合时有多少插件未安装，在聊天中提示。"

-- MinimapButton
L.MINIMAPBUTTON_TITLE = "小地图按钮"
L.MINIMAPBUTTON_DESC = "在小地图上或插件收纳栏中放一个Forever++按钮，用于快捷开关、设置和已捕获的错误。"
L.MINIMAPBUTTON_SECTION_BUTTON = "按钮"
L.MINIMAPBUTTON_SECTION_TOGGLES = "快捷开关"
L.MINIMAPBUTTON_SECTION_ERRORS = "错误"
L.MINIMAPBUTTON_WHERE = "显示位置"
L.MINIMAPBUTTON_WHERE_DESC = "按钮放在哪里：小地图上、其下方的插件收纳栏中，或两处都放。拖动小地图按钮可让它绕着"
    .. "小地图移动。"
L.MINIMAPBUTTON_WHERE_MINIMAP = "小地图"
L.MINIMAPBUTTON_WHERE_COMPARTMENT = "插件收纳栏"
L.MINIMAPBUTTON_WHERE_BOTH = "两者"
L.MINIMAPBUTTON_ON_EDGE = "保持在边缘"
L.MINIMAPBUTTON_ON_EDGE_DESC = "让小地图按钮始终贴在小地图边框上：拖动时它沿边缘滑动，而不是放到任意位置。"
L.MINIMAPBUTTON_COMPARTMENT_COUNT = "%s（%d）" -- Forever++, errors this session
L.MINIMAPBUTTON_TIP_SESSION = "本次登录的错误"
L.MINIMAPBUTTON_TIP_SAVED = "已保存的错误"
L.MINIMAPBUTTON_TIP_NONE = "无" -- a count of 0 errors
-- The quick toggles' groups, by what you're doing (Menu Order's Activity).
L.MINIMAPBUTTON_GROUP_LOOT = "商人和战利品"
L.MINIMAPBUTTON_GROUP_NPCS = "NPC和任务"
L.MINIMAPBUTTON_GROUP_WORLD = "野外"
L.MINIMAPBUTTON_GROUP_NAMEPLATES = "姓名板"
L.MINIMAPBUTTON_GROUP_GATHERING = "采集"
L.MINIMAPBUTTON_GATHERING_SHOWS = "采集地图显示" -- over its kinds' checkboxes: Herbs, Ore...
L.MINIMAPBUTTON_GROUP_OTHER = "其他"
-- Over the game's own settings in the quick toggles (NPC Names, Enable Interact Key), and the
-- Customize submenu of them
L.MINIMAPBUTTON_GROUP_GAME = "游戏设置"
-- The button in the module's settings that picks the quick toggles: a menu with a submenu per
-- module category, with checkboxes; and the line at the bottom of the quick toggles that opens it.
L.MINIMAPBUTTON_CUSTOMIZE_NAME = "快捷开关"
L.MINIMAPBUTTON_CUSTOMIZE = "自定义"
L.MINIMAPBUTTON_CUSTOMIZE_DESC = "按分类选择按钮的快捷开关中有哪些模块和游戏设置。"
L.MINIMAPBUTTON_CUSTOMIZE_OPEN = "自定义……"
-- The quick toggles' submenu of profiles, with more than one: the profile in use
L.MINIMAPBUTTON_PROFILE = "配置：%s"
L.MINIMAPBUTTON_CUSTOMIZE_OPEN_DESC = "在“小地图按钮”的设置中选择此菜单中有哪些模块和游戏设置。"
L.MINIMAPBUTTON_CUSTOMIZE_RESET = "重置为默认"
L.MINIMAPBUTTON_MENU_CUSTOMIZE = "菜单中显示自定义"
L.MINIMAPBUTTON_MENU_CUSTOMIZE_DESC = "在快捷开关底部显示“自定义……”。关闭时，用下面的“自定义”按钮选择。"
L.MINIMAPBUTTON_MENU_PROFILES = "菜单中显示配置"
L.MINIMAPBUTTON_MENU_PROFILES_DESC = "当你有不止一个配置时，在快捷开关中显示“配置”子菜单，用来切换配置。"
L.MINIMAPBUTTON_WEIGHTS = "属性权重：%s" -- the tree Upgrade Arrows judges gear by, or Auto
L.MINIMAPBUTTON_MENU_WEIGHTS = "菜单中显示属性权重"
L.MINIMAPBUTTON_MENU_WEIGHTS_DESC = "在快捷开关中显示“属性权重”子菜单，用来切换“升级箭头”判断装备所用的天赋系。"
-- The tooltip's hints: what a click does, then the click.
L.MINIMAPBUTTON_HINT_SETTINGS = "打开设置"
L.MINIMAPBUTTON_HINT_WELCOME = "关于Forever++"
L.MINIMAPBUTTON_HINT_TOGGLES = "快捷开关"
L.MINIMAPBUTTON_HINT_ERRORS = "显示错误"
L.MINIMAPBUTTON_HINT_CLEAR = "清除本次登录的错误"
L.MINIMAPBUTTON_HINT_CLEAR_ALL = "清除所有错误"
L.MINIMAPBUTTON_HINT_MOVE = "移动按钮"
L.MINIMAPBUTTON_PLACE_NAME = "按钮位置"
L.MINIMAPBUTTON_PLACE_RESET_DESC = "把小地图按钮放回小地图边缘的初始位置。拖动它可以放到小地图上或周围的任何地方。"
-- The tooltip's legend: what each click does, the click at the right in green. Named as Blizzard's
-- instruction lines name clicks ("Ctrl click", "Right click"): separate words, no hyphen.
L.MINIMAPBUTTON_LEFT_CLICK = "点击"
L.MINIMAPBUTTON_RIGHT_CLICK = "右键点击"
L.MINIMAPBUTTON_KEY_LEFT_CLICK = "按住%s点击" -- a key, such as Shift
L.MINIMAPBUTTON_KEY_RIGHT_CLICK = "按住%s右键点击" -- the same, with Swap Click and Right Click on
L.MINIMAPBUTTON_SWAP_DESC = "点击打开快捷开关，右键点击打开设置。关闭时则相反。"
L.MINIMAPBUTTON_KEYS_LEFT = "错误按键用于点击"
L.MINIMAPBUTTON_KEYS_LEFT_DESC = "让错误相关的按键保留在点击上（例如按住Shift点击显示错误），而不是和设置一起移到"
    .. "右键点击上。"
L.MINIMAPBUTTON_MENU_SIDE = "菜单方向"
L.MINIMAPBUTTON_MENU_SIDE_DESC = "快捷开关从光标处向哪个方向打开：与暴雪的菜单相同，或在光标的左侧或右侧。"
L.MINIMAPBUTTON_MENU_SIDE_AUTO = "自动"
L.MINIMAPBUTTON_MENU_ORDER = "菜单排列"
L.MINIMAPBUTTON_MENU_ORDER_DESC = "快捷开关如何排列：按你正在做的事分组（商人和战利品、NPC和任务等），按设置页面的"
    .. "分类，或按字母顺序排成一个列表。"
L.MINIMAPBUTTON_MENU_ORDER_GROUPS = "活动"
L.MINIMAPBUTTON_MENU_ORDER_CATEGORY = "分类"
L.MINIMAPBUTTON_MENU_ORDER_TITLE = "按字母顺序"
L.MINIMAPBUTTON_LEFT_DRAG = "拖曳"
L.MINIMAPBUTTON_ERRORS_KEY = "显示错误按键"
L.MINIMAPBUTTON_ERRORS_KEY_DESC = "“错误捕获”开启时，点击按钮显示错误需要按住的键。"
L.MINIMAPBUTTON_CLEAR_KEY = "清除本次登录按键"
L.MINIMAPBUTTON_CLEAR_KEY_DESC = "“错误捕获”开启时，点击按钮清除本次登录的错误需要按住的键。"
L.MINIMAPBUTTON_CLEAR_ALL_KEY = "全部清除按键"
L.MINIMAPBUTTON_CLEAR_ALL_KEY_DESC = "“错误捕获”开启时，点击按钮清除每一次登录保存的所有错误需要按住的键。清除前会先询问。"

-- Commands
L.COMMANDS_TITLE = "斜杠命令"
L.COMMANDS_DESC = "添加简短的斜杠命令：/rl重新加载界面，/clear清空聊天窗口，/kb设置按键，/pull开始"
    .. "开怪倒计时。/way在“路径点”中。"
L.COMMANDS_RELOAD = "/rl"
L.COMMANDS_RELOAD_DESC = "/rl重新加载界面，与/reload相同。如果另一个插件已经有/rl，则留给它。"
L.COMMANDS_RELOAD_HELP = "重新加载界面" -- a line of /fpp help, like the SLASH_ ones
L.COMMANDS_CLEAR_HELP = "清空输入命令的聊天窗口"
L.COMMANDS_CLEAR = "/clear"
L.COMMANDS_CLEAR_DESC = "/clear清空你输入它的聊天窗口。如果另一个插件已经有/clear，则留给它。"
L.COMMANDS_KEYBIND = "/kb"
L.COMMANDS_KEYBIND_DESC = "/kb打开“快速快捷键模式”，与“按键设置”中的按钮相同：将鼠标指向一个动作按钮，"
    .. "然后按下按键。仅限非战斗状态。如果另一个插件已经有/kb，则留给它。"
L.COMMANDS_KEYBIND_HELP = "打开“快速快捷键模式”"
L.COMMANDS_KEYBIND_BLOCKED = "战斗中或编辑模式打开时无法打开“快速快捷键模式”。"
L.COMMANDS_PULL = "/pull"
L.COMMANDS_PULL_DESC = "/pull 10开始游戏的开怪计时，也就是/countdown开始的倒计时，持续10秒；不写数字时"
    .. "也是10秒。/pull 0停止它。如果首领插件或另一个插件已经有/pull，则留给它。"
L.COMMANDS_PULL_HELP = "开始游戏的开怪倒计时，不写数字时为10秒"
L.COMMANDS_PULL_USAGE = "输入/pull和倒计时的秒数，例如/pull 10；输入/pull 0停止倒计时。"

-- HideBetaFeedback
L.HIDEBETAFEEDBACK_TITLE = "隐藏测试版反馈"
L.HIDEBETAFEEDBACK_DESC = "隐藏测试版在提示信息中“按F6提交问题”的一行及其错误报告按钮。F6仍可提交问题。"
L.HIDEBETAFEEDBACK_TOOLTIP = "提示信息行"
L.HIDEBETAFEEDBACK_TOOLTIP_DESC = "隐藏提示信息中“按F6提交问题”的一行。"
L.HIDEBETAFEEDBACK_BUTTON = "错误报告按钮"
L.HIDEBETAFEEDBACK_BUTTON_DESC = "隐藏浮动的错误报告按钮。"
L.HIDEBETAFEEDBACK_QUEST = "任务反馈按钮"
L.HIDEBETAFEEDBACK_QUEST_DESC = "隐藏任务窗口上的反馈按钮。"

-- KeepAudioSynced
L.FOLLOWSOUNDDEVICE_TITLE = "跟随声音设备"
L.KEEPAUDIOSYNCED_TITLE = "保持音频同步"
L.KEEPAUDIOSYNCED_DESC = "在电脑的默认声音设备改变时（例如插入耳机）重新启动游戏声音，"
    .. "让它在新设备上播放，而不是留在旧设备上。"
L.KEEPAUDIOSYNCED_NOT_DEFAULT = "需要将“输出设备”设为系统默认。"
L.KEEPAUDIOSYNCED_NOT_DEFAULT_DESC = "选择了具体设备时，游戏声音会一直留在该设备上，没有可跟随的变化。"
L.KEEPAUDIOSYNCED_USE_DEFAULT = "使用系统默认"

-- MovableFramerate
L.MOVABLEFRAMERATE_TITLE = "可移动帧率显示"
L.MOVABLEFRAMERATE_DESC = "像暴雪自己的框体一样，在编辑模式中移动帧数文字（Ctrl+R）并调整其大小。在你移动它之前，"
    .. "它保持在暴雪默认的位置。"

-- CompatibleAddons
L.COMPATIBLEADDONS_TITLE = "兼容插件"
L.COMPATIBLEADDONS_DESC = "把Forever++的物品标记和地图图标放进你安装的背包、地图和掉落插件的窗口，"
    .. "并读取QuestieDB和Total RP 3的任务与角色扮演数据。"
L.COMPATIBLEADDONS_BAGS_TITLE = "背包插件"
L.COMPATIBLEADDONS_BAGS_DESC = "把“物品标记”的标记，以及“自动武器强化”和“快速分解”等部分的右键操作，"
    .. "放到Baganator、GW2 UI、Bagnon、Bagnonium、BetterBags和ArkInventory的物品上。"
    .. "每个标记是否在那里显示，由它自己“显示位置”下的复选框决定。"
L.COMPATIBLEADDONS_BAGS_NEEDS = "需要其中一个背包插件。"
L.COMPATIBLEADDONS_JOURNAL_DESC = "让“关注点”的“地下城地图”在DungeonJournal插件中打开地下城，"
    .. "并在它的掉落列表中显示下方勾选的物品标记。"
L.COMPATIBLEADDONS_OPENMAP_DESC = "除了OpenMap插件地图中央的区域，也显示周围区域的所有Forever++图标：任务、"
    .. "采集点、城镇居民和关注点。"
L.COMPATIBLEADDONS_POLESTAR_DESC = "在Polestar插件窗口的物品上显示下方勾选的物品标记：指南的奖励、"
    .. "地下城的任务奖励和首领掉落，以及查询显示的物品。"
L.COMPATIBLEADDONS_QUESTIEDB_DESC = "从QuestieDB插件读取任务、生物、物品和物体数据，供需要它的模块和选项使用，"
    .. "例如“任务图钉”、“任务姓名板”和“物品提示信息”的“任务”。"
L.COMPATIBLEADDONS_QUESTIEDB_WARNING = "QuestieDB的数据出自它的作者，而不是游戏本身。"
L.COMPATIBLEADDONS_QUESTIEDB_WARNING_DESC = "如果某个任务、生物或掉落缺失或位置不对，那是QuestieDB中就是如此，"
    .. "要靠QuestieDB更新来修正。任务经验值是估算值。"
L.COMPATIBLEADDONS_TRP3_DESC = "读取玩家在Total RP 3插件中设置的角色扮演名字、名字颜色和图标，"
    .. "供“姓名板”的“玩家姓名板”中的Total RP 3选项使用。"
L.COMPATIBLEADDONS_LEVELINGBIS_DESC = "按Forever Leveling BiS插件为你的专精、等级和武器所用的属性权重"
    .. "来判断“物品标记”的“升级箭头”，让两个插件对升级的判断一致。"
L.COMPATIBLEADDONS_LEVELINGBIS_NEEDS = "需要“物品标记”的“升级箭头”。"
L.COMPATIBLEADDONS_LEVELINGBIS_NEEDS_DESC = "Forever Leveling BiS的权重只决定哪些物品显示“升级箭头”的箭头。"

-- Overlaps
L.OVERLAP_NOTICE = "%s也在做同样的事，请关闭其中一个。"
L.OVERLAP_NOTICE_DESC = "两者做的是同一件事，所以会做两遍，或者一个抵消另一个。Forever++不会更改任何一个插件。"

-- APICompatibility
L.APICOMPAT_TITLE = "API 兼容"
L.APICOMPAT_DESC = "在未安装 Auctionator、Pawn 或 TomTom 时代替它们，让为它们制作的插件（例如 Cheap "
    .. "Upgrades 和 Questie）改为使用 Forever++ 的拍卖价格、属性权重和地图标记。"
L.AUCTIONATORCOMPAT_TITLE = "Auctionator"
L.AUCTIONATORCOMPAT_DESC = "在未安装 Auctionator 插件时代替它，让原本读取 Auctionator 价格的其他插件"
    .. "改为读取“拍卖行”的“拍卖价格”。"
L.AUCTIONATORCOMPAT_INSTALLED = "已安装 Auctionator，无需代替。"
L.AUCTIONATORCOMPAT_INSTALLED_DESC = "其他插件会直接读取 Auctionator。"
L.AUCTIONATORCOMPAT_NO_PRICES_DESC = "没有拍卖价格，就没有可提供给其他插件的数据。"
L.AUCTIONATORCOMPAT_LIMITS = "其他插件会认为已安装 Auctionator，但只有价格。"
L.AUCTIONATORCOMPAT_LIMITS_DESC = "这里没有 Auctionator 的搜索和购物清单，使用它们的插件可能会报错。"
    .. "开启后请 /reload，让在登录时查找 Auctionator 的插件能找到它。"
L.PAWNCOMPAT_TITLE = "Pawn"
L.PAWNCOMPAT_DESC = "在未安装 Pawn 插件时代替它，让原本读取 Pawn 属性权重和升级判断的其他插件"
    .. "改为读取“升级箭头”的数据，以一个名为 Forever++ 的 Pawn 权重方案提供。"
L.PAWNCOMPAT_INSTALLED = "已安装 Pawn，无需代替。"
L.PAWNCOMPAT_INSTALLED_DESC = "其他插件会直接读取 Pawn。"
L.PAWNCOMPAT_NEEDS = "需要“物品标记”的“升级箭头”。"
L.PAWNCOMPAT_NEEDS_DESC = "没有“升级箭头”，就没有可提供给其他插件的属性权重和升级判断。"
L.PAWNCOMPAT_LIMITS = "其他插件会认为已安装 Pawn，并有一个权重方案。"
L.PAWNCOMPAT_LIMITS_DESC = "这里没有 Pawn 的窗口、它自带的权重方案和宝石，使用它们的插件可能会报错。"
L.TOMTOMCOMPAT_TITLE = "TomTom"
L.TOMTOMCOMPAT_DESC = "在未安装 TomTom 插件时代替它，让原本把路径点发送给 TomTom 的其他插件（例如 Questie）"
    .. "改为在那里放置地图标记，由“路径点”的箭头跟随。"
L.TOMTOMCOMPAT_INSTALLED = "已安装 TomTom 或代替它的插件，无需代替。"
L.TOMTOMCOMPAT_INSTALLED_DESC = "其他插件会把路径点发送给它。"
L.TOMTOMCOMPAT_NO_ARROW = "“路径点”已关闭，因此没有箭头指向地图标记。"
L.TOMTOMCOMPAT_NO_ARROW_DESC = "地图标记仍会放置，并显示游戏自带的世界标记。"
L.TOMTOMCOMPAT_LIMITS = "其他插件会认为已安装 TomTom，但一次只有一个路径点。"
L.TOMTOMCOMPAT_LIMITS_DESC = "插件发送的每个路径点都会取代当前的地图标记。这里没有 TomTom 自带的箭头、路径点"
    .. "列表和选项，使用它们的插件可能会报错。开启后请 /reload，让在登录时查找 TomTom 的插件能找到它。"
    .. "Polestar 的 TomTom 选项只在安装了 TomTom 本身时才有效，因此在这里不起作用。"
