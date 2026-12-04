// Makra asercji z upstreamu są #undef na końcu code/modules/unit_tests/_unit_tests.dm, więc ten test ma własne kopie
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

/// AQUILA - cybernetyczne uszy z tg: rentgenowskie słyszą mowę przez ścianę, czułe słyszą cały szept z daleka, zwykłe uszy nic z tego
/datum/unit_test/aquila_cybernetic_ears
	/// Słuchacz -> ostatnio usłyszana treść
	var/list/heard = list()

/datum/unit_test/aquila_cybernetic_ears/proc/on_hear(datum/source, list/hearing_args)
	SIGNAL_HANDLER
	heard[source] = hearing_args[HEARING_RAW_MESSAGE]

/datum/unit_test/aquila_cybernetic_ears/Run()
	var/turf/start = run_loc_floor_bottom_left
	var/mob/living/carbon/human/speaker = allocate(/mob/living/carbon/human, start)
	var/mob/living/carbon/human/xray_listener = allocate(/mob/living/carbon/human, locate(start.x, start.y + 2, start.z))
	var/mob/living/carbon/human/plain_listener = allocate(/mob/living/carbon/human, locate(start.x, start.y + 2, start.z))
	RegisterSignal(xray_listener, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))
	RegisterSignal(plain_listener, COMSIG_MOVABLE_HEAR, PROC_REF(on_hear))

	// Wszczepienie daje cechę, wyjęcie ją zabiera
	var/obj/item/organ/ears/cybernetic/xray/xray_ears = new
	xray_ears.Insert(xray_listener)
	TEST_ASSERT(HAS_TRAIT(xray_listener, TRAIT_XRAY_HEARING), "X-ray ears gave no x-ray hearing")
	TEST_ASSERT(xray_listener in GLOB.aq_sensitive_hearers, "Owner of x-ray ears is not on the sensitive hearers list")
	TEST_ASSERT(xray_ears.organ_flags & ORGAN_SYNTHETIC, "Cybernetic ears are not synthetic")

	// Mowa przez ścianę
	var/turf/wall_spot = locate(start.x, start.y + 1, start.z)
	var/old_type = wall_spot.type
	wall_spot.ChangeTurf(/turf/closed/wall)
	speaker.send_speech("za ścianą", 7, speaker, message_language = /datum/language/common, spans = list(), message_mods = list())
	TEST_ASSERT(heard[xray_listener] == "za ścianą", "X-ray ears did not hear speech through a wall ([heard[xray_listener]])")
	TEST_ASSERT(isnull(heard[plain_listener]), "Normal ears heard speech through a wall")
	wall_spot.ChangeTurf(old_type)

	// Szept z czterech pól: czułe uszy słyszą całość, zwykłe nic
	heard.Cut()
	var/turf/far = locate(start.x, start.y + 4, start.z)
	xray_listener.forceMove(far)
	plain_listener.forceMove(far)
	var/obj/item/organ/ears/cybernetic/whisper/whisper_ears = new
	whisper_ears.Insert(xray_listener) // podmienia uszy rentgenowskie
	TEST_ASSERT(!HAS_TRAIT(xray_listener, TRAIT_XRAY_HEARING), "Replaced x-ray ears left their trait")
	TEST_ASSERT(HAS_TRAIT(xray_listener, TRAIT_GOOD_HEARING), "Whisper ears gave no good hearing")
	speaker.send_speech("tajemnica", 1, speaker, message_language = /datum/language/common, spans = list(), message_mods = list(WHISPER_MODE = MODE_WHISPER))
	TEST_ASSERT(heard[xray_listener] == "tajemnica", "Whisper ears did not hear the whole whisper from afar ([heard[xray_listener]])")
	TEST_ASSERT(isnull(heard[plain_listener]), "Normal ears heard a whisper from four tiles away")

	// Wyjęcie czyści listę
	whisper_ears.Remove(xray_listener)
	TEST_ASSERT(!HAS_TRAIT(xray_listener, TRAIT_GOOD_HEARING), "Removed whisper ears left their trait")
	TEST_ASSERT(!(xray_listener in GLOB.aq_sensitive_hearers), "Removed ears left the owner on the sensitive hearers list")
	qdel(whisper_ears)
	if(!QDELETED(xray_ears))
		qdel(xray_ears)

#undef TEST_ASSERT
