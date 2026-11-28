// AQUILA - aplikacja bankowości osobistej i portfela zbliżeniowego Holopay na tablety NtOS

/datum/computer_file/program/bank
	filename = "bank"
	filedesc = "Bankowość osobista i portfel Holopay"
	category = PROGRAM_CATEGORY_CREW
	program_icon_state = "request"
	extended_desc = "Zarządzaj kontem, portfelem NtOS Holopay, wymianą walut, akcjami działów, loterią i pakietem NFZ."
	requires_ntnet = FALSE
	usage_flags = PROGRAM_LAPTOP | PROGRAM_TABLET
	size = 0
	undeletable = TRUE
	tgui_id = "NtosBank"
	program_icon = "wallet"
	/// ID konta powiązanego z tym tabletem do płatności zbliżeniowych Holopay
	var/linked_account_id
	/// Czy tablet odpowiada na zapytania zbliżeniowe Holopay
	var/holopay_enabled = TRUE

/datum/computer_file/program/bank/proc/resolve_account(mob/user)
	if(computer)
		var/obj/item/computer_hardware/card_slot/card_slot = computer.all_components[MC_CARD]
		var/obj/item/card/id/card = card_slot?.GetID()
		if(card?.registered_account)
			linked_account_id = card.registered_account.account_id
			return card.registered_account
	if(linked_account_id)
		var/datum/bank_account/linked = find_bank_account_by_id(linked_account_id)
		if(linked)
			return linked
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		var/datum/bank_account/personal = H.get_personal_bank_account()
		if(personal)
			linked_account_id = personal.account_id
			return personal
	return null

/datum/computer_file/program/bank/ui_data(mob/user)
	var/datum/bank_account/account = resolve_account(user)
	var/list/data = aquila_build_bank_ui_data(account, FALSE, user)
	data["holopay_enabled"] = holopay_enabled
	data["ntnet_online"] = computer ? computer.get_ntnet_status() : FALSE
	return data

/datum/computer_file/program/bank/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(action == "toggle_holopay")
		holopay_enabled = !holopay_enabled
		to_chat(user, "<span class='notice'>Płatności zbliżeniowe Holopay na tym tablecie: [holopay_enabled ? "WŁĄCZONE" : "WYŁĄCZONE"].</span>")
		return TRUE

	var/datum/bank_account/account = resolve_account(user)
	if(!account)
		to_chat(user, "<span class='warning'>Włóż kartę ID do tabletu, aby powiązać aplikację bankową z kontem.</span>")
		return TRUE

	// Portfel lokalny (przelewy z/do portfela) działa też poza zasięgiem NTNet; operacje giełdowe/przelewy wymagają NTNet
	if(!(action in list("wallet_deposit", "wallet_withdraw", "set_wallet_split")) && computer && !computer.get_ntnet_status())
		to_chat(user, "<span class='warning'>BŁĄD: brak połączenia z siecią NTNet dla tej operacji.</span>")
		return TRUE

	return aquila_handle_bank_ui_act(account, action, params, user, null)
