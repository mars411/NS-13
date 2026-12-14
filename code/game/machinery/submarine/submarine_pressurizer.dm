/*
	NS-13: компенсатор давления и насос подпитки первичного контура (ревизия 15, второй контур, часть 2).
	Подробности и проверка: README.md в этой же папке, GDD §5.2 (схема двух контуров).

	КАК ЭТО РАБОТАЕТ
	- Компенсатор давления (/obj/machinery/submarine_pressurizer) держит давление первичного контура. Сам он только хранит настройки и
	  состояние (нагреватели, впрыск, предохранительный клапан, блок-клапан, автоматика); давление и запас воды считает ядро
	  (submarine_reactor_core/proc/update_primary), как и у остальных деталей контура. Связь с реактором по метке reactor_id.
	- Нагреватели поднимают давление и берут электричество от щитка, впрыск (от главного насоса, поэтому нужен расход) снижает его.
	  Нагреватели работают только пока вода в компенсаторе их покрывает (NSR_PZR_HEATER_MIN_LEVEL): при низком уровне они оголены и не греют.
	- Предохранительный клапан открывается сам при NSR_PZR_RELIEF_OPEN, закрывается ниже NSR_PZR_RELIEF_CLOSE и уносит воду из контура.
	  После каждого закрытия он залипает открытым с шансом NSR_PZR_RELIEF_STICK_PCT: утечка воды и падение давления. Блок-клапан на пульте изолирует его.
	  Клапан оператор может открыть и вручную (контролируемый сброс давления).
	- Автоматика (ПИ-регулятор по давлению, уставка NSR_PZR_SETPOINT) по умолчанию включена: нагреватели и впрыск без неё надо вести руками.
	- Насос подпитки (/obj/machinery/submarine_makeup_pump) добавляет воду в контур (плюс) или сливает (минус). С ревизии 74 вода берётся из
	  технического бака (submarine_water.dm) и сливается обратно в него; бак пополняет забортный приёмник через фильтр. Пустой бак: подпитки нет
	  (TANK EMPTY). Если бака на карте нет, насос работает как раньше, без предела. Нужен щиток.
	  С ревизии 77 к контуру ведёт физическая линия подпитки (/obj/structure/submarine_primary_pipe/makeup): пока она разорвана, насос пишет LINE BURST.
	- Автоматика подпитки (ревизия 19, по умолчанию выключена): ПИ-регулятор держит уровень воды в компенсаторе на уставке и сам ведёт насос.
	  Пока она включена, уставку расхода руками не поменять. Решает течь: вода, которую течь уносит, возвращается подпиткой.
*/

// ----------------------------------------------------------------------------
// КОМПЕНСАТОР ДАВЛЕНИЯ
// ----------------------------------------------------------------------------

/obj/machinery/submarine_pressurizer
	name = "pressurizer"
	desc = "A tall vessel on top of the reactor circuit. A bubble of steam inside keeps the reactor water under pressure so it does not boil: electric heaters raise the pressure, a spray of cooler water lowers it, and a relief valve vents the excess."
	// Временный спрайт: стоковый бак, окрашенный в жёлтый. Заменить своим.
	icon = 'icons/atmos/tank.dmi'
	icon_state = "air"
	color = "#d9a441"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF

	/// Метка реактора. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	var/obj/machinery/submarine_reactor_core/core
	/// Нагреватели, уставка 0-100%. В автоматическом режиме её ставит автоматика.
	var/heater = NSR_PZR_AUTO_BASE
	/// Впрыск, уставка 0-100%. В автоматическом режиме её ставит автоматика.
	var/spray = 0
	/// Автоматика давления включена.
	var/auto = TRUE
	/// Уставка автоматики, бар.
	var/setpoint = NSR_PZR_SETPOINT
	/// Интегральная часть регулятора, %.
	var/integral = 0
	/// Сколько нагреватели реально греют на этом шаге (0-1): уставка, если есть питание и вода их покрывает.
	var/heating = 0
	/// Нагреватели оголены: уровень воды в компенсаторе ниже NSR_PZR_HEATER_MIN_LEVEL.
	var/uncovered = FALSE
	/// Предохранительный клапан сейчас открыт.
	var/relief_open = FALSE
	/// Клапан залип открытым (ревизия 75: на пульте пишет STUCK OPEN; лечится отсечным клапаном, см. update_relief).
	var/relief_stuck = FALSE
	/// Когда залипший клапан отпустит, если отсечной клапан так и стоит закрытым (0 значит, отсчёта нет).
	var/relief_free_at = 0
	/// Оператор открыл клапан вручную.
	var/relief_manual = FALSE
	/// Блок-клапан закрыт: клапан изолирован, вода и давление через него не уходят.
	var/block_closed = FALSE

/obj/machinery/submarine_pressurizer/Initialize()
	. = ..()
	GLOB.submarine_pressurizers += src
	return INITIALIZE_HINT_LATELOAD

/obj/machinery/submarine_pressurizer/LateInitialize(mapload, ...)
	for(var/obj/machinery/submarine_reactor_core/R in GLOB.submarine_reactors)
		if(R.reactor_id == reactor_id)
			R.find_pressurizer()

/obj/machinery/submarine_pressurizer/Destroy()
	GLOB.submarine_pressurizers -= src
	if(core)
		core.pressurizer = null
	core = null
	return ..()

/// Автоматика: ПИ-регулятор по давлению. Нужны питание; без него впрыск закрывается, нагреватели и так не греют.
/obj/machinery/submarine_pressurizer/proc/run_auto(pressure, dt)
	if(inoperable())
		spray = 0
		return
	var/error = setpoint - pressure
	integral = clamp(integral + error * NSR_PZR_AUTO_KI * dt, -NSR_PZR_AUTO_I_MAX, NSR_PZR_AUTO_I_MAX)
	var/demand = NSR_PZR_AUTO_BASE + NSR_PZR_AUTO_KP * error + integral
	heater = clamp(demand, 0, 100)
	spray = clamp(-demand, 0, 100)

/// Сколько нагреватели греют на этом шаге (0-1). level_raw: расчётный уровень воды в компенсаторе.
/obj/machinery/submarine_pressurizer/proc/update_heating(level_raw)
	uncovered = (level_raw < NSR_PZR_HEATER_MIN_LEVEL)
	if(inoperable() || uncovered)
		heating = 0
	else
		heating = heater / 100
	return heating

/// Состояние предохранительного клапана на этом шаге. Возвращает TRUE, если он сейчас открыт и выпускает воду.
/obj/machinery/submarine_pressurizer/proc/update_relief(pressure)
	if(block_closed)
		relief_open = FALSE
		// Ревизия 75: залипший клапан отпускает, когда отсечной клапан простоял закрытым NSR_PZR_UNSTICK_TIME (седло промывается).
		if(relief_stuck)
			if(!relief_free_at)
				relief_free_at = world.time + NSR_PZR_UNSTICK_TIME
			else if(world.time >= relief_free_at)
				relief_stuck = FALSE
				relief_free_at = 0
				playsound(src, NS_SND_RELIEF, 40, TRUE)
				nsr_visible(SPAN_NOTICE("The relief valve of \the [src] frees itself with a clunk."), SPAN_NOTICE("Предохранительный клапан [src] отпускает с глухим щелчком."))
		return FALSE
	relief_free_at = 0
	var/was_open = relief_open
	if(relief_stuck || relief_manual)
		relief_open = TRUE
	else if(relief_open)
		relief_open = pressure > NSR_PZR_RELIEF_CLOSE
	else
		relief_open = pressure >= NSR_PZR_RELIEF_OPEN
	if(was_open && !relief_open && prob(NSR_PZR_RELIEF_STICK_PCT))
		// Закрыться должен был, но залип (ревизия 75: об этом теперь пишет и пульт, STUCK OPEN, и сам клапан).
		relief_stuck = TRUE
		relief_open = TRUE
		playsound(src, NS_SND_RELIEF, 60, TRUE)
		nsr_visible(SPAN_DANGER("The relief valve of \the [src] jams open!"), SPAN_DANGER("Предохранительный клапан [src] заклинило в открытом положении!"))
	if(relief_open && !was_open)
		playsound(src, NS_SND_RELIEF, 60, TRUE)
		nsr_visible(SPAN_WARNING("The relief valve of \the [src] opens with a hiss."), SPAN_WARNING("Предохранительный клапан [src] открывается с шипением."))
	return relief_open

/// Включает или выключает автоматику давления. user может быть null.
/obj/machinery/submarine_pressurizer/proc/toggle_auto(mob/user)
	auto = !auto
	integral = 0
	if(user)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "Pressure automation [auto ? "on" : "off"].", "Автоматика давления [auto ? "включена" : "выключена"].")))

/// Разовая работа нагревателей: электричество от щитка пропорционально нагреву.
/obj/machinery/submarine_pressurizer/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL и остановил бы обработку.
	if(heating > 0 && !inoperable())
		use_power_oneoff(NSR_PZR_HEATER_POWER * heating)

/// Текст о нагревателях для пульта.
/obj/machinery/submarine_pressurizer/proc/get_heater_text()
	if(nsr_is_broken())
		return "BROKEN"
	if(inoperable())
		return "NO POWER"
	if(uncovered)
		return "UNCOVERED"
	if(heating <= 0)
		return "OFF"
	return "HEATING"

/// Текст о предохранительном клапане для пульта.
/obj/machinery/submarine_pressurizer/proc/get_relief_text()
	if(block_closed)
		return "ISOLATED"
	if(relief_stuck && relief_open)
		return "STUCK OPEN"
	return relief_open ? "OPEN" : "CLOSED"

/obj/machinery/submarine_pressurizer/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Высокий сосуд над контуром реактора. Паровая подушка внутри держит воду реактора под давлением, чтобы она не кипела: электронагреватели поднимают давление, душ из более холодной воды снижает его, а предохранительный клапан стравливает излишек.")
	if(distance <= 3 && core && !QDELETED(core))
		nsr_lang_for(user)
		var/relief_ru = get_relief_text() == "OPEN" ? "открыт" : (get_relief_text() == "CLOSED" ? "закрыт" : (get_relief_text() == "STUCK OPEN" ? "залип открытым" : "отсечён"))
		to_chat(user, nsr_tr("Its gauge shows [round(core.primary_pressure)] bar and [round(core.pzr_level())]% water. The relief valve is [lowertext(get_relief_text())].", "Манометр показывает [round(core.primary_pressure)] бар и [round(core.pzr_level())]% воды. Предохранительный клапан [relief_ru]."))

// ----------------------------------------------------------------------------
// НАСОС ПОДПИТКИ
// ----------------------------------------------------------------------------

/// Насос подпитки: добавляет воду в первичный контур или сливает её (отрицательная уставка). Воду берёт из технического бака (ревизия 74).
/// Ему нужно электропитание от щитка.
/obj/machinery/submarine_makeup_pump
	name = "makeup pump"
	desc = "A small high-pressure pump on a tank of clean water. Pushes water into the reactor circuit to make up what is lost, or drains water out of it when the setting is negative. It needs electric power."
	// Временный спрайт: стоковый насос, окрашенный в синий. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#3f8fb5"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF

	/// Метка реактора. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	var/obj/machinery/submarine_reactor_core/core
	/// Уставка, -100 (слив) .. 100 (подпитка). По умолчанию насос стоит.
	var/setting = 0
	/// Фактический расход, -100 .. 100: уставка, если есть питание.
	var/flow = 0
	/// Автоматика (ревизия 19): если включена, уставкой расхода ведёт регулятор, который держит уровень воды в компенсаторе. По умолчанию выключена.
	var/auto = FALSE
	/// Уровень воды в компенсаторе, который держит автоматика, %.
	var/auto_set = NSR_AUTO_MAKEUP_SET
	/// Интегральная часть регулятора, % расхода.
	var/auto_i = 0
	/// Что сейчас делает автоматика, для пульта (пусто, если всё в порядке).
	var/auto_text = ""
	/// Бак пуст, а насос просит воды (ревизия 74). Ставит exchange_tank().
	var/tank_empty = FALSE

/obj/machinery/submarine_makeup_pump/Initialize()
	. = ..()
	GLOB.submarine_makeup_pumps += src
	return INITIALIZE_HINT_LATELOAD

/obj/machinery/submarine_makeup_pump/LateInitialize(mapload, ...)
	for(var/obj/machinery/submarine_reactor_core/R in GLOB.submarine_reactors)
		if(R.reactor_id == reactor_id)
			R.find_makeup_pump()

/obj/machinery/submarine_makeup_pump/Destroy()
	GLOB.submarine_makeup_pumps -= src
	if(core)
		core.makeup_pump = null
	core = null
	return ..()

/// Почему автоматика не может сейчас вести насос (пустая строка, если может).
/obj/machinery/submarine_makeup_pump/proc/auto_block_reason()
	if(!core || QDELETED(core) || core.is_dead())
		return "NO REACTOR"
	if(!core.automation_available())
		return "NO AUTOMATION"
	if(!core.pressurizer)
		return "NO PRESSURIZER"
	if(nsr_is_broken())
		return "BROKEN"
	if(inoperable())
		return "NO POWER"
	return ""

/// Автоматика подпитки: ПИ-регулятор держит уровень воды в компенсаторе (level_raw, %) на уставке auto_set и сам меняет уставку расхода (setting).
/// Выше NSR_AUTO_MAKEUP_HI_CUT только сливает, чтобы не загнать контур в сплошную воду. Если вести нечем, насос стоит. Вызывает ядро на каждом шаге.
/// Позже эту автоматику переведём в серверную (см. GDD), логика останется.
/obj/machinery/submarine_makeup_pump/proc/run_auto(level_raw, dt)
	auto_text = auto_block_reason()
	if(auto_text)
		auto_i = 0
		setting = 0
		return
	var/error = auto_set - level_raw
	auto_i = clamp(auto_i + NSR_AUTO_MAKEUP_KI * error * dt, -100, 100)
	var/demand = clamp(auto_i + NSR_AUTO_MAKEUP_KP * error, -100, 100)
	if(level_raw >= NSR_AUTO_MAKEUP_HI_CUT)
		demand = min(demand, 0)
	setting = demand

/// Включает и выключает автоматику. При включении регулятор подхватывает текущую уставку без рывка, при выключении уставка остаётся как есть.
/obj/machinery/submarine_makeup_pump/proc/toggle_auto(mob/user)
	auto = !auto
	auto_i = setting
	auto_text = ""
	if(user)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "Makeup automation [auto ? "on" : "off"].", "Автоматика подпитки [auto ? "включена" : "выключена"].")))

/obj/machinery/submarine_makeup_pump/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL и остановил бы обработку.
	update_flow()
	if(flow != 0)
		use_power_oneoff(NSR_MAKEUP_POWER * abs(flow) / 100)

/// Расход по уставке: нулевой без питания, иначе равен уставке. Электричество тут не берётся (его берёт Process). Зовёт и ядро сразу после
/// автоматики, чтобы расход не отставал от неё на целый тик.
/obj/machinery/submarine_makeup_pump/proc/update_flow()
	flow = inoperable() ? 0 : setting

/// Обмен водой с техническим баком (ревизия 74). delta это сколько воды (единиц) насос хочет дать контуру: плюс это подпитка, минус слив.
/// Возвращает, сколько воды реально перешло контуру (со знаком). Если бака на карте нет, воды сколько угодно, как было раньше.
/obj/machinery/submarine_makeup_pump/proc/exchange_tank(delta)
	// Ревизия 77: линия подпитки (отрезок трубы между насосом и контуром) разорвана, вода никуда не идёт и ниоткуда не приходит.
	if(line_burst())
		tank_empty = FALSE
		return 0
	// Ревизия 76: вода идёт по настоящим трубам. Насос берёт её из сети через свой скрытый фланец (или отдаёт в сеть при сливе).
	var/obj/machinery/atmospherics/unary/tank/submarine_water_port/P = nsr_water_port_at(src)
	if(!P)
		tank_empty = FALSE
		return delta
	if(delta > 0)
		var/got = nsr_net_draw_water(P, delta * NSR_MOLES_PER_PERCENT) / NSR_MOLES_PER_PERCENT
		tank_empty = (got < delta - 0.0001)
		return got
	tank_empty = FALSE
	var/room = max(0, NSR_TANK_MAX - nsr_net_water_units(P))
	var/put = min(-delta, room)
	if(put > 0)
		nsr_net_give_water(P, put * NSR_MOLES_PER_PERCENT)
	return -put

/// Отрезок линии подпитки рядом с насосом (ревизия 77). Если на карте его нет, возвращает null, и линия считается целой, как раньше.
/obj/machinery/submarine_makeup_pump/proc/get_line()
	RETURN_TYPE(/obj/structure/submarine_primary_pipe/makeup)
	for(var/obj/structure/submarine_primary_pipe/makeup/L in range(2, src))
		if(L.reactor_id == reactor_id && !QDELETED(L))
			return L

/// Линия подпитки разорвана (ревизия 77): пока её не заварят, насос бесполезен.
/obj/machinery/submarine_makeup_pump/proc/line_burst()
	var/obj/structure/submarine_primary_pipe/makeup/L = get_line()
	return L && L.leak_stage >= 2

/// Газоанализатор на насосе показывает воду в его фланце (ревизия 76).
/obj/machinery/submarine_makeup_pump/return_air()
	var/obj/machinery/atmospherics/unary/tank/submarine_water_port/P = nsr_water_port_at(src)
	if(P)
		return P.air_contents
	return ..()

/// Состояние для пульта.
/obj/machinery/submarine_makeup_pump/proc/get_state_text()
	if(line_burst())
		return "LINE BURST"
	if(nsr_is_broken())
		return "BROKEN"
	if(inoperable())
		return "NO POWER"
	if(setting > 0)
		return tank_empty ? "TANK EMPTY" : "MAKING UP"
	if(setting < 0)
		return "DRAINING"
	return "STOPPED"

/obj/machinery/submarine_makeup_pump/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Небольшой насос высокого давления на баке с чистой водой. Закачивает воду в контур реактора, чтобы восполнить потери, или откачивает её при отрицательной уставке. Нужно электропитание.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("It is [lowertext(get_state_text())].", "Состояние: [nsr_ru(get_state_text())]."))
