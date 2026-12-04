// AQUILA - tarcza balistyczna (port /obj/item/shield/ballistic z tgstation).
// W tg tarcza ma pancerz z wartością na pociski i na ciosy. U nas blok liczy block_power (ile obrażeń tarcza pochłania),
// więc tarcza bierze block_power zależnie od tego, czym oberwała: dużo przy pociskach, mało przy ciosach.

/obj/item/shield/ballistic
	name = "tarcza balistyczna"
	desc = "Ciężka tarcza do zatrzymywania pocisków. Ciosy przyjmuje gorzej."
	icon = 'aquila/icons/obj/security/ballistic_shield.dmi'
	icon_state = "ballistic"
	item_state = "ballistic"
	lefthand_file = 'aquila/icons/mob/inhands/equipment/ballistic_shield_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/equipment/ballistic_shield_righthand.dmi'
	worn_icon = 'aquila/icons/mob/ballistic_shield_back.dmi'
	slot_flags = ITEM_SLOT_BACK
	force = 10
	throwforce = 5
	throw_speed = 2
	throw_range = 3
	w_class = WEIGHT_CLASS_BULKY
	custom_materials = list(/datum/material/iron = 4000, /datum/material/glass = 4000, /datum/material/titanium = 2000)
	attack_verb = list("popycha", "grzmoci")
	block_flags = BLOCKING_PROJECTILE
	transparent = FALSE
	max_integrity = 75
	/// Jaką część obrażeń od pocisku tarcza pochłania (w tg: pancerz bullet 85)
	var/projectile_block_power = 85
	/// Jaką część obrażeń od ciosu tarcza pochłania (w tg: pancerz melee 30)
	var/melee_block_power = 30

/obj/item/shield/ballistic/on_block(mob/living/carbon/human/owner, atom/movable/hitby, attack_text, damage, attack_type)
	block_power = isprojectile(hitby) ? projectile_block_power : melee_block_power
	return ..()

/obj/item/shield/ballistic/attackby(obj/item/W, mob/user, params)
	if(!istype(W, /obj/item/stack/sheet/mineral/titanium))
		return ..()
	if(obj_integrity >= max_integrity)
		to_chat(user, "<span class='warning'>[src] jest już w idealnym stanie.</span>")
		return
	var/obj/item/stack/sheet/mineral/titanium/titanium_sheet = W
	titanium_sheet.use(1)
	obj_integrity = max_integrity
	to_chat(user, "<span class='notice'>Naprawiasz [src] za pomocą [titanium_sheet].</span>")

/obj/item/shield/ballistic/shatter(mob/living/carbon/human/owner)
	playsound(owner, 'sound/effects/bang.ogg', 50)
	new /obj/item/stack/rods(get_turf(src), 10)
	qdel(src)

/datum/design/ballistic_shield
	name = "Tarcza balistyczna"
	desc = "Ciężka tarcza do zatrzymywania pocisków. Ciosy przyjmuje gorzej."
	id = "ballistic_shield"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 4000, /datum/material/glass = 4000, /datum/material/titanium = 2000)
	build_path = /obj/item/shield/ballistic
	category = list("Weapons")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/weaponry/New() // tarcza balistyczna obok teleskopowej tarczy prewencyjnej
	. = ..()
	design_ids += "ballistic_shield"
