// AQUILA - persystentny sejf CentCom per ckey (SQL z awaryjnym JSON fallbackiem, limit 50 000 kr. i 3 000 kr./rundę, 10 slotów z białej listy)

#define AQUILA_VAULT_MAX_SLOTS 10
#define AQUILA_VAULT_DEFAULT_JSON "data/aquila_vault.json"

/// Ścieżka pliku zapasowego JSON (nadpisywalna w testach jednostkowych)
GLOBAL_VAR_INIT(aquila_vault_json_path, AQUILA_VAULT_DEFAULT_JSON)
/// Środki wypłacone z Sejfu CentCom w bieżącej rundzie per ckey (limit rundowy)
GLOBAL_LIST_EMPTY(aquila_vault_round_withdrawn)
/// Blokada współbieżności per ckey (zapobiega dublowaniu żądań podczas zapytań SQL)
GLOBAL_LIST_EMPTY(aquila_vault_locks)
/// Czy schemat tabel sejfu został utworzony w tej sesji
GLOBAL_VAR_INIT(aquila_vault_schema_ready, FALSE)
#ifdef UNIT_TESTS
/// Test: 1 = zapis pliku głównego JSON "urywa się" (uszkodzony plik i błąd), 2 = nowy stan zapisany, ale odczyt kontrolny i wycofanie zawodzą, 3 = kopii .bak nie da się usunąć po zapisie
GLOBAL_VAR_INIT(aquila_vault_test_break_write, 0)
/// Test: magazyn JSON niezależnie od bazy (test sprawdza logikę sejfu, nie połączenie z SQL)
GLOBAL_VAR_INIT(aquila_vault_test_force_json, FALSE)
#endif

/// Ścisła biała lista typów bezpiecznych pamiątek i akcesoriów dozwolonych w Sejfie CentCom
/proc/aquila_vault_item_whitelist()
	var/static/list/whitelist = typecacheof(list(
		/obj/item/clothing/head,
		/obj/item/clothing/neck/scarf,
		/obj/item/clothing/glasses/sunglasses,
		/obj/item/clothing/glasses/regular,
		/obj/item/clothing/glasses/monocle,
		/obj/item/clothing/glasses/eyepatch,
		/obj/item/clothing/mask/bandana,
		/obj/item/clothing/mask/fakemoustache,
		/obj/item/clothing/accessory,
		/obj/item/clothing/mask/cigarette/cigar,
		/obj/item/toy/plush,
		/obj/item/toy/figure,
		/obj/item/instrument,
		/obj/item/reagent_containers/food/drinks/flask,
	))
	return whitelist

/// Jawna czarna lista typów wykluczonych mimo dziedziczenia
/proc/aquila_vault_item_blacklist()
	var/static/list/blacklist = typecacheof(list(
		/obj/item/clothing/head/helmet,
		/obj/item/card,
		/obj/item/modular_computer,
		/obj/item/uplink,
		/obj/item/gun,
		/obj/item/ammo_box,
		/obj/item/ammo_casing,
		/obj/item/grenade,
	))
	return blacklist

/// Walidacja bezpieczeństwa przedmiotu przed włożeniem do sejfu lub odtworzeniem
/proc/aquila_vault_is_item_allowed(obj/item/I)
	if(!istype(I))
		return FALSE
	if(HAS_TRAIT(I, TRAIT_NODROP) || (I.item_flags & (ABSTRACT | DROPDEL)))
		return FALSE
	if(is_type_in_typecache(I, aquila_vault_item_blacklist()))
		return FALSE
	if(!is_type_in_typecache(I, aquila_vault_item_whitelist()))
		return FALSE
	if(length(I.contents) > 0)
		return FALSE
	if(I.reagents && I.reagents.total_volume > 0)
		return FALSE
	if(istype(I, /obj/item/clothing))
		var/obj/item/clothing/C = I
		if(C.armor && (C.armor.getRating("melee") > 10 || C.armor.getRating("bullet") > 10 || C.armor.getRating("laser") > 10 || C.armor.getRating("bomb") > 10))
			return FALSE
	return TRUE

/// Limity konfiguracji sejfu
/proc/aquila_vault_max_credits()
	var/val = CONFIG_GET(number/vault_max_credits)
	return isnum(val) ? max(0, val) : 50000

/proc/aquila_vault_round_limit()
	var/val = CONFIG_GET(number/vault_round_withdraw_limit)
	return isnum(val) ? max(0, val) : 3000

/proc/aquila_vault_remaining_round_withdraw(ckey)
	if(!ckey)
		return 0
	var/used = GLOB.aquila_vault_round_withdrawn[ckey] || 0
	return max(0, aquila_vault_round_limit() - used)

/proc/aquila_vault_ensure_tables()
	if(!SSdbcore || !SSdbcore.Connect())
		return FALSE
	if(GLOB.aquila_vault_schema_ready)
		return TRUE
	var/datum/DBQuery/q_acc = SSdbcore.NewQuery({"
		CREATE TABLE IF NOT EXISTS [format_table_name("aquila_vault_accounts")] (
			`ckey` VARCHAR(32) NOT NULL,
			`credits` INT UNSIGNED NOT NULL DEFAULT 0,
			`updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
			PRIMARY KEY (`ckey`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	"})
	var/ok1 = q_acc.Execute()
	qdel(q_acc)

	var/datum/DBQuery/q_items = SSdbcore.NewQuery({"
		CREATE TABLE IF NOT EXISTS [format_table_name("aquila_vault_items")] (
			`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
			`ckey` VARCHAR(32) NOT NULL,
			`item_type` VARCHAR(255) NOT NULL,
			`item_name` VARCHAR(128) NOT NULL,
			`item_desc` TEXT NULL,
			`metadata` TEXT NULL,
			`created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
			PRIMARY KEY (`id`),
			KEY `idx_vault_ckey` (`ckey`)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	"})
	var/ok2 = q_items.Execute()
	qdel(q_items)
	if(ok1 && ok2)
		GLOB.aquila_vault_schema_ready = TRUE
	return GLOB.aquila_vault_schema_ready

/// Magazyn sejfu: "sql", gdy baza jest włączona w configu, "json" bez bazy, null gdy baza jest włączona, ale niedostępna.
/// Jeden magazyn naraz: przy chwilowej awarii bazy operacje są odrzucane zamiast trafiać do JSON, którego baza potem nie widzi.
/proc/aquila_vault_backend()
#ifdef UNIT_TESTS
	if(GLOB.aquila_vault_test_force_json)
		return "json"
#endif
	if(CONFIG_GET(flag/sql_enabled))
		return aquila_vault_ensure_tables() ? "sql" : null
	return "json"

/// Odczyt magazynu JSON. Null, gdy plik istnieje, ale nie da się go odczytać (wtedy nie wolno go nadpisać),
/// albo gdy została kopia .bak po niepotwierdzonym wycofaniu zapisu (stan pliku głównego jest wtedy niepewny).
/proc/aquila_vault_read_json_store()
	var/path = GLOB.aquila_vault_json_path || AQUILA_VAULT_DEFAULT_JSON
	var/bak_path = "[path].bak"
	if(fexists(bak_path))
		// Plik główny jest zmieniany dopiero po sprawdzeniu kopii, więc nieczytelna kopia to urwany zapis samej kopii:
		// plik główny ma wtedy ostatni zatwierdzony stan, a kopię można usunąć. Czytelna kopia blokuje sejf do przywrócenia.
		// Pusty wynik może być błędem odczytu poprawnej kopii, więc też blokuje: usuwamy tylko kopię odczytaną i nieczytelną jako JSON.
		var/bak_raw = rustg_file_read(bak_path)
		if(!bak_raw)
			return null
		var/list/bak_decoded
		try
			bak_decoded = json_decode(bak_raw)
		catch
			bak_decoded = null
		if(islist(bak_decoded))
			return null
		fdel(bak_path)
		if(fexists(bak_path))
			return null
	if(!fexists(path))
		return list("accounts" = list(), "items" = list())
	var/raw = rustg_file_read(path)
	if(!raw)
		return null
	var/list/decoded
	try
		decoded = json_decode(raw)
	catch
		return null
	if(!islist(decoded))
		return null
	if(!islist(decoded["accounts"]))
		decoded["accounts"] = list()
	if(!islist(decoded["items"]))
		decoded["items"] = list()
	return decoded

/// Zapis magazynu JSON. Ostatni zatwierdzony stan idzie najpierw do kopii .bak (sprawdzonej odczytem),
/// potem nowy stan do pliku głównego (sprawdzany wynikiem zapisu i odczytem). Przy błędzie plik główny wraca
/// do starego stanu, więc zgadza się ze zwrotem środków albo przedmiotu u wywołującego. Gdy nawet to się nie uda,
/// kopia .bak zostaje: odczyt zwraca błąd (sejf blokuje operacje), aż administrator przywróci z niej ostatni zatwierdzony stan.
/// Rust-g 3.1.3 nie ma atomowej zmiany nazwy pliku, stąd kopia zamiast podmiany.
/proc/aquila_vault_write_json_store(list/store)
	var/path = GLOB.aquila_vault_json_path || AQUILA_VAULT_DEFAULT_JSON
	var/bak_path = "[path].bak"
	var/text = json_encode(store)
	// Bez pliku ostatnim zatwierdzonym stanem jest pusty sejf, więc kopia .bak powstaje zawsze
	var/old_text = fexists(path) ? rustg_file_read(path) : json_encode(list("accounts" = list(), "items" = list()))
	if(!old_text)
		return FALSE
	if(rustg_file_write(old_text, bak_path) || rustg_file_read(bak_path) != old_text)
		fdel(bak_path) // plik główny nietknięty, niepełna kopia nie może go potem zastąpić
		return FALSE
	var/write_error = rustg_file_write(text, path)
#ifdef UNIT_TESTS
	if(GLOB.aquila_vault_test_break_write == 2)
		return FALSE
	if(GLOB.aquila_vault_test_break_write == 1)
		rustg_file_write("{", path)
		write_error = TRUE
#endif
	if(!write_error && rustg_file_read(path) == text)
		fdel(bak_path)
#ifdef UNIT_TESTS
		if(GLOB.aquila_vault_test_break_write == 3) // kopia, której nie da się usunąć
			rustg_file_write(old_text, bak_path)
#endif
		if(!fexists(bak_path))
			return TRUE
		// Kopia nie znikła: następny odczyt i tak zablokuje sejf, a jej przywrócenie skasowałoby tę operację.
		// Wycofujemy nowy stan, żeby wywołujący zwrócił środki albo przedmiot i nic nie przepadło.
	if(!rustg_file_write(old_text, path) && rustg_file_read(path) == old_text)
		fdel(bak_path)
	return FALSE

/// Pobiera aktualny stan sejfu dla ckey (kredyty i lista zapisanych przedmiotów).
/// Przy błędzie odczytu zwraca listę z kluczem "error": wtedy żadna operacja nie może ruszyć salda ani slotów.
/// backend: magazyn wybrany raz na całą operację (odczyt i zapis muszą iść do tego samego).
/proc/aquila_vault_load_state(ckey, backend = aquila_vault_backend())
	if(!ckey)
		return list("credits" = 0, "items" = list())
	if(!backend)
		return list("error" = "Baza danych Sejfu CentCom jest niedostępna. Spróbuj później.")
	if(backend == "sql")
		var/credits = 0
		var/datum/DBQuery/q_bal = SSdbcore.NewQuery(
			"SELECT credits FROM [format_table_name("aquila_vault_accounts")] WHERE ckey = :ckey",
			list("ckey" = ckey),
		)
		var/bal_ok = q_bal.Execute()
		if(bal_ok && q_bal.NextRow())
			credits = max(text2num(q_bal.item[1]) || 0, 0)
		qdel(q_bal)
		if(!bal_ok)
			return list("error" = "Błąd odczytu salda Sejfu z bazy SQL.")

		var/list/items = list()
		var/datum/DBQuery/q_items = SSdbcore.NewQuery(
			"SELECT id, item_type, item_name, item_desc, metadata FROM [format_table_name("aquila_vault_items")] WHERE ckey = :ckey ORDER BY id ASC LIMIT [AQUILA_VAULT_MAX_SLOTS]",
			list("ckey" = ckey),
		)
		var/items_ok = q_items.Execute()
		if(items_ok)
			while(q_items.NextRow())
				items += list(list(
					"slot_id" = text2num(q_items.item[1]),
					"item_type" = q_items.item[2],
					"name" = q_items.item[3],
					"desc" = q_items.item[4],
					"metadata" = q_items.item[5],
				))
		qdel(q_items)
		if(!items_ok)
			return list("error" = "Błąd odczytu przedmiotów Sejfu z bazy SQL.")
		return list("credits" = credits, "items" = items)

	var/list/store = aquila_vault_read_json_store()
	if(!store)
		return list("error" = "Plik Sejfu CentCom jest uszkodzony. Zgłoś to administracji.")
	var/credits = max(text2num(store["accounts"][ckey]) || 0, 0)
	var/list/items = islist(store["items"][ckey]) ? store["items"][ckey] : list()
	return list("credits" = credits, "items" = items)

/// Wpłaca kredyty z konta bankowego gracza do Sejfu CentCom (do 50 000 kr.)
/proc/aquila_vault_deposit_credits(ckey, datum/bank_account/account, amount)
	if(!ckey || !istype(account) || !isnum(amount) || amount != amount)
		return list("ok" = FALSE, "error" = "Nieprawidłowe dane wpłaty do Sejfu.")
	amount = FLOOR(amount, 1)
	if(amount <= 0)
		return list("ok" = FALSE, "error" = "Kwota wpłaty musi być dodatnia.")
	if(GLOB.aquila_vault_locks[ckey])
		return list("ok" = FALSE, "error" = "Trwa przetwarzanie innej operacji na Sejfie. Spróbuj za chwilę.")
	GLOB.aquila_vault_locks[ckey] = TRUE

	var/backend = aquila_vault_backend()
	// Brak magazynu odrzucamy tutaj: przekazany null i tak uruchomiłby domyślny argument z ponownym wyborem
	var/list/state = backend ? aquila_vault_load_state(ckey, backend) : list("error" = "Baza danych Sejfu CentCom jest niedostępna. Spróbuj później.")
	if(state["error"])
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = state["error"])
	var/current = state["credits"] || 0
	var/cap = aquila_vault_max_credits()
	if(current + amount > cap)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Przekroczono limit pojemności Sejfu CentCom ([cap] kr.). Wolne miejsce: [max(0, cap - current)] kr.")

	if(!account.adjust_money(-amount))
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Brak wystarczających środków na koncie bankowym.")

	var/new_credits = current + amount
	var/saved = FALSE
	if(backend == "sql")
		var/datum/DBQuery/q_set = SSdbcore.NewQuery({"
			INSERT INTO [format_table_name("aquila_vault_accounts")] (ckey, credits)
			VALUES (:ckey, :credits)
			ON DUPLICATE KEY UPDATE credits = :credits
		"}, list("ckey" = ckey, "credits" = new_credits))
		saved = q_set.Execute()
		qdel(q_set)
	else
		var/list/store = aquila_vault_read_json_store()
		if(store)
			store["accounts"][ckey] = new_credits
			saved = aquila_vault_write_json_store(store)
	if(!saved)
		account.adjust_money(amount)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Błąd zapisu stanu Sejfu. Kredyty wróciły na konto.")

	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "credits" = new_credits, "msg" = "Wpłacono [amount] kr. do Sejfu CentCom (saldo sejfu: [new_credits] kr.).")

/// Wypłaca kredyty z Sejfu CentCom na konto bankowe w bieżącej rundzie (maks. 3 000 kr./rundę)
/proc/aquila_vault_withdraw_credits(ckey, datum/bank_account/account, amount)
	if(!ckey || !istype(account) || !isnum(amount) || amount != amount)
		return list("ok" = FALSE, "error" = "Nieprawidłowe dane wypłaty z Sejfu.")
	amount = FLOOR(amount, 1)
	if(amount <= 0)
		return list("ok" = FALSE, "error" = "Kwota wypłaty musi być dodatnia.")
	if(GLOB.aquila_vault_locks[ckey])
		return list("ok" = FALSE, "error" = "Trwa przetwarzanie innej operacji na Sejfie. Spróbuj za chwilę.")
	GLOB.aquila_vault_locks[ckey] = TRUE

	var/rem_limit = aquila_vault_remaining_round_withdraw(ckey)
	if(amount > rem_limit)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Przekroczono rundowy limit wypłat z Sejfu CentCom (pozostało w tej rundzie: [rem_limit] kr.).")

	var/backend = aquila_vault_backend()
	// Brak magazynu odrzucamy tutaj: przekazany null i tak uruchomiłby domyślny argument z ponownym wyborem
	var/list/state = backend ? aquila_vault_load_state(ckey, backend) : list("error" = "Baza danych Sejfu CentCom jest niedostępna. Spróbuj później.")
	if(state["error"])
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = state["error"])
	var/current = state["credits"] || 0
	if(current < amount)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Brak tylu środków w Sejfie CentCom (saldo sejfu: [current] kr.).")

	var/new_credits = current - amount
	var/saved = FALSE
	if(backend == "sql")
		var/datum/DBQuery/q_set = SSdbcore.NewQuery({"
			UPDATE [format_table_name("aquila_vault_accounts")]
			SET credits = :credits
			WHERE ckey = :ckey
		"}, list("ckey" = ckey, "credits" = new_credits))
		saved = q_set.Execute()
		qdel(q_set)
	else
		var/list/store = aquila_vault_read_json_store()
		if(store)
			store["accounts"][ckey] = new_credits
			saved = aquila_vault_write_json_store(store)
	if(!saved)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Błąd aktualizacji Sejfu CentCom.")

	GLOB.aquila_vault_round_withdrawn[ckey] = (GLOB.aquila_vault_round_withdrawn[ckey] || 0) + amount
	account.adjust_money(amount)

	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "credits" = new_credits, "msg" = "Wypłacono [amount] kr. z Sejfu CentCom (pozostały limit rundowy: [aquila_vault_remaining_round_withdraw(ckey)] kr.).")

/// Czy przedmiot tego typu da się odtworzyć z archiwum: świeża kopia też musi przejść białą listę
/// (np. piersiówka detektywa rodzi się z whiskey, więc po odbiorze zostałaby odrzucona).
/proc/aquila_vault_type_restorable(path)
	var/obj/item/probe = new path(null)
	var/ok = aquila_vault_is_item_allowed(probe)
	qdel(probe)
	return ok

/// Deponuje dozwolony przedmiot (pamiątkę) do Sejfu CentCom (maks. 10 slotów) i natychmiast zapisuje.
/// Przedmiot jest usuwany dopiero po udanym zapisie.
/proc/aquila_vault_deposit_item(ckey, obj/item/item)
	if(!ckey || !istype(item))
		return list("ok" = FALSE, "error" = "Nieprawidłowy przedmiot.")
	if(!aquila_vault_is_item_allowed(item))
		return list("ok" = FALSE, "error" = "Ten przedmiot nie znajduje się na białej liście Sejfu (dozwolone są wyłącznie pamiątki, nakrycia głowy, pluszaki, instrumenty, ozdobne okulary i puste akcesoria).")
	if(!aquila_vault_type_restorable(item.type))
		return list("ok" = FALSE, "error" = "Sejf nie odtworzy tego przedmiotu w pustym stanie, więc go nie przyjmie.")
	if(GLOB.aquila_vault_locks[ckey])
		return list("ok" = FALSE, "error" = "Trwa przetwarzanie innej operacji na Sejfie.")
	GLOB.aquila_vault_locks[ckey] = TRUE

	var/backend = aquila_vault_backend()
	// Brak magazynu odrzucamy tutaj: przekazany null i tak uruchomiłby domyślny argument z ponownym wyborem
	var/list/state = backend ? aquila_vault_load_state(ckey, backend) : list("error" = "Baza danych Sejfu CentCom jest niedostępna. Spróbuj później.")
	if(state["error"])
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = state["error"])
	var/list/items = state["items"]
	if(length(items) >= AQUILA_VAULT_MAX_SLOTS)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Sejf przedmiotów jest pełny (limit: [AQUILA_VAULT_MAX_SLOTS] slotów).")

	var/meta_json = json_encode(list("color" = item.color))
	var/i_type = "[item.type]"
	var/i_name = copytext_char(item.name, 1, 120)
	var/i_desc = copytext_char(item.desc || "", 1, 500)

	var/saved = FALSE
	if(backend == "sql")
		var/datum/DBQuery/q_ins = SSdbcore.NewQuery({"
			INSERT INTO [format_table_name("aquila_vault_items")] (ckey, item_type, item_name, item_desc, metadata)
			VALUES (:ckey, :item_type, :item_name, :item_desc, :metadata)
		"}, list(
			"ckey" = ckey,
			"item_type" = i_type,
			"item_name" = i_name,
			"item_desc" = i_desc,
			"metadata" = meta_json,
		))
		saved = q_ins.Execute()
		qdel(q_ins)
	else
		var/list/store = aquila_vault_read_json_store()
		if(store)
			var/list/ckey_items = islist(store["items"][ckey]) ? store["items"][ckey] : list()
			var/next_slot = 1
			for(var/list/entry as anything in ckey_items)
				next_slot = max(next_slot, (text2num(entry["slot_id"]) || 0) + 1)
			ckey_items += list(list(
				"slot_id" = next_slot,
				"item_type" = i_type,
				"name" = i_name,
				"desc" = i_desc,
				"metadata" = meta_json,
			))
			store["items"][ckey] = ckey_items
			saved = aquila_vault_write_json_store(store)
	if(!saved)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Błąd zapisu przedmiotu w Sejfie. Przedmiot zostaje u ciebie.")

	qdel(item)
	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "msg" = "Zdeponowano „[i_name]” w Sejfie CentCom.")

/// Wypłaca przedmiot ze wskazanego slotu Sejfu CentCom.
/// Wpis znika dopiero wtedy, gdy odtworzony przedmiot przejdzie walidację i usunięcie wpisu się uda.
/proc/aquila_vault_withdraw_item(ckey, slot_id, turf/drop_loc, mob/user = null)
	if(!ckey || !drop_loc)
		return list("ok" = FALSE, "error" = "Nieprawidłowe parametry odbioru.")
	if(GLOB.aquila_vault_locks[ckey])
		return list("ok" = FALSE, "error" = "Trwa przetwarzanie innej operacji na Sejfie.")
	GLOB.aquila_vault_locks[ckey] = TRUE

	var/backend = aquila_vault_backend()
	// Brak magazynu odrzucamy tutaj: przekazany null i tak uruchomiłby domyślny argument z ponownym wyborem
	var/list/state = backend ? aquila_vault_load_state(ckey, backend) : list("error" = "Baza danych Sejfu CentCom jest niedostępna. Spróbuj później.")
	if(state["error"])
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = state["error"])
	var/list/items = state["items"]
	var/list/found
	for(var/list/entry as anything in items)
		if(text2num(entry["slot_id"]) == text2num(slot_id))
			found = entry
			break
	if(!found)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Ten slot Sejfu jest pusty lub został już odebrany.")

	var/path = text2path(found["item_type"])
	if(!ispath(path, /obj/item))
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Zapisany typ przedmiotu nie istnieje w bieżącej wersji gry.")

	// Przedmiot powstaje poza mapą i trafia na kafelek dopiero po usunięciu wpisu: zapytanie SQL oddaje sterowanie,
	// a w tym czasie nikt nie może go podnieść i zdeponować drugi raz
	var/obj/item/spawned = new path(null)
	if(!aquila_vault_is_item_allowed(spawned))
		qdel(spawned)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Przedmiot z archiwum nie spełnia bieżącej białej listy bezpieczeństwa. Zostaje w Sejfie.")

	var/removed = FALSE
	if(backend == "sql")
		var/datum/DBQuery/q_del = SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("aquila_vault_items")] WHERE id = :id AND ckey = :ckey",
			list("id" = text2num(slot_id), "ckey" = ckey),
		)
		removed = q_del.Execute()
		qdel(q_del)
	else
		var/list/store = aquila_vault_read_json_store()
		if(store)
			var/list/ckey_items = islist(store["items"][ckey]) ? store["items"][ckey] : list()
			var/list/updated = list()
			for(var/list/entry as anything in ckey_items)
				if(text2num(entry["slot_id"]) != text2num(slot_id))
					updated += list(entry)
			store["items"][ckey] = updated
			removed = aquila_vault_write_json_store(store)
	if(!removed)
		qdel(spawned)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Błąd usuwania slotu z Sejfu. Przedmiot zostaje w Sejfie.")

	spawned.forceMove(drop_loc)
	if(found["name"])
		spawned.name = found["name"]
	if(found["desc"])
		spawned.desc = found["desc"]
	if(found["metadata"])
		var/list/meta = json_decode(found["metadata"])
		if(islist(meta) && meta["color"])
			spawned.color = meta["color"]
	if(user)
		user.put_in_hands(spawned)

	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "item" = spawned, "msg" = "Odebrano „[spawned.name]” z Sejfu CentCom.")
