/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev111 stream rise"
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
	var/datum/ns13_hull/H = nsr_hull()
	var/datum/ns13_hull_point/P
	for(var/turf/T in H.points)
		var/datum/ns13_hull_point/Q = H.points[T]
		if(Q.inner && istype(T, /turf/simulated/wall) && istype(get_area(T), /area/ns13/deck3/tech))
			P = Q
			break
	nsr_hull_hit(P, NSR_LEAK_AT_STREAM + 0.02)
	for(var/i in 1 to 9)
		sleep(10 SECONDS)
		var/total = 0
		var/count = 0
		for(var/obj/fluid/F in world)
			total += F.fluid_amount
			count++
		log_unit_test("NS13DBG stream [i * 10]s: water=[round(total)] tiles=[count] level=[P.level] dmg=[round(P.damage_fraction(), 0.01)]")
	finished = 1
