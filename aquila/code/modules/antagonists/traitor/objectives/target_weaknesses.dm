// AQUILA - „Słabości i sekrety” postaci (pomysł z goonstation/goonstation#6791, tam odrzucony, bo nie ustalono zasad).
// Dobrowolne pole w kreatorze postaci (puste domyślnie, limit znaków). Widzi je tylko antagonista, któremu ta postać
// przypadła jako cel (zabójstwo, porwanie, ochrona i inne cele z osobą): w oknie Notatki, przy wspomnieniach antagonisty.
// Nie ma ich w oglądaniu (examine), manifeście ani kartotekach. Tekst siedzi w features postaci (bez nowej kolumny
// w bazie, jak antag_target_opt_in), a przy pojawieniu się w rundzie przechodzi na umysł i znika z DNA, żeby nie
// wędrował z DNA (klonowanie, zmiennokształtni).

/// Limit znaków pola „Słabości i sekrety”
#define AQ_WEAKNESSES_MAX_LENGTH 500

/datum/preference/text/aq_weaknesses
	db_key = "aq_weaknesses"
	preference_type = PREFERENCE_CHARACTER
	category = PREFERENCE_CATEGORY_NON_CONTEXTUAL
	feature_key = "aq_weaknesses"
	maximum_length = AQ_WEAKNESSES_MAX_LENGTH
	edit_prompt = "Słabości i sekrety twojej postaci (dobrowolne, do 500 znaków). Zobaczy je tylko antagonista, którego celem zostanie twoja postać: nałogi, długi, lęki, tajemnice z przeszłości. Nikt inny ich nie widzi."

/datum/preference/text/aq_weaknesses/read_value(datum/preferences/prefs)
	. = ..()
	if(isnull(.))
		. = ""

/datum/mind
	/// Słabości i sekrety postaci z kreatora, zapisane przy pojawieniu się w rundzie. Widzi je tylko antagonista, którego to cel.
	var/aq_weaknesses

/datum/job/after_spawn(mob/living/H, mob/M, latejoin = FALSE)
	. = ..()
	aq_store_weaknesses(H, M?.client?.prefs?.active_character)

// /datum/job/cyborg/after_spawn nie woła ..(), więc cyborg dostaje zapis osobno
/datum/job/cyborg/after_spawn(mob/living/silicon/robot/R, mob/M)
	. = ..()
	aq_store_weaknesses(R, M?.client?.prefs?.active_character)

/// Przenosi słabości z kreatora na umysł nowej postaci i usuwa je z DNA (features postaci kopiują się do DNA)
/proc/aq_store_weaknesses(mob/living/spawned, datum/character_save/character)
	if(!spawned?.mind || !character)
		return
	var/weaknesses = character.features?["aq_weaknesses"]
	spawned.mind.aq_weaknesses = (istext(weaknesses) && length(trim(weaknesses))) ? copytext_char(weaknesses, 1, AQ_WEAKNESSES_MAX_LENGTH + 1) : null
	if(ishuman(spawned))
		var/mob/living/carbon/human/human_spawned = spawned
		human_spawned.dna?.features -= "aq_weaknesses"

/// Notatki o słabościach celów tego umysłu: po jednej na każdą osobę, która jest celem któregoś z jego celów antagonisty
/datum/mind/proc/aq_target_weakness_notes()
	. = list()
	var/list/seen = list()
	for(var/datum/objective/objective as anything in get_all_antag_objectives())
		var/datum/mind/target = objective.get_target()
		if(!istype(target) || target == src || (target in seen))
			continue
		seen += target
		if(!length(target.aq_weaknesses))
			continue
		. += "<b>Słabości i sekrety celu ([html_encode(target.name)])</b>: [html_encode(target.aq_weaknesses)]"

/// Okno Notatki: słabości celów trafiają do wspomnień antagonisty, widocznych tylko dla niego
/datum/memory_panel/ui_data(mob/user)
	var/list/data = ..()
	var/datum/mind/mind = user?.mind
	if(!mind)
		return data
	var/list/notes = mind.aq_target_weakness_notes()
	if(length(notes))
		var/list/antag_memories = data["antag_memories"] || list()
		antag_memories += notes
		data["antag_memories"] = antag_memories
	return data

#undef AQ_WEAKNESSES_MAX_LENGTH
