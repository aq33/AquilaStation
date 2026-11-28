// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Test 1: Zamknięty obieg kredytów ("Perfect Credit Transfer"), dziennik transakcji, portfel NtOS, CardPay i bugfix ACCOUNT_SYN
/datum/unit_test/aquila_economy_ledger

/datum/unit_test/aquila_economy_ledger/Run()
	var/datum/bank_account/centcom = SSeconomy.get_dep_account(ACCOUNT_CENTCOM)
	var/datum/bank_account/syn = SSeconomy.get_dep_account(ACCOUNT_SYN)
	var/datum/bank_account/mun = SSeconomy.get_dep_account(ACCOUNT_MUN)
	TEST_ASSERT(istype(centcom), "ACCOUNT_CENTCOM must exist in SSeconomy")
	TEST_ASSERT(istype(syn), "ACCOUNT_SYN must exist in SSeconomy")
	TEST_ASSERT(istype(mun), "ACCOUNT_MUN must exist in SSeconomy")

	// Sprawdź poprawkę buga z ACCOUNT_MUN vs ACCOUNT_SYN w distribute_funds()
	var/before_total = aquila_audit_exact_signature()
	var/syn_before = syn.account_balance
	var/mun_before = mun.account_balance
	SSeconomy.distribute_funds(14000)
	TEST_ASSERT(syn.account_balance > syn_before, "distribute_funds should credit ACCOUNT_SYN (bugfix)")
	TEST_ASSERT(mun.account_balance == mun_before + 2000, "ACCOUNT_MUN should only receive munitions share once")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), before_total, "distribute_funds must preserve total credits in closed loop")

	// Utwórz dwa konta graczy do testów przelewów, wypłat i portfela
	var/datum/job/assistant_job = SSjob.GetJob(JOB_NAME_ASSISTANT)
	var/datum/bank_account/alice = new("Test Alice", assistant_job)
	var/datum/bank_account/bob = new("Test Bob", assistant_job)
	alice._adjust_money(500)
	centcom._adjust_money(-500)
	var/total_after_fund = aquila_audit_exact_signature()
	TEST_ASSERT_EQUAL(total_after_fund, before_total, "Test funding from CentCom must conserve total money")

	// Ochrona przed ujemnymi kwotami, NaN oraz pustym nadawcą
	TEST_ASSERT(!bob.transfer_money(alice, -50, "Exploit"), "Negative transfer must fail")
	TEST_ASSERT(!bob.transfer_money(null, 50, "Null from"), "Null sender transfer must fail")
	var/nan_val = text2num("nan")
	if(!isnull(nan_val) && nan_val != nan_val)
		TEST_ASSERT(!bob.transfer_money(alice, nan_val, "NaN test"), "NaN transfer must fail")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_after_fund, "Rejected transfers must not alter total money")

	// Przelew P2P z logowaniem w dzienniku transakcji
	var/tx_before = length(alice.transaction_log)
	TEST_ASSERT(bob.transfer_money(alice, 120, "Testowy przelew P2P"), "Valid P2P transfer should succeed")
	TEST_ASSERT_EQUAL(alice.account_balance, 380, "Alice balance after 120 kr. transfer")
	TEST_ASSERT_EQUAL(bob.account_balance, 120, "Bob balance after 120 kr. transfer")
	TEST_ASSERT(length(alice.transaction_log) > tx_before, "Sender transaction_log must record transfer")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_after_fund, "P2P transfer must conserve total credits")

	// Portfel NtOS i atomowa płatność Holopay (portfel + konto)
	alice.aquila_set_wallet_split(25)
	TEST_ASSERT(alice.transfer_to_wallet(80), "Moving 80 kr. to wallet should succeed")
	TEST_ASSERT_EQUAL(alice.account_balance, 300, "Bank balance after moving 80 kr. to wallet")
	TEST_ASSERT_EQUAL(alice.wallet_balance, 80, "Wallet balance should be 80 kr.")
	TEST_ASSERT_EQUAL(alice.total_credits(), 380, "Combined total_credits must equal 380 kr.")
	TEST_ASSERT(alice.aquila_pay_to(bob, 100, "Holopay mixed payment", prefer_wallet = TRUE), "aquila_pay_to should draw 80 from wallet + 20 from bank")
	TEST_ASSERT_EQUAL(alice.wallet_balance, 0, "Wallet should be emptied first")
	TEST_ASSERT_EQUAL(alice.account_balance, 280, "Remaining 20 kr. should come from main account")
	TEST_ASSERT_EQUAL(bob.account_balance, 220, "Bob should receive full 100 kr.")
	TEST_ASSERT(!alice.aquila_pay_to(bob, 99999, "Overdraft"), "Overdraft aquila_pay_to must fail atomically")
	TEST_ASSERT_EQUAL(alice.total_credits(), 280, "Failed aquila_pay_to must not deduct partial funds")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_after_fund, "Wallet + Holopay must conserve total credits")

	// Terminal CardPay: holocena, płatność i jednorazowy zwrot
	var/mob/living/carbon/human/merchant_mob = allocate(/mob/living/carbon/human)
	merchant_mob.mind_initialize()
	merchant_mob.account_id = bob.account_id
	bob.owner_ckey = "test_bob_ckey"
	var/obj/item/cardpay_terminal/term = allocate(/obj/item/cardpay_terminal)
	term.merchant_account = bob
	term.price = 40
	term.product_label = "Kawa"
	term.update_holoprice()
	TEST_ASSERT(findtext(term.maptext, "40 kr."), "CardPay maptext must display holoprice")
	TEST_ASSERT(term.process_account_payment(alice, merchant_mob), "CardPay payment should succeed")
	TEST_ASSERT_EQUAL(alice.account_balance, 240, "Alice paid 40 kr.")
	TEST_ASSERT_EQUAL(bob.account_balance, 260, "Bob received 40 kr.")
	TEST_ASSERT(term.refund_last_transaction(merchant_mob), "Merchant refund of last tx should succeed")
	TEST_ASSERT_EQUAL(alice.account_balance, 280, "Alice refunded 40 kr.")
	TEST_ASSERT_EQUAL(bob.account_balance, 220, "Bob balance reverted after refund")
	TEST_ASSERT(!term.refund_last_transaction(merchant_mob), "Second refund of same tx must be rejected")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_after_fund, "CardPay + refund must conserve total credits")

	// Podział pensji przy payday()
	var/before_payday_alice = alice.total_credits()
	alice.paycheck_amount = 100
	TEST_ASSERT(alice.payday(1, FALSE), "Payday should succeed")
	TEST_ASSERT_EQUAL(alice.total_credits(), before_payday_alice + 100, "Total credits increase by exact 100 kr.")
	TEST_ASSERT_EQUAL(alice.wallet_balance, 25, "25% wallet_split_pct sends 25 kr. into NtOS wallet")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_after_fund, "Payday + wallet split must conserve total credits")

	// Sprzątanie kont testowych (zwrot środków do CentCom, aby kolejne testy miały czyste konto)
	aquila_centcom_collect(alice, alice.account_balance, "Cleanup")
	alice.transfer_from_wallet(alice.wallet_balance)
	aquila_centcom_collect(alice, alice.account_balance, "Cleanup wallet")
	aquila_centcom_collect(bob, bob.account_balance, "Cleanup bob")
	qdel(alice)
	qdel(bob)
	qdel(term)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
