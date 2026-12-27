/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: machines and windows"
	async = 1
	var/started = 0

/datum/unit_test/zz_ns13_debug/proc/dump(tag)
	for(var/obj/machinery/computer/power_monitor/ns13/C in SSmachines.machinery)
		log_unit_test("NS13DBG [tag] console [C.x],[C.y],[C.z] stat=[C.stat] powered=[C.is_powered()] module=[C.power_monitor] sensors=[length(C.power_monitor?.grid_sensors)]")
		log_unit_test("NS13DBG [tag] data=[json_encode(C.build_ui_data())]")

/datum/unit_test/zz_ns13_debug/start_test()
	started = world.time
	dump("start")
	var/list/seen = list()
	for(var/obj/machinery/M in SSmachines.machinery)
		var/t = "[M.type]"
		if(!findtext(t, "submarine") && !findtext(t, "ns13"))
			continue
		if(M.type in seen)
			continue
		seen += M.type
		var/turf/place = null
		for(var/d in GLOB.cardinal)
			var/turf/T = get_step(M, d)
			if(T && !T.density)
				var/blocked = FALSE
				for(var/atom/movable/A in T)
					if(A.density)
						blocked = TRUE
				if(!blocked)
					place = T
					break
		if(!place)
			log_unit_test("NS13DBG NOACCESS [t] at [M.x],[M.y]")
			continue
		var/mob/living/carbon/human/H = new(place)
		log_unit_test("NS13DBG click [t] at [M.x],[M.y] stat=[M.stat] topic=[M.CanUseTopic(H, M.DefaultTopicState())]")
		M.attack_hand(H)
		M.ui_interact(H)
		qdel(H)
	log_unit_test("NS13DBG types=[length(seen)]")
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(world.time - started < 1200)
		return 0
	dump("later")
	pass("done")
	return 1
