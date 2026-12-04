// NAUKA C (PSI1): moce z dziedziny „Energetyka” (Bay, Aurora, Sojourn). Pirokinezę, kriokinezę, porażenie, laser z oczu,
// błysk i termoregulację dają istniejące mutacje.

/// Iskra (Bay, Sojourn): iskry przed tobą, zapala papierosa w dłoni albo w ustach
/datum/action/cooldown/spell/psionic/spark
	name = "Iskra"
	desc = "Krzesze iskry przed tobą. Zapala papierosa w dłoni albo w ustach, ale może też wzniecić pożar."
	button_icon_state = "sacredflame"
	psi_domain = PSI_DOMAIN_ENERGISTICS
	cooldown_time = 3 SECONDS
	glimmer_min = 0
	glimmer_max = 1

/datum/action/cooldown/spell/psionic/spark/cast(atom/cast_on)
	. = ..()
	var/obj/item/clothing/mask/cigarette/cig = owner.get_active_held_item()
	if(!istype(cig) && iscarbon(owner))
		var/mob/living/carbon/carbon_owner = owner
		cig = carbon_owner.wear_mask
	if(istype(cig) && !cig.lit)
		cig.light(span_notice("[owner] pstryka palcami i [cig] zaczyna się żarzyć."))
		return
	do_sparks(3, FALSE, get_step(owner, owner.dir))

/// Pocisk psioniczny (Aurora: Air Bullet, Sojourn: Kinetic Orb)
/datum/action/cooldown/spell/psionic/psi_bolt
	name = "Pocisk psioniczny"
	desc = "Wystrzeliwuje w kliknięty cel pocisk zgęszczonej myśli. Obrażenia rosną z rangą."
	button_icon_state = "arcane_barrage"
	psi_domain = PSI_DOMAIN_ENERGISTICS
	psi_range = 9
	psi_target_living = FALSE
	cooldown_time = 4 SECONDS
	glimmer_min = 1
	glimmer_max = 3

/datum/action/cooldown/spell/psionic/psi_bolt/cast(atom/cast_on)
	. = ..()
	var/obj/item/projectile/psionic_bolt/bolt = new(get_turf(owner))
	bolt.damage = 10 + psi_rank() * 3
	bolt.firer = owner
	bolt.preparePixelProjectile(cast_on, owner)
	bolt.fire()
	playsound(owner, 'sound/magic/magic_missile.ogg', 40, TRUE)

/obj/item/projectile/psionic_bolt
	name = "pocisk psioniczny"
	icon_state = "spell"
	damage = 15
	damage_type = BRUTE
	nodamage = FALSE
	flag = "energy"
	range = 9

/// Pocisk leci na kliknięty kafel, więc osłonę sprawdza dopiero przy trafieniu: rozprasza się na osłoniętym umyśle
/obj/item/projectile/psionic_bolt/prehit_pierce(atom/target)
	var/mob/living/victim = target
	if(istype(victim) && victim.psionic_shielded())
		to_chat(victim, span_notice("Czujesz, jak coś muska twój umysł i odbija się od osłony."))
		return PROJECTILE_DELETE_WITHOUT_HITTING
	return ..()

/// Piorun (Aurora, Lightning): wyładowanie w cel
/datum/action/cooldown/spell/psionic/lightning
	name = "Piorun"
	desc = "Ciska wyładowaniem elektrycznym w kliknięty cel."
	button_icon_state = "lightning"
	psi_domain = PSI_DOMAIN_ENERGISTICS
	psi_range = 7
	cooldown_time = 20 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/lightning/cast(mob/living/cast_on)
	. = ..()
	owner.Beam(cast_on, icon_state = "lightning[rand(1, 12)]", time = 5)
	cast_on.electrocute_act(15 + psi_rank() * 3, owner, 1, TRUE)
	playsound(cast_on, 'sound/magic/lightningbolt.ogg', 50, TRUE)
	log_combat(owner, cast_on, "struck with psionic lightning")

/// Ładowanie ogniw (Aurora: Charge, Sojourn): ładuje ogniwo w trzymanym przedmiocie
/datum/action/cooldown/spell/psionic/charge_cell
	name = "Ładowanie ogniw"
	desc = "Ładuje ogniwo trzymanego przedmiotu. Im wyższa ranga, tym więcej energii."
	button_icon_state = "charge"
	psi_domain = PSI_DOMAIN_ENERGISTICS
	cooldown_time = 30 SECONDS
	glimmer_min = 2
	glimmer_max = 5

/datum/action/cooldown/spell/psionic/charge_cell/cast(atom/cast_on)
	. = ..()
	var/obj/item/held = owner.get_active_held_item()
	var/obj/item/stock_parts/cell/cell = istype(held, /obj/item/stock_parts/cell) ? held : held?.get_cell()
	if(!cell)
		to_chat(owner, span_warning("W twojej dłoni nie ma niczego z ogniwem."))
		return
	cell.give(cell.maxcharge * 0.1 * psi_rank())
	held.update_icon()
	to_chat(owner, span_notice("Przelewasz energię umysłu w [held]."))

/// Zakłócenie (Bay: Disrupt, Aurora: Ion Blast): impuls EMP na kaflach wokół ciebie, ty jesteś osłonięty
/datum/action/cooldown/spell/psionic/disrupt
	name = "Zakłócenie"
	desc = "Impuls elektromagnetyczny na wszystko obok ciebie. Twoje rzeczy są bezpieczne."
	button_icon_state = "emp"
	psi_domain = PSI_DOMAIN_ENERGISTICS
	cooldown_time = 30 SECONDS
	glimmer_min = 3
	glimmer_max = 8

/datum/action/cooldown/spell/psionic/disrupt/cast(atom/cast_on)
	. = ..()
	var/severity = psi_rank() >= 4 ? EMP_HEAVY : EMP_LIGHT
	for(var/turf/near_turf in orange(1, owner))
		near_turf.emp_act(severity)
		for(var/atom/movable/thing in near_turf)
			thing.emp_act(severity)
	new /obj/effect/temp_visual/emp/pulse(get_turf(owner))
	playsound(owner, 'sound/weapons/zapbang.ogg', 50, TRUE)
