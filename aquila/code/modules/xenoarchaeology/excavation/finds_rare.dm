// AQUILA - wykopaliska (nauka, PR B, XA4 partia 3): najrzadsze znaleziska.
// Pomysły: Archangel (szpony fazowe, płonący miecz), Nyanotrasen (podarte prześcieradło), Nova tier 3 i stary Skyrat
// (wyblakły puklerz, stary kordelas, rapier, wielonarzędzie obcych). Bez nazw i lore Games Workshop.
// Broń wypada tylko jako uszkodzone znalezisko do odzyskiwacza (D16), patrz GLOB.excavation_recover_loot.

/// Szpony fazowe: lekka broń, która przechodzi przez pancerz
/obj/item/excavation_phase_claws
	name = "szpony fazowe"
	desc = "Trzy zakrzywione ostrza na obręczy zakładanej na dłoń. Ich krawędzie lekko migoczą, jakby nie do końca tu były."
	icon_state = "hydraulic_blade"
	item_state = "knife"
	lefthand_file = 'icons/mob/inhands/equipment/kitchen_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/kitchen_righthand.dmi'
	color = "#a0c0ff"
	hitsound = 'sound/weapons/bladeslice.ogg'
	w_class = WEIGHT_CLASS_SMALL
	sharpness = IS_SHARP
	force = 15
	armour_penetration = 50
	attack_verb = list("rozdziera", "tnie", "drapie")
	item_price = 1000

/// Płonący miecz: podpala tych, których trafi
/obj/item/melee/sabre/excavation_burning
	name = "płonący miecz"
	desc = "Starożytna szabla, której ostrze wciąż żarzy się wewnętrznym ogniem. Trafieni nią zajmują się płomieniem."
	color = "#ff9060"
	light_range = 2
	light_color = "#ff8040"
	item_price = 1500

/obj/item/melee/sabre/excavation_burning/Initialize(mapload)
	. = ..()
	set_light(2, 1, "#ff8040")

/obj/item/melee/sabre/excavation_burning/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag || !isliving(target) || !prob(30))
		return
	var/mob/living/victim = target
	victim.adjust_fire_stacks(2)
	victim.IgniteMob()

/// Stary kordelas: zwykła, porządna broń sieczna
/obj/item/melee/sabre/excavation_cutlass
	name = "stary kordelas"
	desc = "Krótki, ciężki kordelas z pokrytą patyną rękojeścią. Mimo wieku ostrze wciąż trzyma krawędź."
	color = "#d0c0a0"
	force = 18
	item_price = 600

/// Rapier: szybka, lekka broń kłująca
/obj/item/melee/sabre/excavation_rapier
	name = "rapier"
	desc = "Smukły rapier o kunsztownym koszu. Lekki i szybki."
	color = "#e0e0ff"
	force = 13
	armour_penetration = 20
	attack_verb = list("dźga", "przebija", "kłuje")
	item_price = 800

/// Wyblakły puklerz: mała tarcza z tier 3 Novy
/obj/item/shield/riot/buckler/excavation
	name = "wyblakły puklerz"
	desc = "Mały, okrągły puklerz z wyblakłym godłem, którego nikt już nie pamięta."
	color = "#c0b090"
	item_price = 400

/// Podarte prześcieradło: noszone na szyi czyni noszącego prawie niewidzialnym (Nyanotrasen)
/obj/item/bedsheet/excavation_invisibility
	name = "podarte prześcieradło"
	desc = "Postrzępiony kawałek materiału, przez który trudno cokolwiek zobaczyć… nawet tego, kto się nim owinie."
	icon_state = "sheetgrey"
	alpha = 160
	item_price = 1200
	/// Kto się owinął
	var/datum/weakref/wearer_ref

/obj/item/bedsheet/excavation_invisibility/equipped(mob/user, slot, initial)
	. = ..()
	if(slot == ITEM_SLOT_NECK)
		wearer_ref = WEAKREF(user)
		animate(user, alpha = 60, time = 1 SECONDS)
		to_chat(user, span_notice("Owijasz się prześcieradłem i twoje ciało blednie."))
	else
		reveal_wearer()

/obj/item/bedsheet/excavation_invisibility/dropped(mob/user, silent)
	. = ..()
	reveal_wearer()

/obj/item/bedsheet/excavation_invisibility/Destroy()
	reveal_wearer()
	return ..()

/obj/item/bedsheet/excavation_invisibility/proc/reveal_wearer()
	var/mob/wearer = wearer_ref?.resolve()
	wearer_ref = null
	if(wearer)
		animate(wearer, alpha = 255, time = 1 SECONDS)

/// Narzędzie obcych: jedno z szybkich narzędzi abduktorów (Nova tier 3)
/obj/effect/spawner/excavation_alien_tool
	name = "narzędzie obcych"
	var/static/list/possible_tools = list(
		/obj/item/crowbar/abductor,
		/obj/item/wrench/abductor,
		/obj/item/screwdriver/abductor,
		/obj/item/wirecutters/abductor,
		/obj/item/weldingtool/abductor,
		/obj/item/multitool/abductor,
	)

/obj/effect/spawner/excavation_alien_tool/Initialize(mapload)
	. = ..()
	var/tool_type = pick(possible_tools)
	new tool_type(loc)
	return INITIALIZE_HINT_QDEL
