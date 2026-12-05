// AQUILA - skuwanie dwóch osób jednymi kajdankami, port pomysłu z /vg/station (vgstation-coders/vgstation13,
// code/_onclick/mutual_cuff.dm, AGPLv3) na naszym /datum/component/leash.
// Z kajdankami w aktywnej ręce przeciągnij jedną osobę na drugą (albo siebie na kogoś): po 4 s obie są skute
// nadgarstkami. Ręce mają wolne, ale nie oddalą się od siebie: gdy jedna idzie, ciągnie drugą (smycz w obie strony).
// Rozkuwa: kliknięcie alertu (kto skuwał: 6 s, inni: czas wyrwania się z kajdanek), przecięcie (cuffsnapping),
// zniszczenie kajdanek albo zniknięcie jednej z osób.

/// Czas rozkucia przez osobę, która skuwała (ma kluczyk)
#define AQ_MUTUAL_CUFF_KEY_TIME (6 SECONDS)

/// Smycz kajdanek dwóch osób: ruch jest dozwolony, a druga osoba idzie za pierwszą.
/// Blokuje tylko, gdy druga strona nie może pójść (przypięta do czegoś albo zakotwiczona).
/datum/component/leash/aq_mutual_cuffs
	dupe_mode = COMPONENT_DUPE_UNIQUE

/datum/component/leash/aq_mutual_cuffs/on_parent_pre_move(atom/movable/source, atom/new_location)
	if(performing_path_move)
		return NONE
	var/atom/movable/other_end = owner
	if(!istype(other_end))
		return NONE
	var/mob/living/other_living = other_end
	if(!other_end.anchored && !(istype(other_living) && other_living.buckled))
		return NONE
	return ..()

/// Oba końce: ten sam typ statusu na obu osobach, każdy zna partnera i kajdanki
/datum/status_effect/aq_mutual_cuffs
	id = "aq_mutual_cuffs"
	status_type = STATUS_EFFECT_UNIQUE
	duration = -1
	tick_interval = -1
	alert_type = null
	on_remove_on_mob_delete = TRUE
	/// Druga skuta osoba
	var/mob/living/carbon/partner
	/// Kajdanki (w nullspace)
	var/obj/item/restraints/handcuffs/cuffs
	/// Kto skuwał (rozkuwa szybciej)
	var/datum/weakref/applier_ref

/datum/status_effect/aq_mutual_cuffs/on_creation(mob/living/new_owner, mob/living/carbon/partner, obj/item/restraints/handcuffs/cuffs, mob/applier)
	src.partner = partner
	src.cuffs = cuffs
	applier_ref = WEAKREF(applier)
	return ..()

/datum/status_effect/aq_mutual_cuffs/on_apply()
	if(QDELETED(partner) || QDELETED(cuffs) || !iscarbon(owner))
		partner = null
		cuffs = null
		return FALSE
	owner.AddComponent(/datum/component/leash/aq_mutual_cuffs, partner, 1, null, null, TRUE)
	RegisterSignal(partner, COMSIG_PARENT_QDELETING, PROC_REF(release))
	RegisterSignal(cuffs, COMSIG_PARENT_QDELETING, PROC_REF(release))
	var/atom/movable/screen/alert/status_effect/alert = owner.throw_alert(id, /atom/movable/screen/alert/status_effect/aq_mutual_cuffs, new_master = cuffs)
	if(alert)
		alert.attached_effect = src
		linked_alert = alert
	return TRUE

/datum/status_effect/aq_mutual_cuffs/on_remove()
	qdel(owner.GetComponent(/datum/component/leash/aq_mutual_cuffs))
	owner.clear_alert(id)
	var/mob/living/carbon/old_partner = partner
	partner = null
	if(old_partner)
		UnregisterSignal(old_partner, COMSIG_PARENT_QDELETING)
	if(cuffs)
		UnregisterSignal(cuffs, COMSIG_PARENT_QDELETING)
		if(!QDELETED(cuffs) && isnull(cuffs.loc))
			var/turf/drop_turf = get_turf(owner) || get_turf(old_partner)
			if(drop_turf)
				cuffs.forceMove(drop_turf)
			else
				qdel(cuffs)
		cuffs = null
	// druga strona też przestaje być skuta (jej kajdanki już leżą, więc ich nie przeniesie drugi raz)
	if(!QDELETED(old_partner))
		old_partner.remove_status_effect(/datum/status_effect/aq_mutual_cuffs)

/datum/status_effect/aq_mutual_cuffs/get_examine_text()
	if(!partner)
		return null
	return span_warning("Jest skuty kajdankami z: [partner.name].")

/datum/status_effect/aq_mutual_cuffs/proc/release(datum/source)
	SIGNAL_HANDLER
	if(!QDELETED(src))
		qdel(src)

/datum/status_effect/aq_mutual_cuffs/proc/try_remove(mob/living/user)
	if(user != owner || !cuffs || user.is_busy)
		return
	var/obj/item/restraints/handcuffs/old_cuffs = cuffs
	var/has_key = applier_ref?.resolve() == user
	var/remove_time = has_key ? AQ_MUTUAL_CUFF_KEY_TIME : old_cuffs.breakouttime
	to_chat(user, span_notice("Próbujesz zdjąć [old_cuffs.name] z nadgarstka... (około [DisplayTimeText(remove_time)] i musisz się nie ruszać)"))
	user.is_busy = TRUE
	var/success = do_after(user, remove_time, target = user)
	user.is_busy = FALSE
	if(!success || QDELETED(src))
		return
	user.visible_message(span_notice("[user] zdejmuje [old_cuffs.name] i nie jest już skuty z [partner]."), span_notice("Zdejmujesz [old_cuffs.name]."))
	qdel(src)
	if(!QDELETED(old_cuffs) && isturf(old_cuffs.loc))
		user.put_in_hands(old_cuffs)

/atom/movable/screen/alert/status_effect/aq_mutual_cuffs
	name = "Skuty z kimś"
	desc = "Jesteś skuty kajdankami z inną osobą: gdy jedno idzie, ciągnie drugie. Kliknij, żeby spróbować się rozkuć."

/atom/movable/screen/alert/status_effect/aq_mutual_cuffs/Click()
	var/mob/living/user = usr
	if(!istype(user) || user != owner || !user.can_resist())
		return
	var/datum/status_effect/aq_mutual_cuffs/effect = attached_effect
	if(istype(effect))
		effect.try_remove(user)

/// Skuwa first i second razem; user trzyma kajdanki i może być jednym z nich
/obj/item/restraints/handcuffs/proc/aq_try_mutual_cuff(mob/living/carbon/first, mob/living/carbon/second, mob/living/user)
	if(!aq_can_mutual_cuff(first, second, user))
		return FALSE
	user.visible_message(span_danger("[user] próbuje skuć [first] i [second] razem!"), span_danger("Próbujesz skuć [first] i [second] razem..."))
	playsound(get_turf(user), cuffsound, 30, TRUE, -2)
	var/cuff_time = 4 SECONDS * toolspeed
	if(cuff_time > 0 && !do_after(user, cuff_time, target = (first == user ? second : first)))
		return FALSE
	if(!aq_can_mutual_cuff(first, second, user))
		return FALSE
	if(!user.temporarilyRemoveItemFromInventory(src))
		return FALSE
	moveToNullspace()
	first.apply_status_effect(/datum/status_effect/aq_mutual_cuffs, second, src, user)
	second.apply_status_effect(/datum/status_effect/aq_mutual_cuffs, first, src, user)
	if(!first.has_status_effect(/datum/status_effect/aq_mutual_cuffs) || !second.has_status_effect(/datum/status_effect/aq_mutual_cuffs))
		first.remove_status_effect(/datum/status_effect/aq_mutual_cuffs)
		second.remove_status_effect(/datum/status_effect/aq_mutual_cuffs)
		if(isnull(loc))
			forceMove(get_turf(user))
		return FALSE
	user.visible_message(span_danger("[user] skuwa [first] i [second] razem!"))
	log_combat(user, first, "mutually handcuffed with [key_name(second)]", src)
	log_combat(user, second, "mutually handcuffed with [key_name(first)]", src)
	return TRUE

/obj/item/restraints/handcuffs/proc/aq_can_mutual_cuff(mob/living/carbon/first, mob/living/carbon/second, mob/living/user)
	if(!istype(first) || !istype(second) || first == second || QDELETED(src) || !user.is_holding(src) || !aq_can_cuff_item())
		return FALSE
	if(!first.Adjacent(user) || !second.Adjacent(user) || !first.Adjacent(second))
		to_chat(user, span_warning("Obie osoby muszą stać obok siebie i obok ciebie."))
		return FALSE
	for(var/mob/living/carbon/someone as anything in list(first, second))
		if(someone.handcuffed || someone.has_status_effect(/datum/status_effect/aq_mutual_cuffs))
			to_chat(user, span_warning("[someone] jest już skuty."))
			return FALSE
		if(someone.get_num_arms(FALSE) < 1 && !someone.get_arm_ignore())
			to_chat(user, span_warning("[someone] nie ma ręki, którą można skuć."))
			return FALSE
	return TRUE

/// Przeciągnięcie osoby na drugą z kajdankami w aktywnej ręce (strip menu, czyli przeciągnięcie na siebie, zostaje)
/mob/living/carbon/MouseDrop(atom/over, src_location, over_location, src_control, over_control, params)
	var/mob/living/user = usr
	if(iscarbon(over) && over != src && over != user && isliving(user) && !user.incapacitated())
		var/obj/item/restraints/handcuffs/cuffs = user.get_active_held_item()
		if(istype(cuffs) && Adjacent(user) && over.Adjacent(user))
			INVOKE_ASYNC(cuffs, TYPE_PROC_REF(/obj/item/restraints/handcuffs, aq_try_mutual_cuff), src, over, user)
			return
	return ..()

#undef AQ_MUTUAL_CUFF_KEY_TIME
