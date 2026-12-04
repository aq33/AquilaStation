// AQUILA - Kult Zębatki na NSV: obrona Arki na overmapie.
// Po naładowaniu kompasu prom odlatuje do pustego układu, a tam pojawia się Arka (z promem w środku). Bronią jej
// skarabeusze (słabe, budują wartowników i zębatki za zasób odnawiany z zębatek w APC okrętu graczy) i maruderzy
// (wolna włócznia przebijająca kadłub jak nieruchomy pręt, trzy pociski). Wszystkie jednostki pilotują słudzy
// z konsol w bocznych komorach promu.

/// Wszystkie jednostki kultu na overmapie (Arka, skarabeusze, maruderzy, wartownicy, zębatki)
GLOBAL_LIST_EMPTY(zebatka_jednostki)

/obj/structure/overmap/zebatka
	name = "mosiężna jednostka"
	desc = "Mosiężna konstrukcja kultu Zębatki."
	icon = 'aquila/icons/overmap/zebatka/zebatka.dmi'
	icon_state = "zebatka"
	faction = ZEBATKA_FRAKCJA
	overmap_deletion_traits = DAMAGE_ALWAYS_DELETES
	armor = list("overmap_light" = 30, "overmap_medium" = 10, "overmap_heavy" = 0)
	light_shots_left = 0
	shots_left = 0

/obj/structure/overmap/zebatka/Initialize(mapload)
	. = ..()
	GLOB.zebatka_jednostki += src

/obj/structure/overmap/zebatka/Destroy()
	GLOB.zebatka_jednostki -= src
	return ..()

/// Pociski kultu przelatują przez własne jednostki (zębatki osłaniają tylko przed wrogiem)
/obj/structure/overmap/zebatka/bullet_act(obj/item/projectile/P)
	if(P.faction == ZEBATKA_FRAKCJA)
		return BULLET_ACT_FORCE_PIERCE
	var/obj/structure/overmap/shooter = P.overmap_firer
	var/datum/zebatka/Z = GLOB.zebatka
	if(Z && istype(shooter) && shooter.faction != ZEBATKA_FRAKCJA && (shooter.role == MAIN_OVERMAP || !shooter.ai_controlled))
		Z.arka_atakowana = TRUE
	return ..()

/// Jednostka rozsypuje się (po zniszczeniu Arki)
/obj/structure/overmap/zebatka/proc/zebatka_rozpad()
	if(QDELETED(src))
		return
	if(z)
		new /obj/effect/temp_visual/fading_overmap(get_turf(src), name, icon, icon_state)
	qdel(src)

/// Stawia jednostkę kultu w układzie przy danym polu
/proc/zebatka_postaw_jednostke(type, datum/star_system/system, turf/spot)
	if(!system || !spot)
		return null
	var/obj/structure/overmap/zebatka/J = new type()
	system.add_ship(J, spot)
	J.forceMove(spot)
	return J

// ==================== Arka ====================

/obj/structure/overmap/zebatka/arka
	name = "Arka Ratvara"
	desc = "Ogromna mosiężna konstrukcja, w której sercu tyka prom kultu. Gdy wybije jej godzina, przebudzi się fragment Ratvara."
	icon = 'aquila/icons/overmap/zebatka/arka.dmi'
	icon_state = "arka"
	overmap_native_sprite = TRUE
	mass = MASS_IMMOBILE
	brakes = TRUE
	obj_integrity = 1200
	max_integrity = 1200
	bound_width = 96
	bound_height = 96
	essential = TRUE
	armor = list("overmap_light" = 60, "overmap_medium" = 30, "overmap_heavy" = 0)

/obj/structure/overmap/zebatka/arka/Initialize(mapload)
	. = ..()
	overmap_flags |= OVERMAP_FLAG_ZLEVEL_CARRIER

/obj/structure/overmap/zebatka/arka/Destroy()
	var/datum/zebatka/Z = GLOB.zebatka
	if(Z?.arka == src)
		Z.arka = null
		Z.arka_zniszczona()
	return ..()

/obj/structure/overmap/zebatka/arka/can_move()
	return FALSE

/// Arka trzyma układ załadowany (nie ma napędu FTL, więc poziom bierze sama)
/obj/structure/overmap/zebatka/arka/get_reserved_z()
	if(reserved_z)
		return reserved_z
	if(length(free_treadmills))
		reserved_z = pick_n_take(free_treadmills)
	else
		var/datum/space_level/new_level = SSmapping.add_new_initialized_overmap_zlevel()
		reserved_z = new_level.z_value
	return reserved_z

/obj/structure/overmap/zebatka/arka/spec_pre_system_unload()
	return TRUE

/// Wypuszcza obrońców wokół Arki
/obj/structure/overmap/zebatka/arka/proc/zebatka_rozstaw_obrone()
	if(!current_system || !z)
		return
	for(var/i in 1 to 4)
		zebatka_postaw_jednostke(/obj/structure/overmap/zebatka/skarabeusz, current_system, zebatka_pole_obok(src, 4, 8))
		zebatka_postaw_jednostke(/obj/structure/overmap/zebatka/maruder, current_system, zebatka_pole_obok(src, 6, 12))

/// Losowe pole w danej odległości od obiektu (w granicach mapy)
/proc/zebatka_pole_obok(atom/A, min_dist, max_dist)
	var/turf/center = get_turf(A)
	if(!center)
		return null
	var/kat = rand(0, 359)
	var/dist = rand(min_dist, max_dist)
	return locate(clamp(round(center.x + cos(kat) * dist), 10, world.maxx - 10), clamp(round(center.y + sin(kat) * dist), 10, world.maxy - 10), center.z)

// ==================== Skarabeusz ====================

/obj/structure/overmap/zebatka/skarabeusz
	name = "skarabeusz"
	desc = "Mały mosiężny budowniczy. Stawia wartowników i zębatki, ale sam niewiele wytrzyma."
	icon = 'aquila/icons/overmap/zebatka/skarabeusz.dmi'
	icon_state = "skarabeusz"
	overmap_native_sprite = TRUE
	mass = MASS_TINY
	obj_integrity = 300
	max_integrity = 300
	bound_width = 32
	bound_height = 32
	armor = list("overmap_light" = 10, "overmap_medium" = 0, "overmap_heavy" = 0)
	var/list/datum/action/zebatka_skarabeusz/zebatka_akcje

/obj/structure/overmap/zebatka/skarabeusz/Initialize(mapload)
	. = ..()
	zebatka_akcje = list(new /datum/action/zebatka_skarabeusz/wartownik(src), new /datum/action/zebatka_skarabeusz/zebatka(src), new /datum/action/zebatka_skarabeusz/przestaw(src))

/obj/structure/overmap/zebatka/skarabeusz/Destroy()
	QDEL_LIST(zebatka_akcje)
	return ..()

/obj/structure/overmap/zebatka/skarabeusz/start_piloting(mob/living/carbon/user, position)
	. = ..()
	if(!. || !(position & OVERMAP_USER_ROLE_PILOT))
		return
	for(var/datum/action/A as anything in zebatka_akcje)
		A.Grant(user)
	var/datum/zebatka/Z = GLOB.zebatka
	to_chat(user, span_brass("Sterujesz skarabeuszem. Zasób: [round(Z?.zasob)]. Wartownik kosztuje [ZEBATKA_KOSZT_WARTOWNIKA], zębatka [ZEBATKA_KOSZT_ZEBATKI]."))

/obj/structure/overmap/zebatka/skarabeusz/stop_piloting(mob/living/M)
	for(var/datum/action/A as anything in zebatka_akcje)
		A.Remove(M)
	return ..()

/// Przyciski budowy skarabeusza (zasób jest wspólny, w GLOB.zebatka)
/datum/action/zebatka_skarabeusz
	name = "budowa"
	icon_icon = 'icons/mob/actions/actions_clockcult.dmi'
	button_icon_state = "Replicant"
	background_icon_state = "bg_clock"
	check_flags = AB_CHECK_CONSCIOUS
	var/koszt = 0

/datum/action/zebatka_skarabeusz/New(Target)
	. = ..()
	if(koszt)
		desc = "[desc] Koszt: [koszt]."

/datum/action/zebatka_skarabeusz/Trigger()
	if(!..())
		return FALSE
	var/obj/structure/overmap/zebatka/skarabeusz/S = target
	var/datum/zebatka/Z = GLOB.zebatka
	if(QDELETED(S) || !S.current_system || !S.z || Z?.faza != ZEBATKA_FAZA_OBRONA)
		to_chat(owner, span_warning("Skarabeusz nie może teraz budować."))
		return FALSE
	if(Z.zasob < koszt)
		to_chat(owner, span_warning("Za mało zasobu: [round(Z.zasob)] z [koszt]."))
		return FALSE
	if(!zbuduj(S))
		return FALSE
	Z.zasob -= koszt
	if(koszt)
		to_chat(owner, span_brass("Zostało zasobu: [round(Z.zasob)]."))
	return TRUE

/datum/action/zebatka_skarabeusz/proc/zbuduj(obj/structure/overmap/zebatka/skarabeusz/S)
	return FALSE

/datum/action/zebatka_skarabeusz/wartownik
	name = "Postaw wartownika"
	desc = "Stawia w miejscu skarabeusza wartownika, który sam strzela laserem do wrogów."
	button_icon_state = "Ocular Warden"
	koszt = ZEBATKA_KOSZT_WARTOWNIKA

/datum/action/zebatka_skarabeusz/wartownik/zbuduj(obj/structure/overmap/zebatka/skarabeusz/S)
	return zebatka_postaw_jednostke(/obj/structure/overmap/zebatka/wartownik, S.current_system, get_turf(S))

/datum/action/zebatka_skarabeusz/zebatka
	name = "Postaw zębatkę"
	desc = "Stawia w miejscu skarabeusza wielką zębatkę, która zatrzymuje wrogie pociski."
	button_icon_state = "Vanguard"
	koszt = ZEBATKA_KOSZT_ZEBATKI

/datum/action/zebatka_skarabeusz/zebatka/zbuduj(obj/structure/overmap/zebatka/skarabeusz/S)
	return zebatka_postaw_jednostke(/obj/structure/overmap/zebatka/tarcza, S.current_system, get_turf(S))

/datum/action/zebatka_skarabeusz/przestaw
	name = "Przestaw zębatkę"
	desc = "Przyciąga do skarabeusza najbliższą zębatkę z odległości do 15 pól."
	button_icon_state = "Spatial Gateway"

/datum/action/zebatka_skarabeusz/przestaw/zbuduj(obj/structure/overmap/zebatka/skarabeusz/S)
	var/obj/structure/overmap/zebatka/tarcza/najblizsza
	var/najmniej = ZEBATKA_ZASIEG_PRZESTAWIANIA + 1
	for(var/obj/structure/overmap/zebatka/tarcza/T in GLOB.zebatka_jednostki)
		if(T.z != S.z)
			continue
		var/dist = get_dist(T, S)
		if(dist < najmniej)
			najmniej = dist
			najblizsza = T
	if(!najblizsza)
		to_chat(owner, span_warning("W pobliżu nie ma żadnej zębatki."))
		return FALSE
	najblizsza.forceMove(get_turf(S))
	return TRUE

// ==================== Maruder ====================

/obj/structure/overmap/zebatka/maruder
	name = "maruder"
	desc = "Mosiężny okręt z działem miotającym wielkie włócznie. Wolny i ciężki."
	icon = 'aquila/icons/overmap/zebatka/maruder.dmi'
	icon_state = "maruder"
	overmap_display_proportion = 0.63
	mass = MASS_MEDIUM
	obj_integrity = 500
	max_integrity = 500
	bound_width = 64
	bound_height = 32

/obj/structure/overmap/zebatka/maruder/apply_weapons()
	new /datum/overmap_ship_weapon/zebatka_wlocznia(src)

/datum/overmap_ship_weapon/zebatka_wlocznia
	name = "Działo włóczni"
	standard_projectile_type = /obj/item/projectile/bullet/zebatka_wlocznia
	burst_size = 1
	fire_delay = 10 SECONDS
	optimal_range = 40
	requires_physical_guns = FALSE
	used_nonphysical_ammo = OSW_AMMO_FREE
	weapon_control_flags = OSW_CONTROL_PILOT|OSW_CONTROL_GUNNER
	select_alert = "<span class='brass'>Działo włóczni gotowe.</span>"
	overmap_firing_sounds = list('nsv13/sound/effects/ship/battleship_gun2.ogg')
	overmap_select_sound = 'nsv13/sound/effects/ship/mac_ready.ogg'
	nonphysical_firing_sounds_local = FALSE
	sort_priority = 10
	/// Ile włóczni jest w dziale (odnawiają się po jednej)
	var/wlocznie = 3

/datum/overmap_ship_weapon/zebatka_wlocznia/get_nonphysical_ammo()
	return wlocznie

/datum/overmap_ship_weapon/zebatka_wlocznia/get_nonphysical_max_ammo()
	return 3

/datum/overmap_ship_weapon/zebatka_wlocznia/use_nonphysical_ammo(amount)
	for(var/i in 1 to min(amount, wlocznie))
		wlocznie--
		addtimer(CALLBACK(src, PROC_REF(odnow_wlocznie)), ZEBATKA_ODNOWA_WLOCZNI)

/datum/overmap_ship_weapon/zebatka_wlocznia/proc/odnow_wlocznie()
	wlocznie = min(wlocznie + 1, 3)

/// Włócznia: wolna, a trafiony okręt dostaje w kadłub nieruchomym prętem
/obj/item/projectile/bullet/zebatka_wlocznia
	name = "mosiężna włócznia"
	icon = 'icons/obj/clockwork_objects.dmi'
	icon_state = "ratvarian_spear"
	damage = 150
	speed = 3
	obj_integrity = 400
	max_integrity = 400
	flag = "overmap_heavy"
	projectile_relaying_allowed = FALSE

/obj/item/projectile/bullet/zebatka_wlocznia/spec_overmap_hit(obj/structure/overmap/target)
	. = ..()
	zebatka_wlocznia_w_kadlub(target)

/// Nieruchomy pręt przez losowy pokład trafionego okrętu
/proc/zebatka_wlocznia_w_kadlub(obj/structure/overmap/target)
	if(!length(target?.occupying_levels))
		return FALSE
	var/datum/space_level/SL = pick(target.occupying_levels)
	var/side = pick(GLOB.cardinals)
	var/turf/start = spaceDebrisStartLoc(side, SL.z_value)
	var/turf/end = spaceDebrisFinishLoc(side, SL.z_value)
	if(!start || !end)
		return FALSE
	new /obj/effect/immovablerod(start, end)
	return TRUE

// ==================== Wartownik ====================

/obj/structure/overmap/zebatka/wartownik
	name = "wartownik"
	desc = "Mosiężna wieżyczka z okiem, które samo wypatruje wrogów i razi ich laserem."
	icon = 'aquila/icons/overmap/zebatka/wartownik.dmi'
	icon_state = "wartownik"
	overmap_display_proportion = 0.6
	mass = MASS_IMMOBILE
	brakes = TRUE
	obj_integrity = 320
	max_integrity = 320
	bound_width = 64
	bound_height = 64

/obj/structure/overmap/zebatka/wartownik/can_move()
	return FALSE

/obj/structure/overmap/zebatka/wartownik/apply_weapons()
	new /datum/overmap_ship_weapon/zebatka_laser(src)

/datum/overmap_ship_weapon/zebatka_laser
	name = "Oko wartownika"
	standard_projectile_type = /obj/item/projectile/beam/laser/phaser
	burst_size = 1
	fire_delay = 2 SECONDS
	optimal_range = 20
	max_ai_range = 25
	miss_chance = 20
	requires_physical_guns = FALSE
	used_nonphysical_ammo = OSW_AMMO_FREE
	weapon_control_flags = OSW_CONTROL_AUTONOMOUS|OSW_CONTROL_FULL_AUTONOMY
	overmap_firing_sounds = list('nsv13/sound/effects/ship/burst_phaser.ogg')

/datum/overmap_ship_weapon/zebatka_laser/autonomous_handling()
	var/obj/structure/overmap/OM = linked_overmap
	for(var/obj/structure/overmap/ship in OM.current_system?.system_contents)
		// essential dostaje też okręt graczy z ładunkiem misji: tego wartownik nie pomija
		if(QDELETED(ship) || ship.faction == OM.faction || ship.z != OM.z || (ship.essential && ship.role != MAIN_OVERMAP))
			continue
		if(get_dist(ship, OM) > max_ai_range)
			continue
		if(ship.is_sensor_visible(OM) < SENSOR_VISIBILITY_TARGETABLE)
			continue
		if(!can_fire(ship))
			continue
		fire_proc_chain(ship, ai_aim = TRUE)
		return

// ==================== Zębatka (osłona) ====================

/obj/structure/overmap/zebatka/tarcza
	name = "wielka zębatka"
	desc = "Mosiężne koło zębate wielkości fregaty. Wrogie pociski rozbijają się o nie."
	icon = 'aquila/icons/overmap/zebatka/zebatka.dmi'
	icon_state = "zebatka"
	overmap_display_proportion = 0.9
	mass = MASS_IMMOBILE
	brakes = TRUE
	obj_integrity = 640
	max_integrity = 640
	bound_width = 64
	bound_height = 64
	armor = list("overmap_light" = 80, "overmap_medium" = 40, "overmap_heavy" = 10)

/obj/structure/overmap/zebatka/tarcza/can_move()
	return FALSE

// ==================== Konsole jednostek na promie ====================

/// Konsola w bocznej komorze promu: steruje jedną wolną jednostką danego typu, tylko w czasie obrony Arki
/obj/machinery/computer/zebatka_jednostka
	name = "mosiężna konsola"
	desc = "Konsola z mosiężnymi dźwigniami. Budzi się, gdy prom stanie w Arce."
	icon_screen = "ratvar1"
	icon_keyboard = "ratvar_key1"
	icon_state = "ratvarcomputer"
	clockwork = TRUE
	broken_overlay_emissive = TRUE
	var/jednostka_typ = /obj/structure/overmap/zebatka
	var/obj/structure/overmap/zebatka/sterowana
	var/mob/living/sternik

/obj/machinery/computer/zebatka_jednostka/Destroy()
	odlacz()
	return ..()

/obj/machinery/computer/zebatka_jednostka/ui_interact(mob/user, datum/tgui/ui)
	if(!iscarbon(user) || !user.Adjacent(src))
		return
	var/mob/living/carbon/C = user
	if(!is_servant_of_ratvar(C))
		to_chat(C, span_warning("Dźwignie ani drgną."))
		return
	var/datum/zebatka/Z = GLOB.zebatka
	if(Z?.faza != ZEBATKA_FAZA_OBRONA)
		to_chat(C, span_brass("Konsola śpi. Obudzi się, gdy prom stanie w Arce."))
		return
	if(sternik)
		if(sternik == C)
			odlacz()
		else
			to_chat(C, span_warning("[sternik] już steruje z tej konsoli."))
		return
	var/obj/structure/overmap/zebatka/J = wolna_jednostka()
	if(!J)
		to_chat(C, span_brass("Nie ma już wolnej jednostki tego rodzaju."))
		return
	if(!J.start_piloting(C, OVERMAP_USER_ROLE_PILOT|OVERMAP_USER_ROLE_GUNNER))
		return
	sterowana = J
	sternik = C
	RegisterSignal(C, COMSIG_STOPPED_PILOTING, PROC_REF(sternik_odszedl))
	RegisterSignal(J, COMSIG_PARENT_QDELETING, PROC_REF(jednostka_zniszczona))
	START_PROCESSING(SSmachines, src)
	to_chat(C, span_brass("Przejmujesz [J]. Kliknij konsolę jeszcze raz albo odejdź od niej, żeby puścić stery."))

/obj/machinery/computer/zebatka_jednostka/proc/wolna_jednostka()
	for(var/obj/structure/overmap/zebatka/J in GLOB.zebatka_jednostki)
		if(istype(J, jednostka_typ) && !J.pilot && J.z)
			return J

/obj/machinery/computer/zebatka_jednostka/process()
	if(!sternik)
		return PROCESS_KILL
	if(QDELETED(sternik) || sternik.stat != CONSCIOUS || !sternik.Adjacent(src))
		odlacz()
		return PROCESS_KILL

/obj/machinery/computer/zebatka_jednostka/proc/sternik_odszedl(datum/source)
	SIGNAL_HANDLER
	if(sternik)
		UnregisterSignal(sternik, COMSIG_STOPPED_PILOTING)
	if(sterowana)
		UnregisterSignal(sterowana, COMSIG_PARENT_QDELETING)
	sternik = null
	sterowana = null

/obj/machinery/computer/zebatka_jednostka/proc/jednostka_zniszczona(datum/source)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(odlacz))

/obj/machinery/computer/zebatka_jednostka/proc/odlacz()
	var/mob/living/M = sternik
	var/obj/structure/overmap/zebatka/J = sterowana
	if(M)
		UnregisterSignal(M, COMSIG_STOPPED_PILOTING)
	if(J)
		UnregisterSignal(J, COMSIG_PARENT_QDELETING)
	sternik = null
	sterowana = null
	if(M && J && !QDELETED(J) && (M == J.pilot || M == J.gunner))
		J.stop_piloting(M)

/obj/machinery/computer/zebatka_jednostka/skarabeusz
	name = "konsola skarabeusza"
	desc = "Mosiężna konsola sterująca skarabeuszem: budowniczym wartowników i zębatek."
	jednostka_typ = /obj/structure/overmap/zebatka/skarabeusz

/obj/machinery/computer/zebatka_jednostka/maruder
	name = "konsola marudera"
	desc = "Mosiężna konsola sterująca maruderem i jego działem włóczni."
	jednostka_typ = /obj/structure/overmap/zebatka/maruder
