/*
	Zbieracz efektów, baterie anomalii i utylizator (nauka, PR A, XA1)

	Pomysł: Exotic Particle Harvester, anomaly battery i anomaly power utilizer z Baystation/CHOMPStation.
	U nas bez okien TGUI: zbieracz jest stołem, na którym kładzie się artefakt, a baterię wkłada się ręką.
	Zbieracz KOPIUJE główny efekt artefaktu do baterii, a oryginał traci stabilność (D17). Drugi zbiór z tego
	samego artefaktu go zwapnia, więc jeden artefakt nie jest nieskończonym źródłem.
	Utylizator odpala efekt z baterii z ręki, tylko z bliska. Efekty-bronie (pociski, EMP, prąd, ogień, groźne
	i najrzadsze cechy) nie dają się zebrać.
*/

///Cecha, którą artefakt już raz oddał zbieraczowi
#define TRAIT_XENOA_HARVESTED "xenoa_harvested"

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Bateria anomalii: trzyma kopię jednego efektu i kilka ładunków. Cztery poziomy.
*/
/obj/item/xenoa_battery
	name = "bateria anomalii"
	desc = "Ekranowane ogniwo, które przechowuje kopię efektu artefaktu. Ładuje się w zbieraczu efektów, a zużywa w utylizatorze."
	icon = 'icons/obj/power.dmi'
	icon_state = "cell"
	color = "#c9a0ff"
	w_class = WEIGHT_CLASS_SMALL
	///Ile ładunków mieści bateria
	var/max_charges = 3
	///Ile ładunków zostało
	var/charges = 0
	///Typ zapisanej cechy
	var/datum/xenoartifact_trait/stored_trait
	///Siła efektu przepisana z artefaktu
	var/stored_strength = XENOA_TRAIT_STRENGTH_NORMAL

/obj/item/xenoa_battery/examine(mob/user)
	. = ..()
	if(stored_trait)
		. += "<span class='notice'>Zapisany efekt: [initial(stored_trait.label_name)]. Ładunki: [charges]/[max_charges].</span>"
	else
		. += "<span class='notice'>Bateria jest pusta. Ładunki: [max_charges].</span>"

/// Zapisuje kopię cechy w baterii
/obj/item/xenoa_battery/proc/store(datum/xenoartifact_trait/trait_type, strength)
	stored_trait = trait_type
	stored_strength = strength
	charges = max_charges

/obj/item/xenoa_battery/advanced
	name = "zaawansowana bateria anomalii"
	icon_state = "hcell"
	max_charges = 6

/obj/item/xenoa_battery/super
	name = "superbateria anomalii"
	icon_state = "scell"
	max_charges = 10

/obj/item/xenoa_battery/bluespace
	name = "bluespace'owa bateria anomalii"
	icon_state = "bscell"
	max_charges = 15

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Zbieracz efektów: artefakt na stole, bateria w środku, przycisk zbiera efekt.
*/
/obj/machinery/xenoarchaeology_machine/harvester
	name = "zbieracz efektów"
	desc = "Stół z cewkami, który odczytuje główny efekt leżącego na nim artefaktu i zapisuje jego kopię w baterii anomalii. Artefakt płaci za to stabilnością."
	icon_state = "calibrator"
	color = "#b89cff"
	density = TRUE
	circuit = /obj/item/circuitboard/machine/xenoarchaeology_machine/harvester
	///Włożona bateria
	var/obj/item/xenoa_battery/battery
	///O ile rośnie niestabilność artefaktu po zbiorze
	var/instability_cost = 40

/obj/machinery/xenoarchaeology_machine/harvester/Destroy()
	if(battery)
		battery.forceMove(drop_location())
		battery = null
	return ..()

/obj/machinery/xenoarchaeology_machine/harvester/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Połóż artefakt na stole i włóż baterię anomalii, potem użyj zbieracza. Kliknij [user.secondary_click_text()], aby wyjąć baterię.</span>"
	if(battery)
		. += "<span class='notice'>W środku: [battery].</span>"

/obj/machinery/xenoarchaeology_machine/harvester/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/xenoa_battery) && !user.combat_mode)
		if(battery)
			to_chat(user, "<span class='warning'>W [src] jest już bateria.</span>")
			return
		if(!user.transferItemToLoc(I, src))
			return
		battery = I
		to_chat(user, "<span class='notice'>Wkładasz [I] do [src].</span>")
		playsound(src, 'sound/machines/click.ogg', 40, TRUE)
		return
	return ..()

//Bateria, która opuściła zbieracz inną drogą (zniszczenie, wybuch), nie zostaje w zmiennej
/obj/machinery/xenoarchaeology_machine/harvester/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == battery)
		battery = null

/obj/machinery/xenoarchaeology_machine/harvester/alt_activate_machine(mob/user)
	if(!battery)
		return
	var/obj/item/xenoa_battery/old = battery
	old.forceMove(drop_location())
	user?.put_in_hands(old)
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)

/obj/machinery/xenoarchaeology_machine/harvester/activate_machine()
	if(machine_stat & (NOPOWER|BROKEN))
		return
	harvest()

/// Kopiuje główny efekt pierwszego artefaktu na stole do baterii. Zwraca typ zebranej cechy albo null.
/obj/machinery/xenoarchaeology_machine/harvester/proc/harvest()
	if(!battery)
		say("Brak baterii anomalii!")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return
	var/datum/component/xenoartifact/artifact_component
	for(var/atom/movable/thing in get_target())
		artifact_component = thing.GetComponent(/datum/component/xenoartifact)
		if(artifact_component)
			break
	if(!artifact_component)
		say("Nie wykryto artefaktu!")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return
	if(artifact_component.calcified)
		say("Artefakt jest zwapniony, nie ma czego zebrać.")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return
	var/datum/xenoartifact_trait/major/found
	for(var/datum/xenoartifact_trait/major/trait in artifact_component.traits_catagories[TRAIT_PRIORITY_MAJOR])
		if(xenoa_harvestable(trait.type))
			found = trait
			break
	if(!found)
		say("Tego efektu nie da się bezpiecznie zebrać.")
		playsound(src, 'sound/machines/uplinkerror.ogg', 50, TRUE)
		return
	battery.store(found.type, artifact_component.trait_strength)
	say("Zapisano efekt: [found.label_name].")
	playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
	//D17: oryginał traci stabilność, a drugi zbiór go zwapnia
	var/atom/movable/artifact = artifact_component.parent
	if(HAS_TRAIT(artifact, TRAIT_XENOA_HARVESTED))
		artifact.visible_message("<span class='warning'>[artifact] pęka i szarzeje. Nic już z niego nie zostało.</span>")
		artifact_component.calcify()
	else
		ADD_TRAIT(artifact, TRAIT_XENOA_HARVESTED, REF(src))
		artifact_component.instability += instability_cost
		artifact_component.handle_malfunctions(FALSE)
	return found.type

/// Czy cechę wolno zebrać do baterii: bez broni, bez groźnych i najrzadszych cech
/proc/xenoa_harvestable(datum/xenoartifact_trait/trait_type)
	var/static/list/forbidden = typecacheof(list(
		/datum/xenoartifact_trait/major/projectile,
		/datum/xenoartifact_trait/major/emp,
		/datum/xenoartifact_trait/major/shock,
		/datum/xenoartifact_trait/major/combusting,
		/datum/xenoartifact_trait/major/timestop,
		/datum/xenoartifact_trait/major/defending,
		//Bronie z bliska: utylizator nie może być pałką
		/datum/xenoartifact_trait/major/harming,
		/datum/xenoartifact_trait/major/leeching,
		/datum/xenoartifact_trait/major/bloodletting,
		/datum/xenoartifact_trait/major/stunning,
		/datum/xenoartifact_trait/major/petrifying,
		/datum/xenoartifact_trait/major/blinding,
		/datum/xenoartifact_trait/major/scrambling,
		/datum/xenoartifact_trait/major/repairing/corroding,
		/datum/xenoartifact_trait/major/cursing,
		//Wytwórcy wartości: utylizator przy każdym włożeniu baterii buduje cechę od nowa, więc limity „raz na artefakt” by się zerowały
		/datum/xenoartifact_trait/major/mitotic,
		/datum/xenoartifact_trait/major/materializing,
		/datum/xenoartifact_trait/major/sacrificial,
		/datum/xenoartifact_trait/major/gilding,
		/datum/xenoartifact_trait/major/appraising,
	))
	if(!ispath(trait_type, /datum/xenoartifact_trait/major))
		return FALSE
	if(forbidden[trait_type])
		return FALSE
	return initial(trait_type.rarity) > XENOA_TRAIT_WEIGHT_DANGEROUS

/obj/item/circuitboard/machine/xenoarchaeology_machine/harvester
	name = "zbieracz efektów (płytka maszyny)"
	build_path = /obj/machinery/xenoarchaeology_machine/harvester
	req_components = list(/obj/item/stock_parts/scanning_module = 1, /obj/item/stock_parts/capacitor = 2, /obj/item/stack/ore/bluespace_crystal = 2)

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
/*
	Utylizator: odpala efekt z baterii z bliska. Pod spodem nosi komponent artefaktu z jedną cechą.
*/
/obj/item/xenoa_utilizer
	name = "utylizator anomalii"
	desc = "Ręczny emiter, który odtwarza efekt zapisany w baterii anomalii. Działa tylko z bliska."
	icon = 'icons/obj/device.dmi'
	icon_state = "adv_spectrometer"
	color = "#d2b8ff"
	w_class = WEIGHT_CLASS_SMALL
	force = 0
	///Włożona bateria
	var/obj/item/xenoa_battery/battery

/obj/item/xenoa_utilizer/Initialize(mapload)
	. = ..()
	//Utylizator nie jest artefaktem dla maszyn pracowni
	ADD_TRAIT(src, TRAIT_ARTIFACT_IGNORE, INNATE_TRAIT)

/obj/item/xenoa_utilizer/Destroy()
	QDEL_NULL(battery)
	return ..()

/obj/item/xenoa_utilizer/examine(mob/user)
	. = ..()
	if(battery)
		. += "<span class='notice'>W środku: [battery]. Ładunki: [battery.charges]/[battery.max_charges].</span>"
	. += "<span class='notice'>Użyj na celu z bliska albo w dłoni, aby trafić siebie. Kliknij z Alt, aby wyjąć baterię.</span>"

/obj/item/xenoa_utilizer/attackby(obj/item/I, mob/living/user, params)
	if(!istype(I, /obj/item/xenoa_battery))
		return ..()
	if(battery)
		to_chat(user, "<span class='warning'>W [src] jest już bateria.</span>")
		return
	if(!user.transferItemToLoc(I, src))
		return
	battery = I
	rebuild_effect()
	to_chat(user, "<span class='notice'>Wkładasz [I] do [src].</span>")
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)

/obj/item/xenoa_utilizer/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == battery)
		battery = null
		if(!QDELETED(src))
			rebuild_effect()

/obj/item/xenoa_utilizer/AltClick(mob/user)
	if(!battery || !user.canUseTopic(src, BE_CLOSE, FALSE, NO_TK))
		return ..()
	var/obj/item/xenoa_battery/old = battery
	old.forceMove(drop_location())
	user.put_in_hands(old)
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)

/// Nakłada komponent artefaktu z cechą z baterii (bez aktywatorów, bez losowych cech)
/obj/item/xenoa_utilizer/proc/rebuild_effect()
	var/datum/component/xenoartifact/old_component = GetComponent(/datum/component/xenoartifact)
	if(old_component)
		qdel(old_component)
	if(!battery?.stored_trait)
		return
	var/datum/component/xenoartifact/artifact_component = AddComponent(/datum/component/xenoartifact, XENOA_BLUESPACE, list(battery.stored_trait), FALSE, FALSE, FALSE)
	artifact_component.trait_strength = battery.stored_strength
	//Utylizator nie łapie usterek od używania
	artifact_component.calibrated = TRUE

/obj/item/xenoa_utilizer/attack(mob/living/M, mob/living/user, params)
	if(user.combat_mode)
		return ..()
	use_on(M, user)

/obj/item/xenoa_utilizer/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag || isliving(target) || target == src)
		return
	use_on(target, user)

/obj/item/xenoa_utilizer/attack_self(mob/user, modifiers)
	use_on(user, user)

/// Odpala zapisany efekt na celu. Zwraca TRUE, jeśli efekt zadziałał.
/obj/item/xenoa_utilizer/proc/use_on(atom/target, mob/user)
	var/datum/component/xenoartifact/artifact_component = GetComponent(/datum/component/xenoartifact)
	if(!battery?.charges || !artifact_component)
		balloon_alert(user, "brak ładunku")
		playsound(src, 'sound/machines/buzz-sigh.ogg', 30, TRUE)
		return FALSE
	if(artifact_component.use_cooldown_timer)
		balloon_alert(user, "ładuje się")
		return FALSE
	artifact_component.register_target(target)
	if(!(target in artifact_component.targets))
		balloon_alert(user, "efekt nie sięga")
		return FALSE
	battery.charges--
	log_game("[key_name(user)] użył utylizatora anomalii z efektem [battery.stored_trait] na [target] w [AREACOORD(target)]")
	artifact_component.trigger(TRUE)
	if(!battery.charges)
		balloon_alert(user, "bateria wyczerpana")
	return TRUE

// ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
// Projekty w protolacie i płytka zbieracza

/datum/design/board/xenoa_harvester
	name = "Projekt maszyny (zbieracz efektów)"
	desc = "Płytka drukowana: zbieracz efektów."
	id = "xenoa_harvester"
	build_path = /obj/item/circuitboard/machine/xenoarchaeology_machine/harvester
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/xenoa_utilizer
	name = "Utylizator anomalii"
	desc = "Ręczny emiter efektów z baterii anomalii."
	id = "xenoa_utilizer"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 2000, /datum/material/glass = 1000, /datum/material/silver = 1000)
	build_path = /obj/item/xenoa_utilizer
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/xenoa_battery
	name = "Bateria anomalii"
	desc = "Ogniwo na kopię efektu artefaktu, 3 ładunki."
	id = "xenoa_battery"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500)
	build_path = /obj/item/xenoa_battery
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/design/xenoa_battery/advanced
	name = "Zaawansowana bateria anomalii"
	desc = "Ogniwo na kopię efektu artefaktu, 6 ładunków."
	id = "xenoa_battery_advanced"
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500, /datum/material/silver = 500)
	build_path = /obj/item/xenoa_battery/advanced

/datum/design/xenoa_battery/super
	name = "Superbateria anomalii"
	desc = "Ogniwo na kopię efektu artefaktu, 10 ładunków."
	id = "xenoa_battery_super"
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500, /datum/material/gold = 500, /datum/material/plasma = 500)
	build_path = /obj/item/xenoa_battery/super

/datum/design/xenoa_battery/bluespace
	name = "Bluespace'owa bateria anomalii"
	desc = "Ogniwo na kopię efektu artefaktu, 15 ładunków."
	id = "xenoa_battery_bluespace"
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500, /datum/material/diamond = 300, /datum/material/bluespace = 300)
	build_path = /obj/item/xenoa_battery/bluespace

// dopisane, żeby zmiany upstreamu w węźle anomalii nadal działały
/datum/techweb_node/anomaly/New()
	. = ..()
	design_ids += list("xenoa_harvester", "xenoa_utilizer", "xenoa_battery", "xenoa_battery_advanced", "xenoa_battery_super", "xenoa_battery_bluespace")

#undef TRAIT_XENOA_HARVESTED
