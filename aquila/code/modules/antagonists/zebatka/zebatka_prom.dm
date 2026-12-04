// AQUILA - mosiężny prom Kultu Zębatki (mapa: aquila/_maps/shuttles/arrival/arrival_zebatka.dmm, z clockie_3x3.dmm).
// Statek przylotu (antag_arrival.dm) z ośmioma komorami wokół kryształu. Kryształ zasila prom (obszar nie potrzebuje
// prądu) i daje paliwo bez końca. Prom nie ląduje przy kadłubie: wleciawszy w okręt graczy, przyczepia się do niego
// niewidocznie (wnętrze zostaje na parkingu w rezerwacji), a słudzy przenoszą się na pokład konsolą obserwacyjną.

/datum/map_template/shuttle/antag_arrival/zebatka
	name = "mosiężny prom"
	suffix = "zebatka"
	arrival_map = 'aquila/_maps/shuttles/arrival/arrival_zebatka.dmm'
	craft_name = "mosiężny prom"
	craft_faction = ZEBATKA_FRAKCJA
	arrival_has_exit = FALSE

/area/shuttle/sabre/arrival/zebatka
	name = "mosiężny prom"
	requires_power = FALSE
	lighting_colour_tube = "#f2c14e"
	lighting_colour_bulb = "#e8a93a"
	clockwork_warp_allowed = FALSE
	clockwork_warp_fail = "To jest wasz prom: przeniesienie działa tylko na okręt."

/obj/docking_port/mobile/sabre/arrival/zebatka
	name = "mosiężny prom"
	area_type = /area/shuttle/sabre/arrival/zebatka
	craft_type = /obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka
	name = "mosiężny prom"
	desc = "Mała mosiężna jednostka. Między płytami kadłuba przeświecają zębatki."
	icon = 'aquila/icons/overmap/zebatka/prom.dmi'
	icon_state = "prom"
	overmap_native_sprite = TRUE
	faction = ZEBATKA_FRAKCJA
	bound_width = 32
	bound_height = 32
	/// Prom wisi niewidocznie na okręcie graczy
	var/zebatka_przyczepiony = FALSE
	/// Prom czeka w nadprzestrzeni, aż okręt graczy skończy skok (zebatka_pokaz ponawia się sam)
	var/zebatka_czeka = FALSE

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/Destroy()
	var/datum/zebatka/Z = GLOB.zebatka
	if(Z?.prom == src)
		Z.prom_zniszczony()
	return ..()

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/antag_arrival_message(obj/structure/overmap/target)
	return span_brass("[src] wychodzi z nadprzestrzeni w układzie [target.current_system], niedaleko [target]. Usiądź przy stanowisku pilota i wleć w okręt: prom przyczepi się do kadłuba.")

// Kryształ daje paliwo bez końca
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/get_fuel()
	return get_max_fuel()

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/use_fuel(force = FALSE)
	return TRUE

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/set_fuel(amount)
	return amount

/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/empty_fuel_tank()
	return

/// Wlot w okręt graczy przyczepia prom; przy innych celach prom nie ląduje
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/docking_act(obj/structure/overmap/OM)
	var/datum/zebatka/Z = GLOB.zebatka
	if(!Z || Z.prom != src || OM != SSstar_system.find_main_overmap())
		return FALSE
	return Z.przyczep(OM)

/// Chowa prom (wnętrze zostaje na parkingu): znika z overmapy i z układu
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/proc/zebatka_ukryj()
	if(pilot)
		stop_piloting(pilot)
	if(gunner)
		stop_piloting(gunner)
	zebatka_przyczepiony = TRUE
	velocity._set(0, 0)
	angular_velocity = 0
	user_thrust_dir = 0
	brakes = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	invisibility = INVISIBILITY_ABSTRACT
	resistance_flags |= INDESTRUCTIBLE
	if(current_system)
		current_system.remove_ship(src, null, FALSE)
		current_system = null
	moveToNullspace()

/// Wypuszcza prom przy okręcie graczy
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/proc/zebatka_pokaz(obj/structure/overmap/main)
	zebatka_przyczepiony = FALSE
	density = initial(density)
	mouse_opacity = initial(mouse_opacity)
	invisibility = initial(invisibility)
	resistance_flags = initial(resistance_flags)
	if(!main?.current_system || !main.z)
		// Okręt jest w skoku FTL: prom wyjdzie przy nim, gdy okręt wróci do układu (inaczej utknąłby w nullspace)
		zebatka_czeka = !QDELETED(main)
		if(zebatka_czeka)
			addtimer(CALLBACK(src, PROC_REF(zebatka_pokaz), main), 10 SECONDS)
		return
	zebatka_czeka = FALSE
	var/turf/spot = locate(clamp(main.x + rand(-15, 15), 20, world.maxx - 20), clamp(main.y + rand(-15, 15), 20, world.maxy - 20), main.z)
	main.current_system.add_ship(src, spot)
	if(spot)
		forceMove(spot)

/// Pościg: prom skacze z obecnego układu do układu okrętu graczy
/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/proc/zebatka_skocz_do(obj/structure/overmap/main)
	if(pilot)
		stop_piloting(pilot)
	if(gunner)
		stop_piloting(gunner)
	velocity._set(0, 0)
	angular_velocity = 0
	user_thrust_dir = 0
	if(current_system)
		current_system.remove_ship(src, null, FALSE)
		current_system = null
	moveToNullspace()
	zebatka_pokaz(main)

/// Ster promu: przyczepiony prom można odczepić ręcznie, w Arce ster nie działa
/obj/machinery/computer/ship/helm/console/dropship/sabre/arrival/zebatka
	name = "stanowisko pilota promu"

/obj/machinery/computer/ship/helm/console/dropship/sabre/arrival/zebatka/attack_hand(mob/living/user)
	var/datum/zebatka/Z = GLOB.zebatka
	if(Z && isliving(user))
		if(Z.faza >= ZEBATKA_FAZA_ODLICZANIE)
			to_chat(user, span_brass("Prom leci sam, prowadzony przez kompas. Ster nie odpowiada."))
			return TRUE
		if(Z.faza == ZEBATKA_FAZA_ABORDAZ)
			if(tgui_alert(user, "Prom jest przyczepiony do okrętu. Odczepić go?", name, list("Odczep", "Anuluj")) == "Odczep" && Z.faza == ZEBATKA_FAZA_ABORDAZ && user.Adjacent(src))
				Z.odczep("[user.real_name] odczepia prom od kadłuba.")
			return TRUE
	return ..()

/// Kryształ w środku promu (ozdoba: zasila prom i świeci)
/obj/structure/zebatka_krysztal
	name = "kryształ promu"
	desc = "Ogromny błękitny kryształ zawieszony w próżni między komorami. Pulsuje w rytm tykania."
	icon = 'icons/obj/telescience.dmi'
	icon_state = "bluespace_crystal"
	anchored = TRUE
	density = FALSE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF
	light_range = 6
	light_power = 1.5
	light_color = "#4a6cff"
	layer = ABOVE_OBJ_LAYER

/obj/structure/zebatka_krysztal/Initialize(mapload)
	. = ..()
	transform = matrix() * 4

// ==================== Przenoszenie między promem a okrętem ====================

/// Czy słudzy mogą się teraz przenosić między promem a okrętem (poza trybem Zębatki zawsze)
/proc/zebatka_warp_dostepny()
	var/datum/zebatka/Z = GLOB.zebatka
	if(!Z)
		return TRUE
	return Z.faza == ZEBATKA_FAZA_ABORDAZ

/obj/machinery/computer/camera_advanced/ratvar/can_use(mob/living/user)
	. = ..()
	if(!.)
		return
	if(!zebatka_warp_dostepny())
		to_chat(user, span_brass("Prom nie jest przyczepiony do okrętu. Konsola nie sięga pokładu."))
		return FALSE

/datum/clockcult/scripture/abscond
	desc = "Zabiera ciebie i każdego, kogo ciągniesz, z powrotem na prom."
	tip = "Przenosi ciebie i każdego, kogo ciągniesz, na prom. Działa, gdy prom jest przyczepiony do okrętu."

/datum/clockcult/scripture/abscond/check_special_requirements(mob/user)
	. = ..()
	if(!.)
		return
	if(!zebatka_warp_dostepny() && !zebatka_na_promie(invoker))
		to_chat(invoker, span_brass("Prom nie jest przyczepiony do okrętu: nie ma dokąd uciec."))
		return FALSE
	if(!length(GLOB.servant_spawns))
		to_chat(invoker, span_brass("Nie czujesz promu."))
		return FALSE
