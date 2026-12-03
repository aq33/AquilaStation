// AQUILA - wykopaliska (nauka, PR B): skuwanie dziwnej skały, tabela łupów, maszyny i rekonstruktor.
// Makra TEST_ASSERT są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc test ma własne kopie.
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// Skucie dokładnie do głębokości i pędzel dają znalezisko, a skucie za głęboko je niszczy
/datum/unit_test/aquila_excavation_dig

/datum/unit_test/aquila_excavation_dig/Run()
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
	var/turf/T = get_turf(user)
	var/obj/item/excavation_tool/hammer/hammer = allocate(/obj/item/excavation_tool/hammer)
	var/obj/item/excavation_tool/brush/brush = allocate(/obj/item/excavation_tool/brush)

	// Właściwa głębokość: młotek do znaleziska, pędzel odsłania
	var/obj/item/excavation_rock/rock = new(T, /obj/item/excavation_fossil/bone, EXCAVATION_TIER_COMMON)
	var/datum/component/excavatable/dig = rock.GetComponent(/datum/component/excavatable)
	TEST_ASSERT(dig, "Dziwna skała nie ma komponentu skuwania")
	TEST_ASSERT(dig.item_depth > dig.dug_depth, "Znalezisko leży nie głębiej niż to, co już skuto")
	hammer.dig_amount = dig.item_depth - dig.dug_depth
	hammer.excavate(dig, user)
	TEST_ASSERT(!QDELETED(rock), "Skała zniknęła po skuciu dokładnie do znaleziska")
	TEST_ASSERT(dig.dug_depth == dig.item_depth, "Młotek nie skuł ustawionej głębokości")
	brush.excavate(dig, user)
	TEST_ASSERT(QDELETED(rock), "Pędzel na głębokości znaleziska nie odsłonił go")
	var/obj/item/excavation_fossil/bone/found = locate() in T
	TEST_ASSERT(found, "Odsłonięcie nie dało znaleziska")
	qdel(found)

	// Pędzel przed znaleziskiem oczyszcza 1 cm i nic nie odsłania
	rock = new(T, /obj/item/excavation_fossil/bone, EXCAVATION_TIER_COMMON)
	dig = rock.GetComponent(/datum/component/excavatable)
	var/before = dig.dug_depth
	brush.excavate(dig, user)
	TEST_ASSERT(dig.dug_depth == before + 1, "Pędzel nie oczyścił 1 cm")
	TEST_ASSERT(!QDELETED(rock), "Pędzel przed znaleziskiem zniszczył skałę")

	// Za głęboko: skała się kruszy, znaleziska nie ma
	hammer.dig_amount = dig.item_depth - dig.dug_depth + 1
	hammer.excavate(dig, user)
	TEST_ASSERT(QDELETED(rock), "Skucie za głęboko nie zniszczyło skały")
	TEST_ASSERT(!(locate(/obj/item/excavation_fossil) in T), "Skucie za głęboko dało znalezisko")

	// Ściana ze stanowiskiem wysypuje dziwne skały po rozkuciu
	var/turf/wall_turf = locate(T.x + 1, T.y, T.z)
	var/old_type = wall_turf.type
	var/turf/closed/mineral/wall = wall_turf.ChangeTurf(/turf/closed/mineral)
	wall.mark_excavation_site(2)
	wall.gets_drilled()
	var/rocks = 0
	for(var/obj/item/excavation_rock/dropped in wall_turf)
		rocks++
		qdel(dropped)
	TEST_ASSERT(rocks == 2, "Ściana ze stanowiskiem dała [rocks] dziwnych skał zamiast 2")
	wall_turf.ChangeTurf(old_type)

/// Tabela łupów ma tylko poprawne typy, a każdy da się utworzyć
/datum/unit_test/aquila_excavation_loot

/datum/unit_test/aquila_excavation_loot/Run()
	var/turf/T = run_loc_floor_bottom_left
	for(var/tier in GLOB.excavation_loot)
		var/list/table = GLOB.excavation_loot[tier]
		TEST_ASSERT(length(table), "Pusty stopień łupów [tier]")
		for(var/find_type in table)
			TEST_ASSERT(ispath(find_type, /obj/item) || ispath(find_type, /obj/effect/spawner) || ispath(find_type, /obj/structure), "Zły typ w łupach: [find_type]")
			TEST_ASSERT(table[find_type] > 0, "Typ [find_type] ma wagę 0")
			var/atom/movable/found = excavation_spawn_find(find_type, T)
			if(ispath(find_type, /obj/effect/spawner))
				TEST_ASSERT(isnull(found), "Spawner [find_type] nie zniknął")
			else
				TEST_ASSERT(istype(found, find_type), "Nie udało się utworzyć [find_type]")
	for(var/atom/movable/leftover in T)
		if(!ismob(leftover))
			qdel(leftover)

#undef TEST_ASSERT
