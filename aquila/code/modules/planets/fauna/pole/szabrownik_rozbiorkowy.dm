// AQUILA - fauna planet, grupa pole: szabrownicy rozbiórkowi (łupieżcy wraków w starych skafandrach).
// Port: Skyrat modular_skyrat/master_files/code/modules/mob/living/simple_animal/hostile/grabbagmob.dm (looter/ranged/space
// „Looter Shipbreaker” i looter/ranged/space/laser), AGPLv3, jako podtypy szabrownika strzelca z grupy pustynia.
// Sprite'y: Skyrat modular_skyrat/master_files/icons/mob/newmobs.dmi (scavsmg, scavlaser), CC BY-SA 3.0.
// Jak w Skyracie: pistolet 9 mm albo laser, chodzi w próżni i na mrozie, trzyma dystans 5 kratek, bez uników.
// Różnica: wariant z laserem ma w Skyracie tę samą nazwę co szabrownik z miażdżycielem („Looter Heavy”), tu własną.

/mob/living/basic/trooper/looter/ranged/space
	name = "szabrownik rozbiórkowy"
	desc = "Szabrownik w przestarzałym skafandrze, pewnie przybył tu po złom."
	icon = 'aquila/icons/planets/fauna/pole/szabrownik_rozbiorkowy.dmi'
	icon_state = "scavsmg"
	icon_living = "scavsmg"
	spacewalk = TRUE
	unsuitable_atmos_damage = 0
	minimum_survivable_temperature = 0
	casing_type = /obj/item/ammo_casing/c9mm
	projectile_sound = 'sound/weapons/gunshot.ogg'

/mob/living/basic/trooper/looter/ranged/space/laser
	name = "szabrownik rozbiórkowy z laserem"
	desc = "Szabrownik rozbierający wraki, uzbrojony w karabin laserowy."
	icon_state = "scavlaser"
	icon_living = "scavlaser"
	casing_type = null
	projectile_type = /obj/item/projectile/beam/laser
	projectile_sound = 'sound/weapons/laser3.ogg'
