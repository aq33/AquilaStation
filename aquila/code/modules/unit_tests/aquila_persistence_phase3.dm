#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); } } while (FALSE)

/datum/unit_test/aquila_persistence_phase3
	var/datum/ship_structure/old_structure
	var/datum/ship_structure/mock_structure
	var/old_non_canon = FALSE
	var/old_ship_enabled = TRUE
	var/test_root
	var/test_ship_dir
	var/turf/test_water_turf
	var/old_water_type
	var/list/cleanup_paths

/datum/unit_test/aquila_persistence_phase3/Destroy()
	if(istype(test_water_turf) && old_water_type)
		for(var/atom/movable/AM in test_water_turf)
			if(!ismob(AM))
				qdel(AM)
		test_water_turf.ChangeTurf(old_water_type)
		test_water_turf = null

	if(istype(mock_structure))
		for(var/turf/T as anything in mock_structure.get_turfs())
			for(var/atom/movable/AM in T)
				if(!ismob(AM) && (!iseffect(AM) || istype(AM, /obj/effect/decal/cleanable)))
					qdel(AM)
		QDEL_NULL(mock_structure)

	if(SSship_structure)
		SSship_structure.structure = old_structure

	GLOB.aquila_card_binders_issued -= "cardcollector:2"
	GLOB.aquila_card_binders_issued -= "quirkcollector:4"
	for(var/ledger_key in GLOB.aquila_card_ledgers.Copy())
		if(findtext(ledger_key, "|cardcollector:") || findtext(ledger_key, "|quirkcollector:"))
			GLOB.aquila_card_ledgers -= ledger_key

	if(islist(cleanup_paths))
		for(var/p in cleanup_paths)
			if(fexists(p))
				fdel(p)

	if(test_ship_dir)
		aquila_persistence_wipe_dir(test_ship_dir)
	if(test_root)
		aquila_persistence_wipe_dir(test_root)

	CONFIG_SET(flag/aquila_persistence_non_canon, old_non_canon)
	CONFIG_SET(flag/aquila_ship_persistence, old_ship_enabled)
	return ..()

/datum/unit_test/aquila_persistence_phase3/Run()
	var/runtimes_before = GLOB.total_runtimes
	cleanup_paths = list()
	test_root = "[AQUILA_PERSISTENCE_ROOT]_unit_test_p3/"
	test_ship_dir = "[AQUILA_PERSISTENCE_SHIP_DIR]__ut_phase3__/"
	aquila_persistence_wipe_dir(test_root)
	aquila_persistence_wipe_dir(test_ship_dir)

	old_non_canon = CONFIG_GET(flag/aquila_persistence_non_canon)
	old_ship_enabled = CONFIG_GET(flag/aquila_ship_persistence)
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)
	CONFIG_SET(flag/aquila_ship_persistence, TRUE)

	var/turf/spot = run_loc_floor_bottom_left
	var/turf/top_spot = locate(min(world.maxx, spot.x + 4), min(world.maxy, spot.y + 4), spot.z)
	old_structure = SSship_structure.structure
	mock_structure = new /datum/ship_structure(list(spot.z), list(spot.x, spot.y, top_spot.x, top_spot.y))
	mock_structure.force_ship_area = TRUE
	SSship_structure.structure = mock_structure

	var/turf/floor_a = locate(spot.x + 1, spot.y + 1, spot.z)
	var/turf/floor_b = locate(spot.x + 2, spot.y + 1, spot.z)
	var/turf/floor_c = locate(spot.x + 1, spot.y + 2, spot.z)
	test_water_turf = locate(spot.x + 3, spot.y + 3, spot.z)
	old_water_type = test_water_turf.type
	test_water_turf.ChangeTurf(/turf/open/water/planet/beach)
	TEST_ASSERT(isfloorturf(floor_a) && isfloorturf(floor_b) && isfloorturf(floor_c), "Test floor turfs should be open floors")

	// --- 1. #16 Trwałe smartfridge, szafy i okazy badawcze ---
	var/datum/aquila_ship_persistence_module/storage/storage_mod = SSaquila_ship_persistence.get_module("storage")
	TEST_ASSERT(istype(storage_mod), "storage module should be registered")

	var/obj/machinery/smartfridge/chemistry/chem_fridge = allocate(/obj/machinery/smartfridge/chemistry, floor_c)
	var/obj/structure/closet/secure_closet/captains/cap_locker = allocate(/obj/structure/closet/secure_closet/captains, floor_c)
	TEST_ASSERT(!chem_fridge.aquila_persist_contents, "Chemistry smartfridge must never persist contents")
	TEST_ASSERT(!cap_locker.aquila_persist_contents, "Captain's locker must never persist contents")

	var/obj/machinery/smartfridge/food/fridge = allocate(/obj/machinery/smartfridge/food, floor_a)
	fridge.aquila_go_missing_chance = 0
	fridge.aquila_max_storage = 2
	for(var/i in 1 to 3)
		var/obj/item/food/grown/onion/onion = new(floor_a)
		fridge.load(onion)

	var/mob/living/carbon/human/researcher = allocate(/mob/living/carbon/human, floor_b)
	researcher.real_name = "Dr Badacz"
	researcher.name = researcher.real_name

	var/obj/structure/closet/aquila_persistent/specimens/spec_closet = new(floor_b)
	spec_closet.aquila_go_missing_chance = 0
	var/obj/item/aquila_specimen/jar = new(spec_closet)
	var/obj/item/fish/perch_sample = allocate(/obj/item/fish, floor_b)
	perch_sample.name = "okoń badawczy"
	TEST_ASSERT(jar.catalog_from_item(perch_sample, researcher), "Specimen jar should catalog item sample")
	jar.specimen_notes = "Próbka z planety wodnej"
	var/obj/item/gun/energy/laser/blocked_gun = new(spec_closet)
	// Wpis zapisuje typ, więc stos musi pamiętać ilość, a zużyte rzeczy nie mogą wracać pełne
	var/obj/item/stack/sheet/iron/fifty/one_sheet = new(spec_closet)
	one_sheet.use(49)
	var/obj/item/reagent_containers/food/drinks/bottle/vodka/empty_vodka = new(spec_closet)
	empty_vodka.reagents.clear_reagents()
	var/obj/item/stock_parts/cell/high/drained_cell = new(spec_closet)
	drained_cell.charge = 0
	new /obj/item/stock_parts/cell/high(spec_closet)
	TEST_ASSERT(!aquila_is_storage_item_allowed(blocked_gun), "Combat weapon must be rejected by storage persistence")

	TEST_ASSERT(storage_mod.save_to_dir(test_ship_dir), "Storage save_to_dir should succeed")
	for(var/obj/item/old_item in fridge.contents)
		if(!(old_item in fridge.component_parts))
			qdel(old_item)
	qdel(spec_closet)
	// Skrzynia postawiona na polu zniszczonej trwałej szafy nie może zablokować jej powrotu
	allocate(/obj/structure/closet/crate, floor_b)

	// Nowy okręt (struktura bez wczytanego zapisu): szafki i lodówki zaczynają puste
	mock_structure.rounds = 0
	TEST_ASSERT(storage_mod.load_from_dir(test_ship_dir), "Storage load on a new ship should succeed")
	for(var/obj/item/I in fridge.contents)
		TEST_ASSERT(I in fridge.component_parts, "A new ship must not restore smartfridge contents")
	TEST_ASSERT(!(locate(/obj/structure/closet/aquila_persistent) in floor_b), "A new ship must not respawn persistent closets")

	// Okręt zachowany między rundami: zawartość wraca
	mock_structure.rounds = 1
	TEST_ASSERT(storage_mod.load_from_dir(test_ship_dir), "Storage load_from_dir should succeed")
	var/fridge_loaded = 0
	for(var/obj/item/I in fridge.contents)
		if(!(I in fridge.component_parts))
			fridge_loaded++
	TEST_ASSERT_EQUAL(fridge_loaded, 2, "Smartfridge load should respect aquila_max_storage = 2")

	var/obj/structure/closet/aquila_persistent/specimens/restored_closet = locate() in floor_b
	TEST_ASSERT(istype(restored_closet), "Dedicated persistent specimen closet should respawn on missing")
	var/obj/item/aquila_specimen/restored_jar = locate() in restored_closet.contents
	TEST_ASSERT(istype(restored_jar), "Cataloged specimen should be restored in specimen closet")
	TEST_ASSERT_EQUAL(restored_jar.specimen_title, "okoń badawczy", "Specimen should retain title")
	TEST_ASSERT_EQUAL(restored_jar.specimen_category, "Biologia morska", "Fish sample should be categorized under Biologia morska")
	TEST_ASSERT_EQUAL(restored_jar.specimen_notes, "Próbka z planety wodnej", "Specimen should retain research notes")
	TEST_ASSERT_EQUAL(restored_jar.cataloger_name, "Dr Badacz", "Specimen should retain cataloger name")
	TEST_ASSERT(!(locate(/obj/item/gun/energy/laser) in restored_closet.contents), "Blocked weapon must not be restored in closet")
	var/obj/item/stack/sheet/iron/restored_sheets = locate() in restored_closet.contents
	TEST_ASSERT(istype(restored_sheets), "Iron sheets should be restored in closet")
	TEST_ASSERT_EQUAL(restored_sheets.amount, 1, "A stack must come back with its saved amount, not the default 50")
	TEST_ASSERT(!(locate(/obj/item/reagent_containers/food/drinks/bottle/vodka) in restored_closet.contents), "An empty bottle must not come back full")
	var/restored_cells = 0
	for(var/obj/item/stock_parts/cell/high/restored_cell in restored_closet.contents)
		restored_cells++
		TEST_ASSERT_EQUAL(restored_cell.charge, restored_cell.maxcharge, "Only the full cell should be restored")
	TEST_ASSERT_EQUAL(restored_cells, 1, "A drained cell must not come back charged")

	// Sprawdzenie go_missing_chance = 100
	fridge.aquila_go_missing_chance = 100
	qdel(restored_closet)
	TEST_ASSERT(storage_mod.save_to_dir(test_ship_dir), "Storage save with go_missing_chance=100 should succeed")
	for(var/obj/item/old_item in fridge.contents)
		if(!(old_item in fridge.component_parts))
			qdel(old_item)
	TEST_ASSERT(storage_mod.load_from_dir(test_ship_dir), "Storage load after 100% loss should succeed")
	var/fridge_after_loss = 0
	for(var/obj/item/I in fridge.contents)
		if(!(I in fridge.component_parts))
			fridge_after_loss++
	TEST_ASSERT_EQUAL(fridge_after_loss, 0, "100% go_missing_chance should drop all fridge items")
	qdel(fridge)

	// --- 2. #12 Wiadomości i drobiazgi w butelkach na morzu ---
	var/test_bottles_file = "[test_root]message_bottles.json"
	var/mob/living/carbon/human/angler = allocate(/mob/living/carbon/human, floor_a)
	angler.real_name = "Kapitan Oceanu"
	angler.name = angler.real_name

	var/obj/item/message_bottle/bottle = new(floor_a)
	var/obj/item/paper/msg_paper = new(bottle)
	msg_paper.add_raw_text("Pozdrowienia z oceanu")
	msg_paper.update_appearance()
	bottle.stored_items += msg_paper
	var/obj/item/holochip/msg_chip = new(bottle, 500)
	bottle.stored_items += msg_chip
	bottle.attack_self(angler)
	TEST_ASSERT(bottle.sealed, "Bottle with contents should seal on attack_self")
	TEST_ASSERT(bottle.launch_into_water(test_water_turf, angler, test_bottles_file), "Launching bottle into water turf should succeed")
	TEST_ASSERT(QDELETED(bottle), "Launched bottle item should be deleted after queuing")
	TEST_ASSERT_EQUAL(aquila_message_bottles_count(test_bottles_file), 1, "Bottle DB should contain 1 bottle after launch")

	var/obj/item/message_bottle/fished = aquila_message_bottles_spawn_fished(floor_a, angler, test_bottles_file)
	TEST_ASSERT(istype(fished), "Fished bottle should spawn from DB")
	TEST_ASSERT_EQUAL(aquila_message_bottles_count(test_bottles_file), 0, "Fishing a bottle must remove it atomically (one-shot)")
	var/list/bottles_on_disk = aquila_persistence_read_json(test_bottles_file, 1)
	TEST_ASSERT(islist(bottles_on_disk) && !length(bottles_on_disk["bottles"]), "Cached bottle count must match the file")
	fished.attack_self(angler)
	var/obj/item/paper/fished_paper = locate() in (angler.contents + floor_a.contents)
	var/obj/item/holochip/fished_chip = locate() in (angler.contents + floor_a.contents)
	TEST_ASSERT(istype(fished_paper) && findtext(fished_paper.get_raw_text(), "Pozdrowienia z oceanu"), "Fished bottle should restore written letter")
	TEST_ASSERT(istype(fished_chip) && fished_chip.credits == 250, "Fished holochip should be capped at 250 credits")
	qdel(fished)
	qdel(fished_paper)
	qdel(fished_chip)

	// Zbieranie 0,2% luźnych zapisanych kartek (w teście szansa 100%)
	var/obj/item/paper/stray_written = allocate(/obj/item/paper, floor_c)
	stray_written.add_raw_text("Zagubiona notatka badawcza")
	stray_written.update_appearance()
	allocate(/obj/item/paper, floor_c) // pusta kartka nie powinna trafić do morza
	TEST_ASSERT_EQUAL(aquila_message_bottles_collect_stray(100, test_bottles_file), 1, "Stray collector should archive only written loose paper")
	TEST_ASSERT_EQUAL(aquila_message_bottles_count(test_bottles_file), 1, "Bottle DB should hold 1 stray paper entry")

	// Globalny magazyn butelek przetrwa wipe_all_ships()
	var/old_active_dir = SSaquila_ship_persistence.active_ship_dir
	var/old_skip_save = SSaquila_ship_persistence.skip_save
	TEST_ASSERT(aquila_persistence_write_json("[test_ship_dir]marker.json", list("ok" = TRUE), 1), "Marker write should succeed")
	SSaquila_ship_persistence.wipe_ship("__ut_phase3__", "phase3_isolation_test")
	TEST_ASSERT(!fexists("[test_ship_dir]marker.json"), "wipe_ship should remove ship dir")
	TEST_ASSERT(fexists(test_bottles_file), "Ship wipe must not remove global message bottles DB")
	SSaquila_ship_persistence.active_ship_dir = old_active_dir
	SSaquila_ship_persistence.skip_save = old_skip_save

	// --- 3. #25 Kolekcjonerskie karty + Quirk (BEZ utraty po śmierci, BEZ pAI/Custom Items) ---
	var/test_cards_file = "[test_root]character_cards.json"
	var/mob/living/carbon/human/collector = allocate(/mob/living/carbon/human, floor_a)
	collector.real_name = "Zbieracz"
	collector.name = collector.real_name
	collector.aquila_persistence_ckey = "cardcollector"
	collector.aquila_persistence_slot = 2

	TEST_ASSERT_EQUAL(length(GLOB.aquila_cards_by_rarity["Rzadka"]), 8, "Rarity index must contain 8 Rare cards")
	TEST_ASSERT_EQUAL(length(GLOB.aquila_cards_by_rarity["Legendarna"]), 2, "Rarity index must contain 2 Legendary cards")

	var/obj/item/aquila_card_pack/pack = new(floor_a)
	var/list/opened = pack.open_pack(collector, floor_a)
	TEST_ASSERT_EQUAL(length(opened), 3, "Booster pack should dispense 3 cards")
	var/obj/item/aquila_trading_card/first_card = opened[1]
	var/first_rarity = GLOB.aquila_trading_card_catalog[first_card.card_id]["rarity"]
	TEST_ASSERT(first_rarity in list("Rzadka", "Epicka", "Legendarna"), "First card in booster pack must be Rare or higher")

	var/obj/item/aquila_card_binder/binder = allocate(/obj/item/aquila_card_binder, floor_a)
	binder.fallback_file_override = test_cards_file
	TEST_ASSERT(binder.bind_owner("cardcollector", 2, "Zbieracz", TRUE), "Binder should bind to owner")
	TEST_ASSERT(binder.insert_card(opened[1], collector), "Owner should insert card 1")
	TEST_ASSERT(binder.insert_card(opened[2], collector), "Owner should insert card 2")
	TEST_ASSERT(QDELETED(opened[1]) && QDELETED(opened[2]), "Inserted physical cards should be consumed on sync")
	qdel(opened[3])

	var/list/persisted_cards = aquila_cards_load_for_slot("cardcollector", 2, test_cards_file)
	TEST_ASSERT(length(persisted_cards) >= 1, "Cards should persist immediately in JSON/SQL store")

	// Śmierć postaci NIE kasuje talii!
	collector.death()
	TEST_ASSERT_EQUAL(collector.stat, DEAD, "Collector mob should be dead")
	var/mob/living/carbon/human/collector_next = allocate(/mob/living/carbon/human, floor_a)
	collector_next.real_name = "Zbieracz"
	collector_next.aquila_persistence_ckey = "cardcollector"
	collector_next.aquila_persistence_slot = 2
	var/obj/item/aquila_card_binder/reloaded_binder = allocate(/obj/item/aquila_card_binder, floor_a)
	reloaded_binder.fallback_file_override = test_cards_file
	TEST_ASSERT(reloaded_binder.bind_owner("cardcollector", 2, "Zbieracz", TRUE), "Next shift binder should bind")
	TEST_ASSERT_EQUAL(reloaded_binder.get_total_count(), 2, "Card deck must survive character death across shifts")

	// Obcy gracz nie może wyjmować kart, właściciel wyjmuje 1 i zapis maleje
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human, floor_a)
	thief.aquila_persistence_ckey = "zlodziej"
	var/first_key
	for(var/k in reloaded_binder.card_ledger)
		first_key = k
		break
	TEST_ASSERT(isnull(reloaded_binder.withdraw_card(first_key, thief, floor_a)), "Non-owner must not withdraw cards from binder")
	var/obj/item/aquila_trading_card/withdrawn = reloaded_binder.withdraw_card(first_key, collector_next, floor_a)
	TEST_ASSERT(istype(withdrawn), "Owner should withdraw card from binder")
	qdel(withdrawn)
	TEST_ASSERT_EQUAL(reloaded_binder.get_total_count(), 1, "Binder count should decrement after withdrawal")

	var/obj/item/aquila_card_binder/sync_check = allocate(/obj/item/aquila_card_binder, floor_a)
	sync_check.fallback_file_override = test_cards_file
	sync_check.bind_owner("cardcollector", 2, "Zbieracz", TRUE)
	TEST_ASSERT_EQUAL(sync_check.get_total_count(), 1, "Withdrawal should sync immediately to prevent card duplication")

	// Kulka z pluszakiem: losowy pluszak z puli, pluszak trafia do kolekcji i wraca w następnej zmianie
	TEST_ASSERT(length(GLOB.aquila_plush_catalog) > 10, "Plush pool should contain the plushies of the game")
	TEST_ASSERT(!(aquila_plush_collection_id(/obj/item/toy/plush/carpplushie/dehy_carp) in GLOB.aquila_plush_catalog), "Dehydrated carp must not be in the plush pool")
	TEST_ASSERT(!(aquila_plush_collection_id(/obj/item/toy/plush/narplush) in GLOB.aquila_plush_catalog), "Cult invoker Nar'Sie plush must not be in the plush pool")
	TEST_ASSERT(!(aquila_plush_collection_id(/obj/item/toy/plush/random) in GLOB.aquila_plush_catalog), "Random plush spawner must not be in the plush pool")
	for(var/plush_id in GLOB.aquila_plush_catalog)
		TEST_ASSERT(length(plush_id) <= 64, "Plush id [plush_id] must fit the card_id column")
	var/obj/item/aquila_plush_capsule/capsule = new(floor_a)
	var/obj/item/toy/plush/prize = capsule.open_capsule(collector_next)
	TEST_ASSERT(istype(prize), "Capsule should dispense a plushie")
	TEST_ASSERT(QDELETED(capsule), "Opened capsule should be consumed")
	TEST_ASSERT(aquila_plush_collection_id(prize.type) in GLOB.aquila_plush_catalog, "Capsule plushie must come from the plush pool")
	var/prize_type = prize.type
	TEST_ASSERT(sync_check.insert_plush(prize, collector_next), "Owner should store a plushie in the binder")
	TEST_ASSERT(QDELETED(prize), "Stored plushie should be consumed")
	var/obj/item/toy/plush/stuffed = allocate(/obj/item/toy/plush/lizardplushie, floor_a)
	stuffed.grenade = allocate(/obj/item/grenade/smokebomb, stuffed)
	TEST_ASSERT(!sync_check.insert_plush(stuffed, collector_next), "A plushie hiding a grenade must not be stored")
	var/obj/item/toy/plush/narplush/cult_plush = allocate(/obj/item/toy/plush/narplush, floor_a)
	TEST_ASSERT(!sync_check.insert_plush(cult_plush, collector_next), "A plushie outside the pool must not be stored")

	var/obj/item/aquila_card_binder/plush_reload = allocate(/obj/item/aquila_card_binder, floor_a)
	plush_reload.fallback_file_override = test_cards_file
	plush_reload.bind_owner("cardcollector", 2, "Zbieracz", TRUE)
	var/plush_key = "[aquila_plush_collection_id(prize_type)]|0"
	TEST_ASSERT_EQUAL(plush_reload.card_ledger[plush_key], 1, "Stored plushie should be loaded next shift")
	var/obj/item/toy/plush/plush_back = plush_reload.withdraw_card(plush_key, collector_next, floor_a)
	TEST_ASSERT(istype(plush_back, prize_type), "Withdrawing should give back the same plushie type")
	qdel(plush_back)
	TEST_ASSERT_EQUAL(plush_reload.get_total_count(), 1, "Only the card should remain after withdrawing the plushie")

	// Dwa klasery jednej postaci dzielą kolekcję: karta wyjęta z jednego znika też z drugiego
	var/obj/item/aquila_card_binder/twin_a = allocate(/obj/item/aquila_card_binder, floor_a)
	twin_a.fallback_file_override = test_cards_file
	twin_a.bind_owner("cardcollector", 2, "Zbieracz", TRUE)
	var/obj/item/aquila_card_binder/twin_b = allocate(/obj/item/aquila_card_binder, floor_a)
	twin_b.fallback_file_override = test_cards_file
	twin_b.bind_owner("cardcollector", 2, "Zbieracz", TRUE)
	var/twin_key
	for(var/k in twin_a.card_ledger)
		twin_key = k
		break
	var/obj/item/twin_card = twin_a.withdraw_card(twin_key, collector_next, floor_a)
	TEST_ASSERT(istype(twin_card), "Owner should withdraw the last card from the first binder")
	qdel(twin_card)
	TEST_ASSERT(isnull(twin_b.withdraw_card(twin_key, collector_next, floor_a)), "The second binder must not give out a card already taken from the first one")
	TEST_ASSERT_EQUAL(length(aquila_cards_load_for_slot("cardcollector", 2, test_cards_file)), 0, "Saved collection should be empty after withdrawing the last card")

	// Nieczytelny plik kolekcji: klaser nic nie przyjmuje, żeby nie zastąpić zapisu pustym rejestrem
	var/broken_cards_file = "[test_root]character_cards_future.json"
	TEST_ASSERT(aquila_persistence_write_json(broken_cards_file, list("brokencollector:1" = list()), 2), "Writing a version 2 cards file should succeed")
	TEST_ASSERT(isnull(aquila_cards_load_for_slot("brokencollector", 1, broken_cards_file)), "A failed cards read must differ from an empty collection")
	var/obj/item/aquila_card_binder/broken_binder = allocate(/obj/item/aquila_card_binder, floor_a)
	broken_binder.fallback_file_override = broken_cards_file
	TEST_ASSERT(!broken_binder.bind_owner("brokencollector", 1, "Pechowiec", TRUE), "Binding should report a failed collection read")
	TEST_ASSERT(broken_binder.ledger_load_failed && !broken_binder.ledger_ready(null), "A binder with an unreadable collection must refuse changes")
	TEST_ASSERT(islist(aquila_persistence_read_json(broken_cards_file, 2)), "The unreadable cards file must stay untouched")

	// Quirk Kolekcjoner Kart: obecny w SSquirks, ma ikonę, koszt 0, wydaje klaser najwyżej raz na (ckey, slot)
	var/datum/quirk/card_collector/quirk_type = SSquirks.quirks["Kolekcjoner Kart"]
	TEST_ASSERT_EQUAL(quirk_type, /datum/quirk/card_collector, "Kolekcjoner Kart quirk should be registered in SSquirks")
	TEST_ASSERT(initial(quirk_type.icon), "Kolekcjoner Kart quirk must have an icon for preferences UI")
	TEST_ASSERT_EQUAL(initial(quirk_type.value), 0, "Kolekcjoner Kart quirk cost should be 0")

	var/mob/living/carbon/human/quirk_guy = allocate(/mob/living/carbon/human, floor_b)
	quirk_guy.real_name = "Quirk Collector"
	quirk_guy.aquila_persistence_ckey = "quirkcollector"
	quirk_guy.aquila_persistence_slot = 4
	var/datum/quirk/card_collector/q_inst = new /datum/quirk/card_collector(quirk_guy, FALSE)
	q_inst.fallback_file_override = test_cards_file
	q_inst.on_spawn()
	var/obj/item/aquila_card_binder/issued_1 = locate() in (quirk_guy.get_contents() + floor_b.contents)
	TEST_ASSERT(istype(issued_1) && issued_1.owner_ckey == "quirkcollector", "Quirk should spawn owner-bound binder")
	qdel(issued_1)
	var/datum/quirk/card_collector/q_dup = new /datum/quirk/card_collector(quirk_guy, FALSE)
	q_dup.fallback_file_override = test_cards_file
	q_dup.on_spawn()
	TEST_ASSERT(!(locate(/obj/item/aquila_card_binder) in (quirk_guy.get_contents() + floor_b.contents)), "Duplicate binder must not be issued twice in same round for same (ckey, slot)")
	qdel(q_inst)
	qdel(q_dup)

	TEST_ASSERT_EQUAL(GLOB.total_runtimes, runtimes_before, "aquila_persistence_phase3 caused runtime errors")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
