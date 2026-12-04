// AQUILA - wykopaliska (nauka, PR B, XA2): wspólna minigra skuwania dla dziwnej skały i głazu.
// Na wzór Nova Sector (modular_nova/modules/xenoarch/code/modules/research/xenoarch/strange_rock.dm, AGPLv3):
// znalezisko leży na głębokości item_depth, skaner podaje przedział [max_depth - safe_depth, max_depth], taśma podaje,
// ile już skuto. Młotkiem skuwa się dużymi krokami, pędzlem po 1 cm, a odsłania się je pędzlem dokładnie na głębokości
// znaleziska. Skucie głębiej niż znalezisko je niszczy. Głaz jest kruchy: bez pola zawieszenia (D20) połowa znalezisk się
// rozsypuje przy odsłanianiu.

/datum/component/excavatable
	/// Typ znaleziska (przedmiot albo struktura) albo null, gdy rodzic sam wie, co wydać (proc on_reveal)
	var/find_type
	/// Najgłębsze możliwe położenie znaleziska
	var/max_depth = 30
	/// Szerokość przedziału, w którym leży znalezisko (to pokazuje skaner)
	var/safe_depth = 5
	/// Prawdziwa głębokość znaleziska
	var/item_depth = 30
	/// Ile już skuto
	var/dug_depth = 0
	/// Taśma: widać, ile skuto
	var/measured = FALSE
	/// Skaner: widać przedział głębokości
	var/scanned = FALSE
	/// Lepszy skaner: widać dokładną głębokość
	var/adv_scanned = FALSE
	/// Kruche znalezisko (głaz): bez pola zawieszenia może się rozsypać
	var/delicate = FALSE
	/// Ktoś właśnie skuwa
	var/busy = FALSE

/datum/component/excavatable/Initialize(find_type, max_depth = 30, safe_depth = 5, start_depth = 0, delicate = FALSE)
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE
	src.find_type = find_type
	src.max_depth = max(1, max_depth)
	src.safe_depth = clamp(safe_depth, 0, src.max_depth - 1)
	item_depth = rand(src.max_depth - src.safe_depth, src.max_depth)
	dug_depth = clamp(start_depth, 0, item_depth - 1)
	src.delicate = delicate

/datum/component/excavatable/RegisterWithParent()
	RegisterSignal(parent, COMSIG_PARENT_ATTACKBY, PROC_REF(on_attackby))
	RegisterSignal(parent, COMSIG_PARENT_EXAMINE, PROC_REF(on_examine))

/datum/component/excavatable/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_PARENT_ATTACKBY, COMSIG_PARENT_EXAMINE))

/datum/component/excavatable/proc/on_examine(datum/source, mob/user, list/examine_text)
	SIGNAL_HANDLER
	if(scanned)
		examine_text += span_notice("Skan: znalezisko leży między [max_depth - safe_depth] a [max_depth] cm.")
	else
		examine_text += span_notice("Nikt jeszcze tego nie zeskanował.")
	if(adv_scanned)
		examine_text += span_notice("Dokładny skan: znalezisko leży na głębokości [item_depth] cm.")
	if(measured)
		examine_text += span_notice("Taśma pokazuje, że skuto już [dug_depth] cm.")
	else
		examine_text += span_notice("Nikt jeszcze tego nie zmierzył.")

/datum/component/excavatable/proc/on_attackby(datum/source, obj/item/tool, mob/user, params)
	SIGNAL_HANDLER
	if(!istype(tool, /obj/item/excavation_tool))
		return NONE
	if(busy)
		to_chat(user, span_warning("Ktoś już przy tym pracuje."))
		return COMPONENT_NO_AFTERATTACK
	INVOKE_ASYNC(src, PROC_REF(use_tool), tool, user)
	return COMPONENT_NO_AFTERATTACK

/datum/component/excavatable/proc/use_tool(obj/item/excavation_tool/tool, mob/user)
	busy = TRUE
	var/delay = tool.get_work_time(src)
	if(delay && !do_after(user, delay * tool.toolspeed, target = parent))
		busy = FALSE
		// Przerwane skuwanie rysuje skałę (jak w Novie), o ile skała jeszcze istnieje
		if(tool.damages_on_interrupt && !QDELETED(src) && !QDELETED(parent))
			dug_depth += rand(1, 3)
			to_chat(user, span_warning("Przerywasz w pół ruchu i odłamujesz kawałek skały!"))
			check_overdug(user)
		return
	busy = FALSE
	if(QDELETED(src) || QDELETED(tool))
		return
	tool.excavate(src, user)

/// Skuwa o amount cm. Zwraca EXCAVATION_RESULT_DESTROYED, jeśli znalezisko przepadło.
/datum/component/excavatable/proc/dig(amount, mob/user)
	if(amount <= 0)
		return EXCAVATION_RESULT_NONE
	dug_depth += amount
	if(check_overdug(user))
		return EXCAVATION_RESULT_DESTROYED
	return EXCAVATION_RESULT_DUG

/// Pędzel: na głębokości znaleziska odsłania je, a wcześniej oczyszcza 1 cm
/datum/component/excavatable/proc/brush(mob/user)
	if(dug_depth == item_depth)
		return reveal(user)
	return dig(1, user)

/datum/component/excavatable/proc/check_overdug(mob/user)
	if(dug_depth <= item_depth)
		return FALSE
	destroy_find(user, "Skała kruszy się: skuto za głęboko i znalezisko przepadło.")
	return TRUE

/datum/component/excavatable/proc/destroy_find(mob/user, message)
	var/atom/atom_parent = parent
	atom_parent.visible_message(span_warning("[atom_parent] rozsypuje się w gruz."))
	if(user)
		to_chat(user, span_danger(message))
	playsound(atom_parent, 'sound/effects/break_stone.ogg', 50, TRUE)
	SEND_SIGNAL(atom_parent, COMSIG_EXCAVATION_DESTROYED, user)
	qdel(atom_parent)

/// Odsłania znalezisko. Kruche bez pola zawieszenia rozsypuje się z szansą EXCAVATION_DELICATE_CRUMBLE_CHANCE.
/datum/component/excavatable/proc/reveal(mob/user)
	var/atom/atom_parent = parent
	var/turf/T = get_turf(atom_parent)
	if(delicate && !excavation_suspended(T) && prob(EXCAVATION_DELICATE_CRUMBLE_CHANCE))
		destroy_find(user, "Kruche znalezisko rozsypało się przy odsłanianiu. Pole zawieszenia by je utrzymało.")
		return EXCAVATION_RESULT_DESTROYED
	var/atom/movable/found
	if(find_type)
		found = excavation_spawn_find(find_type, T)
	SEND_SIGNAL(atom_parent, COMSIG_EXCAVATION_REVEALED, found, user)
	if(found)
		atom_parent.visible_message(span_notice("Spod skały wyłania się [found.name]."))
		if(user && isitem(found) && atom_parent.loc == user)
			user.put_in_hands(found)
	playsound(atom_parent, 'sound/effects/break_stone.ogg', 30, TRUE)
	qdel(atom_parent)
	return EXCAVATION_RESULT_REVEALED

/// Wydaje znalezisko z łupów: przedmiot albo strukturę. Pochodzenie z planety przechodzi dalej (misja Wykopaliska).
/proc/excavation_spawn_find(find_type, turf/T)
	if(!ispath(find_type, /atom/movable) || !T)
		return null
	var/atom/movable/found = new find_type(T)
	// Spawnery (np. nasiona) znikają od razu po wydaniu przedmiotu
	return QDELETED(found) ? null : found

/// Czy pole zawieszenia osłania to pole
/proc/excavation_suspended(turf/T)
	return T && (locate(/obj/effect/suspension_field) in T)
