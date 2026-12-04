// NAUKA C (PSI1): moce z dziedziny „Konstrukty” (broń, narzędzia, osłony z myśli). Bay, Aurora, Argos, Sojourn.
// Przedmioty z myśli znikają po odłożeniu (DROPDEL); ponowne użycie mocy z przedmiotem w dłoni go rozprasza.

/// Wspólne: daje albo zabiera przedmiot z myśli w aktywnej dłoni
/datum/action/cooldown/spell/psionic/proc/toggle_construct(obj/item/construct_type)
	var/obj/item/held = owner.get_active_held_item()
	if(istype(held, construct_type))
		qdel(held)
		to_chat(owner, span_notice("Rozpraszasz [initial(construct_type.name)]."))
		return null
	if(held)
		to_chat(owner, span_warning("Najpierw opróżnij dłoń."))
		return null
	var/obj/item/construct = new construct_type(owner.drop_location())
	if(!owner.put_in_active_hand(construct))
		qdel(construct)
		return null
	construct.add_atom_colour("#b07cff", FIXED_COLOUR_PRIORITY)
	to_chat(owner, span_notice("W twojej dłoni materializuje się [construct.name]."))
	return construct

/// Ostrze psioniczne (Bay: Psiblade, Aurora: Psi-Sword, Sojourn: Psychic Blade)
/datum/action/cooldown/spell/psionic/psiblade
	name = "Ostrze psioniczne"
	desc = "Tworzy w pustej dłoni ostrze z myśli. Jego siła rośnie z rangą."
	button_icon_state = "dagger"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 5 SECONDS
	glimmer_min = 1
	glimmer_max = 3

/datum/action/cooldown/spell/psionic/psiblade/cast(atom/cast_on)
	. = ..()
	var/obj/item/psionic_construct/blade/blade = toggle_construct(/obj/item/psionic_construct/blade)
	if(blade)
		blade.force = 8 + psi_rank() * 3

/obj/item/psionic_construct
	name = "konstrukt psioniczny"
	desc = "Przedmiot z czystej myśli. Znika, gdy go odłożysz."
	item_flags = DROPDEL
	w_class = WEIGHT_CLASS_BULKY
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF
	throwforce = 0

/obj/item/psionic_construct/blade
	name = "ostrze psioniczne"
	desc = "Migoczące ostrze z myśli. Tnie jak prawdziwe."
	icon = 'aquila/icons/obj/nanites/nanite_blade.dmi'
	icon_state = "nanite_blade"
	item_state = "nanite_blade"
	lefthand_file = 'aquila/icons/mob/inhands/nanites/nanite_blade_lefthand.dmi'
	righthand_file = 'aquila/icons/mob/inhands/nanites/nanite_blade_righthand.dmi'
	force = 14
	sharpness = SHARP_EDGED
	attack_verb = list("tnie", "przecina", "rozcina")
	hitsound = 'sound/weapons/bladeslice.ogg'

/// Narzędzie psychokinetyczne (Bay: Tinker, Aurora: Psi-Tool, Sojourn: Omnitool): przełączane w dłoni
/datum/action/cooldown/spell/psionic/psi_tool
	name = "Narzędzie psychokinetyczne"
	desc = "Tworzy w dłoni narzędzie z myśli. Użyj go w dłoni, żeby zmienić je w śrubokręt, klucz, łom albo przecinak."
	button_icon_state = "transmute"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 3 SECONDS
	glimmer_min = 0
	glimmer_max = 2

/datum/action/cooldown/spell/psionic/psi_tool/cast(atom/cast_on)
	. = ..()
	toggle_construct(/obj/item/psionic_construct/tool)

/obj/item/psionic_construct/tool
	name = "narzędzie psychokinetyczne"
	desc = "Narzędzie z myśli. Użyj go w dłoni, żeby zmienić jego kształt."
	icon = 'icons/obj/tools.dmi'
	icon_state = "screwdriver_brass"
	item_state = "screwdriver"
	lefthand_file = 'icons/mob/inhands/equipment/tools_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/tools_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	force = 5
	tool_behaviour = TOOL_SCREWDRIVER
	toolspeed = 1

/obj/item/psionic_construct/tool/attack_self(mob/user)
	var/static/list/modes = list(
		TOOL_SCREWDRIVER = list("screwdriver_brass", "screwdriver", "śrubokręt"),
		TOOL_WRENCH = list("wrench_brass", "wrench", "klucz"),
		TOOL_CROWBAR = list("crowbar_brass", "crowbar", "łom"),
		TOOL_WIRECUTTER = list("cutters_brass", "cutters", "przecinak"),
	)
	var/index = modes.Find(tool_behaviour) % length(modes) + 1
	tool_behaviour = modes[index]
	var/list/look = modes[tool_behaviour]
	icon_state = look[1]
	item_state = look[2]
	balloon_alert(user, look[3])
	user.update_inv_hands()

/// Tarcza psioniczna (Sojourn): blokuje ciosy, od rangi 4 także pociski
/datum/action/cooldown/spell/psionic/psi_shield
	name = "Tarcza psioniczna"
	desc = "Tworzy w dłoni tarczę z myśli. Blokuje ciosy, a przy wyższej randze także pociski."
	button_icon_state = "shield"
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 5 SECONDS
	glimmer_min = 1
	glimmer_max = 3

/datum/action/cooldown/spell/psionic/psi_shield/cast(atom/cast_on)
	. = ..()
	var/obj/item/shield/psionic/shield = owner.get_active_held_item()
	if(istype(shield))
		qdel(shield)
		return
	if(shield)
		to_chat(owner, span_warning("Najpierw opróżnij dłoń."))
		return
	shield = new(owner.drop_location())
	if(!owner.put_in_active_hand(shield))
		qdel(shield)
		return
	if(psi_rank() >= 4)
		shield.block_flags |= BLOCKING_PROJECTILE
	to_chat(owner, span_notice("W twojej dłoni materializuje się [shield.name]."))

/obj/item/shield/psionic
	name = "tarcza psioniczna"
	desc = "Półprzezroczysta tarcza z myśli. Znika, gdy ją odłożysz."
	icon_state = "eshield1"
	item_state = "eshield1"
	lefthand_file = 'icons/mob/inhands/equipment/shields_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/shields_righthand.dmi'
	color = "#b07cff"
	item_flags = DROPDEL
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | ACID_PROOF
	block_flags = BLOCKING_ACTIVE
	durability = FALSE
	transparent = TRUE
	force = 3

/// Bariera kinetyczna (Sojourn): ściana sił na 3 kafle przed tobą przez 10 s
/datum/action/cooldown/spell/psionic/kinetic_barrier
	name = "Bariera kinetyczna"
	desc = "Stawia przed tobą ścianę sił szeroką na 3 kafle na 10 sekund."
	button_icon_state = "cultforcewall"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 30 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/kinetic_barrier/cast(atom/cast_on)
	. = ..()
	var/turf/center = get_step(owner, owner.dir)
	if(!center || center.density)
		return
	for(var/turf/wall_turf in list(center, get_step(center, turn(owner.dir, 90)), get_step(center, turn(owner.dir, -90))))
		if(wall_turf.density || locate(/obj/effect/forcefield) in wall_turf)
			continue
		var/obj/effect/forcefield/field = new(wall_turf, 10 SECONDS)
		field.name = "bariera kinetyczna"
		field.desc = "Migocząca ściana sił z czyjejś myśli."
		field.add_atom_colour("#b07cff", FIXED_COLOUR_PRIORITY)

/// Pancerz psioniczny (Aurora: Psionic Barrier, Sojourn: Psionic Armor): przełączany, z ciągłym kosztem w jedzeniu
/datum/action/cooldown/spell/psionic/psi_armor
	name = "Pancerz psioniczny"
	desc = "Włącza i wyłącza pancerz z myśli, który osłabia ciosy, kule i lasery. Gdy działa, szybko robisz się głodny."
	button_icon_state = "armor"
	icon_icon = 'icons/mob/actions/actions_cult.dmi'
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 5 SECONDS
	glimmer_min = 2
	glimmer_max = 5

/datum/action/cooldown/spell/psionic/psi_armor/cast(atom/cast_on)
	. = ..()
	var/mob/living/psion = owner
	if(psion.has_status_effect(/datum/status_effect/psionic_armor))
		psion.remove_status_effect(/datum/status_effect/psionic_armor)
		return
	psion.apply_status_effect(/datum/status_effect/psionic_armor)

/// Odebranie mocy (toksyna, olej lotofagów) zdejmuje też działający pancerz
/datum/action/cooldown/spell/psionic/psi_armor/Remove(mob/remove_from)
	var/mob/living/psion = remove_from
	if(istype(psion))
		psion.remove_status_effect(/datum/status_effect/psionic_armor)
	return ..()

/datum/status_effect/psionic_armor
	id = "psionic_armor"
	duration = -1
	tick_interval = 2 SECONDS
	alert_type = null

/datum/status_effect/psionic_armor/on_apply()
	if(!ishuman(owner))
		return FALSE
	var/mob/living/carbon/human/human_owner = owner
	human_owner.physiology.brute_mod *= 0.7
	human_owner.physiology.burn_mod *= 0.7
	owner.add_atom_colour("#d8c0ff", TEMPORARY_COLOUR_PRIORITY)
	to_chat(owner, span_notice("Twoją skórę okrywa migocząca powłoka z myśli."))
	return TRUE

/datum/status_effect/psionic_armor/tick()
	owner.adjust_nutrition(-3)
	// folia, cisza noosfery i Wyssanie gaszą pancerz tak jak inne moce
	if(owner.nutrition <= NUTRITION_LEVEL_STARVING || owner.stat != CONSCIOUS || HAS_TRAIT(owner, TRAIT_PSIONIC_SUPPRESSED) || owner.can_block_magic(MAGIC_RESISTANCE_MIND))
		qdel(src)

/datum/status_effect/psionic_armor/on_remove()
	var/mob/living/carbon/human/human_owner = owner
	human_owner.physiology.brute_mod /= 0.7
	human_owner.physiology.burn_mod /= 0.7
	owner.remove_atom_colour(TEMPORARY_COLOUR_PRIORITY, "#d8c0ff")
	to_chat(owner, span_warning("Pancerz z myśli rozpływa się."))

/// Wspólne: przywołany sojusznik psionika, znika po czasie
/mob/living/basic/psionic_construct
	name = "rój psioniczny"
	desc = "Wirująca chmura iskier z czyjejś myśli."
	icon = 'icons/effects/effects.dmi'
	icon_state = "purplesparkles"
	icon_living = "purplesparkles"
	health = 30
	maxHealth = 30
	speed = 0
	melee_damage = 5
	melee_damage_type = BURN
	attack_verb_continuous = "kąsa iskrami"
	attack_sound = 'sound/effects/sparks4.ogg'
	movement_type = FLYING
	pass_flags = PASSTABLE | PASSMOB
	combat_mode = TRUE
	basic_mob_flags = DEL_ON_DEATH
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	minimum_survivable_temperature = 0
	maximum_survivable_temperature = 1500
	unsuitable_atmos_damage = 0
	death_message = "rozpływa się w powietrzu."
	gold_core_spawnable = NO_SPAWN
	discovery_points = 0
	ai_controller = /datum/ai_controller/basic_controller/simple_hostile

/mob/living/basic/psionic_construct/Initialize(mapload, mob/living/summoner, lifespan = 30 SECONDS)
	. = ..()
	if(summoner)
		faction = summoner.faction.Copy()
		befriend(summoner)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/mob/living, death)), lifespan)

/// Rój psioniczny (Sojourn, Psionic Swarm)
/datum/action/cooldown/spell/psionic/psionic_swarm
	name = "Rój psioniczny"
	desc = "Wypuszcza na 30 sekund chmury iskier, które atakują twoich wrogów."
	button_icon_state = "bee"
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 60 SECONDS
	glimmer_min = 5
	glimmer_max = 10

/datum/action/cooldown/spell/psionic/psionic_swarm/cast(atom/cast_on)
	. = ..()
	for(var/i in 1 to clamp(psi_rank() - 1, 1, 3))
		new /mob/living/basic/psionic_construct(get_turf(owner), owner)

/// Lustrzane cienie (Aurora, Mirror Shade): dwa twoje widmowe odbicia atakują wrogów przez 30 s
/datum/action/cooldown/spell/psionic/mirror_shade
	name = "Lustrzane cienie"
	desc = "Tworzy dwa twoje widmowe odbicia, które przez 30 sekund atakują wrogów."
	button_icon_state = "shapeshift"
	psi_domain = PSI_DOMAIN_CONSTRUCTS
	cooldown_time = 60 SECONDS
	glimmer_min = 5
	glimmer_max = 15

/datum/action/cooldown/spell/psionic/mirror_shade/cast(atom/cast_on)
	. = ..()
	for(var/i in 1 to 2)
		var/mob/living/basic/psionic_construct/shade = new(get_turf(owner), owner)
		shade.appearance = owner.appearance
		shade.name = "lustrzany cień"
		shade.desc = "Widmowe odbicie kogoś znajomego."
		shade.alpha = 150
		shade.color = "#9f7fff"
		shade.melee_damage = 8
		shade.melee_damage_type = BRUTE
		shade.attack_verb_continuous = "uderza"
