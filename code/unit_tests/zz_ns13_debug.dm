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
	// ---- перила подиума
	for(var/obj/structure/railing/ns13_podium/R in world)
		var/icon/I = icon(R.icon)
		log_unit_test("NS13DBG rail [R.x],[R.y] state=[R.icon_state] dir=[R.dir] density=[R.density] color=[R.color] overlays=[length(R.overlays)] exists=[(R.icon_state in icon_states(I)) ? 1 : 0]")
	for(var/obj/structure/railing/ns13_podium/R in world)
		if(R.x == 99 && R.y == 22)
			var/mob/living/carbon/human/H = new(get_turf(R))
			var/result = R.do_climb(H)
			log_unit_test("NS13DBG climb podium east -> [H.x],[H.y] result=[result]")
			qdel(H)
	// ---- урны
	for(var/obj/machinery/disposal/U as anything in MACHINES_OF(/obj/machinery/disposal))
		if(U.z != z)
			continue
		var/obj/item/crowbar/P = new(U)
		P.name = "probe [U.x],[U.y]"
		probes += P
		U.flush = 1
		log_unit_test("NS13DBG disposal [U.x],[U.y] trunk=[U.trunk ? 1 : 0] powered=[U.is_powered()]")
	// ---- иллюминаторы на корме
	for(var/yy in list(20, 21, 23, 24))
		var/turf/T = locate(6, yy, z)
		var/turf/inner = locate(7, yy, z)
		var/datum/gas_mixture/air = inner.return_air()
		log_unit_test("NS13DBG stern [yy] turf=[T.type] window=[locate(/obj/structure/window) in T ? 1 : 0] inner_pressure=[air?.return_pressure()]")
	for(var/obj/structure/submarine_shaft/screw/S in GLOB.submarine_shaft_parts)
		log_unit_test("NS13DBG screw [S.x],[S.y] px=[S.pixel_x] py=[S.pixel_y] states=[jointext(icon_states(icon(S.icon)), "/")]")
	log_unit_test("NS13DBG shaft states=[jointext(icon_states(icon('icons/obj/submarine_shaft.dmi')), "/")]")
	// ---- батареи без генераторов
	var/list/batteries = list()
	for(var/obj/machinery/power/smes/buildable/submarine_battery_array/B in world)
		B.charge = B.capacity * 0.5
		batteries += B
	sleep(20 SECONDS)
	var/list/before = list()
	for(var/obj/machinery/power/smes/buildable/submarine_battery_array/B in batteries)
		before[B] = B.charge
	sleep(20 SECONDS)
	for(var/obj/machinery/power/smes/buildable/submarine_battery_array/B in batteries)
		var/obj/item/stock_parts/power/terminal/term = locate() in B.component_parts
		var/datum/powernet/N = term?.terminal?.powernet
		log_unit_test("NS13DBG battery nogen [B.x],[B.y] in_try=[B.input_attempt] out_try=[B.output_attempt] input=[B.input_available] out=[B.output_used] delta=[B.charge - before[B]] avail=[N?.avail] smes_avail=[N?.smes_avail] load=[N?.viewload]")
	// с внешним источником зарядка должна идти
	var/obj/machinery/power/smes/buildable/submarine_battery_array/B1 = batteries[1]
	var/obj/item/stock_parts/power/terminal/term1 = locate() in B1.component_parts
	var/datum/powernet/N1 = term1?.terminal?.powernet
	var/list/before2 = list()
	for(var/obj/machinery/power/smes/buildable/submarine_battery_array/B in batteries)
		before2[B] = B.charge
	for(var/i in 1 to 15)
		N1.newavail += 500000
		sleep(2 SECONDS)
	for(var/obj/machinery/power/smes/buildable/submarine_battery_array/B in batteries)
		log_unit_test("NS13DBG battery source [B.x],[B.y] input=[B.input_available] inputting=[B.inputting] delta=[B.charge - before2[B]]")
	// ---- конденсатор: раскрутка со старым поведением (интеграл 0) и с новым
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		P.speed = 100
		P.spin = 100
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = GLOB.submarine_condensers[1]
	C.auto = TRUE
	C.auto_i = 0
	C.cooling = 0
	C.auto_pressure = 0
	sleep(10 SECONDS)
	log_unit_test("NS13DBG cond idle auto_i=[C.auto_i] cooling=[C.cooling] p=[C.air1.return_pressure()] sea=[C.sea_factor]")
	for(var/run in list("old", "new"))
		nst_network_remove_gas(C.network1, GAS_STEAM, 1000000)
		sleep(6 SECONDS)
		if(run == "old")
			C.auto_i = 0
			C.cooling = 0
		C.auto_pressure = 0
		var/peak = 0
		var/list/trace = list()
		for(var/i in 1 to 60)
			C.air1.adjust_gas_temp(GAS_STEAM, 50, 420)
			C.network1.update = 1
			sleep(1 SECOND)
			var/p = C.air1.return_pressure() / 100
			peak = max(peak, p)
			if(!(i % 6))
				trace += "[round(p, 0.1)]/[round(C.cooling)]"
		log_unit_test("NS13DBG cond [run] peak=[round(peak, 0.01)] trace(bar/cool)=[jointext(trace, " ")]")
	nst_network_remove_gas(C.network1, GAS_STEAM, 1000000)
	// ---- вал и винт
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/power/submarine_turbine_generator/G = GLOB.submarine_turbines[1]
	log_unit_test("NS13DBG ship=[S ? 1 : 0] turbine=[G ? 1 : 0] parts=[length(GLOB.submarine_shaft_parts)]")
	shaft_report("stopped")
	for(var/step in list(list(2000, 0), list(2000, 1), list(7500, 1), list(7500, -1), list(0, 1)))
		if(S)
			S.telegraph = step[2]
		for(var/i in 1 to 5)
			G.rpm = step[1]
			sleep(1 SECOND)
		shaft_report("rpm=[step[1]] telegraph=[step[2]]")
	G.rpm = 0
	if(S)
		S.telegraph = 0
	for(var/obj/item/P in probes)
		var/turf/at = get_turf(P)
		log_unit_test("NS13DBG [P.name] now at [at?.x],[at?.y] in=[P.loc?.type]")
	finished = 1
