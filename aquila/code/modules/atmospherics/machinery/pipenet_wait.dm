// AQUILA - włączone urządzenie z wczytywanego szablonu (ruina, losowy pokój, silnik) dostaje przetwarzanie atmosfery
// już w Initialize, a sieć rur buduje mu dopiero setup_template_machinery(). Jeśli podsystem atmosfery odpali
// w tej przerwie, process_atmos() urządzenia czytał parents[i] == null („Cannot modify null.update” w mieszaczu,
// misja Opuszczona stacja). Takie urządzenie czeka ten tick i zgłasza przebudowę jak update_parents().
// Wołane z process_atmos_machinery() (hook w code/controllers/subsystem/air.dm).

/// TRUE, gdy maszyna nie ma jeszcze zbudowanej sieci rur i ten tick przetwarzania trzeba pominąć
/obj/machinery/proc/aq_waiting_for_pipenet()
	return FALSE

/obj/machinery/atmospherics/components/aq_waiting_for_pipenet()
	for(var/i in 1 to device_type)
		if(!parents[i])
			SSair.add_to_rebuild_queue(src)
			return TRUE
	return FALSE
