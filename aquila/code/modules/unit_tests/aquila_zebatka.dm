// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - Kult Zębatki: postęp kompasu z trzech źródeł; komplet tortur i przedmiotów wystarcza bez prądu,
/// a przesłuchanie osoby z implantem lojalności liczy się podwójnie i tylko raz
/datum/unit_test/aquila_zebatka_kompas

/datum/unit_test/aquila_zebatka_kompas/Run()
	var/datum/zebatka/old = GLOB.zebatka
	var/datum/zebatka/Z = new
	Z.tortury_wymagane = 10
	Z.przedmioty_wymagane = 2
	. = check(Z)
	qdel(Z)
	GLOB.zebatka = old

/datum/unit_test/aquila_zebatka_kompas/proc/check(datum/zebatka/Z)
	TEST_ASSERT_EQUAL(Z.postep(), 0, "A fresh compass has progress")
	Z.energia = ZEBATKA_KOMPAS_ENERGIA / 2
	TEST_ASSERT_EQUAL(round(Z.postep()), 50, "Half of the power threshold isn't half of the progress")
	Z.energia = ZEBATKA_KOMPAS_ENERGIA * 3
	TEST_ASSERT_EQUAL(Z.postep(), 100, "Progress goes over 100%")
	Z.energia = 0
	for(var/i in 1 to 9)
		Z.torturowani["osoba [i]"] = 1
	Z.przedmioty = 2
	TEST_ASSERT(Z.postep() < 100, "The compass filled up with 9 of 10 required interrogations")
	Z.torturowani["osoba 10"] = 1
	TEST_ASSERT_EQUAL(Z.postep(), 100, "85% of the crew and all items don't fill the compass without power")
	Z.przedmioty = 1
	TEST_ASSERT(Z.postep() < 100, "The compass filled up with a missing item")
	Z.torturowani.Cut()

	var/mob/living/carbon/human/captive = allocate(/mob/living/carbon/human)
	captive.mind_initialize()
	ADD_TRAIT(captive, TRAIT_MINDSHIELD, "aquila_zebatka_test")
	TEST_ASSERT(Z.dodaj_torturowanego(captive), "Interrogation didn't count")
	TEST_ASSERT_EQUAL(Z.torturowani[captive.mind], 2, "A mindshielded captive doesn't count double")
	TEST_ASSERT(!Z.dodaj_torturowanego(captive), "The same captive counted twice")

/// AQUILA - Kult Zębatki: zniszczona Arka kończy rundę dużą porażką kultu, a wynik przechodzi do kampanii
/// (wygrana zabiera układ, duża porażka go oddaje poprzedniemu właścicielowi; zapis wraca przy starcie rundy)
/datum/unit_test/aquila_zebatka_kampania

/datum/unit_test/aquila_zebatka_kampania/Run()
	var/datum/zebatka/old_zebatka = GLOB.zebatka
	var/datum/hex_war/old_war = GLOB.hex_war
	var/datum/star_system/S
	for(var/datum/star_system/candidate as anything in SSstar_system.systems)
		if(candidate.owner != ZEBATKA_FRAKCJA && candidate != SSstar_system.find_main_overmap()?.current_system)
			S = candidate
			break
	var/old_owner = S?.owner
	var/old_alignment = S?.alignment
	var/datum/hex_war/W = new
	GLOB.hex_war = W
	. = check(S, old_owner)
	GLOB.hex_war = old_war
	qdel(W)
	if(S)
		S.owner = old_owner
		S.alignment = old_alignment
	if(GLOB.zebatka)
		qdel(GLOB.zebatka)
	GLOB.zebatka = old_zebatka

/datum/unit_test/aquila_zebatka_kampania/proc/check(datum/star_system/S, old_owner)
	TEST_ASSERT(S, "No star system to capture")
	var/datum/hex_war/W = GLOB.hex_war

	var/datum/zebatka/Z = new
	Z.faza = ZEBATKA_FAZA_OBRONA
	Z.cel = S
	var/obj/structure/overmap/zebatka/arka/arka = new
	Z.arka = arka
	qdel(arka)
	TEST_ASSERT_EQUAL(Z.faza, ZEBATKA_FAZA_KONIEC, "Destroying the Ark didn't end the cult's round")
	TEST_ASSERT_EQUAL(Z.wynik, ZEBATKA_WYNIK_DUZA_PORAZKA, "Destroying the Ark isn't a major loss")
	qdel(Z)

	TEST_ASSERT(zebatka_kampania_wynik(ZEBATKA_WYNIK_WYGRANA, S, TRUE), "The campaign ignored the result")
	TEST_ASSERT_EQUAL(S.owner, ZEBATKA_FRAKCJA, "A won Ark didn't capture the system")
	TEST_ASSERT_EQUAL(S.alignment, ZEBATKA_FRAKCJA, "The captured system isn't held by the cult")
	TEST_ASSERT_EQUAL(W.zebatka_opinia, 20, "Leaving the Ark alone didn't raise the cult's opinion")

	var/list/saved = list("uklady" = W.zebatka_uklady.Copy(), "opinia" = W.zebatka_opinia, "oslabienie" = 1)
	S.owner = old_owner
	S.alignment = old_owner
	var/datum/hex_war/loaded = new
	loaded.zebatka_wczytaj(saved)
	TEST_ASSERT_EQUAL(S.owner, ZEBATKA_FRAKCJA, "The cult's system didn't come back from the campaign save")
	TEST_ASSERT_EQUAL(loaded.zebatka_opinia, 20, "The opinion didn't come back from the campaign save")
	TEST_ASSERT(loaded.zebatka_oslabiony && !loaded.zebatka_oslabienie, "The last weakened round didn't apply or didn't run out")
	qdel(loaded)

	zebatka_kampania_wynik(ZEBATKA_WYNIK_DUZA_PORAZKA, null, FALSE)
	TEST_ASSERT_EQUAL(S.owner, old_owner, "A major loss didn't give the system back to its previous owner")
	TEST_ASSERT(!length(W.zebatka_uklady), "The cult kept the lost system")

	zebatka_kampania_wynik(ZEBATKA_WYNIK_MALA_PORAZKA, null, FALSE)
	TEST_ASSERT_EQUAL(W.zebatka_oslabienie, ZEBATKA_RUNDY_OSLABIENIA, "A minor loss didn't weaken the cult")

/// AQUILA - Kult Zębatki: okręt graczy skoczył do innego układu, zanim prom się przyczepił. Prom nie zostaje
/// w starym układzie bez końca: po czasie pościgu wychodzi przy okręcie (czekający albo przyczepiony prom nie skacze)
/datum/unit_test/aquila_zebatka_pogon

/datum/unit_test/aquila_zebatka_pogon/Run()
	var/obj/structure/overmap/host = SSstar_system.find_main_overmap()
	TEST_ASSERT(host?.current_system, "No main ship in a star system")
	var/datum/star_system/other
	for(var/datum/star_system/candidate as anything in SSstar_system.systems)
		if(candidate != host.current_system)
			other = candidate
			break
	TEST_ASSERT(other, "No other star system")
	var/obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/craft = antag_arrival_launch(/datum/map_template/shuttle/antag_arrival/zebatka, list(), host)
	TEST_ASSERT(istype(craft), "The brass shuttle didn't arrive")
	var/datum/zebatka/old = GLOB.zebatka
	var/datum/zebatka/Z = new
	Z.prom = craft
	. = check(Z, craft, host, other)
	Z.prom = null
	qdel(Z)
	GLOB.zebatka = old
	qdel(craft)

/datum/unit_test/aquila_zebatka_pogon/proc/check(datum/zebatka/Z, obj/structure/overmap/small_craft/transport/sabre/shuttle/arrival/zebatka/craft, obj/structure/overmap/host, datum/star_system/other)
	Z.pogon()
	TEST_ASSERT_EQUAL(Z.pogon_od, 0, "The pursuit started with the shuttle in the ship's system")
	// Okręt odskoczył: prom zostaje w starym układzie
	host.current_system.remove_ship(craft, null, FALSE)
	craft.current_system = other
	craft.zebatka_czeka = TRUE
	Z.pogon()
	TEST_ASSERT_EQUAL(Z.pogon_od, 0, "The pursuit started while the shuttle waits for the ship to leave FTL")
	craft.zebatka_czeka = FALSE
	Z.pogon()
	TEST_ASSERT(Z.pogon_od, "The pursuit didn't start after the ship jumped away")
	Z.pogon()
	TEST_ASSERT_EQUAL(craft.current_system, other, "The shuttle jumped before the pursuit time")
	Z.pogon_od = world.time - ZEBATKA_CZAS_POGONI
	Z.pogon()
	TEST_ASSERT_EQUAL(Z.pogon_od, 0, "The pursuit timer didn't reset after the jump")
	TEST_ASSERT_EQUAL(craft.current_system, host.current_system, "The shuttle didn't follow the ship to its system")
	TEST_ASSERT_EQUAL(craft.z, host.z, "The shuttle isn't on the ship's overmap level")
	TEST_ASSERT(craft in host.current_system.system_contents, "The shuttle isn't listed in the ship's system")
	// Przyczepiony prom nie jest w żadnym układzie i nie skacze
	craft.zebatka_ukryj()
	Z.pogon()
	TEST_ASSERT_EQUAL(Z.pogon_od, 0, "The pursuit started for an attached shuttle")
	TEST_ASSERT(!craft.current_system, "The attached shuttle came back on its own")

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
