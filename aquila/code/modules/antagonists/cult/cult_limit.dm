// AQUILA - limit kultystów starego kultu krwi (z Cult 4: Monkestation#3867).
// Limit liczony od liczby graczy przy starcie, nigdy nie maleje. Pełny kult nie nawraca, tylko skuwa ofiarę.

/datum/team/cult
	/// Najwięcej kultystów naraz (ludzi i konstruktów z umysłem). 0 = jeszcze nie policzony.
	var/aquila_cultist_cap = 0

/// Przelicza limit: gracze / 5, od 5 do 9, bez zmniejszania
/datum/team/cult/proc/aquila_update_cap()
	var/players = length(GLOB.player_list)
	aquila_cultist_cap = max(aquila_cultist_cap, clamp(round(players / 5), 5, 9))
	return aquila_cultist_cap

/// Liczba żywych kultystów, którzy zajmują miejsce w limicie
/datum/team/cult/proc/aquila_cultist_count()
	. = 0
	for(var/datum/mind/member as anything in members)
		if(member.current && member.current.stat != DEAD)
			.++

/// Czy kult ma wolne miejsce dla nowego członka
/datum/team/cult/proc/aquila_has_free_slot()
	if(!aquila_cultist_cap)
		aquila_update_cap()
	return aquila_cultist_count() < aquila_cultist_cap
