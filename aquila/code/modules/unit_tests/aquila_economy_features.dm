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

	var/mob/living/carbon/human/payee = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	payee.mind_initialize()
	payee.account_id = acc1.account_id

	// 2. Modyfikatory wypłat: zgon w rejestrze medycznym, więźniowie w brygu, Związek +20%, flaga gatunkowa
	var/datum/data/record/dead_rec = new()
	dead_rec.fields["name"] = acc1.account_holder
	dead_rec.fields["p_stat"] = "*Deceased*"
	GLOB.data_core.general += dead_rec
	var/dead_bal = acc1.account_balance
	TEST_ASSERT(!acc1.payday(1, FALSE), "Payday must skip crew marked *Deceased* in records")
	TEST_ASSERT_EQUAL(acc1.account_balance, dead_bal, "Deceased crew balance must stay unchanged")
	GLOB.data_core.general -= dead_rec
	qdel(dead_rec)

	var/list/u_res = aquila_join_union(acc1)
	TEST_ASSERT(u_res["ok"], "Union join should succeed")
	TEST_ASSERT(acc1.union_member, "union_member should be TRUE")
	var/obj/machinery/door_timer/brig_timer = allocate(/obj/machinery/door_timer)
	brig_timer.timing = TRUE
	var/sec_pay = acc1.aquila_compute_payday(100, 1)
	TEST_ASSERT(sec_pay >= 120 + BRIG_PRISONER_SECURITY_BONUS, "Payday should include +20% union and active brig bonus")
	qdel(brig_timer)

	var/old_species_flag = CONFIG_GET(flag/species_payday_modifiers)
	CONFIG_SET(flag/species_payday_modifiers, FALSE)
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
	var/list/buy_st = aquila_buy_department_stock(acc1, ACCOUNT_SCI, 5)
	TEST_ASSERT(buy_st["ok"], "Buying 5 SCI stocks failed: [buy_st["error"]]")
	if(sci.account_balance < AQUILA_STOCK_RESERVE + 2000)
		sci.adjust_money((AQUILA_STOCK_RESERVE + 2000) - sci.account_balance)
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
	sci.adjust_money(sci_start - sci.account_balance)

	// 6. Loteria stacyjna: cała cena losu w puli, zwycięzca bierze pulę
	GLOB.aquila_lottery_tickets.Cut()
	GLOB.aquila_lottery_pool = 0
	var/bought_tix = aquila_buy_lottery_tickets(acc2, 2)
	TEST_ASSERT_EQUAL(bought_tix, 2, "Should buy 2 lottery tickets")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, 2 * AQUILA_LOTTERY_TICKET_COST, "Lottery pool must hold the full ticket price")
	var/acc2_before_draw = acc2.account_balance
	var/list/draw = aquila_process_lottery(TRUE)
	TEST_ASSERT(islist(draw) && draw["winner"] == acc2, "Guaranteed single-buyer lottery must pay winner")
	TEST_ASSERT_EQUAL(acc2.account_balance, acc2_before_draw + 2 * AQUILA_LOTTERY_TICKET_COST, "Winner must receive the whole pool")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, 0, "Pool must be empty after the draw")
	TEST_ASSERT_EQUAL(aquila_lottery_total_tickets(), 0, "Tickets must reset after draw")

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
	var/list/lost_draw = aquila_process_lottery(TRUE)
	TEST_ASSERT(isnull(lost_draw), "Draw with a missing winner account must not pay anyone")
	TEST_ASSERT_EQUAL(GLOB.aquila_lottery_pool, AQUILA_LOTTERY_TICKET_COST, "Pool must carry over when the winner account is gone")
	TEST_ASSERT_EQUAL(aquila_lottery_total_tickets(), 0, "Tickets of the missing account must be cleared")
	GLOB.aquila_lottery_pool = 0

	// 7. Zdrapki
	var/obj/item/scratchcard/sc = allocate(/obj/item/scratchcard)
	TEST_ASSERT(!sc.scratched, "Fresh scratchcard must not be scratched")
	sc.attack_self(payee)
	TEST_ASSERT(sc.scratched, "Scratchcard must mark itself scratched on first use")
	qdel(sc)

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
