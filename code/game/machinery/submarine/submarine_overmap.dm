// ============================================================================
// ОКЕАН НА ОВЕРМАПЕ (этап B, ревизия 104): карта, лодка, винт и пульт штурвала.
// За основу взят стоковый овермап Бэя (code/modules/overmap): клетки, движение, вид карты с пульта.
// Своё: у лодки нет тяги и инерции космоса. Винт крутится от вала турбины и берёт с него мощность,
// скорость зависит от машинного телеграфа и оборотов, руль поворачивает постепенно.
// Сонар и шум лодки: submarine_sonar.dm. Числа: предложение ассистента (_submarine_defines.dm).
// ============================================================================

GLOBAL_VAR(ns13_sub)

// ---------------------------------------------------------------- клетки карты
/turf/unsimulated/map/ns13_sea
	icon = 'icons/obj/submarine_overmap.dmi'
	icon_state = "sea1"

/turf/unsimulated/map/ns13_sea/New()
	..()
	icon_state = "sea[rand(1, 4)]"

/turf/unsimulated/map/edge/ns13
	icon = 'icons/obj/submarine_overmap.dmi'
	icon_state = "edge"

// ---------------------------------------------------------------- отметки на карте
/obj/overmap/ns13_mark
	name = "chart mark"
	icon = 'icons/obj/submarine_overmap.dmi'
	color = "#aacc99"
	var/name_ru = "отметка"
	/// Насколько источник слышен пассивному сонару (0 молчит, слышно только эхо пинга) и что именно слышно.
	var/loudness = 0
	var/sound_en
	var/sound_ru

/obj/overmap/ns13_mark/platform
	name = "Platform Alpha"
	name_ru = "Платформа «Альфа»"
	desc = "The Surface Platform, chained to a bare rock."
	icon_state = "platform"
	color = "#c8e1ff"
	loudness = 0.8
	sound_en = "machinery and chains"
	sound_ru = "механизмы и цепи"

/obj/overmap/ns13_mark/atoll
	name = "rocky atoll"
	name_ru = "скалистый атолл"
	desc = "A few rocks left above the water."
	icon_state = "atoll"

// Этих на карте нет, пока их не нащупает активный пинг.
/obj/overmap/ns13_mark/outpost
	name = "ruined outpost"
	name_ru = "разрушенный аванпост"
	desc = "An early NanoTrasen seabed base, half collapsed."
	icon_state = "outpost"
	color = "#d8b98a"
	loudness = 0.5
	sound_en = "creaking metal, a faint hum"
	sound_ru = "скрип металла, слабый гул"

/obj/overmap/ns13_mark/smoker
	name = "black smoker"
	name_ru = "чёрный курильщик"
	desc = "A hot vent on the seabed."
	icon_state = "smoker"
	color = "#e08860"
	loudness = 1
	sound_en = "a roar of boiling water"
	sound_ru = "рёв кипящей воды"

/obj/overmap/ns13_mark/MouseEntered(location, control, params)
	openToolTip(user = usr, tip_src = src, params = params, title = (nsr_lang_code(usr) == "en") ? name : name_ru)
	..()

/obj/overmap/ns13_mark/MouseDown()
	closeToolTip(usr)
	..()

/obj/overmap/ns13_mark/MouseExited()
	closeToolTip(usr)
	..()

// ---------------------------------------------------------------- лодка
/obj/overmap/visitable/ship/ns13
	name = "NS-13"
	desc = "Submarine NS-13."
	icon = 'icons/obj/submarine_overmap.dmi'
	icon_state = "sub"
	color = "#ffd24a"
	requires_contact = FALSE
	scannable = FALSE
	sector_flags = OVERMAP_SECTOR_KNOWN | OVERMAP_SECTOR_BASE
	start_x = 8
	start_y = 8
	min_speed = 0.00001
	/// Заданный курс и тот, каким лодка идёт сейчас: градусы, 0 север, по часовой.
	var/course = 90
	var/heading = 90
	/// Машинный телеграф: -1 задний ход, 0 стоп, 1 малый, 2 средний, 3 полный.
	var/telegraph = 0
	/// Скорость как доля полной (задний ход со знаком минус).
	var/way = 0
	var/last_step = 0
	var/obj/machinery/power/submarine_turbine_generator/turbine
	var/list/marks = list()
	/// Всё, что есть в океане (datum/ns13_contact), нанесённое на карту и нет.
	var/list/contacts = list()
	/// Последний всплеск шума (пинг, взрыв) и когда он был.
	var/noise_spike = 0
	var/noise_spike_at = 0
	/// Клетки, сквозь которые не проплыть: "x:y" = отметка на карте, пока не найдена null.
	var/list/rocks = list()
	var/last_crash = 0
	/// Как сейчас выглядит вода за бортом (nsr_set_sea).
	var/sea_state = "sea"

/obj/overmap/visitable/ship/ns13/Initialize()
	. = ..()
	GLOB.ns13_sub = src
	dir = angle2dir(heading)
	// Карта первой версии: Платформа и атоллы нанесены сразу, аванпосты и курильщиков надо найти сонаром.
	add_contact(/obj/overmap/ns13_mark/platform, 7, 8, TRUE)
	add_contact(/obj/overmap/ns13_mark/atoll, 18, 22, TRUE)
	add_contact(/obj/overmap/ns13_mark/atoll, 24, 11, TRUE)
	add_contact(/obj/overmap/ns13_mark/atoll, 11, 25, TRUE)
	add_contact(/obj/overmap/ns13_mark/smoker, 12, 5)
	add_contact(/obj/overmap/ns13_mark/smoker, 26, 18)
	add_contact(/obj/overmap/ns13_mark/outpost, 14, 13)
	add_contact(/obj/overmap/ns13_mark/outpost, 22, 27)
	make_rocks()
	// Атоллы тоже камень, и они уже нанесены на карту.
	for(var/datum/ns13_contact/C as anything in contacts)
		if(C.mark_type == /obj/overmap/ns13_mark/atoll)
			rocks["[C.x]:[C.y]"] = C.mark

/obj/overmap/visitable/ship/ns13/Destroy()
	if(GLOB.ns13_sub == src)
		GLOB.ns13_sub = null
	turbine = null
	return ..()

/obj/overmap/visitable/ship/ns13/proc/find_turbine()
	if(turbine && !QDELETED(turbine))
		return turbine
	for(var/obj/machinery/power/submarine_turbine_generator/G as anything in MACHINES_OF(/obj/machinery/power/submarine_turbine_generator))
		if(G.z in map_z)
			turbine = G
			return G

/// Что телеграф требует от винта, долей полного.
/obj/overmap/visitable/ship/ns13/proc/gear()
	switch(telegraph)
		if(-1)
			return -0.3
		if(1)
			return 0.33
		if(2)
			return 0.66
		if(3)
			return 1
	return 0

/// Насколько раскручен вал относительно рабочих оборотов (0..1).
/obj/overmap/visitable/ship/ns13/proc/shaft_ratio()
	var/obj/machinery/power/submarine_turbine_generator/G = find_turbine()
	return G ? clamp(G.rpm / NST_RPM_RATED, 0, 1) : 0

/obj/overmap/visitable/ship/ns13/proc/set_course(degrees)
	course = degrees
	while(course < 0)
		course += 360
	while(course >= 360)
		course -= 360

/obj/overmap/visitable/ship/ns13/get_heading()
	return angle2dir(heading)

/// Вода бежит мимо корпуса по ходу лодки.
/obj/overmap/visitable/ship/ns13/proc/update_sea()
	var/wanted = "sea"
	if(way > 0.5)
		wanted = "fast"
	else if(way > 0.05)
		wanted = "flow"
	else if(way < -0.05)
		wanted = "back"
	if(wanted != sea_state)
		sea_state = wanted
		nsr_set_sea(wanted, map_z)

/obj/overmap/visitable/ship/ns13/Process()
	var/dt = last_step ? min((world.time - last_step) / (1 SECOND), 5) : 0
	last_step = world.time
	nsr_hull()	// обшивка следит за собой с начала раунда (ревизия 113)
	var/target = gear() * shaft_ratio()
	// Или мотор, или турбина (ревизия 113): с включённым мотором ход даёт только он.
	if(nsr_motor_engaged())
		var/obj/machinery/power/ns13_aux_motor/motor = nsr_motor()
		target = motor.drive
	var/step = dt / NSR_SHIP_ACCEL_TIME
	way += clamp(target - way, -step, step)
	update_sea()
	var/diff = course - heading
	if(diff > 180)
		diff -= 360
	else if(diff < -180)
		diff += 360
	// Без хода руль почти не слушается.
	var/turn = NSR_SHIP_TURN * dt * clamp(abs(way) + 0.15, 0, 1)
	heading += clamp(diff, -turn, turn)
	if(heading < 0)
		heading += 360
	else if(heading >= 360)
		heading -= 360
	var/per_tick = way * 2 / (NSR_SHIP_CELL_TIME SECONDS)	// клетка карты это две единицы position
	speed[1] = round(sin(heading) * per_tick, GLOB.overmap_move_resolution)
	speed[2] = round(cos(heading) * per_tick, GLOB.overmap_move_resolution)
	if(dir != angle2dir(heading))
		dir = angle2dir(heading)
		update_icon()
	return ..()

/// Сколько мощности винт берёт с вала турбины на этих оборотах (вызывает турбина).
/proc/nsr_screw_load(rpm_now)
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	if(!S || !S.telegraph)
		return 0
	// Мотор включён: муфта турбины разомкнута (ревизия 113).
	if(nsr_motor_engaged())
		return 0
	return NSR_SCREW_POWER * abs(S.gear()) ** 3 * (min(rpm_now, NST_RPM_TRIP_HI) / NST_RPM_RATED) ** 3

// ---------------------------------------------------------------- пульт штурвала
/// Своя плата: без неё игра не кладёт внутрь ни экран, ни блок питания, и пульт не включается.
/obj/item/stock_parts/circuitboard/ns13_helm
	name = "circuit board (submarine helm console)"
	build_path = /obj/machinery/computer/ship/ns13_helm

/obj/machinery/computer/ship/ns13_helm
	name = "helm console"
	desc = "Course, engine telegraph and the chart of the ocean."
	icon_keyboard = "generic_key"
	icon_screen = "helm"
	extra_view = 4

/obj/machinery/computer/ship/ns13_helm/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Пульт штурвала: курс, машинный телеграф и карта океана. Винт крутится от вала турбины.")

/obj/machinery/computer/ship/ns13_helm/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/ship/ns13_helm/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	if(!linked)
		sync_linked()
	var/list/data = build_ui_data(user)
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_machine_panel.tmpl", nsr_tr("Helm", "Штурвал"), 460, 560)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/computer/ship/ns13_helm/proc/build_ui_data(mob/user)
	var/list/data = list()
	data["langLabel"] = nsr_tr("Русский", "English")
	data["title"] = nsr_tr("Helm", "Штурвал")
	data["note"] = nsr_tr("The screw turns off the turbine shaft: the faster the telegraph, the more power it takes from the generator. Without steam, the auxiliary electric motor gives a slow way from the batteries; while it is on, the turbine is disconnected.", \
		"Винт крутится от вала турбины: чем больше ход на телеграфе, тем больше мощности он отбирает у генератора. Без пара малый ход даёт аварийный электромотор от батарей; пока он включён, турбина отключена.")
	data["hasProgress"] = FALSE
	var/list/rows = list()
	var/obj/overmap/visitable/ship/ns13/S = linked
	if(!istype(S))
		rows += list(nsr_row(nsr_tr("Chart:", "Карта:"), nsr_tr("NO SIGNAL", "НЕТ СИГНАЛА"), "bad"))
		data["rows"] = rows
		data["buttons"] = list()
		return data
	rows += list(nsr_row(nsr_tr("Chart square:", "Квадрат карты:"), "[S.x]-[S.y]"))
	rows += list(nsr_row(nsr_tr("Course ordered / heading:", "Курс заданный / нынешний:"), "[round(S.course)]° / [round(S.heading) % 360]°"))
	var/knots = round(abs(S.way) * NSR_SHIP_KNOTS, 0.1)
	rows += list(nsr_row(nsr_tr("Speed:", "Ход:"), (S.way < -0.001) ? nsr_tr("[knots] kn astern", "[knots] уз. назад") : nsr_tr("[knots] kn", "[knots] уз."), knots ? "good" : ""))
	var/obj/machinery/power/submarine_turbine_generator/G = S.find_turbine()
	var/shaft = G ? round(G.rpm) : 0
	rows += list(nsr_row(nsr_tr("Turbine shaft:", "Вал турбины:"), nsr_tr("[shaft] rpm (full way needs [NST_RPM_RATED])", "[shaft] об/мин (для полного хода нужно [NST_RPM_RATED])"), (shaft < NST_RPM_RATED * 0.3) ? "bad" : ""))
	rows += list(nsr_row(nsr_tr("Screw drive:", "Привод винта:"), nsr_motor_engaged() ? nsr_tr("ELECTRIC MOTOR, turbine disconnected", "ЭЛЕКТРОМОТОР, турбина отключена") : nsr_tr("turbine", "турбина")))
	rows += list(nsr_row(nsr_tr("Screw takes:", "Винт берёт:"), nsr_tr("[round(nsr_screw_load(shaft) / 1000, 0.1)] kW", "[round(nsr_screw_load(shaft) / 1000, 0.1)] кВт")))
	var/obj/machinery/power/ns13_aux_motor/motor = nsr_motor()
	if(motor)
		rows += list(nsr_row(nsr_tr("Electric motor:", "Электромотор:"), motor.state_text(), motor.drive ? "good" : ""))
	rows += list(S.noise_row())
	if(S.last_crash && world.time - S.last_crash < 1 MINUTE)
		rows += list(nsr_row(nsr_tr("Collision:", "Удар:"), nsr_tr("rock, [round((world.time - S.last_crash) / (1 SECOND))] s ago; back away or turn", \
			"скала, [round((world.time - S.last_crash) / (1 SECOND))] с назад: отойди задним или отверни"), "bad"))
	for(var/obj/overmap/ns13_mark/platform/P in S.marks)
		var/dx = P.x - S.x
		var/dy = P.y - S.y
		var/away = round(sqrt(dx * dx + dy * dy), 0.1)
		var/bearing = (dx || dy) ? (round(Atan2(dx, -dy)) + 450) % 360 : 0
		rows += list(nsr_row(nsr_tr("Platform Alpha:", "Платформа «Альфа»:"), away ? nsr_tr("bearing [bearing]°, [away] squares", "пеленг [bearing]°, клеток: [away]") : nsr_tr("right here", "прямо здесь")))
	data["rows"] = rows
	var/list/buttons = list()
	for(var/turn in list(-45, -10, 10, 45))
		buttons += list(nsr_button(nsr_tr("Course [turn > 0 ? "+" : ""][turn]°", "Курс [turn > 0 ? "+" : ""][turn]°"), "course", "[turn]"))
	var/list/orders = list("3" = nsr_tr("Full ahead", "Полный вперёд"), "2" = nsr_tr("Half ahead", "Средний вперёд"), "1" = nsr_tr("Slow ahead", "Малый вперёд"), "0" = nsr_tr("Stop", "Стоп"), "-1" = nsr_tr("Slow astern", "Малый назад"))
	for(var/order in orders)
		buttons += list(nsr_button(orders[order], "telegraph", order, FALSE, S.telegraph == text2num(order)))
	if(motor)
		buttons += list(nsr_button(motor.enabled ? nsr_tr("Electric motor: stop", "Электромотор: выключить") : nsr_tr("Electric motor: start", "Электромотор: включить"), "motor", "", FALSE, motor.enabled))
	buttons += list(nsr_button(viewing_overmap(user) ? nsr_tr("Close the chart", "Убрать карту") : nsr_tr("Look at the chart", "Смотреть карту"), "chart", "", FALSE, viewing_overmap(user)))
	data["buttons"] = buttons
	return data

/obj/machinery/computer/ship/ns13_helm/OnTopic(mob/user, list/href_list)
	. = ..()
	if(. != TOPIC_NOACTION)
		return
	var/action = href_list["action"]
	nsr_lang_for(user)
	if(action == "lang")
		nsr_lang_toggle(user)
		SSnano.close_user_uis(user, src, "main")
		ui_interact(user)
		return TOPIC_HANDLED
	var/obj/overmap/visitable/ship/ns13/S = linked
	if(!istype(S))
		return TOPIC_NOACTION
	switch(action)
		if("course")
			S.set_course(S.course + clamp(text2num(href_list["arg"]), -45, 45))
			return TOPIC_REFRESH
		if("telegraph")
			S.telegraph = clamp(round(text2num(href_list["arg"])), -1, 3)
			return TOPIC_REFRESH
		if("motor")
			var/obj/machinery/power/ns13_aux_motor/motor = nsr_motor()
			motor?.toggle(user)
			return TOPIC_REFRESH
		if("chart")
			if(viewing_overmap(user))
				unlook(user)
			else
				look(user)
			return TOPIC_REFRESH
