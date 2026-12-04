// AQUILA - cybernetyczne uszy z tg (code/modules/surgery/organs/internal/ears/_ears.dm): zwykłe, czułe na szept i rentgenowskie.
// Czułe uszy (TRAIT_GOOD_HEARING) słyszą cały szept z odległości normalnej mowy, rentgenowskie (TRAIT_XRAY_HEARING) słyszą mowę
// przez ściany. Słuchaczy z tymi cechami dopisuje do mowy hak w /mob/living/send_speech() (AQ EDIT w code/modules/mob/living/say.dm).
// Uszkodzenie słuchu z hearing_loss.dm działa na nie tak samo jak na zwykłe uszy.

/// Moby z czułymi albo rentgenowskimi uszami: send_speech() sprawdza tylko ich, a nie wszystkich graczy
GLOBAL_LIST_EMPTY(aq_sensitive_hearers)

/obj/item/organ/ears/cybernetic
	name = "podstawowe cybernetyczne uszy"
	desc = "Podstawowy cybernetyczny organ, który naśladuje działanie uszu."
	icon = 'aquila/icons/obj/medical/cybernetic_ears.dmi'
	icon_state = "ears-c"
	status = ORGAN_ROBOTIC
	organ_flags = ORGAN_SYNTHETIC
	damage_multiplier = 1.2
	/// Cechy słuchu nadawane właścicielowi (tg organ_traits)
	var/list/aq_hearing_traits

/obj/item/organ/ears/cybernetic/Insert(mob/living/carbon/M, special = 0, drop_if_replaced = TRUE)
	. = ..()
	if(owner != M || !length(aq_hearing_traits))
		return
	for(var/hearing_trait in aq_hearing_traits)
		ADD_TRAIT(M, hearing_trait, ORGAN_TRAIT)
	GLOB.aq_sensitive_hearers |= M

/obj/item/organ/ears/cybernetic/Remove(mob/living/carbon/M, special = FALSE)
	if(M && length(aq_hearing_traits))
		for(var/hearing_trait in aq_hearing_traits)
			REMOVE_TRAIT(M, hearing_trait, ORGAN_TRAIT)
		if(!HAS_TRAIT(M, TRAIT_GOOD_HEARING) && !HAS_TRAIT(M, TRAIT_XRAY_HEARING))
			GLOB.aq_sensitive_hearers -= M
	return ..()

/obj/item/organ/ears/cybernetic/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	applyOrganDamage(20 / severity)

/obj/item/organ/ears/cybernetic/whisper
	name = "cybernetyczne uszy czułe na szept"
	desc = "Pozwalają łatwiej słyszeć szept. Za to głośne dźwięki szkodzą im bardziej niż zwykłym uszom."
	icon_state = "ears-c-u"
	// czułość jak u kocich uszu
	damage_multiplier = 2
	aq_hearing_traits = list(TRAIT_GOOD_HEARING)

/obj/item/organ/ears/cybernetic/xray
	name = "cybernetyczne uszy rentgenowskie"
	desc = "Dzięki nowoczesnej inżynierii słyszysz mowę przez ściany. Za to głośne dźwięki szkodzą im bardziej niż zwykłym uszom."
	icon_state = "ears-c-u"
	damage_multiplier = 2
	aq_hearing_traits = list(TRAIT_XRAY_HEARING)

/**
 * Hak z /mob/living/send_speech(): dopisuje do słuchaczy moby z czułymi albo rentgenowskimi uszami, których nie złapał widok.
 * Rentgenowskie uszy słyszą przez ściany w zasięgu mowy, czułe słyszą szept z odległości normalnej mowy, ale tylko w polu widzenia.
 */
/proc/aq_add_sensitive_hearers(list/listening, atom/source, message_range, eavesdrop_range)
	if(!length(GLOB.aq_sensitive_hearers))
		return
	var/turf/center = get_turf(source)
	if(!center)
		return
	var/list/whisper_view
	for(var/mob/living/hearer as anything in GLOB.aq_sensitive_hearers)
		if(QDELETED(hearer) || (hearer in listening))
			continue
		var/turf/hearer_turf = get_turf(hearer)
		if(!hearer_turf || hearer_turf.z != center.z)
			continue
		var/good_hearing = eavesdrop_range && HAS_TRAIT(hearer, TRAIT_GOOD_HEARING)
		var/hearing_range = message_range + eavesdrop_range
		if(good_hearing)
			hearing_range = max(hearing_range, AQ_GOOD_HEARING_WHISPER_RANGE)
		if(get_dist(center, hearer_turf) > hearing_range)
			continue
		if(!HAS_TRAIT(hearer, TRAIT_XRAY_HEARING))
			if(!good_hearing)
				continue
			if(!whisper_view)
				whisper_view = get_hearers_in_view(AQ_GOOD_HEARING_WHISPER_RANGE, source)
			if(!(hearer in whisper_view))
				continue
		listening += hearer

/// Hak z /mob/living/send_speech(): TRUE, gdy słuchacz słyszy cały szept zamiast gwiazdek
/proc/aq_hears_whispers(atom/movable/hearer)
	return HAS_TRAIT(hearer, TRAIT_GOOD_HEARING)

// Projekty: protolat i fabrykator egzoszkieletów, jak pozostałe organy cybernetyczne

/datum/design/cybernetic_ears
	name = "Podstawowe cybernetyczne uszy"
	desc = "Podstawowa para cybernetycznych uszu."
	id = "cybernetic_ears"
	build_type = PROTOLATHE | MECHFAB
	construction_time = 40
	materials = list(/datum/material/iron = 500, /datum/material/glass = 500, /datum/material/copper = 200)
	build_path = /obj/item/organ/ears/cybernetic
	category = list("Cybernetics", "Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/design/cybernetic_ears_whisper
	name = "Cybernetyczne uszy czułe na szept"
	desc = "Para cybernetycznych uszu, które słyszą szept z daleka."
	id = "cybernetic_ears_whisper"
	build_type = PROTOLATHE | MECHFAB
	construction_time = 50
	materials = list(/datum/material/iron = 500, /datum/material/glass = 500, /datum/material/silver = 500, /datum/material/copper = 300)
	build_path = /obj/item/organ/ears/cybernetic/whisper
	category = list("Cybernetics", "Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/design/cybernetic_ears_xray
	name = "Cybernetyczne uszy rentgenowskie"
	desc = "Para cybernetycznych uszu, które słyszą mowę przez ściany."
	id = "cybernetic_ears_xray"
	build_type = PROTOLATHE | MECHFAB
	construction_time = 50
	materials = list(/datum/material/iron = 500, /datum/material/glass = 500, /datum/material/silver = 500, /datum/material/copper = 300)
	build_path = /obj/item/organ/ears/cybernetic/xray
	category = list("Cybernetics", "Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

/datum/techweb_node/cyber_organs/New()
	design_ids += list("cybernetic_ears")
	return ..()

/datum/techweb_node/cyber_organs_upgraded/New()
	design_ids += list("cybernetic_ears_whisper", "cybernetic_ears_xray")
	return ..()
