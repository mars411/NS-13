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
<p><i>In pencil, in the margin: Learn this page by heart. The manual was written by people who sleep on the surface. The notes are by one who sleeps thirty steps from the core.</i></p>
<h3>2. Before the first start</h3>
<ol><li>Power on the grid: in a dark boat start an emergency generator (output 2 is enough).</li>
<li>Fuel: the core starts empty. Load four fuel elements, one into each channel, with the armour plate unbolted by a wrench. Bolt the plates back.</li></ol>
<h3>3. Start-up</h3>
<ol><li>Feedwater pump to about 100%: fill the steam generators.</li>
<li>Main coolant pump running, primary flow 100%.</li>
<li>Raise the control rods slowly.</li>
<li>Watch core temperature, steam pressure and steam generator water level.</li></ol>
<p><i>Slowly means you have time to get bored. If you are not bored, you are pulling too fast.</i></p>
<h3>4. Normal running</h3>
<ul><li>Pressure automation keeps the primary water below about 150 bar. Keep the pressurizer level under 80%.</li>
<li>Rod, makeup and protection automations are off at the start. Arm the protection.</li>
<li>Overdrive gives 30% more heat and less margin. Not for light loads.</li></ul>
<h3>5. Stopping</h3>
<p>SCRAM drops all rods. The core keeps making heat for about twenty minutes, so keep water moving. Xenon poisons a stopped core: the same rods give less power for a while.</p>
<p><i>After a SCRAM everybody wants to sit down and breathe out. Don't. Pumps first, then breathe.</i></p>
<h3>6. Trouble</h3>
<ul><li><b>Cracked or burst pipe:</b> SCRAM, raise the makeup pump, stay out of the puddles. Weld when the core is below 60 C and pressure below 5 bar.</li>
<li><b>Tube leak:</b> SCRAM, lower primary pressure, plug the tubes with a welder once cold and depressurised.</li>
<li><b>Stuck relief valve</b> (pressure falls, level drains): close its block valve.</li>
<li><b>Pump wear:</b> it jams at 100%. Cool down and replace the bearings with a wrench.</li>
<li><b>Never</b> close a steam valve with the rods up, and never unbolt an armour plate with the reactor running.</li></ul>
<p><i>I have shouted this at three new men. Two listened.</i></p>
<h3>7. Refuelling and rods</h3>
<p>SCRAM, all rods in, core below 60 C, pressure low. Unbolt the plate, pry the old part out with a crowbar, put the new one in. Spent fuel is radioactive: wear the radiation suit and hood.</p>
<p><i>The suit is hot and itches. Wear it anyway. Afterwards go straight under the shower, not to the mess.</i></p>"}
	text_ru = {"<h2>Реактор NS-13: руководство оператора</h2>
<h3>1. Что перед вами</h3>
<p>Малый водяной реактор с двумя контурами. Вода первого контура охлаждает зону и греет два парогенератора. В них кипит чистая вода, пар крутит турбину. Контуры не смешиваются, пока не потекли трубки парогенератора.</p>
<p><i>Карандашом на полях: эту страницу выучи наизусть. Руководство писали люди, которые спят на поверхности. Пометки писал тот, кто спит в тридцати шагах от активной зоны.</i></p>
<h3>2. Перед первым пуском</h3>
<ol><li>Напряжение в сети: в тёмной лодке запустите аварийный генератор (хватит мощности 2).</li>
<li>Топливо: активная зона сначала пустая. Открутите броневую пластину ключом и загрузите четыре ТВЭЛа, по одному в канал. Пластины прикрутите обратно.</li></ol>
<h3>3. Пуск</h3>
<ol><li>Питательный насос примерно на 100%: залейте парогенераторы.</li>
<li>Главный циркуляционный насос работает, поток первого контура 100%.</li>
<li>Медленно поднимайте стержни СУЗ.</li>
<li>Следите за температурой зоны, давлением пара и уровнем воды в парогенераторах.</li></ol>
<p><i>Медленно это когда успеваешь заскучать. Не заскучал, значит тянешь слишком быстро.</i></p>
<h3>4. Работа</h3>
<ul><li>Автоматика давления держит первый контур ниже примерно 150 бар. Уровень в компенсаторе держите ниже 80%.</li>
<li>Автоматики стержней, подпитки и защита в начале выключены. Защиту включите.</li>
<li>Форсаж даёт на 30% больше тепла и меньше запаса. Не для малой нагрузки.</li></ul>
<h3>5. Останов</h3>
<p>SCRAM сбрасывает все стержни. Зона ещё минут двадцать выделяет тепло, поэтому вода должна ходить. Ксенон отравляет остановленную зону: те же стержни какое-то время дают меньше мощности.</p>
<p><i>После SCRAM всем хочется сесть и выдохнуть. Нельзя. Сначала насосы, потом выдох.</i></p>
<h3>6. Неполадки</h3>
<ul><li><b>Трещина или разрыв трубы:</b> SCRAM, подпитку на плюс, в лужи не наступать. Варить, когда зона ниже 60 C и давление ниже 5 бар.</li>
<li><b>Течь трубок:</b> SCRAM, сбросьте давление первого контура, заварите трубки на холодном реакторе без давления.</li>
<li><b>Залип предохранительный клапан</b> (давление падает, уровень уходит): закройте отсечной клапан перед ним.</li>
<li><b>Износ насоса:</b> на 100% его клинит. Расхолодите реактор и замените подшипники ключом.</li>
<li><b>Нельзя</b> закрывать паровой клапан при поднятых стержнях и откручивать броню на работающем реакторе.</li></ul>
<p><i>Это я кричал трём новичкам. Двое услышали.</i></p>
<h3>7. Замена топлива и стержней</h3>
<p>SCRAM, все стержни внизу, зона ниже 60 C, давление низкое. Открутите пластину, выньте старое ломом, вставьте новое. Отработавшее топливо излучает: наденьте радиационный костюм с капюшоном.</p>
<p><i>В костюме жарко, и он чешется. Всё равно надевай. Потом сразу под душ, а не в столовую.</i></p>"}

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
<p><i>In the margin: a good turbine sings on one note. If the note changes, look at the gauges before you look for someone to tell.</i></p>
<h3>Limits</h3>
<ul><li>The stop valve shuts at 11000 rpm and resets below 6000.</li>
<li>Above 12000 rpm the blade sections take damage.</li>
<li>Poor vacuum (condenser above 2.5 bar) and wet steam wear the low pressure sections.</li>
<li>New blades are made from steel in the autolathe in the turbine hall; steel and spare blades are on the racks.</li></ul>
<p><i>Count the spare blades when you take over the shift. Nobody else will.</i></p>
<h3>Where power comes from</h3>
<p>Turbine generator, three emergency generators and two lead battery arrays share one grid. The reactor start-up chain needs about 28 kW. An emergency generator at output 2 gives 40 kW; above output 4 it overheats. Each array holds three cell banks and can take six.</p>
<p><i>Lead is heavy, ugly and honest. When everything else dies down here, it is still warm and still giving current.</i></p>"}
	text_ru = {"<h2>Турбина и электропитание NS-13</h2>
<h3>Пуск турбины</h3>
<ol><li>Сначала реактор: стержни примерно 40-60%, питательный насос работает.</li>
<li>Регулятор оборотов держите ВКЛЮЧЁННЫМ на 7500 об/мин. Впускной клапан он откроет сам.</li>
<li>На 5000-10000 об/мин генератор подключается через несколько секунд.</li></ol>
<p><i>На полях: хорошая турбина поёт на одной ноте. Сменилась нота: сначала посмотри на приборы, потом ищи, кому сказать.</i></p>
<h3>Пределы</h3>
<ul><li>Стопорный клапан закрывается на 11000 об/мин, взводится ниже 6000.</li>
<li>Выше 12000 об/мин повреждаются ступени лопаток.</li>
<li>Плохой вакуум (конденсатор выше 2,5 бар) и влажный пар изнашивают ступени низкого давления.</li>
<li>Новые лопатки делаются из стали в автолате турбинного зала; сталь и запасные лопатки лежат на стеллажах.</li></ul>
<p><i>Принимаешь вахту, пересчитай запасные лопатки. Больше никто не пересчитает.</i></p>
<h3>Откуда энергия</h3>
<p>Турбогенератор, три аварийных генератора и две свинцовые батареи работают на одну сеть. Пусковой цепочке реактора нужно около 28 кВт. Аварийный генератор на мощности 2 даёт 40 кВт, выше 4 перегревается. В батарее три банка элементов, можно шесть.</p>
<p><i>Свинец тяжёлый, некрасивый и честный. Когда здесь всё остальное сдыхает, он ещё тёплый и ещё даёт ток.</i></p>"}

// ---------------------------------------------------------------- лор: тетрадь от первого лица
// Факты только из авторского лора (GDD §3.1-3.4, §3.6, §3.13); голос и бытовые мелочи художественные, каноном не являются.
/obj/item/book/ns13/lore
	name = "worn watch notebook"
	title = "Notes for whoever comes after me"
	title_ru = "Тетрадь старой вахты"
	author = "unsigned"
	icon_state = "bookSpaceLaw"
	text_en = {"<h2>Notes for whoever comes after me</h2>
<p><i>A thick notebook with a swollen cover. The first page says: don't throw it out, I mean it.</i></p>
<h3>So, you signed</h3>
<p>Three pages of fine print, and you stopped on the first. So did I. Don't feel stupid. Nobody gets off this boat because he feels like it, so sit down and read. You have the time now.</p>
<h3>What is outside</h3>
<p>Water. Kilometres of it. The old people at Platform Alpha say there was land here once, mountains and all, and the rain washed every bit of it down. A few bare rocks are left, and the Platform is chained to one. Up there the air is so rich with oxygen that a spark is a fire. Down here the scrubbers give you an ordinary twenty-one percent. Say thank you to the algae tanks. I do, out loud. Laugh if you like.</p>
<h3>Why anyone bothers</h3>
<p>Black smokers. Cracks in the floor that have been cooking stones for longer than there have been people. The stones are so rich you can scoop them up in a sack, spin them, bake them and push them into the core. The Company will talk to you about science. Count the sacks.</p>
<h3>Why it all looks like your grandfather's boiler</h3>
<p>I asked at the desk. Orders from above, they said. Then I watched a water hammer go through a hull. A gauge with a needle shrugs it off. A clever little circuit turns to sand. The hull squeezes in at depth, so anything made to a hair's width jams. And salt water eats whatever it touches. So you get relays, valves you turn by hand and batteries made of lead. It is ugly. It is still running.</p>
<h3>About the one that was not old-fashioned</h3>
<p>NS-03. They put a fusion reactor in her and the directors came to watch. The chamber lost vacuum, the sea went in, and they say the geyser stood a kilometre and a half high. Nobody has said fusion at the Platform since. Don't be the first.</p>
<h3>About the number</h3>
<p>The leaflet says a new boat leaves the yard every month because the ocean is so big. Look at the lead boxes in the stores. See the fresh paint? Scratch it. This is boat thirteen. Ask yourself where the twelve are, then go and check your pumps.</p>
<h3>About the skrell</h3>
<p>Water people, born to it. The Company asked them first. They looked at the price, the alloys and a new hull every month, and their academies walked out. You will not meet one in the crew. I think about that more often than I would like.</p>
<h3>Last thing</h3>
<p>Up there is the Platform and one cargo drone that comes when it comes. Down here is whoever is on watch with you. Be decent to them. When your tour ends, write something on the empty pages and leave the book on the shelf.</p>"}
	text_ru = {"<h2>Тетрадь старой вахты</h2>
<p><i>Толстая тетрадь с разбухшей обложкой. На первой странице: не выбрасывать, я серьёзно.</i></p>
<h3>Ну что, подписал</h3>
<p>Три страницы мелким шрифтом, а дочитал ты до первой. Я тоже. Не переживай, не ты один такой. С этой лодки не сходят, потому что захотелось, так что садись и читай. Время у тебя теперь есть.</p>
<h3>Что за бортом</h3>
<p>Вода. Километры воды. Старики на Платформе «Альфа» говорят, что тут когда-то была суша, с горами и всем прочим, и дожди смыли всё до крошки. Осталось несколько голых скал, и к одной Платформа прикована. Наверху воздух такой жирный от кислорода, что искра это уже пожар. Здесь скрубберы дают тебе обычные двадцать один процент. Скажи спасибо бакам с водорослями. Я говорю, вслух. Смейся, если хочешь.</p>
<h3>Зачем всё это</h3>
<p>Чёрные курильщики. Трещины в дне, которые варят камни дольше, чем на свете есть люди. Камни такие богатые, что их гребут мешком, крутят в центрифуге, пекут и суют в активную зону. Компания будет рассказывать тебе про науку. Считай мешки.</p>
<h3>Почему тут всё как дедовский котёл</h3>
<p>Я спрашивал у стойки. Приказ свыше, сказали. Потом я увидел, как по корпусу проходит гидроудар. Манометру со стрелкой хоть бы что. Умная маленькая плата превращается в песок. На глубине корпус сжимается, и всё, что подогнано по волоску, клинит. А солёная вода жрёт всё, до чего дотянется. Вот тебе и реле, и вентили, которые крутят руками, и батареи из свинца. Некрасиво. Зато до сих пор работает.</p>
<h3>Про ту, что не была старомодной</h3>
<p>NS-03. Поставили на неё термояд, и директора приехали полюбоваться. В камере пропал вакуум, море зашло внутрь, и, говорят, гейзер стоял высотой в полтора километра. С тех пор на Платформе слово «термояд» не произносят. Не будь первым.</p>
<h3>Про номер</h3>
<p>В листовке написано: новая лодка сходит с верфи каждый месяц, потому что океан такой большой. Посмотри на свинцовые ящики на складе. Видишь свежую краску? Поскреби. Эта лодка тринадцатая. Спроси себя, где двенадцать, а потом иди проверь насосы.</p>
<h3>Про скреллов</h3>
<p>Водный народ, им тут самое место. Компания сначала пошла к ним. Они посмотрели на цену, на сплавы и на новый корпус каждый месяц, и их академии хлопнули дверью. В экипаже ты ни одного не встретишь. Я думаю об этом чаще, чем хотелось бы.</p>
<h3>И последнее</h3>
<p>Наверху Платформа и один грузовой дрон, который приходит, когда приходит. Внизу тот, кто стоит с тобой вахту. Будь с ним человеком. Кончится контракт, напиши что-нибудь на пустых страницах и поставь тетрадь обратно на полку.</p>"}
