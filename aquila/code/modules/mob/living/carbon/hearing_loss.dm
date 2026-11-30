// AQUILA - uszkodzony słuch zniekształca odbieraną mowę (pomysł: Baystation12/Baystation12#35827).
// Po stronie słuchacza: im większe uszkodzenie uszu, tym większa część słów (mowa obok i przez radio) zamienia się w szum.
// Okrzyk i własne imię słychać lepiej, własnej mowy uszkodzenie nie zmienia.

/// Słowo, którego słuchacz nie dosłyszał
#define AQ_HEARING_NOISE "…"
/// Najwyżej tyle słów ginie przy uszach na granicy zniszczenia (coś zawsze się przebije)
#define AQ_HEARING_MAX_LOSS 0.95
/// Okrzyk przebija się lepiej
#define AQ_HEARING_SHOUT_MODIFIER 0.55
/// Własne imię rozpoznaje się nawet przy słabym słuchu
#define AQ_HEARING_FAMILIAR_MODIFIER 0.35

/// Uszkodzenie słuchu od 0 (zdrowe uszy) do 1 (uszy zniszczone). Głuchota (deaf) to osobna sprawa: wtedy nic nie dociera.
/mob/living/proc/aq_hearing_loss()
	return 0

/mob/living/carbon/aq_hearing_loss()
	var/obj/item/organ/ears/ears = getorganslot(ORGAN_SLOT_EARS)
	if(!ears || !ears.maxHealth)
		return 0
	return clamp(ears.damage / ears.maxHealth, 0, 1)

/**
 * Zamienia część słów w szum. Znaki przestankowe na końcu słowa zostają, żeby zdanie miało dalej swój kształt.
 *
 * * text - mowa po sanitize (encje HTML zostają w obrębie słowa)
 * * severity - uszkodzenie słuchu 0-1
 * * shouted - okrzyk, słychać go lepiej
 * * familiar - słowa słyszane lepiej (części imienia słuchacza), małymi literami
 */
/proc/aq_hearing_obfuscate(text, severity, shouted = FALSE, list/familiar)
	if(severity <= 0 || !length(text))
		return text
	var/static/regex/trailing_punctuation = regex(@"[.,!?;:]+$")
	var/chance = min(severity, AQ_HEARING_MAX_LOSS) * 100
	if(shouted)
		chance *= AQ_HEARING_SHOUT_MODIFIER
	var/list/words = splittext(text, " ")
	for(var/i in 1 to length(words))
		var/word = words[i]
		var/punctuation = ""
		if(trailing_punctuation.Find(word))
			punctuation = trailing_punctuation.match
			word = copytext(word, 1, trailing_punctuation.index)
		if(!length(word))
			continue
		var/word_chance = chance
		if(familiar && (lowertext(word) in familiar))
			word_chance *= AQ_HEARING_FAMILIAR_MODIFIER
		if(prob(word_chance))
			words[i] = AQ_HEARING_NOISE + punctuation
	return jointext(words, " ")

/// Mowa, którą ten mob słyszy przy swoim uszkodzeniu słuchu
/mob/living/proc/aq_hearing_filter(raw_message, atom/movable/speaker, list/spans)
	if(!istext(raw_message))
		return raw_message
	var/atom/movable/real_speaker = speaker
	if(istype(speaker, /atom/movable/virtualspeaker))
		var/atom/movable/virtualspeaker/virt = speaker
		real_speaker = virt.source
	if(real_speaker == src)
		return raw_message
	var/severity = aq_hearing_loss()
	if(severity <= 0)
		return raw_message
	var/shouted = (SPAN_YELL in spans) || copytext(raw_message, -1) == "!"
	return aq_hearing_obfuscate(raw_message, severity, shouted, splittext(lowertext(real_name), " "))

/mob/living/carbon/Hear(message, atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, list/spans, list/message_mods = list())
	if(client)
		raw_message = aq_hearing_filter(raw_message, speaker, spans)
	return ..(message, speaker, message_language, raw_message, radio_freq, spans, message_mods)

#undef AQ_HEARING_NOISE
#undef AQ_HEARING_MAX_LOSS
#undef AQ_HEARING_SHOUT_MODIFIER
#undef AQ_HEARING_FAMILIAR_MODIFIER
