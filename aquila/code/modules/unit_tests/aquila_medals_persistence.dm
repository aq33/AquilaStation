// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

#define AQ_MEDAL_TEST_DIR "data/aquila_medals_unit_test/"

/// AQUILA - medale między rundami: zapis nadania, kasetka dla tej samej postaci, inne postacie i gracze bez medali, odebranie
/datum/unit_test/aquila_medals_persistence
	var/old_dir

/datum/unit_test/aquila_medals_persistence/Run()
	old_dir = GLOB.aq_medal_save_dir
	GLOB.aq_medal_save_dir = AQ_MEDAL_TEST_DIR
	fdel(AQ_MEDAL_TEST_DIR)

	var/mob/living/carbon/human/captain = allocate(/mob/living/carbon/human)
	captain.real_name = "Kapitan Testowy"
	var/mob/living/carbon/human/hero = allocate(/mob/living/carbon/human)
	hero.real_name = "Jan Bohater"
	var/obj/item/clothing/accessory/medal/silver/valor/medal = allocate(/obj/item/clothing/accessory/medal/silver/valor)

	// Nadanie (hak z przypinania) zapisuje wpis
	medal.aq_record_persistent(hero, captain, "Za odwagę na mostku", "aqmedaltest")
	var/list/entries = aq_load_medals("aqmedaltest")
	TEST_ASSERT_EQUAL(length(entries), 1, "Medal was not saved")
	var/list/entry = entries[1]
	TEST_ASSERT_EQUAL(entry["character"], "Jan Bohater", "Wrong character saved")
	TEST_ASSERT_EQUAL(entry["medal"], "[/obj/item/clothing/accessory/medal/silver/valor]", "Wrong medal type saved")
	TEST_ASSERT_EQUAL(entry["reason"], "Za odwagę na mostku", "Wrong reason saved")
	TEST_ASSERT_EQUAL(entry["commender"], "Kapitan Testowy", "Wrong commender saved")

	// Pośmiertnie: gracz wyszedł z ciała jako duch, ckey ma tylko umysł
	var/mob/living/carbon/human/fallen = allocate(/mob/living/carbon/human)
	fallen.real_name = "Anna Poległa"
	fallen.mind_initialize()
	fallen.mind.key = "aqmedalghost"
	var/obj/item/clothing/accessory/medal/silver/valor/posthumous = allocate(/obj/item/clothing/accessory/medal/silver/valor)
	posthumous.aq_record_persistent(fallen, captain, "Za poświęcenie")
	TEST_ASSERT_EQUAL(length(aq_load_medals("aqmedalghost")), 1, "A medal pinned to a body left by its ghost was not saved")

	// Nowa „runda”: ta sama postać dostaje kasetkę z medalem, inna postać tego gracza i inny gracz nic
	var/obj/item/storage/lockbox/medal/aq_personal/box = aq_build_medal_box("aqmedaltest", "Jan Bohater", get_turf(hero))
	TEST_ASSERT(box, "No medal box for the awarded character")
	var/obj/item/clothing/accessory/medal/silver/valor/restored = locate() in box
	TEST_ASSERT(restored, "Medal box does not contain the saved medal")
	TEST_ASSERT(restored.commended, "Restored medal could be commended again")
	TEST_ASSERT(findtext(restored.desc, "Za odwagę na mostku"), "Restored medal lost its reason")
	TEST_ASSERT(!SEND_SIGNAL(box, COMSIG_IS_STORAGE_LOCKED), "Personal medal box is locked")
	qdel(box)
	TEST_ASSERT(isnull(aq_build_medal_box("aqmedaltest", "Inna Postać", get_turf(hero))), "Another character of the same player got the medals")
	TEST_ASSERT(isnull(aq_build_medal_box("ktosinny", "Jan Bohater", get_turf(hero))), "Another player's character with the same name got the medals")

	// Limit wpisów na gracza
	for(var/i in 1 to 55)
		aq_save_medal("aqmedaltest", "Jan Bohater", medal, "nr [i]", "Kapitan Testowy")
	entries = aq_load_medals("aqmedaltest")
	TEST_ASSERT_EQUAL(length(entries), 50, "Medal file is not capped")
	entry = entries[length(entries)]
	TEST_ASSERT_EQUAL(entry["reason"], "nr 55", "Newest medal fell out instead of the oldest")

	// Odebranie wpisu (jak verb admina)
	var/index = aq_medal_entry_index(entries, entry)
	TEST_ASSERT_EQUAL(index, 50, "Entry lookup failed")
	entries.Cut(index, index + 1)
	aq_write_medals("aqmedaltest", entries)
	TEST_ASSERT_EQUAL(length(aq_load_medals("aqmedaltest")), 49, "Revoked medal is still saved")
	TEST_ASSERT(!fexists("[AQ_MEDAL_TEST_DIR]aqmedaltest.json.new"), "A finished save left its pending file behind")
	// Przerwany zapis: stary plik już usunięty, nowa treść czeka tylko w pliku .new
	fcopy("[AQ_MEDAL_TEST_DIR]aqmedaltest.json", "[AQ_MEDAL_TEST_DIR]aqmedaltest.json.new")
	fdel("[AQ_MEDAL_TEST_DIR]aqmedaltest.json")
	TEST_ASSERT_EQUAL(length(aq_load_medals("aqmedaltest")), 49, "An interrupted save lost the medal history")
	// Kolejny zapis po takim odzyskaniu najpierw przywraca plik główny, więc .new nie jest już jedyną kopią
	aq_write_medals("aqmedalother", list())
	var/list/recovered = aq_load_medals("aqmedaltest")
	aq_write_medals("aqmedaltest", recovered)
	TEST_ASSERT(fexists("[AQ_MEDAL_TEST_DIR]aqmedaltest.json"), "Saving after a recovery left no main medal file")
	TEST_ASSERT_EQUAL(length(aq_load_medals("aqmedaltest")), 49, "Saving after a recovery lost the medal history")
	TEST_ASSERT(!aq_medal_file_text("[AQ_MEDAL_TEST_DIR]aqmedalmissing.json"), "A missing medal file counts as a good copy")
	// Odebranie ostatniego medalu usuwa plik i dopiero wtedy zgłasza sukces
	aq_write_medals("aqmedalempty", list(list("character" = "Ktoś")))
	TEST_ASSERT(aq_write_medals("aqmedalempty", list()), "Clearing the last medal didn't report success")
	TEST_ASSERT(!fexists("[AQ_MEDAL_TEST_DIR]aqmedalempty.json"), "Clearing the last medal left the medal file")
	// Stary, poprawny plik główny nie udaje nowego zapisu: liczy się treść, nie sam poprawny JSON
	var/main_path = "[AQ_MEDAL_TEST_DIR]aqmedaltest.json"
	TEST_ASSERT(!aq_medal_file_holds(main_path, json_encode(list("entries" = list()))), "An older valid medal file counts as the new save")
	// Nieudana podmiana pliku głównego: nowsza treść w .new wygrywa przy odczycie ze starym plikiem głównym
	text2file(json_encode(list("version" = 1, "entries" = list(list("character" = "Nowsza"), list("character" = "Treść")))), "[main_path].new")
	TEST_ASSERT_EQUAL(length(aq_load_medals("aqmedaltest")), 2, "An older main medal file won over the newer pending save")

/datum/unit_test/aquila_medals_persistence/Destroy()
	fdel(AQ_MEDAL_TEST_DIR)
	if(old_dir)
		GLOB.aq_medal_save_dir = old_dir
	return ..()

#undef AQ_MEDAL_TEST_DIR
#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
