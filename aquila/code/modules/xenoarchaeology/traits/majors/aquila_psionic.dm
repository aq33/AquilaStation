/*
	Efekty psioniczne (nauka, PR A, PRC5, A28–A41)
	Pomysły z Bay, Polaris, Monkestation, Nova, SS14 (Nyanotrasen, Delta-V), vg, Urist, Goon i Archangel,
	napisane od nowa na naszym systemie cech. Nie mamy psioniki ani glimmeru, więc A37 daje telepatię.
*/

/// A28 Uśpienie (syntetyki odporne)
/datum/xenoartifact_trait/major/soporific
	label_name = "Soporific"
	label_desc = "Soporific: artefakt cicho mruczy kołysankę. Usypia dotkniętą istotę."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 9
	conductivity = 27

/datum/xenoartifact_trait/major/soporific/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		victim.drowsyness = max(victim.drowsyness, 10)
		to_chat(victim, "<span class='warning'>Powieki robią się ciężkie...</span>")
		if(prob(50 * xenoa_power()))
			victim.Sleeping(10 SECONDS)
	xenoa_finish()

/// A29 Ogłuszenie
/datum/xenoartifact_trait/major/stunning
	label_name = "Stunning"
	label_desc = "Stunning: artefakt uderza falą w układ nerwowy. Na chwilę paraliżuje cel."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	weight = 12
	conductivity = 27

/datum/xenoartifact_trait/major/stunning/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.Paralyze(2 SECONDS * xenoa_power())
		victim.adjust_stutter(10 SECONDS)
		to_chat(victim, "<span class='userdanger'>Mięśnie odmawiają ci posłuszeństwa!</span>")
	xenoa_finish()

/// A30 Przeczucia: dobre
/datum/xenoartifact_trait/major/empathic
	label_name = "Empathic"
	label_desc = "Empathic: artefakt nadaje uczucia prosto do głowy. Cel czuje spokój i radość."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 30
	///Myśli wysyłane celowi
	var/list/thoughts = list("Wszystko będzie dobrze.", "Czujesz, że ktoś się o ciebie troszczy.", "Ogarnia cię ciepły spokój.", "Masz ochotę kogoś uściskać.", "Ten dzień jest naprawdę udany.")
	var/mood_event = /datum/mood_event/xenoa_good_feeling
	var/span = "nicegreen"

/datum/xenoartifact_trait/major/empathic/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		to_chat(victim, "<span class='[span]'><i>[pick(thoughts)]</i></span>")
		SEND_SIGNAL(victim, COMSIG_ADD_MOOD_EVENT, "xenoa_feeling", mood_event)
		feeling_effect(victim)
	xenoa_finish()

/datum/xenoartifact_trait/major/empathic/proc/feeling_effect(mob/living/victim)
	return

/datum/xenoartifact_trait/major/empathic/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("wywoływać spokój"))

/// A30 Przeczucia: złe
/datum/xenoartifact_trait/major/empathic/dread
	label_name = "Empathic Δ"
	label_desc = "Empathic Δ: artefakt nadaje uczucia prosto do głowy. Cel czuje niepokój i strach."
	thoughts = list("Ktoś cię obserwuje.", "Coś tu jest bardzo nie tak.", "Zaraz stanie się coś złego.", "Nie odwracaj się.", "Ściany są coraz bliżej.")
	mood_event = /datum/mood_event/xenoa_bad_feeling
	span = "warning"
	conductivity = 27

/datum/xenoartifact_trait/major/empathic/dread/feeling_effect(mob/living/victim)
	victim.Dizzy(5)

/datum/xenoartifact_trait/major/empathic/dread/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("wywoływać strach"))

/// A31 Kanibalskie myśli
/datum/xenoartifact_trait/major/empathic/hunger
	label_name = "Empathic Σ"
	label_desc = "Empathic Σ: artefakt nadaje uczucia prosto do głowy. Cel nie może przestać myśleć o ludzkim mięsie."
	thoughts = list("Ciekawe, jak smakuje ludzkie mięso.", "Ten obok wygląda tak apetycznie...", "Jesteś głodny. Bardzo głodny.", "Mięso. Świeże mięso.")
	mood_event = /datum/mood_event/xenoa_cannibal_feeling
	span = "warning"
	conductivity = 24

/datum/xenoartifact_trait/major/empathic/hunger/feeling_effect(mob/living/victim)
	victim.Dizzy(5)
	if(iscarbon(victim) && prob(30))
		var/mob/living/carbon/carbon_victim = victim
		carbon_victim.adjust_disgust(20)

/datum/xenoartifact_trait/major/empathic/hunger/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("budzić głód ludzkiego mięsa"))

/datum/status_effect/xenoa_buff/berserk
	id = "xenoa_berserk"
	buff_traits = list(TRAIT_IGNOREDAMAGESLOWDOWN, TRAIT_STUNRESISTANCE)
	start_message = "<span class='userdanger'>Ogarnia cię czerwony szał! Ból przestaje mieć znaczenie!</span>"
	end_message = "<span class='notice'>Szał opada, a ból wraca.</span>"

/// A32 Szał
/datum/xenoartifact_trait/major/enraging
	label_name = "Enraging"
	label_desc = "Enraging: artefakt budzi w celu szał bojowy. Przez chwilę nie czuje bólu i trudno go ogłuszyć."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 15
	conductivity = 27

/datum/xenoartifact_trait/major/enraging/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/berserk, 30 SECONDS * xenoa_power())
		xenoa_log(victim, "wprowadził w szał")
	xenoa_finish()

/// A33 Zamiana umysłów: dwie osoby w zasięgu, czapka z folii chroni
/datum/xenoartifact_trait/major/swapping
	label_name = "Swapping"
	label_desc = "Swapping: artefakt miesza umysły. Dwie istoty wokół zamieniają się ciałami."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_DANGEROUS
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	weight = 18
	conductivity = 30

/datum/xenoartifact_trait/major/swapping/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/list/candidates = list()
	for(var/mob/living/carbon/human/victim in xenoa_living_in_range(3))
		if(!victim.mind || !victim.key || victim.stat != CONSCIOUS)
			continue
		if(istype(victim.head, /obj/item/clothing/head/foilhat) || victim.anti_magic_check(TRUE, FALSE, FALSE))
			continue
		candidates += victim
	if(length(candidates) < 2)
		return
	var/mob/living/carbon/human/first = pick_n_take(candidates)
	var/mob/living/carbon/human/second = pick_n_take(candidates)
	xenoa_swap(first, second)

/datum/xenoartifact_trait/major/swapping/proc/xenoa_swap(mob/living/first, mob/living/second)
	xenoa_log(first, "zamienił umysł z [key_name(second)]:")
	var/mob/dead/observer/ghost = second.ghostize(FALSE)
	first.mind.transfer_to(second)
	ghost.mind.transfer_to(first)
	if(ghost.key)
		first.key = ghost.key
	qdel(ghost)
	SEND_SOUND(first, sound('sound/magic/mandswap.ogg'))
	SEND_SOUND(second, sound('sound/magic/mandswap.ogg'))
	to_chat(first, "<span class='userdanger'>Budzisz się w obcym ciele!</span>")
	to_chat(second, "<span class='userdanger'>Budzisz się w obcym ciele!</span>")

/datum/status_effect/xenoa_buff/seer
	id = "xenoa_seer"
	start_message = "<span class='notice'>Zasłona między światami rzednie. Widzisz to, co zwykle niewidoczne.</span>"
	end_message = "<span class='notice'>Zasłona znowu gęstnieje.</span>"

/datum/status_effect/xenoa_buff/seer/on_apply()
	owner.see_override = SEE_INVISIBLE_OBSERVER
	owner.update_sight()
	return ..()

/datum/status_effect/xenoa_buff/seer/on_remove()
	owner.see_override = 0
	owner.update_sight()
	return ..()

/// A34 Wzrok wieszcza: widzenie duchów
/datum/xenoartifact_trait/major/seeing
	label_name = "Seeing"
	label_desc = "Seeing: artefakt otwiera oczy na drugą stronę. Cel przez chwilę widzi duchy i niewidzialne istoty."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 6
	conductivity = 30

/datum/xenoartifact_trait/major/seeing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/seer, 1 MINUTES * xenoa_power())
	xenoa_finish()

/datum/status_effect/xenoa_buff/haunted
	id = "xenoa_haunted"
	buff_traits = list(TRAIT_SIXTHSENSE)
	start_message = "<span class='warning'>Słyszysz szepty zmarłych.</span>"
	end_message = "<span class='notice'>Szepty zmarłych cichną.</span>"

/// A35 Nawiedzenie: żywi słyszą zmarłych, światła mrugają, przedmioty drgają
/datum/xenoartifact_trait/major/haunting
	label_name = "Haunting"
	label_desc = "Haunting: artefakt zaprasza duchy. Żywi wokół słyszą zmarłych, a światła i przedmioty zaczynają wariować."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 9
	conductivity = 30
	var/list/messages = list("Czujesz zimny oddech na karku.", "Ktoś szepcze twoje imię.", "Kątem oka widzisz ruch.", "Robi się bardzo zimno.")
	COOLDOWN_DECLARE(ghost_notify_cooldown)

/datum/xenoartifact_trait/major/haunting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	for(var/mob/living/victim as anything in xenoa_living_in_range(5))
		to_chat(victim, "<span class='warning'><i>[pick(messages)]</i></span>")
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/haunted, 1 MINUTES)
	for(var/obj/machinery/light/light in range(5, center))
		INVOKE_ASYNC(light, TYPE_PROC_REF(/obj/machinery/light, flicker), rand(3, 6))
	var/moved = 0
	for(var/obj/item/thing in range(3, center))
		if(thing == component_parent.parent || thing.anchored || moved >= 3)
			continue
		step(thing, pick(GLOB.alldirs))
		moved++
	//Z zegarem artefakt odpala co kilka sekund, więc duchy dostają powiadomienie najwyżej raz na 2 minuty
	if(COOLDOWN_FINISHED(src, ghost_notify_cooldown))
		COOLDOWN_START(src, ghost_notify_cooldown, 2 MINUTES)
		notify_ghosts("[component_parent.parent] przyzywa duchy.", source = component_parent.parent, action = NOTIFY_ORBIT, header = "Nawiedzenie")

/// A36 Gadające przedmioty: artefakt zapamiętuje rozmowy, a przedmioty wokół je powtarzają
/datum/xenoartifact_trait/major/parroting
	label_name = "Parroting"
	label_desc = "Parroting: artefakt nasłuchuje. Przedmioty wokół powtarzają to, co usłyszał."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 33
	///Zasłyszane zdania (najwyżej 20)
	var/list/heard = list()

/datum/xenoartifact_trait/major/parroting/register_parent(datum/source)
	. = ..()
	var/atom/movable/movable = component_parent?.parent
	if(!istype(movable))
		return
	movable.become_hearing_sensitive("xenoa_parroting")
	RegisterSignal(movable, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))

/datum/xenoartifact_trait/major/parroting/remove_parent(datum/source, pensive)
	var/atom/movable/movable = component_parent?.parent
	if(istype(movable))
		UnregisterSignal(movable, COMSIG_MOVABLE_HEAR)
		REMOVE_TRAIT(movable, TRAIT_HEARING_SENSITIVE, "xenoa_parroting")
	return ..()

/datum/xenoartifact_trait/major/parroting/proc/on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER

	var/message = hearing_args[HEARING_RAW_MESSAGE]
	if(!message || hearing_args[HEARING_SPEAKER] == component_parent?.parent || isitem(hearing_args[HEARING_SPEAKER]))
		return
	heard += message
	if(length(heard) > 20)
		heard.Cut(1, 2)

/datum/xenoartifact_trait/major/parroting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	if(!length(heard))
		return
	var/list/speakers = list()
	for(var/obj/item/thing in range(3, xenoa_turf()))
		if(thing != component_parent.parent)
			speakers += thing
	for(var/i in 1 to min(3, length(speakers)))
		var/obj/item/speaker = pick_n_take(speakers)
		INVOKE_ASYNC(speaker, TYPE_PROC_REF(/atom/movable, say), pick(heard))

/// A37 Przebudzenie psioniczne: u nas telepatia i czytanie myśli na kilka minut (brak systemu psioniki)
/datum/xenoartifact_trait/major/psionic
	label_name = "Psionic"
	label_desc = "Psionic: artefakt budzi uśpione zdolności umysłu. Cel na kilka minut zyskuje telepatię."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 21
	conductivity = 30

/datum/xenoartifact_trait/major/psionic/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/victim in xenoa_focus_living())
		if(!victim.has_dna())
			continue
		victim.dna.add_mutation(TELEPATHY, MUT_OTHER, 5 MINUTES)
		victim.dna.add_mutation(MINDREAD, MUT_OTHER, 5 MINUTES)
		to_chat(victim, "<span class='notice'>Słyszysz cudze myśli jak odległe radio.</span>")
	xenoa_finish()

/// A38 Dar mowy
/datum/xenoartifact_trait/major/polyglot
	label_name = "Polyglot"
	label_desc = "Polyglot: artefakt szepcze w nieznanych językach. Dotykający uczy się jednego z nich."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 6
	conductivity = 33
	var/list/languages = list(/datum/language/draconic, /datum/language/moffic, /datum/language/sylvan, /datum/language/beachbum, /datum/language/calcic, /datum/language/voltaic, /datum/language/uncommon, /datum/language/piratespeak)

/datum/xenoartifact_trait/major/polyglot/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		var/datum/language/language = pick(languages)
		victim.grant_language(language, TRUE, TRUE, LANGUAGE_MIND)
		to_chat(victim, "<span class='notice'>Nagle rozumiesz język: [initial(language.name)].</span>")
	xenoa_finish()

/// A39 Księga zaklęć: uczy losowego zaklęcia
/datum/xenoartifact_trait/major/arcane
	label_name = "Arcane"
	label_desc = "Arcane: artefakt pokrywają runy. Dotykający uczy się losowego zaklęcia."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	weight = 24
	conductivity = 33
	var/list/spells = list(/obj/effect/proc_holder/spell/aoe_turf/knock, /obj/effect/proc_holder/spell/targeted/smoke, /obj/effect/proc_holder/spell/targeted/forcewall, /obj/effect/proc_holder/spell/targeted/turf_teleport/blink, /obj/effect/proc_holder/spell/targeted/summonitem)

/datum/xenoartifact_trait/major/arcane/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		if(!victim.mind)
			continue
		var/list/options = spells.Copy()
		for(var/obj/effect/proc_holder/spell/known as anything in victim.mind.spell_list)
			options -= known.type
		if(!length(options))
			continue
		var/spell_type = pick(options)
		victim.mind.AddSpell(new spell_type(null))
		to_chat(victim, "<span class='notice'>Runy artefaktu wypalają ci w pamięci nowe zaklęcie.</span>")
		xenoa_log(victim, "nauczył zaklęcia [spell_type]:")
	xenoa_finish()

/// A40 Laska przysięgi: raz na artefakt
/datum/xenoartifact_trait/major/oathbound
	label_name = "Oathbound"
	label_desc = "Oathbound: w artefakcie zamknięto laskę uzdrowiciela. Kto ją weźmie, przysięga leczyć."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	rarity = XENOA_TRAIT_WEIGHT_EPIC
	weight = 9
	conductivity = 33
	var/used = FALSE

/datum/xenoartifact_trait/major/oathbound/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!. || used)
		return
	used = TRUE
	var/turf/T = xenoa_turf()
	new /obj/item/rod_of_asclepius(T)
	T.visible_message("<span class='notice'>[component_parent.parent] wypuszcza z siebie laskę owiniętą wężem.</span>")

/datum/status_effect/xenoa_curse
	id = "xenoa_curse"
	duration = 2 MINUTES
	tick_interval = 10 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null

/datum/status_effect/xenoa_curse/on_creation(mob/living/new_owner, set_duration)
	if(isnum(set_duration))
		duration = set_duration
	return ..()

/datum/status_effect/xenoa_curse/on_apply()
	to_chat(owner, "<span class='userdanger'>Czujesz, jak spada na ciebie klątwa!</span>")
	return TRUE

/datum/status_effect/xenoa_curse/on_remove()
	to_chat(owner, "<span class='notice'>Klątwa słabnie i znika.</span>")

/datum/status_effect/xenoa_curse/tick()
	switch(rand(1, 4))
		if(1)
			owner.drop_all_held_items()
			to_chat(owner, "<span class='warning'>Ręce same się otwierają.</span>")
		if(2)
			owner.Knockdown(1 SECONDS)
			to_chat(owner, "<span class='warning'>Potykasz się o własne nogi.</span>")
		if(3)
			owner.adjustBruteLoss(3)
			to_chat(owner, "<span class='warning'>Na skórze pojawia się krwawa pręga.</span>")
		if(4)
			to_chat(owner, "<span class='warning'><i>Słyszysz cichy, złośliwy śmiech.</i></span>")

/// A41 Klątwa krwi: długa klątwa na istoty wokół
/datum/xenoartifact_trait/major/cursing
	label_name = "Cursing"
	label_desc = "Cursing: artefakt nosi ślady starej klątwy. Rzuca ją na istoty wokół."
	xenoa_family = XENOA_FAMILY_PSIONIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 27
	conductivity = 30

/datum/xenoartifact_trait/major/cursing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_living_in_range(2))
		victim.apply_status_effect(/datum/status_effect/xenoa_curse, rand(90, 200) SECONDS)
		xenoa_log(victim, "przeklął")
