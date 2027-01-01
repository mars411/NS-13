/*
	ФИЗИЧЕСКИЙ ПУЛЬТ ТУРБИНЫ (ревизии 34 и 36)

	Белый операторский стол с наклонной панелью, как в БЩУ настоящей станции: на нём настоящие кнопки, тумблеры, лампы и дисплей,
	а не окно на экране. Всё кликается мышью. Стол стоит на переднем плане зала, оператор встаёт в его подкову и смотрит на панель.

	Что есть:
	- корпус (/obj/structure/turbine_desk): кусок стола на 8 направлений, из них собирается подкова;
	- кнопки (/obj/structure/turbine_part/button): ПОДТВЕРДИТЬ ТРЕВОГИ, СБРОС СТОПОРНОГО КЛАПАНА, АВАРИЙНЫЙ ОСТАНОВ под защитной крышкой;
	- тумблеры (/obj/structure/turbine_part/toggle): АВТОМАТ ГЕНЕРАТОРА и РЕГУЛЯТОР ОБОРОТОВ, стоят вверху, когда включено;
	- лампы (/obj/structure/turbine_part/lamp): стопорный клапан закрыт, автомат замкнут, непринятая тревога (мигает), защита отключена;
	- дисплей (/obj/structure/turbine_part/display): обороты и мощность на самом экране; клик открывает полное окно пульта турбины (ревизия 49: экранной консоли в БЩУ больше нет, окно принадлежит скрытому /obj/machinery/computer/submarine_turbine_console/desk), краткое состояние даёт осмотр вблизи;
	- сервисная панель (/obj/structure/turbine_part/panel, ревизия 37) на ножке стола: отвёртка открывает, кусачки и мультитул работают с тремя проводами
	  (цепь аварийного останова, индикация, кардридер), ЕМАГ закорачивает кардридер; рядом ключ ОБХОД ЗАЩИТЫ (/toggle/bypass) с тем же допуском, что и на экранном пульте.

	Всё проводное, электричество не нужно: как в БЩУ, где аварийные цепи работают от своего питания. Кнопки и тумблеры зовут те же процедуры
	генератора (act_ack, act_emergency_stop, reset_stop_valve, act_breaker_toggle, act_governor_toggle), что и окно пульта, поэтому поведение
	у обоих одинаковое. Всё привязано к турбине по turbine_id (по умолчанию "main", как у остальных частей турбины).

	Заглушить сирену здесь нет: у турбины сирены пока нет, есть только табло. Когда появится, кнопка встанет рядом с подтверждением.

	Спрайты. Корпус стола: icons/obj/structures/reactor_panel.dmi из NuPhase, без изменений (CC BY-SA 3.0).
	Кнопки и тумблеры: из NuPhase (icons/obj/power.dmi), в исходном размере, кнопки перекрашены. Лампы и дисплеи нарисованы для NS-13.
	Источник и лицензии: README, раздел «Заимствованные ресурсы».

	Как собирать стол на карте (раскладка NuPhase, подкова):
	  угол dir 6 (запад, pixel_x -2) | плиты dir 2 (с деталями) | угол dir 10 (восток)
	  крыло dir 4 (запад, pixel_x 8)                              крыло dir 8 (восток)
	У плит pixel_y = 6, у углов и крыльев pixel_y = 5. Детали ставятся на клетку плиты со своими pixel_x и pixel_y (-2 на наклонной панели).
*/

/// Корпус пульта. Сам ничего не делает: это мебель, на которой стоят детали.
/obj/structure/turbine_desk
	name = "control desk"
	desc = "A white operator's desk with a sloped panel for buttons and displays, like in the control room of a real power plant."
	icon = 'icons/obj/structures/reactor_panel.dmi'
	icon_state = ""
	anchored = TRUE
	density = TRUE
	opacity = FALSE
	throwpass = TRUE
	layer = STRUCTURE_LAYER

// ----------------------------------------------------------------------------
// ОБЩАЯ ОСНОВА: всё, что стоит на столе
// ----------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(turbine_desk_panels)

/// Есть ли питание у стола или пульта БЩУ (ревизия 79): лампы, экраны, кнопки и тумблеры питаются от канала оборудования щитка (АПЦ) той зоны, где стоят.
/// Щиток зоны питается от контура аккумуляторов, поэтому при полном обесточивании стол гаснет. Деталь вне зоны (отладка) считается запитанной.
/proc/nsr_desk_powered(atom/A)
	var/area/ar = get_area(A)
	return !ar || ar.powered(EQUIP)

/// Общая основа кнопок, тумблеров, ламп и дисплея: метка турбины, поиск генератора, подпись на русском при осмотре,
/// обновление вида по таймеру, если деталь показывает состояние.
/obj/structure/turbine_part
	icon = 'icons/obj/submarine_controls.dmi'
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER
	/// Метка турбины, к которой привязана деталь. Должна совпадать с turbine_id генератора.
	var/turbine_id = "main"
	/// Описание на русском для осмотра (имя и описание в игре английские, как у остальных предметов).
	var/ru_desc = ""
	/// Показывает ли деталь состояние (лампы, дисплей, тумблеры): тогда она раз в такт SSobj зовёт refresh().
	var/shows_state = FALSE
	/// Название на русском для подсказки при наведении (если пусто, берётся английское имя).
	var/ru_name = ""
	/// Питается ли деталь от щитка зоны (ревизия 79). FALSE у органов на жёстком проводе: аварийный останов, ключ обхода защиты, сервисная панель.
	var/needs_power = TRUE

/obj/structure/turbine_part/Initialize()
	. = ..()
	if(shows_state)
		START_PROCESSING(SSobj, src)

/obj/structure/turbine_part/Destroy()
	if(shows_state)
		STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/turbine_part/Process()
	refresh()

/// Подтянуть вид к текущему состоянию турбины. Подтипы с shows_state переопределяют.
/obj/structure/turbine_part/proc/refresh()
	return

/// Есть ли у детали питание. Детали на жёстком проводе (needs_power = FALSE) работают всегда.
/obj/structure/turbine_part/proc/desk_powered()
	return !needs_power || nsr_desk_powered(src)

/obj/structure/turbine_part/proc/find_unit()
	for(var/obj/machinery/power/submarine_turbine_generator/G in GLOB.submarine_turbines)
		if(G.turbine_id == turbine_id)
			return G

/// Сервисная панель этого стола (ревизия 37): от неё зависят оборванные провода. Может не быть.
/obj/structure/turbine_part/proc/find_panel()
	for(var/obj/structure/turbine_part/panel/P in GLOB.turbine_desk_panels)
		if(P.turbine_id == turbine_id)
			return P

/obj/structure/turbine_part/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	if(nsr_is_ru() && length(ru_desc))
		to_chat(user, ru_desc)

/// Подсказка при наведении (ревизия 55): название крупно, ниже что делает и текущее состояние.
/obj/structure/turbine_part/MouseEntered(location, control, params)
	if(!istype(usr) || !usr.client)
		return
	nsr_tip_note(usr, src)
	addtimer(new Callback(src, PROC_REF(tip_open), usr, params), NS_TIP_DELAY)

/obj/structure/turbine_part/MouseExited()
	nsr_tip_clear(usr)

/obj/structure/turbine_part/proc/tip_open(mob/user, params)
	if(QDELETED(src) || !nsr_tip_still(user, src))
		return
	nsr_lang_for(user)
	openToolTip(user, src, params, tip_title(user), tip_text(user))

/obj/structure/turbine_part/proc/tip_title(mob/user)
	return (nsr_is_ru() && length(ru_name)) ? ru_name : name

/// Состояние для подсказки (HTML), язык игрока уже выбран. Подтипы переопределяют.
/obj/structure/turbine_part/proc/tip_state(mob/user)
	return ""

/obj/structure/turbine_part/proc/tip_text(mob/user)
	var/hint = (nsr_is_ru() && length(ru_desc)) ? ru_desc : desc
	var/state = tip_state(user)
	return length(state) ? "[hint]<br>[state]" : hint

// ----------------------------------------------------------------------------
// КНОПКИ
// ----------------------------------------------------------------------------

/// Кнопка на столе. Подтипы задают действие в press().
/obj/structure/turbine_part/button
	name = "button"
	desc = "A hardwired control button."
	icon_state = "btn_red"
	/// Пауза между нажатиями, чтобы не стучали по кнопке десять раз в секунду.
	var/cooldown = 10
	var/next_press = 0

/obj/structure/turbine_part/button/attack_hand(mob/user)
	push(user)
	return TRUE

/// Любой предмет в руке это то же нажатие пальцем: бить кнопку нечем.
/obj/structure/turbine_part/button/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	push(user)
	return TRUE

/obj/structure/turbine_part/button/proc/push(mob/user)
	if(world.time < next_press)
		return
	next_press = world.time + cooldown
	nsr_lang_for(user)
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	playsound(src, pick('sound/machines/button1.ogg', 'sound/machines/button2.ogg', 'sound/machines/button3.ogg', 'sound/machines/button4.ogg'), 50, TRUE)
	if(!desk_powered())
		to_chat(user, SPAN_WARNING(nsr_tr("The button does nothing: the desk has no power.", "Кнопка ничего не делает: на столе нет питания.")))
		return
	if(!G)
		to_chat(user, SPAN_WARNING(nsr_tr("The button does nothing: there is no link to a turbine.", "Кнопка ничего не делает: нет связи с турбиной.")))
		return
	press(user, G)

/// Действие кнопки. Язык игрока уже выбран.
/obj/structure/turbine_part/button/proc/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	return

/// Подтвердить тревоги табло (жёлтая).
/obj/structure/turbine_part/button/ack
	name = "ACKNOWLEDGE ALARMS button"
	desc = "A yellow button. Acknowledges the alarms on the turbine annunciator."
	ru_desc = "Жёлтая кнопка. Подтверждает тревоги на табло турбины."
	icon_state = "btn_amber"

/obj/structure/turbine_part/button/ack/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	G.act_ack(user)

/// Сброс стопорного клапана после останова (зелёная).
/obj/structure/turbine_part/button/reset
	name = "STOP VALVE RESET button"
	desc = "A green button. Resets the turbine stop valve after a trip, once the shaft has slowed down and the condenser has cooled."
	ru_desc = "Зелёная кнопка. Сбрасывает стопорный клапан турбины после останова, когда вал замедлился, а конденсатор остыл."
	icon_state = "btn_green"

/obj/structure/turbine_part/button/reset/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	if(G.reset_stop_valve(user))
		to_chat(user, SPAN_NOTICE(nsr_tr("The stop valve is reset.", "Стопорный клапан сброшен.")))

/// Аварийный останов под защитной крышкой (красная). Первый клик поднимает крышку, второй жмёт кнопку.
/// Alt-клик по кнопке опускает крышку обратно.
/obj/structure/turbine_part/button/stop
	name = "EMERGENCY STOP button"
	desc = "A big red button under a protective cover. Slams the turbine stop valve shut at once."
	ru_desc = "Большая красная кнопка под защитной крышкой. Мгновенно закрывает стопорный клапан турбины."
	icon_state = "stop_closed"
	needs_power = FALSE // аварийный останов на жёстком проводе: работает и без питания стола
	var/cover_open = FALSE

/obj/structure/turbine_part/button/stop/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("The cover is [cover_open ? "up" : "down"]. Alt-click closes it.", "Крышка [cover_open ? "поднята" : "опущена"]. Alt-клик опускает её."))

/obj/structure/turbine_part/button/stop/on_update_icon()
	icon_state = cover_open ? "stop_open" : "stop_closed"

/obj/structure/turbine_part/button/stop/push(mob/user)
	if(!cover_open)
		nsr_lang_for(user)
		cover_open = TRUE
		update_icon()
		playsound(src, 'sound/machines/click.ogg', 40, TRUE)
		to_chat(user, SPAN_NOTICE(nsr_tr("You flip the protective cover up.", "Вы поднимаете защитную крышку.")))
		return
	..()

/obj/structure/turbine_part/button/stop/AltClick(mob/user)
	// Возвращаем TRUE всегда: иначе ClickOn считает Alt-клик необработанным и дальше выполняет обычный клик, а он открывает крышку заново.
	if(!in_range(src, user))
		return TRUE
	nsr_lang_for(user)
	cover_open = !cover_open
	update_icon()
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE(cover_open ? nsr_tr("You flip the protective cover up.", "Вы поднимаете защитную крышку.") : nsr_tr("You close the protective cover.", "Вы опускаете защитную крышку.")))
	return TRUE

/obj/structure/turbine_part/button/stop/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	var/obj/structure/turbine_part/panel/P = find_panel()
	if(P && P.stop_cut)
		to_chat(user, SPAN_WARNING(nsr_tr("The button clicks, but nothing happens: the stop circuit is cut.", "Кнопка щёлкает, но ничего не происходит: цепь останова оборвана.")))
		return
	G.act_emergency_stop(user)

/// Найти конденсатор этой турбины (по turbine_id), как это делает пульт (ревизия 41).
/obj/structure/turbine_part/proc/find_condenser()
	for(var/obj/machinery/atmospherics/binary/submarine_condenser/C in GLOB.submarine_condensers)
		if(C.turbine_id == turbine_id)
			return C

/// Найти клапан ручного обхода этой турбины (по turbine_id), ревизия 88.
/obj/structure/turbine_part/proc/find_bypass()
	RETURN_TYPE(/obj/machinery/atmospherics/binary/submarine_bypass_valve)
	for(var/obj/machinery/atmospherics/binary/submarine_bypass_valve/V in GLOB.submarine_bypass_valves)
		if(V.turbine_id == turbine_id)
			return V

/// Найти насос охлаждения конденсатора этой турбины (по turbine_id), ревизия 78.
/obj/structure/turbine_part/proc/find_cooler()
	RETURN_TYPE(/obj/machinery/submarine_cooling_pump)
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		if(P.turbine_id == turbine_id)
			return P

/// Кнопка шага (ревизия 41): двигает заслонку, охлаждение или уставку на фиксированный шаг, как кнопки «-10», «-1», «+1», «+10» в окне пульта.
/obj/structure/turbine_part/button/step
	cooldown = 4
	icon_state = "btn_amber"
	/// Шаг со знаком: проценты для заслонки и охлаждения, обороты в минуту для уставки.
	var/amount = 1
	/// Чем управляет кнопка, для имени.
	var/label = "VALVE"
	/// Название на русском и единица для подсказки.
	var/label_ru = "Шаг"
	var/label_unit = " %"

/obj/structure/turbine_part/button/step/Initialize()
	. = ..()
	name = "[label] [amount > 0 ? "+" : ""][amount] button"
	ru_name = "[label_ru] [amount > 0 ? "+" : ""][amount][label_unit]"

/// Впускная заслонка пара: вверх открывает (больше пара и мощности), вниз закрывает.
/obj/structure/turbine_part/button/step/adm
	label = "ADMISSION"
	desc = "Moves the admission valve by a fixed step. Up opens it (more steam, more power), down closes it. It does not work while the governor holds the valve or the stop valve is shut."
	ru_desc = "Сдвигает впускную заслонку на фиксированный шаг. Вверх открывает её (больше пара и мощности), вниз закрывает. Не работает, пока заслонку держит регулятор или закрыт стопорный клапан."

/obj/structure/turbine_part/button/step/adm/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	if(G.act_adm_move(user, amount))
		to_chat(user, SPAN_NOTICE(nsr_tr("Admission valve: [round(G.admission)] %.", "Впускная заслонка: [round(G.admission)] %.")))

/obj/structure/turbine_part/button/step/adm/down10
	amount = -10

/obj/structure/turbine_part/button/step/adm/down1
	amount = -1

/obj/structure/turbine_part/button/step/adm/up1
	amount = 1
	icon_state = "btn_green"

/obj/structure/turbine_part/button/step/adm/up10
	amount = 10
	icon_state = "btn_green"

/// Охлаждение конденсатора вручную: вверх сильнее, вниз слабее. Работает, только когда автоматика конденсатора выключена.
/obj/structure/turbine_part/button/step/cool
	label = "COOLING"
	desc = "Moves the condenser cooling by a fixed step. Up cools harder, down cools less. It only works while the condenser automation is off."
	ru_desc = "Сдвигает охлаждение конденсатора на фиксированный шаг. Вверх охлаждает сильнее, вниз слабее. Работает, только когда автоматика конденсатора выключена."

/obj/structure/turbine_part/button/step/cool/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = find_condenser()
	if(!C)
		to_chat(user, SPAN_WARNING(nsr_tr("No condenser is connected to this turbine.", "К этой турбине не подключён конденсатор.")))
		return
	if(C.act_cool_move(user, amount))
		to_chat(user, SPAN_NOTICE(nsr_tr("Condenser cooling: [round(C.cooling)] %.", "Охлаждение конденсатора: [round(C.cooling)] %.")))

/obj/structure/turbine_part/button/step/cool/down10
	amount = -10

/obj/structure/turbine_part/button/step/cool/down1
	amount = -1

/obj/structure/turbine_part/button/step/cool/up1
	amount = 1
	icon_state = "btn_green"

/obj/structure/turbine_part/button/step/cool/up10
	amount = 10
	icon_state = "btn_green"

/// Уставка регулятора оборотов: вверх выше, вниз ниже.
/obj/structure/turbine_part/button/step/gov
	label = "GOVERNOR SETPOINT"
	desc = "Moves the governor speed setpoint by a fixed step. Up raises it, down lowers it."
	ru_desc = "Сдвигает уставку регулятора оборотов на фиксированный шаг. Вверх повышает, вниз понижает."

/obj/structure/turbine_part/button/step/gov/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	G.act_gov_set(user, amount)
	to_chat(user, SPAN_NOTICE(nsr_tr("Governor setpoint: [round(G.governor_set)] rpm.", "Уставка регулятора: [round(G.governor_set)] об/мин.")))

/obj/structure/turbine_part/button/step/gov/down
	amount = -NST_GOV_SET_STEP

/obj/structure/turbine_part/button/step/gov/up
	amount = NST_GOV_SET_STEP
	icon_state = "btn_green"

/// Уставка автоматики конденсатора (ревизия 85, ответ автора 18.12: вынести на угол стола): давление пара перед конденсатором, которое держит автоматика. Шаги 0,1 и 0,5 бар.
/obj/structure/turbine_part/button/step/condset
	label = "CONDENSER SETPOINT"
	desc = "Moves the setpoint of the condenser automation (the steam pressure it holds before the condenser) by a fixed step. Up raises it, down lowers it. It matters while the automation is on."
	ru_desc = "Сдвигает уставку автоматики конденсатора (давление пара перед конденсатором, которое она держит) на фиксированный шаг. Вверх повышает, вниз понижает. Действует, пока автоматика включена."

/obj/structure/turbine_part/button/step/condset/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = find_condenser()
	if(!C)
		to_chat(user, SPAN_WARNING(nsr_tr("No condenser is connected to this turbine.", "К этой турбине не подключён конденсатор.")))
		return
	C.act_auto_set_move(user, amount)
	to_chat(user, SPAN_NOTICE(nsr_tr("Condenser setpoint: [C.auto_set] bar.", "Уставка конденсатора: [C.auto_set] бар.")))

/obj/structure/turbine_part/button/step/condset/down5
	amount = -0.5

/obj/structure/turbine_part/button/step/condset/down1
	amount = -0.1

/obj/structure/turbine_part/button/step/condset/up1
	amount = 0.1
	icon_state = "btn_green"

/obj/structure/turbine_part/button/step/condset/up5
	amount = 0.5
	icon_state = "btn_green"

/// Ручной обход пара (ревизия 88, доп. 2, просьба автора 19.12: «ручной нужен, но не отменяя автоматического»): открывает и закрывает обход на фиксированный шаг.
/// Блок 2 на 2 на втором углу стола. Открытый обход пускает пар мимо турбины прямо в конденсатор.
/obj/structure/turbine_part/button/step/bypass
	label = "STEAM BYPASS"
	desc = "Opens or closes the manual steam bypass by a fixed step. An open bypass passes steam around the turbine straight into the condenser. Up opens it, down closes it. The automatic relief valve keeps working on its own either way."
	ru_desc = "Открывает или закрывает ручной обход пара на фиксированный шаг. Открытый обход пропускает пар мимо турбины прямо в конденсатор. Вверх открывает, вниз закрывает. Автоматический предохранительный клапан работает сам в любом случае."

/obj/structure/turbine_part/button/step/bypass/press(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/atmospherics/binary/submarine_bypass_valve/V = find_bypass()
	if(!V)
		to_chat(user, SPAN_WARNING(nsr_tr("No bypass valve is connected to this turbine.", "К этой турбине не подключён клапан обхода.")))
		return
	V.act_bypass_move(user, amount)
	to_chat(user, SPAN_NOTICE(nsr_tr("Steam bypass: [V.manual_pos] % open.", "Ручной обход пара: открыт на [V.manual_pos] %.")))

/obj/structure/turbine_part/button/step/bypass/down25
	amount = -NST_BYPASS_STEP_BIG

/obj/structure/turbine_part/button/step/bypass/down5
	amount = -NST_BYPASS_STEP_SMALL

/obj/structure/turbine_part/button/step/bypass/up5
	amount = NST_BYPASS_STEP_SMALL
	icon_state = "btn_green"

/obj/structure/turbine_part/button/step/bypass/up25
	amount = NST_BYPASS_STEP_BIG
	icon_state = "btn_green"

// ----------------------------------------------------------------------------
// ТУМБЛЕРЫ
// ----------------------------------------------------------------------------

/// Тумблер на столе: стоит вверху, когда включено, внизу, когда выключено. Клик переключает, положение берётся из состояния турбины.
/obj/structure/turbine_part/toggle
	name = "switch"
	desc = "A hardwired toggle switch."
	icon_state = "sw_down"
	shows_state = TRUE
	var/cooldown = 10
	var/next_flip = 0
	/// Спрайты положений: вверху (включено) и внизу (выключено).
	var/icon_on = "sw_up"
	var/icon_off = "sw_down"

/// Включено ли то, чем управляет тумблер. Подтипы переопределяют.
/obj/structure/turbine_part/toggle/proc/is_on(obj/machinery/power/submarine_turbine_generator/G)
	return FALSE

/// Само переключение. Подтипы переопределяют. Язык игрока уже выбран.
/obj/structure/turbine_part/toggle/proc/flip(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	return

/obj/structure/turbine_part/toggle/refresh()
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	var/new_state = (G && is_on(G)) ? icon_on : icon_off
	if(icon_state != new_state)
		icon_state = new_state

/obj/structure/turbine_part/toggle/attack_hand(mob/user)
	toggle(user)
	return TRUE

/obj/structure/turbine_part/toggle/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	toggle(user)
	return TRUE

/obj/structure/turbine_part/toggle/proc/toggle(mob/user)
	if(world.time < next_flip)
		return
	next_flip = world.time + cooldown
	nsr_lang_for(user)
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	playsound(src, pick('sound/machines/switch1.ogg', 'sound/machines/switch2.ogg', 'sound/machines/switch3.ogg', 'sound/machines/switch4.ogg'), 50, TRUE)
	if(!desk_powered())
		to_chat(user, SPAN_WARNING(nsr_tr("The switch does nothing: the desk has no power.", "Тумблер ничего не делает: на столе нет питания.")))
		return
	if(!G)
		to_chat(user, SPAN_WARNING(nsr_tr("The switch does nothing: there is no link to a turbine.", "Тумблер ничего не делает: нет связи с турбиной.")))
		return
	flip(user, G)
	refresh()

/obj/structure/turbine_part/toggle/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("It is [icon_state == icon_on ? "up (on)" : "down (off)"].", "Он [icon_state == icon_on ? "вверху (включено)" : "внизу (выключено)"]."))

/// Автомат генератора: вверху замкнут.
/obj/structure/turbine_part/toggle/breaker
	name = "GENERATOR BREAKER switch"
	desc = "A toggle switch. Up means the generator breaker is closed. Closing it needs the shaft near the grid speed, the same as in the console window."
	ru_desc = "Тумблер. Вверху автомат генератора замкнут. Замкнуть можно, когда вал близок к частоте сети, как и в окне пульта."

/obj/structure/turbine_part/toggle/breaker/is_on(obj/machinery/power/submarine_turbine_generator/G)
	return G.breaker_closed

/obj/structure/turbine_part/toggle/breaker/flip(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	G.act_breaker_toggle(user)

/// Регулятор оборотов: вверху включён.
/obj/structure/turbine_part/toggle/governor
	name = "GOVERNOR switch"
	desc = "A toggle switch. Up means the speed governor is on and holds the shaft at its setpoint."
	ru_desc = "Тумблер. Вверху регулятор оборотов включён и держит вал на заданных оборотах."

/obj/structure/turbine_part/toggle/governor/is_on(obj/machinery/power/submarine_turbine_generator/G)
	return G.governor_on

/obj/structure/turbine_part/toggle/governor/flip(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	G.act_governor_toggle(user)

/// Ключ ОБХОД ЗАЩИТЫ (ревизия 37): вверху защита отключена. Условия те же, что у кнопки на экранном пульте: сервер не запрещает обход,
/// у человека инженерный допуск (или кардридер панели взломан, оборван провод, был импульс) и подтверждение. Выключить обход может кто угодно.
/obj/structure/turbine_part/toggle/bypass
	name = "PROTECTION BYPASS key switch"
	desc = "A key switch with a red flag. Up means the automatic protection of the turbine is bypassed. Turning it on needs engineering access."
	ru_desc = "Ключ с красным флажком. Вверху автоматическая защита турбины отключена. Чтобы включить обход, нужен инженерный допуск."
	icon_state = "swd_down"
	icon_on = "swd_up"
	icon_off = "swd_down"
	needs_power = FALSE // ключ защиты на жёстком проводе: работает и без питания стола

/obj/structure/turbine_part/toggle/bypass/is_on(obj/machinery/power/submarine_turbine_generator/G)
	return G.protection_bypass

/obj/structure/turbine_part/toggle/bypass/flip(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	if(G.protection_bypass)
		G.set_protection_bypass(FALSE, user)
		return
	if(!nst_bypass_allowed())
		to_chat(user, SPAN_WARNING(nsr_tr("The server settings forbid bypassing the turbine protection.", "Настройки сервера запрещают обход защиты турбины.")))
		return
	var/obj/structure/turbine_part/panel/P = find_panel()
	if(!P || !P.can_bypass(user))
		to_chat(user, SPAN_WARNING(nsr_tr("The key will not turn: engineering access is required to bypass the turbine protection.", "Ключ не поворачивается: для обхода защиты турбины нужен инженерный допуск.")))
		return
	var/bypass_label = nsr_tr("Bypass", "Отключить")
	var/bypass_answer = alert(user, nsr_tr("Bypass the turbine protection? The stop valve will no longer close by itself on overspeed or high condenser pressure, and the turbine can be damaged.", "Отключить защиту турбины? Стопорный клапан перестанет закрываться сам при разгоне и высоком давлении у конденсатора, турбину можно повредить."), nsr_tr("Turbine protection", "Защита турбины"), bypass_label, nsr_tr("Cancel", "Отмена"))
	if(bypass_answer == bypass_label && user.Adjacent(src))
		G.set_protection_bypass(TRUE, user)

// ----------------------------------------------------------------------------
// СЕРВИСНАЯ ПАНЕЛЬ (ревизия 37)
// ----------------------------------------------------------------------------

/// Сервисная панель на ножке стола. Отвёртка открывает и закрывает, при открытой панели кусачки, мультитул и сигнализатор работают
/// с проводами (/datum/wires/submarine_turbine_desk). ЕМАГ закорачивает кардридер ключа обхода. Состояние проводов лежит здесь,
/// а лампы, дисплей и кнопка останова спрашивают его через find_panel().
/obj/structure/turbine_part/panel
	name = "service panel"
	desc = "A screwed-on service panel in the desk. The wires of the desk run behind it."
	ru_desc = "Привинченная сервисная панель в столе. За ней проходят провода стола."
	icon_state = "panel_closed"
	needs_power = FALSE // сервисная панель механическая
	var/panel_open = FALSE
	var/datum/wires/submarine_turbine_desk/wires
	/// Какой допуск нужен, чтобы включить обход защиты ключом. Как на экранном пульте: пока стоковый инженерный.
	var/list/bypass_access = list(access_engine)
	/// TRUE после ЕМАГа: кардридер больше не проверяет допуск.
	var/access_hacked = FALSE
	/// TRUE, пока оборван провод кардридера.
	var/access_wire_cut = FALSE
	/// До какого момента (world.time) кардридер принимает любую карту после импульса.
	var/access_open_until = 0
	/// TRUE, пока оборвана цепь аварийного останова: красная кнопка щёлкает впустую.
	var/stop_cut = FALSE
	/// TRUE, пока оборван провод индикации: лампы и дисплей тёмные.
	var/lamp_cut = FALSE
	/// До какого момента (world.time) горят все лампы: проверка ламп после импульса.
	var/lamp_test_until = 0

/obj/structure/turbine_part/panel/Initialize()
	. = ..()
	GLOB.turbine_desk_panels += src
	wires = new /datum/wires/submarine_turbine_desk(src)

/obj/structure/turbine_part/panel/Destroy()
	GLOB.turbine_desk_panels -= src
	QDEL_NULL(wires)
	return ..()

/obj/structure/turbine_part/panel/on_update_icon()
	icon_state = panel_open ? "panel_open" : "panel_closed"

/obj/structure/turbine_part/panel/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("The panel is [panel_open ? "open" : "screwed shut"].", "Панель [panel_open ? "открыта" : "закручена"]."))

/// Пускает ли кардридер этого человека включать обход: нужен допуск из bypass_access, пока кардридер не взломан (ЕМАГ, оборванный провод, импульс).
/obj/structure/turbine_part/panel/proc/can_bypass(mob/user)
	if(access_hacked || access_wire_cut || world.time < access_open_until)
		return TRUE
	return user && has_access(bypass_access, user.GetAccess())

/obj/structure/turbine_part/panel/emag_act(remaining_charges, mob/user, emag_source)
	if(access_hacked)
		return -1
	access_hacked = TRUE
	var/datum/effect/spark_spread/spark = new /datum/effect/spark_spread
	spark.set_up(3, 1, src)
	spark.start()
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "You short out the ID reader of \the [src].", "Вы закорачиваете считыватель ID у [src].")))
	log_and_message_admins("emagged the ID reader of turbine desk '[turbine_id]'.", user)
	return 1

/obj/structure/turbine_part/panel/use_tool(obj/item/tool, mob/living/user, list/click_params)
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

/// Автоматика конденсатора: вверху включена (давление за турбиной держится само), внизу охлаждение задают кнопками (ревизия 41).
/obj/structure/turbine_part/toggle/cond_auto
	name = "CONDENSER AUTOMATION switch"
	desc = "A toggle switch. Up means the condenser automation is on and holds the condenser pressure by itself. Switch it off to set the cooling by hand."
	ru_desc = "Тумблер. Вверху автоматика конденсатора включена и сама держит давление у конденсатора. Выключите её, чтобы задавать охлаждение вручную."

/obj/structure/turbine_part/toggle/cond_auto/is_on(obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = find_condenser()
	return C && C.auto

/obj/structure/turbine_part/toggle/cond_auto/flip(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = find_condenser()
	if(!C)
		to_chat(user, SPAN_WARNING(nsr_tr("No condenser is connected to this turbine.", "К этой турбине не подключён конденсатор.")))
		return
	C.toggle_auto()
	to_chat(user, SPAN_NOTICE(nsr_tr("Condenser automation [C.auto ? "on" : "off"].", "Автоматика конденсатора [C.auto ? "включена" : "выключена"].")))

/// Насос охлаждения конденсатора (ревизия 78, просьба автора): вверху насос включён и идёт на полную скорость, внизу остановлен. Тонкая настройка скорости
/// и состояние контура в окне пульта; на самом насосе то же делает клик рукой.
/obj/structure/turbine_part/toggle/cooler
	name = "COOLING PUMP switch"
	desc = "A toggle switch. Up starts the condenser cooling pump at full speed, down stops it. Without the pump the condenser takes no steam."
	ru_desc = "Тумблер. Вверху насос охлаждения конденсатора включён на полную скорость, внизу остановлен. Без насоса конденсатор не принимает пар."

/obj/structure/turbine_part/toggle/cooler/is_on(obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/submarine_cooling_pump/CP = find_cooler()
	return CP && CP.speed > 0

/obj/structure/turbine_part/toggle/cooler/flip(mob/user, obj/machinery/power/submarine_turbine_generator/G)
	var/obj/machinery/submarine_cooling_pump/CP = find_cooler()
	if(!CP)
		to_chat(user, SPAN_WARNING(nsr_tr("No cooling pump is connected to this turbine.", "К этой турбине не подключён насос охлаждения.")))
		return
	if(CP.act_toggle(user))
		to_chat(user, SPAN_NOTICE(nsr_tr("Cooling pump: [CP.speed > 0 ? "start" : "stop"] commanded.", "Насос охлаждения: команда «[CP.speed > 0 ? "пуск" : "стоп"]».")))

// ----------------------------------------------------------------------------
// ЛАМПЫ
// ----------------------------------------------------------------------------

/// Индикаторная лампа. Подтипы задают, когда она горит (is_lit) и каким цветом (lit_color).
/// Оборванный провод индикации гасит все лампы, импульс на него зажигает все на 5 секунд (проверка ламп).
/obj/structure/turbine_part/lamp
	name = "indicator lamp"
	desc = "An indicator lamp."
	icon_state = "lamp_off"
	shows_state = TRUE
	/// Цвет, когда горит: "red", "green", "amber" или "red_blink".
	var/lit_color = "red"

/// Должна ли лампа гореть при таком состоянии турбины. Подтипы переопределяют.
/obj/structure/turbine_part/lamp/proc/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	return FALSE

/obj/structure/turbine_part/lamp/refresh()
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	var/obj/structure/turbine_part/panel/P = find_panel()
	var/new_state = "lamp_off"
	if(!desk_powered() || (P && P.lamp_cut))
		new_state = "lamp_off"
	else if(P && world.time < P.lamp_test_until)
		new_state = "lamp_[lit_color]"
	else if(G && is_lit(G))
		new_state = "lamp_[lit_color]"
	if(icon_state != new_state)
		icon_state = new_state

/obj/structure/turbine_part/lamp/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	to_chat(user, nsr_tr("It is [icon_state == "lamp_off" ? "dark" : "lit"].", "Она [icon_state == "lamp_off" ? "не горит" : "горит"]."))

/// Красная: стопорный клапан закрыт.
/obj/structure/turbine_part/lamp/stop
	name = "STOP VALVE SHUT lamp"
	desc = "A red lamp. Lit while the turbine stop valve is shut."
	ru_desc = "Красная лампа. Горит, пока стопорный клапан турбины закрыт."
	lit_color = "red"

/obj/structure/turbine_part/lamp/stop/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	return G.stop_tripped

/// Зелёная: автомат генератора замкнут.
/obj/structure/turbine_part/lamp/breaker
	name = "BREAKER CLOSED lamp"
	desc = "A green lamp. Lit while the generator breaker is closed."
	ru_desc = "Зелёная лампа. Горит, пока автомат генератора замкнут."
	lit_color = "green"

/obj/structure/turbine_part/lamp/breaker/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	return G.breaker_closed

/// Красная мигающая: есть неподтверждённая тревога.
/obj/structure/turbine_part/lamp/alarm
	name = "UNACKNOWLEDGED ALARM lamp"
	desc = "A red lamp. Blinks while there are unacknowledged alarms on the annunciator. Click it to acknowledge them."
	ru_desc = "Красная лампа. Мигает, пока на табло есть неподтверждённые тревоги. Нажмите на неё, чтобы подтвердить их."
	lit_color = "red_blink"

/// Нажатие на лампу тревоги подтверждает тревоги, как жёлтая кнопка (ревизия 42).
/obj/structure/turbine_part/lamp/alarm/attack_hand(mob/user)
	acknowledge(user)
	return TRUE

/obj/structure/turbine_part/lamp/alarm/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	acknowledge(user)
	return TRUE

/obj/structure/turbine_part/lamp/alarm/proc/acknowledge(mob/user)
	nsr_lang_for(user)
	if(!desk_powered())
		to_chat(user, SPAN_WARNING(nsr_tr("The lamp does not react: the desk has no power.", "Лампа не реагирует: на столе нет питания.")))
		return
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	if(G)
		G.act_ack(user)

/obj/structure/turbine_part/lamp/alarm/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	return G.annunciator.has_unacked()

/// Лампа тревоги одной плитки табло турбины (ревизия 75, просьба автора: все тревоги на физический пульт). Жёлтая при предупреждении, красная при аварии,
/// мигает, пока тревогу не подтвердили. Нажатие подтверждает тревоги. Плитка задаётся tile_id (ключ nst_alarm_labels).
/obj/structure/turbine_part/lamp/alarm/tile
	name = "alarm lamp"
	desc = "An annunciator lamp. Amber means a warning, red means an alarm; it blinks until the alarm is acknowledged. Click it to acknowledge the alarms."
	ru_desc = "Лампа табло. Жёлтая означает предупреждение, красная аварию, мигает, пока тревогу не подтвердили. Нажмите на неё, чтобы подтвердить тревоги."
	lit_color = "red"
	/// Какая плитка табло турбины (ключ nst_alarm_labels).
	var/tile_id = ""
	/// Короткая подпись под лампой (до трёх знаков, латиница), см. nsr_lamp_label.
	var/label_text = ""

/obj/structure/turbine_part/lamp/alarm/tile/Initialize()
	. = ..()
	var/label = nst_alarm_labels[tile_id]
	if(label)
		name = "[label] lamp"
		ru_name = "Лампа: [nst_alarm_labels_ru[tile_id]]"
	if(label_text)
		maptext = nsr_lamp_label(label_text)
		maptext_width = 32
		maptext_height = 8
		maptext_x = 0
		maptext_y = 3

/obj/structure/turbine_part/lamp/alarm/tile/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	return (G.annunciator.levels[tile_id] || 0) > 0

/obj/structure/turbine_part/lamp/alarm/tile/refresh()
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	var/obj/structure/turbine_part/panel/P = find_panel()
	var/new_state = "lamp_off"
	if(!desk_powered() || (P && P.lamp_cut))
		new_state = "lamp_off"
	else if(P && world.time < P.lamp_test_until)
		new_state = "lamp_red"
	else if(G)
		var/lvl = G.annunciator.levels[tile_id] || 0
		if(lvl)
			var/blink = lvl > (G.annunciator.ack[tile_id] || 0)
			new_state = (lvl >= 2) ? (blink ? "lamp_red_blink" : "lamp_red") : (blink ? "lamp_amber_blink" : "lamp_amber")
	if(icon_state != new_state)
		icon_state = new_state

/// Янтарная: вал идёт в такт с сетью, разница оборотов и фаза в допуске, автомат можно замыкать (ревизия 74). При замкнутом автомате не горит.
/obj/structure/turbine_part/lamp/sync
	name = "SYNC OK lamp"
	desc = "An amber lamp. Steady while the generator runs in step with the grid (breaker closed). Blinks while the breaker is open and can be closed right now: the speed difference and the phase are inside the limits."
	ru_desc = "Янтарная лампа. Горит ровно, пока генератор работает в такт с сетью (автомат замкнут). Мигает, когда автомат разомкнут и его можно замыкать прямо сейчас: разница оборотов и фаза в допуске."
	lit_color = "amber"

// Ревизия 112: при замкнутом автомате горит ровно, иначе выглядела сломанной (замечание автора).
/obj/structure/turbine_part/lamp/sync/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	lit_color = G.breaker_closed ? "amber" : "amber_blink"
	return G.breaker_closed || G.sync_ready()

/// Жёлтая: автоматическая защита отключена (обход, перерезанный провод).
/obj/structure/turbine_part/lamp/protection
	name = "PROTECTION OFF lamp"
	desc = "An amber lamp. Lit while the automatic protection of the turbine is off."
	ru_desc = "Жёлтая лампа. Горит, пока автоматическая защита турбины отключена."
	lit_color = "amber"

/obj/structure/turbine_part/lamp/protection/is_lit(obj/machinery/power/submarine_turbine_generator/G)
	return !G.protection_active()

// ----------------------------------------------------------------------------
// ДИСПЛЕЙ
// ----------------------------------------------------------------------------

/// Дисплей турбины: обороты и мощность на самом экране по очереди, красный и мигающий при останове или неподтверждённой тревоге.
/// По клику (и в осмотре вблизи) выдаёт в чат полное состояние.
/obj/structure/turbine_part/display
	name = "turbine display"
	desc = "A small display. It alternates between the turbine shaft speed (rpm, digits only) and the electric output (kW). Click it to open the full turbine panel window; examine it from close up for a short status."
	ru_desc = "Маленький дисплей. Показывает по очереди обороты вала (об/мин, только цифры) и выдачу (кВт). Нажмите на него, чтобы открыть полное окно пульта турбины; краткое состояние выдаёт осмотр вблизи."
	icon_state = "disp_off"
	shows_state = TRUE
	maptext_width = 40
	maptext_x = -4
	maptext_y = 10
	/// Скрытый пульт на этой плите: его окно открывает клик по дисплею (ревизия 49).
	var/obj/machinery/computer/submarine_turbine_console/desk/panel
	/// Что показывать сейчас: обороты или мощность. Меняется на каждом такте, в одну строку на экран больше не влезает.
	var/show_power = FALSE
	/// Что сейчас показано, чтобы не перерисовывать без нужды.
	var/shown_text = ""

/obj/structure/turbine_part/display/refresh()
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	var/obj/structure/turbine_part/panel/P = find_panel()
	var/new_state = "disp_off"
	var/new_text = ""
	if(G && (!desk_powered() || (P && P.lamp_cut)))
		G = null // нет питания или оборван провод индикации: экран тёмный
	else if(G && P && world.time < P.lamp_test_until)
		new_state = "disp_ok" // проверка ламп: все сегменты горят
		new_text = "8888"
		G = null
	if(G)
		var/alarm = G.stop_tripped || G.annunciator.has_unacked()
		new_state = alarm ? "disp_alarm" : "disp_ok"
		show_power = !show_power
		new_text = G.stop_tripped ? "TRIP" : (show_power ? "[round(G.last_output / 1000, 0.1)]kW" : "[round(G.rpm)]")
	if(icon_state != new_state)
		icon_state = new_state
	if(new_text != shown_text)
		shown_text = new_text
		maptext = length(new_text) ? "<span style='font-family: Arial; font-size: 5px; color: [new_text == "TRIP" ? "#ff8080" : "#7cfc9a"]; text-align: center;'>[new_text]</span>" : ""

/// Полное состояние текстом, на языке игрока.
/obj/structure/turbine_part/display/proc/status_lines(mob/user)
	nsr_lang_for(user)
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	var/obj/structure/turbine_part/panel/P = find_panel()
	if(!desk_powered())
		return nsr_tr("The display is dark: the desk has no power.", "Экран тёмный: на столе нет питания.")
	if(P && P.lamp_cut)
		return nsr_tr("The display is dark: the indication wire is cut.", "Экран тёмный: провод индикации оборван.")
	if(!G)
		return nsr_tr("The display is blank: no link to a turbine.", "Экран пуст: нет связи с турбиной.")
	var/list/L = list()
	L += nsr_tr("Shaft speed: [round(G.rpm)] rpm.", "Обороты вала: [round(G.rpm)] об/мин.")
	L += nsr_tr("Electric output: [round(G.last_output / 1000, 0.1)] kW, demand [round(G.last_demand / 1000, 0.1)] kW.", "Выдача: [round(G.last_output / 1000, 0.1)] кВт, потребление [round(G.last_demand / 1000, 0.1)] кВт.")
	L += nsr_tr("Admission valve: [round(G.admission)] %. Governor [G.governor_on ? "on" : "off"].", "Впускной клапан: [round(G.admission)] %. Регулятор [G.governor_on ? "включён" : "выключен"].")
	L += nsr_tr("Generator breaker: [G.breaker_closed ? "closed" : "open"].", "Автомат генератора: [G.breaker_closed ? "замкнут" : "разомкнут"].")
	L += nsr_tr("Vibration: [round(G.vibration, 0.1)] mm/s.", "Вибрация: [round(G.vibration, 0.1)] мм/с.")
	if(G.crit_factor() > 0)
		L += SPAN_WARNING(nsr_tr("The shaft is in the critical speed band ([NST_RPM_CRIT_LO]-[NST_RPM_CRIT_HI] rpm): pass through it quickly, do not hold.", "Вал в критической полосе оборотов ([NST_RPM_CRIT_LO]-[NST_RPM_CRIT_HI] об/мин): проходите её быстро, не задерживайтесь."))
	if(G.stop_tripped)
		L += SPAN_DANGER(nsr_tr("STOP VALVE SHUT: [G.stop_reason].", "СТОПОРНЫЙ КЛАПАН ЗАКРЫТ: [G.stop_reason]."))
	if(G.annunciator.has_unacked())
		L += SPAN_WARNING(nsr_tr("There are unacknowledged alarms.", "Есть неподтверждённые тревоги."))
	if(!G.protection_active())
		L += SPAN_WARNING(nsr_tr("The automatic protection is OFF.", "Автоматическая защита ОТКЛЮЧЕНА."))
	return jointext(L, "\n")

/// Окно пульта, которое принадлежит дисплею стола (ревизия 49). Прозрачный и не плотный, клики проходят к деталям стола.
/// Допуск для обхода защиты спрашивает у сервисной панели стола, чтобы ЕМАГ и провода стола действовали и на окно.
/obj/machinery/computer/submarine_turbine_console/desk
	name = "turbine panel"
	alpha = 0
	mouse_opacity = 0
	density = FALSE
	anchored = TRUE
	var/obj/structure/turbine_part/display/owner

/obj/machinery/computer/submarine_turbine_console/desk/can_bypass(mob/user)
	var/obj/structure/turbine_part/panel/P = owner ? owner.find_panel() : null
	if(P)
		return P.can_bypass(user)
	return ..()

/obj/structure/turbine_part/display/Initialize()
	. = ..()
	panel = new(get_turf(src))
	panel.turbine_id = turbine_id
	panel.owner = src

/obj/structure/turbine_part/display/Destroy()
	if(panel)
		panel.owner = null
	QDEL_NULL(panel)
	return ..()

/// Открыть полное окно пульта. Нет турбины, нет скрытого пульта или оборван провод индикации: вместо окна короткий текст.
/obj/structure/turbine_part/display/proc/open_panel(mob/user)
	var/obj/structure/turbine_part/panel/P = find_panel()
	if(!find_unit() || !panel || QDELETED(panel) || !desk_powered() || (P && P.lamp_cut))
		to_chat(user, status_lines(user))
		return
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	panel.interface_interact(user)

/obj/structure/turbine_part/display/attack_hand(mob/user)
	open_panel(user)
	return TRUE

/obj/structure/turbine_part/display/use_tool(obj/item/tool, mob/living/user, list/click_params)
	SHOULD_CALL_PARENT(FALSE)
	open_panel(user)
	return TRUE

/obj/structure/turbine_part/display/examine(mob/user, distance)
	. = ..()
	if(distance <= 3)
		to_chat(user, status_lines(user))

// ----------------------------------------------------------------------------
// ПОДСКАЗКИ: русские названия и состояние (ревизия 55)
// ----------------------------------------------------------------------------

/obj/structure/turbine_part/button/ack
	ru_name = "Подтвердить тревоги"

/obj/structure/turbine_part/button/reset
	ru_name = "Сброс стопорного клапана"

/obj/structure/turbine_part/button/stop
	ru_name = "Аварийный останов"

/obj/structure/turbine_part/button/step/adm
	label_ru = "Заслонка пара"

/obj/structure/turbine_part/button/step/adm/tip_state(mob/user)
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	return G ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(G.admission)] %") : ""

/obj/structure/turbine_part/button/step/cool
	label_ru = "Охлаждение"

/obj/structure/turbine_part/button/step/cool/tip_state(mob/user)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = find_condenser()
	return C ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(C.cooling)] %") : ""

/obj/structure/turbine_part/button/step/gov
	label_ru = "Уставка регулятора"
	label_unit = " об/мин"

/obj/structure/turbine_part/button/step/gov/tip_state(mob/user)
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	return G ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[round(G.governor_set)] [nsr_tr("rpm", "об/мин")]") : ""

/obj/structure/turbine_part/button/step/condset
	label_ru = "Уставка конденсатора"
	label_unit = " бар"

/obj/structure/turbine_part/button/step/bypass
	label_ru = "Обход пара"
	label_unit = " %"

/obj/structure/turbine_part/button/step/bypass/tip_state(mob/user)
	var/obj/machinery/atmospherics/binary/submarine_bypass_valve/V = find_bypass()
	return V ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[V.manual_pos] [nsr_tr("% open", "% открыт")]") : ""

/obj/structure/turbine_part/button/step/condset/tip_state(mob/user)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = find_condenser()
	return C ? nsr_tip_value(nsr_tr("Now", "Сейчас"), "[C.auto_set] [nsr_tr("bar", "бар")]") : ""

/obj/structure/turbine_part/toggle/tip_state(mob/user)
	var/on = (icon_state == icon_on)
	return nsr_tip_value(nsr_tr("State", "Положение"), on ? nsr_tr("up (on)", "вверху (включено)") : nsr_tr("down (off)", "внизу (выключено)"), on ? "#7ee787" : "#ff8080")

/obj/structure/turbine_part/toggle/breaker
	ru_name = "Выключатель генератора"

/obj/structure/turbine_part/toggle/governor
	ru_name = "Регулятор оборотов"

/obj/structure/turbine_part/toggle/bypass
	ru_name = "Ключ обхода защиты"

/obj/structure/turbine_part/toggle/cond_auto
	ru_name = "Автоматика конденсатора"

/obj/structure/turbine_part/toggle/cooler
	ru_name = "Насос охлаждения конденсатора"

/obj/structure/turbine_part/lamp/tip_state(mob/user)
	var/lit = (icon_state != "lamp_off")
	return nsr_tip_value(nsr_tr("Lamp", "Лампа"), lit ? nsr_tr("lit", "горит") : nsr_tr("dark", "не горит"), lit ? "#ffd479" : "#9aa4ad")

/obj/structure/turbine_part/lamp/stop
	ru_name = "Лампа: стопорный клапан закрыт"

/obj/structure/turbine_part/lamp/breaker
	ru_name = "Лампа: выключатель замкнут"

/obj/structure/turbine_part/lamp/alarm
	ru_name = "Лампа: непринятая тревога"

/obj/structure/turbine_part/lamp/sync
	ru_name = "Лампа: синхронизм с сетью"

/obj/structure/turbine_part/lamp/protection
	ru_name = "Лампа: защита отключена"

/obj/structure/turbine_part/display
	ru_name = "Дисплей турбины (клик открывает пульт)"

/obj/structure/turbine_part/display/tip_state(mob/user)
	var/obj/machinery/power/submarine_turbine_generator/G = find_unit()
	if(!G)
		return ""
	return "[nsr_tip_value(nsr_tr("Speed", "Обороты"), "[round(G.rpm)] [nsr_tr("rpm", "об/мин")]")]<br>[nsr_tip_value(nsr_tr("Output", "Мощность"), "[round(G.last_output / 1000, 0.1)] [nsr_tr("kW", "кВт")]")]"

/obj/structure/turbine_part/panel
	ru_name = "Сервисная панель"

