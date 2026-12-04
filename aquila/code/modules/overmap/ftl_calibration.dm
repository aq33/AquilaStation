// AQUILA - kalibracja pylonów FTL (rework systemów okrętu, etap C).
// Każdy pylon ma falę celu (częstotliwość i faza), która powoli dryfuje. Operator rdzenia FTL stroi falę pylonu
// na oscyloskopie, aż pokryje się z falą celu. Jakość kalibracji (średnia z aktywnych pylonów, 0-1) zmienia
// szybkość ładowania skoku (FTL_CAL_CHARGE_MIN-FTL_CAL_CHARGE_MAX) i szansę wypadku przy skoku
// (do FTL_CAL_MISHAP_MAX procent przy zupełnie złej kalibracji). Po każdym skoku fale celu losują się od nowa.
// Stary komputer FTL (Seegson, większość okrętów) nie ma pylonów: stroi się w nim dwa kanały kalibracji
// (/datum/ftl_calibration_channel) z tymi samymi zasadami, a jakość zmienia szybkość rozkręcania napędu.

#define FTL_CAL_FREQ_MIN 1
#define FTL_CAL_FREQ_MAX 8
/// Odchyłka częstotliwości, przy której dopasowanie spada do zera
#define FTL_CAL_FREQ_TOLERANCE 1
/// Odchyłka fazy (stopnie), przy której dopasowanie spada do zera
#define FTL_CAL_PHASE_TOLERANCE 60
#define FTL_CAL_CHARGE_MIN 0.6
#define FTL_CAL_CHARGE_MAX 1.4
#define FTL_CAL_MISHAP_MAX 30

/obj/machinery/atmospherics/components/binary/drive_pylon
	/// Fala celu, do której trzeba dostroić pylon
	var/cal_target_freq = 4
	var/cal_target_phase = 0
	/// Fala ustawiona przez operatora
	var/cal_freq = 4.5
	var/cal_phase = 180

/obj/machinery/atmospherics/components/binary/drive_pylon/Initialize(mapload)
	. = ..()
	randomize_calibration()

/obj/machinery/atmospherics/components/binary/drive_pylon/proc/randomize_calibration()
	cal_target_freq = rand(FTL_CAL_FREQ_MIN * 10, FTL_CAL_FREQ_MAX * 10) / 10
	cal_target_phase = rand(0, 359)

/// Fala celu powoli dryfuje, więc kalibrację trzeba poprawiać w trakcie ładowania
/// delta_time w sekundach: dryf na sekundę jest stały niezależnie od częstotliwości ticków
/obj/machinery/atmospherics/components/binary/drive_pylon/proc/drift_calibration(delta_time = 2)
	var/scale = delta_time / 2
	cal_target_freq = clamp(cal_target_freq + rand(-4, 4) / 100 * scale, FTL_CAL_FREQ_MIN, FTL_CAL_FREQ_MAX)
	cal_target_phase = SIMPLIFY_DEGREES(cal_target_phase + rand(-3, 3) * scale)

/// Dopasowanie fali pylonu do fali celu, 0-1
/obj/machinery/atmospherics/components/binary/drive_pylon/proc/calibration_match()
	return ftl_calibration_wave_match(cal_freq, cal_phase, cal_target_freq, cal_target_phase)

/// Dopasowanie ustawionej fali do fali celu, 0-1
/proc/ftl_calibration_wave_match(freq, phase, target_freq, target_phase)
	var/freq_match = max(0, 1 - abs(freq - target_freq) / FTL_CAL_FREQ_TOLERANCE)
	var/phase_match = max(0, 1 - abs(closer_angle_difference(phase, target_phase)) / FTL_CAL_PHASE_TOLERANCE)
	return freq_match * phase_match

/// Mnożnik szybkości ładowania napędu przy danej jakości kalibracji (0-1)
/proc/ftl_calibration_charge_mult(quality)
	return FTL_CAL_CHARGE_MIN + (FTL_CAL_CHARGE_MAX - FTL_CAL_CHARGE_MIN) * quality

/// Szansa wypadku przy skoku w procentach przy danej jakości kalibracji (0-1)
/proc/ftl_calibration_mishap_chance(quality)
	return FTL_CAL_MISHAP_MAX * (1 - quality) ** 2

/// Jakość kalibracji rdzenia: średnie dopasowanie aktywnych pylonów, 0-1
/obj/machinery/computer/ship/ftl_core/proc/calibration_quality()
	var/total = 0
	var/count = 0
	for(var/obj/machinery/atmospherics/components/binary/drive_pylon/P as anything in pylons)
		if(P.pylon_state != PYLON_STATE_ACTIVE)
			continue
		total += P.calibration_match()
		count++
	return count ? total / count : 0

/obj/machinery/computer/ship/ftl_core/proc/calibration_charge_mult(quality = calibration_quality())
	return ftl_calibration_charge_mult(quality)

/// Szansa wypadku przy skoku w procentach
/obj/machinery/computer/ship/ftl_core/proc/calibration_mishap_chance(quality = calibration_quality())
	return ftl_calibration_mishap_chance(quality)

/obj/machinery/computer/ship/ftl_core/process(delta_time)
	// Fale dryfują tylko podczas ładowania skoku
	if(active)
		for(var/obj/machinery/atmospherics/components/binary/drive_pylon/P as anything in pylons)
			P.drift_calibration(delta_time)
	charge_rate = initial(charge_rate) * calibration_charge_mult()
	return ..()

/obj/machinery/computer/ship/ftl_core/jump(datum/star_system/target_system, force = FALSE, misjump = FALSE)
	if(!force && !misjump && prob(calibration_mishap_chance()))
		misjump = TRUE
		radio.talk_into(src, "OSTRZEŻENIE: rozstrojone pylony. Translacja niestabilna.", radio_channel)
	. = ..(target_system, force, misjump)
	for(var/obj/machinery/atmospherics/components/binary/drive_pylon/P as anything in pylons)
		P.randomize_calibration()

/obj/machinery/computer/ship/ftl_core/ui_data(mob/user)
	. = ..()
	var/quality = calibration_quality()
	var/list/cal_pylons = list()
	var/count = 0
	for(var/obj/machinery/atmospherics/components/binary/drive_pylon/P as anything in pylons)
		count++
		cal_pylons += list(list(
			"id" = "\ref[P]",
			"name" = "Pylon [index2greek(count)]",
			"active" = P.pylon_state == PYLON_STATE_ACTIVE,
			"target_freq" = P.cal_target_freq,
			"target_phase" = P.cal_target_phase,
			"freq" = P.cal_freq,
			"phase" = P.cal_phase,
			"match" = round(P.calibration_match() * 100)
		))
	.["calibration"] = list(
		"pylons" = cal_pylons,
		"quality" = round(quality * 100),
		"charge_mult" = round(calibration_charge_mult(quality), 0.01),
		"mishap" = round(calibration_mishap_chance(quality), 0.1),
		"freq_min" = FTL_CAL_FREQ_MIN,
		"freq_max" = FTL_CAL_FREQ_MAX
	)

/obj/machinery/computer/ship/ftl_core/ui_act(action, params, datum/tgui/ui)
	if(action != "calibrate")
		return ..()
	// Jak reszta konsoli (ui_act w ftl_legacy.dm): bez prądu i bez okrętu nic nie zmienia
	if(!is_operational || !has_overmap())
		return TRUE
	if(!allowed(usr))
		to_chat(usr, "<span class='warning'>Brak dostępu.</span>")
		return TRUE
	var/obj/machinery/atmospherics/components/binary/drive_pylon/P = locate(params["id"]) in pylons
	if(!P)
		return TRUE
	var/freq = text2num(params["freq"])
	if(isnum_safe(freq))
		P.cal_freq = clamp(round(freq, 0.05), FTL_CAL_FREQ_MIN, FTL_CAL_FREQ_MAX)
	var/phase = text2num(params["phase"])
	if(isnum_safe(phase))
		P.cal_phase = SIMPLIFY_DEGREES(round(phase))
	return TRUE

// --- Stary komputer FTL (Seegson) ---

/// Kanał kalibracji starego komputera FTL: fala celu i fala operatora, jak w pylonie
/datum/ftl_calibration_channel
	var/name
	var/target_freq = 4
	var/target_phase = 0
	var/freq = 4.5
	var/phase = 180

/datum/ftl_calibration_channel/New(new_name)
	name = new_name
	randomize()

/datum/ftl_calibration_channel/proc/randomize()
	target_freq = rand(FTL_CAL_FREQ_MIN * 10, FTL_CAL_FREQ_MAX * 10) / 10
	target_phase = rand(0, 359)

/// Fala celu dryfuje podczas rozkręcania napędu, delta_time w sekundach
/datum/ftl_calibration_channel/proc/drift(delta_time = 2)
	var/scale = delta_time / 2
	target_freq = clamp(target_freq + rand(-4, 4) / 100 * scale, FTL_CAL_FREQ_MIN, FTL_CAL_FREQ_MAX)
	target_phase = SIMPLIFY_DEGREES(target_phase + rand(-3, 3) * scale)

/datum/ftl_calibration_channel/proc/match()
	return ftl_calibration_wave_match(freq, phase, target_freq, target_phase)

/obj/machinery/computer/ship/ftl_computer
	/// Kanały kalibracji napędu (stary komputer nie ma pylonów)
	var/list/datum/ftl_calibration_channel/cal_channels

/obj/machinery/computer/ship/ftl_computer/Initialize(mapload)
	. = ..()
	cal_channels = list(new /datum/ftl_calibration_channel("Kanał α"), new /datum/ftl_calibration_channel("Kanał β"))

/obj/machinery/computer/ship/ftl_computer/Destroy()
	QDEL_LIST(cal_channels)
	return ..()

/// Jakość kalibracji: średnie dopasowanie kanałów, 0-1
/obj/machinery/computer/ship/ftl_computer/proc/calibration_quality()
	if(!length(cal_channels))
		return 1
	var/total = 0
	for(var/datum/ftl_calibration_channel/channel as anything in cal_channels)
		total += channel.match()
	return total / length(cal_channels)

/obj/machinery/computer/ship/ftl_computer/process(delta_time)
	// Fale dryfują tylko podczas rozkręcania
	if(active && ftl_state == FTL_STATE_SPOOLING)
		for(var/datum/ftl_calibration_channel/channel as anything in cal_channels)
			channel.drift(delta_time)
	update_calibration_rate()
	return ..()

/// Szybkość ładowania zależna od kalibracji. Liczona też po zmianie kanałów, bo ładowanie nadwyżki
/// (hex_drive.dm, bonus zasięgu) omija to nadpisanie process().
/obj/machinery/computer/ship/ftl_computer/proc/update_calibration_rate()
	progress_rate = initial(progress_rate) * ftl_calibration_charge_mult(calibration_quality())

/// Wyłączenie napędu w rozruchu skoku odwołuje też zaplanowany skok okrętu. Inaczej skok z wypadkiem
/// (misjump) ruszyłby mimo wyłączenia, bo jump_start() przy misjump nie sprawdza stanu napędu.
/obj/machinery/computer/ship/ftl_computer/depower()
	if(ftl_state == FTL_STATE_JUMPING && linked && !linked.hex_cancel_jump() && linked.hex_startup_timer)
		deltimer(linked.hex_startup_timer)
		linked.hex_startup_timer = null
	return ..()

/obj/machinery/computer/ship/ftl_computer/jump(datum/star_system/target_system, force = FALSE, misjump = FALSE)
	if(target_system && !force && !misjump && prob(ftl_calibration_mishap_chance(calibration_quality())))
		misjump = TRUE
		radio.talk_into(src, "OSTRZEŻENIE: rozstrojone kanały napędu. Translacja niestabilna.", radio_channel)
	. = ..(target_system, force, misjump)
	// Fale losują się od nowa tylko po rozpoczętym skoku (bez celu jump() wychodzi od razu)
	if(ftl_state != FTL_STATE_JUMPING)
		return
	for(var/datum/ftl_calibration_channel/channel as anything in cal_channels)
		channel.randomize()
	update_calibration_rate()

/// Dane kalibracji dla okna FTLComputer.tsx (ten sam format co w rdzeniu FTL, okno FtlCalibration.tsx)
/obj/machinery/computer/ship/ftl_computer/proc/calibration_ui_data()
	var/quality = calibration_quality()
	var/list/channels = list()
	for(var/datum/ftl_calibration_channel/channel as anything in cal_channels)
		channels += list(list(
			"id" = "\ref[channel]",
			"name" = channel.name,
			"active" = TRUE,
			"target_freq" = channel.target_freq,
			"target_phase" = channel.target_phase,
			"freq" = channel.freq,
			"phase" = channel.phase,
			"match" = round(channel.match() * 100)
		))
	return list(
		"pylons" = channels,
		"quality" = round(quality * 100),
		"charge_mult" = round(ftl_calibration_charge_mult(quality), 0.01),
		"mishap" = round(ftl_calibration_mishap_chance(quality), 0.1),
		"freq_min" = FTL_CAL_FREQ_MIN,
		"freq_max" = FTL_CAL_FREQ_MAX
	)

/obj/machinery/computer/ship/ftl_computer/ui_act(action, params, datum/tgui/ui)
	if(action != "calibrate")
		return ..()
	if(!allowed(usr))
		to_chat(usr, "<span class='warning'>Brak dostępu.</span>")
		return TRUE
	var/datum/ftl_calibration_channel/channel = locate(params["id"]) in cal_channels
	if(!channel)
		return TRUE
	var/freq = text2num(params["freq"])
	if(isnum_safe(freq))
		channel.freq = clamp(round(freq, 0.05), FTL_CAL_FREQ_MIN, FTL_CAL_FREQ_MAX)
	var/phase = text2num(params["phase"])
	if(isnum_safe(phase))
		channel.phase = SIMPLIFY_DEGREES(round(phase))
	update_calibration_rate()
	return TRUE

#undef FTL_CAL_FREQ_MIN
#undef FTL_CAL_FREQ_MAX
#undef FTL_CAL_FREQ_TOLERANCE
#undef FTL_CAL_PHASE_TOLERANCE
#undef FTL_CAL_CHARGE_MIN
#undef FTL_CAL_CHARGE_MAX
#undef FTL_CAL_MISHAP_MAX
