// aq33/AquilaStation#723 - Umysł z ciała (Fleshmind), etap E9 eventów mapy FTL (aquila/code/modules/events/hexmap/fleshmind/)
// Rój rośnie tylko na obszarach okrętu, a komora jest rezerwacją poza okrętem, więc zestaw kładzie tylko narzędzia w komorze.
// Event odpala admin przez Trigger Event dopiero jako duch: zestaw nie odpala go sam (jak zestawy aq33/AquilaStation#720),
// bo przy żywym testerze nie ma żadnego ducha, ankieta się nie zaczyna i rdzeń od razu wyrasta bez kapłana.

/datum/test_chamber_kit/pr_723
	name = "PR 723: Umysł z ciała"
	pr = "aq33/AquilaStation#723"
	description = "Narzędzia na rój. Event odpal sam, na okręcie (nie w komorze). \
	1) Ankieta roli „Kapłan przewodów” trafia tylko do duchów z tą rolą włączoną w preferencjach (role antagonistów są do włączenia). Włącz ją, przejdź w ducha i dopiero wtedy odpal Trigger Event „Umysł z ciała”. Bez zgłoszeń rdzeń wyrośnie sam w tunelach technicznych. \
	2) Jako oko: ruch po okręcie, akcja Wykiełkuj rdzeń odmawia brygu, mostka, maszynowni, kosmosu i pola obok załogi. Po 3 min rdzeń wyrasta sam, a kapłan w szacie z laską rodzi się obok. \
	3) Przewody rosną od rdzenia, ale nie przez ściany, okna i zamknięte drzwi ani do zamkniętych pomieszczeń (najwyżej 200 kawałków w promieniu 20 pól). Przecinak je tnie, EMP wypala je z maszyn. Zwykłe maszyny dostają przewody, fabrykatory zmieniają się w montownie (płytka zostaje na podłodze), krytyczne konsole (sterowanie, broń, reaktor, FTL, zasilanie) nigdy. \
	4) Kapłan: akcje struktury, ściana albo drzwi przed sobą (rój przez nie przechodzi, obcy musi je rozbić), sadzenie przewodów, wezwanie mobów, czat roju; po śmierci i wskrzeszeniu zostaje w roju, a po zniszczeniu rdzenia traci łącze i dostaje obrażenia. \
	5) Ogłoszenie dla załogi po 3 min, poziomy 2 i 3 w ogłoszeniach (VV: our_controller.level_up() na rdzeniu), Mięsonapęd na trzecim poziomie. Mechiwer połyka słabą ofiarę i po 20 s wypluwa ją żywą w stanie krytycznym, a martwe ciało przerabia na moba roju, który oddaje je po śmierci. \
	6) Zniszcz rdzeń (800 wytrzymałości, rośnie z poziomem): struktury znikają, moby się rozpadają, przewody usychają po trochu. \
	7) Przełącz język na angielski: teksty roju i kapłana mają być po angielsku."
	items = list(
		/obj/item/wirecutters = 1,
		/obj/item/grenade/empgrenade = 3,
		/obj/item/gun/energy/ionrifle = 1,
		/obj/item/fireaxe = 1,
		/obj/item/clothing/suit/armor/vest = 1,
		/obj/item/gps = 1,
	)
