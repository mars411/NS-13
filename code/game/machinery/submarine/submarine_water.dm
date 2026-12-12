/*
	NS-13: технический бак воды, забортный приёмник и фильтр (ревизия 74).
	Подробности и проверка: README.md в этой же папке, GDD §5.2 (откуда берётся вода).

	КАК ЭТО РАБОТАЕТ
	- Контур реактора закрытый. Воду для него хранит технический бак (/obj/machinery/submarine_water_tank): насос подпитки
	  (submarine_pressurizer.dm) берёт воду из бака и закачивает в первичный контур, а при сливе (отрицательная уставка) возвращает её в бак.
	  Если бака на карте нет, насос подпитки работает как раньше, без предела (так старые карты не ломаются).
	- Воду теряет только контур: течь сосуда и труб, предохранительный клапан компенсатора. Всё это забирает воду у реактора, а подпитка
	  берёт её из бака. Пустой бак значит, что подпитывать нечем (насос пишет TANK EMPTY).
	- Забортный приёмник (/obj/machinery/submarine_sea_intake) пополняет бак океанской водой через фильтр. Ему нужно электричество от щитка
	  и открытый клапан. Он как поплавок: качает, только пока в баке есть место. Морскую воду в контур напрямую не пускаем (она портит контур
	  и это дыра в корпусе), поэтому в бак идёт только фильтрованная вода.
	- Фильтр (/obj/item/submarine_filter) засоряется: каждые NSR_FILTER_CLOG_PER_UNIT процентов за единицу прокачанной воды. Чем он грязнее,
	  тем медленнее идёт вода; засорённый на 100% (или без фильтра) не пускает воду совсем. Менять фильтр можно только при закрытом клапане
	  (монтировка снимает, фильтр руками вставляется). Запасные фильтры лежат в ящике рядом с приёмником. Продувка гаечным ключом (вода из бака
	  гонится обратно в океан, NSR_BACKWASH_COST единиц) снимает половину засорения, но каждая продувка оставляет фильтру необратимую долю
	  грязи (NSR_FILTER_RESIDUE), поэтому без замены фильтра не обойтись.
	- Приёмник можно повредить: взрыв рядом (ex_act), а потом и левиафан (вызов damage_intake). Повреждённый приёмник не качает, а если клапан
	  открыт, подливает забортную воду на пол. Клапан закрывают рукой; чинят сваркой, тоже при закрытом клапане.
	- Бак и приёмник привязаны к реактору меткой reactor_id (как насос подпитки).
	- Ревизия 76 (просьба автора: бак физичный, с настоящей водой, и трубы к машинам): бак это настоящий бак на водяной линии (atmos unary tank), вода в нём вещество Water
	  (GAS_LIQUID_WATER) в газовой смеси, 1 единица = NSR_MOLES_PER_PERCENT моль. От бака идут водяные трубы (/obj/machinery/atmospherics/pipe/simple/visible/submarine_water, тройник manifold/visible/submarine_water)
	  к забортному приёмнику и к насосу подпитки; обе машины подключены скрытым фланцем (/obj/machinery/atmospherics/unary/tank/submarine_water_port) на своей клетке. Разрезали трубу,
	  и машина видит только воду своего куска; лопнула труба, и вода вытекает на пол лужей. Газоанализатор на приёмнике и на насосе показывает воду.
*/

GLOBAL_LIST_EMPTY(submarine_water_tanks)
GLOBAL_LIST_EMPTY(submarine_sea_intakes)

/// Технический бак с этой меткой реактора или null, если на карте его нет.
/proc/nsr_find_water_tank(reactor_id)
	for(var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T in GLOB.submarine_water_tanks)
		if(T.reactor_id == reactor_id && !QDELETED(T))
			return T
	return null

// ----------------------------------------------------------------------------
// ВОДА В СЕТИ (ревизия 76)
// Вода живёт в газовых смесях сети (бак, трубы, фланцы) как вещество Water. Забирают и добавляют воду сразу ко всей сети, пропорционально объёмам смесей:
// давление остаётся выровненным, а сеть без бака (трубу перерезали) видит только свою воду.
// ----------------------------------------------------------------------------

/// Моль воды во всей сети, к которой подключён узел U.
/proc/nsr_net_water_moles(obj/machinery/atmospherics/unary/U)
	if(!U || !U.air_contents)
		return 0
	if(!U.network)
		return U.air_contents.get_gas(GAS_LIQUID_WATER)
	. = 0
	for(var/datum/gas_mixture/G in U.network.gases)
		. += G.get_gas(GAS_LIQUID_WATER)

/// То же в единицах воды (1 единица это 1% запаса первичного контура).
/proc/nsr_net_water_units(obj/machinery/atmospherics/unary/U)
	return nsr_net_water_moles(U) / NSR_MOLES_PER_PERCENT

/// Забрать из сети до moles моль воды. Возвращает, сколько забрано.
/proc/nsr_net_draw_water(obj/machinery/atmospherics/unary/U, moles)
	if(!U || moles <= 0)
		return 0
	var/total = nsr_net_water_moles(U)
	if(total <= 0)
		return 0
	var/got = min(moles, total)
	if(!U.network)
		U.air_contents.adjust_gas(GAS_LIQUID_WATER, -got)
		return got
	var/ratio = got / total
	for(var/datum/gas_mixture/G in U.network.gases)
		var/have = G.get_gas(GAS_LIQUID_WATER)
		if(have > 0)
			G.adjust_gas(GAS_LIQUID_WATER, -have * ratio)
	return got

/// Добавить в сеть moles моль воды. Возвращает, сколько добавлено.
/proc/nsr_net_give_water(obj/machinery/atmospherics/unary/U, moles)
	if(!U || !U.air_contents || moles <= 0)
		return 0
	if(!U.network)
		U.air_contents.adjust_gas_temp(GAS_LIQUID_WATER, moles, NSR_WATER_TEMP)
		return moles
	var/total_volume = 0
	for(var/datum/gas_mixture/G in U.network.gases)
		total_volume += G.volume
	if(total_volume <= 0)
		return 0
	for(var/datum/gas_mixture/G in U.network.gases)
		G.adjust_gas_temp(GAS_LIQUID_WATER, moles * G.volume / total_volume, NSR_WATER_TEMP)
	return moles

/// Скрытый фланец водяной линии на клетке машины (приёмник, насос подпитки) или null.
/proc/nsr_water_port_at(atom/A)
	return locate(/obj/machinery/atmospherics/unary/tank/submarine_water_port) in get_turf(A)

// ----------------------------------------------------------------------------
// ТЕХНИЧЕСКИЙ БАК
// ----------------------------------------------------------------------------

/// Настоящий бак на водяной линии (ревизия 76, просьба автора: физичный, с настоящей водой Бэя). Вода в нём вещество Water в смеси бака, трубы к приёмнику
/// и к насосу подпитки соединяют их в одну сеть, газоанализатор показывает воду и давление. Берётся от стокового бака, поэтому порт у него один (dir).
/obj/machinery/atmospherics/unary/tank/submarine_water_tank
	name = "reserve water tank"
	desc = "A big tank of clean technical water. The reactor makeup pump draws from it to replace what the circuit loses. A gauge on its side shows how full it is."
	// Временный спрайт: стоковый бак, окрашенный в светло-голубой. Заменить своим.
	icon = 'icons/atmos/tank.dmi'
	icon_state = "air"
	color = "#7fb3c9"
	volume = NSR_TANK_VOLUME
	connect_types = CONNECT_TYPE_WATER
	/// Метка реактора. Должна совпадать с reactor_id насоса подпитки.
	var/reactor_id = "main"

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/Initialize()
	. = ..()
	GLOB.submarine_water_tanks += src
	air_contents.adjust_gas_temp(GAS_LIQUID_WATER, NSR_TANK_START * NSR_MOLES_PER_PERCENT, NSR_WATER_TEMP)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/Destroy()
	GLOB.submarine_water_tanks -= src
	return ..()

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Бак стоит на палубе, как обычный бак его не отвернуть.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] прикручен к палубе.")))
		return TRUE
	return ..()

/// Воды в баке и подключённых к нему трубах, единиц.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/water_units()
	return nsr_net_water_units(src)

/// Заполненность, % от NSR_TANK_MAX.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/level_pct()
	return clamp(water_units() / NSR_TANK_MAX * 100, 0, 100)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Большой бак с чистой технической водой. Насос подпитки реактора берёт из него воду взамен потерянной. Забортный приёмник его пополняет. Они соединены водяными трубами.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("Its gauge shows [round(level_pct())]% full, [round(air_contents.return_pressure())] kPa.", "Манометр показывает [round(level_pct())]% воды, [round(air_contents.return_pressure())] кПа."))

// ----------------------------------------------------------------------------
// ФЛАНЕЦ И РАЗВЕТВИТЕЛЬ ВОДЯНОЙ ЛИНИИ
// ----------------------------------------------------------------------------

/// Скрытый фланец: узел сети на клетке машины, которая не умеет быть трубой (забортный приёмник, насос подпитки). Стоит на той же клетке, dir это сторона, куда уходит труба.
/// Машина берёт воду из сети и отдаёт её сети через него; газоанализатор, наведённый на машину, показывает смесь этого фланца (return_air машины).
/obj/machinery/atmospherics/unary/tank/submarine_water_port
	name = "water line flange"
	desc = "The flange where a machine connects to the technical water line."
	icon = null
	icon_state = ""
	volume = NSR_WATER_PORT_VOLUME
	connect_types = CONNECT_TYPE_WATER
	density = FALSE
	mouse_opacity = 0

/// Фланец не рисует себя и свою заглушку трубы: на клетке стоит сама машина.
/obj/machinery/atmospherics/unary/tank/submarine_water_port/update_underlays()
	return

/obj/machinery/atmospherics/unary/tank/submarine_water_port/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is part of the machine.", "[src] часть машины.")))
		return TRUE
	return ..()

/// Тройник водяной трубы: dir это сторона, где трубы нет (как у стокового). Рисуется тем же спрайтом трубы мусоропровода, что и водяная труба: прямая и поворот.
/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water
	name = "water pipe junction"
	desc = "A junction of water pipes."
	connect_types = CONNECT_TYPE_WATER
	color = PIPE_COLOR_CYAN

/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water/on_update_icon(safety = 0)
	..()
	if(QDELETED(src) || !atmos_initalized)
		return
	// Перекладина идёт вдоль оси, на которой есть два конца; отвод (ножка) это поворот к одному из концов.
	var/bar_draw = EAST
	var/corner_draw = EAST
	switch(dir)
		if(NORTH)
			bar_draw = EAST
			corner_draw = EAST // поворот юг-восток
		if(SOUTH)
			bar_draw = EAST
			corner_draw = NORTH // поворот север-восток
		if(EAST)
			bar_draw = NORTH
			corner_draw = WEST // поворот север-запад
		if(WEST)
			bar_draw = NORTH
			corner_draw = NORTH // поворот север-восток
	var/image/bar = image('icons/obj/pipes/disposal.dmi', icon_state = "pipe-s", dir = bar_draw)
	bar.color = pipe_color
	var/image/stem = image('icons/obj/pipes/disposal.dmi', icon_state = "pipe-c", dir = corner_draw)
	stem.color = pipe_color
	ClearOverlays()
	underlays.Cut()
	AddOverlays(bar)
	AddOverlays(stem)

// ----------------------------------------------------------------------------
// ФИЛЬТР
// ----------------------------------------------------------------------------

/// Сменный фильтр забортного приёмника. Засоряется от прокачанной воды.
/obj/item/submarine_filter
	name = "sea water filter cartridge"
	desc = "A heavy filter cartridge for the sea water intake. It strips silt, salt crust and small life out of the water. The dirtier it gets, the slower the water goes through."
	// Временно: сборка твэлов из стока, окрашенная в серо-голубой. Заменить своим.
	icon = 'icons/obj/fusion_fuel_assembly.dmi'
	icon_state = "fuel_assembly"
	color = "#9fb4c4"
	w_class = ITEM_SIZE_LARGE
	/// Засорение, 0-100%. Растёт, пока через фильтр качают воду.
	var/clog = 0
	/// Необратимая часть засорения: растёт после каждой продувки, засорение ниже неё не опускается.
	var/residue = 0

/// Какая доля номинального потока проходит через фильтр.
/obj/item/submarine_filter/proc/flow_factor()
	return clamp(1 - clog / 100, 0, 1)

/// Фильтр забит и воду почти не пускает.
/obj/item/submarine_filter/proc/blocked()
	return flow_factor() < 0.05

/obj/item/submarine_filter/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый фильтр для забортного приёмника. Задерживает ил, соляную корку и мелкую живность. Чем он грязнее, тем медленнее проходит вода.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("It is clogged [round(clog)]%.", "Он засорён на [round(clog)]%."))
		if(residue >= 50)
			to_chat(user, SPAN_WARNING(nsr_tr("It has been backwashed too many times: a lot of the dirt will not come out any more.", "Его продували слишком много раз: большая часть грязи уже не вымывается.")))

/// Ящик запасных фильтров рядом с приёмником.
/obj/structure/closet/crate/submarine_filters
	name = "filter crate"
	desc = "Spare filter cartridges for the sea water intake."
	closet_appearance = /singleton/closet_appearance/crate/plastic

/obj/structure/closet/crate/submarine_filters/WillContain()
	return list(/obj/item/submarine_filter = 3)

// ----------------------------------------------------------------------------
// ЗАБОРТНЫЙ ПРИЁМНИК
// ----------------------------------------------------------------------------

/obj/machinery/submarine_sea_intake
	name = "sea water intake"
	desc = "A pump and a filter housing on a pipe through the hull. It takes ocean water, filters it and tops up the reserve tank. Click it to open or close the intake valve."
	// Временный спрайт: стоковый насос, окрашенный в тёмно-синий. Заменить своим.
	icon = 'icons/atmos/pump.dmi'
	icon_state = "off"
	color = "#2f6f8f"
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	construct_state = null
	// Ревизия 76: компонент питания нужен, без него приёмник всегда считал себя обесточенным (NO POWER)
	uncreated_component_parts = list(/obj/item/stock_parts/power/apc)
	can_use_tools = FALSE

	/// Метка реактора. Должна совпадать с reactor_id бака.
	var/reactor_id = "main"
	/// Клапан приёмника на забортную воду открыт.
	var/open = TRUE
	/// Приёмник повреждён: не качает, а при открытом клапане течёт на пол.
	var/broken = FALSE
	var/obj/item/submarine_filter/cartridge
	/// Сколько воды (единиц в секунду) приёмник дал в бак за последний тик.
	var/flow = 0
	var/next_leak = 0

/obj/machinery/submarine_sea_intake/Initialize()
	. = ..()
	GLOB.submarine_sea_intakes += src
	cartridge = new /obj/item/submarine_filter(src)

/obj/machinery/submarine_sea_intake/Destroy()
	GLOB.submarine_sea_intakes -= src
	QDEL_NULL(cartridge)
	return ..()

/// Газоанализатор на приёмнике показывает воду в его фланце (ревизия 76).
/obj/machinery/submarine_sea_intake/return_air()
	var/obj/machinery/atmospherics/unary/tank/submarine_water_port/P = nsr_water_port_at(src)
	if(P)
		return P.air_contents
	return ..()

/// Взрыв повреждает приёмник, но не уничтожает его: ремонт сваркой (как у брони реактора, ex_act не удаляет).
/obj/machinery/submarine_sea_intake/ex_act(severity)
	if(severity <= 2)
		damage_intake()

/// Повредить приёмник (взрыв рядом, потом и левиафан).
/obj/machinery/submarine_sea_intake/proc/damage_intake()
	if(broken)
		return
	broken = TRUE
	flow = 0
	nsr_visible(SPAN_DANGER("\The [src] cracks and groans, its housing is damaged!"), SPAN_DANGER("[src] трещит и стонет, корпус повреждён!"))
	playsound(src, NS_SND_SPARKS, 60, TRUE)

/// Состояние для пульта и осмотра. FILLING значит, что приёмник сейчас качает воду в бак.
/obj/machinery/submarine_sea_intake/proc/get_state_text()
	if(broken)
		return "INTAKE DAMAGED"
	if(!open)
		return "CLOSED"
	if(!cartridge)
		return "NO FILTER"
	if(inoperable())
		return "NO POWER"
	if(cartridge.blocked())
		return "FILTER CLOGGED"
	var/obj/machinery/atmospherics/unary/tank/submarine_water_port/P = nsr_water_port_at(src)
	var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T = nsr_find_water_tank(reactor_id)
	if(!P || !T || !P.network || P.network != T.network)
		return "NO TANK"
	if(nsr_net_water_units(P) >= NSR_TANK_MAX)
		return "TANK FULL"
	return "FILLING"

/obj/machinery/submarine_sea_intake/Process(wait)
	// Родительский Process() не зовём: у /obj/machinery он возвращает PROCESS_KILL и остановил бы обработку (как у насоса подпитки).
	flow = 0
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	if(broken)
		leak()
		return
	if(get_state_text() != "FILLING")
		return
	var/obj/machinery/atmospherics/unary/tank/submarine_water_port/P = nsr_water_port_at(src)
	var/amount = min(NSR_INTAKE_RATE * cartridge.flow_factor() * dt, NSR_TANK_MAX - nsr_net_water_units(P))
	if(amount <= 0)
		return
	nsr_net_give_water(P, amount * NSR_MOLES_PER_PERCENT)
	flow = amount / dt
	cartridge.clog = min(100, cartridge.clog + NSR_FILTER_CLOG_PER_UNIT * amount)
	use_power_oneoff(NSR_INTAKE_POWER)

/// Повреждённый приёмник с открытым клапаном подливает забортную воду на свою клетку (пока на ней неглубоко).
/obj/machinery/submarine_sea_intake/proc/leak()
	if(!open || world.time < next_leak)
		return
	next_leak = world.time + NSR_INTAKE_LEAK_STEP
	var/turf/T = get_turf(src)
	if(!T || T.get_fluid_depth() >= NSR_INTAKE_LEAK_DEPTH)
		return
	T.add_fluid(NSR_INTAKE_LEAK_AMOUNT, /datum/reagent/water)
	playsound(src, NS_SND_RELIEF, 40, TRUE)

/// Рука: открыть или закрыть клапан приёмника. Закрыть можно и повреждённый, течь тогда прекращается.
/obj/machinery/submarine_sea_intake/physical_attack_hand(mob/user)
	open = !open
	nsr_visible(SPAN_NOTICE("\The [user] [open ? "opens" : "closes"] the intake valve of \the [src]."), SPAN_NOTICE("[user] [open ? "открывает" : "закрывает"] клапан приёмника [src]."))
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	return TRUE

/obj/machinery/submarine_sea_intake/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(istype(tool, /obj/item/submarine_filter))
		return insert_filter(tool, user)
	if(isCrowbar(tool))
		return remove_filter(user)
	if(isWrench(tool))
		return backwash(user)
	if(isWelder(tool))
		return repair(tool, user)
	return ..()

/// Вставить новый фильтр (клапан закрыт, фильтра нет).
/obj/machinery/submarine_sea_intake/proc/insert_filter(obj/item/submarine_filter/F, mob/living/user)
	if(cartridge)
		nsr_deny(user, nsr_trf(user, "There is a filter in \the [src] already.", "В [src] уже стоит фильтр."))
		return TRUE
	if(open)
		nsr_deny(user, nsr_trf(user, "Close the intake valve first, or the sea will spray out of the housing.", "Сначала закройте клапан приёмника, иначе из корпуса брызнет вода."))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts fitting a filter into \the [src]."), SPAN_NOTICE("[user] начинает ставить фильтр в [src]."))
	if(!NSR_DO_AFTER(user, NSR_FILTER_SWAP_TIME, src) || cartridge || open || QDELETED(F) || !user.unEquip(F, src))
		return TRUE
	cartridge = F
	user.nsr_visible(SPAN_NOTICE("\The [user] fits a filter into \the [src]."), SPAN_NOTICE("[user] ставит фильтр в [src]."))
	playsound(src, NS_SND_BUILT, 50, TRUE)
	return TRUE

/// Снять фильтр монтировкой (клапан закрыт).
/obj/machinery/submarine_sea_intake/proc/remove_filter(mob/living/user)
	if(!cartridge)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "There is no filter in \the [src].", "В [src] нет фильтра.")))
		return TRUE
	if(open)
		nsr_deny(user, nsr_trf(user, "Close the intake valve first, or the sea will spray out of the housing.", "Сначала закройте клапан приёмника, иначе из корпуса брызнет вода."))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts prying the filter out of \the [src]."), SPAN_NOTICE("[user] начинает вынимать фильтр из [src]."))
	playsound(src, NS_SND_WRENCH, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_FILTER_SWAP_TIME, src) || !cartridge || open)
		return TRUE
	var/obj/item/submarine_filter/old = cartridge
	cartridge = null
	old.forceMove(get_turf(src))
	user.put_in_hands(old)
	user.nsr_visible(SPAN_NOTICE("\The [user] takes the filter out of \the [src]."), SPAN_NOTICE("[user] вынимает фильтр из [src]."))
	return TRUE

/// Продувка гаечным ключом: вода из бака гонится обратно в океан и вымывает грязь. Нужны фильтр, ток, открытый клапан и вода в баке.
/obj/machinery/submarine_sea_intake/proc/backwash(mob/living/user)
	var/obj/machinery/atmospherics/unary/tank/submarine_water_port/P = nsr_water_port_at(src)
	if(!cartridge)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "There is no filter in \the [src] to backwash.", "В [src] нет фильтра, продувать нечего.")))
		return TRUE
	if(broken || !open || inoperable() || !P || !P.network)
		nsr_deny(user, nsr_trf(user, "Backwashing needs the intake sound, powered, with the valve open and a tank connected.", "Для продувки приёмник должен быть цел, под током, с открытым клапаном и подключённым баком."))
		return TRUE
	if(nsr_net_water_units(P) < NSR_BACKWASH_COST)
		nsr_deny(user, nsr_trf(user, "There is not enough water in the tank to backwash the filter.", "В баке не хватает воды для продувки фильтра."))
		return TRUE
	if(cartridge.clog <= cartridge.residue)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "The filter is as clean as backwashing can make it.", "Фильтр настолько чист, насколько его можно продуть.")))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts backwashing the filter of \the [src]."), SPAN_NOTICE("[user] начинает продувать фильтр [src]."))
	playsound(src, NS_SND_WRENCH, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_BACKWASH_TIME, src) || !cartridge || broken || !open || inoperable() || QDELETED(P) || nsr_net_water_units(P) < NSR_BACKWASH_COST)
		return TRUE
	nsr_net_draw_water(P, NSR_BACKWASH_COST * NSR_MOLES_PER_PERCENT)
	cartridge.residue = min(100, cartridge.residue + NSR_FILTER_RESIDUE)
	cartridge.clog = max(cartridge.residue, cartridge.clog - NSR_FILTER_BACKWASH_CUT)
	user.nsr_visible(SPAN_NOTICE("\The [user] backwashes the filter of \the [src]."), SPAN_NOTICE("[user] продувает фильтр [src]."))
	playsound(src, NS_SND_RELIEF, 50, TRUE)
	return TRUE

/// Ремонт сваркой: корпус приёмника цел снова. Клапан закрыт.
/obj/machinery/submarine_sea_intake/proc/repair(obj/item/tool, mob/living/user)
	if(!broken)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "\The [src] is sound, there is nothing to weld.", "[src] цел, варить нечего.")))
		return TRUE
	if(open)
		nsr_deny(user, nsr_trf(user, "Close the intake valve first, or the sea will keep spraying out of the crack.", "Сначала закройте клапан приёмника, иначе вода будет бить из трещины."))
		return TRUE
	var/obj/item/weldingtool/welder = tool
	if(!welder.remove_fuel(5, user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts welding the housing of \the [src]."), SPAN_NOTICE("[user] начинает варить корпус [src]."))
	playsound(src, NS_SND_WELD, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_INTAKE_REPAIR_TIME, src) || !broken || open)
		return TRUE
	broken = FALSE
	user.nsr_visible(SPAN_NOTICE("\The [user] welds the housing of \the [src] shut."), SPAN_NOTICE("[user] заваривает корпус [src]."))
	playsound(src, NS_SND_BUILT, 50, TRUE)
	return TRUE

/obj/machinery/submarine_sea_intake/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Насос и корпус фильтра на трубе сквозь обшивку. Берёт океанскую воду, фильтрует её и пополняет технический бак. Клик рукой открывает и закрывает клапан приёмника. Фильтр меняют монтировкой при закрытом клапане, продувают гаечным ключом, корпус чинят сваркой.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("It is [lowertext(get_state_text())]. The valve is [open ? "open" : "closed"].", "Состояние: [nsr_ru(get_state_text())]. Клапан [open ? "открыт" : "закрыт"]."))
		if(cartridge)
			to_chat(user, nsr_tr("The filter is clogged [round(cartridge.clog)]%.", "Фильтр засорён на [round(cartridge.clog)]%."))
		else
			to_chat(user, SPAN_WARNING(nsr_tr("There is no filter in it.", "Фильтра в нём нет.")))
		if(broken)
			to_chat(user, SPAN_DANGER(nsr_tr("Its housing is cracked. Close the valve and weld it.", "Корпус треснул. Закройте клапан и заварите его.")))
