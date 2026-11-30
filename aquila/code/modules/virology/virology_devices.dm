// AQUILA - urządzenia wirusologii: Okulary patologiczne, mata Vitals Scanning Pad, Antibody Analyser (ExoNet) i Antibody Extractor

// ---------------------------------------------------------------------------
// 1. Pathology Glasses (okulary pokazujące chmury patogenów + HUD medyczny)
// ---------------------------------------------------------------------------

/obj/item/clothing/glasses/hud/health/pathology
	name = "okulary patologiczne"
	desc = "Specjalistyczne okulary wirusologa z HUD-em medycznym i filtrem spektralnym ujawniającym niewidzialne chmury patogenów."
	icon_state = "healthhud"
	color = "#7dffb3"
	invis_view = SEE_INVISIBLE_PATHOGEN
	hud_type = DATA_HUD_MEDICAL_ADVANCED
	hud_trait = list(TRAIT_MEDICAL_HUD, TRAIT_PATHOGEN_VISION)
	glass_colour_type = /datum/client_colour/glass_colour/lightgreen

/datum/design/pathology_glasses
	name = "Okulary patologiczne"
	desc = "HUD medyczny z filtrem uwidaczniającym dryfujące chmury patogenów."
	id = "pathology_glasses"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 500, /datum/material/glass = 600, /datum/material/silver = 200, /datum/material/copper = 250)
	build_path = /obj/item/clothing/glasses/hud/health/pathology
	category = list("Equipment", "Medical Designs")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL | DEPARTMENTAL_FLAG_SCIENCE

// ---------------------------------------------------------------------------
// 2. Vitals Scanning Pad (mata podłogowa śluzy wyświetlająca maptext parametrów)
// ---------------------------------------------------------------------------

/obj/effect/abstract/vitals_readout
	name = "odczyt parametrów życiowych"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	layer = FLY_LAYER
	pixel_y = 26

/obj/effect/abstract/vitals_readout/Initialize(mapload, readout_text)
	. = ..()
	if(readout_text)
		maptext = MAPTEXT(readout_text)
		maptext_width = 160
		maptext_height = 64
		maptext_x = -64
	QDEL_IN(src, 3.5 SECONDS)

/obj/machinery/vitals_scanning_pad
	name = "mata skanująca parametry życiowe"
	desc = "Płaska mata medyczna montowana w przejściach śluzy. Po przejściu wyświetla nad postacią HP, natlenienie, toksyny i wykryte infekcje."
	icon = 'icons/obj/telescience.dmi'
	icon_state = "pad-idle"
	density = FALSE
	anchored = TRUE
	layer = LOW_OBJ_LAYER
	idle_power_usage = 15
	active_power_usage = 50
	circuit = /obj/item/circuitboard/machine/vitals_scanning_pad
	var/last_scan_text = ""
	var/scan_cooldown = 0

/obj/machinery/vitals_scanning_pad/Initialize(mapload)
	. = ..()
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)
	AddElement(/datum/element/connect_loc, loc_connections)
	update_appearance()

/obj/machinery/vitals_scanning_pad/update_icon_state()
	icon_state = powered() ? "pad-idle" : "pad-idle-o"
	return ..()

/obj/machinery/vitals_scanning_pad/examine(mob/user)
	. = ..()
	if(last_scan_text)
		. += "<span class='notice'>Ostatni odczyt z maty: [last_scan_text]</span>"

/obj/machinery/vitals_scanning_pad/proc/on_entered(datum/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(isliving(arrived))
		scan_mob(arrived)

/obj/machinery/vitals_scanning_pad/proc/scan_mob(mob/living/target)
	if(QDELETED(target) || (machine_stat & (BROKEN | NOPOWER)))
		return null
	if(world.time < scan_cooldown)
		return null
	scan_cooldown = world.time + 1 SECONDS

	var/hp_pct = target.stat == DEAD ? 0 : clamp(round(target.health / max(1, target.maxHealth) * 100), 0, 100)
	var/oxy = round(target.getOxyLoss())
	var/tox = round(target.getToxLoss())
	var/visible_infections = 0
	for(var/datum/disease/D as anything in target.diseases)
		if(!(D.visibility_flags & HIDDEN_SCANNER))
			visible_infections++

	var/color_hex = "#70ff90"
	if(target.stat == DEAD || hp_pct < 30 || visible_infections > 0)
		color_hex = "#ff6666"
	else if(hp_pct < 75 || tox > 15 || oxy > 15)
		color_hex = "#ffd066"

	var/inf_badge = visible_infections > 0 ? "<br>WIRUS ([visible_infections])" : ""
	var/summary = "HP: [hp_pct]% | O2: -[oxy] | TOX: [tox][visible_infections ? " | WIRUS x[visible_infections]" : ""]"
	last_scan_text = "[target.name] — [summary]"

	var/formatted = "<div align='center' style='font-size:6pt;color:[color_hex];text-shadow:-1px -1px 0 #000,1px -1px 0 #000,-1px 1px 0 #000,1px 1px 0 #000;'><b>[hp_pct]% HP</b><br>O2:-[oxy] TOX:[tox][inf_badge]</div>"
	new /obj/effect/abstract/vitals_readout(get_turf(src), formatted)
	use_power(active_power_usage)
	return summary

/obj/machinery/vitals_scanning_pad/attackby(obj/item/I, mob/user, params)
	if(default_deconstruction_screwdriver(user, "pad-idle-o", "pad-idle", I))
		return TRUE
	if(default_deconstruction_crowbar(I))
		return TRUE
	return ..()

/obj/machinery/vitals_scanning_pad/wrench_act(mob/living/user, obj/item/I)
	default_unfasten_wrench(user, I)
	return TRUE

/obj/item/circuitboard/machine/vitals_scanning_pad
	name = "płyta maszyny (Mata Vitals Scanning Pad)"
	build_path = /obj/machinery/vitals_scanning_pad
	req_components = list(/obj/item/stock_parts/scanning_module = 1, /obj/item/stock_parts/micro_laser = 1)

/datum/design/board/vitals_scanning_pad
	name = "Projekt maszyny (Mata Vitals Scanning Pad)"
	desc = "Pozwala zbudować matę podłogową do błyskawicznego skanu parametrów życiowych."
	id = "vitals_scanning_pad"
	build_path = /obj/item/circuitboard/machine/vitals_scanning_pad
	category = list("Medical Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

// ---------------------------------------------------------------------------
// 3. Antibody Analyser (analiza przeciwciał i sprzedaż próbek na ExoNet)
// ---------------------------------------------------------------------------

/obj/machinery/antibody_analyser
	name = "analizator przeciwciał ExoNet"
	desc = "Urządzenie laboratoryjne badające przeciwciała we krwi lub szczepionkach i wysyłające ich sekwencje na giełdę ExoNet za punkty Cargo i budżet Medbay."
	icon = 'icons/obj/machines/research.dmi'
	icon_state = "d_analyzer"
	color = "#99f5c8"
	density = TRUE
	anchored = TRUE
	idle_power_usage = 25
	active_power_usage = 150
	circuit = /obj/item/circuitboard/machine/antibody_analyser
	var/obj/item/reagent_containers/loaded_beaker
	var/last_status = "Włóż zlewkę lub fiolkę z krwią albo szczepionką."

/obj/machinery/antibody_analyser/Destroy()
	QDEL_NULL(loaded_beaker)
	return ..()

/obj/machinery/antibody_analyser/examine(mob/user)
	. = ..()
	if(loaded_beaker)
		. += "<span class='notice'>W środku znajduje się [loaded_beaker]. Kliknij PPM, aby wysunąć.</span>"

/obj/machinery/antibody_analyser/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	eject_beaker()
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/antibody_analyser/proc/eject_beaker()
	if(!loaded_beaker)
		return
	loaded_beaker.forceMove(drop_location())
	loaded_beaker = null
	SStgui.update_uis(src)

/obj/machinery/antibody_analyser/attackby(obj/item/I, mob/user, params)
	if(default_deconstruction_screwdriver(user, "d_analyzer", "d_analyzer", I))
		return TRUE
	if(default_deconstruction_crowbar(I))
		eject_beaker()
		return TRUE
	if(istype(I, /obj/item/reagent_containers) && !(I.item_flags & ABSTRACT) && I.is_open_container())
		if(loaded_beaker)
			to_chat(user, "<span class='warning'>W urządzeniu jest już pojemnik!</span>")
			return TRUE
		if(!user.transferItemToLoc(I, src))
			return TRUE
		loaded_beaker = I
		to_chat(user, "<span class='notice'>Umieszczasz [I] w analizatorze przeciwciał.</span>")
		SStgui.update_uis(src)
		return TRUE
	return ..()

/obj/machinery/antibody_analyser/wrench_act(mob/living/user, obj/item/I)
	default_unfasten_wrench(user, I)
	return TRUE

/obj/machinery/antibody_analyser/proc/get_detected_ids()
	var/list/ids = list()
	if(!loaded_beaker?.reagents)
		return ids
	var/datum/reagent/blood/B = locate() in loaded_beaker.reagents.reagent_list
	if(B && islist(B.data["resistances"]))
		for(var/id in B.data["resistances"])
			ids |= id
	var/datum/reagent/vaccine/V = locate() in loaded_beaker.reagents.reagent_list
	if(V && islist(V.data))
		for(var/id in V.data)
			ids |= id
	return ids

/obj/machinery/antibody_analyser/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AntibodyAnalyser")
		ui.open()

/obj/machinery/antibody_analyser/ui_data(mob/user)
	var/list/data = list(
		"has_beaker" = !!loaded_beaker,
		"beaker_name" = loaded_beaker ? loaded_beaker.name : null,
		"last_status" = last_status,
		"antibodies" = list(),
		"sold_total" = length(GLOB.aquila_sold_antibodies),
	)
	for(var/id in get_detected_ids())
		var/datum/disease/D = SSdisease.archive_diseases[id]
		var/already_sold = !!(id in GLOB.aquila_sold_antibodies)
		data["antibodies"] += list(list(
			"id" = id,
			"name" = D ? D.name : id,
			"danger" = D ? D.danger : "Unknown",
			"sold" = already_sold,
			"sold_value" = already_sold ? GLOB.aquila_sold_antibodies[id] : 0,
		))
	return data

/obj/machinery/antibody_analyser/ui_act(action, params)
	if(..())
		return
	switch(action)
		if("eject")
			eject_beaker()
			return TRUE
		if("export_exonet")
			var/id = params["id"]
			if(!(id in get_detected_ids()))
				last_status = "Wybrane przeciwciało nie znajduje się w załadowanym pojemniku."
				return TRUE
			var/list/res = aquila_export_antibody_exonet(id)
			if(res["ok"])
				last_status = "Sprzedano na ExoNet „[res["name"]]” za [res["payout"]] kr. ([res["cargo_cut"]] kr. Cargo / [res["med_cut"]] kr. Medbay)."
				playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
				use_power(active_power_usage)
			else
				last_status = res["error"]
			return TRUE
		if("print_vaccine")
			var/id = params["id"]
			if(!(id in get_detected_ids()))
				last_status = "Brak wybranego przeciwciała w pojemniku."
				return TRUE
			var/datum/disease/D = SSdisease.archive_diseases[id]
			var/obj/item/reagent_containers/glass/bottle/B = new(drop_location())
			B.name = "butelka ze szczepionką: [D ? D.name : id]"
			B.reagents.add_reagent(/datum/reagent/vaccine, 15, list(id))
			last_status = "Wydrukowano butelkę ze szczepionką: [D ? D.name : id]."
			playsound(src, 'sound/machines/ping.ogg', 40, TRUE)
			use_power(active_power_usage)
			return TRUE

/obj/item/circuitboard/machine/antibody_analyser
	name = "płyta maszyny (Analizator przeciwciał ExoNet)"
	build_path = /obj/machinery/antibody_analyser
	req_components = list(/obj/item/stock_parts/scanning_module = 1, /obj/item/stock_parts/manipulator = 1)

/datum/design/board/antibody_analyser
	name = "Projekt maszyny (Analizator przeciwciał ExoNet)"
	desc = "Pozwala zbudować analizator wysyłający przeciwciała na giełdę ExoNet."
	id = "antibody_analyser"
	build_path = /obj/item/circuitboard/machine/antibody_analyser
	category = list("Medical Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL | DEPARTMENTAL_FLAG_SCIENCE

// ---------------------------------------------------------------------------
// 4. Antibody Extractor (pobór przeciwciał bezpośrednio od żywego dawcy)
// ---------------------------------------------------------------------------

/obj/machinery/antibody_extractor
	name = "ekstraktor przeciwciał"
	desc = "Maszyna kliniczna pobierająca oczyszczone przeciwciała od żywego dawcy znajdującego się w pobliżu do zlewki ze szczepionką."
	icon = 'icons/obj/machines/biogenerator.dmi'
	icon_state = "biogen-stand"
	color = "#bfe6ff"
	density = TRUE
	anchored = TRUE
	idle_power_usage = 25
	active_power_usage = 120
	circuit = /obj/item/circuitboard/machine/antibody_extractor
	var/obj/item/reagent_containers/loaded_container
	var/list/donor_cooldowns = list()

/obj/machinery/antibody_extractor/Destroy()
	QDEL_NULL(loaded_container)
	return ..()

/obj/machinery/antibody_extractor/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Włóż zlewkę i użyj ręką albo przeciągnij żywego dawcę na maszynę (wymaga bezpiecznego poziomu krwi i obecnych odporności).</span>"
	if(loaded_container)
		. += "<span class='notice'>Załadowany pojemnik: [loaded_container]. Kliknij PPM, aby wysunąć.</span>"

/obj/machinery/antibody_extractor/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	if(loaded_container)
		loaded_container.forceMove(drop_location())
		loaded_container = null
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/antibody_extractor/MouseDrop_T(atom/movable/dropping, mob/user)
	. = ..()
	if(ishuman(dropping) && user.canUseTopic(src, !issilicon(user)))
		extract_from_donor(dropping, user)
		return TRUE

/obj/machinery/antibody_extractor/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/candidate
	for(var/mob/living/carbon/human/H in orange(1, src))
		if(H.stat != DEAD && length(H.disease_resistances))
			candidate = H
			break
	if(!candidate)
		to_chat(user, "<span class='warning'>W sąsiedztwie maszyny nie ma żywego dawcy z nabytymi przeciwciałami.</span>")
		return
	extract_from_donor(candidate, user)

/obj/machinery/antibody_extractor/attackby(obj/item/I, mob/user, params)
	if(default_deconstruction_screwdriver(user, "biogen-stand", "biogen-stand", I))
		return TRUE
	if(default_deconstruction_crowbar(I))
		if(loaded_container)
			loaded_container.forceMove(drop_location())
			loaded_container = null
		return TRUE
	if(istype(I, /obj/item/reagent_containers) && !(I.item_flags & ABSTRACT) && I.is_open_container())
		if(loaded_container)
			to_chat(user, "<span class='warning'>W ekstraktorze znajduje się już pojemnik!</span>")
			return TRUE
		if(!user.transferItemToLoc(I, src))
			return TRUE
		loaded_container = I
		to_chat(user, "<span class='notice'>Wkładasz [I] do ekstraktora przeciwciał.</span>")
		return TRUE
	return ..()

/obj/machinery/antibody_extractor/wrench_act(mob/living/user, obj/item/I)
	default_unfasten_wrench(user, I)
	return TRUE

/// Pobiera niewielką objętość krwi od żywego dawcy i wytwarza roztwór przeciwciał w pojemniku
/obj/machinery/antibody_extractor/proc/extract_from_donor(mob/living/carbon/human/donor, mob/user = null)
	if(!istype(donor) || donor.stat == DEAD)
		if(user)
			to_chat(user, "<span class='warning'>Dawca musi żyć, aby pobrać aktywne przeciwciała!</span>")
		return FALSE
	if(!loaded_container || !loaded_container.reagents)
		if(user)
			to_chat(user, "<span class='warning'>Najpierw załaduj do ekstraktora pustą zlewkę lub butelkę!</span>")
		return FALSE
	if(!length(donor.disease_resistances))
		if(user)
			to_chat(user, "<span class='warning'>[donor] nie posiada jeszcze nabytych przeciwciał do pobrania.</span>")
		return FALSE
	if(donor.blood_volume < BLOOD_VOLUME_SAFE)
		if(user)
			to_chat(user, "<span class='danger'>Poziom krwi [donor] jest zbyt niski na bezpieczne pobranie!</span>")
		return FALSE

	var/ref_key = REF(donor)
	if((donor_cooldowns[ref_key] || 0) > world.time)
		if(user)
			to_chat(user, "<span class='warning'>Układ odpornościowy [donor] potrzebuje chwili na regenerację przeciwciał.</span>")
		return FALSE

	donor.blood_volume = max(0, donor.blood_volume - 15)
	donor_cooldowns[ref_key] = world.time + 60 SECONDS
	loaded_container.reagents.add_reagent(/datum/reagent/vaccine, 10, donor.disease_resistances.Copy())
	use_power(active_power_usage)
	if(user)
		to_chat(user, "<span class='notice'>Pobrano [length(donor.disease_resistances)] przeciwciał od [donor] do [loaded_container].</span>")
	to_chat(donor, "<span class='warning'>Czujesz lekkie ukłucie — ekstraktor pobrał próbkę twoich przeciwciał.</span>")
	playsound(src, 'sound/machines/ping.ogg', 35, TRUE)
	return TRUE

/obj/item/circuitboard/machine/antibody_extractor
	name = "płyta maszyny (Ekstraktor przeciwciał)"
	build_path = /obj/machinery/antibody_extractor
	req_components = list(/obj/item/stock_parts/manipulator = 2, /obj/item/stock_parts/micro_laser = 1)

/datum/design/board/antibody_extractor
	name = "Projekt maszyny (Ekstraktor przeciwciał)"
	desc = "Pozwala zbudować ekstraktor pobierający przeciwciała bezpośrednio od żywych dawców."
	id = "antibody_extractor"
	build_path = /obj/item/circuitboard/machine/antibody_extractor
	category = list("Medical Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL | DEPARTMENTAL_FLAG_SCIENCE
