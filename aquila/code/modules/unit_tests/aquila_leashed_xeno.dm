// AQUILA - xenomorph on a leash (idea of cmss13-devs/cmss13#11199): incubator, control headphones, commands, turning feral
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// An embryo in the incubator hatches into an obedient xenomorph that follows and attacks on command, and turns feral without its leash
/datum/unit_test/aquila_leashed_xeno

/datum/unit_test/aquila_leashed_xeno/Run()
	var/turf/origin = run_loc_floor_bottom_left
	var/obj/machinery/xeno_incubator/incubator = allocate(/obj/machinery/xeno_incubator, origin)
	var/obj/item/organ/body_egg/alien_embryo/embryo = allocate(/obj/item/organ/body_egg/alien_embryo, get_step(origin, NORTH))

	// Switched off by an admin, the incubator takes no embryo
	GLOB.leashed_xenos_allowed = FALSE
	TEST_ASSERT(!incubator.insert_embryo(embryo), "The incubator took an embryo with incubation switched off")
	GLOB.leashed_xenos_allowed = TRUE

	TEST_ASSERT(incubator.insert_embryo(embryo), "The incubator did not take a removed embryo")
	TEST_ASSERT_EQUAL(embryo.loc, incubator, "The embryo is not inside the incubator")
	// Half the time: still growing, nothing hatched
	incubator.process(incubator.incubation_time / 20)
	TEST_ASSERT(!(locate(/mob/living/basic/alien/leashed) in origin), "The xenomorph hatched before the incubation time")
	// The rest of it (process() takes seconds)
	incubator.process(incubator.incubation_time / 10)
	var/mob/living/basic/alien/leashed/xeno = locate() in origin
	var/obj/item/clothing/ears/headphones/xeno_control/remote = locate() in origin
	TEST_ASSERT(xeno, "No obedient xenomorph came out of the incubator")
	allocated += xeno
	TEST_ASSERT(remote, "No control headphones came out of the incubator")
	allocated += remote
	TEST_ASSERT(QDELETED(embryo), "The embryo is still there after hatching")
	TEST_ASSERT(isnull(incubator.embryo), "The incubator still holds an embryo")

	// Mindless and out of the hive: no player, no ghost role, no potion, no xenomorph faction
	TEST_ASSERT(!xeno.playable, "The obedient xenomorph is a ghost role")
	TEST_ASSERT(isnull(xeno.key), "The obedient xenomorph has a player")
	TEST_ASSERT_EQUAL(xeno.sentience_type, SENTIENCE_BOSS, "A sentience potion works on the obedient xenomorph")
	TEST_ASSERT(!(FACTION_ALIEN in xeno.faction), "The obedient xenomorph sides with the hive")
	TEST_ASSERT(xeno.GetComponent(/datum/component/obeys_commands), "The obedient xenomorph takes no commands")
	TEST_ASSERT(xeno.check_leash(), "A fresh xenomorph turned feral before anyone put the headphones on")

	// The first wearer of the headphones commands it
	var/mob/living/carbon/human/scientist = allocate(/mob/living/carbon/human, get_step(origin, EAST))
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(get_step(origin, EAST), EAST))
	TEST_ASSERT(scientist.equip_to_slot_if_possible(remote, ITEM_SLOT_EARS), "The scientist could not put the headphones on")
	TEST_ASSERT(scientist in xeno.ai_controller.blackboard[BB_FRIENDS_LIST], "Wearing the headphones did not make the scientist its master")
	scientist.say("za mną")
	TEST_ASSERT(istype(xeno.ai_controller.blackboard[BB_ACTIVE_PET_COMMAND], /datum/pet_command/follow), "Saying the follow command did not make it active")
	TEST_ASSERT_EQUAL(xeno.ai_controller.blackboard[BB_CURRENT_PET_TARGET], scientist, "The xenomorph does not follow the scientist")

	// Pointing out a target makes it attack that target
	var/datum/component/obeys_commands/obedience = xeno.GetComponent(/datum/component/obeys_commands)
	var/datum/pet_command/attack/attack = obedience.available_commands["Atakuj"]
	TEST_ASSERT(attack, "The xenomorph has no attack command")
	attack.try_activate_command(scientist, radial_command = FALSE)
	TEST_ASSERT(attack.on_target_set(scientist, victim), "The xenomorph refused the pointed target")
	TEST_ASSERT_EQUAL(xeno.ai_controller.blackboard[BB_CURRENT_PET_TARGET], victim, "The attack command did not set the pointed target")
	xeno.ai_controller.SelectBehaviors(1)
	TEST_ASSERT(xeno.ai_controller.current_behaviors[GET_AI_BEHAVIOR(/datum/ai_behavior/basic_melee_attack)], "The xenomorph does not go for the pointed target")
	// Its master cannot be a target
	TEST_ASSERT(!attack.on_target_set(scientist, scientist), "The xenomorph agreed to attack its master")

	// The "Wróć" command sends it back to the incubator
	scientist.say("wróć")
	TEST_ASSERT(istype(xeno.ai_controller.blackboard[BB_ACTIVE_PET_COMMAND], /datum/pet_command/leashed_xeno_return), "Saying the return command did not make it active")
	TEST_ASSERT_EQUAL(xeno.ai_controller.blackboard[BB_CURRENT_PET_TARGET], origin, "The return command does not lead back to the incubator")

	// Breaking the control headset turns it feral: no commands, no master, the hunter AI and everyone a target
	xeno.break_control_headset()
	TEST_ASSERT(xeno.feral, "A broken control headset did not turn the xenomorph feral")
	TEST_ASSERT_EQUAL(xeno.ai_controller?.type, /datum/ai_controller/basic_controller/alien, "The feral xenomorph kept the obedient AI")
	TEST_ASSERT(!xeno.GetComponent(/datum/component/obeys_commands), "The feral xenomorph still takes commands")
	TEST_ASSERT(!xeno.faction.Find(REF(scientist)), "The feral xenomorph still counts the scientist as a friend")
	var/datum/targeting_strategy/targeter = GET_TARGETING_STRATEGY(xeno.ai_controller.blackboard[BB_TARGETING_STRATEGY])
	TEST_ASSERT(targeter.can_attack(xeno, scientist), "The feral xenomorph spares its former master")
	scientist.say("zostań")
	TEST_ASSERT(isnull(xeno.ai_controller.blackboard[BB_ACTIVE_PET_COMMAND]), "The feral xenomorph obeyed a command")

	// A second xenomorph: its master throwing the headphones away turns it feral too
	var/mob/living/basic/alien/leashed/second = allocate(/mob/living/basic/alien/leashed, get_step(origin, NORTH))
	var/obj/item/clothing/ears/headphones/xeno_control/second_remote = allocate(/obj/item/clothing/ears/headphones/xeno_control, get_step(origin, NORTH))
	second.link_remote(second_remote)
	TEST_ASSERT(victim.equip_to_slot_if_possible(second_remote, ITEM_SLOT_EARS), "The second master could not put the headphones on")
	TEST_ASSERT(second.check_leash(), "The second xenomorph turned feral with its master wearing the headphones")
	victim.dropItemToGround(second_remote)
	TEST_ASSERT(!(victim in second.ai_controller?.blackboard[BB_FRIENDS_LIST]), "Taking the headphones off left the master in command")
	TEST_ASSERT(!second.check_leash(), "Losing the headphones did not turn the xenomorph feral")
	TEST_ASSERT(second.feral, "The second xenomorph is not feral")

	// A third one: its master dying turns it feral
	var/mob/living/basic/alien/leashed/third = allocate(/mob/living/basic/alien/leashed, get_step(origin, NORTHEAST))
	var/obj/item/clothing/ears/headphones/xeno_control/third_remote = allocate(/obj/item/clothing/ears/headphones/xeno_control, get_step(origin, NORTH))
	third.link_remote(third_remote)
	var/mob/living/carbon/human/doomed = allocate(/mob/living/carbon/human, get_step(origin, NORTH))
	TEST_ASSERT(doomed.equip_to_slot_if_possible(third_remote, ITEM_SLOT_EARS), "The third master could not put the headphones on")
	doomed.death()
	TEST_ASSERT(!third.check_leash(), "The death of its master did not turn the xenomorph feral")

/datum/unit_test/aquila_leashed_xeno/Destroy()
	GLOB.leashed_xenos_allowed = TRUE
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
