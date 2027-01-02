/*
	NS-13: мебель и настенные приборы носа, комнаты костюмов и тамбуров (ревизия 101).
	Замечания автора 27.12: всё должно быть рабочим, как принято в SS13, и без гостиничной роскоши. Столы, стулья, посуда и еда берутся из Bay
	(их можно взять и разобрать), здесь только то, чего там нет. Спрайты: icons/obj/submarine_furniture.dmi.
*/

/// Сколько радиации в секунду смывает дезактивационный душ.
#define NSR_DECON_PER_SECOND 3
/// Уровень у настенного дозиметра, с которого он краснеет.
#define NSR_WALLGEIGER_ALARM 1

// ----------------------------------------------------------------------------
// ЛАВКА
// ----------------------------------------------------------------------------

/// Секция лавки для переодевания, на неё садятся как на стул. part: "a" западный или южный конец, "b" восточный или северный.
/obj/structure/bed/chair/ns13_bench
	name = "bench"
	desc = "A bench of brushed stainless steel on black legs. It is bolted to the deck."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "bench_a"
	color = null
	// Лавка привинчена к палубе: её не крутят и не катают (замечание автора 28.12).
	obj_flags = 0
	buckle_movable = FALSE
	anchored = TRUE
	var/part = "a"

/obj/structure/bed/chair/ns13_bench/b
	icon_state = "bench_b"
	part = "b"

/obj/structure/bed/chair/ns13_bench/Initialize()
	. = ..()
	name = "bench"
	desc = "A bench of brushed stainless steel on black legs. It is bolted to the deck."
	color = null
	update_icon()

/obj/structure/bed/chair/ns13_bench/on_update_icon()
	// Родителя не зовём: стоковый стул красит себя материалом и рисует свои спрайты.
	ClearOverlays()
	icon_state = "bench_[part]"

/obj/structure/bed/chair/ns13_bench/rotate(mob/user)
	return

/obj/structure/bed/chair/ns13_bench/do_simple_ranged_interaction(mob/user)
	return FALSE

/obj/structure/bed/chair/ns13_bench/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Лавка из нержавеющей стали на чёрных ножках. Привинчена к палубе.")

// Лавка на носу: спинка, подлокотники и подушка, сидят лицом к морю (замечание автора 29.12).
/obj/structure/bed/chair/ns13_bench/bow
	icon_state = "bowbench_a"

/obj/structure/bed/chair/ns13_bench/bow/b
	icon_state = "bowbench_b"
	part = "b"

/obj/structure/bed/chair/ns13_bench/bow/Initialize()
	. = ..()
	name = "promenade bench"
	desc = "A steel bench with a backrest, armrests and worn blue cushions. It faces the sea."

/obj/structure/bed/chair/ns13_bench/bow/on_update_icon()
	ClearOverlays()
	icon_state = "bowbench_[part]"

/obj/structure/bed/chair/ns13_bench/bow/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Мягкая вставка на спинке и сиденье, деревянные подлокотники. Смотрит на море.")

// ----------------------------------------------------------------------------
// ДЕЗАКТИВАЦИОННЫЙ ДУШ
// ----------------------------------------------------------------------------

/// Обычный душ Bay, который к тому же смывает радиацию с того, кто под ним стоит.
/obj/structure/hygiene/shower/ns13_decon
	name = "decontamination shower"
	desc = "A shower for washing radioactive dust off. Click it to turn the water on or off, then stand under it."

/obj/structure/hygiene/shower/ns13_decon/Process(wait)
	. = ..()
	if(!on)
		return
	var/seconds = wait > 0 ? wait / 10 : 2
	for(var/mob/living/L in loc)
		if(L.radiation > 0)
			L.radiation = max(L.radiation - NSR_DECON_PER_SECOND * seconds, 0)

/obj/structure/hygiene/shower/ns13_decon/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Дезактивационный душ: смывает радиоактивную пыль. Нажмите, чтобы включить или выключить воду, и встаньте под него.")

// ----------------------------------------------------------------------------
// НАСТЕННЫЙ ДОЗИМЕТР
// ----------------------------------------------------------------------------

/obj/structure/ns13_wall_geiger
	name = "wall dosimeter"
	desc = "A dosimeter bolted to the bulkhead. Click it to check the room and yourself."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "geiger"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER

/obj/structure/ns13_wall_geiger/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/ns13_wall_geiger/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/ns13_wall_geiger/Process()
	icon_state = SSradiation.get_rads_at_turf(get_turf(src)) >= NSR_WALLGEIGER_ALARM ? "geiger_alarm" : "geiger"

/obj/structure/ns13_wall_geiger/attack_hand(mob/user)
	nsr_lang_for(user)
	var/room = round(SSradiation.get_rads_at_turf(get_turf(src)), 0.1)
	to_chat(user, SPAN_NOTICE(nsr_tr("Dosimeter. In the room: [room].", "Дозиметр. В отсеке: [room].")))
	if(isliving(user))
		var/mob/living/L = user
		var/dose = round(L.radiation, 0.1)
		if(dose > 0)
			to_chat(user, SPAN_WARNING(nsr_tr("On you: [dose]. Use the shower.", "На вас: [dose]. Идите под душ.")))
		else
			to_chat(user, SPAN_NOTICE(nsr_tr("You are clean.", "Вы чисты.")))
	return TRUE

/obj/structure/ns13_wall_geiger/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Дозиметр на переборке. Нажмите, чтобы проверить отсек и себя.")

// ----------------------------------------------------------------------------
// ЯЩИК ДЛЯ ЗАРАЖЁННОЙ ОДЕЖДЫ
// ----------------------------------------------------------------------------

/obj/structure/closet/crate/radiation/ns13_dirty
	name = "contaminated clothing bin"
	desc = "A lead-lined bin for clothes that picked up radioactive dust."

/obj/structure/closet/crate/radiation/ns13_dirty/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Освинцованный ящик для одежды, набравшей радиоактивную пыль.")

// ----------------------------------------------------------------------------
// ТАБЛО СОСТОЯНИЯ
// ----------------------------------------------------------------------------

/obj/structure/ns13_status_board
	name = "status board"
	desc = "A board with the state of the boat. Click it to read."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "board"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_WINDOW_LAYER

/obj/structure/ns13_status_board/proc/report(mob/user)
	nsr_lang_for(user)
	var/list/lines = list("<b>[nsr_tr("BOAT STATUS", "СОСТОЯНИЕ ЛОДКИ")]</b>")
	lines += nsr_tr("Depth: the sensor is not connected yet.", "Глубина: датчик ещё не подключён.")
	for(var/obj/machinery/power/sensor/S as anything in MACHINES_OF(/obj/machinery/power/sensor))
		S.check_grid_warning()
		if(!S.powernet)
			continue
		var/avail = nsr_watts(max(S.powernet.avail, 0))
		var/used = nsr_watts(max(S.powernet.viewload, 0))
		lines += nsr_tr("Grid: [avail] available, [used] used.", "Сеть: доступно [avail], нагрузка [used].")
	for(var/obj/machinery/atmospherics/unary/tank/submarine_water_tank/T in GLOB.submarine_water_tanks)
		var/units = round(T.water_units())
		lines += nsr_tr("Water tank: [units] units.", "Бак воды: [units] единиц.")
	var/percent = GLOB.submarine_bilge.percent()
	lines += nsr_tr("Bilge: [percent]% full.", "Трюм: заполнен на [percent]%.")
	to_chat(user, SPAN_NOTICE(jointext(lines, "<br>")))

/obj/structure/ns13_status_board/attack_hand(mob/user)
	report(user)
	return TRUE

/obj/structure/ns13_status_board/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Табло с состоянием лодки.")
	report(user)

// ----------------------------------------------------------------------------
// МЕСТО ПОД ГРУЗОВОЙ ЛИФТ
// ----------------------------------------------------------------------------

/obj/structure/sign/ns13_lift
	name = "cargo lift site"
	desc = "The marked floor is kept clear for a cargo lift between the decks. It is not built yet."
	icon = 'icons/obj/submarine_furniture.dmi'
	icon_state = "lift_sign"

/obj/structure/sign/ns13_lift/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Размеченное место держат свободным под грузовой лифт между палубами. Лифта пока нет.")

#undef NSR_DECON_PER_SECOND
#undef NSR_WALLGEIGER_ALARM

// ----------------------------------------------------------------------------
// СТОЙКА КИСЛОРОДА И ШКАФЫ ИНЖЕНЕРОВ
// ----------------------------------------------------------------------------

/// Та же стойка Bay, но только под кислород: в стоковом спрайте сверху нарисован плазменный баллон (замечание автора 28.12).
/obj/structure/dispenser/oxygen/ns13
	name = "oxygen tank rack"
	desc = "A storage rack for oxygen tanks. It holds up to ten of them."
	icon = 'icons/obj/submarine_dispenser.dmi'

/obj/structure/dispenser/oxygen/ns13/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Стойка под кислородные баллоны, до десяти штук.")

/// Комплект инженера лодки.
/obj/structure/closet/ns13_engineer
	name = "engineer's gear locker"
	desc = "Working kit of a boat engineer."

// Дуговой сварочный не гаснет в воде: им заделывают течи (ревизия 111).
/obj/structure/closet/ns13_engineer/WillContain()
	return list(
		/obj/item/clothing/head/hardhat,
		/obj/item/clothing/suit/storage/hazardvest,
		/obj/item/storage/belt/utility/full,
		/obj/item/clothing/gloves/insulated,
		/obj/item/clothing/glasses/meson,
		/obj/item/device/flashlight,
		/obj/item/device/multitool,
		/obj/item/weldingtool/electric/ns13_underwater,
		/obj/item/clothing/head/welding)

/obj/structure/closet/ns13_engineer/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Рабочий комплект инженера лодки.")

/// Место под инженерные скафандры: пока пустой, скафандр появится позже.
/obj/structure/closet/ns13_suit_locker
	name = "engineering suit locker"
	desc = "A tall locker with a deep diving suit, its helmet and an air tank."

/obj/structure/closet/ns13_suit_locker/WillContain()
	return list(
		/obj/item/clothing/suit/space/ns13_diving,
		/obj/item/clothing/head/helmet/space/ns13_diving,
		/obj/item/tank/oxygen,
		/obj/item/clothing/mask/breath)

/obj/structure/closet/ns13_suit_locker/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Высокий шкаф с водолазным костюмом, шлемом и баллоном.")

// ----------------------------------------------------------------------------
// ТАБЛИЧКИ ТЕХНИЧЕСКИХ КОМНАТ
// ----------------------------------------------------------------------------

/obj/structure/sign/ns13_room
	name = "maintenance room sign"
	desc = "A small plate next to the door."
	icon = 'icons/obj/submarine_signs.dmi'
	icon_state = "electric"
	var/ru_text = "Щитовая."

/obj/structure/sign/ns13_room/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Табличка у двери: [ru_text]")

/obj/structure/sign/ns13_room/electric
	desc = "ELECTRICAL: cables, cells and insulated gloves."
	ru_text = "щитовая: кабели, элементы питания, диэлектрические перчатки."

/obj/structure/sign/ns13_room/mechanic
	desc = "FITTER'S SHOP: hand tools and welding."
	icon_state = "mechanic"
	ru_text = "слесарная: инструмент и сварка."

/obj/structure/sign/ns13_room/pumps
	desc = "PUMP ROOM: water and pipes."
	icon_state = "pumps"
	ru_text = "насосная: вода и трубы."

/obj/structure/sign/ns13_room/janitor
	desc = "CLEANING: mop, bucket and soap."
	icon_state = "janitor"
	ru_text = "уборочная: швабра, ведро и мыло."

/obj/structure/sign/ns13_room/air
	desc = "AIR: canisters and a scrubber."
	icon_state = "air"
	ru_text = "воздушная: баллоны и скруббер."

/obj/structure/sign/ns13_room/spares
	desc = "SPARE PARTS."
	icon_state = "spares"
	ru_text = "склад запчастей."

// ----------------------------------------------------------------------------
// ПЕРИЛА ПОДИУМА НА НОСУ (ревизия 103): обычные перила, через них можно перелезть (щёлкнуть, перетащив себя на перила).
// ----------------------------------------------------------------------------

/obj/structure/railing/ns13_podium
	name = "podium rail"
	desc = "A polished steel railing around the edge of the podium. You could climb over it."
	icon = 'icons/obj/submarine_bow_rail.dmi'
	icon_state = "p0_0"
	anchored = TRUE
	material = MATERIAL_ALUMINIUM
	obj_flags = 0
	/// Какой кусок сплошного перила нарисован на этой клетке (колонка_ряд на подиуме): берётся из icon_state с карты.
	var/piece

/obj/structure/railing/ns13_podium/Initialize()
	piece = icon_state
	. = ..()
	name = "podium rail"
	desc = "A polished steel railing around the edge of the podium. You could climb over it."
	color = null
	if(dir == SOUTH)
		layer = ABOVE_HUMAN_LAYER

/obj/structure/railing/ns13_podium/on_update_icon()
	// Родителя не зовём: стоковые перила красятся материалом и стыкуются своими спрайтами.
	ClearOverlays()
	icon_state = piece

/obj/structure/railing/ns13_podium/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Стальные перила по краю подиума. Через них можно перелезть.")

// ----------------------------------------------------------------------------
// АВАРИЙНЫЙ ШКАФ ЛОДКИ: без лёгкого скафандра, на глубине он не спасает (ревизия 103)
// ----------------------------------------------------------------------------

/obj/structure/closet/emcloset/ns13
	desc = "A storage unit for emergency breath masks, oxygen tanks and first aid for suffocation."

/obj/structure/closet/emcloset/ns13/WillContain()
	return list(
		/obj/item/tank/oxygen_emergency = 2,
		/obj/item/clothing/mask/breath = 2,
		/obj/item/storage/toolbox/emergency,
		/obj/item/inflatable/wall = 2,
		/obj/item/device/oxycandle,
		/obj/item/storage/med_pouch/oxyloss = 2
	)

/obj/structure/closet/emcloset/ns13/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Аварийный шкаф: дыхательные маски, кислородные баллоны и аптечки от удушья.")

/// Низкий фонарный столбик у края помоста на носу: там нет стен под обычные лампы.
/obj/structure/ns13_deck_lamp
	name = "deck lamp post"
	desc = "A low steel post with a warm lamp on top."
	icon = 'icons/obj/submarine_bow_rail.dmi'
	icon_state = "post"
	anchored = TRUE
	density = FALSE

/obj/structure/ns13_deck_lamp/Initialize()
	. = ..()
	set_light(4, 0.65, "#ffe9c4")

/obj/structure/ns13_deck_lamp/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Низкий стальной столбик с тёплой лампой.")
