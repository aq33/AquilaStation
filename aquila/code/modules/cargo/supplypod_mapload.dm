// AQUILA - kapsuła zaopatrzeniowa stworzona w trakcie wczytywania szablonu mapy (SSatoms podaje wtedy mapload = TRUE)
// dostaje z /obj/structure/closet/Initialize timer take_contents() bez argumentu, a wersja kapsuły wymaga holdera
// (runtime „null.drop_location()” w supplypod.dm). Kapsuła sama zbiera ładunek przy starcie, więc puste wywołanie pomija.

/obj/structure/closet/supplypod/take_contents(atom/movable/holder)
	if(!holder)
		return
	return ..()
