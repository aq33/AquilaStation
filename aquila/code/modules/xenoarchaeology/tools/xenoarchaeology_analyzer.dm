/*
	Analizator anomalii i kontener anomalii (nauka, PR A: PRC2, PRC3)

	Analizator: pomysł z Baystation12 i NovaSector (artifact_analyzer + podest). Mówi tylko ogólnie: rodzinę efektu,
	czy działa dotykiem, na odległość czy obszarowo, liczbę usterek i niestabilność. Aktywatora nie zdradza.
	U nas podest jest wierzchem maszyny (artefakt kładzie się na niej jak na stole).
	Grafika: Goonstation (icons/obj/networked.dmi, „scanner”), CC-BY-NC-SA 3.0.

	Kontener anomalii: pomysł z Baystation12 i SS14. Artefakt w zamkniętym kontenerze nie działa (TRAIT_XENOA_CONTAINER).
*/

/datum/xenoartifact_trait
	///Rodzina efektu dla analizatora anomalii (XENOA_FAMILY_*); ważne dla efektów i usterek
	var/xenoa_family

/obj/machinery/xenoarchaeology_machine/lab/analyzer
	name = "analizator anomalii"
	desc = "Skaner, który bada artefakt położony na podeście i drukuje ogólny raport o jego działaniu."
	icon_state = "scanner0"
	use_cooldown_time = 4 SECONDS
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/analyzer
	///Czas skanu
	var/scan_time = 3 SECONDS
	///Trwa skan
	var/scanning = FALSE

/obj/machinery/xenoarchaeology_machine/lab/analyzer/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Połóż artefakt na podeście i użyj analizatora, aby wydrukować raport. Analizator nie ujawnia, co budzi artefakt.</span>"

/obj/machinery/xenoarchaeology_machine/lab/analyzer/run_stimulus()
	if(scanning)
		return
	var/list/artifacts = list()
	for(var/atom/movable/thing in get_target())
		if(thing.GetComponent(/datum/component/xenoartifact))
			artifacts += thing
	if(!length(artifacts))
		say("Nie wykryto artefaktu!")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return
	scanning = TRUE
	icon_state = "scanner-scanning"
	playsound(src, 'sound/machines/beep.ogg', 50, TRUE)
	addtimer(CALLBACK(src, PROC_REF(finish_scan), artifacts), scan_time)

/obj/machinery/xenoarchaeology_machine/lab/analyzer/proc/finish_scan(list/artifacts)
	scanning = FALSE
	icon_state = "scanner0"
	for(var/atom/movable/artifact as anything in artifacts)
		if(QDELETED(artifact) || artifact.loc != get_target())
			continue
		var/datum/component/xenoartifact/artifact_component = artifact.GetComponent(/datum/component/xenoartifact)
		if(!artifact_component)
			continue
		var/obj/item/paper/report = new(get_turf(src))
		report.name = "raport analizy: [artifact]"
		report.add_raw_text(xenoa_analysis_report(artifact, artifact_component))
		report.update_icon()
	playsound(src, 'sound/machines/twobeep.ogg', 50, TRUE)

/// Treść raportu analizatora: tylko ogólne dane, bez aktywatora
/proc/xenoa_analysis_report(atom/artifact, datum/component/xenoartifact/artifact_component)
	var/list/families = list()
	var/area_effect = FALSE
	for(var/datum/xenoartifact_trait/major/effect in artifact_component.traits_catagories[TRAIT_PRIORITY_MAJOR])
		families |= (effect.xenoa_family || XENOA_FAMILY_ENVIRONMENT)
		if(!effect.register_targets)
			area_effect = TRUE
	var/reach
	if(!length(families))
		reach = "brak wykrywalnego efektu"
	else if(area_effect)
		reach = "obszar wokół artefaktu"
	else if(artifact_component.target_range > 1)
		reach = "na odległość, do [artifact_component.target_range] kafli"
	else
		reach = "dotykiem"
	var/faults = length(artifact_component.traits_catagories[TRAIT_PRIORITY_MALFUNCTION])
	var/stability
	switch(artifact_component.instability)
		if(-INFINITY to 9)
			stability = "stabilny"
		if(9 to 29)
			stability = "lekko niestabilny"
		if(29 to 59)
			stability = "niestabilny"
		else
			stability = "skrajnie niestabilny"
	. = "<center><b>Raport analizatora anomalii</b></center><br>"
	. += "<b>Obiekt:</b> [artifact]<br>"
	. += "<b>Rodzina efektu:</b> [length(families) ? jointext(families, ", ") : "nieznana"]<br>"
	. += "<b>Działanie:</b> [reach]<br>"
	. += "<b>Usterki:</b> [faults]<br>"
	. += "<b>Stabilność:</b> [stability][artifact_component.artifact_material.instability_step ? ", rośnie z każdym użyciem" : ""]<br>"
	if(artifact_component.calcified)
		. += "<b>Uwaga:</b> artefakt jest zwapniony i bezwładny.<br>"
	if(artifact_component.calibrated)
		. += "<b>Uwaga:</b> artefakt jest skalibrowany.<br>"

/obj/item/circuitboard/machine/xenoarchaeology_machine/analyzer
	name = "analizator anomalii (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/lab/analyzer
	req_components = list(/obj/item/stock_parts/scanning_module = 2, /obj/item/stock_parts/micro_laser = 1)

/datum/design/board/xenoa_analyzer
	name = "Projekt maszyny (analizator anomalii)"
	desc = "Płytka drukowana: analizator anomalii."
	id = "xenoa_analyzer"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/analyzer
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Kontener anomalii
*/
/obj/structure/closet/crate/xenoartifact_container
	name = "kontener anomalii"
	desc = "Ekranowana skrzynia na artefakty. Dopóki jest zamknięta, artefakt w środku nie działa, więc można go bezpiecznie przewieźć."
	icon_state = "sci_secure_crate"
	icon_door = "sci_secure_crate"

/obj/structure/closet/crate/xenoartifact_container/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_XENOA_CONTAINER, INNATE_TRAIT)

/obj/structure/closet/crate/xenoartifact_container/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Artefakty w zamkniętym kontenerze nie reagują na nic.</span>"

/datum/supply_pack/science/xenoartifact_container
	name = "Kontener anomalii"
	desc = "Ekranowana skrzynia do bezpiecznego przewożenia artefaktów. Zamknięty w niej artefakt nie działa."
	cost = 1000
	contains = list()
	crate_name = "kontener anomalii"
	crate_type = /obj/structure/closet/crate/xenoartifact_container

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
//Rodziny istniejących efektów
/datum/xenoartifact_trait/major/animalize
	xenoa_family = XENOA_FAMILY_ORGANIC
/datum/xenoartifact_trait/major/projectile
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
/datum/xenoartifact_trait/major/combusting
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
/datum/xenoartifact_trait/major/displaced
	xenoa_family = XENOA_FAMILY_BLUESPACE
/datum/xenoartifact_trait/major/smoke
	xenoa_family = XENOA_FAMILY_SYNTHESIS
/datum/xenoartifact_trait/major/noise
	xenoa_family = XENOA_FAMILY_PSIONIC
/datum/xenoartifact_trait/major/shock
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
/datum/xenoartifact_trait/major/emp
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
/datum/xenoartifact_trait/major/emote
	xenoa_family = XENOA_FAMILY_PSIONIC
/datum/xenoartifact_trait/major/exchange
	xenoa_family = XENOA_FAMILY_ORGANIC
/datum/xenoartifact_trait/major/flash
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
/datum/xenoartifact_trait/major/growing
	xenoa_family = XENOA_FAMILY_ORGANIC
/datum/xenoartifact_trait/major/force
	xenoa_family = XENOA_FAMILY_BLUESPACE
/datum/xenoartifact_trait/major/freezing
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
/datum/xenoartifact_trait/major/hollow
	xenoa_family = XENOA_FAMILY_BLUESPACE
/datum/xenoartifact_trait/major/chem
	xenoa_family = XENOA_FAMILY_ORGANIC
/datum/xenoartifact_trait/major/illuminating
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
/datum/xenoartifact_trait/major/color
	xenoa_family = XENOA_FAMILY_SYNTHESIS
/datum/xenoartifact_trait/major/forcefield
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
/datum/xenoartifact_trait/major/gas
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
/datum/xenoartifact_trait/major/seeding
	xenoa_family = XENOA_FAMILY_SYNTHESIS
/datum/xenoartifact_trait/major/shadow_realm
	xenoa_family = XENOA_FAMILY_BLUESPACE
/datum/xenoartifact_trait/major/timestop
	xenoa_family = XENOA_FAMILY_BLUESPACE
