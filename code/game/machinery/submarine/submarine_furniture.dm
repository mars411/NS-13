/*
	NS-13: мебель и настенные приборы носа, комнаты костюмов и тамбуров (ревизия 101).
	Замечания автора 27.12: всё должно быть рабочим, как принято в SS13, и без гостиничной роскоши. Столы, стулья, посуда и еда берутся из Bay
	(их можно взять и разобрать), здесь только то, чего там нет. Спрайты: icons/obj/submarine_furniture.dmi.
*/

/// Сколько радиации в секунду смывает дезактивационный душ.
#define NSR_DECON_PER_SECOND 3
/// Уровень у настенного дозиметра, с которого он краснеет.
#define NSR_WALLGEIGER_ALARM 1

// ----------------------------------------------------------------------------
// ЛАВКА
// ----------------------------------------------------------------------------

/// Секция лавки для переодевания, на неё садятся как на стул. part: "a" западный или южный конец, "b" восточный или северный.
/obj/structure/bed/chair/ns13_bench
	name = "bench"
	desc = "A plain plank bench on steel legs."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "bench_a"
	color = null
	var/part = "a"

/obj/structure/bed/chair/ns13_bench/b
	icon_state = "bench_b"
	part = "b"

/obj/structure/bed/chair/ns13_bench/Initialize()
	. = ..()
	name = "bench"
	desc = "A plain plank bench on steel legs."
	color = null
	update_icon()

/obj/structure/bed/chair/ns13_bench/on_update_icon()
	// Родителя не зовём: стоковый стул красит себя материалом и рисует свои спрайты.
	ClearOverlays()
	icon_state = "bench_[part]"

/obj/structure/bed/chair/ns13_bench/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Простая дощатая лавка на стальных ножках.")

// ----------------------------------------------------------------------------
// ДЕЗАКТИВАЦИОННЫЙ ДУШ
// ----------------------------------------------------------------------------

/// Обычный душ Bay, который к тому же смывает радиацию с того, кто под ним стоит.
/obj/structure/hygiene/shower/ns13_decon
	name = "decontamination shower"
	desc = "A shower for washing radioactive dust off. Click it to turn the water on or off, then stand under it."

/obj/structure/hygiene/shower/ns13_decon/Process(wait)
	. = ..()
	if(!on)
		return
	var/seconds = wait > 0 ? wait / 10 : 2
	for(var/mob/living/L in loc)
		if(L.radiation > 0)
			L.radiation = max(L.radiation - NSR_DECON_PER_SECOND * seconds, 0)

/obj/structure/hygiene/shower/ns13_decon/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Дезактивационный душ: смывает радиоактивную пыль. Нажмите, чтобы включить или выключить воду, и встаньте под него.")

// ----------------------------------------------------------------------------
// НАСТЕННЫЙ ДОЗИМЕТР
// ----------------------------------------------------------------------------

/obj/structure/ns13_wall_geiger
	name = "wall dosimeter"
	desc = "A dosimeter bolted to the bulkhead. Click it to check the room and yourself."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "geiger"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER

/obj/structure/ns13_wall_geiger/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/ns13_wall_geiger/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/ns13_wall_geiger/Process()
	icon_state = SSradiation.get_rads_at_turf(get_turf(src)) >= NSR_WALLGEIGER_ALARM ? "geiger_alarm" : "geiger"

/obj/structure/ns13_wall_geiger/attack_hand(mob/user)
	nsr_lang_for(user)
	var/room = round(SSradiation.get_rads_at_turf(get_turf(src)), 0.1)
	to_chat(user, SPAN_NOTICE(nsr_tr("Dosimeter. In the room: [room].", "Дозиметр. В отсеке: [room].")))
	if(isliving(user))
		var/mob/living/L = user
		var/dose = round(L.radiation, 0.1)
		if(dose > 0)
			to_chat(user, SPAN_WARNING(nsr_tr("On you: [dose]. Use the shower.", "На вас: [dose]. Идите под душ.")))
		else
			to_chat(user, SPAN_NOTICE(nsr_tr("You are clean.", "Вы чисты.")))
	return TRUE

/obj/structure/ns13_wall_geiger/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Дозиметр на переборке. Нажмите, чтобы проверить отсек и себя.")

// ----------------------------------------------------------------------------
// ЯЩИК ДЛЯ ЗАРАЖЁННОЙ ОДЕЖДЫ
// ----------------------------------------------------------------------------

/obj/structure/closet/crate/radiation/ns13_dirty
	name = "contaminated clothing bin"
	desc = "A lead-lined bin for clothes that picked up radioactive dust."

/obj/structure/closet/crate/radiation/ns13_dirty/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Освинцованный ящик для одежды, набравшей радиоактивную пыль.")

// ----------------------------------------------------------------------------
// ТАБЛО СОСТОЯНИЯ
// ----------------------------------------------------------------------------

/obj/structure/ns13_status_board
	name = "status board"
	desc = "A board with the state of the boat. Click it to read."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "board"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER

/obj/structure/ns13_status_board/proc/report(mob/user)
	nsr_lang_for(user)
	var/list/lines = list("<b>[nsr_tr("BOAT STATUS", "СОСТОЯНИЕ ЛОДКИ")]</b>")
	lines += nsr_tr("Depth: the sensor is not connected yet.", "Глубина: датчик ещё не подключён.")
	for(var/obj/machinery/power/sensor/S as anything in MACHINES_OF(/obj/machinery/power/sensor))
		S.check_grid_warning()
		if(!S.powernet)
			continue
		var/avail = nsr_watts(max(S.powernet.avail, 0))
		var/used = nsr_watts(max(S.powernet.viewload, 0))
		lines += nsr_tr("Grid: [avail] available, [used] used.", "Сеть: доступно [avail], нагрузка [used].")
	for(var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T in GLOB.submarine_water_tanks)
		var/units = round(T.water_units())
		lines += nsr_tr("Water tank: [units] units.", "Бак воды: [units] единиц.")
	var/percent = GLOB.submarine_bilge.percent()
	lines += nsr_tr("Bilge: [percent]% full.", "Трюм: заполнен на [percent]%.")
	to_chat(user, SPAN_NOTICE(jointext(lines, "<br>")))

/obj/structure/ns13_status_board/attack_hand(mob/user)
	report(user)
	return TRUE

/obj/structure/ns13_status_board/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Табло с состоянием лодки.")
	report(user)

// ----------------------------------------------------------------------------
// МЕСТО ПОД ГРУЗОВОЙ ЛИФТ
// ----------------------------------------------------------------------------

/obj/structure/sign/ns13_lift
	name = "cargo lift site"
	desc = "The marked floor is kept clear for a cargo lift between the decks. It is not built yet."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "lift_sign"

/obj/structure/sign/ns13_lift/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Размеченное место держат свободным под грузовой лифт между палубами. Лифта пока нет.")

#undef NSR_DECON_PER_SECOND
#undef NSR_WALLGEIGER_ALARM
