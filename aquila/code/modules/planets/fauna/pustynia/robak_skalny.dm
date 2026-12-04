// AQUILA - fauna planet, grupa pustynia: robak skalny.
// Port: Goonstation code/mob/living/critter/mining_critter.dm:417 (/mob/living/critter/rockworm), AI code/mob/living/critter/ai/rockworm.dm,
// zdolność code/datums/abilities/critter/vomit_ore.dm. Kod Goona pisany od nowa na naszym basic mobie (wzór: złoty pędrak).
// Sprite: Goonstation icons/misc/critter.dmi (rockworm, rockworm-dead), CC BY-SA-NC 3.0.
// Zachowanie jak w Goonie: wędruje i wyszukuje w zasięgu 5 luźną rudę (piasek i bazalt zawsze, inne rudy z szansą 30%, jedna
// na kafelek), zjada ją; co 10 zjedzonych wymiotuje klejnot (30 s odnowienia) i rzuca nim; oddaje po ciosach; karmienie z ręki
// oswaja z szansą 40% (oswojony już nie oddaje i odmawia jedzenia z ręki), głaskanie oswojonego przełącza szukanie rudy.
// Różnice względem Goona:
// - klejnoty Goona na nasze rudy: gemstone -> diament, uqill -> kryształ bluespace, fibrilith -> tytan;
// - „skała” Goona (raw_material/rock) to u nas piasek i bazalt (/obj/item/stack/ore/glass), rudy z czarnej listy to te trzy klejnoty;
// - odporność na ogień 0.1 była w Goonie zapisana, ale nie działała (błąd setup_healths), tu zostaje działająca wartość 1;
// - odporność na promieniowanie 80 -> TRAIT_RADIMMUNE.

/// Robak skalny nie szuka rudy (oswojony, poklepany)
#define BB_ROCKWORM_NO_SEEK "rockworm_no_seek"

/mob/living/basic/mining/rockworm
	name = "robak skalny"
	desc = "Twarde, skałożerne robaki."
	icon = 'aquila/icons/planets/fauna/pustynia/robak_skalny.dmi'
	icon_state = "rockworm"
	icon_living = "rockworm"
	icon_dead = "rockworm-dead"
	mob_biotypes = list(MOB_ORGANIC, MOB_BUG)
	mob_size = MOB_SIZE_HUMAN
	maxHealth = 80
	health = 80
	speed = 3
	melee_damage = 6
	melee_attack_cooldown = 1.5 SECONDS
	attack_verb_continuous = "gryzie"
	attack_sound = 'sound/weapons/bite.ogg'
	attack_vis_effect = ATTACK_EFFECT_BITE
	response_help_continuous = "klepie"
	response_disarm_continuous = "odpycha"
	response_harm_continuous = "uderza"
	speak_emote = list("bulgocze")
	faction = list("mining")
	habitable_atmos = list("min_oxy" = 0, "max_oxy" = 0, "min_plas" = 0, "max_plas" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	butcher_results = list(/obj/item/food/meat/slab = 3)
	ai_controller = /datum/ai_controller/basic_controller/rockworm
	/// Ile rudy zjadł od ostatniego klejnotu
	var/eaten = 0
	/// Co tyle zjedzonych kawałków wymiotuje klejnot
	var/rocks_per_gem = 10
	/// Oswojony karmieniem z ręki
	var/tamed = FALSE
	/// Zdolność wymiotowania klejnotu
	var/datum/action/cooldown/mob_cooldown/rockworm_vomit/vomit

/mob/living/basic/mining/rockworm/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_RADIMMUNE, INNATE_TRAIT)
	var/static/list/edible_ores = list(
		/obj/item/stack/ore/glass,
		/obj/item/stack/ore/iron,
		/obj/item/stack/ore/copper,
		/obj/item/stack/ore/plasma,
		/obj/item/stack/ore/silver,
		/obj/item/stack/ore/gold,
		/obj/item/stack/ore/uranium,
		/obj/item/stack/ore/bananium,
		/obj/item/stack/ore/slag,
	)
	AddElement(/datum/element/basic_eating, food_types = edible_ores)
	AddComponent(/datum/component/tameable, food_types = edible_ores, tame_chance = 40, bonus_tame_chance = 0)
	ai_controller.set_blackboard_key(BB_BASIC_FOODS, typecacheof(edible_ores))
	vomit = new(src)
	vomit.Grant(src)
	RegisterSignal(src, COMSIG_MOB_PRE_EAT, PROC_REF(on_pre_eat))
	RegisterSignal(src, COMSIG_MOB_ATE, PROC_REF(on_ate))

/mob/living/basic/mining/rockworm/Destroy()
	QDEL_NULL(vomit)
	return ..()

/// Klejnotów, które sam wymiotuje, nie bierze; oswojony nie je z ręki
/mob/living/basic/mining/rockworm/attackby(obj/item/attacking_item, mob/living/user, params)
	if(stat != DEAD && !user.combat_mode && is_type_in_typecache(attacking_item, GLOB.rockworm_gems))
		visible_message(span_notice("[user] próbuje nakarmić [src], ale robak tego nie chce!"))
		return
	return ..()

/mob/living/basic/mining/rockworm/proc/on_pre_eat(datum/source, atom/food, mob/feeder, list/effect_mult)
	SIGNAL_HANDLER
	if(feeder && tamed)
		visible_message(span_notice("[feeder] próbuje nakarmić [src], ale robak wydaje się najedzony..."))
		return COMSIG_MOB_CANCEL_EAT

/mob/living/basic/mining/rockworm/proc/on_ate(datum/source, atom/food, mob/feeder)
	SIGNAL_HANDLER
	eaten++
	if(eaten >= rocks_per_gem && !client && vomit?.IsAvailable())
		var/list/landing = list()
		for(var/turf/open/place in view(4, src))
			if(!is_blocked_turf(place, exclude_mobs = TRUE))
				landing += place
		INVOKE_ASYNC(vomit, TYPE_PROC_REF(/datum/action, Trigger), NONE, length(landing) ? pick(landing) : get_turf(src))

/// Oswojenie karmieniem z ręki: już nie oddaje
/mob/living/basic/mining/rockworm/tamed(mob/living/tamer, obj/item/food)
	tamed = TRUE
	RemoveElement(/datum/element/ai_retaliate)
	ai_controller?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	ai_controller?.clear_blackboard_key(BB_BASIC_MOB_RETALIATE_LIST)
	visible_message(span_notice("[src] zjada [food] ze smakiem i wydaje się łagodniejszy!"))
	INVOKE_ASYNC(src, PROC_REF(manual_emote), "beka.")

/// Głaskanie oswojonego przełącza szukanie rudy
/mob/living/basic/mining/rockworm/attack_hand(mob/living/carbon/human/user)
	if(tamed && stat == CONSCIOUS && !user.combat_mode && ai_controller)
		var/seek = !ai_controller.blackboard[BB_ROCKWORM_NO_SEEK]
		ai_controller.set_blackboard_key(BB_ROCKWORM_NO_SEEK, seek)
		if(seek)
			visible_message(span_notice("[user] klepie [src] po grzbiecie. Robak przestaje szukać rudy!"))
		else
			visible_message(span_notice("[user] potrząsa [src], budząc jego głód!"))
	return ..()

/// Klejnoty, które robak wymiotuje i których sam nie je
GLOBAL_LIST_INIT(rockworm_gems, typecacheof(list(/obj/item/stack/ore/diamond, /obj/item/stack/ore/bluespace_crystal, /obj/item/stack/ore/titanium)))

/// Wymiot klejnotu po zjedzeniu 10 kawałków rudy
/datum/action/cooldown/mob_cooldown/rockworm_vomit
	name = "Zwróć klejnot"
	desc = "Wymiotuje klejnotem, kiedy zjesz dość rudy."
	icon_icon = 'aquila/icons/planets/fauna/pustynia/robak_skalny.dmi'
	button_icon_state = "rockworm"
	cooldown_time = 30 SECONDS
	shared_cooldown = NONE

/datum/action/cooldown/mob_cooldown/rockworm_vomit/Activate(atom/target)
	var/mob/living/basic/mining/rockworm/worm = owner
	if(istype(worm))
		if(worm.eaten < worm.rocks_per_gem)
			worm.balloon_alert(worm, "za mało zjedzonej rudy!")
			return FALSE
		worm.eaten -= worm.rocks_per_gem
	var/gem_type = pick(/obj/item/stack/ore/diamond, /obj/item/stack/ore/bluespace_crystal, /obj/item/stack/ore/titanium)
	var/obj/item/gem = new gem_type(get_turf(owner))
	owner.visible_message(span_danger("<b>[owner] wymiotuje [gem]!</b>"))
	playsound(owner, 'sound/effects/splat.ogg', 50, TRUE)
	if(target && get_turf(target) != get_turf(owner))
		gem.throw_at(target, 4, 2, owner)
	StartCooldown()
	return TRUE

/datum/ai_controller/basic_controller/rockworm
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
	)
	ai_movement = /datum/ai_movement/basic_avoidance
	idle_behavior = /datum/idle_behavior/idle_random_walk
	planning_subtrees = list(
		/datum/ai_planning_subtree/escape_captivity,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/find_food/rockworm,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/datum/ai_planning_subtree/find_food/rockworm

/datum/ai_planning_subtree/find_food/rockworm/SelectBehaviors(datum/ai_controller/controller, delta_time)
	if(controller.blackboard_key_exists(BB_BASIC_MOB_CURRENT_TARGET) || controller.blackboard[BB_ROCKWORM_NO_SEEK])
		return
	controller.queue_behavior(/datum/ai_behavior/find_and_set/in_list/rockworm_ore, BB_BASIC_MOB_CURRENT_TARGET, controller.blackboard[BB_BASIC_FOODS], 5)

/// Goon seek_food_target(): piasek zawsze, inne rudy z szansą 30%, po jednym kawałku z kafelka
/datum/ai_behavior/find_and_set/in_list/rockworm_ore

/datum/ai_behavior/find_and_set/in_list/rockworm_ore/search_tactic(datum/ai_controller/controller, locate_paths, search_range = 5)
	var/list/found = list()
	var/list/seen_turfs = list()
	for(var/obj/item/stack/ore/ore in view(search_range, controller.pawn))
		if(!isturf(ore.loc) || seen_turfs[ore.loc] || !is_type_in_typecache(ore, locate_paths))
			continue
		if(!istype(ore, /obj/item/stack/ore/glass) && !prob(30))
			continue
		seen_turfs[ore.loc] = TRUE
		found += ore
	if(length(found))
		return pick(found)

#undef BB_ROCKWORM_NO_SEEK
