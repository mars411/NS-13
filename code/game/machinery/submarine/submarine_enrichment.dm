/*
	ДОБЫЧА И ОБОГАЩЕНИЕ ТОПЛИВА (ревизия 25).

	Цепочка по решению автора (16-17.11): сырьё берут со дна океана, а центрифуга делает из него ТВЭЛы. Работают с ним исследователи
	и логисты. Пока этих отделов нет, оба станка стоят в мастерской (карта ns13) и рядом с ядром (лаборатория).

	- /obj/machinery/submarine_dredge: донный сборщик. Включённый (и питаемый) копит конкреции в бункере: одна штука раз в
	  NSR_DREDGE_PERIOD секунд, тип выпадает по весам из nsr_ore_types (урана больше всего, цезия мало). Бункер на NSR_DREDGE_CAPACITY штук,
	  полный бункер выключает станок. Содержимое достаётся мешком (/obj/item/submarine_ore_sack). ЗАГЛУШКА: сборщик пока не привязан к
	  глубине и дну (нет состояния «лодка на грунте» или манипулятора ROV), он просто работает от питания.
	- /obj/item/submarine_ore_sack: мешок с конкрециями по типам. Высыпается в центрифугу кликом.
	- /obj/machinery/submarine_centrifuge: центрифуга. Запас по типам (до NSR_CENTRIFUGE_ORE_MAX), по рецепту из nsr_centrifuge_recipes
	  делает ТВЭЛ нужного изотопа за заданное время (на питании), ТВЭЛ выходит перед станком (по его dir).
	- Окна обоих станков общие: nano/templates/submarine_machine_panel.tmpl. Тексты приходят из кода уже на языке игрока (nsr_tr),
	  поэтому шаблон один на оба языка.

	Баланс (цифры в таблицах ниже, подберём по игре; ревизия 62 подняла выпуск, потому что автор сказал, что топлива очень мало): один сборщик
	даёт 4 конкреции в минуту, урана из них 2,4. Обогащённый ТВЭЛ стоит 5 конкреций урана (около 2 минут сборщика) и 90 секунд центрифуги;
	ядро из четырёх таких ТВЭЛов живёт около 40 минут на полных стержнях (расход урана около 0,5 конкреции в минуту), так что запас большой.
	Стержни СУЗ (ревизия 63): новые конкреции бора (12 из 131 по весу), гафния (6) и кадмия (10) идут на стержни из борной стали, гафния и кадмия
	(свойства в nsr_rod_types, submarine_fuel.dm); стержень отливается там же, в центрифуге.
	Переработка (ревизия 62): выгоревшие ТВЭЛы (от NSR_FUEL_WARN процентов) кладутся в центрифугу кликом, из двух выгоревших получается один
	МОКС-ТВЭЛ (мощность 0,9, реакция 1,4); так отработавшее топливо перестаёт быть только отходом.
*/

// Константы вынесены в _submarine_defines.dm: Dream Maker подключает файлы по алфавиту, и макрос должен быть известен до первого использования.

/// Типы конкреций: ключ - тип. weight: вес выпадения в сборщике, name/ru: название для окна, color: оттенок мешка.
var/global/list/nsr_ore_types = list(
	"uranium" = list("name" = "uranium nodules", "ru" = "урановые конкреции", "color" = "#9bbf5a", "weight" = 70),
	"thorium" = list("name" = "thorium nodules", "ru" = "ториевые конкреции", "color" = "#d8c26a", "weight" = 25),
	"cesium" = list("name" = "cesium nodules", "ru" = "цезиевые конкреции", "color" = "#79c7e8", "weight" = 8),
	"boron" = list("name" = "boron nodules", "ru" = "борные конкреции", "color" = "#7d8794", "weight" = 12),
	"hafnium" = list("name" = "hafnium nodules", "ru" = "гафниевые конкреции", "color" = "#8d8fa6", "weight" = 6),
	"cadmium" = list("name" = "cadmium nodules", "ru" = "кадмиевые конкреции", "color" = "#c9b36b", "weight" = 10)
)

/// Рецепты центрифуги по порядку кнопок. ore: тип сырья, cost: сколько конкреций, time: секунд.
var/global/list/nsr_centrifuge_recipes = list(
	list("id" = "natural", "ore" = "uranium", "cost" = 2, "time" = 30, "product" = /obj/item/submarine_fuel_element/natural, "name" = "Natural uranium", "ru" = "Природный уран"),
	list("id" = "enriched", "ore" = "uranium", "cost" = 5, "time" = 90, "product" = /obj/item/submarine_fuel_element, "name" = "Enriched uranium", "ru" = "Обогащённый уран"),
	list("id" = "thorium", "ore" = "thorium", "cost" = 3, "time" = 45, "product" = /obj/item/submarine_fuel_element/thorium, "name" = "Thorium", "ru" = "Торий"),
	list("id" = "cesium", "ore" = "cesium", "cost" = 3, "time" = 45, "product" = /obj/item/submarine_fuel_element/cesium, "name" = "Cesium", "ru" = "Цезий"),
	list("id" = "rod_boron", "ore" = "boron", "cost" = 2, "time" = 40, "product" = /obj/item/submarine_control_rod, "name" = "Boron steel rod", "ru" = "Стержень из борной стали"),
	list("id" = "rod_hafnium", "ore" = "hafnium", "cost" = 3, "time" = 60, "product" = /obj/item/submarine_control_rod/hafnium, "name" = "Hafnium rod", "ru" = "Стержень из гафния"),
	list("id" = "rod_cadmium", "ore" = "cadmium", "cost" = 2, "time" = 40, "product" = /obj/item/submarine_control_rod/cadmium, "name" = "Cadmium rod", "ru" = "Стержень из кадмия"),
	list("id" = "mox", "ore" = "spent", "cost" = 2, "time" = 60, "product" = /obj/item/submarine_fuel_element/mox, "name" = "MOX fuel (reprocessing)", "ru" = "МОКС-топливо (переработка)")
)

/// Сырьё центрифуги, которое не конкреции: выгоревшие ТВЭЛы (ключ "spent"), их кладут руками.
/proc/nsr_stock_name(type)
	if(type == "spent")
		return nsr_tr("spent fuel elements", "выгоревшие ТВЭЛы")
	return nsr_ore_name(type)

/// Сколько сырья данного типа влезает в запас центрифуги.
/proc/nsr_stock_max(type)
	return (type == "spent") ? NSR_CENTRIFUGE_SPENT_MAX : NSR_CENTRIFUGE_ORE_MAX

/// Название типа сырья на языке игрока (nsr_lang_for() уже вызвана).
/proc/nsr_ore_name(ore)
	var/list/info = nsr_ore_types[ore]
	return info ? nsr_tr(info["name"], info["ru"]) : ore

/// Строка вида «5 урановые конкреции, 2 ториевые конкреции» по списку количеств, или «пусто».
/proc/nsr_ore_summary(list/counts)
	var/list/parts = list()
	for(var/ore in nsr_ore_types)
		if(counts[ore] > 0)
			parts += "[counts[ore]] [nsr_ore_name(ore)]"
	return length(parts) ? jointext(parts, ", ") : nsr_tr("nothing", "ничего")

/// Один «ряд» окна: подпись, текст, цвет (good, average, bad или пусто).
/proc/nsr_row(label, text, cls = "")
	return list("label" = label, "text" = text, "cls" = cls)

/// Одна кнопка окна: подпись, действие, аргумент, недоступна ли, нажата ли.
/proc/nsr_button(label, action, arg = "", disabled = FALSE, selected = FALSE)
	return list("label" = label, "action" = action, "arg" = arg, "disabled" = disabled, "selected" = selected)


// ---------------------------------------------------------------- мешок

/obj/item/submarine_ore_sack
	name = "nodule sack"
	desc = "A sack of seabed nodules."
	// Временно: комок руды из стока, окрашенный в цвет сырья. Заменить своим.
	icon = 'icons/obj/materials/ore.dmi'
	icon_state = "lump"
	color = "#7f8a66"
	w_class = ITEM_SIZE_NORMAL
	/// Тип сырья -> сколько конкреций в мешке.
	var/list/ore

/obj/item/submarine_ore_sack/Initialize()
	. = ..()
	if(!ore)
		ore = list()
	for(var/type in nsr_ore_types)
		if(isnull(ore[type]))
			ore[type] = 0
	update_label()

/obj/item/submarine_ore_sack/proc/total()
	var/sum = 0
	for(var/type in ore)
		sum += ore[type]
	return sum

/obj/item/submarine_ore_sack/proc/update_label()
	SetName("nodule sack ([total()])")
	var/list/parts = list()
	for(var/type in nsr_ore_types)
		if(ore[type] > 0)
			var/list/info = nsr_ore_types[type]
			parts += "[ore[type]] [info["name"]]"
	desc = "A sack of seabed nodules: [length(parts) ? jointext(parts, ", ") : "empty"]. Pour it into the isotope centrifuge."


/// Для карт-полигонов: мешок с запасом конкреций, чтобы проверить центрифугу, не ждать сборщика.
/obj/item/submarine_ore_sack/test
	ore = list("uranium" = 12, "thorium" = 6, "cesium" = 4, "boron" = 6, "hafnium" = 3, "cadmium" = 4)

// ---------------------------------------------------------------- донный сборщик

/obj/machinery/submarine_dredge
	name = "seabed dredge"
	desc = "A suction manipulator on the keel hatch. While it runs it rakes nodules off the seabed into its hopper. Touch it for the controls."
	// Временно: голова бура из стока, окрашенная в синий. Заменить своим.
	icon = 'icons/obj/machines/mining/mining_drill.dmi'
	icon_state = "mining_drill"
	color = "#6f9fb3"
	density = TRUE
	anchored = TRUE
	construct_state = null
	use_power = POWER_USE_IDLE
	idle_power_usage = 30
	active_power_usage = NSR_DREDGE_POWER
	power_channel = EQUIP
	interact_offline = TRUE
	/// Включён ли сборщик (он может стоять без питания, тогда не собирает).
	var/running = FALSE
	/// Секунды до следующей конкреции.
	var/progress = 0
	/// Тип сырья -> сколько конкреций в бункере.
	var/list/hopper

/obj/machinery/submarine_dredge/Initialize()
	. = ..()
	hopper = list()
	for(var/type in nsr_ore_types)
		hopper[type] = 0

/obj/machinery/submarine_dredge/proc/hopper_total()
	var/sum = 0
	for(var/type in hopper)
		sum += hopper[type]
	return sum

/obj/machinery/submarine_dredge/proc/set_running(state)
	running = state
	if(!running)
		progress = 0
	update_use_power(running ? POWER_USE_ACTIVE : POWER_USE_IDLE)
	update_icon()

/obj/machinery/submarine_dredge/on_update_icon()
	// В стоке "mining_drill_active" это только накладка (движущаяся часть), а не целый спрайт: ставили её как icon_state, и половина сборщика пропадала (ревизия 64).
	ClearOverlays()
	if(running && !inoperable())
		icon_state = "mining_drill_braced"
		AddOverlays("mining_drill_active")
		var/status = clamp(round((hopper_total() / NSR_DREDGE_CAPACITY) * 4), 0, 3)
		AddOverlays(emissive_appearance(icon, "mining_drill_lights_[status]"))
		AddOverlays("mining_drill_lights_[status]")
	else
		icon_state = "mining_drill"

/obj/machinery/submarine_dredge/Process(wait)
	if(!running || inoperable())
		return
	if(hopper_total() >= NSR_DREDGE_CAPACITY)
		set_running(FALSE)
		nsr_visible(SPAN_NOTICE("\The [src] shuts down: the hopper is full."), SPAN_NOTICE("[src] останавливается: бункер полон."))
		SSnano.update_uis(src)
		return
	progress += clamp(wait / 10, 0.5, 5)
	var/changed = FALSE
	while(progress >= NSR_DREDGE_PERIOD && hopper_total() < NSR_DREDGE_CAPACITY)
		progress -= NSR_DREDGE_PERIOD
		var/list/weights = list()
		for(var/type in nsr_ore_types)
			var/list/info = nsr_ore_types[type]
			weights[type] = info["weight"]
		hopper[pickweight(weights)]++
		changed = TRUE
	if(changed)
		SSnano.update_uis(src)

/obj/machinery/submarine_dredge/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/obj/machinery/submarine_dredge/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_machine_panel.tmpl", nsr_tr("Seabed dredge", "Донный сборщик"), 460, 360)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/submarine_dredge/proc/build_ui_data()
	var/list/data = list()
	data["langLabel"] = nsr_tr("Русский", "English")
	data["title"] = nsr_tr("Seabed dredge", "Донный сборщик")
	data["note"] = nsr_tr("It rakes nodules off the seabed while it runs: one every [NSR_DREDGE_PERIOD] s, mostly uranium, less thorium, rarely cesium, and a few metals for control rods (boron, hafnium, cadmium). Take them out as a sack and pour the sack into the isotope centrifuge.", \
		"Пока работает, сгребает со дна конкреции: одну раз в [NSR_DREDGE_PERIOD] с, больше всего урана, меньше тория, редко цезия и немного металлов для стержней СУЗ (бор, гафний, кадмий). Достаньте их мешком и высыпьте мешок в центрифугу изотопов.")
	var/list/rows = list()
	var/status_text
	var/status_class
	if(inoperable())
		status_text = nsr_tr("NO POWER (check the APC of the room)", "НЕТ ПИТАНИЯ (проверьте щиток помещения)")
		status_class = "bad"
	else if(!running)
		status_text = nsr_tr("STOPPED", "ВЫКЛЮЧЕН")
		status_class = "average"
	else
		status_text = nsr_tr("DREDGING", "СБОР")
		status_class = "good"
	rows += list(nsr_row(nsr_tr("Status:", "Состояние:"), status_text, status_class))
	var/total = hopper_total()
	rows += list(nsr_row(nsr_tr("Hopper:", "Бункер:"), "[total] / [NSR_DREDGE_CAPACITY]", (total >= NSR_DREDGE_CAPACITY) ? "bad" : ""))
	rows += list(nsr_row(nsr_tr("Contents:", "Содержимое:"), nsr_ore_summary(hopper)))
	if(running && !inoperable() && total < NSR_DREDGE_CAPACITY)
		data["hasProgress"] = TRUE
		data["progress"] = round(100 * progress / NSR_DREDGE_PERIOD)
		data["progressLabel"] = nsr_tr("Next nodule:", "Следующая конкреция:")
	else
		data["hasProgress"] = FALSE
	data["rows"] = rows
	data["buttons"] = list(
		nsr_button(running ? nsr_tr("Stop", "Остановить") : nsr_tr("Start", "Запустить"), "toggle", "", (!running && total >= NSR_DREDGE_CAPACITY), running),
		nsr_button(nsr_tr("Take everything out (sack)", "Достать всё (мешок)"), "take", "", total <= 0)
	)
	return data

/obj/machinery/submarine_dredge/OnTopic(mob/user, href_list, datum/topic_state/state)
	var/action = href_list["action"]
	nsr_lang_for(user)
	if(action == "lang")
		nsr_lang_toggle(user)
		SSnano.close_user_uis(user, src, "main")
		ui_interact(user)
		return TOPIC_HANDLED
	if(action == "toggle")
		if(!running && hopper_total() >= NSR_DREDGE_CAPACITY)
			to_chat(user, SPAN_WARNING(nsr_tr("The hopper is full. Take the nodules out first.", "Бункер полон. Сначала достаньте конкреции.")))
			return TOPIC_HANDLED
		set_running(!running)
		return TOPIC_REFRESH
	if(action == "take")
		if(hopper_total() <= 0)
			return TOPIC_HANDLED
		var/obj/item/submarine_ore_sack/sack = new(get_turf(user))
		for(var/type in nsr_ore_types)
			sack.ore[type] = hopper[type]
			hopper[type] = 0
		sack.update_label()
		user.put_in_hands(sack)
		to_chat(user, SPAN_NOTICE(nsr_tr("You pour the hopper into a sack.", "Вы высыпаете бункер в мешок.")))
		return TOPIC_REFRESH
	return TOPIC_NOACTION


// ---------------------------------------------------------------- центрифуга

/obj/machinery/submarine_centrifuge
	name = "isotope centrifuge"
	desc = "A cascade of ultracentrifuges that cleans seabed nodules, spins the isotopes apart and casts TVEL fuel elements and control rods. Pour a nodule sack into it; the product comes out in front."
	// Временно: печь из стока, окрашенная в серо-стальной. Заменить своим.
	icon = 'icons/obj/machines/mining/mining_machines.dmi'
	icon_state = "furnace_0"
	color = "#8aa6b8"
	density = TRUE
	anchored = TRUE
	construct_state = null
	use_power = POWER_USE_IDLE
	idle_power_usage = 50
	active_power_usage = NSR_CENTRIFUGE_POWER
	power_channel = EQUIP
	interact_offline = TRUE
	/// Тип сырья -> запас в центрифуге.
	var/list/stock
	/// id рецепта в работе или null.
	var/job
	/// Сколько секунд работает текущая партия и сколько ей нужно.
	var/progress = 0
	var/job_time = 0

/obj/machinery/submarine_centrifuge/Initialize()
	. = ..()
	stock = list()
	for(var/type in nsr_ore_types)
		stock[type] = 0
	stock["spent"] = 0

/obj/machinery/submarine_centrifuge/proc/get_recipe(id)
	for(var/list/recipe in nsr_centrifuge_recipes)
		if(recipe["id"] == id)
			return recipe

/obj/machinery/submarine_centrifuge/proc/set_job(id, time)
	job = id
	job_time = time
	progress = 0
	update_use_power(job ? POWER_USE_ACTIVE : POWER_USE_IDLE)
	update_icon()

/obj/machinery/submarine_centrifuge/on_update_icon()
	icon_state = (job && !inoperable()) ? "furnace_1" : "furnace_0"

/obj/machinery/submarine_centrifuge/use_tool(obj/item/tool, mob/user, click_params)
	if(istype(tool, /obj/item/submarine_ore_sack))
		nsr_lang_for(user)
		return load_sack(tool, user)
	if(istype(tool, /obj/item/submarine_fuel_element))
		nsr_lang_for(user)
		return load_spent(tool, user)
	return ..()

/// Положить выгоревший ТВЭЛ на переработку (ревизия 62). Принимает только выгоревшие от NSR_FUEL_WARN процентов.
/obj/machinery/submarine_centrifuge/proc/load_spent(obj/item/submarine_fuel_element/E, mob/user)
	if(E.burnup < NSR_FUEL_WARN)
		to_chat(user, SPAN_WARNING(nsr_tr("\The [E] still has life in it: only elements burned past [NSR_FUEL_WARN] % go into reprocessing.", "В [E] ещё много топлива: на переработку идут только ТВЭЛы, выгоревшие больше чем на [NSR_FUEL_WARN] %.")))
		return TRUE
	if(stock["spent"] >= NSR_CENTRIFUGE_SPENT_MAX)
		to_chat(user, SPAN_WARNING(nsr_tr("\The [src] already holds as many spent elements as it can take.", "В центрифуге уже столько выгоревших ТВЭЛов, сколько влезает.")))
		return TRUE
	if(!user.unEquip(E, src))
		return TRUE
	qdel(E)
	stock["spent"]++
	user.nsr_visible(SPAN_NOTICE("\The [user] feeds a spent fuel element into \the [src]."), SPAN_NOTICE("[user] загружает выгоревший ТВЭЛ в [src]."))
	playsound(src, 'sound/machines/ping.ogg', 30, TRUE)
	SSnano.update_uis(src)
	ui_interact(user)
	return TRUE

/// Высыпать мешок: сколько влезет по каждому типу, остаток остаётся в мешке.
/obj/machinery/submarine_centrifuge/proc/load_sack(obj/item/submarine_ore_sack/sack, mob/user)
	var/moved = 0
	for(var/type in nsr_ore_types)
		var/n = min(NSR_CENTRIFUGE_ORE_MAX - stock[type], sack.ore[type])
		if(n <= 0)
			continue
		stock[type] += n
		sack.ore[type] -= n
		moved += n
	if(!moved)
		to_chat(user, SPAN_WARNING(nsr_tr("Nothing goes in: the sack is empty or \the [src] is full of that material.", "Ничего не помещается: мешок пуст или центрифуга уже полна этого сырья.")))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] pours \a [sack] into \the [src]."), SPAN_NOTICE("[user] высыпает [sack] в [src]."))
	playsound(src, 'sound/effects/rustle1.ogg', 40, TRUE)
	sack.update_label()
	if(sack.total() <= 0)
		user.unEquip(sack)
		qdel(sack)
	SSnano.update_uis(src)
	ui_interact(user)
	return TRUE

/obj/machinery/submarine_centrifuge/proc/start_job(id, mob/user)
	if(job)
		return
	var/list/recipe = get_recipe(id)
	if(!recipe)
		return
	if(inoperable())
		to_chat(user, SPAN_WARNING(nsr_tr("\The [src] has no power.", "У центрифуги нет питания.")))
		return
	if(stock[recipe["ore"]] < recipe["cost"])
		to_chat(user, SPAN_WARNING(nsr_tr("Not enough material for that.", "Не хватает сырья.")))
		return
	stock[recipe["ore"]] -= recipe["cost"]
	set_job(id, recipe["time"])

/obj/machinery/submarine_centrifuge/proc/cancel_job()
	var/list/recipe = get_recipe(job)
	if(recipe)
		stock[recipe["ore"]] = min(nsr_stock_max(recipe["ore"]), stock[recipe["ore"]] + recipe["cost"])
	set_job(null, 0)

/obj/machinery/submarine_centrifuge/proc/finish_job()
	var/list/recipe = get_recipe(job)
	set_job(null, 0)
	if(!recipe)
		return
	var/turf/out = get_step(src, dir)
	if(!out || out.density)
		out = get_turf(src)
	var/product_type = recipe["product"]
	var/obj/item/product = new product_type(out)
	playsound(src, 'sound/machines/ping.ogg', 50, TRUE)
	nsr_visible(SPAN_NOTICE("\The [src] pings and pushes out \a [product]."), SPAN_NOTICE("[src] звякает и выталкивает [product]."))

/obj/machinery/submarine_centrifuge/Process(wait)
	if(!job)
		return
	if(inoperable())
		update_icon()
		return
	progress += clamp(wait / 10, 0.5, 5)
	if(progress >= job_time)
		finish_job()
	update_icon()
	SSnano.update_uis(src)

/obj/machinery/submarine_centrifuge/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/obj/machinery/submarine_centrifuge/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_machine_panel.tmpl", nsr_tr("Isotope centrifuge", "Центрифуга изотопов"), 480, 620)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/submarine_centrifuge/proc/build_ui_data()
	var/list/data = list()
	data["langLabel"] = nsr_tr("Русский", "English")
	data["title"] = nsr_tr("Isotope centrifuge", "Центрифуга изотопов")
	data["note"] = nsr_tr("Pour a nodule sack into the machine (click it with the sack), then pick a product: a fuel element or a control rod. Spent fuel elements (burned past [NSR_FUEL_WARN] %) go in by a click too: two of them make one MOX element. The product comes out in front of the machine. It needs power while it spins.", \
		"Высыпьте в машину мешок с конкрециями (кликните по ней мешком) и выберите продукт: ТВЭЛ или стержень СУЗ. Выгоревшие ТВЭЛы (больше [NSR_FUEL_WARN] %) тоже кладутся кликом: из двух получается один МОКС-ТВЭЛ. Продукт выходит перед машиной. Пока крутит, нужно питание.")
	var/list/rows = list()
	var/list/recipe = job ? get_recipe(job) : null
	var/status_text
	var/status_class
	if(inoperable())
		status_text = nsr_tr("NO POWER (check the APC of the room)", "НЕТ ПИТАНИЯ (проверьте щиток помещения)")
		status_class = "bad"
	else if(!job)
		status_text = nsr_tr("IDLE", "ЖДЁТ")
		status_class = "average"
	else
		status_text = nsr_tr("SPINNING: [recipe ? recipe["name"] : ""]", "КРУТИТ: [recipe ? recipe["ru"] : ""]")
		status_class = "good"
	rows += list(nsr_row(nsr_tr("Status:", "Состояние:"), status_text, status_class))
	// Запас по типам сырья одной компактной карточкой в две колонки (ревизия 63: типов стало девять).
	var/list/stock_rows = list()
	for(var/type in nsr_ore_types)
		stock_rows += list(list("label" = "[nsr_ore_name(type)]:", "text" = "[stock[type]] / [NSR_CENTRIFUGE_ORE_MAX]"))
	stock_rows += list(list("label" = "[nsr_stock_name("spent")]:", "text" = "[stock["spent"]] / [NSR_CENTRIFUGE_SPENT_MAX]"))
	data["stock"] = stock_rows
	data["stockLabel"] = nsr_tr("Stock", "Запас")
	if(job)
		data["hasProgress"] = TRUE
		data["progress"] = round(100 * progress / max(1, job_time))
		data["progressLabel"] = nsr_tr("Batch:", "Партия:")
	else
		data["hasProgress"] = FALSE
	data["rows"] = rows
	var/list/buttons = list()
	for(var/list/r in nsr_centrifuge_recipes)
		var/label = (r["ore"] == "spent") ? nsr_tr("[r["name"]]: [r["cost"]] spent elements, [r["time"]] s", "[r["ru"]]: [r["cost"]] выгор. ТВЭЛа, [r["time"]] с") : nsr_tr("[r["name"]]: [r["cost"]] nodules, [r["time"]] s", "[r["ru"]]: [r["cost"]] конкр., [r["time"]] с")
		buttons += list(nsr_button(label, "make", r["id"], (job || stock[r["ore"]] < r["cost"]), (job == r["id"])))
	if(job)
		buttons += list(nsr_button(nsr_tr("Cancel the batch (the material comes back)", "Отменить партию (сырьё вернётся)"), "cancel"))
	data["buttons"] = buttons
	return data

/obj/machinery/submarine_centrifuge/OnTopic(mob/user, href_list, datum/topic_state/state)
	var/action = href_list["action"]
	nsr_lang_for(user)
	if(action == "lang")
		nsr_lang_toggle(user)
		SSnano.close_user_uis(user, src, "main")
		ui_interact(user)
		return TOPIC_HANDLED
	if(action == "make")
		start_job(href_list["arg"], user)
		return TOPIC_REFRESH
	if(action == "cancel")
		if(job)
			cancel_job()
		return TOPIC_REFRESH
	return TOPIC_NOACTION
