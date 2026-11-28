// AQUILA - loteria stacyjna (losowanie co 20 minut, podział 84% pula / 16% prowizja CentCom)

#define AQUILA_LOTTERY_TICKET_COST 25
#define AQUILA_LOTTERY_POOL_SHARE 21
#define AQUILA_LOTTERY_CENTCOM_SHARE 4
#define AQUILA_LOTTERY_INTERVAL (20 MINUTES)

/// Lista account_id odpowiadająca wykupionym losom na bieżące losowanie
GLOBAL_LIST_EMPTY(aquila_lottery_tickets)
GLOBAL_VAR_INIT(aquila_next_lottery_draw, 0)

/proc/aquila_lottery_ensure_timer()
	if(!GLOB.aquila_next_lottery_draw)
		GLOB.aquila_next_lottery_draw = world.time + AQUILA_LOTTERY_INTERVAL

/proc/aquila_lottery_minutes_remaining()
	aquila_lottery_ensure_timer()
	return max(0, CEILING((GLOB.aquila_next_lottery_draw - world.time) / (1 MINUTES), 1))

/proc/aquila_lottery_total_tickets()
	return length(GLOB.aquila_lottery_tickets)

/proc/aquila_lottery_count_for(datum/bank_account/account)
	if(!account)
		return 0
	var/target_id = account.account_id
	. = 0
	for(var/id in GLOB.aquila_lottery_tickets)
		if(id == target_id)
			.++

/// Zakup losów loteryjnych z konta (84% zasila ACCOUNT_LOTTERY, 16% prowizji trafia do ACCOUNT_CENTCOM)
/proc/aquila_buy_lottery_tickets(datum/bank_account/account, count = 1)
	if(!istype(account) || !isnum(count) || count <= 0)
		return 0
	count = clamp(FLOOR(count, 1), 1, 20)
	var/total_cost = count * AQUILA_LOTTERY_TICKET_COST
	if(!account.has_total_money(total_cost))
		return 0
	var/datum/bank_account/lottery_acc = SSeconomy?.get_dep_account(ACCOUNT_LOTTERY)
	if(!lottery_acc)
		return 0
	var/pool_cut = count * AQUILA_LOTTERY_POOL_SHARE
	var/centcom_cut = count * AQUILA_LOTTERY_CENTCOM_SHARE
	if(!account.aquila_pay_to(lottery_acc, pool_cut, "Zakup losów loterii ([count] szt.)"))
		return 0
	var/datum/bank_account/centcom = SSeconomy?.get_dep_account(ACCOUNT_CENTCOM)
	if(centcom)
		account.aquila_pay_to(centcom, centcom_cut, "Prowizja organizacyjna loterii ([count] szt.)")
	for(var/i in 1 to count)
		GLOB.aquila_lottery_tickets += account.account_id
	return count

/// Przeprowadza losowanie loterii stacyjnej i przekazuje całą pulę zwycięzcy
/proc/aquila_process_lottery(force_now = FALSE)
	if(!SSeconomy)
		return null
	aquila_lottery_ensure_timer()
	if(!force_now && world.time < GLOB.aquila_next_lottery_draw)
		return null
	GLOB.aquila_next_lottery_draw = world.time + AQUILA_LOTTERY_INTERVAL

	var/datum/bank_account/lottery_acc = SSeconomy.get_dep_account(ACCOUNT_LOTTERY)
	if(!lottery_acc || !length(GLOB.aquila_lottery_tickets) || lottery_acc.account_balance <= 0)
		return null

	var/winning_id = pick(GLOB.aquila_lottery_tickets)
	var/datum/bank_account/winner = find_bank_account_by_id(winning_id)
	GLOB.aquila_lottery_tickets.Cut()

	if(!winner)
		return null

	var/prize = round(lottery_acc.account_balance)
	if(winner.transfer_money(lottery_acc, prize, "Główna wygrana w loterii stacyjnej!"))
		winner.bank_card_talk("GRATULACJE! Twój los wygrał w loterii stacyjnej: +[prize] kr.!")
		if(GLOB.news_network)
			GLOB.news_network.submit_article(
				"<b>Wyniki Loterii Stacyjnej Nanotrasen</b><br><br>Zwycięzcą losowania został(a) <b>[winner.account_holder]</b> (konto #[winner.account_id]), wygrywając pulę <b>[prize] kr.</b>!",
				"Loteria Stacyjna",
				"Ogłoszenia stacji",
				null,
				allow_comments = FALSE,
				update_alert = FALSE,
			)
		return list("winner" = winner, "prize" = prize)
	return null
