// aq33/AquilaStation#736 - trauma psychiczna (licznik, urazy z puli, rozmowa terapeutyczna)

/datum/test_chamber_kit/pr_736_wybrane_trauma
	name = "Wybrane: trauma psychiczna"
	pr = "aq33/AquilaStation#736"
	description = "Zestaw ustawia ci rolę Lekarza (rozmowę prowadzi tylko dział medyczny i psychiatra). Pierwszy człowiek ma licznik traumy 90, drugi 0 i uraz z puli (jąkanie). \
	1) Analizator zdrowia na pierwszym: „Wykryto poważny stres pourazowy”. Na drugim brak tej linii, jest uraz „jąkanie”. \
	2) Teczka terapeuty, klik na pierwszego poza trybem walki (w starych intencjach: pomoc): 8 s rozmowy, licznik spada o 35 (VV aq_psych_trauma 55, skaner: wyraźny). Druga rozmowa od razu: odmowa, przerwa 3 minuty. \
	3) Rozmowa z drugim (po VV aq_psych_next_therapy = 0 można powtarzać): 50% na wyleczenie jąkania. W trybie walki teczka zwyczajnie uderza. \
	4) Defibrylator na zabitym człowieku: po ożywieniu licznik +40. Odcięcie kończyny (piła) +25, wejście w krytyczny stan +15, porażenie prądem od 20 obrażeń +połowa obrażeń (do 25). \
	5) VV aq_psych_trauma 95 i porażenie lub krytyczny stan: postać dostaje losowy uraz (halucynacje, jąkanie, kaszel nerwowy albo fobia), licznik spada o 60. Neuryna albo mannitol leczą ten uraz jak zwykły łagodny. \
	6) Licznik spada sam ok. 1,2 na minutę, 3 razy szybciej przy dobrym nastroju, szybko z psykodyną. Teczki są w NanoMedzie, psychiatra dostaje jedną w plecaku. Przełącz język na angielski: komunikaty i skaner po angielsku."
	items = list(
		/obj/item/aq_therapy_folder = 1,
		/obj/item/healthanalyzer = 1,
		/obj/item/defibrillator/loaded = 1,
		/obj/item/reagent_containers/glass/bottle = 1,
		/obj/item/reagent_containers/syringe = 1,
		/mob/living/carbon/human = 2,
	)

/datum/test_chamber_kit/pr_736_wybrane_trauma/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	if(user?.mind && !user.aq_can_do_therapy())
		user.mind.assigned_role = JOB_NAME_MEDICALDOCTOR
	var/obj/item/reagent_containers/glass/bottle/bottle = locate() in spawned
	if(bottle)
		bottle.name = "butelka psykodyny"
		bottle.reagents.add_reagent(/datum/reagent/medicine/psicodine, 30)
	var/list/humans = list()
	for(var/mob/living/carbon/human/subject in spawned)
		humans += subject
	if(length(humans) < 2)
		return
	var/mob/living/carbon/human/stressed = humans[1]
	stressed.aq_psych_trauma = 90
	var/mob/living/carbon/human/traumatized = humans[2]
	traumatized.gain_trauma(/datum/brain_trauma/mild/stuttering, TRAUMA_RESILIENCE_BASIC)
