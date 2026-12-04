// AQUILA - wykopaliska (nauka, PR B, XA7): szkielety na wystawę i sprzedaż znalezisk.
// Na wzór Baystation12 code/modules/xenoarcheology/finds/fossils.dm (/obj/skeleton, AGPLv3): czaszkę stawia się
// na ziemi, dokłada kości, a gotowy szkielet dostaje tabliczkę z opisem. Sprite'y uskel/skel z Baya (CC-BY-SA 3.0).

/obj/item/excavation_fossil/skull/attack_self(mob/user)
	var/turf/T = get_turf(user)
	if(!isturf(T) || T.density || (locate(/obj/structure/excavation_skeleton) in T))
		balloon_alert(user, "brak miejsca")
		return
	if(!do_after(user, 2 SECONDS, target = T))
		return
	// Stan po czekaniu: ta sama czaszka nie może postawić dwóch szkieletów
	if(QDELETED(src) || !user.is_holding(src) || (locate(/obj/structure/excavation_skeleton) in T))
		return
	var/obj/structure/excavation_skeleton/skeleton = new(T, src)
	user.visible_message(span_notice("[user] stawia [src] na ziemi i zaczyna składać szkielet."), span_notice("Stawiasz [src] i zaczynasz składać szkielet. Dokładaj skamieniałe kości."))
	qdel(src)
	return skeleton

/// Szkielet na wystawę: czaszka i kości złożone w całość
/obj/structure/excavation_skeleton
	name = "niekompletny szkielet"
	desc = "Częściowo złożony szkielet dawno wymarłego stworzenia. Brakuje mu jeszcze kości."
	icon = 'aquila/icons/obj/excavation/finds.dmi'
	icon_state = "uskel"
	density = TRUE
	anchored = FALSE
	max_integrity = 100
	/// Gatunek z czaszki
	var/species
	/// Ile kości dołożono
	var/bones = 0
	/// Ile kości potrzeba do całości
	var/bones_needed = 3
	/// Tekst tabliczki
	var/plaque
	/// Wartość szkieletu na sprzedaż
	var/total_value = 0

/obj/structure/excavation_skeleton/Initialize(mapload, obj/item/excavation_fossil/skull/skull)
	. = ..()
	bones_needed = rand(3, 5)
	if(skull)
		species = skull.species
		total_value = skull.fossil_value
	item_price = total_value

/obj/structure/excavation_skeleton/proc/is_complete()
	return bones >= bones_needed

/obj/structure/excavation_skeleton/examine(mob/user)
	. = ..()
	var/species_name = prehistoric_species_name(species)
	if(species_name)
		. += span_notice("To szkielet gatunku: [species_name].")
	if(!is_complete())
		. += span_notice("Brakuje jeszcze [bones_needed - bones] kości.")
	else if(plaque)
		. += span_notice("Na tabliczce napisano: „[plaque]”.")
	else
		. += span_notice("Długopisem można dopisać tabliczkę z opisem.")

/obj/structure/excavation_skeleton/attackby(obj/item/I, mob/living/user, params)
	if(user.combat_mode)
		return ..()
	if(istype(I, /obj/item/excavation_fossil/bone))
		if(is_complete())
			balloon_alert(user, "szkielet jest kompletny")
			return
		var/obj/item/excavation_fossil/bone/bone = I
		if(!do_after(user, 2 SECONDS, target = src))
			return
		// Stan po czekaniu: ta sama kość nie może się liczyć dwa razy
		if(QDELETED(bone) || !user.is_holding(bone) || is_complete())
			return
		add_bone(bone)
		if(is_complete())
			user.visible_message(span_notice("[user] kończy składać szkielet."), span_notice("Szkielet jest kompletny."))
		else
			balloon_alert(user, "brakuje: [bones_needed - bones]")
		return
	if(istype(I, /obj/item/pen) && is_complete())
		var/text = tgui_input_text(user, "Co napisać na tabliczce?", "Tabliczka", plaque, 80)
		if(!text || !user.canUseTopic(src, BE_CLOSE))
			return
		plaque = text
		balloon_alert(user, "tabliczka gotowa")
		return
	if(I.tool_behaviour == TOOL_WRENCH)
		if(!I.use_tool(src, user, 2 SECONDS, volume = 50))
			return
		anchored = !anchored
		balloon_alert(user, anchored ? "przymocowano" : "odczepiono")
		return
	return ..()

/// Dokłada kość do szkieletu
/obj/structure/excavation_skeleton/proc/add_bone(obj/item/excavation_fossil/bone/bone)
	bones++
	total_value += bone.fossil_value
	qdel(bone)
	if(is_complete())
		var/species_name = prehistoric_species_name(species)
		name = species_name ? "szkielet: [species_name]" : "szkielet"
		desc = "Kompletny szkielet dawno wymarłego stworzenia. Ozdoba każdego muzeum."
		icon_state = "skel"
		// Kompletny szkielet jest wart więcej niż suma kości
		item_price = round(total_value * 1.5)
	else
		item_price = total_value

// ---------------------------------------------------------------- sprzedaż

/// Skamieliny, szkielety i duże artefakty sprzedaje się za ich wartość (D15: skamielina 200–600 kr)
/datum/export/excavation
	unit_name = "znalezisko z wykopalisk"
	export_types = list(
		/obj/item/excavation_fossil,
		/obj/structure/excavation_skeleton,
		/obj/structure/excavation_artifact,
		/obj/machinery/power/excavation_power_crystal,
	)

/datum/export/excavation/get_cost(obj/O, allowed_categories = NONE, apply_elastic = TRUE)
	cost = O.item_price
	// Wycena bez elastyczności (piraci) liczy z init_cost
	init_cost = cost
	return ..()
