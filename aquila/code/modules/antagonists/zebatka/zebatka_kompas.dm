// AQUILA - kompas Kultu Zębatki i wasale. Kompas stoi na promie i wskazuje układ, w którym bariera między wymiarami
// jest najcieńsza. Postęp (zebatka_tryb.dm, /datum/zebatka/proc/postep):
//  - moc kultu z zębatek w APC okrętu (sama może naładować kompas do pełna),
//  - przesłuchania: pojmany członek załogi przypięty do kompasu (85% załogi = 66% postępu, mindshield liczy się podwójnie),
//  - ważne przedmioty z okrętu (komplet 1-3 zależnie od liczby sług = 33% postępu, każdy daje sługom zębatki do inkantacji).
// Przesłuchanego bez mindshielda sługa może zwasalizować: tymczasowa konwersja, która znika przy odczepieniu promu albo
// po wodzie święconej. Znak uległości w tym trybie też daje tylko wasali.

/// Przedmioty, które kompas przyjmuje (unikaty z okrętu)
GLOBAL_LIST_INIT(zebatka_wazne_przedmioty, typecacheof(list(
	/obj/item/gun/energy/laser/captain,
	/obj/item/hand_tele,
	/obj/item/nuke_core,
	/obj/item/clothing/accessory/medal/gold/captain,
	/obj/item/reagent_containers/hypospray/CMO,
	/obj/item/areaeditor/blueprints,
	/obj/item/blackbox,
	/obj/item/clothing/shoes/magboots/advance,
	/obj/item/tank/jetpack/oxygen/captain,
	/obj/item/gun/ballistic/automatic/pistol/glock/security/hos,
	/obj/item/ship_weapon/ammunition/torpedo/nuke,
)))

/obj/structure/destructible/clockwork/zebatka_kompas
	name = "mosiężny kompas"
	desc = "Mosiężna machina ze strzałką, która kręci się bez końca. Ma uchwyty na ręce i nogi."
	clockwork_desc = "Kompas szuka układu, w którym bariera między wymiarami jest najcieńsza. Karmi go moc z zębatek w APC okrętu. Przypnij do niego pojmanego (przeciągnij go na kompas), żeby go przesłuchać, i oddaj mu ważne przedmioty z okrętu."
	icon = 'aquila/icons/obj/zebatka/kompas.dmi'
	icon_state = "kompas"
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF
	can_buckle = TRUE
	buckle_lying = 0
	max_buckled_mobs = 1
	can_be_repaired = FALSE
	/// Jak długo trwa przesłuchanie przypiętego
	var/tortury_postep = 0

/obj/structure/destructible/clockwork/zebatka_kompas/Initialize(mapload)
	. = ..()
	if(GLOB.zebatka)
		GLOB.zebatka.kompas = src
	START_PROCESSING(SSobj, src)

/obj/structure/destructible/clockwork/zebatka_kompas/Destroy()
	STOP_PROCESSING(SSobj, src)
	if(GLOB.zebatka?.kompas == src)
		GLOB.zebatka.kompas = null
	return ..()

/obj/structure/destructible/clockwork/zebatka_kompas/examine(mob/user)
	. = ..()
	var/datum/zebatka/Z = GLOB.zebatka
	if(!Z || !is_servant_of_ratvar(user))
		return
	. += span_brass("Postęp: [round(Z.postep())]% (moc [round(Z.postep_energii())]%, przesłuchania [round(Z.postep_tortur())]%, przedmioty [round(Z.postep_przedmiotow())]%).")
	var/przesluchani = 0
	for(var/datum/mind/M as anything in Z.torturowani)
		przesluchani += Z.torturowani[M]
	. += span_brass("Przesłuchani: [przesluchani] z [Z.tortury_wymagane]. Przedmioty: [Z.przedmioty] z [Z.przedmioty_wymagane].")
	if(Z.faza == ZEBATKA_FAZA_ABORDAZ)
		. += span_brass("Prom odleci za [DisplayTimeText(max(0, Z.abordaz_koniec - world.time))].")

/// Przypiąć można tylko pojmanego człowieka i tylko ręką sługi
/obj/structure/destructible/clockwork/zebatka_kompas/user_buckle_mob(mob/living/M, mob/user, check_loc = TRUE)
	if(!is_servant_of_ratvar(user))
		to_chat(user, span_warning("Uchwyty nie chcą się zamknąć."))
		return FALSE
	if(!ishuman(M) || is_servant_of_ratvar(M) || !M.mind)
		to_chat(user, span_brass("Kompas przyjmie tylko pojmanego członka załogi."))
		return FALSE
	. = ..()
	if(.)
		tortury_postep = 0
		M.visible_message(span_danger("Uchwyty kompasu zaciskają się na [M]!"), span_userdanger("Mosiężne uchwyty zaciskają się na tobie, a w głowie słyszysz tykanie!"))

/obj/structure/destructible/clockwork/zebatka_kompas/user_unbuckle_mob(mob/living/buckled_mob, mob/user)
	if(user == buckled_mob && !is_servant_of_ratvar(user))
		to_chat(user, span_warning("Szarpiesz się w uchwytach, ale nie puszczają."))
		return
	return ..()

/obj/structure/destructible/clockwork/zebatka_kompas/process(delta_time)
	var/datum/zebatka/Z = GLOB.zebatka
	if(!Z || !length(buckled_mobs))
		return
	var/mob/living/carbon/human/H = buckled_mobs[1]
	if(!istype(H) || H.stat == DEAD)
		return
	if(Z.torturowani[H.mind])
		return
	tortury_postep += delta_time SECONDS
	H.adjustBruteLoss(0.5 * delta_time)
	H.adjustStaminaLoss(3 * delta_time)
	if(DT_PROB(15, delta_time))
		to_chat(H, span_userdanger(pick("Zębatki wgryzają się w twoje myśli.", "Tykanie zagłusza wszystko inne.", "Coś przegląda twoje wspomnienia, kartka po kartce.")))
		playsound(src, 'sound/machines/clockcult/steam_whoosh.ogg', 30, TRUE)
	if(tortury_postep < ZEBATKA_CZAS_TORTUR)
		return
	if(Z.dodaj_torturowanego(H))
		hierophant_message("Kompas przesłuchał [H.real_name]. Postęp: [round(Z.postep())]%.", null, "<span class='brass'>", use_sanitisation = FALSE)
		visible_message(span_brass("Strzałka kompasu drga i obraca się o kilka stopni."))

/// Sługa przy kompasie: wasal z przesłuchanego albo stan kompasu
/obj/structure/destructible/clockwork/zebatka_kompas/attack_hand(mob/living/user)
	if(!is_servant_of_ratvar(user) || user.mind?.has_antag_datum(/datum/antagonist/servant_of_ratvar/wasal))
		return ..()
	var/datum/zebatka/Z = GLOB.zebatka
	var/mob/living/carbon/human/H = length(buckled_mobs) ? buckled_mobs[1] : null
	if(Z && istype(H) && Z.torturowani[H.mind] && zebatka_mozna_zwasalizowac(H))
		if(tgui_alert(user, "Zwasalizować [H.real_name]? Więź zniknie, gdy prom odczepi się od okrętu.", name, list("Zwasalizuj", "Anuluj")) != "Zwasalizuj")
			return TRUE
		if(QDELETED(H) || H.buckled != src || !user.Adjacent(src))
			return TRUE
		zebatka_zwasalizuj(H)
		return TRUE
	var/list/opis = examine(user)
	to_chat(user, jointext(opis, "\n"))
	return TRUE

/obj/structure/destructible/clockwork/zebatka_kompas/attackby(obj/item/I, mob/living/user, params)
	if(is_servant_of_ratvar(user) && is_type_in_typecache(I, GLOB.zebatka_wazne_przedmioty))
		zebatka_przyjmij(I, user)
		return TRUE
	return ..()

/// Ważny przedmiot znika w kompasie
/obj/structure/destructible/clockwork/zebatka_kompas/proc/zebatka_przyjmij(obj/item/I, mob/living/user)
	var/datum/zebatka/Z = GLOB.zebatka
	if(!Z || Z.faza > ZEBATKA_FAZA_ABORDAZ)
		to_chat(user, span_brass("Kompas już nie potrzebuje przedmiotów."))
		return
	if(Z.przedmioty >= Z.przedmioty_wymagane)
		to_chat(user, span_brass("Kompas ma już komplet przedmiotów."))
		return
	if(!user.temporarilyRemoveItemFromInventory(I))
		return
	visible_message(span_brass("[src] wciąga [I] między zębatki i miażdży."))
	playsound(src, 'sound/magic/clockwork/fellowship_armory.ogg', 50, TRUE)
	log_game("[key_name(user)] fed [I] ([I.type]) to the clockcult compass")
	qdel(I)
	Z.dodaj_przedmiot()
	hierophant_message("Kompas przyjął ważny przedmiot ([Z.przedmioty] z [Z.przedmioty_wymagane]). Płyty sług czują nowe zębatki. Postęp: [round(Z.postep())]%.", null, "<span class='brass'>", use_sanitisation = FALSE)

// ==================== Wasale ====================

/datum/antagonist/servant_of_ratvar/wasal
	name = "Wasal Zębatki"
	roundend_category = "wasale Zębatki"

/datum/antagonist/servant_of_ratvar/wasal/greet()
	if(!owner.current)
		return
	owner.current.playsound_local(get_turf(owner.current), 'sound/ambience/antag/clockcultalr.ogg', 60, FALSE, pressure_affected = FALSE)
	to_chat(owner.current, "<span class='heavy_brass'><font size='5'>Tykanie wypełnia ci głowę. Służysz teraz Zębatce!</font></span>")
	to_chat(owner.current, span_brass("Jesteś wasalem: pomagaj sługom na okręcie i nie zdradzaj ich. Więź zniknie, gdy prom odczepi się od okrętu albo gdy ktoś napoi cię wodą święconą."))

/// Czy kogoś da się zwasalizować (mindshield chroni). W trybie Zębatki tylko w czasie abordażu: więź zrywa dopiero
/// odczepienie promu, odlot albo start obrony, więc wasal zrobiony w innej fazie zostałby nim na zawsze
/proc/zebatka_mozna_zwasalizowac(mob/living/M)
	if(GLOB.zebatka && GLOB.zebatka.faza != ZEBATKA_FAZA_ABORDAZ)
		return FALSE
	return is_convertable_to_clockcult(M) && !HAS_TRAIT(M, TRAIT_MINDSHIELD)

/// Tymczasowa konwersja na wasala
/proc/zebatka_zwasalizuj(mob/living/M)
	if(!zebatka_mozna_zwasalizowac(M))
		return FALSE
	var/datum/antagonist/servant_of_ratvar/wasal/W = add_servant_of_ratvar(M, silent = TRUE, servant_type = /datum/antagonist/servant_of_ratvar/wasal, team = GLOB.zebatka?.team)
	if(!W)
		return FALSE
	hierophant_message("<b>[M]</b> zostaje wasalem Zębatki.", span = "<span class='sevtug'>", use_sanitisation = FALSE)
	log_game("[key_name(M)] became a clockcult vassal")
	return W

/// Znak uległości w trybie Zębatki daje wasala zamiast sługi
/obj/structure/destructible/clockwork/sigil/submission/apply_effects(mob/living/M)
	if(!GLOB.zebatka)
		return ..()
	. = ..()
	var/datum/antagonist/servant_of_ratvar/S = M.mind?.has_antag_datum(/datum/antagonist/servant_of_ratvar)
	if(!S || istype(S, /datum/antagonist/servant_of_ratvar/wasal))
		return
	S.silent = TRUE
	S.on_removal()
	zebatka_zwasalizuj(M)

/// Powitanie sługi w trybie Zębatki (bez Arki na Reebe i nawracania)
/datum/antagonist/servant_of_ratvar/greet()
	if(!GLOB.zebatka)
		return ..()
	if(!owner.current)
		return
	owner.current.playsound_local(get_turf(owner.current), 'sound/ambience/antag/clockcultalr.ogg', 60, FALSE, pressure_affected = FALSE)
	to_chat(owner.current, "<span class='heavy_brass'><font size='7'>Jesteś sługą Ratvara!</font></span>")
	to_chat(owner.current, span_brass("Mechaniczną płytą przywołujesz inkantacje. Zębatki integracyjne wbite w APC okrętu dają kultowi moc i odblokowują kolejne pisma."))
	to_chat(owner.current, span_brass("Kompas na promie wskaże układ na Arkę: karmi go moc, przesłuchania pojmanych i ważne przedmioty z okrętu. Znak uległości i kompas robią z załogi wasali, ale tylko na czas abordażu."))
	owner.current.client?.tgui_panel?.give_antagonist_popup("Sługa Rat'vara",
		"Przyczep prom do okrętu.\n\
		Wbijaj zębatki w APC i porywaj załogę na kompas.\n\
		Obroń Arkę przez 30 minut!")
