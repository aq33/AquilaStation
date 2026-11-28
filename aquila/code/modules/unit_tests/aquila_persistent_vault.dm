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
	GLOB.aquila_vault_json_path = test_path

	var/test_ckey = "vault_unit_tester"
	GLOB.aquila_vault_round_withdrawn -= test_ckey
	GLOB.aquila_vault_locks -= test_ckey

	var/datum/bank_account/centcom = SSeconomy.get_dep_account(ACCOUNT_CENTCOM)
	var/datum/bank_account/acc = new("Vault Tester", SSjob.GetJob(JOB_NAME_ASSISTANT))
	acc.owner_ckey = test_ckey
	aquila_centcom_payout(acc, 60000, "Vault test funds")
	var/total_start = aquila_audit_exact_signature()

	// 1. Depozyt waluty + limit 50 000 kr.
	var/list/dep1 = aquila_vault_deposit_credits(test_ckey, acc, 30000)
	TEST_ASSERT(dep1["ok"], "Depositing 30 000 kr. to vault failed: [dep1["error"]]")
	TEST_ASSERT_EQUAL(dep1["credits"], 30000, "Vault balance must be 30 000 kr.")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_start, "Vault deposit into CentCom reserve must keep closed-loop audit constant")

	var/list/dep_over = aquila_vault_deposit_credits(test_ckey, acc, 25000)
	TEST_ASSERT(!dep_over["ok"], "Depositing past 50 000 kr. vault limit must be rejected")

	// 2. Wypłata waluty + limit rundowy 3 000 kr.
	var/list/w1 = aquila_vault_withdraw_credits(test_ckey, acc, 2000)
	TEST_ASSERT(w1["ok"], "Withdrawing 2 000 kr. failed: [w1["error"]]")
	TEST_ASSERT_EQUAL(aquila_vault_remaining_round_withdraw(test_ckey), 1000, "Remaining round withdraw limit must drop to 1 000 kr.")
	TEST_ASSERT_EQUAL(aquila_audit_exact_signature(), total_start, "Vault withdraw from CentCom reserve must keep closed-loop audit constant")

	var/list/w_over = aquila_vault_withdraw_credits(test_ckey, acc, 1500)
	TEST_ASSERT(!w_over["ok"], "Withdrawing past 3 000 kr. round limit must be rejected")

	// 3. Blokada współbieżności per ckey
	GLOB.aquila_vault_locks[test_ckey] = TRUE
	var/list/locked_res = aquila_vault_withdraw_credits(test_ckey, acc, 100)
	TEST_ASSERT(!locked_res["ok"], "Locked ckey must reject concurrent vault operation")
	GLOB.aquila_vault_locks -= test_ckey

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

	// Sprzątanie
	GLOB.aquila_vault_round_withdrawn -= test_ckey
	GLOB.aquila_vault_locks -= test_ckey
	GLOB.aquila_vault_json_path = old_path
	fdel(test_path)
	aquila_centcom_collect(acc, acc.account_balance, "Cleanup vault tester")
	qdel(acc)
	if(centcom)
		centcom = null

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
