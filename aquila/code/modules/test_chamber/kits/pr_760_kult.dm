// aq33/AquilaStation#760 - powrót starego kultu krwi z limitem kultystów, więźniami i rytuałami

/datum/test_chamber_kit/pr_760
	name = "Kult krwi: stary kult z rytuałami"
	pr = "aq33/AquilaStation#760"
	description = "Zestaw robi z ciebie kultystę, a z 4 manekinów kultystów (razem 5 = pełny kult przy małej liczbie graczy). 1) Okno kultu (przycisk antagonisty): pasek mocy, kultyści i limit, 2 rytuały osobiste i 3 wspólne. 2) Narysuj sztyletem runę Ofiary, połóż na niej szóstego manekina i przywołaj z drugim kultystą: przy pełnym kulcie manekin dostaje upiorne więzy i zostaje więźniem, nie kultystą. 3) Rytuały: złóż małpę w ofierze na runie Ofiary, magią krwi wyłącz kamery impulsem, ogłusz i ześlij halucynacje na manekina, rań go sztyletem; nakreśl runy w kilku pomieszczeniach. Po każdym ukończonym rytuale moc rośnie i losuje się nowy. 4) Runa Nar'Sie: przy mocy poniżej 100% nie da się jej nakreślić. Pełną moc ustawisz w VV drużyny kultu (aquila_power = 100): przy 40% kultyści dostają czerwone oczy, przy 75% aureole."
	items = list(
		/obj/item/melee/cultblade/dagger = 1,
		/obj/item/stack/sheet/runed_metal/fifty = 1,
		/mob/living/carbon/human = 6,
		/mob/living/carbon/monkey = 2,
		/obj/machinery/camera = 3,
	)

/datum/test_chamber_kit/pr_760/setup(list/spawned, list/turfs, turf/center, mob/user)
	if(user?.mind && !iscultist(user))
		var/datum/antagonist/cult/user_cultist = new
		user_cultist.ignore_implant = TRUE
		user.mind.add_antag_datum(user_cultist)
	var/made = 0
	for(var/mob/living/carbon/human/dummy in spawned)
		if(made >= 4)
			break
		dummy.mind_initialize()
		var/datum/antagonist/cult/dummy_cultist = new
		dummy_cultist.ignore_implant = TRUE
		dummy.mind.add_antag_datum(dummy_cultist)
		made++
