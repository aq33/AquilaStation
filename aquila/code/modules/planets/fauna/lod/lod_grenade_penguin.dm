// AQUILA: pingwin z granatem (grenade penguin) - port of Space Station 14 Resources/Prototypes/Entities/Mobs/NPCs/animals.yml
// (MobGrenadePenguin) and Resources/Prototypes/NPCs/grenadepenguin.yml (HTN; MIT) as a subtype of our penguin
// (mob/living/basic/pets/penguin.dm). Sprites: Space Station 14 Resources/Textures/Mobs/Animals/grenadepenguin.rsi
// (penguin, dead, inhand-left, inhand-right; CC-BY-SA-3.0, "Created by EmoGarbage404, inhands by mubururu_ (github)"),
// converted to aquila/icons/planets/fauna/lod/grenade_penguin*.dmi.
// What it does, as in SS14: a Syndicate penguin that goes straight for the nearest enemy and bites it, never fleeing nor
// changing its target; it wriggles out when held or pulled; picked up and used in hand it arms the grenade (10 s fuse,
// beeping every second); it also blows up when killed.
// Changes against SS14:
// - softened explosion (light 2, heavy 1, no devastation; SS14: about a medium grenade) and 50 health instead of SS14's
//   200 health that explodes at 50 damage (same thing in practice);
// - our escape_captivity subtree stands in for SS14's unbuckle/escape container/break pull HTN branches.

/mob/living/basic/pet/penguin/grenade
	name = "pingwin z granatem"
	real_name = "pingwin"
	desc = "Mały pingwin z granatem przywiązanym do szyi. Syndykat odławia je na lodowych zadupiach planet."
	icon = 'aquila/icons/planets/fauna/lod/grenade_penguin.dmi'
	icon_state = "grenade_penguin"
	icon_living = "grenade_penguin"
	icon_dead = "grenade_penguin_dead"
	faction = list(FACTION_SYNDICATE)
	maxHealth = 50
	health = 50
	melee_damage = 5
	attack_verb_continuous = "dziobie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	combat_mode = TRUE
	mob_size = MOB_SIZE_SMALL
	can_be_held = TRUE
	held_state = "grenade_penguin"
	held_lh = 'aquila/icons/planets/fauna/lod/grenade_penguin_held_lh.dmi'
	held_rh = 'aquila/icons/planets/fauna/lod/grenade_penguin_held_rh.dmi'
	worn_slot_flags = NONE
	gold_core_spawnable = NO_SPAWN
	weather_immunities = list("snow")
	ai_controller = /datum/ai_controller/basic_controller/grenade_penguin
	/// Timer of the armed fuse
	var/fuse_timer
	/// Seconds left on the fuse
	var/fuse_left = 0
	/// The holder we are carried in, if any
	var/obj/item/clothing/head/mob_holder/current_holder

/mob/living/basic/pet/penguin/grenade/Initialize(mapload)
	. = ..()
	// "Too angry to juke": it never runs away
	RemoveElement(/datum/element/ai_flee_while_injured)
	AddElement(/datum/element/death_explosion, -1, 1, 2, 0, TRUE)
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/mob/living/basic/pet/penguin/grenade/Destroy()
	if(fuse_timer)
		deltimer(fuse_timer)
		fuse_timer = null
	set_holder(null)
	return ..()

/// Picked up: listen for the holder being used in hand
/mob/living/basic/pet/penguin/grenade/proc/on_moved(datum/source, atom/old_loc, dir)
	SIGNAL_HANDLER
	set_holder(istype(loc, /obj/item/clothing/head/mob_holder) ? loc : null)

/mob/living/basic/pet/penguin/grenade/proc/set_holder(obj/item/clothing/head/mob_holder/new_holder)
	if(current_holder == new_holder)
		return
	if(current_holder)
		UnregisterSignal(current_holder, COMSIG_ITEM_ATTACK_SELF)
	current_holder = new_holder
	if(current_holder)
		RegisterSignal(current_holder, COMSIG_ITEM_ATTACK_SELF, PROC_REF(on_holder_used))

/mob/living/basic/pet/penguin/grenade/proc/on_holder_used(obj/item/source, mob/user)
	SIGNAL_HANDLER
	if(fuse_timer || stat == DEAD)
		return
	to_chat(user, span_warning("Wyciągasz zawleczkę z granatu na szyi [src]!"))
	log_bomber(user, "armed a grenade penguin", src)
	arm()

/// Start the 10 second fuse, beeping every second
/mob/living/basic/pet/penguin/grenade/proc/arm(fuse = 10)
	if(fuse_timer || stat == DEAD)
		return
	fuse_left = fuse
	visible_message(span_danger("Granat na szyi [src] zaczyna pikać!"))
	playsound(src, 'sound/weapons/armbomb.ogg', 60, TRUE)
	fuse_timer = addtimer(CALLBACK(src, PROC_REF(fuse_tick)), 1 SECONDS, TIMER_STOPPABLE | TIMER_LOOP)

/mob/living/basic/pet/penguin/grenade/proc/fuse_tick()
	if(QDELETED(src))
		return
	fuse_left--
	if(fuse_left > 0)
		playsound(src, 'sound/items/timer.ogg', 40, FALSE)
		return
	deltimer(fuse_timer)
	fuse_timer = null
	detonate()

/// Boom (the death_explosion element does the explosion and removes the body)
/mob/living/basic/pet/penguin/grenade/proc/detonate()
	if(stat == DEAD)
		return
	if(current_holder)
		var/obj/item/clothing/head/mob_holder/holder = current_holder
		set_holder(null)
		holder.release()
	death()

/datum/ai_controller/basic_controller/grenade_penguin
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_TARGET_MINIMUM_STAT = HARD_CRIT,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate/check_faction,
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
		/datum/ai_planning_subtree/random_speech/penguin,
	)
