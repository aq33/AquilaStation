// AQUILA - testy fauny planet: grupa woda (aquila/code/modules/planets/fauna/woda/)
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Każdy mob grupy woda powstaje z AI, ma polską nazwę i istniejące ikony, i umiera bez runtime'u
/datum/unit_test/planet_fauna_woda_spawns

/datum/unit_test/planet_fauna_woda_spawns/Run()
	var/static/list/mob_types = list(
		/mob/living/basic/axolotl,
		/mob/living/basic/giant_crab,
		/mob/living/basic/crab/carcinus,
		/mob/living/basic/planet_fish,
		/mob/living/basic/planet_fish/grump,
		/mob/living/basic/planet_fish/judge,
		/mob/living/basic/planet_fish/pike,
		/mob/living/basic/frog/crazy,
		/mob/living/basic/frog/crazy/rare,
		/mob/living/basic/frog/suicide,
		/mob/living/basic/seal,
		/mob/living/basic/seal/pup,
		/mob/living/basic/seal/matriarch,
		/mob/living/basic/walrus,
		/mob/living/basic/planet_shark,
		/mob/living/basic/planet_shark/eel,
		/mob/living/basic/carp/sharkminnow,
		/mob/living/basic/carp/cosmoshark,
		/mob/living/basic/aquila_void_fauna/space_whale/planet,
	)
	var/static/list/english_names = list("axolotl", "giant crab", "carcinus", "small fish", "pike", "trash frog", "crazy frog", "suicide frog", "seal", "seal pup", "seal matriarch", "walrus", "shark", "eel", "sharkminnow", "cosmoshark", "whale")
	for(var/mob_type in mob_types)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] deleted itself right after spawning")
		TEST_ASSERT(creature.ai_controller, "[mob_type] has no AI controller")
		TEST_ASSERT(!(lowertext(creature.name) in english_names), "[mob_type] has an English name: [creature.name]")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_living), "[mob_type] has no living icon state [creature.icon_living] in [creature.icon]")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] has no dead icon state [creature.icon_dead] in [creature.icon]")
		creature.death()
		TEST_ASSERT_EQUAL(creature.stat, DEAD, "[mob_type] did not die")
		qdel(creature)
	for(var/mob/living/leftover in run_loc_floor_top_right)
		qdel(leftover)
	TEST_ASSERT(icon_exists('aquila/icons/planets/fauna/woda/sharkminnow.dmi', "sharkminnow_mouth"), "No sharkminnow mouth overlay")
	TEST_ASSERT(icon_exists('aquila/icons/planets/fauna/woda/sharkminnow.dmi', "sharkminnow_dead_mouth"), "No dead sharkminnow mouth overlay")
	TEST_ASSERT(icon_exists('aquila/icons/planets/fauna/woda/fauna_woda.dmi', "content_dying"), "No dying fish state")

/// Ryby i rekiny żyją tylko w wodzie: nie wychodzą na ląd, na lądzie tracą zdrowie, a rekin nie gryzie z brzegu
/datum/unit_test/planet_fauna_woda_water_bound

/datum/unit_test/planet_fauna_woda_water_bound/Run()
	var/turf/water_turf = run_loc_floor_bottom_left
	var/turf/land_turf = get_step(run_loc_floor_bottom_left, EAST)
	var/water_turf_type = water_turf.type
	water_turf = water_turf.ChangeTurf(/turf/open/water/planet/beach)
	TEST_ASSERT(is_water_turf(water_turf), "Planet beach water is not water for water_bound")

	for(var/aquatic_type in list(/mob/living/basic/planet_fish, /mob/living/basic/planet_shark, /mob/living/basic/planet_shark/eel, /mob/living/basic/aquila_void_fauna/space_whale/planet))
		var/mob/living/basic/aquatic = new aquatic_type(water_turf)
		aquatic.Move(land_turf, EAST)
		TEST_ASSERT_EQUAL(aquatic.loc, water_turf, "[aquatic_type] left the water on its own")
		aquatic.forceMove(land_turf)
		var/health_before = aquatic.health
		SEND_SIGNAL(aquatic, COMSIG_LIVING_LIFE, 1, 1)
		TEST_ASSERT(aquatic.health < health_before, "[aquatic_type] did not suffocate on land")
		qdel(aquatic)

	// Ryba na brzegu rzuca się w stanie "dying", w wodzie znów pływa
	var/mob/living/basic/planet_fish/fish = new(land_turf)
	fish.update_water_state()
	TEST_ASSERT_EQUAL(fish.icon_state, "content_dying", "A fish on land does not flop")
	fish.forceMove(water_turf)
	fish.update_water_state()
	TEST_ASSERT_EQUAL(fish.icon_state, "content", "A fish back in the water does not swim")
	qdel(fish)

	// Rekin wyrzucony na brzeg nie gryzie, w wodzie gryzie
	var/mob/living/basic/planet_shark/shark = new(land_turf)
	var/mob/living/carbon/human/victim = new(get_step(land_turf, EAST))
	var/health_before = victim.health
	shark.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT_EQUAL(victim.health, health_before, "A shark on land still bites")
	shark.forceMove(water_turf)
	victim.forceMove(land_turf)
	shark.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(victim.health < health_before, "A shark in the water does not bite a human on the shore")
	// Rekin nie wybiera celu daleko na lądzie, wybiera człowieka tuż obok
	var/datum/targeting_strategy/basic/woda_in_water/strategy = GET_TARGETING_STRATEGY(/datum/targeting_strategy/basic/woda_in_water)
	var/mob/living/carbon/human/far_victim = new(locate(water_turf.x + 3, water_turf.y, water_turf.z))
	TEST_ASSERT(!strategy.can_attack(shark, far_victim, 9), "A shark targets a human far away on land")
	TEST_ASSERT(strategy.can_attack(shark, victim, 9), "A shark ignores a human next to it")
	qdel(far_victim)

	// Węgorz razi prądem przy ugryzieniu
	var/mob/living/basic/planet_shark/eel/eel = new(water_turf)
	var/burn_before = victim.getFireLoss()
	eel.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(victim.getFireLoss() > burn_before, "The eel bite did not shock")
	qdel(eel)
	qdel(shark)
	qdel(victim)
	water_turf.ChangeTurf(water_turf_type)

/// Olbrzymi krab łapie w szczypce, miażdży i puszcza; pancerz zmniejsza obrażenia od broni
/datum/unit_test/planet_fauna_woda_giant_crab

/datum/unit_test/planet_fauna_woda_giant_crab/Run()
	var/mob/living/basic/giant_crab/crab = allocate(/mob/living/basic/giant_crab, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(crab.grab.Trigger(target = victim), "The giant crab could not grab the human next to it")
	TEST_ASSERT_EQUAL(crab.victim, victim, "The giant crab holds nobody after the grab")
	TEST_ASSERT(victim.IsImmobilized(), "The grabbed human can still move")
	var/health_before = victim.health
	crab.process_grab(1)
	TEST_ASSERT(victim.health < health_before, "The pincers did not crush the grabbed human")
	TEST_ASSERT(!crab.grab.IsAvailable(), "The grab has no cooldown")
	// Po czasie chwytu krab puszcza
	crab.grab_end_time = world.time - 1
	crab.process_grab(1)
	TEST_ASSERT(isnull(crab.victim), "The giant crab did not release the human after the grab")
	// Uspokojenie czyści listę odwetu
	crab.ai_controller.insert_blackboard_key_lazylist(BB_BASIC_MOB_RETALIATE_LIST, victim)
	crab.calm_down()
	TEST_ASSERT(!length(crab.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST]), "The calm crab still remembers its attackers")
	// Pancerz 30% na broń białą
	var/obj/item/knife = allocate(/obj/item/kitchen/knife, run_loc_floor_bottom_left)
	knife.force = 20
	var/crab_health = crab.health
	crab.attacked_by(knife, victim)
	TEST_ASSERT_EQUAL(crab.health, crab_health - 14, "The crab shell does not soak 30% of a melee hit")
	// Karcynus ignoruje słabe ciosy
	var/mob/living/basic/crab/carcinus/carcinus = allocate(/mob/living/basic/crab/carcinus, run_loc_floor_bottom_left)
	var/obj/item/weak = allocate(/obj/item/kitchen/knife, run_loc_floor_bottom_left)
	weak.force = 5
	var/carcinus_health = carcinus.health
	carcinus.attackby(weak, victim)
	TEST_ASSERT_EQUAL(carcinus.health, carcinus_health, "A weak weapon hit hurt the carcinus")
	weak.force = 20
	victim.changeNext_move(0)
	carcinus.attackby(weak, victim)
	TEST_ASSERT(carcinus.health < carcinus_health, "A strong weapon hit did not hurt the carcinus")

/// Żaba samobójca wybucha przy ataku, a od wypatrzenia ofiary żyje tylko chwilę
/datum/unit_test/planet_fauna_woda_frogs

/datum/unit_test/planet_fauna_woda_frogs/Run()
	var/mob/living/basic/frog/suicide/frog = new(run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	frog.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, victim)
	frog.Life(1, 1)
	TEST_ASSERT(frog.death_timer, "The suicide frog did not start counting down after spotting a target")
	frog.expire()
	TEST_ASSERT_EQUAL(frog.stat, DEAD, "The suicide frog did not die at the end of its time")
	qdel(frog)
	frog = new(run_loc_floor_bottom_left)
	// Kolejka wybuchów rusza już po teście i losowo rozbiera ściany wspólnego pokoju testowego,
	// więc żaba wybucha z zerowym zasięgiem: ta sama ścieżka ataku, bez szkód w pokoju
	frog.RemoveElement(/datum/element/explode_on_attack)
	frog.AddElement(/datum/element/explode_on_attack, -1, 0, 0)
	frog.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(QDELETED(frog), "The suicide frog did not blow up on attack")
	// Szczątki żaby lecą od wybuchu (dryf w próżni testowej mapy), sprzątamy je od razu
	for(var/obj/effect/decal/cleanable/blood/gibs/gibs in range(3, run_loc_floor_bottom_left))
		qdel(gibs)
	// Śmieciowa żaba sama szuka ofiary
	var/mob/living/basic/frog/crazy/trash = allocate(/mob/living/basic/frog/crazy, run_loc_floor_bottom_left)
	TEST_ASSERT(locate(/datum/ai_planning_subtree/simple_find_target) in trash.ai_controller.planning_subtrees, "The trash frog does not look for targets")

/// Foki wołają dorosłe foki i morsy na napastnika, foczka trzyma się dorosłych i dorasta
/datum/unit_test/planet_fauna_woda_seals

/datum/unit_test/planet_fauna_woda_seals/Run()
	var/mob/living/basic/seal/pup/pup = new(run_loc_floor_bottom_left)
	var/mob/living/basic/seal/adult = allocate(/mob/living/basic/seal, get_step(run_loc_floor_bottom_left, NORTH))
	var/mob/living/basic/walrus/walrus = allocate(/mob/living/basic/walrus, get_step(run_loc_floor_bottom_left, NORTHEAST))
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	SEND_SIGNAL(pup, COMSIG_ATOM_WAS_ATTACKED, attacker)
	TEST_ASSERT(attacker in adult.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST], "The adult seal did not defend the pup")
	TEST_ASSERT(attacker in walrus.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST], "The walrus did not defend the seal pup")
	TEST_ASSERT(attacker in pup.ai_controller.blackboard[BB_BASIC_MOB_RETALIATE_LIST], "The pup does not know whom to flee from")
	// Foczka szuka dorosłej foki
	var/datum/ai_behavior/find_mom/find_mom = GET_AI_BEHAVIOR(/datum/ai_behavior/find_mom)
	find_mom.perform(1, pup.ai_controller, BB_FIND_MOM_TYPES, BB_IGNORE_MOM_TYPES, BB_FOUND_MOM)
	TEST_ASSERT_EQUAL(pup.ai_controller.blackboard[BB_FOUND_MOM], adult, "The pup did not find the adult seal")
	// Karmienie leczy
	adult.adjustBruteLoss(20)
	var/health_before = adult.health
	var/obj/item/food/snack
	for(var/i in 1 to 20)
		if(adult.health > health_before)
			break
		if(QDELETED(snack))
			snack = allocate(/obj/item/food/meat/slab, run_loc_floor_bottom_left)
			snack.name = "kawałek mięsa"
		adult.attackby(snack, attacker)
	TEST_ASSERT(adult.health > health_before, "Feeding did not heal the seal")
	// Mięsa foki nie je, a w trybie walki przekąska to cios
	var/obj/item/food/meat/slab/seal/seal_meat = allocate(/obj/item/food/meat/slab/seal, run_loc_floor_bottom_left)
	adult.attackby(seal_meat, attacker)
	TEST_ASSERT(!QDELETED(seal_meat), "The seal ate seal meat")
	var/obj/item/food/weapon_snack = allocate(/obj/item/food/meat/slab, run_loc_floor_bottom_left)
	attacker.combat_mode = TRUE
	adult.attackby(weapon_snack, attacker)
	attacker.combat_mode = FALSE
	TEST_ASSERT(!QDELETED(weapon_snack), "The seal ate food from someone in combat mode")
	// Foczka dorasta w fokę
	var/datum/component/growth_and_differentiation/growth = pup.GetComponent(/datum/component/growth_and_differentiation)
	TEST_ASSERT(growth, "The seal pup does not grow up")
	var/mob/living/grown = growth.grow(TRUE)
	TEST_ASSERT(istype(grown, /mob/living/basic/seal) && !istype(grown, /mob/living/basic/seal/pup), "The seal pup grew into [grown?.type]")
	qdel(grown)

	// Stado fok: matriarchini, dorosłe i foczki
	for(var/mob/living/creature in range(3, run_loc_floor_top_right))
		qdel(creature)
	new /obj/effect/spawner/woda_seal_herd(run_loc_floor_top_right)
	var/matriarchs = 0
	var/pups = 0
	var/adults = 0
	for(var/mob/living/basic/seal/seal in range(3, run_loc_floor_top_right))
		if(istype(seal, /mob/living/basic/seal/matriarch))
			matriarchs++
		else if(istype(seal, /mob/living/basic/seal/pup))
			pups++
		else
			adults++
		qdel(seal)
	for(var/mob/living/basic/walrus/herd_walrus in range(3, run_loc_floor_top_right))
		qdel(herd_walrus)
	TEST_ASSERT(matriarchs == 1 && pups >= 1 && adults >= 1, "The seal herd spawned [matriarchs] matriarchs, [adults] adults and [pups] pups")

/// Kosmorekin wlecze ofiarę i po śmierci wypuszcza plazmę, rekinek wysysa krew
/datum/unit_test/planet_fauna_woda_space_sharks

/datum/unit_test/planet_fauna_woda_space_sharks/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/basic/carp/cosmoshark/shark = allocate(/mob/living/basic/carp/cosmoshark, start)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(start, EAST))
	shark.tackle.tackle_chance = 100
	TEST_ASSERT(shark.tackle.Trigger(target = victim), "The cosmoshark could not tackle the human next to it")
	TEST_ASSERT(shark.tackle.steps_left >= 3, "The cosmoshark did not start dragging the human")
	shark.tackle.drag_step()
	TEST_ASSERT_EQUAL(victim.x, start.x + 2, "The cosmoshark did not drag the human a tile further")
	TEST_ASSERT_EQUAL(shark.loc, victim.loc, "The cosmoshark is not dragging along with the human")
	shark.tackle.stop_dragging()
	TEST_ASSERT(!shark.tackle.steps_left, "The cosmoshark keeps dragging after letting go")
	// Na lawę nie wlecze
	var/turf/hazard = get_step(victim, shark.dir)
	var/old_turf_type = hazard.type
	hazard.ChangeTurf(/turf/open/lava/smooth)
	var/turf/victim_turf = victim.loc
	shark.tackle.start_dragging(victim, 3)
	shark.tackle.drag_step()
	TEST_ASSERT_EQUAL(victim.loc, victim_turf, "The cosmoshark dragged the human onto lava")
	shark.tackle.stop_dragging()
	hazard.ChangeTurf(old_turf_type)
	var/datum/gas_mixture/air = shark.loc.return_air()
	var/plasma_before = air.get_moles(GAS_PLASMA)
	shark.death()
	air = shark.loc.return_air()
	TEST_ASSERT(air.get_moles(GAS_PLASMA) > plasma_before, "The dead cosmoshark did not release plasma")

	var/mob/living/basic/carp/sharkminnow/minnow = allocate(/mob/living/basic/carp/sharkminnow, start)
	TEST_ASSERT(minnow.body_color, "The sharkminnow has no body colour")
	minnow.adjustBruteLoss(30)
	var/minnow_health = minnow.health
	var/mob/living/carbon/human/bitten = allocate(/mob/living/carbon/human, get_step(start, NORTH))
	minnow.melee_attack(bitten, ignore_cooldown = TRUE)
	TEST_ASSERT(minnow.health > minnow_health, "The sharkminnow did not heal from the bite")
	TEST_ASSERT(bitten.is_bleeding(), "The sharkminnow bite did not make the human bleed")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
