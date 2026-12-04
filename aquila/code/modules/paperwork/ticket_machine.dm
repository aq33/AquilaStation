// AQUILA - automat z numerkami, port z tgstation (code/modules/paperwork/ticketmachine.dm),
// sprite'y z icons/obj/service/bureaucracy.dmi (CC-BY-SA 3.0). Automat na ścianie wydaje numerki do kolejki,
// a przycisk ze sterownikiem automatu wywołuje kolejny numer. Wkład z etykieciarki uzupełnia numerki po setnym.
// Różnice: sterownik automatu da się wydrukować (w tg był tylko w zmapowanym przycisku), więc przycisk składa się
// z ramy przycisku i sterownika. Sterownik sam szuka automatu przy pierwszym naciśnięciu, jeśli automat powstał po nim.

/obj/machinery/ticket_machine
	name = "automat z numerkami"
	desc = "Cud biurokratycznej inżynierii w plastikowej obudowie. Napełnia się go wkładem do etykieciarki, a z przyciskami łączy multitoolem."
	icon = 'aquila/icons/obj/ticket_machine.dmi'
	icon_state = "ticketmachine"
	density = FALSE
	maptext_height = 26
	maptext_width = 32
	maptext_x = 7
	maptext_y = 10
	layer = HIGH_OBJ_LAYER
	/// Ostatni wydany numerek
	var/ticket_number = 0
	/// Numer, który jest teraz obsługiwany
	var/current_number = 0
	/// Po tylu numerkach trzeba uzupełnić wkład
	var/max_number = 100
	var/cooldown = 5 SECONDS
	var/ready = TRUE
	/// Identyfikator dla przycisków
	var/id = "ticket_machine_default"
	/// REF() osób, które mają już numerek
	var/list/ticket_holders = list()
	/// Numerki w obiegu, po kolei
	var/list/obj/item/ticket_machine_ticket/tickets = list()
	/// Numerek obsługiwany teraz (głowa kolejki)
	var/obj/item/ticket_machine_ticket/current_ticket

/obj/machinery/ticket_machine/Initialize(mapload)
	. = ..()
	update_icon()

/obj/machinery/ticket_machine/Destroy()
	for(var/obj/item/ticket_machine_ticket/ticket as anything in tickets)
		ticket.source = null
	tickets.Cut()
	current_ticket = null
	return ..()

/obj/machinery/ticket_machine/deconstruct(disassembled = TRUE)
	if(!(flags_1 & NODECONSTRUCT_1))
		new /obj/item/wallframe/ticket_machine(loc)
	qdel(src)

/obj/machinery/ticket_machine/examine(mob/user)
	. = ..()
	. += "<span class='notice'>Wyświetlacz pokazuje, że teraz obsługiwany jest numerek [current_number].</span>"
	. += "<span class='notice'>Kliknij, żeby wziąć numerek: będziesz [ticket_number + 1] w kolejce.</span>"

/obj/machinery/ticket_machine/multitool_act(mob/living/user, obj/item/I)
	var/obj/item/multitool/multitool = I
	if(!istype(multitool))
		return ..()
	multitool.buffer = src
	balloon_alert(user, "zapisano w buforze multitoola")
	return TRUE

/obj/machinery/ticket_machine/emag_act(mob/user) // podpalone numerki i losowy numer, żeby zniszczyć psychikę kadrowego
	if(obj_flags & EMAGGED)
		return
	balloon_alert(user, "biurokratyczny koszmar włączony")
	ticket_number = rand(0, max_number)
	current_number = ticket_number
	obj_flags |= EMAGGED
	clear_tickets()
	update_icon()

/// Usuwa wszystkie numerki w obiegu
/obj/machinery/ticket_machine/proc/clear_tickets()
	for(var/obj/item/ticket_machine_ticket/ticket as anything in tickets.Copy())
		ticket.audible_message("<span class='notice'>[ticket] rozpada się w strzępy!</span>", hearing_distance = 1)
		qdel(ticket)
	tickets.Cut()

/// Przechodzi do następnego numerka, jeśli ktoś czeka. Obsłużony numerek znika.
/obj/machinery/ticket_machine/proc/increment()
	if(!(obj_flags & EMAGGED) && current_ticket)
		current_ticket.audible_message("<span class='notice'>[current_ticket] rozpada się w strzępy!</span>", hearing_distance = 1)
		tickets -= current_ticket
		QDEL_NULL(current_ticket)
	if(!length(tickets))
		return
	current_ticket = tickets[1]
	current_number++
	playsound(src, 'sound/misc/announce_dig.ogg', 50, FALSE)
	say("Obsługujemy teraz: [current_ticket]!")
	if(!(obj_flags & EMAGGED))
		current_ticket.audible_message("<span class='notice'>[current_ticket] wibruje!</span>", hearing_distance = 1)
	update_icon()

/obj/machinery/ticket_machine/update_icon_state()
	icon_state = ticket_number >= max_number ? "ticketmachine_empty" : "ticketmachine"
	return ..()

/obj/machinery/ticket_machine/update_icon()
	. = ..()
	switch(current_number) // wyrównanie cyfr na wyświetlaczu
		if(0 to 9)
			maptext_x = 9
		if(10 to 99)
			maptext_x = 6
		else
			maptext_x = 4
	maptext = MAPTEXT(current_number)

/obj/machinery/ticket_machine/attackby(obj/item/I, mob/user, params)
	if(!istype(I, /obj/item/hand_labeler_refill))
		return ..()
	if(ticket_number < max_number)
		to_chat(user, "<span class='notice'>[src] nie przyjmuje wkładu! Zostało jeszcze numerków: [max_number - ticket_number].</span>")
		return TRUE
	to_chat(user, "<span class='notice'>Zaczynasz uzupełniać numerki w [src] (to wyzeruje licznik).</span>")
	if(!do_after(user, 3 SECONDS, target = src))
		return TRUE
	to_chat(user, "<span class='notice'>Wkładasz wkład do [src], a automat cicho szumi.</span>")
	qdel(I)
	ticket_number = 0
	current_number = 0
	clear_tickets()
	max_number = initial(max_number)
	update_icon()
	return TRUE

/obj/machinery/ticket_machine/attack_hand(mob/living/carbon/user, list/modifiers)
	. = ..()
	if(.)
		return
	if(!ready)
		to_chat(user, "<span class='warning'>Naciskasz przycisk, ale nic się nie dzieje...</span>")
		return
	if(ticket_number >= max_number)
		to_chat(user, "<span class='warning'>Skończyły się numerki, uzupełnij automat wkładem do etykieciarki!</span>")
		return
	var/user_ref = REF(user)
	if((user_ref in ticket_holders) && !(obj_flags & EMAGGED))
		to_chat(user, "<span class='warning'>Masz już numerek!</span>")
		return
	playsound(src, 'sound/machines/terminal_insert_disc.ogg', 100, FALSE)
	ticket_number++
	to_chat(user, "<span class='notice'>Bierzesz numerek z [src]. Wygląda na to, że jesteś [ticket_number] w kolejce...</span>")
	var/obj/item/ticket_machine_ticket/their_ticket = new(get_turf(src), ticket_number)
	their_ticket.source = src
	their_ticket.owner_ref = user_ref
	user.put_in_hands(their_ticket)
	ticket_holders += user_ref
	tickets += their_ticket
	if(obj_flags & EMAGGED) // podpalony numerek
		ready = FALSE
		addtimer(VARSET_CALLBACK(src, ready, TRUE), cooldown)
		their_ticket.fire_act()
		user.dropItemToGround(their_ticket)
		user.adjust_fire_stacks(1)
		user.IgniteMob()
	update_icon()

/obj/item/wallframe/ticket_machine
	name = "rama automatu z numerkami"
	desc = "Niezamontowany automat z numerkami. Przymocuj go do ściany."
	icon = 'aquila/icons/obj/ticket_machine.dmi'
	icon_state = "ticketmachine_off"
	custom_materials = list(/datum/material/iron = 14000, /datum/material/glass = 8000)
	result_path = /obj/machinery/ticket_machine
	pixel_shift = -32

/// Przycisk wywołujący kolejny numerek
/obj/machinery/button/ticket_machine
	name = "przycisk automatu z numerkami"
	desc = "Naciśnij po obsłużeniu kogoś, żeby wezwać kolejną osobę."
	device_type = /obj/item/assembly/control/ticket_machine
	req_access = list()
	id = "ticket_machine_default"

/// Każdy przycisk ze sterownikiem automatu (także zbudowany z ramy) łączy się multitoolem z automatem z bufora
/obj/machinery/button/multitool_act(mob/living/user, obj/item/I)
	var/obj/item/multitool/multitool = I
	var/obj/item/assembly/control/ticket_machine/controller = device
	if(!istype(multitool) || !istype(controller) || !istype(multitool.buffer, /obj/machinery/ticket_machine))
		return ..()
	controller.ticket_machine_ref = WEAKREF(multitool.buffer)
	id = null
	controller.id = null
	to_chat(user, "<span class='notice'>Łączysz [src] z [multitool.buffer].</span>")
	return TRUE

/obj/item/assembly/control/ticket_machine
	name = "sterownik automatu z numerkami"
	desc = "Zdalny sterownik automatu z numerkami. Włóż go do ramy przycisku."
	id = "ticket_machine_default"
	custom_materials = list(/datum/material/iron = 500, /datum/material/glass = 100)
	/// Słaba referencja do automatu
	var/datum/weakref/ticket_machine_ref

/obj/item/assembly/control/ticket_machine/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/item/assembly/control/ticket_machine/LateInitialize()
	find_machine()

/// Szuka automatu o tym samym identyfikatorze
/obj/item/assembly/control/ticket_machine/proc/find_machine()
	for(var/obj/machinery/ticket_machine/machine in GLOB.machines)
		if(machine.id == id)
			ticket_machine_ref = WEAKREF(machine)
			return TRUE
	return FALSE

/obj/item/assembly/control/ticket_machine/activate()
	if(cooldown)
		return
	var/obj/machinery/ticket_machine/machine = ticket_machine_ref?.resolve()
	if(!machine && id && find_machine())
		machine = ticket_machine_ref.resolve()
	if(!machine)
		return
	cooldown = TRUE
	machine.increment()
	if(isnull(machine.current_ticket) && ismob(usr))
		to_chat(usr, "<span class='notice'>Lampka przycisku pokazuje, że nie ma już numerków do obsłużenia.</span>")
	addtimer(VARSET_CALLBACK(src, cooldown, FALSE), 1 SECONDS)

/// Numerek z automatu
/obj/item/ticket_machine_ticket
	name = "numerek"
	desc = "Numerek pokazujący twoje miejsce w kolejce. Zrobiony z opatentowanego przez Nanotrasen NanoPapieru®. Choć jest solidny, jego kształt lekko się mieni. W dotyku (i w ogniu) zupełnie jak prawdziwy papier."
	icon = 'aquila/icons/obj/ticket_machine.dmi'
	icon_state = "ticket"
	maptext_x = 7
	maptext_y = 10
	w_class = WEIGHT_CLASS_TINY
	resistance_flags = FLAMMABLE
	max_integrity = 50
	/// Numer w kolejce
	var/number
	var/saved_maptext
	/// REF() właściciela (mob ma niepowtarzalny ref, więc nie musi być słaby)
	var/owner_ref
	var/obj/machinery/ticket_machine/source

/obj/item/ticket_machine_ticket/Initialize(mapload, num)
	. = ..()
	number = num
	if(!isnull(num))
		name += " #[num]"
		saved_maptext = MAPTEXT(num)
		maptext = saved_maptext

/obj/item/ticket_machine_ticket/examine(mob/user)
	. = ..()
	if(isnull(number))
		return
	. += "<span class='notice'>Mieniący się napis mówi, że jesteś [number] w kolejce.</span>"
	if(source)
		. += "<span class='notice'>Pod spodem widać, ile miejsc zostało do obsłużenia: [number - source.current_number].</span>"

/obj/item/ticket_machine_ticket/attack_hand(mob/user, list/modifiers)
	. = ..()
	maptext = saved_maptext // schowek zdejmuje maptext z przedmiotów, a numer ma zostać

/obj/item/ticket_machine_ticket/attackby(obj/item/I, mob/living/carbon/human/user, params)
	if(burn_paper_product_attackby_check(I, user))
		return
	return ..()

/obj/item/ticket_machine_ticket/Destroy()
	if(source)
		source.ticket_holders -= owner_ref
		source.tickets -= src
		if(source.current_ticket == src)
			source.current_ticket = null
		source = null
	return ..()
