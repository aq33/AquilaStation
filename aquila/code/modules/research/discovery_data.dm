// AQUILA - punkty badań odkryć bez nowej maszyny.
// PKT1 (pomysł z Tau Ceti): naukowiec w goglach naukowych, który ogląda ciekawy okaz (komponent discoverable), po 5 s
//   patrzenia dostaje te same punkty co ze skanera odkryć. Wspólny rejestr „raz na rodzaj” z techwebu, więc nie da się
//   zebrać punktów dwa razy (skanerem i wzrokiem).
// PKT2 (pomysł z CEV Eris): skaner odkryć czyta też dane, których nie ma na żadnym okazie: raporty z autopsji (czym zadano
//   rany), objawy chorób, rodzaje ekstraktów szlamów i mechy. Każdy rodzaj raz na rundę.
//   Źródła danych to podtypy /datum/discovery_data_source: kolejny moduł (np. psychotronika) dopisuje się jako nowy podtyp,
//   bez zmian w skanerze.

/// Ile trwa badanie przez oglądanie
#define DISCOVERY_LOOK_TIME (5 SECONDS)
/// Ile trwa skan danych skanerem odkryć (jak skan okazu)
#define DISCOVERY_DATA_SCAN_TIME (5 SECONDS)

// PKT1: badanie przez oglądanie

/datum/component/discoverable
	/// Kto teraz przygląda się okazowi w goglach
	var/list/studying

/datum/component/discoverable/Destroy(force, silent)
	studying = null
	return ..()

/datum/component/discoverable/examine(datum/source, mob/user, atom/thing)
	. = ..()
	if(scanned || !isliving(user) || !user.research_scanner || !user.client)
		return
	if(LAZYFIND(studying, user))
		return
	INVOKE_ASYNC(src, PROC_REF(study_by_looking), user)

/datum/component/discoverable/proc/study_by_looking(mob/living/user)
	var/atom/A = parent
	var/datum/techweb/web = SSresearch.science_tech
	var/discover_id = get_discover_id?.Invoke() || A.type
	if(!web || (web.scanned_atoms[discover_id] && !unique))
		return
	to_chat(user, span_notice("Przyglądasz się uważnie [A]. Gogle naukowe zbierają dane..."))
	LAZYADD(studying, user)
	var/success = do_after(user, DISCOVERY_LOOK_TIME, FALSE, A, extra_checks = CALLBACK(src, PROC_REF(can_study), user))
	if(QDELETED(src))
		return
	LAZYREMOVE(studying, user)
	if(!success)
		return
	discovery_scan(web, user)

/datum/component/discoverable/proc/can_study(mob/living/user)
	var/atom/A = parent
	return !QDELETED(A) && user.research_scanner && can_see(user, A, 7)

// PKT2: skaner danych

/// Źródło danych dla skanera odkryć. collect() zwraca listę: identyfikator odkrycia => list(punkty, opis)
/datum/discovery_data_source
	var/name = "dane"

/datum/discovery_data_source/proc/collect(atom/target, mob/user)
	return list()

/// Wszystkie źródła danych (podtypy), jedna instancja każdego
GLOBAL_LIST_INIT(discovery_data_sources, init_discovery_data_sources())

/proc/init_discovery_data_sources()
	. = list()
	for(var/path in subtypesof(/datum/discovery_data_source))
		. += new path

/// Raport z autopsji: każde narzędzie albo kaliber, którym zadano rany, raz na rundę
/datum/discovery_data_source/autopsy
	name = "raport z autopsji"

/datum/discovery_data_source/autopsy/collect(atom/target, mob/user)
	. = list()
	var/obj/item/paper/report = target
	if(!istype(report) || !length(report.aq_autopsy_sources))
		return
	for(var/source in report.aq_autopsy_sources)
		.["autopsy:[source]"] = list(300, "rany: [source]")

/// Objawy chorób u żywego albo martwego moba i we krwi w pojemniku
/datum/discovery_data_source/disease
	name = "objawy chorób"

/datum/discovery_data_source/disease/collect(atom/target, mob/user)
	. = list()
	var/list/diseases = list()
	if(isliving(target))
		var/mob/living/L = target
		diseases += L.diseases
	else if(isobj(target) && target.reagents)
		for(var/datum/reagent/blood/B in target.reagents.reagent_list)
			var/list/viruses = B.data?["viruses"]
			if(islist(viruses))
				diseases += viruses
	for(var/datum/disease/D as anything in diseases)
		if(!istype(D))
			continue
		if(istype(D, /datum/disease/advance))
			var/datum/disease/advance/A = D
			for(var/datum/symptom/S as anything in A.symptoms)
				.["symptom:[S.type]"] = list(200, "objaw: [S.name]")
		else
			.["disease:[D.type]"] = list(200, "choroba: [D.name]")

/// Rodzaj ekstraktu szlama
/datum/discovery_data_source/slime_extract
	name = "ekstrakt szlama"

/datum/discovery_data_source/slime_extract/collect(atom/target, mob/user)
	. = list()
	if(istype(target, /obj/item/slime_extract))
		.["extract:[target.type]"] = list(300, "ekstrakt: [target.name]")

/// Model mecha
/datum/discovery_data_source/mecha
	name = "mech"

/datum/discovery_data_source/mecha/collect(atom/target, mob/user)
	. = list()
	if(istype(target, /obj/mecha))
		.["mecha:[target.type]"] = list(500, "mech: [initial(target.name)]")

/obj/item/paper
	/// AQUILA - czym zadano rany według raportu z autopsji (dla skanera odkryć)
	var/list/aq_autopsy_sources

/**
 * Rodzaje ran według dziennika ran kończyn. Czyta to raport z autopsji.
 * Klucz to rodzaj rany, przy postrzale z kalibrem (bez sygnatury broni), przy pocisku energii z nazwą pocisku.
 * Nazwy przedmiotów odpadają: każdy przedmiot (i każda nazwa nadana długopisem) dawałby nowe dane bez końca.
 */
/mob/living/carbon/proc/aq_autopsy_wound_sources()
	. = list()
	// Rodzaj rany nie ma nawiasów, więc kończy się na pierwszym " (": nawias w nazwie przedmiotu nie przesuwa granicy
	var/static/regex/wound_source = regex(@"^\S+ - ([^(]+?) \((.+)\), \d+ obr\.$")
	for(var/obj/item/bodypart/BP as anything in bodyparts)
		for(var/entry in BP.aq_wound_log)
			if(!wound_source.Find(entry))
				continue
			var/kind = wound_source.group[1]
			var/source = wound_source.group[2]
			if(findtext(source, "kaliber ") == 1)
				var/signature_at = findtext(source, ",")
				. |= "[kind]: [signature_at ? copytext(source, 1, signature_at) : source]"
			else if(source == "walka wręcz" || kind == "rana od pocisku" || kind == "oparzenie od pocisku")
				. |= "[kind]: [source]"
			else
				. |= kind

/obj/item/discovery_scanner
	/// Skaner właśnie zbiera dane (PKT2)
	var/data_scanning = FALSE

/// Dane, których skaner jeszcze nie ma w techwebie: identyfikator => list(punkty, opis)
/obj/item/discovery_scanner/proc/new_data_on(atom/target)
	. = list()
	if(!linked_techweb)
		return
	for(var/datum/discovery_data_source/source as anything in GLOB.discovery_data_sources)
		var/list/found = source.collect(target, null)
		for(var/id in found)
			if(!linked_techweb.scanned_atoms[id])
				.[id] = found[id]

/// Czy skaner ma co czytać z celu (źródła danych, a nie komponent okazu)
/obj/item/discovery_scanner/proc/has_data_source(atom/target)
	if(target.GetComponent(/datum/component/discoverable))
		return FALSE
	for(var/datum/discovery_data_source/source as anything in GLOB.discovery_data_sources)
		if(length(source.collect(target, null)))
			return TRUE
	return FALSE

/obj/item/discovery_scanner/proc/begin_data_scan(mob/user, atom/target)
	if(data_scanning)
		return
	to_chat(user, span_notice("Zaczynasz zbierać dane z [target]..."))
	data_scanning = TRUE
	var/success = do_after(user, DISCOVERY_DATA_SCAN_TIME, TRUE, get_turf(user))
	data_scanning = FALSE
	if(!success || QDELETED(target))
		return
	data_scan(user, target)

/// Dopisuje nowe dane do techwebu. Zwraca liczbę zdobytych punktów
/obj/item/discovery_scanner/proc/data_scan(mob/user, atom/target)
	var/list/fresh = new_data_on(target)
	if(!length(fresh))
		if(user)
			to_chat(user, span_warning("Dane z [target] są już w systemie."))
		return 0
	var/total = 0
	var/list/labels = list()
	for(var/id in fresh)
		var/list/entry = fresh[id]
		linked_techweb.scanned_atoms[id] = TRUE
		total += entry[1]
		labels += entry[2]
	linked_techweb.add_point_type(TECHWEB_POINT_TYPE_DISCOVERY, total)
	if(user)
		playsound(user, 'sound/machines/terminal_success.ogg', 60)
		to_chat(user, span_notice("Nowe dane ([labels.Join(", ")]): [total] punktów odkryć."))
	return total

/obj/item/discovery_scanner/pre_attack(atom/A, mob/living/user, params)
	if(has_data_source(A))
		INVOKE_ASYNC(src, PROC_REF(begin_data_scan), user, A)
		return FALSE
	return ..()

/obj/item/discovery_scanner/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag && has_data_source(target))
		INVOKE_ASYNC(src, PROC_REF(begin_data_scan), user, target)

#undef DISCOVERY_LOOK_TIME
#undef DISCOVERY_DATA_SCAN_TIME
