/*
	Pochodzenia artefaktów (nauka, PR A, XA9, D23: 5 klasycznych)

	Pomysł z Goonstation (code/datums/controllers/artifact_controls.dm, /datum/artifact_origin): artefakty starożytne,
	marsjańskie, czarodziejskie, pradawne (eldritch) i prekursorów mają własny wygląd i własny zestaw ulubionych efektów.
	Grafika w aquila/icons/obj/xenoarchaeology/xenoartifact_origins_goon.dmi pochodzi z Goonstation
	(icons/obj/artifacts/artifactsitem.dmi, licencja CC-BY-NC-SA 3.0, https://github.com/goonstation/goonstation).

	U nas pochodzenie to materiał artefaktu: cechy bierze z puli materiału-rodzica (material_parent), ale efekty
	z ulubionych rodzin losuje cztery razy częściej. Zamiast tekstury materiału ma pełny sprite z Goona.
*/

/datum/xenoartifact_material/origin
	name = "nieznane pochodzenie"
	material_color = "#9a9a9a"
	material_parent = XENOA_BLUESPACE
	trait_flags = XENOA_BLUESPACE_TRAIT
	custom_price = 400
	instability_step = 2
	mask_icon = 'aquila/icons/obj/xenoarchaeology/xenoartifact_origins_goon.dmi'
	///Przedrostek stanów ikony w pliku z Goona
	var/origin_state = "ancient"
	///Rodziny efektów, które to pochodzenie losuje częściej
	var/list/favored_families = list()
	///Mnożnik wagi ulubionych rodzin
	var/favored_multiplier = 4

/datum/xenoartifact_material/origin/get_mask()
	return mutable_appearance(mask_icon, "[origin_state]-[rand(1, 7)]")

//Pełny sprite z Goona zostaje bez tekstury materiału, zostają tylko obrysy
/datum/xenoartifact_material/origin/get_texture()
	return icon('icons/effects/effects.dmi', "nothing")

/datum/xenoartifact_material/origin/get_majors()
	var/list/pool = ..()
	if(!length(favored_families))
		return pool
	pool = pool.Copy()
	for(var/datum/xenoartifact_trait/trait as anything in pool)
		if(initial(trait.xenoa_family) in favored_families)
			pool[trait] *= favored_multiplier
	return pool

/datum/xenoartifact_material/origin/ancient
	name = "starożytny"
	material_color = "#7f8fa6"
	material_parent = XENOA_PLASMA
	trait_flags = XENOA_PLASMA_TRAIT
	origin_state = "ancient"
	favored_families = list(XENOA_FAMILY_ELECTROMAGNETIC, XENOA_FAMILY_ENVIRONMENT)
	examine_hint = "Zimna, gładka i kanciasta bryła, która cicho buczy. Starożytne maszyny zwykle działają na energię i otoczenie."
	label_icon = "microchip"

/datum/xenoartifact_material/origin/martian
	name = "marsjański"
	material_color = "#c76b6b"
	material_parent = XENOA_BLUESPACE
	trait_flags = XENOA_BLUESPACE_TRAIT
	origin_state = "martian"
	favored_families = list(XENOA_FAMILY_ORGANIC)
	examine_hint = "Ciepła, mięsista grudka, w której czuć słabe pulsowanie. Marsjańskie twory zwykle działają na ciało."
	label_icon = "heart"

/datum/xenoartifact_material/origin/wizard
	name = "czarodziejski"
	material_color = "#8a6bd1"
	material_parent = XENOA_BLUESPACE
	trait_flags = XENOA_BLUESPACE_TRAIT
	origin_state = "wizard"
	favored_families = list(XENOA_FAMILY_PSIONIC, XENOA_FAMILY_BLUESPACE)
	examine_hint = "Ozdobny, wytworny przedmiot, przyjemny w dotyku. Czarodziejskie artefakty zwykle działają na umysł i przestrzeń."
	label_icon = "hat-wizard"

/datum/xenoartifact_material/origin/eldritch
	name = "pradawny"
	material_color = "#5a2a3a"
	material_parent = XENOA_URANIUM
	trait_flags = XENOA_URANIUM_TRAIT
	trait_malfunctions = 1
	max_trait_malfunctions = 2
	instability_step = 15
	custom_price = 550
	origin_state = "eldritch"
	favored_families = list(XENOA_FAMILY_NECROTIC)
	examine_hint = "Złowieszczy, odpychający przedmiot. Dotyk budzi niepokój. Pradawne relikwie zwykle mają coś wspólnego ze śmiercią."
	label_icon = "skull"

/datum/xenoartifact_material/origin/precursor
	name = "prekursorów"
	material_color = "#c9a227"
	material_parent = XENOA_PLASMA
	trait_flags = XENOA_PLASMA_TRAIT
	origin_state = "precursor"
	favored_families = list(XENOA_FAMILY_SYNTHESIS)
	examine_hint = "Toporne, metalowe urządzenie, złożone jakby na szybko. Wynalazki prekursorów zwykle coś wytwarzają."
	label_icon = "cogs"
