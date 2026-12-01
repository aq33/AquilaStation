/*
 * #7: Trwały brud, krew, ślady stóp, szczątki, graffiti, zużyte łuski i śmieci na statku.
 * Wpisy starzeją się co zmianę (DECAY przy wieku >= 2, EXPIRE przy wieku >= 4) i mają twardy limit na pole i cały statek.
 */

#define AQUILA_FILTH_DECAY_AT 2
#define AQUILA_FILTH_EXPIRE_AT 4
#define AQUILA_FILTH_MAX_ENTRIES 250
#define AQUILA_FILTH_MAX_PER_TURF 3

/obj/effect/decal/cleanable
	var/aquila_persistence_age = 0
	/// Postawione przez mapę: mapa i tak tworzy je w każdej rundzie, więc zapis zrobiłby kopię
	var/aquila_from_map = FALSE

/obj/effect/decal/cleanable/Initialize(mapload, list/datum/disease/diseases)
	. = ..()
	if(mapload)
		aquila_from_map = TRUE

/obj/item/ammo_casing
	var/aquila_persistence_age = 0
	var/aquila_from_map = FALSE

/obj/item/ammo_casing/Initialize(mapload)
	. = ..()
	if(mapload)
		aquila_from_map = TRUE

/obj/item/trash
	var/aquila_persistence_age = 0
	var/aquila_from_map = FALSE

/obj/item/trash/Initialize(mapload)
	. = ..()
	if(mapload)
		aquila_from_map = TRUE

/// Czy obiekt postawiła mapa (nie zapisujemy go, bo mapa odtworzy go sama).
/proc/aquila_persistence_from_map(atom/movable/AM)
	if(istype(AM, /obj/effect/decal/cleanable))
		var/obj/effect/decal/cleanable/CL = AM
		return CL.aquila_from_map
	if(istype(AM, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/C = AM
		return C.aquila_from_map
	if(istype(AM, /obj/item/trash))
		var/obj/item/trash/TR = AM
		return TR.aquila_from_map
	if(istype(AM, /obj/item/paper))
		var/obj/item/paper/P = AM
		return P.aquila_from_map
	if(istype(AM, /obj/item/photo))
		var/obj/item/photo/PH = AM
		return PH.aquila_from_map
	return FALSE

/// Bezpieczna biała lista pozostałych plam i zabrudzeń przenoszonych między zmianami (bez toksyn/promieniowania).
GLOBAL_LIST_INIT(aquila_persistent_cleanable_types, typecacheof(list(
	/obj/effect/decal/cleanable/dirt,
	/obj/effect/decal/cleanable/ash,
	/obj/effect/decal/cleanable/oil,
	/obj/effect/decal/cleanable/vomit,
	/obj/effect/decal/cleanable/cobweb,
	/obj/effect/decal/cleanable/generic,
)))

/proc/cmp_aquila_filth_age(list/first, list/second)
	return (first["age"] || 0) - (second["age"] || 0)

/datum/aquila_ship_persistence_module/filth
	id = "filth"
	priority = 20
	schema_version = 1

/datum/aquila_ship_persistence_module/filth/load_from_dir(ship_dir)
	var/list/payload = aquila_persistence_read_json(get_save_path(ship_dir), schema_version)
	var/list/entries = islist(payload) ? payload["entries"] : null
	if(!islist(entries) || !length(entries))
		return TRUE

	var/loaded_count = 0
	for(var/list/entry as anything in entries)
		if(loaded_count >= AQUILA_FILTH_MAX_ENTRIES)
			break
		if(!islist(entry))
			continue

		var/age = entry["age"]
		if(!isnum(age) || age < 1 || age >= AQUILA_FILTH_EXPIRE_AT)
			continue

		var/turf/T = aquila_ship_turf_from_key(entry["turf"])
		if(!aquila_ship_is_valid_turf(T))
			continue

		var/decayed = (age >= AQUILA_FILTH_DECAY_AT)
		var/kind = entry["kind"]
		switch(kind)
			if("crayon")
				if(!isfloorturf(T) && !iswallturf(T))
					continue
				var/alt_icon = entry["alt_icon"] ? 'icons/effects/96x32.dmi' : null
				var/paint_colour = istext(entry["paint_colour"]) ? entry["paint_colour"] : "#FFFFFF"
				var/state_name = istext(entry["icon_state"]) ? entry["icon_state"] : "rune1"
				var/graf_name = istext(entry["name"]) ? entry["name"] : null
				var/rot = isnum(entry["rotation"]) ? entry["rotation"] : 0
				var/obj/effect/decal/cleanable/crayon/CR = new(T, paint_colour, state_name, graf_name, rot, alt_icon)
				if(QDELETED(CR))
					continue
				if(isnum(entry["dir"]) && entry["dir"] > 0)
					CR.setDir(entry["dir"])
				if(isnum(entry["pixel_x"]))
					CR.pixel_x = clamp(entry["pixel_x"], -32, 32)
				if(isnum(entry["pixel_y"]))
					CR.pixel_y = clamp(entry["pixel_y"], -32, 32)
				if(decayed)
					CR.alpha = 145
				CR.aquila_persistence_age = age
				loaded_count++

			if("footprints")
				if(!isfloorturf(T))
					continue
				var/fp_sprite = istext(entry["footprint_sprite"]) ? entry["footprint_sprite"] : FOOTPRINT_SPRITE_SHOES
				var/obj/effect/decal/cleanable/blood/footprints/FP = new(T, fp_sprite)
				if(QDELETED(FP))
					continue
				if(istext(entry["blood_state"]) && length(entry["blood_state"]))
					FP.blood_state = entry["blood_state"]
				FP.entered_dirs = isnum(entry["entered_dirs"]) ? entry["entered_dirs"] : 0
				FP.exited_dirs = isnum(entry["exited_dirs"]) ? entry["exited_dirs"] : 0
				FP.bloodiness = isnum(entry["bloodiness"]) ? clamp(entry["bloodiness"], 0, BLOOD_AMOUNT_PER_DECAL) : 0
				FP.color = (FP.blood_state == BLOOD_STATE_HUMAN && istext(entry["color"])) ? entry["color"] : null
				var/list/shoe_list = list()
				if(islist(entry["shoe_paths"]))
					for(var/shoe_text in entry["shoe_paths"])
						if(!istext(shoe_text))
							continue
						var/shoe_path = text2path(shoe_text)
						if(ispath(shoe_path, /obj/item/clothing/shoes))
							shoe_list |= shoe_path
				FP.shoe_types = shoe_list
				FP.update_icon()
				if(decayed)
					var/preserved_color = (FP.blood_state != BLOOD_STATE_HUMAN) ? FP.color : null
					if(FP.dry_timer)
						deltimer(FP.dry_timer)
						FP.dry_timer = null
					if(!FP.is_old)
						FP.make_old()
					if(FP.blood_state != BLOOD_STATE_HUMAN)
						FP.color = preserved_color
					FP.alpha = max(95, FP.alpha - 60)
				FP.aquila_persistence_age = age
				loaded_count++

			if("gibs")
				if(!isfloorturf(T))
					continue
				var/gibs_path = istext(entry["type"]) ? text2path(entry["type"]) : null
				if(!ispath(gibs_path, /obj/effect/decal/cleanable/blood/gibs) || ispath(gibs_path, /obj/effect/decal/cleanable/blood/gibs/old))
					gibs_path = /obj/effect/decal/cleanable/blood/gibs
				var/obj/effect/decal/cleanable/blood/gibs/G = new gibs_path(T)
				if(QDELETED(G))
					continue
				if(istext(entry["icon_state"]) && length(entry["icon_state"]) && entry["icon_state"] != G.icon_state)
					// Initialize dokłada nakładkę do wylosowanego stanu: wymieniamy ją razem ze stanem
					G.cut_overlay(mutable_appearance(G.icon, "[G.icon_state]-overlay", appearance_flags = RESET_COLOR))
					G.icon_state = entry["icon_state"]
					G.add_overlay(mutable_appearance(G.icon, "[G.icon_state]-overlay", appearance_flags = RESET_COLOR))
				if(istext(entry["color"]))
					G.color = entry["color"]
				if(isnum(entry["dir"]) && entry["dir"] > 0)
					G.setDir(entry["dir"])
				if(isnum(entry["pixel_x"]))
					G.pixel_x = clamp(entry["pixel_x"], -16, 16)
				if(isnum(entry["pixel_y"]))
					G.pixel_y = clamp(entry["pixel_y"], -16, 16)
				if(decayed)
					if(G.dry_timer)
						deltimer(G.dry_timer)
						G.dry_timer = null
					if(!G.is_old)
						G.make_old()
					G.alpha = 165
					G.desc = "Zaschnięte szczątki z poprzedniej zmiany."
				G.aquila_persistence_age = age
				loaded_count++

			if("blood")
				if(!isfloorturf(T))
					continue
				var/blood_path = istext(entry["type"]) ? text2path(entry["type"]) : null
				if(!ispath(blood_path, /obj/effect/decal/cleanable/blood) || ispath(blood_path, /obj/effect/decal/cleanable/blood/old) || ispath(blood_path, /obj/effect/decal/cleanable/blood/gibs) || ispath(blood_path, /obj/effect/decal/cleanable/blood/footprints) || ispath(blood_path, /obj/effect/decal/cleanable/blood/trail_holder) || ispath(blood_path, /obj/effect/decal/cleanable/blood/drip) || ispath(blood_path, /obj/effect/decal/cleanable/blood/hitsplatter) || ispath(blood_path, /obj/effect/decal/cleanable/blood/wallsplatter))
					blood_path = /obj/effect/decal/cleanable/blood
				var/obj/effect/decal/cleanable/blood/B = new blood_path(T)
				if(QDELETED(B))
					continue
				if(istext(entry["icon_state"]) && length(entry["icon_state"]))
					B.icon_state = entry["icon_state"]
				if(istext(entry["color"]))
					B.color = entry["color"]
				if(isnum(entry["dir"]) && entry["dir"] > 0)
					B.setDir(entry["dir"])
				if(isnum(entry["bloodiness"]))
					B.bloodiness = clamp(entry["bloodiness"], 0, BLOOD_AMOUNT_PER_DECAL)
				B.check_slippery()
				if(decayed)
					if(B.dry_timer)
						deltimer(B.dry_timer)
						B.dry_timer = null
					if(!B.is_old)
						B.make_old()
					B.alpha = 165
					B.desc = "Zaschnięta krew z poprzedniej zmiany."
				B.aquila_persistence_age = age
				loaded_count++

			if("cleanable")
				if(!isfloorturf(T))
					continue
				var/clean_path = istext(entry["type"]) ? text2path(entry["type"]) : null
				if(!ispath(clean_path) || !is_type_in_typecache(clean_path, GLOB.aquila_persistent_cleanable_types))
					continue
				if(ispath(clean_path, /obj/effect/decal/cleanable/vomit/old))
					clean_path = /obj/effect/decal/cleanable/vomit
				var/obj/effect/decal/cleanable/CL = new clean_path(T)
				if(QDELETED(CL))
					continue
				if(istext(entry["icon_state"]) && length(entry["icon_state"]))
					CL.icon_state = entry["icon_state"]
				if(istext(entry["color"]))
					CL.color = entry["color"]
				if(isnum(entry["dir"]) && entry["dir"] > 0)
					CL.setDir(entry["dir"])
				if(isnum(entry["pixel_x"]))
					CL.pixel_x = clamp(entry["pixel_x"], -16, 16)
				if(isnum(entry["pixel_y"]))
					CL.pixel_y = clamp(entry["pixel_y"], -16, 16)
				if(decayed)
					CL.alpha = 155
				CL.aquila_persistence_age = age
				loaded_count++

			if("casing")
				if(!isfloorturf(T))
					continue
				var/casing_path = istext(entry["type"]) ? text2path(entry["type"]) : null
				if(!ispath(casing_path, /obj/item/ammo_casing))
					continue
				var/obj/item/ammo_casing/C = new casing_path(T)
				if(QDELETED(C))
					continue
				// Krytyczna ochrona balansu: odtwarzamy wyłącznie puste, zużyte łuski.
				QDEL_NULL(C.BB)
				C.update_icon()
				if(istext(entry["name"]) && length(entry["name"]))
					C.name = entry["name"]
				if(isnum(entry["dir"]) && entry["dir"] > 0)
					C.setDir(entry["dir"])
				if(isnum(entry["pixel_x"]))
					C.pixel_x = clamp(entry["pixel_x"], -16, 16)
				if(isnum(entry["pixel_y"]))
					C.pixel_y = clamp(entry["pixel_y"], -16, 16)
				C.aquila_persistence_age = age
				loaded_count++

			if("trash")
				if(!isfloorturf(T))
					continue
				var/trash_path = istext(entry["type"]) ? text2path(entry["type"]) : null
				if(!ispath(trash_path, /obj/item/trash) || aquila_is_trophy_path_blacklisted(trash_path))
					continue
				var/obj/item/trash/TR = new trash_path(T)
				if(QDELETED(TR))
					continue
				if(isnum(entry["dir"]) && entry["dir"] > 0)
					TR.setDir(entry["dir"])
				if(isnum(entry["pixel_x"]))
					TR.pixel_x = clamp(entry["pixel_x"], -16, 16)
				if(isnum(entry["pixel_y"]))
					TR.pixel_y = clamp(entry["pixel_y"], -16, 16)
				TR.aquila_persistence_age = age
				loaded_count++

	return TRUE

/datum/aquila_ship_persistence_module/filth/save_to_dir(ship_dir)
	var/list/entries = list()
	for(var/turf/T as anything in aquila_ship_get_turfs())
		if(!aquila_ship_is_valid_turf(T))
			continue
		var/is_floor = isfloorturf(T)
		var/is_wall = iswallturf(T)
		if(!is_floor && !is_wall)
			continue
		var/key = aquila_ship_turf_key(T)
		if(!key)
			continue

		var/turf_count = 0
		for(var/atom/movable/AM in T)
			if(turf_count >= AQUILA_FILTH_MAX_PER_TURF)
				break
			if(QDELETED(AM) || AM.loc != T || aquila_persistence_from_map(AM))
				continue

			if(istype(AM, /obj/effect/decal/cleanable/crayon))
				var/obj/effect/decal/cleanable/crayon/CR = AM
				var/next_age = CR.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				entries += list(list(
					"kind" = "crayon",
					"turf" = key,
					"age" = next_age,
					"icon_state" = CR.icon_state,
					"alt_icon" = (CR.icon == 'icons/effects/96x32.dmi'),
					"name" = CR.name,
					"paint_colour" = CR.paint_colour,
					"rotation" = CR.rotation,
					"dir" = CR.dir,
					"pixel_x" = CR.pixel_x,
					"pixel_y" = CR.pixel_y,
				))
				turf_count++
				continue

			if(!is_floor)
				continue

			if(istype(AM, /obj/effect/decal/cleanable/blood/footprints))
				var/obj/effect/decal/cleanable/blood/footprints/FP = AM
				if(!FP.entered_dirs && !FP.exited_dirs)
					continue
				var/next_age = FP.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				var/list/shoe_paths = list()
				for(var/shoe_type in FP.shoe_types)
					if(ispath(shoe_type))
						shoe_paths += "[shoe_type]"
				entries += list(list(
					"kind" = "footprints",
					"turf" = key,
					"age" = next_age,
					"blood_state" = FP.blood_state,
					"footprint_sprite" = FP.footprint_sprite,
					"entered_dirs" = FP.entered_dirs,
					"exited_dirs" = FP.exited_dirs,
					"bloodiness" = FP.bloodiness,
					"color" = FP.color,
					"shoe_paths" = shoe_paths,
				))
				turf_count++
				continue

			if(istype(AM, /obj/effect/decal/cleanable/blood/gibs))
				var/obj/effect/decal/cleanable/blood/gibs/G = AM
				var/next_age = G.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				entries += list(list(
					"kind" = "gibs",
					"turf" = key,
					"age" = next_age,
					"type" = "[G.type]",
					"icon_state" = G.icon_state,
					"color" = G.color,
					"dir" = G.dir,
					"pixel_x" = G.pixel_x,
					"pixel_y" = G.pixel_y,
				))
				turf_count++
				continue

			if(istype(AM, /obj/effect/decal/cleanable/blood))
				if(istype(AM, /obj/effect/decal/cleanable/blood/trail_holder) || istype(AM, /obj/effect/decal/cleanable/blood/drip) || istype(AM, /obj/effect/decal/cleanable/blood/hitsplatter) || istype(AM, /obj/effect/decal/cleanable/blood/wallsplatter))
					continue
				var/obj/effect/decal/cleanable/blood/B = AM
				var/next_age = B.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				entries += list(list(
					"kind" = "blood",
					"turf" = key,
					"age" = next_age,
					"type" = "[B.type]",
					"icon_state" = B.icon_state,
					"color" = B.color,
					"dir" = B.dir,
					"bloodiness" = B.bloodiness,
				))
				turf_count++
				continue

			if(is_type_in_typecache(AM, GLOB.aquila_persistent_cleanable_types))
				var/obj/effect/decal/cleanable/CL = AM
				var/next_age = CL.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				entries += list(list(
					"kind" = "cleanable",
					"turf" = key,
					"age" = next_age,
					"type" = "[CL.type]",
					"icon_state" = CL.icon_state,
					"color" = CL.color,
					"dir" = CL.dir,
					"pixel_x" = CL.pixel_x,
					"pixel_y" = CL.pixel_y,
				))
				turf_count++
				continue

			if(istype(AM, /obj/item/ammo_casing))
				var/obj/item/ammo_casing/C = AM
				if(C.BB || C.anchored)
					continue
				var/next_age = C.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				entries += list(list(
					"kind" = "casing",
					"turf" = key,
					"age" = next_age,
					"type" = "[C.type]",
					"icon_state" = C.icon_state,
					"name" = C.name,
					"dir" = C.dir,
					"pixel_x" = C.pixel_x,
					"pixel_y" = C.pixel_y,
				))
				turf_count++
				continue

			if(istype(AM, /obj/item/trash))
				var/obj/item/trash/TR = AM
				if(TR.anchored || aquila_is_trophy_blacklisted(TR))
					continue
				var/next_age = TR.aquila_persistence_age + 1
				if(next_age >= AQUILA_FILTH_EXPIRE_AT)
					continue
				entries += list(list(
					"kind" = "trash",
					"turf" = key,
					"age" = next_age,
					"type" = "[TR.type]",
					"dir" = TR.dir,
					"pixel_x" = TR.pixel_x,
					"pixel_y" = TR.pixel_y,
				))
				turf_count++

	if(length(entries) > AQUILA_FILTH_MAX_ENTRIES)
		sortTim(entries, GLOBAL_PROC_REF(cmp_aquila_filth_age))
		entries.Cut(AQUILA_FILTH_MAX_ENTRIES + 1)

	return aquila_persistence_write_json(get_save_path(ship_dir), list("entries" = entries), schema_version)

#undef AQUILA_FILTH_DECAY_AT
#undef AQUILA_FILTH_EXPIRE_AT
#undef AQUILA_FILTH_MAX_ENTRIES
#undef AQUILA_FILTH_MAX_PER_TURF
