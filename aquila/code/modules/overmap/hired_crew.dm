// AQUILA - Żandarmeria cz. 2 (C16): ochroniarz do wynajęcia z kriokapsuły.
// Pomysł z FTL13 (stary kod, code/game/objects/structures/ghost_crew_spawners.dm: /obj/effect/mob_spawn/human/purchasable/security).
// Kapsułę sprzedaje White Rapids (handlarz broni NT): 4000 kr, 1 sztuka w dostawie; przylatuje kapsułą zaopatrzenia do magazynu.
// Załogant klika kapsułę: ankieta dla duchów (każdy duch, poza zbanowanymi na stanowisko Żandarma), wybrany budzi się
// jako Żandarm z wyposażeniem stanowiska, kartą, kontem bankowym i wpisem do manifestu. Pusta kapsuła już nic nie robi.

/obj/structure/aq_hired_cryopod
	name = "kriokapsuła najemnika"
	desc = "Stara kapsuła kriogeniczna z oszronioną szybą. W środku śpi ochroniarz wynajęty od White Rapids. Kliknij ją, żeby rozpocząć wybudzanie."
	icon = 'icons/obj/cryogenic2.dmi'
	icon_state = "oldpod"
	density = TRUE
	anchored = FALSE
	max_integrity = 200
	/// Trwa ankieta wśród duchów
	var/polling = FALSE
	/// Ochroniarz już się obudził
	var/used = FALSE
	/// Stanowisko budzonego ochroniarza
	var/job_title = JOB_NAME_SECURITYOFFICER
	/// Ile trwa ankieta
	var/poll_time = 30 SECONDS

/obj/structure/aq_hired_cryopod/examine(mob/user)
	. = ..()
	if(used)
		. += "<span class='notice'>Kapsuła jest pusta.</span>"
	else if(polling)
		. += "<span class='notice'>Trwa wybudzanie.</span>"

/obj/structure/aq_hired_cryopod/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(used)
		to_chat(user, "<span class='warning'>Kapsuła jest pusta.</span>")
		return TRUE
	if(polling)
		to_chat(user, "<span class='warning'>Wybudzanie już trwa.</span>")
		return TRUE
	polling = TRUE
	user.visible_message("<span class='notice'>[user] uruchamia procedurę wybudzania [src].</span>", \
		"<span class='notice'>Uruchamiasz procedurę wybudzania. Kapsuła szuka śpiącego umysłu...</span>")
	playsound(src, 'sound/machines/hiss.ogg', 40, TRUE)
	log_game("[key_name(user)] started waking a hired guard from [src] at [AREACOORD(src)]")
	INVOKE_ASYNC(src, PROC_REF(poll_guard))
	return TRUE

/// Ankieta wśród duchów; bez chętnych kapsuła czeka na kolejną próbę
/obj/structure/aq_hired_cryopod/proc/poll_guard()
	var/list/mob/dead/observer/candidates = pollGhostCandidates("Czy chcesz zagrać ochroniarzem ([job_title]) wynajętym przez załogę i wybudzonym z kriokapsuły?", job_title, null, poll_time, FALSE, alert_pic = src)
	if(QDELETED(src) || used)
		return
	polling = FALSE
	for(var/mob/dead/observer/candidate as anything in candidates)
		if(candidate.key && candidate.client)
			spawn_guard(candidate)
			return
	visible_message("<span class='warning'>[src] syczy, ale nikt się nie budzi. Spróbujcie później.</span>")

/// Budzi ochroniarza i oddaje go kandydatowi (bez kandydata ciało zostaje bez gracza). Druga aktywacja nic nie robi.
/obj/structure/aq_hired_cryopod/proc/spawn_guard(mob/dead/observer/candidate)
	if(used)
		return null
	used = TRUE
	polling = FALSE
	icon_state = "oldpod-open"
	desc = "Pusta, otwarta kapsuła kriogeniczna."
	var/mob/living/carbon/human/guard = new(get_turf(src))
	var/datum/character_save/random_character = new // bez gatunku copy_to() losuje imię, płeć, gatunek i wygląd
	random_character.copy_to(guard)
	guard.dna.update_dna_identity()
	guard.name = guard.real_name
	if(candidate?.key)
		guard.key = candidate.key
	guard.mind_initialize()
	guard.mind.assigned_role = job_title
	guard.job = job_title
	var/datum/job/job = SSjob.GetJob(job_title)
	job?.equip(guard, FALSE, FALSE, TRUE, null, guard.client)
	guard.add_mob_memory(/datum/memory/key/account, remembered_id = guard.account_id)
	job?.after_spawn(guard, guard, TRUE)
	GLOB.data_core.manifest_inject(guard)
	if(guard.client)
		to_chat(guard, "<span class='big bold'>Ochroniarz do wynajęcia</span>")
		to_chat(guard, "<span class='notice'>Budzisz się w kriokapsule White Rapids. Załoga tego okrętu wynajęła cię jako ochroniarza: podlegasz Żandarmerii i dowództwu okrętu jak każdy [job_title].</span>")
		to_chat(guard, "<span class='notice'>Spałeś przez całą podróż: twoja postać nie wie nic o wydarzeniach tej rundy ani o tym, kto zginął i dlaczego. Zgłoś się do Żandarmerii po rozkazy.</span>")
		AnnounceArrival(guard, job_title)
		GLOB.joined_player_list += guard.ckey
		log_manifest(guard.mind.key, guard.mind, guard, latejoin = TRUE)
	log_game("[key_name(guard)] woke up as a hired guard ([job_title]) from [src] at [AREACOORD(src)]")
	return guard

// ===== oferta White Rapids =====

/datum/trader_item/aq_hired_guard
	name = "Kriokapsuła z ochroniarzem"
	desc = "Wynajęty Żandarm śpi w kriokapsule, która przylatuje do magazynu. Kliknij kapsułę, żeby go obudzić: postacią zagra chętny duch."
	price = 4000
	stock = 1
	unlock_path = /obj/structure/aq_hired_cryopod

/// White Rapids sprzedaje jedną kapsułę za stałe 4000 kr (bez losowania ceny i liczby sztuk jak przy innych towarach)
/datum/trader/stock_items()
	if(type == /datum/trader/armsdealer)
		sold_items |= list(/datum/trader_item/aq_hired_guard)
	. = ..()
	for(var/datum/trader_item/aq_hired_guard/item in stonks)
		var/old_line = "[item.stock]× [item.name] ([item.price] za szt.)"
		item.price = initial(item.price)
		item.stock = initial(item.stock)
		yellow_pages_dat = replacetext(yellow_pages_dat, old_line, "[item.stock]× [item.name] ([item.price] za szt.)")
