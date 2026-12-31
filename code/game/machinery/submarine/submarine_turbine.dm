/*
	NS-13: турбина подлодки. Этап 3в-1 («ход пара, вал, генератор, защиты, пульт»).
	Проект и расчётная модель: GDD, §5.2, п. 9. Подробное описание и проверка: README.md в этой же папке.

	ЧТО ЗДЕСЬ ЕСТЬ
	- Секция турбины (/obj/machinery/atmospherics/binary/submarine_turbine_section): двухпортовое устройство на паровых трубах.
	  Пар входит с тыла, выходит вперёд (по dir). Три типа: /hp (высокого давления), /lp1 и /lp2 (низкого). У каждой своё здоровье.
	  Сама секция ничего не считает: её двигает генератор (так вся турбина шагает в одном порядке, как в расчётной модели).
	- Генератор (/obj/machinery/power/submarine_turbine_generator): вал и электрическая часть. Знает три секции (ищет их по turbine_id
	  в радиусе NST_LINK_RANGE), держит обороты, регулятор, автомат (выключатель), стопорный клапан, повреждения. Отдаёт ток
	  в сеть (нужен узловой кабель под ним, как под любой энергомашиной Бэя).
	- Предохранительный клапан (/obj/machinery/atmospherics/binary/submarine_relief_valve): сбрасывает пар из горячей линии в вход
	  конденсатора мимо турбины, когда давление выше NST_RELIEF_BAR. Руками его можно запереть (чтобы показать, что без него плохо).
	- Нагрузочный блок (/obj/machinery/power/submarine_load_bank): ТЕСТОВАЯ вещь, «потребитель на заказ». Нажатие рукой переключает
	  нагрузку 0, 25, 50, 100, 150, 200 кВт, чтобы проверять регулятор, автомат и сброс нагрузки. Потом уберём или оставим как балласт.
	- Пульт турбины (/obj/machinery/computer/submarine_turbine_console): NanoUI, шаблон nano/templates/submarine_turbine_panel.tmpl.
	  Управляет заслонкой, регулятором, автоматом, стопорным клапаном и мощностью конденсатора. Круглая шкала оборотов, число вибрации,
	  описание в окне.
- Вибрация (ревизия 9): число в мм/с, растёт с оборотами, износом секций, потерянными рядами лопастей и разрушенной секцией.
  Выше NST_VIB_HIGH пульт предупреждает, турбина гремит и экран рядом слегка дрожит (ревизия 10), выше NST_VIB_DANGER секции
  начинают изнашиваться сами.
- Лопасти (этап 3в-2, часть 1): в каждой секции NST_ROWS рядов лопастей (список rows, 0-1), здоровье секции это их среднее.
  Износ трёх видов: перебор оборотов (у низкого давления в NST_STRESS_LP раз сильнее), эрозия влажным паром (медленная, бьёт по
  задним рядам) и циклы (пуск с нуля, срабатывание стопорного клапана, защитный сброс нагрузки). Потерянный ряд (ноль) даёт
  удар по валу и срабатывание автомата, секция с пятью потерянными рядами разрушается. Пульт показывает каждый ряд только
  при has_sensor (сканирующий модуль), иначе общую оценку из четырёх уровней.
- Гул: петля звука генератора, громкость по оборотам (стоковый sound_player).
	- Конденсатор остался в submarine_reactor.dm, но теперь принимает пар «по ёмкости» (NSR_CONDENSER_CAPACITY, мощность cooling 0-100%).

	КАК РАССТАВЛЯТЬ НА КАРТЕ
	- Ряд на трубах: горячая линия, секция /hp, труба, /lp1, труба, /lp2, труба, конденсатор. Каждая секция смотрит (dir) в сторону пара дальше.
	- Генератор рядом (в радиусе NST_LINK_RANGE от него все три секции), на тайле с узловым кабелем.
	- Предохранительный клапан: вход (с тыла) в горячей линии до турбины, выход (по dir) во входную трубу конденсатора.
	- Пульт находит генератор по turbine_id (по умолчанию "main" у всех), конденсатор и клапан тоже.

	ПОКА НЕ СДЕЛАНО, ЗАПЛАНИРОВАНО (этап 3в-2, часть 2 и дальше, GDD)
	- Замена лопастей по одной, их рецепт в автолате, перестройка разрушенной секции, ремонт генератора проводами и деталями,
	  влагоотделитель, trip по давлению на конденсаторе. Пока износ накапливается без ремонта, а разрушенная секция остаётся
	  «закупоркой»: пар не проходит, пока её не заменят.
	- Серверная автоматики (сами автоматики насоса и конденсатора уже есть), радиатор, отказ регулятора (флаг governor_ok уже есть).

	Все числа ЧЕРНОВЫЕ, взяты из расчётной модели (не из игры). Они собраны в одном блоке ниже, меняйте только там.
*/

GLOBAL_LIST_EMPTY(submarine_turbines)
GLOBAL_LIST_EMPTY(submarine_turbine_consoles)
GLOBAL_LIST_EMPTY(submarine_relief_valves)
GLOBAL_LIST_EMPTY(submarine_bypass_valves)

// ----------------------------------------------------------------------------
// ЧЕРНОВЫЕ ЧИСЛА [TBD]
// ----------------------------------------------------------------------------

// Константы вынесены в _submarine_defines.dm: Dream Maker подключает файлы по алфавиту, и макрос должен быть известен до первого использования.

// ----------------------------------------------------------------------------
// ОБЩИЕ ФУНКЦИИ: газ по всей сети труб
// ----------------------------------------------------------------------------

/// Сколько моль газа gas_id во всех смесях сети труб.
/// Плитки табло турбины (ревизия 18): порядок и подписи.
var/global/list/nst_alarm_labels = list(
	"overspeed" = "OVERSPEED",
	"vibration" = "VIBRATION",
	"stop" = "STOP VALVE SHUT",
	"breaker" = "BREAKER TRIPPED",
	"overload" = "GEN OVERLOAD",
	"governor" = "GOVERNOR FAILED",
	"cond" = "EXHAUST PRESS (COND.)",
	"inlet" = "STEAM INLET HIGH",
	"blades" = "BLADE DAMAGE",
	"relief" = "RELIEF VALVE",
	"bypass" = "PROTECTION BYPASSED"
)

/// Русские подписи плиток (ревизия 24, переключатель языка 24.1): до двух строк по 15 знаков, плитка узкая.
var/global/list/nst_alarm_labels_ru = list(
	"overspeed" = "РАЗГОН",
	"vibration" = "ВИБРАЦИЯ",
	"stop" = "СТОП-КЛАПАН ЗАКРЫТ",
	"breaker" = "ВЫКЛЮЧАТЕЛЬ ОТКЛЮЧИЛСЯ",
	"overload" = "ПЕРЕГРУЗ ГЕНЕРАТОРА",
	"governor" = "РЕГУЛЯТОР ОТКАЗАЛ",
	"cond" = "ДАВЛ. ВЫПУСКА (КОНДЕНС.)",
	"inlet" = "ДАВЛЕНИЕ ПАРА НА ВХОДЕ",
	"blades" = "ПОВРЕЖДЕНИЕ ЛОПАТОК",
	"relief" = "ПРЕДОХРАН. КЛАПАН",
	"bypass" = "ЗАЩИТА ОТКЛЮЧЕНА"
)

/// Вкладки пульта турбины (ревизия 28): порядок и какие плитки табло относятся к вкладке (для «!» и «!!» в названии).
var/global/list/nst_tab_ids = list("summary", "control", "steam", "sections", "help")
var/global/list/nst_tab_alarms = list(
	"control" = list("overspeed", "stop", "breaker", "overload", "governor", "bypass"),
	"steam" = list("cond", "inlet", "relief"),
	"sections" = list("vibration", "blades")
)

/// Разрешён ли на этом сервере обход защиты турбины (ревизия 32). Запрещает настройка NS13_TURBINE_BYPASS_LOCKED в config.txt.
/proc/nst_bypass_allowed()
	return !config.ns13_turbine_bypass_locked

/proc/nst_network_gas(datum/pipe_network/net, gas_id)
	. = 0
	if(!net)
		return
	for(var/datum/gas_mixture/G in net.gases)
		. += G.get_gas(gas_id)

/// Убирает из ВСЕЙ сети труб (поровну из каждой смеси) moles моль газа gas_id. Возвращает, сколько убрано.
/// Нужна, потому что устройство Бэя видит только свою смесь, а это малая доля сети: за один такт оно бы унесло лишь её.
/proc/nst_network_remove_gas(datum/pipe_network/net, gas_id, moles)
	if(!net || moles <= 0)
		return 0
	var/total = nst_network_gas(net, gas_id)
	if(total <= 0)
		return 0
	var/ratio = min(1, moles / total)
	for(var/datum/gas_mixture/G in net.gases)
		var/have = G.get_gas(gas_id)
		if(have > 0)
			G.adjust_gas(gas_id, -have * ratio)
	net.update = 1
	return min(moles, total)

/// Забирает из ВСЕЙ сети труб около moles моль газа любого состава (поровну из каждой смеси). Возвращает смесь с отобранным или null.
/proc/nst_network_take(datum/pipe_network/net, moles)
	if(!net || moles <= 0)
		return null
	var/total = 0
	for(var/datum/gas_mixture/G in net.gases)
		total += G.total_moles
	if(total <= 0)
		return null
	var/ratio = min(1, moles / total)
	var/datum/gas_mixture/taken = new
	for(var/datum/gas_mixture/G in net.gases)
		taken.merge(G.remove_ratio(ratio))
	net.update = 1
	return taken

// ----------------------------------------------------------------------------
// СЕКЦИЯ ТУРБИНЫ
// ----------------------------------------------------------------------------

/obj/machinery/atmospherics/binary/submarine_turbine_section
	name = "turbine section"
	desc = "One section of the steam turbine. Steam enters at the back, expands against the blades and leaves colder and at a lower pressure."
	// Временно: спрайт насоса из стока, окрашенный. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#d9822b"
	level = ATOM_LEVEL_OVER_TILE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	connect_types = CONNECT_TYPE_REGULAR
	/// Метка турбины, к которой относится секция. Должна совпадать с turbine_id генератора.
	var/turbine_id = "main"
	/// Ступень: NST_STAGE_HP, NST_STAGE_LP1 или NST_STAGE_LP2.
	var/stage = NST_STAGE_HP
	/// Моль/с на кПа перепада при открытой заслонке. Задаётся ступенью.
	var/flow_coef = NST_K_HP
	/// Здоровье секции, 0-1: среднее по рядам лопастей (считается из rows, руками не менять). Влияет на вибрацию и состояние на пульте.
	var/health_frac = 1
	/// Состояние каждого из NST_ROWS рядов лопастей, 0-1. Ряд с нулём потерян (лопасти сорвало). Пар отдаёт работу всем рядам поровну.
	var/list/rows
	/// TRUE, если в секции стоит сканирующий модуль: пульт показывает каждый ряд. Без него только общую оценку. Модуль гибнет вместе с секцией.
	var/has_sensor = TRUE
	/// Доля расширения пара в секции за последний тик, 0-1 (1 - давление после / давление до). От неё зависит влажность и эрозия.
	var/last_expansion = 0
	/// Множитель износа от перебора оборотов (длинные лопасти низкого давления страдают сильнее).
	var/stress_mult = 1
	/// Множитель эрозии влажным паром по ступени.
	var/erosion_mult = 1
	/// Множитель перегрева от плохого вакуума у конденсатора (у высокого 0: его это не касается).
	var/backp_mult = 0
	/// TRUE, если секция разрушена: пар через неё не идёт.
	var/broken = FALSE
	/// Пар через секцию за последний тик, моль/с.
	var/last_flow = 0
	/// Мощность на валу от этой секции за последний тик, Вт.
	var/last_work = 0
	/// Когда секция может в следующий раз пожаловаться на тряску.
	var/next_shake_message = 0

/obj/machinery/atmospherics/binary/submarine_turbine_section/hp
	name = "high-pressure turbine section"
	stage = NST_STAGE_HP

/obj/machinery/atmospherics/binary/submarine_turbine_section/lp1
	name = "low-pressure turbine section"
	stage = NST_STAGE_LP1
	color = "#e3c55a"

/obj/machinery/atmospherics/binary/submarine_turbine_section/lp2
	name = "low-pressure turbine section"
	stage = NST_STAGE_LP2
	color = "#e3c55a"

/obj/machinery/atmospherics/binary/submarine_turbine_section/Initialize()
	. = ..()
	rows = list()
	for(var/i = 1 to NST_ROWS)
		rows += 1
	switch(stage)
		if(NST_STAGE_HP)
			flow_coef = NST_K_HP
			air1.volume = NST_VOL_HP
			air2.volume = NST_VOL_HP
			stress_mult = 1
			erosion_mult = NST_EROSION_HP
		if(NST_STAGE_LP1)
			flow_coef = NST_K_LP1
			air1.volume = NST_VOL_LP
			air2.volume = NST_VOL_LP
			stress_mult = NST_STRESS_LP
			erosion_mult = NST_EROSION_LP1
			backp_mult = NST_BACKP_LP1
		if(NST_STAGE_LP2)
			flow_coef = NST_K_LP2
			air1.volume = NST_VOL_LP
			air2.volume = NST_VOL_LP
			stress_mult = NST_STRESS_LP
			erosion_mult = NST_EROSION_LP2
			backp_mult = NST_BACKP_LP2

/// Веса рядов при разных видах износа (в сумме по ряду это в среднем 1). Ряды считаются по ходу пара: первый у входа, пятый у выхода.
/// over: перебор оборотов, длинные последние лопасти страдают сильнее. erosion: влажный пар бьёт по задним рядам. flat: усталость поровну.
/proc/nst_row_weights(kind)
	var/static/list/over = list(0.8, 0.9, 1, 1.1, 1.2)
	var/static/list/erosion = list(0.4, 0.7, 1, 1.3, 1.6)
	var/static/list/flat = list(1, 1, 1, 1, 1)
	switch(kind)
		if("over")
			return over
		if("erosion")
			return erosion
	return flat

/// Пересчитывает здоровье секции как среднее по рядам.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/update_health()
	var/total = 0
	for(var/row in rows)
		total += row
	health_frac = total / NST_ROWS

/// Во сколько раз секция работает хуже: каждый ряд даёт долю работы, потерянный ноль.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/work_factor()
	var/total = 0
	for(var/row in rows)
		if(row > 0)
			total += NST_HEALTH_FLOOR + (1 - NST_HEALTH_FLOOR) * row
	return total / NST_ROWS

/// Сколько рядов потеряно (лопасти сорвало). У разрушенной секции не считается.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/lost_rows()
	if(broken)
		return 0
	. = 0
	for(var/row in rows)
		if(row <= 0)
			.++

/// Снимает со всех целых рядов amount здоровья с весами по рядам. Если здоровья не осталось нигде, секция разрушается.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/damage_rows(amount, kind)
	if(broken || amount <= 0)
		return
	var/list/weights = nst_row_weights(kind)
	for(var/i = 1 to NST_ROWS)
		if(rows[i] > 0)
			rows[i] = max(0, rows[i] - amount * weights[i])
	update_health()
	if(health_frac <= 0)
		wreck()

/// Эрозия влажным паром: бьёт по задним рядам, растёт с оборотами, расширением в секции и множителем ступени. Медленная: часы игры.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/wear_blades(dt, rpm_now, wet_mult)
	if(broken || last_expansion <= 0 || rpm_now < NST_EROSION_MIN_RPM)
		return
	damage_rows(NST_EROSION_RATE * (rpm_now / NST_VIB_RPM_REF) ** 2 * last_expansion * erosion_mult * wet_mult * dt, "erosion")

/// Перегрев от плохого вакуума: когда давление на выпуске (у конденсатора) выше нормы, пар в длинных лопастях низкого давления не расширяется до конца, лопасти греются и бьются.
/// factor это доля пути от NST_BACKP_BAR до NST_COND_TRIP_BAR, 0-1. Бьёт по задним рядам, как и эрозия. Высокое давление этим не страдает.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/wear_backpressure(dt, rpm_now, factor)
	if(broken || backp_mult <= 0 || factor <= 0 || rpm_now < NST_EROSION_MIN_RPM)
		return
	damage_rows(NST_BACKP_RATE * factor * (rpm_now / NST_VIB_RPM_REF) ** 2 * backp_mult * dt, "erosion")

/// Усталость от цикла (пуск, срабатывание защиты): мелкая и равная для всех рядов.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/apply_fatigue(amount)
	damage_rows(amount, "flat")

/// Общая оценка состояния без датчика, четыре уровня. Потерянный ряд не позволяет выглядеть лучше, чем POOR.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/grade_text()
	if(broken)
		return "WRECKED"
	var/lost = lost_rows()
	if(health_frac >= 0.9 && !lost)
		return "IN ORDER"
	if(health_frac >= 0.6 && !lost)
		return "WORN"
	if(health_frac >= 0.3)
		return "POOR"
	return "CRITICAL"

/obj/machinery/atmospherics/binary/submarine_turbine_section/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Крышка, лопасти, сварка и перестройка: см. submarine_turbine_service.dm.
	if(service_tool(tool, user))
		return TRUE
	// Сама секция закреплена на фундаменте: отвернуть её гаечным ключом нельзя (ключом снимают только крышку).
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to its foundation.", "[src] прикручена к фундаменту.")))
		return TRUE
	return ..()

/obj/machinery/atmospherics/binary/submarine_turbine_section/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, -180))
		add_underlay(T, node2, dir)

/obj/machinery/atmospherics/binary/submarine_turbine_section/hide(i)
	update_underlays()

/// Двигает пар через секцию на dt секунд. admission это степень открытия заслонки, 0-1 (у ступеней низкого давления всегда 1).
/// Возвращает работу, которую секция взяла у пара, в джоулях: её добавляет к валу генератор.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/run_section(dt, admission)
	last_flow = 0
	last_work = 0
	last_expansion = 0
	// Крышка снята: секция не работает, а пар, который в неё всё же пустили, уходит в помещение.
	if(cover_open && !broken)
		vent_open_cover(dt)
		return 0
	if(broken || !network1 || !network2 || admission <= 0 || dt <= 0)
		return 0
	var/pressure_in = air1.return_pressure()
	var/pressure_out = air2.return_pressure()
	var/delta_pressure = pressure_in - pressure_out
	if(delta_pressure <= 0 || air1.total_moles <= 0)
		return 0
	var/temp_in = air1.temperature
	var/temp_out = max(air2.temperature, T0C)
	var/volume_in = max(network1.volume, 1)
	var/volume_out = max(network2.volume, 1)
	// Поток пропорционален перепаду и заслонке, но не больше половины того, что выровняло бы давление (иначе шаг перескочит).
	var/moles = flow_coef * admission * delta_pressure * dt
	var/equalize = delta_pressure / (R_IDEAL_GAS_EQUATION * temp_in / volume_in + R_IDEAL_GAS_EQUATION * temp_out / volume_out)
	moles = min(moles, 0.5 * equalize)
	if(moles <= 0)
		return 0
	var/datum/gas_mixture/passed = nst_network_take(network1, moles)
	if(!passed || passed.total_moles <= 0)
		return 0
	var/passed_moles = passed.total_moles
	// Работа на моль: от логарифма отношения давлений, слабее у повреждённой секции.
	var/work_per_mole = NST_W0 * max(0, log(pressure_in / max(pressure_out, NST_P_OUT_MIN))) * work_factor()
	var/heat_capacity_per_mole = passed.heat_capacity() / passed_moles
	if(heat_capacity_per_mole > 0)
		passed.temperature = min(temp_in, max(NST_EXHAUST_MIN_TEMP, temp_in - work_per_mole / heat_capacity_per_mole))
	air2.merge(passed)
	network2.update = 1
	last_flow = passed_moles / dt
	last_expansion = clamp(delta_pressure / max(pressure_in, 1), 0, 1)
	var/work = passed_moles * work_per_mole
	last_work = work / dt
	return work

/// Повреждение от переборов оборотов. Возвращает TRUE, если секция из-за него разрушилась.
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/take_overspeed_damage(amount)
	if(broken)
		return FALSE
	damage_rows(amount * stress_mult, "over")
	if(broken)
		return TRUE
	if(world.time >= next_shake_message)
		next_shake_message = world.time + 8 SECONDS
		nsr_visible(SPAN_DANGER("\The [src] shakes violently and screams on the blades!"), SPAN_DANGER("[src] сильно трясётся и воет на лопатках!"))
		playsound(src, NS_SND_TRIP, 50, TRUE)
	return FALSE

/// Секция разрушена: лопасть срывается, пар вырывается в зал, взрыв меньше, чем у реактора. Замены лопасти и перестройки пока нет (этап 3в-2).
/obj/machinery/atmospherics/binary/submarine_turbine_section/proc/wreck()
	if(broken)
		return
	broken = TRUE
	health_frac = 0
	for(var/i = 1 to NST_ROWS)
		rows[i] = 0
	has_sensor = FALSE
	last_flow = 0
	last_work = 0
	last_expansion = 0
	cover_open = FALSE
	unwelded = 0
	wreck_cleared = FALSE
	rebuild_steel = 0
	rebuild_blades = 0
	rebuild_pipe = FALSE
	rebuild_sensor = FALSE
	color = "#443a33"
	nsr_visible(SPAN_DANGER("A blade tears loose and \the [src] bursts apart in a cloud of steam!"), SPAN_DANGER("Лопатка срывается, и [src] разлетается облаком пара!"))
	var/turf/here = get_turf(src)
	if(here)
		// Весь газ секции вырывается в помещение (клубы пара). Остальной газ труб выйдет через лопнувшие рядом трубы, если взрыв их сломает.
		var/datum/gas_mixture/spill_in = air1.remove_ratio(1)
		var/datum/gas_mixture/spill_out = air2.remove_ratio(1)
		if(spill_in)
			here.assume_air(spill_in)
		if(spill_out)
			here.assume_air(spill_out)
		explosion(here, NST_SECTION_EXPLOSION)
	update_service_desc()
	if(network1)
		network1.update = 1
	if(network2)
		network2.update = 1

// ----------------------------------------------------------------------------
// ПРЕДОХРАНИТЕЛЬНЫЙ КЛАПАН
// ----------------------------------------------------------------------------

/// Сбрасывает пар из горячей линии в вход конденсатора мимо турбины, когда давление на входе выше NST_RELIEF_BAR.
/// Без него при отказе турбины (сброс нагрузки, стопорный клапан) пар копится в сосуде, и он рвётся. Это просто устройство на трубах:
/// его можно запереть рукой, перекрыть трубу или сломать, и тогда реактор защищён только пультом (SCRAM).
/obj/machinery/atmospherics/binary/submarine_relief_valve
	name = "steam relief valve"
	desc = "A spring-loaded valve that dumps steam straight into the condenser when the line pressure gets too high. A red wheel locks it shut."
	// Временно: спрайт насоса из стока, окрашенный в красный. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#c0392b"
	level = ATOM_LEVEL_OVER_TILE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	connect_types = CONNECT_TYPE_REGULAR
	/// Метка турбины, пульт которой показывает этот клапан.
	var/turbine_id = "main"
	/// TRUE, если клапан заперт колесом (не сбрасывает ничего).
	var/locked_shut = FALSE
	/// Давление срабатывания, бар.
	var/set_bar = NST_RELIEF_BAR
	/// Сброшено за последний тик, моль/с.
	var/last_flow = 0
	/// Всего сброшено, моль (для пульта).
	var/total_dumped = 0

/obj/machinery/atmospherics/binary/submarine_relief_valve/Initialize()
	. = ..()
	air1.volume = 100
	air2.volume = 100
	GLOB.submarine_relief_valves += src

/obj/machinery/atmospherics/binary/submarine_relief_valve/Destroy()
	GLOB.submarine_relief_valves -= src
	return ..()

/obj/machinery/atmospherics/binary/submarine_relief_valve/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, -180))
		add_underlay(T, node2, dir)

/obj/machinery/atmospherics/binary/submarine_relief_valve/hide(i)
	update_underlays()

/obj/machinery/atmospherics/binary/submarine_relief_valve/physical_attack_hand(mob/user)
	locked_shut = !locked_shut
	if(locked_shut)
		nsr_visible(SPAN_NOTICE("\The [user] locks \the [src] shut."), SPAN_NOTICE("[user] запирает [src]."))
	else
		nsr_visible(SPAN_NOTICE("\The [user] unlocks \the [src]."), SPAN_NOTICE("[user] отпирает [src]."))
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	return TRUE

/// Давление срабатывания сейчас. Если стопорный клапан турбины закрыт (трип), пар должен идти мимо турбины прямо в конденсатор:
/// клапан открывается с NST_RELIEF_TRIP_BAR вместо обычных 40 бар, как турбинный обход на настоящей станции.
/obj/machinery/atmospherics/binary/submarine_relief_valve/proc/get_set_bar()
	for(var/obj/machinery/power/submarine_turbine_generator/G in GLOB.submarine_turbines)
		if(G.turbine_id == turbine_id && G.stop_tripped)
			return min(set_bar, NST_RELIEF_TRIP_BAR)
	return set_bar

/obj/machinery/atmospherics/binary/submarine_relief_valve/proc/get_state_text()
	if(locked_shut)
		return "LOCKED SHUT"
	if(last_flow > 0)
		return "DUMPING"
	return "ARMED"

/obj/machinery/atmospherics/binary/submarine_relief_valve/Process(wait)
	. = ..()
	last_flow = 0
	if(locked_shut || !network1 || !network2)
		return
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	var/pressure_in = air1.return_pressure()
	var/limit = get_set_bar() * NSR_KPA_PER_BAR
	if(pressure_in <= limit)
		return
	var/pressure_out = air2.return_pressure()
	var/delta_pressure = pressure_in - pressure_out
	if(delta_pressure <= 0)
		return
	var/temp_in = air1.temperature
	var/temp_out = max(air2.temperature, T0C)
	var/volume_in = max(network1.volume, 1)
	var/volume_out = max(network2.volume, 1)
	var/moles = NST_RELIEF_COEF * (pressure_in - limit) * dt
	var/equalize = delta_pressure / (R_IDEAL_GAS_EQUATION * temp_in / volume_in + R_IDEAL_GAS_EQUATION * temp_out / volume_out)
	moles = min(moles, 0.5 * equalize)
	if(moles <= 0)
		return
	var/datum/gas_mixture/dumped = nst_network_take(network1, moles)
	if(!dumped)
		return
	air2.merge(dumped)
	network2.update = 1
	last_flow = dumped.total_moles / dt
	total_dumped += dumped.total_moles

/// Ручной обход турбины (ревизия 88, доп. 2, просьба автора 19.12; с 20.12 отдельный клапан на своей ветке труб, ответ автора «ну давай»).
/// Оператор открывает его на 0-100 % с пульта турбины, кнопками на столе или штурвалом на самом клапане (штурвал работает и без питания),
/// и пар идёт мимо турбины прямо в конденсатор потоком как у полностью открытой первой ступени. Это отдельный клапан рядом с предохранительным:
/// красное колесо предохранительного его не запирает, а сломать один из двух клапанов не значит потерять оба.
/obj/machinery/atmospherics/binary/submarine_bypass_valve
	name = "steam bypass valve"
	desc = "A hand-operated valve on a branch parallel to the relief valve. Opened, it passes steam around the turbine straight into the condenser, as much as a fully open first turbine stage. Set the position from the turbine console and the desk buttons, or turn the handwheel on the valve itself, which works without power."
	// Временно: спрайт насоса из стока, окрашенный в оранжевый (предохранительный красный). Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#d68910"
	level = ATOM_LEVEL_OVER_TILE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	connect_types = CONNECT_TYPE_REGULAR
	/// Метка турбины, пульт которой показывает этот клапан.
	var/turbine_id = "main"
	/// На сколько процентов обход открыт, 0-100.
	var/manual_pos = 0
	/// Пропущено за последний тик, моль/с.
	var/last_flow = 0
	/// Всего пропущено, моль.
	var/total_dumped = 0

/obj/machinery/atmospherics/binary/submarine_bypass_valve/Initialize()
	. = ..()
	air1.volume = 100
	air2.volume = 100
	GLOB.submarine_bypass_valves += src

/obj/machinery/atmospherics/binary/submarine_bypass_valve/Destroy()
	GLOB.submarine_bypass_valves -= src
	return ..()

/obj/machinery/atmospherics/binary/submarine_bypass_valve/update_underlays()
	if(..())
		underlays.Cut()
		var/turf/T = get_turf(src)
		if(!istype(T))
			return
		add_underlay(T, node1, turn(dir, -180))
		add_underlay(T, node2, dir)

/obj/machinery/atmospherics/binary/submarine_bypass_valve/hide(i)
	update_underlays()

/// Клик рукой: штурвал на самом клапане. Работает без питания, на случай блэкаута.
/obj/machinery/atmospherics/binary/submarine_bypass_valve/physical_attack_hand(mob/user)
	nsr_lang_for(user)
	var/shut_label = nsr_tr("Shut the bypass (0 %)", "Закрыть обход (0 %)")
	var/half_label = nsr_tr("Half open (50 %)", "Открыть наполовину (50 %)")
	var/open_label = nsr_tr("Fully open (100 %)", "Открыть полностью (100 %)")
	var/wheel_choice = input(user, nsr_tr("The handwheel works without power. The bypass is open [manual_pos] % now.", "Штурвал работает без питания. Обход сейчас открыт на [manual_pos] %."), nsr_tr("Steam bypass valve", "Клапан обхода пара")) as null|anything in list(shut_label, half_label, open_label)
	if(!wheel_choice || QDELETED(src) || !Adjacent(user) || user.incapacitated())
		return TRUE
	act_bypass_set(user, (wheel_choice == shut_label) ? 0 : ((wheel_choice == half_label) ? 50 : 100))
	nsr_visible(SPAN_NOTICE("\The [user] turns the handwheel of \the [src]: the bypass is [manual_pos ? "open [manual_pos] %" : "shut"]."), SPAN_NOTICE("[user] крутит штурвал [src]: обход [manual_pos ? "открыт на [manual_pos] %" : "закрыт"]."))
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	return TRUE

/// Сдвиг обхода на amount процентов. Зовут и окно пульта турбины, и кнопки на столе. Возвращает TRUE, если положение изменилось.
/obj/machinery/atmospherics/binary/submarine_bypass_valve/proc/act_bypass_move(mob/user, amount)
	var/new_pos = clamp(manual_pos + amount, 0, 100)
	if(new_pos == manual_pos)
		return FALSE
	manual_pos = new_pos
	return TRUE

/// Поставить обход ровно в положение pos, 0-100 (кнопки пульта «Закрыть» и «Открыть», штурвал). Возвращает TRUE, если положение изменилось.
/obj/machinery/atmospherics/binary/submarine_bypass_valve/proc/act_bypass_set(mob/user, pos)
	var/new_pos = clamp(round(pos), 0, 100)
	if(new_pos == manual_pos)
		return FALSE
	manual_pos = new_pos
	return TRUE

/obj/machinery/atmospherics/binary/submarine_bypass_valve/Process(wait)
	. = ..()
	last_flow = 0
	if(manual_pos <= 0 || !network1 || !network2)
		return
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	var/pressure_in = air1.return_pressure()
	var/pressure_out = air2.return_pressure()
	var/delta_pressure = pressure_in - pressure_out
	if(delta_pressure <= 0)
		return
	var/temp_in = air1.temperature
	var/temp_out = max(air2.temperature, T0C)
	var/volume_in = max(network1.volume, 1)
	var/volume_out = max(network2.volume, 1)
	var/moles = NST_BYPASS_COEF * (manual_pos / 100) * delta_pressure * dt
	var/equalize = delta_pressure / (R_IDEAL_GAS_EQUATION * temp_in / volume_in + R_IDEAL_GAS_EQUATION * temp_out / volume_out)
	moles = min(moles, 0.5 * equalize)
	if(moles <= 0)
		return
	var/datum/gas_mixture/passed = nst_network_take(network1, moles)
	if(!passed)
		return
	air2.merge(passed)
	network2.update = 1
	last_flow = passed.total_moles / dt
	total_dumped += passed.total_moles

// ----------------------------------------------------------------------------
// ГЕНЕРАТОР (вал, автомат, стопорный клапан, регулятор)
// ----------------------------------------------------------------------------

/obj/machinery/power/submarine_turbine_generator
	name = "turbine generator"
	desc = "A heavy generator on the same shaft as the turbine sections. It only feeds the grid while the shaft turns in the working window."
	// Временно: корпус ТЭГа из стока. Заменить своим.
	icon = 'icons/obj/machines/power/teg.dmi'
	icon_state = "teg-assembled"
	color = "#8aa0b4"
	density = TRUE
	anchored = TRUE
	construct_state = null
	uncreated_component_parts = null
	can_use_tools = FALSE
	/// Метка турбины. Секции, клапан и конденсатор находятся по ней.
	var/turbine_id = "main"
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/hp
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/lp1
	var/obj/machinery/atmospherics/binary/submarine_turbine_section/lp2
	/// Энергия вращения вала, Дж.
	var/shaft_energy = 0
	/// Обороты вала, об/мин (кэш для пульта).
	var/rpm = 0
	/// Заслонка высокого давления, 0-100%. При включённом регуляторе её двигает регулятор.
	var/admission = 0
	var/governor_on = TRUE
	/// FALSE, если регулятор отказал (отказов пока нет, флаг для автоматики и поломок).
	var/governor_ok = TRUE
	var/governor_set = NST_GOV_SET_DEFAULT
	/// TRUE, если автомат генератора включён (генератор подключён к сети).
	var/breaker_closed = FALSE
	/// Сколько секунд обороты уже держатся в рабочем окне при включённом регуляторе (для автоподключения, ревизия 21).
	var/auto_sync_timer = 0
	/// Интегральная часть ПИ-регулятора, % хода заслонки (ревизия 73).
	var/governor_integral = 0
	/// Фаза вала относительно сети в градусах (-180..180, 0 это синфазно) на момент sync_phase_time; разница оборотов с сетью на этот момент (ревизия 73).
	var/sync_phase = 0
	var/sync_phase_time = 0
	var/sync_slip = 0
	/// TRUE, если стопорный клапан закрыт (сработал сам или по кнопке). Сбрасывается только вручную.
	var/stop_tripped = FALSE
	/// Мощность пара на валу за последний тик, Вт.
	var/steam_power = 0
	/// Электрическая мощность в сеть за последний тик, Вт.
	var/last_output = 0
	/// Сколько сеть запросила в этот раз, Вт.
	var/last_demand = 0
	/// Последняя причина отключения автомата, для пульта.
	var/trip_reason = ""
	/// Вибрация, мм/с.
	var/vibration = 0
	/// Когда турбина в следующий раз пожалуется на тряску сообщением.
	var/next_vib_message = 0
	/// Когда вал в следующий раз может пожаловаться сообщением, что проходит критические обороты (ревизия 80).
	var/next_crit_message = 0
	/// Когда можно снова включить звук вибрации (файлы длинные, поэтому не чаще раза за их длину).
	var/next_vib_sound = 0
	/// Сколько секунд подряд давление у конденсатора выше NST_COND_TRIP_BAR.
	var/cond_over = 0
	/// TRUE, пока вал стоит: следующий разгон выше NST_START_RPM_HI считается пуском (цикл, усталость лопастей).
	var/was_stopped = TRUE
	/// Множитель влажности пара для эрозии лопастей. 1 без влагоотделителя; влагоотделитель (этап 3в-2, уровень Б) его понизит.
	var/wet_mult = 1
	/// Насколько плох вакуум у конденсатора, 0-1 (0 при давлении до NST_BACKP_BAR, 1 при NST_COND_TRIP_BAR). Пока выше нуля, секции низкого давления перегреваются.
	var/backp_factor = 0
	/// Петля звука работы (стоковый sound_player).
	var/datum/sound_token/sound_token
	/// TRUE, пока вал «работает» по звуку (гистерезис NST_SND_RPM_ON / NST_SND_RPM_OFF).
	var/snd_running = FALSE
	/// Не раньше этого времени включается гул после звука пуска.
	var/snd_loop_time = 0
	/// Табло тревог турбины (ревизия 18).
	var/datum/ns_annunciator/annunciator
	/// Зацикленные гудки сбоя пультов (по одному на пульт), пока тревоги не подтвердили.
	var/list/buzz_tokens = list()
	/// Причина, по которой закрылся стопорный клапан, для табло (ручная остановка не красная).
	var/stop_reason = ""
	/// TRUE, когда оператор обошёл защиту (ревизия 32): стопорный клапан не закрывается сам ни от разгона, ни от давления у конденсатора. Вручную закрыть можно всегда.
	var/protection_bypass = FALSE
	/// TRUE, когда оборван провод цепи защиты на пульте (ревизия 33): защита не работает так же, как при обходе, но без кнопки.
	var/protection_cut = FALSE
	/// TRUE, когда оборван провод лампы табло: плитка про отключённую защиту не горит.
	var/bypass_lamp_cut = FALSE

/obj/machinery/power/submarine_turbine_generator/Initialize()
	. = ..()
	GLOB.submarine_turbines += src
	annunciator = new /datum/ns_annunciator(nst_alarm_labels, nst_alarm_labels_ru)
	find_parts()

/obj/machinery/power/submarine_turbine_generator/Destroy()
	QDEL_NULL(sound_token)
	fault_buzz_stop()
	GLOB.submarine_turbines -= src
	nsr_update_shaft(0)
	hp = null
	lp1 = null
	lp2 = null
	return ..()

/// Ищет три секции своей турбины в радиусе. Возвращает, сколько нашёл.
/obj/machinery/power/submarine_turbine_generator/proc/find_parts()
	hp = null
	lp1 = null
	lp2 = null
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in range(NST_LINK_RANGE, src))
		if(S.turbine_id != turbine_id)
			continue
		switch(S.stage)
			if(NST_STAGE_HP)
				hp = S
			if(NST_STAGE_LP1)
				lp1 = S
			if(NST_STAGE_LP2)
				lp2 = S
	return (hp ? 1 : 0) + (lp1 ? 1 : 0) + (lp2 ? 1 : 0)

/obj/machinery/power/submarine_turbine_generator/proc/parts_intact()
	return hp && !QDELETED(hp) && lp1 && !QDELETED(lp1) && lp2 && !QDELETED(lp2)

/// Три секции по порядку пара, пустые места это null.
/obj/machinery/power/submarine_turbine_generator/proc/get_sections()
	return list(hp, lp1, lp2)

/obj/machinery/power/submarine_turbine_generator/proc/count_broken()
	. = 0
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		if(S.broken)
			.++

/// Сколько рядов лопастей потеряно во всех целых секциях вместе.
/obj/machinery/power/submarine_turbine_generator/proc/count_lost_rows()
	. = 0
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		. += S.lost_rows()

/obj/machinery/power/submarine_turbine_generator/proc/shaft_rpm()
	return sqrt(2 * max(shaft_energy, 0) / NST_SHAFT_INERTIA) * NST_RPM_PER_RADS

/// Множитель работы пара от оборотов (ревизия 73): работа струи по лопаткам идёт как 4x(1-x), x = обороты / NST_VR_RUN. На рабочих оборотах он около 1.
/proc/nst_speed_factor(rpm_now)
	var/x = clamp(rpm_now / NST_VR_RUN, 0, 1)
	return max(NST_VR_FLOOR, 4 * x * (1 - x) / NST_VR_NORM)

/// Сколько запросить у турбины для сети. Генератор следует за нагрузкой: отдаёт чуть больше, чем сеть брала в прошлый такт,
/// а если сеть выбрала всё, что дают, поднимает подачу (так нагрузка, появившаяся с нуля, набирается за несколько тактов).
/obj/machinery/power/submarine_turbine_generator/proc/grid_demand()
	if(!powernet)
		return 0
	var/load = powernet.viewload
	var/avail = powernet.avail
	if(avail > 0 && load >= avail * 0.98)
		return avail * NST_LOAD_GROW + NST_LOAD_PROBE
	return max(load * NST_LOAD_SAFETY, NST_LOAD_MIN)

/obj/machinery/power/submarine_turbine_generator/proc/open_breaker(reason)
	if(!breaker_closed)
		return
	breaker_closed = FALSE
	last_output = 0
	trip_reason = reason
	nsr_visible(SPAN_WARNING("The generator breaker trips open ([reason])!"), SPAN_WARNING("Автомат генератора размыкается ([nsr_ru_of(reason)])!"))
	playsound(src, NS_SND_TRIP, 60, TRUE)
	// Защитный сброс нагрузки на ходу бьёт по ресурсу лопастей (как любой цикл); ручное отключение и срабатывание от удара не считаются.
	if(reason == "OVERSPEED" || reason == "UNDERSPEED")
		add_cycle()

/// Частота сети в оборотах вала (ревизия 73): номинал NST_RPM_RATED и медленное «плавание» вокруг него, чтобы фаза не стояла на месте.
/obj/machinery/power/submarine_turbine_generator/proc/grid_ref_rpm()
	return NST_RPM_RATED + NST_GRID_WANDER * sin(world.time / 10 / NST_GRID_WANDER_PERIOD * 360)

/// Фаза вала относительно сети сейчас, градусы (-180..180, 0 это синфазно). Растёт со скоростью (вал минус сеть) * NST_SYNC_RATE.
/obj/machinery/power/submarine_turbine_generator/proc/sync_phase_now()
	if(breaker_closed)
		return 0
	var/elapsed = clamp((world.time - sync_phase_time) / 10, 0, 5)
	var/p = sync_phase + sync_slip * NST_SYNC_RATE * elapsed
	while(p > 180)
		p -= 360
	while(p <= -180)
		p += 360
	return p

/// Можно ли замкнуть автомат прямо сейчас без наказания: разница оборотов и фаза в допуске. Для лампы синхронизма на столе (ревизия 74).
/obj/machinery/power/submarine_turbine_generator/proc/sync_ready()
	if(breaker_closed || rpm <= 0)
		return FALSE
	return abs(rpm - grid_ref_rpm()) <= NST_SYNC_SLIP && abs(sync_phase_now()) <= NST_SYNC_PHASE

/// Раз в такт: фиксирует фазу на этот момент и запоминает разницу оборотов с сетью.
/obj/machinery/power/submarine_turbine_generator/proc/update_sync(rpm_now)
	sync_phase = sync_phase_now()
	sync_slip = rpm_now - grid_ref_rpm()
	sync_phase_time = world.time

/// Автомат замкнули не в фазе: скачок тока выбивает его обратно, лопасти получают цикл нагрузки, а при большом сдвиге пробивает обмотки генератора.
/obj/machinery/power/submarine_turbine_generator/proc/out_of_phase(mob/user, phase)
	trip_reason = "OUT OF PHASE"
	nsr_visible(SPAN_DANGER("The breaker slams shut out of phase and the current surge throws it open again!"), SPAN_DANGER("Автомат замыкается не в фазе, и скачок тока выбивает его обратно!"))
	playsound(src, NS_SND_TRIP, 80, TRUE)
	if(user)
		to_chat(user, SPAN_WARNING(nsr_tr("The shaft was [round(phase)] degrees off the grid phase.", "Вал был сдвинут относительно фазы сети на [round(phase)] градусов.")))
	add_cycle()
	if(phase > NST_SYNC_BURN)
		overload()

/// Пытается подключить генератор к сети. Нужны: обороты вала рядом с сетью (NST_SYNC_SLIP), кабель под генератором и совпадение фазы (NST_SYNC_PHASE), иначе скачок тока.
/// Может ли регулятор сам подключить генератор (ревизия 21): он включён и исправен, генератор цел, есть кабель, автомат не отключён вручную и не после
/// поломки (потерянная лопасть, разрушенная секция), стопорный клапан не закрыт. После срабатывания по оборотам или по отсутствию сети подключает снова.
/obj/machinery/power/submarine_turbine_generator/proc/auto_sync_ok()
	if(!governor_on || !governor_ok || stop_tripped || breaker_closed || overloaded || !powernet)
		return FALSE
	return (trip_reason in list("", "UNDERSPEED", "OVERSPEED", "NO GRID", "OUT OF PHASE"))

/obj/machinery/power/submarine_turbine_generator/proc/try_close_breaker(mob/user)
	if(breaker_closed)
		return TRUE
	if(overloaded)
		nsr_deny(user, nsr_tr("Cannot connect: the generator is burnt out. Needed: [repair_missing()].", "Нельзя подключить: генератор сгорел. Нужно: [repair_missing(TRUE)]."))
		return FALSE
	var/rpm_now = shaft_rpm()
	var/grid_now = grid_ref_rpm()
	if(abs(rpm_now - grid_now) > NST_SYNC_SLIP)
		nsr_deny(user, nsr_tr("Cannot connect: the shaft ([round(rpm_now)] rpm) is out of step with the grid ([round(grid_now)] rpm). The difference must be under [NST_SYNC_SLIP] rpm.", "Нельзя подключить: вал ([round(rpm_now)] об/мин) не в такт с сетью ([round(grid_now)] об/мин). Разница должна быть меньше [NST_SYNC_SLIP] об/мин."))
		return FALSE
	if(!powernet)
		nsr_deny(user, nsr_trf(user, "Cannot connect: there is no grid cable under the generator.", "Нельзя подключить: под генератором нет кабеля сети."))
		return FALSE
	var/phase_now = sync_phase_now()
	if(abs(phase_now) > NST_SYNC_PHASE)
		out_of_phase(user, abs(phase_now))
		return FALSE
	breaker_closed = TRUE
	sync_phase = 0
	trip_reason = ""
	nsr_visible(SPAN_NOTICE("The generator breaker closes with a heavy clunk."), SPAN_NOTICE("Автомат генератора замыкается с тяжёлым щелчком."))
	playsound(src, NS_SND_BREAKER, 40, TRUE)
	return TRUE

/obj/machinery/power/submarine_turbine_generator/proc/trip_stop_valve(reason)
	if(stop_tripped)
		return
	stop_tripped = TRUE
	stop_reason = reason
	nsr_visible(SPAN_DANGER("The turbine stop valve slams shut ([reason])!"), SPAN_DANGER("Стопорный клапан турбины захлопывается ([nsr_ru_of(reason)])!"))
	playsound(src, NS_SND_TRIP, 80, TRUE)
	add_cycle()

/// Работает ли автоматика защиты. Настройка сервера сильнее обхода и оборванного провода.
/obj/machinery/power/submarine_turbine_generator/proc/protection_active()
	if(!nst_bypass_allowed())
		return TRUE
	return !(protection_bypass || protection_cut)

/// Включает или выключает обход защиты. Включение пишется в журнал и сообщается админам: оно позволяет сломать турбину.
/obj/machinery/power/submarine_turbine_generator/proc/set_protection_bypass(state, mob/user)
	state = !!state
	if(state == protection_bypass)
		return
	protection_bypass = state
	cond_over = 0
	if(state)
		log_and_message_admins("bypassed the protection of turbine '[turbine_id]'.", user)

/// Переключить регулятор оборотов. Зовут и окно пульта, и тумблер на столе (ревизия 36).
/obj/machinery/power/submarine_turbine_generator/proc/act_governor_toggle(mob/user)
	if(!governor_ok)
		if(user)
			nsr_deny(user, nsr_tr("The governor has failed.", "Регулятор отказал."))
		return
	governor_on = !governor_on
	if(governor_on)
		// Включение без толчка: заслонка остаётся где была, интеграл подбирается под неё.
		governor_integral = clamp(admission - NST_GOV_KP * (governor_set - shaft_rpm()) / 1000, -100, 100)

/// Автомат генератора: разомкнуть, если замкнут, иначе попробовать замкнуть (условия синхронизации проверяет try_close_breaker).
/obj/machinery/power/submarine_turbine_generator/proc/act_breaker_toggle(mob/user)
	if(breaker_closed)
		open_breaker("MANUAL")
	else
		try_close_breaker(user)

/// Сдвиг впускной заслонки вручную на amount процентов. Зовут и окно пульта, и кнопки на столе (ревизия 41). Возвращает TRUE, если заслонка сдвинута.
/// Язык игрока уже выбран вызывающим.
/obj/machinery/power/submarine_turbine_generator/proc/act_adm_move(mob/user, amount)
	if(governor_on && governor_ok)
		if(user)
			nsr_deny(user, nsr_tr("The governor holds the admission valve. Switch it off for manual control.", "Регулятор держит впускной клапан. Выключите его для ручного управления."))
		return FALSE
	if(stop_tripped)
		if(user)
			nsr_deny(user, nsr_tr("The stop valve is shut: reset it first.", "Стопорный клапан закрыт: сначала сбросьте его."))
		return FALSE
	admission = clamp(admission + amount, 0, 100)
	return TRUE

/// Сдвиг уставки регулятора на amount оборотов в минуту. Зовут и окно пульта, и кнопки на столе (ревизия 41).
/obj/machinery/power/submarine_turbine_generator/proc/act_gov_set(mob/user, amount)
	governor_set = clamp(governor_set + amount, NST_GOV_SET_MIN, NST_GOV_SET_MAX)

/// Подтвердить тревоги табло. Зовут и окно пульта, и физическая кнопка на столе (ревизия 34). Язык игрока уже выбран вызывающим.
/obj/machinery/power/submarine_turbine_generator/proc/act_ack(mob/user)
	if(annunciator.has_unacked() || annunciator.fault_buzz)
		annunciator.acknowledge()
		fault_buzz_stop()
	else if(user)
		to_chat(user, SPAN_NOTICE(nsr_tr("No unacknowledged alarm.", "Неподтверждённых тревог нет.")))

/// Аварийный останов оператором: стопорный клапан закрывается сразу. Зовут и окно пульта, и кнопка под крышкой на столе.
/obj/machinery/power/submarine_turbine_generator/proc/act_emergency_stop(mob/user)
	if(stop_tripped)
		if(user)
			to_chat(user, SPAN_NOTICE(nsr_tr("The stop valve is already shut.", "Стопорный клапан уже закрыт.")))
		return
	trip_stop_valve("EMERGENCY STOP")

/// Сброс стопорного клапана оператором. Только когда обороты упали ниже NST_RPM_STOP_RESET; заслонка при этом закрывается.
/obj/machinery/power/submarine_turbine_generator/proc/reset_stop_valve(mob/user)
	if(!stop_tripped)
		return TRUE
	if(shaft_rpm() >= NST_RPM_STOP_RESET)
		nsr_deny(user, nsr_trf(user, "Cannot reset the stop valve: the shaft must slow below [NST_RPM_STOP_RESET] rpm first.", "Нельзя сбросить стопорный клапан: вал должен замедлиться ниже [NST_RPM_STOP_RESET] об/мин."))
		return FALSE
	if(lp2 && !QDELETED(lp2) && lp2.air2.return_pressure() / NSR_KPA_PER_BAR > NST_COND_TRIP_BAR * 0.5)
		nsr_deny(user, nsr_trf(user, "Cannot reset the stop valve: the pressure at the condenser is still too high. Cool it down first.", "Нельзя сбросить стопорный клапан: давление у конденсатора ещё слишком высокое. Сначала остудите его."))
		return FALSE
	stop_tripped = FALSE
	stop_reason = ""
	admission = 0
	governor_integral = 0
	nsr_visible(SPAN_NOTICE("The turbine stop valve is reset and the admission valve is closed."), SPAN_NOTICE("Стопорный клапан турбины сброшен, впускная заслонка закрыта."))
	return TRUE

/// Повреждения от оборотов выше NST_RPM_DAMAGE и разрушение секций на NST_RPM_EXPLODE. Возвращает TRUE, если что-то разрушилось.
/obj/machinery/power/submarine_turbine_generator/proc/apply_overspeed(rpm_now, dt)
	var/broken_before = count_broken()
	var/rows_before = count_lost_rows()
	var/damage = (rpm_now - NST_RPM_DAMAGE) / 1000 * NST_DAMAGE_RATE * dt
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		S.take_overspeed_damage(damage)
	if(rpm_now >= NST_RPM_EXPLODE)
		// Длинные лопасти низкого давления рвёт первыми (запас прочности делится на множитель ступени), но сильно изношенный высокого давления может уйти раньше.
		var/obj/machinery/atmospherics/binary/submarine_turbine_section/weakest
		for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
			if(!S.broken && (!weakest || S.health_frac / S.stress_mult < weakest.health_frac / weakest.stress_mult))
				weakest = S
		if(weakest)
			weakest.wreck()
	return handle_wrecks(broken_before, rows_before)

/// Сбой пультов турбины после разрушения секции (ревизия 73, переделано в ревизии 75 по решению автора): на пультах звучит низкий гудок (и на маяке),
/// пока тревоги не подтвердят на пульте или нажатием на маяк. Окно и плитки не красятся и ничего не блокируют.
/obj/machinery/power/submarine_turbine_generator/proc/console_fault()
	if(annunciator.fault_buzz)
		return
	annunciator.fault_buzz = TRUE
	for(var/obj/machinery/computer/submarine_turbine_console/C in GLOB.submarine_turbine_consoles)
		if(C.get_unit() == src)
			buzz_tokens += GLOB.sound_player.PlayLoopingSound(C, "nstbz_\ref[C]", NS_SND_LOW_BUZZER, volume = NS_FAULT_BUZZ_VOLUME, range = 7, falloff = 3, prefer_mute = TRUE)

/// Гудок сбоя пультов: выключить.
/obj/machinery/power/submarine_turbine_generator/proc/fault_buzz_stop()
	annunciator.fault_buzz = FALSE
	for(var/datum/sound_token/T in buzz_tokens)
		qdel(T)
	buzz_tokens.Cut()

/// Если с broken_before разрушились секции или с rows_before потеряны ряды лопастей: сорванные лопасти уносят часть энергии вала,
/// автомат срабатывает от удара. Возвращает TRUE, если что-то случилось.
/obj/machinery/power/submarine_turbine_generator/proc/handle_wrecks(broken_before, rows_before = 0)
	. = FALSE
	var/wrecked = count_broken() - broken_before
	var/rows_new = max(0, count_lost_rows() - rows_before)
	if(rows_new > 0)
		shaft_energy *= NST_ROW_LOSS_KEEP ** rows_new
		nsr_visible(SPAN_DANGER("A bang from inside the turbine: a row of blades has torn loose!"), SPAN_DANGER("Хлопок внутри турбины: ряд лопаток сорвало!"))
		playsound(src, NS_SND_TRIP, 70, TRUE)
		if(!wrecked)
			open_breaker("BLADE LOST")
		. = TRUE
	if(wrecked > 0)
		console_fault()
		var/was_closed = breaker_closed
		shaft_energy *= NST_WRECK_ENERGY_KEEP ** wrecked
		open_breaker("SECTION WRECKED")
		// Разрушение под нагрузкой даёт скачок: генератор перегружается (ремонт в submarine_turbine_service.dm).
		if(was_closed)
			overload()
		// Разрушенная секция закупорена, пар нужно сразу перекрыть.
		trip_stop_valve("SECTION WRECKED")
		. = TRUE

/// Один цикл нагрузки на ротор (пуск, срабатывание защиты): малая усталость всем рядам всех секций.
/obj/machinery/power/submarine_turbine_generator/proc/add_cycle()
	var/broken_before = count_broken()
	var/rows_before = count_lost_rows()
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		S.apply_fatigue(NST_CYCLE_FATIGUE)
	handle_wrecks(broken_before, rows_before)

/// Эрозия влажным паром во всех секциях за dt секунд.
/obj/machinery/power/submarine_turbine_generator/proc/apply_blade_wear(dt, rpm_now)
	var/broken_before = count_broken()
	var/rows_before = count_lost_rows()
	update_separator(dt, rpm_now)
	// Плохой вакуум у конденсатора: давление за последней секцией выше NST_BACKP_BAR.
	backp_factor = 0
	if(lp2 && !QDELETED(lp2))
		backp_factor = clamp((lp2.air2.return_pressure() / NSR_KPA_PER_BAR - NST_BACKP_BAR) / (NST_COND_TRIP_BAR - NST_BACKP_BAR), 0, 1)
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		// Влагоотделитель стоит после высокого давления и защищает только секции низкого.
		S.wear_blades(dt, rpm_now, (S.stage == NST_STAGE_HP) ? 1 : wet_mult)
		S.wear_backpressure(dt, rpm_now, backp_factor)
	handle_wrecks(broken_before, rows_before)

/// Доля пика критической полосы оборотов (ревизия 80): 0 вне полосы, 1 в её центре, между ними линейно.
/obj/machinery/power/submarine_turbine_generator/proc/crit_factor()
	var/mid = (NST_RPM_CRIT_LO + NST_RPM_CRIT_HI) / 2
	var/half = (NST_RPM_CRIT_HI - NST_RPM_CRIT_LO) / 2
	return clamp(1 - abs(rpm - mid) / half, 0, 1)

/// Пересчитывает вибрацию: растёт с оборотами, износом секций, разрушенной секцией, перебором оборотов и критической полосой; число догоняет расчёт плавно.
/obj/machinery/power/submarine_turbine_generator/proc/update_vibration(dt)
	var/factor = (rpm / NST_VIB_RPM_REF) ** 2
	var/target = NST_VIB_RPM * factor
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		if(S.broken)
			target += NST_VIB_WRECK * factor
		else
			target += (NST_VIB_WEAR * (1 - S.health_frac) + NST_VIB_ROW * S.lost_rows()) * factor
	if(rpm > NST_RPM_DAMAGE)
		target += (rpm - NST_RPM_DAMAGE) / 1000 * NST_VIB_OVER
	// Критические обороты (ревизия 80): острый пик резонанса. Изношенный ротор резонирует сильнее.
	var/crit = crit_factor()
	if(crit > 0)
		var/weakest = 1
		for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
			if(S.broken)
				weakest = 0
			else
				weakest = min(weakest, S.health_frac)
		target += (NST_VIB_CRIT + NST_VIB_CRIT_WEAR * (1 - weakest)) * crit
		if(world.time >= next_crit_message)
			next_crit_message = world.time + NST_CRIT_MSG_COOLDOWN SECONDS
			nsr_visible(SPAN_WARNING("The turbine shaft shudders as it passes through its resonance."), SPAN_WARNING("Вал турбины содрогается: он проходит критические обороты."))
	vibration += (target - vibration) * min(1, dt / NST_VIB_LAG)
	if(vibration < 0.05)
		vibration = 0

/// Сильная вибрация медленно разбивает секции сама (качает опоры): выше NST_VIB_DANGER, тем быстрее.
/obj/machinery/power/submarine_turbine_generator/proc/apply_vibration_wear(dt)
	if(vibration <= NST_VIB_DANGER)
		return
	var/broken_before = count_broken()
	var/rows_before = count_lost_rows()
	var/damage = (vibration / NST_VIB_DANGER - 1) * NST_VIB_DAMAGE * dt
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		S.take_overspeed_damage(damage)
	handle_wrecks(broken_before, rows_before)

/// Тряска в зале: выше NST_VIB_HIGH экран у людей рядом слегка дрожит (пиксели, не тайлы), турбина гремит на опорах.
/obj/machinery/power/submarine_turbine_generator/proc/update_vibration_effects()
	if(vibration < NST_VIB_HIGH)
		return
	var/frac = clamp((vibration - NST_VIB_HIGH) / (NST_VIB_MAX - NST_VIB_HIGH), 0, 1)
	var/base_px = NST_SHAKE_PX_MIN + (NST_SHAKE_PX_MAX - NST_SHAKE_PX_MIN) * frac
	for(var/mob/living/M in range(NST_SHAKE_RANGE, src))
		if(!M.client || M.stat == DEAD)
			continue
		// Дальше трёх тайлов тряска слабеет, на краю радиуса остаётся треть.
		var/dist = get_dist(M, src)
		var/falloff = dist <= 3 ? 1 : 1 - 0.65 * (dist - 3) / (NST_SHAKE_RANGE - 3)
		M.nst_gentle_shake(NST_SHAKE_TIME, base_px * falloff)
	if(world.time >= next_vib_sound)
		var/heavy = vibration >= NST_VIB_DANGER
		next_vib_sound = world.time + (heavy ? 21 SECONDS : 11.5 SECONDS)
		playsound(src, heavy ? NS_SND_VIBRATION_HEAVY : NS_SND_VIBRATION, heavy ? 45 : 30, FALSE, 4)
	if(world.time >= next_vib_message)
		next_vib_message = world.time + 12 SECONDS
		nsr_visible(SPAN_WARNING("The whole turbine rattles on its mounts."), SPAN_WARNING("Вся турбина дребезжит на креплениях."))

/// Мягкая тряска экрана: короткие сдвиги картинки на пару пикселей (стоковый shake_camera прыгает на целые тайлы, для вибрации он слишком резкий).
/mob/proc/nst_gentle_shake(duration, pixels)
	if(!client || shakecamera || pixels < 0.6)
		return
	shakecamera = 1
	var/client/C = client
	var/ox = C.pixel_x
	var/oy = C.pixel_y
	var/amp = round(pixels + 0.4)
	var/steps = max(1, round(duration / NST_SHAKE_STEP))
	for(var/i = 1 to steps)
		var/nx = ox + rand(-amp, amp)
		var/ny = oy + rand(-amp, amp)
		if(i == 1)
			animate(C, pixel_x = nx, pixel_y = ny, time = NST_SHAKE_STEP)
		else
			animate(pixel_x = nx, pixel_y = ny, time = NST_SHAKE_STEP)
	animate(pixel_x = ox, pixel_y = oy, time = NST_SHAKE_STEP)
	addtimer(new Callback(src, PROC_REF(nst_end_shake)), duration + NST_SHAKE_STEP)

/mob/proc/nst_end_shake()
	shakecamera = 0

/// Звуки турбины: пуск (один раз), гул (петля, громкость по оборотам), остановка (один раз).
/// У стокового sound_token нет регулировки частоты, поэтому обороты слышны только по громкости.
/obj/machinery/power/submarine_turbine_generator/proc/update_sound()
	if(!snd_running && rpm >= NST_SND_RPM_ON)
		snd_running = TRUE
		snd_loop_time = world.time + NST_SND_LOOP_DELAY
		playsound(src, NS_SND_TURBINE_START, 50, FALSE, 7)
	else if(snd_running && rpm < NST_SND_RPM_OFF)
		snd_running = FALSE
		QDEL_NULL(sound_token)
		playsound(src, NS_SND_TURBINE_STOP, 50, FALSE, 7)
	if(!snd_running || world.time < snd_loop_time)
		return
	var/volume = 8 + 24 * clamp(rpm / NST_VIB_RPM_REF, 0, 1.2)
	if(!sound_token)
		sound_token = GLOB.sound_player.PlayLoopingSound(src, "nst_turbine_\ref[src]", NS_SND_TURBINE_LOOP, volume = volume, range = 9, falloff = 3, prefer_mute = TRUE)
	else
		sound_token.SetVolume(volume)

/obj/machinery/power/submarine_turbine_generator/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL и остановил бы обработку.
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	if(!parts_intact())
		find_parts()
	var/rpm_now = shaft_rpm()
	nsr_update_shaft(rpm_now)

	// Регулятор оборотов (ревизия 73): ПИ с ограничением скорости открытия. Пропорциональная часть не даёт перерегулирования, интегральная держит
	// уставку под нагрузкой. Интеграл копится только пока заслонка не упёрлась в предел. Пока стопорный клапан закрыт, регулятор стоит.
	// Автосинхронизация: рядом с номиналом регулятор сам следит за плавающей частотой сети и держит вал чуть быстрее неё.
	if(governor_on && governor_ok && !stop_tripped)
		var/gov_target = governor_set
		if(auto_sync_ok() && abs(governor_set - NST_RPM_RATED) <= NST_AUTO_SYNC_CATCH)
			gov_target = grid_ref_rpm() + NST_AUTO_SYNC_BIAS
		var/gov_err = (gov_target - rpm_now) / 1000
		var/gov_raw = NST_GOV_KP * gov_err + governor_integral
		admission = min(admission + NST_GOV_OPEN_RATE * dt, clamp(gov_raw, 0, 100))
		if((gov_raw > 0 && gov_raw < 100) || (gov_raw >= 100 && gov_err < 0) || (gov_raw <= 0 && gov_err > 0))
			governor_integral = clamp(governor_integral + NST_GOV_KI * gov_err * dt, -100, 100)

	// Пар идёт через секции по порядку; заслонка есть только у высокого давления.
	var/work = 0
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		work += S.run_section(dt, S.stage == NST_STAGE_HP ? (stop_tripped ? 0 : admission / 100) : 1)
	// Ревизия 73: на малых оборотах струя бьёт по лопаткам почти без пользы (отношение скоростей), пар раскручивает вал медленно и тем быстрее, чем он быстрее.
	steam_power = work / dt * nst_speed_factor(rpm_now)

	// Трение: парусность растёт с кубом оборотов, подшипники и уплотнения линейно (ревизия 73: слабый пар вал уже не держит).
	var/friction_power = NST_WINDAGE * (rpm_now / 1000) ** 3 + NST_BEARING * (rpm_now / 1000)
	// Тормоз вала (ревизия 73): когда пара нет, автомат разомкнут и вал почти остановился, он гасит выбег.
	if(!breaker_closed && rpm_now < NST_BRAKE_RPM && (stop_tripped || admission <= 0.5))
		friction_power += NST_BRAKE_COEF * (rpm_now / 1000)
	// Гребной винт на том же валу (этап B): берёт мощность по машинному телеграфу.
	friction_power += nsr_screw_load(rpm_now)

	// Синхронизация (ревизия 73). Фаза вала относительно сети идёт со скоростью (разница оборотов) * NST_SYNC_RATE; замыкать автомат нужно, когда она у нуля.
	// Автоподключение (ревизия 21): пока регулятор включён, он же и синхронизирует генератор. Когда вал NST_AUTO_SYNC_HOLD секунд держится рядом с сетью,
	// он ждёт, пока фаза пройдёт через нуль, и сам включает автомат. Регулятор выключен: подключать вручную по синхроскопу.
	update_sync(rpm_now)
	if(auto_sync_ok() && abs(sync_slip) <= NST_AUTO_SYNC_SLIP)
		auto_sync_timer += dt
		if(auto_sync_timer >= NST_AUTO_SYNC_HOLD && abs(sync_phase_now()) <= NST_AUTO_SYNC_PHASE)
			auto_sync_timer = 0
			try_close_breaker(null)
	else
		auto_sync_timer = 0

	// Генератор: рабочее окно, защита автомата, подача в сеть.
	var/electric_power = 0
	last_demand = 0
	if(breaker_closed)
		if(rpm_now < NST_RPM_TRIP_LO)
			open_breaker("UNDERSPEED")
		else if(rpm_now > NST_RPM_TRIP_HI)
			open_breaker("OVERSPEED")
		else if(powernet)
			var/sync = clamp((rpm_now - NST_RPM_TRIP_LO) / (NST_RPM_SYNC_LO - NST_RPM_TRIP_LO), 0, 1) * clamp((NST_RPM_TRIP_HI - rpm_now) / (NST_RPM_TRIP_HI - NST_RPM_SYNC_HI), 0, 1)
			last_demand = grid_demand()
			electric_power = min(NST_GEN_MAX * sync, last_demand)
			add_avail(electric_power)
		else
			open_breaker("NO GRID")
	last_output = electric_power

	// Баланс энергии вала: пар даёт, генератор и трение забирают.
	shaft_energy = max(0, shaft_energy + (steam_power - electric_power / NST_GEN_EFF - friction_power) * dt)
	rpm = shaft_rpm()

	// Давление у конденсатора слишком высокое и держится: конденсатор не справляется, стопорный клапан закрывается.
	if(lp2 && !QDELETED(lp2) && !stop_tripped && protection_active())
		if(lp2.air2.return_pressure() / NSR_KPA_PER_BAR > NST_COND_TRIP_BAR)
			cond_over += dt
			if(cond_over >= NST_COND_TRIP_TIME)
				trip_stop_valve("CONDENSER PRESSURE")
		else
			cond_over = 0
	// Пуск с нуля это цикл: усталость лопастей.
	if(rpm < NST_START_RPM_LO)
		was_stopped = TRUE
	else if(was_stopped && rpm > NST_START_RPM_HI)
		was_stopped = FALSE
		add_cycle()
	// Эрозия лопастей влажным паром (медленная).
	apply_blade_wear(dt, rpm)

	// Защиты.
	if(!stop_tripped && protection_active() && rpm >= NST_RPM_STOP)
		trip_stop_valve("OVERSPEED")
	if(rpm > NST_RPM_DAMAGE)
		apply_overspeed(rpm, dt)
		rpm = shaft_rpm()
	// Вибрация, её последствия и гул.
	update_vibration(dt)
	apply_vibration_wear(dt)
	update_vibration_effects()
	update_sound()
	annunciator.update(compute_alarm_tiles())

/// Уровень каждой плитки табло (id из nst_alarm_labels): 0 норма, 1 предупреждение, 2 критично.
/obj/machinery/power/submarine_turbine_generator/proc/compute_alarm_tiles()
	var/list/tiles = annunciator.blank()
	tiles["overspeed"] = nsr_high_level(rpm, NST_RPM_TRIP_HI, NST_RPM_DAMAGE)
	tiles["vibration"] = nsr_high_level(vibration, NST_VIB_HIGH, NST_VIB_DANGER)
	if(stop_tripped)
		tiles["stop"] = (stop_reason == "EMERGENCY STOP") ? 1 : 2
	if(!breaker_closed && trip_reason && trip_reason != "MANUAL")
		tiles["breaker"] = (trip_reason == "BLADE LOST" || trip_reason == "SECTION WRECKED") ? 2 : 1
	if(overloaded)
		tiles["overload"] = 2
	if(!governor_ok)
		tiles["governor"] = 1
	if(!protection_active() && !bypass_lamp_cut)
		tiles["bypass"] = 1
	var/inlet_bar = 0
	if(hp && !QDELETED(hp))
		inlet_bar = hp.air1.return_pressure() / NSR_KPA_PER_BAR
		tiles["inlet"] = nsr_high_level(inlet_bar, NST_ANN_INLET_WARN_BAR, NST_ANN_INLET_CRIT_BAR)
	if(lp2 && !QDELETED(lp2))
		tiles["cond"] = nsr_high_level(lp2.air2.return_pressure() / NSR_KPA_PER_BAR, NST_ANN_COND_WARN_BAR, NST_COND_TRIP_BAR)
	var/blades = 0
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in get_sections())
		if(S.broken || S.health_frac < 0.5)
			blades = 2
		else if(S.health_frac < NST_ANN_BLADE_WARN || S.lost_rows() > 0)
			blades = max(blades, 1)
	tiles["blades"] = blades
	for(var/obj/machinery/atmospherics/binary/submarine_relief_valve/V in GLOB.submarine_relief_valves)
		if(V.turbine_id != turbine_id)
			continue
		if(V.locked_shut)
			tiles["relief"] = (inlet_bar >= NST_ANN_INLET_WARN_BAR) ? 2 : 1
		else if(V.last_flow > 0)
			tiles["relief"] = 1
		break
	// Ручной обход (отдельный клапан): пока он открыт, плитка не меньше жёлтой, чтобы о нём не забыли.
	for(var/obj/machinery/atmospherics/binary/submarine_bypass_valve/B in GLOB.submarine_bypass_valves)
		if(B.turbine_id == turbine_id && B.manual_pos > 0)
			tiles["relief"] = max(tiles["relief"], 1)
			break
	return tiles

// ----------------------------------------------------------------------------
// НАГРУЗОЧНЫЙ БЛОК (ТЕСТ)
// ----------------------------------------------------------------------------

/// Потребитель на заказ для проверки турбины: нажатие рукой переключает нагрузку. Тянет ток из сети под собой (нужен узловой кабель).
/obj/machinery/power/submarine_load_bank
	name = "test load bank"
	desc = "A bank of resistors that burns electricity as heat. Touch it to change the load. A test fixture for the turbine."
	// Временно: корпус СМЭС из стока. Заменить своим.
	icon = 'icons/obj/machines/power/smes.dmi'
	icon_state = "smes"
	color = "#b07a3a"
	density = TRUE
	anchored = TRUE
	construct_state = null
	uncreated_component_parts = null
	can_use_tools = FALSE
	/// Ступени нагрузки, Вт.
	var/list/load_steps = list(0, 25000, 50000, 100000, 150000, 200000)
	var/step_index = 1
	var/load_w = 0
	/// Сколько удалось взять из сети в прошлый такт, Вт.
	var/drawn = 0

/obj/machinery/power/submarine_load_bank/physical_attack_hand(mob/user)
	step_index = (step_index % length(load_steps)) + 1
	load_w = load_steps[step_index]
	nsr_visible(SPAN_NOTICE("\The [user] sets \the [src] to [load_w / 1000] kW."), SPAN_NOTICE("[user] выставляет [src] на [load_w / 1000] кВт."))
	playsound(src, NS_SND_BREAKER, 40, TRUE)
	update_desc()
	return TRUE

/obj/machinery/power/submarine_load_bank/proc/update_desc()
	desc = "[initial(desc)] Set to [load_w / 1000] kW, getting [round(drawn / 1000, 0.1)] kW."

/obj/machinery/power/submarine_load_bank/Process()
	// Родительский Process() не зовём, см. генератор.
	var/before = drawn
	drawn = 0
	if(load_w > 0 && powernet)
		drawn = draw_power(load_w)
	if(drawn != before)
		update_desc()

// ----------------------------------------------------------------------------
// ПУЛЬТ ТУРБИНЫ
// ----------------------------------------------------------------------------

/obj/machinery/computer/submarine_turbine_console
	name = "turbine control panel"
	desc = "A heavy control panel for the steam turbine: the admission (inlet) valve, the speed governor, the generator breaker, the stop valve and the condenser cooling."
	machine_name = "turbine control panel"
	machine_desc = "Used to operate the steam turbine: admission valve, speed governor, generator breaker, stop valve and condenser cooling."
	// Спрайт временный: блок управления из стокового Бэя, окрашенный. Заменить на свой.
	icon = 'icons/obj/machines/power/antimatter.dmi'
	icon_state = "control_on"
	color = "#9fc4ff"
	clicksound = "button"
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE
	// Как у пульта реактора: не собирается из деталей, без экрана и клавиатуры.
	construct_state = null
	// Питание (ревизия 79): пульт берёт его от канала оборудования щитка зоны. У пульта нет платы-чертежа, а без детали питания Бэй навсегда держит флаг NOPOWER,
	// поэтому деталь задана явно. Без питания окно не открывается, лампы и экран стола гаснут. Иммунитет остаётся только к «нет экрана» и «нет клавиатуры».
	uncreated_component_parts = list(/obj/item/stock_parts/power/apc)
	stat_immune = MACHINE_STAT_NOSCREEN | MACHINE_STAT_NOINPUT

	/// Метка турбины, которой управляет пульт. Должна совпадать с turbine_id генератора.
	var/turbine_id = "main"
	var/obj/machinery/power/submarine_turbine_generator/unit
	/// Положение стрелки в прошлый раз, когда окно обновлялось: от него шкала плавно доезжает до нового значения (SVG-анимация).
	var/last_rpm_angle
	/// Выбранная вкладка окна по игрокам (ключ ckey, значение id из nst_tab_ids).
	var/list/ui_tab
	/// Какой допуск нужен, чтобы отключить защиту (ревизия 33). Пока стоковый инженерный, потом заменить на свой из профессий.
	var/list/bypass_access = list(access_engine)
	/// TRUE после ЕМАГа: кардридер больше не проверяет допуск.
	var/access_hacked = FALSE
	/// TRUE, пока оборван провод кардридера.
	var/access_wire_cut = FALSE
	/// До какого момента (world.time) кардридер принимает любую карту после импульса на провод.
	var/access_open_until = 0

/obj/machinery/computer/submarine_turbine_console/Initialize()
	. = ..()
	GLOB.submarine_turbine_consoles += src
	wires = new /datum/wires/submarine_turbine_console(src)

/obj/machinery/computer/submarine_turbine_console/Destroy()
	GLOB.submarine_turbine_consoles -= src
	unit = null
	QDEL_NULL(wires)
	return ..()

/obj/machinery/computer/submarine_turbine_console/on_update_icon()
	// Не вызываем родителя: он рисует экран и клавиатуру компьютера, которых у пульта нет.
	ClearOverlays()
	icon_state = is_powered() ? "control_on" : "control"

/// Щелчок рукой по обесточенному пульту: короткое сообщение вместо молчания (стоковая проверка питания просто не пускает в окно).
/obj/machinery/computer/submarine_turbine_console/physical_attack_hand(mob/user)
	if(!is_powered())
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The panel is dark: it is not receiving power.", "Пульт тёмный: на него не подаётся питание.")))
		return TRUE
	return FALSE

/// Пускает ли кардридер этого человека отключать защиту: нужен допуск из bypass_access, пока кардридер не взломан (ЕМАГ, оборванный провод, импульс).
/obj/machinery/computer/submarine_turbine_console/proc/can_bypass(mob/user)
	if(access_hacked || access_wire_cut || world.time < access_open_until)
		return TRUE
	return user && has_access(bypass_access, user.GetAccess())

/obj/machinery/computer/submarine_turbine_console/emag_act(remaining_charges, mob/user, emag_source)
	if(access_hacked)
		return -1
	access_hacked = TRUE
	var/datum/effect/spark_spread/spark = new /datum/effect/spark_spread
	spark.set_up(3, 1, src)
	spark.start()
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "You short out the ID reader of \the [src].", "Вы закорачиваете считыватель ID у [src].")))
	log_and_message_admins("emagged the ID reader of turbine panel '[turbine_id]'.", user)
	return 1

/// Отвёртка открывает и закрывает панель с проводами, кусачки, мультитул и сигнализатор работают с проводами при открытой панели.
/obj/machinery/computer/submarine_turbine_console/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(isScrewdriver(tool))
		panel_open = !panel_open
		user.nsr_visible("[user] [panel_open ? "opens" : "closes"] the maintenance panel of \the [src].", "[user] [panel_open ? "открывает" : "закрывает"] панель обслуживания [src].", "You [panel_open ? "open" : "close"] the maintenance panel of \the [src].", "Вы [panel_open ? "открываете" : "закрываете"] панель обслуживания [src].")
		playsound(src, 'sound/items/Screwdriver.ogg', 50, TRUE)
		return TRUE
	if(panel_open && (isWirecutter(tool) || isMultitool(tool) || istype(tool, /obj/item/device/assembly/signaler)))
		wires.Interact(user)
		return TRUE
	return ..()

/obj/machinery/computer/submarine_turbine_console/proc/get_unit()
	if(unit && !QDELETED(unit))
		return unit
	unit = null
	for(var/obj/machinery/power/submarine_turbine_generator/G in GLOB.submarine_turbines)
		if(G.turbine_id == turbine_id)
			unit = G
			break
	return unit

/obj/machinery/computer/submarine_turbine_console/proc/get_condenser()
	for(var/obj/machinery/atmospherics/binary/submarine_condenser/C in GLOB.submarine_condensers)
		if(C.turbine_id == turbine_id)
			return C

/obj/machinery/computer/submarine_turbine_console/proc/get_cooler()
	RETURN_TYPE(/obj/machinery/submarine_cooling_pump)
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		if(P.turbine_id == turbine_id)
			return P

/obj/machinery/computer/submarine_turbine_console/proc/get_relief()
	for(var/obj/machinery/atmospherics/binary/submarine_relief_valve/V in GLOB.submarine_relief_valves)
		if(V.turbine_id == turbine_id)
			return V

/obj/machinery/computer/submarine_turbine_console/proc/get_bypass()
	for(var/obj/machinery/atmospherics/binary/submarine_bypass_valve/B in GLOB.submarine_bypass_valves)
		if(B.turbine_id == turbine_id)
			return B

/obj/machinery/computer/submarine_turbine_console/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/// Давление в трубах рядом с секцией, бар. Для пульта.
/obj/machinery/computer/submarine_turbine_console/proc/bar_of(datum/gas_mixture/air)
	if(!air)
		return 0
	return round(air.return_pressure() / NSR_KPA_PER_BAR, 0.1)

/// Вкладки окна: выбранная игроком и список для шапки; «!» в названии значит, что горит жёлтая плитка этой вкладки, «!!» красная.
/obj/machinery/computer/submarine_turbine_console/proc/add_tab_data(mob/user, obj/machinery/power/submarine_turbine_generator/G, list/data)
	var/current = ui_tab ? ui_tab["[user.ckey]"] : null
	if(!(current in nst_tab_ids))
		current = "summary"
	var/list/names = list(
		"summary" = nsr_tr("Overview", "Сводка"),
		"control" = nsr_tr("Control", "Управление"),
		"steam" = nsr_tr("Steam and exhaust", "Пар и выпуск"),
		"sections" = nsr_tr("Sections", "Секции"),
		"help" = nsr_tr("Help", "Справка"))
	var/list/alerts = list()
	var/overall = 0
	for(var/id in nst_tab_ids)
		var/level = 0
		for(var/tile in nst_tab_alarms[id])
			level = max(level, G.annunciator.levels[tile] || 0)
		alerts[id] = level
		overall = max(overall, level)
	alerts["summary"] = overall
	var/list/tab_list = list()
	for(var/id in nst_tab_ids)
		var/level = alerts[id] || 0
		tab_list += list(list("id" = id, "label" = "[level >= 2 ? "!! " : (level == 1 ? "! " : "")][names[id]]"))
	data["tab"] = current
	data["tabs"] = tab_list

/// Данные для окна NanoUI. Шаблон: nano/templates/submarine_turbine_panel.tmpl.
/obj/machinery/computer/submarine_turbine_console/proc/build_ui_data(mob/user)
	var/list/data = list()
	var/obj/machinery/power/submarine_turbine_generator/G = get_unit()
	data["linked"] = !!G
	data["turbineId"] = turbine_id
	if(!G)
		return data
	add_tab_data(user, G, data)
	data["alarmTiles"] = G.annunciator.ui_tiles()
	data["buzz"] = G.annunciator.fault_buzz
	data["alarmUnacked"] = G.annunciator.has_unacked()
	var/rpm_now = round(G.rpm)
	data["rpm"] = rpm_now
	data["rpmMax"] = NST_RPM_EXPLODE
	data["rpmClass"] = "average"
	if(rpm_now >= NST_RPM_STOP)
		data["rpmClass"] = "bad"
	else if(rpm_now >= NST_RPM_SYNC_LO && rpm_now <= NST_RPM_SYNC_HI)
		data["rpmClass"] = "good"
	data["rpmWindowLow"] = NST_RPM_SYNC_LO
	data["rpmWindowHigh"] = NST_RPM_SYNC_HI
	// Круглая шкала: стрелка, засечка уставки регулятора и цветные зоны (рабочее окно, предупреждение, повреждения).
	data["rpmAngle"] = nsr_gauge_angle(rpm_now / NST_RPM_EXPLODE)
	data["rpmAnglePrev"] = isnull(last_rpm_angle) ? data["rpmAngle"] : last_rpm_angle
	last_rpm_angle = data["rpmAngle"]
	data["govAngle"] = nsr_gauge_angle(G.governor_set / NST_RPM_EXPLODE)
	var/green_start = nsr_gauge_len(NST_RPM_SYNC_LO / NST_RPM_EXPLODE)
	var/amber_start = nsr_gauge_len(NST_RPM_SYNC_HI / NST_RPM_EXPLODE)
	var/red_start = nsr_gauge_len(NST_RPM_DAMAGE / NST_RPM_EXPLODE)
	data["gGreenStart"] = green_start
	data["gGreenLen"] = round(amber_start - green_start, 0.1)
	data["gAmberStart"] = amber_start
	data["gAmberLen"] = round(red_start - amber_start, 0.1)
	data["gRedStart"] = red_start
	data["gRedLen"] = round(NSR_GAUGE_ARC - red_start, 0.1)
	// Вибрация.
	data["vib"] = round(G.vibration, 0.1)
	data["vibMax"] = NST_VIB_MAX
	data["vibHigh"] = NST_VIB_HIGH
	data["vibDanger"] = NST_VIB_DANGER
	data["critLo"] = NST_RPM_CRIT_LO
	data["critHi"] = NST_RPM_CRIT_HI
	data["inCrit"] = G.crit_factor() > 0
	data["condTripBar"] = NST_COND_TRIP_BAR
	data["backpBar"] = NST_BACKP_BAR
	data["backpPct"] = round(G.backp_factor * 100)
	data["protBypass"] = G.protection_bypass
	data["protCut"] = G.protection_cut && nst_bypass_allowed()
	data["bypassAccess"] = can_bypass(user)
	data["bypassAllowed"] = nst_bypass_allowed()
	data["stopRpm"] = NST_RPM_STOP
	data["vibClass"] = "good"
	data["vibText"] = nsr_ru((G.vibration > 0) ? "normal" : "still")
	if(G.vibration >= NST_VIB_DANGER)
		data["vibClass"] = "bad"
		data["vibText"] = nsr_ru("DANGER")
	else if(G.vibration >= NST_VIB_HIGH)
		data["vibClass"] = "average"
		data["vibText"] = nsr_ru("HIGH")
	data["admission"] = round(G.admission, 0.1)
	data["effAdmission"] = G.stop_tripped ? 0 : round(G.admission, 0.1)
	data["governorOn"] = G.governor_on
	data["governorOk"] = G.governor_ok
	data["governorSet"] = G.governor_set
	data["breaker"] = G.breaker_closed
	// Синхроскоп (ревизия 73): стрелка вверх это синфазно.
	var/sync_p = G.sync_phase_now()
	var/sync_s = G.rpm - G.grid_ref_rpm()
	data["gridRpm"] = round(G.grid_ref_rpm())
	data["syncSlip"] = round(sync_s, 1)
	data["syncSlipMax"] = NST_SYNC_SLIP
	data["syncPhase"] = round(sync_p)
	data["syncAngle"] = round(sync_p)
	data["syncSlipOk"] = abs(sync_s) <= NST_SYNC_SLIP
	data["syncInPhase"] = (abs(sync_s) <= NST_SYNC_SLIP) && (abs(sync_p) <= NST_SYNC_PHASE)
	data["autoSync"] = (G.governor_on && G.governor_ok)
	data["tripReason"] = nsr_ru(G.trip_reason)
	data["hasGrid"] = !!G.powernet
	data["stopTripped"] = G.stop_tripped
	data["overloaded"] = G.overloaded
	data["genMissing"] = G.overloaded ? G.repair_missing(nsr_is_ru()) : ""
	data["steamKw"] = round(G.steam_power / 1000, 0.1)
	data["outputKw"] = round(G.last_output / 1000, 0.1)
	data["demandKw"] = round(G.last_demand / 1000, 0.1)
	data["maxKw"] = NST_GEN_MAX / 1000
	data["shaftMj"] = round(G.shaft_energy / 1000000, 0.01)
	var/list/section_list = list()
	for(var/obj/machinery/atmospherics/binary/submarine_turbine_section/S in G.get_sections())
		var/state_class = "good"
		if(S.broken)
			state_class = "bad"
		else if(S.health_frac < 0.5)
			state_class = "bad"
		else if(S.health_frac < 0.9)
			state_class = "average"
		var/list/row_list = list()
		if(S.has_sensor && !S.broken)
			for(var/row in S.rows)
				var/row_pct = round(row * 100)
				row_list += list(list("p" = row_pct, "c" = (row_pct < 50) ? "bad" : ((row_pct < 90) ? "average" : "good")))
		section_list += list(list("name" = (S.stage == NST_STAGE_HP) ? nsr_tr("High-pressure", "высокого давления") : nsr_tr("Low-pressure [S.stage - 1]", "низкого давления [S.stage - 1]"), "health" = round(S.health_frac * 100), "broken" = S.broken, "flow" = round(S.last_flow, 0.1), "kw" = round(S.last_work / 1000, 0.1), "class" = state_class, "sensor" = S.has_sensor, "rows" = row_list, "lost" = S.lost_rows(), "grade" = nsr_ru(S.grade_text())))
	data["sections"] = section_list
	data["missing"] = 3 - length(section_list)
	// Давления по ходу пара: перед турбиной, после высокого, после первой низкого, у конденсатора.
	if(G.hp)
		data["p0"] = bar_of(G.hp.air1)
		data["p1"] = bar_of(G.hp.air2)
	if(G.lp1)
		data["p2"] = bar_of(G.lp1.air2)
	if(G.lp2)
		data["p3"] = bar_of(G.lp2.air2)
	var/obj/machinery/atmospherics/binary/submarine_condenser/C = get_condenser()
	data["hasCondenser"] = !!C
	if(C)
		data["cooling"] = round(C.cooling, 0.1)
		data["condAuto"] = C.auto
		data["condAutoSet"] = C.auto_set
		data["condPressure"] = round(C.air1.return_pressure() / NSR_KPA_PER_BAR, 0.1)
		data["condenserFlow"] = round(C.last_flow, 0.1)
		data["condenserMax"] = round(NSR_CONDENSER_CAPACITY * C.cooling / 100 * C.sea_flow(), 0.1)
		data["seaPct"] = round(C.sea_flow() * 100)
	var/obj/machinery/submarine_cooling_pump/CP = get_cooler()
	data["hasCooler"] = !!CP
	if(CP)
		var/cooler_state = CP.get_state_text()
		data["coolerSpeed"] = round(CP.speed)
		data["coolerSpin"] = round(CP.spin)
		data["coolerState"] = nsr_ru(cooler_state)
		data["coolerClass"] = (cooler_state == "BROKEN" || cooler_state == "NO POWER" || cooler_state == "LINE BURST") ? "bad" : ((cooler_state == "AT SPEED") ? "good" : "average")
		data["coolerRadOk"] = CP.rad_ok
		data["coolerRadMax"] = CP.rad_total
		data["coolerBurst"] = CP.burst_parts
		data["coolerCrack"] = CP.crack_parts
	var/obj/machinery/atmospherics/binary/submarine_relief_valve/V = get_relief()
	data["hasRelief"] = !!V
	if(V)
		data["reliefState"] = nsr_ru(V.get_state_text())
		data["reliefClass"] = V.locked_shut ? "bad" : (V.last_flow > 0 ? "average" : "good")
		data["reliefFlow"] = round(V.last_flow, 0.1)
		data["reliefBar"] = V.get_set_bar()
	var/obj/machinery/atmospherics/binary/submarine_bypass_valve/B = get_bypass()
	data["hasBypass"] = !!B
	if(B)
		data["bypassPos"] = B.manual_pos
		data["bypassFlow"] = round(B.last_flow, 0.1)
	return data

/obj/machinery/computer/submarine_turbine_console/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data(user)
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, nsr_tr("submarine_turbine_panel_en.tmpl", "submarine_turbine_panel.tmpl"), nsr_tr("Turbine control panel", "Пульт турбины"), 540, 960)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/computer/submarine_turbine_console/OnTopic(mob/user, href_list, datum/topic_state/state)
	var/action = href_list["action"]
	nsr_lang_for(user)

	if(action == "lang")
		nsr_lang_toggle(user)
		SSnano.close_user_uis(user, src, "main")
		ui_interact(user)
		return TOPIC_HANDLED

	if(action == "tab")
		var/tab_id = href_list["tab"]
		if(tab_id in nst_tab_ids)
			if(!ui_tab)
				ui_tab = list()
			ui_tab["[user.ckey]"] = tab_id
		return TOPIC_REFRESH

	if(action == "rescan")
		unit = null
		var/obj/machinery/power/submarine_turbine_generator/found = get_unit()
		if(found)
			var/part_count = found.find_parts()
			to_chat(user, SPAN_NOTICE(nsr_tr("Linked to turbine '[found.turbine_id]', [part_count] of 3 turbine sections detected, [get_condenser() ? "condenser" : "no condenser"], [get_relief() ? "relief valve" : "no relief valve"].", "Связь с турбиной '[found.turbine_id]': найдено секций турбины [part_count] из 3, [get_condenser() ? "конденсатор подключён" : "нет конденсатора"], [get_relief() ? "предохранительный клапан подключён" : "нет предохранительного клапана"].")))
		else
			nsr_deny(user, nsr_tr("No turbine '[turbine_id]' found.", "Турбина '[turbine_id]' не найдена."))
		return TOPIC_REFRESH

	var/obj/machinery/power/submarine_turbine_generator/G = get_unit()
	if(!G)
		nsr_deny(user, nsr_tr("No link to a turbine.", "Нет связи с турбиной."))
		return TOPIC_HANDLED

	switch(action)
		if("alarm_ack")
			G.act_ack(user)
		if("adm_move")
			var/adm_amount = text2num(href_list["amount"])
			if(!(adm_amount in list(-10, -1, 1, 10)))
				return TOPIC_HANDLED
			G.act_adm_move(user, adm_amount)
		if("gov_toggle")
			G.act_governor_toggle(user)
		if("gov_set")
			var/gov_amount = text2num(href_list["amount"])
			if(!(gov_amount in list(-NST_GOV_SET_STEP, NST_GOV_SET_STEP, -NST_GOV_SET_MID, NST_GOV_SET_MID, -NST_GOV_SET_FINE, NST_GOV_SET_FINE)))
				return TOPIC_HANDLED
			G.act_gov_set(user, gov_amount)
		if("breaker")
			G.act_breaker_toggle(user)
		if("stop_trip")
			G.act_emergency_stop(user)
		if("stop_reset")
			G.reset_stop_valve(user)
		if("prot_bypass")
			if(G.protection_bypass)
				G.set_protection_bypass(FALSE, user)
			else if(!nst_bypass_allowed())
				nsr_deny(user, nsr_tr("The server settings forbid bypassing the turbine protection.", "Настройки сервера запрещают обход защиты турбины."))
			else if(!can_bypass(user))
				nsr_deny(user, nsr_tr("The ID reader refuses: engineering access is required to bypass the turbine protection.", "Кардридер отказывает: для обхода защиты турбины нужен инженерный допуск."))
			else
				var/bypass_label = nsr_tr("Bypass", "Отключить")
				var/bypass_answer = alert(user, nsr_tr("Bypass the turbine protection? The stop valve will no longer close by itself on overspeed or high condenser pressure, and the turbine can be damaged.", "Отключить защиту турбины? Стопорный клапан перестанет закрываться сам при разгоне и высоком давлении у конденсатора, турбину можно повредить."), nsr_tr("Turbine protection", "Защита турбины"), bypass_label, nsr_tr("Cancel", "Отмена"))
				if(bypass_answer == bypass_label)
					G.set_protection_bypass(TRUE, user)
		if("cool_move")
			var/cool_amount = text2num(href_list["amount"])
			var/obj/machinery/atmospherics/binary/submarine_condenser/cond = get_condenser()
			if(!cond)
				nsr_deny(user, nsr_tr("No condenser is connected to this turbine.", "К этой турбине не подключён конденсатор."))
			else if(cool_amount in list(-10, -1, 1, 10))
				cond.act_cool_move(user, cool_amount)
		if("cooler_move")
			var/cooler_amount = text2num(href_list["amount"])
			var/obj/machinery/submarine_cooling_pump/pump = get_cooler()
			if(!pump)
				nsr_deny(user, nsr_tr("No cooling pump is connected to this condenser.", "К конденсатору не подключён насос охлаждения."))
			else if(cooler_amount in list(-10, -1, 1, 10))
				pump.act_speed_move(user, cooler_amount)
		if("cooler_toggle")
			var/obj/machinery/submarine_cooling_pump/pump = get_cooler()
			if(!pump)
				nsr_deny(user, nsr_tr("No cooling pump is connected to this condenser.", "К конденсатору не подключён насос охлаждения."))
			else
				pump.act_toggle(user)
		if("cond_auto")
			var/obj/machinery/atmospherics/binary/submarine_condenser/cond = get_condenser()
			if(!cond)
				nsr_deny(user, nsr_tr("No condenser is connected to this turbine.", "К этой турбине не подключён конденсатор."))
			else
				cond.toggle_auto()
		if("cond_auto_set")
			var/obj/machinery/atmospherics/binary/submarine_condenser/cond = get_condenser()
			var/set_amount = text2num(href_list["amount"])
			if(cond && (set_amount in list(-0.5, -0.1, 0.1, 0.5)))
				cond.act_auto_set_move(user, set_amount)
		if("bypass_move")
			var/obj/machinery/atmospherics/binary/submarine_bypass_valve/bypass_valve = get_bypass()
			var/bypass_amount = text2num(href_list["amount"])
			if(!bypass_valve)
				nsr_deny(user, nsr_tr("No bypass valve is connected to this turbine.", "К этой турбине не подключён клапан обхода."))
			else if(bypass_amount in list(-NST_BYPASS_STEP_BIG, -NST_BYPASS_STEP_SMALL, NST_BYPASS_STEP_SMALL, NST_BYPASS_STEP_BIG))
				bypass_valve.act_bypass_move(user, bypass_amount)
		if("bypass_set")
			var/obj/machinery/atmospherics/binary/submarine_bypass_valve/bypass_set_valve = get_bypass()
			var/bypass_pos = text2num(href_list["pos"])
			if(!bypass_set_valve)
				nsr_deny(user, nsr_tr("No bypass valve is connected to this turbine.", "К этой турбине не подключён клапан обхода."))
			else if(bypass_pos in list(0, 100))
				bypass_set_valve.act_bypass_set(user, bypass_pos)
	return TOPIC_REFRESH
