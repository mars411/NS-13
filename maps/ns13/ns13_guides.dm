// Бумажные гайды карты палубы 3 (ns13). Лежат на столах. Тексты хранятся здесь, а не в .dmm: в файле карты длинные строки опасны
// (компилятор может не загрузить карту).
//
// Язык: в этом форке «Sol Common» называется "Zurich Accord Common" (LANGUAGE_HUMAN_EURO), он же язык бумаги по умолчанию.
// Но он белый (WHITELISTED), и персонаж с другим родным языком видит на такой бумаге кашу. Поэтому гайд ещё и читается
// всеми независимо от языка персонажа (show_content ниже). Писать на нём ничего нельзя.

/obj/item/paper/ns13
	name = "deck 3 notes"
	language = LANGUAGE_HUMAN_EURO

// show_content (читается всеми, на языке игрока) и русские тексты: ns13_guides_ru.dm.

/obj/item/paper/ns13/control_room
	name = "deck 3: start-up"
	info = {"\[large\]\[b\]Reactor: start-up\[/b\]\[/large\]
\[hr\]
0. If the boat is dark, start with emergency power: the generator room is south of the main corridor (all guide papers are in the filing cabinet of the engineering room, the old workshop). The whole start-up chain needs about 28 kW, so one generator at output 2 is enough. The two lead battery arrays in the battery bay (east end of the corridor) start fully charged and carry the grid for a while by themselves; once the turbine generator runs they charge back up.
1. Click the small display on the first slab of the reactor desk in the control room: it opens the reactor panel window (all gauges, pumps, rods).
2. Set the feedwater pump to about 100%. It fills the two steam generators with water. The pump needs power from the APC.
3. Check that the main coolant pump runs (primary flow 100%). It drives the reactor water through the steam generators. If it is stopped, raise its speed.
4. Raise the control rods: use the All rods links, or move each rod by itself. Rods move slowly.
5. Watch the core temperature, the steam pressure and the water level of the steam generators. Keep their water up.
6. SCRAM drops all rods fast. It can be reset once the core has cooled.
7. The core keeps making residual heat after a SCRAM (up to 15% of full power, fading over about twenty minutes). Without the main pump only natural circulation is left: it copes with residual heat, not with power.
8. The pressurizer keeps the reactor water under about 150 bar so it does not boil. Its automation is on at the start: heaters and spray hold the pressure. Watch the primary pressure and the pressurizer water level on the panel.
9. The makeup pump (in the south-east corner of the reactor pit) adds water to the primary circuit (plus) or drains it (minus). It stands still at the start. Too much water leaves no steam bubble and the pressure jumps: keep the pressurizer level below 80%.
10. Each steam generator has a steam valve button in the Steam generators block. Closed, it traps the steam: the pressure climbs and the generator bursts at 110 bar, so do not leave it closed. Opening it with a high pressure inside hammers the pipes.
11. The Mute alarm button next to the status silences the siren. It comes back by itself if things get worse or after the alarm ends.
12. A hot burst and a cold one are not the same. A hot vessel flashes into steam and explodes. A cold, water-filled one only cracks and leaks: cool it, drop the pressure and weld the crack. The fuel damage bar only grows when the core is hot and never goes back.
13. The alarm board under the status shows every alarm as a tile: yellow is a warning, red is critical, a blinking tile is not acknowledged yet. The tile marked FIRST lit first and usually points at the cause. Acknowledge / mute stops the blinking and the siren.
14. A steam generator can spring a tube leak (the Tubes line shows LEAKING): the reactor water pours into the steam side, the primary water level drops and the generator fills. Raise the makeup pump, SCRAM, lower the primary pressure to cut the leak, and plug the tubes with a welder once the reactor is cold and both circuits are depressurised. A dry steam generator on a hot core ruins its tubes.
15. The main coolant pump wears out when it pumps steam (cavitation), hot water or runs dry. At 100% wear it jams. Stop the reactor, let it cool and replace the bearings with a wrench. Without the pump only natural circulation is left.
16. The orange pipes around the reactor are the primary circuit. Hits, explosions and too much pressure crack them: a cracked pipe weeps hot water, a burst pipe is a loss of coolant. The primary water and pressure drain away, the water boils into steam in the room and leaves radioactive puddles. SCRAM, raise the makeup pump, stay out of the puddles (a mop cleans them). When the core is below 60 C and the pressure below 5 bar, weld the pipe.
17. Gas analyzers and Geiger counters are on a rack in the engineering room, south of the main corridor. Hold the counter in hand and switch it on.
18. Three automations are off by default. Rod automation holds the core temperature (140 C by default) by moving all four rods together, so the manual rod buttons go dead while it is on. Makeup automation holds the pressurizer water level (50 %) by itself and makes up a slow leak, but it cannot save you from a burst pipe. Protection (Arm) drops the rods on its own at a high core temperature, a high or low pressure or pressurizer level, a dry steam generator, a seized main pump or lost cooling, and shows the reason in the status and as the AUTO SCRAM tile. It will not let you reset SCRAM while the cause is still there.
19. Overdrive (two circuits only) makes the same rods give 30 % more heat: more steam and up to 330 kW instead of 250, but a smaller margin to the limits, more radiation and more decay heat after a stop. Do not use it on a light load. It switches off by itself on SCRAM.
20. Xenon. After a SCRAM or a big power cut the core poisons itself: xenon builds up for about three minutes and fades over about twenty. While it is high the same rods give less power (the panel shows the rod travel lost, the XENON PIT tile lights). Under power xenon burns out, so raise the rods higher than you need, wait a minute and lower them again. At a steady full power it costs nothing; the rod automation compensates by itself until the rods run out.
21. Fuel. The core starts EMPTY: with no fuel elements the reactor makes no heat at all. Before the first start take four enriched uranium elements from the fuel crate by the south wall of the reactor hall, unbolt the core armour plate with a wrench, click the core with each element in hand (the core must be cold, the rods in, the pressure low) and bolt the plate back. The core holds four TVEL fuel elements. They burn with the power, not with the clock: about 40 minutes at full rods, about an hour or more at 60-80 %, about two hours at half, and the output fades over the last 15 % of an element. The panel shows the burnup of every element and the minutes left; the FUEL LOW tile lights near the end. To refuel: SCRAM, all rods in, wait until the core is below 60 C and the pressure is low, unbolt the core armour plate with a wrench, pry an element out with a crowbar (with several inside, a menu asks which one, a fresh element too) and lower another in. Spent elements are radioactive: wear a radiation suit with its hood. Spare elements lie in two fuel crates, one by the south wall of the reactor hall and one in the storeroom between the control room and the workshop: 16 enriched uranium, 12 natural uranium, 8 thorium and 6 cesium elements in all, plus 8 boron steel, 2 hafnium and 2 cadmium control rods. Cesium is hot and quick, thorium is slow, natural uranium is weak, MOX is a bit weaker than enriched uranium but quicker (see item 22).
22. Fuel supply. Fuel comes from the seabed. The seabed dredge in the workshop on deck 3 rakes nodules into its hopper while it runs (touch it, press Start; one nodule every 15 s, mostly uranium, less thorium, rarely cesium, and a few boron, hafnium and cadmium nodules for control rods). Take the nodules out as a sack and pour the sack into the isotope centrifuge beside it (click the machine with the sack), then pick a product in its window: natural uranium (2 nodules, 30 s), enriched uranium (5 nodules, 90 s), thorium (3, 45 s), cesium (3, 45 s), and control rods: boron steel (2 boron nodules, 40 s), hafnium (3 hafnium nodules, 60 s), cadmium (2 cadmium nodules, 40 s). Spent elements (burned past 80 %) go into the centrifuge by a click too: two of them make one MOX element (60 s, power 90 %, quick response), so burned-out fuel is not only waste. The fuel element comes out in front of the centrifuge. Pouring a sack opens the centrifuge window; both windows open even without power and then say NO POWER (the machines need power from the grid). A test sack of nodules lies beside the machines. The dredge is a placeholder: it is not tied to the depth or the seabed yet. Both windows have a language button.
23. Control rod wear. Every rod wears: a little with every move, with the neutron flux (more at high power and deeper in the core) and a lot with a SCRAM drop. From 40 % wear the drive slows down, from 60 % the ROD WEAR tile lights yellow, and at 100 % the rod seizes: it will not go up (the panel says SEIZED) and only slowly goes down, so the power of the core is capped. The panel shows the wear of every rod. To replace one: SCRAM, all rods in, the core cold and depressurised, unbolt the core armour plate with a wrench, click the core with a new rod in hand (spare rods lie in the fuel crates), pick which rod to replace, and the old one comes into your hands. A worn rod can be put back. Rods come in three materials, and the panel names the material of every rod: boron steel is the standard one, hafnium wears about two and a half times slower but its heavy drive is slower too (80 % speed), cadmium moves half as fast again (150 % speed) but wears out one and a half times quicker. Mixed sets work: different rods in different drives. A new rod is cast in the isotope centrifuge from boron, hafnium or cadmium nodules (see item 22). Fuel elements, rods and the crowbar work through any of the four parts of the reactor (the core or a section). Each part has its own fuel channel, the Fuel tab lists them by the side of the block (north-east, north-west and so on): a fuel element goes into the channel of the part you click, the crowbar pries that part's element out, and the armour plate of that part has to be off. So load the four channels one by one, opening each plate in turn. If the panel says the vessel is still under pressure, it quotes the pressure of the primary circuit (not the steam gauge): switch the pressure automation off, set the heaters to zero and open the relief valve by hand, it takes about two minutes from 150 bar.
24. The reactor panel is split into tabs: Overview (the main gauges), Rods and power (rods, xenon, rod automation, boost, protection), Fuel, Primary circuit (pump, pressurizer, makeup), Secondary circuit (steam generators, feed pump, steam valve: the clean water and steam for the turbine) and Help. The SCRAM button and the annunciator are visible on every tab; an exclamation mark before a tab name means a tile of that tab is lit.
25. The turbine panel has tabs too: Overview (shaft speed, vibration, power, pressures), Control (governor, setpoint, admission valve, generator breaker), Steam and exhaust (pressures along the steam path; the condenser is the exhaust of the turbine, where the spent steam cools back into water, with its cooling and automation; relief valve), Sections (blade rows) and Help. The annunciator, alarm acknowledgement and EMERGENCY STOP are visible on every tab. The low-pressure sections wear faster than the high-pressure one: wet steam, poor vacuum at the exhaust (condenser pressure above 2.5 bar) and overspeed all hit them, and in an overspeed they tear loose first.
26. Alarm beacons (rotating lamps on the walls of the control room and of both halls) follow the annunciator of the reactor or of the turbine: amber for a warning, red for an alarm. The siren sounds only for a red alarm and stops when you acknowledge it at a desk or in a panel window; the lamp stays lit until the trouble is gone. Voice announcements and console windows share one language per player: switch it with the language button in a window or with the NS-13 Language command in the OOC tab, even in the lobby. Clicking a beacon, or the blinking red alarm lamp on a desk, acknowledges the alarm and silences the siren, just like the button. The reactor beacon sounds a klaxon, the turbine beacon three short beeps, so you can tell them apart in the control room. A pressure or temperature alarm of the reactor has its own hissing tone; a refused button or switch on a desk answers with a short buzz.
27. Turbine protection. The stop valve shuts by itself on overspeed and on high condenser pressure, so a turbine on automatic is hard to damage. On the Control tab of the turbine panel the protection can be bypassed (a confirmation is asked, the PROTECTION BYPASSED tile lights and the admins are told); then the turbine can be overspun and wrecked. EMERGENCY STOP always works. A server can forbid the bypass with the NS13_TURBINE_BYPASS_LOCKED line in config.txt, and that rule beats everything below.
28. Hacking the turbine panel. The bypass needs engineering access on your ID card. An emag shorts out the ID reader for good. A screwdriver opens the service panel on the leg of the turbine desk; inside are three wires: the ID reader (cut = no access check, pulse = any card works for 30 s), the protection relay (cut = the protection stops working without the button and the PROTECTION BYPASSED tile lights, pulse = the stop valve trips) and the annunciator lamp (cut = the tile stays dark, so the bypass is silent). Wire colors are random every round. Mend the wires with wirecutters to undo it. A multitool pulses a wire.
29. The control desk. The white desk in the control room has real buttons and switches. From the left: a small display that shows rpm and kW in turn (click it to open the turbine panel window; examine it from close up for a short status) with four lamps under it: stop valve shut, breaker closed, unacknowledged alarm (blinking), protection off. Next slab: yellow acknowledges the alarms, green resets the stop valve, and the red EMERGENCY STOP sits under a cover (click once to lift the cover, click again to press, Alt-click to close it); the toggle above them is the condenser automation (up means on). Next slab: two rows of four buttons, -10, -1, +1 and +10 percent. The lower row moves the admission valve (it does not work while the governor holds the valve or the stop valve is shut), the upper row moves the condenser cooling (it works only with the condenser automation off). Last slab: the toggles for the generator breaker and the governor (up means on), and under the governor two buttons that lower and raise its speed setpoint by 500 rpm. The buttons and switches do the same as the console window. The service panel on the desk leg opens with a screwdriver: three wires (ID reader of the bypass key, emergency stop circuit, indication). The key switch on the other leg turns the turbine protection off and needs engineering access. Hold the cursor over any button, switch, lamp or display of the desks for a moment and a caption appears with its name, what it does and its present state. Office chairs stand at the operator rows.
30. The reactor desk. The straight desk to the north of the turbine desk (the aisle between them is for the operator) has the reactor controls. First slab: a small display that alternates the core temperature (C) and the rod position (%) and says SCRAM in red after a trip (click it to open the reactor panel window; examine it from close up for a short status), with four lamps under it: SCRAM engaged, unacknowledged alarm (blinking), reactor protection armed, rod automation on. Second slab: yellow acknowledges the alarms and mutes the siren (press again to bring the siren back), green resets the SCRAM when the core has cooled and the protection condition is gone, and the red SCRAM button sits under a cover (click once to lift the cover, click again to press, Alt-click to close it). Third slab: four rod buttons, -10, -1, +1 and +10 percent for all the rods (they do not work while the SCRAM is engaged or the rod automation is on). Fourth slab: two toggle switches, the reactor protection and the rod automation (up means on). The buttons and switches do the same as the panel window. Setpoints of the automations and the rods one by one are only in the panel window (click the display). A screwdriver opens the service panel at the east end of this desk; inside are three wires: the SCRAM button circuit (cut = the red button is dead, pulse = the reactor trips), the protection relay (cut = the protection is silently disarmed while its lamp still shines, pulse = the reactor trips) and the indication (cut = the lamps and the display go dark, pulse = a lamp test for five seconds). Wire colors are random every round; mend a wire with wirecutters, pulse it with a multitool.
31. The auxiliary reactor desk. The desk along the north wall of the control room (the operator stands in the row south of it) has the plant controls. From the left, six slabs, each with a row of four buttons (amber lowers, green raises, -10, -1, +1, +10 percent) and switches above them (up means on or open). Slab 1: the main coolant pump speed; the switch is the overdrive. Slab 2: the feedwater pump speed; the switch is the feedwater automation. Slab 3: the pressurizer heaters; the switches are the pressure automation and the relief valve lifted by hand. Slab 4: the pressurizer spray; the switch is the block valve in front of the relief valve (up open, down closed). Slab 5: the makeup pump (below zero it drains the circuit); the switch is the makeup automation, the red button stops the pump. Slab 6: two switches, the steam valves of steam generators 1 and 2. A pump or the heaters ignore the buttons while their automation is on, and a jammed main pump cannot be set at all. The service panel at the east end of this desk (a screwdriver opens it) has three wires, one for each group of controls: the pumps (slabs 1, 2 and 5), the pressurizer (slabs 3 and 4) and the automations with the steam valves (the overdrive and automation switches and slab 6). A cut wire kills its group, a pulse jams it for ten seconds. Mend with wirecutters. The guides of the control room lie on the tables along the west wall (start-up and blackout) and next to the east hatch (hatches)."}

/obj/item/paper/ns13/hatches
	name = "deck 3: hatches"
	info = {"\[large\]\[b\]Pressure hatches\[/b\]\[/large\]
\[hr\]
The reactor hall is to the west, behind two pressure hatches.
Click a hatch to turn its wheel. It takes a few seconds and needs no power.
A hatch will not close while someone stands in it."}

/obj/item/paper/ns13/blackout
	name = "deck 3: blackout"
	info = {"\[large\]\[b\]Blackout test\[/b\]\[/large\]
\[hr\]
Switch off the main breaker of the reactor hall APC (east wall of the hall, a few steps north of the gallery hatch), or stop all emergency generators and wait for the APC cell to run down.
The feedwater pump loses power and stops, and the core starts to dry out. SCRAM the reactor before it overheats.
The rods drop, but the residual heat stays: with the pump dead it boils away about half the water in the next minutes. Restore power in time."}

/obj/item/paper/ns13/hall
	name = "deck 3: the hall"
	info = {"\[large\]\[b\]Reactor hall\[/b\]\[/large\]
\[hr\]
The reactor stands in the pit in the middle of the hall, one level below the walkway: take a flight of stairs down, or climb over the railing. The core and three sections form a 2x2 block, the makeup pump stands in the south-east corner of the pit.
The primary water goes round in a loop, and you can follow it on the floor. The red hot leg leaves the reactor to the west and enters the two steam generators in the second circuit room (north-west corner of the hall); the pressurizer (the yellow tank) stands on it just north of the core. The blue cold leg leaves the generators, comes back to the main coolant pump and on into the reactor. The primary water never mixes with the second circuit unless the generator tubes leak.
Each steam generator has its steam port and blowdown valve. The reactor water gives them its heat and boils clean water in them. The steam leaves the ports to the west, joins the pipe along the west wall, passes a hand valve and a gauge and goes south through the bulkhead into the turbine hall.
Water comes back from the condenser along the cyan pipe inside the partition south of the catwalk, turns north through the lock into the second circuit room, to the feedwater pump and on to the feedwater inlet, which fills both steam generators. The deaerator stands next to them.
The water tank (glass) fills the south-west room from wall to wall; its intake and console are on the east side. A broken pane at the back is replaced through any whole pane. The hand valve of its line, just outside the tank room door, is closed at the start.
The filters, one fuel crate and the repair crate stand along the south wall of the hall. The second fuel crate, the cleanup and rebuild crates and the waste containers are in the storeroom between the control room and the workshop: its door opens from the corridor.
To test leaks, unwrench a water pipe with the wrench: the water runs out onto the floor as a puddle, and air does not get into the pipe.
A rack in the engineering room holds gas analyzers and Geiger counters: scan the steam pipes and watch the radiation near the core."}

/obj/item/paper/ns13/warning
	name = "deck 3: warning"
	info = {"\[large\]\[b\]Warning\[/b\]\[/large\]
\[hr\]
Close the steam valve with the rods up and a steam generator bursts within a few minutes. Stay away.
Do not unbolt an armour plate with the reactor running: the radiation grows fourfold.
Overfill the primary circuit with the makeup pump and the vessel bursts. If the pressure falls and the pressurizer level drains, a relief valve may be stuck open: close its block valve at once."}

/obj/item/paper/ns13/turbine
	name = "deck 3: turbine"
	info = {"\[large\]\[b\]Turbine hall: start-up\[/b\]\[/large\]
\[hr\]
1. Bring the reactor up first: rods at about 40-60%, the feedwater pump running. The steam comes through the gap in the east wall.
2. Click a turbine panel (one stands next to the reactor panel in the control room, one here in the turbine hall). Keep the speed governor ON at 7500 rpm: it opens the admission valve slowly by itself.
3. Watch the shaft speed. At 5000-10000 rpm the governor connects the generator by itself after 5 s (with the governor off, click Close breaker yourself): the generator now feeds the boat grid, the battery arrays and the test load bank.
4. The generator follows the whole grid load: the boat, the batteries charging (up to 25 kW) and the test load bank, which you can step from 0 to 200 kW by touching it. The rods decide how much power the plant can make, about 2.4 kW per 1% of rods.
5. The red relief valve dumps steam straight to the condenser above 40 bar. Touch it to lock it shut.
6. The stop valve slams shut by itself at 11000 rpm. It can be reset only below 6000 rpm.
7. The autolathe in the south-west corner makes turbine blades from steel (steel and spare blades are on the racks in the engineering room). The blade service procedure is described on the turbine panel."}

/obj/item/paper/ns13/turbine_warning
	name = "deck 3: turbine warning"
	info = {"\[large\]\[b\]Turbine warning\[/b\]\[/large\]
\[hr\]
Above 12000 rpm the sections take damage, and at 16000 the weakest one tears apart.
Dropping the load with the governor OFF can do exactly that. Lock the relief valve and then lose the turbine, and the reactor vessel is on its own: SCRAM it."}

/obj/item/paper/ns13/emergency_power
	name = "deck 3: emergency power"
	info = {"\[large\]\[b\]Emergency power\[/b\]\[/large\]
\[hr\]
1. Three PACMAN generators stand along the south wall. The first is loaded with 50 phoron sheets, two more stacks are in the crate by the wall.
2. Click a generator, set its output to 2 (40 kW) and switch it on. Above output 4 it overheats and above 5 it can explode.
3. The generators feed the main cable run along the corridor and through it the APC of every room. The cables run under the floor plates, under the doors too.
4. The reactor start-up chain needs about 28 kW: the main pump 8, the feedwater pump 5, the pressurizer heaters 12, the makeup pump 3. One generator at output 2 covers it, the lights and the rest of the boat need more.
5. A sheet lasts about 96 s at output 1, half of that at output 2: the loaded stack runs about 40 minutes. Load more sheets in time.
6. The turbine generator is on the same grid as the generators, the APCs and the battery arrays. Once it runs, it covers the boat and charges the batteries, so the emergency generators can be switched off.
7. In the dark take a flashlight: two are in the crate here, two in the control room and two on a rack in the engineering room. Every compartment has its own light switch near the entrance.
8. Emergency closets with breathing masks, oxygen and soft suits stand at both ends of the corridor. Radiation first-aid kits lie in the radiation protection room.
9. Intercoms hang in the control room, the corridor, the reactor hall and the turbine hall. To be heard at the other posts, click one and switch its microphone on."}

/obj/item/paper/ns13/battery
	name = "deck 3: battery bay"
	info = {"\[large\]\[b\]Battery bay\[/b\]\[/large\]
\[hr\]
1. The battery bay is two compartments, one on each side of the corridor. A lead battery array stands in each, two in all. Each array holds three cell banks of 2 kWh: together 12 kWh, full at the start, which is about 25 minutes of the start-up load.
2. The arrays sit on the main grid. They charge from whatever the generators make beyond the load (set to 12.5 kW each) and give current back, up to 45 kW each, when the generators cannot keep up. With the reactor down and the emergency generators off, they run dry.
3. Click an array to open its window: it shows the charge, how many minutes it will last at the current output, and lets you set the charge and discharge rates or switch either off. Examine it for a quick charge reading.
4. An array takes up to six cell banks: the crate here holds spare cells and a board to extend an array or to build another one.
5. An array that runs dry does not stop the plant by itself, but the APC of every room then lives on the generators alone."}

/obj/item/paper/ns13/algae
	name = "deck 3: algae bay"
	info = {"\[large\]\[b\]Algae bay (placeholder)\[/b\]\[/large\]
\[hr\]
The algae oxygen generators and the botanist's workplace come here. The trays stand in for them."}

/obj/item/paper/ns13/ballast
	name = "deck 3: tech spaces and ballast"
	info = {"\[large\]\[b\]Tech spaces and ballast tanks\[/b\]\[/large\]
\[hr\]
1. The tech spaces run between the compartments and the outer hull, all around deck 3. They give the boat its smooth shape. The power cables run through them.
2. Five hatches lead in: the algae bay (north wall), the workshop (south wall), the shaft room (astern) and two from the bow compartment.
3. Two bulkheads with pressure hatches cut the tech spaces into three parts. Keep the hatches shut.
4. There are two ballast tanks, amidships, one at each side. The stern is taken by the propeller shaft and its gearbox.
5. The ballast pumps and valves are not fitted yet.
6. Service rooms inside the tech spaces: the electrical room, the metalwork shop, the pump room, the janitor's closet, the smoking den, the air room and the spare parts store. The air ducts are not laid yet.
7. Flooding. Every compartment has a drain pump on the deck: click it to switch it on, or switch them all from the water console in the control room. A pump takes water off the floor of its own compartment into a bilge. There are two bilges: the aft one (reactor, turbine and shaft, also the deck drains) and the forward one (everything towards the bow).
8. A full bilge stops its pumps. Pump it overboard from the water console; the aft bilge only goes overboard with all deck drains closed. Pumps and overboard pumping need power.
9. Drain automation is switched on at the water console, it is off at round start. It arms all the pumps and pumps a half-full bilge overboard on its own, closing the deck drains for that time and then opening them again. A pump you click by hand is left alone."}

/obj/item/paper/ns13/bow
	name = "deck 3: bow compartment"
	info = {"\[large\]\[b\]Bow compartment\[/b\]\[/large\]
\[hr\]
1. This is the last compartment forward, at the end of the corridor, which runs between the two battery compartments. The panorama covers the whole nose. In the middle there is an opening to the deck below, with catwalks around it.
2. The marked square in the floor is reserved for the main ladder between the decks. It is not built yet.
3. Two hatches lead into the tech spaces, one on each side."}

/obj/item/paper/ns13/shaft
	name = "deck 3: shaft room"
	info = {"\[large\]\[b\]Propeller shaft room (placeholder)\[/b\]\[/large\]
\[hr\]
The turbine shaft will carry the propeller here. Its load will depend on the speed of the boat."}
