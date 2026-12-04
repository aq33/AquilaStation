// Zaklejanie ust taśmą: celuj w usta i kliknij osobę taśmą (bez intencji harm)
/obj/item/stack/sticky_tape/attack(mob/living/M, mob/living/user)
	if(iscarbon(M) && user.zone_selected == BODY_ZONE_PRECISE_MOUTH && !user.combat_mode)
		tape_mouth(M, user)
		return
	// Żandarmeria cz. 2 (B18): celuj w ręce i kliknij osobę taśmą bez trybu walki, żeby skrępować jej ręce
	if(iscarbon(M) && M != user && (user.zone_selected in GLOB.aq_tape_cuff_zones) && !user.combat_mode && can_tape_hands())
		tape_hands(M, user)
		return
	return ..()

/obj/item/stack/sticky_tape/proc/tape_mouth(mob/living/carbon/target, mob/living/user)
	if(!target.get_bodypart(BODY_ZONE_HEAD))
		to_chat(user, "<span class='warning'>[target] nie ma głowy, którą można by okleić!</span>")
		return
	if(target.wear_mask)
		to_chat(user, "<span class='warning'>[target == user ? "Twoje usta zakrywa" : "Usta [target] zakrywa"] [target.wear_mask]!</span>")
		return
	if(target == user)
		user.visible_message("<span class='notice'>[user] zaczyna zaklejać sobie usta taśmą.</span>", "<span class='notice'>Zaczynasz zaklejać sobie usta taśmą.</span>")
	else
		user.visible_message("<span class='warning'>[user] zaczyna zaklejać [target] usta taśmą!</span>", "<span class='warning'>Zaczynasz zaklejać [target] usta taśmą!</span>")
	if(!do_mob(user, target, target == user ? 1 SECONDS : 3 SECONDS))
		return
	if(target.wear_mask || !use(1))
		return
	var/obj/item/clothing/mask/muzzle/tape/gag = new(get_turf(target))
	if(!target.equip_to_slot_if_possible(gag, ITEM_SLOT_MASK, qdel_on_fail = TRUE, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
		return
	user.visible_message("<span class='warning'>[user] zakleja [target == user ? "sobie" : "[target]"] usta taśmą!</span>")
	log_combat(user, target, "taped mouth shut", src)

/obj/item/clothing/mask/muzzle/tape
	name = "knebel z taśmy"
	desc = "Pasek lepkiej taśmy przyklejony komuś na usta. Zrywanie go nie będzie przyjemne."
	icon = 'aquila/icons/obj/clothing/tape_gag.dmi'
	worn_icon = 'aquila/icons/mob/tape_gag.dmi'
	icon_state = "tape_gag"
	item_state = null
	gas_transfer_coefficient = 1
	equip_delay_other = 0
	strip_delay = 2 SECONDS

/obj/item/clothing/mask/muzzle/tape/dropped(mob/user)
	. = ..()
	if(QDELETED(src))
		return
	if(user)
		to_chat(user, "<span class='warning'>Zerwana taśma zwija się w kulkę.</span>")
	playsound(get_turf(src), 'sound/items/poster_ripped.ogg', 40, TRUE)
	qdel(src)

// Żandarmeria cz. 2 (B18): kajdanki z taśmy (pomysł z Shiptest code/game/objects/items/stacks/tape.dm, AGPLv3).
// 5 kawałków, 3 s, wyrwanie 15 s, zerwana taśma znika. Skuwa tylko zwykła taśma i superklejąca.
#define AQ_TAPE_CUFF_COST 5

GLOBAL_LIST_INIT(aq_tape_cuff_zones, list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND))

/// Czy ta taśma może krępować ręce (kolczasta i chirurgiczna nie)
/obj/item/stack/sticky_tape/proc/can_tape_hands()
	return type == /obj/item/stack/sticky_tape || type == /obj/item/stack/sticky_tape/super

/obj/item/stack/sticky_tape/proc/tape_hands(mob/living/carbon/target, mob/living/user)
	if(target.handcuffed)
		to_chat(user, span_warning("[target] ma już skrępowane ręce!"))
		return FALSE
	if(target.get_num_arms(FALSE) < 2 && !target.get_arm_ignore())
		to_chat(user, span_warning("[target] nie ma dwóch rąk..."))
		return FALSE
	if(get_amount() < AQ_TAPE_CUFF_COST)
		to_chat(user, span_warning("Potrzebujesz co najmniej [AQ_TAPE_CUFF_COST] kawałków taśmy, żeby skrępować komuś ręce."))
		return FALSE
	user.visible_message(span_warning("[user] zaczyna owijać ręce [target] taśmą!"), span_warning("Zaczynasz owijać ręce [target] taśmą..."))
	playsound(get_turf(target), 'sound/weapons/cablecuff.ogg', 30, TRUE, -2)
	var/tape_time = 3 SECONDS * toolspeed
	if(tape_time > 0 && !do_mob(user, target, tape_time))
		return FALSE
	if(target.handcuffed || (target.get_num_arms(FALSE) < 2 && !target.get_arm_ignore()) || !use(AQ_TAPE_CUFF_COST))
		return FALSE
	var/obj/item/restraints/handcuffs/tape/cuffs = new(get_turf(target))
	cuffs.apply_cuffs(target, user)
	if(target.handcuffed != cuffs)
		qdel(cuffs)
		return FALSE
	user.visible_message(span_warning("[user] krępuje ręce [target] taśmą!"))
	log_combat(user, target, "taped hands", src)
	return TRUE

/obj/item/restraints/handcuffs/tape
	name = "więzy z taśmy"
	desc = "Kilka warstw taśmy klejącej owiniętej wokół nadgarstków. Da się ją zerwać, ale to chwilę potrwa."
	icon = 'icons/obj/tapes.dmi'
	icon_state = "tape_w"
	item_state = "coil"
	lefthand_file = 'icons/mob/inhands/equipment/tools_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/tools_righthand.dmi'
	color = null
	flags_1 = NONE
	custom_materials = null
	breakouttime = 15 SECONDS
	cuffsound = 'sound/weapons/cablecuff.ogg'
	restraint_strength = 0
	/// Założone na kogoś: po zdjęciu zwija się w kulkę i znika
	var/applied = FALSE

/obj/item/restraints/handcuffs/tape/apply_cuffs(mob/living/carbon/target, mob/user, dispense = 0)
	. = ..()
	if(target.handcuffed == src)
		applied = TRUE

/obj/item/restraints/handcuffs/tape/aq_can_cuff_item()
	return FALSE

/obj/item/restraints/handcuffs/tape/attack(mob/living/carbon/C, mob/living/user)
	return

/obj/item/restraints/handcuffs/tape/dropped(mob/user)
	. = ..()
	if(!applied || QDELETED(src))
		return
	if(user)
		to_chat(user, span_warning("Zerwana taśma zwija się w kulkę."))
	playsound(get_turf(src), 'sound/items/poster_ripped.ogg', 40, TRUE)
	qdel(src)

#undef AQ_TAPE_CUFF_COST
