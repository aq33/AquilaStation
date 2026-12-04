// AQUILA - Żandarmeria cz. 2 (D18): dziennik strzałów i zdalnych zmian wieżyczek dla programu „Sterowanie wieżyczkami”.
// Pomysł z Nebuli (NebulaSS13/Nebula, code/game/machinery/turrets/network_turret.dm, AGPLv3), bez jej sieci.

#define AQ_TURRET_LOG_MAX 30

/obj/machinery/porta_turret
	/// Dziennik strzałów i zdalnych zmian, od najstarszego
	var/list/aq_shot_log

/obj/machinery/porta_turret/shootAt(atom/movable/target, turf/bullet_source)
	. = ..()
	if(.)
		aq_turret_log("Strzał ([mode == TURRET_LETHAL ? "zabijanie" : "ogłuszanie"]): [target]")

/// Wpis do dziennika wieżyczki (program „Sterowanie wieżyczkami”)
/obj/machinery/porta_turret/proc/aq_turret_log(text)
	LAZYADD(aq_shot_log, "[station_time_timestamp()] [text]")
	if(length(aq_shot_log) > AQ_TURRET_LOG_MAX)
		aq_shot_log.Cut(1, 2)

#undef AQ_TURRET_LOG_MAX
