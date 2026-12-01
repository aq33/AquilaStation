/**
 * AQUILA - Archiwum dokumentów między rundami (pomysł z Aurorastation/Aurora.3#23456, wersja prosta, bez kodu z oryginału).
 *
 * Każda szafka na dokumenty postawiona z mapy pamięta swoje kartki i teczki z kartkami: na koniec rundy zapis trafia do
 * data/filing_archive/<mapa>.json, a w następnej rundzie ta sama szafka (ten sam typ i to samo pole mapy, piętro liczone
 * wśród poziomów statku) dostaje je z powrotem. Kartka pamięta tytuł, kolor, treść, wypełnione pola (też podpisy)
 * i pieczątki. Inna mapa ma własny plik, więc zmiana okrętu po prostu zaczyna z mapą bez starych papierów.
 *
 * - Zapis zastępuje kartki i zwykłe teczki, które szafka dostała z mapy (zapis już je ma, jeśli nikt ich nie wyjął),
 *   więc papiery z mapy się nie mnożą. Inne rzeczy z mapy (np. tajne dokumenty) zostają w szafce bez zmian.
 * - Czyste kartki (bez treści, pól, pieczątek i własnego tytułu) nie są zapisywane, a czyste kartki z mapy zostają.
 * - Szafka zniszczona w rundzie nie ma wpisu w nowym zapisie: w następnej rundzie stoi z tym, co ma na mapie.
 * - Limity: FILING_ARCHIVE_MAX_PAPERS kartek na szafkę (kartki w teczkach się liczą), FILING_ARCHIVE_MAX_TEXT znaków
 *   treści i pól na kartkę, FILING_ARCHIVE_MAX_STAMPS pieczątek na kartkę. Nadwyżka nie jest zapisywana.
 * - Bez braków papieru i tonera, bez nowych przedmiotów. Szafki z kartotekami ochrony, medycznymi i umowami
 *   co rundę tworzą akta od nowa, więc nie są archiwizowane. Umowy (piekielne, pracownicze) nie są zapisywane.
 * Wzór trwałości: ryciny (aquila/code/datums/memory/engraving.dm) i trwała struktura statku (ship_structure.dm).
 */

#define FILING_ARCHIVE_DIR "data/filing_archive/"
#define FILING_ARCHIVE_VERSION 1
/// Ile kartek (także w teczkach) zapisuje jedna szafka
#define FILING_ARCHIVE_MAX_PAPERS 20
/// Ile znaków treści i pól zapisuje jedna kartka
#define FILING_ARCHIVE_MAX_TEXT 3000
/// Ile pieczątek zapisuje jedna kartka
#define FILING_ARCHIVE_MAX_STAMPS 10
/// Długość zapisanego tytułu kartki albo teczki
#define FILING_ARCHIVE_MAX_NAME 100

/// Szafki z mapy objęte archiwum w tej rundzie: klucz => szafka
GLOBAL_LIST_EMPTY(filing_archive_cabinets)
/// Zapis z poprzedniej rundy (klucz => dane szafki), wczytywany przy pierwszej szafce z mapy
GLOBAL_LIST(filing_archive_saved)

/obj/structure/filingcabinet
	/// Czy szafka zapisuje dokumenty między rundami
	var/aq_archive = TRUE
	/// Stały identyfikator szafki w archiwum (typ, pole i poziom statku z mapy), null = szafka spoza mapy
	var/aq_archive_key

/obj/structure/filingcabinet/security
	aq_archive = FALSE

/obj/structure/filingcabinet/medical
	aq_archive = FALSE

/obj/structure/filingcabinet/employment
	aq_archive = FALSE

/obj/structure/filingcabinet/Initialize(mapload)
	. = ..()
	if(!mapload || !aq_archive)
		return
	var/key = filing_archive_key(src)
	if(!key)
		return
	aq_archive_key = key
	GLOB.filing_archive_cabinets[key] = src
	var/list/saved = filing_archive_saved_entries()[key]
	if(islist(saved))
		aq_archive_restore(saved)

/obj/structure/filingcabinet/Destroy()
	if(aq_archive_key && GLOB.filing_archive_cabinets[aq_archive_key] == src)
		GLOB.filing_archive_cabinets -= aq_archive_key
	return ..()

/obj/structure/filingcabinet/examine(mob/user)
	. = ..()
	if(aq_archive_key)
		. += "<span class='notice'>To szafka archiwum: kartki i teczki z kartkami zostają w niej do następnej zmiany (do [FILING_ARCHIVE_MAX_PAPERS] kartek).</span>"

/// Klucz szafki z mapy: typ, pole i numer poziomu wśród poziomów statku. Null poza statkiem.
/proc/filing_archive_key(obj/structure/filingcabinet/cabinet)
	var/turf/place = get_turf(cabinet)
	if(!place)
		return null
	var/list/ship_levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	var/level_index = ship_levels.Find(place.z)
	if(!level_index)
		return null
	var/base_key = "[cabinet.type]|[place.x]|[place.y]|[level_index]"
	. = base_key
	// kilka takich samych szafek na jednym polu
	var/copy = 1
	while(GLOB.filing_archive_cabinets[.])
		copy++
		. = "[base_key]|[copy]"

/// Plik archiwum bieżącej mapy
/proc/filing_archive_path()
	return "[FILING_ARCHIVE_DIR][ckey(SSmapping.config?.map_path || "default")].json"

/// Zapis z poprzedniej rundy dla bieżącej mapy (wczytany raz)
/proc/filing_archive_saved_entries()
	if(isnull(GLOB.filing_archive_saved))
		GLOB.filing_archive_saved = filing_archive_read(filing_archive_path())
	return GLOB.filing_archive_saved

/// Czy kartka trafia do archiwum
/proc/filing_archive_paper_allowed(obj/item/paper/paper)
	return istype(paper) && !istype(paper, /obj/item/paper/contract)

/// Czy teczka trafia do archiwum: tylko zwykłe teczki, bez teczek z tajnymi dokumentami
/proc/filing_archive_folder_allowed(obj/item/folder/folder)
	return istype(folder) && (folder.type in list(/obj/item/folder, /obj/item/folder/blue, /obj/item/folder/red, /obj/item/folder/yellow, /obj/item/folder/white))

/// Kartka jako dane do zapisu, z limitami treści i pieczątek
/proc/filing_archive_paper_data(obj/item/paper/paper)
	var/list/data = list("name" = copytext_char("[paper.name]", 1, FILING_ARCHIVE_MAX_NAME + 1))
	if(istext(paper.color))
		data["color"] = paper.color
	var/budget = FILING_ARCHIVE_MAX_TEXT
	var/list/texts = list()
	for(var/datum/paper_input/input as anything in paper.raw_text_inputs)
		if(budget <= 0)
			break
		var/text = copytext_char("[input.raw_text]", 1, budget + 1)
		budget -= length_char(text)
		texts += list(list(text, input.font, input.colour, input.bold))
	if(length(texts))
		data["text"] = texts
	var/list/fields = list()
	for(var/datum/paper_field/field as anything in paper.raw_field_input_data)
		if(budget <= 0)
			break
		var/text = copytext_char("[field.field_data.raw_text]", 1, budget + 1)
		budget -= length_char(text)
		fields += list(list(field.field_index, text, field.field_data.font, field.field_data.colour, field.field_data.bold, field.is_signature))
	if(length(fields))
		data["fields"] = fields
	var/list/stamps = list()
	for(var/i in 1 to min(LAZYLEN(paper.raw_stamp_data), FILING_ARCHIVE_MAX_STAMPS))
		var/datum/paper_stamp/stamp = paper.raw_stamp_data[i]
		stamps += list(list(stamp.class, stamp.stamp_x, stamp.stamp_y, stamp.rotation, LAZYACCESS(paper.stamp_cache, i)))
	if(length(stamps))
		data["stamps"] = stamps
	return data

/// Odtwarza kartkę z zapisu
/proc/filing_archive_make_paper(list/data, atom/destination)
	var/obj/item/paper/paper = new /obj/item/paper(destination)
	if(istext(data["name"]) && length(data["name"]))
		paper.name = copytext_char(data["name"], 1, FILING_ARCHIVE_MAX_NAME + 1)
	if(istext(data["color"]))
		paper.color = data["color"]
	var/budget = FILING_ARCHIVE_MAX_TEXT
	for(var/list/input in data["text"])
		if(length(input) < 4 || !istext(input[1]) || budget <= 0)
			continue
		var/text = copytext_char(input[1], 1, budget + 1)
		budget -= length_char(text)
		paper.add_raw_text(text, input[2], input[3], input[4])
	for(var/list/field in data["fields"])
		if(!islist(field) || length(field) < 6 || budget <= 0)
			continue
		// Indeks pola z okna TGUI jest tekstem ("0"), z kodu liczbą: oba są poprawne, typ zostaje jak w oryginale
		var/valid_index = isnum(field[1]) || (istext(field[1]) && !isnull(text2num(field[1])))
		if(!valid_index || !istext(field[2]))
			continue
		var/text = copytext_char(field[2], 1, budget + 1)
		budget -= length_char(text)
		LAZYADD(paper.raw_field_input_data, new /datum/paper_field(field[1], text, field[3], field[4], field[5], field[6]))
	var/stamp_count = 0
	for(var/list/stamp in data["stamps"])
		if(length(stamp) < 5 || !istext(stamp[1]) || stamp_count >= FILING_ARCHIVE_MAX_STAMPS)
			continue
		stamp_count++
		if(istext(stamp[5]))
			paper.add_stamp(stamp[1], stamp[2], stamp[3], stamp[4], stamp[5])
		else
			LAZYADD(paper.raw_stamp_data, new /datum/paper_stamp(stamp[1], stamp[2], stamp[3], stamp[4]))
	paper.update_appearance()
	return paper

/// Zawartość szafki do zapisu, w kolejności z szafki. Lista jest płaska (rust_g odrzuca głęboko zagnieżdżony JSON):
/// wpis teczki ("folder" = typ), a za nim jej kartki z "in_folder".
/obj/structure/filingcabinet/proc/aq_archive_serialize()
	var/list/items = list()
	var/papers_left = FILING_ARCHIVE_MAX_PAPERS
	for(var/obj/item/thing in contents)
		if(papers_left <= 0)
			break
		if(istype(thing, /obj/item/paper))
			if(!filing_archive_paper_allowed(thing) || filing_archive_paper_blank(thing))
				continue
			items += list(filing_archive_paper_data(thing))
			papers_left--
		else if(filing_archive_folder_allowed(thing))
			items += list(list("folder" = "[thing.type]", "name" = copytext_char("[thing.name]", 1, FILING_ARCHIVE_MAX_NAME + 1)))
			for(var/obj/item/paper/paper in thing)
				if(papers_left <= 0)
					break
				if(!filing_archive_paper_allowed(paper) || filing_archive_paper_blank(paper))
					continue
				var/list/paper_data = filing_archive_paper_data(paper)
				paper_data["in_folder"] = TRUE
				items += list(paper_data)
				papers_left--
	return items

/// Czysta kartka bez tytułu: nie trafia do archiwum, a kartki z mapy tego rodzaju zostają w szafce
/proc/filing_archive_paper_blank(obj/item/paper/paper)
	return !LAZYLEN(paper.raw_text_inputs) && !LAZYLEN(paper.raw_field_input_data) && !LAZYLEN(paper.raw_stamp_data) && paper.name == initial(paper.name)

/// Wstawia do szafki dokumenty z zapisu. Zapisane już kartki i zwykłe teczki z mapy ustępują zapisowi,
/// czyste kartki i reszta zawartości zostają.
/obj/structure/filingcabinet/proc/aq_archive_restore(list/items)
	for(var/obj/item/thing in contents)
		if(istype(thing, /obj/item/paper))
			if(filing_archive_paper_allowed(thing) && !filing_archive_paper_blank(thing))
				qdel(thing)
		else if(filing_archive_folder_allowed(thing))
			for(var/obj/item/inner in thing)
				// Czyste kartki z teczki nie są w zapisie, więc zostają w szafce jak inne czyste kartki z mapy
				if(!filing_archive_paper_allowed(inner) || filing_archive_paper_blank(inner))
					inner.forceMove(src)
			qdel(thing)
	var/papers_left = FILING_ARCHIVE_MAX_PAPERS
	var/obj/item/folder/current_folder
	for(var/list/item in items)
		if(item["folder"])
			current_folder?.update_appearance()
			var/folder_type = text2path(item["folder"])
			if(!(folder_type in list(/obj/item/folder, /obj/item/folder/blue, /obj/item/folder/red, /obj/item/folder/yellow, /obj/item/folder/white)))
				folder_type = /obj/item/folder
			current_folder = new folder_type(src)
			if(istext(item["name"]) && length(item["name"]))
				current_folder.name = copytext_char(item["name"], 1, FILING_ARCHIVE_MAX_NAME + 1)
			continue
		if(papers_left <= 0)
			continue
		papers_left--
		if(!item["in_folder"])
			current_folder?.update_appearance()
			current_folder = null
		filing_archive_make_paper(item, current_folder || src)
	current_folder?.update_appearance()

/// Wczytuje plik archiwum: klucz szafki => dane. Brak pliku, zły plik albo stara wersja = pusta lista.
/proc/filing_archive_read(path)
	if(!fexists(path))
		return list()
	var/json_text = rustg_file_read(path)
	if(!rustg_json_is_valid(json_text))
		log_world("Filing archive: [path] is not valid JSON, starting with an empty archive")
		return list()
	var/list/json = json_decode(json_text)
	if(!islist(json) || json["version"] != FILING_ARCHIVE_VERSION || !islist(json["cabinets"]))
		return list()
	return json["cabinets"]

/// Zapisuje szafki (klucz => szafka) do pliku. Zniszczone szafki nie mają wpisu. Zwraca liczbę zapisanych szafek.
/proc/filing_archive_write(path, list/cabinets)
	var/list/entries = list()
	for(var/key in cabinets)
		var/obj/structure/filingcabinet/cabinet = cabinets[key]
		if(QDELETED(cabinet))
			continue
		entries[key] = cabinet.aq_archive_serialize()
	if(fexists(path))
		fdel(path)
	if(!length(entries))
		return 0
	// rust_g pisze od razu (plik BYOND z << bywa buforowany do końca procesu)
	rustg_file_write(json_encode(list("version" = FILING_ARCHIVE_VERSION, "cabinets" = entries)), path)
	return length(entries)

/datum/controller/subsystem/persistence/CollectData()
	. = ..()
	var/saved = filing_archive_write(filing_archive_path(), GLOB.filing_archive_cabinets)
	log_world("Filing archive: saved [saved] filing cabinets on map [SSmapping.config?.map_name]")

#undef FILING_ARCHIVE_DIR
#undef FILING_ARCHIVE_VERSION
#undef FILING_ARCHIVE_MAX_PAPERS
#undef FILING_ARCHIVE_MAX_TEXT
#undef FILING_ARCHIVE_MAX_STAMPS
#undef FILING_ARCHIVE_MAX_NAME
