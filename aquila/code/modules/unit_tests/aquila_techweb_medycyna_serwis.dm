// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Assertion failed: [message || "No message"] (expected [b], got [a])") }

/// AQUILA - techweb items ported from other codebases (medicine and service): they can be researched and they work
/datum/unit_test/aquila_techweb_medycyna_serwis

/datum/unit_test/aquila_techweb_medycyna_serwis/Run()
	var/list/expected = list(
		"base" = list("mauna_mug", "ticket_machine", "ticket_machine_controller"),
		"biotech" = list("chem_pack", "portable_chem_mixer", "medical_bed"),
		"adv_biotech" = list("defibrillator_mount_charging"),
		"janitor" = list("vacuum_upgrade"),
	)
	for(var/node_id in expected)
		var/datum/techweb_node/node = SSresearch.techweb_node_by_id(node_id)
		for(var/design_id in expected[node_id])
			TEST_ASSERT(design_id in node.design_ids, "Node [node_id] does not contain the design [design_id]")
			TEST_ASSERT(SSresearch.techweb_design_by_id(design_id) != SSresearch.error_design, "Design [design_id] does not exist")

	var/turf/spot = run_loc_floor_bottom_left
	var/turf/next_spot = get_step(spot, EAST)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, spot)

	// Chem pack: filled, sealed shut with Alt+click, then hung on an IV drip
	var/obj/item/reagent_containers/chem_pack/pack = allocate(/obj/item/reagent_containers/chem_pack)
	pack.reagents.add_reagent(/datum/reagent/medicine/salglu_solution, 50)
	user.put_in_active_hand(pack)
	pack.AltClick(user)
	TEST_ASSERT(pack.sealed, "Alt+click did not seal the chem pack")
	TEST_ASSERT(!pack.is_refillable() && !pack.is_drainable(), "A sealed chem pack can still be poured into or out of")
	TEST_ASSERT(pack.reagents.flags & INJECTABLE, "A sealed chem pack cannot be injected with a syringe")
	var/obj/machinery/iv_drip/drip = allocate(/obj/machinery/iv_drip, next_spot)
	drip.attackby(pack, user)
	TEST_ASSERT_EQUAL(drip.beaker, pack, "The IV drip did not take the chem pack")
	user.dropItemToGround(user.get_active_held_item())

	// Portable chem mixer: dispenses from its own beakers into the output beaker once locked
	var/obj/item/storage/portable_chem_mixer/mixer = allocate(/obj/item/storage/portable_chem_mixer)
	var/obj/item/reagent_containers/glass/beaker/source = allocate(/obj/item/reagent_containers/glass/beaker)
	source.reagents.add_reagent(/datum/reagent/water, 40)
	source.reagents.add_reagent(/datum/reagent/consumable/sugar, 10)
	TEST_ASSERT(SEND_SIGNAL(mixer, COMSIG_TRY_STORAGE_INSERT, source, null, TRUE), "The mixer does not take beakers")
	user.put_in_active_hand(mixer)
	mixer.CtrlClick(user)
	TEST_ASSERT(mixer.is_locked(), "Ctrl+click did not lock the mixer")
	var/obj/item/reagent_containers/glass/beaker/output = allocate(/obj/item/reagent_containers/glass/beaker)
	user.put_in_inactive_hand(output)
	mixer.attackby(output, user)
	TEST_ASSERT_EQUAL(mixer.beaker, output, "The locked mixer did not take the output beaker")
	var/datum/reagent/water = GLOB.chemical_reagents_list[/datum/reagent/water]
	TEST_ASSERT_EQUAL(mixer.dispense_reagent(ckey(water.name), 15, user), 15, "The mixer dispensed the wrong amount")
	TEST_ASSERT_EQUAL(output.reagents.get_reagent_amount(/datum/reagent/water), 15, "The output beaker did not get the water")
	TEST_ASSERT_EQUAL(source.reagents.get_reagent_amount(/datum/reagent/water), 25, "The water did not come from the stored beaker")
	TEST_ASSERT_EQUAL(output.reagents.get_reagent_amount(/datum/reagent/consumable/sugar), 0, "Dispensing water also poured the other reagent from the stored beaker")
	TEST_ASSERT_EQUAL(source.reagents.get_reagent_amount(/datum/reagent/consumable/sugar), 10, "Dispensing water took the other reagent out of the stored beaker")
	mixer.ex_act(EXPLODE_LIGHT)
	TEST_ASSERT(!QDELETED(mixer), "A light explosion destroyed the mixer")
	mixer.CtrlClick(user)
	TEST_ASSERT(!mixer.is_locked() && !mixer.beaker, "Unlocking the mixer did not give the output beaker back")
	user.dropItemToGround(mixer)
	for(var/obj/item/held in user.held_items)
		user.dropItemToGround(held)

	// Mauna mug: the heater warms the drink and the case takes the cell out
	var/obj/item/reagent_containers/glass/maunamug/mug = allocate(/obj/item/reagent_containers/glass/maunamug)
	mug.reagents.add_reagent(/datum/reagent/water, 20, reagtemp = 300)
	mug.change_power_status(TRUE)
	mug.process(2)
	TEST_ASSERT(mug.reagents.chem_temp > 300, "The mauna mug did not heat the drink")
	TEST_ASSERT(mug.cell.charge < mug.cell.maxcharge, "The mauna mug heater used no power")
	mug.change_power_status(FALSE)

	// Medical bed: Alt+click works the brakes
	var/obj/structure/bed/medical/bed = allocate(/obj/structure/bed/medical, next_spot)
	TEST_ASSERT(!bed.anchored, "The medical bed starts with the brakes on")
	bed.AltClick(user)
	TEST_ASSERT(bed.anchored, "Alt+click did not put the medical bed's brakes on")

	// Ticket machine: one ticket per person, the controller calls the next number and the served ticket goes away
	var/obj/machinery/ticket_machine/machine = allocate(/obj/machinery/ticket_machine, next_spot)
	machine.id = "aquila_ticket_test"
	machine.attack_hand(user)
	var/obj/item/ticket_machine_ticket/ticket = locate() in user.held_items
	TEST_ASSERT(ticket, "Clicking the ticket machine gave no ticket")
	TEST_ASSERT_EQUAL(ticket.number, 1, "The first ticket has the wrong number")
	machine.attack_hand(user)
	TEST_ASSERT_EQUAL(machine.ticket_number, 1, "The same person got a second ticket")
	var/obj/item/assembly/control/ticket_machine/controller = allocate(/obj/item/assembly/control/ticket_machine)
	controller.id = "aquila_ticket_test"
	controller.ticket_machine_ref = null
	controller.activate()
	TEST_ASSERT_EQUAL(machine.current_ticket, ticket, "The controller did not call the first ticket")
	TEST_ASSERT_EQUAL(machine.current_number, 1, "The machine shows the wrong number being served")
	machine.increment()
	TEST_ASSERT(QDELETED(ticket), "The served ticket was not removed")
	TEST_ASSERT(!length(machine.ticket_holders), "The served person cannot take a new ticket")
	// A controller in a button built from a frame (plain /obj/machinery/button) links to the machine with a multitool
	var/obj/machinery/ticket_machine/other_machine = allocate(/obj/machinery/ticket_machine, next_spot)
	var/obj/machinery/button/button = allocate(/obj/machinery/button, next_spot)
	var/obj/item/assembly/control/ticket_machine/button_controller = new(button)
	button.device = button_controller
	button_controller.ticket_machine_ref = WEAKREF(machine)
	var/obj/item/multitool/tool = allocate(/obj/item/multitool)
	tool.buffer = other_machine
	button.multitool_act(user, tool)
	TEST_ASSERT_EQUAL(button_controller.ticket_machine_ref?.resolve(), other_machine, "A multitool did not link the controller in a frame-built button")

	// Janicart vacuum: one upgrade slot, picks up litter into the trash bag while driving
	var/obj/vehicle/ridden/janicart/cart = allocate(/obj/vehicle/ridden/janicart, spot)
	cart.mybag = new /obj/item/storage/bag/trash(cart)
	var/obj/item/janicart_upgrade/vacuum/vacuum = allocate(/obj/item/janicart_upgrade/vacuum)
	user.put_in_active_hand(vacuum)
	cart.attackby(vacuum, user)
	TEST_ASSERT_EQUAL(cart.vacuum, vacuum, "The janicart did not take the vacuum upgrade")
	var/obj/item/janiupgrade/buffer = allocate(/obj/item/janiupgrade)
	user.put_in_active_hand(buffer)
	cart.attackby(buffer, user)
	TEST_ASSERT(!cart.floorbuffer, "The janicart took a floor buffer on top of the vacuum")
	var/obj/item/trash/chips/litter = allocate(/obj/item/trash/chips, next_spot)
	cart.forceMove(next_spot)
	TEST_ASSERT_EQUAL(litter.loc, cart.mybag, "The vacuum did not pick up the litter")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
