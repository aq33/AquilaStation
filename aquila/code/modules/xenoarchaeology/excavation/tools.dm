// AQUILA - wykopaliska (nauka, PR B, XA2): narzędzia do skuwania dziwnych skał i głazów.
// Na wzór Nova Sector (modular_nova/modules/xenoarch/code/modules/research/xenoarch/xenoarch_tool.dm, AGPLv3).
// Sprite'y: Nova Sector modular_nova/modules/xenoarch/icons/xenoarch_items.dmi (CC-BY-SA 3.0) i Baystation12
// icons/obj/tools/xenoarcheology_scanner.dmi (CC-BY-SA 3.0), skopiowane do aquila/icons/obj/excavation/tools.dmi.
// Zmiany względem Novy: jeden regulowany młotek (1–15 cm) zamiast siedmiu, bez umiejętności archeologii (nie mamy
// systemu umiejętności), skaner i taśma działają też na głazach. Narzędzia celowo nie mają TOOL_MINING: skała
// z TOOL_MINING sama kopałaby całą ścianę przy wejściu w nią (Bumped).

/obj/item/excavation_tool
	name = "narzędzie wykopaliskowe"
	desc = "Narzędzie do pracy z dziwnymi skałami."
	icon = 'aquila/icons/obj/excavation/tools.dmi'
	icon_state = "tape"
	w_class = WEIGHT_CLASS_SMALL
	custom_materials = list(/datum/material/iron = 200, /datum/material/glass = 100)
	/// Czy przerwanie pracy rysuje skałę
	var/damages_on_interrupt = TRUE

/// Ile trwa jedno użycie na wykopie (mnożone przez toolspeed)
/obj/item/excavation_tool/proc/get_work_time(datum/component/excavatable/excavation)
	return 2 SECONDS

/// Skutek użycia na wykopie, po udanym do_after
/obj/item/excavation_tool/proc/excavate(datum/component/excavatable/excavation, mob/user)
	return

// ---------------------------------------------------------------- młotek

/obj/item/excavation_tool/hammer
	name = "młotek wykopaliskowy"
	desc = "Precyzyjny młotek z ogranicznikiem głębokości. Skuwa dziwną skałę o ustawioną liczbę centymetrów: im głębiej naraz, tym dłużej trwa uderzenie."
	icon_state = "adv_hammer"
	force = 6
	throwforce = 6
	attack_verb = list("uderza", "stuka")
	hitsound = 'sound/weapons/smash.ogg'
	usesound = 'sound/effects/picaxe1.ogg'
	/// Ile cm skuwa jedno uderzenie
	var/dig_amount = 5
	var/min_dig = 1
	var/max_dig = 15
	/// Czas na każdy centymetr
	var/time_per_cm = 0.4 SECONDS

/obj/item/excavation_tool/hammer/examine(mob/user)
	. = ..()
	. += span_notice("Ustawiona głębokość uderzenia: [dig_amount] cm. Użyj w ręce, żeby ją zmienić ([min_dig]–[max_dig] cm).")

/obj/item/excavation_tool/hammer/attack_self(mob/user)
	var/choice = tgui_input_number(user, "Ile centymetrów ma skuwać jedno uderzenie?", "Młotek wykopaliskowy", dig_amount, max_dig, min_dig)
	if(isnull(choice) || QDELETED(src) || !user.is_holding(src))
		return
	dig_amount = clamp(round(choice), min_dig, max_dig)
	balloon_alert(user, "[dig_amount] cm")

/obj/item/excavation_tool/hammer/get_work_time(datum/component/excavatable/excavation)
	return max(0.5 SECONDS, dig_amount * time_per_cm)

/obj/item/excavation_tool/hammer/excavate(datum/component/excavatable/excavation, mob/user)
	playsound(excavation.parent, usesound, 40, TRUE)
	if(excavation.dig(dig_amount, user) == EXCAVATION_RESULT_DUG)
		to_chat(user, span_notice("Skuwasz [dig_amount] cm skały."))

/obj/item/excavation_tool/hammer/advanced
	name = "zaawansowany młotek wykopaliskowy"
	desc = "Młotek wykopaliskowy z napędem udarowym. Skuwa do 30 cm naraz i dwa razy szybciej niż zwykły."
	max_dig = 30
	time_per_cm = 0.2 SECONDS
	custom_materials = list(/datum/material/iron = 400, /datum/material/glass = 100, /datum/material/uranium = 400, /datum/material/gold = 200)

// ---------------------------------------------------------------- pędzel

/obj/item/excavation_tool/brush
	name = "pędzel wykopaliskowy"
	desc = "Miękki pędzel do odsłaniania znalezisk. Każde pociągnięcie oczyszcza 1 cm, a na głębokości znaleziska odsłania je w całości."
	icon_state = "brush"
	damages_on_interrupt = FALSE
	var/work_time = 2 SECONDS

/obj/item/excavation_tool/brush/get_work_time(datum/component/excavatable/excavation)
	return work_time

/obj/item/excavation_tool/brush/excavate(datum/component/excavatable/excavation, mob/user)
	var/was_depth = excavation.dug_depth
	var/result = excavation.brush(user)
	if(result == EXCAVATION_RESULT_DUG)
		to_chat(user, span_notice("Oczyszczasz kolejny centymetr ([was_depth + 1] cm)."))

/obj/item/excavation_tool/brush/advanced
	name = "zaawansowany pędzel wykopaliskowy"
	desc = "Pędzel z drgającym włosiem. Działa cztery razy szybciej niż zwykły."
	icon_state = "adv_brush"
	work_time = 0.5 SECONDS
	custom_materials = list(/datum/material/iron = 200, /datum/material/glass = 100, /datum/material/uranium = 400, /datum/material/gold = 200)

// ---------------------------------------------------------------- taśma

/obj/item/excavation_tool/measuring_tape
	name = "taśma miernicza"
	desc = "Holograficzna taśma do mierzenia, ile skuto z dziwnej skały albo głazu. Przypięta zostaje i pokazuje głębokość przy oględzinach."
	icon_state = "tape"
	damages_on_interrupt = FALSE

/obj/item/excavation_tool/measuring_tape/get_work_time(datum/component/excavatable/excavation)
	return excavation.measured ? 0 : 2 SECONDS

/obj/item/excavation_tool/measuring_tape/excavate(datum/component/excavatable/excavation, mob/user)
	excavation.measured = TRUE
	to_chat(user, span_notice("Taśma pokazuje: skuto [excavation.dug_depth] cm."))

// ---------------------------------------------------------------- skaner głębokości

/obj/item/excavation_tool/depth_scanner
	name = "skaner głębokości"
	desc = "Ręczny skaner wykopaliskowy. Na dziwnej skale albo głazie podaje przedział głębokości, w którym leży znalezisko."
	icon_state = "depth"
	damages_on_interrupt = FALSE
	var/scan_time = 2 SECONDS
	/// Podaje dokładną głębokość, a nie tylko przedział
	var/advanced = FALSE

/obj/item/excavation_tool/depth_scanner/get_work_time(datum/component/excavatable/excavation)
	if(excavation.adv_scanned || (excavation.scanned && !advanced))
		return 0
	return scan_time

/obj/item/excavation_tool/depth_scanner/excavate(datum/component/excavatable/excavation, mob/user)
	excavation.scanned = TRUE
	if(advanced)
		excavation.adv_scanned = TRUE
		excavation.measured = TRUE
		to_chat(user, span_notice("Skan: znalezisko na głębokości [excavation.item_depth] cm, skuto już [excavation.dug_depth] cm."))
	else
		to_chat(user, span_notice("Skan: znalezisko między [excavation.max_depth - excavation.safe_depth] a [excavation.max_depth] cm."))
	playsound(src, 'sound/machines/twobeep.ogg', 30, TRUE)

/obj/item/excavation_tool/depth_scanner/advanced
	name = "zaawansowany skaner głębokości"
	desc = "Skaner wykopaliskowy z rezonatorem. Podaje dokładną głębokość znaleziska i to, ile już skuto."
	icon_state = "adv_scanner"
	scan_time = 1 SECONDS
	advanced = TRUE
	custom_materials = list(/datum/material/iron = 200, /datum/material/glass = 200, /datum/material/uranium = 400, /datum/material/gold = 200)
