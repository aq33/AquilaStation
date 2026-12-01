// AQUILA - fauna planet, księżyc i asteroidy: kosmiczny robak (decyzja D8: wersja /vg/).
// Port: /vg/station code/modules/mob/living/simple_animal/worm.dm (/mob/living/simple_animal/space_worm, /head), kod AGPLv3;
// sprite'y z PolarisSS13 icons/mob/worm.dmi (te same nazwy stanów co /vg/ animal.dmi, ale z martwymi wersjami każdego
// kształtu), CC BY-SA 3.0, w aquila/icons/planets/fauna/ksiezyc/space_worm.dmi.
// Łańcuch: głowa w Initialize() tworzy segmenty i łączy je w listę (next = bliżej głowy, previous = bliżej ogona). Każda część po
// ruchu (sygnał COMSIG_MOVABLE_MOVED) przesuwa swój `previous` na pole, z którego zeszła, więc ciało idzie śladem głowy.
// Różnice względem /vg/:
// - gryzie tylko skałę asteroid i planet (/turf/closed/mineral, bez gibtonitu): kilka ugryzień i skała pęka jak pod kilofem
//   (ruda wypada na ziemię); nie je ścian okrętu, drzwi ani przedmiotów i nie połyka graczy (D8), więc nie ma żołądka
//   i trawienia na plazmę;
// - HP w skali naszej fauny (głowa 80 zamiast 20, segment 40 zamiast 30), domyślnie 5 segmentów zamiast 6;
// - śmierć głowy zabija cały łańcuch; śmierć segmentu zabija wszystko za nim (jak w Polarisie), a przód zostaje z krótszym
//   ogonem; /vg/ robił z odciętej części nowego, martwego robaka;
// - części robaka przechodzą przez siebie nawzajem (Polaris), inne rzeczy blokują; segmenty są zakotwiczone, nie da się ich
//   ciągnąć ani rozerwać łańcucha (bez odcinania z /vg/ i Polarisa).

/// Kształty segmentów środkowych, które mają sprite (maska kierunków do sąsiadów)
GLOBAL_LIST_INIT(ksiezyc_worm_shapes, list(3, 5, 6, 9, 10, 12))

/// Segment kosmicznego robaka (głowa to podtyp)
/mob/living/basic/ksiezyc_space_worm
	name = "segment kosmicznego robaka"
	desc = "Część kosmicznego robaka."
	icon = 'aquila/icons/planets/fauna/ksiezyc/space_worm.dmi'
	icon_state = "spacewormtail"
	icon_living = "spacewormtail"
	icon_dead = "spacewormtail_dead"
	gender = MALE
	health = 40
	maxHealth = 40
	mob_biotypes = list(MOB_ORGANIC, MOB_BEAST)
	mob_size = MOB_SIZE_LARGE
	anchored = TRUE
	move_resist = MOVE_FORCE_OVERPOWERING
	combat_mode = TRUE
	response_help_continuous = "dotyka"
	response_disarm_continuous = "macha rękami na"
	response_harm_continuous = "uderza"
	speak_emote = list("przekazuje")
	faction = list("worm")
	spacewalk = TRUE
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 350
	gold_core_spawnable = NO_SPAWN
	ai_controller = null
	/// Część bliżej głowy
	var/mob/living/basic/ksiezyc_space_worm/next
	/// Część bliżej ogona
	var/mob/living/basic/ksiezyc_space_worm/previous

/mob/living/basic/ksiezyc_space_worm/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/mob/living/basic/ksiezyc_space_worm/Destroy()
	var/mob/living/basic/ksiezyc_space_worm/old_previous = previous
	var/mob/living/basic/ksiezyc_space_worm/old_next = next
	previous = null
	next = null
	if(old_next)
		old_next.previous = null
		old_next.update_worm_icon()
	if(old_previous)
		old_previous.next = null
		if(old_previous.stat != DEAD)
			old_previous.death()
	return ..()

/// Doczepia segment za tą częścią
/mob/living/basic/ksiezyc_space_worm/proc/attach(mob/living/basic/ksiezyc_space_worm/segment)
	previous = segment
	segment.next = src

/// Po ruchu przeciąga następny segment na zwolnione pole
/mob/living/basic/ksiezyc_space_worm/proc/on_moved(datum/source, atom/old_loc, dir, forced)
	SIGNAL_HANDLER
	if(previous && isturf(old_loc) && previous.loc != old_loc)
		previous.forceMove(old_loc)
	update_worm_icon()
	next?.update_worm_icon()

/// Robaki nie blokują się nawzajem
/mob/living/basic/ksiezyc_space_worm/CanAllowThrough(atom/movable/mover, turf/target)
	. = ..()
	if(istype(mover, /mob/living/basic/ksiezyc_space_worm))
		return TRUE

/mob/living/basic/ksiezyc_space_worm/death(gibbed)
	if(stat == DEAD)
		return ..()
	var/mob/living/basic/ksiezyc_space_worm/old_next = next
	if(old_next)
		old_next.previous = null
		next = null
		old_next.update_worm_icon()
	. = ..()
	// Martwa część nie ciągnie już ogona, a ogon za nią też ginie
	if(previous && previous.stat != DEAD)
		previous.death()
	update_worm_icon()

/// Stan ikony zależny od położenia sąsiadów
/mob/living/basic/ksiezyc_space_worm/proc/update_worm_icon()
	var/shape
	if(next && previous)
		var/mask = get_dir(src, previous) | get_dir(src, next)
		if(mask in GLOB.ksiezyc_worm_shapes)
			shape = "spaceworm[mask]"
			setDir(SOUTH)
	if(!shape)
		shape = "spacewormtail"
		var/turf/front = next ? get_turf(next) : null
		if(front && front != get_turf(src))
			setDir(get_dir(src, front))
	icon_living = shape
	icon_dead = "[shape]_dead"
	icon_state = stat == DEAD ? icon_dead : icon_living

/// Głowa kosmicznego robaka: prowadzi łańcuch, gryzie i drąży skałę
/mob/living/basic/ksiezyc_space_worm/head
	name = "kosmiczny robak"
	desc = "Ogromny, segmentowy robak, który przegryza się przez skałę asteroid."
	icon_state = "spacewormhead0"
	icon_living = "spacewormhead0"
	icon_dead = "spacewormhead0_dead"
	health = 80
	maxHealth = 80
	anchored = FALSE
	move_resist = MOVE_FORCE_STRONG
	melee_damage = 12
	melee_attack_cooldown = 1.5 SECONDS
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	obj_damage = 20
	speed = 1.5
	gold_core_spawnable = HOSTILE_SPAWN
	discovery_points = 500
	butcher_results = list(/obj/item/food/meat/slab/xeno = 2)
	ai_controller = /datum/ai_controller/basic_controller/ksiezyc_space_worm
	/// Ile segmentów rośnie za głową
	var/segment_count = 5
	/// Skała, którą właśnie gryzie
	var/turf/closed/mineral/chewed_rock
	/// Ile razy już ją ugryzł
	var/chew_progress = 0
	/// Ile ugryzień potrzeba, żeby skała pękła
	var/chew_needed = 3

/mob/living/basic/ksiezyc_space_worm/head/Initialize(mapload)
	. = ..()
	var/mob/living/basic/ksiezyc_space_worm/current = src
	for(var/i in 1 to segment_count)
		var/mob/living/basic/ksiezyc_space_worm/segment = new /mob/living/basic/ksiezyc_space_worm(loc)
		current.attach(segment)
		current = segment
	RegisterSignal(src, COMSIG_MOVABLE_BUMP, PROC_REF(on_bump))
	update_worm_icon()

/mob/living/basic/ksiezyc_space_worm/head/Destroy()
	chewed_rock = null
	return ..()

/mob/living/basic/ksiezyc_space_worm/head/update_worm_icon()
	var/shape = "spacewormhead[previous ? 1 : 0]"
	icon_living = shape
	icon_dead = "[shape]_dead"
	icon_state = stat == DEAD ? icon_dead : icon_living

/// Wpadając na skałę, gryzie ją
/mob/living/basic/ksiezyc_space_worm/head/proc/on_bump(datum/source, atom/bumped)
	SIGNAL_HANDLER
	if(istype(bumped, /turf/closed/mineral))
		chew_rock(bumped)

/// Jedno ugryzienie skały; po kilku skała pęka. Tylko skała asteroid, nie ściany okrętu.
/mob/living/basic/ksiezyc_space_worm/head/proc/chew_rock(turf/closed/mineral/rock)
	if(stat != CONSCIOUS || !istype(rock) || istype(rock, /turf/closed/mineral/gibtonite) || !Adjacent(rock))
		return FALSE
	if(rock != chewed_rock)
		chewed_rock = rock
		chew_progress = 0
	chew_progress++
	face_atom(rock)
	do_attack_animation(rock, ATTACK_EFFECT_BITE)
	if(chew_progress < chew_needed)
		playsound(rock, 'sound/effects/break_stone.ogg', 30, TRUE)
		return FALSE
	chewed_rock = null
	chew_progress = 0
	visible_message(span_warning("[src] przegryza się przez skałę!"))
	rock.gets_drilled()
	return TRUE

/// Głowa szuka celu i gryzie, a bez celu pełznie i drąży tunele
/datum/ai_controller/basic_controller/ksiezyc_space_worm
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk/ksiezyc_worm
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/// Losowe pełzanie, w którym skała na drodze zostaje przegryziona
/datum/idle_behavior/idle_random_walk/ksiezyc_worm
	walk_chance = 20

/datum/idle_behavior/idle_random_walk/ksiezyc_worm/perform_idle_behavior(delta_time, datum/ai_controller/controller)
	var/mob/living/basic/ksiezyc_space_worm/head/worm = controller.pawn
	if(!istype(worm) || !isturf(worm.loc) || !DT_PROB(walk_chance, delta_time))
		return
	var/move_dir = worm.chewed_rock ? get_dir(worm, worm.chewed_rock) : pick(GLOB.cardinals)
	var/turf/destination = get_step(worm, move_dir)
	if(!destination)
		return
	if(istype(destination, /turf/closed/mineral))
		worm.chew_rock(destination)
		return
	if(destination.can_cross_safely(worm))
		worm.Move(destination, move_dir)
