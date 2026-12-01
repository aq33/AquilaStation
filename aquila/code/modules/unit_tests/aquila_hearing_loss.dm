// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - uszkodzony słuch zniekształca odbieraną mowę: im większe uszkodzenie uszu, tym więcej słów ginie, własna mowa bez zmian
/datum/unit_test/aquila_hearing_loss

/datum/unit_test/aquila_hearing_loss/Run()
	var/mob/living/carbon/human/listener = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human)
	var/obj/item/organ/ears/ears = listener.getorganslot(ORGAN_SLOT_EARS)
	TEST_ASSERT(ears, "Human has no ears")

	var/list/sentence = list()
	for(var/i in 1 to 300)
		sentence += "słowo"
	var/text = jointext(sentence, " ")

	ears.damage = 0
	TEST_ASSERT_EQUAL(listener.aq_hearing_filter(text, speaker), text, "Healthy ears changed the heard speech")

	ears.damage = 20
	var/light = aq_hearing_count_lost(listener.aq_hearing_filter(text, speaker))
	ears.damage = 80
	var/heavy = aq_hearing_count_lost(listener.aq_hearing_filter(text, speaker))
	TEST_ASSERT(light > 0, "Light ear damage did not distort anything")
	TEST_ASSERT(heavy > light * 2, "Heavier ear damage should lose clearly more words ([light] lost at 20, [heavy] at 80)")
	TEST_ASSERT(heavy < 300, "Some words should still get through")

	// Okrzyk przebija się lepiej niż zwykła mowa
	var/shouted = aq_hearing_count_lost(listener.aq_hearing_filter("[text]!", speaker, list(SPAN_YELL)))
	TEST_ASSERT(shouted < heavy, "Shouting was not easier to hear ([shouted] lost when shouting, [heavy] when speaking)")

	// Własna mowa i radio (virtualspeaker z własnym źródłem) zostają bez zmian
	TEST_ASSERT_EQUAL(listener.aq_hearing_filter(text, listener), text, "Own speech got distorted")
	// Wspólny dymek z pełnym tekstem omija tylko słuchacza, do którego mowa dociera zniekształcona
	TEST_ASSERT(listener.aq_hears_distorted(speaker), "Damaged ears should get their own, distorted speech bubble")
	TEST_ASSERT(!listener.aq_hears_distorted(listener), "Own speech should keep the shared speech bubble")
	TEST_ASSERT(!speaker.aq_hears_distorted(listener), "Healthy ears should keep the shared speech bubble")
	// Szept słyszany z bliska zostaje słyszany z bliska: treść dla tłumacza to ta sama zniekształcona mowa
	var/filtered = listener.aq_hearing_filter(text, speaker)
	var/list/whisper_mods = list(WHISPER_MODE = MODE_WHISPER, MODE_AQ_SPOKEN = text)
	var/list/heard_mods = listener.aq_hearing_filter_spoken(whisper_mods, text, filtered, speaker)
	TEST_ASSERT_EQUAL(heard_mods[MODE_AQ_SPOKEN], filtered, "A whisper heard up close would count as overheard for the translator")
	TEST_ASSERT_EQUAL(whisper_mods[MODE_AQ_SPOKEN], text, "Filtering changed the message_mods shared with other listeners")
	// Podsłuchany szept (z gwiazdkami) dostaje do tłumacza zniekształconą pełną treść, nie oryginał
	var/list/overheard_mods = listener.aq_hearing_filter_spoken(whisper_mods, stars(text), filtered, speaker)
	TEST_ASSERT(overheard_mods[MODE_AQ_SPOKEN] != text, "An overheard whisper reached the translator undistorted")

	// Znaki przestankowe zostają przy szumie
	ears.damage = ears.maxHealth
	var/heard = aq_hearing_obfuscate("raz, dwa.", 1)
	TEST_ASSERT(findtext(heard, ",") && findtext(heard, "."), "Punctuation was lost: [heard]")

	// Granat hukowy: krótka głuchota, ale trwałe uszkodzenie uszu
	ears.damage = 0
	ears.deaf = 0
	var/obj/item/grenade/flashbang/flashbang = allocate(/obj/item/grenade/flashbang, get_turf(listener))
	flashbang.bang(get_turf(listener), listener)
	TEST_ASSERT(ears.damage >= 20, "Soundbang did not damage the ears")
	TEST_ASSERT(ears.deaf <= 5, "Soundbang deafness should be short")

/datum/unit_test/aquila_hearing_loss/proc/aq_hearing_count_lost(text)
	var/lost = 0
	for(var/word in splittext(text, " "))
		if(word != "słowo" && word != "słowo!")
			lost++
	return lost

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
