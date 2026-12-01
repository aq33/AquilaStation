// AQUILA - testy fauny planet: grupa wulkan (aquila/code/modules/planets/fauna/wulkan/)
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Every mob of the volcanic group spawns with a Polish name, existing living and dead sprites and an AI, and dies cleanly
/datum/unit_test/planet_fauna_wulkan_spawns

/datum/unit_test/planet_fauna_wulkan_spawns/Run()
	var/static/list/mob_names = list(
		/mob/living/basic/mining/ice_whelp/ash = "młody smok popielny",
		/mob/living/basic/mining/bileworm = "żółciowiec",
		/mob/living/basic/mining/bileworm/vileworm = "plugawiec",
		/mob/living/basic/mining/lobstrosity/lava = "homarzysko otchłani",
		/mob/living/basic/mining/lobstrosity/juvenile/lava = "młode homarzysko otchłani",
		/mob/living/basic/crab/magma = "krab magmowy",
		/mob/living/basic/crab/magma/deep = "głębinowy krab magmowy",
	)
	for(var/mob_type in mob_names)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] deleted itself right after spawning")
		TEST_ASSERT(creature.ai_controller, "[mob_type] has no AI controller")
		TEST_ASSERT_EQUAL(creature.name, mob_names[mob_type], "[mob_type] has a wrong name")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_living), "[mob_type] has no living sprite [creature.icon_living]")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] has no dead sprite [creature.icon_dead]")
		creature.ai_controller.set_ai_status(AI_STATUS_OFF)
		creature.death()
		TEST_ASSERT_EQUAL(creature.stat, DEAD, "[mob_type] did not die")
		qdel(creature)

/// The ash whelp breathes real fire instead of the ice whelp's cold flame
/datum/unit_test/planet_fauna_wulkan_ash_whelp

/datum/unit_test/planet_fauna_wulkan_ash_whelp/Run()
	var/mob/living/basic/mining/ice_whelp/ash/whelp = allocate(/mob/living/basic/mining/ice_whelp/ash, run_loc_floor_bottom_left)
	whelp.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/datum/action/cooldown/mob_cooldown/fire_breath/ice/ash/breath = whelp.ai_controller.blackboard["BB_whelp_straightline_fire"]
	var/datum/action/cooldown/mob_cooldown/fire_breath/ice/eruption/ash/eruption = whelp.ai_controller.blackboard["BB_whelp_widespread_fire"]
	TEST_ASSERT(istype(breath), "The ash whelp's line breath is [breath ? breath.type : "missing"]")
	TEST_ASSERT(istype(eruption), "The ash whelp's eruption is [eruption ? eruption.type : "missing"]")
	var/breath_count = 0
	for(var/datum/action/cooldown/mob_cooldown/fire_breath/any_breath in whelp.actions)
		breath_count++
	TEST_ASSERT_EQUAL(breath_count, 2, "The ash whelp kept the ice breaths next to its own")
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/temperature_before = victim.bodytemperature
	breath.burn_turf(get_turf(victim), list(whelp), whelp)
	TEST_ASSERT(victim.getFireLoss() > 0, "The ash whelp's fire did not burn anyone")
	TEST_ASSERT(victim.bodytemperature >= temperature_before, "The ash whelp's fire froze its target like the ice whelp's")

/// The bileworm spits burning bile, burrows away and comes out elsewhere, devours a downed target (which falls out when it
/// dies) and evolves into a vileworm
/datum/unit_test/planet_fauna_wulkan_bileworm

/datum/unit_test/planet_fauna_wulkan_bileworm/Run()
	var/turf/start_turf = run_loc_floor_bottom_left
	var/list/changed_turfs = list()
	for(var/turf/T as anything in block(start_turf, locate(start_turf.x + 4, start_turf.y + 2, start_turf.z)))
		changed_turfs[T] = T.type
		for(var/obj/effect/decal/cleanable/stain in T)
			qdel(stain)
		T.ChangeTurf(/turf/open/floor/plating/asteroid/basalt)
	var/mob/living/basic/mining/bileworm/worm = allocate(/mob/living/basic/mining/bileworm, start_turf)
	worm.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/turf/victim_turf = locate(start_turf.x + 4, start_turf.y, start_turf.z)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, victim_turf)

	// Spitting: blocked until the first resurfacing, then a glob burns the target's tile
	var/datum/action/cooldown/mob_cooldown/bileworm_spew/spew = worm.ai_controller.blackboard["BB_bileworm_spew_bile"]
	TEST_ASSERT(!spew.IsAvailable(), "The bileworm can spit before it first resurfaced")
	var/obj/effect/bileworm_acid/glob = new(start_turf, victim_turf)
	TEST_ASSERT_EQUAL(get_turf(glob), victim_turf, "The bile glob did not fly to its target")
	glob.impact(victim_turf)
	TEST_ASSERT(victim.getFireLoss() > 0, "The bile did not burn its target")

	// Resurfacing: jump, dig in (untouchable), come out near the target
	var/datum/action/cooldown/mob_cooldown/resurface/resurface = worm.ai_controller.blackboard["BB_bileworm_resurface"]
	resurface.ResetCooldown()
	TEST_ASSERT(resurface.Activate(victim), "The bileworm could not burrow")
	TEST_ASSERT(resurface.burrowing && worm.jumping, "The bileworm did not start its jump")
	deltimer(resurface.burrow_timer)
	resurface.finish_jump()
	TEST_ASSERT(worm.status_flags & GODMODE, "The burrowed bileworm can be hurt")
	TEST_ASSERT(worm.invisibility >= INVISIBILITY_MAXIMUM, "The burrowed bileworm can be seen")
	deltimer(resurface.burrow_timer)
	resurface.emerge()
	TEST_ASSERT(!(worm.status_flags & GODMODE), "The bileworm stays untouchable after coming out")
	TEST_ASSERT(get_dist(worm, victim) <= 5, "The bileworm did not come out near its target")
	TEST_ASSERT(spew.next_use_time <= world.time + 1.5 SECONDS, "Spitting did not get ready after resurfacing")

	// Devouring a downed target, who falls out when the worm dies
	victim.death()
	var/datum/action/cooldown/mob_cooldown/bileworm_devour/devour = worm.ai_controller.blackboard["BB_bileworm_devour"]
	devour.ResetCooldown()
	TEST_ASSERT(devour.Activate(victim), "The bileworm could not burrow under a downed target")
	deltimer(devour.devour_timer)
	devour.devour(victim, victim_turf)
	TEST_ASSERT_EQUAL(victim.loc, worm, "The bileworm did not swallow its target")
	worm.death()
	TEST_ASSERT(isturf(victim.loc), "The swallowed body did not fall out of the dead bileworm")

	// Evolution
	var/mob/living/basic/mining/bileworm/young_worm = allocate(/mob/living/basic/mining/bileworm, run_loc_floor_top_right)
	young_worm.ai_controller.set_ai_status(AI_STATUS_OFF)
	young_worm.evolve()
	var/mob/living/basic/mining/bileworm/vileworm/evolved = locate() in run_loc_floor_top_right
	TEST_ASSERT(evolved, "The bileworm did not evolve into a vileworm")
	qdel(evolved)
	for(var/turf/T as anything in changed_turfs)
		T.ChangeTurf(changed_turfs[T])

/// The juvenile chasm lobstrosity grows into the adult chasm lobstrosity; the magma crab cannot be pulled and shrugs off fire
/datum/unit_test/planet_fauna_wulkan_lobster_and_crab

/datum/unit_test/planet_fauna_wulkan_lobster_and_crab/Run()
	var/mob/living/basic/mining/lobstrosity/juvenile/lava/juvenile = allocate(/mob/living/basic/mining/lobstrosity/juvenile/lava, run_loc_floor_bottom_left)
	juvenile.ai_controller.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(istype(juvenile.charge, /datum/action/cooldown/mob_cooldown/planet_charge/lobster/shrimp), "The juvenile lobstrosity has the adult's charge")
	juvenile.grow_up()
	var/mob/living/basic/mining/lobstrosity/lava/adult = locate() in run_loc_floor_bottom_left
	TEST_ASSERT(adult, "The juvenile chasm lobstrosity did not grow into a chasm lobstrosity")
	TEST_ASSERT(QDELETED(juvenile), "The juvenile lobstrosity stayed after growing up")
	qdel(adult)

	var/mob/living/basic/crab/magma/crab = allocate(/mob/living/basic/crab/magma, run_loc_floor_top_right)
	TEST_ASSERT(crab.move_resist >= MOVE_FORCE_EXTREMELY_STRONG, "The living magma crab can be pulled")
	TEST_ASSERT(!length(crab.ai_controller.planning_subtrees), "The magma crab does something (Goon's does nothing)")
	crab.apply_damage(20, BURN)
	TEST_ASSERT(crab.health >= crab.maxHealth - 2, "Fire hurts the magma crab")
	crab.death()
	TEST_ASSERT_EQUAL(crab.move_resist, MOVE_RESIST_DEFAULT, "The dead magma crab still cannot be pulled")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
