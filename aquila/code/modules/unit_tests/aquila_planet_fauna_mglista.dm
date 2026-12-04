// AQUILA - testy fauny planet: grupa mglista
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Every shrouded planet and gas giant creature spawns with an AI, a name of its own and existing sprites, and dies without a runtime
/datum/unit_test/planet_fauna_mglista_spawns

/datum/unit_test/planet_fauna_mglista_spawns/Run()
	var/static/list/mob_types = list(
		/mob/living/basic/molder,
		/mob/living/basic/aberrant_flesh,
		/mob/living/basic/aberrant_flesh/golem,
		/mob/living/basic/aberrant_flesh/clamp,
		/mob/living/basic/aberrant_flesh/lover,
		/mob/living/basic/floating_thing,
		/mob/living/basic/zeq,
		/mob/living/basic/zeq/alt,
		/mob/living/basic/zeq/queen/zeqling,
		/mob/living/basic/ooze,
		/mob/living/basic/ooze/gelatinous,
		/mob/living/basic/ooze/grapes,
	)
	for(var/mob_type in mob_types)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] deleted itself right after spawning")
		TEST_ASSERT(creature.ai_controller, "[mob_type] has no AI controller")
		TEST_ASSERT(creature.name && creature.name != "zwierzę", "[mob_type] has no name of its own")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_living), "[mob_type] has no living sprite [creature.icon_living]")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] has no dead sprite [creature.icon_dead]")
		creature.death()
		TEST_ASSERT_EQUAL(creature.stat, DEAD, "[mob_type] did not die")
		qdel(creature)

/// The plasma spore bursts and leaves nothing; the zeq queen splits twice and the last generation just dies
/datum/unit_test/planet_fauna_mglista_burst_and_split

/datum/unit_test/planet_fauna_mglista_burst_and_split/Run()
	var/turf/place = run_loc_floor_bottom_left
	var/mob/living/basic/zeq/queen/queen = new(place)
	queen.death()
	TEST_ASSERT(QDELETED(queen), "The zeq queen left a body after splitting")
	var/list/duchesses = list()
	for(var/mob/living/basic/zeq/queen/duchess/duchess in place)
		duchesses += duchess
	TEST_ASSERT_EQUAL(length(duchesses), 3, "The zeq queen did not split into three duchesses")
	for(var/mob/living/basic/zeq/queen/duchess/duchess as anything in duchesses)
		duchess.death()
	var/list/zeqlings = list()
	for(var/mob/living/basic/zeq/queen/zeqling/zeqling in place)
		zeqlings += zeqling
	TEST_ASSERT_EQUAL(length(zeqlings), 9, "The three duchesses did not split into nine zeqlings")
	var/mob/living/basic/zeq/queen/zeqling/last = zeqlings[1]
	last.death()
	TEST_ASSERT(!QDELETED(last) && last.stat == DEAD, "A zeqling did not just die")
	var/count = 0
	for(var/mob/living/basic/zeq/creature in place)
		count++
		qdel(creature)
	TEST_ASSERT_EQUAL(count, 9, "A zeqling split again")

	var/mob/living/basic/plasma_spore/spore = new(run_loc_floor_top_right)
	TEST_ASSERT(icon_exists(spore.icon, spore.icon_living), "The plasma spore has no sprite")
	// Wybuch idzie z timera już po teście i losowo rozbiera ściany wspólnego pokoju testowego (padał przez to jukebox_pa_system),
	// więc zarodnik wybucha z zerowym zasięgiem: ta sama ścieżka śmierci, bez szkód w pokoju
	spore.RemoveElement(/datum/element/death_explosion, -1, -1, 2, 0, TRUE)
	spore.AddElement(/datum/element/death_explosion, -1, -1, 0, 0, TRUE)
	spore.death()
	TEST_ASSERT(QDELETED(spore), "The plasma spore did not burst when it died")

/// The floating thing hits back only after two blows and forgets after one hit back
/datum/unit_test/planet_fauna_mglista_floating_thing

/datum/unit_test/planet_fauna_mglista_floating_thing/Run()
	var/mob/living/basic/floating_thing/thing = allocate(/mob/living/basic/floating_thing, run_loc_floor_bottom_left)
	thing.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	SEND_SIGNAL(thing, COMSIG_ATOM_WAS_ATTACKED, attacker)
	TEST_ASSERT(!(attacker in thing.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST]), "The floating thing holds a grudge after one blow")
	SEND_SIGNAL(thing, COMSIG_ATOM_WAS_ATTACKED, attacker)
	TEST_ASSERT(attacker in thing.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST], "The floating thing does not hit back after two blows")
	thing.melee_attack(attacker, ignore_cooldown = TRUE)
	TEST_ASSERT(!(attacker in thing.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST]), "The floating thing did not calm down after hitting back")

/// The slime injects what it is made of and slows down when hurt; the cube swallows, digests and boosts; the grapes mend friends
/datum/unit_test/planet_fauna_mglista_oozes

/datum/unit_test/planet_fauna_mglista_oozes/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/basic/ooze/slime = allocate(/mob/living/basic/ooze, start)
	slime.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(start, EAST))
	TEST_ASSERT(slime.body_reagent, "The slime is made of nothing")
	slime.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(victim.reagents.has_reagent(slime.body_reagent), "The slime did not inject its liquid")
	slime.adjustBruteLoss(60)
	TEST_ASSERT(slime.slowed, "The badly hurt slime did not slow down")

	var/mob/living/basic/ooze/gelatinous/cube = allocate(/mob/living/basic/ooze/gelatinous, get_step(start, NORTH))
	cube.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/prey = allocate(/mob/living/carbon/human, get_step(start, NORTHEAST))
	prey.Unconscious(10 SECONDS)
	var/datum/component/devour/devour = cube.GetComponent(/datum/component/devour)
	devour.finish_devour(prey)
	TEST_ASSERT_EQUAL(prey.loc, cube, "The cube did not swallow the helpless prey")
	cube.adjustBruteLoss(50)
	var/health_before = cube.health
	SEND_SIGNAL(cube, COMSIG_LIVING_LIFE, 1, 1)
	TEST_ASSERT(cube.health > health_before, "The cube did not heal while digesting")
	TEST_ASSERT(cube.boost.Trigger(), "The cube could not boost its metabolism")
	TEST_ASSERT(cube.boost.boost_timer, "The metabolic boost has no end")
	cube.boost.end_boost()
	cube.death()
	TEST_ASSERT(isturf(prey.loc), "The swallowed prey did not fall out of the dead cube")

	var/mob/living/basic/ooze/grapes/grapes = allocate(/mob/living/basic/ooze/grapes, run_loc_floor_top_right)
	var/mob/living/basic/ooze/gelatinous/friend = allocate(/mob/living/basic/ooze/gelatinous, get_step(run_loc_floor_top_right, WEST))
	friend.ai_controller.set_ai_status(AI_STATUS_OFF)
	friend.adjustBruteLoss(80)
	grapes.ai_controller.SelectBehaviors(1)
	TEST_ASSERT(grapes.ai_controller.current_behaviors[GET_AI_BEHAVIOR(/datum/ai_behavior/targeted_mob_ability)], "The grapes do not shoot a globule at a hurt friend")
	grapes.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/obj/item/projectile/mending_globule/globule = new(get_turf(friend))
	health_before = friend.health
	globule.on_hit(friend)
	TEST_ASSERT(friend.health > health_before, "The mending globule did not heal")
	qdel(globule)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
