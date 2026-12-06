local _, ns = ...
local L = ns.NewLocale("ruRU")
if not L then
    return
end

-- FastLoot
L.FASTLOOT_TITLE = "Быстрый сбор добычи"
L.FASTLOOT_DESC = "При включенной настройке игры «Автоматический сбор добычи» забирать все сразу, "
    .. "не дожидаясь окна добычи."
L.FASTLOOT_BLIZZARD_OFF = "«Автоматический сбор добычи» выключен." -- a gray row under the checkbox, with a button
L.FASTLOOT_BLIZZARD_OFF_DESC = "«Автоматический сбор добычи» Blizzard выключен, поэтому быстрый сбор "
    .. "работает только "
    .. "при удержании клавиши автосбора (Shift)."
L.FASTLOOT_HIDE_WINDOW = "Скрывать окно добычи"
L.FASTLOOT_HIDE_WINDOW_DESC = "Скрывать окно добычи, пока все забирается сразу. Оно появится, как "
    .. "только останется то, что нужно забрать вручную."

-- AutoRepair
L.AUTOREPAIR_TITLE = "Авторемонт"
L.AUTOREPAIR_DESC = "Чинить все снаряжение при разговоре с торговцем, который умеет чинить, и "
    .. "сообщать в чате стоимость. Удерживайте клавишу пропуска, чтобы не чинить."
L.AUTOREPAIR_FUNDS = "Платить"
L.AUTOREPAIR_FUNDS_DESC = "Чьи деньги идут на ремонт."
L.AUTOREPAIR_FUNDS_GUILD_FIRST = "Из банка гильдии, затем свои"
L.AUTOREPAIR_FUNDS_GUILD = "Только из банка гильдии"
L.AUTOREPAIR_FUNDS_OWN = "Только свои деньги"
L.AUTOREPAIR_MIN_COST = "Минимальная стоимость"
L.AUTOREPAIR_MIN_COST_DESC = "Чинить, только если ремонт стоит не меньше этой суммы, чтобы короткая "
    .. "остановка у торговца не тратила каждый раз по нескольку медяков."
L.AUTOREPAIR_MIN_COST_ANY = "Любая"
L.AUTOREPAIR_KEY_DESC = "Удерживайте эту клавишу при разговоре с торговцем, чтобы не чинить снаряжение."
L.AUTOREPAIR_CHAT_DESC = "Сообщать в чате, сколько стоил ремонт или почему его не удалось оплатить."
L.AUTOREPAIR_REPAIRED = "Ремонт: %s." -- cost
L.AUTOREPAIR_REPAIRED_GUILD = "Ремонт за счет банка гильдии: %s." -- cost
L.AUTOREPAIR_NO_MONEY = "Недостаточно денег на ремонт (%s)." -- cost
L.AUTOREPAIR_NO_GUILD_MONEY = "Банк гильдии не может оплатить ремонт (%s)." -- cost

-- AutoOpen
L.AUTOOPEN_TITLE = "Автооткрытие контейнеров"
L.AUTOOPEN_DESC = "Самостоятельно открывать раковины, мешки, вскрытые сейфы и другие контейнеры "
    .. "в сумках."
L.AUTOOPEN_NOTICE = "Ждет конца боя, незаметности, произнесения заклинаний и открытых окон."
L.AUTOOPEN_NOTICE_DESC = "Ничего не открывается, пока вы сражаетесь, крадетесь или произносите "
    .. "заклинание, или пока открыто окно добычи, торговца, почты, банка, обмена или аукциона."
L.AUTOOPEN_FREE_SLOTS = "Оставлять свободные ячейки"
L.AUTOOPEN_FREE_SLOTS_DESC = "Ничего не открывать, пока свободных ячеек в сумках меньше этого "
    .. "числа, чтобы содержимому было куда деться."
L.AUTOOPEN_SPECIAL = "Открывать особые контейнеры"
L.AUTOOPEN_SPECIAL_DESC = "Открывать и те контейнеры, которые обычно оставляются на ваше "
    .. "усмотрение: мешки самоцветов с рейдовых и мировых боссов, праздничные подарки, а также "
    .. "сундуки и ящики с предметом для задания, рецептом или снаряжением."
L.AUTOOPEN_PICK_LOCKS = "Взлом замков правым щелчком"
L.AUTOOPEN_PICK_LOCKS_DESC = "Щелкните правой кнопкой мыши по запертому сейфу в сумке, чтобы "
    .. "применить к нему «Взлом замка», после чего он откроется."
L.AUTOOPEN_CHAT_DESC = "Сообщать в чате, что было открыто."
L.AUTOOPEN_OPENED = "Открыто: %s." -- one or more item links, each maybe with a count
L.AUTOOPEN_COUNT = "%s x%d" -- item link, how many
-- AutoSellJunk
L.AUTOSELLJUNK_TITLE = "Автопродажа хлама"
L.AUTOSELLJUNK_DESC = "Продавать серые предметы из сумок при разговоре с торговцем и сообщать в чате "
    .. "выручку. Удерживайте клавишу пропуска, чтобы не продавать."
L.AUTOSELLJUNK_BUYBACK = "Сохранять возможность выкупа"
L.AUTOSELLJUNK_BUYBACK_DESC = "Продавать хлама не больше, чем помещается в списке выкупа торговца "
    .. "рядом с тем, что вы продали сами, чтобы все проданное по ошибке можно было выкупить."
L.AUTOSELLJUNK_KEY_DESC = "Удерживайте эту клавишу при разговоре с торговцем, чтобы не продавать хлам."
L.AUTOSELLJUNK_CHAT_DESC = "Сообщать в чате, сколько предметов продано и за сколько, и сколько "
    .. "осталось непроданными, потому что список выкупа заполнен."
-- count, money; the forms go by the count
L.AUTOSELLJUNK_SOLD = {
    "Продан хлам: %d предмет за %s.",
    "Продан хлам: %d предмета за %s.",
    "Продан хлам: %d предметов за %s.",
}
-- count, money, how many were left; the forms go by the first count
L.AUTOSELLJUNK_SOLD_FULL = {
    "Продан хлам: %d предмет за %s. Список выкупа заполнен, не продано: %d.",
    "Продан хлам: %d предмета за %s. Список выкупа заполнен, не продано: %d.",
    "Продан хлам: %d предметов за %s. Список выкупа заполнен, не продано: %d.",
}
L.AUTOSELLJUNK_FULL = { -- count
    "Список выкупа заполнен, хлам не продан: %d предмет.",
    "Список выкупа заполнен, хлам не продан: %d предмета.",
    "Список выкупа заполнен, хлам не продан: %d предметов.",
}
-- Restock (Vendors' part)
L.RESTOCK_TITLE = "Автопополнение запасов"
L.RESTOCK_DESC = "Покупать боеприпасы и материалы для ваших заклинаний при разговоре с торговцем, "
    .. "который их продает, до выбранного количества, и сообщать в чате, сколько это стоило. "
    .. "Удерживайте клавишу пропуска, чтобы ничего не покупать."
L.RESTOCK_NOTICE_DESC = "Торговец, с которым вы заговорили в бою, пропускается, а покупки "
    .. "прекращаются, когда начинается бой."
L.RESTOCK_AMMO = "Боеприпасы"
L.RESTOCK_AMMO_DESC = "Докупать стрелы или пули из ячейки боеприпасов."
L.RESTOCK_AMMO_COUNT = "Боеприпасов с собой"
L.RESTOCK_AMMO_COUNT_DESC = "Сколько стрел или пуль держать при себе, считая все сумки."
L.RESTOCK_REAGENTS = "Материалы"
L.RESTOCK_REAGENTS_DESC = "Докупать каждый материал, который расходуют известные вам заклинания."
L.RESTOCK_STACKS = "Стопок с собой"
L.RESTOCK_STACKS_DESC = "Сколько полных стопок каждого материала держать при себе."
L.RESTOCK_STACKS_VALUE = { "%d стопка", "%d стопки", "%d стопок" } -- count
L.RESTOCK_LIMIT = "Лимит трат"
L.RESTOCK_LIMIT_DESC = "Сколько можно потратить у одного торговца. Остальное подождет до "
    .. "следующего визита."
L.RESTOCK_LIMIT_NONE = "Без лимита"
L.RESTOCK_KEY_DESC = "Удерживайте эту клавишу при разговоре с торговцем, чтобы ничего не покупать."
L.RESTOCK_CHAT_DESC = "Сообщать в чате, что куплено и сколько это стоило, а также что осталось "
    .. "некупленным из-за лимита трат или нехватки денег."
L.RESTOCK_BOUGHT = "Запасы пополнены: %s за %s." -- the items bought, money
L.RESTOCK_COUNT = "%s x%d" -- item link, how many
L.RESTOCK_LIMIT_LEFT = "Лимит трат исчерпан, не куплено: %s." -- the items
L.RESTOCK_NO_MONEY = "Не хватает денег на пополнение: %s." -- the items

-- Gathering
L.GATHERING_TITLE = "Сбор"
L.GATHERING_DESC = "Держать включенным «Поиск минералов» или «Поиск трав» и видеть в подсказке навык, "
    .. "который нужен для травы, жилы, шкуры или замка."

-- GatheringTracking
L.KEEPTRACKING_TITLE = "Не выключать поиск"
L.GATHERINGTRACKING_TITLE = "Поиск ресурсов"
L.GATHERINGTRACKING_DESC = "Держать включенным «Поиск минералов» или «Поиск трав»: включать снова "
    .. "после входа в игру, смены зоны или смерти и, если хотите, чередовать их. Дворфы могут "
    .. "добавить «Поиск сокровищ»."
L.GATHERINGTRACKING_TRACK = "Отслеживать"
L.GATHERINGTRACKING_TRACK_DESC = "Какое отслеживание держать включенным. Игра отслеживает что-то одно, "
    .. "поэтому оба вида включаются по очереди."
L.GATHERINGTRACKING_TRACK_BOTH = "Минералы и травы"
L.GATHERINGTRACKING_TRACK_MINERALS = "Только минералы"
L.GATHERINGTRACKING_TRACK_HERBS = "Только травы"
L.GATHERINGTRACKING_REAPPLY = "Включать снова"
L.GATHERINGTRACKING_REAPPLY_DESC = "Снова включать отслеживание после входа в игру, смены зоны или "
    .. "воскрешения, если ничего не отслеживается: то, что было включено последним, а иначе "
    .. "выбранное здесь."
L.GATHERINGTRACKING_TREASURE = "Поиск сокровищ"
L.GATHERINGTRACKING_TREASURE_DESC = "Держать включенным и «Поиск сокровищ» дворфов. Он чередуется с "
    .. "выбранным выше отслеживанием или остается единственным, если вы не знаете ни того, ни другого."
L.GATHERINGTRACKING_SWAP = "Чередовать"
L.GATHERINGTRACKING_SWAP_DESC = "Переключаться между выбранными видами отслеживания, пока один из "
    .. "них включен. Ожидает во время боя, произнесения заклинаний и полетов."
L.GATHERINGTRACKING_SWAP_EVERY_NAME = "Переключать каждые"
L.GATHERINGTRACKING_SWAP_EVERY_DESC = "Сколько ждать между переключениями."
L.GATHERINGTRACKING_MUTE_SWAP = "Без звука переключения"
L.GATHERINGTRACKING_MUTE_SWAP_DESC = "Выключать звуковые эффекты игры на мгновение при "
    .. "переключении, чтобы заглушить заклинание поиска. Другой звук, играющий в этот момент, "
    .. "может оборваться."
L.GATHERINGTRACKING_ANNOUNCE = "Сообщать о включении"
L.GATHERINGTRACKING_ANNOUNCE_DESC = "Сообщать в чате, когда отслеживание включено снова за вас, как "
    .. "только игра покажет его включенным. Полезно, если эффект отслеживания скрыт."
L.GATHERINGTRACKING_ANNOUNCED = "Снова включено: %s." -- a tracking spell's name
L.GATHERINGTRACKING_CHAT_DESC = "Сообщать в чате, когда игра не дает модулю сменить отслеживание."
L.GATHERINGTRACKING_FAILED = "Модулю «Не выключать поиск» не удалось сменить отслеживание: %s" -- error
L.GATHERINGTRACKING_BLOCKED = "Игра запретила модулю «Не выключать поиск» менять отслеживание. Он не "
    .. "будет работать до /reload."

-- SmallHelpers
L.SMALLHELPERS_TITLE = "Мелкие помощники"
L.SMALLHELPERS_DESC = "Убирать оружие, покидать тело на полях боя, пропускать ролики, держать "
    .. "спутника рядом, менять экипировку вместе с талантами и следовать за устройством звука."

-- AutoStow
L.AUTOSTOW_TITLE = "Автоубирание оружия"
L.AUTOSTOW_DESC = "Убирать оружие, если оно было в руках несколько секунд вне боя, – неважно, "
    .. "осталось оно после боя или вы достали его сами."
L.AUTOSTOW_DELAY = "Задержка"
L.AUTOSTOW_DELAY_DESC = "Сколько оружие остается в руках после боя или после того, как вы его "
    .. "достали, прежде чем будет убрано."
L.AUTOSTOW_OUTSIDE_ONLY = "Только вне подземелий"
L.AUTOSTOW_OUTSIDE_ONLY_DESC = "Не убирать оружие в подземельях, рейдах и на полях боя, где "
    .. "следующий бой всегда рядом."

-- AutoDismount
L.AUTODISMOUNT_TITLE = "Автоспешивание"
L.AUTODISMOUNT_DESC = "Спешиваться или вставать, когда действие не удается, потому что вы верхом "
    .. "или сидите: произнесение заклинания, полет или сбор добычи."
L.AUTODISMOUNT_DISMOUNT = "Спешиваться"
L.AUTODISMOUNT_DISMOUNT_DESC = "Спешиваться, когда вы верхом произносите заклинание, говорите с "
    .. "распорядителем полетов или атакуете."
L.AUTODISMOUNT_STAND = "Вставать"
L.AUTODISMOUNT_STAND_DESC = "Вставать, когда вы сидя произносите заклинание, собираете добычу или "
    .. "атакуете."
L.AUTODISMOUNT_UNSHIFT = "Выходить из облика"
L.AUTODISMOUNT_UNSHIFT_DESC = "Выходить из облика, например облика медведя или кошки у друида, когда "
    .. "вы произносите заклинание, недоступное в нем."

-- AutoCompanion
L.AUTOCOMPANION_TITLE = "Автопризыв спутника"
L.AUTOCOMPANION_DESC = "Призывать одного из ваших спутников, когда рядом никого нет, например после "
    .. "входа в игру, смерти, полета или спешивания. Отпущенный вами спутник не вернется, пока вы не "
    .. "смените зону."
L.AUTOCOMPANION_PET = "Спутник"
L.AUTOCOMPANION_PET_DESC = "Какого спутника призывать. «Последний призванный» возвращает того, кто "
    .. "был с вами, а пока такого нет, случайного избранного."
L.AUTOCOMPANION_PET_LAST = "Последний призванный"
L.AUTOCOMPANION_PET_FAVORITE = "Случайный избранный"
L.AUTOCOMPANION_PET_RANDOM = "Случайный"
L.AUTOCOMPANION_INSTANCES = "В подземельях и рейдах"
L.AUTOCOMPANION_INSTANCES_DESC = "Призывать спутника и в подземельях и рейдах."
L.AUTOCOMPANION_NOTICE = "Ждет, пока вы в бою, верхом, в незаметности, произносите заклинание, едите "
    .. "или выбрали целью врага."
L.AUTOCOMPANION_NOTICE_DESC = "Никогда не призывает на полях боя и аренах и сразу после того, как вы "
    .. "сами отпустили спутника."
L.AUTOCOMPANION_BLOCKED = "Игра запретила модулю «Автопризыв спутника» призвать спутника."
L.AUTOCOMPANION_BLOCKED_DESC = "Он не будет работать до /reload."

-- TalentGear
L.TALENTGEAR_TITLE = "Экипировка по талантам"
L.TALENTGEAR_DESC = "Надевать один из ваших комплектов экипировки при переключении между первым и "
    .. "вторым набором талантов. Комплекты создаются в окне «Управление экипировкой», а выбор "
    .. "хранится отдельно для каждого персонажа."
L.TALENTGEAR_PRIMARY = "Первый набор талантов"
L.TALENTGEAR_SECONDARY = "Второй набор талантов"
L.TALENTGEAR_SET_DESC = "Выберите комплект экипировки, который надевается при переключении на эти таланты."
L.TALENTGEAR_NONE = "Нет"
L.TALENTGEAR_NOTICE = "В бою экипировку менять нельзя, поэтому комплект надевается после окончания боя."
L.TALENTGEAR_CHAT_DESC = "Сообщать в чате, какой комплект экипировки надет."
L.TALENTGEAR_EQUIPPED = "Надет комплект «%s»."

-- MountGear
L.MOUNTGEAR_TITLE = "Снаряжение для верховой езды"
L.MOUNTGEAR_DESC = "Надевать из сумок снаряжение, которое ускоряет транспорт, когда вы садитесь "
    .. "на него, а свое — обратно, когда спешиваетесь."
L.MOUNTGEAR_NOTICE_DESC = "В бою снаряжение менять нельзя, поэтому если вы спешились во время боя, "
    .. "ваше снаряжение наденется, когда бой закончится. Снова надетым аксессуаром нельзя "
    .. "воспользоваться 30 секунд, как и любым надетым аксессуаром. Надевается только снаряжение, "
    .. "уже привязанное к вам."
L.MOUNTGEAR_TRINKET = "Аксессуар"
L.MOUNTGEAR_TRINKET_DESC = "Надевать «Морковка на палочке»."
L.MOUNTGEAR_TRINKET_SLOT = "Ячейка аксессуара"
L.MOUNTGEAR_TRINKET_SLOT_DESC = "Какой из двух ваших аксессуаров заменяет «Морковка на палочке»."
L.MOUNTGEAR_TRINKET_UPPER = "Верхняя"
L.MOUNTGEAR_TRINKET_LOWER = "Нижняя"
L.MOUNTGEAR_TRINKET_NO_USE = "Беречь аксессуары с применением"
L.MOUNTGEAR_TRINKET_NO_USE_DESC = "Заменять сначала пустую ячейку, затем аксессуар, который нельзя "
    .. "применить, а не тот, который можно, чтобы он сохранил восстановление. Иначе решает «Ячейка "
    .. "аксессуара»."
L.MOUNTGEAR_GLOVES = "Перчатки"
L.MOUNTGEAR_GLOVES_DESC = "Надевать перчатки с чарами «Чары для перчаток: верховая езда»."
L.MOUNTGEAR_BOOTS = "Обувь"
L.MOUNTGEAR_BOOTS_DESC = "Надевать обувь, на которой «Мифриловые шпоры»."
L.MOUNTGEAR_INSTANCES = "В подземельях и на полях боя"
L.MOUNTGEAR_INSTANCES_DESC = "Менять снаряжение и в подземельях, рейдах и на полях боя. Если "
    .. "выключено, там остается ваше снаряжение."
L.MOUNTGEAR_CHAT_DESC = "Сообщать в чате, когда не удалось снова надеть ваше снаряжение."
L.MOUNTGEAR_MISSING = "Не удалось снова надеть %s: этого предмета нет в сумках." -- an item link
L.MOUNTGEAR_BAGS_FULL = "Сумки заполнены, поэтому %s остается на вас." -- an item link

-- AutoGossip
L.AUTOGOSSIP_TITLE = "Автовыбор в диалоге"
L.AUTOGOSSIP_DESC = "Выбирать за вас единственный вариант диалога NPC, чтобы банк, лавка, "
    .. "наставник или карта полетов открывались сразу."
L.AUTOGOSSIP_SECTION_NPCS = "Выбирать для"
L.AUTOGOSSIP_BANKER = "Банкиры"
L.AUTOGOSSIP_BANKER_DESC = "Открывать банк."
L.AUTOGOSSIP_VENDOR = "Торговцы и ремонт"
L.AUTOGOSSIP_VENDOR_DESC = "Открывать лавку."
L.AUTOGOSSIP_TRAINER = "Наставники"
L.AUTOGOSSIP_TRAINER_DESC = "Открывать список навыков наставника."
L.AUTOGOSSIP_TAXI = "Распорядители полетов"
L.AUTOGOSSIP_TAXI_DESC = "Открывать карту полетов."
L.AUTOGOSSIP_STABLE = "Смотрители стойл"
L.AUTOGOSSIP_STABLE_DESC = "Открывать стойло."
L.AUTOGOSSIP_OTHER = "Другие NPC"
L.AUTOGOSSIP_OTHER_DESC = "Выбирать единственный вариант у любого другого NPC, даже если его текст "
    .. "вы, возможно, хотели бы прочитать. Вариант, который стоит золота, все равно сначала "
    .. "спросит вас, а таверна никогда не становится вашим домом."
L.AUTOGOSSIP_KEY_DESC = "Удерживайте эту клавишу при разговоре с NPC, чтобы выбирать варианты самому."
-- AUTOGOSSIP_TITLE_STABLE is left to enUS: it's matched against the client's own text.

-- Invites (its parts are AutoDecline, below, AutoAcceptInvites, and WhisperInvite)
L.INVITES_TITLE = "Приглашения"
L.INVITES_DESC = "Отвечать за вас на приглашения в группу, приглашать игроков, которые просят об этом "
    .. "шепотом, и отклонять дуэли и приглашения в гильдию."

-- AutoDecline
L.AUTODECLINE_TITLE = "Автоотказ"
L.AUTODECLINE_DESC = "Сразу отклонять вызовы на дуэль, а по желанию и приглашения в гильдию и "
    .. "хартии гильдий, чтобы окно запроса не мешало."
L.AUTODECLINE_DUELS = "Дуэли"
L.AUTODECLINE_DUELS_DESC = "Отклонять вызовы на дуэль."
L.AUTODECLINE_GUILD_INVITES = "Приглашения в гильдию"
L.AUTODECLINE_GUILD_INVITES_DESC = "Отклонять также приглашения в гильдию, даже от друзей."
L.AUTODECLINE_GUILD_CHARTERS = "Хартии гильдий"
L.AUTODECLINE_GUILD_CHARTERS_DESC = "Отклонять также просьбы подписать хартию гильдии, даже от друзей. "
    .. "Ваша собственная хартия по-прежнему открывается."
L.AUTODECLINE_ALLOW_FRIENDS = "Кроме друзей и согильдийцев"
L.AUTODECLINE_ALLOW_FRIENDS_DESC = "Пропускать вызовы на дуэль от ваших друзей, друзей Battle.net и "
    .. "согильдийцев."
L.AUTODECLINE_CHAT_DESC = "Сообщать в чате, чей вызов, приглашение или хартия были отклонены."
L.AUTODECLINE_DECLINED = "Отклонен вызов на дуэль: %s." -- player name
L.AUTODECLINE_DECLINED_INVITE = "Отклонено приглашение в группу: %s." -- player name
L.AUTODECLINE_DECLINED_GUILD_INVITE = "Отклонено приглашение в гильдию: %s." -- player name
L.AUTODECLINE_DECLINED_CHARTER = "Отклонена просьба подписать хартию: %s." -- player name
L.AUTODECLINE_SOMEONE = "кто-то"

-- AutoAcceptInvites (Party Invites)
L.PARTYINVITES_TITLE = "Приглашения в группу"
L.PARTYINVITES_DESC = "Принимать приглашения в группу от друзей и согильдийцев, а по желанию "
    .. "отклонять приглашения всех остальных."
L.PARTYINVITES_DECLINE = "Отклонять другие приглашения"
L.PARTYINVITES_DECLINE_DESC = "Сразу отклонять приглашения в группу, которые не принимаются выше, "
    .. "чтобы окно запроса не мешало."
L.PARTYINVITES_SPARE_DESC = "Оставлять вам приглашения от ваших друзей, друзей Battle.net и "
    .. "согильдийцев, если они не принимаются выше."
L.PARTYINVITES_CHAT_DESC = "Сообщать в чате, чье приглашение принято или отклонено либо оставлено "
    .. "вам из-за очереди."
L.AUTOACCEPT_TITLE = "Автопринятие приглашений"
L.AUTOACCEPT_FRIENDS = "Друзья"
L.AUTOACCEPT_FRIENDS_DESC = "Принимать приглашения от тех, кто в вашем списке друзей, и от друзей "
    .. "Battle.net."
L.AUTOACCEPT_GUILD = "Согильдийцы"
L.AUTOACCEPT_GUILD_DESC = "Принимать приглашения от членов вашей гильдии."
L.AUTOACCEPT_NOTICE_DESC = "Приглашение, пришедшее во время боя, принимается, когда бой закончится. "
    .. "Приглашение, которое выведет вас из очереди, например в подземелье или на поле боя, "
    .. "или в котором спрашивается ваша роль, остается вам."
L.AUTOACCEPT_JOINED = "Принято приглашение в группу: %s." -- player name
L.AUTOACCEPT_QUEUED = "Приглашение в группу оставлено вам, иначе вы выйдете из очереди: %s." -- player name
L.AUTOACCEPT_SOMEONE = "кто-то"

-- WhisperInvite
L.WHISPERINVITE_TITLE = "Приглашение по шепоту"
L.WHISPERINVITE_DESC = "Приглашать игроков в группу, когда они шепчут вам «inv», «invite» или ваше "
    .. "собственное ключевое слово."
L.WHISPERINVITE_FROM = "Приглашать"
L.WHISPERINVITE_FROM_DESC = "Чей шепот получает приглашение. Друзья — это ваш список друзей и "
    .. "друзья Battle.net."
L.WHISPERINVITE_FROM_KNOWN = "Друзей и согильдийцев"
L.WHISPERINVITE_FROM_FRIENDS = "Только друзей"
L.WHISPERINVITE_FROM_ANYONE = "Всех"
L.WHISPERINVITE_CONVERT = "Преобразовывать в рейд, если группа полна"
L.WHISPERINVITE_CONVERT_DESC = "Превращать полную группу в рейд, чтобы игрок мог вступить. В рейде "
    .. "большинство заданий не засчитывает убийства и добычу."
L.WHISPERINVITE_KEYWORD = "Свое ключевое слово"
L.WHISPERINVITE_KEYWORD_BUTTON = "Задать слово"
L.WHISPERINVITE_KEYWORD_DESC = "Слово, которое тоже дает приглашение, кроме «inv» и «invite», "
    .. "например «123». Регистр букв не важен. Оставьте пустым, чтобы его не было."
L.WHISPERINVITE_KEYWORD_PROMPT = "Ключевое слово для приглашения, кроме inv и invite. Оставьте "
    .. "пустым, чтобы его не было."
L.WHISPERINVITE_KEYWORD_SET = "Приглашение по шепоту: шепот «%s» тоже дает приглашение." -- the keyword
L.WHISPERINVITE_KEYWORD_CLEARED = "Приглашение по шепоту: теперь приглашение дают только «inv» и «invite»."
L.WHISPERINVITE_CHAT_DESC = "Сообщать в чате, кого вы пригласили и кто просил, пока группа была полна."
L.WHISPERINVITE_INVITED = "Приглашен по просьбе в шепоте: %s." -- player name
L.WHISPERINVITE_CONVERTED = "Группа преобразована в рейд, приглашен: %s." -- player name
L.WHISPERINVITE_FULL = "Просьба о приглашении в шепоте, но группа полна: %s." -- player name

-- AutoConfirm
L.AUTOCONFIRM_TITLE = "Автоподтверждение"
L.AUTOCONFIRM_DESC = "Отвечать «Да» на запрос, который появляется перед заменой чар на предмете, "
    .. "чтобы при повышении навыка наложения чар на каждые чары уходил один щелчок. Также может "
    .. "подтверждать надевание предмета, который от этого становится персональным."
L.AUTOCONFIRM_REPLACE = "Замена чар"
L.AUTOCONFIRM_REPLACE_DESC = "Подтверждать чары, которые заменяют уже наложенные на предмет."
L.AUTOCONFIRM_BIND = "Привязка предмета"
L.AUTOCONFIRM_BIND_DESC = "Подтверждать чары, которые делают предмет персональным. После этого "
    .. "предмет нельзя будет передать или выставить на аукцион."
L.AUTOCONFIRM_TRADEBIND = "Привязка при обмене"
L.AUTOCONFIRM_TRADEBIND_DESC = "Закрывать предупреждение о том, что чары, наложенные в окне обмена, "
    .. "могут сделать предмет персональным, чтобы обмен продолжился."
L.AUTOCONFIRM_EQUIPBIND = "Надевание персонального предмета"
L.AUTOCONFIRM_EQUIPBIND_DESC = "Подтверждать предупреждение о том, что надетый предмет станет "
    .. "персональным, чтобы он надевался сразу. Предмет становится персональным без вопроса: "
    .. "после этого его нельзя будет передать или выставить на аукцион."

-- AutoRelease
L.AUTORELEASE_TITLE = "Автовыход из тела"
L.AUTORELEASE_DESC = "Покидать тело при смерти на поле боя, если только вы не можете воскресить "
    .. "себя сами или вас кто-то воскрешает."
L.AUTORELEASE_DELAY = "Задержка"
L.AUTORELEASE_DELAY_DESC = "Сколько ждать после смерти, прежде чем покинуть тело."
L.AUTORELEASE_NOW = "Сразу"
L.AUTORELEASE_KEY_DESC = "Удерживайте эту клавишу, пока вы мертвы, чтобы остаться там, где умерли."
L.AUTORELEASE_CHAT_DESC = "Сообщать в чате, когда дух покинул тело или почему этого не произошло."
L.AUTORELEASE_RELEASED = "Дух покинул тело."
L.AUTORELEASE_SELF_RES = "Тело не покинуто: вы можете воскресить себя сами."
L.AUTORELEASE_RES_OFFER = "Тело не покинуто: вас кто-то воскрешает."

-- SkipCinematics
L.SKIPCINEMATICS_TITLE = "Пропуск роликов"
L.SKIPCINEMATICS_DESC = "Пропускать заставки и видеоролики игры: все или только уже просмотренные."
L.SKIPCINEMATICS_SKIP = "Пропускать"
L.SKIPCINEMATICS_SKIP_DESC = "Какие заставки и видеоролики пропускать. Просмотренные учитываются для "
    .. "всех ваших персонажей."
L.SKIPCINEMATICS_SKIP_SEEN = "Только просмотренные"
L.SKIPCINEMATICS_SKIP_ALL = "Все"
L.SKIPCINEMATICS_KEY = "Клавиша просмотра"
L.SKIPCINEMATICS_KEY_DESC = "Удерживайте эту клавишу в начале заставки или видеоролика, чтобы "
    .. "посмотреть его."
L.SKIPCINEMATICS_NOASK = "Пропуск без вопроса"
L.SKIPCINEMATICS_NOASK_DESC = "Когда вы нажимаете Escape (или пробел в видеоролике), чтобы пропустить "
    .. "то, что идет, пропускать сразу, без вопроса игры, уверены ли вы."
L.SKIPCINEMATICS_CHAT_DESC = "Сообщать в чате о пропуске заставки или видеоролика."
L.SKIPCINEMATICS_SKIPPED_CINEMATIC = "Заставка пропущена."
L.SKIPCINEMATICS_SKIPPED_MOVIE = "Видеоролик пропущен."
L.SKIPCINEMATICS_RESET = "Просмотренные ролики"
L.SKIPCINEMATICS_RESET_BUTTON = "Очистить"
L.SKIPCINEMATICS_RESET_DESC = "Забыть, какие заставки и видеоролики вы смотрели, чтобы каждый "
    .. "проигрался еще раз."
L.SKIPCINEMATICS_RESET_CONFIRM = "Забыть, какие заставки и видеоролики вы смотрели?"
L.SKIPCINEMATICS_RESET_DONE = "Список просмотренных роликов очищен."


-- FishingKey (Fishing): Fishing Cast and Fishing Key, its parts
L.FISHING_TITLE = "Рыбная ловля"
L.FISHING_DESC = "Забрасывать удочку двойным щелчком правой кнопкой по миру или клавишей, которая "
    .. "включает и выключает режим рыбалки, и слышать поплавок поверх музыки."
L.FISHING_DOUBLECLICK = "Заброс двойным щелчком"
L.FISHING_MODEKEY = "Клавиша режима рыбалки"

-- FishingCast
L.FISHINGCAST_TITLE = "Заброс удочки"
L.FISHINGCAST_DESC = "Двойной щелчок правой кнопкой мыши по пустой области экрана с удочкой в "
    .. "руках забрасывает удочку («Рыбная ловля»)."
L.FISHINGCAST_SPEED = "Скорость двойного щелчка"
L.FISHINGCAST_SPEED_DESC = "Как быстро второй щелчок правой кнопкой должен последовать за первым."
L.FISHINGCAST_MS = "%d мс" -- milliseconds
L.FISHINGCAST_COMBAT = "Предупреждение в бою"
L.FISHINGCAST_COMBAT_DESC = "Один раз предупреждать в начале боя, если в руках удочка."
L.FISHINGCAST_COMBAT_TEXT = "У вас в руках удочка."

-- FishingSound (Lib/FishingSound.lua): the sound options Fishing Cast and Fishing Key share
L.FISHINGSOUND_LOUDER = "Громкий поплавок"
L.FISHINGSOUND_LOUDER_DESC = "Во время рыбалки делать звуковые эффекты громче, а музыку тише, чтобы "
    .. "всплеск было легко услышать. Ваша громкость возвращается, когда вы закончите."
L.FISHINGSOUND_MUSIC = "Громкость музыки на рыбалке"
L.FISHINGSOUND_MUSIC_DESC = "Насколько громко играет музыка, пока вы рыбачите. Если у вас она уже "
    .. "так низка, она остается как есть."

-- FishingKey
L.FISHINGKEY_TITLE = "Клавиша рыбалки"
L.FISHINGKEY_DESC = "Включать и выключать режим рыбалки клавишей, назначенной в меню «Назначение "
    .. "клавиш», в разделе Forever++. Он надевает удочку, а «Клавиша заброса и добычи» забрасывает и "
    .. "забирает добычу."
L.FISHINGKEY_BINDING = "Режим рыбалки" -- in Blizzard's Key Bindings, and the button's tooltip
L.FISHINGKEY_NO_KEY = "Клавиша еще не назначена." -- a gray row atop the module, with a button
L.FISHINGKEY_NO_KEY_DESC = "Режим рыбалки включается и выключается клавишей, которую вы выберете в "
    .. "меню «Назначение клавиш», в разделе Forever++, или кнопкой, которую выводит на экран "
    .. "«Кнопка на экране»."
L.FISHINGKEY_SAME_KEY = "Режиму рыбалки назначена клавиша заброса." -- a gray row atop the module, with a button
L.FISHINGKEY_SAME_KEY_DESC = "Клавиша режима рыбалки в меню «Назначение клавиш» совпадает с "
    .. "выбранной здесь клавишей заброса и добычи, поэтому режим ее не трогает: иначе он занял бы "
    .. "клавишу, которая его выключает. Выберите здесь другую клавишу или назначьте режиму рыбалки "
    .. "другую."
L.FISHINGKEY_COMBAT = "Снаряжение и клавиши меняются только вне боя."
L.FISHINGKEY_COMBAT_DESC = "Игра позволяет менять снаряжение и клавиши только вне боя. Если в режиме "
    .. "рыбалки начинается бой, клавиша заброса до конца боя делает то, что вы ей назначили, а если "
    .. "включить или выключить режим в бою, снаряжение сменится, когда бой закончится."
L.FISHINGKEY_KEY = "Клавиша заброса и добычи"
L.FISHINGKEY_KEY_DESC = "Клавиша, которая забрасывает удочку и забирает добычу с поплавка, пока "
    .. "включен режим рыбалки. Она занята только в это время: когда режим выключается, клавиша снова "
    .. "делает то, что вы ей назначили."
L.FISHINGKEY_INTERACT = "Включать клавишу взаимодействия"
L.FISHINGKEY_INTERACT_DESC = "Включать настройку игры «Включить клавишу взаимодействия», пока включен "
    .. "режим рыбалки, чтобы клавиша забирала добычу с поплавка. Потом ваша настройка возвращается."
L.FISHINGKEY_GEAR = "Рыболовное снаряжение"
L.FISHINGKEY_GEAR_DESC = "Вместе с удочкой надевать снаряжение из сумок, которое носят ради бонуса к "
    .. "рыбной ловле, например рыбацкую шляпу. Только снаряжение, уже привязанное к вам."
L.FISHINGKEY_BUTTON = "Кнопка на экране"
L.FISHINGKEY_BUTTON_DESC = "Показывать кнопку, которая включает и выключает режим рыбалки. "
    .. "Переместить ее можно в режиме редактирования."
L.FISHINGKEY_GLOW_DESC = "Свечение кнопки, пока включен режим рыбалки."
L.FISHINGKEY_CHAT_DESC = "Сообщать в чате, когда режим рыбалки включается или выключается, когда нет "
    .. "удочки, которую можно надеть, или когда не удалось снова надеть ваше снаряжение."
L.FISHINGKEY_TOOLTIP_KEY = "Заброс и добыча:" -- on the button's tooltip, before the key's name
L.FISHINGKEY_HINT_ON = "<Щелкните, чтобы включить режим рыбалки>"
L.FISHINGKEY_HINT_OFF = "<Щелкните, чтобы выключить режим рыбалки>"
L.FISHINGKEY_ON = "Режим рыбалки включен: %s забрасывает удочку и забирает добычу." -- the key's name
L.FISHINGKEY_OFF = "Режим рыбалки выключен."
L.FISHINGKEY_NO_POLE = "В сумках нет удочки."
L.FISHINGKEY_UNBOUND = "Предмет %s станет персональным, поэтому в первый раз наденьте его сами." -- an item link
L.FISHINGKEY_BAGS_FULL = "Сумки заполнены, поэтому %s остается на вас." -- an item link
L.FISHINGKEY_MISSING = "Не удалось снова надеть %s: этого предмета нет в сумках." -- an item link


-- AutoWeaponBuff
L.AUTOWEAPONBUFF_TITLE = "Автоусиление оружия"
L.AUTOWEAPONBUFF_DESC = "Щелкните правой кнопкой мыши по точильному камню, грузилу, маслу, яду или "
    .. "приманке в сумке или используйте их с панели команд, чтобы сразу наложить на оружие в "
    .. "правой руке, а если подходит только оружие в левой – на него."
L.AUTOWEAPONBUFF_NOTICE_DESC = "Игра не дает модификациям менять действие щелчка по сумке или панели "
    .. "команд в бою, поэтому до конца боя они работают как у Blizzard."
L.AUTOWEAPONBUFF_WARN = "Предупреждать, если нет подходящего оружия"
L.AUTOWEAPONBUFF_WARN_DESC = "Если ни одно надетое оружие не подходит для предмета, например "
    .. "грузило, когда надеты только клинки, сообщать об этом красным вверху экрана вместо курсора выбора цели."
L.AUTOWEAPONBUFF_WARN_TEXT = "Ни одно надетое оружие не подходит: %s." -- item name
L.AUTOWEAPONBUFF_WARN_TEXT_ANY = "Ни одно надетое оружие для этого не подходит."
L.AUTOWEAPONBUFF_LEARNED_LINE = "Запомнено усиление оружия: %s, тип оружия – %s." -- item name, weapon type

-- ComprehendScrolls
L.COMPREHENDSCROLLS_TITLE = "Перевод свитков"
L.COMPREHENDSCROLLS_DESC = "Щелкните правой кнопкой мыши по свитку мага в сумке, чтобы применить к "
    .. "нему «Перевести свиток», не открывая книгу заклинаний."
L.COMPREHENDSCROLLS_NOTICE_DESC = "Игра не дает модификациям менять действие щелчка по сумке в бою, "
    .. "поэтому до конца боя правый щелчок работает как у Blizzard."

-- AutoScreenshot
L.AUTOSCREENSHOT_TITLE = "Автоснимок экрана"
L.AUTOSCREENSHOT_DESC = "Делать снимок экрана при получении уровня, достижения, победе над боссом и "
    .. "в другие памятные моменты."
L.AUTOSCREENSHOT_SECTION_EVENTS = "Делать снимок, когда"
L.AUTOSCREENSHOT_HIDE_UI = "Скрывать интерфейс"
L.AUTOSCREENSHOT_HIDE_UI_DESC = "Скрывать интерфейс для снимка, как это делает Alt+Z. Не в бою: там "
    .. "игра этого не позволяет."
L.AUTOSCREENSHOT_HIDE_OWN = "И снимки вручную"
L.AUTOSCREENSHOT_HIDE_OWN_DESC = "Скрывать интерфейс и для снимков, которые вы делаете клавишей "
    .. "снимка экрана (Print Screen), даже если все моменты ниже выключены. Не в бою."
L.AUTOSCREENSHOT_NO_HDR = "Выключать HDR для снимка"
L.AUTOSCREENSHOT_NO_HDR_DESC = "Выключать HDR на время снимка, чтобы он не вышел блеклым. Не в бою."
L.AUTOSCREENSHOT_CHAT_DESC = "Сообщать в чате, почему сделан снимок."
L.AUTOSCREENSHOT_PLAYED_TIME = "Время в игре при новом уровне"
L.AUTOSCREENSHOT_PLAYED_TIME_DESC = "При получении уровня показывать в чате время в игре (/played), "
    .. "чтобы оно попало на снимок."
L.AUTOSCREENSHOT_TAKEN = "Снимок экрана: %s." -- the checkbox's name, such as Level Up
L.AUTOSCREENSHOT_LEVEL_UP = "Новый уровень"
L.AUTOSCREENSHOT_LEVEL_UP_DESC = "Когда вы получаете новый уровень."
L.AUTOSCREENSHOT_ACHIEVEMENT = "Достижение"
L.AUTOSCREENSHOT_ACHIEVEMENT_DESC = "Когда вы получаете достижение, которого еще нет у другого вашего "
    .. "персонажа."
L.AUTOSCREENSHOT_LOOT = "Добыча"
L.AUTOSCREENSHOT_LOOT_DESC = "Когда вы получаете предмет указанного ниже качества или лучше."
L.AUTOSCREENSHOT_LOOT_QUALITY = "Качество добычи"
L.AUTOSCREENSHOT_LOOT_QUALITY_DESC = "Самое низкое качество предмета, при котором делается снимок."
L.AUTOSCREENSHOT_BOSS_KILL = "Победа над боссом"
L.AUTOSCREENSHOT_BOSS_KILL_DESC = "Когда ваша группа побеждает босса подземелья или рейда."
L.AUTOSCREENSHOT_REPUTATION_DESC = "Когда вы достигаете с фракцией уровня «Дружелюбие», «Уважение», "
    .. "«Почтение» или «Превознесение»."
L.AUTOSCREENSHOT_PVP_RANK = "PvP-звание"
L.AUTOSCREENSHOT_PVP_RANK_DESC = "Когда вы получаете новое PvP-звание."
L.AUTOSCREENSHOT_NEW_TITLE = "Новое звание"
L.AUTOSCREENSHOT_NEW_TITLE_DESC = "Когда вы получаете новое звание."
L.AUTOSCREENSHOT_BATTLEGROUND = "Завершение поля боя"
L.AUTOSCREENSHOT_BATTLEGROUND_DESC = "Когда поле боя завершается, с открытой таблицей результатов."
L.AUTOSCREENSHOT_DEATH = "Смерть"
L.AUTOSCREENSHOT_DEATH_DESC = "Когда вы погибаете."
