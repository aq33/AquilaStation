// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - regresja: TRAIT_NO_MINDSWAP (awatar bitrunnera) blokuje zamianę umysłów czarodzieja i event tasowania umysłów
/datum/unit_test/aquila_no_mindswap

/datum/unit_test/aquila_no_mindswap/Run()
	var/mob/living/carbon/human/caster = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/avatar = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	caster.mind_initialize()
	avatar.mind_initialize()
	caster.key = "aqtestmindswapcaster"
	avatar.key = "aqtestmindswapavatar"
	var/datum/mind/caster_mind = caster.mind
	var/datum/mind/avatar_mind = avatar.mind
	ADD_TRAIT(avatar, TRAIT_NO_MINDSWAP, "aquila_test")

	var/obj/effect/proc_holder/spell/targeted/mind_transfer/swapper = new
	swapper.cast(list(avatar), caster, TRUE, TRUE)
	TEST_ASSERT(avatar.mind == avatar_mind, "Mindswap moved a mind into a body with TRAIT_NO_MINDSWAP")
	TEST_ASSERT(caster.mind == caster_mind, "Mindswap took the caster's mind out of its body despite the target's TRAIT_NO_MINDSWAP")

	// Ochrona po stronie rzucającego: awatar nie może wyjść ze swojego ciała
	swapper.cast(list(caster), avatar, TRUE, TRUE)
	TEST_ASSERT(avatar.mind == avatar_mind, "A body with TRAIT_NO_MINDSWAP swapped its own mind away")

	// Event tasowania umysłów woła tę samą prockę w ten sposób (bez sprawdzania zasięgu, z komunikatami)
	swapper.cast(list(caster), avatar, 1)
	TEST_ASSERT(avatar.mind == avatar_mind, "The shuffleminds call path swapped a body with TRAIT_NO_MINDSWAP")
	qdel(swapper)
	caster.key = null
	avatar.key = null

#undef TEST_ASSERT
