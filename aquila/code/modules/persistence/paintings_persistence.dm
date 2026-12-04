/*
 * #10: Trwałe obrazy na płótnach z galerią, tagami prywatnymi, atomowym zapisem v2,
 * patronatem graczy (podnoszeniem wyceny kartą ID) oraz wytwarzalną trwałą ramą galerii.
 */

#define AQUILA_PAINTINGS_FILE (GLOB.aquila_paintings_file_override || "[AQUILA_PERSISTENCE_GLOBAL_DIR]paintings.json")

/// Plik archiwum obrazów podmieniany w testach, żeby nie ruszały archiwum serwera
GLOBAL_VAR(aquila_paintings_file_override)
#define AQUILA_PAINTINGS_SCHEMA_VERSION 2
#define AQUILA_PAINTING_BASE_VALUATION 100
#define AQUILA_PAINTING_PATRON_STEP 50

/// Stała biała lista gniazd galerii obrazów (persistence_id -> etykieta w menu)
GLOBAL_LIST_INIT(aquila_persistent_painting_slots, list(
	"library" = "Galeria Publiczna",
	"library_secure" = "Galeria Kuratora",
	"bar_gallery" = "Galeria Baru",
	"bridge_gallery" = "Galeria Mostka",
	"library_private" = "Galeria Prywatna",
))

/// Gniazda do wyboru dla ramy z rzemiosła. Prywatna i kuratorska galeria zostają przy ramach z mapy.
GLOBAL_LIST_INIT(aquila_craftable_painting_slots, list(
	"library",
	"bar_gallery",
	"bridge_gallery",
))

/// Upewnia się, że katalog docelowy dla PNG obrazów istnieje na dysku przed wywołaniem rustg_dmi_create_png.
/proc/aquila_ensure_painting_dir(dir_path)
	if(!istext(dir_path) || !length(dir_path) || fexists(dir_path))
		return TRUE
	var/marker = "[dir_path].dir_init"
	text2file("", marker)
	fdel(marker)
	return TRUE

/// Atomowo zapisuje katalog trwałych obrazów do data/persistence/global/paintings.json.
/proc/aquila_save_paintings_json()
	if(!islist(SSpersistence.paintings))
		SSpersistence.paintings = list()
	return aquila_persistence_write_json(AQUILA_PAINTINGS_FILE, SSpersistence.paintings, AQUILA_PAINTINGS_SCHEMA_VERSION)

/obj/item/canvas
	var/author_name
	var/aquila_round_id
	var/list/aquila_tags
	var/patron_ckey
	var/patron_name
	var/valuation = AQUILA_PAINTING_BASE_VALUATION
	var/aquila_persistence_md5
	var/aquila_frame_style = "default"

/obj/item/canvas/finalize(mob/user)
	if(user)
		author_name = user.real_name || user.name
	aquila_round_id = GLOB.round_id
	return ..()

/obj/item/canvas/generate_proper_overlay()
	aquila_ensure_painting_dir("data/paintings/")
	return ..()

/datum/controller/subsystem/persistence/LoadPaintings()
	var/list/loaded = aquila_persistence_read_json(AQUILA_PAINTINGS_FILE, AQUILA_PAINTINGS_SCHEMA_VERSION)
	if(!islist(loaded) && fexists("data/paintings.json"))
		try
			var/raw = file2text("data/paintings.json")
			if(raw)
				var/decoded = json_decode(raw)
				if(islist(decoded))
					loaded = decoded
		catch(var/exception/err)
			log_game("Aquila paintings: failed to migrate legacy paintings.json ([err])")
			loaded = null

	paintings = islist(loaded) ? loaded : list()
	for(var/obj/structure/sign/painting/P in painting_frames)
		if(!QDELETED(P))
			P.load_persistent()

/datum/controller/subsystem/persistence/SavePaintings()
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return
	for(var/obj/structure/sign/painting/P in painting_frames)
		if(!QDELETED(P))
			P.save_persistent()
	aquila_save_paintings_json()

/// Zwraca TRUE, jeśli ta rama należy do prywatnego archiwum i może wyświetlać obrazy z tagiem private.
/obj/structure/sign/painting/proc/is_private_slot()
	return persistence_id == "library_private"

/obj/structure/sign/painting/load_persistent()
	if(!persistence_id || !islist(SSpersistence.paintings) || !islist(SSpersistence.paintings[persistence_id]))
		return
	var/list/painting_category = SSpersistence.paintings[persistence_id]
	var/list/valid_candidates = list()
	var/private_slot = is_private_slot()

	for(var/entry in painting_category.Copy())
		if(!islist(entry) || !istext(entry["md5"]) || !length(entry["md5"]))
			painting_category -= list(entry)
			continue
		if(!fexists("data/paintings/[persistence_id]/[entry["md5"]].png"))
			painting_category -= list(entry)
			continue
		var/list/tags = islist(entry["tags"]) ? entry["tags"] : list()
		if(!private_slot && (("private" in tags) || ("hidden" in tags)))
			continue
		valid_candidates += list(entry)

	if(!length(valid_candidates))
		return

	var/list/painting = pick(valid_candidates)
	var/title = painting["title"]
	var/author = painting["ckey"]
	var/png = "data/paintings/[persistence_id]/[painting["md5"]].png"
	if(!istext(title) || !length(title))
		title = "Dzieło bez tytułu"
		painting["title"] = title

	var/icon/I = new(png)
	var/w = I.Width()
	var/h = I.Height()
	var/obj/item/canvas/new_canvas
	for(var/T in typesof(/obj/item/canvas))
		var/obj/item/canvas/proto = T
		if(initial(proto.width) == w && initial(proto.height) == h)
			new_canvas = new T(src)
			break
	if(!istype(new_canvas))
		return

	new_canvas.fill_grid_from_icon(I)
	new_canvas.generated_icon = I
	new_canvas.icon_generated = TRUE
	new_canvas.finalized = TRUE
	new_canvas.painting_name = title
	new_canvas.author_ckey = author
	new_canvas.author_name = istext(painting["author_name"]) ? painting["author_name"] : null
	new_canvas.aquila_round_id = painting["round_id"]
	var/list/painting_tags = painting["tags"]
	new_canvas.aquila_tags = islist(painting_tags) ? painting_tags.Copy() : list(persistence_id)
	new_canvas.patron_ckey = istext(painting["patron_ckey"]) ? painting["patron_ckey"] : null
	new_canvas.patron_name = istext(painting["patron_name"]) ? painting["patron_name"] : null
	new_canvas.valuation = (isnum(painting["valuation"]) && painting["valuation"] >= AQUILA_PAINTING_BASE_VALUATION) ? painting["valuation"] : AQUILA_PAINTING_BASE_VALUATION
	new_canvas.aquila_persistence_md5 = painting["md5"]
	new_canvas.aquila_frame_style = istext(painting["frame_style"]) ? painting["frame_style"] : "default"
	new_canvas.name = "obraz - [title]"
	if(current_canvas)
		current_canvas.forceMove(drop_location())
	current_canvas = new_canvas
	update_painting_stuff()

/obj/structure/sign/painting/save_persistent()
	if(!persistence_id || !current_canvas || current_canvas.no_save)
		return
	if(CONFIG_GET(flag/aquila_persistence_non_canon))
		return
	if(SANITIZE_FILENAME(persistence_id) != persistence_id)
		stack_trace("Invalid persistence_id - [persistence_id]")
		return
	if(!current_canvas.painting_name)
		current_canvas.painting_name = "Dzieło bez tytułu"

	var/data = current_canvas.get_data_string()
	var/md5 = md5(lowertext(data))
	current_canvas.aquila_persistence_md5 = md5

	if(!islist(SSpersistence.paintings))
		SSpersistence.paintings = list()
	var/list/current = SSpersistence.paintings[persistence_id]
	if(!islist(current))
		current = list()

	var/list/tags = islist(current_canvas.aquila_tags) ? current_canvas.aquila_tags.Copy() : list()
	tags |= persistence_id
	if(is_private_slot())
		tags |= "private"

	var/png_directory = "data/paintings/[persistence_id]/"
	var/png_path = "[png_directory][md5].png"
	aquila_ensure_painting_dir(png_directory)

	for(var/list/entry as anything in current)
		if(islist(entry) && entry["md5"] == md5)
			if(!fexists(png_path))
				var/repair_res = rustg_dmi_create_png(png_path, "[current_canvas.width]", "[current_canvas.height]", data)
				if(repair_res)
					CRASH("Error saving persistent painting: [repair_res]")
			entry["title"] = current_canvas.painting_name
			entry["tags"] = tags
			// Patronat tylko rośnie: kopia płótna z niższą wyceną (druga rama z tym samym obrazem) nie cofa opłaconego patronatu
			var/entry_valuation = isnum(entry["valuation"]) ? entry["valuation"] : 0
			if((current_canvas.valuation || 0) >= entry_valuation)
				entry["patron_ckey"] = current_canvas.patron_ckey
				entry["patron_name"] = current_canvas.patron_name
				entry["valuation"] = current_canvas.valuation
			else
				current_canvas.patron_ckey = entry["patron_ckey"]
				current_canvas.patron_name = entry["patron_name"]
				current_canvas.valuation = entry_valuation
				current_canvas.last_patron = null // patronat przejął mecenas innej kopii
				current_canvas.aquila_frame_chosen = FALSE // rama poprzedniego mecenasa nie nadpisuje wyboru nowego
			// Styl ramy zapisuje tylko kopia, na której mecenas go wybrał; inne kopie nie cofają wyboru
			if(current_canvas.aquila_frame_chosen || !istext(entry["frame_style"]))
				entry["frame_style"] = current_canvas.aquila_frame_style || "default"
			else
				current_canvas.aquila_frame_style = entry["frame_style"]
			if(!entry["author_name"] && current_canvas.author_name)
				entry["author_name"] = current_canvas.author_name
			if(!entry["round_id"] && current_canvas.aquila_round_id)
				entry["round_id"] = current_canvas.aquila_round_id
			SSpersistence.paintings[persistence_id] = current
			return

	var/result = rustg_dmi_create_png(png_path, "[current_canvas.width]", "[current_canvas.height]", data)
	if(result)
		CRASH("Error saving persistent painting: [result]")

	current += list(list(
		"title" = current_canvas.painting_name,
		"md5" = md5,
		"ckey" = current_canvas.author_ckey,
		"author_name" = current_canvas.author_name,
		"round_id" = current_canvas.aquila_round_id,
		"tags" = tags,
		"patron_ckey" = current_canvas.patron_ckey,
		"patron_name" = current_canvas.patron_name,
		"valuation" = current_canvas.valuation || AQUILA_PAINTING_BASE_VALUATION,
		"frame_style" = current_canvas.aquila_frame_style || "default",
	))
	SSpersistence.paintings[persistence_id] = current

/// Zwraca koszt kolejnego wykupu patronatu nad oprawionym obrazem.
/obj/structure/sign/painting/proc/get_patronage_cost()
	if(!istype(current_canvas))
		return AQUILA_PAINTING_BASE_VALUATION
	var/base_val = isnum(current_canvas.valuation) ? current_canvas.valuation : AQUILA_PAINTING_BASE_VALUATION
	return max(AQUILA_PAINTING_BASE_VALUATION, base_val + AQUILA_PAINTING_PATRON_STEP)

/// Pozwala graczowi zostać mecenasem oprawionego obrazu, podnosząc jego wycenę.
/// offer: wpłata wyższa niż minimalna (mecenat z tg, aquila/code/modules/curator/patronage.dm)
/obj/structure/sign/painting/proc/try_patronage(obj/item/card/id/card, mob/user, offer)
	if(!persistence_id || !istype(current_canvas) || current_canvas.no_save || !istype(card) || !istype(user))
		return FALSE
	var/datum/bank_account/buyer = card.registered_account
	if(!istype(buyer))
		to_chat(user, "<span class='warning'>Karta ID nie ma powiązanego konta bankowego.</span>")
		return FALSE
	if(user.ckey && current_canvas.patron_ckey == user.ckey)
		to_chat(user, "<span class='notice'>Już jesteś mecenasem tego dzieła.</span>")
		return FALSE
	var/cost = max(get_patronage_cost(), round(offer || 0))
	if(!buyer.has_money(cost))
		to_chat(user, "<span class='warning'>Niewystarczające środki na koncie (wymagane: [cost] kr.).</span>")
		return FALSE
	var/old_patron_ckey = current_canvas.patron_ckey
	var/old_patron_name = current_canvas.patron_name
	var/old_valuation = current_canvas.valuation
	current_canvas.patron_ckey = user.ckey
	current_canvas.patron_name = card.registered_name || user.real_name || user.name
	current_canvas.valuation = cost
	if(!CONFIG_GET(flag/aquila_persistence_non_canon))
		save_persistent()
		// Pieniądze schodzą dopiero po zapisanym patronacie, inaczej gracz płaciłby za coś, co nie wróci po restarcie
		if(!aquila_save_paintings_json())
			current_canvas.patron_ckey = old_patron_ckey
			current_canvas.patron_name = old_patron_name
			current_canvas.valuation = old_valuation
			save_persistent()
			to_chat(user, "<span class='warning'>Nie udało się zapisać patronatu w archiwum galerii. Spróbuj później.</span>")
			return FALSE

	if(!buyer.adjust_money(-cost))
		return FALSE
	var/budget_share = round(cost / 2)
	var/datum/bank_account/dept_acc = SSeconomy?.get_dep_account(ACCOUNT_SRV) || SSeconomy?.get_dep_account(ACCOUNT_CAR)
	if(istype(dept_acc) && budget_share > 0)
		dept_acc.adjust_money(budget_share)
	after_patronage(user, buyer, cost)

	user.visible_message(
		"<span class='notice'>[user] obejmuje patronat nad obrazem „[current_canvas.painting_name]” za [cost] kr.!</span>",
		"<span class='notice'>Zostajesz mecenasem dzieła „[current_canvas.painting_name]”. Nowa wycena: [cost] kr.</span>",
	)
	return TRUE

/obj/structure/sign/painting/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/card/id) && current_canvas && persistence_id)
		INVOKE_ASYNC(src, PROC_REF(confirm_patronage), I, user)
		return
	return ..()

/// Pyta o zgodę na zapłatę przed patronatem, żeby przypadkowe kliknięcie kartą nie zabierało kredytów.
/obj/structure/sign/painting/proc/confirm_patronage(obj/item/card/id/card, mob/user)
	if(!istype(current_canvas) || !istype(user))
		return FALSE
	var/cost = get_patronage_cost()
	var/balance = card.registered_account?.account_balance || 0
	var/offer = tgui_input_number(user, "Ile wpłacasz za patronat nad obrazem „[current_canvas.painting_name]”? Najmniej [cost] kr. Za większe wpłaty odblokujesz ozdobniejsze ramy.", "Patronat", cost, max(cost, balance), cost)
	if(!offer || QDELETED(src) || QDELETED(card) || !user.canUseTopic(src, BE_CLOSE) || !user.is_holding(card))
		return FALSE
	if(get_patronage_cost() != cost)
		to_chat(user, "<span class='warning'>Wycena obrazu zmieniła się w międzyczasie. Spróbuj jeszcze raz.</span>")
		return FALSE
	return try_patronage(card, user, offer)

/obj/structure/sign/painting/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.) || !current_canvas)
		return .
	if(current_canvas.author_name || current_canvas.author_ckey)
		var/author_label = current_canvas.author_name || current_canvas.author_ckey
		. += "<span class='notice'>Autor: <b>[author_label]</b>[current_canvas.aquila_round_id ? " (runda #[current_canvas.aquila_round_id])" : ""].</span>"
	var/val = isnum(current_canvas.valuation) ? current_canvas.valuation : AQUILA_PAINTING_BASE_VALUATION
	. += "<span class='notice'>Wycena dzieła: <b>[val] kr.</b></span>"
	if(current_canvas.patron_name)
		. += "<span class='notice'>Mecenas: <b>[current_canvas.patron_name]</b>.</span>"
	if(persistence_id && !current_canvas.no_save)
		. += "<span class='notice'>Przeciągnij kartę ID po ramie, aby zostać mecenasem i podnieść wycenę (koszt: od [get_patronage_cost()] kr.).</span>"

/obj/structure/sign/painting/vv_do_topic(list/href_list)
	if(href_list[VV_HK_REMOVE_PAINTING])
		if(!check_rights(NONE))
			return
		var/mob/user = usr
		if(!persistence_id || !current_canvas)
			to_chat(user, "<span class='notice'>To nie jest trwały obraz.</span>")
			return
		var/target_md5 = current_canvas.aquila_persistence_md5 || md5(lowertext(current_canvas.get_data_string()))
		var/author = current_canvas.author_ckey || current_canvas.author_name || "nieznany"
		var/list/current = SSpersistence.paintings[persistence_id]
		if(islist(current))
			for(var/list/entry as anything in current.Copy())
				if(islist(entry) && entry["md5"] == target_md5)
					current -= list(entry)
			var/png = "data/paintings/[persistence_id]/[target_md5].png"
			if(fexists(png))
				fdel(png)
		for(var/obj/structure/sign/painting/P in SSpersistence.painting_frames)
			if(P.current_canvas && (P.current_canvas.aquila_persistence_md5 == target_md5 || md5(lowertext(P.current_canvas.get_data_string())) == target_md5))
				QDEL_NULL(P.current_canvas)
				P.update_painting_stuff()
		aquila_save_paintings_json()
		log_admin("[key_name(user)] has deleted a persistent painting made by [author].")
		message_admins("<span class='notice'>[key_name_admin(user)] usuwa trwały obraz autorstwa [author].</span>")
		return
	return ..()

// --- Podtypy galerii + wytwarzalna trwała rama ---

/obj/structure/sign/painting/bar_gallery
	name = "\improper uchwyt galerii baru"
	desc = "Ozdobna rama na obrazy z życia załogi."
	desc_with_canvas = "Obraz z galerii baru."
	persistence_id = "bar_gallery"

/obj/structure/sign/painting/bridge_gallery
	name = "\improper uchwyt galerii mostka"
	desc = "Reprezentacyjna rama dowództwa okrętu."
	desc_with_canvas = "Reprezentacyjne dzieło z galerii mostka."
	persistence_id = "bridge_gallery"

/obj/structure/sign/painting/deconstruct(disassembled = TRUE)
	if(!persistence_id)
		return ..()
	if(!(flags_1 & NODECONSTRUCT_1))
		if(current_canvas)
			current_canvas.forceMove(drop_location())
			current_canvas = null
		var/obj/item/wallframe/painting/persistent/F = new(drop_location())
		// Rama z mapy (np. prywatna galeria) po demontażu staje się zwykłą ramą publicznej galerii
		F.persistence_id = (persistence_id in GLOB.aquila_craftable_painting_slots) ? persistence_id : initial(F.persistence_id)
	qdel(src)

/obj/item/wallframe/painting/persistent
	name = "trwała rama galerii"
	desc = "Ozdobna rama ścienna połączona z katalogiem galerii. Obraz zawieszony w środku zapisuje się po zakończeniu zmiany."
	var/persistence_id = "library"

/obj/item/wallframe/painting/persistent/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_CLICK_ALT, PROC_REF(on_alt_click))

/obj/item/wallframe/painting/persistent/Destroy()
	UnregisterSignal(src, COMSIG_CLICK_ALT)
	return ..()

/obj/item/wallframe/painting/persistent/examine(mob/user)
	. = ..()
	if(!islist(.) || !length(.))
		return .
	var/slot_label = GLOB.aquila_persistent_painting_slots[persistence_id] || persistence_id
	. += "<span class='notice'>Wybrane gniazdo galerii: <b>[slot_label]</b>.</span>"

/// Pozwala graczowi wybrać gniazdo archiwalne galerii dla wytworzonej ramy.
/obj/item/wallframe/painting/persistent/proc/choose_gallery_slot(mob/user)
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE))
		return FALSE
	var/list/choices = list()
	for(var/slot_id in GLOB.aquila_craftable_painting_slots)
		choices[GLOB.aquila_persistent_painting_slots[slot_id]] = slot_id
	var/picked_label = tgui_input_list(user, "Wybierz kategorię galerii dla tej ramy:", "Trwała rama galerii", choices)
	if(!picked_label || QDELETED(src) || !user.canUseTopic(src, BE_CLOSE))
		return FALSE
	persistence_id = choices[picked_label]
	to_chat(user, "<span class='notice'>Przypisujesz ramę do kategorii: [picked_label].</span>")
	return TRUE

/obj/item/wallframe/painting/persistent/attack_self(mob/user)
	choose_gallery_slot(user)

/obj/item/wallframe/painting/persistent/proc/on_alt_click(datum/source, mob/user)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(choose_gallery_slot), user)
	return COMPONENT_INTERCEPT_ALT

/obj/item/wallframe/painting/persistent/verb/select_gallery_slot()
	set name = "Wybierz gniazdo galerii"
	set category = "Object"
	set src in usr
	choose_gallery_slot(usr)

/obj/item/wallframe/painting/persistent/after_attach(obj/O)
	..()
	var/obj/structure/sign/painting/P = O
	if(!istype(P))
		return
	P.persistence_id = (persistence_id in GLOB.aquila_craftable_painting_slots) ? persistence_id : initial(persistence_id)
	P.desc_with_canvas = "Trwałe dzieło sztuki z galerii załogi."
	if(!P.current_canvas)
		P.load_persistent()

/datum/crafting_recipe/persistent_painting_frame
	name = "trwała rama galerii"
	result = /obj/item/wallframe/painting/persistent
	time = 25
	reqs = list(/obj/item/stack/sheet/mineral/wood = 3)
	category = CAT_MISC

#undef AQUILA_PAINTINGS_FILE
#undef AQUILA_PAINTINGS_SCHEMA_VERSION
#undef AQUILA_PAINTING_BASE_VALUATION
#undef AQUILA_PAINTING_PATRON_STEP
