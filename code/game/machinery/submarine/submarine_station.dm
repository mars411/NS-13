/*
	NS-13: мелочи постов (ревизия 97): консоль питания и настенные шкафчики.
	Стоковая консоль собирает список датчиков сети в New(), когда машины ещё не зарегистрированы, поэтому на карте,
	загруженной с диска, список оставался пустым. Здесь список обновляется после инициализации и при каждом открытии окна.
*/

/obj/machinery/computer/power_monitor/ns13/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/machinery/computer/power_monitor/ns13/LateInitialize(mapload)
	. = ..()
	power_monitor?.refresh_sensors()

/*
	Ревизия 98: свой спрайт и своё окно на двух языках.
	Стоковая консоль меняет icon_state на "power", "power_alert", "power0" и "powerb", а последних трёх в computer.dmi нет:
	при тревоге сети или без питания консоль пропадала. Здесь корпус всегда тот же, меняются только экран и клавиатура.
*/
/obj/machinery/computer/power_monitor/ns13/on_update_icon()
	ClearOverlays()
	icon_state = "computer"
	update_glow()
	if(!is_powered())
		AddOverlays(image(icon, "[icon_keyboard]_off", overlay_layer))
		return
	if(MACHINE_IS_BROKEN(src))
		AddOverlays(image(icon, "computer_broken", overlay_layer))
	else
		var/image/screen = overlay_image(icon, "power_screen")
		if(alerting)
			screen.color = "#ff6a5a"
		AddOverlays(screen)
	AddOverlays(get_keyboard_overlay())

/obj/machinery/computer/power_monitor/ns13/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	if(!power_monitor)
		return
	if(!length(power_monitor.grid_sensors))
		power_monitor.refresh_sensors()
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_power_panel.tmpl", nsr_tr("Power monitoring", "Контроль питания"), 720, 640)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/computer/power_monitor/ns13/Topic(href, href_list)
	if(..())
		return 1
	nsr_lang_for(usr)
	if(href_list["nsp_lang"])
		nsr_lang_toggle(usr)
		SSnano.close_user_uis(usr, src, "main")
		ui_interact(usr)
		return 1
	if(href_list["nsp_refresh"])
		power_monitor?.refresh_sensors()
		return 1

/// Русское название отсека для окна питания: задаётся в областях карты (maps/ns13/ns13_areas.dm).
/area/var/nsr_ru_name

/// Мощность для окна на текущем языке.
/proc/nsr_watts(amount)
	if(amount >= 1000)
		return "[round(amount / 1000, 0.1)] [nsr_tr("kW", "кВт")]"
	return "[round(amount)] [nsr_tr("W", "Вт")]"

/// Канал щитка: положение выключателя словами и цветом.
/proc/nsr_apc_channel(value)
	switch(value)
		if(0)
			return list(nsr_tr("off", "выкл"), "bad")
		if(1)
			return list(nsr_tr("off: low cell", "выкл: мало заряда"), "bad")
		if(2)
			return list(nsr_tr("auto: off", "авто: выкл"), "average")
		if(3)
			return list(nsr_tr("on", "вкл"), "good")
	return list(nsr_tr("auto: on", "авто: вкл"), "good")

/obj/machinery/computer/power_monitor/ns13/proc/build_ui_data()
	var/list/data = list()
	data["tr"] = list(
		"title" = nsr_tr("POWER GRID", "ЭЛЕКТРОСЕТЬ"),
		"lang" = nsr_tr("Русский", "English"),
		"refresh" = nsr_tr("Find sensors", "Найти датчики"),
		"avail" = nsr_tr("AVAILABLE", "ДОСТУПНО"),
		"used" = nsr_tr("TOTAL LOAD", "ОБЩАЯ НАГРУЗКА"),
		"percent" = nsr_tr("GRID LOADED", "СЕТЬ ЗАГРУЖЕНА"),
		"usedApc" = nsr_tr("ROOM BREAKERS", "ЩИТКИ ОТСЕКОВ"),
		"usedOther" = nsr_tr("OTHER LOAD", "ПРОЧАЯ НАГРУЗКА"),
		"room" = nsr_tr("Compartment", "Отсек"),
		"equipment" = nsr_tr("Equipment", "Приборы"),
		"lighting" = nsr_tr("Light", "Свет"),
		"environment" = nsr_tr("Life support", "Жизнеобесп."),
		"cell" = nsr_tr("Cell", "Батарея"),
		"load" = nsr_tr("Load", "Нагрузка"),
		"noApcs" = nsr_tr("No room breakers on this grid.", "В этой сети нет щитков."),
		"noSensors" = nsr_tr("No power sensors found.", "Датчики сети не найдены.")
	)
	var/list/grids = list()
	var/any_alarm = FALSE
	for(var/obj/machinery/power/sensor/S in power_monitor.grid_sensors)
		var/list/grid = list("name" = nsr_ru(S.name_tag))
		S.check_grid_warning()	// подключает датчик к сети, если ещё не подключён
		var/datum/powernet/net = S.powernet
		if(!net)
			grid["error"] = nsr_tr("The sensor is not connected to a cable.", "Датчик не подключён к кабелю.")
			grids += list(grid)
			continue
		if(net.problem)
			any_alarm = TRUE
		var/apc_load = 0
		var/list/apcs = list()
		for(var/obj/machinery/power/apc/breaker in S.find_apcs())
			var/area/room = breaker.area
			var/room_name = replacetext(room.name, "\improper", "")
			if(room.nsr_ru_name)
				room_name = nsr_tr(room_name, room.nsr_ru_name)
			var/list/eq = nsr_apc_channel(breaker.equipment)
			var/list/li = nsr_apc_channel(breaker.lighting)
			var/list/en = nsr_apc_channel(breaker.environ)
			var/cell_text = nsr_tr("none", "нет")
			var/cell_class = "bad"
			var/obj/item/cell/cell = breaker.get_cell()
			if(cell)
				var/charge = round(cell.percent())
				cell_text = "[charge]%"
				if(breaker.charging == 1)
					cell_text += nsr_tr(" charging", " заряжается")
				cell_class = charge > 50 ? "good" : (charge > 20 ? "average" : "bad")
			apcs += list(list(
				"name" = room_name,
				"eq" = eq[1], "eqClass" = eq[2],
				"li" = li[1], "liClass" = li[2],
				"en" = en[1], "enClass" = en[2],
				"cell" = cell_text, "cellClass" = cell_class,
				"load" = nsr_watts(breaker.lastused_total)
			))
			apc_load += breaker.lastused_total
		var/percent = net.avail > 0 ? round(net.viewload / net.avail * 100) : null
		grid["apcs"] = apcs
		grid["avail"] = nsr_watts(max(net.avail, 0))
		grid["used"] = nsr_watts(max(net.viewload, 0))
		grid["usedApc"] = nsr_watts(apc_load)
		grid["usedOther"] = nsr_watts(max(net.viewload - apc_load, 0))
		grid["percentText"] = isnull(percent) ? nsr_tr("no source", "нет источника") : "[percent]%"
		grid["percentClass"] = (isnull(percent) || percent > 90) ? "bad" : (percent > 75 ? "average" : "good")
		grids += list(grid)
	data["grids"] = grids
	data["stateText"] = any_alarm ? nsr_tr("GRID FAULT", "СБОЙ СЕТИ") : nsr_tr("NORMAL", "НОРМА")
	data["stateClass"] = any_alarm ? "bad" : "good"
	return data

/// Шкафчики вешаются на стену; вещи с той же клетки карты при загрузке оказываются внутри.
/obj/structure/closet/walllocker/ns13_lights
	name = "flashlight locker"
	desc = "A wall locker with flashlights for a blackout."

/obj/structure/closet/walllocker/ns13_lights/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Настенный шкафчик с фонарями на случай обесточивания.")

/obj/structure/closet/medical_wall/ns13
	name = "first aid locker"

/obj/structure/closet/medical_wall/ns13/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Настенный шкафчик с аптечками.")

/*
	Надписи на самой карте (трафареты и вывеска) на двух языках (ревизия 98). В спрайте лежит русское состояние
	и английское с приставкой "en_". Игроку с английским языком поверх объекта кладётся картинка только для его клиента.
*/
GLOBAL_LIST_EMPTY(nsr_world_text)

/proc/nsr_world_text_add(atom/A)
	var/image/I = image(A.icon, A, "en_[A.icon_state]")
	I.override = TRUE
	I.mouse_opacity = A.mouse_opacity
	GLOB.nsr_world_text[A] = I
	for(var/mob/M in GLOB.player_list)
		nsr_world_text_apply(M)

/proc/nsr_world_text_remove(atom/A)
	var/image/I = GLOB.nsr_world_text[A]
	if(!I)
		return
	for(var/mob/M in GLOB.player_list)
		M.client?.images -= I
	GLOB.nsr_world_text -= A

/// Показать игроку надписи на его языке. Зовётся при входе в моба и при смене языка.
/proc/nsr_world_text_apply(mob/M)
	if(!M?.client)
		return
	var/english = nsr_lang_code(M) == "en"
	for(var/A in GLOB.nsr_world_text)
		if(english)
			M.client.images |= GLOB.nsr_world_text[A]
		else
			M.client.images -= GLOB.nsr_world_text[A]

/// Английское название двери на карте, русское печатается при осмотре.
/obj/machinery/door/var/nsr_ru_note

/obj/machinery/door/examine(mob/user)
	. = ..()
	if(nsr_ru_note)
		nsr_examine_ru(user, "[capitalize(nsr_ru_note)].")

/// Трафарет на полу перед дверью или под шкафчиком (ревизия 97). Клики проходят насквозь. Сдвиг по ширине задаётся на карте (pixel_w).
/obj/structure/ns13_label
	name = "floor stencil"
	icon = 'icons/obj/submarine_labels.dmi'
	anchored = TRUE
	density = FALSE
	mouse_opacity = 0
	layer = BELOW_OBJ_LAYER
	pixel_w = -16

/obj/structure/ns13_label/Initialize(mapload)
	. = ..()
	nsr_world_text_add(src)

/obj/structure/ns13_label/Destroy()
	nsr_world_text_remove(src)
	return ..()

/obj/structure/ns13_label/ex_act(severity)
	return
