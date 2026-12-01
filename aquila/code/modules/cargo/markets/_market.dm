// Black market (port of tgstation code/modules/cargo/markets/_market.dm)

/datum/market
	/// Name for the market.
	var/name = "hę?"

	/// Available shipping methods and prices, just leave the shipping method out that you don't want to have.
	var/list/shipping

	// Automatic vars, do not touch these.
	/// Items available from this market, populated by SSmarket on initialization. Automatically assigned, so don't manually adjust.
	var/list/available_items = list()
	/// Item categories available from this market, only items which are in these categories can be gotten from this market. Automatically assigned, so don't manually adjust.
	var/list/categories = list()

/// Adds item to the available items and add its category if it is not in categories yet.
/datum/market/proc/add_item(datum/market_item/item)
	if(ispath(item, /datum/market_item))
		item = new item()

	if(!(item.category in categories))
		categories += item.category
		available_items[item.category] = list()

	available_items[item.category][item.identifier] = item
	RegisterSignal(item, COMSIG_PARENT_QDELETING, PROC_REF(on_item_del))
	return TRUE

/datum/market/proc/on_item_del(datum/market_item/item)
	SIGNAL_HANDLER
	available_items[item.category] -= item.identifier
	if(!length(available_items[item.category]))
		available_items -= item.category
		categories -= item.category

/**
 * Handles buying the item for a market.
 *
 * @param identifier The identifier of the item to buy.
 * @param category The category of the item to buy.
 * @param method The shipping method to use to get the item on the station.
 * @param uplink The uplink object that is buying the item.
 * @param user The mob that is buying the item.
 */
/datum/market/proc/purchase(identifier, category, method, obj/item/market_uplink/uplink, user)
	var/datum/market_item/item = available_items[category]?[identifier]
	if(isnull(item))
		return FALSE

	if(!istype(uplink) || !((method in shipping) || (method in item.shipping_override)))
		return FALSE

	var/shipment_fee = item.shipping_override?[method]
	if(isnull(shipment_fee))
		shipment_fee = shipping[method]
	var/price = item.price + shipment_fee

	// Żetony Syndykatu włożone do uplinku mają pierwszeństwo przed kontem bankowym, chyba że gracz to wyłączy
	var/token_cost = CEILING(price / aquila_get_currency_rate(CURRENCY_SYNDICATE), 1)
	if(uplink.pay_with_tokens && uplink.syndicate_tokens >= token_cost)
		uplink.syndicate_tokens -= token_cost
		if(item.buy(uplink, user, method))
			if(ismob(user))
				var/mob/tokens_user = user
				tokens_user.playsound_local(get_turf(tokens_user), 'sound/machines/twobeep_high.ogg', 50, TRUE)
			return TRUE
		uplink.syndicate_tokens += token_cost
		return FALSE

	if(!uplink.current_user)///There is no ID card on the user, or the ID card has no account
		to_chat(user, "<span class='warning'>Uplink iskrzy: nie widzi przy tobie karty ID z kontem bankowym ani dość Żetonów Syndykatu ([token_cost] żet.).</span>")
		return FALSE
	var/balance = uplink?.current_user.account_balance

	// I can't get the price of the item and shipping in a clean way to the UI, so I have to do this.
	if(balance < price)
		to_chat(user, "<span class='warning'>Masz za mało kredytów na [item] z dostawą [method].</span>")
		return FALSE

	if(!uplink.current_user.adjust_money(-price))
		to_chat(user, "<span class='warning'>Masz za mało kredytów na [item] z dostawą [method].</span>")
		return FALSE
	if(item.buy(uplink, user, method))
		if(ismob(user))
			var/mob/m_user = user
			m_user.playsound_local(get_turf(m_user), 'sound/machines/twobeep_high.ogg', 50, TRUE)
		return TRUE

	uplink.current_user.adjust_money(price)
	return FALSE

/**
 * A proc that restocks only the EXISTING items of this market.
 * If you want to selectively restock markets, call SSmarket.restock(market_or_list_of_markets) instead.
 */
/datum/market/proc/restock(list/existing_items)
	for(var/category in available_items)
		var/category_list = available_items[category]
		for(var/identifier in category_list)
			var/datum/market_item/item = category_list[identifier]
			existing_items |= item.type
			if(!item.restockable || item.stock >= item.stock_max || !prob(item.availability_prob))
				continue
			item.stock += rand(1, item.stock_max - item.stock)

/datum/market/blackmarket
	name = "Czarny rynek"
	shipping = list(
		SHIPPING_METHOD_LTSRBT = 40,
		SHIPPING_METHOD_LAUNCH = 0,
		SHIPPING_METHOD_TELEPORT = 75,
	)
