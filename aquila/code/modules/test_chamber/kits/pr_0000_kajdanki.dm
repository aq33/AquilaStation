// aq33/AquilaStation#0000 - Żandarmeria, część 2: kajdanki (przecinanie, przykuwanie przedmiotu, skuwanie dwóch osób, taśma)

/datum/test_chamber_kit/pr_0000_kajdanki
	name = "PR 0000: kajdanki"
	pr = "aq33/AquilaStation#0000"
	description = "Sprawdź w obu trybach sterowania (akcja dodatkowa to prawy przycisk w combat mode albo lewy na intencji rozbrajania). 1) Zakuj człowieka kajdankami z kabla i opaskami: przecinak, nóż bojowy i szczęki życia przecinają je akcją dodatkową; lewy klik przecinakiem nadal przecina kabel. 2) Metalowe kajdanki: przecinak i nóż odmawiają, szczęki życia (1 s) i topór strażacki (3 s) przecinają. 3) Weź walizkę do jednej ręki, kajdanki do drugiej i kliknij walizkę akcją dodatkową: po 4 s jest przykuta, nie da się jej upuścić, schować ani zdjąć w menu rozbierania; w oględzinach postaci jest wpis. Kliknij alert „Przykuty przedmiot”, żeby ją rozkuć (6 s), albo przetnij szczękami. Śmierć i utrata ręki też zdejmują przykucie. To samo z sejfikiem, apteczką, skrzynką z narzędziami, transporterem zwierząt i tarczą. 4) Z kajdankami w ręce przeciągnij człowieka na drugiego (albo siebie na kogoś): po 4 s są skuci razem, ręce mają wolne, a gdy jeden idzie, ciągnie drugiego. Rozkucie: alert (skuwający 6 s, inni 1 min) albo przecięcie. 5) Taśma klejąca: celuj w rękę, bez trybu walki kliknij człowieka: 5 kawałków, 3 s, wyrwanie 15 s, zerwana taśma znika. Kolczasta taśma nie krępuje."
	items = list(
		/obj/item/restraints/handcuffs = 3,
		/obj/item/restraints/handcuffs/cable/zipties = 2,
		/obj/item/restraints/handcuffs/cable/red = 1,
		/obj/item/wirecutters = 1,
		/obj/item/kitchen/knife/combat = 1,
		/obj/item/powertool/jaws_of_life = 1,
		/obj/item/fireaxe = 1,
		/obj/item/storage/briefcase = 1,
		/obj/item/storage/lockbox = 1,
		/obj/item/storage/firstaid/regular = 1,
		/obj/item/storage/toolbox/mechanical = 1,
		/obj/item/pet_carrier = 1,
		/obj/item/shield/riot = 1,
		/obj/item/stack/sticky_tape = 2,
		/obj/item/stack/sticky_tape/pointy = 1,
		/mob/living/carbon/human = 2,
	)
