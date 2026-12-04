// AQUILA - worek na lek do kroplówki, port z tgstation (code/modules/reagents/reagent_containers/chem_pack.dm),
// sprite z icons/obj/medical/bloodpack.dmi (CC-BY-SA 3.0). Chemik wlewa lek do pustego worka, zgrzewa go Alt+klikiem
// i wiesza na kroplówce. Po zgrzaniu worek da się już tylko nakłuć strzykawką (wstrzyknąć albo pobrać).
// Różnica: u nas zgrzanie trzyma się flag reagentów jak w Monke (nasz holder nie ma SEALED_CONTAINER z tg).

/obj/item/reagent_containers/chem_pack
	name = "worek na lek do kroplówki"
	desc = "Plastikowy worek ciśnieniowy do podawania leków przez kroplówkę. Ma pasek do zgrzewania."
	icon = 'aquila/icons/obj/medical/techweb_medycyna.dmi'
	icon_state = "chempack"
	volume = 100
	reagent_flags = OPENCONTAINER
	spillable = TRUE
	obj_flags = UNIQUE_RENAME
	resistance_flags = ACID_PROOF
	fill_icon_thresholds = list(10, 20, 30, 40, 50, 60, 70, 80, 90, 100)
	custom_materials = list(/datum/material/plastic = 2000)
	/// Worek zgrzany: nic nie wylejesz ani nie dolejesz, zostaje tylko strzykawka
	var/sealed = FALSE

/obj/item/reagent_containers/chem_pack/AltClick(mob/living/user)
	if(!istype(user) || !user.canUseTopic(src, BE_CLOSE))
		return
	if(sealed)
		balloon_alert(user, "już zgrzany!")
		return
	if(iscarbon(user) && HAS_TRAIT(user, TRAIT_CLUMSY) && prob(50))
		to_chat(user, "<span class='warning'>Ups... Przypadkiem wylewasz zawartość worka na siebie.</span>")
		SplashReagents(user)
		return
	seal()
	to_chat(user, "<span class='notice'>Zgrzewasz worek.</span>")

/// Zamyka worek na stałe: zostaje tylko nakłuwanie strzykawką (tg: na sabotaż albo prowizorkę)
/obj/item/reagent_containers/chem_pack/proc/seal()
	reagent_flags = DRAWABLE | INJECTABLE
	reagents.flags = reagent_flags
	spillable = FALSE
	sealed = TRUE

/obj/item/reagent_containers/chem_pack/attack_self(mob/user)
	if(sealed)
		return
	return ..()

/obj/item/reagent_containers/chem_pack/examine(mob/user)
	. = ..()
	if(sealed)
		. += "<span class='notice'>Worek jest zgrzany.</span>"
	else
		. += "<span class='notice'>Alt+klik, żeby go zgrzać.</span>"

// Kroplówka przyjmuje worek jak worek z krwią (tg dopisał go do drip_containers)
/obj/machinery/iv_drip/Initialize(mapload)
	. = ..()
	if(!drip_containers[/obj/item/reagent_containers/chem_pack])
		drip_containers[/obj/item/reagent_containers/chem_pack] = TRUE
