// Ulepszenia RCD z tg (code/game/objects/items/rcd/RHD.dm, RCD.dm): meble, praca bez przerw i chłodzenie.
// U nas RCD nie miało trybu mebli, kary za kilka budów naraz ani hologramu, który da się zbić, więc te trzy
// mechaniki przychodzą razem z ulepszeniami (najprostsza wersja z tg/Monke):
// - kilka budów naraz: każda kolejna trwa 3 razy dłużej, chyba że RCD ma ulepszenie chłodzenia;
// - hologram budowy można zbić ręką albo przedmiotem, co przerywa budowę, chyba że RCD ma ulepszenie pracy bez przerw;
// - z ulepszeniem mebli w oknie RCD jest kategoria „Meble” (krzesła, stołki, stoły, stojak, łóżko).
// Haki w core: rcd_create() w code/game/objects/items/RCD.dm (opóźnienie, flagi hologramu, sprawdzenie zbitego hologramu).

/// Tryb RCD: stawianie mebli (wartości trybów z code/__DEFINES/construction.dm, wolna kolejna)
#define RCD_FURNISHING 32
/// Ulepszenie: meble
#define RCD_UPGRADE_FURNISHING (1<<3)
/// Ulepszenie: hologramu budowy nie da się zbić
#define RCD_UPGRADE_ANTI_INTERRUPT (1<<4)
/// Ulepszenie: bez kary za kilka budów naraz
#define RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN (1<<5)
/// Ile razy dłużej trwa budowa, gdy RCD już coś buduje
#define RCD_FREQUENT_USE_DEBUFF_MULTIPLIER 3

/obj/item/construction/rcd
	/// Mebel stawiany w trybie RCD_FURNISHING
	var/furnish_type = /obj/structure/chair
	/// Ile budów jest teraz w toku (kara za kilka naraz)
	var/current_active_effects = 0

/obj/item/construction/rcd/examine(mob/user)
	. = ..()
	if(upgrade & RCD_UPGRADE_FURNISHING)
		. += "<span class='notice'>Ma wgrane ulepszenie: meble.</span>"
	if(upgrade & RCD_UPGRADE_ANTI_INTERRUPT)
		. += "<span class='notice'>Ma wgrane ulepszenie: praca bez przerw.</span>"
	if(upgrade & RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN)
		. += "<span class='notice'>Ma wgrane ulepszenie: wzmocnione chłodzenie.</span>"

/obj/item/construction/rcd/rcd_create(atom/A, mob/user)
	current_active_effects++
	. = ..()
	current_active_effects--

/// Opóźnienie budowy z karą za kilka budów naraz (wywoływane z rcd_create, gdy ta budowa jest już policzona)
/obj/item/construction/rcd/proc/aq_rcd_upgrade_delay(delay)
	if(!(upgrade & RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN) && current_active_effects > 1)
		return delay * RCD_FREQUENT_USE_DEBUFF_MULTIPLIER
	return delay

/// Meble dostępne z ulepszeniem: typ = [koszt, czas]
/obj/item/construction/rcd/proc/get_furnishing_costs()
	var/static/list/furnishing_costs = list(
		/obj/structure/chair = list(4, 1 SECONDS),
		/obj/structure/chair/stool = list(4, 1 SECONDS),
		/obj/structure/chair/stool/bar = list(4, 0.5 SECONDS),
		/obj/structure/table = list(8, 2 SECONDS),
		/obj/structure/table/glass = list(8, 2 SECONDS),
		/obj/structure/rack = list(4, 2.5 SECONDS),
		/obj/structure/bed = list(8, 1.5 SECONDS),
	)
	return furnishing_costs

/obj/item/construction/rcd/get_rcd_designs()
	. = ..()
	if(!(upgrade & RCD_UPGRADE_FURNISHING))
		return
	var/static/list/furnishing_icons = list(
		/obj/structure/chair = "chair",
		/obj/structure/chair/stool = "chair",
		/obj/structure/chair/stool/bar = "chair",
		/obj/structure/table = "table",
		/obj/structure/table/glass = "table",
		/obj/structure/rack = "layer-group",
		/obj/structure/bed = "bed",
	)
	var/list/furniture = list()
	for(var/obj/structure/furnish as anything in get_furnishing_costs())
		furniture += list(list("title" = initial(furnish.name), "icon" = furnishing_icons[furnish], "mode" = RCD_FURNISHING, "furnish_type" = furnish))
	.["Meble"] = furniture

/obj/item/construction/rcd/is_selected_design(list/design)
	. = ..()
	if(. && design["furnish_type"] && design["furnish_type"] != furnish_type)
		return FALSE

/obj/item/construction/rcd/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(!. || action != "design")
		return
	var/list/category = get_rcd_designs()[params["category"]]
	var/index = text2num(params["index"])
	if(!islist(category) || !index || index < 1 || index > length(category))
		return
	var/list/design = category[index]
	if(design["furnish_type"])
		furnish_type = design["furnish_type"]

/turf/open/floor/rcd_vals(mob/user, obj/item/construction/rcd/the_rcd)
	if(the_rcd.mode != RCD_FURNISHING)
		return ..()
	if(!(the_rcd.upgrade & RCD_UPGRADE_FURNISHING))
		return FALSE
	var/list/cost_and_delay = the_rcd.get_furnishing_costs()[the_rcd.furnish_type]
	if(!cost_and_delay)
		return FALSE
	return list("mode" = RCD_FURNISHING, "delay" = cost_and_delay[2], "cost" = cost_and_delay[1])

/turf/open/floor/rcd_act(mob/user, obj/item/construction/rcd/the_rcd, passed_mode)
	if(passed_mode != RCD_FURNISHING)
		return ..()
	if(locate(the_rcd.furnish_type) in src)
		return FALSE
	var/atom/new_furnish = new the_rcd.furnish_type(src)
	new_furnish.setDir(user.dir)
	return TRUE

// Hologram budowy da się zbić, co przerywa budowę (tg). Z ulepszeniem pracy bez przerw jest czerwony i nieklikalny.
/obj/effect/constructing_effect
	obj_flags = CAN_BE_HIT

/obj/effect/constructing_effect/Initialize(mapload, rcd_delay, rcd_status, rcd_upgrades)
	. = ..()
	if(rcd_upgrades & RCD_UPGRADE_ANTI_INTERRUPT)
		color = list(
			1.0, 0.5, 0.5, 0.0,
			0.1, 0.0, 0.0, 0.0,
			0.1, 0.0, 0.0, 0.0,
			0.0, 0.0, 0.0, 1.0,
			0.0, 0.0, 0.0, 0.0,
		)
		mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		obj_flags &= ~CAN_BE_HIT

/obj/effect/constructing_effect/end_animation()
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	obj_flags &= ~CAN_BE_HIT
	return ..()

/// Zbicie hologramu: budowa się przerywa (rcd_create sprawdza, czy hologram jeszcze istnieje)
/obj/effect/constructing_effect/proc/attacked(mob/user)
	if(!(obj_flags & CAN_BE_HIT))
		return FALSE
	user.do_attack_animation(src, ATTACK_EFFECT_PUNCH)
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(loc, 'sound/weapons/egloves.ogg', 80, TRUE)
	qdel(src)
	return TRUE

/obj/effect/constructing_effect/attackby(obj/item/weapon, mob/user, params)
	if(attacked(user))
		return TRUE
	return ..()

/obj/effect/constructing_effect/attack_hand(mob/living/user, list/modifiers)
	if(attacked(user))
		return TRUE
	return ..()

/// Dyski Aquili działają tylko w RCD: RLD i RTD nie zjadają ich bez efektu (rdzeń przyjmuje każdy dysk do każdego /obj/item/construction)
/obj/item/construction/attackby(obj/item/W, mob/user, params)
	var/obj/item/rcd_upgrade/rcd_up = W
	if(istype(rcd_up) && !istype(src, /obj/item/construction/rcd) && (rcd_up.upgrade & (RCD_UPGRADE_FURNISHING|RCD_UPGRADE_ANTI_INTERRUPT|RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN)))
		to_chat(user, "<span class='warning'>[rcd_up] pasuje tylko do RCD.</span>")
		return TRUE
	return ..()

/obj/item/rcd_upgrade/furnishing
	name = "zaawansowane ulepszenie RCD: meble"
	desc = "Zawiera projekty krzeseł, stołków, stołów, szklanych stołów, stojaka i łóżka."
	icon_state = "datadisk5"
	upgrade = RCD_UPGRADE_FURNISHING

/obj/item/rcd_upgrade/anti_interrupt
	name = "zaawansowane ulepszenie RCD: praca bez przerw"
	desc = "Zawiera ulepszenia, dzięki którym nikt nie przerwie budowy ani rozbiórki prowadzonej przez RCD."
	icon_state = "datadisk2"
	upgrade = RCD_UPGRADE_ANTI_INTERRUPT

/obj/item/rcd_upgrade/cooling
	name = "zaawansowane ulepszenie RCD: wzmocnione chłodzenie"
	desc = "Zawiera ulepszenia, dzięki którym RCD może prowadzić kilka budów naraz bez zwalniania."
	icon_state = "datadisk1"
	upgrade = RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN

/datum/design/rcd_upgrade/furnishing
	name = "Ulepszenie RCD: meble"
	desc = "Dodaje do RCD projekty krzeseł, stołków, stołów, stojaka i łóżka."
	id = "rcd_upgrade_furnishing"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 5000, /datum/material/glass = 2500, /datum/material/silver = 1500, /datum/material/titanium = 2000)
	build_path = /obj/item/rcd_upgrade/furnishing
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/design/rcd_upgrade/anti_interrupt
	name = "Ulepszenie RCD: praca bez przerw"
	desc = "Nikt nie przerwie budowy ani rozbiórki prowadzonej przez RCD."
	id = "rcd_upgrade_anti_interrupt"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 5000, /datum/material/glass = 2500, /datum/material/silver = 1500, /datum/material/titanium = 2000)
	build_path = /obj/item/rcd_upgrade/anti_interrupt
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/design/rcd_upgrade/cooling
	name = "Ulepszenie RCD: wzmocnione chłodzenie"
	desc = "RCD prowadzi kilka budów naraz bez zwalniania."
	id = "rcd_upgrade_cooling"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 4000, /datum/material/glass = 2000, /datum/material/silver = 1000)
	build_path = /obj/item/rcd_upgrade/cooling
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/techweb_node/rcd_upgrade/New()
	. = ..()
	design_ids += list("rcd_upgrade_furnishing", "rcd_upgrade_anti_interrupt", "rcd_upgrade_cooling")
