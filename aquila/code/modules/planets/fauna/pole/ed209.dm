// AQUILA - fauna planet, grupa pole: ED-209 Syndykatu.
// Port: tgstation code/modules/mob/living/basic/bots/ed209/ed209.dm:152 (/mob/living/basic/bot/secbot/ed209/nukie) i AI
// ed209_nukie_ai.dm (drzewo ed209_syndicate.bt.json: zwykłe cele, trzyma 2-3 kratki i strzela), AGPLv3, jako podtyp naszego
// basic ED-209. Sprite: nasz icons/mob/aibots.dmi (red209*, ten sam stan co w tg).
// Różnice: strażnik ruin Syndykatu na planecie, bez nadajnika zrzutu dla nukeopsów, bez szarży (nasz ED-209 jej nie ma) i bez
// jazdy; pocisk 5,56 mm (u nas nie ma 7 mm z tg), po emagu dalej kule (nie mamy słabej rakiety); nie aresztuje i nie słucha
// wezwań; po zniszczeniu bez broni do zabrania. Drzewo zachowań to jeden liść w kodzie (nasze basic boty idą drzewami).

/mob/living/basic/bot/secbot/ed209/syndicate
	name = "\improper Robot ED-209(+1) Syndykatu"
	desc = "Chwila, ten jest czerwony? To nie wróży nic dobrego... prawda?"
	icon_state = "red2091"
	light_color = "#5c0909"
	faction = list(FACTION_SYNDICATE)
	maxHealth = 250
	health = 250
	obj_damage = 60
	bot_mode_flags = BOT_MODE_ON
	radio_key = /obj/item/encryptionkey/syndicate
	radio_channel = RADIO_CHANNEL_SYNDICATE
	declare_arrests = FALSE
	idcheck = FALSE
	weaponscheck = FALSE
	check_records = FALSE
	hackables = "blokady bojowe"
	shot_delay = 1.5 SECONDS
	ai_controller = /datum/ai_controller/basic_controller/ed209_syndicate

/mob/living/basic/bot/secbot/ed209/syndicate/Initialize(mapload, created_name, created_lasercolor)
	. = ..()
	base_icon_state = "red209"
	update_appearance()

/mob/living/basic/bot/secbot/ed209/syndicate/set_weapon()
	projectile = /obj/item/projectile/bullet/a556
	shoot_sound = 'sound/weapons/gunshot_smg.ogg'

/// Nie aresztuje nikogo, po prostu walczy
/mob/living/basic/bot/secbot/ed209/syndicate/is_valid_work_target(atom/target)
	return FALSE

/mob/living/basic/bot/secbot/ed209/syndicate/retaliate(mob/living/carbon/human/attacker)
	if(!isliving(attacker) || !ai_controller || stat == DEAD || client || faction_check_mob(attacker))
		return
	ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, attacker)

/mob/living/basic/bot/secbot/ed209/syndicate/explode()
	var/atom/drop_spot = drop_location()
	new /obj/item/assembly/prox_sensor(drop_spot)
	if(prob(50))
		new /obj/item/bodypart/l_leg/robot(drop_spot)
	if(prob(25))
		new /obj/item/bodypart/r_leg/robot(drop_spot)
	new /obj/effect/decal/cleanable/oil(drop_spot)
	visible_message(span_boldnotice("[src] rozpada się na kawałki!"))
	do_sparks(3, TRUE, src)

/datum/ai_controller/basic_controller/ed209_syndicate
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	behavior_nodes = list(/datum/bt_node/ai_behavior/ed209_syndicate_combat)

/**
 * Jedyny liść drzewa ED-209 Syndykatu: wypatruje cel w zasięgu 9, trzyma się 2-3 kratki od niego i strzela
 * (tg: ed209_syndicate.bt.json z BB_RANGED_SKIRMISH_MIN/MAX 2 i 3). Bez celu czasem rusza się losowo.
 */
/datum/bt_node/ai_behavior/ed209_syndicate_combat
	time_between_perform = 0.5 SECONDS
	/// Zasięg wypatrywania celu
	var/vision_range = 9
	/// Najmniejsza odległość od celu
	var/min_distance = 2
	/// Największa odległość od celu
	var/max_distance = 3

/datum/bt_node/ai_behavior/ed209_syndicate_combat/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/basic/bot/secbot/ed209/bot = controller.pawn
	if(!istype(bot) || bot.stat != CONSCIOUS || !(bot.bot_mode_flags & BOT_MODE_ON))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	var/datum/targeting_strategy/strategy = GET_TARGETING_STRATEGY(controller.blackboard[BB_TARGETING_STRATEGY])
	var/mob/living/target = controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(target) || !strategy.can_attack(bot, target, vision_range) || get_dist(bot, target) > vision_range)
		target = find_target(bot, strategy)
		if(isnull(target))
			controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
			controller.ai_movement.stop_moving_towards(controller)
			if(prob(10) && isturf(bot.loc))
				step(bot, pick(GLOB.cardinals))
			return AI_BEHAVIOR_DELAY
		controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, target)
	var/distance = get_dist(bot, target)
	if(distance > max_distance)
		controller.ai_movement.start_moving_towards(controller, target, max_distance)
	else
		controller.ai_movement.stop_moving_towards(controller)
		if(distance < min_distance && isturf(bot.loc))
			step_away(bot, target)
	bot.face_atom(target)
	bot.shoot_at(target)
	return AI_BEHAVIOR_DELAY

/datum/bt_node/ai_behavior/ed209_syndicate_combat/proc/find_target(mob/living/basic/bot/secbot/ed209/bot, datum/targeting_strategy/strategy)
	var/mob/living/best
	var/best_distance = INFINITY
	for(var/mob/living/candidate in view(vision_range, bot))
		if(candidate == bot || !strategy.can_attack(bot, candidate, vision_range))
			continue
		var/distance = get_dist(bot, candidate)
		if(distance < best_distance)
			best = candidate
			best_distance = distance
	return best

/datum/bt_node/ai_behavior/ed209_syndicate_combat/finish_action(datum/ai_controller/controller, succeeded)
	controller.ai_movement?.stop_moving_towards(controller)
	return ..()
