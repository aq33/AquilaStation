// AQUILA - płatności zbliżeniowe Holopay oraz eksport fizycznych holożetonów i gotówki w Cargo

/// Zwraca konto bankowe pasujące do płatności zbliżeniowej Holopay (karta ID lub aktywna aplikacja Bank w tablecie NtOS)
/mob/proc/aquila_get_holopay_account()
	RETURN_TYPE(/datum/bank_account)
	return null

/mob/living/carbon/human/aquila_get_holopay_account()
	RETURN_TYPE(/datum/bank_account)
	var/obj/item/card/id/worn_id = get_idcard(TRUE)
	if(worn_id?.registered_account)
		return worn_id.registered_account

	// Szukaj uruchomionego/skonfigurowanego tabletu NtOS z programem bankowym przy sobie
	var/list/candidates = list()
	for(var/obj/item/I in list(get_active_held_item(), get_inactive_held_item(), wear_id, belt, l_store, r_store))
		if(istype(I, /obj/item/modular_computer))
			candidates += I
		else if(istype(I))
			for(var/obj/item/modular_computer/MC in I.contents)
				candidates += MC

	var/datum/bank_account/personal = get_personal_bank_account()
	for(var/obj/item/modular_computer/computer as anything in candidates)
		var/obj/item/computer_hardware/card_slot/card_slot = computer.all_components?[MC_CARD]
		var/obj/item/card/id/slot_card = card_slot?.GetID()
		if(slot_card?.registered_account)
			return slot_card.registered_account
		var/obj/item/computer_hardware/hard_drive/drive = computer.all_components?[MC_HDD]
		if(!drive)
			continue
		for(var/datum/computer_file/program/bank/bank_app in drive.stored_files)
			if(!bank_app.holopay_enabled)
				continue
			if(bank_app.linked_account_id)
				var/datum/bank_account/linked = find_bank_account_by_id(bank_app.linked_account_id)
				if(linked)
					return linked
			if(personal)
				bank_app.linked_account_id = personal.account_id
				return personal
	return null

/// Eksport fizycznych holożetonów przez prom zaopatrzenia
/datum/export/holochip
	unit_name = "holożeton"
	cost = 1
	k_elasticity = 0
	export_types = list(/obj/item/holochip)

/datum/export/holochip/get_cost(obj/O, allowed_categories = NONE, apply_elastic = TRUE)
	var/obj/item/holochip/H = O
	if(!istype(H) || H.credits <= 0)
		return 0
	return round(H.credits)

/// Eksport banknotów NT przez prom zaopatrzenia
/datum/export/spacecash
	unit_name = "gotówka NT"
	cost = 1
	k_elasticity = 0
	export_types = list(/obj/item/stack/spacecash)

/datum/export/spacecash/get_amount(obj/O)
	var/obj/item/stack/spacecash/S = O
	if(!istype(S))
		return 0
	return S.amount

/datum/export/spacecash/get_cost(obj/O, allowed_categories = NONE, apply_elastic = TRUE)
	var/obj/item/stack/spacecash/S = O
	if(!istype(S))
		return 0
	return round(S.get_item_credit_value())

/// Eksport Żetonów Syndykatu po bieżącym kursie giełdowym
/datum/export/syndicate_tokens
	unit_name = "żeton Syndykatu"
	cost = CURRENCY_SYNDICATE_BASE_RATE
	k_elasticity = 0
	export_types = list(/obj/item/stack/syndicate_tokens)

/datum/export/syndicate_tokens/get_amount(obj/O)
	var/obj/item/stack/syndicate_tokens/S = O
	if(!istype(S))
		return 0
	return S.amount

/datum/export/syndicate_tokens/get_cost(obj/O, allowed_categories = NONE, apply_elastic = TRUE)
	var/obj/item/stack/syndicate_tokens/S = O
	if(!istype(S))
		return 0
	return round(S.amount * aquila_get_currency_rate(CURRENCY_SYNDICATE))
