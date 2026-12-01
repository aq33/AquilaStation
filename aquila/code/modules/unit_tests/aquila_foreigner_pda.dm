// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Assertion failed: [message] (expected [isnull(rhs) ? "null" : rhs], got [isnull(lhs) ? "null" : lhs])"); \
	} \
} while (FALSE)

/// Wiadomość PDA od Polaka dochodzi do obcokrajowca po angielsku, a od obcokrajowca do Polaka po polsku (z pamięci tłumaczeń, bez sieci)
/datum/unit_test/aquila_foreigner_pda

/datum/unit_test/aquila_foreigner_pda/Run()
	var/mob/living/carbon/human/foreigner = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/crew = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/other_crew = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	foreigner.mind_initialize()
	crew.mind_initialize()
	other_crew.mind_initialize()
	foreigner.aq_make_foreigner()
	var/obj/item/modular_computer/tablet/pda/foreigner_pda = allocate(/obj/item/modular_computer/tablet/pda, run_loc_floor_bottom_left)
	var/obj/item/modular_computer/tablet/pda/crew_pda = allocate(/obj/item/modular_computer/tablet/pda, run_loc_floor_bottom_left)
	var/obj/item/modular_computer/tablet/pda/other_pda = allocate(/obj/item/modular_computer/tablet/pda, run_loc_floor_bottom_left)
	TEST_ASSERT(foreigner.put_in_hands(foreigner_pda), "Foreigner could not hold the PDA")
	TEST_ASSERT(crew.put_in_hands(crew_pda), "Crew could not hold the PDA")
	TEST_ASSERT(other_crew.put_in_hands(other_pda), "Other crew could not hold the PDA")
	SStranslation.cache_set(DEEPL_LANG_PL, DEEPL_LANG_EN, "Przyjdź do medbaya", "Come to medbay")
	SStranslation.cache_set(DEEPL_LANG_EN, DEEPL_LANG_PL, "I am on my way", "Już idę")

	TEST_ASSERT_EQUAL(deliver(crew_pda, foreigner_pda, "Przyjdź do medbaya"), "Come to medbay", "Polish message was not translated for the foreigner")
	TEST_ASSERT_EQUAL(deliver(foreigner_pda, crew_pda, "I am on my way"), "Już idę", "Foreigner's message was not translated for the crew")
	TEST_ASSERT_EQUAL(deliver(crew_pda, other_pda, "Przyjdź do medbaya"), "Przyjdź do medbaya", "Message between Polish crew was translated")
	SStranslation.cache = list()

/// Wiadomość z sender do receiver jak po serwerze wiadomości; zwraca treść, którą odbiorca ma w historii PDA
/datum/unit_test/aquila_foreigner_pda/proc/deliver(obj/item/modular_computer/sender, obj/item/modular_computer/receiver, text)
	var/datum/computer_file/program/messenger/messenger = aq_test_messenger(receiver)
	if(!messenger)
		return "no messenger"
	var/before = length(messenger.messages)
	var/datum/signal/subspace/messaging/tablet_msg/signal = new(sender, list(
		"name" = "Nadawca",
		"job" = "Asystent",
		"message" = text,
		"ref" = REF(sender),
		"targets" = list(receiver),
		"emojis" = FALSE,
		"photo" = null,
		"automated" = FALSE,
	))
	signal.logged = signal // jak po zapisie na serwerze wiadomości
	signal.broadcast()
	if(length(messenger.messages) != before + 1)
		return "not delivered"
	var/list/message = messenger.messages[length(messenger.messages)]
	return message["contents"]

/datum/unit_test/aquila_foreigner_pda/proc/aq_test_messenger(obj/item/modular_computer/pda)
	var/obj/item/computer_hardware/hard_drive/drive = pda.all_components[MC_HDD]
	for(var/datum/computer_file/program/messenger/app in drive?.stored_files)
		return app

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
