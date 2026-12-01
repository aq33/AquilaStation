#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); } } while (FALSE)

/datum/unit_test/aquila_persistence_phase1
	// Stan globalny zapamiętany przed testem: Destroy przywraca go także po nieudanej asercji
	var/state_saved = FALSE
	var/old_non_canon
	var/old_log_pictures
	var/old_ship_enabled
	var/list/old_saved_fishes
	var/test_root

/datum/unit_test/aquila_persistence_phase1/Destroy()
	if(state_saved)
		GLOB.aquila_saved_trophy_fishes = old_saved_fishes
		CONFIG_SET(flag/aquila_persistence_non_canon, old_non_canon)
		CONFIG_SET(flag/log_pictures, old_log_pictures)
		CONFIG_SET(flag/aquila_ship_persistence, old_ship_enabled)
	GLOB.aquila_photos_dir_override = null
	if(test_root)
		aquila_persistence_wipe_dir(test_root)
	return ..()

/datum/unit_test/aquila_persistence_phase1/Run()
	var/runtimes_before = GLOB.total_runtimes
	test_root = "[AQUILA_PERSISTENCE_ROOT]_unit_test_p1/"
	aquila_persistence_wipe_dir(test_root)

	var/turf/spot = run_loc_floor_bottom_left
	old_non_canon = CONFIG_GET(flag/aquila_persistence_non_canon)
	old_log_pictures = CONFIG_GET(flag/log_pictures)
	old_ship_enabled = CONFIG_GET(flag/aquila_ship_persistence)
	old_saved_fishes = GLOB.aquila_saved_trophy_fishes.Copy()
	state_saved = TRUE
	// Magazyn zdjęć w katalogu testu, żeby sprzątanie nie kasowało plików serwera
	GLOB.aquila_photos_dir_override = "[test_root]photos/"

	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)

	// --- 1. #20 Trwałe blizny ---
	var/test_scars_file = "[test_root]character_scars.json"

	// Przełącznik preferencji
	var/datum/preferences/prefs = new(null)
	TEST_ASSERT_EQUAL(prefs.persistent_scars, TRUE, "persistent_scars should default to TRUE")
	TEST_ASSERT(prefs.update_preference(GLOB.preference_entries[/datum/preference/toggle/player/persistent_scars], FALSE), "persistent_scars toggle should accept FALSE")
	TEST_ASSERT_EQUAL(prefs.persistent_scars, FALSE, "persistent_scars should update on toggle")

	// Przeżycie oryginalnego ciała zapisuje blizny i odtwarza je w kolejnej zmianie
	var/mob/living/carbon/human/h1 = allocate(/mob/living/carbon/human, spot)
	h1.mind_initialize()
	h1.mind.key = "TesterSlav"
	aquila_scars_bind_character(h1, "TesterSlav", 1, TRUE, test_scars_file)
	var/obj/item/bodypart/h1_arm = h1.get_bodypart(BODY_ZONE_L_ARM)
	var/obj/item/bodypart/h1_head = h1.get_bodypart(BODY_ZONE_HEAD)
	TEST_ASSERT(h1_arm && h1_head, "Test human should have left arm and head")
	h1_arm.add_scar("głęboką bliznę testową na ramieniu", WOUND_SEVERITY_SEVERE)
	h1_head.add_scar("bliznę nad brwią", WOUND_SEVERITY_CRITICAL)

	TEST_ASSERT(aquila_scars_finalize_mind(h1.mind, null, test_scars_file), "Alive original body should finalize scars")
	var/list/saved_s1 = aquila_scars_load_for_slot("testerslav", 1, test_scars_file)
	TEST_ASSERT_EQUAL(length(saved_s1), 2, "Slot 1 should persist 2 scars")

	var/mob/living/carbon/human/h2 = allocate(/mob/living/carbon/human, spot)
	h2.mind_initialize()
	h2.mind.key = "TesterSlav"
	aquila_scars_bind_character(h2, "TesterSlav", 1, TRUE, test_scars_file)
	var/obj/item/bodypart/h2_arm = h2.get_bodypart(BODY_ZONE_L_ARM)
	var/obj/item/bodypart/h2_head = h2.get_bodypart(BODY_ZONE_HEAD)
	TEST_ASSERT_EQUAL(LAZYLEN(h2_arm?.scars), 1, "Loaded arm should regain its scar")
	TEST_ASSERT_EQUAL(LAZYLEN(h2_head?.scars), 1, "Loaded head should regain its scar")

	// Wyjście przez kriokomórę (forced_body przed qdel, potem brak ponownego kasowania na CollectData)
	var/mob/living/carbon/human/h3 = allocate(/mob/living/carbon/human, spot)
	h3.mind_initialize()
	h3.mind.key = "TesterCryo"
	var/datum/mind/m3 = h3.mind
	aquila_scars_bind_character(h3, "TesterCryo", 2, TRUE, test_scars_file)
	h3.get_bodypart(BODY_ZONE_CHEST).add_scar("bliznę po operacji klatki", WOUND_SEVERITY_SEVERE)
	TEST_ASSERT(aquila_scars_finalize_mind(m3, h3, test_scars_file), "Cryo despawn should save scars before body deletion")
	qdel(h3)
	TEST_ASSERT(!aquila_scars_finalize_mind(m3, null, test_scars_file), "Round-end CollectData should not re-finalize cryo'd mind")
	var/list/saved_cryo = aquila_scars_load_for_slot("testercryo", 2, test_scars_file)
	TEST_ASSERT_EQUAL(length(saved_cryo), 1, "Cryo'd mind should preserve saved scar after body qdel")

	// Śmierć postaci czyści blizny
	TEST_ASSERT(aquila_scars_save_for_slot("testerdead", 3, list(list("body_zone" = BODY_ZONE_R_LEG, "description" = "stara blizna", "severity" = 2)), test_scars_file), "Seed scar write should succeed")
	var/mob/living/carbon/human/h4 = allocate(/mob/living/carbon/human, spot)
	h4.mind_initialize()
	h4.mind.key = "TesterDead"
	aquila_scars_bind_character(h4, "TesterDead", 3, TRUE, test_scars_file)
	h4.stat = DEAD
	TEST_ASSERT(aquila_scars_finalize_mind(h4.mind, null, test_scars_file), "Dead human should finalize (wipe) scars")
	TEST_ASSERT_EQUAL(length(aquila_scars_load_for_slot("testerdead", 3, test_scars_file)), 0, "Dead character should clear slot scars")

	// Zmiana ciała czyści blizny
	TEST_ASSERT(aquila_scars_save_for_slot("testerswap", 4, list(list("body_zone" = BODY_ZONE_CHEST, "description" = "dawna rana", "severity" = 2)), test_scars_file), "Seed swap scar write should succeed")
	var/mob/living/carbon/human/h5 = allocate(/mob/living/carbon/human, spot)
	h5.mind_initialize()
	h5.mind.key = "TesterSwap"
	var/datum/mind/m5 = h5.mind
	aquila_scars_bind_character(h5, "TesterSwap", 4, TRUE, test_scars_file)
	var/mob/living/carbon/human/h6 = allocate(/mob/living/carbon/human, spot)
	m5.transfer_to(h6)
	TEST_ASSERT(aquila_scars_finalize_mind(m5, null, test_scars_file), "Body-swapped mind should finalize (wipe) scars")
	TEST_ASSERT_EQUAL(length(aquila_scars_load_for_slot("testerswap", 4, test_scars_file)), 0, "Body swap should clear original slot scars")

	// Kriokomora z cudzym ciałem (umysł po zmianie ciała) czyści blizny slotu zamiast zapisać blizny tego ciała
	TEST_ASSERT(aquila_scars_save_for_slot("testercryoswap", 6, list(list("body_zone" = BODY_ZONE_CHEST, "description" = "stara rana", "severity" = 2)), test_scars_file), "Seed cryo swap scar write should succeed")
	var/mob/living/carbon/human/h8 = allocate(/mob/living/carbon/human, spot)
	h8.mind_initialize()
	h8.mind.key = "TesterCryoSwap"
	var/datum/mind/m8 = h8.mind
	aquila_scars_bind_character(h8, "TesterCryoSwap", 6, TRUE, test_scars_file)
	var/mob/living/carbon/human/h9 = allocate(/mob/living/carbon/human, spot)
	h9.get_bodypart(BODY_ZONE_L_ARM)?.add_scar("blizna cudzego ciała", WOUND_SEVERITY_SEVERE)
	m8.transfer_to(h9)
	TEST_ASSERT(aquila_scars_finalize_mind(m8, h9, test_scars_file), "Cryo with a swapped body should finalize")
	TEST_ASSERT_EQUAL(length(aquila_scars_load_for_slot("testercryoswap", 6, test_scars_file)), 0, "Cryo with a swapped body must clear the slot, not save that body's scars")

	// Nieczytelny plik blizn: postać nie dostaje zapisu blizn, żeby nie nadpisać slotu stanem ciała bez nałożonych blizn
	var/broken_scars_file = "[test_root]character_scars_future.json"
	TEST_ASSERT(aquila_persistence_write_json(broken_scars_file, list("x:1" = list()), 2), "Writing a version 2 scars file should succeed")
	var/mob/living/carbon/human/h10 = allocate(/mob/living/carbon/human, spot)
	h10.mind_initialize()
	h10.mind.key = "TesterBroken"
	TEST_ASSERT(!aquila_scars_bind_character(h10, "TesterBroken", 1, TRUE, broken_scars_file), "Binding should report a failed scars read")
	TEST_ASSERT(!h10.mind.aquila_persistent_scars_enabled, "A failed scars read must disable saving scars for this character")

	// Runda non-canon nie nadpisuje ani nie czyści blizn
	TEST_ASSERT(aquila_scars_save_for_slot("testernoncanon", 5, list(list("body_zone" = BODY_ZONE_HEAD, "description" = "blizna kanoniczna", "severity" = 2)), test_scars_file), "Seed non-canon scar write should succeed")
	var/mob/living/carbon/human/h7 = allocate(/mob/living/carbon/human, spot)
	h7.mind_initialize()
	h7.mind.key = "TesterNonCanon"
	aquila_scars_bind_character(h7, "TesterNonCanon", 5, TRUE, test_scars_file)
	h7.stat = DEAD
	CONFIG_SET(flag/aquila_persistence_non_canon, TRUE)
	TEST_ASSERT(!aquila_scars_finalize_mind(h7.mind, null, test_scars_file), "Non-canon round should skip scar finalize")
	TEST_ASSERT_EQUAL(length(aquila_scars_load_for_slot("testernoncanon", 5, test_scars_file)), 1, "Non-canon round must preserve existing scar")
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)

	// --- 2. #11 Trwałe zdjęcia, ramki i albumy ---
	CONFIG_SET(flag/log_pictures, FALSE)
	CONFIG_SET(flag/aquila_ship_persistence, TRUE)

	var/icon/test_img = icon('icons/obj/items_and_weapons.dmi', "photo")
	var/datum/picture/pic = new("Mostek testowy", "Pamiątkowe zdjęcie", null, null, test_img, null, 32, 32, FALSE, "Notatka na zdjęciu")
	var/pic_id = aquila_persistence_save_picture(pic)
	TEST_ASSERT(istext(pic_id) && copytext(pic_id, 1, 4) == "AQ_", "aquila_persistence_save_picture should return AQ_ id even with LOG_PICTURES off")

	var/obj/item/photo/reloaded_photo = aquila_persistence_load_photo_item(pic_id)
	TEST_ASSERT(istype(reloaded_photo), "aquila_persistence_load_photo_item should recreate /obj/item/photo from AQ_ store")
	TEST_ASSERT(istype(reloaded_photo.picture) && reloaded_photo.picture.picture_image, "Reloaded photo should keep image data")
	TEST_ASSERT_EQUAL(reloaded_photo.picture.caption, "Notatka na zdjęciu", "Reloaded photo should preserve caption")
	qdel(reloaded_photo)

	// Te same piksele z innym podpisem to osobne zdjęcie: drugi zapis nie nadpisuje opisu pierwszego
	var/datum/picture/pic_same_pixels = new("Mostek testowy", "Pamiątkowe zdjęcie", null, null, test_img, null, 32, 32, FALSE, "Inny podpis")
	var/pic_same_id = aquila_persistence_save_picture(pic_same_pixels)
	TEST_ASSERT(istext(pic_same_id) && pic_same_id != pic_id, "Same pixels with another caption must get their own photo id")
	TEST_ASSERT_EQUAL(aquila_persistence_picture_png(pic_same_id), aquila_persistence_picture_png(pic_id), "Same pixels should share one PNG file")
	var/datum/picture/first_again = aquila_persistence_load_picture(pic_id)
	TEST_ASSERT(istype(first_again) && first_again.caption == "Notatka na zdjęciu", "Saving a same-pixel photo must not overwrite the first photo's caption")

	var/test_ship_dir = "[test_root]ship_photos/"
	var/obj/structure/sign/picture_frame/bridge/pf_src = allocate(/obj/structure/sign/picture_frame/bridge, spot)
	var/obj/item/photo/pf_photo = aquila_persistence_load_photo_item(pic_id, pf_src)
	pf_photo.name = "zdjęcie – Pamiątka z mostka"
	pf_photo.scribble = "Załoga Alfa"
	pf_src.framed = pf_photo
	pf_src.update_icon()

	var/obj/item/storage/photo_album/Captain/album_src = allocate(/obj/item/storage/photo_album/Captain, spot)
	var/obj/item/photo/alb_photo = aquila_persistence_load_photo_item(pic_id)
	alb_photo.name = "zdjęcie – Albumowe"
	alb_photo.scribble = "Kapitan"
	TEST_ASSERT(SEND_SIGNAL(album_src, COMSIG_TRY_STORAGE_INSERT, alb_photo, null, TRUE, TRUE), "Album should accept test photo")
	// Drugi egzemplarz tego samego zdjęcia: po odczycie oba mają wrócić
	var/obj/item/photo/alb_photo_copy = aquila_persistence_load_photo_item(pic_id)
	alb_photo_copy.name = "zdjęcie – Albumowe"
	alb_photo_copy.scribble = "Kapitan"
	TEST_ASSERT(SEND_SIGNAL(album_src, COMSIG_TRY_STORAGE_INSERT, alb_photo_copy, null, TRUE, TRUE), "Album should accept a second copy of the photo")

	var/datum/aquila_ship_persistence_module/photos/photos_mod = SSaquila_ship_persistence.get_module("photos")
	TEST_ASSERT(istype(photos_mod), "Photos ship module should be registered")
	TEST_ASSERT(photos_mod.save_to_dir(test_ship_dir), "Photos module save_to_dir should succeed")

	QDEL_NULL(pf_src)
	QDEL_NULL(album_src)

	var/obj/structure/sign/picture_frame/bridge/pf_dst = allocate(/obj/structure/sign/picture_frame/bridge, spot)
	var/obj/item/storage/photo_album/Captain/album_dst = allocate(/obj/item/storage/photo_album/Captain, spot)
	TEST_ASSERT(photos_mod.load_from_dir(test_ship_dir), "Photos module load_from_dir should succeed")
	TEST_ASSERT(istype(pf_dst.framed), "Loaded frame should have framed photo restored")
	TEST_ASSERT_EQUAL(pf_dst.framed.scribble, "Załoga Alfa", "Loaded frame photo should keep scribble")
	TEST_ASSERT_EQUAL(pf_dst.framed.name, "zdjęcie – Pamiątka z mostka", "Loaded frame photo should keep custom name")

	var/obj/item/photo/restored_alb_photo = locate() in album_dst.contents
	TEST_ASSERT(istype(restored_alb_photo), "Loaded album should contain restored photo")
	TEST_ASSERT_EQUAL(restored_alb_photo.scribble, "Kapitan", "Loaded album photo should keep scribble")
	var/restored_copies = 0
	for(var/obj/item/photo/album_photo in album_dst.contents)
		restored_copies++
	TEST_ASSERT_EQUAL(restored_copies, 2, "Two copies of the same photo in an album must both be restored")

	// Sprawdzenie craftowalnej trwałej ramki ściennej (preserve persistence_id on deconstruct)
	var/obj/item/wallframe/picture/persistent/pframe_item = allocate(/obj/item/wallframe/picture/persistent, spot)
	pframe_item.persistence_id = "science"
	var/obj/structure/sign/picture_frame/pframe_wall = allocate(/obj/structure/sign/picture_frame, spot)
	pframe_item.after_attach(pframe_wall)
	TEST_ASSERT_EQUAL(pframe_wall.persistence_id, "science", "after_attach should copy persistence_id to wall frame")
	// Rama wejściowa nie może udawać tej z demontażu
	QDEL_NULL(pframe_item)
	pframe_wall.deconstruct(TRUE)
	var/obj/item/wallframe/picture/persistent/dropped_pframe = locate() in spot
	TEST_ASSERT(istype(dropped_pframe), "Deconstructing a persistent frame should drop /obj/item/wallframe/picture/persistent")
	TEST_ASSERT_EQUAL(dropped_pframe.persistence_id, "science", "Deconstructed persistent frame should retain persistence_id")

	// Pusta rama z tym samym gniazdem nie kasuje zdjęcia innej ramy, a drugiej ramy nie da się przypisać do zajętego gniazda
	var/obj/structure/sign/picture_frame/empty_dup = allocate(/obj/structure/sign/picture_frame, spot)
	empty_dup.persistence_id = "bridge"
	TEST_ASSERT(photos_mod.save_to_dir(test_ship_dir), "Photos module save with an empty duplicate frame should succeed")
	var/list/frames_payload = aquila_persistence_read_json(photos_mod.get_save_path(test_ship_dir), photos_mod.schema_version)
	TEST_ASSERT(islist(frames_payload) && islist(frames_payload["frames"]) && islist(frames_payload["frames"]["bridge"]), "An empty frame must not erase the photo saved by another frame with the same slot")
	empty_dup.persistence_id = null
	var/obj/item/wallframe/picture/persistent/dup_item = allocate(/obj/item/wallframe/picture/persistent, spot)
	TEST_ASSERT(isnull(dup_item.persistence_id), "A crafted persistent frame should start without a slot")
	dup_item.persistence_id = "bridge"
	var/obj/structure/sign/picture_frame/dup_wall = allocate(/obj/structure/sign/picture_frame, spot)
	dup_item.after_attach(dup_wall)
	TEST_ASSERT(isnull(dup_wall.persistence_id), "A second frame must not take a slot that another hanging frame already uses")

	// --- 3. #14 Gablota trofeów (czarna lista), metryki ryb, deska trofeów i Fish-dex ---
	var/obj/item/gun/energy/laser/laser_gun = allocate(/obj/item/gun/energy/laser, spot)
	var/obj/item/disk/nuclear/nuke_disk = allocate(/obj/item/disk/nuclear, spot)
	var/obj/item/showpiece_dummy/dummy_trophy = allocate(/obj/item/showpiece_dummy, spot)
	var/obj/item/coin/gold/gold_coin = allocate(/obj/item/coin/gold, spot)
	TEST_ASSERT(aquila_is_trophy_blacklisted(laser_gun), "Combat laser gun must be rejected by trophy display case")
	TEST_ASSERT(aquila_is_trophy_blacklisted(nuke_disk), "Nuclear disk must be rejected by trophy display case")
	TEST_ASSERT(aquila_is_trophy_blacklisted(dummy_trophy), "Showpiece replica must not be re-trophied")
	TEST_ASSERT(!aquila_is_trophy_blacklisted(gold_coin), "Harmless gold coin should be allowed as trophy")

	var/datum/fish_source/beach = GLOB.preset_fish_sources[FISHING_SPOT_PRESET_BEACH]
	var/mob/living/carbon/human/angler = allocate(/mob/living/carbon/human, spot)
	angler.real_name = "Kapitan Wędka"
	angler.name = angler.real_name
	var/obj/item/fish/caught = beach.dispense_reward(/datum/aquarium_behaviour/fish/planet/perch, angler)
	TEST_ASSERT(istype(caught), "Beach fishing source should spawn /obj/item/fish")
	TEST_ASSERT_EQUAL(caught.name, "okoń", "Fish metrics must keep fish.name compatible with existing tests")
	TEST_ASSERT(caught.fish_size > 0 && caught.fish_weight > 0, "Caught fish should roll positive size and weight")
	TEST_ASSERT_EQUAL(caught.fish_behaviour_type, /datum/aquarium_behaviour/fish/planet/perch, "Caught fish should track behaviour type")
	var/list/fish_exam = caught.examine(angler)
	TEST_ASSERT(findtext(jointext(fish_exam, "\n"), "cm"), "Fish examine should display rolled dimensions")

	// Sprawdzenie bezpiecznego braku ckey (NPC) oraz zapisu Fish-dex w JSON
	var/test_prog_file = "[test_root]fish_progress.json"
	TEST_ASSERT(!aquila_fish_progress_record(null, /datum/aquarium_behaviour/fish/planet/perch, 25, 400, test_prog_file), "Null ckey must no-op safely")
	TEST_ASSERT(aquila_fish_progress_record("angler1", /datum/aquarium_behaviour/fish/planet/perch, 40, 900, test_prog_file), "First fish progress record should succeed")
	TEST_ASSERT(aquila_fish_progress_record("angler1", /datum/aquarium_behaviour/fish/planet/perch, 25, 450, test_prog_file), "Second fish progress record should increment count")
	var/list/prog = aquila_fish_progress_load("angler1", test_prog_file)
	TEST_ASSERT(islist(prog["perch"]), "Fish-dex should store per-species progress")
	TEST_ASSERT_EQUAL(prog["perch"]["best_size"], 40, "Fish-dex should keep best size across catches")
	TEST_ASSERT_EQUAL(prog["perch"]["best_weight"], 900, "Fish-dex should keep best weight across catches")
	TEST_ASSERT_EQUAL(prog["perch"]["catch_count"], 2, "Fish-dex should increment total catch count")

	// Deska trofeów wędkarskich + zapis i odtworzenie rekordów
	var/test_fishes_file = "[test_root]trophy_fishes.json"
	GLOB.aquila_saved_trophy_fishes = list()
	var/obj/structure/fish_mount/mount = allocate(/obj/structure/fish_mount, spot)
	TEST_ASSERT(mount.mount_fish(caught, angler), "mount_fish should consume fish and populate mount")
	TEST_ASSERT(QDELETED(caught), "Mounted fish item should be consumed cleanly")
	TEST_ASSERT(mount.managed_overlays || length(mount.overlays) >= 1, "Mounted fish plaque should render fish overlay")
	var/list/mount_exam = mount.examine(angler)
	TEST_ASSERT(findtext(jointext(mount_exam, "\n"), "Kapitan Wędka"), "Fish mount examine should display angler name")

	TEST_ASSERT(aquila_save_trophy_fishes(test_fishes_file), "Saving trophy fishes should succeed")
	var/obj/structure/fish_mount/persistent/persistent_mount = allocate(/obj/structure/fish_mount/persistent, spot)
	TEST_ASSERT(aquila_load_trophy_fishes(test_fishes_file), "Loading trophy fishes should populate persistent mount")
	TEST_ASSERT_EQUAL(persistent_mount.mounted_fish_name, "okoń", "Persistent fish mount should display loaded record species")
	TEST_ASSERT_EQUAL(persistent_mount.added_roundstart, TRUE, "Loaded historic mount should be marked roundstart")

	TEST_ASSERT_EQUAL(GLOB.total_runtimes, runtimes_before, "aquila_persistence_phase1 caused runtime errors")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
