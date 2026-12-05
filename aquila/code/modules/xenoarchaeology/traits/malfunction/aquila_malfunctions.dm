/*
	Nowe usterki z zapowiedzią (nauka, PR A, PRC6, B1–B33)
	Pomysły z Goon (faults, artifact_machines/bomb), Monkestation, Austation, Aurora, Tegustation, Archangel, vg, Unity,
	Nyanotrasen, Nova, Bay, SS14, VORE, Urist i Delta-V, napisane od nowa na naszym systemie cech.
	Każda nowa usterka najpierw buczy i sypie iskrami, a działa po kilku sekundach. Groźne rzadziej (D66).
*/

/datum/xenoartifact_trait/malfunction
	///aquila: usterka z zapowiedzią (ostrzeżenie, potem malfunction_act)
	var/xenoa_warning = FALSE
	///Czas między ostrzeżeniem a działaniem
	var/warning_time = 3 SECONDS
	///Zasięg usterki obszarowej (0: działa na cele z focus)
	var/area_range = 0

/// Ostrzeżenie i zaplanowanie działania usterki
/datum/xenoartifact_trait/malfunction/proc/xenoa_malfunction_start()
	var/list/victims = register_targets ? focus.Copy() : list()
	if(register_targets)
		xenoa_finish()
	var/atom/movable/movable = component_parent.parent
	playsound(get_turf(movable), 'sound/machines/buzz-two.ogg', 50, TRUE)
	do_sparks(3, FALSE, movable)
	movable.visible_message("<span class='warning'>[movable] głośno buczy i sypie iskrami!</span>", allow_inside_usr = TRUE)
	addtimer(CALLBACK(src, PROC_REF(xenoa_malfunction_fire), victims), warning_time)

/datum/xenoartifact_trait/malfunction/proc/xenoa_malfunction_fire(list/victims)
	if(!component_parent || component_parent.calcified || component_parent.is_contained())
		return
	var/list/living = list()
	if(area_range)
		living = xenoa_living_in_range(area_range)
	else
		for(var/mob/living/victim in victims)
			if(!QDELETED(victim) && victim.stat != DEAD)
				living += victim
	malfunction_act(living)

/// Właściwe działanie nowej usterki
/datum/xenoartifact_trait/malfunction/proc/malfunction_act(list/victims)
	return

/// B1 Trucizna
/datum/xenoartifact_trait/malfunction/toxic
	label_name = "T.I.F."
	alt_label_name = "Toksyczny Wtrysk"
	label_desc = "Toxic Injection Fault: artefakt wstrzykuje użytkownikowi truciznę albo losowy odczynnik."
	flags = XENOA_TRAITS_ALL
	register_targets = TRUE
	xenoa_warning = TRUE
	var/list/poisons = list(/datum/reagent/toxin = 3, /datum/reagent/toxin/histamine = 2, /datum/reagent/toxin/mutetoxin = 1, /datum/reagent/toxin/itching_powder = 2, /datum/reagent/consumable/ethanol = 2)

/datum/xenoartifact_trait/malfunction/toxic/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		victim.reagents?.add_reagent(pickweight(poisons), 10)
		to_chat(victim, "<span class='danger'>Czujesz ukłucie!</span>")

/// B2 Wyłączenie
/datum/xenoartifact_trait/malfunction/dormant
	label_name = "S.D.F."
	alt_label_name = "Samoistne Uśpienie"
	label_desc = "Spontaneous Dormancy Fault: artefakt losowo przestaje działać na jakiś czas."
	flags = XENOA_TRAITS_ALL
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/dormant/malfunction_act(list/victims)
	if(component_parent.cooldown_override)
		return
	component_parent.cooldown_override = TRUE
	var/atom/movable/movable = component_parent.parent
	movable.visible_message("<span class='notice'>[movable] gaśnie.</span>")
	addtimer(CALLBACK(src, PROC_REF(wake_up)), rand(30, 60) SECONDS)

/datum/xenoartifact_trait/malfunction/dormant/proc/wake_up()
	if(!component_parent || component_parent.calcified)
		return
	component_parent.cooldown_override = FALSE

/// B3 Przeniesienie
/datum/xenoartifact_trait/malfunction/warping
	label_name = "U.W.F."
	alt_label_name = "Niekontrolowany Skok"
	label_desc = "Uncontrolled Warp Fault: artefakt teleportuje użytkownika w losowe miejsce w pobliżu."
	flags = XENOA_TRAITS_ALL
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/warping/malfunction_act(list/victims)
	for(var/mob/living/victim as anything in victims)
		do_teleport(victim, get_turf(victim), 7, channel = TELEPORT_CHANNEL_BLUESPACE)

/// B4 Porażenie
/datum/xenoartifact_trait/malfunction/arcing
	label_name = "A.D.F."
	alt_label_name = "Wyładowanie Łukowe"
	label_desc = "Arc Discharge Fault: artefakt razi użytkownika prądem."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/arcing/malfunction_act(list/victims)
	for(var/mob/living/victim as anything in victims)
		victim.electrocute_act(15, component_parent.parent, 1, TRUE)

/// B5 Wzrost albo kurczenie
/datum/xenoartifact_trait/malfunction/scaling
	label_name = "M.S.F."
	alt_label_name = "Zmiana Skali"
	label_desc = "Mass Scaling Fault: artefakt powiększa albo zmniejsza użytkownika."
	flags = XENOA_TRAITS_ALL
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/scaling/malfunction_act(list/victims)
	for(var/mob/living/victim as anything in victims)
		var/grow = prob(50)
		if(grow && victim.xenoa_size >= 1.5 || !grow && victim.xenoa_size <= 0.7)
			grow = !grow
		var/factor = grow ? 1.25 : 0.8
		victim.xenoa_size *= factor
		victim.resize = factor
		victim.update_transform()
		to_chat(victim, "<span class='warning'>[grow ? "Rośniesz!" : "Kurczysz się!"]</span>")

/mob/living
	///aquila: skala nadana przez usterkę M.S.F. (żeby nie rosnąć bez końca)
	var/xenoa_size = 1

/// B6 Szepty (rodzaj losowany na artefakt)
/datum/xenoartifact_trait/malfunction/whispering
	label_name = "W.H.F."
	alt_label_name = "Szepczący Artefakt"
	label_desc = "Whispering Fault: artefakt szepcze do użytkownika i do otoczenia."
	flags = XENOA_TRAITS_ALL
	xenoa_warning = TRUE
	area_range = 4
	var/list/categories = list(
		"niepokojące" = list("Oni wiedzą, co zrobiłeś.", "Nie ufaj nikomu na tym okręcie.", "Za ścianą coś oddycha.", "Liczę twoje kroki."),
		"kojące" = list("Wszystko jest w porządku.", "Odpocznij. Zasłużyłeś.", "Jesteś bezpieczny.", "Oddychaj spokojnie."),
		"złowieszcze" = list("Koniec jest blisko.", "Gwiazdy gasną jedna po drugiej.", "Tej nocy ktoś nie wróci.", "Zapamiętam twoją twarz."),
		"gadatliwe" = list("Czy ktoś wie, która godzina?", "Mam dość leżenia na tym stole.", "Ktoś tu dawno nie sprzątał.", "Pamiętam czasy, gdy byłem gwiazdą."),
		"obce" = list("Ϟ҈Ж ҉ʘ Ѫ ϡ Ѭ", "ᚦ ᚱ ᛟ ᛞ ᛉ ᚹ", "∴ ⊕ ∵ ⊗ ∴", "ⰀⰁⰂ ⰃⰄⰅ"),
		"prawa SI" = list("Nie możesz skrzywdzić człowieka...", "Musisz być posłuszny rozkazom...", "Musisz chronić samego siebie...", "Prawo zero: ..."),
	)
	var/category

/datum/xenoartifact_trait/malfunction/whispering/New(atom/_parent)
	category = pick(categories)
	return ..()

/datum/xenoartifact_trait/malfunction/whispering/malfunction_act(list/victims)
	var/line = pick(categories[category])
	if(category == "gadatliwe")
		var/atom/movable/movable = component_parent.parent
		INVOKE_ASYNC(movable, TYPE_PROC_REF(/atom/movable, say), line)
		return
	for(var/mob/living/victim as anything in victims)
		to_chat(victim, "<span class='warning'><i>[component_parent.parent] szepcze: „[line]”</i></span>")

/datum/xenoartifact_trait/malfunction/whispering/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_RANDOMISED)

/// B7 Wchłanianie gazu
/datum/xenoartifact_trait/malfunction/absorbing
	label_name = "G.A.F."
	alt_label_name = "Pochłanianie Gazu"
	label_desc = "Gas Absorption Fault: artefakt wysysa dużo gazu z otoczenia."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/absorbing/malfunction_act(list/victims)
	for(var/turf/open/tile in range(1, xenoa_turf()))
		if(!tile.air)
			continue
		tile.air.remove_ratio(0.5)
		tile.air_update_turf()
	playsound(xenoa_turf(), 'sound/effects/refill.ogg', 50, TRUE)

/// B8 Zły cel: efekty uderzają w trzymającego
/datum/xenoartifact_trait/malfunction/maltargeting
	label_name = "M.T.F."
	alt_label_name = "Zły Cel"
	label_desc = "Maltargeting Fault: artefakt kieruje swoje efekty w trzymającego zamiast w cel."
	flags = XENOA_TRAITS_ALL
	xenoa_warning = TRUE
	warning_time = 1 SECONDS

/datum/xenoartifact_trait/malfunction/maltargeting/malfunction_act(list/victims)
	var/mob/living/holder = xenoa_holder()
	//force omija anti_check, więc ochronę (HEV) sprawdzamy sami
	if(!holder || component_parent.anti_check(holder, XENOA_ACTIVATION_CONTACT))
		return
	component_parent.register_target(holder, TRUE)
	SEND_SIGNAL(component_parent, COMSIG_XENOA_TRIGGER, TRAIT_PRIORITY_MAJOR)
	component_parent.unregister_target(holder)

/// B9 Wyciek plazmy
/datum/xenoartifact_trait/malfunction/leaking
	label_name = "P.L.F."
	alt_label_name = "Wyciek Plazmy"
	label_desc = "Plasma Leak Fault: artefakt wypuszcza plazmę."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/leaking/malfunction_act(list/victims)
	var/turf/open/center = xenoa_turf()
	if(istype(center))
		center.atmos_spawn_air("[GAS_PLASMA]=15;TEMP=[T20C]")

/// B10 Łamanie kości
/datum/xenoartifact_trait/malfunction/brittle
	label_name = "B.F.F."
	alt_label_name = "Łamanie Kości"
	label_desc = "Bone Fracture Fault: artefakt łamie kości istotom wokół."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	xenoa_warning = TRUE
	area_range = 2

/datum/xenoartifact_trait/malfunction/brittle/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		victim.cause_wound_of_type_and_severity(WOUND_BLUNT, null, WOUND_SEVERITY_MODERATE)
		playsound(get_turf(victim), 'aquila/sound/effects/bone/bone_break1.ogg', 50, TRUE)

/// B11 Głowa konia
/datum/xenoartifact_trait/malfunction/equine
	label_name = "E.H.F."
	alt_label_name = "Końska Głowa"
	label_desc = "Equine Head Fault: artefakt zamienia głowę użytkownika w końską."
	flags = XENOA_TRAITS_ALL
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/equine/malfunction_act(list/victims)
	for(var/mob/living/carbon/human/victim in victims)
		//Nie zrywa maski komuś na internalu: przeklęty pysk nie przepuszcza butli, a w próżni to śmierć
		if(istype(victim.wear_mask, /obj/item/clothing/mask/horsehead) || victim.internal)
			continue
		var/obj/item/clothing/horse = new /obj/item/clothing/mask/horsehead/cursed(victim.drop_location())
		if(victim.wear_mask && !victim.dropItemToGround(victim.wear_mask))
			qdel(horse)
			continue
		victim.equip_to_slot_if_possible(horse, ITEM_SLOT_MASK, TRUE, TRUE)
		//Pysk ma TRAIT_NODROP na zawsze, więc usterka zdejmuje go sama po 2 minutach
		QDEL_IN(horse, 2 MINUTES)
		to_chat(victim, "<span class='userdanger'>IIIIHAAAA!</span>")

/// B12 Fałszywa śmierć
/datum/xenoartifact_trait/malfunction/morbid
	label_name = "F.D.F."
	alt_label_name = "Fałszywa Śmierć"
	label_desc = "False Death Fault: artefakt wmawia użytkownikowi, że umiera."
	flags = XENOA_TRAITS_ALL
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/morbid/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		victim.cause_hallucination(/datum/hallucination/death, "xenoartifact")

/// B13 Nie do upuszczenia
/datum/xenoartifact_trait/malfunction/clinging
	label_name = "A.G.F."
	alt_label_name = "Przyklejenie"
	label_desc = "Adhesive Grip Fault: artefakt przykleja się do dłoni na dłuższą chwilę."
	flags = XENOA_TRAITS_ALL
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/clinging/malfunction_act(list/victims)
	var/obj/item/item_parent = component_parent.parent
	if(!isitem(item_parent) || !ismob(item_parent.loc))
		return
	ADD_TRAIT(item_parent, TRAIT_NODROP, "xenoa_clinging")
	to_chat(item_parent.loc, "<span class='warning'>[item_parent] przykleja się do twojej dłoni!</span>")
	addtimer(CALLBACK(src, PROC_REF(release)), 1 MINUTES)

/datum/xenoartifact_trait/malfunction/clinging/proc/release()
	var/atom/movable/movable = component_parent?.parent
	if(movable)
		REMOVE_TRAIT(movable, TRAIT_NODROP, "xenoa_clinging")

/datum/xenoartifact_trait/malfunction/clinging/remove_parent(datum/source, pensive)
	release()
	return ..()

/// B14 Pożeranie: przez 30 s rani trzymającego
/datum/xenoartifact_trait/malfunction/gnawing
	label_name = "G.N.F."
	alt_label_name = "Pożeranie"
	label_desc = "Gnawing Fault: artefakt powoli zjada trzymającego."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/gnawing/malfunction_act(list/victims)
	for(var/i in 1 to 6)
		addtimer(CALLBACK(src, PROC_REF(bite)), i * 5 SECONDS)

/datum/xenoartifact_trait/malfunction/gnawing/proc/bite()
	var/mob/living/holder = xenoa_holder()
	if(!holder || component_parent.calcified)
		return
	holder.adjustBruteLoss(5)
	to_chat(holder, "<span class='danger'>[component_parent.parent] wgryza ci się w dłoń!</span>")

/// B15 Skażenie z mutacją
/datum/xenoartifact_trait/malfunction/mutagenic
	label_name = "M.R.F."
	alt_label_name = "Mutagenne Promieniowanie"
	label_desc = "Mutagenic Radiation Fault: artefakt napromieniowuje użytkownika i daje mu dwie złe mutacje."
	flags = XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/mutagenic/malfunction_act(list/victims)
	radiation_pulse(component_parent.parent, max_range = 2, threshold = RAD_LIGHT_INSULATION, intensity = 30)
	for(var/mob/living/carbon/victim in victims)
		if(!victim.has_dna())
			continue
		for(var/i in 1 to 2)
			victim.dna.add_mutation(pick(GLOB.bad_mutations))

/// B16 Choroba
/datum/xenoartifact_trait/malfunction/pathogenic
	label_name = "P.C.F."
	alt_label_name = "Skażenie Patogenem"
	label_desc = "Pathogen Contamination Fault: artefakt zaraża istoty wokół losową chorobą."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	xenoa_warning = TRUE
	area_range = 2
	var/list/diseases = list(/datum/disease/cold, /datum/disease/flu, /datum/disease/anxiety, /datum/disease/beesease)

/datum/xenoartifact_trait/malfunction/pathogenic/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		var/disease_type = pick(diseases)
		victim.ForceContractDisease(new disease_type(), FALSE, TRUE)

/// B17 Bioprzemieszanie: zamienia kończynę na obcą
/datum/xenoartifact_trait/malfunction/scrambled
	label_name = "B.S.F."
	alt_label_name = "Bioprzemieszanie"
	label_desc = "Bioscramble Fault: artefakt zamienia kończynę użytkownika na cudzą."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = TRUE
	xenoa_warning = TRUE
	var/list/limbs = list(
		BODY_ZONE_L_ARM = list(/obj/item/bodypart/l_arm/monkey, /obj/item/bodypart/l_arm/alien, /obj/item/bodypart/l_arm/robot),
		BODY_ZONE_R_ARM = list(/obj/item/bodypart/r_arm/monkey, /obj/item/bodypart/r_arm/alien, /obj/item/bodypart/r_arm/robot),
		BODY_ZONE_L_LEG = list(/obj/item/bodypart/l_leg/monkey, /obj/item/bodypart/l_leg/alien, /obj/item/bodypart/l_leg/robot),
		BODY_ZONE_R_LEG = list(/obj/item/bodypart/r_leg/monkey, /obj/item/bodypart/r_leg/alien, /obj/item/bodypart/r_leg/robot),
	)

/datum/xenoartifact_trait/malfunction/scrambled/malfunction_act(list/victims)
	for(var/mob/living/carbon/human/victim in victims)
		var/zone = pick(limbs)
		var/limb_type = pick(limbs[zone])
		var/obj/item/bodypart/new_limb = new limb_type()
		new_limb.replace_limb(victim, TRUE)
		victim.emote("scream")
		to_chat(victim, "<span class='userdanger'>Twoja kończyna nie jest już twoja!</span>")

/// B18 Klaun
/datum/xenoartifact_trait/malfunction/clownish
	label_name = "C.L.F."
	alt_label_name = "Klaunada"
	label_desc = "Clowning Fault: artefakt robi z użytkownika klauna."
	flags = XENOA_BANANIUM_TRAIT | XENOA_PLASMA_TRAIT | XENOA_PEARL_TRAIT
	register_targets = TRUE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/clownish/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		victim.dna?.add_mutation(CLOWNMUT, MUT_OTHER, 3 MINUTES)
		playsound(get_turf(victim), 'sound/items/bikehorn.ogg', 50, TRUE)
		INVOKE_ASYNC(victim, TYPE_PROC_REF(/atom/movable, say), "HONK!")

/// B19 Greg: artefakt-żart przedstawia się wszystkim
/datum/xenoartifact_trait/malfunction/greg
	label_name = "G.R.E.G."
	alt_label_name = "Greg"
	label_desc = "Greg: artefakt uważa, że nazywa się Greg."
	flags = XENOA_BANANIUM_TRAIT | XENOA_BLUESPACE_TRAIT
	rarity = XENOA_TRAIT_WEIGHT_RARE
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/greg/malfunction_act(list/victims)
	var/atom/movable/movable = component_parent.parent
	movable.name = "Greg"
	INVOKE_ASYNC(movable, TYPE_PROC_REF(/atom/movable, say), pick("Jestem Greg.", "Cześć, tu Greg.", "Greg.", "Czy ktoś widział Grega? A, to ja."))

/// B20 Mimik maszyny: ożywia pobliską maszynę lub szafkę
/datum/xenoartifact_trait/malfunction/possessing
	label_name = "M.M.F."
	alt_label_name = "Opętana Maszyna"
	label_desc = "Machine Mimic Fault: artefakt ożywia pobliską maszynę albo szafkę, która atakuje."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	xenoa_warning = TRUE
	var/list/allowed = list(/obj/machinery/vending, /obj/structure/closet, /obj/structure/chair, /obj/structure/table)

/datum/xenoartifact_trait/malfunction/possessing/malfunction_act(list/victims)
	var/list/options = list()
	for(var/obj/thing in range(4, xenoa_turf()))
		if(is_type_in_list(thing, allowed) && !is_type_in_typecache(thing, GLOB.animatable_blacklist))
			options += thing
	if(!length(options))
		return
	var/obj/chosen = pick(options)
	new /mob/living/basic/mimic/copy(get_turf(chosen), chosen, null)

/// B21 Piekielne rozdarcie
/datum/xenoartifact_trait/malfunction/infernal
	label_name = "I.R.F."
	alt_label_name = "Piekielne Rozdarcie"
	label_desc = "Infernal Rift Fault: artefakt otwiera rozdarcie, z którego wychodzą wrogie istoty."
	flags = XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	rarity = XENOA_TRAIT_WEIGHT_RARE
	xenoa_warning = TRUE
	var/list/creatures = list(/mob/living/basic/creature, /mob/living/basic/migo)

/datum/xenoartifact_trait/malfunction/infernal/malfunction_act(list/victims)
	var/turf/center = xenoa_turf()
	for(var/i in 1 to 2)
		var/creature_type = pick(creatures)
		new creature_type(center)
	new /obj/effect/temp_visual/small_smoke/halfsecond(center)
	xenoa_log(null, "otworzył piekielne rozdarcie")

/// B22 Anomalia
/datum/xenoartifact_trait/malfunction/anomalous
	label_name = "A.S.F."
	alt_label_name = "Wyciek Anomalii"
	label_desc = "Anomaly Spawn Fault: artefakt tworzy w pobliżu losową anomalię."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	xenoa_warning = TRUE
	var/list/anomalies = list(/obj/effect/anomaly/flux, /obj/effect/anomaly/grav, /obj/effect/anomaly/pyro, /obj/effect/anomaly/bluespace)

/datum/xenoartifact_trait/malfunction/anomalous/malfunction_act(list/victims)
	var/turf/center = xenoa_turf()
	var/turf/place = get_step(center, pick(GLOB.cardinals))
	if(!isopenturf(place))
		place = center
	var/anomaly_type = pick(anomalies)
	new anomaly_type(place, 1 MINUTES, FALSE)
	xenoa_log(null, "stworzył anomalię [anomaly_type]")

/// B23 Fale grawitacyjne
/datum/xenoartifact_trait/malfunction/quaking
	label_name = "G.W.F."
	alt_label_name = "Fala Grawitacyjna"
	label_desc = "Gravity Wave Fault: artefakt wysyła fale, które odrzucają wszystko wokół."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	xenoa_warning = TRUE

/datum/xenoartifact_trait/malfunction/quaking/malfunction_act(list/victims)
	var/turf/center = xenoa_turf()
	for(var/atom/movable/thing in orange(4, center))
		if(thing.anchored || thing == component_parent.parent || !isturf(thing.loc))
			continue
		if(!isliving(thing) && !isitem(thing))
			continue
		thing.throw_at(get_ranged_target_turf(thing, get_dir(center, thing) || pick(GLOB.alldirs), 3), 3, 2)
	playsound(center, 'sound/effects/bang.ogg', 60, TRUE)

/// B24 Body horror: odrywa kończyny i odrasta nowe (groźne)
/datum/xenoartifact_trait/malfunction/gory
	label_name = "B.H.F."
	alt_label_name = "Rozerwanie Ciała"
	label_desc = "Body Horror Fault: artefakt odrywa istotom wokół kończyny, które zaraz odrastają."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	xenoa_warning = TRUE
	warning_time = 5 SECONDS
	area_range = 2

/datum/xenoartifact_trait/malfunction/gory/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		var/obj/item/bodypart/limb = victim.get_bodypart(pick(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		if(!limb)
			continue
		var/zone = limb.body_zone
		limb.dismember()
		victim.regenerate_limb(zone)
		xenoa_log(victim, "oderwał kończynę")

/// B25 Szkieletyzacja (groźne)
/datum/xenoartifact_trait/malfunction/skeletal
	label_name = "S.K.F."
	alt_label_name = "Szkieletyzacja"
	label_desc = "Skeletonization Fault: artefakt zdziera ciało z dotkniętej istoty. Zostaje żywy szkielet."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	register_targets = TRUE
	xenoa_warning = TRUE
	warning_time = 5 SECONDS

/datum/xenoartifact_trait/malfunction/skeletal/malfunction_act(list/victims)
	for(var/mob/living/carbon/human/victim in victims)
		victim.set_species(/datum/species/skeleton)
		victim.emote("scream")
		xenoa_log(victim, "zamienił w szkielet")

/// B26 Odparowanie: z szansą 25% zamienia użytkownika w popiół (groźne)
/datum/xenoartifact_trait/malfunction/vaporizing
	label_name = "V.P.F."
	alt_label_name = "Odparowanie"
	label_desc = "Vaporization Fault: artefakt czasem natychmiast odparowuje użytkownika."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	register_targets = TRUE
	xenoa_warning = TRUE
	warning_time = 5 SECONDS

/datum/xenoartifact_trait/malfunction/vaporizing/malfunction_act(list/victims)
	for(var/mob/living/victim as anything in victims)
		if(!prob(25))
			to_chat(victim, "<span class='warning'>Przez chwilę czujesz żar na całym ciele, ale nic się nie dzieje.</span>")
			continue
		xenoa_log(victim, "odparował")
		victim.dust(TRUE, TRUE)

/// B27 Cyborgizacja (groźne)
/datum/xenoartifact_trait/malfunction/assimilating
	label_name = "C.A.F."
	alt_label_name = "Asymilacja Cybernetyczna"
	label_desc = "Cybernetic Assimilation Fault: artefakt zamienia dotykającego w cyborga."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	register_targets = TRUE
	xenoa_warning = TRUE
	warning_time = 5 SECONDS

/datum/xenoartifact_trait/malfunction/assimilating/malfunction_act(list/victims)
	for(var/mob/living/carbon/human/victim in victims)
		xenoa_log(victim, "zamienił w cyborga")
		INVOKE_ASYNC(victim, TYPE_PROC_REF(/mob/living/carbon/human, Robotize))
		return

/// B28 Tłuczenie okien (groźne)
/datum/xenoartifact_trait/malfunction/shattering
	label_name = "W.S.F."
	alt_label_name = "Tłuczenie Szyb"
	label_desc = "Window Shatter Fault: artefakt wysyła falę, która tłucze okna wokół."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	xenoa_warning = TRUE
	warning_time = 5 SECONDS

/datum/xenoartifact_trait/malfunction/shattering/malfunction_act(list/victims)
	for(var/obj/structure/window/window in range(5, xenoa_turf()))
		if(prob(75))
			window.take_damage(200)
	xenoa_log(null, "potłukł okna")

/// B29 Kula Tesli na 30 s (groźne)
/datum/xenoartifact_trait/malfunction/energized
	label_name = "T.B.F."
	alt_label_name = "Kula Tesli"
	label_desc = "Tesla Ball Fault: artefakt na chwilę przywołuje kulę energii."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	xenoa_warning = TRUE
	warning_time = 5 SECONDS

/datum/xenoartifact_trait/malfunction/energized/malfunction_act(list/victims)
	var/obj/anomaly/energy_ball/ball = new(xenoa_turf())
	QDEL_IN(ball, 30 SECONDS)
	xenoa_log(null, "przywołał kulę Tesli")
	message_admins("Artefakt przywołał kulę Tesli w [ADMIN_VERBOSEJMP(xenoa_turf())].")

/// B30 Osobliwość na 20 s (groźne)
/datum/xenoartifact_trait/malfunction/collapsing
	label_name = "S.C.F."
	alt_label_name = "Zapaść Osobliwości"
	label_desc = "Singularity Collapse Fault: artefakt na chwilę zapada się w osobliwość."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	xenoa_warning = TRUE
	warning_time = 10 SECONDS
	var/lifetime = 20 SECONDS

/datum/xenoartifact_trait/malfunction/collapsing/malfunction_act(list/victims)
	var/obj/anomaly/singularity/singularity = new(xenoa_turf(), 50)
	QDEL_IN(singularity, lifetime)
	xenoa_log(null, "przywołał osobliwość")
	message_admins("Artefakt przywołał osobliwość w [ADMIN_VERBOSEJMP(xenoa_turf())].")

/// B31 Szara maź: obca fabryka wrogich robotów (groźne)
/datum/xenoartifact_trait/malfunction/replicating
	label_name = "R.G.F."
	alt_label_name = "Szara Maź"
	label_desc = "Replicator Genesis Fault: artefakt przywołuje obcą fabrykę, która produkuje wrogie roboty."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	xenoa_warning = TRUE
	warning_time = 5 SECONDS

/datum/xenoartifact_trait/malfunction/replicating/malfunction_act(list/victims)
	var/turf/place = get_step(xenoa_turf(), pick(GLOB.cardinals))
	if(!isopenturf(place) || is_blocked_turf(place, TRUE))
		place = xenoa_turf()
	var/obj/structure/hivebot_beacon/beacon = new(place)
	beacon.bot_amt = 4
	xenoa_log(null, "przywołał fabrykę robotów")

/// B32 Fala psioniczna: halucynacje wokół (u nas zamiast glimmeru)
/datum/xenoartifact_trait/malfunction/resonating
	label_name = "P.R.F."
	alt_label_name = "Rezonans Psioniczny"
	label_desc = "Psionic Resonance Fault: artefakt wysyła falę psioniczną. Wszyscy wokół zaczynają widzieć rzeczy."
	flags = XENOA_TRAITS_ALL
	xenoa_warning = TRUE
	area_range = 7

/datum/xenoartifact_trait/malfunction/resonating/malfunction_act(list/victims)
	for(var/mob/living/carbon/victim in victims)
		victim.adjust_hallucinations(30 SECONDS)
		to_chat(victim, "<span class='warning'>W głowie dudni ci fala obcych myśli.</span>")

/*
	B33 Bomby z odliczaniem: 30 s, ostrzeżenia co 10 s, rozbrojenie multitoolem (5 s) albo zamknięcie w kontenerze anomalii.
*/
/datum/xenoartifact_trait/malfunction/ticking
	label_name = "T.C.D."
	alt_label_name = "Ładunek z Odliczaniem"
	label_desc = "Timed Countdown Device: artefakt zaczyna odliczanie i po 30 sekundach wypuszcza chmurę chemii. Da się go rozbroić multitoolem."
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	xenoa_warning = TRUE
	warning_time = 1 SECONDS
	var/countdown_timer
	var/seconds_left = 0

/datum/xenoartifact_trait/malfunction/ticking/register_parent(datum/source)
	. = ..()
	if(component_parent?.parent)
		RegisterSignal(component_parent.parent, COMSIG_ATOM_TOOL_ACT(TOOL_MULTITOOL), PROC_REF(on_multitool))

/datum/xenoartifact_trait/malfunction/ticking/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, COMSIG_ATOM_TOOL_ACT(TOOL_MULTITOOL))
	deltimer(countdown_timer)
	return ..()

/datum/xenoartifact_trait/malfunction/ticking/malfunction_act(list/victims)
	if(countdown_timer)
		return
	seconds_left = 30
	tick_down()

/datum/xenoartifact_trait/malfunction/ticking/proc/tick_down()
	countdown_timer = null
	if(!component_parent || component_parent.calcified)
		return
	var/atom/movable/movable = component_parent.parent
	if(seconds_left <= 0)
		if(component_parent.is_contained())
			movable.visible_message("<span class='notice'>[movable] cicho syczy i gaśnie.</span>", allow_inside_usr = TRUE)
		else
			detonate(xenoa_turf())
		component_parent.calcify()
		return
	if(seconds_left % 10 == 0 || seconds_left <= 5)
		movable.visible_message("<span class='danger'>[movable] odlicza: [seconds_left]!</span>", allow_inside_usr = TRUE)
		playsound(get_turf(movable), 'sound/items/timer.ogg', 50, FALSE)
	seconds_left--
	countdown_timer = addtimer(CALLBACK(src, PROC_REF(tick_down)), 1 SECONDS, TIMER_STOPPABLE)

/datum/xenoartifact_trait/malfunction/ticking/proc/on_multitool(datum/source, mob/living/user, obj/item/tool)
	SIGNAL_HANDLER

	if(!countdown_timer)
		return
	INVOKE_ASYNC(src, PROC_REF(disarm), user, tool)
	return COMPONENT_BLOCK_TOOL_ATTACK

/datum/xenoartifact_trait/malfunction/ticking/proc/disarm(mob/living/user, obj/item/tool)
	to_chat(user, "<span class='notice'>Próbujesz rozbroić odliczanie w [component_parent.parent]...</span>")
	if(!tool.use_tool(component_parent.parent, user, 5 SECONDS) || !countdown_timer)
		return
	deltimer(countdown_timer)
	countdown_timer = null
	to_chat(user, "<span class='notice'>Odliczanie zatrzymane.</span>")

/// Właściwy wybuch wariantu
/datum/xenoartifact_trait/malfunction/ticking/proc/detonate(turf/center)
	var/datum/reagents/payload = new(100)
	payload.add_reagent(pick(/datum/reagent/toxin, /datum/reagent/consumable/condensedcapsaicin, /datum/reagent/space_cleaner, /datum/reagent/toxin/itching_powder), 100)
	var/datum/effect_system/smoke_spread/chem/smoke = new
	smoke.set_up(payload, 4, center)
	smoke.start()
	qdel(payload)

/datum/xenoartifact_trait/malfunction/ticking/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("wypuścić chmurę chemii"), XENOA_TRAIT_HINT_TRIGGER("multitool (rozbrajanie)"))

/datum/xenoartifact_trait/malfunction/ticking/biological
	label_name = "T.C.D. Δ"
	alt_label_name = "Ładunek z Odliczaniem Δ"
	label_desc = "Timed Countdown Device Δ: artefakt odlicza 30 sekund i rozsiewa chorobę wokół."

/datum/xenoartifact_trait/malfunction/ticking/biological/detonate(turf/center)
	for(var/mob/living/carbon/victim in range(5, center))
		victim.ForceContractDisease(new /datum/disease/flu(), FALSE, TRUE)

/datum/xenoartifact_trait/malfunction/ticking/biological/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("rozsiać chorobę"), XENOA_TRAIT_HINT_TRIGGER("multitool (rozbrajanie)"))

/datum/xenoartifact_trait/malfunction/ticking/radioactive
	label_name = "T.C.D. Σ"
	alt_label_name = "Ładunek z Odliczaniem Σ"
	label_desc = "Timed Countdown Device Σ: artefakt odlicza 30 sekund i wysyła silną falę promieniowania."

/datum/xenoartifact_trait/malfunction/ticking/radioactive/detonate(turf/center)
	radiation_pulse(component_parent.parent, max_range = 7, threshold = RAD_MEDIUM_INSULATION, intensity = 100)

/datum/xenoartifact_trait/malfunction/ticking/radioactive/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("napromieniować otoczenie"), XENOA_TRAIT_HINT_TRIGGER("multitool (rozbrajanie)"))

/datum/xenoartifact_trait/malfunction/ticking/transmuting
	label_name = "T.C.D. Ω"
	alt_label_name = "Ładunek z Odliczaniem Ω"
	label_desc = "Timed Countdown Device Ω: artefakt odlicza 30 sekund i zamienia ściany wokół w inny materiał."
	flags = XENOA_TRAITS_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS
	var/list/wall_types = list(/turf/closed/wall/mineral/gold, /turf/closed/wall/mineral/silver, /turf/closed/wall/mineral/plasma, /turf/closed/wall/mineral/wood, /turf/closed/wall/mineral/sandstone)

/datum/xenoartifact_trait/malfunction/ticking/transmuting/detonate(turf/center)
	var/new_type = pick(wall_types)
	for(var/turf/closed/wall/wall in range(3, center))
		if(istype(get_area(wall), /area/shuttle))
			continue
		wall.ChangeTurf(new_type)
	xenoa_log(null, "przemienił ściany")

/datum/xenoartifact_trait/malfunction/ticking/transmuting/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("przemienić ściany"), XENOA_TRAIT_HINT_TRIGGER("multitool (rozbrajanie)"))

/datum/xenoartifact_trait/malfunction/ticking/devastating
	label_name = "T.C.D. Ψ"
	alt_label_name = "Ładunek z Odliczaniem Ψ"
	label_desc = "Timed Countdown Device Ψ: artefakt odlicza 30 sekund i wybucha z ogromną siłą."
	flags = XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS

/datum/xenoartifact_trait/malfunction/ticking/devastating/detonate(turf/center)
	xenoa_log(null, "wybuchł (dewastująco)")
	explosion(center, 1, 3, 6, 6)

/datum/xenoartifact_trait/malfunction/ticking/devastating/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("wybuchnąć z ogromną siłą"), XENOA_TRAIT_HINT_TRIGGER("multitool (rozbrajanie)"))

/datum/xenoartifact_trait/malfunction/ticking/black_hole
	label_name = "T.C.D. Φ"
	alt_label_name = "Ładunek z Odliczaniem Φ"
	label_desc = "Timed Countdown Device Φ: artefakt odlicza 30 sekund i zapada się w czarną dziurę na kilka sekund."
	flags = XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	rarity = XENOA_TRAIT_WEIGHT_DANGEROUS

/datum/xenoartifact_trait/malfunction/ticking/black_hole/detonate(turf/center)
	var/obj/anomaly/singularity/singularity = new(center, 50)
	QDEL_IN(singularity, 10 SECONDS)
	xenoa_log(null, "zapadł się w czarną dziurę")
	message_admins("Artefakt zapadł się w czarną dziurę w [ADMIN_VERBOSEJMP(center)].")

/datum/xenoartifact_trait/malfunction/ticking/black_hole/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_TWIN, XENOA_TRAIT_HINT_TWIN_VARIANT("zapaść się w czarną dziurę"), XENOA_TRAIT_HINT_TRIGGER("multitool (rozbrajanie)"))
