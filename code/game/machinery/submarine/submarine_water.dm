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
	- Ревизия 77 (просьба автора: бак стеклянный, с настоящей водой внутри, слева у стены), с ревизии 90 бак занимает всю ширину и высоту своей комнаты (просьба автора): это девять тайлов 3 x 3, патрубок (/obj/machinery/atmospherics/unary/tank/submarine_water_tank, средний ряд справа)
	  и восемь секций /obj/structure/submarine_tank_glass. Рядом консоль мониторинга воды. Уровень воды на спрайтах рисуется из реального количества воды в сети. Стекло бьётся (взрыв, удары), вода вытекает на пол
	  по-настоящему (NSR_TANK_SPILL в секунду с секции); чинят листами стекла (NSR_TANK_GLASS_SHEETS).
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
// ТЕХНИЧЕСКИЙ БАК (ревизия 77: стеклянный, виден уровень воды)
// ----------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(submarine_tank_glass)

/// Ряд тайла в баке 3 x 3: 0 нижний (bl, b, br), 1 средний (ml, m и ctl: тайл с патрубком, где стоит сам бак), 2 верхний (tl, t, tr).
/proc/nsr_tank_row(pos)
	if(pos == "ctl")
		return 1
	switch(copytext(pos, 1, 2))
		if("b")
			return 0
		if("m")
			return 1
	return 2

/// Высота воды (в пикселях бака), с которой начинается ряд.
/proc/nsr_tank_row_base(row)
	switch(row)
		if(0)
			return 0
		if(1)
			return NSR_TANK_PX_BOTTOM
	return NSR_TANK_PX_BOTTOM + NSR_TANK_PX_MIDDLE

/// Нарисовать одну часть стеклянного бака. pos: tl, t, tr (верхний ряд), ml, m, ctl (средний ряд), bl, b, br (нижний ряд). Вода рисуется
/// подложкой, рамка с бликами лежит поверх; level_px это высота воды во всём баке (0..NSR_TANK_PX), каждый ряд берёт свой кусок снизу вверх.
/proc/nsr_tank_look(atom/A, pos, level_px, glass_broken)
	var/row = nsr_tank_row(pos)
	A.icon = 'icons/obj/submarine_tank.dmi'
	A.icon_state = "tank_[pos][glass_broken ? "_x" : ""]"
	var/cap = row == 0 ? NSR_TANK_PX_BOTTOM : (row == 1 ? NSR_TANK_PX_MIDDLE : NSR_TANK_PX - NSR_TANK_PX_BOTTOM - NSR_TANK_PX_MIDDLE)
	var/n = clamp(level_px - nsr_tank_row_base(row), 0, cap)
	A.underlays.Cut()
	if(n > 0)
		var/water_state = row == 0 ? "wb" : (row == 1 ? "wm" : "wt")
		A.underlays += image('icons/obj/submarine_tank.dmi', icon_state = "[water_state]_[n]")

/// Вытекание через разбитую секцию: вода уходит из сети бака и растекается лужей на свободных клетках рядом. Средняя и верхняя секции текут, только пока вода выше их нижнего края.
/proc/nsr_tank_spill(atom/source, obj/machinery/atmospherics/unary/tank/submarine_water_tank/T, pos, dt)
	var/units = T.water_units()
	if(units <= 0.05)
		return
	var/row = nsr_tank_row(pos)
	if(row > 0 && T.fill_px <= nsr_tank_row_base(row))
		return
	var/got = nsr_net_draw_water(T, min(NSR_TANK_SPILL * dt, units) * NSR_MOLES_PER_PERCENT) / NSR_MOLES_PER_PERCENT
	if(got <= 0)
		return
	var/list/spots = list()
	for(var/turf/simulated/floor/F in range(2, source))
		if(F.density)
			continue
		var/blocked = FALSE
		for(var/atom/movable/AM in F)
			if(AM.density)
				blocked = TRUE
				break
		if(!blocked)
			spots += F
	if(!length(spots))
		return
	var/turf/spot = pick(spots)
	spot.add_fluid(got * NSR_TANK_FLOOR_PER_UNIT, /datum/reagent/water)
	if(prob(25))
		playsound(source, NS_SND_SPLASH, 40, TRUE)

/// Первая разбитая (а если таких нет, треснувшая) секция бака с меткой id, считая и тайл с патрубком.
/proc/nsr_tank_damaged_pane(id)
	var/list/panes = list()
	var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T = nsr_find_water_tank(id)
	if(T)
		panes += T
	for(var/obj/structure/submarine_tank_glass/G in GLOB.submarine_tank_glass)
		if(G.reactor_id == id)
			panes += G
	for(var/atom/broken_pane in panes)
		if(broken_pane.get_current_health() <= 0)
			return broken_pane
	for(var/atom/cracked_pane in panes)
		if(cracked_pane.get_current_health() < cracked_pane.get_max_health())
			return cracked_pane

/// Заменить разбитое стекло листами. Возвращает TRUE, если инструмент обработан (стекло в руках), иначе FALSE. Саму секцию обновляет on_revive.
/// Задние секции стоят у стены и до них не дотянуться, поэтому по целой секции меняют любую разбитую того же бака (id).
/proc/nsr_tank_glass_repair(atom/pane, obj/item/tool, mob/living/user, id)
	if(!istype(tool, /obj/item/stack/material))
		return FALSE
	var/obj/item/stack/material/sheet = tool
	if(!sheet.material || sheet.material.name != MATERIAL_GLASS)
		return FALSE
	var/atom/target = pane.get_current_health() < pane.get_max_health() ? pane : nsr_tank_damaged_pane(id)
	if(!target)
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "\The [pane] is whole, there is nothing to replace.", "[pane] цела, менять нечего.")))
		return TRUE
	if(sheet.get_amount() < NSR_TANK_GLASS_SHEETS)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "You need [NSR_TANK_GLASS_SHEETS] sheets of glass to replace a pane.", "Для замены секции нужно листов стекла: [NSR_TANK_GLASS_SHEETS].")))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts fitting a new glass pane into \the [pane]."), SPAN_NOTICE("[user] начинает вставлять новое стекло в [pane]."), SPAN_NOTICE("You start fitting a new glass pane into \the [pane]."), SPAN_NOTICE("Вы начинаете вставлять новое стекло в [pane]."))
	playsound(pane, NS_SND_BUILT, 40, TRUE)
	if(!NSR_DO_AFTER(user, NSR_TANK_GLASS_FIX_TIME, pane))
		return TRUE
	if(sheet.get_amount() < NSR_TANK_GLASS_SHEETS || !sheet.use(NSR_TANK_GLASS_SHEETS))
		return TRUE
	target.restore_health(target.get_max_health(), skip_can_restore_check = TRUE)
	user.nsr_visible(SPAN_NOTICE("\The [user] replaces the glass of \the [pane]."), SPAN_NOTICE("[user] меняет стекло в [pane]."), SPAN_NOTICE("You replace the glass of \the [pane]."), SPAN_NOTICE("Вы поменяли стекло в [pane]."))
	playsound(pane, NS_SND_BUILT, 50, TRUE)
	return TRUE

/// Стеклянный бак с настоящей водой (ревизия 77, просьба автора: бак физичный, стекло и настоящая вода внутри). Бак состоит из девяти тайлов (3 x 3): этот тайл (патрубок, средний ряд справа)
/// и восемь секций /obj/structure/submarine_tank_glass. Вода в нём вещество Water в смеси бака (ревизия 76), трубы к приёмнику и насосу подпитки соединяют их в одну сеть;
/// уровень на спрайтах рисуется из реального количества воды. Стекло бьётся, и вода вытекает на пол по-настоящему; чинят листами стекла.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank
	name = "reserve water tank"
	desc = "A big glass tank of clean technical water. The reactor makeup pump draws from it to replace what the circuit loses. The water level is visible through the glass."
	icon = 'icons/obj/submarine_tank.dmi'
	icon_state = "tank_ctl"
	volume = NSR_TANK_VOLUME
	connect_types = CONNECT_TYPE_WATER
	health_max = NSR_TANK_GLASS_HP
	atom_flags = 0
	/// Метка реактора. Должна совпадать с reactor_id насоса подпитки.
	var/reactor_id = "main"
	/// Высота воды в пикселях спрайта, как её сейчас нарисовали (-1: ещё не рисовали).
	var/fill_px = -1
	/// Стекло этого тайла разбито.
	var/glass_broken = FALSE
	var/tank_pos = "ctl"

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/Initialize()
	. = ..()
	GLOB.submarine_water_tanks += src
	air_contents.adjust_gas_temp(GAS_LIQUID_WATER, NSR_TANK_START * NSR_MOLES_PER_PERCENT, NSR_WATER_TEMP)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/Destroy()
	GLOB.submarine_water_tanks -= src
	return ..()

/// Покраска и обычные иконки стокового бака здесь не нужны: вид целиком задаёт nsr_tank_look.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/set_color(new_color)
	return

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/on_update_icon()
	nsr_tank_look(src, tank_pos, max(fill_px, 0), glass_broken)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/update_underlays()
	nsr_tank_look(src, tank_pos, max(fill_px, 0), glass_broken)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/use_tool(obj/item/tool, mob/living/user, list/click_params)
	// Бак стоит на палубе, как обычный бак его не отвернуть.
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] прикручен к палубе.")))
		return TRUE
	if(nsr_tank_glass_repair(src, tool, user, reactor_id))
		return TRUE
	return ..()

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/on_death()
	..()
	glass_broken = TRUE
	nsr_tank_look(src, tank_pos, max(fill_px, 0), glass_broken)
	nsr_visible(SPAN_DANGER("The glass of \the [src] shatters!"), SPAN_DANGER("Стекло [src] разлетается вдребезги!"))
	playsound(src, NS_SND_GLASS_BREAK, 80, TRUE)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/on_revive()
	..()
	glass_broken = FALSE
	nsr_tank_look(src, tank_pos, max(fill_px, 0), glass_broken)

/// Воды в баке и подключённых к нему трубах, единиц.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/water_units()
	return nsr_net_water_units(src)

/// Заполненность, % от NSR_TANK_MAX.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/level_pct()
	return clamp(water_units() / NSR_TANK_MAX * 100, 0, 100)

/// Высота воды в пикселях спрайта: любая заметная вода видна хотя бы одним пикселем.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/level_px()
	var/u = water_units()
	if(u <= 0.3)
		return 0
	return clamp(round(u / NSR_TANK_MAX * NSR_TANK_PX), 1, NSR_TANK_PX)

/// Секции бака с этой меткой реактора.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/get_panes()
	. = list()
	for(var/obj/structure/submarine_tank_glass/G in GLOB.submarine_tank_glass)
		if(G.reactor_id == reactor_id && !QDELETED(G))
			. += G

/// Обновить уровень воды на всех тайлах бака, если он изменился.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/proc/refresh_level(force = FALSE)
	var/px = level_px()
	if(px == fill_px && !force)
		return
	fill_px = px
	nsr_tank_look(src, tank_pos, fill_px, glass_broken)
	for(var/obj/structure/submarine_tank_glass/G in get_panes())
		G.set_level(fill_px)

/// Раз в такт: уровень на спрайтах и вытекание через разбитое стекло. Родительский Process() не зовём: он вернул бы PROCESS_KILL.
/obj/machinery/atmospherics/unary/tank/submarine_water_tank/Process(wait)
	refresh_level(fill_px < 0)
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	if(glass_broken)
		nsr_tank_spill(src, src, tank_pos, dt)
	for(var/obj/structure/submarine_tank_glass/G in get_panes())
		if(G.glass_broken)
			nsr_tank_spill(G, src, G.tank_pos, dt)

/obj/machinery/atmospherics/unary/tank/submarine_water_tank/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Большой стеклянный бак с чистой технической водой. Насос подпитки реактора берёт из него воду взамен потерянной. Забортный приёмник его пополняет. Уровень воды виден сквозь стекло.")
	nsr_lang_for(user)
	if(glass_broken)
		to_chat(user, SPAN_DANGER(nsr_tr("The glass here is shattered and the water is pouring out. Replace it with glass sheets.", "Стекло здесь разбито, вода вытекает. Замените его листами стекла.")))
	if(distance <= 3)
		to_chat(user, nsr_tr("Its gauge shows [round(level_pct())]% full, [round(air_contents.return_pressure())] kPa.", "Манометр показывает [round(level_pct())]% воды, [round(air_contents.return_pressure())] кПа."))

/// Секция стеклянного бака: каркас и стекло. Воду не хранит, только показывает уровень, который ей передаёт тайл с патрубком (main tank). Бьётся и чинится как стекло.
/obj/structure/submarine_tank_glass
	name = "reserve water tank"
	desc = "A big glass tank of clean technical water. The water level is visible through the glass."
	icon = 'icons/obj/submarine_tank.dmi'
	icon_state = "tank_b"
	density = TRUE
	anchored = TRUE
	health_max = NSR_TANK_GLASS_HP
	/// Метка реактора. Должна совпадать с reactor_id бака.
	var/reactor_id = "main"
	/// Положение секции в баке: tl, t, tr (верхний ряд), ml, m (средний ряд), bl, b, br (нижний ряд).
	var/tank_pos = "b"
	var/fill_px = 0
	var/glass_broken = FALSE

/obj/structure/submarine_tank_glass/Initialize()
	. = ..()
	GLOB.submarine_tank_glass += src
	var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T = nsr_find_water_tank(reactor_id)
	if(T && T.fill_px > 0)
		fill_px = T.fill_px
	nsr_tank_look(src, tank_pos, fill_px, glass_broken)

/obj/structure/submarine_tank_glass/Destroy()
	GLOB.submarine_tank_glass -= src
	return ..()

/obj/structure/submarine_tank_glass/proc/set_level(px)
	fill_px = px
	nsr_tank_look(src, tank_pos, fill_px, glass_broken)

/obj/structure/submarine_tank_glass/on_death()
	..()
	glass_broken = TRUE
	nsr_tank_look(src, tank_pos, fill_px, glass_broken)
	nsr_visible(SPAN_DANGER("The glass of \the [src] shatters!"), SPAN_DANGER("Стекло [src] разлетается вдребезги!"))
	playsound(src, NS_SND_GLASS_BREAK, 80, TRUE)

/obj/structure/submarine_tank_glass/on_revive()
	..()
	glass_broken = FALSE
	nsr_tank_look(src, tank_pos, fill_px, glass_broken)

/obj/structure/submarine_tank_glass/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is bolted to the deck.", "[src] прикручен к палубе.")))
		return TRUE
	if(nsr_tank_glass_repair(src, tool, user, reactor_id))
		return TRUE
	return ..()

/// Газоанализатор на секции показывает воду бака.
/obj/structure/submarine_tank_glass/return_air()
	var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T = nsr_find_water_tank(reactor_id)
	return T ? T.air_contents : null

/obj/structure/submarine_tank_glass/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Большой стеклянный бак с чистой технической водой. Уровень воды виден сквозь стекло.")
	nsr_lang_for(user)
	if(glass_broken)
		to_chat(user, SPAN_DANGER(nsr_tr("The glass here is shattered and the water is pouring out. Replace it with glass sheets.", "Стекло здесь разбито, вода вытекает. Замените его листами стекла.")))
	else if(get_current_health() < get_max_health())
		to_chat(user, SPAN_WARNING(nsr_tr("The glass is cracked.", "Стекло в трещинах.")))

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

// ----------------------------------------------------------------------------
// КАРТИНКА ВОДЯНОЙ ТРУБЫ ПОД УСТРОЙСТВОМ (ревизия 91, замечание автора: труба «обрывалась» на клетке насоса)
// Водяные трубы нарисованы толстым спрайтом, а стоковое устройство рисует под собой тонкий газовый патрубок. Здесь под устройством
// кладётся половина той же толстой трубы: от середины клетки к соседней трубе. На соединения это не влияет.
// ----------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(nsr_water_stub_icons)

/// Половина толстой водяной трубы от середины клетки в сторону side.
/proc/nsr_water_stub(side)
	var/key = "[side]"
	var/icon/half = GLOB.nsr_water_stub_icons[key]
	if(!half)
		half = icon('icons/obj/pipes/disposal.dmi', "pipe-s", (side == NORTH || side == SOUTH) ? NORTH : EAST)
		// у icon отсчёт с левого нижнего угла: стираем ту половину, где трубы быть не должно
		switch(side)
			if(NORTH)
				half.DrawBox(null, 1, 1, 32, 16)
			if(SOUTH)
				half.DrawBox(null, 1, 17, 32, 32)
			if(EAST)
				half.DrawBox(null, 1, 1, 16, 32)
			if(WEST)
				half.DrawBox(null, 17, 1, 32, 32)
		GLOB.nsr_water_stub_icons[key] = half
	var/image/stub = image(half)
	stub.color = PIPE_COLOR_CYAN
	stub.appearance_flags = DEFAULT_APPEARANCE_FLAGS | RESET_COLOR	// не подкрашиваться цветом самого устройства
	return stub

/// Патрубок устройства в сторону side: толстый, если там водяная труба или водяное устройство, иначе стоковый тонкий.
/obj/machinery/atmospherics/proc/nsr_add_water_underlay(obj/machinery/atmospherics/node, side)
	if(node && (node.connect_types & CONNECT_TYPE_WATER) && !(node.connect_types & CONNECT_TYPE_REGULAR))
		underlays += nsr_water_stub(side)
		return
	var/turf/T = get_turf(src)
	if(istype(T))
		add_underlay(T, node, side)

/obj/machinery/atmospherics/valve/submarine_water/update_underlays()
	..()	// стоковый клапан ничего не возвращает, поэтому без проверки результата: рисуем свои патрубки поверх стоковых
	underlays.Cut()
	if(!isturf(loc))
		return
	nsr_add_water_underlay(node1, get_dir(src, node1))
	nsr_add_water_underlay(node2, get_dir(src, node2))

/// Фланец не рисует себя: на клетке стоит сама машина. Рисует только патрубок к водяной трубе, чтобы труба доходила до машины.
/obj/machinery/atmospherics/unary/tank/submarine_water_port/update_underlays()
	underlays.Cut()
	if(node)
		underlays += nsr_water_stub(dir)

/obj/machinery/atmospherics/unary/tank/submarine_water_port/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(isWrench(tool))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [src] is part of the machine.", "[src] часть машины.")))
		return TRUE
	return ..()

/// Водяная труба не исчезает от взрыва или перегрузки (ревизия 77, просьба автора: сварка): она трескается и течёт, пока её не заварят. Трещина это флаг nsr_cracked и утечка (set_leaking).
/obj/machinery/atmospherics/pipe/var/nsr_cracked = FALSE
/// Накопленная вода утечки, ещё не вылитая на пол (см. nsr_water_leak_process).
/obj/machinery/atmospherics/pipe/var/nsr_leak_acc = 0

/// Утечка воды из треснувшей трубы или тройника (ревизия 77: общая для обоих). Возвращает PROCESS_KILL, когда течь кончилась.
/obj/machinery/atmospherics/pipe/proc/nsr_water_leak_process()
	if(!leaking)
		return PROCESS_KILL
	var/turf/T = loc
	var/datum/gas_mixture/pipe_air = parent.air
	if(!istype(T) || !pipe_air || pipe_air.volume <= 0)
		return
	var/pipe_pressure = pipe_air.return_pressure()
	if(pipe_pressure > 0)
		var/datum/gas_mixture/room_air = T.return_air()
		var/out_ratio = clamp(1 - room_air.return_pressure() / pipe_pressure, NSR_WATER_DRAIN_MIN, 1)
		if(out_ratio > 0)
			var/datum/gas_mixture/leaked = pipe_air.remove_ratio(out_ratio * min(1, volume / pipe_air.volume))
			if(leaked)
				// Ревизия 77: вода из трещины сразу лужей на этой клетке, а не облаком в воздух (там ZAS конденсировал её по 3-5 единиц на случайные клетки, и тонкие лужи исчезали).
				var/leaked_water = leaked.get_gas(GAS_LIQUID_WATER)
				if(leaked_water > 0)
					leaked.adjust_gas(GAS_LIQUID_WATER, -leaked_water)
					// Лужа тоньше порога исчезновения (3) в Бэе удаляется сама: мелкие порции копим и выливаем разом, не меньше NSR_FLUID_MIN_CHUNK.
					nsr_leak_acc += leaked_water * NSR_LEAK_FLUID_PER_MOLE
					if(nsr_leak_acc >= NSR_FLUID_MIN_CHUNK)
						T.add_fluid(nsr_leak_acc, /datum/reagent/water)
						nsr_leak_acc = 0
				T.assume_air(leaked)
			if(parent.network)
				parent.network.update = 1
	var/has_water = pipe_air.return_pressure() > 1 // кПа: шипение утечки пока в трубе остаётся заметное давление
	if(!sound_token && has_water)
		update_sound(1)
	else if(sound_token && !has_water)
		update_sound(0)

/obj/machinery/atmospherics/pipe/proc/nsr_crack()
	if(nsr_cracked)
		return
	nsr_cracked = TRUE
	visible_message(SPAN_DANGER("\The [src] cracks open and water spurts out!"))
	playsound(loc, 'sound/effects/bang.ogg', 25, TRUE)
	set_leaking(TRUE)
	update_icon()

/// Трубу водяной линии заварили после трещины: линию вскрывали, и в неё набрался воздух (ревизия 81). Воздух попадает в питательную линию тех насосов,
/// у которых сторона всасывания лежит на той же сети труб, что и заваренная труба.
/proc/nsr_water_line_repaired(obj/machinery/atmospherics/pipe/P)
	if(!P.parent || !P.parent.network)
		return
	for(var/obj/machinery/atmospherics/binary/submarine_feed_pump/F in GLOB.submarine_feed_pumps)
		if(F.network1 && F.network1 == P.parent.network)
			F.add_air(NSR_AIR_WELD)

/// Заварить трещину водяной трубы. Возвращает TRUE, если инструмент обработан (сварщик).
/proc/nsr_water_pipe_weld(obj/machinery/atmospherics/pipe/P, obj/item/tool, mob/living/user)
	if(!isWelder(tool))
		return FALSE
	if(!P.nsr_cracked && P.get_current_health() >= P.get_max_health())
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "\The [P] is sound, there is nothing to weld.", "[P] цела, варить нечего.")))
		return TRUE
	var/obj/item/weldingtool/welder = tool
	if(!welder.remove_fuel(NSR_PIPE_WELD_FUEL, user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts welding \the [P]."), SPAN_NOTICE("[user] начинает варить [P]."), SPAN_NOTICE("You start welding \the [P]."), SPAN_NOTICE("Вы начинаете варить [P]."))
	playsound(P, NS_SND_WELD, 50, TRUE)
	if(!NSR_DO_AFTER(user, NSR_PIPE_WELD_TIME, P))
		return TRUE
	var/was_cracked = P.nsr_cracked
	P.restore_health(P.get_max_health(), skip_can_restore_check = TRUE)
	P.nsr_cracked = FALSE
	P.update_icon()
	if(was_cracked)
		nsr_water_line_repaired(P)
	user.nsr_visible(SPAN_NOTICE("\The [user] welds \the [P] whole."), SPAN_NOTICE("[user] заваривает [P]."), SPAN_NOTICE("You weld \the [P] whole."), SPAN_NOTICE("Вы заварили [P], она цела."))
	playsound(P, NS_SND_BUILT, 50, TRUE)
	return TRUE

/// Тройник водяной трубы: dir это сторона, где трубы нет (как у стокового). Рисуется тем же спрайтом трубы мусоропровода, что и водяная труба: прямая и поворот.
/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water
	name = "water pipe junction"
	desc = "A junction of water pipes."
	connect_types = CONNECT_TYPE_WATER
	color = PIPE_COLOR_CYAN

/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water/burst()
	nsr_crack()

/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water/on_revive()
	..()
	nsr_cracked = FALSE
	update_icon()

/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(nsr_water_pipe_weld(src, tool, user))
		return TRUE
	return ..()

/obj/machinery/atmospherics/pipe/manifold/visible/submarine_water/on_update_icon(safety = 0)
	..()
	if(QDELETED(src) || !atmos_initalized)
		return
	if(nsr_cracked)
		set_leaking(TRUE)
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

// ----------------------------------------------------------------------------
// КОНСОЛЬ МОНИТОРИНГА ВОДЫ (ревизия 77, просьба автора: рядом с баком консоль, где видно давление и остальное)
// ----------------------------------------------------------------------------
// Только показывает: уровень, давление и температуру технического бака, воду в трубах, состояние забортного приёмника и насоса подпитки, разбитое стекло и трещины труб.
// Окно NanoUI на одном шаблоне (nano/templates/submarine_water_panel.tmpl): все подписи приходят из данных на языке игрока.

/obj/machinery/computer/submarine_water_console
	name = "water monitoring panel"
	desc = "A panel with gauges for the reserve water tank and the water line: level, pressure, temperature, the sea intake, the makeup pump and any leaks."
	machine_name = "water monitoring panel"
	machine_desc = "Shows the level, pressure and temperature of the reserve water tank, the sea intake, the makeup pump and leaks in the water line."
	// Спрайт временный: блок управления из стокового Бэя. Заменить на свой.
	icon = 'icons/obj/machines/power/antimatter.dmi'
	icon_state = "control_on"
	clicksound = "button"
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE
	// Как у пульта реактора: не собирается из деталей, питание от щитка зоны (ревизия 79).
	construct_state = null
	// Питание (ревизия 79): пульт берёт его от канала оборудования щитка зоны. У пульта нет платы-чертежа, а без детали питания Бэй навсегда держит флаг NOPOWER,
	// поэтому деталь задана явно. Без питания окно не открывается, лампы и экран стола гаснут. Иммунитет остаётся только к «нет экрана» и «нет клавиатуры».
	uncreated_component_parts = list(/obj/item/stock_parts/power/apc)
	stat_immune = MACHINE_STAT_NOSCREEN | MACHINE_STAT_NOINPUT
	/// Метка реактора. Должна совпадать с reactor_id бака.
	var/reactor_id = "main"

/obj/machinery/computer/submarine_water_console/on_update_icon()
	// Не вызываем родителя: он рисует экран и клавиатуру компьютера, которых у панели нет.
	ClearOverlays()
	icon_state = is_powered() ? "control_on" : "control"

/// Щелчок рукой по обесточенному пульту: короткое сообщение вместо молчания (стоковая проверка питания просто не пускает в окно).
/obj/machinery/computer/submarine_water_console/physical_attack_hand(mob/user)
	if(!is_powered())
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The panel is dark: it is not receiving power.", "Панель тёмная: на неё не подаётся питание.")))
		return TRUE
	return FALSE

/obj/machinery/computer/submarine_water_console/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/submarine_water_console/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_water_panel.tmpl", nsr_tr("Water line monitor", "Монитор водяной линии"), 540, 620)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/obj/machinery/computer/submarine_water_console/Topic(href, href_list)
	if(..())
		return 1
	nsr_lang_for(usr)
	if(href_list["nsw_lang"])
		nsr_lang_toggle(usr)
		SSnano.close_user_uis(usr, src, "main")
		ui_interact(usr)
		return 1
	if(href_list["nsw_auto"])
		var/obj/machinery/atmospherics/valve/submarine_water/auto_valve = find_fill_valve()
		if(auto_valve)
			auto_valve.toggle_auto(usr)
		return 1
	if(href_list["nsw_drains"])
		toggle_drains(usr)
		return 1
	if(href_list["nsw_bilge"])
		toggle_bilge_pump(usr, GLOB.submarine_bilge)
		return 1
	if(href_list["nsw_bilge_fore"])
		toggle_bilge_pump(usr, GLOB.submarine_bilge_fore)
		return 1
	if(href_list["nsw_pumps"])
		toggle_drain_pumps(usr)
		return 1
	if(href_list["nsw_drain_auto"])
		toggle_drain_auto(usr)
		return 1

/// Закрыть или открыть все сливы палубы разом (ревизия 85, кнопка в пульте воды): если хоть один открыт, закрывает все, иначе открывает все. Заваренные не трогает.
/obj/machinery/computer/submarine_water_console/proc/toggle_drains(mob/user)
	var/drain_any_open = FALSE
	var/drain_count = 0
	for(var/obj/structure/hygiene/drain/bath/submarine/deck_drain in GLOB.submarine_drains)
		if(QDELETED(deck_drain) || deck_drain.welded)
			continue
		drain_count++
		if(!deck_drain.closed)
			drain_any_open = TRUE
	if(!drain_count)
		nsr_deny(user, nsr_tr("There are no deck drains to operate: they are all welded shut or gone.", "Сливами палубы нечем управлять: они все заварены или разрушены."))
		return
	for(var/obj/structure/hygiene/drain/bath/submarine/drain_apply in GLOB.submarine_drains)
		if(!QDELETED(drain_apply))
			drain_apply.set_closed(drain_any_open)
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	to_chat(user, SPAN_NOTICE(nsr_tr("All deck drains are now [drain_any_open ? "closed" : "open"].", "Все сливы палубы теперь [drain_any_open ? "закрыты" : "открыты"].")))

/// Включить все помпы отсеков разом или выключить, если все уже включены (ревизия 99).
/obj/machinery/computer/submarine_water_console/proc/toggle_drain_pumps(mob/user)
	var/any_off = FALSE
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		if(!P.on)
			any_off = TRUE
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		P.set_on(any_off)
		P.manual = GLOB.submarine_drain_auto.enabled
		P.hand_off = !any_off
		P.by_alarm = FALSE
	playsound(src, NS_SND_WRENCH, 40, TRUE)
	to_chat(user, SPAN_NOTICE(nsr_tr("All compartment pumps are now [any_off ? "on" : "off"].", "Все помпы отсеков теперь [any_off ? "включены" : "выключены"].")))

/// Автоматика откачки (ревизия 100).
/obj/machinery/computer/submarine_water_console/proc/toggle_drain_auto(mob/user)
	var/datum/submarine_drain_auto/drain_auto = GLOB.submarine_drain_auto
	if(drain_auto.enabled)
		drain_auto.disable()
		to_chat(user, SPAN_NOTICE(nsr_tr("Drain automation is off.", "Автоматика откачки выключена.")))
	else
		if(!nsr_desk_powered(src))
			nsr_deny(user, nsr_tr("The automation has no power.", "У автоматики нет питания."))
			return
		drain_auto.enable(src)
		to_chat(user, SPAN_NOTICE(nsr_tr("Drain automation is on.", "Автоматика откачки включена.")))
	playsound(src, NS_SND_WRENCH, 40, TRUE)

/// Карточка одного трюма для окна: ключи с приставкой prefix ("bilge" кормовой, "fore" носовой).
/obj/machinery/computer/submarine_water_console/proc/add_bilge_ui(list/data, datum/submarine_bilge/ui_bilge, prefix)
	var/ui_bilge_pct = ui_bilge.percent()
	var/ui_bilge_open = ui_bilge.open_drains()
	data["[prefix]Text"] = ui_bilge.is_full() ? nsr_tr("FULL, [ui_bilge_pct]%", "ПЕРЕПОЛНЕН, [ui_bilge_pct]%") : "[ui_bilge_pct]%"
	data["[prefix]Class"] = (ui_bilge_pct >= 90) ? "bad" : ((ui_bilge_pct >= 60) ? "average" : "good")
	data["[prefix]Pumping"] = ui_bilge.pumping
	data["[prefix]CanPump"] = ui_bilge.pumping || (ui_bilge.level > 0 && !ui_bilge_open)
	data["[prefix]Btn"] = ui_bilge.pumping ? nsr_tr("Stop pumping", "Остановить откачку") : nsr_tr("Pump overboard", "Откачать за борт")
	if(ui_bilge.pumping)
		var/ui_bilge_secs = ceil(ui_bilge.level / NSR_BILGE_PUMP_RATE)
		data["[prefix]Note"] = nsr_tr("Pumping overboard, about [ui_bilge_secs] s left.", "Идёт откачка за борт, осталось около [ui_bilge_secs] с.")
	else if(ui_bilge.is_full())
		data["[prefix]Note"] = nsr_tr("The bilge takes no more water. Pump it out.", "Трюм больше не принимает воду. Откачайте его.")
	else if(ui_bilge.level <= 0)
		data["[prefix]Note"] = nsr_tr("The bilge is empty.", "Трюм пуст.")
	else if(ui_bilge_open)
		data["[prefix]Note"] = nsr_tr("Close all deck drains to pump out (open: [ui_bilge_open]).", "Чтобы откачать, закройте все сливы палубы (открыто: [ui_bilge_open]).")
	else if(ui_bilge.halt_why == "POWER")
		data["[prefix]Note"] = nsr_tr("Pumping stopped: the power failed. You can start it again.", "Откачка остановилась: пропало питание. Можно запустить снова.")
	else
		data["[prefix]Note"] = nsr_tr("Ready to pump out.", "Можно откачивать.")

/// Включить или остановить откачку трюма за борт (ревизия 86). Кормовой откачивается только при закрытых сливах.
/obj/machinery/computer/submarine_water_console/proc/toggle_bilge_pump(mob/user, datum/submarine_bilge/pump_bilge)
	if(pump_bilge.pumping)
		pump_bilge.stop_pump()
		GLOB.submarine_drain_auto.hold(pump_bilge)
		playsound(src, NS_SND_WRENCH, 40, TRUE)
		to_chat(user, SPAN_NOTICE(nsr_tr("Bilge pumping stopped.", "Откачка трюма остановлена.")))
		return
	switch(pump_bilge.start_pump(src))
		if("POWER")
			nsr_deny(user, nsr_tr("The bilge pumps have no power.", "У трюмных насосов нет питания."))
		if("EMPTY")
			nsr_deny(user, nsr_tr("The bilge is empty, there is nothing to pump out.", "Трюм пуст, откачивать нечего."))
		if("OPEN")
			nsr_deny(user, nsr_tr("Cannot pump out while deck drains are open (open: [pump_bilge.open_drains()]). Close them all first.", "Откачка невозможна, пока открыты сливы палубы (открыто: [pump_bilge.open_drains()]). Сначала закройте их все."))
		else
			playsound(src, NS_SND_WRENCH, 40, TRUE)
			to_chat(user, SPAN_NOTICE(nsr_tr("Pumping the bilge overboard.", "Откачка трюма за борт пошла.")))

/// Клапан подпитки второго контура на карте (первый живой).
/obj/machinery/computer/submarine_water_console/proc/find_fill_valve()
	for(var/obj/machinery/atmospherics/valve/submarine_water/V in GLOB.submarine_fill_valves)
		if(!QDELETED(V))
			return V

/// Данные окна. Подписи (data.tr) и тексты состояний уже на языке игрока.
/obj/machinery/computer/submarine_water_console/proc/build_ui_data()
	var/list/data = list()
	data["tr"] = list(
		"title" = nsr_tr("WATER LINE MONITOR", "МОНИТОР ВОДЯНОЙ ЛИНИИ"),
		"lang" = nsr_tr("Русский", "English"),
		"level" = nsr_tr("RESERVE TANK LEVEL", "УРОВЕНЬ ТЕХНИЧЕСКОГО БАКА"),
		"pressure" = nsr_tr("PRESSURE", "ДАВЛЕНИЕ"),
		"temp" = nsr_tr("TEMPERATURE", "ТЕМПЕРАТУРА"),
		"pipes" = nsr_tr("WATER IN THE LINE", "ВОДА В ЛИНИИ"),
		"glass" = nsr_tr("TANK GLASS", "СТЕКЛО БАКА"),
		"cracks" = nsr_tr("PIPE CRACKS", "ТРЕЩИНЫ ТРУБ"),
		"intake" = nsr_tr("SEA INTAKE", "ЗАБОРТНЫЙ ПРИЁМНИК"),
		"makeup" = nsr_tr("MAKEUP PUMP", "НАСОС ПОДПИТКИ"),
		"fill" = nsr_tr("SECONDARY CIRCUIT VALVE", "КЛАПАН ВО ВТОРОЙ КОНТУР"),
		"autoBtn" = nsr_tr("Automation", "Автоматика"),
		"drains" = nsr_tr("Deck drains", "Сливы палубы"),
		"bilge" = nsr_tr("Aft bilge", "Кормовой трюм"),
		"bilgeFore" = nsr_tr("Forward bilge", "Носовой трюм"),
		"pumps" = nsr_tr("Compartment pumps", "Помпы отсеков"),
		"drainAuto" = nsr_tr("Drain automation", "Автоматика откачки"),
		"comps" = nsr_tr("WATER IN THE COMPARTMENTS", "ВОДА В ОТСЕКАХ"),
		"compsDry" = nsr_tr("All compartments are dry, no leaks.", "Все отсеки сухие, течей нет."),
		"drainAutoHint" = nsr_tr("Arms all pumps and pumps a bilge overboard from [NSR_BILGE_AUTO_START]% until empty, closing the deck drains for that time. A pump clicked by hand is left alone.", "Взводит все помпы и с [NSR_BILGE_AUTO_START]% сама откачивает трюм за борт до пустого, закрывая на это время сливы. Помпу, нажатую рукой, не трогает."),
		"autoHint" = nsr_tr("Opens below [NSR_AUTOFILL_OPEN]% of feed water, closes from [NSR_AUTOFILL_CLOSE]%.", "Открывается ниже [NSR_AUTOFILL_OPEN]% питательной воды, закрывается с [NSR_AUTOFILL_CLOSE]%."),
		"units" = nsr_tr("units", "ед."),
		"of" = nsr_tr("of", "из"),
		"filter" = nsr_tr("filter flow", "поток через фильтр"),
		"setting" = nsr_tr("setting", "уставка"),
		"noTank" = nsr_tr("NO RESERVE TANK ON THE LINE. There is nothing to monitor.", "НА ЛИНИИ НЕТ ТЕХНИЧЕСКОГО БАКА. Контролировать нечего."),
		"leakWarn" = nsr_tr("LEAK. Water is pouring out of the line: replace broken tank glass with glass sheets, weld cracked pipes.", "ТЕЧЬ. Вода вытекает из линии: разбитое стекло бака меняют листами стекла, треснувшие трубы завариваются сваркой."),
		"wrecked" = nsr_tr("WRECKED, needs rebuilding", "РАЗРУШЕНО, нужна сборка")
	)
	var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T = nsr_find_water_tank(reactor_id)
	data["hasTank"] = !!T
	var/leaking = FALSE
	var/state_text = nsr_tr("NO TANK", "НЕТ БАКА")
	var/state_class = "bad"
	if(T)
		var/pct = round(T.level_pct())
		data["pct"] = pct
		data["pctClass"] = pct < NSR_TANK_CRIT ? "bad" : (pct < NSR_TANK_WARN ? "average" : "good")
		data["units"] = round(T.water_units(), 0.1)
		data["unitsMax"] = NSR_TANK_MAX
		data["kpa"] = round(T.air_contents.return_pressure())
		data["tempC"] = round(T.air_contents.temperature - T0C)
		var/panes = 1 + length(T.get_panes())
		var/broken_panes = T.glass_broken ? 1 : 0
		for(var/obj/structure/submarine_tank_glass/G in T.get_panes())
			if(G.glass_broken)
				broken_panes++
		data["panes"] = panes
		data["panesBroken"] = broken_panes
		data["panesClass"] = broken_panes ? "bad" : "good"
		var/net_units = nsr_net_water_units(T)
		data["lineUnits"] = round(net_units, 0.1)
		var/cracked = 0
		if(T.network)
			for(var/datum/pipeline/L in T.network.line_members)
				for(var/obj/machinery/atmospherics/pipe/P in L.members)
					if(P.nsr_cracked)
						cracked++
		data["cracked"] = cracked
		data["crackedClass"] = cracked ? "bad" : "good"
		leaking = (broken_panes > 0 || cracked > 0)
		if(leaking)
			state_text = nsr_tr("LEAK", "ТЕЧЬ")
			state_class = "bad"
		else if(pct < NSR_TANK_CRIT)
			state_text = nsr_tr("CRITICAL LEVEL", "КРИТИЧЕСКИЙ УРОВЕНЬ")
			state_class = "bad"
		else if(pct < NSR_TANK_WARN)
			state_text = nsr_tr("LOW LEVEL", "НИЗКИЙ УРОВЕНЬ")
			state_class = "average"
		else
			state_text = nsr_tr("NORMAL", "НОРМА")
			state_class = "good"
	data["leaking"] = leaking
	data["stateText"] = state_text
	data["stateClass"] = state_class
	var/obj/machinery/submarine_sea_intake/si
	for(var/obj/machinery/submarine_sea_intake/I in GLOB.submarine_sea_intakes)
		if(I.reactor_id == reactor_id && !QDELETED(I))
			si = I
			break
	data["hasIntake"] = !!si
	if(si)
		var/st = si.get_state_text()
		data["intakeText"] = nsr_ru(st)
		data["intakeClass"] = (st == "FILLING" || st == "TANK FULL") ? "good" : ((st == "CLOSED") ? "average" : "bad")
		data["intakeFlow"] = si.cartridge ? round(si.cartridge.flow_factor() * 100) : 0
	var/obj/machinery/submarine_makeup_pump/mk
	for(var/obj/machinery/submarine_makeup_pump/P in GLOB.submarine_makeup_pumps)
		if(P.reactor_id == reactor_id && !QDELETED(P))
			mk = P
			break
	data["wreckCount"] = length(GLOB.submarine_wrecks)
	data["wreckText"] = nsr_wreck_text()
	var/obj/machinery/atmospherics/valve/submarine_water/fv = find_fill_valve()
	data["hasFill"] = !!fv
	if(fv)
		data["fillText"] = fv.open ? nsr_tr("OPEN", "ОТКРЫТ") : nsr_tr("CLOSED", "ЗАКРЫТ")
		data["fillClass"] = fv.open ? "average" : "good"
		data["fillAuto"] = fv.auto
		data["fillAutoText"] = fv.auto ? (fv.auto_text ? nsr_ru(fv.auto_text) : nsr_tr("ON", "ВКЛЮЧЕНА")) : nsr_tr("OFF, by hand", "ВЫКЛЮЧЕНА, вручную")
		data["fillAutoClass"] = fv.auto ? (fv.auto_text ? "bad" : "good") : "average"
		data["fillAutoBtn"] = fv.auto ? nsr_tr("Switch automation off", "Выключить автоматику") : nsr_tr("Switch automation on", "Включить автоматику")
	var/drain_total = 0
	var/drain_closed = 0
	for(var/obj/structure/hygiene/drain/bath/submarine/deck_drain in GLOB.submarine_drains)
		if(QDELETED(deck_drain))
			continue
		drain_total++
		if(deck_drain.closed || deck_drain.welded)
			drain_closed++
	data["hasDrains"] = drain_total > 0
	if(drain_total)
		data["drainsText"] = drain_closed ? nsr_tr("[drain_closed] of [drain_total] CLOSED", "ЗАКРЫТО [drain_closed] из [drain_total]") : nsr_tr("ALL OPEN", "ВСЕ ОТКРЫТЫ")
		data["drainsClass"] = drain_closed ? "average" : "good"
		data["drainsAllClosed"] = drain_closed >= drain_total
		data["drainsBtn"] = (drain_closed >= drain_total) ? nsr_tr("Open all deck drains", "Открыть все сливы палубы") : nsr_tr("Close all deck drains", "Закрыть все сливы палубы")
	var/pumps_total = 0
	var/pumps_on = 0
	var/pumps_running = 0
	for(var/obj/machinery/submarine_drain_pump/P in GLOB.submarine_drain_pumps)
		pumps_total++
		if(P.on)
			pumps_on++
		if(P.status == "PUMPING")
			pumps_running++
	data["hasBilges"] = drain_total > 0 || pumps_total > 0
	if(data["hasBilges"])
		add_bilge_ui(data, GLOB.submarine_bilge, "bilge")
	data["hasPumps"] = pumps_total > 0
	if(pumps_total)
		add_bilge_ui(data, GLOB.submarine_bilge_fore, "fore")
		data["pumpsText"] = nsr_tr("[pumps_on] of [pumps_total] ON", "ВКЛЮЧЕНО [pumps_on] из [pumps_total]")
		data["pumpsClass"] = pumps_on ? "good" : "average"
		data["pumpsNote"] = nsr_tr("Pumping now: [pumps_running].", "Сейчас качают: [pumps_running].")
		data["pumpsAllOn"] = pumps_on >= pumps_total
		data["pumpsBtn"] = (pumps_on >= pumps_total) ? nsr_tr("Switch all pumps off", "Выключить все помпы") : nsr_tr("Switch all pumps on", "Включить все помпы")
		var/datum/submarine_drain_auto/drain_auto = GLOB.submarine_drain_auto
		data["drainAuto"] = drain_auto.enabled
		if(!drain_auto.enabled)
			data["drainAutoText"] = nsr_tr("OFF, by hand", "ВЫКЛЮЧЕНА, вручную")
			data["drainAutoClass"] = "average"
		else if(drain_auto.online())
			data["drainAutoText"] = nsr_tr("ON", "ВКЛЮЧЕНА")
			data["drainAutoClass"] = "good"
		else
			data["drainAutoText"] = nsr_tr("ON, NO POWER", "ВКЛЮЧЕНА, НЕТ ПИТАНИЯ")
			data["drainAutoClass"] = "bad"
		data["drainAutoBtn"] = drain_auto.enabled ? nsr_tr("Switch automation off", "Выключить автоматику") : nsr_tr("Switch automation on", "Включить автоматику")
	var/list/comps = nsr_compartment_report()
	data["comps"] = comps
	data["compsCount"] = length(comps)
	data["hasMakeup"] = !!mk
	if(mk)
		var/mst = mk.get_state_text()
		data["makeupText"] = nsr_ru(mst)
		data["makeupClass"] = (mst == "NO POWER" || mst == "TANK EMPTY" || mst == "LINE BURST" || mst == "BROKEN") ? "bad" : "good"
		data["makeupSetting"] = round(mk.setting)
	return data

// ----------------------------------------------------------------------------
// РУЧНОЙ КЛАПАН ВОДЫ ВО ВТОРОЙ КОНТУР (ревизия 77)
// ----------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(submarine_fill_valves)

/// Клапан между линией технического бака и линией конденсата второго контура (всасывание питательного насоса), решение автора (13.12): сначала ручной, с ревизии 81
/// ещё и автоматический (включается на панели воды, по умолчанию выключен). Закрыт на старте. Пока он открыт, сети бака и конденсата объединены (стоковая механика клапана),
/// вода бака идёт во второй контур, и питательный насос может её качать. Сила напора при слиянии сетей в игре не проверена [TBD].
/obj/machinery/atmospherics/valve/submarine_water
	name = "condensate fill valve"
	desc = "A valve between the reserve water tank line and the condensate line of the secondary circuit. Turn it by hand to let tank water into the secondary circuit, or switch on its automation at the water panel."
	connect_types = CONNECT_TYPE_WATER
	color = PIPE_COLOR_CYAN
	/// Метка реактора, уровень питательной воды которого держит автоматика клапана.
	var/reactor_id = "main"
	/// Автоматика (ревизия 81): открывает клапан, когда уровень питательной воды падает ниже NSR_AUTOFILL_OPEN, и закрывает с NSR_AUTOFILL_CLOSE. По умолчанию выключена.
	var/auto = FALSE
	/// Почему автоматика не работает сейчас, для панели воды: пусто, "NO POWER" или "NO REACTOR".
	var/auto_text = ""

/obj/machinery/atmospherics/valve/submarine_water/Initialize()
	. = ..()
	GLOB.submarine_fill_valves += src

/obj/machinery/atmospherics/valve/submarine_water/Destroy()
	GLOB.submarine_fill_valves -= src
	return ..()

/obj/machinery/atmospherics/valve/submarine_water/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Клапан между линией технического бака и линией конденсата второго контура. Вручную открывает воду бака во второй контур; автоматика, которую включают на панели воды, держит уровень сама.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, nsr_tr("It is [open ? "open" : "closed"]. Its automation is [auto ? "on" : "off"].", "Сейчас [open ? "открыт" : "закрыт"]. Автоматика [auto ? "включена" : "выключена"]."))

/// Рука: клапан крутят вручную. Включённая автоматика при этом снимается: ручное управление главнее (ревизия 81).
/obj/machinery/atmospherics/valve/submarine_water/physical_attack_hand(mob/user)
	if(auto)
		auto = FALSE
		auto_text = ""
		to_chat(user, SPAN_NOTICE(nsr_trf(user, "You take the valve off automatic and turn it by hand.", "Вы снимаете клапан с автоматики и крутите его вручную.")))
	return ..()

/// Включить или выключить автоматику (с панели воды).
/obj/machinery/atmospherics/valve/submarine_water/proc/toggle_auto(mob/user)
	auto = !auto
	auto_text = ""
	to_chat(user, SPAN_NOTICE(nsr_trf(user, "The automation of the fill valve is [auto ? "on" : "off"].", "Автоматика клапана подпитки [auto ? "включена" : "выключена"].")))

/// Автоматика (ревизия 81). Родительский Process() не зовём: у стокового клапана он возвращает PROCESS_KILL и остановил бы обработку. Автоматика работает от щитка зоны:
/// без питания клапан остаётся как есть, вручную его крутить можно всегда. Уровень берётся у ядра той же метки (feed_level(): самый низкий целый парогенератор, без них сосуд).
/obj/machinery/atmospherics/valve/submarine_water/Process(wait)
	if(!auto)
		auto_text = ""
		return
	if(!nsr_desk_powered(src))
		auto_text = "NO POWER"
		return
	var/obj/machinery/submarine_reactor_core/fill_core
	for(var/obj/machinery/submarine_reactor_core/C in GLOB.submarine_reactors)
		if(C.reactor_id == reactor_id && !QDELETED(C) && !C.is_dead())
			fill_core = C
			break
	if(!fill_core)
		auto_text = "NO REACTOR"
		return
	auto_text = ""
	var/fill_level = fill_core.feed_level()
	if(!open && fill_level < NSR_AUTOFILL_OPEN)
		auto_move(TRUE)
	else if(open && fill_level >= NSR_AUTOFILL_CLOSE)
		auto_move(FALSE)

/// Автоматика открывает или закрывает клапан сама, с сообщением для тех, кто рядом.
/obj/machinery/atmospherics/valve/submarine_water/proc/auto_move(want_open)
	if(want_open ? open() : close())
		playsound(src, NS_SND_WRENCH, 40, TRUE)
		nsr_visible(SPAN_NOTICE("\The [src] clunks and [want_open ? "opens" : "closes"] by itself."), SPAN_NOTICE("[src] лязгает и сам [want_open ? "открывается" : "закрывается"]."))

// ----------------------------------------------------------------------------
// СЛИВ В ПАЛУБЕ (ревизия 84)
// ----------------------------------------------------------------------------

GLOBAL_LIST_EMPTY(submarine_drains)

/// Трюм под палубой (ревизия 86, просьба автора 19.12: слив не должен работать вечно, он заполняется, и время от времени воду приходится откачивать за борт).
/// Один на лодку. Всё, что принимают сливы палубы, копится здесь (единицы глубины воды Bay). Ёмкость NSR_BILGE_CAPACITY, полный трюм перекрывает все сливы: вода остаётся на палубе.
/// Откачка за борт идёт со скоростью NSR_BILGE_PUMP_RATE и возможна только пока все сливы закрыты или заварены: воду гонят за борт по той же линии.
/// Состояние хранится в этом объекте, а не в машинах: взрыв и пересборка его не затрагивают.
/// С ревизии 99 трюмов два: этот кормовой (сливы палубы, продувка, помпы корма) и носовой (помпы носа), у каждого NSR_BILGE_CAPACITY.
GLOBAL_TYPED_NEW(submarine_bilge, /datum/submarine_bilge)
GLOBAL_TYPED_NEW(submarine_bilge_fore, /datum/submarine_bilge/fore)

/datum/submarine_bilge/fore
	has_drains = FALSE

/datum/submarine_bilge
	/// Идут ли в этот трюм сливы палубы: открытый слив запрещает откачку за борт.
	var/has_drains = TRUE
	/// Сколько воды сейчас в трюме, единиц глубины Bay.
	var/level = 0
	/// TRUE, пока идёт откачка за борт.
	var/pumping = FALSE
	/// Пульт воды, который запустил откачку (слабая ссылка): откачка берёт ток из щитка его зоны. Пульта нет или в зоне нет тока, откачка встаёт.
	var/weakref/pump_console
	/// Почему откачка остановилась сама: "" (не останавливалась или её остановили рукой), "OPENED" (открыли слив), "POWER" (пропал ток). Сбрасывается при новом пуске.
	var/halt_why = ""

/// Полон ли трюм (сливы тогда воду не принимают).
/datum/submarine_bilge/proc/is_full()
	return level >= NSR_BILGE_CAPACITY

/// Заполнение в процентах для пульта: ненулевой остаток не показывается нулём, а неполный трюм не показывается как 100.
/datum/submarine_bilge/proc/percent()
	var/pct = round(100 * level / NSR_BILGE_CAPACITY)
	if(level > 0)
		pct = max(pct, 1)
	if(!is_full())
		pct = min(pct, 99)
	return pct

/// Принять воду от слива. Возвращает, сколько принято на самом деле (0, если трюм полон).
/datum/submarine_bilge/proc/take_in(amount)
	var/bilge_taken = clamp(amount, 0, NSR_BILGE_CAPACITY - level)
	level += bilge_taken
	return bilge_taken

/// Сколько сливов палубы открыто (не закрыты и не заварены): пока они есть, откачивать за борт нельзя.
/datum/submarine_bilge/proc/open_drains()
	var/bilge_open = 0
	if(!has_drains)
		return bilge_open
	for(var/obj/structure/hygiene/drain/bath/submarine/bilge_drain in GLOB.submarine_drains)
		if(!QDELETED(bilge_drain) && !bilge_drain.closed && !bilge_drain.welded)
			bilge_open++
	return bilge_open

/// Включить откачку с пульта console. Возвращает пустую строку при успехе или причину отказа: "POWER" (в зоне пульта нет тока), "EMPTY" (трюм пуст), "OPEN" (есть открытые сливы).
/datum/submarine_bilge/proc/start_pump(obj/machinery/computer/submarine_water_console/console)
	if(pumping)
		return ""
	if(QDELETED(console) || !nsr_desk_powered(console))
		return "POWER"
	if(level <= 0)
		return "EMPTY"
	if(open_drains())
		return "OPEN"
	pumping = TRUE
	halt_why = ""
	pump_console = weakref(console)
	START_PROCESSING(SSprocessing, src)
	return ""

/datum/submarine_bilge/proc/stop_pump()
	pumping = FALSE

/datum/submarine_bilge/Process(wait)
	if(!pumping)
		return PROCESS_KILL
	// Насосы внутри берут микроток из щитка зоны пульта (просьба автора 19.12): пульта нет или тока нет, откачка встаёт сама.
	var/obj/machinery/computer/submarine_water_console/power_console
	if(pump_console)
		power_console = pump_console.resolve()
	if(QDELETED(power_console) || !nsr_desk_powered(power_console))
		pumping = FALSE
		halt_why = "POWER"
		return PROCESS_KILL
	// Открыли слив посреди откачки: откачка встаёт сама, пульт покажет причину.
	if(open_drains())
		pumping = FALSE
		halt_why = "OPENED"
		return PROCESS_KILL
	power_console.use_power_oneoff(NSR_BILGE_PUMP_POWER)
	var/bilge_dt = 1
	if(wait > 0)
		bilge_dt = clamp(wait / 10, 0.5, 5)
	level = max(level - NSR_BILGE_PUMP_RATE * bilge_dt, 0)
	if(level <= 0)
		pumping = FALSE
		return PROCESS_KILL

/// Слив в палубе: беевский закрываемый слив (/obj/structure/hygiene/drain/bath), который убирает воду с пола своей клетки. Вода уходит за борт, никуда не приходя.
/// Закрывается нажатием рукой (беевское поведение) и всеми разом кнопкой в пульте воды (ревизия 85, ответ автора 18.12); сварка заваривает насовсем. Закрытый и заваренный воду не пропускают.
/// Не засоряется: событие «засор туалетов» его не трогает. Взрыв его не уничтожает: он часть палубы, как скрытые фланцы водяной линии.
/obj/structure/hygiene/drain/bath/submarine
	name = "deck drain"
	desc = "A grating in the deck. Water that gets onto it goes overboard. Click it to close or open it, or weld it shut."
	clogged = -1

/obj/structure/hygiene/drain/bath/submarine/Initialize()
	. = ..()
	GLOB.submarine_drains += src

/obj/structure/hygiene/drain/bath/submarine/Destroy()
	GLOB.submarine_drains -= src
	return ..()

/obj/structure/hygiene/drain/bath/submarine/ex_act(severity)
	return

/// Закрыть или открыть слив из пульта воды. Заваренный не трогаем. Возвращает TRUE, если состояние сменилось.
/obj/structure/hygiene/drain/bath/submarine/proc/set_closed(state)
	if(welded || closed == state)
		return FALSE
	closed = state
	update_icon()
	return TRUE

/obj/structure/hygiene/drain/bath/submarine/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Решётка в палубе. Вода, которая на неё попала, уходит за борт. Нажмите на неё рукой, чтобы закрыть или открыть, или заварите сваркой. Все сливы закрываются разом из пульта воды.")
	nsr_lang_for(user)
	var/datum/submarine_bilge/ex_bilge = GLOB.submarine_bilge
	if(ex_bilge.is_full())
		to_chat(user, SPAN_WARNING(nsr_tr("The bilge is full: the drain takes no more water. Close all the drains and pump the bilge out from the water console.", "Трюм полон: слив больше не принимает воду. Закройте все сливы и откачайте трюм из пульта воды.")))
	else
		to_chat(user, nsr_tr("The bilge is [ex_bilge.percent()]% full.", "Трюм заполнен на [ex_bilge.percent()]%."))

/// Работает ли слив сейчас: не заварен, не закрыт и в трюме есть место (ревизия 86).
/obj/structure/hygiene/drain/bath/submarine/proc/is_working()
	return !welded && !closed && clogged <= 0 && !GLOB.submarine_bilge.is_full()

/// Вода со слива уходит в трюм (ревизия 86): слив принимает не больше, чем влезает. Полный трюм не принимает ничего: слив булькает, вода остаётся на палубе.
/obj/structure/hygiene/drain/bath/submarine/drain()
	if(!can_drain)
		return
	var/turf/drain_turf = get_turf(src)
	if(!istype(drain_turf))
		return
	var/drain_fluid = drain_turf.get_fluid_depth()
	if(drain_fluid <= 0)
		return
	var/drain_taken = GLOB.submarine_bilge.take_in(ceil(drain_fluid * drainage))
	if(drain_taken > 0)
		drain_turf.remove_fluid(drain_taken)
		drain_turf.show_bubbles()
	if(world.time > last_gurgle + 80)
		last_gurgle = world.time
		playsound(drain_turf, pick(SSfluids.gurgles), 50, 1)
		if(drain_taken <= 0)
			nsr_visible(SPAN_WARNING("\The [src] gurgles: the bilge is full and the water stays on the deck."), SPAN_WARNING("[src] булькает: трюм полон, вода остаётся на палубе."))
