// AQUILA - obroże więzienne (plan Żandarmerii, cz. 2: A25 i C05).
// Antymagiczna: Yogstation code/modules/clothing/neck/_neck.dm (anti_magic_collar).
// Wstrząsowa i wybuchowa: Yogstation Classic code/modules/clothing/head/misc.dm (bombCollar, collarDetonator), Desert Rose (shockcollar).
// Sprite'y: przemalowana obroża dla zwierzaka z naszego repo (icons/obj/clothing/neck.dmi, icons/mob/neck.dmi, stan petcollar).
// Sterowanie: sekcja „Obroże” w konsoli zarządzania więźniami (prisoner_management_ui.dm) i pilot, oba z tym samym komponentem TSX (AqCollarRemote.tsx).

#define AQ_COLLAR_TRAIT "aq_prisoner_collar"
#define AQ_COLLAR_CUT_TIME (30 SECONDS)
#define AQ_COLLAR_SHOCK_COOLDOWN (10 SECONDS)
#define AQ_COLLAR_SHOCK_STUN (5 SECONDS)
#define AQ_COLLAR_SHOCK_SLOW (10 SECONDS)
#define AQ_COLLAR_DETONATION_DELAY (3 SECONDS)

/// Wszystkie obroże więzienne (konsola zarządzania więźniami i piloty)
GLOBAL_LIST_EMPTY(aq_prisoner_collars)

/obj/item/clothing/neck/aq_prisoner_collar
	name = "obroża więzienna"
	desc = "Obroża z zamkiem, którą zakłada się więźniom. Po założeniu zatrzaskuje się. Zdjąć ją można po odblokowaniu z konsoli zarządzania więźniami albo przecinając ją przecinakiem (30 s)."
	icon = 'aquila/icons/obj/clothing/prisoner_collars.dmi'
	worn_icon = 'aquila/icons/mob/clothing/prisoner_collars.dmi'
	icon_state = "shockcollar"
	w_class = WEIGHT_CLASS_SMALL
	/// Rodzaj do okna: antimagic, shock, explosive
	var/collar_kind = "antimagic"
	/// Kto ją nosi (na szyi)
	var/mob/living/carbon/wearer
	/// Zatrzaśnięta: nie da się jej zdjąć ani zerwać
	var/locked = FALSE
	/// Imię noszącego z chwili zatrzaśnięcia
	var/inmate_name
	/// Numer pilota, który ją steruje (0: żaden)
	var/remote_id = 0

/obj/item/clothing/neck/aq_prisoner_collar/Initialize(mapload)
	. = ..()
	GLOB.aq_prisoner_collars += src

/obj/item/clothing/neck/aq_prisoner_collar/Destroy()
	GLOB.aq_prisoner_collars -= src
	if(wearer)
		release_wearer()
	return ..()

/obj/item/clothing/neck/aq_prisoner_collar/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Zamek: [locked ? "zatrzaśnięty" : "otwarty"].</span>"
	if(remote_id)
		. += "<span class='notice'>Sparowana z pilotem nr [remote_id].</span>"

/obj/item/clothing/neck/aq_prisoner_collar/equipped(mob/user, slot)
	. = ..()
	if(slot != ITEM_SLOT_NECK || !iscarbon(user))
		if(wearer)
			release_wearer()
		return
	wearer = user
	RegisterSignal(wearer, COMSIG_ATOM_TOOL_ACT(TOOL_WIRECUTTER), PROC_REF(on_wearer_wirecutter))
	on_worn()
	set_locked(TRUE)

/obj/item/clothing/neck/aq_prisoner_collar/dropped(mob/user)
	. = ..()
	if(wearer)
		release_wearer()

/// Zdjęta z szyi: sprząta sygnały i zamek
/obj/item/clothing/neck/aq_prisoner_collar/proc/release_wearer()
	UnregisterSignal(wearer, COMSIG_ATOM_TOOL_ACT(TOOL_WIRECUTTER))
	on_removed()
	wearer = null
	set_locked(FALSE)

/// Podtypy: założona na szyję
/obj/item/clothing/neck/aq_prisoner_collar/proc/on_worn()
	return

/// Podtypy: zdjęta z szyi (wearer jeszcze ustawiony)
/obj/item/clothing/neck/aq_prisoner_collar/proc/on_removed()
	return

/obj/item/clothing/neck/aq_prisoner_collar/proc/set_locked(new_locked)
	if(new_locked && !wearer)
		return FALSE
	locked = new_locked
	if(locked)
		ADD_TRAIT(src, TRAIT_NODROP, AQ_COLLAR_TRAIT)
		inmate_name = wearer.real_name
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	else
		REMOVE_TRAIT(src, TRAIT_NODROP, AQ_COLLAR_TRAIT)
	return TRUE

// Przecięcie: przecinakiem w głowę noszącego (on sam też może), 30 s
/obj/item/clothing/neck/aq_prisoner_collar/proc/on_wearer_wirecutter(datum/source, mob/living/user, obj/item/tool)
	SIGNAL_HANDLER
	if(user.zone_selected != BODY_ZONE_HEAD || user.combat_mode)
		return
	INVOKE_ASYNC(src, PROC_REF(try_cut), user, tool)
	return COMPONENT_BLOCK_TOOL_ATTACK

/obj/item/clothing/neck/aq_prisoner_collar/proc/try_cut(mob/living/user, obj/item/tool)
	var/mob/living/carbon/victim = wearer
	if(!victim)
		return
	user.visible_message("<span class='warning'>[user] zaczyna przecinać [name] na szyi [victim == user ? "własnej" : victim]!</span>", \
		"<span class='notice'>Zaczynasz przecinać [name]...</span>")
	if(!tool.use_tool(victim, user, AQ_COLLAR_CUT_TIME, volume = 50))
		return
	if(QDELETED(src) || wearer != victim)
		return
	user.visible_message("<span class='warning'>[user] przecina [name]!</span>", "<span class='notice'>Przecinasz [name].</span>")
	log_combat(user, victim, "cut off a prisoner collar ([name]) from")
	qdel(src)

// Parowanie z pilotem: uderz obrożę pilotem
/obj/item/clothing/neck/aq_prisoner_collar/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/aq_collar_remote))
		var/obj/item/aq_collar_remote/remote = I
		remote_id = remote.remote_id
		to_chat(user, "<span class='notice'>Parujesz [name] z pilotem nr [remote_id].</span>")
		playsound(src, 'sound/machines/twobeep.ogg', 30, TRUE)
		return TRUE
	return ..()

/// Gdzie jest noszący (do okna)
/obj/item/clothing/neck/aq_prisoner_collar/proc/location_text()
	var/turf/collar_turf = get_turf(src)
	if(!collar_turf)
		return "Nieznane"
	var/area/collar_area = get_area(collar_turf)
	return "[collar_area?.name || "Nieznane"] ([collar_turf.x], [collar_turf.y])"

/obj/item/clothing/neck/aq_prisoner_collar/proc/collar_ui_data()
	return list(
		"ref" = REF(src),
		"name" = name,
		"kind" = collar_kind,
		"wearer" = wearer ? (inmate_name || wearer.real_name) : null,
		"location" = location_text(),
		"locked" = locked,
		"shock_ready" = FALSE,
		"detonating" = FALSE,
	)

/// Akcja z konsoli albo pilota. Zwraca TRUE, gdy coś się zmieniło
/obj/item/clothing/neck/aq_prisoner_collar/proc/remote_act(action, mob/user)
	switch(action)
		if("collar_lock")
			if(!wearer)
				to_chat(user, "<span class='warning'>Nikt nie nosi tej obroży.</span>")
				return FALSE
			set_locked(!locked)
			log_game("[key_name(user)] [locked ? "locked" : "unlocked"] the prisoner collar ([name]) of [key_name(wearer)]")
			return TRUE
	return FALSE

// ---------------------------------------------------------------- antymagiczna (A25)

/obj/item/clothing/neck/aq_prisoner_collar/antimagic
	name = "obroża antymagiczna"
	desc = "Obroża więzienna, która tłumi moce noszącego: zaklęcia oraz moce kultu krwi, wampirów i istot ciemności. Nie chroni przed cudzą magią. Zdjąć ją można po odblokowaniu z konsoli zarządzania więźniami albo przecinając ją przecinakiem (30 s)."
	icon_state = "antimagiccollar"
	collar_kind = "antimagic"

/obj/item/clothing/neck/aq_prisoner_collar/antimagic/on_worn()
	RegisterSignal(wearer, COMSIG_MOB_RECEIVE_MAGIC, PROC_REF(on_receive_magic))
	RegisterSignal(wearer, COMSIG_MOB_BEFORE_SPELL_CAST, PROC_REF(on_before_spell))

/obj/item/clothing/neck/aq_prisoner_collar/antimagic/on_removed()
	UnregisterSignal(wearer, list(COMSIG_MOB_RECEIVE_MAGIC, COMSIG_MOB_BEFORE_SPELL_CAST))

/// Stare zaklęcia: blokuje tylko rzucanie (self), nie ochronę przed magią
/obj/item/clothing/neck/aq_prisoner_collar/antimagic/proc/on_receive_magic(mob/source, mob/user, magic, holy, major, self, list/protection_sources)
	SIGNAL_HANDLER
	if(!self || !magic)
		return NONE
	protection_sources += src
	return COMPONENT_BLOCK_MAGIC

/// Nowe zaklęcia (/datum/action/cooldown/spell): czarodziej, heretyk, istoty ciemności, kult krwi
/obj/item/clothing/neck/aq_prisoner_collar/antimagic/proc/on_before_spell(mob/source, datum/action/spell, atom/cast_on)
	SIGNAL_HANDLER
	to_chat(source, "<span class='warning'>[src] tłumi twoją moc!</span>")
	return SPELL_CANCEL_CAST

/// Obroża antymagiczna na szyi (do blokady mocy, które nie są zaklęciami)
/mob/proc/aq_antimagic_collar()
	var/obj/item/clothing/neck/aq_prisoner_collar/antimagic/collar = get_item_by_slot(ITEM_SLOT_NECK)
	return istype(collar) ? collar : null

// Kult krwi: runy, talizmany, tatuaże, rytuały i zaklęcia kultu sprawdzają occult_muted() (jak przy wodzie święconej)
/mob/occult_muted()
	if(aq_antimagic_collar())
		return TRUE
	return ..()

// Zaklęcie krwi trzymane w dłoni (np. ogłuszenie) działa przez afterattack, a nie przez akcję kultu z occult_muted()
/obj/item/melee/blood_magic/pre_attack(atom/target, mob/living/user, params)
	if(iscultist(user) && user.aq_antimagic_collar())
		to_chat(user, "<span class='warning'>Obroża tłumi magię krwi!</span>")
		return FALSE
	return ..()

// Wampir: wszystkie moce idą przez can_use()
/datum/action/vampire/can_use()
	if(owner?.aq_antimagic_collar())
		to_chat(owner, "<span class='warning'>Obroża tłumi twoje moce!</span>")
		return FALSE
	return ..()

// Istoty ciemności: zdolności to /datum/action/cooldown/spell, więc blokuje je COMSIG_MOB_BEFORE_SPELL_CAST

// ---------------------------------------------------------------- wstrząsowa (C05)

/obj/item/clothing/neck/aq_prisoner_collar/shock
	name = "obroża wstrząsowa"
	desc = "Obroża więzienna z elektrodami. Z konsoli zarządzania więźniami albo pilota można porazić noszącego: przewraca go na 5 s i spowalnia. Zdjąć ją można po odblokowaniu z konsoli albo przecinając ją przecinakiem (30 s)."
	icon_state = "shockcollar"
	collar_kind = "shock"
	COOLDOWN_DECLARE(shock_cooldown)

/obj/item/clothing/neck/aq_prisoner_collar/shock/collar_ui_data()
	. = ..()
	.["shock_ready"] = COOLDOWN_FINISHED(src, shock_cooldown)

/obj/item/clothing/neck/aq_prisoner_collar/shock/remote_act(action, mob/user)
	if(action == "collar_shock")
		return shock(user)
	return ..()

/// Porażenie noszącego. Zwraca TRUE, gdy poraziło
/obj/item/clothing/neck/aq_prisoner_collar/shock/proc/shock(mob/user)
	if(!wearer)
		to_chat(user, "<span class='warning'>Nikt nie nosi tej obroży.</span>")
		return FALSE
	if(!COOLDOWN_FINISHED(src, shock_cooldown))
		to_chat(user, "<span class='warning'>Obroża jeszcze się ładuje.</span>")
		return FALSE
	COOLDOWN_START(src, shock_cooldown, AQ_COLLAR_SHOCK_COOLDOWN)
	var/mob/living/carbon/victim = wearer
	victim.visible_message("<span class='danger'>Obroża na szyi [victim] trzaska iskrami!</span>", \
		"<span class='userdanger'>Obroża razi cię prądem!</span>")
	playsound(victim, 'sound/machines/defib_zap.ogg', 50, TRUE)
	do_sparks(3, TRUE, victim)
	victim.Paralyze(AQ_COLLAR_SHOCK_STUN)
	victim.Jitter(10)
	victim.apply_status_effect(/datum/status_effect/aq_collar_shock_slow)
	log_combat(user, victim, "shocked with a prisoner collar")
	return TRUE

/// Spowolnienie po porażeniu obrożą
/datum/status_effect/aq_collar_shock_slow
	id = "aq_collar_shock_slow"
	status_type = STATUS_EFFECT_REFRESH
	duration = AQ_COLLAR_SHOCK_SLOW
	alert_type = null

/datum/status_effect/aq_collar_shock_slow/on_apply()
	owner.add_movespeed_modifier(id, update = TRUE, priority = 100, multiplicative_slowdown = 1.5, override = TRUE)
	return TRUE

/datum/status_effect/aq_collar_shock_slow/on_remove()
	owner.remove_movespeed_modifier(id)

// ---------------------------------------------------------------- wybuchowa (C05)

/obj/item/clothing/neck/aq_prisoner_collar/explosive
	name = "obroża wybuchowa"
	desc = "Obroża więzienna z ładunkiem. Zatrzaśniętą można zdetonować z konsoli zarządzania więźniami albo pilota (wymaga dostępu do zbrojowni): po 3 s pisku ładunek rozrywa głowę noszącego. Zdjąć ją można po odblokowaniu z konsoli albo przecinając ją przecinakiem (30 s)."
	icon_state = "bombcollar"
	collar_kind = "explosive"
	/// Timer odliczania detonacji
	var/detonation_timer

/obj/item/clothing/neck/aq_prisoner_collar/explosive/Destroy()
	if(detonation_timer)
		deltimer(detonation_timer)
		detonation_timer = null
	return ..()

/obj/item/clothing/neck/aq_prisoner_collar/explosive/collar_ui_data()
	. = ..()
	.["detonating"] = !!detonation_timer

/obj/item/clothing/neck/aq_prisoner_collar/explosive/remote_act(action, mob/user)
	if(action == "collar_detonate")
		if(!(ACCESS_ARMORY in aq_user_access(user)))
			to_chat(user, "<span class='warning'>Detonacja wymaga dostępu do zbrojowni.</span>")
			return FALSE
		var/mob/living/confirmed_wearer = wearer
		if(tgui_alert(user, "Zdetonować obrożę na szyi: [inmate_name || wearer || "nikt"]? Noszący zginie.", "Detonacja obroży", list("Detonuj", "Anuluj")) != "Detonuj")
			return FALSE
		if(QDELETED(src) || wearer != confirmed_wearer || !(ACCESS_ARMORY in aq_user_access(user))) // okno mogło wisieć długo, a obrożę ktoś przełożył
			return FALSE
		return start_detonation(user)
	return ..()

/// Zaczyna odliczanie. Niezatrzaśnięta albo niezałożona nic nie robi
/obj/item/clothing/neck/aq_prisoner_collar/explosive/proc/start_detonation(mob/user)
	if(!wearer || !locked)
		to_chat(user, "<span class='warning'>Obroża nie jest zatrzaśnięta na niczyjej szyi. Detonacja zablokowana.</span>")
		return FALSE
	if(detonation_timer)
		return FALSE
	message_admins("[ADMIN_LOOKUPFLW(user)] zdetonował obrożę wybuchową na [ADMIN_LOOKUPFLW(wearer)] [ADMIN_VERBOSEJMP(wearer)].")
	log_admin("[key_name(user)] detonated an explosive prisoner collar on [key_name(wearer)] at [AREACOORD(wearer)].")
	log_combat(user, wearer, "detonated an explosive prisoner collar on")
	wearer.visible_message("<span class='danger'>Obroża na szyi [wearer] zaczyna przeraźliwie piszczeć!</span>", \
		"<span class='userdanger'>Twoja obroża zaczyna piszczeć!</span>")
	playsound(src, 'sound/items/timer.ogg', 50, FALSE)
	detonation_timer = addtimer(CALLBACK(src, PROC_REF(detonate)), AQ_COLLAR_DETONATION_DELAY, TIMER_STOPPABLE)
	return TRUE

/// Zdjęta w trakcie odliczania (po odblokowaniu): odliczanie przepada, nie przechodzi na kolejnego noszącego
/obj/item/clothing/neck/aq_prisoner_collar/explosive/on_removed()
	if(detonation_timer)
		deltimer(detonation_timer)
		detonation_timer = null
	return ..()

/// Koniec odliczania: obrażenia głowy, bez wybuchu terenu
/obj/item/clothing/neck/aq_prisoner_collar/explosive/proc/detonate()
	if(detonation_timer)
		deltimer(detonation_timer)
		detonation_timer = null
	var/mob/living/carbon/victim = wearer
	if(!victim || !locked)
		visible_message("<span class='notice'>[src] milknie.</span>")
		return FALSE
	victim.visible_message("<span class='danger'>Obroża na szyi [victim] wybucha!</span>", "<span class='userdanger'>Obroża wybucha!</span>")
	playsound(victim, 'sound/effects/explosion1.ogg', 50, TRUE)
	new /obj/effect/temp_visual/explosion/fast(get_turf(victim))
	victim.apply_damage(200, BRUTE, BODY_ZONE_HEAD, forced = TRUE)
	victim.apply_damage(200, BURN, BODY_ZONE_HEAD, forced = TRUE)
	// Limit obrażeń głowy i odporne gatunki (golemy) przeżyłyby same obrażenia: ładunek urywa głowę
	var/obj/item/bodypart/head = victim.get_bodypart(BODY_ZONE_HEAD)
	head?.dismember()
	if(victim.stat != DEAD)
		victim.death()
	log_combat(victim, victim, "was killed by an explosive prisoner collar")
	qdel(src)
	return TRUE

// ---------------------------------------------------------------- wspólne dla konsoli i pilota

/// Dopisuje dane obroży do danych okna. collars: lista obroży, które widzi źródło
/proc/aq_prisoner_collars_ui_data(list/data, list/collars, mob/user)
	var/list/collar_data = list()
	for(var/obj/item/clothing/neck/aq_prisoner_collar/collar as anything in collars)
		collar_data += list(collar.collar_ui_data())
	data["collars"] = collar_data
	data["can_detonate"] = (ACCESS_ARMORY in aq_user_access(user))
	return data

/// Akcja okna obroży. Zwraca TRUE, gdy obsłużona
/proc/aq_prisoner_collars_ui_act(action, list/params, mob/user, list/collars)
	if(!(action in list("collar_lock", "collar_shock", "collar_detonate")))
		return FALSE
	var/obj/item/clothing/neck/aq_prisoner_collar/collar = locate(params["ref"]) in collars
	if(!collar)
		return FALSE
	collar.remote_act(action, user)
	return TRUE

// ---------------------------------------------------------------- pilot

/// Kolejny numer pilota obroży
GLOBAL_VAR_INIT(aq_collar_remote_next_id, 100)

/obj/item/aq_collar_remote
	name = "pilot obroży więziennych"
	desc = "Pilot do obroży więziennych. Uderz nim obrożę, żeby ją sparować. Steruje tylko sparowanymi obrożami i wymaga dostępu do aresztu (detonacja: do zbrojowni)."
	icon = 'icons/obj/device.dmi'
	icon_state = "gangtool-red"
	w_class = WEIGHT_CLASS_SMALL
	/// Numer, po którym obroże rozpoznają pilota
	var/remote_id

/obj/item/aq_collar_remote/Initialize(mapload)
	. = ..()
	remote_id = GLOB.aq_collar_remote_next_id++ // unikalny: obroża sparowana z jednym pilotem nie słucha drugiego

/obj/item/aq_collar_remote/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Numer pilota: [remote_id].</span>"

/obj/item/aq_collar_remote/attack_self(mob/user)
	ui_interact(user)

/obj/item/aq_collar_remote/proc/linked_collars()
	. = list()
	for(var/obj/item/clothing/neck/aq_prisoner_collar/collar as anything in GLOB.aq_prisoner_collars)
		if(collar.remote_id == remote_id)
			. += collar

/obj/item/aq_collar_remote/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AqCollarRemote", name)
		ui.set_autoupdate(TRUE)
		ui.open()

/obj/item/aq_collar_remote/ui_data(mob/user)
	return aq_prisoner_collars_ui_data(list(), linked_collars(), user)

/obj/item/aq_collar_remote/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(!(ACCESS_BRIG in aq_user_access(usr)))
		to_chat(usr, "<span class='warning'>Pilot wymaga dostępu do aresztu.</span>")
		return
	return aq_prisoner_collars_ui_act(action, params, usr, linked_collars())

// ---------------------------------------------------------------- konsola zarządzania więźniami

/// Obroże widoczne z konsoli (ten sam poziom co konsola, jak implanty)
/obj/machinery/computer/prisoner/management/proc/aq_visible_collars()
	. = list()
	var/our_z = get_virtual_z_level()
	for(var/obj/item/clothing/neck/aq_prisoner_collar/collar as anything in GLOB.aq_prisoner_collars)
		var/turf/collar_turf = get_turf(collar)
		if(!collar_turf || collar_turf.get_virtual_z_level() != our_z)
			continue
		. += collar

/obj/machinery/computer/prisoner/management/ui_data(mob/user)
	. = ..()
	if(!screen)
		return
	aq_prisoner_collars_ui_data(., aq_visible_collars(), user)

/obj/machinery/computer/prisoner/management/ui_act(action, list/params)
	. = ..()
	if(. || !screen)
		return
	return aq_prisoner_collars_ui_act(action, params, usr, aq_visible_collars())

// ---------------------------------------------------------------- skąd się biorą

// SecTech: 3 antymagiczne (jak w Yogu)
/obj/machinery/vending/security/Initialize(mapload)
	products[/obj/item/clothing/neck/aq_prisoner_collar/antimagic] = 3
	return ..()

// Szafka Naczelnika: 2 wstrząsowe i pilot
/obj/structure/closet/secure_closet/warden/PopulateContents()
	. = ..()
	new /obj/item/clothing/neck/aq_prisoner_collar/shock(src)
	new /obj/item/clothing/neck/aq_prisoner_collar/shock(src)
	new /obj/item/aq_collar_remote(src)

// Wybuchowa zawsze w zbrojowni: szafka z nabojami (Atlas, Snake, Serendipity, Atlantis) albo z pancerzami (Von Neumann)
/obj/structure/closet/secure_closet/lethalshots/PopulateContents()
	. = ..()
	new /obj/item/clothing/neck/aq_prisoner_collar/explosive(src)
	new /obj/item/aq_collar_remote(src)

/obj/structure/closet/secure_closet/armory1/PopulateContents()
	. = ..()
	new /obj/item/clothing/neck/aq_prisoner_collar/explosive(src)
	new /obj/item/aq_collar_remote(src)

/datum/supply_pack/security/aq_prisoner_collars
	name = "Obroże więzienne"
	desc = "Trzy obroże wstrząsowe i pilot. Otwarcie wymaga dostępu ochrony."
	cost = 2000
	contains = list(
		/obj/item/clothing/neck/aq_prisoner_collar/shock,
		/obj/item/clothing/neck/aq_prisoner_collar/shock,
		/obj/item/clothing/neck/aq_prisoner_collar/shock,
		/obj/item/aq_collar_remote,
	)
	crate_name = "skrzynia obroży więziennych"

#undef AQ_COLLAR_TRAIT
#undef AQ_COLLAR_CUT_TIME
#undef AQ_COLLAR_SHOCK_COOLDOWN
#undef AQ_COLLAR_SHOCK_STUN
#undef AQ_COLLAR_SHOCK_SLOW
#undef AQ_COLLAR_DETONATION_DELAY
