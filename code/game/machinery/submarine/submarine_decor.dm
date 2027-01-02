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

/// Все части вала и винт: их картинки крутятся вслед за турбиной.
GLOBAL_LIST_EMPTY(submarine_shaft_parts)
/// Что сейчас показывают части вала: "скорость:ход".
GLOBAL_VAR(submarine_shaft_state)

/// Переключить анимацию вала. rpm_now - обороты вала турбины; за редуктором вал крутится, только когда с поста дан ход.
/proc/nsr_update_shaft(rpm_now)
	var/speed = 0
	if(rpm_now >= NST_SHAFT_ANIM_MIN)
		speed = (rpm_now < NST_RPM_RATED * 0.5) ? 1 : 2
	var/obj/overmap/visitable/ship/ns13/S = GLOB.ns13_sub
	var/way = S ? sign(S.telegraph) : 1        // на картах без овермапы редуктор всегда включён на передний ход
	// Включён аварийный электромотор: вал крутит только он, медленно, турбина отцеплена (ревизия 113).
	if(nsr_motor_engaged())
		var/obj/machinery/power/ns13_aux_motor/motor = nsr_motor()
		speed = motor.drive ? 1 : 0
	var/key = "[speed]:[way]"
	if(key == GLOB.submarine_shaft_state)
		return
	GLOB.submarine_shaft_state = key
	for(var/obj/structure/submarine_shaft/part as anything in GLOB.submarine_shaft_parts)
		part.set_spin(speed, way)

/obj/structure/submarine_shaft
	name = "propeller shaft"
	desc = "The main shaft. It carries the turning force from the turbines aft to the propeller."
	var/ru_text = "Главный вал. По нему вращение турбин идёт в корму, на винт."
	icon = 'icons/obj/submarine_shaft.dmi'
	icon_state = "shaft"
	density = FALSE
	anchored = TRUE
	layer = BELOW_OBJ_LAYER
	/// За редуктором (в корму): крутится только на ходу, на заднем ходу - в обратную сторону.
	var/after_clutch = FALSE

/obj/structure/submarine_shaft/Initialize()
	. = ..()
	GLOB.submarine_shaft_parts += src

/obj/structure/submarine_shaft/Destroy()
	GLOB.submarine_shaft_parts -= src
	return ..()

/obj/structure/submarine_shaft/proc/set_spin(speed, way)
	var/base = initial(icon_state)
	if(after_clutch && !way)
		speed = 0
	if(!speed)
		icon_state = base
		return
	icon_state = "[base]_[speed > 1 ? "fast" : "run"][(after_clutch && way < 0) ? "_rev" : ""]"

/obj/structure/submarine_shaft/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, ru_text)
	if(icon_state == initial(icon_state))
		to_chat(user, nsr_tr("It is standing still.", "Стоит неподвижно."))
	else
		to_chat(user, nsr_tr("It is turning.", "Крутится."))

/// Вал часть корпуса: взрыв его не уносит, пока у него нет своих поломок.
/obj/structure/submarine_shaft/ex_act(severity)
	return

/obj/structure/submarine_shaft/bearing
	name = "shaft bearing"
	desc = "A heavy bearing block that holds the propeller shaft."
	ru_text = "Тяжёлый подшипниковый узел, на котором лежит вал."
	icon_state = "shaft_bearing"

/obj/structure/submarine_shaft/tunnel
	name = "shaft tunnel"
	desc = "A grated channel in the deck with the main shaft running from the turbine generator aft."
	ru_text = "Шахта вала: лоток под решёткой, по нему вал идёт от турбогенератора в корму."
	icon_state = "tunnel"
	layer = DECAL_LAYER

/obj/structure/submarine_shaft/gearbox
	name = "reduction gearbox"
	desc = "The reduction gearbox of the propeller shaft. With the engine telegraph at stop, the shaft aft of it stands still."
	ru_text = "Редуктор вала винта. Пока на посту управления стоит «стоп», вал за ним и винт не крутятся."
	icon_state = "gearbox"

/obj/structure/submarine_shaft/screw
	name = "propeller"
	desc = "The big bronze screw that drives the boat."
	ru_text = "Большой бронзовый винт, который толкает лодку."
	icon = 'icons/obj/submarine_screw.dmi'
	icon_state = "screw"
	layer = ABOVE_OBJ_LAYER
	after_clutch = TRUE
	pixel_x = -128      // спрайт 128x192 висит за обшивкой, объект стоит на стене, где выходит вал
	pixel_y = -80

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
