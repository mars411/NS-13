/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: collision table"

/datum/unit_test/zz_ns13_debug/start_test()
	var/list/seen = list()
	for(var/turf/T in block(locate(1,1,1), locate(world.maxx, world.maxy, world.maxz)))
		var/list/here = list(T)
		for(var/atom/movable/A in T)
			here += A
		for(var/atom/A as anything in here)
			if(ismob(A))
				continue
			var/key = "[A.type]"
			if(key in seen)
				continue
			seen += key
			var/obj/O = A
			var/border = istype(O) && (O.atom_flags & ATOM_FLAG_CHECKS_BORDER) ? 1 : 0
			var/bw = 32
			var/bh = 32
			var/atom/movable/AM = A
			if(istype(AM))
				bw = AM.bound_width
				bh = AM.bound_height
			log_unit_test("NS13COL|[key]|[A.density]|[border]|[bw]|[bh]")
	pass("done")
	return 1
