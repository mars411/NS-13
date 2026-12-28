/*
	NS-13: декорации корпуса (ревизия 96): табличка реактора, вал винта с редуктором в корме и проём на палубу ниже в носу.
	Только вид и описания, расчётов нет. Спрайты-заглушки в icons/obj/submarine_decor.dmi.
*/

/obj/structure/sign/submarine_reactor
	name = "\improper REACTOR sign"
	desc = "A yellow plate with a radiation trefoil: the reactor compartment is beyond."
	icon = 'icons/obj/submarine_decor.dmi'
	icon_state = "reactor_sign"

/obj/structure/sign/submarine_reactor/Initialize(mapload)
	. = ..()
	nsr_world_text_add(src)

/obj/structure/sign/submarine_reactor/Destroy()
	nsr_world_text_remove(src)
	return ..()

/obj/structure/sign/submarine_reactor/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Жёлтая табличка со знаком радиации: дальше реакторный отсек.")

/obj/structure/submarine_shaft
	name = "propeller shaft"
	desc = "The main shaft. It will carry the turning force from the turbines to the propeller astern."
	var/ru_text = "Главный вал. По нему вращение турбин пойдёт на винт в корме."
	icon = 'icons/obj/submarine_decor.dmi'
	icon_state = "shaft"
	density = FALSE
	anchored = TRUE
	layer = BELOW_OBJ_LAYER

/obj/structure/submarine_shaft/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, ru_text)

/// Вал часть корпуса: взрыв его не уносит, пока у него нет своих поломок.
/obj/structure/submarine_shaft/ex_act(severity)
	return

/obj/structure/submarine_shaft/bearing
	name = "shaft bearing"
	desc = "A heavy bearing block that holds the propeller shaft."
	ru_text = "Тяжёлый подшипниковый узел, на котором лежит вал."
	icon_state = "shaft_bearing"

/obj/structure/submarine_shaft/gearbox
	name = "reduction gearbox"
	desc = "The reduction gearbox of the propeller shaft. It is not working yet."
	ru_text = "Редуктор вала винта. Пока не работает: коробка передач будет вместе с движением лодки."
	icon_state = "gearbox"

/// Запасная шестерня редуктора вала: обычный предмет, его можно взять (ревизия 101).
/obj/item/ns13_gear
	name = "spare gears"
	desc = "Spare gear wheels for the shaft gearbox."
	icon = 'icons/obj/submarine_decor.dmi'
	icon_state = "gears"
	w_class = ITEM_SIZE_LARGE

/obj/item/ns13_gear/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Запасные шестерни редуктора.")


/// Проём на палубу ниже (пока палуба одна, это заглушка): пройти нельзя, ходят по мосткам вокруг.
/turf/simulated/floor/ns13_void
	name = "opening to the deck below"
	desc = "A wide opening down to the lower deck, with the sea showing through the hull glass below."
	icon = 'icons/turf/ns13_sea.dmi'
	icon_state = "sea"
	color = "#c4dcff"
	initial_flooring = null
	density = TRUE

/turf/simulated/floor/ns13_void/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Широкий проём вниз: под стеклом видно море. Ходить можно по помосту и мосткам.")

/// Настил над морем под помостом и боковыми мостками: по нему ходят, а из-под помоста и решёток видна вода.
/turf/simulated/floor/ns13_overlook
	name = "walkway over the sea"
	desc = "A walkway with the sea showing below."
	icon = 'icons/turf/ns13_sea.dmi'
	icon_state = "sea"
	color = "#c4dcff"
	initial_flooring = null

/turf/simulated/floor/ns13_overlook/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Мостки над водой.")

/*
	НОС (ревизия 97, по референсу автора): круглый помост с эмблемой лодки, тяжёлая рама с болтами вдоль стекла и поперечное ребро.
	Только вид: клики проходят насквозь, проходимость задают турфы под спрайтами.
*/
/obj/structure/ns13_bow
	name = "hull frame"
	icon = 'icons/obj/submarine_bow.dmi'
	anchored = TRUE
	density = FALSE
	mouse_opacity = 0
	layer = ABOVE_TILE_LAYER

/// Часть корпуса: взрыв и кислота её не уносят.
/obj/structure/ns13_bow/ex_act(severity)
	return

/obj/structure/ns13_bow/rim
	icon_state = "rim"

/obj/structure/ns13_bow/rib
	icon_state = "rib"

/// Спрайт 6 на 6 клеток, объект стоит в левой нижней. Эмблема слегка светится.
/obj/structure/ns13_bow/platform
	name = "bow observation platform"
	icon = 'icons/obj/submarine_bow_platform.dmi'
	icon_state = "platform"
	light_color = "#9fe6ff"

/obj/structure/ns13_bow/platform/Initialize()
	. = ..()
	set_light(7, 0.7, light_color)
