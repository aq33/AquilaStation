// AQUILA - testy fauny planet: grupa pustynia (aquila/code/modules/planets/fauna/pustynia/)
// Makra TEST_ASSERT* są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc test modularny ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// Każdy mob grupy pustynia powstaje z polską nazwą, ikonami i AI, i umiera bez runtime'ów
/datum/unit_test/planet_fauna_pustynia_spawn

/datum/unit_test/planet_fauna_pustynia_spawn/Run()
	var/static/list/mob_names = list(
		/mob/living/basic/mining/scorpion = "wielki skorpion",
		/mob/living/basic/pet/fox/fennec = "fenek",
		/mob/living/basic/mutant_lizard = "zmutowana jaszczurka",
		/mob/living/basic/mining/rockworm = "robak skalny",
		/mob/living/basic/ore_crab/quartz = "krab kwarcowy",
		/mob/living/basic/ore_crab/iron = "krab żelazny",
		/mob/living/basic/ore_crab/coal = "krab węglowy",
		/mob/living/basic/ore_crab/silver = "krab srebrny",
		/mob/living/basic/ore_crab/gold = "krab złoty",
		/mob/living/basic/ore_crab/uranium = "krab uranowy",
		/mob/living/basic/ore_crab/bananium = "krab bananowy",
		/mob/living/basic/trooper/looter = "szabrownik",
		/mob/living/basic/trooper/looter/big = "wielki szabrownik",
		/mob/living/basic/trooper/looter/crusher = "ciężki szabrownik",
		/mob/living/basic/trooper/looter/axe = "szabrownik z toporem",
		/mob/living/basic/trooper/looter/ranged = "szabrownik strzelec",
		/mob/living/basic/pet/ferret = "fretka",
		/mob/living/basic/pet/ferret/bandito = "Bandito",
	)
	var/runtimes_before = GLOB.total_runtimes
	for(var/mob_type in mob_names)
		var/mob/living/basic/creature = new mob_type(run_loc_floor_top_right)
		TEST_ASSERT(!QDELETED(creature), "[mob_type] usunął się zaraz po pojawieniu")
		TEST_ASSERT_EQUAL(creature.name, mob_names[mob_type], "[mob_type] ma złą nazwę")
		TEST_ASSERT(creature.ai_controller, "[mob_type] nie ma kontrolera AI")
		TEST_ASSERT(icon_exists(creature.icon, creature.icon_state), "[mob_type] nie ma stanu ikony [creature.icon_state]")
		if(creature.icon_dead)
			TEST_ASSERT(icon_exists(creature.icon, creature.icon_dead), "[mob_type] nie ma martwego stanu ikony [creature.icon_dead]")
		if(creature.can_be_held)
			TEST_ASSERT(icon_exists(creature.held_lh, creature.held_state), "[mob_type] nie ma stanu trzymania [creature.held_state]")
			TEST_ASSERT(icon_exists(creature.held_rh, creature.held_state), "[mob_type] nie ma stanu trzymania w prawej ręce [creature.held_state]")
		creature.death()
		if(!QDELETED(creature))
			TEST_ASSERT_EQUAL(creature.stat, DEAD, "[mob_type] nie umarł")
			qdel(creature)
	for(var/obj/item/leftover in run_loc_floor_top_right)
		qdel(leftover)
	TEST_ASSERT_EQUAL(GLOB.total_runtimes, runtimes_before, "Tworzenie i zabijanie fauny pustyni wywołało runtime'y")

/// Kraby rudne wysypują po śmierci rudę swojego rodzaju i nie zostawiają zwłok
/datum/unit_test/planet_fauna_pustynia_ore_crabs

/datum/unit_test/planet_fauna_pustynia_ore_crabs/Run()
	for(var/crab_type in subtypesof(/mob/living/basic/ore_crab))
		var/mob/living/basic/ore_crab/crab = new crab_type(run_loc_floor_bottom_left)
		var/ore_type = crab.ore_type
		crab.death()
		TEST_ASSERT(QDELETED(crab), "[crab_type] zostawił zwłoki")
		var/obj/item/stack/ore = locate(ore_type) in run_loc_floor_bottom_left
		TEST_ASSERT(ore, "[crab_type] nie wysypał [ore_type]")
		TEST_ASSERT(ore.amount >= 1, "[crab_type] wysypał pusty stos")
		for(var/obj/item/stack/leftover in run_loc_floor_bottom_left)
			qdel(leftover)

/// Skorpion wstrzykuje jad i chwyta szczypcami, szabrownik znika i zostawia łup, strzelec ma broń
/datum/unit_test/planet_fauna_pustynia_attacks

/datum/unit_test/planet_fauna_pustynia_attacks/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/basic/mining/scorpion/scorpion = allocate(/mob/living/basic/mining/scorpion, get_step(run_loc_floor_bottom_left, EAST))
	scorpion.ai_controller.set_ai_status(AI_STATUS_OFF)
	scorpion.pinch_chance = 100
	scorpion.melee_attack(victim, ignore_cooldown = TRUE)
	TEST_ASSERT(victim.reagents.has_reagent(/datum/reagent/toxin/scorpion_venom), "Skorpion nie wstrzyknął jadu")
	TEST_ASSERT(victim.IsImmobilized(), "Skorpion nie chwycił ofiary szczypcami")
	TEST_ASSERT(victim.health < victim.maxHealth, "Skorpion nie zranił ofiary")

	var/mob/living/basic/trooper/looter/looter = new(run_loc_floor_top_right)
	looter.death()
	TEST_ASSERT(QDELETED(looter), "Szabrownik zostawił ciało (w Skyracie znika)")
	var/loot_count = 0
	for(var/obj/item/leftover in run_loc_floor_top_right)
		loot_count++
		qdel(leftover)
	TEST_ASSERT(loot_count > 0, "Szabrownik nie zostawił łupu")

	var/mob/living/basic/trooper/looter/ranged/gunman = allocate(/mob/living/basic/trooper/looter/ranged, run_loc_floor_top_right)
	TEST_ASSERT(gunman.GetComponent(/datum/component/ranged_attacks), "Szabrownik strzelec nie ma broni")

/// Robak skalny je rudę z ziemi, klejnotów nie je, po 10 kawałkach wymiotuje klejnot, a oswojony nie je z ręki
/datum/unit_test/planet_fauna_pustynia_rockworm

/datum/unit_test/planet_fauna_pustynia_rockworm/Run()
	var/mob/living/basic/mining/rockworm/worm = allocate(/mob/living/basic/mining/rockworm, run_loc_floor_bottom_left)
	worm.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/turf/food_spot = get_step(run_loc_floor_bottom_left, EAST)
	var/obj/item/stack/ore/glass/sand = new(food_spot, 2)
	SEND_SIGNAL(worm, COMSIG_LIVING_UNARMED_ATTACK, sand, TRUE, list())
	TEST_ASSERT_EQUAL(worm.eaten, 1, "Robak nie zjadł piasku")
	TEST_ASSERT(QDELETED(sand) || sand.amount == 1, "Robak nie zabrał kawałka piasku ze stosu")

	var/obj/item/stack/ore/diamond/gem_food = new(food_spot)
	SEND_SIGNAL(worm, COMSIG_LIVING_UNARMED_ATTACK, gem_food, TRUE, list())
	TEST_ASSERT_EQUAL(worm.eaten, 1, "Robak zjadł diament, który sam wymiotuje")
	for(var/obj/item/stack/leftover in food_spot)
		qdel(leftover)

	worm.eaten = worm.rocks_per_gem
	worm.vomit.Activate(get_step(run_loc_floor_bottom_left, NORTH))
	TEST_ASSERT_EQUAL(worm.eaten, 0, "Wymiot klejnotu nie odjął zjedzonej rudy")
	var/gems = 0
	for(var/obj/item/stack/ore/gem in range(5, worm))
		if(is_type_in_typecache(gem, GLOB.rockworm_gems))
			gems++
			qdel(gem)
	TEST_ASSERT_EQUAL(gems, 1, "Robak nie zwymiotował klejnotu")

	var/mob/living/carbon/human/feeder = allocate(/mob/living/carbon/human, food_spot)
	worm.tamed(feeder, null)
	TEST_ASSERT(worm.tamed, "Robak się nie oswoił")
	var/obj/item/stack/ore/iron/iron = new(food_spot)
	SEND_SIGNAL(worm, COMSIG_PARENT_ATTACKBY, iron, feeder, "")
	TEST_ASSERT(!QDELETED(iron) && iron.amount == 1, "Oswojony robak zjadł rudę z ręki")
	TEST_ASSERT_EQUAL(worm.eaten, 0, "Oswojony robak policzył rudę z ręki")
	qdel(iron)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
