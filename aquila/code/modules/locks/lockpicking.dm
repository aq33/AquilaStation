// AQUILA - wytrychy z minigrą myszą. Port pomysłu i grafiki z Mojave Sun (Mojave-Sun/mojave-sun-13):
// kod mojave/code/modules/locks/lockpicking.dm (AGPL-3.0), ikony mojave/icons/hud/lockpicking.dmi i dźwięki
// mojave/sound/ms13effects/lockpicking/ (CC BY-NC-SA 3.0, katalog mojave/ według README repozytorium).
// Ikony przycięte do aquila/icons/hud/lockpicking.dmi (plus własne tło z krzyżykiem), dźwięki w aquila/sound/lockpicking/.
//
// Wytrych w ręce i śrubokręt (naprężacz) w drugiej, klik w zamknięty zamek otwiera na środku ekranu zamek z wytrychem.
// Ruch myszy nad zamkiem ustawia kąt wytrycha, przytrzymany przycisk myszy obraca zamek, puszczony cofa. Im dalej wytrych
// od wylosowanego właściwego ułożenia, tym wcześniej zamek stawia opór i odskakuje. Zamek obrócony o 90° jest otwarty.
// Minigra czyta surowe przyciski myszy klienta, a kliknięcia w świat w tym czasie są blokowane, więc działa tak samo
// w combat mode i na intencjach. Wyjście: krzyżyk w rogu ekranu, prawy przycisk (combat mode), ruch postaci,
// upuszczenie wytrycha albo naprężacza.
// Cel sam mówi, czy i jak trudno go otworzyć (lockpick_difficulty) i co się dzieje po sukcesie (lockpick_open):
// zamykane szafki i skrzynie, kajdanki (opór z wytrychem przy sobie albo ktoś obok), kraty celi (cell_bars.dm).
// Różnice względem Mojave: bez elementu i flag zamków (cel odpowiada procką), sukces tylko bez oporu (w Mojave zamek
// otwierał się przy 90° nawet z oporem), zegar chodzi tylko w czasie obracania i cofania, zwykły wytrych nie bierze
// zamków klasy mistrzowskiej (do tego zestaw wytrychów z uplinku), bez rozmycia całego ekranu z pełnym przyciemnieniem.

/// Środek zamka w ikonie ekranu minigry (352x288, piksele od lewego dolnego rogu)
#define LOCKPICK_HUD_PIVOT_X 176
#define LOCKPICK_HUD_PIVOT_Y 144
/// Krzyżyk zamykający w prawym górnym rogu ikony
#define LOCKPICK_HUD_EXIT_MIN_X 322
#define LOCKPICK_HUD_EXIT_MAX_X 346
#define LOCKPICK_HUD_EXIT_MIN_Y 258
#define LOCKPICK_HUD_EXIT_MAX_Y 283

/// Trwające otwieranie (gracz -> minigra)
GLOBAL_LIST_EMPTY(lockpicking_by_user)
/// Otwierane zamki (cel -> minigra), żeby dwie osoby nie dłubały w jednym
GLOBAL_LIST_EMPTY(lockpicking_by_target)

GLOBAL_LIST_INIT(lockpicking_tension_sounds, list(
	'aquila/sound/lockpicking/lockpick_tension_1.ogg', 'aquila/sound/lockpicking/lockpick_tension_2.ogg',
	'aquila/sound/lockpicking/lockpick_tension_3.ogg', 'aquila/sound/lockpicking/lockpick_tension_4.ogg',
	'aquila/sound/lockpicking/lockpick_tension_5.ogg', 'aquila/sound/lockpicking/lockpick_tension_6.ogg',
	'aquila/sound/lockpicking/lockpick_tension_7.ogg', 'aquila/sound/lockpicking/lockpick_tension_8.ogg',
	'aquila/sound/lockpicking/lockpick_tension_9.ogg', 'aquila/sound/lockpicking/lockpick_tension_10.ogg',
	'aquila/sound/lockpicking/lockpick_tension_11.ogg', 'aquila/sound/lockpicking/lockpick_tension_12.ogg',
))

GLOBAL_LIST_INIT(lockpicking_turn_sounds, list(
	'aquila/sound/lockpicking/lockpick_cylinderturn_1.ogg', 'aquila/sound/lockpicking/lockpick_cylinderturn_2.ogg',
	'aquila/sound/lockpicking/lockpick_cylinderturn_3.ogg', 'aquila/sound/lockpicking/lockpick_cylinderturn_4.ogg',
	'aquila/sound/lockpicking/lockpick_cylinderturn_5.ogg', 'aquila/sound/lockpicking/lockpick_cylinderturn_6.ogg',
	'aquila/sound/lockpicking/lockpick_cylinderturn_7.ogg', 'aquila/sound/lockpicking/lockpick_cylinderturn_8.ogg',
))

/// Nazwa klasy zamka do opisów
/proc/lockpick_difficulty_name(difficulty)
	if(difficulty <= LOCKPICK_DIFFICULTY_MASTER)
		return "mistrzowski"
	if(difficulty <= LOCKPICK_DIFFICULTY_EXPERT)
		return "ekspercki"
	if(difficulty <= LOCKPICK_DIFFICULTY_STANDARD)
		return "zwykły"
	return "prosty"

/// Trudność zamka dla wytrycha (LOCKPICK_DIFFICULTY_*) albo null, gdy nie ma tu czego otwierać
/atom/proc/lockpick_difficulty(mob/living/user)
	return null

/// Wytrych pokonał zamek
/atom/proc/lockpick_open(mob/living/user)
	return

/datum/lockpicking
	var/mob/living/user
	var/atom/target
	var/obj/item/lockpick/lockpick
	/// Naprężacz w drugiej ręce (null przy zestawie wytrychów i własnych kajdankach)
	var/obj/item/wedge
	/// Tolerancja w stopniach (LOCKPICK_DIFFICULTY_*)
	var/difficulty = LOCKPICK_DIFFICULTY_STANDARD
	/// Właściwe ułożenie wytrycha (1-179°)
	var/sweet_spot = 90
	/// Kąt wytrycha ustawiany myszą (1-179°, 90 = pionowo)
	var/pick_angle = 90
	/// Obrót zamka (0-90°)
	var/lock_angle = 0
	/// Przycisk myszy wciśnięty
	var/turning = FALSE
	var/processing = FALSE
	var/finished = FALSE
	/// Kiedy może zagrać kolejny dźwięk obracania
	var/next_turn_sound = 0
	var/atom/movable/screen/lockpicking/hud
	var/client/owner_client

/datum/lockpicking/New(mob/living/new_user, atom/new_target, obj/item/lockpick/new_pick, obj/item/new_wedge, new_difficulty)
	user = new_user
	target = new_target
	lockpick = new_pick
	wedge = new_wedge
	difficulty = new_difficulty
	sweet_spot = rand(1, 179)

/datum/lockpicking/Destroy(force)
	STOP_PROCESSING(SSfastprocess, src)
	if(GLOB.lockpicking_by_user[user] == src)
		GLOB.lockpicking_by_user -= user
	if(GLOB.lockpicking_by_target[target] == src)
		GLOB.lockpicking_by_target -= target
	if(owner_client)
		UnregisterSignal(owner_client, list(COMSIG_CLIENT_MOUSEDOWN, COMSIG_CLIENT_MOUSEUP))
		var/atom/movable/plane_master_controller/game_controller = user?.hud_used?.plane_master_controllers[PLANE_MASTERS_GAME] // ten sam HUD, do którego dodano filtr
		game_controller?.remove_filter("lockpicking_blur")
		owner_client = null
	if(user)
		UnregisterSignal(user, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_LOGOUT, COMSIG_MOB_STATCHANGE, COMSIG_MOB_CLICKON, COMSIG_PARENT_QDELETING))
	if(target && target != user)
		UnregisterSignal(target, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))
	if(lockpick)
		UnregisterSignal(lockpick, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING))
	if(wedge)
		UnregisterSignal(wedge, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING))
	QDEL_NULL(hud)
	user = null
	target = null
	lockpick = null
	wedge = null
	return ..()

/// Zaczyna otwieranie: sygnały, ekran z zamkiem (gdy gracz ma klienta), dźwięk
/datum/lockpicking/proc/start()
	GLOB.lockpicking_by_user[user] = src
	GLOB.lockpicking_by_target[target] = src
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(interrupt))
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(interrupt))
	RegisterSignal(user, COMSIG_PARENT_QDELETING, PROC_REF(interrupt))
	RegisterSignal(user, COMSIG_MOB_STATCHANGE, PROC_REF(on_stat_change))
	RegisterSignal(user, COMSIG_MOB_CLICKON, PROC_REF(block_click))
	if(target != user)
		RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(interrupt))
		if(ismovable(target))
			RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(interrupt))
	RegisterSignal(lockpick, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING), PROC_REF(interrupt))
	if(wedge)
		RegisterSignal(wedge, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING), PROC_REF(interrupt))
	playsound(user, 'aquila/sound/lockpicking/lockpick_enter.ogg', 50, TRUE)
	if(target == user)
		user.visible_message(span_warning("[user] grzebie czymś przy swoich kajdankach."), ignored_mobs = user)
	else
		user.visible_message(span_warning("[user] grzebie wytrychem w zamku: [target]."), ignored_mobs = user)
	to_chat(user, span_notice("Wkładasz wytrych w zamek ([lockpick_difficulty_name(difficulty)]). Ruszaj myszą nad zamkiem, by szukać właściwego ułożenia wytrycha, i przytrzymaj przycisk myszy, by obracać zamek. Gdy zamek stawia opór, przesuń wytrych. Krzyżyk w rogu albo prawy przycisk kończy."))
	if(!user.client)
		return
	owner_client = user.client
	RegisterSignal(owner_client, COMSIG_CLIENT_MOUSEDOWN, PROC_REF(on_mouse_down))
	RegisterSignal(owner_client, COMSIG_CLIENT_MOUSEUP, PROC_REF(on_mouse_up))
	hud = new
	hud.prepare(src, owner_client)
	var/atom/movable/plane_master_controller/game_controller = user.hud_used?.plane_master_controllers[PLANE_MASTERS_GAME]
	game_controller?.add_filter("lockpicking_blur", 1, gauss_blur_filter(2))

/// Przerwanie z dowolnego powodu (ruch, upuszczenie narzędzia, wylogowanie)
/datum/lockpicking/proc/interrupt()
	SIGNAL_HANDLER
	if(finished || QDELETED(src))
		return
	finished = TRUE
	if(user)
		to_chat(user, span_notice("Wyjmujesz wytrych z zamka."))
	qdel(src)

/datum/lockpicking/proc/on_stat_change(mob/living/source, new_stat)
	SIGNAL_HANDLER
	if(new_stat != CONSCIOUS)
		interrupt()

/// Kliknięcia w świat w czasie otwierania nic nie robią (oględziny Shiftem zostają)
/datum/lockpicking/proc/block_click(mob/living/source, atom/clicked, list/modifiers)
	SIGNAL_HANDLER
	if(LAZYACCESS(modifiers, SHIFT_CLICK))
		return
	return COMSIG_MOB_CANCEL_CLICKON

/datum/lockpicking/proc/on_mouse_down(client/source, object, location, control, params)
	SIGNAL_HANDLER
	var/list/modifiers = params2list(params)
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		interrupt()
		return
	if(LAZYACCESS(modifiers, MIDDLE_CLICK))
		return
	if(hud && object == hud)
		var/icon_x = text2num(LAZYACCESS(modifiers, ICON_X))
		var/icon_y = text2num(LAZYACCESS(modifiers, ICON_Y))
		if(ISINRANGE(icon_x, LOCKPICK_HUD_EXIT_MIN_X, LOCKPICK_HUD_EXIT_MAX_X) && ISINRANGE(icon_y, LOCKPICK_HUD_EXIT_MIN_Y, LOCKPICK_HUD_EXIT_MAX_Y))
			interrupt()
			return
	turning = TRUE
	start_processing()

/datum/lockpicking/proc/on_mouse_up(client/source, object, location, control, params)
	SIGNAL_HANDLER
	turning = FALSE

/datum/lockpicking/proc/start_processing()
	if(processing)
		return
	processing = TRUE
	START_PROCESSING(SSfastprocess, src)

/// Kąt wytrycha z pozycji myszy nad ekranem zamka. Ekran zmienia się tylko, gdy kąt zmieni się o pełny stopień.
/datum/lockpicking/proc/aim_at(icon_x, icon_y)
	var/new_angle = clamp(round(ATAN2(icon_x - LOCKPICK_HUD_PIVOT_X, max(icon_y - LOCKPICK_HUD_PIVOT_Y, 1))), 1, 179)
	if(new_angle == pick_angle)
		return
	pick_angle = new_angle
	hud?.show_pick(pick_angle)

/datum/lockpicking/process(delta_time)
	if(finished)
		return PROCESS_KILL
	if(!still_valid())
		interrupt()
		return PROCESS_KILL
	tick()

/// Czy dalej da się otwierać (sprawdzane co tick, tylko w czasie obracania)
/datum/lockpicking/proc/still_valid()
	if(QDELETED(user) || QDELETED(target) || QDELETED(lockpick))
		return FALSE
	if(user.stat != CONSCIOUS || HAS_TRAIT(user, TRAIT_INCAPACITATED))
		return FALSE
	if(target != user && !user.Adjacent(target))
		return FALSE
	if(lockpick.loc != user && lockpick.loc?.loc != user)
		return FALSE
	if(wedge && wedge.loc != user)
		return FALSE
	return !isnull(target.lockpick_difficulty(user))

/// Jeden krok zamka: obrót przy wciśniętym przycisku, cofanie po puszczeniu, odskok przy złym ułożeniu wytrycha
/datum/lockpicking/proc/tick()
	var/old_angle = lock_angle
	lock_angle = clamp(lock_angle + (turning ? LOCKPICK_TURN_STEP : -LOCKPICK_TURN_STEP), 0, LOCKPICK_OPEN_ANGLE)
	var/failing = abs(sweet_spot - pick_angle) * lock_angle / LOCKPICK_OPEN_ANGLE > difficulty
	if(failing)
		lock_angle = max(lock_angle - LOCKPICK_TENSION_KNOCKBACK, 0)
		if(user)
			playsound(user, pick(GLOB.lockpicking_tension_sounds), 40, TRUE)
	else if(lock_angle >= LOCKPICK_OPEN_ANGLE)
		succeed()
		return
	else if(turning && lock_angle > old_angle && user && world.time >= next_turn_sound)
		next_turn_sound = world.time + 0.7 SECONDS
		playsound(user, pick(GLOB.lockpicking_turn_sounds), 30, TRUE)
	if(lock_angle != old_angle || failing)
		hud?.show_lock(lock_angle, failing)
	if(!turning && !lock_angle)
		processing = FALSE
		STOP_PROCESSING(SSfastprocess, src)

/// Zamek otwarty: cel robi swoje, wytrych może pęknąć
/datum/lockpicking/proc/succeed()
	finished = TRUE
	var/mob/living/picker = user
	var/atom/opened = target
	var/obj/item/lockpick/used = lockpick
	qdel(src)
	playsound(opened, 'aquila/sound/lockpicking/lockpicked.ogg', 60, TRUE)
	if(opened == picker)
		picker.visible_message(span_warning("[picker] otwiera wytrychem swoje kajdanki!"), span_notice("Otwierasz wytrychem kajdanki."))
	else
		picker.visible_message(span_warning("[picker] otwiera wytrychem zamek: [opened]."), span_notice("Zamek ustępuje: [opened]."))
	log_game("[key_name(picker)] otworzył wytrychem [opened] w [AREACOORD(opened)]")
	opened.lockpick_open(picker)
	if(!QDELETED(used) && prob(used.break_chance))
		to_chat(picker, span_warning("[capitalize(used.name)] pęka w zamku!"))
		playsound(picker, 'aquila/sound/lockpicking/lockpick_break.ogg', 40, TRUE)
		qdel(used)

/// Ekran minigry: tło z krzyżykiem i obudowa zamka, a w vis_contents obracany zamek, wytrych i naprężacz
/atom/movable/screen/lockpicking
	name = "zamek"
	icon = 'aquila/icons/hud/lockpicking.dmi'
	icon_state = "panel"
	screen_loc = "CENTER-5,CENTER-4"
	plane = ABOVE_HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	appearance_flags = APPEARANCE_UI
	var/datum/lockpicking/game
	var/client/owner_client
	var/atom/movable/screen/lockpicking_part/lock_part
	var/atom/movable/screen/lockpicking_part/pick_part
	var/atom/movable/screen/lockpicking_part/wedge_part

/atom/movable/screen/lockpicking/proc/prepare(datum/lockpicking/new_game, client/new_client)
	game = new_game
	owner_client = new_client
	add_overlay(mutable_appearance(icon, "base"))
	lock_part = new
	lock_part.icon_state = "lock"
	lock_part.layer = layer + 0.1
	pick_part = new
	pick_part.icon_state = "pick"
	pick_part.layer = layer + 0.2
	pick_part.pixel_y = 6
	wedge_part = new
	wedge_part.icon_state = "wedge"
	wedge_part.layer = layer + 0.3
	vis_contents += list(lock_part, pick_part, wedge_part)
	show_pick(game.pick_angle)
	owner_client.screen += src

/atom/movable/screen/lockpicking/Destroy()
	owner_client?.screen -= src
	owner_client = null
	game = null
	vis_contents.Cut()
	QDEL_NULL(lock_part)
	QDEL_NULL(pick_part)
	QDEL_NULL(wedge_part)
	return ..()

/atom/movable/screen/lockpicking/Click(location, control, params)
	return TRUE

/atom/movable/screen/lockpicking/MouseEntered(location, control, params)
	. = ..()
	MouseMove(location, control, params)

/atom/movable/screen/lockpicking/MouseMove(location, control, params)
	if(!game || usr != game.user)
		return
	var/list/modifiers = params2list(params)
	game.aim_at(text2num(LAZYACCESS(modifiers, ICON_X)), text2num(LAZYACCESS(modifiers, ICON_Y)))

/atom/movable/screen/lockpicking/proc/show_pick(angle)
	var/matrix/turned = matrix()
	turned.Turn(90 - angle)
	pick_part.transform = turned

/atom/movable/screen/lockpicking/proc/show_lock(angle, failing)
	var/matrix/turned = matrix()
	turned.Turn(angle)
	animate(lock_part, transform = turned, time = 1)
	animate(wedge_part, transform = turned, pixel_x = -sin(angle) * 8, pixel_y = -cos(angle) * 8 + 8, time = 1)
	animate(pick_part, pixel_x = sin(angle) * 6, pixel_y = cos(angle) * 6, time = failing ? 0 : 1)

/atom/movable/screen/lockpicking_part
	icon = 'aquila/icons/hud/lockpicking.dmi'
	plane = ABOVE_HUD_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = VIS_INHERIT_ID | VIS_INHERIT_PLANE

// Zamykane szafki i skrzynie: trudność według dostępu (zbrojownia mistrzowski, ochrona i dowództwo ekspercki)

/obj/structure/closet/lockpick_difficulty(mob/living/user)
	if(!secure || !locked || broken || opened)
		return null
	gen_access()
	var/list/lock_access = list()
	if(islist(req_access))
		lock_access |= req_access
	if(islist(req_one_access))
		lock_access |= req_one_access
	if(ACCESS_ARMORY in lock_access)
		return LOCKPICK_DIFFICULTY_MASTER
	for(var/access in list(ACCESS_SECURITY, ACCESS_BRIG, ACCESS_HOS, ACCESS_CAPTAIN, ACCESS_HEADS))
		if(access in lock_access)
			return LOCKPICK_DIFFICULTY_EXPERT
	return LOCKPICK_DIFFICULTY_STANDARD

/obj/structure/closet/lockpick_open(mob/living/user)
	locked = FALSE
	update_icon()

/obj/structure/closet/examine(mob/user)
	. = ..()
	if(!(locate(/obj/item/lockpick) in user.held_items))
		return
	var/difficulty = lockpick_difficulty(user)
	if(!isnull(difficulty))
		. += span_notice("Zamek: [lockpick_difficulty_name(difficulty)].")

// Kajdanki: metalowe da się otworzyć wytrychem (opaski, kable, taśma i atrapy nie mają zamka)

/obj/item/restraints/handcuffs/proc/lockpickable()
	return restraint_strength > 0

/mob/living/carbon/lockpick_difficulty(mob/living/user)
	var/obj/item/restraints/handcuffs/cuffs = handcuffed
	if(!istype(cuffs) || !cuffs.lockpickable() || buckled) // przypiętemu clear_cuffs kajdanek nie zdejmie
		return null
	return LOCKPICK_DIFFICULTY_NOVICE

/mob/living/carbon/lockpick_open(mob/living/user)
	if(handcuffed)
		clear_cuffs(handcuffed, FALSE)

/// Wytrych schowany przy sobie (kieszenie, ubranie, buty), którym skuty może dłubać w kajdankach
/mob/living/carbon/proc/hidden_lockpick()
	for(var/obj/item/worn as anything in get_equipped_items(TRUE))
		if(istype(worn, /obj/item/lockpick))
			return worn
		if(istype(worn, /obj/item/clothing/shoes) || istype(worn, /obj/item/clothing/under))
			var/obj/item/lockpick/hidden = locate() in worn
			if(hidden)
				return hidden
	return null

/// Opór w kajdankach z wytrychem przy sobie otwiera minigrę zamiast zwykłego wyrywania się
/mob/living/carbon/resist_restraints()
	if(handcuffed && !GLOB.lockpicking_by_user[src] && !isnull(lockpick_difficulty(src)))
		var/obj/item/lockpick/hidden = hidden_lockpick()
		if(hidden?.try_pick(src, src))
			return
	return ..()

#undef LOCKPICK_HUD_PIVOT_X
#undef LOCKPICK_HUD_PIVOT_Y
#undef LOCKPICK_HUD_EXIT_MIN_X
#undef LOCKPICK_HUD_EXIT_MAX_X
#undef LOCKPICK_HUD_EXIT_MIN_Y
#undef LOCKPICK_HUD_EXIT_MAX_Y
