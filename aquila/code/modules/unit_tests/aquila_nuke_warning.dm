// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - wystrzelona atomówka ostrzega okręt, w który leci (aquila/code/modules/overmap/hexmap/war_nuke.dm), raz na salwę;
/// pocisk strategiczny z mapy hexów ostrzega sam wcześniej, więc tu nie dubluje ogłoszenia
/datum/unit_test/aquila_nuke_warning
	var/obj/structure/overmap/target
	var/old_cooldown

/datum/unit_test/aquila_nuke_warning/Run()
	target = SSstar_system.find_main_overmap()
	if(!target)
		return // Ten przebieg testów nie ma okrętu gracza
	old_cooldown = target.aq_nuke_warning_cooldown

	target.aq_nuke_warning_cooldown = 0
	fire_nuke(null)
	TEST_ASSERT(target.aq_nuke_warning_cooldown > world.time, "A fired nuke did not warn the ship it flies at")
	var/cooldown = target.aq_nuke_warning_cooldown
	fire_nuke(null)
	TEST_ASSERT(target.aq_nuke_warning_cooldown == cooldown, "A salvo repeated the incoming nuke warning")

	target.aq_nuke_warning_cooldown = 0
	fire_nuke("syndicate")
	TEST_ASSERT(target.aq_nuke_warning_cooldown == 0, "A strategic nuke warned the ship a second time")

/// Wystrzeliwuje atomówkę w okręt i od razu ją usuwa (lot i trafienie nie są tu sprawdzane)
/datum/unit_test/aquila_nuke_warning/proc/fire_nuke(strategic_faction)
	var/obj/item/projectile/guided_munition/torpedo/nuclear/nuke = new(run_loc_floor_bottom_left)
	nuke.hex_strategic_faction = strategic_faction
	nuke.original = target
	nuke.homing_target = target
	nuke.fire(0)
	if(!QDELETED(nuke))
		qdel(nuke)

/datum/unit_test/aquila_nuke_warning/Destroy()
	if(target)
		target.aq_nuke_warning_cooldown = old_cooldown
	target = null
	return ..()

#undef TEST_ASSERT
