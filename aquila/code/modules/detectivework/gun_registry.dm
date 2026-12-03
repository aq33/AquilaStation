// AQUILA - rejestr broni (plan Żandarmerii, G20; pomysł z Civilization 13 "Firearm Database").
// Numer seryjny broni (ballistics.dm) -> pierwszy właściciel. Wpis powstaje przy wyposażeniu postaci,
// przy pierwszym podniesieniu broni w zbrojowni okrętu i przy zamówieniu z ładowni.
// Rejestr trzyma sam tekst, więc wpis zostaje po zniszczeniu broni. Spiłowany numer zrywa powiązanie:
// broni nie da się już połączyć z wpisem (skaner detektywa nie pokaże właściciela).

/// numer seryjny -> list("serial", "name", "owner", "source", "time")
GLOBAL_LIST_EMPTY(aq_gun_registry)

/// Zapisuje broń na właściciela, jeśli jeszcze nie ma wpisu. Zwraca TRUE, gdy dopisano.
/proc/aq_register_gun(obj/item/gun/gun, owner_name, source)
	if(!istype(gun) || !gun.serial_number || gun.serial_filed || !owner_name)
		return FALSE
	if(GLOB.aq_gun_registry[gun.serial_number])
		return FALSE
	GLOB.aq_gun_registry[gun.serial_number] = list(
		"serial" = gun.serial_number,
		"name" = gun.name,
		"owner" = owner_name,
		"source" = source,
		"time" = station_time_timestamp(),
	)
	return TRUE

/// Zapisuje każdą broń z numerem w zawartości atomu (też w plecaku i kaburze)
/proc/aq_register_guns_in(atom/holder, owner_name, source)
	. = 0
	for(var/obj/item/gun/gun in holder.GetAllContents())
		if(aq_register_gun(gun, owner_name, source))
			.++

/// Nazwisko do rejestru: z karty, a bez karty prawdziwe imię
/proc/aq_gun_registry_owner_name(mob/user)
	var/obj/item/card/id/card = user?.get_idcard(TRUE)
	if(istype(card) && card.registered_name)
		return card.registered_name
	return user?.real_name

/// Zarejestrowany właściciel tej broni albo null (brak numeru, numer spiłowany, broń niewydana)
/obj/item/gun/proc/aq_registered_owner()
	if(!serial_number || serial_filed)
		return null
	var/list/entry = GLOB.aq_gun_registry[serial_number]
	return entry?["owner"]

// Wyposażenie postaci (start rundy, spóźnieni, stroje z panelu admina)
/mob/living/carbon/human/equipOutfit(outfit, visualsOnly = FALSE)
	. = ..()
	if(!. || visualsOnly || istype(src, /mob/living/carbon/human/dummy))
		return
	aq_register_guns_in(src, real_name, "wyposażenie")

// Pierwsze podniesienie w zbrojowni okrętu
/obj/item/gun/pickup(mob/user)
	. = ..()
	if(serial_number && ishuman(user) && !GLOB.aq_gun_registry[serial_number] && aq_is_station_armory(src))
		aq_register_gun(src, aq_gun_registry_owner_name(user), "zbrojownia")

// Zamówienie z ładowni: broń w skrzyni należy do zamawiającego
/datum/supply_order/generate(atom/A)
	. = ..()
	if(. && orderer)
		aq_register_guns_in(., orderer, "zamówienie")

// Drobne zamówienia lecą wspólną skrzynią: płatne z konta należą do płacącego (misc_own to właściciel konta),
// a wspólna skrzynia ładowni nie zna zamawiających, więc broń trafia do rejestru jako ładowni
/datum/supply_order/generateCombo(miscbox, misc_own, misc_contents)
	. = ..()
	if(miscbox)
		aq_register_guns_in(miscbox, misc_own == "Cargo" ? "Ładownia" : misc_own, "zamówienie")

/// Wpisy rejestru do okna rekordów ochrony
/proc/aq_gun_registry_ui_data()
	var/list/out = list()
	for(var/serial in GLOB.aq_gun_registry)
		var/list/entry = GLOB.aq_gun_registry[serial]
		out += list(entry.Copy())
	return out
