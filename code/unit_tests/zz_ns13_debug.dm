/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev105"
	async = 1
	var/finished = 0
	var/z = 0
	var/list/probes = list()

/datum/unit_test/zz_ns13_debug/start_test()
	spawn(0)
		run_all()
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(!finished)
		return 0
	pass("done")
	return 1

/datum/unit_test/zz_ns13_debug/proc/shaft_report(tag)
	var/list/got = list()
	for(var/obj/structure/submarine_shaft/P in GLOB.submarine_shaft_parts)
		var/key = "[P.after_clutch ? "aft" : "fwd"] [P.icon_state]"
		got[key] = got[key] + 1
	var/list/out = list()
	for(var/key in got)
		out += "[key]x[got[key]]"
	log_unit_test("NS13DBG shaft [tag]: [jointext(out, ", ")] state=[GLOB.submarine_shaft_state]")

/datum/unit_test/zz_ns13_debug/proc/run_all()
	for(var/obj/structure/railing/ns13_podium/R in world)
		z = R.z
		break
	for(var/obj/structure/railing/ns13_podium/R in world)
		z = R.z
		break
	// ---- вал и винт
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/power/submarine_turbine_generator/G = GLOB.submarine_turbines[1]
	log_unit_test("NS13DBG ship=[S ? 1 : 0] turbine=[G ? 1 : 0] parts=[length(GLOB.submarine_shaft_parts)]")
	shaft_report("stopped")
	for(var/step in list(list(2000, 0), list(2000, 1), list(7500, 1), list(7500, -1), list(0, 1)))
		if(S)
			S.telegraph = step[2]
		for(var/i in 1 to 5)
			G.shaft_energy = 0.5 * NST_SHAFT_INERTIA * (step[1] / NST_RPM_PER_RADS) ** 2
			sleep(1 SECOND)
		shaft_report("rpm=[step[1]] telegraph=[step[2]]")
	G.shaft_energy = 0
	if(S)
		S.telegraph = 0
	finished = 1
