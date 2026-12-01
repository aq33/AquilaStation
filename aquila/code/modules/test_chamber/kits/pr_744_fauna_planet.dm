// Fauna planet: nowe moby wg typów planet (moby_03_plan_portu), po jednym zestawie na grupę.
// Większość mobów jest wroga: przed odpaleniem zestawu włącz sobie godmode albo weź broń.

/datum/test_chamber_kit/pr_744_fauna_wulkan
	name = "PR 744: fauna planety wulkanicznej"
	pr = "aq33/AquilaStation#744"
	description = "1) Żółciowiec zakopuje się, wyskakuje przy celu i pluje żółcią po łuku (czerwone kółko ostrzega), nieprzytomnego połyka, a po śmierci wypluwa. 2) Plugawiec to samo, mocniej. 3) Młody smok popielny zieje ogniem i wybucha płomieniami wokół siebie. 4) Młode homarzysko otchłani szarżuje. 5) Krab magmowy stoi w miejscu, prawie nie łapie oparzeń, bulgocze po trafieniu."
	items = list(
		/mob/living/basic/mining/bileworm = 1,
		/mob/living/basic/mining/bileworm/vileworm = 1,
		/mob/living/basic/mining/ice_whelp/ash = 1,
		/mob/living/basic/mining/lobstrosity/juvenile/lava = 1,
		/mob/living/basic/crab/magma = 1,
		/mob/living/basic/crab/magma/deep = 1,
	)

/datum/test_chamber_kit/pr_744_fauna_lod
	name = "PR 744: fauna planety lodowej"
	pr = "aq33/AquilaStation#744"
	description = "1) Yeti: pierwszy cios przewraca na 2 s, czasem odgryza kończynę (ta wypada), leżącego połyka; po zabiciu yeti ciało wypada. 2) Samak szarżuje z zasadzki, pancerz łagodzi ciosy. 3) Pingwin z granatem: podnieś go i użyj w ręce, po 10 s pikania wybucha; zabity też wybucha. 4) Gronostaj kradnie przedmioty z ziemi (najchętniej ID i broń), oswojony martwą myszą słucha komend. 5) Motłoch śnieżny udaje kupkę śniegu, po 6 s spokoju się leczy. 6) Lisy i młode arktyczne homarzysko (oswaja się rybim mięsem)."
	items = list(
		/mob/living/basic/yeti = 1,
		/mob/living/basic/samak = 1,
		/mob/living/basic/pet/penguin/grenade = 1,
		/mob/living/basic/stoat = 1,
		/mob/living/basic/stoat/kit = 1,
		/mob/living/basic/mining/legion/lesser/snow = 1,
		/mob/living/basic/pet/fox/arctic = 1,
		/mob/living/basic/pet/fox/icemoon = 1,
		/mob/living/basic/mining/lobstrosity/juvenile = 1,
		/obj/item/food/deadmouse = 1,
		/obj/item/food/fishmeat = 2,
	)

/datum/test_chamber_kit/pr_744_fauna_dzungla
	name = "PR 744: fauna dżungli"
	pr = "aq33/AquilaStation#744"
	description = "1) Uderz diyaaba: stado przybiega, ranny ucieka; przecinakiem da się go ostrzyc. 2) Przywódca shantaków zbiera stado i leczy rannych shantaków obok. 3) Roślina ludożerna stoi w miejscu, przyciąga pnączami z 4 pól, ogłusza na 2 s, połyka nieprzytomnego; po jej zabiciu ciało wypada. Nakarmiona mięsem rośnie. 4) Mały amaros leczy rannych obok siebie. 5) Yithianin i tindalos uciekają."
	items = list(
		/mob/living/basic/diyaab = 3,
		/mob/living/basic/shantak/leader = 1,
		/mob/living/basic/shantak = 2,
		/mob/living/basic/maneater = 1,
		/mob/living/basic/plant_mutant = 1,
		/mob/living/basic/dzungla_critter/amaros = 1,
		/mob/living/basic/dzungla_critter/yithian = 1,
		/mob/living/basic/dzungla_critter/tindalos = 1,
		/obj/item/wirecutters = 1,
		/obj/item/food/meat/slab = 2,
	)

/datum/test_chamber_kit/pr_744_fauna_mglista
	name = "PR 744: fauna planety mglistej i gazowego olbrzyma"
	pr = "aq33/AquilaStation#744"
	description = "1) Zabij królową zeq: dzieli się na 3 księżne, każda na 3 zeqlątka, dalej już nie. 2) Zarodnik plazmowy wybucha ogniem przy śmierci. 3) Unoszący się stwór oddaje dopiero po drugim ciosie. 4) Kostka galaretowata połyka nieprzytomnego i się leczy, przyspiesza do dalekiego celu. 5) Kiście sholeańskie strzelają leczącą kuleczką w rannych sojuszników. 6) Szlam wstrzykuje swoją ciecz przy ugryzieniu. 7) Pleśniak i zdeformowane mięso rozbijają przeszkody."
	items = list(
		/mob/living/basic/zeq/queen = 1,
		/mob/living/basic/plasma_spore = 1,
		/mob/living/basic/floating_thing = 1,
		/mob/living/basic/ooze/gelatinous = 1,
		/mob/living/basic/ooze/grapes = 1,
		/mob/living/basic/ooze = 1,
		/mob/living/basic/molder = 1,
		/mob/living/basic/aberrant_flesh = 1,
	)

/datum/test_chamber_kit/pr_744_fauna_woda
	name = "PR 744: fauna wybrzeża i wody"
	pr = "aq33/AquilaStation#744"
	description = "W komorze nie ma wody: ryby, rekin i węgorz rzucają się i duszą (to sprawdza element wodny), zachowanie w wodzie sprawdź na planecie plażowej lub wodnej. 1) Olbrzymi krab chwyta szczypcami (2 s unieruchomienia), miażdży, puszcza nieprzytomnego. 2) Uderz fokę: dorosłe foki i mors atakują ciebie; foczka trzyma się dorosłych; karmienie leczy. 3) Żaba samobójca wybucha przy ataku (bez flaków). 4) Kosmorekin wlecze ofiarę, rekinek wysysa krew."
	items = list(
		/mob/living/basic/giant_crab = 1,
		/mob/living/basic/seal/matriarch = 1,
		/mob/living/basic/seal = 1,
		/mob/living/basic/seal/pup = 1,
		/mob/living/basic/walrus = 1,
		/mob/living/basic/frog/suicide = 1,
		/mob/living/basic/frog/crazy = 1,
		/mob/living/basic/axolotl = 1,
		/mob/living/basic/carp/cosmoshark = 1,
		/mob/living/basic/carp/sharkminnow = 1,
		/mob/living/basic/planet_shark/eel = 1,
		/mob/living/basic/planet_fish/pike = 1,
		/obj/item/food/fishmeat = 2,
	)

/datum/test_chamber_kit/pr_744_fauna_pustynia
	name = "PR 744: fauna pustyni, piasków i skał"
	pr = "aq33/AquilaStation#744"
	description = "1) Wielki skorpion zatruwa przez grube ubranie i czasem unieruchamia szczypcami na 1 s. 2) Kraby rudne po śmierci wysypują 2–4 rudy swojego rodzaju, bananowy jest śliski, uranowy promieniuje. 3) Robak skalny zjada rudę z ziemi, po 10 sztukach zwraca klejnot; karmiony z ręki się oswaja. 4) Szabrownicy robią uniki, strzelec trzyma dystans. 5) Fenek i fretka uciekają, da się je podnieść."
	items = list(
		/mob/living/basic/mining/scorpion = 1,
		/mob/living/basic/ore_crab/iron = 1,
		/mob/living/basic/ore_crab/bananium = 1,
		/mob/living/basic/ore_crab/uranium = 1,
		/mob/living/basic/mining/rockworm = 1,
		/obj/item/stack/ore/iron = 10,
		/mob/living/basic/trooper/looter = 1,
		/mob/living/basic/trooper/looter/ranged = 1,
		/mob/living/basic/pet/fox/fennec = 1,
		/mob/living/basic/pet/ferret = 1,
		/mob/living/basic/mutant_lizard = 1,
	)

/datum/test_chamber_kit/pr_744_fauna_pole
	name = "PR 744: fauna pola bitwy"
	pr = "aq33/AquilaStation#744"
	description = "1) Drony Syndykatu odskakują po trafieniu, po śmierci sypią iskrami i zostawiają łup. 2) Dron z railgunem szumi ostrzegawczo, potem promień przebija kilka osób w linii, ale nie ścianę. 3) Dron artyleryjski robi mały wybuch i trzyma dystans. 4) Dron złomiarski przekopuje skałę. 5) ED-209 Syndykatu nie aresztuje, strzela. 6) Wąż pasiasty: groźny zatruwa, niegroźny prawie nie rani; z bliska examine pokazuje wierszyk."
	items = list(
		/mob/living/basic/syndicate_drone = 1,
		/mob/living/basic/syndicate_drone/railgun = 1,
		/mob/living/basic/syndicate_drone/artillery = 1,
		/mob/living/basic/syndicate_drone/salvage = 1,
		/mob/living/basic/syndicate_drone/hunter_killer = 1,
		/mob/living/basic/bot/secbot/ed209/syndicate = 1,
		/mob/living/basic/trooper/looter/ranged/space = 1,
		/mob/living/basic/snake/banded = 1,
		/mob/living/basic/snake/banded/harmless = 1,
	)

/datum/test_chamber_kit/pr_744_fauna_smietnisko
	name = "PR 744: fauna śmietniska"
	pr = "aq33/AquilaStation#744"
	description = "1) Glokaluch strzela, mafialuch serią, krwawy karaluch przy śmierci chlapie krwią. 2) Chory szczur zaraża grypą i zjada krew z podłogi. 3) Rakowa mysz promieniuje, po śmierci zostawia uran. 4) Hivebot dowódca przyspiesza hiveboty obok; pancerny przyjmuje mniej obrażeń; strażnik wraca na swoje miejsce; żarowy podpala. 5) Zepsuty robot wojskowy strzela z dystansu, z bliska bije."
	items = list(
		/mob/living/basic/cockroach/glockroach = 1,
		/mob/living/basic/cockroach/glockroach/mobroach = 1,
		/mob/living/basic/cockroach/bloodroach = 1,
		/mob/living/basic/smietnisko_diseased_rat = 1,
		/mob/living/basic/mouse/smietnisko_cancer = 1,
		/mob/living/basic/hivebot/polaris/commander = 1,
		/mob/living/basic/hivebot/polaris/armored = 1,
		/mob/living/basic/hivebot/polaris/guard = 1,
		/mob/living/basic/hivebot/polaris/ember = 1,
		/mob/living/basic/hivebot/polaris/laser = 1,
		/mob/living/basic/smietnisko_military_robot = 1,
	)

/datum/test_chamber_kit/pr_744_fauna_ksiezyc
	name = "PR 744: fauna księżyca i asteroid"
	pr = "aq33/AquilaStation#744"
	description = "1) Kosmiczny robak: segmenty idą śladem głowy; przegryza skałę asteroid (nie ściany); zabicie środkowego segmentu zabija ogon, zabicie głowy cały łańcuch. 2) Serce meteoru śpi, zaatakowane wypuszcza kolce pod celem; bicie serca słychać tylko w pobliżu. 3) Pszczoła księżycowa: przytulaj, po 100 razach daje plaster miodu; uderzona woła rój. 4) Kleszcze chodzą rojem i trują, osa żądli, nietoperze odskakują i czasem straszą."
	items = list(
		/mob/living/basic/ksiezyc_space_worm/head = 1,
		/mob/living/basic/ksiezyc_meteor_heart = 1,
		/mob/living/basic/ksiezyc_moon_bee = 1,
		/mob/living/basic/ksiezyc_space_tick = 2,
		/mob/living/basic/ksiezyc_space_wasp = 1,
		/mob/living/basic/bat/ksiezyc_swarm = 1,
		/mob/living/basic/carp/ksiezyc_pike = 1,
	)
