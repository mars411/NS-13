/*
	ОБШИВКА, ПРОБОИНЫ, ТЕЧИ И ЗАПЛАТЫ (ревизия 111, этап C, GDD §5.4).

	Обшивка это все клетки лодки, которые по сторонам граничат с забортной водой: стены и окна. Своего «здоровья лодки»
	нет: берётся обычная прочность стены или окна, поэтому взрывы, инструменты и удары о скалы работают сами собой.
	Пока цело больше половины, клетка держит воду. Дальше капель, струя, поток, а разрушенная клетка это дыра.
	Течь потихоньку разъедает металл и растёт сама, но до дыры не доводит. Вода это стоковые лужи Бэя: растекается,
	закрытые двери её держат, помпы отсеков откачивают в трюм.

	Заделка стены: лист стали на течь (течь слабеет), потом сварка. Обычный сварочный аппарат гаснет в воде по пояс,
	дуговой (в шкафу инженера) нет. Окна чинятся как в игре: лист стекла и сварка. Дыру закрывают стройкой стены заново.
	Все числа в _submarine_defines.dm, предложение ассистента.
*/

GLOBAL_VAR(nsr_hull)	// /datum/ns13_hull

/datum/ns13_hull_point
	var/turf/turf		// клетка обшивки; ссылка на клетку переживает смену типа
	var/turf/inner		// клетка пола внутри лодки у этой клетки, если есть
	var/level = NSR_LEAK_NONE
	var/plate = NSR_PLATE_NONE
	var/next_sound = 0
	var/pending = 0		// набежавшая вода, ещё не вылитая порцией
	var/obj/effect/ns13_leak/visual

/// Доля урона 0..1; 1 значит дыра.
/datum/ns13_hull_point/proc/damage_fraction()
	if(istype(turf, /turf/simulated/wall))
		var/turf/simulated/wall/W = turf
		return clamp(W.get_damage_value() / max(1, W.get_max_health()), 0, 1)
	for(var/obj/structure/window/G in turf)
		if(G.is_fulltile())
			return clamp(G.get_damage_value() / max(1, G.get_max_health()), 0, 1)
	return 1

/datum/ns13_hull_point/proc/level_for(fraction)
	if(fraction >= 1)
		return NSR_LEAK_HOLE
	if(fraction >= NSR_LEAK_AT_TORRENT)
		return NSR_LEAK_TORRENT
	if(fraction >= NSR_LEAK_AT_STREAM)
		return NSR_LEAK_STREAM
	if(fraction >= NSR_LEAK_AT_DRIP)
		return NSR_LEAK_DRIP
	return NSR_LEAK_NONE

/// Куда течёт вода: в дыру прямо, иначе на пол перед клеткой.
/datum/ns13_hull_point/proc/water_turf()
	if(level == NSR_LEAK_HOLE && !turf.density)
		return turf
	return inner

/datum/ns13_hull
	var/list/points = list()	// клетка обшивки -> /datum/ns13_hull_point
	var/list/area_warned = list()	// отсек -> когда о нём в последний раз объявляли
	var/last_step = 0

/datum/ns13_hull/New(list/levels)
	..()
	for(var/z in levels)
		for(var/turf/T as anything in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			if(istype(T, /turf/space))
				continue
			var/turf/inside
			var/outer = FALSE
			for(var/direction in GLOB.cardinal)
				var/turf/next = get_step(T, direction)
				if(istype(next, /turf/space/ns13_sea))
					outer = TRUE
				else if(!inside && istype(next, /turf/simulated/floor) && !nsr_has_full_window(next))
					inside = next
			if(!outer)
				continue
			var/datum/ns13_hull_point/P = new
			P.turf = T
			P.inner = inside
			points[T] = P
	last_step = world.time
	START_PROCESSING(SSprocessing, src)

/datum/ns13_hull/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	. = ..()

/datum/ns13_hull/Process()
	var/dt = clamp((world.time - last_step) / (1 SECOND), 0, 5)
	last_step = world.time
	for(var/turf/T as anything in points)
		update_point(points[T], dt)

/datum/ns13_hull/proc/update_point(datum/ns13_hull_point/P, dt)
	var/fraction = P.damage_fraction()
	var/new_level = P.level_for(fraction)
	// Целую стену заново пробили: старая заплата больше не в счёт.
	if(P.plate == NSR_PLATE_WELDED && new_level)
		P.plate = NSR_PLATE_NONE
	// Приставленный лист срывает дырой, а без течи он не нужен.
	if(P.plate == NSR_PLATE_FITTED && (new_level == NSR_LEAK_HOLE || !new_level))
		P.plate = NSR_PLATE_NONE
	if(new_level > P.level)
		if(!P.level)
			warn(P, new_level)
		else if(new_level == NSR_LEAK_HOLE)
			warn(P, new_level)
		P.next_sound = 0
	P.level = new_level
	update_visual(P)
	if(!new_level)
		return
	// Течь разъедает стену, пока её не накрыли листом; сама до дыры не доводит.
	if(P.plate == NSR_PLATE_NONE && new_level < NSR_LEAK_HOLE && fraction < NSR_LEAK_ERODE_STOP && istype(P.turf, /turf/simulated/wall))
		var/turf/simulated/wall/W = P.turf
		var/max_health = W.get_max_health()
		W.set_health(max(W.get_current_health() - max_health * NSR_LEAK_EROSION * dt, max_health * (1 - NSR_LEAK_ERODE_STOP)))
	var/turf/target = P.water_turf()
	if(!target)
		return
	var/amount = nsr_leak_rate(new_level) * dt
	if(P.plate == NSR_PLATE_FITTED)
		amount *= NSR_LEAK_PLATE_FACTOR
	// Мелкие порции копятся и выливаются разом: тонкий слой (до 3) Бэй удаляет сам (замечание автора 14.12).
	P.pending += amount
	if(P.pending >= NSR_FLUID_MIN_CHUNK)
		target.add_fluid(round(P.pending))
		P.pending = 0
	if(world.time >= P.next_sound)
		if(new_level == NSR_LEAK_DRIP)
			playsound(target, 'sound/effects/slosh.ogg', 15, TRUE, -3)
			P.next_sound = world.time + 8 SECONDS
		else
			playsound(target, pick('sound/effects/spray.ogg', 'sound/effects/spray2.ogg', 'sound/effects/spray3.ogg'), new_level == NSR_LEAK_STREAM ? 35 : 60, TRUE)
			P.next_sound = world.time + 3 SECONDS

/datum/ns13_hull/proc/update_visual(datum/ns13_hull_point/P)
	var/state
	if(P.plate == NSR_PLATE_FITTED)
		state = "plate"
	else if(P.plate == NSR_PLATE_WELDED)
		state = "welded"
	else if(P.level)
		state = P.level >= NSR_LEAK_TORRENT ? "torrent" : (P.level == NSR_LEAK_STREAM ? "stream" : "drip")
	var/turf/where = P.inner
	// Заваренная заплата остаётся на стене, только пока это стена.
	if(P.plate == NSR_PLATE_WELDED && !istype(P.turf, /turf/simulated/wall))
		state = null
	if(!state || !where)
		QDEL_NULL(P.visual)
		return
	if(!P.visual || QDELETED(P.visual))
		P.visual = new /obj/effect/ns13_leak(where, P)
	P.visual.show_state(state, get_dir(where, P.turf), P.level)

/// Объявление всем на лодке: где потекло.
/datum/ns13_hull/proc/warn(datum/ns13_hull_point/P, level)
	var/area/A = get_area(P.inner || P.turf)
	if(!A)
		return
	var/hole = level == NSR_LEAK_HOLE
	var/key = "[A.type]-[hole]"
	if(area_warned[key] && world.time < area_warned[key] + NSR_LEAK_WARN_COOLDOWN)
		return
	area_warned[key] = world.time
	var/name_en = A.name
	name_en = replacetext(name_en, "\improper ", "")
	var/name_ru = name_en
	if(istype(A, /area/ns13))
		var/area/ns13/N = A
		name_ru = N.nsr_ru_name || name_en
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	for(var/mob/M in GLOB.player_list)
		if(!M.client || !S || !(get_z(M) in S.map_z))
			continue
		if(hole)
			to_chat(M, SPAN_DANGER(nsr_trf(M, "HULL BREACH: [name_en]! Water is pouring in!", "ПРОБОИНА: [name_ru]! Внутрь хлещет вода!")))
		else
			to_chat(M, SPAN_DANGER(nsr_trf(M, "Hull leak: [name_en].", "Течь корпуса: [name_ru].")))
		if(!isdeaf(M))
			sound_to(M, sound(hole ? NS_SND_ALARM_CRIT : NS_SND_ALARM_WARN, volume = 40))

/// Обшивка лодки; строится при первом обращении.
/proc/nsr_hull()
	if(!GLOB.nsr_hull)
		var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
		if(!S || !length(S.map_z))
			return null
		GLOB.nsr_hull = new /datum/ns13_hull(S.map_z)
	return GLOB.nsr_hull

/proc/nsr_has_full_window(turf/T)
	for(var/obj/structure/window/G in T)
		if(G.is_fulltile())
			return TRUE
	return !!(locate(/obj/wingrille_spawn) in T)

/proc/nsr_leak_rate(level)
	switch(level)
		if(NSR_LEAK_DRIP)
			return NSR_LEAK_RATE_DRIP
		if(NSR_LEAK_STREAM)
			return NSR_LEAK_RATE_STREAM
		if(NSR_LEAK_TORRENT)
			return NSR_LEAK_RATE_TORRENT
		if(NSR_LEAK_HOLE)
			return NSR_LEAK_RATE_HOLE
	return 0

// ---------------------------------------------------------------- заплата
/// Лист стали и сварка по течи. TRUE: щелчок обработан здесь, обычный ремонт стены не нужен.
/proc/nsr_hull_patch(turf/simulated/wall/W, obj/item/I, mob/living/user)
	var/datum/ns13_hull/H = nsr_hull()
	var/datum/ns13_hull_point/P = H?.points[W]
	if(!P)
		return FALSE
	// Урон мог измениться только что: считаем по стене, а не по прошлому тику.
	var/leaking = P.level_for(P.damage_fraction()) > NSR_LEAK_NONE
	if(!leaking && P.plate != NSR_PLATE_FITTED)
		return FALSE
	nsr_lang_for(user)
	if(istype(I, /obj/item/stack/material))
		var/obj/item/stack/material/sheets = I
		var/sheet_name = sheets.material?.name
		if(sheet_name != MATERIAL_STEEL && sheet_name != MATERIAL_PLASTEEL)
			return FALSE
		if(P.plate == NSR_PLATE_FITTED)
			to_chat(user, SPAN_NOTICE(nsr_tr("The sheet is already in place: weld it.", "Лист уже стоит: заварите его.")))
			return TRUE
		if(!sheets.can_use(NSR_PATCH_SHEETS))
			to_chat(user, SPAN_WARNING(nsr_tr("You need [NSR_PATCH_SHEETS] sheets for a patch.", "Для заплаты нужно листа: [NSR_PATCH_SHEETS].")))
			return TRUE
		to_chat(user, SPAN_NOTICE(nsr_tr("You start pressing a steel sheet over the leak...", "Вы прижимаете лист стали к течи...")))
		playsound(W, NS_SND_WRENCH, 50, TRUE)
		if(!do_after(user, NSR_PATCH_FIT_TIME, W, DO_REPAIR_CONSTRUCT) || P.plate == NSR_PLATE_FITTED || !sheets.use(NSR_PATCH_SHEETS))
			return TRUE
		P.plate = NSR_PLATE_FITTED
		H.update_visual(P)
		to_chat(user, SPAN_NOTICE(nsr_tr("The sheet holds, water still seeps around it. Now weld it.", "Лист держится, вода ещё сочится по краям. Теперь заварите.")))
		return TRUE
	if(isWelder(I))
		var/obj/item/weldingtool/torch = I
		if(P.plate != NSR_PLATE_FITTED)
			to_chat(user, SPAN_WARNING(nsr_tr("The water forces its way through: fit a steel sheet over the leak first.", "Вода давит из щели: сначала приставьте к течи лист стали.")))
			return TRUE
		if(!torch.can_use(NSR_PATCH_FUEL, user))
			return TRUE
		to_chat(user, SPAN_NOTICE(nsr_tr("You start welding the patch...", "Вы начинаете приваривать заплату...")))
		playsound(W, NS_SND_WELD, 80, TRUE)
		if(!do_after(user, NSR_PATCH_WELD_TIME, W, DO_REPAIR_CONSTRUCT) || P.plate != NSR_PLATE_FITTED || !torch.remove_fuel(NSR_PATCH_FUEL, user))
			return TRUE
		W.restore_health(W.get_max_health(), skip_can_restore_check = TRUE)
		P.plate = NSR_PLATE_WELDED
		P.level = NSR_LEAK_NONE
		H.update_visual(P)
		to_chat(user, SPAN_NOTICE(nsr_tr("The patch is welded. The leak has stopped.", "Заплата приварена. Течь остановлена.")))
		return TRUE
	return FALSE

/// Строчка осмотра у стен обшивки.
/proc/nsr_hull_examine(turf/T, mob/user)
	var/datum/ns13_hull/H = GLOB.nsr_hull
	var/datum/ns13_hull_point/P = H?.points[T]
	if(!P)
		return
	nsr_lang_for(user)
	var/percent = round(P.damage_fraction() * 100)
	to_chat(user, SPAN_NOTICE(nsr_tr("This is the outer hull, damage [percent]%.", "Это наружная обшивка, повреждение [percent]%.")))
	if(P.level)
		to_chat(user, SPAN_WARNING(nsr_tr("It leaks! A steel sheet, then a welder.", "Она течёт! Лист стали, затем сварка.")))

// ---------------------------------------------------------------- вид течи
/obj/effect/ns13_leak
	name = "hull leak"
	desc = "Sea water forcing its way through the hull."
	icon = 'icons/obj/submarine_leak.dmi'
	icon_state = "drip"
	anchored = TRUE
	simulated = FALSE
	layer = ABOVE_HUMAN_LAYER
	var/datum/ns13_hull_point/point

/obj/effect/ns13_leak/New(newloc, datum/ns13_hull_point/P)
	point = P
	..(newloc)

/obj/effect/ns13_leak/Destroy()
	if(point?.visual == src)
		point.visual = null
	point = null
	. = ..()

/// Спрайт прижат к стене: сдвиг в её сторону.
/obj/effect/ns13_leak/proc/show_state(state, side, level)
	icon_state = state
	set_dir(side)
	pixel_x = side == EAST ? 8 : (side == WEST ? -8 : 0)
	pixel_y = side == NORTH ? 8 : (side == SOUTH ? -8 : 0)
	name = (state == "welded") ? "welded patch" : (state == "plate" ? "unwelded patch" : "hull leak")

/obj/effect/ns13_leak/examine(mob/user, distance)
	. = ..()
	switch(icon_state)
		if("welded")
			nsr_examine_ru(user, "Приваренная заплата.")
		if("plate")
			nsr_examine_ru(user, "Лист прижат к течи, но не приварен: щёлкните по стене сварочным аппаратом.")
		else
			nsr_examine_ru(user, "Забортная вода пробивается сквозь обшивку. Стену закрывают листом стали и сваркой, окно стеклом и сваркой.")

// ---------------------------------------------------------------- удары
/// Повредить клетку обшивки до доли fraction (1 разрушает). Хуже, чем было, а не лучше.
/proc/nsr_hull_hit(datum/ns13_hull_point/P, fraction)
	var/turf/T = P.turf
	if(istype(T, /turf/simulated/wall))
		var/turf/simulated/wall/W = T
		if(fraction >= 1)
			W.kill_health()
		else
			W.set_health(min(W.get_current_health(), round(W.get_max_health() * (1 - fraction))))
	else
		for(var/obj/structure/window/G in T)
			if(!G.is_fulltile())
				continue
			if(fraction >= 1)
				G.shatter()
			else
				G.set_health(min(G.get_current_health(), round(G.get_max_health() * (1 - fraction))))
			break
	playsound(T, pick(NS_SND_HULL_CREAKS), 80)

/// Удар о скалу бьёт по обшивке той оконечности, которой шли: нос на востоке карты, корма на западе.
/proc/nsr_hull_crash(astern, impact)
	var/datum/ns13_hull/H = nsr_hull()
	if(!H)
		return
	var/edge = astern ? world.maxx : 0
	for(var/turf/T as anything in H.points)
		edge = astern ? min(edge, T.x) : max(edge, T.x)
	var/list/near_end = list()
	for(var/turf/T as anything in H.points)
		var/datum/ns13_hull_point/P = H.points[T]
		if(P.inner && abs(T.x - edge) <= NSR_CRASH_END_DEPTH)
			near_end += P
	var/count = impact >= NSR_CRASH_FULL ? 3 : 2
	for(var/i = 1 to min(count, length(near_end)))
		var/datum/ns13_hull_point/P = pick(near_end)
		near_end -= P
		nsr_hull_hit(P, min(NSR_LEAK_AT_DRIP + impact * NSR_CRASH_DAMAGE + rand() * 0.1, 0.95))

// ---------------------------------------------------------------- проверка администратором (пока нет левиафана)
/client/proc/nsr_hit_hull()
	set name = "NS-13 Hit Hull"
	set category = "Fun"

	if(!check_rights(R_FUN))
		return
	var/datum/ns13_hull/H = nsr_hull()
	if(!H)
		to_chat(src, SPAN_WARNING("NS-13: нет подлодки / no submarine."))
		return
	var/choice = input(src, "Удар по обшивке / Hit the hull", "NS-13") as null|anything in list("Капель / Drip", "Струя / Stream", "Поток / Torrent", "Дыра / Breach")
	if(!choice)
		return
	var/fraction = 1
	switch(choice)
		if("Капель / Drip")
			fraction = NSR_LEAK_AT_DRIP + 0.05
		if("Струя / Stream")
			fraction = NSR_LEAK_AT_STREAM + 0.02
		if("Поток / Torrent")
			fraction = NSR_LEAK_AT_TORRENT + 0.03
	var/turf/here = get_turf(mob)
	var/datum/ns13_hull_point/best
	var/best_dist = NSR_ADMIN_HIT_RANGE + 1
	var/list/any = list()
	for(var/turf/T as anything in H.points)
		var/datum/ns13_hull_point/P = H.points[T]
		if(!P.inner)
			continue
		any += P
		if(here && T.z == here.z && get_dist(here, T) < best_dist)
			best = P
			best_dist = get_dist(here, T)
	if(!best && length(any))
		best = pick(any)
	if(!best)
		return
	nsr_hull_hit(best, fraction)
	var/area/A = get_area(best.inner)
	log_and_message_admins("hit the NS-13 hull ([choice]) at [A] ([best.turf.x],[best.turf.y])", mob, best.turf)

// ---------------------------------------------------------------- вода и корпус
/// Стоковая вода за борт не разливается: иначе заполняла бы всё море объектами.
/turf/space/ns13_sea/CanFluidPass(coming_from)
	return FALSE
