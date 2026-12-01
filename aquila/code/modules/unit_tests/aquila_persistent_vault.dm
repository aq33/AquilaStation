// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Test 3: Persystentny sejf CentCom per ckey (limit 50k kr, limit rundy 3k kr, biała lista, 10 slotów, lock)
/datum/unit_test/aquila_persistent_vault

/datum/unit_test/aquila_persistent_vault/Run()
	var/old_path = GLOB.aquila_vault_json_path
	var/test_path = "data/unit_test_aquila_vault.json"
	fdel(test_path)
	fdel("[test_path].bak")
	GLOB.aquila_vault_json_path = test_path
	GLOB.aquila_vault_test_force_json = TRUE

	var/test_ckey = "vault_unit_tester"
	GLOB.aquila_vault_round_withdrawn -= test_ckey
	GLOB.aquila_vault_locks -= test_ckey

	var/datum/bank_account/acc = new("Vault Tester", SSjob.GetJob(JOB_NAME_ASSISTANT))
	acc.adjust_money(60000)
	var/start_balance = acc.account_balance

	// 1. Depozyt waluty + limit 50 000 kr.
	var/list/dep1 = aquila_vault_deposit_credits(test_ckey, acc, 30000)
	TEST_ASSERT(dep1["ok"], "Depositing 30 000 kr. to vault failed: [dep1["error"]]")
	TEST_ASSERT_EQUAL(dep1["credits"], 30000, "Vault balance must be 30 000 kr.")
	TEST_ASSERT_EQUAL(acc.account_balance, start_balance - 30000, "Deposit must take 30 000 kr. from the bank account")

	var/list/dep_over = aquila_vault_deposit_credits(test_ckey, acc, 25000)
	TEST_ASSERT(!dep_over["ok"], "Depositing past 50 000 kr. vault limit must be rejected")

	// 2. Wypłata waluty + limit rundowy 3 000 kr.
	var/list/w1 = aquila_vault_withdraw_credits(test_ckey, acc, 2000)
	TEST_ASSERT(w1["ok"], "Withdrawing 2 000 kr. failed: [w1["error"]]")
	TEST_ASSERT_EQUAL(aquila_vault_remaining_round_withdraw(test_ckey), 1000, "Remaining round withdraw limit must drop to 1 000 kr.")
	TEST_ASSERT_EQUAL(acc.account_balance, start_balance - 28000, "Withdraw must put 2 000 kr. back on the bank account")

	var/list/w_over = aquila_vault_withdraw_credits(test_ckey, acc, 1500)
	TEST_ASSERT(!w_over["ok"], "Withdrawing past 3 000 kr. round limit must be rejected")

	// 3. Blokada współbieżności per ckey
	GLOB.aquila_vault_locks[test_ckey] = TRUE
	var/list/locked_res = aquila_vault_withdraw_credits(test_ckey, acc, 100)
	TEST_ASSERT(!locked_res["ok"], "Locked ckey must reject concurrent vault operation")
	GLOB.aquila_vault_locks -= test_ckey

	// 3a. Obniżony limit pojemności nie przycina zapisanego salda, a wypłata dalej działa
	var/old_cap = CONFIG_GET(number/vault_max_credits)
	CONFIG_SET(number/vault_max_credits, 10000)
	var/list/capped_state = aquila_vault_load_state(test_ckey)
	var/list/capped_w = aquila_vault_withdraw_credits(test_ckey, acc, 500)
	var/list/capped_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
	CONFIG_SET(number/vault_max_credits, old_cap)
	TEST_ASSERT_EQUAL(capped_state["credits"], 28000, "Lowering vault_max_credits must not cut the stored balance")
	TEST_ASSERT(capped_w["ok"], "Withdrawing from a vault above the new cap must work: [capped_w["error"]]")
	TEST_ASSERT_EQUAL(capped_w["credits"], 27500, "Withdraw above the new cap must keep the rest of the balance")
	TEST_ASSERT(!capped_dep["ok"], "Deposit into a vault above the cap must be rejected")
	var/list/back_dep = aquila_vault_deposit_credits(test_ckey, acc, 500)
	TEST_ASSERT(back_dep["ok"], "Re-depositing 500 kr. failed: [back_dep["error"]]")

	// 4. Biała i czarna lista przedmiotów
	var/obj/item/toy/plush/carpplushie/dehy_carp/plush = allocate(/obj/item/toy/plush/carpplushie/dehy_carp)
	var/obj/item/clothing/head/bandana/hat = allocate(/obj/item/clothing/head/bandana)
	var/obj/item/gun/energy/chrono_gun/gun = allocate(/obj/item/gun/energy/chrono_gun)
	var/obj/item/card/id/id_card = allocate(/obj/item/card/id)
	var/obj/item/clothing/head/helmet/riot/armor_helm = allocate(/obj/item/clothing/head/helmet/riot)
	var/obj/item/reagent_containers/food/drinks/flask/full_flask = allocate(/obj/item/reagent_containers/food/drinks/flask)
	full_flask.reagents.add_reagent(/datum/reagent/water, 10)
	var/obj/item/clothing/head/bandana/nodrop_hat = allocate(/obj/item/clothing/head/bandana)
	ADD_TRAIT(nodrop_hat, TRAIT_NODROP, "unit_test")

	TEST_ASSERT(aquila_vault_is_item_allowed(plush), "Plush toy must pass vault whitelist")
	TEST_ASSERT(aquila_vault_is_item_allowed(hat), "Cosmetic hat must pass vault whitelist")
	TEST_ASSERT(!aquila_vault_is_item_allowed(gun), "Weapons must be rejected by vault whitelist")
	TEST_ASSERT(!aquila_vault_is_item_allowed(id_card), "ID cards must be rejected by vault whitelist")
	TEST_ASSERT(!aquila_vault_is_item_allowed(armor_helm), "Combat helmets must be rejected by vault whitelist")
	TEST_ASSERT(!aquila_vault_is_item_allowed(full_flask), "Flask containing reagents must be rejected")
	TEST_ASSERT(!aquila_vault_is_item_allowed(nodrop_hat), "NODROP items must be rejected")

	// Typ, który rodzi się z odczynnikami (piersiówka detektywa), nie wchodzi do sejfu, bo nie dałoby się go odebrać
	var/obj/item/reagent_containers/food/drinks/flask/det/det_flask = allocate(/obj/item/reagent_containers/food/drinks/flask/det)
	det_flask.reagents.clear_reagents()
	TEST_ASSERT(aquila_vault_is_item_allowed(det_flask), "Emptied detective flask must pass the whitelist itself")
	var/list/det_dep = aquila_vault_deposit_item(test_ckey, det_flask)
	TEST_ASSERT(!det_dep["ok"], "Item type that spawns with reagents must be rejected at deposit")
	TEST_ASSERT(!QDELETED(det_flask), "Rejected item must stay in the world")

	// Depozyt, odczyt po restarcie i odbiór
	var/list/it_dep = aquila_vault_deposit_item(test_ckey, plush)
	TEST_ASSERT(it_dep["ok"], "Allowed plush deposit failed: [it_dep["error"]]")
	var/list/loaded = aquila_vault_load_state(test_ckey)
	TEST_ASSERT_EQUAL(loaded["credits"], 28000, "Reloaded credits mismatch")
	TEST_ASSERT_EQUAL(length(loaded["items"]), 1, "Reloaded item count must be 1")

	var/slot_id = loaded["items"][1]["slot_id"]
	var/list/it_w = aquila_vault_withdraw_item(test_ckey, slot_id, get_turf(locate(1, 1, 1)))
	TEST_ASSERT(it_w["ok"], "Item withdrawal failed: [it_w["error"]]")
	TEST_ASSERT(istype(it_w["item"], /obj/item/toy/plush/carpplushie/dehy_carp), "Withdrawn item type mismatch")
	qdel(it_w["item"])

	// Limit 10 slotów
	for(var/i in 1 to AQUILA_VAULT_MAX_SLOTS)
		var/obj/item/clothing/head/bandana/b = new(get_turf(locate(1, 1, 1)))
		var/list/r_slot = aquila_vault_deposit_item(test_ckey, b)
		TEST_ASSERT(r_slot["ok"], "Slot [i] deposit failed")
	var/obj/item/clothing/head/bandana/extra = allocate(/obj/item/clothing/head/bandana)
	var/list/slot_over = aquila_vault_deposit_item(test_ckey, extra)
	TEST_ASSERT(!slot_over["ok"], "11th item deposit must be rejected due to 10-slot limit")

	// Uszkodzony plik JSON: operacja odrzucona, pieniądze zostają, plik nie jest nadpisany pustym sejfem
	if(aquila_vault_backend() == "json")
		// Przerwany zapis pliku głównego: wpłata wraca na konto, a plik i saldo sejfu zostają w ostatnim zatwierdzonym stanie
		var/file_before = rustg_file_read(test_path)
		var/list/state_before = aquila_vault_load_state(test_ckey)
		var/credits_before = state_before["credits"]
		var/bal_before_break = acc.account_balance
		GLOB.aquila_vault_test_break_write = TRUE
		var/list/broken_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
		GLOB.aquila_vault_test_break_write = FALSE
		TEST_ASSERT(!broken_dep["ok"], "Deposit must fail when the main vault file write breaks")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before_break, "Failed deposit must refund the credits")
		TEST_ASSERT_EQUAL(rustg_file_read(test_path), file_before, "Broken write must roll the vault file back to the last committed state")
		var/list/state_after = aquila_vault_load_state(test_ckey)
		TEST_ASSERT_EQUAL(state_after["credits"], credits_before, "Vault balance must not change after a broken write")
		TEST_ASSERT(!fexists("[test_path].bak"), "Backup must be removed after a successful rollback")

		// Nowy stan zapisany, ale odczyt kontrolny i wycofanie zawodzą: wpłata wraca, kopia zostaje, a sejf jest zablokowany
		var/bal_before_unsure = acc.account_balance
		GLOB.aquila_vault_test_break_write = 2
		var/list/unsure_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
		GLOB.aquila_vault_test_break_write = 0
		TEST_ASSERT(!unsure_dep["ok"], "Deposit must fail when the write cannot be confirmed")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before_unsure, "Unconfirmed deposit must refund the credits")
		TEST_ASSERT(fexists("[test_path].bak"), "Backup must stay after an unconfirmed rollback")
		var/list/blocked_w = aquila_vault_withdraw_credits(test_ckey, acc, 100)
		TEST_ASSERT(!blocked_w["ok"], "Vault must stay blocked while an unconfirmed backup exists")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before_unsure, "Blocked withdraw must not pay out")
		fdel("[test_path].bak")

		// Nowy stan zapisany, ale kopii .bak nie da się usunąć: wpłata się wycofuje (inaczej przywrócenie kopii by ją skasowało)
		var/file_before_kept = rustg_file_read(test_path)
		var/bal_before_kept = acc.account_balance
		GLOB.aquila_vault_test_break_write = 3
		var/list/kept_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
		GLOB.aquila_vault_test_break_write = 0
		TEST_ASSERT(!kept_dep["ok"], "Deposit must fail when the backup cannot be removed")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before_kept, "Deposit with a stuck backup must refund the credits")
		TEST_ASSERT_EQUAL(rustg_file_read(test_path), file_before_kept, "A stuck backup must roll the vault file back")
		TEST_ASSERT(!fexists("[test_path].bak"), "Backup must be removed after the rollback")

		// Urwany zapis samej kopii (nieczytelny .bak): plik główny jest nietknięty, więc sejf działa dalej, a kopia znika
		rustg_file_write("{", "[test_path].bak")
		var/bal_before_bak = acc.account_balance
		var/list/after_bak_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
		TEST_ASSERT(after_bak_dep["ok"], "A broken backup must not block the vault: [after_bak_dep["error"]]")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before_bak - 100, "Deposit after a broken backup must take the credits")
		TEST_ASSERT(!fexists("[test_path].bak"), "Broken backup must be removed")

		// Kopia, z której odczyt nic nie zwraca, może być poprawna (błąd odczytu): sejf zostaje zablokowany, a kopia nietknięta
		rustg_file_write("", "[test_path].bak")
		var/bal_before_empty = acc.account_balance
		var/list/empty_bak_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
		TEST_ASSERT(!empty_bak_dep["ok"], "A backup that reads as empty must block the vault")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before_empty, "Blocked deposit must not take money")
		TEST_ASSERT(fexists("[test_path].bak"), "A backup that cannot be read must not be removed")
		fdel("[test_path].bak")

		rustg_file_write("{uszkodzony", test_path)
		var/bal_before = acc.account_balance
		var/list/corrupt_dep = aquila_vault_deposit_credits(test_ckey, acc, 100)
		TEST_ASSERT(!corrupt_dep["ok"], "Deposit must be rejected when the vault file cannot be read")
		TEST_ASSERT_EQUAL(acc.account_balance, bal_before, "Rejected deposit must not take money")
		TEST_ASSERT_EQUAL(rustg_file_read(test_path), "{uszkodzony", "Unreadable vault file must not be overwritten")
		fdel("[test_path].bak")

	// Sprzątanie
	GLOB.aquila_vault_round_withdrawn -= test_ckey
	GLOB.aquila_vault_locks -= test_ckey
	GLOB.aquila_vault_json_path = old_path
	GLOB.aquila_vault_test_force_json = FALSE
	fdel(test_path)
	qdel(acc)

/datum/unit_test/aquila_persistent_vault/Destroy()
	GLOB.aquila_vault_test_force_json = FALSE
	GLOB.aquila_vault_test_break_write = FALSE
	GLOB.aquila_vault_json_path = AQUILA_VAULT_DEFAULT_JSON
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
