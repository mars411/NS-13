/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev106 turbine"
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
	log_unit_test("NS13DBG gen [G.x],[G.y] parts=[G.find_parts()] powernet=[G.powernet ? 1 : 0] nodes=[length(G.powernet?.nodes)]")
	for(var/obj/machinery/power/submarine_load_bank/L in world)
		log_unit_test("NS13DBG loadbank [L.x],[L.y] samenet=[L.powernet == G.powernet ? 1 : 0]")
	var/list/sections = G.get_sections()
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in sections)
		log_unit_test("NS13DBG section [S.x],[S.y] dir=[S.dir] in=[S.node1?.type] [S.node1?.x],[S.node1?.y] out=[S.node2?.type] [S.node2?.x],[S.node2?.y]")
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/hp = G.hp
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/lp1 = G.lp1
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/lp2 = G.lp2
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = GLOB.submarine_condensers[1]
	log_unit_test("NS13DBG nets hp-lp1=[hp.network2 == lp1.network1] lp1-lp2=[lp1.network2 == lp2.network1] lp2-cond=[lp2.network2 == C.network1]")
	for(var/obj/machinery/atmospherics/binary/submarine_bypass_valve/B in world)
		log_unit_test("NS13DBG bypass in=[B.network1 == hp.network1] out=[B.network2 == C.network1]")
	for(var/obj/machinery/atmospherics/binary/submarine_relief_valve/R in world)
		log_unit_test("NS13DBG relief in=[R.network1 == hp.network1] out=[R.network2 == C.network1]")
	for(var/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port/P in world)
		log_unit_test("NS13DBG steamport net=[P.air_contents ? 1 : 0] [P.x],[P.y] same=[P.network == hp.network1]")
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		P.speed = 100
		P.spin = 100
	G.admission = 100
	var/start = G.shaft_rpm()
	for(var/i in 1 to 30)
		hp.air1.adjust_gas_temp(GAS_STEAM, 150, 600)
		hp.network1.update = 1
		sleep(1 SECOND)
		if(!(i % 10))
			log_unit_test("NS13DBG t=[i] rpm=[round(G.shaft_rpm())] admission=[G.admission] hp_in=[round(hp.air1.return_pressure())] cond=[round(C.air1.return_pressure())] shaft=[GLOB.submarine_shaft_state]")
	log_unit_test("NS13DBG rpm from [round(start)] to [round(G.shaft_rpm())]")
	finished = 1
