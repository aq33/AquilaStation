/*
	Nieumarli, istoty i konstrukcje (A73–A78) oraz efekty bierne (A79) (nauka, PR A, PRC5)
	Pomysły z vg, Archangel, Goon, STALKER i Sojourn, napisane od nowa na naszym systemie cech.
	Efekt noszony (A79) korzysta z /datum/status_effect/xenoa_worn, tego samego co kamienie na pas (XA12).
*/

/// Pyta duchy o rolę i oddaje wybranemu moba (bez sleep w wywołującym)
/datum/xenoartifact_trait/proc/xenoa_offer_to_ghosts(mob/living/creature, question)
	set waitfor = FALSE
	var/datum/poll_config/config = new(
		question = question,
		check_jobban = ROLE_SENTIENT_XENOARTIFACT,
		poll_time = 10 SECONDS,
		jump_target = creature,
		role_name_text = "[creature]",
		alert_pic = creature,
		amount_to_pick = 1,
	)
	var/mob/dead/observer/candidate = SSpolling.poll_ghosts_for_target(config, checked_target = creature)
	if(istype(candidate) && candidate.ckey && !QDELETED(creature) && !creature.key)
		creature.key = candidate.ckey

/// A73 Żniwiarz zwłok: składa z ciał bez graczy potwora, którym może pokierować duch
/datum/xenoartifact_trait/major/harvesting
	label_name = "Harvesting"
	label_desc = "Harvesting: artefakt zbiera martwe ciała wokół i składa z nich potwora."
	xenoa_family = XENOA_FAMILY_NECROTIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 36
	conductivity = 48
	///Ile ciał już zebrał
	var/bodies = 0

/datum/xenoartifact_trait/major/harvesting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/turf/center = xenoa_turf()
	for(var/mob/living/corpse in range(3, center))
		if(corpse.stat != DEAD || corpse.mind || corpse.key || HAS_TRAIT(corpse, TRAIT_ARTIFACT_IGNORE))
			continue
		new /obj/effect/decal/cleanable/blood/gibs(get_turf(corpse))
		//Ekwipunek zostaje na podłodze, nie znika razem z ciałem
		corpse.unequip_everything()
		qdel(corpse)
		bodies++
	if(bodies < 2)
		return
	bodies -= 2
	var/mob/living/basic/zombie/monster = new(center)
	monster.name = "zszyty potwór"
	monster.faction = list("xenoartifact")
	center.visible_message("<span class='danger'>Ciała zlepiają się w [monster]!</span>")
	xenoa_offer_to_ghosts(monster, "Czy chcesz zagrać jako potwór zszyty przez artefakt [component_parent.parent]?")

/datum/status_effect/xenoa_umbral
	id = "xenoa_umbral"
	duration = 10 MINUTES
	tick_interval = -1
	alert_type = null

/datum/status_effect/xenoa_umbral/on_apply()
	RegisterSignal(owner, COMSIG_MOB_DEATH, PROC_REF(on_death))
	to_chat(owner, "<span class='warning'>Twój cień na chwilę porusza się sam.</span>")
	return TRUE

/datum/status_effect/xenoa_umbral/on_remove()
	UnregisterSignal(owner, COMSIG_MOB_DEATH)

/datum/status_effect/xenoa_umbral/proc/on_death(mob/living/source, gibbed)
	SIGNAL_HANDLER

	var/turf/place = get_turf(source)
	if(gibbed || !ishuman(source) || !place || place.get_lumcount() > 0.2)
		return
	addtimer(CALLBACK(source, TYPE_PROC_REF(/mob/living/carbon/human, xenoa_shadow_revive)), 5 SECONDS)
	qdel(src)

/// Ciemne wskrzeszenie (A74)
/mob/living/carbon/human/proc/xenoa_shadow_revive()
	if(stat != DEAD)
		return
	set_species(/datum/species/shadow)
	if(!revive(TRUE))
		return
	mind?.grab_ghost()
	visible_message("<span class='danger'>[src] podnosi się z ciemności jako istota cienia!</span>")
	to_chat(src, "<span class='userdanger'>Ciemność nie pozwoliła ci odejść.</span>")

/// A74 Ciemne wskrzeszenie: kto umrze w ciemności w ciągu 10 minut, wstaje jako istota cienia
/datum/xenoartifact_trait/major/umbral
	label_name = "Umbral"
	label_desc = "Umbral: artefakt znakuje cel cieniem. Jeśli cel umrze w ciemności, wstanie jako istota cienia."
	xenoa_family = XENOA_FAMILY_NECROTIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_BANANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 39
	conductivity = 48

/datum/xenoartifact_trait/major/umbral/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	for(var/mob/living/carbon/human/victim in xenoa_focus_living())
		victim.apply_status_effect(/datum/status_effect/xenoa_umbral)
	xenoa_finish()

/// A75 Przywołanie zjawy: rola dla ducha
/datum/xenoartifact_trait/major/summoning
	label_name = "Summoning"
	label_desc = "Summoning: artefakt wzywa zmarłych. Ściąga ducha jako zjawę."
	xenoa_family = XENOA_FAMILY_NECROTIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 42
	conductivity = 48
	var/datum/weakref/wraith_ref

/datum/xenoartifact_trait/major/summoning/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/mob/living/wraith = wraith_ref?.resolve()
	if(wraith && wraith.stat != DEAD)
		return
	wraith = new /mob/living/simple_animal/shade(xenoa_turf())
	wraith.name = "zjawa"
	wraith_ref = WEAKREF(wraith)
	wraith.visible_message("<span class='warning'>Z [component_parent.parent] wyłania się blada zjawa.</span>")
	xenoa_offer_to_ghosts(wraith, "Czy chcesz zagrać jako zjawa przywołana przez artefakt [component_parent.parent]?")

/// A76 Drukarka istoty: po śmierci związanego drukuje mu nowe ciało (raz, potem artefakt gaśnie)
/datum/xenoartifact_trait/major/imprinting
	label_name = "Imprinting"
	label_desc = "Imprinting: artefakt zapamiętuje dotykającego. Gdy ten umrze, artefakt drukuje mu nowe ciało."
	xenoa_family = XENOA_FAMILY_NECROTIC
	flags = XENOA_TRAITS_DANGEROUS
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_EPIC
	weight = 45
	conductivity = 48
	var/datum/weakref/bound_ref

/datum/xenoartifact_trait/major/imprinting/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/mob/living/carbon/human/victim = locate() in xenoa_focus_living()
	xenoa_finish()
	if(!victim || bound_ref?.resolve())
		return
	bound_ref = WEAKREF(victim)
	RegisterSignal(victim, COMSIG_MOB_DEATH, PROC_REF(on_bound_death))
	to_chat(victim, "<span class='notice'>Czujesz, że cząstka ciebie została w [component_parent.parent].</span>")

/datum/xenoartifact_trait/major/imprinting/remove_parent(datum/source, pensive)
	var/mob/living/bound = bound_ref?.resolve()
	if(bound)
		UnregisterSignal(bound, COMSIG_MOB_DEATH)
	bound_ref = null
	return ..()

/datum/xenoartifact_trait/major/imprinting/proc/on_bound_death(mob/living/source, gibbed)
	SIGNAL_HANDLER

	UnregisterSignal(source, COMSIG_MOB_DEATH)
	addtimer(CALLBACK(src, PROC_REF(print_body), WEAKREF(source)), 30 SECONDS)

/datum/xenoartifact_trait/major/imprinting/proc/print_body(datum/weakref/dead_ref)
	var/mob/living/carbon/human/dead = dead_ref?.resolve()
	var/turf/center = xenoa_turf()
	bound_ref = null
	if(!dead?.mind || !center || dead.stat != DEAD)
		return
	var/mob/living/carbon/human/body = new(center)
	dead.dna.transfer_identity(body, TRUE)
	body.real_name = dead.real_name
	body.name = dead.real_name
	body.updateappearance(mutcolor_update = TRUE)
	dead.mind.grab_ghost()
	dead.mind.transfer_to(body)
	body.visible_message("<span class='danger'>[component_parent.parent] drukuje nowe ciało: [body]!</span>")
	xenoa_log(body, "wydrukował nowe ciało dla")
	component_parent.calcify()

/// A77 Wieżyczka: strzela do istot wokół poza „przyjacielem”, kapryśnie go zmienia
/datum/xenoartifact_trait/major/defending
	label_name = "Defending"
	label_desc = "Defending: artefakt strzela do wszystkich wokół poza swoim przyjacielem, którym zostaje pierwszy dotykający."
	xenoa_family = XENOA_FAMILY_NECROTIC
	flags = XENOA_PLASMA_TRAIT | XENOA_URANIUM_TRAIT | XENOA_PEARL_TRAIT
	cooldown = XENOA_TRAIT_COOLDOWN_DANGEROUS
	rarity = XENOA_TRAIT_WEIGHT_RARE
	weight = 48
	conductivity = 48
	var/datum/weakref/friend_ref
	var/shot_range = 5

/datum/xenoartifact_trait/major/defending/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/mob/living/friend = friend_ref?.resolve()
	var/list/touchers = xenoa_focus_living()
	xenoa_finish()
	if(length(touchers) && (!friend || prob(10)))
		friend = pick(touchers)
		friend_ref = WEAKREF(friend)
		to_chat(friend, "<span class='notice'>[component_parent.parent] uznaje cię za przyjaciela.</span>")
	var/turf/center = xenoa_turf()
	var/mob/living/holder = xenoa_holder()
	for(var/mob/living/victim as anything in xenoa_living_in_range(shot_range))
		if(victim == friend || victim == holder)
			continue
		var/obj/item/projectile/beam/laser/shot = new(center)
		shot.damage = 10
		shot.firer = component_parent.parent
		shot.preparePixelProjectile(victim, center)
		shot.fire()
	playsound(center, 'sound/weapons/laser.ogg', 50, TRUE)

/// A78 Dron obcych: wrogi dron albo pomocny medbot (jeden naraz)
/datum/xenoartifact_trait/major/droning
	label_name = "Droning"
	label_desc = "Droning: z artefaktu wylatuje dron. Czasem pomaga, czasem atakuje."
	xenoa_family = XENOA_FAMILY_NECROTIC
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	cooldown = XENOA_TRAIT_COOLDOWN_GAMER
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 51
	conductivity = 48
	var/datum/weakref/drone_ref

/datum/xenoartifact_trait/major/droning/trigger(datum/source, _priority, atom/override)
	. = ..()
	if(!.)
		return
	var/mob/living/drone = drone_ref?.resolve()
	if(drone && drone.stat != DEAD)
		return
	if(prob(50))
		drone = new /mob/living/basic/hivebot(xenoa_turf())
	else
		drone = new /mob/living/basic/bot/medbot(xenoa_turf())
	drone_ref = WEAKREF(drone)
	drone.visible_message("<span class='warning'>Z [component_parent.parent] wylatuje [drone]!</span>")

/*
	Efekt noszony (A79) i kamienie na pas (XA12): premia, dopóki przedmiot jest w slocie pasa albo szyi.
	Te same premie się nie sumują: działa tylko jedna na rodzaj.
*/
/datum/status_effect/xenoa_worn
	id = "xenoa_worn"
	duration = -1
	tick_interval = 2 SECONDS
	status_type = STATUS_EFFECT_MULTIPLE
	alert_type = null
	///Rodzaj premii
	var/bonus
	///Przedmiot, który ją daje
	var/datum/weakref/source_ref
	///Czy ta premia działa (te same się nie sumują)
	var/active = FALSE
	///Napromieniowanie noszącego co minutę (kamienie)
	var/radiation_cost = 0
	var/next_radiation = 0

/datum/status_effect/xenoa_worn/on_creation(mob/living/new_owner, set_bonus, obj/item/source_item, set_radiation_cost = 0)
	bonus = set_bonus
	source_ref = WEAKREF(source_item)
	radiation_cost = set_radiation_cost
	return ..()

/datum/status_effect/xenoa_worn/on_apply()
	next_radiation = world.time + 1 MINUTES
	if(!owner.has_xenoa_worn_bonus(bonus, src))
		set_active(TRUE)
	return TRUE

/datum/status_effect/xenoa_worn/on_remove()
	if(!active)
		return
	set_active(FALSE)
	for(var/datum/status_effect/xenoa_worn/other in owner.status_effects)
		if(other != src && other.bonus == bonus && !other.active)
			other.set_active(TRUE)
			break

/// Czy mob ma już działającą premię tego rodzaju
/mob/living/proc/has_xenoa_worn_bonus(bonus, datum/status_effect/xenoa_worn/except)
	for(var/datum/status_effect/xenoa_worn/effect in status_effects)
		if(effect != except && effect.bonus == bonus && effect.active)
			return TRUE
	return FALSE

/datum/status_effect/xenoa_worn/proc/set_active(new_active)
	if(active == new_active)
		return
	active = new_active
	var/sign = active ? 1 : -1
	var/mob/living/carbon/human/human_owner = ishuman(owner) ? owner : null
	switch(bonus)
		if("bullet")
			if(human_owner)
				human_owner.physiology.armor = human_owner.physiology.armor.modifyRating(bullet = 20 * sign)
		if("energy")
			if(human_owner)
				human_owner.physiology.armor = human_owner.physiology.armor.modifyRating(laser = 20 * sign, energy = 20 * sign)
		if("rad")
			if(human_owner)
				human_owner.physiology.armor = human_owner.physiology.armor.modifyRating(rad = 40 * sign)
		if("stun")
			if(human_owner)
				human_owner.physiology.stun_mod *= active ? 0.7 : (1 / 0.7)
		if("speed")
			if(active)
				owner.add_movespeed_modifier("xenoa_worn_speed", TRUE, 100, override = TRUE, multiplicative_slowdown = -0.2)
			else
				owner.remove_movespeed_modifier("xenoa_worn_speed")
		if("night")
			if(active)
				ADD_TRAIT(owner, TRAIT_NIGHT_VISION, "xenoa_worn")
			else
				REMOVE_TRAIT(owner, TRAIT_NIGHT_VISION, "xenoa_worn")
			owner.update_sight()

/datum/status_effect/xenoa_worn/tick()
	var/obj/item/source_item = source_ref?.resolve()
	if(!source_item || !source_item.xenoa_worn_by(owner))
		qdel(src)
		return
	if(radiation_cost && world.time >= next_radiation)
		next_radiation = world.time + 1 MINUTES
		SSradiation.irradiate(owner, radiation_cost)
	if(!active)
		return
	switch(bonus)
		if("regen")
			owner.heal_overall_damage(1, 1)
			if(iscarbon(owner))
				owner.adjust_nutrition(-1)
		if("purge")
			owner.adjustToxLoss(-1)
			owner.blood_volume = max(owner.blood_volume - 0.5, 0)
		if("radabsorb")
			var/datum/component/irradiated/irradiated = owner.GetComponent(/datum/component/irradiated)
			if(irradiated && prob(10))
				qdel(irradiated)
		if("bullet", "energy", "speed")
			owner.adjustToxLoss(0.2)

/// Czy przedmiot dający premię xenoa_worn dalej jest noszony przez tego moba (kamień sprawdza też pas)
/obj/item/proc/xenoa_worn_by(mob/living/wearer)
	return loc == wearer

/// Nazwy premii dla gracza
GLOBAL_LIST_INIT(xenoa_worn_bonus_names, list(
	"bullet" = "ochrona przed kulami",
	"energy" = "ochrona przed energią",
	"rad" = "ochrona przed promieniowaniem",
	"regen" = "regeneracja",
	"stun" = "szybsze wychodzenie z ogłuszenia",
	"purge" = "oczyszczanie z trucizn",
	"speed" = "szybkość",
	"night" = "widzenie w ciemności",
	"radabsorb" = "pochłanianie promieniowania",
))

/// A79 Premia noszącego: działa, dopóki artefakt jest na pasie albo na szyi
/datum/xenoartifact_trait/major/talismanic
	label_name = "Talismanic"
	label_desc = "Talismanic: artefakt noszony na pasie albo na szyi daje bierną premię, często za jakąś cenę."
	xenoa_family = XENOA_FAMILY_PASSIVE
	flags = XENOA_TRAITS_ALL
	register_targets = FALSE
	incompatabilities = TRAIT_INCOMPATIBLE_MOB | TRAIT_INCOMPATIBLE_STRUCTURE
	rarity = XENOA_TRAIT_WEIGHT_UNCOMMON
	weight = 54
	conductivity = 48
	var/bonus
	var/datum/weakref/wearer_ref

/datum/xenoartifact_trait/major/talismanic/New(atom/_parent)
	bonus = pick(GLOB.xenoa_worn_bonus_names)
	return ..()

/datum/xenoartifact_trait/major/talismanic/register_parent(datum/source)
	. = ..()
	if(!isitem(component_parent?.parent))
		return
	RegisterSignal(component_parent.parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equip))
	RegisterSignal(component_parent.parent, COMSIG_ITEM_DROPPED, PROC_REF(on_drop))

/datum/xenoartifact_trait/major/talismanic/remove_parent(datum/source, pensive)
	if(component_parent?.parent)
		UnregisterSignal(component_parent.parent, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED))
		remove_bonus()
	return ..()

/datum/xenoartifact_trait/major/talismanic/proc/on_equip(obj/item/source, mob/living/user, slot)
	SIGNAL_HANDLER

	remove_bonus()
	if(!isliving(user) || !(slot & (ITEM_SLOT_BELT | ITEM_SLOT_NECK)) || component_parent.calcified)
		return
	user.apply_status_effect(/datum/status_effect/xenoa_worn, bonus, source)
	wearer_ref = WEAKREF(user)
	to_chat(user, "<span class='notice'>[source] daje ci: [GLOB.xenoa_worn_bonus_names[bonus]].</span>")

/datum/xenoartifact_trait/major/talismanic/proc/on_drop(obj/item/source, mob/user)
	SIGNAL_HANDLER

	remove_bonus()

/datum/xenoartifact_trait/major/talismanic/proc/remove_bonus()
	var/mob/living/wearer = wearer_ref?.resolve()
	wearer_ref = null
	if(!wearer)
		return
	for(var/datum/status_effect/xenoa_worn/effect in wearer.status_effects)
		if(effect.source_ref?.resolve() == component_parent?.parent)
			qdel(effect)

/datum/xenoartifact_trait/major/talismanic/get_dictionary_hint()
	return list(XENOA_TRAIT_HINT_RANDOMISED)
