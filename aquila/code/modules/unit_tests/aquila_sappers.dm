// Makra asercji z core są #undef na końcu code/modules/unit_tests/_unit_tests.dm, test modularny ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) if ((a) != (b)) { return Fail("Expected [isnull(a) ? "null" : a] to be equal to [isnull(b) ? "null" : b].[message ? " [message]" : ""]") }

/// AQUILA - saperzy Syndykatu: drużyna z celem, wyznaczenie strefy, licznik utrzymania (stoi bez sapera w strefie),
/// zwycięstwo po czasie utrzymania i porażka, gdy wszyscy saperzy zginą. process() wołany ręcznie, bez czekania.
/datum/unit_test/aquila_sappers

/datum/unit_test/aquila_sappers/Run()
	var/turf/open/inside = run_loc_floor_bottom_left
	var/datum/team/sappers/team = new
	var/mob/living/carbon/human/leader = allocate(/mob/living/carbon/human, inside)
	var/mob/living/carbon/human/sapper = allocate(/mob/living/carbon/human, inside)
	leader.mind_initialize()
	sapper.mind_initialize()
	leader.mind.add_antag_datum(/datum/antagonist/sapper/leader, team)
	sapper.mind.add_antag_datum(/datum/antagonist/sapper, team)

	// Drużyna: obaj w jednej drużynie, z celem utrzymania strefy
	var/datum/antagonist/sapper/leader_datum = leader.mind.has_antag_datum(/datum/antagonist/sapper)
	TEST_ASSERT_EQUAL(leader_datum?.sapper_team, team, "The leader should join the given sapper team")
	TEST_ASSERT_EQUAL(length(team.members), 2, "Both sappers should be team members")
	var/datum/objective/sapper_hold/hold = locate() in team.objectives
	TEST_ASSERT(hold, "The sapper team should have the hold objective")
	TEST_ASSERT(hold in leader_datum.objectives, "The sapper should get the team objective")
	TEST_ASSERT(FACTION_SYNDICATE in leader.faction, "Sappers should be in the syndicate faction (their turret must not shoot them)")
	TEST_ASSERT(!hold.check_completion(), "The objective must not be complete before the zone is held")

	// Po przylocie statkiem ogłoszenie czeka, aż saper wejdzie na okręt
	leader.moveToNullspace()
	sapper.moveToNullspace()
	team.announce_when_aboard()
	TEST_ASSERT(!team.detected, "Sappers still flying must not be announced as aboard")
	var/obj/structure/overmap/main_ship = SSstar_system.find_main_overmap()
	TEST_ASSERT(length(main_ship?.occupying_levels), "No main ship with its own z-levels")
	var/datum/space_level/ship_level = main_ship.occupying_levels[1]
	var/turf/aboard = locate(round(world.maxx / 2), round(world.maxy / 2), ship_level.z_value)
	TEST_ASSERT_EQUAL(aboard?.get_overmap(), main_ship, "The test turf isn't on the main ship")
	leader.forceMove(aboard)
	// Martwa drużyna nie jest ogłaszana, ale sprawdzanie trwa: po ożywieniu ogłoszenie przychodzi
	leader.set_stat(DEAD)
	sapper.set_stat(DEAD)
	var/timers_before = length(team.active_timers)
	team.announce_when_aboard()
	TEST_ASSERT(!team.detected, "A dead sapper team was announced")
	TEST_ASSERT(length(team.active_timers) > timers_before, "A dead sapper team stopped the detection checks for good")
	leader.set_stat(CONSCIOUS)
	sapper.set_stat(CONSCIOUS)
	team.announce_when_aboard()
	TEST_ASSERT(team.detected, "A sapper aboard the ship should trigger the announcement")
	team.detected = FALSE
	leader.forceMove(inside)
	sapper.forceMove(inside)

	// Bez strefy licznik nie rusza
	team.process(10)
	TEST_ASSERT_EQUAL(team.hold_progress, 0, "No zone, no hold time")

	// Strefa: wyznacza się raz
	var/area/zone = get_area(inside)
	TEST_ASSERT(team.set_zone(zone), "Setting the zone should work")
	TEST_ASSERT_EQUAL(team.zone, zone, "The zone should be the given area")
	TEST_ASSERT(!team.set_zone(zone), "The zone must not be set twice")
	TEST_ASSERT(!team.can_claim(inside), "A team with a zone can not claim another one")

	// Licznik: rośnie z saperem w strefie, stoi bez niego
	team.hold_required = 20 SECONDS
	team.process(5)
	TEST_ASSERT_EQUAL(team.hold_progress, 5 SECONDS, "A living sapper in the zone should add hold time")
	TEST_ASSERT_EQUAL(team.hold_percent(), 25, "The hold bar should show 25%")
	var/atom/movable/screen/alert/sapper_zone/alert = leader.alerts["sapper_zone"]
	TEST_ASSERT(istype(alert) && findtext(alert.maptext, "25%"), "The sapper HUD alert should show the hold percent")
	leader.moveToNullspace()
	sapper.moveToNullspace()
	team.process(5)
	TEST_ASSERT_EQUAL(team.hold_progress, 5 SECONDS, "The hold time must stand still with no sapper in the zone")

	// Martwy saper w strefie nie trzyma terenu
	sapper.forceMove(inside)
	sapper.death()
	team.process(5)
	TEST_ASSERT_EQUAL(team.hold_progress, 5 SECONDS, "A dead sapper must not hold the zone")

	// Zwycięstwo: żywy saper dociąga licznik do końca
	leader.forceMove(inside)
	team.process(30)
	TEST_ASSERT(team.zone_secured, "Holding the zone long enough should secure it")
	TEST_ASSERT_EQUAL(team.hold_progress, team.hold_required, "The hold time must not go past the goal")
	TEST_ASSERT(hold.check_completion(), "The objective should be complete after holding the zone")

	// Porażka: wszyscy saperzy martwi, strefa nieutrzymana
	var/datum/team/sappers/lost_team = new
	var/mob/living/carbon/human/lost = allocate(/mob/living/carbon/human, inside)
	lost.mind_initialize()
	lost.mind.add_antag_datum(/datum/antagonist/sapper, lost_team)
	lost_team.set_zone(zone)
	lost_team.hold_required = 20 SECONDS
	lost.death()
	TEST_ASSERT(!length(lost_team.living_sappers()), "A dead sapper should not count as alive")
	lost_team.process(60)
	var/datum/objective/sapper_hold/lost_hold = locate() in lost_team.objectives
	TEST_ASSERT(!lost_team.zone_secured && !lost_hold.check_completion(), "A team with only dead sappers must lose")

	// Strój i znacznik: dowódca ma znacznik strefy i wieżyczkę, nie ma uplinku
	var/mob/living/carbon/human/kit = allocate(/mob/living/carbon/human, inside)
	kit.equipOutfit(/datum/outfit/syndicate/odst/sapper/leader)
	TEST_ASSERT(istype(kit.l_store, /obj/item/sapper_zone_marker), "The sapper leader should carry the zone marker")
	var/list/gear = kit.GetAllContents()
	TEST_ASSERT(locate(/obj/item/sbeacondrop/semiautoturret) in gear, "The sapper leader should carry a turret beacon")
	TEST_ASSERT(locate(/obj/item/stack/sheet/mineral/sandbags) in gear, "Sappers should carry sandbags")
	TEST_ASSERT(locate(/obj/item/gun/ballistic/automatic/c20r) in gear, "Sappers should carry a gun")
	TEST_ASSERT(!(locate(/obj/item/uplink) in gear), "Sappers must not get an uplink")

	// Event: tylko z puli kafla „Pole minowe”, nie z losowych midroundów trybu weighted; z własną preferencją roli
	var/datum/weighted_ghost_midround/midround = new
	TEST_ASSERT(!(/datum/round_event_control/sappers in midround.medium_events()), "Sappers should not be in the random midround pool")
	var/datum/hex_terrain/mines = new /datum/hex_terrain/mines
	TEST_ASSERT(/datum/round_event_control/sappers in mines.antags, "Sappers should come from the minefield tile pool")
	qdel(mines)
	TEST_ASSERT(GLOB.role_preference_entries[/datum/role_preference/midround_ghost/sapper], "Sappers should have their own role preference")

	qdel(team)
	qdel(lost_team)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
