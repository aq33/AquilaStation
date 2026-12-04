// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }


/// AQUILA - przylot z mapy: każdy szablon statku się wczytuje, statek pojawia się na overmapie przy okręcie graczy,
/// a podana załoga stoi w jego wnętrzu, które ma ster, paliwo i wyjście przez śluzę
/datum/unit_test/antag_arrival

/datum/unit_test/antag_arrival/Run()
	var/obj/structure/overmap/host = SSstar_system.find_main_overmap()
	TEST_ASSERT(host?.current_system, "No main ship in a star system to arrive at")
	for(var/template_type in subtypesof(/datum/map_template/shuttle/antag_arrival))
		var/mob/living/carbon/human/crewman = allocate(/mob/living/carbon/human)
		var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/craft = antag_arrival_launch(template_type, list(crewman.mind || crewman), host)
		TEST_ASSERT(istype(craft), "[template_type] didn't arrive")
		var/failure = check_craft(craft, host, crewman, template_type)
		crewman.forceMove(run_loc_floor_bottom_left)
		qdel(craft)
		if(failure)
			return Fail(failure)

/// Śluza, która zaczyna się otwierać w czasie przygotowania parkingu (między kontrolami startu)
/datum/unit_test/antag_arrival/var/obj/machinery/door/airlock/opening_door
/datum/unit_test/antag_arrival/var/parking_signal_seen = FALSE

/datum/unit_test/antag_arrival/proc/start_opening_door()
	SIGNAL_HANDLER
	parking_signal_seen = TRUE
	opening_door?.operating = TRUE

/// Opis porażki albo null
/datum/unit_test/antag_arrival/proc/check_craft(obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/craft, obj/structure/overmap/host, mob/living/carbon/human/crewman, template_type)
	var/datum/map_template/shuttle/antag_arrival/template = template_type
	if(craft.name != initial(template.craft_name))
		return "[template_type]: the craft is called [craft.name]"
	if(craft.shuttle_docked_at || craft.invisibility)
		return "[template_type]: the craft is still hidden in its parking spot"
	if(craft.z != host.z || craft.current_system != host.current_system)
		return "[template_type]: the craft isn't in the host ship's system"
	if(get_dist(craft, host) < 10)
		return "[template_type]: the craft appeared right on top of the host ship ([get_dist(craft, host)] tiles)"
	if(!(craft in host.current_system.system_contents))
		return "[template_type]: the craft isn't listed in the system (DRADIS wouldn't see it)"
	var/area/crew_area = get_area(crewman)
	if(!istype(crew_area, /area/shuttle/sabre/arrival) || !craft.shuttle_port.shuttle_areas[crew_area])
		return "[template_type]: the crew isn't inside the craft ([crew_area])"
	if(crewman.get_overmap() != craft)
		return "[template_type]: the crew belongs to [crewman.get_overmap()] instead of the craft"
	// Statek bez śluzy (prom Zębatki) nie ląduje: reszta sprawdza wyjście i rygle
	if(!initial(template.arrival_has_exit))
		return null
	if(!length(craft.shuttle_exit_turfs()))
		return "[template_type]: the craft has no airlock to leave through"
	// W locie za śluzą jest próżnia parkingu: śluzy w obrysie kadłuba mają rygle aż do zadokowania
	if(!length(craft.shuttle_sealed_airlocks))
		return "[template_type]: no outer airlock got bolted in flight"
	var/list/sealed = list()
	for(var/datum/weakref/door_ref as anything in craft.shuttle_sealed_airlocks)
		var/obj/machinery/door/airlock/door = door_ref.resolve()
		if(door && !door.locked)
			return "[template_type]: an outer airlock at [AREACOORD(door)] isn't bolted in flight"
		if(door)
			sealed += door
	// Śluza otwarta z kimś w przejściu: rygiel czeka, aż drzwi się zamkną (rygiel na otwartych nic by nie dał)
	if(!length(sealed))
		return "[template_type]: the bolted outer airlocks are gone"
	var/obj/machinery/door/airlock/blocked_door = sealed[1]
	var/datum/weakref/blocked_ref = craft.shuttle_sealed_airlocks[1]
	blocked_door.unbolt()
	blocked_door.density = FALSE
	var/mob/living/carbon/human/doorway = new(get_turf(blocked_door))
	craft.shuttle_seal_airlock(blocked_door, blocked_ref)
	var/bolted_open = blocked_door.locked
	// Start z otwartą śluzą jest odrzucany (inaczej przez otwarte drzwi wychodzi się w próżnię parkingu)
	var/obj/docking_port/stationary/real_dock = craft.shuttle_docked_at
	craft.shuttle_docked_at = craft.shuttle_parking
	// Odmowa ma wynikać ze śluzy: kontrola ją widzi i zatrzymuje start, zanim prom w ogóle ruszy wnętrze
	var/sees_open_door = craft.shuttle_open_outer_airlock() == blocked_door
	var/obj/docking_port/stationary/parking_before = craft.shuttle_port.docked
	var/launched_open = craft.shuttle_launch()
	var/interior_moved = craft.shuttle_port.docked != parking_before
	craft.shuttle_docked_at = real_dock
	qdel(doorway)
	blocked_door.density = TRUE
	blocked_door.bolt()
	if(bolted_open)
		return "[template_type]: an open outer airlock got bolted with someone in the doorway"
	if(!sees_open_door)
		return "[template_type]: the launch check doesn't see an open outer airlock"
	if(launched_open || interior_moved)
		return "[template_type]: the craft launched with an outer airlock open"
	if(craft.shuttle_open_outer_airlock())
		return "[template_type]: an outer airlock still counts as open after closing"
	// Śluza w trakcie otwierania jest jeszcze gęsta, ale open() ją zaraz otworzy: start czeka, rygiel też
	blocked_door.unbolt()
	blocked_door.operating = TRUE
	var/opening_counts = craft.shuttle_open_outer_airlock() == blocked_door
	craft.shuttle_seal_airlock(blocked_door, blocked_ref)
	var/bolted_opening = blocked_door.locked
	blocked_door.operating = FALSE
	blocked_door.bolt()
	if(!opening_counts)
		return "[template_type]: an opening outer airlock doesn't stop the launch"
	if(bolted_opening)
		return "[template_type]: an outer airlock got bolted in the middle of opening"
	craft.shuttle_unseal_airlocks()
	for(var/obj/machinery/door/airlock/door as anything in sealed)
		if(door.locked)
			return "[template_type]: docking didn't unbolt the outer airlock at [AREACOORD(door)]"
	// Śluza zaczęła się otwierać między pierwszą kontrolą a ryglami (rezerwacja parkingu oddała sterowanie): start przerwany,
	// rygle zdjęte z każdej śluzy
	blocked_door.operating = TRUE
	var/sealed_while_opening = craft.shuttle_seal_for_launch()
	blocked_door.operating = FALSE
	if(sealed_while_opening)
		return "[template_type]: the launch went on although an outer airlock started opening before the bolts"
	if(LAZYLEN(craft.shuttle_sealed_airlocks))
		return "[template_type]: a stopped launch left outer airlocks marked as sealed"
	for(var/obj/machinery/door/airlock/door as anything in sealed)
		if(door.locked)
			return "[template_type]: a stopped launch left the outer airlock at [AREACOORD(door)] bolted"
	// Cały start: śluza zaczyna się otwierać po pierwszej kontroli, w czasie przygotowania parkingu. Start przerwany,
	// wnętrze na miejscu, rygle zdjęte.
	opening_door = blocked_door
	parking_signal_seen = FALSE
	RegisterSignal(craft, COMSIG_AQ_SHUTTLE_PARKING_READY, PROC_REF(start_opening_door))
	// W doku jednostka stoi przy wnętrzu (shuttle_anchor_turf), więc gospodarzem startu jest okręt, do którego należy to miejsce
	var/atom/flight_loc = craft.loc
	craft.shuttle_docked_at = craft.shuttle_parking
	craft.doMove(get_turf(blocked_door))
	var/obj/docking_port/stationary/port_before_launch = craft.shuttle_port.docked
	var/launched_while_opening = craft.shuttle_launch()
	var/moved_while_opening = craft.shuttle_port.docked != port_before_launch
	craft.doMove(flight_loc)
	craft.shuttle_docked_at = real_dock
	UnregisterSignal(craft, COMSIG_AQ_SHUTTLE_PARKING_READY)
	blocked_door.operating = FALSE
	opening_door = null
	if(!parking_signal_seen)
		return "[template_type]: the launch didn't get past its first airlock check with every airlock closed"
	if(launched_while_opening || moved_while_opening)
		return "[template_type]: the craft launched although an outer airlock started opening while the parking spot was prepared"
	for(var/obj/machinery/door/airlock/door as anything in sealed)
		if(door.locked)
			return "[template_type]: a launch stopped at the second airlock check left the airlock at [AREACOORD(door)] bolted"
	// Start rygluje zamknięte śluzy od razu (przed przeniesieniem wnętrza, które oddaje sterowanie): po tym otwarcie się nie uda
	craft.shuttle_seal_airlocks()
	var/opened_after_seal = blocked_door.open(TRUE)
	craft.shuttle_unseal_airlocks()
	if(opened_after_seal || !blocked_door.density)
		return "[template_type]: an outer airlock could still be opened right after the launch sealed it"
	if(craft.get_fuel() <= 0)
		return "[template_type]: the craft has no fuel"
	var/obj/machinery/computer/ship/helm/console/dropship/sabre/arrival/helm
	for(var/turf/T as anything in craft.shuttle_port.return_turfs())
		helm = locate() in T
		if(helm)
			break
	if(!helm)
		return "[template_type]: the craft has no helm"
	if(helm.has_overmap() != craft)
		return "[template_type]: the helm controls [helm.has_overmap()] instead of the craft"

/// AQUILA - kapsuła stworzona w trakcie wczytywania mapy dostaje z szafy timer take_contents() bez argumentu (runtime w CI)
/datum/unit_test/supplypod_mapload_take_contents

/datum/unit_test/supplypod_mapload_take_contents/Run()
	var/obj/structure/closet/supplypod/pod = allocate(/obj/structure/closet/supplypod, run_loc_floor_bottom_left)
	var/obj/item/toy/crayon/red/crayon = allocate(/obj/item/toy/crayon/red, run_loc_floor_bottom_left)
	var/runtimes_before = GLOB.total_runtimes
	pod.take_contents() // jak timer z /obj/structure/closet/Initialize(mapload)
	TEST_ASSERT(GLOB.total_runtimes == runtimes_before, "A supply pod without a holder runtimes on the mapload take_contents()")
	TEST_ASSERT(crayon.loc == run_loc_floor_bottom_left, "A supply pod grabbed the items under it without a holder")

/// AQUILA - statek przylotu przy celu w rogu mapy nie może się pojawić na samym celu (przycięcie do brzegu)
/datum/unit_test/antag_arrival_spot_near_edge

/datum/unit_test/antag_arrival_spot_near_edge/Run()
	var/obj/item/toy/crayon/red/target = allocate(/obj/item/toy/crayon/red, locate(40, 40, run_loc_floor_bottom_left.z))
	for(var/i in 1 to 20)
		var/turf/spot = antag_arrival_spot(target)
		TEST_ASSERT(spot, "No arrival spot near the map edge")
		TEST_ASSERT(get_dist(spot, target) >= 25, "The arrival spot is [get_dist(spot, target)] tiles from a target in the corner")

#undef TEST_ASSERT
