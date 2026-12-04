// Kapłan przeciw nadprzyrodzonym (aquila/code/modules/religion/)

/datum/test_chamber_kit/pr_750
	name = "Kapłan przeciw nadprzyrodzonym"
	pr = "aq33/AquilaStation#750"
	description = "Zestaw daje kultystę, wampira i jego sługę (manekiny) oraz sprzęt kapłana. \
		1) Woda święcona: wstrzyknij słudze strzykawkami co najmniej 30 j., po ok. 2,5 min przestaje być sługą; szybciej: weź rolę kapłana (VV holy_role na umyśle), Biblia poza trybem walki na słudze z wodą we krwi, 5 s. \
		2) Wampir: woda święcona w nim odbiera vitae (licznik krwi), ochlapanie zlewką parzy. \
		3) Test krwi: pobierz strzykawką krew kultysty, wlej do zlewki i dodaj 5 j. soli święconej z drugiej zlewki: płomienie nad zlewką. Krew zwykłej osoby tylko rozpuszcza sól. \
		4) Święty implant: wszczep kultyście, sprawdź, że nie użyje run ani talizmanów. \
		5) Konfesjonał: zawieś obie ramy na ścianach w dwóch pomieszczeniach, przykręć śrubokrętem, mów przez :i, głos ma być nieznany; emag zdejmuje blokadę częstotliwości. \
		6) Kaplica i odporność kapłana na Hipnozę wymagają kaplicy na mapie i graczy: sprawdź w zwykłej rundzie."
	items = list(
		/mob/living/carbon/human = 3,
		/obj/item/storage/book/bible = 1,
		/obj/item/nullrod = 1,
		/obj/item/reagent_containers/food/drinks/bottle/holywater = 2,
		/obj/item/reagent_containers/syringe = 2,
		/obj/item/reagent_containers/glass/beaker = 2,
		/obj/item/storage/box/aq_holyimp = 1,
		/obj/item/wallframe/intercom/aq_confessional = 2,
		/obj/item/screwdriver = 1,
		/obj/item/card/emag = 1,
	)

/datum/test_chamber_kit/pr_750/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/list/humans = list()
	for(var/mob/living/carbon/human/H in spawned)
		H.mind_initialize()
		humans += H
	if(length(humans) >= 3)
		var/mob/living/carbon/human/cultist = humans[1]
		cultist.real_name = "Kultysta"
		cultist.name = cultist.real_name
		var/datum/antagonist/cult/cult_datum = new
		cult_datum.ignore_implant = TRUE
		cultist.mind.add_antag_datum(cult_datum)
		var/mob/living/carbon/human/vampire_mob = humans[2]
		vampire_mob.real_name = "Wampir"
		vampire_mob.name = vampire_mob.real_name
		var/datum/antagonist/vampire/vampire = new
		vampire.silent = TRUE
		vampire_mob.mind.add_antag_datum(vampire)
		var/mob/living/carbon/human/vassal_mob = humans[3]
		vassal_mob.real_name = "Sługa wampira"
		vassal_mob.name = vassal_mob.real_name
		vampire.make_vassal(vassal_mob)
	// Druga zlewka z solą święconą do testu krwi
	var/list/beakers = list()
	for(var/obj/item/reagent_containers/glass/beaker/B in spawned)
		beakers += B
	if(length(beakers))
		var/obj/item/reagent_containers/glass/beaker/salt_beaker = beakers[length(beakers)]
		salt_beaker.reagents.add_reagent(/datum/reagent/holy_salt, 20)
		salt_beaker.name = "zlewka z solą święconą"
