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

/// TRUE, gdy ta mowa dociera do moba zniekształcona (uszkodzone uszy, cudza mowa)
/mob/living/proc/aq_hears_distorted(atom/movable/speaker)
	if(aq_hearing_loss() <= 0)
		return FALSE
	var/atom/movable/real_speaker = speaker
	if(istype(speaker, /atom/movable/virtualspeaker))
		var/atom/movable/virtualspeaker/virt = speaker
		real_speaker = virt.source
	return real_speaker != src

/mob/living/carbon
	/// Hear() pyta o własny dymek: wtedy uszkodzony słuch go nie blokuje
	var/aq_hearing_own_bubble = FALSE

// Wspólny dymek nad mówiącym pokazuje pełny tekst, więc słuchacz z uszkodzonym słuchem dostaje własny z Hear().
// Dymek tłumaczenia (aq_translation_bubble) jest już tylko dla niego i ma tekst z przefiltrowanego oryginału.
/mob/living/carbon/should_show_chat_message(atom/movable/speaker, datum/language/message_language, is_emote = FALSE, is_heard = FALSE)
	. = ..()
	if(. && is_heard && !is_emote && !aq_hearing_own_bubble && !aq_hearing_translation && aq_hears_distorted(speaker))
		return FALSE // CHATMESSAGE_CANNOT_HEAR (define lokalny w chatmessage.dm)

/**
 * Szept niesie całą treść dla tłumacza (MODE_AQ_SPOKEN), a treść inna niż raw_message znaczy „podsłuchane z gwiazdkami”.
 * Po filtrze słuchu ta treść też musi być zniekształcona: inaczej tłumacz wziąłby słyszany szept za podsłuchany
 * i przetłumaczył niezniekształcony oryginał z gwiazdkami. Zwraca message_mods (kopię, jeśli coś zmienia).
 */
/mob/living/proc/aq_hearing_filter_spoken(list/message_mods, unfiltered, filtered, atom/movable/speaker, list/spans)
	var/spoken = message_mods?[MODE_AQ_SPOKEN]
	if(!spoken)
		return message_mods
	message_mods = message_mods.Copy()
	message_mods[MODE_AQ_SPOKEN] = spoken == unfiltered ? filtered : aq_hearing_filter(spoken, speaker, spans)
	return message_mods

/mob/living/carbon/Hear(message, atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, list/spans, list/message_mods = list())
	// Tłumacz dostaje już przefiltrowany oryginał, więc tłumaczenie (MODE_AQ_TRANSLATED) nie losuje szumu drugi raz
	if(client && !message_mods?[MODE_AQ_TRANSLATED] && aq_hears_distorted(speaker))
		var/unfiltered = raw_message
		raw_message = aq_hearing_filter(raw_message, speaker, spans)
		message_mods = aq_hearing_filter_spoken(message_mods, unfiltered, raw_message, speaker, spans)
		aq_hearing_own_bubble = TRUE
		var/show_bubble = should_show_chat_message(speaker, message_language, FALSE, is_heard = TRUE)
		aq_hearing_own_bubble = FALSE
		if(show_bubble)
			var/bubble_text = (message_mods && message_mods[MODE_CUSTOM_SAY_ERASE_INPUT]) ? message_mods[MODE_CUSTOM_SAY_EMOTE] : raw_message
			create_chat_message(speaker, message_language, list(src), bubble_text, spans, message_mods)
	return ..(message, speaker, message_language, raw_message, radio_freq, spans, message_mods)

#undef AQ_HEARING_NOISE
#undef AQ_HEARING_MAX_LOSS
#undef AQ_HEARING_SHOUT_MODIFIER
#undef AQ_HEARING_FAMILIAR_MODIFIER
