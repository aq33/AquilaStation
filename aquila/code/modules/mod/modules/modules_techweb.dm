// AQUILA - moduły MOD z tgstation (code/modules/mod/modules/) przerobione na moduły hardsuitów Aquili:
// kineza, transport pacjenta, zatrzymywanie przestępców, prądnica stawowa, recykler, kaczy chód, trąbka i wiązka mikrofalowa.
// Moduły aktywne bez urządzenia używa się środkowym albo alt-kliknięciem (ustawienie mod_select), tak samo w obu trybach sterowania.
// Holoworki z twardego światła (tg /obj/structure/closet/body_bag/environmental/hardlight) mają własne powietrze, bo u nas
// nie ma worków środowiskowych. Sprite'y modułów były już w icons/obj/clothing/modsuit/mod_modules.dmi, holoworka więźnia z tg (CC-BY-SA 3.0).

/// Najdalej tyle pól od noszącego może leżeć holoworek, potem się rozpada (tg: 9)
#define AQ_HARDLIGHT_BAG_RANGE 9

// ---------------------------------------------------------------------------
// Holoworki z twardego światła
// ---------------------------------------------------------------------------

/obj/structure/closet/body_bag/aq_hardlight
	name = "holoworek na zwłoki"
	desc = "Worek z twardego światła do przenoszenia ciał. Odporny na próżnię, a w środku ma własne powietrze."
	icon = 'aquila/icons/obj/medical/bodybag_stasis.dmi'
	icon_state = "holobag_med"
	resistance_flags = LAVA_PROOF | FIRE_PROOF | ACID_PROOF
	mob_storage_capacity = 1
	foldedbag_path = null
	material_drop_amount = 0

/// Świeże powietrze w środku: 50 litrów zwykłej mieszanki, jak w tg, odnawiane przy każdym odczycie
/obj/structure/closet/body_bag/aq_hardlight/proc/fresh_air()
	var/datum/gas_mixture/air = new
	air.set_volume(50)
	air.set_temperature(T20C)
	air.set_moles(GAS_O2, (ONE_ATMOSPHERE * 50) / (R_IDEAL_GAS_EQUATION * T20C) * O2STANDARD)
	air.set_moles(GAS_N2, (ONE_ATMOSPHERE * 50) / (R_IDEAL_GAS_EQUATION * T20C) * N2STANDARD)
	return air

/obj/structure/closet/body_bag/aq_hardlight/return_air()
	return fresh_air()

/obj/structure/closet/body_bag/aq_hardlight/return_analyzable_air()
	return fresh_air()

/obj/structure/closet/body_bag/aq_hardlight/remove_air(amount)
	var/datum/gas_mixture/air = fresh_air()
	return air.remove(amount)

/obj/structure/closet/body_bag/aq_hardlight/remove_air_ratio(ratio)
	var/datum/gas_mixture/air = fresh_air()
	return air.remove_ratio(ratio)

/obj/structure/closet/body_bag/aq_hardlight/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	if(damage_type in list(BRUTE, BURN))
		playsound(src, 'sound/weapons/egloves.ogg', 80, TRUE)

/// Worka z twardego światła nie da się złożyć, znika razem z modułem
/obj/structure/closet/body_bag/aq_hardlight/MouseDrop(over_object, src_location, over_location)
	if(over_object == usr && Adjacent(usr))
		to_chat(usr, "<span class='warning'>Holoworka nie da się złożyć, rozproszy go dopiero moduł, który go stworzył.</span>")
		return
	return ..()

/obj/structure/closet/body_bag/aq_hardlight/prisoner
	name = "holoworek na więźnia"
	desc = "Worek z twardego światła do przenoszenia więźniów. Odporny na próżnię, ma własne powietrze i pasy, które nie pozwalają uciec."
	icon = 'aquila/icons/obj/medical/bodybag_hardlight.dmi'
	icon_state = "holobag_sec"
	breakout_time = 4 MINUTES
	/// Ile trwa zaciąganie pasów
	var/cinch_time = 10 SECONDS

/obj/structure/closet/body_bag/aq_hardlight/prisoner/update_icon()
	icon_state = locked ? "holobag_sec_cinched" : initial(icon_state)
	return ..()

/obj/structure/closet/body_bag/aq_hardlight/prisoner/examine(mob/user)
	. = ..()
	if(locked)
		. += "<span class='warning'>Pasy są zaciągnięte.</span>"
	. += "<span class='notice'>Kliknij [user.secondary_click_text()], żeby zaciągnąć albo poluzować pasy.</span>"

/obj/structure/closet/body_bag/aq_hardlight/prisoner/attack_hand_secondary(mob/user, modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	if(!user.canUseTopic(src, BE_CLOSE) || !isturf(loc))
		return
	togglelock(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/// Pasy zamiast zamka: zaciąganie trwa, poluzowanie jest od razu (tg environmental/prisoner/togglelock)
/obj/structure/closet/body_bag/aq_hardlight/prisoner/togglelock(mob/living/user, silent)
	. = ..()
	if(opened)
		to_chat(user, "<span class='warning'>Nie zaciągniesz pasów, gdy worek jest otwarty!</span>")
		return
	if(user in contents)
		to_chat(user, "<span class='warning'>Nie sięgasz stąd do pasów!</span>")
		return
	if(iscarbon(user))
		add_fingerprint(user)
	if(!locked)
		for(var/mob/living/target in contents)
			to_chat(target, "<span class='userdanger'>Czujesz, jak [src] zaciska się wokół ciebie! Zaraz nie będzie jak uciec!</span>")
		user.visible_message("<span class='notice'>[user] zaczyna zaciągać pasy holoworka.</span>")
		if(!do_after(user, cinch_time, target = src) || opened || locked)
			return
	set_cinched(!locked)
	user.visible_message("<span class='notice'>[user] [locked ? "zaciąga" : "luzuje"] pasy holoworka.</span>",
		"<span class='notice'>[locked ? "Zaciągasz" : "Luzujesz"] pasy holoworka.</span>",
		"<span class='italics'>Słyszysz naciąganie i metaliczne kliknięcie.</span>")
	user.log_message("[locked ? "cinched" : "uncinched"] hardlight prisoner bag [src]", LOG_GAME)

/obj/structure/closet/body_bag/aq_hardlight/prisoner/proc/set_cinched(state)
	locked = state
	if(locked)
		playsound(loc, 'sound/items/handling/toolbelt_pickup.ogg', 15, TRUE, -2)
	update_icon()

/// Wyrwanie się poluzowuje pasy, ale ich nie niszczy (tg bust_open)
/obj/structure/closet/body_bag/aq_hardlight/prisoner/bust_open()
	locked = FALSE
	open()

// ---------------------------------------------------------------------------
// Zatrzymywanie przestępców i transport pacjenta
// ---------------------------------------------------------------------------

/obj/item/mod/module/criminalcapture
	name = "moduł zatrzymywania przestępców MOD"
	desc = "Prywatna ochrona z rozkazem dostarczania ludzi martwych była zadowolona ze swoich skafandrów. Ci, którzy chcieli przyprowadzić cel żywy, potrzebowali sposobu, by podzielić się ochroną przed próżnią. Moduł tworzy wokół zatrzymanego holoworek z twardego światła z oddychalnym powietrzem w środku. Holoworek ma pasy, które nie pozwalają uciec."
	icon_state = "criminal_capture"
	module_type = MODULE_ACTIVE
	complexity = 2
	use_power_cost = DEFAULT_CHARGE_DRAIN * 0.5
	incompatible_modules = list(/obj/item/mod/module/criminalcapture)
	cooldown_time = 0.5 SECONDS
	required_slots = list(ITEM_SLOT_BACK|ITEM_SLOT_BELT)
	/// Ile trwa zapakowanie celu
	var/capture_time = 2.5 SECONDS
	/// Ile trwa rozproszenie worka
	var/packup_time = 1 SECONDS
	/// Typ tworzonego worka
	var/bodybag_type = /obj/structure/closet/body_bag/aq_hardlight/prisoner
	/// Nasz worek, najwyżej jeden naraz
	var/obj/structure/closet/body_bag/linked_bodybag
	/// Noszący, którego ruchy śledzimy, póki worek istnieje
	var/mob/living/tracked_wearer

/obj/item/mod/module/criminalcapture/Destroy()
	packup()
	return ..()

/obj/item/mod/module/criminalcapture/on_process(delta_time)
	idle_power_cost = linked_bodybag ? (DEFAULT_CHARGE_DRAIN * 3) : 0
	return ..()

/obj/item/mod/module/criminalcapture/on_deactivation(display_message = TRUE, deleting = FALSE)
	packup()

/obj/item/mod/module/criminalcapture/on_select_use(atom/target)
	. = ..()
	if(!.)
		return
	if(!mod.wearer.Adjacent(target))
		return
	if(target == linked_bodybag)
		playsound(src, 'sound/machines/ding.ogg', 25, TRUE)
		if(!do_after(mod.wearer, packup_time, target = target))
			balloon_alert(mod.wearer, "przerwano!")
			return
		packup()
		return
	if(linked_bodybag)
		return
	var/turf/target_turf = get_turf(target)
	if(!target_turf || is_blocked_turf(target_turf, TRUE))
		return
	playsound(src, 'sound/machines/ding.ogg', 25, TRUE)
	if(!do_after(mod.wearer, capture_time, target = target))
		balloon_alert(mod.wearer, "przerwano!")
		return
	deploy_bag(target_turf)

/// Tworzy worek na polu i pakuje do niego to, co tam leży. Zwraca worek albo null.
/obj/item/mod/module/criminalcapture/proc/deploy_bag(turf/target_turf)
	if(linked_bodybag || !mod?.wearer || !target_turf)
		return
	linked_bodybag = new bodybag_type(target_turf)
	linked_bodybag.take_contents()
	playsound(linked_bodybag, 'sound/weapons/egloves.ogg', 80, TRUE)
	tracked_wearer = mod.wearer
	RegisterSignal(linked_bodybag, COMSIG_MOVABLE_MOVED, PROC_REF(check_range))
	RegisterSignal(linked_bodybag, COMSIG_PARENT_QDELETING, PROC_REF(on_bag_deleted))
	RegisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED, PROC_REF(check_range))
	return linked_bodybag

/// Rozprasza worek: po pół sekundy znika, a zawartość zostaje na polu
/obj/item/mod/module/criminalcapture/proc/packup()
	if(!linked_bodybag)
		return
	var/obj/structure/closet/body_bag/bag = linked_bodybag
	forget_bag()
	if(QDELETED(bag))
		return
	playsound(bag, 'sound/weapons/egloves.ogg', 80, TRUE)
	apply_wibbly_filters(bag)
	animate(bag, 0.5 SECONDS, alpha = 50, flags = ANIMATION_PARALLEL)
	addtimer(CALLBACK(src, PROC_REF(delete_bag), bag), 0.5 SECONDS)

/obj/item/mod/module/criminalcapture/proc/forget_bag()
	if(linked_bodybag)
		UnregisterSignal(linked_bodybag, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))
	if(tracked_wearer)
		UnregisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED)
	linked_bodybag = null
	tracked_wearer = null

/obj/item/mod/module/criminalcapture/proc/on_bag_deleted(datum/source)
	SIGNAL_HANDLER
	forget_bag()

/obj/item/mod/module/criminalcapture/proc/check_range()
	SIGNAL_HANDLER
	if(tracked_wearer && linked_bodybag && get_dist(tracked_wearer, linked_bodybag) <= AQ_HARDLIGHT_BAG_RANGE)
		return
	packup()

/obj/item/mod/module/criminalcapture/proc/delete_bag(obj/structure/closet/body_bag/bag)
	if(QDELETED(bag))
		return
	if(mod?.wearer)
		balloon_alert(mod.wearer, "worek rozproszony")
	bag.locked = FALSE
	bag.open()
	qdel(bag) // Destroy() szafy i tak wysypuje zawartość

/obj/item/mod/module/criminalcapture/patienttransport
	name = "moduł transportu pacjenta MOD"
	desc = "Moduł wbudowany w przedramię skafandra. Fale zaginionych ekip górniczych nauczyły DeForest Medical Company, że zwykłe worki na zwłoki trudno przechowywać, rozkładać i utrzymać w całości. Stąd holoworek z twardego światła: przywoływany jednym gestem, nic nie waży, chroni przed próżnią i pozwala przenieść każde ciało w każdych warunkach."
	icon_state = "patient_transport"
	bodybag_type = /obj/structure/closet/body_bag/aq_hardlight
	capture_time = 1.5 SECONDS
	packup_time = 0.5 SECONDS

// ---------------------------------------------------------------------------
// Kineza
// ---------------------------------------------------------------------------

/obj/item/mod/module/anomaly_locked/kinesis
	name = "moduł kinezy MOD"
	desc = "Moduł montowany na przedramieniu, przez lata uznawany za zaginiony. Wytwarza precyzyjne pola antygrawitacyjne, którymi można przenosić przedmioty od tytanowego pręta po przemysłowe maszyny. Na żywe istoty z jakiegoś powodu nie działa."
	icon_state = "kinesis"
	module_type = MODULE_ACTIVE
	complexity = 3
	use_power_cost = DEFAULT_CHARGE_DRAIN * 3
	incompatible_modules = list(/obj/item/mod/module/anomaly_locked/kinesis)
	cooldown_time = 0.5 SECONDS
	accepted_anomalies = list(/obj/item/assembly/signaler/anomaly/grav)
	required_slots = list(ITEM_SLOT_GLOVES)
	/// Zasięg chwytu
	var/grab_range = 8
	/// Odstęp między uderzeniami przenoszonym przedmiotem
	var/hit_cooldown_time = 1 SECONDS
	/// Najniższy stan, w którym da się chwycić moba (tylko martwe)
	var/stat_required = DEAD
	/// Chwycony obiekt
	var/atom/movable/grabbed_atom
	/// Promień między noszącym a obiektem
	var/datum/beam/kinesis_beam
	/// Nakładka na chwyconym obiekcie
	var/mutable_appearance/kinesis_icon
	/// Łapacz kursora: obiekt podąża za myszą
	var/atom/movable/screen/fullscreen/cursor_catcher/kinesis/kinesis_catcher
	/// Dźwięk pola w czasie chwytu
	var/datum/looping_sound/gravgen/kinesis/soundloop
	COOLDOWN_DECLARE(hit_cooldown)

/obj/item/mod/module/anomaly_locked/kinesis/Initialize(mapload)
	. = ..()
	soundloop = new(src)

/obj/item/mod/module/anomaly_locked/kinesis/Destroy()
	clear_grab(playsound = FALSE)
	QDEL_NULL(soundloop)
	return ..()

/obj/item/mod/module/anomaly_locked/kinesis/on_select_use(atom/target)
	. = ..()
	if(!.)
		return
	if(!mod.wearer.client)
		return
	if(grabbed_atom)
		var/launched_object = grabbed_atom
		clear_grab(playsound = FALSE)
		launch(launched_object)
		return
	if(!range_check(target))
		balloon_alert(mod.wearer, "za daleko!")
		return
	if(!can_grab(target))
		balloon_alert(mod.wearer, "nie da się chwycić!")
		return
	drain_power(use_power_cost)
	grab_atom(target)

/obj/item/mod/module/anomaly_locked/kinesis/on_deactivation(display_message = TRUE, deleting = FALSE)
	clear_grab(playsound = !deleting)

/obj/item/mod/module/anomaly_locked/kinesis/process(delta_time)
	if(!grabbed_atom || !mod?.wearer)
		return PROCESS_KILL
	if(!mod.wearer.client || mod.wearer.incapacitated(ignore_grab = TRUE))
		clear_grab()
		return
	if(!range_check(grabbed_atom))
		balloon_alert(mod.wearer, "poza zasięgiem!")
		clear_grab()
		return
	drain_power(use_power_cost / 10)
	if(kinesis_catcher.mouse_params)
		kinesis_catcher.calculate_params()
	if(!kinesis_catcher.given_turf)
		return
	var/half_tile = world.icon_size / 2
	mod.wearer.setDir(get_dir(mod.wearer, grabbed_atom))
	var/new_pixel_x = grabbed_atom.base_pixel_x + kinesis_catcher.given_x - half_tile
	var/new_pixel_y = grabbed_atom.base_pixel_y + kinesis_catcher.given_y - half_tile
	if(grabbed_atom.loc == kinesis_catcher.given_turf)
		if(grabbed_atom.pixel_x == new_pixel_x && grabbed_atom.pixel_y == new_pixel_y)
			return // stoi w miejscu, nie ma czego przerysowywać
		animate(grabbed_atom, 0.2 SECONDS, pixel_x = new_pixel_x, pixel_y = new_pixel_y)
		kinesis_beam.redrawing()
		return
	animate(grabbed_atom, 0.2 SECONDS, pixel_x = new_pixel_x, pixel_y = new_pixel_y)
	kinesis_beam.redrawing()
	var/turf/next_turf = get_step_towards(grabbed_atom, kinesis_catcher.given_turf)
	if(grabbed_atom.Move(next_turf, get_dir(grabbed_atom, next_turf), 8))
		if(isitem(grabbed_atom) && (mod.wearer in next_turf))
			var/obj/item/grabbed_item = grabbed_atom
			clear_grab()
			grabbed_item.pickup(mod.wearer)
			mod.wearer.put_in_hands(grabbed_item)
		return
	var/pixel_x_change = 0
	var/pixel_y_change = 0
	var/direction = get_dir(grabbed_atom, next_turf)
	if(direction & NORTH)
		pixel_y_change = half_tile
	else if(direction & SOUTH)
		pixel_y_change = -half_tile
	if(direction & EAST)
		pixel_x_change = half_tile
	else if(direction & WEST)
		pixel_x_change = -half_tile
	animate(grabbed_atom, 0.2 SECONDS, pixel_x = grabbed_atom.base_pixel_x + pixel_x_change, pixel_y = grabbed_atom.base_pixel_y + pixel_y_change)
	kinesis_beam.redrawing()
	if(!isitem(grabbed_atom) || !COOLDOWN_FINISHED(src, hit_cooldown))
		return
	var/atom/hitting_atom
	if(next_turf.density)
		hitting_atom = next_turf
	for(var/atom/movable/movable_content as anything in next_turf.contents)
		if(ismob(movable_content))
			continue
		if(movable_content.density)
			hitting_atom = movable_content
			break
	if(!hitting_atom)
		return
	var/obj/item/grabbed_item = grabbed_atom
	grabbed_item.melee_attack_chain(mod.wearer, hitting_atom)
	COOLDOWN_START(src, hit_cooldown, hit_cooldown_time)

/obj/item/mod/module/anomaly_locked/kinesis/proc/can_grab(atom/target)
	if(mod?.wearer == target)
		return FALSE
	if(!ismovable(target))
		return FALSE
	if(iseffect(target))
		return FALSE
	var/atom/movable/movable_target = target
	if(movable_target.anchored)
		return FALSE
	if(movable_target.throwing)
		return FALSE
	if(movable_target.move_resist >= MOVE_FORCE_OVERPOWERING)
		return FALSE
	if(ismob(movable_target))
		if(!isliving(movable_target))
			return FALSE
		var/mob/living/living_target = movable_target
		if(living_target.buckled)
			return FALSE
		if(living_target.stat < stat_required)
			return FALSE
	else if(isitem(movable_target))
		var/obj/item/item_target = movable_target
		if(item_target.w_class >= WEIGHT_CLASS_GIGANTIC)
			return FALSE
		if(item_target.item_flags & ABSTRACT)
			return FALSE
	return TRUE

/obj/item/mod/module/anomaly_locked/kinesis/proc/grab_atom(atom/movable/target)
	grabbed_atom = target
	if(isliving(grabbed_atom))
		ADD_TRAIT(grabbed_atom, TRAIT_IMMOBILIZED, REF(src))
		ADD_TRAIT(grabbed_atom, TRAIT_HANDS_BLOCKED, REF(src))
		RegisterSignal(grabbed_atom, COMSIG_MOB_STATCHANGE, PROC_REF(on_statchange))
	ADD_TRAIT(grabbed_atom, TRAIT_NO_FLOATING_ANIM, REF(src))
	RegisterSignal(grabbed_atom, COMSIG_MOVABLE_SET_ANCHORED, PROC_REF(on_setanchored))
	playsound(grabbed_atom, 'sound/effects/gravhit.ogg', 75, TRUE)
	kinesis_icon = mutable_appearance('icons/effects/effects.dmi', "kinesis", grabbed_atom.layer - 0.1)
	kinesis_icon.appearance_flags = RESET_ALPHA|RESET_COLOR|RESET_TRANSFORM|KEEP_APART
	grabbed_atom.add_overlay(kinesis_icon)
	kinesis_beam = mod.wearer.Beam(grabbed_atom, "kinesis", time = INFINITY, maxdistance = grab_range + 2)
	kinesis_catcher = mod.wearer.overlay_fullscreen("kinesis", /atom/movable/screen/fullscreen/cursor_catcher/kinesis, 0)
	kinesis_catcher.assign_to_mob(mod.wearer)
	RegisterSignal(kinesis_catcher, COMSIG_CLICK, PROC_REF(on_catcher_click))
	soundloop.start()
	to_chat(mod.wearer, "<span class='notice'>Obiekt podąża za kursorem. Użyj modułu jeszcze raz, żeby go cisnąć, albo kliknij [mod.wearer.secondary_click_text()], żeby go puścić.</span>")
	START_PROCESSING(SSfastprocess, src)

/obj/item/mod/module/anomaly_locked/kinesis/proc/clear_grab(playsound = TRUE)
	if(!grabbed_atom)
		return
	. = grabbed_atom
	if(playsound)
		playsound(grabbed_atom, 'sound/effects/empulse.ogg', 75, TRUE)
	STOP_PROCESSING(SSfastprocess, src)
	UnregisterSignal(grabbed_atom, list(COMSIG_MOB_STATCHANGE, COMSIG_MOVABLE_SET_ANCHORED))
	if(kinesis_catcher)
		UnregisterSignal(kinesis_catcher, COMSIG_CLICK)
		kinesis_catcher = null
	mod?.wearer?.clear_fullscreen("kinesis", FALSE)
	grabbed_atom.cut_overlay(kinesis_icon)
	QDEL_NULL(kinesis_beam)
	if(isliving(grabbed_atom))
		REMOVE_TRAIT(grabbed_atom, TRAIT_IMMOBILIZED, REF(src))
		REMOVE_TRAIT(grabbed_atom, TRAIT_HANDS_BLOCKED, REF(src))
	REMOVE_TRAIT(grabbed_atom, TRAIT_NO_FLOATING_ANIM, REF(src))
	if(!isitem(grabbed_atom))
		animate(grabbed_atom, 0.2 SECONDS, pixel_x = grabbed_atom.base_pixel_x, pixel_y = grabbed_atom.base_pixel_y)
	grabbed_atom = null
	soundloop.stop()

/obj/item/mod/module/anomaly_locked/kinesis/proc/range_check(atom/target)
	if(!isturf(mod.wearer.loc))
		return FALSE
	if(ismovable(target) && !isturf(target.loc))
		return FALSE
	if(!can_see(mod.wearer, target, grab_range))
		return FALSE
	return TRUE

/// Puszczenie: prawy przycisk w combat mode, intencja rozbrajania w starym trybie
/obj/item/mod/module/anomaly_locked/kinesis/proc/on_catcher_click(atom/source, location, control, params, mob/user)
	SIGNAL_HANDLER
	if(user != mod?.wearer || !user.is_secondary_click(params))
		return
	clear_grab()

/obj/item/mod/module/anomaly_locked/kinesis/proc/on_statchange(mob/grabbed_mob, new_stat)
	SIGNAL_HANDLER
	if(new_stat < stat_required)
		clear_grab()

/obj/item/mod/module/anomaly_locked/kinesis/proc/on_setanchored(atom/movable/source, anchorvalue)
	SIGNAL_HANDLER
	if(source.anchored)
		clear_grab()

/obj/item/mod/module/anomaly_locked/kinesis/proc/launch(atom/movable/launched_object)
	playsound(launched_object, 'sound/magic/repulse.ogg', 100, TRUE)
	RegisterSignal(launched_object, COMSIG_MOVABLE_IMPACT, PROC_REF(launch_impact))
	var/turf/target_turf = get_turf_in_angle(get_angle(mod.wearer, launched_object), get_turf(src), 10)
	launched_object.throw_at(target_turf, range = grab_range, speed = launched_object.density ? 3 : 4, thrower = mod.wearer, spin = isitem(launched_object))

/obj/item/mod/module/anomaly_locked/kinesis/proc/launch_impact(atom/movable/source, atom/hit_atom, datum/thrownthing/thrownthing)
	UnregisterSignal(source, COMSIG_MOVABLE_IMPACT)
	if(!(isstructure(source) || ismachinery(source) || istype(source, /obj/vehicle)))
		return
	var/damage_self = TRUE
	var/damage = 8
	if(source.density)
		damage_self = FALSE
		damage = 15
	if(isliving(hit_atom))
		var/mob/living/living_atom = hit_atom
		living_atom.apply_damage(damage, BRUTE)
	else if(isobj(hit_atom))
		var/obj/hit_obj = hit_atom
		hit_obj.take_damage(damage, BRUTE, "melee")
	if(damage_self && isobj(source))
		var/obj/source_obj = source
		source_obj.take_damage(source_obj.max_integrity / 5, BRUTE, "melee")

/atom/movable/screen/fullscreen/cursor_catcher/kinesis
	icon_state = "kinesis"

/obj/item/mod/module/anomaly_locked/kinesis/prebuilt
	prebuilt = TRUE

// ---------------------------------------------------------------------------
// Prądnica stawowa
// ---------------------------------------------------------------------------

/obj/item/mod/module/joint_torsion
	name = "moduł prądnicy stawowej MOD"
	desc = "Mała, słaba prądnica, która ładuje ogniwo skafandra dzięki chodzeniu. Nie działa w nieważkości. Można zainstalować kilka naraz."
	icon_state = "joint_torsion"
	complexity = 1
	required_slots = list(ITEM_SLOT_FEET)
	/// Ile energii daje jeden krok
	var/power_per_step = DEFAULT_CHARGE_DRAIN * 0.45
	/// Noszący, którego kroki liczymy
	var/mob/living/tracked_wearer

/obj/item/mod/module/joint_torsion/on_part_activation()
	tracked_wearer = mod.wearer
	if(tracked_wearer)
		RegisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/obj/item/mod/module/joint_torsion/on_part_deactivation(deleting = FALSE)
	if(tracked_wearer)
		UnregisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED)
	tracked_wearer = null

/obj/item/mod/module/joint_torsion/Destroy()
	tracked_wearer = null
	return ..()

/obj/item/mod/module/joint_torsion/proc/on_moved(mob/living/wearer, atom/old_loc, movement_dir, forced)
	SIGNAL_HANDLER
	// Liczy się tylko prawdziwy chód: bez pchania, rzucania, leżenia, jazdy, lotu i nieważkości
	if(forced || wearer.throwing || wearer.buckled || !(wearer.mobility_flags & MOBILITY_STAND))
		return
	if((wearer.movement_type & (FLOATING|FLYING)) || !wearer.has_gravity())
		return
	mod?.add_charge(power_per_step)

// ---------------------------------------------------------------------------
// Recykler
// ---------------------------------------------------------------------------

/obj/item/mod/module/recycler
	name = "moduł recyklera MOD"
	desc = "Pomysłowy moduł, który zbiera śmieci spod nóg i przerabia je na użyteczne materiały. Nie działa na gruz i niektóre przedmioty. Może przerobić ostrą amunicję. Użyj go na sąsiednim polu, żeby wysypać zebrane materiały."
	icon_state = "recycler"
	module_type = MODULE_ACTIVE
	active_power_cost = DEFAULT_CHARGE_DRAIN * 0.5
	complexity = 2
	incompatible_modules = list(/obj/item/mod/module/recycler)
	required_slots = list(ITEM_SLOT_BACK|ITEM_SLOT_BELT)
	/// Mnożnik odzyskiwanych materiałów
	var/efficiency = 1
	/// Co zbiera
	var/list/allowed_item_types = list(
		/obj/item/trash,
		/obj/item/shard,
		/obj/item/light,
		/obj/item/broken_bottle,
		/obj/item/ammo_casing,
		/obj/item/cigbutt,
	)
	/// Noszący, którego ruchy śledzimy
	var/mob/living/tracked_wearer
	/// Pole pod noszącym, na którym czekamy na śmieci
	var/turf/watched_turf

/obj/item/mod/module/recycler/Initialize(mapload)
	. = ..()
	// materiały jak w silosie rudy, pojemność 50 arkuszy
	var/static/list/accepted_mats = list(
		/datum/material/iron,
		/datum/material/glass,
		/datum/material/copper,
		/datum/material/silver,
		/datum/material/gold,
		/datum/material/diamond,
		/datum/material/plasma,
		/datum/material/uranium,
		/datum/material/bananium,
		/datum/material/titanium,
		/datum/material/bluespace,
		/datum/material/plastic,
	)
	AddComponent(/datum/component/material_container, accepted_mats, 50 * MINERAL_MATERIAL_AMOUNT, TRUE, _disable_attackby = TRUE)

/obj/item/mod/module/recycler/Destroy()
	stop_watching()
	return ..()

/obj/item/mod/module/recycler/on_activation()
	tracked_wearer = mod.wearer
	RegisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED, PROC_REF(on_wearer_moved))
	watch_turf(get_turf(tracked_wearer))

/obj/item/mod/module/recycler/on_deactivation(display_message = TRUE, deleting = FALSE)
	stop_watching()

/obj/item/mod/module/recycler/proc/stop_watching()
	if(tracked_wearer)
		UnregisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED)
	tracked_wearer = null
	watch_turf(null)

/obj/item/mod/module/recycler/proc/watch_turf(turf/new_turf)
	if(watched_turf)
		UnregisterSignal(watched_turf, COMSIG_ATOM_ENTERED)
	watched_turf = isturf(new_turf) ? new_turf : null
	if(watched_turf)
		RegisterSignal(watched_turf, COMSIG_ATOM_ENTERED, PROC_REF(on_obj_entered))

/obj/item/mod/module/recycler/proc/on_wearer_moved(datum/source, atom/old_loc, dir, forced)
	SIGNAL_HANDLER
	watch_turf(get_turf(tracked_wearer))
	if(!watched_turf)
		return
	for(var/obj/item/item in watched_turf)
		if(is_type_in_list(item, allowed_item_types))
			insert_trash(item)

/obj/item/mod/module/recycler/proc/on_obj_entered(atom/new_loc, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(is_type_in_list(arrived, allowed_item_types))
		insert_trash(arrived)

/// Przerabia śmieć na materiały. Śmieć bez materiałów i tak znika, bo śmieć to śmieć. Zwraca TRUE, jeśli go zabrał.
/obj/item/mod/module/recycler/proc/insert_trash(obj/item/item)
	if(QDELETED(item) || (item.item_flags & ABSTRACT))
		return FALSE
	var/datum/component/material_container/container = GetComponent(/datum/component/material_container)
	var/material_amount = container.get_item_material_amount(item)
	if(material_amount && !container.has_space(material_amount * efficiency))
		return FALSE // pełny: śmieć zostaje na podłodze
	if(material_amount)
		container.insert_item(item, efficiency)
	qdel(item)
	playsound(src, "rustle", 50, TRUE, -5)
	return TRUE

/obj/item/mod/module/recycler/on_select_use(atom/target)
	. = ..()
	if(!.)
		return
	var/turf/target_turf = get_turf(target)
	if(!isopenturf(target_turf) || !mod.wearer.Adjacent(target_turf))
		return FALSE
	dispense(target_turf)

/// Wysypuje zebrane materiały jako arkusze
/obj/item/mod/module/recycler/proc/dispense(atom/target)
	var/datum/component/material_container/container = GetComponent(/datum/component/material_container)
	if(container.retrieve_all(target))
		if(mod?.wearer)
			balloon_alert(mod.wearer, "materiały wysypane")
		playsound(src, 'sound/machines/microwave/microwave-end.ogg', 50, TRUE)
		return TRUE
	if(mod?.wearer)
		balloon_alert(mod.wearer, "za mało materiału")
	playsound(src, 'sound/machines/buzz-sigh.ogg', 50, TRUE)
	return FALSE

// ---------------------------------------------------------------------------
// Rozrywka: trąbka, wiązka mikrofalowa, kaczy chód
// ---------------------------------------------------------------------------

/obj/item/mod/module/bikehorn
	name = "moduł trąbki MOD"
	desc = "Montowana na ramieniu ciężka artyleria dźwiękowa. Najlepsze femtomanipulatory precyzyjnie, niemal zabójczo ściskają... trąbkę klauna, a dźwięk zostaje w pamięci na długo."
	icon_state = "bikehorn"
	module_type = MODULE_USABLE
	complexity = 1
	use_power_cost = DEFAULT_CHARGE_DRAIN
	incompatible_modules = list(/obj/item/mod/module/bikehorn)
	cooldown_time = 1 SECONDS

/obj/item/mod/module/bikehorn/on_use()
	playsound(src, 'sound/items/bikehorn.ogg', 100, FALSE)
	drain_power(use_power_cost)

/obj/item/mod/module/microwave_beam
	name = "moduł wiązki mikrofalowej MOD"
	desc = "Zaskakująco domowe urządzenie montowane w dłoni. Łączy się ze skanerami kulinarnymi w hełmie i razi jedzenie precyzyjną wiązką mikrofal, dzięki czemu można gotować z daleka. Nie zaleca się używania na winogronach."
	icon_state = "microwave_beam"
	module_type = MODULE_ACTIVE
	complexity = 1
	use_power_cost = DEFAULT_CHARGE_DRAIN * 5
	incompatible_modules = list(/obj/item/mod/module/microwave_beam)
	cooldown_time = 4 SECONDS
	required_slots = list(ITEM_SLOT_GLOVES)

/obj/item/mod/module/microwave_beam/on_select_use(atom/target)
	. = ..()
	if(!.)
		return
	if(!isitem(target))
		return
	if(!isturf(target.loc))
		balloon_alert(mod.wearer, "nie w schowku!")
		return
	var/obj/item/microwave_target = target
	do_sparks(2, TRUE, mod.wearer)
	mod.wearer.Beam(microwave_target, icon_state = "lightning[rand(1, 12)]", time = 5)
	var/turf/target_turf = get_turf(microwave_target)
	if(microwave_item(microwave_target))
		playsound(src, 'sound/machines/microwave/microwave-end.ogg', 50, FALSE)
	else
		balloon_alert(mod.wearer, "nie da się podgrzać!")
	do_sparks(2, TRUE, QDELETED(microwave_target) ? target_turf : microwave_target)
	drain_power(use_power_cost)

/// Podgrzewa przedmiot jak mikrofalówka. TRUE, gdy coś się stało: jedzenie się ugotowało albo napój się podgrzał.
/obj/item/mod/module/microwave_beam/proc/microwave_item(obj/item/microwave_target)
	// u nas microwave_act() nic nie zwraca, więc sukces poznajemy po tym, co umie się podgrzać
	var/heatable = microwave_target.GetComponent(/datum/component/edible) || istype(microwave_target, /obj/item/reagent_containers)
	microwave_target.microwave_act(null)
	return heatable || QDELETED(microwave_target)

/obj/item/mod/module/waddle
	name = "moduł kaczego chodu MOD"
	desc = "Jedna z najprymitywniejszych technologii Honk Co. Moduł odczytuje z fal mózgowych pilota zamiar następnego kroku i bliźniaczym napędem grawitonowym tworzy pod stopami miniaturowe wybuchy czasoprzestrzeni. Dzięki temu noszący... kołysze się na boki jak kaczka, sprężyście i z werwą."
	icon_state = "waddle"
	complexity = 1
	idle_power_cost = DEFAULT_CHARGE_DRAIN * 0.2
	incompatible_modules = list(/obj/item/mod/module/waddle)
	required_slots = list(ITEM_SLOT_FEET)
	/// Kołysanie dodane przez nas (null, gdy noszący już się kołysał, np. w butach klauna)
	var/datum/component/waddling/waddle
	/// Noszący, któremu skrzypią kroki
	var/mob/living/tracked_wearer
	/// Licznik kroków między skrzypnięciami (jak /datum/component/squeak w butach klauna)
	var/steps = 0

/obj/item/mod/module/waddle/on_part_activation()
	tracked_wearer = mod.wearer
	if(!tracked_wearer)
		return
	if(!tracked_wearer.GetComponent(/datum/component/waddling))
		waddle = tracked_wearer.AddComponent(/datum/component/waddling)
	RegisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED, PROC_REF(on_step))
	if(tracked_wearer.mind?.assigned_role == JOB_NAME_CLOWN)
		SEND_SIGNAL(tracked_wearer, COMSIG_ADD_MOOD_EVENT, "clownshoes", /datum/mood_event/clownshoes)

/obj/item/mod/module/waddle/on_part_deactivation(deleting = FALSE)
	QDEL_NULL(waddle)
	if(!tracked_wearer)
		return
	UnregisterSignal(tracked_wearer, COMSIG_MOVABLE_MOVED)
	if(tracked_wearer.mind?.assigned_role == JOB_NAME_CLOWN)
		SEND_SIGNAL(tracked_wearer, COMSIG_CLEAR_MOOD_EVENT, "clownshoes")
	tracked_wearer = null

/obj/item/mod/module/waddle/Destroy()
	QDEL_NULL(waddle)
	tracked_wearer = null
	return ..()

/// Skrzypienie kroków jak w butach klauna: co drugi krok, cicho i blisko
/obj/item/mod/module/waddle/proc/on_step(mob/living/wearer, atom/old_loc, movement_dir, forced)
	SIGNAL_HANDLER
	if(forced || !(wearer.mobility_flags & MOBILITY_STAND) || !isturf(wearer.loc))
		return
	if(++steps < 2)
		return
	steps = 0
	playsound(wearer, pick('sound/effects/clownstep1.ogg', 'sound/effects/clownstep2.ogg'), 50, TRUE, -1)

// ---------------------------------------------------------------------------
// Projekty (fabrykator egzoszkieletów) i węzły techweb
// ---------------------------------------------------------------------------

/datum/design/module/mod_kinesis
	name = "Moduł hardsuitu: kineza"
	id = "mod_kinesis"
	materials = list(/datum/material/iron = 2500, /datum/material/glass = 2000, /datum/material/uranium = 1000, /datum/material/bluespace = 1000)
	build_path = /obj/item/mod/module/anomaly_locked/kinesis
	department_type = MODULE_SCIENCE

/datum/design/module/mod_patienttransport
	name = "Moduł hardsuitu: transport pacjenta"
	id = "mod_patienttransport"
	materials = list(/datum/material/iron = 1000, /datum/material/bluespace = 1000)
	build_path = /obj/item/mod/module/criminalcapture/patienttransport
	department_type = MODULE_MEDICAL

/datum/design/module/mod_criminalcapture
	name = "Moduł hardsuitu: zatrzymywanie przestępców"
	id = "mod_criminalcapture"
	materials = list(/datum/material/iron = 1000, /datum/material/bluespace = 1000)
	build_path = /obj/item/mod/module/criminalcapture
	department_type = MODULE_SECURITY

/datum/design/module/mod_joint_torsion
	name = "Moduł hardsuitu: prądnica stawowa"
	id = "mod_joint_torsion"
	materials = list(/datum/material/iron = 1000, /datum/material/gold = 500, /datum/material/titanium = 200)
	build_path = /obj/item/mod/module/joint_torsion

/datum/design/module/mod_recycler
	name = "Moduł hardsuitu: recykler"
	id = "mod_recycler"
	materials = list(/datum/material/iron = 2000, /datum/material/glass = 1000, /datum/material/plastic = 400)
	build_path = /obj/item/mod/module/recycler
	department_type = MODULE_SERVICE

/datum/design/module/mod_bikehorn
	name = "Moduł hardsuitu: trąbka"
	id = "mod_bikehorn"
	materials = list(/datum/material/iron = 1000, /datum/material/plastic = 1000)
	build_path = /obj/item/mod/module/bikehorn
	department_type = MODULE_SERVICE

/datum/design/module/mod_microwave_beam
	name = "Moduł hardsuitu: wiązka mikrofalowa"
	id = "mod_microwave_beam"
	materials = list(/datum/material/iron = 1000, /datum/material/uranium = 1000)
	build_path = /obj/item/mod/module/microwave_beam
	department_type = MODULE_SERVICE

/datum/design/module/mod_waddle
	name = "Moduł hardsuitu: kaczy chód"
	id = "mod_waddle"
	materials = list(/datum/material/iron = 1000, /datum/material/plastic = 1000)
	build_path = /obj/item/mod/module/waddle
	department_type = MODULE_SERVICE

/datum/techweb_node/mod_anomaly/New()
	design_ids += list("mod_kinesis")
	return ..()

/datum/techweb_node/mod_medical/New()
	design_ids += list("mod_patienttransport")
	return ..()

/datum/techweb_node/mod_security/New()
	design_ids += list("mod_criminalcapture")
	return ..()

// W tg prądnica i recykler są w węźle BEPIS. U nas jego odpowiednik mod_experimental jest ukryty i nie da się go odkryć,
// więc idą do zwykłych zaawansowanych modułów.
/datum/techweb_node/mod_advanced/New()
	design_ids += list("mod_joint_torsion", "mod_recycler")
	return ..()

/// tg /datum/techweb_node/mod_entertainment
/datum/techweb_node/mod_entertainment
	id = "mod_entertainment"
	tech_tier = 1
	display_name = "Moduły hardsuitów: rozrywka"
	description = "Moduły do hardsuitów chroniące przed otoczeniem o niskim poziomie humoru."
	prereq_ids = list("mod")
	design_ids = list(
		"mod_bikehorn",
		"mod_microwave_beam",
		"mod_waddle",
	)
	research_costs = list(TECHWEB_POINT_TYPE_GENERIC = 1000)
	export_price = 2500

#undef AQ_HARDLIGHT_BAG_RANGE
