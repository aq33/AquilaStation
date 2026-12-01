// Tajemniczy Pozaziemscy: pomysł z vgstation-coders/vgstation13#22239 („Enigmatic Extraterrestrials”, nieskończony PR).
// Grupa 2–3 kosmitów, która dostaje wspólnie jedną losową rolę: wrogą albo pokojową. Wyglądają i mówią tak samo w obu rolach,
// więc załoga musi sama ocenić, z kim ma do czynienia. W oryginale byli to Szarzy z /vg/, u nas ciało Porywacza (te same szare
// sprite'y, które już mamy), ale bez telepatii: mówią na głos własnym językiem, który załoga uczy się rozumieć przez kontakt.

#define SPECIES_AQ_ENIGMATIC "aq_enigmatic"

/// Datum kosmity tego moba albo null (używane w plikach modułu enigmatic/)
#define IS_AQ_ENIGMATIC(mob) (mob?.mind?.has_antag_datum(/datum/antagonist/aq_enigmatic))

/// Język kosmitów. Załoga słyszy kliki i gwizdy, dopóki nie nasłucha się go dość długo (aq_enigmatic_learn_threshold).
/datum/language/aq_enigmatic
	name = "Enigmatyczny"
	desc = "Mowa Tajemniczych Pozaziemskich: ciąg klików, gwizdów i niskich pomruków. Kto dość długo jej słucha, zaczyna ją rozumieć."
	speech_verb = "klika"
	ask_verb = "gwiżdże pytająco"
	exclaim_verb = "piszczy"
	key = "7"
	space_chance = 35
	default_priority = 90
	flags = TONGUELESS_SPEECH | LANGUAGE_HIDE_ICON_IF_NOT_UNDERSTOOD
	icon_state = "xeno"
	syllables = list(
		"kli", "kla", "tik", "tok", "zii", "zuu", "qe", "qo", "vii", "ulu", "ix", "ax", "rr", "tch", "hm",
		"oo", "ii", "eek", "ook", "zt", "kt", "pt", "wi", "wu", "ssi", "ssa", "ny", "lu", "'", "''",
	)

/// Kosmici rozumieją Wspólny (przylecieli nas badać), ale mówić umieją tylko po swojemu
/datum/language_holder/aq_enigmatic
	understood_languages = list(/datum/language/common = list(LANGUAGE_ATOM),
								/datum/language/aq_enigmatic = list(LANGUAGE_ATOM))
	spoken_languages = list(/datum/language/aq_enigmatic = list(LANGUAGE_ATOM))

/// Zwykły język bez telepatii Porywaczy, za to z mową kosmitów
/obj/item/organ/tongue/aq_enigmatic
	name = "obcy język"
	desc = "Długi, rozdwojony na końcu organ. Wydaje dźwięki, których ludzkie gardło nie powtórzy."
	icon_state = "tongueayylmao"
	say_mod = "klika"
	taste_sensitivity = 101

/obj/item/organ/tongue/aq_enigmatic/Initialize(mapload)
	. = ..()
	languages_possible = languages_possible_base.Copy()
	languages_possible += typecacheof(/datum/language/aq_enigmatic)

/// Ciało Porywacza (szare sprite'y z gry) z własnym językiem; niedostępne w preferencjach
/datum/species/abductor/aq_enigmatic
	name = "\improper Pozaziemski"
	id = SPECIES_AQ_ENIGMATIC
	mutanttongue = /obj/item/organ/tongue/aq_enigmatic
	species_language_holder = /datum/language_holder/aq_enigmatic
	changesource_flags = MIRROR_BADMIN

/// Robi z człowieka kosmitę: ciało, imię, strój i języki. Wspólne dla reguły dynamica, zestawu komory i testów.
/proc/aq_enigmatic_transform(mob/living/carbon/human/H)
	if(!istype(H))
		return
	H.set_species(/datum/species/abductor/aq_enigmatic)
	var/datum/language/alien_language = GLOB.language_datum_instances[/datum/language/aq_enigmatic]
	H.fully_replace_character_name(H.real_name, alien_language.get_random_name(NEUTER, 1, 3))
	H.dna.update_dna_identity()
	for(var/obj/item/worn in H.get_equipped_items(TRUE))
		qdel(worn)
	H.equipOutfit(/datum/outfit/aq_enigmatic)
	// Język umysłu przechodzi z nim na każde ciało; Wspólnego kosmita nie wymówi, ale go rozumie
	var/datum/language_holder/holder = H.get_language_holder()
	if(H.mind)
		holder.update_atom_languages(H)
	holder.remove_language(/datum/language/common, understood = FALSE, spoken = TRUE)
	// Inne języki umysłu (np. z wcześniejszej roli) zostają tylko do rozumienia: kosmita mówi wyłącznie po swojemu
	for(var/language in holder.spoken_languages.Copy())
		if(language != /datum/language/aq_enigmatic)
			holder.remove_language(language, understood = FALSE, spoken = TRUE, source = LANGUAGE_MIND)
	holder.grant_language(/datum/language/aq_enigmatic, TRUE, TRUE, LANGUAGE_MIND)
	holder.grant_language(/datum/language/common, TRUE, FALSE, LANGUAGE_MIND)
	holder.selected_language = /datum/language/aq_enigmatic

#undef SPECIES_AQ_ENIGMATIC
