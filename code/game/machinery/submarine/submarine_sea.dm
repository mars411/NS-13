/*
	МОРЕ ЗА ОКНАМИ (ревизия 64, настоящая вода с ревизии 110).

	Воздух лодки в воду не выходит (ревизия 111, этап C): пробоины и затопление отсеков в submarine_hull.dm.
	Для того, кто снаружи, это вода: без баллона не вдохнуть, не уносит как в невесомости, идти тяжело, холодно,
	сверху синяя дымка. Давления глубины пока нет: его добавят вместе со скафандрами. Числа: предложение ассистента.
	Жидкостную систему Бэя не берём: тысячи клеток с объектами воды легли бы на сервер, поэтому турф только
	сам отвечает, что залит (is_flooded без absolute) и глубок (get_fluid_depth).
	На ходу вода бежит мимо корпуса (nsr_set_sea из submarine_overmap.dm). Спрайты: rev113_sea.py.
*/

/turf/space/ns13_sea
	name = "sea"
	desc = "The cold, dark water outside the hull."
	icon = 'icons/turf/ns13_sea.dmi'
	icon_state = "sea"
	movement_delay = NSR_SEA_DRAG
	// Воздух лодки в воду не уходит (ревизия 111): при дыре отсек заливает, а не разгерметизирует.
	blocks_air = AIR_BLOCKED

/turf/space/ns13_sea/Initialize()
	. = ..()
	// Родительская инициализация подменяет вид на космический целиком (плоскость космоса, звёздная пыль накладкой),
	// поэтому звёздный фон просвечивал бы сквозь воду. Задаём вид после неё: обычная плоскость, своя иконка.
	ClearOverlays()
	plane = DEFAULT_PLANE
	layer = TURF_LAYER
	name = "sea"
	desc = "The cold, dark water outside the hull."
	icon = 'icons/turf/ns13_sea.dmi'
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	icon_state = "[S ? S.sea_state : "sea"]_[nsr_sea_variant(src)]"
	// Дымка поверх всего, что в воде.
	var/image/haze = image(icon, icon_state = "over")
	haze.layer = ABOVE_HUMAN_LAYER
	haze.mouse_opacity = 0
	AddOverlays(haze)
	// Море открылось внутри лодки: это дыра (ревизия 113).
	var/datum/ns13_hull/hull = GLOB.nsr_hull
	hull?.add_hole(src)

/turf/space/ns13_sea/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Холодная тёмная вода за корпусом. Без баллона не вдохнуть.")

/// Залито для всего, что дышит и мокнет. С absolute FALSE: иначе игра ставит на каждую клетку объект стоковой воды.
/turf/space/ns13_sea/is_flooded(lying_mob, absolute)
	return !absolute

/turf/space/ns13_sea/get_fluid_depth()
	return FLUID_MAX_DEPTH

/// Какой из четырёх узоров у клетки, чтобы вода не лежала обоями.
/proc/nsr_sea_variant(turf/T)
	return (T.x * 7 + T.y * 13 + T.x * T.y) % 4

/// Что испытывает тело в забортной воде: обычное давление (не пустота) и холод.
/proc/nsr_sea_environment()
	var/static/datum/gas_mixture/water
	if(!water)
		water = new(CELL_VOLUME, NSR_SEA_TEMPERATURE)
		water.adjust_gas(GAS_NITROGEN, MOLES_CELLSTANDARD)
	water.temperature = NSR_SEA_TEMPERATURE
	return water

/// Переключает вид воды на этажах лодки: "sea" стоим, "flow" и "fast" вперёд, "back" назад.
/proc/nsr_set_sea(state, list/levels)
	for(var/z in levels)
		for(var/turf/T as anything in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
			if(istype(T, /turf/space/ns13_sea) || istype(T, /turf/simulated/floor/ns13_overlook) || istype(T, /turf/simulated/floor/ns13_void))
				T.icon_state = "[state]_[nsr_sea_variant(T)]"

/*
	БАЛЛАСТНЫЕ ЦИСТЕРНЫ (ревизия 93). Пока это только место: замкнутые усиленными стенками ёмкости в техах с водой на полу.
	Насосы, клапаны и влияние на глубину придут этапом E (GDD §5.4, Е11).
*/
/turf/simulated/floor/beach/water/ocean/ns13_ballast
	name = "ballast water"
	desc = "Sea water standing in a ballast tank. The pumps and valves are not fitted yet."

/turf/simulated/floor/beach/water/ocean/ns13_ballast/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Забортная вода в балластной цистерне. Насосы и клапаны ещё не установлены.")

// Ревизия 93: в техах тусклый свет от обычных лампочек (замечание автора: там не должно быть светло).
/obj/item/light/bulb/warm/ns13_dim
	b_power = 0.4
	broken_chance = 0

/obj/machinery/light/small/ns13_tech
	light_type = /obj/item/light/bulb/warm/ns13_dim
