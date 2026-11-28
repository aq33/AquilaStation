// AQUILA - wielowalutowość z kursami wymiany i zabezpieczeniem anty-arbitrażowym (zaokrąglenie FLOOR + prowizja 5%)

/// Opis waluty obsługiwanej w systemie bankowym Aquila
/datum/aquila_currency
	var/id
	var/name
	var/short_name
	var/rate_to_nt = 1
	var/min_rate = 1
	var/max_rate = 1

/datum/aquila_currency/New(new_id, new_name, new_short, new_rate, new_min, new_max)
	id = new_id
	name = new_name
	short_name = new_short
	rate_to_nt = new_rate
	min_rate = new_min
	max_rate = new_max

/// Rejestr aktywnych walut w obiegu stacyjnym
GLOBAL_LIST_EMPTY(aquila_currencies)

/proc/aquila_ensure_currencies()
	if(length(GLOB.aquila_currencies))
		return GLOB.aquila_currencies
	GLOB.aquila_currencies[CURRENCY_NT] = new /datum/aquila_currency(CURRENCY_NT, "Kredyty Nanotrasen", "kr.", 1, 1, 1)
	GLOB.aquila_currencies[CURRENCY_SYNDICATE] = new /datum/aquila_currency(CURRENCY_SYNDICATE, "Żetony Syndykatu", "żet.", CURRENCY_SYNDICATE_BASE_RATE, 8, 13)
	return GLOB.aquila_currencies

/// Zwraca bieżący kurs wymiany danej waluty na kredyty NT
/proc/aquila_get_currency_rate(currency_id)
	aquila_ensure_currencies()
	var/datum/aquila_currency/C = GLOB.aquila_currencies[currency_id]
	return C ? C.rate_to_nt : 1

/// Zwraca saldo obcej waluty na koncie bankowym
/datum/bank_account/proc/get_foreign_balance(currency_id)
	if(currency_id == CURRENCY_NT)
		return account_balance
	return foreign_balances[currency_id] || 0

/// Delikatnie aktualizuje kurs Żetonów Syndykatu przy wydarzeniach gospodarczych
/proc/aquila_fluctuate_syndicate_rate(forced_delta = null)
	aquila_ensure_currencies()
	var/datum/aquila_currency/syn = GLOB.aquila_currencies[CURRENCY_SYNDICATE]
	if(!syn)
		return CURRENCY_SYNDICATE_BASE_RATE
	var/delta = isnull(forced_delta) ? pick(-1, 0, 1) : forced_delta
	syn.rate_to_nt = clamp(syn.rate_to_nt + delta, syn.min_rate, syn.max_rate)
	return syn.rate_to_nt

/// Wymienia walutę na koncie z pobraniem 5% prowizji na rzecz CentCom oraz zaokrągleniem FLOOR w dół (zero arbitrażu)
/proc/aquila_exchange_currency(datum/bank_account/account, from_id, to_id, amount)
	if(!istype(account) || !from_id || !to_id || from_id == to_id || !isnum(amount) || amount != amount)
		return list("ok" = FALSE, "error" = "Nieprawidłowe parametry wymiany.")
	amount = FLOOR(amount, 1)
	if(amount <= 0)
		return list("ok" = FALSE, "error" = "Kwota wymiany musi być dodatnia.")
	aquila_ensure_currencies()
	var/datum/aquila_currency/from_cur = GLOB.aquila_currencies[from_id]
	var/datum/aquila_currency/to_cur = GLOB.aquila_currencies[to_id]
	if(!from_cur || !to_cur)
		return list("ok" = FALSE, "error" = "Nieobsługiwana para walutowa.")

	// Kredyty NT -> Żetony Syndykatu
	if(from_id == CURRENCY_NT && to_id == CURRENCY_SYNDICATE)
		var/rate = to_cur.rate_to_nt
		if(!account.has_money(amount))
			return list("ok" = FALSE, "error" = "Brak wystarczających kredytów NT.")
		var/fee = max(1, CEILING(amount * CURRENCY_EXCHANGE_FEE, 1))
		var/net_nt = amount - fee
		var/tokens_out = FLOOR(net_nt / rate, 1)
		if(tokens_out <= 0)
			return list("ok" = FALSE, "error" = "Kwota jest zbyt niska po odjęciu 5% prowizji ([fee] kr.).")
		var/actual_spent = tokens_out * rate + fee
		if(!aquila_centcom_collect(account, actual_spent, "Wymiana [actual_spent] kr. na [tokens_out] żet. (prowizja [fee] kr.)"))
			return list("ok" = FALSE, "error" = "Nie udało się pobrać środków z konta.")
		account.foreign_balances[CURRENCY_SYNDICATE] = account.get_foreign_balance(CURRENCY_SYNDICATE) + tokens_out
		return list("ok" = TRUE, "received" = tokens_out, "spent" = actual_spent, "fee" = fee, "rate" = rate)

	// Żetony Syndykatu -> Kredyty NT
	if(from_id == CURRENCY_SYNDICATE && to_id == CURRENCY_NT)
		var/rate = from_cur.rate_to_nt
		if(account.get_foreign_balance(CURRENCY_SYNDICATE) < amount)
			return list("ok" = FALSE, "error" = "Niewystarczająca liczba Żetonów Syndykatu.")
		var/gross_nt = FLOOR(amount * rate, 1)
		var/fee = max(1, CEILING(gross_nt * CURRENCY_EXCHANGE_FEE, 1))
		var/nt_out = FLOOR(gross_nt - fee, 1)
		if(nt_out <= 0)
			return list("ok" = FALSE, "error" = "Wartość wymiany jest niższa niż minimalna prowizja.")
		account.foreign_balances[CURRENCY_SYNDICATE] -= amount
		aquila_centcom_payout(account, nt_out, "Wymiana [amount] żet. na [nt_out] kr. (prowizja [fee] kr.)")
		return list("ok" = TRUE, "received" = nt_out, "spent" = amount, "fee" = fee, "rate" = rate)

	return list("ok" = FALSE, "error" = "Nieobsługiwany kierunek wymiany.")
