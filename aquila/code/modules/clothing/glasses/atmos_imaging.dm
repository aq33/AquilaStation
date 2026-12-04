// Gogle termowizyjne atmosferyki z tg (code/modules/clothing/glasses/engine_goggles.dm, atmos_imaging + atmos_thermal()).
// Tryb termowizyjny co tik zabarwia kafelki wokół noszącego według temperatury powietrza: od niebieskiego (mróz),
// przez zielony i żółty, po czerwony (powyżej 500 K). Obrazy widzi tylko noszący.

/// Tryb termowizyjny gogli (stan ikony „trayson-atmospheric-thermal”)
#define AQ_GOGGLES_MODE_ATMOS_THERMAL "atmospheric-thermal"
/// Progi kolorów temperatury (tg)
#define AQ_TEMP_SHADE_CYAN 273.15
#define AQ_TEMP_SHADE_GREEN 283.15
#define AQ_TEMP_SHADE_YELLOW 300
#define AQ_TEMP_SHADE_RED 500

/obj/item/clothing/glasses/meson/engine/atmos_imaging
	name = "gogle termowizyjne atmosferyki"
	desc = "Gogle, w których atmosferycy widzą temperaturę gazów na otwartej przestrzeni: zimne kafelki na niebiesko, gorące na czerwono."
	icon = 'aquila/icons/obj/engineering_techweb.dmi'
	worn_icon = 'aquila/icons/mob/clothing/engineering_techweb_worn.dmi'
	lefthand_file = 'aquila/icons/mob/inhands/engineering_techweb_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/engineering_techweb_righthand.dmi'
	icon_state = "trayson-"
	item_state = "trayson-"
	glass_colour_type = /datum/client_colour/glass_colour/gray
	modes = list("" = AQ_GOGGLES_MODE_ATMOS_THERMAL, AQ_GOGGLES_MODE_ATMOS_THERMAL = "")
	/// Zasięg obrazu termowizyjnego w kafelkach
	var/thermal_range = 5

// Własny przełącznik: tryb termowizyjny nie zmienia widzenia, a bazowy komunikat podałby angielską nazwę trybu
/obj/item/clothing/glasses/meson/engine/atmos_imaging/toggle_mode(mob/user, voluntary)
	mode = modes[mode]
	if(voluntary)
		to_chat(user, "<span class='notice'>[mode ? "Włączasz tryb termowizyjny gogli." : "Wyłączasz gogle."]</span>")
	else
		to_chat(user, "<span class='warning'>[mode ? "Gogle przełączają się w tryb termowizyjny!" : "Gogle wyłączają się!"]</span>")
	update_icon()
	for(var/datum/action/action as anything in actions)
		action.UpdateButtonIcon()

/obj/item/clothing/glasses/meson/engine/atmos_imaging/process()
	. = ..()
	if(mode != AQ_GOGGLES_MODE_ATMOS_THERMAL || !ishuman(loc))
		return
	var/mob/living/carbon/human/user = loc
	if(user.glasses != src || !user.client)
		return
	atmos_thermal(user, thermal_range)

/// Kolor kafelka dla danej temperatury powietrza (tg)
/proc/atmos_thermal_color(temp)
	switch(temp)
		if(-INFINITY to AQ_TEMP_SHADE_CYAN)
			return "#1919c8"
		if(AQ_TEMP_SHADE_CYAN to AQ_TEMP_SHADE_GREEN)
			return BlendRGB("#00A2FF", COLOR_LIME, max(round((temp - AQ_TEMP_SHADE_CYAN) / (AQ_TEMP_SHADE_GREEN - AQ_TEMP_SHADE_CYAN), 0.01), 0))
		if(AQ_TEMP_SHADE_GREEN to AQ_TEMP_SHADE_YELLOW)
			return BlendRGB(COLOR_LIME, COLOR_YELLOW, clamp(round((temp - AQ_TEMP_SHADE_GREEN) / (AQ_TEMP_SHADE_YELLOW - AQ_TEMP_SHADE_GREEN), 0.01), 0, 1))
		if(AQ_TEMP_SHADE_YELLOW to AQ_TEMP_SHADE_RED)
			return BlendRGB(COLOR_YELLOW, COLOR_RED, clamp(round((temp - AQ_TEMP_SHADE_YELLOW) / (AQ_TEMP_SHADE_RED - AQ_TEMP_SHADE_YELLOW), 0.01), 0, 1))
	return COLOR_RED

/// Pokazuje noszącemu temperaturę powietrza na kafelkach w zasięgu (tg)
/proc/atmos_thermal(mob/viewer, range = 5, duration = 10)
	if(!ismob(viewer) || !viewer.client)
		return
	for(var/turf/open/open_turf in view(range, viewer))
		if(open_turf.blocks_air)
			continue
		var/datum/gas_mixture/environment = open_turf.return_air()
		if(!environment)
			continue
		var/image/turf_overlay = image('aquila/icons/obj/engineering_techweb.dmi', open_turf, "thermal_overlay", ABOVE_OPEN_TURF_LAYER)
		turf_overlay.color = atmos_thermal_color(round(environment.return_temperature()))
		turf_overlay.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		turf_overlay.alpha = 200
		flick_overlay(turf_overlay, list(viewer.client), duration)

/datum/design/atmos_thermal
	name = "Gogle termowizyjne atmosferyki"
	desc = "Gogle, w których atmosferyk widzi temperaturę powietrza."
	id = "atmos_thermal"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 1000, /datum/material/plasma = 200)
	build_path = /obj/item/clothing/glasses/meson/engine/atmos_imaging
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_ENGINEERING

/datum/techweb_node/engineering/New()
	. = ..()
	design_ids += "atmos_thermal"

#undef AQ_GOGGLES_MODE_ATMOS_THERMAL
#undef AQ_TEMP_SHADE_CYAN
#undef AQ_TEMP_SHADE_GREEN
#undef AQ_TEMP_SHADE_YELLOW
#undef AQ_TEMP_SHADE_RED
