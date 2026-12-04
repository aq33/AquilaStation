// AQUILA - telenauka: telepad.
// Port telepadu Goonstation (goonstation/code/modules/networks/computer3/mainframe2/telesci.dm, /obj/machinery/networked/telepad),
// https://github.com/goonstation/goonstation, licencja CC-BY-NC-SA 3.0 US (https://creativecommons.org/licenses/by-nc-sa/3.0/us/).
// Sprite'y padu i konsoli: aquila/icons/goonstation/telescience.dmi (Goon icons/obj/stationobjs.dmi pad0, pad1, pad-noconnect
// i icons/obj/computer.dmi s_teleport), ta sama licencja.
// Zmiany względem Goona: konsola łączy się z padem multitoolem (jak wyrzutnia), bez mainframe'u DWAINE i kabla danych;
// Wyślij i Ściągnij biorą wszystko, co nie jest przykręcone (Goon losował jedną rzecz); przywołania przy złych współrzędnych
// biorą naszą faunę, a na planecie faunę tej planety.

/// Jak długo stoi para portali
#define TELESCI_PORTAL_LIFESPAN (30 SECONDS)

/// Efekty złych współrzędnych przy wysyłaniu (Goon: badsend), od drobnych do poważnych
GLOBAL_LIST_INIT(telesci_bad_send_minor, list("flash", "buzz", "scatter", "ignite", "chill"))
GLOBAL_LIST_INIT(telesci_bad_send_medium, list("tempblind", "minormutate", "sorium", "rads", "fire", "widescatter", "brute"))
GLOBAL_LIST_INIT(telesci_bad_send_major, list("gib", "majormutate", "mutatearea", "fullscatter"))
/// Efekty złych współrzędnych przy ściąganiu (Goon: badreceive)
GLOBAL_LIST_INIT(telesci_bad_receive_minor, list("flash", "buzz", "minorsummon", "tinyfire", "chill"))
GLOBAL_LIST_INIT(telesci_bad_receive_medium, list("mediumsummon", "sorium", "rads", "fire", "getrandom"))
GLOBAL_LIST_INIT(telesci_bad_receive_major, list("mutatearea", "areascatter", "majorsummon"))

/// Ślad energii w miejscu teleportu (Goon: leaveresidual)
/obj/effect/temp_visual/telesci_residual
	name = "ślad energii"
	desc = "Słabo migocząca resztka po przejściu przez bluespace."
	icon = 'icons/effects/effects.dmi'
	icon_state = "purplesparkles"
	alpha = 140
	duration = 10 SECONDS
	layer = ABOVE_OPEN_TURF_LAYER

/obj/machinery/telesci_pad
	name = "telepad"
	desc = "Stań na nim, a spełnią się twoje najśmielsze marzenia. Sterowany z konsoli telenauki."
	icon = 'aquila/icons/goonstation/telescience.dmi'
	icon_state = "pad0"
	anchored = TRUE
	density = FALSE
	layer = LOW_OBJ_LAYER
	use_power = IDLE_POWER_USE
	idle_power_usage = 200
	active_power_usage = 1500
	circuit = /obj/item/circuitboard/machine/telesci_pad
	/// Konsola, z którą pad jest połączony
	var/obj/machinery/computer/telescience/console
	/// Pad ładuje się po teleporcie
	var/recharging = FALSE
	/// Para portali, jeśli stoi
	var/list/portals

/obj/machinery/telesci_pad/Initialize(mapload)
	. = ..()
	update_appearance()

/obj/machinery/telesci_pad/Destroy()
	remove_portals()
	if(console)
		console.pad_deleted(src)
	console = null
	return ..()

/obj/machinery/telesci_pad/update_overlays()
	. = ..()
	if(!console)
		. += mutable_appearance(icon, "pad-noconnect")

/obj/machinery/telesci_pad/examine(mob/user)
	. = ..()
	if(!console)
		. += span_warning("Miga lampka „brak połączenia z konsolą”. Zapisz pad w multitoolu i wgraj go do konsoli telenauki.")

/obj/machinery/telesci_pad/multitool_act(mob/living/user, obj/item/tool)
	if(!multitool_check_buffer(user, tool))
		return TRUE
	var/obj/item/multitool/M = tool
	M.buffer = src
	to_chat(user, span_notice("Zapisujesz dane telepadu w buforze [tool.name]."))
	return TRUE

/obj/machinery/telesci_pad/attackby(obj/item/I, mob/user, params)
	if(default_deconstruction_screwdriver(user, "pad0", "pad0", I))
		return
	if(default_deconstruction_crowbar(I))
		return
	return ..()

/obj/machinery/telesci_pad/process()
	if(length(portals) && (machine_stat & (NOPOWER|BROKEN)))
		remove_portals()

/// Czy pad może teraz pracować
/obj/machinery/telesci_pad/proc/is_ready()
	return !(machine_stat & (NOPOWER|BROKEN)) && !panel_open && !recharging

/// Koniec ładowania po strzale. Timer jest na padzie, więc działa też wtedy, gdy konsolę rozebrano w trakcie ładowania
/obj/machinery/telesci_pad/proc/finish_recharge()
	recharging = FALSE
	console?.ui_update()

/// Ruchome rzeczy z pola, które teleport może zabrać (bez efektów, duchów, przykręconych rzeczy i tych z exclude)
/proc/telesci_movables_on(turf/T, list/exclude)
	. = list()
	if(!T)
		return
	for(var/atom/movable/AM as anything in T.contents.Copy())
		if(QDELETED(AM) || (AM in exclude))
			continue
		if(iseffect(AM) || isobserver(AM) || iscameramob(AM))
			continue
		if(AM.anchored)
			var/mob/living/L = AM
			if(!isliving(L) || !L.buckled || L.buckled.anchored)
				continue
		. += AM

/// Przerzuca rzeczy z pola na pole i zapisuje to w logu (logger: maszyna, w której log śledztwa ląduje). Zwraca przeniesione
/proc/telesci_move_stuff(turf/source, turf/dest, mob/user, list/exclude, verb_text, atom/logger)
	. = list()
	if(!source || !dest)
		return
	var/list/names = list()
	for(var/atom/movable/AM as anything in telesci_movables_on(source, exclude))
		if(do_teleport(AM, dest, 0, no_effects = length(.) > 0, channel = TELEPORT_CHANNEL_BLUESPACE))
			. += AM
			names += ismob(AM) ? key_name(AM) : "[AM.name]"
	var/what = length(names) ? names.Join(", ") : "nothing"
	var/log_text = "[key_name(user)] [verb_text] [what] from [AREACOORD(source)] to [AREACOORD(dest)] with [logger ? logger.name : "telescience"]"
	log_game(log_text)
	logger?.investigate_log(log_text, INVESTIGATE_TELESCI)

/obj/machinery/telesci_pad/proc/movables_on(turf/T, atom/exclude)
	return telesci_movables_on(T, list(src, exclude))

/obj/machinery/telesci_pad/proc/move_stuff(turf/source, turf/dest, mob/user, atom/exclude, verb_text)
	return telesci_move_stuff(source, dest, user, list(src, exclude), verb_text, src)

/// Wyślij: to, co stoi na padzie, ląduje w celu
/obj/machinery/telesci_pad/proc/teleport_send(turf/target, mob/user)
	if(!target)
		return list()
	new /obj/effect/temp_visual/telesci_residual(target)
	. = move_stuff(get_turf(src), target, user, null, "sent")
	after_teleport(target, FALSE)

/// Ściągnij: to, co stoi w celu, trafia na pad. exclude zostaje na miejscu (nadajnik, na który celowano)
/obj/machinery/telesci_pad/proc/teleport_receive(turf/target, mob/user, atom/exclude)
	if(!target)
		return list()
	new /obj/effect/temp_visual/telesci_residual(target)
	. = move_stuff(target, get_turf(src), user, exclude, "received")
	after_teleport(target, TRUE)

/// Portal w obie strony na krótki czas, bardzo drogi w prądzie. Drugi raz zamyka stojące portale
/obj/machinery/telesci_pad/proc/teleport_portal(turf/target, mob/user)
	if(length(portals))
		remove_portals()
		return FALSE
	if(!target)
		return FALSE
	use_power(active_power_usage * 20)
	portals = create_portal_pair(get_turf(src), target, src, TELESCI_PORTAL_LIFESPAN, 0)
	if(!length(portals))
		portals = null
		return FALSE
	for(var/obj/effect/portal/P as anything in portals)
		RegisterSignal(P, COMSIG_PARENT_QDELETING, PROC_REF(portal_deleted))
	var/log_text = "[key_name(user)] opened a telepad portal from [AREACOORD(src)] to [AREACOORD(target)]"
	log_game(log_text)
	investigate_log(log_text, INVESTIGATE_TELESCI)
	return TRUE

/obj/machinery/telesci_pad/proc/portal_deleted(datum/source)
	SIGNAL_HANDLER
	LAZYREMOVE(portals, source)

/obj/machinery/telesci_pad/proc/remove_portals()
	var/list/old = portals
	portals = null
	for(var/obj/effect/portal/P as anything in old)
		UnregisterSignal(P, COMSIG_PARENT_QDELETING)
		if(!QDELETED(P))
			qdel(P)

/// Prąd, ślad energii na padzie i rzadkie „strzelenie” konsoli, które losuje nowe przesunięcia (Goon: 2% z 2%)
/obj/machinery/telesci_pad/proc/after_teleport(turf/target, receiving)
	use_power(active_power_usage)
	new /obj/effect/temp_visual/telesci_residual(get_turf(src))
	playsound(src, 'sound/weapons/emitter2.ogg', 25, TRUE)
	if(prob(2) && prob(2))
		visible_message(span_danger("Konsola telenauki głośno strzela, a w powietrzu czuć gryzący swąd!"))
		GLOB.telesci_calibration.x_off = rand(0, 100)
		GLOB.telesci_calibration.y_off = rand(0, 100)
		log_game("Telescience console popped at [AREACOORD(src)], offsets randomized")
		bad_effect(pick(receiving ? GLOB.telesci_bad_receive_minor : GLOB.telesci_bad_send_minor))

/// Złe współrzędne przy wysyłaniu: 90% drobny efekt, potem 80% średni, reszta poważny (Goon: badsend)
/obj/machinery/telesci_pad/proc/bad_send(mob/user, datum/telesci_sector/sector)
	var/effect
	if(prob(90))
		effect = pick(GLOB.telesci_bad_send_minor)
	else if(prob(80))
		effect = pick(GLOB.telesci_bad_send_medium)
	else
		effect = pick(GLOB.telesci_bad_send_major)
	log_bad_effect(user, effect, "sends")
	bad_effect(effect, sector)
	return effect

/// Złe współrzędne przy ściąganiu: 80% drobny, potem 80% średni, reszta poważny (Goon: badreceive)
/obj/machinery/telesci_pad/proc/bad_receive(mob/user, datum/telesci_sector/sector)
	var/effect
	if(prob(80))
		effect = pick(GLOB.telesci_bad_receive_minor)
	else if(prob(80))
		effect = pick(GLOB.telesci_bad_receive_medium)
	else
		effect = pick(GLOB.telesci_bad_receive_major)
	log_bad_effect(user, effect, "receives")
	bad_effect(effect, sector)
	return effect

/obj/machinery/telesci_pad/proc/log_bad_effect(mob/user, effect, verb_text)
	var/log_text = "[key_name(user)] [verb_text] the telepad at [AREACOORD(src)] on invalid coords, causing the [effect] effect"
	log_game(log_text)
	investigate_log(log_text, INVESTIGATE_TELESCI)
	if(effect in GLOB.telesci_bad_send_major + GLOB.telesci_bad_receive_major)
		message_admins("[ADMIN_LOOKUPFLW(user)] spowodował(a) poważny efekt telenauki „[effect]” na [ADMIN_VERBOSEJMP(src)].")

/// Rozrzuca rzeczy z padu (albo z otoczenia) na losowe pola w promieniu
/obj/machinery/telesci_pad/proc/scatter_from(list/things, radius)
	var/turf/center = get_turf(src)
	for(var/atom/movable/AM as anything in things)
		do_teleport(AM, center, radius, no_effects = TRUE, channel = TELEPORT_CHANNEL_BLUESPACE)

/// Fauna żyjąca na powierzchni planety z sektora (bez megafauny). Pusta lista poza planetą
/obj/machinery/telesci_pad/proc/planet_fauna_types(datum/telesci_sector/sector)
	. = list()
	var/obj/structure/overmap/planet/planet = sector?.get_planet()
	if(!planet?.surface)
		return
	for(var/mob/living/M as anything in GLOB.mob_living_list)
		if(M.mind || M.stat == DEAD || ishuman(M) || ismegafauna(M) || !(isbasicmob(M) || isanimal(M)))
			continue
		if(planet.surface.contains(get_turf(M)))
			. |= M.type

/// Fauna okrętowa do przywołania poza planetą, według powagi efektu
/obj/machinery/telesci_pad/proc/summon_types(tier)
	switch(tier)
		if(1)
			return list(/mob/living/basic/mouse, /mob/living/basic/cockroach, /mob/living/basic/mothroach)
		if(2)
			return list(/mob/living/basic/carp, /mob/living/basic/killer_tomato, /mob/living/basic/venus_human_trap, /mob/living/basic/skeleton)
	return list(/mob/living/basic/bear, /mob/living/basic/zombie, /mob/living/basic/carp)

/obj/machinery/telesci_pad/proc/summon(tier, datum/telesci_sector/sector)
	var/list/fauna = planet_fauna_types(sector)
	var/list/types = length(fauna) ? fauna : summon_types(tier)
	// Fauna planety to zwykle groźne stworzenia: zawsze jedno, a roje drobnych tylko z fauny okrętowej
	var/count = (tier == 1 && !length(fauna)) ? rand(3, 6) : 1
	var/turf/T = get_turf(src)
	var/mob_type = pick(types)
	for(var/i in 1 to count)
		new mob_type(T)
	visible_message(span_danger("Z [src] wypada coś żywego!"))

/// Efekt złych współrzędnych (Goon: processbadeffect), dopasowany do naszego kodu
/obj/machinery/telesci_pad/proc/bad_effect(effect, datum/telesci_sector/sector)
	var/turf/T = get_turf(src)
	if(!T)
		return
	switch(effect)
		if("flash")
			visible_message(span_danger("Z [src] bije oślepiający błysk!"))
			playsound(T, 'sound/weapons/flash.ogg', 35, TRUE)
			for(var/mob/living/L in viewers(6, T))
				L.flash_act()
		if("buzz")
			visible_message(span_warning("[src] głośno brzęczy!"))
			playsound(T, 'sound/machines/buzz-sigh.ogg', 50, TRUE)
		if("scatter")
			scatter_from(movables_on(T), 5)
		if("ignite")
			for(var/mob/living/carbon/C in T)
				C.adjust_fire_stacks(3)
				C.IgniteMob()
				to_chat(C, span_userdanger("Zapalasz się!"))
		if("chill")
			for(var/mob/living/carbon/C in T)
				C.adjust_bodytemperature(-100)
				to_chat(C, span_warning("Robi ci się bardzo zimno!"))
		if("tempblind")
			for(var/mob/living/carbon/C in T)
				C.blind_eyes(10)
				to_chat(C, span_userdanger("Nic nie widzisz!"))
		if("minormutate")
			for(var/mob/living/carbon/C in T)
				C.easy_randmut(NEGATIVE + MINOR_NEGATIVE)
		if("sorium")
			visible_message(span_danger("[src] odpycha wszystko falą uderzeniową!"))
			for(var/mob/living/L in range(4, T))
				L.Knockdown(4 SECONDS)
				L.adjustBruteLoss(10)
			goonchem_vortex(T, FALSE, 4)
		if("rads")
			visible_message(span_danger("Z [src] bije jasnozielony impuls!"))
			radiation_pulse(src, 500)
		if("fire")
			visible_message(span_danger("Z [src] wybucha fala ognia!"))
			for(var/turf/open/F in range(3, T))
				new /obj/effect/hotspot(F)
		if("tinyfire")
			visible_message(span_danger("Wokół [src] buchają płomienie!"))
			for(var/turf/open/F in range(1, T))
				new /obj/effect/hotspot(F)
		if("widescatter")
			scatter_from(movables_on(T), 30)
		if("brute")
			for(var/mob/living/L in T)
				L.adjustBruteLoss(rand(20, 30))
				to_chat(L, span_userdanger("Czujesz, jakby coś rozrywało cię na kawałki!"))
		if("gib")
			for(var/mob/living/L in T)
				log_combat(L, src, "was gibbed by a telescience fault")
				L.gib()
		if("majormutate")
			for(var/mob/living/carbon/C in T)
				for(var/i in 1 to 5)
					C.easy_randmut(NEGATIVE + MINOR_NEGATIVE)
		if("mutatearea")
			visible_message(span_danger("Z [src] bije jasnozielony impuls!"))
			for(var/mob/living/carbon/C in range(5, T))
				C.easy_randmut(NEGATIVE + MINOR_NEGATIVE)
		if("fullscatter")
			var/datum/telesci_sector/here = sector || telesci_sector_of_turf(T, telesci_sectors_for(src))
			for(var/atom/movable/AM as anything in movables_on(T))
				var/turf/dest = here?.random_turf()
				if(dest)
					do_teleport(AM, dest, 0, no_effects = TRUE, channel = TELEPORT_CHANNEL_BLUESPACE)
		if("areascatter")
			var/list/around = list()
			for(var/atom/movable/AM in oview(5, T))
				if(!AM.anchored && !iseffect(AM) && !isobserver(AM) && !iscameramob(AM))
					around += AM
			scatter_from(around, 10)
		if("getrandom")
			var/datum/telesci_sector/from = sector || telesci_sector_of_turf(T, telesci_sectors_for(src))
			var/turf/random_turf = from?.random_turf()
			if(random_turf)
				for(var/atom/movable/AM as anything in movables_on(random_turf))
					do_teleport(AM, T, 0, no_effects = TRUE, channel = TELEPORT_CHANNEL_BLUESPACE)
		if("minorsummon")
			summon(1, sector)
		if("mediumsummon")
			summon(2, sector)
		if("majorsummon")
			summon(3, sector)

/obj/item/circuitboard/machine/telesci_pad
	name = "telepad (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/telesci_pad
	req_components = list(
		/obj/item/stack/ore/bluespace_crystal = 2,
		/obj/item/stock_parts/capacitor = 1,
		/obj/item/stack/sheet/glass = 1,
		/obj/item/stack/cable_coil = 1,
	)
	def_components = list(/obj/item/stack/ore/bluespace_crystal = /obj/item/stack/ore/bluespace_crystal/artificial)

/datum/design/board/telesci_pad
	name = "Projekt maszyny (telepad)"
	desc = "Płytka drukowana: telepad telenauki."
	id = "telesci_pad"
	build_path = /obj/item/circuitboard/machine/telesci_pad
	category = list("Teleportation Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

#undef TELESCI_PORTAL_LIFESPAN
