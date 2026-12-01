// AQUILA - aplikacja bankowości osobistej na tablety NtOS

/datum/computer_file/program/bank
	filename = "bank"
	filedesc = "Bankowość osobista"
	category = PROGRAM_CATEGORY_CREW
	program_icon_state = "request"
	extended_desc = "Zarządzaj kontem, wymianą walut, akcjami działów, loterią i pakietem NFZ."
	requires_ntnet = FALSE
	usage_flags = PROGRAM_LAPTOP | PROGRAM_TABLET
	size = 0
	undeletable = TRUE
	tgui_id = "NtosBank"
	program_icon = "wallet"

/// Konto z karty w slocie albo własne konto użytkownika. Bez karty aplikacja nie pamięta poprzedniego konta,
/// więc podniesiony cudzy tablet bez karty nie daje dostępu do pieniędzy właściciela.
/datum/computer_file/program/bank/proc/resolve_account(mob/user)
	if(computer)
		var/obj/item/computer_hardware/card_slot/card_slot = computer.all_components[MC_CARD]
		var/obj/item/card/id/card = card_slot?.GetID()
		if(card?.registered_account && !istype(card.registered_account, /datum/bank_account/department))
			return card.registered_account
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		return H.get_personal_bank_account()
	return null

/datum/computer_file/program/bank/ui_data(mob/user)
	var/datum/bank_account/account = resolve_account(user)
	var/list/data = aquila_build_bank_ui_data(account, FALSE, user)
	data["ntnet_online"] = computer ? computer.get_ntnet_status() : FALSE
	return data

/datum/computer_file/program/bank/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	var/datum/bank_account/account = resolve_account(user)
	if(!account)
		to_chat(user, "<span class='warning'>Włóż kartę ID do tabletu, aby powiązać aplikację bankową z kontem.</span>")
		return TRUE

	if(computer && !computer.get_ntnet_status())
		to_chat(user, "<span class='warning'>BŁĄD: brak połączenia z siecią NTNet dla tej operacji.</span>")
		return TRUE

	return aquila_handle_bank_ui_act(account, action, params, user, null)
