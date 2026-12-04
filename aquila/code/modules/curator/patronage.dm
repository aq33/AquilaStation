// AQUILA: mecenat obrazów z tg (code/modules/art/paintings.dm patron(), progi ram z persistent_paintings.dm)
// dobudowany do naszego patronatu z archiwum galerii (aquila/code/modules/persistence/paintings_persistence.dm).
// Dochodzi: wpłata dowolnej kwoty ponad minimum, prowizja kuratora 22,5% wpłaty, ozdobne ramy od progów wpłat
// (wybiera ostatni mecenas, Alt+klik do końca zmiany, rama zapisuje się w archiwum jako frame_style)
// i nastrój oglądających zależny od wyceny.
// Różnice względem tg: patronat dalej tylko w ramach galerii i kartą ID, dział usług dostaje nasze 50%, a nie 12,5%,
// i bez nastrojów z osobowości (nie mamy osobowości z tg).

#define PATRONAGE_OK_FRAME 150
#define PATRONAGE_NICE_FRAME (PATRONAGE_OK_FRAME * 2.5)
#define PATRONAGE_GREAT_FRAME (PATRONAGE_NICE_FRAME * 2)
#define PATRONAGE_EXCELLENT_FRAME (PATRONAGE_GREAT_FRAME * 2)
#define PATRONAGE_AMAZING_FRAME (PATRONAGE_EXCELLENT_FRAME * 2)
#define PATRONAGE_SUPERB_FRAME (PATRONAGE_AMAZING_FRAME * 2)
#define PATRONAGE_LEGENDARY_FRAME (PATRONAGE_SUPERB_FRAME * 2)

#define CURATOR_PERCENTILE_CUT 0.225

/// Rama => wycena potrzebna do jej odblokowania (kolejność jak w tg; "default" to nasza zwykła rama)
GLOBAL_LIST_INIT(painting_frame_tiers, list(
	"default" = 0,
	"iron" = PATRONAGE_OK_FRAME,
	"bamboo" = PATRONAGE_OK_FRAME,
	"bones" = PATRONAGE_OK_FRAME,
	"bronze" = PATRONAGE_NICE_FRAME,
	"clown" = PATRONAGE_NICE_FRAME,
	"frog" = PATRONAGE_NICE_FRAME,
	"silver" = PATRONAGE_GREAT_FRAME,
	"necropolis" = PATRONAGE_GREAT_FRAME,
	"gold" = PATRONAGE_EXCELLENT_FRAME,
	"diamond" = PATRONAGE_AMAZING_FRAME,
	"rainbow" = PATRONAGE_SUPERB_FRAME,
	"supermatter" = PATRONAGE_LEGENDARY_FRAME,
))

/// Rama => nazwa w menu wyboru
GLOBAL_LIST_INIT(painting_frame_names, list(
	"default" = "zwykła",
	"iron" = "żelazna",
	"bamboo" = "bambusowa",
	"bones" = "kościana",
	"bronze" = "brązowa",
	"clown" = "klaunowska",
	"frog" = "żabia",
	"silver" = "srebrna",
	"necropolis" = "z nekropolii",
	"gold" = "złota",
	"diamond" = "diamentowa",
	"rainbow" = "tęczowa",
	"supermatter" = "z supermaterii",
))

/// Ramy dostępne przy danej wycenie
/proc/get_available_painting_frames(valuation)
	. = list()
	for(var/frame_type in GLOB.painting_frame_tiers)
		if(valuation >= GLOB.painting_frame_tiers[frame_type])
			. += frame_type

/// Klasa dzieła (nastrój oglądających) przy danej wycenie, jak add_art_element() w tg
/proc/painting_patronage_art_value(valuation)
	switch(valuation)
		if(PATRONAGE_SUPERB_FRAME to INFINITY)
			return GREAT_ART
		if(PATRONAGE_GREAT_FRAME to PATRONAGE_SUPERB_FRAME)
			return GOOD_ART
		if(PATRONAGE_OK_FRAME to PATRONAGE_GREAT_FRAME)
			return OK_ART
	return 0

/// Prowizja kuratorów z wpłaty (kilku po równo, bez samego mecenasa). Zwraca prowizję jednego kuratora.
/proc/pay_curator_patronage_cut(amount, datum/bank_account/payer)
	var/list/curator_accounts = list()
	for(var/datum/bank_account/bank_account as anything in SSeconomy.bank_accounts)
		if(bank_account != payer && istype(bank_account.account_job, /datum/job/curator))
			curator_accounts += bank_account
	if(!length(curator_accounts))
		return 0
	var/curator_cut = round(amount * CURATOR_PERCENTILE_CUT / length(curator_accounts))
	if(!curator_cut)
		return 0
	for(var/datum/bank_account/curator as anything in curator_accounts)
		curator.adjust_money(curator_cut)
		curator.bank_card_talk("Prowizja z mecenatu obrazu: [curator_cut] kr. Stan konta: [curator.account_balance] kr.")
	return curator_cut

/obj/item/canvas
	/// Umysł ostatniego mecenasa: tylko on zmienia ramę do końca zmiany
	var/datum/weakref/last_patron
	/// Mecenas wybrał ramę na tej kopii obrazu: tylko taka kopia zapisuje styl ramy w archiwum
	var/aquila_frame_chosen = FALSE

/obj/item/canvas/Destroy()
	last_patron = null
	return ..()

/obj/structure/sign/painting
	/// Klasa dzieła nadana przez wycenę (do zdjęcia elementu art)
	var/patronage_art_value = 0

/// Po udanym patronacie (try_patronage): prowizja kuratora, nastrój oglądających i wybór ramy
/obj/structure/sign/painting/proc/after_patronage(mob/user, datum/bank_account/payer, amount)
	pay_curator_patronage_cut(amount, payer)
	current_canvas.last_patron = user.mind ? WEAKREF(user.mind) : null
	update_patronage_art()
	log_game("[key_name(user)] became the patron of painting [current_canvas.painting_name] for [amount] cr at [AREACOORD(src)]")
	if(length(get_available_painting_frames(current_canvas.valuation)) > 1)
		INVOKE_ASYNC(src, PROC_REF(offer_frame_change), user)

/obj/structure/sign/painting/proc/offer_frame_change(mob/user)
	if(tgui_alert(user, "Chcesz teraz zmienić ramę? Do końca zmiany możesz to zrobić Alt+klikiem, dopóki jesteś mecenasem.", "Rama obrazu", list("Tak", "Nie")) != "Tak")
		return
	select_new_frame(user)

/obj/structure/sign/painting/proc/can_select_frame(mob/user)
	if(!current_canvas || !user?.mind || !user.canUseTopic(src, BE_CLOSE, FALSE, NO_TK))
		return FALSE
	// Kopia obrazu w innej ramie mogła przejąć patronat (save_persistent), więc liczy się też zapisany mecenas
	return current_canvas.last_patron?.resolve() == user.mind && current_canvas.patron_ckey == user.ckey

/obj/structure/sign/painting/proc/select_new_frame(mob/user)
	if(!can_select_frame(user))
		return
	var/list/radial_options = list()
	var/list/frame_by_label = list()
	for(var/frame_name in get_available_painting_frames(current_canvas.valuation))
		var/label = GLOB.painting_frame_names[frame_name]
		frame_by_label[label] = frame_name
		radial_options[label] = frame_name == "default" ? image(current_canvas.icon, "[current_canvas.icon_state]frame") : image('aquila/icons/obj/art_frames.dmi', "[current_canvas.icon_state]frame_[frame_name]")
	var/result = show_radial_menu(user, src, radial_options, radius = 60, custom_check = CALLBACK(src, PROC_REF(can_select_frame), user), tooltips = TRUE)
	if(!result || !can_select_frame(user))
		return
	var/frame_name = frame_by_label[result]
	// W ramie mogło już wisieć inne płótno z niższą wyceną
	if(!(frame_name in get_available_painting_frames(current_canvas.valuation)))
		return
	current_canvas.aquila_frame_style = frame_name
	current_canvas.aquila_frame_chosen = TRUE
	balloon_alert(user, "rama: [result]")
	update_painting_stuff()

/obj/structure/sign/painting/AltClick(mob/user)
	if(can_select_frame(user) && length(get_available_painting_frames(current_canvas.valuation)) > 1)
		INVOKE_ASYNC(src, PROC_REF(select_new_frame), user)
		return TRUE
	return ..()

/obj/structure/sign/painting/examine(mob/user)
	. = ..()
	if(current_canvas && persistence_id && !current_canvas.no_save)
		. += "<span class='notice'>Bibliotekarz dostaje część każdej wpłaty poza własną. Za większe wpłaty mecenas wybiera ozdobniejszą ramę (Alt+klik).</span>"

/obj/structure/sign/painting/update_painting_stuff()
	. = ..()
	update_patronage_art()

/// Element art (nastrój oglądających) zależny od wyceny obrazu
/obj/structure/sign/painting/proc/update_patronage_art()
	var/new_value = current_canvas ? painting_patronage_art_value(current_canvas.valuation) : 0
	if(new_value == patronage_art_value)
		return
	if(patronage_art_value)
		RemoveElement(/datum/element/art, patronage_art_value)
	patronage_art_value = new_value
	if(patronage_art_value)
		AddElement(/datum/element/art, patronage_art_value)

/obj/structure/sign/painting/update_overlays()
	. = ..()
	var/frame_style = current_canvas?.aquila_frame_style
	if(!current_canvas?.generated_icon || !frame_style || frame_style == "default" || !(frame_style in GLOB.painting_frame_tiers))
		return
	var/plain_frame_state = "[current_canvas.icon_state]frame"
	for(var/mutable_appearance/overlay in .)
		if(overlay.icon_state == plain_frame_state)
			. -= overlay
			break
	var/mutable_appearance/fancy_frame = mutable_appearance('aquila/icons/obj/art_frames.dmi', "[current_canvas.icon_state]frame_[frame_style]")
	fancy_frame.pixel_x = current_canvas.framed_offset_x - 1
	fancy_frame.pixel_y = current_canvas.framed_offset_y - 1
	. += fancy_frame

#undef PATRONAGE_OK_FRAME
#undef PATRONAGE_NICE_FRAME
#undef PATRONAGE_GREAT_FRAME
#undef PATRONAGE_EXCELLENT_FRAME
#undef PATRONAGE_AMAZING_FRAME
#undef PATRONAGE_SUPERB_FRAME
#undef PATRONAGE_LEGENDARY_FRAME
#undef CURATOR_PERCENTILE_CUT
