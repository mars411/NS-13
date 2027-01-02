/*
	NS-13: ПРЕДЕЛЫ ДАВЛЕНИЯ ПЕРЕБОРОК (ревизия 114, идея автора 01.01.2027).

	Если по одну сторону двери, окна или стены вода намного выше, чем по другую, преграда начинает трещать, а через
	NSR_PRESSURE_HOLD не выдерживает: дверь вышибает, окно лопается, стена проламывается, и вода идёт дальше.
	Пределы: окно, обычная дверь, переборочный люк, стена, гермозатвор (самый крепкий). Борт сюда не входит: за ним
	море, его течи в submarine_hull.dm. Перепад упал, преграда держится дальше. Числа предложение ассистента:
	_submarine_defines.dm.
*/

/// Преграда в клетке: самая крепкая из того, что держит воду. null, если вода проходит.
/proc/nsr_barrier(turf/T)
	RETURN_TYPE(/atom)
	if(istype(T, /turf/simulated/wall))
		return T
	var/atom/strongest
	for(var/obj/machinery/door/D in T)
		if(!D.density || istype(D, /obj/machinery/door/window))
			continue
		if(!strongest || nsr_barrier_limit(D) > nsr_barrier_limit(strongest))
			strongest = D
	if(strongest)
		return strongest
	for(var/obj/structure/window/W in T)
		if(W.is_fulltile())
			return W

/// Какой перепад воды держит преграда.
/proc/nsr_barrier_limit(atom/B)
	if(istype(B, /turf/simulated/wall))
		return NSR_LIMIT_WALL
	if(istype(B, /obj/machinery/door/blast/regular/ns13_shutter))
		return NSR_LIMIT_SHUTTER
	if(istype(B, /obj/machinery/door/submarine_hatch))
		return NSR_LIMIT_HATCH
	if(istype(B, /obj/structure/window))
		return NSR_LIMIT_WINDOW
	return NSR_LIMIT_DOOR

/datum/ns13_hull
	/// Все клетки лодки, кроме воды балласта: по ним ищем перепад.
	var/list/inner_turfs = list()
	/// преграда -> сколько секунд её уже давит
	var/list/stress = list()

/datum/ns13_hull/proc/check_pressure(dt)
	var/list/pressed = list()	// преграда -> клетка с сухой стороны
	for(var/turf/T as anything in inner_turfs)
		if(!istype(T, /turf/simulated/floor))
			continue
		var/obj/fluid/F = locate() in T
		if(!F || F.fluid_amount < NSR_LIMIT_WINDOW)
			continue
		for(var/direction in GLOB.cardinal)
			var/turf/next = get_step(T, direction)
			var/atom/B = nsr_barrier(next)
			if(!B || pressed[B])
				continue
			var/turf/beyond = get_step(next, direction)
			if(!istype(beyond, /turf/simulated/floor) || istype(beyond, /turf/simulated/floor/beach))
				continue
			if(F.fluid_amount - beyond.get_fluid_depth() >= nsr_barrier_limit(B))
				pressed[B] = beyond
	for(var/atom/B as anything in stress.Copy())
		if(!pressed[B])
			stress -= B
	for(var/atom/B as anything in pressed)
		var/turf/dry = pressed[B]
		var/before = stress[B]
		stress[B] = before + dt
		if(stress[B] >= NSR_PRESSURE_HOLD)
			stress -= B
			nsr_give_way(B, dry)
		else if(!before || floor(stress[B] / 6) > floor(before / 6))
			dry.nsr_visible(SPAN_DANGER("\The [B] creaks and bulges under the weight of the water!"), SPAN_DANGER("[B] трещит и выгибается под напором воды!"))
			playsound(dry, pick(NS_SND_HULL_CREAKS), 80)

/// Преграда не выдержала.
/proc/nsr_give_way(atom/B, turf/dry)
	dry.nsr_visible(SPAN_DANGER("BANG! \The [B] gives way, water rushes through!"), SPAN_DANGER("БАХ! [B] не выдерживает, вода прорывается!"))
	playsound(dry, 'sound/effects/Explosion2.ogg', 80, TRUE)
	for(var/mob/living/M in range(4, dry))
		shake_camera(M, 5, 1)
		if(get_dist(M, dry) <= 1)
			M.Weaken(3)
	if(istype(B, /turf/simulated/wall))
		var/turf/simulated/wall/W = B
		W.dismantle_wall(TRUE)
	else if(istype(B, /obj/structure/window))
		var/obj/structure/window/pane = B
		pane.shatter()
	else if(istype(B, /obj/machinery/door/blast))
		var/obj/machinery/door/blast/shutter = B
		invoke_async(new Callback(shutter, TYPE_PROC_REF(/obj/machinery/door/blast, force_open)))
	else
		var/obj/machinery/door/D = B
		if(istype(D, /obj/machinery/door/airlock))
			var/obj/machinery/door/airlock/lock = D
			lock.locked = FALSE
			lock.welded = null
			lock.autoclose = FALSE
		invoke_async(new Callback(D, TYPE_PROC_REF(/obj/machinery/door, open), 1))
