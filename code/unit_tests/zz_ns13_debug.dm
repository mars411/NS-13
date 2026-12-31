/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev109 rocks"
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

/datum/unit_test/zz_ns13_debug/proc/state(tag)
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	log_unit_test("NS13DBG [tag]: at [S.x],[S.y] pos=[S.position[1]],[S.position[2]] way=[round(S.way, 0.01)] tg=[S.telegraph] noise=[round(S.noise())] crash=[S.last_crash]")

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/computer/ship/ns13_sonar/C = locate() in world
	C.sync_linked()
	var/charted = 0
	for(var/key in S.rocks)
		if(S.rocks[key])
			charted++
	log_unit_test("NS13DBG rocks=[length(S.rocks)] charted=[charted] marks=[length(S.marks)]")
	C.active = TRUE
	C.send_ping()
	var/rings = 0
	var/bounced = 0
	for(var/obj/effect/ns13_sonar_ring/R in world)
		rings++
		if(R.bounces)
			bounced++
	charted = 0
	for(var/key in S.rocks)
		if(S.rocks[key])
			charted++
			log_unit_test("NS13DBG seen rock [key]")
	log_unit_test("NS13DBG rings=[rings] bounced=[bounced] charted=[charted]")
	var/list/data = C.build_ui_data(null)
	for(var/list/row in data["rows"])
		log_unit_test("NS13DBG row: [row["label"]] | [row["text"]]")
	C.active = FALSE
	sleep(9 SECONDS)
	rings = 0
	for(var/obj/effect/ns13_sonar_ring/R in world)
		rings++
	log_unit_test("NS13DBG rings left=[rings]")
	var/mob/living/carbon/human/H = new(get_turf(C))
	// Перед скалой (14,8): носом на восток, полным ходом.
	S.forceMove(locate(13, 8, S.z))
	S.position[1] = 0.25
	S.position[2] = 0
	S.set_course(90)
	S.heading = 90
	S.telegraph = 3
	S.way = 1
	var/obj/machinery/power/submarine_turbine_generator/G = S.find_turbine()
	for(var/i in 1 to 8)
		G.shaft_energy = 0.5 * NST_SHAFT_INERTIA * (7500 / NST_RPM_PER_RADS) ** 2
		sleep(1 SECOND)
	state("after crash")
	log_unit_test("NS13DBG human weakened=[H.weakened]")
	S.telegraph = -1
	for(var/i in 1 to 25)
		G.shaft_energy = 0.5 * NST_SHAFT_INERTIA * (7500 / NST_RPM_PER_RADS) ** 2
		sleep(1 SECOND)
	state("astern 25s")
	S.telegraph = 0
	var/obj/machinery/computer/ship/ns13_helm/Q = locate() in world
	Q.sync_linked()
	data = Q.build_ui_data(null)
	for(var/list/row in data["rows"])
		log_unit_test("NS13DBG helm row: [row["label"]] | [row["text"]]")
	qdel(H)
	finished = 1
