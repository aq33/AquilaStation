// Saperzy Syndykatu: antagonista midround (pomysł z NovaSector/NovaSector#4069 i tgstation/tgstation#91155, oba odrzucone,
// kod pisany od nowa). Drużyna 2-4 saperów wbija się na okręt, dowódca wybiera przedział znacznikiem strefy, a drużyna
// go umacnia (worki z piaskiem, granaty barierowe, miny, wieżyczka). Wygrywają, gdy przez SAPPER_HOLD_TIME w strefie stoi
// co najmniej jeden żywy saper. Nie kradną i nie zbierają punktów (to robią Złomiarze i gangi), tylko trzymają teren.

/// Ile trzeba utrzymać strefę
#define SAPPER_HOLD_TIME (15 MINUTES)
/// Po jakim czasie od przylotu skanery wykrywają saperów
#define SAPPER_DETECTION_DELAY (3 MINUTES)

/datum/antagonist/sapper
	name = "Saper Syndykatu"
	roundend_category = "saperzy Syndykatu"
	antagpanel_category = "Sapper"
	banning_key = ROLE_OPERATIVE
	show_to_ghosts = TRUE
	var/datum/team/sappers/sapper_team

/datum/antagonist/sapper/leader
	name = "Dowódca saperów"

/datum/antagonist/sapper/get_team()
	return sapper_team

/datum/antagonist/sapper/create_team(datum/team/sappers/new_team)
	if(istype(new_team))
		sapper_team = new_team
		return
	for(var/datum/antagonist/sapper/other in GLOB.antagonists)
		if(other.owner && other.sapper_team && !other.sapper_team.zone_secured)
			sapper_team = other.sapper_team
			return
	sapper_team = new

/datum/antagonist/sapper/on_gain()
	sapper_team.add_member(owner)
	objectives |= sapper_team.objectives
	owner.special_role = ROLE_OPERATIVE
	owner.assigned_role = "Syndicate Sapper"
	. = ..()
	sapper_team.update_hud()

/datum/antagonist/sapper/on_removal()
	owner.current?.clear_alert("sapper_zone")
	sapper_team?.remove_member(owner)
	return ..()

/datum/antagonist/sapper/apply_innate_effects(mob/living/mob_override)
	var/mob/living/M = mob_override || owner.current
	var/datum/atom_hud/antag/ops_hud = GLOB.huds[ANTAG_HUD_OPS]
	ops_hud.join_hud(M)
	set_antag_hud(M, "synd")
	M.faction |= FACTION_SYNDICATE
	// Alert celu należy do ciała: po przeniesieniu umysłu nowe ciało dostaje go tutaj
	sapper_team?.update_hud()

/datum/antagonist/sapper/remove_innate_effects(mob/living/mob_override)
	var/mob/living/M = mob_override || owner.current
	var/datum/atom_hud/antag/ops_hud = GLOB.huds[ANTAG_HUD_OPS]
	ops_hud.leave_hud(M)
	set_antag_hud(M, null)
	M.faction -= FACTION_SYNDICATE
	M.clear_alert("sapper_zone")

/datum/antagonist/sapper/greet()
	to_chat(owner, "<span class='userdanger'>Jesteś saperem Syndykatu!</span>")
	to_chat(owner, "<B>Twoja drużyna ma zająć przedział [station_name()] i go utrzymać. Dowódca wybiera strefę znacznikiem strefy (użyj go w ręku w wybranym pomieszczeniu). Umocnijcie ją workami z piaskiem, granatami barierowymi, minami i wieżyczką. Wygracie, jeśli przez [DisplayTimeText(sapper_team.hold_required)] w strefie będzie stał co najmniej jeden żywy saper.</B>")
	to_chat(owner, "<span class='notice'>Nie kradniecie i nie polujecie na załogę: liczy się tylko utrzymanie strefy. Skanery okrętu wykryją was po kilku minutach.</span>")
	owner.announce_objectives()
	owner.current.client?.tgui_panel?.give_antagonist_popup("Saper Syndykatu",
		"Wybierzcie przedział, umocnijcie go i utrzymajcie przez [DisplayTimeText(sapper_team.hold_required)].")

/// Własna preferencja roli: antagoniści są u nas opt-in
/datum/role_preference/midround_ghost/sapper
	name = "Saper Syndykatu"
	antag_datum = /datum/antagonist/sapper

///////////////////
// Drużyna, strefa i licznik utrzymania
///////////////////

/datum/team/sappers
	name = "Saperzy Syndykatu"
	member_name = "saper Syndykatu"
	/// Przedział, który drużyna trzyma
	var/area/zone
	/// Ile strefa jest już utrzymana (ds)
	var/hold_progress = 0
	/// Ile trzeba ją utrzymać (ds)
	var/hold_required = SAPPER_HOLD_TIME
	/// Strefa utrzymana do końca: drużyna wygrała
	var/zone_secured = FALSE
	/// Załoga dostała już ogłoszenie o saperach
	var/detected = FALSE
	/// Strefa może być poza okrętem (komora testowa)
	var/allow_any_zone = FALSE

/datum/team/sappers/New(starting_members)
	. = ..()
	var/datum/objective/sapper_hold/hold = new
	hold.team = src
	hold.update_explanation_text()
	objectives += hold

/datum/team/sappers/Destroy(force)
	STOP_PROCESSING(SSprocessing, src)
	zone = null
	return ..()

/// Saperzy przylatują Skipjackiem z mapy (antag_arrival.dm); gdy przylot się nie uda, spadają kapsułą desantową
/datum/team/sappers/proc/arrive(list/mob/living/sappers)
	set waitfor = FALSE
	if(antag_arrival_launch(/datum/map_template/shuttle/antag_arrival/skipjack, sappers, null, "Skipjack"))
		addtimer(CALLBACK(src, PROC_REF(announce_when_aboard)), SAPPER_DETECTION_DELAY)
		return
	arrive_by_pod(sappers)

/// Ogłoszenie czeka, aż któryś żywy saper będzie na okręcie (lot i dokowanie trwają różnie długo). Sprawdza co 30 s,
/// także gdy cała drużyna chwilowo nie żyje: po ożywieniu sapera załoga i tak dostanie ostrzeżenie.
/datum/team/sappers/proc/announce_when_aboard()
	if(detected || zone_secured || !length(members))
		return
	var/obj/structure/overmap/main_ship = SSstar_system.find_main_overmap()
	for(var/mob/living/sapper as anything in living_sappers())
		if(!main_ship || sapper.get_overmap() == main_ship)
			announce_detection()
			return
	addtimer(CALLBACK(src, PROC_REF(announce_when_aboard)), 30 SECONDS)

/// Zapasowe wejście: kapsuła desantowa w losowym miejscu okrętu
/datum/team/sappers/proc/arrive_by_pod(list/mob/living/sappers)
	var/obj/structure/overmap/main_ship = SSstar_system.find_main_overmap()
	var/list/landing_spots = list()
	for(var/obj/effect/landmark/patrol_node/node in GLOB.landmarks_list)
		if(main_ship && node.get_overmap() == main_ship)
			landing_spots += get_turf(node)
	if(!length(landing_spots))
		landing_spots = get_safe_random_station_turfs(amount = 5)
	if(!length(landing_spots))
		CRASH("Sappers found no landing spot on the ship")
	var/obj/structure/closet/supplypod/syndicate_odst/pod = new
	pod.forceMove(GLOB.areas_by_type[/area/centcom/supplypod/supplypod_temp_holding])
	for(var/mob/living/sapper as anything in sappers)
		sapper.forceMove(pod)
	new /obj/effect/pod_landingzone(pick(landing_spots), pod)
	main_ship?.relay('nsv13/sound/effects/ship/boarding_pod.ogg', "<span class='userdanger'>Słyszysz, jak w kadłub okrętu uderza kapsuła desantowa.</span>")
	addtimer(CALLBACK(src, PROC_REF(announce_when_aboard)), SAPPER_DETECTION_DELAY)

/// Czy saper może wyznaczyć strefę w tym miejscu (tylko pomieszczenia okrętu)
/datum/team/sappers/proc/can_claim(turf/T)
	if(!T || zone)
		return FALSE
	var/area/A = get_area(T)
	if(allow_any_zone)
		return !istype(A, /area/space) && !istype(A, /area/centcom)
	// Wnętrze promu (też Skipjacka w doku) odlatuje razem ze strefą, więc nie jest przedziałem okrętu
	return is_station_level(T.z) && !istype(A, /area/space) && !istype(A, /area/centcom) && !istype(A, /area/shuttle)

/// Wyznacza strefę i uruchamia licznik
/datum/team/sappers/proc/set_zone(area/new_zone)
	if(zone || !new_zone)
		return FALSE
	zone = new_zone
	hold_progress = 0
	START_PROCESSING(SSprocessing, src)
	for(var/datum/mind/M as anything in members)
		to_chat(M.current, "<span class='boldannounce'>Strefa wyznaczona: [zone.name]. Utrzymajcie ją przez [DisplayTimeText(hold_required)].</span>")
	if(detected)
		announce_zone()
	update_hud()
	return TRUE

/// Żywi saperzy (mob drużyny, który nie jest martwy)
/datum/team/sappers/proc/living_sappers()
	. = list()
	for(var/datum/mind/M as anything in members)
		var/mob/living/L = M.current
		if(istype(L) && L.stat != DEAD)
			. += L

/// Żywi saperzy stojący w strefie
/datum/team/sappers/proc/sappers_in_zone()
	. = list()
	if(!zone)
		return
	for(var/mob/living/L as anything in living_sappers())
		if(get_area(L) == zone)
			. += L

/datum/team/sappers/process(delta_time)
	if(zone_secured || !zone)
		return PROCESS_KILL
	if(length(sappers_in_zone()))
		hold_progress = min(hold_progress + delta_time SECONDS, hold_required)
		if(hold_progress >= hold_required)
			secure_zone()
	update_hud()

/datum/team/sappers/proc/secure_zone()
	zone_secured = TRUE
	STOP_PROCESSING(SSprocessing, src)
	for(var/datum/mind/M as anything in members)
		to_chat(M.current, "<span class='greentext big'>Strefa [zone.name] utrzymana! Syndykat jest z was dumny.</span>")
	priority_announce("Saperzy Syndykatu utrzymali przedział [zone.name] i zamienili go w umocniony przyczółek. Dowództwo floty uznaje go za utracony.", "Przyczółek Syndykatu", SSstation.announcer.get_rand_alert_sound())

/// Odsetek utrzymania strefy (0-100)
/datum/team/sappers/proc/hold_percent()
	return hold_required ? round(100 * hold_progress / hold_required) : 0

/// Pasek celu: alert z odsetkiem w HUD-zie każdego sapera
/datum/team/sappers/proc/update_hud()
	for(var/datum/mind/M as anything in members)
		var/mob/living/L = M.current
		if(!istype(L))
			continue
		// throw_alert zwraca 0, gdy alert już wisi, więc bierzemy go z listy
		L.throw_alert("sapper_zone", /atom/movable/screen/alert/sapper_zone)
		var/atom/movable/screen/alert/sapper_zone/alert = L.alerts["sapper_zone"]
		if(istype(alert))
			alert.update_from(src)

/datum/team/sappers/proc/announce_detection()
	if(detected || zone_secured || !length(living_sappers()))
		return
	detected = TRUE
	var/zone_text = zone ? " Umacniają przedział: [zone.name]." : ""
	priority_announce("Skanery wykryły na pokładzie drużynę saperów Syndykatu.[zone_text] Saperzy będą próbowali utrzymać zajęty przedział. Wykurzcie ich, zanim się okopią.", "Saperzy na pokładzie", SSstation.announcer.get_rand_alert_sound())

/datum/team/sappers/proc/announce_zone()
	priority_announce("Saperzy Syndykatu umacniają przedział: [zone.name]. Wykurzcie ich, zanim się okopią.", "Saperzy na pokładzie", SSstation.announcer.get_rand_alert_sound())

/datum/team/sappers/roundend_report()
	var/list/parts = list()
	parts += "<span class='header'>Saperzy Syndykatu:</span>"
	for(var/datum/mind/M as anything in members)
		parts += printplayer(M)
	parts += "Strefa: [zone ? zone.name : "niewyznaczona"], utrzymana w [hold_percent()]%"
	if(zone_secured)
		parts += "<span class='greentext big'>Saperzy utrzymali strefę!</span>"
	else
		parts += "<span class='redtext big'>Załoga wykurzyła saperów.</span>"
	return "<div class='panel redborder'>[parts.Join("<br>")]</div>"

/datum/objective/sapper_hold
	explanation_text = "Wyznaczcie strefę i utrzymajcie ją."

/datum/objective/sapper_hold/update_explanation_text()
	var/datum/team/sappers/sappers = team
	explanation_text = "Wyznaczcie strefę na okręcie i utrzymajcie ją przez [DisplayTimeText(istype(sappers) ? sappers.hold_required : SAPPER_HOLD_TIME)], z co najmniej jednym żywym saperem w środku."

/datum/objective/sapper_hold/check_completion()
	var/datum/team/sappers/sappers = team
	return ..() || (istype(sappers) && sappers.zone_secured)

/atom/movable/screen/alert/sapper_zone
	name = "Strefa saperów"
	desc = "Strefa nie jest jeszcze wyznaczona."
	icon_state = "template"

/atom/movable/screen/alert/sapper_zone/proc/update_from(datum/team/sappers/team)
	if(!team.zone)
		maptext = MAPTEXT("--")
		desc = "Strefa nie jest jeszcze wyznaczona. Dowódca wyznacza ją znacznikiem strefy."
		return
	var/percent = team.hold_percent()
	maptext = MAPTEXT("[percent]%")
	if(team.zone_secured)
		desc = "Strefa [team.zone.name] utrzymana."
	else
		desc = "Strefa [team.zone.name]: utrzymana w [percent]%, zostało [DisplayTimeText(team.hold_required - team.hold_progress)]. Licznik stoi, gdy w strefie nie ma żywego sapera."

///////////////////
// Znacznik strefy
///////////////////

/obj/item/sapper_zone_marker
	name = "znacznik strefy"
	desc = "Nadajnik Syndykatu. Użyty w pomieszczeniu okrętu wyznacza je jako strefę, którą drużyna saperów ma utrzymać."
	icon = 'icons/obj/device.dmi'
	icon_state = "syndbeacon"
	lefthand_file = 'icons/mob/inhands/misc/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/misc/devices_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL

/obj/item/sapper_zone_marker/attack_self(mob/user)
	var/datum/antagonist/sapper/sapper = user.mind?.has_antag_datum(/datum/antagonist/sapper)
	var/datum/team/sappers/team = sapper?.sapper_team
	if(!team)
		to_chat(user, "<span class='warning'>Nie wiesz, jak tego użyć.</span>")
		return
	if(team.zone)
		to_chat(user, "<span class='warning'>Strefa jest już wyznaczona: [team.zone.name].</span>")
		return
	var/turf/T = get_turf(user)
	if(!team.can_claim(T))
		to_chat(user, "<span class='warning'>Tu nie da się wyznaczyć strefy. Wejdź do pomieszczenia na okręcie.</span>")
		return
	var/area/A = get_area(T)
	if(tgui_alert(user, "Wyznaczyć [A.name] jako strefę? Tego nie da się zmienić.", "Znacznik strefy", list("Tak", "Nie")) != "Tak")
		return
	if(QDELETED(src) || get_area(user) != A || !team.set_zone(A))
		return
	playsound(user, 'sound/machines/twobeep.ogg', 50, TRUE)
	qdel(src)

///////////////////
// Wyposażenie
///////////////////

/datum/outfit/syndicate/odst/sapper
	name = "Saper Syndykatu"
	back = /obj/item/storage/backpack/duffelbag/syndie/c20rbundle
	uplink_type = null
	backpack_contents = list(
		/obj/item/kitchen/knife/combat/survival = 1,
		/obj/item/ammo_box/magazine/smgm45 = 1,
		/obj/item/grenade/barrier = 2,
		/obj/item/deployablemine/explosive = 1,
		/obj/item/deployablemine/stun = 1,
		/obj/item/storage/firstaid/regular = 1,
	)
	can_be_admin_equipped = TRUE
	/// Ile worków z piaskiem dostaje saper
	var/sandbags = 15

/datum/outfit/syndicate/odst/sapper/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(visualsOnly)
		return
	if(H.back)
		new /obj/item/stack/sheet/mineral/sandbags(H.back, sandbags)

/datum/outfit/syndicate/odst/sapper/leader
	name = "Dowódca saperów Syndykatu"
	command_radio = TRUE
	l_pocket = /obj/item/sapper_zone_marker
	backpack_contents = list(
		/obj/item/kitchen/knife/combat/survival = 1,
		/obj/item/ammo_box/magazine/smgm45 = 1,
		/obj/item/grenade/barrier = 2,
		/obj/item/deployablemine/explosive = 2,
		/obj/item/sbeacondrop/semiautoturret = 1,
		/obj/item/storage/firstaid/regular = 1,
	)

#undef SAPPER_HOLD_TIME
#undef SAPPER_DETECTION_DELAY
