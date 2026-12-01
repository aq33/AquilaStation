// AQUILA - giełda udziałów działów okrętowych i dywidendy kwartalne (co 15 minut)
// Odrębna od istniejącej giełdy materiałów SSstock_market (MatMarket.tsx).

#define AQUILA_STOCK_TOTAL_SHARES 100
#define AQUILA_STOCK_RESERVE 3000
#define AQUILA_STOCK_DIVIDEND_RATE 0.15
#define AQUILA_STOCK_INTERVAL (15 MINUTES)
#define AQUILA_STOCK_MIN_PRICE 15
#define AQUILA_STOCK_MAX_PRICE 500

/// Reprezentacja akcji pojedynczego działu statku
/datum/aquila_dept_stock
	var/dep_id
	var/name
	var/share_price = 50
	var/total_shares = AQUILA_STOCK_TOTAL_SHARES
	/// "[account_id]" => liczba posiadanych udziałów
	var/list/holdings = list()
	var/last_dividend_per_share = 0
	var/last_price_delta = 0
	/// Kredyty, które wpłynęły do budżetu działu ze sprzedaży akcji (pomijane przy wycenie i dywidendzie),
	/// żeby kupujący nie podbijał kursu własnymi pieniędzmi i nie sprzedawał potem drożej
	var/capital = 0

/datum/aquila_dept_stock/New(new_dep_id, new_name)
	dep_id = new_dep_id
	name = new_name

/datum/aquila_dept_stock/proc/held_shares_count()
	. = 0
	for(var/key in holdings)
		. += holdings[key]

/datum/aquila_dept_stock/proc/available_shares()
	return max(0, total_shares - held_shares_count())

/// Saldo działu bez kapitału z akcji: z niego liczy się kurs i nadwyżkę do dywidendy
/datum/aquila_dept_stock/proc/effective_balance(datum/bank_account/dep_acc)
	if(!dep_acc)
		return 0
	return max(0, dep_acc.account_balance - capital)

/datum/aquila_dept_stock/proc/shares_of(datum/bank_account/account)
	if(!account)
		return 0
	return holdings["[account.account_id]"] || 0

GLOBAL_LIST_EMPTY(aquila_dept_stocks)
GLOBAL_VAR_INIT(aquila_next_dividend_time, 0)

/proc/aquila_ensure_dept_stocks()
	if(length(GLOB.aquila_dept_stocks))
		return GLOB.aquila_dept_stocks
	if(!SSeconomy)
		return GLOB.aquila_dept_stocks
	for(var/dep_id in SSeconomy.department_accounts)
		GLOB.aquila_dept_stocks[dep_id] = new /datum/aquila_dept_stock(dep_id, SSeconomy.department_accounts[dep_id])
	if(!GLOB.aquila_next_dividend_time)
		GLOB.aquila_next_dividend_time = world.time + AQUILA_STOCK_INTERVAL
	return GLOB.aquila_dept_stocks

/proc/aquila_stocks_minutes_remaining()
	aquila_ensure_dept_stocks()
	return max(0, CEILING((GLOB.aquila_next_dividend_time - world.time) / (1 MINUTES), 1))

/proc/aquila_stocks_ui_list(datum/bank_account/account = null)
	aquila_ensure_dept_stocks()
	var/list/out = list()
	for(var/dep_id in GLOB.aquila_dept_stocks)
		var/datum/aquila_dept_stock/S = GLOB.aquila_dept_stocks[dep_id]
		var/datum/bank_account/dep_acc = SSeconomy?.get_dep_account(dep_id)
		out += list(list(
			"dep_id" = dep_id,
			"name" = S.name,
			"price" = S.share_price,
			"delta" = S.last_price_delta,
			"available" = S.available_shares(),
			"total_shares" = S.total_shares,
			"owned" = S.shares_of(account),
			"dep_balance" = dep_acc ? round(dep_acc.account_balance) : 0,
			"last_dividend" = S.last_dividend_per_share,
		))
	return out

/// Kupno udziałów działu (środki trafiają bezpośrednio do budżetu tego działu)
/proc/aquila_buy_department_stock(datum/bank_account/account, dep_id, shares)
	if(!istype(account) || istype(account, /datum/bank_account/department) || !account.account_id || !isnum(shares) || shares <= 0)
		return list("ok" = FALSE, "error" = "Nieprawidłowa liczba akcji.")
	shares = FLOOR(shares, 1)
	aquila_ensure_dept_stocks()
	var/datum/aquila_dept_stock/S = GLOB.aquila_dept_stocks[dep_id]
	var/datum/bank_account/dep_acc = SSeconomy?.get_dep_account(dep_id)
	if(!S || !dep_acc)
		return list("ok" = FALSE, "error" = "Nieznany dział giełdowy.")
	if(shares <= 0 || shares > S.available_shares())
		return list("ok" = FALSE, "error" = "Dostępnych akcji działu [dep_id]: [S.available_shares()].")
	var/cost = shares * S.share_price
	if(!dep_acc.transfer_money(account, cost))
		return list("ok" = FALSE, "error" = "Brak środków na zakup [shares] akcji ([cost] kr.).")
	var/key = "[account.account_id]"
	S.holdings[key] = (S.holdings[key] || 0) + shares
	S.capital += cost
	return list("ok" = TRUE, "msg" = "Kupiono [shares] szt. akcji [dep_id] za [cost] kr.")

/// Sprzedaż posiadanych udziałów działu (wypłata z budżetu działu; bez pokrycia w budżecie sprzedaż jest odrzucana)
/proc/aquila_sell_department_stock(datum/bank_account/account, dep_id, shares)
	if(!istype(account) || istype(account, /datum/bank_account/department) || !isnum(shares) || shares <= 0)
		return list("ok" = FALSE, "error" = "Nieprawidłowa liczba akcji.")
	shares = FLOOR(shares, 1)
	aquila_ensure_dept_stocks()
	var/datum/aquila_dept_stock/S = GLOB.aquila_dept_stocks[dep_id]
	var/datum/bank_account/dep_acc = SSeconomy?.get_dep_account(dep_id)
	if(!S || !dep_acc)
		return list("ok" = FALSE, "error" = "Nieznany dział giełdowy.")
	var/owned = S.shares_of(account)
	if(shares <= 0 || owned < shares)
		return list("ok" = FALSE, "error" = "Posiadasz tylko [owned] akcji działu [dep_id].")
	var/payout = shares * S.share_price
	if(!account.transfer_money(dep_acc, payout))
		return list("ok" = FALSE, "error" = "Budżet działu [dep_id] nie wystarczy na wykup [shares] akcji ([payout] kr.).")
	S.capital = max(0, S.capital - payout)
	var/key = "[account.account_id]"
	var/left = owned - shares
	if(left > 0)
		S.holdings[key] = left
	else
		S.holdings -= key
	return list("ok" = TRUE, "msg" = "Sprzedano [shares] szt. akcji [dep_id] za [payout] kr.")

/// Co 15 minut wypłaca dywidendę z nadwyżki ponad rezerwę 3 000 kr. danego działu (obieg zamknięty)
/proc/aquila_process_department_stocks(force_now = FALSE)
	if(!SSeconomy)
		return 0
	aquila_ensure_dept_stocks()
	if(!force_now && world.time < GLOB.aquila_next_dividend_time)
		return 0
	GLOB.aquila_next_dividend_time = world.time + AQUILA_STOCK_INTERVAL

	var/total_paid = 0
	for(var/dep_id in GLOB.aquila_dept_stocks)
		var/datum/aquila_dept_stock/S = GLOB.aquila_dept_stocks[dep_id]
		var/datum/bank_account/dep_acc = SSeconomy.get_dep_account(dep_id)
		if(!dep_acc)
			continue

		// Udziały kont, których już nie ma, wracają do puli
		for(var/acc_key in S.holdings.Copy())
			if(!find_bank_account_by_id(text2num(acc_key)))
				S.holdings -= acc_key

		// Aktualizacja kursu akcji na podstawie kondycji finansowej działu (bez kapitału z akcji)
		var/effective = S.effective_balance(dep_acc)
		var/old_price = S.share_price
		var/target_price = clamp(round(25 + effective / 120), AQUILA_STOCK_MIN_PRICE, AQUILA_STOCK_MAX_PRICE)
		var/new_price = clamp(round((old_price * 2 + target_price) / 3), AQUILA_STOCK_MIN_PRICE, AQUILA_STOCK_MAX_PRICE)
		S.last_price_delta = new_price - old_price
		S.share_price = new_price
		S.last_dividend_per_share = 0

		if(effective <= AQUILA_STOCK_RESERVE)
			continue
		var/surplus = effective - AQUILA_STOCK_RESERVE
		var/div_pool = FLOOR(surplus * AQUILA_STOCK_DIVIDEND_RATE, 1)
		var/per_share = FLOOR(div_pool / S.total_shares, 1)
		if(per_share <= 0)
			continue
		S.last_dividend_per_share = per_share

		for(var/acc_key in S.holdings.Copy())
			var/shares = S.holdings[acc_key]
			if(shares <= 0)
				continue
			var/datum/bank_account/holder = find_bank_account_by_id(text2num(acc_key))
			if(!holder)
				continue
			var/dividend = shares * per_share
			if(holder.transfer_money(dep_acc, dividend))
				holder.bank_card_talk("Dywidenda z akcji [dep_id]: +[dividend] kr.")
				total_paid += dividend

	return total_paid
