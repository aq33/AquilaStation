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

/// Odczyt magazynu JSON (fallback lub środowisko bez SQL)
/proc/aquila_vault_read_json_store()
	var/path = GLOB.aquila_vault_json_path || AQUILA_VAULT_DEFAULT_JSON
	if(!fexists(path))
		return list("accounts" = list(), "items" = list())
	var/raw = rustg_file_read(path)
	if(!raw)
		return list("accounts" = list(), "items" = list())
	var/list/decoded = json_decode(raw)
	if(!islist(decoded))
		return list("accounts" = list(), "items" = list())
	if(!islist(decoded["accounts"]))
		decoded["accounts"] = list()
	if(!islist(decoded["items"]))
		decoded["items"] = list()
	return decoded

/proc/aquila_vault_write_json_store(list/store)
	var/path = GLOB.aquila_vault_json_path || AQUILA_VAULT_DEFAULT_JSON
	return rustg_file_write(json_encode(store), path)

/// Pobiera aktualny stan sejfu dla ckey (kredyty i lista zapisanych przedmiotów)
/proc/aquila_vault_load_state(ckey)
	if(!ckey)
		return list("credits" = 0, "items" = list())
	if(aquila_vault_ensure_tables())
		var/credits = 0
		var/datum/DBQuery/q_bal = SSdbcore.NewQuery(
			"SELECT credits FROM [format_table_name("aquila_vault_accounts")] WHERE ckey = :ckey",
			list("ckey" = ckey),
		)
		if(q_bal.Execute() && q_bal.NextRow())
			credits = clamp(text2num(q_bal.item[1]) || 0, 0, aquila_vault_max_credits())
		qdel(q_bal)

		var/list/items = list()
		var/datum/DBQuery/q_items = SSdbcore.NewQuery(
			"SELECT id, item_type, item_name, item_desc, metadata FROM [format_table_name("aquila_vault_items")] WHERE ckey = :ckey ORDER BY id ASC LIMIT [AQUILA_VAULT_MAX_SLOTS]",
			list("ckey" = ckey),
		)
		if(q_items.Execute())
			while(q_items.NextRow())
				items += list(list(
					"slot_id" = text2num(q_items.item[1]),
					"item_type" = q_items.item[2],
					"name" = q_items.item[3],
					"desc" = q_items.item[4],
					"metadata" = q_items.item[5],
				))
		qdel(q_items)
		return list("credits" = credits, "items" = items)

	var/list/store = aquila_vault_read_json_store()
	var/credits = clamp(text2num(store["accounts"][ckey]) || 0, 0, aquila_vault_max_credits())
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

	var/list/state = aquila_vault_load_state(ckey)
	var/current = state["credits"] || 0
	var/cap = aquila_vault_max_credits()
	if(current + amount > cap)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Przekroczono limit pojemności Sejfu CentCom ([cap] kr.). Wolne miejsce: [max(0, cap - current)] kr.")

	if(!aquila_centcom_collect(account, amount, "Depozyt w Sejfie CentCom ([ckey])"))
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Brak wystarczających środków na koncie bankowym.")

	var/new_credits = current + amount
	if(aquila_vault_ensure_tables())
		var/datum/DBQuery/q_set = SSdbcore.NewQuery({"
			INSERT INTO [format_table_name("aquila_vault_accounts")] (ckey, credits)
			VALUES (:ckey, :credits)
			ON DUPLICATE KEY UPDATE credits = :credits
		"}, list("ckey" = ckey, "credits" = new_credits))
		var/ok = q_set.Execute()
		qdel(q_set)
		if(!ok)
			aquila_centcom_payout(account, amount, "Zwrot po błędzie zapisu Sejfu CentCom")
			GLOB.aquila_vault_locks -= ckey
			return list("ok" = FALSE, "error" = "Błąd zapisu stanu Sejfu do bazy SQL.")
	else
		var/list/store = aquila_vault_read_json_store()
		store["accounts"][ckey] = new_credits
		aquila_vault_write_json_store(store)

	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "credits" = new_credits, "msg" = "Wpłacono [amount] kr. do Sejfu CentCom (saldo sejfu: [new_credits] kr.).")

/// Wypłaca kredyty z Sejfu CentCom na konto bankowe w bieżącej rundzie (z rezerwy CentCom, maks. 3 000 kr./rundę)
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

	var/list/state = aquila_vault_load_state(ckey)
	var/current = state["credits"] || 0
	if(current < amount)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Brak tylu środków w Sejfie CentCom (saldo sejfu: [current] kr.).")

	var/new_credits = current - amount
	if(aquila_vault_ensure_tables())
		var/datum/DBQuery/q_set = SSdbcore.NewQuery({"
			UPDATE [format_table_name("aquila_vault_accounts")]
			SET credits = :credits
			WHERE ckey = :ckey
		"}, list("ckey" = ckey, "credits" = new_credits))
		var/ok = q_set.Execute()
		qdel(q_set)
		if(!ok)
			GLOB.aquila_vault_locks -= ckey
			return list("ok" = FALSE, "error" = "Błąd aktualizacji Sejfu CentCom.")
	else
		var/list/store = aquila_vault_read_json_store()
		store["accounts"][ckey] = new_credits
		aquila_vault_write_json_store(store)

	GLOB.aquila_vault_round_withdrawn[ckey] = (GLOB.aquila_vault_round_withdrawn[ckey] || 0) + amount
	aquila_centcom_payout(account, amount, "Wypłata z Sejfu CentCom ([ckey])")

	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "credits" = new_credits, "msg" = "Wypłacono [amount] kr. z Sejfu CentCom (pozostały limit rundowy: [aquila_vault_remaining_round_withdraw(ckey)] kr.).")

/// Deponuje dozwolony przedmiot (pamiątkę) do Sejfu CentCom (maks. 10 slotów) i natychmiast zapisuje
/proc/aquila_vault_deposit_item(ckey, obj/item/item)
	if(!ckey || !istype(item))
		return list("ok" = FALSE, "error" = "Nieprawidłowy przedmiot.")
	if(!aquila_vault_is_item_allowed(item))
		return list("ok" = FALSE, "error" = "Ten przedmiot nie znajduje się na białej liście Sejfu (dozwolone są wyłącznie pamiątki, nakrycia głowy, pluszaki, instrumenty, ozdobne okulary i puste akcesoria).")
	if(GLOB.aquila_vault_locks[ckey])
		return list("ok" = FALSE, "error" = "Trwa przetwarzanie innej operacji na Sejfie.")
	GLOB.aquila_vault_locks[ckey] = TRUE

	var/list/state = aquila_vault_load_state(ckey)
	var/list/items = state["items"]
	if(length(items) >= AQUILA_VAULT_MAX_SLOTS)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Sejf przedmiotów jest pełny (limit: [AQUILA_VAULT_MAX_SLOTS] slotów).")

	var/meta_json = json_encode(list("color" = item.color))
	var/i_type = "[item.type]"
	var/i_name = copytext_char(item.name, 1, 120)
	var/i_desc = copytext_char(item.desc || "", 1, 500)

	if(aquila_vault_ensure_tables())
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
		var/ok = q_ins.Execute()
		qdel(q_ins)
		if(!ok)
			GLOB.aquila_vault_locks -= ckey
			return list("ok" = FALSE, "error" = "Błąd zapisu przedmiotu do bazy SQL.")
	else
		var/list/store = aquila_vault_read_json_store()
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
		aquila_vault_write_json_store(store)

	qdel(item)
	GLOB.aquila_vault_locks -= ckey
	return list("ok" = TRUE, "msg" = "Zdeponowano „[i_name]” w Sejfie CentCom.")

/// Wypłaca przedmiot ze wskazanego slotu Sejfu CentCom i natychmiast usuwa zapis
/proc/aquila_vault_withdraw_item(ckey, slot_id, turf/drop_loc, mob/user = null)
	if(!ckey || !drop_loc)
		return list("ok" = FALSE, "error" = "Nieprawidłowe parametry odbioru.")
	if(GLOB.aquila_vault_locks[ckey])
		return list("ok" = FALSE, "error" = "Trwa przetwarzanie innej operacji na Sejfie.")
	GLOB.aquila_vault_locks[ckey] = TRUE

	var/list/state = aquila_vault_load_state(ckey)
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

	// Usuń wpis przed utworzeniem fizycznego obiektu i zapisz natychmiast
	if(aquila_vault_ensure_tables())
		var/datum/DBQuery/q_del = SSdbcore.NewQuery(
			"DELETE FROM [format_table_name("aquila_vault_items")] WHERE id = :id AND ckey = :ckey",
			list("id" = text2num(slot_id), "ckey" = ckey),
		)
		var/ok = q_del.Execute()
		qdel(q_del)
		if(!ok)
			GLOB.aquila_vault_locks -= ckey
			return list("ok" = FALSE, "error" = "Błąd usuwania slotu z bazy SQL.")
	else
		var/list/store = aquila_vault_read_json_store()
		var/list/ckey_items = islist(store["items"][ckey]) ? store["items"][ckey] : list()
		var/list/updated = list()
		for(var/list/entry as anything in ckey_items)
			if(text2num(entry["slot_id"]) != text2num(slot_id))
				updated += list(entry)
		store["items"][ckey] = updated
		aquila_vault_write_json_store(store)

	var/obj/item/spawned = new path(drop_loc)
	if(!aquila_vault_is_item_allowed(spawned))
		qdel(spawned)
		GLOB.aquila_vault_locks -= ckey
		return list("ok" = FALSE, "error" = "Przedmiot z archiwum nie spełnia bieżącej białej listy bezpieczeństwa.")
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
