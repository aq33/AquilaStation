/*
	Efekty elektromagnetyczne (A42–A48) oraz energii i środowiska (A49–A58) (nauka, PR A, PRC5)
	Pomysły z Bay, SS14, Nova, vg, Goon, Polaris, Aurora, Scavstation, CHOMP, Unity, Monkestation i Austation,
	napisane od nowa na naszym systemie cech. Baterie działają tylko w zasięgu artefaktu (D10).
*/

/// Ogniwa w zasięgu artefaktu, także w APC, cyborgach i przedmiotach
/datum/xenoartifact_trait/proc/xenoa_cells_in_range()
	. = list()
	var/turf/center = xenoa_turf()
	if(!center)
		return
	for(var/atom/movable/thing in range(component_parent.target_range, center))
		. |= thing.GetAllContents(/obj/item/stock_parts/cell)

/// A42 Ładowanie ogniw
/datum/xenoartifact_trait/major/charging
	label_name = "Charging"
	label_desc = "Charging: artefakt iskrzy energią. Ładuje ogniwa w swoim zasięgu: w urządzeniach, cyborgach i APC."
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 36
	///Jaka część pojemności na aktywację
	var/fraction = 0.25

/datum/xenoartifact_trait/major/charging/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/obj/item/stock_parts/cell/cell as anything in xenoa_cells_in_range())
		cell.give(cell.maxcharge * fraction * xenoa_power())
		cell.update_icon()
	do_sparks(2, FALSE, component_parent.parent)

/// A43 Drenaż ogniw
/datum/xenoartifact_trait/major/charging/draining
	label_name = "Draining"
	label_desc = "Draining: artefakt łaknie energii. Wysysa ogniwa w swoim zasięgu."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	weight = 6
	conductivity = 33

/datum/xenoartifact_trait/major/charging/draining/trigger(datum/source, _priority, atom/override)
	if(_priority != priority && _priority)
		return FALSE
	for(var/obj/item/stock_parts/cell/cell as anything in xenoa_cells_in_range())
		cell.use(min(cell.charge, cell.maxcharge * fraction * xenoa_power()))
		cell.update_icon()
	for(var/mob/living/M in view(XENOA_TRAIT_BALLOON_HINT_DIST, xenoa_turf()))
		do_hint(M)
	return TRUE

/// A44 Naprawa syntetyków
/datum/xenoartifact_trait/major/repairing
	label_name = "Repairing"
	label_desc = "Repairing: artefakt wysyła mikroskopijne roboty naprawcze. Naprawia cyborgi i protezy celu."
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 9
	conductivity = 33
	var/amount = 15
	///Naprawia (1) albo psuje (-1)
	var/direction = 1

/datum/xenoartifact_trait/major/repairing/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/value = amount * xenoa_power()
	for(var/mob/living/victim as anything in xenoa_focus_living())
		if(iscyborg(victim))
			if(direction > 0)
				victim.heal_overall_damage(value, value)
			else
				victim.adjustBruteLoss(value)
		else if(iscarbon(victim))
			var/mob/living/carbon/carbon_victim = victim
			for(var/obj/item/bodypart/limb as anything in carbon_victim.bodyparts)
				if(!(limb.bodytype & BODYTYPE_ROBOTIC))
					continue
				if(direction > 0)
					limb.heal_damage(value, value, null, BODYTYPE_ROBOTIC)
				else
					limb.receive_damage(value, 0, 0, required_status = BODYTYPE_ROBOTIC)
			carbon_victim.updatehealth()
		do_sparks(1, FALSE, victim)
	xenoa_finish()

/// A45 Uszkadzanie syntetyków
/datum/xenoartifact_trait/major/repairing/corroding
	label_name = "Corroding"
	label_desc = "Corroding: artefakt pokrywa rdza. Uszkadza cyborgi i protezy celu."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 12
	conductivity = 30
	direction = -1

/// A46 Generator: przez 30 s zasila sieć kabla pod artefaktem
/datum/xenoartifact_trait/major/generating
	label_name = "Generating"
	label_desc = "Generating: artefakt mruczy jak transformator. Położony na kablu przez chwilę zasila sieć."
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 15
	conductivity = 36
	///Moc w watach
	var/power_output = 20000
	///Do kiedy działa
	var/active_until = 0

/datum/xenoartifact_trait/major/generating/Destroy(force)
	STOP_PROCESSING(SSobj, src)
	return ..()

/datum/xenoartifact_trait/major/generating/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	active_until = world.time + 30 SECONDS
	START_PROCESSING(SSobj, src)

/datum/xenoartifact_trait/major/generating/process(delta_time)
	if(world.time > active_until || !component_parent)
		return PROCESS_KILL
	var/obj/structure/cable/cable = locate(/obj/structure/cable) in xenoa_turf()
	if(cable && cable.invisibility <= 0)
		cable.add_avail(power_output * xenoa_power())

/// A47 Migotanie
/datum/xenoartifact_trait/major/flickering
	label_name = "Flickering"
	label_desc = "Flickering: artefakt zakłóca sieć oświetlenia. Światła wokół mrugają."
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 3
	conductivity = 39

/datum/xenoartifact_trait/major/flickering/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/obj/machinery/light/light in range(7, xenoa_turf()))
		INVOKE_ASYNC(light, TYPE_PROC_REF(/obj/machinery/light, flicker), rand(3, 8))

/// A48 Otwieracz: otwiera niezaryglowane drzwi w okolicy
/datum/xenoartifact_trait/major/unlocking
	label_name = "Unlocking"
	label_desc = "Unlocking: artefakt zna każdy zamek. Otwiera drzwi i śluzy wokół, jeśli nie są zaryglowane."
	xenoa_family = XENOA_FAMILY_ELECTROMAGNETIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 12
	conductivity = 39

/datum/xenoartifact_trait/major/unlocking/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/obj/machinery/door/airlock/door in range(component_parent.target_range + 2, xenoa_turf()))
		if(door.locked || !door.density)
			continue
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/machinery/door/airlock, open))
	xenoa_log(null, "otworzył drzwi")

/// A49 Grzanie powietrza (do 500 K)
/datum/xenoartifact_trait/major/heating
	label_name = "Heating"
	label_desc = "Heating: artefakt promieniuje ciepłem. Ogrzewa powietrze wokół siebie."
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 6
	conductivity = 39
	var/target_temperature = 500
	///Największa zmiana na aktywację
	var/max_step = 60

/datum/xenoartifact_trait/major/heating/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/open/center = xenoa_turf()
	if(!istype(center) || !center.air)
		return
	var/current = center.air.return_temperature()
	center.air.set_temperature(max(TCMB, current + clamp(target_temperature - current, -max_step, max_step) * xenoa_power()))
	center.air_update_turf()

/datum/xenoartifact_trait/major/heating/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("ogrzewać powietrze"))

/// A49 Chłodzenie powietrza (do 50 K)
/datum/xenoartifact_trait/major/heating/cooling
	label_name = "Heating Δ"
	label_desc = "Heating Δ: artefakt pochłania ciepło. Chłodzi powietrze wokół siebie."
	target_temperature = 50
	conductivity = 36

/datum/xenoartifact_trait/major/heating/cooling/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("chłodzić powietrze"))

/// A50 Emisja gazu: bezpieczne gazy, rodzaj losowany na artefakt
/datum/xenoartifact_trait/major/venting
	label_name = "Venting"
	label_desc = "Venting: artefakt syczy. Wytwarza gaz z niczego."
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 9
	conductivity = 39
	var/list/gases = list(GAS_O2, GAS_N2, GAS_CO2, GAS_NITROUS)
	var/gas
	var/moles = 20

/datum/xenoartifact_trait/major/venting/New(atom/_parent)
	gas = pick(gases)
	return ..()

/datum/xenoartifact_trait/major/venting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/open/center = xenoa_turf()
	if(!istype(center))
		return
	center.atmos_spawn_air("[gas]=[moles * xenoa_power()];TEMP=[T20C]")
	playsound(center, 'sound/effects/spray.ogg', 40, TRUE)

/datum/xenoartifact_trait/major/venting/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_RANDOMISED, XENOA_TRAIT_HINT_TWIN_VARIANT("wytwarzać tlen, azot, dwutlenek węgla albo podtlenek azotu"))

/// A50 Emisja gazu: gazy palne
/datum/xenoartifact_trait/major/venting/flammable
	label_name = "Venting Δ"
	label_desc = "Venting Δ: artefakt syczy i pachnie spalenizną. Wytwarza palny gaz z niczego."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	conductivity = 42
	gases = list(GAS_PLASMA, GAS_TRITIUM, GAS_H2)
	moles = 10

/datum/xenoartifact_trait/major/venting/flammable/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_RANDOMISED, XENOA_TRAIT_HINT_TWIN_VARIANT("wytwarzać plazmę, tryt albo wodór"))

/// A51 Źródło odczynnika: kałuża losowej chemii
/datum/xenoartifact_trait/major/wellspring
	label_name = "Wellspring"
	label_desc = "Wellspring: z artefaktu sączy się ciecz. Wylewa kałużę losowej chemii."
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 12
	conductivity = 42
	var/list/reagents_list = list(/datum/reagent/water = 20, /datum/reagent/consumable/milk = 10, /datum/reagent/consumable/space_cola = 10, /datum/reagent/consumable/honey = 5, /datum/reagent/space_cleaner = 10, /datum/reagent/lube = 5, /datum/reagent/fuel = 5, /datum/reagent/medicine/salglu_solution = 5, /datum/reagent/medicine/omnizine = 1)
	var/amount = 100

/datum/xenoartifact_trait/major/wellspring/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	if(!center)
		return
	center.add_liquid_list(list((pickweight(reagents_list)) = amount * xenoa_power()), FALSE, T20C)
	playsound(center, 'sound/effects/slosh.ogg', 40, TRUE)

/// A52 Przemiana otoczenia: podłogi (wariant losowany na artefakt)
/datum/xenoartifact_trait/major/terraforming
	label_name = "Terraforming"
	label_desc = "Terraforming: artefakt przerabia materię wokół. Zamienia podłogi w inne."
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 15
	conductivity = 42
	var/list/floor_options = list(/turf/open/floor/engine/cult, /turf/open/floor/bronze, /turf/open/floor/grass, /turf/open/floor/wood, /turf/open/floor/carpet)
	var/floor_type
	var/radius = 2

/datum/xenoartifact_trait/major/terraforming/New(atom/_parent)
	floor_type = pick(floor_options)
	return ..()

/datum/xenoartifact_trait/major/terraforming/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/turf/open/floor/tile in range(radius, xenoa_turf()))
		if(tile.type == floor_type || istype(tile, /turf/open/floor/engine) && !istype(tile, /turf/open/floor/engine/cult))
			continue
		tile.ChangeTurf(floor_type, flags = CHANGETURF_INHERIT_AIR)

/datum/xenoartifact_trait/major/terraforming/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_RANDOMISED, XENOA_TRAIT_HINT_TWIN_VARIANT("zmieniać podłogi"))

/// A52 Przemiana otoczenia: ściany (zmienia mapę okrętu)
/datum/xenoartifact_trait/major/terraforming/walls
	label_name = "Terraforming Δ"
	label_desc = "Terraforming Δ: artefakt przerabia materię wokół. Zamienia ściany w ściany kultu albo mosiądz."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	conductivity = 45
	floor_options = list(/turf/closed/wall/mineral/cult, /turf/closed/wall/mineral/bronze)

/datum/xenoartifact_trait/major/terraforming/walls/trigger(datum/source, _priority, atom/override)
	if(_priority != priority && _priority)
		return FALSE
	for(var/turf/closed/wall/wall in range(radius, xenoa_turf()))
		if(wall.type == floor_type || istype(get_area(wall), /area/shuttle))
			continue
		wall.ChangeTurf(floor_type)
	xenoa_log(null, "zamienił ściany")
	for(var/mob/living/M in view(XENOA_TRAIT_BALLOON_HINT_DIST, xenoa_turf()))
		do_hint(M)
	return TRUE

/datum/xenoartifact_trait/major/terraforming/walls/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_RANDOMISED, XENOA_TRAIT_HINT_TWIN_VARIANT("zmieniać ściany"))

/// A53 Poltergeist
/datum/xenoartifact_trait/major/poltergeist
	label_name = "Poltergeist"
	label_desc = "Poltergeist: wokół artefaktu krąży niewidzialna siła. Rzuca okolicznymi przedmiotami w ludzi."
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 18
	conductivity = 42

/datum/xenoartifact_trait/major/poltergeist/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	var/list/victims = xenoa_living_in_range(5)
	var/thrown = 0
	for(var/obj/item/thing in range(3, center))
		if(thing == component_parent.parent || thing.anchored || thing.w_class > WEIGHT_CLASS_NORMAL || !isturf(thing.loc))
			continue
		var/atom/target = length(victims) ? pick(victims) : get_ranged_target_turf(thing, pick(GLOB.alldirs), 4)
		thing.throw_at(target, 5, 2)
		if(++thrown >= 4)
			break

/// A54 Ożywienie przedmiotów: jeden przedmiot staje się mimikiem
/datum/xenoartifact_trait/major/animating
	label_name = "Animating"
	label_desc = "Animating: artefakt tchnie życie w martwe przedmioty. Jeden z nich ożywa i atakuje."
	xenoa_family = XENOA_FAMILY_ENVIRONMENT
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 21
	conductivity = 42

/datum/xenoartifact_trait/major/animating/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/list/options = list()
	for(var/obj/item/thing in range(3, xenoa_turf()))
		if(thing == component_parent.parent || !isturf(thing.loc) || thing.GetComponent(/datum/component/xenoartifact) || is_type_in_typecache(thing, GLOB.animatable_blacklist))
			continue
		options += thing
	if(!length(options))
		return
	var/obj/item/chosen = pick(options)
	new /mob/living/basic/mimic/copy(get_turf(chosen), chosen, null)

/// A55 Portal: krótkotrwała para portali w losowe miejsce w okolicy
/datum/xenoartifact_trait/major/portalling
	label_name = "Portalling"
	label_desc = "Portalling: artefakt rozdziera przestrzeń. Otwiera na chwilę parę portali."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 24
	conductivity = 42

/datum/xenoartifact_trait/major/portalling/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	var/list/destinations = list()
	for(var/turf/open/floor/tile in range(10, center))
		if(get_dist(tile, center) > 3 && !is_blocked_turf(tile, TRUE))
			destinations += tile
	if(!length(destinations))
		return
	var/turf/start = get_step(center, pick(GLOB.cardinals))
	if(!isopenturf(start) || is_blocked_turf(start, TRUE))
		start = center
	create_portal_pair(start, pick(destinations), null, 30 SECONDS)

/// A56 Przetasowanie: istoty wokół zamieniają się miejscami
/datum/xenoartifact_trait/major/shuffling
	label_name = "Shuffling"
	label_desc = "Shuffling: artefakt tasuje przestrzeń. Istoty wokół zamieniają się miejscami."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	weight = 27
	conductivity = 42

/datum/xenoartifact_trait/major/shuffling/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/list/victims = list()
	for(var/mob/living/victim as anything in xenoa_living_in_range(5))
		if(!victim.buckled && !victim.anchored && isturf(victim.loc))
			victims += victim
	if(length(victims) < 2)
		return
	var/list/places = list()
	for(var/mob/living/victim as anything in victims)
		places += get_turf(victim)
	shuffle_inplace(places)
	for(var/i in 1 to length(victims))
		var/mob/living/victim = victims[i]
		do_sparks(2, FALSE, victim)
		victim.forceMove(places[i])

/// A57 Przywołanie: zapamiętuje cel i po 20 s ściąga go z powrotem do artefaktu
/datum/xenoartifact_trait/major/recalling
	label_name = "Recalling"
	label_desc = "Recalling: artefakt zapamiętuje dotykającego i po chwili ściąga go z powrotem do siebie."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_SAFE
	weight = 30
	conductivity = 39

/datum/xenoartifact_trait/major/recalling/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		to_chat(victim, "<span class='warning'>Czujesz, że [component_parent.parent] cię zapamiętał.</span>")
		addtimer(CALLBACK(src, PROC_REF(recall), WEAKREF(victim)), 20 SECONDS)
	xenoa_finish()

/datum/xenoartifact_trait/major/recalling/proc/recall(datum/weakref/victim_ref)
	var/mob/living/victim = victim_ref?.resolve()
	var/turf/center = xenoa_turf()
	if(!victim || !center || victim.z != center.z || get_dist(victim, center) > 30)
		return
	do_teleport(victim, center, 1, channel = TELEPORT_CHANNEL_BLUESPACE)
	to_chat(victim, "<span class='warning'>Artefakt ściąga cię z powrotem!</span>")

/datum/status_effect/xenoa_buff/invisible
	id = "xenoa_invisible"
	duration = 15 SECONDS
	start_message = "<span class='notice'>Twoje ciało staje się przezroczyste.</span>"
	end_message = "<span class='notice'>Znowu cię widać.</span>"

/datum/status_effect/xenoa_buff/invisible/on_apply()
	animate(owner, alpha = 25, time = 1 SECONDS)
	return ..()

/datum/status_effect/xenoa_buff/invisible/on_remove()
	animate(owner, alpha = 255, time = 1 SECONDS)
	return ..()

/// A58 Niewidzialność
/datum/xenoartifact_trait/major/transparent
	label_name = "Transparent"
	label_desc = "Transparent: artefakt jest prawie niewidoczny. Cel przez chwilę też."
	xenoa_family = XENOA_FAMILY_BLUESPACE
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 3
	conductivity = 42

/datum/xenoartifact_trait/major/transparent/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/victim as anything in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_buff/invisible, 15 SECONDS * xenoa_power())
	xenoa_finish()
