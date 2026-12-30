/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev103 b"
	async = 1
	var/started = 0
	var/z = 0
	var/done_checks = 0
	var/list/probes = list()

/// Реальная проходимость: волна из коридора по настоящей плотности турфов и объектов карты.
/datum/unit_test/zz_ns13_debug/proc/open_turf(turf/T)
	if(!T || T.density)
		return 0
	if(!findtext("[T.loc.type]", "/area/ns13/"))
		return 0
	for(var/obj/O in T)
		if(!O.density || istype(O, /obj/machinery/door) || istype(O, /obj/structure/railing))
			continue
		return 0
	return 1

/datum/unit_test/zz_ns13_debug/proc/rail_blocks(turf/A, turf/B, d)
	for(var/obj/structure/railing/R in A)
		if(R.density && R.dir == d)
			return 1
	for(var/obj/structure/railing/R in B)
		if(R.density && R.dir == turn(d, 180))
			return 1
	return 0

/datum/unit_test/zz_ns13_debug/start_test()
	started = world.time
	for(var/obj/structure/railing/ns13_podium/R in world)
		z = R.z
		break
	for(var/obj/structure/closet/emcloset/C in world)
		if(C.z != z)
			continue
		var/turf/here = get_turf(C)
		var/mob/living/carbon/human/H = new(here)
		C.open(H)
		var/list/got = list()
		for(var/obj/item/I in here)
			got += "[I.type]"
		log_unit_test("NS13DBG emcloset [C.type] at [C.x],[C.y] has_suit=[locate(/obj/item/clothing/suit/space) in here ? 1 : 0] items=[length(got)]")
		qdel(H)
	for(var/obj/structure/bookcase/ns13/B in world)
		var/turf/at = get_turf(B)
		log_unit_test("NS13DBG bookcase [B.x],[B.y] books=[length(B.contents)]")
		var/mob/living/carbon/human/H = new(at)
		for(var/obj/item/book/ns13/K in B)
			K.attack_self(H)
			log_unit_test("NS13DBG book [K.name] dat=[length(K.dat)] ru=[length(K.text_ru)] en=[length(K.text_en)] icon=[K.icon_state]")
		qdel(H)
	for(var/obj/machinery/fabricator/F in SSmachines.machinery)
		if(F.z == z)
			log_unit_test("NS13DBG fabricator [F.x],[F.y] stat=[F.stat]")
	for(var/obj/machinery/computer/modular/preset/engineering/M in SSmachines.machinery)
		log_unit_test("NS13DBG computer [M.x],[M.y] stat=[M.stat] dir=[M.dir]")
	for(var/obj/machinery/power/port_gen/pacman/G in SSmachines.machinery)
		log_unit_test("NS13DBG generator [G.x],[G.y] connected=[G.powernet ? 1 : 0]")

	for(var/obj/machinery/disposal/U in SSmachines.machinery)
		if(U.z != z)
			continue
		var/obj/item/crowbar/P = new(U)
		P.name = "probe [U.x],[U.y]"
		probes += P
		U.flush = 1
		log_unit_test("NS13DBG disposal [U.x],[U.y] type=[U.type] trunk=[U.trunk ? 1 : 0] mode=[U.mode] powered=[U.is_powered()]")
	for(var/obj/structure/disposaloutlet/OU in world)
		if(OU.z == z)
			log_unit_test("NS13DBG outlet [OU.x],[OU.y] dir=[OU.dir]")

	// волна
	var/turf/start = locate(75, 22, z)
	var/list/seen = list()
	seen[start] = 1
	var/list/todo = list(start)
	var/i = 0
	while(i < length(todo))
		i++
		var/turf/A = todo[i]
		for(var/d in GLOB.cardinal)
			var/turf/B = get_step(A, d)
			if(!B || seen[B] || !open_turf(B) || rail_blocks(A, B, d))
				continue
			seen[B] = 1
			todo += B
	log_unit_test("NS13DBG walk reached=[length(todo)]")
	var/cut = 0
	var/bad = 0
	for(var/x = 1 to world.maxx)
		for(var/y = 1 to world.maxy)
			var/turf/T = locate(x, y, z)
			var/a = "[T.loc.type]"
			if(!findtext(a, "/area/ns13/") || findtext(a, "ballast"))
				continue
			if(!seen[T] && open_turf(T) && istype(T, /turf/simulated/floor))
				cut++
				if(cut <= 40)
					log_unit_test("NS13DBG cut [x],[y] [a] [T.type]")
			for(var/obj/O in T)
				if(!O.density || istype(O, /obj/machinery/door) || istype(O, /obj/structure/railing) || istype(O, /obj/structure/window) || istype(O, /obj/structure/grille) || istype(O, /obj/structure/wall_frame))
					continue
				var/ok = 0
				for(var/d in GLOB.cardinal)
					var/turf/N = get_step(T, d)
					if(seen[N])
						ok = 1
				if(!ok)
					bad++
					if(bad <= 40)
						log_unit_test("NS13DBG unreachable [O.type] at [x],[y]")
	log_unit_test("NS13DBG walk cut=[cut] unreachable=[bad]")

	for(var/px = 96 to 100)
		var/turf/simulated/PT = locate(px, 22, z)
		var/datum/gas_mixture/air = PT.return_air()
		log_unit_test("NS13DBG air [px],22 [PT.type] density=[PT.density] pressure=[air?.return_pressure()] temp=[air?.temperature] zone=[PT.zone ? 1 : 0]")

	// перелезание через перила подиума туда и обратно (по несколько попыток: тестовый человек может отключаться сам)
	for(var/obj/structure/railing/ns13_podium/R in world)
		if(R.y == 23 || R.y == 22)
			spawn(0)
				for(var/back = 0 to 1)
					var/turf/from = back ? get_step(R, R.dir) : get_turf(R)
					var/mob/living/carbon/human/H = new(from)
					spawn(0)	// тестовый человек без игрока засыпает сам и срывает перелезание
						while(H && !QDELETED(H))
							H.sleeping = 0
							H.set_stat(CONSCIOUS)
							sleep(1)
					var/before = "[H.x],[H.y]"
					var/state = "stat=[H.stat] incap=[H.incapacitated()] can=[R.can_climb(H)]"
					sleep(0)
					state += " stat_waited=[H.stat] losebreath=[H.losebreath] oxy=[H.getOxyLoss()] paralysis=[H.paralysis] sleeping=[H.sleeping]"
					var/result = R.do_climb(H)
					log_unit_test("NS13DBG climb [back ? "back" : "out"] y=[R.y] [before] -> [H.x],[H.y] [state] result=[result] stat_after=[H.stat] incap_after=[H.incapacitated()]")
					qdel(H)
	// поручень мостков перед кончиком носа: перелезть с него обратно на подиум
	for(var/obj/structure/railing/C in world)
		if(C.x == 100 && C.z == z && (C.y == 22 || C.y == 23))
			spawn(200)	// позже остальных: иначе тестовый человек из прошлой пробы стоит на клетке, куда перелезаем
				var/mob/living/carbon/human/H = new(get_turf(C))
				var/obj/structure/railing/ns13_podium/R = locate() in locate(99, C.y, C.z)
				var/before = "[H.x],[H.y]"
				var/state = "can=[C.can_climb(H)] sees_podium_rail=[H.Adjacent(R)]"
				var/result = C.do_climb(H)
				log_unit_test("NS13DBG climb catwalkrail y=[C.y] dir=[C.dir] [before] -> [H.x],[H.y] [state] result=[result]")
				qdel(H)
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(world.time < started + 700)
		return 0
	if(!done_checks)
		done_checks = 1
		for(var/obj/item/P in probes)
			var/turf/at = get_turf(P)
			log_unit_test("NS13DBG [P.name] now at [at?.x],[at?.y] in=[P.loc?.type]")
		for(var/obj/machinery/disposal/U in SSmachines.machinery)
			if(U.z == z)
				log_unit_test("NS13DBG disposal after [U.x],[U.y] mode=[U.mode] flush=[U.flush] pressure=[U.air_contents?.return_pressure()]")
		for(var/obj/structure/bed/chair/ns13_bench/bow/BW in world)
			log_unit_test("NS13DBG bowbench [BW.x],[BW.y] [BW.icon_state] dir=[BW.dir]")
		for(var/obj/structure/railing/ns13_podium/R in world)
			log_unit_test("NS13DBG rail [R.x],[R.y] [R.icon_state] dir=[R.dir]")
		for(var/y = 31, y >= 14, y--)
			var/row = ""
			for(var/x = 90 to 101)
				var/turf/T = locate(x, y, z)
				row += istype(T, /turf/simulated/floor) ? "[round(T.get_lumcount() * 9)]" : "-"
			log_unit_test("NS13DBG bowmap [y] [row]")
		var/list/spots = list(\
			"bow_floor" = list(90, 95, 14, 31), "podium" = list(95, 99, 21, 24), "catwalk_front" = list(100, 100, 20, 25),\
			"corridor" = list(66, 80, 22, 22), "control" = list(54, 59, 18, 26), "tech_north" = list(50, 80, 31, 31))
		for(var/key in spots)
			var/list/r = spots[key]
			var/total = 0
			var/n = 0
			var/low = 10
			for(var/x = r[1] to r[2])
				for(var/y = r[3] to r[4])
					var/turf/T = locate(x, y, z)
					if(!istype(T, /turf/simulated/floor))
						continue
					var/l = T.get_lumcount()
					total += l
					n++
					low = min(low, l)
			log_unit_test("NS13DBG light [key] avg=[n ? total / n : 0] min=[low] n=[n]")
	pass("done")
	return 1
