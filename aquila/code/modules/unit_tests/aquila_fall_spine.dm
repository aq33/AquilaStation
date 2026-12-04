/// AQUILA - uraz kręgosłupa po upadku z piętra (aquila/code/modules/wounds/spinal.dm): jedno piętro nigdy nie łamie
/// kręgosłupa, dwa piętra czasem kończą się bez urazu, trzy i więcej zawsze dają uraz, a prawdziwy upadek go zadaje.
/datum/unit_test/aquila_fall_spine

/datum/unit_test/aquila_fall_spine/Run()
	var/one_floor_injured = 0
	var/two_floors_clean = 0
	var/two_floors_injured = 0
	var/three_floors_broken = 0
	for(var/i in 1 to 300)
		var/one = aq_fall_spine_severity(1)
		if(one >= WOUND_SEVERITY_CRITICAL)
			return Fail("Upadek z jednego piętra złamał kręgosłup")
		if(one)
			one_floor_injured++
		var/two = aq_fall_spine_severity(2)
		if(two)
			two_floors_injured++
		else
			two_floors_clean++
		var/three = aq_fall_spine_severity(3)
		if(!three)
			return Fail("Upadek z trzech pięter skończył się bez urazu kręgosłupa")
		if(three >= WOUND_SEVERITY_CRITICAL)
			three_floors_broken++
	// 4% z 300: średnio 12, a więcej niż 60 przy tej szansie praktycznie się nie zdarza
	if(one_floor_injured > 60)
		return Fail("Upadek z jednego piętra uszkodził kręgosłup [one_floor_injured] razy na 300")
	if(!two_floors_clean || !two_floors_injured)
		return Fail("Upadek z dwóch pięter: bez urazu [two_floors_clean], z urazem [two_floors_injured] na 300 (oczekiwane oba)")
	if(!three_floors_broken || three_floors_broken == 300)
		return Fail("Upadek z trzech pięter złamał kręgosłup [three_floors_broken] razy na 300 (oczekiwane część)")

	// prawdziwy upadek z trzech pięter zadaje uraz kręgosłupa
	var/mob/living/carbon/human/faller = allocate(/mob/living/carbon/human)
	faller.ZImpactDamage(get_turf(faller), 3)
	var/obj/item/bodypart/chest = faller.get_bodypart(BODY_ZONE_CHEST)
	if(!(locate(/datum/wound/spinal) in chest.wounds))
		return Fail("Upadek z trzech pięter nie zadał urazu kręgosłupa")
