// Żandarmeria cz. 2 (G09): ładunek wyłomowy (podtyp kierunkowego X4) ze stożkiem śrutu za przeszkodą.
// Wzór: cmss13-devs/cmss13 code/game/objects/items/explosives/plastic.dm (breaching_charge, X17 rubber).
// Sprite: nasz X4 przemalowany kolorem (bez nowych grafik).
// Różnice względem CM (decyzje D50–D52):
// - wersja gumowa (20 kulek stingballa, bez fali uderzeniowej za przeszkodą) dla Żandarmerii: 2 sztuki w szafce Naczelnika,
// - wersja odłamkowa (20 odłamków i mały wybuch za przeszkodą) dla ERT ochrony i inżynierów drużyn,
// - niszczy drzwi, ściany, okna i kraty jak X4 (decyzja: także ściany). Zburzone ściany zapisuje trwała struktura
//   statku jak każdą inną szkodę, a dziurę do kosmosu na początku następnej rundy łata spieniony metal,
// - stożek śrutu to zwykłe pociski z losowym kątem ±27° (u nas pellet_cloud rozrzuca dookoła).

/obj/item/grenade/plastic/x4/aq_breaching
	name = "ładunek wyłomowy (gumowy śrut)"
	desc = "Kierunkowy ładunek wyłomowy dla Żandarmerii. Przyklej go do drzwi, ściany, okna albo kraty: wybuch wyrywa przeszkodę, a tych, którzy stoją za nią, zasypuje gumowy śrut. Zapalnik 3 sekundy."
	color = "#7fa8d8"
	det_time = 3
	boom_sizes = list(0, 0, 0)
	can_attach_mob = FALSE
	full_damage_on_mobs = FALSE
	/// Pocisk wyrzucany w stożku za przeszkodę
	var/pellet_type = /obj/item/projectile/bullet/pellet/stingball
	/// Liczba pocisków w stożku
	var/pellet_count = 20
	/// Połowa kąta stożka
	var/pellet_spread = 27

/obj/item/grenade/plastic/x4/aq_breaching/metal
	name = "ładunek wyłomowy (odłamkowy)"
	desc = "Kierunkowy ładunek wyłomowy dla abordażu. Przyklej go do drzwi, ściany, okna albo kraty: wybuch wyrywa przeszkodę, a za nią sieje odłamkami i falą uderzeniową. Zapalnik 3 sekundy."
	color = "#9a9a9a"
	boom_sizes = list(0, 0, 2)
	pellet_type = /obj/item/projectile/bullet/shrapnel

/obj/item/grenade/plastic/x4/aq_breaching/Initialize(mapload)
	. = ..()
	plastic_overlay.color = color

/// Na co da się przykleić ładunek wyłomowy
/obj/item/grenade/plastic/x4/aq_breaching/proc/is_breachable(atom/A)
	return istype(A, /obj/machinery/door) || istype(A, /turf/closed/wall) || istype(A, /obj/structure/window) || istype(A, /obj/structure/grille) || istype(A, /obj/structure/falsewall)

/obj/item/grenade/plastic/x4/aq_breaching/afterattack(atom/movable/AM, mob/user, flag)
	if(flag && !is_breachable(AM))
		to_chat(user, "<span class='warning'>[src] przyklejasz tylko do drzwi, ściany, okna albo kraty.</span>")
		return
	return ..()

/obj/item/grenade/plastic/x4/aq_breaching/prime(mob/living/lanced_by)
	var/turf/location = target ? get_turf(target) : null
	var/blast_dir = aim_dir
	. = ..()
	if(!. || !location)
		return
	fire_pellets(location, blast_dir)

/// Stożek śrutu z pola przeszkody w stronę wybuchu. Zwraca wystrzelone pociski
/obj/item/grenade/plastic/x4/aq_breaching/proc/fire_pellets(turf/origin, direction)
	. = list()
	if(!origin || !pellet_type || pellet_count <= 0)
		return
	var/turf/start = get_step(origin, direction)
	if(!start || start.density)
		start = origin
	var/base_angle = dir2angle(direction)
	for(var/i in 1 to pellet_count)
		var/obj/item/projectile/pellet = new pellet_type(start)
		. += pellet
		pellet.fire(base_angle + rand(-pellet_spread, pellet_spread))

// Szafka Naczelnika (dostęp zbrojowni): dwa gumowe ładunki wyłomowe
/obj/structure/closet/secure_closet/warden/PopulateContents()
	..()
	new /obj/item/grenade/plastic/x4/aq_breaching(src)
	new /obj/item/grenade/plastic/x4/aq_breaching(src)

// ERT ochrony dostaje ładunek odłamkowy
/datum/outfit/ert/security/pre_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	LAZYSET(backpack_contents, /obj/item/grenade/plastic/x4/aq_breaching/metal, 1)
