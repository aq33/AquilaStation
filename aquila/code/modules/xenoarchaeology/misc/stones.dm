/*
	Kamienie na pas (nauka, PR A, XA12, D25: do 3 naraz, te same się nie sumują)

	Pomysł: STALKER i Sojourn (bez kodu i bez grafiki; sprite'y kamieni narysowane od nowa dla Aquili).
	Kamień noszony w slocie pasa albo w pasie, który ktoś ma na sobie, daje premię z /datum/status_effect/xenoa_worn
	(ta sama co cecha Talismanic), ale co minutę napromieniowuje noszącego i zużywa ładunek. Bez ładunków kamień gaśnie.
	Działają najwyżej 3 kamienie naraz, a dwa kamienie z tą samą premią się nie sumują.
	Kamienie zostawiają anomalie planetarne (Shiptest, aquila/code/modules/planets/anomalies/).
*/

///Ile kamieni może działać naraz na jednym noszącym (D25)
#define XENOA_STONES_MAX 3

/obj/item/xenoa_stone
	name = "kamień anomalii"
	desc = "Ciepły kamień, który lekko świeci i drży. Noszony na pasie podobno pomaga, ale licznik Geigera przy nim trzeszczy."
	icon = 'aquila/icons/obj/xenoarchaeology/xenoa_stones.dmi'
	icon_state = "bullet"
	w_class = WEIGHT_CLASS_TINY
	slot_flags = ITEM_SLOT_BELT
	custom_price = 300
	///Premia z GLOB.xenoa_worn_bonus_names
	var/bonus = "bullet"
	///Minuty noszenia, zanim kamień zgaśnie
	var/charges = 30
	///Napromieniowanie noszącego co minutę
	var/radiation_cost = 3
	///Kto teraz nosi kamień
	var/datum/weakref/wearer_ref
	///Kiedy kamień zużyje następny ładunek
	var/next_charge_use = 0
	///Czy noszący już wie, że kamieni jest za dużo
	var/warned_limit = FALSE

/obj/item/xenoa_stone/Initialize(mapload)
	. = ..()
	charges = rand(20, 40)
	update_icon_state()
	if(!isturf(loc))
		START_PROCESSING(SSobj, src)

/obj/item/xenoa_stone/Destroy()
	STOP_PROCESSING(SSobj, src)
	set_wearer(null)
	return ..()

/obj/item/xenoa_stone/update_icon_state()
	icon_state = charges > 0 ? bonus : "spent"
	return ..()

/obj/item/xenoa_stone/examine(mob/user)
	. = ..()
	if(charges <= 0)
		. += "<span class='notice'>Kamień jest zimny i matowy. Nic już nie daje.</span>"
		return
	. += "<span class='notice'>Noszony na pasie daje: [GLOB.xenoa_worn_bonus_names[bonus]]. Działają najwyżej [XENOA_STONES_MAX] kamienie naraz, a dwa takie same się nie sumują.</span>"
	if(user.can_see_reagents())
		. += "<span class='notice'>Zostało mu około [charges] minut noszenia.</span>"

/obj/item/xenoa_stone/Moved(atom/OldLoc, Dir)
	. = ..()
	if(isturf(loc))
		STOP_PROCESSING(SSobj, src)
		set_wearer(null)
	else if(charges > 0)
		START_PROCESSING(SSobj, src)

/obj/item/xenoa_stone/process(delta_time)
	update_wearer()
	if(!wearer_ref || world.time < next_charge_use)
		return
	next_charge_use = world.time + 1 MINUTES
	charges--
	if(charges > 0)
		return
	var/mob/living/wearer = wearer_ref.resolve()
	if(wearer)
		to_chat(wearer, "<span class='warning'>[src] stygnie i matowieje.</span>")
	set_wearer(null)
	update_appearance()
	STOP_PROCESSING(SSobj, src)

/// Kto nosi kamień: w slocie pasa albo w pasie założonym na pas
/obj/item/xenoa_stone/proc/get_wearer()
	if(isliving(loc))
		var/mob/living/holder = loc
		return holder.get_item_by_slot(ITEM_SLOT_BELT) == src ? holder : null
	if(istype(loc, /obj/item/storage/belt) && isliving(loc.loc))
		var/mob/living/holder = loc.loc
		return holder.get_item_by_slot(ITEM_SLOT_BELT) == loc ? holder : null
	return null

//Kamień w założonym pasie też się liczy, nie tylko w slocie
/obj/item/xenoa_stone/xenoa_worn_by(mob/living/wearer)
	return wearer && get_wearer() == wearer

/// Sprawdza, czy noszący się zmienił, i przenosi premię
/obj/item/xenoa_stone/proc/update_wearer()
	if(charges <= 0)
		set_wearer(null)
		return
	var/mob/living/wearer = get_wearer()
	//Tick efektu mógł zdjąć premię, gdy kamień był na chwilę poza pasem: ten sam noszący dostaje ją z powrotem
	if(wearer == wearer_ref?.resolve() && (!wearer || has_wearer_effect(wearer)))
		return
	set_wearer(wearer)

/// Czy noszący ma premię od tego kamienia
/obj/item/xenoa_stone/proc/has_wearer_effect(mob/living/wearer)
	for(var/datum/status_effect/xenoa_worn/effect in wearer.status_effects)
		if(effect.source_ref?.resolve() == src)
			return TRUE
	return FALSE

/obj/item/xenoa_stone/proc/set_wearer(mob/living/new_wearer)
	var/mob/living/old_wearer = wearer_ref?.resolve()
	if(old_wearer)
		for(var/datum/status_effect/xenoa_worn/effect in old_wearer.status_effects)
			if(effect.source_ref?.resolve() == src)
				qdel(effect)
	wearer_ref = null
	if(!new_wearer)
		return
	if(xenoa_stones_worn(new_wearer) >= XENOA_STONES_MAX)
		if(!warned_limit)
			to_chat(new_wearer, "<span class='warning'>[src] drży, ale nic się nie dzieje. Kamienie, które już nosisz, go zagłuszają.</span>")
			warned_limit = TRUE
		return
	warned_limit = FALSE
	wearer_ref = WEAKREF(new_wearer)
	next_charge_use = world.time + 1 MINUTES
	new_wearer.apply_status_effect(/datum/status_effect/xenoa_worn, bonus, src, radiation_cost)
	to_chat(new_wearer, "<span class='notice'>[src] ciepleje. Daje ci: [GLOB.xenoa_worn_bonus_names[bonus]].</span>")

/// Ile kamieni działa teraz na mobie
/proc/xenoa_stones_worn(mob/living/wearer)
	. = 0
	for(var/datum/status_effect/xenoa_worn/effect in wearer.status_effects)
		if(istype(effect.source_ref?.resolve(), /obj/item/xenoa_stone))
			.++

/obj/item/xenoa_stone/bullet
	name = "żelazny węzeł"
	bonus = "bullet"

/obj/item/xenoa_stone/energy
	name = "błękitny pryzmat"
	bonus = "energy"

/obj/item/xenoa_stone/rad
	name = "ołowiana łza"
	bonus = "rad"
	radiation_cost = 0

/obj/item/xenoa_stone/regen
	name = "krwawnik"
	bonus = "regen"

/obj/item/xenoa_stone/stun
	name = "bursztynowe serce"
	bonus = "stun"

/obj/item/xenoa_stone/purge
	name = "turkusowy filtr"
	bonus = "purge"

/obj/item/xenoa_stone/speed
	name = "ognisty kolec"
	bonus = "speed"

/obj/item/xenoa_stone/night
	name = "nocne oko"
	bonus = "night"

/obj/item/xenoa_stone/radabsorb
	name = "żółta gąbka"
	bonus = "radabsorb"
	radiation_cost = 0

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
// Anomalie planetarne zostawiają kamienie

/// Jakie kamienie zostawia dany rodzaj anomalii (po typie rdzenia)
/obj/effect/anomaly/proc/xenoa_stone_types()
	return subtypesof(/obj/item/xenoa_stone)

/obj/effect/anomaly/bluespace/xenoa_stone_types()
	return list(/obj/item/xenoa_stone/speed, /obj/item/xenoa_stone/night)

/obj/effect/anomaly/flux/xenoa_stone_types()
	return list(/obj/item/xenoa_stone/energy, /obj/item/xenoa_stone/stun)

/obj/effect/anomaly/grav/xenoa_stone_types()
	return list(/obj/item/xenoa_stone/bullet, /obj/item/xenoa_stone/stun)

/obj/effect/anomaly/hallucination/xenoa_stone_types()
	return list(/obj/item/xenoa_stone/night, /obj/item/xenoa_stone/purge)

/obj/effect/anomaly/pyro/xenoa_stone_types()
	return list(/obj/item/xenoa_stone/regen, /obj/item/xenoa_stone/energy)

/obj/effect/anomaly/Initialize(mapload, new_lifespan)
	. = ..()
	//Tylko nieruchome anomalie planetarne, raz, z połową szans (w testach bez losowych kamieni)
#ifndef UNIT_TESTS
	if(core_anomaly_type && immobile && prob(50))
		addtimer(CALLBACK(src, PROC_REF(drop_xenoa_stone)), 1 SECONDS)
#endif

/// Zostawia kamień na wolnym kafelku obok anomalii
/obj/effect/anomaly/proc/drop_xenoa_stone()
	if(QDELETED(src))
		return
	var/list/spots = list()
	for(var/turf/open/spot in range(2, src))
		if(!is_blocked_turf(spot, TRUE) && !isspaceturf(spot))
			spots += spot
	if(!length(spots))
		return
	var/stone_type = pick(xenoa_stone_types())
	new stone_type(pick(spots))

#undef XENOA_STONES_MAX
