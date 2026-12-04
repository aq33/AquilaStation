// AQUILA - przylot antagonistów z mapy (pomysł: Baystation12/Baystation12#25837). Drużyna startuje we wnętrzu własnego
// statku, który pojawia się na overmapie w układzie okrętu graczy, kilkadziesiąt pól od niego (widać go na DRADIS-ie).
// Statek to prom z wnętrzem na mechanice Sabre (shuttle_craft.dm, sabre_shuttle.dm): w locie wnętrze czeka na parkingu
// w rezerwacji, a antagoniści sami siadają za sterem i wlatują w kadłub celu w trybie dokowania; komputer dokowania
// pokazuje wtedy kamerę lądowania i to oni wybierają miejsce przy kadłubie, z którego wyjdą śluzą na pokład.
//
// API (dziś używają go saperzy Syndykatu, aquila/code/modules/antagonists/sapper/sapper.dm):
//   antag_arrival_launch(template_type, crew, target, craft_name)
// Wczytuje szablon (usypia), umieszcza załogę i wypuszcza statek na overmapę. Zwraca jednostkę overmapy albo null, gdy
// przylot się nie udał (wtedy wywołujący zostawia antagonistów tam, gdzie wchodzili do gry do tej pory).

/// Odległość (w polach overmapy) od okrętu celu, w jakiej pojawia się statek
#define ANTAG_ARRIVAL_DISTANCE 30
/// Brzeg poziomu overmapy, na którym statek się nie pojawia (jak przy wejściu do układu w ftl_jump.dm)
#define ANTAG_ARRIVAL_EDGE 40

/// Szablon statku przylotu: wnętrze shuttle'a z mobilnym portem /obj/docking_port/mobile/sabre/arrival (dir = NORTH)
/datum/map_template/shuttle/antag_arrival
	name = "statek przylotu"
	port_id = "antag_arrival"
	can_be_bought = FALSE
	movement_force = list("KNOCKDOWN" = 0, "THROW" = 0)
	/// Plik szablonu jako zasób wkompilowany w .rsc (deploy.sh nie kopiuje aquila/_maps, jak przy Sabre)
	var/arrival_map
	/// Nazwa statku na overmapie i w jego wnętrzu
	var/craft_name = "nieznana jednostka"
	/// Frakcja na overmapie (kolor na DRADIS-ie, kto do kogo strzela)
	var/craft_faction = "syndicate"
	/// Statek ma śluzę na zewnątrz i ląduje przy kadłubie (FALSE: załoga przenosi się inaczej, np. prom Zębatki)
	var/arrival_has_exit = TRUE

/datum/map_template/shuttle/antag_arrival/New(path = null, rename = null, cache = FALSE, admin_load = null)
	return ..(path || arrival_map, rename, cache, admin_load)

/// Skipjack z Baya: statek saperów Syndykatu
/datum/map_template/shuttle/antag_arrival/skipjack
	name = "Skipjack"
	suffix = "skipjack"
	arrival_map = 'aquila/_maps/shuttles/arrival/arrival_skipjack.dmm'
	craft_name = "Skipjack"

/// Wnętrze statku przylotu: obszar Sabre, więc konsole, wirtualny Z w locie i paliwo z podgrzewaczy działają jak w Sabre
/area/shuttle/sabre/arrival
	name = "statek"
	lighting_colour_tube = "#fff0dd"
	lighting_colour_bulb = "#ffe1c1"

/obj/docking_port/mobile/sabre/arrival
	name = "statek przylotu"
	id = "antag_arrival"
	area_type = /area/shuttle/sabre/arrival
	craft_type = /obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival

/// Tu stają antagoniści po przylocie (kolejno, w kółko)
/obj/effect/landmark/antag_arrival_crew
	name = "załoga statku przylotu"

/// Tu trafia ładunek drużyny (np. bomba najemników)
/obj/effect/landmark/antag_arrival_cargo
	name = "ładownia statku przylotu"

/// Stanowisko pilota statku przylotu: jak ster Sabre (w doku pyta o start)
/obj/machinery/computer/ship/helm/console/dropship/sabre/arrival
	name = "stanowisko pilota"

/// Podgrzewacz paliwa w maszynowni statku przylotu: pełny plazmy, starczy na dolot i powrót
/obj/machinery/atmospherics/components/unary/shuttle/heater/sabre/arrival
	name = "podgrzewacz paliwa"
	desc = "Trzyma plazmę, na której lata statek. Można go dopełnić kanistrem plazmy."
	density = TRUE
	layer = OBJ_LAYER

/obj/machinery/atmospherics/components/unary/shuttle/heater/sabre/arrival/Initialize(mapload)
	. = ..()
	var/datum/gas_mixture/air_contents = length(airs) ? airs[1] : null
	air_contents?.set_moles(GAS_PLASMA, 1000) // bez airs, gdy statek usunięto przed inicjalizacją (np. sprzątanie komory)

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival
	name = "nieznana jednostka"
	desc = "Mały statek bez sygnału transpondera."
	icon = 'nsv13/icons/overmap/syndicate/syn_sabre.dmi'
	req_one_access = list()
	faction = "syndicate"

/// Wyjście przez zewnętrzne śluzy wnętrza (Sabre ma właz, tu go nie ma): jak w zwykłym promie z wnętrzem
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/shuttle_exit_turfs()
	. = list()
	if(!shuttle_port)
		return
	for(var/turf/T as anything in shuttle_port.return_turfs())
		if(!shuttle_port.shuttle_areas[T.loc] || !(locate(/obj/machinery/door/airlock) in T))
			continue
		for(var/dir in GLOB.cardinals)
			var/turf/outside = get_step(T, dir)
			if(outside && !shuttle_port.shuttle_areas[outside.loc])
				. |= outside

/// W doku jednostka czeka przy mobilnym porcie (Sabre czeka przy włazie, którego tu nie ma)
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/shuttle_anchor_turf()
	return get_turf(shuttle_port)

/// Porty Sabre są za małe i należą do załogi okrętu
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/shuttle_preferred_ports(obj/structure/overmap/OM)
	return list()

/// Załoga sama wybiera miejsce przy kadłubie każdego celu (Sabre robi to tylko przy asteroidach i wrakach)
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/shuttle_begin_landing(obj/structure/overmap/OM)
	if(shuttle_manual_landing(OM))
		return
	return ..()

/// Poczekalnia antagonistów przed przylotem, poza okrętem: ta sama strefa CentCom, w której czekają kapsuły zaopatrzeniowe
/proc/antag_arrival_staging_turf()
	var/area/holding = GLOB.areas_by_type[/area/centcom/supplypod/supplypod_temp_holding]
	if(holding)
		for(var/turf/open/T in holding)
			return T
	return null

/// Pole overmapy, na którym pojawia się statek: ANTAG_ARRIVAL_DISTANCE od celu w losowym kierunku, poza brzegiem poziomu
/// Losowy kierunek; przy celu blisko brzegu obraca go co 15 stopni, aż przycięcie do brzegu nie skróci odległości.
/// W ostateczności bierze kierunek, który zostawia statek najdalej od celu.
/proc/antag_arrival_spot(obj/structure/overmap/target)
	var/turf/best
	var/best_dist = -1
	var/start_angle = rand(0, 359)
	for(var/step in 0 to 23)
		var/angle = (start_angle + step * 15) % 360
		var/x = clamp(round(target.x + ANTAG_ARRIVAL_DISTANCE * sin(angle)), ANTAG_ARRIVAL_EDGE, world.maxx - ANTAG_ARRIVAL_EDGE)
		var/y = clamp(round(target.y + ANTAG_ARRIVAL_DISTANCE * cos(angle)), ANTAG_ARRIVAL_EDGE, world.maxy - ANTAG_ARRIVAL_EDGE)
		var/turf/spot = locate(x, y, target.z)
		var/dist = get_dist(spot, target)
		if(dist >= ANTAG_ARRIVAL_DISTANCE - 1)
			return spot
		if(dist > best_dist)
			best = spot
			best_dist = dist
	return best

/**
 * Przylot z mapy: statek z szablonu pojawia się na overmapie w układzie celu, a załoga stoi w jego wnętrzu.
 * Usypia (wczytanie szablonu), więc z kodu, który nie może czekać, wołaj przez INVOKE_ASYNC.
 *
 * * template_type - podtyp /datum/map_template/shuttle/antag_arrival (albo jego instancja)
 * * crew - lista mobów albo umysłów (/datum/mind), które mają stać we wnętrzu; może być pusta
 * * target - okręt, przy którym statek się pojawia (domyślnie okręt graczy)
 * * craft_name - nazwa statku na overmapie; domyślnie craft_name szablonu
 *
 * Zwraca jednostkę overmapy (/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival) albo null, gdy się nie
 * udało: brak celu w układzie, brak miejsca w rezerwacji, błąd wczytania. Załoga zostaje wtedy tam, gdzie była.
 */
/proc/antag_arrival_launch(template_type, list/crew, obj/structure/overmap/target, craft_name)
	RETURN_TYPE(/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival)
	target = target || SSstar_system.find_main_overmap()
	if(QDELETED(target) || !target.current_system || !target.z)
		log_game("Antag arrival: no target ship in a star system, the crew stays where it spawned")
		return
	var/datum/map_template/shuttle/antag_arrival/template = template_type
	if(ispath(template))
		template = SSmapping.shuttle_templates["[initial(template.port_id)]_[initial(template.suffix)]"] || new template
	if(!istype(template) || isnull(template.port_x_offset))
		stack_trace("Antag arrival: [template_type] is not an arrival template with a mobile docking port")
		return
	var/margin = shuttle_parking_margin(template.width, template.height)
	if(margin < 0)
		stack_trace("Antag arrival: [template.name] is bigger than a reservation level")
		return
	var/datum/turf_reservation/reservation = SSmapping.RequestBlockReservation(template.width + 2 * margin, template.height + 2 * margin)
	if(!reservation)
		message_admins("Przylot: brak miejsca w rezerwacji na [template.name], antagoniści zostają na starcie.")
		return
	// Parking na środku rezerwacji: wymiary jak mobilny port szablonu skierowany na północ (template.load liczy je tak samo)
	var/list/bl = reservation.bottom_left_coords
	var/obj/docking_port/stationary/shuttle_craft_spot/parking = new(locate(bl[1] + margin + template.port_x_offset - 1, bl[2] + margin + template.port_y_offset - 1, bl[3]))
	parking.name = "parking [template.name]"
	parking.dir = NORTH
	parking.width = template.width
	parking.height = template.height
	parking.dwidth = template.port_x_offset - 1
	parking.dheight = template.port_y_offset - 1
	var/obj/docking_port/mobile/sabre/arrival/port = SSshuttle.action_load(template, parking)
	var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/craft = istype(port) ? port.craft : null
	if(!istype(craft) || port.docked != parking || QDELETED(target))
		message_admins("Przylot: nie udało się wczytać [template.name], antagoniści zostają na starcie.")
		log_game("Antag arrival: [template.name] failed to load")
		if(istype(port))
			if(craft)
				qdel(craft)
			port.jumpToNullSpace()
		if(!QDELETED(parking) && !parking.docked)
			qdel(parking, TRUE)
		qdel(reservation)
		return
	reservation.overmap_fallback = craft
	craft.shuttle_parking = parking
	craft.shuttle_parking_reservation = reservation
	craft.shuttle_home_port = null // parking nie jest portem domowym: po odlocie z celu prom nie ma dokąd „wracać”
	craft.name = craft_name || template.craft_name
	craft.faction = template.craft_faction
	for(var/area/shuttle/sabre/A in port.shuttle_areas)
		A.name = craft.name
	craft.antag_arrival_board(crew)
	craft.antag_arrival_release(target)
	message_admins("Przylot: [craft] ([template.name]) pojawia się przy [target] z załogą: [english_list(craft.antag_arrival_crew_names(crew), "nikt")]. [ADMIN_JMP(craft)]")
	log_game("Antag arrival: [template.name] launched near [target] at [AREACOORD(craft)]")
	return craft

/// Ustawia załogę na znacznikach wnętrza (bez znaczników: na wolnej podłodze)
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/proc/antag_arrival_board(list/crew)
	var/list/spots = list()
	var/list/floors = list()
	for(var/turf/T as anything in shuttle_hull_turfs(shuttle_port))
		if(locate(/obj/effect/landmark/antag_arrival_crew) in T)
			spots += T
		else if(isopenturf(T) && !is_blocked_turf(T, TRUE))
			floors += T
	if(!length(spots))
		spots = floors
	if(!length(spots))
		return
	var/index = 0
	for(var/member in crew)
		var/mob/living/M = antag_arrival_member_mob(member)
		if(!istype(M) || QDELETED(M))
			continue
		M.forceMove(spots[(index++ % length(spots)) + 1])

/// Mob członka załogi podanego jako mob albo umysł
/proc/antag_arrival_member_mob(member)
	if(istype(member, /datum/mind))
		var/datum/mind/mind = member
		return mind.current
	return member

/// Nazwy załogi do logów
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/proc/antag_arrival_crew_names(list/crew)
	. = list()
	for(var/member in crew)
		var/mob/M = antag_arrival_member_mob(member)
		if(istype(M))
			. += key_name(M)

/// Wypuszcza statek stojący na parkingu na overmapę przy celu (jak shuttle_launch, tylko bez gospodarza)
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/proc/antag_arrival_release(obj/structure/overmap/target)
	shuttle_cache_offsets()
	shuttle_unhide()
	last_overmap = target
	set_ftl_tether(target) // „Powrót” napędu FTL prowadzi do celu, gdy ten skoczy dalej
	check_overmap_elegibility(ignore_position = TRUE, ignore_cooldown = TRUE)
	var/turf/spot = antag_arrival_spot(target)
	if(spot)
		forceMove(spot)
	var/obj/item/fighter_component/docking_computer/DC = loadout.get_slot(HARDPOINT_SLOT_DOCKING)
	if(DC)
		DC.docking_mode = TRUE
	shuttle_refresh_occupants()
	for(var/area/A as anything in linked_areas)
		for(var/mob/living/M in A)
			to_chat(M, antag_arrival_message(target))

/// Co słyszy załoga statku po wyjściu z nadprzestrzeni
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/proc/antag_arrival_message(obj/structure/overmap/target)
	return span_notice("[src] wychodzi z nadprzestrzeni w układzie [target.current_system], niedaleko [target]. Usiądź przy stanowisku pilota i wleć w kadłub celu: komputer dokowania jest w trybie dokowania, a kamerą lądowania wybierzesz miejsce przy kadłubie, z którego śluza wyprowadzi was na pokład.")

#undef ANTAG_ARRIVAL_DISTANCE
#undef ANTAG_ARRIVAL_EDGE
