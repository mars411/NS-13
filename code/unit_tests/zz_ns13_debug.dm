/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev107 sonar"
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

/datum/unit_test/zz_ns13_debug/proc/dump(tag, obj/machinery/computer/ship/ns13_sonar/C)
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	log_unit_test("NS13DBG [tag]: noise=[round(S.noise(), 0.1)] turbine=[round(S.turbine_noise(), 0.1)] spike=[round(S.spike_noise(), 0.1)] marks=[length(S.marks)] active=[C.active]")
	var/list/data = C.build_ui_data(null)
	for(var/list/row in data["rows"])
		log_unit_test("NS13DBG [tag] row: [row["label"]] | [row["text"]] | [row["cls"]]")

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/computer/ship/ns13_sonar/C = locate() in world
	C.sync_linked()
	log_unit_test("NS13DBG console [C.x],[C.y],[C.z] linked=[C.linked == S] inoperable=[C.inoperable()] contacts=[length(S.contacts)] sub=[S.x],[S.y]")
	dump("start passive", C)
	C.active = TRUE
	C.send_ping()
	dump("first ping", C)
	var/first = C.last_ping
	sleep(13 SECONDS)
	log_unit_test("NS13DBG auto ping again=[C.last_ping > first] noise=[round(S.noise())]")
	C.active = FALSE
	sleep(25 SECONDS)
	dump("passive after 25s", C)
	var/turf/far = locate(2, 2, C.z)
	explosion(far, 2, adminlog = 0)
	sleep(1 SECOND)
	log_unit_test("NS13DBG after real explosion range 2: spike=[round(S.spike_noise())]")
	nsr_noise_explosion(get_turf(C), 10)
	dump("big blast", C)
	sleep(35 SECONDS)
	var/obj/machinery/power/submarine_turbine_generator/G = S.find_turbine()
	for(var/rpm in list(3000, 7500, 10000))
		for(var/i in 1 to 10)
			G.shaft_energy = 0.5 * NST_SHAFT_INERTIA * (rpm / NST_RPM_PER_RADS) ** 2
			sleep(1 SECOND)
		log_unit_test("NS13DBG rpm=[round(G.shaft_rpm())] vib=[round(G.vibration, 0.1)] noise=[round(S.noise())]")
	dump("loud passive", C)
	var/obj/machinery/computer/ship/ns13_helm/H = locate() in world
	H.sync_linked()
	var/list/data = H.build_ui_data(null)
	for(var/list/row in data["rows"])
		log_unit_test("NS13DBG helm row: [row["label"]] | [row["text"]]")
	finished = 1
