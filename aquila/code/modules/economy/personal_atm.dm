// AQUILA - Bankomat osobisty (Personal ATM) oraz współdzielona logika interfejsu bankowego (ATM + NtOS Bank)

/// Zwraca zbiorczy stan konta i rynków do TGUI (używane przez PersonalAtm i NtosBank)
/proc/aquila_build_bank_ui_data(datum/bank_account/account, is_atm = FALSE, mob/user = null)
	aquila_ensure_currencies()
	var/datum/bank_account/lottery_acc = SSeconomy?.get_dep_account(ACCOUNT_LOTTERY)
	var/list/data = list(
		"is_atm" = is_atm,
		"has_account" = istype(account),
		"ntnet_online" = TRUE,
		"exchange_rate" = aquila_get_currency_rate(CURRENCY_SYNDICATE),
		"exchange_fee_pct" = round(CURRENCY_EXCHANGE_FEE * 100),
		"lottery_pool" = lottery_acc ? round(lottery_acc.account_balance) : 0,
		"lottery_ticket_cost" = AQUILA_LOTTERY_TICKET_COST,
		"lottery_tickets_total" = aquila_lottery_total_tickets(),
		"lottery_my_tickets" = account ? aquila_lottery_count_for(account) : 0,
		"lottery_next_draw_min" = aquila_lottery_minutes_remaining(),
		"scratchcard_cost" = AQUILA_SCRATCHCARD_PRICE,
		"stocks" = aquila_stocks_ui_list(account),
		"stocks_next_dividend_min" = aquila_stocks_minutes_remaining(),
		"bitrunning_rate" = AQUILA_BITRUNNING_POINT_VALUE,
		"union_join_cost" = AQUILA_UNION_JOIN_COST,
	)
	if(!istype(account))
		return data

	data["account_id"] = account.account_id
	data["account_holder"] = account.account_holder
	data["account_department"] = account.account_department
	data["balance"] = round(account.account_balance)
	data["wallet_balance"] = round(account.wallet_balance)
	data["total_credits"] = round(account.total_credits())
	data["wallet_split_pct"] = account.wallet_split_pct
	data["syndicate_tokens"] = account.get_foreign_balance(CURRENCY_SYNDICATE)
	data["bitrunning_points"] = account.bitrunning_points
	data["insurance_tier"] = account.insurance_tier
	data["insurance_cost"] = aquila_get_insurance_cost(account.insurance_tier)
	data["union_member"] = account.union_member
	data["union_bonus_pct"] = round(UNION_PAYDAY_BONUS_RATE * 100)
	data["job_task_bonus"] = account.job_task_bonus_earned
	data["job_task_cap"] = MAX_JOB_TASK_BONUS
	data["transactions"] = account.aquila_ui_transactions(25)
	return data

/// Obsługuje wspólne akcje bankowe dla PersonalAtm i NtosBank
/proc/aquila_handle_bank_ui_act(datum/bank_account/account, action, list/params, mob/user, obj/atm_machine = null)
	if(!istype(account) || !user)
		return FALSE
	switch(action)
		if("transfer")
			var/target_id = text2num(params["target_id"])
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			var/note = trim("[params["note"] || "Przelew"]")
			if(!target_id || amount <= 0)
				to_chat(user, "<span class='warning'>Podaj poprawny numer konta i dodatnią kwotę.</span>")
				return TRUE
			if(target_id == account.account_id)
				to_chat(user, "<span class='warning'>Nie możesz wykonać przelewu na to samo konto.</span>")
				return TRUE
			var/datum/bank_account/recipient = find_bank_account_by_id(target_id)
			if(!recipient)
				to_chat(user, "<span class='warning'>Nie znaleziono konta o numerze [target_id].</span>")
				return TRUE
			if(!account.aquila_pay_to(recipient, amount, "Przelew P2P: [note]", prefer_wallet = FALSE))
				to_chat(user, "<span class='warning'>Brak wystarczających środków ([amount] kr.).</span>")
				return TRUE
			recipient.bank_card_talk("Otrzymano przelew [amount] kr. od [account.account_holder] ([note]).")
			to_chat(user, "<span class='notice'>Przelano [amount] kr. na konto [recipient.account_holder].</span>")
			return TRUE

		if("wallet_deposit")
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			if(account.transfer_to_wallet(amount))
				to_chat(user, "<span class='notice'>Przeniesiono [amount] kr. do portfela NtOS.</span>")
			else
				to_chat(user, "<span class='warning'>Nie udało się zasilić portfela NtOS.</span>")
			return TRUE

		if("wallet_withdraw")
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			if(account.transfer_from_wallet(amount))
				to_chat(user, "<span class='notice'>Zwrócono [amount] kr. z portfela NtOS na konto główne.</span>")
			else
				to_chat(user, "<span class='warning'>Brak tylu środków w portfelu NtOS.</span>")
			return TRUE

		if("set_wallet_split")
			var/pct = text2num(params["pct"])
			if(account.aquila_set_wallet_split(pct))
				to_chat(user, "<span class='notice'>Podział wypłaty na portfel NtOS ustawiony na [account.wallet_split_pct]%.</span>")
			return TRUE

		if("exchange_nt_to_syn")
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			var/list/res = aquila_exchange_currency(account, CURRENCY_NT, CURRENCY_SYNDICATE, amount)
			if(res["ok"])
				to_chat(user, "<span class='notice'>Wymieniono [res["spent"]] kr. na [res["received"]] żet. Syndykatu (prowizja [res["fee"]] kr.).</span>")
			else
				to_chat(user, "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("exchange_syn_to_nt")
			var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
			var/list/res = aquila_exchange_currency(account, CURRENCY_SYNDICATE, CURRENCY_NT, amount)
			if(res["ok"])
				to_chat(user, "<span class='notice'>Wymieniono [res["spent"]] żet. Syndykatu na [res["received"]] kr. (prowizja [res["fee"]] kr.).</span>")
			else
				to_chat(user, "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("exchange_bitrunning")
			var/pts = FLOOR(text2num(params["points"]) || 0, 1)
			var/gained = aquila_exchange_bitrunning_points(account, pts)
			if(gained > 0)
				to_chat(user, "<span class='notice'>Wypłacono [gained] kr. za [pts] pkt bitrunningu.</span>")
			else
				to_chat(user, "<span class='warning'>Brak wystarczającej liczby punktów bitrunningu.</span>")
			return TRUE

		if("buy_lottery")
			var/count = clamp(FLOOR(text2num(params["count"]) || 1, 1), 1, 10)
			var/bought = aquila_buy_lottery_tickets(account, count)
			if(bought > 0)
				to_chat(user, "<span class='notice'>Kupiono [bought] los(y/ów) na loterię stacyjną!</span>")
			else
				to_chat(user, "<span class='warning'>Brak środków na zakup losu loterii ([AQUILA_LOTTERY_TICKET_COST] kr.).</span>")
			return TRUE

		if("buy_stock")
			var/dep_id = params["dep_id"]
			var/shares = clamp(FLOOR(text2num(params["shares"]) || 1, 1), 1, 25)
			var/list/res = aquila_buy_department_stock(account, dep_id, shares)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("sell_stock")
			var/dep_id = params["dep_id"]
			var/shares = clamp(FLOOR(text2num(params["shares"]) || 1, 1), 1, 25)
			var/list/res = aquila_sell_department_stock(account, dep_id, shares)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("set_insurance")
			var/tier = params["tier"]
			var/list/res = aquila_set_nfz_insurance(account, tier)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("join_union")
			var/list/res = aquila_join_union(account)
			to_chat(user, res["ok"] ? "<span class='notice'>[res["msg"]]</span>" : "<span class='warning'>[res["error"]]</span>")
			return TRUE

		if("leave_union")
			if(account.union_member)
				account.union_member = FALSE
				to_chat(user, "<span class='notice'>Wystąpiono ze Związku Zawodowego NT.</span>")
			return TRUE

		if("buy_scratchcard")
			if(!atm_machine)
				to_chat(user, "<span class='warning'>Zdrapki można odebrać wyłącznie fizycznie w bankomacie lub automacie.</span>")
				return TRUE
			if(!aquila_centcom_collect(account, AQUILA_SCRATCHCARD_PRICE, "Zakup zdrapki w bankomacie"))
				to_chat(user, "<span class='warning'>Brak środków na zdrapkę ([AQUILA_SCRATCHCARD_PRICE] kr.).</span>")
				return TRUE
			var/obj/item/scratchcard/card = new(atm_machine.drop_location())
			user.put_in_hands(card)
			to_chat(user, "<span class='notice'>Kupiono zdrapkę za [AQUILA_SCRATCHCARD_PRICE] kr.!</span>")
			return TRUE

	return FALSE

/obj/machinery/personal_atm
	name = "bankomat osobisty NT"
	desc = "Wielowalutowy terminal bankowy obsługujący konta osobiste, portfel NtOS, giełdę działów, loterię, ubezpieczenie NFZ oraz Żetony Syndykatu."
	icon = 'goon/icons/obj/goon_terminals.dmi'
	icon_state = "computer"
	density = TRUE
	anchored = TRUE
	circuit = /obj/item/circuitboard/machine/personal_atm
	/// Karta ID aktualnie włożona do czytnika bankomatu
	var/obj/item/card/id/inserted_card

/obj/machinery/personal_atm/Initialize(mapload)
	. = ..()
	update_icon_state()

/obj/machinery/personal_atm/Destroy()
	if(inserted_card)
		inserted_card.forceMove(drop_location())
		inserted_card = null
	return ..()

/obj/machinery/personal_atm/update_icon_state()
	. = ..()
	if(machine_stat & (BROKEN | NOPOWER))
		icon_state = "computer_broken"
	else
		icon_state = "computer"

/obj/machinery/personal_atm/proc/resolve_account(mob/user)
	if(inserted_card?.registered_account)
		return inserted_card.registered_account
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		return H.aquila_get_holopay_account()
	return null

/obj/machinery/personal_atm/proc/eject_card(mob/user)
	if(!inserted_card)
		return
	inserted_card.forceMove(drop_location())
	if(user)
		user.put_in_hands(inserted_card)
		to_chat(user, "<span class='notice'>Wyjmujesz kartę [inserted_card] z bankomatu.</span>")
	inserted_card = null

/obj/machinery/personal_atm/attackby(obj/item/W, mob/user, params)
	if(machine_stat & (BROKEN | NOPOWER))
		return ..()

	if(istype(W, /obj/item/card/id))
		var/obj/item/card/id/card = W
		if(!card.registered_account)
			to_chat(user, "<span class='warning'>Karta [card] nie ma połączonego konta bankowego.</span>")
			return TRUE
		if(inserted_card)
			eject_card(user)
		if(!user.transferItemToLoc(card, src))
			return TRUE
		inserted_card = card
		to_chat(user, "<span class='notice'>Wsuwasz kartę [card] do bankomatu.</span>")
		ui_interact(user)
		return TRUE

	if(istype(W, /obj/item/stack/syndicate_tokens))
		var/datum/bank_account/account = resolve_account(user)
		if(!account)
			to_chat(user, "<span class='warning'>Wsuń kartę ID lub podejdź z aktywnym portfelem Holopay.</span>")
			return TRUE
		var/obj/item/stack/syndicate_tokens/tokens = W
		tokens.deposit_to_account(account, user)
		SStgui.update_uis(src)
		return TRUE

	if(istype(W, /obj/item/holochip) || istype(W, /obj/item/stack/spacecash) || istype(W, /obj/item/coin))
		var/datum/bank_account/account = resolve_account(user)
		if(!account)
			to_chat(user, "<span class='warning'>Wsuń kartę ID lub podejdź z aktywnym portfelem Holopay.</span>")
			return TRUE
		var/val = W.get_item_credit_value()
		if(!val || val <= 0)
			to_chat(user, "<span class='warning'>[W] nie ma żadnej wartości.</span>")
			return TRUE
		aquila_centcom_payout(account, val, "Wpłata gotówkowa w bankomacie ([W])")
		to_chat(user, "<span class='notice'>Wpłacono [val] kr. na konto [account.account_holder].</span>")
		qdel(W)
		SStgui.update_uis(src)
		return TRUE

	if(default_deconstruction_screwdriver(user, "computer_broken", "computer", W))
		return TRUE
	if(default_deconstruction_crowbar(W))
		return TRUE
	if(default_unfasten_wrench(user, W))
		return TRUE

	return ..()

/obj/machinery/personal_atm/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "PersonalAtm", "Bankomat osobisty NT")
		ui.open()

/obj/machinery/personal_atm/ui_data(mob/user)
	var/datum/bank_account/account = resolve_account(user)
	var/list/data = aquila_build_bank_ui_data(account, TRUE, user)
	data["has_inserted_card"] = !isnull(inserted_card)
	data["inserted_card_name"] = inserted_card ? inserted_card.name : null
	return data

/obj/machinery/personal_atm/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(action == "eject_card")
		eject_card(user)
		return TRUE
	var/datum/bank_account/account = resolve_account(user)
	if(!account)
		to_chat(user, "<span class='warning'>Brak wykrytego konta (włóż kartę ID lub użyj Holopay).</span>")
		return TRUE

	if(action == "withdraw_holochip" || action == "withdraw_cash")
		var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
		if(amount <= 0 || amount > 50000)
			to_chat(user, "<span class='warning'>Dozwolona kwota wypłaty gotówki to 1–50 000 kr.</span>")
			return TRUE
		if(!aquila_centcom_collect(account, amount, "Wypłata gotówki z bankomatu"))
			to_chat(user, "<span class='warning'>Niewystarczające środki na koncie głównym.</span>")
			return TRUE
		if(action == "withdraw_cash")
			aquila_dispense_spacecash(amount, drop_location(), user)
			to_chat(user, "<span class='notice'>Wypłacono gotówkę o wartości [amount] kr.</span>")
		else
			var/obj/item/holochip/chip = new(drop_location(), amount)
			user.put_in_hands(chip)
			to_chat(user, "<span class='notice'>Wypłacono holożeton o wartości [amount] kr.</span>")
		return TRUE

	if(action == "withdraw_syndicate")
		var/amount = FLOOR(text2num(params["amount"]) || 0, 1)
		var/obj/item/stack/syndicate_tokens/stack = aquila_withdraw_syndicate_tokens(account, amount, drop_location())
		if(!stack)
			to_chat(user, "<span class='warning'>Brak tylu Żetonów Syndykatu na koncie.</span>")
			return TRUE
		user.put_in_hands(stack)
		to_chat(user, "<span class='notice'>Wypłacono [amount] żet. Syndykatu.</span>")
		return TRUE

	return aquila_handle_bank_ui_act(account, action, params, user, src)

/// Wydaje gotówkę w banknotach NT dla podanej kwoty
/proc/aquila_dispense_spacecash(amount, turf/drop_loc, mob/user = null)
	if(!drop_loc || amount <= 0)
		return
	var/static/list/denoms = list(
		list("val" = 1000, "path" = /obj/item/stack/spacecash/c1000),
		list("val" = 500, "path" = /obj/item/stack/spacecash/c500),
		list("val" = 200, "path" = /obj/item/stack/spacecash/c200),
		list("val" = 100, "path" = /obj/item/stack/spacecash/c100),
		list("val" = 50, "path" = /obj/item/stack/spacecash/c50),
		list("val" = 20, "path" = /obj/item/stack/spacecash/c20),
		list("val" = 10, "path" = /obj/item/stack/spacecash/c10),
		list("val" = 1, "path" = /obj/item/stack/spacecash/c1),
	)
	var/remaining = FLOOR(amount, 1)
	for(var/list/entry as anything in denoms)
		var/val = entry["val"]
		var/path = entry["path"]
		if(remaining < val)
			continue
		var/count = FLOOR(remaining / val, 1)
		remaining -= count * val
		var/obj/item/stack/spacecash/bill = new path(drop_loc, min(count, 50))
		if(user)
			user.put_in_hands(bill)
		if(count > 50)
			remaining += (count - 50) * val

/obj/item/circuitboard/machine/personal_atm
	name = "bankomat osobisty (płytka maszyny)"
	icon_state = "generic"
	build_path = /obj/machinery/personal_atm
	req_components = list(/obj/item/stock_parts/micro_laser = 1)

/datum/design/board/personal_atm
	name = "Projekt maszyny (bankomat osobisty NT)"
	desc = "Płytka drukowana: wielowalutowy bankomat osobisty NT."
	id = "personal_atm"
	build_path = /obj/item/circuitboard/machine/personal_atm
	category = list("Misc. Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_ALL
