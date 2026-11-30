// AQUILA - loteria stacyjna (losowanie co 20 minut, cała cena losu trafia do puli)

#define AQUILA_LOTTERY_TICKET_COST 25
#define AQUILA_LOTTERY_INTERVAL (20 MINUTES)

/// Lista account_id odpowiadająca wykupionym losom na bieżące losowanie
GLOBAL_LIST_EMPTY(aquila_lottery_tickets)
GLOBAL_VAR_INIT(aquila_next_lottery_draw, 0)
/// Pula kredytów do wygrania w najbliższym losowaniu
GLOBAL_VAR_INIT(aquila_lottery_pool, 0)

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

/// Zakup losów loteryjnych z konta osobistego; cała cena zasila pulę
/proc/aquila_buy_lottery_tickets(datum/bank_account/account, count = 1)
	if(!istype(account) || istype(account, /datum/bank_account/department) || !account.account_id || !isnum(count) || count <= 0)
		return 0
	count = clamp(FLOOR(count, 1), 1, 20)
	var/total_cost = count * AQUILA_LOTTERY_TICKET_COST
	if(!account.adjust_money(-total_cost))
		return 0
	GLOB.aquila_lottery_pool += total_cost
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

	if(!length(GLOB.aquila_lottery_tickets) || GLOB.aquila_lottery_pool <= 0)
		return null

	var/winning_id = pick(GLOB.aquila_lottery_tickets)
	var/datum/bank_account/winner = find_bank_account_by_id(winning_id)
	GLOB.aquila_lottery_tickets.Cut()

	// Konto zwycięzcy zniknęło: pula przechodzi na następne losowanie
	if(!winner)
		return null

	var/prize = GLOB.aquila_lottery_pool
	GLOB.aquila_lottery_pool = 0
	winner.adjust_money(prize)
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
