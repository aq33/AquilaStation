// AQUILA - medale zostają między rundami (pomysł: tgstation/TerraGov-Marine-Corps#17141 i #17739).
// Nadanie medalu z uzasadnieniem (przypinanie przez dowództwo) zapisuje wpis w pliku gracza, jak ryciny i tatuaże.
// Przy wejściu do gry postać z zapisanymi medalami dostaje w plecaku kasetkę z nimi.
// Plik na ckey (data/aquila_medals/<ckey>.json), wpis wiąże medal z ckey i imieniem postaci, więc dwie postacie
// o tym samym imieniu u różnych graczy się nie mieszają. Rozmiar pilnuje limit wpisów na gracza.

/// Wersja formatu pliku medali
#define AQ_MEDAL_PERSISTENCE_VERSION 1
/// Najwyżej tyle wpisów na gracza (najstarsze wypadają)
#define AQ_MEDALS_PER_CKEY 50
/// Najwyżej tyle znaków uzasadnienia trafia do pliku
#define AQ_MEDAL_REASON_MAX 140

/// Folder plików z medalami (test podmienia go na własny)
GLOBAL_VAR_INIT(aq_medal_save_dir, "data/aquila_medals/")
GLOBAL_PROTECT(aq_medal_save_dir)

/proc/aq_medal_file(ckey)
	ckey = ckey(ckey)
	if(!ckey)
		return null
	return file("[GLOB.aq_medal_save_dir][ckey].json")

/// Wszystkie zapisane medale gracza (lista wpisów: character, medal, name, reason, commender, date, round)
/proc/aq_load_medals(ckey)
	var/medal_file = aq_medal_file(ckey)
	if(!medal_file)
		return list()
	// Poprawny .new to zapis, który nie zdążył (albo nie zdołał) podmienić pliku głównego, więc jest nowszy od niego
	var/json_text = aq_medal_file_text(file("[medal_file].new")) || aq_medal_file_text(medal_file)
	if(!json_text)
		return list()
	var/list/json = json_decode(json_text)
	var/list/entries = json?["entries"]
	return islist(entries) ? entries : list()

/// Treść pliku, gdy istnieje i ma poprawny JSON, inaczej null
/proc/aq_medal_file_text(medal_file)
	if(!fexists(medal_file))
		return null
	var/json_text = file2text(medal_file)
	return rustg_json_is_valid(json_text) ? json_text : null

/// Plik ma dokładnie tę treść: zapis się udał, a nie został w nim stary, też poprawny JSON
/proc/aq_medal_file_holds(medal_file, expected)
	var/json_text = aq_medal_file_text(medal_file)
	return json_text && trim(json_text) == trim(expected)

/// Każdy krok usuwa kopię dopiero po sprawdzeniu, że następna ma oczekiwaną treść. Przy błędzie zostaje .new
/// (czytany przez aq_load_medals przed plikiem głównym) albo nietknięty plik główny, a wynik to FALSE.
/proc/aq_write_medals(ckey, list/entries)
	var/medal_file = aq_medal_file(ckey)
	if(!medal_file)
		return FALSE
	var/pending_file = file("[medal_file].new")
	// Po przerwanym zapisie najnowsza kopia historii jest w .new: najpierw wraca do pliku głównego, dopiero potem .new znika
	var/pending_text = aq_medal_file_text(pending_file)
	if(pending_text)
		fdel(medal_file)
		WRITE_FILE(medal_file, pending_text)
		if(!aq_medal_file_holds(medal_file, pending_text))
			return FALSE
	fdel(pending_file)
	if(!length(entries))
		fdel(medal_file)
		// Nieudane usunięcie: medal wróciłby przy następnym wejściu, więc wywołujący dostaje FALSE
		return !fexists(medal_file) && !fexists(pending_file)
	if(length(entries) > AQ_MEDALS_PER_CKEY)
		entries = entries.Copy(length(entries) - AQ_MEDALS_PER_CKEY + 1)
	// Najpierw pełna nowa treść obok, dopiero potem podmiana pliku głównego
	var/json_text = json_encode(list("version" = AQ_MEDAL_PERSISTENCE_VERSION, "entries" = entries))
	WRITE_FILE(pending_file, json_text)
	if(!aq_medal_file_holds(pending_file, json_text))
		fdel(pending_file) // nieudana kopia; plik główny zostaje nietknięty
		return FALSE
	fdel(medal_file)
	WRITE_FILE(medal_file, json_text)
	if(!aq_medal_file_holds(medal_file, json_text))
		return FALSE // pełna nowa treść czeka w .new
	fdel(pending_file)
	return TRUE

/// Dopisuje nadany medal do pliku gracza
/proc/aq_save_medal(ckey, character, obj/item/clothing/accessory/medal/medal, reason, commender)
	if(!ckey(ckey) || !character || !istype(medal))
		return FALSE
	var/list/entries = aq_load_medals(ckey)
	entries += list(list(
		"character" = "[character]",
		"medal" = "[medal.type]",
		"name" = "[medal.name]",
		"reason" = copytext_char("[reason]", 1, AQ_MEDAL_REASON_MAX + 1),
		"commender" = "[commender]",
		"date" = time2text(world.realtime, "YYYY-MM-DD"),
		"round" = "[GLOB.round_id]",
	))
	return aq_write_medals(ckey, entries)

/// Hak z przypinania medalu (code/modules/clothing/under/accessories.dm)
/obj/item/clothing/accessory/medal/proc/aq_record_persistent(mob/living/carbon/human/recipient, mob/living/commender, reason, recipient_ckey)
	// Ciało, z którego gracz wyszedł jako duch (także pośmiertny medal), nie ma ckey, ale umysł zna klucz gracza
	recipient_ckey = recipient_ckey || recipient?.ckey || ckey(recipient?.mind?.key)
	if(!recipient_ckey || !reason)
		return FALSE
	if(aq_save_medal(recipient_ckey, recipient.real_name, src, reason, commender?.real_name))
		return TRUE
	// Medal zostaje nadany w tej rundzie, ale nie wróci w następnej: dowódca i admini o tym wiedzą
	to_chat(commender, span_warning("Nie udało się zapisać medalu [recipient.real_name] między rundami. W tej rundzie medal jest nadany."))
	message_admins("Zapis medalu [recipient_ckey] ([recipient.real_name], [name]) między rundami się nie udał.")
	return FALSE

/// Medale zapisane dla tej postaci gracza, od najstarszego
/proc/aq_medals_for_character(ckey, character)
	. = list()
	for(var/list/entry as anything in aq_load_medals(ckey))
		if(islist(entry) && entry["character"] == character)
			. += list(entry)

/// Odtwarza medal z wpisu (napis z uzasadnieniem jak przy nadaniu)
/proc/aq_medal_from_entry(list/entry, atom/location)
	var/medal_type = text2path(entry["medal"])
	if(!ispath(medal_type, /obj/item/clothing/accessory/medal))
		return null
	var/obj/item/clothing/accessory/medal/medal = new medal_type(location)
	medal.commended = TRUE
	medal.desc += "<br>Napis głosi: [entry["reason"]] - [entry["commender"]] ([entry["date"]])"
	return medal

/obj/item/storage/lockbox/medal/aq_personal
	name = "osobista kasetka z medalami"
	desc = "Kasetka z medalami nadanymi w poprzednich rejsach."
	req_access = null

/obj/item/storage/lockbox/medal/aq_personal/ComponentInitialize()
	. = ..()
	var/datum/component/storage/STR = GetComponent(/datum/component/storage)
	STR.locked = FALSE

/obj/item/storage/lockbox/medal/aq_personal/PopulateContents()
	return

/// Kasetka z medalami tej postaci albo null, gdy nie ma żadnego
/proc/aq_build_medal_box(ckey, character, atom/location)
	var/list/entries = aq_medals_for_character(ckey, character)
	if(!length(entries))
		return null
	var/obj/item/storage/lockbox/medal/aq_personal/box = new(location)
	var/datum/component/storage/STR = box.GetComponent(/datum/component/storage)
	// Kasetka mieści tyle, ile zwykła: najnowsze medale
	var/first = max(1, length(entries) - STR.max_items + 1)
	for(var/i in first to length(entries))
		aq_medal_from_entry(entries[i], box)
	box.open = TRUE
	box.update_icon()
	return box

/datum/job/after_spawn(mob/living/H, mob/M, latejoin = FALSE)
	. = ..()
	aq_give_medal_box(H, M)

/datum/job/proc/aq_give_medal_box(mob/living/carbon/human/H, mob/M)
	if(!istype(H))
		return
	var/ckey = M?.client?.ckey || M?.ckey
	if(!ckey)
		return
	var/obj/item/storage/lockbox/medal/aq_personal/box = aq_build_medal_box(ckey, H.real_name, H)
	if(!box)
		return
	if(!H.equip_to_slot_if_possible(box, ITEM_SLOT_BACKPACK, disable_warning = TRUE))
		H.put_in_hands(box)

// ---------------------------------------------------------------- odebranie zapisanego medalu przez admina

/world/AVerbsAdmin()
	. = ..()
	. += /client/proc/aq_revoke_saved_medal

/client/proc/aq_revoke_saved_medal()
	set name = "Revoke Saved Medal"
	set desc = "Usuwa medal zapisany między rundami (kasetka z medalami przy wejściu do gry)."
	set category = "Admin"
	if(!check_rights(R_ADMIN))
		return
	var/target_ckey = ckey(input(usr, "Ckey gracza", "Zapisane medale") as text|null)
	if(!target_ckey)
		return
	var/list/entries = aq_load_medals(target_ckey)
	if(!length(entries))
		to_chat(usr, "<span class='notice'>[target_ckey] nie ma zapisanych medali.</span>")
		return
	var/list/choices = list()
	for(var/i in 1 to length(entries))
		var/list/entry = entries[i]
		choices["[i]. [entry["character"]]: [entry["name"]] ([entry["date"]], runda [entry["round"]]) - [entry["reason"]]"] = i
	var/choice = input(usr, "Który medal odebrać?", "Zapisane medale") as null|anything in choices
	if(!choice)
		return
	// Plik mógł się zmienić w trakcie wyboru: usuwamy ten sam wpis, jeśli dalej tam jest
	var/list/chosen = entries[choices[choice]]
	entries = aq_load_medals(target_ckey)
	var/index = aq_medal_entry_index(entries, chosen)
	if(!index)
		to_chat(usr, "<span class='warning'>Ten medal zniknął już z pliku.</span>")
		return
	entries.Cut(index, index + 1)
	if(!aq_write_medals(target_ckey, entries))
		to_chat(usr, "<span class='warning'>Zapis pliku medali [target_ckey] nie został potwierdzony: medal może dalej być zapisany. Spróbuj ponownie.</span>")
		return
	log_admin("[key_name(usr)] revoked saved medal of [target_ckey]: [chosen["character"]], [chosen["medal"]], [chosen["reason"]]")
	message_admins("[key_name_admin(usr)] odbiera zapisany medal [target_ckey]: [chosen["character"]], [chosen["name"]].")

/proc/aq_medal_entry_index(list/entries, list/wanted)
	for(var/i in 1 to length(entries))
		var/list/entry = entries[i]
		if(!islist(entry))
			continue
		var/same = TRUE
		for(var/key in wanted)
			if(entry[key] != wanted[key])
				same = FALSE
				break
		if(same)
			return i
	return 0

#undef AQ_MEDAL_PERSISTENCE_VERSION
#undef AQ_MEDALS_PER_CKEY
#undef AQ_MEDAL_REASON_MAX
