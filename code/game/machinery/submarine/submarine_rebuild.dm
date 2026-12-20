/*
	ПЕРЕСТРОЙКА РЕАКТОРА ПОСЛЕ АВАРИИ (ревизия 69, идея Е9, часть 2)

	Решение автора (ревизия 6, п. 1): реактор можно отстроить заново шаг за шагом, из графита, металла, свинца, куска трубы
	(возможно, и проводов), стержни ставятся последними. Это не вставка, а работа: каждый шаг стоит времени и материалов.
	Порядок (ход придуман ассистентом, [TBD] до решения автора):
	 1. Расчистка. Пока вокруг ядра лежат обломки и кориум (submarine_corium.dm), остов резать нельзя: сначала лопата.
	 2. Резка. Сваркой вырезается разрушенный остов. Оплавленное топливо и сам остов превращаются в куски отходов
	    (их кладут в свинцовые контейнеры, как и остальное). С этого момента ядро больше не фонит.
	 3. Материалы, в любом порядке: сталь (каркас), графит (замедлитель), свинец (защита), кабель, кусок трубы.
	 4. Сварка. Когда всё заложено, сосуд сваривается.
	 5. Стержни. Четыре стержня СУЗ ставятся последними (любого материала, с их износом), и на четвёртом реактор готов.
	Готовый реактор это новое ядро на том же месте с теми же метками и привязками: пустое (без ТВЭЛов), холодное, с полной
	водой, стержни опущены. Топливо загружают как обычно. Все четыре части реактора (ядро и три секции) работают одинаково:
	инструмент можно приложить к любой.
	Набор для одной перестройки лежит в ящике на карте (/obj/structure/closet/crate/submarine_rebuild_kit). Материалы
	на вторую и третью перестройки лежат на складе реакторного зала (ревизия 87, /obj/structure/closet/crate/submarine_rebuild_stock);
	откуда брать их дальше (заказ на ЦК грузовым дроном, переплавка), решит автор вместе с логистикой.
	Свинец это новый материал /material/lead (MATERIAL_LEAD): в стоковом Бэе его не было.
*/

// ----------------------------------------------------------------------------
// МАТЕРИАЛЫ И НАБОР
// ----------------------------------------------------------------------------

/// Свинец: тяжёлый мягкий металл, держит излучение. Из него бронеплиты реактора и контейнеры для отходов.
/material/lead
	name = MATERIAL_LEAD
	lore_text = "A heavy, soft grey metal that stops radiation well. The armour of the reactor vessel and the waste containers are made of it."
	icon_colour = "#5f6672"
	weight = 30
	hardness = MATERIAL_SOFT
	integrity = 120
	sale_price = 1

/// Листы набора: фиксированное количество прямо в типе, чтобы ящик заполнялся через WillContain.
/obj/item/stack/material/steel/submarine_rebuild
	amount = NSR_REBUILD_STEEL

/obj/item/stack/material/generic/submarine_graphite
	default_type = MATERIAL_GRAPHITE
	amount = NSR_REBUILD_GRAPHITE

/obj/item/stack/material/generic/submarine_lead
	default_type = MATERIAL_LEAD
	amount = NSR_REBUILD_LEAD

/obj/item/stack/cable_coil/submarine_rebuild
	amount = NSR_REBUILD_CABLE

/// Всё для одной перестройки реактора: сталь, графит, свинец, кабель, кусок трубы и четыре стержня СУЗ.
/obj/structure/closet/crate/submarine_rebuild_kit
	name = "reactor rebuild kit"
	desc = "Everything needed to rebuild a wrecked reactor once: steel, graphite, lead, cable, a piece of pipe and four control rods."
	closet_appearance = /singleton/closet_appearance/crate/radiation

/obj/structure/closet/crate/submarine_rebuild_kit/WillContain()
	return list(
		/obj/item/stack/material/steel/submarine_rebuild = 1,
		/obj/item/stack/material/generic/submarine_graphite = 1,
		/obj/item/stack/material/generic/submarine_lead = 1,
		/obj/item/stack/cable_coil/submarine_rebuild = 1,
		/obj/item/pipe = 1,
		/obj/item/submarine_control_rod = NSR_ROD_COUNT
	)

/// Склад материалов на повторные перестройки (ревизия 87, хвосты кориума): листы и кабель стопками на NSR_REBUILD_STOCK_SETS перестроек, трубы и стержни поштучно.
/obj/item/stack/material/steel/submarine_stock
	amount = NSR_REBUILD_STEEL * NSR_REBUILD_STOCK_SETS

/obj/item/stack/material/generic/submarine_graphite_stock
	default_type = MATERIAL_GRAPHITE
	amount = NSR_REBUILD_GRAPHITE * NSR_REBUILD_STOCK_SETS

/obj/item/stack/material/generic/submarine_lead_stock
	default_type = MATERIAL_LEAD
	amount = NSR_REBUILD_LEAD * NSR_REBUILD_STOCK_SETS

/obj/item/stack/cable_coil/submarine_stock
	amount = NSR_REBUILD_CABLE * NSR_REBUILD_STOCK_SETS

/obj/structure/closet/crate/submarine_rebuild_stock
	name = "reactor rebuild stock"
	desc = "Spare materials for rebuilding a wrecked reactor again: steel, graphite, lead, cable, pipes and control rods for a few more rebuilds."
	closet_appearance = /singleton/closet_appearance/crate/radiation

/obj/structure/closet/crate/submarine_rebuild_stock/WillContain()
	return list(
		/obj/item/stack/material/steel/submarine_stock = 1,
		/obj/item/stack/material/generic/submarine_graphite_stock = 1,
		/obj/item/stack/material/generic/submarine_lead_stock = 1,
		/obj/item/stack/cable_coil/submarine_stock = 1,
		/obj/item/pipe = NSR_REBUILD_STOCK_SETS,
		/obj/item/submarine_control_rod = NSR_ROD_COUNT * NSR_REBUILD_STOCK_SETS
	)

// ----------------------------------------------------------------------------
// СОСТОЯНИЕ ПЕРЕСТРОЙКИ НА РАЗРУШЕННОМ ЯДРЕ
// ----------------------------------------------------------------------------

/obj/machinery/submarine_reactor_core
	/// Остов вырезан сваркой (шаг 2). До этого материалы не принимаются.
	var/rebuild_cleared = FALSE
	/// Сколько материалов уже заложено.
	var/rebuild_steel = 0
	var/rebuild_graphite = 0
	var/rebuild_lead = 0
	var/rebuild_cable = 0
	/// Кусок трубы заложен.
	var/rebuild_pipe = FALSE
	/// Сосуд заварен (шаг 4). После этого принимаются стержни.
	var/rebuild_welded = FALSE
	/// Уже поставленные стержни: список из list("mat" = ключ материала, "wear" = износ).
	var/list/rebuild_rods

/// Лежат ли рядом обломки или кориум (радиус тот же, что при разбросе: NSR_DEBRIS_RANGE).
/obj/machinery/submarine_reactor_core/proc/rebuild_hazards_near()
	for(var/obj/decal/cleanable/submarine_hazard/H in range(NSR_DEBRIS_RANGE, src))
		if(!QDELETED(H))
			return TRUE
	return FALSE

/// Какого материала лист или моток в руках: "steel", "graphite", "lead", "cable". Пусто, если это не то.
/obj/machinery/submarine_reactor_core/proc/rebuild_stack_kind(obj/item/tool)
	if(istype(tool, /obj/item/stack/cable_coil))
		return "cable"
	if(!istype(tool, /obj/item/stack/material))
		return null
	var/obj/item/stack/material/sheet = tool
	if(!sheet.material || sheet.reinf_material)
		return null
	switch(sheet.material.name)
		if(MATERIAL_STEEL)
			return "steel"
		if(MATERIAL_GRAPHITE)
			return "graphite"
		if(MATERIAL_LEAD)
			return "lead"
	return null

/// Сколько ещё нужно этого материала.
/obj/machinery/submarine_reactor_core/proc/rebuild_need(kind)
	switch(kind)
		if("steel")
			return NSR_REBUILD_STEEL - rebuild_steel
		if("graphite")
			return NSR_REBUILD_GRAPHITE - rebuild_graphite
		if("lead")
			return NSR_REBUILD_LEAD - rebuild_lead
		if("cable")
			return NSR_REBUILD_CABLE - rebuild_cable
	return 0

/obj/machinery/submarine_reactor_core/proc/rebuild_gain(kind, amount)
	switch(kind)
		if("steel")
			rebuild_steel += amount
		if("graphite")
			rebuild_graphite += amount
		if("lead")
			rebuild_lead += amount
		if("cable")
			rebuild_cable += amount

/// Чего ещё не хватает до сварки (текст), пустая строка, если всё есть.
/obj/machinery/submarine_reactor_core/proc/rebuild_missing(ru = FALSE)
	var/list/missing = list()
	var/left = rebuild_need("steel")
	if(left > 0)
		missing += ru ? "стали: [left]" : "[left] more steel"
	left = rebuild_need("graphite")
	if(left > 0)
		missing += ru ? "графита: [left]" : "[left] more graphite"
	left = rebuild_need("lead")
	if(left > 0)
		missing += ru ? "свинца: [left]" : "[left] more lead"
	left = rebuild_need("cable")
	if(left > 0)
		missing += ru ? "кабеля: [left]" : "[left] more cable"
	if(!rebuild_pipe)
		missing += ru ? "кусок трубы" : "a piece of pipe"
	return ru ? english_list(missing, "", " и ", ", ", ", ") : english_list(missing, "", " and ", ", ")

/// Что с перестройкой сейчас (для осмотра). Пустая строка, если реактор цел.
/obj/machinery/submarine_reactor_core/proc/rebuild_status_text(ru = FALSE)
	if(!is_dead())
		return ""
	if(!rebuild_cleared)
		return ru ? "Реактор разрушен. Остов нужно вырезать сваркой, но сначала лопатой уберите обломки и кориум вокруг." : "The reactor is a wreck. Cut the wreckage out with a welder, but clear the debris and corium around it with a shovel first."
	var/missing = rebuild_missing(ru)
	if(missing)
		return ru ? "Остов вырезан. Для перестройки ещё нужно: [missing]. Потом сосуд сваривается, а в конце ставятся стержни СУЗ." : "The wreckage is cut out. To rebuild the reactor you still need: [missing]. Then the vessel is welded and the control rods go in last."
	if(!rebuild_welded)
		return ru ? "Всё для перестройки заложено. Сварите сосуд." : "Everything for the rebuild is in place. Weld the vessel together."
	var/left = NSR_ROD_COUNT - length(rebuild_rods)
	return ru ? "Сосуд заварен. Осталось поставить стержни СУЗ: ещё [left] из [NSR_ROD_COUNT]." : "The vessel is welded. The control rods go in last: [left] of [NSR_ROD_COUNT] still to install."

// ----------------------------------------------------------------------------
// ШАГИ
// ----------------------------------------------------------------------------

/// Всё, что делают с разрушенным реактором. Зовётся из use_tool ядра и секций. Возвращает TRUE, если предмет использован.
/obj/machinery/submarine_reactor_core/proc/rebuild_tool(obj/item/tool, mob/living/user)
	if(!is_dead())
		return FALSE
	if(isWelder(tool))
		return rebuild_weld(tool, user)
	if(istype(tool, /obj/item/submarine_fuel_element))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The vessel is a wreck and there is nowhere to load the fuel. Rebuild the reactor first.", "Сосуд разрушен, топливо загружать некуда. Сначала перестройте реактор.")))
		return TRUE
	var/is_rod = istype(tool, /obj/item/submarine_control_rod)
	var/is_pipe = istype(tool, /obj/item/pipe)
	var/kind = rebuild_stack_kind(tool)
	if(!is_rod && !is_pipe && !kind)
		return FALSE
	if(!rebuild_cleared)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The wreckage is still in the way. Cut it out with a welder first.", "Остов ещё мешает. Сначала вырежьте его сваркой.")))
		return TRUE
	if(is_rod)
		return rebuild_add_rod(tool, user)
	if(is_pipe)
		return rebuild_add_pipe(tool, user)
	return rebuild_add_stack(tool, user, kind)

/// Сварка: резка остова, потом сварка собранного сосуда.
/obj/machinery/submarine_reactor_core/proc/rebuild_weld(obj/item/weldingtool/welder, mob/living/user)
	if(!rebuild_cleared)
		if(rebuild_hazards_near())
			to_chat(user, SPAN_WARNING(nsr_trf(user, "Radioactive debris and corium still lie around the reactor. Clear them with a shovel before cutting the wreckage out.", "Вокруг реактора ещё лежат радиоактивные обломки и кориум. Уберите их лопатой, прежде чем резать остов.")))
			return TRUE
		if(!welder.remove_fuel(NSR_REBUILD_CUT_FUEL, user))
			return TRUE
		user.nsr_visible(SPAN_NOTICE("\The [user] starts cutting the wrecked vessel out of \the [src]."), SPAN_NOTICE("[user] начинает вырезать разрушенный остов из [src]."))
		playsound(src, NS_SND_WELD, 50, TRUE)
		if(!NSR_DO_AFTER(user, NSR_REBUILD_CUT_TIME, src) || QDELETED(src) || !is_dead() || rebuild_cleared || rebuild_hazards_near())
			return TRUE
		rebuild_cut_out(user)
		return TRUE
	if(rebuild_welded)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "The vessel is already welded. Install the control rods.", "Сосуд уже заварен. Ставьте стержни СУЗ.")))
		return TRUE
	var/missing = rebuild_missing()
	if(missing)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The vessel is not ready to be welded. Still missing: [missing].", "Сосуд не готов к сварке. Ещё не хватает: [rebuild_missing(TRUE)].")))
		return TRUE
	if(!welder.remove_fuel(NSR_REBUILD_WELD_FUEL, user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts welding the new vessel of \the [src] together."), SPAN_NOTICE("[user] начинает сваривать новый сосуд [src]."))
	playsound(src, NS_SND_WELD, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_REBUILD_WELD_TIME, src) || QDELETED(src) || !is_dead() || rebuild_welded || rebuild_missing())
		return TRUE
	rebuild_welded = TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] welds the new vessel of \the [src] shut."), SPAN_NOTICE("[user] заваривает новый сосуд [src]."))
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "The vessel is welded. Install the control rods last.", "Сосуд заварен. Теперь ставьте стержни СУЗ.")))
	return TRUE

/// Остов вырезан: оплавленное топливо и сам остов превращаются в куски отходов, ядро перестаёт фонить.
/obj/machinery/submarine_reactor_core/proc/rebuild_cut_out(mob/living/user)
	rebuild_cleared = TRUE
	var/lumps = NSR_REBUILD_WRECK_WASTE
	for(var/i in 1 to length(fuel_elements))
		var/obj/item/submarine_fuel_element/E = fuel_elements[i]
		if(E)
			lumps++
			fuel_elements[i] = null
			qdel(E)
	update_fuel_stats()
	var/turf/T = get_turf(user)
	for(var/i in 1 to lumps)
		new /obj/item/submarine_waste(T)
	user.nsr_visible(SPAN_NOTICE("\The [user] cuts the wrecked vessel out of \the [src]. What is left of the fuel and the vessel falls out in lumps of waste."), SPAN_NOTICE("[user] вырезает разрушенный остов из [src]. Остатки топлива и сосуда вываливаются кусками отходов."))
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "To rebuild the reactor you still need: [rebuild_missing()]. Put the lumps of waste into lead containers.", "Для перестройки реактора ещё нужно: [rebuild_missing(TRUE)]. Куски отходов уберите в свинцовые контейнеры.")))

/// Листы и кабель: берём, сколько нужно, остальное остаётся в руках.
/obj/machinery/submarine_reactor_core/proc/rebuild_add_stack(obj/item/stack/stack, mob/living/user, kind)
	if(rebuild_need(kind) <= 0)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "\The [src] already has all of that.", "Этого в [src] уже достаточно.")))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts laying \the [stack] into \the [src]."), SPAN_NOTICE("[user] начинает закладывать [stack] в [src]."))
	if(!NSR_DO_AFTER(user, NSR_REBUILD_PART_TIME, src) || QDELETED(src) || !is_dead() || QDELETED(stack))
		return TRUE
	var/amount = min(rebuild_need(kind), stack.get_amount())
	if(amount <= 0 || !stack.use(amount))
		return TRUE
	rebuild_gain(kind, amount)
	rebuild_progress_message(user)
	return TRUE

/obj/machinery/submarine_reactor_core/proc/rebuild_add_pipe(obj/item/tool, mob/living/user)
	if(rebuild_pipe)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "\The [src] already has its pipe.", "Труба в [src] уже есть.")))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts fitting a pipe into \the [src]."), SPAN_NOTICE("[user] начинает вставлять трубу в [src]."))
	if(!NSR_DO_AFTER(user, NSR_REBUILD_PART_TIME, src) || QDELETED(src) || !is_dead() || rebuild_pipe || !user.unEquip(tool, src))
		return TRUE
	qdel(tool)
	rebuild_pipe = TRUE
	rebuild_progress_message(user)
	return TRUE

/obj/machinery/submarine_reactor_core/proc/rebuild_progress_message(mob/living/user)
	var/missing = rebuild_missing()
	if(missing)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "Still needed: [missing].", "Ещё нужно: [rebuild_missing(TRUE)].")))
	else
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "Everything is in place. Weld the vessel together.", "Всё на месте. Сварите сосуд.")))

/// Стержень СУЗ: только после сварки. Материал и износ запоминаются и достаются новому ядру.
/obj/machinery/submarine_reactor_core/proc/rebuild_add_rod(obj/item/submarine_control_rod/rod, mob/living/user)
	if(!rebuild_welded)
		var/missing = rebuild_missing()
		to_chat(user, SPAN_WARNING(nsr_trf(user, missing ? "The control rods go in last. Still missing: [missing]." : "The control rods go in last, after the vessel is welded.", missing ? "Стержни СУЗ ставятся в последнюю очередь. Ещё не хватает: [rebuild_missing(TRUE)]." : "Стержни СУЗ ставятся в последнюю очередь, после сварки сосуда.")))
		return TRUE
	if(length(rebuild_rods) >= NSR_ROD_COUNT)
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts installing a control rod drive of \the [src]."), SPAN_NOTICE("[user] начинает ставить привод стержня СУЗ в [src]."))
	if(!NSR_DO_AFTER(user, NSR_REBUILD_PART_TIME, src) || QDELETED(src) || !is_dead() || QDELETED(rod) || length(rebuild_rods) >= NSR_ROD_COUNT || !user.unEquip(rod, src))
		return TRUE
	if(!rebuild_rods)
		rebuild_rods = list()
	rebuild_rods += list(list("mat" = rod.rod_material, "wear" = rod.wear))
	qdel(rod)
	if(length(rebuild_rods) >= NSR_ROD_COUNT)
		rebuild_complete(user)
	else
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "Control rods installed: [length(rebuild_rods)] of [NSR_ROD_COUNT].", "Стержней СУЗ стоит: [length(rebuild_rods)] из [NSR_ROD_COUNT].")))
	return TRUE

/// Реактор готов: на месте разрушенного ядра встаёт новое (пустое, холодное, с полной водой), метка и привязки те же.
/obj/machinery/submarine_reactor_core/proc/rebuild_complete(mob/living/user)
	var/turf/T = get_turf(src)
	var/core_type = type
	var/id = reactor_id
	var/list/rods = rebuild_rods ? rebuild_rods.Copy() : list()
	for(var/obj/machinery/submarine_reactor_section/S in sections)
		S.color = null
	qdel(src)
	var/obj/machinery/submarine_reactor_core/fresh = new core_type(T)
	// Новое ядро при создании привязывает детали с меткой по умолчанию. Другая метка: привязываем заново.
	if(fresh.reactor_id != id)
		fresh.reactor_id = id
		fresh.link_parts()
	for(var/i in 1 to min(length(rods), NSR_ROD_COUNT))
		var/list/entry = rods[i]
		fresh.rod_mat[i] = entry["mat"]
		fresh.rod_wear[i] = entry["wear"]
	fresh.queue_icon_update()
	playsound(T, NS_SND_BUILT, 60, TRUE)
	fresh.nsr_visible(SPAN_NOTICE("\The [fresh] is rebuilt. The vessel is empty and cold: load the fuel and start it up the usual way."), SPAN_NOTICE("[fresh] перестроен. Сосуд пуст и холоден: загрузите топливо и запускайте как обычно."))

// ----------------------------------------------------------------------------
// ОСТОВЫ РАЗРУШЕННЫХ МАШИН (ревизия 77, просьба автора: всё построенное можно перестроить после взрыва реактора)
// ----------------------------------------------------------------------------
// Раньше взрыв просто удалял машину (стоковый /obj/machinery/ex_act), и без неё ничего не оставалось. Теперь машины подлодки (nsr_wreckable) при разрушении взрывом
// оставляют остов: тот же спрайт, но чёрный и обгоревший. Остов запоминает тип машины, поворот и метки. Перестройка: сварщик вырезает обгоревшее, затем сталь и кабель
// (сколько, зависит от машины), затем сварщик собирает машину заново: она встаёт новая, с теми же метками, и сама подключается к трубам.
// Не разрушаются ядро и секции реактора (у них своя перестройка выше), забортный приёмник (чинится сваркой), стеклянный бак (стекло), скрытые фланцы труб.

/obj/machinery/var/nsr_wreckable = FALSE

/obj/machinery/submarine_pressurizer
	nsr_wreckable = TRUE

/obj/machinery/submarine_makeup_pump
	nsr_wreckable = TRUE

/obj/machinery/submarine_cooling_pump
	nsr_wreckable = TRUE

/obj/machinery/submarine_steam_generator
	nsr_wreckable = TRUE

/obj/machinery/submarine_primary_pump
	nsr_wreckable = TRUE

/obj/machinery/submarine_dredge
	nsr_wreckable = TRUE

/obj/machinery/submarine_centrifuge
	nsr_wreckable = TRUE

/obj/machinery/rotating_alarm/submarine
	nsr_wreckable = TRUE

/obj/machinery/computer/submarine_reactor_console
	nsr_wreckable = TRUE

/obj/machinery/computer/submarine_turbine_console
	nsr_wreckable = TRUE

/obj/machinery/computer/submarine_water_console
	nsr_wreckable = TRUE

/obj/machinery/power/submarine_turbine_generator
	nsr_wreckable = TRUE

/obj/machinery/power/submarine_load_bank
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/binary/submarine_turbine_section
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/binary/submarine_relief_valve
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/binary/submarine_bypass_valve
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/binary/submarine_condenser
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/binary/submarine_feed_pump
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet
	nsr_wreckable = TRUE

/obj/machinery/atmospherics/valve/submarine_water
	nsr_wreckable = TRUE

/obj/machinery/submarine_deaerator
	nsr_wreckable = TRUE

/obj/machinery/submarine_blowdown_valve
	nsr_wreckable = TRUE

/// Скрытые фланцы водяной линии это часть машины, а не отдельный прибор: взрыв их не уничтожает.
/obj/machinery/atmospherics/unary/tank/submarine_water_port/ex_act(severity)
	return

/// Сколько стали и кабеля нужно, чтобы собрать машину этого типа. Возвращает list(сталь, кабель).
/proc/nsr_wreck_cost(path)
	if(ispath(path, /obj/machinery/submarine_steam_generator) || ispath(path, /obj/machinery/submarine_pressurizer) || ispath(path, /obj/machinery/submarine_primary_pump) \
		|| ispath(path, /obj/machinery/atmospherics/binary/submarine_turbine_section) || ispath(path, /obj/machinery/power/submarine_turbine_generator))
		return list(NSR_WRECK_STEEL_HEAVY, NSR_WRECK_CABLE_HEAVY)
	return list(NSR_WRECK_STEEL, NSR_WRECK_CABLE)

/// Присоединить только что собранную трубную машину к сетям: как это делает стоковая сборка трубы (atmos_init и build_network у неё и у соседей).
/proc/nsr_atmos_rejoin(obj/machinery/atmospherics/A)
	A.atmos_init()
	A.build_network()
	for(var/nv in list("node", "node1", "node2", "node3", "node4"))
		if(!(nv in A.vars))
			continue
		var/obj/machinery/atmospherics/N = A.vars[nv]
		if(istype(N))
			N.atmos_init()
			N.build_network()

/// Заменить разрушенную машину остовом. Возвращает TRUE, если остов оставлен (тогда машину не удаляют отдельно: она удаляется здесь).
/proc/nsr_make_wreck(obj/machinery/M)
	var/turf/T = get_turf(M)
	if(!T || QDELETED(M))
		return FALSE
	var/obj/structure/submarine_wreck/W = new(T)
	W.record(M)
	qdel(M)
	return TRUE

/// Остовы разрушенных машин (ревизия 77): пульты показывают, что разрушено и ждёт сборки.
GLOBAL_LIST_EMPTY(submarine_wrecks)

/// Машина сломана по стоковому признаку (reason_broken не пуст: здоровье на нуле, нет деталей и т. п.) (ревизия 77). Состояния для пульта показывают это вместо «нет питания».
/obj/machinery/proc/nsr_is_broken()
	return !!reason_broken

/// Названия всех разрушенных машин на лодке одной строкой (на языке зрителя), для красной строки пульта. Пустая строка, если остовов нет.
/proc/nsr_wreck_text()
	var/list/names = list()
	for(var/obj/structure/submarine_wreck/W in GLOB.submarine_wrecks)
		if(!QDELETED(W) && W.machine_name)
			names += nsr_ru(W.machine_name)
	return english_list(names, "", ", ", ", ")

/obj/structure/submarine_wreck
	name = "wrecked machine"
	desc = "The burnt, twisted wreck of a machine. With a welder, steel and cable it could be rebuilt."
	density = TRUE
	anchored = TRUE
	/// Тип машины, которая стояла здесь, её поворот и сдвиг спрайта.
	var/machine_path
	var/machine_dir = SOUTH
	var/machine_px = 0
	var/machine_py = 0
	/// Метки, которые надо вернуть новой машине (reactor_id и подобные).
	var/list/saved_vars
	/// Обгоревшее вырезано сваркой (первый шаг).
	var/cleared = FALSE
	var/steel_need = NSR_WRECK_STEEL
	var/cable_need = NSR_WRECK_CABLE
	var/steel_have = 0
	var/cable_have = 0
	/// Как называлась машина (для списка на пульте).
	var/machine_name

/obj/structure/submarine_wreck/Initialize()
	. = ..()
	GLOB.submarine_wrecks += src

/obj/structure/submarine_wreck/Destroy()
	GLOB.submarine_wrecks -= src
	return ..()

/// Запомнить машину и принять её вид (чёрный, обгоревший).
/obj/structure/submarine_wreck/proc/record(obj/machinery/M)
	machine_path = M.type
	machine_name = M.name
	machine_dir = M.dir
	machine_px = M.pixel_x
	machine_py = M.pixel_y
	saved_vars = list()
	for(var/k in list("reactor_id", "turbine_id", "id_tag"))
		if(k in M.vars)
			saved_vars[k] = M.vars[k]
	var/list/cost = nsr_wreck_cost(machine_path)
	steel_need = cost[1]
	cable_need = cost[2]
	appearance = M.appearance
	name = "wrecked [M.name]"
	desc = initial(desc)
	color = "#2b2b2b"
	density = TRUE
	anchored = TRUE

/// Чего ещё не хватает, одной строкой.
/obj/structure/submarine_wreck/proc/missing_text(mob/user)
	return nsr_trf(user, "Still needed: steel [max(steel_need - steel_have, 0)], cable [max(cable_need - cable_have, 0)].", "Ещё нужно: стали [max(steel_need - steel_have, 0)], кабеля [max(cable_need - cable_have, 0)].")

/obj/structure/submarine_wreck/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Обгоревший, искорёженный остов машины. Сварщиком, сталью и кабелем его можно собрать заново.")
	nsr_lang_for(user)
	if(!cleared)
		to_chat(user, SPAN_NOTICE(nsr_tr("First cut the burnt wreckage away with a welder.", "Сначала вырежьте обгоревшее сварщиком.")))
	else if(steel_have < steel_need || cable_have < cable_need)
		to_chat(user, SPAN_NOTICE(missing_text(user)))
	else
		to_chat(user, SPAN_NOTICE(nsr_tr("Everything is in place. Weld it together.", "Всё заложено. Осталось сварить.")))

/obj/structure/submarine_wreck/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(isWelder(tool))
		return weld(tool, user)
	if(istype(tool, /obj/item/stack/cable_coil))
		return add_material(tool, user, FALSE)
	if(istype(tool, /obj/item/stack/material))
		var/obj/item/stack/material/sheet = tool
		if(sheet.material && !sheet.reinf_material && sheet.material.name == MATERIAL_STEEL)
			return add_material(tool, user, TRUE)
	return ..()

/obj/structure/submarine_wreck/proc/add_material(obj/item/stack/stack, mob/living/user, is_steel)
	if(!cleared)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "First cut the burnt wreckage away with a welder.", "Сначала вырежьте обгоревшее сварщиком.")))
		return TRUE
	var/need = is_steel ? steel_need - steel_have : cable_need - cable_have
	if(need <= 0)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "There is enough of that already.", "Этого уже хватает.")))
		return TRUE
	var/amount = min(need, stack.get_amount())
	if(amount <= 0 || !stack.use(amount))
		return TRUE
	if(is_steel)
		steel_have += amount
	else
		cable_have += amount
	playsound(src, NS_SND_BUILT, 30, TRUE)
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "You lay [amount] in. [missing_text(user)]", "Вы заложили: [amount]. [missing_text(user)]")))
	return TRUE

/obj/structure/submarine_wreck/proc/weld(obj/item/weldingtool/welder, mob/living/user)
	var/building = cleared
	if(building && (steel_have < steel_need || cable_have < cable_need))
		to_chat(user, SPAN_WARNING(missing_text(user)))
		return TRUE
	if(!welder.remove_fuel(NSR_WRECK_FUEL, user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts welding \the [src]."), SPAN_NOTICE("[user] начинает варить [src]."), SPAN_NOTICE("You start welding \the [src]."), SPAN_NOTICE("Вы начинаете варить [src]."))
	playsound(src, NS_SND_WELD, 50, TRUE)
	if(!NSR_DO_AFTER(user, building ? NSR_WRECK_BUILD_TIME : NSR_WRECK_CUT_TIME, src))
		return TRUE
	if(!building)
		cleared = TRUE
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "You cut the burnt wreckage away. Now lay in steel and cable. [missing_text(user)]", "Вы вырезали обгоревшее. Теперь закладывайте сталь и кабель. [missing_text(user)]")))
		playsound(src, NS_SND_BUILT, 40, TRUE)
		return TRUE
	assemble(user)
	return TRUE

/// Собрать машину заново на месте остова.
/obj/structure/submarine_wreck/proc/assemble(mob/living/user)
	var/turf/T = get_turf(src)
	var/path = machine_path
	var/mdir = machine_dir
	var/mpx = machine_px
	var/mpy = machine_py
	var/list/marks = saved_vars
	qdel(src)
	var/obj/machinery/M = new path(T)
	M.set_dir(mdir)
	M.pixel_x = mpx
	M.pixel_y = mpy
	for(var/k in marks)
		M.vars[k] = marks[k]
	if(istype(M, /obj/machinery/atmospherics))
		nsr_atmos_rejoin(M)
	M.queue_icon_update()
	playsound(T, NS_SND_BUILT, 60, TRUE)
	M.nsr_visible(SPAN_NOTICE("\The [M] is rebuilt."), SPAN_NOTICE("[M] собрана заново."))

// ----------------------------------------------------------------------------
// ЗАПАСНОЙ ЯЩИК
// ----------------------------------------------------------------------------

/obj/item/stack/material/steel/submarine_spares
	amount = NSR_SPARES_STEEL

/obj/item/stack/cable_coil/submarine_spares
	amount = NSR_SPARES_CABLE

/obj/item/stack/material/glass/submarine_spares
	amount = NSR_SPARES_GLASS

/// Всё, чем чинят после аварии: сталь и кабель для остовов машин, стекло для бака, сварщик и куски труб.
/obj/structure/closet/crate/submarine_repair
	name = "repair supplies"
	desc = "Steel, cable, glass, a welder and spare pipe for rebuilding what an accident has wrecked."

/obj/structure/closet/crate/submarine_repair/WillContain()
	return list(
		/obj/item/stack/material/steel/submarine_spares = 1,
		/obj/item/stack/cable_coil/submarine_spares = 1,
		/obj/item/stack/material/glass/submarine_spares = 1,
		/obj/item/weldingtool = 1,
		/obj/item/pipe = 4
	)
