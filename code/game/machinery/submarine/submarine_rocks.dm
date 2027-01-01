// ============================================================================
// СКАЛЫ НА КАРТЕ ОКЕАНА (ревизия 109).
// Сквозь скалу (и атолл) не проплыть, в неё можно врезаться. На карте скалы нет,
// пока её не нащупает активный пинг; волна сонара за скалу не проходит и отражается.
// Решения автора 30.12 и 31.12. Где стоят скалы и что бывает при ударе: предложение ассистента.
// Повреждения корпуса от удара придут вместе с пробоинами (этап C).
// ============================================================================

/obj/overmap/ns13_mark/rock
	name = "rocks"
	name_ru = "скалы"
	desc = "Solid rock rising from the seabed."
	icon_state = "rock1"
	color = "#9a8d7e"

/// Клетки скал: x, y.
/obj/overmap/visitable/ship/ns13/proc/make_rocks()
	var/list/cells = list(
		list(14, 7), list(14, 8), list(14, 9), list(15, 9), list(15, 10),
		list(7, 14), list(8, 14), list(9, 14), list(9, 15), list(10, 15),
		list(19, 13), list(20, 13), list(20, 14), list(21, 14),
		list(16, 18), list(17, 18), list(17, 19),
		list(23, 22), list(23, 23), list(24, 23),
		list(4, 19), list(5, 19), list(5, 20),
		list(20, 5), list(20, 6), list(21, 6))
	for(var/list/cell in cells)
		rocks["[cell[1]]:[cell[2]]"] = null

/obj/overmap/visitable/ship/ns13/proc/solid(tx, ty)
	return "[tx]:[ty]" in rocks

/// Наносит скалу на карту, если её там ещё нет. TRUE, если это новая находка.
/obj/overmap/visitable/ship/ns13/proc/chart_rock(tx, ty)
	var/key = "[tx]:[ty]"
	if(rocks[key])
		return FALSE
	var/turf/T = locate(tx, ty, GLOB.using_map.overmap_z)
	if(!T)
		return FALSE
	var/obj/overmap/ns13_mark/rock/R = new(T)
	R.icon_state = "rock[(tx + ty) % 2 + 1]"
	rocks[key] = R
	return TRUE

/// Доходит ли прямой луч от лодки до клетки: скала по дороге его не пускает.
/obj/overmap/visitable/ship/ns13/proc/echo_reaches(tx, ty)
	var/dx = tx - x
	var/dy = ty - y
	var/steps = max(1, round(sqrt(dx ** 2 + dy ** 2) * 8))
	for(var/i in 1 to steps)
		var/cx = floor(x + dx * i / steps + 0.5)
		var/cy = floor(y + dy * i / steps + 0.5)
		if(cx == tx && cy == ty)
			return TRUE
		if(solid(cx, cy))
			return FALSE
	return TRUE

/// Сколько клеток волна идёт по пеленгу, пока не упрётся в скалу. reach, если не упёрлась.
/obj/overmap/visitable/ship/ns13/proc/wave_reach(bearing, reach)
	var/dx = sin(bearing)
	var/dy = cos(bearing)
	for(var/away = 0.5, away <= reach, away += 0.25)
		if(solid(floor(x + dx * away + 0.5), floor(y + dy * away + 0.5)))
			return away
	return reach

// ---------------------------------------------------------------- удар
/obj/overmap/visitable/ship/ns13/process_movement()
	if(halted || !is_moving())
		return
	// Проверяется та оконечность, которой лодка идёт вперёд: нос, а на заднем ходу корма.
	var/astern = way < 0 ? -1 : 1
	var/px = x + (position[1] + speed[1] * (2 SECONDS)) / 2 + sin(heading) * astern * NSR_HULL_REACH
	var/py = y + (position[2] + speed[2] * (2 SECONDS)) / 2 + cos(heading) * astern * NSR_HULL_REACH
	if(solid(floor(px + 0.5), floor(py + 0.5)))
		collide()
		return
	return ..()

/// Лодка встала о скалу: ход и телеграф на стоп, грохот, людей трясёт, быстрый удар валит с ног.
/obj/overmap/visitable/ship/ns13/proc/collide()
	var/impact = abs(way)
	var/astern = way < 0
	way = 0
	telegraph = 0
	speed[1] = 0
	speed[2] = 0
	last_crash = world.time
	add_noise(NSR_NOISE_CRASH + impact * (100 - NSR_NOISE_CRASH))
	update_sea()
	update_icon()
	var/hard = impact >= NSR_CRASH_HARD
	if(hard)
		nsr_hull_crash(astern, impact)
	for(var/mob/living/M in GLOB.alive_mobs)
		var/turf/T = get_turf(M)
		if(!T || !(T.z in map_z))
			continue
		nsr_lang_for(M)
		if(hard)
			to_chat(M, SPAN_DANGER(nsr_tr("The boat slams into rock!", "Лодка с грохотом врезается в скалу!")))
			shake_camera(M, 10, 2)
			if(!M.buckled)
				M.Weaken(2)
		else
			to_chat(M, SPAN_WARNING(nsr_tr("The hull grinds against rock and the boat stops.", "Корпус скрежещет о скалу, лодка встаёт.")))
			shake_camera(M, 4, 1)
		M.playsound_local(T, hard ? 'sound/effects/meteorimpact.ogg' : pick(NS_SND_HULL_CREAKS), 70)
