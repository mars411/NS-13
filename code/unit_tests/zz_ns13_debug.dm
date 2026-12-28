/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: machines and windows"
	async = 1
	var/started = 0
	var/obj/machinery/door/blast/shutters/shutter
	var/mob/living/carbon/human/bather

/datum/unit_test/zz_ns13_debug/start_test()
	started = world.time
	for(var/obj/machinery/computer/power_monitor/ns13/C in SSmachines.machinery)
		var/mob/living/carbon/human/H = new(get_step(C, EAST))
		log_unit_test("NS13DBG console stat=[C.stat] powered=[C.is_powered()] topic=[C.CanUseTopic(H, C.DefaultTopicState())] sensors=[length(C.power_monitor?.grid_sensors)]")
		C.attack_hand(H)
		C.ui_interact(H)
		var/list/data = C.build_ui_data()
		var/list/grids = data["grids"]
		var/list/grid = length(grids) ? grids[1] : null
		log_unit_test("NS13DBG grids=[length(grids)] rooms=[length(grid?["apcs"])] avail=[grid?["avail"]] used=[grid?["used"]]")
		qdel(H)
	for(var/obj/structure/ns13_status_board/B in world)
		var/mob/living/carbon/human/H = new(get_turf(B))
		B.attack_hand(H)
		log_unit_test("NS13DBG board ok at [B.x],[B.y]")
	for(var/obj/structure/ns13_wall_geiger/G in world)
		var/mob/living/carbon/human/H = new(get_turf(G))
		G.attack_hand(H)
		G.Process()
		log_unit_test("NS13DBG geiger ok [G.icon_state]")
	var/showers = 0
	for(var/obj/structure/hygiene/shower/ns13_decon/S in world)
		showers++
		if(!bather)
			bather = new(get_turf(S))
			bather.radiation = 100
			S.attack_hand(bather)
			log_unit_test("NS13DBG shower on=[S.on] processing=[S.is_processing]")
	log_unit_test("NS13DBG showers=[showers]")
	for(var/obj/machinery/button/blast_door/BT in SSmachines.machinery)
		if(BT.z != 1 || BT.id_tag != "ns13_reception")
			continue
		for(var/obj/machinery/door/blast/shutters/D in SSmachines.machinery)
			if(D.id_tag == "ns13_reception")
				shutter = D
		var/mob/living/carbon/human/H = new(get_turf(BT))
		log_unit_test("NS13DBG shutter before density=[shutter?.density] button stat=[BT.stat] door stat=[shutter?.stat]")
		BT.attack_hand(H)
	for(var/obj/machinery/M in SSmachines.machinery)
		var/t = "[M.type]"
		if(findtext(t, "vending") && M.z == 1 && M.x >= 80)
			log_unit_test("NS13DBG vendor [t] [M.x],[M.y] stat=[M.stat]")
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(world.time - started < 200)
		return 0
	log_unit_test("NS13DBG shutter after density=[shutter?.density]")
	log_unit_test("NS13DBG bather radiation=[bather?.radiation]")
	pass("done")
	return 1
