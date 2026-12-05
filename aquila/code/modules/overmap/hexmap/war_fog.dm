// AQUILA - wykrywanie na mapie hex (mgła wojny w konsoli nawigacji, raport/ftl_mapa_10_najemnicy.md). Trzy poziomy:
// kafel obok okrętu widać w pełni, dwa kafle dalej sam rodzaj terenu, a floty jako niezidentyfikowany kontakt, trzy kafle
// dalej tylko nieznane zjawisko albo nieznany kontakt. Dalej zostaje ostatni znany stan. Mgławica pod okrętem zawęża
// zasięg do jednego kafla. Placówka nasłuchowa widzi w pełni na 3 kafle, sojusznicze układy i floty na 1 kafel.
// Stały teren widać w znanych rejonach: Sol i sektor neutralny od początku, sektor Syndykatu i Badlands po odkryciu
// (wlot okrętu) albo po kupieniu mapy na stacji.

/datum/hexmap
	/// Ostatni widziany teren kafli (hex -> teren), tylko w tej rundzie
	var/list/terrain_memory = list()
	/// Odkryte rejony (sektor jako tekst albo HEX_REGION_BADLANDS -> TRUE), zapisywane z kampanią
	var/list/known_regions = list()

/// Rejon kafla: obszar Badlands albo sektor
/datum/hexmap/proc/hex_region(datum/hex/H)
	if(badlands_area[H])
		return HEX_REGION_BADLANDS
	return "[H.sector]"

/// Czy załoga zna stały teren rejonu
/datum/hexmap/proc/region_known(region)
	if(region == "[SECTOR_SOL]" || region == "[SECTOR_NEUTRAL]")
		return TRUE
	return !!known_regions[region]

/// Odkrycie rejonu (wlot okrętu, kupiona mapa). Zwraca TRUE, jeśli rejon był nieznany.
/datum/hexmap/proc/discover_region(region)
	if(!region || region_known(region))
		return FALSE
	known_regions[region] = TRUE
	hex_fog_reset_cache()
	return TRUE

/// Czy teren kafla jest stały (nie dryfuje i nie znika po zbadaniu); tunel jest stały
/datum/hexmap/proc/terrain_is_static(datum/hex/H)
	if(H.wormhole_pair)
		return TRUE
	return !H.terrain_datum().moving && !moving_laid[H]

/// Teren, który załoga zna bez patrzenia: pamięć z tej rundy, a bez niej stały teren znanego rejonu
/datum/hexmap/proc/known_terrain(datum/hex/H)
	if(!isnull(terrain_memory[H]))
		return terrain_memory[H]
	if(terrain_is_static(H) && region_known(hex_region(H)))
		return H.terrain
	return HEX_TERRAIN_EMPTY

/// Zasięg sensorów okrętu w kaflach (najdalszy poziom wykrycia)
/obj/structure/overmap/proc/hex_sensor_range()
	var/datum/hex/here = current_hex()
	if(here?.terrain == HEX_TERRAIN_NEBULA)
		return 1
	return HEX_FOG_SHIP

GLOBAL_LIST_EMPTY(hex_fog_cache)

/proc/hex_fog_reset_cache()
	GLOB.hex_fog_cache = list()

/// Kafle w zasięgu wykrycia okrętu (hex -> poziom HEX_DETECT_*), liczone najwyżej raz na 5 s
/proc/hex_fog_visible(obj/structure/overmap/ship)
	var/list/cached = GLOB.hex_fog_cache["[REF(ship)]"]
	if(cached && world.time < cached["time"] + 5 SECONDS)
		return cached["visible"]
	var/list/visible = list()
	var/faction = ship?.faction || "nanotrasen"
	var/datum/hex/here = ship?.current_hex()
	if(!here && ship)
		here = GLOB.hexmap.hex_of_system(SSstar_system.ships[ship]?["last_system"])
	if(here)
		var/range = ship ? ship.hex_sensor_range() : HEX_FOG_SHIP
		hex_fog_add(visible, here, range, range > 1 ? HEX_DETECT_VAGUE : HEX_DETECT_FULL)
		if(range > 1)
			hex_fog_add(visible, here, range - 1, HEX_DETECT_TYPE)
			hex_fog_add(visible, here, range - 2, HEX_DETECT_FULL)
	for(var/datum/star_system/S as anything in SSstar_system.systems)
		if(!S.hex || istype(S, /datum/star_system/random/hex_empty) || !hex_factions_allied(faction, S.alignment))
			continue
		hex_fog_add(visible, S.hex, S.has_facility(HEX_FAC_POST) ? HEX_FOG_POST : HEX_FOG_ALLY)
	for(var/datum/fleet/F as anything in hex_all_fleets())
		if(hex_factions_allied(faction, F.alignment))
			hex_fog_add(visible, F.current_system?.hex, HEX_FOG_ALLY)
	// widziany teren zostaje w pamięci jako ostatni znany stan
	for(var/datum/hex/H as anything in visible)
		if(visible[H] <= HEX_DETECT_TYPE)
			GLOB.hexmap.terrain_memory[H] = H.terrain
	GLOB.hex_fog_cache["[REF(ship)]"] = list("time" = world.time, "visible" = visible)
	return visible

/// Oznacza kafle w promieniu poziomem wykrycia (lepszy poziom wygrywa)
/proc/hex_fog_add(list/visible, datum/hex/center, radius, level = HEX_DETECT_FULL)
	if(!center)
		return
	var/list/area = GLOB.hexmap.hexes_in_range(center, radius) + center
	for(var/datum/hex/H as anything in area)
		var/old = visible[H]
		if(!old || level < old)
			visible[H] = level

/// Teren, jaki załoga okrętu widzi na kaflu: prawdziwy w zasięgu, „nieznane zjawisko” na skraju, dalej ostatni znany
/proc/hex_fog_terrain(datum/hex/H, list/visible)
	var/level = visible[H]
	if(level && level <= HEX_DETECT_TYPE)
		return H.terrain
	var/known = GLOB.hexmap.known_terrain(H)
	if(level == HEX_DETECT_VAGUE && H.terrain != HEX_TERRAIN_EMPTY && known != H.terrain)
		return HEX_TERRAIN_UNKNOWN
	return known

/// Nazwa kafla dla załogi: bez nazwy terenu, którego nie widać
/proc/hex_fog_name(datum/hex/H, list/visible)
	var/datum/star_system/S = H.system
	if(S && !istype(S, /datum/star_system/random/hex_empty) && !S.hidden)
		return H.display_name()
	var/shown = hex_fog_terrain(H, visible)
	if(shown == H.terrain)
		return H.display_name()
	if(shown == HEX_TERRAIN_UNKNOWN)
		return "Nieznane zjawisko [H.col],[H.row]"
	if(shown == HEX_TERRAIN_EMPTY)
		return "Pusty kafel [H.col],[H.row]"
	return "[hex_terrain(shown).name] [H.col],[H.row]"

/// Teren do okna (tylko kafle z terenem), poziomy wykrycia i tunele, które załoga zna. Wspólne dla okrętu przez 5 s.
/proc/hex_fog_terrain_data(obj/structure/overmap/ship)
	var/list/visible = hex_fog_visible(ship)
	var/list/cached = GLOB.hex_fog_cache["terrain:[REF(ship)]"]
	if(cached && cached["visible"] == visible)
		return cached["data"]
	var/list/terrain = list()
	var/list/fog = list()
	var/list/wormholes = list()
	for(var/id in GLOB.hexmap.hexes)
		var/datum/hex/H = GLOB.hexmap.hexes[id]
		if(visible[H])
			fog[id] = visible[H]
		var/shown = hex_fog_terrain(H, visible)
		if(shown != HEX_TERRAIN_EMPTY)
			terrain[id] = shown
		if(H.wormhole_pair && H.id < H.wormhole_pair.id && shown == H.terrain && hex_fog_terrain(H.wormhole_pair, visible) == H.wormhole_pair.terrain)
			wormholes += list(list("a" = H.id, "b" = H.wormhole_pair.id))
	var/list/regions = list()
	for(var/region in list("[SECTOR_SYNDICATE]", HEX_REGION_BADLANDS))
		regions[region] = GLOB.hexmap.region_known(region)
	var/list/data = list("terrain" = terrain, "fog" = fog, "wormholes" = wormholes, "regions" = regions)
	GLOB.hex_fog_cache["terrain:[REF(ship)]"] = list("visible" = visible, "data" = data)
	return data

/// Dane flot do okna: sojusznicze zawsze, wrogie w pełnym zasięgu, dalej jako kontakt, poza zasięgiem ostatnia znana pozycja
/proc/hex_fog_fleet_data(obj/structure/overmap/ship)
	. = list()
	var/list/visible = hex_fog_visible(ship)
	var/faction = ship?.faction || "nanotrasen"
	for(var/datum/fleet/F as anything in hex_all_fleets())
		var/datum/star_system/S = F.current_system
		if(!S?.hex || (S.hidden && !istype(S, /datum/star_system/random/hex_empty)))
			continue
		var/allied = hex_factions_allied(faction, F.alignment)
		var/level = allied ? HEX_DETECT_FULL : visible[S.hex]
		var/hex_id = S.hex.id
		if(level == HEX_DETECT_TYPE || level == HEX_DETECT_VAGUE)
			// kontakt bez rozpoznania: bez nazwy, frakcji i dowódcy
			. += list(list(
				"hex" = hex_id,
				"name" = level == HEX_DETECT_TYPE ? "Niezidentyfikowany kontakt" : "Nieznany kontakt",
				"alignment" = "unknown",
				"ships" = level == HEX_DETECT_TYPE ? F.hex_war_ship_count() : null,
				"heading" = null,
				"convoy" = FALSE,
				"ghost" = FALSE,
				"contact" = level,
				"seen_ago" = 0,
				"order" = null,
				"commander" = null,
			))
			continue
		var/seen_now = level == HEX_DETECT_FULL
		if(seen_now)
			F.war_last_seen_hex = hex_id
			F.war_last_seen_time = world.time
			F.war_last_seen_ships = F.hex_war_ship_count()
			if(F.commander)
				F.commander.seen = TRUE
		else if(F.war_last_seen_hex)
			hex_id = F.war_last_seen_hex
		else
			continue
		. += list(list(
			"hex" = hex_id,
			"name" = F.name,
			"alignment" = F.alignment,
			"ships" = seen_now ? F.hex_war_ship_count() : F.war_last_seen_ships, // niewidoczna flota: liczebność z ostatniej obserwacji
			"heading" = (seen_now && allied) ? (F.war_target?.hex?.id || F.hex_heading?.hex?.id) : null,
			"convoy" = !!F.war_cargo,
			"ghost" = !seen_now,
			"contact" = null,
			"seen_ago" = seen_now ? 0 : round((world.time - F.war_last_seen_time) / 600),
			"order" = allied ? F.war_order : null,
			"commander" = F.commander?.id,
		))

/// Dowódcy, których flotę załoga widziała, do zakładki „Dowódcy”
/proc/hex_commander_data()
	. = list()
	for(var/datum/hex_commander/C as anything in GLOB.hex_war?.commanders)
		if(!C.seen)
			continue
		var/list/traits = list()
		for(var/id in C.traits)
			var/list/info = GLOB.hex_commander_traits[id]
			var/known = (id in C.known_traits) || hex_factions_allied("nanotrasen", C.faction)
			traits += list(list("name" = known ? info[1] : null, "kind" = known ? info[2] : null, "desc" = known ? info[3] : null))
		. += list(list(
			"id" = C.id,
			"name" = C.full_name(),
			"rank" = C.rank_name(),
			"stars" = C.rank,
			"faction" = C.faction,
			"status" = C.status,
			"wins" = C.wins,
			"losses" = C.losses,
			"grudge" = C.grudge,
			"traits" = traits,
			"scars" = C.scars,
			"history" = C.history,
			"fleet_hex" = C.fleet?.war_last_seen_hex,
			"nemesis" = !!C.nemesis,
		))

// ===== mapy rejonów na stacjach =====

/datum/trader_item/aquila_region_map
	name = "Mapa sektora Syndykatu"
	desc = "Dane nawigacyjne sektora Syndykatu: stały teren (pola minowe, asteroidy, mgławice, burze) pojawia się w konsoli nawigacji."
	price = 2500
	stock = 1
	/// Rejon, który mapa odkrywa
	var/region = "3"

/datum/trader_item/aquila_region_map/on_purchase(obj/structure/overmap/OM)
	if(GLOB.hexmap?.discover_region(region))
		OM.relay(null, "<span class='notice'>Konsola nawigacji wczytała dane: [name].</span>")

/datum/trader_item/aquila_region_map/badlands
	name = "Mapa Badlands"
	desc = "Dane nawigacyjne Badlands: stały teren pustkowi na południu sektora neutralnego pojawia się w konsoli nawigacji."
	price = 2000
	region = HEX_REGION_BADLANDS

/// Mapy rejonu, który załoga już zna, nie da się kupić: inaczej pieniądze schodzą bez skutku (oferta mogła zostać sprzed odkrycia)
/datum/trader/attempt_purchase(datum/trader_item/item, mob/living/carbon/user)
	var/datum/trader_item/aquila_region_map/region_map = item
	if(istype(region_map) && GLOB.hexmap?.region_known(region_map.region))
		to_chat(user, "<span class='notice'>Konsola nawigacji zna już ten rejon, mapa nie jest potrzebna.</span>")
		return FALSE
	return ..()

/// Każda stacja sprzedaje mapy rejonów, których załoga jeszcze nie zna
/datum/trader/stock_items()
	if(GLOB.hexmap?.built)
		for(var/datum/trader_item/aquila_region_map/map_type as anything in typesof(/datum/trader_item/aquila_region_map))
			if(GLOB.hexmap.region_known(initial(map_type.region)))
				sold_items -= map_type
			else
				sold_items |= map_type
	return ..()
