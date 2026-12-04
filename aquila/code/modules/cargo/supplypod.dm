// AQUILA - kapsuła zaopatrzenia stworzona w trakcie ładowania mapy albo szablonu (mapload) dostaje z /obj/structure/closet/Initialize
// timer take_contents() bez argumentu, a kapsuła zbiera zawartość do holdera i bez niego sypała runtime'em „null.drop_location()”.
// Kapsuła nic nie zbiera przy starcie: zawartość dostaje przy wysyłce.
/obj/structure/closet/supplypod/take_contents(atom/movable/holder)
	if(!holder)
		return
	return ..()
