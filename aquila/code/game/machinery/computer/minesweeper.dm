// AQUILA - saper w celi (Żandarmeria cz. 2, C20). Logika z Tau Ceti Classic (TauCetiStation/TauCetiClassic,
// code/modules/minigames/minesweeper.dm i code/game/machinery/computer/prison.dm, AGPL-3.0), okno własne
// (tgui/packages/tgui/interfaces/Minesweeper.tsx). Automat z nagrodą jak pozostałe automaty, także w permie
// (decyzja planu D34). Emag zostaje jak w źródle (D35): przegrana wybucha, wygrana puszcza EMP.
// Różnice: kaskada bez rekurencji, flaga przełącznikiem w oknie (prawy klik w TGUI nie zależy od trybu sterowania),
// komunikat o wyniku zamiast zamykania okna.

#define MINESWEEPER_BLANK "blank"
#define MINESWEEPER_MINE "mine"
#define MINESWEEPER_EMPTY "empty"

/datum/aq_minesweeper
	/// grid[y][x] = list("state", "flag", "nearest")
	var/list/grid
	var/width = 0
	var/height = 0
	var/mines = 0
	/// Pola bez min (do odkrycia, żeby wygrać)
	var/blanks = 0
	/// Odkryte pola
	var/pressed = 0
	/// Miny rozstawia dopiero pierwsze kliknięcie, więc pierwsze pole jest zawsze bezpieczne
	var/mines_placed = FALSE
	var/static/list/neighbours = list(
		list(-1, -1), list(0, -1), list(1, -1),
		list(-1, 0), list(1, 0),
		list(-1, 1), list(0, 1), list(1, 1),
	)

/datum/aq_minesweeper/proc/setup_game(new_width = rand(10, 15), new_height = rand(7, 10), new_mines = rand(7, 17))
	width = new_width
	height = new_height
	mines = min(new_mines, width * height - 1)
	blanks = width * height
	pressed = 0
	mines_placed = FALSE
	grid = new /list(height, width)
	for(var/y in 1 to height)
		var/list/line = grid[y]
		for(var/x in 1 to width)
			line[x] = list("state" = MINESWEEPER_BLANK, "flag" = FALSE, "nearest" = 0)

/datum/aq_minesweeper/proc/in_grid(x, y)
	return x >= 1 && x <= width && y >= 1 && y <= height

/datum/aq_minesweeper/proc/is_mine(x, y)
	return grid[y][x]["state"] == MINESWEEPER_MINE

/datum/aq_minesweeper/proc/is_revealed(x, y)
	return grid[y][x]["state"] == MINESWEEPER_EMPTY

/datum/aq_minesweeper/proc/set_mine(x, y)
	if(is_mine(x, y))
		return FALSE
	grid[y][x]["state"] = MINESWEEPER_MINE
	blanks--
	return TRUE

/// Rozstawia miny poza klikniętym polem
/datum/aq_minesweeper/proc/populate_mines(safe_x, safe_y)
	mines_placed = TRUE
	var/placed = 0
	while(placed < mines)
		var/x = rand(1, width)
		var/y = rand(1, height)
		if(x == safe_x && y == safe_y)
			continue
		if(set_mine(x, y))
			placed++

/// Odkrycie pola. FALSE = mina (przegrana); flaga blokuje odkrycie
/datum/aq_minesweeper/proc/button_press(x, y)
	if(!in_grid(x, y))
		return TRUE
	if(!mines_placed)
		populate_mines(x, y)
	if(grid[y][x]["flag"])
		return TRUE
	if(is_mine(x, y))
		return FALSE
	reveal(x, y)
	return TRUE

/// Flaga na zakrytym polu (dopiero po pierwszym kliknięciu, jak w źródle)
/datum/aq_minesweeper/proc/button_flag(x, y)
	if(!mines_placed || !in_grid(x, y) || is_revealed(x, y))
		return FALSE
	grid[y][x]["flag"] = !grid[y][x]["flag"]
	return TRUE

/datum/aq_minesweeper/proc/count_mines(x, y)
	. = 0
	for(var/list/offset as anything in neighbours)
		var/nx = x + offset[1]
		var/ny = y + offset[2]
		if(in_grid(nx, ny) && is_mine(nx, ny))
			.++

/// Odkrywa pole, a puste (bez min wokół) odkrywają sąsiadów kaskadą
/datum/aq_minesweeper/proc/reveal(start_x, start_y)
	var/list/queue = list(list(start_x, start_y))
	while(length(queue))
		var/list/point = queue[length(queue)]
		queue.len--
		var/x = point[1]
		var/y = point[2]
		if(!in_grid(x, y))
			continue
		var/list/cell = grid[y][x]
		if(cell["state"] != MINESWEEPER_BLANK || cell["flag"])
			continue
		cell["state"] = MINESWEEPER_EMPTY
		pressed++
		cell["nearest"] = count_mines(x, y)
		if(cell["nearest"])
			continue
		for(var/list/offset as anything in neighbours)
			queue += list(list(x + offset[1], y + offset[2]))

/datum/aq_minesweeper/proc/check_complete()
	return mines_placed && pressed >= blanks

/datum/aq_minesweeper/proc/flag_count()
	. = 0
	for(var/list/line as anything in grid)
		for(var/list/cell as anything in line)
			if(cell["flag"])
				.++

/// Plansza dla okna: "" zakryte, "F" flaga, "0".."8" odkryte. Położenia min nie trafiają do klienta
/datum/aq_minesweeper/proc/ui_grid()
	var/list/rows = list()
	for(var/list/line as anything in grid)
		var/list/row = list()
		for(var/list/cell as anything in line)
			if(cell["state"] == MINESWEEPER_EMPTY)
				row += "[cell["nearest"]]"
			else
				row += cell["flag"] ? "F" : ""
		rows += list(row)
	return rows

// ---------------------------------------------------------------- automat

/obj/item/circuitboard/computer/arcade/minesweeper
	name = "automat do gier: saper (płytka komputera)"
	icon_state = "generic"
	build_path = /obj/machinery/computer/arcade/minesweeper

/obj/machinery/computer/arcade/minesweeper
	name = "saper"
	desc = "Stary komputer z grą w sapera. Za rozminowaną planszę wydaje żeton do automatu z nagrodami."
	circuit = /obj/item/circuitboard/computer/arcade/minesweeper
	light_color = LIGHT_COLOR_BLUE
	var/datum/aq_minesweeper/game
	/// Wynik ostatniej planszy dla okna
	var/last_result

/obj/machinery/computer/arcade/minesweeper/Destroy()
	QDEL_NULL(game)
	return ..()

/obj/machinery/computer/arcade/minesweeper/Reset()
	if(!game)
		game = new
	game.setup_game()

/obj/machinery/computer/arcade/minesweeper/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Minesweeper", name)
		ui.open()

/obj/machinery/computer/arcade/minesweeper/ui_data(mob/user)
	var/list/data = list()
	data["grid"] = game.ui_grid()
	data["mines"] = game.mines
	data["flags"] = game.flag_count()
	data["started"] = game.mines_placed
	data["last_result"] = last_result
	return data

/obj/machinery/computer/arcade/minesweeper/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(action != "press" && action != "flag")
		return
	add_fingerprint(usr)
	. = play(usr, action, text2num(params["x"]), text2num(params["y"]))

/// Ruch gracza: "press" odkrywa pole, "flag" stawia albo zdejmuje flagę
/obj/machinery/computer/arcade/minesweeper/proc/play(mob/user, action, x, y)
	if(!isnum(x) || !isnum(y) || !game.in_grid(x, y))
		return FALSE
	if(isliving(user))
		SEND_SIGNAL(user, COMSIG_MOB_PLAYED_VIDEOGAME)
	if(action == "flag")
		if(game.button_flag(x, y))
			playsound(src, 'sound/machines/switch1.ogg', 30, TRUE, extrarange = -3)
		return TRUE
	last_result = null
	if(!game.button_press(x, y))
		lost(user)
		return TRUE
	playsound(src, 'sound/machines/click.ogg', 30, TRUE, extrarange = -3)
	if(game.check_complete())
		won(user)
	return TRUE

/obj/machinery/computer/arcade/minesweeper/proc/won(mob/user)
	playsound(src, 'sound/arcade/win.ogg', 50, TRUE, extrarange = -3, falloff_exponent = 10)
	last_result = "Plansza rozminowana!"
	game.setup_game()
	if(user)
		SEND_SIGNAL(user, COMSIG_MOB_WON_VIDEOGAME)
	if(obj_flags & EMAGGED)
		obj_flags &= ~EMAGGED
		log_game("[key_name(user)] wygrał w zemagowanego sapera: EMP w [AREACOORD(src)]")
		empulse(get_turf(src), 10, 15, TRUE)
		return
	if(user)
		prizevend(user)

/obj/machinery/computer/arcade/minesweeper/proc/lost(mob/user)
	playsound(src, 'sound/arcade/lose.ogg', 50, TRUE, extrarange = -3, falloff_exponent = 10)
	last_result = "Mina! Nowa plansza."
	game.setup_game()
	if(user)
		SEND_SIGNAL(user, COMSIG_MOB_LOST_VIDEOGAME)
	if(obj_flags & EMAGGED)
		obj_flags &= ~EMAGGED
		log_game("[key_name(user)] przegrał w zemagowanego sapera: wybuch w [AREACOORD(src)]")
		explosion(get_turf(src), 0, 1, 7)

/obj/machinery/computer/arcade/minesweeper/emag_act(mob/user)
	if(obj_flags & EMAGGED)
		return
	obj_flags |= EMAGGED
	playsound(src, 'sound/machines/buzz-two.ogg', 50, FALSE)
	to_chat(user, "<span class='warning'>Odblokowano nowy poziom trudności!</span>")

#undef MINESWEEPER_BLANK
#undef MINESWEEPER_MINE
#undef MINESWEEPER_EMPTY
