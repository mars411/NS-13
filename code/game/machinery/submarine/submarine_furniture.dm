/*
	NS-13: мебель для носа и отсеков (ревизия 100, просьба автора 27.12: диваны, накрытые столы, ресепшен, свет, наполнить пустые отсеки).
	Спрайты: icons/obj/submarine_furniture.dmi.
*/

// ----------------------------------------------------------------------------
// ДИВАН
// ----------------------------------------------------------------------------

/// Секция дивана. На неё садятся как на стул. part: "a" подлокотник на западном или южном конце, "b" на восточном или северном, "m" середина, "s" кресло-одиночка.
/obj/structure/bed/chair/ns13_sofa
	name = "sofa"
	desc = "A soft sofa bolted to the deck."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "sofa_s"
	color = null
	var/part = "s"

/obj/structure/bed/chair/ns13_sofa/a
	icon_state = "sofa_a"
	part = "a"

/obj/structure/bed/chair/ns13_sofa/b
	icon_state = "sofa_b"
	part = "b"

/obj/structure/bed/chair/ns13_sofa/m
	icon_state = "sofa_m"
	part = "m"

/obj/structure/bed/chair/ns13_sofa/New(newloc)
	..(newloc, MATERIAL_STEEL, MATERIAL_CARPET)

/obj/structure/bed/chair/ns13_sofa/Initialize()
	. = ..()
	name = "sofa"
	desc = "A soft sofa bolted to the deck."
	color = null
	update_icon()

/obj/structure/bed/chair/ns13_sofa/on_update_icon()
	// Родителя не зовём: стоковый стул красит себя материалом и рисует свои спрайты.
	ClearOverlays()
	icon_state = "sofa_[part]"
	// Сидящий лицом на север закрыт спинкой.
	if(buckled_mob && dir == NORTH)
		var/image/back = image(icon, "sofa_[part]_back")
		back.layer = ABOVE_HUMAN_LAYER
		AddOverlays(back)

/obj/structure/bed/chair/ns13_sofa/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Мягкий диван, привинчен к палубе.")

// ----------------------------------------------------------------------------
// СКАТЕРТЬ
// ----------------------------------------------------------------------------

/// Скатерть с приборами поверх стола. Мышь проходит сквозь неё: щелчок достаётся столу.
/obj/structure/ns13_tablecloth
	name = "tablecloth"
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "cloth_1"
	anchored = TRUE
	density = FALSE
	mouse_opacity = 0
	layer = TABLE_LAYER + 0.005

/obj/structure/ns13_tablecloth/west
	icon_state = "cloth_w"

/obj/structure/ns13_tablecloth/east
	icon_state = "cloth_e"

// ----------------------------------------------------------------------------
// ТОРШЕР
// ----------------------------------------------------------------------------

/// Напольный светильник: обычная лампа со своим видом, гаснет вместе со светом отсека.
/obj/machinery/light/small/ns13_floor
	name = "floor lamp"
	desc = "A tall lamp with a warm shade."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "torch1"
	base_state = "torch"
	layer = ABOVE_OBJ_LAYER

/obj/machinery/light/small/ns13_floor/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Высокий торшер с тёплым абажуром.")

// ----------------------------------------------------------------------------
// ЗВОНОК, СТЕЛЛАЖ АККУМУЛЯТОРОВ, БАК ВОДОРОСЛЕЙ
// ----------------------------------------------------------------------------

/obj/structure/ns13_bell
	name = "reception bell"
	desc = "A brass desk bell. Click it to ring."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "bell"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_OBJ_LAYER
	var/next_ring = 0

/obj/structure/ns13_bell/attack_hand(mob/user)
	if(world.time < next_ring)
		return TRUE
	next_ring = world.time + 10
	playsound(src, 'sound/machines/ding.ogg', 60, FALSE)
	return TRUE

/obj/structure/ns13_bell/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Латунный настольный звонок. Нажмите, чтобы позвонить.")

/obj/structure/ns13_battery_rack
	name = "battery rack"
	desc = "Shelves of backup cells wired to the battery bay."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "battery_rack"
	anchored = TRUE
	density = TRUE

/obj/structure/ns13_battery_rack/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Полки резервных элементов, подключённых к аккумуляторной.")

/obj/structure/ns13_algae_tank
	name = "algae culture tank"
	desc = "A bubbling column of green culture."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "algae_tank"
	anchored = TRUE
	density = TRUE

/obj/structure/ns13_algae_tank/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Колонна с зелёной культурой, в ней поднимаются пузыри.")

// ----------------------------------------------------------------------------
// КОВЁР (декаль из девяти кусков)
// ----------------------------------------------------------------------------

/obj/floor_decal/ns13_rug
	name = "rug"
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "ns13_rug_c"

/obj/floor_decal/ns13_rug/nw
	icon_state = "ns13_rug_nw"
/obj/floor_decal/ns13_rug/n
	icon_state = "ns13_rug_n"
/obj/floor_decal/ns13_rug/ne
	icon_state = "ns13_rug_ne"
/obj/floor_decal/ns13_rug/w
	icon_state = "ns13_rug_w"
/obj/floor_decal/ns13_rug/e
	icon_state = "ns13_rug_e"
/obj/floor_decal/ns13_rug/sw
	icon_state = "ns13_rug_sw"
/obj/floor_decal/ns13_rug/s
	icon_state = "ns13_rug_s"
/obj/floor_decal/ns13_rug/se
	icon_state = "ns13_rug_se"
