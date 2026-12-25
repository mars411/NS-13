// Области палубы 3. Каждому помещению свой щиток (APC) на общей сети, см. раздел «Ревизия 21» в README подсистемы.
/area/ns13
	name = "\improper NS-13"
	icon_state = "engineering"
	// Ревизия 70: когда взрыв разрушает пол, под ним открывается море, а не космос (базовый турф по умолчанию).
	base_turf = /turf/space/ns13_sea

/area/ns13/deck3
	name = "\improper Deck 3"

/area/ns13/deck3/control_room
	name = "\improper Main Control Room"
	icon_state = "engine_monitoring"

/area/ns13/deck3/corridor
	name = "\improper Deck 3 Main Corridor"
	icon_state = "hallway"

/area/ns13/deck3/reactor_hall
	name = "\improper Reactor Hall"
	icon_state = "engine"

/area/ns13/deck3/turbine_hall
	name = "\improper Turbine Hall"
	icon_state = "engine"

/area/ns13/deck3/shaft_room
	name = "\improper Propeller Shaft Room"
	icon_state = "engine"

/area/ns13/deck3/battery_bay
	name = "\improper Battery Bay"
	icon_state = "engineering"

/area/ns13/deck3/emergency_power
	name = "\improper Emergency Power"
	icon_state = "engineering"

/area/ns13/deck3/workshop
	name = "\improper Engineering Workshop"
	icon_state = "engineering"

/area/ns13/deck3/algae_bay
	name = "\improper Algae Bay"
	icon_state = "green"

/area/ns13/deck3/radiation_lockers
	name = "\improper Radiation Lockers"
	icon_state = "storage"

/area/ns13/deck3/storage
	name = "\improper Engineering Storage"
	icon_state = "storage"

// Ревизия 93: технические помещения между отсеками и обшивкой, в них балластные цистерны (у цистерн щитка нет: там нечего питать).
/area/ns13/deck3/tech
	name = "\improper Deck 3 Tech Spaces"
	icon_state = "maintcentral"

/area/ns13/deck3/bow
	name = "\improper Bow Compartment"
	icon_state = "bridge"

/area/ns13/deck3/ballast
	name = "\improper Ballast Tank"
	icon_state = "engineering"
