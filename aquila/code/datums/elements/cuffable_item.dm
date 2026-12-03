// AQUILA - port uproszczony tgstation code/datums/elements/cuffable_item.dm (tgstation/tgstation, AGPLv3).
// Przedmiot z tym elementem (walizka, sejfik, transporter zwierząt, apteczka, skrzynka z narzędziami, tarcza)
// trzymany w ręce można przykuć kajdankami do nadgarstka: kajdanki w drugiej ręce i akcja dodatkowa na przedmiocie
// (prawy przycisk w combat mode, intencja rozbrajania w starym sterowaniu; obie drogi przez ClickOn → attackby_secondary).
// Zamiast smyczy z łańcuchem z tg przedmiot dostaje TRAIT_NODROP z własnego źródła (status aq_cuffed_item).

/// Bazowy czas przykuwania przedmiotu (jak skuwanie człowieka), mnożony przez toolspeed kajdanek
#define AQ_ITEM_CUFF_TIME (4 SECONDS)

/datum/element/cuffable_item
	element_flags = ELEMENT_DETACH

/datum/element/cuffable_item/Attach(datum/target)
	. = ..()
	if(!isitem(target))
		return ELEMENT_INCOMPATIBLE
	RegisterSignal(target, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))
	RegisterSignal(target, COMSIG_PARENT_ATTACKBY_SECONDARY, PROC_REF(on_attackby_secondary))

/datum/element/cuffable_item/Detach(datum/target)
	UnregisterSignal(target, list(COMSIG_PARENT_EXAMINE, COMSIG_PARENT_ATTACKBY_SECONDARY))
	return ..()

/datum/element/cuffable_item/proc/on_examine(obj/item/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(!isliving(user) || iscyborg(user) || source.anchored)
		return
	examine_list += span_notice("Trzymając go w ręce, możesz przykuć go do nadgarstka: kliknij go kajdankami [user.secondary_click_text()].")

/datum/element/cuffable_item/proc/on_attackby_secondary(obj/item/source, obj/item/tool, mob/living/user, params)
	SIGNAL_HANDLER
	if(!istype(tool, /obj/item/restraints/handcuffs) || !isliving(user) || iscyborg(user) || source.anchored)
		return NONE
	var/obj/item/restraints/handcuffs/cuffs = tool
	if(!cuffs.aq_can_cuff_item())
		return NONE
	INVOKE_ASYNC(src, PROC_REF(apply_cuffs), source, user, cuffs)
	return COMPONENT_SECONDARY_CANCEL_ATTACK_CHAIN

/// Czy tymi kajdankami da się przykuć przedmiot (zużyte opaski i taśma nie)
/obj/item/restraints/handcuffs/proc/aq_can_cuff_item()
	return TRUE

/obj/item/restraints/handcuffs/cable/zipties/used/aq_can_cuff_item()
	return FALSE

/datum/element/cuffable_item/proc/apply_cuffs(obj/item/source, mob/living/user, obj/item/restraints/handcuffs/cuffs)
	if(!user.is_holding(source))
		to_chat(user, span_warning("Musisz trzymać [source] w ręce, żeby przykuć go do nadgarstka."))
		return
	if(!user.is_holding(cuffs))
		return
	if(user.has_status_effect(/datum/status_effect/aq_cuffed_item))
		to_chat(user, span_warning("Masz już coś przykutego do nadgarstka!"))
		return
	if(iscarbon(user))
		var/mob/living/carbon/carbon_user = user
		if(carbon_user.handcuffed)
			return
	user.visible_message(span_notice("[user] zaczyna przykuwać [source] do nadgarstka."), span_notice("Zaczynasz przykuwać [source] do nadgarstka..."))
	playsound(source, cuffs.cuffsound, 30, TRUE, -2)
	var/cuff_time = AQ_ITEM_CUFF_TIME * cuffs.toolspeed
	if(cuff_time > 0 && !do_after(user, cuff_time, target = source))
		return
	if(QDELETED(source) || QDELETED(cuffs) || !user.is_holding(source) || !user.is_holding(cuffs))
		return
	var/datum/status_effect/aq_cuffed_item/cuffed_effect = user.apply_status_effect(/datum/status_effect/aq_cuffed_item, source, cuffs)
	if(!QDELETED(cuffed_effect)) // nieudane on_apply zwraca usunięty status
		user.visible_message(span_notice("[user] przykuwa [source] kajdankami do nadgarstka."), span_notice("Przykuwasz [source] do nadgarstka."))
		log_game("[key_name(user)] cuffed [source] to their wrist at [AREACOORD(user)]")
		return
	to_chat(user, span_warning("Nie udaje ci się przykuć [source] do nadgarstka!"))

#undef AQ_ITEM_CUFF_TIME
