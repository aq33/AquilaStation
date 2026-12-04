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
	icon_state = panel_open ? "pad-idle-o" : "pad-idle"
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
	name = "płyta maszyny (mata skanująca)"
	build_path = /obj/machinery/vitals_scanning_pad
	req_components = list(/obj/item/stock_parts/scanning_module = 1, /obj/item/stock_parts/micro_laser = 1)

/datum/design/board/vitals_scanning_pad
	name = "Projekt maszyny (mata skanująca)"
	desc = "Pozwala zbudować matę podłogową do błyskawicznego skanu parametrów życiowych."
	id = "vitals_scanning_pad"
	build_path = /obj/item/circuitboard/machine/vitals_scanning_pad
	category = list("Medical Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_MEDICAL

