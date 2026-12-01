// AQUILA - ubezpieczenia medyczne NFZ zasilające budżet Medbay (odrębne od ubezpieczenia aquilosowego w metacoin/perks.dm)

/// Słownik cen miesięcznych/wypłatowych pakietów NFZ
/proc/aquila_get_insurance_cost(tier)
	switch(tier)
		if(NFZ_INSURANCE_STANDARD)
			return NFZ_INSURANCE_STANDARD_COST
		if(NFZ_INSURANCE_PREMIUM)
			return NFZ_INSURANCE_PREMIUM_COST
	return 0

/// Waga priorytetu w kolejce klonowania (im wyższa, tym wyżej na liście)
/proc/aquila_get_insurance_priority(tier)
	switch(tier)
		if(NFZ_INSURANCE_PREMIUM)
			return 2
		if(NFZ_INSURANCE_STANDARD)
			return 1
	return 0

/// Czy pakiet NFZ pokrywa opłatę za klonowanie w trybie full_ancap
/datum/bank_account/proc/aquila_has_nfz_cloning_coverage()
	return insurance_tier == NFZ_INSURANCE_STANDARD || insurance_tier == NFZ_INSURANCE_PREMIUM

/// Zmiana pakietu NFZ; przy wyborze droższego pakietu pierwsza składka pobierana jest od razu na rzecz Medbay
/proc/aquila_set_nfz_insurance(datum/bank_account/account, new_tier)
	if(!istype(account))
		return list("ok" = FALSE, "error" = "Nieprawidłowe konto.")
	if(!(new_tier in list(NFZ_INSURANCE_NONE, NFZ_INSURANCE_STANDARD, NFZ_INSURANCE_PREMIUM)))
		return list("ok" = FALSE, "error" = "Nieznany wariant ubezpieczenia NFZ.")
	if(account.insurance_tier == new_tier)
		return list("ok" = FALSE, "error" = "Ten pakiet NFZ jest już aktywny.")

	var/old_cost = aquila_get_insurance_cost(account.insurance_tier)
	var/new_cost = aquila_get_insurance_cost(new_tier)
	if(new_cost > old_cost)
		var/datum/bank_account/med = SSeconomy?.get_dep_account(ACCOUNT_MED)
		// Dopłata tylko różnicy: pełną składkę nowego pakietu pobierze najbliższa wypłata
		var/difference = new_cost - old_cost
		if(!med?.transfer_money(account, difference))
			return list("ok" = FALSE, "error" = "Brak środków na dopłatę do pakietu NFZ ([difference] kr.).")
	account.insurance_tier = new_tier
	var/label = new_tier == NFZ_INSURANCE_NONE ? "Brak" : (new_tier == NFZ_INSURANCE_STANDARD ? "Standard ([NFZ_INSURANCE_STANDARD_COST] kr./wypłatę)" : "Premium ([NFZ_INSURANCE_PREMIUM_COST] kr./wypłatę)")
	return list("ok" = TRUE, "msg" = "Zmieniono pakiet NFZ na: [label].")

/// Pobiera składkę NFZ przy wypłacie pensji i przekazuje ją na konto Medbay
/datum/bank_account/proc/aquila_process_insurance_deduction()
	var/cost = aquila_get_insurance_cost(insurance_tier)
	if(cost <= 0)
		return TRUE
	var/datum/bank_account/med = SSeconomy?.get_dep_account(ACCOUNT_MED)
	if(!med)
		return FALSE
	if(med.transfer_money(src, cost))
		return TRUE
	bank_card_talk("Uwaga: zawieszono pakiet NFZ ([insurance_tier]) z powodu braku środków na składkę ([cost] kr.).")
	insurance_tier = NFZ_INSURANCE_NONE
	return FALSE

/// Sortuje rekordy konsoli klonowania malejąco według priorytetu NFZ
/proc/aquila_sort_cloning_records(list/records_list)
	if(!length(records_list) || length(records_list) < 2)
		return
	for(var/i = 2 to length(records_list))
		var/list/key_entry = records_list[i]
		var/key_prio = key_entry["nfz_priority"] || 0
		var/j = i - 1
		while(j >= 1 && ((records_list[j]["nfz_priority"] || 0) < key_prio))
			records_list[j + 1] = records_list[j]
			j--
		records_list[j + 1] = key_entry

/// Rejestr sygnałów NFZ na każdej postaci ludzkiej (alert krytyczny Premium; examine MedHUD przez nadpisanie poniżej)
/mob/living/carbon/human/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_MOB_STATCHANGE, PROC_REF(aquila_on_nfz_statchange))

/mob/living/carbon/human/examine(mob/user)
	. = ..()
	aquila_nfz_medhud_examine(user, .)

/mob/living/carbon/human/proc/aquila_nfz_medhud_examine(mob/user, list/examine_list)
	if(!user)
		return
	var/datum/atom_hud/adv_hud = GLOB.huds[DATA_HUD_MEDICAL_ADVANCED]
	var/datum/atom_hud/basic_hud = GLOB.huds[DATA_HUD_MEDICAL_BASIC]
	if(!adv_hud?.hudusers[user] && !basic_hud?.hudusers[user])
		return
	var/datum/bank_account/acc = get_personal_bank_account()
	if(!acc)
		return
	switch(acc.insurance_tier)
		if(NFZ_INSURANCE_PREMIUM)
			examine_list += "<span class='nicegreen'>Polisa NFZ: <b>PREMIUM</b> (priorytet klonowania i alert kryt.).</span>"
		if(NFZ_INSURANCE_STANDARD)
			examine_list += "<span class='info'>Polisa NFZ: <b>STANDARD</b> (priorytetowe klonowanie).</span>"

/mob/living/carbon/human/proc/aquila_on_nfz_statchange(datum/source, new_stat)
	SIGNAL_HANDLER
	if(new_stat < SOFT_CRIT || new_stat >= DEAD)
		return
	var/datum/bank_account/acc = get_personal_bank_account()
	if(!acc || acc.insurance_tier != NFZ_INSURANCE_PREMIUM)
		return
	if(world.time < acc.next_crit_alert_time)
		return
	acc.next_crit_alert_time = world.time + NFZ_PREMIUM_CRIT_COOLDOWN
	var/loc_name = get_area_name(src) || "nieznana lokacja"
	aquila_send_medical_nfz_alert("ALARM NFZ PREMIUM: pacjent [real_name] w stanie krytycznym — lokalizacja: [loc_name].", src)

GLOBAL_DATUM(aquila_nfz_radio, /obj/item/radio/headset/headset_med)

/// Alert na kanał medyczny: przez system ogłoszeń, a bez niego przez niewidzialne radio przy pacjencie
/// (sygnał radia liczy poziom z turfa nadajnika, więc radio w nullspace nic by nie wysłało)
/proc/aquila_send_medical_nfz_alert(message, atom/origin)
	if(!message)
		return FALSE
	if(bitrunning_announce(message, RADIO_CHANNEL_MEDICAL))
		return TRUE
	var/turf/origin_turf = get_turf(origin)
	if(!origin_turf)
		return FALSE
	if(QDELETED(GLOB.aquila_nfz_radio))
		var/obj/item/radio/headset/headset_med/radio = new()
		radio.subspace_transmission = TRUE
		radio.freqlock = TRUE
		radio.invisibility = INVISIBILITY_ABSTRACT
		radio.anchored = TRUE
		GLOB.aquila_nfz_radio = radio
	GLOB.aquila_nfz_radio.forceMove(origin_turf)
	GLOB.aquila_nfz_radio.talk_into(GLOB.aquila_nfz_radio, message, RADIO_CHANNEL_MEDICAL)
	return TRUE
