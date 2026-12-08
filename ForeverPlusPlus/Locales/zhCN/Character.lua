local _, ns = ...
local L = ns.NewLocale("zhCN")
if not L then
    return
end

-- CharacterWindow
L.CHARACTERWINDOW_TITLE = "角色窗口"
L.CHARACTERWINDOW_DESC = "整理角色窗口：装备、头衔和宠物改为侧边标签，属性从顶部开始，等级和名字使用你的职业"
    .. "颜色，每件物品旁显示耐久度条。"
L.CHARACTERWINDOW_SIDETABS = "侧边标签"
L.CHARACTERWINDOW_SIDETABS_DESC = "把装备、头衔和宠物标签移到窗口其他标签旁边，并去掉头像，让属性从顶部开始。"
L.CHARACTERWINDOW_COLORTITLE = "彩色标题"
L.CHARACTERWINDOW_COLORTITLE_DESC = "在窗口标题中，于你的名字（职业颜色）前显示你的等级（金色），代替窗口顶部游戏自己的"
    .. "等级一行。"
L.CHARACTERWINDOW_TITLE_FORMAT = "%s %s" -- level, name
L.CHARACTERWINDOW_DURABILITY = "耐久度条"
L.CHARACTERWINDOW_DURABILITY_DESC = "每件物品旁的小条，从绿色到红色显示其磨损程度，并可选择哪些物品显示。没有耐久度的"
    .. "物品从不显示。"
L.CHARACTERWINDOW_DURABILITY_ALWAYS = "总是"
L.CHARACTERWINDOW_DURABILITY_WORN = "仅在磨损时"
L.CHARACTERWINDOW_DURABILITY_HALF = "低于50%"
L.CHARACTERWINDOW_DURABILITY_QUARTER = "低于25%"
L.CHARACTERWINDOW_DURABILITY_OFF = "关闭"
L.CHARACTERWINDOW_WEAPONSKILLS = "已装备武器的技能"
L.CHARACTERWINDOW_WEAPONSKILLS_DESC = "在技能标签中，把你已装备的武器所对应的武器技能条显示为绿色，而不是蓝色。"
L.CHARACTERWINDOW_SECTION_WINDOW = "窗口"
L.CHARACTERWINDOW_SECTION_ITEMS = "物品"
L.CHARACTERWINDOW_ITEMLEVEL = "已装备物品等级"
L.CHARACTERWINDOW_ITEMLEVEL_DESC = "在每件物品的图标上以其品质颜色显示物品等级。"
L.CHARACTERWINDOW_ITEMLEVEL_SIZE = "物品等级大小"
L.CHARACTERWINDOW_ITEMLEVEL_SIZE_DESC = "物品等级文字的大小。"
L.CHARACTERWINDOW_ENCHANTS = "附魔标记"
L.CHARACTERWINDOW_ENCHANTS_DESC = "标记每件可附魔的物品：已附魔为绿色，未附魔为红色。"
L.CHARACTERWINDOW_ENCHANT_MARK = "附"
L.CHARACTERWINDOW_INSPECT = "观察窗口"
L.CHARACTERWINDOW_INSPECT_DESC = "在你观察的玩家的物品上也显示这些信息。"
L.CHARACTERWINDOW_HITCAP = "命中上限"
L.CHARACTERWINDOW_HITCAP_DESC = "在“命中几率”的鼠标提示中，按你职业的战斗方式，显示你的命中距对团队副本首领的命中上限还差多少。"
L.CHARACTERWINDOW_HITCAP_NOTICE = "只有在你有命中时才会显示。"
L.CHARACTERWINDOW_HITCAP_NOTICE_DESC = "游戏只在命中几率大于零时才在属性中列出它。上限是它的鼠标提示给出的对团队副本首领的数值。"
L.CHARACTERWINDOW_HITCAP_MELEE = "近战命中上限："
L.CHARACTERWINDOW_HITCAP_DUAL = "双持命中上限："
L.CHARACTERWINDOW_HITCAP_RANGED = "远程命中上限："
L.CHARACTERWINDOW_HITCAP_SPELL = "法术命中上限："
L.CHARACTERWINDOW_HITCAP_SHORT = "还差%s"
L.CHARACTERWINDOW_HITCAP_CAPPED = "已达上限"
L.CHARACTERWINDOW_HITCAP_OVER = "（超出%s）"

-- Gear Warnings
L.GEARWARNINGS_TITLE = "装备警告"
L.GEARWARNINGS_DESC = "在装备出问题之前提醒你：装备即将损坏时，以及弹药或材料即将用完时。"

-- Durability Warning
L.DURABILITYWARNING_TITLE = "耐久度警告"
L.DURABILITYWARNING_DESC = "当你身上磨损最严重的装备低于你选择的耐久度时，以及装备损坏时提醒你，让你及时修理。"
L.DURABILITYWARNING_THRESHOLD = "低于此值时警告"
L.DURABILITYWARNING_THRESHOLD_DESC = "你穿着的物品耐久度低于此值时警告。"
L.DURABILITYWARNING_BROKEN = "损坏时警告"
L.DURABILITYWARNING_BROKEN_DESC = "你穿着的物品损坏、不再提供属性时，再警告一次。"
L.DURABILITYWARNING_ALERT = "屏幕提示"
L.DURABILITYWARNING_ALERT_DESC = "在屏幕中央以红字显示警告，即游戏提示“物品栏已满”的位置。"
L.DURABILITYWARNING_SOUND_DESC = "警告时播放声音。"
L.DURABILITYWARNING_CHAT_DESC = "在聊天中说明哪件物品磨损了，还剩多少。登录时就已磨损的装备，在载入完成后只会收到"
    .. "这一行提示。"
L.DURABILITYWARNING_LOW_ITEM = "%s的耐久度为%d%%。请尽快修理。" -- item link, percent
L.DURABILITYWARNING_LOW_GEAR = "你的装备耐久度为%d%%。请尽快修理。" -- percent
L.DURABILITYWARNING_BROKEN_ITEM = "%s已损坏。修理后才能恢复其属性。" -- item link
L.DURABILITYWARNING_BROKEN_GEAR = "你穿着的一件物品已损坏。修理后才能恢复其属性。"
L.DURABILITYWARNING_ALERT_LOW = "你的装备耐久度为%d%%" -- percent
L.DURABILITYWARNING_ALERT_BROKEN = "你穿着的一件物品已损坏"
L.DURABILITYWARNING_TEST = "预览警告"
L.DURABILITYWARNING_TEST_BUTTON = "测试"
L.DURABILITYWARNING_TEST_DESC = "立即以所有已开启的方式发出低耐久度警告。"

-- Low Ammo Warning
L.LOWAMMOWARNING_TITLE = "弹药不足警告"
L.LOWAMMOWARNING_DESC = "当弹药栏里的箭或子弹低于你选择的数量时，以及用完时提醒你，让你及时补充。"
L.LOWAMMOWARNING_THRESHOLD = "低于此值时警告"
L.LOWAMMOWARNING_THRESHOLD_DESC = "弹药栏里的弹药（按所有背包合计）低于此数量时警告。"
L.LOWAMMOWARNING_OUT = "用完时警告"
L.LOWAMMOWARNING_OUT_DESC = "弹药用完、远程武器无法射击时，再警告一次。"
L.LOWAMMOWARNING_ALERT = "屏幕提示"
L.LOWAMMOWARNING_ALERT_DESC = "在屏幕中央以红字显示警告，即游戏提示“物品栏已满”的位置。"
L.LOWAMMOWARNING_KEEP = "保持在屏幕上"
L.LOWAMMOWARNING_KEEP_DESC = "弹药不足时，在你补充之前一直在屏幕上显示剩余数量。在编辑模式中摆放它。"
L.LOWAMMOWARNING_SOUND_DESC = "警告时播放声音。"
L.LOWAMMOWARNING_CHAT_DESC = "在聊天中说明哪种弹药不足，还剩多少。登录时弹药就已不足的，在载入完成后只会收到"
    .. "这一行提示。"
L.LOWAMMOWARNING_LOW_ITEM = { "%s：还剩%d发。请尽快补充。" } -- item link, count
L.LOWAMMOWARNING_LOW_AMMO = { "你的弹药还剩%d发。请尽快补充。" } -- count
L.LOWAMMOWARNING_OUT_ITEM = "%s已用完。你的远程武器无法射击。" -- item link
L.LOWAMMOWARNING_OUT_AMMO = "弹药已用完。你的远程武器无法射击。"
L.LOWAMMOWARNING_ALERT_LOW = { "弹药不足：还剩%d发" } -- count
L.LOWAMMOWARNING_ALERT_OUT = "弹药已用完"
L.LOWAMMOWARNING_TEST = "预览警告"
L.LOWAMMOWARNING_TEST_BUTTON = "测试"
L.LOWAMMOWARNING_TEST_DESC = "立即以所有已开启的方式发出弹药不足警告。"

-- Low Reagents Warning
L.LOWREAGENTS_TITLE = "材料不足警告"
L.LOWREAGENTS_DESC = "当你已学会的法术所消耗的材料低于你选择的数量时，以及用完时提醒你，让你及时补充。"
L.LOWREAGENTS_NOTICE = "只针对登录后你曾携带过的材料。"
L.LOWREAGENTS_NOTICE_DESC = "你从不携带其材料的法术（例如你不施放的仪式）不会发出警告。"
L.LOWREAGENTS_THRESHOLD = "低于此值时警告"
L.LOWREAGENTS_THRESHOLD_DESC = "某种材料（按所有背包合计）低于此数量时警告。"
L.LOWREAGENTS_OUT = "用完时警告"
L.LOWREAGENTS_OUT_DESC = "某种材料用完、需要它的法术无法施放时，再警告一次。"
L.LOWREAGENTS_ALERT = "屏幕提示"
L.LOWREAGENTS_ALERT_DESC = "在屏幕中央以红字显示警告，即游戏提示“物品栏已满”的位置。"
L.LOWREAGENTS_SOUND_DESC = "警告时播放声音。"
L.LOWREAGENTS_CHAT_DESC = "在聊天中说明哪种材料不足，还剩多少。登录时材料就已不足的，在载入完成后只会收到这一行提示。"
L.LOWREAGENTS_LOW_ITEM = { "%s：还剩%d个。" } -- item link, count
L.LOWREAGENTS_OUT_ITEM = "%s：已用完。" -- item link
L.LOWREAGENTS_ALERT_LOW = { "%s：还剩%d个" } -- item name, count
L.LOWREAGENTS_ALERT_OUT = "%s：已用完" -- item name
L.LOWREAGENTS_REAGENT = "材料"
L.LOWREAGENTS_TEST = "预览警告"
L.LOWREAGENTS_TEST_BUTTON = "测试"
L.LOWREAGENTS_TEST_DESC = "立即以所有已开启的方式发出材料不足警告。"

-- Talent Planner
L.TALENTPLANNER_TITLE = "天赋规划"
L.TALENTPLANNER_DESC = "在天赋窗口中加入“规划天赋”按钮：按顺序自由放置天赋，最多到你所选等级拥有的点数，"
    .. "并在升级时按规划加点。"
L.TALENTPLANNER_GLOW = "高亮下一个天赋"
L.TALENTPLANNER_GLOW_DESC = "当你有可用的天赋点数时，让规划中的下一个天赋发出金光。"
L.TALENTPLANNER_TOOLTIP = "提示信息"
L.TALENTPLANNER_TOOLTIP_DESC = "在天赋的提示信息中加入规划在哪些等级选取它。"
L.TALENTPLANNER_REMINDER = "升级提醒"
L.TALENTPLANNER_REMINDER_DESC = "获得天赋点数时，在聊天中提示规划中的下一个天赋。"
-- talent, the rank this point takes it to, its most ranks
L.TALENTPLANNER_REMINDER_LINE = "有可用的天赋点数。规划中的下一个：%s（%d/%d）。"
L.TALENTPLANNER_PLAN = "规划天赋"
L.TALENTPLANNER_DONE = "完成规划"
L.TALENTPLANNER_PLAN_DESC = "放置天赋而不学习它们。每次点击都会按顺序向规划中加一点，让你在升级时照着加点。"
    .. "规划会为此角色保存。"
L.TALENTPLANNER_CLICK = "<点击以增加一点>\n<右键点击以移除一点>\n<按住Shift以一次增加或移除所有等级>"
L.TALENTPLANNER_CLICK_MAXED = "<右键点击以移除一点>\n<按住Shift以一次移除所有等级>" -- at its highest rank
-- With the controller interface on, where there are no clicks
-- Each %s is a button as the player's controller shows it (Gamepad.Label): A, then Y
L.TALENTPLANNER_CLICK_PAD = "<按%s以增加一点>\n<按%s以移除一点>"
L.TALENTPLANNER_CLICK_PAD_MAXED = "<按%s以移除一点>" -- at its highest rank
L.TALENTPLANNER_PLANNED = "规划等级："
L.TALENTPLANNER_POINTS = "已规划点数：%d/%d" -- planned, points at the plan's level
L.TALENTPLANNER_MORE = "（此等级之后还有%d点）"
L.TALENTPLANNER_NEXT = "下一个：%s（等级%d）" -- talent name, level
L.TALENTPLANNER_COMPLETE = "天赋规划已完成。"
L.TALENTPLANNER_ORDER = "天赋顺序"
L.TALENTPLANNER_UPCOMING = "即将选取的天赋"
L.TALENTPLANNER_LEVEL_ONE = "等级%d"
L.TALENTPLANNER_LEVEL_RANGE = "等级%d-%d" -- first and last level
L.TALENTPLANNER_MORE_LINES = "……还有%d个"
L.TALENTPLANNER_LEVEL = "等级"
L.TALENTPLANNER_LEVEL_DESC = "只规划角色在这个等级拥有的天赋点数。"
L.TALENTPLANNER_CLEAR = "清除"
L.TALENTPLANNER_CLEAR_DESC = "从规划中移除所有点数。"
L.TALENTPLANNER_CLEAR_CONFIRM = "清除你的天赋规划？"
L.TALENTPLANNER_RESET = "重置"
L.TALENTPLANNER_RESET_DESC = "从你已学会的天赋重新开始规划。"
L.TALENTPLANNER_RESET_CONFIRM = "从你已学会的天赋重新开始你的天赋规划？"
L.TALENTPLANNER_NO_POINTS = "在等级%d已没有剩余的天赋点数。"
L.TALENTPLANNER_MAXED = "该天赋已达到最高等级。"
L.TALENTPLANNER_TIER = "需要在%2$s中投入%1$d点。" -- points, tab name
L.TALENTPLANNER_PREREQ = "需要%s达到最高等级。" -- talent names
L.TALENTPLANNER_NEEDED = "在它之后规划的天赋需要这一点。"
L.TALENTPLANNER_PLAN_NAME = "规划%d"
L.TALENTPLANNER_NEW = "新建规划"
L.TALENTPLANNER_NEW_PROMPT = "为新的天赋规划命名。它将从你已学会的天赋开始。"
L.TALENTPLANNER_RENAME = "重命名规划"
L.TALENTPLANNER_RENAME_PROMPT = "重命名这个天赋规划："
L.TALENTPLANNER_SHARE = "分享规划"
L.TALENTPLANNER_SHARE_PROMPT = "按Ctrl+C复制这个天赋规划。同一职业的任何角色都可以用“导入规划”读取它。"
L.TALENTPLANNER_IMPORT = "导入规划"
L.TALENTPLANNER_IMPORT_DESC = "粘贴从Forever++分享的天赋规划，或来自talentsforever.com或wowforevertalents.com的"
    .. "天赋链接，作为新的规划。"
L.TALENTPLANNER_IMPORT_PROMPT = "粘贴分享的天赋规划，或来自talentsforever.com或wowforevertalents.com的天赋链接"
    .. "（Ctrl+V）："
L.TALENTPLANNER_IMPORT_BAD = "这不是分享的天赋规划，也不是来自talentsforever.com或wowforevertalents.com的天赋链接。"
L.TALENTPLANNER_IMPORT_CLASS = "该天赋规划属于另一个职业。"
L.TALENTPLANNER_IMPORT_INVALID = "该天赋规划与此天赋树不符。"
-- The %s in these three is the site the link is from, such as talentsforever.com.
L.TALENTPLANNER_IMPORT_OLD = "该链接来自旧版本的%s。请在那里打开它，再复制一次链接。"
L.TALENTPLANNER_IMPORT_NEW = "该链接来自比此版本Forever++所能读取的更新的%s。请更新Forever++后再导入。"
L.TALENTPLANNER_IMPORT_TREE = "你的天赋树与该链接在%s上创建时的天赋树不同，因此无法确定其点数的位置。"
L.TALENTPLANNER_IMPORT_RANK = "该链接在某个天赋上投入的等级超过了它的上限。"
L.TALENTPLANNER_IMPORT_POINTS = "该链接使用了%d个天赋点数，超过了角色拥有的%d个。"
L.TALENTPLANNER_DELETE = "删除规划"
L.TALENTPLANNER_DELETE_CONFIRM = "删除这个天赋规划？"

-- Macros
L.SMARTMACROS_TITLE = "智能宏"
L.MACROS_DESC = "在你的通用宏中保留会替你选择合适增益、药水、食物或饮料的宏。"
L.MACROS_NOTICE = "战斗中宏无法更改：战斗结束后才会更新。"
L.MACROS_NOTICE_DESC = "游戏不允许插件在战斗中创建或更改宏。在战斗结束前，宏保持最后的内容；当它对你的新目标"
    .. "已过时，其按钮会显示警告。"
L.MACROS_FAILED = "无法创建%s宏：%s" -- the macro's name, then why
L.MACROS_FULL_REASON = "已经没有空位放置另一个通用宏"
L.MACROS_MISSING = "%s宏尚未创建"
L.MACROS_IN_COMBAT = "战斗中无法拾取宏。"
L.MACROS_PICKUP_BUTTON = "拾取"
L.MACROS_SMARTBUFF = "智能增益"
-- The macro's name, at most 16 letters. The same in every language: the module finds its macro
-- by this name, so another name would make a second one.
L.MACROS_SMARTBUFF_DESC = "保留一个宏，对你的友方目标（没有目标时对你自己）施放其缺少的你的增益，"
    .. "使用对方可以接受的最高等级。"
L.MACROS_SMARTBUFF_SECTION_GROUP = "队伍" -- the header over Buff Your Group and Group Buffs
L.MACROS_SMARTBUFF_RECAST = "低于此值时重新施放"
L.MACROS_SMARTBUFF_RECAST_DESC = "剩余时间少于此比例的增益视为缺失，宏会再次施放：设为50%时，30分钟的增益会在最后"
    .. "15分钟内重新施放。"
L.MACROS_SMARTBUFF_RECAST_FORMAT = "%d%%"
L.MACROS_SMARTBUFF_NPCS = "增益NPC和宠物"
L.MACROS_SMARTBUFF_NPCS_DESC = "像对玩家一样为选中的友方NPC或宠物施放增益。关闭时，它们不算作目标。"
L.MACROS_SMARTBUFF_TANKS = "坦克增益"
L.MACROS_SMARTBUFF_TANKS_DESC = "宏增益你或你的队伍时，只对坦克有用的增益（例如荆棘术）由谁获得。"
    .. "坦克是通过“设置职责”或作为“主坦克”标记的人。"
L.MACROS_SMARTBUFF_TANKS_OR_YOU = "坦克，没有坦克时为你"
L.MACROS_SMARTBUFF_TANKS_AND_YOU = "坦克和你"
L.MACROS_SMARTBUFF_TANKS_YOU = "只有你"
L.MACROS_SMARTBUFF_TANKS_EVERYONE = "所有人"
L.MACROS_SMARTBUFF_PET = "召唤你的宠物"
L.MACROS_SMARTBUFF_PET_DESC = "在为你或队伍施放增益之前，先把宠物或恶魔召回来，除非你是有意解散它，"
    .. "或正在坐骑上或飞行中。死亡的宠物会被复活，恶魔则召唤你上次召唤的那个，"
    .. "材料不足时召唤不需要材料的那个。"
L.MACROS_SMARTBUFF_COMBAT = "战斗中重新施放"
L.MACROS_SMARTBUFF_COMBAT_DESC = "如果战斗开始时没有缺少的增益，战斗中按下会重新施放你那个可能在战斗中途"
    .. "消失的增益，例如战斗怒吼。即使它还在也会施放，因为战斗中宏看不到你的增益。"
L.MACROS_SMARTBUFF_GROUP = "增益你的队伍"
L.MACROS_SMARTBUFF_GROUP_DESC = "没有可增益的友方目标时，宏会先增益你，然后增益队伍或团队中缺少你的增益"
    .. "且在施法范围内的每名成员。"
L.MACROS_SMARTBUFF_WIDE = "群体增益"
L.MACROS_SMARTBUFF_WIDE_DESC = "当范围内缺少某个增益的人数足够且你有其材料时，施放它的群体版本。"
L.MACROS_SMARTBUFF_WIDE_MIN = "群体增益人数"
L.MACROS_SMARTBUFF_WIDE_MIN_DESC = "范围内至少多少人缺少某个增益时，才施放它的群体版本。"
L.MACROS_SMARTBUFF_WIDE_MIN_FORMAT = { "%d名玩家" }
L.MACROS_SMARTBUFF_REMINDER = "提醒按钮"
L.MACROS_SMARTBUFF_REMINDER_DESC = "有人缺少增益时，显示一个按钮，标明宏接下来会施放的增益以及对象。"
L.MACROS_SMARTBUFF_REMINDER_WHEN = "显示时机"
L.MACROS_SMARTBUFF_REMINDER_WHEN_DESC = "总是显示按钮，或仅在小队或团队中显示，或仅在单人时显示。"
L.MACROS_SMARTBUFF_REMINDER_ALWAYS = "总是"
L.MACROS_SMARTBUFF_REMINDER_GROUP = "组队时"
L.MACROS_SMARTBUFF_REMINDER_SOLO = "单人时"
L.MACROS_SMARTBUFF_BACKGROUND = "背景"
L.MACROS_SMARTBUFF_BACKGROUND_DESC = "将按钮绘制在框中，带有细边框和半透明的深色背景。"
L.MACROS_SMARTBUFF_KEY = "按键标签"
L.MACROS_SMARTBUFF_KEY_DESC = "在按钮的图标上显示放有智能增益宏的动作按钮的按键。“按键文字”的“简短按键文字”"
    .. "也会将它缩短。"
L.MACROS_SMARTBUFF_DISMISS = "隐藏时长"
L.MACROS_SMARTBUFF_DISMISS_DESC = "右键点击按钮后，按钮所显示的增益隐藏多长时间。宏仍会施放它。"
L.MACROS_SMARTBUFF_DISMISS_RELOAD = "直到重载界面" -- Dismiss For's last step
L.MACROS_SMARTBUFF_DISMISS_HINT_RELOAD = "<右键点击以隐藏此增益，直到重载界面>"
L.MACROS_SMARTBUFF_DISMISS_HINT = { "<右键点击以隐藏此增益%d分钟>" } -- on the button's tooltip
L.MACROS_SMARTBUFF_YOU = "你"
L.MACROS_SMARTBUFF_TARGET = "你的目标"
L.MACROS_SMARTBUFF_HAS = "%s已经有%s" -- the target, then the buff
L.MACROS_SMARTBUFF_HAS_SELF = "%s已经有%s，改为对你施放"
L.MACROS_SMARTBUFF_HAS_ALL = "%s已经有你能给予的所有增益"
L.MACROS_SMARTBUFF_HAS_ALL_SELF = "%s已经有你能给予的所有增益，改为对你施放"
L.MACROS_SMARTBUFF_CANT = "%s无法获得增益"
L.MACROS_SMARTBUFF_CANT_SELF = "%s无法获得增益，改为对你施放"
L.MACROS_SMARTBUFF_NOTHING = "你已经拥有你能拥有的所有增益"
L.MACROS_SMARTBUFF_HAS_GROUP = "%s已经有%s，改为对你的队伍施放"
L.MACROS_SMARTBUFF_HAS_ALL_GROUP = "%s已经有你能给予的所有增益，改为对你的队伍施放"
L.MACROS_SMARTBUFF_CANT_GROUP = "%s无法获得增益，改为对你的队伍施放"
L.MACROS_SMARTBUFF_NOTHING_GROUP = "你附近的队友都不需要你的增益"
L.MACROS_SMARTBUFF_COMMAND = "显示“智能增益”如何判断你的友方目标（或你自己）：你的每种增益、对方已有哪些，以及它会"
    .. "施放什么"
L.MACROS_SMARTBUFF_STALE = "战斗中“智能增益”无法更改"
L.MACROS_SMARTBUFF_PICKUP = "智能增益宏"
L.MACROS_SMARTBUFF_PICKUP_DESC = "把“智能增益”宏放到你的光标上，以便拖到动作条上。"
-- Health and Mana
L.MACROS_RESTORE = "生命与法力"
L.MACROS_RESTORE_DESC = "保留“生命”和“法力”两个宏，使用背包里适合你等级的最好的“治疗石”、法力宝石、"
    .. "药水、食物或饮料。"
-- MACROS_RESTORE_HEALTH_MACRO and MACROS_RESTORE_MANA_MACRO, the macros' own names, are left to
-- enUS (at most 16 letters).
L.MACROS_RESTORE_HEALTH = "生命宏"
L.MACROS_RESTORE_HEALTH_DESC = "保留“生命”宏：战斗中先用“治疗石”，再用治疗药水；战斗外用食物。"
L.MACROS_RESTORE_MANA = "法力宏"
L.MACROS_RESTORE_MANA_DESC = "保留“法力”宏：战斗中先用法力宝石，再用法力药水；战斗外用饮料。"
    .. "没有法力的角色不会使用任何物品。"
L.MACROS_RESTORE_STONES = "优先治疗石和法力宝石"
L.MACROS_RESTORE_STONES_DESC = "战斗中先用“治疗石”或法力宝石，再用药水。关闭时只用药水。"
L.MACROS_RESTORE_SEQUENCE = "宝石之后用药水"
L.MACROS_RESTORE_SEQUENCE_DESC = "战斗中按一次使用“治疗石”或法力宝石，下一次使用药水，"
    .. "宝石用掉后按钮显示药水。关闭时每次按下都先尝试宝石，按钮一直显示它。"
L.MACROS_RESTORE_CONJURED = "优先魔法制造的食物"
L.MACROS_RESTORE_CONJURED_DESC = "战斗外先用法师制造的食物或水，再用购买或烹饪的食物和饮料。"
    .. "关闭时使用恢复最多的。"
L.MACROS_RESTORE_CONJURE = "用完时制造"
L.MACROS_RESTORE_CONJURE_DESC = "战斗外，背包里没有可吃或可喝的东西时，用你会的最高等级制造食物或水，"
    .. "下次按下时再吃或喝。"
L.MACROS_RESTORE_HEALTH_PICKUP_DESC = "把“生命”宏放到你的光标上，以便拖到动作条上。"
L.MACROS_RESTORE_MANA_PICKUP_DESC = "把“法力”宏放到你的光标上，以便拖到动作条上。"
-- Food Buff
L.MACROS_FOODBUFF = "食物增益"
L.MACROS_FOODBUFF_DESC = "保留一个宏，吃掉背包里最好的增益食物：进食10秒后获得增益效果。升级期间，该增益"
    .. "还会提供更多经验值。"
-- MACROS_FOODBUFF_MACRO, the macro's own name, is left to enUS (at most 16 letters).
L.MACROS_FOODBUFF_REMINDER_DESC = "在战斗外、你没有该食物的增益时，显示一个吃掉这种食物的按钮。"
L.MACROS_FOODBUFF_LEVELING = "仅在升级时"
L.MACROS_FOODBUFF_LEVELING_DESC = "在最高等级时隐藏按钮，此时增益的额外经验值没有作用。"
L.MACROS_FOODBUFF_BUTTON = "食物增益按钮"
L.MACROS_FOODBUFF_PICKUP = "食物增益宏"
L.MACROS_FOODBUFF_PICKUP_DESC = "把“食物增益”宏放到你的光标上，以便拖到动作条上。"
-- Sleeping Bag
L.MACROS_SLEEPINGBAG = "睡袋"
L.MACROS_SLEEPINGBAG_DESC = "在战斗外、你升级期间且没有睡袋的额外经验值时，显示一个铺开睡袋的按钮。"
    .. "在睡袋里休息一分钟即可获得。"
L.MACROS_SLEEPINGBAG_STACKS = "直到充分休息"
L.MACROS_SLEEPINGBAG_STACKS_DESC = "一直显示按钮，直到额外经验值叠加到3层，而不只是在没有时显示。"
L.MACROS_SLEEPINGBAG_BUTTON = "睡袋按钮"

-- Professions
L.PROFESSIONS_DESC = "在专业窗口中添加：按技能提升几率着色的配方、剩余的技能提升次数、显示变色等级的条、"
    .. "制作成本和利润，以及你尚未学会的配方。"
L.PROFESSIONS_NO_PRICES = "“制作成本”需要“拍卖行”的“拍卖价格”。"
L.PROFESSIONS_NO_PRICES_DESC = "没有拍卖价格时，“制作成本”只计算商人的售价和收购价，因此大多数总计会显示“无价格”，"
    .. "大多数配方也不显示利润。"
-- Recipe Colors
L.PROFESSIONS_COLORS = "配方颜色"
L.PROFESSIONS_COLORS_DESC = "在配方列表中按技能提升几率为配方着色：橙色必定提升，黄色通常提升，绿色有时提升，灰色"
    .. "不再提升。"
L.PROFESSIONS_HIGHLIGHT = "高亮行着色"
L.PROFESSIONS_HIGHLIGHT_DESC = "让配方的选中高亮和鼠标指向高亮与其名字颜色一致。"
L.PROFESSIONS_GRAY = "灰显已练满的配方"
L.PROFESSIONS_GRAY_DESC = "用灰色显示你已学会但不能再提升技能的配方。"
-- Skill-Ups Left
L.PROFESSIONS_SKILLUPS = "剩余技能提升"
L.PROFESSIONS_SKILLUPS_DESC = "显示你已学会的每个配方还能提升技能多久：在其所在行显示一个数字，并在所选配方的名字"
    .. "下方显示一行。"
L.PROFESSIONS_POINTS = "配方列表中的技能提升"
L.PROFESSIONS_POINTS_DESC = "在每个仍能提升技能的配方末尾显示一个数字：剩余的技能提升次数，或它变灰时的技能等级。"
L.PROFESSIONS_POINTS_LEFT = "剩余次数"
L.PROFESSIONS_POINTS_GRAY = "变灰等级"
L.PROFESSIONS_POINTS_OFF = "关闭"
L.PROFESSIONS_DETAIL = "所选配方的技能提升"
L.PROFESSIONS_DETAIL_DESC = "在所选配方的名字下方，显示它停止提升技能时的技能等级，以及还剩多少次。显示“技能条”的"
    .. "条时，由它代替这一行。"
L.PROFESSIONS_DETAIL_UNTIL = "技能提升至%d" -- the skill a recipe turns gray at
L.PROFESSIONS_DETAIL_MORE = "技能提升至%d %s" -- the skill, then PROFESSIONS_DETAIL_LEFT in gray
L.PROFESSIONS_DETAIL_LEFT = "（还剩%d次）"
L.PROFESSIONS_DETAIL_DONE = "不再提升技能（%d时变灰）"
-- Skill Bar
L.PROFESSIONS_BAR = "技能条"
L.PROFESSIONS_BAR_DESC = "在所选配方的名字下方显示一条，标出它变黄、变绿和变灰的技能等级，并标出你的技能。"
L.PROFESSIONS_BAR_STYLE = "显示为"
L.PROFESSIONS_BAR_STYLE_DESC = "技能条，或只显示它的彩色数字：每种颜色开始的技能等级，或距离每种颜色还差的技能点。"
L.PROFESSIONS_BAR_STYLE_BAR = "技能条"
L.PROFESSIONS_BAR_STYLE_LEVELS = "数字：技能等级"
L.PROFESSIONS_BAR_STYLE_LEFT = "数字：剩余点数"
L.PROFESSIONS_BAR_LEVELS = "条上显示等级"
L.PROFESSIONS_BAR_LEVELS_DESC = "在条上写出每种颜色开始的技能等级。无论是否开启，指向条时都会列出它们。"
L.PROFESSIONS_BAR_ESTIMATE = "“技能条”的等级是估计值。"
L.PROFESSIONS_BAR_ESTIMATE_DESC = "游戏的配方信息只给出配方变灰的等级。黄色等级来自游戏的数据表，绿色则像经典旧世"
    .. "那样取两者的中间值。等级与游戏所显示颜色不符的配方不显示技能条。"
L.PROFESSIONS_BAR_YELLOW = "黄色"
L.PROFESSIONS_BAR_GREEN = "绿色"
L.PROFESSIONS_BAR_GRAY = "灰色"
L.PROFESSIONS_BAR_SKILL = "你的技能"
L.PROFESSIONS_BAR_NOTE = "黄色和灰色来自游戏数据；绿色取两者中间。"
-- Unlearned Recipes
L.PROFESSIONS_UNLEARNED = "未学习的配方"
L.PROFESSIONS_UNLEARNED_DESC = "在配方列表中列出你尚未学会的配方，并显示每个所需的技能和教授它的配方物品。"
-- Shown where the client lacks Blizzard's own strings for these.
L.PROFESSIONS_UNLEARNED_MENU = "未学习"
L.PROFESSIONS_UNLEARNED_SOURCES = "来源"
L.PROFESSIONS_UNLEARNED_LEARNED_DESC = "在配方列表中列出你已学会的配方。开启“显示未学习”时关闭此项，即可只看你尚未学会"
    .. "的配方。列表的“过滤器”菜单中也有同样的复选框。"
L.PROFESSIONS_UNLEARNED_SHOW_DESC = "在配方列表中列出你尚未学会的配方，每个都放在你已学会配方的对应分类中。列表的"
    .. "“过滤器”菜单中也有同样的复选框。"
L.PROFESSIONS_UNLEARNED_ITEMS = "配方物品"
L.PROFESSIONS_UNLEARNED_ITEMS_DESC = "由配方物品（设计图、图样、配方）教授的配方。"
L.PROFESSIONS_UNLEARNED_OTHERS = "训练师及其他"
L.PROFESSIONS_UNLEARNED_OTHERS_DESC = "不由配方物品教授的配方：来自训练师等。"
L.PROFESSIONS_UNLEARNED_WHEN = "可学习"
L.PROFESSIONS_UNLEARNED_NOW = "现在"
L.PROFESSIONS_UNLEARNED_NOW_DESC = "你的技能已足够学习的配方。"
L.PROFESSIONS_UNLEARNED_SOON = "很快"
L.PROFESSIONS_UNLEARNED_SOON_DESC = "你的技能还差几点的配方。"
L.PROFESSIONS_UNLEARNED_UNKNOWN = "未知"
L.PROFESSIONS_UNLEARNED_UNKNOWN_DESC = "所需技能尚不明确的配方：大多是训练师的配方，要等你打开教授它们的训练师后才能知道。"
L.PROFESSIONS_UNLEARNED_WITHIN = "“很快”的范围"
L.PROFESSIONS_UNLEARNED_WITHIN_DESC = "配方所需技能比你高多少点以内，仍算作很快可学。"
L.PROFESSIONS_UNLEARNED_LATER = "稍后"
L.PROFESSIONS_UNLEARNED_LATER_DESC = "距离学会还差较多技能点，或所需技能点超过当前专业等级上限的配方。"
L.PROFESSIONS_UNLEARNED_BAGS = "背包中的配方"
L.PROFESSIONS_UNLEARNED_BAGS_DESC = "只显示你正携带其配方物品的配方。"
L.PROFESSIONS_UNLEARNED_LIMITS = "“未学习的配方”会在你打开训练师时得知训练师配方所需的技能。"
L.PROFESSIONS_UNLEARNED_LIMITS_DESC = "游戏的数据表给出了配方物品所需的技能，但没有给出训练师要求的技能。后者会从你打开"
    .. "的每个专业训练师处得知，并为整个账号记住；在此之前，该配方列在“未知”下。"
L.PROFESSIONS_UNLEARNED_TAUGHT = "学习自：%s" -- the item, with what follows it
L.PROFESSIONS_UNLEARNED_OWNED = "%s |cff20ff20（在你的背包中）|r" -- the item's name
L.PROFESSIONS_UNLEARNED_PRICED = "%s  %s" -- the item, its auction price
L.PROFESSIONS_UNLEARNED_TIPS = "获取途径"
L.PROFESSIONS_UNLEARNED_TIPS_DESC = "在配方列表中未学会配方的鼠标提示里显示它的来源：教授它的配方物品，或它的训练师。"
L.PROFESSIONS_UNLEARNED_VENDORS = "商人、掉落和任务"
L.PROFESSIONS_UNLEARNED_VENDORS_DESC = "加上出售其配方物品的商人（你的阵营和最近的优先），附带区域和坐标，"
    .. "以及掉落它的来源和给予它的任务。按住Ctrl点击配方的“学习自”一行，可在最近的商人处设置地图标记。"
L.PROFESSIONS_SOURCE_VENDOR = "商人：%s" -- an NPC's name
L.PROFESSIONS_SOURCE_DROP = "掉落自：%s" -- a creature's name
L.PROFESSIONS_SOURCE_FOUND = "可见于：%s" -- an object's or a container item's name
L.PROFESSIONS_SOURCE_QUEST = "任务：%s" -- a quest's name
L.PROFESSIONS_SOURCE_MORE = { "以及另外%d个" } -- after the sources listed
L.PROFESSIONS_SOURCE_PLACE = "%s (%d, %d)" -- a zone, then x and y on its map
L.PROFESSIONS_SOURCE_TRAINER = "训练师" -- after Learned From
L.PROFESSIONS_SOURCE_NO_PIN_HERE = "游戏不允许在该商人所在的地图上设置地图标记。"
L.PROFESSIONS_SOURCE_NO_PINS = "此客户端无法设置地图标记。"
-- Crafting Costs
L.PROFESSIONS_CRAFTING = "制作成本"
L.PROFESSIONS_CRAFTING_DESC = "为所选配方显示总成本、价值和扣除拍卖行手续费后的预计利润，以及所用最旧价格的时间。"
L.PROFESSIONS_CRAFTING_ROWS = "配方列表中的利润"
L.PROFESSIONS_CRAFTING_ROWS_DESC = "在配方列表中每个配方所在行的右侧显示其预计利润，盈利为绿色，亏损为红色。不产出物品的"
    .. "附魔不显示。"
L.PROFESSIONS_CRAFTING_SORT = "配方列表排序"
L.PROFESSIONS_CRAFTING_SORT_DESC = "将配方列表每个分类按预计利润（从高到低）或总成本（从低到高）排序，"
    .. "并在每行显示该数值。也可以按种类排序：效果相同的配方排在一起，最强的在前。"
L.PROFESSIONS_CRAFTING_SORT_DEFAULT = "默认"
L.PROFESSIONS_CRAFTING_SORT_KIND = "种类"
L.PROFESSIONS_CRAFTING_FLAT = "不分类"
L.PROFESSIONS_CRAFTING_FLAT_DESC = "把所有配方排在一个列表中，不分类，收藏的配方也排在其中，这样最好的排在最上面。"
    .. "筛选菜单中也有此选项。"
L.PROFESSIONS_OUTDATED = "隐藏过时的等级"
L.PROFESSIONS_OUTDATED_DESC = "当你已学会某个配方更强的等级时，隐藏不能再提升技能的旧等级。"
    .. "药水和药剂不算彼此的等级，收藏的配方总会显示。筛选菜单中也有此选项。"
L.PROFESSIONS_OUTDATED_COUNT = "隐藏过时的等级（%d）"
L.PROFESSIONS_CRAFTING_TOOLTIP = "配方上的制作成本"
L.PROFESSIONS_CRAFTING_TOOLTIP_DESC = "在学习之前，于设计图、图样或配方的提示信息中显示制作该配方的成本：与专业窗口中的"
    .. "总成本相同。"
L.PROFESSIONS_CRAFTING_SELL = "出售渠道"
L.PROFESSIONS_CRAFTING_SELL_DESC = "价值和预计利润按在哪里出售制作的物品来计算。“较高价格”取出价更高的一方。"
L.PROFESSIONS_CRAFTING_SELL_AUCTION = "拍卖行"
L.PROFESSIONS_CRAFTING_SELL_VENDOR = "商人"
L.PROFESSIONS_CRAFTING_SELL_BEST = "较高价格"
L.PROFESSIONS_CRAFT_VENDOR_VALUE = "商人价值"
L.PROFESSIONS_CRAFTING_WRITS = "完成工匠文书的成本"
L.PROFESSIONS_CRAFTING_WRITS_DESC = "在工匠文书的提示信息中显示其所需物品的制作成本，以及在拍卖行购买的价格。"
L.PROFESSIONS_WRIT_BUY = "购买成本"
L.PROFESSIONS_WRIT_COUNT = "%d个"
L.PROFESSIONS_CRAFT_NO_PRICE = "无价格"
L.PROFESSIONS_CRAFT_EACH = "%s  %s" -- coins, then a gray note
L.PROFESSIONS_CRAFT_COST = "总成本"
L.PROFESSIONS_CRAFT_TOOLTIP = "制作成本"
L.PROFESSIONS_CRAFT_PARTIAL = "并非所有材料都有价格"
L.PROFESSIONS_CRAFT_VALUE = "价值"
L.PROFESSIONS_CRAFT_VALUE_COUNT = "价值 x%s" -- how many the recipe makes
L.PROFESSIONS_CRAFT_RANGE = "%d-%d" -- fewest and most the recipe makes
L.PROFESSIONS_CRAFT_VENDOR = "商人"
L.PROFESSIONS_CRAFT_PROFIT = "预计利润"
L.PROFESSIONS_CRAFT_AGE = "最旧价格"

-- SpellRanks
L.SPELLRANKS_TITLE = "法术等级"
L.SPELLRANKS_PART_SCAN = "扫描法术书" -- its row on the Profiler page
L.SPELLRANKS_DESC = "标记动作条上那些你已学会更高等级的法术，并在其提示信息中注明最高等级。/fpp ranks可列出它们。"
L.SPELLRANKS_STYLE = "标记样式"
L.SPELLRANKS_STYLE_DESC = "如何标记法术等级过时的动作按钮。"
L.SPELLRANKS_STYLE_BADGE = "警告标志"
L.SPELLRANKS_STYLE_TINT = "红色色调"
L.SPELLRANKS_CORNER_DESC = "警告标志显示在动作按钮的哪个角落。"
L.SPELLRANKS_SIZE = "标志大小"
L.SPELLRANKS_TOOLTIP = "提示信息"
L.SPELLRANKS_TOOLTIP_DESC = "在有更高等级的法术的提示信息中加入你已学会的最高等级。"
L.SPELLRANKS_REPLACE = "动作条上的最高等级"
L.SPELLRANKS_REPLACE_DESC = "学会法术时，把动作条上所有较低等级替换为你已学会的最高等级。不包括宏。"
L.SPELLRANKS_REPLACED = { -- count
    "已把%d个法术的最高等级放到你的动作条上。",
}
L.SPELLRANKS_CHAT_DESC = "学会新法术或升级后，在聊天中提示动作条上有多少法术有更高等级，以及“动作条上的最高等级”替换了多少。"
L.SPELLRANKS_BEST = "已学会更高等级："
L.SPELLRANKS_BEST_RANK = "等级 %d" -- the best rank known
L.SPELLRANKS_FOUND = { -- count
    "动作条上有%d个法术有更高等级。/fpp ranks可列出它们。",
}
L.SPELLRANKS_COMMAND = "列出动作条上有更高等级的法术"
L.SPELLRANKS_OFF = "“法术等级”已关闭。"
L.SPELLRANKS_NONE = "你动作条上的每个法术都已是最高等级。"
L.SPELLRANKS_LINE = "动作条%d，栏位%d：%s为等级%d，已学会等级%d。" -- bar, slot, spell link, ranks

-- Trainers
L.TRAINERS_TITLE = "训练师"
L.TRAINERS_DESC = "在法术书旁查看训练师所教的职业法术，并用一个按钮学习训练师能教你的全部技能。"

-- TrainAll
L.TRAINALL_TITLE = "全部训练"
L.TRAINALL_DESC = "在训练师窗口中加入“全部训练”按钮，学习所有你能学且负担得起的技能。新的专业留给你自己选择。"
L.TRAINALL_BUTTON = "全部训练"
L.TRAINALL_TOOLTIP = { "学习%d项技能，花费%s。" } -- count, money
L.TRAINALL_NOTHING = "这里没有你能学且负担得起的技能。"

-- BuffTimers
L.BUFFTIMERS_TITLE = "增益计时"
L.BUFFTIMERS_DESC = "以时钟形式（例如1:23）显示增益和负面效果的剩余时间，而不是“2分”这样取整的分钟数。它还可以"
    .. "按剩余时间排序你的增益，并把追踪类增益移出增益栏。"
L.BUFFTIMERS_NOTICE = "战斗中可能会改为显示暴雪自己的计时。" -- a gray row atop the module
L.BUFFTIMERS_NOTICE_DESC = "战斗中游戏可能会对插件隐藏光环的时间。此时会显示暴雪取整的计时，直到能再次读取为止。"
L.BUFFTIMERS_BLIZZARD_OFF = "游戏的增益持续时间已关闭。" -- a gray row atop the module, with a button
L.BUFFTIMERS_BLIZZARD_OFF_DESC = "增益和负面效果下方不显示时间，我们的也不例外。"
L.BUFFTIMERS_LIMIT = "显示时钟"
L.BUFFTIMERS_LIMIT_DESC = "哪些光环显示时钟。更长的保留暴雪的计时。"
L.BUFFTIMERS_LIMIT_1M = "1分钟以下"
L.BUFFTIMERS_LIMIT_10M = "10分钟以下"
L.BUFFTIMERS_LIMIT_1H = "1小时以下"
L.BUFFTIMERS_LIMIT_ALL = "总是"
L.BUFFTIMERS_SORT = "增益排序"
L.BUFFTIMERS_SORT_DESC = "按剩余时间排列你的增益，让最先结束的位于一端，永不结束的位于另一端。在垂直的增益栏中，"
    .. "左侧即顶部。"
L.BUFFTIMERS_SORT_OFF = "关闭"
L.BUFFTIMERS_SORT_LEFT = "最短的在左"
L.BUFFTIMERS_SORT_RIGHT = "最短的在右"
L.BUFFTIMERS_SORT_NOTICE = "战斗中增益可能会恢复暴雪的顺序。" -- a gray row atop the module
L.BUFFTIMERS_SORT_NOTICE_DESC = "战斗中游戏可能会对插件隐藏增益的时间。此时获得或失去增益会使你的增益恢复暴雪的"
    .. "顺序，直到能再次读取时间为止。"
L.BUFFTIMERS_HIDE_TRACKING = "隐藏追踪增益"
L.BUFFTIMERS_HIDE_TRACKING_DESC = "不在增益栏中显示小地图追踪（例如寻找草药和寻找矿物）。追踪仍然有效，可在小地图的"
    .. "追踪菜单中更改。"
L.BUFFTIMERS_HIDE_NOTICE = "战斗中追踪增益可能会再次显示。" -- a gray row atop the module
L.BUFFTIMERS_HIDE_NOTICE_DESC = "战斗中游戏可能会对插件隐藏哪个增益是哪个。此时获得或失去增益会显示追踪增益，直到"
    .. "能再次读取为止。"

-- XPRepBars (its parts are XPBarText and RepBarText, below)
L.XPREPBARS_TITLE = "经验条和声望条"
L.XPREPBARS_DESC = "在经验条和声望条上始终显示你的经验值和声望，并在各自的文字和提示信息中显示更多内容。"

-- XPBarText
L.XPBARTEXT_TITLE = "经验条文字"
L.XPBARTEXT_DESC = "在经验条上始终显示你的经验值，包括百分比、休息奖励经验值，以及任务将给予的经验值；交付"
    .. "任务就能升级时显示为绿色。"
L.XPBARTEXT_ALWAYS = "总是显示文字"
L.XPBARTEXT_ALWAYS_DESC = "始终显示文字。关闭后，像暴雪默认那样只在鼠标指向经验条时显示。"
L.XPBARTEXT_PERCENT = "百分比"
L.XPBARTEXT_PERCENT_DESC = "以升到下一级所需经验值为基准，用百分比显示当前进度、休息奖励经验值和任务经验值。"
L.XPBARTEXT_RESTED = "休息奖励经验值"
L.XPBARTEXT_RESTED_DESC = "显示剩余的休息奖励经验值。"
L.XPBARTEXT_QUESTS = "任务经验值"
L.XPBARTEXT_QUESTS_DESC = "显示任务日志中的任务给予的经验值：只算可以交付的，或全部。"
L.XPBARTEXT_QUESTS_COMPLETE = "可以交付的"
L.XPBARTEXT_QUESTS_ALL = "所有任务"
L.XPBARTEXT_QUESTS_OFF = "关闭"
L.XPBARTEXT_QUEST_COLOR = "任务可升级时显示绿色"
L.XPBARTEXT_QUEST_COLOR_DESC = "交付这些任务就能升级时，以绿色显示任务经验值文字。"
L.XPBARTEXT_RATE = "每小时经验值"
L.XPBARTEXT_RATE_DESC = "在你游戏一分钟并获得一些经验值后，显示登录以来的每小时经验值，以及按此速度升级所需的时间。"
L.XPBARTEXT_QUEST_BAR = "在经验条显示可交付任务的经验值"
L.XPBARTEXT_QUEST_BAR_DESC = "像显示休息奖励经验值那样，在你的经验值之后用绿色继续填充可交付任务的经验值。"
L.XPBARTEXT_TOOLTIP = "提示信息"
L.XPBARTEXT_TOOLTIP_DESC = "在经验条的提示信息中加入升级所需的经验值、休息奖励经验值、任务经验值，以及登录以来的"
    .. "每小时经验值和升级所需时间。"
L.XPBARTEXT_TIP_LEFT = "升级还需："
L.XPBARTEXT_TIP_RESTED = "休息奖励经验值："
L.XPBARTEXT_TIP_READY = "可交付任务："
L.XPBARTEXT_TIP_ALL = "所有任务："
L.XPBARTEXT_TIP_RATE = "每小时经验值："
L.XPBARTEXT_TIP_TIME = "升级所需时间："
L.XPBARTEXT_XP = "经验值：%s / %s" -- current, needed for the level
L.XPBARTEXT_WITH_PERCENT = "%s（%d%%）" -- the XP text, its percent
L.XPBARTEXT_AMOUNT = "%s（%d%%）" -- an amount of XP, as a percent of the level
L.XPBARTEXT_RESTED_TEXT = "休息奖励：%s"
L.XPBARTEXT_QUESTS_TEXT = "任务：%s"
L.XPBARTEXT_RATE_TEXT = "%s/小时（%s后升级）" -- XP per hour, time to level as a clock

-- RepBarText
L.REPBARTEXT_TITLE = "声望条文字"
L.REPBARTEXT_DESC = "在声望条上始终显示你的声望，包括百分比和关系。其提示信息会加入距下一级关系还需多少，以及"
    .. "登录以来获得的声望。"
L.REPBARTEXT_ALWAYS = "总是显示文字"
L.REPBARTEXT_ALWAYS_DESC = "始终显示文字。关闭后，只在鼠标指向声望条时显示。"
L.REPBARTEXT_PERCENT = "百分比"
L.REPBARTEXT_PERCENT_DESC = "显示你在当前关系中的进度。"
L.REPBARTEXT_STANDING = "关系"
L.REPBARTEXT_STANDING_DESC = "在阵营名称后显示你的关系，例如友善。"
L.REPBARTEXT_RATE = "每小时声望"
L.REPBARTEXT_RATE_DESC = "显示登录以来的每小时声望，以及按此速度达到下一级关系所需的时间。"
L.REPBARTEXT_TOOLTIP = "提示信息"
L.REPBARTEXT_TOOLTIP_DESC = "为声望条加上提示信息，显示你的关系、距下一级关系还需的声望，以及登录以来获得的声望和速度。"
L.REPBARTEXT_AUTO_WATCH = "追踪获得声望的阵营"
L.REPBARTEXT_AUTO_WATCH_DESC = "你获得某个阵营的声望时，让声望条改为显示该阵营。声望窗口中位于已折叠标题下的阵营不会被发现。"
L.REPBARTEXT_CLICK = "点击打开声望"
L.REPBARTEXT_CLICK_DESC = "点击声望条，打开角色窗口的声望标签页并定位到它显示的阵营。战斗中无效。"
L.REPBARTEXT_NAME_STANDING ="%s（%s）" -- the faction, your standing
L.REPBARTEXT_REP = "%s：%s / %s" -- the faction (and standing), reputation into it, what it needs
L.REPBARTEXT_WITH_PERCENT = "%s（%d%%）" -- the reputation text, its percent
L.REPBARTEXT_AMOUNT = "%s（%d%%）" -- an amount of reputation, as a percent of the standing
L.REPBARTEXT_RATE_TEXT = "%s/小时（%s后达到%s）" -- reputation per hour, time as a clock, the next standing
L.REPBARTEXT_TIP_STANDING = "关系："
L.REPBARTEXT_TIP_LEFT = "距离%s：" -- the next standing
L.REPBARTEXT_TIP_SESSION = "本次登录："
L.REPBARTEXT_TIP_RATE = "每小时声望："
L.REPBARTEXT_TIP_TIME = "达到%s所需时间：" -- the next standing

-- TrainerSpells
L.TRAINERSPELLS_TITLE = "训练师法术"
L.TRAINERSPELLS_DESC = "在法术书旁的面板中显示训练师所教的职业法术：现在可学的、更高等级才能学的和已经学会的，"
    .. "并附上每个法术的等级和价格。"
L.TRAINERSPELLS_AVAILABLE = "现在可学"
L.TRAINERSPELLS_AVAILABLE_DESC = "列出现在可以学习的法术，以及它们的总价。"
L.TRAINERSPELLS_UPCOMING = "以后等级"
L.TRAINERSPELLS_UPCOMING_DESC = "列出更高等级才能学习的法术，按各自所需的等级分组。"
L.TRAINERSPELLS_KNOWN = "已学会"
L.TRAINERSPELLS_KNOWN_DESC = "列出你已经学会的法术。"
L.TRAINERSPELLS_OUTRANKED = "被取代的等级"
L.TRAINERSPELLS_OUTRANKED_DESC = "列出你已学会更高等级的法术的低等级。"
L.TRAINERSPELLS_LEVEL = "等级%d"
L.TRAINERSPELLS_QUEST = "任务" -- in place of a cost: a quest teaches the spell
L.TRAINERSPELLS_EMPTY = "现在没有可学的法术。"
L.TRAINERSPELLS_TOGGLE_DESC = "显示或隐藏训练师所教的职业法术列表。"
L.TRAINERSPELLS_NOTICE_COSTS = "拜访过职业训练师后才会显示价格。"
L.TRAINERSPELLS_NOTICE_COSTS_DESC = "价格是训练师上次的要价，已包含你的声望折扣。猎人宠物训练师的技能不会列出。"
L.TRAINERSPELLS_NOTICE_WHATSTRAINING = "What's Training显示的是同样的法术。" -- an addon's name
L.TRAINERSPELLS_NOTICE_WHATSTRAINING_DESC = "两者都列出训练师所教的法术，只需开启其中一个。"
