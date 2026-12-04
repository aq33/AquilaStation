// AQUILA - kubek Mauna z grzałką, port z tgstation (code/modules/reagents/reagent_containers/cups/mauna_mug.dm),
// sprite'y z icons/obj/devices/mauna_mug.dmi i icons/obj/medical/reagent_fillings.dmi (CC-BY-SA 3.0).
// Kubek na ogniwo: Ctrl+klik w ręce włącza grzałkę, która podgrzewa napój i sama się wyłącza po osiągnięciu
// temperatury. Śrubokręt otwiera klapkę ogniwa. Różnica: u nas to /glass/ (tg /cup/), a ogniwo to /obj/item/stock_parts/cell.

/obj/item/reagent_containers/glass/maunamug
	name = "kubek Mauna"
	desc = "Elegancki kubek na napoje. Teraz z wbudowaną grzałką!"
	icon = 'aquila/icons/obj/mauna_mug.dmi'
	icon_state = "maunamug"
	custom_materials = list(/datum/material/iron = 2000, /datum/material/glass = 200)
	/// Ogniwo zasilające grzałkę
	var/obj/item/stock_parts/cell/cell
	/// Klapka ogniwa otwarta
	var/open = FALSE
	/// Grzałka włączona
	var/on = FALSE

/obj/item/reagent_containers/glass/maunamug/Initialize(mapload, vol)
	. = ..()
	cell = new /obj/item/stock_parts/cell(src)
	update_icon()

/obj/item/reagent_containers/glass/maunamug/Destroy()
	QDEL_NULL(cell)
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/reagent_containers/glass/maunamug/get_cell()
	return cell

/obj/item/reagent_containers/glass/maunamug/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Wyświetlacz pokazuje: temperatura <b>[round(reagents.chem_temp)] K</b>, ładunek [cell ? "[round(cell.charge / cell.maxcharge * 100)]%" : "brak ogniwa"].</span>"
	if(open)
		. += "<span class='notice'>Klapka ogniwa jest otwarta.</span>"
	if(cell && cell.charge > 0)
		. += "<span class='notice'><b>Ctrl+klik</b> w ręce włącza i wyłącza grzałkę.</span>"

/obj/item/reagent_containers/glass/maunamug/process(delta_time)
	if(on && (!cell || cell.charge <= 0)) // skończył się prąd
		change_power_status(FALSE)
		return
	cell.use(5 * delta_time) // zwykłe ogniwo starcza na ok. 200 sekund, bluespace na 8000
	if(!reagents.total_volume)
		return
	var/max_temp = min(500 + (500 * (0.2 * cell.rating)), 1000) // 600 do 1000 K
	reagents.adjust_thermal_energy(0.4 * cell.maxcharge * reagents.total_volume * delta_time, max_temp = max_temp) // zwykłe ogniwo: 4 K na tyknięcie
	reagents.handle_reactions()
	update_icon()
	if(reagents.chem_temp >= max_temp)
		change_power_status(FALSE)
		audible_message("<span class='notice'>Kubek Mauna radośnie pika i się wyłącza!</span>")
		playsound(src, 'sound/machines/chime.ogg', 50)

/obj/item/reagent_containers/glass/maunamug/CtrlClick(mob/user)
	if(loc != user || !isliving(user) || !user.canUseTopic(src, BE_CLOSE))
		return ..()
	if(on)
		change_power_status(FALSE)
	else if(cell && cell.charge > 0)
		change_power_status(TRUE)

/// Włącza albo wyłącza grzałkę
/obj/item/reagent_containers/glass/maunamug/proc/change_power_status(status)
	on = status
	if(on)
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)
	update_icon()

/obj/item/reagent_containers/glass/maunamug/screwdriver_act(mob/living/user, obj/item/I)
	. = TRUE
	open = !open
	to_chat(user, "<span class='notice'>[open ? "Odkręcasz" : "Zakręcasz"] klapkę ogniwa kubka.</span>")
	update_icon()

/obj/item/reagent_containers/glass/maunamug/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/stock_parts/cell))
		return ..()
	add_fingerprint(user)
	if(!open)
		to_chat(user, "<span class='warning'>Najpierw otwórz klapkę ogniwa!</span>")
		return TRUE
	if(cell)
		to_chat(user, "<span class='warning'>W środku już jest ogniwo!</span>")
		return TRUE
	if(!user.transferItemToLoc(I, src))
		return TRUE
	cell = I
	user.visible_message("<span class='notice'>[user] wkłada ogniwo do kubka.</span>", "<span class='notice'>Wkładasz ogniwo do kubka.</span>")
	update_icon()
	return TRUE

/obj/item/reagent_containers/glass/maunamug/attack_hand(mob/living/user, list/modifiers)
	if(cell && open)
		user.put_in_hands(cell)
		cell = null
		to_chat(user, "<span class='notice'>Wyjmujesz ogniwo z kubka.</span>")
		change_power_status(FALSE)
		return TRUE
	return ..()

/obj/item/reagent_containers/glass/maunamug/update_icon_state()
	if(open)
		icon_state = "maunamug[cell ? null : "_no"]_bat"
	else
		icon_state = "maunamug[on ? "_on" : null]"
	return ..()

/obj/item/reagent_containers/glass/maunamug/update_overlays()
	. = ..()
	if(!reagents?.total_volume)
		return
	var/mutable_appearance/filling = mutable_appearance(icon, "maunafilling25")
	filling.color = mix_color_from_reagents(reagents.reagent_list)
	. += filling
	if(reagents.chem_temp < 400)
		return
	var/mutable_appearance/mug_glow = mutable_appearance(icon, "maunamug_incand")
	mug_glow.alpha = 255 * (reagents.chem_temp - 400) / 600 // od 400 do 1000 K
	. += mug_glow
