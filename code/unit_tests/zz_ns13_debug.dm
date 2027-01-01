/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev112 sync lamp"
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

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/machinery/power/submarine_turbine_generator/G = GLOB.submarine_turbines[1]
	G.find_parts()
	var/obj/structure/turbine_part/lamp/sync/lamp = locate() in world
	sleep(5 SECONDS)
	G.governor_on = FALSE
	G.shaft_energy = 1
	var/r = G.shaft_rpm()
	G.shaft_energy *= (G.grid_ref_rpm() / r) ** 2
	sleep(3 SECONDS)
	G.rpm = G.grid_ref_rpm()
	G.sync_phase = 0
	G.sync_slip = 0
	G.sync_phase_time = world.time
	lamp.refresh()
	log_unit_test("NS13DBG ready: lamp=[lamp.icon_state] ready=[G.sync_ready()] brk=[G.breaker_closed] powernet=[G.powernet ? 1 : 0]")
	G.shaft_energy *= (G.grid_ref_rpm() / G.shaft_rpm()) ** 2
	G.rpm = G.shaft_rpm()
	G.sync_phase = 0
	G.sync_slip = 0
	G.sync_phase_time = world.time
	G.try_close_breaker(null)
	lamp.refresh()
	log_unit_test("NS13DBG closed: lamp=[lamp.icon_state] brk=[G.breaker_closed]")
	sleep(6 SECONDS)
	log_unit_test("NS13DBG 6s later without manual refresh: lamp=[lamp.icon_state] brk=[G.breaker_closed] kW=[round(G.last_output / 1000, 0.1)]")
	G.open_breaker("MANUAL")
	sleep(6 SECONDS)
	log_unit_test("NS13DBG opened 6s: lamp=[lamp.icon_state] brk=[G.breaker_closed] phase=[round(G.sync_phase_now())] rpm=[round(G.rpm)]")
	finished = 1
