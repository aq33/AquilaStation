/*
 * #25: Kolekcjonerskie karty Aquila NSV, paczki boosterów, kulki z pluszakami, osobisty klaser oraz Quirk „Kolekcjoner Kart”.
 * Zapis powiązany wyłącznie z parą (owner_ckey, owner_slot) w tabeli SS13_character_cards
 * (z atomowym fallbackiem JSON). Karty NIGDY nie przepadają po śmierci postaci,
 * a antyduplikację zapewnia natychmiastowa synchronizacja przy wkładaniu i wyjmowaniu kart.
 */

#define AQUILA_CARDS_FALLBACK_FILE "[AQUILA_PERSISTENCE_GLOBAL_DIR]character_cards.json"
#define AQUILA_CARD_BINDER_MAX_CARDS 200
#define AQUILA_CARD_MAX_STACK 99

GLOBAL_VAR_INIT(aquila_cards_table_ready, FALSE)
/// Strażnik antyduplikacji: najwyżej 1 wydanie trwałego klasera na parę (ckey:slot) w danej rundzie.
GLOBAL_LIST_EMPTY(aquila_card_binders_issued)
/// Rejestr kolekcji na zmianę: "[plik]|ckey:slot" -> lista kart, wspólna dla wszystkich klaserów tej postaci.
GLOBAL_LIST_EMPTY(aquila_card_ledgers)
/// Rejestry kart w trakcie zapisu (klucz jak w aquila_card_ledgers). Zapytania SQL usypiają prockę, więc dwa zapisy mogłyby się wyprzedzić
GLOBAL_LIST_EMPTY(aquila_card_ledgers_saving)
GLOBAL_LIST_INIT(aquila_trading_card_catalog, aquila_init_trading_card_catalog())
GLOBAL_LIST_INIT(aquila_cards_by_rarity, aquila_init_cards_by_rarity())
/// Pluszaki do kolekcji: identyfikator „plush:<ścieżka>” -> typ pluszaka
GLOBAL_LIST_INIT(aquila_plush_catalog, aquila_init_plush_catalog())

/// Identyfikator pluszaka w kolekcji (mieści się w kolumnie card_id: VARCHAR(64)).
/proc/aquila_plush_collection_id(plush_type)
	return "plush:[replacetext("[plush_type]", "/obj/item/toy/plush/", "")]"

/**
 * Pula pluszaków do kulek i klasera: wszystkie pluszaki poza tymi, które nie są zwykłą zabawką.
 * Losowe pluszaki same zmieniają się w inny typ, suchy karp po zmoczeniu wypuszcza żywego karpia,
 * a pluszowa Nar'Sie liczy się jako inwokator runów kultu (jej smutna wersja zostaje w puli).
 */
/proc/aquila_init_plush_catalog()
	var/list/excluded = list(
		/obj/item/toy/plush/random,
		/obj/item/toy/plush/moth/random,
		/obj/item/toy/plush/carpplushie/dehy_carp,
		/obj/item/toy/plush/narplush,
	)
	var/list/catalog = list()
	for(var/plush_type in subtypesof(/obj/item/toy/plush) - excluded)
		catalog[aquila_plush_collection_id(plush_type)] = plush_type
	return catalog

/// Czy identyfikator należy do kolekcji (karta albo pluszak).
/proc/aquila_collection_is_valid(entry_id)
	return (entry_id in GLOB.aquila_trading_card_catalog) || (entry_id in GLOB.aquila_plush_catalog)

/// Zwraca surowe definicje 24 kolekcjonerskich kart z uniwersum Aquila NSV.
/proc/aquila_trading_card_defs()
	return list(
		// 10 Pospolitych
		list("aquila_corvette", "Okręt Klasy Aquila", "Flota Aquila", "Pospolita", 4, 6, "#64b5f6", "Niezniszczalny wół roboczy pogranicza."),
		list("munitions_shell", "Łuska Kalibru Morskiego", "Flota Aquila", "Pospolita", 5, 3, "#90a4ae", "Najpierw strzelaj, potem pytaj o IFF."),
		list("bridge_console", "Konsola Taktyczna", "Flota Aquila", "Pospolita", 3, 5, "#4dd0e1", "Migające kropki na radarze rzadko oznaczają przyjaciół."),
		list("salvage_pod", "Kapsuła Złomiarzy", "Flota Aquila", "Pospolita", 4, 4, "#a1887f", "Prowizoryczne poszycie trzyma się tylko na spawy i nadzieję."),
		list("engineering_smes", "Bateria SMES", "Załoga i Legendy", "Pospolita", 2, 7, "#ffb74d", "Gdy zgaśnie główna sieć, wciąż zostanie pięć minut światła."),
		list("chef_pan", "Żeliwna Patelnia Kucharza", "Załoga i Legendy", "Pospolita", 6, 2, "#bdbdbd", "W kuchni służy do naleśników, na korytarzu do dyskusji."),
		list("janitor_mop", "Mop Weterana", "Załoga i Legendy", "Pospolita", 3, 4, "#81c784", "Zmył ślady większej liczby kryzysów niż raporty CentComu."),
		list("medbay_cryo", "Kapsuła Krio", "Załoga i Legendy", "Pospolita", 1, 8, "#4fc3f7", "Koniec zmiany bywa jedynym skutecznym lekarstwem."),
		list("space_carp", "Ławica Karpi", "Anomalie Sektora", "Pospolita", 5, 2, "#e57373", "Głodne, zębate i zawsze za kadłubem właśnie wtedy, gdy pęknie szyba."),
		list("rusty_satchel", "Skrytka Przemytnika", "Relikty Kosmosu", "Pospolita", 4, 3, "#bcaaa4", "Pod trzecią płytką od lewej zawsze coś leży."),

		// 8 Rzadkich
		list("captain_chair", "Fotel Kapitana", "Flota Aquila", "Rzadka", 6, 7, "#ffd54f", "Kto na nim zasiada, temu znikają bezpieczniki z zapasowej skrzynki."),
		list("munitions_loader", "Weteran Działowni", "Załoga i Legendy", "Rzadka", 8, 5, "#ff8a65", "Załaduje pocisk zanim jeszcze dowódca wskaże cel."),
		list("xenobio_slime", "Złoty Szlam", "Anomalie Sektora", "Rzadka", 7, 6, "#fff176", "Albo uratuje budżet działu, albo zje połowę ambulatorium."),
		list("fishing_champion", "Król Wędkarzy", "Załoga i Legendy", "Rzadka", 5, 7, "#26a69a", "Jego okaz nigdy nie zmieści się na standardowej wadze."),
		list("ghost_signal", "Sygnał z Butelki", "Relikty Kosmosu", "Rzadka", 4, 8, "#80cbc4", "Korek pachnie solą oceanu planety sprzed dwudziestu zmian."),
		list("xeno_obelisk", "Obelisk Archeologa", "Anomalie Sektora", "Rzadka", 6, 7, "#ba68c8", "Wibruje tym mocniej, im bliżej trzymasz perłę cech."),
		list("cargo_crate", "Kontrabanda Cargo", "Flota Aquila", "Rzadka", 7, 4, "#dce775", "Budżet twierdzi, że to zamówienie środków czystości."),
		list("security_warden", "Klucz Nadzorcy", "Załoga i Legendy", "Rzadka", 6, 8, "#ef5350", "Zbrojownia otwiera się tylko wtedy, gdy alarm brzmi poważnie."),

		// 4 Epickie
		list("supermatter_core", "Kryształ Supermaterii", "Anomalie Sektora", "Epicka", 10, 6, "#ffd740", "Świeci pięknym blaskiem aż do przekroczenia tysiąca kelwinów."),
		list("borg_veteran", "Pancerny Cyborg", "Flota Aquila", "Epicka", 8, 10, "#90caf9", "Pamięta każdą usterkę kadłuba od początku tej kampanii."),
		list("syndicate_ace", "As Wywiadu Syndykatu", "Anomalie Sektora", "Epicka", 11, 5, "#d32f2f", "Zostawia po sobie tylko zhakowane łącza i pustą kasetę."),
		list("ancient_pearl", "Perła Pradawnych", "Relikty Kosmosu", "Epicka", 9, 8, "#ce93d8", "Zebrana energia nieznanej cywilizacji pulsuje chłodnym światłem."),

		// 2 Legendarne
		list("bomba_kapitan", "Legenda Dowództwa", "Relikty Kosmosu", "Legendarna", 12, 11, "#ffab00", "Twarde dowództwo, ciężki laser i bezwarunkowy szacunek na mostku."),
		list("void_leviathan", "Lewiatan Głębin", "Relikty Kosmosu", "Legendarna", 11, 12, "#7e57c2", "Nikt, kto zobaczył jego cień pod wodą, nie wrócił bez blizny."),
	)

/// Buduje słownik katalogu kart indeksowany po ID karty.
/proc/aquila_init_trading_card_catalog()
	var/list/catalog = list()
	for(var/list/row as anything in aquila_trading_card_defs())
		var/cid = row[1]
		catalog[cid] = list(
			"id" = cid,
			"title" = row[2],
			"series" = row[3],
			"rarity" = row[4],
			"atk" = row[5],
			"def" = row[6],
			"color" = row[7],
			"flavor" = row[8],
		)
	return catalog

/// Buduje niezależny indeks kart pogrupowany po rzadkości na potrzeby booster packów.
/proc/aquila_init_cards_by_rarity()
	var/list/by_rarity = list(
		"Pospolita" = list(),
		"Rzadka" = list(),
		"Epicka" = list(),
		"Legendarna" = list(),
	)
	for(var/list/row as anything in aquila_trading_card_defs())
		by_rarity[row[4]] += row[1]
	return by_rarity

// --- Warstwa zapisu SQL (SS13_character_cards) + JSON fallback ---

/// Tworzy tabelę kart kolekcjonerskich w SQL, jeśli jeszcze nie istnieje.
/proc/aquila_cards_ensure_table()
	if(!SSdbcore.IsConnected())
		return FALSE
	if(GLOB.aquila_cards_table_ready)
		return TRUE
	var/datum/DBQuery/query_create = SSdbcore.NewQuery({"
		CREATE TABLE IF NOT EXISTS [format_table_name("character_cards")] (
			`ckey` VARCHAR(64) NOT NULL,
			`slot` INT(11) UNSIGNED NOT NULL,
			`card_id` VARCHAR(64) NOT NULL,
			`foil` TINYINT(1) NOT NULL DEFAULT 0,
			`quantity` SMALLINT(5) UNSIGNED NOT NULL DEFAULT 1,
			`acquired_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
			PRIMARY KEY (`ckey`, `slot`, `card_id`, `foil`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	"})
	var/ok = query_create.Execute()
	qdel(query_create)
	GLOB.aquila_cards_table_ready = ok
	return ok

/// Wczytuje talię kart przypisaną do pary (ckey, slot) z SQL albo pliku JSON. Null, gdy odczyt się nie udał (to nie to samo co pusta kolekcja).
/proc/aquila_cards_load_for_slot(player_ckey, slot, fallback_file = AQUILA_CARDS_FALLBACK_FILE)
	if(!istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey) || !isnum(slot) || slot <= 0)
		return list()
	var/norm_ckey = ckey(player_ckey)
	var/slot_num = round(slot)

	if(fallback_file == AQUILA_CARDS_FALLBACK_FILE && SSdbcore.IsConnected() && aquila_cards_ensure_table())
		var/list/rows = list()
		var/datum/DBQuery/query = SSdbcore.NewQuery(
			"SELECT card_id, foil, quantity FROM [format_table_name("character_cards")] WHERE ckey=:ckey AND slot=:slot ORDER BY card_id ASC, foil ASC",
			list("ckey" = norm_ckey, "slot" = slot_num)
		)
		if(!query.Execute())
			qdel(query)
			return null
		while(query.NextRow())
			var/cid = query.item[1]
			if(!aquila_collection_is_valid(cid))
				continue
			rows += list(list(
				"card_id" = cid,
				"foil" = !!text2num(query.item[2]),
				"quantity" = clamp(text2num(query.item[3]) || 1, 1, AQUILA_CARD_MAX_STACK),
			))
		qdel(query)
		return rows

	if(!fexists(fallback_file) && !fexists("[fallback_file].bak"))
		return list()
	var/list/all_data = aquila_persistence_read_json(fallback_file, 1, quarantine_on_error = FALSE)
	if(!islist(all_data))
		return null
	var/list/saved = all_data["[norm_ckey]:[slot_num]"]
	return islist(saved) ? saved : list()

/// Nadpisuje stan kolekcji kart dla (ckey, slot) w SQL albo atomowym pliku JSON.
/proc/aquila_cards_save_for_slot(player_ckey, slot, list/card_rows, fallback_file = AQUILA_CARDS_FALLBACK_FILE)
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return FALSE
	if(!istext(player_ckey) || !length(player_ckey) || IS_GUEST_KEY(player_ckey) || !isnum(slot) || slot <= 0)
		return FALSE
	var/norm_ckey = ckey(player_ckey)
	var/slot_num = round(slot)
	var/list/clean_rows = list()
	if(islist(card_rows))
		for(var/list/row as anything in card_rows)
			if(!islist(row) || !aquila_collection_is_valid(row["card_id"]))
				continue
			var/qty = isnum(row["quantity"]) ? clamp(round(row["quantity"]), 0, AQUILA_CARD_MAX_STACK) : 0
			if(qty <= 0)
				continue
			clean_rows += list(list(
				"card_id" = row["card_id"],
				"foil" = !!row["foil"],
				"quantity" = qty,
			))

	if(fallback_file == AQUILA_CARDS_FALLBACK_FILE && SSdbcore.IsConnected() && aquila_cards_ensure_table())
		var/datum/DBQuery/query_del = SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("character_cards")] WHERE ckey=:ckey AND slot=:slot",
			list("ckey" = norm_ckey, "slot" = slot_num)
		)
		var/ok = query_del.Execute()
		qdel(query_del)
		if(!ok)
			return FALSE
		for(var/list/row as anything in clean_rows)
			var/datum/DBQuery/query_ins = SSdbcore.NewQuery(
				"INSERT INTO [format_table_name("character_cards")] (ckey, slot, card_id, foil, quantity) VALUES (:ckey, :slot, :card_id, :foil, :qty)",
				list(
					"ckey" = norm_ckey,
					"slot" = slot_num,
					"card_id" = row["card_id"],
					"foil" = row["foil"] ? 1 : 0,
					"qty" = row["quantity"],
				)
			)
			if(!query_ins.Execute())
				ok = FALSE
			qdel(query_ins)
		return ok

	var/list/all_data = aquila_persistence_read_json(fallback_file, 1, quarantine_on_error = FALSE)
	if(!islist(all_data))
		all_data = list()
	var/slot_key = "[norm_ckey]:[slot_num]"
	if(length(clean_rows))
		all_data[slot_key] = clean_rows
	else
		all_data -= slot_key
	return aquila_persistence_write_json(fallback_file, all_data, 1)

// --- Przedmioty kart kolekcjonerskich ---

/obj/item/aquila_trading_card
	name = "karta kolekcjonerska"
	desc = "Kolekcjonerska karta z edycji Flota Aquila."
	icon = 'icons/obj/toy.dmi'
	icon_state = "singlecard_down_nanotrasen"
	w_class = WEIGHT_CLASS_TINY
	var/card_id = "aquila_corvette"
	var/foil = FALSE

/obj/item/aquila_trading_card/Initialize(mapload, new_card_id, is_foil = FALSE)
	. = ..()
	if(new_card_id)
		configure_card(new_card_id, is_foil)
	else
		configure_card(card_id, foil)

/// Konfiguruje dane wizualne i opisowe karty z katalogu.
/obj/item/aquila_trading_card/proc/configure_card(new_card_id, is_foil = FALSE)
	var/list/meta = GLOB.aquila_trading_card_catalog[new_card_id]
	if(!islist(meta))
		return FALSE
	card_id = new_card_id
	foil = !!is_foil
	var/foil_prefix = foil ? "(FOIL) " : ""
	name = "[foil_prefix][meta["title"]] ([meta["rarity"]])"
	desc = "[meta["series"]] – [meta["flavor"]]"
	color = foil ? "#fff59d" : meta["color"]
	return TRUE

/obj/item/aquila_trading_card/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	var/list/meta = GLOB.aquila_trading_card_catalog[card_id]
	if(islist(meta))
		. += "<span class='notice'>Seria: <b>[meta["series"]]</b> | Rzadkość: <b>[meta["rarity"]]</b>[foil ? " | <b>Wersja FOIL</b>" : ""].</span>"
		. += "<span class='info'>Statystyki: ATK <b>[meta["atk"]]</b> / DEF <b>[meta["def"]]</b>.</span>"

/obj/item/aquila_trading_card/attack_self(mob/user)
	var/list/meta = GLOB.aquila_trading_card_catalog[card_id]
	var/stats = islist(meta) ? " (ATK [meta["atk"]] / DEF [meta["def"]])" : ""
	user.visible_message(
		"<span class='notice'>[user] pokazuje wszystkim kartę kolekcjonerską: <b>[name]</b>[stats].</span>",
		"<span class='notice'>Oglądasz swoją kartę: <b>[name]</b>[stats].</span>",
	)

/obj/item/aquila_card_pack
	name = "paczka kart kolekcjonerskich"
	desc = "Zapieczętowana paczka zawierająca 3 losowe karty kolekcjonerskie Floty Aquila (w tym co najmniej jedną Rzadką lub lepszą)."
	icon = 'icons/obj/toy.dmi'
	icon_state = "deck_nanotrasen_full"
	color = "#ffd54f"
	w_class = WEIGHT_CLASS_TINY

/// Losuje pojedynczy identyfikator karty z uwzględnieniem wag rzadkości.
/obj/item/aquila_card_pack/proc/roll_card_id(guarantee_rare = FALSE)
	var/rarity
	if(guarantee_rare)
		rarity = pickweight(list(
			"Rzadka" = 70,
			"Epicka" = 24,
			"Legendarna" = 6,
		))
	else
		rarity = pickweight(list(
			"Pospolita" = 68,
			"Rzadka" = 24,
			"Epicka" = 6,
			"Legendarna" = 2,
		))
	var/list/pool = GLOB.aquila_cards_by_rarity[rarity]
	if(!islist(pool) || !length(pool))
		pool = GLOB.aquila_trading_card_catalog
	return pick(pool)

/// Otwiera paczkę i zwraca listę 3 nowo wylosowanych obiektów kart.
/obj/item/aquila_card_pack/proc/open_pack(mob/user, atom/target_loc)
	var/atom/dest = target_loc || user?.drop_location() || drop_location()
	if(!dest || QDELETED(src))
		return list()
	var/list/spawned_cards = list()
	for(var/i in 1 to 3)
		var/cid = roll_card_id(i == 1)
		var/is_foil = prob(10)
		var/obj/item/aquila_trading_card/card = new(dest, cid, is_foil)
		spawned_cards += card
		if(istype(user))
			user.put_in_hands(card)
	if(istype(user))
		to_chat(user, "<span class='notice'>Rozrywasz paczkę i wyciągasz 3 karty kolekcjonerskie!</span>")
	qdel(src)
	return spawned_cards

/obj/item/aquila_card_pack/attack_self(mob/user)
	open_pack(user)

/obj/item/aquila_card_binder
	name = "klaser kart kolekcjonerskich"
	desc = "Osobisty klaser na karty kolekcjonerskie i pluszaki. Włożone tu karty i pluszaki zapisują się na stałe dla właściciela i nie przepadają po śmierci."
	icon = 'icons/obj/items_and_weapons.dmi'
	icon_state = "album"
	item_state = "briefcase"
	lefthand_file = 'icons/mob/inhands/equipment/case_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/case_righthand.dmi'
	color = "#4a6fa5"
	w_class = WEIGHT_CLASS_SMALL
	var/owner_ckey
	var/owner_slot = 0
	var/owner_name
	var/list/card_ledger = list()
	var/fallback_file_override
	/// Klucz wspólnego rejestru postaci w GLOB.aquila_card_ledgers
	var/registry_key
	/// Kolekcji nie udało się odczytać: klaser nic nie przyjmuje ani nie wydaje, żeby nie nadpisać zapisu pustym stanem
	var/ledger_load_failed = FALSE

/// Wiąże klaser z właścicielem (ckey, slot) i opcjonalnie ładuje zapisaną kolekcję.
/obj/item/aquila_card_binder/proc/bind_owner(ckey_val, slot_val, display_name, load_existing = TRUE)
	if(!istext(ckey_val) || !length(ckey_val) || IS_GUEST_KEY(ckey_val) || !isnum(slot_val) || slot_val <= 0)
		return FALSE
	owner_ckey = ckey(ckey_val)
	owner_slot = round(slot_val)
	owner_name = display_name || owner_ckey
	name = "klaser kart – [owner_name]"

	if(load_existing)
		var/target_file = fallback_file_override || AQUILA_CARDS_FALLBACK_FILE
		// Wszystkie klasery tej postaci dzielą jeden rejestr. Osobne kopie pozwalały wyjąć tę samą kartę z każdego klasera
		registry_key = "[target_file]|[owner_ckey]:[owner_slot]"
		var/list/shared = GLOB.aquila_card_ledgers[registry_key]
		if(!islist(shared))
			var/list/loaded_rows = aquila_cards_load_for_slot(owner_ckey, owner_slot, target_file)
			if(!islist(loaded_rows))
				ledger_load_failed = TRUE
				card_ledger = list()
				return FALSE
			shared = list()
			for(var/list/row as anything in loaded_rows)
				if(!islist(row) || !aquila_collection_is_valid(row["card_id"]))
					continue
				var/qty = isnum(row["quantity"]) ? clamp(round(row["quantity"]), 1, AQUILA_CARD_MAX_STACK) : 1
				var/ckey_entry = "[row["card_id"]]|[row["foil"] ? 1 : 0]"
				shared[ckey_entry] = qty
			GLOB.aquila_card_ledgers[registry_key] = shared
		card_ledger = shared
		ledger_load_failed = FALSE
	return TRUE

/// Czy klaser może teraz zmienić kolekcję. Wypisuje graczowi powód odmowy.
/obj/item/aquila_card_binder/proc/ledger_ready(mob/user)
	if(ledger_load_failed)
		if(user)
			to_chat(user, "<span class='warning'>Rejestr kolekcji jest chwilowo niedostępny. Spróbuj w następnej zmianie.</span>")
		return FALSE
	if(registry_key && GLOB.aquila_card_ledgers_saving[registry_key])
		if(user)
			to_chat(user, "<span class='warning'>Klaser jeszcze zapisuje poprzednią zmianę. Spróbuj za chwilę.</span>")
		return FALSE
	return TRUE

/// Zapisuje rejestr i mówi, czy zmianę można uznać za trwałą. W rundzie niekanonicznej nic nie jest zapisywane, więc zmiana zostaje tylko w tej rundzie.
/obj/item/aquila_card_binder/proc/commit_ledger()
	if(!owner_ckey || owner_slot <= 0 || CONFIG_GET(flag/aquila_persistence_non_canon))
		return TRUE
	if(registry_key)
		GLOB.aquila_card_ledgers_saving[registry_key] = TRUE
	. = persist_ledger()
	if(registry_key)
		GLOB.aquila_card_ledgers_saving -= registry_key

/// Zapisuje natychmiast aktualny stan rejestru kart do SQL lub JSON (antyduplikacja).
/obj/item/aquila_card_binder/proc/persist_ledger()
	if(!owner_ckey || owner_slot <= 0)
		return FALSE
	var/list/rows = list()
	for(var/ckey_entry in card_ledger)
		var/qty = card_ledger[ckey_entry]
		if(!isnum(qty) || qty <= 0)
			continue
		var/list/parts = splittext(ckey_entry, "|")
		if(length(parts) != 2)
			continue
		rows += list(list(
			"card_id" = parts[1],
			"foil" = (parts[2] == "1"),
			"quantity" = qty,
		))
	var/target_file = fallback_file_override || AQUILA_CARDS_FALLBACK_FILE
	return aquila_cards_save_for_slot(owner_ckey, owner_slot, rows, target_file)

/// Zlicza łączną liczbę wszystkich kart (z duplikatami) przechowywanych w klaserze.
/obj/item/aquila_card_binder/proc/get_total_count()
	var/total = 0
	for(var/ckey_entry in card_ledger)
		total += card_ledger[ckey_entry]
	return total

/// Wkłada fizyczną kartę do klasera, usuwa ją ze świata i natychmiast synchronizuje zapis.
/obj/item/aquila_card_binder/proc/insert_card(obj/item/aquila_trading_card/C, mob/user)
	if(!istype(C) || QDELETED(C) || (C.flags_1 & ADMIN_SPAWNED_1) || !(C.card_id in GLOB.aquila_trading_card_catalog))
		return FALSE
	return store_collectible(C, "[C.card_id]|[C.foil ? 1 : 0]", user)

/// Wkłada pluszaka z puli kolekcji do klasera (bez ukrytego granatu ani innej zawartości).
/obj/item/aquila_card_binder/proc/insert_plush(obj/item/toy/plush/P, mob/user)
	if(!istype(P) || QDELETED(P) || (P.flags_1 & ADMIN_SPAWNED_1))
		return FALSE
	var/plush_id = aquila_plush_collection_id(P.type)
	if(!(plush_id in GLOB.aquila_plush_catalog))
		if(user)
			to_chat(user, "<span class='warning'>Tego pluszaka nie ma w katalogu kolekcji.</span>")
		return FALSE
	if(P.grenade || length(P.contents))
		if(user)
			to_chat(user, "<span class='warning'>W [P] coś jest. Opróżnij pluszaka, zanim włożysz go do kolekcji.</span>")
		return FALSE
	return store_collectible(P, "[plush_id]|0", user)

/// Dopisuje przedmiot do rejestru właściciela, usuwa go ze świata i od razu zapisuje kolekcję.
/obj/item/aquila_card_binder/proc/store_collectible(obj/item/source, card_key, mob/user)
	if(!owner_ckey && ishuman(user))
		var/mob/living/carbon/human/H = user
		var/p_ckey = H.aquila_persistence_ckey || H.client?.ckey
		var/p_slot = H.aquila_persistence_slot || H.client?.prefs?.active_character?.slot_number || 0
		if(p_ckey && p_slot > 0 && !IS_GUEST_KEY(p_ckey))
			bind_owner(p_ckey, p_slot, H.real_name || H.name, TRUE)

	var/caller_ckey = user?.ckey
	if(!caller_ckey && ishuman(user))
		var/mob/living/carbon/human/HU = user
		caller_ckey = HU.aquila_persistence_ckey
	if(owner_ckey && (!caller_ckey || ckey(caller_ckey) != owner_ckey))
		if(user)
			to_chat(user, "<span class='warning'>Możesz dokładać zbiory wyłącznie do własnego klasera.</span>")
		return FALSE
	if(!ledger_ready(user))
		return FALSE

	if(get_total_count() >= AQUILA_CARD_BINDER_MAX_CARDS)
		if(user)
			to_chat(user, "<span class='warning'>Klaser jest pełny (limit: [AQUILA_CARD_BINDER_MAX_CARDS] sztuk).</span>")
		return FALSE

	var/cur_qty = card_ledger[card_key] || 0
	if(cur_qty >= AQUILA_CARD_MAX_STACK)
		if(user)
			to_chat(user, "<span class='warning'>Masz już maksymalną liczbę kopii ([AQUILA_CARD_MAX_STACK]).</span>")
		return FALSE

	card_ledger[card_key] = cur_qty + 1
	if(!commit_ledger())
		// Bez zapisu przedmiot zostaje w świecie, a rejestr wraca do stanu sprzed włożenia
		if(cur_qty)
			card_ledger[card_key] = cur_qty
		else
			card_ledger -= card_key
		if(user)
			to_chat(user, "<span class='warning'>Nie udało się zapisać kolekcji. Spróbuj jeszcze raz.</span>")
		return FALSE
	var/item_name = source.name
	qdel(source)
	if(user)
		to_chat(user, "<span class='notice'>Chowasz <b>[item_name]</b> do klasera i synchronizujesz rejestr.</span>")
	return TRUE

/// Wyjmuje 1 kopię wskazanej karty z klasera (wyłącznie właściciel) i natychmiast zapisuje ubytek.
/obj/item/aquila_card_binder/proc/withdraw_card(card_key, mob/user, atom/target_loc)
	var/user_ckey = user?.ckey
	if(!user_ckey && ishuman(user))
		var/mob/living/carbon/human/H = user
		user_ckey = H.aquila_persistence_ckey
	if(owner_ckey && (!user_ckey || ckey(user_ckey) != owner_ckey))
		if(user)
			to_chat(user, "<span class='warning'>Tylko właściciel może wyjmować karty z tego klasera.</span>")
		return null
	if(!ledger_ready(user))
		return null

	var/qty = card_ledger[card_key]
	if(!isnum(qty) || qty <= 0)
		return null
	var/list/parts = splittext(card_key, "|")
	if(length(parts) != 2 || !aquila_collection_is_valid(parts[1]))
		return null

	if(qty <= 1)
		card_ledger -= card_key
	else
		card_ledger[card_key] = qty - 1
	if(!commit_ledger())
		card_ledger[card_key] = qty
		if(user)
			to_chat(user, "<span class='warning'>Nie udało się zapisać kolekcji. Spróbuj jeszcze raz.</span>")
		return null

	var/atom/dest = target_loc || user?.drop_location() || drop_location()
	var/obj/item/withdrawn
	var/plush_type = GLOB.aquila_plush_catalog[parts[1]]
	if(plush_type)
		withdrawn = new plush_type(dest)
	else
		withdrawn = new /obj/item/aquila_trading_card(dest, parts[1], (parts[2] == "1"))
	if(istype(user))
		user.put_in_hands(withdrawn)
		to_chat(user, "<span class='notice'>Wyjmujesz <b>[withdrawn.name]</b> z klasera.</span>")
	return withdrawn

/obj/item/aquila_card_binder/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/aquila_trading_card))
		insert_card(I, user)
		return
	if(istype(I, /obj/item/toy/plush))
		insert_plush(I, user)
		return
	return ..()

/obj/item/aquila_card_binder/attack_self(mob/user)
	var/user_ckey = user?.ckey
	if(!user_ckey && ishuman(user))
		var/mob/living/carbon/human/H = user
		user_ckey = H.aquila_persistence_ckey
	if(owner_ckey && (!user_ckey || ckey(user_ckey) != owner_ckey))
		to_chat(user, "<span class='warning'>Ten klaser należy do kogoś innego.</span>")
		return
	if(!length(card_ledger))
		to_chat(user, "<span class='notice'>Twój klaser jest jeszcze pusty.</span>")
		return

	var/list/choices = list()
	for(var/card_key in card_ledger)
		var/list/parts = splittext(card_key, "|")
		if(length(parts) != 2)
			continue
		var/obj/item/toy/plush/plush_type = GLOB.aquila_plush_catalog[parts[1]]
		if(plush_type)
			choices["Pluszak: [format_text(initial(plush_type.name))] x[card_ledger[card_key]]"] = card_key
			continue
		var/list/meta = GLOB.aquila_trading_card_catalog[parts[1]]
		if(!islist(meta))
			continue
		var/foil_prefix = (parts[2] == "1") ? "(FOIL) " : ""
		var/label = "[foil_prefix][meta["title"]] ([meta["rarity"]]) x[card_ledger[card_key]]"
		choices[label] = card_key

	if(!length(choices))
		return
	var/picked = tgui_input_list(user, "Wybierz kartę albo pluszaka do wyjęcia z klasera:", "Klaser kart kolekcjonerskich", choices)
	if(!picked || QDELETED(src) || !user.canUseTopic(src, BE_CLOSE))
		return
	withdraw_card(choices[picked], user)

/obj/item/aquila_card_binder/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	if(owner_name)
		. += "<span class='notice'>Właściciel: <b>[owner_name]</b>.</span>"
	var/list/unique_ids = list()
	var/list/unique_plushes = list()
	for(var/card_key in card_ledger)
		var/list/parts = splittext(card_key, "|")
		if(!length(parts))
			continue
		if(parts[1] in GLOB.aquila_plush_catalog)
			unique_plushes[parts[1]] = TRUE
		else
			unique_ids[parts[1]] = TRUE
	. += "<span class='notice'>Postęp kolekcji: <b>[length(unique_ids)]/[length(GLOB.aquila_trading_card_catalog)]</b> unikalnych kart (łącznie sztuk: [get_total_count()]).</span>"
	. += "<span class='notice'>Pluszaki: <b>[length(unique_plushes)]/[length(GLOB.aquila_plush_catalog)]</b> unikalnych.</span>"

// --- Dostępność w automacie Donksoft i zamówieniach Cargo ---

/obj/machinery/vending/donksofttoyvendor/Initialize(mapload)
	products[/obj/item/aquila_card_pack] = 10
	products[/obj/item/aquila_plush_capsule] = 10
	products[/obj/item/aquila_card_binder] = 2
	return ..()

/datum/supply_pack/costumes_toys/trading_cards
	name = "Skrzynia kart kolekcjonerskich"
	desc = "Zestaw dla fanów kart Floty Aquila: pięć paczek boosterów i pusty klaser archiwalny."
	cost = 800
	contains = list(
		/obj/item/aquila_card_pack,
		/obj/item/aquila_card_pack,
		/obj/item/aquila_card_pack,
		/obj/item/aquila_card_pack,
		/obj/item/aquila_card_pack,
		/obj/item/aquila_card_binder,
	)
	crate_name = "skrzynia kart kolekcjonerskich"

/datum/supply_pack/costumes_toys/plush_capsules
	name = "Skrzynia kulek z pluszakami"
	desc = "Pięć plastikowych kulek, a w każdej losowy pluszak do kolekcji."
	cost = 1500
	contains = list(
		/obj/item/aquila_plush_capsule,
		/obj/item/aquila_plush_capsule,
		/obj/item/aquila_plush_capsule,
		/obj/item/aquila_plush_capsule,
		/obj/item/aquila_plush_capsule,
	)
	crate_name = "skrzynia kulek z pluszakami"

// --- Kulki z pluszakami ---

/obj/item/aquila_plush_capsule
	name = "kulka z pluszakiem"
	desc = "Plastikowa kulka z niespodzianką. W środku czeka losowy pluszak, którego można włożyć do klasera kolekcji."
	icon = 'aquila/icons/obj/sticker.dmi'
	icon_state = "gacha_red"
	w_class = WEIGHT_CLASS_SMALL

/obj/item/aquila_plush_capsule/Initialize(mapload)
	. = ..()
	icon_state = "gacha_[pick("red", "green", "blue")]"

/obj/item/aquila_plush_capsule/attack_self(mob/user)
	to_chat(user, "<span class='notice'>Zaczynasz podważać [src].</span>")
	if(!do_after(user, 2.5 SECONDS, target = src))
		to_chat(user, "<span class='warning'>Nie udaje ci się otworzyć [src].</span>")
		return
	open_capsule(user)

/// Otwiera kulkę: losowy pluszak z puli kolekcji (każdy z tą samą szansą) trafia do ręki.
/obj/item/aquila_plush_capsule/proc/open_capsule(mob/user)
	if(QDELETED(src) || !length(GLOB.aquila_plush_catalog))
		return null
	var/plush_type = GLOB.aquila_plush_catalog[pick(GLOB.aquila_plush_catalog)]
	var/turf/drop_turf = get_turf(src)
	user?.dropItemToGround(src)
	var/obj/item/toy/plush/prize = new plush_type(drop_turf)
	if(user)
		user.put_in_active_hand(prize)
		playsound(user, 'sound/effects/cartoon_pop.ogg', 35, TRUE)
		playsound(user, 'sound/items/party_horn.ogg', 35, TRUE)
		user.add_emitter(/obj/emitter/confetti, "confetti", 10, lifespan = 15)
		to_chat(user, "<span class='notice'>Z kulki wypada [prize]!</span>")
	qdel(src)
	return prize

// --- Quirk Kolekcjoner Kart ---

/datum/quirk/card_collector
	name = "Kolekcjoner Kart"
	desc = "Zaczynasz zmianę z osobistym klaserem kart kolekcjonerskich powiązanym z tą postacią. Twoja talia przechodzi między zmianami i nie przepada po śmierci."
	value = 0
	icon = "id-card"
	var/fallback_file_override

/datum/quirk/card_collector/on_spawn()
	var/mob/living/carbon/human/H = quirk_holder
	if(!istype(H))
		return
	var/p_ckey = H.aquila_persistence_ckey || H.client?.ckey
	var/p_slot = H.aquila_persistence_slot || H.client?.prefs?.active_character?.slot_number || 0
	var/norm_ckey = (istext(p_ckey) && length(p_ckey) && !IS_GUEST_KEY(p_ckey)) ? ckey(p_ckey) : null
	var/issue_key = (norm_ckey && isnum(p_slot) && p_slot > 0) ? "[norm_ckey]:[round(p_slot)]" : null
	if(issue_key && GLOB.aquila_card_binders_issued[issue_key])
		return

	var/obj/item/aquila_card_binder/binder = new(get_turf(H))
	if(fallback_file_override)
		binder.fallback_file_override = fallback_file_override
	if(issue_key)
		binder.bind_owner(norm_ckey, p_slot, H.real_name || H.name, TRUE)
		GLOB.aquila_card_binders_issued[issue_key] = TRUE
	aq_cialo_give_item(binder)
	if(!length(binder.card_ledger) && !binder.ledger_load_failed)
		var/obj/item/aquila_card_pack/starter = new(get_turf(H))
		aq_cialo_give_item(starter)

#undef AQUILA_CARDS_FALLBACK_FILE
#undef AQUILA_CARD_BINDER_MAX_CARDS
#undef AQUILA_CARD_MAX_STACK
