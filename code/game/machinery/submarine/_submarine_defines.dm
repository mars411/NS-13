/*
	NS-13: звуки подлодки в одном месте. Замена любого звука это замена одной строки ниже, в остальном коде звуки не прописаны.
	Файлы лежат в sound/machines/submarine/ или в стоковых папках. Откуда взяты звуки из сборки NuPhase-2026, смотрите README.md
	(«Заимствованные ресурсы»): происхождение этих файлов в той сборке не указано, до релиза их надо подтвердить или заменить.
*/

// Тревоги и защиты
#define NS_SND_ALARM_WARN       'sound/machines/submarine/ann_soft.ogg'    // реактор: тревога первой ступени
#define NS_SND_ALARM_CRIT       'sound/machines/submarine/ann_crit.ogg'    // реактор: критическая тревога (повторяется)
#define NS_SND_ALARM_PRESSURE   'sound/machines/submarine/overpressure_overheat.ogg' // реактор: тревога по давлению или температуре (вместо ann_soft, на критической ступени вслед за ann_crit)
#define NS_SND_SCRAM            'sound/machines/submarine/scram_rods.ogg'  // стержни сброшены: тяжёлый удар и дребезг, 1,5 с, звучит у самого реактора (синтез ассистента, ревизия 84, разделён в ревизии 86; стоковый buzz-two остался в sound/machines)
#define NS_SND_SCRAM_ALARM      'sound/machines/submarine/scram_alarm.ogg' // ревизия 86: четыре «вау» сирены SCRAM, 2,9 с, звучит из БЩУ (со стола реактора), а не у реактора
#define NS_SND_TRIP             'sound/machines/warning-buzzer.ogg'        // сработала защита, поломка, разрушение
#define NS_SND_DENIED           'sound/machines/submarine/denial.ogg'      // кнопка или тумблер стола отказали (автоматика включена, насос заклинило и т.п.)
// Турбина
#define NS_SND_TURBINE_START    'sound/machines/submarine/turbine_start.ogg' // раскрутка (один раз при разгоне)
#define NS_SND_TURBINE_LOOP     'sound/machines/submarine/turbine_loop.ogg'  // гул работы (петля, громкость по оборотам)
#define NS_SND_TURBINE_STOP     'sound/machines/submarine/turbine_stop.ogg'  // остановка (один раз при торможении)
#define NS_SND_VIBRATION        'sound/machines/submarine/vibration.ogg'
#define NS_SND_VIBRATION_HEAVY  'sound/machines/submarine/vibration_heavy.ogg'
#define NS_SND_BREAKER          'sound/machines/switch2.ogg'               // автомат генератора замкнулся
// Насос и мелочи
#define NS_SND_PUMP_LOOP        'sound/machines/submarine/pump_run.ogg'    // гул насоса (петля, громкость по оборотам)
#define NS_SND_PUMP_START       'sound/machines/submarine/pump_start.ogg'  // раскрутка насоса (один раз при пуске, первые 6 секунд длинной записи)
#define NS_SND_HATCH_OPEN       'sound/machines/blastdoor_open.ogg'
#define NS_SND_HATCH_CLOSE      'sound/machines/blastdoor_close.ogg'
#define NS_SND_HATCH_WARN       'sound/machines/submarine/buzzer.ogg'      // зуммер перед открытием гермодвери (решение автора 02.12)
#define NS_HATCH_WARN_TIME      10                                          // дс: пауза между зуммером и началом открытия
#define NS_SND_WRENCH           'sound/items/Ratchet.ogg'
#define NS_SND_WELD             'sound/items/Welder.ogg'
#define NS_SND_BUILT            'sound/items/Deconstruct.ogg'              // что-то собрано, починено
#define NS_SND_RELIEF           'sound/machines/hiss.ogg'                  // предохранительный клапан компенсатора открылся
#define NS_SND_SPARKS           'sound/effects/sparks4.ogg'
#define NS_SND_GLASS_BREAK      'sound/effects/Glassbr1.ogg'              // стекло бака разбито
#define NS_SND_SPLASH           'sound/effects/watersplash.ogg'            // вода хлынула на пол
#define NS_SND_SIZZLE           'sound/effects/iron_sizzle.ogg'            // вода шипит на раскалённом кориуме
#define NS_SND_BEACON_HORN_REACTOR 'sound/machines/submarine/foklaxonb.ogg' // сирена маяка реактора: клаксон (зацикленная, звучит при красной тревоге, пока не подтверждена)
#define NS_SND_BEACON_HORN_TURBINE 'sound/machines/submarine/evac.ogg'      // сирена маяка турбины: три коротких гудка, чтобы в БЩУ отличать от реакторной (зацикленная)
// Запас звуков из NuPhase-2026 (ревизия 54, по просьбе автора от 02.12): пока нигде не звучат, лежат под будущие механики.
#define NS_SND_PUMP_LOOP_ALT    'sound/machines/submarine/pump_loop.ogg'   // 4 с, запасная петля насоса
#define NS_SND_PUMP_SMALL_LOOP  'sound/machines/submarine/pump_small_loop.ogg' // 7 с, малый насос (подпитка, питательный)
#define NS_SND_PUMP_MHD         'sound/machines/submarine/pump_mhd.ogg'    // 29 с, мощный насос
#define NS_SND_REACTOR_LOOP     'sound/machines/submarine/reactor_loop.ogg' // 3 с, гул реактора
#define NS_SND_REACTOR_FANS     'sound/ambience/submarine/reactor_fans.ogg' // 4 с, вентиляторы реакторного отсека
#define NS_SND_VENT_HUM         'sound/machines/submarine/vent_hum.ogg'    // 11 с, гул вентиляции
#define NS_SND_SONAR_PING       'sound/machines/submarine/sonar_ping.ogg'  // 2 с, эхолот
#define NS_SND_FUELPORT_INSERT  'sound/machines/submarine/fuelport_insert.ogg' // 4 с, загрузка топлива
#define NS_SND_FUELPORT_LOCK    'sound/machines/submarine/fuelport_lock.ogg'
#define NS_SND_FUELPORT_UNLOCK  'sound/machines/submarine/fuelport_unlock.ogg'
#define NS_SND_HATCH_FORCE      'sound/machines/submarine/hatch_force.ogg' // 3 с, люк открыт силой
#define NS_SND_TRANSFORMER_SWITCH 'sound/machines/submarine/transformer_switch.ogg'
#define NS_SND_SWITCH_BUZZER    'sound/machines/submarine/switch_buzzer.ogg' // 1 с
#define NS_SND_LOW_BUZZER       'sound/machines/submarine/low_buzzer.ogg'  // 4 с, низкий гудок (NuPhase, `constantlowbuzzer.ogg` без изменений); с ревизии 73 сбой пультов при взрыве реактора или секции турбины
#define NS_SND_POWER_DOWN       'sound/machines/submarine/power_down.ogg'  // 10 с, обесточивание
#define NS_SND_CAUTION          'sound/effects/caution.ogg'                // 5 с, сигнал мостика (столкновение, предельная глубина)
// Левиафан и корпус (сборка NuPhase-2026, sound/ambience/maint и sound/ambience/metal). Раскладка по решению автора 02.12.
#define NS_SND_LEVIATHAN_ATTACK 'sound/ambience/submarine/leviathan_attack.ogg'  // 27 с, нападение
#define NS_SND_LEVIATHAN_HOWL   'sound/ambience/submarine/leviathan_howl.ogg'    // 6 с, предупреждающий вой и звук проплывающего рядом на овермапе
#define NS_SND_LEVIATHAN_PRELUDE 'sound/ambience/submarine/leviathan_prelude.ogg' // 7 с, запись pre_attack с восьмой секунды
#define NS_SND_LEVIATHAN_CLOSE  'sound/ambience/submarine/leviathan_close.ogg'   // 8 с, начало схватки и погоня (spec_amb2, первые 8 с)
#define NS_SND_LEVIATHAN_PAIN   'sound/ambience/submarine/leviathan_pain.ogg'    // 9 с, боль существа (spec_amb3)
#define NS_SND_LEVIATHAN_THRESHOLD 'sound/ambience/submarine/leviathan_threshold.ogg' // 8 с, редкий звук (threshold_passed)
#define NS_SND_HULL_ROAR        'sound/ambience/submarine/hull_roar.ogg'      // 6 с, рык монстра вплотную (metal/groan1)
#define NS_SND_HULL_CREAKS      list('sound/ambience/submarine/hull_creak_1.ogg', 'sound/ambience/submarine/hull_creak_2.ogg') // скрип стали при погружении (metal/groan2 и groan3)

// Язык голосовых оповещений (см. submarine_announce.dm): личная настройка игрока, та же, что у окон пультов (nsr_lang_pref, по умолчанию NSR_LANG_DEFAULT).
#define NS_ANNOUNCE_LANG_RU "ru"
#define NS_ANNOUNCE_LANG_EN "en"
#define NS_ANNOUNCE_VOLUME 35 // громкость голосовых оповещений, 0-100 (стоковые объявления играют на 100, это было слишком громко)

// ============================================================================
// Реактор, второй контур, компенсатор давления: числа и define'ы. Раньше лежали в submarine_reactor.dm.
// Они собраны здесь, потому что Dream Maker может упорядочить файлы в .dme по алфавиту, а define должен быть известен до использования.
// Файл начинается с «_», поэтому всегда включается первым среди файлов подлодки.
// ============================================================================

// Круглые шкалы пультов (реактора и турбины): дуга в 270 градусов окружности радиуса 40, длина дуги ниже.
#define NSR_GAUGE_ARC             188.5  // длина дуги круглой шкалы на пульте (270 градусов окружности радиуса 40)

// ----------------------------------------------------------------------------
// ЧЕРНОВЫЕ ЧИСЛА [TBD]
// ----------------------------------------------------------------------------

// Тепловая модель
#define NSR_AMBIENT_TEMP          30     // C, температура отсека
#define NSR_BOIL_TEMP             100    // C, точка кипения при нулевом давлении пара
#define NSR_BOIL_TEMP_PER_BAR     0.5    // на сколько C растёт точка кипения с каждым баром давления
#define NSR_MAX_HEAT_RATE         100    // ед. тепла в секунду при стержнях 100%
#define NSR_CORE_HEAT_CAP         10     // ед. тепла на 1 C, «сухая» активная зона
#define NSR_COOLANT_HEAT_CAP      40     // добавка к теплоёмкости при полном сосуде воды
#define NSR_PASSIVE_LOSS          0.08   // ед. тепла/с на каждый C выше температуры отсека (в ревизии 13 было 0.2: сухая зона теперь остывает хуже)
#define NSR_BOIL_CONDUCT          2      // ед. тепла/с, которые забирает кипение, на каждый C выше точки кипения (в ревизии 13 было 5: теперь температура зоны заметно растёт с мощностью, а не залипает у точки кипения)
#define NSR_DECAY_FRACTION        0.15   // доля полной тепловой мощности, которую даёт остаточное тепло (в жизни 6-7%, для игры больше). Это ЧАСТЬ мощности, а не прибавка: на устойчивом режиме стержни 100% дают ровно NSR_MAX_HEAT_RATE
#define NSR_DECAY_BUILD_TAU       300    // с: за это время остаточное тепло приближается к уровню текущей мощности (копится)
#define NSR_DECAY_TAU             1200   // с: за это время остаточное тепло после остановки падает в e раз (около 20 минут)
#define NSR_MOLES_PER_HEAT        0.6    // моль пара на единицу тепла, ушедшего в кипение
#define NSR_MOLES_PER_PERCENT     60     // моль воды в 1% уровня воды. Вода кипит в пар моль в моль, ничего не пропадает

// Паровое пространство сосуда
#define NSR_VESSEL_VOLUME         1000   // л, объём пара в сосуде и в паровом порту
#define NSR_KPA_PER_BAR           100    // перевод давления газа Бэя (кПа) в бары

// Заглушки труб
#define NSR_FEEDWATER_MAX         1      // процентов воды в секунду при клапане питательной воды 100%
#define NSR_STEAM_VENT_COEF       0.05   // доля давления в секунду, уходящая при клапане пара 100%

// Замкнутый контур (этап 3б)
#define GAS_LIQUID_WATER          "liquid_water" // идентификатор вещества Water (вода контура). Не равен GAS_STEAM: у того идентификатор "water", имя Steam
#define NSR_CONDENSER_VOLUME      1000   // л, объём газа на каждой стороне конденсатора
#define NSR_CONDENSER_CAPACITY    75     // моль пара в секунду, которые конденсатор принимает при мощности 100% (реактор даёт около 50, на форсаже около 65; было 60 до ревизии 20)
#define NSR_CONDENSER_OUT_TEMP    (T0C + 30) // K, температура конденсата на выходе (забортная вода)
#define NSR_COOLING_POWER         2500   // Вт у насоса охлаждения конденсатора при скорости 100% (ревизия 78)
#define NSR_COOLING_SPINUP        8      // % скорости в секунду при разгоне насоса охлаждения: от нуля до 100% за 12-13 секунд
#define NSR_COOLING_SPINDOWN      4      // % скорости в секунду при торможении и выбеге без питания: около 25 секунд до остановки
#define NSR_COOLING_CRACK_EFF     0.5    // доля работы детали контура охлаждения (трубы или радиатора) с трещиной
#define NSR_COOLING_LEAK_CRACK    3      // ед. воды в секунду при полной скорости насоса из треснувшей трубы внутри корпуса
#define NSR_COOLING_LEAK_BURST    12     // то же из порванной трубы
#define NSR_FEED_TANK_VOLUME      3000   // л, всасывающая сторона питательного насоса (запас конденсата)
#define NSR_FEED_INLET_VOLUME     1500   // л, входной порт питательной воды на сосуде
#define NSR_FEED_LINE_MAX         10     // бар, при таком давлении в напорной трубе насос уже не качает (сосуд полон)
#define NSR_WATER_DRAIN_MIN       0.25   // доля воды из участка открытой водяной трубы, которая вытекает за тик даже без давления (самотёк)
#define NSR_FEED_PUMP_MAX         90     // моль/с при скорости 100% и нулевом давлении в сосуде
#define NSR_FEED_PUMP_HEAD        100    // бар, при таком давлении в сосуде насос уже не может подавать воду
#define NSR_FEED_PUMP_POWER       5000   // Вт при скорости 100%
#define NSR_FEED_PUMP_RPM_MAX     3000   // об/мин при скорости 100% (для показа на пульте)
#define NSR_FEED_PUMP_SPINUP      10     // % скорости в секунду при разгоне: от нуля до 100% за 10 секунд
#define NSR_FEED_PUMP_SPINDOWN    6      // % скорости в секунду при торможении и при выбеге без питания: около 17 секунд до остановки
#define NSR_PUMP_HEAT_DRY         3      // единиц нагрева в секунду при полном сухом ходе на полных оборотах (пропорционально оборотам); за вычетом охлаждения чистый рост 2 в секунду, около 50 секунд до выхода из строя
#define NSR_PUMP_HEAT_BLOCKED     2      // то же при работе против закрытой линии (нет порта, сосуд полон, напор выше предела); чистый рост 1 в секунду
#define NSR_PUMP_COOL             1      // единиц в секунду остывает мотор всегда (обдув), а не только когда нагрева нет
#define NSR_PUMP_DRY_DEADZONE     0.6    // доля недодачи воды, до которой сухой ход не греет: насос с запасом по мощности просто выбирает приток, это не сухой ход
#define NSR_PUMP_HEAT_WARN        60     // нагрев, с которого пульт предупреждает и мотор подаёт голос
#define NSR_PUMP_HEAT_MAX         100    // нагрев, на котором мотор сгорает и насос встаёт
#define NSR_PUMP_REPAIR_COOL      40     // чинить сгоревший мотор можно, когда он остыл ниже этого
#define NSR_PUMP_REPAIR_WIRE      10     // кусков провода на перемотку мотора
// Воздух в питательной линии (ревизия 81): после сварки треснувшей трубы на линии всасывания насоса и после сухого хода там остаётся воздух. Он режет подачу насоса
// (кавитация), насос воет. Лечится деаэратором у насоса; понемногу уходит и сам, пока по линии течёт вода.
#define NSR_AIR_WELD              30     // % воздуха, который добавляет сварка треснувшей трубы на линии всасывания насоса (трубу вскрывали, внутрь набрался воздух)
#define NSR_AIR_DRY_RATE          4      // % в секунду прирост воздуха при полной недодаче воды на полных оборотах (после вычета мёртвой зоны недодачи NSR_PUMP_DRY_DEADZONE)
#define NSR_AIR_CAV_MAX           0.7    // доля подачи, которую режет воздух при 100% (кавитация): при полной воздушной пробке насос даёт 30% от обычного
#define NSR_AIR_PURGE             0.15   // % в секунду воздух уходит сам на полных оборотах, пока насос качает воду
#define NSR_AIR_WARN              40     // % воздуха, с которого насос воет и пульт предупреждает
#define NSR_DEAERATOR_RATE        2.5    // % в секунду, на которые включённый деаэратор снижает воздух в линии
#define NSR_DEAERATOR_POWER       1500   // Вт, пока деаэратор включён
// Автоматический клапан воды во второй контур (ревизия 81): держит уровень питательной воды (самый низкий парогенератор, а без парогенераторов сосуд), подпитывая линию из технического бака.
#define NSR_AUTOFILL_OPEN         45     // % уровня, ниже которого автоматический клапан открывается
#define NSR_AUTOFILL_CLOSE        65     // % уровня, с которого он закрывается (гистерезис, чтобы клапан не щёлкал туда-сюда)
#define NSR_AUTO_PUMP_SET         70     // % уровня воды в сосуде, который по умолчанию держит автоматика насоса
#define NSR_AUTO_PUMP_KP          5      // % скорости насоса на каждый % ошибки по уровню воды
#define NSR_AUTO_PUMP_KI          0.15   // % скорости насоса в секунду на каждый % ошибки по уровню (интегральная часть)
#define NSR_AUTO_PUMP_MIN_WATER   10     // моль воды на всасе, ниже которых автоматика не включает насос (защита от сухого хода)
#define NSR_AUTO_PUMP_DRY_BACKOFF 8      // % скорости в секунду, на которые автоматика сбрасывает уставку при недодаче воды выше мёртвой зоны
#define NSR_COND_AUTO_SET         1.0    // бар, давление пара перед конденсатором, которое по умолчанию держит автоматика
#define NSR_COND_AUTO_SET_MIN     0.5    // бар, нижний предел уставки (ниже турбина всё равно не считает противодавление)
#define NSR_COND_AUTO_SET_MAX     3      // бар, верхний предел уставки
#define NSR_COND_AUTO_KP          15     // % охлаждения на каждый бар ошибки по давлению (пропорциональная часть)
#define NSR_COND_AUTO_KI          1      // % охлаждения в секунду на каждый бар ошибки (интегральная часть)
#define NSR_COND_AUTO_FILTER      4      // с, сглаживание измеренного давления: пар приходит порциями, регулятор не должен дёргаться за каждой

// Два контура (ревизия 14)
#define NSR_PRIMARY_HEAT_CAP      40     // ед. тепла на 1 C: вода первичного контура (добавка к NSR_CORE_HEAT_CAP, как полный сосуд в режиме одного контура)
#define NSR_PRIMARY_PRESSURE      150    // бар, давление первичного контура в начале и когда компенсатора давления на карте нет (тогда оно постоянное, как в ревизии 14)
#define NSR_NATURAL_CIRC          0.08   // доля полного расхода первичной воды без насоса (естественная циркуляция): тянет остаточное тепло и мощность до половины; на полной мощности без насоса и без SCRAM зона плавится минут через 8
#define NSR_PRIMARY_PUMP_POWER    8000   // Вт при скорости 100%
#define NSR_PRIMARY_PUMP_RPM_MAX  1800   // об/мин при скорости 100% (для показа на пульте)
#define NSR_PRIMARY_PUMP_SPINUP   5      // % скорости в секунду при разгоне: 20 секунд до полных
#define NSR_PRIMARY_PUMP_SPINDOWN 2.5    // % скорости в секунду при торможении и выбеге без питания: около 40 секунд до остановки (тяжёлый ротор)
#define NSR_SG_CONDUCT            1      // ед. тепла/с на каждый C выше точки кипения вторичной воды при полном расходе, на ОДИН парогенератор (два вместе дают столько же, сколько давало кипение в сосуде)
#define NSR_SG_COVER_LEVEL        25     // % уровня вторичной воды, ниже которого трубки парогенератора оголяются и теплоотдача падает пропорционально
#define NSR_SG_MOLES_PER_PERCENT  30     // моль вторичной воды в 1% уровня парогенератора (полный 3000 моль; два вместе столько же, сколько был полный сосуд)
#define NSR_SG_LINK_RANGE         3      // радиус поиска парового порта от парогенератора, тайлов
#define NSR_SG_RUPTURE_RANGE      5      // параметр range для explosion() при разрыве парогенератора

// Давление первичного контура, компенсатор давления и подпитка (ревизия 15)
#define NSR_PRIMARY_BURST         200    // бар, при таком давлении первичного контура рвётся сосуд реактора
#define NSR_PRIMARY_WARN_HIGH     165    // бар, тревога первой ступени по высокому давлению
#define NSR_PRIMARY_CRIT_HIGH     185    // бар, критическая тревога по высокому давлению
#define NSR_PRIMARY_WARN_LOW      135    // бар, тревога по падению давления (только когда реактор работает или горячий)
#define NSR_PRIMARY_CRIT_LOW      100    // бар, критическая тревога по падению давления
#define NSR_PRIMARY_SWELL         0.3    // бар на каждый C нагрева первичной воды (вода расширяется и сжимает паровой пузырь компенсатора)
#define NSR_PRIMARY_LOSS          0.003  // доля превышения над 1 баром, которая уходит в секунду (компенсатор отдаёт тепло в отсек); держать давление нагревателями нужно всегда
#define NSR_VOID_SLOPE            1.5    // насколько быстро падает охлаждение, когда давление ниже давления насыщения воды при температуре ядра (вода кипит в ядре, паровая плёнка)
#define NSR_VOID_MIN              0.05   // доля охлаждения, которая остаётся при полной паровой плёнке: при ней на полной мощности ядро плавится
#define NSR_PZR_SETPOINT          150    // бар, уставка автоматики по умолчанию
#define NSR_PZR_SET_MIN           100    // бар, нижний предел уставки
#define NSR_PZR_SET_MAX           160    // бар, верхний предел уставки (предохранительный клапан открывается раньше взрыва, но не раньше этого)
#define NSR_PZR_HEAT_RATE         1.5    // бар/с, на сколько нагреватели поднимают давление при 100%
#define NSR_PZR_HEATER_POWER      12000  // Вт при нагревателях 100%
#define NSR_PZR_SPRAY_RATE        2      // бар/с, на сколько впрыск снижает давление при 100% и полном расходе первичной воды (впрыск идёт от главного насоса)
#define NSR_PZR_RELIEF_OPEN       170    // бар, при этом давлении предохранительный клапан открывается сам
#define NSR_PZR_RELIEF_CLOSE      160    // бар, ниже этого давления клапан закрывается сам
#define NSR_PZR_RELIEF_RATE       1.2    // бар/с, на сколько открытый клапан снижает давление
#define NSR_PZR_RELIEF_DRAIN      0.08   // % запаса первичной воды в секунду, которые уносит открытый клапан
#define NSR_PZR_UNSTICK_TIME      (15 SECONDS) // сколько отсечной клапан должен простоять закрытым, чтобы залипший предохранительный клапан отпустило (ревизия 75)
#define NSR_PZR_RELIEF_STICK_PCT  3      // % шанс, что клапан после закрытия залипнет открытым (его изолирует блок-клапан на пульте)
#define NSR_PZR_LEVEL_NOM         50     // % уровня воды в компенсаторе при запасе 100% и температуре NSR_PZR_LEVEL_T_REF
#define NSR_PZR_LEVEL_PER_INV     2      // % уровня на каждый % запаса первичной воды
#define NSR_PZR_LEVEL_PER_C       0.1    // % уровня на каждый C температуры ядра (расширение воды)
#define NSR_PZR_LEVEL_T_REF       130    // C, температура, при которой запас 100% даёт NSR_PZR_LEVEL_NOM
#define NSR_PZR_LEVEL_WARN_HIGH   80     // %, тревога: уровень в компенсаторе слишком высок
#define NSR_PZR_LEVEL_CRIT_HIGH   92     // %
#define NSR_PZR_LEVEL_WARN_LOW    30     // %, тревога: уровень слишком низок (только когда реактор работает или горячий)
#define NSR_PZR_LEVEL_CRIT_LOW    18     // %
#define NSR_PZR_SOLID_LEVEL       95     // %, выше этого контур «сплошной воды»: парового пузыря нет, давление скачет
#define NSR_PZR_SOLID_GAIN        0.6    // бар/с на каждый % выше NSR_PZR_SOLID_LEVEL (расчётный уровень может быть выше 100)
#define NSR_PZR_SOLID_SWELL_MULT  6      // во сколько раз сильнее давление отвечает на нагрев воды при сплошной воде
#define NSR_PZR_HEATER_MIN_LEVEL  15     // %, ниже этого уровня нагреватели оголены и не работают
#define NSR_PZR_EMPTY_DECAY       2      // бар/с, на сколько давление падает дополнительно, когда компенсатор пуст (пузыря нет)
#define NSR_PZR_AUTO_BASE         30     // % нагревателей, которые автоматика держит при нулевой ошибке давления
#define NSR_PZR_AUTO_KP           8      // % нагревателей на каждый бар ошибки (пропорциональная часть)
#define NSR_PZR_AUTO_KI           0.05   // % в секунду на каждый бар ошибки (интегральная часть)
#define NSR_PZR_AUTO_I_MAX        60     // % предел интегральной части
#define NSR_MAKEUP_RATE           0.25   // % запаса первичной воды в секунду при подпитке 100% (при сливе в минус то же самое)
#define NSR_MAKEUP_POWER          3000   // Вт при подпитке или сливе 100%
#define NSR_ANNOUNCE_REARM        10     // бар, на сколько давление должно упасть ниже порога тревоги, чтобы голосовое оповещение о высоком давлении могло прозвучать снова (оно звучит один раз за превышение)

// Аварии по-честному (ревизия 16)
// Повреждение топлива: копится, пока зона горячая, и необратимо. Расплав наступает при 100%, а не по порогу температуры.
#define NSR_DAMAGE_TEMP           350    // C, с этой температуры топливо начинает портиться
#define NSR_DAMAGE_RATE           2      // % повреждения в секунду при температуре NSR_MELTDOWN_TEMP; скорость растёт с квадратом превышения над NSR_DAMAGE_TEMP
#define NSR_DAMAGE_WARN           5      // %, предупреждение
#define NSR_DAMAGE_CRIT           30     // %, критическая тревога
#define NSR_RADS_DAMAGE_MAX       8      // «лёгкая радиация» от повреждённого топлива при 100% (теплоноситель фонит)
// Прочность сосуда: горячий металл слабее.
#define NSR_BURST_DERATE_TEMP     350    // C, выше этой температуры давление разрыва сосуда начинает падать
#define NSR_BURST_DERATE_SPAN     800    // C сверх порога, за которые прочность упала бы до нуля (на деле её ограничивает NSR_BURST_DERATE_MIN)
#define NSR_BURST_DERATE_MIN      0.6    // нижний предел доли от NSR_PRIMARY_BURST
// Энергия взрыва. Единица: МДж. Радиус взрыва растёт с кубическим корнем энергии, как в жизни.
#define NSR_BLAST_BAR_M3          0.1    // МДж на каждый бар на каждый м3 газового пузыря (расширение пара). Вода почти несжимаема: без пузыря давление энергии не несёт
#define NSR_BLAST_FLASH_YIELD     0.15   // доля тепла перегретой воды, которая при внезапной разгерметизации идёт во взрыв (вскипание всей воды разом)
#define NSR_BLAST_FCI_YIELD       0.05   // то же при расплаве, упавшем в воду (паровой взрыв расплава)
#define NSR_WATER_MJ_PER_KG_C     0.0042 // МДж на кг воды на градус
#define NSR_PRIMARY_KG_PER_PERCENT 1.2   // кг первичной воды на 1% запаса (полный контур 120 кг)
#define NSR_VESSEL_KG_PER_PERCENT 1.08   // кг воды в сосуде на 1% уровня в режиме одного контура (60 моль)
#define NSR_SG_KG_PER_PERCENT     0.54   // кг вторичной воды на 1% уровня парогенератора (30 моль)
#define NSR_PZR_GAS_M3            2      // м3 парового пузыря компенсатора при уровне воды 0% (линейно до нуля при 100%)
#define NSR_SG_GAS_M3             1      // м3 парового пространства парогенератора (объём NSR_VESSEL_VOLUME)
#define NSR_RUPTURE_ENERGY_REF    28     // МДж: при такой энергии разрыв сосуда даёт радиус NSR_RUPTURE_RANGE (горячий контур на давлении разрыва)
#define NSR_SG_ENERGY_REF         12     // МДж: при такой энергии разрыв парогенератора даёт радиус NSR_SG_RUPTURE_RANGE (пар на давлении разрыва)
#define NSR_BLAST_MIN             4      // МДж: меньше этого разрыв гидравлический, взрыва нет, только течь
#define NSR_BLAST_RANGE_MIN       0.5    // радиус не меньше этой доли эталонного
#define NSR_BLAST_RANGE_MAX       1.6    // и не больше этой
// Течь первичного контура и потеря воды
#define NSR_LEAK_DRAIN            1.5    // % запаса в секунду, которые уносит течь при давлении NSR_PRIMARY_PRESSURE (пропорционально давлению)
#define NSR_LEAK_LOSS             0.03   // доля превышения над 1 баром, которая через течь уходит в секунду
#define NSR_LEAK_REPAIR_TEMP      60     // C, ниже этого течь можно заварить
#define NSR_LEAK_REPAIR_PRESSURE  5      // бар, ниже этого течь можно заварить
#define NSR_LEAK_WELD_TIME        (8 SECONDS) // сварка трещины
#define NSR_INV_COVER             30     // % запаса первичной воды, ниже которого зона обнажается и охлаждение падает пропорционально
// Течь трубок парогенератора, износ главного насоса (ревизия 17)
// Трубки портятся от слишком большого перепада давлений между контурами и от оголения при перегреве, повреждение необратимо; при 100% трубки текут.
#define NSR_TUBE_DP_SAFE          165    // бар: перепад «первичное давление минус давление пара», выше которого трубки портятся (в норме около 140)
#define NSR_TUBE_DP_RATE          0.25   // % повреждения трубок в секунду на каждые 10 бар сверх NSR_TUBE_DP_SAFE
#define NSR_TUBE_DRY_LEVEL        25     // % воды парогенератора, ниже которого трубки оголены и перегреваются
#define NSR_TUBE_DRY_TEMP         250    // C: горячее этого оголённые трубки портятся
#define NSR_TUBE_DRY_RATE         0.6    // % в секунду на каждые 100 C сверх NSR_TUBE_DRY_TEMP при совсем сухом парогенераторе
#define NSR_TUBE_WARN             25     // % повреждения трубок, с которого на табло предупреждение
#define NSR_TUBE_LEAK_DRAIN       0.3    // % запаса первичной воды в секунду, которые течь уносит при перепаде NSR_PRIMARY_PRESSURE (пропорционально перепаду)
#define NSR_TUBE_PLUG_STEP        15     // % трубок, которые заглушает одна сварка
#define NSR_TUBE_PLUG_MAX         60     // % трубок, больше которых заглушать нельзя
#define NSR_TUBE_PLUG_DAMAGE      40     // % повреждения оставшихся трубок после глушения (они уже слабые)
#define NSR_TUBE_PLUG_TIME        (10 SECONDS) // время сварки при глушении трубок
#define NSR_CONTAM_PER_LEAK       5      // единиц заражения вторички на каждый процент первичной воды, ушедший через течь
#define NSR_CONTAM_DECAY          0.01   // единиц заражения в секунду убывает само
#define NSR_BLOWDOWN_RATE         1.5    // продувка парогенератора (ревизия 83): % уровня воды парогенератора в секунду уходит за борт
#define NSR_BLOWDOWN_MIN          30     // % уровня, ниже которого вентиль продувки закрывается сам (выше NSR_SG_COVER_LEVEL, трубки не оголяются)
#define NSR_BLOWDOWN_LINK_RANGE   2      // вентиль продувки берёт ближайший парогенератор с той же меткой в этом радиусе, клеток
#define NSR_LAMP_LABEL_FONT       4      // ревизия 85: размер шрифта подписей под лампами табло, px (было 5: подписи слипались, автор просил поджать на пару пикселей)
#define NSR_BILGE_CAPACITY        2400   // ревизия 86: сколько воды (единиц глубины Bay) вмещает трюм под палубой: примерно две с половиной полные продувки парогенератора; полный трюм перекрывает все сливы. Число [TBD]
#define NSR_BILGE_PUMP_RATE       30     // ревизия 86: единиц воды в секунду откачивает трюмная откачка за борт (полный трюм откачивается за 80 секунд). Число [TBD]
#define NSR_BLOWDOWN_SPILL        20     // ревизия 84: единиц глубины воды Bay в секунду, которые вентиль продувки выплёскивает на свою клетку (слив уносит её за борт)
#define NSR_LOOP_CONTAM_SHARE     0.5    // заражение второго контура (ревизия 83): какая доля заражения парогенератора доходит до контура
#define NSR_LOOP_CONTAM_RATE      0.3    // единиц в секунду растёт заражение контура к уровню источника (ревизия 85: было 0.1)
#define NSR_LOOP_CONTAM_DECAY     0.08   // единиц в секунду убывает заражение контура само: с 50 примерно за 10 минут (ревизия 85, автору «40 минут душновато»; было 0.02)
#define NSR_RADS_LOOP             2      // «лёгкая радиация» от каждой машины второго контура (турбина, конденсатор, питательный насос) при заражении контура 100
#define NSR_RADS_TUBE_LEAK        3      // «лёгкая радиация» от парогенератора при заражении 100
// Износ главного циркуляционного насоса: кавитация (пар в ядре), горячая вода, сухой ход (мало воды). При 100% ротор заклинивает.
#define NSR_PPUMP_WEAR_WARN       40     // % износа, с которого на табло предупреждение
#define NSR_PPUMP_CAV_RATE        1      // % износа в секунду при полной потере охлаждения на полных оборотах
#define NSR_PPUMP_HOT_TEMP        320    // C: горячее этого первичная вода портит уплотнения
#define NSR_PPUMP_HOT_RATE        0.5    // % в секунду на каждые 100 C сверх NSR_PPUMP_HOT_TEMP на полных оборотах
#define NSR_PPUMP_DRY_RATE        1.5    // % в секунду при пустом первичном контуре (сухой ход) на полных оборотах
#define NSR_PPUMP_SEIZE_DECEL     40     // % оборотов в секунду, с которой заклинивший ротор встаёт
#define NSR_PPUMP_REPAIR_TEMP     80     // C: менять подшипники можно, когда первичная вода остыла ниже этого и ротор стоит
#define NSR_PPUMP_REPAIR_TIME     (8 SECONDS) // время замены подшипников гаечным ключом

// Ревизия 18: физические трубы первичного контура (submarine_primary_pipe.dm), потеря теплоносителя, радиоактивные лужи
#define NSR_PIPE_HEALTH           150    // прочность сегмента трубы
#define NSR_PIPE_CRACK_FRAC       0.5    // сегмент с прочностью ниже этой доли даёт трещину (слабая течь), с нулевой прочностью разорван (сильная)
#define NSR_PIPE_CRACK_WEIGHT     0.08   // доля разрыва, которую уносит трещина
#define NSR_PIPE_LEAK_MAX         3      // сколько «разрывов» сразу может течь (две разорванные трубы почти не отличаются от одной)
#define NSR_PIPE_DRAIN            2.5    // % запаса первичной воды в секунду, которые уносит полный разрыв при давлении NSR_PRIMARY_PRESSURE (пропорционально давлению)
#define NSR_PIPE_LOSS             0.06   // доля превышения над 1 баром, которая через полный разрыв уходит в секунду
#define NSR_PIPE_BURST_MARGIN     5      // бар: труба слабее сосуда, при давлении ниже давления разрыва сосуда на столько её начинает рвать
#define NSR_PIPE_STRESS_RATE      8      // прочности в секунду на каждый бар сверх этого порога; бьёт самый слабый сегмент
#define NSR_PIPE_REPAIR_TEMP      60     // C, ниже этого трубу можно варить
#define NSR_PIPE_REPAIR_PRESSURE  5      // бар, ниже этого трубу можно варить
#define NSR_PIPE_WELD_TIME        (10 SECONDS) // время ремонта сегмента сваркой
#define NSR_PIPE_WELD_FUEL        5      // топлива сварщика на ремонт
#define NSR_RADS_PIPE_BREAK       6      // «лёгкая радиация» от разорванной трубы при давлении NSR_PRIMARY_PRESSURE (пропорционально давлению)
#define NSR_PUDDLE_STEP           3      // % запаса первичной воды, которые должны вытечь, чтобы появилась ещё лужа
#define NSR_PUDDLE_MAX            10     // лужи у одной трубы не больше стольких
#define NSR_PUDDLE_RADS           1.5    // «лёгкая радиация» от свежей лужи (умножается на 1 + повреждение топлива / 20)
#define NSR_PUDDLE_DECAY          0.0008 // доля силы лужи, которая распадается за секунду (период полураспада около 14 минут)
#define NSR_PUDDLE_MIN            0.05   // слабее этого лужа высыхает и исчезает

// ---- из submarine_corium.dm (ревизия 68, идея Е9: последствия аварии; все числа черновые [TBD])
#define NSR_AFTERMATH_DELAY       (3 SECONDS) // обломки и кориум появляются через столько после взрыва
#define NSR_WRECK_COLOR           "#554433"   // цвет разрушенного ядра и секций
#define NSR_DEBRIS_COUNT          6           // кучек обломков после разрыва сосуда или взрывного расплава
#define NSR_DEBRIS_RANGE          2           // обломки падают в таком радиусе от ядра, клеток (в пределах комнаты)
#define NSR_DEBRIS_RADS           2.5         // излучение одной кучки обломков (в единицах SSradiation)
#define NSR_DEBRIS_WASTE          1           // кусков отходов из одной кучки обломков
#define NSR_CORIUM_TILES          5           // клеток вокруг ядра, на которые растекается кориум
#define NSR_CORIUM_RADS           6           // излучение горячего кориума
#define NSR_CORIUM_SLAG_RADS      3           // излучение застывшего кориума (шлака)
#define NSR_CORIUM_COOL_TIME      300         // через сколько секунд горячий кориум застывает
#define NS_FAULT_BUZZ_VOLUME     55           // ревизия 75: громкость зацикленного низкого гудка сбоя пульта (после взрыва реактора или секции турбины), он звучит до подтверждения на пульте или нажатия на маяк
#define NSR_CORIUM_BURN_TIME      60          // через сколько секунд горячий кориум прожигает пол на палубу ниже (ревизия 73, решение автора: не глубже одной палубы; работает, только если ниже есть палуба)
#define NSR_CORIUM_BURN           15          // ожог каждой ноге, когда ступаешь на горячий кориум

// Ревизия 76: разрушенное ядро остывает и сбрасывает давление (раньше его физика замирала, и разорванные трубы текли вечно),
// горячий кориум можно быстро остудить водой из ёмкости, огнетушителя или залитого пола (submarine_corium.dm)
#define NSR_DEAD_VENT_RATE        0.12   // доля превышения над 1 баром, которая уходит в секунду у разрушенного ядра (период полураспада около 6 с)
#define NSR_DEAD_DRAIN            1.5    // % запаса первичной воды в секунду, которые вытекают из разрушенного контура
#define NSR_DEAD_COOL_RATE        0.012  // доля превышения над температурой отсека, которая уходит в секунду у разрушенного ядра (около 6 минут до 60 C)
#define NSR_CORIUM_WATER_COOL     15     // на сколько секунд сокращается время застывания кориума от каждой единицы воды
#define NSR_CORIUM_POUR           30     // единиц воды из ёмкости за одно выливание на кориум
#define NSR_CORIUM_STEAM_MOLES    0.4    // моль пара от каждой единицы воды, вскипевшей на кориуме
#define NSR_CORIUM_STEAM_TEMP     420    // K, температура этого пара
#define NSR_CORIUM_FLOOD_DEPTH    3      // глубина воды на клетке, при которой кориум остывает сам (затопление)
#define NSR_CORIUM_FLOOD_RATE     1.5    // единиц воды в секунду, которые считаются за залитый пол

// Ревизия 74: технический бак воды, забортный приёмник и фильтр (submarine_water.dm). Единица воды в баке это 1% номинального запаса первичного контура.
#define NSR_TANK_MAX              200    // единиц воды в техническом баке
// Ревизия 76: физическая водяная сеть. Бак, забортный приёмник и насос подпитки подключены настоящими водяными трубами (CONNECT_TYPE_WATER),
// вода это вещество Water (GAS_LIQUID_WATER) в газовой смеси сети, 1 единица воды = NSR_MOLES_PER_PERCENT моль. Давление в сети только следствие объёма
#define NSR_TANK_VOLUME           40000  // л, объём смеси бака (при 150 единицах воды давление в сети около 4,5 бар)
#define NSR_WATER_PORT_VOLUME     3000   // л, объём скрытого фланца, которым машина (приёмник, насос подпитки) подключена к трубе
#define NSR_WATER_TEMP            (T0C + 12) // K, температура воды в сети (забортная вода холодная)
#define NSR_TANK_PX               57     // высота воды в стеклянном баке в пикселях спрайта (нижний тайл 28, верхний 29, см. icons/obj/submarine_tank.dmi)
#define NSR_TANK_PX_BOTTOM        28
#define NSR_TANK_GLASS_HP         80     // прочность одной стеклянной секции бака
#define NSR_TANK_SPILL            0.5    // единиц воды в секунду выливается через одну разбитую секцию
#define NSR_TANK_FLOOR_PER_UNIT   90     // сколько воды на полу (глубины стока Bay) даёт единица воды из бака (у стокового бака 100 на единицу; лужа тоньше 3 исчезает сама)
#define NSR_LEAK_FLUID_PER_MOLE   1.5    // сколько воды на полу даёт моль воды, вытекшей из водяной трубы (раньше уходила в воздух и конденсировалась по 3-5 на случайную клетку, поэтому лужи были тонкими и исчезали)
#define NSR_FLUID_MIN_CHUNK       30     // наименьшая порция воды, которую источник выливает на пол разом: в Бэе слой тоньше 3 исчезает сам, а порция растекается на 4-9 клеток
#define NSR_TANK_GLASS_SHEETS     2      // листов стекла на замену одной секции
#define NSR_TANK_GLASS_FIX_TIME   (6 SECONDS)
// Ревизия 77: остовы разрушенных машин (submarine_rebuild.dm) и запасной ящик
#define NSR_WRECK_CUT_TIME        (8 SECONDS)   // вырезать обгоревший остов сваркой
#define NSR_WRECK_BUILD_TIME      (10 SECONDS)  // собрать машину заново сваркой
#define NSR_WRECK_FUEL            5             // топлива сварки на каждый из этих двух шагов
#define NSR_WRECK_STEEL           5             // листов стали на обычную машину
#define NSR_WRECK_CABLE           4             // мотков кабеля на обычную машину
#define NSR_WRECK_STEEL_HEAVY     10            // на тяжёлую (парогенератор, компенсатор, насос контура, секция турбины, генератор)
#define NSR_WRECK_CABLE_HEAVY     8
#define NSR_SPARES_STEEL          50            // в запасном ящике
#define NSR_SPARES_CABLE        30 // не больше размера одной катушки кабеля (30), иначе ящик с катушкой сверх предела (было 40)
#define NSR_SPARES_GLASS          10
#define NSR_TANK_START            150    // сколько воды в баке при старте
#define NSR_TANK_WARN             30     // % бака: ниже этого строка на пульте жёлтая, ниже NSR_TANK_CRIT красная
#define NSR_TANK_CRIT             10
#define NSR_INTAKE_RATE           0.15   // единиц воды в секунду через чистый фильтр (насос подпитки на 100% берёт NSR_MAKEUP_RATE = 0.25)
#define NSR_INTAKE_POWER          1500   // Вт, пока приёмник качает
#define NSR_FILTER_CLOG_PER_UNIT  0.25   // % засорения фильтра на каждую единицу прокачанной воды: засоряется после 400 единиц
#define NSR_FILTER_BACKWASH_CUT   50     // на сколько % продувка снимает засорение
#define NSR_FILTER_RESIDUE        10     // % необратимого засорения, который каждая продувка добавляет фильтру
#define NSR_BACKWASH_COST         8      // единиц воды из бака уходит на одну продувку
#define NSR_BACKWASH_TIME         (8 SECONDS)
#define NSR_FILTER_SWAP_TIME      (5 SECONDS)
#define NSR_INTAKE_REPAIR_TIME    (10 SECONDS)
#define NSR_INTAKE_LEAK_STEP      (4 SECONDS) // как часто повреждённый приёмник с открытым клапаном подливает забортную воду на пол
#define NSR_INTAKE_LEAK_AMOUNT    90     // сколько воды за раз
#define NSR_INTAKE_LEAK_DEPTH     FLUID_SHALLOW // выше этой глубины на клетке приёмника лужа уже не растёт
#define NSR_CORIUM_WASTE          2           // кусков отходов из одной клетки шлака
#define NSR_DIG_TIME              (5 SECONDS) // сколько лопатой убирать одну кучку
#define NSR_WASTE_RADS            1.5         // излучение куска радиоактивных отходов (вне контейнера)
#define NSR_WASTE_PER_CONTAINER   4           // сколько кусков вмещает свинцовый контейнер
#define NSR_WASTE_CONTAINER_RADS  0.4         // излучение контейнера на каждый кусок внутри

// ---- из submarine_rebuild.dm (ревизия 69, идея Е9, часть 2: перестройка реактора; все числа черновые [TBD])
#define MATERIAL_LEAD             "lead"      // свинец: в стоковом Бэе его нет, материал добавлен в submarine_rebuild.dm
#define NSR_REBUILD_STEEL         10          // листов стали на каркас нового реактора
#define NSR_REBUILD_GRAPHITE      8           // листов графита на кладку замедлителя
#define NSR_REBUILD_LEAD          8           // листов свинца на защитную обшивку
#define NSR_REBUILD_CABLE         10          // единиц кабеля на проводку приводов
#define NSR_REBUILD_CUT_TIME      (8 SECONDS) // вырезать остов сваркой
#define NSR_REBUILD_PART_TIME     (3 SECONDS) // заложить одну партию материала, трубу или стержень
#define NSR_REBUILD_WELD_TIME     (10 SECONDS) // заварить собранный сосуд
#define NSR_REBUILD_CUT_FUEL      5           // топлива сварки на резку остова
#define NSR_REBUILD_WELD_FUEL     8           // топлива сварки на сварку сосуда
#define NSR_REBUILD_WRECK_WASTE   2           // кусков отходов из самого остова (и ещё по куску из каждого ТВЭЛа внутри)

// ---- ревизия 70: защита от параллельных действий (автор нашёл дюп плит ключом и двойную вставку стержней)
/// Все ожидания (do_after) в коде лодки уникальны: один человек не запускает два одинаковых действия сразу, а над одним предметом одновременно работает один.
#define NSR_DO_AFTER(user, delay, target) do_after(user, delay, target, DO_DEFAULT | DO_BOTH_UNIQUE_ACT)
#define NSR_SPILL_STEAM_MOLES     25     // моль пара в помещение на каждый процент вытекшей воды при полном вскипании (вода горячее 300 C)

// Ревизия 19: автоматика реактора (подпитка по уровню, стержни по температуре) и аварийная защита (авто-SCRAM)
// Автоматика подпитки держит уровень воды в компенсаторе: ПИ-регулятор, поток от -100 (слив) до 100 (подпитка).
#define NSR_AUTO_MAKEUP_SET       50     // % уровня воды в компенсаторе, который по умолчанию держит автоматика подпитки
#define NSR_AUTO_MAKEUP_SET_MIN   25     // % нижний предел уставки
#define NSR_AUTO_MAKEUP_SET_MAX   75     // % верхний предел уставки (выше начинается «сплошная вода»)
#define NSR_AUTO_MAKEUP_KP        4      // % подпитки на каждый % ошибки по уровню (пропорциональная часть)
#define NSR_AUTO_MAKEUP_KI        0.08   // % подпитки в секунду на каждый % ошибки (интегральная часть)
#define NSR_AUTO_MAKEUP_HI_CUT    80     // % уровня, выше которого автоматика только сливает, не подпитывает (не даёт войти в сплошную воду)
// Автоматика стержней держит температуру ядра: один ПИ-регулятор двигает все четыре стержня вместе. Работает только в режиме двух контуров.
#define NSR_AUTO_RODS_SET         140    // C, температура ядра, которую по умолчанию держит автоматика стержней
#define NSR_AUTO_RODS_SET_MIN     100    // C, нижний предел уставки
#define NSR_AUTO_RODS_SET_MAX     200    // C, верхний предел уставки (ниже NSR_TEMP_WARN: автоматика не должна вести зону к тревоге)
#define NSR_AUTO_RODS_KP          1.5    // % стержней на каждый C ошибки по температуре (пропорциональная часть)
#define NSR_AUTO_RODS_KI          0.04   // % стержней в секунду на каждый C ошибки (интегральная часть)
// Аварийная защита (RPS): если включена, сама роняет стержни (SCRAM) при одном из условий. По умолчанию выключена.
// Низкие пороги действуют только когда реактор работает или горячий (стержни подняты или идёт к тому, зона горячее точки кипения).
#define NSR_RPS_TEMP              320    // C, температура ядра (топливо начинает портиться с NSR_DAMAGE_TEMP)
#define NSR_RPS_PRESS_HIGH        175    // бар, давление первичного контура (предохранительный клапан открывается раньше, при NSR_PZR_RELIEF_OPEN)
#define NSR_RPS_PRESS_LOW         110    // бар, давление первичного контура
#define NSR_RPS_LEVEL_HIGH        90     // % уровня воды в компенсаторе
#define NSR_RPS_LEVEL_LOW         20     // % уровня воды в компенсаторе
#define NSR_RPS_STEAM_PRESS       100    // бар, давление пара (взрыв парогенератора при NSR_PRESSURE_BURST)
#define NSR_RPS_WATER             12     // % воды в самом низком парогенераторе (или в сосуде)
#define NSR_RPS_COOLING           0.3    // доля охлаждения ядра ниже этой (паровая плёнка): защита срабатывает

// Ревизия 20: форсаж реактора (ревизия 75: в игре это Нейтронный ускоритель 3000 от НТ, он стреляет пучками нейтронов в зону и этим ускоряет реакцию). Тепловая мощность растёт во столько же раз при тех же стержнях: больше пара, больше электричества, но меньше запас до порогов,
// сильнее фон, больше остаточное тепло после остановки. Выключается сам при SCRAM. Работает только в режиме двух контуров.
#define NSR_BOOST_MULT            1.3    // во сколько раз форсаж увеличивает тепловую мощность (и остаточное тепло, и излучение)
#define NSR_BOOST_RATE            0.01   // изменение множителя в секунду: от обычного режима до полного форсажа 30 секунд

// Ксенон (ревизия 22): после остановки или сброса мощности копится яд, который съедает часть хода стержней. Время игровое, сжатое.
// Равновесие при стержнях 100% не штрафуется (запас стержней его покрывает), штраф даёт только избыток сверх него: яма после SCRAM или сброса мощности.
#define NSR_XENON_LAMBDA_I        0.001445 // 1/с, распад йода (полураспад 480 с; ревизия 75: было 120 с, ксенон появлялся сразу после падения стержней)
#define NSR_XENON_LAMBDA_X        0.000868 // 1/с, распад ксенона (полураспад 800 с; было 200 с)
#define NSR_XENON_BURNOUT         0.00434  // 1/с, выгорание ксенона потоком при полной мощности (5 x NSR_XENON_LAMBDA_X; было 6)
#define NSR_XENON_WORTH           34      // процентов хода стержней за каждую единицу ксенона сверх равновесия полной мощности (после полной мощности пик около 2,4: потеря около 48%)
#define NSR_XENON_WARN            10      // потеря хода стержней (%), с которой плитка жёлтая
#define NSR_XENON_CRIT            35      // потеря хода стержней (%), с которой плитка красная

// Топливо (ревизия 23): четыре ТВЭЛа в ядре, у каждого изотоп (мощность и реакция) и выгорание. Выгорание идёт от потока, а не от времени.
#define NSR_FUEL_SLOTS            4      // ТВЭЛов в ядре
#define NSR_FUEL_LIFE             2600   // с (было 2400, ревизия 70: выгорание медленнее примерно на 8 %): ТВЭЛ выгорает за это время при потоке 1 (стержни 100%, топливо мощности 1, без форсажа)
#define NSR_FUEL_BURN_EXP         1.6    // выгорание растёт как поток в этой степени: около 43 минут при 100%, около 70 при 70%, около 2 часов при 50% (до ревизии 54 было вчетверо быстрее)
#define NSR_ROD_RADS_MAX          1.5    // излучение полностью изношенного стержня СУЗ в руках или на полу (ревизия 70, мини-механика: активация нейтронами), растёт с износом
#define NSR_ROD_RADS_WEAR         5      // износ, %, с которого стержень начинает фонить
#define NSR_FUEL_TAIL             15     // за столько процентов до конца выгорания отдача ТВЭЛа падает до нуля
#define NSR_FLUX_TAU              3      // с: за это время поток догоняет стержни при реакции топлива 1 (медленное топливо отстаёт сильнее)
#define NSR_FUEL_WARN             80     // выгорание самого выгоревшего ТВЭЛа (%), с которого плитка жёлтая
#define NSR_FUEL_CRIT             95     // и красная
#define NSR_FUEL_SWAP_TEMP        60     // C: горячее ядро перегружать нельзя
#define NSR_FUEL_SWAP_PRESSURE    3      // бар: под давлением каналы не открыть
#define NSR_FUEL_SWAP_TIME        (3 SECONDS) // сколько вынимать или вставлять один ТВЭЛ
#define NSR_RADS_SPENT_MAX        5      // «лёгкая радиация» от ТВЭЛа с выгоранием 100% (предмет в руках и в ящике, в ядре суммой по четырём)

// Пороги тревог и катастроф
#define NSR_TEMP_WARN             200    // C (в ревизии 13 было 150)
#define NSR_TEMP_CRIT             300    // C (было 250)
#define NSR_MELTDOWN_TEMP         450    // C, при этой температуре топливо портится со скоростью NSR_DAMAGE_RATE (расплав это 100% повреждения, а не порог)
#define NSR_PRESSURE_WARN         70     // бар
#define NSR_PRESSURE_CRIT         90     // бар
#define NSR_PRESSURE_BURST        110    // бар, взрыв сосуда
#define NSR_COOLANT_WARN          40     // процентов воды
#define NSR_COOLANT_CRIT          15     // процентов воды
#define NSR_SCRAM_RESET_TEMP      150    // C, ниже этого можно сбросить SCRAM

// Катастрофы и радиация
#define NSR_RUPTURE_RANGE         10     // параметр range для explosion(); у стандартной пропорции 1:2:4
#define NSR_RADS_RUNNING_MAX      6      // «лёгкая радиация при работе», стержни 100%
#define NSR_RADS_OPEN_CASING_MULT 4      // множитель, если снята броня хотя бы с одной секции
#define NSR_RADS_RUPTURE          30     // одиночный импульс при взрыве сосуда
#define NSR_RADS_MELTDOWN         40     // каждый тик после расплава
#define NSR_RADS_DECAY_MAX        2      // «лёгкая радиация» от остаточного тепла при полном его уровне (после остановки зона всё ещё фонит)
#define NSR_RADS_LEAK             4      // «лёгкая радиация» от течи первичного контура при давлении NSR_PRIMARY_PRESSURE (меньше при меньшем давлении)

// Управление и прочее
#define NSR_ROD_COUNT             4      // число стержней, у каждого свой привод
#define NSR_ROD_SPEED             2      // ход стержней, процентов в секунду: шаг в 10% занимает 5 секунд
#define NSR_ROD_SPEED_SCRAM       25     // ход стержней при SCRAM, процентов в секунду: полный ход за 4 секунды
#define NSR_ROD_WEAR_MOVE         0.006  // износ стержня (ревизия 26), % на каждый процент хода: полный ход туда и обратно 1,2 %
#define NSR_ROD_WEAR_FLUX         0.02   // износ стержня, % в секунду при потоке 1 (около 1,2 % в минуту на полной мощности)
#define NSR_ROD_WEAR_SCRAM        0.03   // износ стержня при сбросе, % на каждый процент высоты: полный сброс 3 %
#define NSR_ROD_WEAR_SLOW         40     // износ, %, с которого привод стержня начинает тормозить
#define NSR_ROD_WEAR_WARN         60     // износ, %, с которого горит плитка ИЗНОС СТЕРЖНЕЙ (жёлтая)
#define NSR_ROD_JAM_WEAR          100    // износ, %, на котором стержень заклинивает: вверх не идёт, вниз идёт медленно (красная плитка)
#define NSR_ROD_SLOW_MIN          0.3    // доля скорости у стержня на пределе износа
#define NSR_VALVE_STEP            10     // шаг клапанов, процентов
#define NSR_SECTION_LINK_RANGE    3      // радиус поиска секций от ядра, тайлов
#define NSR_PIPING_LINK_RANGE     7      // радиус поиска питательного насоса, входного и парового порта от ядра, тайлов (ревизия 46: зал стал шире)
#define NSR_CASING_TIME           (3 SECONDS)
#define NSR_ALARM_REPEAT          (6 SECONDS)
/// Через сколько после ann_crit звучит сигнал давления или температуры (длина ann_crit 1,25 с).
#define NSR_ALARM_WARN_REPEAT     (4 SECONDS) // ревизия 70: сигнал первой ступени (ещё не опасность) повторяется, пока тревога держится
#define NSR_ALARM_WARN_GAP        11          // ревизия 70: двойной сигнал первой ступени: вторая нота через столько десятых секунды
#define NSR_ALARM_LOOP_VOLUME     55          // ревизия 70: громкость непрерывной сирены по температуре и давлению
#define NSR_ALARM_FOLLOWUP        14

// Провода пульта турбины (ревизия 33): биты для /datum/wires/submarine_turbine_console
#define NST_WIRE_ACCESS           1      // кардридер: оборвать = доступ не проверяется, импульс = 30 секунд подходит любая карта
#define NST_WIRE_PROTECT          2      // цепь защиты: оборвать = защита не работает, импульс = стопорный клапан закрывается
#define NST_WIRE_LAMP             4      // лампа табло: оборвать = плитка «защита отключена» не горит
#define NST_WIRE_DESK_ID        1      // кардридер ключа обхода на столе: оборвать = допуск не проверяется, импульс = 30 секунд подходит любая карта
#define NST_WIRE_DESK_STOP      2      // цепь аварийного останова на столе: оборвать = красная кнопка не работает, импульс = стопорный клапан закрывается
#define NST_WIRE_DESK_LAMP      4      // индикация на столе: оборвать = лампы и дисплей тёмные, импульс = проверка ламп на 5 секунд
#define NSR_WIRE_DESK_SCRAM     1      // цепь SCRAM на столе реактора: оборвать = красная кнопка щёлкает впустую, импульс = SCRAM
#define NSR_WIRE_DESK_RPS       2      // реле защиты реактора: оборвать = защита не срабатывает сама (лампа «защита включена» врёт), импульс = SCRAM
#define NSR_WIRE_DESK_LAMP      4      // индикация стола реактора: оборвать = лампы и дисплей тёмные, импульс = проверка ламп на 5 секунд
#define NSR_WIRE_AUX_PUMPS      1      // цепь насосов вспомогательного стола: оборвать = кнопки насосов мёртвые, импульс = заклинивает их на 10 секунд
#define NSR_WIRE_AUX_PZR        2      // цепь компенсатора давления: нагреватели, впрыск, предохранитель, блокировка предохранителя, автоматика давления
#define NSR_WIRE_AUX_AUTO       4      // цепь автоматик и клапанов: форсаж, автоматики питания и подпитки, паровые клапаны
#define NSR_AUX_PUMPS           1      // к какой цепи относится орган вспомогательного стола (то же число, что у провода)
#define NSR_AUX_PZR             2
#define NSR_AUX_AUTO            4
#define NSR_AUX_JAM_TIME        100    // дс: на сколько цепь заклинивает после импульса мультитула
#define NS_TIP_DELAY            4      // дс: сколько держать курсор на органе стола, чтобы появилась подсказка

// ---- из submarine_turbine.dm (ревизия 44: порядок файлов не должен иметь значения) ----
// Секции
#define NST_STAGE_HP              1      // номер ступени: высокого давления
#define NST_STAGE_LP1             2      // низкого давления, первая
#define NST_STAGE_LP2             3      // низкого давления, вторая
#define NST_LINK_RANGE            6      // радиус поиска секций от генератора, тайлов
#define NST_VOL_HP                300    // л, объём газа на каждой стороне секции высокого давления
#define NST_VOL_LP                600    // л, то же для секций низкого давления
#define NST_K_HP                  0.032  // моль/с на кПа перепада при открытой заслонке
#define NST_K_LP1                 0.15
#define NST_K_LP2                 0.37
#define NST_W0                    1200   // Дж/моль на единицу ln(P_вх / P_вых)
#define NST_P_OUT_MIN             50     // кПа: ниже этого давления на выходе работа расширения не растёт (настоящего вакуума в игре нет)
#define NST_EXHAUST_MIN_TEMP      (T0C + 40) // K, ниже этого отработанный пар в расчёте температуры не остывает
#define NST_HEALTH_FLOOR          0.3    // доля работы, которую даёт секция с нулевым здоровьем (повреждённая работает хуже)

// Вал и генератор
#define NST_SHAFT_INERTIA         36     // кг*м^2, момент инерции вала со всеми секциями и ротором генератора (до ревизии 73 было 12: вал раскручивался за 10 секунд)
#define NST_RPM_PER_RADS          9.5493 // об/мин на рад/с (60 / 2 пи)
#define NST_WINDAGE               58.6   // Вт на (тыс. об/мин)^3: 30 кВт при 8000, около 240 кВт при 16000
#define NST_BEARING               2500   // Вт на (тыс. об/мин): подшипники и уплотнения, трение, не зависящее от пара (ревизия 73): 19 кВт при 7500. Вместе с парусностью холостой ход на 7500 это около 43 кВт, около 10% полного пара, поэтому 1-3% пара вал не держат
#define NST_VR_RUN                25000  // об/мин: скорость, на которой работа пара по лопаткам обнулилась бы (ревизия 73: отношение скоростей лопатки и струи). На малых оборотах пар даёт меньше, максимум около половины этого
#define NST_VR_NORM               0.84   // 4*x*(1-x) при x = 7500/NST_VR_RUN: так на рабочих 7500 множитель равен 1
#define NST_VR_FLOOR              0.1    // минимальный множитель работы пара: вал страгивается с места
#define NST_BRAKE_RPM             3500   // об/мин: ниже этих оборотов при закрытом паре и разомкнутом автомате вал тормозится (ревизия 73)
#define NST_BRAKE_COEF            30000  // Вт на (тыс. об/мин): мощность тормоза; с 3500 до остановки около 45 секунд
#define NST_GEN_EFF               0.95   // КПД генератора
#define NST_GEN_MAX               350000 // Вт, максимум генератора (250000 до ревизии 20)
#define NST_RPM_SYNC_LO           5000   // рабочее окно: с этих оборотов генератор отдаёт полную мощность
#define NST_RPM_SYNC_HI           10000  // до этих
#define NST_RPM_TRIP_LO           4500   // ниже автомат отключается сам; между TRIP_LO и SYNC_LO выдача линейно растёт
#define NST_RPM_TRIP_HI           10500  // выше автомат отключается сам; между SYNC_HI и TRIP_HI выдача линейно падает
#define NST_RPM_STOP              11000  // стопорный клапан закрывается сам
#define NST_RPM_STOP_RESET        8000   // сбросить стопорный клапан можно, когда обороты ниже этих (до ревизии 73 было 6000: вал стал тяжелее и выбегает дольше)
#define NST_COND_TRIP_BAR         6      // бар у конденсатора: если давление выше этого держится NST_COND_TRIP_TIME секунд, стопорный клапан закрывается
#define NST_COND_TRIP_TIME        5      // с
#define NST_RPM_DAMAGE            12000  // выше этих оборотов секции получают повреждения
#define NST_RPM_EXPLODE           16000  // на этих оборотах самая слабая целая секция разрушается
#define NST_DAMAGE_RATE           0.02   // доля здоровья в секунду на каждую 1000 об/мин сверх NST_RPM_DAMAGE
#define NST_WRECK_ENERGY_KEEP     0.25   // какая доля энергии вала остаётся после разрушения секции (оторвало лопасть)
#define NST_SECTION_EXPLOSION     5      // параметр range для explosion(): меньше, чем у реактора (10); при 5 ядро взрыва это 1 тайл

// Лопаточные венцы (этап 3в-2, часть 1): в каждой секции пять рядов лопастей, у каждого своё состояние 0-1
#define NST_ROWS                  5      // рядов лопастей в секции
#define NST_ROW_LOSS_KEEP         0.85   // доля энергии вала, которая остаётся, когда срывает один ряд лопастей
#define NST_STRESS_LP             3      // множитель износа от перебора оборотов у длинных лопастей низкого давления (у высокого 1; до ревизии 31 было 2)
#define NST_EROSION_RATE          0.00006 // доля здоровья ряда в секунду при расширении 100%, оборотах 10000 и множителях 1 (около 22% в час)
#define NST_EROSION_MIN_RPM       500    // ниже этих оборотов эрозии нет
#define NST_EROSION_HP            0.2    // множитель эрозии у высокого давления (пар сухой, почти не страдает)
#define NST_EROSION_LP1           2      // у первой низкого давления (до ревизии 31 было 1)
#define NST_EROSION_LP2           3      // у второй низкого давления (самый влажный пар; до ревизии 31 было 1.5)
#define NST_BACKP_BAR             2.5    // бар у конденсатора: выше этого вакуум плохой, лопасти низкого давления перегреваются и изнашиваются (на NST_COND_TRIP_BAR быстрее всего)
#define NST_BACKP_RATE            0.0005 // доля здоровья ряда в секунду при давлении у конденсатора NST_COND_TRIP_BAR и оборотах 10000 при множителе ступени 1
#define NST_BACKP_LP1             0.5    // множитель перегрева у первой низкого давления (дальше от конденсатора)
#define NST_BACKP_LP2             1      // у второй низкого давления (она стоит прямо на выпуске)
#define NST_CYCLE_FATIGUE         0.004  // доля здоровья каждого ряда за один цикл: пуск с нуля, срабатывание стопорного клапана, защитный сброс нагрузки
#define NST_START_RPM_LO          200    // вал считается остановленным ниже этих оборотов
#define NST_START_RPM_HI          1000   // разгон выше этих оборотов после остановки считается пуском
#define NST_SND_RPM_ON            300    // выше этих оборотов вал «работает»: один раз играет звук пуска, потом гул
#define NST_SND_RPM_OFF           200    // ниже этих оборотов вал «остановился»: гул обрывается, один раз играет звук остановки
#define NST_SND_LOOP_DELAY        (14 SECONDS) // гул включается после звука пуска (он ~16 с), чтобы они не накладывались

// Регулятор оборотов
#define NST_GOV_KP                200    // ПИ-регулятор (ревизия 73): процентов хода заслонки на каждую 1000 об/мин ошибки (пропорциональная часть: заслонка открыта полностью, пока вал ниже уставки на 500)
#define NST_GOV_KI                3      // процентов хода в секунду на каждую 1000 об/мин ошибки (интегральная часть, держит уставку под нагрузкой)
#define NST_GOV_OPEN_RATE         3      // процентов хода в секунду: быстрее регулятор заслонку не открывает (прогрев), закрывает сразу
#define NST_GOV_SET_DEFAULT       7500   // об/мин, уставка по умолчанию
#define NST_AUTO_SYNC_HOLD        10     // секунд, сколько обороты должны держаться рядом с сетью (NST_AUTO_SYNC_SLIP), прежде чем регулятор начнёт ловить фазу и сам включит автомат генератора (до ревизии 73: 5 с в рабочем окне)
#define NST_AUTO_SYNC_SLIP        20     // об/мин: насколько вал может отставать от сети или опережать её при автосинхронизации
#define NST_AUTO_SYNC_PHASE       8      // градусов: автосинхронизация замыкает автомат только если фаза не дальше этого от нуля
#define NST_AUTO_SYNC_BIAS        4      // об/мин: на столько регулятор держит вал быстрее сети, чтобы фаза медленно проходила через нуль
#define NST_AUTO_SYNC_CATCH       300    // об/мин: автосинхронизация следит за сетью, только если уставка регулятора не дальше этого от NST_RPM_RATED
// Синхронизация с сетью (ревизия 73)
#define NST_RPM_RATED             7500   // об/мин, обороты, на которых частота генератора равна частоте сети
#define NST_GRID_WANDER           8      // об/мин: амплитуда медленного «плавания» частоты сети вокруг номинала
#define NST_GRID_WANDER_PERIOD    83     // секунд, период плавания частоты сети
#define NST_SYNC_SLIP             40     // об/мин: при большей разнице вала и сети автомат замкнуть нельзя (сервер отказывает)
#define NST_SYNC_PHASE            15     // градусов: допуск по фазе; автомат, замкнутый с большим сдвигом, выбивает обратно скачком тока (в шаблонах пульта число 15 написано руками)
#define NST_SYNC_BURN             120    // градусов: при сдвиге больше этого скачок тока пробивает обмотки генератора (число 120 написано руками в шаблонах пульта)
#define NST_SYNC_RATE             0.6    // градусов в секунду на каждый об/мин разницы с сетью: 10 об/мин это круг за минуту
#define NST_GOV_SET_MIN           3000
#define NST_GOV_SET_MAX           10000
#define NST_GOV_SET_STEP          500
#define NST_GOV_SET_MID           50     // мелкие шаги уставки (ревизия 73), чтобы подстраивать обороты под сеть
#define NST_GOV_SET_FINE          10

// Предохранительный сброс пара
#define NST_RELIEF_BAR            40     // бар, при таком давлении на входе клапан начинает сбрасывать пар в конденсатор
#define NST_RELIEF_COEF           0.03   // моль/с на каждый кПа превышения
#define NST_RELIEF_TRIP_BAR       25     // бар: когда стопорный клапан турбины закрыт, клапан работает как обход турбины и открывается уже с этого давления

// Вибрация, мм/с. Число на пульте, не тряска экрана. Растёт с оборотами, износом секций и разрушенной секцией.
#define NST_VIB_RPM_REF           10000  // об/мин, при которых коэффициент оборотов равен 1 (дальше растёт с квадратом)
#define NST_VIB_RPM               3      // мм/с у целой турбины на NST_VIB_RPM_REF
#define NST_VIB_WEAR              6      // мм/с на каждую целую долю износа секции (на NST_VIB_RPM_REF)
#define NST_VIB_WRECK             10     // мм/с от каждой разрушенной секции (на NST_VIB_RPM_REF)
#define NST_VIB_OVER              2      // мм/с на каждые 1000 об/мин сверх NST_RPM_DAMAGE
#define NST_VIB_LAG               3      // с, как быстро число догоняет расчёт
#define NST_VIB_HIGH              4.5    // мм/с, предупреждение
#define NST_VIB_DANGER            7.1    // мм/с, опасно: секции изнашиваются от тряски сами
#define NST_VIB_MAX               12     // мм/с, конец шкалы на пульте
#define NST_ANN_COND_WARN_BAR     2.5    // бар у конденсатора: плитка табло желтеет (красной она становится на NST_COND_TRIP_BAR)
#define NST_ANN_INLET_WARN_BAR    40     // бар перед турбиной: плитка желтеет (начинает сбрасывать клапан NST_RELIEF_BAR)
#define NST_ANN_INLET_CRIT_BAR    60     // бар перед турбиной: плитка красная
#define NST_ANN_BLADE_WARN        0.9    // доля здоровья секции, ниже которой плитка износа желтеет (красная ниже половины или при потере секции)
#define NST_VIB_DAMAGE            0.004  // доля здоровья в секунду на каждую единицу (вибрация / NST_VIB_DANGER - 1)
#define NST_VIB_ROW               2      // мм/с от каждого потерянного ряда лопастей (дисбаланс ротора) на NST_VIB_RPM_REF
// Критические обороты (ревизия 80, уровень В): резонанс вала. В полосе вибрация растёт острым пиком, поэтому её надо проходить быстро, а стоять в ней нельзя.
// Вибрация догоняет расчёт с задержкой NST_VIB_LAG, так что быстрый проход её почти не поднимает, а стоянка поднимает до опасной.
#define NST_RPM_CRIT_LO           2800   // об/мин, полоса резонанса начинается (ниже рабочего окна генератора, до синхронизации)
#define NST_RPM_CRIT_HI           3800   // об/мин, кончается; пик посередине, к краям линейно спадает
#define NST_VIB_CRIT              9      // мм/с: добавка вибрации в центре полосы у целой турбины (опасно от NST_VIB_DANGER)
#define NST_VIB_CRIT_WEAR         6      // мм/с: ещё добавка в центре полосы на каждую целую долю износа самой слабой секции (изношенный ротор резонирует сильнее)
#define NST_CRIT_MSG_COOLDOWN     20     // с между сообщениями «вал содрогается»
#define NST_SHAKE_RANGE           10     // тайлов: так далеко от турбины экран слегка трясётся
#define NST_SHAKE_PX_MIN          1      // пикселей сдвига экрана при NST_VIB_HIGH
#define NST_SHAKE_PX_MAX          4      // пикселей сдвига экрана при NST_VIB_MAX (потолок, чтобы не бесило)
#define NST_SHAKE_TIME            40     // децисекунд: одна «порция» тряски; между порциями до 2 с тишины
#define NST_SHAKE_STEP            2      // децисекунд на один сдвиг картинки

// Следование за нагрузкой: генератор отдаёт сети столько, сколько она потребляет
#define NST_LOAD_MIN              2000   // Вт, подача при нулевом потреблении (чтобы было с чего начать)
#define NST_LOAD_SAFETY           1.05   // запас над потреблением
#define NST_LOAD_GROW             1.5    // во сколько раз растёт подача, когда сеть выбирает всё, что дают
#define NST_LOAD_PROBE            10000  // Вт, прибавка подачи при таком росте

// ---- из submarine_turbine_service.dm (ревизия 44: порядок файлов не должен иметь значения) ----
#define NST_BLADE_STEEL_SMALL     2      // листов стали на малую лопасть (по ответу автора)
#define NST_BLADE_STEEL_LARGE     5      // листов стали на большую лопасть
#define NST_REBUILD_STEEL_HP      20     // листов стали на перестройку секции высокого давления
#define NST_REBUILD_STEEL_LP      10     // листов стали на перестройку секции низкого давления
#define NST_SERVICE_MAX_KPA       150    // кПа: при большем давлении в секции крышку не открыть
#define NST_SERVICE_STOP_RPM      100    // об/мин: при больших оборотах вала крышку не открыть
#define NST_COVER_LEAK            0.25   // доля газа секции в секунду, которая уходит в помещение, если в секцию со снятой крышкой пустили пар
#define NST_BLADE_WORN            0.95   // ряд лучше этого заменять незачем
#define NST_TIME_COVER            3 SECONDS
#define NST_TIME_BLADE            6 SECONDS
#define NST_TIME_WELD             6 SECONDS
#define NST_TIME_CUT_WRECK        10 SECONDS
#define NST_TIME_REBUILD_PART     4 SECONDS
#define NST_TIME_REBUILD_FINAL    10 SECONDS
#define NST_GEN_REPAIR_CAPS       3      // конденсаторов на ремонт перегруженного генератора
#define NST_GEN_REPAIR_WIRE       10     // кусков провода на ремонт генератора
#define NST_TIME_GEN_REPAIR       6 SECONDS
#define NST_SEP_CLOG_RATE         0.00005 // доля засорения слива в секунду при работающей турбине (около 18% в час)
#define NST_SEP_WET_CLEAN         0.4    // множитель эрозии у секций низкого давления с чистым влагоотделителем
#define NST_SEP_WET_CLOGGED       1.3    // то же с полностью засорённым сливом (хуже, чем совсем без влагоотделителя, где множитель 1)
#define NST_TIME_SEP_CLEAN        5 SECONDS

// ---- из submarine_enrichment.dm (ревизия 44: порядок файлов не должен иметь значения) ----
#define NSR_DREDGE_PERIOD        15      // с: одна конкреция (ревизия 62: было 20)
#define NSR_DREDGE_CAPACITY      30      // конкреций в бункере (ревизия 62: было 15)
#define NSR_DREDGE_POWER         3000    // Вт, пока сборщик работает
#define NSR_CENTRIFUGE_POWER     4000    // Вт, пока центрифуга крутит
#define NSR_CENTRIFUGE_ORE_MAX   30      // конкреций каждого типа в запасе центрифуги
#define NSR_CENTRIFUGE_SPENT_MAX 8       // выгоревших ТВЭЛов на переработке в центрифуге (ревизия 62)

// ---- из submarine_hatch.dm (ревизия 44: порядок файлов не должен иметь значения) ----
#define HATCH_TURN_TIME   (2 SECONDS) // сколько крутить штурвал, прежде чем дверь начнёт двигаться
#define HATCH_OPEN_SOUND  NS_SND_HATCH_OPEN
#define HATCH_CLOSE_SOUND NS_SND_HATCH_CLOSE

// ---- из submarine_hum.dm (ревизия 44: порядок файлов не должен иметь значения) ----
/// Интервал между проигрываниями, в десятых секунды. Чуть короче записи (4,99 с).
#define NS_LIGHT_HUM_LENGTH 48
/// Громкость гула (ревизия 48: с 50 до 35 по просьбе автора, «чуток потише»; ревизия 53: до 15, автор всё ещё слышал громко).
#define NS_LIGHT_HUM_VOLUME 15
/// Дополнительная дальность слышимости (отрицательная: слышно только рядом с лампой).
#define NS_LIGHT_HUM_EXTRARANGE -5
/// В каком радиусе от клиента искать лампы, которые стоит проигрывать (ревизия 53: с 6 до 4, в зале с рядами ламп гудело сразу восемь, и громкость складывалась).
#define NS_LIGHT_HUM_RANGE 4

// ---- массив свинцовых батарей лодки (ревизия 51, переделан в ревизии 75) ----
/// Ёмкость одного свинцового элемента, Вт*ч (заряд накопителя считается в ватт-часах).
#define NS_BATTERY_CELL_CAPACITY 2000
/// Предел зарядного и разрядного тока одного элемента, Вт (токи массива это сумма по его элементам).
#define NS_BATTERY_CELL_IO 15000
/// Сколько элементов помещается в массив.
#define NS_BATTERY_CELLS_MAX 6
/// Сколько элементов стоит в массиве, расставленном на карте.
#define NS_BATTERY_CELLS_START 3
/// КПД зарядки: доля взятой из сети энергии, которая попадает в элементы (остальное тепло).
#define NS_BATTERY_EFF 0.85
/// Зарядный ток, выставленный на карте, Вт.
#define NS_BATTERY_INPUT 12500
/// Разрядный ток, выставленный на карте, Вт (упирается в предел токов массива).
#define NS_BATTERY_OUTPUT 100000
/// Доля заряда в начале раунда: лодка стартует с запасом, который тает, пока реактор не выведут на мощность.
#define NS_BATTERY_START 1

// ---- из submarine_announce.dm (ревизия 44: порядок файлов не должен иметь значения) ----
#define NS_ANN_PRIMARY_PRESSURE "primary_pressure"

// ---- из submarine_ru.dm (ревизия 44: порядок файлов не должен иметь значения) ----
#define NSR_LANG_DEFAULT "ru"
