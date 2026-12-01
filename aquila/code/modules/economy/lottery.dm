// AQUILA - loteria stacyjna z kumulacją: los ma numer 1–50, losowanie co 20 minut wybiera jeden numer.
// Trafione losy dzielą pulę, bez trafienia pula przechodzi dalej (także na następną rundę, plik w jackpots.dm).

#define AQUILA_LOTTERY_TICKET_COST 25
#define AQUILA_LOTTERY_INTERVAL (20 MINUTES)
#define AQUILA_LOTTERY_NUMBERS 50

/// Losy na bieżące losowanie: list("id" = account_id, "num" = numer 1–AQUILA_LOTTERY_NUMBERS)
GLOBAL_LIST_EMPTY(aquila_lottery_tickets)
GLOBAL_VAR_INIT(aquila_next_lottery_draw, 0)
/// Pula kredytów do wygrania (kumulacja, zapisywana między rundami)
GLOBAL_VAR_INIT(aquila_lottery_pool, 0)

/proc/aquila_lottery_ensure_timer()
	if(!GLOB.aquila_next_lottery_draw)
		GLOB.aquila_next_lottery_draw = world.time + AQUILA_LOTTERY_INTERVAL

/proc/aquila_lottery_minutes_remaining()
	aquila_lottery_ensure_timer()
	return max(0, CEILING((GLOB.aquila_next_lottery_draw - world.time) / (1 MINUTES), 1))

/proc/aquila_lottery_total_tickets()
	return length(GLOB.aquila_lottery_tickets)

/// Numery losów danego konta w bieżącym losowaniu
/proc/aquila_lottery_numbers_for(datum/bank_account/account)
	var/list/numbers = list()
	if(!account)
		return numbers
	for(var/list/ticket as anything in GLOB.aquila_lottery_tickets)
		if(ticket["id"] == account.account_id)
			numbers += ticket["num"]
	return numbers

/proc/aquila_lottery_count_for(datum/bank_account/account)
	return length(aquila_lottery_numbers_for(account))

/// Zakup losów z konta osobistego; każdy los dostaje losowy numer, cała cena zasila pulę
/proc/aquila_buy_lottery_tickets(datum/bank_account/account, count = 1)
	if(!istype(account) || istype(account, /datum/bank_account/department) || !account.account_id || !isnum(count) || count <= 0)
		return 0
	count = clamp(FLOOR(count, 1), 1, 20)
	var/total_cost = count * AQUILA_LOTTERY_TICKET_COST
	if(!account.adjust_money(-total_cost))
		return 0
	GLOB.aquila_lottery_pool += total_cost
	for(var/i in 1 to count)
		GLOB.aquila_lottery_tickets += list(list("id" = account.account_id, "num" = rand(1, AQUILA_LOTTERY_NUMBERS)))
	aquila_jackpots_save()
	return count

/// Losowanie: trafione losy dzielą pulę po równo (reszta z dzielenia zostaje w puli), bez trafienia jest kumulacja.
/// forced_number tylko dla testów.
/proc/aquila_process_lottery(force_now = FALSE, forced_number = null)
	if(!SSeconomy)
		return null
	aquila_lottery_ensure_timer()
	if(!force_now && world.time < GLOB.aquila_next_lottery_draw)
		return null
	GLOB.aquila_next_lottery_draw = world.time + AQUILA_LOTTERY_INTERVAL

	if(!length(GLOB.aquila_lottery_tickets) || GLOB.aquila_lottery_pool <= 0)
		return null

	var/winning_number = isnum(forced_number) ? forced_number : rand(1, AQUILA_LOTTERY_NUMBERS)
	// Losy kont, które zniknęły, nie wygrywają
	var/list/datum/bank_account/winning_tickets = list()
	for(var/list/ticket as anything in GLOB.aquila_lottery_tickets)
		if(ticket["num"] != winning_number)
			continue
		var/datum/bank_account/holder = find_bank_account_by_id(ticket["id"])
		if(holder)
			winning_tickets += holder
	GLOB.aquila_lottery_tickets.Cut()

	if(!length(winning_tickets))
		aquila_jackpots_save()
		aquila_lottery_news("<b>Wyniki Loterii Stacyjnej Nanotrasen</b><br><br>Wylosowany numer: <b>[winning_number]</b>. Nikt nie trafił: kumulacja rośnie do <b>[round(GLOB.aquila_lottery_pool)] kr.</b>!")
		return list("number" = winning_number, "winners" = list(), "prize" = 0)

	var/share = FLOOR(GLOB.aquila_lottery_pool / length(winning_tickets), 1)
	var/list/winner_names = list()
	for(var/datum/bank_account/winner as anything in winning_tickets)
		winner.adjust_money(share)
		GLOB.aquila_lottery_pool -= share
		winner.bank_card_talk("GRATULACJE! Twój los z numerem [winning_number] wygrał w loterii stacyjnej: +[share] kr.!")
		winner_names |= winner.account_holder
	aquila_jackpots_save()
	aquila_lottery_news("<b>Wyniki Loterii Stacyjnej Nanotrasen</b><br><br>Wylosowany numer: <b>[winning_number]</b>. Wygrywa: <b>[english_list(winner_names)]</b> ([share] kr. na trafiony los)!")
	return list("number" = winning_number, "winners" = winning_tickets, "prize" = share)

/proc/aquila_lottery_news(text)
	if(!GLOB.news_network)
		return
	GLOB.news_network.submit_article(
		text,
		"Loteria Stacyjna",
		"Ogłoszenia stacji",
		null,
		allow_comments = FALSE,
		update_alert = FALSE,
	)
