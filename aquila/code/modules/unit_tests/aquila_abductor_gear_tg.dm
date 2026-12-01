// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - promień zmniejszający i obce omninarzędzie porywaczy (tg): zmniejszenie działa i się cofa, omninarzędzie zmienia narzędzia
/datum/unit_test/aquila_abductor_gear_tg

/datum/unit_test/aquila_abductor_gear_tg/Run()
	var/list/gear_ids = list()
	for(var/datum/abductor_gear/gear as anything in GLOB.abductor_gear)
		gear_ids += initial(gear.id)
	TEST_ASSERT("shrink_ray" in gear_ids, "Abductor console has no shrink ray")
	TEST_ASSERT("omnitool" in gear_ids, "Abductor console has no omnitool")

	// trafienie promieniem zmniejsza człowieka: bez gęstości także po update_mobility(), po zdjęciu wszystko wraca
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/old_resistance = target.physiology.damage_resistance
	var/obj/item/projectile/energy/shrink/beam = allocate(/obj/item/projectile/energy/shrink)
	beam.shrink_time = -1
	beam.on_hit(target)
	var/datum/component/shrink/shrink = target.GetComponent(/datum/component/shrink)
	TEST_ASSERT(shrink, "Shrink ray hit did not shrink the human")
	target.update_mobility()
	TEST_ASSERT(!target.density, "Shrunk human is dense after update_mobility()")
	TEST_ASSERT(target.physiology.damage_resistance == old_resistance - 100, "Shrunk human does not take more damage")
	TEST_ASSERT(target.GetComponent(/datum/component/squashable), "Shrunk human cannot be squashed")
	qdel(shrink)
	TEST_ASSERT(target.density, "Human stayed undense after growing back")
	TEST_ASSERT(target.physiology.damage_resistance == old_resistance, "Damage resistance did not come back after growing back")
	TEST_ASSERT(!target.GetComponent(/datum/component/squashable), "Squashable stayed after growing back")

	// drugie trafienie przed powrotem tylko przedłuża czas: cel dalej mały i nie gęsty, po powrocie wszystko jak przed trafieniem
	var/matrix/old_transform = matrix(target.transform)
	beam.on_hit(target)
	beam.on_hit(target)
	shrink = target.GetComponent(/datum/component/shrink)
	TEST_ASSERT(shrink, "Second shrink ray hit removed the shrinking")
	target.update_mobility()
	TEST_ASSERT(!target.density, "Human is dense after the second shrink ray hit")
	TEST_ASSERT(target.physiology.damage_resistance == old_resistance - 100, "Second hit stacked the damage resistance penalty")
	TEST_ASSERT(target.GetComponent(/datum/component/squashable), "Second hit took away squashing")
	TEST_ASSERT(target.has_movespeed_modifier("[/datum/movespeed_modifier/shrink_ray]"), "Second hit took away the slowdown")
	qdel(shrink)
	TEST_ASSERT(target.density, "Human stayed undense after growing back from two hits")
	TEST_ASSERT(target.physiology.damage_resistance == old_resistance, "Damage resistance is off after growing back from two hits")
	TEST_ASSERT(target.transform.a == old_transform.a, "Human did not come back to its size after two hits")

	// obiekt: dwa trafienia nie zostawiają go bez kolizji; zmiana gęstości w trakcie nie jest nadpisywana; drzwi zostają drzwiami
	var/obj/structure/closet/locker = allocate(/obj/structure/closet, run_loc_floor_bottom_left)
	beam.on_hit(locker)
	beam.on_hit(locker)
	TEST_ASSERT(!locker.density, "Shrunk locker is dense")
	qdel(locker.GetComponent(/datum/component/shrink))
	TEST_ASSERT(locker.density, "Locker lost its density after two shrink ray hits")
	beam.on_hit(locker)
	locker.set_opacity(TRUE) // coś innego zmieniło stan w trakcie (np. drzwi się zamknęły)
	qdel(locker.GetComponent(/datum/component/shrink))
	TEST_ASSERT(locker.opacity, "Growing back overwrote opacity set while shrunk")
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, run_loc_floor_bottom_left)
	beam.on_hit(airlock)
	TEST_ASSERT(airlock.density, "Shrinking a closed airlock made it passable")
	qdel(airlock.GetComponent(/datum/component/shrink))
	TEST_ASSERT(airlock.density, "Airlock lost its density after growing back")

	// omninarzędzie: start z zestawem technicznym, przełączenie daje medyczny, wybrane narzędzie działa jak narzędzie
	var/obj/item/abductor/alien_omnitool/omnitool = allocate(/obj/item/abductor/alien_omnitool)
	TEST_ASSERT("Łom" in omnitool.tool_list, "Omnitool does not start with the hacking toolset")
	omnitool.set_toolset()
	TEST_ASSERT("Skalpel" in omnitool.tool_list, "Omnitool did not switch to the medical toolset")
	for(var/tool_name in omnitool.tool_list)
		TEST_ASSERT(aquila_omnitool_behaviours()[tool_name], "Omnitool tool [tool_name] has no tool behaviour")
	omnitool.tool_behaviour = aquila_omnitool_behaviours()["Skalpel"]
	TEST_ASSERT(omnitool.tool_behaviour == TOOL_SCALPEL, "Omnitool does not work as a scalpel")

#undef TEST_ASSERT
