// Black market (port of tgstation code/modules/cargo/markets/market_uplink.dm)

/obj/item/market_uplink
	name = "uplink rynkowy"
	desc = "Uplink rynkowy. Działa z rynkami. Raczej nie powinieneś go mieć!"
	icon = 'aquila/icons/obj/blackmarket.dmi'
	icon_state = "uplink"
	w_class = WEIGHT_CLASS_SMALL
	// UI variables.
	/// What category is the current uplink viewing?
	var/viewing_category
	/// What market is currently being bought from by the uplink?
	var/viewing_market
	/// the identifier of the item that the current uplink is attempting to buy
	var/selected_item
	/// Is the uplink in the process of buying the selected item?
	var/buying
	///Reference to the currently logged in user's bank account.
	var/datum/bank_account/current_user
	/// List of typepaths for "/datum/market"s that this uplink can access.
	var/list/accessible_markets = list(/datum/market/blackmarket)
	/// Żetony Syndykatu włożone do uplinku (płatność bez konta bankowego)
	var/syndicate_tokens = 0
	/// Czy zakupy mają iść najpierw z włożonych żetonów (wyłączone: płaci konto bankowe)
	var/pay_with_tokens = TRUE

/obj/item/market_uplink/Initialize(mapload)
	. = ..()
	// We don't want to go through this at mapload because the SSmarket isn't initialized yet.
	if(mapload)
		return

	update_viewing_category()

/// Simple internal proc for updating the viewing_category variable.
/obj/item/market_uplink/proc/update_viewing_category()
	if(accessible_markets.len)
		viewing_market = accessible_markets[1]
		var/list/categories = SSmarket.markets[viewing_market]?.categories
		if(categories?.len)
			viewing_category = categories[1]

/obj/item/market_uplink/Destroy()
	eject_tokens()
	return ..()

/obj/item/market_uplink/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Przyjmuje Żetony Syndykatu: kliknij nimi uplink. Włożone żetony: [syndicate_tokens].</span>"

/obj/item/market_uplink/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/stack/syndicate_tokens))
		var/obj/item/stack/syndicate_tokens/tokens = I
		syndicate_tokens += tokens.amount
		to_chat(user, "<span class='notice'>Wkładasz [tokens.amount] żet. Syndykatu do uplinku (razem: [syndicate_tokens] żet.).</span>")
		qdel(tokens)
		SStgui.update_uis(src)
		return TRUE
	return ..()

/// Wysuwa wszystkie włożone żetony jako stos
/obj/item/market_uplink/proc/eject_tokens(mob/user)
	if(syndicate_tokens <= 0)
		return
	var/atom/drop_loc = drop_location() || get_turf(src)
	if(!drop_loc)
		log_game("Uplink czarnego rynku [src] zniszczony poza mapą: przepadło [syndicate_tokens] żetonów Syndykatu.")
		syndicate_tokens = 0
		return
	var/obj/item/stack/syndicate_tokens/tokens = new(drop_loc, syndicate_tokens)
	syndicate_tokens = 0
	user?.put_in_hands(tokens)

/obj/item/market_uplink/attack_self(mob/user)
	. = ..()
	ui_interact(user)

/obj/item/market_uplink/ui_state(mob/user)
	return GLOB.inventory_state

/obj/item/market_uplink/ui_interact(mob/user, datum/tgui/ui)
	if(!viewing_category)
		update_viewing_category()

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "BlackMarketUplink", name)
		ui.open()
		ui.set_autoupdate(TRUE)

/obj/item/market_uplink/ui_data(mob/user)
	var/list/data = list()
	var/datum/market/market = viewing_market ? SSmarket.markets[viewing_market] : null
	var/obj/item/card/id/id_card
	if(isliving(user))
		var/mob/living/livin = user
		id_card = livin.get_idcard()
	if(id_card?.registered_account)
		current_user = id_card.registered_account
	else
		current_user = null
	data["categories"] = market ? market.categories : null
	data["delivery_methods"] = list()
	data["money"] = "brak"
	if(current_user)
		data["money"] = current_user.account_balance
	data["tokens"] = syndicate_tokens
	data["token_rate"] = aquila_get_currency_rate(CURRENCY_SYNDICATE)
	data["pay_with_tokens"] = pay_with_tokens
	data["buying"] = buying
	if(buying && market)
		var/datum/market_item/target_item = market.available_items[viewing_category]?[selected_item]
		var/list/shipping_list = market.shipping
		if(length(target_item?.shipping_override))
			shipping_list = target_item.shipping_override
		for(var/delivery in shipping_list)
			UNTYPED_LIST_ADD(data["delivery_methods"], list("name" = delivery, "price" = shipping_list[delivery]))
	data["items"] = list()
	data["viewing_category"] = (market && (viewing_category in market.categories)) ? viewing_category : null
	data["viewing_market"] = viewing_market
	if(viewing_category && market)
		if(market.available_items[viewing_category])
			var/list/market_category = market.available_items[viewing_category]
			for(var/id in market_category)
				var/datum/market_item/item = market_category[id]
				data["items"] += list(list(
					"id" = id,
					"name" = item.name,
					"cost" = item.price,
					"amount" = item.stock,
					"desc" = item.desc || item.name,
					"html_icon" = item.html_icon,
				))
	return data

/obj/item/market_uplink/ui_static_data(mob/user)
	var/list/data = list()
	data["delivery_method_description"] = SSmarket.shipping_method_descriptions
	data["ltsrbt_built"] = SSmarket.telepads.len
	data["markets"] = list()
	for(var/M in accessible_markets)
		var/datum/market/BM = SSmarket.markets[M]
		data["markets"] += list(list(
			"id" = M,
			"name" = BM.name
		))
	return data

/obj/item/market_uplink/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	switch(action)
		if("set_category")
			if(isnull(params["category"]))
				return
			if(isnull(viewing_market))
				return
			if(!(params["category"] in SSmarket.markets[viewing_market].categories))
				return
			viewing_category = params["category"]
			. = TRUE
		if("set_market")
			if(isnull(params["market"]))
				return
			var/market = text2path(params["market"])
			if(!(market in accessible_markets))
				return

			viewing_market = market

			var/list/categories = SSmarket.markets[viewing_market].categories
			if(categories?.len)
				viewing_category = categories[1]
			else
				viewing_category = null
			. = TRUE
		if("select")
			if(isnull(params["item"]))
				return
			selected_item = params["item"]
			buying = TRUE
			. = TRUE
		if("cancel")
			selected_item = null
			buying = FALSE
			. = TRUE
		if("eject_tokens")
			eject_tokens(usr)
			. = TRUE
		if("toggle_token_payment")
			pay_with_tokens = !pay_with_tokens
			. = TRUE
		if("buy")
			if(isnull(params["method"]))
				return
			if(isnull(selected_item))
				buying = FALSE
				return
			var/datum/market/market = SSmarket.markets[viewing_market]
			market.purchase(selected_item, viewing_category, params["method"], src, usr)

			buying = FALSE
			selected_item = null
			. = TRUE

/obj/item/market_uplink/blackmarket
	name = "uplink czarnego rynku"
	desc = "Nielegalny uplink czarnego rynku. Gdyby dowództwo chciało, żebyś go miał, nie robiłoby tylu problemów z jego zdobyciem."
	accessible_markets = list(/datum/market/blackmarket)

/datum/crafting_recipe/blackmarket_uplink
	name = "Uplink czarnego rynku"
	result = /obj/item/market_uplink/blackmarket
	time = 30
	tools = list(TOOL_SCREWDRIVER, TOOL_WIRECUTTER, TOOL_MULTITOOL)
	reqs = list(
		/obj/item/stock_parts/micro_laser = 1,
		/obj/item/assembly/signaler = 1,
		/obj/item/stack/cable_coil = 15,
		/obj/item/radio = 1,
		/obj/item/analyzer = 1
	)
	category = CAT_MISC
