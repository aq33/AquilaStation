// Drobny sprzęt inżynierii i górnictwa z techwebu innych kodów:
// - klucz do rygli (tg, code/game/objects/items/tools/wrench.dm, /obj/item/wrench/bolter),
// - rękawice majsterkowicza (tg, code/modules/clothing/gloves/special.dm, /obj/item/clothing/gloves/tinkerer),
// - świeca tlenowa (Monkestation, code/game/objects/items/oxygen_candle.dm; sprite'y z Baystation12, CC-BY-SA 3.0),
// - pusta butla gazowa (tg, code/game/objects/items/tanks/tank_types.dm, /obj/item/tank/internals/generic),
// - pręty żaroodporne i kładka nad lawą (tg, code/game/objects/items/stacks/rods.dm, lattice.dm, lava.dm).

// ---------------------------------------------------------------------------
// Klucz do rygli: podnosi zaryglowane drzwi bez zasilania, przy odkręconym panelu i bez dodatkowego opancerzenia przewodów.
// ---------------------------------------------------------------------------

/obj/item/wrench/bolter
	name = "klucz do rygli"
	desc = "Klucz, który chwyta za mechanizm rygli śluzy i podnosi je bez względu na zasilanie. Panel śluzy musi być otwarty."
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	icon_state = "bolter_wrench"
	lefthand_file = 'aquila/icons/mob/inhands/engineering_techweb_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/engineering_techweb_righthand.dmi'
	item_state = "bolter_wrench"
	w_class = WEIGHT_CLASS_NORMAL
	custom_materials = list(/datum/material/iron = 2000)

/obj/machinery/door/airlock/wrench_act(mob/living/user, obj/item/tool)
	if(!istype(tool, /obj/item/wrench/bolter) || !locked)
		return ..()
	if(!panel_open)
		balloon_alert(user, "panel zamknięty!")
		return TRUE
	if(security_level != 0)
		balloon_alert(user, "przewody osłonięte!")
		return TRUE
	user.balloon_alert_to_viewers("podnosi rygle...")
	if(!tool.use_tool(src, user, 5 SECONDS, volume = 50) || !locked)
		return TRUE
	unbolt()
	user.balloon_alert_to_viewers("rygle podniesione")
	return TRUE

/datum/design/bolter_wrench
	name = "Klucz do rygli"
	desc = "Klucz, który podnosi rygle śluzy bez zasilania."
	id = "bolter_wrench"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 2000)
	build_path = /obj/item/wrench/bolter
	category = list("Tool Designs")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

// ---------------------------------------------------------------------------
// Rękawice majsterkowicza: noszone dają szybszą budowę (TRAIT_QUICK_BUILD, u nas: szybsze stawianie ścian na dźwigarach).
// ---------------------------------------------------------------------------

/obj/item/clothing/gloves/tinkerer
	name = "rękawice majsterkowicza"
	desc = "Przekombinowane rękawice inżynieryjne z wbudowanymi procedurami budowlanymi, które przyspieszają pracę noszącego."
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	worn_icon = 'aquila/icons/mob/clothing/engineering_techweb_worn.dmi'
	lefthand_file = 'aquila/icons/mob/inhands/engineering_techweb_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/engineering_techweb_righthand.dmi'
	icon_state = "tinker_gloves"
	item_state = "tinker_gloves"
	worn_icon_state = "tinker_gloves"
	siemens_coefficient = 0.8
	armor = list("melee" = 0, "bullet" = 0, "laser" = 0, "energy" = 0, "bomb" = 0, "bio" = 70, "rad" = 0, "fire" = 0, "acid" = 0, "stamina" = 0, "bleed" = 0)
	custom_materials = list(/datum/material/iron = 2000, /datum/material/silver = 1500, /datum/material/gold = 1000)
	resistance_flags = NONE

/obj/item/clothing/gloves/tinkerer/equipped(mob/user, slot, initial)
	. = ..()
	if(slot == ITEM_SLOT_GLOVES)
		ADD_TRAIT(user, TRAIT_QUICK_BUILD, REF(src))
	else
		REMOVE_TRAIT(user, TRAIT_QUICK_BUILD, REF(src))

/obj/item/clothing/gloves/tinkerer/dropped(mob/user)
	. = ..()
	REMOVE_TRAIT(user, TRAIT_QUICK_BUILD, REF(src))

/datum/design/tinkerer_gloves
	name = "Rękawice majsterkowicza"
	desc = "Rękawice, które przyspieszają budowę."
	id = "tinkerer_gloves"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 2000, /datum/material/silver = 1500, /datum/material/gold = 1000)
	build_path = /obj/item/clothing/gloves/tinkerer
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/techweb_node/adv_engi/New()
	. = ..()
	design_ids += list("bolter_wrench", "tinkerer_gloves", "generic_tank")

// ---------------------------------------------------------------------------
// Świeca tlenowa: po pociągnięciu za linkę przez minutę wypuszcza ciepły tlen na swój kafelek.
// Zapala łatwopalne gazy wokół siebie, jak w oryginale.
// ---------------------------------------------------------------------------

/obj/item/oxygen_candle
	name = "świeca tlenowa"
	desc = "Stalowa rura z napisem „TLEN - POCIĄGNIJ ZA LINKĘ, ABY ZAPALIĆ”. Mała naklejka ostrzega: „NIE DO OŚWIETLANIA. ZAPALA ŁATWOPALNE GAZY”."
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	icon_state = "oxycandle"
	lefthand_file = 'aquila/icons/mob/inhands/engineering_techweb_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/engineering_techweb_righthand.dmi'
	item_state = "oxycandle"
	w_class = WEIGHT_CLASS_SMALL
	custom_materials = list(/datum/material/iron = 3000)
	light_system = MOVABLE_LIGHT
	light_color = LIGHT_COLOR_LAVA
	light_range = 2
	light_power = 0.6
	light_on = FALSE
	/// Ile jeszcze będzie się palić (w dziesiątych częściach sekundy)
	var/fuel = 1 MINUTES
	/// Ile moli tlenu wypuszcza na sekundę
	var/oxygen_amount = 5
	/// Czy się pali
	var/on = FALSE
	/// Czy już się wypaliła
	var/burnt = FALSE

/obj/item/oxygen_candle/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/oxygen_candle/examine(mob/user)
	. = ..()
	if(burnt)
		. += "<span class='notice'>Jest wypalona.</span>"
	else if(on)
		. += "<span class='notice'>Pali się i syczy.</span>"

/obj/item/oxygen_candle/attack_self(mob/user)
	if(burnt)
		balloon_alert(user, "wypalona!")
		return
	if(on)
		return
	user.visible_message("<span class='notice'>[user] pociąga za linkę [src.name], a świeca zaczyna syczeć.</span>", "<span class='notice'>Pociągasz za linkę [src.name], a świeca zaczyna syczeć.</span>")
	ignite()

/// Zapala świecę (bez sprawdzania, kto pociągnął)
/obj/item/oxygen_candle/proc/ignite()
	if(on || burnt)
		return FALSE
	on = TRUE
	icon_state = "oxycandle_on"
	item_state = "oxycandle_on"
	force = 6
	damtype = BURN
	attack_verb = list("przypala", "parzy")
	hitsound = 'sound/items/welder.ogg'
	set_light_on(TRUE)
	playsound(src, 'sound/effects/fuse.ogg', 50, TRUE)
	update_inhands()
	START_PROCESSING(SSobj, src)
	return TRUE

/obj/item/oxygen_candle/process(delta_time)
	var/turf/open/position = get_turf(src)
	if(istype(position))
		position.atmos_spawn_air("o2=[oxygen_amount * delta_time];TEMP=[T20C + 20]")
		position.hotspot_expose(500, 100)
	fuel -= delta_time SECONDS
	if(fuel <= 0)
		burn_out()

/// Świeca się wypaliła
/obj/item/oxygen_candle/proc/burn_out()
	STOP_PROCESSING(SSobj, src)
	on = FALSE
	burnt = TRUE
	icon_state = "oxycandle_burnt"
	item_state = "oxycandle_burnt"
	name = "wypalona świeca tlenowa"
	force = initial(force)
	damtype = initial(damtype)
	attack_verb = null
	hitsound = initial(hitsound)
	set_light_on(FALSE)
	playsound(src, 'sound/effects/space_wind.ogg', 30, TRUE)
	update_inhands()

/obj/item/oxygen_candle/proc/update_inhands()
	if(ismob(loc))
		var/mob/holder = loc
		holder.update_inv_hands()

/datum/design/oxygen_candle
	name = "Świeca tlenowa"
	desc = "Jednorazowe źródło tlenu na awarie."
	id = "oxygen_candle"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 3000)
	build_path = /obj/item/oxygen_candle
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING | DEPARTMENTAL_FLAG_CARGO

/datum/techweb_node/engineering/New()
	. = ..()
	design_ids += "oxygen_candle"

// ---------------------------------------------------------------------------
// Pusta butla gazowa: zwykła butla bez gazu, do napełnienia przy kanistrze albo pompie.
// ---------------------------------------------------------------------------

/obj/item/tank/internals/generic
	name = "butla gazowa"
	desc = "Pusta butla gazowa ogólnego przeznaczenia. Napełnisz ją z kanistra albo przy porcie."
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	icon_state = "generic_tank"
	item_state = "generic_tank"
	worn_icon = 'aquila/icons/mob/clothing/engineering_techweb_worn.dmi'
	worn_icon_state = "generic_tank"
	lefthand_file = 'aquila/icons/mob/inhands/engineering_techweb_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/engineering_techweb_righthand.dmi'
	distribute_pressure = TANK_DEFAULT_RELEASE_PRESSURE
	force = 10
	custom_materials = list(/datum/material/iron = 1000)

/obj/item/tank/internals/generic/populate_gas()
	return

/datum/design/generic_tank
	name = "Butla gazowa"
	desc = "Pusta butla gazowa."
	id = "generic_tank"
	build_type = AUTOLATHE | PROTOLATHE
	materials = list(/datum/material/iron = 1000)
	build_path = /obj/item/tank/internals/generic
	category = list("initial", "Misc", "Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING | DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_CARGO

// ---------------------------------------------------------------------------
// Pręty żaroodporne: na lawie stawiają kładkę, po której da się chodzić. Płytka na kładce robi poszycie.
// ---------------------------------------------------------------------------

/obj/item/stack/rods/lava
	name = "pręt żaroodporny"
	desc = "Pręty odporne na lawę. Postawisz z nich kładkę nad lawą."
	singular_name = "pręt żaroodporny"
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	icon_state = "lavarods"
	item_state = "rods"
	color = "#5286b9"
	mats_per_unit = list(/datum/material/iron = 1000, /datum/material/plasma = 1000, /datum/material/titanium = 2000)
	max_amount = 30
	merge_type = /obj/item/stack/rods/lava
	resistance_flags = LAVA_PROOF | FIRE_PROOF

/obj/item/stack/rods/lava/Initialize(mapload, new_amount, merge = TRUE, mob/user = null)
	. = ..()
	recipes = null

/obj/item/stack/rods/lava/update_icon()
	icon_state = initial(icon_state)

/obj/item/stack/rods/lava/thirty
	amount = 30

/// Kładka żaroodporna: jak zwykła kładka (lawa obok niej nie pali), ale nie topi się w lawie
/obj/structure/lattice/catwalk/lava
	name = "kładka żaroodporna"
	desc = "Specjalna kładka do przechodzenia nad lawą. Patrz pod nogi."
	color = "#5286b9"
	resistance_flags = LAVA_PROOF | FIRE_PROOF

/obj/structure/lattice/catwalk/lava/deconstruction_hints(mob/user)
	return "<span class='notice'>Pręty wyglądają, jakby dało się je <b>przeciąć</b>. Płytka z plastali zrobi z kładki <i>poszycie</i>.</span>"

/obj/structure/lattice/catwalk/lava/deconstruct(disassembled = TRUE)
	if(!(flags_1 & NODECONSTRUCT_1))
		new /obj/item/stack/rods/lava(get_turf(src), number_of_rods)
		flags_1 |= NODECONSTRUCT_1
	return ..()

/obj/structure/lattice/catwalk/lava/attackby(obj/item/C, mob/user, params)
	if(!istype(C, /obj/item/stack/tile/plasteel) || (resistance_flags & INDESTRUCTIBLE))
		return ..()
	var/obj/item/stack/tile/plasteel/tiles = C
	var/turf/open/lava/lava_turf = get_turf(src)
	if(!istype(lava_turf))
		return ..()
	if(!tiles.use(1))
		balloon_alert(user, "za mało płytek!")
		return TRUE
	playsound(lava_turf, 'sound/weapons/genhit.ogg', 50, TRUE)
	balloon_alert(user, "kładziesz poszycie")
	lava_turf.PlaceOnTop(/turf/open/floor/plating, flags = CHANGETURF_INHERIT_AIR)
	qdel(src)
	return TRUE

/turf/open/lava/attackby(obj/item/C, mob/user, params)
	if(!istype(C, /obj/item/stack/rods/lava))
		return ..()
	if(locate(/obj/structure/lattice/catwalk/lava) in src)
		balloon_alert(user, "już tu jest kładka!")
		return TRUE
	var/obj/item/stack/rods/lava/rods = C
	if(!rods.use(2))
		balloon_alert(user, "potrzeba dwóch prętów!")
		return TRUE
	playsound(src, 'sound/weapons/genhit.ogg', 50, TRUE)
	balloon_alert(user, "stawiasz kładkę")
	new /obj/structure/lattice/catwalk/lava(src)
	return TRUE

/datum/design/lava_rods
	name = "Pręty żaroodporne"
	desc = "Pręty, z których stawia się kładki nad lawą."
	id = "lava_rods"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/plasma = 1000, /datum/material/titanium = 2000)
	build_path = /obj/item/stack/rods/lava
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_CARGO | DEPARTMENTAL_FLAG_SCIENCE | DEPARTMENTAL_FLAG_ENGINEERING

/datum/techweb_node/basic_mining/New()
	. = ..()
	design_ids += "lava_rods"
