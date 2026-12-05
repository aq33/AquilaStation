// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - audyt 5.12.2026: cena zamówienia w restauracji. Wersja restauracji bez ..() w venues.dm stała po
/// nadpisaniach z soup_extras.dm i cooking_recipe.dm, więc zupa na zamówienie i premia za jakość dania nic nie dawały
/datum/unit_test/aquila_restaurant_order_price

/datum/unit_test/aquila_restaurant_order_price/Run()
	var/datum/venue/restaurant/venue = SSrestaurant.get_venue(/datum/venue/restaurant)
	var/obj/item/food/meatball/food = allocate(/obj/item/food/meatball)

	TEST_ASSERT_EQUAL(venue.get_order_price(food, /obj/item/food/meatball), FOOD_PRICE_NORMAL, "Zwykłe danie bez ceny ma cenę domyślną")

	var/datum/custom_order/soup/bisque/soup_order = new(venue)
	TEST_ASSERT_EQUAL(venue.get_order_price(food, soup_order), FOOD_PRICE_EXOTIC, "Zupa na zamówienie nie ma swojej ceny")
	qdel(soup_order)

	food.cooking_quality = 2
	TEST_ASSERT_EQUAL(venue.get_order_price(food, /obj/item/food/meatball), round(FOOD_PRICE_NORMAL * 1.5), "Znakomite danie nie dostaje premii +50%")
	food.venue_value = 200
	TEST_ASSERT_EQUAL(venue.get_order_price(food, /obj/item/food/meatball), 300, "Premia za jakość nie liczy się od ceny dania")

#undef TEST_ASSERT_EQUAL
