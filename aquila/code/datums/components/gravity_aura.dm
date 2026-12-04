// Aura grawitacji liczy, ile aur o danej sile obejmuje moba (hooki AQ EDIT w code/datums/components/gravity_aura.dm).
// /datum/element/forced_gravity jest bespoke po sile, więc dwie aury o tej samej sile (dwie przenośne jednostki,
// jednostka 1G przy szczelinie karpi) dzieliły jeden element: druga rzucała stack_trace przy rejestracji sygnału,
// a wyłączenie pierwszej zdejmowało grawitację, choć mob dalej stał w drugiej.

/// Cecha liczona po źródłach (REF aury): mob jest w zasięgu co najmniej jednej aury o danej sile
#define AURA_GRAVITY_TRAIT(strength) "aura_gravity_[strength]"

/// Daje mobowi grawitację tej aury. Element dokłada tylko pierwsza aura o danej sile.
/datum/component/gravity_aura/proc/aq_apply_gravity(mob/living/target)
	var/trait = AURA_GRAVITY_TRAIT(gravity_strength)
	if(!HAS_TRAIT(target, trait))
		target.AddElement(/datum/element/forced_gravity, gravity_strength)
	ADD_TRAIT(target, trait, REF(src))

/// Zabiera mobowi grawitację tej aury. Element znika dopiero, gdy nie obejmuje go żadna inna aura o tej sile.
/datum/component/gravity_aura/proc/aq_remove_gravity(mob/living/target)
	var/trait = AURA_GRAVITY_TRAIT(gravity_strength)
	REMOVE_TRAIT(target, trait, REF(src))
	if(!HAS_TRAIT(target, trait))
		target.RemoveElement(/datum/element/forced_gravity, gravity_strength)

/// Zmienia siłę działającej aury bez zdejmowania jej, więc moby w zasięgu nie tracą grawitacji ani na chwilę
/datum/component/gravity_aura/proc/aq_set_strength(new_strength)
	if(new_strength == gravity_strength)
		return
	for(var/mob/living/holder as anything in current_alerts)
		aq_remove_gravity(holder)
	gravity_strength = new_strength
	for(var/mob/living/holder as anything in current_alerts)
		aq_apply_gravity(holder)

#undef AURA_GRAVITY_TRAIT
