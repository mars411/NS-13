/*
	ОФОРМЛЕНИЕ НИЖНЕГО УРОВНЯ ПАЛУБЫ (ревизия 90)

	Реактор, бак и место под второй контур стоят ниже мостков: край низкого пола показан уступом,
	по краю мостков идёт поручень (штатный /obj/structure/railing/mapped), вниз ведут лестницы.
	Настоящих уровней здесь нет: уступ это преграда на клетке нижнего уровня (пешком не пройти, перелезть можно), лестница это проход со звуком шагов.
	Поручень можно перелезть, как любой другой; пока он стоит, перелезают через поручень и уступ за один раз. Спрайты временные.

	Направление (dir): в какую сторону от клетки поднимается уровень.
	У уголка уступа: NORTH это северо-восточный угол, EAST юго-восточный, SOUTH юго-западный, WEST северо-западный.
*/

/obj/floor_decal/submarine_ledge
	name = "ledge"
	icon = 'icons/turf/submarine_deck.dmi'
	icon_state = "ns_ledge"

/obj/floor_decal/submarine_ledge/corner
	icon_state = "ns_ledge_corner"

/// Уступ между мостками и нижним уровнем: пешком не пройти (как поручень), перелезают или идут по лестнице. Стоит на клетке нижнего уровня, dir это сторона мостков.
/// Не ломается и не снимается: после взрыва поручень сгорает, а уступ остаётся преградой. Пока поручень на месте, перелезают через поручень и уступ за один раз.
/obj/structure/submarine_ledge
	name = "ledge"
	desc = "A steel ledge between the catwalk and the lower deck. Take the stairs, or climb over."
	icon = 'icons/turf/submarine_deck.dmi'
	icon_state = "ns_ledge"
	density = FALSE
	anchored = TRUE
	layer = RUNE_LAYER
	atom_flags = ATOM_FLAG_NO_TEMP_CHANGE | ATOM_FLAG_CHECKS_BORDER | ATOM_FLAG_CLIMBABLE

/obj/structure/submarine_ledge/ex_act(severity)
	return

/// Летящее и проскальзывающее (брошенные предметы, снаряды) через край проходит.
/obj/structure/submarine_ledge/proc/lets_through(atom/movable/mover)
	return !istype(mover) || mover.throwing || mover.checkpass(PASS_FLAG_TABLE)

/obj/structure/submarine_ledge/CanPass(atom/movable/mover, turf/target, height = 0, air_group = 0)
	if(lets_through(mover))
		return TRUE
	return !(get_dir(loc, target) & dir)

/obj/structure/submarine_ledge/CheckExit(atom/movable/mover, turf/target)
	if(lets_through(mover))
		return TRUE
	return !(get_dir(mover.loc, target) & dir)

/// Поручень на краю сверху: клетка со стороны мостков, смотрит на уступ.
/obj/structure/submarine_ledge/proc/find_railing()
	for(var/obj/structure/railing/R in get_step(src, dir))
		if(R.anchored && R.density && R.dir == GLOB.reverse_dir[dir])
			return R

/obj/structure/submarine_ledge/do_climb(mob/living/user, check_silicon = TRUE)
	var/obj/structure/railing/R = find_railing()
	if(R)
		return R.do_climb(user, check_silicon)
	return ..()

/obj/structure/submarine_ledge/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Стальной уступ между мостками и нижним уровнем. Пешком не пройти: по лестнице или перелезть.")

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
