/*
	ФИЗИЧЕСКИЙ СТОЛ РЕАКТОРА (ревизия 38)

	Такой же операторский стол, как у турбины (submarine_desk.dm), только для реактора: корпус тот же /obj/structure/turbine_desk,
	детали свои, чтобы не путать с турбиной. Спрайты общие: icons/obj/submarine_controls.dmi (кнопки NuPhase, лампы и дисплеи свои).

	Что есть:
	- кнопки (/obj/structure/reactor_part/button): ПОДТВЕРДИТЬ И ЗАГЛУШИТЬ ТРЕВОГИ, СБРОС SCRAM, SCRAM под защитной крышкой,
	  четыре кнопки стержней (-10, -1, +1, +10 процентов, ревизия 39);
	- тумблеры (/obj/structure/reactor_part/toggle): ЗАЩИТА РЕАКТОРА и АВТОМАТИКА СТЕРЖНЕЙ (ревизия 39), вверху включено;
	- лампы (/obj/structure/reactor_part/lamp): SCRAM сработал, непринятая тревога (мигает), защита реактора включена, автоматика стержней включена;
	- дисплей (/obj/structure/reactor_part/display): температура ядра и положение стержней по очереди, полные данные по клику.

	Кнопки и тумблеры зовут те же процедуры реактора (scram, act_alarm_mute, act_reset_scram, act_rods_move, act_rps_toggle,
	toggle_auto_rods), что и окно пульта, поэтому поведение одинаковое.
	Связь с реактором по reactor_id (по умолчанию "main").

	Окно пульта (ревизия 49). Экранной консоли в БЩУ больше нет: клик по дисплею стола открывает то же полное окно (NanoUI) со всеми шкалами,
	насосами, подпиткой, компенсатором давления, клапанами парогенераторов и стержнями по одному. Окно принадлежит скрытому пульту
	(/obj/machinery/computer/submarine_reactor_console/desk), который дисплей создаёт сам на своей плите (прозрачный, не плотный, клики сквозь него проходят).
	Краткое состояние текстом по-прежнему выдаёт осмотр дисплея вблизи.

	Вспомогательный стол (ревизия 50, у северной стены БЩУ): кнопки шага главного насоса, питательного насоса, нагревателей и впрыска компенсатора и насоса подпитки
	(подтипы /obj/structure/reactor_part/button/step), остановка подпитки, тумблеры форсажа, автоматик питания, давления и подпитки, предохранительного и отсечного клапанов
	компенсатора, паровых клапанов двух парогенераторов (подтипы /obj/structure/reactor_part/toggle). Действия общие с окном (act_* в ядре).

	Не сделано: уставки автоматик (стержни, давление, подпитка, уровень питания) и стержни по одному только в окне (клик по дисплею), панель и провода стола.
*/

/// Общая основа деталей стола реактора: метка реактора, поиск ядра, подпись на русском, обновление вида по таймеру.
/obj/structure/reactor_part
	icon = 'icons/obj/submarine_controls.dmi'
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER
	/// Метка реактора, к которому привязана деталь. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	/// Описание на русском для осмотра (имя и описание в игре английские, как у остальных предметов).
	var/ru_desc = ""
	/// Показывает ли деталь состояние (лампы, дисплей): тогда она раз в такт SSobj зовёт refresh().
	var/shows_state = FALSE
	/// Название на русском для подсказки при наведении (если пусто, берётся английское имя).
	var/ru_name = ""
	/// К какой цепи вспомогательного стола относится орган (NSR_AUX_*), 0 если ни к какой. Оборванная или заклинившая цепь делает орган мёртвым.
	var/circuit = 0
	/// Относится ли орган к сосуду реактора (стержни, SCRAM, защита, ускоритель): потерянный сосуд делает его бесполезным. Остальные органы (насосы, компенсатор, подпитка) работают, пока цел их прибор.
	var/vessel_bound = FALSE
	/// Питается ли деталь от щитка зоны (ревизия 79). FALSE у органов на жёстком проводе: кнопка SCRAM и сервисная панель.
	var/needs_power = TRUE

/obj/structure/reactor_part/Initialize()
	. = ..()
	if(shows_state)
		START_PROCESSING(SSobj, src)

/obj/structure/reactor_part/Destroy()
	if(shows_state)
		STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/reactor_part/Process()
	refresh()

/// Подтянуть вид к текущему состоянию реактора. Подтипы с shows_state переопределяют.
/obj/structure/reactor_part/proc/refresh()
	return

/// Есть ли у детали питание. Детали на жёстком проводе (needs_power = FALSE) работают всегда.
/obj/structure/reactor_part/proc/desk_powered()
	return !needs_power || nsr_desk_powered(src)

/obj/structure/reactor_part/proc/find_unit()
	for(var/obj/machinery/submarine_reactor_core/R in GLOB.submarine_reactors)
		if(R.reactor_id == reactor_id)
			return R

/obj/structure/reactor_part/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	if(nsr_is_ru() && length(ru_desc))
		to_chat(user, ru_desc)

/// Подсказка при наведении (ревизия 55): название крупно, ниже что делает и текущее состояние.
/obj/structure/reactor_part/MouseEntered(location, control, params)
	if(!istype(usr) || !usr.client)
		return
	nsr_tip_note(usr, src)
	addtimer(new Callback(src, PROC_REF(tip_open), usr, params), NS_TIP_DELAY)

/obj/structure/reactor_part/MouseExited()
	nsr_tip_clear(usr)

/obj/structure/reactor_part/proc/tip_open(mob/user, params)
	if(QDELETED(src) || !nsr_tip_still(user, src))
		return
	nsr_lang_for(user)
	openToolTip(user, src, params, tip_title(user), tip_text(user))

/obj/structure/reactor_part/proc/tip_title(mob/user)
	return (nsr_is_ru() && length(ru_name)) ? ru_name : name

/// Состояние для подсказки (HTML), язык игрока уже выбран. Подтипы переопределяют.
/obj/structure/reactor_part/proc/tip_state(mob/user)
	return ""

/obj/structure/reactor_part/proc/tip_text(mob/user)
	var/hint = (nsr_is_ru() && length(ru_desc)) ? ru_desc : desc
	var/state = tip_state(user)
	if(circuit)
		var/obj/structure/reactor_part/panel/aux/P = find_panel("aux")
		if(P && P.circuit_dead(circuit))
			state += "[length(state) ? "<br>" : ""]<span style='color:#ff8080'>[nsr_tr("The circuit is cut or jammed.", "Цепь оборвана или заклинила.")]</span>"
	return length(state) ? "[hint]<br>[state]" : hint

/// Орган вспомогательного стола живой? Если его цепь оборвана или заклинила, говорит об этом и отказывает.
/obj/structure/reactor_part/proc/circuit_ok(mob/user)
	var/obj/structure/reactor_part/panel/aux/P = find_panel("aux")
	if(!P || !P.circuit_dead(circuit))
		return TRUE
	to_chat(user, SPAN_WARNING(nsr_tr("The control does nothing: its circuit is cut or jammed.", "Орган управления ничего не делает: его цепь оборвана или заклинила.")))
	playsound(src, NS_SND_DENIED, 35, FALSE)
	return FALSE

/// Сервисная панель этого стола. kind: "reactor" (стол реактора) или "aux" (вспомогательный). Может не быть.
/obj/structure/reactor_part/proc/find_panel(kind = "reactor")
	for(var/obj/structure/reactor_part/panel/P in GLOB.reactor_desk_panels)
		if(P.reactor_id == reactor_id && P.kind == kind)
			return P

// ----------------------------------------------------------------------------
// КНОПКИ
// ----------------------------------------------------------------------------

/// Кнопка на столе реактора. Подтипы задают действие в press().
/obj/structure/reactor_part/button
	name = "button"
	desc = "A hardwired control button."
	icon_state = "btn_red"
	var/cooldown = 10
	var/next_press = 0

/obj/structure/reactor_part/button/attack_hand(mob/user)
	push(user)
	return TRUE

/// Любой предмет в руке это то же нажатие пальцем: бить кнопку нечем.
/obj/structure/reactor_part/button/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	push(user)
	return TRUE

/obj/structure/reactor_part/button/proc/push(mob/user)
	if(world.time < next_press)
		return
	next_press = world.time + cooldown
	nsr_lang_for(user)
	if(circuit && !circuit_ok(user))
		return
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	playsound(src, pick('sound/machines/button1.ogg', 'sound/machines/button2.ogg', 'sound/machines/button3.ogg', 'sound/machines/button4.ogg'), 50, TRUE)
	if(!desk_powered())
		to_chat(user, SPAN_WARNING(nsr_tr("The button does nothing: the desk has no power.", "Кнопка ничего не делает: на столе нет питания.")))
		return
	if(!R)
		to_chat(user, SPAN_WARNING(nsr_tr("The button does nothing: there is no link to a reactor.", "Кнопка ничего не делает: нет связи с реактором.")))
		return
	if(R.is_dead() && vessel_bound)
		to_chat(user, SPAN_DANGER(nsr_tr("The reactor vessel is lost: this control does nothing now.", "Сосуд реактора потерян: этот орган больше ничего не делает.")))
		return
	press(user, R)

/// Действие кнопки. Язык игрока уже выбран, реактор жив.
/obj/structure/reactor_part/button/proc/press(mob/user, obj/machinery/submarine_reactor_core/R)
	return

/// Подтвердить горящие тревоги и заглушить сирену, а нажатая второй раз возвращает сирену (жёлтая).
/obj/structure/reactor_part/button/ack
	name = "ACKNOWLEDGE AND MUTE button"
	desc = "A yellow button. Acknowledges the lit alarms and mutes the siren until things get worse. Press again to bring the siren back."
	ru_desc = "Жёлтая кнопка. Подтверждает горящие тревоги и глушит сирену до ухудшения. Повторное нажатие возвращает сирену."
	icon_state = "btn_amber"

/obj/structure/reactor_part/button/ack/press(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_alarm_mute(user)

/// Сброс SCRAM (зелёная): сработает, когда ядро остыло и защита не держит.
/obj/structure/reactor_part/button/reset
	vessel_bound = TRUE
	name = "RESET SCRAM button"
	desc = "A green button. Resets the SCRAM once the core has cooled and the protection condition is gone."
	ru_desc = "Зелёная кнопка. Сбрасывает SCRAM, когда ядро остыло и условие защиты ушло."
	icon_state = "btn_green"

/obj/structure/reactor_part/button/reset/press(mob/user, obj/machinery/submarine_reactor_core/R)
	var/was_scrammed = R.scrammed
	R.act_reset_scram(user)
	if(was_scrammed && !R.scrammed)
		to_chat(user, SPAN_NOTICE(nsr_tr("The SCRAM is reset. The control rods are free again.", "SCRAM сброшен. Стержни снова свободны.")))

/// SCRAM под защитной крышкой (красная). Первый клик поднимает крышку, второй жмёт кнопку, Alt-клик опускает крышку.
/obj/structure/reactor_part/button/scram
	vessel_bound = TRUE
	needs_power = FALSE // SCRAM на жёстком проводе: работает и без питания стола
	name = "SCRAM button"
	desc = "A big red button under a protective cover. Drops all the control rods into the core at once."
	ru_desc = "Большая красная кнопка под защитной крышкой. Мгновенно сбрасывает все стержни СУЗ в активную зону."
	icon_state = "stop_closed"
	var/cover_open = FALSE

/obj/structure/reactor_part/button/scram/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("The cover is [cover_open ? "up" : "down"]. Alt-click closes it.", "Крышка [cover_open ? "поднята" : "опущена"]. Alt-клик опускает её."))

/obj/structure/reactor_part/button/scram/on_update_icon()
	icon_state = cover_open ? "stop_open" : "stop_closed"

/obj/structure/reactor_part/button/scram/push(mob/user)
	if(!cover_open)
		nsr_lang_for(user)
		cover_open = TRUE
		update_icon()
		playsound(src, 'sound/machines/click.ogg', 40, TRUE)
		to_chat(user, SPAN_NOTICE(nsr_tr("You flip the protective cover up.", "Вы поднимаете защитную крышку.")))
		return
	..()

/obj/structure/reactor_part/button/scram/AltClick(mob/user)
	// Возвращаем TRUE всегда: иначе ClickOn считает Alt-клик необработанным и дальше выполняет обычный клик, а он открывает крышку заново.
	if(!in_range(src, user))
		return TRUE
	nsr_lang_for(user)
	cover_open = !cover_open
	update_icon()
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE(cover_open ? nsr_tr("You flip the protective cover up.", "Вы поднимаете защитную крышку.") : nsr_tr("You close the protective cover.", "Вы опускаете защитную крышку.")))
	return TRUE

/obj/structure/reactor_part/button/scram/press(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.scrammed)
		to_chat(user, SPAN_NOTICE(nsr_tr("SCRAM is already engaged.", "SCRAM уже сработал.")))
		return
	var/obj/structure/reactor_part/panel/P = find_panel()
	if(P && P.scram_cut)
		to_chat(user, SPAN_WARNING(nsr_tr("The button clicks idly: the SCRAM circuit is cut.", "Кнопка щёлкает впустую: цепь SCRAM оборвана.")))
		playsound(src, NS_SND_DENIED, 35, FALSE)
		return
	R.scram()

/// Кнопка сдвига всех стержней на amount процентов (ревизия 39). Работает как кнопки «-10», «-1», «+1», «+10» в окне пульта.
/obj/structure/reactor_part/button/rods
	vessel_bound = TRUE
	name = "ROD button"
	desc = "A button that moves all the control rods by a fixed step. Up raises the rods (more power), down lowers them."
	ru_desc = "Кнопка сдвигает все стержни СУЗ на фиксированный шаг. Вверх поднимает стержни (больше мощности), вниз опускает."
	cooldown = 4
	icon_state = "btn_amber"
	/// На сколько процентов сдвигать стержни, со знаком.
	var/amount = 1

/obj/structure/reactor_part/button/rods/Initialize()
	. = ..()
	name = "RODS [amount > 0 ? "+" : ""][amount]% button"
	ru_name = "Стержни [amount > 0 ? "+" : ""][amount] %"

/obj/structure/reactor_part/button/rods/press(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_rods_move(user, amount))
		to_chat(user, SPAN_NOTICE(nsr_tr("Rod target: [round(R.rods_target)] %.", "Цель стержней: [round(R.rods_target)] %.")))

/obj/structure/reactor_part/button/rods/down10
	amount = -10

/obj/structure/reactor_part/button/rods/down1
	amount = -1

/obj/structure/reactor_part/button/rods/up1
	amount = 1
	icon_state = "btn_green"

/obj/structure/reactor_part/button/rods/up10
	amount = 10
	icon_state = "btn_green"

// ----------------------------------------------------------------------------
// ВСПОМОГАТЕЛЬНЫЙ СТОЛ (ревизия 50): насосы, подпитка, компенсатор давления
// ----------------------------------------------------------------------------

/// Кнопка шага для агрегатов: главный насос, питательный насос, нагреватели и впрыск компенсатора, насос подпитки.
/// Шаг (amount, со знаком) задаётся на карте. Зелёная прибавляет, жёлтая убавляет. Действие общее с окном пульта (act_* в ядре).
/obj/structure/reactor_part/button/step
	name = "step button"
	desc = "A button that changes a setting by a fixed step."
	cooldown = 4
	icon_state = "btn_amber"
	var/amount = 1
	/// Подпись агрегата: для имени кнопки и сообщения при нажатии.
	var/label = "Setting"
	var/label_ru = "Параметр"

/obj/structure/reactor_part/button/step/Initialize()
	. = ..()
	icon_state = amount > 0 ? "btn_green" : "btn_amber"
	name = "[uppertext(label)] [amount > 0 ? "+" : ""][amount]% button"
	ru_name = "[label_ru] [amount > 0 ? "+" : ""][amount] %"
	ru_desc = "Кнопка шага: [label_ru], [amount > 0 ? "+" : ""][amount] %. Зелёная прибавляет, жёлтая убавляет."

/// Выполнить шаг. Возвращает новое значение в процентах при успехе, иначе null. Язык игрока уже выбран, реактор жив.
/obj/structure/reactor_part/button/step/proc/do_step(mob/user, obj/machinery/submarine_reactor_core/R)
	return null

/obj/structure/reactor_part/button/step/press(mob/user, obj/machinery/submarine_reactor_core/R)
	var/value = do_step(user, R)
	if(!isnull(value))
		to_chat(user, SPAN_NOTICE(nsr_tr("[label]: [value] %.", "[label_ru]: [value] %.")))

/obj/structure/reactor_part/button/step/ppump
	label = "Main coolant pump"
	label_ru = "Главный насос"

/obj/structure/reactor_part/button/step/ppump/do_step(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_primary_pump(user, amount))
		return round(R.primary_pump.speed)

/obj/structure/reactor_part/button/step/feed
	label = "Feedwater pump"
	label_ru = "Питательный насос"

/obj/structure/reactor_part/button/step/feed/do_step(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_feed_pump(user, amount))
		return round(R.feed_pump.speed)

/obj/structure/reactor_part/button/step/heater
	label = "Pressurizer heaters"
	label_ru = "Нагреватели компенсатора"

/obj/structure/reactor_part/button/step/heater/do_step(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_pzr_manual(user, "heater", amount))
		return round(R.pressurizer.heater)

/obj/structure/reactor_part/button/step/spray
	label = "Pressurizer spray"
	label_ru = "Впрыск компенсатора"

/obj/structure/reactor_part/button/step/spray/do_step(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_pzr_manual(user, "spray", amount))
		return round(R.pressurizer.spray)

/// Насос подпитки: от -100 (сброс из контура) до +100 (подача в контур).
/obj/structure/reactor_part/button/step/makeup
	label = "Makeup pump"
	label_ru = "Насос подпитки"

/obj/structure/reactor_part/button/step/makeup/do_step(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_makeup_move(user, amount))
		return round(R.makeup_pump.setting)

/// Остановить насос подпитки (красная).
/obj/structure/reactor_part/button/makeup_stop
	name = "MAKEUP PUMP STOP button"
	desc = "A red button. Stops the makeup pump (setting 0). It does nothing while the makeup automation is on."
	ru_desc = "Красная кнопка. Останавливает насос подпитки (уставка 0). Не действует при включённой автоматике подпитки."
	icon_state = "btn_red"

/obj/structure/reactor_part/button/makeup_stop/press(mob/user, obj/machinery/submarine_reactor_core/R)
	if(R.act_makeup_stop(user))
		to_chat(user, SPAN_NOTICE(nsr_tr("The makeup pump is stopped.", "Насос подпитки остановлен.")))

// ----------------------------------------------------------------------------
// УСТАВКИ АВТОМАТИК НА СТОЛАХ (ревизия 82)
// ----------------------------------------------------------------------------

/// Описание уставки автоматики для столов: list(название EN, название RU, значение, единица EN, единица RU) или null, если агрегата нет.
/// Ключи: "rods" (температура ядра, которую держит автоматика стержней), "pzr" (давление компенсатора), "makeup" (уровень воды в компенсаторе),
/// "feed" (уровень воды, который держит питательный насос). Уставка конденсатора лежит на столе турбины (место там пока не нашлось, см. README).
/proc/nsr_setpoint_info(obj/machinery/submarine_reactor_core/R, key)
	switch(key)
		if("rods")
			return list("rod automation, core temperature", "автоматика стержней, температура ядра", R.auto_rods_set, "C", "C")
		if("pzr")
			if(R.pressurizer)
				return list("pressure automation, pressure", "автоматика давления, давление", R.pressurizer.setpoint, "bar", "бар")
		if("makeup")
			if(R.makeup_pump)
				return list("makeup automation, pressurizer level", "автоматика подпитки, уровень в компенсаторе", R.makeup_pump.auto_set, "%", "%")
		if("feed")
			if(R.feed_pump)
				return list("feedwater automation, water level", "автоматика питания, уровень воды", R.feed_pump.auto_set, "%", "%")
	return null

/// Шаг уставки по ключу. Возвращает новую уставку или null. Действие общее с окном пульта (act_*_set в ядре).
/proc/nsr_setpoint_step(obj/machinery/submarine_reactor_core/R, mob/user, key, amount)
	switch(key)
		if("rods")
			return R.act_rods_auto_set(user, amount)
		if("pzr")
			return R.act_pzr_set(user, amount)
		if("makeup")
			return R.act_makeup_set(user, amount)
		if("feed")
			return R.act_feed_set(user, amount)
	return null

/// Кнопка шага уставки автоматики. Шаг (amount, со знаком) задаётся на карте. Зелёная прибавляет, жёлтая убавляет.
/// Какую уставку меняет, решает key; пустой ключ значит «ту, что выбрана переключателем на этой же плите» (button/setsel).
/obj/structure/reactor_part/button/setpoint
	name = "setpoint button"
	desc = "A button that changes the setpoint of an automation by a fixed step. Green raises it, amber lowers it."
	ru_desc = "Кнопка шага уставки автоматики. Зелёная поднимает уставку, жёлтая опускает."
	cooldown = 4
	icon_state = "btn_amber"
	var/amount = 1
	var/key = ""
	/// Начало имени кнопки: что именно за уставка (для кнопок с постоянным ключом).
	var/label = "SETPOINT"
	var/label_ru = "Уставка"

/obj/structure/reactor_part/button/setpoint/Initialize()
	. = ..()
	icon_state = amount > 0 ? "btn_green" : "btn_amber"
	name = "[label] [amount > 0 ? "+" : ""][amount] button"
	ru_name = "[label_ru] [amount > 0 ? "+" : ""][amount]"

/// Ключ уставки, которую кнопка меняет сейчас.
/obj/structure/reactor_part/button/setpoint/proc/current_key()
	if(length(key))
		return key
	for(var/obj/structure/reactor_part/button/setsel/S in get_turf(src))
		return S.current_key()
	return "pzr"

/obj/structure/reactor_part/button/setpoint/press(mob/user, obj/machinery/submarine_reactor_core/R)
	var/use_key = current_key()
	var/list/info = nsr_setpoint_info(R, use_key)
	if(!info)
		to_chat(user, SPAN_WARNING(nsr_tr("The button does nothing: that automation is not connected.", "Кнопка ничего не делает: эта автоматика не подключена.")))
		return
	var/value = nsr_setpoint_step(R, user, use_key, amount)
	if(!isnull(value))
		to_chat(user, SPAN_NOTICE(nsr_tr("Setpoint ([info[1]]): [value] [info[4]].", "Уставка ([info[2]]): [value] [info[5]].")))

/obj/structure/reactor_part/button/setpoint/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	if(!R)
		return ""
	var/list/info = nsr_setpoint_info(R, current_key())
	if(!info)
		return nsr_tip_value(nsr_tr("Target", "Цель"), nsr_tr("not connected", "не подключено"), "#ff8080")
	return "[nsr_tip_value(nsr_tr("Target", "Цель"), nsr_is_ru() ? info[2] : info[1])]<br>[nsr_tip_value(nsr_tr("Setpoint", "Уставка"), "[info[3]] [nsr_is_ru() ? info[5] : info[4]]")]"

/// Уставка автоматики стержней: температура ядра, которую она держит. Шаги задают на карте (1 и 10).
/obj/structure/reactor_part/button/setpoint/rods
	vessel_bound = TRUE
	desc = "A button that changes the setpoint of the rod automation, the core temperature it holds, by a fixed step. Green raises it, amber lowers it."
	ru_desc = "Кнопка шага уставки автоматики стержней, температуры ядра, которую она держит. Зелёная поднимает, жёлтая опускает."
	key = "rods"
	label = "ROD SETPOINT"
	label_ru = "Уставка стержней"

/// Уставка той автоматики, что выбрана переключателем на плите (давление, подпитка, питательный насос). Цепь та же, что у тумблеров автоматик.
/obj/structure/reactor_part/button/setpoint/selected
	desc = "A button that changes the setpoint of the automation chosen with the selector button beside it (pressure, makeup or feedwater pump). Green raises it, amber lowers it."
	ru_desc = "Кнопка шага уставки той автоматики, которую выбрал переключатель рядом (давление, подпитка или питательный насос). Зелёная поднимает, жёлтая опускает."
	circuit = NSR_AUX_AUTO

/// Переключатель цели для кнопок уставки на той же плите: каждое нажатие выбирает следующую автоматику (давление, подпитка, питательный насос).
/obj/structure/reactor_part/button/setsel
	name = "SETPOINT SELECTOR button"
	desc = "A button that selects which automation the setpoint buttons beside it change: pressure, makeup or feedwater pump. Each press selects the next one. Hover over it to see what is selected."
	ru_name = "Выбор уставки"
	ru_desc = "Кнопка выбирает, какую автоматику меняют кнопки уставки рядом: давление, подпитка или питательный насос. Каждое нажатие выбирает следующую. Что выбрано, видно при наведении."
	circuit = NSR_AUX_AUTO
	cooldown = 4
	icon_state = "btn_amber"
	/// Номер выбранной цели в списке keys().
	var/index = 1

/obj/structure/reactor_part/button/setsel/proc/keys()
	return list("pzr", "makeup", "feed")

/// Ключ выбранной цели (для nsr_setpoint_info).
/obj/structure/reactor_part/button/setsel/proc/current_key()
	var/list/K = keys()
	return K[clamp(index, 1, length(K))]

/obj/structure/reactor_part/button/setsel/press(mob/user, obj/machinery/submarine_reactor_core/R)
	var/list/K = keys()
	index = index % length(K) + 1
	var/list/info = nsr_setpoint_info(R, current_key())
	if(info)
		to_chat(user, SPAN_NOTICE(nsr_tr("Selected: [info[1]] ([info[3]] [info[4]]).", "Выбрано: [info[2]] ([info[3]] [info[5]]).")))
	else
		to_chat(user, SPAN_WARNING(nsr_tr("Selected: an automation that is not connected.", "Выбрана автоматика, которая не подключена.")))

/obj/structure/reactor_part/button/setsel/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	if(!R)
		return ""
	var/list/info = nsr_setpoint_info(R, current_key())
	if(!info)
		return nsr_tip_value(nsr_tr("Selected", "Выбрано"), nsr_tr("not connected", "не подключено"), "#ff8080")
	return "[nsr_tip_value(nsr_tr("Selected", "Выбрано"), nsr_is_ru() ? info[2] : info[1])]<br>[nsr_tip_value(nsr_tr("Setpoint", "Уставка"), "[info[3]] [nsr_is_ru() ? info[5] : info[4]]")]"

// ----------------------------------------------------------------------------
// ТУМБЛЕРЫ (ревизия 39)
// ----------------------------------------------------------------------------

/// Тумблер на столе реактора: вверху включено. Подтипы задают is_on() и flip(). Положение берётся из состояния реактора.
/obj/structure/reactor_part/toggle
	name = "switch"
	desc = "A hardwired toggle switch."
	icon_state = "sw_down"
	shows_state = TRUE
	var/cooldown = 10
	var/next_flip = 0
	var/icon_on = "sw_up"
	var/icon_off = "sw_down"

/// Включено ли то, чем управляет тумблер. Подтипы переопределяют.
/obj/structure/reactor_part/toggle/proc/is_on(obj/machinery/submarine_reactor_core/R)
	return FALSE

/// Само переключение. Подтипы переопределяют. Язык игрока уже выбран, реактор жив.
/obj/structure/reactor_part/toggle/proc/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	return

/obj/structure/reactor_part/toggle/refresh()
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	var/new_state = (R && is_on(R)) ? icon_on : icon_off
	if(icon_state != new_state)
		icon_state = new_state

/obj/structure/reactor_part/toggle/attack_hand(mob/user)
	toggle(user)
	return TRUE

/obj/structure/reactor_part/toggle/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	toggle(user)
	return TRUE

/obj/structure/reactor_part/toggle/proc/toggle(mob/user)
	if(world.time < next_flip)
		return
	next_flip = world.time + cooldown
	nsr_lang_for(user)
	if(circuit && !circuit_ok(user))
		return
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	playsound(src, pick('sound/machines/switch1.ogg', 'sound/machines/switch2.ogg', 'sound/machines/switch3.ogg', 'sound/machines/switch4.ogg'), 50, TRUE)
	if(!desk_powered())
		to_chat(user, SPAN_WARNING(nsr_tr("The switch does nothing: the desk has no power.", "Тумблер ничего не делает: на столе нет питания.")))
		return
	if(!R)
		to_chat(user, SPAN_WARNING(nsr_tr("The switch does nothing: there is no link to a reactor.", "Тумблер ничего не делает: нет связи с реактором.")))
		return
	if(R.is_dead() && vessel_bound)
		to_chat(user, SPAN_DANGER(nsr_tr("The reactor vessel is lost: this control does nothing now.", "Сосуд реактора потерян: этот орган больше ничего не делает.")))
		return
	flip(user, R)
	refresh()

/obj/structure/reactor_part/toggle/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("It is [icon_state == icon_on ? "up (on)" : "down (off)"].", "Он [icon_state == icon_on ? "вверху (включено)" : "внизу (выключено)"]."))

/// Защита реактора: вверху включена (аварийный SCRAM по условиям).
/obj/structure/reactor_part/toggle/protection
	vessel_bound = TRUE
	name = "REACTOR PROTECTION switch"
	desc = "A toggle switch. Up means the reactor protection is armed: it drops the rods by itself when a limit is crossed."
	ru_desc = "Тумблер. Вверху защита реактора включена: при выходе за предел она сама сбрасывает стержни."

/obj/structure/reactor_part/toggle/protection/is_on(obj/machinery/submarine_reactor_core/R)
	return R.rps_enabled

/obj/structure/reactor_part/toggle/protection/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_rps_toggle(user)

/// Автоматика стержней: вверху включена (держит заданную температуру ядра).
/obj/structure/reactor_part/toggle/rods_auto
	vessel_bound = TRUE
	name = "ROD AUTOMATION switch"
	desc = "A toggle switch. Up means the rod automation is on and moves the rods by itself. Switch it off to move the rods by hand."
	ru_desc = "Тумблер. Вверху автоматика стержней включена и двигает стержни сама. Выключите её, чтобы двигать стержни вручную."

/obj/structure/reactor_part/toggle/rods_auto/is_on(obj/machinery/submarine_reactor_core/R)
	return R.auto_rods

/obj/structure/reactor_part/toggle/rods_auto/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.toggle_auto_rods(user)

/// Форсаж: вверху включён.
/obj/structure/reactor_part/toggle/boost
	vessel_bound = TRUE
	name = "NEUTRON ACCELERATOR switch"
	desc = "A toggle switch: Neutron Accelerator 3000. Up means the accelerator fires neutron beams into the core: more heat from the same rods, a smaller margin. It cannot be switched on while the reactor is damaged or tripped."
	ru_desc = "Тумблер: Нейтронный ускоритель 3000. Вверху ускоритель стреляет пучками нейтронов в активную зону: больше тепла от тех же стержней, меньше запас. Нельзя включить при повреждённом или остановленном реакторе."

/obj/structure/reactor_part/toggle/boost/is_on(obj/machinery/submarine_reactor_core/R)
	return R.boost

/obj/structure/reactor_part/toggle/boost/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.toggle_boost(user)

/// Автоматика питательного насоса: вверху включена.
/obj/structure/reactor_part/toggle/feed_auto
	name = "FEEDWATER AUTOMATION switch"
	desc = "A toggle switch. Up means the feedwater pump holds the steam generator water level by itself. Switch it off to set the pump speed by hand."
	ru_desc = "Тумблер. Вверху питательный насос сам держит уровень воды в парогенераторах. Выключите, чтобы задать скорость вручную."

/obj/structure/reactor_part/toggle/feed_auto/is_on(obj/machinery/submarine_reactor_core/R)
	return R.feed_pump && R.feed_pump.auto

/obj/structure/reactor_part/toggle/feed_auto/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_feed_auto(user)

/// Автоматика давления компенсатора: вверху включена.
/obj/structure/reactor_part/toggle/pzr_auto
	name = "PRESSURE AUTOMATION switch"
	desc = "A toggle switch. Up means the pressurizer holds the primary pressure by itself with the heaters and the spray. Switch it off to set them by hand."
	ru_desc = "Тумблер. Вверху компенсатор сам держит давление первого контура нагревателями и впрыском. Выключите, чтобы задать их вручную."

/obj/structure/reactor_part/toggle/pzr_auto/is_on(obj/machinery/submarine_reactor_core/R)
	return R.pressurizer && R.pressurizer.auto

/obj/structure/reactor_part/toggle/pzr_auto/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_pzr_auto(user)

/// Предохранительный клапан компенсатора, вручную: вверху поднят (стравливает давление).
/obj/structure/reactor_part/toggle/pzr_relief
	name = "RELIEF VALVE switch"
	desc = "A toggle switch. Up means the pressurizer relief valve is lifted by hand and vents the primary circuit. It does not work while the block valve is closed."
	ru_desc = "Тумблер. Вверху предохранительный клапан компенсатора поднят вручную и стравливает давление первого контура. Не работает при закрытом отсечном клапане."

/obj/structure/reactor_part/toggle/pzr_relief/is_on(obj/machinery/submarine_reactor_core/R)
	return R.pressurizer && R.pressurizer.relief_manual

/obj/structure/reactor_part/toggle/pzr_relief/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_pzr_relief(user)

/// Отсечной клапан предохранительного: вверху открыт, внизу закрыт (клапан отсечён, поднять его нельзя).
/obj/structure/reactor_part/toggle/pzr_block
	name = "RELIEF BLOCK VALVE switch"
	desc = "A toggle switch. Up means the block valve in front of the pressurizer relief valve is open, down means it is closed and the relief valve is isolated."
	ru_desc = "Тумблер. Вверху отсечной клапан перед предохранительным клапаном компенсатора открыт, внизу закрыт, и предохранительный клапан отсечён."

/obj/structure/reactor_part/toggle/pzr_block/is_on(obj/machinery/submarine_reactor_core/R)
	return R.pressurizer && !R.pressurizer.block_closed

/obj/structure/reactor_part/toggle/pzr_block/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_pzr_block(user)

/// Автоматика подпитки: вверху включена.
/obj/structure/reactor_part/toggle/makeup_auto
	name = "MAKEUP AUTOMATION switch"
	desc = "A toggle switch. Up means the makeup pump holds the primary circuit water level by itself. Switch it off to set the pump by hand."
	ru_desc = "Тумблер. Вверху насос подпитки сам держит уровень воды первого контура. Выключите, чтобы задать насос вручную."

/obj/structure/reactor_part/toggle/makeup_auto/is_on(obj/machinery/submarine_reactor_core/R)
	return R.makeup_pump && R.makeup_pump.auto

/obj/structure/reactor_part/toggle/makeup_auto/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	R.act_makeup_auto(user)

/// Паровой клапан парогенератора с номером n (по порядку у ядра): вверху открыт.
/obj/structure/reactor_part/toggle/sg_valve
	name = "STEAM VALVE switch"
	desc = "A toggle switch. Up means the steam generator steam valve is open, down means it is closed and the generator is cut off from the steam line."
	ru_desc = "Тумблер. Вверху паровой клапан парогенератора открыт, внизу закрыт и парогенератор отрезан от паровой линии."
	/// Номер парогенератора по порядку в списке ядра.
	var/n = 1

/obj/structure/reactor_part/toggle/sg_valve/Initialize()
	. = ..()
	name = "STEAM GENERATOR [n] STEAM VALVE switch"

/obj/structure/reactor_part/toggle/sg_valve/is_on(obj/machinery/submarine_reactor_core/R)
	var/obj/machinery/submarine_steam_generator/G = R.steam_gen_by_number(n)
	return G && !G.steam_valve_closed

/obj/structure/reactor_part/toggle/sg_valve/flip(mob/user, obj/machinery/submarine_reactor_core/R)
	if(!R.steam_gen_by_number(n))
		to_chat(user, SPAN_WARNING(nsr_tr("There is no steam generator [n] on this reactor.", "У этого реактора нет парогенератора [n].")))
		return
	R.act_sg_valve(user, n)

// ----------------------------------------------------------------------------
// ЛАМПЫ
// ----------------------------------------------------------------------------

/// Индикаторная лампа стола реактора. Подтипы задают, когда она горит (is_lit) и каким цветом (lit_color).
/obj/structure/reactor_part/lamp
	name = "indicator lamp"
	desc = "An indicator lamp."
	icon_state = "lamp_off"
	shows_state = TRUE
	/// Цвет, когда горит: "red", "green", "amber" или "red_blink".
	var/lit_color = "red"

/// Должна ли лампа гореть при таком состоянии реактора. Подтипы переопределяют.
/obj/structure/reactor_part/lamp/proc/is_lit(obj/machinery/submarine_reactor_core/R)
	return FALSE

/obj/structure/reactor_part/lamp/refresh()
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	var/obj/structure/reactor_part/panel/P = find_panel()
	var/new_state = (R && is_lit(R)) ? "lamp_[lit_color]" : "lamp_off"
	if(!desk_powered() || (P && P.lamp_cut))
		new_state = "lamp_off"
	else if(P && world.time < P.lamp_test_until)
		new_state = "lamp_[lit_color]"
	if(icon_state != new_state)
		icon_state = new_state

/obj/structure/reactor_part/lamp/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("It is [icon_state == "lamp_off" ? "dark" : "lit"].", "Она [icon_state == "lamp_off" ? "не горит" : "горит"]."))

/// Красная: SCRAM сработал, стержни сброшены.
/obj/structure/reactor_part/lamp/scram
	name = "SCRAM lamp"
	desc = "A red lamp. Lit while the SCRAM is engaged and the control rods are locked in."
	ru_desc = "Красная лампа. Горит, пока SCRAM сработал и стержни заперты внизу."
	lit_color = "red"

/obj/structure/reactor_part/lamp/scram/is_lit(obj/machinery/submarine_reactor_core/R)
	return R.scrammed

/// Красная мигающая: есть неподтверждённая тревога.
/obj/structure/reactor_part/lamp/alarm
	name = "UNACKNOWLEDGED ALARM lamp"
	desc = "A red lamp. Blinks while there are unacknowledged alarms on the annunciator. Click it to acknowledge them and mute the siren."
	ru_desc = "Красная лампа. Мигает, пока на табло есть неподтверждённые тревоги. Нажмите на неё, чтобы подтвердить их и заглушить сирену."
	lit_color = "red_blink"

/// Нажатие на лампу тревоги подтверждает тревоги и глушит сирену, но не возвращает её (ревизия 42).
/obj/structure/reactor_part/lamp/alarm/attack_hand(mob/user)
	acknowledge(user)
	return TRUE

/obj/structure/reactor_part/lamp/alarm/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	acknowledge(user)
	return TRUE

/obj/structure/reactor_part/lamp/alarm/proc/acknowledge(mob/user)
	nsr_lang_for(user)
	if(!desk_powered())
		to_chat(user, SPAN_WARNING(nsr_tr("The lamp does not react: the desk has no power.", "Лампа не реагирует: на столе нет питания.")))
		return
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	if(R)
		R.act_alarm_ack(user)

/obj/structure/reactor_part/lamp/alarm/is_lit(obj/machinery/submarine_reactor_core/R)
	return R.has_unacked_alarm()

/// Зелёная: защита реактора включена.
/obj/structure/reactor_part/lamp/protection
	name = "PROTECTION ARMED lamp"
	desc = "A green lamp. Lit while the reactor protection is armed."
	ru_desc = "Зелёная лампа. Горит, пока защита реактора включена."
	lit_color = "green"

/obj/structure/reactor_part/lamp/protection/is_lit(obj/machinery/submarine_reactor_core/R)
	return R.rps_enabled && R.automation_available()

/// Зелёная: автоматика стержней включена.
/obj/structure/reactor_part/lamp/rods_auto
	name = "ROD AUTOMATION lamp"
	desc = "A green lamp. Lit while the rod automation is on."
	ru_desc = "Зелёная лампа. Горит, пока автоматика стержней включена."
	lit_color = "green"

/obj/structure/reactor_part/lamp/rods_auto/is_lit(obj/machinery/submarine_reactor_core/R)
	return R.auto_rods && R.automation_available()

/// Подпись под лампой табло (ревизия 76): мелкий шрифт с обводкой, до трёх знаков.
/proc/nsr_lamp_label(text)
	return "<center><span style=\"font-family: 'Small Fonts'; font-size: [NSR_LAMP_LABEL_FONT]px; color: #D7DEE6; -dm-text-outline: 1px #000000\">[text]</span></center>"

/// Лампа тревоги одной плитки табло (ревизия 75, просьба автора: все тревоги на физический пульт). Жёлтая при предупреждении, красная при аварии,
/// мигает, пока тревогу не подтвердили. Нажатие подтверждает тревоги, как лампа непринятой тревоги. Плитка задаётся tile_id (ключ nsr_alarm_labels).
/obj/structure/reactor_part/lamp/alarm/tile
	name = "alarm lamp"
	desc = "An annunciator lamp. Amber means a warning, red means an alarm; it blinks until the alarm is acknowledged. Click it to acknowledge the alarms."
	ru_desc = "Лампа табло. Жёлтая означает предупреждение, красная аварию, мигает, пока тревогу не подтвердили. Нажмите на неё, чтобы подтвердить тревоги."
	lit_color = "red"
	/// Какая плитка табло реактора (ключ nsr_alarm_labels).
	var/tile_id = ""
	/// Короткая подпись под лампой (до трёх знаков, латиница: шрифт и язык подписи общие для всех игроков, полное название видно по наведению).
	var/label_text = ""

/obj/structure/reactor_part/lamp/alarm/tile/Initialize()
	. = ..()
	var/label = nsr_alarm_labels[tile_id]
	if(label)
		name = "[label] lamp"
		ru_name = "Лампа: [nsr_alarm_labels_ru[tile_id]]"
	if(label_text)
		maptext = nsr_lamp_label(label_text)
		maptext_width = 32
		maptext_height = 8
		maptext_x = 0
		maptext_y = 3

/obj/structure/reactor_part/lamp/alarm/tile/is_lit(obj/machinery/submarine_reactor_core/R)
	return (R.annunciator.levels[tile_id] || 0) > 0

/obj/structure/reactor_part/lamp/alarm/tile/refresh()
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	var/obj/structure/reactor_part/panel/P = find_panel()
	var/new_state = "lamp_off"
	if(!desk_powered() || (P && P.lamp_cut))
		new_state = "lamp_off"
	else if(P && world.time < P.lamp_test_until)
		new_state = "lamp_red"
	else if(R)
		var/lvl = R.annunciator.levels[tile_id] || 0
		if(lvl)
			var/blink = lvl > (R.annunciator.ack[tile_id] || 0)
			new_state = (lvl >= 2) ? (blink ? "lamp_red_blink" : "lamp_red") : (blink ? "lamp_amber_blink" : "lamp_amber")
	if(icon_state != new_state)
		icon_state = new_state

// ----------------------------------------------------------------------------
// ДИСПЛЕЙ
// ----------------------------------------------------------------------------

/// Дисплей реактора: температура ядра и положение стержней по очереди, при SCRAM надпись SCRAM красным.
/// По клику (и в осмотре вблизи) выдаёт в чат полное состояние.
/obj/structure/reactor_part/display
	name = "reactor display"
	desc = "A small display. It alternates between the core temperature (C) and the control rod position (%). Click it to open the full reactor panel window; examine it from close up for a short status."
	ru_desc = "Маленький дисплей. Показывает по очереди температуру ядра (C) и положение стержней (%). Нажмите на него, чтобы открыть полное окно пульта реактора; краткое состояние выдаёт осмотр вблизи."
	icon_state = "disp_off"
	shows_state = TRUE
	maptext_width = 40
	maptext_x = -4
	maptext_y = 10
	var/show_rods = FALSE
	var/shown_text = ""
	/// Скрытый пульт на этой плите: его окно открывает клик по дисплею (ревизия 49).
	var/obj/machinery/computer/submarine_reactor_console/desk/panel

/// Окно пульта, которое принадлежит дисплею стола. Прозрачный и не плотный: на карте его не видно, клики проходят к деталям стола.
/// Нужен вид (alpha 0, а не invisibility), потому что NanoUI проверяет, что пульт в поле зрения игрока.
/obj/machinery/computer/submarine_reactor_console/desk
	name = "reactor panel"
	alpha = 0
	mouse_opacity = 0
	density = FALSE
	anchored = TRUE

/obj/structure/reactor_part/display/Initialize()
	. = ..()
	panel = new(get_turf(src))
	panel.reactor_id = reactor_id

/obj/structure/reactor_part/display/Destroy()
	QDEL_NULL(panel)
	return ..()

/// Открыть полное окно пульта. Нет связи с реактором или нет скрытого пульта: вместо окна короткий текст.
/obj/structure/reactor_part/display/proc/open_panel(mob/user)
	if(!find_unit() || !panel || QDELETED(panel) || !desk_powered())
		to_chat(user, status_lines(user))
		return
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	panel.interface_interact(user)

/obj/structure/reactor_part/display/refresh()
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	var/new_state = "disp_off"
	var/new_text = ""
	var/obj/structure/reactor_part/panel/P = find_panel()
	if(R && (!desk_powered() || (P && P.lamp_cut)))
		R = null // нет питания или оборван провод индикации: экран тёмный
	else if(R && P && world.time < P.lamp_test_until)
		new_state = "disp_ok" // проверка ламп: все сегменты горят
		new_text = "8888"
		R = null
	if(R)
		if(R.is_dead())
			new_state = "disp_alarm"
			new_text = "ERR"
		else
			new_state = (R.scrammed || R.has_unacked_alarm()) ? "disp_alarm" : "disp_ok"
			show_rods = !show_rods
			new_text = R.scrammed ? "SCRAM" : (show_rods ? "[round(R.rods_pos)]%" : "[round(R.core_temperature)]C")
	if(icon_state != new_state)
		icon_state = new_state
	if(new_text != shown_text)
		shown_text = new_text
		maptext = length(new_text) ? "<span style='font-family: Arial; font-size: 5px; color: [(new_text == "SCRAM" || new_text == "ERR") ? "#ff8080" : "#7cfc9a"]; text-align: center;'>[new_text]</span>" : ""

/// Полное состояние текстом, на языке игрока.
/obj/structure/reactor_part/display/proc/status_lines(mob/user)
	nsr_lang_for(user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	if(!desk_powered())
		return nsr_tr("The display is dark: the desk has no power.", "Экран тёмный: на столе нет питания.")
	if(!R)
		return nsr_tr("The display is blank: no link to a reactor.", "Экран пуст: нет связи с реактором.")
	if(R.is_dead())
		return SPAN_DANGER(nsr_tr("The display shows only errors: the reactor is beyond control.", "Экран показывает только ошибки: реактор вышел из-под контроля."))
	var/list/L = list()
	L += nsr_tr("Core temperature: [round(R.core_temperature)] C.", "Температура ядра: [round(R.core_temperature)] C.")
	L += nsr_tr("Control rods: [round(R.rods_pos)] % (target [round(R.rods_target)] %).", "Стержни: [round(R.rods_pos)] % (цель [round(R.rods_target)] %).")
	L += nsr_tr("Rod automation [R.auto_rods ? "on" : "off"]. Protection [R.rps_enabled ? "armed" : "disarmed"].", "Автоматика стержней [R.auto_rods ? "включена" : "выключена"]. Защита [R.rps_enabled ? "включена" : "отключена"].")
	if(R.scrammed)
		L += SPAN_DANGER(nsr_tr("SCRAM engaged: [R.scram_reason].", "SCRAM сработал: [R.scram_reason]."))
	if(R.feed_pump && R.feed_pump.air_pocket >= 5)
		L += SPAN_WARNING(nsr_tr("Air in the feedwater line: [round(R.feed_pump.air_pocket)] %.", "Воздух в питательной линии: [round(R.feed_pump.air_pocket)] %."))
	if(R.loop_contamination >= 1)
		L += SPAN_WARNING(nsr_tr("Second circuit contamination: [round(R.loop_contamination)] %.", "Заражение второго контура: [round(R.loop_contamination)] %."))
	if(R.has_unacked_alarm())
		L += SPAN_WARNING(nsr_tr("There are unacknowledged alarms.", "Есть неподтверждённые тревоги."))
	return jointext(L, "\n")

/obj/structure/reactor_part/display/attack_hand(mob/user)
	open_panel(user)
	return TRUE

/obj/structure/reactor_part/display/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	open_panel(user)
	return TRUE

/obj/structure/reactor_part/display/examine(mob/user, distance)
	. = ..()
	if(distance <= 3)
		to_chat(user, status_lines(user))

// ----------------------------------------------------------------------------
// СЕРВИСНЫЕ ПАНЕЛИ СТОЛОВ РЕАКТОРА (ревизия 55)
// ----------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(reactor_desk_panels)

/// Сервисная панель на торце стола реактора. Отвёртка открывает и закрывает, при открытой панели кусачки, мультитул и сигнализатор
/// работают с проводами (/datum/wires/submarine_reactor_desk). Цвета проводов случайные на раунд. Три провода: цепь SCRAM, реле защиты
/// и индикация. Состояние проводов лежит здесь, а кнопка SCRAM, лампы и дисплей спрашивают его через find_panel().
/obj/structure/reactor_part/panel
	name = "service panel"
	desc = "A screwed-on service panel in the reactor desk. The wires of the desk run behind it."
	ru_name = "Сервисная панель"
	ru_desc = "Привинченная сервисная панель в столе реактора. За ней проходят провода стола."
	icon_state = "panel_closed"
	needs_power = FALSE // сервисная панель механическая
	/// "reactor" (стол реактора) или "aux" (вспомогательный стол): какой стол обслуживает панель.
	var/kind = "reactor"
	var/panel_open = FALSE
	var/datum/wires/wires
	/// TRUE, пока оборвана цепь SCRAM: красная кнопка щёлкает впустую.
	var/scram_cut = FALSE
	/// TRUE, пока оборвано реле защиты: защита реактора не срабатывает сама (то же лежит в ядре, rps_relay_cut).
	var/rps_cut = FALSE
	/// TRUE, пока оборван провод индикации: лампы и дисплей тёмные.
	var/lamp_cut = FALSE
	/// До какого момента (world.time) горят все лампы: проверка ламп после импульса.
	var/lamp_test_until = 0

/obj/structure/reactor_part/panel/Initialize()
	. = ..()
	GLOB.reactor_desk_panels += src
	wires = make_wires()

/obj/structure/reactor_part/panel/Destroy()
	GLOB.reactor_desk_panels -= src
	QDEL_NULL(wires)
	if(rps_cut)
		var/obj/machinery/submarine_reactor_core/R = find_unit()
		if(R)
			R.rps_relay_cut = FALSE
	return ..()

/obj/structure/reactor_part/panel/proc/make_wires()
	return new /datum/wires/submarine_reactor_desk(src)

/obj/structure/reactor_part/panel/on_update_icon()
	icon_state = panel_open ? "panel_open" : "panel_closed"

/obj/structure/reactor_part/panel/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("The panel is [panel_open ? "open" : "screwed shut"].", "Панель [panel_open ? "открыта" : "закручена"]."))

/obj/structure/reactor_part/panel/tip_state(mob/user)
	return nsr_tip_value(nsr_tr("Panel", "Панель"), panel_open ? nsr_tr("open", "открыта") : nsr_tr("screwed shut", "закручена"), panel_open ? "#ffd479" : "#9aa4ad")

/obj/structure/reactor_part/panel/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	if(isScrewdriver(tool))
		panel_open = !panel_open
		update_icon()
		user.nsr_visible("[user] [panel_open ? "opens" : "closes"] the service panel of \the [src].", "[user] [panel_open ? "открывает" : "закрывает"] сервисную панель [src].", "You [panel_open ? "open" : "close"] the service panel of \the [src].", "Вы [panel_open ? "открываете" : "закрываете"] сервисную панель [src].")
		playsound(src, 'sound/items/Screwdriver.ogg', 50, TRUE)
		return TRUE
	if(panel_open && (isWirecutter(tool) || isMultitool(tool) || istype(tool, /obj/item/device/assembly/signaler)))
		wires.Interact(user)
		return TRUE
	return TRUE

/// Сервисная панель вспомогательного стола (у северной стены БЩУ): провода насосов, компенсатора давления и автоматик с клапанами.
/// Оборванная цепь делает мёртвыми кнопки и тумблеры своей группы (их circuit), импульс мультитула заклинивает их на NSR_AUX_JAM_TIME.
/obj/structure/reactor_part/panel/aux
	desc = "A screwed-on service panel in the auxiliary desk. The wires of the pump, pressurizer and valve circuits run behind it."
	ru_desc = "Привинченная сервисная панель во вспомогательном столе. За ней проходят провода цепей насосов, компенсатора давления и автоматик с клапанами."
	kind = "aux"
	/// Битовая маска оборванных цепей (NSR_AUX_*).
	var/circuit_cut = 0
	/// Цепь (строка с числом) -> до какого момента (world.time) заклинила после импульса.
	var/list/jam_until = list()

/obj/structure/reactor_part/panel/aux/make_wires()
	return new /datum/wires/submarine_aux_desk(src)

/// Мертва ли цепь: оборвана или заклинила. flag это NSR_AUX_*.
/obj/structure/reactor_part/panel/aux/proc/circuit_dead(flag)
	return (circuit_cut & flag) || (world.time < jam_until["[flag]"])

/obj/structure/reactor_part/panel/aux/proc/jam(flag)
	jam_until["[flag]"] = world.time + NSR_AUX_JAM_TIME
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)

// ----------------------------------------------------------------------------
// ПОДСКАЗКИ: русские названия и состояние (ревизия 55)
// ----------------------------------------------------------------------------

/obj/structure/reactor_part/button/ack
	ru_name = "Подтвердить и заглушить"

/obj/structure/reactor_part/button/reset
	ru_name = "Сброс SCRAM"

/obj/structure/reactor_part/button/scram
	ru_name = "SCRAM (аварийная защита)"

/obj/structure/reactor_part/button/scram/tip_state(mob/user)
	return nsr_tip_value(nsr_tr("Cover", "Крышка"), cover_open ? nsr_tr("up", "поднята") : nsr_tr("down", "опущена"), cover_open ? "#ffd479" : "#9aa4ad")

/obj/structure/reactor_part/button/makeup_stop
	ru_name = "Останов насоса подпитки"
	circuit = NSR_AUX_PUMPS

/obj/structure/reactor_part/button/rods/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	return R ? nsr_tip_value(nsr_tr("Rods", "Стержни"), "[round(R.rods_pos)] % (→ [round(R.rods_target)] %)") : ""

/obj/structure/reactor_part/button/step/ppump
	circuit = NSR_AUX_PUMPS

/obj/structure/reactor_part/button/step/ppump/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	return R ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(R.primary_pump.speed)] %") : ""

/obj/structure/reactor_part/button/step/feed
	circuit = NSR_AUX_PUMPS

/obj/structure/reactor_part/button/step/feed/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	return R ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(R.feed_pump.speed)] %") : ""

/obj/structure/reactor_part/button/step/makeup
	circuit = NSR_AUX_PUMPS

/obj/structure/reactor_part/button/step/makeup/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	return R ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(R.makeup_pump.setting)] %") : ""

/obj/structure/reactor_part/button/step/heater
	circuit = NSR_AUX_PZR

/obj/structure/reactor_part/button/step/heater/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	return R ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(R.pressurizer.heater)] %") : ""

/obj/structure/reactor_part/button/step/spray
	circuit = NSR_AUX_PZR

/obj/structure/reactor_part/button/step/spray/tip_state(mob/user)
	var/obj/machinery/submarine_reactor_core/R = find_unit()
	return R ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(R.pressurizer.spray)] %") : ""

/obj/structure/reactor_part/toggle/tip_state(mob/user)
	var/on = (icon_state == icon_on)
	return nsr_tip_value(nsr_tr("State", "Положение"), on ? nsr_tr("up (on)", "вверху (включено)") : nsr_tr("down (off)", "внизу (выключено)"), on ? "#7ee787" : "#ff8080")

/obj/structure/reactor_part/toggle/protection
	ru_name = "Защита реактора"

/obj/structure/reactor_part/toggle/rods_auto
	ru_name = "Автоматика стержней"

/obj/structure/reactor_part/toggle/boost
	ru_name = "Нейтронный ускоритель"
	circuit = NSR_AUX_AUTO

/obj/structure/reactor_part/toggle/feed_auto
	ru_name = "Автоматика питания"
	circuit = NSR_AUX_AUTO

/obj/structure/reactor_part/toggle/pzr_auto
	ru_name = "Автоматика давления"
	circuit = NSR_AUX_PZR

/obj/structure/reactor_part/toggle/pzr_relief
	ru_name = "Предохранительный клапан"
	circuit = NSR_AUX_PZR

/obj/structure/reactor_part/toggle/pzr_block
	ru_name = "Блокировка предохранителя"
	circuit = NSR_AUX_PZR

/obj/structure/reactor_part/toggle/makeup_auto
	ru_name = "Автоматика подпитки"
	circuit = NSR_AUX_AUTO

/obj/structure/reactor_part/toggle/sg_valve
	circuit = NSR_AUX_AUTO

/obj/structure/reactor_part/toggle/sg_valve/tip_title(mob/user)
	return nsr_is_ru() ? "Паровой клапан парогенератора [n]" : name

/obj/structure/reactor_part/lamp/tip_state(mob/user)
	var/lit = (icon_state != "lamp_off")
	return nsr_tip_value(nsr_tr("Lamp", "Лампа"), lit ? nsr_tr("lit", "горит") : nsr_tr("dark", "не горит"), lit ? "#ffd479" : "#9aa4ad")

/obj/structure/reactor_part/lamp/scram
	ru_name = "Лампа: SCRAM сработал"

/obj/structure/reactor_part/lamp/alarm
	ru_name = "Лампа: непринятая тревога"

/obj/structure/reactor_part/lamp/protection
	ru_name = "Лампа: защита включена"

/obj/structure/reactor_part/lamp/rods_auto
	ru_name = "Лампа: автоматика стержней"

/obj/structure/reactor_part/display
	ru_name = "Дисплей реактора (клик открывает пульт)"

/obj/structure/reactor_part/display/tip_state(mob/user)
	return replacetext(status_lines(user), "\n", "<br>")

