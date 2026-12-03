// aq33/AquilaStation#0 - Nauka C: biologia, nanity i psionika (raport/nauka_09_decyzje.md, PR C). Numer PR do uzupełnienia.

/datum/test_chamber_kit/pr_nauka_c
	name = "Nauka C: biologia, nanity i psionika"
	pr = "aq33/AquilaStation#0"
	description = "1) Nanity: w programatorze nanitów sprawdź nowe programy (ostrze z nanitów, wampiryczna synteza, piramida, rój, S.L.O.), wgraj ostrze i użyj go w obu trybach sterowania. 2) Szlamy: karmnik ze świeżym mięsem karmi szlamy obok; szlam rośnie z wiekiem (badaniem widać wiek). 3) Anomality: rdzeń pyro prawym przyciskiem (albo na intencji rozbrajania) w dłoni budzi anomalit; sprawdź jego moc. Neuromody: użyj w dłoni (fotoregeneracja, telepatia, język). 4) Infuser DNA: włóż próbkę tkanki kolosa i człowieka, uruchom; ma powstać narząd i raport badania gatunku z punktami. 5) Psionika: pierwszy człowiek jest przebudzonym psionikiem (ranga 3, moce w HUD), drugi ma uśpiony gen. Przejmij pierwszego i użyj mocy z celem (kliknięcie) w obu trybach sterowania; załóż folię i sprawdź, że moce nie działają. Drugiemu podaj olej lotofagów (ma się obudzić), a pierwszemu toksynę łamiącą umysł (moce znikają, gen zostaje). 6) Migotanie: skryba ogłasza migotanie na kanale nauki (badanie pokazuje liczbę), sonda daje punkty i podnosi migotanie, drenaż je obniża (podłącz zasilanie albo użyj zasilania areny)."
	items = list(
		/obj/machinery/nanite_chamber = 1,
		/obj/machinery/computer/nanite_chamber_control = 1,
		/obj/machinery/nanite_programmer = 1,
		/obj/item/disk/nanite_program = 2,
		/obj/machinery/slime_feeder = 1,
		/mob/living/simple_animal/slime = 2,
		/obj/item/food/meat/slab = 3,
		/obj/item/assembly/signaler/anomaly/pyro = 1,
		/obj/item/neuromod/photoregen = 1,
		/obj/item/neuromod/telepathy = 1,
		/obj/item/neuromod/language = 1,
		/obj/machinery/dna_infuser = 1,
		/obj/item/infuser_sample = 1,
		/mob/living/carbon/human = 2,
		/obj/item/clothing/head/foilhat = 1,
		/obj/item/reagent_containers/glass/bottle/lotophagoi_oil = 1,
		/obj/item/reagent_containers/glass/bottle/mindbreaker = 1,
		/obj/machinery/noosphere_scribe = 1,
		/obj/machinery/psionic_prober = 1,
		/obj/machinery/psionic_drain = 1,
	)

/datum/test_chamber_kit/pr_nauka_c/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	var/obj/item/infuser_sample/sample = locate() in spawned
	sample?.source_type = /mob/living/simple_animal/hostile/megafauna/colossus
	sample?.name = "próbka tkanki (kolos)"
	var/list/humans = list()
	for(var/mob/living/carbon/human/person in spawned)
		humans += person
	if(length(humans) >= 2)
		var/mob/living/carbon/human/psion = humans[1]
		psion.give_psionic_potential()
		psion.psionic_awaken("komora testowa")
		psion.psi_rank = 3
		psion.psionic_awaken("komora testowa")
		var/mob/living/carbon/human/sleeper = humans[2]
		sleeper.give_psionic_potential()

/obj/item/reagent_containers/glass/bottle/lotophagoi_oil
	name = "butelka oleju lotofagów"
	desc = "Gęsty, słodki olej o fioletowym połysku."
	list_reagents = list(/datum/reagent/lotophagoi_oil = 30)

/obj/item/reagent_containers/glass/bottle/mindbreaker
	name = "butelka toksyny łamiącej umysł"
	desc = "Łagodny halucynogen, który odbiera psionikom moce."
	list_reagents = list(/datum/reagent/toxin/mindbreaker = 30)
