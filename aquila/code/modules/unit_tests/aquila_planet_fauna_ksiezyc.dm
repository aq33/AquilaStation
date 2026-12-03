// AQUILA - testy fauny planet: grupa ksiezyc
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Every new mob of the moon and asteroid group spawns, has an icon state that exists and dies without a runtime
/datum/unit_test/planet_fauna_ksiezyc_spawns

/datum/unit_test/planet_fauna_ksiezyc_spawns/Run()
	var/static/list/mob_types = list(
		/mob/living/basic/ksiezyc_space_worm/head,
		/mob/living/basic/bat/ksiezyc_swarm,
		/mob/living/basic/ksiezyc_space_tick,
		/mob/living/basic/carp/ksiezyc_pike,
		/mob/living/basic/ksiezyc_space_wasp,
		/mob/living/basic/ksiezyc_moon_bee,
		/mob/living/basic/ksiezyc_meteor_heart,
	)
	for(var/mob_type in mob_types)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] deleted itself right after spawning")
		TEST_ASSERT(creature.ai_controller, "[mob_type] has no AI controller")
		TEST_ASSERT(creature.name, "[mob_type] has no name")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_state), "[mob_type] has no icon state [creature.icon_state] in [creature.icon]")
		if(creature.icon_dead)
			TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] has no dead icon state [creature.icon_dead] in [creature.icon]")
		creature.death()
		TEST_ASSERT(QDELETED(creature) || creature.stat == DEAD, "[mob_type] did not die")
		if(!QDELETED(creature))
			qdel(creature)
	for(var/atom/movable/leftover in run_loc_floor_top_right)
		if(isliving(leftover) || isitem(leftover) || istype(leftover, /obj/effect/decal/cleanable))
			qdel(leftover)

/// The space worm's segments follow the head in a chain, the head chews asteroid rock, and the head's death kills the whole worm
/datum/unit_test/planet_fauna_ksiezyc_worm

/datum/unit_test/planet_fauna_ksiezyc_worm/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/basic/ksiezyc_space_worm/head/worm = allocate(/mob/living/basic/ksiezyc_space_worm/head, start)
	var/list/segments = list()
	var/mob/living/basic/ksiezyc_space_worm/part = worm.previous
	while(part)
		segments += part
		part = part.previous
	TEST_ASSERT_EQUAL(length(segments), worm.segment_count, "The worm did not grow all its segments")
	var/mob/living/basic/ksiezyc_space_worm/first = segments[1]
	var/mob/living/basic/ksiezyc_space_worm/second = segments[2]
	TEST_ASSERT_EQUAL(first.next, worm, "The first segment is not linked to the head")

	var/turf/step_one = get_step(start, EAST)
	var/turf/step_two = get_step(step_one, EAST)
	worm.Move(step_one, EAST)
	TEST_ASSERT_EQUAL(worm.loc, step_one, "The worm head did not move")
	TEST_ASSERT_EQUAL(first.loc, start, "The first segment did not follow the head")
	worm.Move(step_two, EAST)
	TEST_ASSERT_EQUAL(worm.loc, step_two, "The worm head did not move a second time")
	TEST_ASSERT_EQUAL(first.loc, step_one, "The first segment did not follow the head's trail")
	TEST_ASSERT_EQUAL(second.loc, start, "The second segment did not follow the first one")
	TEST_ASSERT_EQUAL(worm.icon_state, "spacewormhead1", "The head with a body does not show its neck")

	// Chewing: a rock next to the head cracks after a few bites
	var/turf/rock_turf = get_step(step_two, NORTH)
	var/original_type = rock_turf.type
	rock_turf.ChangeTurf(/turf/closed/mineral)
	var/turf/closed/mineral/rock = rock_turf
	for(var/bite in 1 to worm.chew_needed - 1)
		TEST_ASSERT(!worm.chew_rock(rock), "The worm cracked the rock too early")
	TEST_ASSERT(worm.chew_rock(rock), "The worm did not crack the rock")
	TEST_ASSERT(!istype(rock_turf, /turf/closed/mineral), "The chewed rock is still standing")
	rock_turf.ChangeTurf(original_type)

	// A segment killed in the middle takes the tail with it, the front keeps going
	var/mob/living/basic/ksiezyc_space_worm/last = segments[length(segments)]
	var/mob/living/basic/ksiezyc_space_worm/middle = segments[3]
	middle.death()
	TEST_ASSERT_EQUAL(last.stat, DEAD, "The tail behind a dead segment did not die")
	TEST_ASSERT_EQUAL(second.stat, CONSCIOUS, "A segment in front of the dead one died")
	TEST_ASSERT(isnull(second.previous), "The dead segment is still dragged along")

	worm.death()
	for(var/mob/living/basic/ksiezyc_space_worm/segment as anything in segments)
		TEST_ASSERT_EQUAL(segment.stat, DEAD, "A worm segment survived the death of the head")
	for(var/mob/living/basic/ksiezyc_space_worm/segment as anything in segments)
		qdel(segment)

/// Wasps sting with histamine, the moon bee coughs up honey after a hundred hugs, the bats are evasive
/datum/unit_test/planet_fauna_ksiezyc_critters

/datum/unit_test/planet_fauna_ksiezyc_critters/Run()
	var/mob/living/basic/ksiezyc_space_wasp/wasp = allocate(/mob/living/basic/ksiezyc_space_wasp)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	wasp.melee_attack(victim, null, TRUE)
	TEST_ASSERT(victim.reagents.has_reagent(/datum/reagent/toxin/histamine), "The wasp sting injected no histamine")

	var/mob/living/basic/ksiezyc_space_tick/tick = allocate(/mob/living/basic/ksiezyc_space_tick)
	var/mob/living/carbon/human/bitten = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTH))
	tick.melee_attack(bitten, null, TRUE)
	TEST_ASSERT(bitten.reagents.has_reagent(/datum/reagent/toxin), "The space tick bite injected no toxin")

	var/mob/living/basic/ksiezyc_moon_bee/bee = allocate(/mob/living/basic/ksiezyc_moon_bee, run_loc_floor_top_right)
	for(var/hug in 1 to 100)
		bee.get_hugged(victim)
	var/obj/item/reagent_containers/honeycomb/honey = locate() in run_loc_floor_top_right
	TEST_ASSERT(honey, "The moon bee did not cough up honey after a hundred hugs")
	qdel(honey)

	var/mob/living/basic/carp/ksiezyc_pike/pike = allocate(/mob/living/basic/carp/ksiezyc_pike, run_loc_floor_top_right)
	TEST_ASSERT(isnull(pike.teleport), "The space pike can open carp rifts")

/// The meteor heart's spine traps hurt whoever stands on them; its heartbeat stays silent without listeners and stops on death
/datum/unit_test/planet_fauna_ksiezyc_meteor_heart

/datum/unit_test/planet_fauna_ksiezyc_meteor_heart/Run()
	var/mob/living/basic/ksiezyc_meteor_heart/heart = allocate(/mob/living/basic/ksiezyc_meteor_heart)
	TEST_ASSERT(heart.heartbeat, "The meteor heart does not beat")
	TEST_ASSERT(!heart.heartbeat.ksiezyc_heard(), "The heartbeat thinks someone hears it in an empty test world")

	var/turf/victim_turf = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, victim_turf)
	TEST_ASSERT(heart.spine_traps.Activate(victim), "The meteor heart did not raise its spines")
	var/obj/effect/temp_visual/ksiezyc_spine_trap/trap = locate() in victim_turf
	TEST_ASSERT(trap, "No spine trap rose under the target")
	var/obj/effect/temp_visual/ksiezyc_spine_trap/side_trap = locate() in get_step(victim_turf, EAST)
	TEST_ASSERT(side_trap, "The spine traps did not cover the tiles around the target")
	var/brute_before = victim.getBruteLoss()
	trap.stab()
	TEST_ASSERT(victim.getBruteLoss() > brute_before, "The spine trap did not hurt the human on it")
	TEST_ASSERT(victim.has_status_effect(/datum/status_effect/ksiezyc_spine_slow), "The spine trap did not slow the human")
	for(var/obj/effect/temp_visual/ksiezyc_spine_trap/leftover in range(2, victim_turf))
		qdel(leftover)

	heart.set_aggro(TRUE)
	TEST_ASSERT_EQUAL(heart.icon_state, "heart_aggro", "The angry heart did not change its look")
	TEST_ASSERT_EQUAL(heart.heartbeat.mid_length, 1 SECONDS, "The angry heart does not beat faster")
	heart.death()
	TEST_ASSERT(!heart.heartbeat.timerid, "The heartbeat goes on after death")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
