/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev112 condenser"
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
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/hp = G.hp
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = GLOB.submarine_condensers[1]
	var/obj/structure/turbine_part/lamp/sync/lamp = locate() in world
	log_unit_test("NS13DBG start cooling=[C.cooling] auto=[C.auto] pump=[GLOB.submarine_cooling_pumps[1].speed] gov=[G.governor_on] set=[G.governor_set] lamp=[lamp ? 1 : 0] find=[lamp?.find_unit() ? 1 : 0]")
	var/obj/machinery/submarine_cooling_pump/P = GLOB.submarine_cooling_pumps[1]
	P.speed = 100
	C.toggle_auto()
	G.governor_on = TRUE
	G.governor_set = 7500
	var/lit = ""
	for(var/i in 1 to 75)
		// реактор на номинале даёт около 50 моль пара в секунду
		hp.air1.adjust_gas_temp(GAS_STEAM, 50, 560)
		hp.network1.update = 1
		sleep(2 SECONDS)
		hp.air1.adjust_gas_temp(GAS_STEAM, 50, 560)
		lamp?.refresh()
		lit += lamp?.icon_state == "lamp_off" ? "." : "#"
		if(!(i % 3))
			log_unit_test("NS13DBG t=[i * 2] rpm=[round(G.shaft_rpm())] adm=[round(G.admission)] hp=[round(hp.air1.return_pressure() / 100, 0.1)] cond=[round(C.air1.return_pressure() / 100, 0.01)] cool=[round(C.cooling)] i=[round(C.auto_i)] flow=[round(C.last_flow)] sea=[round(C.sea_factor, 0.01)] stop=[G.stop_tripped] brk=[G.breaker_closed] kW=[round(G.last_output / 1000)] trip=[G.trip_reason]")
	log_unit_test("NS13DBG lamp [lit]")
	finished = 1
