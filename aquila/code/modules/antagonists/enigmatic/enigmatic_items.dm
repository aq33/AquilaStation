// Sprzęt Tajemniczych Pozaziemskich. Obie role dostają ten sam zestaw, żeby załoga nie poznała roli po ekwipunku.

/datum/outfit/aq_enigmatic
	name = "Tajemniczy Pozaziemski"
	uniform = /obj/item/clothing/under/abductor
	shoes = /obj/item/clothing/shoes/combat
	belt = /obj/item/storage/belt/military/abductor/full
	back = /obj/item/storage/backpack
	l_pocket = /obj/item/aq_enigmatic_sampler
	r_pocket = /obj/item/restraints/handcuffs/energy
	backpack_contents = list(
		/obj/item/aq_enigmatic_gift = 1,
		/obj/item/flashlight = 1,
	)

/// Dar dla przywódcy statku (cel pokojowy „Kontakt z dowództwem”)
GLOBAL_LIST_EMPTY(aq_enigmatic_gifts)

/obj/item/aq_enigmatic_gift
	name = "obcy dar"
	desc = "Ciepły, lekko pulsujący rdzeń z nieznanego materiału. Nie wygląda groźnie, ale trudno powiedzieć, do czego służy."
	icon = 'icons/obj/abductor.dmi'
	icon_state = "core"
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF

/obj/item/aq_enigmatic_gift/Initialize(mapload)
	. = ..()
	GLOB.aq_enigmatic_gifts += src

/obj/item/aq_enigmatic_gift/Destroy()
	GLOB.aq_enigmatic_gifts -= src
	return ..()

/// Żywy człowiek, który niesie dar (w ręce, kieszeni, plecaku), albo null
/obj/item/aq_enigmatic_gift/proc/get_holder()
	var/atom/movable/holder = loc
	while(holder && !ismob(holder))
		if(isturf(holder) || !ismovable(holder))
			return null
		holder = holder.loc
	return holder

/// Próbnik: pobiera krew tylko za zgodą dawcy (cel pokojowy „Dobrowolne próbki”)
/obj/item/aq_enigmatic_sampler
	name = "obcy próbnik"
	desc = "Smukłe urządzenie z cienką igłą i rzędem świecących znaków. Pobiera kroplę krwi, gdy przyłożysz je do ręki."
	icon = 'icons/obj/abductor.dmi'
	icon_state = "gizmo_scan"
	w_class = WEIGHT_CLASS_SMALL
	/// Ktoś właśnie odpowiada na prośbę o próbkę
	var/asking = FALSE
	/// Numer bieżącej prośby: odpowiedź na prośbę, która już wygasła, nic nie zmienia
	var/request_id = 0

/obj/item/aq_enigmatic_sampler/examine(mob/user)
	. = ..()
	if(IS_AQ_ENIGMATIC(user))
		. += span_notice("Przyłóż próbnik do drugiej osoby poza trybem walki: zapyta ją o zgodę i pobierze próbkę tylko wtedy, gdy się zgodzi.")

/obj/item/aq_enigmatic_sampler/attack(mob/living/M, mob/living/user, params)
	if(user.combat_mode || !ishuman(M) || M == user)
		return ..()
	var/datum/antagonist/aq_enigmatic/alien = IS_AQ_ENIGMATIC(user)
	if(!alien)
		to_chat(user, span_warning("Znaki na [src] nic ci nie mówią. Nie wiesz, jak tego użyć."))
		return
	if(asking)
		to_chat(user, span_warning("[src] czeka już na czyjąś odpowiedź."))
		return
	var/mob/living/carbon/human/donor = M
	if(!donor.mind || !donor.client || donor.stat != CONSCIOUS)
		to_chat(user, span_warning("Próbka musi być dobrowolna, a [donor] nie jest w stanie się zgodzić."))
		return
	if(donor.mind in alien.team?.members)
		to_chat(user, span_warning("Próbka od kogoś z własnej grupy nic nie wnosi."))
		return
	if(alien.team?.has_sample_from(donor.mind))
		to_chat(user, span_notice("Masz już próbkę od [donor]."))
		return
	user.visible_message(span_notice("[user] wyciąga [src] w stronę [donor] i wskazuje na igłę."), span_notice("Prosisz [donor] o próbkę krwi."))
	INVOKE_ASYNC(src, PROC_REF(ask_consent), user, donor, alien)

/obj/item/aq_enigmatic_sampler/proc/ask_consent(mob/living/user, mob/living/carbon/human/donor, datum/antagonist/aq_enigmatic/alien)
	asking = TRUE
	var/request = ++request_id
	// Próbka należy do umysłu, który się zgodził (ciało mogło zmienić właściciela w trakcie)
	var/datum/mind/donor_mind = donor.mind
	// Natywne alert() (gracz bez okien TGUI) nie ma limitu czasu, więc prośba wygasa niezależnie od okna
	addtimer(CALLBACK(src, PROC_REF(expire_request), request), 20 SECONDS, TIMER_DELETE_ME)
	var/answer = tgui_alert(donor, "[user] wyciąga w twoją stronę dziwne urządzenie z igłą i wskazuje na twoją rękę. Pozwalasz pobrać kroplę krwi?", "Prośba o próbkę", list("Tak", "Nie"), 20 SECONDS)
	if(QDELETED(src) || request != request_id || !asking)
		return
	asking = FALSE
	if(QDELETED(user) || QDELETED(donor))
		return
	if(answer != "Tak")
		to_chat(user, span_warning("[donor] się nie zgadza."))
		return
	if(!user.Adjacent(donor) || loc != user)
		to_chat(user, span_warning("[donor] jest za daleko."))
		return
	if(!do_after(user, 2 SECONDS, target = donor))
		return
	if(donor.mind != donor_mind)
		return
	if(!alien.team?.add_sample(donor_mind))
		to_chat(user, span_notice("Twoja grupa ma już próbkę od [donor]."))
		return
	user.visible_message(span_notice("[user] przykłada [src] do ręki [donor]. Urządzenie cicho piszczy."), span_notice("Próbka od [donor] zapisana."))
	to_chat(donor, span_notice("Czujesz lekkie ukłucie."))

/// Prośba bez odpowiedzi po 20 s wygasa: próbnik przyjmuje kolejne, a spóźniona odpowiedź nic nie zmienia
/obj/item/aq_enigmatic_sampler/proc/expire_request(request)
	if(request == request_id)
		asking = FALSE
		request_id++
