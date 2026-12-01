// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Assertion failed: [message] (expected [isnull(rhs) ? "null" : rhs], got [isnull(lhs) ? "null" : lhs])"); \
	} \
} while (FALSE)

/// Wiadomość PDA od Polaka obcokrajowiec czyta po angielsku, a od obcokrajowca Polak po polsku (z pamięci tłumaczeń, bez sieci).
/// Historia w oknie jest w języku tego, kto ją czyta, automatyczne wiadomości są polskie, a krótka treść nie myli się z linkiem „Odpowiedz”.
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
	TEST_ASSERT(crew.put_in_hands(crew_pda), "Crew could not hold the PDA")
	// PDA obcokrajowca leży na podłodze (jak w plecaku): historia i tak ma być po angielsku, gdy ją otworzy
	SStranslation.cache_set(DEEPL_LANG_PL, DEEPL_LANG_EN, "Przyjdź do medbaya", "Come to medbay")
	SStranslation.cache_set(DEEPL_LANG_EN, DEEPL_LANG_PL, "I am on my way", "Już idę")
	SStranslation.cache_set(DEEPL_LANG_PL, DEEPL_LANG_EN, "Wygrałeś nagrodę", "You won a prize")

	TEST_ASSERT_EQUAL(deliver(crew_pda, foreigner_pda, "Przyjdź do medbaya", crew, foreigner), "Come to medbay", "Polish message was not translated for the foreigner")
	TEST_ASSERT_EQUAL(read_last(foreigner_pda, crew), "Przyjdź do medbaya", "Foreigner's PDA history read by the crew is not the Polish original")
	TEST_ASSERT_EQUAL(deliver(foreigner_pda, crew_pda, "I am on my way", foreigner, crew), "Już idę", "Foreigner's message was not translated for the crew")
	TEST_ASSERT_EQUAL(deliver(crew_pda, other_pda, "Przyjdź do medbaya", crew, other_crew), "Przyjdź do medbaya", "Message between Polish crew was translated")
	// Automatyczna wiadomość (spam z eventu) ma za źródło tablet odbiorcy, a i tak jest polska
	TEST_ASSERT_EQUAL(deliver(foreigner_pda, foreigner_pda, "Wygrałeś nagrodę", null, foreigner, TRUE), "You won a prize", "Automated message was not translated for the foreigner")

	// Linijka w czacie: krótka treść stoi w swoim miejscu, a nie w linku „Odpowiedz” za nią
	var/datum/signal/subspace/messaging/tablet_msg/short_signal = make_signal(crew_pda, foreigner_pda, "a", crew)
	var/shown = short_signal.format_message(include_photo = TRUE)
	var/reply = "(<a href='byond://?src=x;choice=Message'>Odpowiedz</a>)"
	var/html = "<span class='infoplain'><b>Wiadomość PDA od Nadawca (Asystent), </b>[shown] [reply]</span>"
	var/list/line = aq_pda_chat_line(html, shown, reply, short_signal)
	TEST_ASSERT_EQUAL(line[1], html, "Chat line without emojis changed when cut around the message")
	TEST_ASSERT_EQUAL(copytext(line[1], line[2] - 1, line[2] + 2), "\"a\"", "Short message is not at the given position in the chat line")
	SStranslation.cache = list()

/datum/unit_test/aquila_foreigner_pda/proc/make_signal(obj/item/modular_computer/sender, obj/item/modular_computer/receiver, text, mob/writer, automated = FALSE)
	var/datum/signal/subspace/messaging/tablet_msg/signal = new(sender, list(
		"name" = "Nadawca",
		"job" = "Asystent",
		"message" = text,
		"ref" = REF(sender),
		"targets" = list(receiver),
		"emojis" = FALSE,
		"photo" = null,
		"automated" = automated,
		"aq_writer" = WEAKREF(writer),
	))
	signal.logged = signal // jak po zapisie na serwerze wiadomości
	return signal

/// Wiadomość jak po serwerze wiadomości; zwraca ostatni wpis w historii PDA odbiorcy tak, jak widzi go reader
/datum/unit_test/aquila_foreigner_pda/proc/deliver(obj/item/modular_computer/sender, obj/item/modular_computer/receiver, text, mob/writer, mob/reader, automated = FALSE)
	var/datum/computer_file/program/messenger/messenger = aq_test_messenger(receiver)
	if(!messenger)
		return "no messenger"
	var/before = length(messenger.messages)
	var/datum/signal/subspace/messaging/tablet_msg/signal = make_signal(sender, receiver, text, writer, automated)
	signal.broadcast()
	if(length(messenger.messages) != before + 1)
		return "not delivered"
	return read_last(receiver, reader)

/// Ostatni wpis w historii okna PDA, tak jak go dostaje reader
/datum/unit_test/aquila_foreigner_pda/proc/read_last(obj/item/modular_computer/pda, mob/reader)
	var/datum/computer_file/program/messenger/messenger = aq_test_messenger(pda)
	var/list/data = messenger.ui_data(reader)
	var/list/shown = data["messages"]
	var/list/message = shown[length(shown)]
	return message["contents"]

/datum/unit_test/aquila_foreigner_pda/proc/aq_test_messenger(obj/item/modular_computer/pda)
	var/obj/item/computer_hardware/hard_drive/drive = pda.all_components[MC_HDD]
	for(var/datum/computer_file/program/messenger/app in drive?.stored_files)
		return app

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
