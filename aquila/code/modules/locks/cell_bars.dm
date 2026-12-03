// AQUILA - kraty celi zamykane na klucz (pomysł: /obj/structure/ms13/celldoor z Mojave Sun, mojave/structures/obstacles.dm,
// AGPL-3.0; u nas pełny kafelek na bazie drzwi mineralnych, ikona własna aquila/icons/obj/cell_bars.dmi).
// Zamknięte na klucz nie dają się otworzyć ręką. Klucz do cel (Naczelnik, Żandarmi) przekręca zamek: zamknięte otwiera
// i rozsuwa, otwarte zasuwa i zamyka. Wytrych otwiera zamek (ekspercki) przez minigrę. Kraty z tym samym `id` co
// zegar celi zamykają się na start wyroku i otwierają na koniec, tak jak szklane drzwi cel.
// Przez kraty widać, przechodzi powietrze i pociski przelatujące przez kraty (jak przez kratę okienną).

/obj/structure/mineral_door/cell_bars
	name = "kraty celi"
	desc = "Stalowe kraty z zamkiem na klucz."
	icon = 'aquila/icons/obj/cell_bars.dmi'
	icon_state = "bars"
	opacity = FALSE
	max_integrity = 600
	armor = list("melee" = 50, "bullet" = 50, "laser" = 50, "energy" = 50, "bomb" = 30, "bio" = 100, "rad" = 100, "fire" = 90, "acid" = 80, "stamina" = 0, "bleed" = 0)
	CanAtmosPass = ATMOS_PASS_YES
	rad_insulation = RAD_NO_INSULATION
	pass_flags_self = PASSGRILLE
	openSound = 'sound/machines/door_open.ogg'
	closeSound = 'sound/machines/door_close.ogg'
	sheetType = /obj/item/stack/rods
	sheetAmount = 6
	/// Zamek zamknięty (ma znaczenie tylko przy zasuniętych kratach)
	var/locked = TRUE
	/// Wyrok skończył się w trakcie zasuwania krat (close_and_lock otwiera je po zasunięciu)
	var/aq_release_pending = FALSE
	/// Zegar celi, który zamyka i otwiera kraty
	var/id
	COOLDOWN_DECLARE(rattle_cooldown)

/obj/structure/mineral_door/cell_bars/unlocked
	locked = FALSE

/// Kraty zawsze przepuszczają światło, także przy zasuwaniu (drzwi mineralne zasłaniają widok)
/obj/structure/mineral_door/cell_bars/set_opacity(new_opacity)
	return ..(FALSE)

/obj/structure/mineral_door/cell_bars/examine(mob/user)
	. = ..()
	if(!door_opened)
		. += span_notice(locked ? "Są zamknięte na klucz." : "Nie są zamknięte na klucz.")
	if(locked && !door_opened && (locate(/obj/item/lockpick) in user.held_items))
		. += span_notice("Zamek: [lockpick_difficulty_name(LOCKPICK_DIFFICULTY_EXPERT)].")

/obj/structure/mineral_door/cell_bars/TryToSwitchState(atom/user)
	if(locked && !door_opened)
		if(isliving(user) && COOLDOWN_FINISHED(src, rattle_cooldown))
			COOLDOWN_START(src, rattle_cooldown, 1 SECONDS)
			playsound(src, 'sound/machines/door_locked.ogg', 40, TRUE)
			to_chat(user, span_warning("[capitalize(name)] są zamknięte na klucz."))
		return
	return ..()

/obj/structure/mineral_door/cell_bars/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/cell_key))
		use_key(user)
		return TRUE
	return ..()

/// Przekręcenie klucza: zamknięte otwiera i rozsuwa, otwarte zasuwa i zamyka, zasunięte bez zamka zamyka
/obj/structure/mineral_door/cell_bars/proc/use_key(mob/living/user)
	if(isSwitchingStates)
		return
	add_fingerprint(user)
	playsound(src, 'aquila/sound/lockpicking/lockpicked.ogg', 50, TRUE)
	if(door_opened)
		user.visible_message(span_notice("[user] zasuwa i zamyka kraty."), span_notice("Zasuwasz i zamykasz kraty."))
		INVOKE_ASYNC(src, PROC_REF(close_and_lock))
	else if(locked)
		locked = FALSE
		user.visible_message(span_notice("[user] otwiera kluczem kraty."), span_notice("Otwierasz kluczem kraty."))
		INVOKE_ASYNC(src, PROC_REF(Open))
	else
		locked = TRUE
		user.visible_message(span_notice("[user] zamyka kraty na klucz."), span_notice("Zamykasz kraty na klucz."))

/// Zasuwa kraty i zamyka zamek (gdy ktoś stoi w przejściu, kraty zostają otwarte)
/obj/structure/mineral_door/cell_bars/proc/close_and_lock()
	if(Close() && !door_opened)
		locked = TRUE

/// Zasuwanie (kluczem, ręką albo z zegara). Zwraca FALSE, gdy w trakcie zasuwania skończył się wyrok:
/// wtedy kraty wracają otwarte, a close_and_lock ich nie rygluje
/obj/structure/mineral_door/cell_bars/Close()
	if(isSwitchingStates || !door_opened)
		return ..()
	aq_release_pending = FALSE
	..()
	if(!aq_release_pending)
		return TRUE
	aq_release_pending = FALSE
	locked = FALSE
	if(!door_opened)
		Open()
	return FALSE

/// Start wyroku na zegarze celi
/obj/structure/mineral_door/cell_bars/proc/timer_lock()
	aq_release_pending = FALSE // nowy wyrok unieważnia zwolnienie czekające na koniec zasuwania
	if(isSwitchingStates && door_opened) // w trakcie zasuwania: po zasunięciu zostają zamknięte
		locked = TRUE
		return
	if(door_opened)
		close_and_lock()
	else
		locked = TRUE

/// Koniec wyroku na zegarze celi
/obj/structure/mineral_door/cell_bars/proc/timer_release()
	locked = FALSE
	if(isSwitchingStates && door_opened) // w trakcie zasuwania (door_opened zmienia się na końcu): Close otworzy je po skończeniu
		aq_release_pending = TRUE
		return
	if(!door_opened)
		Open()

/obj/structure/mineral_door/cell_bars/lockpick_difficulty(mob/living/user)
	if(!locked || door_opened || isSwitchingStates)
		return null
	return LOCKPICK_DIFFICULTY_EXPERT

/obj/structure/mineral_door/cell_bars/lockpick_open(mob/living/user)
	locked = FALSE

/// Krat nie da się odkręcić ani rozkopać, tylko zniszczyć
/obj/structure/mineral_door/cell_bars/wrench_act(mob/living/user, obj/item/I)
	to_chat(user, span_warning("[capitalize(name)] są przyspawane do framugi."))
	return TRUE

/obj/structure/mineral_door/cell_bars/pickaxe_door(mob/living/user, obj/item/I)
	return FALSE

// Zegar celi steruje też kratami z tym samym id

/obj/machinery/door_timer
	/// Kraty celi tego zegara (słabe referencje)
	var/list/cell_bars

/obj/machinery/door_timer/Initialize(mapload)
	. = ..()
	if(isnull(id))
		return
	for(var/obj/structure/mineral_door/cell_bars/bars in urange(20, src))
		if(bars.id == id)
			LAZYADD(cell_bars, WEAKREF(bars))
	// Zegar bez szklanych drzwi i bez lamp błyskowych uznaje się za zepsuty, kraty mu wystarczą
	if(length(cell_bars) && (machine_stat & BROKEN) && !length(doors) && !length(flashers))
		set_machine_stat(machine_stat & ~BROKEN)
		update_icon()

/obj/machinery/door_timer/timer_start()
	. = ..()
	if(!.)
		return
	for(var/datum/weakref/bars_ref as anything in cell_bars?.Copy())
		var/obj/structure/mineral_door/cell_bars/bars = bars_ref.resolve()
		if(!bars)
			LAZYREMOVE(cell_bars, bars_ref)
			continue
		INVOKE_ASYNC(bars, TYPE_PROC_REF(/obj/structure/mineral_door/cell_bars, timer_lock))

/obj/machinery/door_timer/timer_end(forced = FALSE)
	. = ..()
	if(!.)
		return
	for(var/datum/weakref/bars_ref as anything in cell_bars?.Copy())
		var/obj/structure/mineral_door/cell_bars/bars = bars_ref.resolve()
		if(!bars)
			LAZYREMOVE(cell_bars, bars_ref)
			continue
		INVOKE_ASYNC(bars, TYPE_PROC_REF(/obj/structure/mineral_door/cell_bars, timer_release))
