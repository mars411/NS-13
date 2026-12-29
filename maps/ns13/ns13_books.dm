// Книги БЩУ (ревизия 103, просьба автора: вместо стоковых учебников свои книги по управлению реактором, турбиной и лор).
// Один текст на двух языках: игрок видит тот, что выбран кнопкой в окне пульта или командой NS-13 Language.
// Правя один язык, поправьте и другой. Подробности управления лежат в памятке "deck 3: start-up" (ns13_guides.dm).

/obj/item/book/ns13
	author = "NanoTrasen"
	unique = 1
	var/title_ru
	var/text_en
	var/text_ru

/obj/item/book/ns13/Initialize()
	. = ..()
	dat = page(text_en)

/obj/item/book/ns13/proc/page(body)
	return "<html><head><meta http-equiv='Content-Type' content='text/html; charset=utf-8'></head><body>[body]</body></html>"

/obj/item/book/ns13/attack_self(mob/user)
	dat = page(nsr_lang_code(user) == "en" ? text_en : text_ru)
	return ..()

/obj/item/book/ns13/examine(mob/user, distance, is_adjacent)
	. = ..()
	nsr_examine_ru(user, "Книга: «[title_ru]».")

/obj/structure/bookcase/ns13
	name = "boat manuals bookcase"

/obj/structure/bookcase/ns13/New()
	..()
	new /obj/item/book/ns13/reactor(src)
	new /obj/item/book/ns13/turbine(src)
	new /obj/item/book/ns13/lore(src)
	update_icon()

// ---------------------------------------------------------------- реактор
/obj/item/book/ns13/reactor
	name = "NS-13 reactor operator's manual"
	title = "NS-13 reactor operator's manual"
	title_ru = "Реактор NS-13: руководство оператора"
	icon_state = "bookParticleAccelerator"
	text_en = {"<h2>NS-13 reactor operator's manual</h2>
<h3>1. What you are running</h3>
<p>A small water reactor with two circuits. The primary water cools the core and heats two steam generators. Clean water boils in them and the steam turns the turbine. The two circuits never mix unless a generator tube leaks.</p>
<h3>2. Before the first start</h3>
<ol><li>Power on the grid: in a dark boat start an emergency generator (output 2 is enough).</li>
<li>Fuel: the core starts empty. Load four fuel elements, one into each channel, with the armour plate unbolted by a wrench. Bolt the plates back.</li></ol>
<h3>3. Start-up</h3>
<ol><li>Feedwater pump to about 100%: fill the steam generators.</li>
<li>Main coolant pump running, primary flow 100%.</li>
<li>Raise the control rods slowly.</li>
<li>Watch core temperature, steam pressure and steam generator water level.</li></ol>
<h3>4. Normal running</h3>
<ul><li>Pressure automation keeps the primary water below about 150 bar. Keep the pressurizer level under 80%.</li>
<li>Rod, makeup and protection automations are off at the start. Arm the protection.</li>
<li>Overdrive gives 30% more heat and less margin. Not for light loads.</li></ul>
<h3>5. Stopping</h3>
<p>SCRAM drops all rods. The core keeps making heat for about twenty minutes, so keep water moving. Xenon poisons a stopped core: the same rods give less power for a while.</p>
<h3>6. Trouble</h3>
<ul><li><b>Cracked or burst pipe:</b> SCRAM, raise the makeup pump, stay out of the puddles. Weld when the core is below 60 C and pressure below 5 bar.</li>
<li><b>Tube leak:</b> SCRAM, lower primary pressure, plug the tubes with a welder once cold and depressurised.</li>
<li><b>Stuck relief valve</b> (pressure falls, level drains): close its block valve.</li>
<li><b>Pump wear:</b> it jams at 100%. Cool down and replace the bearings with a wrench.</li>
<li><b>Never</b> close a steam valve with the rods up, and never unbolt an armour plate with the reactor running.</li></ul>
<h3>7. Refuelling and rods</h3>
<p>SCRAM, all rods in, core below 60 C, pressure low. Unbolt the plate, pry the old part out with a crowbar, put the new one in. Spent fuel is radioactive: wear the radiation suit and hood.</p>"}
	text_ru = {"<h2>Реактор NS-13: руководство оператора</h2>
<h3>1. Что перед вами</h3>
<p>Малый водяной реактор с двумя контурами. Вода первого контура охлаждает зону и греет два парогенератора. В них кипит чистая вода, пар крутит турбину. Контуры не смешиваются, пока не потекли трубки парогенератора.</p>
<h3>2. Перед первым пуском</h3>
<ol><li>Напряжение в сети: в тёмной лодке запустите аварийный генератор (хватит мощности 2).</li>
<li>Топливо: активная зона сначала пустая. Открутите броневую пластину ключом и загрузите четыре ТВЭЛа, по одному в канал. Пластины прикрутите обратно.</li></ol>
<h3>3. Пуск</h3>
<ol><li>Питательный насос примерно на 100%: залейте парогенераторы.</li>
<li>Главный циркуляционный насос работает, поток первого контура 100%.</li>
<li>Медленно поднимайте стержни СУЗ.</li>
<li>Следите за температурой зоны, давлением пара и уровнем воды в парогенераторах.</li></ol>
<h3>4. Работа</h3>
<ul><li>Автоматика давления держит первый контур ниже примерно 150 бар. Уровень в компенсаторе держите ниже 80%.</li>
<li>Автоматики стержней, подпитки и защита в начале выключены. Защиту включите.</li>
<li>Форсаж даёт на 30% больше тепла и меньше запаса. Не для малой нагрузки.</li></ul>
<h3>5. Останов</h3>
<p>SCRAM сбрасывает все стержни. Зона ещё минут двадцать выделяет тепло, поэтому вода должна ходить. Ксенон отравляет остановленную зону: те же стержни какое-то время дают меньше мощности.</p>
<h3>6. Неполадки</h3>
<ul><li><b>Трещина или разрыв трубы:</b> SCRAM, подпитку на плюс, в лужи не наступать. Варить, когда зона ниже 60 C и давление ниже 5 бар.</li>
<li><b>Течь трубок:</b> SCRAM, сбросьте давление первого контура, заварите трубки на холодном реакторе без давления.</li>
<li><b>Залип предохранительный клапан</b> (давление падает, уровень уходит): закройте отсечной клапан перед ним.</li>
<li><b>Износ насоса:</b> на 100% его клинит. Расхолодите реактор и замените подшипники ключом.</li>
<li><b>Нельзя</b> закрывать паровой клапан при поднятых стержнях и откручивать броню на работающем реакторе.</li></ul>
<h3>7. Замена топлива и стержней</h3>
<p>SCRAM, все стержни внизу, зона ниже 60 C, давление низкое. Открутите пластину, выньте старое ломом, вставьте новое. Отработавшее топливо излучает: наденьте радиационный костюм с капюшоном.</p>"}

// ---------------------------------------------------------------- турбина
/obj/item/book/ns13/turbine
	name = "NS-13 turbine and power manual"
	title = "NS-13 turbine and power manual"
	title_ru = "Турбина и электропитание NS-13"
	icon_state = "bookEngineering"
	text_en = {"<h2>NS-13 turbine and power manual</h2>
<h3>Turbine start</h3>
<ol><li>Reactor first: rods about 40-60%, feedwater pump running.</li>
<li>Keep the speed governor ON at 7500 rpm. It opens the admission valve by itself.</li>
<li>At 5000-10000 rpm the generator connects after a few seconds.</li></ol>
<h3>Limits</h3>
<ul><li>The stop valve shuts at 11000 rpm and resets below 6000.</li>
<li>Above 12000 rpm the blade sections take damage.</li>
<li>Poor vacuum (condenser above 2.5 bar) and wet steam wear the low pressure sections.</li>
<li>New blades are made from steel in the autolathe in the turbine hall; steel and spare blades are on the racks.</li></ul>
<h3>Where power comes from</h3>
<p>Turbine generator, three emergency generators and two lead battery arrays share one grid. The reactor start-up chain needs about 28 kW. An emergency generator at output 2 gives 40 kW; above output 4 it overheats. Each array holds three cell banks and can take six.</p>"}
	text_ru = {"<h2>Турбина и электропитание NS-13</h2>
<h3>Пуск турбины</h3>
<ol><li>Сначала реактор: стержни примерно 40-60%, питательный насос работает.</li>
<li>Регулятор оборотов держите ВКЛЮЧЁННЫМ на 7500 об/мин. Впускной клапан он откроет сам.</li>
<li>На 5000-10000 об/мин генератор подключается через несколько секунд.</li></ol>
<h3>Пределы</h3>
<ul><li>Стопорный клапан закрывается на 11000 об/мин, взводится ниже 6000.</li>
<li>Выше 12000 об/мин повреждаются ступени лопаток.</li>
<li>Плохой вакуум (конденсатор выше 2,5 бар) и влажный пар изнашивают ступени низкого давления.</li>
<li>Новые лопатки делаются из стали в автолате турбинного зала; сталь и запасные лопатки лежат на стеллажах.</li></ul>
<h3>Откуда энергия</h3>
<p>Турбогенератор, три аварийных генератора и две свинцовые батареи работают на одну сеть. Пусковой цепочке реактора нужно около 28 кВт. Аварийный генератор на мощности 2 даёт 40 кВт, выше 4 перегревается. В батарее три банка элементов, можно шесть.</p>"}

// ---------------------------------------------------------------- лор (только утверждённое автором, GDD §3.1-3.4 и §3.6)
/obj/item/book/ns13/lore
	name = "Aqua Prime: a crew member's briefing"
	title = "Aqua Prime: a crew member's briefing"
	title_ru = "Аква-Прим: сводка для экипажа"
	icon_state = "bookSpaceLaw"
	text_en = {"<h2>Aqua Prime: a crew member's briefing</h2>
<h3>The planet</h3>
<p>Aqua Prime is covered by an ocean kilometres deep, with only a few rocky atolls. Pressure and darkness make it one of the most hostile places in explored space.</p>
<h3>Why the Company is here</h3>
<p>NanoTrasen found very pure uranium and rare living resources on the sea floor. Above all the Company wants cheap nuclear fuel. Stationary bases at this depth are too costly, so it runs the Deep Search programme: submarines that stay out of port for a long time.</p>
<h3>Why the boat is so old-fashioned</h3>
<p>Much of the Company's space technology fails under the pressure of the ocean. Lithium batteries are unsafe in a deforming hull, so the boat carries lead ones. The heart of the boat is an old water reactor with two circuits and a steam turbine. Ask why and you will hear: orders from above.</p>
<h3>Life aboard</h3>
<p>The crew are contract workers. Nobody leaves the boat at will. The only link with the surface is the Platform and its rare cargo drone. Outside the portholes it is dark.</p>"}
	text_ru = {"<h2>Аква-Прим: сводка для экипажа</h2>
<h3>Планета</h3>
<p>Аква-Прим покрыта океаном глубиной в километры, над водой лишь редкие скальные атоллы. Давление и отсутствие солнца делают её одним из самых враждебных мест исследованного космоса.</p>
<h3>Зачем здесь Компания</h3>
<p>NanoTrasen нашла на дне сверхчистый уран и редкие биоресурсы. Главное для Компании это дешёвое ядерное топливо. Стационарные базы на такой глубине слишком дороги, поэтому запущена программа «Глубокий Поиск»: подлодки, которые подолгу не заходят в порт.</p>
<h3>Почему лодка такая старомодная</h3>
<p>Многие космические технологии Компании не выдерживают давления океана. Литиевые батареи опасны в корпусе, который деформируется, поэтому на борту свинцовые. Сердце лодки это старый водяной реактор с двумя контурами и паровая турбина. Спросите почему, и услышите: приказ свыше.</p>
<h3>Жизнь на борту</h3>
<p>Экипаж это вахтовики по контракту. Покинуть лодку когда захочется нельзя. С поверхностью связывает только Платформа и редкий грузовой дрон. За иллюминаторами темно.</p>"}
