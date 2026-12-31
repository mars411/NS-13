/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev108 sonar rings"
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

/datum/unit_test/zz_ns13_debug/proc/count_rings(tag)
	var/n = 0
	for(var/obj/effect/ns13_sonar_ring/R in world)
		n++
		log_unit_test("NS13DBG [tag] ring at [R.x],[R.y],[R.z] px=[R.pixel_x],[R.pixel_y] alpha=[R.alpha] gone=[QDELETED(R)]")
	log_unit_test("NS13DBG [tag] rings=[n]")

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/computer/ship/ns13_sonar/C = locate() in world
	C.sync_linked()
	log_unit_test("NS13DBG sub [S.x],[S.y],[S.z] px=[S.pixel_x],[S.pixel_y]")
	C.active = TRUE
	C.send_ping()
	count_rings("ping")
	sleep(7 SECONDS)
	count_rings("after 7s")
	for(var/obj/overmap/ns13_mark/M in S.marks)
		log_unit_test("NS13DBG mark [M.name] [M.x],[M.y] alpha=[M.alpha]")
	sleep(9 SECONDS)
	count_rings("auto")
	C.active = FALSE
	sleep(8 SECONDS)
	count_rings("off")
	finished = 1
