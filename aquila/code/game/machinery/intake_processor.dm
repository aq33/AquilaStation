// AQUILA - maszyna przyjęcia zatrzymanego (plan Żandarmerii, cz. 2: A01).
// Port Yogstation code/game/machinery/gulag_processor.dm: teleporter obozu pracy bez teleportu, stawiany przy GenPopie.
// Włóż kartę więźnia z GenPopu, wepchnij zatrzymanego i zamknij: rzeczy trafiają do stacji odbioru rzeczy,
// więzień dostaje strój, buty i kartę, status „w areszcie” w kartotece (rekord zakłada, gdy go nie ma), ogłuszenie 7 s i opaski.

/obj/machinery/gulag_teleporter/intake
	name = "maszyna przyjęcia zatrzymanego"
	desc = "Przebiera zatrzymanego: zabiera mu rzeczy do stacji odbioru, ubiera w strój więzienny, zakłada kartę więźnia i wpisuje go do kartoteki. Najpierw włóż kartę więźnia z GenPopu (Alt+klik wyjmuje kartę)."
	circuit = /obj/item/circuitboard/machine/aq_intake
	/// Ogłuszenie po przyjęciu (jak w Yogu: pół pałki)
	var/stun_duration = 7 SECONDS
	/// Włożona karta więźnia
	var/obj/item/card/id/prisoner/inserted_id

/obj/machinery/gulag_teleporter/intake/Destroy()
	if(inserted_id)
		inserted_id.forceMove(drop_location())
		inserted_id = null
	// teleporter gułagu ma swoje powiązanie ze stacją odbioru, nie ruszamy go
	if(linked_reclaimer)
		UnregisterSignal(linked_reclaimer, COMSIG_PARENT_QDELETING)
		linked_reclaimer = null
	return ..()

/// Najbliższa stacja odbioru rzeczy (w zasięgu wzroku, inaczej pierwsza na mapie), bez przejmowania jej od teleportera gułagu
/obj/machinery/gulag_teleporter/intake/locate_reclaimer()
	var/obj/machinery/gulag_item_reclaimer/reclaimer = locate() in range(7, src)
	if(!reclaimer)
		reclaimer = locate(/obj/machinery/gulag_item_reclaimer)
	if(!reclaimer)
		return
	linked_reclaimer = reclaimer
	RegisterSignal(reclaimer, COMSIG_PARENT_QDELETING, PROC_REF(on_reclaimer_deleted))

/obj/machinery/gulag_teleporter/intake/proc/on_reclaimer_deleted(datum/source)
	SIGNAL_HANDLER
	linked_reclaimer = null

/obj/machinery/gulag_teleporter/intake/examine(mob/user)
	. = ..()
	if(inserted_id)
		. += "<span class='notice'>Włożona karta: [inserted_id].</span>"
	else
		. += "<span class='warning'>Nie ma włożonej karty więźnia.</span>"
	if(!linked_reclaimer)
		. += "<span class='warning'>Nie wykryto stacji odbioru rzeczy: rzeczy zostaną w maszynie.</span>"

/obj/machinery/gulag_teleporter/intake/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/card/id/prisoner))
		if(inserted_id)
			to_chat(user, "<span class='warning'>Karta jest już włożona.</span>")
			return
		if(!user.transferItemToLoc(I, src))
			return
		I.moveToNullspace() // nie wypada przy otwarciu maszyny
		inserted_id = I
		to_chat(user, "<span class='notice'>Wkładasz [I].</span>")
		return
	return ..()

/obj/machinery/gulag_teleporter/intake/AltClick(mob/user)
	if(!inserted_id || !user.canUseTopic(src, BE_CLOSE))
		return ..()
	inserted_id.forceMove(drop_location())
	user.put_in_hands(inserted_id)
	to_chat(user, "<span class='notice'>Wyjmujesz [inserted_id].</span>")
	inserted_id = null

/obj/machinery/gulag_teleporter/intake/close_machine(atom/movable/target)
	..()
	if(!occupant)
		open_machine()
		visible_message("<span class='warning'>Nie wykryto zatrzymanego. Przyjęcie przerwane.</span>")
		return
	if(!ishuman(occupant))
		open_machine()
		visible_message("<span class='warning'>Maszyna przyjmuje tylko ludzi. Przyjęcie przerwane.</span>")
		return
	if(!inserted_id)
		visible_message("<span class='warning'>Brak karty więźnia. Przyjęcie przerwane.</span>")
		return
	process_prisoner(usr)

/// Przyjęcie: rzeczy do stacji odbioru, strój, karta, kartoteka, ogłuszenie i opaski
/obj/machinery/gulag_teleporter/intake/proc/process_prisoner(mob/user)
	var/mob/living/carbon/human/prisoner = occupant
	var/obj/item/card/id/prisoner/id = inserted_id
	inserted_id = null
	if(!linked_reclaimer) // przy ładowaniu mapy stacja mogła jeszcze nie istnieć
		locate_reclaimer()
	handle_prisoner(id) // bez rekordu: status ustawiamy niżej, z nazwą tej maszyny
	var/datum/data/record/record = aq_intake_record(prisoner)
	if(record)
		GLOB.data_core.set_criminal_status(record, "Incarcerated", name)
	log_game("[key_name(user)] processed [key_name(prisoner)] in the prisoner intake machine [AREACOORD(src)]")
	open_machine()
	prisoner.Paralyze(stun_duration)
	if(!prisoner.handcuffed && prisoner.get_num_arms(FALSE) >= 2)
		prisoner.handcuffed = new /obj/item/restraints/handcuffs/cable/zipties/used(prisoner)
		prisoner.update_handcuffed()
	playsound(src, 'sound/machines/ping.ogg', 50, FALSE)
	visible_message("<span class='notice'>Zatrzymany przyjęty.</span>")

/// Rekord ochrony więźnia; gdy go nie ma (pasażer na gapę, więzień z transferu), zakłada pełny rekord w kartotece
/obj/machinery/gulag_teleporter/intake/proc/aq_intake_record(mob/living/carbon/human/prisoner)
	var/datum/data/record/record = find_record("name", prisoner.real_name, GLOB.data_core.security)
	if(record || !prisoner.mind)
		return record
	// bez manifest_inject: ten robi zdjęcia w tle (manekin bywa zajęty) i zakłada rekord „locked”, który robi z więźnia cel zadań antagów
	record = GLOB.data_core.aq_add_prisoner_records(prisoner, "Przyjęty w maszynie przyjęcia zatrzymanego.")
	if(record)
		say("Założono rekord w kartotece: [prisoner.real_name].")
	return record

/obj/item/circuitboard/machine/aq_intake
	name = "maszyna przyjęcia zatrzymanego (płytka maszyny)"
	build_path = /obj/machinery/gulag_teleporter/intake
	req_components = list(
		/obj/item/stock_parts/scanning_module = 1,
		/obj/item/stock_parts/manipulator = 1)

/datum/design/board/aq_intake
	name = "Projekt maszyny (maszyna przyjęcia zatrzymanego)"
	desc = "Pozwala zbudować płytkę drukowaną: maszyna przyjęcia zatrzymanego."
	id = "aq_intake"
	build_type = PROTOLATHE | IMPRINTER
	build_path = /obj/item/circuitboard/machine/aq_intake
	category = list("Misc. Machinery")
	departmental_flags = DEPARTMENTAL_FLAG_SECURITY

/datum/techweb_node/sec_basic/New()
	. = ..()
	design_ids += "aq_intake"

/// Rekordy ogólny i Żandarmerii dla więźnia spoza manifestu (bez zdjęć i rekordu „locked”). Zwraca rekord Żandarmerii
/datum/datacore/proc/aq_add_prisoner_records(mob/living/carbon/human/prisoner, notes)
	var/id = "wiezien_[rand(100000, 999999)]"
	var/datum/data/record/general_record = new
	general_record.fields["id"] = id
	general_record.fields["name"] = prisoner.real_name
	general_record.fields["rank"] = "Więzień"
	general_record.fields["age"] = prisoner.age
	general_record.fields["species"] = prisoner.dna?.species?.name
	general_record.fields["fingerprint"] = prisoner.dna ? rustg_hash_string(RUSTG_HASH_MD5, prisoner.dna.uni_identity) : ""
	general_record.fields["p_stat"] = "Active"
	general_record.fields["m_stat"] = "Stable"
	general_record.fields["past_records"] = ""
	general += general_record
	var/datum/data/record/security_record = new
	security_record.fields["id"] = id
	security_record.fields["name"] = prisoner.real_name
	security_record.fields["criminal"] = "None"
	security_record.fields["citation"] = list()
	security_record.fields["crim"] = list()
	security_record.fields["notes"] = notes
	security_record.fields["past_records"] = ""
	security += security_record
	return security_record
