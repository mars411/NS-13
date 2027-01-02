/*
	NS-13: БАРОТРАВМА И ВОДОЛАЗНЫЙ КОСТЮМ (ревизия 114, идея автора 01.01.2027).

	За бортом давление: без водолазного костюма и шлема тело получает урон. Внутри лодки, в том числе в затопленном
	отсеке и в дыре в полу, давления нет. Глубины пока нет, урон один и тот же; влияние глубины придёт с этапом G.
	Костюмы лежат в двух шкафах раздевалки, которые были оставлены под скафандры. Спрайты стоковые, подкрашенные.
	Дышать за бортом надо из баллона: шлем герметичный, баллон в шкафу.
*/

/obj/item/clothing/suit/space/ns13_diving
	name = "deep diving suit"
	desc = "A rigid diving suit that holds the pressure of the deep."
	color = "#d9a93a"

/obj/item/clothing/suit/space/ns13_diving/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Жёсткий водолазный костюм: держит давление глубины. Нужен вместе с водолазным шлемом.")

/obj/item/clothing/head/helmet/space/ns13_diving
	name = "deep diving helmet"
	desc = "A thick helmet for the deep diving suit."
	color = "#d9a93a"

/obj/item/clothing/head/helmet/space/ns13_diving/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Толстый шлем водолазного костюма.")

/// Защищён ли человек от давления глубины.
/proc/nsr_deep_protected(mob/living/carbon/human/H)
	return istype(H.wear_suit, /obj/item/clothing/suit/space/ns13_diving) && istype(H.head, /obj/item/clothing/head/helmet/space/ns13_diving)

/// Клетка открытого моря за бортом (дыра в полу внутри отсека не считается).
/proc/nsr_outside_sea(turf/T)
	return istype(T, /turf/space/ns13_sea) && istype(get_area(T), /area/space)

/datum/ns13_hull
	/// кто сейчас за бортом без костюма -> когда ему в следующий раз напомнить
	var/list/crushed_warned = list()

/// Давит тех, кто за бортом без костюма.
/datum/ns13_hull/proc/crush(dt)
	for(var/mob/living/carbon/human/H as anything in GLOB.human_mobs)
		if(H.stat == DEAD || !(H.z in hull_levels) || !nsr_outside_sea(H.loc) || nsr_deep_protected(H))
			continue
		H.apply_damage(NSR_CRUSH_DAMAGE * dt / 2, DAMAGE_BRUTE, pick(BP_CHEST, BP_GROIN, BP_HEAD))
		if(world.time >= crushed_warned[H])
			crushed_warned[H] = world.time + 6 SECONDS
			to_chat(H, SPAN_DANGER(nsr_trf(H, "The water crushes you!", "Вода сдавливает тело!")))
