/*
	NS-13: помпы отсеков (ревизия 99, просьба автора 26.12: дренажные насосы, которые откачивают воду с пола в общие трюмы, трюмов два).

	КАК ЭТО РАБОТАЕТ
	- Помпа стоит на полу отсека и включается рукой. Включённая тянет воду с пола своего отсека (не дальше NSR_DRAINPUMP_RANGE клеток,
	  шланг не проходит сквозь стены и не выходит за отсек) и гонит её в трюм. Ток берёт из щитка отсека и только пока качает.
	- Трюмов два: кормовой (GLOB.submarine_bilge: в него же идут сливы палубы и продувка парогенераторов) и носовой (GLOB.submarine_bilge_fore).
	  Какой трюм у помпы, задаёт переменная fore на карте. Оба откачиваются за борт из пульта воды.
	- Автоматика откачки (ревизия 100, просьба автора 27.12) включается в пульте воды, на старте выключена: взводит все помпы и сама откачивает
	  трюмы за борт. Нажали на помпу рукой, она снята с автоматики до следующего переключения. Сейчас «мозг» автоматики это пульт воды;
	  по замыслу автора всю автоматику потом будет вести сервер автоматизации: подменить нужно только /datum/submarine_drain_auto/proc/online().
	- Полный трюм останавливает помпу: вода остаётся в отсеке.
	Числа [TBD]: _submarine_defines.dm.
*/

GLOBAL_LIST_EMPTY(submarine_drain_pumps)

/obj/machinery/submarine_drain_pump
	name = "compartment drain pump"
	desc = "A sump pump with a discharge pipe to the bilge. Click it to switch it on or off."
	icon = 'icons/obj/submarine_bilge_pump.dmi'
	icon_state = "pump_off"
	density = FALSE
	anchored = TRUE
	layer = BELOW_OBJ_LAYER
	use_power = POWER_USE_OFF
	construct_state = null
	uncreated_component_parts = list(/obj/item/stock_parts/power/apc)
	can_use_tools = FALSE

	/// Помпа включена рукой или из пульта воды.
	var/on = FALSE
	/// TRUE: помпа гонит воду в носовой трюм, FALSE: в кормовой.
	var/fore = FALSE
	/// "OFF", "IDLE" (включена, воды нет), "PUMPING", "NO POWER", "BILGE FULL".
	var/status = "OFF"
	var/next_gurgle = 0
	/// TRUE: помпу при включённой автоматике переключили рукой, автоматика её не трогает.
	var/manual = FALSE
	/// TRUE: помпу выключили рукой, air alarm не включает её, пока отсек не высохнет (ревизия 113).
	var/hand_off = FALSE
	/// TRUE: помпу включил air alarm, он же её и выключит.
	var/by_alarm = FALSE

/obj/machinery/submarine_drain_pump/Initialize()
	. = ..()
	GLOB.submarine_drain_pumps += src

/obj/machinery/submarine_drain_pump/Destroy()
	GLOB.submarine_drain_pumps -= src
	return ..()

/// Помпа часть корпуса: взрыв её не уничтожает (как сливы палубы).
/obj/machinery/submarine_drain_pump/ex_act(severity)
	return

/obj/machinery/submarine_drain_pump/proc/get_bilge()
	return fore ? GLOB.submarine_bilge_fore : GLOB.submarine_bilge

/obj/machinery/submarine_drain_pump/proc/set_status(new_status)
	if(status == new_status)
		return
	status = new_status
	update_icon()

/obj/machinery/submarine_drain_pump/on_update_icon()
	switch(status)
		if("PUMPING")
			icon_state = "pump_run"
		if("IDLE")
			icon_state = "pump_on"
		if("NO POWER")
			icon_state = "pump_power"
		if("BILGE FULL")
			icon_state = "pump_full"
		else
			icon_state = "pump_off"

/obj/machinery/submarine_drain_pump/proc/set_on(state)
	on = state
	if(!on)
		set_status("OFF")
	else
		set_status(nsr_desk_powered(src) ? "IDLE" : "NO POWER")

/obj/machinery/submarine_drain_pump/physical_attack_hand(mob/user)
	set_on(!on)
	manual = GLOB.submarine_drain_auto.enabled
	hand_off = !on
	by_alarm = FALSE
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "You switch [src] [on ? "on" : "off"].", "Вы [on ? "включаете" : "выключаете"] помпу.")))
	return TRUE

/obj/machinery/submarine_drain_pump/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Помпа отсека: тянет воду с пола в трюм. Включается и выключается нажатием руки.")
	if(distance > 3)
		return
	nsr_lang_for(user)
	if(manual)
		to_chat(user, nsr_tr("Taken off automation by hand.", "Снята с автоматики рукой."))
	var/datum/submarine_bilge/B = get_bilge()
	var/bilge_name = fore ? nsr_tr("forward bilge", "носовой трюм") : nsr_tr("aft bilge", "кормовой трюм")
	var/state_text = nsr_tr("switched off", "выключена")
	switch(status)
		if("PUMPING")
			state_text = nsr_tr("pumping", "качает")
		if("IDLE")
			state_text = nsr_tr("on, no water", "включена, воды нет")
		if("NO POWER")
			state_text = nsr_tr("on, no power", "включена, нет питания")
		if("BILGE FULL")
			state_text = nsr_tr("stopped, the bilge is full", "стоит, трюм полон")
	to_chat(user, nsr_tr("State: [state_text]. It feeds the [bilge_name], [B.percent()]% full.", "Состояние: [state_text]. Гонит в [bilge_name], заполнен на [B.percent()]%."))

/// Клетки пола, до которых дотягивается шланг: по четырём сторонам от помпы, в пределах её отсека и радиуса.
/obj/machinery/submarine_drain_pump/proc/suction_turfs()
	. = list()
	var/turf/start = get_turf(src)
	if(!start)
		return
	var/area/my_area = get_area(start)
	var/list/queue = list(start)
	var/list/seen = list()
	seen[start] = TRUE
	var/index = 1
	while(index <= length(queue))
		var/turf/here = queue[index++]
		. += here
		for(var/direction in GLOB.cardinal)
			var/turf/simulated/floor/next = get_step(here, direction)
			if(!istype(next) || seen[next] || get_area(next) != my_area || get_dist(start, next) > NSR_DRAINPUMP_RANGE)
				continue
			seen[next] = TRUE
			queue += next

/obj/machinery/submarine_drain_pump/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL.
	if(!on)
		return
	if(!nsr_desk_powered(src))
		set_status("NO POWER")
		return
	var/list/wet = list()
	for(var/turf/T in suction_turfs())
		if(T.get_fluid_depth() > 0)
			wet += T
	if(!length(wet))
		set_status("IDLE")
		return
	var/datum/submarine_bilge/B = get_bilge()
	if(B.is_full())
		set_status("BILGE FULL")
		return
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	var/left = round(NSR_DRAINPUMP_RATE * dt)
	var/turfs_left = length(wet)
	for(var/turf/T in wet)
		if(left <= 0)
			break
		var/want = min(T.get_fluid_depth(), ceil(left / turfs_left))
		turfs_left--
		var/taken = B.take_in(want)
		if(taken <= 0)
			break
		T.remove_fluid(taken)
		left -= taken
	use_power_oneoff(NSR_DRAINPUMP_POWER)
	set_status("PUMPING")
	if(world.time > next_gurgle)
		next_gurgle = world.time + 80
		playsound(src, pick(SSfluids.gurgles), 40, TRUE)

// ----------------------------------------------------------------------------
// АВТОМАТИКА ОТКАЧКИ (ревизия 100)
// ----------------------------------------------------------------------------

GLOBAL_TYPED_NEW(submarine_drain_auto, /datum/submarine_drain_auto)

/datum/submarine_drain_auto
	var/enabled = FALSE
	/// Кто ведёт автоматику (слабая ссылка). Сейчас пульт воды, позже сервер автоматизации.
	var/weakref/server
	/// Трюмы, которые автоматика сейчас осушает: трюм = TRUE.
	var/list/draining = list()
	/// Трюм = время, до которого его не трогаем.
	var/list/retry_after = list()
	/// Сливы, которые закрыла сама автоматика (их она и открывает обратно).
	var/list/closed_drains = list()

/// Работает ли «мозг» автоматики. Когда появится сервер автоматизации, менять только это.
/datum/submarine_drain_auto/proc/online()
	var/obj/machinery/brain
	if(server)
		brain = server.resolve()
	return !QDELETED(brain) && nsr_desk_powered(brain)

/datum/submarine_drain_auto/proc/enable(obj/machinery/computer/submarine_water_console/console)
	enabled = TRUE
	server = weakref(console)
	retry_after.Cut()
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		P.manual = FALSE
		P.hand_off = FALSE
	START_PROCESSING(SSprocessing, src)

/datum/submarine_drain_auto/proc/disable()
	enabled = FALSE
	for(var/datum/submarine_bilge/B in draining.Copy())
		B.stop_pump()
		release(B)
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		if(!P.manual)
			P.set_on(FALSE)
		P.manual = FALSE

/// Закончить осушение трюма: вернуть сливы, которые закрыла автоматика.
/datum/submarine_drain_auto/proc/release(datum/submarine_bilge/B)
	draining -= B
	if(!B.has_drains)
		return
	for(var/obj/structure/hygiene/drain/bath/submarine/D in closed_drains)
		if(!QDELETED(D))
			D.set_closed(FALSE)
	closed_drains.Cut()

/// Человек вмешался (остановил откачку или открыл слив): отступаем и какое-то время не трогаем.
/datum/submarine_drain_auto/proc/hold(datum/submarine_bilge/B)
	release(B)
	retry_after[B] = world.time + NSR_BILGE_AUTO_RETRY

/datum/submarine_drain_auto/proc/run_bilge(datum/submarine_bilge/B)
	if(B.pumping)
		return
	if(draining[B] && B.halt_why == "OPENED")
		hold(B)
		return
	if(B.level <= 0)
		if(draining[B])
			release(B)
		return
	if(!draining[B] && B.percent() < NSR_BILGE_AUTO_START)
		return
	if(world.time < retry_after[B])
		return
	draining[B] = TRUE
	if(B.has_drains)
		for(var/obj/structure/hygiene/drain/bath/submarine/D in GLOB.submarine_drains)
			if(!QDELETED(D) && D.set_closed(TRUE))
				closed_drains |= D
	B.start_pump(server.resolve())

/datum/submarine_drain_auto/Process(wait)
	if(!enabled)
		return PROCESS_KILL
	if(!online())
		return
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		if(!P.manual && !P.on)
			P.set_on(TRUE)
	run_bilge(GLOB.submarine_bilge)
	run_bilge(GLOB.submarine_bilge_fore)
