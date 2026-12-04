/// AQUILA - skala wizualna overmapy.
/// Okręty na poziomach overmapy rysują się mniejsze: OVERMAP_VISUAL_SCALE × proporcja typu (proporcje ze zrzutów: stare duże
/// sprite'y i Padalec 1, Atlas i Von Neumann 1,5, myśliwce 0,5). Odległości, prędkości, zasięgi, AI i hitboksy zostają jak
/// dawniej: zmienia się tylko macierz rysowania (hook w /obj/structure/overmap/process(), physics.dm).
/// Okręty z nowymi sprite'ami (ship_sprites.dm) rysują się 1:1 ze swoich pikseli i proporcji nie mają.
/// Aspala dostaje z powrotem dawny duży sprite; hitbox liczy się wtedy z dzisiejszego sprite'a (overmap_hitbox_icon),
/// a środek rysunku stoi tam, gdzie był środek dzisiejszego sprite'a.
/// Efekt trafienia pocisku rysuje się na obrysie kadłuba, a nie przy rogu hitboksu.
/// Obrysy sprite'ów: tools/overmap_scale/sprite_bounds.py -> overmap_sprite_bounds.dm
/// Myśliwce na pokładzie (hangar, doki) mają sprite'y przerysowane w 192×192 (Scale2x z dawnych 96×96, aquila/icons/overmap/fighters/),
/// żeby w kabinie zmieścił się człowiek, a hitbox na pokładzie ma rozmiar kadłuba: lekki 4×4 pola, ciężki 6×6, SolGov 5×5.

/obj/structure/overmap
	/// AQUILA - rozmiar na mapie względem proporcji ze zrzutów; null = 1, a dla MASS_TINY OVERMAP_TINY_PROPORTION
	var/overmap_display_proportion
	/// AQUILA - sprite, z którego liczony jest hitbox, gdy okręt rysuje się innym (starym, dużym) sprite'em
	var/overmap_hitbox_icon
	var/overmap_hitbox_state
	/// AQUILA - rozmiar poza overmapą (na pokładzie okrętu)
	var/deck_display_proportion = 1
	/// AQUILA - ile razy klatka ikony pokładowej jest większa od dawnej (myśliwce przerysowane Scale2x: 2). Środek okrętu
	/// (get_center) i odstępy liczą się z pixel_collision_size, więc ten bierze rozmiar dawnej klatki.
	var/deck_sprite_scale = 1
	/// AQUILA - ikona i stan na pokładzie z chwili wylotu na overmapę (zestaw malowania zmienia ikonę z definicji typu)
	var/deck_icon
	var/deck_icon_state

// Hitbox na pokładzie = kadłub sprite'a 192×192 (kadłub lekkiego 114×164, ciężkiego 186×180, SolGov 150×174 px).
// pixel_w/pixel_z trzymają środek klatki w środku hitboksu, z dawnym przesunięciem 4 px w dół.
/obj/structure/overmap/small_craft/combat/light
	icon = 'aquila/icons/overmap/fighters/fighter.dmi'
	deck_sprite_scale = 2
	bound_width = 128
	bound_height = 128
	pixel_w = -32
	pixel_z = -36

/obj/structure/overmap/small_craft/combat/heavy
	icon = 'aquila/icons/overmap/fighters/heavy_fighter.dmi'
	deck_sprite_scale = 2
	bound_width = 192
	bound_height = 192
	pixel_w = 0
	pixel_z = -4

/obj/structure/overmap/small_craft/combat/solgov
	icon = 'aquila/icons/overmap/fighters/solgov_fighter.dmi'
	deck_sprite_scale = 2
	bound_width = 160
	bound_height = 160
	pixel_w = -16
	pixel_z = -20
	flight_pixel_w = -78
	flight_pixel_z = -80
	// nie ma nowego sprite'a na overmapę: rysuje się ikoną pokładową, która ma teraz dwa razy więcej pikseli
	overmap_display_proportion = OVERMAP_TINY_PROPORTION / 2

// Myśliwce Syndykatu zostają przy dawnym sprite'cie i hitboksie 2×2: stoją w zatokach map PvP i we wnętrzach abordażu
// lotniskowców, które nie mają miejsca na większe
/obj/structure/overmap/small_craft/combat/light/syndicate
	deck_sprite_scale = 1
	bound_width = 64
	bound_height = 64
	pixel_w = -16
	pixel_z = -20

// Malowanie tylko dla Rapiera NT: myśliwiec Syndykatu (podtyp) ma hitbox 2×2 pod dawny sprite i dostałby rysunek 192 px
/obj/item/colorizer/fighterace
	apply_icon = 'aquila/icons/overmap/fighters/fighter_ace.dmi'
	forbidden_targets = list(/obj/structure/overmap/small_craft/combat/light/syndicate)

/obj/item/colorizer/fightercindy
	apply_icon = 'aquila/icons/overmap/fighters/fighter_cindy.dmi'
	forbidden_targets = list(/obj/structure/overmap/small_craft/combat/light/syndicate)

/// Rozmiar kolizji z klatki obecnej ikony; ikona pokładowa przerysowana w większej rozdzielczości liczy się jak dawna
/obj/structure/overmap/proc/set_collision_from_icon()
	var/icon/I = icon(icon, icon_state, SOUTH)
	var/divisor = uses_native_sprite() ? 1 : deck_sprite_scale
	pixel_collision_size_x = I.Width() / divisor
	pixel_collision_size_y = I.Height() / divisor

/// Pole, od którego (lewym dolnym rogiem) kadłub o hitboksie width×height px mieści się bez ścian i gęstych obiektów,
/// obejmując pole near; najmniejsze przesunięcie najpierw. null, gdy nigdzie się nie mieści. Mobów nie liczy (zejdą).
/proc/fighter_fit_turf(turf/near, width, height, list/ignore)
	if(!near)
		return null
	var/tiles_x = max(1, CEILING(width / world.icon_size, 1))
	var/tiles_y = max(1, CEILING(height / world.icon_size, 1))
	for(var/shift in 0 to tiles_x + tiles_y - 2)
		for(var/dx in 0 to min(shift, tiles_x - 1))
			var/dy = shift - dx
			if(dy >= tiles_y)
				continue
			var/turf/origin = locate(near.x - dx, near.y - dy, near.z)
			if(origin && fighter_footprint_clear(origin, tiles_x, tiles_y, ignore))
				return origin
	return null

/proc/fighter_footprint_clear(turf/origin, tiles_x, tiles_y, list/ignore)
	if(!locate(origin.x + tiles_x - 1, origin.y + tiles_y - 1, origin.z))
		return FALSE
	for(var/atom/A as anything in bounds((origin.x - 1) * world.icon_size + 1, (origin.y - 1) * world.icon_size + 1, tiles_x * world.icon_size, tiles_y * world.icon_size, origin.z))
		if(A.density && !ismob(A) && !(A in ignore))
			return FALSE
	return TRUE

/// Katapulta łapie myśliwiec lewym dolnym polem hitboksu w punkcie dawnego myśliwca 2×2; większy przesuwa się w lewo
/// i w dół o połowę nadmiaru, żeby stał na środku szyny.
/obj/structure/fighter_launcher/on_entered(datum/source, atom/movable/AM)
	. = ..()
	if(mag_locked != AM)
		return
	var/shift = round((AM.bound_width / world.icon_size - 2) / 2)
	if(shift <= 0)
		return
	// tylko zaraz po złapaniu (punkt jak w on_entered), a nie przy przesunięciu na pole samej katapulty
	var/center_x = (dir & (NORTH|SOUTH)) ? x + 1 : x + 2
	var/center_y = (dir & (NORTH|SOUTH)) ? y + 1 : y
	if(AM.x != center_x || AM.y != center_y)
		return
	var/turf/T = locate(AM.x - shift, AM.y - shift, AM.z)
	if(T)
		AM.forceMove(T)

/// Obrys stanu ikony z tabeli generowanej: list(klatka x, klatka y, kadłub x, kadłub y, przesunięcie środka x, y) albo null
/proc/overmap_sprite_bounds_of(icon_file, state)
	return GLOB.overmap_sprite_bounds["[icon_file]|[state]"]

/// Łączna skala rysowania w tym miejscu: poza poziomami overmapy deck_display_proportion (1, chyba że typ ustawi inaczej)
/obj/structure/overmap/proc/overmap_display_scale()
	if(!z || !SSmapping.level_trait(z, ZTRAIT_OVERMAP))
		return deck_display_proportion
	if(uses_native_sprite())
		return 1
	var/proportion = overmap_display_proportion
	if(isnull(proportion))
		proportion = (mass <= MASS_TINY) ? OVERMAP_TINY_PROPORTION : 1
	return OVERMAP_VISUAL_SCALE * proportion

/// Obrys sprite'a, którym okręt się rysuje
/obj/structure/overmap/proc/overmap_display_bounds()
	// nowe sprite'y nie mają stanów uszkodzeń, a frachtowce i małe jednostki zmieniają stan w grze
	return overmap_sprite_bounds_of(icon, uses_native_sprite() ? icon_state : initial(icon_state))

/// Obrys sprite'a, z którego liczony jest hitbox (dzisiejszy wygląd)
/obj/structure/overmap/proc/overmap_hitbox_bounds()
	if(overmap_hitbox_icon)
		return overmap_sprite_bounds_of(overmap_hitbox_icon, overmap_hitbox_state)
	return overmap_display_bounds()

/// Dokłada do macierzy obrotu skalę wizualną i przesunięcie, które trzyma środek kadłuba w środku dzisiejszego sprite'a.
/// BYOND obraca i skaluje wokół środka klatki ikony, więc bez przesunięcia stary sprite w większej klatce albo kadłub
/// przesunięty w klatce odjechałby od hitboksu.
/obj/structure/overmap/proc/apply_overmap_display(matrix/M, rot_angle)
	var/k = overmap_display_scale()
	var/list/disp = overmap_display_bounds()
	var/list/ref = overmap_hitbox_bounds()
	if(k == 1 && !overmap_hitbox_icon)
		return
	M.Scale(k, k)
	if(!disp || !ref)
		return
	// środek kadłuba = środek klatki + obrócone przesunięcie środka; dzisiejszy sprite rysował się bez skali
	var/off_x = ref[5] - k * disp[5]
	var/off_y = ref[6] - k * disp[6]
	var/c = cos(rot_angle)
	var/s = sin(rot_angle)
	M.Translate((ref[1] - disp[1]) / 2 + off_x * c + off_y * s, (ref[2] - disp[2]) / 2 - off_x * s + off_y * c)

/// Ustawia hitbox z dzisiejszego sprite'a i od razu rysuje okręt w skali (zanim fizyka zrobi pierwszy tik)
/obj/structure/overmap/proc/apply_overmap_hitbox()
	var/list/ref = overmap_hitbox_bounds()
	if(overmap_hitbox_icon && ref)
		pixel_collision_size_x = ref[1]
		pixel_collision_size_y = ref[2]
	var/matrix/M = matrix()
	M.Turn(angle)
	apply_overmap_display(M, angle)
	transform = M

/obj/structure/overmap/Initialize(mapload)
	. = ..()
	if(deck_sprite_scale != 1)
		set_collision_from_icon()
	apply_overmap_hitbox()

/// Punkt na obrysie kadłuba najbliższy kierunkowi, z którego przyleciał pocisk, w pikselach względem lewego dolnego
/// rogu pola okrętu. Kadłub przybliżony elipsą o półosiach z obrysu sprite'a; pocisk już w środku zostaje na miejscu.
/obj/structure/overmap/proc/overmap_hull_point(px, py)
	var/list/local = overmap_hull_local(px, py)
	if(!local)
		return null
	var/c = cos(angle)
	var/s = sin(angle)
	return list(local[5] + local[1] * c + local[2] * s, local[6] - local[1] * s + local[2] * c)

/// Ten sam punkt obrysu w układzie okrętu (dziób = +y, prawa burta = +x):
/// list(x, y, półoś szerokości, półoś długości, środek kadłuba x, środek kadłuba y)
/obj/structure/overmap/proc/overmap_hull_local(px, py)
	var/list/disp = overmap_display_bounds()
	var/list/ref = overmap_hitbox_bounds()
	if(!disp || !ref)
		return null
	var/k = overmap_display_scale()
	var/c = cos(angle)
	var/s = sin(angle)
	var/cx = ref[1] / 2 + ref[5] * c + ref[6] * s + pixel_x
	var/cy = ref[2] / 2 - ref[5] * s + ref[6] * c + pixel_y
	var/dx = px - cx
	var/dy = py - cy
	var/lx = dx * c - dy * s
	var/ly = dx * s + dy * c
	var/a = max(4, disp[3] * k / 2)
	var/b = max(4, disp[4] * k / 2)
	var/r = sqrt((lx / a) ** 2 + (ly / b) ** 2)
	if(r > 1)
		lx /= r
		ly /= r
	return list(lx, ly, a, b, cx, cy)

/obj/structure/overmap/bullet_act(obj/item/projectile/P)
	. = ..()
	if(QDELETED(src) || QDELETED(P) || !P.impact_effect_type)
		return
	if(. == BULLET_ACT_FORCE_PIERCE || (!isnull(.) && !.)) // tarcza wchłonęła albo odbiła pocisk
		return
	if(overmap_display_scale() == 1 && !overmap_hitbox_icon)
		return
	var/list/point = overmap_hull_point((P.x - x) * 32 + P.pixel_x + 16, (P.y - y) * 32 + P.pixel_y + 16)
	if(!point)
		return
	new P.impact_effect_type(get_turf(src), point[1] - 16, point[2] - 16)
	P.impact_effect_type = null // projectile/on_hit narysowałby drugi efekt przy rogu hitboksu

// Proporcje ze zrzutów: Von Neumann jest na nich półtora raza większy od dzisiejszego sprite'a
/obj/structure/overmap/nanotrasen/solgov/vnc
	overmap_display_proportion = 1.5

// Stary duży sprite dla Aspali (okręt bez nowego sprite'a)

/obj/structure/overmap/syndicate/ai/submarine
	icon = 'nsv13/icons/overmap/syndicate/submarine.dmi'
	icon_state = "submarine"
	damage_states = TRUE
	overmap_hitbox_icon = 'nsv13/icons/overmap/new/syndicate/cruiser.dmi'
	overmap_hitbox_state = "aspala"

/obj/structure/overmap/syndicate/ai/submarine/elite
	icon_state = "submarine"
	overmap_hitbox_state = "aspala_elite"
