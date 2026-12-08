local _, ns = ...
local L = ns.NewLocale("zhTW")
if not L then
    return
end

-- CharacterWindow
L.CHARACTERWINDOW_TITLE = "角色視窗"
L.CHARACTERWINDOW_DESC = "整理角色視窗：裝備、頭銜和寵物改為側邊分頁，屬性從最上方開始，"
    .. "以職業顏色顯示你的等級和名字，並在每件物品旁顯示耐久度條。"
L.CHARACTERWINDOW_SIDETABS = "側邊分頁"
L.CHARACTERWINDOW_SIDETABS_DESC = "將裝備、頭銜和寵物分頁移到視窗其他分頁旁，並移除頭像，讓屬性從最上方開始。"
L.CHARACTERWINDOW_COLORTITLE = "彩色標題"
L.CHARACTERWINDOW_COLORTITLE_DESC = "在視窗標題中，以金色顯示你的等級，後面接著以職業顏色顯示的名字，"
    .. "取代遊戲在視窗上方的等級那一行。"
L.CHARACTERWINDOW_TITLE_FORMAT = "%s %s" -- level, name
L.CHARACTERWINDOW_DURABILITY = "耐久度條"
L.CHARACTERWINDOW_DURABILITY_DESC = "在每件物品旁顯示一條小條，以綠色到紅色表示磨損程度，"
    .. "並選擇哪些物品要顯示。沒有耐久度的物品永遠不會顯示。"
L.CHARACTERWINDOW_DURABILITY_ALWAYS = "永遠"
L.CHARACTERWINDOW_DURABILITY_WORN = "僅限有磨損時"
L.CHARACTERWINDOW_DURABILITY_HALF = "低於50%"
L.CHARACTERWINDOW_DURABILITY_QUARTER = "低於25%"
L.CHARACTERWINDOW_DURABILITY_OFF = "關閉"
L.CHARACTERWINDOW_WEAPONSKILLS = "已裝備的武器技能"
L.CHARACTERWINDOW_WEAPONSKILLS_DESC = "在技能分頁中，將你已裝備之武器的武器技能條改為綠色，而不是藍色。"
L.CHARACTERWINDOW_SECTION_WINDOW = "視窗"
L.CHARACTERWINDOW_SECTION_ITEMS = "物品"
L.CHARACTERWINDOW_ITEMLEVEL = "已裝備物品等級"
L.CHARACTERWINDOW_ITEMLEVEL_DESC = "在每件物品的圖示上以其品質顏色顯示物品等級。"
L.CHARACTERWINDOW_ITEMLEVEL_SIZE = "物品等級大小"
L.CHARACTERWINDOW_ITEMLEVEL_SIZE_DESC = "物品等級文字的大小。"
L.CHARACTERWINDOW_ENCHANTS = "附魔標記"
L.CHARACTERWINDOW_ENCHANTS_DESC = "標示每件可附魔的物品：已附魔為綠色，未附魔為紅色。"
L.CHARACTERWINDOW_ENCHANT_MARK = "附"
L.CHARACTERWINDOW_INSPECT = "觀察視窗"
L.CHARACTERWINDOW_INSPECT_DESC = "在你觀察的玩家的物品上也顯示這些資訊。"
L.CHARACTERWINDOW_HITCAP = "命中上限"
L.CHARACTERWINDOW_HITCAP_DESC = "在「命中機率」的滑鼠提示中，依你職業的戰鬥方式，顯示你的命中距離對副本首領的命中上限還差多少。"
L.CHARACTERWINDOW_HITCAP_NOTICE = "只有在你有命中時才會顯示。"
L.CHARACTERWINDOW_HITCAP_NOTICE_DESC = "遊戲只在命中機率大於零時才在屬性中列出它。上限是它的滑鼠提示給出的對副本首領的數值。"
L.CHARACTERWINDOW_HITCAP_MELEE = "近戰命中上限："
L.CHARACTERWINDOW_HITCAP_DUAL = "雙武器命中上限："
L.CHARACTERWINDOW_HITCAP_RANGED = "遠程命中上限："
L.CHARACTERWINDOW_HITCAP_SPELL = "法術命中上限："
L.CHARACTERWINDOW_HITCAP_SHORT = "還差%s"
L.CHARACTERWINDOW_HITCAP_CAPPED = "已達上限"
L.CHARACTERWINDOW_HITCAP_OVER = "（超出%s）"

-- Gear Warnings
L.GEARWARNINGS_TITLE = "裝備警告"
L.GEARWARNINGS_DESC = "在裝備出問題之前提醒你：裝備即將損壞時，以及彈藥或材料即將用完時。"

-- Durability Warning
L.DURABILITYWARNING_TITLE = "耐久度警告"
L.DURABILITYWARNING_DESC = "當你身上磨損最嚴重的裝備耐久度低於你選擇的數值時，以及裝備損壞時警告你，讓你及時修理。"
L.DURABILITYWARNING_THRESHOLD = "警告門檻"
L.DURABILITYWARNING_THRESHOLD_DESC = "當你穿著的物品耐久度低於這個數值時警告。"
L.DURABILITYWARNING_BROKEN = "損壞時警告"
L.DURABILITYWARNING_BROKEN_DESC = "當你穿著的物品損壞、不再提供屬性時，再警告一次。"
L.DURABILITYWARNING_ALERT = "畫面提示"
L.DURABILITYWARNING_ALERT_DESC = "在畫面中央以紅字顯示警告，也就是遊戲顯示「物品欄已滿。」的位置。"
L.DURABILITYWARNING_SOUND_DESC = "警告時播放音效。"
L.DURABILITYWARNING_CHAT_DESC = "在聊天中顯示哪件物品磨損以及剩餘多少。登入時已經磨損的裝備，"
    .. "在載入完成後只會顯示這一行。"
L.DURABILITYWARNING_LOW_ITEM = "%s的耐久度剩下%d%%。請盡快修理。" -- item link, percent
L.DURABILITYWARNING_LOW_GEAR = "你的裝備耐久度剩下%d%%。請盡快修理。" -- percent
L.DURABILITYWARNING_BROKEN_ITEM = "%s已損壞。修理後即可恢復其屬性。" -- item link
L.DURABILITYWARNING_BROKEN_GEAR = "你穿著的一件物品已損壞。修理後即可恢復其屬性。"
L.DURABILITYWARNING_ALERT_LOW = "你的裝備耐久度剩下%d%%" -- percent
L.DURABILITYWARNING_ALERT_BROKEN = "你穿著的一件物品已損壞"
L.DURABILITYWARNING_TEST = "預覽警告"
L.DURABILITYWARNING_TEST_BUTTON = "測試"
L.DURABILITYWARNING_TEST_DESC = "立即以所有已開啟的方式發出耐久度過低警告。"

-- Low Ammo Warning
L.LOWAMMOWARNING_TITLE = "彈藥不足警告"
L.LOWAMMOWARNING_DESC = "當彈藥欄裡的箭或子彈低於你選擇的數量時，以及用完時警告你，讓你及時補充。"
L.LOWAMMOWARNING_THRESHOLD = "警告門檻"
L.LOWAMMOWARNING_THRESHOLD_DESC = "當彈藥欄裡的彈藥（以所有背包合計）低於這個數量時警告。"
L.LOWAMMOWARNING_OUT = "用完時警告"
L.LOWAMMOWARNING_OUT_DESC = "當彈藥用完、遠程武器無法射擊時，再警告一次。"
L.LOWAMMOWARNING_ALERT = "畫面提示"
L.LOWAMMOWARNING_ALERT_DESC = "在畫面中央以紅字顯示警告，也就是遊戲顯示「物品欄已滿。」的位置。"
L.LOWAMMOWARNING_KEEP = "保持在畫面上"
L.LOWAMMOWARNING_KEEP_DESC = "彈藥不足時，在你補充之前一直在畫面上顯示剩餘數量。在編輯模式中擺放它。"
L.LOWAMMOWARNING_SOUND_DESC = "警告時播放音效。"
L.LOWAMMOWARNING_CHAT_DESC = "在聊天中顯示哪種彈藥不足以及剩餘多少。登入時彈藥已經不足的，"
    .. "在載入完成後只會顯示這一行。"
L.LOWAMMOWARNING_LOW_ITEM = { "%s：剩下%d發。請盡快補充。" } -- item link, count
L.LOWAMMOWARNING_LOW_AMMO = { "你的彈藥剩下%d發。請盡快補充。" } -- count
L.LOWAMMOWARNING_OUT_ITEM = "%s已用完。你的遠程武器無法射擊。" -- item link
L.LOWAMMOWARNING_OUT_AMMO = "彈藥已用完。你的遠程武器無法射擊。"
L.LOWAMMOWARNING_ALERT_LOW = { "彈藥不足：剩下%d發" } -- count
L.LOWAMMOWARNING_ALERT_OUT = "彈藥已用完"
L.LOWAMMOWARNING_TEST = "預覽警告"
L.LOWAMMOWARNING_TEST_BUTTON = "測試"
L.LOWAMMOWARNING_TEST_DESC = "立即以所有已開啟的方式發出彈藥不足警告。"

-- Low Reagents Warning
L.LOWREAGENTS_TITLE = "材料不足警告"
L.LOWREAGENTS_DESC = "當你已學會的法術所消耗的材料低於你選擇的數量時，以及用完時警告你，讓你及時補充。"
L.LOWREAGENTS_NOTICE = "只針對登入後你曾攜帶過的材料。"
L.LOWREAGENTS_NOTICE_DESC = "你從不攜帶其材料的法術（例如你不施放的儀式）不會發出警告。"
L.LOWREAGENTS_THRESHOLD = "警告門檻"
L.LOWREAGENTS_THRESHOLD_DESC = "當某種材料（以所有背包合計）低於這個數量時警告。"
L.LOWREAGENTS_OUT = "用完時警告"
L.LOWREAGENTS_OUT_DESC = "當某種材料用完、需要它的法術無法施放時，再警告一次。"
L.LOWREAGENTS_ALERT = "畫面提示"
L.LOWREAGENTS_ALERT_DESC = "在畫面中央以紅字顯示警告，也就是遊戲顯示「物品欄已滿。」的位置。"
L.LOWREAGENTS_SOUND_DESC = "警告時播放音效。"
L.LOWREAGENTS_CHAT_DESC = "在聊天中顯示哪種材料不足以及剩餘多少。登入時材料已經不足的，在載入完成後只會顯示這一行。"
L.LOWREAGENTS_LOW_ITEM = { "%s：剩餘%d個。" } -- item link, count
L.LOWREAGENTS_OUT_ITEM = "%s：已用完。" -- item link
L.LOWREAGENTS_ALERT_LOW = { "%s：剩餘%d個" } -- item name, count
L.LOWREAGENTS_ALERT_OUT = "%s：已用完" -- item name
L.LOWREAGENTS_REAGENT = "材料"
L.LOWREAGENTS_TEST = "預覽警告"
L.LOWREAGENTS_TEST_BUTTON = "測試"
L.LOWREAGENTS_TEST_DESC = "立即以所有已開啟的方式發出材料不足警告。"

-- Talent Planner
L.TALENTPLANNER_TITLE = "天賦規劃"
L.TALENTPLANNER_DESC = "在天賦視窗加入「規劃天賦」按鈕：依順序自由配置天賦，"
    .. "最多到你選擇之等級所擁有的點數，並在升級時依照規劃進行。"
L.TALENTPLANNER_GLOW = "標示下一個天賦"
L.TALENTPLANNER_GLOW_DESC = "當你有點數可用時，讓規劃中的下一個天賦發出金光。"
L.TALENTPLANNER_TOOLTIP = "提示資訊"
L.TALENTPLANNER_TOOLTIP_DESC = "在天賦的提示資訊中加入規劃在哪些等級點這個天賦。"
L.TALENTPLANNER_REMINDER = "升級提醒"
L.TALENTPLANNER_REMINDER_DESC = "獲得天賦點數時，在聊天中顯示規劃中的下一個天賦。"
-- talent, the rank this point takes it to, its most ranks
L.TALENTPLANNER_REMINDER_LINE = "有天賦點數可用。規劃中的下一個：%s（%d/%d）。"
L.TALENTPLANNER_PLAN = "規劃天賦"
L.TALENTPLANNER_DONE = "完成規劃"
L.TALENTPLANNER_PLAN_DESC = "配置天賦而不學習它們。每次點擊會依序在規劃中加入一點，讓你升級時照著點。"
    .. "規劃會儲存在此角色上。"
L.TALENTPLANNER_CLICK = "<點擊以加入一點>\n<右鍵點擊以移除一點>\n<按住Shift鍵可一次加入或移除所有等級>"
L.TALENTPLANNER_CLICK_MAXED = "<右鍵點擊以移除一點>\n<按住Shift鍵可一次移除所有等級>" -- at its highest rank
-- With the controller interface on, where there are no clicks
-- Each %s is a button as the player's controller shows it (Gamepad.Label): A, then Y
L.TALENTPLANNER_CLICK_PAD = "<按%s以加入一點>\n<按%s以移除一點>"
L.TALENTPLANNER_CLICK_PAD_MAXED = "<按%s以移除一點>" -- at its highest rank
L.TALENTPLANNER_PLANNED = "規劃等級："
L.TALENTPLANNER_POINTS = "已規劃點數：%d/%d" -- planned, points at the plan's level
L.TALENTPLANNER_MORE = "（此等級之後還有%d點）"
L.TALENTPLANNER_NEXT = "下一個：%s（等級%d）" -- talent name, level
L.TALENTPLANNER_COMPLETE = "天賦規劃已完成。"
L.TALENTPLANNER_ORDER = "天賦順序"
L.TALENTPLANNER_UPCOMING = "接下來的天賦"
L.TALENTPLANNER_LEVEL_ONE = "等級%d"
L.TALENTPLANNER_LEVEL_RANGE = "等級%d-%d" -- first and last level
L.TALENTPLANNER_MORE_LINES = "...以及其他%d個"
L.TALENTPLANNER_LEVEL = "等級"
L.TALENTPLANNER_LEVEL_DESC = "只規劃角色在這個等級時擁有的天賦點數。"
L.TALENTPLANNER_CLEAR = "清除"
L.TALENTPLANNER_CLEAR_DESC = "從規劃中移除所有點數。"
L.TALENTPLANNER_CLEAR_CONFIRM = "要清除你的天賦規劃嗎？"
L.TALENTPLANNER_RESET = "重置"
L.TALENTPLANNER_RESET_DESC = "從你已學會的天賦重新開始規劃。"
L.TALENTPLANNER_RESET_CONFIRM = "要從你已學會的天賦重新開始天賦規劃嗎？"
L.TALENTPLANNER_NO_POINTS = "等級%d時已沒有剩餘的天賦點數。"
L.TALENTPLANNER_MAXED = "這個天賦已達最高等級。"
L.TALENTPLANNER_TIER = "需要在%2$s投入%1$d點。" -- points, tab name
L.TALENTPLANNER_PREREQ = "需要%s達到最高等級。" -- talent names
L.TALENTPLANNER_NEEDED = "在這之後規劃的天賦需要這一點。"
L.TALENTPLANNER_PLAN_NAME = "規劃%d"
L.TALENTPLANNER_NEW = "新規劃"
L.TALENTPLANNER_NEW_PROMPT = "為新的天賦規劃命名。它會從你已學會的天賦開始。"
L.TALENTPLANNER_RENAME = "重新命名規劃"
L.TALENTPLANNER_RENAME_PROMPT = "重新命名這個天賦規劃："
L.TALENTPLANNER_SHARE = "分享規劃"
L.TALENTPLANNER_SHARE_PROMPT = "按Ctrl+C複製這個天賦規劃。同職業的任何角色都能以「匯入規劃」讀取它。"
L.TALENTPLANNER_IMPORT = "匯入規劃"
L.TALENTPLANNER_IMPORT_DESC = "貼上從Forever++分享的天賦規劃，或talentsforever.com、"
    .. "wowforevertalents.com的配點連結，作為新的規劃。"
L.TALENTPLANNER_IMPORT_PROMPT = "貼上分享的天賦規劃，或talentsforever.com、wowforevertalents.com的"
    .. "配點連結（Ctrl+V）："
L.TALENTPLANNER_IMPORT_BAD = "這不是分享的天賦規劃，也不是talentsforever.com或wowforevertalents.com的配點連結。"
L.TALENTPLANNER_IMPORT_CLASS = "這個天賦規劃屬於其他職業。"
L.TALENTPLANNER_IMPORT_INVALID = "這個天賦規劃與此天賦樹不符。"
-- The %s in these three is the site the link is from, such as talentsforever.com.
L.TALENTPLANNER_IMPORT_OLD = "這個連結來自較舊版本的%s。請在該網站開啟後重新複製連結。"
L.TALENTPLANNER_IMPORT_NEW = "這個連結來自比此版本Forever++能讀取的更新版本的%s。請更新Forever++後再匯入。"
L.TALENTPLANNER_IMPORT_TREE = "你的天賦樹與該連結在%s上製作時的天賦樹不同，因此無法確定點數的位置。"
L.TALENTPLANNER_IMPORT_RANK = "這個連結在某個天賦上投入的點數超過該天賦的等級上限。"
L.TALENTPLANNER_IMPORT_POINTS = "這個連結使用了%d點天賦點數，超過角色擁有的%d點。"
L.TALENTPLANNER_DELETE = "刪除規劃"
L.TALENTPLANNER_DELETE_CONFIRM = "要刪除這個天賦規劃嗎？"

-- Macros
L.SMARTMACROS_TITLE = "智慧巨集"
L.MACROS_DESC = "在你的通用巨集中保留會替你挑選合適增益、藥水、食物或飲料的巨集。"
L.MACROS_NOTICE = "戰鬥中無法變更巨集：戰鬥結束後才會更新。"
L.MACROS_NOTICE_DESC = "遊戲不允許插件在戰鬥中建立或變更巨集。戰鬥結束前，巨集會維持上一次的內容，"
    .. "若內容不符合你的新目標，它的按鈕會顯示警告。"
L.MACROS_FAILED = "無法建立%s巨集：%s" -- the macro's name, then why
L.MACROS_FULL_REASON = "已經沒有空間可以再建立通用巨集"
L.MACROS_MISSING = "%s巨集尚未建立"
L.MACROS_IN_COMBAT = "戰鬥中無法撿拾巨集。"
L.MACROS_PICKUP_BUTTON = "撿拾"
L.MACROS_SMARTBUFF = "智慧增益"
-- The macro's name, at most 16 letters. The same in every language: the module finds its macro
-- by this name, so another name would make a second one.
L.MACROS_SMARTBUFF_DESC = "保留一個巨集，為你的友方目標（沒有目標時則是你自己）施放他缺少的你的增益，"
    .. "並使用他能接受的最高等級。"
L.MACROS_SMARTBUFF_SECTION_GROUP = "隊伍" -- the header over Buff Your Group and Group Buffs
L.MACROS_SMARTBUFF_RECAST = "重新施放門檻"
L.MACROS_SMARTBUFF_RECAST_DESC = "剩餘時間少於這個比例的增益會被視為缺少，巨集會再次施放："
    .. "設為50%時，30分鐘的增益會在最後15分鐘內重新施放。"
L.MACROS_SMARTBUFF_RECAST_FORMAT = "%d%%"
L.MACROS_SMARTBUFF_NPCS = "增益NPC和寵物"
L.MACROS_SMARTBUFF_NPCS_DESC = "像對玩家一樣為選取的友方NPC或寵物施放增益。關閉時，它們不算作目標。"
L.MACROS_SMARTBUFF_TANKS = "坦克增益"
L.MACROS_SMARTBUFF_TANKS_DESC = "巨集增益你或你的隊伍時，只對坦克有用的增益（例如荊棘術）由誰獲得。"
    .. "坦克是以「設定角色類型」或作為「主坦克」標記的人。"
L.MACROS_SMARTBUFF_TANKS_OR_YOU = "坦克，沒有坦克時為你"
L.MACROS_SMARTBUFF_TANKS_AND_YOU = "坦克和你"
L.MACROS_SMARTBUFF_TANKS_YOU = "只有你"
L.MACROS_SMARTBUFF_TANKS_EVERYONE = "所有人"
L.MACROS_SMARTBUFF_PET = "召喚你的寵物"
L.MACROS_SMARTBUFF_PET_DESC = "在為你或隊伍施放增益之前，先把寵物或惡魔召回來，除非你是刻意解散牠，"
    .. "或正在坐騎上或飛行中。死亡的寵物會被復活，惡魔則召喚你上次召喚的那一隻，"
    .. "材料不足時召喚不需要材料的那一隻。"
L.MACROS_SMARTBUFF_COMBAT = "戰鬥中重新施放"
L.MACROS_SMARTBUFF_COMBAT_DESC = "如果戰鬥開始時沒有缺少的增益，戰鬥中按下會重新施放你那個可能在戰鬥中途"
    .. "消失的增益，例如戰鬥怒吼。即使它還在也會施放，因為戰鬥中巨集看不到你的增益。"
L.MACROS_SMARTBUFF_GROUP = "增益你的隊伍"
L.MACROS_SMARTBUFF_GROUP_DESC = "沒有可增益的友方目標時，巨集會先增益你，再增益隊伍或團隊中缺少你的增益"
    .. "且在施法範圍內的每位成員。"
L.MACROS_SMARTBUFF_WIDE = "群體增益"
L.MACROS_SMARTBUFF_WIDE_DESC = "當範圍內缺少某個增益的人數足夠且你有其材料時，施放它的群體版本。"
L.MACROS_SMARTBUFF_WIDE_MIN = "群體增益人數"
L.MACROS_SMARTBUFF_WIDE_MIN_DESC = "範圍內至少要有多少人缺少某個增益，才會施放它的群體版本。"
L.MACROS_SMARTBUFF_WIDE_MIN_FORMAT = { "%d名玩家" }
L.MACROS_SMARTBUFF_REMINDER = "提醒按鈕"
L.MACROS_SMARTBUFF_REMINDER_DESC = "有人缺少增益時，顯示一個按鈕，標示巨集接下來會施放的增益與對象。"
L.MACROS_SMARTBUFF_REMINDER_WHEN = "顯示時機"
L.MACROS_SMARTBUFF_REMINDER_WHEN_DESC = "總是顯示按鈕，或僅在隊伍或團隊中顯示，或僅在單人時顯示。"
L.MACROS_SMARTBUFF_REMINDER_ALWAYS = "總是"
L.MACROS_SMARTBUFF_REMINDER_GROUP = "組隊時"
L.MACROS_SMARTBUFF_REMINDER_SOLO = "單人時"
L.MACROS_SMARTBUFF_BACKGROUND = "背景"
L.MACROS_SMARTBUFF_BACKGROUND_DESC = "將按鈕繪製在框中，帶有細邊框與半透明的深色背景。"
L.MACROS_SMARTBUFF_KEY = "按鍵標籤"
L.MACROS_SMARTBUFF_KEY_DESC = "在按鈕的圖示上顯示放有智慧增益巨集的快捷按鈕的按鍵。「按鍵文字」的「簡短按鍵文字」"
    .. "也會將它縮短。"
L.MACROS_SMARTBUFF_DISMISS = "隱藏時長"
L.MACROS_SMARTBUFF_DISMISS_DESC = "右鍵點擊按鈕後，按鈕所顯示的增益隱藏多長時間。巨集仍會施放它。"
L.MACROS_SMARTBUFF_DISMISS_RELOAD = "直到重新載入" -- Dismiss For's last step
L.MACROS_SMARTBUFF_DISMISS_HINT_RELOAD = "<右鍵點擊以隱藏此增益，直到重新載入介面>"
L.MACROS_SMARTBUFF_DISMISS_HINT = { "<右鍵點擊以隱藏此增益%d分鐘>" } -- on the button's tooltip
L.MACROS_SMARTBUFF_YOU = "你"
L.MACROS_SMARTBUFF_TARGET = "你的目標"
L.MACROS_SMARTBUFF_HAS = "%s已經有%s" -- the target, then the buff
L.MACROS_SMARTBUFF_HAS_SELF = "%s已經有%s，改為對你施放"
L.MACROS_SMARTBUFF_HAS_ALL = "%s已經有你能給予的所有增益"
L.MACROS_SMARTBUFF_HAS_ALL_SELF = "%s已經有你能給予的所有增益，改為對你施放"
L.MACROS_SMARTBUFF_CANT = "無法對%s施放增益"
L.MACROS_SMARTBUFF_CANT_SELF = "無法對%s施放增益，改為對你施放"
L.MACROS_SMARTBUFF_NOTHING = "你已經有你能擁有的所有增益"
L.MACROS_SMARTBUFF_HAS_GROUP = "%s已經有%s，改為對你的隊伍施放"
L.MACROS_SMARTBUFF_HAS_ALL_GROUP = "%s已經有你能給予的所有增益，改為對你的隊伍施放"
L.MACROS_SMARTBUFF_CANT_GROUP = "無法對%s施放增益，改為對你的隊伍施放"
L.MACROS_SMARTBUFF_NOTHING_GROUP = "你附近的隊友都不需要你的增益"
L.MACROS_SMARTBUFF_COMMAND = "顯示智慧增益如何判斷你的友方目標（或你自己）：你的每一個增益、"
    .. "他有哪些，以及它會施放什麼"
L.MACROS_SMARTBUFF_STALE = "智慧增益無法在戰鬥中變更"
L.MACROS_SMARTBUFF_PICKUP = "智慧增益巨集"
L.MACROS_SMARTBUFF_PICKUP_DESC = "將智慧增益巨集放到游標上，以便拖放到快捷列。"
-- Health and Mana
L.MACROS_RESTORE = "生命力與法力"
L.MACROS_RESTORE_DESC = "保留「生命力」和「法力」兩個巨集，使用背包裡適合你等級的最好的「治療石」、法力寶石、"
    .. "藥水、食物或飲料。"
-- MACROS_RESTORE_HEALTH_MACRO and MACROS_RESTORE_MANA_MACRO, the macros' own names, are left to
-- enUS (at most 16 letters).
L.MACROS_RESTORE_HEALTH = "生命力巨集"
L.MACROS_RESTORE_HEALTH_DESC = "保留「生命力」巨集：戰鬥中先用「治療石」，再用治療藥水；戰鬥外用食物。"
L.MACROS_RESTORE_MANA = "法力巨集"
L.MACROS_RESTORE_MANA_DESC = "保留「法力」巨集：戰鬥中先用法力寶石，再用法力藥水；戰鬥外用飲料。"
    .. "沒有法力的角色不會使用任何物品。"
L.MACROS_RESTORE_STONES = "優先治療石和法力寶石"
L.MACROS_RESTORE_STONES_DESC = "戰鬥中先用「治療石」或法力寶石，再用藥水。關閉時只用藥水。"
L.MACROS_RESTORE_SEQUENCE = "寶石之後用藥水"
L.MACROS_RESTORE_SEQUENCE_DESC = "戰鬥中按一次使用「治療石」或法力寶石，下一次使用藥水，"
    .. "寶石用掉後按鈕顯示藥水。關閉時每次按下都先嘗試寶石，按鈕一直顯示它。"
L.MACROS_RESTORE_CONJURED = "優先魔法製造的食物"
L.MACROS_RESTORE_CONJURED_DESC = "戰鬥外先用法師製造的食物或水，再用購買或烹飪的食物和飲料。"
    .. "關閉時使用恢復最多的。"
L.MACROS_RESTORE_CONJURE = "用完時製造"
L.MACROS_RESTORE_CONJURE_DESC = "戰鬥外，背包裡沒有可吃或可喝的東西時，用你會的最高等級製造食物或水，"
    .. "下次按下時再吃或喝。"
L.MACROS_RESTORE_HEALTH_PICKUP_DESC = "將生命力巨集放到游標上，以便拖放到快捷列。"
L.MACROS_RESTORE_MANA_PICKUP_DESC = "將法力巨集放到游標上，以便拖放到快捷列。"
-- Food Buff
L.MACROS_FOODBUFF = "食物增益"
L.MACROS_FOODBUFF_DESC = "保留一個巨集，吃掉背包裡最好的增益食物：進食10秒後獲得增益效果。升級期間，該增益"
    .. "還會提供更多經驗值。"
-- MACROS_FOODBUFF_MACRO, the macro's own name, is left to enUS (at most 16 letters).
L.MACROS_FOODBUFF_REMINDER_DESC = "在戰鬥外、你沒有該食物的增益時，顯示一個吃掉這種食物的按鈕。"
L.MACROS_FOODBUFF_LEVELING = "僅在升級時"
L.MACROS_FOODBUFF_LEVELING_DESC = "在最高等級時隱藏按鈕，此時增益的額外經驗值沒有作用。"
L.MACROS_FOODBUFF_BUTTON = "食物增益按鈕"
L.MACROS_FOODBUFF_PICKUP = "食物增益巨集"
L.MACROS_FOODBUFF_PICKUP_DESC = "將食物增益巨集放到游標上，以便拖放到快捷列。"
-- Sleeping Bag
L.MACROS_SLEEPINGBAG = "睡袋"
L.MACROS_SLEEPINGBAG_DESC = "在戰鬥外、你升級期間且沒有睡袋的額外經驗值時，顯示一個鋪開睡袋的按鈕。"
    .. "在睡袋裡休息一分鐘即可獲得。"
L.MACROS_SLEEPINGBAG_STACKS = "直到充分休息"
L.MACROS_SLEEPINGBAG_STACKS_DESC = "一直顯示按鈕，直到額外經驗值疊加到3層，而不只是在沒有時顯示。"
L.MACROS_SLEEPINGBAG_BUTTON = "睡袋按鈕"

-- Professions
L.PROFESSIONS_DESC = "在專業視窗中加入：依技能提升機率著色的配方、還能提升幾次技能、改變顏色之等級的進度條、"
    .. "製作成本與利潤，以及你尚未學會的配方。"
L.PROFESSIONS_NO_PRICES = "「製作成本」需要「拍賣場」的「拍賣價格」。"
L.PROFESSIONS_NO_PRICES_DESC = "沒有拍賣價格時，「製作成本」只會計算商人的售價和收購價，"
    .. "因此大多數總額會顯示「無價格」，大多數配方也不會顯示利潤。"
-- Recipe Colors
L.PROFESSIONS_COLORS = "配方顏色"
L.PROFESSIONS_COLORS_DESC = "依技能提升機率為配方清單中的配方著色：橘色一定提升、黃色通常提升、"
    .. "綠色偶爾提升、灰色不會提升。"
L.PROFESSIONS_HIGHLIGHT = "列醒目提示著色"
L.PROFESSIONS_HIGHLIGHT_DESC = "讓配方被選取和滑鼠指向時的醒目提示顏色與其名稱相同。"
L.PROFESSIONS_GRAY = "已完成的配方顯示灰色"
L.PROFESSIONS_GRAY_DESC = "以灰色顯示你已學會、但無法再提升技能的配方。"
-- Skill-Ups Left
L.PROFESSIONS_SKILLUPS = "剩餘技能提升"
L.PROFESSIONS_SKILLUPS_DESC = "顯示你已學會的每個配方還能提升技能多久：在它那一列顯示數字，"
    .. "並在選取的配方名稱下方顯示一行。"
L.PROFESSIONS_POINTS = "配方清單中的技能提升"
L.PROFESSIONS_POINTS_DESC = "在每個仍能提升技能的配方最後顯示一個數字：還剩幾次提升，或它在多少技能時變成灰色。"
L.PROFESSIONS_POINTS_LEFT = "剩餘次數"
L.PROFESSIONS_POINTS_GRAY = "變灰等級"
L.PROFESSIONS_POINTS_OFF = "關閉"
L.PROFESSIONS_DETAIL = "選取配方的技能提升"
L.PROFESSIONS_DETAIL_DESC = "在選取的配方名稱下方，顯示它在多少技能時停止提升，以及還剩幾次。"
    .. "顯示「技能進度條」時，會由其進度條取代。"
L.PROFESSIONS_DETAIL_UNTIL = "技能提升至%d" -- the skill a recipe turns gray at
L.PROFESSIONS_DETAIL_MORE = "技能提升至%d %s" -- the skill, then PROFESSIONS_DETAIL_LEFT in gray
L.PROFESSIONS_DETAIL_LEFT = "（還有%d次）"
L.PROFESSIONS_DETAIL_DONE = "無法再提升技能（%d時變灰）"
-- Skill Bar
L.PROFESSIONS_BAR = "技能進度條"
L.PROFESSIONS_BAR_DESC = "在選取的配方名稱下方，顯示它變成黃色、綠色和灰色之技能等級的進度條，並標示你的技能。"
L.PROFESSIONS_BAR_STYLE = "顯示為"
L.PROFESSIONS_BAR_STYLE_DESC = "進度條，或只顯示它的彩色數字：每種顏色開始的技能等級，或距離每種顏色還差的技能點。"
L.PROFESSIONS_BAR_STYLE_BAR = "進度條"
L.PROFESSIONS_BAR_STYLE_LEVELS = "數字：技能等級"
L.PROFESSIONS_BAR_STYLE_LEFT = "數字：剩餘點數"
L.PROFESSIONS_BAR_LEVELS = "進度條上顯示等級"
L.PROFESSIONS_BAR_LEVELS_DESC = "在進度條上寫出每種顏色開始的技能等級。無論如何，指向進度條都會列出它們。"
L.PROFESSIONS_BAR_ESTIMATE = "「技能進度條」的等級是估計值。"
L.PROFESSIONS_BAR_ESTIMATE_DESC = "遊戲的配方資訊只提供配方何時變成灰色。黃色等級來自遊戲的資料表，"
    .. "綠色則像經典版一樣取兩者的中間值。等級與遊戲顯示的顏色不符的配方不會顯示進度條。"
L.PROFESSIONS_BAR_YELLOW = "黃色"
L.PROFESSIONS_BAR_GREEN = "綠色"
L.PROFESSIONS_BAR_GRAY = "灰色"
L.PROFESSIONS_BAR_SKILL = "你的技能"
L.PROFESSIONS_BAR_NOTE = "黃色和灰色來自遊戲的資料；綠色取兩者的中間值。"
-- Unlearned Recipes
L.PROFESSIONS_UNLEARNED = "未學配方"
L.PROFESSIONS_UNLEARNED_DESC = "在配方清單中列出你尚未學會的配方，並顯示每個所需的技能和教導它的配方物品。"
-- Shown where the client lacks Blizzard's own strings for these.
L.PROFESSIONS_UNLEARNED_MENU = "未學"
L.PROFESSIONS_UNLEARNED_SOURCES = "來源"
L.PROFESSIONS_UNLEARNED_LEARNED_DESC = "在配方清單中列出你已學會的配方。開啟「顯示未學習的配方」時關閉此項，"
    .. "就只會看到尚未學會的。清單的「過濾方式」選單中也有相同的核取方塊。"
L.PROFESSIONS_UNLEARNED_SHOW_DESC = "在配方清單中列出你尚未學會的配方，各自放在已學配方的同一類別中。"
    .. "清單的「過濾方式」選單中也有相同的核取方塊。"
L.PROFESSIONS_UNLEARNED_ITEMS = "配方物品"
L.PROFESSIONS_UNLEARNED_ITEMS_DESC = "由配方物品（設計圖、圖樣、公式）教導的配方。"
L.PROFESSIONS_UNLEARNED_OTHERS = "訓練師和其他"
L.PROFESSIONS_UNLEARNED_OTHERS_DESC = "沒有配方物品教導的配方：來自訓練師等。"
L.PROFESSIONS_UNLEARNED_WHEN = "可學習時機"
L.PROFESSIONS_UNLEARNED_NOW = "現在"
L.PROFESSIONS_UNLEARNED_NOW_DESC = "你的技能已足以學習的配方。"
L.PROFESSIONS_UNLEARNED_SOON = "即將"
L.PROFESSIONS_UNLEARNED_SOON_DESC = "你還差幾點技能就能學習的配方。"
L.PROFESSIONS_UNLEARNED_UNKNOWN = "未知"
L.PROFESSIONS_UNLEARNED_UNKNOWN_DESC = "所需技能尚未知道的配方：大多是訓練師的配方，"
    .. "直到你開啟教導它們的訓練師為止。"
L.PROFESSIONS_UNLEARNED_WITHIN = "「即將」的範圍"
L.PROFESSIONS_UNLEARNED_WITHIN_DESC = "配方距離你的技能還差多少點時，仍算是即將可以學習。"
L.PROFESSIONS_UNLEARNED_LATER = "之後"
L.PROFESSIONS_UNLEARNED_LATER_DESC = "距離學會還差較多技能點數，或所需技能點數超過目前專業等級上限的配方。"
L.PROFESSIONS_UNLEARNED_BAGS = "背包中的配方"
L.PROFESSIONS_UNLEARNED_BAGS_DESC = "只限你正攜帶其配方物品的配方。"
L.PROFESSIONS_UNLEARNED_LIMITS = "「未學配方」會在你開啟訓練師時，得知其配方所需的技能。"
L.PROFESSIONS_UNLEARNED_LIMITS_DESC = "遊戲的資料表會提供配方物品所需的技能，但不包含訓練師要求的技能。"
    .. "這會從你開啟的每位專業訓練師記錄下來，供整個帳號使用；在那之前，該配方會列在「未知」底下。"
L.PROFESSIONS_UNLEARNED_TAUGHT = "學習來源：%s" -- the item, with what follows it
L.PROFESSIONS_UNLEARNED_OWNED = "%s |cff20ff20（在你的背包中）|r" -- the item's name
L.PROFESSIONS_UNLEARNED_PRICED = "%s  %s" -- the item, its auction price
L.PROFESSIONS_UNLEARNED_TIPS = "取得方式"
L.PROFESSIONS_UNLEARNED_TIPS_DESC = "在配方清單中未學會配方的滑鼠提示裡顯示它的來源：教導它的配方物品，或它的訓練師。"
L.PROFESSIONS_UNLEARNED_VENDORS = "商人、掉落和任務"
L.PROFESSIONS_UNLEARNED_VENDORS_DESC = "加上販售其配方物品的商人（你的陣營和最近的優先），附上區域和座標，"
    .. "以及掉落它的來源和給予它的任務。按住Ctrl點擊配方的「學習來源」一行，可在最近的商人處設定地圖標記。"
L.PROFESSIONS_SOURCE_VENDOR = "商人：%s" -- an NPC's name
L.PROFESSIONS_SOURCE_DROP = "掉落自：%s" -- a creature's name
L.PROFESSIONS_SOURCE_FOUND = "可見於：%s" -- an object's or a container item's name
L.PROFESSIONS_SOURCE_QUEST = "任務：%s" -- a quest's name
L.PROFESSIONS_SOURCE_MORE = { "以及另外%d個" } -- after the sources listed
L.PROFESSIONS_SOURCE_PLACE = "%s (%d, %d)" -- a zone, then x and y on its map
L.PROFESSIONS_SOURCE_TRAINER = "訓練師" -- after Learned From
L.PROFESSIONS_SOURCE_NO_PIN_HERE = "遊戲不允許在這位商人所在的地圖上設定地圖標記。"
L.PROFESSIONS_SOURCE_NO_PINS = "這個用戶端無法設定地圖標記。"
-- Crafting Costs
L.PROFESSIONS_CRAFTING = "製作成本"
L.PROFESSIONS_CRAFTING_DESC = "為選取的配方顯示總成本、價值和扣除拍賣場手續費後的預估利潤，以及所用最舊價格的時間。"
L.PROFESSIONS_CRAFTING_ROWS = "配方清單中顯示利潤"
L.PROFESSIONS_CRAFTING_ROWS_DESC = "在配方清單中每個配方那一列的右側顯示預估利潤，賺錢為綠色、虧損為紅色。"
    .. "不產生物品的附魔則不顯示。"
L.PROFESSIONS_CRAFTING_SORT = "配方清單排序"
L.PROFESSIONS_CRAFTING_SORT_DESC = "將配方清單每個分類依預估利潤（由高到低）或總成本（由低到高）排序，"
    .. "並在每一列顯示該數值。也可以依種類排序：效果相同的配方排在一起，最強的在前。"
L.PROFESSIONS_CRAFTING_SORT_DEFAULT = "預設"
L.PROFESSIONS_CRAFTING_SORT_KIND = "種類"
L.PROFESSIONS_CRAFTING_FLAT = "不分類"
L.PROFESSIONS_CRAFTING_FLAT_DESC = "把所有配方排在一個清單中，不分類，最愛的配方也排在其中，這樣最好的排在最上面。"
    .. "篩選選單中也有此選項。"
L.PROFESSIONS_OUTDATED = "隱藏過時的等級"
L.PROFESSIONS_OUTDATED_DESC = "當你已學會某個配方更強的等級時，隱藏無法再提升技能的舊等級。"
    .. "藥水和藥劑不算彼此的等級，最愛的配方一律顯示。篩選選單中也有此選項。"
L.PROFESSIONS_OUTDATED_COUNT = "隱藏過時的等級（%d）"
L.PROFESSIONS_CRAFTING_TOOLTIP = "配方上顯示製作成本"
L.PROFESSIONS_CRAFTING_TOOLTIP_DESC = "在學會之前，於設計圖、圖樣或公式的提示資訊中顯示製作該配方的成本："
    .. "與專業視窗中相同的總成本。"
L.PROFESSIONS_CRAFTING_SELL = "出售管道"
L.PROFESSIONS_CRAFTING_SELL_DESC = "價值和預估利潤假設製作出的物品在哪裡售出。「較高價格」會取付得較多的一方。"
L.PROFESSIONS_CRAFTING_SELL_AUCTION = "拍賣場"
L.PROFESSIONS_CRAFTING_SELL_VENDOR = "商人"
L.PROFESSIONS_CRAFTING_SELL_BEST = "較高價格"
L.PROFESSIONS_CRAFT_VENDOR_VALUE = "商人價值"
L.PROFESSIONS_CRAFTING_WRITS = "完成工匠令狀的成本"
L.PROFESSIONS_CRAFTING_WRITS_DESC = "在工匠令狀的提示資訊中，顯示它要求的物品的製作成本，以及在拍賣場購買的成本。"
L.PROFESSIONS_WRIT_BUY = "購買成本"
L.PROFESSIONS_WRIT_COUNT = "%d個"
L.PROFESSIONS_CRAFT_NO_PRICE = "無價格"
L.PROFESSIONS_CRAFT_EACH = "%s  %s" -- coins, then a gray note
L.PROFESSIONS_CRAFT_COST = "總成本"
L.PROFESSIONS_CRAFT_TOOLTIP = "製作成本"
L.PROFESSIONS_CRAFT_PARTIAL = "並非所有材料都有價格"
L.PROFESSIONS_CRAFT_VALUE = "價值"
L.PROFESSIONS_CRAFT_VALUE_COUNT = "價值 x%s" -- how many the recipe makes
L.PROFESSIONS_CRAFT_RANGE = "%d-%d" -- fewest and most the recipe makes
L.PROFESSIONS_CRAFT_VENDOR = "商人"
L.PROFESSIONS_CRAFT_PROFIT = "預估利潤"
L.PROFESSIONS_CRAFT_AGE = "最舊價格"

-- SpellRanks
L.SPELLRANKS_TITLE = "法術等級"
L.SPELLRANKS_PART_SCAN = "掃描法術書" -- its row on the Profiler page
L.SPELLRANKS_DESC = "標示快捷列上你已學會更高等級的法術，並在其提示資訊中註明最高等級。"
    .. "/fpp ranks會列出它們。"
L.SPELLRANKS_STYLE = "標示樣式"
L.SPELLRANKS_STYLE_DESC = "如何標示放有低等級法術的快捷列按鈕。"
L.SPELLRANKS_STYLE_BADGE = "警告徽章"
L.SPELLRANKS_STYLE_TINT = "紅色覆蓋"
L.SPELLRANKS_CORNER_DESC = "警告徽章要顯示在快捷列按鈕的哪個角落。"
L.SPELLRANKS_SIZE = "徽章大小"
L.SPELLRANKS_TOOLTIP = "提示資訊"
L.SPELLRANKS_TOOLTIP_DESC = "在有更高等級的法術提示資訊中，加入你已學會的最高等級。"
L.SPELLRANKS_REPLACE = "快捷列上的最高等級"
L.SPELLRANKS_REPLACE_DESC = "學會法術時，以你已學會的最高等級取代快捷列上所有較低的等級。不包括巨集。"
L.SPELLRANKS_REPLACED = { -- count
    "已將%d個法術換成快捷列上的最高等級。",
}
L.SPELLRANKS_CHAT_DESC = "學會新法術或升級後，在聊天中顯示快捷列上有幾個法術有更高等級，"
    .. "以及「快捷列上的最高等級」取代了幾個。"
L.SPELLRANKS_BEST = "已學會更高等級："
L.SPELLRANKS_BEST_RANK = "等級%d" -- the best rank known
L.SPELLRANKS_FOUND = { -- count
    "快捷列上有%d個法術有更高等級。/fpp ranks會列出它們。",
}
L.SPELLRANKS_COMMAND = "列出快捷列上有更高等級的法術"
L.SPELLRANKS_OFF = "「法術等級」已關閉。"
L.SPELLRANKS_NONE = "快捷列上的每個法術都已是最高等級。"
L.SPELLRANKS_LINE = "快捷列%d，欄位%d：%s為等級%d，已學會等級%d。" -- bar, slot, spell link, ranks

-- Trainers
L.TRAINERS_TITLE = "訓練師"
L.TRAINERS_DESC = "在法術書旁查看訓練師所教的職業法術，並用一個按鈕學習訓練師能教你的全部技能。"

-- TrainAll
L.TRAINALL_TITLE = "全部訓練"
L.TRAINALL_DESC = "在訓練師視窗加入「全部訓練」按鈕，學習所有你能學且付得起的技能。新的專業則留給你自己選擇。"
L.TRAINALL_BUTTON = "全部訓練"
L.TRAINALL_TOOLTIP = { "以%2$s學習%1$d項技能。" } -- count, money
L.TRAINALL_NOTHING = "這裡沒有你能學且付得起的技能。"

-- BuffTimers
L.BUFFTIMERS_TITLE = "增益計時"
L.BUFFTIMERS_DESC = "以時鐘格式（例如1:23）顯示增益和減益效果的剩餘時間，取代「2分」這類四捨五入的分鐘數。"
    .. "它也能依剩餘時間排序你的增益，並把追蹤類增益移出增益列。"
L.BUFFTIMERS_NOTICE = "戰鬥中可能會改為顯示暴雪本身的計時。" -- a gray row atop the module
L.BUFFTIMERS_NOTICE_DESC = "戰鬥中遊戲可能會對插件隱藏光環時間。這時會顯示暴雪四捨五入的計時，"
    .. "直到能再次讀取為止。"
L.BUFFTIMERS_BLIZZARD_OFF = "遊戲的增益持續時間已關閉。" -- a gray row atop the module, with a button
L.BUFFTIMERS_BLIZZARD_OFF_DESC = "你的增益和減益效果下方不會顯示時間，包括我們的。"
L.BUFFTIMERS_LIMIT = "顯示時鐘"
L.BUFFTIMERS_LIMIT_DESC = "哪些光環使用時鐘格式。較長的光環維持暴雪的計時。"
L.BUFFTIMERS_LIMIT_1M = "少於1分鐘"
L.BUFFTIMERS_LIMIT_10M = "少於10分鐘"
L.BUFFTIMERS_LIMIT_1H = "少於1小時"
L.BUFFTIMERS_LIMIT_ALL = "永遠"
L.BUFFTIMERS_SORT = "增益排序"
L.BUFFTIMERS_SORT_DESC = "依剩餘時間排列你的增益，讓最快結束的在一端、永不結束的在另一端。"
    .. "在垂直排列的增益列中，左側即為上方。"
L.BUFFTIMERS_SORT_OFF = "關閉"
L.BUFFTIMERS_SORT_LEFT = "最短的在左"
L.BUFFTIMERS_SORT_RIGHT = "最短的在右"
L.BUFFTIMERS_SORT_NOTICE = "戰鬥中增益可能會恢復暴雪的順序。" -- a gray row atop the module
L.BUFFTIMERS_SORT_NOTICE_DESC = "戰鬥中遊戲可能會對插件隱藏增益時間。這時獲得或失去增益，"
    .. "會讓你的增益恢復暴雪的順序，直到能再次讀取時間為止。"
L.BUFFTIMERS_HIDE_TRACKING = "隱藏追蹤增益"
L.BUFFTIMERS_HIDE_TRACKING_DESC = "不在增益列顯示小地圖追蹤，例如尋找草藥和尋找礦物。"
    .. "追蹤仍會運作，你可以從小地圖的追蹤選單變更。"
L.BUFFTIMERS_HIDE_NOTICE = "戰鬥中追蹤增益可能會再次出現。" -- a gray row atop the module
L.BUFFTIMERS_HIDE_NOTICE_DESC = "戰鬥中遊戲可能會對插件隱藏哪個增益是哪個。這時獲得或失去增益，"
    .. "會顯示追蹤增益，直到能再次讀取為止。"

-- XPRepBars (its parts are XPBarText and RepBarText, below)
L.XPREPBARS_TITLE = "經驗條和聲望條"
L.XPREPBARS_DESC = "在經驗條和聲望條上一直顯示你的經驗值和聲望，並在各自的文字和提示資訊中顯示更多內容。"

-- XPBarText
L.XPBARTEXT_TITLE = "經驗條文字"
L.XPBARTEXT_DESC = "在經驗值欄位上一直顯示你的經驗值，包括百分比、休息經驗值，以及任務將給予的經驗值；"
    .. "若回報任務就能升級，則以綠色顯示。"
L.XPBARTEXT_ALWAYS = "永遠顯示文字"
L.XPBARTEXT_ALWAYS_DESC = "一直顯示文字。關閉後，只有滑鼠指向經驗條時才會顯示，和暴雪的一樣。"
L.XPBARTEXT_PERCENT = "百分比"
L.XPBARTEXT_PERCENT_DESC = "以升到下一級所需經驗值為基準，用百分比顯示目前進度、休息經驗值和任務經驗值。"
L.XPBARTEXT_RESTED = "休息經驗值"
L.XPBARTEXT_RESTED_DESC = "顯示你還剩多少休息經驗值。"
L.XPBARTEXT_QUESTS = "任務經驗值"
L.XPBARTEXT_QUESTS_DESC = "顯示任務日誌中任務給予的經驗值：只限可以回報的，或全部任務。"
L.XPBARTEXT_QUESTS_COMPLETE = "可以回報的"
L.XPBARTEXT_QUESTS_ALL = "所有任務"
L.XPBARTEXT_QUESTS_OFF = "關閉"
L.XPBARTEXT_QUEST_COLOR = "任務可升級時顯示綠色"
L.XPBARTEXT_QUEST_COLOR_DESC = "若回報這些任務就能升級，以綠色顯示任務經驗值文字。"
L.XPBARTEXT_RATE = "每小時經驗值"
L.XPBARTEXT_RATE_DESC = "在你玩了一分鐘並獲得一些經驗值後，顯示登入以來的每小時經驗值，以及照此速度升級所需的時間。"
L.XPBARTEXT_QUEST_BAR = "在經驗條顯示可回報任務的經驗值"
L.XPBARTEXT_QUEST_BAR_DESC = "像顯示休息經驗值一樣，在你的經驗值之後，以綠色延伸可回報任務的經驗值。"
L.XPBARTEXT_TOOLTIP = "提示資訊"
L.XPBARTEXT_TOOLTIP_DESC = "在經驗條的提示資訊中加入升級所需經驗值、休息經驗值、任務經驗值，"
    .. "以及登入以來的每小時經驗值和升級所需時間。"
L.XPBARTEXT_TIP_LEFT = "距離升級："
L.XPBARTEXT_TIP_RESTED = "休息："
L.XPBARTEXT_TIP_READY = "可回報任務："
L.XPBARTEXT_TIP_ALL = "所有任務："
L.XPBARTEXT_TIP_RATE = "每小時經驗值："
L.XPBARTEXT_TIP_TIME = "升級所需時間："
L.XPBARTEXT_XP = "經驗值：%s / %s" -- current, needed for the level
L.XPBARTEXT_WITH_PERCENT = "%s（%d%%）" -- the XP text, its percent
L.XPBARTEXT_AMOUNT = "%s（%d%%）" -- an amount of XP, as a percent of the level
L.XPBARTEXT_RESTED_TEXT = "休息：%s"
L.XPBARTEXT_QUESTS_TEXT = "任務：%s"
L.XPBARTEXT_RATE_TEXT = "%s/小時（升級需%s）" -- XP per hour, time to level as a clock

-- RepBarText
L.REPBARTEXT_TITLE = "聲望條文字"
L.REPBARTEXT_DESC = "在聲望條上一直顯示你的聲望，包括百分比和關係。它的提示資訊還會顯示距離下一個關係還差多少，"
    .. "以及登入以來獲得了多少。"
L.REPBARTEXT_ALWAYS = "永遠顯示文字"
L.REPBARTEXT_ALWAYS_DESC = "一直顯示文字。關閉後，只有滑鼠指向聲望條時才會顯示。"
L.REPBARTEXT_PERCENT = "百分比"
L.REPBARTEXT_PERCENT_DESC = "顯示你在目前關係中的進度。"
L.REPBARTEXT_STANDING = "關係"
L.REPBARTEXT_STANDING_DESC = "在陣營名稱後顯示你的關係，例如友好。"
L.REPBARTEXT_RATE = "每小時聲望"
L.REPBARTEXT_RATE_DESC = "顯示登入以來的每小時聲望，以及照此速度達到下一個關係所需的時間。"
L.REPBARTEXT_TOOLTIP = "提示資訊"
L.REPBARTEXT_TOOLTIP_DESC = "為聲望條加上提示資訊，顯示你的關係、距離下一個關係還差多少聲望，"
    .. "以及登入以來獲得了多少和速度。"
L.REPBARTEXT_AUTO_WATCH = "追蹤獲得聲望的陣營"
L.REPBARTEXT_AUTO_WATCH_DESC = "獲得某個陣營的聲望時，將聲望條切換到該陣營。聲望視窗中位於收合標題下的陣營不會被偵測到。"
L.REPBARTEXT_CLICK = "點擊開啟聲望"
L.REPBARTEXT_CLICK_DESC = "點擊聲望條，開啟角色視窗的聲望分頁並捲動到它顯示的陣營。戰鬥中無效。"
L.REPBARTEXT_NAME_STANDING ="%s（%s）" -- the faction, your standing
L.REPBARTEXT_REP = "%s：%s / %s" -- the faction (and standing), reputation into it, what it needs
L.REPBARTEXT_WITH_PERCENT = "%s（%d%%）" -- the reputation text, its percent
L.REPBARTEXT_AMOUNT = "%s（%d%%）" -- an amount of reputation, as a percent of the standing
L.REPBARTEXT_RATE_TEXT = "%s/小時（%s後達到%s）" -- reputation per hour, time as a clock, the next standing
L.REPBARTEXT_TIP_STANDING = "關係："
L.REPBARTEXT_TIP_LEFT = "距離%s：" -- the next standing
L.REPBARTEXT_TIP_SESSION = "本次登入："
L.REPBARTEXT_TIP_RATE = "每小時聲望："
L.REPBARTEXT_TIP_TIME = "達到%s所需時間：" -- the next standing

-- TrainerSpells
L.TRAINERSPELLS_TITLE = "訓練師法術"
L.TRAINERSPELLS_DESC = "在法術書旁的面板中顯示訓練師所教的職業法術：現在可學的、更高等級才能學的和已經學會的，"
    .. "並附上每個法術的等級和價格。"
L.TRAINERSPELLS_AVAILABLE = "現在可學"
L.TRAINERSPELLS_AVAILABLE_DESC = "列出現在可以學習的法術，以及它們的總價。"
L.TRAINERSPELLS_UPCOMING = "以後等級"
L.TRAINERSPELLS_UPCOMING_DESC = "列出更高等級才能學習的法術，按各自所需的等級分組。"
L.TRAINERSPELLS_KNOWN = "已學會"
L.TRAINERSPELLS_KNOWN_DESC = "列出你已經學會的法術。"
L.TRAINERSPELLS_OUTRANKED = "被取代的等級"
L.TRAINERSPELLS_OUTRANKED_DESC = "列出你已學會更高等級的法術的低等級。"
L.TRAINERSPELLS_LEVEL = "等級%d"
L.TRAINERSPELLS_QUEST = "任務" -- in place of a cost: a quest teaches the spell
L.TRAINERSPELLS_EMPTY = "現在沒有可學的法術。"
L.TRAINERSPELLS_TOGGLE_DESC = "顯示或隱藏訓練師所教的職業法術列表。"
L.TRAINERSPELLS_NOTICE_COSTS = "拜訪過職業訓練師後才會顯示價格。"
L.TRAINERSPELLS_NOTICE_COSTS_DESC = "價格是訓練師上次的要價，已包含你的聲望折扣。獵人寵物訓練師的技能不會列出。"
L.TRAINERSPELLS_NOTICE_WHATSTRAINING = "What's Training顯示的是同樣的法術。" -- an addon's name
L.TRAINERSPELLS_NOTICE_WHATSTRAINING_DESC = "兩者都列出訓練師所教的法術，只需開啟其中一個。"
