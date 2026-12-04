// AQUILA - pady kwantowe na planecie (PL2, decyzja D62 planu nauki).
// Pad kwantowy zaniesiony na planetę działa jak na okręcie: ani pad (code/game/machinery/quantum_pad.dm), ani do_teleport
// nie sprawdzają poziomu mapy, a obszary powierzchni nie mają teleport_restriction. Kiedy powierzchnia znika (okręt
// odleciał i nikt na niej nie został), pad nie przepada razem z nią, tylko wraca na okręt: obok padu, z którym jest
// połączony, albo obok padu połączonego z nim, a gdy takiego nie ma, na bezpieczne pole pokładu okrętu głównego.

/datum/planet_surface/unload()
	rescue_quantum_pads()
	return ..()

/// Pady kwantowe z powierzchni wracają na okręt. Zwraca listę przeniesionych padów
/datum/planet_surface/proc/rescue_quantum_pads()
	. = list()
	if(!reservation)
		return
	var/list/stranded = list()
	for(var/obj/machinery/quantumpad/pad in GLOB.machines)
		if(!QDELETED(pad) && contains(get_turf(pad)))
			stranded += pad
	for(var/obj/machinery/quantumpad/pad as anything in stranded)
		var/turf/dest = quantum_pad_return_turf(pad, stranded)
		if(!dest)
			continue
		pad.forceMove(dest)
		pad.visible_message(span_notice("[pad] materializuje się z trzaskiem, ściągnięty z powierzchni planety."))
		log_game("Quantum pad [REF(pad)] returned from the surface of [planet] to [AREACOORD(dest)]")
		. += pad

/// Pole na okręcie dla padu z planety
/datum/planet_surface/proc/quantum_pad_return_turf(obj/machinery/quantumpad/pad, list/stranded)
	var/obj/machinery/quantumpad/anchor
	if(pad.linked_pad && !QDELETED(pad.linked_pad) && !(pad.linked_pad in stranded))
		anchor = pad.linked_pad
	else
		for(var/obj/machinery/quantumpad/other in GLOB.machines)
			if(other.linked_pad == pad && !(other in stranded) && !contains(get_turf(other)))
				anchor = other
				break
	if(anchor)
		for(var/turf/open/T in orange(1, get_turf(anchor)))
			if(!is_blocked_turf(T, TRUE))
				return T
		return get_turf(anchor)
	var/obj/structure/overmap/ship = SSstar_system.find_main_overmap()
	if(!length(ship?.occupying_levels))
		return
	var/datum/space_level/SL = ship.occupying_levels[1]
	return find_safe_turf(SL.z_value)
