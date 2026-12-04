// Makra z upstreamu są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc test modularny ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); } } while (FALSE)

/// Mecenat obrazów: wpłata ponad minimum, prowizja bibliotekarza, ramy od progów i nastrój z wyceny
/datum/unit_test/aquila_curator_patronage
	var/datum/bank_account/patron_account
	var/datum/bank_account/curator_account
	var/old_non_canon = FALSE

/datum/unit_test/aquila_curator_patronage/Destroy()
	QDEL_NULL(patron_account)
	QDEL_NULL(curator_account)
	CONFIG_SET(flag/aquila_persistence_non_canon, old_non_canon)
	if(fexists("data/paintings/temp_painting.png"))
		fdel("data/paintings/temp_painting.png")
	if(islist(SSpersistence.paintings))
		SSpersistence.paintings -= "ut_curator_gallery"
	if(fexists("data/paintings/ut_curator_gallery/"))
		aquila_persistence_wipe_dir("data/paintings/ut_curator_gallery/")
	return ..()

/datum/unit_test/aquila_curator_patronage/Run()
	// Bez zapisu archiwum galerii: patronat działa, ale nie rusza plików serwera
	old_non_canon = CONFIG_GET(flag/aquila_persistence_non_canon)
	CONFIG_SET(flag/aquila_persistence_non_canon, TRUE)

	var/mob/living/carbon/human/patron = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	patron.mind_initialize()
	var/obj/item/canvas/art = allocate(/obj/item/canvas, run_loc_floor_bottom_left)
	art.grid[1][1] = "#ffaa00"
	art.used = TRUE
	art.painting_name = "Bitwa pod Grunwaldem"
	art.finalized = TRUE
	art.generate_proper_overlay()
	var/obj/structure/sign/painting/frame = allocate(/obj/structure/sign/painting, run_loc_floor_bottom_left)
	frame.persistence_id = "ut_curator_gallery"
	frame.frame_canvas(patron, art)

	patron_account = new("Mecenas Test", SSjob.GetJob(JOB_NAME_ASSISTANT))
	patron_account.account_balance = 1000
	curator_account = new("Bibliotekarz Test", SSjob.GetJob(JOB_NAME_CURATOR))
	var/curator_count = 0
	for(var/datum/bank_account/account as anything in SSeconomy.bank_accounts)
		if(istype(account.account_job, /datum/job/curator))
			curator_count++
	var/obj/item/card/id/card = allocate(/obj/item/card/id, run_loc_floor_bottom_left)
	card.registered_name = "Hrabia Mecenas"
	card.registered_account = patron_account

	TEST_ASSERT(frame.try_patronage(card, patron, 400), "Patronat z wpłatą ponad minimum powinien się udać")
	TEST_ASSERT_EQUAL(patron_account.account_balance, 600, "Mecenas płaci zadeklarowaną kwotę, nie minimum")
	TEST_ASSERT_EQUAL(art.valuation, 400, "Wycena obrazu to wpłata mecenasa")
	TEST_ASSERT_EQUAL(curator_account.account_balance, round(400 * 0.225 / curator_count), "Bibliotekarz dostaje 22,5% wpłaty")
	TEST_ASSERT_EQUAL(frame.patronage_art_value, OK_ART, "Obraz z wyceną 400 kr daje nastrój jak przeciętne dzieło")
	TEST_ASSERT(art.last_patron?.resolve() == patron.mind, "Ostatni mecenas to ten, kto zapłacił")
	TEST_ASSERT(frame.can_select_frame(patron), "Mecenas może zmienić ramę")

	var/list/frames = get_available_painting_frames(art.valuation)
	TEST_ASSERT(("bronze" in frames) && !("silver" in frames), "Przy 400 kr dostępne są ramy do brązowej, bez srebrnej")

	art.aquila_frame_style = "bronze"
	frame.update_painting_stuff()
	var/found_fancy = FALSE
	for(var/mutable_appearance/overlay in frame.update_overlays())
		if(overlay.icon == 'aquila/icons/obj/art_frames.dmi' && overlay.icon_state == "[art.icon_state]frame_bronze")
			found_fancy = TRUE
	TEST_ASSERT(found_fancy, "Wybrana rama brązowa powinna zastąpić zwykłą ramę obrazu")

	// Wpłata poniżej minimum nie przechodzi, a własny bibliotekarz nie dostaje prowizji od siebie
	var/min_cost = frame.get_patronage_cost()
	TEST_ASSERT(frame.try_patronage(card, patron, 100), "Wpłata poniżej minimum podnosi się do minimum")
	TEST_ASSERT_EQUAL(art.valuation, min_cost, "Za mała wpłata kosztuje tyle, ile minimum")
	card.registered_account = curator_account
	curator_account.account_balance = 5000
	var/curator_balance = curator_account.account_balance
	var/cost = frame.get_patronage_cost()
	TEST_ASSERT(frame.try_patronage(card, patron), "Bibliotekarz też może zostać mecenasem")
	TEST_ASSERT_EQUAL(curator_account.account_balance, curator_balance - cost, "Bibliotekarz nie dostaje prowizji od własnej wpłaty")
	card.registered_account = null

	// Kopia obrazu, której patronat przejęła inna kopia, nie nadpisuje w archiwum ramy nowego mecenasa
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)
	if(!islist(SSpersistence.paintings))
		SSpersistence.paintings = list()
	var/art_md5 = md5(lowertext(art.get_data_string()))
	SSpersistence.paintings["ut_curator_gallery"] = list(list("md5" = art_md5, "title" = art.painting_name, "valuation" = art.valuation + 1000, "patron_ckey" = "nowy_mecenas", "patron_name" = "Nowy Mecenas", "frame_style" = "gold"))
	art.aquila_frame_style = "bronze"
	art.aquila_frame_chosen = TRUE
	frame.save_persistent()
	var/list/saved_entry = SSpersistence.paintings["ut_curator_gallery"][1]
	TEST_ASSERT_EQUAL(saved_entry["frame_style"], "gold", "Rama nowego mecenasa zostaje w archiwum")
	TEST_ASSERT_EQUAL(art.aquila_frame_style, "gold", "Kopia przejmuje ramę nowego mecenasa")
	TEST_ASSERT(!art.aquila_frame_chosen, "Kopia bez patronatu nie zapisuje już swojej ramy")
	TEST_ASSERT(!frame.can_select_frame(patron), "Poprzedni mecenas nie zmienia już ramy")

/// Rzeźba: cel, odsłanianie bloku i gotowy posąg z wyglądem celu w kolorze bloku
/datum/unit_test/aquila_curator_sculpting

/datum/unit_test/aquila_curator_sculpting/Run()
	var/mob/living/carbon/human/sculptor = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/toy/plush/carpplushie/model = allocate(/obj/item/toy/plush/carpplushie, run_loc_floor_bottom_left)
	var/obj/structure/statue/carving_block/gold/block = allocate(/obj/structure/statue/carving_block/gold, run_loc_floor_bottom_left)

	block.set_target(block, sculptor)
	TEST_ASSERT(isnull(block.current_target), "Blok nie może rzeźbić sam siebie")
	// Rozebrany blok nie zostaje w dłucie, które go tylko wybrało
	var/obj/structure/statue/carving_block/scrap_block = allocate(/obj/structure/statue/carving_block, run_loc_floor_bottom_left)
	var/obj/item/chisel/picking_chisel = allocate(/obj/item/chisel, run_loc_floor_bottom_left)
	picking_chisel.set_block(scrap_block, sculptor, silent = TRUE)
	qdel(scrap_block)
	TEST_ASSERT(isnull(picking_chisel.prepared_block), "Dłuto puszcza usunięty blok")
	TEST_ASSERT(isnull(picking_chisel.tracked_user), "Dłuto przestaje śledzić rzeźbiarza po usunięciu bloku")
	block.set_target(model, sculptor)
	TEST_ASSERT(block.current_target, "Pluszak na podłodze nadaje się na wzór")
	var/obj/item/chisel/other_chisel = allocate(/obj/item/chisel, run_loc_floor_bottom_left)
	other_chisel.prepared_block = block
	block.active_chisel = allocate(/obj/item/chisel, run_loc_floor_bottom_left)
	var/mutable_appearance/chosen_target = block.current_target
	block.set_target(sculptor, sculptor)
	TEST_ASSERT_EQUAL(block.current_target, chosen_target, "Gdy ktoś rzeźbi, inne dłuto nie zmienia wzoru")
	other_chisel.stop_sculpting(silent = TRUE)
	TEST_ASSERT_EQUAL(block.current_target, chosen_target, "Przerwanie cudzego dłuta nie czyści wzoru")
	block.active_chisel = null
	block.set_completion(0.5)
	TEST_ASSERT(block.target_appearance_with_filters, "W połowie pracy z bloku wyłania się wzór")
	TEST_ASSERT(block.get_filter("partial_uncover"), "Połowa bloku jest odsłonięta maską")

	var/turf/block_turf = get_turf(block)
	var/obj/structure/statue/custom/statue = block.create_statue()
	TEST_ASSERT(istype(statue), "Gotowy blok zamienia się w posąg")
	TEST_ASSERT(QDELETED(block), "Blok znika po wyrzeźbieniu")
	TEST_ASSERT_EQUAL(get_turf(statue), block_turf, "Posąg stoi tam, gdzie blok")
	TEST_ASSERT(statue.content_ma, "Posąg ma wygląd wzoru")
	TEST_ASSERT_EQUAL(statue.color, "#e8b33a", "Posąg ze złotego bloku jest złoty")
	TEST_ASSERT_EQUAL(statue.material_drop_type, /obj/item/stack/sheet/mineral/gold, "Rozebrany posąg oddaje złoto")
	TEST_ASSERT(findtext(statue.name, model.name), "Nazwa posągu mówi, kogo przedstawia")
	qdel(statue)

	// Blok i tabliczka są w menu arkuszy
	add_curator_stack_recipes()
	var/found_block = FALSE
	for(var/datum/stack_recipe/recipe in GLOB.sandstone_recipes)
		if(recipe.result_type == /obj/structure/statue/carving_block)
			found_block = TRUE
	TEST_ASSERT(found_block, "Blok do rzeźbienia jest w przepisach piaskowca")
	var/found_mount = FALSE
	for(var/datum/stack_recipe/recipe in GLOB.wood_recipes)
		if(recipe.result_type == /obj/item/wallframe/trophy_mount)
			found_mount = TRUE
	TEST_ASSERT(found_mount, "Tabliczka na trofea jest w przepisach drewna")

/// Tabliczka na trofea: eksponat wisi w miejscu kliknięcia, schodzi ręką, spada przy oderwaniu
/datum/unit_test/aquila_curator_trophy_mount

/datum/unit_test/aquila_curator_trophy_mount/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/structure/trophy_mount/mount = allocate(/obj/structure/trophy_mount, run_loc_floor_bottom_left)
	var/obj/item/kitchen/knife/knife = allocate(/obj/item/kitchen/knife, run_loc_floor_bottom_left)

	user.put_in_active_hand(knife)
	mount.attackby(knife, user, "icon-x=20;icon-y=8")
	TEST_ASSERT_EQUAL(mount.held_item, knife, "Nóż wisi na tabliczce")
	TEST_ASSERT_EQUAL(knife.loc, mount, "Nóż jest w tabliczce")
	TEST_ASSERT_EQUAL(mount.trophy_offset_x, 4, "Eksponat wisi w poziomie tam, gdzie kliknięto")
	TEST_ASSERT_EQUAL(mount.trophy_offset_y, -8, "Eksponat wisi w pionie tam, gdzie kliknięto")
	TEST_ASSERT(!knife.pixel_x && !knife.pixel_y, "Sam przedmiot nie jest przesunięty, przesuwa się tylko nakładka")
	TEST_ASSERT(findtext(mount.name, knife.name), "Nazwa tabliczki mówi, co na niej wisi")

	mount.attack_hand(user)
	TEST_ASSERT(user.is_holding(knife), "Pusta ręka zdejmuje eksponat")
	TEST_ASSERT(isnull(mount.held_item), "Po zdjęciu tabliczka jest pusta")

	TEST_ASSERT(user.transferItemToLoc(knife, mount), "Nóż wraca na tabliczkę")
	mount.mount_item(knife, list())
	var/turf/mount_turf = get_turf(mount)
	qdel(mount)
	TEST_ASSERT_EQUAL(knife.loc, mount_turf, "Zniszczona tabliczka zrzuca eksponat na podłogę")

/// Manuskrypt: zapis zawodu, zlecenie Dowództwa i przerwa po pisaniu
/datum/unit_test/aquila_curator_manuscript

/datum/unit_test/aquila_curator_manuscript/Run()
	var/list/valid_jobs = manuscript_valid_jobs()
	TEST_ASSERT(length(valid_jobs), "Są zawody, o których da się napisać manuskrypt")
	TEST_ASSERT(!(JOB_NAME_AI in valid_jobs) && !(JOB_NAME_CYBORG in valid_jobs), "Bez manuskryptów SI i cyborga")

	var/datum/bounty/manuscript/bounty = new
	TEST_ASSERT(bounty.bounty_job in valid_jobs, "Zlecenie zamawia zawód z listy")
	if(JOB_NAME_CAPTAIN in valid_jobs)
		bounty.bounty_job = JOB_NAME_CAPTAIN
		bounty.assign_bounty_job()
		TEST_ASSERT_EQUAL(bounty.reward, 8800, "Manuskrypt kapitana kosztuje 4000 × (1 + 1 za dowództwo + 0,2)")
		bounty.mark_high_priority()
		bounty.assign_bounty_job()
		TEST_ASSERT_EQUAL(bounty.reward, 17600, "Wysoki priorytet podwaja nagrodę także po ponownym przeliczeniu")
		bounty.high_priority = FALSE

	var/obj/item/book/manuscript/book = allocate(/obj/item/book/manuscript, run_loc_floor_bottom_left)
	TEST_ASSERT(!bounty.applies_to(book), "Pusty manuskrypt nie spełnia zlecenia")
	var/other_job
	for(var/job_title in valid_jobs)
		if(job_title != bounty.bounty_job)
			other_job = job_title
			break
	if(other_job)
		var/obj/item/book/manuscript/wrong_book = allocate(/obj/item/book/manuscript, run_loc_floor_bottom_left)
		wrong_book.write_job(other_job)
		TEST_ASSERT(!bounty.applies_to(wrong_book), "Manuskrypt innego zawodu nie spełnia zlecenia")
	book.write_job(bounty.bounty_job)
	TEST_ASSERT_EQUAL(book.booked_job, bounty.bounty_job, "Manuskrypt pamięta opisany zawód")
	TEST_ASSERT(bounty.applies_to(book), "Manuskrypt zamówionego zawodu spełnia zlecenie")
	TEST_ASSERT(!bounty.can_claim(), "Przed wysyłką nagrody nie ma")
	bounty.ship(book)
	TEST_ASSERT(bounty.shipped && bounty.can_claim(), "Po wysyłce można odebrać nagrodę")
	TEST_ASSERT(!bounty.applies_to(book), "Drugi manuskrypt na to samo zlecenie nie przechodzi")
	TEST_ASSERT(!bounty.compatible_with(new /datum/bounty/manuscript), "Na liście jest najwyżej jedno zlecenie manuskryptu")

	var/mob/living/carbon/human/writer = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	writer.mind_initialize()
	TEST_ASSERT(!book.on_writing_cooldown(writer.mind, writer), "Bez pisania nie ma przerwy")
	book.writing_cooldown_list[REF(writer.mind)] = world.time + 1 MINUTES
	TEST_ASSERT(book.on_writing_cooldown(writer.mind, writer), "Po napisaniu manuskryptu trzeba odpocząć")
	book.writing_cooldown_list -= REF(writer.mind)

/// Kamera nasobna nadaje z szyi, a kamera reporterska tylko z ręki
/datum/unit_test/aquila_curator_bodycam

/datum/unit_test/aquila_curator_bodycam/Run()
	var/mob/living/carbon/human/reporter = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/broadcast_camera/bodycam/bodycam = allocate(/obj/item/broadcast_camera/bodycam, run_loc_floor_bottom_left)
	var/obj/item/broadcast_camera/big_camera = allocate(/obj/item/broadcast_camera, run_loc_floor_bottom_left)

	TEST_ASSERT(reporter.equip_to_slot_if_possible(bodycam, ITEM_SLOT_NECK, disable_warning = TRUE), "Kamerę nasobną zakłada się na szyję")
	TEST_ASSERT(bodycam.in_broadcast_slot(reporter), "Kamera na szyi nadaje")
	bodycam.on_activating(reporter)
	TEST_ASSERT(bodycam.active && bodycam.internal_camera, "Kamera na szyi włącza się i ma kamerę w sieci")
	TEST_ASSERT(CAMERANET_NETWORK_CURATOR in bodycam.internal_camera.network, "Obraz idzie do telewizorów rozrywkowych")
	bodycam.on_deactivating()
	TEST_ASSERT(!bodycam.active && !bodycam.internal_camera, "Wyłączona kamera nie nadaje")
	// Włączona w ręce i założona na szyję nadaje dalej
	reporter.temporarilyRemoveItemFromInventory(bodycam)
	TEST_ASSERT(reporter.put_in_active_hand(bodycam), "Kamera nasobna w ręce")
	bodycam.on_activating(reporter)
	TEST_ASSERT(reporter.equip_to_slot_if_possible(bodycam, ITEM_SLOT_NECK, disable_warning = TRUE), "Kamerę z ręki zakłada się na szyję")
	TEST_ASSERT(bodycam.active, "Kamera przełożona z ręki na szyję nadaje dalej")
	bodycam.on_deactivating()

	reporter.put_in_active_hand(big_camera)
	TEST_ASSERT(big_camera.in_broadcast_slot(reporter), "Kamera reporterska nadaje z ręki")
	reporter.temporarilyRemoveItemFromInventory(big_camera)
	big_camera.forceMove(reporter)
	TEST_ASSERT(!big_camera.in_broadcast_slot(reporter), "Kamera reporterska poza ręką nie nadaje")

/// Karta specjalizacji: zestaw do ręki i tytuł na karcie identyfikacyjnej
/datum/unit_test/aquila_curator_specialty

/datum/unit_test/aquila_curator_specialty/Run()
	var/mob/living/carbon/human/curator = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/card/id/card = allocate(/obj/item/card/id, run_loc_floor_bottom_left)
	card.registered_name = curator.real_name
	card.assignment = JOB_NAME_CURATOR
	TEST_ASSERT(curator.put_in_hands(card), "Bibliotekarz trzyma kartę identyfikacyjną")
	var/obj/item/choice_beacon/curator_specialty/beacon = allocate(/obj/item/choice_beacon/curator_specialty, run_loc_floor_bottom_left)

	var/list/options = beacon.generate_display_names()
	TEST_ASSERT_EQUAL(length(options), 4, "Cztery specjalizacje do wyboru")
	TEST_ASSERT_EQUAL(options["Dziennikarz"], /obj/item/storage/box/curator_specialty/journalist, "Dziennikarz dostaje zestaw dziennikarza")

	beacon.spawn_option(/obj/item/storage/box/curator_specialty/journalist, curator)
	var/obj/item/storage/box/curator_specialty/journalist/kit = curator.is_holding_item_of_type(/obj/item/storage/box/curator_specialty/journalist)
	TEST_ASSERT(kit, "Zestaw ląduje w ręce")
	TEST_ASSERT(locate(/obj/item/broadcast_camera/bodycam) in kit, "W zestawie dziennikarza jest kamera nasobna")
	TEST_ASSERT_EQUAL(card.assignment, "Dziennikarz", "Tytuł na karcie to wybrana specjalizacja")
	qdel(kit)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
