/*
 * NAUKA C (BIO8): mała psychotronika (D34). Pomysł z Chaotic Onyx (neuromody ze skanu form życia), napisane od nowa jako
 * dodatek do skanera odkryć: każdy nowo zeskanowany gatunek żywej istoty to wpis psychotroniczny w techwebie. Przy 3, 6 i 9
 * wpisach odblokowują się projekty neuromodów w protolathe: fotoregeneracja, telepatia i język obcych.
 * Osobny moduł (nadpisanie discovery_scan z ..()), żeby nie kolidował z rozbudową skanera w PR D.
 */
#define PSYCHOTRONIC_UNLOCKS list("neuromod_photoregen" = 3, "neuromod_telepathy" = 6, "neuromod_language" = 9)

/datum/techweb
	/// Gatunki istot zeskanowane skanerem odkryć (typ => TRUE)
	var/list/psychotronic_scans = list()

/datum/component/discoverable/discovery_scan(datum/techweb/linked_techweb, mob/user)
	var/was_scanned = scanned
	. = ..()
	if(!was_scanned && scanned && isliving(parent))
		linked_techweb.record_psychotronic_scan(parent, user)

/// Zapisuje gatunek w danych psychotronicznych i odblokowuje projekty neuromodów
/datum/techweb/proc/record_psychotronic_scan(mob/living/creature, mob/user)
	if(psychotronic_scans[creature.type])
		return FALSE
	psychotronic_scans[creature.type] = TRUE
	var/count = length(psychotronic_scans)
	var/list/unlocks = PSYCHOTRONIC_UNLOCKS
	for(var/design_id in unlocks)
		if(count == unlocks[design_id])
			add_design_by_id(design_id)
			if(user)
				to_chat(user, span_notice("Dane psychotroniczne: [count] gatunków. Odblokowano nowy projekt neuromodu."))
	return TRUE

/obj/item/neuromod
	name = "neuromod"
	desc = "Jednorazowy wszczep neuronowy wstrzykiwany przez oczodół. Zapisuje w mózgu wzorzec zachowania zeskanowanych istot."
	icon = 'icons/obj/syringe.dmi'
	icon_state = "combat_hypo"
	w_class = WEIGHT_CLASS_SMALL
	/// Czas wstrzykiwania
	var/inject_time = 5 SECONDS

/obj/item/neuromod/attack_self(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human_user = user
	if(!can_apply(human_user))
		return
	to_chat(user, span_notice("Przykładasz [src] do oka..."))
	if(!do_after(user, inject_time, target = user))
		return
	if(QDELETED(src) || !can_apply(human_user))
		return
	if(!apply_neuromod(human_user))
		return
	playsound(user, 'sound/items/hypospray.ogg', 40, TRUE)
	user.log_message("used neuromod [type]", LOG_GAME)
	qdel(src)

/obj/item/neuromod/proc/can_apply(mob/living/carbon/human/user)
	if(!user.getorganslot(ORGAN_SLOT_BRAIN))
		return FALSE
	return TRUE

/// Właściwy efekt; TRUE = neuromod zużyty
/obj/item/neuromod/proc/apply_neuromod(mob/living/carbon/human/user)
	return FALSE

/obj/item/neuromod/photoregen
	name = "neuromod fotoregeneracji"
	desc = "Neuromod ze wzorca roślinnych istot: w jasnym świetle ciało powoli goi rany."
	color = "#c8ff9a"

/obj/item/neuromod/photoregen/can_apply(mob/living/carbon/human/user)
	. = ..()
	if(. && user.has_status_effect(/datum/status_effect/neuromod_photoregen))
		to_chat(user, span_warning("Masz już ten neuromod."))
		return FALSE

/obj/item/neuromod/photoregen/apply_neuromod(mob/living/carbon/human/user)
	user.apply_status_effect(/datum/status_effect/neuromod_photoregen)
	to_chat(user, span_notice("Czujesz przyjemne ciepło na skórze, gdy pada na nią światło."))
	return TRUE

/datum/status_effect/neuromod_photoregen
	id = "neuromod_photoregen"
	duration = -1
	tick_interval = 2 SECONDS
	alert_type = null

/datum/status_effect/neuromod_photoregen/tick()
	var/turf/here = get_turf(owner)
	if(!here || owner.stat == DEAD || here.get_lumcount() < 0.5)
		return
	owner.heal_overall_damage(0.5, 0.5)

/obj/item/neuromod/telepathy
	name = "neuromod telepatii"
	desc = "Neuromod ze wzorca istot porozumiewających się bez słów: pozwala wysyłać myśli innym."
	color = "#c2a6ff"

/obj/item/neuromod/telepathy/can_apply(mob/living/carbon/human/user)
	. = ..()
	if(. && (!user.has_dna() || user.dna.check_mutation(/datum/mutation/telepathy)))
		to_chat(user, span_warning("Ten neuromod nic ci nie da."))
		return FALSE

/obj/item/neuromod/telepathy/apply_neuromod(mob/living/carbon/human/user)
	user.dna.add_mutation(/datum/mutation/telepathy, MUT_OTHER)
	return !!user.dna.check_mutation(/datum/mutation/telepathy) // add_mutation zwraca null także wtedy, gdy mutacja się nie przyjęła

/obj/item/neuromod/language
	name = "neuromod języka"
	desc = "Neuromod ze wzorca mowy obcych ras: uczy wybranego języka."
	color = "#ffd27f"
	/// Języki do wyboru
	var/static/list/language_choices = list(
		"draconic" = /datum/language/draconic,
		"moffic" = /datum/language/moffic,
		"sylvan" = /datum/language/sylvan,
		"voltaic" = /datum/language/voltaic,
		"calcic" = /datum/language/calcic,
		"terrum" = /datum/language/terrum,
		"apidite" = /datum/language/apidite,
		"slime" = /datum/language/slime,
		"uncommon" = /datum/language/uncommon,
	)

/obj/item/neuromod/language/apply_neuromod(mob/living/carbon/human/user)
	var/list/named = list()
	for(var/key in language_choices)
		var/datum/language/lang = language_choices[key]
		if(user.has_language(lang))
			continue
		named[initial(lang.name)] = lang
	if(!length(named))
		to_chat(user, span_warning("Znasz już wszystkie języki, których ten neuromod może nauczyć."))
		return FALSE
	var/choice = tgui_input_list(user, "Którego języka ma nauczyć neuromod?", "Neuromod języka", named)
	if(!choice || QDELETED(src) || loc != user || !can_apply(user)) // okno wyboru zostaje otwarte, neuromod mógł zmienić właściciela
		return FALSE
	user.grant_language(named[choice], TRUE, TRUE, LANGUAGE_MIND)
	to_chat(user, span_notice("W głowie układają ci się słowa i reguły języka: [choice]."))
	return TRUE

/datum/design/neuromod_photoregen
	name = "Neuromod fotoregeneracji"
	desc = "Neuromod: leczenie ran w jasnym świetle. Odblokowany danymi psychotronicznymi ze skanera odkryć."
	id = "neuromod_photoregen"
	build_type = PROTOLATHE
	materials = list(/datum/material/glass = 1000, /datum/material/silver = 500, /datum/material/plasma = 500)
	build_path = /obj/item/neuromod/photoregen
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_MEDICAL

/datum/design/neuromod_telepathy
	name = "Neuromod telepatii"
	desc = "Neuromod: telepatia. Odblokowany danymi psychotronicznymi ze skanera odkryć."
	id = "neuromod_telepathy"
	build_type = PROTOLATHE
	materials = list(/datum/material/glass = 1000, /datum/material/gold = 1000, /datum/material/bluespace = 500)
	build_path = /obj/item/neuromod/telepathy
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_MEDICAL

/datum/design/neuromod_language
	name = "Neuromod języka"
	desc = "Neuromod: nauka języka obcej rasy. Odblokowany danymi psychotronicznymi ze skanera odkryć."
	id = "neuromod_language"
	build_type = PROTOLATHE
	materials = list(/datum/material/glass = 1000, /datum/material/silver = 1000, /datum/material/diamond = 250)
	build_path = /obj/item/neuromod/language
	category = list("Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_MEDICAL

#undef PSYCHOTRONIC_UNLOCKS
