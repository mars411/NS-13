/datum/unit_test/zz_ns13_debug
	name = "NS13 DEBUG: rev104 overmap"
	async = 1
	var/started = 0
	var/done = 0
	var/obj/overmap/visitable/ship/ns13/S
	var/obj/machinery/computer/ship/ns13_helm/H
	var/obj/machinery/power/submarine_turbine_generator/G

/datum/unit_test/zz_ns13_debug/proc/report(tag)
	log_unit_test("NS13DBG [tag] t=[round((world.time - started) / 10)]s cell=[S.x]-[S.y] pos=[S.position[1]],[S.position[2]] way=[S.way] course=[S.course] heading=[S.heading] dir=[S.dir] rpm=[G ? round(G.rpm) : -1] screw_kW=[G ? nsr_screw_load(G.rpm) / 1000 : -1] tele=[S.telegraph]")

/datum/unit_test/zz_ns13_debug/start_test()
	started = world.time
	S = GLOB.ns13_sub
	log_unit_test("NS13DBG overmap use=[GLOB.using_map.use_overmap] z=[GLOB.using_map.overmap_z] size=[GLOB.using_map.overmap_size] sub=[S ? "[S.x]-[S.y]-[S.z]" : "none"] map_z=[S ? english_list(S.map_z) : ""]")
	if(!S)
		done = 1
		return 1
	var/turf/T = S.loc
	log_unit_test("NS13DBG sea turf=[T.type] icon_state=[T.icon_state] edge=[locate(1, 1, GLOB.using_map.overmap_z):type]")
	for(var/obj/overmap/ns13_mark/M in world)
		log_unit_test("NS13DBG mark [M.name] [M.x]-[M.y]")
	H = locate() in world
	G = S.find_turbine()
	log_unit_test("NS13DBG helm [H ? "[H.x],[H.y] linked=[H.linked == S] stat=[H.stat]" : "none"] turbine=[G ? "[G.x],[G.y]" : "none"]")
	if(!H || !G)
		done = 1
		return 1
	var/turf/front = get_step(H, NORTH)
	var/mob/living/carbon/human/U = new(front)
	var/list/data = H.build_ui_data(U)
	for(var/list/row in data["rows"])
		log_unit_test("NS13DBG row [row["label"]] [row["text"]]")
	log_unit_test("NS13DBG buttons=[length(data["buttons"])]")
	log_unit_test("NS13DBG topic telegraph=[H.OnTopic(U, list("action" = "telegraph", "arg" = "3"))] -> [S.telegraph]")
	log_unit_test("NS13DBG topic course=[H.OnTopic(U, list("action" = "course", "arg" = "-45"))] -> [S.course]")
	H.OnTopic(U, list("action" = "chart"))
	log_unit_test("NS13DBG topic chart viewing=[H.viewing_overmap(U)]")
	H.OnTopic(U, list("action" = "chart"))
	qdel(U)
	report("start")
	spawn(0)	// пара на тесте нет: раскручиваем вал сами
		while(!done)
			while(G.shaft_rpm() < 7500)
				G.shaft_energy += 200000
			sleep(10)
	return 1

/datum/unit_test/zz_ns13_debug/check_result()
	if(done == 1)
		pass("done")
		return 1
	var/elapsed = world.time - started
	if(elapsed < 300)
		if(!(round(elapsed / 10) % 20))
			report("run")
		return 0
	report("end")
	var/area/A = get_area(H)
	log_unit_test("NS13DBG power helm stat=[H.stat] area=[A.type] equip=[A.power_equip] use_power=[H.use_power] channel=[H.power_channel] inoperable=[H.inoperable()]")
	for(var/obj/machinery/M in A)
		if(istype(M, /obj/machinery/power/apc))
			var/obj/machinery/power/apc/C = M
			log_unit_test("NS13DBG apc [M.x],[M.y] operating=[C.operating] equipment=[C.equipment] cell=[C.get_cell()?.percent()] stat=[C.stat] shorted=[C.shorted]")
		else
			log_unit_test("NS13DBG machine [M.type] [M.x],[M.y] stat=[M.stat]")
	done = 1
	var/before = G.shaft_rpm()
	S.telegraph = 0
	log_unit_test("NS13DBG stop: screw_kW=[nsr_screw_load(before) / 1000]")
	pass("done")
	return 1
