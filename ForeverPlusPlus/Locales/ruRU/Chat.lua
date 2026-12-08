local _, ns = ...
local L = ns.NewLocale("ruRU")
if not L then
    return
end

-- ChatTools (its parts are ChatCopy, below, ChatHistory, and ChatArrowKeys)
L.CHATTOOLS_TITLE = "Инструменты чата"
L.CHATTOOLS_DESC = "Копировать чат или веб-адрес из него как текст, сохранять его последние строки между входами в игру и "
    .. "пользоваться стрелками в поле ввода чата, не удерживая Alt."

-- ChatCopy
L.CHATCOPY_TITLE = "Копирование чата"
L.CHATCOPY_DESC = "Добавить рядом с окном чата кнопку, которая открывает чат как текст, который можно "
    .. "выделить и скопировать."
L.CHATCOPY_TOOLTIP = "Копировать чат"
L.CHATCOPY_TOOLTIP_DESC = "Открыть чат как текст, который можно выделить и скопировать."
L.CHATCOPY_STAMPS = "Щелчок по времени"
L.CHATCOPY_STAMPS_DESC = "Щелкните по времени у строки чата, чтобы скопировать эту строку. Нужно, "
    .. "чтобы в игре было включено время сообщений в чате."
L.CHATCOPY_STAMPS_PROMPT = "Нажмите Ctrl+C, чтобы скопировать эту строку чата."
L.CHATCOPY_BUTTON_HIDDEN = "Кнопки чата скрыты, поэтому кнопка модуля не видна."
L.CHATCOPY_BUTTON_HIDDEN_DESC = "Кнопки Blizzard рядом с окном чата скрыты, скорее всего другой "
    .. "модификацией чата, а кнопка «Копирования чата» стоит вместе с ними. «Щелчок по времени» "
    .. "по-прежнему работает."
L.CHATCOPY_HIDDEN = "(скрыто игрой)"
L.CHATCOPY_EMPTY = "(в чате пока пусто)"
L.CHATCOPY_SELECT_ALL = "Выбрать все"
L.CHATCOPY_SELECT_HINT = "Нажмите Ctrl+C, чтобы скопировать."

-- ChatSounds
L.CHATSOUNDS_TITLE = "Звуки чата"
L.CHATSOUNDS_DESC = "Проигрывать звук, когда кто-то другой пишет в чат гильдии, офицеров, группы или "
    .. "рейда или шепчет вам."
L.CHATSOUNDS_GUILD = "Гильдия"
L.CHATSOUNDS_GUILD_DESC = "Проигрывать звук, когда кто-то пишет в чат гильдии."
L.CHATSOUNDS_OFFICER = "Офицеры"
L.CHATSOUNDS_OFFICER_DESC = "Проигрывать звук, когда кто-то пишет в чат офицеров."
L.CHATSOUNDS_PARTY = "Группа"
L.CHATSOUNDS_PARTY_DESC = "Проигрывать звук, когда кто-то пишет в чат группы."
L.CHATSOUNDS_RAID = "Рейд"
L.CHATSOUNDS_RAID_DESC = "Проигрывать звук, когда кто-то пишет в чат рейда. Для объявлений рейду "
    .. "игра уже проигрывает свой."
L.CHATSOUNDS_WHISPER = "Шепот"
L.CHATSOUNDS_WHISPER_DESC = "Проигрывать звук, когда кто-то шепчет вам, вместо звука шепота самой "
    .. "игры, который отключается, пока этот параметр включен."
L.CHATSOUNDS_SOUND_DESC = "Проигрываемый звук. Строки, пришедшие в течение двух секунд после "
    .. "звука, звука не дают."

-- ChatText
L.CHATTEXT_TITLE = "Текст чата"
L.CHATTEXT_DESC = "Менять то, что написано в строках чата: уровни игроков, короткие названия каналов, "
    .. "подсказки ссылок, ссылки на задания, ваше имя цветом и игровой шум, который убирается."

-- ChatLevels
L.CHATLEVELS_TITLE = "Уровни в чате"
L.CHATLEVELS_DESC = "Показывать уровень каждого игрока перед его именем в чате, окрашенный как "
    .. "задание этого уровня."
L.CHATLEVELS_LOOKUP = "Узнать уровень"
L.CHATLEVELS_LOOKUP_DESC = "Добавить «Узнать уровень» в меню правого щелчка по имени в чате: он "
    .. "отправляет /who, и уровень появится, когда придет ответ. Shift+щелчок по имени делает то же."
L.CHATLEVELS_TEST = "Предпросмотр уровней в чате"
L.CHATLEVELS_TEST_BUTTON = "Показать"
L.CHATLEVELS_TEST_DESC = "Добавить в первое окно чата несколько вымышленных строк торгового канала "
    .. "от вымышленных игроков с их уровнями и цветами классов. Никто, кроме вас, их не увидит."
L.CHATLEVELS_TEST_LINE = "[2. Т] %s: %s" -- after a short trade channel, the name link and the line
L.CHATLEVELS_TEST_1 = "Ищем лекаря в Монастырь Алого ордена и выходим"
L.CHATLEVELS_TEST_2 = "Куплю магическую ткань, хорошо заплачу"
L.CHATLEVELS_TEST_3 = "кто знает, где Братство Справедливости?"
L.CHATLEVELS_TEST_4 = "Продаю толстую кожу, 20 стопок, пишите"

-- ShortChannelNames
L.SHORTCHANNELNAMES_TITLE = "Короткие названия каналов"
L.SHORTCHANNELNAMES_DESC = "Показывать каналы чата как [1], [О] или [1. О] вместо [1. Общий]."
L.SHORTCHANNELNAMES_STYLE = "Вид"
L.SHORTCHANNELNAMES_STYLE_DESC = "Как показывается канал: номером, первой буквой, начальными буквами "
    .. "слов (ПС для ПоискСпутников), названием без зоны или номером вместе с одним из них."
L.SHORTCHANNELNAMES_NUMBER = "Номер: [1]"
L.SHORTCHANNELNAMES_LETTER = "Буква: [О]"
L.SHORTCHANNELNAMES_INITIALS = "Начальные буквы: [ПС]"
L.SHORTCHANNELNAMES_NAME = "Название: [Общий]"
L.SHORTCHANNELNAMES_BOTH = "Номер и буква: [1. О]"
L.SHORTCHANNELNAMES_NUMBER_INITIALS = "Номер и начальные буквы: [1. ПС]"
L.SHORTCHANNELNAMES_NUMBER_NAME = "Номер и название: [1. Общий]"
L.SHORTCHANNELNAMES_CHAT_TYPES = "Гильдия, группа и рейд"
L.SHORTCHANNELNAMES_CHAT_TYPES_DESC = "Сокращать также [Гильдия], [Офицер], [Группа], [Рейд], "
    .. "[Объявление рейду] и [Подземелье] до [Г], [О], [Гр], [Р], [ОР] и [П], их лидеров – до [ЛГр], "
    .. "[ЛР] и [ЛП], а проводника группы – до [ПГр]."
L.SHORTCHANNELNAMES_GUILD = "Г"
L.SHORTCHANNELNAMES_OFFICER = "О"
L.SHORTCHANNELNAMES_PARTY = "Гр"
L.SHORTCHANNELNAMES_PARTY_LEADER = "ЛГр"
L.SHORTCHANNELNAMES_PARTY_GUIDE = "ПГр"
L.SHORTCHANNELNAMES_RAID = "Р"
L.SHORTCHANNELNAMES_RAID_LEADER = "ЛР"
L.SHORTCHANNELNAMES_RAID_WARNING = "ОР"
L.SHORTCHANNELNAMES_INSTANCE = "П"
L.SHORTCHANNELNAMES_INSTANCE_LEADER = "ЛП"

-- QuestLinks
L.QUESTLINKS_TITLE = "Ссылки на задания"
L.QUESTLINKS_DESC = "Превращать задания, которые игроки с Questie упоминают в чате, например "
    .. "[[34] Мрачное поручение (304)], в ссылки на задания, по которым можно щелкнуть и посмотреть "
    .. "задание, как будто его прислали из журнала заданий."
L.QUESTLINKS_LEVELS = "Уровни заданий"
L.QUESTLINKS_LEVELS_DESC = "Показывать уровень задания перед каждой ссылкой на задание в чате, "
    .. "например [60+] для элитного. Видите его только вы."

-- ChatHistory
L.CHATHISTORY_TITLE = "История чата"
L.CHATHISTORY_DESC = "Сохранять последние строки окон чата при выходе или перезагрузке и показывать "
    .. "их снова при входе. Шепот не сохраняется."
L.CHATHISTORY_LINES = "Сохранять строк"
L.CHATHISTORY_LINES_DESC = "Сколько последних строк каждого окна чата сохраняется."
L.CHATHISTORY_DIVIDER = "-- Предыдущие сообщения --"
L.CHATHISTORY_DIVIDER_OPTION = "Разделитель истории"
L.CHATHISTORY_DIVIDER_DESC = "Показывать серую строку между восстановленным и новым чатом."

-- ChatArrowKeys
L.CHATARROWKEYS_TITLE = "Стрелки в чате"
L.CHATARROWKEYS_DESC = "Использовать стрелки в чате без удержания Alt: вверх и вниз возвращают "
    .. "отправленное ранее, а влево и вправо двигают курсор по тексту. Пока поле ввода чата "
    .. "открыто, стрелки не двигают персонажа."

-- WebLinks
L.WEBLINKS_TITLE = "Веб-ссылки"
L.WEBLINKS_DESC = "Превращать веб-адреса в чате в ссылки, по которым можно щелкнуть, чтобы скопировать адрес."
L.WEBLINKS_PROMPT = "Нажмите Ctrl+C, чтобы скопировать этот веб-адрес."

-- SocialButton
L.SOCIALBUTTON_TITLE = "Кнопка общения"
L.SOCIALBUTTON_DESC = "Перенести кнопку общения (быстрого присоединения) вниз, к остальным кнопкам "
    .. "окна чата."
L.SOCIALBUTTON_MENU = "Общение"

-- The column of chat buttons (Lib/Chat.lua), for every module with a button in it.
L.CHAT_BUTTON_FOLDED = "Окно чата слишком низкое для кнопки, поэтому она в меню чата."
L.CHAT_BUTTON_FOLDED_DESC = "Кнопка не поместилась над кнопкой с облачком рядом с окном чата, "
    .. "поэтому она указана внизу меню этой кнопки. Сделайте окно чата выше, чтобы вернуть ее."

-- ChatButtonsEveryTab (Chat Buttons)
L.CHATBUTTONS_TITLE = "Кнопки чата"
L.CHATBUTTONSEVERYTAB_TITLE = "Кнопки чата на каждой вкладке"
L.CHATBUTTONSEVERYTAB_DESC = "Оставлять кнопки рядом с окном чата, какая бы вкладка чата ни была открыта: "
    .. "кнопки меню чата и каналов самой игры и те, что добавляет Forever++. Игра показывает их "
    .. "только на первой вкладке."

-- ChatFilters
L.CHATFILTERS_TITLE = "Фильтры чата"
L.CHATFILTERS_DESC = "Убирать из окон чата разные виды игрового шума."
L.CHATFILTERS_SECTION_GAME = "Сообщения игры"
L.CHATFILTERS_LEARNED = "Изученные заклинания"
L.CHATFILTERS_LEARNED_DESC = "Скрывать строки о заклинаниях, способностях и новых рангах, которые "
    .. "вы или ваш питомец изучили или забыли, например после визита к наставнику. Рецепты по-прежнему "
    .. "видны."
L.CHATFILTERS_DUELS = "Поединки других игроков"
L.CHATFILTERS_DUELS_DESC = "Скрывать, кто победил в поединках поблизости. Ваши поединки по-прежнему видны."
L.CHATFILTERS_CHANNELS = "Уведомления каналов"
L.CHATFILTERS_CHANNELS_DESC = "Скрывать строки о входе в каналы, выходе из них и смене каналов, "
    .. "например General и Trade при переходе между зонами."
L.CHATFILTERS_DRUNK = "Опьянение других игроков"
L.CHATFILTERS_DRUNK_DESC = "Скрывать строки о том, что кто-то рядом навеселе, пьян или снова трезв. "
    .. "Ваши по-прежнему видны."
L.CHATFILTERS_ONLINE = "Друзья в сети и вне сети"
L.CHATFILTERS_ONLINE_DESC = "Скрывать строки о том, что друг или согильдиец вошел в игру или вышел из нее."
L.CHATFILTERS_AWAY = "Отсутствие и занятость"
L.CHATFILTERS_AWAY_DESC = "Скрывать строки о том, что вы теперь отсутствуете или заняты, или уже нет."
L.CHATFILTERS_SECTION_ADDON = "Эта модификация"
L.CHATFILTERS_ADDON = "Сообщения Forever++"
L.CHATFILTERS_ADDON_DESC = "Скрывать все, что модули Forever++ пишут в чат сами, разом. Ответы на "
    .. "команды /fpp по-прежнему видны."

-- ChatWindow
L.CHATWINDOW_TITLE = "Окно чата"
L.CHATWINDOW_DESC = "Изменить сами окна чата: их шрифт, рамку, вкладки, кнопки рядом с ними, поле "
    .. "ввода, текст, который остаётся на экране, и кнопку, скрывающую чат."

-- ChatFont
L.CHATFONT_TITLE = "Шрифт чата"
L.CHATFONT_DESC = "Рисовать окна чата другим игровым шрифтом и, если хотите, текст всех окон одного "
    .. "размера."
L.CHATFONT_FONT = "Шрифт"
L.CHATFONT_FONT_DESC = "Шрифт окон чата."
L.CHATFONT_INPUT = "Поле ввода"
L.CHATFONT_INPUT_DESC = "Использовать этот шрифт и для текста, который вы вводите в поле чата. Его "
    .. "размер не меняется."
L.CHATFONT_SIZE_SLIDER = "Размер"
L.CHATFONT_SIZE = "Размер текста"
L.CHATFONT_SIZE_DESC = "Задать этот размер текста сразу всем окнам чата, включая окна шепота и "
    .. "новые окна. При выключении каждое окно сохраняет свой размер."

-- ChatBorder
L.CHATBORDER_TITLE = "Рамка чата"
L.CHATBORDER_DESC = "Рисовать рамку вокруг каждого окна чата из игровой графики рамок, при любом фоне "
    .. "окна."
L.CHATBORDER_STYLE = "Рамка"
L.CHATBORDER_STYLE_DESC = "Рамка вокруг окон чата из графики игры."
L.CHATBORDER_STYLE_THIN = "Тонкая" -- the tooltip border
L.CHATBORDER_STYLE_STONE = "Каменная" -- the dialog border
L.CHATBORDER_STYLE_GOLD = "Золотая" -- the gold dialog border
L.CHATBORDER_COLOR = "Цвет"
L.CHATBORDER_COLOR_DESC = "Цвет рамки. «По умолчанию» оставляет графику такой, какой ее рисует игра."
L.CHATBORDER_COLOR_DEFAULT = "По умолчанию"
L.CHATBORDER_COLOR_CLASS = "Цвет класса"
L.CHATBORDER_COLOR_GOLD = "Золотой"
L.CHATBORDER_COLOR_GRAY = "Серый"
L.CHATBORDER_COLOR_BLACK = "Черный"
L.CHATBORDER_COLOR_BLUE = "Синий"
L.CHATBORDER_COLOR_GREEN = "Зеленый"
L.CHATBORDER_COLOR_RED = "Красный"
L.CHATBORDER_OPACITY = "Непрозрачность"
L.CHATBORDER_OPACITY_DESC = "Насколько плотная рамка. Чем меньше значение, тем лучше сквозь нее видна игра."
L.CHATBORDER_FADE = "Затухать вместе с чатом"
L.CHATBORDER_FADE_DESC = "Приглушать рамку, когда курсор покидает окно чата, как игра приглушает "
    .. "вкладки окна, и возвращать ее, когда курсор снова над чатом."
L.CHATBORDER_SECTION_EDITBOX = "Поле ввода"
L.CHATBORDER_EDITBOX = "С полем ввода"
L.CHATBORDER_EDITBOX_DESC = "Рисовать поле ввода чата с такой же рамкой, соединенной с рамкой окна "
    .. "чата, вместо собственного поля игры."
L.CHATBORDER_EDITBOX_CHANNEL = "Цвет чата при наборе"
L.CHATBORDER_EDITBOX_CHANNEL_DESC = "Во время набора окрашивать рамку поля ввода в цвет чата, в "
    .. "который вы пишете, например зеленым для гильдии и розовым для шепота, как игра подсвечивает "
    .. "свое поле."
L.CHATBORDER_FADE_OPACITY = "Непрозрачность при затухании"
L.CHATBORDER_FADE_OPACITY_DESC = "Насколько плотная рамка, пока курсор не над чатом. Чем меньше "
    .. "значение, тем лучше сквозь нее видна игра."

-- PersistentChat
L.PERSISTENTCHAT_TITLE = "Чат без затухания" -- Persistent Chat up to 1.4.0
L.PERSISTENTCHAT_DESC = "Оставлять текст чата на экране, а не убирать его через некоторое время."

-- HideCombatLogTab
L.HIDECOMBATLOGTAB_TITLE = "Скрыть вкладку журнала боя"
L.HIDECOMBATLOGTAB_DESC = "Убирать вкладку журнала боя из окна чата, пока журнал закреплен там. Сам "
    .. "журнал продолжает работать."

-- MovableCombatLogTab
L.MOVABLECOMBATLOGTAB_TITLE = "Перемещаемая вкладка журнала боя"
L.MOVABLECOMBATLOGTAB_DESC = "Разрешить перетаскивать вкладку журнала боя в любое место среди вкладок "
    .. "чата, даже после созданных вами, а не держать ее сразу после «Общего»."

-- ChatTabResize (Chat Tabs)
L.CHATTABS_TITLE = "Вкладки чата"
L.CHATTABS_RESIZE = "Размер перетаскиванием вкладки"
L.CHATTABS_HIDE = "Скрыть вкладки"
L.CHATTABS_COMBATLOG = "Вкладка журнала боя"
L.CHATTABS_COMBATLOG_DESC = "Позволяет перетаскивать вкладку журнала боя в любое место среди "
    .. "вкладок чата или скрывает ее. Сам журнал продолжает работать."
L.CHATTABS_COMBATLOG_MODE = "Вкладка"
L.CHATTABS_COMBATLOG_MODE_DESC = "«Перемещаемая» позволяет перетащить вкладку в любое место среди "
    .. "вкладок чата, даже после созданных вами. «Скрыта» убирает ее с окна чата, пока журнал "
    .. "закреплен в нем."
L.CHATTABS_COMBATLOG_MOVABLE = "Перемещаемая"
L.CHATTABS_COMBATLOG_HIDDEN = "Скрыта"
L.CHATTABRESIZE_TITLE = "Размер чата перетаскиванием вкладки"
L.CHATTABRESIZE_DESC = "Перетаскивайте вкладку «Общий» вверх или вниз, чтобы сделать основное окно "
    .. "чата выше или ниже."
L.CHATTABRESIZE_NOTICE = "Новая высота действует до перезагрузки."
L.CHATTABRESIZE_NOTICE_DESC = "Режим редактирования хранит высоту окна чата и возвращает ее после "
    .. "/reload или смены макета. Задайте ее в режиме редактирования, чтобы сохранить."
L.CHATTABRESIZE_SAVE = "Сохранять в режиме редактирования"
L.CHATTABRESIZE_SAVE_DESC = "Сохранять новую высоту в вашем макете режима редактирования, когда вы "
    .. "отпускаете вкладку, чтобы она держалась так же, как высота, заданная в режиме "
    .. "редактирования. В бою она сохраняется после его окончания."
L.CHATTABRESIZE_PRESET = "Высоту нельзя сохранить в одном из стандартных макетов игры."
L.CHATTABRESIZE_PRESET_DESC = "Ваш макет режима редактирования входит в игру, и изменить его нельзя, "
    .. "поэтому новая высота действует до перезагрузки. Создайте свой макет в режиме "
    .. "редактирования, и высота будет сохраняться в нем."

-- HideChatButtons
L.HIDECHATBUTTONS_TITLE = "Скрыть кнопки чата"
L.HIDECHATBUTTONS_DESC = "Скрывать кнопки рядом с окном чата, пока курсор не над чатом; они "
    .. "появляются и исчезают вместе с его вкладками."

-- HideChatTabs
L.HIDECHATTABS_TITLE = "Скрыть вкладки чата"
L.HIDECHATTABS_DESC = "Скрывать вкладки окон чата, пока курсор не над чатом; они появляются и "
    .. "исчезают, как их приглушает игра. Вкладка с новым сообщением по-прежнему мигает, а по "
    .. "скрытой вкладке можно щелкать."

-- ChatToggle
L.CHATTOGGLE_TITLE = "Переключатель чата"
L.CHATTOGGLE_DESC = "Добавить под кнопками чата кнопку, которая скрывает окна чата, их вкладки "
    .. "и кнопки рядом с ними и показывает их снова."
L.CHATTOGGLE_HIDE = "Скрыть чат"
L.CHATTOGGLE_SHOW = "Показать чат"
L.CHATTOGGLE_BINDING = "Скрыть или показать чат"

-- EditBoxOnTop (Chat Edit Box)
L.CHATEDITBOX_TITLE = "Поле ввода чата"
L.EDITBOXONTOP_TITLE = "Поле ввода сверху"
L.EDITBOXONTOP_DESC = "Ставить поле ввода чата над вкладками окна чата, а не под окном."

-- UndimmedEditBox
L.UNDIMMEDEDITBOX_TITLE = "Поле ввода без затемнения"
L.UNDIMMEDEDITBOX_DESC = "Не затемнять поле ввода чата, пока вы ничего не печатаете."
L.UNDIMMEDEDITBOX_NOT_IM = "Нужно выбрать \"Система мгновенных сообщений\" в настройке \"Стиль чата\"."
L.UNDIMMEDEDITBOX_NOT_IM_DESC = "При другом стиле чата игра скрывает поле ввода, пока вы не начнете "
    .. "печатать, так что затемнять нечего."

-- ChatLinkTooltips
L.CHATLINKTOOLTIPS_TITLE = "Подсказки ссылок в чате"
L.CHATLINKTOOLTIPS_DESC = "Показывать подсказку предмета, заклинания, задания или другой ссылки в "
    .. "чате, пока на нее наведена мышь, без щелчка."
L.CHATLINKTOOLTIPS_POSITION = "Положение"
L.CHATLINKTOOLTIPS_POSITION_DESC = "Где показывать подсказку: у курсора мыши или там, где игра "
    .. "показывает свои подсказки."
L.CHATLINKTOOLTIPS_AT_CURSOR = "У курсора"

-- Mentions
L.MENTIONS_TITLE = "Упоминания"
L.MENTIONS_DESC = "Выделять цветом ваше имя и ваши ключевые слова, когда другие игроки пишут их в каналах, "
    .. "речи, крике, в чате гильдии, группы, рейда или подземелья, и проигрывать звук."
L.MENTIONS_NAME = "Ваше имя"
L.MENTIONS_NAME_DESC = "Выделять цветом имя вашего персонажа, а не только ключевые слова."
L.MENTIONS_WORDS = "Ключевые слова"
L.MENTIONS_WORDS_BUTTON = "Задать слова"
L.MENTIONS_WORDS_DESC = "Слова, которые выделяются цветом кроме вашего имени, например «хил» или «LFM BRD». "
    .. "Считаются только целые слова, регистр букв не важен."
L.MENTIONS_WORDS_PROMPT = "Ключевые слова для выделения в чате, через запятую. Оставьте пустым, чтобы их не было."
L.MENTIONS_WORDS_SET = "Упоминания: в чате выделяются %s."
L.MENTIONS_WORDS_CLEARED = "Упоминания: ключевых слов больше нет."
L.MENTIONS_COLOR = "Цвет"
L.MENTIONS_COLOR_DESC = "Цвет вашего имени и ключевых слов в строке чата."
L.MENTIONS_COLOR_ORANGE = "Оранжевый"
L.MENTIONS_COLOR_GOLD = "Золотой"
L.MENTIONS_COLOR_RED = "Красный"
L.MENTIONS_COLOR_GREEN = "Зеленый"
L.MENTIONS_COLOR_WHITE = "Белый"
L.MENTIONS_SOUND_DESC = "Звук, который проигрывается, когда вас упоминают. Упоминания в течение двух секунд "
    .. "после звука звука не дают."
L.MENTIONS_FLASH = "Мигание на панели задач"
L.MENTIONS_FLASH_DESC = "Мигать значком игры на панели задач, когда вас упоминают, пока игра в фоне."
L.MENTIONS_SAMPLE = "%s, идешь с нами в Мертвые копи? Гайд на www.wowhead.com"

-- WhisperWindow
L.WHISPERWINDOW_TITLE = "Окно шепота"
L.WHISPERWINDOW_DESC = "Держать шепот в отдельном окне – по разговору на каждого собеседника, с полем "
    .. "для ответа. Разговоры сохраняются для каждого персонажа."
L.WHISPERWINDOW_WINDOW_TITLE = "Шепот"
L.WHISPERWINDOW_SECTION_WINDOW = "Окно"
L.WHISPERWINDOW_SECTION_OPACITY = "Непрозрачность"
L.WHISPERWINDOW_OPEN = "Открывать при шепоте"
L.WHISPERWINDOW_OPEN_DESC = "Открывать окно, когда приходит шепот или когда вы шепчете кому-то из "
    .. "чата. В бою ожидает окончания боя."
L.WHISPERWINDOW_HIDE = "Скрывать шепот в чате"
L.WHISPERWINDOW_HIDE_DESC = "Не показывать в окнах чата шепот и автоответы «Нет на месте» и «Не "
    .. "беспокоить», раз они уже есть в окне шепота. Шепот, текст которого скрывает игра, все равно "
    .. "показывается в чате."
L.WHISPERWINDOW_BUTTON = "Кнопка в чате"
L.WHISPERWINDOW_BUTTON_DESC = "Добавить рядом с окном чата кнопку, которая открывает окно шепота и "
    .. "считает непрочитанный шепот."
L.WHISPERWINDOW_BUTTON_HIDDEN = "Кнопки чата скрыты, поэтому кнопка в чате не видна."
L.WHISPERWINDOW_BUTTON_HIDDEN_DESC = "Кнопки Blizzard рядом с окном чата скрыты, скорее всего другой "
    .. "модификацией чата, а кнопка в чате стоит вместе с ними. Открывайте окно командой "
    .. "/fpp whispers или кнопкой «Показать» ниже."
L.WHISPERWINDOW_ALPHA = "На месте"
L.WHISPERWINDOW_ALPHA_DESC = "Насколько плотное окно, пока вы стоите на месте, наводите на него "
    .. "курсор или пишете в нем. Чем меньше значение, тем лучше сквозь него видна игра."
L.WHISPERWINDOW_MOVING = "В движении"
L.WHISPERWINDOW_MOVING_DESC = "Насколько плотным выглядит окно, пока вы двигаетесь вне боя."
L.WHISPERWINDOW_COMBAT = "В бою"
L.WHISPERWINDOW_COMBAT_DESC = "Насколько плотным выглядит окно в бою."
L.WHISPERWINDOW_SHOW = "Шепот"
L.WHISPERWINDOW_SHOW_BUTTON = "Показать"
L.WHISPERWINDOW_SHOW_DESC = "Открыть окно шепота."
L.WHISPERWINDOW_CLEAR = "Очистить"
L.WHISPERWINDOW_CLEAR_NAME = "Сохраненные разговоры"
L.WHISPERWINDOW_CLEAR_DESC = "Забыть все разговоры этого персонажа."
L.WHISPERWINDOW_CLEAR_CONFIRM = "Забыть все разговоры этого персонажа?"
L.WHISPERWINDOW_COMMAND = "открыть окно шепота на разговоре с указанным именем"
L.WHISPERWINDOW_COMMAND_USAGE = "[name]"
L.WHISPERWINDOW_TOOLTIP = "Шепот"
L.WHISPERWINDOW_TOOLTIP_DESC = "Открыть ваши разговоры."
L.WHISPERWINDOW_SUMMARY = { "%d разговор", "%d разговора", "%d разговоров" } -- how many
L.WHISPERWINDOW_SUMMARY_UNREAD = "%s, непрочитанных: %d" -- "3 conversations", unread whispers
L.WHISPERWINDOW_PREVIEW_YOU = "Вы: %s" -- your last whisper, in the list
L.WHISPERWINDOW_REPLY_HINT = "Шепнуть: %s" -- name
L.WHISPERWINDOW_UNREAD = "Новых: %d" -- unread whispers in a conversation
L.WHISPERWINDOW_NONE = "Разговор не выбран."
L.WHISPERWINDOW_YOU = "Вы"
L.WHISPERWINDOW_LINE = "%s %s: %s" -- time, who, the whisper
L.WHISPERWINDOW_INFO_LINE = "%s %s" -- time, what happened
L.WHISPERWINDOW_FULL_NAME = "%s %s" -- first name, surname
L.WHISPERWINDOW_LEVEL = "Уровень %d"
L.WHISPERWINDOW_PLAYING = "Играет: %s" -- a Battle.net friend's character
L.WHISPERWINDOW_GUILD_NAME = "<%s>" -- their guild, as Blizzard's tooltips show it
L.WHISPERWINDOW_FRIEND = "Друг"
L.WHISPERWINDOW_GUILD = "Гильдия"
L.WHISPERWINDOW_OFFLINE = "Не в сети"
L.WHISPERWINDOW_UNKNOWN = "Уровень и зона видны для друзей, согильдийцев и игроков поблизости."
L.WHISPERWINDOW_AFK = "Нет на месте: %s" -- the away message
L.WHISPERWINDOW_DND = "Не беспокоить: %s" -- the busy message
L.WHISPERWINDOW_INVITE = "Пригласить"
L.WHISPERWINDOW_MENU_COMBAT = "Остальное после боя" -- a gray line in the short menu a name gets in combat
L.WHISPERWINDOW_REMOVE = "Удалить разговор"
L.WHISPERWINDOW_REMOVE_CONFIRM = "Забыть разговор с игроком %s?" -- name
L.WHISPERWINDOW_NEW = "Новый шепот"
L.WHISPERWINDOW_NEW_PROMPT = "Кому шепнуть?"
L.WHISPERWINDOW_LOCKED = "Сейчас здесь чат ограничен."
L.WHISPERWINDOW_TEST = "Предпросмотр разговора"
L.WHISPERWINDOW_TEST_BUTTON = "Отправить"
L.WHISPERWINDOW_TEST_DESC = "Добавить в окно шепота вымышленный разговор – несколько реплик с "
    .. "друидом из ночных эльфов, – чтобы посмотреть, как он выглядит. Окно при этом не открывается, "
    .. "поэтому его шепот считается непрочитанным на кнопке в чате. Ответы на него никуда не уходят."
L.WHISPERWINDOW_TEST_NAME = "Тестик Луношепот"
L.WHISPERWINDOW_TEST_RACE = "Ночной эльф"
L.WHISPERWINDOW_TEST_CLASS = "Друид"
L.WHISPERWINDOW_BNET_OFFLINE = "Этого друга Battle.net нет в сети."
