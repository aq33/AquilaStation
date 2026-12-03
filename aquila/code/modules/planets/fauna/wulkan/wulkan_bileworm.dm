// AQUILA: żółciowiec i plugawiec (bileworm, vileworm) - port of tgstation code/modules/mob/living/basic/lavaland/bileworm/
// (_bileworm.dm, bileworm_actions.dm, bileworm_ai.dm, bileworm_vileworm.dm; AGPLv3) on our basic mobs.
// Sprites: tgstation icons/mob/simple/lavaland/bileworm.dmi, bileworm_jump.dmi, icons/obj/weapons/guns/projectiles.dmi
// (bile_glob, corrupt_bile_glob), icons/mob/telegraphing/telegraph.dmi (projectile_circle), icons/effects/particles/goop.dmi
// (CC BY-SA 3.0), copied to aquila/icons/planets/fauna/wulkan/. Sound: tgstation sound/mobs/non-humanoids/bileworm/
// bileworm_spit.ogg (CC BY-SA 3.0), copied to aquila/sound/planets/fauna/wulkan/.
// Changes against tg:
// - tg's behaviour tree (bileworm.bt.json, not in the repository) is rewritten on our planning subtrees from its blackboard
//   and decorator: devour a target that is down, burrow away when hurt or when the target comes within 3 tiles, else spit;
// - the abilities run on timers instead of do_after/SLEEP_CHECK_DEATH (the AI must not sleep); the jump animation is the
//   tg frames flicked as an overlay, a hit during it dazes the worm as in tg;
// - burrowing works in natural ground (our asteroid/basalt/snow floors, not lava) instead of tg's /turf/open/misc;
// - no emissive overlays, no adjust_vision action (the worm aims without sight, as tg's targeting strategy), no bileworm
//   skin or bilehorn instrument (we have no instrument for it); butchering gives xeno meat for tg's bug meat and the 2 gold
//   ore of tg's guaranteed loot;
// - the evolution into a vileworm 30 minutes into the round is a timer of the mob instead of tg's evolutionary_leap.

#define WULKAN_BB_BILEWORM_SPEW "BB_bileworm_spew_bile"
#define WULKAN_BB_BILEWORM_RESURFACE "BB_bileworm_resurface"
#define WULKAN_BB_BILEWORM_DEVOUR "BB_bileworm_devour"
#define WULKAN_BB_BILEWORM_SCARED "BB_bileworm_scared"
#define WULKAN_BB_BILEWORM_FLEE_DISTANCE "BB_bileworm_flee_distance"

/// Number of frames of the jump animation
#define BILEWORM_JUMP_FRAMES 14

/mob/living/basic/mining/bileworm
	name = "żółciowiec"
	desc = "Żółciowce to groźne padlinożerne robaki. Atakują silnie żrącą żółcią, którą wytwarzają, trawiąc szczątki."
	icon = 'aquila/icons/planets/fauna/wulkan/bileworm.dmi'
	icon_state = "bileworm"
	icon_living = "bileworm"
	icon_dead = "bileworm_dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	maxHealth = 110
	health = 110
	speak_emote = list("bulgocze")
	butcher_results = list(/obj/item/food/meat/slab/xeno = 4, /obj/item/stack/ore/gold = 2)
	death_message = "sztywnieje i wiotczeje, z gasnącym bulgotem powoli cofając się do nory..."
	throw_blocked_message = "wsiąka w gąbczastą skórę"
	// It can't be dragged, just butcher it. It doesn't melee or move at all.
	move_resist = INFINITY
	melee_damage = 0
	ai_controller = /datum/ai_controller/basic_controller/bileworm
	/// Which spit ability this mob gets
	var/attack_action_path = /datum/action/cooldown/mob_cooldown/bileworm_spew
	/// Which mob this evolves into 30 minutes into the round, if any
	var/evolve_path = /mob/living/basic/mining/bileworm/vileworm
	/// Icon file of the jumping animation
	var/icon_jump = 'aquila/icons/planets/fauna/wulkan/bileworm_jump.dmi'
	/// Are we in the middle of a jump
	var/jumping = FALSE
	/// Timer of the evolution
	var/evolve_timer

/mob/living/basic/mining/bileworm/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_IMMOBILIZED, INNATE_TRAIT)
	AddElement(/datum/element/content_barfer)
	var/datum/action/cooldown/mob_cooldown/spew_bile = new attack_action_path(src)
	spew_bile.Grant(src)
	// No spitting before the first resurfacing
	spew_bile.StartCooldownSelf(INFINITY)
	ai_controller?.set_blackboard_key(WULKAN_BB_BILEWORM_SPEW, spew_bile)
	var/static/list/other_innate_actions = list(
		/datum/action/cooldown/mob_cooldown/bileworm_devour = WULKAN_BB_BILEWORM_DEVOUR,
		/datum/action/cooldown/mob_cooldown/resurface = WULKAN_BB_BILEWORM_RESURFACE,
	)
	grant_actions_by_list(other_innate_actions)
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_attacked))
	if(ispath(evolve_path))
		if(SSticker.HasRoundStarted())
			setup_evolution()
		else
			SSticker.OnRoundstart(CALLBACK(src, PROC_REF(setup_evolution)))

/mob/living/basic/mining/bileworm/Destroy()
	if(evolve_timer)
		deltimer(evolve_timer)
		evolve_timer = null
	return ..()

/// Hurt worms burrow away (tg BB_BILEWORM_SCARED)
/mob/living/basic/mining/bileworm/proc/on_attacked(datum/source, atom/attacker, attack_flags)
	SIGNAL_HANDLER
	if(!(attack_flags & (ATTACKER_STAMINA_ATTACK | ATTACKER_SHOVING)))
		ai_controller?.set_blackboard_key(WULKAN_BB_BILEWORM_SCARED, TRUE)

/// Evolve 30 minutes into the round (three seconds from now if that is already past)
/mob/living/basic/mining/bileworm/proc/setup_evolution()
	if(QDELETED(src) || !ispath(evolve_path))
		return
	var/time_left = max(30 MINUTES - (world.time - SSticker.round_start_time), 3 SECONDS)
	evolve_timer = addtimer(CALLBACK(src, PROC_REF(evolve)), time_left, TIMER_STOPPABLE)

/mob/living/basic/mining/bileworm/proc/evolve()
	evolve_timer = null
	if(stat == DEAD || !ispath(evolve_path) || !isturf(loc))
		return
	var/mob/living/new_mob = evolve_path
	var/new_name = initial(new_mob.name)
	visible_message(span_warning("[src] ewoluuje w [new_name]!"))
	change_mob_type(evolve_path, loc, new_name, delete_old_mob = TRUE)

/// A player in the worm spits by clicking something out of reach
/mob/living/basic/mining/bileworm/RangedAttack(atom/target, modifiers)
	. = ..()
	var/datum/action/cooldown/mob_cooldown/bileworm_spew/spew = ai_controller?.blackboard[WULKAN_BB_BILEWORM_SPEW]
	spew?.Trigger(target = target)

/mob/living/basic/mining/bileworm/vileworm
	name = "plugawiec"
	desc = "Plugawce to owoc wypaczającego wpływu tej planety na miejscową faunę."
	icon_state = "vileworm"
	icon_living = "vileworm"
	icon_dead = "vileworm_dead"
	maxHealth = 175
	health = 175
	attack_action_path = /datum/action/cooldown/mob_cooldown/bileworm_spew/corrupt
	evolve_path = null

/// Burrow, tunnel to a spot near the target and come out there
/datum/action/cooldown/mob_cooldown/resurface
	name = "Wynurzenie"
	desc = "Zakopuje się i wynurza w innym miejscu, blisko celu. Odnawia się po splunięciu żółcią."
	icon_icon = 'aquila/icons/planets/fauna/wulkan/bileworm.dmi'
	button_icon_state = "bileworm"
	shared_cooldown = MOB_SHARED_COOLDOWN_1 | MOB_SHARED_COOLDOWN_2
	/// Got hit during the jump
	var/jump_damaged = FALSE
	/// How long the jump takes
	var/jump_length = 1 SECONDS
	/// How long a hit during the jump dazes the worm
	var/jump_stun = 2.4 SECONDS
	/// Are we jumping or underground right now
	var/burrowing = FALSE
	/// Where we come out
	var/turf/unburrow_turf
	/// Running timer (jump, tunnel)
	var/burrow_timer

/datum/action/cooldown/mob_cooldown/resurface/Destroy()
	if(burrow_timer)
		deltimer(burrow_timer)
	if(burrowing && !QDELETED(owner))
		emerge()
	unburrow_turf = null
	return ..()

/datum/action/cooldown/mob_cooldown/resurface/Activate(atom/target_atom)
	if(burrowing || !isliving(owner))
		return FALSE
	StartCooldownSelf(INFINITY)
	StartCooldownOthers(INFINITY)
	unburrow_turf = get_unburrow_turf(target_atom)
	if(!unburrow_turf)
		to_chat(owner, span_warning("Nie da się zakopać nigdzie blisko celu!"))
		var/mob/living/living_owner = owner
		// A valid reason to give up on the target
		living_owner.ai_controller?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
		StartCooldownOthers(1.5 SECONDS)
		return TRUE
	burrowing = TRUE
	if(istype(owner, /mob/living/basic/mining/bileworm))
		start_jump()
	else
		dig_in()
	return TRUE

/// The worm jumps into its hole; hitting it meanwhile dazes it
/datum/action/cooldown/mob_cooldown/resurface/proc/start_jump()
	var/mob/living/basic/mining/bileworm/worm = owner
	new /obj/effect/temp_visual/mook_dust(get_turf(worm))
	worm.jumping = TRUE
	var/image/jump_visual = image(worm.icon_jump, worm, "[worm.icon_living]_jump_1")
	for(var/frame in 2 to BILEWORM_JUMP_FRAMES)
		animate(jump_visual, time = jump_length / BILEWORM_JUMP_FRAMES, icon_state = "[worm.icon_living]_jump_[frame]", flags = ANIMATION_CONTINUE)
	worm.icon_state = null
	flick_overlay_view(jump_visual, worm, jump_length)
	jump_damaged = FALSE
	RegisterSignal(worm, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_attacked))
	burrow_timer = addtimer(CALLBACK(src, PROC_REF(finish_jump)), jump_length, TIMER_STOPPABLE)

/datum/action/cooldown/mob_cooldown/resurface/proc/finish_jump()
	burrow_timer = null
	var/mob/living/basic/mining/bileworm/worm = owner
	if(QDELETED(worm))
		return
	UnregisterSignal(worm, COMSIG_ATOM_WAS_ATTACKED)
	worm.jumping = FALSE
	worm.icon_state = worm.stat == DEAD ? worm.icon_dead : worm.icon_living
	if(worm.stat == DEAD)
		burrowing = FALSE
		return
	if(jump_damaged && jump_stun)
		flick_overlay_view(image('icons/effects/effects.dmi', worm, "dazed"), worm, jump_stun)
		worm.Stun(jump_stun)
		// Burrow right after the daze, without another jump, so it cannot be stunned over and over
		burrow_timer = addtimer(CALLBACK(src, PROC_REF(dig_in)), jump_stun, TIMER_STOPPABLE)
		return
	dig_in()

/datum/action/cooldown/mob_cooldown/resurface/proc/on_attacked(datum/source, atom/attacker, attack_flags)
	SIGNAL_HANDLER
	if(!(attack_flags & (ATTACKER_STAMINA_ATTACK | ATTACKER_SHOVING)) && jump_stun)
		jump_damaged = TRUE

/// Go underground (untouchable and unseen) and tunnel to the exit
/datum/action/cooldown/mob_cooldown/resurface/proc/dig_in()
	burrow_timer = null
	var/mob/living/burrower = owner
	if(QDELETED(burrower) || burrower.stat == DEAD)
		burrowing = FALSE
		return
	burrower.ai_controller?.set_blackboard_key(WULKAN_BB_BILEWORM_SCARED, FALSE)
	playsound(burrower, 'sound/effects/break_stone.ogg', 50, TRUE)
	new /obj/effect/temp_visual/mook_dust(get_turf(burrower))
	burrower.status_flags |= GODMODE
	burrower.invisibility = INVISIBILITY_MAXIMUM
	if(unburrow_turf && !is_blocked_turf(unburrow_turf, exclude_mobs = TRUE))
		burrower.forceMove(unburrow_turf)
	burrow_timer = addtimer(CALLBACK(src, PROC_REF(emerge)), rand(7, 12), TIMER_STOPPABLE)

/// Come out of the ground
/datum/action/cooldown/mob_cooldown/resurface/proc/emerge()
	burrow_timer = null
	burrowing = FALSE
	unburrow_turf = null
	var/mob/living/burrower = owner
	if(QDELETED(burrower))
		return
	playsound(burrower, 'sound/effects/break_stone.ogg', 50, TRUE)
	new /obj/effect/temp_visual/mook_dust(get_turf(burrower))
	burrower.status_flags &= ~GODMODE
	burrower.invisibility = initial(burrower.invisibility)
	// Spitting is ready shortly
	StartCooldownOthers(1.5 SECONDS)

/// A random free spot of natural ground in view of the target
/datum/action/cooldown/mob_cooldown/resurface/proc/get_unburrow_turf(atom/target)
	if(isnull(target) || !isturf(target.loc) && !isturf(target))
		return null
	for(var/turf/open/chosen_one in shuffle(oview(5, target)))
		if(wulkan_burrowable_turf(chosen_one) && !is_blocked_turf(chosen_one, exclude_mobs = TRUE))
			return chosen_one

/// Natural ground a worm can dig through (tg: /turf/open/misc)
/proc/wulkan_burrowable_turf(turf/place)
	return istype(place, /turf/open/floor/plating/asteroid) && !islava(place) && !ischasm(place)

/// Spit a barrage of bile globs
/datum/action/cooldown/mob_cooldown/bileworm_spew
	name = "Plucie żółcią"
	desc = "Wypluwa grad grud żółci."
	icon_icon = 'aquila/icons/planets/fauna/wulkan/bileworm.dmi'
	button_icon_state = "bile_glob"
	shared_cooldown = MOB_SHARED_COOLDOWN_1 | MOB_SHARED_COOLDOWN_2
	cooldown_time = 3 SECONDS
	/// Sound of every other shot
	var/projectile_sound = 'aquila/sound/planets/fauna/wulkan/bileworm_spit.ogg'
	/// How many more globs land around the target
	var/additional_shots = 4
	/// Delay between the globs
	var/shot_delay = 0.15 SECONDS
	/// What we spit
	var/acid_type = /obj/effect/bileworm_acid

/datum/action/cooldown/mob_cooldown/bileworm_spew/Activate(atom/target_atom)
	var/turf/target_turf = get_turf(target_atom)
	if(!target_turf)
		return FALSE
	StartCooldownSelf()
	// Burrowing is ready shortly: enough time for a mark and a detonation, or three shots with a kinetic accelerator
	StartCooldownOthers(2 SECONDS)
	new acid_type(get_turf(owner), target_turf)
	playsound(owner, projectile_sound, 70)
	var/list/all_dirs = GLOB.alldirs.Copy()
	for(var/shot in 1 to additional_shots)
		addtimer(CALLBACK(src, PROC_REF(spit_more), target_atom, target_turf, all_dirs, shot), shot * shot_delay)
	return TRUE

/// One of the globs around the target: one guaranteed on it, the rest on random tiles around it
/datum/action/cooldown/mob_cooldown/bileworm_spew/proc/spit_more(atom/target, turf/first_turf, list/all_dirs, shot)
	var/mob/living/firer = owner
	if(QDELETED(firer) || firer.stat == DEAD || QDELETED(target))
		return
	if(!length(all_dirs))
		return
	if(first_turf != get_turf(target))
		// They moved: refresh the tiles around them
		all_dirs.Cut()
		all_dirs += NONE
		all_dirs += GLOB.alldirs
	var/target_dir = pick_n_take(all_dirs)
	var/turf/target_turf = target_dir ? get_step(target, target_dir) : get_turf(target)
	if(target_turf == get_turf(firer) && length(all_dirs))
		target_dir = pick_n_take(all_dirs)
		target_turf = target_dir ? get_step(target, target_dir) : get_turf(target)
	if(!target_turf)
		return
	new acid_type(get_turf(firer), target_turf)
	if(shot % 2 == 0)
		playsound(firer, projectile_sound, 70)

/// The vileworm spits more, faster and nastier bile
/datum/action/cooldown/mob_cooldown/bileworm_spew/corrupt
	name = "Plucie zepsutą żółcią"
	desc = "Wypluwa grad grud zepsutej żółci."
	button_icon_state = "corrupt_bile_glob"
	cooldown_time = 2.5 SECONDS
	acid_type = /obj/effect/bileworm_acid/corrupt
	additional_shots = 6
	shot_delay = 0.1 SECONDS

/// A glob of bile flying in an arc to a tile and burning whatever stands there
/obj/effect/bileworm_acid
	name = "żrąca żółć"
	icon = 'aquila/icons/planets/fauna/wulkan/bileworm.dmi'
	icon_state = "bile_glob"
	layer = ABOVE_ALL_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	/// Damage dealt to everything on the tile it lands on
	var/damage = 20
	/// Tiles travelled per second at maximum range
	var/speed = 5
	/// Maximum range for the speed calculation
	var/max_range = 10
	/// Warning sign on the tile it is about to hit
	var/obj/effect/bileworm_target/target_sign

/obj/effect/bileworm_acid/Initialize(mapload, turf/new_target)
	. = ..()
	if(new_target)
		fire_at(new_target)

/obj/effect/bileworm_acid/Destroy()
	QDEL_NULL(target_sign)
	return ..()

/obj/effect/bileworm_acid/proc/fire_at(turf/target)
	var/turf/start = get_turf(src)
	if(!start || !target)
		return
	forceMove(target) // Straight to the target tile, so everyone there sees us coming
	pixel_x = (start.x - target.x) * world.icon_size
	pixel_y = (start.y - target.y) * world.icon_size
	var/travel_dist = sqrt((start.x - target.x) ** 2 + (start.y - target.y) ** 2)
	// Slightly scale the speed with the distance for fairer gameplay
	var/travel_speed = speed
	if(travel_dist < max_range)
		travel_speed *= 0.5 + travel_dist / max_range * 0.5
	var/travel_time = max(travel_dist / travel_speed * 1 SECONDS, 1)
	animate(src, pixel_x = 0, time = travel_time, flags = ANIMATION_PARALLEL, easing = SINE_EASING | EASE_OUT)
	animate(src, pixel_y = 160, time = travel_time / 2, flags = ANIMATION_PARALLEL, easing = QUAD_EASING | EASE_OUT)
	animate(pixel_y = 0, time = travel_time / 2, easing = QUAD_EASING | EASE_IN)
	target_sign = new(target)
	addtimer(CALLBACK(src, PROC_REF(impact), target), travel_time)

/obj/effect/bileworm_acid/proc/impact(turf/target)
	var/obj/effect/abstract/particle_holder/splash = new(target, /particles/wulkan_bile)
	QDEL_IN(splash, 1.5 SECONDS)
	var/hit_something = FALSE
	for(var/mob/living/victim in target)
		if(victim.status_flags & GODMODE)
			continue
		var/blocked = victim.run_armor_check(null, "melee", armour_penetration = 40, silent = TRUE)
		if(blocked >= 100)
			continue
		hit_something = TRUE
		victim.apply_damage(damage, BURN, null, blocked)
		to_chat(victim, span_userdanger("Trafia cię [name]!"))
	for(var/obj/thing in target)
		if(!thing.density || (thing.resistance_flags & INDESTRUCTIBLE))
			continue
		hit_something = TRUE
		thing.take_damage(damage, BURN, "acid", FALSE)
	if(hit_something)
		playsound(target, 'sound/weapons/sear.ogg', 50, -1)
	qdel(src)

/obj/effect/bileworm_acid/corrupt
	name = "zepsuta żółć"
	icon_state = "corrupt_bile_glob"
	damage = 27

/// Where a glob is about to land
/obj/effect/bileworm_target
	icon = 'aquila/icons/planets/fauna/wulkan/bileworm.dmi'
	icon_state = "projectile_circle"
	layer = BELOW_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE

/particles/wulkan_bile
	icon = 'aquila/icons/planets/fauna/wulkan/goop.dmi'
	icon_state = list("goop_1" = 6, "goop_2" = 2, "goop_3" = 1)
	width = 100
	height = 100
	count = 10
	spawning = 10
	color = "#00ea2b80"
	lifespan = 1.5 SECONDS
	fade = 1 SECONDS
	grow = -0.025
	gravity = list(0, 0.15)
	position = generator(GEN_SPHERE, 0, 8, NORMAL_RAND)
	spin = generator("num", -15, 15, NORMAL_RAND)
	velocity = generator("box", list(-2, 2), list(2, 4), NORMAL_RAND)

/// Burrow under a downed target and swallow it whole (it falls out when the worm dies)
/datum/action/cooldown/mob_cooldown/bileworm_devour
	name = "Pożarcie"
	desc = "Zakopuje się i wynurza pod celem, żeby go pochłonąć. Krótki czas odnowienia, ale cel musi być nieprzytomny."
	icon_icon = 'aquila/icons/planets/fauna/wulkan/bileworm.dmi'
	button_icon_state = "bileworm_dead"
	shared_cooldown = MOB_SHARED_COOLDOWN_2
	/// Running timer of the tunnelling
	var/devour_timer
	/// Is the worm underground
	var/burrowing = FALSE

/datum/action/cooldown/mob_cooldown/bileworm_devour/Destroy()
	if(devour_timer)
		deltimer(devour_timer)
	if(burrowing && !QDELETED(owner))
		var/mob/living/burrower = owner
		burrower.status_flags &= ~GODMODE
		burrower.invisibility = initial(burrower.invisibility)
	return ..()

/datum/action/cooldown/mob_cooldown/bileworm_devour/Activate(atom/target_atom)
	if(burrowing)
		return FALSE
	if(target_atom == owner)
		to_chat(owner, span_warning("Nie możesz zjeść samego siebie!"))
		return FALSE
	if(!isliving(target_atom))
		to_chat(owner, span_warning("To nie jest jedzenie!"))
		return FALSE
	var/mob/living/living_target = target_atom
	if(living_target.stat < UNCONSCIOUS)
		to_chat(owner, span_warning("Nie zjesz tego, póki się rusza! Musi być przynajmniej nieprzytomne."))
		return FALSE
	var/turf/devour_turf = get_turf(living_target)
	if(!wulkan_burrowable_turf(devour_turf))
		to_chat(owner, span_warning("Twój cel leży na czymś, czego nie przekopiesz!"))
		return FALSE
	StartCooldown()
	var/mob/living/devourer = owner
	burrowing = TRUE
	playsound(devourer, 'sound/effects/break_stone.ogg', 50, TRUE)
	new /obj/effect/temp_visual/mook_dust(get_turf(devourer))
	devourer.status_flags |= GODMODE
	devourer.invisibility = INVISIBILITY_MAXIMUM
	devourer.forceMove(devour_turf)
	devour_timer = addtimer(CALLBACK(src, PROC_REF(devour), living_target, devour_turf), rand(7, 12), TIMER_STOPPABLE)
	return TRUE

/datum/action/cooldown/mob_cooldown/bileworm_devour/proc/devour(mob/living/target, turf/devour_turf)
	devour_timer = null
	burrowing = FALSE
	var/mob/living/devourer = owner
	if(QDELETED(devourer))
		return
	playsound(devourer, 'sound/effects/break_stone.ogg', 50, TRUE)
	new /obj/effect/temp_visual/mook_dust(devour_turf)
	devourer.status_flags &= ~GODMODE
	devourer.invisibility = initial(devourer.invisibility)
	if(devourer.stat == DEAD)
		return
	if(QDELETED(target) || target.loc != devour_turf)
		to_chat(devourer, span_warning("Ktoś ukradł ci obiad!"))
		return
	to_chat(target, span_userdanger("Pochłania cię [devourer]!"))
	devourer.visible_message(span_warning("[devourer] pochłania [target]!"))
	devourer.fully_heal()
	playsound(devourer, 'sound/effects/splat.ogg', 50, TRUE)
	log_combat(devourer, target, "devoured")
	// Released on death (content_barfer)
	target.forceMove(devourer)

/datum/ai_controller/basic_controller/bileworm
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic/bileworm,
		BB_TARGET_MINIMUM_STAT = HARD_CRIT,
		WULKAN_BB_BILEWORM_FLEE_DISTANCE = 3,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = null
	planning_subtrees = list(
		/datum/ai_planning_subtree/target_retaliate/check_faction,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/bileworm,
	)

/// The worm aims by feeling the ground, not by sight
/datum/targeting_strategy/basic/bileworm
	ignore_sight = TRUE

/// Devour a downed target, burrow away when scared or approached, otherwise spit
/datum/ai_planning_subtree/bileworm

/datum/ai_planning_subtree/bileworm/SelectBehaviors(datum/ai_controller/controller, delta_time)
	var/mob/living/target = controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(target))
		return
	if(isliving(target) && target.stat >= UNCONSCIOUS)
		if(try_ability(controller, WULKAN_BB_BILEWORM_DEVOUR))
			return SUBTREE_RETURN_FINISH_PLANNING
	if(controller.blackboard[WULKAN_BB_BILEWORM_SCARED] || get_dist(controller.pawn, target) <= controller.blackboard[WULKAN_BB_BILEWORM_FLEE_DISTANCE])
		if(try_ability(controller, WULKAN_BB_BILEWORM_RESURFACE))
			return SUBTREE_RETURN_FINISH_PLANNING
	if(try_ability(controller, WULKAN_BB_BILEWORM_SPEW))
		return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_planning_subtree/bileworm/proc/try_ability(datum/ai_controller/controller, ability_key)
	var/datum/action/cooldown/ability = controller.blackboard[ability_key]
	if(!ability?.IsAvailable())
		return FALSE
	controller.queue_behavior(/datum/ai_behavior/targeted_mob_ability, ability_key, BB_BASIC_MOB_CURRENT_TARGET)
	return TRUE

#undef BILEWORM_JUMP_FRAMES
#undef WULKAN_BB_BILEWORM_SPEW
#undef WULKAN_BB_BILEWORM_RESURFACE
#undef WULKAN_BB_BILEWORM_DEVOUR
#undef WULKAN_BB_BILEWORM_SCARED
#undef WULKAN_BB_BILEWORM_FLEE_DISTANCE
