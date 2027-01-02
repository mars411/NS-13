/*
	АВАРИЙНЫЙ ЭЛЕКТРОМОТОР ВИНТА (ревизия 112, просьба автора).

	Если реактор или турбина встали, винт крутит электромотор у коробки передач. Ток берёт из кабеля под собой,
	то есть из сети лодки: без генератора это свинцовые батареи. Ход сильно урезан (NSR_MOTOR_WAY от полного),
	направление задаёт машинный телеграф. Или мотор, или турбина (ревизия 113, решение автора 01.01): пока мотор
	включён, муфта турбины разомкнута, даже если тока у мотора нет. Мотор почти не шумит: лодка на нём идёт тихо.
	Все числа предложение ассистента.
*/

/obj/machinery/power/ns13_aux_motor
	name = "auxiliary propulsion motor"
	desc = "An electric motor coupled to the gearbox. It turns the screw from the ship's batteries when the turbine cannot, but only slowly. While it is switched on, the turbine is disconnected from the screw."
	icon = 'icons/obj/submarine_motor.dmi'
	icon_state = "off"
	density = TRUE
	anchored = TRUE
	/// Включён ли мотор.
	var/enabled = FALSE
	/// Ход, который мотор даёт сейчас, долей полного, со знаком (задний меньше нуля).
	var/drive = 0
	/// Сколько взято из сети за последний тик, Вт.
	var/drawn = 0

/obj/machinery/power/ns13_aux_motor/Initialize()
	. = ..()
	connect_to_network()
	GLOB.ns13_aux_motors += src

/obj/machinery/power/ns13_aux_motor/Destroy()
	GLOB.ns13_aux_motors -= src
	return ..()

/obj/machinery/power/ns13_aux_motor/Process()
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL.
	drive = 0
	drawn = 0
	if(!powernet)
		connect_to_network()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	if(S && enabled && S.telegraph && !nsr_is_broken())
		var/wanted = min(abs(S.gear()), NSR_MOTOR_WAY)
		drawn = draw_power(NSR_MOTOR_POWER)
		drive = sign(S.gear()) * wanted * clamp(drawn / NSR_MOTOR_POWER, 0, 1)
	var/new_state = drive ? "on" : "off"
	if(icon_state != new_state)
		icon_state = new_state
	var/obj/machinery/power/submarine_turbine_generator/G = S?.find_turbine()
	nsr_update_shaft(G ? G.rpm : 0)

/// Включить или выключить; зовут пульт штурвала и рука.
/obj/machinery/power/ns13_aux_motor/proc/toggle(mob/user)
	if(nsr_is_broken())
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The motor is broken and does not respond.", "Мотор сломан и не отзывается.")))
		return FALSE
	enabled = !enabled
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	return TRUE

/// Что мотор делает сейчас, словами. Язык уже выбран вызывающим.
/obj/machinery/power/ns13_aux_motor/proc/state_text()
	if(!enabled)
		return nsr_tr("off", "выключен")
	if(drive)
		var/knots = round(abs(drive) * NSR_SHIP_KNOTS, 0.1)
		return nsr_tr("driving: [knots] kn, [round(drawn / 1000, 0.1)] kW", "тянет: [knots] уз., [round(drawn / 1000, 0.1)] кВт")
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	if(!S?.telegraph)
		return nsr_tr("on, waiting for the telegraph", "включён, ждёт хода на телеграфе")
	return nsr_tr("on, NO POWER", "включён, НЕТ ТОКА")

/obj/machinery/power/ns13_aux_motor/physical_attack_hand(mob/user)
	nsr_lang_for(user)
	if(toggle(user))
		nsr_visible(SPAN_NOTICE("\The [user] [enabled ? "starts" : "stops"] \the [src]."), SPAN_NOTICE("[user] [enabled ? "включает" : "выключает"] [src]."))
	return TRUE

/obj/machinery/power/ns13_aux_motor/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] привинчен к палубе.")))
		return TRUE
	return ..()

/obj/machinery/power/ns13_aux_motor/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Электромотор, соединённый с коробкой передач. Крутит винт от батарей лодки, когда турбина не может, но только медленно. Пока он включён, турбина от винта отключена. Клик рукой включает и выключает.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("It is [state_text()].", "Мотор [state_text()]."))

/// Включён ли мотор: тогда винт принадлежит ему, а турбина отцеплена.
/proc/nsr_motor_engaged()
	for(var/obj/machinery/power/ns13_aux_motor/M as anything in GLOB.ns13_aux_motors)
		if(M.enabled && !M.nsr_is_broken())
			return TRUE
	return FALSE

/// Мотор, который сейчас сильнее всех тянет (на лодке он один).
/proc/nsr_motor()
	var/obj/machinery/power/ns13_aux_motor/best
	for(var/obj/machinery/power/ns13_aux_motor/M as anything in GLOB.ns13_aux_motors)
		if(!best || abs(M.drive) > abs(best.drive))
			best = M
	return best

GLOBAL_LIST_EMPTY(ns13_aux_motors)
