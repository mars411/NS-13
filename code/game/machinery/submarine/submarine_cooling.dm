/*
	NS-13: забортный контур охлаждения конденсатора (ревизия 78).
	Подробности и проверка: README.md в этой же папке, GDD §5.2 (радиатор в воду).

	КАК ЭТО РАБОТАЕТ
	- Конденсатор (submarine_reactor.dm) сам по себе пар не остужает: ему нужна холодная вода в рубашке. Это замкнутый контур с теплоносителем:
	  насос охлаждения (/obj/machinery/submarine_cooling_pump) гонит холодную воду по трубе в рубашку конденсатора, там она нагревается,
	  горячая труба выводит её через стену наружу, где в море стоит батарея радиаторов (/obj/structure/submarine_cooling_part/radiator),
	  вода отдаёт тепло морю и по холодной трубе возвращается к насосу. Нет подачи, нет и конденсации: пар копится в трубах, давление перед
	  конденсатором растёт.
	- Конденсатор принимает пар не быстрее NSR_CONDENSER_CAPACITY * (мощность охлаждения / 100) * (подача). Мощность охлаждения (cooling) это
	  как задвижка на рубашке, её задаёт пульт и автоматика. Подача = скорость насоса * исправность контура * nsr_sea_efficiency().
	- Исправность контура: любая труба с трещиной режет подачу вдвое, порванная труба останавливает её совсем (насос пишет LINE BURST); радиаторы
	  считаются долей исправных (трещина = половина радиатора, разрыв = ноль). Всё чинится сваркой; пока насос крутится, варить нельзя.
	  Радиаторы стоят снаружи, чинить их надо в скафандре.
	- Насос электрический (NSR_COOLING_POWER при полной скорости), раскручивается и тормозит не мгновенно, без питания выбегает.
	  Скорость задаёт пульт турбины (шагами по 10 и по 1). По умолчанию насос стоит: его надо запустить при пуске турбины.
	- Метка turbine_id у насоса, труб, радиаторов, конденсатора и турбины одна. Если на карте для этой метки не было ни одного насоса, конденсатор
	  работает как раньше (подача 1): так не ломаются тестовые карты. Если насос был, но его разрушили, подача падает до нуля, пока насос
	  не соберут заново. Если труб и радиаторов на карте для метки нет, исправность контура считается равной 1.
	- Радиаторы краснеют, когда через них идёт тепло конденсатора (чем сильнее нагрузка, тем краснее; дальние от входа холоднее).
	- nsr_sea_efficiency() сейчас всегда 1. Когда появится океан с глубиной и температурой (этап B, GDD §11), он станет зависеть от них:
	  глубже вода холоднее и охлаждение лучше, но и давление забортной воды выше.
	- Включить насос можно тумблером на столе турбины (рядом с тумблером автоматики конденсатора), кликом руки по самому насосу и в окне пульта.
	- Что ещё можно сделать позже: обрастание радиаторов, шум по скорости, выход к радиаторам (по GDD экипаж выходит наружу через шлюз палубы 4),
	  повреждение радиаторов снаружи (левиафан, глубина).
*/

/// Насосы охлаждения конденсаторов на карте.
GLOBAL_LIST_EMPTY(submarine_cooling_pumps)

/// Трубы и радиаторы контура охлаждения на карте.
GLOBAL_LIST_EMPTY(submarine_cooling_parts)

/// Метки турбин, для которых на карте был забортный насос охлаждения (запоминаются навсегда). Нужны, чтобы разрушенный насос не возвращал конденсатору
/// полную подачу «по старинке»: пока метка здесь, отсутствие насоса считается поломкой.
GLOBAL_LIST_EMPTY(submarine_cooling_ids)

/// Насколько хорошо забортная вода охлаждает, 0-1. Пока всегда 1; потом будет зависеть от глубины и температуры воды за бортом (этап B).
/proc/nsr_sea_efficiency()
	return 1

// ----------------------------------------------------------------------------
// НАСОС
// ----------------------------------------------------------------------------

/obj/machinery/submarine_cooling_pump
	name = "condenser cooling pump"
	desc = "A big pump that drives cold coolant through the jacket of the steam condenser and on to the radiators in the sea. Without it the condenser cannot take any steam. It needs electric power."
	// Временный спрайт: стоковый насос, окрашенный в голубой. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#4fa3c7"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF

	/// Метка турбины. Должна совпадать с turbine_id конденсатора и турбины.
	var/turbine_id = "main"
	/// Заданная скорость насоса (уставка), 0-100%.
	var/speed = 0
	/// Фактическая скорость, 0-100%: идёт к уставке с разгоном и торможением, без питания выбегает. Подача воды берётся от неё.
	var/spin = 0
	/// Исправность контура, 0-1: считается раз в такт по трубам и радиаторам (см. update_loop()).
	var/loop_eff = 1
	/// Порванных труб, труб с трещиной, радиаторов всего и исправных радиаторов (для пульта).
	var/burst_parts = 0
	var/crack_parts = 0
	var/rad_total = 0
	var/rad_ok = 0
	/// Нагрев радиаторов для показа (0-1), плавно идёт к нагрузке конденсатора.
	var/heat_vis = 0
	/// Петля звука работы насоса (стоковый sound_player).
	var/datum/sound_token/sound_token

/obj/machinery/submarine_cooling_pump/Initialize()
	. = ..()
	GLOB.submarine_cooling_pumps += src
	GLOB.submarine_cooling_ids |= turbine_id

/obj/machinery/submarine_cooling_pump/Destroy()
	GLOB.submarine_cooling_pumps -= src
	QDEL_NULL(sound_token)
	return ..()

/// Пересчитывает исправность контура по трубам и радиаторам с этой меткой.
/obj/machinery/submarine_cooling_pump/proc/update_loop()
	burst_parts = 0
	crack_parts = 0
	rad_total = 0
	rad_ok = 0
	var/rad_eff = 0
	var/parts = 0
	for(var/obj/structure/submarine_cooling_part/part in GLOB.submarine_cooling_parts)
		if(part.turbine_id != turbine_id)
			continue
		parts++
		if(part.is_radiator)
			rad_total++
			rad_eff += part.eff()
			if(part.leak_stage == 0)
				rad_ok++
		else if(part.leak_stage >= 2)
			burst_parts++
		else if(part.leak_stage == 1)
			crack_parts++
	if(!parts)
		loop_eff = 1
		return
	if(burst_parts)
		loop_eff = 0
		return
	var/eff = crack_parts ? NSR_COOLING_CRACK_EFF : 1
	if(rad_total)
		eff *= rad_eff / rad_total
	loop_eff = eff

/// Какая доля полной подачи забортной воды идёт от этого насоса, 0-1.
/obj/machinery/submarine_cooling_pump/proc/available()
	return clamp(spin / 100, 0, 1) * loop_eff * nsr_sea_efficiency()

/// Состояние для пульта.
/obj/machinery/submarine_cooling_pump/proc/get_state_text()
	if(nsr_is_broken())
		return "BROKEN"
	if(burst_parts)
		return "LINE BURST"
	if(spin <= 0)
		return (speed > 0 && inoperable()) ? "NO POWER" : "STOPPED"
	if(inoperable())
		return "COASTING DOWN"
	if(spin < speed - 0.5)
		return "SPINNING UP"
	if(spin > speed + 0.5)
		return "SPINNING DOWN"
	return "AT SPEED"

/// Сдвиг уставки скорости на amount процентов. Зовёт окно пульта турбины. Возвращает TRUE, если сдвинуто. Язык игрока уже выбран вызывающим.
/obj/machinery/submarine_cooling_pump/proc/act_speed_move(mob/user, amount)
	if(nsr_is_broken())
		if(user)
			to_chat(user, SPAN_WARNING(nsr_tr("The cooling pump is broken and does not respond.", "Насос охлаждения сломан и не отзывается.")))
		return FALSE
	speed = clamp(speed + amount, 0, 100)
	return TRUE

/// Запуск и остановка одной кнопкой: остановленный насос включается на полную скорость, работающий останавливается.
/obj/machinery/submarine_cooling_pump/proc/act_toggle(mob/user)
	if(nsr_is_broken())
		if(user)
			to_chat(user, SPAN_WARNING(nsr_tr("The cooling pump is broken and does not respond.", "Насос охлаждения сломан и не отзывается.")))
		return FALSE
	speed = speed > 0 ? 0 : 100
	return TRUE

/// Гул насоса: петля звука с громкостью по скорости. Выключается, когда насос встал.
/obj/machinery/submarine_cooling_pump/proc/update_sound()
	if(spin < 3)
		if(sound_token)
			QDEL_NULL(sound_token)
		return
	var/volume = 6 + 16 * spin / 100
	if(!sound_token)
		playsound(src, NS_SND_PUMP_START, 30, TRUE)
		sound_token = GLOB.sound_player.PlayLoopingSound(src, "nsr_cooling_\ref[src]", NS_SND_PUMP_LOOP, volume = volume, range = 6, falloff = 3, prefer_mute = TRUE)
	else
		sound_token.SetVolume(volume)

/// Нагрузка конденсатора этой метки, 0-1 (доля от предельного приёма пара). Радиаторы краснеют по ней.
/obj/machinery/submarine_cooling_pump/proc/condenser_load()
	for(var/obj/machinery/atmospherics/binary/submarine_condenser/C in GLOB.submarine_condensers)
		if(C.turbine_id == turbine_id)
			return clamp(C.last_flow / NSR_CONDENSER_CAPACITY, 0, 1)
	return 0

/obj/machinery/submarine_cooling_pump/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL и остановил бы обработку.
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	// Ротор идёт к уставке с разгоном и торможением. Без питания уставка считается нулевой: насос выбегает, но ещё какое-то время гонит воду.
	var/powered = !inoperable()
	var/goal = powered ? speed : 0
	if(spin < goal)
		spin = min(goal, spin + NSR_COOLING_SPINUP * dt)
	else if(spin > goal)
		spin = max(goal, spin - NSR_COOLING_SPINDOWN * dt)
	if(spin < 0.5 && goal <= 0)
		spin = 0
	if(powered && spin > 0)
		use_power_oneoff(NSR_COOLING_POWER * spin / 100)
	var/wanted_state = spin > 0 ? "on" : "off"
	if(icon_state != wanted_state)
		icon_state = wanted_state
	update_loop()
	update_sound()
	// Нагрев радиаторов: идёт к нагрузке конденсатора, пока вода течёт, и остывает, когда насос встал или контур порван.
	var/target_heat = 0
	if(!burst_parts && spin > 0)
		target_heat = condenser_load() * clamp(spin / 50, 0, 1)
	heat_vis += clamp(target_heat - heat_vis, -0.15, 0.15)
	for(var/obj/structure/submarine_cooling_part/part in GLOB.submarine_cooling_parts)
		if(part.is_radiator && part.turbine_id == turbine_id)
			part.set_heat(heat_vis)

/// Рука: включить или остановить насос на месте (то же делает тумблер на столе турбины). Включённый насос идёт на полную скорость.
/obj/machinery/submarine_cooling_pump/physical_attack_hand(mob/user)
	nsr_lang_for(user)
	if(act_toggle(user))
		nsr_visible(SPAN_NOTICE("\The [user] [speed > 0 ? "starts" : "stops"] \the [src]."), SPAN_NOTICE("[user] [speed > 0 ? "запускает" : "останавливает"] [src]."))
		playsound(src, NS_SND_WRENCH, 40, TRUE)
	return TRUE

/obj/machinery/submarine_cooling_pump/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Насос закреплён на палубе: отвернуть его гаечным ключом нельзя.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] привинчен к палубе.")))
		return TRUE
	return ..()

/obj/machinery/submarine_cooling_pump/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Большой насос, который гонит холодную воду контура через рубашку конденсатора и дальше к радиаторам в море. Без него конденсатор не принимает пар. Нужно электропитание.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("Its gauge shows [round(spin)]% of full speed: [lowertext(get_state_text())].", "Манометр показывает [round(spin)]% полной скорости: [nsr_ru(get_state_text())]."))

// ----------------------------------------------------------------------------
// ТРУБЫ И РАДИАТОРЫ КОНТУРА
// ----------------------------------------------------------------------------

/// Деталь контура охлаждения. Сама ничего не считает: насос раз в такт смотрит на все детали своей метки (update_loop()). Целая деталь ничего не делает,
/// с трещиной режет подачу (труба вдвое, радиатор наполовину), порванная останавливает подачу (труба) или не работает совсем (радиатор). Течь трубы внутри
/// корпуса мочит пол, пока насос крутится. Чинится сваркой, но только на остановленном насосе. Спрайты временные: стоковые трубы, окрашенные цветом.
/obj/structure/submarine_cooling_part
	name = "cooling line"
	desc = "A steel pipe of the condenser's cooling circuit. The coolant in it carries the condenser's heat out to the radiators in the sea."
	icon = 'icons/atmos/pipes.dmi'
	icon_state = "intact"
	color = "#4fa3c7"
	density = FALSE
	anchored = TRUE
	health_max = NSR_PIPE_HEALTH
	/// Метка турбины, к которой относится деталь.
	var/turbine_id = "main"
	/// 0 цела, 1 трещина, 2 разрыв.
	var/leak_stage = 0
	/// Радиатор ли это (стоит снаружи, в море).
	var/is_radiator = FALSE
	/// Цвет целой детали (без нагрева и повреждений).
	var/base_color
	/// Нагрев радиатора для показа, 0-1.
	var/heat = 0
	/// Накопленная утечка воды, ед.
	var/leak_acc = 0
	/// Положение радиатора в батарее: 0 у входа горячей воды, 1 у выхода. Дальние секции холоднее.
	var/rank = 0
	var/next_hiss = 0

/// Горячая труба: из рубашки конденсатора к радиаторам.
/obj/structure/submarine_cooling_part/hot
	name = "hot cooling line"
	desc = "A steel pipe that carries the hot coolant from the condenser out to the radiators in the sea."
	color = "#d9703a"

/// Радиатор в море: секция теплообменной трубы. Тепло от воды контура уходит в забортную воду.
/obj/structure/submarine_cooling_part/radiator
	name = "cooling radiator"
	desc = "A finned heat exchanger bolted to the outside of the hull. Hot coolant from the condenser gives its heat to the sea water here."
	icon = 'icons/atmos/heat.dmi'
	color = "#8a97a6"
	is_radiator = TRUE

/obj/structure/submarine_cooling_part/Initialize()
	. = ..()
	base_color = color
	GLOB.submarine_cooling_parts += src
	GLOB.submarine_cooling_ids |= turbine_id
	update_stage(TRUE)

/obj/structure/submarine_cooling_part/Destroy()
	GLOB.submarine_cooling_parts -= src
	STOP_PROCESSING(SSobj, src)
	return ..()

/// Насос этой метки.
/obj/structure/submarine_cooling_part/proc/get_pump()
	RETURN_TYPE(/obj/machinery/submarine_cooling_pump)
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		if(P.turbine_id == turbine_id)
			return P

/// Какую долю работы ещё делает деталь: 1 цела, NSR_COOLING_CRACK_EFF с трещиной, 0 порвана.
/obj/structure/submarine_cooling_part/proc/eff()
	switch(leak_stage)
		if(1)
			return NSR_COOLING_CRACK_EFF
		if(2)
			return 0
	return 1

/// Стадия по прочности. Меняется стадия: сообщение, звук, начало или конец течи.
/obj/structure/submarine_cooling_part/proc/update_stage(silent = FALSE)
	var/hp = get_current_health()
	var/new_stage = 0
	if(hp <= 0)
		new_stage = 2
	else if(hp < health_max * NSR_PIPE_CRACK_FRAC)
		new_stage = 1
	if(new_stage == leak_stage)
		return
	var/old_stage = leak_stage
	leak_stage = new_stage
	if(new_stage > 0)
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)
	refresh_color()
	if(silent)
		return
	if(new_stage == 2)
		nsr_visible(SPAN_DANGER("\The [src] bursts open! The cooling circuit is broken!"), SPAN_DANGER("[src] разрывается! Контур охлаждения разорван!"))
		playsound(src, NS_SND_RELIEF, 70, TRUE)
	else if(new_stage == 1 && old_stage == 0)
		nsr_visible(SPAN_WARNING("\The [src] cracks."), SPAN_WARNING("[src] трескается."))
		playsound(src, NS_SND_SPARKS, 40, TRUE)
	else if(new_stage == 0)
		nsr_visible(SPAN_NOTICE("\The [src] is sound again."), SPAN_NOTICE("[src] снова цела."))

/// Цвет по нагреву и повреждению.
/obj/structure/submarine_cooling_part/proc/refresh_color()
	var/c = base_color
	if(is_radiator && heat > 0)
		c = BlendRGB(base_color, "#e8643a", heat)
	switch(leak_stage)
		if(1)
			c = BlendRGB(c, "#b3441f", 0.5)
		if(2)
			c = "#4a2a1a"
	color = c

/// Нагрев радиатора для показа (зовёт насос). Перекрашивает только при заметной смене.
/obj/structure/submarine_cooling_part/proc/set_heat(new_heat)
	new_heat = clamp(new_heat * (1 - 0.6 * rank), 0, 1)
	if(round(new_heat * 10) == round(heat * 10))
		return
	heat = new_heat
	refresh_color()

/obj/structure/submarine_cooling_part/post_health_change(health_mod, prior_health, damage_type = null)
	. = ..()
	update_stage()

/// Течёт, пока труба внутри корпуса повреждена и насос крутится. В море (радиаторы и всё, что не на палубе) вода просто уходит в воду.
/obj/structure/submarine_cooling_part/Process(wait)
	if(leak_stage <= 0)
		return PROCESS_KILL
	var/obj/machinery/submarine_cooling_pump/P = get_pump()
	if(!P || P.spin < 10)
		return
	var/turf/simulated/floor/T = get_turf(src)
	if(!istype(T))
		return
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	leak_acc += ((leak_stage >= 2) ? NSR_COOLING_LEAK_BURST : NSR_COOLING_LEAK_CRACK) * dt * P.spin / 100
	if(leak_acc >= NSR_FLUID_MIN_CHUNK)
		leak_acc -= NSR_FLUID_MIN_CHUNK
		// Лужа не растёт без предела: больше двух порций на клетке не льём.
		if(T.get_fluid_depth() < 2 * NSR_FLUID_MIN_CHUNK)
			T.add_fluid(NSR_FLUID_MIN_CHUNK, /datum/reagent/water)
	if(leak_stage >= 2 && world.time >= next_hiss)
		next_hiss = world.time + 6 SECONDS
		playsound(src, NS_SND_RELIEF, 40, TRUE)

/// Сварка: цельная деталь (снова на полную прочность). Только на остановленном насосе.
/obj/structure/submarine_cooling_part/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(!isWelder(tool))
		return ..()
	if(get_current_health() >= health_max)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "\The [src] is sound, there is nothing to weld.", "[src] цела, варить нечего.")))
		return TRUE
	var/obj/machinery/submarine_cooling_pump/P = get_pump()
	if(P && P.spin >= 10)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The coolant is still flowing. Stop the cooling pump and let it spin down before welding.", "Теплоноситель ещё течёт. Остановите насос охлаждения и дайте ему встать, потом варите.")))
		return TRUE
	var/obj/item/weldingtool/welder = tool
	if(!welder.remove_fuel(NSR_PIPE_WELD_FUEL, user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts welding \the [src]."), SPAN_NOTICE("[user] начинает варить [src]."), SPAN_NOTICE("You start welding \the [src]."), SPAN_NOTICE("Вы начинаете варить [src]."))
	playsound(src, NS_SND_WELD, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_PIPE_WELD_TIME, src))
		return TRUE
	P = get_pump()
	if(P && P.spin >= 10)
		return TRUE
	restore_health(health_max, skip_can_restore_check = TRUE)
	update_stage()
	user.nsr_visible(SPAN_NOTICE("\The [user] welds \the [src] whole."), SPAN_NOTICE("[user] заваривает [src]."), SPAN_NOTICE("You weld \the [src] whole."), SPAN_NOTICE("Вы заварили [src], теперь она цела."))
	playsound(src, NS_SND_BUILT, 50, TRUE)
	return TRUE

/obj/structure/submarine_cooling_part/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, is_radiator ? "Ребристый теплообменник, привинченный снаружи к корпусу. Горячая вода из конденсатора отдаёт здесь тепло морю." : "Стальная труба контура охлаждения конденсатора. Теплоноситель в ней уносит тепло конденсатора к радиаторам в море.")
	nsr_lang_for(user)
	if(leak_stage == 1)
		to_chat(user, SPAN_WARNING(nsr_tr("It has a crack: it works at half strength.", "В ней трещина: работает вполсилы.")))
	else if(leak_stage == 2)
		to_chat(user, SPAN_DANGER(nsr_tr("It has burst open. The cooling circuit is broken here.", "Она разорвана. Контур охлаждения разорван здесь.")))
	else if(get_current_health() < health_max)
		to_chat(user, nsr_tr("It is dented but holds.", "Помята, но держится."))
