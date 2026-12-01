// AQUILA - testy fauny planet: grupa pole (aquila/code/modules/planets/fauna/pole/)
// Makra TEST_ASSERT* są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc test modularny ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Każdy mob grupy pole powstaje z polską nazwą, ikonami i AI, i umiera bez runtime'ów; drony mają losową nazwę „Dron XX-N”
/datum/unit_test/planet_fauna_pole_spawn

/datum/unit_test/planet_fauna_pole_spawn/Run()
	var/static/list/mob_names = list(
		/mob/living/basic/syndicate_drone = "Dron SC-",
		/mob/living/basic/syndicate_drone/hunter_killer = "Dron HK-",
		/mob/living/basic/syndicate_drone/artillery = "Dron AR-",
		/mob/living/basic/syndicate_drone/railgun = "Dron X-",
		/mob/living/basic/syndicate_drone/salvage = "Dron CR-",
		/mob/living/basic/bot/secbot/ed209/syndicate = "Robot ED-209(+1) Syndykatu",
		/mob/living/basic/trooper/looter/ranged/space = "szabrownik rozbiórkowy",
		/mob/living/basic/trooper/looter/ranged/space/laser = "szabrownik rozbiórkowy z laserem",
		/mob/living/basic/snake/banded = "wąż pasiasty",
		/mob/living/basic/snake/banded/harmless = "wąż pasiasty",
	)
	var/runtimes_before = GLOB.total_runtimes
	for(var/mob_type in mob_names)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] usunął się zaraz po pojawieniu")
		TEST_ASSERT(findtext(creature.name, mob_names[mob_type]), "[mob_type] ma złą nazwę: [creature.name]")
		TEST_ASSERT(creature.ai_controller, "[mob_type] nie ma kontrolera AI")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_state), "[mob_type] nie ma stanu ikony [creature.icon_state]")
		if(creature.icon_dead)
			TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] nie ma martwego stanu ikony [creature.icon_dead]")
		creature.death()
		if(!QDELETED(creature))
			qdel(creature)
	for(var/atom/movable/leftover in run_loc_floor_top_right)
		if(isitem(leftover) || istype(leftover, /obj/effect/decal/cleanable))
			qdel(leftover)
	TEST_ASSERT_EQUAL(GLOB.total_runtimes, runtimes_before, "Tworzenie i zabijanie fauny pola wywołało runtime'y")

/// Dron po śmierci pokazuje rozpad, a potem znika i zostawia szczątki z łupem; railgun zostawia holoczip
/datum/unit_test/planet_fauna_pole_drone_death

/datum/unit_test/planet_fauna_pole_drone_death/Run()
	var/mob/living/basic/syndicate_drone/railgun/drone = new(run_loc_floor_bottom_left)
	drone.death()
	TEST_ASSERT(!QDELETED(drone), "Dron zniknął bez animacji rozpadu")
	TEST_ASSERT_EQUAL(drone.icon_state, drone.icon_dead, "Martwy dron nie ma stanu rozpadu")
	drone.fall_apart()
	TEST_ASSERT(QDELETED(drone), "Dron nie zniknął po rozpadzie")
	TEST_ASSERT(locate(/obj/effect/decal/cleanable/robot_debris) in run_loc_floor_bottom_left, "Dron nie zostawił szczątków")
	TEST_ASSERT(locate(/obj/item/holochip) in run_loc_floor_bottom_left, "Dron z railgunem nie zostawił holoczipa")
	for(var/atom/movable/leftover in run_loc_floor_bottom_left)
		if(isitem(leftover) || istype(leftover, /obj/effect/decal/cleanable))
			qdel(leftover)

/// Promień railguna przebija wszystkie moby na linii
/datum/unit_test/planet_fauna_pole_railgun

/datum/unit_test/planet_fauna_pole_railgun/Run()
	var/mob/living/basic/syndicate_drone/railgun/drone = allocate(/mob/living/basic/syndicate_drone/railgun, run_loc_floor_bottom_left)
	drone.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/turf/first_spot = get_step(run_loc_floor_bottom_left, EAST)
	var/turf/second_spot = get_step(first_spot, EAST)
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human, first_spot)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human, second_spot)
	var/obj/item/projectile/rail = drone.fire_rail(get_step(second_spot, EAST))
	TEST_ASSERT(rail, "Dron nie wystrzelił z railguna")
	// Hitscan przy przeciążonym ticku (TICK_CHECK) dokańcza lot w następnym ticku, tu dopychamy go od razu
	for(var/i in 1 to 30)
		if(QDELETED(rail) || !isturf(rail.loc))
			break
		rail.process_hitscan()
	TEST_ASSERT(first.health < first.maxHealth, "Promień railguna nie trafił pierwszego celu")
	TEST_ASSERT(second.health < second.maxHealth, "Promień railguna nie przebił pierwszego celu")

/// Dron złomiarski tnie skałę na drodze (kopie ją)
/datum/unit_test/planet_fauna_pole_salvage_drill

/datum/unit_test/planet_fauna_pole_salvage_drill/Run()
	var/mob/living/basic/syndicate_drone/salvage/drone = allocate(/mob/living/basic/syndicate_drone/salvage, run_loc_floor_bottom_left)
	drone.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/turf/rock_spot = get_step(run_loc_floor_bottom_left, NORTH)
	var/original_type = rock_spot.type
	rock_spot.ChangeTurf(/turf/closed/mineral)
	drone.melee_attack(rock_spot, ignore_cooldown = TRUE)
	var/drilled = !istype(rock_spot, /turf/closed/mineral)
	rock_spot.ChangeTurf(original_type)
	for(var/obj/item/leftover in rock_spot)
		qdel(leftover)
	TEST_ASSERT(drilled, "Dron złomiarski nie przekopał skały")

/// ED-209 Syndykatu idzie drzewem zachowań, oddaje napastnikowi, nie aresztuje i sam wypatruje cel
/datum/unit_test/planet_fauna_pole_ed209

/datum/unit_test/planet_fauna_pole_ed209/Run()
	var/mob/living/basic/bot/secbot/ed209/syndicate/bot = allocate(/mob/living/basic/bot/secbot/ed209/syndicate, run_loc_floor_bottom_left)
	TEST_ASSERT(bot.ai_controller.uses_behavior_tree(), "ED-209 Syndykatu nie ma drzewa zachowań")
	bot.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	bot.retaliate(attacker)
	TEST_ASSERT_EQUAL(bot.ai_controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET], attacker, "ED-209 nie oddaje napastnikowi")
	TEST_ASSERT(!bot.is_valid_work_target(attacker), "ED-209 Syndykatu chce aresztować")

	bot.ai_controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	var/datum/bt_node/ai_behavior/ed209_syndicate_combat/leaf = new
	leaf.perform(1, bot.ai_controller)
	TEST_ASSERT_EQUAL(bot.ai_controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET], attacker, "ED-209 nie wypatrzył celu")
	qdel(leaf)

/// Groźny wąż pasiasty wstrzykuje cyjanek, niegroźny mleko
/datum/unit_test/planet_fauna_pole_banded_snake

/datum/unit_test/planet_fauna_pole_banded_snake/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/basic/snake/banded/snake = allocate(/mob/living/basic/snake/banded, get_step(run_loc_floor_bottom_left, EAST))
	snake.ai_controller.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(!snake.is_harmless(), "Groźny wąż uważa się za niegroźnego")
	snake.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(victim.reagents.has_reagent(/datum/reagent/toxin/cyanide), "Wąż pasiasty nie wstrzyknął cyjanku")

	var/mob/living/carbon/human/second_victim = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/mob/living/basic/snake/banded/harmless/harmless = allocate(/mob/living/basic/snake/banded/harmless, get_step(run_loc_floor_top_right, WEST))
	harmless.ai_controller.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(harmless.is_harmless(), "Niegroźny wąż uważa się za groźnego")
	harmless.melee_attack(second_victim, ignore_cooldown = TRUE)
	TEST_ASSERT(second_victim.reagents.has_reagent(/datum/reagent/consumable/milk), "Niegroźny wąż nie wstrzyknął mleka")
	TEST_ASSERT(!second_victim.reagents.has_reagent(/datum/reagent/toxin/cyanide), "Niegroźny wąż wstrzyknął cyjanek")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
