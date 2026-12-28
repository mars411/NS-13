/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev102"
	async = 1
	var/started = 0

/datum/unit_test/zz_ns13_debug/start_test()
	started = world.time
	var/turf/here
	for(var/obj/structure/closet/C in world)
		if(istype(C, /obj/structure/closet/ns13_engineer) || istype(C, /obj/structure/closet/ns13_suit_locker) || C.type == /obj/structure/closet/radiation)
			here = get_turf(C)
			var/mob/living/carbon/human/H = new(here)
			C.open(H)
			log_unit_test("NS13DBG locker [C.type] at [C.x],[C.y] open=[C.opened] on_floor=[length(here.contents)]")
			qdel(H)
	for(var/obj/structure/bed/chair/ns13_bench/B in world)
		var/before = B.dir
		B.rotate(null)
		log_unit_test("NS13DBG bench [B.x],[B.y] dir [before]->[B.dir] flags=[B.obj_flags] anchored=[B.anchored]")
	for(var/obj/structure/dispenser/oxygen/ns13/D in world)
		log_unit_test("NS13DBG rack overlays=[length(D.overlays)] phoron=[D.phorontanks]")
	for(var/obj/item/stock_parts/smes_coil/submarine_lead_cell/L in world)
		log_unit_test("NS13DBG lead cell at [L.x],[L.y] state=[L.icon_state]")
		break
	var/pc = 0
	for(var/obj/machinery/computer/modular/preset/engineering/M in SSmachines.machinery)
		pc++
		log_unit_test("NS13DBG computer [M.x],[M.y] stat=[M.stat]")
	log_unit_test("NS13DBG computers=[pc]")
	for(var/obj/machinery/computer/power_monitor/ns13/P in SSmachines.machinery)
		var/list/data = P.build_ui_data()
		var/list/grids = data["grids"]
		var/list/grid = length(grids) ? grids[1] : null
		log_unit_test("NS13DBG console stat=[P.stat] rooms=[length(grid?["apcs"])]")
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(world.time < started + 100)
		return 0
	pass("done")
	return 1
