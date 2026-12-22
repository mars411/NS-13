/*
	ОФОРМЛЕНИЕ НИЖНЕГО УРОВНЯ ПАЛУБЫ (ревизия 90)

	Реактор, бак и место под второй контур стоят ниже мостков: край низкого пола показан уступом,
	по краю мостков идёт поручень (штатный /obj/structure/railing/mapped), вниз ведут лестницы.
	Настоящих уровней здесь нет: уступ это рисунок на полу, лестница это декорация со звуком шагов.
	Поручень можно перелезть, как любой другой. Спрайты временные.

	Направление (dir): в какую сторону от клетки поднимается уровень.
	У уголка уступа: NORTH это северо-восточный угол, EAST юго-восточный, SOUTH юго-западный, WEST северо-западный.
*/

/obj/floor_decal/submarine_ledge
	name = "ledge"
	icon = 'icons/turf/submarine_deck.dmi'
	icon_state = "ns_ledge"

/obj/floor_decal/submarine_ledge/corner
	icon_state = "ns_ledge_corner"

/obj/structure/submarine_stairs
	name = "stairs"
	desc = "A short flight of steel stairs between the catwalk and the lower deck."
	icon = 'icons/turf/submarine_deck.dmi'
	icon_state = "ns_stairs"
	density = FALSE
	anchored = TRUE
	layer = RUNE_LAYER

/// Лестница часть корпуса: взрыв её не уносит, иначе нижний уровень останется без спуска
/obj/structure/submarine_stairs/ex_act(severity)
	return

/obj/structure/submarine_stairs/Crossed(atom/movable/AM)
	. = ..()
	if(ishuman(AM))
		var/mob/living/carbon/human/H = AM
		if(H.has_footsteps())
			playsound(src, 'sound/effects/stairs_step.ogg', 30, TRUE)

/obj/structure/submarine_stairs/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Короткая стальная лестница между мостками и нижним уровнем.")
