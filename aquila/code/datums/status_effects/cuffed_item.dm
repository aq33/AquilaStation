// AQUILA - port uproszczony tgstation code/datums/status_effects/cuffed_item.dm (tgstation/tgstation, AGPLv3).
// Przedmiot przykuty kajdankami do ręki: TRAIT_NODROP z własnego źródła (nie koliduje z protezami), kajdanki w nullspace
// do czasu zdjęcia. Zdejmuje go: kliknięcie alertu (właściciel, 6 s), przecięcie (element cuffsnapping), śmierć,
// utrata ręki (przedmiot wypada siłą), zniszczenie przedmiotu albo kajdanek. Bez smyczy z łańcuchem z tg.

#define AQ_CUFFED_ITEM_TRAIT "aq_cuffed_item"
/// Czas zdjęcia przykutego przedmiotu przez właściciela (czas skuwania × 1,5 jak w tg)
#define AQ_CUFFED_ITEM_REMOVE_TIME (6 SECONDS)

/datum/status_effect/aq_cuffed_item
	id = "aq_cuffed_item"
	status_type = STATUS_EFFECT_UNIQUE
	duration = -1
	tick_interval = -1
	alert_type = null // alert z obrazkiem kajdanek rzucamy sami (new_master)
	on_remove_on_mob_delete = TRUE
	/// Przedmiot przykuty do ręki
	var/obj/item/cuffed
	/// Kajdanki, którymi go przykuto (w nullspace)
	var/obj/item/restraints/handcuffs/cuffs

/datum/status_effect/aq_cuffed_item/on_creation(mob/living/new_owner, obj/item/cuffed, obj/item/restraints/handcuffs/cuffs)
	src.cuffed = cuffed
	src.cuffs = cuffs
	return ..()

/datum/status_effect/aq_cuffed_item/on_apply()
	if(QDELETED(cuffed) || QDELETED(cuffs) || !owner.is_holding(cuffed))
		cuffed = null
		cuffs = null
		return FALSE
	if(!owner.temporarilyRemoveItemFromInventory(cuffs))
		cuffed = null
		cuffs = null
		return FALSE
	if(cuffs.trashtype) // jednorazowe opaski wracają zużyte, jak przy skuwaniu człowieka
		var/obj/item/restraints/handcuffs/used = new cuffs.trashtype()
		qdel(cuffs)
		cuffs = used
	cuffs.moveToNullspace()
	ADD_TRAIT(cuffed, TRAIT_NODROP, AQ_CUFFED_ITEM_TRAIT)
	RegisterSignal(cuffed, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING), PROC_REF(release))
	RegisterSignal(cuffs, COMSIG_PARENT_QDELETING, PROC_REF(release))
	RegisterSignal(owner, COMSIG_MOB_DEATH, PROC_REF(release))
	var/atom/movable/screen/alert/status_effect/alert = owner.throw_alert(id, /atom/movable/screen/alert/status_effect/aq_cuffed_item, new_master = cuffs)
	if(alert)
		alert.attached_effect = src
		linked_alert = alert
	return TRUE

/datum/status_effect/aq_cuffed_item/on_remove()
	if(cuffed)
		UnregisterSignal(cuffed, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING))
		REMOVE_TRAIT(cuffed, TRAIT_NODROP, AQ_CUFFED_ITEM_TRAIT)
		cuffed = null
	if(cuffs)
		UnregisterSignal(cuffs, COMSIG_PARENT_QDELETING)
		if(!QDELETED(cuffs) && isnull(cuffs.loc))
			var/turf/drop_turf = get_turf(owner)
			if(drop_turf)
				cuffs.forceMove(drop_turf)
			else
				qdel(cuffs)
		cuffs = null
	UnregisterSignal(owner, COMSIG_MOB_DEATH)
	owner.clear_alert(id)

/datum/status_effect/aq_cuffed_item/get_examine_text()
	if(!cuffed || !cuffs)
		return null
	return span_notice("Do nadgarstka ma przykuty kajdankami przedmiot: [cuffed.name].")

/// Przedmiot wypadł, zniknął, kajdanki przecięto albo właściciel umarł
/datum/status_effect/aq_cuffed_item/proc/release(datum/source)
	SIGNAL_HANDLER
	if(!QDELETED(src))
		qdel(src)

/// Zdjęcie przez właściciela (alert)
/datum/status_effect/aq_cuffed_item/proc/try_remove(mob/living/user)
	if(user != owner || !cuffed)
		return
	var/obj/item/item_name = cuffed
	to_chat(user, span_notice("Zaczynasz rozkuwać [item_name.name] z nadgarstka... (około [DisplayTimeText(AQ_CUFFED_ITEM_REMOVE_TIME)])"))
	if(!do_after(user, AQ_CUFFED_ITEM_REMOVE_TIME, target = user) || QDELETED(src))
		return
	var/obj/item/restraints/handcuffs/old_cuffs = cuffs
	user.visible_message(span_notice("[user] rozkuwa [item_name.name] z nadgarstka."), span_notice("Rozkuwasz [item_name.name] z nadgarstka."))
	qdel(src)
	if(!QDELETED(old_cuffs) && isturf(old_cuffs.loc))
		user.put_in_hands(old_cuffs)

/atom/movable/screen/alert/status_effect/aq_cuffed_item
	name = "Przykuty przedmiot"
	desc = "Masz przedmiot przykuty kajdankami do nadgarstka: nie wypadnie ci ani nikt go nie zabierze. Kliknij, żeby go rozkuć."

/atom/movable/screen/alert/status_effect/aq_cuffed_item/Click()
	var/mob/living/user = usr
	if(!istype(user) || user != owner || !user.can_resist())
		return
	var/datum/status_effect/aq_cuffed_item/effect = attached_effect
	if(istype(effect))
		effect.try_remove(user)

#undef AQ_CUFFED_ITEM_TRAIT
#undef AQ_CUFFED_ITEM_REMOVE_TIME
