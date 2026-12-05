/*
	АККУМУЛЯТОРНЫЕ БАТАРЕИ ЛОДКИ (ревизия 51)

	В ГДД (5.1) энергию лодки запасают свинцовые батареи, а щитки помещений берут ток из сети. Батарея это стоковый
	накопитель (/obj/machinery/power/smes/buildable/preset) с ёмкостью и токами из _submarine_defines.dm: логику заряда,
	разряда, окно и терминалы мы не переписываем. Включена на заряд и на разряд, заряжается от избытка генератора и отдаёт
	ток последней, когда генераторов не хватает (так в стоке работает накопитель на одной сети с источниками). Токи и
	автоматы игрок меняет в окне накопителя, как у обычного накопителя.

	Терминал каждой батареи стоит на соседней клетке и смотрит на неё; кабель под самой батареей и кабель под терминалом
	лежат на одной сети (магистраль палубы 3), так что генератор турбины видит зарядку батарей как часть нагрузки.

	Ревизия 61: свой спрайт (icons/obj/machines/power/submarine_battery.dmi, те же состояния, что у стокового накопителя, поэтому
	update_icon из стока работает без правок) и своё окно (nano/templates/submarine_battery_panel.tmpl и _en): заряд, зарядка и
	отдача карточками, время до пустой и до полной, кнопки режима и токов. Стоковые ключи Topic (cmode, online, reboot, input,
	output) работают как раньше; новые nsb_in и nsb_out сдвигают предел тока на кВт, nsb_lang переключает язык окна.
*/

/obj/machinery/power/smes/buildable/preset/submarine_battery
	name = "lead battery bank"
	desc = "A rack of lead-acid cells in a sealed steel case: the submarine's energy reserve. The generator charges it, and it feeds the grid when the generator cannot keep up."
	// Ревизия 53: окно и справка без «SMES» (окно берёт заголовок из ui_title, справка из machine_name и machine_desc).
	ui_title = "Lead Battery Bank"
	machine_name = "lead battery bank"
	machine_desc = "A rack of lead-acid cells that stores the submarine's energy. It charges from the generator's surplus and feeds the grid when the generator cannot keep up; the charge and discharge rates are set in its window."
	// Ревизия 61: свой спрайт (стоковый корпус перекрашен, индикаторы те же), состояния и их имена совпадают со стоковыми.
	icon = 'icons/obj/machines/power/submarine_battery.dmi'
	overlay_icon = 'icons/obj/machines/power/submarine_battery.dmi'
	uncreated_component_parts = list(/obj/item/stock_parts/smes_coil/weak = 1)
	_input_on = TRUE
	_output_on = TRUE

/// Ёмкость и токи задаются нашими константами, а не катушкой: так число катушек не влияет на баланс.
/obj/machinery/power/smes/buildable/preset/submarine_battery/RefreshParts()
	. = ..()
	capacity = NS_BATTERY_CAPACITY
	input_level_max = NS_BATTERY_IO_MAX
	output_level_max = NS_BATTERY_IO_MAX
	input_level = clamp(input_level, 0, input_level_max)
	output_level = clamp(output_level, 0, output_level_max)
	charge = clamp(charge, 0, capacity)

/obj/machinery/power/smes/buildable/preset/submarine_battery/Initialize()
	. = ..()
	input_level = NS_BATTERY_INPUT
	output_level = NS_BATTERY_OUTPUT
	charge = capacity * NS_BATTERY_START
	update_icon()

/obj/machinery/power/smes/buildable/preset/submarine_battery/examine(mob/user, distance)
	. = ..()
	if(distance > 3)
		return
	var/percent = capacity ? round(100 * charge / capacity) : 0
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "Charge: [percent]%.", "Заряд: [percent] %.")))
	nsr_examine_ru(user, "Блок свинцовых аккумуляторов в герметичном стальном корпусе: запас энергии лодки. Генератор заряжает его, а когда генератору не хватает мощности, батарея отдаёт ток в сеть. Токи заряда и разряда меняются в окне накопителя.")

// ---------------------------------------------------------------- окно (ревизия 61)

/obj/machinery/power/smes/buildable/preset/submarine_battery/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, nsr_tr("submarine_battery_panel_en.tmpl", "submarine_battery_panel.tmpl"), nsr_tr("Lead battery bank", "Свинцовая батарея"), 540, 560)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/// Данные окна: числа в кВт и кВт*ч, состояние и его цвет уже на языке игрока.
/obj/machinery/power/smes/buildable/preset/submarine_battery/proc/build_ui_data()
	var/list/data = list()
	var/pct = Percentage()
	data["nameTag"] = name_tag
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

/obj/machinery/power/smes/buildable/preset/submarine_battery/Topic(href, href_list)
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
