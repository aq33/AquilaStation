// AQUILA - skaner pomiarowy planet. Pomysł z shiptest-ss13/Shiptest#2103 (niescalony, AGPLv3): punkty pomiarowe na
// powierzchni planet (niewidoczne gołym okiem) i skaner, który przy punkcie zbiera dane warte punktów badań.
// Zmiany względem Shiptesta:
// - skaner ręczny (pinpointer) zamiast plecaka z ładowaną sondą: bez nowej nakładki graficznej, sprite pinpointera;
// - punkty stają przy żyłach rud, anomaliach planetarnych i ruinach powierzchni (Shiptest: wpisane w generatory biomów);
// - dane zostają w skanerze (Shiptest: wydrukowane notatki badawcze), a oddaje się je na konsoli badań albo konsoli
//   zaopatrzenia z wyborem nagrody: punkty badań albo kredyty w budżecie zaopatrzenia.

/// Ile punktów pomiarowych dostaje jedna powierzchnia
#define SURVEY_POINTS_MIN 3
#define SURVEY_POINTS_MAX 5
/// Ile pól od żyły, anomalii albo ruiny może stanąć punkt
#define SURVEY_POINT_SPREAD 3
/// Kredyty za jeden punkt badań przy wyborze kredytów
#define SURVEY_CREDITS_PER_POINT 2

GLOBAL_LIST_EMPTY(survey_points)

/// Punkt pomiarowy: miejsce warte zbadania skanerem. Gołym okiem go nie widać (widzą go duchy), skaner go wskazuje.
/obj/effect/survey_point
	name = "punkt pomiarowy"
	desc = "Miejsce o nietypowych odczytach, warte zbadania skanerem pomiarowym."
	icon = 'icons/effects/landmarks_static.dmi'
	icon_state = "generic_event"
	invisibility = INVISIBILITY_OBSERVER
	alpha = 120
	anchored = TRUE
	/// Ile punktów badań dają dane z tego miejsca
	var/research_value
	/// Zbadany: drugi skan nic nie da
	var/scanned = FALSE

/obj/effect/survey_point/Initialize(mapload)
	. = ..()
	research_value = rand(1000, 2000)
	GLOB.survey_points += src

/obj/effect/survey_point/Destroy()
	GLOB.survey_points -= src
	return ..()

/obj/effect/survey_point/ex_act(severity, target)
	return

/obj/effect/survey_point/singularity_pull()
	return

/// Stawia na gotowej powierzchni kilka punktów pomiarowych: przy żyłach rud, anomaliach i ruinach, a gdy ich brak, w
/// losowych miejscach, na które da się wejść
/datum/planet_surface/proc/place_survey_points(list/inner)
	var/list/anchors = list()
	for(var/obj/structure/vein/vein as anything in GLOB.ore_veins)
		var/turf/T = get_turf(vein)
		if(contains(T))
			anchors += T
	for(var/obj/effect/anomaly/anomaly in GLOB.poi_list)
		var/turf/T = get_turf(anomaly)
		if(contains(T))
			anchors += T
	for(var/area/ruin_area as anything in ruin_areas)
		var/list/ruin_turfs = list()
		for(var/turf/T in ruin_area)
			if(!is_planet_hazard_turf(T))
				ruin_turfs += T
		if(length(ruin_turfs))
			anchors += pick(ruin_turfs)
		PLANET_CHECK_TICK
	var/wanted = rand(SURVEY_POINTS_MIN, SURVEY_POINTS_MAX)
	var/list/used = list()
	shuffle_inplace(anchors)
	for(var/turf/anchor as anything in anchors)
		if(length(used) >= wanted)
			break
		var/list/spots = list()
		for(var/turf/T as anything in RANGE_TURFS(SURVEY_POINT_SPREAD, anchor))
			// Tylko pola, na które da się wejść: punkt w skale albo w ścianie trzeba by najpierw wykopać
			if(!used[T] && contains(T) && isopenturf(T) && !is_blocked_turf(T, TRUE) && !is_planet_hazard_turf(T))
				spots += T
		if(!length(spots))
			continue
		var/turf/spot = pick(spots)
		used[spot] = TRUE
		new /obj/effect/survey_point(spot)
	for(var/attempt in 1 to 200)
		if(length(used) >= wanted || !length(inner))
			break
		var/turf/T = pick(inner)
		if(used[T] || !isopenturf(T) || is_blocked_turf(T, TRUE) || is_planet_hazard_turf(T))
			continue
		used[T] = TRUE
		new /obj/effect/survey_point(T)
	return length(used)

/// Skaner pomiarowy: wskazuje najbliższy niezbadany punkt na tej samej powierzchni, a przy punkcie zbiera z niego dane
/obj/item/pinpointer/survey
	name = "skaner pomiarowy"
	desc = "Ręczny skaner naukowy. Wskazuje punkty pomiarowe na powierzchni planety, a użyty przy punkcie zbiera z niego dane. Dane oddaje się na konsoli badań albo konsoli zaopatrzenia."
	icon_state = "pinpointer_crew"
	minimum_range = 1
	custom_price = 300
	/// Jak długo trwa zbieranie danych z jednego punktu
	var/scan_time = 8 SECONDS
	/// Trwa skan (nie da się zacząć drugiego naraz)
	var/scanning = FALSE
	/// Zebrane dane: suma punktów badań i liczba zbadanych punktów
	var/stored_research = 0
	var/stored_scans = 0

/obj/item/pinpointer/survey/examine(mob/user)
	. = ..()
	if(stored_scans)
		. += span_notice("Zapisane dane z [stored_scans] punktów pomiarowych, warte [stored_research] punktów badań albo [stored_research * SURVEY_CREDITS_PER_POINT] kr.")
	else
		. += span_notice("Brak zapisanych danych.")
	. += span_notice("Użyj go w ręce przy punkcie pomiarowym, żeby zebrać dane, a gdzie indziej, żeby włączyć albo wyłączyć wskazywanie punktów.")

/obj/item/pinpointer/survey/attack_self(mob/living/user)
	var/obj/effect/survey_point/point = nearby_point()
	if(point)
		survey(user, point)
		return
	if(active)
		toggle_on()
		to_chat(user, span_notice("Wyłączasz skaner pomiarowy."))
		return
	if(!scan_for_target())
		to_chat(user, span_notice("Skaner nie wykrywa w pobliżu żadnych niezbadanych punktów pomiarowych."))
		return
	toggle_on()
	to_chat(user, span_notice("Włączasz skaner pomiarowy: wskazuje najbliższy punkt pomiarowy."))

/// Niezbadany punkt na polu skanera albo tuż obok
/obj/item/pinpointer/survey/proc/nearby_point()
	var/turf/here = get_turf(src)
	if(!here)
		return
	for(var/obj/effect/survey_point/point in range(1, here))
		if(!point.scanned)
			return point

/// Najbliższy niezbadany punkt na tym samym poziomie i w tej samej rezerwacji (planety dzielą poziom z)
/obj/item/pinpointer/survey/scan_for_target()
	target = null
	var/turf/here = get_turf(src)
	if(!here)
		return
	var/datum/turf_reservation/here_reservation = SSmapping.used_turfs[here]
	var/located_dist
	for(var/obj/effect/survey_point/point as anything in GLOB.survey_points)
		if(point.scanned)
			continue
		var/turf/there = get_turf(point)
		if(!there || there.z != here.z || SSmapping.used_turfs[there] != here_reservation)
			continue
		var/dist = get_dist(here, there)
		if(!target || dist < located_dist)
			located_dist = dist
			target = point
	return target

/// Zbiera dane z punktu (do_after). Zwraca, czy dane trafiły do skanera.
/obj/item/pinpointer/survey/proc/survey(mob/living/user, obj/effect/survey_point/point)
	if(scanning || QDELETED(point) || point.scanned)
		return FALSE
	scanning = TRUE
	to_chat(user, span_notice("Zaczynasz zbierać dane z punktu pomiarowego."))
	playsound(src, 'sound/effects/ping.ogg', 20)
	var/success = do_after(user, scan_time, target = point)
	scanning = FALSE
	if(!success || QDELETED(point) || point.scanned)
		playsound(src, 'sound/machines/buzz-sigh.ogg', 20)
		to_chat(user, span_warning("Skan przerwany, dane są niepełne. Spróbuj jeszcze raz."))
		return FALSE
	point.scanned = TRUE
	stored_research += point.research_value
	stored_scans++
	playsound(src, 'sound/machines/ping.ogg', 30)
	to_chat(user, span_notice("Dane zapisane w skanerze. Oddaj je na konsoli badań albo konsoli zaopatrzenia."))
	qdel(point)
	if(active)
		scan_for_target()
		update_icon()
	return TRUE

/// Oddaje dane: punkty badań dla nauki albo kredyty w budżecie zaopatrzenia. Zwraca wypłaconą ilość.
/obj/item/pinpointer/survey/proc/hand_in(mob/user, credits = FALSE)
	if(!stored_research)
		return 0
	var/amount = stored_research
	if(credits)
		var/datum/bank_account/cargo = SSeconomy.get_dep_account(ACCOUNT_CAR)
		if(!cargo)
			return 0
		amount *= SURVEY_CREDITS_PER_POINT
		cargo.adjust_money(amount)
		to_chat(user, span_notice("Dane z [stored_scans] punktów pomiarowych sprzedane: budżet zaopatrzenia dostaje [amount] kr."))
	else
		SSresearch.science_tech.add_point_list(list(TECHWEB_POINT_TYPE_GENERIC = amount))
		to_chat(user, span_notice("Dane z [stored_scans] punktów pomiarowych przesłane do nauki: [amount] punktów badań."))
	log_game("[key_name(user)] handed in survey data from [stored_scans] points for [amount] [credits ? "credits" : "research points"]")
	stored_research = 0
	stored_scans = 0
	playsound(src, 'sound/machines/terminal_prompt_confirm.ogg', 30)
	return amount

/// Wybór nagrody przy konsoli
/obj/item/pinpointer/survey/proc/choose_hand_in(mob/user, obj/machinery/console)
	if(!stored_research)
		to_chat(user, span_warning("Skaner nie ma zapisanych danych pomiarowych."))
		return
	var/choice = tgui_alert(user, "Dane z [stored_scans] punktów pomiarowych: [stored_research] punktów badań albo [stored_research * SURVEY_CREDITS_PER_POINT] kr dla zaopatrzenia.", "Oddanie danych pomiarowych", list("Punkty badań", "Kredyty"))
	if(!choice || QDELETED(src) || QDELETED(console) || !user.Adjacent(console) || !user.is_holding(src))
		return
	hand_in(user, choice == "Kredyty")

/obj/machinery/computer/rdconsole/attackby(obj/item/weapon, mob/user, params)
	if(istype(weapon, /obj/item/pinpointer/survey))
		INVOKE_ASYNC(weapon, TYPE_PROC_REF(/obj/item/pinpointer/survey, choose_hand_in), user, src)
		return TRUE
	return ..()

/obj/machinery/computer/cargo/attackby(obj/item/weapon, mob/user, params)
	if(istype(weapon, /obj/item/pinpointer/survey))
		INVOKE_ASYNC(weapon, TYPE_PROC_REF(/obj/item/pinpointer/survey, choose_hand_in), user, src)
		return TRUE
	return ..()

/datum/design/survey_scanner
	name = "Skaner pomiarowy"
	desc = "Skaner, który wskazuje punkty pomiarowe na planetach i zbiera z nich dane warte punktów badań albo kredytów."
	id = "aquila_survey_scanner"
	build_type = PROTOLATHE
	materials = list(/datum/material/iron = 1000, /datum/material/glass = 500)
	build_path = /obj/item/pinpointer/survey
	category = list("Equipment")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

/datum/techweb_node/base/New()
	. = ..()
	design_ids += "aquila_survey_scanner"

#undef SURVEY_POINTS_MIN
#undef SURVEY_POINTS_MAX
#undef SURVEY_POINT_SPREAD
#undef SURVEY_CREDITS_PER_POINT
