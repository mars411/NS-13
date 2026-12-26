/*
	NS-13: мелочи постов (ревизия 97): консоль питания и настенные шкафчики.
	Стоковая консоль собирает список датчиков сети в New(), когда машины ещё не зарегистрированы, поэтому на карте,
	загруженной с диска, список оставался пустым. Здесь список обновляется после инициализации и при каждом открытии окна.
*/

/obj/machinery/computer/power_monitor/ns13/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/machinery/computer/power_monitor/ns13/LateInitialize(mapload)
	. = ..()
	power_monitor?.refresh_sensors()

/obj/machinery/computer/power_monitor/ns13/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	if(power_monitor && !length(power_monitor.grid_sensors))
		power_monitor.refresh_sensors()
	..()

/// Шкафчики вешаются на стену; вещи с той же клетки карты при загрузке оказываются внутри.
/obj/structure/closet/walllocker/ns13_lights
	name = "flashlight locker"
	desc = "A wall locker with flashlights for a blackout."

/obj/structure/closet/walllocker/ns13_lights/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Настенный шкафчик с фонарями на случай обесточивания.")

/obj/structure/closet/medical_wall/ns13
	name = "first aid locker"

/obj/structure/closet/medical_wall/ns13/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Настенный шкафчик с аптечками.")

/// Трафарет на полу перед дверью или под шкафчиком (ревизия 97). Клики проходят насквозь. Сдвиг по ширине задаётся на карте (pixel_w).
/obj/structure/ns13_label
	name = "floor stencil"
	icon = 'icons/obj/submarine_labels.dmi'
	anchored = TRUE
	density = FALSE
	mouse_opacity = 0
	layer = BELOW_OBJ_LAYER
	pixel_w = -16

/obj/structure/ns13_label/ex_act(severity)
	return
