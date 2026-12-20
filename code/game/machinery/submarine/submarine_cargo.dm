/*
	ГРУЗОВОЙ ДРОН: ВЫВОЗ ОТРАБОТАННОГО ТОПЛИВА И ОТХОДОВ НА ЦК (ревизия 89).

	Решение автора 17.12: отработанное топливо уходит грузом на ЦК через грузового дрона («да нужно»), туда же контейнеры с отходами
	(просьба автора). Заказная консоль и входящие заказы (этап G, GDD 5.6) ещё не сделаны, это первая версия: только вывоз, но на
	площадке, на которую потом сядут и входящие заказы. Числа придуманы ассистентом, везде [TBD], в игре не проверено.

	- /obj/machinery/submarine_cargo_pad: площадка дрона (карта ns13, помещение радиационных шкафчиков). Дрон это маленькая подлодка размером в клетку (GDD 5.6), он плавает к Платформе и обратно. Дрон берёт один груз за рейс
	  (как в GDD 5.6: «возит только один ящик»): закрытый ящик, в котором лежат только выгоревшие ТВЭЛы (выгорание от NSR_FUEL_WARN %), или
	  один запечатанный свинцовый контейнер с отходами. Нажатие на площадку рукой открывает меню: отправить дрона, проверить опись (что
	  возьмут и сколько заплатят, ничего не уходит), состояние дрона. Меню работает без питания, но отчалить без питания дрон не может.
	- Рейс идёт NSR_DRONE_TRIP_TIME секунд. На середине пути ЦК принимает груз и зачисляет очки в общий счёт лодки (SSsupply.points, как
	  у стокового снабжения Bay). Потом дрон возвращается и привозит ПУСТОЙ ящик или ПУСТОЙ контейнер взамен ушедшего, чтобы ящики и
	  контейнеры (их на лодке конечное число) не кончались от вывоза.
	- Цены (nsr_cargo_price): выгоревший ТВЭЛ NSR_DRONE_FUEL_PAY очков на 100 % выгорания (пропорционально), кусок отходов в запечатанном
	  контейнере NSR_DRONE_WASTE_PAY очков. Остальное дрон не берёт, причина отказа пишется игроку (nsr_cargo_refusal). Новые виды
	  груза этапа G добавляются в эти две процедуры.
	- Выгоревшие ТВЭЛы можно по-прежнему перерабатывать в МОКС в центрифуге (submarine_enrichment.dm), а можно отправить на ЦК за очки:
	  выбирает экипаж.
*/

GLOBAL_LIST_EMPTY(submarine_cargo_pads)

/// Сколько очков ЦК заплатит за предмет в грузе. -1, если дрон такое не возьмёт (тогда причина в nsr_cargo_refusal).
/proc/nsr_cargo_price(atom/movable/cargo_thing)
	if(istype(cargo_thing, /obj/item/submarine_fuel_element))
		var/obj/item/submarine_fuel_element/fuel_thing = cargo_thing
		if(fuel_thing.burnup >= NSR_FUEL_WARN)
			return round(NSR_DRONE_FUEL_PAY * fuel_thing.burnup / 100)
		return -1
	if(istype(cargo_thing, /obj/structure/submarine_waste_container))
		var/obj/structure/submarine_waste_container/barrel_thing = cargo_thing
		if(barrel_thing.sealed)
			return barrel_thing.stored * NSR_DRONE_WASTE_PAY
		return -1
	return -1

/// Почему дрон не берёт предмет, на языке игрока, чей язык выбран через nsr_lang_for.
/proc/nsr_cargo_refusal(atom/movable/cargo_thing)
	if(istype(cargo_thing, /obj/item/submarine_fuel_element))
		return nsr_tr("it still has fuel: only elements burned past [NSR_FUEL_WARN] % are taken", "в нём ещё много топлива: берутся только ТВЭЛы с выгоранием от [NSR_FUEL_WARN] %")
	if(istype(cargo_thing, /obj/structure/submarine_waste_container))
		return nsr_tr("the container is not sealed: only full, sealed containers are taken", "контейнер не запечатан: берутся только полные запечатанные контейнеры")
	if(istype(cargo_thing, /obj/item/submarine_waste))
		return nsr_tr("loose waste is not taken: put it into a lead container and seal it", "россыпь отходов не берут: положите её в свинцовый контейнер и запечатайте")
	return nsr_tr("the drone has no price for this", "у дрона нет цены на такое")

/obj/machinery/submarine_cargo_pad
	name = "cargo drone pad"
	desc = "A docking plate with a flooded moon-pool hatch for the automatic cargo drone, a small submersible that swims up to the Surface Platform and back. The drone takes one load per trip: a closed crate with spent fuel elements or a sealed lead waste container. Touch the plate to send the drone off or to check the manifest."
	// Временно: спрайт ассистента (icons/obj/submarine_cargo.dmi): стыковочная плита с затопляемым люком и маленькая подводная лодка-дрон. Заменить своим.
	icon = 'icons/obj/submarine_cargo.dmi'
	icon_state = "pad"
	layer = ABOVE_TILE_LAYER
	density = FALSE
	anchored = TRUE
	construct_state = null
	uncreated_component_parts = null
	use_power = POWER_USE_IDLE
	idle_power_usage = NSR_DRONE_POWER
	power_channel = EQUIP
	/// "DOCKED" (дрон на площадке), "OUTBOUND" (летит на ЦК), "RETURNING" (летит обратно).
	var/drone_state = "DOCKED"
	/// world.time, когда дрон долетит до ЦК и груз будет принят.
	var/arrive_at = 0
	/// world.time, когда дрон вернётся на площадку.
	var/return_at = 0
	/// Очки, которые ЦК зачислит при приёме груза.
	var/pending_pay = 0
	/// Что дрон привезёт взамен ушедшего груза (тип пустого ящика или пустого контейнера).
	var/pending_return = /obj/structure/closet/crate
	/// Сколько рейсов совершил дрон и сколько очков принёс в сумме (для осмотра).
	var/trips = 0
	var/points_total = 0

/obj/machinery/submarine_cargo_pad/Initialize()
	. = ..()
	GLOB.submarine_cargo_pads += src
	update_icon()

/obj/machinery/submarine_cargo_pad/Destroy()
	GLOB.submarine_cargo_pads -= src
	return ..()

/obj/machinery/submarine_cargo_pad/on_update_icon()
	ClearOverlays()
	if(drone_state == "DOCKED")
		AddOverlays("drone")

/obj/machinery/submarine_cargo_pad/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Стыковочная плита с затопляемым люком для автоматического грузового дрона, маленькой подлодки, которая всплывает к Надводной Платформе и возвращается. Дрон берёт один груз за рейс: закрытый ящик с выгоревшими ТВЭЛами или один запечатанный свинцовый контейнер с отходами. Нажмите на плиту, чтобы отправить дрона или проверить опись.")
	if(distance <= 3)
		nsr_lang_for(user)
		to_chat(user, status_text())
		if(trips)
			to_chat(user, nsr_tr("The drone has made [trips] trip(s) and brought [points_total] points.", "Дрон сплавал [trips] раз(а) и принёс [points_total] очков."))

/// Состояние дрона словами, на языке игрока, выбранном через nsr_lang_for.
/obj/machinery/submarine_cargo_pad/proc/status_text()
	var/arrive_left = max(0, round((arrive_at - world.time) / 10))
	var/return_left = max(0, round((return_at - world.time) / 10))
	switch(drone_state)
		if("OUTBOUND")
			return nsr_tr("The drone is swimming up to the Surface Platform: [arrive_left] s to arrival.", "Дрон плывёт к Надводной Платформе: до прибытия [arrive_left] с.")
		if("RETURNING")
			return nsr_tr("The drone has handed the load over and is swimming back: [return_left] s to docking.", "Дрон сдал груз и плывёт обратно: до стыковки [return_left] с.")
	return nsr_tr("The drone is docked and ready to take a load.", "Дрон на площадке и готов взять груз.")

/// Клик рукой: меню отправки. Работает без питания, но отчалить без питания дрон не может.
/obj/machinery/submarine_cargo_pad/physical_attack_hand(mob/user)
	nsr_lang_for(user)
	var/send_label = nsr_tr("Send the drone off with the load", "Отправить дрона с грузом")
	var/check_label = nsr_tr("Check the manifest (nothing is sent)", "Проверить опись (ничего не уходит)")
	var/status_label = nsr_tr("Drone status", "Состояние дрона")
	var/pad_choice = input(user, nsr_tr("The drone takes one load per trip: a closed crate of spent fuel elements or one sealed lead waste container. The Platform pays points and the drone brings an empty crate or container back.", "Дрон берёт один груз за рейс: закрытый ящик с выгоревшими ТВЭЛами или один запечатанный свинцовый контейнер с отходами. Платформа платит очками, а дрон привозит обратно пустой ящик или контейнер."), nsr_tr("Cargo drone", "Грузовой дрон")) as null|anything in list(send_label, check_label, status_label)
	if(!pad_choice || QDELETED(src) || !Adjacent(user) || user.incapacitated())
		return TRUE
	nsr_lang_for(user)
	if(pad_choice == status_label)
		to_chat(user, status_text())
	else
		handle_load(user, pad_choice == send_label)
	return TRUE

/// Осмотреть груз на площадке (описать, что возьмут и сколько заплатят) и, если send, отправить дрона. Язык игрока уже выбран.
/obj/machinery/submarine_cargo_pad/proc/handle_load(mob/user, send)
	if(drone_state != "DOCKED")
		nsr_deny(user, status_text())
		return
	var/turf/pad_turf = get_turf(src)
	for(var/mob/living/stander in pad_turf)
		nsr_deny(user, nsr_tr("Clear the pad first: \the [stander] stands on it.", "Освободите площадку: на ней стоит [stander]."))
		return
	var/list/loads = list()
	for(var/obj/structure/closet/crate/found_crate in pad_turf)
		loads += found_crate
	for(var/obj/structure/submarine_waste_container/found_barrel in pad_turf)
		loads += found_barrel
	if(!length(loads))
		nsr_deny(user, nsr_tr("There is nothing on the pad to send.", "На площадке нечего отправлять."))
		return
	if(length(loads) > 1)
		nsr_deny(user, nsr_tr("The drone takes one load per trip, but [length(loads)] stand on the pad.", "Дрон берёт один груз за рейс, а на площадке их [length(loads)]."))
		return
	var/atom/movable/cargo_load = loads[1]
	var/list/cargo = list()
	if(istype(cargo_load, /obj/structure/closet/crate))
		var/obj/structure/closet/crate/load_crate = cargo_load
		if(load_crate.opened)
			nsr_deny(user, nsr_tr("Close the crate first: the drone only takes closed loads.", "Сначала закройте ящик: дрон берёт только закрытые грузы."))
			return
		cargo = load_crate.contents.Copy()
		if(!length(cargo))
			nsr_deny(user, nsr_tr("The crate is empty.", "Ящик пуст."))
			return
	else
		cargo += cargo_load
	var/total_pay = 0
	var/fuel_count = 0
	var/waste_count = 0
	for(var/atom/movable/cargo_item in cargo)
		var/item_price = nsr_cargo_price(cargo_item)
		if(item_price < 0)
			nsr_deny(user, nsr_tr("The drone's scanner rejects \the [cargo_item]: [nsr_cargo_refusal(cargo_item)].", "Сканер дрона отклоняет [cargo_item]: [nsr_cargo_refusal(cargo_item)]."))
			return
		total_pay += item_price
		if(istype(cargo_item, /obj/item/submarine_fuel_element))
			fuel_count++
		else if(istype(cargo_item, /obj/structure/submarine_waste_container))
			var/obj/structure/submarine_waste_container/counted_barrel = cargo_item
			waste_count += counted_barrel.stored
	var/manifest_en = fuel_count ? "[fuel_count] spent fuel element(s)" : "a sealed container with [waste_count] lump(s) of waste"
	var/manifest_ru = fuel_count ? "выгоревших ТВЭЛов: [fuel_count]" : "запечатанный контейнер, кусков отходов: [waste_count]"
	if(!send)
		to_chat(user, SPAN_NOTICE(nsr_tr("Manifest: [manifest_en]. The Platform would pay [total_pay] points.", "Опись: [manifest_ru]. Платформа заплатит [total_pay] очков.")))
		return
	if(inoperable())
		nsr_deny(user, nsr_tr("The pad has no power: the drone cannot cast off.", "У площадки нет питания: дрон не может отчалить."))
		return
	// Отправка. Содержимое ящика удаляем само, чтобы оно не высыпалось при удалении ящика.
	if(istype(cargo_load, /obj/structure/closet/crate))
		for(var/atom/movable/gone_item in cargo)
			qdel(gone_item)
		pending_return = /obj/structure/closet/crate
	else
		pending_return = /obj/structure/submarine_waste_container
	qdel(cargo_load)
	pending_pay = total_pay
	arrive_at = world.time + NSR_DRONE_TRIP_TIME * 5
	return_at = world.time + NSR_DRONE_TRIP_TIME * 10
	drone_state = "OUTBOUND"
	update_icon()
	playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
	user.nsr_visible(SPAN_NOTICE("\The [user] sends the cargo drone off with the load ([manifest_en])."), SPAN_NOTICE("[user] отправляет грузового дрона с грузом ([manifest_ru])."))

/obj/machinery/submarine_cargo_pad/Process(wait)
	. = ..()
	if(drone_state == "OUTBOUND" && world.time >= arrive_at)
		hand_over()
	else if(drone_state == "RETURNING" && world.time >= return_at)
		land()

/// Груз дошёл до ЦК: очки зачислены, дрон летит обратно.
/obj/machinery/submarine_cargo_pad/proc/hand_over()
	SSsupply.add_points_from_source(pending_pay, "crate")
	trips++
	points_total += pending_pay
	nsr_visible(SPAN_NOTICE("The pad chimes: the Platform has taken the load and credited [pending_pay] points to the boat."), SPAN_NOTICE("Площадка звенит: Платформа приняла груз и зачислила лодке [pending_pay] очков."))
	playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
	pending_pay = 0
	drone_state = "RETURNING"

/// Дрон вернулся: стыкуется с площадкой и привозит пустой ящик или контейнер взамен ушедшего.
/obj/machinery/submarine_cargo_pad/proc/land()
	drone_state = "DOCKED"
	new pending_return(get_turf(src))
	update_icon()
	nsr_visible(SPAN_NOTICE("The cargo drone docks in the moon pool with an empty replacement."), SPAN_NOTICE("Грузовой дрон стыкуется с площадкой и привозит пустую замену."))
	playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
