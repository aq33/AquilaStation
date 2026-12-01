#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); } } while (FALSE)

/datum/unit_test/aquila_persistence_phase2
	var/datum/ship_structure/old_structure
	var/datum/ship_structure/mock_structure
	var/old_non_canon = FALSE
	var/old_ship_enabled = TRUE
	var/test_ship_dir
	var/turf/test_wall_turf
	var/old_wall_type
	var/old_paintings_entry
	var/datum/bank_account/test_bank_account
	var/datum/bank_account/dept_account_ref
	var/old_dept_balance = 0
	var/list/before_satchels
	var/list/cleanup_paths

/datum/unit_test/aquila_persistence_phase2/Destroy()
	if(istype(test_wall_turf) && old_wall_type)
		for(var/atom/movable/AM in test_wall_turf)
			if(!ismob(AM))
				qdel(AM)
		test_wall_turf.ChangeTurf(old_wall_type)
		test_wall_turf = null

	if(istype(mock_structure))
		for(var/turf/T as anything in mock_structure.get_turfs())
			for(var/atom/movable/AM in T)
				if(!iseffect(AM) || istype(AM, /obj/effect/decal/cleanable))
					qdel(AM)
		QDEL_NULL(mock_structure)

	if(SSship_structure)
		SSship_structure.structure = old_structure

	if(islist(before_satchels))
		for(var/obj/item/storage/backpack/satchel/flat/S as anything in (GLOB.aquila_flat_satchels - before_satchels))
			qdel(S)

	QDEL_NULL(test_bank_account)
	if(istype(dept_account_ref))
		dept_account_ref.account_balance = old_dept_balance

	if(islist(SSpersistence.paintings))
		if(isnull(old_paintings_entry))
			SSpersistence.paintings -= "ut_gallery_test"
		else
			SSpersistence.paintings["ut_gallery_test"] = old_paintings_entry

	GLOB.aquila_paintings_file_override = null
	GLOB.aquila_photos_dir_override = null

	if(islist(cleanup_paths))
		for(var/p in cleanup_paths)
			if(fexists(p))
				fdel(p)

	if(fexists("data/paintings/ut_gallery_test/"))
		aquila_persistence_wipe_dir("data/paintings/ut_gallery_test/")
	if(fexists("data/paintings/temp_painting.png"))
		fdel("data/paintings/temp_painting.png")

	if(test_ship_dir)
		aquila_persistence_wipe_dir(test_ship_dir)
	CONFIG_SET(flag/aquila_persistence_non_canon, old_non_canon)
	CONFIG_SET(flag/aquila_ship_persistence, old_ship_enabled)
	return ..()

/datum/unit_test/aquila_persistence_phase2/proc/clear_block_movable(list/turf/turfs)
	for(var/turf/T as anything in turfs)
		for(var/atom/movable/AM in T)
			if(ismob(AM))
				continue
			if(istype(AM, /obj/effect/landmark))
				continue
			qdel(AM)

/datum/unit_test/aquila_persistence_phase2/Run()
	var/runtimes_before = GLOB.total_runtimes
	test_ship_dir = "[AQUILA_PERSISTENCE_SHIP_DIR]__ut_phase2__/"
	// Archiwum obrazów i magazyn zdjęć w katalogu testu: sprzątanie nie dotyka plików serwera
	GLOB.aquila_paintings_file_override = "[test_ship_dir]paintings.json"
	GLOB.aquila_photos_dir_override = "[test_ship_dir]photos/"
	cleanup_paths = list()
	before_satchels = GLOB.aquila_flat_satchels.Copy()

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

	test_wall_turf = locate(spot.x + 3, spot.y + 3, spot.z)
	old_wall_type = test_wall_turf.type
	test_wall_turf.ChangeTurf(/turf/closed/wall)

	var/turf/floor_a = locate(spot.x + 1, spot.y + 1, spot.z)
	var/turf/floor_b = locate(spot.x + 2, spot.y + 1, spot.z)
	var/turf/floor_c = locate(spot.x + 1, spot.y + 2, spot.z)
	TEST_ASSERT(isfloorturf(floor_a) && isfloorturf(floor_b) && isfloorturf(floor_c), "Test floor turfs should be open floors")
	TEST_ASSERT(iswallturf(test_wall_turf), "Test wall turf should be a closed wall")

	aquila_persistence_wipe_dir(test_ship_dir)

	// --- 1. #7 Brud, krew, ślady stóp, graffiti, zużyte łuski i śmieci ---
	var/datum/aquila_ship_persistence_module/filth/filth_mod = SSaquila_ship_persistence.get_module("filth")
	TEST_ASSERT(istype(filth_mod), "filth module should be registered")

	new /obj/effect/decal/cleanable/blood(floor_a)
	var/obj/effect/decal/cleanable/blood/footprints/fp = new(floor_b, FOOTPRINT_SPRITE_SHOES)
	fp.entered_dirs = NORTH
	fp.shoe_types = list(/obj/item/clothing/shoes/sneakers/black)
	fp.update_icon()

	new /obj/effect/decal/cleanable/crayon(test_wall_turf, "#FF00FF", "star", "gwiazda", 90)
	new /obj/item/ammo_casing/spent(floor_c)
	var/obj/item/ammo_casing/c10mm/live_round = new(floor_c)
	TEST_ASSERT(istype(live_round.BB), "Live 10mm round should start with a bullet")
	new /obj/item/trash/chips(floor_b)
	// Śmieć postawiony przez mapę: mapa tworzy go co rundę, więc zapis zrobiłby kopię
	var/obj/item/trash/candy/mapped_trash = new(floor_c)
	mapped_trash.aquila_from_map = TRUE

	TEST_ASSERT(filth_mod.save_to_dir(test_ship_dir), "Filth save_to_dir (cycle 1) should succeed")
	clear_block_movable(mock_structure.get_turfs())
	TEST_ASSERT(filth_mod.load_from_dir(test_ship_dir), "Filth load_from_dir (cycle 1) should succeed")

	var/obj/effect/decal/cleanable/blood/restored_blood = locate() in floor_a
	var/obj/effect/decal/cleanable/blood/footprints/restored_fp = locate() in floor_b
	var/obj/effect/decal/cleanable/crayon/restored_crayon = locate() in test_wall_turf
	var/obj/item/ammo_casing/restored_spent = locate() in floor_c
	var/obj/item/trash/chips/restored_trash = locate() in floor_b
	TEST_ASSERT(istype(restored_blood), "Blood decal should be restored")
	TEST_ASSERT_EQUAL(restored_blood.aquila_persistence_age, 1, "Restored blood age should be 1")
	TEST_ASSERT(istype(restored_fp) && (restored_fp.entered_dirs & NORTH), "Footprints should restore entered_dirs")
	TEST_ASSERT(istype(restored_crayon) && restored_crayon.paint_colour == "#FF00FF", "Wall graffiti should restore color")
	TEST_ASSERT(istype(restored_spent) && !restored_spent.BB, "Spent casing should be restored without bullet")
	TEST_ASSERT(!(locate(/obj/item/ammo_casing/c10mm) in floor_c), "Live ammo must never be persisted as filth")
	TEST_ASSERT(istype(restored_trash), "Trash item should be restored")
	TEST_ASSERT(!(locate(/obj/item/trash/candy) in floor_c), "Trash placed by the map must not be saved (the map spawns it again)")

	// Cykl 2 -> wiek 2 (decay)
	TEST_ASSERT(filth_mod.save_to_dir(test_ship_dir), "Filth save_to_dir (cycle 2) should succeed")
	clear_block_movable(mock_structure.get_turfs())
	TEST_ASSERT(filth_mod.load_from_dir(test_ship_dir), "Filth load_from_dir (cycle 2) should succeed")

	restored_blood = locate() in floor_a
	restored_crayon = locate() in test_wall_turf
	TEST_ASSERT(istype(restored_blood) && restored_blood.is_old, "Blood at age 2 should decay into old dried blood")
	TEST_ASSERT_EQUAL(restored_blood.bloodiness, 0, "Decayed blood should lose bloodiness")
	TEST_ASSERT(istype(restored_crayon) && restored_crayon.alpha < 255, "Decayed graffiti should fade alpha")

	// Cykl 3 (wiek 3) i Cykl 4 (wygasanie przy age == 4)
	TEST_ASSERT(filth_mod.save_to_dir(test_ship_dir), "Filth save_to_dir (cycle 3) should succeed")
	clear_block_movable(mock_structure.get_turfs())
	TEST_ASSERT(filth_mod.load_from_dir(test_ship_dir), "Filth load_from_dir (cycle 3) should succeed")
	var/obj/effect/decal/cleanable/blood/blood_age3 = locate() in floor_a
	TEST_ASSERT(istype(blood_age3), "Blood at age 3 should still be present before expiry")

	TEST_ASSERT(filth_mod.save_to_dir(test_ship_dir), "Filth save_to_dir (cycle 4) should succeed")
	clear_block_movable(mock_structure.get_turfs())
	TEST_ASSERT(filth_mod.load_from_dir(test_ship_dir), "Filth load_from_dir (cycle 4) should succeed")
	TEST_ASSERT(!(locate(/obj/effect/decal/cleanable/blood) in floor_a), "Filth must expire after age >= 4")

	// --- 2. #8 Tablice ogłoszeń, plakaty i karteczki samoprzylepne ---
	var/datum/aquila_ship_persistence_module/notices/notices_mod = SSaquila_ship_persistence.get_module("notices")
	TEST_ASSERT(istype(notices_mod), "notices module should be registered")

	var/obj/structure/noticeboard/board = allocate(/obj/structure/noticeboard, floor_a)
	var/obj/item/paper/note = new(board)
	note.name = "kartka – Rozkaz Dnia"
	note.add_raw_text("Sprawdzić reaktor przed wylotem.")
	note.add_stamp("stamp_ok", 10, 10, 0, "ok")
	note.update_appearance()
	board.notices++
	var/obj/item/paper/map_note = new(board)
	map_note.name = "kartka – Procedury z mapy"
	map_note.aquila_from_map = TRUE
	board.notices++

	var/datum/picture/pic = new()
	pic.picture_image = icon('icons/obj/bureaucracy.dmi', "paper")
	pic.picture_name = "Dowód"
	var/obj/item/photo/board_photo = new(board, pic)
	board_photo.scribble = "Tablica Mostka"
	board.notices++

	var/obj/structure/sign/poster/official/nanotrasen_logo/poster = new(test_wall_turf)
	TEST_ASSERT(istype(poster) && !poster.ruined, "Test poster should spawn unruined")

	// Limit 3 karteczek na ścianie + odklejanie
	var/obj/item/paper/sticky/st1 = allocate(/obj/item/paper/sticky, floor_a)
	st1.add_raw_text("Klucz pod wycieraczką")
	st1.update_appearance()
	var/obj/structure/sign/sticky_note/wall_st1 = st1.attach_to_wall(test_wall_turf)
	var/obj/item/paper/sticky/st2 = allocate(/obj/item/paper/sticky, floor_a)
	var/obj/structure/sign/sticky_note/wall_st2 = st2.attach_to_wall(test_wall_turf)
	var/obj/item/paper/sticky/st3 = allocate(/obj/item/paper/sticky, floor_a)
	var/obj/structure/sign/sticky_note/wall_st3 = st3.attach_to_wall(test_wall_turf)
	var/obj/item/paper/sticky/st4 = allocate(/obj/item/paper/sticky, floor_a)
	TEST_ASSERT(istype(wall_st1) && istype(wall_st2) && istype(wall_st3), "Wall should allow up to 3 sticky notes")
	TEST_ASSERT(isnull(st4.attach_to_wall(test_wall_turf)), "4th sticky note on same wall should be rejected")
	TEST_ASSERT(wall_st2.peel_off(null) && wall_st3.peel_off(null), "Peeling extra sticky notes should clean up wall slots")

	TEST_ASSERT(notices_mod.save_to_dir(test_ship_dir), "Notices save_to_dir should succeed")
	// Tablica zbudowana przez gracza (nie z mapy) znika razem z kartkami i ma wrócić po odczycie
	for(var/obj/item/I in board.contents)
		qdel(I)
	qdel(board)
	qdel(poster)
	qdel(wall_st1)

	TEST_ASSERT(notices_mod.load_from_dir(test_ship_dir), "Notices load_from_dir should succeed")
	board = locate(/obj/structure/noticeboard) in floor_a
	TEST_ASSERT(istype(board), "A player-built noticeboard should be rebuilt before its notices are restored")
	TEST_ASSERT_EQUAL(board.notices, 2, "Noticeboard should restore 2 pinned entries")
	var/obj/item/paper/restored_note = locate() in board.contents
	var/obj/item/photo/restored_bphoto = locate() in board.contents
	TEST_ASSERT(istype(restored_note) && findtext(restored_note.get_raw_text(), "Sprawdzić reaktor"), "Noticeboard paper should keep text")
	TEST_ASSERT(LAZYLEN(restored_note.raw_stamp_data) == 1, "Noticeboard paper should keep stamp")
	TEST_ASSERT(istype(restored_bphoto) && restored_bphoto.scribble == "Tablica Mostka", "Noticeboard photo should restore scribble")
	var/obj/structure/sign/poster/official/nanotrasen_logo/restored_poster = locate() in test_wall_turf
	TEST_ASSERT(istype(restored_poster), "Unruined poster should restore onto wall")
	var/obj/structure/sign/sticky_note/restored_wall_st = locate() in test_wall_turf
	TEST_ASSERT(istype(restored_wall_st) && istype(restored_wall_st.stored_note), "Sticky note should restore onto wall")
	TEST_ASSERT(findtext(restored_wall_st.stored_note.get_raw_text(), "Klucz pod wycieraczką"), "Restored sticky note should keep written text")

	// --- 3. #10 Trwałe obrazy na płótnach z galerią i patronatem ---
	if(islist(SSpersistence.paintings))
		old_paintings_entry = SSpersistence.paintings["ut_gallery_test"]
		SSpersistence.paintings -= "ut_gallery_test"

	var/mob/living/carbon/human/artist = allocate(/mob/living/carbon/human, floor_a)
	artist.real_name = "Jan Matejko"
	artist.name = artist.real_name

	var/obj/item/canvas/art = allocate(/obj/item/canvas, floor_a)
	art.grid[1][1] = "#ffaa00"
	art.used = TRUE
	art.painting_name = "Gwiaździsta Noc"
	art.author_ckey = "artysta"
	art.author_name = "Jan Matejko"
	art.aquila_round_id = 42
	art.finalized = TRUE
	art.generate_proper_overlay()

	var/obj/structure/sign/painting/frame = allocate(/obj/structure/sign/painting, floor_a)
	frame.persistence_id = "ut_gallery_test"
	frame.frame_canvas(artist, art)

	var/datum/job/assistant_job = SSjob.GetJob(JOB_NAME_ASSISTANT) || new /datum/job/assistant()
	test_bank_account = new("Mecenas Test", assistant_job)
	test_bank_account.account_balance = 500
	dept_account_ref = SSeconomy?.get_dep_account(ACCOUNT_SRV) || SSeconomy?.get_dep_account(ACCOUNT_CAR)
	if(istype(dept_account_ref))
		old_dept_balance = dept_account_ref.account_balance

	var/obj/item/card/id/patron_card = allocate(/obj/item/card/id, floor_a)
	patron_card.registered_name = "Hrabia Mecenas"
	patron_card.registered_account = test_bank_account

	TEST_ASSERT(!("library_private" in GLOB.aquila_craftable_painting_slots) && !("library_secure" in GLOB.aquila_craftable_painting_slots), "Crafted gallery frames must not offer the private or curator gallery")
	TEST_ASSERT(frame.try_patronage(patron_card, artist), "Patronage should succeed with sufficient funds")
	TEST_ASSERT_EQUAL(test_bank_account.account_balance, 350, "Patronage cost (150) should be deducted from buyer account")
	TEST_ASSERT_EQUAL(frame.current_canvas.valuation, 150, "Painting valuation should increase to 150")
	TEST_ASSERT_EQUAL(frame.current_canvas.patron_name, "Hrabia Mecenas", "Patron name should be recorded")

	// Starsza kopia płótna (druga rama z tym samym obrazem) nie cofa opłaconego patronatu
	frame.current_canvas.valuation = 100
	frame.current_canvas.patron_name = "Stary Mecenas"
	frame.save_persistent()
	var/list/patron_entry = SSpersistence.paintings["ut_gallery_test"][1]
	TEST_ASSERT_EQUAL(patron_entry["valuation"], 150, "Stale canvas copy must not lower the saved valuation")
	TEST_ASSERT_EQUAL(patron_entry["patron_name"], "Hrabia Mecenas", "Stale canvas copy must not overwrite the paying patron")
	TEST_ASSERT_EQUAL(frame.current_canvas.patron_name, "Hrabia Mecenas", "Stale canvas should take the patron from the archive")

	test_bank_account.account_balance = 10
	TEST_ASSERT(!frame.try_patronage(patron_card, artist), "Patronage must reject buyer with insufficient credits")

	frame.save_persistent()
	TEST_ASSERT(aquila_save_paintings_json(), "Atomic global paintings JSON save should succeed")
	QDEL_NULL(frame.current_canvas)
	frame.load_persistent()
	TEST_ASSERT(istype(frame.current_canvas), "Persistent painting should reload from global archive")
	TEST_ASSERT_EQUAL(frame.current_canvas.painting_name, "Gwiaździsta Noc", "Loaded painting should keep title")
	TEST_ASSERT_EQUAL(frame.current_canvas.valuation, 150, "Loaded painting should keep patron valuation")
	TEST_ASSERT_EQUAL(frame.current_canvas.patron_name, "Hrabia Mecenas", "Loaded painting should keep patron name")
	TEST_ASSERT_EQUAL(frame.current_canvas.author_name, "Jan Matejko", "Loaded painting should keep author name")

	// Prywatny tag ukryty przed publiczną ramą
	var/list/saved_cat = SSpersistence.paintings["ut_gallery_test"]
	TEST_ASSERT(islist(saved_cat) && length(saved_cat) == 1, "Archive should hold 1 entry for ut_gallery_test")
	saved_cat[1]["tags"] = list("ut_gallery_test", "private")
	QDEL_NULL(frame.current_canvas)
	frame.load_persistent()
	TEST_ASSERT(isnull(frame.current_canvas), "Public gallery slot must skip paintings tagged as private")

	// Non-canon blokuje zapis nowych obrazów
	CONFIG_SET(flag/aquila_persistence_non_canon, TRUE)
	var/obj/item/canvas/non_canon_art = allocate(/obj/item/canvas, floor_b)
	non_canon_art.grid[2][2] = "#00ffaa"
	non_canon_art.painting_name = "Szkic Non-Canon"
	non_canon_art.finalized = TRUE
	non_canon_art.generate_proper_overlay()
	frame.frame_canvas(artist, non_canon_art)
	frame.save_persistent()
	TEST_ASSERT_EQUAL(length(SSpersistence.paintings["ut_gallery_test"]), 1, "Non-canon round must not append new paintings")
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)

	// Demontaż wytwarzalnej trwałej ramy zachowuje gniazdo
	var/obj/item/wallframe/painting/persistent/pframe_item = allocate(/obj/item/wallframe/painting/persistent, floor_b)
	pframe_item.persistence_id = "bar_gallery"
	var/obj/structure/sign/painting/pframe_wall = allocate(/obj/structure/sign/painting, floor_b)
	pframe_item.after_attach(pframe_wall)
	TEST_ASSERT_EQUAL(pframe_wall.persistence_id, "bar_gallery", "after_attach should copy gallery persistence_id")
	// Rama wejściowa nie może udawać tej z demontażu
	QDEL_NULL(pframe_item)
	pframe_wall.deconstruct(TRUE)
	var/obj/item/wallframe/painting/persistent/dropped_painting_frame = locate() in floor_b
	TEST_ASSERT(istype(dropped_painting_frame), "Deconstructing persistent painting frame should drop wallframe item")
	TEST_ASSERT_EQUAL(dropped_painting_frame.persistence_id, "bar_gallery", "Deconstructed painting frame should keep persistence_id")
	qdel(dropped_painting_frame)

	// Rama prywatnej galerii z mapy po demontażu nie zabiera prywatnego gniazda w inne miejsce
	var/obj/structure/sign/painting/private_wall = allocate(/obj/structure/sign/painting, floor_b)
	private_wall.persistence_id = "library_private"
	private_wall.deconstruct(TRUE)
	var/obj/item/wallframe/painting/persistent/private_dropped = locate() in floor_b
	TEST_ASSERT(istype(private_dropped), "Deconstructing private gallery frame should drop wallframe item")
	TEST_ASSERT_EQUAL(private_dropped.persistence_id, "library", "Private gallery slot must not travel with a deconstructed frame")
	private_dropped.persistence_id = "library_private"
	var/obj/structure/sign/painting/forged_wall = allocate(/obj/structure/sign/painting, floor_b)
	private_dropped.after_attach(forged_wall)
	TEST_ASSERT_EQUAL(forged_wall.persistence_id, "library", "Hung player frame must not read the private gallery")
	qdel(private_dropped)

	// --- 4. #13 Zakopywane pod podłogą skrytki przemytników ---
	var/datum/aquila_ship_persistence_module/secret_satchels/satchel_mod = SSaquila_ship_persistence.get_module("secret_satchels")
	TEST_ASSERT(istype(satchel_mod), "secret_satchels module should be registered")

	var/obj/item/gun/energy/laser/bad_gun = allocate(/obj/item/gun/energy/laser, floor_a)
	var/obj/item/disk/nuclear/bad_disk = allocate(/obj/item/disk/nuclear, floor_a)
	var/obj/item/card/id/bad_id = allocate(/obj/item/card/id, floor_a)
	var/obj/item/storage/toolbox/bad_box = allocate(/obj/item/storage/toolbox, floor_a)
	var/obj/item/crowbar/good_crowbar = allocate(/obj/item/crowbar, floor_a)
	var/obj/item/holochip/good_chip = allocate(/obj/item/holochip, floor_a, 100)
	var/obj/item/paper/good_note = allocate(/obj/item/paper, floor_a)
	good_note.add_raw_text("Sekretna mapa")
	good_note.update_appearance()

	TEST_ASSERT(!aquila_is_satchel_item_allowed(bad_gun), "Laser gun must be blacklisted from secret satchels")
	TEST_ASSERT(!aquila_is_satchel_item_allowed(bad_disk), "Nuclear disk must be blacklisted from secret satchels")
	TEST_ASSERT(!aquila_is_satchel_item_allowed(bad_id), "ID card must be blacklisted from secret satchels")
	TEST_ASSERT(!aquila_is_satchel_item_allowed(bad_box), "Nested containers must be blacklisted from secret satchels")
	TEST_ASSERT(aquila_is_satchel_item_allowed(good_crowbar), "Crowbar should be allowed in secret satchels")
	TEST_ASSERT(aquila_is_satchel_item_allowed(good_chip), "Holochip should be allowed in secret satchels")
	TEST_ASSERT(aquila_is_satchel_item_allowed(good_note), "Paper note should be allowed in secret satchels")

	var/obj/item/storage/backpack/satchel/flat/empty/player_satchel = allocate(/obj/item/storage/backpack/satchel/flat/empty, floor_a)
	good_note.forceMove(player_satchel)
	bad_id.forceMove(player_satchel)
	player_satchel.hide(intact = TRUE)
	player_satchel.mark_player_hidden()

	var/obj/item/storage/backpack/satchel/flat/empty/roundstart_satchel = allocate(/obj/item/storage/backpack/satchel/flat/empty, floor_b)
	good_crowbar.forceMove(roundstart_satchel)
	roundstart_satchel.aquila_default_loot = TRUE
	roundstart_satchel.hide(intact = TRUE)
	// Gracz zdjął i położył płytkę nad domyślną skrytką: dalej nie jest to jego skrytka
	roundstart_satchel.mark_player_hidden()

	TEST_ASSERT(satchel_mod.save_to_dir(test_ship_dir), "Secret satchels save_to_dir should succeed")
	var/list/saved_pool_payload = aquila_persistence_read_json(satchel_mod.get_save_path(test_ship_dir), satchel_mod.schema_version)
	var/list/saved_pool = islist(saved_pool_payload) ? saved_pool_payload["satchels"] : null
	TEST_ASSERT(islist(saved_pool) && length(saved_pool) == 1, "Only player-hidden satchel should be saved")
	TEST_ASSERT_EQUAL(length(saved_pool[1]["items"]), 1, "Blacklisted ID card should be filtered out of saved satchel items")
	TEST_ASSERT_EQUAL(saved_pool[1]["items"][1]["kind"], "paper", "Only allowed paper item should remain in saved satchel")

	qdel(player_satchel)
	qdel(roundstart_satchel)

	// Poniżej progu 10 wpisów pula nie może być uszczuplana
	var/floor_a_key = aquila_ship_turf_key(floor_a)
	for(var/i in 1 to 8)
		saved_pool += list(list(
			"turf" = floor_a_key,
			"items" = list(list("kind" = "item", "path" = "/obj/item/crowbar")),
			"round_id" = 100 + i,
		))
	TEST_ASSERT_EQUAL(length(saved_pool), 9, "Pool should now hold 9 entries (< 10)")
	TEST_ASSERT(aquila_persistence_write_json(satchel_mod.get_save_path(test_ship_dir), list("satchels" = saved_pool), satchel_mod.schema_version), "Writing 9-entry satchel pool should succeed")
	TEST_ASSERT(satchel_mod.load_from_dir(test_ship_dir), "Loading 9-entry satchel pool should succeed")

	var/list/after_nine_payload = aquila_persistence_read_json(satchel_mod.get_save_path(test_ship_dir), satchel_mod.schema_version)
	TEST_ASSERT_EQUAL(length(after_nine_payload["satchels"]), 9, "Pool below threshold (< 10) must not pop entries")

	for(var/obj/item/storage/backpack/satchel/flat/S in (GLOB.aquila_flat_satchels - before_satchels))
		qdel(S)

	// Z 10 wpisami (>= 10) losuje do 3 trwałych skrytek i usuwa je z puli
	saved_pool += list(list(
		"turf" = floor_c ? aquila_ship_turf_key(floor_c) : floor_a_key,
		"items" = list(list("kind" = "item", "path" = "/obj/item/crowbar")),
		"round_id" = 110,
	))
	TEST_ASSERT_EQUAL(length(saved_pool), 10, "Pool should now hold 10 entries (>= 10)")
	TEST_ASSERT(aquila_persistence_write_json(satchel_mod.get_save_path(test_ship_dir), list("satchels" = saved_pool), satchel_mod.schema_version), "Writing 10-entry satchel pool should succeed")
	TEST_ASSERT(satchel_mod.load_from_dir(test_ship_dir), "Loading 10-entry satchel pool should succeed")

	var/list/after_ten_payload = aquila_persistence_read_json(satchel_mod.get_save_path(test_ship_dir), satchel_mod.schema_version)
	TEST_ASSERT_EQUAL(length(after_ten_payload["satchels"]), 7, "Loading >= 10 pool should pop 3 persisted satchels")

	var/found_hidden_satchel = FALSE
	for(var/obj/item/storage/backpack/satchel/flat/loaded_satchel in (GLOB.aquila_flat_satchels - before_satchels))
		if(loaded_satchel.anchored && loaded_satchel.invisibility == INVISIBILITY_OBSERVER && !loaded_satchel.aquila_player_hidden)
			found_hidden_satchel = TRUE
			break
	TEST_ASSERT(found_hidden_satchel, "Loaded satchels should be hidden under floor tiles without player_hidden flag")

	TEST_ASSERT_EQUAL(GLOB.total_runtimes, runtimes_before, "aquila_persistence_phase2 caused runtime errors")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
