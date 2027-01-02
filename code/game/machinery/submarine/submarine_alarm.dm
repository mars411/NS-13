/*
	NS-13: AIR ALARM С ДАТЧИКОМ ВОДЫ (ревизия 113, просьба автора 30.12 и 02.01).

	Стоковый air alarm Бэя, по одному на отсек. Сверх обычного он чувствует воду на полу своего отсека: загорается красным,
	пищит, включает дренажные помпы отсека и выключает их, когда вода ушла. Помпу, выключенную рукой, не трогает,
	пока отсек не высохнет. Климат он не греет и не охлаждает, чтобы не мешать тепловым расчётам реактора и турбины.
*/

GLOBAL_LIST_EMPTY(ns13_air_alarms)

/obj/machinery/alarm/ns13
	report_danger_level = 0
	breach_pressure = -1
	/// Самая глубокая вода в отсеке, единицы жидкости.
	var/water = 0
	var/wet = FALSE
	var/dry_since = 0
	/// Клетки отсека (ссылки переживают смену типа клетки).
	var/list/compartment

/obj/machinery/alarm/ns13/Initialize()
	. = ..()
	GLOB.ns13_air_alarms += src

/obj/machinery/alarm/ns13/Destroy()
	GLOB.ns13_air_alarms -= src
	compartment = null
	return ..()

/obj/machinery/alarm/ns13/handle_heating_cooling(datum/gas_mixture/environment)
	return

/obj/machinery/alarm/ns13/overall_danger_level(datum/gas_mixture/environment)
	. = ..()
	if(wet)
		. = 2

/obj/machinery/alarm/ns13/Process()
	if(!inoperable() && !shorted && buildstage == 2)
		sense_water()
	return ..()

/// Глубина самой глубокой лужи на полу отсека.
/obj/machinery/alarm/ns13/proc/measure_water()
	if(!compartment)
		compartment = list()
		for(var/turf/T in alarm_area)
			compartment += T
	. = 0
	for(var/turf/simulated/floor/F in compartment)
		. = max(., F.get_fluid_depth())

/obj/machinery/alarm/ns13/proc/sense_water()
	water = measure_water()
	if(water > NSR_ALARM_WATER)
		dry_since = 0
		wet = TRUE
		for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
			if(get_area(P) == alarm_area && !P.on && !P.hand_off)
				P.set_on(TRUE)
				P.by_alarm = TRUE
		return
	if(!wet)
		return
	if(!dry_since)
		dry_since = world.time
	if(world.time < dry_since + NSR_ALARM_DRY_TIME)
		return
	wet = FALSE
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		if(get_area(P) != alarm_area)
			continue
		P.hand_off = FALSE
		// При включённой автоматике пульта воды помпы и так стоят взведёнными.
		if(P.by_alarm && !GLOB.submarine_drain_auto.enabled)
			P.set_on(FALSE)
		P.by_alarm = FALSE

/// Насколько это глубоко для человека: 100% выше головы.
/obj/machinery/alarm/ns13/proc/water_percent()
	return min(100, round(water * 100 / FLUID_OVER_MOB_HEAD))

/obj/machinery/alarm/ns13/populate_status(data)
	. = ..()
	var/list/environment_data = data["environment"]
	if(islist(environment_data))
		environment_data[LIST_PRE_INC(environment_data)] = list("name" = "Water level", "value" = water_percent(), "unit" = "%", "danger_level" = wet ? 2 : 0)

/obj/machinery/alarm/ns13/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Датчик воздуха отсека. Чувствует воду на полу и сам включает дренажные помпы.")
	nsr_lang_for(user)
	if(wet)
		to_chat(user, SPAN_DANGER(nsr_tr("WATER in the compartment: [water_percent()]% of head height. The drain pumps are called.", "ВОДА в отсеке: [water_percent()]% роста человека. Вызваны дренажные помпы.")))
	else
		to_chat(user, SPAN_NOTICE(nsr_tr("The compartment floor is dry.", "Пол в отсеке сухой.")))

/// Отсеки с водой или течью для пульта воды: список list("name", "text", "cls").
/proc/nsr_compartment_report()
	var/list/depth = list()	// отсек -> процент воды
	for(var/obj/machinery/alarm/ns13/A in GLOB.ns13_air_alarms)
		if(A.wet && !A.inoperable())
			depth[A.alarm_area] = max(depth[A.alarm_area], A.water_percent(), 1)
	var/list/leaks = list()	// отсек -> худшая течь
	var/datum/ns13_hull/H = GLOB.nsr_hull
	for(var/turf/T as anything in H?.points)
		var/datum/ns13_hull_point/P = H.points[T]
		if(P.level && P.inner)
			var/area/where = get_area(P.inner)
			leaks[where] = max(leaks[where], P.level)
	. = list()
	for(var/area/comp as anything in (depth | leaks))
		var/list/parts = list()
		switch(leaks[comp])
			if(NSR_LEAK_DRIP)
				parts += nsr_tr("drip", "капает")
			if(NSR_LEAK_STREAM)
				parts += nsr_tr("stream", "струя")
			if(NSR_LEAK_TORRENT)
				parts += nsr_tr("torrent", "поток")
			if(NSR_LEAK_HOLE)
				parts += nsr_tr("BREACH", "ПРОБОИНА")
		if(depth[comp])
			parts += nsr_tr("water [depth[comp]]%", "вода [depth[comp]]%")
		var/name_en = replacetext(comp.name, "\improper ", "")
		. += list(list("name" = nsr_tr(name_en, comp.nsr_ru_name || name_en), "text" = jointext(parts, ", "), "cls" = (leaks[comp] >= NSR_LEAK_TORRENT || depth[comp] >= 30) ? "bad" : "average"))
