// AQUILA - montowany zbiornik powietrza mecha (tg /obj/item/mecha_parts/mecha_equipment/air_tank), uproszczony.
// Nasze zamknięte mechy mają już wbudowany zbiornik, zawór kabiny i złącze do portu, a radio dostaje każdy mech.
// Z modułu tg zostaje to, czego brakuje: pompa, która dobija powietrze z otoczenia do zbiornika mecha,
// i filtr usuwający z zamkniętej kabiny dwutlenek węgla. Do tego odczyt ciśnień w oknie mecha.

/// Ciśnienie, do którego pompa dobija zbiornik, jeśli pilot nic nie zmieni
#define AQ_MECH_AIR_PUMP_DEFAULT (ONE_ATMOSPHERE * 10)
/// Najwyższe ustawienie pompy (tg: PUMP_MAX_PRESSURE)
#define AQ_MECH_AIR_PUMP_MAX (ONE_ATMOSPHERE * 25)
/// Najwyżej taka część gazu z pola przechodzi do zbiornika w jednym cyklu, żeby pompa nie wysysała pomieszczenia od razu
#define AQ_MECH_AIR_PUMP_RATIO 0.1

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank
	name = "montowany zbiornik powietrza"
	desc = "Zbiornik z pompą i czujnikami, podłączany do wewnętrznego zbiornika zamkniętego egzoszkieletu. Pompa dobija do niego powietrze z otoczenia, a filtr usuwa dwutlenek węgla z kabiny. Na długie wyprawy na planety."
	icon_state = "mecha_air_tank"
	energy_drain = 10
	action_type = /datum/action/innate/mecha/aq_module/air_pump
	/// Czy pompa pracuje
	var/pump_active = FALSE
	/// Do jakiego ciśnienia pompa dobija zbiornik mecha
	var/pump_pressure = AQ_MECH_AIR_PUMP_DEFAULT

/datum/action/innate/mecha/aq_module/air_pump
	name = "Pompa powietrza"
	button_icon_state = "mech_internals_on"

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/can_attach(obj/mecha/M)
	. = ..()
	if(. && !M.internal_tank)
		return FALSE // otwarta kabina: pilot oddycha powietrzem z zewnątrz, zbiornika nie ma do czego podłączyć

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/attach(obj/mecha/M)
	. = ..()
	START_PROCESSING(SSobj, src)

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/detach(atom/moveto)
	pump_active = FALSE
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/use_action(mob/living/user)
	set_pump(!pump_active)

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/proc/set_pump(state)
	if(!chassis)
		return
	pump_active = state
	occupant_message("Pompa powietrza: [pump_active ? "włączona" : "wyłączona"].")
	SStgui.update_uis(chassis)

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/process(delta_time)
	if(!chassis?.internal_tank)
		return
	var/turf/T = get_turf(chassis)
	var/datum/gas_mixture/environment = T?.return_air()
	if(!environment)
		return
	scrub_cabin(environment)
	if(pump_active)
		pump_air(T, environment)

/// Dwutlenek węgla z zamkniętej kabiny idzie na zewnątrz
/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/proc/scrub_cabin(datum/gas_mixture/environment)
	if(!chassis.use_internal_tank || !chassis.cabin_air)
		return
	if(chassis.equipment_disabled || !chassis.has_charge(energy_drain)) // filtr, tak jak pompa, potrzebuje prądu
		return
	var/co2 = chassis.cabin_air.get_moles(GAS_CO2)
	if(co2 <= 0)
		return
	chassis.cabin_air.set_moles(GAS_CO2, 0)
	environment.adjust_moles(GAS_CO2, co2)

/// Powietrze z pola pod mechem do zbiornika, aż do ustawionego ciśnienia. Zwraca TRUE, jeśli coś przepompowało.
/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/proc/pump_air(turf/T, datum/gas_mixture/environment)
	if(chassis.equipment_disabled || !chassis.has_charge(energy_drain))
		return FALSE
	var/datum/gas_mixture/tank_air = chassis.internal_tank.return_air()
	var/pressure_delta = pump_pressure - tank_air.return_pressure()
	var/available = environment.total_moles()
	if(pressure_delta <= 0 || available <= 0)
		return FALSE
	var/moles = pressure_delta * tank_air.return_volume() / (R_IDEAL_GAS_EQUATION * max(environment.return_temperature(), TCMB))
	moles = min(moles, available * AQ_MECH_AIR_PUMP_RATIO)
	tank_air.merge(environment.remove(moles))
	T.air_update_turf()
	chassis.use_power(energy_drain)
	return TRUE

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/get_equip_info()
	. = ..()
	if(!chassis?.internal_tank)
		return
	var/datum/gas_mixture/tank_air = chassis.internal_tank.return_air()
	. += " - pompa: <a href='byond://?src=[REF(src)];aq_pump=1'>[pump_active ? "włączona" : "wyłączona"]</a>"
	. += ", do <a href='byond://?src=[REF(src)];aq_pump_pressure=1'>[round(pump_pressure)] kPa</a>"
	. += ", zbiornik: [round(tank_air.return_pressure())] kPa"
	if(chassis.cabin_air)
		. += ", kabina: [round(chassis.cabin_air.return_pressure())] kPa"

/obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank/Topic(href, href_list)
	..()
	if(!chassis || usr != chassis.occupant || usr.incapacitated())
		return
	if(href_list["aq_pump"])
		set_pump(!pump_active)
		return
	if(href_list["aq_pump_pressure"])
		var/new_pressure = tgui_input_number(usr, "Do jakiego ciśnienia pompa ma dobijać zbiornik (kPa)?", "Pompa powietrza", round(pump_pressure), round(AQ_MECH_AIR_PUMP_MAX), 0)
		if(isnull(new_pressure) || !chassis || usr != chassis.occupant)
			return
		pump_pressure = clamp(new_pressure, 0, AQ_MECH_AIR_PUMP_MAX)
		SStgui.update_uis(chassis)

/datum/design/aq_mech_air_tank
	name = "Wyposażenie egzoszkieletu (Montowany zbiornik powietrza)"
	id = "aq_mech_air_tank"
	build_type = MECHFAB
	build_path = /obj/item/mecha_parts/mecha_equipment/aq_utility/air_tank
	materials = list(/datum/material/iron = 10000)
	construction_time = 100
	category = list("Exosuit Equipment")

/datum/techweb_node/aq_mech_basic/New()
	design_ids += list("aq_mech_air_tank")
	return ..()

#undef AQ_MECH_AIR_PUMP_DEFAULT
#undef AQ_MECH_AIR_PUMP_MAX
#undef AQ_MECH_AIR_PUMP_RATIO
