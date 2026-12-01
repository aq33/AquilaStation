// Haki tłumaczenia OOC, adminhelpów i PW z adminami (AQ EDIT w ooc.dm, adminpm.dm i adminhelp.dm).
// Bez modułu wersji angielskiej nic nie zmieniają. Moduł nadpisuje je w aquila/code/modules/i18n/chat_translation.dm.

/// Przed rozesłaniem OOC: client -> treść (po sanitize) w języku odbiorcy, tylko dla tych, którzy wiadomość zobaczą
/// i mówią innym językiem niż autor. null, gdy nikomu nie trzeba tłumaczyć. Nie czeka na API: oryginał z „…” podmienia potem panel.
/client/proc/aq_ooc_prepare(raw_msg)
	return null

/// Wiadomość do admina albo od admina z dopisanym tłumaczeniem dla odbiorcy (null = wszyscy admini). Może czekać na API.
/// sanitized: msg jest już po sanitize() (PW), a FALSE: surowy tekst, który sanitize() przejdzie dopiero później (nowy adminhelp)
/// html: msg to HTML od wyższego admina, który nie przechodzi sanitize(), więc do tłumaczenia idzie bez znaczników
/client/proc/aq_admin_msg_for(client/recipient, msg, sanitized = TRUE, html = FALSE)
	return msg

/// Linijka wiadomości PDA w czacie odbiorcy (AQ EDIT w ntmessenger.dm). html kończy się na "[shown] [reply]</span>", gdzie shown to
/// wiadomość w cudzysłowie ze zdjęciem i emotkami. Moduł tłumaczy ją obcokrajowcowi i od obcokrajowca (aquila/code/modules/i18n/pda_translation.dm).
/datum/computer_file/program/messenger/proc/aq_pda_to_chat(mob/living/reader, html, shown, reply, datum/signal/subspace/messaging/tablet_msg/signal)
	to_chat(reader, html)
