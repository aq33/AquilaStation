// Nauka B: wykopaliska (dziwne skały, narzędzia, maszyny, głazy, skamieliny, rekonstruktor)

/datum/test_chamber_kit/pr_nauka_b
	name = "Nauka B: wykopaliska"
	pr = "aq33/AquilaStation#0"
	description = "1) Ściana obok areny ma stanowisko (dziwne żyłki): rozkuj ją kilofem, wypadną dziwne skały. \
	2) Skała: skaner głębokości podaje przedział, taśma pokazuje, ile skuto; młotek (użyj w ręce, żeby ustawić cm) skuwa, pędzel odsłania na dokładnej głębokości. Za głęboko: skała się kruszy. \
	3) Sprawdź oba tryby sterowania: skuwanie to zwykły lewy klik narzędziem w skałę (w combat mode i na intencjach)."
	items = list(
		/obj/item/pickaxe = 1,
		/obj/item/excavation_tool/hammer = 1,
		/obj/item/excavation_tool/brush = 1,
		/obj/item/excavation_tool/measuring_tape = 1,
		/obj/item/excavation_tool/depth_scanner = 1,
		/obj/item/excavation_rock = 4,
	)

/datum/test_chamber_kit/pr_nauka_b/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	// Ściana ze stanowiskiem na skraju areny
	var/turf/edge = turfs[length(turfs)]
	if(edge)
		var/turf/closed/mineral/wall = edge.ChangeTurf(/turf/closed/mineral)
		wall.mark_excavation_site(2)
