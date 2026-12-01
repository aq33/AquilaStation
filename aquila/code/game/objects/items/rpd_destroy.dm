// RPD w trybie „Niszczenie” usuwa też zamontowaną rurę, na którą się kliknie (wcześniej tylko luźne rury-przedmioty).
// Wartości trybów z code/game/objects/items/RPD.dm (tam #undef na końcu pliku). Tryby to flagi, a nowe RPD ma włączone
// wszystkie, więc rura znika tylko przy Niszczeniu bez Budowy i Malowania: inaczej klik w rurę ją maluje albo buduje obok.
#define AQ_RPD_BUILD_MODE 1
#define AQ_RPD_DESTROY_MODE 4
#define AQ_RPD_PAINT_MODE 8

// Rura pod wysokim ciśnieniem zostaje: tę trzeba odkręcić kluczem, jak w wrench_act().
/obj/item/pipe_dispenser/pre_attack(atom/A, mob/user)
	if(!(mode & AQ_RPD_DESTROY_MODE) || (mode & (AQ_RPD_BUILD_MODE|AQ_RPD_PAINT_MODE)) || !istype(A, /obj/machinery/atmospherics/pipe) || !user.IsAdvancedToolUser())
		return ..()
	var/obj/machinery/atmospherics/pipe/pipe = A
	if(!pipe.can_unwrench(user) || (pipe.flags_1 & NODECONSTRUCT_1))
		return ..()
	if(aq_rpd_pipe_overpressure(pipe))
		to_chat(user, "<span class='warning'>Ciśnienie w środku jest za wysokie, żeby rozebrać [pipe] przez RPD. Odkręć ją kluczem.</span>")
		return FALSE
	to_chat(user, "<span class='notice'>Zaczynasz niszczyć rurę...</span>")
	playsound(get_turf(src), 'sound/machines/click.ogg', 50, 1)
	if(!do_after(user, destroy_speed, target = pipe) || QDELETED(pipe) || aq_rpd_pipe_overpressure(pipe))
		return FALSE
	activate()
	pipe.investigate_log("was <span class='warning'>REMOVED</span> by [key_name(user)] with an RPD", INVESTIGATE_ATMOS)
	qdel(pipe)
	return FALSE

/// Różnica ciśnień jak przy niebezpiecznym odkręcaniu kluczem (wrench_act).
/obj/item/pipe_dispenser/proc/aq_rpd_pipe_overpressure(obj/machinery/atmospherics/pipe/pipe)
	if(!pipe.parent && !pipe.air_temporary)
		return FALSE // rura bez sieci (return_air() sięgnąłby do null.air)
	var/datum/gas_mixture/int_air = pipe.return_air()
	var/datum/gas_mixture/env_air = pipe.loc?.return_air()
	if(!int_air || !env_air)
		return FALSE
	return int_air.return_pressure() - env_air.return_pressure() > 2 * ONE_ATMOSPHERE

#undef AQ_RPD_BUILD_MODE
#undef AQ_RPD_DESTROY_MODE
#undef AQ_RPD_PAINT_MODE
