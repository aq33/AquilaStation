// AQUILA - wykopaliska (nauka, PR B, XA8): rekonstruktor i wymarłe zwierzęta.
// Pomysł z Baystation12 (prehistoric animals: samak, diyaab, shantak, yithian, tindalos z finds/fossils, AGPLv3) i
// Apollo/Persistence (odtwarzanie gatunku z fragmentów genomu). Wymarłe zwierzęta pochodzą tylko z rekonstruktora (D22),
// a skamieniałe rośliny dają w nim nasiona prehistoryczne. Zwierzęta to nasze basic moby.
// Sprite'y zwierząt: Baystation12 icons/mob/simple_animal/animal.dmi (CC-BY-SA 3.0) w aquila/icons/mob/excavation/prehistoric.dmi,
// rekonstruktor: Nova Sector xenoarch_machines.dmi (CC-BY-SA 3.0).

/// Gatunek -> typ wymarłego zwierzęcia
GLOBAL_LIST_INIT(prehistoric_animal_types, list(
	PREHISTORIC_SAMAK = /mob/living/basic/prehistoric/samak,
	PREHISTORIC_DIYAAB = /mob/living/basic/prehistoric/diyaab,
	PREHISTORIC_SHANTAK = /mob/living/basic/prehistoric/shantak,
	PREHISTORIC_YITHIAN = /mob/living/basic/prehistoric/yithian,
	PREHISTORIC_TINDALOS = /mob/living/basic/prehistoric/tindalos,
))

/obj/machinery/excavation_reconstructor
	name = "rekonstruktor"
	desc = "Maszyna, która ze skamielin odczytuje fragmenty genomu i odtwarza wymarłe gatunki. Ze skamieniałych roślin odzyskuje nasiona."
	icon = 'aquila/icons/obj/excavation/machines.dmi'
	icon_state = "xenoarch_console"
	density = TRUE
	anchored = TRUE
	use_power = IDLE_POWER_USE
	idle_power_usage = 100
	active_power_usage = 2000
	circuit = /obj/item/circuitboard/machine/excavation_reconstructor
	/// Zebrane fragmenty genomu: gatunek -> liczba
	var/list/genomes = list()
	/// Czas odtwarzania zwierzęcia
	var/reconstruct_time = 30 SECONDS
	var/busy = FALSE

/obj/machinery/excavation_reconstructor/RefreshParts()
	var/rating = 0
	for(var/obj/item/stock_parts/manipulator/M in component_parts)
		rating += M.rating
	reconstruct_time = max(10 SECONDS, 40 SECONDS - rating * 5 SECONDS)

/obj/machinery/excavation_reconstructor/examine(mob/user)
	. = ..()
	. += span_notice("Do odtworzenia gatunku potrzeba [PREHISTORIC_GENOME_FRAGMENTS] fragmentów genomu. Czaszka daje 2, inne skamieliny 1.")
	for(var/species in genomes)
		. += span_notice("[capitalize(prehistoric_species_name(species))]: [genomes[species]] z [PREHISTORIC_GENOME_FRAGMENTS].")

/obj/machinery/excavation_reconstructor/attackby(obj/item/I, mob/living/user, params)
	if(default_deconstruction_screwdriver(user, icon_state, icon_state, I))
		return
	if(default_deconstruction_crowbar(I))
		return
	if(istype(I, /obj/item/excavation_fossil) && !user.combat_mode)
		if(machine_stat & (NOPOWER|BROKEN))
			balloon_alert(user, "brak zasilania")
			return
		if(!user.temporarilyRemoveItemFromInventory(I))
			return
		var/result = add_fossil(I)
		to_chat(user, span_notice(result))
		return
	return ..()

/// Odczytuje skamielinę: roślina od razu daje nasiona, zwierzę dokłada fragmenty genomu. Zwraca opis dla gracza.
/obj/machinery/excavation_reconstructor/proc/add_fossil(obj/item/excavation_fossil/fossil)
	var/turf/T = get_turf(src)
	if(!fossil.species)
		qdel(fossil)
		var/seed_type = pick(GLOB.prehistoric_seed_types)
		var/obj/item/seeds = new seed_type(T)
		seeds.desc += " Odtworzone ze skamieniałej rośliny."
		playsound(src, 'sound/machines/ding.ogg', 30, TRUE)
		return "Rekonstruktor odczytuje skamieniałą roślinę i wydaje [seeds.name]."
	var/species = fossil.species
	genomes[species] = (genomes[species] || 0) + fossil.genome_fragments
	qdel(fossil)
	var/species_name = prehistoric_species_name(species)
	if(genomes[species] < PREHISTORIC_GENOME_FRAGMENTS)
		return "Rekonstruktor odczytuje fragmenty genomu: [species_name] [genomes[species]] z [PREHISTORIC_GENOME_FRAGMENTS]."
	if(!busy)
		busy = TRUE
		use_power = ACTIVE_POWER_USE
		icon_state = "xenoarch_console_working"
		addtimer(CALLBACK(src, PROC_REF(finish_reconstruction), species), reconstruct_time)
	return "Genom gatunku [species_name] jest kompletny. Rekonstruktor zaczyna odtwarzanie."

/obj/machinery/excavation_reconstructor/proc/finish_reconstruction(species)
	busy = FALSE
	use_power = IDLE_POWER_USE
	icon_state = initial(icon_state)
	reconstruct(species)
	// Następny gotowy gatunek w kolejce
	for(var/other in genomes)
		if(genomes[other] >= PREHISTORIC_GENOME_FRAGMENTS)
			busy = TRUE
			use_power = ACTIVE_POWER_USE
			icon_state = "xenoarch_console_working"
			addtimer(CALLBACK(src, PROC_REF(finish_reconstruction), other), reconstruct_time)
			return

/// Odtwarza zwierzę z zebranego genomu. Zwraca nowe zwierzę albo null.
/obj/machinery/excavation_reconstructor/proc/reconstruct(species)
	if(QDELETED(src) || (genomes[species] || 0) < PREHISTORIC_GENOME_FRAGMENTS)
		return null
	var/animal_type = GLOB.prehistoric_animal_types[species]
	if(!animal_type)
		return null
	genomes[species] -= PREHISTORIC_GENOME_FRAGMENTS
	if(genomes[species] <= 0)
		genomes -= species
	var/mob/living/animal = new animal_type(get_turf(src))
	playsound(src, 'sound/effects/splat.ogg', 50, TRUE)
	visible_message(span_notice("Komora [src] otwiera się i wychodzi z niej [animal.name], gatunek wymarły od milionów lat!"))
	return animal

/obj/item/circuitboard/machine/excavation_reconstructor
	name = "rekonstruktor (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/excavation_reconstructor
	req_components = list(
		/obj/item/stock_parts/manipulator = 2,
		/obj/item/stock_parts/scanning_module = 2,
		/obj/item/reagent_containers/glass/beaker = 2,
		/obj/item/stack/sheet/glass = 1,
	)

// ---------------------------------------------------------------- wymarłe zwierzęta

/datum/ai_controller/basic_controller/prehistoric_passive
	blackboard = list()
	ai_traits = STOP_MOVING_WHEN_PULLED
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list()

/mob/living/basic/prehistoric
	name = "wymarłe zwierzę"
	icon = 'aquila/icons/mob/excavation/prehistoric.dmi'
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	faction = list("prehistoric")
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	butcher_results = list(/obj/item/food/meat/slab = 2, /obj/item/stack/sheet/bone = 1)
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile
	do_footstep = TRUE

/mob/living/basic/prehistoric/samak
	name = "samak"
	desc = "Opancerzony, sześcionogi drapieżnik z wymarłego świata. Powolny, ale trudny do zatrzymania."
	icon_state = "samak"
	icon_living = "samak"
	icon_dead = "samak_dead"
	maxHealth = 125
	health = 125
	speed = 2
	melee_damage = 12
	obj_damage = 20
	attack_verb_continuous = "rozszarpuje"

/mob/living/basic/prehistoric/diyaab
	name = "diyaab"
	desc = "Mały, zwinny drapieżnik stadny. Pojedynczo niegroźny."
	icon_state = "diyaab"
	icon_living = "diyaab"
	icon_dead = "diyaab_dead"
	maxHealth = 25
	health = 25
	speed = 0
	melee_damage = 4
	attack_verb_continuous = "gryzie"

/mob/living/basic/prehistoric/shantak
	name = "shantak"
	desc = "Smukły drapieżnik o długich pazurach i lśniącej łusce."
	icon_state = "shantak"
	icon_living = "shantak"
	icon_dead = "shantak_dead"
	maxHealth = 75
	health = 75
	speed = 1
	melee_damage = 8
	attack_verb_continuous = "drapie"

/mob/living/basic/prehistoric/yithian
	name = "yithian"
	desc = "Wielki, łagodny ślimak w spiralnej muszli. Nie robi nikomu krzywdy."
	icon_state = "yithian"
	icon_living = "yithian"
	icon_dead = "yithian_dead"
	maxHealth = 40
	health = 40
	speed = 5
	melee_damage = 0
	faction = list("neutral")
	ai_controller = /datum/ai_controller/basic_controller/prehistoric_passive

/mob/living/basic/prehistoric/tindalos
	name = "tindalos"
	desc = "Mały, płochliwy stwór o długim ogonie. Lubi chować się w kątach."
	icon_state = "tindalos"
	icon_living = "tindalos"
	icon_dead = "tindalos_dead"
	maxHealth = 20
	health = 20
	speed = 0
	melee_damage = 0
	faction = list("neutral")
	ai_controller = /datum/ai_controller/basic_controller/prehistoric_passive
