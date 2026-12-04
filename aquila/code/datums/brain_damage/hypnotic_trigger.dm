// AQUILA - wyzwalacz hipnotyczny (port /datum/brain_trauma/severe/hypnotic_trigger z tgstation).
// Wpaja go komora przesłuchań (aquila/code/game/machinery/hypnochair.dm): gdy nosiciel usłyszy frazę, wpada w trans.

/datum/brain_trauma/severe/hypnotic_trigger
	name = "Wyzwalacz hipnotyczny"
	desc = "W podświadomości pacjenta tkwi fraza-wyzwalacz, która wprowadza go w podatny na sugestię stan podobny do transu."
	scan_desc = "oniryczna pętla sprzężenia zwrotnego"
	gain_text = "<span class='warning'>Czujesz się dziwnie, jakbyś właśnie zapomniał o czymś ważnym.</span>"
	lose_text = "<span class='notice'>Czujesz, jakby z twojego umysłu spadł ciężar.</span>"
	random_gain = FALSE
	var/trigger_phrase = "Nanotrasen"

/datum/brain_trauma/severe/hypnotic_trigger/New(phrase)
	..()
	if(phrase)
		trigger_phrase = phrase

/datum/brain_trauma/severe/hypnotic_trigger/on_lose() //hypnosis must be cleared separately, but brain surgery should get rid of both anyway
	..()
	owner.remove_status_effect(/datum/status_effect/trance)

/datum/brain_trauma/severe/hypnotic_trigger/handle_hearing(datum/source, list/hearing_args)
	if(HAS_TRAIT(owner, TRAIT_DEAF) || owner == hearing_args[HEARING_SPEAKER])
		return

	// Granica słowa jak \b w tg, ale z polskimi literami: \b w BYOND zna tylko litery ASCII
	var/static/letters = "\\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ"
	var/regex/reg = new("(?<!\[[letters]\])([hypnotic_trigger_regex_quote(trigger_phrase)])(?!\[[letters]\])", "ig")

	if(findtext(hearing_args[HEARING_RAW_MESSAGE], reg))
		addtimer(CALLBACK(src, PROC_REF(hypnotrigger)), 1 SECONDS) //to react AFTER the chat message
		hearing_args[HEARING_RAW_MESSAGE] = reg.Replace(hearing_args[HEARING_RAW_MESSAGE], "<span class='hypnophrase'>*********</span>")

/datum/brain_trauma/severe/hypnotic_trigger/proc/hypnotrigger()
	to_chat(owner, "<span class='warning'>Te słowa poruszają coś głęboko w tobie i czujesz, jak odpływa ci świadomość...</span>")
	owner.apply_status_effect(/datum/status_effect/trance, rand(100,300), FALSE)

/// Fraza dosłownie w wyrażeniu regularnym (REGEX_QUOTE z tg, którego u nas nie ma)
/proc/hypnotic_trigger_regex_quote(text)
	var/static/list/special = list("\\", "^", "$", ".", "|", "?", "*", "+", "(", ")", "\[", "]", "{", "}", "/")
	for(var/character in special) // backslash pierwszy, żeby nie zdublować dodanych
		text = replacetext(text, character, "\\[character]")
	return text
