/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev114"
	async = 1
	var/finished = 0

/datum/unit_test/zz_ns13_debug/start_test()
	spawn(0)
		run_all()
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(!finished)
		return 0
	pass("done")
	return 1

/datum/unit_test/zz_ns13_debug/proc/closed_count()
	var/n = 0
	for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
		if(S.density)
			n++
	return n

/datum/unit_test/zz_ns13_debug/proc/walls()
	var/n = 0
	for(var/turf/simulated/wall/W in world)
		n++
	return n

/datum/unit_test/zz_ns13_debug/proc/fill(list/turfs, depth, seconds)
	for(var/i = 1 to seconds * 2)
		for(var/turf/simulated/floor/T in turfs)
			var/have = T.get_fluid_depth()
			if(have < depth)
				T.add_fluid(depth - have)
		sleep(5)

/datum/unit_test/zz_ns13_debug/proc/run_all()
	sleep(8 SECONDS)
	var/datum/ns13_hull/H = GLOB.nsr_hull
	var/buttons = 0
	for(var/obj/machinery/ns13_shutter_button/B in world)
		buttons++
	var/obj/machinery/computer/ns13_shutters/desk = locate() in world
	log_unit_test("NS13DBG shutters=[length(GLOB.ns13_shutters)] buttons=[buttons] desk=[desk ? 1 : 0] inner=[length(H.inner_turfs)]")
	for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in nsr_shutters_sorted())
		var/hatch = (locate(/obj/machinery/door/submarine_hatch) in S.loc) ? "hatch" : ((locate(/obj/machinery/door/airlock) in S.loc) ? "airlock" : "none")
		log_unit_test("NS13DBG s[S.shutter_id] [S.x],[S.y] [hatch] works=[S.works()] closed=[S.density] place=[S.place_name()]")

	// все сразу с пульта
	var/n = 0
	for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
		n += S.command(TRUE)
	sleep(8 SECONDS)
	var/list/data = desk.build_ui_data()
	log_unit_test("NS13DBG close all: obeyed=[n] closed=[closed_count()] ui_buttons=[length(data["buttons"])] desk_on=[desk.inoperable() ? 0 : 1]")
	for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
		S.command(FALSE)
	sleep(4 SECONDS)
	log_unit_test("NS13DBG open all: closed=[closed_count()]")

	// кнопка и человек в проёме
	var/obj/machinery/door/blast/regular/ns13_shutter/first = nsr_shutters_sorted()[1]
	var/obj/machinery/ns13_shutter_button/near
	for(var/obj/machinery/ns13_shutter_button/B in world)
		if(B.shutter_id == first.shutter_id)
			near = B
			break
	var/mob/living/carbon/human/man = new(near.loc)
	man.teleop = man
	near.physical_attack_hand(man)
	sleep(6 SECONDS)
	log_unit_test("NS13DBG button close: closed=[first.density]")
	near.physical_attack_hand(man)
	sleep(4 SECONDS)
	log_unit_test("NS13DBG button open: closed=[first.density]")
	man.forceMove(first.loc)
	first.command(TRUE)
	sleep(6 SECONDS)
	log_unit_test("NS13DBG man in doorway: closed=[first.density]")
	qdel(man)

	// прорыв: люк под открытым затвором, потом закрытый затвор
	var/list/tested = list()
	for(var/with_shutter = 0 to 1)
		var/obj/machinery/door/blast/regular/ns13_shutter/S
		var/turf/wet
		var/turf/dry
		for(var/obj/machinery/door/blast/regular/ns13_shutter/Q as anything in nsr_shutters_sorted())
			if((Q in tested) || !(locate(/obj/machinery/door/submarine_hatch) in Q.loc))
				continue
			for(var/direction in GLOB.cardinal)
				var/turf/a = get_step(Q, direction)
				var/turf/b = get_step(Q, turn(direction, 180))
				if(istype(a, /turf/simulated/floor) && istype(b, /turf/simulated/floor) && !a.density && !b.density && get_area(a) != get_area(b))
					S = Q
					wet = a
					dry = b
					break
			if(S)
				break
		tested += S
		var/obj/machinery/door/submarine_hatch/hatch = locate() in S.loc
		if(with_shutter)
			S.command(TRUE)
			sleep(6 SECONDS)
		log_unit_test("NS13DBG flood s[S.shutter_id] shutter=[S.density] hatch=[hatch.density] from [get_area(wet)] to [get_area(dry)] barrier=[nsr_barrier(S.loc)]")
		var/list/turfs = list(wet)
		for(var/direction in GLOB.cardinal)
			var/turf/side = get_step(wet, direction)
			if(side != S.loc && istype(side, /turf/simulated/floor) && !side.density)
				turfs += side
		fill(turfs, 2300, 12)
		log_unit_test("NS13DBG  12s: wet=[wet.get_fluid_depth()] dry=[dry.get_fluid_depth()] shutter=[S.density] hatch=[hatch.density] stress=[length(H.stress)] walls=[walls()]")
		fill(turfs, 2300, 16)
		log_unit_test("NS13DBG  28s: wet=[wet.get_fluid_depth()] dry=[dry.get_fluid_depth()] shutter=[S.density] hatch=[hatch.density] stress=[length(H.stress)] walls=[walls()]")
		sleep(2 SECONDS)
		for(var/turf/simulated/floor/F in world)
			if(F.z == S.z && F.get_fluid_depth())
				F.remove_fluid(F.get_fluid_depth())
		sleep(4 SECONDS)

	// за бортом
	var/turf/outside
	for(var/turf/space/ns13_sea/T in world)
		if(nsr_outside_sea(T) && (T.z in H.hull_levels))
			outside = T
			break
	var/mob/living/carbon/human/bare = new(outside)
	bare.teleop = bare
	var/mob/living/carbon/human/suited = new(outside)
	suited.teleop = suited
	suited.equip_to_slot_or_del(new /obj/item/clothing/suit/space/ns13_diving(suited), slot_wear_suit)
	suited.equip_to_slot_or_del(new /obj/item/clothing/head/helmet/space/ns13_diving(suited), slot_head)
	sleep(10 SECONDS)
	log_unit_test("NS13DBG sea [outside.x],[outside.y] bare: at=[bare.loc == outside] brute=[bare.getBruteLoss()] suited: protected=[nsr_deep_protected(suited)] brute=[suited.getBruteLoss()]")
	for(var/obj/structure/closet/ns13_suit_locker/L in world)
		var/list/inside = list()
		for(var/obj/item/I in L)
			inside += "[I.type]"
		log_unit_test("NS13DBG locker [L.x],[L.y]: [english_list(inside)]")
	finished = 1
