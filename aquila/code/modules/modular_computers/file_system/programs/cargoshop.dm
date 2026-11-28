// AQUILA - aplikacja Cargoshop P2P na tablety NtOS (przeglądanie, zakup z poleceniem, reklamy)

/datum/computer_file/program/cargoshop
	filename = "cargoshop"
	filedesc = "Cargoshop InPost P2P"
	category = PROGRAM_CATEGORY_SUPL
	program_icon_state = "request"
	extended_desc = "Giełda ogłoszeń załogi z dostawą przez paczkomat InPost, kodami poleceń (5%) i reklamami w sieci NT."
	requires_ntnet = TRUE
	usage_flags = PROGRAM_LAPTOP | PROGRAM_TABLET
	size = 0
	undeletable = TRUE
	tgui_id = "NtosCargoshop"
	program_icon = "shopping-cart"

/datum/computer_file/program/cargoshop/proc/resolve_account(mob/user)
	if(computer)
		var/obj/item/computer_hardware/card_slot/card_slot = computer.all_components[MC_CARD]
		var/obj/item/card/id/card = card_slot?.GetID()
		if(card?.registered_account)
			return card.registered_account
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		return H.aquila_get_holopay_account()
	return null

/datum/computer_file/program/cargoshop/ui_data(mob/user)
	var/datum/bank_account/account = resolve_account(user)
	return aquila_build_cargoshop_ui_data(account, FALSE, null)

/datum/computer_file/program/cargoshop/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	var/datum/bank_account/account = resolve_account(user)
	if(!account)
		to_chat(user, "<span class='warning'>Włóż kartę ID do tabletu lub aktywuj portfel Holopay.</span>")
		return TRUE

	switch(action)
		if("buy")
			var/listing_id = text2num(params["id"])
			var/dest_tag = text2num(params["dest_tag"]) || 0
			var/ref_code = params["referral"]
			var/list/res = aquila_cargoshop_buy_listing(listing_id, account, user.ckey, dest_tag, ref_code, user)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("cancel")
			var/listing_id = text2num(params["id"])
			var/list/res = aquila_cargoshop_cancel_listing(listing_id, account, user, computer)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("advertise")
			var/listing_id = text2num(params["id"])
			var/list/res = aquila_cargoshop_send_ad(listing_id, account, user)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

	return FALSE
