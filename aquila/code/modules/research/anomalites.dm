/*
 * NAUKA C (BIO7): anomality. Pomysł z Delta-V (mały stworek z rdzenia anomalii z mocą tej anomalii), kod napisany od nowa.
 * Każdy, kto trzyma rdzeń anomalii (D29), może go aktywować drugą akcją w dłoni: rdzeń pyta duchy, a chętny staje się
 * anomalitem tego rodzaju. Wygląd to pomniejszona anomalia, z której pochodzi rdzeń. Po śmierci anomalit zostawia rdzeń.
 */

/// Moc anomalitu dla rodzaju rdzenia: typ rdzenia => nazwa mocy (sama moc jest w anomalite_power)
GLOBAL_LIST_INIT(anomalite_powers, list(
	/obj/item/assembly/signaler/anomaly/pyro = "Podpalenie",
	/obj/item/assembly/signaler/anomaly/grav = "Odepchnięcie",
	/obj/item/assembly/signaler/anomaly/flux = "Wyładowanie",
	/obj/item/assembly/signaler/anomaly/bluespace = "Skok przestrzenny",
	/obj/item/assembly/signaler/anomaly/vortex = "Wir",
	/obj/item/assembly/signaler/anomaly/delimber = "Rozerwanie",
	/obj/item/assembly/signaler/anomaly/hallucination = "Omamy",
	/obj/item/assembly/signaler/anomaly/plasmasoul = "Obłok plazmy",
	/obj/item/assembly/signaler/anomaly/heartbeat = "Puls życia",
	/obj/item/assembly/signaler/anomaly/sparkler = "Iskry",
	/obj/item/assembly/signaler/anomaly/veins = "Upust krwi",
	/obj/item/assembly/signaler/anomaly/phantom = "Zniknięcie",
	/obj/item/assembly/signaler/anomaly/melter = "Rozpuszczenie",
	/obj/item/assembly/signaler/anomaly/transfusion = "Transfuzja",
	/obj/item/assembly/signaler/anomaly/tvstatic = "Szum",
))

/obj/item/assembly/signaler/anomaly
	/// Trwa ankieta duchów na anomalita
	var/anomalite_polling = FALSE

/obj/item/assembly/signaler/anomaly/examine(mob/user)
	. = ..()
	if(get_anomalite_core_type())
		. += span_notice("Rdzeń można obudzić w anomalita: [user.secondary_click_text()] trzymając go w dłoni.")

/// Typ rdzenia z listy mocy anomalitów (podtypy biorą moc rodzica)
/obj/item/assembly/signaler/anomaly/proc/get_anomalite_core_type()
	for(var/core_type in GLOB.anomalite_powers)
		if(istype(src, core_type))
			return core_type
	return null

/obj/item/assembly/signaler/anomaly/attack_self_secondary(mob/user, modifiers)
	. = ..()
	if(!get_anomalite_core_type() || anomalite_polling)
		return
	if(tgui_alert(user, "Obudzić rdzeń w anomalita? Rdzeń zostanie zużyty, jeśli zgłosi się duch.", "Anomalit", list("Tak", "Nie")) != "Tak")
		return
	if(QDELETED(src) || loc != user || anomalite_polling) // drugie okno potwierdzenia nie odpali drugiej ankiety
		return
	INVOKE_ASYNC(src, PROC_REF(poll_anomalite), user)

/obj/item/assembly/signaler/anomaly/proc/poll_anomalite(mob/user)
	anomalite_polling = TRUE
	to_chat(user, span_notice("[src] zaczyna drgać i pulsować. Coś po drugiej stronie słucha..."))
	var/mob/chosen = SSpolling.poll_ghost_candidates(new /datum/poll_config(
		question = "[user.real_name] budzi rdzeń anomalii ([name]). Chcesz zostać anomalitem?",
		check_jobban = ROLE_SENTIENCE,
		poll_time = 20 SECONDS,
		alert_pic = src,
		jump_target = src,
		role_name_text = "anomalit",
		amount_to_pick = 1,
	))
	anomalite_polling = FALSE
	if(QDELETED(src))
		return
	// w trakcie ankiety rdzeń mógł trafić do urządzenia albo pojemnika: nie wyrywamy go stamtąd
	if(!isturf(loc) && !ismob(loc))
		chosen = null
	if(!chosen)
		to_chat(user, span_warning("[src] gaśnie. Nic się nie obudziło."))
		return
	var/mob/living/basic/anomalite/critter = create_anomalite(get_turf(src))
	critter.key = chosen.key
	critter.summoner = WEAKREF(user)
	to_chat(critter, span_boldnotice("Jesteś anomalitem: żywym odpryskiem anomalii. Obudził cię [user.real_name]; pomagaj mu. Twoja moc to „[critter.power_name]”."))
	critter.log_message("was awakened as an anomalite by [key_name(user)]", LOG_GAME)
	log_game("[key_name(user)] awakened an anomalite ([type]) at [AREACOORD(critter)]")

/// Tworzy anomalita z tego rdzenia (rdzeń idzie do środka i wypada po śmierci)
/obj/item/assembly/signaler/anomaly/proc/create_anomalite(turf/where)
	var/core_type = get_anomalite_core_type()
	if(!core_type)
		return null
	var/mob/living/basic/anomalite/critter = new(where)
	critter.set_core(src)
	return critter

/mob/living/basic/anomalite
	name = "anomalit"
	desc = "Mały, żywy odprysk anomalii. Unosi się nad podłogą i drży od energii."
	icon = 'icons/effects/effects.dmi'
	icon_state = "electricity2"
	health = 60
	maxHealth = 60
	speed = 0
	melee_damage = 6
	attack_verb_continuous = "uderza energią"
	attack_sound = 'sound/effects/empulse.ogg'
	speak_emote = list("brzęczy", "trzeszczy")
	movement_type = FLYING
	pass_flags = PASSTABLE
	mob_size = MOB_SIZE_SMALL
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 1500
	unsuitable_atmos_damage = 0
	death_message = "rozpada się, zostawiając po sobie rdzeń."
	gold_core_spawnable = NO_SPAWN
	discovery_points = 0
	/// Rdzeń w środku
	var/obj/item/assembly/signaler/anomaly/core
	/// Typ rdzenia z GLOB.anomalite_powers
	var/core_type
	var/power_name = "Wyładowanie"
	/// Kto obudził rdzeń
	var/datum/weakref/summoner

/mob/living/basic/anomalite/Initialize(mapload)
	. = ..()
	grant_actions_by_list(list(/datum/action/cooldown/mob_cooldown/anomalite_power))

/mob/living/basic/anomalite/Destroy()
	if(core && core.loc == src)
		core.forceMove(drop_location())
	core = null
	return ..()

/mob/living/basic/anomalite/death(gibbed)
	if(core && core.loc == src)
		core.forceMove(drop_location())
		core = null
	. = ..()
	qdel(src)

/mob/living/basic/anomalite/proc/set_core(obj/item/assembly/signaler/anomaly/new_core)
	core = new_core
	core_type = new_core.get_anomalite_core_type()
	power_name = GLOB.anomalite_powers[core_type]
	new_core.forceMove(src)
	var/obj/effect/anomaly/anomaly_path = new_core.anomaly_type
	if(ispath(anomaly_path, /obj/effect/anomaly))
		icon = initial(anomaly_path.icon)
		icon_state = initial(anomaly_path.icon_state)
	var/matrix/shrink = matrix()
	shrink.Scale(0.7, 0.7)
	transform = shrink
	name = "anomalit ([lowertext(power_name)])"
	real_name = name
	for(var/datum/action/cooldown/mob_cooldown/anomalite_power/power in actions)
		power.name = power_name
		power.UpdateButtonIcon()

/mob/living/basic/anomalite/examine(mob/user)
	. = ..()
	. += span_notice("Jego moc to „[power_name]”.")

/// Moc anomalitu na cel. TRUE, gdy moc zadziałała.
/mob/living/basic/anomalite/proc/anomalite_power(atom/target)
	var/turf/target_turf = get_turf(target)
	var/mob/living/victim = isliving(target) ? target : null
	switch(core_type)
		if(/obj/item/assembly/signaler/anomaly/pyro)
			if(!victim)
				return FALSE
			victim.adjust_fire_stacks(3)
			victim.ignite_mob()
			Beam(victim, icon_state = "solar_beam", time = 5)
		if(/obj/item/assembly/signaler/anomaly/grav)
			for(var/mob/living/pushed in orange(2, src))
				if(pushed == src)
					continue
				var/turf/away = get_edge_target_turf(pushed, get_dir(src, pushed) || pick(GLOB.alldirs))
				pushed.throw_at(away, 3, 1)
			new /obj/effect/temp_visual/gravpush(get_turf(src))
		if(/obj/item/assembly/signaler/anomaly/flux)
			if(!victim)
				return FALSE
			Beam(victim, icon_state = "lightning[rand(1,12)]", time = 5)
			victim.electrocute_act(15, src, 1, stun = FALSE)
			victim.Knockdown(2 SECONDS)
		if(/obj/item/assembly/signaler/anomaly/bluespace)
			if(!target_turf || target_turf.density || !(target_turf in view(7, src)))
				return FALSE
			if(!do_teleport(src, target_turf, 0, channel = TELEPORT_CHANNEL_BLUESPACE))
				return FALSE
		if(/obj/item/assembly/signaler/anomaly/vortex)
			for(var/atom/movable/pulled in orange(3, src))
				if(pulled.anchored || pulled == src || !(isitem(pulled) || isliving(pulled)))
					continue
				pulled.throw_at(src, 3, 1)
		if(/obj/item/assembly/signaler/anomaly/delimber)
			if(!victim)
				return FALSE
			victim.apply_damage(15, BRUTE, pick(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
			victim.Knockdown(1 SECONDS)
		if(/obj/item/assembly/signaler/anomaly/hallucination)
			if(!victim)
				return FALSE
			victim.adjust_hallucinations(30 SECONDS)
		if(/obj/item/assembly/signaler/anomaly/plasmasoul)
			if(!target_turf || isspaceturf(target_turf))
				return FALSE
			target_turf.atmos_spawn_air("plasma=15;TEMP=293")
		if(/obj/item/assembly/signaler/anomaly/heartbeat)
			if(!victim)
				return FALSE
			victim.heal_overall_damage(10, 10)
			new /obj/effect/temp_visual/heal(get_turf(victim), "#ff6080")
		if(/obj/item/assembly/signaler/anomaly/sparkler)
			do_sparks(5, TRUE, target_turf || src)
			if(victim)
				victim.adjust_fire_stacks(1)
				victim.ignite_mob()
		if(/obj/item/assembly/signaler/anomaly/veins)
			if(!iscarbon(victim) || victim.blood_volume <= 0)
				return FALSE
			victim.blood_volume = max(victim.blood_volume - 30, 0)
			adjustBruteLoss(-15)
			Beam(victim, icon_state = "drainbeam", time = 5)
		if(/obj/item/assembly/signaler/anomaly/phantom)
			animate(src, alpha = 30, time = 1 SECONDS)
			addtimer(CALLBACK(src, PROC_REF(unfade)), 10 SECONDS)
		if(/obj/item/assembly/signaler/anomaly/melter)
			if(!victim)
				return FALSE
			victim.apply_damage(12, BURN)
			playsound(victim, 'sound/items/welder.ogg', 30, TRUE)
		if(/obj/item/assembly/signaler/anomaly/transfusion)
			if(!iscarbon(victim) || victim.blood_volume >= BLOOD_VOLUME_NORMAL) // nie obcina nadwyżki (szlamoczłowiek zbiera ją do podziału)
				return FALSE
			victim.blood_volume = min(victim.blood_volume + 40, BLOOD_VOLUME_NORMAL)
			Beam(victim, icon_state = "drainbeam", time = 5)
		if(/obj/item/assembly/signaler/anomaly/tvstatic)
			if(!victim)
				return FALSE
			victim.adjust_confusion(6 SECONDS)
			victim.playsound_local(get_turf(victim), 'sound/effects/empulse.ogg', 30, TRUE)
		else
			return FALSE
	log_combat(src, target, "used anomalite power [power_name] on")
	return TRUE

/mob/living/basic/anomalite/proc/unfade()
	animate(src, alpha = 255, time = 1 SECONDS)

/datum/action/cooldown/mob_cooldown/anomalite_power
	name = "Moc anomalii"
	desc = "Używa mocy anomalii, z której powstał anomalit. Kliknij cel."
	icon_icon = 'icons/obj/assemblies/new_assemblies.dmi'
	button_icon_state = "anomaly core"
	cooldown_time = 15 SECONDS
	click_to_activate = TRUE
	shared_cooldown = NONE

/datum/action/cooldown/mob_cooldown/anomalite_power/Activate(atom/target)
	var/mob/living/basic/anomalite/critter = owner
	if(!istype(critter) || critter.stat)
		return FALSE
	if(get_dist(critter, target) > 7)
		critter.balloon_alert(critter, "za daleko")
		return FALSE
	if(!critter.anomalite_power(target))
		critter.balloon_alert(critter, "nie działa na to")
		return FALSE
	StartCooldown()
	return TRUE
