/*
	NS-13: деаэратор питательной линии (ревизия 81).
	Подробности и проверка: README.md в этой же папке, GDD §5.2.

	ЗАЧЕМ
	- В линии всасывания питательного насоса может скопиться воздух (воздушная пробка): после сварки треснувшей трубы на этой линии
	  (трубу вскрывали, внутрь набрался воздух) и после сухого хода насоса. Воздух режет подачу насоса (кавитация), насос воет и дребезжит,
	  уровень воды в парогенераторах не растёт. Сам воздух уходит очень медленно, и только пока по линии течёт вода (NSR_AIR_PURGE).
	- Деаэратор стоит рядом с насосом, отделяет воздух от воды и стравливает его. Включённый, он снижает воздух со скоростью NSR_DEAERATOR_RATE
	  и берёт NSR_DEAERATOR_POWER Вт из щитка зоны. По умолчанию выключен: его включают, когда в линии воздух.

	КАК ЭТО РАБОТАЕТ
	- Деаэратор не врезан в трубу: он работает по близости (насос той же метки reactor_id в радиусе NSR_PIPING_LINK_RANGE), как порты у ядра.
	- Включают рукой по самому деаэратору и кнопкой в окне пульта реактора (рядом со строкой «Воздух в линии»).
	- Без питания включённый деаэратор ничего не делает. Сломанный (остов после взрыва) собирается заново, как остальные машины (submarine_rebuild.dm).
	- Что ещё можно сделать позже: врезать его в трубу как отдельный сосуд, отдельная лампа и тумблер на столе реактора, расход воды на продувку.
*/

/// Деаэраторы на карте.
GLOBAL_LIST_EMPTY(submarine_deaerators)

/// Деаэратор, который обслуживает этот питательный насос: ближайший с той же меткой в радиусе NSR_PIPING_LINK_RANGE. Нет такого: null.
/proc/nsr_find_deaerator(obj/machinery/atmospherics/binary/submarine_feed_pump/P)
	var/obj/machinery/submarine_deaerator/best
	for(var/obj/machinery/submarine_deaerator/D in GLOB.submarine_deaerators)
		if(QDELETED(D) || D.reactor_id != P.reactor_id || get_dist(D, P) > NSR_PIPING_LINK_RANGE)
			continue
		if(!best || get_dist(D, P) < get_dist(best, P))
			best = D
	return best

/obj/machinery/submarine_deaerator
	name = "feedwater deaerator"
	desc = "A squat steel vessel beside the feedwater pump. It separates the air from the water on the suction line and vents it. Switch it on when the pump howls and rattles. It needs electric power."
	// Временный спрайт: стоковый баллон, окрашенный в серо-стальной цвет. Заменить своим.
	icon = 'icons/atmos/tank.dmi'
	icon_state = "air"
	color = "#b8c4cc"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	/// Метка реактора, питательный насос которого обслуживает деаэратор.
	var/reactor_id = "main"
	/// Включён ли деаэратор. По умолчанию выключен.
	var/on = FALSE
	/// Когда деаэратор в следующий раз зашипит.
	var/next_hiss = 0

/obj/machinery/submarine_deaerator/Initialize()
	. = ..()
	GLOB.submarine_deaerators += src

/obj/machinery/submarine_deaerator/Destroy()
	GLOB.submarine_deaerators -= src
	return ..()

/// Питательный насос, из линии которого деаэратор стравливает воздух: ближайший с той же меткой в радиусе NSR_PIPING_LINK_RANGE.
/obj/machinery/submarine_deaerator/proc/find_pump()
	var/obj/machinery/atmospherics/binary/submarine_feed_pump/best
	for(var/obj/machinery/atmospherics/binary/submarine_feed_pump/P in GLOB.submarine_feed_pumps)
		if(QDELETED(P) || P.reactor_id != reactor_id || get_dist(P, src) > NSR_PIPING_LINK_RANGE)
			continue
		if(!best || get_dist(P, src) < get_dist(best, src))
			best = P
	return best

/// Состояние для пульта: BROKEN, OFF, NO POWER, NO PUMP, VENTING AIR, STANDBY.
/obj/machinery/submarine_deaerator/proc/get_state_text()
	if(nsr_is_broken())
		return "BROKEN"
	if(!on)
		return "OFF"
	if(inoperable())
		return "NO POWER"
	var/obj/machinery/atmospherics/binary/submarine_feed_pump/P = find_pump()
	if(!P)
		return "NO PUMP"
	if(P.air_pocket > 0)
		return "VENTING AIR"
	return "STANDBY"

/// Включить или выключить деаэратор. Возвращает TRUE, если состояние сменилось.
/obj/machinery/submarine_deaerator/proc/act_toggle(mob/user)
	if(nsr_is_broken())
		if(user)
			to_chat(user, SPAN_WARNING(nsr_trf(user, "The deaerator is broken and does not respond.", "Деаэратор сломан и не отзывается.")))
		return FALSE
	on = !on
	return TRUE

/obj/machinery/submarine_deaerator/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL и остановил бы обработку.
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	var/working = FALSE
	if(on && !inoperable())
		use_power_oneoff(NSR_DEAERATOR_POWER)
		var/obj/machinery/atmospherics/binary/submarine_feed_pump/P = find_pump()
		if(P && P.air_pocket > 0)
			P.add_air(-NSR_DEAERATOR_RATE * dt)
			working = TRUE
			if(world.time >= next_hiss)
				next_hiss = world.time + 8 SECONDS
				playsound(src, NS_SND_RELIEF, 25, TRUE)
	// Пока стравливает воздух, корпус светлее (временный признак, пока нет своего спрайта).
	var/wanted_color = working ? "#d6e6f0" : "#b8c4cc"
	if(color != wanted_color)
		color = wanted_color

/// Рука: включить или выключить деаэратор на месте (то же делает кнопка в окне пульта реактора).
/obj/machinery/submarine_deaerator/physical_attack_hand(mob/user)
	nsr_lang_for(user)
	if(act_toggle(user))
		nsr_visible(SPAN_NOTICE("\The [user] switches \the [src] [on ? "on" : "off"]."), SPAN_NOTICE("[user] [on ? "включает" : "выключает"] [src]."))
		playsound(src, NS_SND_WRENCH, 40, TRUE)
	return TRUE

/obj/machinery/submarine_deaerator/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Деаэратор закреплён на палубе: отвернуть его гаечным ключом нельзя.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] привинчен к палубе.")))
		return TRUE
	return ..()

/obj/machinery/submarine_deaerator/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Приземистый стальной сосуд рядом с питательным насосом. Отделяет воздух от воды на линии всасывания и стравливает его. Включайте, когда насос воет и дребезжит. Нужно электропитание.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("It is [lowertext(get_state_text())].", "Состояние: [nsr_ru(get_state_text())]."))
