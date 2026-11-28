// AQUILA - podsystem Cargoshop P2P (ogłoszenia graczy, prowizja 15% InPost / 10%+5% polecenia, reklamy i dostawa paczkomatowa)

#define AQUILA_CARGOSHOP_AD_COST 50
#define AQUILA_CARGOSHOP_AD_COOLDOWN (90 SECONDS)

/// Pojedyncze ogłoszenie sprzedaży w Cargoshopie
/datum/cargoshop_listing
	var/id
	var/obj/item/stored_item
	var/item_name
	var/item_desc
	var/price = 0
	var/seller_name
	var/seller_account_id
	var/seller_ckey
	var/obj/machinery/cargoshop_terminal/origin_terminal
	var/listed_at

/datum/cargoshop_listing/New(obj/item/item, new_price, datum/bank_account/seller, obj/machinery/cargoshop_terminal/terminal)
	id = GLOB.aquila_cargoshop_next_id++
	stored_item = item
	item_name = item.name
	item_desc = item.desc
	price = FLOOR(new_price, 1)
	seller_name = seller.account_holder
	seller_account_id = seller.account_id
	seller_ckey = seller.owner_ckey
	origin_terminal = terminal
	listed_at = station_time_timestamp("hh:mm")

GLOBAL_VAR_INIT(aquila_cargoshop_next_id, 1)
GLOBAL_LIST_EMPTY(aquila_cargoshop_listings)
GLOBAL_LIST_EMPTY(aquila_cargoshop_ad_cooldowns)
GLOBAL_LIST_EMPTY(aquila_cargoshop_pending_pickups)
GLOBAL_LIST_EMPTY(aquila_mail_sorters)

/obj/structure/disposalpipe/sorting/mail/Initialize(mapload)
	. = ..()
	GLOB.aquila_mail_sorters |= src

/obj/structure/disposalpipe/sorting/mail/Destroy()
	GLOB.aquila_mail_sorters -= src
	return ..()

/// Zwraca listę aktywnych ofert P2P gotową do TGUI
/proc/aquila_cargoshop_ui_listings()
	var/list/out = list()
	for(var/datum/cargoshop_listing/L as anything in GLOB.aquila_cargoshop_listings.Copy())
		if(QDELETED(L) || QDELETED(L.stored_item))
			GLOB.aquila_cargoshop_listings -= L
			continue
		out += list(list(
			"id" = L.id,
			"name" = L.item_name,
			"desc" = L.item_desc,
			"price" = L.price,
			"seller_name" = L.seller_name,
			"seller_account_id" = L.seller_account_id,
			"listed_at" = L.listed_at,
		))
	return out

/// Wystawia przedmiot ze wskazanego konta i przenosi go w bezpieczny magazyn terminala
/proc/aquila_cargoshop_create_listing(obj/item/item, price, datum/bank_account/seller, mob/user = null, obj/machinery/cargoshop_terminal/terminal = null)
	if(!istype(item) || !istype(seller) || !isnum(price) || price != price)
		return list("ok" = FALSE, "error" = "Nieprawidłowe dane oferty.")
	price = FLOOR(price, 1)
	if(price < 1 || price > 100000)
		return list("ok" = FALSE, "error" = "Cena musi wynosić od 1 do 100 000 kr.")
	if(HAS_TRAIT(item, TRAIT_NODROP) || (item.item_flags & (ABSTRACT | DROPDEL)))
		return list("ok" = FALSE, "error" = "Tego przedmiotu nie można wystawić na sprzedaż.")

	for(var/datum/cargoshop_listing/existing as anything in GLOB.aquila_cargoshop_listings)
		if(existing.stored_item == item)
			return list("ok" = FALSE, "error" = "Ten przedmiot jest już wystawiony.")

	if(user && item.loc == user)
		if(!user.transferItemToLoc(item, terminal || get_turf(user)))
			return list("ok" = FALSE, "error" = "Nie można przenieść przedmiotu do depozytu Cargoshopu.")
	else if(terminal && item.loc != terminal)
		item.forceMove(terminal)

	var/datum/cargoshop_listing/listing = new(item, price, seller, terminal)
	GLOB.aquila_cargoshop_listings += listing
	return list("ok" = TRUE, "listing" = listing, "msg" = "Wystawiono „[listing.item_name]” za [listing.price] kr.")

/// Wycofuje własną ofertę ze sklepu i zwraca przedmiot
/proc/aquila_cargoshop_cancel_listing(listing_id, datum/bank_account/requester, mob/user = null, atom/fallback_loc = null)
	var/datum/cargoshop_listing/target
	for(var/datum/cargoshop_listing/L as anything in GLOB.aquila_cargoshop_listings)
		if(L.id == listing_id)
			target = L
			break
	if(!target)
		return list("ok" = FALSE, "error" = "Oferta nie istnieje lub została już sprzedana.")
	if(!istype(requester) || (target.seller_account_id != requester.account_id && (!requester.owner_ckey || requester.owner_ckey != target.seller_ckey)))
		return list("ok" = FALSE, "error" = "Możesz anulować wyłącznie własne ogłoszenia.")

	GLOB.aquila_cargoshop_listings -= target
	var/obj/item/item = target.stored_item
	target.stored_item = null
	if(item && !QDELETED(item))
		var/turf/drop_to = fallback_loc ? get_turf(fallback_loc) : (target.origin_terminal ? target.origin_terminal.drop_location() : get_turf(user))
		if(user && drop_to && get_dist(user, drop_to) <= 2)
			item.forceMove(drop_to)
			user.put_in_hands(item)
		else if(drop_to)
			item.forceMove(drop_to)
	qdel(target)
	return list("ok" = TRUE, "msg" = "Wycofano ofertę ze sklepu Cargoshop.")

/// Kupuje ofertę P2P z podziałem prowizji (85% sprzedawca, 15% InPost lub 10% InPost + 5% polecający) oraz wysyłką paczkomatową
/proc/aquila_cargoshop_buy_listing(listing_id, datum/bank_account/buyer, buyer_ckey = null, dest_tag = 0, referral_code = null, mob/user = null)
	if(!istype(buyer))
		return list("ok" = FALSE, "error" = "Nie wykryto konta kupującego.")
	var/datum/cargoshop_listing/target
	for(var/datum/cargoshop_listing/L as anything in GLOB.aquila_cargoshop_listings)
		if(L.id == listing_id)
			target = L
			break
	if(!target || QDELETED(target.stored_item))
		GLOB.aquila_cargoshop_listings -= target
		return list("ok" = FALSE, "error" = "Oferta wygasła lub została już wykupiona.")
	if(target.seller_account_id == buyer.account_id)
		return list("ok" = FALSE, "error" = "Nie możesz kupić własnego ogłoszenia.")

	var/datum/bank_account/seller = find_bank_account_by_id(target.seller_account_id) || SSeconomy?.get_dep_account(ACCOUNT_CENTCOM)
	var/datum/bank_account/cargo = SSeconomy?.get_dep_account(ACCOUNT_CAR) || SSeconomy?.get_dep_account(ACCOUNT_CENTCOM)
	var/price = target.price
	if(!buyer.has_total_money(price))
		return list("ok" = FALSE, "error" = "Brak środków na koncie i w portfelu NtOS ([price] kr.).")

	// Walidacja kodu polecającego (zakaz samopolecenia konta ani tego samego ckey)
	var/datum/bank_account/referrer = null
	var/ref_num = isnum(referral_code) ? referral_code : text2num("[referral_code]")
	if(ref_num && ref_num > 0)
		var/datum/bank_account/candidate = find_bank_account_by_id(ref_num)
		if(candidate && candidate.account_id != buyer.account_id && candidate.account_id != target.seller_account_id)
			var/b_ckey = buyer_ckey || buyer.owner_ckey
			var/c_ckey = candidate.owner_ckey
			var/same_buyer = b_ckey && c_ckey && b_ckey == c_ckey
			var/same_seller = target.seller_ckey && c_ckey && target.seller_ckey == c_ckey
			if(!same_buyer && !same_seller)
				referrer = candidate

	var/seller_cut = FLOOR(price * 0.85, 1)
	var/total_fee = price - seller_cut
	var/referrer_cut = referrer ? FLOOR(price * 0.05, 1) : 0
	var/cargo_cut = total_fee - referrer_cut

	// Atomowe księgowanie po wszystkich walidacjach
	if(seller_cut > 0 && !buyer.aquila_pay_to(seller, seller_cut, "Cargoshop: sprzedaż „[target.item_name]”"))
		return list("ok" = FALSE, "error" = "Płatność nie powiodła się.")
	if(cargo_cut > 0)
		buyer.aquila_pay_to(cargo, cargo_cut, "Cargoshop: prowizja logistyczna InPost ([target.item_name])")
	if(referrer_cut > 0 && referrer)
		buyer.aquila_pay_to(referrer, referrer_cut, "Cargoshop: prowizja polecająca 5% ([target.item_name])")
		referrer.bank_card_talk("Otrzymano prowizję polecającą +[referrer_cut] kr. z zakupu w Cargoshopie!")

	seller.bank_card_talk("Sprzedano „[target.item_name]” w Cargoshopie! Wypłata (85%): +[seller_cut] kr.")

	GLOB.aquila_cargoshop_listings -= target
	var/obj/item/sold_item = target.stored_item
	var/obj/machinery/cargoshop_terminal/term = target.origin_terminal
	target.stored_item = null
	var/delivery_note = aquila_cargoshop_dispatch_parcel(sold_item, target.item_name, buyer, dest_tag, term)
	qdel(target)

	return list("ok" = TRUE, "msg" = "Kupiono „[sold_item ? sold_item.name : "przedmiot"]” za [price] kr. [delivery_note]")

/// Pakuje przedmiot w paczkę InPostu i wysyła rurociągiem do wybranego paczkomatu (lub bezpiecznego odbioru przy braku rury)
/proc/aquila_cargoshop_dispatch_parcel(obj/item/item, item_label, datum/bank_account/buyer, dest_tag = 0, obj/machinery/cargoshop_terminal/origin_terminal = null)
	if(!istype(item) || QDELETED(item))
		return "Przesyłka niedostępna."
	var/tag_index = clamp(FLOOR(dest_tag || 0, 1), 0, length(GLOB.TAGGERLOCATIONS))
	var/dest_label = tag_index > 0 ? GLOB.TAGGERLOCATIONS[tag_index] : "Magazyn Cargoshop InPost"

	var/obj/item/small_delivery/parcel = new(get_turf(origin_terminal) || get_turf(item))
	parcel.name = "paczka Cargoshop ([item_label])"
	parcel.desc = "Przesyłka P2P InPost dla: [buyer.account_holder]. Cel: [dest_label]."
	parcel.sortTag = tag_index
	item.forceMove(parcel)

	if(tag_index > 0)
		var/has_sorter = FALSE
		for(var/obj/structure/disposalpipe/sorting/mail/sorter as anything in GLOB.aquila_mail_sorters)
			if(!QDELETED(sorter) && (tag_index in sorter.sortTypes))
				has_sorter = TRUE
				break
		var/obj/machinery/disposal/deliveryChute/chute = null
		var/origin_z = origin_terminal ? origin_terminal.z : parcel.z
		for(var/obj/machinery/disposal/deliveryChute/DC in GLOB.machines)
			if(DC.z == origin_z && !(DC.machine_stat & BROKEN) && DC.trunk)
				chute = DC
				break
		if(has_sorter && chute)
			parcel.forceMove(chute)
			chute.flush()
			return "Wysłano pocztą rurową do paczkomatu: [dest_label]."

	// Bezpieczny odbiór w terminalu Cargoshop, jeśli mapa nie ma sortownika dla danego działu
	if(origin_terminal && !QDELETED(origin_terminal))
		parcel.forceMove(origin_terminal)
	LAZYADD(GLOB.aquila_cargoshop_pending_pickups["[buyer.account_id]"], parcel)
	return "Brak trasy paczkomatu dla „[dest_label]” — paczka czeka bezpiecznie na odbiór w terminalu Cargoshop InPost."

/// Płatne ogłoszenie w Cargoshopie (50 kr. dla InPostu -> wiadomość NtOS Messenger + artykuł Newscaster)
/proc/aquila_cargoshop_send_ad(listing_id, datum/bank_account/advertiser, mob/user = null)
	if(!istype(advertiser))
		return list("ok" = FALSE, "error" = "Nie wykryto konta reklamodawcy.")
	var/datum/cargoshop_listing/target
	for(var/datum/cargoshop_listing/L as anything in GLOB.aquila_cargoshop_listings)
		if(L.id == listing_id)
			target = L
			break
	if(!target || target.seller_account_id != advertiser.account_id)
		return list("ok" = FALSE, "error" = "Możesz promować tylko własną aktywną ofertę.")

	var/next_ad = GLOB.aquila_cargoshop_ad_cooldowns["[advertiser.account_id]"] || 0
	if(world.time < next_ad)
		return list("ok" = FALSE, "error" = "Odczekaj chwilę przed wysłaniem kolejnej reklamy.")

	var/datum/bank_account/cargo = SSeconomy?.get_dep_account(ACCOUNT_CAR) || SSeconomy?.get_dep_account(ACCOUNT_CENTCOM)
	if(!advertiser.aquila_pay_to(cargo, AQUILA_CARGOSHOP_AD_COST, "Reklama Cargoshop: [target.item_name]"))
		return list("ok" = FALSE, "error" = "Brak środków na wykupienie reklamy ([AQUILA_CARGOSHOP_AD_COST] kr.).")

	GLOB.aquila_cargoshop_ad_cooldowns["[advertiser.account_id]"] = world.time + AQUILA_CARGOSHOP_AD_COOLDOWN
	var/ad_text = "REKLAMA CARGOSHOP (#[target.id]): „[target.item_name]” za [target.price] kr. od [target.seller_name]! Zamów z dostawą InPost w aplikacji Cargoshop."

	// Publikacja w Newscasterze
	if(GLOB.news_network)
		GLOB.news_network.submit_article(
			"<b>Ogłoszenie handlowe Cargoshop P2P</b><br><br>[ad_text]",
			"Cargoshop InPost",
			"Ogłoszenia stacji",
			null,
			allow_comments = FALSE,
			update_alert = FALSE,
		)

	// Rozesłanie powiadomienia do aktywnych komunikatorów NtOS Messenger
	var/list/targets = list()
	for(var/datum/computer_file/program/messenger/app as anything in GLOB.TabletMessengers)
		if(!app.sending_and_receiving || !app.computer)
			continue
		targets |= app.computer
	if(length(targets))
		var/atom/source_anchor = target.origin_terminal || user || targets[1]
		var/datum/signal/subspace/messaging/tablet_msg/signal = new(source_anchor, list(
			"name" = "Cargoshop InPost",
			"job" = "Ogłoszenie P2P",
			"message" = ad_text,
			"ref" = "cargoshop",
			"targets" = targets,
			"emojis" = FALSE,
			"automated" = TRUE,
		))
		signal.send_to_receivers()

	return list("ok" = TRUE, "msg" = "Wysłano reklamę ogłoszenia do Newscastera i komunikatorów NtOS ([AQUILA_CARGOSHOP_AD_COST] kr.).")

/// Wspólny budowniczy danych i handler akcji TGUI dla NtosCargoshop oraz CargoshopTerminal
/proc/aquila_build_cargoshop_ui_data(datum/bank_account/account, is_terminal = FALSE, obj/machinery/cargoshop_terminal/term = null)
	var/list/pickups_ui = list()
	var/list/dest_tags = list()
	for(var/i in 1 to length(GLOB.TAGGERLOCATIONS))
		dest_tags += list(list("tag" = i, "name" = GLOB.TAGGERLOCATIONS[i]))
	if(account)
		var/list/pending = GLOB.aquila_cargoshop_pending_pickups["[account.account_id]"]
		for(var/obj/item/P as anything in pending)
			if(QDELETED(P))
				continue
			pickups_ui += list(list("ref" = REF(P), "name" = P.name))
	return list(
		"is_terminal" = is_terminal,
		"has_account" = istype(account),
		"account_id" = account ? account.account_id : null,
		"account_holder" = account ? account.account_holder : null,
		"balance" = account ? round(account.total_credits()) : 0,
		"ad_cost" = AQUILA_CARGOSHOP_AD_COST,
		"listings" = aquila_cargoshop_ui_listings(),
		"destinations" = dest_tags,
		"pending_pickups" = pickups_ui,
		"has_staged_item" = term && !QDELETED(term.staged_item),
		"staged_item_name" = term?.staged_item ? term.staged_item.name : null,
	)
