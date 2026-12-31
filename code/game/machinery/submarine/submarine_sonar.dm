// ============================================================================
// СОНАР И ШУМ ЛОДКИ (этап B, ревизия 107).
// Шум: вибрация турбины постоянно, взрывы на лодке и активный пинг короткими всплесками.
// Пассивный сонар только слушает: не шумит, даёт примерный пеленг и дальность, молчащее не слышит,
// а чем шумнее сама лодка, тем хуже слышно. Активный раз в NSR_SONAR_PING_DELAY секунд пингует:
// точные пеленг и дальность, находки наносятся на карту, но лодку слышно всему океану.
// Пинг виден на карте: из лодки расходятся круги, отметка загорается, когда волна до неё дошла.
// Круг собран из дуг: дуга, упёршаяся в скалу, отражается назад (submarine_rocks.dm).
// Два режима и три источника шума: решения автора 05.12, круги: 31.12. Числа: предложение ассистента.
// ============================================================================

/datum/ns13_contact
	var/mark_type
	var/x = 0
	var/y = 0
	/// Отметка на карте; null, пока контакт не найден.
	var/obj/overmap/ns13_mark/mark

/// Пеленг в градусах: 0 север, по часовой.
/proc/nsr_bearing(dx, dy)
	return (dx || dy) ? (round(Atan2(dx, -dy)) + 450) % 360 : 0

// ---------------------------------------------------------------- контакты и шум лодки
/obj/overmap/visitable/ship/ns13/proc/add_contact(mark_type, x, y, charted = FALSE)
	var/datum/ns13_contact/C = new
	C.mark_type = mark_type
	C.x = x
	C.y = y
	contacts += C
	if(charted)
		chart_contact(C)

/obj/overmap/visitable/ship/ns13/proc/chart_contact(datum/ns13_contact/C)
	if(C.mark)
		return
	var/turf/T = locate(C.x, C.y, GLOB.using_map.overmap_z)
	if(!T)
		return
	var/path = C.mark_type
	C.mark = new path(T)
	marks += C.mark

/obj/overmap/visitable/ship/ns13/proc/contact_distance(datum/ns13_contact/C)
	return sqrt((C.x - x) ** 2 + (C.y - y) ** 2)

/obj/overmap/visitable/ship/ns13/proc/turbine_noise()
	var/obj/machinery/power/submarine_turbine_generator/G = find_turbine()
	return G ? G.vibration * NSR_NOISE_PER_VIB : 0

/obj/overmap/visitable/ship/ns13/proc/spike_noise()
	return max(0, noise_spike - NSR_NOISE_DECAY * (world.time - noise_spike_at) / (1 SECOND))

/// Шум лодки сейчас, 0..100. Это то, что услышит левиафан.
/obj/overmap/visitable/ship/ns13/proc/noise()
	return clamp(turbine_noise() + spike_noise(), 0, 100)

/// Всплески не складываются: остаётся самый громкий.
/obj/overmap/visitable/ship/ns13/proc/add_noise(amount)
	noise_spike = min(100, max(spike_noise(), amount))
	noise_spike_at = world.time

/obj/overmap/visitable/ship/ns13/proc/noise_row()
	var/level = round(noise())
	var/word = nsr_tr("quiet", "тихо")
	var/cls = "good"
	if(level >= NSR_NOISE_LOUD)
		word = nsr_tr("LOUD", "ГРОМКО")
		cls = "bad"
	else if(level >= NSR_NOISE_AUDIBLE)
		word = nsr_tr("audible", "слышно")
		cls = "average"
	var/turbine_part = round(turbine_noise())
	var/spike_part = round(spike_noise())
	return nsr_row(nsr_tr("Boat noise:", "Шум лодки:"), nsr_tr("[level] of 100, [word] (turbine [turbine_part], ping or blast [spike_part])", \
		"[level] из 100, [word] (турбина [turbine_part], пинг или взрыв [spike_part])"), cls)

/// Вызывает explosion(): взрыв на этаже лодки даёт всплеск шума.
/proc/nsr_noise_explosion(turf/epicenter, range)
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	if(S && epicenter && range > 0 && (epicenter.z in S.map_z))
		S.add_noise(range * NSR_NOISE_PER_RANGE)

// ---------------------------------------------------------------- волна на карте
/// Кусок круга: едет от лодки по своему пеленгу и растёт вместе с радиусом.
/obj/effect/ns13_sonar_ring
	name = "sonar wave"
	icon = 'icons/obj/submarine_sonar_wave.dmi'
	icon_state = "arc"
	color = "#7dffb0"
	mouse_opacity = 0
	layer = ABOVE_LIGHTING_LAYER
	plane = EFFECTS_ABOVE_LIGHTING_PLANE
	var/bearing = 0
	/// Сколько клеток идёт от лодки и отразится ли там от скалы.
	var/reach = 0
	var/bounces = FALSE

/// Где дуга на расстоянии away клеток: шире по радиусу, отодвинута и повёрнута на пеленг.
/obj/effect/ns13_sonar_ring/proc/at_range(away)
	var/matrix/M = matrix()
	M.Scale(away / 10, 1)	// дуга нарисована для радиуса 10 клеток
	M.Translate(0, away * world.icon_size)
	M.Turn(bearing)
	return M

/// Расходится из центра после паузы delay и убирает себя.
/obj/effect/ns13_sonar_ring/proc/spread(delay)
	var/per_square = NSR_SONAR_WAVE_TIME SECONDS / NSR_SONAR_ACTIVE_RANGE
	transform = at_range(0.3)
	alpha = 0
	animate(src, alpha = 0, time = delay)
	animate(alpha = 230, time = 0)
	animate(transform = at_range(reach), alpha = 230 - 190 * reach / NSR_SONAR_ACTIVE_RANGE, time = reach * per_square)
	var/life = delay + reach * per_square
	if(bounces)
		var/back = max(reach - NSR_SONAR_BOUNCE, 0.3)
		animate(color = "#ffe27a", alpha = 255, time = 0)	// эхо: жёлтым и ярко
		animate(transform = at_range(back), alpha = 30, time = (reach - back) * per_square)
		life += (reach - back) * per_square
	QDEL_IN(src, life)

/obj/overmap/visitable/ship/ns13/proc/sonar_wave()
	var/turf/T = get_turf(src)
	if(!T)
		return
	for(var/step_number in 0 to NSR_SONAR_SEGMENTS - 1)
		var/bearing = step_number * 360 / NSR_SONAR_SEGMENTS
		var/reach = wave_reach(bearing, NSR_SONAR_ACTIVE_RANGE)
		for(var/i in 1 to NSR_SONAR_RINGS)
			var/obj/effect/ns13_sonar_ring/R = new(T)
			// Середину спрайта 64x64 ставим на значок лодки, где бы он ни был внутри клетки.
			R.pixel_x = pixel_x - 16
			R.pixel_y = pixel_y - 16
			R.bearing = bearing
			R.reach = reach
			R.bounces = reach < NSR_SONAR_ACTIVE_RANGE
			R.spread((i - 1) * 5)

/// Отметка загорается, когда круг до неё дошёл.
/obj/overmap/visitable/ship/ns13/proc/flash_echo(obj/overmap/ns13_mark/mark, away, fresh)
	mark.alpha = fresh ? 0 : 80
	animate(mark, alpha = mark.alpha, time = away / NSR_SONAR_ACTIVE_RANGE * NSR_SONAR_WAVE_TIME SECONDS)
	animate(alpha = 255, time = 3)

// ---------------------------------------------------------------- пульт сонара
/obj/item/stock_parts/circuitboard/ns13_sonar
	name = "circuit board (sonar console)"
	build_path = /obj/machinery/computer/ship/ns13_sonar

/obj/machinery/computer/ship/ns13_sonar
	name = "sonar console"
	desc = "Passive hydrophones and an active pinger."
	icon_keyboard = "generic_key"
	icon_screen = "crew"
	extra_view = 4
	/// TRUE: активный режим, пульт пингует сам.
	var/active = FALSE
	var/next_ping = 0
	var/last_ping = 0
	/// Эхо последнего пинга: list(контакт, пеленг, клеток).
	var/list/echoes = list()
	/// Ближайшая скала по последнему пингу: list(пеленг, клеток) или null.
	var/list/nearest_rock

/obj/machinery/computer/ship/ns13_sonar/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Пульт сонара: пассивный режим слушает молча, активный пингует и выдаёт лодку.")

/obj/machinery/computer/ship/ns13_sonar/Process()
	if(!active)
		return
	if(inoperable())
		active = FALSE
		return
	if(world.time >= next_ping)
		send_ping()

/obj/machinery/computer/ship/ns13_sonar/proc/send_ping()
	if(!linked)
		sync_linked()
	var/obj/overmap/visitable/ship/ns13/S = linked
	if(!istype(S))
		return
	next_ping = world.time + NSR_SONAR_PING_DELAY SECONDS
	last_ping = world.time
	S.add_noise(NSR_NOISE_PING)
	playsound(src, NS_SND_SONAR_PING, 40, FALSE, 6)
	echoes = list()
	S.sonar_wave()
	nearest_rock = null
	for(var/key in S.rocks)
		var/list/cell = splittext(key, ":")
		var/tx = text2num(cell[1])
		var/ty = text2num(cell[2])
		var/away = sqrt((tx - S.x) ** 2 + (ty - S.y) ** 2)
		if(away > NSR_SONAR_ACTIVE_RANGE || !S.echo_reaches(tx, ty))
			continue
		var/fresh = S.chart_rock(tx, ty)
		if(S.rocks[key])
			S.flash_echo(S.rocks[key], away, fresh)
		if(!nearest_rock || away < nearest_rock[2])
			nearest_rock = list(nsr_bearing(tx - S.x, ty - S.y), round(away, 0.1))
	for(var/datum/ns13_contact/C as anything in S.contacts)
		var/away = S.contact_distance(C)
		if(away > NSR_SONAR_ACTIVE_RANGE || !S.echo_reaches(C.x, C.y))
			continue
		var/fresh = !C.mark
		S.chart_contact(C)
		if(C.mark)
			S.flash_echo(C.mark, away, fresh)
		echoes += list(list(C, nsr_bearing(C.x - S.x, C.y - S.y), round(away, 0.1)))

/// Строки активного режима: что вернулось от последнего пинга.
/obj/machinery/computer/ship/ns13_sonar/proc/active_rows()
	var/list/rows = list()
	if(nearest_rock)
		rows += list(nsr_row(nsr_tr("Nearest rock:", "Ближняя скала:"), nsr_tr("bearing [nearest_rock[1]]°, [nearest_rock[2]] squares", "пеленг [nearest_rock[1]]°, клеток: [nearest_rock[2]]"), "average"))
	for(var/list/echo in echoes)
		var/datum/ns13_contact/C = echo[1]
		if(!C.mark)
			continue
		var/what = nsr_tr(C.mark.name, C.mark.name_ru)
		rows += list(nsr_row(what, nsr_tr("bearing [echo[2]]°, [echo[3]] squares", "пеленг [echo[2]]°, клеток: [echo[3]]"), "good"))
	return rows

/// Строки пассивного режима: кто шумит. Пеленг с шагом 15°, дальность на слух, имя только у уже нанесённых на карту.
/obj/machinery/computer/ship/ns13_sonar/proc/passive_rows(obj/overmap/visitable/ship/ns13/S)
	var/list/rows = list()
	var/hearing = 1 - S.noise() / 150
	var/number = 0
	for(var/datum/ns13_contact/C as anything in S.contacts)
		var/obj/overmap/ns13_mark/T = C.mark_type
		var/away = S.contact_distance(C)
		if(away > NSR_SONAR_PASSIVE_RANGE * initial(T.loudness) * hearing)
			continue
		number++
		var/bearing = round(nsr_bearing(C.x - S.x, C.y - S.y), 15) % 360
		var/how_far = (away <= 3) ? nsr_tr("close", "близко") : ((away <= 7) ? nsr_tr("medium range", "средне") : nsr_tr("far", "далеко"))
		var/what = C.mark ? nsr_tr(C.mark.name, C.mark.name_ru) : nsr_tr("Unknown source [number]", "Неизвестный источник [number]")
		var/heard = nsr_tr(initial(T.sound_en), initial(T.sound_ru))
		rows += list(nsr_row(what, nsr_tr("about [bearing]°, [how_far]: [heard]", "около [bearing]°, [how_far]: [heard]"), C.mark ? "" : "average"))
	return rows

/obj/machinery/computer/ship/ns13_sonar/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/ship/ns13_sonar/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	if(!linked)
		sync_linked()
	var/list/data = build_ui_data(user)
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_machine_panel.tmpl", nsr_tr("Sonar", "Сонар"), 460, 560)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/computer/ship/ns13_sonar/proc/build_ui_data(mob/user)
	var/list/data = list()
	data["langLabel"] = nsr_tr("Русский", "English")
	data["title"] = nsr_tr("Sonar", "Сонар")
	data["note"] = active ? nsr_tr("Active: a ping every [NSR_SONAR_PING_DELAY] seconds finds everything within [NSR_SONAR_ACTIVE_RANGE] squares, and the whole ocean hears it.", \
		"Активный: пинг раз в [NSR_SONAR_PING_DELAY] с находит всё в радиусе [NSR_SONAR_ACTIVE_RANGE] клеток, и его слышит весь океан.") \
		: nsr_tr("Passive: the hydrophones only listen. Silent things are not heard, and the boat's own noise drowns the rest.", \
		"Пассивный: гидрофоны только слушают. Молчащее не слышно, а собственный шум лодки глушит остальное.")
	data["hasProgress"] = FALSE
	var/list/rows = list()
	var/obj/overmap/visitable/ship/ns13/S = linked
	if(!istype(S))
		rows += list(nsr_row(nsr_tr("Hydrophones:", "Гидрофоны:"), nsr_tr("NO SIGNAL", "НЕТ СИГНАЛА"), "bad"))
		data["rows"] = rows
		data["buttons"] = list()
		return data
	rows += list(S.noise_row())
	var/list/found = active ? active_rows() : passive_rows(S)
	if(active && last_ping)
		rows += list(nsr_row(nsr_tr("Last ping:", "Последний пинг:"), nsr_tr("[round((world.time - last_ping) / (1 SECOND))] s ago", "[round((world.time - last_ping) / (1 SECOND))] с назад")))
	if(!length(found))
		found = list(nsr_row(nsr_tr("Contacts:", "Контакты:"), active ? nsr_tr("no echo", "эха нет") : nsr_tr("nothing heard", "ничего не слышно")))
	data["rows"] = rows + found
	var/list/buttons = list()
	buttons += list(nsr_button(nsr_tr("Passive", "Пассивный"), "mode", "passive", FALSE, !active))
	buttons += list(nsr_button(nsr_tr("Active (ping)", "Активный (пинг)"), "mode", "active", FALSE, active))
	buttons += list(nsr_button(viewing_overmap(user) ? nsr_tr("Close the chart", "Убрать карту") : nsr_tr("Look at the chart", "Смотреть карту"), "chart", "", FALSE, viewing_overmap(user)))
	data["buttons"] = buttons
	return data

/obj/machinery/computer/ship/ns13_sonar/OnTopic(mob/user, list/href_list)
	. = ..()
	if(. != TOPIC_NOACTION)
		return
	var/action = href_list["action"]
	nsr_lang_for(user)
	switch(action)
		if("lang")
			nsr_lang_toggle(user)
			SSnano.close_user_uis(user, src, "main")
			ui_interact(user)
			return TOPIC_HANDLED
		if("mode")
			var/was_active = active
			active = (href_list["arg"] == "active")
			if(active && !was_active && world.time >= next_ping)
				send_ping()
			return TOPIC_REFRESH
		if("chart")
			if(viewing_overmap(user))
				unlook(user)
			else
				look(user)
			return TOPIC_REFRESH
