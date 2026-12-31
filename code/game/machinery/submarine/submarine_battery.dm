/*
	МАССИВ СВИНЦОВЫХ БАТАРЕЙ (ревизия 51, переделан в ревизии 75)

	Энергию лодки запасают свинцовые аккумуляторы (GDD 5.1). Это массив: корпус на стоковом накопителе
	(/obj/machinery/power/smes/buildable), у которого роль катушек играют **свинцовые элементы**
	(/obj/item/stock_parts/smes_coil/submarine_lead_cell). Ёмкость и токи массива это сумма его элементов: NS_BATTERY_CELL_CAPACITY
	и NS_BATTERY_CELL_IO на элемент, до NS_BATTERY_CELLS_MAX элементов. Массив строится с нуля стоковым путём: каркас машины,
	плата (/obj/item/stock_parts/circuitboard/submarine_battery_array), кабель и элементы; недостающие элементы дособирают в готовый
	массив (панель открыть отвёрткой). Логику заряда, разряда, терминалы и окно мы не переписываем.

	Реализм: зарядка идёт с потерями (КПД NS_BATTERY_EFF), поэтому круговой КПД массива около 85%: из сети берётся больше, чем
	кладётся в элементы. Массив заряжается от избытка генератора и отдаёт ток последним, когда генераторов не хватает.
	Ёмкость сильно уменьшена против ревизии 61 (там было 80 кВт*ч на восемь батарей, час хода): теперь два массива по три элемента
	дают 12 кВт*ч, а на пусковой нагрузке 28 кВт примерно 13 минут при старте на половине заряда. Хода хватает, чтобы вывести реактор
	на мощность, но не на всё плавание.

	Терминал стоит на соседней клетке и смотрит на массив; кабель под массивом и под терминалом лежат на одной сети (магистраль
	палубы 3), так что генератор турбины видит зарядку массива как часть нагрузки.

	Ревизия 61: свой спрайт (icons/obj/machines/power/submarine_battery.dmi, те же состояния, что у стокового накопителя, поэтому
	update_icon из стока работает без правок) и своё окно (nano/templates/submarine_battery_panel.tmpl и _en): заряд, зарядка и
	отдача карточками, время до пустой и до полной, кнопки режима и токов. Стоковые ключи Topic (cmode, online, reboot, input,
	output) работают как раньше; новые nsb_in и nsb_out сдвигают предел тока на кВт, nsb_lang переключает язык окна.
*/

/// Свинцовый элемент: заменяет катушку в массиве батарей (ревизия 75). Тяжёлый, ёмкий, токи скромные.
/obj/item/stock_parts/smes_coil/submarine_lead_cell
	name = "lead-acid cell bank"
	desc = "A heavy sealed block of lead-acid cells. It stores a lot of energy for its size, but charges and discharges slowly. Cells go into a lead battery array."
	icon = 'icons/obj/submarine_lead_cell.dmi'
	icon_state = "lead_cell"
	base_type = /obj/item/stock_parts/smes_coil/submarine_lead_cell
	ChargeCapacity = NS_BATTERY_CELL_CAPACITY
	IOCapacity = NS_BATTERY_CELL_IO

/obj/item/stock_parts/smes_coil/submarine_lead_cell/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый герметичный блок свинцовых аккумуляторов. Хранит много энергии для своего размера, но заряжается и отдаёт ток неспешно. Элементы ставят в массив свинцовых батарей.")

/// Плата массива свинцовых батарей: из каркаса, платы, элементов и кабеля строится массив с нуля (ревизия 75).
/obj/item/stock_parts/circuitboard/submarine_battery_array
	name = "circuit board (lead battery array)"
	build_path = /obj/machinery/power/smes/buildable/submarine_battery_array
	board_type = "machine"
	origin_tech = list(TECH_POWER = 3, TECH_ENGINEERING = 3)
	req_components = list(/obj/item/stock_parts/smes_coil/submarine_lead_cell = 2, /obj/item/stack/cable_coil = 30)
	additional_spawn_components = list(
		/obj/item/stock_parts/console_screen = 1,
		/obj/item/stock_parts/keyboard = 1
	)

/// Ящик для достройки массива: плата, каркас не нужен (его собирают из стали), четыре запасных элемента и кабель.
/obj/structure/closet/crate/submarine_battery_parts
	name = "battery parts crate"
	desc = "A circuit board and spare lead cells for building or expanding a lead battery array."
	closet_appearance = /singleton/closet_appearance/crate/plastic

/obj/structure/closet/crate/submarine_battery_parts/WillContain()
	return list(
		/obj/item/stock_parts/circuitboard/submarine_battery_array = 1,
		/obj/item/stock_parts/smes_coil/submarine_lead_cell = 2,
		/obj/item/stack/cable_coil = 2
	)

/// Чертежи для станков (ревизия 75). Свинца как материала в игре ещё нет, поэтому элемент пока из стали и стекла.
/datum/design/circuit/submarine_battery_array
	name = "lead battery array"
	desc = "Allows for the construction of circuit boards used to build a lead battery array."
	id = "submarine_battery_array"
	req_tech = list(TECH_POWER = 3, TECH_ENGINEERING = 3)
	build_path = /obj/item/stock_parts/circuitboard/submarine_battery_array
	sort_string = "JBABC"

/datum/design/item/submarine_lead_cell
	name = "lead-acid cell bank"
	desc = "A heavy block of lead-acid cells for a lead battery array."
	id = "submarine_lead_cell"
	req_tech = list(TECH_POWER = 3, TECH_MATERIAL = 2)
	materials = list(MATERIAL_STEEL = 4000, MATERIAL_GLASS = 500)
	build_path = /obj/item/stock_parts/smes_coil/submarine_lead_cell
	sort_string = "VAXAE"

/obj/machinery/power/smes/buildable/submarine_battery_array
	name = "lead battery array"
	desc = "A rack of lead-acid cell banks in a sealed steel case: the submarine's energy reserve. The generator charges it, and it feeds the grid when the generator cannot keep up. Charging loses some energy as heat."
	// Ревизия 53: окно и справка без «SMES» (окно берёт заголовок из ui_title, справка из machine_name и machine_desc).
	ui_title = "Lead Battery Array"
	machine_name = "lead battery array"
	machine_desc = "A rack of lead-acid cell banks that stores the submarine's energy. It charges from the generator's surplus and feeds the grid when the generator cannot keep up. Capacity and current limits come from the installed cells, and charging loses a share of the energy as heat."
	// Ревизия 61: свой спрайт (стоковый корпус перекрашен, индикаторы те же), состояния и их имена совпадают со стоковым накопителем.
	icon = 'icons/obj/machines/power/submarine_battery.dmi'
	overlay_icon = 'icons/obj/machines/power/submarine_battery.dmi'
	base_type = /obj/machinery/power/smes/buildable/submarine_battery_array
	maximum_component_parts = list(/obj/item/stock_parts/smes_coil = NS_BATTERY_CELLS_MAX, /obj/item/stock_parts = 15)

/// Зарядка с потерями (ревизия 75): в элементы ложится NS_BATTERY_EFF от взятого из сети, остальное уходит теплом.
/obj/machinery/power/smes/buildable/submarine_battery_array/input_power(percentage)
	var/to_input = clamp(target_load * (percentage / 100), 0, target_load)
	input_available = 0
	inputting = 0
	for(var/obj/item/stock_parts/power/terminal/term in power_components)
		var/datum/powernet/net = term.terminal?.powernet
		if(!net)
			continue
		// Батареи не заряжают друг друга и сами себя: берётся только то, что сверх нагрузки дают генераторы,
		// а отданное в эту сеть накопителями (smes_avail) в избыток не входит.
		var/surplus = max(0, net.avail - net.smes_avail - net.load)
		var/inputted = term.use_power_oneoff(src, min(to_input, surplus), power_channel)
		add_charge(inputted * NS_BATTERY_EFF)
		input_available += inputted
	if(input_available > 0)
		inputting = (input_available >= target_load) ? 2 : 1

/// Сколько свинцовых элементов стоит в массиве.
/obj/machinery/power/smes/buildable/submarine_battery_array/proc/cell_count()
	var/n = 0
	for(var/obj/item/stock_parts/smes_coil/submarine_lead_cell/C in component_parts)
		n++
	return n

/obj/machinery/power/smes/buildable/submarine_battery_array/examine(mob/user, distance)
	. = ..()
	if(distance > 3)
		return
	var/percent = capacity ? round(100 * charge / capacity) : 0
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "Charge: [percent]%, [cell_count()] of [NS_BATTERY_CELLS_MAX] cells installed.", "Заряд: [percent] %, установлено элементов: [cell_count()] из [NS_BATTERY_CELLS_MAX].")))
	nsr_examine_ru(user, "Стойка блоков свинцовых аккумуляторов в герметичном стальном корпусе: запас энергии лодки. Генератор заряжает её, а когда генераторов не хватает, массив отдаёт ток в сеть. Ёмкость и предельные токи зависят от числа установленных элементов, зарядка идёт с потерями на нагрев.")

/// Массив, расставленный на карте: три элемента, зарядка и отдача включены, заряд в начале раунда NS_BATTERY_START.
/obj/machinery/power/smes/buildable/submarine_battery_array/mapped
	uncreated_component_parts = list(/obj/item/stock_parts/smes_coil/submarine_lead_cell = NS_BATTERY_CELLS_START)

/obj/machinery/power/smes/buildable/submarine_battery_array/mapped/Initialize()
	. = ..()
	input_attempt = TRUE
	output_attempt = TRUE
	input_level = clamp(NS_BATTERY_INPUT, 0, input_level_max)
	output_level = clamp(NS_BATTERY_OUTPUT, 0, output_level_max)
	charge = capacity * NS_BATTERY_START
	update_icon()

// ---------------------------------------------------------------- окно (ревизия 61)

/obj/machinery/power/smes/buildable/submarine_battery_array/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, nsr_tr("submarine_battery_panel_en.tmpl", "submarine_battery_panel.tmpl"), nsr_tr("Lead battery bank", "Свинцовая батарея"), 540, 560)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/// Данные окна: числа в кВт и кВт*ч, состояние и его цвет уже на языке игрока.
/obj/machinery/power/smes/buildable/submarine_battery_array/proc/build_ui_data()
	var/list/data = list()
	var/pct = Percentage()
	data["nameTag"] = name_tag
	data["cells"] = cell_count()
	data["cellsMax"] = NS_BATTERY_CELLS_MAX
	data["effPct"] = round(NS_BATTERY_EFF * 100)
	data["pct"] = pct
	data["pctClass"] = pct >= 50 ? "good" : (pct >= 20 ? "average" : "bad")
	data["kwh"] = round(charge / 1000, 0.1)
	data["kwhMax"] = round(capacity / 1000, 0.1)
	data["inMode"] = input_attempt ? 1 : 0
	data["inLevel"] = round(input_level / 1000, 0.1)
	data["inMax"] = round(input_level_max / 1000)
	data["inLoad"] = round(input_available / 1000, 0.1)
	data["outOnline"] = output_attempt ? 1 : 0
	data["outLevel"] = round(output_level / 1000, 0.1)
	data["outMax"] = round(output_level_max / 1000)
	data["outLoad"] = round(output_used / 1000, 0.1)
	data["failTime"] = failure_timer * 2
	// Запас хода и время до полной: заряд в Вт*ч, ток в Вт.
	data["minLeft"] = (outputting && output_used > 0) ? min(round(charge / output_used * 60), 9999) : -1
	data["minFull"] = (inputting && input_available > 0 && charge < capacity) ? min(round((capacity - charge) / input_available * 60), 9999) : -1
	var/state_text
	var/state_class
	if(failure_timer > 0)
		state_text = nsr_tr("POWER FAULT", "СБОЙ")
		state_class = "bad"
	else if(!input_attempt && !output_attempt)
		state_text = nsr_tr("OFFLINE", "ОТКЛЮЧЕНА")
		state_class = "average"
	else if(charge <= 0)
		state_text = nsr_tr("EMPTY", "ПУСТА")
		state_class = "bad"
	else if(outputting && output_used > 0)
		state_text = nsr_tr("DISCHARGING", "ОТДАЁТ ТОК")
		state_class = "average"
	else if(inputting && input_available > 0 && charge < capacity)
		state_text = nsr_tr("CHARGING", "ЗАРЯЖАЕТСЯ")
		state_class = "good"
	else if(charge >= capacity)
		state_text = nsr_tr("FULL", "ПОЛНА")
		state_class = "good"
	else
		state_text = nsr_tr("READY", "ГОТОВА")
		state_class = "good"
	data["stateText"] = state_text
	data["stateClass"] = state_class
	return data

/obj/machinery/power/smes/buildable/submarine_battery_array/Topic(href, href_list)
	if(..())
		return 1
	nsr_lang_for(usr)
	if(href_list["nsb_lang"])
		nsr_lang_toggle(usr)
		SSnano.close_user_uis(usr, src, "main")
		ui_interact(usr)
		return 1
	if(href_list["nsb_in"])
		input_level = clamp(input_level + text2num(href_list["nsb_in"]) * 1000, 0, input_level_max)
		return 1
	if(href_list["nsb_out"])
		output_level = clamp(output_level + text2num(href_list["nsb_out"]) * 1000, 0, output_level_max)
		return 1
