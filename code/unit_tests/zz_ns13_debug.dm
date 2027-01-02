/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev113"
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

/datum/unit_test/zz_ns13_debug/proc/pumps_of(area/A)
	var/on = 0
	var/all = 0
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		if(get_area(P) == A)
			all++
			if(P.on)
				on++
	return "[on]/[all]"

/datum/unit_test/zz_ns13_debug/proc/run_all()
	sleep(8 SECONDS)
	var/datum/ns13_hull/H = GLOB.nsr_hull
	log_unit_test("NS13DBG hull=[H ? length(H.points) : "NONE"] alarms=[length(GLOB.ns13_air_alarms)]")
	var/obj/machinery/alarm/ns13/target
	for(var/obj/machinery/alarm/ns13/A in GLOB.ns13_air_alarms)
		log_unit_test("NS13DBG alarm [A.alarm_area.name] at [A.x],[A.y] broken=[A.inoperable() ? 1 : 0] px=[A.pixel_x],[A.pixel_y] water=[A.water] pumps=[pumps_of(A.alarm_area)]")
		if(findtext(A.alarm_area.name, "Workshop") || findtext(A.alarm_area.name, "workshop"))
			target = A
	if(!target)
		target = GLOB.ns13_air_alarms[1]
	var/area/R = target.alarm_area
	var/turf/hole
	for(var/turf/simulated/floor/F in R)
		if(nsr_inner_floor(F))
			hole = F
			break
	var/hx = hole.x
	var/hy = hole.y
	var/hz = hole.z
	hole.ChangeTurf(/turf/space)
	hole = locate(hx, hy, hz)
	log_unit_test("NS13DBG deleted floor in [R.name]: now [hole.type] icon=[hole.icon_state] point=[H.points[hole] ? 1 : 0]")
	sleep(8 SECONDS)
	var/datum/ns13_hull_point/P = H.points[hole]
	log_unit_test("NS13DBG hole level=[P?.level] water=[target.water] wet=[target.wet] danger=[target.danger_level] pumps=[pumps_of(R)] on_sea=[locate(/obj/effect/fluid) in hole ? 1 : 0]")
	for(var/list/row in nsr_compartment_report())
		log_unit_test("NS13DBG report [row["name"]]: [row["text"]] ([row["cls"]])")
	hole.ChangeTurf(/turf/simulated/floor/plating)
	sleep(6 SECONDS)
	log_unit_test("NS13DBG floor rebuilt: point=[H.points[locate(hx, hy, hz)] ? 1 : 0]")
	for(var/turf/simulated/floor/F in R)
		F.remove_fluid(F.get_fluid_depth())
	sleep(16 SECONDS)
	log_unit_test("NS13DBG dried: water=[target.water] wet=[target.wet] pumps=[pumps_of(R)] report=[length(nsr_compartment_report())]")

	// мотор или турбина
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/obj/machinery/power/ns13_aux_motor/M = GLOB.ns13_aux_motors[1]
	var/obj/machinery/power/submarine_turbine_generator/G = GLOB.submarine_turbines[1]
	G.find_parts()
	G.governor_on = FALSE
	G.shaft_energy = 1
	var/r = G.shaft_rpm()
	G.shaft_energy *= (G.grid_ref_rpm() / r) ** 2
	S.telegraph = 2
	sleep(6 SECONDS)
	log_unit_test("NS13DBG motor off: gear=[S.gear()] ratio=[S.shaft_ratio()] way=[S.way] load=[nsr_screw_load()] engaged=[nsr_motor_engaged()]")
	M.toggle()
	G.shaft_energy = 1
	G.shaft_energy *= (G.grid_ref_rpm() / G.shaft_rpm()) ** 2
	sleep(10 SECONDS)
	log_unit_test("NS13DBG motor on: engaged=[nsr_motor_engaged()] drive=[M.drive] way=[S.way] load=[nsr_screw_load()] state=[M.state_text()] ratio=[S.shaft_ratio()]")
	M.toggle()
	S.telegraph = 0

	// труба
	var/obj/structure/submarine_primary_pipe/pipe
	for(var/obj/structure/submarine_primary_pipe/hot/Q in GLOB.submarine_primary_pipes)
		for(var/direction in GLOB.cardinal)
			var/turf/side = get_step(Q, direction)
			if(istype(side, /turf/simulated/floor) && !side.density)
				pipe = Q
				break
		if(pipe)
			break
	var/obj/machinery/submarine_reactor_core/C = pipe.get_core()
	var/turf/beside
	for(var/direction in GLOB.cardinal)
		var/turf/side = get_step(pipe, direction)
		if(istype(side, /turf/simulated/floor) && !side.density)
			beside = side
			break
	var/mob/living/carbon/human/man = new(beside)
	man.teleop = man
	log_unit_test("NS13DBG pipe at [pipe.x],[pipe.y] bar=[C.primary_pressure] inv=[C.primary_inventory] act=[C.coolant_activity()] flux=[C.flux]")
	pipe.damage_health(100000, DAMAGE_BRUTE)
	sleep(5 SECONDS)
	var/shards = 0
	for(var/obj/item/material/shard/shrapnel/steel/piece in range(6, pipe))
		shards++
	var/puddles = 0
	var/names = ""
	var/strong = 0
	for(var/obj/decal/cleanable/submarine_coolant/D in range(6, pipe))
		puddles++
		names = D.name
		strong += D.strength
	log_unit_test("NS13DBG burst: stage=[pipe.leak_stage] shards=[shards] puddles=[puddles] name=[names] strength=[strong] brute=[man.getBruteLoss()] weak=[man.weakened]")
	C.activity = 1
	sleep(6 SECONDS)
	strong = 0
	for(var/obj/decal/cleanable/submarine_coolant/D in range(6, pipe))
		strong += D.strength
	log_unit_test("NS13DBG forced active: act=[C.coolant_activity()] strength_new=[strong]")

	// сварка
	var/obj/structure/closet/ns13_engineer/L = locate() in world
	log_unit_test("NS13DBG locker torch=[(locate(/obj/item/weldingtool/electric/ns13_underwater) in L) ? 1 : 0]")
	var/obj/item/weldingtool/electric/ns13_underwater/W = new(beside)
	W.setWelding(TRUE)
	W.water_act(3000)
	log_unit_test("NS13DBG torch on=[W.welding] icon=[W.icon_state] under=[length(W.underlays)]")
	finished = 1
