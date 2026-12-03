// AQUILA - fauna planet, grupa woda: kosmiczne rekiny i wieloryb planetarny.
// - rekinek: space-wizards/space-station-14 Resources/Prototypes/Entities/Mobs/NPCs/carp.yml (MobShark, kod MIT), sprite SS14
//   Resources/Textures/Mobs/Aliens/Carps/sharkminnow.rsi (CC-BY-SA-3.0, "Sprited by Nimfar11 (Github) for Space Station 14"),
//   48x48, przeliczony na .dmi. Podtyp naszego basic karpia: lata, nie potrzebuje powietrza. Picie krwi (BaseMobBloodsucker) to
//   leczenie po ugryzieniu (element lifesteal), krwawienie celu (Bloodloss 5) to krwawienie przy ugryzieniu; losowy kolor ciała
//   (RandomSprite "Rainbow") z palety naszych karpi, paszcza bez koloru. Łup: mięso ryby zamiast zębów rekinka (nie mamy
//   tego przedmiotu, a ząb-nóż to nowa broń poza zakresem fauny).
// - kosmorekin: Baystation12/Baystation12 code/modules/mob/living/simple_animal/hostile/space_shark.dm (AGPLv3), sprite Bay
//   icons/mob/simple_animal/space_shark.dmi (CC BY-SA 3.0). Podtyp naszego basic karpia. Szarża z wleczeniem ofiary (Bay:
//   special attack z sleep()) jako zdolność moba na timerach; po śmierci wypuszcza plazmę (u Baya forony).
// - wieloryb: podtyp naszego kosmicznego wieloryba (Bay space_whale, void_fauna.dm) pływający w morzach planet: tylko w wodzie
//   (water_bound), pancerz z Baya (melee 30%, kule 25%) przez mob_armor, bez przelotu obok okrętu i z celem także poza kosmosem.
// Rekinek i kosmorekin latają, więc nie są związane z wodą (mogą wylecieć nad ląd), jak w oryginałach.

/**
 * Rekinek: groźny rekin z czerni kosmosu, który uwielbia pić krew.
 */
/mob/living/basic/carp/sharkminnow
	name = "rekinek"
	desc = "Groźny rekin z czerni bezkresnego kosmosu, który uwielbia pić krew."
	icon = 'aquila/icons/planets/fauna/woda/sharkminnow.dmi'
	icon_state = "sharkminnow"
	icon_living = "sharkminnow"
	icon_dead = "sharkminnow_dead"
	icon_gib = null
	pixel_x = -8
	base_pixel_x = -8
	pixel_y = -8
	base_pixel_y = -8
	random_color = FALSE
	maxHealth = 100
	health = 100
	melee_damage = 10
	melee_attack_cooldown = 1.5 SECONDS
	sharpness = IS_SHARP
	mob_size = MOB_SIZE_HUMAN
	gold_core_spawnable = HOSTILE_SPAWN
	butcher_results = list(/obj/item/food/fishmeat = 4)
	ai_controller = /datum/ai_controller/basic_controller/carp/woda_shark
	/// Ile krwawienia dokłada ugryzienie
	var/bleed_per_bite = BLEED_SURFACE
	/// Kolor ciała (paszcza zostaje bez koloru)
	var/body_color

/mob/living/basic/carp/sharkminnow/Initialize(mapload)
	. = ..()
	body_color = carp_colors[pick(carp_colors)]
	add_atom_colour(body_color, FIXED_COLOUR_PRIORITY)
	AddElement(/datum/element/lifesteal, 5)
	update_appearance()

/// Paszcza nie bierze koloru ciała
/mob/living/basic/carp/sharkminnow/update_overlays()
	. = ..()
	. += mutable_appearance(icon, stat == DEAD ? "sharkminnow_dead_mouth" : "sharkminnow_mouth", appearance_flags = RESET_COLOR)

/mob/living/basic/carp/sharkminnow/death(gibbed)
	. = ..()
	update_appearance()

/mob/living/basic/carp/sharkminnow/revive(full_heal = FALSE, admin_revive = FALSE)
	. = ..()
	update_appearance()

/// Ugryzienie rozrywa skórę i ofiara krwawi
/mob/living/basic/carp/sharkminnow/melee_attack(atom/target, list/modifiers, ignore_cooldown = FALSE)
	. = ..()
	if(!. || !iscarbon(target))
		return
	var/mob/living/carbon/victim = target
	if(victim.stat != DEAD)
		victim.add_bleeding(bleed_per_bite)

/**
 * Kosmorekin: ogromny rekin z purpurowymi, świecącymi pręgami. Potrafi pochwycić ofiarę i powlec ją kilka pól dalej.
 */
/mob/living/basic/carp/cosmoshark
	name = "kosmorekin"
	desc = "Ogromne stworzenie przypominające rekina, z purpurowymi świecącymi liniami wzdłuż ciała i rzędem długich, ciemnofioletowych zębów."
	icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	icon_state = "cosmoshark"
	icon_living = "cosmoshark"
	icon_dead = "cosmoshark_dead"
	icon_gib = null
	random_color = FALSE
	maxHealth = 100
	health = 100
	speed = 2
	melee_damage = 25
	melee_attack_cooldown = 2 SECONDS
	sharpness = IS_SHARP
	mob_size = MOB_SIZE_HUMAN
	gold_core_spawnable = HOSTILE_SPAWN
	butcher_results = list(/obj/item/food/fishmeat/carp = 3)
	ai_controller = /datum/ai_controller/basic_controller/carp/woda_shark/tackle
	/// Szarża z wleczeniem ofiary
	var/datum/action/cooldown/mob_cooldown/woda_shark_tackle/tackle
	/// Ile plazmy (mole) wypuszcza po śmierci
	var/death_plasma = 10

/mob/living/basic/carp/cosmoshark/Initialize(mapload)
	. = ..()
	tackle = new(src)
	tackle.Grant(src)
	ai_controller?.set_blackboard_key(BB_TARGETED_ACTION, tackle)

/mob/living/basic/carp/cosmoshark/Destroy()
	QDEL_NULL(tackle)
	return ..()

/mob/living/basic/carp/cosmoshark/death(gibbed)
	. = ..()
	var/turf/open/place = get_turf(src)
	if(!istype(place) || !death_plasma)
		return
	place.atmos_spawn_air("plasma=[death_plasma];TEMP=[T20C]")
	visible_message(span_warning("Z martwych skrzeli [src] z cichym sykiem uchodzi trochę gazu!"))

/**
 * Szarża kosmorekina: dopada ofiary w zasięgu 2 pól i z szansą 45% wlecze ją 3-5 pól w kierunku, w którym patrzy,
 * aż do pierwszej przeszkody (pole co 0,2 s).
 */
/datum/action/cooldown/mob_cooldown/woda_shark_tackle
	name = "Pochwycenie"
	desc = "Chwyta ofiarę w paszczę i wlecze ją kilka pól dalej."
	icon_icon = 'aquila/icons/planets/fauna/woda/fauna_woda.dmi'
	button_icon_state = "cosmoshark"
	cooldown_time = 15 SECONDS
	shared_cooldown = NONE
	/// Szansa, że ofiara zostanie pochwycona
	var/tackle_chance = 45
	/// Kogo właśnie wlecze
	var/datum/weakref/dragged_ref
	/// Ile pól zostało do przewleczenia
	var/steps_left = 0
	/// Timer kolejnego kroku
	var/step_timer

/datum/action/cooldown/mob_cooldown/woda_shark_tackle/Destroy()
	stop_dragging()
	return ..()

/datum/action/cooldown/mob_cooldown/woda_shark_tackle/Activate(atom/target)
	var/mob/living/victim = target
	if(!isliving(victim) || victim == owner || get_dist(owner, victim) > 2 || steps_left)
		return FALSE
	StartCooldown()
	if(!prob(tackle_chance))
		return TRUE
	start_dragging(victim, rand(3, 5))
	return TRUE

/// Zaczyna wlec ofiarę
/datum/action/cooldown/mob_cooldown/woda_shark_tackle/proc/start_dragging(mob/living/victim, length)
	owner.face_atom(victim)
	victim.visible_message(span_danger("[owner] chwyta [victim] w paszczę!"), span_userdanger("[owner] chwyta cię w paszczę!"))
	dragged_ref = WEAKREF(victim)
	steps_left = length
	victim.Immobilize(length * 0.2 SECONDS + 0.5 SECONDS)
	step_timer = addtimer(CALLBACK(src, PROC_REF(drag_step)), 0.2 SECONDS, TIMER_STOPPABLE)

/// Jeden krok wleczenia: rekin i ofiara przesuwają się o pole, chyba że droga jest zablokowana
/datum/action/cooldown/mob_cooldown/woda_shark_tackle/proc/drag_step()
	step_timer = null
	var/mob/living/victim = dragged_ref?.resolve()
	var/mob/living/shark = owner
	if(QDELETED(victim) || QDELETED(shark) || shark.stat != CONSCIOUS || steps_left <= 0)
		stop_dragging()
		return
	var/turf/current = get_turf(victim)
	var/turf/next = get_step(current, shark.dir)
	// Bez wciągania na lawę, w przepaść ani w kosmos
	if(!next || next.density || current.LinkBlockedWithAccess(next, victim) || is_blocked_turf(next, TRUE) || is_fauna_hazard_turf(next))
		stop_dragging()
		return
	shark.forceMove(next)
	victim.forceMove(next)
	steps_left--
	if(steps_left <= 0)
		stop_dragging()
		return
	step_timer = addtimer(CALLBACK(src, PROC_REF(drag_step)), 0.2 SECONDS, TIMER_STOPPABLE)

/// Kończy wleczenie i puszcza ofiarę
/datum/action/cooldown/mob_cooldown/woda_shark_tackle/proc/stop_dragging()
	if(step_timer)
		deltimer(step_timer)
		step_timer = null
	var/mob/living/victim = dragged_ref?.resolve()
	if(victim && owner && !QDELETED(owner))
		owner.visible_message(span_danger("[owner] puszcza [victim]."))
	dragged_ref = null
	steps_left = 0

/// Rekiny-karpie bez szczelin karpi: polują, uciekają ranne, jedzą mięso
/datum/ai_controller/basic_controller/carp/woda_shark
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_nearest_target_to_flee,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/attack_obstacle_in_path/carp,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/find_food,
	)

/// Kosmorekin najpierw próbuje pochwycić ofiarę w zasięgu 2 pól
/datum/ai_controller/basic_controller/carp/woda_shark/tackle
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/simple_find_nearest_target_to_flee,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/flee_target,
		/datum/ai_planning_subtree/targeted_mob_ability/woda_shark_tackle,
		/datum/ai_planning_subtree/attack_obstacle_in_path/carp,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/find_food,
	)

/datum/ai_planning_subtree/targeted_mob_ability/woda_shark_tackle
	finish_planning = FALSE

/datum/ai_planning_subtree/targeted_mob_ability/woda_shark_tackle/additional_ability_checks(datum/ai_controller/controller, datum/action/cooldown/using_action)
	var/atom/target = controller.blackboard[target_key]
	return isliving(target) && get_dist(controller.pawn, target) <= 2

/**
 * Wieloryb: kosmiczny wieloryb, który osiadł w morzach planety. Spokojny, dopóki nikt nie skrzywdzi stada.
 */
/mob/living/basic/aquila_void_fauna/space_whale/planet
	name = "wieloryb"
	desc = "Ogromny walen, który przywędrował z kosmosu do morza tej planety. Spokojny, ale lepiej nie krzywdzić jego stada."
	mob_armor = list("melee" = 30, "bullet" = 25)
	minimum_survivable_temperature = 0
	gold_core_spawnable = NO_SPAWN
	butcher_results = list(/obj/item/food/meat/slab = 8, /obj/item/stack/sheet/animalhide/generic = 5)
	ai_controller = /datum/ai_controller/basic_controller/woda_planet_whale

/mob/living/basic/aquila_void_fauna/space_whale/planet/Initialize(mapload)
	. = ..()
	// Pływa, nie lata: woda go zanurza, a z wody nie wyjdzie
	RemoveElement(/datum/element/simple_flying)
	AddElement(/datum/element/water_bound)

/datum/ai_controller/basic_controller/woda_planet_whale
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk/less_walking
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)
