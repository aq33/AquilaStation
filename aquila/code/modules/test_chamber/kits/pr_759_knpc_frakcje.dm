// aq33/AquilaStation#759 - warianty frakcji Syndykatu dla KNPC

/datum/test_chamber_kit/pr_759
	name = "PR 759: korporacje Syndykatu (warianty KNPC)"
	pr = "aq33/AquilaStation#759"
	description = "Czterech szturmowców Syndykatu, po jednym z każdego wariantu (imię mówi który). 1) Obejrzyj ich → oczekiwane: klasyczny w skafandrze ODST; Cybersun w hardsuicie Cybersun z hełmem (bez plecaka odrzutowego); Gorlex w czarno-czerwonym skafandrze i hełmie; Interdyne w czarnym skafandrze medycznym i hełmie. Każdy ma butlę w schowku skafandra. 2) Przeszukaj plecaki → oczekiwane: Gorlex ma dodatkowy granat odłamkowy i magazynek, Interdyne dwa dodatkowe medipeny. 3) Zrań Interdyne → oczekiwane: leczy się medipenami dłużej niż pozostali. 4) Rzuć granat odłamkowy między Cybersun a klasycznego → oczekiwane: Cybersun traci wyraźnie mniej zdrowia. 5) Na prawdziwym abordażu (admin: wczytaj wnętrze okrętu Syndykatu) → oczekiwane: cała załoga jednego okrętu w tym samym wariancie."
	items = list(
		/mob/living/carbon/human/ai_boarder/syndicate/assault = 4,
	)

/datum/test_chamber_kit/pr_759/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/list/variants = list()
	for(var/variant_type in GLOB.aq_knpc_variants)
		variants += GLOB.aq_knpc_variants[variant_type]
	var/index = 0
	for(var/mob/living/carbon/human/ai_boarder/syndicate/knpc in spawned)
		index++
		if(index > length(variants))
			break
		var/datum/knpc_variant/variant = variants[index]
		knpc.apply_knpc_variant(variant)
		knpc.real_name = variant.name
		knpc.name = knpc.real_name
