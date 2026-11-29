/*
	ГУДЯЩИЕ ЛАМПЫ (ревизия 35)

	Пожелание автора: лампы гудят, как в NuPhase. Там это делает общий механизм composite_sound, в NS-13 его нет,
	поэтому здесь лёгкая версия под одну задачу.

	Как работает. Одна общая подсистема (SSlight_hum) раз в NS_LIGHT_HUM_LENGTH десятых секунды берёт случайную запись из четырёх
	и проигрывает её от каждой включённой лампы, которая стоит рядом с клиентом (в радиусе NS_LIGHT_HUM_RANGE клеток).
	Лампы далеко от игроков ничего не делают, так что стоимость растёт с числом игроков, а не ламп.
	Записи идут как «ambiance»: игрок, отключивший фоновые звуки в настройках, гула не слышит.

	Запись в оригинале длится 4,99 с, интервал 4,8 с, поэтому петля идёт без дырок (с небольшим наложением, как у NuPhase).
	Громкость NS_LIGHT_HUM_VOLUME и слышимость (extrarange -5, то есть только рядом с лампой) взяты оттуда же.

	Звуки: sound/machines/lights/buzz1-4.ogg. Источник: NuPhase-2026 (коммит d30f871), buzz1-4.wav, у нас перекодированы
	в моно ogg (160 КБ вместо 3,4 МБ). Подробности и лицензии: README, раздел «Заимствованные ресурсы».

	Громкость файлов (ревизия 40). Оригиналы очень тихие: средняя громкость около -57 дБ, пик -43 дБ (обычные звуки игры
	около -25...-30 дБ). В ревизии 35 мы перекодировали их как есть, и автор гула в игре не услышал. Теперь каждый файл
	усилен до средней громкости около -26 дБ (ffmpeg -ac 1 -af volume=<усиление> -c:a libvorbis -q:a 1; усиление 28...32 дБ
	от оригинального wav, пик остаётся ниже -11 дБ, обрезания нет). Если гул громковат или тиховат, меняйте NS_LIGHT_HUM_VOLUME.

	Ревизия 45. Автор и после 40 гула не услышал. Файлы проверены (средняя -26 дБ, пик -12 дБ, 5 секунд), поэтому громкость в игре поднята с 30 до 50, а для поиска причины добавлена команда «NS-13 Hum Test» (вкладка OOC): она показывает, работает ли цикл, сколько ламп рядом горит,
	включена ли у игрока настройка «Play ambience» (без неё гул молчит), не глух ли он, какое давление воздуха (при низком звук тише), и проигрывает два пробных звука.

	Ревизия 47. Автор услышал оба пробных звука, а сам гул нет. Причина в цикле: он сидел на таймере TIMER_LOOP, а стоковый SStimer стирает
	всю очередь, если проход закончился на сработавшем таймере (LIST_RESIZE(queue, 0)), вместе с только что перепоставленным таймером гула.
	Цикл теперь отдельная подсистема SSlight_hum, команда проверки показывает, сколько раз она сработала и сколько ламп играло в последний раз.
*/

// Константы вынесены в _submarine_defines.dm: Dream Maker подключает файлы по алфавиту, и макрос должен быть известен до первого использования.

/// Подсистема гула (ревизия 47). Раньше цикл сидел на таймере с TIMER_LOOP, но у стокового /datum/controller/subsystem/timer есть
/// ошибка: если после прохода в очереди были только сработавшие таймеры, он делает LIST_RESIZE(queue, 0) и стирает ещё и заново
/// поставленные в этом же проходе, в том числе сам повторяющийся таймер гула. В тихой комнате (лаборатория, мало других таймеров)
/// гул срабатывал один раз и умирал. Отдельная подсистема от таймера не зависит.
SUBSYSTEM_DEF(light_hum)
	name = "Light Hum"
	flags = SS_NO_INIT
	wait = NS_LIGHT_HUM_LENGTH

	var/list/sounds = list('sound/machines/lights/buzz1.ogg', 'sound/machines/lights/buzz2.ogg', 'sound/machines/lights/buzz3.ogg', 'sound/machines/lights/buzz4.ogg')
	/// Сколько ламп играло в последний раз (для UpdateStat и команды проверки).
	var/lamps_last = 0

/datum/controller/subsystem/light_hum/UpdateStat(time)
	if (PreventUpdateStat(time))
		return ..()
	..("[lamps_last] lamps")

/datum/controller/subsystem/light_hum/fire(resumed, no_mc_tick)
	var/list/hummers = list()
	for(var/mob/M in GLOB.player_list)
		if(!M.client)
			continue
		var/turf/T = get_turf(M)
		if(!T)
			continue
		for(var/obj/machinery/light/L in range(NS_LIGHT_HUM_RANGE, T))
			if(L.on)
				hummers |= L
	lamps_last = length(hummers)
	if(!lamps_last)
		return
	var/hum_sound = pick(sounds)
	for(var/obj/machinery/light/L as anything in hummers)
		playsound(L, hum_sound, NS_LIGHT_HUM_VOLUME, 0, NS_LIGHT_HUM_EXTRARANGE, is_ambiance = 1)

/// Проверка гула (ревизия 45): говорит, что видит цикл, и проигрывает два пробных звука. Нужна, потому что с сервера не видно,
/// слышит ли игрок гул: лампы могут не гудеть из-за настройки «Play ambience», глухоты, низкого давления воздуха или удалённости.
/client/verb/ns13_hum_test()
	set name = "NS-13 Hum Test"
	set category = "OOC"
	set desc = "Check why the lamp hum may be inaudible and play two test sounds."

	if(!mob)
		return
	var/mob/M = mob
	var/turf/T = get_turf(M)
	if(!T)
		return
	nsr_lang_for(M)
	var/lamps_in_range = 0
	var/lamps_on = 0
	var/obj/machinery/light/nearest
	for(var/obj/machinery/light/L in range(NS_LIGHT_HUM_RANGE, T))
		lamps_in_range++
		if(L.on)
			lamps_on++
			if(!nearest || get_dist(L, T) < get_dist(nearest, T))
				nearest = L
	var/ambience = M.get_preference_value(/datum/client_preference/play_ambiance) == GLOB.PREF_YES
	var/datum/gas_mixture/env = T.return_air()
	var/pressure = env ? round(env.return_pressure()) : 0
	var/near_text_en = nearest ? "[get_dist(nearest, T)] tiles away" : "none"
	var/near_text_ru = nearest ? "в [get_dist(nearest, T)] клетках" : "нет"
	to_chat(src, SPAN_NOTICE(nsr_tr(
		"Lamp hum check: hum subsystem [SSlight_hum.times_fired ? "fired [SSlight_hum.times_fired] times, last [round((world.time - SSlight_hum.last_fire) / 10)] s ago, [SSlight_hum.lamps_last] lamps played" : "has NOT fired yet"]; lamps within [NS_LIGHT_HUM_RANGE] tiles: [lamps_in_range] ([lamps_on] lit); nearest lit lamp: [near_text_en]; setting 'Play ambience': [ambience ? "on" : "OFF (this silences the hum)"]; hearing: [M.get_sound_volume_multiplier() ? "normal" : "DEAF"]; air pressure here: [pressure] kPa (below 101 the sound gets quieter).",
		"Проверка гула ламп: подсистема гула [SSlight_hum.times_fired ? "сработала [SSlight_hum.times_fired] раз, последний раз [round((world.time - SSlight_hum.last_fire) / 10)] с назад, играло ламп: [SSlight_hum.lamps_last]" : "ещё НЕ срабатывала"]; ламп в радиусе [NS_LIGHT_HUM_RANGE] клеток: [lamps_in_range] (горит [lamps_on]); ближайшая горящая лампа: [near_text_ru]; настройка «Play ambience»: [ambience ? "включена" : "ВЫКЛЮЧЕНА (из-за неё гула не слышно)"]; слух: [M.get_sound_volume_multiplier() ? "нормальный" : "ГЛУХОЙ"]; давление воздуха здесь: [pressure] кПа (ниже 101 звук тише).")))
	to_chat(src, SPAN_NOTICE(nsr_tr(
		"Test sound 1 plays now (plain sound at full volume). Test sound 2 plays in 6 seconds exactly as a lamp plays the hum, from the nearest lit lamp. Tell me which of them you heard.",
		"Пробный звук 1 играет сейчас (обычный звук на полной громкости). Пробный звук 2 через 6 секунд точно так, как гудит лампа, от ближайшей горящей лампы. Скажите, какие из них слышно.")))
	M.playsound_local(T, 'sound/machines/lights/buzz1.ogg', 100, 0)
	sleep(60)
	if(nearest && !QDELETED(nearest))
		playsound(nearest, 'sound/machines/lights/buzz2.ogg', NS_LIGHT_HUM_VOLUME, 0, NS_LIGHT_HUM_EXTRARANGE, is_ambiance = 1)
