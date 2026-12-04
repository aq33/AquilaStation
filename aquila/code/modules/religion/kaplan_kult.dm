// AQUILA - kontry na kult krwi z /vg/ (przegląd kapłana, raport/kaplan_01): święty implant i test krwi okultystycznej.

// --- Święty implant (/vg/: holy_implant.dm) ---

/obj/item/implant/aq_holy
	name = "święty implant"
	desc = "Odtwarza w głowie nosiciela chorały tysiąca kapłanów i odcina go od magii krwi."
	activated = 0

/obj/item/implant/aq_holy/get_data()
	return {"<b>Specyfikacja implantu:</b><BR><b>Nazwa:</b> Święty implant<BR><b>Działanie:</b> bez przerwy odtwarza w głowie nosiciela nagranie chorałów tysiąca kapłanów.<BR><b>Ważne uwagi:</b> kultysta z tym implantem nie użyje run, talizmanów, krwawego skoku ani zaklęć kultu i nie da się go przywołać rytuałem. Rytuał konwersji kultu wypala implant."}

/obj/item/implant/aq_holy/implant(mob/living/target, mob/user, silent = FALSE, force = FALSE)
	. = ..()
	if(!. || silent)
		return
	if(IS_CULTIST(target))
		to_chat(target, span_userdanger("W głowie rozbrzmiewa ci chór tysiąca kapłanów. Szepty Nar'Sie cichną!"))
	else
		to_chat(target, span_notice("W głowie cicho gra ci chorał gregoriański."))

/obj/item/implantcase/aq_holy
	name = "etui na implant – „Święty”"
	desc = "Szklane etui ze świętym implantem."
	imp_type = /obj/item/implant/aq_holy

/obj/item/storage/box/aq_holyimp
	name = "zestaw świętych implantów"
	desc = "Pudełko z trzema świętymi implantami i wszczepiaczem. Na kultystów, którzy wolą nie słyszeć chorałów."
	icon_state = "secbox"
	illustration = "implant"

/obj/item/storage/box/aq_holyimp/PopulateContents()
	var/static/items_inside = list(
		/obj/item/implantcase/aq_holy = 3,
		/obj/item/implanter = 1)
	generate_items_inside(items_inside, src)

/datum/supply_pack/security/armory/aq_holy_implant
	name = "Skrzynia świętych implantów"
	desc = "Trzy święte implanty i wszczepiacz. Kultysta z implantem nie użyje magii krwi. Do otwarcia wymaga dostępu do zbrojowni."
	cost = 1500
	contains = list(/obj/item/storage/box/aq_holyimp)
	crate_name = "skrzynia ze świętymi implantami"

/// Kultysta ze świętym implantem jest odcięty od magii jak po wodzie święconej
/mob/living/occult_muted()
	. = ..()
	if(!. && (locate(/obj/item/implant/aq_holy) in implants))
		return TRUE

/// Rytuał konwersji wypala święty implant (/vg/)
/datum/rune_spell/conversion/convert(mob/M, mob/converter)
	var/mob/living/living_target = M
	var/obj/item/implant/aq_holy/holy = istype(living_target) && (locate(/obj/item/implant/aq_holy) in living_target.implants)
	if(holy)
		to_chat(M, span_danger("Chorały w twojej głowie milkną, zagłuszone przez Nar'Sie."))
		holy.removed(M, TRUE)
		qdel(holy)
	return ..()

// --- Test krwi okultystycznej (/vg/: Chemistry-Recipes.dm, occult_blood_test) ---

/// Płomień nad pojemnikiem: jasnoczerwony za kultystę w pobliżu, przygaszony pomarańczowy za dalszego albo w formie cienia
/obj/effect/temp_visual/fire/aq_occult
	duration = 2 SECONDS

/obj/effect/temp_visual/fire/aq_occult/Initialize(mapload, far = FALSE)
	. = ..()
	color = far ? "#B5651D" : "#FF2020"
	alpha = far ? 140 : 255
	pixel_x = rand(-10, 10)
	pixel_y = rand(-4, 12)

/datum/chemical_reaction/aq_occult_blood_test
	name = "Test krwi okultystycznej"
	id = "aq_occult_blood_test"
	required_reagents = list(/datum/reagent/holy_salt = 5)
	// Krew jest katalizatorem: zostaje w pojemniku, więc on_reaction może odczytać, czyja jest
	required_catalysts = list(/datum/reagent/blood = 5)
	reaction_flags = REACTION_INSTANT
	mix_message = "Sól święcona rozpuszcza się we krwi."

/datum/chemical_reaction/aq_occult_blood_test/on_reaction(datum/reagents/holder, created_volume)
	var/list/blood_data = holder.get_data(/datum/reagent/blood)
	var/datum/mind/donor = islist(blood_data) ? blood_data["mind"] : null
	var/turf/T = get_turf(holder.my_atom)
	if(!T || !istype(donor) || !IS_CULTIST(donor.current) || donor.current.stat == DEAD)
		return
	var/near = 0
	var/far = 0
	var/datum/team/cult/cult = locate_team(/datum/team/cult)
	for(var/datum/mind/member as anything in cult?.members)
		var/mob/living/cultist = member.current
		if(!istype(cultist) || cultist.stat == DEAD)
			continue
		if(cultist.z == T.z && !istype(cultist, /mob/living/simple_animal/shade))
			near++
		else
			far++
	T.visible_message(span_danger("Nad [holder.my_atom] buchają płomienie: jasnoczerwonych jest [near], przygaszonych pomarańczowych [far]!"))
	playsound(T, 'sound/magic/fireball.ogg', 30, TRUE)
	for(var/i in 1 to min(near, 10))
		new /obj/effect/temp_visual/fire/aq_occult(T, FALSE)
	for(var/i in 1 to min(far, 10))
		new /obj/effect/temp_visual/fire/aq_occult(T, TRUE)
