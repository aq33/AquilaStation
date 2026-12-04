// AQUILA - testy fauny planet: grupa lod (aquila/code/modules/planets/fauna/lod/)
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Every mob of the ice group spawns with a Polish name, existing living and dead sprites and an AI, and dies cleanly
/datum/unit_test/planet_fauna_lod_spawns

/datum/unit_test/planet_fauna_lod_spawns/Run()
	var/static/list/mob_names = list(
		/mob/living/basic/pet/fox/icemoon = "lis lodowy",
		/mob/living/basic/pet/fox/arctic = "lis polarny",
		/mob/living/basic/samak = "samak",
		/mob/living/basic/samak/alt = "samak",
		/mob/living/basic/yeti = "kosmiczny yeti",
		/mob/living/basic/yeti/super = "superkosmiczny yeti",
		/mob/living/basic/pet/penguin/grenade = "pingwin z granatem",
		/mob/living/basic/stoat = "gronostaj",
		/mob/living/basic/stoat/kit = "młody gronostaj",
		/mob/living/basic/mining/legion/lesser = "motłoch",
		/mob/living/basic/mining/legion/lesser/snow = "motłoch śnieżny",
		/mob/living/basic/mining/lobstrosity/juvenile = "młode arktyczne homarzysko",
	)
	for(var/mob_type in mob_names)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] deleted itself right after spawning")
		TEST_ASSERT(creature.ai_controller, "[mob_type] has no AI controller")
		TEST_ASSERT_EQUAL(creature.name, mob_names[mob_type], "[mob_type] has a wrong name")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_living), "[mob_type] has no living sprite [creature.icon_living]")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] has no dead sprite [creature.icon_dead]")
		if(creature.can_be_held)
			TEST_ASSERT(icon_exists(creature.held_lh, creature.held_state), "[mob_type] has no held sprite [creature.held_state]")
		creature.ai_controller.set_ai_status(AI_STATUS_OFF)
		if(istype(creature, /mob/living/basic/pet/penguin/grenade))
			// It blows up when it dies
			qdel(creature)
			continue
		creature.death()
		TEST_ASSERT(QDELETED(creature) || creature.stat == DEAD, "[mob_type] did not die")
		if(!QDELETED(creature))
			qdel(creature)
	for(var/mob/living/carbon/monkey/corpse in run_loc_floor_top_right)
		qdel(corpse)

/// The yeti punches a new target out for 2 s, bites limbs off and devours the helpless, who fall out when it dies
/datum/unit_test/planet_fauna_lod_yeti

/datum/unit_test/planet_fauna_lod_yeti/Run()
	var/mob/living/basic/yeti/yeti = allocate(/mob/living/basic/yeti, run_loc_floor_bottom_left)
	yeti.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(yeti.pre_attack(yeti, victim) & COMPONENT_HOSTILE_NO_ATTACK, "The yeti did not punch out a new target")
	TEST_ASSERT(victim.IsParalyzed(), "The yeti's punch did not stun")
	TEST_ASSERT(victim.AmountParalyzed() <= 2 SECONDS, "The yeti's punch stuns for longer than 2 s")
	TEST_ASSERT(!yeti.pre_attack(yeti, victim), "The yeti punched the same target out twice")
	var/limbs_before = length(victim.bodyparts)
	TEST_ASSERT(yeti.bite_off_limb(victim), "The yeti could not bite off a limb")
	TEST_ASSERT_EQUAL(length(victim.bodyparts), limbs_before - 1, "The yeti's bite did not take a limb")
	var/datum/component/devour/devour = yeti.GetComponent(/datum/component/devour)
	TEST_ASSERT(devour, "The yeti cannot devour")
	// Stojącego nie połyka, powalonego (sparaliżowanego) tak
	var/mob/living/carbon/human/standing = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, NORTH))
	devour.on_attack(yeti, standing, TRUE)
	TEST_ASSERT(!devour.devouring, "The yeti started devouring a standing target")
	standing.Paralyze(5 SECONDS)
	devour.on_attack(yeti, standing, TRUE)
	TEST_ASSERT(devour.devouring, "The yeti did not start devouring a knocked down target")
	devour.finish_devour(standing)
	TEST_ASSERT_EQUAL(standing.loc, yeti, "The yeti did not devour the knocked down target")
	victim.death()
	devour.on_attack(yeti, victim, TRUE)
	devour.finish_devour(victim)
	TEST_ASSERT_EQUAL(victim.loc, yeti, "The yeti did not devour its helpless target")
	yeti.death()
	TEST_ASSERT(isturf(victim.loc), "The devoured body did not fall out of the dead yeti")
	TEST_ASSERT(yeti.damage_coeff[BURN] > 1, "Fire is not extra harmful to the yeti")

/// The samak hunts only when hungry and eats animal corpses next to it
/datum/unit_test/planet_fauna_lod_samak

/datum/unit_test/planet_fauna_lod_samak/Run()
	var/mob/living/basic/samak/samak = allocate(/mob/living/basic/samak, run_loc_floor_bottom_left)
	samak.ai_controller.set_ai_status(AI_STATUS_OFF)
	samak.hunger = 0
	samak.update_hunger()
	TEST_ASSERT(!samak.ai_controller.blackboard["BB_lod_samak_hungry"], "A fed samak hunts")
	samak.hunger = 600
	samak.update_hunger()
	TEST_ASSERT(samak.ai_controller.blackboard["BB_lod_samak_hungry"], "A starving samak does not hunt")
	var/mob/living/basic/crab/prey = allocate(/mob/living/basic/crab, get_step(run_loc_floor_bottom_left, NORTH))
	prey.death()
	samak.eat_corpses()
	TEST_ASSERT(QDELETED(prey), "The samak did not eat the corpse next to it")
	TEST_ASSERT(samak.hunger < 600, "Eating did not sate the samak")
	TEST_ASSERT(locate(/obj/effect/decal/remains/xeno) in get_step(run_loc_floor_bottom_left, NORTH), "The samak left no bones")
	// Ciało gracza zostaje do wskrzeszenia
	var/mob/living/basic/crab/player_body = allocate(/mob/living/basic/crab, get_step(run_loc_floor_bottom_left, EAST))
	player_body.mind_initialize()
	player_body.death()
	samak.eat_corpses()
	TEST_ASSERT(!QDELETED(player_body), "The samak ate the body of a player")
	TEST_ASSERT(samak.getarmor(null, "melee") > 0, "The samak has no armour against melee")

/// The grenade penguin is armed by using it in hand; the stoat steals a loose item; the snow rabble regenerates and leaves
/// a monkey; the juvenile arctic lobstrosity grows into the adult and lets other juveniles through
/datum/unit_test/planet_fauna_lod_mechanics

/datum/unit_test/planet_fauna_lod_mechanics/Run()
	var/mob/living/carbon/human/holder_user = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/basic/pet/penguin/grenade/penguin = allocate(/mob/living/basic/pet/penguin/grenade, run_loc_floor_bottom_left)
	penguin.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/obj/item/clothing/head/mob_holder/holder = new(run_loc_floor_bottom_left, penguin, penguin.held_state, penguin.head_icon, penguin.held_lh, penguin.held_rh, penguin.worn_slot_flags)
	TEST_ASSERT_EQUAL(penguin.current_holder, holder, "The grenade penguin does not notice being picked up")
	SEND_SIGNAL(holder, COMSIG_ITEM_ATTACK_SELF, holder_user)
	TEST_ASSERT(penguin.fuse_timer, "Using the held grenade penguin did not arm it")
	deltimer(penguin.fuse_timer)
	penguin.fuse_timer = null
	holder.release()
	TEST_ASSERT(isnull(penguin.current_holder), "The released grenade penguin still listens to its holder")
	qdel(penguin)

	var/mob/living/basic/stoat/stoat = allocate(/mob/living/basic/stoat, run_loc_floor_top_right)
	stoat.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/obj/item/card/id/loot = allocate(/obj/item/card/id, get_step(run_loc_floor_top_right, WEST))
	var/datum/ai_planning_subtree/lod_steal_item/theft = new
	TEST_ASSERT_EQUAL(theft.pick_loot(stoat.ai_controller), loot, "The stoat does not go for the loose ID card")
	stoat.ai_controller.set_blackboard_key("BB_lod_steal_target", loot)
	var/datum/ai_behavior/pick_up_item/pickup = GET_AI_BEHAVIOR(/datum/ai_behavior/pick_up_item)
	pickup.perform(1, stoat.ai_controller, "BB_lod_steal_target", BB_SIMPLE_CARRY_ITEM)
	TEST_ASSERT_EQUAL(loot.loc, stoat, "The stoat did not take the ID card")
	stoat.death()
	TEST_ASSERT(isturf(loot.loc), "The dead stoat did not drop its loot")
	qdel(theft)
	var/mob/living/basic/stoat/kit/kit = allocate(/mob/living/basic/stoat/kit, run_loc_floor_top_right)
	var/datum/component/growth_and_differentiation/kit_growth = kit.GetComponent(/datum/component/growth_and_differentiation)
	TEST_ASSERT(kit_growth, "The stoat kit does not grow up")
	TEST_ASSERT(isnull(kit_growth.growth_probability), "The stoat kit also grows by chance and skips its 20 minutes")

	var/mob/living/basic/mining/legion/lesser/snow/rabble = allocate(/mob/living/basic/mining/legion/lesser/snow, run_loc_floor_bottom_left)
	rabble.ai_controller.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(rabble.GetComponent(/datum/component/appearance_on_aggro), "The snow rabble does not hide as snow")
	var/datum/component/lod_regenerator/regenerator = rabble.GetComponent(/datum/component/lod_regenerator)
	TEST_ASSERT(regenerator, "The rabble does not regenerate")
	rabble.adjustBruteLoss(20)
	regenerator.tick(1)
	var/hurt_health = rabble.health
	regenerator.last_hurt_time = world.time - 10 SECONDS
	regenerator.tick(1)
	TEST_ASSERT(rabble.health > hurt_health, "The rabble did not regenerate after being left alone")
	rabble.death()
	TEST_ASSERT(locate(/mob/living/carbon/monkey) in run_loc_floor_bottom_left, "The rabble left no monkey behind")
	for(var/mob/living/carbon/monkey/corpse in run_loc_floor_bottom_left)
		qdel(corpse)

	var/mob/living/basic/mining/lobstrosity/juvenile/first = allocate(/mob/living/basic/mining/lobstrosity/juvenile, run_loc_floor_top_right)
	var/mob/living/basic/mining/lobstrosity/juvenile/second = allocate(/mob/living/basic/mining/lobstrosity/juvenile, get_step(run_loc_floor_top_right, SOUTH))
	first.ai_controller.set_ai_status(AI_STATUS_OFF)
	second.ai_controller.set_ai_status(AI_STATUS_OFF)
	TEST_ASSERT(first.CanAllowThrough(second, get_turf(first)), "Juvenile lobstrosities do not swarm through each other")
	first.befriend(holder_user)
	first.grow_up()
	var/mob/living/basic/mining/lobstrosity/adult = locate(/mob/living/basic/mining/lobstrosity) in run_loc_floor_top_right
	TEST_ASSERT(adult && !istype(adult, /mob/living/basic/mining/lobstrosity/juvenile), "The juvenile arctic lobstrosity did not grow up")
	TEST_ASSERT(holder_user in adult.ai_controller.blackboard[BB_FRIENDS_LIST], "The grown lobstrosity forgot its friends")
	qdel(adult)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
