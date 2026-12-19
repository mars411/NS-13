/*
	ПОСЛЕДСТВИЯ АВАРИИ РЕАКТОРА: ОБЛОМКИ, КОРИУМ, ОТХОДЫ (ревизия 68, идея Е9)

	Решение автора (ревизия 6, п. 1): авария не должна ставить точку, реактор можно расчистить и перестроить. Эта ревизия делает расчистку.
	Корпус реактора в броне, взрыв его не удаляет (ex_act ниже): ядро и секции остаются разрушенными (ruptured или melted, как и раньше), а вокруг появляются:
	 - обломки (после разрыва сосуда и после взрывного расплава): кучки, которые фонят и не смываются;
	 - кориум (после расплава): горячий жжёт ноги и фонит сильно, через NSR_CORIUM_COOL_TIME застывает в шлак, который фонит слабее.
	Убирают лопатой: кучка или шлак превращаются в куски радиоактивных отходов, куски кладут в свинцовые контейнеры
	(NSR_WASTE_PER_CONTAINER штук в один), полный контейнер запечатывается и почти не фонит. Грузового дрона для отправки отходов на ЦК пока нет, контейнеры копятся у реактора.
	Перестройка самого реактора после расчистки: submarine_rebuild.dm (ревизия 69). Все числа черновые [TBD], лежат в _submarine_defines.dm.
*/

// ----------------------------------------------------------------------------
// РЕАКТОР ПОСЛЕ АВАРИИ
// ----------------------------------------------------------------------------

/// Броня: взрыв, в том числе собственный, корпус не разрушает. Авария ломает реактор логикой (ruptured, melted), а не удалением.
/obj/machinery/submarine_reactor_core/ex_act(severity)
	return

/obj/machinery/submarine_reactor_section/ex_act(severity)
	return

/// Клетка подходит для обломков и кориума: настоящий пол без плотных предметов.
/proc/nsr_aftermath_spot(turf/T)
	if(!istype(T, /turf/simulated/floor))
		return FALSE
	for(var/atom/movable/A in T)
		if(A.density)
			return FALSE
	return TRUE

/// Запланировать последствия аварии: обломки и кориум появятся чуть позже взрыва, чтобы взрыв не смёл их сам.
/obj/machinery/submarine_reactor_core/proc/schedule_aftermath(debris, corium)
	addtimer(new Callback(src, PROC_REF(spawn_aftermath), debris, corium), NSR_AFTERMATH_DELAY)

/// Рассыпает обломки (debris штук) и кориум (corium клеток, ближайшие к ядру) вокруг него. Только клетки той же комнаты.
/obj/machinery/submarine_reactor_core/proc/spawn_aftermath(debris, corium)
	if(QDELETED(src))
		return
	var/turf/center = get_turf(src)
	if(!center)
		return
	for(var/obj/machinery/submarine_reactor_section/S in sections)
		S.color = NSR_WRECK_COLOR
	var/area/home = get_area(center)
	var/list/spots = list()
	for(var/turf/T in range(NSR_DEBRIS_RANGE, center))
		if(get_area(T) == home && nsr_aftermath_spot(T))
			spots += T
	for(var/i in 1 to corium)
		var/turf/best
		for(var/turf/T in spots)
			if(!best || get_dist(T, center) < get_dist(best, center))
				best = T
		if(!best)
			break
		new /obj/decal/cleanable/submarine_hazard/corium(best)
		spots -= best
	for(var/i in 1 to debris)
		var/turf/T = length(spots) ? pick(spots) : null
		if(!T)
			break
		new /obj/decal/cleanable/submarine_hazard/debris(T)
	if(corium)
		nsr_visible(SPAN_DANGER("Molten metal creeps out of the wrecked reactor and glows on the floor."), SPAN_DANGER("Расплавленный металл вытекает из разрушенного реактора и светится на полу."))
	else
		nsr_visible(SPAN_DANGER("Twisted, glowing debris is scattered all around the wrecked reactor."), SPAN_DANGER("Вокруг разрушенного реактора разбросаны искорёженные раскалённые обломки."))

// ----------------------------------------------------------------------------
// ОБЩЕЕ ДЛЯ ОБЛОМКОВ И КОРИУМА
// ----------------------------------------------------------------------------

/// Радиоактивная куча на полу: фонит, не смывается ни водой, ни шваброй, убирается лопатой в куски отходов.
/obj/decal/cleanable/submarine_hazard
	gender = PLURAL
	weather_sensitive = FALSE
	/// Сила излучения (единицы SSradiation).
	var/rads = 0
	/// Сколько кусков отходов получится из кучки.
	var/waste_yield = 1

/obj/decal/cleanable/submarine_hazard/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/decal/cleanable/submarine_hazard/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/decal/cleanable/submarine_hazard/Process(wait)
	if(rads > 0)
		SSradiation.radiate(src, rads)

/// Вода и швабра эту грязь не берут.
/obj/decal/cleanable/submarine_hazard/water_act(depth)
	return

/obj/decal/cleanable/submarine_hazard/clean_blood(ignore = 0)
	return

/// TRUE, если сгребать сейчас нельзя (горячий кориум). Причину сообщает сам.
/obj/decal/cleanable/submarine_hazard/proc/dig_blocked(mob/living/user)
	return FALSE

/obj/decal/cleanable/submarine_hazard/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(!istype(tool, /obj/item/shovel))
		return ..()
	if(dig_blocked(user))
		return TRUE
	user.nsr_visible(SPAN_NOTICE("\The [user] starts shovelling \the [src]."), SPAN_NOTICE("[user] начинает сгребать лопатой [src]."))
	if(!NSR_DO_AFTER(user, NSR_DIG_TIME, src) || QDELETED(src) || dig_blocked(user))
		return TRUE
	var/turf/T = get_turf(src)
	for(var/i in 1 to waste_yield)
		new /obj/item/submarine_waste(T)
	user.nsr_visible(SPAN_NOTICE("\The [user] shovels \the [src] into lumps of radioactive waste."), SPAN_NOTICE("[user] сгребает [src] в куски радиоактивных отходов."))
	qdel(src)
	return TRUE

// ----------------------------------------------------------------------------
// ОБЛОМКИ
// ----------------------------------------------------------------------------

/obj/decal/cleanable/submarine_hazard/debris
	name = "reactor debris"
	desc = "Twisted, irradiated chunks of the reactor vessel and its internals. A shovel clears them into lumps of waste that go into a lead container."
	// Временный спрайт ассистента (icons/obj/submarine_corium.dmi, tools/corium_art.py в архиве): светлые рваные куски металла с тёмной обводкой, чтобы их было видно на тёмном полу.
	icon = 'icons/obj/submarine_corium.dmi'
	icon_state = "debris"
	rads = NSR_DEBRIS_RADS
	waste_yield = NSR_DEBRIS_WASTE

// ----------------------------------------------------------------------------
// КОРИУМ
// ----------------------------------------------------------------------------

/// Остывший или горячий расплав активной зоны. Горячий светится и жжёт ноги, через время застывает в шлак. Сгребать можно только шлак.
/obj/decal/cleanable/submarine_hazard/corium
	name = "molten corium"
	desc = "A glowing puddle of melted fuel and metal from the reactor core. It burns whatever touches it, it is deadly radioactive and it slowly creeps outward while it is molten. Wait until it hardens."
	// Временный спрайт ассистента (icons/obj/submarine_corium.dmi): яркая лужа с тёмной коркой по краю, четыре кадра. Прежнее едва заметное свечение из стока автор не видел (19.12).
	icon = 'icons/obj/submarine_corium.dmi'
	icon_state = "hot"
	light_range = 3
	light_power = 1
	light_color = "#ff6a1a"
	rads = NSR_CORIUM_RADS
	waste_yield = NSR_CORIUM_WASTE
	/// TRUE, пока кориум горячий.
	var/hot = TRUE
	/// Сколько секунд осталось до застывания.
	var/heat_left = NSR_CORIUM_COOL_TIME
	/// TRUE, пока кориум ещё может прожечь пол. Кориум, который уже протёк вниз, пол внизу не прожигает (ревизия 73).
	var/can_burn_through = TRUE
	/// Сколько секунд кориум лежит горячим. Прожиг пола считает по нему, а не по heat_left: вода сокращает heat_left, но прожечь пол быстрее не заставляет (ревизия 76).
	var/hot_age = 0
	var/next_sizzle = 0
	/// Сколько раз эта лужа ещё растечётся на соседнюю клетку (ревизия 87). У начальных луж NSR_CORIUM_SPREADS, у растёкшихся 0.
	var/spreads_left = NSR_CORIUM_SPREADS
	/// Во сколько секунд горячего возраста лужа растечётся в следующий раз.
	var/next_spread = NSR_CORIUM_SPREAD_TIME

/obj/decal/cleanable/submarine_hazard/corium/Process(wait)
	..()
	if(!hot)
		return
	var/dt = 2
	if(wait > 0)
		dt = clamp(wait / 10, 0.5, 5)
	heat_left -= dt
	hot_age += dt
	// Ревизия 76: пол залит водой, кориум остывает сам.
	var/turf/here = get_turf(src)
	if(here && here.get_fluid_depth() >= NSR_CORIUM_FLOOD_DEPTH)
		cool_by_water(dt * NSR_CORIUM_FLOOD_RATE)
		if(!hot)
			return
	if(can_burn_through && hot_age >= NSR_CORIUM_BURN_TIME)
		burn_through()
		if(QDELETED(src))
			return
	if(spreads_left > 0 && hot_age >= next_spread)
		spread()
	if(heat_left <= 0)
		harden()

/// Растекание (ревизия 87, хвосты кориума): горячая лужа раз в NSR_CORIUM_SPREAD_TIME секунд ползёт на соседнюю клетку той же комнаты, куда можно встать
/// и где ещё нет кориума. Растёкшаяся лужа тоньше: даёт меньше отходов, не прожигает пол и сама дальше не ползёт, застывает вместе с родительской.
/// Кого накрыло, тот обжигает ноги. Залитая водой клетка остужает кориум сама (Process), так что вода останавливает и растекание.
/obj/decal/cleanable/submarine_hazard/corium/proc/spread()
	var/turf/here = get_turf(src)
	if(!here)
		spreads_left = 0
		return
	var/area/home = get_area(here)
	var/list/free_spots = list()
	for(var/spread_dir in GLOB.cardinal)
		var/turf/spread_turf = get_step(here, spread_dir)
		if(!spread_turf || get_area(spread_turf) != home || !nsr_aftermath_spot(spread_turf))
			continue
		if(locate(/obj/decal/cleanable/submarine_hazard/corium) in spread_turf)
			continue
		free_spots += spread_turf
	if(!length(free_spots))
		spreads_left = 0
		return
	var/turf/target_turf = pick(free_spots)
	var/obj/decal/cleanable/submarine_hazard/corium/child = new(target_turf)
	child.spreads_left = 0
	child.can_burn_through = FALSE
	child.waste_yield = NSR_CORIUM_SPREAD_WASTE
	child.heat_left = heat_left
	child.hot_age = hot_age
	spreads_left--
	next_spread = hot_age + NSR_CORIUM_SPREAD_TIME
	nsr_visible(SPAN_DANGER("The molten corium creeps onto the next tile."), SPAN_DANGER("Расплавленный кориум ползёт на соседнюю клетку."))
	for(var/mob/living/carbon/human/burned in target_turf)
		child.burn_feet(burned)

/// Ожог ног о горячий кориум. Теплозащитная обувь или костюм (защита от температуры NSR_CORIUM_TEMP на ноге) ногу от ожога спасает (ревизия 87).
/obj/decal/cleanable/submarine_hazard/corium/proc/burn_feet(mob/living/carbon/human/victim)
	var/heat_guard = victim.get_heat_protection_flags(NSR_CORIUM_TEMP)
	var/foot_burned = FALSE
	if(!(heat_guard & FOOT_LEFT))
		victim.apply_damage(NSR_CORIUM_BURN, DAMAGE_BURN, BP_L_FOOT)
		foot_burned = TRUE
	if(!(heat_guard & FOOT_RIGHT))
		victim.apply_damage(NSR_CORIUM_BURN, DAMAGE_BURN, BP_R_FOOT)
		foot_burned = TRUE
	if(foot_burned)
		to_chat(victim, SPAN_DANGER(nsr_trf(victim, "The molten mass burns your feet!", "Расплавленная масса обжигает вам ноги!")))
	else
		to_chat(victim, SPAN_NOTICE(nsr_trf(victim, "Your heat-proof boots hold against the molten mass.", "Теплозащитная обувь держит расплавленную массу.")))

/// Прожиг пола (решение автора 10.12, ревизия 73): горячий кориум прожигает пол на одну палубу вниз и не глубже. Он не исчезает:
/// остаётся внизу (там та же горячая лужа с тем, сколько ей осталось), но пол внизу уже не прожигает. Одна попытка. Если ниже нет палубы
/// или клетка внизу занята, ничего не происходит. На карте сейчас одна палуба, поэтому пока это заложено, но не срабатывает.
/obj/decal/cleanable/submarine_hazard/corium/proc/burn_through()
	can_burn_through = FALSE
	var/turf/T = get_turf(src)
	if(!T || !HasBelow(T.z) || !istype(T, /turf/simulated/floor))
		return
	var/turf/below = GetBelow(T)
	if(!below || !nsr_aftermath_spot(below))
		return
	var/obj/decal/cleanable/submarine_hazard/corium/lower = new(below)
	lower.can_burn_through = FALSE
	lower.heat_left = heat_left
	nsr_visible(SPAN_DANGER("The molten mass burns through the floor and pours down to the deck below!"), SPAN_DANGER("Расплавленная масса прожигает пол и стекает на палубу ниже!"))
	T.ChangeTurf(/turf/simulated/open)
	qdel(src)

/// Вода на горячем кориуме (ревизия 76, просьба автора: остудить быстро водой из стакана и огнетушителем). Каждая единица воды сокращает время застывания на NSR_CORIUM_WATER_COOL секунд,
/// вода вскипает в пар. Хватает воды, и кориум застывает сразу. Зовут: ёмкость с водой (use_tool ниже), струя огнетушителя и брызги (water touch_obj), залитый пол (Process).
/obj/decal/cleanable/submarine_hazard/corium/proc/cool_by_water(amount)
	if(!hot || amount <= 0)
		return
	heat_left -= amount * NSR_CORIUM_WATER_COOL
	var/turf/T = get_turf(src)
	if(T)
		T.assume_gas(GAS_STEAM, amount * NSR_CORIUM_STEAM_MOLES, NSR_CORIUM_STEAM_TEMP)
	if(world.time >= next_sizzle)
		next_sizzle = world.time + 3 SECONDS
		playsound(src, NS_SND_SIZZLE, 60, TRUE)
	if(heat_left <= 0)
		harden()
		nsr_visible(SPAN_NOTICE("The water hisses and the molten corium crusts over into hard black slag."), SPAN_NOTICE("Вода шипит, и расплавленный кориум застывает твёрдым чёрным шлаком."))

/// Ёмкость с водой (стакан, мензурка, ведро): вылить на горячий кориум.
/obj/decal/cleanable/submarine_hazard/corium/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(!hot || !istype(tool, /obj/item/reagent_containers) || !tool.reagents)
		return ..()
	if(!(tool.atom_flags & ATOM_FLAG_OPEN_CONTAINER))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "\The [tool] is closed. Open it first.", "[tool] закрыта. Сначала откройте.")))
		return TRUE
	var/water = tool.reagents.get_reagent_amount(/datum/reagent/water)
	if(water < 1)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "There is no water in \the [tool].", "В [tool] нет воды.")))
		return TRUE
	var/take = min(water, NSR_CORIUM_POUR)
	tool.reagents.remove_reagent(/datum/reagent/water, take)
	user.nsr_visible(SPAN_WARNING("\The [user] pours water from \the [tool] over \the [src]."), SPAN_WARNING("[user] выливает воду из [tool] на [src]."), SPAN_NOTICE("You pour water from \the [tool] over \the [src]."), SPAN_NOTICE("Вы выливаете воду из [tool] на [src]."))
	cool_by_water(take)
	return TRUE

/// Кориум застыл: перестаёт светиться и жечь, фонит слабее, теперь его можно сгребать.
/obj/decal/cleanable/submarine_hazard/corium/proc/harden()
	hot = FALSE
	name = "hardened corium"
	desc = "A hard black crust of melted fuel and metal. It is still radioactive. A shovel can break it into lumps of waste."
	icon = 'icons/obj/submarine_corium.dmi'
	icon_state = "slag"
	set_light(0)
	rads = NSR_CORIUM_SLAG_RADS

/obj/decal/cleanable/submarine_hazard/corium/dig_blocked(mob/living/user)
	if(!hot)
		return FALSE
	to_chat(user, SPAN_WARNING(nsr_trf(user, "The corium is still molten. Wait until it hardens.", "Кориум ещё расплавлен. Подождите, пока он застынет.")))
	return TRUE

/obj/decal/cleanable/submarine_hazard/corium/Crossed(atom/movable/AM)
	. = ..()
	if(!hot || !istype(AM, /mob/living/carbon/human))
		return
	burn_feet(AM)

// ----------------------------------------------------------------------------
// ОТХОДЫ И КОНТЕЙНЕРЫ
// ----------------------------------------------------------------------------

/// Кусок радиоактивных отходов. Лежа и в руках фонит. В контейнер кладётся предметом, контейнер запечатывается, когда набирается полный.
/obj/item/submarine_waste
	name = "radioactive waste"
	desc = "A heavy, irradiated lump of reactor wreckage. Do not keep it close: put it into a lead waste container."
	// Временный спрайт ассистента (icons/obj/submarine_corium.dmi): серый кусок с жёлто-зелёными крапинками.
	icon = 'icons/obj/submarine_corium.dmi'
	icon_state = "waste"
	w_class = ITEM_SIZE_LARGE

/obj/item/submarine_waste/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/item/submarine_waste/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/submarine_waste/Process()
	SSradiation.radiate(src, NSR_WASTE_RADS)

/// Свинцовая бочка для отходов. Держит NSR_WASTE_PER_CONTAINER кусков, полная запечатывается. Тяжёлая, таскается за руку (Ctrl+клик).
/obj/structure/submarine_waste_container
	name = "lead waste container"
	desc = "A heavy lead-lined barrel for radioactive waste. It holds a few lumps and is sealed shut when full. Drag it with Ctrl+click."
	// Временный спрайт: бочка из стокового Бэя, окрашенная в свинцовый.
	icon = 'icons/obj/structures/liquid_tanks.dmi'
	icon_state = "weldtank"
	color = "#6b6b75"
	density = TRUE
	anchored = FALSE
	/// Сколько кусков отходов внутри.
	var/stored = 0
	/// TRUE, когда контейнер полон и запечатан.
	var/sealed = FALSE

/obj/structure/submarine_waste_container/Initialize()
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/submarine_waste_container/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/// Свинец почти глушит излучение, но не совсем.
/obj/structure/submarine_waste_container/Process()
	if(stored > 0)
		SSradiation.radiate(src, stored * NSR_WASTE_CONTAINER_RADS)

/obj/structure/submarine_waste_container/examine(mob/user, distance)
	. = ..()
	if(distance <= 3)
		if(sealed)
			to_chat(user, nsr_trf(user, "It is full and sealed shut.", "Он полон и запечатан."))
		else
			to_chat(user, nsr_trf(user, "It holds [stored] of [NSR_WASTE_PER_CONTAINER] lumps of waste.", "Внутри [stored] из [NSR_WASTE_PER_CONTAINER] кусков отходов."))

/obj/structure/submarine_waste_container/use_tool(obj/item/tool, mob/living/user, list/click_params)
	if(!istype(tool, /obj/item/submarine_waste))
		return ..()
	if(sealed)
		to_chat(user, SPAN_WARNING(nsr_trf(user, "The container is full and sealed shut.", "Контейнер полон и запечатан.")))
		return TRUE
	if(!user.unEquip(tool))
		return TRUE
	qdel(tool)
	stored++
	if(stored >= NSR_WASTE_PER_CONTAINER)
		sealed = TRUE
		user.nsr_visible(SPAN_NOTICE("\The [user] puts the last lump into \the [src] and seals the lid."), SPAN_NOTICE("[user] кладёт последний кусок в [src] и запечатывает крышку."))
	else
		user.nsr_visible(SPAN_NOTICE("\The [user] puts a lump of waste into \the [src]."), SPAN_NOTICE("[user] кладёт кусок отходов в [src]."))
	return TRUE

/// Ящик с лопатами для расчистки аварии.
/obj/structure/closet/crate/submarine_cleanup
	name = "accident cleanup crate"
	desc = "Shovels for clearing reactor debris and corium after an accident. Lead waste containers stand next to it."
	closet_appearance = /singleton/closet_appearance/crate/radiation

/obj/structure/closet/crate/submarine_cleanup/WillContain()
	return list(/obj/item/shovel = 2)
