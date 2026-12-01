// AQUILA - terminal Sejfu CentCom (depozyt i odbiór waluty oraz pamiątek między rundami)

/obj/machinery/centcom_vault
	name = "terminal Sejfu CentCom"
	desc = "Zabezpieczony terminal łączności z osobistą skrytką bankową CentCom przypisaną do konta pracownika (ckey). Pozwala przechowywać pamiątki (maks. 10 slotów) i rezerwę do 50 000 kr. między zmianami."
	icon = 'goon/icons/obj/goon_terminals.dmi'
	icon_state = "computer"
	density = TRUE
	anchored = TRUE
	circuit = /obj/item/circuitboard/machine/centcom_vault

/obj/machinery/centcom_vault/Initialize(mapload)
	. = ..()
	update_icon_state()

/obj/machinery/centcom_vault/update_icon_state()
	. = ..()
	icon_state = (machine_stat & (BROKEN | NOPOWER)) ? "computer_broken" : "computer"

/obj/machinery/centcom_vault/proc/resolve_account(mob/user)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		return H.get_personal_bank_account()
	return null

/obj/machinery/centcom_vault/attackby(obj/item/W, mob/user, params)
	if(machine_stat & (BROKEN | NOPOWER))
		return ..()

	if(default_deconstruction_screwdriver(user, "computer_broken", "computer", W))
		return TRUE
	if(default_deconstruction_crowbar(W))
		return TRUE
	if(default_unfasten_wrench(user, W))
		return TRUE

	if(!user.ckey)
		to_chat(user, "<span class='warning'>Błąd identyfikacji klucza użytkownika (brak aktywnego ckey).</span>")
		return TRUE
	if(istype(W, /obj/item))
		if(!aquila_vault_is_item_allowed(W))
			to_chat(user, "<span class='warning'>System bezpieczeństwa CentCom odrzucił [W]: Sejf przyjmuje tylko pamiątki, nakrycia głowy, pluszaki, instrumenty, ozdobne okulary i puste akcesoria.</span>")
			return TRUE
		// Przedmiot czeka na wynik zapisu poza światem (nullspace), żeby nikt go nie podniósł ani nie wypadł
		// z rozebranego terminala i nie został zdeponowany drugi raz
		var/ckey = user.ckey
		var/turf/fallback = get_turf(src)
		if(!user.temporarilyRemoveItemFromInventory(W))
			return TRUE
		W.moveToNullspace()
		var/list/res = aquila_vault_deposit_item(ckey, W)
		if(!res["ok"])
			if(!QDELETED(W))
				if(QDELETED(user))
					W.forceMove(fallback)
				else
					W.forceMove(user.drop_location())
					user.put_in_hands(W)
			to_chat(user, "<span class='warning'>[res["error"]]</span>")
			return TRUE
		to_chat(user, "<span class='notice'>[res["msg"]]</span>")
		SStgui.update_uis(src)
		return TRUE

	return ..()

/obj/machinery/centcom_vault/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CentcomVault", "Sejf Osobisty CentCom")
		ui.open()

/obj/machinery/centcom_vault/ui_data(mob/user)
	var/datum/bank_account/account = resolve_account(user)
	var/ckey = user?.ckey
	var/list/vault_state = ckey ? aquila_vault_load_state(ckey) : list("credits" = 0, "items" = list())
	return list(
		"ckey" = ckey,
		"has_account" = istype(account),
		"account_holder" = account ? account.account_holder : null,
		"bank_balance" = account ? round(account.account_balance) : 0,
		"vault_credits" = vault_state["credits"] || 0,
		"max_credits" = aquila_vault_max_credits(),
		"round_withdraw_limit" = aquila_vault_round_limit(),
		"round_withdraw_remaining" = aquila_vault_remaining_round_withdraw(ckey),
		"max_slots" = AQUILA_VAULT_MAX_SLOTS,
		"items" = vault_state["items"] || list(),
		"storage_mode" = vault_state["error"] ? "BŁĄD" : uppertext(aquila_vault_backend()),
	)

/obj/machinery/centcom_vault/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	var/ckey = user?.ckey
	if(!ckey)
		to_chat(user, "<span class='warning'>Brak autoryzacji ckey.</span>")
		return TRUE
	var/datum/bank_account/account = resolve_account(user)

	switch(action)
		if("deposit_credits")
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			var/list/res = aquila_vault_deposit_credits(ckey, account, amount)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("withdraw_credits")
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			var/list/res = aquila_vault_withdraw_credits(ckey, account, amount)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("withdraw_item")
			var/slot_id = text2num(params["slot_id"])
			var/list/res = aquila_vault_withdraw_item(ckey, slot_id, drop_location(), user)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

	return FALSE

/obj/item/circuitboard/machine/centcom_vault
	name = "terminal Sejfu CentCom (płytka maszyny)"
	icon_state = "generic"
	build_path = /obj/machinery/centcom_vault
	req_components = list(/obj/item/stock_parts/micro_laser = 1)

/datum/design/board/centcom_vault
	name = "Projekt maszyny (terminal Sejfu CentCom)"
	desc = "Płytka drukowana: terminal osobistego sejfu międzyrundowego CentCom."
	id = "centcom_vault"
	build_path = /obj/item/circuitboard/machine/centcom_vault
	category = list("Misc. Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_ALL
