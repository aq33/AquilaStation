// Mokry magazyn: płaszcz wodny stojaka na amunicję, mokra amunicja, rzut worka prochu; upadek z piętra i wyłomy w kadłubie

/datum/test_chamber_kit/pr_739
	name = "PR 739: mokry magazyn, upadki, wyłomy"
	pr = "aq33/AquilaStation#739"
	description = "1) Rzucaj workiem prochu o ścianę i w ludzi: nie zaczyna syczeć. 2) Polej worek gaśnicą albo wodą ze zlewki: examine pokazuje „Jest mokry”. Podpal kafel (zapalniczka na plazmie albo ogień z zestawu): mokry worek nie syczy, suchy syczy, a polany w trakcie syczenia gaśnie. 3) Mokry worek w bramce prochu działa pokładowego daje połowę mocy i bramka syczy, że proch pali się słabo. 4) Stojak na amunicję z zestawu: examine pokazuje pusty płaszcz wodny. Przy zamkniętym panelu wlej wodę zlewką (do 100 j.). Załaduj worki, wysadź obok granat: część worków nie reaguje, a woda w płaszczu spada; bij stojak, a woda wycieka. 5) Skocz kilka razy z dwóch pięter: kręgosłup łamie się rzadko, częściej tylko stłuczenie albo nic. 6) Na okręcie gracza z wrogiem AI: wyłomy po trafieniach przy zbitym pancerzu sięgają najwyżej 4–5 pól w głąb, a seria w jedno miejsce nie głębiej niż 6."
	items = list(
		/obj/item/powder_bag = 4,
		/obj/item/extinguisher = 1,
		/obj/item/reagent_containers/glass/beaker/large = 2,
		/obj/item/grenade/syndieminibomb/concussion = 1,
		/obj/item/lighter = 1,
	)

/datum/test_chamber_kit/pr_739/setup(list/spawned, list/turfs, turf/center, mob/user)
	// stojak przy Initialize wciąga amunicję ze swojego kafla, więc stawiamy go tam, gdzie zestaw niczego nie położył
	var/turf/spot = locate(center.x + 2, center.y + 2, center.z)
	for(var/turf/open/T in turfs)
		if(!(locate(/obj/item) in T) && !is_blocked_turf(T, TRUE))
			spot = T
			break
	new /obj/machinery/ammo_sorter(spot)
	for(var/obj/item/reagent_containers/glass/beaker/large/beaker in spawned)
		beaker.reagents.add_reagent(/datum/reagent/water, 100)
