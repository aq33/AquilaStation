// AQUILA - wykopaliska (nauka, PR B): skuwanie dziwnej skały, tabela łupów, maszyny i rekonstruktor.
// Makra TEST_ASSERT są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc test ma własne kopie.
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = a; var/rhs = b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]") } } while (FALSE)

/// Skucie dokładnie do głębokości i pędzel dają znalezisko, a skucie za głęboko je niszczy
/datum/unit_test/aquila_excavation_dig

/datum/unit_test/aquila_excavation_dig/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/turf/T = get_turf(user)
	var/obj/item/excavation_tool/hammer/hammer = allocate(/obj/item/excavation_tool/hammer)
	var/obj/item/excavation_tool/brush/brush = allocate(/obj/item/excavation_tool/brush)

	// Właściwa głębokość: młotek do znaleziska, pędzel odsłania
	var/obj/item/excavation_rock/rock = new(T, /obj/item/excavation_fossil/bone, EXCAVATION_TIER_COMMON)
	var/datum/component/excavatable/dig = rock.GetComponent(/datum/component/excavatable)
	TEST_ASSERT(dig, "Dziwna skała nie ma komponentu skuwania")
	TEST_ASSERT(dig.item_depth > dig.dug_depth, "Znalezisko leży nie głębiej niż to, co już skuto")
	hammer.dig_amount = dig.item_depth - dig.dug_depth
	hammer.excavate(dig, user)
	TEST_ASSERT(!QDELETED(rock), "Skała zniknęła po skuciu dokładnie do znaleziska")
	TEST_ASSERT(dig.dug_depth == dig.item_depth, "Młotek nie skuł ustawionej głębokości")
	brush.excavate(dig, user)
	TEST_ASSERT(QDELETED(rock), "Pędzel na głębokości znaleziska nie odsłonił go")
	var/obj/item/excavation_fossil/bone/found = locate() in T
	TEST_ASSERT(found, "Odsłonięcie nie dało znaleziska")
	qdel(found)

	// Pędzel przed znaleziskiem oczyszcza 1 cm i nic nie odsłania
	rock = new(T, /obj/item/excavation_fossil/bone, EXCAVATION_TIER_COMMON)
	dig = rock.GetComponent(/datum/component/excavatable)
	var/before = dig.dug_depth
	brush.excavate(dig, user)
	TEST_ASSERT(dig.dug_depth == before + 1, "Pędzel nie oczyścił 1 cm")
	TEST_ASSERT(!QDELETED(rock), "Pędzel przed znaleziskiem zniszczył skałę")

	// Za głęboko: skała się kruszy, znaleziska nie ma
	hammer.dig_amount = dig.item_depth - dig.dug_depth + 1
	hammer.excavate(dig, user)
	TEST_ASSERT(QDELETED(rock), "Skucie za głęboko nie zniszczyło skały")
	TEST_ASSERT(!(locate(/obj/item/excavation_fossil) in T), "Skucie za głęboko dało znalezisko")

	// Ściana ze stanowiskiem wysypuje dziwne skały po rozkuciu
	var/turf/wall_turf = locate(T.x + 1, T.y, T.z)
	var/old_type = wall_turf.type
	var/turf/closed/mineral/wall = wall_turf.ChangeTurf(/turf/closed/mineral)
	wall.mark_excavation_site(2)
	wall.gets_drilled()
	var/rocks = 0
	for(var/obj/item/excavation_rock/dropped in wall_turf)
		rocks++
		qdel(dropped)
	TEST_ASSERT(rocks == 2, "Ściana ze stanowiskiem dała [rocks] dziwnych skał zamiast 2")
	wall_turf.ChangeTurf(old_type)

/// Tabela łupów ma tylko poprawne typy, a każdy da się utworzyć
/datum/unit_test/aquila_excavation_loot

/datum/unit_test/aquila_excavation_loot/Run()
	var/turf/T = run_loc_floor_bottom_left
	for(var/tier in GLOB.excavation_loot)
		var/list/table = GLOB.excavation_loot[tier]
		TEST_ASSERT(length(table), "Pusty stopień łupów [tier]")
		for(var/find_type in table)
			TEST_ASSERT(ispath(find_type, /obj/item) || ispath(find_type, /obj/effect/spawner) || ispath(find_type, /obj/structure) || ispath(find_type, /obj/machinery), "Zły typ w łupach: [find_type]")
			TEST_ASSERT(table[find_type] > 0, "Typ [find_type] ma wagę 0")
			var/atom/movable/found = excavation_spawn_find(find_type, T)
			if(ispath(find_type, /obj/effect/spawner))
				TEST_ASSERT(isnull(found), "Spawner [find_type] nie zniknął")
			else
				TEST_ASSERT(istype(found, find_type), "Nie udało się utworzyć [find_type]")
	for(var/category in GLOB.excavation_recover_loot)
		var/list/table = GLOB.excavation_recover_loot[category]
		TEST_ASSERT(length(table), "Pusta pula odzyskiwacza [category]")
		for(var/find_type in table)
			TEST_ASSERT(ispath(find_type, /obj/item) || ispath(find_type, /obj/effect/spawner), "Zły typ w puli odzyskiwacza: [find_type]")
			var/atom/movable/found = excavation_spawn_find(find_type, T)
			if(!ispath(find_type, /obj/effect/spawner))
				TEST_ASSERT(istype(found, find_type), "Nie udało się utworzyć [find_type]")
	// Bez efektów: na tym kafelku leży znacznik obszaru testów
	for(var/atom/movable/leftover in T)
		if(!ismob(leftover) && !iseffect(leftover))
			qdel(leftover)

/// Specjalne znaleziska działają: kamień mowy, automat, doorjack, drukarka istoty, kamienie łączności, pancerz, rękawice złodzieja
/datum/unit_test/aquila_excavation_special_finds

/datum/unit_test/aquila_excavation_special_finds/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)

	// Kamień mowy uczy swojego języka raz
	var/obj/item/excavation_speech_stone/stone = allocate(/obj/item/excavation_speech_stone)
	stone.taught_language = /datum/language/draconic
	TEST_ASSERT(!user.has_language(/datum/language/draconic, TRUE), "Człowiek zna draconic przed dotknięciem kamienia")
	TEST_ASSERT(stone.teach(user), "Kamień mowy nie nauczył języka")
	TEST_ASSERT(user.has_language(/datum/language/draconic, TRUE), "Po dotknięciu kamienia człowiek nie mówi w draconic")
	TEST_ASSERT(!stone.teach(user), "Kamień mowy uczył drugi raz tego samego języka")

	// Automat zjada monetę i wydaje towar
	var/obj/structure/excavation_vendor/vendor = allocate(/obj/structure/excavation_vendor)
	var/obj/item/coin/iron/coin = allocate(/obj/item/coin/iron)
	var/atom/movable/product = vendor.vend(coin, null)
	TEST_ASSERT(QDELETED(coin), "Automat nie zjadł monety")
	TEST_ASSERT(product && !QDELETED(product), "Automat nie wydał towaru za monetę")
	qdel(product)

	// Doorjack wyłamuje zasiloną śluzę i zużywa ładunek
	var/obj/machinery/door/airlock/public/airlock = allocate(/obj/machinery/door/airlock/public)
	airlock.set_machine_stat(airlock.machine_stat & ~NOPOWER)
	var/obj/item/excavation_doorjack/doorjack = allocate(/obj/item/excavation_doorjack)
	var/charges = doorjack.charges
	TEST_ASSERT(doorjack.jack(airlock, null), "Doorjack nie wyłamał zasilonej śluzy")
	TEST_ASSERT(airlock.operating, "Śluza nie zaczęła się otwierać po doorjacku")
	TEST_ASSERT_EQUAL(doorjack.charges, charges - 1, "Doorjack nie zużył ładunku")
	TEST_ASSERT(!doorjack.jack(airlock, null), "Doorjack zużył ładunek na otwierającej się śluzie")
	// Śluza bez panelu serwisowego: emag nic nie robi, więc ładunek nie może przepaść
	var/obj/machinery/door/airlock/public/protected = allocate(/obj/machinery/door/airlock/public)
	protected.set_machine_stat(protected.machine_stat & ~NOPOWER)
	protected.protected_door = TRUE
	charges = doorjack.charges
	TEST_ASSERT(!doorjack.jack(protected, null), "Doorjack wyłamał śluzę bez panelu serwisowego")
	TEST_ASSERT_EQUAL(doorjack.charges, charges, "Doorjack zużył ładunek na śluzie bez panelu serwisowego")

	// Drukarka istoty drukuje ciało związanej istoty z jej DNA, i tylko raz
	var/obj/structure/excavation_essence_printer/printer = allocate(/obj/structure/excavation_essence_printer)
	printer.bind(user)
	var/mob/living/carbon/human/copy = printer.print_body()
	TEST_ASSERT(istype(copy) && !QDELETED(copy), "Drukarka istoty nie wydrukowała ciała")
	TEST_ASSERT_EQUAL(copy.real_name, user.real_name, "Wydrukowane ciało ma inne imię")
	TEST_ASSERT_EQUAL(copy.dna.unique_enzymes, user.dna.unique_enzymes, "Wydrukowane ciało ma inne DNA")
	TEST_ASSERT(printer.used, "Drukarka istoty nie zużyła się po wydruku")
	TEST_ASSERT(isnull(printer.print_body()), "Drukarka istoty wydrukowała drugie ciało")
	qdel(copy)
	// Gracz, który odszedł albo nie chce wracać (brak klienta i ducha), nie jest wciągany do nowego ciała
	var/obj/structure/excavation_essence_printer/printer_gone = allocate(/obj/structure/excavation_essence_printer)
	var/mob/living/carbon/human/gone = allocate(/mob/living/carbon/human)
	gone.mind_initialize()
	printer_gone.bind(gone)
	gone.death()
	TEST_ASSERT(isnull(printer_gone.print_body()), "Drukarka istoty wydrukowała ciało graczowi bez klienta i ducha")
	TEST_ASSERT(!printer_gone.used, "Drukarka istoty zużyła się, choć nikogo nie wydrukowała")
	// To samo po zgibowaniu ciała (mind.current znika): bez ducha nie ma wydruku
	qdel(gone)
	TEST_ASSERT(isnull(printer_gone.print_body()), "Drukarka istoty wydrukowała ciało zgibowanemu graczowi bez ducha")
	TEST_ASSERT(!printer_gone.used, "Drukarka istoty zużyła się po zgibowaniu gracza bez ducha")

	// Kamienie łączności przenoszą szept do posiadacza innego kamienia, gdy urządzenie działa
	var/obj/machinery/excavation_comm_device/device = allocate(/obj/machinery/excavation_comm_device)
	var/mob/living/carbon/human/listener = allocate(/mob/living/carbon/human)
	var/obj/item/excavation_commstone/first = device.stones[1]
	var/obj/item/excavation_commstone/second = device.stones[2]
	user.put_in_hands(first)
	listener.put_in_hands(second)
	device.anchored = FALSE
	TEST_ASSERT_EQUAL(device.relay(first, user, "test"), 0, "Odkręcone urządzenie przeniosło szept")
	device.anchored = TRUE
	device.set_machine_stat(device.machine_stat & ~NOPOWER)
	TEST_ASSERT_EQUAL(device.relay(first, user, "test"), 1, "Działające urządzenie nie przeniosło szeptu do drugiego kamienia")
	// Mówiący z dwoma kamieniami: szept idzie dalej tylko raz
	var/obj/item/excavation_commstone/third = device.stones[3]
	user.put_in_hands(third)
	var/relayed = device.relay(first, user, "test") + device.relay(third, user, "test")
	TEST_ASSERT_EQUAL(relayed, 1, "Szept mówiącego z dwoma kamieniami doszedł do słuchacza [relayed] razy")
	// Kamień schowany w pudełku nie słyszy szeptu, więc nie może blokować kamienia w ręku
	var/obj/item/storage/box/pouch = allocate(/obj/item/storage/box)
	user.dropItemToGround(first)
	first.forceMove(pouch)
	user.put_in_hands(pouch)
	TEST_ASSERT_EQUAL(device.relay(third, user, "test"), 1, "Kamień w pudełku zablokował szept z kamienia w ręku")
	user.dropItemToGround(third)
	user.dropItemToGround(pouch)

	// Pancerz z żywego metalu sam się naprawia
	var/obj/item/clothing/suit/armor/vest/excavation_living_metal/armor = allocate(/obj/item/clothing/suit/armor/vest/excavation_living_metal)
	TEST_ASSERT(!(armor in SSobj.processing), "Cały pancerz z żywego metalu niepotrzebnie pracuje w SSobj")
	armor.take_damage(10, BRUTE, null, FALSE)
	TEST_ASSERT(armor in SSobj.processing, "Uszkodzony pancerz z żywego metalu się nie naprawia")
	armor.obj_integrity = 1
	armor.regenerate(armor.max_integrity)
	TEST_ASSERT_EQUAL(armor.obj_integrity, armor.max_integrity, "Pancerz z żywego metalu się nie naprawił")
	TEST_ASSERT(!(armor in SSobj.processing), "Naprawiony pancerz z żywego metalu dalej pracuje w SSobj")

	// Nieizolowane żółte rękawice porażają bez paraliżu (przy odnowieniu 5 s byłby to ciągły stun)
	var/obj/item/clothing/gloves/color/yellow/excavation_shocking/shock_gloves = allocate(/obj/item/clothing/gloves/color/yellow/excavation_shocking)
	var/mob/living/carbon/human/shocked = allocate(/mob/living/carbon/human)
	TEST_ASSERT(shock_gloves.shock(shocked, user), "Rękawice nie poraziły celu")
	TEST_ASSERT(shocked.getFireLoss() > 0, "Porażenie rękawicami nie zadało obrażeń")
	TEST_ASSERT(!shocked.IsParalyzed(), "Porażenie rękawicami sparaliżowało cel")

	// Obcy replikator nie niszczy przedmiotów z żywą istotą w środku
	var/obj/structure/excavation_artifact/replicator/replicator = allocate(/obj/structure/excavation_artifact/replicator)
	var/obj/item/storage/box/box = allocate(/obj/item/storage/box)
	var/mob/living/basic/mouse/mouse = new(box)
	user.put_in_hands(box)
	replicator.attackby(box, user)
	TEST_ASSERT(!QDELETED(box) && box.loc != replicator, "Replikator przyjął pudełko z myszą w środku")
	TEST_ASSERT(!QDELETED(mouse), "Replikator zabił mysz w pudełku")
	qdel(mouse)

	// Rękawice złodzieja włączają ciche zdejmowanie
	var/obj/item/clothing/gloves/color/black/excavation_thief/gloves = allocate(/obj/item/clothing/gloves/color/black/excavation_thief)
	TEST_ASSERT(!excavation_thief_gloves(user), "Bez rękawic złodzieja zdejmowanie jest ciche")
	user.equip_to_slot_if_possible(gloves, ITEM_SLOT_GLOVES)
	TEST_ASSERT(excavation_thief_gloves(user), "Rękawice złodzieja nie włączają cichego zdejmowania")

	for(var/atom/movable/leftover in T)
		if(!ismob(leftover) && !iseffect(leftover) && !(leftover in allocated))
			qdel(leftover)

/// Kopacz odsłania znalezisko, badacz daje punkty badań i odkryć, odzyskiwacz naprawia uszkodzone znalezisko
/datum/unit_test/aquila_excavation_machines

/datum/unit_test/aquila_excavation_machines/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/obj/machinery/excavation/digger/digger = allocate(/obj/machinery/excavation/digger)
	var/obj/item/excavation_rock/rock = new(digger, /obj/item/excavation_fossil/shell, EXCAVATION_TIER_COMMON)
	digger.process_item(rock)
	TEST_ASSERT(QDELETED(rock), "Kopacz nie skuł skały")
	var/obj/item/excavation_fossil/shell/shell = locate() in T
	TEST_ASSERT(shell, "Kopacz nie wydał znaleziska")

	var/obj/machinery/excavation/researcher/researcher = allocate(/obj/machinery/excavation/researcher)
	var/before_generic = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] || 0
	var/before_discovery = SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_DISCOVERY] || 0
	var/expected = shell.research_value
	shell.forceMove(researcher)
	researcher.process_item(shell)
	TEST_ASSERT(QDELETED(shell), "Badacz nie zużył skamieliny")
	TEST_ASSERT((SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_GENERIC] || 0) - before_generic == expected, "Badacz nie dał punktów badań skamieliny")
	TEST_ASSERT((SSresearch.science_tech.research_points[TECHWEB_POINT_TYPE_DISCOVERY] || 0) > before_discovery, "Badacz nie dał punktów odkryć")

	var/obj/machinery/excavation/recoverer/recoverer = allocate(/obj/machinery/excavation/recoverer)
	for(var/category in GLOB.excavation_recover_loot)
		var/obj/item/excavation_broken/broken = new(recoverer)
		broken.category = category
		var/list/before = T.contents.Copy()
		recoverer.process_item(broken)
		TEST_ASSERT(QDELETED(broken), "Odzyskiwacz nie zużył uszkodzonego znaleziska ([category])")
		var/list/new_things = T.contents - before
		TEST_ASSERT(length(new_things), "Odzyskiwacz nie wydał przedmiotu z rodzaju [category]")
		for(var/atom/movable/thing as anything in new_things)
			qdel(thing)

	// Generator pola złożony z płytki nie dostaje darmowego ogniwa (rozbieranie i składanie nie mnoży ogniw)
	var/obj/machinery/suspension_generator/generator = allocate(/obj/machinery/suspension_generator)
	TEST_ASSERT(generator.cell, "Nowy generator pola nie ma ogniwa")
	generator.on_construction()
	TEST_ASSERT(isnull(generator.cell), "Generator pola złożony z płytki dostał darmowe ogniwo")

/// Głaz: ściana ze stanowiskiem wydaje głaz, próbka trafia do spektrometru, w polu zawieszenia odsłania się duży artefakt
/datum/unit_test/aquila_excavation_boulder

/datum/unit_test/aquila_excavation_boulder/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/turf/wall_turf = locate(T.x + 1, T.y, T.z)
	var/old_type = wall_turf.type
	var/turf/closed/mineral/wall = wall_turf.ChangeTurf(/turf/closed/mineral)
	wall.mark_excavation_site(0, /obj/structure/excavation_artifact/replicator)
	TEST_ASSERT(excavation_nearest_anomaly(T, 10) == wall, "Licznik anomalii nie wskazał ściany z głazem")
	wall.gets_drilled()
	var/obj/structure/excavation_boulder/boulder = locate() in wall_turf
	TEST_ASSERT(boulder, "Ściana z głazem nie wydała głazu")
	TEST_ASSERT(excavation_nearest_anomaly(T, 10) == boulder, "Licznik anomalii nie wskazał głazu")
	boulder.forceMove(T)
	wall_turf.ChangeTurf(old_type)

	var/datum/component/excavatable/dig = boulder.GetComponent(/datum/component/excavatable)
	TEST_ASSERT(dig?.delicate, "Głaz nie jest kruchy")
	dig.find_type = /obj/structure/excavation_artifact/replicator
	var/obj/item/excavation_sample/sample = allocate(/obj/item/excavation_sample)
	sample.take_from(boulder, dig)
	var/report = excavation_spectrometer_report(sample)
	TEST_ASSERT(findtext(report, /obj/structure/excavation_artifact/replicator::name), "Wydruk spektrometru nie podaje znaleziska")
	TEST_ASSERT(findtext(report, "pole zawieszenia"), "Wydruk spektrometru nie ostrzega przed kruchością")

	var/obj/effect/suspension_field/field = allocate(/obj/effect/suspension_field)
	TEST_ASSERT(excavation_suspended(T), "Pole zawieszenia nie osłania pola")
	dig.dug_depth = dig.item_depth
	dig.reveal(null)
	TEST_ASSERT(QDELETED(boulder), "Głaz nie zniknął po odsłonięciu")
	var/obj/structure/excavation_artifact/replicator/replicator = locate() in T
	TEST_ASSERT(replicator, "Głaz w polu zawieszenia nie wydał dużego artefaktu")
	qdel(replicator)
	qdel(field)

	// Każdy duży artefakt z każdego typu planety da się utworzyć
	var/list/big_types = list()
	for(var/planet_path in typesof(/datum/planet_type))
		var/datum/planet_type/planet_type = new planet_path
		for(var/big_type in planet_type.get_excavation_artifacts())
			big_types |= big_type
	TEST_ASSERT(length(big_types) >= 8, "Za mało dużych artefaktów w głazach: [length(big_types)]")
	for(var/big_type in big_types)
		var/atom/movable/big = new big_type(T)
		TEST_ASSERT(!QDELETED(big), "Nie udało się utworzyć [big_type]")
		qdel(big)

/// Misja Wykopaliska liczy znaleziska z planety celu, a zlecenie przyjmuje skamieliny
/datum/unit_test/aquila_excavation_mission

/datum/unit_test/aquila_excavation_mission/Run()
	var/turf/T = run_loc_floor_bottom_left
	// Planeta celu i inna planeta (wystarczy dowolny obiekt jako odnośnik)
	var/obj/target_planet = allocate(/obj/item/paper)
	var/obj/other_planet = allocate(/obj/item/paper)
	var/obj/item/excavation_fossil/bone/first = allocate(/obj/item/excavation_fossil/bone)
	var/obj/item/excavation_fossil/skull/second = allocate(/obj/item/excavation_fossil/skull)
	var/obj/item/excavation_fossil/shell/foreign = allocate(/obj/item/excavation_fossil/shell)
	excavation_mark_origin(first, target_planet)
	excavation_mark_origin(second, target_planet)
	excavation_mark_origin(foreign, other_planet)
	TEST_ASSERT_EQUAL(excavation_mission_progress(target_planet), 2, "Misja źle liczy skamieliny z planety celu")
	var/obj/structure/excavation_artifact/replicator/big = allocate(/obj/structure/excavation_artifact/replicator)
	excavation_mark_origin(big, target_planet, TRUE)
	TEST_ASSERT(excavation_mission_progress(target_planet) >= 3, "Duży artefakt z głazu nie zalicza misji")

	var/datum/aq_contract/delivery/fossil/contract = new
	contract.setup()
	var/list/shipment = list()
	for(var/i in 1 to contract.amount)
		shipment += new /obj/item/excavation_fossil/bone(T)
	TEST_ASSERT(contract.check_shipment(shipment), "Zlecenie nie przyjęło skamielin")
	TEST_ASSERT(!contract.check_shipment(shipment.Copy(2)), "Zlecenie przyjęło za mało skamielin")
	QDEL_LIST(shipment)
	qdel(contract)

/// Szkielet z czaszki i kości jest kompletny i wart więcej niż jego części
/datum/unit_test/aquila_excavation_skeleton

/datum/unit_test/aquila_excavation_skeleton/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/obj/item/excavation_fossil/skull/skull = allocate(/obj/item/excavation_fossil/skull)
	var/obj/structure/excavation_skeleton/skeleton = new(T, skull)
	TEST_ASSERT_EQUAL(skeleton.species, skull.species, "Szkielet nie przejął gatunku czaszki")
	var/parts_value = skull.fossil_value
	qdel(skull)
	while(!skeleton.is_complete())
		var/obj/item/excavation_fossil/bone/bone = new(T)
		parts_value += bone.fossil_value
		skeleton.add_bone(bone)
	TEST_ASSERT_EQUAL(skeleton.icon_state, "skel", "Kompletny szkielet nie zmienił wyglądu")
	TEST_ASSERT(skeleton.item_price > parts_value, "Kompletny szkielet nie jest wart więcej niż części")
	var/datum/export/excavation/export = new
	TEST_ASSERT(export.applies_to(skeleton, ALL), "Szkieletu nie da się sprzedać")
	// Wycena bez elastyczności (piraci) liczy z init_cost
	TEST_ASSERT_EQUAL(export.get_cost(skeleton, ALL, FALSE), skeleton.item_price, "Wycena szkieletu bez elastyczności jest zła")
	qdel(skeleton)

/// Rekonstruktor: dwie czaszki jednego gatunku dają wymarłe zwierzę, skamieniała roślina daje nasiona
/datum/unit_test/aquila_excavation_reconstructor

/datum/unit_test/aquila_excavation_reconstructor/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/obj/machinery/excavation_reconstructor/reconstructor = allocate(/obj/machinery/excavation_reconstructor)
	for(var/i in 1 to 2)
		var/obj/item/excavation_fossil/skull/horned/skull = new(T)
		skull.species = PREHISTORIC_SAMAK
		reconstructor.add_fossil(skull)
	TEST_ASSERT_EQUAL(reconstructor.genomes[PREHISTORIC_SAMAK], PREHISTORIC_GENOME_FRAGMENTS, "Dwie czaszki nie dały pełnego genomu")
	var/mob/living/basic/prehistoric/samak/samak = reconstructor.reconstruct(PREHISTORIC_SAMAK)
	TEST_ASSERT(istype(samak) && !QDELETED(samak), "Rekonstruktor nie odtworzył samaka ze skamielin")
	TEST_ASSERT(!reconstructor.genomes[PREHISTORIC_SAMAK], "Rekonstruktor nie zużył genomu")
	TEST_ASSERT(isnull(reconstructor.reconstruct(PREHISTORIC_SAMAK)), "Rekonstruktor odtworzył zwierzę bez genomu")
	qdel(samak)

	var/obj/item/excavation_fossil/plant/plant = new(T)
	var/list/before = T.contents.Copy()
	reconstructor.add_fossil(plant)
	var/found_seeds = FALSE
	for(var/atom/movable/thing as anything in T.contents - before)
		if(is_type_in_list(thing, GLOB.prehistoric_seed_types))
			found_seeds = TRUE
		qdel(thing)
	TEST_ASSERT(found_seeds, "Skamieniała roślina nie dała nasion prehistorycznych")

	// Każde wymarłe zwierzę da się utworzyć
	for(var/species in GLOB.prehistoric_animal_types)
		var/animal_type = GLOB.prehistoric_animal_types[species]
		var/mob/living/animal = new animal_type(T)
		TEST_ASSERT(!QDELETED(animal), "Nie udało się utworzyć [animal_type]")
		qdel(animal)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
