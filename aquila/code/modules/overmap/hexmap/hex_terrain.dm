// AQUILA - teren kafli mapy hex (raport/ftl_mapa_06_plan_pr.md, PR B). Rodzaje i rozmieszczenie jak w makiecie v4:
// teren wokół układów według ich typu, miny przy fortecach Syndykatu, tunele w parach. Ten teren trafia do zapisu kampanii.
// Układ „Trzy szlaki” (config/starmap/hexmap_layout.json) daje stały teren z makiety; bez niego teren powstaje wokół układów.
// Dryfujące burze, ławice karpi i komety (asteroidy w ruchu) losują się co rundę; nieznane sygnały i pola anomalii
// pojawiają się losowo w trakcie rundy i znikają, gdy okręt je zbada (odleci z kafla). Tunel to para pól anomalii.

GLOBAL_LIST_EMPTY(hex_terrains)

/// Rodzaj terenu po identyfikatorze (HEX_TERRAIN_*)
/proc/hex_terrain(id)
	RETURN_TYPE(/datum/hex_terrain)
	if(!length(GLOB.hex_terrains))
		for(var/path in subtypesof(/datum/hex_terrain))
			var/datum/hex_terrain/T = new path
			GLOB.hex_terrains[T.id] = T
	return GLOB.hex_terrains[id || HEX_TERRAIN_EMPTY]

/datum/hex_terrain
	var/id
	var/name
	var/desc
	/// Zatrzymuje skok: okręt i floty nie przelatują przez ten kafel
	var/stops = TRUE
	/// Nikt nie może tu wlecieć
	var/blocks = FALSE
	/// Losowany co rundę albo w trakcie rundy, nie trafia do zapisu kampanii
	var/moving = FALSE
	/// Tło (parallax_property) układu kafla
	var/parallax
	/// Eventy środowiska z puli kafla (typy /datum/round_event_control)
	var/list/events = list()
	/// Antagoniści z puli kafla (losują się razem z eventami, z minimum graczy eventu)
	var/list/antags = list()

/datum/hex_terrain/empty
	id = HEX_TERRAIN_EMPTY
	name = "Pusta przestrzeń"
	desc = "Bez efektów środowiska."
	stops = FALSE
	events = list(
		/datum/round_event_control/aquila_stray_cargo,
		/datum/round_event_control/dolphin_migration,
		/datum/round_event_control/aquila_hex_rescue_pod,
		/datum/round_event_control/aquila_hex_economic_news,
		/datum/round_event_control/aquila_hex_trivial_news,
		/datum/round_event_control/aquila_hex_mundane_news,
		/datum/round_event_control/aquila_hex_news_report,
		/datum/round_event_control/aquila_hex_pda_spam,
		/datum/round_event_control/aquila_hex_fax_spam,
		/datum/round_event_control/aquila_hex_cargo_gifts,
		/datum/round_event_control/aquila_hex_centcom_questionnaire,
		/datum/round_event_control/aquila_hex_money_bonus,
		/datum/round_event_control/aquila_hex_atmos_leak,
		/datum/round_event_control/aquila_hex_canister_leak,
		/datum/round_event_control/aquila_hex_disposals_clog,
		/datum/round_event_control/aquila_hex_station_incident_hay_fever,
	)

/datum/hex_terrain/asteroids
	id = HEX_TERRAIN_ASTEROIDS
	name = "Pole asteroid"
	desc = "Pył i meteory uderzają w kadłub."
	parallax = "rocks"
	events = list(
		/datum/round_event_control/space_dust,
		/datum/round_event_control/meteor_wave/major_dust,
		/datum/round_event_control/asteroid_impact,
		/datum/round_event_control/meteor_wave,
		/datum/round_event_control/meteor_wave/threatening,
		/datum/round_event_control/meteor_wave/catastrophic,
		/datum/round_event_control/immovable_rod,
		/datum/round_event_control/aquila_hex_comet_expulsion,
		/datum/round_event_control/aquila_hex_lone_hunter,
		/datum/round_event_control/aquila_hex_belt_rats,
		/datum/round_event_control/aquila_hex_xenohive,
		/datum/round_event_control/aquila_hex_fun_swarm,
		/datum/round_event_control/aquila_hex_resource_drift,
		/datum/round_event_control/aquila_hex_bluespace_crystal_infestation,
		/datum/round_event_control/aquila_hex_hog,
		// dawna kometa: dryfujące asteroidy z lodowym ogonem
		/datum/round_event_control/aquila_hex_comet_tail,
		/datum/round_event_control/aquila_hex_rich_comet,
		/datum/round_event_control/aquila_hex_slimes_spawn_horde,
		/datum/round_event_control/aquila_hex_stray_facehugger,
		/datum/round_event_control/aquila_hex_comet_belt,
		/datum/round_event_control/aquila_hex_metroid_infestation,
		/datum/round_event_control/aquila_hex_abominable_infestation,
	)
	antags = list(
		/datum/round_event_control/spider_infestation,
		/datum/round_event_control/crystal_invasion,
		/datum/round_event_control/blob,
		/datum/round_event_control/alien_infestation,
		/datum/round_event_control/aquila_hex_changeling_meteor,
	)

/datum/hex_terrain/junk
	id = HEX_TERRAIN_JUNK
	name = "Złomowisko"
	desc = "Gruz i wraki po bitwach, przy pirackich bazach."
	parallax = "graveyard"
	events = list(
		/datum/round_event_control/aquila_stray_cargo/syndicate,
		/datum/round_event_control/meteor_wave/meaty,
		/datum/round_event_control/immovable_rod,
		/datum/round_event_control/aquila_hex_rogue_drone_swarm,
		/datum/round_event_control/aquila_hex_wreck_graveyard,
		/datum/round_event_control/aquila_hex_loot_pod,
		/datum/round_event_control/aquila_hex_station_incident_mimic,
		/datum/round_event_control/aquila_hex_rogue_maint_drones,
		/datum/round_event_control/aquila_hex_old_vendotron,
		/datum/round_event_control/aquila_hex_mimite_infestation,
	)
	antags = list(
		/datum/round_event_control/aquila_hex_abandoned_ipc,
		/datum/round_event_control/spawn_swarmer,
		/datum/round_event_control/aquila_rogue_drone,
		/datum/round_event_control/morph,
		/datum/round_event_control/horror,
		/datum/round_event_control/blood_worm,
		/datum/round_event_control/alien_infestation,
		/datum/round_event_control/salvagers,
	)

/datum/hex_terrain/nebula
	id = HEX_TERRAIN_NEBULA
	name = "Mgławica"
	desc = "Gęsty gaz. Przelot bez zatrzymania."
	stops = FALSE
	parallax = "nebula-thick"
	events = list(
		/datum/round_event_control/anomaly/anomaly_hallucination,
		/datum/round_event_control/aurora_caelus,
		/datum/round_event_control/aquila_hex_nebula_flicker,
		/datum/round_event_control/aquila_hex_lone_hunter,
		/datum/round_event_control/aquila_hex_eye_horror,
	)
	antags = list(
		/datum/round_event_control/pirates,
		/datum/round_event_control/revenant,
		/datum/round_event_control/shadow_demon,
		/datum/round_event_control/obsessed,
		/datum/round_event_control/ninja,
		/datum/round_event_control/aq_enigmatic,
	)

/datum/hex_terrain/storm
	id = HEX_TERRAIN_STORM
	name = "Burza"
	desc = "Wyładowania w instalacji, prawa jonowe SI i zanik łączności. Część burz dryfuje."
	parallax = "quasar"
	events = list(
		/datum/round_event_control/electrical_storm,
		/datum/round_event_control/processor_overload,
		/datum/round_event_control/aquila_hex_storm_discharge,
		/datum/round_event_control/aquila_hex_apc_damage,
		/datum/round_event_control/aquila_hex_sensor_jamming,
		/datum/round_event_control/aquila_hex_apc_scramble,
		/datum/round_event_control/aquila_hex_electrical_fire,
		/datum/round_event_control/aquila_hex_grub_infestation,
		/datum/round_event_control/aquila_hex_powercreeper,
		/datum/round_event_control/ion_storm,
		/datum/round_event_control/communications_blackout,
		/datum/round_event_control/anomaly,
		/datum/round_event_control/aquila_hex_emp_storm,
		/datum/round_event_control/aquila_hex_computer_damage,
		/datum/round_event_control/aquila_hex_computer_update,
		/datum/round_event_control/aquila_hex_new_space_law,
		/datum/round_event_control/aquila_hex_door_runtime,
	)
	antags = list(
		HEX_POOL_MALF,
		/datum/round_event_control/pulse_demon,
		/datum/round_event_control/aquila_rogue_drone,
	)

/datum/hex_terrain/radiation
	id = HEX_TERRAIN_RADIATION
	name = "Promieniowanie"
	desc = "Burze radiacyjne i radioaktywny szlam."
	parallax = "radiation_cloud"
	events = list(
		/datum/round_event_control/radiation_storm,
		/datum/round_event_control/radiation_storm/deadly,
		/datum/round_event_control/radioactive_sludge,
		/datum/round_event_control/aquila_hex_radiation_leak,
		/datum/round_event_control/aquila_hex_disease_outbreak_floor,
		/datum/round_event_control/aquila_hex_irradiated_mouse,
		/datum/round_event_control/aquila_hex_mold,
		/datum/round_event_control/aquila_hex_spontaneous_malignant_organ,
	)
	antags = list(
		/datum/round_event_control/aquila_teratoma,
		/datum/round_event_control/sentient_disease,
		/datum/round_event_control/monkey_uprising,
		/datum/round_event_control/morph,
	)

/datum/hex_terrain/flare
	id = HEX_TERRAIN_FLARE
	name = "Aktywność gwiazdy"
	desc = "Rozbłyski przy gwiazdach i supernowych."
	parallax = "supernova_planet"
	events = list(
		/datum/round_event_control/aquila_hex_solar_flare,
		/datum/round_event_control/aquila_hex_solar_storm,
		/datum/round_event_control/aquila_hex_emp_storm,
		/datum/round_event_control/aquila_hex_tear,
		/datum/round_event_control/aquila_hex_demon_incursion,
	)
	antags = list(
		/datum/round_event_control/pulse_demon,
		/datum/round_event_control/shadow_demon,
		/datum/round_event_control/slaughter,
		/datum/round_event_control/sinfuldemon,
		/datum/round_event_control/devil,
		/datum/round_event_control/aquila_hex_cult_portal,
	)

/datum/hex_terrain/anomalies
	id = HEX_TERRAIN_ANOMALIES
	name = "Pole anomalii"
	desc = "Anomalie na pokładzie do zneutralizowania. Znika po zbadaniu. Para pól to tunel czasoprzestrzenny: wejście przenosi na drugi koniec."
	moving = TRUE
	parallax = "pitchblack"
	events = list(
		/datum/round_event_control/anomaly,
		/datum/round_event_control/anomaly/anomaly_bluespace,
		/datum/round_event_control/anomaly/anomaly_delimber,
		/datum/round_event_control/anomaly/anomaly_flux,
		/datum/round_event_control/anomaly/anomaly_grav,
		/datum/round_event_control/anomaly/anomaly_hallucination,
		/datum/round_event_control/anomaly/anomaly_pyro,
		/datum/round_event_control/anomaly/anomaly_vortex,
		/datum/round_event_control/anomaly/anomaly_fluid,
		/datum/round_event_control/aquila_magnetic_field,
		/datum/round_event_control/aquila_hex_drive_instability,
		/datum/round_event_control/aquila_hex_bluespace_interphase,
		/datum/round_event_control/aquila_hex_bluespace_rifts,
		/datum/round_event_control/aquila_hex_anomaly_bioscrambler,
		/datum/round_event_control/aquila_hex_anomaly_radiation,
		/datum/round_event_control/aquila_hex_anomaly_storm,
		/datum/round_event_control/aquila_hex_anomaly_frost,
		/datum/round_event_control/aquila_hex_anomaly_gas,
		/datum/round_event_control/aquila_hex_anomaly_lifebringer,
		/datum/round_event_control/aquila_hex_anomaly_insanity_pulse,
		/datum/round_event_control/aquila_hex_anomaly_blood,
		/datum/round_event_control/aquila_hex_anomaly_dimensional,
		/datum/round_event_control/aquila_hex_artifact,
		// dawny tunel czasoprzestrzenny
		/datum/round_event_control/wormholes,
		/datum/round_event_control/aquila_hex_ian_storm,
		/datum/round_event_control/aquila_hex_hivebots,
		/datum/round_event_control/aquila_hex_tear_honk,
	)
	antags = list(
		/datum/round_event_control/aquila_chrono_legionnaire,
		/datum/round_event_control/paradox_clone,
		/datum/round_event_control/portal_storm_kurwinox,
		/datum/round_event_control/portal_storm_syndicate,
		/datum/round_event_control/obsessed,
		/datum/round_event_control/abductor,
		/datum/round_event_control/aquila_hex_living_lube,
	)

/datum/hex_terrain/gravity
	id = HEX_TERRAIN_GRAVITY
	name = "Anomalia grawitacyjna"
	desc = "Wahania grawitacji wokół czarnych dziur i dysków akrecyjnych."
	parallax = "accretiondisk_planet"
	events = list(
		/datum/round_event_control/aquila_hex_gravity_failure,
		/datum/round_event_control/aquila_hex_dark_matter_influx,
		/datum/round_event_control/aquila_hex_harmonic_surge,
		/datum/round_event_control/aquila_hex_damper_recalibration,
		/datum/round_event_control/aquila_hex_locker_entanglement,
	)
	antags = list(
		/datum/round_event_control/bingle,
		/datum/round_event_control/voidwalker,
		/datum/round_event_control/aquila_hex_fleshmind,
	)

/datum/hex_terrain/carp
	id = HEX_TERRAIN_CARP
	name = "Ławica karpi"
	desc = "Dryfuje po mapie, karpie atakują kadłub."
	moving = TRUE
	events = list(
		/datum/round_event_control/carp_migration,
		/datum/round_event_control/aquila_hex_carp_migration_koi,
		/datum/round_event_control/aquila_hex_gnat_migration,
		/datum/round_event_control/aquila_hex_jellyfish_migration,
		/datum/round_event_control/aquila_hex_ray_migration,
		/datum/round_event_control/aquila_hex_shark_migration,
		/datum/round_event_control/aquila_hex_whale_migration,
	)
	antags = list(
		/datum/round_event_control/space_dragon,
	)

/datum/hex_terrain/black_hole
	id = HEX_TERRAIN_BLACK_HOLE
	name = "Czarna dziura"
	desc = "Nieprzelotna dla wszystkich."
	blocks = TRUE

/datum/hex_terrain/mines
	id = HEX_TERRAIN_MINES
	name = "Pole minowe"
	desc = "Miny Syndykatu przy bazach i bramie."
	events = list(
		/datum/round_event_control/aquila_hex_intercepted_contraband,
		/datum/round_event_control/aquila_hex_syndie_bombsquad,
		/datum/round_event_control/aquila_hex_syndicate_assassination,
	)
	antags = list(
		/datum/round_event_control/operative,
		/datum/round_event_control/infiltrators,
		/datum/round_event_control/portal_storm_syndicate,
		/datum/round_event_control/aquila_hex_derelict_syndicate_cyborg,
		/datum/round_event_control/aquila_hex_sleeper_agent,
		/datum/round_event_control/sappers,
	)

/datum/hex_terrain/signal
	id = HEX_TERRAIN_SIGNAL
	name = "Nieznany sygnał"
	desc = "Wrak, kapsuła albo zasadzka. Przelot bez zatrzymania, znika po zbadaniu."
	stops = FALSE
	moving = TRUE
	events = list(
		/datum/round_event_control/aquila_stray_cargo,
		/datum/round_event_control/aquila_stray_cargo/syndicate,
		/datum/round_event_control/aquila_hex_rescue_pod,
		/datum/round_event_control/aquila_hex_freighter_attack,
		/datum/round_event_control/aquila_hex_wreck_graveyard,
		/datum/round_event_control/aquila_hex_loot_pod,
		/datum/round_event_control/aquila_hex_mimics_invasion,
		/datum/round_event_control/aquila_hex_cat_surgeon,
		/datum/round_event_control/aquila_hex_resource_pods,
		/datum/round_event_control/aquila_hex_derelict_satellite,
		/datum/round_event_control/aquila_hex_travelling_trader,
		/datum/round_event_control/aquila_hex_mystery_gift,
	)
	antags = list(
		/datum/round_event_control/fugitives,
		/datum/round_event_control/aquila_prisoner_transfer,
		/datum/round_event_control/aquila_stray_cargo/lost_crew,
		/datum/round_event_control/horror,
		/datum/round_event_control/morph,
		/datum/round_event_control/paradox_clone,
		/datum/round_event_control/ninja,
	)

/datum/hex
	/// Drugi koniec tunelu czasoprzestrzennego
	var/datum/hex/wormhole_pair

/datum/hex/proc/terrain_datum()
	RETURN_TYPE(/datum/hex_terrain)
	return hex_terrain(terrain)

/// Pula eventów prawdziwego układu: według jego typu ze starmap.json
/datum/hex/proc/pool_terrain()
	RETURN_TYPE(/datum/hex_terrain)
	if(!system || istype(system, /datum/star_system/random/hex_empty))
		return terrain_datum()
	var/static/list/by_tag = list(
		"debris" = HEX_TERRAIN_ASTEROIDS,
		"radioactive" = HEX_TERRAIN_RADIATION,
		"nebula" = HEX_TERRAIN_NEBULA,
		"gas" = HEX_TERRAIN_NEBULA,
		"quasar" = HEX_TERRAIN_STORM,
		"accretiondisk" = HEX_TERRAIN_GRAVITY,
		"blackhole" = HEX_TERRAIN_GRAVITY,
		"graveyard" = HEX_TERRAIN_JUNK,
		"pirate" = HEX_TERRAIN_JUNK,
		"supernova" = HEX_TERRAIN_FLARE,
		"demonstar" = HEX_TERRAIN_FLARE,
		"wormhole" = HEX_TERRAIN_ANOMALIES,
		"icefield" = HEX_TERRAIN_ASTEROIDS,
		"ice_planet" = HEX_TERRAIN_ASTEROIDS,
		"hazardous" = HEX_TERRAIN_CARP,
	)
	return hex_terrain(by_tag[system.system_type?["tag"]])

/// Zmienia teren kafla i tło jego pustego układu
/datum/hex/proc/set_terrain(new_terrain)
	terrain = new_terrain || HEX_TERRAIN_EMPTY
	if(terrain != HEX_TERRAIN_ANOMALIES && wormhole_pair)
		// Tunel ma dwa końce: drugi koniec bez pary prowadziłby donikąd, więc znika razem z tym
		var/datum/hex/other_end = wormhole_pair
		wormhole_pair = null
		if(other_end.wormhole_pair == src)
			other_end.wormhole_pair = null
			if(other_end.terrain == HEX_TERRAIN_ANOMALIES)
				other_end.set_terrain(HEX_TERRAIN_EMPTY)
	if(istype(system, /datum/star_system/random/hex_empty))
		system.parallax_property = terrain_datum().parallax

/datum/hexmap
	/// Ruchome zjawiska: list("terrain", "hex", "dir", "tail", "tail_len")
	var/list/drifters = list()
	/// Kafle z terenem położonym przez ruchome zjawiska (hex -> teren). Nie trafiają do zapisu kampanii, a przy każdym
	/// dryfie znikają i kładą się od nowa. Burza i asteroidy bywają też stałe, więc liczy się kafel, nie rodzaj terenu.
	var/list/moving_laid = list()

/// Hex na brzegu sektora (tam nie kładziemy losowego terenu)
/datum/hexmap/proc/is_edge(datum/hex/H)
	var/list/dims = sectors["[H.sector]"]
	return H.col < 2 || H.row < 2 || H.col > dims["cols"] - 3 || H.row > dims["rows"] - 3

/// Wolne hexy: bez układu i bez terenu. Szlak handlowy zostaje czysty, chyba że allow_lane.
/datum/hexmap/proc/free_hexes(sector, no_edge = TRUE, allow_lane = FALSE)
	. = list()
	for(var/id in hexes)
		var/datum/hex/H = hexes[id]
		if(H.system || H.terrain != HEX_TERRAIN_EMPTY || (sector && H.sector != sector))
			continue
		if(no_edge && is_edge(H))
			continue
		if(!allow_lane && trade_lane[H])
			continue
		. += H

/// Skupisko terenu wokół hexa (jak blob() w makiecie)
/datum/hexmap/proc/lay_blob(datum/hex/start, terrain, amount)
	if(!start)
		return
	var/list/queue = list(start)
	var/list/seen = list()
	seen[start] = TRUE
	var/laid = 0
	while(length(queue) && laid < amount)
		var/datum/hex/H = pick_n_take(queue)
		if(!H.system && H.terrain == HEX_TERRAIN_EMPTY && !trade_lane[H])
			H.set_terrain(terrain)
			laid++
		for(var/datum/hex/N as anything in neighbours(H))
			if(!seen[N] && prob(80))
				seen[N] = TRUE
				queue += N

/datum/hexmap/proc/free_neighbours(datum/hex/H)
	. = list()
	for(var/datum/hex/N as anything in neighbours(H))
		if(!N.system && N.terrain == HEX_TERRAIN_EMPTY)
			. += N

/// Odległość do najbliższego układu w sektorze
/datum/hexmap/proc/far_from_systems(datum/hex/H, min_distance)
	for(var/name in system_hexes)
		var/datum/hex/S = system_hexes[name]
		if(S.sector == H.sector && distance(S, H) < min_distance)
			return FALSE
	return TRUE

/**
 * Teren na początku rundy: stały z zapisu kampanii albo nowy (pierwsza runda, reset), potem ruchome zjawiska
 * oraz pierwsze sygnały i pola anomalii.
 */
/datum/hexmap/proc/generate_terrain(list/saved)
	if(!(length(saved) && load_terrain(saved)))
		lay_static_terrain()
	lay_drifters()
	for(var/i in 1 to 8)
		spawn_random_terrain(HEX_TERRAIN_SIGNAL)
	for(var/i in 1 to 5)
		spawn_random_terrain(HEX_TERRAIN_ANOMALIES)

/// Stały teren nowej kampanii: z układu mapy, a bez niego wokół układów według ich typu. Do tego tunele.
/datum/hexmap/proc/lay_static_terrain()
	if(layout)
		lay_layout_terrain()
	else
		lay_procedural_terrain()
	lay_wormholes(layout ? 2 : 3)

/// Teren z hexmap_layout.json (makieta „Trzy szlaki”: każdy rodzaj terenu w podobnej liczbie kafli)
/datum/hexmap/proc/lay_layout_terrain()
	for(var/list/entry in layout["terrain"])
		if(length(entry) < 4)
			continue
		var/datum/hex/H = hex_at(entry[1], entry[2], entry[3])
		var/datum/hex_terrain/T = hex_terrain(entry[4])
		if(!H || H.system || !T || T.moving)
			continue
		H.set_terrain(T.id)

/// Teren bez układu mapy: wokół układów według ich typu ze starmap.json i kilka losowych skupisk
/datum/hexmap/proc/lay_procedural_terrain()
	for(var/name in system_hexes)
		var/datum/hex/H = system_hexes[name]
		var/datum/star_system/S = H.system
		switch(S?.system_type?["tag"])
			if("nebula")
				lay_blob(H, HEX_TERRAIN_NEBULA, rand(5, 7))
			if("debris")
				lay_blob(H, HEX_TERRAIN_ASTEROIDS, rand(4, 6))
			if("graveyard", "pirate")
				lay_blob(H, HEX_TERRAIN_JUNK, rand(3, 5))
			if("radioactive")
				lay_blob(H, HEX_TERRAIN_RADIATION, rand(3, 5))
			if("blackhole")
				var/list/free = free_neighbours(H)
				if(length(free))
					var/datum/hex/hole = free[1]
					hole.set_terrain(HEX_TERRAIN_BLACK_HOLE)
					for(var/datum/hex/N as anything in free_neighbours(hole))
						if(prob(60))
							N.set_terrain(HEX_TERRAIN_GRAVITY)
			if("accretiondisk")
				for(var/datum/hex/N as anything in free_neighbours(H))
					if(prob(40))
						N.set_terrain(HEX_TERRAIN_GRAVITY)
			if("supernova", "demonstar")
				var/list/free = free_neighbours(H)
				for(var/i in 1 to min(2, length(free)))
					var/datum/hex/N = free[i]
					N.set_terrain(HEX_TERRAIN_FLARE)
	for(var/name in list("Tortuga", "Abious I", "Feaf"))
		var/datum/hex/H = system_hexes[name]
		if(H)
			lay_blob(H, HEX_TERRAIN_JUNK, 2)
	// pola minowe Syndykatu przy fortecach i przy bramie Romulus
	for(var/name in list("Rubicon", "Economus", "Abassi", "Romulus"))
		var/datum/hex/H = system_hexes[name]
		if(!H)
			continue
		for(var/datum/hex/N as anything in free_neighbours(H))
			if(prob(50))
				N.set_terrain(HEX_TERRAIN_MINES)
	for(var/i in 1 to 5)
		lay_random_blob(HEX_TERRAIN_ASTEROIDS, rand(3, 5))
	for(var/i in 1 to 3)
		lay_random_blob(HEX_TERRAIN_NEBULA, 5)
	for(var/i in 1 to 3)
		lay_random_blob(HEX_TERRAIN_STORM, rand(2, 3))
	for(var/i in 1 to 2)
		lay_random_blob(HEX_TERRAIN_JUNK, rand(2, 3))

/// Tunele: pary pól anomalii w tym samym sektorze, co najmniej 8 kafli od siebie
/datum/hexmap/proc/lay_wormholes(count)
	for(var/i in 1 to count)
		var/list/free = free_hexes()
		if(!length(free))
			break
		var/datum/hex/A = pick(free)
		var/list/far = list()
		for(var/datum/hex/B as anything in free)
			if(B.sector == A.sector && distance(A, B) >= 8)
				far += B
		if(!length(far))
			continue
		link_wormhole(A, pick(far))

/datum/hexmap/proc/lay_random_blob(terrain, amount)
	var/list/free = free_hexes()
	if(length(free))
		lay_blob(pick(free), terrain, amount)

/// Tunel czasoprzestrzenny: oba końce to pola anomalii wskazujące na siebie
/datum/hexmap/proc/link_wormhole(datum/hex/A, datum/hex/B)
	A.set_terrain(HEX_TERRAIN_ANOMALIES)
	B.set_terrain(HEX_TERRAIN_ANOMALIES)
	A.wormhole_pair = B
	B.wormhole_pair = A

/// Teren z zapisu kampanii. Zwraca FALSE, jeśli zapis nie pasuje do tej mapy (wtedy teren powstaje od nowa).
/datum/hexmap/proc/load_terrain(list/saved)
	var/list/tiles = saved["tiles"]
	if(!islist(tiles))
		return FALSE
	var/loaded = 0
	for(var/id in tiles)
		var/datum/hex/H = hexes[id]
		var/datum/hex_terrain/T = hex_terrain(tiles[id])
		if(!H || H.system || !T || T.moving)
			continue
		H.set_terrain(T.id)
		loaded++
	var/list/pairs = saved["wormholes"]
	if(islist(pairs))
		for(var/list/pair in pairs)
			var/datum/hex/A = hexes[pair[1]]
			var/datum/hex/B = hexes[pair[2]]
			if(A && B && !A.system && !B.system && A.terrain == HEX_TERRAIN_EMPTY && B.terrain == HEX_TERRAIN_EMPTY)
				link_wormhole(A, B)
				loaded++
	return loaded > 0

/// Stały teren do zapisu kampanii: bez ruchomych zjawisk, tunele jako pary
/datum/hexmap/proc/save_terrain()
	var/list/tiles = list()
	var/list/pairs = list()
	for(var/id in hexes)
		var/datum/hex/H = hexes[id]
		if(H.wormhole_pair)
			if(H.id < H.wormhole_pair.id)
				pairs += list(list(H.id, H.wormhole_pair.id))
			continue
		var/datum/hex_terrain/T = H.terrain_datum()
		if(T.id == HEX_TERRAIN_EMPTY || T.moving || moving_laid[H])
			continue
		tiles[id] = T.id
	return list("tiles" = tiles, "wormholes" = pairs)

/// Dryfujące burze (z kwazarów, jeśli są), ławice karpi w sektorze neutralnym i komety przy lodowych planetach
/datum/hexmap/proc/lay_drifters()
	drifters = list()
	var/list/quasars = list()
	var/list/ice = list()
	for(var/name in system_hexes)
		var/datum/hex/H = system_hexes[name]
		switch(H.system?.system_type?["tag"])
			if("quasar")
				quasars += H
			if("ice_planet", "icefield")
				ice += H
	for(var/i in 1 to 2)
		add_drifter(HEX_TERRAIN_STORM, length(quasars) ? pick(quasars) : null, null, 1)
	for(var/i in 1 to 3)
		add_drifter(HEX_TERRAIN_CARP, null, SECTOR_NEUTRAL, 3)
	for(var/i in 1 to 2)
		add_drifter(HEX_TERRAIN_ASTEROIDS, length(ice) ? pick(ice) : null, null, 2) // kometa: asteroidy z ogonem
	lay_moving()

/// Nowe ruchome zjawisko: zaczyna przy danym kaflu albo w losowym wolnym miejscu, z ogonem z sąsiednich kafli
/datum/hexmap/proc/add_drifter(terrain, datum/hex/near, sector, tail_len = 0)
	var/list/start = list()
	if(near)
		for(var/datum/hex/N as anything in free_neighbours(near))
			if(!trade_lane[N])
				start += N
	if(!length(start))
		start = free_hexes(sector)
	if(!length(start))
		return
	var/datum/hex/head = pick(start)
	var/list/tail = list()
	for(var/datum/hex/N as anything in shuffle(free_neighbours(head)))
		if(length(tail) >= tail_len)
			break
		if(!trade_lane[N])
			tail += N
	drifters += list(list("terrain" = terrain, "hex" = head, "dir" = rand(1, 6), "tail" = tail, "tail_len" = tail_len))

/// Kładzie ruchome zjawiska na mapie od nowa (kafel z okrętem gracza zostaje, jaki był)
/datum/hexmap/proc/lay_moving()
	var/datum/hex/player_hex = SSstar_system.find_main_overmap()?.current_hex()
	var/list/kept = list()
	for(var/datum/hex/H as anything in moving_laid)
		if(H.terrain != moving_laid[H])
			continue // teren kafla zmienił się w międzyczasie (np. nowy układ)
		if(H == player_hex)
			kept[H] = H.terrain
			continue
		H.set_terrain(HEX_TERRAIN_EMPTY)
	moving_laid = kept
	for(var/list/D as anything in drifters)
		put_moving(D["hex"], D["terrain"], player_hex)
		for(var/datum/hex/T as anything in D["tail"])
			put_moving(T, D["terrain"], player_hex)

/datum/hexmap/proc/put_moving(datum/hex/H, terrain, datum/hex/player_hex)
	if(H && H != player_hex && !H.system && H.terrain == HEX_TERRAIN_EMPTY && !trade_lane[H])
		H.set_terrain(terrain)
		moving_laid[H] = terrain

/// Dryf: burze i komety lecą swoim kierunkiem, karpie krążą; ogon to ostatnie kafle zjawiska. Szlak handlowy omijają.
/datum/hexmap/proc/drift()
	var/datum/hex/player_hex = SSstar_system.find_main_overmap()?.current_hex()
	for(var/list/D as anything in drifters)
		var/datum/hex/H = D["hex"]
		var/datum/hex/next
		if(D["terrain"] == HEX_TERRAIN_CARP)
			var/list/options = list()
			for(var/datum/hex/N as anything in neighbours(H))
				if(!N.system && N != player_hex && !trade_lane[N])
					options += N
			if(length(options))
				next = pick(options)
		else
			var/list/dir = GLOB.hex_axial_dirs[D["dir"]]
			next = hex_axial(H.sector, H.q + dir[1], H.r + dir[2])
			if(!next || next.system || next == player_hex || is_edge(next) || trade_lane[next] || prob(25))
				D["dir"] = rand(1, 6)
				next = null
		if(!next)
			continue
		if(D["tail_len"])
			var/list/tail = list(H) + D["tail"] - next
			D["tail"] = tail.Copy(1, min(length(tail), D["tail_len"]) + 1)
		D["hex"] = next
	lay_moving()

/// Nowy nieznany sygnał albo pole anomalii w losowym wolnym miejscu (do limitu)
/datum/hexmap/proc/spawn_random_terrain(terrain)
	var/count = 0
	for(var/id in hexes)
		var/datum/hex/H = hexes[id]
		if(H.terrain == terrain && !H.wormhole_pair)
			count++
	if(count >= (terrain == HEX_TERRAIN_SIGNAL ? HEX_MAX_SIGNALS : HEX_MAX_ANOMALY_FIELDS))
		return
	var/list/free = free_hexes()
	var/list/far = list()
	for(var/datum/hex/H as anything in free)
		if(far_from_systems(H, 2))
			far += H
	var/list/options = length(far) ? far : free
	if(!length(options))
		return
	var/datum/hex/H = pick(options)
	H.set_terrain(terrain)
	if(terrain == HEX_TERRAIN_ANOMALIES)
		H.hex_spawn_anomaly_cluster() // skupisko do skanowania od razu (misja skanowania, war_missions.dm)
	return H

/// Zmiany terenu w trakcie rundy: nowe sygnały i anomalie, dryf burz, karpi i komet
/datum/hexmap/proc/start_terrain_timers()
	addtimer(CALLBACK(src, PROC_REF(random_terrain_tick)), rand(HEX_RANDOM_TERRAIN_MIN, HEX_RANDOM_TERRAIN_MAX))
	addtimer(CALLBACK(src, PROC_REF(drift_tick)), rand(HEX_DRIFT_MIN, HEX_DRIFT_MAX))

/datum/hexmap/proc/random_terrain_tick()
	spawn_random_terrain(pick(HEX_TERRAIN_SIGNAL, HEX_TERRAIN_ANOMALIES))
	addtimer(CALLBACK(src, PROC_REF(random_terrain_tick)), rand(HEX_RANDOM_TERRAIN_MIN, HEX_RANDOM_TERRAIN_MAX))

/datum/hexmap/proc/drift_tick()
	drift()
	addtimer(CALLBACK(src, PROC_REF(drift_tick)), rand(HEX_DRIFT_MIN, HEX_DRIFT_MAX))

/// Okręt gracza odlatuje z kafla: zbadany sygnał albo pole anomalii znika (tunel zostaje)
/datum/hex/proc/on_player_left()
	if(wormhole_pair)
		return
	if(terrain in list(HEX_TERRAIN_SIGNAL, HEX_TERRAIN_ANOMALIES))
		set_terrain(HEX_TERRAIN_EMPTY)

/datum/star_system/remove_ship(obj/structure/overmap/OM, turf/new_location, is_ftl_jump = TRUE)
	var/datum/hex/H = hex
	. = ..()
	if(OM?.role == MAIN_OVERMAP && H)
		H.on_player_left()

/// Tunel czasoprzestrzenny: okręt gracza wylatuje na drugim końcu (bez ładunku napędu i bez chłodzenia)
/obj/structure/overmap/proc/hex_wormhole_transit(datum/hex/from_hex)
	var/datum/hex/here = current_hex()
	if(here != from_hex || !here.wormhole_pair || SSstar_system.ships[src]?["target_system"] || ftl_drive?.ftl_state == FTL_STATE_JUMPING)
		return FALSE
	var/datum/star_system/target = GLOB.hexmap.system_for(here.wormhole_pair)
	var/datum/star_system/curr = SSstar_system.ships[src]["current_system"]
	relay('nsv13/sound/effects/ship/FTL.ogg', "<span class='warning'>Tunel czasoprzestrzenny wciąga okręt!</span>", channel = CHANNEL_SHIP_ALERT)
	SEND_SIGNAL(src, COMSIG_SHIP_DEPARTED)
	curr.remove_ship(src)
	jump_end(target)
	return TRUE
