// AQUILA: wspólne klocki fauny planet (moby_03_plan_portu). Odpowiedniki z tg/Bay/Goon pisane od nowa na naszych basic mobach:
// - pancerz basic moba wg rodzaju ataku (tg: /mob/living/basic ma damage_coeff i armour w części podtypów, Bay: armor na mobie);
// - element wodny (Bay/Polaris: ryby i rekiny tylko w wodzie);
// - wybuch przy śmierci i przy ataku (tg: death_explosion, explode_on_attack z Goona/żaby samobójcy);
// - odskok po ciosie (Goon: drony Syndykatu, tg: dodging);
// - choroba z ugryzienia (Goon: chory szczur);
// - pożarcie ofiary (Goon: yeti i roślina ludożerna, złagodzone: ciało wypada po śmierci moba);
// - aura przywódcy stada (Bay: shantak leader).

/mob/living/basic
	/// Pancerz wg rodzaju ataku ("melee", "bullet", "laser", "energy", "bomb"...), w procentach jak u ludzi
	var/list/mob_armor

/mob/living/basic/getarmor(def_zone, type)
	if(!mob_armor)
		return 0
	return mob_armor[type] || 0

/mob/living/basic/attacked_by(obj/item/I, mob/living/user)
	if(!mob_armor || !I.force)
		return ..()
	send_item_attack_message(I, user)
	var/armor = run_armor_check(null, "melee", armour_penetration = I.armour_penetration, silent = TRUE)
	apply_damage(I.force, I.damtype, null, armor)
	// Jak w /mob/living/attacked_by: krew na broni, podłodze i napastniku, jeśli cios przebił pancerz
	if(I.damtype == BRUTE && armor < 100 && prob(33))
		I.add_mob_blood(src)
		add_splatter_floor(get_turf(src))
		if(get_dist(user, src) <= 1)
			user.add_mob_blood(src)
			if(ishuman(user))
				var/mob/living/carbon/human/dirtyboy = user
				dirtyboy.adjust_hygiene(-10)
	return TRUE

/// Mob żyje tylko w wodzie: nie wychodzi z niej sam, a poza nią się dusi
/datum/element/water_bound
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	/// Obrażenia od duszenia na sekundę poza wodą
	var/suffocation

/datum/element/water_bound/Attach(datum/target, suffocation = 4)
	. = ..()
	if(!isliving(target))
		return ELEMENT_INCOMPATIBLE
	src.suffocation = suffocation
	RegisterSignal(target, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(on_pre_move))
	RegisterSignal(target, COMSIG_LIVING_LIFE, PROC_REF(on_life))

/datum/element/water_bound/Detach(datum/source)
	UnregisterSignal(source, list(COMSIG_MOVABLE_PRE_MOVE, COMSIG_LIVING_LIFE))
	return ..()

/// Czy na tym polu jest woda
/proc/is_water_turf(turf/place)
	return istype(place, /turf/open/water) || istype(place, /turf/open/floor/plating/beach/water)

/// Czy na to pole nie wolno wciągać ofiary (lawa, przepaść, kosmos, otwarta przestrzeń)
/proc/is_fauna_hazard_turf(turf/place)
	return islava(place) || ischasm(place) || isgroundlessturf(place)

/datum/element/water_bound/proc/on_pre_move(mob/living/source, atom/new_loc)
	SIGNAL_HANDLER
	// Z lądu (np. wyrzucona na brzeg) wolno wracać do wody i pełznąć dalej
	if(!isturf(new_loc) || is_water_turf(new_loc) || !is_water_turf(source.loc))
		return
	if(source.pulledby || source.throwing || source.buckled)
		return
	return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/element/water_bound/proc/on_life(mob/living/source, delta_time, times_fired)
	SIGNAL_HANDLER
	if(source.stat == DEAD || is_water_turf(source.loc) || !isturf(source.loc))
		return
	source.adjustOxyLoss(suffocation * delta_time)
	if(prob(10))
		source.visible_message(span_warning("[source] rzuca się bezradnie poza wodą!"))

/// Wybuch przy śmierci
/datum/element/death_explosion
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/devastation
	var/heavy
	var/light
	var/flame
	/// Czy po wybuchu ciało znika
	var/delete_body

/datum/element/death_explosion/Attach(datum/target, devastation = -1, heavy = -1, light = 1, flame = 0, delete_body = TRUE)
	. = ..()
	if(!isliving(target))
		return ELEMENT_INCOMPATIBLE
	src.devastation = devastation
	src.heavy = heavy
	src.light = light
	src.flame = flame
	src.delete_body = delete_body
	// Basic moba usuwa samo death() po zakończeniu (DEL_ON_DEATH), a nie handler w jego środku
	if(delete_body && isbasicmob(target))
		var/mob/living/basic/basic_target = target
		basic_target.basic_mob_flags |= DEL_ON_DEATH
	RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(on_death))

/datum/element/death_explosion/Detach(datum/source)
	UnregisterSignal(source, COMSIG_LIVING_DEATH)
	return ..()

/datum/element/death_explosion/proc/on_death(mob/living/source, gibbed)
	SIGNAL_HANDLER
	var/turf/place = get_turf(source)
	if(!place)
		return
	// Wybuch chwilę później: sąsiednie moby z tym elementem (zarodniki) wybuchają łańcuchem po kolei, a nie rekurencyjnie w death()
	addtimer(CALLBACK(src, PROC_REF(burst), place), 0.2 SECONDS)
	if(delete_body && !isbasicmob(source))
		QDEL_IN(source, 0)

/datum/element/death_explosion/proc/burst(turf/place)
	explosion(place, devastation, heavy, light, flame_range = flame)

/// Mob wybucha, gdy dosięgnie celu (żaba samobójca)
/datum/element/explode_on_attack
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/heavy
	var/light
	var/flame

/datum/element/explode_on_attack/Attach(datum/target, heavy = -1, light = 1, flame = 1)
	. = ..()
	if(!isbasicmob(target))
		return ELEMENT_INCOMPATIBLE
	src.heavy = heavy
	src.light = light
	src.flame = flame
	RegisterSignal(target, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, PROC_REF(on_attack))

/datum/element/explode_on_attack/Detach(datum/source)
	UnregisterSignal(source, COMSIG_HOSTILE_PRE_ATTACKINGTARGET)
	return ..()

/datum/element/explode_on_attack/proc/on_attack(mob/living/basic/source, atom/target)
	SIGNAL_HANDLER
	if(!isliving(target) || source.stat == DEAD || source.faction_check_mob(target))
		return
	source.visible_message(span_danger("[source] wybucha!"))
	var/turf/place = get_turf(source)
	// Bez gib(): wybuch odrzucał flaki, a drift na flakach sypał runtime w core (raport grupy woda)
	qdel(source)
	explosion(place, -1, heavy, light, flame_range = flame)
	return COMPONENT_HOSTILE_NO_ATTACK

/// Lista mobów z tej samej frakcji co ten mob, w zasięgu wzroku (aura stada)
/mob/living/basic/proc/faction_members(range = 0)
	. = list()
	if(!range)
		return
	for(var/mob/living/other in oview(range, src))
		if(other.stat != DEAD && faction_check_mob(other))
			. += other

/// Po trafieniu mob odskakuje na wolne sąsiednie pole (Goon: drony, tg: dodging)
/datum/element/hit_dodge
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	/// Szansa na odskok po trafieniu
	var/chance

/datum/element/hit_dodge/Attach(datum/target, chance = 30)
	. = ..()
	if(!isliving(target))
		return ELEMENT_INCOMPATIBLE
	src.chance = chance
	RegisterSignal(target, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_hit))
	RegisterSignal(target, COMSIG_PARENT_ATTACKBY, PROC_REF(on_attackby))

/datum/element/hit_dodge/Detach(datum/source)
	UnregisterSignal(source, list(COMSIG_ATOM_BULLET_ACT, COMSIG_PARENT_ATTACKBY))
	return ..()

/// Unik tylko przed ciosem: karmienie, skan czy inne użycie przedmiotu bez combat mode go nie wywołuje
/datum/element/hit_dodge/proc/on_attackby(mob/living/source, obj/item/attacking_item, mob/living/user)
	SIGNAL_HANDLER
	if(!istype(attacking_item) || !attacking_item.force ||(attacking_item.item_flags & NOBLUDGEON) || !isliving(user) || !user.combat_mode)
		return
	on_hit(source)

/datum/element/hit_dodge/proc/on_hit(mob/living/source)
	SIGNAL_HANDLER
	if(source.stat != CONSCIOUS || source.buckled || source.pulledby || !isturf(source.loc) || !prob(chance))
		return
	var/list/free = list()
	for(var/turf/open/place in orange(1, source))
		if(!is_blocked_turf(place))
			free += place
	if(!length(free))
		return
	INVOKE_ASYNC(src, PROC_REF(sidestep), source, pick(free))

/datum/element/hit_dodge/proc/sidestep(mob/living/source, turf/destination)
	source.Move(destination, get_dir(source, destination))

/// Ugryzienie zaraża chorobą (Goon: chory szczur)
/datum/element/disease_bite
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/disease_type
	var/chance

/datum/element/disease_bite/Attach(datum/target, disease_type, chance = 25)
	. = ..()
	if(!isbasicmob(target) || !ispath(disease_type, /datum/disease))
		return ELEMENT_INCOMPATIBLE
	src.disease_type = disease_type
	src.chance = chance
	RegisterSignal(target, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(on_attack))

/datum/element/disease_bite/Detach(datum/source)
	UnregisterSignal(source, COMSIG_HOSTILE_POST_ATTACKINGTARGET)
	return ..()

/datum/element/disease_bite/proc/on_attack(mob/living/basic/source, atom/target, result)
	SIGNAL_HANDLER
	if(!result || !isliving(target) || !prob(chance))
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD || !victim.can_inject(source, FALSE, source.zone_selected))
		return
	victim.ForceContractDisease(new disease_type(), FALSE, TRUE)

/**
 * Pożarcie ofiary. Bezwładną ofiarę obok mob po kilku sekundach połyka (ofiara trafia do jego wnętrza i dostaje obrażenia
 * co sekundę); po śmierci lub usunięciu moba wszystko wypada (D7: złagodzone względem Goona, gdzie ciało przepadało).
 */
/datum/component/devour
	/// Czas połykania
	var/devour_time
	/// Obrażenia trawienia na sekundę
	var/digest_damage
	/// Czy właśnie połyka
	var/devouring = FALSE

/datum/component/devour/Initialize(devour_time = 3 SECONDS, digest_damage = 2)
	if(!isbasicmob(parent))
		return COMPONENT_INCOMPATIBLE
	src.devour_time = devour_time
	src.digest_damage = digest_damage

/datum/component/devour/RegisterWithParent()
	RegisterSignal(parent, COMSIG_HOSTILE_POST_ATTACKINGTARGET, PROC_REF(on_attack))
	RegisterSignal(parent, COMSIG_LIVING_DEATH, PROC_REF(release_all))
	RegisterSignal(parent, COMSIG_LIVING_LIFE, PROC_REF(digest))

/datum/component/devour/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_HOSTILE_POST_ATTACKINGTARGET, COMSIG_LIVING_DEATH, COMSIG_LIVING_LIFE))

/datum/component/devour/Destroy(force, silent)
	release_all()
	return ..()

/datum/component/devour/proc/on_attack(mob/living/basic/source, atom/target, result)
	SIGNAL_HANDLER
	if(devouring || !isliving(target) || source.stat != CONSCIOUS)
		return
	var/mob/living/victim = target
	if(!is_devour_helpless(victim) || victim.mob_size > source.mob_size || victim.anchored)
		return
	devouring = TRUE
	source.visible_message(span_danger("[source] zaczyna połykać [victim]!"), span_danger("Zaczynasz połykać [victim]."))
	addtimer(CALLBACK(src, PROC_REF(finish_devour), victim), devour_time)

/datum/component/devour/proc/finish_devour(mob/living/victim)
	devouring = FALSE
	var/mob/living/basic/source = parent
	if(QDELETED(source) || QDELETED(victim) || source.stat != CONSCIOUS || !source.Adjacent(victim) || !is_devour_helpless(victim))
		return
	source.visible_message(span_danger("[source] połyka [victim] w całości!"))
	playsound(source, 'sound/effects/splat.ogg', 50, TRUE)
	victim.forceMove(source)
	log_combat(source, victim, "devoured")

/datum/component/devour/proc/digest(mob/living/basic/source, delta_time, times_fired)
	SIGNAL_HANDLER
	if(source.stat == DEAD)
		return
	for(var/mob/living/victim in source)
		if(victim.stat != DEAD)
			victim.adjustBruteLoss(digest_damage * delta_time)

/// Bezwładna ofiara: nieprzytomna, martwa albo leżąca bez możliwości wstania (powalona, sparaliżowana, wyczerpana)
/proc/is_devour_helpless(mob/living/victim)
	return victim.stat >= UNCONSCIOUS || !(victim.mobility_flags & MOBILITY_STAND)

/// Wszystko, co połknięte, wypada na ziemię
/datum/component/devour/proc/release_all()
	SIGNAL_HANDLER
	var/mob/living/basic/source = parent
	var/turf/place = get_turf(source)
	if(!place)
		return
	for(var/mob/living/victim in source)
		victim.forceMove(place)
		source.visible_message(span_danger("Z wnętrza [source] wypada [victim]!"))

/// Przywódca stada: co sekundę leczy i przyspiesza członków swojej frakcji w pobliżu (Bay: shantak leader)
/datum/element/herd_leader
	element_flags = ELEMENT_BESPOKE
	id_arg_index = 2
	var/range
	var/heal

/datum/element/herd_leader/Attach(datum/target, range = 5, heal = 1)
	. = ..()
	if(!isbasicmob(target))
		return ELEMENT_INCOMPATIBLE
	src.range = range
	src.heal = heal
	RegisterSignal(target, COMSIG_LIVING_LIFE, PROC_REF(on_life))

/datum/element/herd_leader/Detach(datum/source)
	UnregisterSignal(source, COMSIG_LIVING_LIFE)
	return ..()

/datum/element/herd_leader/proc/on_life(mob/living/basic/source, delta_time, times_fired)
	SIGNAL_HANDLER
	if(source.stat == DEAD)
		return
	for(var/mob/living/basic/member in source.faction_members(range))
		if(member.type == source.type)
			continue
		member.adjustBruteLoss(-heal * delta_time)
		member.adjustFireLoss(-heal * delta_time)
