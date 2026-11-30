// aq33/AquilaStation#WYBRANE - wybrane pomysły, etap A: słuch zniekształca mowę, magazynki sklejone taśmą, medale między rundami

/datum/test_chamber_kit/pr_wybrane_etap_a
	name = "Wybrane pomysły A: słuch, sklejone magazynki, medale"
	pr = "aq33/AquilaStation#WYBRANE"
	description = "Twoja postać dostaje uszkodzone uszy (50 z 100), obok leży manekin w kombinezonie. \
	1) Słuch: nagraj coś dyktafonem i odtwórz (albo poproś drugą osobę o mowę lub radio): około połowy słów przychodzi jako „…”, okrzyk z wykrzyknikiem słychać lepiej, własną mowę słyszysz normalnie. Uszy goją się same jak dotąd; im mniejsze uszkodzenie, tym mniej szumu. Granat hukowy z bliska: krótka głuchota (kilka sekund), ale mocniejsze uszkodzenie uszu niż dotąd. \
	2) Magazynki: weź taśmę klejącą w jedną rękę, magazynek w drugą i kliknij taśmą drugi magazynek (leżący albo w plecaku) → po 2 s para sklejona: drugi magazynek widać pod spodem i pasek taśmy, opis pokazuje naboje drugiego. Włóż parę do pistoletu, wystrzelaj magazynek i użyj broni w ręce: zamiast wyrzucić pusty, broń od razu dostaje drugi magazynek pary (przeładuj zamek jak zwykle). Pełny magazynek wyjęty drugą ręką wychodzi razem z przyklejonym. Alt+klik na parze rozkleja ją. Magazynki różnego typu się nie skleją. \
	3) Medale: przypnij medal manekinowi bez trybu walki i wpisz uzasadnienie. Zapis działa tylko dla postaci z graczem (manekin nie ma ckey), więc najlepiej nadaj medal drugiemu graczowi: w następnej rundzie ta sama postać ma w plecaku osobistą kasetkę z medalem i napisem. Admin: verb Revoke Saved Medal (kategoria Admin) usuwa wpis po ckey."
	items = list(
		/obj/item/gun/ballistic/automatic/pistol = 1,
		/obj/item/ammo_box/magazine/m10mm = 3,
		/obj/item/ammo_box/magazine/m45 = 1,
		/obj/item/stack/sticky_tape = 1,
		/obj/item/taperecorder = 1,
		/obj/item/grenade/flashbang = 1,
		/obj/item/clothing/ears/earmuffs = 1,
		/obj/item/clothing/accessory/medal/conduct = 2,
		/mob/living/carbon/human = 1,
	)

/datum/test_chamber_kit/pr_wybrane_etap_a/setup(list/spawned, list/turfs, turf/center, mob/user)
	. = ..()
	if(iscarbon(user))
		var/mob/living/carbon/carbon_user = user
		var/obj/item/organ/ears/ears = carbon_user.getorganslot(ORGAN_SLOT_EARS)
		if(ears)
			ears.damage = 50
	for(var/mob/living/carbon/human/dummy in spawned)
		dummy.name = "manekin do medali"
		dummy.real_name = dummy.name
		dummy.equip_to_slot_or_del(new /obj/item/clothing/under/color/grey(dummy), ITEM_SLOT_ICLOTHING)
