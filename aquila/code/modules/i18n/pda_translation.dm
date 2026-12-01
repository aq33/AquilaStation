// Wiadomości PDA obcokrajowca (foreigner.dm): obcokrajowiec pisze po angielsku, a załoga po polsku.
// PDA tłumaczy tekst samo, bez czipu w słuchawkach, tak jak kanały telepatyczne (aq_to_chat_speech):
// obcokrajowiec dostaje polską wiadomość po angielsku, a Polak angielską wiadomość obcokrajowca po polsku.
// Tłumaczona jest linijka w czacie odbiorcy i wpis w historii okna PDA. Automatyczne wiadomości (bez piszącego) liczą się jako polskie.

/// Kto napisał wiadomość: ten, kto miał przy sobie PDA nadawcy
/proc/aq_pda_writer(datum/signal/subspace/messaging/tablet_msg/signal)
	return get(signal.source, /mob/living)

/// Kto czyta wiadomość na tym PDA: jak w receive_message(), trzymający PDA albo silikon (pAI) z PDA w sobie
/datum/computer_file/program/messenger/proc/aq_pda_reader()
	if(isliving(computer?.loc))
		return computer.loc
	return computer ? get(computer, /mob/living/silicon) : null

/datum/computer_file/program/messenger/aq_pda_to_chat(mob/living/reader, html, datum/signal/subspace/messaging/tablet_msg/signal)
	aq_to_chat_speech(reader, html, signal.data["message"], aq_pda_writer(signal))

// Historia w oknie PDA: wpis odbiorcy podmieniony na tłumaczenie, gdy przyjdzie
/datum/computer_file/program/messenger/receive_message(datum/signal/subspace/messaging/tablet_msg/signal)
	var/before = length(messages)
	. = ..()
	if(length(messages) <= before)
		return
	var/list/message_data = messages[length(messages)]
	var/mob/living/writer = aq_pda_writer(signal)
	var/from_english = !!writer?.mind?.aq_foreigner
	var/to_english = aq_reads_english(aq_pda_reader())
	var/text = message_data["contents"]
	if(from_english == to_english || !length(text))
		return
	var/list/texts = list(text)
	SStranslation.translate(texts, from_english ? DEEPL_LANG_EN : DEEPL_LANG_PL, to_english ? DEEPL_LANG_EN : DEEPL_LANG_PL, CALLBACK(src, PROC_REF(aq_pda_translated), message_data))

/datum/computer_file/program/messenger/proc/aq_pda_translated(list/message_data, list/translations)
	if(QDELETED(src) || !translations || !(message_data in messages))
		return
	message_data["contents"] = translations[1]
	if(computer)
		SStgui.update_uis(computer)
