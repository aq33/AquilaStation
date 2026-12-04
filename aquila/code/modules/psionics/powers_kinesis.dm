// NAUKA C (PSI1): moce z dziedziny „Psychokineza” (Aurora, Sojourn, Delta-V). Samą telekinezę daje mutacja.

/// Przyciągnięcie (Aurora, Pull): cel albo przedmiot leci do ciebie, przedmiot prosto do ręki
/datum/action/cooldown/spell/psionic/pull
	name = "Przyciągnięcie"
	desc = "Przyciąga kliknięty przedmiot albo osobę. Przedmiot ląduje w twojej dłoni."
	button_icon_state = "void_magnet"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 10 SECONDS

/datum/action/cooldown/spell/psionic/pull/is_valid_target(atom/cast_on)
	var/atom/movable/thing = cast_on
	// przedmiot w locie ma już swój rzut (np. psychokinetyczny z podbitym throwforce), którego nowy throw_at by nie zakończył
	// tylko z podłogi: przedmiot w pojemniku albo w czyimś ekwipunku nie wylatuje z niego mimo UI schowka
	if(!istype(thing) || thing.anchored || thing.throwing || thing == owner || !isturf(thing.loc))
		to_chat(owner, span_warning("Tego nie da się przyciągnąć."))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/psionic/pull/cast(atom/movable/cast_on)
	. = ..()
	if(isitem(cast_on) && get_dist(owner, cast_on) <= 1)
		owner.put_in_hands(cast_on)
		return
	if(isitem(cast_on))
		cast_on.throw_at(owner, get_dist(owner, cast_on), 2, owner, callback = CALLBACK(src, PROC_REF(catch_item), cast_on))
	else
		cast_on.throw_at(get_step(owner, get_dir(owner, cast_on)), get_dist(owner, cast_on), 2, owner)
	if(isliving(cast_on))
		log_combat(owner, cast_on, "psionically pulled")

/datum/action/cooldown/spell/psionic/pull/proc/catch_item(obj/item/thing)
	if(!QDELETED(thing) && !QDELETED(owner) && owner.Adjacent(thing))
		owner.put_in_hands(thing)

/// Rzut psychokinetyczny (Aurora, Throw): trzymany przedmiot leci jak pocisk
/datum/action/cooldown/spell/psionic/kinetic_throw
	name = "Rzut psychokinetyczny"
	desc = "Ciska trzymanym przedmiotem w kliknięty cel z siłą umysłu (co najmniej 10 obrażeń)."
	button_icon_state = "repulse"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 5 SECONDS
	glimmer_min = 2
	glimmer_max = 6

/datum/action/cooldown/spell/psionic/kinetic_throw/cast(atom/cast_on)
	. = ..()
	var/obj/item/thrown = owner.get_active_held_item()
	if(!thrown || HAS_TRAIT(thrown, TRAIT_NODROP))
		to_chat(owner, span_warning("Nie masz w dłoni niczego, czym dałoby się rzucić."))
		return
	owner.dropItemToGround(thrown, silent = TRUE)
	if(isliving(cast_on))
		log_combat(owner, cast_on, "psionically hurled [thrown] at")
	// obrażenia zadaje samo trafienie (hitby z throwforce), więc na czas lotu podbijamy throwforce i przywracamy je po lądowaniu
	var/old_throwforce = thrown.throwforce
	thrown.throwforce = max(10, old_throwforce) + psi_rank() * 2
	if(!thrown.throw_at(cast_on, 7, 4, owner, callback = CALLBACK(src, PROC_REF(restore_throwforce), thrown, old_throwforce)))
		thrown.throwforce = old_throwforce

/datum/action/cooldown/spell/psionic/kinetic_throw/proc/restore_throwforce(obj/item/thrown, old_throwforce)
	if(!QDELETED(thrown))
		thrown.throwforce = old_throwforce

/// Uchwyt (Aurora, Grip): unieruchamia cel, a przy randze 4+ też go ściska
/datum/action/cooldown/spell/psionic/grip
	name = "Uchwyt"
	desc = "Niewidzialna dłoń unieruchamia cel. Przy wyższej randze także go ściska."
	button_icon_state = "spellcard"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 8
	cooldown_time = 30 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/grip/cast(mob/living/cast_on)
	. = ..()
	cast_on.Immobilize(3 SECONDS)
	to_chat(cast_on, span_userdanger("Niewidzialna dłoń zaciska się na tobie!"))
	if(psi_rank() >= 4)
		cast_on.apply_damage(20, BRUTE, BODY_ZONE_HEAD)
		cast_on.Knockdown(2 SECONDS)
	log_combat(owner, cast_on, "psionically gripped")

/// Pięść psychokinetyczna (Aurora, Sojourn): cios z odrzutem o 2 kafle
/datum/action/cooldown/spell/psionic/psi_punch
	name = "Pięść psychokinetyczna"
	desc = "Cios siłą umysłu, który odrzuca stojącego obok o 2 kafle."
	button_icon_state = "cultfist"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 1
	cooldown_time = 8 SECONDS
	glimmer_min = 1
	glimmer_max = 4

/datum/action/cooldown/spell/psionic/psi_punch/cast(mob/living/cast_on)
	. = ..()
	owner.do_attack_animation(cast_on)
	cast_on.apply_damage(10 + psi_rank() * 3, BRUTE)
	playsound(cast_on, 'sound/weapons/punch1.ogg', 50, TRUE)
	cast_on.throw_at(get_ranged_target_turf(cast_on, get_dir(owner, cast_on), 2), 2, 2, owner)
	cast_on.visible_message(span_danger("Niewidzialna pięść odrzuca [cast_on]!"))
	log_combat(owner, cast_on, "psionically punched")

/// Fala uderzeniowa (Aurora, Shockwave): przewraca i rani przed tobą, magbuty chronią
/datum/action/cooldown/spell/psionic/shockwave
	name = "Fala uderzeniowa"
	desc = "Fala siły na 5 kafli przed tobą przewraca i rani. Magbuty chronią przed przewróceniem."
	button_icon_state = "repulse"
	psi_domain = PSI_DOMAIN_KINESIS
	cooldown_time = 30 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/shockwave/cast(atom/cast_on)
	. = ..()
	var/turf/start = get_turf(owner)
	var/turf/finish = get_ranged_target_turf(owner, owner.dir, 5)
	playsound(start, 'sound/magic/repulse.ogg', 60, TRUE)
	for(var/turf/wave_turf as anything in getline(start, finish))
		if(wave_turf == start)
			continue
		new /obj/effect/temp_visual/kinetic_blast(wave_turf)
		for(var/mob/living/victim in wave_turf)
			if(victim.psionic_shielded())
				continue
			victim.apply_damage(10, BRUTE)
			if(!HAS_TRAIT(victim, TRAIT_NEGATES_GRAVITY))
				victim.Knockdown(3 SECONDS)
			log_combat(owner, victim, "hit with a psionic shockwave")

/// Osobliwość (Aurora, Singularity): przez 10 s ściąga wszystko w promieniu 4 do punktu
/datum/action/cooldown/spell/psionic/singularity
	name = "Osobliwość"
	desc = "Przez 10 sekund w klikniętym miejscu wiruje punkt, który ściąga wszystko w promieniu 4 kafli."
	button_icon_state = "void_magnet"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 7
	psi_target_living = FALSE
	cooldown_time = 60 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/singularity/cast(atom/cast_on)
	. = ..()
	new /obj/effect/psionic_singularity(get_turf(cast_on), owner)

/obj/effect/psionic_singularity
	name = "wir psioniczny"
	desc = "Wirujący punkt zgniecionej przestrzeni."
	icon = 'icons/effects/effects.dmi'
	icon_state = "bluestream_fade"
	anchored = TRUE
	/// Psionik, którego nie ściąga
	var/datum/weakref/creator
	/// Sekundy do zniknięcia (liczone przez delta_time, nie przez liczbę wywołań)
	var/time_left = 10

/obj/effect/psionic_singularity/Initialize(mapload, mob/living/caster)
	. = ..()
	creator = WEAKREF(caster)
	START_PROCESSING(SSobj, src)

/obj/effect/psionic_singularity/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/effect/psionic_singularity/process(delta_time)
	time_left -= delta_time
	if(time_left <= 0)
		qdel(src)
		return
	var/mob/caster = creator?.resolve()
	for(var/atom/movable/thing in orange(4, src))
		if(thing.anchored || thing == caster || isobserver(thing) || iscameramob(thing)) // duchy i oko SI nie mają masy
			continue
		var/mob/pulled_mob = thing
		if(istype(pulled_mob) && pulled_mob.psionic_shielded())
			continue
		step_towards(thing, src)

/// Staza (Aurora, Stasis): sieć energii unieruchamia cel na 10 s albo do jej zniszczenia
/datum/action/cooldown/spell/psionic/stasis
	name = "Staza"
	desc = "Sieć energii unieruchamia cel na 10 sekund. Sieć można rozbić."
	button_icon_state = "shield"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 7
	cooldown_time = 40 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/stasis/cast(mob/living/cast_on)
	. = ..()
	new /obj/structure/psionic_stasis(get_turf(cast_on), cast_on)
	log_combat(owner, cast_on, "trapped in psionic stasis")

/obj/structure/psionic_stasis
	name = "sieć stazy"
	desc = "Migocząca sieć energii, która trzyma kogoś w miejscu."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shield-old"
	anchored = TRUE
	density = FALSE
	max_integrity = 100
	layer = ABOVE_MOB_LAYER
	/// Uwięziony
	var/datum/weakref/trapped

/obj/structure/psionic_stasis/Initialize(mapload, mob/living/victim)
	. = ..()
	if(victim)
		trapped = WEAKREF(victim)
		victim.Immobilize(10 SECONDS)
		to_chat(victim, span_userdanger("Sieć energii oplata cię i trzyma w miejscu!"))
	QDEL_IN(src, 10 SECONDS)

/obj/structure/psionic_stasis/Destroy()
	var/mob/living/victim = trapped?.resolve()
	if(victim)
		victim.SetImmobilized(0)
	return ..()

/// Krzyk psychokinetyczny (Delta-V, Sojourn): tłucze lampy w promieniu 10
/datum/action/cooldown/spell/psionic/kinetic_scream
	name = "Krzyk psychokinetyczny"
	desc = "Bezgłośny krzyk tłucze wszystkie lampy w promieniu 10 kafli."
	button_icon_state = "blind"
	psi_domain = PSI_DOMAIN_KINESIS
	cooldown_time = 60 SECONDS
	glimmer_min = 10
	glimmer_max = 20

/datum/action/cooldown/spell/psionic/kinetic_scream/cast(atom/cast_on)
	. = ..()
	for(var/obj/machinery/light/lamp in range(10, owner))
		lamp.break_light_tube()

/// Rozdarcie (Aurora, Rend): mocny cios albo rozbicie drzwi i słabych ścian
/datum/action/cooldown/spell/psionic/rend
	name = "Rozdarcie"
	desc = "Rozdziera to, czego dotykasz: zadaje ciężkie rany, niszczy drzwi i konstrukcje, a przy randze 5 rozbiera zwykłe ściany."
	button_icon_state = "gib"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_range = 1
	psi_target_living = FALSE
	cooldown_time = 35 SECONDS
	glimmer_min = 5
	glimmer_max = 15

/datum/action/cooldown/spell/psionic/rend/cast(atom/cast_on)
	. = ..()
	owner.do_attack_animation(cast_on)
	if(isliving(cast_on))
		var/mob/living/victim = cast_on
		victim.apply_damage(20 + psi_rank() * 4, BRUTE)
		log_combat(owner, victim, "psionically rent")
	else if(istype(cast_on, /turf/closed/wall) && !istype(cast_on, /turf/closed/wall/r_wall))
		if(psi_rank() < 5)
			to_chat(owner, span_warning("Ściana drży, ale jesteś za słaby, żeby ją rozedrzeć."))
			return
		var/turf/closed/wall/wall = cast_on
		wall.dismantle_wall()
	else if(isobj(cast_on))
		var/obj/thing = cast_on
		thing.take_damage(100, BRUTE, MELEE)
	playsound(cast_on, 'sound/effects/meteorimpact.ogg', 50, TRUE)

/// Zatrzymanie czasu (Aurora, Time Stop): zamraża wszystko w promieniu 2. Tylko dla antagonistów (D74).
/datum/action/cooldown/spell/psionic/time_stop
	name = "Zatrzymanie czasu"
	desc = "Zamraża czas wokół ciebie w promieniu 2 kafli. Ciebie nie dotyczy."
	button_icon_state = "time"
	psi_domain = PSI_DOMAIN_KINESIS
	psi_antag_only = TRUE
	cooldown_time = 120 SECONDS
	glimmer_min = 20
	glimmer_max = 40

/datum/action/cooldown/spell/psionic/time_stop/cast(atom/cast_on)
	. = ..()
	new /obj/effect/timestop(get_turf(owner), 2, 5 SECONDS, list(owner))
