// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_NULL(a, message) if (!isnull(a)) { return Fail("Expected null, got [a]: [message]") }

#define LEFT_CLICK_PARAMS "icon-x=16;icon-y=16;left=1;button=left"
#define RIGHT_CLICK_PARAMS "icon-x=16;icon-y=16;right=1;button=right"

/// AQUILA: Żandarmeria cz. 2, kajdanki: przecinanie akcją dodatkową (A12), przykuwanie przedmiotu do ręki
/// i skuwanie dwóch osób (A11), więzy z taśmy (B18). Kliknięcia przez ClickOn w combat mode i w starych intencjach.
/datum/unit_test/aquila_zandarmeria_kajdanki

/// Akcja dodatkowa jak u gracza: prawy przycisk w combat mode, intencja rozbrajania w starym sterowaniu
/datum/unit_test/aquila_zandarmeria_kajdanki/proc/secondary_click(mob/living/user, atom/target)
	user.next_click = 0
	user.next_move = 0
	if(user.uses_legacy_intents())
		user.a_intent_change(INTENT_DISARM)
		user.ClickOn(target, LEFT_CLICK_PARAMS)
	else
		user.ClickOn(target, RIGHT_CLICK_PARAMS)

/datum/unit_test/aquila_zandarmeria_kajdanki/proc/cuff(mob/living/carbon/target, cuff_type)
	var/obj/item/restraints/handcuffs/cuffs = new cuff_type(target)
	target.handcuffed = cuffs
	target.update_handcuffed()
	return cuffs

/datum/unit_test/aquila_zandarmeria_kajdanki/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/item/wirecutters/cutters = allocate(/obj/item/wirecutters)
	var/obj/item/powertool/jaws_of_life/jaws = allocate(/obj/item/powertool/jaws_of_life)
	jaws.toolspeed = 0
	var/obj/item/storage/briefcase/case = allocate(/obj/item/storage/briefcase)

	for(var/legacy in list(FALSE, TRUE))
		var/mode = legacy ? "legacy intents" : "combat mode"
		set_test_controls(user, legacy)
		user.drop_all_held_items()

		// A12: przecinak przecina więzy z kabla akcją dodatkową
		user.put_in_active_hand(cutters)
		cuff(victim, /obj/item/restraints/handcuffs/cable)
		secondary_click(user, victim)
		TEST_ASSERT_NULL(victim.handcuffed, "[mode]: the wirecutters did not cut the cable restraints")

		// metalowych kajdanek przecinak nie tnie
		var/obj/item/restraints/handcuffs/metal = cuff(victim, /obj/item/restraints/handcuffs)
		secondary_click(user, victim)
		TEST_ASSERT(victim.handcuffed == metal, "[mode]: the wirecutters cut metal handcuffs")

		// szczęki życia tną metalowe
		user.dropItemToGround(cutters)
		user.put_in_active_hand(jaws)
		secondary_click(user, victim)
		TEST_ASSERT_NULL(victim.handcuffed, "[mode]: the jaws of life did not cut metal handcuffs")
		TEST_ASSERT(QDELETED(metal), "[mode]: the cut handcuffs were left behind")

		// B18: taśma na rękach bez trybu walki skuwa (5 kawałków)
		user.dropItemToGround(jaws)
		user.set_combat_mode(FALSE, silent = TRUE)
		if(legacy)
			user.a_intent_change(INTENT_HELP)
		var/obj/item/stack/sticky_tape/tape = new(user.drop_location())
		tape.toolspeed = 0
		user.put_in_active_hand(tape)
		user.zone_selected = BODY_ZONE_L_ARM
		user.next_click = 0
		user.next_move = 0
		user.ClickOn(victim, LEFT_CLICK_PARAMS)
		TEST_ASSERT(istype(victim.handcuffed, /obj/item/restraints/handcuffs/tape), "[mode]: the tape did not bind the hands")
		TEST_ASSERT(QDELETED(tape), "[mode]: binding the hands did not use all 5 pieces of tape")
		var/obj/item/restraints/handcuffs/tape/tape_cuffs = victim.handcuffed
		victim.uncuff()
		TEST_ASSERT(QDELETED(tape_cuffs), "[mode]: removed tape restraints were left on the floor")
		user.zone_selected = BODY_ZONE_CHEST

		// A11: kajdanki w ręce, akcja dodatkowa na trzymanej walizce przykuwa ją do nadgarstka
		var/obj/item/restraints/handcuffs/item_cuffs = new(user.drop_location())
		item_cuffs.toolspeed = 0
		user.put_in_inactive_hand(case)
		user.put_in_active_hand(item_cuffs)
		secondary_click(user, case)
		TEST_ASSERT(user.has_status_effect(/datum/status_effect/aq_cuffed_item), "[mode]: the briefcase was not cuffed to the wrist")
		TEST_ASSERT(HAS_TRAIT(case, TRAIT_NODROP), "[mode]: the cuffed briefcase can be dropped")
		TEST_ASSERT(!user.dropItemToGround(case), "[mode]: dropItemToGround took the cuffed briefcase")
		TEST_ASSERT(user.is_holding(case), "[mode]: the cuffed briefcase left the hand")

		// przecięcie przykucia szczękami (na sobie)
		user.put_in_active_hand(jaws)
		secondary_click(user, user)
		TEST_ASSERT(!user.has_status_effect(/datum/status_effect/aq_cuffed_item), "[mode]: cutting did not free the briefcase")
		TEST_ASSERT(!HAS_TRAIT(case, TRAIT_NODROP), "[mode]: the briefcase stayed undroppable after cutting")
		TEST_ASSERT(QDELETED(item_cuffs), "[mode]: the cut cuffs of the briefcase were left behind")
		TEST_ASSERT(user.dropItemToGround(case), "[mode]: the freed briefcase cannot be dropped")
		user.dropItemToGround(jaws)

	// A11: śmierć zdejmuje przykucie, kajdanki lądują na podłodze
	var/mob/living/carbon/human/courier = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTH))
	var/obj/item/storage/lockbox/box = allocate(/obj/item/storage/lockbox)
	var/obj/item/restraints/handcuffs/courier_cuffs = allocate(/obj/item/restraints/handcuffs)
	courier.put_in_hands(box)
	courier.put_in_hands(courier_cuffs)
	TEST_ASSERT(courier.apply_status_effect(/datum/status_effect/aq_cuffed_item, box, courier_cuffs), "the lockbox could not be cuffed")
	TEST_ASSERT_NULL(courier_cuffs.loc, "the cuffs binding an item are not kept aside")
	courier.death()
	TEST_ASSERT(!courier.has_status_effect(/datum/status_effect/aq_cuffed_item), "death did not remove the cuffed item")
	TEST_ASSERT(isturf(courier_cuffs.loc), "the cuffs were not dropped on death")
	TEST_ASSERT(!HAS_TRAIT(box, TRAIT_NODROP), "the lockbox stayed undroppable after death")

	// A11: utrata ręki zrzuca przykuty przedmiot
	var/mob/living/carbon/human/porter = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTHEAST))
	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)
	var/obj/item/restraints/handcuffs/porter_cuffs = allocate(/obj/item/restraints/handcuffs)
	porter.put_in_hands(toolbox)
	porter.put_in_hands(porter_cuffs)
	porter.apply_status_effect(/datum/status_effect/aq_cuffed_item, toolbox, porter_cuffs)
	var/obj/item/bodypart/arm = porter.hand_bodyparts[porter.get_held_index_of_item(toolbox)]
	arm.drop_limb()
	TEST_ASSERT(!porter.has_status_effect(/datum/status_effect/aq_cuffed_item), "losing the arm did not remove the cuffed item")
	TEST_ASSERT(!porter.is_holding(toolbox), "the cuffed toolbox stayed in a lost hand")

	// Regresja z review: opaski przykuwają raz, po zdjęciu wracają zużyte
	var/mob/living/carbon/human/ziptier = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/item/storage/lockbox/zip_box = allocate(/obj/item/storage/lockbox)
	var/obj/item/restraints/handcuffs/cable/zipties/zipties = allocate(/obj/item/restraints/handcuffs/cable/zipties)
	ziptier.put_in_hands(zip_box)
	ziptier.put_in_hands(zipties)
	var/datum/status_effect/aq_cuffed_item/zip_effect = ziptier.apply_status_effect(/datum/status_effect/aq_cuffed_item, zip_box, zipties)
	TEST_ASSERT(!QDELETED(zip_effect), "zipties could not cuff the lockbox")
	TEST_ASSERT(QDELETED(zipties), "fresh zipties survived cuffing an item")
	TEST_ASSERT(istype(zip_effect.cuffs, /obj/item/restraints/handcuffs/cable/zipties/used), "zipties cuffing an item did not become used")
	allocated += zip_effect.cuffs

	// A11 (/vg/): skuwanie dwóch osób, jedna ciągnie drugą, przecięcie rozkuwa obie
	var/turf/start = get_step(get_step(run_loc_floor_bottom_left, EAST), EAST)
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human, start)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, get_step(start, EAST))
	var/obj/item/restraints/handcuffs/mutual = allocate(/obj/item/restraints/handcuffs)
	mutual.toolspeed = 0
	first.put_in_active_hand(mutual)
	TEST_ASSERT(mutual.aq_try_mutual_cuff(first, second, first), "two people could not be cuffed together")
	TEST_ASSERT(first.has_status_effect(/datum/status_effect/aq_mutual_cuffs) && second.has_status_effect(/datum/status_effect/aq_mutual_cuffs), "the mutual cuffs are missing on one side")
	TEST_ASSERT_NULL(first.handcuffed, "mutual cuffs bound the hands")
	first.Move(get_step(first, NORTH), NORTH)
	first.Move(get_step(first, NORTH), NORTH)
	TEST_ASSERT(get_dist(first, second) <= 1, "the cuffed partner was not dragged along ([get_dist(first, second)] tiles apart)")
	TEST_ASSERT(second.loc != get_step(start, EAST), "the cuffed partner did not move")
	user.put_in_active_hand(jaws)
	user.forceMove(get_step(first, WEST))
	secondary_click(user, first)
	TEST_ASSERT(!first.has_status_effect(/datum/status_effect/aq_mutual_cuffs) && !second.has_status_effect(/datum/status_effect/aq_mutual_cuffs), "cutting did not free both people")
	TEST_ASSERT(QDELETED(mutual), "the cut mutual cuffs were left behind")
	TEST_ASSERT(!first.GetComponent(/datum/component/leash/aq_mutual_cuffs) && !second.GetComponent(/datum/component/leash/aq_mutual_cuffs), "the leash stayed after cutting")

	user.mock_client = null

#undef TEST_ASSERT
#undef TEST_ASSERT_NULL
#undef LEFT_CLICK_PARAMS
#undef RIGHT_CLICK_PARAMS
