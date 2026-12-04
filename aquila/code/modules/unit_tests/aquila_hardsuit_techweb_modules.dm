// Makra asercji z upstreamu są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc ten test ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - moduły hardsuitu z tg (modules_techweb.dm): prądnica ładuje ogniwo krokami, kaczy chód kołysze noszącego,
/// moduł zatrzymywania pakuje cel do holoworka z powietrzem i pasami, recykler przerabia szkło na arkusze, kineza nie chwyta żywych
/datum/unit_test/aquila_hardsuit_techweb_modules

/datum/unit_test/aquila_hardsuit_techweb_modules/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/wearer = allocate(/mob/living/carbon/human, start)
	var/obj/item/clothing/suit/space/hardsuit/suit = allocate(/obj/item/clothing/suit/space/hardsuit)
	var/obj/item/mod/module/joint_torsion/torsion = allocate(/obj/item/mod/module/joint_torsion)
	var/obj/item/mod/module/waddle/waddle = allocate(/obj/item/mod/module/waddle)
	var/obj/item/mod/module/criminalcapture/capture = allocate(/obj/item/mod/module/criminalcapture)
	var/obj/item/mod/module/recycler/recycler = allocate(/obj/item/mod/module/recycler)
	var/obj/item/mod/module/anomaly_locked/kinesis/kinesis = allocate(/obj/item/mod/module/anomaly_locked/kinesis)
	for(var/obj/item/mod/module/module as anything in list(torsion, waddle, capture, recycler, kinesis))
		TEST_ASSERT(suit.install(module, null, TRUE), "install() refused [module.type]")
	TEST_ASSERT(wearer.equip_to_slot_if_possible(suit, ITEM_SLOT_OCLOTHING, disable_warning = TRUE), "The hardsuit could not be put on")
	TEST_ASSERT(torsion.part_activated && waddle.part_activated, "Feet modules were not activated on equip")

	// Kaczy chód
	TEST_ASSERT(wearer.GetComponent(/datum/component/waddling), "Waddle module did not make the wearer waddle")

	// Prądnica: krok ładuje ogniwo, ale nie w nieważkości (sala testowa nie ma generatora) ani przy przesunięciu siłą
	suit.subtract_charge(1000)
	var/area/test_area = get_area(start)
	var/old_gravity = test_area.has_gravity
	test_area.has_gravity = 0
	var/charge_before = suit.get_charge()
	torsion.on_moved(wearer, start, NORTH, FALSE)
	var/charge_zero_g = suit.get_charge()
	test_area.has_gravity = STANDARD_GRAVITY
	torsion.on_moved(wearer, start, NORTH, FALSE)
	var/charge_step = suit.get_charge()
	torsion.on_moved(wearer, start, NORTH, TRUE)
	var/charge_forced = suit.get_charge()
	test_area.has_gravity = old_gravity
	TEST_ASSERT(charge_zero_g == charge_before, "A step in zero gravity charged the suit")
	TEST_ASSERT(charge_step > charge_zero_g, "A step did not charge the suit ([charge_zero_g] -> [charge_step])")
	TEST_ASSERT(charge_forced == charge_step, "A forced move charged the suit")

	// Zatrzymywanie: worek z celem w środku, własne powietrze, pasy blokują otwarcie, rozproszenie wypuszcza cel
	var/turf/victim_turf = locate(start.x + 1, start.y, start.z)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, victim_turf)
	var/obj/structure/closet/body_bag/aq_hardlight/prisoner/bag = capture.deploy_bag(victim_turf)
	TEST_ASSERT(istype(bag), "Criminal capture made no prisoner bag")
	TEST_ASSERT(victim.loc == bag, "The target was not packed into the bag")
	var/datum/gas_mixture/bag_air = victim.loc.return_air()
	TEST_ASSERT(bag_air && bag_air.return_pressure() > 90, "The bag has no breathable air ([bag_air?.return_pressure()] kPa)")
	TEST_ASSERT(!capture.deploy_bag(victim_turf), "A second bag was made while one exists")
	bag.set_cinched(TRUE)
	TEST_ASSERT(!bag.open(), "A cinched bag opened")
	capture.packup()
	TEST_ASSERT(!capture.linked_bodybag, "Packing up did not unlink the bag")
	capture.delete_bag(bag)
	TEST_ASSERT(QDELETED(bag), "The dissipated bag was not deleted")
	TEST_ASSERT(victim.loc == victim_turf, "The target was not released from the dissipated bag")

	// Recykler: odłamek szkła znika, a materiał wraca jako arkusz szkła
	var/obj/item/shard/shard = allocate(/obj/item/shard, start)
	TEST_ASSERT(recycler.insert_trash(shard), "Recycler did not take a glass shard")
	TEST_ASSERT(QDELETED(shard), "Recycled shard was not deleted")
	var/turf/dispense_turf = locate(start.x, start.y + 1, start.z)
	TEST_ASSERT(recycler.dispense(dispense_turf), "Recycler dispensed nothing")
	var/obj/item/stack/sheet/glass/sheet = locate() in dispense_turf
	TEST_ASSERT(sheet, "Recycler did not dispense a glass sheet")
	qdel(sheet)

	// Kineza: przedmiot tak, żywy człowiek i przykręcona rzecz nie
	var/obj/item/toy/crayon/crayon = allocate(/obj/item/toy/crayon, victim_turf)
	TEST_ASSERT(kinesis.can_grab(crayon), "Kinesis cannot grab a loose item")
	TEST_ASSERT(!kinesis.can_grab(victim), "Kinesis can grab a living human")
	crayon.anchored = TRUE
	TEST_ASSERT(!kinesis.can_grab(crayon), "Kinesis can grab an anchored item")

	// Zdjęcie kombinezonu zdejmuje kaczy chód
	wearer.dropItemToGround(suit)
	TEST_ASSERT(!wearer.GetComponent(/datum/component/waddling), "Dropping the hardsuit left the wearer waddling")

#undef TEST_ASSERT

#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - montowany zbiornik powietrza mecha: tylko do zamkniętej kabiny, pompa dobija zbiornik powietrzem z pola, filtr usuwa CO2 z kabiny
/datum/unit_test/aquila_mech_air_tank

/datum/unit_test/aquila_mech_air_tank/Run()
	var/obj/mecha/combat/gygax/mech = allocate(/obj/mecha/combat/gygax, run_loc_floor_bottom_left)
	var/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/tank = allocate(/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank)
	TEST_ASSERT(tank.can_attach(mech), "The air tank does not fit an enclosed mech")
	tank.attach(mech)
	var/datum/gas_mixture/environment = run_loc_floor_bottom_left.return_air()
	TEST_ASSERT(environment && environment.total_moles() > 0, "The test floor has no air")

	// Pompa: pusty zbiornik mecha dostaje powietrze z pola
	var/datum/gas_mixture/tank_air = mech.internal_tank.return_air()
	tank_air.set_moles(GAS_O2, 0)
	tank_air.set_moles(GAS_N2, 0)
	tank.set_pump(TRUE)
	tank.process(1)
	TEST_ASSERT(tank_air.return_pressure() > 0, "The pump did not move any air into the mech tank")

	// Filtr: dwutlenek węgla z zamkniętej kabiny wychodzi na zewnątrz
	mech.use_internal_tank = TRUE
	mech.cabin_air.set_moles(GAS_CO2, 1)
	mech.equipment_disabled = TRUE
	tank.process(1)
	TEST_ASSERT(mech.cabin_air.get_moles(GAS_CO2) == 1, "The filter worked with the mech equipment disabled")
	mech.equipment_disabled = FALSE
	tank.process(1)
	TEST_ASSERT(mech.cabin_air.get_moles(GAS_CO2) == 0, "The filter left carbon dioxide in the cabin")
	tank.detach(run_loc_floor_bottom_left)

#undef TEST_ASSERT
