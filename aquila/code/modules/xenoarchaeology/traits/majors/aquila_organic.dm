/*
	Efekty organiczne (nauka, PR A, PRC5, A1–A27)
	Pomysły z Bay (xenoarchaeology/effects), Goon, Polaris, Nova, Monkestation, SS14, vg, Archangel i Tegustation,
	napisane od nowa na naszym systemie cech. Siła: leczenie 25 na rodzaj obrażeń (D10). Groźne pozycje rzadziej (D65).
*/

/// A1 Leczenie: 25 obrażeń każdego rodzaju u celu
/datum/xenoartifact_trait/major/healing
	label_name = "Healing"
	label_desc = "Healing: artefakt pulsuje ciepłym światłem. Dotknięta istota odzyskuje zdrowie."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 9
	conductivity = 12
	///Ile leczy każdego rodzaju obrażeń
	var/heal_amount = 25

/datum/xenoartifact_trait/major/healing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		xenoa_heal(victim)
	xenoa_finish()

/datum/xenoartifact_trait/major/healing/proc/xenoa_heal(mob/living/victim)
	var/amount = heal_amount * xenoa_power()
	victim.heal_overall_damage(amount, amount)
	victim.adjustToxLoss(-amount)
	victim.adjustOxyLoss(-amount)
	new /obj/effect/temp_visual/heal(get_turf(victim), "#80F5FF")
	to_chat(victim, "<span class='notice'>Ciepło artefaktu rozlewa się po twoim ciele.</span>")

/// A2 Cudowne uzdrowienie: leczy wszystkich w promieniu 5 kafli
/datum/xenoartifact_trait/major/healing/miracle
	label_name = "Healing Δ"
	label_desc = "Healing Δ: artefakt wysyła falę uzdrawiającego światła. Leczy wszystkie istoty wokół."
	register_targets = FALSE
	rarity = XENOA_TRAIT_WEIGHT_RARE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	weight = 12
	conductivity = 12

/datum/xenoartifact_trait/major/healing/miracle/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_living_in_range(5))
		xenoa_heal(victim)

/datum/xenoartifact_trait/major/healing/miracle/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("leczyć wszystkich wokół siebie"))

/// A3 Ranienie
/datum/xenoartifact_trait/major/harming
	label_name = "Harming"
	label_desc = "Harming: artefakt wydziela kłujące, chore światło. Rani dotkniętą istotę."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 9
	conductivity = 15
	var/damage = 10

/datum/xenoartifact_trait/major/harming/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/amount = damage * xenoa_power()
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.adjustBruteLoss(amount)
		victim.adjustFireLoss(amount)
		victim.adjustToxLoss(amount)
		to_chat(victim, "<span class='danger'>Skóra pali cię w miejscu, gdzie dotknęło cię światło artefaktu!</span>")
		xenoa_log(victim, "zranił")
	xenoa_finish()

/// A4 Kradzież życia: z celu do trzymającego
/datum/xenoartifact_trait/major/leeching
	label_name = "Leeching"
	label_desc = "Leeching: artefakt łączy się wiązką z celem i przelewa jego zdrowie trzymającemu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 12
	conductivity = 9
	var/drain = 15

/datum/xenoartifact_trait/major/leeching/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/mob/living/holder = xenoa_holder()
	var/amount = drain * xenoa_power()
	for(var/mob/living/victim as anything in xenoa_focus_living())
		if(victim == holder)
			continue
		victim.adjustBruteLoss(amount)
		var/atom/beam_source = component_parent.parent
		beam_source.Beam(victim, icon_state = "drain_life", time = 1 SECONDS)
		to_chat(victim, "<span class='danger'>Czujesz, jak coś wysysa z ciebie siły!</span>")
		holder?.heal_overall_damage(amount, 0)
	xenoa_finish()

/// A5 Łącznik życia: wyrównuje obrażenia celów
/datum/xenoartifact_trait/major/linking
	label_name = "Linking"
	label_desc = "Linking: artefakt splata istoty wokół wiązkami i dzieli między nie ich rany po równo."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 15
	conductivity = 9

/datum/xenoartifact_trait/major/linking/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/list/victims = xenoa_living_in_range()
	if(length(victims) < 2)
		return
	var/brute = 0
	var/burn = 0
	for(var/mob/living/victim as anything in victims)
		brute += victim.getBruteLoss()
		burn += victim.getFireLoss()
	brute /= length(victims)
	burn /= length(victims)
	for(var/mob/living/victim as anything in victims)
		victim.adjustBruteLoss(brute - victim.getBruteLoss())
		victim.adjustFireLoss(burn - victim.getFireLoss())
		var/atom/beam_source = component_parent.parent
		beam_source.Beam(victim, icon_state = "lichbeam", time = 1 SECONDS)
		to_chat(victim, "<span class='warning'>Przez chwilę czujesz cudzy ból jak własny.</span>")

/// A6 Upust krwi
/datum/xenoartifact_trait/major/bloodletting
	label_name = "Bloodletting"
	label_desc = "Bloodletting: artefakt przyciąga krew. Z porów celu tryska krew."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 6
	conductivity = 15
	var/blood_amount = 40

/datum/xenoartifact_trait/major/bloodletting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		if(!victim.blood_volume || (NOBLOOD in victim.dna?.species?.species_traits))
			continue
		victim.blood_volume = max(victim.blood_volume - blood_amount * xenoa_power(), 0)
		victim.add_splatter_floor(get_turf(victim))
		to_chat(victim, "<span class='danger'>Krew tryska ci z porów skóry!</span>")
	xenoa_finish()

/// A7 Uzupełnianie krwi
/datum/xenoartifact_trait/major/sanguine
	label_name = "Sanguine"
	label_desc = "Sanguine: artefakt jest ciepły i wilgotny. Odnawia krew dotkniętej istoty."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 6
	conductivity = 18
	var/blood_amount = 60

/datum/xenoartifact_trait/major/sanguine/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		if(NOBLOOD in victim.dna?.species?.species_traits)
			continue
		victim.blood_volume = min(victim.blood_volume + blood_amount * xenoa_power(), BLOOD_VOLUME_NORMAL)
		to_chat(victim, "<span class='notice'>Czujesz przypływ ciepła i sił.</span>")
	xenoa_finish()

/// A8 Zrastanie kości
/datum/xenoartifact_trait/major/knitting
	label_name = "Knitting"
	label_desc = "Knitting: artefakt cicho trzeszczy jak zrastająca się kość. Zrasta złamania celu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 9
	conductivity = 18

/datum/xenoartifact_trait/major/knitting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		var/fixed = FALSE
		for(var/datum/wound/wound as anything in victim.get_all_wounds())
			if(istype(wound, /datum/wound/blunt))
				wound.remove_wound()
				fixed = TRUE
		if(fixed)
			to_chat(victim, "<span class='notice'>Słyszysz trzask i czujesz, jak kości wskakują na miejsce.</span>")
	xenoa_finish()

/// A9 Leczenie narządów
/datum/xenoartifact_trait/major/mending
	label_name = "Mending"
	label_desc = "Mending: artefakt jest lekko lepki. Leczy narządy wewnętrzne celu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 12
	conductivity = 15
	var/heal_amount = 15

/datum/xenoartifact_trait/major/mending/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		for(var/obj/item/organ/organ as anything in victim.internal_organs)
			organ.applyOrganDamage(-heal_amount * xenoa_power())
		to_chat(victim, "<span class='notice'>Coś w środku przestaje boleć.</span>")
	xenoa_finish()

/// A10 Wymiana życia: ożywia zmarłego w pobliżu kosztem zdrowia dotykającego
/datum/xenoartifact_trait/major/resurrecting
	label_name = "Resurrecting"
	label_desc = "Resurrecting: artefakt bierze życie od dotykającego i oddaje je zmarłemu obok."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 18
	conductivity = 21
	///Ile obrażeń dostaje dawca
	var/price = 60

/datum/xenoartifact_trait/major/resurrecting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/list/donors = xenoa_focus_living()
	xenoa_finish()
	if(!length(donors))
		return
	var/mob/living/donor = donors[1]
	for(var/mob/living/carbon/dead in range(2, xenoa_turf()))
		if(dead.stat != DEAD || dead == donor)
			continue
		if(!dead.revive(TRUE))
			continue
		dead.mind?.grab_ghost()
		donor.adjustBruteLoss(price * xenoa_power())
		donor.visible_message("<span class='danger'>Wiązka światła przepływa z [donor] do [dead]!</span>", "<span class='userdanger'>Artefakt wyrywa z ciebie część życia!</span>")
		xenoa_log(dead, "ożywił kosztem [key_name(donor)]")
		return

/// A11 Zmiana DNA
/datum/xenoartifact_trait/major/scrambling
	label_name = "Scrambling"
	label_desc = "Scrambling: artefakt brzęczy na częstotliwości DNA. Przestawia geny celu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 15
	conductivity = 6

/datum/xenoartifact_trait/major/scrambling/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		if(!victim.has_dna())
			continue
		scramble_dna(victim, TRUE, TRUE, 20 * xenoa_power())
		to_chat(victim, "<span class='warning'>Czujesz mrowienie w każdej komórce ciała.</span>")
		xenoa_log(victim, "przestawił DNA")
	xenoa_finish()

/// A12 Moc genetyczna: losowa mutacja na 2 minuty
/datum/xenoartifact_trait/major/mutating
	label_name = "Mutating"
	label_desc = "Mutating: artefakt jest pokryty drobnymi helisami. Na chwilę daje celowi losową mutację."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 15
	conductivity = 9
	var/list/mutations = list(HULK, XRAY, TK, TELEPATHY, STRONG, BLINDMUT, CLOWNMUT, DWARFISM, NERVOUS)

/datum/xenoartifact_trait/major/mutating/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		if(!victim.has_dna())
			continue
		victim.dna.add_mutation(pick(mutations), MUT_OTHER, 2 MINUTES)
		xenoa_log(victim, "dał mutację")
	xenoa_finish()

/// A13 Przemiana rasy: na minutę (wersja trwała odpada, bo zmienia postać gracza)
/datum/xenoartifact_trait/major/polymorphic
	label_name = "Polymorphic"
	label_desc = "Polymorphic: artefakt zmienia kształt w dłoni. Na chwilę zmienia rasę celu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 18
	conductivity = 6
	var/list/species_options = list(/datum/species/lizard, /datum/species/ethereal, /datum/species/human, /datum/species/moth)

/datum/xenoartifact_trait/major/polymorphic/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		var/datum/species/old_species = victim.dna?.species?.type
		//Już przemieniony czeka na powrót: druga przemiana zapisałaby rasę tymczasową jako „starą”
		if(!(old_species in species_options) || victim.has_status_effect(/datum/status_effect/xenoa_polymorph))
			continue
		var/new_species = pick(species_options - old_species)
		victim.apply_status_effect(/datum/status_effect/xenoa_polymorph, old_species, new_species)
		//set_species może spać (sloty dłoni), więc poza sygnałem
		INVOKE_ASYNC(victim, TYPE_PROC_REF(/mob, set_species), new_species)
		to_chat(victim, "<span class='warning'>Twoje ciało zmienia kształt!</span>")
	xenoa_finish()

/// Czasowa przemiana rasy (Polymorphic): na koniec przywraca rasę, ale tylko jeśli nikt jej w międzyczasie nie zmienił
/datum/status_effect/xenoa_polymorph
	id = "xenoa_polymorph"
	duration = 1 MINUTES
	tick_interval = -1
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = null
	var/old_species
	var/new_species

/datum/status_effect/xenoa_polymorph/on_creation(mob/living/new_owner, set_old_species, set_new_species)
	old_species = set_old_species
	new_species = set_new_species
	return ..()

/datum/status_effect/xenoa_polymorph/on_remove()
	if(QDELETED(owner) || !ishuman(owner))
		return
	var/mob/living/carbon/human/human_owner = owner
	if(human_owner.dna?.species?.type != new_species)
		return
	INVOKE_ASYNC(human_owner, TYPE_PROC_REF(/mob, set_species), old_species)

/// A14 Menażeria: zwierzęta w zasięgu zamieniają się w inne
/datum/xenoartifact_trait/major/menagerie
	label_name = "Menagerie"
	label_desc = "Menagerie: artefakt pachnie zoo. Zwierzęta wokół zamieniają się w inne zwierzęta."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	weight = 6
	conductivity = 6
	var/list/animals = list(/mob/living/basic/pet/cat, /mob/living/basic/pet/dog/corgi, /mob/living/basic/pet/fox, /mob/living/basic/goat, /mob/living/basic/chicken, /mob/living/basic/cow, /mob/living/basic/rabbit, /mob/living/basic/sheep, /mob/living/basic/crab, /mob/living/basic/mouse, /mob/living/basic/lizard)

/datum/xenoartifact_trait/major/menagerie/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/animal as anything in xenoa_living_in_range(3))
		if(!isanimal_or_basicmob(animal) || animal.maxHealth > 150)
			continue
		//Tylko żywe zwierzęta: bez botów, dronów, konstruktów, duchów i holoparasitów
		if(!(MOB_ORGANIC in animal.mob_biotypes) || (MOB_ROBOTIC in animal.mob_biotypes) || (MOB_SPIRIT in animal.mob_biotypes) || (MOB_EPIC in animal.mob_biotypes))
			continue
		var/new_type = pick(animals - animal.type)
		var/mob/living/new_animal = new new_type(get_turf(animal))
		animal.mind?.transfer_to(new_animal)
		new /obj/effect/temp_visual/small_smoke/halfsecond(get_turf(animal))
		qdel(animal)

/datum/status_effect/xenoa_buff/inert
	id = "xenoa_inert"
	buff_traits = list(TRAIT_NOMETABOLISM)
	start_message = "<span class='warning'>Czujesz dziwną pustkę w żyłach.</span>"
	end_message = "<span class='notice'>Pustka w żyłach mija.</span>"

/// A15 Blokada odczynników
/datum/xenoartifact_trait/major/inert
	label_name = "Inert"
	label_desc = "Inert: artefakt jest chemicznie martwy. Na kilka minut zatrzymuje działanie chemii w ciele celu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 6
	conductivity = 3

/datum/xenoartifact_trait/major/inert/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/inert, rand(1, 3) MINUTES * xenoa_power())
	xenoa_finish()

/datum/status_effect/xenoa_buff/haste
	id = "xenoa_haste"
	start_message = "<span class='notice'>Nogi same niosą cię do przodu!</span>"
	end_message = "<span class='notice'>Zwalniasz.</span>"

/datum/status_effect/xenoa_buff/haste/on_apply()
	owner.add_movespeed_modifier("xenoa_haste", TRUE, 100, override = TRUE, multiplicative_slowdown = -0.5)
	return ..()

/datum/status_effect/xenoa_buff/haste/on_remove()
	owner.remove_movespeed_modifier("xenoa_haste")
	return ..()

/// A16 Przyspieszenie
/datum/xenoartifact_trait/major/hastening
	label_name = "Hastening"
	label_desc = "Hastening: artefakt drga w szybkim rytmie. Cel przez chwilę biega szybciej."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 12

/datum/xenoartifact_trait/major/hastening/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/haste, rand(10, 120) SECONDS * xenoa_power())
	xenoa_finish()

/datum/status_effect/xenoa_buff/blast_shield
	id = "xenoa_blast_shield"
	buff_traits = list(TRAIT_BOMBIMMUNE)
	start_message = "<span class='notice'>Otacza cię cienka, twarda poświata.</span>"
	end_message = "<span class='notice'>Poświata wokół ciebie gaśnie.</span>"

/datum/status_effect/xenoa_buff/faraday
	id = "xenoa_faraday"
	buff_traits = list(TRAIT_SHOCKIMMUNE)
	start_message = "<span class='notice'>Włosy stają ci dęba, ale prąd cię omija.</span>"
	end_message = "<span class='notice'>Włosy opadają.</span>"

/datum/status_effect/xenoa_buff/fortify
	id = "xenoa_fortify"
	start_message = "<span class='notice'>Skóra twardnieje ci jak kora.</span>"
	end_message = "<span class='notice'>Skóra mięknie.</span>"

/datum/status_effect/xenoa_buff/fortify/on_apply()
	if(!ishuman(owner))
		return FALSE
	var/mob/living/carbon/human/human_owner = owner
	human_owner.physiology.damage_resistance += 20
	return ..()

/datum/status_effect/xenoa_buff/fortify/on_remove()
	var/mob/living/carbon/human/human_owner = owner
	human_owner.physiology.damage_resistance -= 20
	return ..()

/// A17 Tymczasowa osłona: odporność na wybuchy
/datum/xenoartifact_trait/major/fortifying
	label_name = "Fortifying"
	label_desc = "Fortifying: artefakt otacza cel twardą poświatą, która chroni przed wybuchami."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 21
	conductivity = 3
	var/status_type = /datum/status_effect/xenoa_buff/blast_shield

/datum/xenoartifact_trait/major/fortifying/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.apply_status_effect(status_type, rand(10, 120) SECONDS * xenoa_power())
	xenoa_finish()

/datum/xenoartifact_trait/major/fortifying/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("chronić przed wybuchami"))

/datum/xenoartifact_trait/major/fortifying/faraday
	label_name = "Fortifying Δ"
	label_desc = "Fortifying Δ: artefakt otacza cel poświatą, która odprowadza prąd."
	status_type = /datum/status_effect/xenoa_buff/faraday
	conductivity = 6

/datum/xenoartifact_trait/major/fortifying/faraday/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("chronić przed prądem"))

/datum/xenoartifact_trait/major/fortifying/hardened
	label_name = "Fortifying Σ"
	label_desc = "Fortifying Σ: artefakt utwardza skórę celu, który przez chwilę jest bardziej wytrzymały."
	status_type = /datum/status_effect/xenoa_buff/fortify
	conductivity = 9

/datum/xenoartifact_trait/major/fortifying/hardened/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("zwiększać wytrzymałość"))

/datum/status_effect/xenoa_buff/dodge
	id = "xenoa_dodge"
	duration = 20 SECONDS
	start_message = "<span class='notice'>Świat zwalnia. Widzisz każdy nadlatujący pocisk.</span>"
	end_message = "<span class='notice'>Świat wraca do zwykłego tempa.</span>"

/datum/status_effect/xenoa_buff/dodge/on_apply()
	RegisterSignal(owner, COMSIG_ATOM_PRE_BULLET_ACT, PROC_REF(dodge))
	return ..()

/datum/status_effect/xenoa_buff/dodge/on_remove()
	UnregisterSignal(owner, COMSIG_ATOM_PRE_BULLET_ACT)
	return ..()

/datum/status_effect/xenoa_buff/dodge/proc/dodge(mob/living/source, obj/item/projectile/hitting_projectile, def_zone)
	SIGNAL_HANDLER

	if(source.blood_volume < BLOOD_VOLUME_OKAY)
		return NONE
	source.blood_volume -= 10
	source.visible_message("<span class='warning'>[source] w ostatniej chwili uchyla się przed [hitting_projectile]!</span>")
	return COMPONENT_BULLET_PIERCED

/// A18 Nienaturalna zwinność: unik przed pociskami, za krew
/datum/xenoartifact_trait/major/evasive
	label_name = "Evasive"
	label_desc = "Evasive: artefakt wyostrza zmysły celu. Przez chwilę unika pocisków, płacąc za to krwią."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 3
	conductivity = 21

/datum/xenoartifact_trait/major/evasive/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/dodge)
	xenoa_finish()

/// A19 Przeskok planarny: kilka kafli do przodu, tylko po wolnej drodze
/datum/xenoartifact_trait/major/leaping
	label_name = "Leaping"
	label_desc = "Leaping: artefakt przerzuca cel kilka kroków do przodu, w kierunku, w którym patrzy."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 6
	conductivity = 21
	var/max_distance = 4

/datum/xenoartifact_trait/major/leaping/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		if(victim.buckled || victim.anchored)
			continue
		var/turf/destination = get_turf(victim)
		for(var/i in 1 to round(max_distance * xenoa_power()))
			var/turf/next = get_step(destination, victim.dir)
			if(!next || is_blocked_turf(next, TRUE))
				break
			destination = next
		if(destination == get_turf(victim))
			continue
		new /obj/effect/temp_visual/dir_setting/ninja/phase/out(get_turf(victim), victim.dir)
		victim.forceMove(destination)
		new /obj/effect/temp_visual/dir_setting/ninja/phase(destination, victim.dir)
	xenoa_finish()

/// A20 Petryfikacja
/datum/xenoartifact_trait/major/petrifying
	label_name = "Petrifying"
	label_desc = "Petrifying: artefakt jest zimny jak kamień. Na chwilę zamienia cel w posąg."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 27
	conductivity = 3

/datum/xenoartifact_trait/major/petrifying/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		victim.petrify(10 SECONDS * xenoa_power())
		xenoa_log(victim, "spetryfikował")
	xenoa_finish()

/// A21 Oślepienie
/datum/xenoartifact_trait/major/blinding
	label_name = "Blinding"
	label_desc = "Blinding: artefakt pochłania światło. Oślepia cel na dłuższy czas."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 6
	conductivity = 24

/datum/xenoartifact_trait/major/blinding/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.blind_eyes(20 * xenoa_power())
		to_chat(victim, "<span class='userdanger'>Świat znika w czerni!</span>")
	xenoa_finish()

/// A22 Grzmotnięcie
/datum/xenoartifact_trait/major/bonking
	label_name = "Bonking"
	label_desc = "Bonking: artefakt z całej siły rzuca cel o ziemię."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 30
	conductivity = 3

/datum/xenoartifact_trait/major/bonking/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.Knockdown(3 SECONDS * xenoa_power())
		victim.adjustBruteLoss(5)
		playsound(get_turf(victim), 'sound/weapons/punch1.ogg', 50, TRUE)
		victim.visible_message("<span class='warning'>Niewidzialna siła rzuca [victim] o ziemię!</span>")
	xenoa_finish()

/// A23 Rozbrojenie
/datum/xenoartifact_trait/major/disarming
	label_name = "Disarming"
	label_desc = "Disarming: artefakt szarpie za dłonie. Istoty wokół upuszczają to, co trzymają."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 3
	conductivity = 24

/datum/xenoartifact_trait/major/disarming/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/mob/living/holder = xenoa_holder()
	for(var/mob/living/victim as anything in xenoa_living_in_range(3))
		if(victim == holder)
			continue
		if(victim.drop_all_held_items())
			to_chat(victim, "<span class='warning'>Coś wyrywa ci wszystko z rąk!</span>")

/// A24 Zraszacz
/datum/xenoartifact_trait/major/sprinkling
	label_name = "Sprinkling"
	label_desc = "Sprinkling: artefakt jest zawsze mokry. Gasi płonące istoty i zrasza podłogę wodą."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 12
	conductivity = 24

/datum/xenoartifact_trait/major/sprinkling/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_living_in_range(2))
		victim.extinguish_mob()
		victim.adjust_fire_stacks(-10)
	for(var/turf/open/floor in range(1, xenoa_turf()))
		floor.MakeSlippery(TURF_WET_WATER, 10 SECONDS)
	playsound(xenoa_turf(), 'sound/effects/spray3.ogg', 50, TRUE)

/// A25 Czystość
/datum/xenoartifact_trait/major/cleansing
	label_name = "Cleansing"
	label_desc = "Cleansing: artefakt pachnie mydłem. Czyści wszystko wokół z krwi i brudu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 27

/datum/xenoartifact_trait/major/cleansing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/turf/tile in range(component_parent.target_range + 1, xenoa_turf()))
		SEND_SIGNAL(tile, COMSIG_COMPONENT_CLEAN_ACT, CLEAN_STRENGTH_BLOOD)
		for(var/atom/movable/thing in tile)
			if(is_cleanable(thing))
				qdel(thing)
			else if(isitem(thing) || ishuman(thing))
				SEND_SIGNAL(thing, COMSIG_COMPONENT_CLEAN_ACT, CLEAN_STRENGTH_BLOOD)

/// A26 Obcy chirurg: wszczepia implant, cybernetyczny narząd albo mechaniczną kończynę
/datum/xenoartifact_trait/major/augmenting
	label_name = "Augmenting"
	label_desc = "Augmenting: artefakt wysuwa obce narzędzia chirurgiczne. Przerabia ciało dotykającego."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	weight = 24
	conductivity = 24
	var/list/organs = list(/obj/item/organ/heart/cybernetic, /obj/item/organ/lungs/cybernetic, /obj/item/organ/liver/cybernetic)
	var/list/limbs = list(/obj/item/bodypart/l_arm/robot, /obj/item/bodypart/r_arm/robot, /obj/item/bodypart/l_leg/robot, /obj/item/bodypart/r_leg/robot)
	var/list/implants = list(/obj/item/implant/tracking, /obj/item/implant/health, /obj/item/implant/radio)

/datum/xenoartifact_trait/major/augmenting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		victim.visible_message("<span class='danger'>Z [component_parent.parent] wysuwają się obce narzędzia i wbijają w [victim]!</span>", "<span class='userdanger'>Obce narzędzia wbijają się w twoje ciało!</span>")
		playsound(get_turf(victim), 'sound/weapons/circsawhit.ogg', 50, TRUE)
		INVOKE_ASYNC(victim, TYPE_PROC_REF(/mob, emote), "scream")
		switch(rand(1, 3))
			if(1)
				var/obj/item/organ/new_organ_type = pick(organs)
				var/obj/item/organ/new_organ = new new_organ_type()
				new_organ.Insert(victim, FALSE, TRUE)
			if(2)
				var/obj/item/bodypart/new_limb_type = pick(limbs)
				var/obj/item/bodypart/new_limb = new new_limb_type()
				new_limb.replace_limb(victim, TRUE)
			if(3)
				var/obj/item/implant/new_implant_type = pick(implants)
				var/obj/item/implant/new_implant = new new_implant_type()
				if(!new_implant.implant(victim, null, TRUE))
					qdel(new_implant)
		victim.adjustBruteLoss(10)
		xenoa_log(victim, "przerobił chirurgicznie")
	xenoa_finish()

/// A27 Kopia: tworzy ciało bez gracza wyglądające jak dotykający
/datum/xenoartifact_trait/major/duplicating
	label_name = "Duplicating"
	label_desc = "Duplicating: artefakt kopiuje ciało dotykającego. Kopia nie ma umysłu."
	xenoa_family = XENOA_FAMILY_ORGANIC
	flags = XENOA_TRAITS_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	weight = 27
	conductivity = 27
	///Ile kopii zrobił artefakt (najwyżej 2)
	var/copies = 0

/datum/xenoartifact_trait/major/duplicating/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		if(copies >= 2 || !victim.has_dna())
			break
		copies++
		//transfer_identity może spać (zmiana rasy), więc poza sygnałem
		INVOKE_ASYNC(src, PROC_REF(make_copy), victim, get_turf(component_parent.parent))
		xenoa_log(victim, "skopiował")
	xenoa_finish()

/datum/xenoartifact_trait/major/duplicating/proc/make_copy(mob/living/carbon/human/victim, turf/where)
	if(QDELETED(victim) || !where || !component_parent)
		return
	var/mob/living/carbon/human/copy = new(where)
	victim.dna.transfer_identity(copy, TRUE)
	copy.real_name = victim.real_name
	copy.name = victim.real_name
	copy.updateappearance(mutcolor_update = TRUE)
	copy.domutcheck()
	copy.visible_message("<span class='danger'>[component_parent.parent] wypluwa nagą kopię [victim]!</span>")
