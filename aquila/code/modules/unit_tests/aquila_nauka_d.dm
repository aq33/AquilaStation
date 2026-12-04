// AQUILA - testy PR-a „Nauka: planety i maszyny” (telenauka Goona, B.E.P.I.S. w bitrunningu, teleskop, skaner planet)
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Expected [isnull(a) ? "null" : a] to be equal to [isnull(b) ? "null" : b]. [message]") }

/// Telepad z konsolą na polu testowym, zasilane i połączone
/datum/unit_test/proc/telesci_setup(turf/pad_turf)
	var/obj/machinery/telesci_pad/pad = allocate(/obj/machinery/telesci_pad, pad_turf)
	var/obj/machinery/computer/telescience/console = allocate(/obj/machinery/computer/telescience, locate(pad_turf.x + 1, pad_turf.y, pad_turf.z))
	pad.machine_stat &= ~(NOPOWER|BROKEN)
	console.link_pad(pad)
	var/datum/telesci_sector/sector = telesci_sector_of_turf(pad_turf, console.current_sectors())
	console.sector_key = sector?.get_key()
	return console

/// Przełączenie konsoli na inny telepad w trakcie rozgrzewki anuluje strzał (także A → B → A), a ładowanie kończy się na padzie, który strzelał
/datum/unit_test/aquila_telesci_pad_switch

/datum/unit_test/aquila_telesci_pad_switch/Run()
	var/turf/pad_turf = run_loc_floor_bottom_left
	var/obj/machinery/computer/telescience/console = telesci_setup(pad_turf)
	var/obj/machinery/telesci_pad/pad_a = console.pad
	var/obj/machinery/telesci_pad/pad_b = allocate(/obj/machinery/telesci_pad, locate(pad_turf.x + 3, pad_turf.y, pad_turf.z))
	pad_b.machine_stat &= ~(NOPOWER|BROKEN)
	var/turf/target = locate(pad_turf.x + 2, pad_turf.y + 2, pad_turf.z)
	var/datum/telesci_sector/sector = console.current_sector()
	var/obj/item/paper/cargo = allocate(/obj/item/paper, pad_turf)

	// A → B → A w trakcie rozgrzewki: strzał przygotowany na A nie odpala
	var/serial = console.link_serial
	console.link_pad(pad_b)
	console.link_pad(pad_a)
	console.finish_fire(pad_a, serial, "send", null, target, list(), sector, null, "test")
	TEST_ASSERT_EQUAL(get_turf(cargo), pad_turf, "A shot fired after the console was relinked during warm-up")

	// Bez przełączenia strzał odpala z A
	console.finish_fire(pad_a, console.link_serial, "send", null, target, list(), sector, null, "test")
	TEST_ASSERT_EQUAL(get_turf(cargo), target, "A shot without relinking did not fire")

	// Ładowanie kończy się na padzie, który strzelał, a nie na obecnie połączonym
	pad_a.recharging = TRUE
	pad_b.recharging = TRUE
	console.link_pad(pad_b)
	pad_a.finish_recharge()
	TEST_ASSERT(!pad_a.recharging, "The pad that fired stayed in recharge")
	TEST_ASSERT(pad_b.recharging, "Recharge finished on the newly linked pad instead of the one that fired")
	pad_b.recharging = FALSE

	// Konsola rozebrana w trakcie ładowania: timer końca ładowania jest na padzie, więc pad nie zostaje w ładowaniu na zawsze
	console.link_pad(pad_a)
	TEST_ASSERT(console.fire("send", null), "Telepad refused to fire with warm-up")
	TEST_ASSERT(pad_a.recharging, "The pad is not recharging after a shot")
	qdel(console)
	var/datum/callback/recharge_cb
	for(var/datum/timedevent/timer as anything in pad_a.active_timers)
		if(timer.callBack?.delegate == TYPE_PROC_REF(/obj/machinery/telesci_pad, finish_recharge))
			recharge_cb = timer.callBack
	TEST_ASSERT(recharge_cb, "Recharge timer died with the console, so the pad would stay in recharge forever")
	recharge_cb.Invoke()
	TEST_ASSERT(!pad_a.recharging, "The pad stayed in recharge after its console was deconstructed")

/// Wzór Goona: dwa strzały próbne wystarczą, żeby wyliczyć mnożnik i przesunięcie, a trzeci trafia dokładnie w kratkę
/datum/unit_test/aquila_telesci_goon_formula

/datum/unit_test/aquila_telesci_goon_formula/Run()
	var/datum/telesci_calibration/C = GLOB.telesci_calibration
	var/list/saved = list(C.x_mult, C.y_mult, C.x_off, C.y_off)
	C.x_mult = 2
	C.x_off = 37
	C.y_mult = 4
	C.y_off = 5

	var/turf/pad_turf = run_loc_floor_bottom_left
	var/obj/machinery/computer/telescience/console = telesci_setup(pad_turf)
	TEST_ASSERT(console.pad, "Console did not link to the telepad")
	TEST_ASSERT(console.current_sector(), "Console has no sector for the test level")

	// Dwa strzały próbne: gracz wpisuje dowolne liczby i odczytuje GPS-em, gdzie wylądowało
	var/list/derived = list()
	for(var/axis in list("x", "y"))
		var/mult = axis == "x" ? C.x_mult : C.y_mult
		var/off = axis == "x" ? C.x_off : C.y_off
		var/e1 = 30
		var/e2 = 40
		var/r1 = C.real_coord(e1, mult, off)
		var/r2 = C.real_coord(e2, mult, off)
		var/found_mult = (r2 - r1) / (e2 - e1)
		var/found_off = e1 * found_mult - r1
		TEST_ASSERT_EQUAL(found_mult, mult, "Two trial shots on the [axis] axis gave the wrong multiplier")
		TEST_ASSERT_EQUAL(found_off, off, "Two trial shots on the [axis] axis gave the wrong offset")
		derived[axis] = list(found_mult, found_off)

	var/turf/target = locate(pad_turf.x + 2, pad_turf.y + 2, pad_turf.z)
	console.entered_x = (target.x + derived["x"][2]) / derived["x"][1]
	console.entered_y = (target.y + derived["y"][2]) / derived["y"][1]
	var/obj/item/paper/cargo = allocate(/obj/item/paper, pad_turf)
	TEST_ASSERT(console.fire("send", null, TRUE), "Telepad refused to fire")
	TEST_ASSERT_EQUAL(get_turf(cargo), target, "Paper sent with derived coordinates did not land on the exact tile")

	// Ściągnięcie z tej samej kratki wraca na pad
	TEST_ASSERT(console.fire("receive", null, TRUE), "Telepad refused to receive")
	TEST_ASSERT_EQUAL(get_turf(cargo), pad_turf, "Paper received from the exact tile did not come back to the pad")

	C.x_mult = saved[1]
	C.y_mult = saved[2]
	C.x_off = saved[3]
	C.y_off = saved[4]

/// Skok FTL okrętu głównego losuje nowe wartości wzoru
/datum/unit_test/aquila_telesci_recalibration

/datum/unit_test/aquila_telesci_recalibration/Run()
	var/datum/telesci_calibration/C = GLOB.telesci_calibration
	var/obj/structure/overmap/main = SSstar_system.find_main_overmap()
	TEST_ASSERT(main, "No main overmap in the test round")
	C.x_off = -1 // randomize() nigdy tego nie da
	C.y_off = -1
	telesci_ship_jumped(main, main.current_system)
	TEST_ASSERT(C.x_off >= 0 && C.y_off >= 0, "FTL jump of the main ship did not recalibrate the telescience console")
	TEST_ASSERT(C.x_mult in list(1, 2, 4), "Recalibration picked an invalid X multiplier [C.x_mult]")
	C.x_off = -1
	var/old_role = main.role
	main.role = NORMAL_OVERMAP
	telesci_ship_jumped(main, null)
	main.role = old_role
	TEST_ASSERT_EQUAL(C.x_off, -1, "Jump of a ship that is not the main one recalibrated the console")
	C.randomize()

/// Nadajnik: teleport trafia dokładnie w jego kratkę bez wzoru, a ściąganie bierze to, co na niej stoi, bez nadajnika
/datum/unit_test/aquila_telesci_beacon

/datum/unit_test/aquila_telesci_beacon/Run()
	var/turf/pad_turf = run_loc_floor_bottom_left
	var/obj/machinery/computer/telescience/console = telesci_setup(pad_turf)
	var/turf/beacon_turf = locate(pad_turf.x + 3, pad_turf.y + 1, pad_turf.z)
	var/obj/item/beacon/B = allocate(/obj/item/beacon, beacon_turf)
	TEST_ASSERT(B in telesci_beacons(), "Enabled beacon is missing from the console list")
	console.tab = "beacon"
	console.beacon_ref = WEAKREF(B)
	// Kalibracja nie ma znaczenia dla nadajnika
	console.entered_x = 0.37
	console.entered_y = -5

	var/obj/item/paper/cargo = allocate(/obj/item/paper, pad_turf)
	TEST_ASSERT(console.fire("send", null, TRUE), "Telepad refused to fire at the beacon")
	TEST_ASSERT_EQUAL(get_turf(cargo), beacon_turf, "Paper sent to the beacon did not land on its tile")

	var/mob/living/carbon/human/miner = allocate(/mob/living/carbon/human, beacon_turf)
	TEST_ASSERT(console.fire("receive", null, TRUE), "Telepad refused to receive from the beacon")
	TEST_ASSERT_EQUAL(get_turf(miner), pad_turf, "Human standing on the beacon was not pulled to the pad")
	TEST_ASSERT_EQUAL(get_turf(B), beacon_turf, "The beacon itself was pulled together with the cargo")

	B.attack_self(miner)
	TEST_ASSERT(!(B in telesci_beacons()), "Disabled beacon is still on the console list")

/// Złe współrzędne (ułamek po przeliczeniu, poza sektorem) i każdy efekt uboczny nie rzucają runtime'ów
/datum/unit_test/aquila_telesci_bad_coords

/datum/unit_test/aquila_telesci_bad_coords/Run()
	var/datum/telesci_calibration/C = GLOB.telesci_calibration
	var/list/saved = list(C.x_mult, C.y_mult, C.x_off, C.y_off)
	C.x_mult = 4
	C.y_mult = 1
	C.x_off = 0
	C.y_off = 0
	var/turf/pad_turf = run_loc_floor_bottom_left
	var/obj/machinery/computer/telescience/console = telesci_setup(pad_turf)
	var/list/bad = list()
	console.entered_x = 0.3 // 1,2: ułamek
	console.entered_y = 100000 // poza mapą
	TEST_ASSERT(isnull(console.coords_target(console.current_sector(), bad)), "Fractional coordinates resolved to a tile")
	TEST_ASSERT(("X" in bad) && ("Y" in bad), "Bad axes were not reported: [bad.Join(",")]")
	for(var/mode in list("send", "receive", "portal"))
		TEST_ASSERT(console.fire(mode, null, TRUE), "Telepad refused to fire on bad coordinates ([mode])")
	console.scan(null)

	var/list/before = list()
	for(var/mob/living/L in range(12, pad_turf))
		before += L
	var/list/effects = GLOB.telesci_bad_send_minor + GLOB.telesci_bad_send_medium + GLOB.telesci_bad_send_major + GLOB.telesci_bad_receive_minor + GLOB.telesci_bad_receive_medium + GLOB.telesci_bad_receive_major
	for(var/effect in uniqueList(effects))
		console.pad.bad_effect(effect, console.current_sector())
	// Sprzątanie: przywołane stworzenia i ogień
	for(var/mob/living/L in range(12, pad_turf))
		if(!(L in before) && !L.client)
			qdel(L)
	for(var/obj/effect/hotspot/H in range(12, pad_turf))
		qdel(H)

	C.x_mult = saved[1]
	C.y_mult = saved[2]
	C.x_off = saved[3]
	C.y_off = saved[4]

/// Skaner odkryć czyta dane bez okazu: ekstrakt szlama raz na rodzaj, raport z autopsji według tego, czym zadano rany
/datum/unit_test/aquila_discovery_data_scan

/datum/unit_test/aquila_discovery_data_scan/Run()
	var/obj/item/discovery_scanner/scanner = allocate(/obj/item/discovery_scanner)
	var/datum/techweb/web = allocate(/datum/techweb)
	scanner.linked_techweb = web
	var/before = web.research_points[TECHWEB_POINT_TYPE_DISCOVERY] || 0

	var/obj/item/slime_extract/grey/extract = allocate(/obj/item/slime_extract/grey)
	TEST_ASSERT(scanner.has_data_source(extract), "Slime extract has no data for the discovery scanner")
	TEST_ASSERT(scanner.data_scan(null, extract) > 0, "First scan of a grey extract gave no points")
	var/obj/item/slime_extract/grey/second = allocate(/obj/item/slime_extract/grey)
	TEST_ASSERT_EQUAL(scanner.data_scan(null, second), 0, "Second grey extract gave points again")
	TEST_ASSERT((web.research_points[TECHWEB_POINT_TYPE_DISCOVERY] || 0) > before, "Discovery points were not added to the techweb")

	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/bodypart/chest = body.get_bodypart(BODY_ZONE_CHEST)
	chest.aq_add_wound_entry("rana cięta/kłuta (nóż kuchenny), 12 obr.")
	chest.aq_add_wound_entry("postrzał (kaliber 9mm), 20 obr.")
	// Te same rodzaje ran innymi przedmiotami i inną bronią tego kalibru nie dają nowych danych (nazwy przedmiotów można zmieniać długopisem)
	chest.aq_add_wound_entry("rana cięta/kłuta (nóż Wiktora), 8 obr.")
	chest.aq_add_wound_entry("postrzał (kaliber 9mm, sygnatura A1B2), 20 obr.")
	chest.aq_add_wound_entry("postrzał (kaliber 9mm, sygnatura C3D4), 20 obr.")
	// Nawias w nazwie nadanej długopisem nie zmienia rodzaju rany
	chest.aq_add_wound_entry("rana cięta/kłuta (nóż (a), 8 obr.")
	chest.aq_add_wound_entry("rana cięta/kłuta (nóż) (b), 8 obr.")
	var/list/sources = body.aq_autopsy_wound_sources()
	TEST_ASSERT(("rana cięta/kłuta" in sources) && ("postrzał: kaliber 9mm" in sources), "Autopsy sources were not read from the wound log: [sources.Join(", ")]")
	TEST_ASSERT_EQUAL(length(sources), 2, "Item names or gun signatures made separate autopsy datapoints: [sources.Join(", ")]")
	var/obj/item/paper/report = allocate(/obj/item/paper)
	report.aq_autopsy_sources = sources
	TEST_ASSERT_EQUAL(length(scanner.new_data_on(report)), 2, "Autopsy report should give one datapoint per weapon")
	scanner.data_scan(null, report)
	TEST_ASSERT_EQUAL(length(scanner.new_data_on(report)), 0, "Autopsy report data was not marked as scanned")

	// Okaz z komponentem obsługuje sam komponent, nie źródła danych
	var/mob/living/basic/mouse/mouse = allocate(/mob/living/basic/mouse, run_loc_floor_bottom_left)
	TEST_ASSERT(!scanner.has_data_source(mouse), "A discoverable mob was also treated as a data source")

/// Każda technologia B.E.P.I.S. ma dysk z prawidłowym węzłem, więc może wypaść z nagród bitrunningu
/datum/unit_test/aquila_bepis_disks

/datum/unit_test/aquila_bepis_disks/Run()
	var/list/disk_nodes = list()
	for(var/obj/item/disk/tech_disk/research/disk_type as anything in subtypesof(/obj/item/disk/tech_disk/research))
		var/node_id = initial(disk_type.node_id)
		if(!node_id)
			continue
		TEST_ASSERT(SSresearch.techweb_node_by_id(node_id) != SSresearch.error_node, "Research disk [disk_type] points at a missing node [node_id]")
		disk_nodes[node_id] = disk_type
	for(var/node_id in GLOB.bepis_node_ids)
		TEST_ASSERT(SSresearch.techweb_node_by_id(node_id) != SSresearch.error_node, "B.E.P.I.S. node [node_id] does not exist")
		TEST_ASSERT(disk_nodes[node_id], "B.E.P.I.S. node [node_id] has no research disk, so bitrunning can never give it")
	// Dysk odsłania tylko swój węzeł: świeży techweb dysku nie niesie cudzych badań
	var/obj/item/disk/tech_disk/research/mod_experimental/disk = allocate(/obj/item/disk/tech_disk/research/mod_experimental)
	TEST_ASSERT(!disk.stored_research.hidden_nodes["mod_experimental"], "The disk did not unhide its node")
	TEST_ASSERT(disk.stored_research.hidden_nodes["sticky_basic"], "The disk unhid a node it does not carry")
	var/obj/item/disk/tech_disk/research/random/random_disk = allocate(/obj/item/disk/tech_disk/research/random)
	TEST_ASSERT(QDELETED(random_disk) || random_disk.node_id, "Random research disk picked no node")

/// Teleskop: namiar daje krąg odległości, trafienie w krąg sygnału odkrywa ukryty układ
/datum/unit_test/aquila_telescope_ping

/datum/unit_test/aquila_telescope_ping/Run()
	var/datum/star_system/system = SSstar_system.systems[1]
	TEST_ASSERT(system, "No star systems in the test round")
	var/was_hidden = system.hidden
	system.hidden = TRUE
	var/obj/machinery/computer/telescope/scope = allocate(/obj/machinery/computer/telescope, run_loc_floor_bottom_left)
	var/datum/telescope_signal/signal = new(system, "system")
	signal.loc_x = 50
	signal.loc_y = 50
	signal.size = 10
	GLOB.telescope_signals[signal.id] = signal
	scope.tracking_id = signal.id

	TEST_ASSERT(!scope.ping(90, 90, null), "A far ping discovered the signal")
	TEST_ASSERT_EQUAL(length(scope.pings), 1, "A missed ping did not leave a distance circle")
	var/list/circle = scope.pings[1]
	TEST_ASSERT(circle[3] >= sqrt(40 ** 2 + 40 ** 2), "The distance circle is smaller than the real distance")
	TEST_ASSERT(scope.ping(53, 46, null), "A ping inside the signal circle did not discover it")
	TEST_ASSERT(signal.discovered, "The signal is not marked as discovered")
	TEST_ASSERT(!system.hidden, "Discovering a hidden system did not reveal it on the FTL map")
	TEST_ASSERT(isnull(scope.print_disk(signal, null)), "The telescope printed a coordinates disk for a star system")

	GLOB.telescope_signals -= signal.id
	system.hidden = was_hidden

/// Teleporter dalekiego zasięgu z celem w pokoju testowym: wysyła i ściąga to, co stoi na nim i w celu
/obj/machinery/long_range_teleporter/unit_test
	var/turf/test_target

/obj/machinery/long_range_teleporter/unit_test/destination_turf(place)
	return test_target

/datum/unit_test/aquila_long_range_teleporter

/datum/unit_test/aquila_long_range_teleporter/Run()
	var/turf/home = run_loc_floor_bottom_left
	var/obj/machinery/long_range_teleporter/unit_test/lrt = allocate(/obj/machinery/long_range_teleporter/unit_test, home)
	lrt.machine_stat &= ~(NOPOWER|BROKEN)
	lrt.test_target = locate(home.x + 3, home.y + 2, home.z)
	lrt.destinations["Planeta testowa"] = WEAKREF(lrt)
	var/obj/item/paper/cargo = allocate(/obj/item/paper, home)
	TEST_ASSERT(lrt.teleport("Planeta testowa", FALSE, null, TRUE), "The long-range teleporter refused to send")
	TEST_ASSERT_EQUAL(get_turf(cargo), lrt.test_target, "Cargo was not sent to the discovered place")
	TEST_ASSERT_EQUAL(get_turf(lrt), home, "The teleporter sent itself")
	TEST_ASSERT(lrt.teleport("Planeta testowa", TRUE, null, TRUE), "The long-range teleporter refused to receive")
	TEST_ASSERT_EQUAL(get_turf(cargo), home, "Cargo was not pulled back from the discovered place")


/// Pad kwantowy z powierzchni wraca obok padu, z którym jest połączony (albo który jest połączony z nim)
/datum/unit_test/planet_surface_mechanics/proc/check_quantum_pad_rescue(obj/structure/overmap/planet/planet)
	var/turf/ground = planet_ground_turf(planet.surface)
	var/obj/machinery/quantumpad/home_pad = new(run_loc_floor_bottom_left)
	var/obj/machinery/quantumpad/away_pad = new(ground)
	away_pad.linked_pad = home_pad
	var/obj/machinery/quantumpad/home_pad2 = new(locate(run_loc_floor_bottom_left.x + 4, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z))
	var/obj/machinery/quantumpad/away_pad2 = new(ground)
	home_pad2.linked_pad = away_pad2
	var/list/moved = planet.surface.rescue_quantum_pads()
	TEST_ASSERT((away_pad in moved) && (away_pad2 in moved), "Quantum pads on the surface were not rescued")
	TEST_ASSERT(get_dist(away_pad, home_pad) <= 1 && away_pad.z == home_pad.z, "A pad didn't return next to the pad it is linked to")
	TEST_ASSERT(get_dist(away_pad2, home_pad2) <= 1 && away_pad2.z == home_pad2.z, "A pad didn't return next to the pad linked to it")
	TEST_ASSERT(!(home_pad in moved), "A pad on the ship was moved")
	qdel(away_pad)
	qdel(away_pad2)
	qdel(home_pad)
	qdel(home_pad2)

/// Katalog gatunków: pierwsze zwierzę i roślina z planety dają punkty, kolejne tego samego gatunku już nie
/datum/unit_test/planet_surface_mechanics/proc/check_species_catalog(obj/structure/overmap/planet/planet)
	var/turf/ground = planet_ground_turf(planet.surface)
	var/list/old_catalog = GLOB.planet_species_catalog.Copy()
	GLOB.planet_species_catalog.Cut()
	var/mob/living/basic/butterfly/bug = new(ground)
	var/mob/living/basic/butterfly/bug2 = new(ground)
	var/obj/structure/flora/ausbushes/bush = new(ground)
	var/mob/living/basic/butterfly/ship_bug = new(run_loc_floor_bottom_left)
	// Zwierzę przywiezione z okrętu na planetę nie jest gatunkiem planety
	var/mob/living/basic/mouse/brought_mouse = new(run_loc_floor_bottom_left)
	brought_mouse.forceMove(ground)
	TEST_ASSERT(species_catalog_add(bug) > 0, "A new animal species gave no research points")
	TEST_ASSERT_EQUAL(species_catalog_add(bug2), 0, "The same species was catalogued twice")
	TEST_ASSERT(species_catalog_add(bush) > 0, "A new plant species gave no research points")
	TEST_ASSERT_EQUAL(species_catalog_add(ship_bug), 0, "An animal on the ship was catalogued as planet fauna")
	TEST_ASSERT_EQUAL(species_catalog_add(brought_mouse), 0, "An animal brought from the ship to the planet was catalogued as planet fauna")
	TEST_ASSERT_EQUAL(length(GLOB.planet_species_catalog), 2, "The catalogue has a wrong number of species")
	qdel(bug)
	qdel(bug2)
	qdel(bush)
	qdel(ship_bug)
	qdel(brought_mouse)
	GLOB.planet_species_catalog = old_catalog


/// Telenauka i teleporter z planetą: zły strzał przywołuje jedno stworzenie fauny planety (nie rój), a teleporter
/// rozpoznaje kratki powierzchni, żeby ściąganie nie sięgało do cudzej rezerwacji
/datum/unit_test/planet_surface_mechanics/proc/check_telesci_planet(obj/structure/overmap/planet/planet)
	var/turf/ground = planet_ground_turf(planet.surface)
	var/datum/telesci_sector/sector = telesci_planet_sector(planet)
	TEST_ASSERT(sector, "A ready planet surface has no telescience sector")
	var/mob/living/basic/butterfly/native = new(ground)
	var/turf/pad_turf = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 3, run_loc_floor_bottom_left.z)
	var/obj/machinery/telesci_pad/pad = new(pad_turf)
	TEST_ASSERT(native.type in pad.planet_fauna_types(sector), "Planet fauna was not offered for summoning")
	var/list/before = list()
	for(var/mob/living/L in pad_turf)
		before += L
	pad.summon(1, sector)
	var/list/summoned = list()
	for(var/mob/living/L in pad_turf)
		if(!(L in before))
			summoned += L
	TEST_ASSERT_EQUAL(length(summoned), 1, "A minor summon brought a swarm of planet fauna instead of one creature")
	for(var/mob/living/L as anything in summoned)
		qdel(L)
	qdel(pad)
	qdel(native)

	var/obj/machinery/long_range_teleporter/lrt = new(locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y + 3, run_loc_floor_bottom_left.z))
	lrt.destinations["Planeta"] = WEAKREF(planet)
	TEST_ASSERT(lrt.place_contains("Planeta", ground), "The long-range teleporter did not recognise a tile of the planet surface")
	TEST_ASSERT(!lrt.place_contains("Planeta", run_loc_floor_bottom_left), "The long-range teleporter treated a ship tile as the planet surface")
	// Kratka na tym samym poziomie co powierzchnia, ale poza jej rezerwacją (np. cudza rezerwacja po przebudowie powierzchni)
	var/turf/same_z_outside
	for(var/turf/T as anything in block(locate(1, 1, ground.z), locate(world.maxx, 1, ground.z)))
		if(!planet.surface.contains(T))
			same_z_outside = T
			break
	if(same_z_outside)
		TEST_ASSERT(!lrt.place_contains("Planeta", same_z_outside), "The long-range teleporter treated a tile outside the surface reservation on the same level as the planet")
	qdel(lrt)


#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
