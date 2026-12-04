// AQUILA: rzeźbienie posągów w bloku (port tg code/modules/art/statues.dm: carving_block, chisel, statue/custom)
// Blok z 5 arkuszy minerału, dłuto: klik w blok, potem w cel (człowieka, zwierzę, przedmiot, też z daleka),
// drugi klik w blok zaczyna rzeźbienie (30 s, ruch przerywa, postęp zostaje w bloku).
// Różnice względem tg: blok i posąg są podtypami naszego /obj/structure/statue (spawanie i odkręcanie bez zmian),
// kolor bierze się z typu bloku, bo nie mamy materiałów z tg na strukturach. Bez gotowych wzorów posągów
// z bloku (te robi się z arkuszy w menu stosu) i bez premii dłuta przeciw żywym posągom.

#define SCULPTING_TIME (30 SECONDS)
#define SCULPT_SOUND_INCREMENT (2 SECONDS)

/obj/item/chisel
	/// Blok, w którym rzeźbimy
	var/obj/structure/statue/carving_block/prepared_block
	/// Rzeźbiący: jego ruch przerywa pracę
	var/mob/living/tracked_user
	/// Czy właśnie rzeźbimy
	var/sculpting = FALSE

/obj/item/chisel/Destroy()
	stop_sculpting(silent = TRUE)
	return ..()

/obj/item/chisel/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Kliknij dłutem blok do rzeźbienia, potem to, co chcesz wyrzeźbić, i jeszcze raz blok.</span>"

/obj/item/chisel/pre_attack(atom/target, mob/living/user, params)
	if(sculpting)
		return FALSE
	if(istype(target, /obj/structure/statue/carving_block))
		var/obj/structure/statue/carving_block/sculpt_block = target
		if(sculpt_block.completion) // ktoś już zaczął, więc kończymy
			set_block(sculpt_block, user, silent = TRUE)
			INVOKE_ASYNC(src, PROC_REF(start_sculpting), user)
		else if(sculpt_block == prepared_block && prepared_block.current_target)
			INVOKE_ASYNC(src, PROC_REF(start_sculpting), user)
		else if(sculpt_block != prepared_block)
			set_block(sculpt_block, user)
		else
			user.balloon_alert(user, "najpierw wskaż, co wyrzeźbić")
		return FALSE
	if(prepared_block && ismovable(target))
		prepared_block.set_target(target, user)
		return FALSE
	return ..()

/obj/item/chisel/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(proximity_flag || sculpting || !prepared_block || prepared_block.completion || !ismovable(target))
		return
	prepared_block.set_target(target, user)

/// Rzeźbienie (lub dokończenie) bloku, wiersz po wierszu
/obj/item/chisel/proc/start_sculpting(mob/living/user)
	if(!prepared_block)
		return
	if(prepared_block.active_chisel && prepared_block.active_chisel != src)
		user.balloon_alert(user, "ktoś już tu rzeźbi!")
		return
	prepared_block.active_chisel = src
	user.balloon_alert(user, "rzeźbisz...")
	playsound(src, pick(usesound), 75, TRUE)
	sculpting = TRUE
	var/sculpting_period = round(SCULPTING_TIME / world.icon_size) // odsłania obraz wiersz po wierszu
	var/interrupted = FALSE
	var/remaining_time = SCULPTING_TIME - (prepared_block.completion * SCULPTING_TIME)
	var/datum/progressbar/total_progress_bar = new(user, SCULPTING_TIME, prepared_block)
	total_progress_bar.update(SCULPTING_TIME - remaining_time)
	while(remaining_time > 0 && !interrupted)
		if(do_after(user, sculpting_period, target = prepared_block, progress = FALSE) && !QDELETED(prepared_block))
			if(!(remaining_time % SCULPT_SOUND_INCREMENT))
				playsound(src, 'sound/effects/break_stone.ogg', 50, TRUE)
			remaining_time -= sculpting_period
			prepared_block.set_completion((SCULPTING_TIME - remaining_time) / SCULPTING_TIME)
			total_progress_bar.update(SCULPTING_TIME - remaining_time)
		else
			interrupted = TRUE
	qdel(total_progress_bar)
	if(!interrupted && !QDELETED(prepared_block))
		var/obj/structure/statue/custom/new_statue = prepared_block.create_statue()
		user.balloon_alert(user, "posąg gotowy")
		if(new_statue)
			log_game("[key_name(user)] carved [new_statue] at [AREACOORD(new_statue)]")
	stop_sculpting(silent = !interrupted)

/obj/item/chisel/proc/set_block(obj/structure/statue/carving_block/new_block, mob/living/user, silent = FALSE)
	if(tracked_user)
		UnregisterSignal(tracked_user, COMSIG_MOVABLE_MOVED)
	if(prepared_block && prepared_block != new_block)
		UnregisterSignal(prepared_block, COMSIG_PARENT_QDELETING)
	prepared_block = new_block
	RegisterSignal(prepared_block, COMSIG_PARENT_QDELETING, PROC_REF(on_block_deleted), override = TRUE)
	tracked_user = user
	RegisterSignal(tracked_user, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))
	if(!silent)
		user.balloon_alert(user, "wskaż, co wyrzeźbić")

/obj/item/chisel/dropped(mob/user, silent)
	. = ..()
	stop_sculpting()

/obj/item/chisel/proc/stop_sculpting(silent = FALSE)
	sculpting = FALSE
	if(prepared_block && (!prepared_block.active_chisel || prepared_block.active_chisel == src))
		if(!prepared_block.completion)
			prepared_block.reset_target()
		prepared_block.active_chisel = null // postęp zostaje, ktoś inny może dokończyć
	if(prepared_block)
		UnregisterSignal(prepared_block, COMSIG_PARENT_QDELETING)
	prepared_block = null
	if(!tracked_user)
		return
	if(!silent)
		tracked_user.balloon_alert(tracked_user, "rzeźbienie przerwane!")
	UnregisterSignal(tracked_user, COMSIG_MOVABLE_MOVED)
	tracked_user = null

/obj/item/chisel/proc/on_moved()
	SIGNAL_HANDLER
	stop_sculpting()

/// Blok rozebrany albo zamieniony w posąg: dłuto go puszcza, żeby nie trzymać usuniętego obiektu
/obj/item/chisel/proc/on_block_deleted()
	SIGNAL_HANDLER
	stop_sculpting(silent = TRUE)

/// Blok do rzeźbienia. Kolor i arkusze po rozebraniu zależą od podtypu.
/obj/structure/statue/carving_block
	name = "blok do rzeźbienia"
	desc = "Gotowy do rzeźbienia. Potrzebne jest dłuto."
	icon = 'aquila/icons/obj/curator.dmi'
	icon_state = "block"
	color = "#c9b48a"
	material_drop_type = /obj/item/stack/sheet/mineral/sandstone
	oreAmount = 5
	/// Wygląd, który wyrzeźbimy
	var/mutable_appearance/current_target
	/// Postęp od 0 do 1
	var/completion = 0
	/// Szary wygląd celu z maską odsłaniania
	var/mutable_appearance/target_appearance_with_filters
	/// Dłuto, które właśnie rzeźbi: inne nie zmienią modelu ani go nie wyczyszczą
	var/obj/item/chisel/active_chisel

/obj/structure/statue/carving_block/Destroy()
	active_chisel = null
	current_target = null
	target_appearance_with_filters = null
	return ..()

/obj/structure/statue/carving_block/examine(mob/user)
	. = ..()
	if(current_target)
		. += "<span class='notice'>Wyłania się z niego: [current_target.name].</span>"

/obj/structure/statue/carving_block/proc/set_target(atom/movable/target, mob/living/user)
	if(active_chisel || completion)
		user.balloon_alert(user, "rzeźba już zaczęta!")
		return
	if(!is_viable_target(user, target))
		return
	if(istype(target, /obj/structure/statue/custom))
		var/obj/structure/statue/custom/original = target
		current_target = original.content_ma
	else
		current_target = new /mutable_appearance(target.appearance)
	user.balloon_alert(user, "cel: [current_target.name]")

/obj/structure/statue/carving_block/proc/reset_target()
	current_target = null
	target_appearance_with_filters = null

/obj/structure/statue/carving_block/proc/is_viable_target(mob/living/user, atom/movable/target)
	if(target == src || !isturf(target.loc))
		user.balloon_alert(user, "to się nie nadaje!")
		return FALSE
	if(isnull(target.icon))
		user.balloon_alert(user, "to się nie nadaje!")
		return FALSE
	var/list/icon_dimensions = get_icon_dimensions(target.icon)
	if(icon_dimensions["width"] != world.icon_size || icon_dimensions["height"] != world.icon_size)
		user.balloon_alert(user, "za duże na ten blok!")
		return FALSE
	return TRUE

/obj/structure/statue/carving_block/update_overlays()
	. = ..()
	if(!target_appearance_with_filters)
		return
	// Jeden egzemplarz zmienia się w trakcie, więc do nakładek idzie kopia
	. += new /mutable_appearance(target_appearance_with_filters)

/obj/structure/statue/carving_block/proc/set_completion(value)
	if(!current_target)
		return
	if(!target_appearance_with_filters)
		target_appearance_with_filters = new(current_target)
		target_appearance_with_filters.appearance_flags |= KEEP_TOGETHER | KEEP_APART | RESET_COLOR
		target_appearance_with_filters.plane = FLOAT_PLANE
		target_appearance_with_filters.layer = FLOAT_LAYER
		target_appearance_with_filters.pixel_x = 0
		target_appearance_with_filters.pixel_y = 0
		target_appearance_with_filters.filters = filter(type = "color", color = GLOB.statue_greyscale_matrix)
	completion = value
	var/static/icon/white = icon('icons/effects/alphacolors.dmi', "white")
	remove_filter("partial_uncover")
	if(!completion)
		target_appearance_with_filters = null
	else
		var/mask_offset = min(world.icon_size, round(completion * world.icon_size))
		add_filter("partial_uncover", 1, alpha_mask_filter(icon = white, y = -mask_offset))
		target_appearance_with_filters.filters = list(
			filter(type = "color", color = GLOB.statue_greyscale_matrix),
			filter(type = "alpha", icon = white, y = -mask_offset, flags = MASK_INVERSE),
		)
	update_icon()

/obj/structure/statue/carving_block/proc/create_statue()
	if(!current_target)
		return null
	var/obj/structure/statue/custom/new_statue = new(get_turf(src))
	new_statue.color = color
	new_statue.material_drop_type = material_drop_type
	new_statue.oreAmount = oreAmount
	new_statue.set_visuals(current_target)
	new_statue.name = "posąg: [current_target.name]"
	new_statue.desc = "Wyrzeźbiony posąg przedstawiający: [current_target.name]."
	qdel(src)
	return new_statue

/obj/structure/statue/carving_block/silver
	name = "srebrny blok do rzeźbienia"
	color = "#d5dde3"
	material_drop_type = /obj/item/stack/sheet/mineral/silver

/obj/structure/statue/carving_block/gold
	name = "złoty blok do rzeźbienia"
	color = "#e8b33a"
	material_drop_type = /obj/item/stack/sheet/mineral/gold

/obj/structure/statue/carving_block/plasma
	name = "plazmowy blok do rzeźbienia"
	color = "#c46bd1"
	material_drop_type = /obj/item/stack/sheet/mineral/plasma

/obj/structure/statue/carving_block/uranium
	name = "uranowy blok do rzeźbienia"
	color = "#6fd36a"
	material_drop_type = /obj/item/stack/sheet/mineral/uranium

/obj/structure/statue/carving_block/diamond
	name = "diamentowy blok do rzeźbienia"
	color = "#9ae8f2"
	material_drop_type = /obj/item/stack/sheet/mineral/diamond

/// Szarość z lekkim przyciemnieniem, żeby posąg wyglądał na kamień, a nie na kolorowy obraz
GLOBAL_LIST_INIT(statue_greyscale_matrix, list(0.3,0.3,0.3, 0.59,0.59,0.59, 0.11,0.11,0.11, -0.05,-0.05,-0.05))

/// Wyrzeźbiony posąg z wyglądem wybranego celu
/obj/structure/statue/custom
	name = "posąg"
	desc = "Wyrzeźbiony posąg."
	icon = 'aquila/icons/obj/curator.dmi'
	icon_state = "base"
	appearance_flags = TILE_BOUND | PIXEL_SCALE | KEEP_TOGETHER | LONG_GLIDE
	material_drop_type = /obj/item/stack/sheet/mineral/sandstone
	oreAmount = 5
	/// Nakładka z wyglądem celu
	var/mutable_appearance/content_ma

/obj/structure/statue/custom/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/art, OK_ART)

/obj/structure/statue/custom/Destroy()
	content_ma = null
	return ..()

/obj/structure/statue/custom/proc/set_visuals(model_appearance)
	content_ma = new(model_appearance)
	content_ma.pixel_x = 0
	content_ma.pixel_y = 0
	content_ma.alpha = 255
	content_ma.dir = SOUTH
	content_ma.transform = matrix()
	content_ma.plane = FLOAT_PLANE
	content_ma.layer = FLOAT_LAYER
	content_ma.appearance_flags &= ~(KEEP_APART | RESET_COLOR)
	content_ma.filters = filter(type = "color", color = GLOB.statue_greyscale_matrix)
	update_icon()

/obj/structure/statue/custom/update_overlays()
	. = ..()
	if(content_ma)
		. += content_ma

#undef SCULPTING_TIME
#undef SCULPT_SOUND_INCREMENT
