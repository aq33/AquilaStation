// aq33/AquilaStation#WYBRANE - ksenomorf na smyczy (pomysł cmss13-devs/cmss13#11199): inkubator zarodków, słuchawki sterujące

/datum/test_chamber_kit/pr_wybrane_ksenomorf
	name = "Ksenomorf na smyczy: inkubator i słuchawki sterujące"
	pr = "aq33/AquilaStation#WYBRANE"
	description = "Inkubator zarodków, dwa zarodki obcego, granat EMP i manekin. \
	1) Włóż zarodek do inkubatora (klik zarodkiem); badanie maszyny pokazuje procent inkubacji. Po 3 minutach (z lepszym pojemnikiem na materię krócej, najmniej 1,5 min) wychodzi posłuszny ksenomorf i słuchawki sterujące. \
	2) Załóż słuchawki na uszy: od teraz tylko ty wydajesz rozkazy. Powiedz „za mną”, „zostań”, „wróć” (idzie do inkubatora) albo „atakuj” i wskaż cel (Shift+środkowy przycisk albo wskazanie). Alt+klik na ksenomorfie otwiera menu rozkazów. Sam z siebie nikogo nie atakuje, oddaje tylko, gdy ktoś go bije. \
	3) Zdejmij słuchawki i rzuć je na podłogę albo podaj komuś: po chwili ksenomorf dziczeje i atakuje wszystkich. To samo przy śmierci właściciela. \
	4) Drugi zarodek: wyhoduj drugiego, rzuć obok granat EMP: słuchawka kontrolna pęka i ksenomorf dziczeje. \
	5) Admin: verb Toggle Xeno Incubation (Admin.Game) wyłącza inkubację i może usunąć wszystkie wyhodowane ksenomorfy."
	items = list(
		/obj/machinery/xeno_incubator = 1,
		/obj/item/organ/body_egg/alien_embryo = 2,
		/obj/item/grenade/empgrenade = 1,
		/mob/living/carbon/human = 1,
	)
