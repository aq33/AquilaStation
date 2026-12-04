// AQUILA: tabliczka na trofea (port vg code/game/objects/items/mountable_frames/trophy_mount.dm)
// Drewniana tabliczka z 2 desek przybijana do ściany. Kliknięcie przedmiotem wiesza go dokładnie tam, gdzie kliknięto,
// pustą ręką zdejmuje się eksponat, łomem odrywa tabliczkę od ściany.
// Różnice względem vg: przedmiot wiesza się na tabliczce już na ścianie (u nas montaż idzie przez /obj/item/wallframe),
// a eksponat zdejmuje się ręką, bez łomu.

/obj/item/wallframe/trophy_mount
	name = "tabliczka na trofea"
	desc = "Drewniana tabliczka do powieszenia na ścianie. Można na niej wyeksponować dowolny przedmiot."
	icon = 'aquila/icons/obj/curator.dmi'
	icon_state = "trophy_mount"
	custom_materials = list(/datum/material/wood = MINERAL_MATERIAL_AMOUNT * 2)
	flags_1 = NONE
	resistance_flags = FLAMMABLE
	result_path = /obj/structure/trophy_mount
	pixel_shift = -30

/// Tabliczki nie ma w GLOB.WALLITEMS_INTERIOR, więc check_wall_item() jej nie widzi: sprawdzamy same tabliczki
/obj/item/wallframe/trophy_mount/try_build(turf/on_wall, mob/user)
	. = ..()
	if(!.)
		return
	for(var/obj/structure/trophy_mount/mount in get_turf(user))
		if(get_turf_pixel(mount) == on_wall)
			to_chat(user, "<span class='warning'>Na tej ścianie już coś jest!</span>")
			return FALSE

/obj/structure/trophy_mount
	name = "tabliczka na trofea"
	desc = "Drewniana tabliczka na ścianie. Kliknij ją przedmiotem, żeby go na niej powiesić."
	icon = 'aquila/icons/obj/curator.dmi'
	icon_state = "trophy_mount"
	anchored = TRUE
	density = FALSE
	max_integrity = 50
	resistance_flags = FLAMMABLE
	layer = SIGN_LAYER
	/// Wiszący eksponat
	var/obj/item/held_item
	/// Przesunięcie eksponatu na tabliczce (miejsce kliknięcia); sam przedmiot zostaje bez zmian
	var/trophy_offset_x = 0
	var/trophy_offset_y = 0

/obj/structure/trophy_mount/Destroy()
	if(held_item)
		held_item.forceMove(drop_location())
		held_item = null
	return ..()

/obj/structure/trophy_mount/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == held_item)
		held_item = null
		update_trophy()

/obj/structure/trophy_mount/examine(mob/user)
	. = ..()
	if(held_item)
		. += "<span class='notice'>Wisi na niej: [held_item.name].</span>"
		. += held_item.examine(user)
		. += "<span class='notice'>Pustą ręką zdejmiesz eksponat.</span>"
	. += "<span class='notice'>Łomem oderwiesz tabliczkę od ściany.</span>"

/obj/structure/trophy_mount/attackby(obj/item/item, mob/living/user, params)
	if(item.tool_behaviour == TOOL_CROWBAR || user.combat_mode)
		return ..()
	if(held_item)
		to_chat(user, "<span class='warning'>Na tej tabliczce już coś wisi.</span>")
		return TRUE
	if(item.w_class > WEIGHT_CLASS_BULKY || (item.item_flags & ABSTRACT) || HAS_TRAIT(item, TRAIT_NODROP))
		to_chat(user, "<span class='warning'>Tego nie da się powiesić na tabliczce.</span>")
		return TRUE
	if(!user.transferItemToLoc(item, src))
		return TRUE
	mount_item(item, params2list(params))
	user.visible_message("<span class='notice'>[user] wiesza [item.name] na tabliczce.</span>", "<span class='notice'>Wieszasz [item.name] na tabliczce.</span>")
	return TRUE

/obj/structure/trophy_mount/attack_hand(mob/living/user)
	. = ..()
	if(. || !held_item)
		return
	var/obj/item/taken = held_item
	if(!user.put_in_hands(taken))
		taken.forceMove(drop_location())
	user.visible_message("<span class='notice'>[user] zdejmuje [taken.name] z tabliczki.</span>", "<span class='notice'>Zdejmujesz [taken.name] z tabliczki.</span>")
	return TRUE

/obj/structure/trophy_mount/crowbar_act(mob/living/user, obj/item/tool)
	to_chat(user, "<span class='notice'>Zaczynasz odrywać tabliczkę od ściany...</span>")
	if(!tool.use_tool(src, user, 1 SECONDS, volume = 50))
		return TRUE
	user.visible_message("<span class='notice'>[user] odrywa tabliczkę od ściany.</span>", "<span class='notice'>Odrywasz tabliczkę od ściany.</span>")
	var/obj/item/wallframe/trophy_mount/frame = new(drop_location())
	transfer_fingerprints_to(frame)
	qdel(src) // eksponat spada na podłogę w Destroy()
	return TRUE

/// Wiesza przedmiot w miejscu kliknięcia (params z ikony tabliczki)
/obj/structure/trophy_mount/proc/mount_item(obj/item/item, list/click_params)
	held_item = item
	var/half = world.icon_size / 2
	trophy_offset_x = 0
	trophy_offset_y = 0
	if(length(click_params) && click_params["icon-x"])
		trophy_offset_x = clamp(text2num(click_params["icon-x"]) - half, -half, half)
		trophy_offset_y = clamp(text2num(click_params["icon-y"]) - half, -half, half)
	update_trophy()

/obj/structure/trophy_mount/proc/update_trophy()
	name = held_item ? "[held_item.name] na tabliczce" : initial(name)
	update_icon()

/obj/structure/trophy_mount/update_overlays()
	. = ..()
	if(!held_item)
		return
	var/mutable_appearance/trophy = new(held_item.appearance)
	trophy.transform = matrix()
	trophy.dir = SOUTH
	trophy.pixel_x = trophy_offset_x
	trophy.pixel_y = trophy_offset_y
	trophy.plane = FLOAT_PLANE
	trophy.layer = FLOAT_LAYER
	. += trophy

/obj/structure/trophy_mount/deconstruct(disassembled = TRUE)
	if(!(flags_1 & NODECONSTRUCT_1))
		new /obj/item/stack/sheet/mineral/wood(drop_location(), 2)
	qdel(src)
