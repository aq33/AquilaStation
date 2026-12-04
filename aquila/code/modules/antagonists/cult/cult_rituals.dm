// AQUILA - rytuały i moc kultu w starym kulcie krwi (rdzeń z Cult 4: Monkestation#3867, przerobiony na akcje starego kultu).
// Każdy kultysta ma 2 rytuały osobiste, kult ma 3 wspólne. Ukończony rytuał dodaje moc i losuje następny.
// Pełna moc (100%) zastępuje dawny cel „złóż X w ofierze” i odblokowuje runę Nar'Sie. Od mocy zależą też
// czerwone oczy i aureole kultystów (zamiast odsetka kultystów, który przy limicie traci sens).

#define AQUILA_CULT_POWER_MAX 100
#define AQUILA_CULT_PERSONAL_RITUALS 2
#define AQUILA_CULT_SHARED_RITUALS 3
/// Moc, od której kultystom świecą oczy
#define AQUILA_CULT_POWER_EYES 40
/// Moc, od której kultyści mają aureole
#define AQUILA_CULT_POWER_HALOS 75
/// Ilu kultystów musi stać na runie Nar'Sie
#define AQUILA_CULT_NARSIE_INVOKERS 3

GLOBAL_LIST_INIT(aquila_cult_personal_rituals, list(
	/datum/aquila_cult_ritual/sacrifice_animal,
	/datum/aquila_cult_ritual/blind_cameras,
	/datum/aquila_cult_ritual/confuse_crew,
	/datum/aquila_cult_ritual/harm_crew,
	/datum/aquila_cult_ritual/stun_crew,
	/datum/aquila_cult_ritual/convert_one,
))

GLOBAL_LIST_INIT(aquila_cult_shared_rituals, list(
	/datum/aquila_cult_ritual/reach_cap,
	/datum/aquila_cult_ritual/constructs,
	/datum/aquila_cult_ritual/blind_many_cameras,
	/datum/aquila_cult_ritual/sacrifice_head,
	/datum/aquila_cult_ritual/runes_in_areas,
	/datum/aquila_cult_ritual/sacrifice_crew,
))

/datum/aquila_cult_ritual
	var/name = "Rytuał"
	var/desc = ""
	/// Zdarzenie, które posuwa rytuał (aquila_ritual_key)
	var/key
	/// Ile razy zdarzenie musi zajść
	var/required = 1
	var/progress = 0
	/// Ile mocy kultu daje ukończenie (w procentach paska)
	var/reward = 5
	/// TRUE = liczy się tylko jedno zdarzenie na każdą rzecz (osobę, rodzaj konstruktu, pomieszczenie)
	var/unique = FALSE
	var/list/seen

/datum/aquila_cult_ritual/Destroy()
	seen = null
	return ..()

/// Posuwa rytuał. Zwraca TRUE, gdy jest ukończony.
/datum/aquila_cult_ritual/proc/advance(amount = 1, extra)
	if(unique)
		if(isnull(extra))
			return FALSE
		var/ref = isdatum(extra) ? REF(extra) : "[extra]"
		LAZYINITLIST(seen)
		if(ref in seen)
			return FALSE
		seen += ref
		amount = 1
	progress = min(progress + amount, required)
	return progress >= required

/datum/aquila_cult_ritual/proc/ui_entry()
	return list(
		"name" = name,
		"desc" = desc,
		"progress" = progress,
		"required" = required,
		"reward" = reward,
	)

// ---- rytuały osobiste ----

/datum/aquila_cult_ritual/sacrifice_animal
	name = "Ofiara ze zwierzęcia"
	desc = "Złóż w ofierze zwierzę (mysz, małpę lub inne) na runie Ofiary."
	key = "sacrifice_animal"
	reward = 3

/datum/aquila_cult_ritual/blind_cameras
	name = "Oślep kamery"
	desc = "Wyłącz 3 działające kamery zaklęciem impulsu elektromagnetycznego."
	key = "emp_camera"
	required = 3
	reward = 3

/datum/aquila_cult_ritual/confuse_crew
	name = "Zasiej zamęt"
	desc = "Ześlij halucynacje na 2 różne osoby spoza kultu."
	key = "horror"
	required = 2
	unique = TRUE
	reward = 4

/datum/aquila_cult_ritual/harm_crew
	name = "Pierwsza krew"
	desc = "Zrań bronią kultu (sztyletem, mieczem, włócznią) 3 różne osoby spoza kultu."
	key = "harm"
	required = 3
	unique = TRUE
	reward = 4

/datum/aquila_cult_ritual/stun_crew
	name = "Uciszenie"
	desc = "Ogłusz zaklęciem ogłuszenia 2 różne osoby spoza kultu."
	key = "stun"
	required = 2
	unique = TRUE
	reward = 4

/datum/aquila_cult_ritual/convert_one
	name = "Nowa dusza"
	desc = "Nawróć albo uwięź kogoś na runie Ofiary."
	key = "convert"
	reward = 5

// ---- rytuały wspólne ----

/datum/aquila_cult_ritual/reach_cap
	name = "Pełny krąg"
	desc = "Zapełnijcie kult do limitu kultystów."
	key = "cap"
	reward = 15

/datum/aquila_cult_ritual/constructs
	name = "Słudzy z kamienia"
	desc = "Stwórzcie konstrukty 3 różnych rodzajów."
	key = "construct"
	required = 3
	unique = TRUE
	reward = 15

/datum/aquila_cult_ritual/blind_many_cameras
	name = "Ślepy okręt"
	desc = "Wyłączcie 10 działających kamer zaklęciem impulsu elektromagnetycznego."
	key = "emp_camera"
	required = 10
	reward = 10

/datum/aquila_cult_ritual/sacrifice_head
	name = "Ofiara z dowództwa"
	desc = "Złóżcie w ofierze na runie Ofiary członka dowództwa."
	key = "sacrifice_head"
	reward = 25

/datum/aquila_cult_ritual/runes_in_areas
	name = "Znaki na ścianach"
	desc = "Nakreślcie runy w 6 różnych pomieszczeniach okrętu."
	key = "rune_area"
	required = 6
	unique = TRUE
	reward = 10

/datum/aquila_cult_ritual/sacrifice_crew
	name = "Krwawa danina"
	desc = "Złóżcie w ofierze na runie Ofiary 2 członków załogi."
	key = "sacrifice_human"
	required = 2
	reward = 15

// ---- drużyna i kultysta ----

/datum/team/cult
	/// Moc kultu w procentach (0-100)
	var/aquila_power = 0
	/// Wspólne rytuały kultu
	var/list/datum/aquila_cult_ritual/aquila_rituals = list()

/datum/team/cult/Destroy()
	QDEL_LIST(aquila_rituals)
	aquila_prisoners = null
	aquila_counted_souls = null
	return ..()

/datum/antagonist/cult
	/// Osobiste rytuały kultysty
	var/list/datum/aquila_cult_ritual/aquila_rituals = list()

/datum/antagonist/cult/Destroy()
	QDEL_LIST(aquila_rituals)
	return ..()

/datum/antagonist/cult/on_gain()
	. = ..()
	if(!cult_team)
		return
	var/mob/living/body = owner.current
	if(isconstruct(body))
		cult_team.aquila_ritual_key("construct", 1, body.type)
		return
	if(!isshade(body))
		while(length(aquila_rituals) < AQUILA_CULT_PERSONAL_RITUALS)
			if(!aquila_add_ritual())
				break
	cult_team.aquila_apply_power_look(body)

/// Losuje nowy rytuał osobisty, innego rodzaju niż te, które kultysta już ma (i niż właśnie ukończony)
/datum/antagonist/cult/proc/aquila_add_ritual(exclude_type)
	var/list/candidates = GLOB.aquila_cult_personal_rituals.Copy()
	for(var/datum/aquila_cult_ritual/ritual as anything in aquila_rituals)
		candidates -= ritual.type
	if(exclude_type && length(candidates) > 1)
		candidates -= exclude_type
	if(!length(candidates))
		return null
	var/ritual_type = pick(candidates)
	var/datum/aquila_cult_ritual/ritual = new ritual_type
	aquila_rituals += ritual
	return ritual

/// Cel kultu zamiast ofiary z wybranej osoby: zgromadzić pełną moc rytuałami
/datum/objective/aquila_cult_power
	name = "moc kultu"
	explanation_text = "Zgromadźcie moc rytuałami, aż pasek mocy kultu dojdzie do 100%. Rytuały widać w oknie kultu."

/datum/objective/aquila_cult_power/check_completion()
	var/datum/team/cult/cult_team = team
	return (istype(cult_team) && cult_team.aquila_power >= AQUILA_CULT_POWER_MAX) || ..()

/// AQUILA - pełne nadpisanie: cel mocy kultu zamiast ofiary z wybranej osoby (wpis w LEGACY_OVERRIDES.md)
/datum/team/cult/setup_objectives()
	var/datum/objective/aquila_cult_power/power_objective = new
	power_objective.team = src
	objectives += power_objective

	var/datum/objective/eldergod/summon_objective = new
	summon_objective.team = src
	objectives += summon_objective

	aquila_update_cap()
	while(length(aquila_rituals) < AQUILA_CULT_SHARED_RITUALS)
		if(!aquila_add_ritual())
			break

/// Losuje nowy rytuał wspólny, innego rodzaju niż obecne (i niż właśnie ukończony)
/datum/team/cult/proc/aquila_add_ritual(exclude_type)
	var/list/candidates = GLOB.aquila_cult_shared_rituals.Copy()
	for(var/datum/aquila_cult_ritual/ritual as anything in aquila_rituals)
		candidates -= ritual.type
	if(exclude_type && length(candidates) > 1)
		candidates -= exclude_type
	// Pełny kult od razu ma wykonany „Pełny krąg”, więc go nie losujemy
	if(aquila_cultist_cap && !aquila_has_free_slot())
		candidates -= /datum/aquila_cult_ritual/reach_cap
	if(!length(candidates))
		return null
	var/ritual_type = pick(candidates)
	var/datum/aquila_cult_ritual/ritual = new ritual_type
	aquila_rituals += ritual
	return ritual

/// Zdarzenie rytuału: posuwa wspólne rytuały kultu i osobiste rytuały kultysty (jeśli jest)
/datum/team/cult/proc/aquila_ritual_key(key, amount = 1, extra, mob/living/cultist)
	for(var/datum/aquila_cult_ritual/ritual as anything in aquila_rituals.Copy())
		if(ritual.key == key && ritual.advance(amount, extra))
			aquila_complete_ritual(ritual, null)
	var/datum/antagonist/cult/cultist_datum = cultist?.mind?.has_antag_datum(/datum/antagonist/cult, TRUE)
	if(cultist_datum?.cult_team == src)
		for(var/datum/aquila_cult_ritual/ritual as anything in cultist_datum.aquila_rituals.Copy())
			if(ritual.key == key && ritual.advance(amount, extra))
				aquila_complete_ritual(ritual, cultist_datum)
	aquila_update_windows()

/// Ukończony rytuał: moc dla kultu, nowy rytuał w miejsce starego
/datum/team/cult/proc/aquila_complete_ritual(datum/aquila_cult_ritual/ritual, datum/antagonist/cult/cultist_datum)
	var/ritual_name = ritual.name
	var/reward = ritual.reward
	var/ritual_type = ritual.type
	if(cultist_datum)
		cultist_datum.aquila_rituals -= ritual
		qdel(ritual)
		cultist_datum.aquila_add_ritual(ritual_type)
		message_admins("BLOODCULT: [key_name_admin(cultist_datum.owner)] kończy rytuał: [ritual_name].")
		log_game("BLOODCULT: [key_name(cultist_datum.owner)] has completed the [ritual_name] ritual.")
	else
		aquila_rituals -= ritual
		qdel(ritual)
		aquila_add_ritual(ritual_type)
		message_admins("BLOODCULT: ukończono wspólny rytuał: [ritual_name].")
		log_game("BLOODCULT: The [ritual_name] ritual has been completed.")
	var/who = cultist_datum ? "[cultist_datum.owner.name] kończy rytuał" : "Kult kończy rytuał"
	aquila_add_power(reward, "[who] „[ritual_name]”.")

/// Dodaje moc kultu, ogłasza ją kultystom i odpala oczy i aureole
/datum/team/cult/proc/aquila_add_power(amount, reason)
	var/was_full = aquila_power >= AQUILA_CULT_POWER_MAX
	aquila_power = clamp(aquila_power + amount, 0, AQUILA_CULT_POWER_MAX)
	for(var/datum/mind/member as anything in members)
		if(!member.current)
			continue
		to_chat(member.current, "<span class='cult'>[reason] Moc kultu: [aquila_power]%.</span>")
		if(!was_full && aquila_power >= AQUILA_CULT_POWER_MAX)
			var/datum/objective/eldergod/summon_objective = locate() in objectives
			SEND_SOUND(member.current, sound('sound/hallucinations/im_here1.ogg'))
			to_chat(member.current, "<span class='cultlarge'>Moc kultu jest pełna! Nakreślcie runę Nar'Sie w jednym z miejsc: [english_list(summon_objective?.summon_spots)]. Potrzeba na niej [AQUILA_CULT_NARSIE_INVOKERS] kultystów.</span>")
	check_size()

/// Odświeża okna kultu u wszystkich kultystów
/datum/team/cult/proc/aquila_update_windows()
	for(var/datum/mind/member as anything in members)
		var/datum/antagonist/cult/cultist_datum = member.has_antag_datum(/datum/antagonist/cult, TRUE)
		if(cultist_datum)
			SStgui.update_uis(cultist_datum)

/// AQUILA - pełne nadpisanie: oczy i aureole od mocy kultu, nie od odsetka kultystów (wpis w LEGACY_OVERRIDES.md)
/datum/team/cult/check_size()
	if(aquila_power >= AQUILA_CULT_POWER_EYES && !cult_risen)
		cult_risen = TRUE
		for(var/datum/mind/member as anything in members)
			if(member.current)
				SEND_SOUND(member.current, 'sound/hallucinations/i_see_you2.ogg')
				to_chat(member.current, "<span class='cultlarge'>Zasłona słabnie wraz z mocą kultu, a twoje oczy zaczynają świecić...</span>")
				addtimer(CALLBACK(src, PROC_REF(aquila_delayed_look), WEAKREF(member.current), FALSE), 20 SECONDS)
	if(aquila_power >= AQUILA_CULT_POWER_HALOS && !cult_ascendent)
		cult_ascendent = TRUE
		for(var/datum/mind/member as anything in members)
			if(member.current)
				SEND_SOUND(member.current, 'sound/hallucinations/im_here1.ogg')
				to_chat(member.current, "<span class='cultlarge'>Twój kult rośnie w siłę, a czerwone żniwa nadchodzą - nie ukryjesz już długo swojej prawdziwej natury!!</span>")
				addtimer(CALLBACK(src, PROC_REF(aquila_delayed_look), WEAKREF(member.current), TRUE), 20 SECONDS)

/// Oczy albo aureola po chwili, jeśli ciało jeszcze istnieje i dalej jest w kulcie
/datum/team/cult/proc/aquila_delayed_look(datum/weakref/body_ref, halo)
	var/mob/living/body = body_ref?.resolve()
	if(QDELETED(body) || !iscultist(body))
		return
	if(halo)
		ascend(body)
	else
		rise(body)

/// Nowy kultysta od razu dostaje oczy i aureolę, jeśli kult już je ma
/datum/team/cult/proc/aquila_apply_power_look(mob/living/body)
	if(cult_risen)
		rise(body)
	if(cult_ascendent)
		ascend(body)

/datum/team/cult/roundend_report()
	. = ..()
	var/list/extra = list("<b>Moc kultu:</b> [aquila_power]%")
	if(length(aquila_prisoners))
		extra += "<span class='header'>Więźniowie kultu:</span>"
		extra += printplayerlist(aquila_prisoners)
	var/end = findlasttext(., "</div>")
	if(end)
		. = copytext(., 1, end) + "<br>" + extra.Join("<br>") + copytext(., end)

/// Alert „Zmysł krwi” bez celu: dopóki moc nie jest pełna, pokazuje ją zamiast wezwania do przyzwania. TRUE = alert obsłużony.
/datum/team/cult/proc/aquila_bloodsense_power(atom/movable/screen/alert/bloodsense/alert)
	if(aquila_power >= AQUILA_CULT_POWER_MAX)
		return FALSE
	alert.desc = "Moc kultu: [aquila_power]%. Wykonujcie rytuały (okno kultu), by zgromadzić pełną moc i przyzwać Nar'Sie."
	if(alert.icon_state != "runed_sense0")
		animate(alert, transform = null, time = 1, loop = 0)
		alert.angle = 0
		alert.cut_overlays()
		alert.icon_state = "runed_sense0"
	return TRUE

// ---- okno kultu ----

/datum/antagonist/cult/ui_data(mob/user)
	var/list/data = ..()
	if(!cult_team)
		return data
	data["power"] = cult_team.aquila_power
	data["power_max"] = AQUILA_CULT_POWER_MAX
	data["cultists"] = cult_team.aquila_cultist_count()
	data["cultist_cap"] = cult_team.aquila_cultist_cap
	data["prisoners"] = length(cult_team.aquila_prisoners)
	var/list/personal = list()
	for(var/datum/aquila_cult_ritual/ritual as anything in aquila_rituals)
		personal += list(ritual.ui_entry())
	data["personal_rituals"] = personal
	var/list/shared = list()
	for(var/datum/aquila_cult_ritual/ritual as anything in cult_team.aquila_rituals)
		shared += list(ritual.ui_entry())
	data["shared_rituals"] = shared
	return data

// ---- runa Nar'Sie: pełna moc i 3 kultystów ----

/obj/effect/rune/narsie
	cultist_desc = "rozdziera bariery między wymiarami, przywołując Geometrę. Wymaga pełnej mocy kultu i 3 przywołujących."
	req_cultists = AQUILA_CULT_NARSIE_INVOKERS

/obj/effect/rune/narsie/invoke(list/invokers)
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	if(cult_team && cult_team.aquila_power < AQUILA_CULT_POWER_MAX)
		for(var/invoker in invokers)
			to_chat(invoker, "<span class='cultlarge'>Moc kultu jest za słaba ([cult_team.aquila_power]%). Dokończcie rytuały!</span>")
		return
	return ..()

/datum/component/cult_ritual_item/scribe_narsie_rune(mob/living/cultist, datum/team/cult/cult_team)
	if(cult_team && cult_team.aquila_power < AQUILA_CULT_POWER_MAX)
		to_chat(cultist, "<span class='warning'>Moc kultu jest za słaba ([cult_team.aquila_power]%). Portalowi zabrakłoby mocy, by się otworzyć!</span>")
		return FALSE
	return ..()

// ---- źródła zdarzeń rytuałów ----

/// Każda nowa runa liczy się do „Znaków na ścianach” (pomieszczenie, w którym ją nakreślono)
/obj/effect/rune/Initialize(mapload, set_keyword)
	. = ..()
	if(mapload)
		return
	var/area/rune_area = get_area(src)
	if(!is_station_level(z) || !rune_area)
		return
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	cult_team?.aquila_ritual_key("rune_area", 1, rune_area)

/// Ofiary: zwierzęta, załoga i dowództwo
/obj/effect/rune/convert/do_sacrifice(mob/living/sacrificial, list/invokers)
	// Członek załogi ma umysł: ciała z kostnicy i z genetyki się nie liczą
	var/is_human = (ishuman(sacrificial) || iscyborg(sacrificial)) && sacrificial.mind
	var/is_animal = !ishuman(sacrificial) && !iscyborg(sacrificial) && !isconstruct(sacrificial) && !isshade(sacrificial) && (isanimal(sacrificial) || ismonkey(sacrificial) || isbasicmob(sacrificial))
	var/is_head = sacrificial.mind && (sacrificial.mind.assigned_role in GLOB.command_positions)
	. = ..()
	if(!.)
		return
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	if(!cult_team)
		return
	for(var/mob/living/invoker in invokers)
		if(is_animal)
			cult_team.aquila_ritual_key("sacrifice_animal", 1, null, invoker)
	if(is_human)
		cult_team.aquila_ritual_key("sacrifice_human")
	if(is_head)
		cult_team.aquila_ritual_key("sacrifice_head")

/// Impuls elektromagnetyczny: liczy działające kamery w zasięgu
/datum/action/innate/cult/blood_spell/emp/Activate()
	// camera/emp_act() nie zmienia status, tylko odcina kamerę od sieci i podbija licznik emped
	var/list/working_cameras = list()
	for(var/obj/machinery/camera/camera in range(5, owner))
		if(camera.status && length(camera.network))
			working_cameras[camera] = camera.emped
	. = ..()
	var/blinded = 0
	for(var/obj/machinery/camera/camera as anything in working_cameras)
		if(!QDELETED(camera) && camera.emped > working_cameras[camera])
			blinded++
	if(!blinded)
		return
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	cult_team?.aquila_ritual_key("emp_camera", blinded, null, owner)

/// Halucynacje: każde rzucenie na osobę spoza kultu
/obj/effect/proc_holder/horror/InterceptClickOn(mob/living/clicker, params, atom/target)
	var/datum/action/innate/cult/blood_spell/action = attached_action
	var/charges_before = action?.charges
	. = ..()
	if(isnull(charges_before) || !ishuman(target) || iscultist(target))
		return
	if(!QDELETED(src) && !QDELETED(action) && action.charges >= charges_before)
		return
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	cult_team?.aquila_ritual_key("horror", 1, target, clicker)

/// Ogłuszenie: dotknięcie osoby spoza kultu
/obj/item/melee/blood_magic/stun/afterattack(atom/target, mob/living/carbon/user, proximity)
	var/uses_before = uses
	. = ..()
	if(!ishuman(target) || iscultist(target) || (!QDELETED(src) && uses >= uses_before))
		return
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	cult_team?.aquila_ritual_key("stun", 1, target, user)

/// Bronie kultu: rana żywej osoby spoza kultu
/proc/aquila_cult_weapon_hit(mob/living/target, mob/living/user)
	if(!ishuman(target) || target.stat == DEAD || iscultist(target) || !iscultist(user))
		return
	var/datum/team/cult/cult_team = locate_team(/datum/team/cult)
	cult_team?.aquila_ritual_key("harm", 1, target, user)

/obj/item/melee/cultblade/attack(mob/living/target, mob/living/carbon/human/user)
	. = ..()
	aquila_cult_weapon_hit(target, user)

/obj/item/cult_spear/attack(mob/living/target, mob/living/carbon/human/user)
	. = ..()
	aquila_cult_weapon_hit(target, user)

#undef AQUILA_CULT_POWER_MAX
#undef AQUILA_CULT_PERSONAL_RITUALS
#undef AQUILA_CULT_SHARED_RITUALS
#undef AQUILA_CULT_POWER_EYES
#undef AQUILA_CULT_POWER_HALOS
#undef AQUILA_CULT_NARSIE_INVOKERS
