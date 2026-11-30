// AQUILA - Żandarmeria cz. 2 (D18): łuk ostrzału, obrót lufy z czasem, promień celowania i dziennik strzałów wieżyczek.
// Zachowanie przeniesione z Nebuli (NebulaSS13/Nebula, code/game/machinery/turrets/_turrets.dm, AGPLv3: traverse,
// turning_rate, bearing_tolerence, turret_ray, dziennik z network_turret.dm), na naszej porta_turret, bez FSM i sieci Nebuli.
// Sprite'y promienia i granic łuku (aquila/icons/obj/machines/aq_sentry_turret.dmi): Nebula icons/obj/turrets.dmi
// (turret_ray, transverse_indicator_left/right), licencja CC BY-SA 3.0.
// Domyślnie aq_traverse = 360 i aq_turn_rate = 0: wieżyczki z map strzelają jak dotąd (dookoła, bez obrotu).

#define AQ_TURRET_LOG_MAX 30

/obj/machinery/porta_turret
	/// Szerokość łuku ostrzału w stopniach, środek łuku to aq_facing. 360 = dookoła
	var/aq_traverse = 360
	/// Kąt środka łuku (0 = północ, zgodnie z ruchem wskazówek zegara), ustawiany z dir
	var/aq_facing = 0
	/// Obrót lufy w stopniach na sekundę; 0 = lufa obraca się od razu
	var/aq_turn_rate = 0
	/// Obecny kąt lufy
	var/aq_bearing = 0
	/// O ile stopni lufa może mijać cel przy strzale
	var/aq_bearing_tolerance = 3
	/// Czas w sekundach bieżącego process(), z niego liczony obrót
	var/aq_process_delta = 2
	/// Cel, w który lufa się obraca (żeby co tik nie losować nowego)
	var/datum/weakref/aq_tracked_target
	/// Dziennik strzałów i zdalnych zmian, od najstarszego
	var/list/aq_shot_log

/obj/machinery/porta_turret/Initialize(mapload)
	. = ..()
	aq_set_facing(dir)

/obj/machinery/porta_turret/Destroy()
	aq_tracked_target = null
	return ..()

/// Ustawia środek łuku na kierunek i kładzie lufę na środku łuku
/obj/machinery/porta_turret/proc/aq_set_facing(new_dir)
	aq_facing = dir2angle(new_dir) || 0
	aq_bearing = aq_facing
	update_icon()

/// Kąt względem środka łuku, od -180 do 180
/obj/machinery/porta_turret/proc/aq_relative_angle(angle)
	. = SIMPLIFY_DEGREES(angle - aq_facing)
	if(. > 180)
		. -= 360

/obj/machinery/porta_turret/proc/aq_angle_in_arc(angle)
	if(aq_traverse >= 360)
		return TRUE
	return abs(aq_relative_angle(angle)) <= aq_traverse / 2

/// Obraca lufę w stronę kąta o tyle, ile zdąży w delta sekund. Przy łuku węższym niż 360 nie przechodzi przez tył.
/// Zwraca TRUE, gdy lufa celuje (w tolerancji).
/obj/machinery/porta_turret/proc/aq_turn_towards(angle, delta)
	var/difference
	if(aq_traverse >= 360)
		difference = closer_angle_difference(aq_bearing, angle)
	else
		difference = aq_relative_angle(angle) - aq_relative_angle(aq_bearing)
	if(aq_turn_rate > 0)
		var/max_step = aq_turn_rate * delta
		difference = clamp(difference, -max_step, max_step)
	if(difference)
		aq_bearing = SIMPLIFY_DEGREES(aq_bearing + difference)
		update_icon()
	return abs(closer_angle_difference(aq_bearing, angle)) <= aq_bearing_tolerance

/obj/machinery/porta_turret/process(delta_time)
	aq_process_delta = (isnum(delta_time) && delta_time > 0) ? delta_time : 2
	return ..()

/// Cel, w który lufa już się obraca, ma pierwszeństwo przed losowaniem
/obj/machinery/porta_turret/tryToShootAt(list/atom/movable/targets, list/turf/valid_shot_turfs)
	if(aq_turn_rate)
		var/atom/movable/tracked = aq_tracked_target?.resolve()
		if(tracked && (tracked in targets))
			targets -= tracked
			if(target(tracked, valid_shot_turfs["[tracked.z]"]))
				return TRUE
	return ..()

/obj/machinery/porta_turret/target(atom/movable/target, turf/bullet_source)
	if(!target || (aq_traverse >= 360 && !aq_turn_rate))
		return ..()
	var/angle = get_angle(base || src, target)
	// Poza łukiem: wieżyczka nie widzi celu, tryToShootAt szuka następnego
	if(!aq_angle_in_arc(angle))
		return FALSE
	if(aq_turn_rate && !manual_control)
		aq_tracked_target = WEAKREF(target)
		if(!aq_turn_towards(angle, aq_process_delta))
			popUp()
			return TRUE // zajęta celem, lufa jeszcze się obraca
	else
		aq_turn_towards(angle, 0)
	return ..()

/obj/machinery/porta_turret/shootAt(atom/movable/target, turf/bullet_source)
	. = ..()
	if(.)
		aq_turret_log("Strzał ([mode == TURRET_LETHAL ? "zabijanie" : "ogłuszanie"]): [target]")

/// Wpis do dziennika wieżyczki (program „Sterowanie wieżyczkami”)
/obj/machinery/porta_turret/proc/aq_turret_log(text)
	LAZYADD(aq_shot_log, "[station_time_timestamp()] [text]")
	if(length(aq_shot_log) > AQ_TURRET_LOG_MAX)
		aq_shot_log.Cut(1, 2)

/// Przykręcona wieżyczka z łukiem patrzy tam, gdzie patrzy przykręcający
/obj/machinery/porta_turret/attackby(obj/item/I, mob/user, params)
	var/was_anchored = anchored
	. = ..()
	if(!was_anchored && anchored && aq_traverse < 360 && user)
		setDir(user.dir)
		aq_set_facing(user.dir)
		to_chat(user, "<span class='notice'>Łuk ostrzału [src] jest teraz zwrócony w stronę, w którą patrzysz.</span>")

/obj/machinery/porta_turret/examine(mob/user)
	. = ..()
	if(aq_traverse < 360)
		. += "<span class='notice'>Strzela tylko w łuku [aq_traverse]° przed sobą, granice łuku widać na podstawie. Łuk ustawia się przy przykręcaniu kluczem: wieżyczka patrzy tam, gdzie ty.</span>"

/obj/machinery/porta_turret/update_icon()
	. = ..()
	if(aq_traverse >= 360 && !aq_turn_rate)
		return
	if(!anchored || (machine_stat & BROKEN))
		return
	if(aq_traverse < 360)
		for(var/side in list(-1, 1))
			var/image/edge = image('aquila/icons/obj/machines/aq_sentry_turret.dmi', side < 0 ? "transverse_indicator_left" : "transverse_indicator_right")
			edge.appearance_flags = KEEP_APART | RESET_TRANSFORM | TILE_BOUND
			edge.layer = layer - 0.01
			var/matrix/edge_matrix = matrix()
			edge_matrix.Turn(aq_facing + side * aq_traverse / 2)
			edge.transform = edge_matrix
			add_overlay(edge)
	if(!on || !raised || !powered())
		return
	var/image/ray = image('aquila/icons/obj/machines/aq_sentry_turret.dmi', "turret_ray")
	ray.appearance_flags = KEEP_APART | RESET_COLOR | RESET_TRANSFORM | TILE_BOUND
	ray.plane = ABOVE_LIGHTING_PLANE
	ray.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	ray.color = mode == TURRET_LETHAL ? "#ff4040" : "#ffd040"
	var/matrix/ray_matrix = matrix()
	ray_matrix.Translate(0, world.icon_size * 0.5 + 4)
	ray_matrix.Scale(1, 4)
	ray_matrix.Turn(aq_bearing)
	ray.transform = ray_matrix
	add_overlay(ray)

#undef AQ_TURRET_LOG_MAX
