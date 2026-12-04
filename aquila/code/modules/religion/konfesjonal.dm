// AQUILA - konfesjonał (przegląd kapłana, raport/kaplan_01). Interkom konfesjonału był w rdzeniu
// (/obj/item/radio/intercom/chapel: anonimowy głos, stała częstotliwość 1481), ale nie stał na żadnej mapie.
// Kapłan dostaje dwie ramy: jedną wiesza w budce dla spowiadającego się, drugą przy sobie. Jak w tg i Paradise
// częstotliwość jest zablokowana, a emag ją odblokowuje.

/// Rama, która zostaje po zdjęciu interkomu ze ściany kluczem (hook w intercom.dm)
/obj/item/radio/intercom/var/aq_frame_type = /obj/item/wallframe/intercom

/obj/item/radio/intercom/chapel
	desc = "Interkom konfesjonału. Zmienia głos mówiącego, więc kapłan nie wie, kto się spowiada. Działa tylko na częstotliwości konfesjonału."
	freqlock = TRUE
	aq_frame_type = /obj/item/wallframe/intercom/aq_confessional

/obj/item/radio/intercom/chapel/unscrewed
	unscrewed = TRUE

/obj/item/radio/intercom/chapel/emag_act(mob/user)
	. = ..()
	if(!freqlock)
		return
	freqlock = FALSE
	if(user)
		to_chat(user, span_notice("Zdejmujesz blokadę częstotliwości z [src]."))
	playsound(src, "sparks", 50, TRUE)

/obj/item/wallframe/intercom/aq_confessional
	name = "rama interkomu konfesjonału"
	desc = "Interkom konfesjonału gotowy do zawieszenia. Zmienia głos mówiącego i działa tylko na częstotliwości konfesjonału."
	result_path = /obj/item/radio/intercom/chapel/unscrewed

/datum/outfit/job/chaplain
	backpack_contents = list(
		/obj/item/nullrod = 1,
		/obj/item/choice_beacon/holy = 1,
		/obj/item/camera/spooky = 1,
		/obj/item/wallframe/intercom/aq_confessional = 2,
	)
