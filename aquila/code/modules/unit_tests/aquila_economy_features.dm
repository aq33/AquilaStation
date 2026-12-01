// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Kantor (bez arbitrażu), modyfikatory wypłat, premie zadaniowe, NFZ, akcje działów, loteria i zdrapki
/datum/unit_test/aquila_economy_features

/datum/unit_test/aquila_economy_features/Run()
	var/datum/bank_account/med = SSeconomy.get_dep_account(ACCOUNT_MED)
	var/datum/bank_account/sci = SSeconomy.get_dep_account(ACCOUNT_SCI)
	TEST_ASSERT(istype(med) && istype(sci), "Missing core department accounts")

	var/datum/job/sec_job = SSjob.GetJob(JOB_NAME_SECURITYOFFICER) || SSjob.GetJob(JOB_NAME_ASSISTANT)
	var/datum/bank_account/acc1 = new("Feature Tester 1", sec_job)
	var/datum/bank_account/acc2 = new("Feature Tester 2", sec_job)
	acc1.adjust_money(2000)
	acc2.adjust_money(2000)

	// 1. Kantor: wymiana w obie strony zawsze traci (zaokrąglenie w dół + 5% prowizji)
	var/list/buy_fx = aquila_exchange_currency(acc1, CURRENCY_NT, CURRENCY_SYNDICATE, 100)
	TEST_ASSERT(buy_fx["ok"], "NT -> Syndicate exchange failed: [buy_fx["error"]]")
	var/tokens_got = buy_fx["received"]
	TEST_ASSERT(tokens_got > 0, "Should receive >0 Syndicate tokens")
	var/list/sell_fx = aquila_exchange_currency(acc1, CURRENCY_SYNDICATE, CURRENCY_NT, tokens_got)
	TEST_ASSERT(sell_fx["ok"], "Syndicate -> NT exchange failed: [sell_fx["error"]]")
	TEST_ASSERT(sell_fx["received"] < buy_fx["spent"], "Roundtrip currency exchange must be strictly lossy (anti-arbitrage)")

	// Kupno przy najniższym kursie i sprzedaż przy najwyższym też traci: kantor sprzedaje żetony po kursie maksymalnym
	var/datum/aquila_currency/syn_cur = GLOB.aquila_currencies[CURRENCY_SYNDICATE]
	var/old_rate = syn_cur.rate_to_nt
	syn_cur.rate_to_nt = syn_cur.min_rate
	var/list/low_buy = aquila_exchange_currency(acc1, CURRENCY_NT, CURRENCY_SYNDICATE, 840)
	TEST_ASSERT(low_buy["ok"], "NT -> Syndicate exchange at the lowest rate failed: [low_buy["error"]]")
	TEST_ASSERT_EQUAL(low_buy["fee"], max(1, CEILING(low_buy["received"] * syn_cur.max_rate * CURRENCY_EXCHANGE_FEE, 1)), "The fee must be 5% of the exchanged amount, not of the requested one")
	syn_cur.rate_to_nt = syn_cur.max_rate
	var/list/high_sell = aquila_exchange_currency(acc1, CURRENCY_SYNDICATE, CURRENCY_NT, low_buy["received"])
	TEST_ASSERT(high_sell["ok"], "Syndicate -> NT exchange at the highest rate failed: [high_sell["error"]]")
	TEST_ASSERT(high_sell["received"] < low_buy["spent"], "Buying at the lowest rate and selling at the highest must still lose money")
	syn_cur.rate_to_nt = old_rate

	// 2. Więźniowie w brygu: liczy się tylko cela z kimś spoza ochrony, pusty timer nic nie daje
	var/obj/machinery/door_timer/brig_timer = allocate(/obj/machinery/door_timer)
	var/obj/machinery/door/window/brigdoor/cell_door = allocate(/obj/machinery/door/window/brigdoor)
	brig_timer.doors += WEAKREF(cell_door)
	brig_timer.timing = TRUE
	TEST_ASSERT_EQUAL(aquila_count_active_brig_prisoners(TRUE), 0, "A running timer on an empty cell must not count as a prisoner")
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(aquila_count_active_brig_prisoners(TRUE), 1, "A living non-security human in the cell must count as a prisoner")

	var/list/u_res = aquila_join_union(acc1)
	TEST_ASSERT(u_res["ok"], "Union join should succeed")
	TEST_ASSERT(acc1.union_member, "union_member should be TRUE")
	var/old_species_flag = CONFIG_GET(flag/species_payday_modifiers)
	CONFIG_SET(flag/species_payday_modifiers, FALSE)
	var/extras = acc1.aquila_compute_payday_extras(100, 1)
	var/expected_extras = 100 * UNION_PAYDAY_BONUS_RATE + (acc1.account_department == ACCOUNT_SEC ? BRIG_PRISONER_SECURITY_BONUS : 0)
	TEST_ASSERT_EQUAL(extras, expected_extras, "Payday extras should include +20% union and the occupied-cell brig bonus")
	qdel(prisoner)
	qdel(brig_timer)
	qdel(cell_door)
	aquila_count_active_brig_prisoners(TRUE)

	// Budżet starcza na pensję, ale nie na dodatek Związku: pensja i tak przechodzi
	var/datum/bank_account/pay_dep = SSeconomy.get_dep_account(acc1.account_department)
	TEST_ASSERT(istype(pay_dep), "Missing payroll department account for [acc1.account_department]")
	var/pay_dep_start = pay_dep.account_balance
	acc1.paycheck_bonus = 0
	var/base_pay = acc1.paycheck_amount + (acc1.welfare ? PAYCHECK_WELFARE : 0)
	pay_dep.adjust_money(base_pay - pay_dep.account_balance)
	var/bal_before_pay = acc1.account_balance
	TEST_ASSERT(acc1.payday(1, FALSE), "Payday must go through when the budget covers the base pay but not the extras")
	TEST_ASSERT_EQUAL(acc1.account_balance, bal_before_pay + base_pay, "The base pay must arrive even when extras bounce")

	// Pensja odbita: składka NFZ i tak trafia do Medbay
	acc1.insurance_tier = NFZ_INSURANCE_STANDARD
	pay_dep.adjust_money(-pay_dep.account_balance)
	var/med_before_bounce = med.account_balance
	acc1.payday(1, FALSE)
	TEST_ASSERT_EQUAL(med.account_balance, med_before_bounce + NFZ_INSURANCE_STANDARD_COST, "The NFZ premium must be collected even when the paycheck bounces")
	acc1.insurance_tier = NFZ_INSURANCE_NONE
	pay_dep.adjust_money(pay_dep_start - pay_dep.account_balance)

	// Zgon w aktach: bez żywego ciała wypłata wstrzymana, żywy właściciel (np. po klonowaniu) dostaje pensję
	var/datum/data/record/dead_rec = new()
	dead_rec.fields["name"] = acc1.account_holder
	dead_rec.fields["p_stat"] = "*Deceased*"
	GLOB.data_core.general += dead_rec
	var/dead_bal = acc1.account_balance
	TEST_ASSERT(!acc1.payday(1, FALSE), "Payday must skip crew marked *Deceased* in records")
	TEST_ASSERT_EQUAL(acc1.account_balance, dead_bal, "Deceased crew balance must stay unchanged")
	var/mob/living/carbon/human/payee = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	payee.mind_initialize()
	payee.account_id = acc1.account_id
	TEST_ASSERT(!aquila_is_dead_in_medical_records(acc1), "A living owner must win over a stale *Deceased* record")
	GLOB.data_core.general -= dead_rec
	qdel(dead_rec)

	TEST_ASSERT_EQUAL(aquila_species_payday_modifier(acc1), 1.0, "Species modifier must be 1.0 when config flag is FALSE")
	CONFIG_SET(flag/species_payday_modifiers, TRUE)
	payee.set_species(/datum/species/ipc)
	TEST_ASSERT(aquila_species_payday_modifier(acc1) < 1.0, "IPC species modifier should apply when flag is TRUE")
	CONFIG_SET(flag/species_payday_modifiers, old_species_flag)

	// 3. Premie zadaniowe (cooldown + limit MAX_JOB_TASK_BONUS)
	acc1.job_task_bonus_earned = 0
	var/awarded1 = aquila_award_job_task(acc1, "test_heal", 200, "Leczenie testowe")
	TEST_ASSERT_EQUAL(awarded1, 200, "First task bonus should award 200 kr.")
	var/awarded_cd = aquila_award_job_task(acc1, "test_heal", 50, "Cooldown block")
	TEST_ASSERT_EQUAL(awarded_cd, 0, "Cooldown must block immediate duplicate task bonus")
	var/awarded2 = aquila_award_job_task(acc1, "test_heal_2", 250, "Cap check")
	TEST_ASSERT_EQUAL(awarded2, MAX_JOB_TASK_BONUS - 200, "Cap MAX_JOB_TASK_BONUS must limit total cycle bonus")

	// 4. Ubezpieczenie NFZ: składka na Medbay i kolejność w konsoli klonowania
	var/med_before_nfz = med.account_balance
	var/list/nfz_res = aquila_set_nfz_insurance(acc1, NFZ_INSURANCE_PREMIUM)
	TEST_ASSERT(nfz_res["ok"], "NFZ Premium upgrade should succeed")
	TEST_ASSERT_EQUAL(med.account_balance, med_before_nfz + NFZ_INSURANCE_PREMIUM_COST, "NFZ premium must credit ACCOUNT_MED")
	TEST_ASSERT(acc1.aquila_has_nfz_cloning_coverage(), "Premium NFZ should cover cloning cost")
	acc1.insurance_tier = NFZ_INSURANCE_STANDARD
	var/med_before_upgrade = med.account_balance
	var/list/upgrade_res = aquila_set_nfz_insurance(acc1, NFZ_INSURANCE_PREMIUM)
	TEST_ASSERT(upgrade_res["ok"], "NFZ Standard -> Premium upgrade should succeed")
	TEST_ASSERT_EQUAL(med.account_balance, med_before_upgrade + NFZ_INSURANCE_PREMIUM_COST - NFZ_INSURANCE_STANDARD_COST, "An NFZ upgrade must charge only the difference")
	var/list/recs = list(
		list("name" = "Brak", "nfz_priority" = aquila_get_insurance_priority(NFZ_INSURANCE_NONE)),
		list("name" = "Standard", "nfz_priority" = aquila_get_insurance_priority(NFZ_INSURANCE_STANDARD)),
		list("name" = "Premium", "nfz_priority" = aquila_get_insurance_priority(NFZ_INSURANCE_PREMIUM)),
	)
	aquila_sort_cloning_records(recs)
	TEST_ASSERT_EQUAL(recs[1]["name"], "Premium", "Premium NFZ must sort first in cloning queue")
	TEST_ASSERT_EQUAL(recs[2]["name"], "Standard", "Standard NFZ must sort second in cloning queue")
	acc1.insurance_tier = NFZ_INSURANCE_NONE

	// 5. Akcje działów: zakup zasila dział, dywidenda powyżej rezerwy, wykup tylko z budżetu działu
	var/sci_start = sci.account_balance
	aquila_ensure_dept_stocks()
	var/datum/aquila_dept_stock/sci_stock = GLOB.aquila_dept_stocks[ACCOUNT_SCI]
	var/sci_capital_start = sci_stock.capital
	var/effective_before_buy = sci_stock.effective_balance(sci)
	var/list/buy_st = aquila_buy_department_stock(acc1, ACCOUNT_SCI, 5)
	TEST_ASSERT(buy_st["ok"], "Buying 5 SCI stocks failed: [buy_st["error"]]")
	TEST_ASSERT_EQUAL(sci_stock.effective_balance(sci), effective_before_buy, "Money paid for shares must not raise the department valuation")
	if(sci_stock.effective_balance(sci) < AQUILA_STOCK_RESERVE + 2000)
		sci.adjust_money((AQUILA_STOCK_RESERVE + 2000) - sci_stock.effective_balance(sci))
	var/bal_before_div = acc1.account_balance
	var/paid_div = aquila_process_department_stocks(TRUE)
	TEST_ASSERT(paid_div > 0, "Surplus above 3000 kr. must trigger dividend payout")
	TEST_ASSERT(acc1.account_balance > bal_before_div, "Shareholder must receive dividend")
	var/sci_full = sci.account_balance
	sci.adjust_money(-sci_full)
	var/list/sell_broke = aquila_sell_department_stock(acc1, ACCOUNT_SCI, 5)
	TEST_ASSERT(!sell_broke["ok"], "Selling stocks must fail when the department budget cannot cover the buyback")
	sci.adjust_money(sci_full)
	var/list/sell_ok = aquila_sell_department_stock(acc1, ACCOUNT_SCI, 5)
	TEST_ASSERT(sell_ok["ok"], "Selling stocks back failed: [sell_ok["error"]]")
	var/list/dept_buy = aquila_buy_department_stock(sci, ACCOUNT_SCI, 1)
	TEST_ASSERT(!dept_buy["ok"], "Department budget accounts must not buy stocks")

	// Udziały usuniętego konta wracają do puli przy najbliższym przeliczeniu
	var/datum/bank_account/stock_gone = new("Feature Tester Stock", sec_job)
	stock_gone.adjust_money(1000)
	var/gone_key = "[stock_gone.account_id]"
	var/list/gone_buy = aquila_buy_department_stock(stock_gone, ACCOUNT_SCI, 1)
	TEST_ASSERT(gone_buy["ok"], "Temporary account must buy a share: [gone_buy["error"]]")
	qdel(stock_gone)
	aquila_process_department_stocks(TRUE)
	TEST_ASSERT(isnull(sci_stock.holdings[gone_key]), "Shares of a deleted account must return to the pool")
	sci_stock.capital = sci_capital_start
	sci.adjust_money(sci_start - sci.account_balance)

	// 6. Loteria stacyjna: cała cena losu w puli, bez trafienia kumulacja, trafione losy dzielą pulę
	var/old_jackpot_path = GLOB.aquila_jackpot_json_path
	GLOB.aquila_jackpot_json_path = "data/aquila_jackpots_unit_test.json"
	GLOB.aquila_lottery_tickets.Cut()
	GLOB.aquila_lottery_pool = 0
	var/bought_tix = aquila_buy_lottery_tickets(acc2, 2)
	TEST_ASSERT_EQUAL(bought_tix, 2, "Should buy 2 lottery tickets")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, 2 * AQUILA_LOTTERY_TICKET_COST, "Lottery pool must hold the full ticket price")
	TEST_ASSERT_EQUAL(length(aquila_lottery_numbers_for(acc2)), 2, "Each ticket must get a number")
	GLOB.aquila_lottery_tickets[1]["num"] = 7
	GLOB.aquila_lottery_tickets[2]["num"] = 8
	var/acc2_before_miss = acc2.account_balance
	var/list/miss_draw = aquila_process_lottery(TRUE, 9)
	TEST_ASSERT(islist(miss_draw) && !length(miss_draw["winners"]), "A draw without a matching number must have no winner")
	TEST_ASSERT_EQUAL(acc2.account_balance, acc2_before_miss, "A missed draw must not pay anyone")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, 2 * AQUILA_LOTTERY_TICKET_COST, "A missed draw must roll the pool over")
	TEST_ASSERT_EQUAL(aquila_lottery_total_tickets(), 0, "Tickets must reset after a missed draw")

	// Kumulacja przechodzi na następną rundę: zapis i odczyt pliku
	GLOB.aquila_scratchcard_jackpot = 35
	aquila_jackpots_save()
	GLOB.aquila_lottery_pool = 0
	GLOB.aquila_scratchcard_jackpot = 0
	TEST_ASSERT(aquila_jackpots_load(), "Jackpots must load from the saved file")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, 2 * AQUILA_LOTTERY_TICKET_COST, "The lottery jackpot must survive a round restart")
	TEST_ASSERT_EQUAL(GLOB.aquila_scratchcard_jackpot, 35, "The scratchcard jackpot must survive a round restart")
	GLOB.aquila_scratchcard_jackpot = 0

	// Dwa losy z trafionym numerem: każdy bierze połowę kumulacji
	aquila_buy_lottery_tickets(acc2, 2)
	for(var/list/ticket as anything in GLOB.aquila_lottery_tickets)
		ticket["num"] = 12
	var/pool_before_win = GLOB.aquila_lottery_pool
	var/acc2_before_draw = acc2.account_balance
	var/list/draw = aquila_process_lottery(TRUE, 12)
	TEST_ASSERT(islist(draw) && length(draw["winners"]) == 2, "Both matching tickets must win")
	TEST_ASSERT_EQUAL(acc2.account_balance, acc2_before_draw + 2 * FLOOR(pool_before_win / 2, 1), "Matching tickets must split the whole jackpot")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, pool_before_win - 2 * FLOOR(pool_before_win / 2, 1), "Only the division remainder may stay in the pool")
	TEST_ASSERT_EQUAL(aquila_lottery_total_tickets(), 0, "Tickets must reset after draw")
	GLOB.aquila_lottery_pool = 0

	// Konto budżetu działu nie kupi losu i nie traci pieniędzy
	var/sci_before_lottery = sci.account_balance
	TEST_ASSERT_EQUAL(aquila_buy_lottery_tickets(sci, 1), 0, "Department budget account must not buy lottery tickets")
	TEST_ASSERT_EQUAL(sci.account_balance, sci_before_lottery, "Rejected department purchase must not charge the budget")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, 0, "Rejected department purchase must not feed the pool")

	// Konto zwycięzcy zniknęło przed losowaniem: pula przechodzi na następne losowanie
	var/datum/bank_account/gone = new("Feature Tester Gone", sec_job)
	gone.adjust_money(AQUILA_LOTTERY_TICKET_COST)
	TEST_ASSERT_EQUAL(aquila_buy_lottery_tickets(gone, 1), 1, "Temporary account must buy a ticket")
	qdel(gone)
	var/gone_number = GLOB.aquila_lottery_tickets[1]["num"]
	var/list/lost_draw = aquila_process_lottery(TRUE, gone_number)
	TEST_ASSERT(islist(lost_draw) && !length(lost_draw["winners"]), "Draw with a missing winner account must not pay anyone")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, AQUILA_LOTTERY_TICKET_COST, "Pool must carry over when the winner account is gone")
	TEST_ASSERT_EQUAL(aquila_lottery_total_tickets(), 0, "Tickets of the missing account must be cleared")
	GLOB.aquila_lottery_pool = 0

	// 7. Zdrapki: każda zdrapana dokłada do kumulacji, pole kumulacji wypłaca 200 kr. i całą kumulację
	GLOB.aquila_scratchcard_jackpot = 0
	var/obj/item/scratchcard/sc = allocate(/obj/item/scratchcard)
	TEST_ASSERT(!sc.scratched, "Fresh scratchcard must not be scratched")
	sc.forced_roll = 1
	sc.attack_self(payee)
	TEST_ASSERT(sc.scratched, "Scratchcard must mark itself scratched on first use")
	TEST_ASSERT_EQUAL(GLOB.aquila_scratchcard_jackpot, AQUILA_SCRATCHCARD_JACKPOT_SHARE, "A scratched card must feed the jackpot")
	qdel(sc)
	var/obj/item/scratchcard/jackpot_card = allocate(/obj/item/scratchcard)
	jackpot_card.forced_roll = 100
	jackpot_card.attack_self(payee)
	var/expected_jackpot = AQUILA_SCRATCHCARD_JACKPOT_BASE + 2 * AQUILA_SCRATCHCARD_JACKPOT_SHARE
	TEST_ASSERT(jackpot_card.jackpot_won, "Roll 100 must hit the jackpot field")
	TEST_ASSERT_EQUAL(jackpot_card.prize_won, expected_jackpot, "The jackpot field must pay the base prize plus the whole jackpot")
	// Bez karty ID wygrana przychodzi jako holożeton w ręce
	var/obj/item/holochip/jackpot_chip = payee.is_holding_item_of_type(/obj/item/holochip)
	TEST_ASSERT(jackpot_chip && jackpot_chip.credits == expected_jackpot, "The jackpot must be paid out to the scratcher")
	qdel(jackpot_chip)
	TEST_ASSERT_EQUAL(GLOB.aquila_scratchcard_jackpot, 0, "The jackpot must reset after a win")
	qdel(jackpot_card)
	fdel(GLOB.aquila_jackpot_json_path)
	GLOB.aquila_jackpot_json_path = old_jackpot_path

	// 8. Karta w bankomacie służy tylko osobie, która ją włożyła; aplikacja Bank nie pamięta konta bez karty
	var/obj/machinery/personal_atm/atm = allocate(/obj/machinery/personal_atm)
	atm.machine_stat = NONE
	var/obj/item/card/id/atm_card = allocate(/obj/item/card/id)
	atm_card.registered_account = acc2
	payee.put_in_hands(atm_card)
	atm.attackby(atm_card, payee)
	TEST_ASSERT_EQUAL(atm.inserted_card, atm_card, "The ATM must take the inserted card")
	TEST_ASSERT_EQUAL(atm.resolve_account(payee), acc2, "The person who inserted the card must use its account")
	var/mob/living/carbon/human/stranger = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	TEST_ASSERT(atm.resolve_account(stranger) != acc2, "A card left in the ATM must not serve someone else")
	var/datum/computer_file/program/bank/bank_app = new
	TEST_ASSERT_EQUAL(bank_app.resolve_account(payee), acc1, "The bank app must use the user's own account")
	TEST_ASSERT(isnull(bank_app.resolve_account(stranger)), "The bank app must not remember the previous user's account")
	qdel(bank_app)
	atm.eject_card()
	qdel(atm_card)

	payee.account_id = null
	qdel(acc1)
	qdel(acc2)

/// Żetony Syndykatu: stroje drużyn Syndykatu je dają, a czarny rynek przyjmuje je zamiast kredytów
/datum/unit_test/aquila_syndicate_tokens

/datum/unit_test/aquila_syndicate_tokens/Run()
	// Drużyna Syndykatu (wspólny strój) i załoga Syndykatu w PvP (strój bez ..() w post_equip)
	for(var/outfit_type in list(/datum/outfit/syndicate/no_crystals, /datum/outfit/syndicate/no_crystals/syndi_crew))
		var/mob/living/carbon/human/agent = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
		agent.equipOutfit(outfit_type)
		var/tokens = 0
		for(var/obj/item/stack/syndicate_tokens/stack in agent.GetAllContents())
			tokens += stack.amount
		TEST_ASSERT(tokens > 0, "[outfit_type] must give Syndicate tokens")

	// Czarny rynek: żetony włożone do uplinku płacą za zakup bez konta bankowego
	var/mob/living/carbon/human/buyer = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/obj/item/market_uplink/uplink = allocate(/obj/item/market_uplink)
	var/obj/item/stack/syndicate_tokens/stack = allocate(/obj/item/stack/syndicate_tokens, run_loc_floor_bottom_left, 50)
	uplink.attackby(stack, buyer)
	TEST_ASSERT_EQUAL(uplink.syndicate_tokens, 50, "Uplink must hold the inserted tokens")

	var/datum/market/market = new
	market.shipping = list(SHIPPING_METHOD_LAUNCH = 0)
	var/datum/market_item/aquila_token_test/item = new
	market.add_item(item)
	var/rate = aquila_get_currency_rate(CURRENCY_SYNDICATE)
	var/expected_cost = CEILING(item.price / rate, 1)
	TEST_ASSERT(market.purchase(item.identifier, item.category, SHIPPING_METHOD_LAUNCH, uplink, buyer), "Purchase paid with tokens must succeed without a bank account")
	TEST_ASSERT_EQUAL(uplink.syndicate_tokens, 50 - expected_cost, "Purchase must take price / rate tokens, rounded up")

	uplink.syndicate_tokens = 1
	TEST_ASSERT(!market.purchase(item.identifier, item.category, SHIPPING_METHOD_LAUNCH, uplink, buyer), "Purchase without enough tokens and without an account must fail")
	TEST_ASSERT_EQUAL(uplink.syndicate_tokens, 1, "A failed purchase must not take tokens")

	// Płatność żetonami wyłączona: bez konta zakup się nie udaje, a żetony zostają
	uplink.syndicate_tokens = 50
	uplink.pay_with_tokens = FALSE
	TEST_ASSERT(!market.purchase(item.identifier, item.category, SHIPPING_METHOD_LAUNCH, uplink, buyer), "With token payment off and no account the purchase must fail")
	TEST_ASSERT_EQUAL(uplink.syndicate_tokens, 50, "With token payment off the tokens must stay in the uplink")
	uplink.syndicate_tokens = 0

	// Uplink zniszczony poza mapą nie tworzy żetonów w nullspace
	var/obj/item/market_uplink/lost_uplink = new(null)
	lost_uplink.syndicate_tokens = 5
	qdel(lost_uplink)
	TEST_ASSERT_EQUAL(lost_uplink.syndicate_tokens, 0, "Destroying an uplink outside the map must clear its tokens")
	qdel(item)
	qdel(market)

/// Przedmiot testowy czarnego rynku: kupno nic nie wysyła, nie trafia do prawdziwych rynków
/datum/market_item/aquila_token_test
	name = "testowy towar"
	category = "Test"
	markets = list()
	price = 95
	stock = 5
	abstract_path = /datum/market_item/aquila_token_test

/datum/market_item/aquila_token_test/buy(obj/item/market_uplink/uplink, mob/buyer, shipping_method)
	return TRUE

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
