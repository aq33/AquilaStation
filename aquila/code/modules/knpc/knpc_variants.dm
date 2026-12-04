// Warianty frakcji Syndykatu dla KNPC. Syndykat to koalicja korporacji, więc okręt Syndykatu losuje przy wczytaniu wnętrza
// jedną z nich, a cała jego załoga KNPC dostaje jej pancerz i dodatki. Broń zostaje z roli (szturmowiec, saper itd.),
// bo AI umie tylko broń palną z magazynkiem albo pompką. Abordaż na nasz okręt losuje wariant raz na kapsułę desantową.
// Wagi są jedne dla całej galaktyki; mapa FTL może je kiedyś ustawiać według regionu.

GLOBAL_LIST_INIT(aq_knpc_variants, aq_init_knpc_variants())

/proc/aq_init_knpc_variants()
	. = list()
	for(var/variant_type in subtypesof(/datum/knpc_variant))
		.[variant_type] = new variant_type

/// Losuje wariant według wag
/proc/aq_pick_knpc_variant()
	var/list/weighted = list()
	for(var/variant_type in GLOB.aq_knpc_variants)
		var/datum/knpc_variant/variant = GLOB.aq_knpc_variants[variant_type]
		weighted[variant] = variant.weight
	return pickweight(weighted)

/// Nadaje wariant wszystkim KNPC Syndykatu stojącym na podanych polach
/proc/aq_apply_knpc_variant_to_turfs(list/turfs, datum/knpc_variant/variant)
	for(var/turf/T as anything in turfs)
		for(var/mob/living/carbon/human/ai_boarder/syndicate/knpc in T)
			knpc.apply_knpc_variant(variant)

/datum/knpc_variant
	var/name
	var/weight = 0
	/// Skafander zamiast tego z roli; hardsuit od razu zakłada swój hełm
	var/suit
	/// Hełm do zwykłego skafandra (przy hardsuicie pomijany)
	var/head
	/// Dodatki do plecaka: typ => liczba
	var/list/extra_gear
	/// Implanty wszczepiane przy nadaniu wariantu
	var/list/implants
	/// Zapasowe magazynki do głównej broni
	var/extra_magazines = 0

/// Klasyczny Syndykat: stroje z ról bez zmian
/datum/knpc_variant/classic
	name = "Syndykat"
	weight = 55

/// Korporacja technologiczna: hardsuit Cybersun (dobra ochrona przed kulami i wybuchami) i implant adrenaliny
/datum/knpc_variant/cybersun
	name = "Cybersun Industries"
	weight = 15
	suit = /obj/item/clothing/suit/space/hardsuit/cybersun
	implants = list(/obj/item/implant/adrenalin)

/// Najemnicy: krwistoczerwony hardsuit, więcej granatów i amunicji
/datum/knpc_variant/gorlex
	name = "Maruderzy Gorlex"
	weight = 15
	suit = /obj/item/clothing/suit/space/hardsuit/syndi
	extra_gear = list(/obj/item/grenade/frag = 1)
	extra_magazines = 1

/// Koncern farmaceutyczny: zielone skafandry i dwa medipeny więcej, których AI używa przy ranach
/datum/knpc_variant/interdyne
	name = "Interdyne Pharmaceutics"
	weight = 15
	suit = /obj/item/clothing/suit/space/syndicate/green
	head = /obj/item/clothing/head/helmet/space/syndicate/green
	extra_gear = list(/obj/item/reagent_containers/hypospray/medipen/survival = 2)

// ---------------------------------------------------------------- KNPC

/mob/living/carbon/human/ai_boarder/syndicate
	/// Wariant frakcji nadany przez okręt albo kapsułę desantową (null: klasyczny strój z roli)
	var/datum/knpc_variant/knpc_variant

// Kapsuła desantowa Syndykatu: wszyscy w jednej kapsule z tej samej korporacji
/mob/living/carbon/human/ai_boarder/syndicate/Initialize(mapload)
	. = ..()
	var/obj/structure/closet/supplypod/pod = loc
	if(istype(pod))
		pod.aq_knpc_variant ||= aq_pick_knpc_variant()
		apply_knpc_variant(pod.aq_knpc_variant)

/// Zakłada pancerz wariantu i dokłada jego dodatki. Wariant nadaje się raz.
/mob/living/carbon/human/ai_boarder/syndicate/proc/apply_knpc_variant(datum/knpc_variant/variant)
	if(!variant || knpc_variant || QDELETED(src) || stat == DEAD)
		return FALSE
	knpc_variant = variant
	if(variant.suit)
		aq_knpc_swap_suit(variant.suit, variant.head)
	for(var/gear_type in variant.extra_gear)
		for(var/i in 1 to variant.extra_gear[gear_type])
			aq_knpc_stash(gear_type)
	if(variant.extra_magazines)
		var/obj/item/gun/ballistic/gun = aq_knpc_main_gun()
		if(gun?.mag_type)
			for(var/i in 1 to variant.extra_magazines)
				aq_knpc_stash(gun.mag_type)
	for(var/implant_type in variant.implants)
		var/obj/item/implant/implant = new implant_type
		if(!implant.implant(src, null, TRUE))
			qdel(implant)
	return TRUE

/// Podmienia skafander i hełm, zostawiając butlę w schowku skafandra i włączone oddychanie z niej
/mob/living/carbon/human/ai_boarder/proc/aq_knpc_swap_suit(suit_type, head_type)
	var/obj/item/stored = s_store
	var/was_internal = stored && internal == stored
	if(stored)
		temporarilyRemoveItemFromInventory(stored, TRUE)
	if(wear_suit)
		qdel(wear_suit)
	if(head)
		qdel(head)
	var/obj/item/clothing/suit/new_suit = new suit_type(src)
	if(!equip_to_slot_if_possible(new_suit, ITEM_SLOT_OCLOTHING, disable_warning = TRUE))
		qdel(new_suit)
		new_suit = null
	var/obj/item/clothing/suit/space/hardsuit/hardsuit = new_suit
	if(istype(hardsuit))
		hardsuit.ToggleHelmet()
	else if(head_type)
		equip_to_slot_or_del(new head_type(src), ITEM_SLOT_HEAD)
	if(stored && !equip_to_slot_if_possible(stored, ITEM_SLOT_SUITSTORE, disable_warning = TRUE) && !aq_knpc_stash_item(stored))
		qdel(stored)
		stored = null
	if(was_internal && stored)
		internal = stored
		update_internals_hud_icon(1)

/// Gotowy przedmiot do plecaka, a bez plecaka do wolnej kieszeni
/mob/living/carbon/human/ai_boarder/proc/aq_knpc_stash_item(obj/item/thing)
	if(back && SEND_SIGNAL(back, COMSIG_TRY_STORAGE_INSERT, thing, src, TRUE))
		return TRUE
	return equip_to_slot_if_possible(thing, ITEM_SLOT_LPOCKET, disable_warning = TRUE) || equip_to_slot_if_possible(thing, ITEM_SLOT_RPOCKET, disable_warning = TRUE)

// ---------------------------------------------------------------- okręt i kapsuła

/obj/structure/overmap
	/// Wariant frakcji załogi KNPC na wnętrzu (tylko okręty Syndykatu)
	var/datum/knpc_variant/aq_knpc_variant

/obj/structure/closet/supplypod
	/// Wariant frakcji KNPC w tej kapsule desantowej
	var/datum/knpc_variant/aq_knpc_variant

/obj/structure/overmap/post_load_interior()
	. = ..()
	if(faction != "syndicate")
		return
	var/list/turfs
	if(roomReservation)
		turfs = roomReservation.reserved_turfs
	else if(boarding_interior && boarding_reservation_z)
		turfs = boarding_interior.get_affected_turfs(locate(1, 1, boarding_reservation_z), FALSE)
	if(!length(turfs))
		return
	aq_knpc_variant ||= aq_pick_knpc_variant()
	aq_apply_knpc_variant_to_turfs(turfs, aq_knpc_variant)
