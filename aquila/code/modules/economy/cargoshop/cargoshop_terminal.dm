// AQUILA - terminal paczkowy i depozytowy Cargoshop P2P (współpracuje z siecią paczkomatów InPost)

/obj/machinery/cargoshop_terminal
	name = "terminal Cargoshop InPost"
	desc = "Samoobsługowy terminal giełdy P2P Cargoshop InPost. Pozwala wystawiać własne przedmioty z wysyłką do paczkomatu oraz odbierać oczekujące paczki."
	icon = 'goon/icons/obj/goon_terminals.dmi'
	icon_state = "computer"
	density = TRUE
	anchored = TRUE
	circuit = /obj/item/circuitboard/machine/cargoshop_terminal
	/// Przedmiot chwilowo umieszczony w podajniku terminala przed potwierdzeniem ceny
	var/obj/item/staged_item
	/// Włożona karta ID sprzedawcy/kupującego
	var/obj/item/card/id/inserted_card

/obj/machinery/cargoshop_terminal/Initialize(mapload)
	. = ..()
	update_icon_state()

/obj/machinery/cargoshop_terminal/Destroy()
	if(staged_item)
		staged_item.forceMove(drop_location())
		staged_item = null
	if(inserted_card)
		inserted_card.forceMove(drop_location())
		inserted_card = null
	return ..()

/obj/machinery/cargoshop_terminal/update_icon_state()
	. = ..()
	icon_state = (machine_stat & (BROKEN | NOPOWER)) ? "computer_broken" : "computer"

/obj/machinery/cargoshop_terminal/proc/resolve_account(mob/user)
	if(inserted_card?.registered_account)
		return inserted_card.registered_account
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		return H.aquila_get_holopay_account()
	return null

/obj/machinery/cargoshop_terminal/attackby(obj/item/W, mob/user, params)
	if(machine_stat & (BROKEN | NOPOWER))
		return ..()

	if(istype(W, /obj/item/card/id))
		var/obj/item/card/id/card = W
		if(!card.registered_account)
			to_chat(user, "<span class='warning'>Karta [card] nie ma przypisanego konta bankowego.</span>")
			return TRUE
		if(inserted_card)
			inserted_card.forceMove(drop_location())
			user.put_in_hands(inserted_card)
		if(!user.transferItemToLoc(card, src))
			return TRUE
		inserted_card = card
		to_chat(user, "<span class='notice'>Wsuwasz kartę [card] do terminala Cargoshop.</span>")
		ui_interact(user)
		return TRUE

	if(default_deconstruction_screwdriver(user, "computer_broken", "computer", W))
		return TRUE
	if(default_deconstruction_crowbar(W))
		return TRUE
	if(default_unfasten_wrench(user, W))
		return TRUE

	if(istype(W))
		if(HAS_TRAIT(W, TRAIT_NODROP) || (W.item_flags & (ABSTRACT | DROPDEL)))
			to_chat(user, "<span class='warning'>Tego przedmiotu nie można włożyć do terminala Cargoshop.</span>")
			return TRUE
		if(staged_item)
			to_chat(user, "<span class='warning'>Podajnik jest już zajęty przez: [staged_item.name]. Otwórz terminal, aby wystawić lub wyjąć przedmiot.</span>")
			return TRUE
		if(!user.transferItemToLoc(W, src))
			return TRUE
		staged_item = W
		to_chat(user, "<span class='notice'>Umieszczasz [W] w podajniku terminala Cargoshop. Ustal cenę w menu.</span>")
		ui_interact(user)
		return TRUE

	return ..()

/obj/machinery/cargoshop_terminal/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtosCargoshop", "Cargoshop InPost P2P")
		ui.open()

/obj/machinery/cargoshop_terminal/ui_data(mob/user)
	var/datum/bank_account/account = resolve_account(user)
	var/list/data = aquila_build_cargoshop_ui_data(account, TRUE, src)
	data["has_inserted_card"] = !isnull(inserted_card)
	return data

/obj/machinery/cargoshop_terminal/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(action == "eject_card" && inserted_card)
		inserted_card.forceMove(drop_location())
		user.put_in_hands(inserted_card)
		inserted_card = null
		return TRUE

	if(action == "eject_staged" && staged_item)
		staged_item.forceMove(drop_location())
		user.put_in_hands(staged_item)
		staged_item = null
		return TRUE

	var/datum/bank_account/account = resolve_account(user)
	if(!account)
		to_chat(user, "<span class='warning'>Włóż kartę ID lub podejdź z aktywnym portfelem Holopay.</span>")
		return TRUE

	switch(action)
		if("list_staged")
			if(!staged_item)
				to_chat(user, "<span class='warning'>Włóż najpierw przedmiot do terminala Cargoshop.</span>")
				return TRUE
			var/price = FLOOR(text2num(params["price"]) || 0, 1)
			var/list/res = aquila_cargoshop_create_listing(staged_item, price, account, user, src)
			if(res["ok"])
				staged_item = null
				to_chat(user, "<span class='notice'>[res["msg"]]</span>")
			else
				to_chat(user, "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("claim_pickup")
			var/key = "[account.account_id]"
			var/list/pending = GLOB.aquila_cargoshop_pending_pickups[key]
			var/obj/item/parcel = locate(params["ref"]) in pending
			if(!parcel)
				to_chat(user, "<span class='warning'>Ta paczka została już odebrana.</span>")
				return TRUE
			pending -= parcel
			if(!length(pending))
				GLOB.aquila_cargoshop_pending_pickups -= key
			parcel.forceMove(drop_location())
			user.put_in_hands(parcel)
			to_chat(user, "<span class='notice'>Odebrano przesyłkę: [parcel.name].</span>")
			return TRUE

		if("buy")
			var/listing_id = text2num(params["id"])
			var/dest_tag = text2num(params["dest_tag"]) || 0
			var/ref_code = params["referral"]
			var/list/res = aquila_cargoshop_buy_listing(listing_id, account, user.ckey, dest_tag, ref_code, user)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("cancel")
			var/listing_id = text2num(params["id"])
			var/list/res = aquila_cargoshop_cancel_listing(listing_id, account, user, src)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("advertise")
			var/listing_id = text2num(params["id"])
			var/list/res = aquila_cargoshop_send_ad(listing_id, account, user)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

	return FALSE

/obj/item/circuitboard/machine/cargoshop_terminal
	name = "terminal Cargoshop InPost (płytka maszyny)"
	icon_state = "generic"
	build_path = /obj/machinery/cargoshop_terminal
	req_components = list(/obj/item/stock_parts/micro_laser = 1)

/datum/design/board/cargoshop_terminal
	name = "Projekt maszyny (terminal Cargoshop InPost)"
	desc = "Płytka drukowana: terminal handlowy giełdy P2P Cargoshop InPost."
	id = "cargoshop_terminal"
	build_path = /obj/item/circuitboard/machine/cargoshop_terminal
	category = list("Misc. Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_CARGO | DEPARTMENTAL_FLAG_ALL
