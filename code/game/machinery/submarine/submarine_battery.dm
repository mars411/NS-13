/*
	АККУМУЛЯТОРНЫЕ БАТАРЕИ ЛОДКИ (ревизия 51)

	В ГДД (5.1) энергию лодки запасают свинцовые батареи, а щитки помещений берут ток из сети. Батарея это стоковый
	накопитель (/obj/machinery/power/smes/buildable/preset) с ёмкостью и токами из _submarine_defines.dm: логику заряда,
	разряда, окно и терминалы мы не переписываем. Включена на заряд и на разряд, заряжается от избытка генератора и отдаёт
	ток последней, когда генераторов не хватает (так в стоке работает накопитель на одной сети с источниками). Токи и
	автоматы игрок меняет в окне накопителя, как у обычного накопителя.

	Терминал каждой батареи стоит на соседней клетке и смотрит на неё; кабель под самой батареей и кабель под терминалом
	лежат на одной сети (магистраль палубы 3), так что генератор турбины видит зарядку батарей как часть нагрузки.
*/

/obj/machinery/power/smes/buildable/preset/submarine_battery
	name = "lead battery bank"
	desc = "A rack of lead-acid cells in a sealed steel case: the submarine's energy reserve. The generator charges it, and it feeds the grid when the generator cannot keep up."
	// Ревизия 53: окно и справка без «SMES» (окно берёт заголовок из ui_title, справка из machine_name и machine_desc).
	ui_title = "Lead Battery Bank"
	machine_name = "lead battery bank"
	machine_desc = "A rack of lead-acid cells that stores the submarine's energy. It charges from the generator's surplus and feeds the grid when the generator cannot keep up; the charge and discharge rates are set in its window."
	// Временно: корпус накопителя из стока. Заменить своим.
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
