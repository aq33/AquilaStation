/**
 * AQUILA - mokry magazyn amunicji (wzór: mokre magazyny czołgów z II wojny, płaszcz wody wokół pocisków).
 *
 * - Amunicja i worki prochu polane wodą albo pianą gaśniczą (gaśnica, wiadro, zlewka: reakcja odczynnika na przedmiocie)
 *   są mokre przez AQ_WET_AMMO_DURATION: ogień ich nie zapala, a fala wybuchu odpala je o połowę rzadziej
 *   (ammo_cookoff.dm). Samo extinguish() (gaszenie ręką, mroźny dym) amunicji nie moczy.
 * - Mokry worek prochu daje w dziale pokładowym połowę mocy, a pakowarka burtówek go nie przyjmie.
 * - Stojak na amunicję (/obj/machinery/ammo_sorter z nsv13) ma płaszcz wodny: wlewa się do niego wodę pojemnikiem
 *   przy zamkniętym panelu. Dopóki jest w nim woda, zawartość jest mokra, a przy wybuchu obok połowa zawartości
 *   jest osłonięta. Każdy wybuch zużywa wodę, uszkodzenia stojaka ją wylewają.
 */

/// Jak długo amunicja polana wodą zostaje mokra
#define AQ_WET_AMMO_DURATION (3 MINUTES)
/// Pojemność płaszcza wodnego stojaka
#define AQ_WET_RACK_CAPACITY 100
/// Woda zużyta przez jeden wybuch obok stojaka
#define AQ_WET_RACK_BLAST_COST 15
/// Szansa, że pocisk w stojaku z wodą jest osłonięty przed falą wybuchu
#define AQ_WET_RACK_SHIELD_CHANCE 50
/// Ile mocy zostaje z mokrego worka prochu
#define AQ_WET_POWDER_POWER_MULT 0.5

// ---------------------------------------------------------------- polanie wodą

/// Moczy amunicję albo worek prochu polany wodą lub pianą gaśniczą
/proc/aquila_soak_munition(obj/O)
	if(!istype(O, /obj/item/ship_weapon/ammunition) && !istype(O, /obj/item/powder_bag))
		return
	var/datum/component/volatile/volatile = O.GetComponent(/datum/component/volatile)
	volatile?.aquila_soak(AQ_WET_AMMO_DURATION)

/datum/reagent/water/reaction_obj(obj/O, reac_volume)
	. = ..()
	aquila_soak_munition(O)

/datum/reagent/firefighting_foam/reaction_obj(obj/O, reac_volume)
	. = ..()
	aquila_soak_munition(O)

/obj/item/powder_bag/Initialize(mapload)
	. = ..()
	var/datum/component/volatile/volatile = GetComponent(/datum/component/volatile)
	if(volatile)
		volatile.throw_sensitive = FALSE // proch w worku nie wybucha od rzucenia

/// Czy worek jest mokry (mokry proch daje słabszy strzał)
/obj/item/powder_bag/proc/aquila_is_wet()
	var/datum/component/volatile/volatile = GetComponent(/datum/component/volatile)
	return volatile?.aquila_is_wet()

/obj/item/powder_bag/examine(mob/user)
	. = ..()
	if(aquila_is_wet())
		. += "<span class='warning'>Mokry proch da w dziale tylko połowę mocy.</span>"

/obj/machinery/deck_turret/payload_gate/chamber(obj/machinery/deck_turret/powder_gate/source)
	var/obj/item/powder_bag/bag = source?.bag
	var/wet = bag?.aquila_is_wet()
	var/bag_power = bag?.power
	. = ..()
	if(. && wet)
		calculated_power -= bag_power * (1 - AQ_WET_POWDER_POWER_MULT)
		visible_message("<span class='warning'>[src] syczy: mokry proch pali się słabo.</span>")

/// Mokrego worka nie da się spakować w pocisk burtowy (pełna moc obeszłaby karę za zamoczenie)
/obj/machinery/broadside_shell_packer/load(atom/movable/A, mob/user)
	var/obj/item/powder_bag/bag = A
	if(istype(bag) && bag.aquila_is_wet())
		if(user)
			to_chat(user, "<span class='warning'>[bag] jest mokry, nie spakujesz go w pocisk. Poczekaj, aż wyschnie.</span>")
		return FALSE
	return ..()

// ---------------------------------------------------------------- płaszcz wodny stojaka

/obj/machinery/ammo_sorter
	/// Woda w płaszczu wodnym (jednostki)
	var/aq_water = 0

/obj/machinery/ammo_sorter/attackby(obj/item/I, mob/user, params)
	if(!panel_open && !user.combat_mode && istype(I, /obj/item/reagent_containers) && I.is_drainable() && I.reagents?.has_reagent(/datum/reagent/water))
		aquila_fill_water(I, user)
		return TRUE
	return ..()

/// Przelewa wodę z pojemnika do płaszcza wodnego
/obj/machinery/ammo_sorter/proc/aquila_fill_water(obj/item/reagent_containers/container, mob/user)
	var/space = AQ_WET_RACK_CAPACITY - aq_water
	if(space <= 0)
		to_chat(user, "<span class='warning'>Płaszcz wodny [src] jest pełny.</span>")
		return FALSE
	var/amount = min(space, container.reagents.get_reagent_amount(/datum/reagent/water))
	container.reagents.remove_reagent(/datum/reagent/water, amount)
	aq_water += amount
	playsound(src, 'sound/effects/slosh.ogg', 25, TRUE)
	user.visible_message("<span class='notice'>[user] wlewa wodę do płaszcza wodnego [src].</span>", \
		"<span class='notice'>Wlewasz [round(amount)] j. wody do płaszcza wodnego [src] ([round(aq_water)]/[AQ_WET_RACK_CAPACITY]).</span>")
	return TRUE

/obj/machinery/ammo_sorter/examine(mob/user)
	. = ..()
	if(aq_water > 0)
		. += "<span class='notice'>Płaszcz wodny: [round(aq_water)]/[AQ_WET_RACK_CAPACITY] j. wody. Amunicja w środku jest mokra i lepiej znosi ogień i wybuchy.</span>"
	else
		. += "<span class='notice'>Płaszcz wodny jest pusty. Wlej wodę pojemnikiem (przy zamkniętym panelu), żeby chronić amunicję przed ogniem i wybuchami.</span>"

/// Wybuch obok: płaszcz z wodą osłania część zawartości (rdzeń w nsv13 przekazuje wybuch każdemu pociskowi z loaded)
/obj/machinery/ammo_sorter/ex_act(severity, target)
	if(aq_water <= 0 || !length(loaded))
		return ..()
	var/list/shielded = list()
	for(var/obj/item/munition in loaded)
		if(prob(AQ_WET_RACK_SHIELD_CHANCE))
			shielded += munition
	loaded -= shielded
	. = ..() // nieosłonięta zawartość jest jeszcze mokra: wodę zużywamy dopiero po wybuchu
	for(var/obj/item/munition in shielded)
		if(!QDELETED(src) && !QDELETED(munition) && munition.loc == src)
			loaded += munition
	if(!QDELETED(src))
		aq_water = max(aq_water - AQ_WET_RACK_BLAST_COST, 0)

/// Uszkodzony stojak przecieka
/obj/machinery/ammo_sorter/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir, armour_penetration = 0)
	. = ..()
	if(. && aq_water > 0 && damage_type == BRUTE)
		aq_water = max(aq_water - . * 0.5, 0)

#undef AQ_WET_AMMO_DURATION
#undef AQ_WET_RACK_CAPACITY
#undef AQ_WET_RACK_BLAST_COST
#undef AQ_WET_RACK_SHIELD_CHANCE
#undef AQ_WET_POWDER_POWER_MULT
