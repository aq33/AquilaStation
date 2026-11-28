// AQUILA - podział wypłaty między konto główne a mobilny portfel NtOS

/// Przenosi skonfigurowany procent wypłaty na mobilny portfel NtOS (bez zmiany łącznego salda)
/datum/bank_account/proc/aquila_apply_wallet_split(paid_amount)
	if(!isnum(paid_amount) || paid_amount <= 0)
		return 0
	if(wallet_split_pct <= 0)
		return 0
	var/split_pct = clamp(round(wallet_split_pct), 0, 100)
	var/wallet_cut = min(account_balance, FLOOR(paid_amount * (split_pct / 100), 1))
	if(wallet_cut > 0)
		transfer_to_wallet(wallet_cut)
	return wallet_cut

/// Ustawia procent automatycznego przekierowania pensji do portfela NtOS (0-100%)
/datum/bank_account/proc/aquila_set_wallet_split(pct)
	if(!isnum(pct) || pct != pct)
		return FALSE
	wallet_split_pct = clamp(round(pct), 0, 100)
	return TRUE
