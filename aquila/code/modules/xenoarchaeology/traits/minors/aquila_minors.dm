/*
	Nowe właściwości (minory) z innych kodów (nauka, PR A, PRC5, A.10)
	Pomysły z Austation (stary Bee), SS14 (Nyanotrasen), Goon, Polaris, Monkestation, Fernflower, Bay, Archangel i STALKER,
	napisane od nowa na naszym systemie cech. Impuls globalny jest groźny, więc rzadszy (D65).
*/

/// Rozsynchronizowany: co jakiś czas znika na kilka sekund
/datum/xenoartifact_trait/minor/desynced
	material_desc = "migoczący"
	label_name = "Desynced"
	label_desc = "Desynced: artefakt nie nadąża za resztą świata. Co jakiś czas znika na kilka sekund."
	flags = XENOA_TRAITS_ALL
	weight = 5
	conductivity = 10
	var/blink_timer

/datum/xenoartifact_trait/minor/desynced/register_parent(datum/source)
	. = ..()
	schedule_blink()

/datum/xenoartifact_trait/minor/desynced/remove_parent(datum/source, pensive)
	deltimer(blink_timer)
	blink_timer = null
	var/atom/movable/movable = component_parent?.parent
	if(movable)
		movable.alpha = 255
		movable.mouse_opacity = MOUSE_OPACITY_ICON
	return ..()

/datum/xenoartifact_trait/minor/desynced/proc/schedule_blink()
	blink_timer = addtimer(CALLBACK(src, PROC_REF(blink_out)), rand(20, 40) SECONDS, TIMER_STOPPABLE)

/datum/xenoartifact_trait/minor/desynced/proc/blink_out()
	var/atom/movable/movable = component_parent?.parent
	if(!movable)
		return
	movable.alpha = 0
	movable.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blink_timer = addtimer(CALLBACK(src, PROC_REF(blink_in)), 3 SECONDS, TIMER_STOPPABLE)

/datum/xenoartifact_trait/minor/desynced/proc/blink_in()
	var/atom/movable/movable = component_parent?.parent
	if(!movable)
		return
	movable.alpha = 255
	movable.mouse_opacity = MOUSE_OPACITY_ICON
	schedule_blink()

/datum/xenoartifact_trait/minor/desynced/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_MATERIAL, XENOA_TRAIT_HINT_APPEARANCE("Artefakt co jakiś czas znika."))

/// Opóźniony: cechy działają kilka sekund po aktywacji
/datum/xenoartifact_trait/minor/delayed
	label_name = "Delayed"
	label_desc = "Delayed: artefakt reaguje z opóźnieniem. Po aktywacji cicho buczy, a działa dopiero po kilku sekundach."
	flags = XENOA_TRAITS_ALL
	weight = 10
	conductivity = 10
	var/delay = 3 SECONDS

/datum/xenoartifact_trait/minor/delayed/register_parent(datum/source)
	. = ..()
	if(component_parent)
		component_parent.trigger_delay += delay

/datum/xenoartifact_trait/minor/delayed/remove_parent(datum/source, pensive)
	if(component_parent)
		component_parent.trigger_delay = max(component_parent.trigger_delay - delay, 0)
	return ..()

/datum/xenoartifact_trait/minor/delayed/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_SOUND("ciche buczenie po aktywacji"))

/// Zapętlony: sam się doładowuje i wzmacnia kolejne aktywacje
/datum/xenoartifact_trait/minor/looped
	label_name = "Looped"
	label_desc = "Looped: energia krąży w artefakcie w pętli. Czasem po aktywacji od razu jest gotowy do następnej."
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_EXTRA_SAFE
	weight = 15
	conductivity = 10

/datum/xenoartifact_trait/minor/looped/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	component_parent.trait_strength = min(component_parent.trait_strength + 5, XENOA_TRAIT_STRENGTH_STRONG)
	if(prob(25))
		addtimer(CALLBACK(component_parent, TYPE_PROC_REF(/datum/component/xenoartifact, reset_timer)), 1)

/// Przenikający: przelatuje przez ściany, stoły i kraty
/datum/xenoartifact_trait/minor/phasing
	material_desc = "półprzezroczysty"
	label_name = "Phasing"
	label_desc = "Phasing: artefakt jest tylko w połowie w naszym świecie. Rzucony przelatuje przez ściany i inne przeszkody."
	flags = XENOA_TRAITS_ALL
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	weight = 20
	conductivity = 10
	var/added_flags = PASSTABLE | PASSGLASS | PASSGRILLE | PASSCLOSEDTURF | PASSMACHINE | PASSSTRUCTURE
	var/old_flags = 0

/datum/xenoartifact_trait/minor/phasing/register_parent(datum/source)
	. = ..()
	var/atom/movable/movable = component_parent?.parent
	if(!istype(movable))
		return
	old_flags = movable.pass_flags
	movable.pass_flags |= added_flags

/datum/xenoartifact_trait/minor/phasing/remove_parent(datum/source, pensive)
	var/atom/movable/movable = component_parent?.parent
	if(istype(movable))
		movable.pass_flags = old_flags
	return ..()

/datum/xenoartifact_trait/minor/phasing/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_MATERIAL)

/// Schowek: ma ukryty schowek na drobiazgi
/datum/xenoartifact_trait/minor/storing
	label_name = "Storing"
	label_desc = "Storing: artefakt jest w środku większy niż na zewnątrz. Mieści kilka drobiazgów."
	flags = XENOA_TRAITS_ALL
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	weight = 25
	conductivity = 10
	var/datum/component/storage/storage

/datum/xenoartifact_trait/minor/storing/register_parent(datum/source)
	. = ..()
	var/atom/movable/movable = component_parent?.parent
	if(!isitem(movable) || movable.GetComponent(/datum/component/storage))
		return
	storage = movable.AddComponent(/datum/component/storage/concrete)
	storage.max_items = 5
	storage.max_w_class = WEIGHT_CLASS_SMALL
	storage.max_combined_w_class = 10

/datum/xenoartifact_trait/minor/storing/remove_parent(datum/source, pensive)
	if(storage)
		var/atom/movable/movable = component_parent?.parent
		var/turf/drop = get_turf(movable)
		for(var/atom/movable/stored in storage.real_location())
			stored.forceMove(drop)
		QDEL_NULL(storage)
	return ..()

/datum/xenoartifact_trait/minor/storing/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_INHAND)

/// Naczynie: pojemnik na 120 jednostek chemii
/datum/xenoartifact_trait/minor/vessel
	material_desc = "wydrążony"
	label_name = "Vessel"
	label_desc = "Vessel: artefakt jest pusty w środku. Można do niego wlać do 120 jednostek chemii."
	flags = XENOA_TRAITS_ALL
	weight = 30
	conductivity = 10
	var/made_reagents = FALSE

/datum/xenoartifact_trait/minor/vessel/register_parent(datum/source)
	. = ..()
	var/atom/movable/movable = component_parent?.parent
	if(!movable || movable.reagents)
		return
	movable.create_reagents(120, OPENCONTAINER)
	made_reagents = TRUE

/datum/xenoartifact_trait/minor/vessel/remove_parent(datum/source, pensive)
	var/atom/movable/movable = component_parent?.parent
	if(made_reagents && movable)
		QDEL_NULL(movable.reagents)
	made_reagents = FALSE
	return ..()

/datum/xenoartifact_trait/minor/vessel/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_MATERIAL)

/// Pocący się: przy aktywacji poci się krwią, a przyłożone naczynie napełnia się odczynnikiem
/datum/xenoartifact_trait/minor/sweating
	material_desc = "wilgotny"
	label_name = "Sweating"
	label_desc = "Sweating: artefakt się poci. Przyłożone otwarte naczynie powoli się napełnia, a przy aktywacji kapie krew."
	flags = XENOA_TRAITS_ALL
	weight = 35
	conductivity = 10
	var/list/reagent_options = list(/datum/reagent/water, /datum/reagent/consumable/sugar, /datum/reagent/medicine/salglu_solution, /datum/reagent/toxin, /datum/reagent/consumable/ethanol, /datum/reagent/blood)
	var/reagent_type
	COOLDOWN_DECLARE(sweat_cooldown)

/datum/xenoartifact_trait/minor/sweating/New(atom/_parent)
	reagent_type = pick(reagent_options)
	return ..()

/datum/xenoartifact_trait/minor/sweating/register_parent(datum/source)
	. = ..()
	if(component_parent?.parent)
		RegisterSignal(component_parent.parent, COMSIG_PARENT_ATTACKBY, PROC_REF(on_attackby), TRUE)

/datum/xenoartifact_trait/minor/sweating/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, COMSIG_PARENT_ATTACKBY)
	return ..()

/datum/xenoartifact_trait/minor/sweating/proc/on_attackby(datum/source, obj/item/item, mob/living/user, params)
	SIGNAL_HANDLER

	if(!istype(item, /obj/item/reagent_containers) || !item.is_refillable())
		return
	if(!COOLDOWN_FINISHED(src, sweat_cooldown))
		to_chat(user, "<span class='warning'>[component_parent.parent] jest teraz suchy.</span>")
		return COMPONENT_NO_AFTERATTACK
	COOLDOWN_START(src, sweat_cooldown, 20 SECONDS)
	item.reagents.add_reagent(reagent_type, 5)
	to_chat(user, "<span class='notice'>Zbierasz do [item] kilka kropli potu artefaktu.</span>")
	return COMPONENT_NO_AFTERATTACK

/datum/xenoartifact_trait/minor/sweating/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	if(center)
		new /obj/effect/decal/cleanable/blood/drip(center)

/datum/xenoartifact_trait/minor/sweating/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_MATERIAL, XENOA_TRAIT_HINT_RANDOMISED)

/// Narzędzie: działa jak losowe narzędzie albo broń biała
/datum/xenoartifact_trait/minor/tooled
	label_name = "Tooled"
	label_desc = "Tooled: kształt artefaktu przypomina narzędzie. Można go nim używać."
	flags = XENOA_TRAITS_ALL
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	weight = 40
	conductivity = 10
	var/list/tools = list(TOOL_WRENCH, TOOL_SCREWDRIVER, TOOL_CROWBAR, TOOL_WIRECUTTER, TOOL_MULTITOOL, TOOL_MINING, "melee")
	var/chosen_tool
	var/old_tool
	var/old_force

/datum/xenoartifact_trait/minor/tooled/New(atom/_parent)
	chosen_tool = pick(tools)
	return ..()

/datum/xenoartifact_trait/minor/tooled/register_parent(datum/source)
	. = ..()
	var/obj/item/item_parent = component_parent?.parent
	if(!isitem(item_parent))
		return
	old_tool = item_parent.tool_behaviour
	old_force = item_parent.force
	if(chosen_tool == "melee")
		item_parent.force = 12
	else
		item_parent.tool_behaviour = chosen_tool

/datum/xenoartifact_trait/minor/tooled/remove_parent(datum/source, pensive)
	var/obj/item/item_parent = component_parent?.parent
	if(isitem(item_parent))
		item_parent.tool_behaviour = old_tool
		item_parent.force = old_force
	return ..()

/datum/xenoartifact_trait/minor/tooled/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_RANDOMISED, XENOA_TRAIT_HINT_INHAND)

/// Kameleon: znika z widoku, gdy się nie rusza
/datum/xenoartifact_trait/minor/camouflaged
	label_name = "Camouflaged"
	label_desc = "Camouflaged: artefakt zlewa się z otoczeniem, gdy się nie rusza."
	flags = XENOA_TRAITS_ALL
	can_pearl = FALSE
	weight = 45
	conductivity = 10
	var/hide_timer

/datum/xenoartifact_trait/minor/camouflaged/register_parent(datum/source)
	. = ..()
	if(!component_parent?.parent)
		return
	RegisterSignal(component_parent.parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	on_move()

/datum/xenoartifact_trait/minor/camouflaged/remove_parent(datum/source, pensive)
	deltimer(hide_timer)
	var/atom/movable/movable = component_parent?.parent
	if(movable)
		UnregisterSignal(movable, COMSIG_MOVABLE_MOVED)
		animate(movable, alpha = 255, time = 0)
	return ..()

/datum/xenoartifact_trait/minor/camouflaged/proc/on_move()
	SIGNAL_HANDLER

	var/atom/movable/movable = component_parent?.parent
	if(!movable)
		return
	movable.alpha = 255
	deltimer(hide_timer)
	hide_timer = addtimer(CALLBACK(src, PROC_REF(hide)), 5 SECONDS, TIMER_STOPPABLE)

/datum/xenoartifact_trait/minor/camouflaged/proc/hide()
	var/atom/movable/movable = component_parent?.parent
	if(movable && isturf(movable.loc))
		animate(movable, alpha = 40, time = 2 SECONDS)

/datum/xenoartifact_trait/minor/camouflaged/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_APPEARANCE("Nieruchomy artefakt prawie znika."))

/// Impuls globalny: efekt obejmuje wszystkich na tym samym poziomie mapy
/datum/xenoartifact_trait/minor/omnipresent
	label_name = "Omnipresent"
	label_desc = "Omnipresent: artefakt sięga daleko poza swoje otoczenie. Jego efekt obejmuje wszystkich na tym samym pokładzie."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	weight = 50
	conductivity = 15
	///Najwięcej celów naraz
	var/max_targets = 40

/datum/xenoartifact_trait/minor/omnipresent/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	if(!center)
		return
	var/count = 0
	for(var/mob/living/carbon/victim in GLOB.alive_mob_list)
		if(victim.z != center.z || HAS_TRAIT(victim, TRAIT_ARTIFACT_IGNORE))
			continue
		//force omija anti_check, więc ochronę (HEV) sprawdzamy sami
		if(component_parent.anti_check(victim, XENOA_ACTIVATION_CONTACT))
			continue
		component_parent.register_target(victim, TRUE)
		if(++count >= max_targets)
			break
	xenoa_log(null, "objął efektem cały pokład")

/// Trwały: efekt powtarza się trzy razy co 2 sekundy
/datum/xenoartifact_trait/minor/persistent
	label_name = "Persistent"
	label_desc = "Persistent: artefakt nie umie przestać. Po aktywacji powtarza efekt jeszcze kilka razy."
	flags = XENOA_TRAITS_ALL
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 55
	conductivity = 10
	///Czy właśnie powtarzamy (żeby nie planować powtórek z powtórki)
	var/repeating = FALSE
	var/repeats = 3

/datum/xenoartifact_trait/minor/persistent/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!. || repeating)
		return
	var/list/remembered = list()
	for(var/atom/target in component_parent.targets)
		remembered += WEAKREF(target)
	for(var/i in 1 to repeats)
		addtimer(CALLBACK(src, PROC_REF(repeat), remembered), i * 2 SECONDS)

/datum/xenoartifact_trait/minor/persistent/proc/repeat(list/remembered)
	if(!component_parent || component_parent.calcified)
		return
	for(var/datum/weakref/ref as anything in remembered)
		var/atom/target = ref.resolve()
		if(target)
			component_parent.register_target(target, TRUE)
	repeating = TRUE
	component_parent.trigger(TRUE, TRUE)
	repeating = FALSE

/// Ładunki: po kilku użyciach artefakt się wyczerpuje i wapnieje
/datum/xenoartifact_trait/minor/exhaustible
	material_desc = "kruszący się"
	label_name = "Exhaustible"
	label_desc = "Exhaustible: artefakt kruszy się z każdym użyciem. Po kilku aktywacjach zwapnieje na zawsze."
	flags = XENOA_TRAITS_ALL
	weight = 60
	conductivity = 10
	var/charges

/datum/xenoartifact_trait/minor/exhaustible/New(atom/_parent)
	charges = rand(5, 15)
	return ..()

/datum/xenoartifact_trait/minor/exhaustible/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	charges--
	if(charges > 0)
		return
	var/atom/movable/movable = component_parent.parent
	movable.visible_message("<span class='warning'>[movable] kruszy się i gaśnie.</span>")
	component_parent.calcify()

/datum/xenoartifact_trait/minor/exhaustible/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_MATERIAL)
