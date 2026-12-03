// AQUILA - testy wspólnych klocków fauny planet (aquila/code/modules/planets/fauna/_framework.dm)
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Pancerz basic moba zmniejsza obrażenia od broni wg rodzaju ataku
/datum/unit_test/planet_fauna_mob_armor

/datum/unit_test/planet_fauna_mob_armor/Run()
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/basic/capybara/armored = allocate(/mob/living/basic/capybara, run_loc_floor_top_right)
	armored.ai_controller?.set_ai_status(AI_STATUS_OFF)
	armored.mob_armor = list("melee" = 50, "bullet" = 100)
	var/obj/item/weapon = allocate(/obj/item/kitchen/knife, run_loc_floor_bottom_left)
	weapon.force = 20
	weapon.armour_penetration = 0
	weapon.damtype = BRUTE
	armored.attacked_by(weapon, attacker)
	TEST_ASSERT_EQUAL(armored.getBruteLoss(), 10, "50% pancerza wręcz nie przepołowił obrażeń")
	TEST_ASSERT_EQUAL(armored.getarmor(null, "bullet"), 100, "getarmor nie czyta mob_armor")
	TEST_ASSERT_EQUAL(armored.getarmor(null, "laser"), 0, "brak wpisu w mob_armor ma dawać 0")

/// Mob wodny dusi się poza wodą i nie wychodzi sam z wody na ląd
/datum/unit_test/planet_fauna_water_bound

/datum/unit_test/planet_fauna_water_bound/Run()
	var/mob/living/basic/capybara/fish = allocate(/mob/living/basic/capybara, run_loc_floor_bottom_left)
	fish.ai_controller?.set_ai_status(AI_STATUS_OFF)
	fish.AddElement(/datum/element/water_bound, 4)
	SEND_SIGNAL(fish, COMSIG_LIVING_LIFE, 1, 0)
	// Basic mob liczy każdą szkodę jako jedno zdrowie (health_adjustment.dm)
	TEST_ASSERT(fish.health < fish.maxHealth, "Mob wodny nie dusi się na lądzie")

	var/turf/land = get_step(run_loc_floor_bottom_left, NORTH)
	var/old_type = run_loc_floor_bottom_left.type
	run_loc_floor_bottom_left.ChangeTurf(/turf/open/water)
	fish.forceMove(run_loc_floor_bottom_left)
	var/health_in_water = fish.health
	SEND_SIGNAL(fish, COMSIG_LIVING_LIFE, 1, 0)
	TEST_ASSERT_EQUAL(fish.health, health_in_water, "Mob wodny dusi się w wodzie")
	fish.Move(land, NORTH)
	var/stayed = fish.loc == run_loc_floor_bottom_left
	fish.forceMove(land)
	run_loc_floor_bottom_left.ChangeTurf(old_type)
	TEST_ASSERT(stayed, "Mob wodny sam wyszedł z wody na ląd")

/// Pożarcie: bezwładna ofiara trafia do wnętrza moba i wypada po jego śmierci
/datum/unit_test/planet_fauna_devour

/datum/unit_test/planet_fauna_devour/Run()
	var/mob/living/basic/capybara/eater = allocate(/mob/living/basic/capybara, run_loc_floor_bottom_left)
	eater.ai_controller?.set_ai_status(AI_STATUS_OFF)
	var/mob/living/basic/capybara/victim = allocate(/mob/living/basic/capybara, get_step(run_loc_floor_bottom_left, EAST))
	victim.ai_controller?.set_ai_status(AI_STATUS_OFF)
	var/datum/component/devour/devour = eater.AddComponent(/datum/component/devour, 1 SECONDS, 2)
	SEND_SIGNAL(eater, COMSIG_HOSTILE_POST_ATTACKINGTARGET, victim, TRUE)
	TEST_ASSERT(!devour.devouring, "Mob zaczął połykać przytomną ofiarę")
	victim.death()
	SEND_SIGNAL(eater, COMSIG_HOSTILE_POST_ATTACKINGTARGET, victim, TRUE)
	TEST_ASSERT(devour.devouring, "Mob nie zaczął połykać bezwładnej ofiary")
	devour.finish_devour(victim)
	TEST_ASSERT_EQUAL(victim.loc, eater, "Ofiara nie trafiła do wnętrza moba")
	eater.death()
	TEST_ASSERT(isturf(victim.loc), "Ofiara nie wypadła po śmierci moba")

/// Ugryzienie z chorobą zaraża, przywódca stada leczy swoich, odskok przesuwa moba po trafieniu
/datum/unit_test/planet_fauna_elements

/datum/unit_test/planet_fauna_elements/Run()
	var/mob/living/basic/capybara/biter = allocate(/mob/living/basic/capybara, run_loc_floor_bottom_left)
	biter.ai_controller?.set_ai_status(AI_STATUS_OFF)
	biter.AddElement(/datum/element/disease_bite, /datum/disease/cold, 100)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	SEND_SIGNAL(biter, COMSIG_HOSTILE_POST_ATTACKINGTARGET, victim, TRUE)
	TEST_ASSERT(length(victim.diseases), "Ugryzienie nie zaraziło chorobą")

	var/mob/living/basic/capybara/leader = allocate(/mob/living/basic/capybara, run_loc_floor_top_right)
	leader.ai_controller?.set_ai_status(AI_STATUS_OFF)
	leader.AddElement(/datum/element/herd_leader, 5, 2)
	var/mob/living/basic/mining/antlion/member = allocate(/mob/living/basic/mining/antlion, get_step(run_loc_floor_top_right, WEST))
	member.ai_controller?.set_ai_status(AI_STATUS_OFF)
	member.faction = leader.faction.Copy()
	member.adjustBruteLoss(10)
	SEND_SIGNAL(leader, COMSIG_LIVING_LIFE, 1, 0)
	TEST_ASSERT(member.getBruteLoss() < 10, "Przywódca stada nie wyleczył członka stada")

	var/turf/start = get_turf(biter)
	biter.AddElement(/datum/element/hit_dodge, 100)
	var/obj/item/kitchen/knife/blade = allocate(/obj/item/kitchen/knife, run_loc_floor_bottom_left)
	// Użycie przedmiotu poza trybem walki (karmienie, skan) to nie cios
	victim.combat_mode = FALSE
	SEND_SIGNAL(biter, COMSIG_PARENT_ATTACKBY, blade, victim)
	TEST_ASSERT_EQUAL(get_turf(biter), start, "Mob odskoczył przed przedmiotem użytym bez trybu walki")
	victim.combat_mode = TRUE
	SEND_SIGNAL(biter, COMSIG_PARENT_ATTACKBY, blade, victim)
	victim.combat_mode = FALSE
	TEST_ASSERT(get_turf(biter) != start, "Mob nie odskoczył po trafieniu")


/// Gasi ogień i przywraca powietrze planszy po testach fauny z ogniem i wybuchami (smok, żółciowiec, zarodnik, żaba
/// samobójca). Destroy testu nie usuwa efektów, więc ogniska i nagrzany gaz zostawały dla kolejnych testów
/// (worek prochu w aquila_ammo_cookoff nie stygł na kaflu o 563 K)
/datum/unit_test/proc/planet_fauna_put_out_fires()
	var/list/room = block(run_loc_floor_bottom_left, run_loc_floor_top_right)
	for(var/turf/open/room_turf in room)
		if(room_turf.active_hotspot)
			qdel(room_turf.active_hotspot)
	aquila_test_reset_air(room)

/datum/unit_test/planet_fauna_wulkan_ash_whelp/Destroy()
	. = ..()
	planet_fauna_put_out_fires()

/datum/unit_test/planet_fauna_wulkan_bileworm/Destroy()
	. = ..()
	planet_fauna_put_out_fires()

/datum/unit_test/planet_fauna_mglista_burst_and_split/Destroy()
	. = ..()
	planet_fauna_put_out_fires()

/datum/unit_test/planet_fauna_woda_frogs/Destroy()
	. = ..()
	planet_fauna_put_out_fires()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
