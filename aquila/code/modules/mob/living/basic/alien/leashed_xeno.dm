// AQUILA: xenomorph on a leash, idea of cmss13-devs/cmss13#11199 ("Xenomorph Control Headset", open PR; no code taken).
// An alien embryo taken out of its host grows in the science incubator into a mindless, obedient hunter with a control
// headset on its head. A pair of control headphones (the first wearer becomes the owner) gives it pet commands: follow,
// stay, attack a pointed target, go back to the incubator. Not part of the hive: no xenomorph faction, no eggs, no weeds,
// no infection, no ghost role and no sentience potion. When its headset breaks (EMP, a heavy hit) or the owner dies or
// loses the headphones, it turns feral and hunts everything. Admins switch the incubation off with "Toggle Xeno Incubation".

/// Whether science incubators may grow leashed xenomorphs (admin verb "Toggle Xeno Incubation")
GLOBAL_VAR_INIT(leashed_xenos_allowed, TRUE)
/// Every leashed xenomorph, tame or turned feral, so admins can remove them in one go
GLOBAL_LIST_EMPTY(leashed_xenos)

/// The faction of a feral leashed xenomorph: nobody else has it, so it hunts everyone, other xenomorphs included
#define FACTION_FERAL_XENO "feral_leashed_xeno"
/// Chance that a hit of at least LEASHED_XENO_HEADSET_HIT damage breaks the control headset
#define LEASHED_XENO_HEADSET_BREAK_CHANCE 10
#define LEASHED_XENO_HEADSET_HIT 10

/mob/living/basic/alien/leashed
	name = "posłuszny ksenomorf"
	desc = "Łowca obcych wyhodowany bez roju. Na głowie ma przyczepioną słuchawkę kontrolną, przez którą słucha rozkazów."
	faction = list("leashed_xeno") // Its own: humans are "neutral", which would make the attack command refuse them
	gold_core_spawnable = NO_SPAWN
	sentience_type = SENTIENCE_BOSS
	discovery_points = 0
	unique_name = FALSE
	ai_controller = /datum/ai_controller/basic_controller/alien/leashed
	/// Whether the control headset on its head still works; broken means feral
	var/control_headset_intact = TRUE
	/// Turned feral: hunts everything and takes no commands
	var/feral = FALSE
	/// The control headphones that command it
	var/datum/weakref/control_remote
	/// Where it goes back to on the "Wróć" command (the incubator it hatched from)
	var/datum/weakref/home_turf
	/// Commands it takes from the owner of the headphones
	var/static/list/leashed_commands = list(
		/datum/pet_command/idle,
		/datum/pet_command/follow,
		/datum/pet_command/attack,
		/datum/pet_command/leashed_xeno_return,
	)

/mob/living/basic/alien/leashed/Initialize(mapload)
	. = ..()
	GLOB.leashed_xenos += src
	AddElement(/datum/element/ai_retaliate)
	AddComponent(/datum/component/obeys_commands, leashed_commands)
	home_turf = WEAKREF(get_turf(src))
	update_appearance()

/mob/living/basic/alien/leashed/Destroy()
	GLOB.leashed_xenos -= src
	var/obj/item/clothing/ears/headphones/xeno_control/remote = control_remote?.resolve()
	if(remote?.linked_xeno?.resolve() == src)
		remote.linked_xeno = null
	control_remote = null
	return ..()

/mob/living/basic/alien/leashed/examine(mob/user)
	. = ..()
	if(feral)
		. += span_danger("Słuchawka kontrolna nie działa. Jest dziki!")
	else
		. += span_notice("Słuchawka kontrolna mruga na zielono.")

/mob/living/basic/alien/leashed/update_overlays()
	. = ..()
	if(!control_headset_intact)
		return
	var/mutable_appearance/headset = mutable_appearance('icons/obj/radio.dmi', "sci_headset")
	headset.transform = matrix(0.5, 0, 4, 0, 0.5, 8)
	. += headset

/// Links the control headphones that command it
/mob/living/basic/alien/leashed/proc/link_remote(obj/item/clothing/ears/headphones/xeno_control/remote)
	control_remote = WEAKREF(remote)
	remote.linked_xeno = WEAKREF(src)

/mob/living/basic/alien/leashed/Life(seconds, times_fired)
	. = ..()
	if(stat != DEAD)
		check_leash()

/**
 * Turns it feral if the leash is gone: the headset broke, the headphones are gone, or their owner died or
 * no longer carries them. Returns TRUE while it stays obedient.
 */
/mob/living/basic/alien/leashed/proc/check_leash()
	if(feral)
		return FALSE
	if(!control_headset_intact)
		go_feral()
		return FALSE
	var/obj/item/clothing/ears/headphones/xeno_control/remote = control_remote?.resolve()
	if(QDELETED(remote))
		go_feral()
		return FALSE
	if(!remote.owner_ref) // Nobody put them on yet, so nobody can lose them
		return TRUE
	var/mob/living/owner = remote.owner_ref.resolve()
	if(QDELETED(owner) || owner.stat == DEAD || !(remote in owner.GetAllContents()))
		go_feral()
		return FALSE
	return TRUE

/// The control headset sparks and breaks, and it turns feral
/mob/living/basic/alien/leashed/proc/break_control_headset()
	if(!control_headset_intact)
		return
	control_headset_intact = FALSE
	do_sparks(3, FALSE, src)
	visible_message(span_danger("Słuchawka kontrolna na głowie [src] iskrzy i pęka!"))
	update_appearance()
	go_feral()

/// Loses the leash for good: no friends, no commands, the plain hunter AI and a faction of its own
/mob/living/basic/alien/leashed/proc/go_feral()
	if(feral)
		return
	feral = TRUE
	name = "zdziczały ksenomorf"
	desc = "Łowca obcych wyhodowany bez roju. Jego słuchawka kontrolna zamilkła i nic go już nie powstrzymuje."
	if(stat != DEAD)
		visible_message(span_danger("[src] wydaje przeraźliwy syk i rzuca się na wszystko wokół!"))
	var/list/friends = ai_controller?.blackboard[BB_FRIENDS_LIST]
	for(var/mob/living/friend as anything in friends?.Copy()) // unfriend() takes them off this very list
		unfriend(friend)
	qdel(GetComponent(/datum/component/obeys_commands))
	faction = list(FACTION_FERAL_XENO)
	QDEL_NULL(ai_controller)
	ai_controller = new /datum/ai_controller/basic_controller/alien(src)
	var/obj/item/clothing/ears/headphones/xeno_control/remote = control_remote?.resolve()
	if(remote)
		remote.linked_xeno = null
		remote.desc = "[initial(remote.desc)] Słuchawki szumią: połączenie z ksenomorfem zostało zerwane."
	control_remote = null
	log_game("A leashed xenomorph [key_name(src)] turned feral at [AREACOORD(src)].")
	message_admins("Posłuszny ksenomorf zdziczał: [ADMIN_VERBOSEJMP(src)].")

/mob/living/basic/alien/leashed/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		return
	if(severity == EMP_HEAVY || prob(50))
		break_control_headset()

/mob/living/basic/alien/leashed/adjust_health(amount, updating_health = TRUE, forced = FALSE)
	. = ..()
	if(amount >= LEASHED_XENO_HEADSET_HIT && stat != DEAD && prob(LEASHED_XENO_HEADSET_BREAK_CHANCE))
		break_control_headset()

/// Takes pet commands and bites back, but hunts nothing by itself; it smashes no doors on the way
/datum/ai_controller/basic_controller/alien/leashed
	ai_traits = PASSIVE_AI_FLAGS
	idle_behavior = null
	blackboard = list(
		BB_TARGETING_STRATEGY = /datum/targeting_strategy/basic,
		BB_PET_TARGETING_STRATEGY = /datum/targeting_strategy/basic/not_friends,
	)
	planning_subtrees = list(
		/datum/ai_planning_subtree/pet_planning,
		/datum/ai_planning_subtree/target_retaliate,
		/datum/ai_planning_subtree/basic_melee_attack_subtree,
	)

/**
 * # Pet Command: Go back
 * Walks back to the incubator it hatched from (or to the commander, if there is no such place) and waits there
 */
/datum/pet_command/leashed_xeno_return
	command_name = "Wróć"
	command_desc = "Każ ksenomorfowi wrócić do inkubatora i tam czekać."
	radial_icon_state = "move"
	speech_commands = list("wróć", "wroc", "do inkubatora", "return", "go back")
	command_feedback = "zawraca"

/datum/pet_command/leashed_xeno_return/set_command_active(mob/living/parent, mob/living/commander, radial_command = FALSE)
	. = ..()
	var/mob/living/basic/alien/leashed/xeno = parent
	var/turf/home = istype(xeno) ? xeno.home_turf?.resolve() : null
	set_command_target(parent, home || get_turf(commander))

/datum/pet_command/leashed_xeno_return/execute_action(datum/ai_controller/controller)
	if(controller.blackboard_key_exists(BB_CURRENT_PET_TARGET))
		controller.queue_behavior(/datum/ai_behavior/travel_towards/stop_on_arrival, BB_CURRENT_PET_TARGET)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/pet_command/leashed_xeno_return/retrieve_command_text(atom/living_pet, atom/target)
	return "daje znak [living_pet], żeby wrócił!"

/**
 * The control headphones of one leashed xenomorph. The first one to wear them becomes their owner: while worn they make
 * the xenomorph obey (speech, pointing, Alt+click menu). If the owner dies or no longer carries them, it turns feral.
 */
/obj/item/clothing/ears/headphones/xeno_control
	name = "słuchawki sterujące ksenomorfem"
	desc = "Para słuchawek połączona ze słuchawką kontrolną jednego ksenomorfa. Kto pierwszy je założy, ten wydaje rozkazy: nie gub ich i nie daj się zabić."
	actions_types = list()
	headphones_on = TRUE
	slot_flags = ITEM_SLOT_EARS
	custom_price = null
	/// The leashed xenomorph these command
	var/datum/weakref/linked_xeno
	/// The first wearer, the only one the xenomorph obeys
	var/datum/weakref/owner_ref

/obj/item/clothing/ears/headphones/xeno_control/Destroy()
	var/mob/living/basic/alien/leashed/xeno = linked_xeno?.resolve()
	linked_xeno = null
	owner_ref = null
	. = ..()
	xeno?.check_leash()

/obj/item/clothing/ears/headphones/xeno_control/examine(mob/user)
	. = ..()
	var/mob/living/owner_mob = owner_ref?.resolve()
	if(owner_mob)
		. += span_notice("Przypisane do: [owner_mob.real_name].")
	else
		. += span_notice("Nikt ich jeszcze nie założył.")

/obj/item/clothing/ears/headphones/xeno_control/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	if(slot != ITEM_SLOT_EARS || !isliving(user))
		return
	var/mob/living/basic/alien/leashed/xeno = linked_xeno?.resolve()
	if(!xeno || xeno.feral)
		return
	if(!owner_ref)
		owner_ref = WEAKREF(user)
		to_chat(user, span_notice("Słuchawki rozpoznają twój głos. [xeno] słucha teraz twoich rozkazów."))
	if(owner_ref.resolve() != user)
		to_chat(user, span_warning("Słuchawki nie rozpoznają twojego głosu."))
		return
	xeno.befriend(user)

/obj/item/clothing/ears/headphones/xeno_control/dropped(mob/user, silent = FALSE)
	. = ..()
	var/mob/living/basic/alien/leashed/xeno = linked_xeno?.resolve()
	if(xeno && isliving(user))
		xeno.unfriend(user)

/**
 * Incubator: an alien embryo cut off from the hive grows here into an obedient xenomorph with control headphones
 */
/obj/machinery/xeno_incubator
	name = "inkubator zarodków"
	desc = "Ogrzewana komora z pożywką. Zarodek obcego wyjęty z nosiciela dorasta tu bez roju i wychodzi jako posłuszny ksenomorf ze słuchawką kontrolną."
	icon = 'icons/obj/machines/cloning.dmi'
	icon_state = "pod_0"
	density = TRUE
	use_power = IDLE_POWER_USE
	idle_power_usage = 50
	active_power_usage = 1000
	circuit = /obj/item/circuitboard/machine/xeno_incubator
	processing_flags = START_PROCESSING_MANUALLY
	/// The embryo growing inside
	var/obj/item/organ/body_egg/alien_embryo/embryo
	/// How long it has grown, in deciseconds (it only grows while powered)
	var/incubation_progress = 0
	/// How long an embryo needs to grow
	var/incubation_time = 3 MINUTES

/obj/machinery/xeno_incubator/Destroy()
	QDEL_NULL(embryo) // A half-grown embryo dies with the machine
	return ..()

/obj/machinery/xeno_incubator/RefreshParts()
	var/bin_rating = 0
	for(var/obj/item/stock_parts/matter_bin/bin in component_parts)
		bin_rating += bin.rating
	// 3 minutes with a basic matter bin, 1.5 minutes with a bluespace one
	incubation_time = max(1.5 MINUTES, 3 MINUTES - (bin_rating - 1) * 30 SECONDS)

/obj/machinery/xeno_incubator/update_icon_state()
	if(panel_open)
		icon_state = "pod_0_maintenance"
	else
		icon_state = embryo ? "pod_1" : "pod_0"
	return ..()

/obj/machinery/xeno_incubator/examine(mob/user)
	. = ..()
	if(!GLOB.leashed_xenos_allowed)
		. += span_warning("Inkubacja jest wyłączona przez dowództwo.")
	if(embryo)
		. += span_notice("W środku rośnie zarodek: [round(incubation_progress / incubation_time * 100)]% inkubacji.")
	else
		. += span_notice("Komora jest pusta. Włóż do niej zarodek obcego wyjęty z nosiciela.")

/obj/machinery/xeno_incubator/attackby(obj/item/item, mob/user, params)
	if(!embryo && default_deconstruction_screwdriver(user, "pod_0_maintenance", "pod_0", item))
		return
	if(!embryo && default_deconstruction_crowbar(item))
		return
	if(istype(item, /obj/item/organ/body_egg/alien_embryo))
		insert_embryo(item, user)
		return
	return ..()

/obj/machinery/xeno_incubator/wrench_act(mob/living/user, obj/item/tool)
	. = ..()
	if(embryo)
		return
	default_unfasten_wrench(user, tool)
	return TOOL_ACT_TOOLTYPE_SUCCESS

/// Puts an embryo in and starts growing it. Returns TRUE on success.
/obj/machinery/xeno_incubator/proc/insert_embryo(obj/item/organ/body_egg/alien_embryo/new_embryo, mob/user)
	if(embryo)
		if(user)
			balloon_alert(user, "już zajęty!")
		return FALSE
	if(panel_open || !is_operational)
		if(user)
			balloon_alert(user, "nie działa!")
		return FALSE
	if(!GLOB.leashed_xenos_allowed)
		if(user)
			balloon_alert(user, "inkubacja wyłączona!")
		return FALSE
	if(new_embryo.owner)
		return FALSE
	if(user && !user.transferItemToLoc(new_embryo, src))
		return FALSE
	if(!user)
		new_embryo.forceMove(src)
	embryo = new_embryo
	incubation_progress = 0
	use_power = ACTIVE_POWER_USE
	begin_processing()
	update_appearance()
	if(user)
		visible_message(span_notice("[user] wkłada [new_embryo] do [src]. Komora wypełnia się ciepłą pożywką."))
		log_game("[key_name(user)] started growing a leashed xenomorph at [AREACOORD(src)].")
	return TRUE

/obj/machinery/xeno_incubator/process(delta_time)
	if(!embryo)
		return PROCESS_KILL
	if(!is_operational || !GLOB.leashed_xenos_allowed)
		return
	incubation_progress += delta_time SECONDS
	if(incubation_progress >= incubation_time)
		finish_incubation()
		return PROCESS_KILL

/// The embryo hatches: an obedient xenomorph and its control headphones come out. Returns the xenomorph.
/obj/machinery/xeno_incubator/proc/finish_incubation()
	if(!embryo)
		return
	QDEL_NULL(embryo)
	incubation_progress = 0
	use_power = IDLE_POWER_USE
	end_processing()
	update_appearance()
	var/turf/exit = get_turf(src)
	var/mob/living/basic/alien/leashed/xeno = new(exit)
	var/obj/item/clothing/ears/headphones/xeno_control/remote = new(exit)
	xeno.link_remote(remote)
	playsound(src, 'sound/voice/hiss2.ogg', 50, TRUE)
	visible_message("<span class='alertalien'>Komora [src] otwiera się z sykiem: wychodzi z niej [xeno] ze słuchawką kontrolną na głowie!</span>")
	log_game("A leashed xenomorph hatched at [AREACOORD(src)].")
	message_admins("Z inkubatora wyszedł posłuszny ksenomorf: [ADMIN_VERBOSEJMP(xeno)]. Wyłączenie: Toggle Xeno Incubation.")
	return xeno

/obj/item/circuitboard/machine/xeno_incubator
	name = "inkubator zarodków (płytka maszyny)"
	icon_state = "science"
	build_path = /obj/machinery/xeno_incubator
	req_components = list(
		/obj/item/stock_parts/matter_bin = 1,
		/obj/item/stock_parts/scanning_module = 1,
		/obj/item/stack/sheet/glass = 2,
		/obj/item/stack/cable_coil = 2,
	)

/datum/design/board/xeno_incubator
	name = "Projekt maszyny (inkubator zarodków)"
	desc = "Płytka inkubatora, w którym zarodek obcego wyjęty z nosiciela wyrasta na posłusznego ksenomorfa."
	id = "xeno_incubator"
	build_path = /obj/item/circuitboard/machine/xeno_incubator
	category = list("Research Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SCIENCE

// dopisane, żeby zmiany upstreamu w tym węźle nadal działały
/datum/techweb_node/adv_biotech/New()
	. = ..()
	design_ids += "xeno_incubator"

/world/AVerbsAdmin()
	. = ..()
	. += /client/proc/toggle_xeno_incubation

/// Switches the leashed xenomorph incubation off (or back on) and can remove the leashed xenomorphs already out
/client/proc/toggle_xeno_incubation()
	set category = "Admin.Game"
	set name = "Toggle Xeno Incubation"
	set desc = "Włącza lub wyłącza hodowlę posłusznych ksenomorfów w inkubatorach nauki."
	if(!check_rights(R_ADMIN))
		return
	GLOB.leashed_xenos_allowed = !GLOB.leashed_xenos_allowed
	var/state = GLOB.leashed_xenos_allowed ? "włącza" : "wyłącza"
	message_admins("[key_name_admin(usr)] [state] inkubację posłusznych ksenomorfów.")
	log_admin("[key_name(usr)] [GLOB.leashed_xenos_allowed ? "enabled" : "disabled"] leashed xenomorph incubation.")
	if(GLOB.leashed_xenos_allowed || !length(GLOB.leashed_xenos))
		return
	if(alert(usr, "Usunąć też [length(GLOB.leashed_xenos)] istniejących posłusznych i zdziczałych ksenomorfów?", "Inkubacja ksenomorfów", "Tak", "Nie") != "Tak")
		return
	var/removed = length(GLOB.leashed_xenos)
	for(var/mob/living/basic/alien/leashed/xeno as anything in GLOB.leashed_xenos.Copy())
		qdel(xeno)
	message_admins("[key_name_admin(usr)] usuwa [removed] ksenomorfów z inkubatorów.")
	log_admin("[key_name(usr)] removed [removed] leashed xenomorphs.")

#undef FACTION_FERAL_XENO
#undef LEASHED_XENO_HEADSET_BREAK_CHANCE
#undef LEASHED_XENO_HEADSET_HIT
