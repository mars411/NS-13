/*
	РУССКИЕ ОПИСАНИЯ ПРЕДМЕТОВ ЭНЕРГОУСТАНОВКИ (ревизия 42)

	Английский desc выводит родитель, русский идёт следующей строкой у тех, у кого включён русский (nsr_examine_ru, язык по ckey,
	как у частей стола). Описания, которые меняются по ходу игры (снятая плита, износ стержня, содержимое мешка, нагрузка стенда),
	собираются здесь по состоянию. У предметов, у которых examine уже был (парогенератор, насосы, труба, компенсатор, влагоотделитель),
	русская строка добавлена в их examine. Названия предметов не переводятся: они одни на всех игроков.
*/

/obj/machinery/rotating_alarm/submarine/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Вращающийся маяк, подключённый к табло тревог установки. Жёлтый цвет означает предупреждение, красный аварию. Сирена молчит, когда тревогу подтвердили на пульте. Нажмите на маяк, чтобы подтвердить тревогу.")

/obj/machinery/door/submarine_hatch/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Массивный подлодочный герметичный люк. Штурвал вращает запорный механизм: это небыстро, но питание не нужно.")

/obj/item/submarine_ore_sack/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	if(nsr_is_ru())
		var/list/parts = list()
		for(var/type in nsr_ore_types)
			if(ore[type] > 0)
				var/list/info = nsr_ore_types[type]
				parts += "[ore[type]] [info["ru"]]"
		to_chat(user, "Мешок конкреций со дна: [length(parts) ? jointext(parts, ", ") : "пуст"]. Высыпьте его в центрифугу изотопов.")

/obj/machinery/submarine_dredge/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Всасывающий манипулятор на килевом люке. Пока работает, сгребает конкреции со дна в бункер. Нажмите на него, чтобы открыть управление.")

/obj/machinery/submarine_centrifuge/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Каскад ультрацентрифуг, который очищает конкреции со дна, разделяет изотопы и отливает ТВЭЛы. Высыпьте в него мешок конкреций, ТВЭЛ выходит спереди.")

/obj/item/submarine_fuel_element/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Герметичный ТВЭЛ для реактора подлодки.")

/obj/structure/closet/crate/submarine_fuel/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Свинцовый ящик с запасными ТВЭЛами и стержнями СУЗ для реактора.")

/obj/item/submarine_control_rod/examine(mob/user, distance)
	. = ..()
	nsr_lang_for(user)
	if(nsr_is_ru())
		var/list/type_info = nsr_rod_types[rod_material]
		var/adj = type_info ? type_info["ru"] : "неизвестный"
		var/hint = type_info ? type_info["hint_ru"] : ""
		var/state_text = "Новый."
		if(wear >= NSR_ROD_JAM_WEAR)
			state_text = "Изношен до предела и заклинит в приводе."
		else if(wear >= NSR_ROD_WEAR_WARN)
			state_text = "Сильно изношен: пора менять."
		else if(wear > 0)
			state_text = "Есть износ."
		to_chat(user, "[capitalize(adj)] стержень СУЗ для реактора подлодки. [hint] [state_text][wear >= NSR_ROD_RADS_WEAR ? " Активирован нейтронами и фонит: чем больше износ, тем сильнее." : ""]")

/obj/structure/submarine_reactor_plate/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлая свинцово-композитная броневая плита, снятая с секции реактора. Тащите её Ctrl+кликом. Оставьте плиту рядом с секцией и используйте на секции гаечный ключ, чтобы прикрутить её обратно.")

/obj/machinery/submarine_reactor_section/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, casing_open ? "Броневая плита снята. Сквозь открытый каркас видны топливные каналы, трубы теплоносителя и голая стенка сосуда, излучение здесь намного сильнее. Прикрутите плиту обратно гаечным ключом." : "Тяжёлая секция сосуда реактора в свинцово-композитной броне. Броневая плита держится на болтах.")
	// Ревизия 69: состояние перестройки разрушенного реактора.
	if(core && !QDELETED(core) && core.is_dead())
		to_chat(user, SPAN_NOTICE(nsr_trf(user, core.rebuild_status_text(FALSE), core.rebuild_status_text(TRUE))))

/obj/machinery/submarine_reactor_core/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, casing_open ? "Броневая плита ядра снята. Приводы стержней СУЗ, топливные каналы и трубы теплоносителя сосуда оголены, излучение здесь намного сильнее. Прикрутите плиту обратно гаечным ключом." : "Сердце подлодки. Вода кипит вокруг топливных стержней, а пар идёт к турбине.")
	// Ревизия 69: состояние перестройки разрушенного реактора.
	if(is_dead())
		to_chat(user, SPAN_NOTICE(nsr_trf(user, rebuild_status_text(FALSE), rebuild_status_text(TRUE))))

/obj/machinery/atmospherics/unary/tank/submarine_reactor_steam_port/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Паровой выход сосуда реактора. Здесь выходит перегретый пар под высоким давлением.")

/obj/machinery/atmospherics/unary/tank/submarine_feed_inlet/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Питательный вход сосуда реактора. Здесь кончается линия насоса.")

/obj/machinery/atmospherics/pipe/simple/visible/submarine_water/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Метровый отрезок трубы с водой.")

/obj/machinery/atmospherics/binary/submarine_condenser/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Охлаждает пар о холодное море за корпусом и превращает его обратно в воду. Пар входит сзади.")

/obj/machinery/atmospherics/binary/submarine_feed_pump/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Гонит воду по трубе к сосуду реактора против давления пара. Нужно электропитание.")

/obj/machinery/computer/submarine_reactor_console/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый пульт с кнопками стержней СУЗ, питательного насоса и аварийной защиты SCRAM. Стержни задают, сколько пара делает реактор, насос снабжает его водой, а SCRAM роняет все стержни разом.")

/obj/machinery/atmospherics/binary/submarine_turbine_section/examine(mob/user, distance)
	. = ..()
	var/base_ru = "Одна секция паровой турбины. Пар входит сзади, расширяется на лопатках и выходит холоднее и под меньшим давлением."
	if(broken)
		if(!wreck_cleared)
			nsr_examine_ru(user, "[base_ru] Это груда обломков: ротор разорван. Вырежьте обломки сваркой, чтобы начать перестройку.")
		else
			var/missing_ru = rebuild_missing(TRUE)
			nsr_examine_ru(user, missing_ru ? "[base_ru] Обломки вырезаны. Для перестройки ещё нужно: [missing_ru]. Потом сварите всё вместе." : "[base_ru] Всё для перестройки на месте. Сварите всё вместе.")
	else if(cover_open)
		nsr_examine_ru(user, "[base_ru] Смотровая крышка снята, видны ряды лопаток[unwelded ? ". Новые лопатки только прихвачены, их нужно приварить" : ""]. Верните крышку на место гаечным ключом.")
	else
		nsr_examine_ru(user, base_ru)

/obj/machinery/atmospherics/binary/submarine_bypass_valve/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Клапан с ручным приводом на ветке, параллельной предохранительному клапану. Открытый, он пропускает пар мимо турбины прямо в конденсатор, столько же, сколько пропускает полностью открытая первая ступень. Положение задают с пульта турбины и кнопками на столе или штурвалом на самом клапане, он работает без питания.")

/obj/machinery/atmospherics/binary/submarine_relief_valve/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Пружинный клапан, который сбрасывает пар прямо в конденсатор, когда давление в линии слишком высокое. Красный маховик запирает его.")

/obj/machinery/power/submarine_turbine_generator/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый генератор на одном валу с секциями турбины. Отдаёт ток в сеть, только пока вал вращается в рабочем окне.")

/obj/machinery/power/submarine_load_bank/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Батарея резисторов, которая сжигает электричество в тепло. Нажмите на неё, чтобы изменить нагрузку. Испытательный стенд для турбины. Выставлено [load_w / 1000] кВт, потребляет [round(drawn / 1000, 0.1)] кВт.")

/obj/machinery/computer/submarine_turbine_console/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый пульт паровой турбины: впускной клапан, регулятор оборотов, выключатель генератора, стопорный клапан и охлаждение конденсатора.")

/obj/item/submarine_turbine_blade/examine(mob/user, distance)
	. = ..()
	if(istype(src, /obj/item/submarine_turbine_blade/small))
		nsr_examine_ru(user, "Короткая кованая стальная лопатка для секции турбины высокого давления. Её нужно вставить в открытую секцию и приварить.")
	else if(istype(src, /obj/item/submarine_turbine_blade/large))
		nsr_examine_ru(user, "Длинная кованая стальная лопатка для секции турбины низкого давления. Её нужно вставить в открытую секцию и приварить.")
	else
		nsr_examine_ru(user, "Кованая стальная лопатка турбины. Её нужно вставить в открытую секцию и приварить.")

/obj/decal/cleanable/submarine_coolant/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Теплоноситель первого контура. Он слабо светится, а счётчик Гейгера рядом не умолкает.")

/obj/decal/cleanable/submarine_hazard/debris/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Искорёженные радиоактивные обломки сосуда реактора и его начинки. Лопатой их сгребают в куски отходов, а куски кладут в свинцовый контейнер.")

/obj/decal/cleanable/submarine_hazard/corium/examine(mob/user, distance)
	. = ..()
	if(hot)
		nsr_examine_ru(user, "Светящаяся лужа расплавленного топлива и металла из активной зоны. Жжёт всё, что её касается, и смертельно фонит. Нужно подождать, пока застынет.")
	else
		nsr_examine_ru(user, "Твёрдая чёрная корка из расплавленного топлива и металла. Всё ещё фонит. Лопатой её разбивают на куски отходов.")

/obj/item/submarine_waste/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлый радиоактивный кусок обломков реактора. Держать его при себе не стоит: положите в свинцовый контейнер.")

/obj/structure/submarine_waste_container/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Тяжёлая бочка со свинцовой облицовкой для радиоактивных отходов. Вмещает несколько кусков, полная запечатывается. Таскается за руку (Ctrl+клик).")

/obj/structure/closet/crate/submarine_cleanup/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Лопаты для расчистки реактора и кориума после аварии. Рядом стоят свинцовые контейнеры для отходов.")

/obj/structure/closet/crate/submarine_rebuild_kit/examine(mob/user, distance)
	. = ..()
	nsr_examine_ru(user, "Всё для одной перестройки разрушенного реактора: сталь, графит, свинец, кабель, кусок трубы и четыре стержня СУЗ.")
