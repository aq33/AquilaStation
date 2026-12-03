// AQUILA - testy fauny planet: grupa dzungla
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Every jungle animal spawns with an AI, a name of its own and existing sprites, and dies without a runtime
/datum/unit_test/planet_fauna_dzungla_spawns

/datum/unit_test/planet_fauna_dzungla_spawns/Run()
	var/static/list/mob_types = list(
		/mob/living/basic/diyaab,
		/mob/living/basic/shantak,
		/mob/living/basic/shantak/alt,
		/mob/living/basic/shantak/leader,
		/mob/living/basic/dzungla_critter/yithian,
		/mob/living/basic/dzungla_critter/tindalos,
		/mob/living/basic/dzungla_critter/amaros,
		/mob/living/basic/maneater,
		/mob/living/basic/plant_mutant,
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

/// Diyaabs call the pack on whoever they fight and can be shorn; the shantak leader rallies and mends its pack
/datum/unit_test/planet_fauna_dzungla_packs

/datum/unit_test/planet_fauna_dzungla_packs/Run()
	var/mob/living/basic/diyaab/calling = allocate(/mob/living/basic/diyaab, run_loc_floor_bottom_left)
	var/mob/living/basic/diyaab/packmate = allocate(/mob/living/basic/diyaab, get_step(run_loc_floor_bottom_left, NORTH))
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	packmate.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/datum/ai_controller/controller = calling.ai_controller
	controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, victim)
	controller.ProcessBehavior(1, GET_AI_BEHAVIOR(/datum/ai_behavior/call_reinforcements))
	TEST_ASSERT(victim in packmate.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST], "A diyaab did not call its pack on its prey")
	calling.shear()
	TEST_ASSERT(calling.sheared, "The diyaab was not shorn")
	TEST_ASSERT(locate(/obj/item/stack/sheet/cotton/wool) in calling.loc, "Shearing a diyaab dropped no wool")

	var/turf/top = run_loc_floor_top_right
	var/mob/living/basic/shantak/leader/leader = allocate(/mob/living/basic/shantak/leader, top)
	var/mob/living/basic/shantak/follower = allocate(/mob/living/basic/shantak, get_step(top, WEST))
	leader.ai_controller.set_ai_status(AI_STATUS_OFF)
	follower.ai_controller.set_ai_status(AI_STATUS_OFF)
	follower.ai_controller.clear_blackboard_key("BB_dzungla_herd_leader")
	TEST_ASSERT(leader.rally.rally_pack() >= 1, "The shantak leader rallied nobody")
	TEST_ASSERT_EQUAL(follower.ai_controller.blackboard["BB_dzungla_herd_leader"], leader, "The shantak does not follow its leader")
	follower.adjustBruteLoss(20)
	var/health_before = follower.health
	SEND_SIGNAL(leader, COMSIG_LIVING_LIFE, 1, 1)
	TEST_ASSERT(follower.health > health_before, "The shantak leader's aura did not mend its pack")

/// The amaros heals one creature and then everyone around
/datum/unit_test/planet_fauna_dzungla_amaros

/datum/unit_test/planet_fauna_dzungla_amaros/Run()
	var/mob/living/basic/dzungla_critter/amaros/amaros = allocate(/mob/living/basic/dzungla_critter/amaros, run_loc_floor_bottom_left)
	amaros.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/patient = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTH))
	patient.adjustBruteLoss(40)
	other.adjustBruteLoss(40)
	var/before = patient.getBruteLoss()
	TEST_ASSERT(amaros.heal.Trigger(target = patient), "The amaros could not heal a hurt human")
	TEST_ASSERT(patient.getBruteLoss() < before, "The amaros heal did nothing")
	before = other.getBruteLoss()
	TEST_ASSERT(amaros.area_heal.Trigger(), "The amaros could not heal the area")
	TEST_ASSERT(other.getBruteLoss() < before, "The amaros area heal missed a human next to it")

/// The man-eating plant yanks prey to its maw, knocks it out, swallows a helpless victim and lets it fall out when it dies
/datum/unit_test/planet_fauna_dzungla_maneater

/datum/unit_test/planet_fauna_dzungla_maneater/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/basic/maneater/plant = allocate(/mob/living/basic/maneater, start)
	plant.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, locate(start.x + 3, start.y, start.z))
	TEST_ASSERT(plant.vines.Trigger(target = victim), "The plant could not throw its vines")
	// Kolejne kroki przyciągania idą na timerach co 0,2 s: wywołujemy je od razu, bez czekania
	for(var/i in 1 to plant.vines.vine_range)
		plant.vines.pull_step(victim)
	TEST_ASSERT(get_dist(plant, victim) <= 1, "The vines did not pull the victim to the plant")
	TEST_ASSERT_EQUAL(plant.loc, start, "The rooted plant moved")

	plant.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(victim.IsUnconscious(), "The bite did not knock the victim out")
	var/datum/component/devour/devour = plant.GetComponent(/datum/component/devour)
	var/max_before = plant.maxHealth
	devour.finish_devour(victim)
	TEST_ASSERT_EQUAL(victim.loc, plant, "The plant did not swallow the helpless victim")
	TEST_ASSERT(plant.maxHealth > max_before, "Swallowing a victim did not make the plant grow")
	// Pnącza nie przeciągają przez okno
	var/mob/living/carbon/human/behind_glass = allocate(/mob/living/carbon/human, locate(start.x, start.y + 3, start.z))
	allocate(/obj/structure/window/fulltile, locate(start.x, start.y + 2, start.z))
	for(var/i in 1 to plant.vines.vine_range)
		plant.vines.pull_step(behind_glass)
	TEST_ASSERT_EQUAL(behind_glass.y, start.y + 3, "The vines pulled the victim through a window")
	plant.death()
	TEST_ASSERT(isturf(victim.loc), "The swallowed victim did not fall out of the dead plant")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
