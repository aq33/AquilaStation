// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - SI martwe bez obrażeń (np. po utracie zasilania rdzeni) ma pełną integralność, a konsola odmawiała rekonstrukcji, bo sprawdzała tylko health < 100
/datum/unit_test/aquila_ai_fixer_dead_full_health

/datum/unit_test/aquila_ai_fixer_dead_full_health/Run()
	var/mob/living/carbon/human/brain_holder = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/silicon/ai/ai = allocate(/mob/living/silicon/ai, run_loc_floor_bottom_left, null, brain_holder)
	ai.death()
	TEST_ASSERT(ai.stat == DEAD, "AI did not die")
	TEST_ASSERT(ai.health >= 100, "Dead AI should have full integrity in this case, has [ai.health]")

	var/obj/machinery/computer/aifixer/fixer = allocate(/obj/machinery/computer/aifixer, run_loc_floor_top_right)
	fixer.occupier = ai
	ai.forceMove(fixer)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, get_step(run_loc_floor_top_right, WEST))
	var/datum/tgui/ui = new(user, fixer, "AiRestorer")
	usr = user
	fixer.ui_act("PRG_beginReconstruction", list(), ui)
	usr = null
	TEST_ASSERT(fixer.restoring, "Restorer refused to rebuild a dead AI with full integrity")

	fixer.restoring = fixer.Fix()
	TEST_ASSERT(ai.stat != DEAD, "Restorer did not revive the dead AI with full integrity")
	TEST_ASSERT(!fixer.restoring, "Restorer kept running after reviving an AI with full integrity")
	fixer.occupier = null

#undef TEST_ASSERT
