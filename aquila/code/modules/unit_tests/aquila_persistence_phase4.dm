#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if (lhs != rhs) { return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); } } while (FALSE)

/*
 * Testy jednostkowe Fazy 4 systemu trwałości:
 * - #45 Syndimatic: cache LRU mediów + ochrona has_blueprints, profile i blokada duplikatu @handle,
 *   globalna trwałość postów profilowych, wygasanie postów bez konta po SYNDIMATIC_LEGACY_POST_LIFETIME (5) rundach,
 *   odporność na wipe statku, limit spamu (3/rundę), polubienia, ranking komentarzy po score,
 *   obserwowanie/blokowanie, moderacja admina i preinstalacja aplikacji PDA NtosSyndimatic.
 */

/datum/unit_test/aquila_persistence_phase4
	var/list/cleanup_files = list()
	var/prev_non_canon = FALSE

/datum/unit_test/aquila_persistence_phase4/Run()
	prev_non_canon = !!CONFIG_GET(flag/aquila_persistence_non_canon)
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)

	var/test_file = "[AQUILA_PERSISTENCE_GLOBAL_DIR]_ut_syndimatic.json"
	GLOB.aquila_photos_dir_override = "[AQUILA_PERSISTENCE_GLOBAL_DIR]_ut_syndimatic_photos/"
	cleanup_files += test_file
	cleanup_files += "[test_file].bak"

	var/datum/syndimatic_media_cache/cache = new()
	cache.max_entries = 2

	// --- 1. Media store, ochrona has_blueprints i pamięć LRU (max_entries = 2) ---
	var/icon/ico_a = icon('icons/obj/items_and_weapons.dmi', "photo")
	var/icon/ico_b = icon('icons/obj/items_and_weapons.dmi', "skub")
	var/icon/ico_c = icon('icons/obj/items_and_weapons.dmi', "earmuffs")

	var/datum/picture/pic_bp = new("Tajny plan", "Nie powinien trafić do sieci", null, null, ico_a, null, 32, 32, TRUE, "")
	TEST_ASSERT(isnull(cache.store_picture(pic_bp)), "Media cache must reject blueprint pictures")

	var/datum/picture/pic_a = new("Fotka A", "Opis A", null, null, ico_a, null, 32, 32, FALSE, "")
	var/datum/picture/pic_b = new("Fotka B", "Opis B", null, null, ico_b, null, 32, 32, FALSE, "")
	var/datum/picture/pic_c = new("Fotka C", "Opis C", null, null, ico_c, null, 32, 32, FALSE, "")

	var/id_a = cache.store_picture(pic_a)
	var/id_b = cache.store_picture(pic_b)
	var/id_c = cache.store_picture(pic_c)
	TEST_ASSERT(cache.is_valid_media_id(id_a), "Stored picture A should yield valid AQ_ media id")
	TEST_ASSERT(cache.is_valid_media_id(id_b), "Stored picture B should yield valid AQ_ media id")
	TEST_ASSERT(cache.is_valid_media_id(id_c), "Stored picture C should yield valid AQ_ media id")

	TEST_ASSERT(istext(cache.get_thumbnail_base64(id_a)), "Thumbnail A should load as base64")
	TEST_ASSERT(istext(cache.get_thumbnail_base64(id_b)), "Thumbnail B should load as base64")
	// Odświeżenie A w LRU — teraz B staje się najstarszym wpisem do usunięcia
	TEST_ASSERT(istext(cache.get_thumbnail_base64(id_a)), "Thumbnail A hit should refresh LRU order")
	TEST_ASSERT(istext(cache.get_thumbnail_base64(id_c)), "Thumbnail C should load as base64")
	TEST_ASSERT_EQUAL(length(cache.entries), 2, "LRU cache must stay bounded by max_entries = 2")
	TEST_ASSERT((id_a in cache.entries) && (id_c in cache.entries) && !(id_b in cache.entries), "LRU eviction should drop oldest unreferenced entry B")

	// --- 2. Profile i unikalność @handle ---
	var/datum/syndimatic_service/svc = new()
	svc.fallback_file = test_file
	svc.current_round_override = 100

	var/list/p_alice = svc.upsert_profile("ut_alice", 1, "@Alice_NSV", "Kapitan Alicja", "Dowódca okrętu", id_a)
	TEST_ASSERT(p_alice["ok"], "Creating Alice profile should succeed")
	var/alice_pid = p_alice["profile"]["profile_id"]
	TEST_ASSERT_EQUAL(p_alice["profile"]["handle"], "alice_nsv", "Handle should normalize to lowercase without @")

	var/list/p_dup = svc.upsert_profile("ut_bob", 1, "alice_nsv", "Bob")
	TEST_ASSERT(!p_dup["ok"], "Duplicate @handle must be rejected")

	var/list/p_bob = svc.upsert_profile("ut_bob", 1, "bob_eng", "Inżynier Bob", "Naprawiam reaktor")
	TEST_ASSERT(p_bob["ok"], "Creating Bob profile with unique handle should succeed")
	var/bob_pid = p_bob["profile"]["profile_id"]

	// --- 3. Posty globalne vs wygasanie po 5 rundach i wipe statku ---
	var/list/post_perm = svc.create_post("ut_alice", alice_pid, id_a, "Start kampanii!", "Atlas", FALSE, FALSE)
	TEST_ASSERT(post_perm["ok"], "Alice permanent post should succeed")
	TEST_ASSERT(isnull(post_perm["expires_round"]), "Profiled post must not expire")

	var/list/post_leg = svc.create_post("ut_anon", null, id_b, "Wpis z konta gościa", "Atlas", TRUE, TRUE)
	TEST_ASSERT(post_leg["ok"], "Anonymous legacy post should succeed")
	TEST_ASSERT_EQUAL(post_leg["expires_round"], 100 + SYNDIMATIC_LEGACY_POST_LIFETIME, "Legacy post should expire after SYNDIMATIC_LEGACY_POST_LIFETIME (5) rounds")

	svc.current_round_override = 104
	svc.purge_expired_posts()
	var/list/feed_104 = svc.get_feed("ut_bob", bob_pid, "all")
	TEST_ASSERT_EQUAL(feed_104["total"], 2, "Both posts should remain visible at round 104 before expiry")

	svc.current_round_override = 105
	svc.purge_expired_posts()
	var/list/feed_105 = svc.get_feed("ut_bob", bob_pid, "all")
	TEST_ASSERT_EQUAL(feed_105["total"], 1, "Legacy post must expire once current round reaches expires_round (105)")
	TEST_ASSERT_EQUAL(feed_105["posts"][1]["post_id"], post_perm["post_id"], "Permanent profiled post must survive beyond round 105")

	// Symulacja zniszczenia statku — globalne dane Syndimatic muszą zostać nienaruszone
	SSaquila_ship_persistence.wipe_ship("_ut_syndimatic_ghost_ship", "unit_test")
	var/datum/syndimatic_service/svc_reloaded = new()
	svc_reloaded.fallback_file = test_file
	svc_reloaded.current_round_override = 105
	var/list/feed_after_wipe = svc_reloaded.get_feed("ut_bob", bob_pid, "all")
	TEST_ASSERT_EQUAL(feed_after_wipe["total"], 1, "Ship wipe must never erase GLOBAL Syndimatic posts")

	// --- 4. Limity anty-spamowe (max 3/rundę + cooldown) ---
	TEST_ASSERT(!svc.create_post("ut_alice", alice_pid, id_b, "Za szybko", "Atlas", FALSE, FALSE)["ok"], "Immediate 2nd post without cooldown reset must be blocked")
	var/alice_ckey = ckey("ut_alice")
	GLOB.syndimatic_last_post_time_by_ckey -= alice_ckey
	TEST_ASSERT(svc.create_post("ut_alice", alice_pid, id_b, "Drugi wpis", "Atlas", FALSE, FALSE)["ok"], "2nd post in round should succeed")
	GLOB.syndimatic_last_post_time_by_ckey -= alice_ckey
	TEST_ASSERT(svc.create_post("ut_alice", alice_pid, id_c, "Trzeci wpis", "Atlas", FALSE, FALSE)["ok"], "3rd post in round should succeed")
	GLOB.syndimatic_last_post_time_by_ckey -= alice_ckey
	var/list/post_4 = svc.create_post("ut_alice", alice_pid, id_a, "Czwarty spam", "Atlas", FALSE, FALSE)
	TEST_ASSERT(!post_4["ok"], "4th post in the same round must be blocked by SYNDIMATIC_MAX_POSTS_PER_ROUND")

	// --- 5. Polubienia, ranking komentarzy, obserwowanie i blokowanie ---
	var/target_pid = post_perm["post_id"]
	TEST_ASSERT(svc.toggle_like("ut_bob", target_pid)["liked"], "First like should increment")
	var/list/c_low = svc.add_comment("ut_alice", alice_pid, target_pid, "Komentarz nizszy")
	var/list/c_high = svc.add_comment("ut_bob", bob_pid, target_pid, "Komentarz top")
	TEST_ASSERT(c_low["ok"] && c_high["ok"], "Both comments should be saved")
	svc.vote_comment("ut_alice", c_high["comment_id"], 1)
	svc.vote_comment("ut_bob", c_low["comment_id"], -1)

	TEST_ASSERT(svc.toggle_follow(bob_pid, alice_pid)["following"], "Bob should follow Alice")
	var/list/feed_follow = svc.get_feed("ut_bob", bob_pid, "following")
	TEST_ASSERT_EQUAL(feed_follow["total"], 3, "Following tab should show Alice's 3 active posts")
	var/list/top_post = feed_follow["posts"][length(feed_follow["posts"])]
	TEST_ASSERT_EQUAL(top_post["comments"][1]["body"], "Komentarz top", "Higher-scored comment (+1) must rank above negative (-1) comment")
	TEST_ASSERT(top_post["liked_by_me"], "Feed should show the post as liked by Bob")

	// Polubienie i głos są trwałe: w nowej rundzie (nowy serwis) drugi klik cofa je zamiast dodawać kolejne
	var/datum/syndimatic_service/svc_next_round = new()
	svc_next_round.fallback_file = test_file
	svc_next_round.current_round_override = 106
	var/list/relike = svc_next_round.toggle_like("ut_bob", target_pid)
	TEST_ASSERT(relike["ok"] && !relike["liked"], "A like must persist across rounds: clicking again next round removes it")
	var/list/feed_after_unlike = svc_next_round.get_feed("ut_bob", bob_pid, "following")
	TEST_ASSERT_EQUAL(feed_after_unlike["posts"][length(feed_after_unlike["posts"])]["likes_count"], 0, "Like count must not grow by re-liking in a new round")
	var/list/revote = svc_next_round.vote_comment("ut_alice", c_high["comment_id"], 1)
	TEST_ASSERT(revote["ok"] && revote["my_vote"] == 0, "A comment vote must persist across rounds: voting again next round removes it")

	// Runda niekanoniczna: polubienia, głosy, obserwacje i blokady nie zapisują się
	CONFIG_SET(flag/aquila_persistence_non_canon, TRUE)
	TEST_ASSERT(!svc.toggle_like("ut_alice", target_pid)["ok"], "Likes must be blocked in a non-canon round")
	TEST_ASSERT(!svc.vote_comment("ut_bob", c_high["comment_id"], 1)["ok"], "Comment votes must be blocked in a non-canon round")
	TEST_ASSERT(!svc.toggle_follow(alice_pid, bob_pid)["ok"], "Follows must be blocked in a non-canon round")
	TEST_ASSERT(!svc.toggle_block("ut_alice", bob_pid)["ok"], "Blocks must be blocked in a non-canon round")
	CONFIG_SET(flag/aquila_persistence_non_canon, FALSE)

	// Blokowanie Alice przez Boba ukrywa posty Alice i usuwa follow
	TEST_ASSERT(svc.toggle_block("ut_bob", alice_pid, "Test blokady")["blocked"], "Bob blocking Alice should succeed")
	TEST_ASSERT_EQUAL(length(svc.get_following_ids(bob_pid)), 0, "Blocking profile should automatically remove follow relation")
	TEST_ASSERT_EQUAL(svc.get_feed("ut_bob", bob_pid, "all")["total"], 0, "Blocked author posts must be hidden from blocker feed")
	TEST_ASSERT(!svc.toggle_block("ut_bob", alice_pid)["blocked"], "Second block toggle should unblock Alice")
	TEST_ASSERT_EQUAL(svc.get_feed("ut_bob", bob_pid, "all")["total"], 3, "Unblocked author posts must reappear")

	// --- 6. Moderacja admina (soft-delete + restore) ---
	TEST_ASSERT(!svc.delete_post("ut_bob", target_pid, FALSE)["ok"], "Non-owner non-admin cannot delete Alice's post")
	TEST_ASSERT(svc.delete_post("ut_mod", target_pid, TRUE)["ok"], "Admin moderation delete should succeed")
	var/list/feed_public = svc.get_feed("ut_bob", bob_pid, "all")
	TEST_ASSERT_EQUAL(feed_public["total"], 2, "Soft-deleted post must be hidden in public feed")
	var/list/feed_mod = svc.get_feed("ut_mod", null, "moderation", null, null, 1, 25, TRUE)
	TEST_ASSERT_EQUAL(feed_mod["total"], 4, "Moderation feed with include_deleted must show all posts including expired/hidden")
	TEST_ASSERT(svc.restore_post("ut_mod", target_pid, TRUE)["ok"], "Admin restore_post should succeed")
	TEST_ASSERT_EQUAL(svc.get_feed("ut_bob", bob_pid, "all")["total"], 3, "Restored post must be visible again")
	TEST_ASSERT(!svc.restore_post("ut_mod", post_leg["post_id"], TRUE)["ok"], "Restoring an expired post must be refused, it would not return to the feed")

	// Uchwyt o pełnej długości (32 znaki) zachowuje ostatni znak
	var/long_handle = svc.sanitize_handle("[repeat_string(31, "a")]b")
	TEST_ASSERT_EQUAL(long_handle, "[repeat_string(31, "a")]b", "A valid 32-character handle must keep its last character")

	// Limit sprawdzany przed zapisem zdjęcia (Alice ma już 3 wpisy w tej rundzie)
	TEST_ASSERT(istext(svc.post_limit_error("ut_alice")), "post_limit_error should report the used up round limit before the photo is stored")

	// Plik stanu, którego nie da się odczytać (np. nowsza wersja), nie może zostać nadpisany pustym stanem
	var/future_file = "[AQUILA_PERSISTENCE_GLOBAL_DIR]_ut_syndimatic_future.json"
	cleanup_files += future_file
	cleanup_files += "[future_file].bak"
	TEST_ASSERT(aquila_persistence_write_json(future_file, list("posts" = list()), 2), "Writing a version 2 state file should succeed")
	var/datum/syndimatic_service/svc_future = new()
	svc_future.fallback_file = future_file
	TEST_ASSERT(!svc_future.upsert_profile("ut_carol", 1, "carol_nsv", "Carol")["ok"], "An unreadable state file must refuse writes")
	TEST_ASSERT(islist(aquila_persistence_read_json(future_file, 2)), "The unreadable (version 2) state file must stay untouched")

	// --- 6b. Bez bazy (brak GLOB.round_id) rundy liczy plik stanu, więc wpisy bez profilu wygasają ---
	var/rounds_file = "[AQUILA_PERSISTENCE_GLOBAL_DIR]_ut_syndimatic_rounds.json"
	cleanup_files += rounds_file
	cleanup_files += "[rounds_file].bak"
	var/datum/syndimatic_service/svc_rounds = new()
	svc_rounds.fallback_file = rounds_file
	if(svc_rounds.uses_json_round_counter())
		var/list/anon_post = svc_rounds.create_post("ut_anon", null, id_a, "Anonim bez bazy", "Atlas", TRUE, TRUE)
		TEST_ASSERT(anon_post["ok"], "Anonymous post without a database should succeed")
		for(var/i in 1 to SYNDIMATIC_LEGACY_POST_LIFETIME - 1)
			svc_rounds.purge_expired_posts()
		TEST_ASSERT_EQUAL(svc_rounds.get_feed("ut_bob", null, "all")["total"], 1, "Anonymous post should stay visible before its lifetime ends")
		svc_rounds.purge_expired_posts()
		TEST_ASSERT_EQUAL(svc_rounds.get_feed("ut_bob", null, "all")["total"], 0, "Anonymous post must expire after SYNDIMATIC_LEGACY_POST_LIFETIME rounds without a database")

	// --- 7. Preinstalacja programu PDA Syndimatic ---
	var/obj/item/modular_computer/tablet/pda/test_pda = allocate(/obj/item/modular_computer/tablet/pda, run_loc_floor_bottom_left)
	var/obj/item/computer_hardware/hard_drive/test_hdd = test_pda.all_components[MC_HDD]
	TEST_ASSERT(istype(test_hdd), "Crew PDA should have an installed hard drive")
	var/datum/computer_file/program/syndimatic/found_app = null
	for(var/datum/computer_file/program/prog in test_hdd.stored_files)
		if(istype(prog, /datum/computer_file/program/syndimatic))
			found_app = prog
			break
	TEST_ASSERT(istype(found_app), "Default PDA hard drive should preinstall Syndimatic program")
	TEST_ASSERT_EQUAL(found_app.tgui_id, "NtosSyndimatic", "Syndimatic program must point to NtosSyndimatic TGUI")

/datum/unit_test/aquila_persistence_phase4/Destroy()
	CONFIG_SET(flag/aquila_persistence_non_canon, prev_non_canon)
	var/list/ut_ckeys = list(ckey("ut_alice"), ckey("ut_bob"), ckey("ut_anon"), ckey("ut_mod"))
	for(var/k in ut_ckeys)
		GLOB.syndimatic_round_posts_by_ckey -= k
		GLOB.syndimatic_last_post_time_by_ckey -= k
	for(var/path in cleanup_files)
		fdel(path)
	if(GLOB.aquila_photos_dir_override)
		aquila_persistence_wipe_dir(GLOB.aquila_photos_dir_override)
		GLOB.aquila_photos_dir_override = null
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
