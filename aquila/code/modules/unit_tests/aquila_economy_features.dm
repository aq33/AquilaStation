// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Test 2: Waluty (anty-arbitraż), Holopay, modyfikatory wypłat, zadania, NFZ, akcje działów, loteria, zdrapki i Cargoshop P2P
/datum/unit_test/aquila_economy_features

/datum/unit_test/aquila_economy_features/Run()
	var/datum/bank_account/centcom = SSeconomy.get_dep_account(ACCOUNT_CENTCOM)
	var/datum/bank_account/med = SSeconomy.get_dep_account(ACCOUNT_MED)
	var/datum/bank_account/car = SSeconomy.get_dep_account(ACCOUNT_CAR)
	var/datum/bank_account/sci = SSeconomy.get_dep_account(ACCOUNT_SCI)
	var/datum/bank_account/lottery_acc = SSeconomy.get_dep_account(ACCOUNT_LOTTERY)
	TEST_ASSERT(istype(centcom) && istype(med) && istype(car) && istype(sci) && istype(lottery_acc), "Missing core department accounts")

	var/datum/job/sec_job = SSjob.GetJob(JOB_NAME_SECURITYOFFICER) || SSjob.GetJob(JOB_NAME_ASSISTANT)
	var/datum/bank_account/acc1 = new("Feature Tester 1", sec_job)
	var/datum/bank_account/acc2 = new("Feature Tester 2", sec_job)
	var/datum/bank_account/acc3 = new("Feature Referrer", sec_job)
	acc1.owner_ckey = "test_feat_1"
	acc2.owner_ckey = "test_feat_2"
	acc3.owner_ckey = "test_feat_3"
	aquila_centcom_payout(acc1, 2000, "Feature test seed 1")
	aquila_centcom_payout(acc2, 2000, "Feature test seed 2")

	// 1. Wielowalutowość + anty-arbitraż (FLOOR + 5% prowizji CentCom)
	var/centcom_before_ex = centcom.account_balance
	var/list/buy_fx = aquila_exchange_currency(acc1, CURRENCY_NT, CURRENCY_SYNDICATE, 100)
	TEST_ASSERT(buy_fx["ok"], "NT -> Syndicate exchange failed: [buy_fx["error"]]")
	var/tokens_got = buy_fx["received"]
	TEST_ASSERT(tokens_got > 0, "Should receive >0 Syndicate tokens")
	var/list/sell_fx = aquila_exchange_currency(acc1, CURRENCY_SYNDICATE, CURRENCY_NT, tokens_got)
	TEST_ASSERT(sell_fx["ok"], "Syndicate -> NT exchange failed: [sell_fx["error"]]")
	TEST_ASSERT(sell_fx["received"] < buy_fx["spent"], "Roundtrip currency exchange must be strictly lossy (anti-arbitrage)")
	TEST_ASSERT(centcom.account_balance > centcom_before_ex, "CentCom must collect spread/fees from roundtrip exchange")

	// Fizyczne żetony + eksporty Cargo
	var/obj/item/stack/syndicate_tokens/phys_tok = new(get_turf(locate(1, 1, 1)), 5)
	var/datum/export/syndicate_tokens/ex_syn = new()
	TEST_ASSERT_EQUAL(ex_syn.get_cost(phys_tok), 5 * aquila_get_currency_rate(CURRENCY_SYNDICATE), "Syndicate token export cost mismatch")
	qdel(ex_syn)
	qdel(phys_tok)

	// 2. Holopay bez wyjmowania ID z tabletu / slotu
	var/mob/living/carbon/human/holo_user = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	holo_user.mind_initialize()
	holo_user.account_id = acc1.account_id
	var/obj/item/clothing/under/color/grey/jumpsuit = allocate(/obj/item/clothing/under/color/grey)
	TEST_ASSERT(holo_user.equip_to_slot_if_possible(jumpsuit, ITEM_SLOT_ICLOTHING), "Could not put on jumpsuit")
	var/obj/item/card/id/card = allocate(/obj/item/card/id)
	card.registered_account = acc1
	TEST_ASSERT(holo_user.equip_to_slot_if_possible(card, ITEM_SLOT_ID), "Could not equip ID card")
	TEST_ASSERT(holo_user.aquila_get_holopay_account() == acc1, "Holopay should resolve worn ID account")

	// 3. Modyfikatory wypłat: zgon w rejestrze medycznym, więźniowie w brygu, Związek +20%, flaga gatunkowa
	var/datum/data/record/dead_rec = new()
	dead_rec.fields["name"] = acc1.account_holder
	dead_rec.fields["p_stat"] = "*Deceased*"
	GLOB.data_core.general += dead_rec
	var/dead_bal = acc1.total_credits()
	TEST_ASSERT(!acc1.payday(1, FALSE), "Payday must skip crew marked *Deceased* in records")
	TEST_ASSERT_EQUAL(acc1.total_credits(), dead_bal, "Deceased crew balance must stay unchanged")
	GLOB.data_core.general -= dead_rec
	qdel(dead_rec)

	// Związek zawodowy (+20%) i więźniowie w brygu (Security)
	var/list/u_res = aquila_join_union(acc1)
	TEST_ASSERT(u_res["ok"], "Union join should succeed")
	TEST_ASSERT(acc1.union_member, "union_member should be TRUE")
	var/obj/machinery/door_timer/brig_timer = allocate(/obj/machinery/door_timer)
	brig_timer.timing = TRUE
	var/sec_pay = acc1.aquila_compute_payday(100, 1)
	TEST_ASSERT(sec_pay >= 120 + BRIG_PRISONER_SECURITY_BONUS, "Payday should include +20% union and active brig bonus")
	qdel(brig_timer)

	// Opcjonalna flaga modyfikatora gatunkowego
	var/old_species_flag = CONFIG_GET(flag/species_payday_modifiers)
	CONFIG_SET(flag/species_payday_modifiers, FALSE)
	TEST_ASSERT_EQUAL(aquila_species_payday_modifier(acc1), 1.0, "Species modifier must be 1.0 when config flag is FALSE")
	CONFIG_SET(flag/species_payday_modifiers, TRUE)
	holo_user.set_species(/datum/species/ipc)
	TEST_ASSERT(aquila_species_payday_modifier(acc1) < 1.0, "IPC species modifier should apply when flag is TRUE")
	CONFIG_SET(flag/species_payday_modifiers, old_species_flag)

	// 4. Premie zadaniowe (cooldown + limit MAX_JOB_TASK_BONUS)
	acc1.job_task_bonus_earned = 0
	var/awarded1 = aquila_award_job_task(acc1, "test_heal", 200, "Leczenie testowe")
	TEST_ASSERT_EQUAL(awarded1, 200, "First task bonus should award 200 kr.")
	var/awarded_cd = aquila_award_job_task(acc1, "test_heal", 50, "Cooldown block")
	TEST_ASSERT_EQUAL(awarded_cd, 0, "Cooldown must block immediate duplicate task bonus")
	var/awarded2 = aquila_award_job_task(acc1, "test_heal_2", 250, "Cap check")
	TEST_ASSERT_EQUAL(awarded2, MAX_JOB_TASK_BONUS - 200, "Cap MAX_JOB_TASK_BONUS must limit total cycle bonus")

	// 5. Ubezpieczenie NFZ (oddzielne od perks.dm): składka na Medbay, priorytet i klonowanie full_ancap
	var/med_before_nfz = med.account_balance
	var/list/nfz_res = aquila_set_nfz_insurance(acc1, NFZ_INSURANCE_PREMIUM)
	TEST_ASSERT(nfz_res["ok"], "NFZ Premium upgrade should succeed")
	TEST_ASSERT_EQUAL(med.account_balance, med_before_nfz + NFZ_INSURANCE_PREMIUM_COST, "NFZ premium must credit ACCOUNT_MED")
	TEST_ASSERT(acc1.aquila_has_nfz_cloning_coverage(), "Premium NFZ should cover cloning cost")
	aquila_set_nfz_insurance(acc2, NFZ_INSURANCE_STANDARD)
	var/list/recs = list(
		list("name" = "Brak", "nfz_priority" = aquila_get_insurance_priority(NFZ_INSURANCE_NONE)),
		list("name" = "Standard", "nfz_priority" = aquila_get_insurance_priority(NFZ_INSURANCE_STANDARD)),
		list("name" = "Premium", "nfz_priority" = aquila_get_insurance_priority(NFZ_INSURANCE_PREMIUM)),
	)
	aquila_sort_cloning_records(recs)
	TEST_ASSERT_EQUAL(recs[1]["name"], "Premium", "Premium NFZ must sort first in cloning queue")
	TEST_ASSERT_EQUAL(recs[2]["name"], "Standard", "Standard NFZ must sort second in cloning queue")
	// Zdejmij NFZ przed dalszą częścią
	acc1.insurance_tier = NFZ_INSURANCE_NONE
	acc2.insurance_tier = NFZ_INSURANCE_NONE

	// 6. Akcje działów: zakup zasila dział, dywidenda wypłacana tylko powyżej rezerwy 3 000 kr. (zamknięty obieg)
	var/list/buy_st = aquila_buy_department_stock(acc1, ACCOUNT_SCI, 5)
	TEST_ASSERT(buy_st["ok"], "Buying 5 SCI stocks failed")
	if(sci.account_balance < AQUILA_STOCK_RESERVE + 2000)
		aquila_centcom_payout(sci, (AQUILA_STOCK_RESERVE + 2000) - sci.account_balance, "Test stock surplus seed")
	var/bal_before_div = acc1.total_credits()
	var/audit_before_div = aquila_audit_exact_signature()
	var/paid_div = aquila_process_department_stocks(TRUE)
	TEST_ASSERT(paid_div > 0, "Surplus above 3000 kr. must trigger dividend payout")
	TEST_ASSERT(acc1.total_credits() > bal_before_div, "Shareholder must receive dividend")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), audit_before_div, "Dividend distribution must keep closed-loop total constant")
	// Zwrot testowych akcji
	aquila_sell_department_stock(acc1, ACCOUNT_SCI, 5)

	// 7. Loteria stacyjna (84% pula / 16% CentCom + losowanie)
	GLOB.aquila_lottery_tickets.Cut()
	var/bought_tix = aquila_buy_lottery_tickets(acc1, 2)
	TEST_ASSERT_EQUAL(bought_tix, 2, "Should buy 2 lottery tickets")
	TEST_ASSERT(lottery_acc.account_balance >= 42, "Lottery pool must hold 84% of ticket revenue")
	var/list/draw = aquila_process_lottery(TRUE)
	TEST_ASSERT(islist(draw) && draw["winner"] == acc1, "Guaranteed single-buyer lottery must pay winner")
	TEST_ASSERT_EQUAL(aquila_lottery_total_tickets(), 0, "Tickets must reset after draw")

	// 8. Zdrapki
	var/obj/item/scratchcard/sc = allocate(/obj/item/scratchcard)
	TEST_ASSERT(!sc.scratched, "Fresh scratchcard must not be scratched")
	sc.attack_self(holo_user)
	TEST_ASSERT(sc.scratched, "Scratchcard must mark itself scratched on first use")
	qdel(sc)

	// 9. Cargoshop P2P: podział 85/10/5 z kodem polecającym oraz ochrona przed samopoleceniem
	var/obj/item/paper/item_p2p = allocate(/obj/item/paper)
	var/list/l_res = aquila_cargoshop_create_listing(item_p2p, 100, acc1)
	TEST_ASSERT(l_res["ok"], "Cargoshop listing creation failed")
	var/datum/cargoshop_listing/listing = l_res["listing"]
	var/acc1_pre = acc1.total_credits()
	var/car_pre = car.account_balance
	var/acc3_pre = acc3.total_credits()
	// Samopolecenie (acc2 jako kupujący podaje własny ID lub ckey): odrzucone -> Cargo bierze pełne 15 kr.
	var/obj/item/paper/item_selfref = allocate(/obj/item/paper)
	var/list/l_res2 = aquila_cargoshop_create_listing(item_selfref, 100, acc1)
	var/datum/cargoshop_listing/listing2 = l_res2["listing"]
	var/list/b_self = aquila_cargoshop_buy_listing(listing2.id, acc2, "test_feat_2", 0, "[acc2.account_id]")
	TEST_ASSERT(b_self["ok"], "Cargoshop buy with ignored self-referral should succeed")
	TEST_ASSERT_EQUAL(acc1.total_credits() - acc1_pre, 85, "Seller must earn 85% (85 kr.)")
	TEST_ASSERT_EQUAL(car.account_balance - car_pre, 15, "Self-referral must grant full 15% fee to Cargo")
	// Prawidłowe polecenie przez zewnętrznego pracownika acc3 -> 85 / 10 / 5
	acc1_pre = acc1.total_credits()
	car_pre = car.account_balance
	var/list/b_ref = aquila_cargoshop_buy_listing(listing.id, acc2, "test_feat_2", 0, "[acc3.account_id]")
	TEST_ASSERT(b_ref["ok"], "Cargoshop buy with valid external referral failed")
	TEST_ASSERT_EQUAL(acc1.total_credits() - acc1_pre, 85, "Seller earns 85 kr.")
	TEST_ASSERT_EQUAL(car.account_balance - car_pre, 10, "Cargo earns 10 kr. when valid referral used")
	TEST_ASSERT_EQUAL(acc3.total_credits() - acc3_pre, 5, "External referrer earns 5 kr. (5%)")

	// Sprzątanie
	QDEL_LIST(GLOB.aquila_cargoshop_pending_pickups["[acc2.account_id]"])
	GLOB.aquila_cargoshop_pending_pickups -= "[acc2.account_id]"
	holo_user.account_id = null
	aquila_centcom_collect(acc1, acc1.account_balance, "Cleanup acc1")
	aquila_centcom_collect(acc2, acc2.account_balance, "Cleanup acc2")
	aquila_centcom_collect(acc3, acc3.account_balance, "Cleanup acc3")
	qdel(acc1)
	qdel(acc2)
	qdel(acc3)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
