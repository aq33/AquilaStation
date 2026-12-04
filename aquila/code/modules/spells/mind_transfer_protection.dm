/**
 * AQUILA - ochrona przed zamianą umysłów.
 *
 * `TRAIT_NO_MINDSWAP` nakłada awatar bitrunnera (i inne chronione ciała), ale stara zamiana umysłów
 * czarodzieja go nie sprawdzała. Z tej procki korzysta też event tasowania umysłów (`shuffleminds`),
 * księga zamiany umysłów i psioniczna zamiana, więc jedno sprawdzenie zamyka wszystkie drogi.
 */
/obj/effect/proc_holder/spell/targeted/mind_transfer/cast(list/targets, mob/living/user = usr, distanceoverride, silent = FALSE)
	if(length(targets) == 1 && !mindswap_allowed(targets[1], user, silent))
		return FALSE
	return ..()

/// FALSE, gdy któraś ze stron jest chroniona przed zamianą umysłów
/obj/effect/proc_holder/spell/targeted/mind_transfer/proc/mindswap_allowed(mob/living/target, mob/living/user, silent = FALSE)
	if(istype(target) && HAS_TRAIT(target, TRAIT_NO_MINDSWAP))
		if(!silent && user)
			to_chat(user, span_warning("Ten umysł jest nieosiągalny, coś trzyma go w miejscu!"))
		return FALSE
	if(istype(user) && HAS_TRAIT(user, TRAIT_NO_MINDSWAP))
		if(!silent && user)
			to_chat(user, span_warning("Twój umysł jest przykuty do tego ciała!"))
		return FALSE
	return TRUE
