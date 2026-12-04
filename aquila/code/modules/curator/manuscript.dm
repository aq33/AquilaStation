// AQUILA: manuskrypty zawodowe i zlecenie Dowództwa (port BeeStation code/modules/library/manuscript_writing.dm
// i code/modules/cargo/bounties/manuscript_bounty.dm)
// Członek załogi spisuje długopisem w pustym manuskrypcie wiedzę o swoim zawodzie (20 s, potem 15 minut przerwy).
// Kurator może spisać manuskrypt dowolnego zawodu (po rozmowie z fachowcem), antagonista też, i to szybciej.
// Dowództwo zamawia manuskrypt konkretnego zawodu: 4000 kr, za dowództwo dwa razy więcej, zlecenie wraca po 4 minutach.
// Różnice względem Bee: bez list pokrewnych zawodów (manuscript_jobs) przy każdej pracy, przerwa liczona w czasie rundy,
// puste manuskrypty dostaje kurator na start i kupuje w CuraDrobe, zamiast skrzyni z ładowni i losowych regałów.

#define BOOKWRITING_COOLDOWN_TIME (15 MINUTES)

/// Zawody, o których da się napisać manuskrypt (bez krzemowych i ról-ciekawostek)
/proc/manuscript_valid_jobs()
	var/static/list/valid_jobs
	if(length(valid_jobs)) // pusta lista przed startem SSjob nie zostaje w pamięci
		return valid_jobs
	valid_jobs = list()
	for(var/datum/job/job as anything in SSjob.occupations)
		if(!job.total_positions || !job.departments)
			continue
		if(job.title in list(JOB_NAME_AI, JOB_NAME_CYBORG))
			continue
		if(istype(job, /datum/job/gimmick) || istype(job, /datum/job/deputy))
			continue
		valid_jobs += job.title
	return valid_jobs

/obj/item/book/manuscript
	name = "pusty manuskrypt"
	desc = "Książka gotowa do spisania doświadczenia zawodowego. Potrzebny jest długopis."
	icon_state = "book4"
	unique = TRUE
	/// Czy ktoś właśnie pisze (blokada podwójnego pisania)
	var/writing = FALSE
	/// Zawód opisany w manuskrypcie (tytuł pracy)
	var/booked_job
	/// Umysł => world.time, od kiedy może znowu pisać (żeby antagonista nie robił stosu książek)
	var/static/list/writing_cooldown_list = list()

/obj/item/book/manuscript/on_read(mob/user)
	if(!booked_job)
		to_chat(user, "<span class='notice'>Ta książka czeka, aż ktoś spisze w niej swoje doświadczenie. Potrzebny jest długopis.</span>")
		return
	to_chat(user, "<span class='notice'>To manuskrypt o zawodzie: [booked_job]. Strony pokrywa ściana tekstu nieczytelnym pismem.</span>")

/obj/item/book/manuscript/examine(mob/user)
	. = ..()
	if(booked_job)
		. += "<span class='notice'>Opisany zawód: <b>[booked_job]</b>. Dowództwo płaci za takie manuskrypty w zleceniach ładowni.</span>"
	else
		. += "<span class='notice'>Użyj długopisu, żeby spisać wiedzę o swoim zawodzie. Bibliotekarz może spisać każdy zawód.</span>"

/obj/item/book/manuscript/attackby(obj/item/attacking_item, mob/user, params)
	if(!istype(attacking_item, /obj/item/pen))
		return ..()
	if(!user.is_literate())
		to_chat(user, "<span class='notice'>Gryzmolisz nieczytelnie na okładce.</span>")
		return TRUE
	if(booked_job)
		to_chat(user, "<span class='notice'>Ten manuskrypt jest już zapisany.</span>")
		return TRUE
	if(writing)
		to_chat(user, "<span class='notice'>Ktoś właśnie w nim pisze.</span>")
		return TRUE
	var/datum/mind/mind = user.mind
	if(!mind)
		return TRUE
	if(on_writing_cooldown(mind, user))
		return TRUE
	var/is_antag = length(mind.antag_datums)
	var/list/valid_jobs = manuscript_valid_jobs()
	var/writer_job
	if(is_antag || mind.assigned_role == JOB_NAME_CURATOR)
		writer_job = tgui_input_list(user, "O jakim zawodzie piszesz?", "Manuskrypt", valid_jobs)
		if(!writer_job || QDELETED(src) || !user.canUseTopic(src, BE_CLOSE))
			return TRUE
	else
		if(!(mind.assigned_role in valid_jobs))
			to_chat(user, "<span class='notice'>Wiedzy z twojego zawodu chyba nie da się opisać w książce.</span>")
			return TRUE
		writer_job = mind.assigned_role
	INVOKE_ASYNC(src, PROC_REF(bookwriting), attacking_item, user, writer_job, is_antag ? 10 SECONDS : 20 SECONDS) // antagonista pisze szybciej, mniej rzuca się w oczy
	return TRUE

/// Czy umysł jest jeszcze zmęczony pisaniem (z komunikatem)
/obj/item/book/manuscript/proc/on_writing_cooldown(datum/mind/mind, mob/user)
	var/ready_at = writing_cooldown_list[REF(mind)]
	if(!ready_at || ready_at <= world.time)
		return FALSE
	to_chat(user, "<span class='notice'>Jesteś zbyt zmęczony, żeby teraz pisać kolejne książki. Spróbuj za [round((ready_at - world.time) / (1 MINUTES), 0.5) + 0.5] min.</span>")
	return TRUE

/obj/item/book/manuscript/proc/bookwriting(obj/item/pen, mob/user, writer_job, writing_delay = 20 SECONDS)
	if(writing)
		return
	writing = TRUE
	to_chat(user, "<span class='notice'>Zaczynasz spisywać wiedzę o zawodzie: [writer_job].</span>")
	if(!pen.use_tool(src, user, writing_delay, volume = 50))
		to_chat(user, "<span class='notice'>Przestajesz pisać.</span>")
		writing = FALSE
		return
	writing = FALSE
	if(booked_job || !user.mind || on_writing_cooldown(user.mind, user))
		return
	write_job(writer_job)
	playsound(src, 'sound/items/handling/book_drop.ogg', 40, TRUE)
	to_chat(user, "<span class='notice'>Kończysz manuskrypt o zawodzie: [writer_job].</span>")
	writing_cooldown_list[REF(user.mind)] = world.time + BOOKWRITING_COOLDOWN_TIME
	log_game("[key_name(user)] wrote a manuscript of [writer_job] at [AREACOORD(src)]")

/// Zapisuje zawód w manuskrypcie (nazwa, opis i naklejka z ikoną zawodu)
/obj/item/book/manuscript/proc/write_job(job_title)
	booked_job = job_title
	name = "manuskrypt: [booked_job]"
	title = name
	desc = "Książka z wiedzą fachową zawodu: [booked_job]."
	// ikona zawodu jak naklejka, żeby łatwo rozpoznać manuskrypt
	add_overlay(image(icon = 'icons/mob/hud.dmi', icon_state = "hud[get_hud_by_jobname(booked_job)]", pixel_x = 12, pixel_y = -8))

/// Zlecenie Dowództwa na manuskrypt wybranego zawodu, powtarzalne co 4 minuty
/datum/bounty/manuscript
	reward = 4000
	/// Czy wysłano manuskrypt
	var/shipped = FALSE
	/// Zamawiany zawód (tytuł pracy)
	var/bounty_job
	/// Ile razy wykonano
	var/repeated = 0
	/// Ile kredytów już wypłacono
	var/total_claimed = 0

/datum/bounty/manuscript/New()
	..()
	assign_bounty_job()

/datum/bounty/manuscript/proc/assign_bounty_job(force = FALSE)
	if(!bounty_job || force)
		var/list/candidates = manuscript_valid_jobs() - bounty_job
		if(!length(candidates))
			name = null // try_add_bounty() odrzuci zlecenie bez nazwy
			return
		bounty_job = pick(candidates)
	var/datum/job/job = SSjob.GetJob(bounty_job)
	var/mult = 1
	if(job?.departments & DEPARTMENT_BITFLAG_CARGO)
		mult = 0.6 // za łatwe dla ładowni
	if(job?.departments & DEPARTMENT_BITFLAG_COMMAND)
		mult += 1
	if(bounty_job == JOB_NAME_CAPTAIN)
		mult += 0.2
	if(high_priority)
		mult *= 2 // jak mark_high_priority(): premia zostaje przy kolejnym zawodzie
	reward = round(initial(reward) * mult, 50)
	name = "Manuskrypt: [bounty_job]"
	description = "Dowództwo chce poznać wiedzę fachową zawodu [bounty_job] w postaci manuskryptu spisanego przez kogoś z doświadczeniem. Znajdź autora i wyślij manuskrypt Dowództwu."
	if(repeated)
		description += " Wykonano już [repeated] razy, łącznie za [total_claimed] kr."
	shipped = FALSE
	claimed = FALSE

/datum/bounty/manuscript/completion_string()
	return shipped ? "Wysłano" : "Nie wysłano"

/datum/bounty/manuscript/can_claim()
	return ..() && shipped

/datum/bounty/manuscript/claim()
	if(!can_claim())
		return
	..()
	repeated++
	total_claimed += reward * SSeconomy.bounty_modifier
	description = "Dowództwo dziękuje za manuskrypt. Kolejny można wysłać za 4 minuty. Wykonano już [repeated] razy, łącznie za [total_claimed] kr."
	addtimer(CALLBACK(src, PROC_REF(assign_bounty_job), TRUE), 4 MINUTES, TIMER_UNIQUE | TIMER_STOPPABLE)

/datum/bounty/manuscript/applies_to(obj/O)
	if(shipped || claimed || !istype(O, /obj/item/book/manuscript) || (O.flags_1 & HOLOGRAM_1))
		return FALSE
	var/obj/item/book/manuscript/book = O
	return book.booked_job == bounty_job

/datum/bounty/manuscript/ship(obj/O)
	if(!applies_to(O))
		return
	shipped = TRUE

/datum/bounty/manuscript/compatible_with(datum/other_bounty)
	return !istype(other_bounty, /datum/bounty/manuscript)

#undef BOOKWRITING_COOLDOWN_TIME
