/*
	МОРЕ ЗА ОКНАМИ (ревизия 64).

	Снаружи корпуса на карте нашей лодки не космос, а толща воды. Настоящую воду (turf/simulated/ocean с затоплением) пока не берём:
	она тянет за собой жидкости и воздушные зоны, а пробоины и затопление у нас запланированы отдельным этапом (GDD §5.4).
	Поэтому это космический турф (воздуха нет, поведение то же), которому после обычной инициализации заменён вид на тёмно-синюю воду.
	Спрайт временный (icons/turf/ns13_sea.dmi, один бесшовный вид из восьми кадров с бегущими бликами, рисуются скриптом rev65_sea_icon.py), потом заменить рисунком.
	Ревизия 65: в игре за окном был космос со звёздами, потому что турф оставался на плоскости космоса (поверх неё рисуется звёздный фон)
	и нёс накладку звёздной пыли; теперь плоскость обычная, накладки сняты.
*/

/turf/space/ns13_sea
	name = "sea"
	desc = "The cold, dark water outside the hull."
	icon = 'icons/turf/ns13_sea.dmi'
	icon_state = "sea"

/turf/space/ns13_sea/Initialize()
	. = ..()
	// Родительская инициализация подменяет вид на космический целиком (плоскость космоса, звёздная пыль накладкой),
	// поэтому звёздный фон просвечивал бы сквозь воду. Задаём вид после неё: обычная плоскость, без накладок, своя иконка.
	ClearOverlays()
	plane = DEFAULT_PLANE
	layer = TURF_LAYER
	name = "sea"
	desc = "The cold, dark water outside the hull."
	icon = 'icons/turf/ns13_sea.dmi'
	icon_state = "sea"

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
