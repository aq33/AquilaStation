// AQUILA: odmiany kuratora (pomysł z Yogstation, Monkestation, Aurora i innych: Journalist, Dungeon Master, Archivist, Artist)
// Kurator dostaje na start kartę specjalizacji: wybiera Dziennikarza, Archiwistę, Mistrza Gry albo Artystę,
// dostaje dopasowany zestaw, a tytuł na karcie identyfikacyjnej zmienia się na wybrany.
// Różnice względem oryginałów: wybór w rundzie zamiast tytułu w preferencjach postaci (nie mamy tytułów alternatywnych),
// rola w manifeście i dostępy zostają te same, zmienia się tylko napis na karcie.

/// Karta specjalizacji: wybór zestawu i tytułu kuratora
/obj/item/choice_beacon/curator_specialty
	name = "karta specjalizacji bibliotekarza"
	desc = "Formularz Fundacji Powierniczej Nanotrasen. Wybierz, czym zajmiesz się w tej zmianie, a dostaniesz pasujący zestaw i tytuł na karcie identyfikacyjnej."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper_words"
	item_state = "paper"

/obj/item/choice_beacon/curator_specialty/generate_display_names()
	var/static/list/specialties
	if(!specialties)
		specialties = list()
		for(var/obj/item/storage/box/curator_specialty/kit as anything in subtypesof(/obj/item/storage/box/curator_specialty))
			specialties[initial(kit.specialty_title)] = kit
	return specialties

/obj/item/choice_beacon/curator_specialty/generate_options(mob/living/user)
	if(!check_id_card(user))
		return
	var/list/display_names = generate_display_names()
	var/choice = tgui_input_list(user, "Czym zajmiesz się w tej zmianie?", "Specjalizacja bibliotekarza", display_names)
	if(!choice || QDELETED(src) || !user.canUseTopic(src, BE_CLOSE, FALSE, NO_TK) || !check_id_card(user))
		return
	spawn_option(display_names[choice], user)
	qdel(src)

/obj/item/choice_beacon/curator_specialty/spawn_option(obj/choice, mob/living/user)
	var/obj/item/storage/box/curator_specialty/kit = new choice(get_turf(user))
	user.put_in_hands(kit)
	apply_specialty_title(user, kit.specialty_title)
	to_chat(user, "<span class='notice'>Od dziś jesteś: <b>[kit.specialty_title]</b>. [kit.specialty_hint]</span>")

/// Tytuł trafia na kartę ID, więc bez niej karta specjalizacji zostaje na później
/obj/item/choice_beacon/curator_specialty/proc/check_id_card(mob/living/user)
	if(user.get_idcard(FALSE))
		return TRUE
	to_chat(user, "<span class='warning'>Załóż albo weź do ręki kartę identyfikacyjną, żeby wpisać na nią specjalizację.</span>")
	return FALSE

/// Zmienia tytuł na karcie identyfikacyjnej (rola i dostępy zostają)
/obj/item/choice_beacon/curator_specialty/proc/apply_specialty_title(mob/living/user, title)
	var/obj/item/card/id/id_card = user.get_idcard(FALSE)
	if(!id_card)
		return
	id_card.assignment = title
	id_card.update_label()

/obj/item/storage/box/curator_specialty
	name = "zestaw specjalizacji"
	/// Tytuł na karcie i w wyborze
	var/specialty_title = "Bibliotekarz"
	/// Podpowiedź po wyborze
	var/specialty_hint = ""

/obj/item/storage/box/curator_specialty/journalist
	name = "zestaw dziennikarza"
	specialty_title = "Dziennikarz"
	specialty_hint = "Kamera nasobna nadaje na żywo do telewizorów okrętu, nie zajmując rąk."

/obj/item/storage/box/curator_specialty/journalist/PopulateContents()
	new /obj/item/clothing/under/suit/black(src)
	new /obj/item/clothing/head/fedora(src)
	new /obj/item/broadcast_camera/bodycam(src)
	new /obj/item/camera(src)
	new /obj/item/taperecorder(src)
	new /obj/item/tape/random(src)

/obj/item/storage/box/curator_specialty/archivist
	name = "zestaw archiwisty"
	specialty_title = "Archiwista"
	specialty_hint = "Spisuj manuskrypty zawodowe z załogą i wysyłaj je Dowództwu w zleceniach ładowni."

/obj/item/storage/box/curator_specialty/archivist/PopulateContents()
	new /obj/item/pen/fountain(src)
	new /obj/item/clothing/glasses/regular(src)
	new /obj/item/folder(src)
	new /obj/item/clipboard(src)
	for(var/i in 1 to 3)
		new /obj/item/book/manuscript(src)

/obj/item/storage/box/curator_specialty/game_master
	name = "zestaw mistrza gry"
	specialty_title = "Mistrz Gry"
	specialty_hint = "Poprowadź załodze sesję w bibliotece: kości, karty i klepsydra są w zestawie."

/obj/item/storage/box/curator_specialty/game_master/PopulateContents()
	new /obj/item/storage/pill_bottle/dice(src)
	new /obj/item/dice/d20(src)
	new /obj/item/toy/cards/deck(src)
	new /obj/item/toy/cards/deck/cas(src)
	new /obj/item/hourglass(src)
	new /obj/item/clothing/head/wizard/fake(src)

/obj/item/storage/box/curator_specialty/artist
	name = "zestaw artysty"
	specialty_title = "Artysta"
	specialty_hint = "Maluj, rzeźb i wieszaj prace w galerii: z mecenatu obrazów dostajesz prowizję."

/obj/item/storage/box/curator_specialty/artist/PopulateContents()
	new /obj/item/clothing/head/beret(src)
	new /obj/item/clothing/suit/apron(src)
	new /obj/item/storage/crayons(src)
	new /obj/item/canvas/twentythree_twentythree(src)
	new /obj/item/canvas/nineteen_nineteen(src)
	new /obj/item/chisel(src)

/datum/outfit/job/curator/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(visualsOnly)
		return
	for(var/obj/item/extra as anything in list(new /obj/item/choice_beacon/curator_specialty(H), new /obj/item/book/manuscript(H), new /obj/item/book/manuscript(H)))
		if(!H.equip_to_slot_if_possible(extra, ITEM_SLOT_BACKPACK, disable_warning = TRUE))
			extra.forceMove(H.drop_location())

/obj/machinery/vending/wardrobe/curator_wardrobe
	premium = list(/obj/item/book/manuscript = 5, /obj/item/broadcast_camera/bodycam = 1)
