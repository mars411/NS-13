/*
	NS-13: ГЕРМОЗАТВОРЫ (ревизия 114, просьба автора 02.01.2027).

	В проёмах между отсеками палубы 3 стоят затворы поверх обычных дверей и переборочных люков. Обычно открыты.
	Закрываются по отдельности кнопкой у проёма (с любой стороны) или все сразу с пульта в БЩУ: мостика на палубе 3
	пока нет, пульт переедет туда, когда мостик появится. Перед закрытием гудит зуммер; на стоящего в проёме затвор
	не опускается. Питание от щитка отсека: без тока затвор стоит как стоял (открывается ломом, как бронедверь).
	Держит воду лучше всех (submarine_pressure.dm).
*/

GLOBAL_LIST_EMPTY(ns13_shutters)

/obj/machinery/door/blast/regular/ns13_shutter
	name = "hermetic shutter"
	desc = "A heavy hermetic shutter that seals the passage between two compartments."
	begins_closed = FALSE
	icon_state = "pdoor0"
	closed_layer = ABOVE_WINDOW_LAYER + 0.01
	/// Номер проёма: по нему затвор находят кнопки и пульт.
	var/shutter_id = 0
	var/closing_soon = FALSE

/obj/machinery/door/blast/regular/ns13_shutter/Initialize()
	. = ..()
	GLOB.ns13_shutters += src

/obj/machinery/door/blast/regular/ns13_shutter/Destroy()
	GLOB.ns13_shutters -= src
	return ..()

/obj/machinery/door/blast/regular/ns13_shutter/examine(mob/user)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый гермозатвор: перекрывает проход между отсеками.")

/// Можно ли сейчас двигать затвор.
/obj/machinery/door/blast/regular/ns13_shutter/proc/works()
	return !operating && !MACHINE_IS_BROKEN(src) && is_powered()

/// Команда с кнопки или пульта. TRUE: затвор послушался.
/obj/machinery/door/blast/regular/ns13_shutter/proc/command(shut)
	if(!works())
		return FALSE
	if(!shut)
		closing_soon = FALSE
		if(density)
			invoke_async(new Callback(src, TYPE_PROC_REF(/obj/machinery/door, open)))
		return TRUE
	if(density || closing_soon)
		return TRUE
	closing_soon = TRUE
	playsound(loc, NS_SND_HATCH_WARN, 60, TRUE)
	addtimer(new Callback(src, PROC_REF(finish_close)), NS_HATCH_WARN_TIME)
	return TRUE

/obj/machinery/door/blast/regular/ns13_shutter/proc/finish_close()
	if(!closing_soon)
		return
	closing_soon = FALSE
	if(density || !works())
		return
	if(locate(/mob/living) in loc)
		playsound(loc, NS_SND_DENIED, 50, FALSE)
		nsr_visible(SPAN_WARNING("\The [src] stops: someone is in the way."), SPAN_WARNING("[src] не опускается: в проёме кто-то стоит."))
		return
	invoke_async(new Callback(src, TYPE_PROC_REF(/obj/machinery/door, close)))

/// Названия отсеков по обе стороны проёма, на текущем языке.
/obj/machinery/door/blast/regular/ns13_shutter/proc/place_name()
	var/turf/T = get_turf(src)
	var/turf/first = get_step(T, WEST)
	var/turf/second = get_step(T, EAST)
	if(!istype(first, /turf/simulated/floor) || !istype(second, /turf/simulated/floor))
		first = get_step(T, NORTH)
		second = get_step(T, SOUTH)
	var/one = nsr_area_name(get_area(first))
	var/two = nsr_area_name(get_area(second))
	return (one == two) ? one : "[one] / [two]"

/// Короткое название отсека на текущем языке.
/proc/nsr_area_name(area/A)
	var/name_en = replacetext(replacetext(A.name, "\improper ", ""), "Deck 3 ", "")
	return nsr_tr(name_en, A.nsr_ru_name || name_en)

// ---------------------------------------------------------------- кнопка у проёма
/obj/machinery/ns13_shutter_button
	name = "shutter button"
	desc = "It closes and opens the hermetic shutter next to it."
	icon = 'icons/obj/structures/buttons.dmi'
	icon_state = "blastctrl"
	anchored = TRUE
	density = FALSE
	use_power = POWER_USE_OFF
	construct_state = null
	uncreated_component_parts = list(/obj/item/stock_parts/power/apc)
	can_use_tools = FALSE
	var/shutter_id = 0

/obj/machinery/ns13_shutter_button/proc/get_shutter()
	RETURN_TYPE(/obj/machinery/door/blast/regular/ns13_shutter)
	for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
		if(S.shutter_id == shutter_id)
			return S

/obj/machinery/ns13_shutter_button/physical_attack_hand(mob/user)
	var/obj/machinery/door/blast/regular/ns13_shutter/S = get_shutter()
	if(!S || !nsr_desk_powered(src) || !S.command(!S.density && !S.closing_soon))
		to_chat(user, SPAN_WARNING(nsr_trf(user, "Nothing happens.", "Ничего не происходит.")))
		return TRUE
	playsound(src, NS_SND_TRIP, 30, FALSE)
	flick("blastctrl1", src)
	return TRUE

/obj/machinery/ns13_shutter_button/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Кнопка гермозатвора рядом: опускает и поднимает его.")

// ---------------------------------------------------------------- общий пульт
/obj/item/stock_parts/circuitboard/ns13_shutters
	name = "circuit board (hermetic shutter panel)"
	build_path = /obj/machinery/computer/ns13_shutters

/obj/machinery/computer/ns13_shutters
	name = "hermetic shutter panel"
	desc = "Every hermetic shutter of the deck on one panel."
	icon_keyboard = "generic_key"
	icon_screen = "security"

/obj/machinery/computer/ns13_shutters/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Пульт гермозатворов: закрывает и открывает все сразу или по одному.")

/obj/machinery/computer/ns13_shutters/interface_interact(mob/user)
	ui_interact(user)
	return TRUE

/obj/machinery/computer/ns13_shutters/ui_interact(mob/user, ui_key = "main", datum/nanoui/ui = null, force_open = 1)
	nsr_lang_for(user)
	var/list/data = build_ui_data()
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "submarine_machine_panel.tmpl", nsr_tr("Shutters", "Затворы"), 460, 600)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(1)

/// Затворы по порядку номеров.
/proc/nsr_shutters_sorted()
	. = list()
	var/left = length(GLOB.ns13_shutters)
	for(var/id = 1 to 100)
		if(!left)
			return
		for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
			if(S.shutter_id == id)
				. += S
				left--

/obj/machinery/computer/ns13_shutters/proc/build_ui_data()
	var/list/data = list()
	data["langLabel"] = nsr_tr("Русский", "English")
	data["title"] = nsr_tr("Hermetic shutters", "Гермозатворы")
	data["note"] = nsr_tr("A button below closes an open shutter and opens a closed one. The highlighted ones are closed.", \
		"Кнопка ниже закрывает открытый затвор и открывает закрытый. Подсвеченные закрыты.")
	data["hasProgress"] = FALSE
	var/list/buttons = list()
	buttons += list(nsr_button(nsr_tr("CLOSE ALL", "ЗАКРЫТЬ ВСЕ"), "all", "close"))
	buttons += list(nsr_button(nsr_tr("Open all", "Открыть все"), "all", "open"))
	var/closed = 0
	var/dead = 0
	var/number = 0
	for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in nsr_shutters_sorted())
		number++
		if(S.density)
			closed++
		var/no_power = MACHINE_IS_BROKEN(S) || !S.is_powered()
		if(no_power)
			dead++
		var/state = no_power ? nsr_tr("NO POWER", "НЕТ ТОКА") : (S.density ? nsr_tr("closed", "закрыт") : nsr_tr("open", "открыт"))
		buttons += list(nsr_button("[number]. [S.place_name()]: [state]", "one", "[S.shutter_id]", no_power, S.density))
	var/list/rows = list()
	rows += list(nsr_row(nsr_tr("Closed:", "Закрыто:"), nsr_tr("[closed] of [number]", "[closed] из [number]"), closed ? "average" : "good"))
	if(dead)
		rows += list(nsr_row(nsr_tr("Not answering:", "Не отвечают:"), "[dead]", "bad"))
	data["rows"] = rows
	data["buttons"] = buttons
	return data

/obj/machinery/computer/ns13_shutters/OnTopic(mob/user, list/href_list)
	. = ..()
	if(. != TOPIC_NOACTION)
		return
	nsr_lang_for(user)
	switch(href_list["action"])
		if("lang")
			nsr_lang_toggle(user)
			SSnano.close_user_uis(user, src, "main")
			ui_interact(user)
			return TOPIC_HANDLED
		if("all")
			var/shut = (href_list["arg"] == "close")
			for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
				S.command(shut)
			return TOPIC_REFRESH
		if("one")
			var/id = text2num(href_list["arg"])
			for(var/obj/machinery/door/blast/regular/ns13_shutter/S as anything in GLOB.ns13_shutters)
				if(S.shutter_id == id)
					S.command(!S.density && !S.closing_soon)
			return TOPIC_REFRESH
