// AQUILA - zamknięty obieg kredytów ("Perfect Credit Transfer"), dziennik transakcji i integracja portfela NtOS

/// Pojedynczy wpis w dzienniku transakcji bankowych
/datum/bank_transaction
	var/timestamp
	var/from_id
	var/from_name
	var/to_id
	var/to_name
	var/amount = 0
	var/reason = "Przelew"

/datum/bank_transaction/New(new_from_id, new_from_name, new_to_id, new_to_name, new_amount, new_reason)
	timestamp = station_time_timestamp()
	from_id = new_from_id
	from_name = new_from_name
	to_id = new_to_id
	to_name = new_to_name
	amount = new_amount
	if(new_reason)
		reason = new_reason

/datum/bank_transaction/proc/to_ui_list(viewer_account_id)
	var/direction = "info"
	if(viewer_account_id)
		if(to_id == viewer_account_id && from_id != viewer_account_id)
			direction = "in"
		else if(from_id == viewer_account_id && to_id != viewer_account_id)
			direction = "out"
	return list(
		"timestamp" = timestamp,
		"from_id" = from_id,
		"from_name" = from_name,
		"to_id" = to_id,
		"to_name" = to_name,
		"amount" = round(amount, 0.01),
		"reason" = reason,
		"direction" = direction,
	)

/// Identyfikator konta (numer konta osobistego lub kod departamentu)
/proc/aquila_account_identifier(datum/bank_account/account)
	if(!account)
		return "BRAK"
	if(istype(account, /datum/bank_account/department))
		var/datum/bank_account/department/dep = account
		return dep.department_id
	return account.account_id

/// Rejestruje transakcję na kontach nadawcy, odbiorcy oraz w globalnym dzienniku SSeconomy
/proc/aquila_log_bank_transaction(datum/bank_account/sender, datum/bank_account/recipient, amount, reason = "Przelew")
	if(!amount || !sender || !recipient)
		return
	var/datum/bank_transaction/tx = new(
		aquila_account_identifier(sender),
		sender.account_holder,
		aquila_account_identifier(recipient),
		recipient.account_holder,
		amount,
		reason,
	)
	sender.transaction_log += tx
	if(length(sender.transaction_log) > 60)
		sender.transaction_log.Cut(1, length(sender.transaction_log) - 59)
	if(recipient != sender)
		recipient.transaction_log += tx
		if(length(recipient.transaction_log) > 60)
			recipient.transaction_log.Cut(1, length(recipient.transaction_log) - 59)
	if(SSeconomy)
		SSeconomy.global_ledger += tx
		if(length(SSeconomy.global_ledger) > AQUILA_LEDGER_MAX_LOGS)
			SSeconomy.global_ledger.Cut(1, length(SSeconomy.global_ledger) - AQUILA_LEDGER_MAX_LOGS + 1)

/// Wypłaca kredyty z centralnej rezerwy CentCom do wskazanego konta (obieg zamknięty)
/proc/aquila_centcom_payout(datum/bank_account/target, amount, reason = "Wypłata CentCom")
	if(!istype(target) || !isnum(amount) || amount != amount || amount < 0)
		return FALSE
	if(amount == 0)
		return TRUE
	var/datum/bank_account/centcom = SSeconomy?.get_dep_account(ACCOUNT_CENTCOM)
	if(centcom && centcom != target)
		if(target.transfer_money(centcom, amount, reason))
			return TRUE
		// Awaryjna ścieżka wyłącznie przy wyczerpaniu rezerwy CentCom — rejestrowana w audycie
		SSeconomy.centcom_overdraft += amount
		target._adjust_money(amount)
		aquila_log_bank_transaction(centcom, target, amount, "Rezerwa awaryjna CentCom: [reason]")
		return TRUE
	target._adjust_money(amount)
	return TRUE

/// Pobiera kredyty ze wskazanego konta do centralnej rezerwy CentCom (obieg zamknięty)
/proc/aquila_centcom_collect(datum/bank_account/source, amount, reason = "Wpłata do CentCom")
	if(!istype(source) || !isnum(amount) || amount != amount || amount < 0)
		return FALSE
	if(amount == 0)
		return TRUE
	var/datum/bank_account/centcom = SSeconomy?.get_dep_account(ACCOUNT_CENTCOM)
	if(centcom && centcom != source)
		return centcom.transfer_money(source, amount, reason)
	return source.adjust_money(-amount, skip_centcom_mirror = TRUE)

/// Zwraca dokładną sumę wszystkich kredytów w systemie bankowym (do audytu zamkniętego obiegu)
/proc/aquila_audit_total_money()
	if(!SSeconomy)
		return 0
	var/total = 0
	for(var/datum/bank_account/dep as anything in SSeconomy.generated_accounts)
		total += dep.total_credits()
	for(var/datum/bank_account/acc as anything in SSeconomy.bank_accounts)
		total += acc.total_credits()
	return total

/// Dokładna sygnatura sumy kredytów (odporna na zaokrąglenia floatów 32-bit powyżej 2^24 przy sumach >16.7M)
/proc/aquila_audit_exact_signature()
	if(!SSeconomy)
		return "0x100k+0.00"
	var/chunks = 0
	var/units = 0
	var/cents = 0
	var/list/all_accounts = SSeconomy.generated_accounts + SSeconomy.bank_accounts
	for(var/datum/bank_account/acc as anything in all_accounts)
		if(QDELETED(acc))
			continue
		for(var/raw_val in list(acc.account_balance, acc.wallet_balance))
			if(!isnum(raw_val) || raw_val != raw_val || raw_val == 0)
				continue
			var/sign = raw_val < 0 ? -1 : 1
			var/abs_val = abs(raw_val)
			var/c_part = FLOOR(abs_val / 100000, 1)
			while(c_part * 100000 > abs_val)
				c_part -= 1
			while(abs_val - c_part * 100000 >= 100000)
				c_part += 1
			var/rem = abs_val - c_part * 100000
			var/u_part = FLOOR(rem, 1)
			var/cent_part = round((rem - u_part) * 100)
			if(cent_part >= 100)
				u_part += FLOOR(cent_part / 100, 1)
				cent_part = cent_part % 100
			if(u_part >= 100000)
				c_part += FLOOR(u_part / 100000, 1)
				u_part = u_part % 100000
			chunks += sign * c_part
			units += sign * u_part
			cents += sign * cent_part
			while(cents >= 100)
				cents -= 100
				units += 1
			while(cents < 0)
				cents += 100
				units -= 1
			while(units >= 100000)
				units -= 100000
				chunks += 1
			while(units < 0)
				units += 100000
				chunks -= 1
	return "[chunks]x100k+[units].[cents < 10 ? "0[cents]" : "[cents]"]"

/// Całkowite saldo w kredytach (konto główne + portfel NtOS)
/datum/bank_account/proc/total_credits()
	return account_balance + wallet_balance

/// Czy konto i portfel NtOS mają łącznie wymaganą kwotę
/datum/bank_account/proc/has_total_money(amount)
	if(!isnum(amount) || amount != amount || amount < 0)
		return FALSE
	return (account_balance + wallet_balance) >= amount

/// Przenosi środki z konta głównego do mobilnego portfela NtOS
/datum/bank_account/proc/transfer_to_wallet(amount)
	if(!isnum(amount) || amount != amount || amount <= 0)
		return FALSE
	amount = round(amount)
	if(amount <= 0 || !has_money(amount))
		return FALSE
	_adjust_money(-amount)
	wallet_balance += amount
	aquila_log_bank_transaction(src, src, amount, "Przelew do portfela NtOS")
	return TRUE

/// Przenosi środki z mobilnego portfela NtOS z powrotem na konto główne
/datum/bank_account/proc/transfer_from_wallet(amount)
	if(!isnum(amount) || amount != amount || amount <= 0)
		return FALSE
	amount = round(amount)
	if(amount <= 0 || wallet_balance < amount)
		return FALSE
	wallet_balance -= amount
	_adjust_money(amount)
	aquila_log_bank_transaction(src, src, amount, "Zwrot z portfela NtOS na konto główne")
	return TRUE

/// Atomowa płatność na konto odbiorcy z uwzględnieniem portfela NtOS i konta głównego
/datum/bank_account/proc/aquila_pay_to(datum/bank_account/dest, amount, reason = "Płatność Holopay", prefer_wallet = TRUE)
	if(!istype(dest) || !isnum(amount) || amount != amount || amount < 0)
		return FALSE
	if(amount == 0)
		return TRUE
	if(!has_total_money(amount))
		return FALSE
	var/from_wallet = 0
	var/from_bank = 0
	if(prefer_wallet)
		from_wallet = min(wallet_balance, amount)
		from_bank = amount - from_wallet
	else
		from_bank = min(account_balance, amount)
		from_wallet = amount - from_bank
	if(from_wallet > 0)
		wallet_balance -= from_wallet
	if(from_bank > 0)
		_adjust_money(-from_bank)
	dest._adjust_money(amount)
	aquila_log_bank_transaction(src, dest, amount, reason)
	return TRUE

/// Kurs wymiany punktów bitrunningu na kredyty NT (1 pkt = 2 kr.)
#define AQUILA_BITRUNNING_POINT_VALUE 2

/// Wymienia punkty bitrunningu z konta na kredyty NT z rezerwy CentCom
/proc/aquila_exchange_bitrunning_points(datum/bank_account/account, points)
	if(!istype(account) || !isnum(points) || points != points || points <= 0)
		return 0
	points = FLOOR(points, 1)
	if(points <= 0 || account.bitrunning_points < points)
		return 0
	var/payout = points * AQUILA_BITRUNNING_POINT_VALUE
	account.bitrunning_points -= points
	aquila_centcom_payout(account, payout, "Wymiana punktów bitrunningu ([points] pkt)")
	return payout

/// Zbiorczy tyk ekonomii Aquila wywoływany przez SSeconomy/fire()
/datum/controller/subsystem/economy/proc/aquila_economy_tick()
	aquila_process_department_stocks()
	aquila_process_lottery()
	aquila_process_job_tasks_cycle()

/// Zwraca ostatnie wpisy historii transakcji konta gotowe do wysłania do TGUI
/datum/bank_account/proc/aquila_ui_transactions(limit = 20)
	var/list/out = list()
	var/my_id = aquila_account_identifier(src)
	var/start_idx = max(1, length(transaction_log) - limit + 1)
	for(var/i = length(transaction_log); i >= start_idx; i--)
		var/datum/bank_transaction/tx = transaction_log[i]
		out += list(tx.to_ui_list(my_id))
	return out
