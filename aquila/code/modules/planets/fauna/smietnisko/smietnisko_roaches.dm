// AQUILA - fauna planet, śmietnisko: karaluchy z bronią i krwawy karaluch.
// Port: tgstation code/modules/mob/living/basic/vermin/cockroach/cockroach.dm (glockroach, mobroach, gangroach, bloodroach),
// kod AGPLv3; sprite'y tg icons/mob/simple/animal.dmi (CC BY-SA 3.0) w aquila/icons/planets/fauna/smietnisko/roaches.dmi.
// Różnice względem tg:
// - podtypy naszego karalucha z Bee (/mob/living/basic/cockroach), AI na naszym rdzeniu Bee zamiast drzew zachowań tg:
//   strzelanie przez basic_ranged_attack_subtree (jak nasz hivebot), bez komponentu ranged_mob_full_auto (dotyczy gracza);
// - pocisk wylatuje bez łuski (jak w naszym hivebocie), więc nie ma łuski „0.9mm”;
// - gangroach bez sługi szczurzego króla (nasz król to simple_animal, decyzja D1/D8 portu basic mobów);
// - bloodroach: rozbryzg krwi w promieniu 2 i krew na mobach jak w tg, bez nastroju „splattered_with_blood” (nie mamy go);
//   tg pomija rozbryzg przy śmierci od środka owadobójczego (TRAIT_BUGKILLER_DEATH), którego nie mamy.

/obj/item/projectile/smietnisko_glockroach
	name = "pocisk 0.9mm"
	icon_state = "bullet"
	damage = 10 // tyle co hivebot
	damage_type = BRUTE

/// Karaluch z pistoletem
/mob/living/basic/cockroach/glockroach
	name = "glokaluch"
	desc = "O KURDE, TEN KARALUCH MA SPLUWĘ!"
	icon = 'aquila/icons/planets/fauna/smietnisko/roaches.dmi'
	icon_state = "glockroach"
	icon_living = "glockroach"
	icon_dead = "glockroach"
	melee_damage = 6
	obj_damage = 10
	gold_core_spawnable = HOSTILE_SPAWN
	faction = list(FACTION_HOSTILE, FACTION_MAINT_CREATURES)
	ai_controller = /datum/ai_controller/basic_controller/smietnisko_glockroach
	/// Ile strzałów w serii
	var/burst_shots
	/// Odstęp między strzałami (seriami)
	var/ranged_cooldown = 1 SECONDS

/mob/living/basic/cockroach/glockroach/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/ranged_attacks, projectile_type = /obj/item/projectile/smietnisko_glockroach, burst_shots = burst_shots, cooldown_time = ranged_cooldown)

/// Karaluch gangster z rynsztoka
/mob/living/basic/cockroach/glockroach/gang
	name = "gangaluch"
	desc = "Ten karaluch dorastał po złej stronie ulicy i wpadł w złe towarzystwo."
	icon_state = "glockroach_sewer"
	icon_living = "glockroach_sewer"
	icon_dead = "glockroach_sewer"
	health = 2
	maxHealth = 2
	gold_core_spawnable = NO_SPAWN

/// Karaluch z pistoletem maszynowym
/mob/living/basic/cockroach/glockroach/mobroach
	name = "mafialuch"
	desc = "JESTEŚMY UGOTOWANI, TEN KARALUCH MA TOMMY GUNA!"
	icon_state = "mobroach"
	icon_living = "mobroach"
	icon_dead = "mobroach"
	burst_shots = 4
	ranged_cooldown = 2 SECONDS

/// Karaluch napity krwią: przy śmierci rozbryzguje ją dookoła
/mob/living/basic/cockroach/bloodroach
	name = "krwawy karaluch"
	desc = "Ten karaluch opił się krwi z tuneli serwisowych i jego tłusty pancerz lśni na czerwono. Niewiarygodnie obrzydliwe."
	icon = 'aquila/icons/planets/fauna/smietnisko/roaches.dmi'
	icon_state = "bloodroach"
	icon_living = "bloodroach"
	icon_dead = "bloodroach_no_animation"
	health = 3
	maxHealth = 3

/mob/living/basic/cockroach/bloodroach/Initialize(mapload)
	. = ..()
	var/static/list/blood_loot = list(/obj/effect/decal/cleanable/blood/gibs/old)
	AddElement(/datum/element/death_drops, blood_loot)

/mob/living/basic/cockroach/bloodroach/death(gibbed)
	if(stat != DEAD)
		splatter_blood()
	return ..()

/// Krew na wszystkich polach w zasięgu 2 i na stojących tam mobach
/mob/living/basic/cockroach/bloodroach/proc/splatter_blood()
	for(var/turf/messy_turf in view(2, src))
		if(isclosedturf(messy_turf))
			continue
		new /obj/effect/decal/cleanable/blood(messy_turf)
		for(var/mob/living/mob_in_turf in messy_turf)
			if(mob_in_turf == src)
				continue
			mob_in_turf.visible_message(span_danger("[mob_in_turf] zostaje ochlapany krwią!"), span_userdanger("Ochlapuje cię krew!"))
			mob_in_turf.add_blood_DNA(list("Non-human DNA" = random_blood_type()))
			playsound(mob_in_turf, 'sound/effects/splat.ogg', 50, TRUE, SILENCED_SOUND_EXTRARANGE)

/// Glokaluch: strzela do wszystkiego spoza frakcji, poza tym je mrówki jak zwykły karaluch
/datum/ai_controller/basic_controller/smietnisko_glockroach
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_traits = STOP_MOVING_WHEN_PULLED
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/simple_find_target,
		/datum/ai_planning_subtree/basic_ranged_attack_subtree/smietnisko_glockroach,
		/datum/ai_planning_subtree/random_speech/cockroach,
		/datum/ai_planning_subtree/find_and_hunt_target/cockroach,
	)

/datum/ai_planning_subtree/basic_ranged_attack_subtree/smietnisko_glockroach
	ranged_attack_behavior = /datum/ai_behavior/basic_ranged_attack/smietnisko_glockroach

/datum/ai_behavior/basic_ranged_attack/smietnisko_glockroach
	action_cooldown = 1 SECONDS
