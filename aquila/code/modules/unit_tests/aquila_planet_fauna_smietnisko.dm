// AQUILA - testy fauny planet: grupa smietnisko
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Every new mob of the waste planet group spawns, has an icon state that exists and dies without a runtime
/datum/unit_test/planet_fauna_smietnisko_spawns

/datum/unit_test/planet_fauna_smietnisko_spawns/Run()
	var/static/list/mob_types = list(
		/mob/living/basic/cockroach/glockroach,
		/mob/living/basic/cockroach/glockroach/gang,
		/mob/living/basic/cockroach/glockroach/mobroach,
		/mob/living/basic/cockroach/bloodroach,
		/mob/living/basic/smietnisko_diseased_rat,
		/mob/living/basic/mouse/smietnisko_cancer,
		/mob/living/basic/hivebot/polaris/ranged,
		/mob/living/basic/hivebot/polaris/rapid,
		/mob/living/basic/hivebot/polaris/laser,
		/mob/living/basic/hivebot/polaris/ion,
		/mob/living/basic/hivebot/polaris/ember,
		/mob/living/basic/hivebot/polaris/guard,
		/mob/living/basic/hivebot/polaris/armored,
		/mob/living/basic/hivebot/polaris/armored/riot,
		/mob/living/basic/hivebot/polaris/commander,
		/mob/living/basic/smietnisko_military_robot,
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

/// Glockroaches shoot, the bloodroach splatters blood when it dies
/datum/unit_test/planet_fauna_smietnisko_roaches

/datum/unit_test/planet_fauna_smietnisko_roaches/Run()
	var/mob/living/basic/cockroach/glockroach/glock = allocate(/mob/living/basic/cockroach/glockroach)
	TEST_ASSERT(glock.GetComponent(/datum/component/ranged_attacks), "The glockroach has no gun")
	var/mob/living/basic/cockroach/glockroach/mobroach/mobroach = allocate(/mob/living/basic/cockroach/glockroach/mobroach)
	var/datum/component/ranged_attacks/tommy_gun = mobroach.GetComponent(/datum/component/ranged_attacks)
	TEST_ASSERT_EQUAL(tommy_gun?.burst_shots, 4, "The mobroach does not fire bursts of 4")

	var/turf/splat_turf = get_step(run_loc_floor_bottom_left, NORTHEAST)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human, get_step(splat_turf, EAST))
	var/mob/living/basic/cockroach/bloodroach/bloodroach = new(splat_turf)
	bloodroach.death()
	TEST_ASSERT(locate(/obj/effect/decal/cleanable/blood) in get_step(splat_turf, NORTH), "The bloodroach did not splatter blood around")
	TEST_ASSERT(locate(/obj/effect/decal/cleanable/blood) in bystander.loc, "The bloodroach did not splatter blood on the bystander's tile")
	for(var/obj/effect/decal/cleanable/blood/mess in range(3, splat_turf))
		qdel(mess)

/// Polaris hivebots: armour, the weakening prod, the commander's aura, the ember and the guard's post
/datum/unit_test/planet_fauna_smietnisko_hivebots

/datum/unit_test/planet_fauna_smietnisko_hivebots/Run()
	var/mob/living/basic/hivebot/polaris/armored/armored = allocate(/mob/living/basic/hivebot/polaris/armored)
	TEST_ASSERT_EQUAL(armored.getarmor(null, "melee"), 40, "The armored hivebot has no melee armour")
	var/mob/living/basic/hivebot/polaris/armored/riot/riot = allocate(/mob/living/basic/hivebot/polaris/armored/riot)
	TEST_ASSERT_EQUAL(riot.getarmor(null, "bullet"), 0, "The riot hivebot should not be bulletproof")

	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	armored.weaken_target(armored, victim, TRUE)
	TEST_ASSERT(victim.has_status_effect(/datum/status_effect/smietnisko_hivebot_weaken), "The armored hivebot's prod did not weaken the human")

	var/mob/living/basic/hivebot/polaris/commander/commander = allocate(/mob/living/basic/hivebot/polaris/commander, run_loc_floor_top_right)
	var/mob/living/basic/hivebot/polaris/ranged/gunner = allocate(/mob/living/basic/hivebot/polaris/ranged, get_step(run_loc_floor_top_right, WEST))
	var/old_damage = gunner.melee_damage
	var/datum/component/ranged_attacks/gun = gunner.GetComponent(/datum/component/ranged_attacks)
	var/old_cooldown = gun.cooldown_time
	commander.command_hivebots()
	TEST_ASSERT(gunner.has_status_effect(/datum/status_effect/smietnisko_hivebot_command), "The commander did not boost the hivebot next to it")
	TEST_ASSERT(gunner.melee_damage > old_damage, "The commander's boost did not raise melee damage")
	TEST_ASSERT(gun.cooldown_time < old_cooldown, "The commander's boost did not make the hivebot shoot faster")
	TEST_ASSERT(!commander.has_status_effect(/datum/status_effect/smietnisko_hivebot_command), "The commander boosted itself")
	gunner.remove_status_effect(/datum/status_effect/smietnisko_hivebot_command)
	TEST_ASSERT_EQUAL(gunner.melee_damage, old_damage, "The boost did not wear off cleanly")
	TEST_ASSERT_EQUAL(gun.cooldown_time, old_cooldown, "The boost did not restore the gun cooldown")

	var/mob/living/carbon/human/burned = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTH))
	var/obj/item/projectile/smietnisko_ember/ember = new(burned.loc)
	ember.on_hit(burned)
	TEST_ASSERT(burned.fire_stacks > 0, "The ember did not set the human on fire")
	burned.ExtinguishMob()
	qdel(ember)

	var/mob/living/basic/hivebot/polaris/guard/guard = allocate(/mob/living/basic/hivebot/polaris/guard, run_loc_floor_top_right)
	TEST_ASSERT_EQUAL(guard.ai_controller.blackboard["BB_smietnisko_guard_home"], run_loc_floor_top_right, "The guard hivebot does not remember its post")

/// The diseased rat slows with its bite and eats filth; the cancer mouse is green and leaves uranium behind
/datum/unit_test/planet_fauna_smietnisko_vermin

/datum/unit_test/planet_fauna_smietnisko_vermin/Run()
	var/mob/living/basic/smietnisko_diseased_rat/rat = allocate(/mob/living/basic/smietnisko_diseased_rat)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	rat.slow_victim(rat, victim, TRUE)
	TEST_ASSERT(victim.has_status_effect(/datum/status_effect/smietnisko_rat_bite), "The diseased rat's bite did not slow the human")

	rat.adjustBruteLoss(10)
	var/health_before = rat.health
	var/obj/effect/decal/cleanable/vomit/filth = new(rat.loc)
	TEST_ASSERT(rat.eat_filth(filth), "The diseased rat did not eat the vomit")
	TEST_ASSERT(QDELETED(filth), "The eaten vomit is still there")
	TEST_ASSERT(rat.health > health_before, "Eating filth did not heal the rat")

	var/turf/mouse_turf = get_step(run_loc_floor_bottom_left, NORTH)
	var/mob/living/basic/mouse/smietnisko_cancer/mouse = new(mouse_turf)
	TEST_ASSERT_EQUAL(lowertext(mouse.color), "#90ee90", "The cancer mouse is not green")
	mouse.death()
	var/obj/item/food/deadmouse/corpse = locate() in mouse_turf
	TEST_ASSERT(corpse, "The cancer mouse left no body")
	TEST_ASSERT_EQUAL(corpse.name, "martwa rakowa mysz", "The cancer mouse body is not marked")
	var/obj/item/stack/sheet/mineral/uranium/uranium = locate() in mouse_turf
	TEST_ASSERT(uranium, "The cancer mouse left no uranium")
	qdel(uranium)
	qdel(corpse)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
