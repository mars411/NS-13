/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev110 sea water"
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

/datum/unit_test/zz_ns13_debug/proc/who(tag, mob/living/carbon/human/H)
	log_unit_test("NS13DBG [tag]: stat=[H.stat] oxy=[round(H.getOxyLoss(), 0.1)] losebreath=[H.losebreath] temp=[round(H.bodytemperature, 0.1)] burn=[round(H.getFireLoss(), 0.1)] brute=[round(H.getBruteLoss(), 0.1)] drown=[H.can_drown()] float=[H.floatiness]")

/datum/unit_test/zz_ns13_debug/proc/run_all()
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/turf/space/ns13_sea/A = locate(3, 3, S.map_z[1])
	var/turf/space/ns13_sea/B = locate(3, 6, S.map_z[1])
	var/seas = 0
	var/flood_objects = 0
	for(var/turf/space/ns13_sea/T in world)
		seas++
		if(T.flood_object)
			flood_objects++
	log_unit_test("NS13DBG seas=[seas] flood_objects=[flood_objects] a=[A] state=[A?.icon_state] flooded=[A?.is_flooded()] depth=[A?.get_fluid_depth()] overlays=[length(A?.overlays)]")
	var/mob/living/carbon/human/H = new(A)
	var/mob/living/carbon/human/D = new(B)
	var/obj/item/clothing/mask/breath/M = new(B)
	D.equip_to_slot_or_del(M, slot_wear_mask)
	var/obj/item/tank/oxygen/O = new(D)
	D.equip_to_slot_or_del(O, slot_back)
	D.set_internals(O)
	log_unit_test("NS13DBG move delay=[H.movement_delay()] spacemove=[H.Process_Spacemove()] footing=[H.check_space_footing()] internals=[D.internal == O] pressure=[nsr_sea_environment().return_pressure()]")
	var/turf/floor_turf = locate(/turf/simulated/floor/ns13_overlook) in world
	var/in_water = H.movement_delay()
	H.forceMove(floor_turf)
	log_unit_test("NS13DBG delay water=[in_water] floor=[H.movement_delay()] tank_on_back=[D.back == O]")
	H.forceMove(A)
	who("bare start", H)
	for(var/i in 1 to 5)
		sleep(10 SECONDS)
		who("bare [i * 10]s", H)
		who("tank [i * 10]s", D)
	log_unit_test("NS13DBG bare still at [H.x],[H.y] tank at [D.x],[D.y]")
	var/turf/W = locate(/turf/simulated/floor/ns13_overlook) in world
	for(var/speed in list(1, 0.3, -0.3, 0))
		S.way = speed
		S.update_sea()
		log_unit_test("NS13DBG way=[speed] state=[S.sea_state] a=[A.icon_state] b=[B.icon_state] walkway=[W?.icon_state] overlays=[length(A.overlays)]")
	qdel(H)
	qdel(D)
	finished = 1
