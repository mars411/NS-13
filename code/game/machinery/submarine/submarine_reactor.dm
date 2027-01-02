/*
	NS-13: реактор подлодки. Этап 1 («ядро и состояния»), пульт БЩУ на NanoUI.
	Подробное описание, настройка и проверка: README.md в этой же папке.

	ЧТО ЗДЕСЬ ЕСТЬ
	- Ядро реактора (/obj/machinery/submarine_reactor_core): вся физика и состояния. Оно же одна из четырёх секций корпуса.
	- Ещё три секции корпуса (/obj/machinery/submarine_reactor_section/...): left_end, middle, right_end.
	  У всех четырёх секций броня снимается гаечным ключом.
	- Пульт БЩУ (/obj/machinery/computer/submarine_reactor_console): окно NanoUI с кнопками,
	  шаблон лежит в nano/templates/submarine_reactor_panel.tmpl.
	  Путь типа «computer» историческая случайность: на карте объект уже стоит, и менять путь без правки карты нельзя.
	  Для игрока это пульт, а не компьютер.

	КАК РАССТАВЛЯТЬ НА КАРТЕ (StrongDMM)
	Четыре секции блоком 2x2: core, left_end, middle, right_end (какая где, не важно, они одинаковые).
	Ядро находит секции в радиусе NSR_SECTION_LINK_RANGE тайлов (по умолчанию 3), а питательный насос, входной порт и паровой порт
	в радиусе NSR_PIPING_LINK_RANGE (по умолчанию 7, берётся ближайший подходящий): в просторном зале они стоят дальше от сосуда.
	Пульт находит ядро по reactor_id (по умолчанию "main" у обоих), расстояние не важно.
	Между пультом и залом реактора должно быть минимум две двери (требование ТЗ, это вопрос карты).

	ЗАГЛУШКИ ДО ЭТАПА 3 (трубы и существующий в Бэе газ пар, GAS_STEAM)
	- Клапан питательной воды: добавляет воду в сосуд из ниоткуда. Работает только пока нет питательного насоса.
	- Клапан пара: стравливает пар. Потом заменится турбиной (steam_flow уже считается для неё).

	ПАРОВОЙ ПОРТ (этап 3а)
	- Паровой порт (/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port) садится на настоящие трубы.
	  Пока порт стоит рядом с ядром, давление пара в сосуде равно давлению в этих трубах, а пар из кипения уходит в трубы.
	- Без порта работает прежний режим: запечатанный сосуд с заглушкой клапана пара. Старая карта продолжает работать.

	СТЕРЖНИ ХОДЯТ НЕ МГНОВЕННО (ревизия 4)
	- Оператор задаёт цель (rods_target), а стержни (rods_pos) идут к ней с конечной скоростью NSR_ROD_SPEED.
	- SCRAM вставляет стержни быстрее (NSR_ROD_SPEED_SCRAM), но тоже не мгновенно.

	СТЕРЖНИ ПО ОТДЕЛЬНОСТИ (ревизия 5)
	- Четыре стержня (NSR_ROD_COUNT), у каждого своя цель и свой привод. Тепловая мощность идёт от их среднего положения.
	  rods_pos и rods_target это средние значения, они считаются сами.

	ЗАМКНУТЫЙ КОНТУР (этап 3б)
	- Вода идёт по кругу: сосуд, пар, паровой порт, трубы, конденсатор, холодная ветка, питательный насос, сосуд.
	  Моли не теряются: сколько воды ушло в пар, столько пара должно вернуться конденсатом.
	- Конденсатор (/obj/machinery/atmospherics/binary/submarine_condenser): остужает пар забортной водой и отдаёт воду
	  в холодную ветку. Холодная ветка это ВОДЯНЫЕ ТРУБЫ (/obj/machinery/atmospherics/pipe/simple/visible/submarine_water,
	  тип соединения CONNECT_TYPE_WATER): к паровым трубам они не стыкуются. В Бэе по трубам ходят только газы, поэтому
	  внутри вода это счёт в молях отдельного вещества Water (GAS_LIQUID_WATER, не пар): без облаков, не кипит, анализатор
	  показывает Water. При утечке зона ZAS сразу конденсирует его в настоящие лужи, так что игрок видит и получает воду, а не пар.
	- Питательный насос (/obj/machinery/atmospherics/binary/submarine_feed_pump): двухпортовое устройство на холодной ветке.
	  Всасывает с востока (по dir насос смотрит напорной стороной), качает воду по водяной трубе к входному порту.
	  Подача падает с ростом давления в сосуде. Ему нужно электропитание: пропало, и охлаждения нет.
	  Обороты насоса идут к уставке с разгоном (10 с до полных) и торможением (около 17 с), без питания насос выбегает,
	  но ещё какое-то время качает воду. На пульте у него круглая шкала оборотов, при работе он гудит (петля звука).
	- Входной порт питательной воды (/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet): приварен к сосуду рядом
	  с ядром, принимает воду из напорной трубы и сливает её в сосуд. Между насосом и портом ставится обычная водяная труба.
	- Без насоса работает прежняя заглушка: клапан питательной воды берёт воду из ниоткуда.
	- Водяная труба (submarine_water) только выпускает воду наружу, воздух помещения в неё не входит.
	  Конденсатор пропускает дальше по холодной ветке только пар (воду), прочие газы остаются на паровой стороне.

	ДВА КОНТУРА (ревизия 14, файл submarine_steam_generator.dm)
	- Если на карте есть парогенераторы (/obj/machinery/submarine_steam_generator) с той же меткой reactor_id, ядро работает в режиме
	  двух контуров (two_circuit): оно не кипит, а греет первичную воду, и тепло уходит в парогенераторы. Первичный контур держит
	  главный насос (/obj/machinery/submarine_primary_pump) и естественная циркуляция. Паровой порт и питательный вход в этом режиме
	  принадлежат парогенераторам и коллектору питательной воды. Без парогенераторов всё работает по-старому.

	НЕ РЕАЛИЗОВАНО НАМЕРЕННО (TBD в GDD, не подменяю догадками)
	- Износ стержней СУЗ и их замена (скафандр, радиация при замене).
	- Питание пульта и стола от АКБ-контура сделано (ревизия 79): через щиток зоны, SCRAM остаётся на жёстком проводе.

	Все числа ЧЕРНОВЫЕ. Они собраны в одном блоке в файле _submarine_defines.dm, меняйте только там.
*/


GLOBAL_LIST_EMPTY(submarine_reactors)
GLOBAL_LIST_EMPTY(submarine_reactor_consoles)
GLOBAL_LIST_EMPTY(submarine_steam_gens)
GLOBAL_LIST_EMPTY(submarine_primary_pumps)
GLOBAL_LIST_EMPTY(submarine_pressurizers)
GLOBAL_LIST_EMPTY(submarine_makeup_pumps)
GLOBAL_LIST_EMPTY(submarine_feed_pumps)

/// Давление насыщения воды при температуре, бар (таблица, между точками линейно). Ниже 100 C считается пропорционально.
/proc/nsr_saturation_pressure(temp)
	var/static/list/temps = list(100, 125, 150, 175, 200, 225, 250, 275, 300, 325, 350, 375)
	var/static/list/pressures = list(1.01, 2.32, 4.76, 8.92, 15.54, 25.5, 39.7, 59.4, 85.9, 120.5, 165.2, 221)
	if(temp <= 100)
		return 1.01 * max(temp, 0) / 100
	for(var/i in 1 to length(temps) - 1)
		if(temp <= temps[i + 1])
			return pressures[i] + (pressures[i + 1] - pressures[i]) * (temp - temps[i]) / (temps[i + 1] - temps[i])
	return 221 + (temp - 375) * 8

/// Плитки табло тревог (ревизия 17): порядок и подписи (русские с ревизии 24, до двух строк по 15 знаков, плитка в пульте узкая). Плитка жёлтая при предупреждении, красная при критической тревоге, мигает, пока её не подтвердили.
/// Вкладки пульта реактора (ревизия 27): идентификаторы по порядку и плитки табло, которые к ним относятся (для знака тревоги на вкладке).
var/global/list/nsr_tab_ids = list("summary", "reactor", "fuel", "primary", "steam", "help")
var/global/list/nsr_tab_alarms = list(
	"reactor" = list("temp", "rps", "xenon", "rodwear"),
	"fuel" = list("fuel", "damage"),
	"primary" = list("ppress_hi", "ppress_lo", "plevel_hi", "plevel_lo", "leak", "pump", "cooling"),
	"steam" = list("steam", "water", "sg", "valve")
)

/// Действия окна пульта, которые теряются вместе с сосудом реактора (ревизия 75). Остальное (насосы, компенсатор, подпитка, парогенераторы, подтверждение тревог) работает, пока цело.
var/global/list/nsr_vessel_actions = list("rods_move", "rods_set", "rod_set", "rod_move", "boost_toggle", "rods_auto", "rods_auto_set", "rps_toggle", "feed_up", "feed_down", "steam_up", "steam_down", "scram", "reset")

var/global/list/nsr_alarm_labels = list(
	"temp" = "CORE TEMP",
	"steam" = "SECONDARY PRESS HIGH",
	"water" = "SG WATER LOW",
	"cooling" = "COOLING LOST",
	"ppress_hi" = "PRIMARY PRESS HIGH",
	"ppress_lo" = "PRIMARY PRESS LOW",
	"plevel_hi" = "PZR LEVEL HIGH",
	"plevel_lo" = "PZR LEVEL LOW",
	"damage" = "FUEL DAMAGE",
	"leak" = "PRIMARY LEAK",
	"sg" = "STEAM GENERATOR",
	"valve" = "STEAM VALVE CLOSED",
	"pump" = "MAIN PUMP",
	"rps" = "AUTO SCRAM",
	"xenon" = "XENON PIT",
	"fuel" = "FUEL LOW",
	"rodwear" = "ROD WEAR"
)

/// Русские подписи плиток (ревизия 24, переключатель языка 24.1): до двух строк по 15 знаков, плитка узкая.
var/global/list/nsr_alarm_labels_ru = list(
	"temp" = "ТЕМПЕРАТУРА ЗОНЫ",
	"steam" = "ДАВЛ. 2 КОНТ. ВЫСОКОЕ",
	"water" = "НИЗКИЙ УРОВЕНЬ ПГ",
	"cooling" = "ПОТЕРЯ ОХЛАЖДЕНИЯ",
	"ppress_hi" = "ДАВЛ. 1 КОНТ. ВЫСОКОЕ",
	"ppress_lo" = "ДАВЛ. 1 КОНТ. НИЗКОЕ",
	"plevel_hi" = "УРОВЕНЬ КД ВЫСОКИЙ",
	"plevel_lo" = "УРОВЕНЬ КД НИЗКИЙ",
	"damage" = "ПОВРЕЖДЕНИЕ ТВЭЛ",
	"leak" = "ТЕЧЬ 1 КОНТУРА",
	"sg" = "ПАРОГЕНЕРАТОР",
	"valve" = "ПАРОВОЙ КЛАПАН ЗАКРЫТ",
	"pump" = "ГЛАВНЫЙ НАСОС",
	"rps" = "АВТО-SCRAM",
	"xenon" = "КСЕНОНОВАЯ ЯМА",
	"fuel" = "ТОПЛИВО: МАЛО",
	"rodwear" = "ИЗНОС СТЕРЖНЕЙ"
)

/// Уровень тревоги по верхнему порогу: 2, если значение не ниже критического, 1, если не ниже предупредительного, иначе 0.
/proc/nsr_high_level(value, warn, crit)
	if(value >= crit)
		return 2
	return (value >= warn) ? 1 : 0

/// То же по нижнему порогу: 2, если значение не выше критического, 1, если не выше предупредительного.
/proc/nsr_low_level(value, warn, crit)
	if(value <= crit)
		return 2
	return (value <= warn) ? 1 : 0

/// Радиус взрыва по энергии. Растёт с кубическим корнем энергии (вдвое больше энергии даёт радиус в 1,26 раза больше). ref_energy даёт ref_range.
/proc/nsr_blast_range(energy, ref_energy, ref_range)
	var/range = ref_range * (energy / max(ref_energy, 0.01)) ** (1 / 3)
	return round(clamp(range, ref_range * NSR_BLAST_RANGE_MIN, ref_range * NSR_BLAST_RANGE_MAX), 0.1)

/// Длина закрашенной части круглой шкалы для доли frac (0-1). Шкала в пульте нарисована дугой в 270 градусов.
/proc/nsr_gauge_len(frac)
	return round(clamp(frac, 0, 1) * NSR_GAUGE_ARC, 0.1)

/// Угол стрелки круглой шкалы для доли frac (0-1): от -135 (слева внизу) до +135 градусов (справа внизу).
/proc/nsr_gauge_angle(frac)
	return round(-135 + 270 * clamp(frac, 0, 1), 0.1)
GLOBAL_LIST_EMPTY(submarine_condensers)

// Все define'ы с числами (черновые [TBD]) лежат в _submarine_defines.dm: так порядок включения файлов в .dme не важен.

/// Снятая броневая плита секции реактора. Это настоящий тяжёлый предмет: его можно таскать (Ctrl+клик, pull).
/// Закрутить плиту обратно можно, только когда она лежит рядом с секцией (в радиусе 1 тайла).
/obj/structure/submarine_reactor_plate
	name = "reactor armour plate"
	desc = "A heavy lead-composite armour plate unbolted from a reactor section. Drag it with Ctrl+click. Leave it next to the section and use a wrench on the section to bolt it back on."
	// Временно: спрайт брони из стокового Бэя, окрашенный. Заменить своим.
	icon = 'icons/obj/robot_component.dmi'
	icon_state = "armor"
	color = "#6b6b75"
	density = TRUE
	anchored = FALSE

/// Общий порядок снятия и установки броневой плиты для всех четырёх секций корпуса (три секции и ядро).
/// Снятая плита ложится на тайл рабочего. Чтобы закрутить обратно, плита должна лежать рядом: её забирает секция.
/// Возвращает TRUE, если плиту после этого нужно переключить: вызывающий сам меняет свой casing_open.
/proc/nsr_wrench_casing(obj/machinery/hull, mob/living/user, is_open)
	if(is_open && !(locate(/obj/structure/submarine_reactor_plate) in range(1, hull)))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The armour plate has to lie next to \the [hull] to bolt it back on.", "Чтобы прикрутить плиту обратно, она должна лежать рядом с [hull].")))
		return FALSE
	// Под давлением первого контура плиту не отвернуть (ревизия 112). Поставить на место можно всегда.
	if(!is_open && nsr_casing_blocked(hull, user))
		return FALSE
	hull.nsr_visible(SPAN_NOTICE("\The [user] starts [is_open ? "securing" : "unbolting"] the armour plate of \the [hull]."), SPAN_NOTICE("[user] начинает [is_open ? "закреплять" : "откручивать"] броневую плиту [hull]."))
	playsound(hull, NS_SND_WRENCH, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_CASING_TIME, hull))
		return FALSE
	// Ревизия 70: состояние плиты могло измениться за время работы (другой клик или другой человек), иначе плиты множились.
	if(!hull.vars["casing_open"] != !is_open)
		return FALSE
	// Давление могли поднять, пока крутили болты.
	if(!is_open && nsr_casing_blocked(hull, user))
		return FALSE
	if(is_open)
		var/obj/structure/submarine_reactor_plate/plate = locate(/obj/structure/submarine_reactor_plate) in range(1, hull)
		if(!plate)
			to_chat(user, SPAN_WARNING(nsr_trf(user, "The armour plate is gone.", "Броневой плиты нет.")))
			return FALSE
		qdel(plate)
	else
		new /obj/structure/submarine_reactor_plate(get_turf(user))
	hull.nsr_visible(SPAN_NOTICE("\The [user] [is_open ? "secures" : "removes"] the armour plate of \the [hull]."), SPAN_NOTICE("[user] [is_open ? "закрепляет" : "снимает"] броневую плиту [hull]."))
	return TRUE

/// Не даёт ли давление в первом контуре отвернуть плиту (ревизия 112, просьба автора): компенсатор держит давление во всём контуре,
/// значит и в корпусе реактора. Порог тот же, что для замены ТВЭЛов. Разрушенный реактор давления не держит. TRUE: нельзя, игроку сказано почему.
/proc/nsr_casing_blocked(obj/machinery/hull, mob/living/user)
	var/obj/machinery/submarine_reactor_core/core = hull
	if(istype(hull, /obj/machinery/submarine_reactor_section))
		var/obj/machinery/submarine_reactor_section/section = hull
		core = section.core
	if(!istype(core) || QDELETED(core) || core.is_dead() || !core.two_circuit || !core.pressurizer || QDELETED(core.pressurizer))
		return FALSE
	if(core.primary_pressure <= NSR_FUEL_SWAP_PRESSURE)
		return FALSE
	var/bar = round(core.primary_pressure, 0.1)
	to_chat(user, SPAN_WARNING(nsr_trf(user, "The bolts will not give: the primary circuit holds [bar] bar, it has to drop below [NSR_FUEL_SWAP_PRESSURE] bar. Switch the pressure automation off, set the heaters to zero and open the relief valve.", "Болты не поддаются: в первом контуре [bar] бар, нужно ниже [NSR_FUEL_SWAP_PRESSURE] бар. Выключите автоматику давления, поставьте нагреватели в ноль и откройте клапан сброса.")))
	return TRUE

// ----------------------------------------------------------------------------
// СЕКЦИЯ КОРПУСА
// ----------------------------------------------------------------------------

/obj/machinery/submarine_reactor_section
	name = "reactor section"
	desc = "A heavy lead-composite armoured section of the reactor vessel. The armour plate is held by bolts."
	// Временный спрайт: существующий в Бэе generator-образный. Заменить на свои.
	icon = 'icons/obj/machines/field_generator.dmi'
	icon_state = "Field_Gen"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	construct_state = null
	uncreated_component_parts = null
	can_use_tools = FALSE
	/// Ядро, к которому привязана секция. Заполняет само ядро при поиске секций.
	var/obj/machinery/submarine_reactor_core/core
	/// TRUE, если броневая плита снята.
	var/casing_open = FALSE

// Три типа ради совместимости со старыми картами: секции одинаковые, их место в блоке 2x2 не важно.
/obj/machinery/submarine_reactor_section/left_end

/obj/machinery/submarine_reactor_section/middle

/obj/machinery/submarine_reactor_section/right_end

/obj/machinery/submarine_reactor_section/Destroy()
	if(core && core.sections)
		core.sections -= src
	core = null
	return ..()

/obj/machinery/submarine_reactor_section/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Ревизия 69: перестройка разрушенного реактора идёт через любую из четырёх частей.
	if(core && !QDELETED(core) && core.is_dead() && core.rebuild_tool(tool, user))
		return TRUE
	// ТВЭЛы, стержни и лом работают через любую из четырёх частей реактора (правки 26.1), у той, по которой кликнули, плита должна быть снята.
	if(core && !QDELETED(core) && core.fuel_tool(tool, user, src))
		return TRUE
	if(!isWrench(tool))
		return ..()
	if(nsr_wrench_casing(src, user, casing_open))
		casing_open = !casing_open
		queue_icon_update()
	return TRUE

/obj/machinery/submarine_reactor_section/on_update_icon()
	// Временная индикация: со снятой бронёй секция полупрозрачна.
	alpha = casing_open ? 150 : 255
	desc = casing_open ? "The armour plate is off. The fuel channels, the coolant pipework and the bare vessel wall show through the open frame, and the radiation is much stronger here. Bolt the plate back on with a wrench." : initial(desc)

// ----------------------------------------------------------------------------
// ЯДРО РЕАКТОРА
// ----------------------------------------------------------------------------

/obj/machinery/submarine_reactor_core
	name = "reactor core"
	desc = "The heart of the submarine. Water boils around the fuel rods, and the steam goes to the turbine."
	// Временный спрайт, см. секцию выше.
	icon = 'icons/obj/machines/field_generator.dmi'
	icon_state = "Field_Gen"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	construct_state = null
	uncreated_component_parts = null
	can_use_tools = FALSE

	/// Метка реактора. Консоли с тем же reactor_id управляют этим реактором.
	var/reactor_id = "main"

	/// Температура активной зоны, C.
	var/core_temperature = NSR_AMBIENT_TEMP
	/// Давление пара в сосуде, бар. Считается из настоящего газа каждый тик, руками не менять.
	var/steam_pressure = 0
	/// Уровень воды в сосуде, 0-100%.
	var/coolant_level = 100
	/// Среднее фактическое положение стержней, 0-100%. Считается из rod_pos, руками не менять. От него зависит тепловая мощность.
	/// Остаточное тепло, доля от NSR_MAX_HEAT_RATE (0 .. NSR_DECAY_FRACTION). Растёт, пока реактор работает, после остановки медленно спадает (Е1).
	var/decay_heat = 0
	/// Ксенон (ревизия 22): йод и ксенон в долях от равновесия при полной мощности (1 = равновесие при стержнях 100%). Копятся после остановки, горят в потоке.
	var/iodine = 0
	var/xenon = 0
	/// Потеря хода стержней из-за ксенона, процентов. Считается каждый шаг, руками не менять.
	var/xenon_penalty = 0
	/// Плотность потока нейтронов (доля мощности вместе с форсажем). Считается каждый шаг, руками не менять.
	var/flux = 0
	/// ТВЭЛы в ядре (ревизия 23): сами предметы лежат внутри ядра. Пустой слот ничего не даёт.
	var/list/fuel_elements
	/// Стартовая загрузка из четырёх свежих ТВЭЛов обогащённого урана. Карта без загрузки ставит FALSE и кладёт ТВЭЛы руками.
	var/preload_fuel = FALSE
	/// Средняя отдача ТВЭЛов относительно четырёх свежих обогащённых (1 = штатная мощность). Считается каждый шаг.
	var/fuel_power = 0
	/// Средняя реакция ТВЭЛов (1 = штатная, меньше = поток догоняет стержни медленнее).
	var/fuel_response = 1
	/// Положение стержней с учётом ксенона и отставания потока, 0-1. От него и от fuel_power зависит мощность.
	var/react_rods = 0
	var/rods_pos = 0
	/// Средняя цель стержней, 0-100%. Считается из rod_target, руками не менять.
	var/rods_target = 0
	/// Фактическое положение каждого стержня, 0-100%. Идёт к цели с конечной скоростью.
	var/list/rod_pos
	/// Куда оператор послал каждый стержень, 0-100%.
	var/list/rod_target
	/// Износ каждого стержня (ревизия 26), 0-100%: от хода, от потока и от SCRAM. Меняется только стержнем-предметом.
	var/list/rod_wear
	/// Материал стержня в каждом приводе (ключи nsr_rod_types, ревизия 63): задаёт скорость износа и скорость привода.
	var/list/rod_mat
	/// Клапан питательной воды, 0-100%. ЗАГЛУШКА до труб.
	var/feedwater_valve = 0
	/// Клапан пара, 0-100%. ЗАГЛУШКА для режима без порта: стравливает пар в никуда. С портом не действует.
	var/steam_valve = 0
	/// Выработка пара за последний тик, моль/с.
	var/steam_flow = 0

	/// SCRAM: стержни сброшены в ноль и заблокированы до сброса.
	var/scrammed = FALSE
	/// Почему сброшены стержни (для пульта): "MANUAL" или причина срабатывания защиты. Пусто, пока SCRAM не включён.
	var/scram_reason = ""
	/// Автоматика стержней (ревизия 19): ПИ-регулятор держит температуру ядра auto_rods_set и сам ведёт все четыре стержня. По умолчанию выключена.
	var/auto_rods = FALSE
	/// Температура ядра, которую держит автоматика стержней, C.
	var/auto_rods_set = NSR_AUTO_RODS_SET
	/// Интегральная часть регулятора стержней, %.
	var/auto_rods_i = 0
	/// Что сейчас делает автоматика стержней, для пульта (пусто, если всё в порядке).
	var/auto_rods_text = ""
	/// Форсаж (ревизия 20): тепловая мощность растёт в NSR_BOOST_MULT раз при тех же стержнях. Выключается сам при SCRAM. По умолчанию выключен.
	var/boost = FALSE
	/// Текущий множитель мощности: плавно идёт к NSR_BOOST_MULT при форсаже и к 1 без него (NSR_BOOST_RATE в секунду).
	var/boost_mult = 1
	/// Аварийная защита (RPS, ревизия 19): если включена, сама роняет стержни при опасном состоянии. По умолчанию выключена.
	var/rps_enabled = FALSE
	/// TRUE, пока оборвано реле защиты на сервисной панели стола реактора (ревизия 55): защита не срабатывает сама, хотя тумблер и лампа говорят «включена».
	var/rps_relay_cut = FALSE
	/// Последний SCRAM устроила защита (плитка AUTO SCRAM горит до сброса SCRAM).
	var/rps_tripped = FALSE
	/// Сосуд разорван давлением (взрыв). Необратимо.
	var/ruptured = FALSE
	/// Активная зона расплавилась. Необратимо.
	var/melted = FALSE

	/// 0 - норма, 1 - предупреждение, 2 - критично.
	var/alarm_level = 0
	var/next_alarm_time = 0
	/// Ревизия 70: время следующего повтора сигнала первой ступени.
	var/next_warn_time = 0
	/// Ревизия 70: непрерывная сирена по температуре и давлению, по одному звуковому жетону на пульт.
	var/list/alarm_loops
	/// 0 - звук тревог включён. Иначе уровень тревоги, при котором звук заглушили: он молчит, пока тревога не станет сильнее или не кончится (ревизия 16).
	var/alarm_mute_level = 0
	/// Табло (ревизия 17, общий класс с ревизии 18): уровни плиток, подтверждения и «первопричина» нового события; ниже прошлое повреждение топлива.
	var/datum/ns_annunciator/annunciator
	/// Зацикленные гудки сбоя пультов (по одному на пульт), пока тревоги не подтвердили.
	var/list/buzz_tokens = list()
	var/alarm_last_damage = 0
	/// Повреждение топлива, 0-100% (ревизия 16). Растёт, пока зона горячее NSR_DAMAGE_TEMP, и необратимо. При 100% зона плавится.
	var/core_damage = 0
	/// Наведённая активность теплоносителя 0..1 (ревизия 113): появляется только в работающем реакторе и медленно спадает.
	var/activity = 0
	/// Течь первичного контура: сосуд лопнул без взрыва (холодный гидравлический разрыв). Вода уходит, пока есть давление. Заваривается сваркой в холодном сосуде без давления.
	var/leaking = FALSE
	/// Сколько «полных разрывов» течёт сейчас в физических трубах первичного контура (ревизия 18), 0 если труб нет или все целы.
	var/pipe_leak_total = 0

	/// Привязанные секции корпуса (три штуки). Само ядро тоже секция, его плита учитывается отдельно.
	var/list/sections
	/// TRUE, если броневая плита самого ядра снята.
	var/casing_open = FALSE

	/// Паровой порт на трубах. Если есть, пар и давление берутся оттуда.
	var/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port/steam_port
	/// Собственный пар сосуда для режима без порта (запечатанный сосуд).
	var/datum/gas_mixture/vessel_air
	/// Питательный насос на холодной ветке. Если есть, воду подаёт он, а клапан питательной воды-заглушка не работает.
	var/obj/machinery/atmospherics/binary/submarine_feed_pump/feed_pump
	/// Входной порт питательной воды на сосуде. Принимает воду из напорной трубы насоса и сливает её в сосуд.
	var/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/feed_inlet

	/// Режим двух контуров (ревизия 14): ядро не кипит, греет первичную воду и отдаёт тепло парогенераторам. Включается, когда найден
	/// хотя бы один парогенератор, и остаётся, даже если их потом разорвало (тогда теплоотвода нет, и это авария, а не возврат к котлу).
	var/two_circuit = FALSE
	/// Парогенераторы этого реактора (режим двух контуров).
	var/list/steam_gens
	/// Главный циркуляционный насос первичного контура.
	var/obj/machinery/submarine_primary_pump/primary_pump
	/// Компенсатор давления (ревизия 15). Без него первичное давление постоянное NSR_PRIMARY_PRESSURE и новых аварий нет.
	var/obj/machinery/submarine_pressurizer/pressurizer
	/// Насос подпитки и слива первичного контура (ревизия 15).
	var/obj/machinery/submarine_makeup_pump/makeup_pump
	/// Давление первичного контура, бар.
	var/primary_pressure = NSR_PRIMARY_PRESSURE
	/// Запас первичной воды, % от номинального (100 - полный контур). Убывает через клапан, растёт подпиткой, влияет на уровень в компенсаторе.
	var/primary_inventory = 100
	/// Заражение второго контура, 0-100 (ревизия 83): пока трубки парогенератора текут, заражение уходит с паром в контур. Фонят турбина, конденсатор и питательный насос. Убывает медленно.
	var/loop_contamination = 0
	/// Охлаждение ядра, доля от нормального (1 - норма). Падает, когда давление ниже давления насыщения: вода кипит в ядре.
	var/cooling_eff = 1
	/// Голосовое оповещение о высоком давлении первичного контура уже прозвучало и ждёт, пока давление упадёт (чтобы не повторяться).
	var/pressure_announced = FALSE

/obj/machinery/submarine_reactor_core/Initialize()
	. = ..()
	GLOB.submarine_reactors += src
	annunciator = new /datum/ns_annunciator(nsr_alarm_labels, nsr_alarm_labels_ru)
	vessel_air = new /datum/gas_mixture(NSR_VESSEL_VOLUME, T0C + NSR_AMBIENT_TEMP)
	rod_pos = list()
	rod_target = list()
	rod_wear = list()
	rod_mat = list()
	for(var/i in 1 to NSR_ROD_COUNT)
		rod_pos += 0
		rod_target += 0
		rod_wear += 0
		rod_mat += "boron"
	// Список по слотам: пустой слот это null. Слоты раздаются частям реактора (fuel_slots_of).
	fuel_elements = list()
	for(var/i in 1 to NSR_FUEL_SLOTS)
		if(preload_fuel)
			fuel_elements += new /obj/item/submarine_fuel_element(src)
		else
			fuel_elements += list(null)
	update_fuel_stats()
	steam_gens = list()
	// Привязка деталей откладывается до конца загрузки карты: парогенераторы должны успеть зарегистрироваться, прежде чем ядро решит, в каком оно режиме.
	return INITIALIZE_HINT_LATELOAD

/obj/machinery/submarine_reactor_core/LateInitialize(mapload, ...)
	link_parts()

/// Привязывает всё, что стоит рядом: секции, парогенераторы, паровой порт (только без парогенераторов), питательный насос, вход, главный насос.
/// Возвращает текст для пульта о том, что найдено.
/obj/machinery/submarine_reactor_core/proc/link_parts()
	find_sections()
	find_steam_gens()
	find_steam_port()
	find_feed_pump()
	find_feed_inlet()
	find_primary_pump()
	find_pressurizer()
	find_makeup_pump()
	queue_icon_update()

/// Ищет парогенераторы с той же меткой реактора (расстояние не важно) и привязывает их. Если найден хотя бы один, включает режим двух контуров.
/obj/machinery/submarine_reactor_core/proc/find_steam_gens()
	for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
		G.core = null
	steam_gens = list()
	for(var/obj/machinery/submarine_steam_generator/G in GLOB.submarine_steam_gens)
		if(QDELETED(G) || G.reactor_id != reactor_id)
			continue
		steam_gens += G
		G.core = src
	if(length(steam_gens))
		two_circuit = TRUE
		// Паровые порты в этом режиме принадлежат парогенераторам.
		if(steam_port)
			steam_port.core = null
			steam_port = null
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			G.find_steam_port()
	return length(steam_gens)

/// Ищет главный насос с той же меткой реактора (расстояние не важно). Возвращает TRUE, если найден.
/obj/machinery/submarine_reactor_core/proc/find_primary_pump()
	if(primary_pump)
		primary_pump.core = null
	primary_pump = null
	for(var/obj/machinery/submarine_primary_pump/P in GLOB.submarine_primary_pumps)
		if(QDELETED(P) || P.reactor_id != reactor_id)
			continue
		primary_pump = P
		P.core = src
		break
	return !!primary_pump

/// Ищет компенсатор давления с той же меткой реактора (расстояние не важно). Возвращает TRUE, если найден.
/obj/machinery/submarine_reactor_core/proc/find_pressurizer()
	if(pressurizer)
		pressurizer.core = null
	pressurizer = null
	for(var/obj/machinery/submarine_pressurizer/P in GLOB.submarine_pressurizers)
		if(QDELETED(P) || P.reactor_id != reactor_id)
			continue
		pressurizer = P
		P.core = src
		break
	return !!pressurizer

/// Ищет насос подпитки с той же меткой реактора. Возвращает TRUE, если найден.
/obj/machinery/submarine_reactor_core/proc/find_makeup_pump()
	if(makeup_pump)
		makeup_pump.core = null
	makeup_pump = null
	for(var/obj/machinery/submarine_makeup_pump/P in GLOB.submarine_makeup_pumps)
		if(QDELETED(P) || P.reactor_id != reactor_id)
			continue
		makeup_pump = P
		P.core = src
		break
	return !!makeup_pump

/// Расчётный уровень воды в компенсаторе, %: от запаса воды и от расширения при нагреве. Может выйти за 0..100 (за 100 это «сплошная вода»).
/obj/machinery/submarine_reactor_core/proc/pzr_level_raw()
	return NSR_PZR_LEVEL_NOM + NSR_PZR_LEVEL_PER_INV * (primary_inventory - 100) + NSR_PZR_LEVEL_PER_C * (core_temperature - NSR_PZR_LEVEL_T_REF)

/// Уровень воды в компенсаторе для пульта и тревог, 0-100%.
/obj/machinery/submarine_reactor_core/proc/pzr_level()
	return clamp(pzr_level_raw(), 0, 100)

/// Расход первичной воды, доля от полного (0-1): от оборотов главного насоса, но не меньше естественной циркуляции.
/obj/machinery/submarine_reactor_core/proc/primary_flow()
	var/flow = NSR_NATURAL_CIRC
	if(primary_pump && !QDELETED(primary_pump))
		flow = max(flow, primary_pump.spin / 100)
	return flow

/// Уровень воды, который видит питательный насос, %: в режиме одного контура это сосуд, в режиме двух самый низкий уровень среди целых парогенераторов.
/obj/machinery/submarine_reactor_core/proc/feed_level()
	if(!two_circuit)
		return coolant_level
	var/lowest = 100
	var/found = FALSE
	for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
		if(G.ruptured)
			continue
		found = TRUE
		lowest = min(lowest, G.coolant_level)
	return found ? lowest : 0

/obj/machinery/submarine_reactor_core/Destroy()
	GLOB.submarine_reactors -= src
	fault_buzz_stop()
	update_alarm_loops(FALSE)
	for(var/obj/machinery/submarine_reactor_section/S in sections)
		S.core = null
	sections = null
	if(steam_port)
		steam_port.core = null
		steam_port = null
	if(feed_pump)
		feed_pump.core = null
		feed_pump = null
	if(feed_inlet)
		feed_inlet.core = null
		feed_inlet = null
	for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
		G.core = null
	steam_gens = null
	if(primary_pump)
		primary_pump.core = null
		primary_pump = null
	if(pressurizer)
		pressurizer.core = null
		pressurizer = null
	if(makeup_pump)
		makeup_pump.core = null
		makeup_pump = null
	vessel_air = null
	rod_pos = null
	rod_target = null
	rod_wear = null
	rod_mat = null
	return ..()

/// Ищет питательный насос рядом (с той же меткой реактора) и привязывает его. Возвращает TRUE, если насос найден.
/obj/machinery/submarine_reactor_core/proc/find_feed_pump()
	feed_pump = null
	for(var/obj/machinery/atmospherics/binary/submarine_feed_pump/P in range(NSR_PIPING_LINK_RANGE, src))
		if(P.reactor_id != reactor_id)
			continue
		if(feed_pump && get_dist(P, src) >= get_dist(feed_pump, src))
			continue
		feed_pump = P
	if(feed_pump)
		feed_pump.core = src
	return !!feed_pump

/// Ищет входной порт питательной воды рядом (с той же меткой реактора) и привязывает его. Возвращает TRUE, если порт найден.
/obj/machinery/submarine_reactor_core/proc/find_feed_inlet()
	feed_inlet = null
	for(var/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/P in range(NSR_PIPING_LINK_RANGE, src))
		if(P.reactor_id != reactor_id)
			continue
		if(feed_inlet && get_dist(P, src) >= get_dist(feed_inlet, src))
			continue
		feed_inlet = P
	if(feed_inlet)
		feed_inlet.core = src
	return !!feed_inlet

/// Питательный насос вливает в сосуд воду (в молях). Возвращает, сколько моль влезло.
/obj/machinery/submarine_reactor_core/proc/add_water(moles)
	if(two_circuit)
		// Питательная вода идёт в парогенераторы, поровну по свободному месту.
		var/total_room = 0
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			if(!G.ruptured)
				total_room += (100 - G.coolant_level) * NSR_SG_MOLES_PER_PERCENT
		if(total_room <= 0)
			return 0
		var/given = min(moles, total_room)
		. = 0
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			if(G.ruptured)
				continue
			var/share = given * ((100 - G.coolant_level) * NSR_SG_MOLES_PER_PERCENT) / total_room
			. += G.add_water(share)
		return .
	var/room = (100 - coolant_level) * NSR_MOLES_PER_PERCENT
	var/added = clamp(moles, 0, room)
	coolant_level = min(100, coolant_level + added / NSR_MOLES_PER_PERCENT)
	return added

/// Ищет паровой порт рядом (с той же меткой реактора) и привязывает его. Возвращает TRUE, если порт найден.
/obj/machinery/submarine_reactor_core/proc/find_steam_port()
	steam_port = null
	if(two_circuit)
		return FALSE
	for(var/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port/P in range(NSR_PIPING_LINK_RANGE, src))
		if(P.reactor_id != reactor_id)
			continue
		if(steam_port && get_dist(P, src) >= get_dist(steam_port, src))
			continue
		steam_port = P
	if(steam_port)
		steam_port.core = src
	return !!steam_port

/// Газ, в котором живёт пар реактора: газ порта на трубах или собственный газ запечатанного сосуда.
/obj/machinery/submarine_reactor_core/proc/get_steam_air()
	RETURN_TYPE(/datum/gas_mixture)
	if(steam_port && !QDELETED(steam_port) && steam_port.air_contents)
		return steam_port.air_contents
	return vessel_air

/// Ищет секции корпуса рядом и привязывает их к ядру. Возвращает число найденных.
/obj/machinery/submarine_reactor_core/proc/find_sections()
	sections = list()
	for(var/obj/machinery/submarine_reactor_section/S in range(NSR_SECTION_LINK_RANGE, src))
		// Секция уходит к тому ядру, которое к ней ближе: два реактора рядом не путают друг другу корпус.
		if(S.core && S.core != src && !QDELETED(S.core) && get_dist(S, S.core) <= get_dist(S, src))
			continue
		if(S.core && S.core != src && S.core.sections)
			S.core.sections -= S
		S.core = src
		sections += S
	return length(sections)

/// Сколько броневых плит снято из четырёх (три секции и ядро).
/obj/machinery/submarine_reactor_core/proc/count_open_casings()
	. = casing_open ? 1 : 0
	for(var/obj/machinery/submarine_reactor_section/S in sections)
		if(S.casing_open)
			. += 1

/// Сколько всего секций корпуса: привязанные секции и само ядро. На правильной карте это 4.
/obj/machinery/submarine_reactor_core/proc/count_casings()
	return length(sections) + 1

/obj/machinery/submarine_reactor_core/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Ревизия 69: разрушенный реактор перестраивается (submarine_rebuild.dm).
	if(is_dead() && rebuild_tool(tool, user))
		return TRUE
	if(leaking && isWelder(tool))
		return weld_leak(tool, user)
	if(fuel_tool(tool, user, src))
		return TRUE
	if(!isWrench(tool))
		return ..()
	if(nsr_wrench_casing(src, user, casing_open))
		casing_open = !casing_open
		queue_icon_update()
	return TRUE

/// Снята ли броневая плита у этой части реактора (ядра или секции).
/obj/machinery/submarine_reactor_core/proc/part_open(obj/machinery/hull)
	if(istype(hull, /obj/machinery/submarine_reactor_section))
		var/obj/machinery/submarine_reactor_section/S = hull
		return S.casing_open
	return casing_open

/// Работа с топливом через любую часть реактора: ТВЭЛ вставляется, стержень меняется, ломом достаётся ТВЭЛ. hull: часть, по которой кликнули
/// (ядро или секция), у неё должна быть снята плита. Возвращает TRUE, если инструмент обработан.
/obj/machinery/submarine_reactor_core/proc/fuel_tool(obj/item/tool, mob/living/user, obj/machinery/hull)
	if(istype(tool, /obj/item/submarine_fuel_element))
		return load_fuel(tool, user, hull)
	if(istype(tool, /obj/item/submarine_control_rod))
		return swap_rod(tool, user, hull)
	if(isCrowbar(tool))
		nsr_lang_for(user)
		if(part_open(hull))
			return unload_fuel(user, hull)
		to_chat(user, SPAN_NOTICE(nsr_tr("The fuel channels are behind the armour plate. Unbolt the plate of this part with a wrench first.", "Каналы ТВЭЛов за бронеплитой. Сначала отверните плиту этой части реактора гаечным ключом.")))
		return TRUE
	return FALSE

// --- Топливо (ревизия 23) ---

/// Пересчитывает отдачу и реакцию всех ТВЭЛов. Отдача каждого ТВЭЛа падает до нуля на последних NSR_FUEL_TAIL процентах выгорания.
/obj/machinery/submarine_reactor_core/proc/update_fuel_stats()
	var/power_sum = 0
	var/response_sum = 0
	var/count = 0
	for(var/obj/item/submarine_fuel_element/E in fuel_elements)
		power_sum += E.fuel_output()
		response_sum += E.response()
		count++
	fuel_power = power_sum / NSR_FUEL_SLOTS
	fuel_response = count ? response_sum / count : 1

/// Выгорание: каждый ТВЭЛ выгорает пропорционально своему потоку в степени NSR_FUEL_BURN_EXP. Поток ТВЭЛа это положение стержней, умноженное на его мощность и форсаж.
/obj/machinery/submarine_reactor_core/proc/burn_fuel(dt)
	if(react_rods <= 0.001)
		return
	for(var/obj/item/submarine_fuel_element/E in fuel_elements)
		var/p = react_rods * E.power_mult() * boost_mult
		if(p > 0.001)
			E.set_burnup(E.burnup + 100 * (p ** NSR_FUEL_BURN_EXP) / NSR_FUEL_LIFE * dt)

/// Выгорание самого выгоревшего ТВЭЛа, %. Пустой слот считается как полностью выгоревший.
/obj/machinery/submarine_reactor_core/proc/fuel_worst_burnup()
	. = (fuel_count() < NSR_FUEL_SLOTS) ? 100 : 0
	for(var/obj/item/submarine_fuel_element/E in fuel_elements)
		. = max(., E.burnup)

/// Сколько минут проработает самый выгоревший ТВЭЛ при заданных стержнях (доля от 0 до 1, форсаж учитывается). Нуль ТВЭЛов или нулевой поток: null.
/obj/machinery/submarine_reactor_core/proc/fuel_minutes_left(rods_level)
	var/best
	for(var/obj/item/submarine_fuel_element/E in fuel_elements)
		var/p = rods_level * E.power_mult() * boost_mult
		if(p <= 0.001)
			continue
		var/rate = 100 * (p ** NSR_FUEL_BURN_EXP) / NSR_FUEL_LIFE
		var/left = (100 - E.burnup) / rate / 60
		if(isnull(best) || left < best)
			best = left
	return best

/// Почему сейчас нельзя менять ТВЭЛы, пустая строка если можно. Плита ядра проверяется отдельно.
/obj/machinery/submarine_reactor_core/proc/fuel_swap_block_reason()
	if(rods_pos > 0.5 || rods_target > 0)
		return nsr_tr("Insert all the control rods first.", "Сначала опустите все стержни СУЗ.")
	if(core_temperature > NSR_FUEL_SWAP_TEMP)
		return nsr_tr("The core is still too hot ([round(core_temperature)] C, it has to cool below [NSR_FUEL_SWAP_TEMP] C).", "Ядро ещё слишком горячее ([round(core_temperature)] C, нужно остудить ниже [NSR_FUEL_SWAP_TEMP] C).")
	var/fixed_pressure = two_circuit && (!pressurizer || QDELETED(pressurizer))
	var/pressure = two_circuit ? primary_pressure : steam_pressure
	if(!fixed_pressure && pressure > NSR_FUEL_SWAP_PRESSURE)
		if(two_circuit)
			return nsr_tr("The vessel is still under pressure: [round(pressure, 0.1)] bar in the primary circuit, it has to drop below [NSR_FUEL_SWAP_PRESSURE] bar. Switch the pressure automation off, set the heaters to zero and open the relief valve by hand.", \
				"Сосуд ещё под давлением: [round(pressure, 0.1)] бар в первом контуре, нужно ниже [NSR_FUEL_SWAP_PRESSURE] бар. Выключите автоматику давления, поставьте нагреватели в ноль и откройте клапан сброса вручную.")
		return nsr_tr("The vessel is still under pressure: [round(pressure, 0.1)] bar in the steam circuit, it has to drop below [NSR_FUEL_SWAP_PRESSURE] bar. Let the steam bleed off.", \
			"Сосуд ещё под давлением: [round(pressure, 0.1)] бар в паровом контуре, нужно ниже [NSR_FUEL_SWAP_PRESSURE] бар. Дайте пару стравиться.")
	return ""

/// Сколько ТВЭЛов сейчас в ядре.
/obj/machinery/submarine_reactor_core/proc/fuel_count()
	. = 0
	for(var/obj/item/submarine_fuel_element/E in fuel_elements)
		.++

/// Части реактора, в которых стоят каналы ТВЭЛов (ядро и секции), в устойчивом порядке: с севера на юг, с запада на восток.
/obj/machinery/submarine_reactor_core/proc/fuel_parts()
	var/list/parts = list(src)
	for(var/obj/machinery/submarine_reactor_section/S in sections)
		parts += S
	for(var/i in 2 to length(parts))
		var/obj/machinery/key = parts[i]
		var/j = i - 1
		while(j >= 1)
			var/obj/machinery/other = parts[j]
			if(!(key.y > other.y || (key.y == other.y && key.x < other.x)))
				break
			parts[j + 1] = other
			j--
		parts[j + 1] = key
	return parts

/// Часть реактора, которой принадлежит слот. Слоты раздаются частям по кругу: при четырёх частях и четырёх слотах у каждой части свой канал.
/obj/machinery/submarine_reactor_core/proc/fuel_part_of_slot(slot)
	var/list/parts = fuel_parts()
	return parts[((slot - 1) % length(parts)) + 1]

/// Номера слотов, которые принадлежат этой части реактора.
/obj/machinery/submarine_reactor_core/proc/fuel_slots_of(obj/machinery/hull)
	var/list/result = list()
	for(var/i in 1 to NSR_FUEL_SLOTS)
		if(fuel_part_of_slot(i) == hull)
			result += i
	return result

/// Где слот стоит в блоке, словами: «северо-запад», «юго-восток» и так далее (по положению части относительно центра блока).
/obj/machinery/submarine_reactor_core/proc/fuel_slot_label(slot)
	var/list/parts = fuel_parts()
	var/obj/machinery/part = fuel_part_of_slot(slot)
	var/cx = 0
	var/cy = 0
	for(var/obj/machinery/P in parts)
		cx += P.x
		cy += P.y
	cx /= length(parts)
	cy /= length(parts)
	var/key = "[(part.y > cy) ? "n" : ((part.y < cy) ? "s" : "")][(part.x > cx) ? "e" : ((part.x < cx) ? "w" : "")]"
	switch(key)
		if("nw")
			return nsr_tr("north-west", "северо-запад")
		if("ne")
			return nsr_tr("north-east", "северо-восток")
		if("sw")
			return nsr_tr("south-west", "юго-запад")
		if("se")
			return nsr_tr("south-east", "юго-восток")
		if("n")
			return nsr_tr("north", "север")
		if("s")
			return nsr_tr("south", "юг")
		if("w")
			return nsr_tr("west", "запад")
		if("e")
			return nsr_tr("east", "восток")
	return nsr_tr("centre", "центр")

/// Вставить ТВЭЛ в канал той части реактора, по которой кликнули. Каждая часть держит свой канал: чтобы загрузить все четыре, откройте и заполните их по очереди.
/obj/machinery/submarine_reactor_core/proc/load_fuel(obj/item/submarine_fuel_element/E, mob/living/user, obj/machinery/hull)
	nsr_lang_for(user)
	if(!hull)
		hull = src
	if(!part_open(hull))
		to_chat(user, SPAN_WARNING(nsr_tr("The fuel channels are behind the armour plate. Unbolt the plate of this part with a wrench first.", "Каналы ТВЭЛов за бронеплитой. Сначала отверните плиту этой части реактора гаечным ключом.")))
		return TRUE
	var/slot = 0
	for(var/i in fuel_slots_of(hull))
		if(!fuel_elements[i])
			slot = i
			break
	if(!slot)
		to_chat(user, SPAN_WARNING(nsr_tr("The fuel channel of this part is already full. Pry the element out with a crowbar first, or open the next part.", "Канал ТВЭЛа этой части уже занят. Достаньте ТВЭЛ ломом или откройте следующую часть реактора.")))
		return TRUE
	var/reason = fuel_swap_block_reason()
	if(reason)
		to_chat(user, SPAN_WARNING(reason))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts lowering \a [E] into \the [hull]."), SPAN_NOTICE("[user] начинает опускать [E] в [hull]."))
	if(!NSR_DO_AFTER(user, NSR_FUEL_SWAP_TIME, src) || fuel_swap_block_reason() || fuel_elements[slot] || !user.unEquip(E, src))
		return TRUE
	fuel_elements[slot] = E
	update_fuel_stats()
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	user.nsr_visible(SPAN_NOTICE("\The [user] lowers \a [E] into the fuel channel of \the [hull]."), SPAN_NOTICE("[user] опускает [E] в топливный канал [hull]."))
	to_chat(user, SPAN_NOTICE(nsr_tr("Fuel channel [slot] ([fuel_slot_label(slot)]) loaded.", "Канал ТВЭЛа [slot] ([fuel_slot_label(slot)]) заряжен.")))
	return TRUE

/// Вынуть ТВЭЛ ломом из канала той части реактора, по которой кликнули. Если в части несколько каналов, спрашивает, какой: можно достать любой, в том числе свежий.
/obj/machinery/submarine_reactor_core/proc/unload_fuel(mob/living/user, obj/machinery/hull)
	nsr_lang_for(user)
	if(!hull)
		hull = src
	if(!part_open(hull))
		return FALSE
	var/list/mine = list()
	for(var/i in fuel_slots_of(hull))
		if(fuel_elements[i])
			mine += i
	if(!length(mine))
		to_chat(user, SPAN_WARNING(nsr_tr("The fuel channel of this part is empty.", "Канал ТВЭЛа этой части пуст.")))
		return TRUE
	var/reason = fuel_swap_block_reason()
	if(reason)
		to_chat(user, SPAN_WARNING(reason))
		return TRUE
	var/slot = mine[1]
	if(length(mine) > 1)
		var/list/options = list()
		for(var/i in mine)
			var/obj/item/submarine_fuel_element/E = fuel_elements[i]
			options[nsr_tr("[i]. [E.fuel_name()], burnup [round(E.burnup)] %", "[i]. [nsr_ru(E.fuel_name())], выгорание [round(E.burnup)] %")] = i
		var/choice = input(user, nsr_tr("Which fuel element to pry out?", "Какой ТВЭЛ достать?"), nsr_tr("Fuel channels", "Каналы ТВЭЛов")) as null|anything in options
		if(!choice || QDELETED(user) || user.incapacitated() || !user.Adjacent(hull))
			return TRUE
		slot = options[choice]
	var/obj/item/submarine_fuel_element/pick = fuel_elements[slot]
	if(!pick)
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts prying \a [pick] out of \the [hull]."), SPAN_NOTICE("[user] начинает вытаскивать ломом [pick] из [hull]."))
	if(!NSR_DO_AFTER(user, NSR_FUEL_SWAP_TIME, src) || fuel_swap_block_reason() || fuel_elements[slot] != pick)
		return TRUE
	fuel_elements[slot] = null
	pick.forceMove(get_turf(user))
	user.put_in_hands(pick)
	update_fuel_stats()
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	user.nsr_visible(SPAN_NOTICE("\The [user] pries \a [pick] out of \the [hull]."), SPAN_NOTICE("[user] вытаскивает ломом [pick] из [hull]."))
	return TRUE

/obj/machinery/submarine_reactor_core/proc/is_dead()
	return ruptured || melted

// --- Управление (вызывается консолью) ---

/// Двигает цель одного стержня (номер от 1 до NSR_ROD_COUNT) или всех сразу (номер 0).
/obj/machinery/submarine_reactor_core/proc/adjust_rod(index, amount)
	if(is_dead() || scrammed)
		return FALSE
	if(!isnum(index) || index < 0 || index > NSR_ROD_COUNT)
		return FALSE
	for(var/i in 1 to NSR_ROD_COUNT)
		if(index == 0 || index == i)
			var/new_target = round(clamp(rod_target[i] + amount, 0, 100), 0.01)
			// Заклинивший стержень вверх не идёт: цель не выше его положения.
			if(amount > 0 && rod_seized(i))
				new_target = min(new_target, max(rod_pos[i], rod_target[i]))
			rod_target[i] = new_target
	update_rod_averages()
	return TRUE

/// Двигает цель всех стержней сразу.
/obj/machinery/submarine_reactor_core/proc/adjust_rods(amount)
	return adjust_rod(0, amount)

/// Задать цель стержня (0 для всех) точным числом, в том числе дробным (ревизия 70: автоматика умела дробные цели, оператор нет).
/obj/machinery/submarine_reactor_core/proc/set_rods(index, value)
	if(is_dead() || scrammed || !isnum(value) || !isnum(index) || index < 0 || index > NSR_ROD_COUNT)
		return FALSE
	value = clamp(round(value, 0.01), 0, 100)
	for(var/i in 1 to NSR_ROD_COUNT)
		if(index == 0 || index == i)
			adjust_rod(i, value - rod_target[i])
	return TRUE

/// Пересчитывает средние значения по стержням.
/obj/machinery/submarine_reactor_core/proc/update_rod_averages()
	var/pos_sum = 0
	var/target_sum = 0
	for(var/i in 1 to NSR_ROD_COUNT)
		pos_sum += rod_pos[i]
		target_sum += rod_target[i]
	rods_pos = pos_sum / NSR_ROD_COUNT
	rods_target = target_sum / NSR_ROD_COUNT

/// Мгновенно обнуляет все стержни. Только для катастроф, в обычной работе стержни идут с конечной скоростью.
/obj/machinery/submarine_reactor_core/proc/zero_rods()
	for(var/i in 1 to NSR_ROD_COUNT)
		rod_pos[i] = 0
		rod_target[i] = 0
	rods_pos = 0
	rods_target = 0

/obj/machinery/submarine_reactor_core/proc/adjust_feedwater(amount)
	if(is_dead())
		return FALSE
	feedwater_valve = clamp(feedwater_valve + amount, 0, 100)
	return TRUE

/obj/machinery/submarine_reactor_core/proc/adjust_steam_valve(amount)
	if(is_dead())
		return FALSE
	steam_valve = clamp(steam_valve + amount, 0, 100)
	return TRUE

/// Работает ли автоматика (подпитка, стержни, защита). Пока всегда да. Позже зависит от серверной на 1 палубе: если её убили или взломали,
/// автоматика не работает и всё ведётся руками (см. GDD). Все автоматики и защита спрашивают только эту процедуру.
/obj/machinery/submarine_reactor_core/proc/automation_available()
	return TRUE

/// reason: "MANUAL" для оператора или причина защиты (тогда загорается плитка AUTO SCRAM).
/obj/machinery/submarine_reactor_core/proc/scram(reason = "MANUAL")
	if(is_dead())
		return FALSE
	if(!scrammed)
		scram_reason = reason
		// Сброс бьёт по приводам: износ растёт от высоты, с которой падает стержень.
		for(var/i in 1 to NSR_ROD_COUNT)
			wear_rod(i, NSR_ROD_WEAR_SCRAM * rod_pos[i])
	scrammed = TRUE
	boost = FALSE
	auto_rods_i = 0
	for(var/i in 1 to NSR_ROD_COUNT)
		rod_target[i] = 0
	update_rod_averages()
	playsound(src, NS_SND_SCRAM, 60, FALSE)
	scram_siren()
	nsr_audible(SPAN_WARNING("\The [src] drops its control rods with a heavy clunk."), SPAN_WARNING("[src] со стуком роняет стержни СУЗ."))
	queue_icon_update()
	return TRUE

/// Сирена SCRAM звучит из БЩУ, а не от самого реактора (ревизия 86, замечание автора 19.12): её «излучает» сервисная панель стола реактора с той же меткой.
/// Сирена на жёстком проводе, как и кнопка SCRAM: от питания стола не зависит. Нет стола, нет и сирены, а стержни всё равно грохочут у реактора.
/obj/machinery/submarine_reactor_core/proc/scram_siren()
	for(var/obj/structure/reactor_part/panel/siren_panel in GLOB.reactor_desk_panels)
		if(QDELETED(siren_panel) || siren_panel.reactor_id != reactor_id || siren_panel.kind != "reactor")
			continue
		playsound(siren_panel, NS_SND_SCRAM_ALARM, 60, FALSE)
		return

/// Что мешает сбросить SCRAM (пустая строка, если ничего). Включённая защита не даёт сброса, пока условие срабатывания остаётся.
/obj/machinery/submarine_reactor_core/proc/reset_block_reason()
	if(core_temperature > NSR_SCRAM_RESET_TEMP)
		return nsr_tr("the core must cool below [NSR_SCRAM_RESET_TEMP] C first", "сначала ядро должно остыть ниже [NSR_SCRAM_RESET_TEMP] C")
	if(rps_enabled && !rps_relay_cut && automation_available())
		var/why = rps_condition()
		if(why)
			return nsr_tr("the protection condition persists ([lowertext(why)])", "условие защиты ещё держится ([nsr_ru(why)])")
	return ""

/// Сбрасывает SCRAM, если активная зона достаточно остыла и защита не держит. Возвращает TRUE при успехе.
/obj/machinery/submarine_reactor_core/proc/reset_scram()
	if(is_dead() || !scrammed)
		return FALSE
	if(reset_block_reason())
		return FALSE
	scrammed = FALSE
	scram_reason = ""
	rps_tripped = FALSE
	auto_rods_i = 0
	return TRUE

// --- Автоматика стержней и аварийная защита (ревизия 19) ---

/// Почему автоматика стержней не может вести стержни сейчас (пустая строка, если может). Работает только в режиме двух контуров:
/// там температура ядра обратно связана с мощностью через парогенераторы, в режиме одного контура ядро это котёл.
/obj/machinery/submarine_reactor_core/proc/auto_rods_block_reason()
	if(is_dead())
		return "NO CONTROL"
	if(scrammed)
		return "SCRAM"
	if(!automation_available())
		return "NO AUTOMATION"
	if(!two_circuit)
		return "TWO-CIRCUIT ONLY"
	if(primary_inventory < NSR_INV_COVER)
		return "LOW COOLANT"
	return ""

/// ПИ-регулятор температуры ядра: ошибка = уставка - температура, все четыре стержня получают одну цель (0-100%). Стержни идут к ней с обычной
/// конечной скоростью. Если вести нечем (SCRAM, мало воды, нет автоматики), цели не трогает и ждёт. Зовётся из simulate перед движением стержней.
/obj/machinery/submarine_reactor_core/proc/run_auto_rods(dt)
	auto_rods_text = auto_rods_block_reason()
	if(auto_rods_text)
		auto_rods_i = 0
		if(auto_rods_text == "LOW COOLANT")
			// Воды мало: стержни опускаются, пока оператор не разберётся.
			for(var/i in 1 to NSR_ROD_COUNT)
				rod_target[i] = 0
			update_rod_averages()
		return
	var/error = auto_rods_set - core_temperature
	auto_rods_i = clamp(auto_rods_i + NSR_AUTO_RODS_KI * error * dt, 0, 100)
	var/target = clamp(auto_rods_i + NSR_AUTO_RODS_KP * error, 0, 100)
	for(var/i in 1 to NSR_ROD_COUNT)
		rod_target[i] = target
	update_rod_averages()

/// Включает и выключает автоматику стержней. При включении регулятор подхватывает текущую цель без рывка, при выключении цели остаются как есть.
/obj/machinery/submarine_reactor_core/proc/toggle_auto_rods(mob/user)
	auto_rods = !auto_rods
	auto_rods_i = rods_target
	auto_rods_text = ""
	if(user)
		to_chat(user, SPAN_NOTICE(nsr_tr("Rod automation [auto_rods ? "on" : "off"].", "Автоматика стержней [auto_rods ? "включена" : "выключена"].")))

/// Почему форсаж сейчас нельзя включить (пустая строка, если можно): нужны два контура и снятый SCRAM.
/obj/machinery/submarine_reactor_core/proc/boost_block_reason()
	if(is_dead())
		return "NO CONTROL"
	if(scrammed)
		return "SCRAM"
	if(!two_circuit)
		return "TWO-CIRCUIT ONLY"
	return ""

/// Отказ действия оператора (ревизия 52): предупреждение в чат и короткий сигнал отказа там, где стоит игрок (стол или окно пульта). Игрока может не быть (вызов из кода).
/obj/machinery/submarine_reactor_core/proc/refuse(mob/user, message)
	if(!user)
		return
	to_chat(user, SPAN_WARNING(message))
	playsound(get_turf(user), NS_SND_DENIED, 35, FALSE)

/// Общие действия оператора (ревизия 50). Их зовут и окно пульта (OnTopic консоли), и кнопки со столов БЩУ, поэтому ответы одинаковы.
/// Язык игрока (nsr_lang_for) уже выбран вызывающим. Возвращают TRUE, если значение действительно изменилось или переключилось.
/obj/machinery/submarine_reactor_core/proc/act_primary_pump(mob/user, amount)
	if(!primary_pump)
		refuse(user, nsr_tr("No main coolant pump is connected.", "Главный циркуляционный насос не подключён."))
	else if(primary_pump.seized)
		refuse(user, nsr_tr("The main coolant pump rotor is jammed. The bearings have to be replaced on site.", "Ротор главного насоса заклинило. Подшипники нужно заменить на месте."))
	else if(amount in list(-10, -1, 1, 10))
		primary_pump.speed = clamp(primary_pump.speed + amount, 0, 100)
		return TRUE
	return FALSE

/obj/machinery/submarine_reactor_core/proc/act_feed_pump(mob/user, amount)
	if(!feed_pump)
		refuse(user, nsr_tr("No feedwater pump is connected.", "Питательный насос не подключён."))
	else if(feed_pump.auto)
		refuse(user, nsr_tr("The pump is in automatic mode. Switch the automation off to set its speed by hand.", "Насос в автоматическом режиме. Выключите автоматику, чтобы задать скорость вручную."))
	else if(amount in list(-10, -1, 1, 10))
		feed_pump.speed = clamp(feed_pump.speed + amount, 0, 100)
		return TRUE
	return FALSE

/obj/machinery/submarine_reactor_core/proc/act_feed_auto(mob/user)
	if(!feed_pump)
		refuse(user, nsr_tr("No feedwater pump is connected.", "Питательный насос не подключён."))
		return FALSE
	feed_pump.toggle_auto(user)
	return TRUE

/// what: "heater" (нагреватели компенсатора) или "spray" (впрыск).
/obj/machinery/submarine_reactor_core/proc/act_pzr_manual(mob/user, what, amount)
	if(!pressurizer)
		refuse(user, nsr_tr("No pressurizer is connected.", "Компенсатор давления не подключён."))
	else if(pressurizer.auto)
		refuse(user, nsr_tr("The pressure automation is on. Switch it off to set the heaters and the spray by hand.", "Включена автоматика давления. Выключите её, чтобы задать нагреватели и впрыск вручную."))
	else if(amount in list(-10, -1, 1, 10))
		if(what == "heater")
			pressurizer.heater = clamp(pressurizer.heater + amount, 0, 100)
		else
			pressurizer.spray = clamp(pressurizer.spray + amount, 0, 100)
		return TRUE
	return FALSE

/obj/machinery/submarine_reactor_core/proc/act_pzr_auto(mob/user)
	if(!pressurizer)
		refuse(user, nsr_tr("No pressurizer is connected.", "Компенсатор давления не подключён."))
		return FALSE
	pressurizer.toggle_auto(user)
	return TRUE

/obj/machinery/submarine_reactor_core/proc/act_pzr_relief(mob/user)
	if(!pressurizer)
		refuse(user, nsr_tr("No pressurizer is connected.", "Компенсатор давления не подключён."))
	else if(pressurizer.block_closed)
		refuse(user, nsr_tr("The relief valve is isolated by its block valve.", "Предохранительный клапан отсечён своим отсечным клапаном."))
	else
		pressurizer.relief_manual = !pressurizer.relief_manual
		return TRUE
	return FALSE

/obj/machinery/submarine_reactor_core/proc/act_pzr_block(mob/user)
	if(!pressurizer)
		refuse(user, nsr_tr("No pressurizer is connected.", "Компенсатор давления не подключён."))
		return FALSE
	pressurizer.block_closed = !pressurizer.block_closed
	if(pressurizer.block_closed)
		pressurizer.relief_manual = FALSE
	return TRUE

/obj/machinery/submarine_reactor_core/proc/act_makeup_move(mob/user, amount)
	if(!makeup_pump)
		refuse(user, nsr_tr("No makeup pump is connected.", "Насос подпитки не подключён."))
	else if(makeup_pump.auto)
		refuse(user, nsr_tr("The makeup automation is on. Switch it off to set the pump by hand.", "Включена автоматика подпитки. Выключите её, чтобы задать насос вручную."))
	else if(amount in list(-10, -1, 1, 10))
		makeup_pump.setting = clamp(makeup_pump.setting + amount, -100, 100)
		return TRUE
	return FALSE

/obj/machinery/submarine_reactor_core/proc/act_makeup_stop(mob/user)
	if(makeup_pump && makeup_pump.auto)
		refuse(user, nsr_tr("The makeup automation is on. Switch it off to set the pump by hand.", "Включена автоматика подпитки. Выключите её, чтобы задать насос вручную."))
	else if(makeup_pump)
		makeup_pump.setting = 0
		return TRUE
	return FALSE

/obj/machinery/submarine_reactor_core/proc/act_makeup_auto(mob/user)
	if(!makeup_pump)
		refuse(user, nsr_tr("No makeup pump is connected.", "Насос подпитки не подключён."))
		return FALSE
	makeup_pump.toggle_auto(user)
	return TRUE

/// Шаг уставки автоматики стержней: температура ядра, которую она держит, C (ревизия 82: общее для окна пульта и стола). Возвращает новую уставку или null.
/obj/machinery/submarine_reactor_core/proc/act_rods_auto_set(mob/user, amount)
	if(!(amount in list(-10, -5, -1, 1, 5, 10)))
		return null
	auto_rods_set = clamp(auto_rods_set + amount, NSR_AUTO_RODS_SET_MIN, NSR_AUTO_RODS_SET_MAX)
	return auto_rods_set

/// Шаг уставки автоматики давления компенсатора, бар. Возвращает новую уставку или null.
/obj/machinery/submarine_reactor_core/proc/act_pzr_set(mob/user, amount)
	if(!pressurizer)
		refuse(user, nsr_tr("No pressurizer is connected.", "Компенсатор давления не подключён."))
		return null
	if(!(amount in list(-5, -1, 1, 5)))
		return null
	pressurizer.setpoint = clamp(pressurizer.setpoint + amount, NSR_PZR_SET_MIN, NSR_PZR_SET_MAX)
	return pressurizer.setpoint

/// Шаг уставки автоматики подпитки: уровень воды в компенсаторе, %. Возвращает новую уставку или null.
/obj/machinery/submarine_reactor_core/proc/act_makeup_set(mob/user, amount)
	if(!makeup_pump)
		refuse(user, nsr_tr("No makeup pump is connected.", "Насос подпитки не подключён."))
		return null
	if(!(amount in list(-5, -1, 1, 5)))
		return null
	makeup_pump.auto_set = clamp(makeup_pump.auto_set + amount, NSR_AUTO_MAKEUP_SET_MIN, NSR_AUTO_MAKEUP_SET_MAX)
	return makeup_pump.auto_set

/// Шаг уставки автоматики питательного насоса: уровень воды, %. Возвращает новую уставку или null.
/obj/machinery/submarine_reactor_core/proc/act_feed_set(mob/user, amount)
	if(!feed_pump)
		refuse(user, nsr_tr("No feedwater pump is connected.", "Питательный насос не подключён."))
		return null
	if(!(amount in list(-5, -1, 1, 5)))
		return null
	feed_pump.auto_set = clamp(feed_pump.auto_set + amount, 10, 95)
	return feed_pump.auto_set

/// n считается по порядку в steam_gens. Возвращает парогенератор с этим номером или null.
/obj/machinery/submarine_reactor_core/proc/steam_gen_by_number(n)
	var/count = 0
	for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
		count++
		if(count == n)
			return G

/obj/machinery/submarine_reactor_core/proc/act_sg_valve(mob/user, n)
	var/obj/machinery/submarine_steam_generator/target_sg = steam_gen_by_number(n)
	if(!target_sg)
		return FALSE
	if(target_sg.ruptured)
		refuse(user, nsr_tr("The steam generator is ruptured.", "Парогенератор разорван."))
		return FALSE
	target_sg.set_steam_valve(!target_sg.steam_valve_closed)
	return TRUE

/// Включает и выключает форсаж. Включать можно только при исправном реакторе в режиме двух контуров, выключить можно всегда.
/obj/machinery/submarine_reactor_core/proc/toggle_boost(mob/user)
	if(!boost)
		var/why = boost_block_reason()
		if(why)
			if(user)
				refuse(user, nsr_tr("The neutron accelerator cannot be switched on: [lowertext(why)].", "Нейтронный ускоритель нельзя включить: [nsr_ru(why)]."))
			return
	boost = !boost
	if(user)
		to_chat(user, SPAN_NOTICE(nsr_tr("Neutron accelerator [boost ? "on: it fires neutron beams into the core, more heat from the same rods, a smaller margin" : "off"].", "Нейтронный ускоритель [boost ? "включён: стреляет пучками нейтронов в зону, больше тепла от тех же стержней, меньше запас" : "выключен"].")))

/// Реактор работает или горячий: низкие пороги защиты действуют только тогда (иначе холодный реактор «нарушал» бы их всегда).
/obj/machinery/submarine_reactor_core/proc/rps_active()
	return (rods_pos > 0 || rods_target > 0 || core_temperature > NSR_BOIL_TEMP)

/// Какое условие защиты выполнено сейчас (текст) или пустая строка. Порядок задаёт, какая причина будет названа, если выполнено несколько.
/obj/machinery/submarine_reactor_core/proc/rps_condition()
	var/active = rps_active()
	if(core_temperature >= NSR_RPS_TEMP)
		return "HIGH CORE TEMP"
	if(steam_pressure >= NSR_RPS_STEAM_PRESS)
		return "HIGH STEAM PRESSURE"
	if(two_circuit && pressurizer)
		if(primary_pressure >= NSR_RPS_PRESS_HIGH)
			return "HIGH PRIMARY PRESSURE"
		if(pzr_level() >= NSR_RPS_LEVEL_HIGH)
			return "HIGH PZR LEVEL"
		if(active)
			if(primary_pressure <= NSR_RPS_PRESS_LOW)
				return "LOW PRIMARY PRESSURE"
			if(pzr_level() <= NSR_RPS_LEVEL_LOW)
				return "LOW PZR LEVEL"
	if(active)
		if(feed_level() < NSR_RPS_WATER)
			return "LOW WATER"
		if(two_circuit)
			if(primary_pump && !QDELETED(primary_pump) && primary_pump.seized)
				return "MAIN PUMP SEIZED"
			if(cooling_eff < NSR_RPS_COOLING)
				return "COOLING LOST"
	return ""

/// Защита: если включена и условие выполнено, роняет стержни, зажигает плитку, подаёт сигнал. Зовётся из Process.
/obj/machinery/submarine_reactor_core/proc/check_rps()
	if(!rps_enabled || rps_relay_cut || scrammed || is_dead() || !automation_available())
		return
	var/reason = rps_condition()
	if(!reason)
		return
	rps_tripped = TRUE
	scram(reason)
	sound_alarm(NS_SND_TRIP, 70)

// --- Физика ---

/obj/machinery/submarine_reactor_core/Process(wait)
	if(melted)
		update_alarm_loops(FALSE)
		dead_step(wait)
		// Ревизия 69: когда остов вырезан сваркой, расплав убран и ядро больше не фонит.
		if(!rebuild_cleared)
			SSradiation.radiate(src, NSR_RADS_MELTDOWN)
		return
	if(ruptured)
		update_alarm_loops(FALSE)
		dead_step(wait)
		return

	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)

	simulate(dt)

	if(two_circuit)
		// В режиме двух контуров давление пара рвёт парогенератор, а давление первичного контура (если есть компенсатор) рвёт сосуд реактора.
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens.Copy())
			if(!QDELETED(G) && !G.ruptured && G.steam_pressure >= NSR_PRESSURE_BURST)
				G.rupture()
		// Давление разрыва падает, когда сосуд горячий: горячий металл слабее (ревизия 16). Трубы слабее сосуда и рвутся первыми, если давление растёт медленно (ревизия 18).
		if(pressurizer)
			stress_pipes(dt)
		if(pressurizer && primary_pressure >= vessel_burst_pressure())
			if(vessel_failure())
				return
	else if(steam_pressure >= NSR_PRESSURE_BURST)
		rupture()
		return
	// Аварийная защита смотрит на состояние после этого шага и роняет стержни, пока повреждения ещё нет (ревизия 19).
	check_rps()
	// Расплав это не порог температуры, а накопленное повреждение топлива (ревизия 16).
	update_damage(dt)
	if(core_damage >= 100)
		meltdown()
		return

	update_alarm()
	// Вода первого контура фонит, только если реактор на ней работал (ревизия 113, замечание автора 01.01).
	var/activity_target = clamp(flux * NSR_ACTIVITY_GAIN, 0, 1)
	if(activity_target > activity)
		activity = min(activity_target, activity + NSR_ACTIVITY_RISE * dt)
	else
		activity = max(activity_target, activity - NSR_ACTIVITY_DECAY * dt)
	emit_radiation()

/// Ревизия 76: разрушенное или расплавленное ядро больше не считается моделью, но не замирает: пробитый контур сбрасывает давление, вода вытекает, остов остывает.
/// Раньше давление и температура оставались на значениях взрыва, разорванные трубы текли вечно, их было нельзя заварить (слишком горячо и под давлением), и перестроить реактор не получалось.
/obj/machinery/submarine_reactor_core/proc/dead_step(wait)
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	primary_pressure = max(1, primary_pressure - (primary_pressure - 1) * NSR_DEAD_VENT_RATE * dt)
	if(primary_pressure < 1.2)
		primary_pressure = 1
	primary_inventory = max(0, primary_inventory - NSR_DEAD_DRAIN * dt)
	core_temperature = max(NSR_AMBIENT_TEMP, core_temperature - (core_temperature - NSR_AMBIENT_TEMP) * NSR_DEAD_COOL_RATE * dt)
	if(core_temperature < NSR_AMBIENT_TEMP + 1)
		core_temperature = NSR_AMBIENT_TEMP

/// Двигает каждый стержень к его цели с конечной скоростью. При SCRAM скорость выше, но не бесконечная. Износ тормозит привод, а на пределе стержень
/// заклинивает: вверх не идёт совсем, вниз идёт медленно. Ход тоже изнашивает привод.
/obj/machinery/submarine_reactor_core/proc/move_rods(dt)
	var/was_up = rods_pos > 0
	var/base_step = (scrammed ? NSR_ROD_SPEED_SCRAM : NSR_ROD_SPEED) * dt
	for(var/i in 1 to NSR_ROD_COUNT)
		var/pos = rod_pos[i]
		var/target = rod_target[i]
		var/step = base_step * rod_speed_mult(i)
		var/new_pos = pos
		if(pos < target)
			if(!rod_seized(i))
				new_pos = min(pos + step, target)
		else if(pos > target)
			new_pos = max(pos - step, target)
		if(new_pos != pos)
			rod_pos[i] = new_pos
			wear_rod(i, abs(new_pos - pos) * NSR_ROD_WEAR_MOVE)
	update_rod_averages()
	// Значок зависит только от того, стоят ли стержни в нуле, поэтому обновляем его не каждый тик.
	if(was_up != (rods_pos > 0))
		queue_icon_update()

/// Заклинил ли стержень (износ на пределе).
/obj/machinery/submarine_reactor_core/proc/rod_seized(index)
	return rod_wear[index] >= NSR_ROD_JAM_WEAR

/// Во сколько раз изношенный привод медленнее нового: с NSR_ROD_WEAR_SLOW % линейно до NSR_ROD_SLOW_MIN на пределе износа.
/obj/machinery/submarine_reactor_core/proc/rod_speed_mult(index)
	var/slow = clamp((rod_wear[index] - NSR_ROD_WEAR_SLOW) / (100 - NSR_ROD_WEAR_SLOW), 0, 1)
	return (1 - (1 - NSR_ROD_SLOW_MIN) * slow) * rod_material_value(index, "speed")

/// Число из таблицы материала стержня в этом приводе (ключ "wear" или "speed", ревизия 63); неизвестный материал считается борной сталью.
/obj/machinery/submarine_reactor_core/proc/rod_material_value(index, key)
	var/list/type_info = nsr_rod_types[rod_mat[index]]
	if(!type_info)
		type_info = nsr_rod_types["boron"]
	return type_info[key]

/// Название материала стержня в этом приводе на языке игрока.
/obj/machinery/submarine_reactor_core/proc/rod_material_name(index)
	var/list/type_info = nsr_rod_types[rod_mat[index]]
	if(!type_info)
		type_info = nsr_rod_types["boron"]
	return nsr_ru(type_info["name"])

/// Цвет износа для пульта: good, average, bad.
/obj/machinery/submarine_reactor_core/proc/rod_wear_class(index)
	if(rod_wear[index] >= NSR_ROD_JAM_WEAR)
		return "bad"
	return (rod_wear[index] >= NSR_ROD_WEAR_WARN) ? "average" : "good"

/// Добавляет износ стержню. На пределе привод заклинивает, об этом слышно в зале.
/obj/machinery/submarine_reactor_core/proc/wear_rod(index, amount)
	if(amount <= 0)
		return
	amount *= rod_material_value(index, "wear")
	var/old_wear = rod_wear[index]
	var/new_wear = min(100, old_wear + amount)
	rod_wear[index] = new_wear
	if(old_wear < NSR_ROD_JAM_WEAR && new_wear >= NSR_ROD_JAM_WEAR)
		nsr_audible(SPAN_DANGER("A control rod drive of \the [src] grinds and seizes."), SPAN_DANGER("Привод стержня СУЗ в [src] скрежещет и заклинивает."))

/// Износ от потока: стержень, глубже сидящий в зоне, поглощает больше нейтронов и изнашивается быстрее.
/obj/machinery/submarine_reactor_core/proc/wear_rods_by_flux(dt)
	if(flux <= 0.001)
		return
	for(var/i in 1 to NSR_ROD_COUNT)
		var/absorb = 0.4 + 0.6 * (1 - rod_pos[i] / 100)
		wear_rod(i, NSR_ROD_WEAR_FLUX * flux * absorb * dt)

/// Заменить стержень СУЗ (ревизия 26): условия как для смены ТВЭЛов (плита снята, реактор холодный и остановлен). Спрашивает, какой стержень,
/// старый с его износом оказывается в руках.
/obj/machinery/submarine_reactor_core/proc/swap_rod(obj/item/submarine_control_rod/new_rod, mob/living/user, obj/machinery/hull)
	nsr_lang_for(user)
	if(!hull)
		hull = src
	if(!part_open(hull))
		to_chat(user, SPAN_WARNING(nsr_tr("The rod drives are behind the armour plate. Unbolt the plate of this part with a wrench first.", "Приводы стержней за бронеплитой. Сначала отверните плиту этой части реактора гаечным ключом.")))
		return TRUE
	var/reason = fuel_swap_block_reason()
	if(reason)
		to_chat(user, SPAN_WARNING(reason))
		return TRUE
	var/list/options = list()
	for(var/i in 1 to NSR_ROD_COUNT)
		options[nsr_tr("Rod [i] ([rod_material_name(i)]), wear [round(rod_wear[i])] %[rod_seized(i) ? ", seized" : ""]", "Стержень [i] ([rod_material_name(i)]), износ [round(rod_wear[i])] %[rod_seized(i) ? ", заклинил" : ""]")] = i
	var/choice = input(user, nsr_tr("Which rod to replace?", "Какой стержень заменить?"), nsr_tr("Control rods", "Стержни СУЗ")) as null|anything in options
	if(!choice || QDELETED(user) || QDELETED(new_rod) || user.incapacitated() || !user.Adjacent(hull))
		return TRUE
	var/index = options[choice]
	user.nsr_visible(SPAN_NOTICE("\The [user] starts swapping a control rod drive of \the [src]."), SPAN_NOTICE("[user] начинает менять стержень СУЗ в [src]."))
	if(!NSR_DO_AFTER(user, NSR_FUEL_SWAP_TIME, src) || fuel_swap_block_reason() || QDELETED(new_rod) || !user.unEquip(new_rod, src))
		return TRUE
	var/list/old_info = nsr_rod_types[rod_mat[index]]
	var/old_type = old_info ? old_info["path"] : /obj/item/submarine_control_rod
	var/obj/item/submarine_control_rod/old_rod = new old_type(get_turf(user))
	old_rod.set_wear(rod_wear[index])
	rod_wear[index] = new_rod.wear
	rod_mat[index] = new_rod.rod_material
	qdel(new_rod)
	user.put_in_hands(old_rod)
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	user.nsr_visible(SPAN_NOTICE("\The [user] swaps a control rod of \the [src]."), SPAN_NOTICE("[user] меняет стержень СУЗ в [src]."))
	queue_icon_update()
	return TRUE

/// Один шаг физики. dt - длительность шага в секундах.
/obj/machinery/submarine_reactor_core/proc/simulate(dt)
	if(auto_rods)
		run_auto_rods(dt)
	move_rods(dt)
	var/datum/gas_mixture/steam_air = get_steam_air()
	var/pressure_bar = steam_air.return_pressure() / NSR_KPA_PER_BAR

	// Ксенон отнимает часть хода стержней: равновесие на полной мощности запас стержней покрывает, а избыток (яма после остановки или сброса
	// мощности) съедает ход, и те же стержни дают меньше мощности.
	xenon_penalty = max(0, xenon - 1) * NSR_XENON_WORTH
	// Топливо: отдача и реакция ТВЭЛов. Поток догоняет стержни с отставанием (медленное топливо отстаёт сильнее), а мощность умножается на отдачу ТВЭЛов.
	update_fuel_stats()
	var/rods_eff = max(0, rods_pos - xenon_penalty) / 100
	react_rods += (rods_eff - react_rods) * min(1, dt * fuel_response / NSR_FLUX_TAU)
	var/rods_frac = react_rods * fuel_power
	var/coolant_frac = coolant_level / 100

	// Форсаж: множитель мощности идёт к цели плавно (30 секунд), чтобы не было скачка. Без двух контуров форсажа нет.
	if(boost && !two_circuit)
		boost = FALSE
	var/boost_goal = boost ? NSR_BOOST_MULT : 1
	boost_mult += clamp(boost_goal - boost_mult, -NSR_BOOST_RATE * dt, NSR_BOOST_RATE * dt)

	// Йод копится от потока и распадается в ксенон, ксенон распадается сам и выгорает в потоке. После остановки поток падает до нуля, йод ещё
	// какое-то время дорабатывает в ксенон, и ксенон растёт до пика, потом спадает (яма). На мощности выгорание держит его на равновесии.
	flux = rods_frac * boost_mult
	wear_rods_by_flux(dt)
	iodine += NSR_XENON_LAMBDA_I * (flux - iodine) * dt
	xenon = max(0, xenon + ((NSR_XENON_LAMBDA_X + NSR_XENON_BURNOUT) * iodine - (NSR_XENON_LAMBDA_X + NSR_XENON_BURNOUT * flux) * xenon) * dt)
	if(flux <= 0 && iodine < 0.0005 && xenon < 0.0005)
		iodine = 0
		xenon = 0
	burn_fuel(dt)

	// Остаточное тепло: стремится к доле от мощности стержней, копится быстро, спадает медленно. SCRAM останавливает деление,
	// но не его осколки: после остановки зона ещё долго греется и кипит воду, поэтому охлаждение нужно и после SCRAM.
	var/decay_target = NSR_DECAY_FRACTION * rods_frac * boost_mult
	var/decay_tau = (decay_heat < decay_target) ? NSR_DECAY_BUILD_TAU : NSR_DECAY_TAU
	decay_heat += (decay_target - decay_heat) * min(1, dt / decay_tau)
	if(decay_heat < 0.0005 && decay_target <= 0)
		decay_heat = 0
	// Сразу после подъёма стержней идёт (1 - доля) мощности, остальное набегает с NSR_DECAY_BUILD_TAU. На устойчивом режиме сумма равна rods_frac,
	// поэтому пар при 100% стержней не превышает ёмкость конденсатора, как до ревизии 13.
	var/heat_in = ((1 - NSR_DECAY_FRACTION) * rods_frac * boost_mult + decay_heat) * NSR_MAX_HEAT_RATE
	var/heat_cap = NSR_CORE_HEAT_CAP + coolant_frac * NSR_COOLANT_HEAT_CAP
	var/heat_loss = max(0, core_temperature - NSR_AMBIENT_TEMP) * NSR_PASSIVE_LOSS

	if(two_circuit)
		// Два контура: ядро не кипит. Оно греет первичную воду, а тепло забирают парогенераторы (расход от главного насоса или естественный).
		// Давление ниже давления насыщения: вода кипит в ядре, паровая плёнка мешает теплоотдаче (расход падает).
		cooling_eff = primary_cooling_eff()
		var/flow = primary_flow() * cooling_eff
		var/heat_out = 0
		var/pressure_max = 0
		steam_flow = 0
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			heat_out += G.transfer_heat(core_temperature, flow, dt)
			steam_flow += G.steam_flow
			pressure_max = max(pressure_max, G.steam_pressure)
		// Первичный контур всегда считается полным: его запас воды и давление ведёт компенсатор (update_primary).
		coolant_level = 100
		var/prev_temp = core_temperature
		core_temperature += (heat_in - heat_loss - heat_out) * dt / (NSR_CORE_HEAT_CAP + NSR_PRIMARY_HEAT_CAP)
		core_temperature = max(core_temperature, NSR_AMBIENT_TEMP)
		update_primary(dt, core_temperature - prev_temp)
		// Течи трубок парогенераторов уносят воду первичного контура во вторичный (ревизия 17).
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			primary_inventory = max(0, primary_inventory - G.update_tubes(primary_pressure, core_temperature, dt))
		update_loop_contamination(dt)
		// Питательная заглушка и клапан пара в этом режиме не работают: воду подаёт насос, пар идёт в трубы парогенераторов.
		steam_pressure = pressure_max
		return

	// Кипение: чем выше давление пара, тем выше точка кипения. Давление настоящее: из сосуда или из труб.
	var/boil_point = NSR_BOIL_TEMP + pressure_bar * NSR_BOIL_TEMP_PER_BAR
	var/boil_heat = 0
	steam_flow = 0
	if(core_temperature > boil_point && coolant_level > 0)
		boil_heat = (core_temperature - boil_point) * NSR_BOIL_CONDUCT
		// Не больше, чем способна отдать оставшаяся вода за этот шаг.
		var/boil_moles = min(boil_heat * NSR_MOLES_PER_HEAT * dt, coolant_level * NSR_MOLES_PER_PERCENT)
		boil_heat = boil_moles / (NSR_MOLES_PER_HEAT * dt)
		coolant_level = max(0, coolant_level - boil_moles / NSR_MOLES_PER_PERCENT)
		// Пар уходит в сосуд (или в трубы) с температурой кипения.
		steam_air.adjust_gas_temp(GAS_STEAM, boil_moles, boil_point + T0C)
		if(steam_port && steam_port.network)
			steam_port.network.update = 1
		steam_flow = boil_moles / dt

	core_temperature += (heat_in - heat_loss - boil_heat) * dt / heat_cap
	core_temperature = max(core_temperature, NSR_AMBIENT_TEMP)

	// Питательная вода (заглушка). Если стоит питательный насос, воду подаёт он, и заглушка не работает.
	if(!feed_pump)
		coolant_level = min(100, coolant_level + (feedwater_valve / 100) * NSR_FEEDWATER_MAX * dt)

	// Режим без порта: клапан пара стравливает часть пара в никуда (заглушка).
	if(!steam_port)
		var/vent_ratio = (steam_valve / 100) * NSR_STEAM_VENT_COEF * dt
		if(vent_ratio > 0)
			steam_air.remove_ratio(vent_ratio)

	steam_pressure = steam_air.return_pressure() / NSR_KPA_PER_BAR

/// Охлаждение ядра как доля от нормального: 1, пока давление первичного контура выше давления насыщения воды при температуре ядра.
/// Если давление упало ниже, вода кипит в ядре и охлаждение падает до NSR_VOID_MIN (вторая сторона аварии «потеря давления»).
/// Если воды в контуре меньше NSR_INV_COVER процентов, охлаждение падает ещё и пропорционально остатку воды. Без компенсатора всегда 1.
/obj/machinery/submarine_reactor_core/proc/primary_cooling_eff()
	if(!pressurizer || QDELETED(pressurizer))
		return 1
	var/saturation = nsr_saturation_pressure(core_temperature)
	var/deficit = saturation - primary_pressure
	var/eff = 1
	if(deficit > 0)
		eff = max(NSR_VOID_MIN, 1 - NSR_VOID_SLOPE * deficit / saturation)
	// Когда воды в контуре почти не осталось, зона обнажается: охлаждение падает пропорционально, при пустом контуре его нет (ревизия 16).
	if(primary_inventory < NSR_INV_COVER)
		eff *= clamp(primary_inventory / NSR_INV_COVER, 0, 1)
	return eff

/// Один шаг давления и запаса воды первичного контура. delta_temp: на сколько C изменилась температура ядра за этот шаг.
/// Давление складывается из: расширения воды (нагрев сжимает паровой пузырь), нагревателей, впрыска, потерь тепла компенсатором,
/// предохранительного клапана и «сплошной воды» (уровень выше NSR_PZR_SOLID_LEVEL). Запас воды: подпитка и слив, клапан.
/// Без компенсатора давление постоянное NSR_PRIMARY_PRESSURE.
/obj/machinery/submarine_reactor_core/proc/update_primary(dt, delta_temp)
	if(!pressurizer || QDELETED(pressurizer))
		primary_pressure = NSR_PRIMARY_PRESSURE
		return
	var/obj/machinery/submarine_pressurizer/pz = pressurizer
	var/level_raw = pzr_level_raw()
	var/flow = primary_flow()
	var/pressure_change = NSR_PRIMARY_SWELL * delta_temp
	if(level_raw >= NSR_PZR_SOLID_LEVEL)
		// Парового пузыря нет: вода несжимаема, давление скачет и от нагрева, и от каждого лишнего процента.
		pressure_change *= NSR_PZR_SOLID_SWELL_MULT
		pressure_change += NSR_PZR_SOLID_GAIN * (level_raw - NSR_PZR_SOLID_LEVEL) * dt
	else if(level_raw <= 0)
		pressure_change -= NSR_PZR_EMPTY_DECAY * dt
	if(pz.auto)
		pz.run_auto(primary_pressure, dt)
	pressure_change += NSR_PZR_HEAT_RATE * pz.update_heating(level_raw) * dt
	pressure_change -= NSR_PZR_SPRAY_RATE * (pz.spray / 100) * flow * dt
	pressure_change -= (primary_pressure - 1) * NSR_PRIMARY_LOSS * dt
	if(pz.update_relief(primary_pressure))
		pressure_change -= NSR_PZR_RELIEF_RATE * dt
		primary_inventory -= NSR_PZR_RELIEF_DRAIN * dt
	if(leaking)
		// Течь в сосуде: чем выше давление, тем сильнее уходит вода и тем быстрее падает давление.
		pressure_change -= (primary_pressure - 1) * NSR_LEAK_LOSS * dt
		primary_inventory -= NSR_LEAK_DRAIN * (primary_pressure - 1) / NSR_PRIMARY_PRESSURE * dt
	// Течь в трубах (ревизия 18): трещины слабо, разрыв сильно; воду и давление уносит так же, как течь сосуда, но быстрее.
	pipe_leak_total = count_pipe_leak()
	if(pipe_leak_total > 0)
		pressure_change -= (primary_pressure - 1) * NSR_PIPE_LOSS * pipe_leak_total * dt
		primary_inventory -= NSR_PIPE_DRAIN * (primary_pressure - 1) / NSR_PRIMARY_PRESSURE * pipe_leak_total * dt
	if(makeup_pump && !QDELETED(makeup_pump))
		if(makeup_pump.auto)
			makeup_pump.run_auto(level_raw, dt)
			makeup_pump.update_flow()
		// Ревизия 74: воду берём из технического бака (или сливаем в него); бак не даёт больше, чем в нём есть
		var/makeup_want = (makeup_pump.flow / 100) * NSR_MAKEUP_RATE * dt
		makeup_want = clamp(makeup_want, -primary_inventory, 150 - primary_inventory)
		primary_inventory += makeup_pump.exchange_tank(makeup_want)
	primary_inventory = clamp(primary_inventory, 0, 150)
	primary_pressure = clamp(primary_pressure + pressure_change, 1, 400)

/// Трубы первичного контура этого реактора (ревизия 18).
/obj/machinery/submarine_reactor_core/proc/primary_pipes()
	var/list/mine = list()
	for(var/obj/structure/submarine_primary_pipe/P in GLOB.submarine_primary_pipes)
		if(P.reactor_id == reactor_id && !QDELETED(P))
			mine += P
	return mine

/// Сколько «полных разрывов» сейчас течёт в трубах: трещина это NSR_PIPE_CRACK_WEIGHT, разрыв 1, не больше NSR_PIPE_LEAK_MAX.
/obj/machinery/submarine_reactor_core/proc/count_pipe_leak()
	var/total = 0
	for(var/obj/structure/submarine_primary_pipe/P in primary_pipes())
		total += P.leak_weight()
	return min(total, NSR_PIPE_LEAK_MAX)

/// Давление выше порога рвёт самый слабый сегмент: труба слабее сосуда (ревизия 18). Без труб на карте ничего не делает.
/obj/machinery/submarine_reactor_core/proc/stress_pipes(dt)
	var/over = primary_pressure - (vessel_burst_pressure() - NSR_PIPE_BURST_MARGIN)
	if(over <= 0)
		return
	var/obj/structure/submarine_primary_pipe/weakest
	for(var/obj/structure/submarine_primary_pipe/P in primary_pipes())
		if(P.get_current_health() <= 0)
			continue
		if(!weakest || P.get_current_health() < weakest.get_current_health())
			weakest = P
	if(weakest)
		weakest.damage_health(NSR_PIPE_STRESS_RATE * over * dt, DAMAGE_BRUTE)

/// Идёт ли какая-то течь первичного контура (сосуд или трубы).
/obj/machinery/submarine_reactor_core/proc/leak_active()
	return leaking || pipe_leak_total > 0

/// Уровень каждой плитки табло (id из nsr_alarm_labels): 0 норма, 1 предупреждение, 2 критично.
/obj/machinery/submarine_reactor_core/proc/compute_alarm_tiles()
	var/list/tiles = annunciator.blank()
	// Нехватка воды и низкие значения важны только когда реактор греется или греет.
	var/hot = (rods_pos > 0 || core_temperature > NSR_BOIL_TEMP)
	tiles["temp"] = nsr_high_level(core_temperature, NSR_TEMP_WARN, NSR_TEMP_CRIT)
	tiles["steam"] = nsr_high_level(steam_pressure, NSR_PRESSURE_WARN, NSR_PRESSURE_CRIT)
	// В режиме двух контуров вода, которой может не хватить, это вода парогенераторов (самая низкая).
	var/water_level = feed_level()
	if(hot)
		if(water_level < NSR_COOLANT_CRIT)
			tiles["water"] = 2
		else if(water_level < NSR_COOLANT_WARN)
			tiles["water"] = 1
	if(two_circuit)
		if(pressurizer)
			var/pzr_now = pzr_level()
			tiles["ppress_hi"] = nsr_high_level(primary_pressure, NSR_PRIMARY_WARN_HIGH, NSR_PRIMARY_CRIT_HIGH)
			tiles["plevel_hi"] = nsr_high_level(pzr_now, NSR_PZR_LEVEL_WARN_HIGH, NSR_PZR_LEVEL_CRIT_HIGH)
			if(hot)
				tiles["ppress_lo"] = nsr_low_level(primary_pressure, NSR_PRIMARY_WARN_LOW, NSR_PRIMARY_CRIT_LOW)
				tiles["plevel_lo"] = nsr_low_level(pzr_now, NSR_PZR_LEVEL_WARN_LOW, NSR_PZR_LEVEL_CRIT_LOW)
		if(hot)
			if(cooling_eff < 0.5)
				tiles["cooling"] = 2
			else if(cooling_eff < 0.9)
				tiles["cooling"] = 1
		var/sg_level = 0
		var/valve_closed = FALSE
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			if(G.ruptured || G.tube_leak)
				sg_level = 2
			else if(G.tube_damage >= NSR_TUBE_WARN)
				sg_level = max(sg_level, 1)
			if(G.steam_valve_closed && !G.ruptured)
				valve_closed = TRUE
		tiles["sg"] = sg_level
		// Закрытый клапан это решение оператора: плитка горит, но сирену не включает.
		if(valve_closed && rods_pos > 0)
			tiles["valve"] = 1
		if(primary_pump && !QDELETED(primary_pump))
			if(primary_pump.seized)
				tiles["pump"] = hot ? 2 : 1
			else if(primary_pump.wear >= NSR_PPUMP_WEAR_WARN)
				tiles["pump"] = 1
	// Повреждённое топливо остаётся на табло навсегда; сирену оно включает только пока растёт.
	if(core_damage >= NSR_DAMAGE_CRIT)
		tiles["damage"] = 2
	else if(core_damage >= NSR_DAMAGE_WARN)
		tiles["damage"] = 1
	if(leaking)
		tiles["leak"] = hot ? 2 : 1
	if(pipe_leak_total >= 1)
		tiles["leak"] = 2
	else if(pipe_leak_total > 0)
		tiles["leak"] = max(tiles["leak"], 1)
	// Защита сработала: плитка горит до сброса SCRAM. Сирену она не включает: причина уже на табло.
	if(rps_tripped)
		tiles["rps"] = 2
	// Ксеноновая яма: информационная плитка, горит и на остановленном реакторе (яма как раз после остановки), сирену не включает.
	if(xenon_penalty >= NSR_XENON_CRIT)
		tiles["xenon"] = 2
	else if(xenon_penalty >= NSR_XENON_WARN)
		tiles["xenon"] = 1
	// Топливо на исходе: информационная плитка (сирены нет), горит, пока какой-то ТВЭЛ почти выгорел или слот пуст.
	// Пустое ядро (старт раунда до загрузки ТВЭЛов) горит жёлтым, красной плитка становится, только когда топливо реально кончается.
	var/worst = fuel_worst_burnup()
	if(!fuel_count())
		tiles["fuel"] = 1
	else if(worst >= NSR_FUEL_CRIT)
		tiles["fuel"] = 2
	else if(worst >= NSR_FUEL_WARN)
		tiles["fuel"] = 1
	// Износ стержней: информационная плитка. Красная, если какой-то стержень заклинил.
	var/worst_wear = 0
	for(var/i in 1 to NSR_ROD_COUNT)
		worst_wear = max(worst_wear, rod_wear[i])
	if(worst_wear >= NSR_ROD_JAM_WEAR)
		tiles["rodwear"] = 2
	else if(worst_wear >= NSR_ROD_WEAR_WARN)
		tiles["rodwear"] = 1
	return tiles

/// Подтвердить все горящие плитки (мигание прекращается) и заглушить сирену до ухудшения (кнопка на пульте).
/obj/machinery/submarine_reactor_core/proc/acknowledge_alarms()
	annunciator.acknowledge()
	fault_buzz_stop()
	if(alarm_level > 0)
		alarm_mute_level = alarm_level

/// Есть ли горящая плитка, которую ещё не подтвердили (она мигает).
/obj/machinery/submarine_reactor_core/proc/has_unacked_alarm()
	return annunciator.has_unacked()

/// Кнопка «подтвердить и заглушить»: вернуть сирену, если она заглушена, иначе подтвердить горящие плитки. Зовут и окно пульта, и кнопка на столе (ревизия 38).
/// Язык игрока уже выбран вызывающим.
/obj/machinery/submarine_reactor_core/proc/act_alarm_mute(mob/user)
	if(alarm_mute_level && !annunciator.fault_buzz)
		alarm_mute_level = 0
	else
		act_alarm_ack(user)

/// Только подтвердить горящие тревоги и заглушить сирену, не возвращая её. Зовут лампа тревоги на столе и настенный маяк (ревизия 42).
/obj/machinery/submarine_reactor_core/proc/act_alarm_ack(mob/user)
	if(alarm_level > 0 || has_unacked_alarm() || annunciator.fault_buzz)
		acknowledge_alarms()
	else if(user)
		to_chat(user, SPAN_NOTICE(nsr_tr("No alarm is lit.", "Ни одна тревога не горит.")))

/// Сдвиг всех стержней вручную на amount процентов. Зовут и окно пульта, и кнопки на столе (ревизия 39). Возвращает TRUE, если стержни сдвинуты.
/// Язык игрока уже выбран вызывающим.
/obj/machinery/submarine_reactor_core/proc/act_rods_move(mob/user, amount)
	if(scrammed)
		if(user)
			refuse(user, nsr_tr("The control rods are locked by SCRAM. Reset it first.", "Стержни СУЗ заперты SCRAM. Сначала сбросьте его."))
		return FALSE
	if(auto_rods)
		if(user)
			refuse(user, nsr_tr("The rod automation is on. Switch it off to move the rods by hand.", "Включена автоматика стержней. Выключите её, чтобы двигать стержни вручную."))
		return FALSE
	adjust_rods(amount)
	return TRUE

/// Задать цель всех стержней или одного точным (в том числе дробным) числом вручную (ревизия 70).
/obj/machinery/submarine_reactor_core/proc/act_rods_set(mob/user, index, value)
	if(scrammed)
		if(user)
			refuse(user, nsr_tr("The control rods are locked by SCRAM. Reset it first.", "Стержни СУЗ заперты SCRAM. Сначала сбросьте его."))
		return FALSE
	if(auto_rods)
		if(user)
			refuse(user, nsr_tr("The rod automation is on. Switch it off to move the rods by hand.", "Включена автоматика стержней. Выключите её, чтобы двигать стержни вручную."))
		return FALSE
	return set_rods(index, value)

/// Переключатель аварийной защиты реактора. Зовут и окно пульта, и тумблер на столе (ревизия 39). Язык игрока уже выбран вызывающим.
/obj/machinery/submarine_reactor_core/proc/act_rps_toggle(mob/user)
	rps_enabled = !rps_enabled
	if(user)
		to_chat(user, SPAN_NOTICE(nsr_tr("Reactor protection [rps_enabled ? "armed" : "disarmed"].", "Защита реактора [rps_enabled ? "включена" : "отключена"].")))

/// Сброс SCRAM оператором с объяснением, если нельзя. Зовут и окно пульта, и кнопка на столе (ревизия 38).
/obj/machinery/submarine_reactor_core/proc/act_reset_scram(mob/user)
	if(!scrammed)
		if(user)
			to_chat(user, SPAN_NOTICE(nsr_tr("SCRAM is not engaged.", "SCRAM не сработал.")))
		return
	var/block_text = reset_block_reason()
	if(block_text)
		if(user)
			refuse(user, nsr_tr("Cannot reset SCRAM: [block_text].", "Нельзя сбросить SCRAM: [block_text]."))
		return
	reset_scram()

/obj/machinery/submarine_reactor_core/proc/update_alarm()
	var/list/tiles = compute_alarm_tiles()
	var/damage_rising = core_damage > alarm_last_damage + 0.001
	alarm_last_damage = core_damage
	// Уровень сирены: худшая плитка, кроме информационных (закрытый клапан; повреждение топлива, пока оно не растёт).
	var/new_level = 0
	for(var/id in tiles)
		if(id == "valve" || id == "rps" || id == "xenon" || id == "fuel" || id == "rodwear" || (id == "damage" && !damage_rising))
			continue
		new_level = max(new_level, tiles[id])
	// Табло: подтверждение, «первопричина» и мигание ведёт общий класс.
	annunciator.update(tiles)

	// Голосовое оповещение на всю лодку о высоком давлении первичного контура: один раз за превышение, снова только после того,
	// как давление упало хотя бы на NSR_ANNOUNCE_REARM бар ниже порога. Сигнал на пультах звучит как обычно, голос не повторяется.
	if(two_circuit && pressurizer)
		if(primary_pressure >= NSR_PRIMARY_WARN_HIGH)
			if(!pressure_announced)
				pressure_announced = TRUE
				ns_announce(NS_ANN_PRIMARY_PRESSURE)
		else if(primary_pressure < NSR_PRIMARY_WARN_HIGH - NSR_ANNOUNCE_REARM)
			pressure_announced = FALSE

	// Заглушенный звук возвращается, когда тревога стала сильнее, чем была при заглушке. Если она ослабла, порог заглушки опускается вместе с ней,
	// поэтому новое ухудшение после улучшения снова зазвучит. Когда тревога кончилась совсем, звук включается сам.
	if(alarm_mute_level)
		if(new_level < alarm_mute_level)
			alarm_mute_level = new_level
		else if(new_level > alarm_mute_level)
			alarm_mute_level = 0
	var/muted = alarm_mute_level > 0
	// Тревога по давлению или температуре (пар, ядро, первичный контур) звучит своим сигналом, чтобы оператор сразу понимал, что именно не так.
	var/thermal = new_level > 0 && max(tiles["temp"], tiles["steam"], tiles["ppress_hi"]) >= new_level
	// Ревизия 70: по температуре и давлению сирена звучит непрерывно, пока тревога держится (раньше звучала раз в несколько секунд).
	update_alarm_loops(thermal && !muted)
	if(new_level > alarm_level && !muted)
		if(!thermal)
			sound_alarm(NS_SND_ALARM_WARN, 60, TRUE)
			next_warn_time = world.time + NSR_ALARM_WARN_REPEAT
		else
			nsr_audible_alarm_text()
	// Ревизия 70: первая ступень (ещё не опасность) не один гудок, а повторяющийся двойной: он не даёт про неё забыть.
	if(new_level == 1 && !thermal && !muted && world.time >= next_warn_time)
		sound_alarm(NS_SND_ALARM_WARN, 60)
		addtimer(new Callback(src, PROC_REF(warn_alarm_second)), NSR_ALARM_WARN_GAP)
		next_warn_time = world.time + NSR_ALARM_WARN_REPEAT
	if(new_level >= 2 && !muted && world.time >= next_alarm_time)
		sound_alarm(NS_SND_ALARM_CRIT, 70)
		next_alarm_time = world.time + NSR_ALARM_REPEAT
	alarm_level = new_level

/// Вторая нота двойного сигнала первой ступени, если тревога ещё держится и не заглушена.
/obj/machinery/submarine_reactor_core/proc/warn_alarm_second()
	if(QDELETED(src) || alarm_mute_level || alarm_level != 1)
		return
	sound_alarm(NS_SND_ALARM_WARN, 60)

/// Текст на пультах, когда включается сирена по температуре и давлению (сама сирена идёт петлёй, см. update_alarm_loops).
/obj/machinery/submarine_reactor_core/proc/nsr_audible_alarm_text()
	for(var/obj/machinery/computer/submarine_reactor_console/C in GLOB.submarine_reactor_consoles)
		if(QDELETED(C) || C.reactor_id != reactor_id)
			continue
		C.nsr_audible(SPAN_WARNING("\The [C] emits a warning tone."), SPAN_WARNING("[C] издаёт предупреждающий сигнал."))

/// Включить или выключить непрерывную сирену по температуре и давлению на пультах этого реактора (по одному жетону на пульт).
/// Если у реактора нет пультов, сирена звучит у ядра.
/obj/machinery/submarine_reactor_core/proc/update_alarm_loops(on)
	if(!on)
		if(alarm_loops)
			for(var/token in alarm_loops)
				qdel(token)
			alarm_loops = null
		return
	if(alarm_loops)
		return
	alarm_loops = list()
	for(var/obj/machinery/computer/submarine_reactor_console/C in GLOB.submarine_reactor_consoles)
		if(QDELETED(C) || C.reactor_id != reactor_id)
			continue
		alarm_loops += GLOB.sound_player.PlayLoopingSound(C, "nsr_alarm_\ref[C]", NS_SND_ALARM_PRESSURE, volume = NSR_ALARM_LOOP_VOLUME, range = 8, falloff = 3, prefer_mute = TRUE)
	if(!length(alarm_loops))
		alarm_loops += GLOB.sound_player.PlayLoopingSound(src, "nsr_alarm_\ref[src]", NS_SND_ALARM_PRESSURE, volume = NSR_ALARM_LOOP_VOLUME, range = 8, falloff = 3, prefer_mute = TRUE)

/// Сигнал тревоги звучит на пультах БЩУ этого реактора, а не у самого реактора.
/// Если у реактора нет ни одного пульта, сигнал звучит у ядра, чтобы авария не прошла молча.
/obj/machinery/submarine_reactor_core/proc/sound_alarm(alarm_sound, volume, announce = FALSE)
	var/heard = FALSE
	for(var/obj/machinery/computer/submarine_reactor_console/C in GLOB.submarine_reactor_consoles)
		if(QDELETED(C) || C.reactor_id != reactor_id)
			continue
		heard = TRUE
		playsound(C, alarm_sound, volume, FALSE)
		if(announce)
			C.nsr_audible(SPAN_WARNING("\The [C] emits a warning tone."), SPAN_WARNING("[C] издаёт предупреждающий сигнал."))
	if(!heard)
		playsound(src, alarm_sound, volume, FALSE)
		if(announce)
			nsr_audible(SPAN_WARNING("\The [src] emits a warning tone."), SPAN_WARNING("[src] издаёт предупреждающий сигнал."))

/// Заражение второго контура за dt секунд (ревизия 83). Источник: парогенераторы, которые отдают пар в линию (паровой клапан открыт, пар идёт, не разорваны):
/// до NSR_LOOP_CONTAM_SHARE их заражения доходит до контура. Закрытый паровой клапан изолирует парогенератор от контура. Само убывает медленно.
/obj/machinery/submarine_reactor_core/proc/update_loop_contamination(dt)
	var/loop_source = 0
	for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
		if(G.ruptured || G.steam_valve_closed || G.steam_flow <= 0)
			continue
		loop_source = max(loop_source, G.contamination * NSR_LOOP_CONTAM_SHARE)
	if(loop_source > loop_contamination)
		loop_contamination = min(loop_source, loop_contamination + NSR_LOOP_CONTAM_RATE * dt)
	loop_contamination = clamp(loop_contamination - NSR_LOOP_CONTAM_DECAY * dt, 0, 100)

/// Насколько радиоактивна вода первого контура, 0..1: от работы реактора и от повреждённого топлива.
/obj/machinery/submarine_reactor_core/proc/coolant_activity()
	return clamp(max(activity, core_damage / 100), 0, 1)

/obj/machinery/submarine_reactor_core/proc/emit_radiation()
	// Заражённые парогенераторы фонят сами по себе (ревизия 17).
	if(two_circuit && steam_gens)
		for(var/obj/machinery/submarine_steam_generator/G in steam_gens)
			G.emit_contamination()
	// Заражённый второй контур фонит там, где он проходит (ревизия 83): турбина, конденсатор, питательный насос.
	if(loop_contamination >= 1)
		var/loop_rads = NSR_RADS_LOOP * loop_contamination / 100
		for(var/obj/machinery/power/submarine_turbine_generator/loop_turbine in GLOB.submarine_turbines)
			SSradiation.radiate(loop_turbine, loop_rads)
		for(var/obj/machinery/atmospherics/binary/submarine_condenser/loop_condenser in GLOB.submarine_condensers)
			SSradiation.radiate(loop_condenser, loop_rads)
		if(feed_pump)
			SSradiation.radiate(feed_pump, loop_rads)
	var/rads = flux * NSR_RADS_RUNNING_MAX + (decay_heat / NSR_DECAY_FRACTION) * NSR_RADS_DECAY_MAX
	// Повреждённое топливо фонит и без работы: продукты деления в теплоносителе. Течь первичного контура фонит, пока в нём есть давление.
	rads += (core_damage / 100) * NSR_RADS_DAMAGE_MAX
	// Выгоревшие ТВЭЛы в ядре фонят и на остановленном реакторе: вместе четыре ТВЭЛа дают NSR_RADS_SPENT_MAX при полном выгорании.
	for(var/obj/item/submarine_fuel_element/E in fuel_elements)
		rads += E.burnup / 100 * NSR_RADS_SPENT_MAX / NSR_FUEL_SLOTS
	if(leaking)
		rads += NSR_RADS_LEAK * clamp((primary_pressure - 1) / NSR_PRIMARY_PRESSURE, 0, 1) * coolant_activity()
	if(rads <= 0.01)
		return
	if(count_open_casings())
		rads *= NSR_RADS_OPEN_CASING_MULT
	SSradiation.radiate(src, rads)

// --- Катастрофы (ревизия 16: «по-честному») ---
// Исход зависит от состояния в момент отказа, а не от того, какой порог перешагнули: давление, температура, вода и пузырь в компенсаторе
// вместе дают энергию взрыва (blast_energy), а радиус взрыва растёт с кубическим корнем энергии.
//  - горячий сосуд лопнул под давлением: вода разом вскипает, большой взрыв;
//  - холодный сосуд лопнул под давлением: вода почти несжимаема, взрыва нет, только течь (leaking);
//  - зона расплавилась при воде и давлении: паровой взрыв расплава; при потерянной воде и давлении: тихий расплав без взрыва.

/// Накопление повреждения топлива. Скорость растёт с квадратом превышения температуры над NSR_DAMAGE_TEMP, при NSR_MELTDOWN_TEMP это NSR_DAMAGE_RATE процентов в секунду.
/// Повреждение необратимо: остыв, зона остаётся повреждённой и фонит.
/obj/machinery/submarine_reactor_core/proc/update_damage(dt)
	if(core_temperature <= NSR_DAMAGE_TEMP || core_damage >= 100)
		return
	var/excess = (core_temperature - NSR_DAMAGE_TEMP) / (NSR_MELTDOWN_TEMP - NSR_DAMAGE_TEMP)
	core_damage = min(100, core_damage + NSR_DAMAGE_RATE * excess * excess * dt)

/// Давление, при котором рвётся сосуд первичного контура. Выше NSR_BURST_DERATE_TEMP горячий металл слабеет, и оно падает.
/obj/machinery/submarine_reactor_core/proc/vessel_burst_pressure()
	return NSR_PRIMARY_BURST * clamp(1 - max(0, core_temperature - NSR_BURST_DERATE_TEMP) / NSR_BURST_DERATE_SPAN, NSR_BURST_DERATE_MIN, 1)

/// Энергия взрыва в МДж, если сосуд лопнет или зона упадёт в воду прямо сейчас. yield_: какая доля тепла жидкой воды идёт во взрыв.
/// Газовый пузырь даёт энергию по давлению (в «сплошной воде» его нет), перегретая вода даёт её вскипанием. Вода, уже ставшая паром, как жидкость не считается.
/obj/machinery/submarine_reactor_core/proc/blast_energy(yield_)
	var/gas = 0
	var/flash = 0
	if(two_circuit)
		var/bubble = NSR_PZR_GAS_M3 * 0.5
		if(pressurizer && !QDELETED(pressurizer))
			bubble = NSR_PZR_GAS_M3 * (100 - pzr_level()) / 100
		gas = NSR_BLAST_BAR_M3 * max(0, primary_pressure - 1) * bubble
		var/liquid = clamp(primary_pressure / max(nsr_saturation_pressure(core_temperature), 1), 0, 1)
		flash = yield_ * NSR_PRIMARY_KG_PER_PERCENT * primary_inventory * NSR_WATER_MJ_PER_KG_C * max(0, core_temperature - NSR_BOIL_TEMP) * liquid
	else
		gas = NSR_BLAST_BAR_M3 * max(0, steam_pressure - 1) * (NSR_VESSEL_VOLUME / 1000)
		var/boil_point = NSR_BOIL_TEMP + steam_pressure * NSR_BOIL_TEMP_PER_BAR
		flash = yield_ * NSR_VESSEL_KG_PER_PERCENT * coolant_level * NSR_WATER_MJ_PER_KG_C * max(0, boil_point - NSR_BOIL_TEMP)
	return gas + flash

/// Энергия, при которой взрыв сосуда имеет эталонный радиус NSR_RUPTURE_RANGE. Режим одного контура рвёт только пар, поэтому там эталон меньше.
/obj/machinery/submarine_reactor_core/proc/blast_reference()
	return two_circuit ? NSR_RUPTURE_ENERGY_REF : NSR_SG_ENERGY_REF

/// Давление первичного контура достигло давления разрыва. Если энергии на взрыв хватает, сосуд рвётся (rupture), иначе (холодный, без пузыря) он только даёт течь.
/// Возвращает TRUE, если сосуд разорван и реактор потерян.
/obj/machinery/submarine_reactor_core/proc/vessel_failure()
	if(blast_energy(NSR_BLAST_FLASH_YIELD) < NSR_BLAST_MIN)
		start_leak()
		return FALSE
	rupture()
	return TRUE

/// Гидравлический разрыв: трещина в сосуде, взрыва нет. Давление резко падает, вода уходит, пока есть давление.
/obj/machinery/submarine_reactor_core/proc/start_leak()
	if(leaking)
		return
	leaking = TRUE
	primary_pressure = max(1, primary_pressure * 0.6)
	nsr_visible(SPAN_DANGER("\The [src] cracks with a bang, and water sprays from the vessel under pressure!"), SPAN_DANGER("[src] с грохотом трескается, и вода под давлением бьёт из сосуда!"))
	playsound(src, NS_SND_RELIEF, 80, TRUE)
	sound_alarm(NS_SND_TRIP, 80)

/// Сварка трещины. Заварить можно холодный сосуд без давления.
/obj/machinery/submarine_reactor_core/proc/weld_leak(obj/item/tool, mob/living/user)
	if(core_temperature > NSR_LEAK_REPAIR_TEMP || primary_pressure > NSR_LEAK_REPAIR_PRESSURE)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The crack is too hot and under too much pressure to weld. Let the vessel cool below [NSR_LEAK_REPAIR_TEMP] C and drop below [NSR_LEAK_REPAIR_PRESSURE] bar first.", "Трещина слишком горячая и под слишком большим давлением для сварки. Дайте сосуду остыть ниже [NSR_LEAK_REPAIR_TEMP] C и сбросьте давление ниже [NSR_LEAK_REPAIR_PRESSURE] бар.")))
		return TRUE
	var/obj/item/weldingtool/welder = tool
	if(!welder.remove_fuel(3, user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts welding the crack in \the [src]."), SPAN_NOTICE("[user] начинает заваривать трещину в [src]."))
	playsound(src, NS_SND_WELD, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_LEAK_WELD_TIME, src) || !leaking)
		return TRUE
	if(core_temperature > NSR_LEAK_REPAIR_TEMP || primary_pressure > NSR_LEAK_REPAIR_PRESSURE)
		return TRUE
	leaking = FALSE
	user.nsr_visible(SPAN_NOTICE("\The [user] welds the crack in \the [src] shut."), SPAN_NOTICE("[user] заваривает трещину в [src]."))
	playsound(src, NS_SND_BUILT, 50, TRUE)
	return TRUE

/// Сбой пультов реактора после взрыва (ревизия 73, переделано в ревизии 75 по решению автора): на пультах звучит низкий гудок (и на маяке), пока
/// тревоги не подтвердят на пульте или нажатием на маяк. Окна и плитки не красятся и ничего не блокируют.
/obj/machinery/submarine_reactor_core/proc/console_fault()
	if(annunciator.fault_buzz)
		return
	annunciator.fault_buzz = TRUE
	for(var/obj/machinery/computer/submarine_reactor_console/C in GLOB.submarine_reactor_consoles)
		if(C.get_reactor() == src)
			buzz_tokens += GLOB.sound_player.PlayLoopingSound(C, "nsrbz_\ref[C]", NS_SND_LOW_BUZZER, volume = NS_FAULT_BUZZ_VOLUME, range = 7, falloff = 3, prefer_mute = TRUE)

/// Гудок сбоя пультов: выключить.
/obj/machinery/submarine_reactor_core/proc/fault_buzz_stop()
	annunciator.fault_buzz = FALSE
	for(var/datum/sound_token/T in buzz_tokens)
		qdel(T)
	buzz_tokens.Cut()


/// Взрыв от давления. Рвёт сосуд и всё вокруг; радиус по энергии (blast_energy): горячий контур даёт эталонный NSR_RUPTURE_RANGE, пустой и холодный меньше.
/// Батареи должны стоять дальше (вопрос карты).
/obj/machinery/submarine_reactor_core/proc/rupture()
	var/blast_range = nsr_blast_range(blast_energy(NSR_BLAST_FLASH_YIELD), blast_reference(), NSR_RUPTURE_RANGE)
	ruptured = TRUE
	zero_rods()
	steam_pressure = 0
	steam_flow = 0
	queue_icon_update()
	nsr_visible(SPAN_DANGER("\The [src] ruptures violently!"), SPAN_DANGER("[src] с силой разрывается!"))
	// Весь пар сосуда вырывается в помещение.
	var/datum/gas_mixture/released = get_steam_air().remove_ratio(1)
	var/turf/here = get_turf(src)
	if(here && released)
		here.assume_air(released)
	SSradiation.radiate(src, NSR_RADS_RUPTURE)
	explosion(here, blast_range)
	console_fault()
	// Ревизия 68: корпус в броне остаётся, вокруг него обломки (submarine_corium.dm).
	schedule_aftermath(NSR_DEBRIS_COUNT, 0)

/// Расплав: повреждение топлива дошло до 100%. Если в этот момент вокруг есть вода и давление, расплав падает в воду и она вскипает разом (паровой взрыв,
/// сила по blast_energy). Если воды или давления нет (потеря теплоносителя), расплав тихий, но зона остаётся радиоактивной навсегда.
/obj/machinery/submarine_reactor_core/proc/meltdown()
	var/energy = blast_energy(NSR_BLAST_FCI_YIELD)
	var/blast_range = nsr_blast_range(energy, blast_reference(), NSR_RUPTURE_RANGE)
	melted = TRUE
	core_damage = 100
	zero_rods()
	queue_icon_update()
	sound_alarm(NS_SND_TRIP, 100)
	if(energy < NSR_BLAST_MIN)
		nsr_visible(SPAN_DANGER("\The [src] collapses into a glowing molten mass!"), SPAN_DANGER("[src] оседает раскалённой расплавленной массой!"))
		schedule_aftermath(0, NSR_CORIUM_TILES)
		return
	nsr_visible(SPAN_DANGER("\The [src] collapses into a molten mass, and the water around it flashes into steam in one blast!"), SPAN_DANGER("[src] оседает расплавленной массой, и вода вокруг мгновенно вспыхивает паром одним взрывом!"))
	var/turf/here = get_turf(src)
	if(here)
		explosion(here, blast_range)
	console_fault()
	// Ревизия 68: корпус остаётся, вокруг него кориум и обломки (submarine_corium.dm).
	schedule_aftermath(NSR_DEBRIS_COUNT, NSR_CORIUM_TILES)

// --- Текст для пульта ---

/obj/machinery/submarine_reactor_core/proc/get_status_text()
	if(melted)
		return "CORE MELTDOWN"
	if(ruptured)
		return "VESSEL RUPTURED"
	if(pipe_leak_total >= 1)
		return "LOSS OF COOLANT"
	if(leak_active())
		return "PRIMARY LEAK"
	if(alarm_level >= 2)
		return "CRITICAL"
	if(alarm_level >= 1)
		return "WARNING"
	if(scrammed)
		return rps_tripped ? "AUTO SCRAM" : "SCRAM"
	if(boost_mult > 1.01)
		return "ACCELERATOR"
	if(rods_pos <= 0 && core_temperature < NSR_BOIL_TEMP)
		return "OFFLINE"
	return "NOMINAL"

/// Класс цвета NanoUI для статуса: good (зелёный), average (жёлтый), bad (красный).
/obj/machinery/submarine_reactor_core/proc/get_status_class()
	if(is_dead() || leak_active() || alarm_level >= 2)
		return "bad"
	if(alarm_level >= 1 || boost_mult > 1.01)
		return "average"
	return "good"

/obj/machinery/submarine_reactor_core/on_update_icon()
	ClearOverlays()
	// Временная индикация: со снятой бронёй ядро полупрозрачно.
	alpha = casing_open ? 150 : 255
	desc = casing_open ? "The core's armour plate is off. The control rod drives, the fuel channels and the coolant pipes of the vessel are bare, and the radiation is much stronger here. Bolt the plate back on with a wrench." : initial(desc)
	if(is_dead())
		color = "#554433"
		return
	color = null
	if(rods_pos > 0)
		AddOverlays("+on")

// ----------------------------------------------------------------------------
// ПАРОВОЙ ПОРТ (этап 3а)
// ----------------------------------------------------------------------------

/// Выход пара из сосуда реактора. Садится на настоящие трубы Бэя: пока он есть, давление в нём и есть давление в сосуде.
/// Ставить рядом с ядром (в радиусе NSR_PIPING_LINK_RANGE), поворачивать (dir) в сторону трубы.
/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port
	name = "reactor steam port"
	desc = "The steam outlet of the reactor vessel. Superheated steam leaves through here under high pressure."
	volume = NSR_VESSEL_VOLUME
	// Временно: оранжевый цвет, чтобы отличать от обычного бака. Заменить своим спрайтом.
	color = "#c47a2c"
	/// Метка реактора, к которому подключён порт. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	var/obj/machinery/submarine_reactor_core/core
	/// Парогенератор, которому принадлежит порт (режим двух контуров). Тогда core пуст.
	var/obj/machinery/submarine_steam_generator/sg

/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port/Destroy()
	if(core)
		core.steam_port = null
	core = null
	if(sg)
		sg.steam_port = null
	sg = null
	return ..()

/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Порт приварен к сосуду: отвернуть его, как обычный бак, нельзя.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is welded to the reactor vessel.", "[src] приварен к сосуду реактора.")))
		return TRUE
	return ..()

// ----------------------------------------------------------------------------
// ВОДА КОНТУРА (ревизия 7)
// ----------------------------------------------------------------------------

/// Вода за конденсатором и в напорной трубе. В этом Бэе по трубам ходят только газы, жидкости в них нет, поэтому это
/// отдельное газоподобное вещество, но именно ВОДА, а не пар: называется Water, не рисует облаков и не кипит.
/// Конденсируется в зоне ZAS при любой температуре, так что любая утечка сразу даёт настоящую лужу.
/// Объём и давление в трубах считаются по моли, как у всех газов (баланс контура тот же, что был с холодным паром).
/singleton/xgm_gas/submarine_water
	id = GAS_LIQUID_WATER
	name = "Water"
	specific_heat = 75 // J/(mol*K)
	molar_mass = 0.018 // kg/mol
	breathed_product = /datum/reagent/water
	condensation_point = INFINITY
	condensation_product = /datum/reagent/water
	hidden_from_codex = TRUE
	symbol_html = "H<sub>2</sub>O"
	symbol = "H2O"

// ----------------------------------------------------------------------------
// ВОДЯНАЯ ТРУБА (этап 3б)
// ----------------------------------------------------------------------------

/// Труба для воды контура: от конденсатора до питательного насоса и от насоса до входного порта. Своего типа соединения (CONNECT_TYPE_WATER), поэтому
/// к паровым трубам не стыкуется. Внутри счёт в молях вещества Water (GAS_LIQUID_WATER, не пар). Если труба лопнула или с неё сняли
/// соседа, вода вытекает в помещение и сразу конденсируется в лужи (ZAS), то есть утечка воды это лужа, без облака пара.
/// Спрайт (ревизия 64, по просьбе автора): труба мусоропровода из icons/obj/pipes/disposal.dmi, окрашенная в голубой; так воду видно издалека и она
/// не путается с паровыми трубами. Прямой кусок это "pipe-s", поворот "pipe-c".
/obj/machinery/atmospherics/pipe/simple/visible/submarine_water
	name = "water pipe"
	desc = "A one meter section of pipe carrying water."
	connect_types = CONNECT_TYPE_WATER
	color = PIPE_COLOR_CYAN

/obj/machinery/atmospherics/pipe/simple/visible/submarine_water/burst()
	nsr_crack()

/obj/machinery/atmospherics/pipe/simple/visible/submarine_water/on_revive()
	..()
	nsr_cracked = FALSE
	update_icon()

/obj/machinery/atmospherics/pipe/simple/visible/submarine_water/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(nsr_water_pipe_weld(src, tool, user))
		return TRUE
	return ..()

/obj/machinery/atmospherics/pipe/simple/visible/submarine_water/on_update_icon(safety = 0)
	..()
	if(QDELETED(src) || !atmos_initalized)
		return
	if(nsr_cracked)
		set_leaking(TRUE)
	// dir трубы не трогаем (по нему считаются соединения), направление спрайта задаём у накладки.
	var/state = "pipe-s"
	var/draw_dir = NORTH
	switch(dir)
		if(EAST, WEST)
			draw_dir = EAST
		if(SOUTHWEST)
			state = "pipe-c"
			draw_dir = SOUTH
		if(NORTHWEST)
			state = "pipe-c"
			draw_dir = WEST
		if(NORTHEAST)
			state = "pipe-c"
			draw_dir = NORTH
		if(SOUTHEAST)
			state = "pipe-c"
			draw_dir = EAST
	var/image/pipe_image = image('icons/obj/pipes/disposal.dmi', icon_state = state, dir = draw_dir)
	pipe_image.color = pipe_color
	ClearOverlays()
	AddOverlays(pipe_image)

/// Утечка только наружу. Стоковая труба с открытым концом выравнивает газ с помещением в обе стороны и «вдыхает» воздух.
/// В воде воздуха быть не должно, поэтому здесь из трубы может только вытекать: чем выше давление воды над давлением
/// в помещении, тем больше уходит за тик, но не меньше NSR_WATER_DRAIN_MIN: вода под своим весом всё равно вытекает, труба опустеет.
/// Воздух помещения труба не берёт никогда.
/obj/machinery/atmospherics/pipe/simple/visible/submarine_water/Process()
	if(!parent)
		return ..()
	return nsr_water_leak_process()

/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water/Process()
	if(!parent)
		return ..()
	return nsr_water_leak_process()
// ----------------------------------------------------------------------------
// КОНДЕНСАТОР (этап 3б)
// ----------------------------------------------------------------------------

/// Конденсатор пара. Двухпортовое устройство на трубах: пар входит с тыла (паровая труба), вода выходит вперёд (по dir,
/// водяная труба). Холодит забортной водой, которую гонит насос охлаждения (submarine_cooling.dm, ревизия 78), сам питания не требует. Принимает не больше
/// NSR_CONDENSER_CAPACITY моль пара в секунду при мощности cooling 100% и полной подаче забортной воды (мощность задают с пульта турбины, метка turbine_id). Сколько пара он не успел принять,
/// копится в трубах, и давление перед ним растёт. Конденсирует пар из ВСЕЙ паровой сети, а не только из своего объёма.
/obj/machinery/atmospherics/binary/submarine_condenser
	name = "steam condenser"
	desc = "Cools steam against cold coolant, driven through its jacket by the cooling pump and cooled again by the radiators in the sea, and turns it back into water. Steam enters at the back."
	// Временно: спрайт насоса из стока, окрашенный в голубой. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#6fb7d9"
	level = ATOM_LEVEL_OVER_TILE
	use_power = POWER_USE_OFF
	uncreated_component_parts = null
	// С одной стороны паровая труба, с другой водяная. Какая где, решает только карта: код этого не проверяет.
	connect_types = CONNECT_TYPE_REGULAR | CONNECT_TYPE_WATER
	/// Метка турбины, пульт которой управляет этим конденсатором. Должна совпадать с turbine_id турбины.
	var/turbine_id = "main"
	/// Мощность охлаждения, 0-100%.
	var/cooling = 100
	/// Сколько пара принято за последний тик, моль/с.
	var/last_flow = 0
	/// Подача забортной воды за последний тик, 0-1 (ревизия 78). Для пульта.
	var/sea_factor = 1
	/// Автоматика: если включена, мощностью охлаждения управляет регулятор, который держит давление пара перед конденсатором. По умолчанию выключена.
	var/auto = FALSE
	/// Давление пара перед конденсатором, которое держит автоматика, бар.
	var/auto_set = NSR_COND_AUTO_SET
	/// Интегральная часть регулятора, % охлаждения.
	var/auto_i = 0
	/// Сглаженное давление пара перед конденсатором, бар.
	var/auto_pressure = 0

/obj/machinery/atmospherics/binary/submarine_condenser/Initialize()
	. = ..()
	air1.volume = NSR_CONDENSER_VOLUME
	air2.volume = NSR_CONDENSER_VOLUME
	GLOB.submarine_condensers += src

/obj/machinery/atmospherics/binary/submarine_condenser/Destroy()
	GLOB.submarine_condensers -= src
	return ..()

/obj/machinery/atmospherics/binary/submarine_condenser/update_underlays()
	if(..())
		underlays.Cut()
		if(!isturf(loc))
			return
		nsr_add_water_underlay(node1, turn(dir, -180))
		nsr_add_water_underlay(node2, dir)

/obj/machinery/atmospherics/binary/submarine_condenser/hide(i)
	update_underlays()

/// Автоматика конденсатора: ПИ-регулятор держит давление пара перед конденсатором на уставке auto_set, меняя мощность охлаждения (cooling).
/// Давление сглаживается: пар приходит порциями. Если давление выше уставки, охлаждение растёт, если ниже, падает до нуля и пар копится.
/// Позже эту автоматику переведём в серверную (см. GDD), логика останется.
/obj/machinery/atmospherics/binary/submarine_condenser/proc/run_auto(dt)
	var/pressure = air1.return_pressure() / NSR_KPA_PER_BAR
	auto_pressure += (pressure - auto_pressure) * min(1, dt / NSR_COND_AUTO_FILTER)
	var/error = auto_pressure - auto_set
	// Пока пара нет, ошибка отрицательная всё время, и без запаса регулятор уполз бы в ноль, а при раскрутке не успевал бы набрать охлаждение.
	if(auto_pressure < NSR_COND_AUTO_IDLE)
		auto_i = max(auto_i, NSR_COND_AUTO_STANDBY)
	else
		auto_i = clamp(auto_i + NSR_COND_AUTO_KI * error * dt, 0, 100)
	cooling = clamp(auto_i + NSR_COND_AUTO_KP * error, 0, 100)
	// Пар копится, а насос стоит: пускаем его (ревизия 112).
	if(error > 0)
		start_idle_pumps()

/// Пускает остановленные насосы охлаждения этой турбины. Насос с целым контуром: с порванным или треснувшим не трогаем, его чинят на стоячем.
/obj/machinery/atmospherics/binary/submarine_condenser/proc/start_idle_pumps()
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		if(P.turbine_id == turbine_id && !P.speed && !P.burst_parts && !P.crack_parts && !P.nsr_is_broken())
			P.speed = 100

/// Включает и выключает автоматику. При включении регулятор подхватывает текущую мощность без рывка, при выключении мощность остаётся как есть.
/obj/machinery/atmospherics/binary/submarine_condenser/proc/toggle_auto()
	auto = !auto
	auto_i = cooling
	auto_pressure = air1.return_pressure() / NSR_KPA_PER_BAR
	// Без насоса охлаждения автоматике нечем охлаждать: включая её, пускаем и насос (ревизия 112).
	if(auto)
		start_idle_pumps()

/// Сдвиг охлаждения вручную на amount процентов. Зовут и окно пульта турбины, и кнопки на столе (ревизия 41). Возвращает TRUE, если сдвинуто.
/// Язык игрока уже выбран вызывающим.
/obj/machinery/atmospherics/binary/submarine_condenser/proc/act_cool_move(mob/user, amount)
	if(auto)
		if(user)
			to_chat(user, SPAN_WARNING(nsr_tr("The condenser is in automatic mode. Switch the automation off to set its cooling by hand.", "Конденсатор в автоматическом режиме. Выключите автоматику, чтобы задать охлаждение вручную.")))
		return FALSE
	cooling = clamp(cooling + amount, 0, 100)
	return TRUE

/// Сдвиг уставки автоматики на amount бар (ревизия 85). Зовут и окно пульта турбины, и кнопки на углу стола турбины. Возвращает TRUE, если сдвинуто.
/obj/machinery/atmospherics/binary/submarine_condenser/proc/act_auto_set_move(mob/user, amount)
	auto_set = round(clamp(auto_set + amount, NSR_COND_AUTO_SET_MIN, NSR_COND_AUTO_SET_MAX), 0.1)
	return TRUE

/// Подача забортной воды, 0-1 (ревизия 78): сумма подач насосов охлаждения с той же меткой турбины. Если для метки на карте насоса никогда не было, 1 (как раньше),
/// если был, но его разрушили, 0.
/obj/machinery/atmospherics/binary/submarine_condenser/proc/sea_flow()
	if(!(turbine_id in GLOB.submarine_cooling_ids))
		return 1
	var/total = 0
	for(var/obj/machinery/submarine_cooling_pump/P in GLOB.submarine_cooling_pumps)
		if(P.turbine_id == turbine_id)
			total += P.available()
	return clamp(total, 0, 1)

/obj/machinery/atmospherics/binary/submarine_condenser/Process(wait)
	. = ..()
	last_flow = 0
	sea_factor = sea_flow()
	if(!network1 || !network2)
		return
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	if(auto)
		run_auto(dt)
	// Конденсируется только пар. Прочие газы (воздух, попавший в паровую ветку) остаются на паровой стороне,
	// так что в водяной ветке газов не бывает.
	var/capacity = NSR_CONDENSER_CAPACITY * clamp(cooling, 0, 100) / 100 * sea_factor * dt
	if(capacity <= 0)
		return
	// Пар берётся из всей паровой сети, а не только из объёма самого конденсатора: иначе он принимал бы лишь долю сети за такт.
	var/moved = nst_network_remove_gas(network1, GAS_STEAM, capacity)
	if(moved <= 0)
		return
	// Пар превращается в воду (другое вещество), моль в моль. Тепло уходит в океан: на выходе вода имеет температуру забортной воды.
	air2.adjust_gas_temp(GAS_LIQUID_WATER, moved, NSR_CONDENSER_OUT_TEMP)
	last_flow = moved / dt
	network2.update = 1

// ----------------------------------------------------------------------------
// ПИТАТЕЛЬНЫЙ НАСОС (этап 3б)
// ----------------------------------------------------------------------------

/// Питательный насос. Двухпортовое устройство на водяной ветке: с тыла (против dir) всасывает воду, вперёд (по dir) качает её
/// по водяной трубе к входному порту на сосуде. Стоит рядом с ядром (в радиусе NSR_PIPING_LINK_RANGE).
/// Подача падает с ростом давления в сосуде и доходит до нуля при NSR_FEED_PUMP_HEAD. Нужно электропитание: без него насос стоит.
/// Питание берётся из щитка зоны через стандартную деталь (uncreated_component_parts по умолчанию), блэкаут его останавливает.
/obj/machinery/atmospherics/binary/submarine_feed_pump
	name = "reactor feedwater pump"
	desc = "Pushes water through the pipe to the reactor vessel against the steam pressure. It needs electric power."
	// Временно: спрайт насоса из стока, окрашенный в синий. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#3f6f9f"
	level = ATOM_LEVEL_OVER_TILE
	// Подключается только к водяным трубам.
	connect_types = CONNECT_TYPE_WATER
	/// Метка реактора, в который качает насос. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	var/obj/machinery/submarine_reactor_core/core
	/// Заданная скорость насоса (уставка), 0-100%.
	var/speed = 0
	/// Фактическая скорость, 0-100%: идёт к уставке с разгоном и торможением, при потере питания выбегает. Подача берётся от неё.
	var/spin = 0
	/// Петля звука работы насоса (стоковый sound_player).
	var/datum/sound_token/sound_token
	/// Подача воды в напорную трубу за последний тик, моль/с.
	var/last_flow = 0
	/// Состояние для пульта: RUNNING, STOPPED, NO POWER, NOT PIPED, NO REACTOR, NO INLET, NO SUCTION, NO HEAD, VESSEL FULL, BURNT OUT.
	var/pump_state = "STOPPED"
	/// Нагрев мотора, 0-100. Растёт от сухого хода и работы против закрытой линии, иначе остывает. На NSR_PUMP_HEAT_MAX мотор сгорает.
	var/heat = 0
	/// TRUE, если мотор сгорел: насос не крутится, пока его не перемотают (NSR_PUMP_REPAIR_WIRE кусков провода, мотор должен остыть).
	var/burnt_out = FALSE
	/// Доля запрошенной воды, которой не хватило в последний тик, 0-1 (для расчёта нагрева от сухого хода).
	var/dryness = 0
	/// Когда мотор в следующий раз пожалуется вслух на перегрев.
	var/next_heat_message = 0
	/// Автоматика: если включена, уставкой скорости управляет регулятор, который держит уровень воды в сосуде. По умолчанию выключена.
	var/auto = FALSE
	/// Уровень воды в сосуде, который держит автоматика, %.
	var/auto_set = NSR_AUTO_PUMP_SET
	/// Интегральная часть регулятора, % скорости.
	var/auto_i = 0
	/// Потолок скорости для автоматики, % (опускается при недодаче воды и медленно возвращается).
	var/auto_cap = 100
	/// Что сейчас делает автоматика, для пульта (пусто, если всё в порядке).
	var/auto_text = ""
	/// Воздух в линии всасывания, % (0-100). Режет подачу (кавитация), насос воет. Прибавляется после сварки треснувшей трубы на линии и от сухого хода,
	/// убирается деаэратором и понемногу сам, пока насос качает воду (ревизия 81).
	var/air_pocket = 0
	/// Когда насос в следующий раз пожалуется вслух на воздух в линии.
	var/next_air_message = 0

/obj/machinery/atmospherics/binary/submarine_feed_pump/Initialize()
	. = ..()
	GLOB.submarine_feed_pumps += src
	// Всасывающая сторона большая: это запас конденсата, из него насос берёт воду.
	air1.volume = NSR_FEED_TANK_VOLUME

/obj/machinery/atmospherics/binary/submarine_feed_pump/Destroy()
	GLOB.submarine_feed_pumps -= src
	QDEL_NULL(sound_token)
	if(core)
		core.feed_pump = null
	core = null
	return ..()

/// Обороты насоса для пульта, об/мин.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/get_rpm()
	return round(spin / 100 * NSR_FEED_PUMP_RPM_MAX)

/// Что делает ротор насоса: для пульта.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/get_spin_text()
	if(burnt_out)
		return "SEIZED"
	if(spin <= 0)
		return "STOPPED"
	if(inoperable())
		return "COASTING DOWN"
	if(spin < speed - 0.5)
		return "SPINNING UP"
	if(spin > speed + 0.5)
		return "SPINNING DOWN"
	return "AT SPEED"

/// Гул насоса: петля звука с громкостью по оборотам. Выключается, когда насос встал.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/update_sound()
	if(spin < 3)
		if(sound_token)
			QDEL_NULL(sound_token)
		return
	var/volume = 6 + 16 * spin / 100
	if(!sound_token)
		playsound(src, NS_SND_PUMP_START, 30, TRUE)
		sound_token = GLOB.sound_player.PlayLoopingSound(src, "nsr_pump_\ref[src]", NS_SND_PUMP_LOOP, volume = volume, range = 6, falloff = 3, prefer_mute = TRUE)
	else
		sound_token.SetVolume(volume)

/obj/machinery/atmospherics/binary/submarine_feed_pump/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Насос закреплён на палубе: отвернуть его гаечным ключом нельзя.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] привинчен к палубе.")))
		return TRUE
	// Сгоревший мотор перематывают проводом, когда он остыл.
	if(isCoil(tool) && burnt_out)
		var/obj/item/stack/coil = tool
		if(heat > NSR_PUMP_REPAIR_COOL)
			to_chat(user, SPAN_WARNING(nsr_trf(user, "The motor of \the [src] is still too hot to touch. Let it cool down first.", "Мотор [src] ещё слишком горячий, трогать нельзя. Дайте ему остыть.")))
			return TRUE
		if(coil.get_amount() < NSR_PUMP_REPAIR_WIRE)
			to_chat(user, SPAN_WARNING(nsr_trf(user, "You need [NSR_PUMP_REPAIR_WIRE] pieces of cable to rewind the motor.", "Для перемотки мотора нужно кабеля: [NSR_PUMP_REPAIR_WIRE] шт.")))
			return TRUE
		user.nsr_visible(SPAN_NOTICE("\The [user] starts rewinding the burnt motor of \the [src]."), SPAN_NOTICE("[user] начинает перематывать сгоревший мотор [src]."))
		if(!NSR_DO_AFTER(user, 6 SECONDS, src) || !burnt_out || !coil.use(NSR_PUMP_REPAIR_WIRE))
			return TRUE
		burnt_out = FALSE
		heat = 0
		color = initial(color)
		user.nsr_visible(SPAN_NOTICE("\The [user] rewinds the motor of \the [src]."), SPAN_NOTICE("[user] перематывает мотор [src]."))
		playsound(src, NS_SND_BUILT, 50, TRUE)
		return TRUE
	return ..()

/// Мотор сгорел от перегрева: насос встаёт, уставка сбрасывается, чинится проводом после остывания.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/burn_out()
	burnt_out = TRUE
	speed = 0
	spin = 0
	auto = FALSE
	auto_i = 0
	auto_text = ""
	color = "#4a3a3a"
	nsr_visible(SPAN_DANGER("The motor of \the [src] burns out with a bang and a puff of smoke!"), SPAN_DANGER("Мотор [src] сгорает с хлопком и клубом дыма!"))
	playsound(src, NS_SND_TRIP, 70, TRUE)
	QDEL_NULL(sound_token)

/// Нагрев мотора за dt секунд по состоянию гидравлики: полный сухой ход нагревает быстро, работа против закрытой линии медленно,
/// небольшая недодача воды (до NSR_PUMP_DRY_DEADZONE) не греет вовсе. Обдув мотора остужает его всегда (NSR_PUMP_COOL).
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/update_heat(dt)
	var/load = spin / 100
	var/gain = 0
	switch(pump_state)
		if("NO SUCTION")
			gain = NSR_PUMP_HEAT_DRY * load
		if("RUNNING")
			gain = NSR_PUMP_HEAT_DRY * load * max(0, dryness - NSR_PUMP_DRY_DEADZONE) / (1 - NSR_PUMP_DRY_DEADZONE)
		if("NOT PIPED", "NO REACTOR", "NO INLET", "NO HEAD", "VESSEL FULL")
			gain = NSR_PUMP_HEAT_BLOCKED * load
	heat = clamp(heat + (gain - NSR_PUMP_COOL) * dt, 0, NSR_PUMP_HEAT_MAX)
	if(heat >= NSR_PUMP_HEAT_MAX)
		burn_out()
	else if(heat >= NSR_PUMP_HEAT_WARN && world.time >= next_heat_message)
		next_heat_message = world.time + 15 SECONDS
		nsr_visible(SPAN_WARNING("The motor of \the [src] whines and smells of hot varnish."), SPAN_WARNING("Мотор [src] воет и пахнет горячим лаком."))

/obj/machinery/atmospherics/binary/submarine_feed_pump/update_underlays()
	if(..())
		underlays.Cut()
		if(!isturf(loc))
			return
		nsr_add_water_underlay(node1, turn(dir, -180))
		nsr_add_water_underlay(node2, dir)

/obj/machinery/atmospherics/binary/submarine_feed_pump/hide(i)
	update_underlays()

/obj/machinery/atmospherics/binary/submarine_feed_pump/Process(wait)
	. = ..()
	last_flow = 0
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	if(burnt_out)
		// Сгоревший мотор стоит и остывает, пока его не перемотают.
		spin = 0
		last_flow = 0
		pump_state = "BURNT OUT"
		heat = max(0, heat - NSR_PUMP_COOL * dt)
		update_sound()
		return
	// Ротор идёт к уставке с разгоном и торможением. Без питания уставка считается нулевой: насос выбегает, но ещё какое-то время качает.
	var/powered = !inoperable()
	if(auto && powered)
		run_auto(dt)
	var/goal = powered ? speed : 0
	if(spin < goal)
		spin = min(goal, spin + NSR_FEED_PUMP_SPINUP * dt)
	else if(spin > goal)
		spin = max(goal, spin - NSR_FEED_PUMP_SPINDOWN * dt)
	if(spin < 0.5 && goal <= 0)
		spin = 0
	if(powered && spin > 0)
		use_power_oneoff(NSR_FEED_PUMP_POWER * spin / 100)
	pump_state = pump_water(dt)
	// Если питания нет и насос должен был работать, пульт показывает причину, даже пока ротор ещё крутится.
	if(!powered && speed > 0)
		pump_state = nsr_is_broken() ? "BROKEN" : "NO POWER"
	update_heat(dt)
	update_sound()
	if(air_pocket >= NSR_AIR_WARN && spin > 5 && world.time >= next_air_message)
		next_air_message = world.time + 15 SECONDS
		nsr_visible(SPAN_WARNING("\The [src] howls and rattles: there is air in the line."), SPAN_WARNING("[src] воет и дребезжит: в линии воздух."))

/// Почему автоматика не может сейчас качать воду (пустая строка, если может). Автоматика не даёт насосу крутиться вхолостую.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/auto_block_reason()
	if(!core || QDELETED(core) || core.is_dead())
		return "NO REACTOR"
	if(!core.feed_inlet)
		return "NO INLET"
	if(!network1 || !network2)
		return "NOT PIPED"
	if(core.steam_pressure >= NSR_FEED_PUMP_HEAD)
		return "NO HEAD"
	if(air1.get_gas(GAS_LIQUID_WATER) < NSR_AUTO_PUMP_MIN_WATER)
		return "NO WATER"
	return ""

/// Автоматика насоса: ПИ-регулятор держит уровень воды в сосуде на уставке auto_set, сам меняя скорость насоса (speed).
/// Не качает, если качать нечем или некуда (auto_block_reason), и не даёт насосу работать с недодачей воды выше мёртвой зоны:
/// потолок auto_cap опускается и медленно возвращается. Позже эту автоматику переведём в серверную (см. GDD), логика останется.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/run_auto(dt)
	auto_text = auto_block_reason()
	if(auto_text)
		auto_i = 0
		speed = 0
		return
	// Недодача воды выше мёртвой зоны: потолок скорости падает, пока приток не догонит насос.
	if(dryness > NSR_PUMP_DRY_DEADZONE)
		auto_cap = min(auto_cap, spin * (1 - dryness) / (1 - NSR_PUMP_DRY_DEADZONE))
	else
		auto_cap = min(100, auto_cap + 2 * dt)
	if(auto_cap < 99)
		auto_text = "LIMITED BY SUPPLY"
	var/error = auto_set - core.feed_level()
	auto_i = clamp(auto_i + NSR_AUTO_PUMP_KI * error * dt, 0, auto_cap)
	speed = clamp(auto_i + NSR_AUTO_PUMP_KP * error, 0, auto_cap)

/// Включает и выключает автоматику. При включении регулятор подхватывает текущую скорость без рывка, при выключении скорость остаётся как есть.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/toggle_auto(mob/user)
	if(burnt_out)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The pump motor is burnt out.", "Мотор насоса сгорел.")))
		return
	auto = !auto
	auto_i = speed
	auto_cap = 100
	auto_text = ""

/// Прибавить воздух в линию всасывания (число меньше нуля убавляет), % (ревизия 81). Остаётся в пределах 0-100.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/add_air(amount)
	air_pocket = clamp(air_pocket + amount, 0, 100)

/// Гидравлика насоса за dt секунд при текущих оборотах. Возвращает состояние для пульта.
/obj/machinery/atmospherics/binary/submarine_feed_pump/proc/pump_water(dt)
	dryness = 0
	if(spin <= 0)
		return "STOPPED"
	if(!network1 || !network2)
		return "NOT PIPED"
	if(!core || QDELETED(core) || core.is_dead())
		return "NO REACTOR"
	if(!core.feed_inlet)
		return "NO INLET"
	// Чем выше давление в сосуде, тем слабее подача.
	var/head_factor = clamp(1 - core.steam_pressure / NSR_FEED_PUMP_HEAD, 0, 1)
	if(head_factor <= 0)
		return "NO HEAD"
	var/available = air1.get_gas(GAS_LIQUID_WATER)
	if(available <= 0)
		// Совсем сухой ход: насос гоняет воздух, и воздуха в линии прибавляется на полной скорости (ревизия 81).
		add_air(NSR_AIR_DRY_RATE * (spin / 100) * dt)
		return "NO SUCTION"
	// Напорная труба не должна перегружаться: если сосуд не принимает воду, насос упирается в предел давления трубы.
	if(air2.return_pressure() >= NSR_FEED_LINE_MAX * NSR_KPA_PER_BAR)
		return "VESSEL FULL"
	var/wanted = (spin / 100) * NSR_FEED_PUMP_MAX * head_factor * dt
	// Воздушная пробка (ревизия 81): кавитация режет подачу. Мотор от неё не греется: греет только нехватка воды на всасе, поэтому сухой ход считается от урезанной подачи.
	var/target = wanted * (1 - air_pocket / 100 * NSR_AIR_CAV_MAX)
	var/moved = min(target, available)
	// Воды не хватает: чем меньше хватило, тем выше сухой ход.
	if(target > 0)
		dryness = clamp(1 - moved / target, 0, 1)
	// Недодача выше мёртвой зоны засасывает воздух; пока воды хватает, текущая вода понемногу уносит его сама.
	if(dryness > NSR_PUMP_DRY_DEADZONE)
		add_air(NSR_AIR_DRY_RATE * (spin / 100) * (dryness - NSR_PUMP_DRY_DEADZONE) / (1 - NSR_PUMP_DRY_DEADZONE) * dt)
	else if(moved > 0 && air_pocket > 0)
		add_air(-NSR_AIR_PURGE * (spin / 100) * dt)
	air1.adjust_gas(GAS_LIQUID_WATER, -moved)
	air2.adjust_gas_temp(GAS_LIQUID_WATER, moved, air1.temperature)
	last_flow = moved / dt
	network1.update = 1
	network2.update = 1
	return "RUNNING"

/// Входной порт питательной воды. Приварен к сосуду рядом с ядром (в радиусе NSR_PIPING_LINK_RANGE), смотрит (dir) на водяную трубу.
/// Принимает воду из напорной трубы и сливает её в сосуд. Сколько сосуд готов принять, столько и уходит.
/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet
	name = "reactor feedwater inlet"
	desc = "Where the feedwater pump line ends. From here the water goes into the steam generators, or into the reactor vessel if there are none."
	volume = NSR_FEED_INLET_VOLUME
	connect_types = CONNECT_TYPE_WATER
	// Временно: тёмно-голубой, чтобы отличать от парового порта и баков. Заменить своим спрайтом.
	color = "#2f8fb0"
	/// Метка реактора, в который сливается вода. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	var/obj/machinery/submarine_reactor_core/core

/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/update_underlays()
	..()	// стоковый бак ничего не возвращает: заменяем его тонкий патрубок толстой водяной трубой
	underlays.Cut()
	if(isturf(loc))
		nsr_add_water_underlay(node, dir)

/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/Destroy()
	if(core)
		core.feed_inlet = null
	core = null
	return ..()

/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Порт приварен к сосуду: отвернуть его, как обычный бак, нельзя.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is welded to the reactor vessel.", "[src] приварен к сосуду реактора.")))
		return TRUE
	return ..()

/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/Process(wait)
	. = ..()
	if(!core || QDELETED(core) || core.is_dead())
		return
	var/available = air_contents.get_gas(GAS_LIQUID_WATER)
	if(available <= 0)
		return
	var/added = core.add_water(available)
	if(added <= 0)
		return
	air_contents.adjust_gas(GAS_LIQUID_WATER, -added)
	if(network)
		network.update = 1

// ----------------------------------------------------------------------------
// ПУЛЬТ БЩУ
// ----------------------------------------------------------------------------

/obj/machinery/computer/submarine_reactor_console
	name = "reactor control panel"
	desc = "A heavy control panel with buttons for the control rods, the feedwater pump and the emergency SCRAM. The rods set how much steam the reactor makes, the pump keeps it supplied with water, and SCRAM drops every rod at once."
	machine_name = "reactor control panel"
	machine_desc = "Used to operate the submarine reactor: control rods, feedwater valve, steam valve and emergency SCRAM."
	// Спрайт временный: блок управления из стокового Бэя. Заменить на свой.
	icon = 'icons/obj/machines/power/antimatter.dmi'
	icon_state = "control_on"
	// Нажатия кнопок, а не стук по клавиатуре, и на пульт нельзя залезть как на компьютер.
	clicksound = "button"
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE
	// Пульт не собирается из деталей: для него нет платы-чертежа, а значит нет деталей «экран» и «клавиатура».
	// Без этой строки Бэй считает пульт сломанным или без экрана и не даёт с ним взаимодействовать
	// («It is missing a screen, making it hard to interact with»).
	construct_state = null
	// Питание (ревизия 79): пульт берёт его от канала оборудования щитка зоны. У пульта нет платы-чертежа, а без детали питания Бэй навсегда держит флаг NOPOWER,
	// поэтому деталь задана явно. Без питания окно не открывается, лампы и экран стола гаснут. Иммунитет остаётся только к «нет экрана» и «нет клавиатуры».
	uncreated_component_parts = list(/obj/item/stock_parts/power/apc)
	stat_immune = MACHINE_STAT_NOSCREEN | MACHINE_STAT_NOINPUT

	/// Метка реактора, которым управляет пульт. Должна совпадать с reactor_id ядра.
	var/reactor_id = "main"
	var/obj/machinery/submarine_reactor_core/reactor
	/// Выбранная вкладка пульта по игрокам (ckey -> id вкладки), ревизия 27.
	var/list/ui_tab
	/// Положение стрелки и дуги насоса в прошлый раз, когда окно обновлялось: от него шкала плавно доезжает до нового значения (SVG-анимация).
	var/last_pump_angle
	var/last_pump_fill

/obj/machinery/computer/submarine_reactor_console/Initialize()
	. = ..()
	GLOB.submarine_reactor_consoles += src

/obj/machinery/computer/submarine_reactor_console/Destroy()
	GLOB.submarine_reactor_consoles -= src
	reactor = null
	return ..()

/obj/machinery/computer/submarine_reactor_console/on_update_icon()
	// Не вызываем родителя: он рисует экран и клавиатуру компьютера, которых у пульта нет.
	ClearOverlays()
	icon_state = is_powered() ? "control_on" : "control"

/// Щелчок рукой по обесточенному пульту: короткое сообщение вместо молчания (стоковая проверка питания просто не пускает в окно).
/obj/machinery/computer/submarine_reactor_console/physical_attack_hand(mob/user)
	if(!is_powered())
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The panel is dark: it is not receiving power.", "Пульт тёмный: на него не подаётся питание.")))
		return TRUE
	return FALSE

/obj/machinery/computer/submarine_reactor_console/proc/get_reactor()
	if(reactor && !QDELETED(reactor))
		return reactor
	reactor = null
	for(var/obj/machinery/submarine_reactor_core/R in GLOB.submarine_reactors)
		if(R.reactor_id == reactor_id)
			reactor = R
			break
	return reactor

/obj/machinery/computer/submarine_reactor_console/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/// Цвет шкалы по порогам: good ниже warn, average от warn, bad от crit.
/obj/machinery/computer/submarine_reactor_console/proc/level_class(value, warn, crit)
	if(value >= crit)
		return "bad"
	if(value >= warn)
		return "average"
	return "good"

/// Данные для окна NanoUI. Шаблон: nano/templates/submarine_reactor_panel.tmpl.
/// Вкладки пульта (ревизия 27): выбранная игроком и список для шапки со знаком тревоги: «!» плитка вкладки горит жёлтым, «!!» красным.
/obj/machinery/computer/submarine_reactor_console/proc/add_tab_data(mob/user, obj/machinery/submarine_reactor_core/R, list/data)
	var/list/ids = list()
	for(var/id in nsr_tab_ids)
		if(id == "primary" && !R.two_circuit)
			continue
		ids += id
	var/current = ui_tab ? ui_tab["[user.ckey]"] : null
	if(!(current in ids))
		current = "summary"
	var/list/names = list(
		"summary" = nsr_tr("Overview", "Сводка"),
		"reactor" = nsr_tr("Rods and power", "Стержни и мощность"),
		"fuel" = nsr_tr("Fuel", "Топливо"),
		"primary" = nsr_tr("Primary circuit", "Первый контур"),
		"steam" = R.two_circuit ? nsr_tr("Secondary circuit", "Второй контур") : nsr_tr("Steam and feed", "Пар и питание"),
		"help" = nsr_tr("Help", "Справка"))
	var/list/alerts = list()
	var/overall = 0
	for(var/id in ids)
		var/level = 0
		for(var/tile in nsr_tab_alarms[id])
			level = max(level, R.annunciator.levels[tile] || 0)
		alerts[id] = level
		overall = max(overall, level)
	alerts["summary"] = overall
	var/list/tab_list = list()
	for(var/id in ids)
		var/level = alerts[id]
		tab_list += list(list("id" = id, "label" = "[level >= 2 ? "!! " : (level == 1 ? "! " : "")][names[id]]"))
	data["tab"] = current
	data["tabs"] = tab_list

/obj/machinery/computer/submarine_reactor_console/proc/build_ui_data(mob/user)
	var/list/data = list()
	var/obj/machinery/submarine_reactor_core/R = get_reactor()
	data["linked"] = !!R
	data["reactorId"] = reactor_id
	if(!R)
		return data
	add_tab_data(user, R, data)
	data["dead"] = R.is_dead()
	data["status"] = nsr_ru(R.get_status_text())
	data["statusClass"] = R.get_status_class()
	data["alarmLevel"] = R.alarm_level
	data["alarmMuted"] = R.alarm_mute_level > 0
	data["alarmUnacked"] = R.has_unacked_alarm()
	data["alarmTiles"] = R.annunciator.ui_tiles()
	data["buzz"] = R.annunciator.fault_buzz
	data["damage"] = round(R.core_damage, 0.1)
	data["damageClass"] = (R.core_damage >= NSR_DAMAGE_CRIT) ? "bad" : ((R.core_damage >= NSR_DAMAGE_WARN) ? "average" : "good")
	data["leaking"] = R.leaking
	// Ревизия 77: разрушенные и ждущие сборки машины
	var/wreck_text = nsr_wreck_text()
	data["wreckCount"] = length(GLOB.submarine_wrecks)
	data["wreckText"] = wreck_text
	var/pipes_total = 0
	var/pipes_cracked = 0
	var/pipes_broken = 0
	for(var/obj/structure/submarine_primary_pipe/pipe in R.primary_pipes())
		pipes_total++
		if(pipe.leak_stage == 1)
			pipes_cracked++
		else if(pipe.leak_stage == 2)
			pipes_broken++
	data["pipeTotal"] = pipes_total
	data["pipeCracked"] = pipes_cracked
	data["pipeBroken"] = pipes_broken
	data["burstPressure"] = round(R.vessel_burst_pressure())
	data["temp"] = round(R.core_temperature)
	data["decay"] = round(R.decay_heat * 100, 0.1)
	data["decayMax"] = NSR_DECAY_FRACTION * 100
	data["xenon"] = round(R.xenon * 100)
	data["iodine"] = round(R.iodine * 100)
	data["xenonPenalty"] = round(R.xenon_penalty, 0.1)
	data["xenonClass"] = level_class(R.xenon_penalty, NSR_XENON_WARN, NSR_XENON_CRIT)
	var/list/fuel_rows = list()
	for(var/i in 1 to NSR_FUEL_SLOTS)
		var/obj/machinery/slot_part = R.fuel_part_of_slot(i)
		var/part_name = R.fuel_slot_label(i)
		var/part_open = slot_part ? R.part_open(slot_part) : FALSE
		var/obj/item/submarine_fuel_element/E = R.fuel_elements[i]
		if(!E)
			fuel_rows += list(list("slot" = i, "part" = part_name, "open" = part_open, "name" = nsr_tr("empty", "пусто"), "burn" = 100, "burnClass" = "bad", "output" = 0, "empty" = TRUE))
			continue
		fuel_rows += list(list("slot" = i, "part" = part_name, "open" = part_open, "name" = nsr_ru(E.fuel_name()), "burn" = round(E.burnup, 0.1), "burnClass" = level_class(E.burnup, NSR_FUEL_WARN, NSR_FUEL_CRIT), "output" = round(E.fuel_output() * 100), "empty" = FALSE))
	data["fuel"] = fuel_rows
	data["fuelPower"] = round(R.fuel_power * 100)
	data["fuelResponse"] = round(R.fuel_response * 100)
	var/now_left = R.fuel_minutes_left(R.react_rods)
	var/full_left = R.fuel_minutes_left(1)
	data["fuelNow"] = isnull(now_left) ? null : round(now_left, 0.1)
	data["fuelFull"] = isnull(full_left) ? null : round(full_left, 0.1)
	var/swap_block = R.fuel_swap_block_reason()
	data["fuelSwap"] = R.count_open_casings() ? (swap_block ? swap_block : nsr_tr("Ready. Every part of the reactor has its own fuel channel (see the list above). Click an open part: a fuel element goes into its channel, a crowbar pries it out, a rod replaces a control rod.", "Можно. У каждой части реактора свой канал ТВЭЛа (см. список выше). Кликайте по открытой части: ТВЭЛ встаёт в её канал, ломом достаётся, стержень заменяет стержень СУЗ.")) : nsr_tr("The channels are behind the armour plates: unbolt the plate of the part whose channel you want to change with a wrench.", "Каналы за бронеплитами: отверните гаечным ключом плиту той части, чей канал хотите сменить.")
	data["tempMax"] = NSR_MELTDOWN_TEMP
	data["tempClass"] = level_class(R.core_temperature, NSR_TEMP_WARN, NSR_TEMP_CRIT)
	data["pressure"] = round(R.steam_pressure, 0.1)
	data["pressureMax"] = NSR_PRESSURE_BURST
	data["pressureClass"] = level_class(R.steam_pressure, NSR_PRESSURE_WARN, NSR_PRESSURE_CRIT)
	// В режиме двух контуров это самый низкий уровень воды среди парогенераторов.
	var/water_level = R.feed_level()
	data["coolant"] = round(water_level, 0.1)
	// У воды всё наоборот: чем её меньше, тем хуже.
	data["coolantClass"] = "good"
	if(water_level < NSR_COOLANT_CRIT)
		data["coolantClass"] = "bad"
	else if(water_level < NSR_COOLANT_WARN)
		data["coolantClass"] = "average"
	data["rods"] = round(R.rods_pos, 0.1)
	var/list/rod_list = list()
	for(var/i in 1 to NSR_ROD_COUNT)
		rod_list += list(list("n" = i, "pos" = round(R.rod_pos[i], 0.1), "target" = round(R.rod_target[i], 0.1), "moving" = abs(R.rod_pos[i] - R.rod_target[i]) >= 0.5, "locked" = R.scrammed, "wear" = round(R.rod_wear[i]), "wearCls" = R.rod_wear_class(i), "seized" = R.rod_seized(i), "mat" = R.rod_material_name(i)))
	data["rodList"] = rod_list
	data["rodsTarget"] = round(R.rods_target, 0.1)
	data["rodsMoving"] = abs(R.rods_pos - R.rods_target) >= 0.5
	data["feedwater"] = R.feedwater_valve
	data["steamValve"] = R.steam_valve
	data["steamFlow"] = round(R.steam_flow, 0.1)
	data["hasPort"] = R.two_circuit || !!R.steam_port
	data["hasPump"] = !!R.feed_pump
	if(R.feed_pump)
		var/obj/machinery/atmospherics/binary/submarine_feed_pump/pump = R.feed_pump
		data["pumpSpeed"] = round(pump.speed, 0.1)
		data["pumpAuto"] = pump.auto
		data["pumpAutoSet"] = pump.auto_set
		data["pumpAutoText"] = nsr_ru(pump.auto_text)
		data["pumpHeat"] = round(pump.heat)
		data["pumpHeatClass"] = (pump.heat >= NSR_PUMP_HEAT_WARN) ? "bad" : ((pump.heat >= NSR_PUMP_HEAT_WARN / 2) ? "average" : "good")
		data["pumpBurnt"] = pump.burnt_out
		data["pumpRpm"] = pump.get_rpm()
		data["pumpRpmMax"] = NSR_FEED_PUMP_RPM_MAX
		data["pumpSpin"] = nsr_ru(pump.get_spin_text())
		data["pumpAngle"] = nsr_gauge_angle(pump.spin / 100)
		data["pumpAnglePrev"] = isnull(last_pump_angle) ? data["pumpAngle"] : last_pump_angle
		last_pump_angle = data["pumpAngle"]
		data["pumpTargetAngle"] = nsr_gauge_angle(pump.speed / 100)
		data["pumpFillLen"] = nsr_gauge_len(pump.spin / 100)
		data["pumpFillPrev"] = isnull(last_pump_fill) ? data["pumpFillLen"] : last_pump_fill
		last_pump_fill = data["pumpFillLen"]
		data["pumpState"] = nsr_ru(pump.pump_state)
		data["pumpClass"] = (pump.pump_state == "RUNNING") ? "good" : ((pump.pump_state == "STOPPED") ? "average" : "bad")
		data["pumpFlow"] = round(pump.last_flow, 0.1)
		data["feedPressure"] = round(pump.air2.return_pressure() / NSR_KPA_PER_BAR, 0.1)
		data["pumpAir"] = round(pump.air_pocket)
		data["pumpAirClass"] = (pump.air_pocket >= NSR_AIR_WARN) ? "bad" : ((pump.air_pocket >= 10) ? "average" : "good")
		var/obj/machinery/submarine_deaerator/deaer_unit = nsr_find_deaerator(pump)
		data["hasDeaer"] = !!deaer_unit
		if(deaer_unit)
			var/deaer_state = deaer_unit.get_state_text()
			data["deaerOn"] = deaer_unit.on
			data["deaerText"] = nsr_ru(deaer_state)
			data["deaerClass"] = (deaer_state == "VENTING AIR" || deaer_state == "STANDBY") ? "good" : ((deaer_state == "OFF") ? "average" : "bad")
	// Два контура (ревизия 14).
	data["twoCircuit"] = R.two_circuit
	if(R.two_circuit)
		data["primaryPressure"] = round(R.primary_pressure, 0.1)
		data["primaryBurst"] = NSR_PRIMARY_BURST
		data["primaryBurstNow"] = round(R.vessel_burst_pressure())
		data["primaryFlow"] = round(R.primary_flow() * 100)
		data["coolEff"] = round(R.cooling_eff * 100)
		data["voiding"] = R.cooling_eff < 0.98
		data["hasPzr"] = !!R.pressurizer
		var/hot = (R.rods_pos > 0 || R.core_temperature > NSR_BOIL_TEMP)
		var/pressure_class = "good"
		var/pzr_class = "good"
		if(R.pressurizer)
			var/pzr_now = R.pzr_level()
			if(R.primary_pressure >= NSR_PRIMARY_CRIT_HIGH || (hot && R.primary_pressure <= NSR_PRIMARY_CRIT_LOW))
				pressure_class = "bad"
			else if(R.primary_pressure >= NSR_PRIMARY_WARN_HIGH || (hot && R.primary_pressure <= NSR_PRIMARY_WARN_LOW))
				pressure_class = "average"
			if(pzr_now >= NSR_PZR_LEVEL_CRIT_HIGH || (hot && pzr_now <= NSR_PZR_LEVEL_CRIT_LOW))
				pzr_class = "bad"
			else if(pzr_now >= NSR_PZR_LEVEL_WARN_HIGH || (hot && pzr_now <= NSR_PZR_LEVEL_WARN_LOW))
				pzr_class = "average"
			var/obj/machinery/submarine_pressurizer/pz = R.pressurizer
			data["pzrLevel"] = round(pzr_now, 0.1)
			data["pzrLevelClass"] = pzr_class
			data["pzrSolid"] = R.pzr_level_raw() >= NSR_PZR_SOLID_LEVEL
			data["pzrHeater"] = round(pz.heater)
			data["pzrHeating"] = round(pz.heating * 100)
			data["pzrHeaterText"] = nsr_ru(pz.get_heater_text())
			data["pzrHeaterClass"] = (pz.get_heater_text() in list("NO POWER", "UNCOVERED", "BROKEN")) ? "bad" : "good"
			data["pzrSpray"] = round(pz.spray)
			data["pzrAuto"] = pz.auto
			data["pzrSet"] = pz.setpoint
			data["pzrRelief"] = nsr_ru(pz.get_relief_text())
			data["pzrReliefClass"] = pz.relief_open ? "bad" : (pz.block_closed ? "average" : "good")
			data["pzrReliefManual"] = pz.relief_manual
			data["pzrReliefStuck"] = pz.relief_stuck
			data["pzrUnstickSec"] = (pz.relief_stuck && pz.relief_free_at) ? max(0, round((pz.relief_free_at - world.time) / 10)) : 0
			data["pzrBlock"] = pz.block_closed
		data["primaryPressureClass"] = pressure_class
		data["inventory"] = round(R.primary_inventory, 0.1)
		data["hasMakeup"] = !!R.makeup_pump
		if(R.makeup_pump)
			var/obj/machinery/submarine_makeup_pump/mk = R.makeup_pump
			data["mkSetting"] = round(mk.setting)
			data["mkState"] = nsr_ru(mk.get_state_text())
			var/mk_state = mk.get_state_text()
			data["mkClass"] = (mk_state == "NO POWER" || mk_state == "TANK EMPTY" || mk_state == "LINE BURST" || mk_state == "BROKEN") ? "bad" : "good"
			data["mkAuto"] = mk.auto
			data["mkAutoSet"] = mk.auto_set
			data["mkAutoText"] = nsr_ru(mk.auto_text)
			// Технический бак и забортный приёмник (ревизия 74)
			var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/wt = nsr_find_water_tank(mk.reactor_id)
			data["hasTank"] = !!wt
			if(wt)
				var/tank_pct = round(wt.level_pct())
				data["tankPct"] = tank_pct
				data["tankClass"] = (tank_pct < NSR_TANK_CRIT) ? "bad" : ((tank_pct < NSR_TANK_WARN) ? "average" : "good")
				var/obj/machinery/submarine_sea_intake/si
				for(var/obj/machinery/submarine_sea_intake/I in GLOB.submarine_sea_intakes)
					if(I.reactor_id == mk.reactor_id && !QDELETED(I))
						si = I
						break
				data["hasIntake"] = !!si
				if(si)
					var/intake_state = si.get_state_text()
					data["intakeState"] = nsr_ru(intake_state)
					data["intakeClass"] = (intake_state == "FILLING" || intake_state == "TANK FULL") ? "good" : ((intake_state == "CLOSED") ? "average" : "bad")
					data["filterClog"] = si.cartridge ? round(si.cartridge.clog) : 100
		data["hasPrimaryPump"] = !!R.primary_pump
		if(R.primary_pump)
			var/obj/machinery/submarine_primary_pump/pp = R.primary_pump
			data["ppSpeed"] = round(pp.speed)
			data["ppSpin"] = round(pp.spin)
			data["ppRpm"] = pp.get_rpm()
			data["ppRpmMax"] = NSR_PRIMARY_PUMP_RPM_MAX
			data["ppState"] = nsr_ru(pp.get_state_text())
			data["ppClass"] = (pp.get_state_text() in list("AT SPEED", "SPINNING UP", "SPINNING DOWN")) ? "good" : "bad"
			data["ppWear"] = round(pp.wear)
			data["ppWearClass"] = pp.seized ? "bad" : ((pp.wear >= NSR_PPUMP_WEAR_WARN) ? "average" : "good")
			data["ppSeized"] = pp.seized
		var/list/sg_list = list()
		var/sg_index = 0
		for(var/obj/machinery/submarine_steam_generator/G in R.steam_gens)
			sg_index++
			var/level_class = "good"
			if(G.coolant_level < NSR_COOLANT_CRIT)
				level_class = "bad"
			else if(G.coolant_level < NSR_COOLANT_WARN)
				level_class = "average"
			var/state_text = G.get_state_text()
			sg_list += list(list("n" = sg_index, "level" = round(G.coolant_level, 0.1), "levelClass" = level_class, "flow" = round(G.steam_flow, 0.1), "heat" = round(G.heat_transfer, 0.1), "pressure" = round(G.steam_pressure, 0.1), "state" = nsr_ru(state_text), "stateClass" = (state_text == "RUPTURED" || state_text == "DRY" || state_text == "NO STEAM PORT") ? "bad" : ((state_text == "LOW WATER" || state_text == "VALVE CLOSED") ? "average" : "good"), "valveClosed" = G.steam_valve_closed, "ruptured" = G.ruptured, "tube" = nsr_ru(G.get_tube_text()), "tubeLeaking" = G.tube_leak, "tubeClass" = G.tube_leak ? "bad" : ((G.tube_damage >= NSR_TUBE_WARN) ? "average" : "good"), "tubeDamage" = round(G.tube_damage), "leakRate" = round(G.leak_rate, 0.01), "plugged" = round(G.tubes_plugged), "contam" = round(G.contamination), "blowdown" = G.is_blowing_down()))
		data["sgList"] = sg_list
		data["loopContam"] = round(R.loop_contamination)
	data["scrammed"] = R.scrammed
	data["scramReason"] = nsr_ru(R.scram_reason)
	data["boost"] = R.boost
	data["boostMult"] = round(R.boost_mult, 0.01)
	data["boostBlock"] = nsr_ru(R.boost_block_reason())
	data["rodsAuto"] = R.auto_rods
	data["rodsAutoSet"] = R.auto_rods_set
	data["rodsAutoText"] = nsr_ru(R.auto_rods_text)
	data["rodsAutoMin"] = NSR_AUTO_RODS_SET_MIN
	data["rodsAutoMax"] = NSR_AUTO_RODS_SET_MAX
	data["makeupAutoMin"] = NSR_AUTO_MAKEUP_SET_MIN
	data["makeupAutoMax"] = NSR_AUTO_MAKEUP_SET_MAX
	data["automationAvailable"] = R.automation_available()
	data["rpsEnabled"] = R.rps_enabled
	data["rpsTripped"] = R.rps_tripped
	var/rps_now = ""
	if(R.rps_enabled && R.automation_available())
		rps_now = R.rps_condition()
	data["rpsCondition"] = nsr_ru(rps_now)
	data["casingsOpen"] = R.count_open_casings()
	data["casingsTotal"] = R.count_casings()
	return data

/obj/machinery/computer/submarine_reactor_console/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data(user)
	// Обновляет окно, если оно уже открыто. Если окна нет, возвращает null.
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, nsr_tr("submarine_reactor_panel_en.tmpl", "submarine_reactor_panel.tmpl"), nsr_tr("Reactor control panel", "Пульт реактора"), 540, 960)
		ui.set_initial_data(data)
		ui.open()
		// Окно само обновляется каждый тик подсистемы NanoUI, пока открыто.
		ui.set_auto_update(1)

/obj/machinery/computer/submarine_reactor_console/OnTopic(mob/user, href_list, datum/topic_state/state)
	var/action = href_list["action"]
	nsr_lang_for(user)

	if(action == "lang")
		// Язык игрока: шаблон другой, поэтому окно закрываем и открываем заново.
		nsr_lang_toggle(user)
		SSnano.close_user_uis(user, src, "main")
		ui_interact(user)
		return TOPIC_HANDLED

	if(action == "tab")
		var/tab_id = href_list["tab"]
		if(tab_id in nsr_tab_ids)
			if(!ui_tab)
				ui_tab = list()
			ui_tab["[user.ckey]"] = tab_id
		return TOPIC_REFRESH

	if(action == "rescan")
		reactor = null
		var/obj/machinery/submarine_reactor_core/found = get_reactor()
		if(found)
			var/section_count = found.find_sections()
			var/gen_count = found.find_steam_gens()
			var/port_text = gen_count ? nsr_tr("[gen_count] steam generator(s), two-circuit mode", "парогенераторов: [gen_count], режим двух контуров") : (found.find_steam_port() ? nsr_tr("steam port connected", "паровой порт подключён") : nsr_tr("no steam port (sealed test vessel)", "нет парового порта (герметичный испытательный сосуд)"))
			var/pump_text = found.find_feed_pump() ? nsr_tr("feedwater pump connected", "питательный насос подключён") : nsr_tr("no feedwater pump (free water valve)", "нет питательного насоса (свободный клапан воды)")
			var/inlet_text = found.find_feed_inlet() ? nsr_tr("feedwater inlet connected", "вход питательной воды подключён") : nsr_tr("no feedwater inlet", "нет входа питательной воды")
			var/primary_text = found.find_primary_pump() ? nsr_tr(", main coolant pump connected", ", главный циркуляционный насос подключён") : (gen_count ? nsr_tr(", no main coolant pump (natural circulation only)", ", нет главного насоса (только естественная циркуляция)") : "")
			if(gen_count)
				primary_text += found.find_pressurizer() ? nsr_tr(", pressurizer connected", ", компенсатор давления подключён") : nsr_tr(", no pressurizer (primary pressure fixed)", ", нет компенсатора (давление первого контура фиксировано)")
				primary_text += found.find_makeup_pump() ? nsr_tr(", makeup pump connected", ", насос подпитки подключён") : nsr_tr(", no makeup pump", ", нет насоса подпитки")
			to_chat(user, SPAN_NOTICE(nsr_tr("Linked to reactor unit '[found.reactor_id]', [section_count] hull section(s) detected, plus the core, [port_text], [pump_text], [inlet_text][primary_text].", "Связь с реактором '[found.reactor_id]': корпусных секций найдено [section_count], плюс ядро, [port_text], [pump_text], [inlet_text][primary_text].")))
		else
			to_chat(user, SPAN_WARNING(nsr_tr("No reactor unit '[reactor_id]' found.", "Реактор '[reactor_id]' не найден.")))
		return TOPIC_REFRESH

	var/obj/machinery/submarine_reactor_core/R = get_reactor()
	if(!R)
		to_chat(user, SPAN_WARNING(nsr_tr("No link to a reactor unit.", "Нет связи с реактором.")))
		return TOPIC_HANDLED
	// Ревизия 75 (решение автора): сломанным управлять нельзя, целым можно. Потерянный сосуд лишает стержней, SCRAM, автоматики и арматуры на нём,
	// а насосы, компенсатор давления и подпитка, пока целы, слушаются пульта.
	if(R.is_dead() && (action in nsr_vessel_actions))
		to_chat(user, SPAN_WARNING(nsr_tr("The reactor vessel is lost: the rods, SCRAM and the valves on it cannot be worked. The pumps and the pressurizer that are still intact can.", "Сосуд реактора потерян: стержни, SCRAM и арматура на нём недоступны. Целые насосы и компенсатор давления управляются.")))
		return TOPIC_REFRESH

	switch(action)
		if("rods_move")
			var/rods_amount = text2num(href_list["amount"])
			// Ревизия 70: шаги теперь и дробные (0.1), поэтому не список, а диапазон.
			if(!isnum(rods_amount) || rods_amount == 0 || abs(rods_amount) > 10)
				return TOPIC_HANDLED
			R.act_rods_move(user, rods_amount)
		if("rods_set", "rod_set")
			var/set_index = (action == "rod_set") ? text2num(href_list["rod"]) : 0
			if(isnull(set_index) || set_index < 0 || set_index > NSR_ROD_COUNT || round(set_index) != set_index)
				return TOPIC_HANDLED
			var/set_value = input(user, nsr_tr("Rod target, % (decimals allowed, e.g. 64.2):", "Цель стержней, % (можно дробное, например 64.2):"), nsr_tr("Control rods", "Стержни СУЗ"), round(set_index ? R.rod_target[set_index] : R.rods_target, 0.1)) as null|num
			if(isnull(set_value) || QDELETED(user) || user.incapacitated() || QDELETED(R))
				return TOPIC_HANDLED
			R.act_rods_set(user, set_index, set_value)
		if("rod_move")
			var/rod = text2num(href_list["rod"])
			var/rod_amount = text2num(href_list["amount"])
			if(isnull(rod) || !isnum(rod_amount) || rod_amount == 0 || abs(rod_amount) > 10)
				return TOPIC_HANDLED
			if(R.scrammed)
				to_chat(user, SPAN_WARNING(nsr_tr("The control rods are locked by SCRAM. Reset it first.", "Стержни СУЗ заперты SCRAM. Сначала сбросьте его.")))
			else if(R.auto_rods)
				to_chat(user, SPAN_WARNING(nsr_tr("The rod automation is on. Switch it off to move the rods by hand.", "Включена автоматика стержней. Выключите её, чтобы двигать стержни вручную.")))
			else
				R.adjust_rod(rod, rod_amount)
		if("pump_move")
			R.act_feed_pump(user, text2num(href_list["amount"]))
		if("ppump_move")
			R.act_primary_pump(user, text2num(href_list["amount"]))
		if("pzr_heater", "pzr_spray")
			R.act_pzr_manual(user, action == "pzr_heater" ? "heater" : "spray", text2num(href_list["amount"]))
		if("pzr_auto")
			R.act_pzr_auto(user)
		if("pzr_set")
			R.act_pzr_set(user, text2num(href_list["amount"]))
		if("pzr_relief")
			R.act_pzr_relief(user)
		if("pzr_block")
			R.act_pzr_block(user)
		if("makeup_move")
			R.act_makeup_move(user, text2num(href_list["amount"]))
		if("makeup_stop")
			R.act_makeup_stop(user)
		if("makeup_auto")
			R.act_makeup_auto(user)
		if("makeup_auto_set")
			R.act_makeup_set(user, text2num(href_list["amount"]))
		if("boost_toggle")
			R.toggle_boost(user)
		if("rods_auto")
			R.toggle_auto_rods(user)
		if("rods_auto_set")
			R.act_rods_auto_set(user, text2num(href_list["amount"]))
		if("rps_toggle")
			R.act_rps_toggle(user)
		if("pump_auto")
			R.act_feed_auto(user)
		if("deaer_toggle")
			var/obj/machinery/submarine_deaerator/deaer_target = R.feed_pump ? nsr_find_deaerator(R.feed_pump) : null
			if(deaer_target)
				deaer_target.act_toggle(user)
		if("pump_auto_set")
			R.act_feed_set(user, text2num(href_list["amount"]))
		if("feed_up", "feed_down")
			if(R.two_circuit)
				to_chat(user, SPAN_WARNING(nsr_tr("The steam generators are fed by the pump, not by a valve.", "Парогенераторы питает насос, а не клапан.")))
			else if(R.feed_pump)
				to_chat(user, SPAN_WARNING(nsr_tr("The vessel is fed by the pump, not by the valve.", "Сосуд питает насос, а не клапан.")))
			else
				R.adjust_feedwater(action == "feed_up" ? NSR_VALVE_STEP : -NSR_VALVE_STEP)
		if("steam_up", "steam_down")
			if(R.steam_port || R.two_circuit)
				to_chat(user, SPAN_WARNING(nsr_tr("The steam line is controlled by the valves on the pipes, not from this panel.", "Паровой линией управляют клапаны на трубах, а не эта панель.")))
			else
				R.adjust_steam_valve(action == "steam_up" ? NSR_VALVE_STEP : -NSR_VALVE_STEP)
		if("alarm_mute")
			R.act_alarm_mute(user)
		if("sg_valve")
			R.act_sg_valve(user, text2num(href_list["n"]))
		if("scram")
			R.scram()
		if("reset")
			R.act_reset_scram(user)
	return TOPIC_REFRESH
