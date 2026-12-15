/*
	NS-13: забортный контур охлаждения конденсатора (ревизия 78).
	Подробности и проверка: README.md в этой же папке, GDD §5.2 (радиатор в воду).

	КАК ЭТО РАБОТАЕТ
	- Конденсатор (submarine_reactor.dm) сам по себе пар не остужает: ему нужна холодная забортная вода. Её гоняет через его рубашку насос
	  охлаждения (/obj/machinery/submarine_cooling_pump). Нет воды, нет и конденсации: пар копится в трубах, давление перед конденсатором растёт.
	- Конденсатор принимает пар не быстрее NSR_CONDENSER_CAPACITY * (мощность охлаждения / 100) * (подача забортной воды). Мощность охлаждения
	  (cooling) это как задвижка на рубашке, её задаёт пульт и автоматика. Подача забортной воды это скорость насоса, помноженная на nsr_sea_efficiency().
	- Насос электрический (NSR_COOLING_POWER при полной скорости), раскручивается и тормозит не мгновенно, без питания выбегает.
	  Скорость задаёт пульт турбины (шагами по 10 и по 1). По умолчанию насос стоит: его надо запустить при пуске турбины.
	- Метка turbine_id у насоса, конденсатора и турбины одна. Если на карте для этой метки не было ни одного насоса, конденсатор работает как раньше
	  (подача 1): так не ломаются тестовые карты. Если насос был, но его разрушили, подача падает до нуля, пока насос не соберут заново.
	- nsr_sea_efficiency() сейчас всегда 1. Когда появится океан с глубиной и температурой (этап B, GDD §11), он станет зависеть от них:
	  глубже вода холоднее и охлаждение лучше, но и давление забортной воды выше.
	- Что ещё можно сделать позже: тумблер насоса на столе турбины, ручное включение на самом насосе, обрастание приёмника, шум по скорости.
*/

/// Насосы охлаждения конденсаторов на карте.
GLOBAL_LIST_EMPTY(submarine_cooling_pumps)

/// Метки турбин, для которых на карте был забортный насос охлаждения (запоминаются навсегда). Нужны, чтобы разрушенный насос не возвращал конденсатору
/// полную подачу «по старинке»: пока метка здесь, отсутствие насоса считается поломкой.
GLOBAL_LIST_EMPTY(submarine_cooling_ids)

/// Насколько хорошо забортная вода охлаждает, 0-1. Пока всегда 1; потом будет зависеть от глубины и температуры воды за бортом (этап B).
/proc/nsr_sea_efficiency()
	return 1

/obj/machinery/submarine_cooling_pump
	name = "condenser cooling pump"
	desc = "A big pump that drives cold sea water through the jacket of the steam condenser. Without it the condenser cannot take any steam. It needs electric power."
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

/// Какая доля полной подачи забортной воды идёт от этого насоса, 0-1.
/obj/machinery/submarine_cooling_pump/proc/available()
	return clamp(spin / 100, 0, 1) * nsr_sea_efficiency()

/// Состояние для пульта.
/obj/machinery/submarine_cooling_pump/proc/get_state_text()
	if(nsr_is_broken())
		return "BROKEN"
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
	update_sound()

/obj/machinery/submarine_cooling_pump/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Насос закреплён на палубе: отвернуть его гаечным ключом нельзя.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] привинчен к палубе.")))
		return TRUE
	return ..()

/obj/machinery/submarine_cooling_pump/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Большой насос, который гонит холодную забортную воду через рубашку конденсатора. Без него конденсатор не принимает пар. Нужно электропитание.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("Its gauge shows [round(spin)]% of full speed: [lowertext(get_state_text())].", "Манометр показывает [round(spin)]% полной скорости: [nsr_ru(get_state_text())]."))
