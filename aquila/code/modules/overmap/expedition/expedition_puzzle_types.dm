// AQUILA - cztery zagadki wyprawy (opis w expedition_puzzles.dm)

#define EXPEDITION_WIRE_COUNT 6
#define EXPEDITION_WIRE_CUT "cut"
#define EXPEDITION_WIRE_PULSE "pulse"

#define EXPEDITION_DIAL_COUNT 4

#define EXPEDITION_CAP_LOW 25
#define EXPEDITION_CAP_HIGH 75
#define EXPEDITION_CAP_RATE 4
#define EXPEDITION_CAP_DISCHARGE 30
#define EXPEDITION_CAP_HOLD_TIME 45

#define EXPEDITION_CROSSWORD_ROWS 4
#define EXPEDITION_CROSSWORD_LOCKOUT 20 SECONDS

// ===== panel przewodów =====

/// Kolory przewodów: nazwa → list(kolor w oknie, dopełniacz do instrukcji)
GLOBAL_LIST_INIT(expedition_wire_colors, list(
	"czerwony" = list("#d0302a", "czerwonego"),
	"niebieski" = list("#2f6fd0", "niebieskiego"),
	"zielony" = list("#38a832", "zielonego"),
	"żółty" = list("#e8d02a", "żółtego"),
	"czarny" = list("#3a3a3a", "czarnego"),
	"biały" = list("#dde2e8", "białego"),
	"pomarańczowy" = list("#e0702a", "pomarańczowego"),
	"fioletowy" = list("#7a2ad0", "fioletowego"),
))

/// Przewody w losowej kolejności i 2–3 polecenia z instrukcji. Polecenie o kolorze, którego w panelu nie ma, nic nie wymaga.
/obj/machinery/computer/expedition_puzzle/wires
	name = "panel przewodów"
	desc = "Otwarta skrzynka z wiązką kolorowych przewodów. Bez instrukcji lepiej niczego nie ciąć."
	icon = 'icons/obj/machines/telecomms.dmi'
	icon_state = "relay"
	icon_screen = null
	icon_keyboard = null
	tgui_id = "ExpeditionWires"
	manual_title = "Panel przewodów"
	/// Nazwy kolorów przewodów po kolei
	var/list/wire_colors
	/// "pozycja" → co już zrobiono z przewodem (null, EXPEDITION_WIRE_CUT, EXPEDITION_WIRE_PULSE)
	var/list/wire_done
	/// Polecenia instrukcji: list(akcja, "pos" albo "color", wartość)
	var/list/instructions
	/// "pozycja" → wymagana akcja
	var/list/required

/obj/machinery/computer/expedition_puzzle/wires/update_overlays()
	. = ..()
	. = list() // bez ekranu i klawiatury komputera
	if(solved)
		. += "Light_Green"

/obj/machinery/computer/expedition_puzzle/wires/generate()
	var/list/all_colors = shuffle(GLOB.expedition_wire_colors.Copy())
	wire_colors = all_colors.Copy(1, EXPEDITION_WIRE_COUNT + 1)
	wire_done = list()
	for(var/i in 1 to EXPEDITION_WIRE_COUNT)
		wire_done["[i]"] = null
	do
		instructions = list()
		required = list()
		var/count = rand(2, 3)
		for(var/attempt in 1 to 20)
			if(length(instructions) >= count)
				break
			var/action = pick(EXPEDITION_WIRE_CUT, EXPEDITION_WIRE_PULSE)
			var/position
			var/list/instruction
			if(prob(50))
				position = rand(1, EXPEDITION_WIRE_COUNT)
				instruction = list(action, "pos", position)
			else
				var/color_name = pick(GLOB.expedition_wire_colors)
				position = wire_colors.Find(color_name)
				instruction = list(action, "color", color_name)
			if(position && required["[position]"])
				continue // dwa polecenia na jeden przewód byłyby sprzeczne
			instructions += list(instruction)
			if(position)
				required["[position]"] = action
	while(!length(required))

/obj/machinery/computer/expedition_puzzle/wires/manual_lines()
	. = list()
	for(var/list/instruction as anything in instructions)
		var/cut = instruction[1] == EXPEDITION_WIRE_CUT
		if(instruction[2] == "pos")
			var/position = instruction[3]
			. += cut ? "Przetnij przewód nr [position], licząc od lewej." : "Pulsuj przewód nr [position], licząc od lewej."
		else
			var/list/color_data = GLOB.expedition_wire_colors[instruction[3]]
			var/color_genitive = color_data[2]
			. += cut ? "Przetnij przewód koloru [color_genitive], jeśli jest w panelu." : "Pulsuj przewód koloru [color_genitive], jeśli jest w panelu."
	. += "Pozostałych przewodów nie ruszaj. Cięcie wymaga przecinaków, pulsowanie multitoola w ręce."
	. += "Błąd wywoła zwarcie i przetasuje przewody: wtedy przeczytaj instrukcję jeszcze raz."

/obj/machinery/computer/expedition_puzzle/wires/ui_data(mob/user)
	. = ..()
	var/list/wires = list()
	for(var/i in 1 to length(wire_colors))
		var/list/color_data = GLOB.expedition_wire_colors[wire_colors[i]]
		wires += list(list(
			"index" = i,
			"color" = color_data[1],
			"name" = wire_colors[i],
			"done" = wire_done["[i]"],
		))
	.["wires"] = wires

/obj/machinery/computer/expedition_puzzle/wires/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(action != EXPEDITION_WIRE_CUT && action != EXPEDITION_WIRE_PULSE)
		return
	var/position = text2num(params["index"])
	if(!position || position < 1 || position > length(wire_colors) || wire_done["[position]"])
		return
	var/mob/living/user = usr
	var/tool_quality = action == EXPEDITION_WIRE_CUT ? TOOL_WIRECUTTER : TOOL_MULTITOOL
	var/obj/item/tool = istype(user) ? user.is_holding_tool_quality(tool_quality) : null
	if(!tool)
		balloon_alert(user, action == EXPEDITION_WIRE_CUT ? "potrzebne przecinaki" : "potrzebny multitool")
		return TRUE
	tool.play_tool_sound(src, 20)
	use_wire(position, action, user)
	return TRUE

/// Akcja na przewodzie: dobra zalicza przewód, zła karze i losuje panel od nowa
/obj/machinery/computer/expedition_puzzle/wires/proc/use_wire(position, action, mob/user)
	if(required["[position]"] != action)
		balloon_alert_to_viewers("zwarcie!")
		punish(user)
		generate()
		return FALSE
	wire_done["[position]"] = action
	for(var/key in required)
		if(wire_done[key] != required[key])
			return TRUE
	solve()
	return TRUE

// ===== tablica pokręteł =====

/// Panel pokazuje hasło, instrukcja ma tabelę hasło → wartości czterech pokręteł
/obj/machinery/computer/expedition_puzzle/dials
	name = "tablica pokręteł"
	desc = "Cztery nieopisane pokrętła i mały ekran z jednym słowem."
	icon_screen = "tcboss"
	icon_keyboard = "generic_key"
	tgui_id = "ExpeditionDials"
	manual_title = "Tablica pokręteł"
	var/static/list/phrases = list("PÓŁNOC", "WSCHÓD", "POŁUDNIE", "ZACHÓD")
	/// hasło → list(wartości pokręteł)
	var/list/codes
	/// Hasło widoczne na panelu
	var/current_phrase
	/// Obecne ustawienie pokręteł
	var/list/dials

/obj/machinery/computer/expedition_puzzle/dials/generate()
	codes = list()
	for(var/phrase in phrases)
		var/list/values = list()
		for(var/i in 1 to EXPEDITION_DIAL_COUNT)
			values += rand(1, 100)
		codes[phrase] = values
	current_phrase = pick(phrases)
	dials = list()
	for(var/i in 1 to EXPEDITION_DIAL_COUNT)
		dials += 50
	if(dials ~= codes[current_phrase])
		dials[1] = codes[current_phrase][1] % 100 + 1

/obj/machinery/computer/expedition_puzzle/dials/manual_lines()
	. = list()
	for(var/phrase in phrases)
		. += "Hasło [phrase]: ustaw pokrętła na [jointext(codes[phrase], ", ")]."
	. += "Pokrętła liczy się od lewej. Hasło na panelu zmienia się dopiero po zwolnieniu zabezpieczenia."

/obj/machinery/computer/expedition_puzzle/dials/ui_data(mob/user)
	. = ..()
	.["phrase"] = current_phrase
	.["dials"] = dials

/obj/machinery/computer/expedition_puzzle/dials/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(action != "set")
		return
	var/index = text2num(params["index"])
	var/value = text2num(params["value"])
	if(!index || index < 1 || index > EXPEDITION_DIAL_COUNT || isnull(value))
		return
	set_dial(index, value)
	return TRUE

/obj/machinery/computer/expedition_puzzle/dials/proc/set_dial(index, value)
	dials[index] = clamp(round(value), 1, 100)
	if(dials ~= codes[current_phrase])
		solve()

// ===== bateria kondensatorów =====

/// Baterie z tym samym lock_id ładują się same; rygiel otwiera się, gdy wszystkie trzymają ładunek w pasie naraz
/obj/machinery/computer/expedition_puzzle/capacitor
	name = "bateria kondensatorów"
	desc = "Rząd starych kondensatorów, które same łapią ładunek. Przy przeładowaniu lepiej nie stać obok."
	icon = 'icons/obj/power.dmi'
	icon_state = "smes"
	icon_screen = null
	icon_keyboard = null
	tgui_id = "ExpeditionCapacitor"
	manual_title = "Baterie kondensatorów"
	/// Ładunek w procentach
	var/charge = 50
	/// Ile sekund z rzędu ładunek jest w pasie
	var/stable_time = 0
	/// Bateria ładuje się (od pierwszego otwarcia którejś z baterii)
	var/active = FALSE

/obj/machinery/computer/expedition_puzzle/capacitor/update_overlays()
	. = ..()
	. = list() // bez ekranu i klawiatury komputera
	var/level = clamp(round(charge / 20) + 1, 1, 5)
	. += "smes-og[level]"
	. += "smes-op[solved ? 0 : 1]"

/obj/machinery/computer/expedition_puzzle/capacitor/manual_lines()
	. = list()
	var/count = length(group())
	. += "Placówka ma [count] baterie kondensatorów. Każda sama się ładuje od chwili uruchomienia."
	. += "Trzymaj ładunek wszystkich baterii między [EXPEDITION_CAP_LOW]% a [EXPEDITION_CAP_HIGH]% przez [EXPEDITION_CAP_HOLD_TIME] sekund naraz."
	. += "Przycisk „Rozładuj” zdejmuje [EXPEDITION_CAP_DISCHARGE]% ładunku. Przy 100% bateria wyładuje się na osoby obok."

/// Baterie z tym samym lock_id na tym poziomie Z (razem z tą)
/obj/machinery/computer/expedition_puzzle/capacitor/proc/group()
	. = list()
	for(var/obj/machinery/computer/expedition_puzzle/capacitor/bank in GLOB.machines)
		if(bank.z == z && bank.lock_id == lock_id)
			. += bank

/obj/machinery/computer/expedition_puzzle/capacitor/ui_interact(mob/user, datum/tgui/ui)
	if(!active && !solved)
		for(var/obj/machinery/computer/expedition_puzzle/capacitor/bank as anything in group())
			bank.active = TRUE
	. = ..()
	ui = SStgui.get_open_ui(user, src)
	ui?.set_autoupdate(TRUE)

/obj/machinery/computer/expedition_puzzle/capacitor/process(delta_time)
	. = ..()
	if(!active || solved)
		return
	charge += EXPEDITION_CAP_RATE * delta_time * rand(80, 120) / 100
	if(charge >= 100)
		overload()
	else if(charge >= EXPEDITION_CAP_LOW && charge <= EXPEDITION_CAP_HIGH)
		stable_time += delta_time
	else
		stable_time = 0
	update_appearance()
	check_group()

/// Przeładowanie: iskry, porażenie osób obok, ładunek i licznik od zera
/obj/machinery/computer/expedition_puzzle/capacitor/proc/overload()
	charge = 0
	stable_time = 0
	balloon_alert_to_viewers("przeładowanie!")
	do_sparks(5, FALSE, src)
	playsound(src, 'sound/magic/lightningshock.ogg', 40, TRUE)
	for(var/mob/living/victim in range(1, src))
		victim.electrocute_act(15, src, 1, stun = FALSE)

/// Wszystkie baterie grupy trzymały ładunek wystarczająco długo: zabezpieczenie zwolnione
/obj/machinery/computer/expedition_puzzle/capacitor/proc/check_group()
	var/list/banks = group()
	for(var/obj/machinery/computer/expedition_puzzle/capacitor/bank as anything in banks)
		if(bank.stable_time < EXPEDITION_CAP_HOLD_TIME)
			return FALSE
	for(var/obj/machinery/computer/expedition_puzzle/capacitor/bank as anything in banks)
		bank.solve()
	return TRUE

/obj/machinery/computer/expedition_puzzle/capacitor/ui_data(mob/user)
	. = ..()
	var/in_band = 0
	var/list/banks = group()
	for(var/obj/machinery/computer/expedition_puzzle/capacitor/bank as anything in banks)
		if(bank.stable_time > 0)
			in_band++
	.["charge"] = round(charge)
	.["stable_time"] = round(stable_time)
	.["hold_time"] = EXPEDITION_CAP_HOLD_TIME
	.["low"] = EXPEDITION_CAP_LOW
	.["high"] = EXPEDITION_CAP_HIGH
	.["in_band"] = in_band
	.["banks"] = length(banks)

/obj/machinery/computer/expedition_puzzle/capacitor/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(action != "discharge")
		return
	discharge()
	return TRUE

/// Przycisk „Rozładuj”: zdejmuje część ładunku; gdy ładunek wypadnie z pasa, licznik utrzymania liczy od zera
/obj/machinery/computer/expedition_puzzle/capacitor/proc/discharge()
	charge = max(0, charge - EXPEDITION_CAP_DISCHARGE)
	if(charge < EXPEDITION_CAP_LOW || charge > EXPEDITION_CAP_HIGH)
		stable_time = 0
	playsound(src, 'sound/machines/click.ogg', 40, TRUE)
	update_appearance()

// ===== terminal z hasłami (krzyżówka) =====

/// Terminal pokazuje numery pól, instrukcja ma pytania. Odpowiedź przyjmuje polską albo angielską wersję słowa.
/obj/machinery/computer/expedition_puzzle/crossword
	name = "terminal rdzenia SI"
	desc = "Zakurzony terminal starej SI. Żąda haseł, zanim cokolwiek zrobi."
	icon_screen = "ai-fixer"
	icon_keyboard = "tech_key"
	tgui_id = "ExpeditionCrossword"
	manual_title = "Hasła rdzenia SI"
	/// pytanie → list(odpowiedzi); polska pierwsza
	var/static/list/riddle_pool = list(
		"Gaz, bez którego załoga się udusi." = list("tlen", "oxygen"),
		"Fioletowy gaz, o który toczy się wojna w sektorze." = list("plazma", "plasma"),
		"Kto dowodzi okrętem?" = list("kapitan", "captain"),
		"Przez nią wychodzi się w próżnię." = list("śluza", "airlock"),
		"Napęd, który przenosi okręt między układami (skrót)." = list("ftl"),
		"Jednoosobowa maszyna bojowa w hangarze." = list("myśliwiec", "fighter"),
		"Korporacja, która płaci wam pensję." = list("nanotrasen"),
		"Wrogie zrzeszenie, które chce przejąć sektor." = list("syndykat", "syndicate"),
		"Zbiór zasad, których musi słuchać SI." = list("prawa", "laws"),
		"Biały proszek z kopalń, z którego robi się szkło." = list("piasek", "sand"),
		"Kolor alarmu, przy którym wszyscy idą na stanowiska." = list("czerwony", "red"),
		"Narzędzie, którym pulsuje się przewody." = list("multitool", "multitul"),
	)
	/// Pytania tej rundy po kolei
	var/list/riddles
	/// "numer" → TRUE dla odgadniętych
	var/list/answered
	COOLDOWN_DECLARE(lockout)

/obj/machinery/computer/expedition_puzzle/crossword/generate()
	var/list/questions = shuffle(riddle_pool.Copy())
	riddles = questions.Copy(1, EXPEDITION_CROSSWORD_ROWS + 1)
	answered = list()

/obj/machinery/computer/expedition_puzzle/crossword/manual_lines()
	. = list()
	for(var/i in 1 to length(riddles))
		. += "[i]. [riddles[i]]"
	. += "Wpisz odpowiedź w terminalu przy numerze pytania. Zła odpowiedź blokuje terminal na [EXPEDITION_CROSSWORD_LOCKOUT / 10] sekund."

/// Okno pokazuje odliczanie blokady i odblokowuje pola po jej końcu, więc musi się odświeżać samo
/obj/machinery/computer/expedition_puzzle/crossword/ui_interact(mob/user, datum/tgui/ui)
	. = ..()
	ui = SStgui.get_open_ui(user, src)
	ui?.set_autoupdate(TRUE)

/obj/machinery/computer/expedition_puzzle/crossword/ui_data(mob/user)
	. = ..()
	var/list/rows = list()
	for(var/i in 1 to length(riddles))
		rows += list(list(
			"number" = i,
			"answer" = answered["[i]"] ? uppertext(riddle_pool[riddles[i]][1]) : null,
		))
	.["rows"] = rows
	.["locked"] = COOLDOWN_FINISHED(src, lockout) ? 0 : round(COOLDOWN_TIMELEFT(src, lockout) / 10)

/obj/machinery/computer/expedition_puzzle/crossword/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	if(action != "answer")
		return
	var/number = text2num(params["number"])
	if(!number || number < 1 || number > length(riddles) || answered["[number]"])
		return
	if(!COOLDOWN_FINISHED(src, lockout))
		return TRUE
	answer(number, params["text"], usr)
	return TRUE

/// Sprawdza odpowiedź na pytanie nr number; zła blokuje terminal
/obj/machinery/computer/expedition_puzzle/crossword/proc/answer(number, text, mob/user)
	var/guess = expedition_normalize_answer(text)
	for(var/correct in riddle_pool[riddles[number]])
		if(guess == expedition_normalize_answer(correct))
			answered["[number]"] = TRUE
			playsound(src, 'sound/machines/twobeep.ogg', 40, TRUE)
			if(length(answered) >= length(riddles))
				solve()
			return TRUE
	COOLDOWN_START(src, lockout, EXPEDITION_CROSSWORD_LOCKOUT)
	playsound(src, 'sound/machines/terminal_error.ogg', 50, TRUE)
	say("Błędne hasło. Terminal zablokowany.")
	return FALSE

/// Małe litery bez polskich znaków i spacji na brzegach
/proc/expedition_normalize_answer(text)
	var/static/list/diacritics = list(
		"ą" = "a", "ć" = "c", "ę" = "e", "ł" = "l", "ń" = "n", "ó" = "o", "ś" = "s", "ź" = "z", "ż" = "z",
		"Ą" = "a", "Ć" = "c", "Ę" = "e", "Ł" = "l", "Ń" = "n", "Ó" = "o", "Ś" = "s", "Ź" = "z", "Ż" = "z",
	)
	. = trim(lowertext("[text]"))
	for(var/letter in diacritics)
		. = replacetext(., letter, diacritics[letter])

#undef EXPEDITION_WIRE_COUNT
#undef EXPEDITION_WIRE_CUT
#undef EXPEDITION_WIRE_PULSE
#undef EXPEDITION_DIAL_COUNT
#undef EXPEDITION_CAP_LOW
#undef EXPEDITION_CAP_HIGH
#undef EXPEDITION_CAP_RATE
#undef EXPEDITION_CAP_DISCHARGE
#undef EXPEDITION_CAP_HOLD_TIME
#undef EXPEDITION_CROSSWORD_ROWS
#undef EXPEDITION_CROSSWORD_LOCKOUT
