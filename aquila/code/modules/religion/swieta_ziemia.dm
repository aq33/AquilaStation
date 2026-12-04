// AQUILA - uświęcona kaplica (przegląd kapłana, raport/kaplan_01): w kaplicy nie działa magia kultu krwi,
// moce wampira (dopóki nie osiągnie pełnej siły) ani zdolności upiora. Wzór: Paradise (holy_check), Bay i /vg/ (święte pola).

/// Czy atom stoi w kaplicy (każdy podtyp /area/chapel, też klasztor i dok kaplicy)
/proc/aq_on_holy_ground(atom/A)
	return istype(get_area(A), /area/chapel)

/// Po przyzwaniu Nar'Sie kaplica przestaje chronić przed kultem (jak w Paradise)
/proc/aq_narsie_unleashed()
	return !QDELETED(GLOB.cult_narsie)

// --- Kult krwi: jedno miejsce, z którego korzystają runy i magia krwi (aquila/code/modules/antagonists/cult/cult_holy.dm) ---

/// Czy mob jest odcięty od magii kultu krwi (kaplica, święty implant)
/mob/proc/occult_muted()
	return FALSE

/mob/occult_muted()
	. = ..()
	if(.)
		return
	if(aq_on_holy_ground(src) && !aq_narsie_unleashed())
		return TRUE

// --- Wampir ---

/// Moce wampira (poza żerowaniem) nie działają w kaplicy, dopóki wampir nie osiągnie pełnej siły. Moce sług (bez vampiredatum_power) działają.
/datum/action/vampire/proc/aq_blocked_by_holy_ground()
	if(!vampiredatum_power || istype(src, /datum/action/vampire/targeted/feed))
		return FALSE
	if(!aq_on_holy_ground(owner) || vampiredatum_power.vampire_level >= AQ_VAMPIRE_FULL_POWER_LEVEL)
		return FALSE
	to_chat(owner, span_warning("Twoje moce są bezużyteczne na tej świętej ziemi."))
	return TRUE

/datum/action/vampire/can_use()
	. = ..()
	if(. && aq_blocked_by_holy_ground())
		return FALSE

/// Moc włączona poza kaplicą (płaszcz, maskarada, hipnoza w trakcie) gaśnie po wejściu do niej
/datum/action/vampire/continue_active()
	. = ..()
	if(. && aq_blocked_by_holy_ground())
		return FALSE

// --- Upiór (revenant) ---

/// Zdolności upiora nie działają w kaplicy. Zbieranie esencji (castcheck(0)) działa jak dotąd.
/mob/living/simple_animal/revenant/castcheck(essence_cost)
	if(essence_cost && aq_on_holy_ground(src))
		to_chat(src, "<span class='revenwarning'>Twoje moce są bezużyteczne na tej świętej ziemi.</span>")
		return FALSE
	return ..()
