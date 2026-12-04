// AQUILA - wykopaliska (nauka, PR B, XA5): głazy z dużymi artefaktami na planetach (D21: 1–3 na planetę).
// Pomysł z Baystation12 (code/modules/xenoarchaeology/boulder.dm i finds: autokloner, obcy replikator, giga wiertło,
// poduszkowiec, AGPLv3) oraz Polaris/CHOMP (głodny posąg) i Nova Sector (kryształ bluespace, kryształ energii).
// Głaz skuwa się tak samo jak dziwną skałę, ale głębiej i jest kruchy: bez pola zawieszenia znalezisko rozsypuje się
// w połowie przypadków (D20). Rodzaj dużego artefaktu zależy od typu planety. Kod napisany od nowa i uproszczony:
// duże artefakty to struktury z jednym, prostym działaniem.
// Sprite'y głazów i artefaktów: Nova Sector xenoarchartifacts (CC-BY-SA 3.0) w aquila/icons/obj/excavation/boulders.dmi.

/// Głazy leżące na ziemi (licznik anomalii)
GLOBAL_LIST_EMPTY(excavation_boulders)

/obj/structure/excavation_boulder
	name = "głaz"
	desc = "Wielki głaz o dziwnej, warstwowej strukturze. W środku tkwi coś dużego. Jest kruchy: zanim się go odsłoni, warto rozstawić pole zawieszenia."
	icon = 'aquila/icons/obj/excavation/boulders.dmi'
	icon_state = "boulder1"
	density = TRUE
	anchored = FALSE
	max_integrity = 500
	/// Planeta, z której pochodzi głaz (misja Wykopaliska)
	var/datum/weakref/origin_planet

/obj/structure/excavation_boulder/Initialize(mapload, artifact_type)
	. = ..()
	icon_state = "boulder[rand(1, 4)]"
	// Połowa głazów kryje zwykły artefakt zamiast dużego (Nova: połowa żył to głaz z artefaktem)
	var/find = artifact_type
	if(!find || prob(50))
		find = /obj/item/xenoartifact
	AddComponent(/datum/component/excavatable, find, rand(60, 120), rand(5, 15), 0, TRUE)
	RegisterSignal(src, COMSIG_EXCAVATION_REVEALED, PROC_REF(on_revealed))
	GLOB.excavation_boulders += src

/obj/structure/excavation_boulder/Destroy()
	GLOB.excavation_boulders -= src
	return ..()

/obj/structure/excavation_boulder/proc/on_revealed(datum/source, atom/movable/found, mob/user)
	SIGNAL_HANDLER
	excavation_mark_origin(found, origin_planet?.resolve(), TRUE)

/turf/closed/mineral/drop_excavation_boulder(obj/structure/overmap/planet/planet)
	GLOB.excavation_boulder_walls -= src
	var/obj/structure/excavation_boulder/boulder = new(src, excavation_boulder)
	if(planet)
		boulder.origin_planet = WEAKREF(planet)

// ---------------------------------------------------------------- jakie artefakty na jakich planetach

/datum/planet_type/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/replicator,
		/obj/structure/excavation_artifact/autocloner,
		/obj/structure/excavation_artifact/bluespace_crystal,
	)

/datum/planet_type/gas_giant/get_excavation_artifacts()
	return null

/datum/planet_type/lava/get_excavation_artifacts()
	return list(
		/obj/machinery/power/excavation_power_crystal,
		/obj/structure/constructshell,
		/obj/structure/excavation_artifact/gigadrill,
	)

/datum/planet_type/ice/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/bluespace_crystal,
		/obj/structure/excavation_artifact/hungry_statue,
	)

/datum/planet_type/desert/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/gigadrill,
		/obj/vehicle/ridden/space/speedbike/excavation,
		/obj/structure/excavation_artifact/replicator,
	)

/datum/planet_type/sand/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/gigadrill,
		/obj/vehicle/ridden/space/speedbike/excavation,
		/obj/structure/excavation_artifact/replicator,
	)

/datum/planet_type/rock/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/gigadrill,
		/obj/machinery/power/excavation_power_crystal,
		/obj/structure/excavation_artifact/replicator,
	)

/datum/planet_type/waste/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/gigadrill,
		/obj/vehicle/ridden/space/speedbike/excavation,
		/obj/structure/excavation_artifact/hungry_statue,
	)

/datum/planet_type/battlefield/get_excavation_artifacts()
	return list(
		/obj/vehicle/ridden/space/speedbike/excavation,
		/obj/structure/constructshell,
		/obj/structure/excavation_artifact/gigadrill,
	)

/datum/planet_type/jungle/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/autocloner,
		/obj/structure/excavation_artifact/replicator,
	)

/datum/planet_type/beach/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/autocloner,
		/obj/structure/excavation_artifact/replicator,
	)

/datum/planet_type/water/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/autocloner,
		/obj/structure/excavation_artifact/replicator,
	)

/datum/planet_type/moon/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/replicator,
		/obj/structure/excavation_artifact/bluespace_crystal,
		/obj/vehicle/ridden/space/speedbike/excavation,
	)

/datum/planet_type/asteroid/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/bluespace_crystal,
		/obj/machinery/power/excavation_power_crystal,
		/obj/vehicle/ridden/space/speedbike/excavation,
	)

/datum/planet_type/dwarf/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/replicator,
		/obj/structure/excavation_artifact/bluespace_crystal,
	)

/datum/planet_type/shrouded/get_excavation_artifacts()
	return list(
		/obj/structure/excavation_artifact/hungry_statue,
		/obj/structure/constructshell,
	)

// ---------------------------------------------------------------- duże artefakty

/obj/structure/excavation_artifact
	name = "duży artefakt"
	desc = "Wielka konstrukcja obcej roboty."
	icon = 'aquila/icons/obj/excavation/boulders.dmi'
	icon_state = "artifact_1"
	density = TRUE
	anchored = FALSE
	max_integrity = 400
	item_price = 4000

/// Autokloner: co kilka minut wydaje z siebie zwierzę, rzadziej potwora (Bay)
/obj/structure/excavation_artifact/autocloner
	name = "autokloner"
	desc = "Wielka, pulsująca komora pełna mętnej cieczy. Coś w niej rośnie."
	icon_state = "artifact_3"
	/// Wydaje groźne stwory zamiast zwierząt gospodarskich
	var/hostile = FALSE
	/// Kiedy następny stwór
	var/next_spawn = 0
	/// Żyjące stwory z tej komory (limit)
	var/list/spawned = list()
	var/static/list/friendly_types = list(
		/mob/living/basic/cow,
		/mob/living/basic/chicken,
		/mob/living/basic/goat,
		/mob/living/basic/pet/dog/corgi,
		/mob/living/basic/mouse,
	)
	var/static/list/hostile_types = list(
		/mob/living/basic/carp,
		/mob/living/basic/bear,
	)

/obj/structure/excavation_artifact/autocloner/Initialize(mapload)
	. = ..()
	hostile = prob(30)
	next_spawn = world.time + rand(3, 6) MINUTES
	START_PROCESSING(SSobj, src)

/obj/structure/excavation_artifact/autocloner/Destroy()
	STOP_PROCESSING(SSobj, src)
	spawned = null
	return ..()

/obj/structure/excavation_artifact/autocloner/process(delta_time)
	if(world.time < next_spawn)
		return
	next_spawn = world.time + rand(3, 6) MINUTES
	for(var/datum/weakref/ref as anything in spawned)
		var/mob/living/creature = ref.resolve()
		if(QDELETED(creature) || creature.stat == DEAD)
			spawned -= ref
	if(length(spawned) >= 4)
		return
	var/creature_type = pick(hostile ? hostile_types : friendly_types)
	var/mob/living/creature = new creature_type(get_turf(src))
	spawned += WEAKREF(creature)
	visible_message(span_warning("Komora [src] otwiera się z sykiem i wypada z niej [creature.name]!"))
	playsound(src, 'sound/effects/splat.ogg', 50, TRUE)

/// Obcy replikator: włożony przedmiot zamienia w coś innego (Bay)
/obj/structure/excavation_artifact/replicator
	name = "obcy replikator"
	desc = "Maszyna z wlotem na przedmioty i kilkoma migoczącymi światłami. Coś do niej włożysz, coś innego wyjdzie."
	icon_state = "replicator"
	COOLDOWN_DECLARE(replicate_cooldown)
	var/static/list/possible_outputs = list(
		/obj/item/crowbar,
		/obj/item/wrench,
		/obj/item/screwdriver,
		/obj/item/wirecutters,
		/obj/item/multitool,
		/obj/item/flashlight,
		/obj/item/stock_parts/cell/high,
		/obj/item/stock_parts/manipulator/nano,
		/obj/item/stock_parts/scanning_module/adv,
		/obj/item/stack/sheet/iron/ten,
		/obj/item/stack/sheet/glass,
		/obj/item/toy/plush/carpplushie,
		/obj/item/food/candy,
		/obj/item/coin/silver,
		/obj/item/excavation_glowing_crystal,
	)

/obj/structure/excavation_artifact/replicator/attackby(obj/item/I, mob/living/user, params)
	if(user.combat_mode || I.w_class > WEIGHT_CLASS_NORMAL || (I.item_flags & ABSTRACT))
		return ..()
	// Replikator niszczy wkład: bez żywych istot w środku (pAI, MMI, kamień dusz) i bez rzeczy niezniszczalnych
	if((I.resistance_flags & INDESTRUCTIBLE) || (locate(/mob) in I.GetAllContents()))
		balloon_alert(user, "maszyna to odrzuca")
		return
	if(!COOLDOWN_FINISHED(src, replicate_cooldown))
		balloon_alert(user, "jeszcze pracuje")
		return
	if(!user.transferItemToLoc(I, src))
		return
	COOLDOWN_START(src, replicate_cooldown, 10 SECONDS)
	icon_state = "replicator_active"
	user.visible_message(span_notice("[user] wkłada [I] do [src]."), span_notice("Wkładasz [I] do [src]. Maszyna zaczyna buczeć."))
	addtimer(CALLBACK(src, PROC_REF(replicate), I), 5 SECONDS)

/obj/structure/excavation_artifact/replicator/proc/replicate(obj/item/I)
	icon_state = initial(icon_state)
	if(QDELETED(src))
		return
	if(!QDELETED(I))
		qdel(I)
	var/output_type = pick(possible_outputs)
	var/obj/item/output = new output_type(get_turf(src))
	playsound(src, 'sound/machines/ding.ogg', 50, TRUE)
	visible_message(span_notice("[src] wyrzuca z siebie [output.name]."))

/// Giga wiertło: popychane włączone wiertło kruszy skałę, w którą wjedzie (Bay)
/obj/structure/excavation_artifact/gigadrill
	name = "giga wiertło"
	desc = "Ciężka maszyna z wielkim wiertłem z przodu. Włączona kruszy każdą skałę, w którą się ją wepchnie."
	icon_state = "artifact_7"
	var/active = FALSE

/obj/structure/excavation_artifact/gigadrill/examine(mob/user)
	. = ..()
	. += span_notice("Jest [active ? "włączone" : "wyłączone"]. Pusta ręka je przełącza.")

/obj/structure/excavation_artifact/gigadrill/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(.)
		return
	active = !active
	icon_state = active ? "artifact_7_active" : initial(icon_state)
	balloon_alert(user, active ? "włączone" : "wyłączone")
	playsound(src, 'sound/machines/click.ogg', 50, TRUE)

/obj/structure/excavation_artifact/gigadrill/Bump(atom/A)
	. = ..()
	if(!active || !istype(A, /turf/closed/mineral))
		return
	var/turf/closed/mineral/rock = A
	playsound(src, 'sound/weapons/drill.ogg', 50, TRUE)
	rock.gets_drilled()

/// Głodny posąg: gdy nikt na niego nie patrzy, pełznie do ludzi i wysysa z nich krew (Polaris hungry_statue)
/obj/structure/excavation_artifact/hungry_statue
	name = "głodny posąg"
	desc = "Kamienny posąg istoty o pustych oczach. Masz wrażenie, że stał przed chwilą gdzie indziej."
	icon_state = "artifact_9"
	max_integrity = 800

/obj/structure/excavation_artifact/hungry_statue/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/structure/excavation_artifact/hungry_statue/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/// Czy ktoś przytomny i widzący patrzy na posąg
/obj/structure/excavation_artifact/hungry_statue/proc/is_observed()
	for(var/mob/living/watcher in viewers(7, src))
		if(watcher.client && watcher.stat == CONSCIOUS && !is_blind(watcher))
			return TRUE
	return FALSE

/obj/structure/excavation_artifact/hungry_statue/process(delta_time)
	if(anchored || !isturf(loc) || is_observed())
		return
	var/mob/living/carbon/human/victim
	var/best = 8
	for(var/mob/living/carbon/human/H in view(7, src))
		if(H.stat == DEAD || (NOBLOOD in H.dna?.species?.species_traits))
			continue
		var/distance = get_dist(src, H)
		if(distance < best)
			best = distance
			victim = H
	if(!victim)
		return
	if(best > 1)
		step_towards(src, victim)
		return
	victim.blood_volume = max(0, victim.blood_volume - 10)
	to_chat(victim, span_danger("Czujesz ostry ból, jakby coś wbiło ci się w szyję!"))

/// Kryształ bluespace: dotyk przerzuca w losowe miejsce obok, kilofem można z niego wyłupać kryształy (Nova)
/obj/structure/excavation_artifact/bluespace_crystal
	name = "wielki kryształ bluespace"
	desc = "Ogromny, migoczący kryształ. Przestrzeń wokół niego lekko faluje. Kilofem dałoby się odłupać z niego kawałki."
	icon_state = "artifact_11"
	light_range = 3
	light_color = "#5080ff"
	/// Ile kawałków jeszcze się odłupie
	var/shards = 4
	COOLDOWN_DECLARE(teleport_cooldown)

/obj/structure/excavation_artifact/bluespace_crystal/Initialize(mapload)
	. = ..()
	shards = rand(3, 5)
	set_light(3, 1, "#5080ff")

/obj/structure/excavation_artifact/bluespace_crystal/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || !COOLDOWN_FINISHED(src, teleport_cooldown))
		return
	COOLDOWN_START(src, teleport_cooldown, 5 SECONDS)
	to_chat(user, span_warning("Dotykasz kryształu i świat wokół ciebie się przesuwa!"))
	do_teleport(user, get_turf(user), 8, asoundin = 'sound/effects/phasein.ogg', channel = TELEPORT_CHANNEL_BLUESPACE)

/obj/structure/excavation_artifact/bluespace_crystal/attackby(obj/item/I, mob/living/user, params)
	if(I.tool_behaviour != TOOL_MINING || user.combat_mode)
		return ..()
	to_chat(user, span_notice("Zaczynasz odłupywać kawałek kryształu."))
	if(!I.use_tool(src, user, 3 SECONDS, volume = 50))
		return
	new /obj/item/stack/ore/bluespace_crystal(get_turf(user))
	shards--
	if(shards > 0)
		to_chat(user, span_notice("Odłupujesz kawałek kryształu bluespace."))
		return
	visible_message(span_warning("[src] pęka i rozsypuje się w migoczący pył."))
	qdel(src)

/// Kryształ energii: przykręcony na węźle kabla zasila sieć (Nova artifact_power_crystal, SS14 GenerateEnergy)
/obj/machinery/power/excavation_power_crystal
	name = "wielki kryształ energii"
	desc = "Ogromny kryształ, w którym drga uwięziona energia. Przykręcony nad węzłem kabla zasila sieć."
	icon = 'aquila/icons/obj/excavation/boulders.dmi'
	icon_state = "artifact_12"
	density = TRUE
	anchored = FALSE
	use_power = NO_POWER_USE
	item_price = 4000
	/// Ile watów daje
	var/power_output = 30000

/obj/machinery/power/excavation_power_crystal/Initialize(mapload)
	. = ..()
	power_output = rand(20, 50) * 1000
	if(anchored)
		connect_to_network()

/obj/machinery/power/excavation_power_crystal/examine(mob/user)
	. = ..()
	. += span_notice("Daje około [display_power(power_output)]. [anchored ? "Jest przykręcony." : "Przykręć go kluczem nad węzłem kabla."]")

/obj/machinery/power/excavation_power_crystal/wrench_act(mob/living/user, obj/item/I)
	. = TRUE
	if(!I.use_tool(src, user, 2 SECONDS, volume = 50))
		return
	anchored = !anchored
	if(anchored)
		connect_to_network()
	else
		disconnect_from_network()
	balloon_alert(user, anchored ? "przykręcono" : "odkręcono")

/obj/machinery/power/excavation_power_crystal/process(delta_time)
	if(anchored && powernet)
		add_avail(power_output)

/// Poduszkowiec obcych: mały pojazd, który lata też w próżni (Bay hoverpod)
/obj/vehicle/ridden/space/speedbike/excavation
	name = "poduszkowiec obcych"
	desc = "Niewielki pojazd obcej roboty unoszący się nad ziemią. Lata także w próżni."
	color = "#a0ffc0"
	item_price = 4000
