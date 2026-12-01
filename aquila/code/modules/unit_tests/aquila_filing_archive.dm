// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Plik zapisu testu (nie plik archiwum mapy)
#define FILING_ARCHIVE_TEST_PATH "data/aquila_test_filing_archive.json"

/// AQUILA - archiwum dokumentów: zawartość szafki zapisana do pliku wraca do szafki o tym samym kluczu, z limitami
/datum/unit_test/aquila_filing_archive

/datum/unit_test/aquila_filing_archive/Run()
	var/turf/T = run_loc_floor_bottom_left
	var/obj/structure/filingcabinet/cabinet = allocate(/obj/structure/filingcabinet, T)
	var/obj/structure/filingcabinet/full_cabinet = allocate(/obj/structure/filingcabinet, T)
	var/obj/structure/filingcabinet/destroyed_cabinet = allocate(/obj/structure/filingcabinet, T)

	// Kartka z tytułem, treścią, polem z podpisem i pieczątką
	var/obj/item/paper/report = new(cabinet)
	report.name = "kartka - 'Raport z mostka'"
	report.color = "#ffeedd"
	report.add_raw_text("Raport: \[___\] kapitan", "Verdana", "#000000", TRUE)
	report.add_field_input(1, "%sign", "Verdana", "#000000", FALSE, "Jan Kowalski")
	report.add_field_input("0", "Dział ochrony", "Verdana", "#000000", FALSE, null) // indeks z okna TGUI jest tekstem
	report.add_stamp("paper121x54 stamp-cap", 10, 20, 90, "stamp-cap")
	// Teczka z kartką, pusta kartka i rzecz, która nie jest dokumentem
	var/obj/item/folder/blue/folder = new(cabinet)
	folder.name = "teczka - 'Akta'"
	var/obj/item/paper/in_folder = new(folder)
	in_folder.add_raw_text("Tajne akta", null, null, FALSE)
	new /obj/item/paper(cabinet)
	new /obj/item/pen(cabinet)
	// Bardzo długa kartka: treść ponad limit się nie zapisuje
	var/obj/item/paper/long_paper = new(cabinet)
	long_paper.add_raw_text(random_string(5000, GLOB.alphabet), null, null, FALSE)
	long_paper.add_raw_text("drugi wpis", null, null, FALSE)
	// Szafka z nadmiarem kartek
	for(var/i in 1 to 25)
		var/obj/item/paper/extra = new(full_cabinet)
		extra.add_raw_text("Kartka [i]", null, null, FALSE)
	new /obj/item/paper(destroyed_cabinet)

	var/list/cabinets = list("cabinet" = cabinet, "full" = full_cabinet, "destroyed" = destroyed_cabinet)
	qdel(destroyed_cabinet)
	fdel(FILING_ARCHIVE_TEST_PATH)
	TEST_ASSERT_EQUAL(filing_archive_write(FILING_ARCHIVE_TEST_PATH, cabinets), 2, "Wrong number of cabinets written to the archive")
	// rust_g odrzuca zbyt głęboko zagnieżdżony JSON, a bez tego archiwum wczytałoby się puste
	TEST_ASSERT(rustg_json_is_valid(rustg_file_read(FILING_ARCHIVE_TEST_PATH)), "The archive file is not accepted by rustg_json_is_valid")
	var/list/saved = filing_archive_read(FILING_ARCHIVE_TEST_PATH)
	fdel(FILING_ARCHIVE_TEST_PATH)
	TEST_ASSERT(islist(saved["cabinet"]) && islist(saved["full"]), "Saved cabinets are missing from the archive file")
	TEST_ASSERT(!("destroyed" in saved), "A cabinet destroyed during the round still has an archive entry")

	// Nowa szafka z tym samym kluczem: zapisane kartki z mapy ustępują zapisowi, czyste kartki i inne rzeczy zostają
	var/obj/structure/filingcabinet/restored = allocate(/obj/structure/filingcabinet, T)
	var/obj/item/paper/map_paper = new(restored)
	map_paper.add_raw_text("Instrukcja z mapy", null, null, FALSE)
	var/obj/item/paper/map_blank = new(restored)
	var/obj/item/stamp/map_stamp = new(restored)
	var/obj/item/folder/map_folder = new(restored)
	var/obj/item/paper/map_folder_blank = new(map_folder)
	restored.aq_archive_restore(saved["cabinet"])
	TEST_ASSERT(QDELETED(map_folder), "A plain folder from the map stayed next to the archived folders")
	TEST_ASSERT(!QDELETED(map_folder_blank) && map_folder_blank.loc == restored, "A blank paper from a map folder was lost with the folder")
	TEST_ASSERT(QDELETED(map_paper), "A written paper from the map stayed next to the archived papers")
	TEST_ASSERT(map_blank.loc == restored, "A blank paper from the map was removed by the archive")
	TEST_ASSERT(map_stamp.loc == restored, "A non-document item from the map was removed by the archive")

	// Uszkodzony zapis z pustym polem nie przerywa odtwarzania kartki (wcześniej field[1] na pustej liście)
	var/obj/item/paper/broken_fields = filing_archive_make_paper(list("name" = "Uszkodzona", "fields" = list(list(), list("0"))), T)
	TEST_ASSERT(istype(broken_fields) && broken_fields.name == "Uszkodzona", "A saved paper with an empty field was not restored")
	TEST_ASSERT(!LAZYLEN(broken_fields.raw_field_input_data), "A broken field was restored")
	qdel(broken_fields)

	var/list/obj/item/paper/papers = list()
	var/obj/item/folder/restored_folder
	for(var/obj/item/thing in restored)
		if(istype(thing, /obj/item/paper) && thing != map_blank && thing != map_folder_blank)
			papers += thing
		else if(istype(thing, /obj/item/folder))
			restored_folder = thing
	TEST_ASSERT_EQUAL(length(papers), 2, "Wrong number of loose papers restored (report and long, the blank one is not archived)")
	var/obj/item/paper/restored_report = papers[1]
	TEST_ASSERT_EQUAL(restored_report.name, "kartka - 'Raport z mostka'", "Paper title was not restored")
	TEST_ASSERT_EQUAL(restored_report.color, "#ffeedd", "Paper colour was not restored")
	TEST_ASSERT(findtext(restored_report.get_raw_text(), "Raport:"), "Paper text was not restored")
	var/datum/paper_input/first_input = restored_report.raw_text_inputs[1]
	TEST_ASSERT(first_input.bold && first_input.font == "Verdana", "Text font and bold were not restored")
	TEST_ASSERT_EQUAL(restored_report.input_field_count, 1, "The input field count was not rebuilt")
	TEST_ASSERT_EQUAL(LAZYLEN(restored_report.raw_field_input_data), 2, "The signed field and the field with a text index were not both restored")
	var/datum/paper_field/text_field = restored_report.raw_field_input_data[2]
	TEST_ASSERT(text_field.field_index == "0" && text_field.field_data.raw_text == "Dział ochrony", "The field with a text index lost its content")
	var/datum/paper_field/field = restored_report.raw_field_input_data[1]
	TEST_ASSERT(field.is_signature && field.field_data.raw_text == "Jan Kowalski", "The signature was not restored")
	TEST_ASSERT_EQUAL(LAZYLEN(restored_report.raw_stamp_data), 1, "The stamp was not restored")
	var/datum/paper_stamp/stamp = restored_report.raw_stamp_data[1]
	TEST_ASSERT(stamp.class == "paper121x54 stamp-cap" && stamp.stamp_x == 10 && stamp.rotation == 90, "Stamp data was not restored")
	TEST_ASSERT("stamp-cap" in restored_report.stamp_cache, "The stamp overlay was not restored")

	TEST_ASSERT(istype(restored_folder, /obj/item/folder/blue), "The blue folder was not restored")
	TEST_ASSERT_EQUAL(restored_folder.name, "teczka - 'Akta'", "Folder title was not restored")
	var/obj/item/paper/restored_in_folder = locate() in restored_folder
	TEST_ASSERT(restored_in_folder && findtext(restored_in_folder.get_raw_text(), "Tajne akta"), "The paper inside the folder was not restored")

	var/obj/item/paper/restored_long = papers[2]
	TEST_ASSERT(restored_long.get_total_length() == 3000, "The archive kept [restored_long.get_total_length()] characters of one paper instead of the 3000 limit")
	TEST_ASSERT(!findtext(restored_long.get_raw_text(), "drugi wpis"), "Text past the per-paper limit was archived")

	var/obj/structure/filingcabinet/restored_full = allocate(/obj/structure/filingcabinet, T)
	restored_full.aq_archive_restore(saved["full"])
	var/restored_count = 0
	for(var/obj/item/paper/paper in restored_full)
		restored_count++
	TEST_ASSERT_EQUAL(restored_count, 20, "A cabinet over the limit restored the wrong number of papers")

	// Pusty zapis szafki (wszystko wyjęte) też zastępuje kartki z mapy
	var/obj/structure/filingcabinet/emptied = allocate(/obj/structure/filingcabinet, T)
	var/obj/item/paper/emptied_map_paper = new(emptied)
	emptied_map_paper.add_raw_text("Stary rozkaz", null, null, FALSE)
	emptied.aq_archive_restore(list())
	TEST_ASSERT(QDELETED(emptied_map_paper), "An emptied archived cabinet got its map papers back")

	// Szafki z kartotekami tworzą akta co rundę i nie są archiwizowane
	var/obj/structure/filingcabinet/security/records = allocate(/obj/structure/filingcabinet/security, T)
	TEST_ASSERT(!records.aq_archive, "The security records cabinet is archived")

#undef FILING_ARCHIVE_TEST_PATH
#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
