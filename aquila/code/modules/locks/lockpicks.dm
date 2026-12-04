// AQUILA - wytrychy i klucz do cel (minigra: lockpicking.dm, kraty: cell_bars.dm). Ikony własne (aquila/icons/obj/lockpicks.dmi).
// Skąd wytrychy: kontrabanda automatu YouTool, zhakowana tokarka (zwykły wytrych), uplink (zestaw wytrychów).
// Klucz do cel dostają Naczelnik i Żandarmi (w plecaku).

/obj/item/lockpick
	name = "wytrych"
	desc = "Wygięty drut z rączką. Ze śrubokrętem w drugiej ręce jako naprężaczem otwiera mechaniczne zamki: zamykane szafki i skrzynie, kajdanki i kraty celi. Na zamki mistrzowskie, jak w zbrojowni, jest za prosty."
	icon = 'aquila/icons/obj/lockpicks.dmi'
	icon_state = "lockpick"
	w_class = WEIGHT_CLASS_TINY
	custom_materials = list(/datum/material/iron = 200)
	/// Czy bierze zamki mistrzowskie
	var/master_locks = FALSE
	/// Czy potrzebuje śrubokręta w drugiej ręce (zestaw ma własny naprężacz)
	var/needs_wedge = TRUE
	/// Szansa (%), że pęknie po otwarciu zamka
	var/break_chance = 35

/obj/item/lockpick/professional
	name = "zestaw wytrychów"
	desc = "Skórzane etui z kompletem stalowych wytrychów i własnym naprężaczem. Bierze każdy mechaniczny zamek, także mistrzowski, i rzadko pęka."
	icon_state = "lockpick_pro"
	w_class = WEIGHT_CLASS_SMALL
	master_locks = TRUE
	needs_wedge = FALSE
	break_chance = 5

/obj/item/lockpick/pre_attack(atom/target, mob/living/user, params)
	if(!isliving(user) || isnull(target.lockpick_difficulty(user)))
		return ..()
	try_pick(user, target)
	return FALSE

/// Sprawdza narzędzia i klasę zamka, potem zaczyna minigrę. TRUE, gdy otwieranie ruszyło.
/obj/item/lockpick/proc/try_pick(mob/living/user, atom/target)
	if(GLOB.lockpicking_by_user[user])
		to_chat(user, span_warning("Już otwierasz zamek."))
		return FALSE
	if(GLOB.lockpicking_by_target[target])
		to_chat(user, span_warning("Ktoś już grzebie w tym zamku."))
		return FALSE
	var/difficulty = target.lockpick_difficulty(user)
	if(isnull(difficulty))
		return FALSE
	if(difficulty <= LOCKPICK_DIFFICULTY_MASTER && !master_locks)
		to_chat(user, span_warning("Ten zamek jest za dobry na zwykły wytrych. Potrzebny jest zestaw wytrychów."))
		return FALSE
	var/obj/item/wedge
	if(needs_wedge && target != user)
		wedge = user.get_inactive_held_item()
		if(wedge?.tool_behaviour != TOOL_SCREWDRIVER)
			to_chat(user, span_warning("Potrzebujesz naprężacza: trzymaj śrubokręt w drugiej ręce."))
			return FALSE
	var/datum/lockpicking/game = new(user, target, src, wedge, difficulty)
	game.start()
	return TRUE

/obj/item/cell_key
	name = "klucz do cel"
	desc = "Mosiężny klucz do krat cel w areszcie. Zamyka i otwiera kraty jednym przekręceniem. Wydawany Naczelnikowi i Żandarmom."
	icon = 'aquila/icons/obj/lockpicks.dmi'
	icon_state = "cell_key"
	w_class = WEIGHT_CLASS_TINY
	custom_materials = list(/datum/material/iron = 100)

/// Klucz do cel do plecaka (albo do ręki, gdy plecaka nie ma)
/proc/aq_give_cell_key(mob/living/carbon/human/owner)
	var/obj/item/cell_key/key = new(owner)
	if(!owner.equip_to_slot_if_possible(key, ITEM_SLOT_BACKPACK, disable_warning = TRUE) && !owner.put_in_hands(key))
		key.forceMove(owner.drop_location())

/datum/outfit/job/warden/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(!visualsOnly)
		aq_give_cell_key(H)

/datum/outfit/job/security/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(!visualsOnly)
		aq_give_cell_key(H)

/obj/machinery/vending/tool/Initialize(mapload)
	contraband[/obj/item/lockpick] = 2
	return ..()

/datum/design/aq_lockpick
	name = "Wytrych"
	id = "aq_lockpick"
	build_type = AUTOLATHE
	materials = list(/datum/material/iron = 200)
	build_path = /obj/item/lockpick
	category = list("hacked", "Tools")

/datum/uplink_item/stealthy_tools/lockpick_set
	name = "Zestaw wytrychów"
	desc = "Komplet stalowych wytrychów z naprężaczem w etui. Otwiera mechaniczne zamki szafek, skrzyń (także w zbrojowni), kajdanek i krat celi przez minigrę z zamkiem. Nie potrzebuje śrubokręta i rzadko pęka."
	item = /obj/item/lockpick/professional
	cost = 2
