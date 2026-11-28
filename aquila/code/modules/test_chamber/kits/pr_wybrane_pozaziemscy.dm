// aq33/AquilaStation#WYBRANE - Tajemniczy Pozaziemscy (pomysł z vgstation-coders/vgstation13#22239)

/datum/test_chamber_kit/pr_wybrane_pozaziemscy
	name = "Wybrane: Tajemniczy Pozaziemscy"
	pr = "aq33/AquilaStation#WYBRANE"
	description = "Zestaw robi z ciebie kosmitę (szare ciało, imię, strój, język Enigmatyczny) i stawia kapsułę grupy na środku komory. \
	1) Okno roli: rola grupy (wroga albo pokojowa) i dwa cele z jej puli. Admin: Check Antagonists → Tajemniczy Pozaziemscy. \
	2) Powiedz coś: w czacie mówisz po Enigmatycznemu (klika), Wspólnego nie wymówisz, ale go rozumiesz. Drugi gracz bez języka słyszy kliki; po 7 twoich wypowiedziach dostaje podpowiedź, po 15 rozumie (VV drużyny: heard_counts, learned_minds). \
	3) Obcy próbnik (lewa kieszeń) przyłóż poza trybem walki (w starym trybie: intencja pomocy) do drugiego gracza: wyskakuje pytanie o zgodę, „Tak” → po 2 s próbka (sample_donors). W trybie walki próbnik zwyczajnie uderza. Manekin bez gracza się nie zgodzi. \
	4) Obcy dar (plecak) daj manekinowi-kapitanowi: cel „Kontakt z dowództwem” liczy dar u żywego członka dowództwa. \
	5) Wywołaj regułę przez dynamica (Admin → Dynamic → Enigmatic Extraterrestrials, potrzebni 2 obserwatorzy) → ogłoszenie „Nieznany obiekt” i po ok. 20 s obca kapsuła spada w tunelach technicznych."
	items = list(
		/obj/item/aq_enigmatic_sampler = 1,
		/obj/item/aq_enigmatic_gift = 1,
		/mob/living/carbon/human = 1,
	)

/datum/test_chamber_kit/pr_wybrane_pozaziemscy/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	for(var/mob/living/carbon/human/dummy in spawned)
		dummy.mind_initialize()
		dummy.mind.assigned_role = JOB_NAME_CAPTAIN
		dummy.fully_replace_character_name(dummy.real_name, "Kapitan [dummy.real_name]")
	if(!ishuman(user) || !user.mind)
		return
	if(!user.mind.has_antag_datum(/datum/antagonist/aq_enigmatic))
		aq_enigmatic_transform(user)
		user.mind.add_antag_datum(/datum/antagonist/aq_enigmatic)
	var/datum/antagonist/aq_enigmatic/alien = user.mind.has_antag_datum(/datum/antagonist/aq_enigmatic)
	alien?.team?.home_turf = center
