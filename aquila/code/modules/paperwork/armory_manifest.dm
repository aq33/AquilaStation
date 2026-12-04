// AQUILA - spis zbrojowni (plan Żandarmerii, F34; pomysł z /vg/station papers_dynamic.dm, paper/inventory/armory).
// W szafce Naczelnika leży papier ze spisem zbrojowni okrętu z numerami seryjnymi. Spis robi się raz, po starcie rundy
// (przy ładowaniu mapy zawartość szafek jeszcze nie istnieje). Braki względem spisu sprawdza się w rekordach ochrony
// (zakładka „Broń”, security_records_ui.dm).

/// Spis startowy: lista list("name", "serial"); null, dopóki spisu nie zrobiono
GLOBAL_LIST(aq_armory_manifest)
/// Godzina okrętowa spisu
GLOBAL_VAR(aq_armory_manifest_time)
/// Papiery czekające na spis
GLOBAL_LIST_EMPTY(aq_armory_manifest_papers)

/// Czy przedmiot trafia do spisu zbrojowni
/proc/aq_is_armory_manifest_item(obj/item/item)
	return istype(item, /obj/item/gun) || istype(item, /obj/item/clothing/suit/armor) || istype(item, /obj/item/clothing/head/helmet) \
		|| istype(item, /obj/item/melee/baton) || istype(item, /obj/item/shield)

/// Wpisy spisu dla rzeczy w podanych atomach (razem z zawartością szafek i skrzyń)
/proc/aq_armory_manifest_scan(list/roots)
	var/list/entries = list()
	for(var/atom/root as anything in roots)
		for(var/obj/item/item in root.GetAllContents())
			if(!aq_is_armory_manifest_item(item))
				continue
			var/obj/item/gun/gun = item
			var/serial = (istype(gun) && !gun.serial_filed) ? gun.serial_number : null
			entries += list(list("name" = item.name, "serial" = serial))
	return entries

/// Kafelki zbrojowni okrętu gracza
/proc/aq_station_armory_turfs()
	var/list/turfs = list()
	for(var/turf/armory_turf as anything in get_area_turfs(/area/ai_monitored/security/armory, 0, TRUE))
		if(is_station_level(armory_turf.z))
			turfs += armory_turf
	return turfs

/// Wpisy spisu, których nie ma w bieżącym stanie. Broń z numerem porównuje po numerze, resztę po nazwie i liczbie sztuk.
/proc/aq_armory_missing(list/manifest, list/current)
	var/list/present_serials = list()
	var/list/present_names = list()
	for(var/list/entry as anything in current)
		if(entry["serial"])
			present_serials[entry["serial"]] = TRUE
		else
			present_names[entry["name"]]++
	var/list/missing = list()
	for(var/list/entry as anything in manifest)
		if(entry["serial"])
			if(!present_serials[entry["serial"]])
				missing += list(entry)
		else if(present_names[entry["name"]])
			present_names[entry["name"]]--
		else
			missing += list(entry)
	return missing

/// Treść papieru ze spisem
/proc/aq_armory_manifest_text(list/entries, time)
	var/list/text = list("<center><b>SPIS ZBROJOWNI</b></center>")
	if(time)
		text += "<center><i>Stan z godziny [time]</i></center>"
	text += "<hr>"
	if(!length(entries))
		text += "Zbrojownia okrętu jest pusta albo okręt nie ma zbrojowni."
		return text.Join("<br>")
	var/list/counts = list()
	for(var/list/entry as anything in entries)
		if(entry["serial"])
			text += "[entry["name"]], nr <b>[entry["serial"]]</b>"
		else
			counts[entry["name"]]++
	for(var/name in counts)
		text += "[name] ×[counts[name]]"
	text += "<hr><i>Braki sprawdzisz w rekordach ochrony, w zakładce „Broń”.</i>"
	return text.Join("<br>")

/// Robi spis startowy i wypełnia czekające papiery
/proc/aq_take_armory_manifest()
	GLOB.aq_armory_manifest = aq_armory_manifest_scan(aq_station_armory_turfs())
	GLOB.aq_armory_manifest_time = station_time_timestamp()
	for(var/obj/item/paper/aq_armory_manifest/paper as anything in GLOB.aq_armory_manifest_papers)
		paper.write_manifest()
	GLOB.aq_armory_manifest_papers.Cut()

/obj/item/paper/aq_armory_manifest
	name = "spis zbrojowni"

/obj/item/paper/aq_armory_manifest/Initialize(mapload)
	. = ..()
	if(GLOB.aq_armory_manifest)
		write_manifest()
		return
	GLOB.aq_armory_manifest_papers += src
	var/static/scheduled = FALSE
	if(!scheduled)
		scheduled = TRUE
		SSticker.OnRoundstart(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(aq_take_armory_manifest)))

/obj/item/paper/aq_armory_manifest/Destroy()
	GLOB.aq_armory_manifest_papers -= src
	return ..()

/obj/item/paper/aq_armory_manifest/proc/write_manifest()
	add_raw_text(aq_armory_manifest_text(GLOB.aq_armory_manifest, GLOB.aq_armory_manifest_time))
	update_appearance()

// Spis w szafce Naczelnika (wersja SolGov nie woła ..(), więc ma własne nadpisanie)
/obj/structure/closet/secure_closet/warden/PopulateContents()
	. = ..()
	new /obj/item/paper/aq_armory_manifest(src)

/obj/structure/closet/secure_closet/warden/solgov/PopulateContents()
	. = ..()
	new /obj/item/paper/aq_armory_manifest(src)
