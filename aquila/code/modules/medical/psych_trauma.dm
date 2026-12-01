// AQUILA - trauma psychiczna. Pomysł z tgstation/tgstation#54203 i tgstation/tgstation#48403 (oba odrzucone), kod własny i prostszy:
// bez nowych zaburzeń. Postać zbiera licznik traumy po reanimacji, wejściu w stan krytyczny, utracie kończyny
// i silnym porażeniu prądem. Licznik powoli spada sam, szybciej przy dobrym nastroju i po psykodynie.
// Po progu postać dostaje losowy łagodny uraz mózgu z puli „psychicznych” (lekarstwa na urazy mózgu go leczą),
// a licznik spada. Lekarz (każdy z działu medycznego i psychiatra) prowadzi rozmowę teczką terapeuty:
// obniża licznik i może wyleczyć łagodny uraz. Analizator zdrowia pokazuje poziom stresu pourazowego.

/// Licznik, przy którym postać dostaje uraz
#define AQ_PSYCH_TRAUMA_THRESHOLD 100
/// O tyle spada licznik po urazie z progu
#define AQ_PSYCH_TRAUMA_RELIEF 60
/// Przyrosty licznika
#define AQ_PSYCH_TRAUMA_REVIVE 40
#define AQ_PSYCH_TRAUMA_CRIT 15
#define AQ_PSYCH_TRAUMA_DISMEMBER 25
/// Porażenie od tylu obrażeń liczy się jako silne; przyrost to połowa obrażeń, najwyżej AQ_PSYCH_TRAUMA_SHOCK_MAX
#define AQ_PSYCH_TRAUMA_SHOCK_MIN_DAMAGE 20
#define AQ_PSYCH_TRAUMA_SHOCK_MAX 25
/// Spadek licznika na jedno Life (2 s): ok. 80 minut od progu do zera
#define AQ_PSYCH_TRAUMA_DECAY 0.04
/// Mnożnik spadku przy dobrym nastroju (poziom 7+) i przy złym (3 i niżej)
#define AQ_PSYCH_TRAUMA_GOOD_MOOD_MULT 3
#define AQ_PSYCH_TRAUMA_BAD_MOOD_MULT 0.5
/// Dodatkowy spadek na Life z psykodyną we krwi
#define AQ_PSYCH_TRAUMA_PSICODINE 0.5
/// Rozmowa terapeutyczna
#define AQ_PSYCH_THERAPY_TIME (8 SECONDS)
#define AQ_PSYCH_THERAPY_RELIEF 35
#define AQ_PSYCH_THERAPY_CURE_CHANCE 50
#define AQ_PSYCH_THERAPY_COOLDOWN (3 MINUTES)

/// Łagodne urazy mózgu, które pasują do stresu pourazowego (istniejące, bez nowych)
GLOBAL_LIST_INIT(aq_psych_trauma_pool, list(
	/datum/brain_trauma/mild/hallucinations,
	/datum/brain_trauma/mild/stuttering,
	/datum/brain_trauma/mild/nervous_cough,
	/datum/brain_trauma/mild/phobia,
))

/mob/living/carbon/human
	/// Licznik traumy psychicznej, 0 do AQ_PSYCH_TRAUMA_THRESHOLD
	var/aq_psych_trauma = 0
	/// Postać jest w stanie krytycznym (licznik rośnie raz na wejście w ten stan)
	var/aq_psych_in_crit = FALSE
	/// Od kiedy (world.time) można przeprowadzić kolejną rozmowę terapeutyczną
	var/aq_psych_next_therapy = 0

/// Dodaje traumę psychiczną; po progu daje uraz z puli. Zwraca nowy uraz, jeśli powstał.
/mob/living/carbon/human/proc/aq_add_psych_trauma(amount)
	if(amount <= 0 || stat == DEAD || !getorganslot(ORGAN_SLOT_BRAIN))
		return
	aq_psych_trauma += amount
	if(aq_psych_trauma < AQ_PSYCH_TRAUMA_THRESHOLD)
		return
	aq_psych_trauma = max(0, aq_psych_trauma - AQ_PSYCH_TRAUMA_RELIEF)
	return aq_gain_psych_brain_trauma()

/// Losowy uraz z puli, którego postać jeszcze nie ma
/mob/living/carbon/human/proc/aq_gain_psych_brain_trauma()
	var/list/possible = list()
	for(var/trauma_type in GLOB.aq_psych_trauma_pool)
		if(!has_trauma_type(trauma_type))
			possible += trauma_type
	if(!length(possible))
		return
	return gain_trauma(pick(possible), TRAUMA_RESILIENCE_BASIC)

/// Uraz, który leczy rozmowa: tylko łagodny uraz z puli stresu pourazowego (urazy od obrażeń mózgu leczy się po staremu)
/mob/living/carbon/human/proc/aq_psych_curable_trauma()
	for(var/datum/brain_trauma/trauma as anything in get_traumas())
		if((trauma.type in GLOB.aq_psych_trauma_pool) && trauma.resilience <= TRAUMA_RESILIENCE_BASIC)
			return trauma

/mob/living/carbon/human/proc/aq_reduce_psych_trauma(amount)
	aq_psych_trauma = max(0, aq_psych_trauma - amount)

/// Spadek licznika w Life: wolny, szybszy przy dobrym nastroju i po psykodynie
/mob/living/carbon/human/proc/aq_psych_trauma_decay()
	if(!aq_psych_trauma)
		return
	var/decay = AQ_PSYCH_TRAUMA_DECAY
	var/datum/component/mood/mood = GetComponent(/datum/component/mood)
	if(mood)
		if(mood.mood_level >= 7)
			decay *= AQ_PSYCH_TRAUMA_GOOD_MOOD_MULT
		else if(mood.mood_level <= 3)
			decay *= AQ_PSYCH_TRAUMA_BAD_MOOD_MULT
	if(reagents?.has_reagent(/datum/reagent/medicine/psicodine))
		decay += AQ_PSYCH_TRAUMA_PSICODINE
	aq_reduce_psych_trauma(decay)

/// Wejście w stan krytyczny podnosi licznik raz na epizod
/mob/living/carbon/human/proc/aq_psych_check_crit()
	if(stat == DEAD)
		return
	if(health > crit_threshold)
		aq_psych_in_crit = FALSE
		return
	if(aq_psych_in_crit)
		return
	aq_psych_in_crit = TRUE
	aq_add_psych_trauma(AQ_PSYCH_TRAUMA_CRIT)

/// Poziom stresu pourazowego dla analizatora zdrowia: 0 brak, 1 lekki, 2 wyraźny, 3 poważny
/mob/living/carbon/human/proc/aq_psych_trauma_level()
	switch(aq_psych_trauma)
		if(70 to INFINITY)
			return 3
		if(40 to 70)
			return 2
		if(10 to 40)
			return 1
	return 0

/// Nazwa poziomu do okna analizatora zdrowia
/mob/living/carbon/human/proc/aq_psych_trauma_desc()
	var/level = aq_psych_trauma_level()
	if(level)
		return list("Lekki stres pourazowy", "Wyraźny stres pourazowy", "Poważny stres pourazowy")[level]

/mob/living/carbon/human/Life()
	. = ..()
	if(QDELETED(src) || notransform || stat == DEAD)
		return
	aq_psych_check_crit()
	aq_psych_trauma_decay()

/mob/living/carbon/human/revive(full_heal = FALSE, admin_revive = FALSE)
	var/was_dead = stat == DEAD
	. = ..()
	if(was_dead && stat != DEAD && !admin_revive) // human/revive() w core nie zwraca wyniku
		aq_psych_in_crit = health <= crit_threshold // ożywienie w krytycznym stanie liczy się już jako reanimacja
		aq_add_psych_trauma(AQ_PSYCH_TRAUMA_REVIVE)

/mob/living/carbon/human/fully_heal(admin_revive = FALSE)
	. = ..()
	if(admin_revive)
		aq_psych_trauma = 0
		aq_psych_in_crit = FALSE

/mob/living/carbon/human/electrocute_act(shock_damage, source, siemens_coeff = 1, safety = 0, override = 0, tesla_shock = 0, illusion = 0, stun = TRUE)
	. = ..()
	if(!illusion && . >= AQ_PSYCH_TRAUMA_SHOCK_MIN_DAMAGE)
		aq_add_psych_trauma(min(AQ_PSYCH_TRAUMA_SHOCK_MAX, round(. / 2)))

/obj/item/bodypart/dismember(dam_type = BRUTE)
	var/mob/living/carbon/human/limb_owner = owner
	. = ..()
	if(. && istype(limb_owner))
		limb_owner.aq_add_psych_trauma(AQ_PSYCH_TRAUMA_DISMEMBER)

/mob/living/carbon/human/get_wound_scan_lines()
	. = ..()
	switch(aq_psych_trauma_level())
		if(1)
			. += "<span class='alert'>Wykryto lekki stres pourazowy. Zalecana rozmowa terapeutyczna z lekarzem.</span>"
		if(2)
			. += "<span class='alert'>Wykryto wyraźny stres pourazowy. Zalecana rozmowa terapeutyczna z lekarzem.</span>"
		if(3)
			. += "<span class='alert'>Wykryto poważny stres pourazowy. Zalecana rozmowa terapeutyczna z lekarzem.</span>"

// --- Rozmowa terapeutyczna ---

/// Czy postać zna się na terapii: dział medyczny i psychiatra
/mob/proc/aq_can_do_therapy()
	var/role = mind?.assigned_role
	return role && ((role in GLOB.medical_positions) || role == JOB_NAME_PSYCHIATRIST)

/obj/item/aq_therapy_folder
	name = "teczka terapeuty"
	desc = "Teczka z kwestionariuszami i notatkami do rozmów z pacjentami po ciężkich przeżyciach. Lekarz może z nią przeprowadzić rozmowę terapeutyczną: kliknij pacjenta poza trybem walki."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "folder_white"
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = FLAMMABLE
	toolspeed = 1

/obj/item/aq_therapy_folder/pre_attack(atom/A, mob/living/user, params)
	if(!ishuman(A) || A == user || user.combat_mode)
		return ..()
	INVOKE_ASYNC(src, PROC_REF(do_therapy), A, user)
	return FALSE

/// Rozmowa: do_after, potem niższy licznik i szansa na wyleczenie łagodnego urazu. Zwraca TRUE po udanej rozmowie.
/obj/item/aq_therapy_folder/proc/do_therapy(mob/living/carbon/human/patient, mob/living/user)
	if(!user.aq_can_do_therapy())
		to_chat(user, "<span class='warning'>Nie wiesz, jak poprowadzić rozmowę terapeutyczną. To zadanie dla lekarza.</span>")
		return FALSE
	if(patient.stat != CONSCIOUS)
		to_chat(user, "<span class='warning'>[patient] nie jest w stanie rozmawiać.</span>")
		return FALSE
	if(world.time < patient.aq_psych_next_therapy)
		to_chat(user, "<span class='warning'>[patient] potrzebuje chwili przerwy przed kolejną rozmową.</span>")
		return FALSE
	user.visible_message("<span class='notice'>[user] zaczyna spokojną rozmowę z [patient].</span>", "<span class='notice'>Zaczynasz rozmowę terapeutyczną z [patient].</span>")
	if(!do_after(user, AQ_PSYCH_THERAPY_TIME * toolspeed, target = patient))
		return FALSE
	if(patient.stat != CONSCIOUS)
		return FALSE
	// Drugi lekarz mógł w tym czasie skończyć rozmowę z tym samym pacjentem
	if(world.time < patient.aq_psych_next_therapy)
		to_chat(user, "<span class='warning'>[patient] właśnie skończył rozmowę z kimś innym.</span>")
		return FALSE
	patient.aq_psych_next_therapy = world.time + AQ_PSYCH_THERAPY_COOLDOWN
	patient.aq_reduce_psych_trauma(AQ_PSYCH_THERAPY_RELIEF)
	var/cured = FALSE
	var/datum/brain_trauma/trauma = patient.aq_psych_curable_trauma()
	if(trauma && prob(AQ_PSYCH_THERAPY_CURE_CHANCE))
		qdel(trauma)
		cured = TRUE
	to_chat(user, "<span class='notice'>Kończysz rozmowę z [patient].</span>")
	if(cured)
		to_chat(user, "<span class='notice'>Pacjentowi wyraźnie ulżyło.</span>")
	to_chat(patient, "<span class='notice'>Rozmowa z [user] pomaga ci uporządkować myśli.</span>")
	return TRUE

/obj/machinery/vending/medical/Initialize(mapload)
	products[/obj/item/aq_therapy_folder] = 2
	return ..()

/datum/outfit/job/gimmick/psychiatrist
	backpack_contents = list(/obj/item/choice_beacon/pet/ems = 1, /obj/item/aq_therapy_folder = 1)

#undef AQ_PSYCH_TRAUMA_THRESHOLD
#undef AQ_PSYCH_TRAUMA_RELIEF
#undef AQ_PSYCH_TRAUMA_REVIVE
#undef AQ_PSYCH_TRAUMA_CRIT
#undef AQ_PSYCH_TRAUMA_DISMEMBER
#undef AQ_PSYCH_TRAUMA_SHOCK_MIN_DAMAGE
#undef AQ_PSYCH_TRAUMA_SHOCK_MAX
#undef AQ_PSYCH_TRAUMA_DECAY
#undef AQ_PSYCH_TRAUMA_GOOD_MOOD_MULT
#undef AQ_PSYCH_TRAUMA_BAD_MOOD_MULT
#undef AQ_PSYCH_TRAUMA_PSICODINE
#undef AQ_PSYCH_THERAPY_TIME
#undef AQ_PSYCH_THERAPY_RELIEF
#undef AQ_PSYCH_THERAPY_CURE_CHANCE
#undef AQ_PSYCH_THERAPY_COOLDOWN
