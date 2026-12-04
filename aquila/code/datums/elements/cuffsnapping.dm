// AQUILA - port tgstation code/datums/elements/cuffsnapping.dm (tgstation/tgstation, AGPLv3), bez screentipów.
// Narzędzie z tym elementem przecina kajdanki akcją dodatkową (prawy przycisk w combat mode, intencja rozbrajania
// w starym sterowaniu; obie drogi idą przez ClickOn → attack_secondary). Tnie też kajdanki przykuwające przedmiot
// do ręki (status /datum/status_effect/aq_cuffed_item) i kajdanki skuwające dwie osoby (/datum/status_effect/aq_mutual_cuffs).
// Czasy mnoży toolspeed narzędzia.

/datum/element/cuffsnapping
	element_flags = ELEMENT_BESPOKE | ELEMENT_DETACH
	id_arg_index = 2
	/// Czas przecięcia słabych więzów (kabel, opaski, taśma); null = nie tnie
	var/snap_time_weak = 0 SECONDS
	/// Czas przecięcia metalowych kajdanek; null = nie tnie
	var/snap_time_strong = null
	/// Narzędzia w trakcie cięcia (bez podwójnego do_after)
	var/list/busy_cutters

/datum/element/cuffsnapping/Attach(datum/target, snap_time_weak = 0 SECONDS, snap_time_strong = null)
	. = ..()
	if(!isitem(target))
		return ELEMENT_INCOMPATIBLE
	src.snap_time_weak = snap_time_weak
	src.snap_time_strong = snap_time_strong
	RegisterSignal(target, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(target, COMSIG_ITEM_ATTACK_SECONDARY, PROC_REF(try_cuffsnap_target))

/datum/element/cuffsnapping/Detach(datum/target)
	UnregisterSignal(target, list(COMSIG_PARENT_EXAMINE, COMSIG_ITEM_ATTACK_SECONDARY))
	LAZYREMOVE(busy_cutters, target)
	return ..()

/datum/element/cuffsnapping/proc/on_examine(obj/item/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(isnull(snap_time_weak))
		return
	var/how = user.secondary_click_text()
	if(isnull(snap_time_strong))
		examine_list += span_notice("Kliknięte [how] na skutym przecina więzy z kabla, opaski i taśmę, ale nie metalowe kajdanki.")
	else
		examine_list += span_notice("Kliknięte [how] na skutym przecina więzy z kabla, opaski i taśmę, a także metalowe kajdanki.")

/// Kajdanki do przecięcia na celu: skute ręce, przedmiot przykuty do ręki albo kajdanki łączące dwie osoby
/proc/aq_snappable_cuffs(mob/living/target)
	if(!isliving(target))
		return null
	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		if(istype(carbon_target.handcuffed, /obj/item/restraints/handcuffs))
			return carbon_target.handcuffed
	var/datum/status_effect/aq_cuffed_item/item_status = target.has_status_effect(/datum/status_effect/aq_cuffed_item)
	if(item_status && item_status.cuffs) // has_status_effect zwraca 0, nie null
		return item_status.cuffs
	var/datum/status_effect/aq_mutual_cuffs/mutual_status = target.has_status_effect(/datum/status_effect/aq_mutual_cuffs)
	if(mutual_status)
		return mutual_status.cuffs
	return null

/datum/element/cuffsnapping/proc/try_cuffsnap_target(obj/item/cutter, mob/living/target, mob/living/cutter_user, params)
	SIGNAL_HANDLER
	var/obj/item/restraints/handcuffs/cuffs = aq_snappable_cuffs(target)
	if(!cuffs)
		return NONE
	if(LAZYFIND(busy_cutters, cutter))
		return COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN
	var/snap_time = cuffs.restraint_strength ? snap_time_strong : snap_time_weak
	if(isnull(snap_time))
		cutter_user.visible_message(span_notice("[cutter_user] próbuje przeciąć [cuffs.name] [target] za pomocą [cutter], ale nic z tego!"), \
			span_warning("[cutter] nie da rady przeciąć [cuffs.name]. Potrzebujesz szczęk życia albo ciężkiego sprzętu."))
		playsound(get_turf(cutter), cutter.usesound || cutter.hitsound, 50, TRUE)
		return COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN
	INVOKE_ASYNC(src, PROC_REF(do_snip_snap), cutter, target, cutter_user, cuffs, snap_time * cutter.toolspeed)
	return COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN

/datum/element/cuffsnapping/proc/do_snip_snap(obj/item/cutter, mob/living/target, mob/living/cutter_user, obj/item/restraints/handcuffs/cuffs, snap_time)
	if(snap_time > 0)
		LAZYADD(busy_cutters, cutter)
		cutter_user.visible_message(span_warning("[cutter_user] zaczyna przecinać [cuffs.name] [target] za pomocą [cutter]."), \
			span_notice("Zaczynasz przecinać [cuffs.name] [target]..."))
		var/success = do_after(cutter_user, snap_time, target = target)
		LAZYREMOVE(busy_cutters, cutter)
		if(!success)
			return
	// kajdanki mogły zniknąć albo zmienić się w trakcie
	if(QDELETED(cuffs) || QDELETED(cutter) || aq_snappable_cuffs(target) != cuffs)
		return
	cutter_user.do_attack_animation(target)
	cutter_user.visible_message(span_notice("[cutter_user] przecina [cuffs.name] [target] za pomocą [cutter]!"))
	log_combat(cutter_user, target, "cut restraints ([cuffs.name]) of", cutter)
	playsound(get_turf(cutter), cutter.usesound || cutter.hitsound, 50, TRUE)
	qdel(cuffs)
