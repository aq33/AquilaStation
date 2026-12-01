// Wiadomości PDA obcokrajowca (foreigner.dm): obcokrajowiec pisze po angielsku, a załoga po polsku.
// PDA tłumaczy tekst samo, bez czipu w słuchawkach, tak jak kanały telepatyczne (aq_to_chat_speech):
// obcokrajowiec dostaje polską wiadomość po angielsku, a Polak angielską wiadomość obcokrajowca po polsku.
// Język wiadomości wynika z piszącego, zapisanego przy wysyłce (AQ EDIT w send_message). Wiadomości automatyczne
// i z układów (bez piszącego) liczą się jako polskie.
// Linijka w czacie idzie do tłumacza przy odbiorze, a historia w oknie PDA przy każdym otwarciu, w języku tego, kto ją czyta.

/datum/computer_file/program/messenger
	/// Na czas ui_data(): tłumaczenie z pamięci przychodzi od razu, więc nie odświeża okna, które właśnie się buduje
	var/aq_building_ui = FALSE

/// Czy wiadomość jest po angielsku, czyli czy napisał ją obcokrajowiec
/proc/aq_pda_signal_english(datum/signal/subspace/messaging/tablet_msg/signal)
	if(signal.data["automated"])
		return FALSE
	var/datum/weakref/writer_ref = signal.data["aq_writer"]
	var/mob/writer = writer_ref?.resolve()
	return !!writer?.mind?.aq_foreigner

/datum/computer_file/program/messenger/aq_pda_to_chat(mob/living/reader, html, shown, reply, datum/signal/subspace/messaging/tablet_msg/signal)
	var/text = signal.data["message"]
	var/from_english = aq_pda_signal_english(signal)
	if(!length(text) || from_english == !!aq_reads_english(reader))
		return ..()
	var/list/line = aq_pda_chat_line(html, shown, reply, signal)
	aq_to_chat_speech(reader, line[1], text, null, line[2], from_english)

/**
 * Linijka do tłumaczenia: list(html, miejsce treści w html). Linijka z core (head + shown + " [reply]</span>") rozcięta wokół wiadomości,
 * a w środku treść bez emotek zamienionych na obrazki (tłumaczenie i tak by ich nie miało), za nią cudzysłów i link do zdjęcia.
 * Miejsce podane wprost, bo krótka treść („a”, „od”) znalazłaby się też w linku „Odpowiedz” za nią (findlasttext nie patrzy na wielkość liter).
 */
/proc/aq_pda_chat_line(html, shown, reply, datum/signal/subspace/messaging/tablet_msg/signal)
	var/tail_length = length(" [reply]</span>")
	var/head = copytext(html, 1, length(html) - tail_length - length(shown) + 1)
	var/tail = copytext(html, length(html) - tail_length + 1)
	var/text = signal.data["message"]
	var/after = copytext(signal.format_message(include_photo = TRUE), length(text) + 2)
	return list("[head]\"[text][after][tail]", length(head) + 2)

// Język każdego wpisu w historii: odebrany według piszącego, wysłany według wysyłającego
/datum/computer_file/program/messenger/receive_message(datum/signal/subspace/messaging/tablet_msg/signal)
	var/before = length(messages)
	. = ..()
	if(length(messages) > before)
		var/list/message_data = messages[length(messages)]
		message_data["aq_english"] = aq_pda_signal_english(signal)

/datum/computer_file/program/messenger/send_message(mob/living/user, list/obj/item/modular_computer/targets, everyone = FALSE, fake_name = null, fake_job = null, multi_delay = 0, preset_message = null)
	. = ..()
	if(. && length(messages))
		var/list/message_data = messages[length(messages)]
		message_data["aq_english"] = !!user?.mind?.aq_foreigner

// Historia w oknie PDA w języku czytającego: wpis w drugim języku zastąpiony tłumaczeniem, a do czasu odpowiedzi DeepL oryginałem
/datum/computer_file/program/messenger/ui_data(mob/user)
	. = ..()
	var/list/data = .
	var/to_english = !!aq_reads_english(user)
	var/key = to_english ? "aq_en" : "aq_pl"
	var/list/shown = list()
	aq_building_ui = TRUE
	for(var/list/message as anything in messages)
		var/english = message["aq_english"]
		if(isnull(english) || english == to_english || !length(message["contents"]))
			shown += list(message)
			continue
		if(isnull(message[key]))
			aq_pda_request_translation(message, to_english)
		if(isnull(message[key]))
			shown += list(message)
			continue
		var/list/translated = message.Copy()
		translated["contents"] = message[key]
		shown += list(translated)
	aq_building_ui = FALSE
	data["messages"] = shown

/datum/computer_file/program/messenger/proc/aq_pda_request_translation(list/message, to_english)
	var/pending_key = to_english ? "aq_en_pending" : "aq_pl_pending"
	if(message[pending_key])
		return
	message[pending_key] = TRUE
	var/list/texts = list(message["contents"])
	SStranslation.translate(texts, to_english ? DEEPL_LANG_PL : DEEPL_LANG_EN, to_english ? DEEPL_LANG_EN : DEEPL_LANG_PL, CALLBACK(src, PROC_REF(aq_pda_translated), message, to_english))

/// Tłumaczenie wpisu w historii; bez tłumaczenia (brak klucza, błąd) wpis zostaje w oryginale, a następne otwarcie spróbuje znowu
/datum/computer_file/program/messenger/proc/aq_pda_translated(list/message, to_english, list/translations)
	message[to_english ? "aq_en_pending" : "aq_pl_pending"] = null
	if(QDELETED(src) || !translations || !(message in messages))
		return
	message[to_english ? "aq_en" : "aq_pl"] = translations[1]
	if(computer && !aq_building_ui)
		SStgui.update_uis(computer)
