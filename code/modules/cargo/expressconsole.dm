/obj/machinery/computer/cargo/express
	name = "ekspresowa konsola zaopatrzenia"
	desc = "Ta konsola pozwala kupić paczkę \
		z czasem dostawy skróconym do 1/40: wszystko dzięki nowemu \"Orbitalnemu działu szynowemu 1500 mm\" Nanotrasen. \
		Sprzedaż jest niemal natychmiastowa – wybieraj ostrożnie."
	icon_screen = "supply_express"
	circuit = /obj/item/circuitboard/computer/cargo/express


	blockade_warning = "Wykryto niestabilność bluespace. Dostawa niemożliwa."
	req_access = list(ACCESS_QM)

	var/message
	var/printed_beacons = 0 //number of beacons printed. Used to determine beacon names.
	var/list/meme_pack_data
	var/obj/item/supplypod_beacon/beacon //the linked supplypod beacon
	var/area/landingzone = /area/quartermaster/storage //where we droppin boys
	var/podType = /obj/structure/closet/supplypod
	var/cooldown = 0 //cooldown to prevent printing supplypod beacon spam
	var/locked = TRUE //is the console locked? unlock with ID
	var/usingBeacon = FALSE //is the console in beacon mode? exists to let beacon know when a pod may come in
	var/account_type = ACCOUNT_CAR //Nsv13 - allows for a syndie express console!
	var/area/cargo_landingzone = /area/quartermaster/storage //NSV13 - allows cargo bay LZ to be changed for syndie express consoles

/obj/machinery/computer/cargo/express/Initialize(mapload)
	. = ..()
	packin_up()

/obj/machinery/computer/cargo/express/Destroy()
	if(beacon)
		beacon.unlink_console()
	return ..()

/obj/machinery/computer/cargo/express/attackby(obj/item/W, mob/living/user, params)
	if(istype(W, /obj/item/card/id/departmental_budget) && allowed(user))
		var/obj/item/card/id/departmental_budget/DB = W
		to_chat(user, "<span class='sciradio'>Ustawiasz [src] na korzystanie z: [DB.department_name].")
		account_type = DB.department_ID
		return
	if((istype(W, /obj/item/card/id) || istype(W, /obj/item/modular_computer/tablet/pda)) && allowed(user))
		locked = !locked
		to_chat(user, "<span class='notice'>[locked ? "Blokujesz" : "Odblokowujesz"] interfejs.</span>")
		return
	else if(istype(W, /obj/item/disk/cargo/bluespace_pod))
		podType = /obj/structure/closet/supplypod/bluespacepod//doesnt effect circuit board, making reversal possible
		to_chat(user, "<span class='notice'>Wkładasz dysk do [src], umożliwiając korzystanie z zaawansowanych pojazdów dostawczych.</span>")
		qdel(W)
		return TRUE
	else if(istype(W, /obj/item/supplypod_beacon))
		var/obj/item/supplypod_beacon/sb = W
		if (sb.express_console != src)
			sb.link_console(src, user)
			return TRUE
		else
			to_chat(user, "<span class='notice'>[src] jest już połączony z [sb].</span>")
	..()

/obj/machinery/computer/cargo/express/emag_act(mob/living/user)
	if(obj_flags & EMAGGED)
		return
	if(user)
		user.visible_message("<span class='warning'>[user] przeciąga podejrzaną kartę przez [src]!</span>",
		"<span class='notice'>Zmieniasz protokoły trasowania, pozwalając kapsule zaopatrzenia lądować w dowolnym miejscu stacji.</span>")
	obj_flags |= EMAGGED
	// This also sets this on the circuit board
	var/obj/item/circuitboard/computer/cargo/board = circuit
	board.obj_flags |= EMAGGED
	packin_up()
	if(user)
		update_static_data(user) // AQUILA EDIT

/obj/machinery/computer/cargo/express/proc/packin_up() // oh shit, I'm sorry
	meme_pack_data = list() // sorry for what?
	for(var/pack in SSshuttle.supply_packs) // our quartermaster taught us not to be ashamed of our supply packs
		var/datum/supply_pack/P = SSshuttle.supply_packs[pack]  // specially since they're such a good price and all
		if(!meme_pack_data[P.group]) // yeah, I see that, your quartermaster gave you good advice
			meme_pack_data[P.group] = list( // it gets cheaper when I return it
				"name" = P.group, // mmhm
				"packs" = list()  // sometimes, I return it so much, I rip the manifest
			) // see, my quartermaster taught me a few things too
		if((P.hidden) || (P.special)) // like, how not to rip the manifest
			continue// by using someone else's crate
		if(!(obj_flags & EMAGGED) && P.contraband) // will you show me?
			continue // i'd be right happy to
		meme_pack_data[P.group]["packs"] += list(P.get_ui_data(pack)) // AQUILA EDIT - ikony i zawartość dla okna z tg


/obj/machinery/computer/cargo/express/ui_state(mob/user)
	return GLOB.default_state

/obj/machinery/computer/cargo/express/ui_interact(mob/user, datum/tgui/ui) // Remember to use the appropriate state.
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CargoExpress")
		ui.set_autoupdate(TRUE) // Account balance
		ui.open()

/obj/machinery/computer/cargo/express/ui_data(mob/user)
	var/canBeacon = beacon && (isturf(beacon.loc) || ismob(beacon.loc))//is the beacon in a valid location?
	var/list/data = list()
	var/datum/bank_account/D = SSeconomy.get_dep_account(account_type)
	if(D)
		data["points"] = D.account_balance
	data["locked"] = locked//swipe an ID to unlock
	data["siliconUser"] = user.has_unlimited_silicon_privilege
	data["beaconzone"] = beacon ? get_area(beacon) : ""//where is the beacon located? outputs in the tgui
	data["usingBeacon"] = usingBeacon //is the mode set to deliver to the beacon or the cargobay?
	data["canBeacon"] = !usingBeacon || canBeacon //is the mode set to beacon delivery, and is the beacon in a valid location?
	data["canBuyBeacon"] = cooldown <= 0 && D.account_balance >= BEACON_COST
	data["beaconError"] = usingBeacon && !canBeacon ? "(BŁĄD NADAJNIKA)" : ""//changes button text to include an error alert if necessary
	data["hasBeacon"] = beacon != null//is there a linked beacon?
	data["beaconName"] = beacon ? beacon.name : "Nie znaleziono nadajnika"
	data["printMsg"] = cooldown > 0 ? "Wydrukuj nadajnik za [BEACON_COST] cr ([cooldown])" : "Wydrukuj nadajnik za [BEACON_COST] cr"//buttontext for printing beacons
	message = "Sprzedaż jest niemal natychmiastowa – wybieraj ostrożnie."
	if(SSshuttle.supplyBlocked)
		message = blockade_warning
	if(usingBeacon && !beacon)
		message = "BŁĄD NADAJNIKA: BRAK NADAJNIKA"//beacon was destroyed
	else if (usingBeacon && !canBeacon)
		message = "BŁĄD NADAJNIKA: MUSI BYĆ ODSŁONIĘTY"//beacon's loc/user's loc must be a turf
	if(obj_flags & EMAGGED)
		message = "(&!#@BŁĄD: PROTOKÓŁ_#TRASOWANIA AWA(*IA#. $UG%EROWANE@ DZIAŁ#NIE: !^/PULS3-%U)J PŁY*)ĘB%ZWODÓW."
	data["message"] = message
	if (cooldown > 0)//cooldown used for printing beacons
		cooldown--
	return data

// AQUILA EDIT START - lista paczek (z ikonami i zawartością) wysyłana tylko raz, nie co odświeżenie
/obj/machinery/computer/cargo/express/ui_static_data(mob/user)
	var/list/data = list()
	if(!meme_pack_data)
		packin_up()
		stack_trace("You didn't give the cargo tech good advice, and he ripped the manifest. As a result, there was no pack data for [src]")
	data["supplies"] = meme_pack_data
	return data
// AQUILA EDIT END

/obj/machinery/computer/cargo/express/ui_act(action, params, datum/tgui/ui)
	if(action == "add")
		action = "express_add" // Ignore parent's "add" action
	. = ..(action, params, ui)
	if(.)
		return
	switch(action)
		if("LZCargo")
			usingBeacon = FALSE
			if (beacon)
				beacon.update_status(SP_UNREADY) //ready light on beacon will turn off
				. = TRUE
		if("LZBeacon")
			usingBeacon = TRUE
			if (beacon)
				beacon.update_status(SP_READY) //turns on the beacon's ready light
				. = TRUE
		if("printBeacon")
			var/datum/bank_account/D = SSeconomy.get_dep_account(account_type)
			if(D)
				if(aquila_centcom_collect(D, BEACON_COST, "Druk nadajnika kapsuły zaopatrzeniowej")) // AQ EDIT - zamkniety obieg
					cooldown = 10//a ~ten second cooldown for printing beacons to prevent spam
					var/obj/item/supplypod_beacon/C = new /obj/item/supplypod_beacon(drop_location())
					C.link_console(src, usr)//rather than in beacon's Initialize(), we can assign the computer to the beacon by reusing this proc)
					printed_beacons++//printed_beacons starts at 0, so the first one out will be called beacon # 1
					beacon.name = "nadajnik kapsuły zaopatrzeniowej nr [printed_beacons]"
					. = TRUE


		if("express_add")//Generate Supply Order first
			if(!COOLDOWN_FINISHED(src, order_cooldown))
				return
			if(usingBeacon && !(beacon && (isturf(beacon.loc) || ismob(beacon.loc))))
				return
			var/id = text2path(params["id"])
			var/datum/supply_pack/pack = SSshuttle.supply_packs[id]
			if(!istype(pack))
				return
			var/name = "*Nie podano*"
			var/rank = "*Nie podano*"
			var/ckey = usr.ckey
			if(ishuman(usr))
				var/mob/living/carbon/human/H = usr
				name = H.get_authentification_name()
				rank = H.get_assignment(hand_first = TRUE)
			else if(issilicon(usr))
				name = usr.real_name
				rank = "Jednostka krzemowa"
			var/reason = ""
			var/list/empty_turfs
			var/datum/supply_order/SO = new(pack, name, rank, ckey, reason)
			var/points_to_check
			var/datum/bank_account/D = SSeconomy.get_dep_account(account_type)
			if(D)
				points_to_check = D.account_balance
			if(!(obj_flags & EMAGGED))
				if(SO.pack.get_cost() <= points_to_check)
					var/LZ
					if (istype(beacon) && usingBeacon)//prioritize beacons over landing in cargobay
						LZ = get_turf(beacon)
						beacon.update_status(SP_LAUNCH)
					else if (!usingBeacon)//find a suitable supplypod landing zone in cargobay
						landingzone = GLOB.areas_by_type[cargo_landingzone] //NSV13
						if (!landingzone)
							WARNING("[src] couldnt find a Quartermaster/Storage (aka cargobay) area on the station, and as such it has set the supplypod landingzone to the area it resides in.")
							landingzone = get_area(src)
						for(var/turf/open/floor/T in landingzone.contents)//uses default landing zone
							if(is_blocked_turf(T))
								continue
							LAZYADD(empty_turfs, T)
							CHECK_TICK
						if(empty_turfs?.len)
							LZ = pick(empty_turfs)
					if (SO.pack.get_cost() <= points_to_check && LZ)//we need to call the cost check again because of the CHECK_TICK call
						new /obj/effect/pod_landingzone(LZ, podType, SO)
						COOLDOWN_START(src, order_cooldown, ORDER_COOLDOWN)
						aquila_centcom_collect(D, SO.pack.get_cost(), "Zamówienie ekspresowe #[SO.id]") // AQ EDIT - zamkniety obieg
						. = TRUE
						update_icon()
			else
				if(SO.pack.get_cost() * (0.72*MAX_EMAG_ROCKETS) <= points_to_check) // bulk discount :^)
					landingzone = GLOB.areas_by_type[pick(GLOB.the_station_areas)]  //override default landing zone
					for(var/turf/open/floor/T in landingzone.contents)
						if(is_blocked_turf(T))
							continue
						LAZYADD(empty_turfs, T)
						CHECK_TICK
					if(empty_turfs && empty_turfs.len)
						aquila_centcom_collect(D, SO.pack.get_cost() * (0.72*MAX_EMAG_ROCKETS), "Ekspresowy zrzut hurtowy #[SO.id]") // AQ EDIT - zamkniety obieg

						SO.generateRequisition(get_turf(src))
						for(var/i in 1 to MAX_EMAG_ROCKETS)
							var/LZ = pick(empty_turfs)
							LAZYREMOVE(empty_turfs, LZ)
							new /obj/effect/pod_landingzone(LZ, podType, SO)
							COOLDOWN_START(src, order_cooldown, ORDER_COOLDOWN/2)
							. = TRUE
							update_icon()
							CHECK_TICK
