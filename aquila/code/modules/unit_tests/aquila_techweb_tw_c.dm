// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - tarcza balistyczna: pocisk niszczy ją dużo słabiej niż cios o tej samej sile
/datum/unit_test/aquila_ballistic_shield

/datum/unit_test/aquila_ballistic_shield/Run()
	var/mob/living/carbon/human/owner = allocate(/mob/living/carbon/human)
	var/obj/item/shield/ballistic/shield = allocate(/obj/item/shield/ballistic)
	owner.put_in_active_hand(shield)
	TEST_ASSERT(shield.block_flags & BLOCKING_PROJECTILE, "The ballistic shield does not block projectiles")

	var/obj/item/projectile/bullet/bullet = allocate(/obj/item/projectile/bullet)
	bullet.damage = 20
	bullet.damage_type = BRUTE
	var/before = shield.obj_integrity
	shield.on_block(owner, bullet, "pocisk", 20, PROJECTILE_ATTACK)
	var/projectile_loss = before - shield.obj_integrity

	var/obj/item/storage/toolbox/toolbox = allocate(/obj/item/storage/toolbox)
	before = shield.obj_integrity
	shield.on_block(owner, toolbox, "skrzynka", 20, MELEE_ATTACK)
	var/melee_loss = before - shield.obj_integrity

	TEST_ASSERT(projectile_loss > 0, "A bullet did no damage to the shield")
	TEST_ASSERT(melee_loss > projectile_loss * 2, "A melee hit ([melee_loss]) did not wear the shield much more than a bullet ([projectile_loss])")

/// Człowiek, któremu test podstawia statek z get_overmap()
/mob/living/carbon/human/aquila_explorer_pin_probe
	var/obj/structure/overmap/probe_ship

/mob/living/carbon/human/aquila_explorer_pin_probe/get_overmap(failsafe = FALSE)
	return probe_ship

/// AQUILA - iglica „tylko poza okrętem” nie strzela na okręcie głównym ani górniczym, strzela na obcym statku i poza statkami
/datum/unit_test/aquila_explorer_pin
	/// Statek testu; rola wraca na zwykłą przed usunięciem, bo usunięty statek z MAIN_OVERMAP kończy rundę
	var/obj/structure/overmap/probe_ship

/datum/unit_test/aquila_explorer_pin/Run()
	var/mob/living/carbon/human/aquila_explorer_pin_probe/user = allocate(/mob/living/carbon/human/aquila_explorer_pin_probe)
	var/obj/item/firing_pin/explorer/pin = allocate(/obj/item/firing_pin/explorer)
	TEST_ASSERT(pin.pin_auth(user), "The pin does not fire off any ship")

	probe_ship = allocate(/obj/structure/overmap/syndicate/ai/gunboat/aquila_comms_probe)
	user.probe_ship = probe_ship
	probe_ship.role = NORMAL_OVERMAP
	var/on_foreign = pin.pin_auth(user)
	probe_ship.role = MAIN_MINING_SHIP
	var/on_mining = pin.pin_auth(user)
	probe_ship.role = MAIN_OVERMAP
	var/on_main = pin.pin_auth(user)
	probe_ship.role = NORMAL_OVERMAP
	user.probe_ship = null
	TEST_ASSERT(on_foreign, "The pin does not fire on a foreign ship")
	TEST_ASSERT(!on_mining, "The pin fires on the mining ship")
	TEST_ASSERT(!on_main, "The pin fires on the main ship")

/datum/unit_test/aquila_explorer_pin/Destroy()
	if(probe_ship)
		probe_ship.role = NORMAL_OVERMAP
	probe_ship = null
	return ..()

/// AQUILA - komora przesłuchań wpaja frazę, a wyzwalacz reaguje na nią także z polskimi literami, tylko na całe słowa
/datum/unit_test/aquila_hypnochair

/datum/unit_test/aquila_hypnochair/Run()
	var/obj/machinery/hypnochair/chair = allocate(/obj/machinery/hypnochair)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human)
	chair.close_machine(victim)
	TEST_ASSERT(chair.occupant == victim, "The chair did not take the person in")

	chair.set_phrase("  żółta róża  ")
	TEST_ASSERT(chair.trigger_phrase == "żółta róża", "The trigger phrase was not trimmed: '[chair.trigger_phrase]'")
	chair.interrogate()
	TEST_ASSERT(chair.interrogating, "The interrogation did not start")
	TEST_ASSERT(HAS_TRAIT(victim, TRAIT_DEAF), "The person in the chair is not deafened during the interrogation")
	deltimer(chair.timerid)
	chair.finish_interrogation()
	TEST_ASSERT(!chair.interrogating, "The interrogation did not finish")
	TEST_ASSERT(!HAS_TRAIT(victim, TRAIT_DEAF), "The person stayed deaf after the interrogation")
	TEST_ASSERT(!chair.trigger_phrase, "The chair kept the trigger phrase after the interrogation")
	TEST_ASSERT(victim.has_trauma_type(/datum/brain_trauma/severe/hypnotic_trigger) || victim.has_trauma_type(/datum/brain_trauma/severe/hypnotic_stupor), "The interrogation left no hypnotic trauma")

	// Wyjście z fotela przed końcem sesji: bez wyzwalacza, ale ślepota i głuchota znikają
	victim.cure_trauma_type(/datum/brain_trauma/severe/hypnotic_trigger, TRAUMA_RESILIENCE_ABSOLUTE)
	victim.cure_trauma_type(/datum/brain_trauma/severe/hypnotic_stupor, TRAUMA_RESILIENCE_ABSOLUTE)
	chair.set_phrase("żółta róża")
	chair.interrogate()
	deltimer(chair.timerid)
	chair.open_machine()
	chair.finish_interrogation()
	TEST_ASSERT(!HAS_TRAIT(victim, TRAIT_DEAF), "The person who left the chair early stayed deaf")
	TEST_ASSERT(!HAS_TRAIT_FROM(victim, TRAIT_BLIND, HYPNOCHAIR_TRAIT), "The person who left the chair early stayed blind")
	TEST_ASSERT(!victim.has_trauma_type(/datum/brain_trauma/severe/hypnotic_trigger), "The person who left the chair early still got the trigger")

	// Przeciągnięcie drugiej osoby nie zamyka jej w zajętym fotelu
	chair.close_machine(victim)
	var/mob/living/carbon/human/dragger = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human)
	chair.MouseDrop_T(second, dragger)
	TEST_ASSERT(chair.occupant == victim, "Dragging a second person onto the occupied chair replaced the occupant")

	chair.open_machine()
	victim.cure_trauma_type(/datum/brain_trauma/severe/hypnotic_trigger, TRAUMA_RESILIENCE_ABSOLUTE)
	var/datum/brain_trauma/severe/hypnotic_trigger/trigger = new("żółta róża")
	victim.gain_trauma(trigger, TRAUMA_RESILIENCE_SURGERY)
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human)

	var/list/hearing_args = list("", speaker, null, "Powiedz Żółta Róża, proszę")
	trigger.handle_hearing(victim, hearing_args)
	TEST_ASSERT(!findtext(hearing_args[HEARING_RAW_MESSAGE], "Róża"), "The trigger phrase was not hidden: [hearing_args[HEARING_RAW_MESSAGE]]")
	TEST_ASSERT(findtext(hearing_args[HEARING_RAW_MESSAGE], "*********"), "The trigger phrase was not replaced: [hearing_args[HEARING_RAW_MESSAGE]]")

	hearing_args = list("", speaker, null, "żółta różańcowa")
	trigger.handle_hearing(victim, hearing_args)
	TEST_ASSERT(hearing_args[HEARING_RAW_MESSAGE] == "żółta różańcowa", "The trigger fired inside a longer word: [hearing_args[HEARING_RAW_MESSAGE]]")

	hearing_args = list("", speaker, null, "nażółta róża")
	trigger.handle_hearing(victim, hearing_args)
	TEST_ASSERT(hearing_args[HEARING_RAW_MESSAGE] == "nażółta róża", "The trigger fired after a Polish letter: [hearing_args[HEARING_RAW_MESSAGE]]")

/// AQUILA - kotwica bluespace z ogniwem zatrzymuje teleport w swoim zasięgu, bez ogniwa albo przy wymuszonym teleporcie nie
/datum/unit_test/aquila_bluespace_anchor

/datum/unit_test/aquila_bluespace_anchor/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/turf/destination = locate(start.x + 1, start.y, start.z)
	var/turf/anchor_turf = locate(start.x + 4, start.y + 4, start.z)
	TEST_ASSERT(isopenturf(destination) && isopenturf(anchor_turf), "The test room is too small")

	var/obj/item/stock_parts/cell/high/cell = allocate(/obj/item/stock_parts/cell/high)
	var/obj/machinery/bluespace_anchor/anchor = allocate(/obj/machinery/bluespace_anchor, anchor_turf, cell)
	TEST_ASSERT(anchor.power_cell == cell && cell.loc == anchor, "The deployed anchor did not take the cell")
	var/mob/living/carbon/human/traveller = allocate(/mob/living/carbon/human, start)

	var/charge_before = cell.charge
	TEST_ASSERT(!do_teleport(traveller, destination, channel = TELEPORT_CHANNEL_BLUESPACE), "A bluespace teleport next to a charged anchor went through")
	TEST_ASSERT(traveller.loc == start, "The anchored person moved anyway")
	TEST_ASSERT(cell.charge == charge_before - anchor.power_usage_per_teleport, "Blocking the teleport used [charge_before - cell.charge] energy instead of [anchor.power_usage_per_teleport]")

	TEST_ASSERT(do_teleport(traveller, destination, channel = TELEPORT_CHANNEL_BLUESPACE, forced = TRUE), "The anchor stopped a forced teleport")
	TEST_ASSERT(do_teleport(traveller, start, channel = TELEPORT_CHANNEL_WORMHOLE), "The anchor stopped a wormhole")

	anchor.set_cell(null)
	TEST_ASSERT(do_teleport(traveller, destination, channel = TELEPORT_CHANNEL_BLUESPACE), "An anchor without a cell stopped the teleport")
	TEST_ASSERT(traveller.loc == destination, "The teleport without an anchor did not move the person")

/// AQUILA - wyrzutnia botów: łączenie multitoolem, odmowa przy żywym nie-bocie, kapsuła po bota na platformie
/datum/unit_test/aquila_botpad

/datum/unit_test/aquila_botpad/Run()
	var/turf/pad_turf = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/machinery/botpad/pad = allocate(/obj/machinery/botpad, pad_turf)
	var/obj/item/botpad_remote/remote = allocate(/obj/item/botpad_remote)
	var/obj/item/multitool/multitool = allocate(/obj/item/multitool)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)

	TEST_ASSERT(!pad.multitool_act(user, multitool), "A closed pad saved itself to the multitool")
	pad.panel_open = TRUE
	TEST_ASSERT(pad.multitool_act(user, multitool) && multitool.buffer == pad, "An open pad did not save itself to the multitool")
	pad.panel_open = FALSE
	TEST_ASSERT(remote.multitool_act(user, multitool), "The remote did not take the pad from the multitool")
	TEST_ASSERT(remote.connected_botpad == pad && pad.connected_remote == remote, "The remote and the pad are not linked")

	var/mob/living/carbon/human/stowaway = allocate(/mob/living/carbon/human, pad_turf)
	remote.try_launch(user)
	TEST_ASSERT(!(locate(/obj/effect/pod_landingzone) in pad_turf), "The pad launched a person")
	qdel(stowaway)

	var/mob/living/basic/bot/cleanbot/bot = allocate(/mob/living/basic/bot/cleanbot, pad_turf)
	remote.try_launch(user)
	var/obj/effect/pod_landingzone/landing = locate(/obj/effect/pod_landingzone) in pad_turf
	var/obj/structure/closet/supplypod/botpod/pod = landing?.pod
	TEST_ASSERT(pad.launched_bot?.resolve() == bot, "The pad did not remember the launched bot")
	TEST_ASSERT(istype(pod), "No bot pod is coming to the pad")
	var/turf/user_turf = get_turf(user)
	var/correct_dropoff = pod.reverse_dropoff_coords[1] == user_turf.x && pod.reverse_dropoff_coords[2] == user_turf.y && pod.reverse_dropoff_coords[3] == user_turf.z
	qdel(landing)
	qdel(pod)
	TEST_ASSERT(correct_dropoff, "The bot pod does not fly to the remote's user")

/// AQUILA - koperta: po zapieczętowaniu nic nie wchodzi i nie wychodzi, po rozerwaniu da się wyjąć dokument, a drugi raz się jej nie zapieczętuje
/datum/unit_test/aquila_paper_biscuit

/datum/unit_test/aquila_paper_biscuit/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/obj/item/folder/biscuit/unsealed/biscuit = allocate(/obj/item/folder/biscuit/unsealed)
	var/obj/item/paper/paper = allocate(/obj/item/paper)
	user.put_in_active_hand(paper)
	biscuit.attackby(paper, user)
	TEST_ASSERT(paper.loc == biscuit, "The open envelope did not take the paper")

	biscuit.seal(user)
	TEST_ASSERT(!biscuit.cracked && biscuit.has_been_sealed, "The envelope did not seal")
	biscuit.remove_item(paper, user)
	TEST_ASSERT(paper.loc == biscuit, "The paper came out of a sealed envelope")
	var/obj/item/paper/second = allocate(/obj/item/paper)
	user.put_in_active_hand(second)
	biscuit.attackby(second, user)
	TEST_ASSERT(second.loc != biscuit, "A sealed envelope took another paper")
	var/list/examined = biscuit.examine(user)
	TEST_ASSERT(!findtext(jointext(examined, ""), "[paper]"), "Examining a sealed envelope gives away what is inside")

	biscuit.crack(user)
	TEST_ASSERT(biscuit.cracked && biscuit.icon_state == "paperbiscuit_cracked", "The envelope did not open")
	biscuit.remove_item(paper, user)
	TEST_ASSERT(paper.loc != biscuit, "The paper did not come out of an opened envelope")
	TEST_ASSERT(biscuit.has_been_sealed, "An opened envelope can be sealed again")

#undef TEST_ASSERT
