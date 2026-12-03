/*************************************\
|*********** kombinezon HEV **********|
\*************************************/
/obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit
	name = "hełm kombinezonu HEV"
	desc = "Hełm do pracy w niebezpiecznym środowisku. Ściśle przylega do kombinezonu i ma wyświetlacz HUD dla naukowców."
	icon_state = "hardsuit0-hev"
	hardsuit_type = "hev"
	resistance_flags = ACID_PROOF | FIRE_PROOF
	max_heat_protection_temperature = FIRE_SUIT_MAX_TEMP_PROTECT
	armor = list("melee" = 30, "bullet" = 10, "laser" = 10, "energy" = 15, "bomb" = 100, "bio" = 100, "rad" = 60, "fire" = 60, "acid" = 80, "stamina" = 30, "bleed" = 70)
	clothing_flags = STOPSPRESSUREDAMAGE | THICKMATERIAL | SHOWEROKAY | SNUG_FIT | SCAN_REAGENTS // bez STOPSPRESSUREDAMAGE hełm nie chronił przed próżnią
	var/obj/machinery/doppler_array/integrated/bomb_radar
	actions_types = list(/datum/action/item_action/toggle_research_scanner, /datum/action/item_action/toggle_helmet_light)

/obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit/Initialize(mapload)
	. = ..()
	bomb_radar = new /obj/machinery/doppler_array/integrated(src)

/obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit/equipped(mob/living/carbon/human/user, slot)
	..()
	if (slot == ITEM_SLOT_HEAD)
		var/datum/atom_hud/DHUD = GLOB.huds[DATA_HUD_DIAGNOSTIC_BASIC]
		DHUD.add_hud_to(user)

/obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit/dropped(mob/living/carbon/human/user)
	..()
	if (user.head == src)
		var/datum/atom_hud/DHUD = GLOB.huds[DATA_HUD_DIAGNOSTIC_BASIC]
		DHUD.remove_hud_from(user)

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit
	name = "kombinezon HEV"
	desc = "Kombinezon do pracy w niebezpiecznym środowisku, często nazywany po prostu Hazard suit. Zaprojektowano go, by chronił naukowców przed urazami, promieniowaniem i wyładowaniami energii, które mogą wywołać niebezpieczne materiały. Leży jak ulał. Automatyczny system medyczny chyba jest zepsuty."
	item_state = "hardsuit-hev"
	icon_state = "hardsuit-hev"
	supports_variations = DIGITIGRADE_VARIATION_NO_NEW_ICON //jak ci sie nie podoba to dostosuj sprite i zmien var na DIGITIGRADE_VARIATION
	resistance_flags = ACID_PROOF | FIRE_PROOF
	max_heat_protection_temperature = FIRE_SUIT_MAX_TEMP_PROTECT //Same as an emergency firesuit. Not ideal for extended exposure.
	armor = list("melee" = 30, "bullet" = 10, "laser" = 10, "energy" = 15, "bomb" = 100, "bio" = 100, "rad" = 60, "fire" = 60, "acid" = 80, "stamina" = 30, "bleed" = 70)
	helmettype = /obj/item/clothing/head/helmet/space/hardsuit/aquila/hazard_suit
	actions_types = list(/datum/action/item_action/toggle_helmet, /datum/action/item_action/hev_artifact_protection)
	var/morphine_cooldown = 0
	var/morphine_cooldown_duration = 500

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/equipped(mob/user, slot)
	. = ..()
	if(!ishuman(user))
		return
	if(slot == ITEM_SLOT_OCLOTHING)
		to_chat(user, "Witamy w systemie ochronnym H.E.V. mark IV, przeznaczonym do pracy w niebezpiecznych warunkach środowiskowych.")
		user.client << 'aquila/sound/items/hardsuit/hev_logon.ogg'
	return

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/hit_reaction(mob/living/carbon/human/owner, atom/movable/hitby, attack_text = "the attack", final_block_chance = 0, damage = 0, attack_type = MELEE_ATTACK)
	if(world.time > morphine_cooldown)
		if(owner.health < 20)
			owner.reagents.add_reagent(/datum/reagent/medicine/epinephrine, 10)
			to_chat(owner, "<span class='warning'>Czujesz maleńkie ukłucie!</span>")
			say("Podano adrenalinę.")
			playsound(src, 'aquila/sound/items/hardsuit/hev_morphine.ogg', 50, 0)
			morphine_cooldown = world.time + morphine_cooldown_duration
	. = ..()

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/ComponentInitialize()
	. = ..()
	//Ochrona przed artefaktami (nauka PR A): blokuje dotyk i bycie celem, z komunikatem i przełącznikiem (xenoarchaeology/misc/hev.dm)
	AddComponent(/datum/component/anti_artifact, INFINITY, FALSE, 100, null, CALLBACK(src, PROC_REF(artifact_blocked)))

/obj/item/clothing/suit/space/hardsuit/aquila/hazard_suit/Initialize(mapload)
	. = ..()
	allowed = GLOB.civilian_hardsuit_allowed

/*************************************\
|*********** Kapitan Bomba ***********|
\*************************************/
// aq33/NSV13#304, sprite: Reprimann. Ikony w ekwipunku i w dłoni wygenerowane z tych sprite'ów.
/obj/item/clothing/head/helmet/space/kapitanbomba
	name = "Kosmo-hełm"
	desc = "Kosmiczny Hełm Kapitana Kosmicznego Statku Orzeł 1."
	icon = 'aquila/icons/obj/clothing/kapitanbomba.dmi'
	worn_icon = 'aquila/icons/mob/head.dmi'
	lefthand_file = 'aquila/icons/mob/inhands/kapitanbomba_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/kapitanbomba_righthand.dmi'
	icon_state = "kpt_kask"
	item_state = "kpt_kask"
	armor = list("melee" = 30, "bullet" = 30, "laser" = 30,"energy" = 40, "bomb" = 30, "bio" = 100, "rad" = 50, "fire" = 80, "acid" = 70, "stamina" = 10, "bleed" = 50)
	flags_inv = HIDEMASK|HIDEEARS|HIDEEYES|HIDEFACE|HIDEHAIR|HIDESNOUT

/obj/item/clothing/suit/kapitanbomba
	name = "Kosmo-kombinezon"
	desc = "Kosmiczny kombinezon Kapitana Kosmicznego Statku Orzeł 1"
	icon = 'aquila/icons/obj/clothing/kapitanbomba.dmi'
	worn_icon = 'aquila/icons/mob/suit.dmi'
	lefthand_file = 'aquila/icons/mob/inhands/kapitanbomba_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/kapitanbomba_righthand.dmi'
	icon_state = "kpt_kurtka"
	item_state = "kpt_kurtka"
	supports_variations = DIGITIGRADE_VARIATION_NO_NEW_ICON
	w_class = WEIGHT_CLASS_NORMAL
	gas_transfer_coefficient = 0.01
	permeability_coefficient = 0.02
	clothing_flags = NOTCONSUMABLE | STOPSPRESSUREDAMAGE | THICKMATERIAL | SHOWEROKAY
	body_parts_covered = CHEST|GROIN|LEGS|FEET|ARMS|HANDS
	allowed = list(/obj/item/flashlight, /obj/item/tank/internals, /obj/item/ammo_box/magazine, /obj/item/gun)
	slowdown = 0.1 // Malutko bo to Kapitan bomba jest tępe chuje
	armor = list("melee" = 40, "bullet" = 40, "laser" = 40,"energy" = 40, "bomb" = 40, "bio" = 100, "rad" = 50, "fire" = 80, "acid" = 70, "stamina" = 10, "bleed" = 5)
	resistance_flags = FIRE_PROOF | ACID_PROOF

/*************************************\
|****** kroki hardsuitów (tg MOD) *****|
\*************************************/
// Only the prototype RIG had a move sound, the rest walked silently

/obj/item/clothing/suit/space/hardsuit
	move_sound = list('aquila/sound/items/modsuit/rigstep.ogg')

/obj/item/clothing/suit/space/hardsuit/mining
	move_sound = list('aquila/sound/items/modsuit/rigstep_medium.ogg')

/obj/item/clothing/suit/space/hardsuit/exploration
	move_sound = list('aquila/sound/items/modsuit/rigstep_medium.ogg')

/obj/item/clothing/suit/space/hardsuit/research_director
	move_sound = list('aquila/sound/items/modsuit/rigstep_medium.ogg')

/obj/item/clothing/suit/space/hardsuit/engine
	move_sound = list('aquila/sound/items/modsuit/rigstep_heavy.ogg')
	// Promieniowanie z BeeStation/BeeStation-Hornet#13442: chroni tylko komplet z rad >= 100, a inżynieryjny hardsuit ma chronić (dawniej rad 75)
	armor = list("melee" = 30, "bullet" = 5, "laser" = 10, "energy" = 15, "bomb" = 10, "bio" = 100, "rad" = 100, "fire" = 100, "acid" = 75, "stamina" = 20, "bleed" = 70)

/obj/item/clothing/head/helmet/space/hardsuit/engine
	armor = list("melee" = 30, "bullet" = 5, "laser" = 10, "energy" = 12, "bomb" = 10, "bio" = 100, "rad" = 100, "fire" = 100, "acid" = 75, "stamina" = 20, "bleed" = 70)

/obj/item/clothing/suit/space/hardsuit/security
	move_sound = list('aquila/sound/items/modsuit/rigstep_heavy.ogg')

/obj/item/clothing/suit/space/hardsuit/swat
	move_sound = list('aquila/sound/items/modsuit/rigstep_heavy.ogg')

/obj/item/clothing/suit/space/hardsuit/syndi
	move_sound = list('aquila/sound/items/modsuit/rigstep_heavy.ogg')

/obj/item/clothing/suit/space/hardsuit/cybersun
	move_sound = list('aquila/sound/items/modsuit/rigstep_heavy.ogg')

/obj/item/clothing/suit/space/hardsuit/shielded
	move_sound = list('aquila/sound/items/modsuit/rigstep_chonk.ogg')

/obj/item/clothing/suit/space/hardsuit/clown
	move_sound = list('sound/effects/clownstep1.ogg', 'sound/effects/clownstep2.ogg')

/// No suit steps while riding, lying, being thrown or floating; on_mob_move() only checked that the suit is worn
/obj/item/clothing/suit/proc/can_play_move_sound(mob/living/carbon/human/wearer)
	if(!istype(wearer) || wearer.wear_suit != src)
		return FALSE
	if(wearer.buckled || wearer.lying || wearer.throwing || (wearer.movement_type & (FLYING | FLOATING | VENTCRAWLING)))
		return FALSE
	return isturf(wearer.loc) && wearer.has_gravity()

/obj/item/clothing/suit/on_mob_move()
	if(!can_play_move_sound(loc))
		return
	return ..()

/obj/item/clothing/suit/space/hardsuit/syndi/peacekeeper/on_mob_move()
	if(!can_play_move_sound(loc))
		return
	return ..()

/// Port BeeStation/BeeStation-Hornet#14864: jetpack hardsuitu ciągnie noszącego (cur_user), więc po zdjęciu stroju gaśnie od razu,
/// a nie dopiero w process() za 2 s (Bee: jetpack.turn_off() w dropped())
/obj/item/clothing/suit/space/hardsuit/dropped(mob/user)
	. = ..()
	if(jetpack?.on)
		jetpack.turn_off(user)

/*************************************\
|****** malowanie hardsuitów *********|
\*************************************/
// Spray (i każdy inny zmywalny kolor) barwi kombinezon razem z hełmem, a sprite na postaci odświeża się od razu.
// Zmycie koloru z jednej części zmywa go też z drugiej.

/// Zwraca zmywalny kolor części hardsuitu (null, gdy brak)
/obj/item/clothing/proc/get_washable_colour()
	if(!length(atom_colours) || atom_colours.len < WASHABLE_COLOUR_PRIORITY)
		return null
	return atom_colours[WASHABLE_COLOUR_PRIORITY]

/obj/item/clothing/update_atom_colour()
	var/old_color = color
	. = ..()
	if(color != old_color)
		update_slot_icon()

/obj/item/clothing/suit/space/hardsuit/add_atom_colour(coloration, colour_priority)
	. = ..()
	if(colour_priority == WASHABLE_COLOUR_PRIORITY && helmet && helmet.get_washable_colour() != coloration)
		helmet.add_atom_colour(coloration, colour_priority)

/obj/item/clothing/suit/space/hardsuit/remove_atom_colour(colour_priority, coloration)
	. = ..()
	if(colour_priority == WASHABLE_COLOUR_PRIORITY && helmet?.get_washable_colour())
		helmet.remove_atom_colour(colour_priority)

/obj/item/clothing/head/helmet/space/hardsuit/add_atom_colour(coloration, colour_priority)
	. = ..()
	if(colour_priority == WASHABLE_COLOUR_PRIORITY && suit && suit.get_washable_colour() != coloration)
		suit.add_atom_colour(coloration, colour_priority)

/obj/item/clothing/head/helmet/space/hardsuit/remove_atom_colour(colour_priority, coloration)
	. = ..()
	if(colour_priority == WASHABLE_COLOUR_PRIORITY && suit?.get_washable_colour())
		suit.remove_atom_colour(colour_priority)
