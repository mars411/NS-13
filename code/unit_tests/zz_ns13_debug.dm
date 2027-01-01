/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev112"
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

/datum/unit_test/zz_ns13_debug/proc/power(tag, obj/machinery/power/submarine_turbine_generator/G)
	var/datum/powernet/N = G.powernet
	var/list/smes = list()
	for(var/obj/machinery/power/smes/buildable/submarine_battery_array/B in world)
		smes += "[round(B.charge)]/[round(B.capacity)] out=[round(B.output_used)] in=[round(B.input_available)]"
	var/pac = 0
	var/pac_on = 0
	for(var/obj/machinery/power/port_gen/pacman/P in world)
		pac++
		if(P.active)
			pac_on++
	var/apc = 0
	for(var/obj/machinery/power/apc/A in world)
		apc += A.lastused_total
	log_unit_test("NS13DBG power [tag]: viewload=[round(N.viewload)] avail=[round(N.avail)] load=[round(N.load)] apc=[round(apc)] gen=[round(G.last_output)] batteries [smes.Join("; ")] pacman=[pac_on]/[pac]")

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/power/submarine_turbine_generator/G = GLOB.submarine_turbines[1]
	G.find_parts()
	var/obj/machinery/power/ns13_aux_motor/M = nsr_motor()
	var/obj/structure/turbine_part/lamp/sync/lamp = locate() in world
	var/obj/machinery/submarine_reactor_core/core0 = locate() in world
	sleep(10 SECONDS)
	log_unit_test("NS13DBG motor at [M?.x],[M?.y] net=[M?.powernet == G.powernet]")
	power("turbine off", G)
	M.enabled = TRUE
	S.telegraph = 3
	sleep(20 SECONDS)
	log_unit_test("NS13DBG motor drive=[M.drive] drawn=[M.drawn] icon=[M.icon_state] way=[S.way] sea=[S.sea_state] screw=[nsr_screw_load(G.rpm)] shaft=[GLOB.submarine_shaft_state] text=[M.state_text()]")
	power("motor on", G)
	S.telegraph = -1
	sleep(15 SECONDS)
	log_unit_test("NS13DBG astern drive=[M.drive] way=[S.way] sea=[S.sea_state]")
	S.telegraph = 0
	M.enabled = FALSE
	sleep(6 SECONDS)
	log_unit_test("NS13DBG motor stopped drive=[M.drive] drawn=[M.drawn] way=[S.way]")

	var/obj/machinery/atmospherics/binary/submarine_turbine_section/hp = G.hp
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = GLOB.submarine_condensers[1]
	var/obj/machinery/submarine_cooling_pump/P = GLOB.submarine_cooling_pumps[1]
	var/before = P.speed
	C.toggle_auto()
	log_unit_test("NS13DBG auto on: pump [before] -> [P.speed]")
	G.governor_on = TRUE
	G.governor_set = 7500
	var/lit = list()
	log_unit_test("NS13DBG desk powered=[lamp.desk_powered()] pressure0=[round(core0.primary_pressure, 0.1)]")
	for(var/i in 1 to 30)
		hp.air1.adjust_gas_temp(GAS_STEAM, 60, 560)
		hp.network1.update = 1
		var/rpm_now = G.shaft_rpm()
		if(rpm_now > 200 && !G.breaker_closed)
			G.shaft_energy *= ((G.grid_ref_rpm() + 5) / rpm_now) ** 2
		sleep(2 SECONDS)
		lamp.refresh()
		lit += "[G.breaker_closed ? "B" : "."][lamp.icon_state == "lamp_amber" ? "#" : (lamp.icon_state == "lamp_amber_blink" ? "*" : "-")]"
	log_unit_test("NS13DBG lamp [jointext(lit, " ")]")
	log_unit_test("NS13DBG rpm=[round(G.shaft_rpm())] brk=[G.breaker_closed] cond=[round(C.air1.return_pressure() / 100, 0.01)] cool=[round(C.cooling)]")
	power("turbine on", G)
	S.telegraph = 3
	sleep(10 SECONDS)
	hp.air1.adjust_gas_temp(GAS_STEAM, 300, 560)
	sleep(2 SECONDS)
	power("turbine on, full ahead", G)
	log_unit_test("NS13DBG screw=[round(nsr_screw_load(G.rpm))]")

	var/obj/machinery/submarine_reactor_core/core = locate() in world
	var/mob/living/carbon/human/H = new(get_step(core, SOUTH))
	H.teleop = H
	var/obj/item/wrench/W = new(H)
	H.put_in_active_hand(W)
	core.primary_pressure = 120
	log_unit_test("NS13DBG lid two=[core.two_circuit] pzr=[core.pressurizer ? 1 : 0] blocked=[nsr_casing_blocked(core, H)] section=[nsr_casing_blocked(core.sections[1], H)]")
	core.use_tool(W, H)
	sleep(6 SECONDS)
	log_unit_test("NS13DBG lid at 120 bar: open=[core.casing_open] pressure=[round(core.primary_pressure)]")
	var/holding = TRUE
	spawn(0)
		while(holding)
			core.primary_pressure = 1
			sleep(2)
	sleep(3)
	core.use_tool(W, H)
	sleep(6 SECONDS)
	holding = FALSE
	log_unit_test("NS13DBG lid at 1 bar: open=[core.casing_open] stat=[H.stat]")
	qdel(H)
	finished = 1
