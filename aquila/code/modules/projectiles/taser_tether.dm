// Żandarmeria cz. 2 (A27): paralizator X24 na uwięzi.
// Port BeeStation/BeeStation-Hornet code/modules/projectiles/projectile/energy/stun.dm (elektroda na przewodzie, status tased).
// Sprite wiązki: BeeStation/BeeStation-Hornet icons/effects/beam.dmi (stany electrodes, electrodes_nozap),
// licencja CC BY-SA 3.0 → aquila/icons/effects/taser_beam.dmi.
// Różnice względem Bee:
// - tylko X24 (nabój /obj/item/ammo_casing/tazer); paralizator cyborga X25 i elektrody e-gunów zostają bez zmian,
// - X24 to broń prochowa z kasetą, więc rażenie nie pobiera energii, tylko trwa do 8 s,
// - zawał (10%, jak dawny X24) tylko po pełnym 8-sekundowym rażeniu,
// - stamina przez naszą pulę (adjustStaminaLoss), wyczerpany cel jest paraliżowany jak w Bee,
// - przewodu nie zrywa przechodzący (brak reagujących segmentów wiązki), bez dźwięku w pętli,
// - dociąganie do celu ze statusem „Arrest” czyta kartotekę ochrony tak jak HUD (imię z twarzy albo karty),
// - status trzyma broń i strzelca przez weakref.

#define AQ_MOVESPEED_TASED "aq_tased"
#define AQ_MOVESPEED_TASING "aq_tasing"
/// Strzelec razi kogoś (źródło: REF statusu)
#define TRAIT_AQ_TASING "aq_tasing"

/obj/item/gun/ballistic/tazer
	desc = "Broń obezwładniająca opracowana przez CzanekCorp. Wystrzeliwuje elektrody na przewodzie (zasięg 4 metry): dopóki trzymasz paralizator i widzisz cel, razi go przez 8 sekund, a cel nie odejdzie dalej niż 6 metrów. Prawy przycisk (przy intencjach: rozbrajanie) zrywa połączenie. Po każdym strzale kasetę trzeba wymienić ręcznie."

/obj/item/ammo_casing/tazer
	projectile_type = /obj/item/projectile/energy/electrode/aq_tether

/obj/item/projectile/energy/electrode/aq_tether
	name = "elektrody paralizatora"
	icon_state = null
	hitsound = null
	range = 4
	speed = 0.4
	stutter = 0
	jitter = 0
	// Zamiast natychmiastowej dezorientacji rażenie przez status
	disorient_length = 0
	disorient_damage = 0
	disorient_status_length = 0
	/// Ile staminy na sekundę zabiera rażenie
	var/tase_stamina = 50
	/// Najdłuższe rażenie (pełne rażenie może dać zawał)
	var/max_duration = 8 SECONDS
	/// Jak daleko może odejść cel, zanim przewód go zatrzyma
	var/tase_range = 6
	/// Przewód ciągnący się za elektrodami w locie
	var/datum/beam/flight_beam

/obj/item/projectile/energy/electrode/aq_tether/Destroy()
	QDEL_NULL(flight_beam)
	return ..()

/obj/item/projectile/energy/electrode/aq_tether/fire(angle, atom/direct_target)
	if(firer && !flight_beam)
		flight_beam = firer.Beam(src, icon_state = "electrodes_nozap", icon = 'aquila/icons/effects/taser_beam.dmi', time = INFINITY, maxdistance = range + 2, beam_sleep_time = 1)
	return ..()

/obj/item/projectile/energy/electrode/aq_tether/Range()
	// Elektrody chwytają osobę obok klikniętego miejsca, a z HUD-em ochrony także osobę ze statusem „Arrest”
	var/has_sec_aim = isliving(firer) && HAS_TRAIT(firer, TRAIT_SECURITY_HUD)
	for(var/direction in GLOB.alldirs)
		for(var/mob/living/carbon/human/H in get_step(src, direction))
			if(!can_hit_target(H, H == original, TRUE))
				continue
			if(get_dist(H, original) <= 1 && (!ismob(original) || original == H))
				Impact(H)
				return
			if(has_sec_aim && aq_wanted_for_arrest(H))
				Impact(H)
				return
	return ..()

/obj/item/projectile/energy/electrode/aq_tether/on_hit(atom/target, blocked = FALSE, pierce_hit)
	. = ..()
	if(pierce_hit || !isliving(target) || blocked >= 100)
		return
	var/mob/living/victim = target
	var/obj/item/gun/taser = fired_from
	if(!istype(taser) || !isliving(firer))
		return
	victim.apply_status_effect(/datum/status_effect/aq_tased, taser, firer, tase_stamina, tase_range, def_zone, max_duration)

/// Czy człowiek ma w kartotece ochrony status „Arrest” (imię jak w HUD-zie: twarz albo karta)
/proc/aq_wanted_for_arrest(mob/living/carbon/human/H)
	if(!istype(H) || !GLOB.data_core)
		return FALSE
	var/perpname = H.get_face_name(H.get_id_name(""))
	if(!perpname)
		return FALSE
	var/datum/data/record/record = find_record("name", perpname, GLOB.data_core.security)
	return record?.fields["criminal"] == "Arrest"

/// Status rażenia paralizatorem na uwięzi
/datum/status_effect/aq_tased
	id = "aq_tased"
	status_type = STATUS_EFFECT_MULTIPLE
	alert_type = /atom/movable/screen/alert/status_effect/aq_tased
	tick_interval = 0.25 SECONDS
	duration = -1
	/// Broń, z której płynie prąd (weakref)
	var/datum/weakref/taser_ref
	/// Strzelec, który trzyma broń (weakref)
	var/datum/weakref/firer_ref
	/// Przewód między strzelcem a celem
	var/datum/beam/tase_line
	/// Stamina zabierana na sekundę
	var/stamina_per_second = 50
	/// Zasięg przewodu
	var/tase_range = 6
	/// Trafiona strefa ciała
	var/def_zone
	/// Kiedy kończy się pełne rażenie
	var/tase_end = 0
	/// Paraliż odnawiany co tyknięcie, gdy cel jest wyczerpany
	var/exhausted_paralyze = 4 SECONDS
	/// Cel właśnie wyrywa elektrody
	var/removing = FALSE

/datum/status_effect/aq_tased/on_creation(mob/living/new_owner, obj/item/gun/taser, mob/living/firer, tase_stamina = 50, tase_range = 6, def_zone = null, max_duration = 8 SECONDS)
	if(!istype(taser) || !isliving(firer) || QDELETED(taser) || QDELETED(firer) || firer == new_owner)
		qdel(src)
		return
	// Nowe trafienie zastępuje poprzednie
	for(var/datum/status_effect/aq_tased/old in new_owner?.status_effects?.Copy())
		old.end_tase(FALSE)
	taser_ref = WEAKREF(taser)
	firer_ref = WEAKREF(firer)
	stamina_per_second = tase_stamina
	src.tase_range = tase_range
	src.def_zone = def_zone
	tase_end = world.time + max_duration
	return ..()

/datum/status_effect/aq_tased/on_apply()
	var/obj/item/gun/taser = taser_ref?.resolve()
	var/mob/living/firer = firer_ref?.resolve()
	if(!taser || !firer)
		return FALSE
	if(issilicon(owner) || isbot(owner) || HAS_TRAIT(owner, TRAIT_PIERCEIMMUNE))
		owner.visible_message("<span class='warning'>Elektrody nie wbijają się w [owner] i spadają na ziemię!</span>")
		return FALSE
	RegisterSignal(owner, COMSIG_LIVING_RESIST, PROC_REF(on_resist))
	RegisterSignal(owner, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(check_victim_movement))
	RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(recalculate_distance))
	RegisterSignal(taser, COMSIG_PARENT_QDELETING, PROC_REF(on_link_lost))
	RegisterSignal(taser, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_EQUIPPED), PROC_REF(check_hands))
	RegisterSignal(firer, COMSIG_PARENT_QDELETING, PROC_REF(on_link_lost))
	RegisterSignal(firer, COMSIG_MOB_CLICKON, PROC_REF(user_cancel_tase))
	RegisterSignal(firer, COMSIG_MOVABLE_MOVED, PROC_REF(recalculate_distance))
	ADD_TRAIT(firer, TRAIT_AQ_TASING, REF(src))
	firer.add_movespeed_modifier(AQ_MOVESPEED_TASING, TRUE, 0, override = TRUE, multiplicative_slowdown = 1)
	tase_line = firer.Beam(owner, icon_state = "electrodes", icon = 'aquila/icons/effects/taser_beam.dmi', time = INFINITY, maxdistance = tase_range, beam_sleep_time = 1)
	RegisterSignal(tase_line, COMSIG_PARENT_QDELETING, PROC_REF(on_link_lost))
	owner.visible_message("<span class='danger'>[owner] wije się, rażony elektrodami [taser]!</span>", \
		"<span class='userdanger'>Elektrody [taser] razią cię prądem!</span>")
	SEND_SIGNAL(owner, COMSIG_ADD_MOOD_EVENT, "tased", /datum/mood_event/tased)
	owner.emote("scream")
	recalculate_distance()
	tase_target(initial(tick_interval) / (1 SECONDS))
	return TRUE

/datum/status_effect/aq_tased/on_remove()
	var/mob/living/firer = firer_ref?.resolve()
	if(firer)
		REMOVE_TRAIT(firer, TRAIT_AQ_TASING, REF(src))
		if(!HAS_TRAIT(firer, TRAIT_AQ_TASING)) // dwa X24 naraz: spowolnienie do końca ostatniego rażenia
			firer.remove_movespeed_modifier(AQ_MOVESPEED_TASING)
	owner.remove_movespeed_modifier(AQ_MOVESPEED_TASED)
	if(tase_line)
		UnregisterSignal(tase_line, COMSIG_PARENT_QDELETING)
		QDEL_NULL(tase_line)
	owner.Jitter(10)

/datum/status_effect/aq_tased/tick(seconds_between_ticks)
	var/obj/item/gun/taser = taser_ref?.resolve()
	var/mob/living/firer = firer_ref?.resolve()
	if(!taser || !firer || firer.stat || !(taser in firer.held_items) || !can_see(firer, owner, tase_range))
		end_tase()
		return
	if(world.time >= tase_end)
		full_tase()
		end_tase()
		return
	tase_target(seconds_between_ticks || initial(tick_interval) / (1 SECONDS))

/// Jedno tyknięcie rażenia
/datum/status_effect/aq_tased/proc/tase_target(seconds_between_ticks)
	owner.stuttering = max(owner.stuttering, 3)
	owner.Jitter(5)
	var/armor = owner.run_armor_check(ran_zone(def_zone), "stamina", silent = TRUE)
	owner.adjustStaminaLoss(stamina_per_second * seconds_between_ticks * (100 - armor) / 100)
	if(HAS_TRAIT(owner, TRAIT_EXHAUSTED))
		owner.Paralyze(exhausted_paralyze)
	SEND_SIGNAL(owner, COMSIG_LIVING_MINOR_SHOCK)

/// Pełne 8-sekundowe rażenie: szansa na zawał jak dawniej przy każdym trafieniu X24
/datum/status_effect/aq_tased/proc/full_tase()
	if(!iscarbon(owner) || !prob(10))
		return
	var/mob/living/carbon/victim = owner
	victim.aq_taser_heart_attack()

/// Zawał od paralizatora (dawniej przy 10% trafień X24, nsv13/code/modules/jobs/security/weapons.dm)
/mob/living/carbon/proc/aq_taser_heart_attack()
	if(isethereal(src))
		reagents.add_reagent(/datum/reagent/consumable/liquidelectricity, 5)
		return FALSE
	if(undergoing_cardiac_arrest() || !can_heartattack())
		return FALSE
	log_message("suffered from a heartattack caused by a full tazer shock", LOG_ATTACK, color="red")
	to_chat(src, "<span class='userdanger'>Czujesz straszliwy ból w klatce piersiowej, jakby twoje serce stanęło!</span>")
	visible_message("<span class='userdanger'>[src] wije się z bólu, chwytając się za klatkę piersiową!</span>")
	emote("scream")
	do_sparks(5, TRUE, src)
	shake_animation(10)
	set_heartattack(TRUE)
	reagents.add_reagent(/datum/reagent/medicine/corazone, 3) // ostatnia szansa na defibrylację przed utratą przytomności
	return TRUE

/// Kończy rażenie
/datum/status_effect/aq_tased/proc/end_tase(message = TRUE)
	if(QDELETED(src))
		return
	if(message && owner)
		owner.visible_message("<span class='warning'>Elektrody przestają razić [owner].</span>", \
			"<span class='notice'>Elektrody przestają cię razić.</span>")
	qdel(src)

/datum/status_effect/aq_tased/proc/on_link_lost(datum/source)
	SIGNAL_HANDLER
	end_tase()

/datum/status_effect/aq_tased/proc/check_hands(datum/source)
	SIGNAL_HANDLER
	var/obj/item/gun/taser = taser_ref?.resolve()
	var/mob/living/firer = firer_ref?.resolve()
	if(!taser || !firer || !(taser in firer.held_items))
		end_tase()

/// Cel nie odejdzie dalej niż na długość przewodu
/datum/status_effect/aq_tased/proc/check_victim_movement(datum/source, atom/newloc)
	SIGNAL_HANDLER
	var/mob/living/firer = firer_ref?.resolve()
	if(!firer)
		return
	if(get_dist(get_turf(firer), get_turf(newloc)) >= tase_range)
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/// Spowolnienie celu: lżejsze, gdy idzie w stronę strzelca, cięższe przy próbie ucieczki
/datum/status_effect/aq_tased/proc/recalculate_distance(datum/source)
	SIGNAL_HANDLER
	var/mob/living/firer = firer_ref?.resolve()
	if(!firer || !owner)
		return
	var/proportion = clamp((get_dist(firer, owner) - 2) / max(tase_range - 2, 1), 0, 1)
	owner.add_movespeed_modifier(AQ_MOVESPEED_TASED, TRUE, 0, override = TRUE, multiplicative_slowdown = 1 + 2.5 * proportion)

/// Akcja dodatkowa strzelca (prawy przycisk albo intencja rozbrajania) zrywa połączenie
/datum/status_effect/aq_tased/proc/user_cancel_tase(mob/living/source, atom/clicked_on, list/modifiers)
	SIGNAL_HANDLER
	if(!LAZYACCESS(modifiers, RIGHT_CLICK) || LAZYACCESS(modifiers, SHIFT_CLICK))
		return NONE
	end_tase()
	source.changeNext_move(CLICK_CD_GRABBING)
	return COMSIG_MOB_CANCEL_CLICKON

/datum/status_effect/aq_tased/proc/on_resist(datum/source)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(try_remove_electrodes))

/// Wyrwanie elektrod: sekunda z pustą ręką
/datum/status_effect/aq_tased/proc/try_remove_electrodes()
	if(removing || QDELETED(src))
		return
	if(owner.get_active_held_item())
		to_chat(owner, "<span class='warning'>Musisz mieć wolną rękę, żeby wyrwać elektrody!</span>")
		return
	removing = TRUE
	owner.visible_message("<span class='warning'>[owner] próbuje wyrwać elektrody!</span>", \
		"<span class='notice'>Próbujesz wyrwać elektrody...</span>")
	var/success = do_after(owner, 1 SECONDS, FALSE, owner)
	if(QDELETED(src))
		return
	removing = FALSE
	if(!success)
		return
	owner.visible_message("<span class='warning'>[owner] wyrywa elektrody!</span>", \
		"<span class='notice'>Wyrywasz elektrody!</span>")
	end_tase(FALSE)

/atom/movable/screen/alert/status_effect/aq_tased
	name = "Rażenie paralizatorem"
	desc = "Razi cię paralizator! Kliknij tutaj albo użyj „Wyrwij się”, żeby wyrwać elektrody, jeśli jeszcze stoisz."
	icon_state = "stun"

/atom/movable/screen/alert/status_effect/aq_tased/Click()
	var/mob/living/L = usr
	if(!istype(L) || L != owner || !L.can_resist())
		return
	L.resist()

#undef AQ_MOVESPEED_TASED
#undef AQ_MOVESPEED_TASING
#undef TRAIT_AQ_TASING
