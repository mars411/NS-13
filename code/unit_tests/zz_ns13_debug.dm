/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev111 hull leaks"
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

/datum/unit_test/zz_ns13_debug/proc/where(datum/ns13_hull_point/P)
	var/area/A = get_area(P.turf)
	var/turf/I = P.inner
	return "[P.turf.x],[P.turf.y] [P.turf.type] area=[A.type] level=[P.level] plate=[P.plate] dmg=[round(P.damage_fraction(), 0.01)] vis=[P.visual?.icon_state] inner=[I?.x],[I?.y] depth=[I?.get_fluid_depth()] turfdepth=[P.turf.get_fluid_depth()]"

/datum/unit_test/zz_ns13_debug/proc/water_total()
	var/total = 0
	var/count = 0
	var/on_sea = 0
	for(var/obj/fluid/F in SSfluids.active_fluids)
		if(istype(F.loc, /turf/space))
			on_sea++
	for(var/obj/fluid/F in world)
		total += F.fluid_amount
		count++
		if(istype(F.loc, /turf/space))
			on_sea++
	return "water=[round(total)] tiles=[count] on_sea=[on_sea]"

/datum/unit_test/zz_ns13_debug/proc/air(turf/T)
	var/datum/gas_mixture/G = T.return_air()
	return "[round(G.return_pressure(), 0.1)] kPa [round(G.temperature)] K"

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/datum/ns13_hull/H = nsr_hull()
	var/walls = 0
	var/windows = 0
	var/with_inner = 0
	var/damaged = 0
	var/list/tech = list()
	var/datum/ns13_hull_point/window_point
	for(var/turf/T in H.points)
		var/datum/ns13_hull_point/P = H.points[T]
		if(istype(T, /turf/simulated/wall))
			walls++
		else
			windows++
			if(!window_point && P.inner)
				window_point = P
		if(P.inner)
			with_inner++
			if(istype(T, /turf/simulated/wall) && istype(get_area(T), /area/ns13/deck3/tech))
				tech += P
		if(P.damage_fraction() > 0)
			damaged++
	log_unit_test("NS13DBG points=[length(H.points)] walls=[walls] windows=[windows] inner=[with_inner] damaged_at_start=[damaged] tech=[length(tech)] [water_total()]")

	var/datum/ns13_hull_point/P = tech[round(length(tech) / 2)]
	log_unit_test("NS13DBG air before [air(P.inner)]")
	nsr_hull_hit(P, NSR_LEAK_AT_DRIP + 0.05)
	sleep(6 SECONDS)
	log_unit_test("NS13DBG drip: [where(P)] [water_total()]")
	nsr_hull_hit(P, NSR_LEAK_AT_STREAM + 0.02)
	sleep(10 SECONDS)
	log_unit_test("NS13DBG stream: [where(P)] [water_total()]")

	var/mob/living/carbon/human/M = new(P.inner)
	M.teleop = M
	var/obj/item/stack/material/steel/sheets = new(M, 10)
	var/obj/item/weldingtool/electric/torch = new(M)
	var/turf/simulated/wall/W = P.turf
	M.put_in_active_hand(torch)
	torch.setWelding(1, M)
	log_unit_test("NS13DBG torch on=[torch.welding] stat=[M.stat] dmg_before=[W.get_damage_value()]")
	var/r = W.use_tool(torch, M)
	log_unit_test("NS13DBG weld without sheet: handled=[r] dmg=[W.get_damage_value()] plate=[P.plate]")
	M.drop_from_inventory(torch)
	torch.forceMove(M)
	M.put_in_active_hand(sheets)
	r = W.use_tool(sheets, M)
	sleep(4 SECONDS)
	log_unit_test("NS13DBG sheet: handled=[r] left=[sheets.get_amount()] [where(P)] stat=[M.stat]")
	M.drop_from_inventory(sheets)
	sheets.forceMove(M)
	M.put_in_active_hand(torch)
	torch.setWelding(1, M)
	log_unit_test("NS13DBG torch on=[torch.welding] held=[M.get_active_hand() == torch]")
	r = W.use_tool(torch, M)
	sleep(2 SECONDS)
	log_unit_test("NS13DBG weld: handled=[r] [where(P)] [water_total()] stat=[M.stat]")
	M.examinate(W)
	var/before = P.inner.get_fluid_depth()
	sleep(10 SECONDS)
	log_unit_test("NS13DBG after weld 10s: depth [before] -> [P.inner.get_fluid_depth()] [where(P)] [water_total()]")

	var/datum/ns13_hull_point/Q = tech[1]
	log_unit_test("NS13DBG breach target [where(Q)] air=[air(Q.inner)]")
	nsr_hull_hit(Q, 1)
	sleep(3 SECONDS)
	log_unit_test("NS13DBG breach 3s: [where(Q)] [water_total()] air=[air(Q.inner)] hole_air=[air(Q.turf)]")
	sleep(15 SECONDS)
	log_unit_test("NS13DBG breach 18s: [where(Q)] [water_total()] air=[air(Q.inner)]")
	Q.turf.ChangeTurf(/turf/simulated/wall/r_wall/prepainted)
	sleep(5 SECONDS)
	log_unit_test("NS13DBG rebuilt: [where(Q)] [water_total()]")

	log_unit_test("NS13DBG window before [where(window_point)] full=[nsr_has_full_window(window_point.turf)]")
	nsr_hull_hit(window_point, NSR_LEAK_AT_STREAM + 0.02)
	sleep(4 SECONDS)
	log_unit_test("NS13DBG window stream: [where(window_point)]")

	var/list/was = list()
	for(var/turf/T in H.points)
		var/datum/ns13_hull_point/R = H.points[T]
		was[T] = R.damage_fraction()
	nsr_hull_crash(FALSE, 1)
	for(var/turf/T in H.points)
		var/datum/ns13_hull_point/R = H.points[T]
		if(R.damage_fraction() > was[T])
			log_unit_test("NS13DBG crash bow: [T.x],[T.y] [T.type] [round(R.damage_fraction(), 0.01)]")
	S.way = -1
	S.collide()
	sleep(3 SECONDS)
	for(var/turf/T in H.points)
		var/datum/ns13_hull_point/R = H.points[T]
		if(R.damage_fraction() > was[T] && T.x < world.maxx / 2)
			log_unit_test("NS13DBG collide astern: [T.x],[T.y] [round(R.damage_fraction(), 0.01)] level=[R.level]")

	var/pumps = 0
	for(var/obj/machinery/submarine_drain_pump/pump in world)
		pumps++
		pump.set_on(TRUE)
	log_unit_test("NS13DBG pumps=[pumps] [water_total()]")
	sleep(20 SECONDS)
	var/list/states = list()
	for(var/obj/machinery/submarine_drain_pump/pump in world)
		states[pump.status] = (states[pump.status] || 0) + 1
	var/summary = ""
	for(var/key in states)
		summary += "[key]=[states[key]] "
	log_unit_test("NS13DBG pumps after 20s: [summary] [water_total()]")
	var/obj/structure/closet/ns13_engineer/locker = locate() in world
	log_unit_test("NS13DBG locker welder=[!!(locate(/obj/item/weldingtool/electric) in locker)] count=[length(locker.contents)]")
	qdel(M)
	finished = 1
