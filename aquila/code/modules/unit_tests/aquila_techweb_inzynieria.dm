// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }
#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Assertion failed: Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/// AQUILA - projekty techwebu inżynierii, zaopatrzenia i górnictwa są w swoich węzłach
/datum/unit_test/aquila_techweb_inzynieria_designs

/datum/unit_test/aquila_techweb_inzynieria_designs/Run()
	var/list/expected = list(
		"rcd_upgrade_furnishing" = "rcd_upgrade",
		"rcd_upgrade_anti_interrupt" = "rcd_upgrade",
		"rcd_upgrade_cooling" = "rcd_upgrade",
		"rpd_upgrade_unwrench" = "rcd_upgrade",
		"rtd_loaded" = "exp_tools",
		"atmos_thermal" = "engineering",
		"oxygen_candle" = "engineering",
		"atmos_shield_gen" = "emp_basic",
		"bolter_wrench" = "adv_engi",
		"tinkerer_gloves" = "adv_engi",
		"generic_tank" = "adv_engi",
		"emitter_disk_stamina" = "exp_tools",
		"emitter_disk_healing" = "adv_biotech",
		"emitter_disk_incendiary" = "adv_plasma",
		"emitter_disk_magnetic" = "emp_basic",
		"lava_rods" = "basic_mining",
	)
	for(var/design_id in expected)
		var/datum/design/design = SSresearch.techweb_design_by_id(design_id)
		TEST_ASSERT(design != SSresearch.error_design, "Design [design_id] does not exist")
		var/datum/techweb_node/node = SSresearch.techweb_node_by_id(expected[design_id])
		TEST_ASSERT(node != SSresearch.error_node, "Node [expected[design_id]] does not exist")
		TEST_ASSERT(design_id in node.design_ids, "Design [design_id] is not in node [expected[design_id]]")

	// Stany ikon w nowych plikach .dmi (przedmiot, ubrany, w rękach)
	var/list/item_types = list(
		/obj/item/clothing/glasses/meson/engine/atmos_imaging,
		/obj/item/wrench/bolter,
		/obj/item/clothing/gloves/tinkerer,
		/obj/item/oxygen_candle,
		/obj/item/tank/internals/generic,
		/obj/item/construction/rtd,
	)
	for(var/obj/item/item_type as anything in item_types)
		TEST_ASSERT(icon_exists(initial(item_type.icon), initial(item_type.icon_state)), "[item_type] has no icon state [initial(item_type.icon_state)]")
		var/inhand_state = initial(item_type.item_state)
		TEST_ASSERT(icon_exists(initial(item_type.lefthand_file), inhand_state), "[item_type] has no left hand state [inhand_state]")
		TEST_ASSERT(icon_exists(initial(item_type.righthand_file), inhand_state), "[item_type] has no right hand state [inhand_state]")
	TEST_ASSERT(icon_exists('aquila/icons/obj/engineering_techweb.dmi', "lavarods"), "engineering_techweb.dmi has no state lavarods")
	for(var/state in list("oxycandle_on", "oxycandle_burnt", "rtd_empty", "rtd_charge1", "rtd_charge10", "thermal_overlay", "trayson-atmospheric-thermal"))
		TEST_ASSERT(icon_exists('aquila/icons/obj/engineering_techweb.dmi', state), "engineering_techweb.dmi has no state [state]")
	for(var/state in list("trayson-", "trayson-atmospheric-thermal", "tinker_gloves", "generic_tank"))
		TEST_ASSERT(icon_exists('aquila/icons/mob/clothing/engineering_techweb_worn.dmi', state), "engineering_techweb_worn.dmi has no state [state]")
	for(var/state in list("atmosshield", "active", "wantpower", "field-0", "field-1", "field-2", "field-3", "field-4", "field-8", "field-12"))
		TEST_ASSERT(icon_exists('aquila/icons/obj/machines/atmos_shield_gen.dmi', state), "atmos_shield_gen.dmi has no state [state]")

/// AQUILA - RCD: meble z ulepszeniem, kara za kilka budów naraz bez chłodzenia, hologram, który da się zbić
/datum/unit_test/aquila_techweb_rcd_upgrades

/datum/unit_test/aquila_techweb_rcd_upgrades/Run()
	var/mob/living/carbon/human/engineer = allocate(/mob/living/carbon/human)
	var/obj/item/construction/rcd/rcd = allocate(/obj/item/construction/rcd/loaded)
	engineer.put_in_active_hand(rcd)
	rcd.delay_mod = 0
	rcd.mode = RCD_FURNISHING
	rcd.furnish_type = /obj/structure/chair
	var/turf/open/floor/build_turf = get_step(run_loc_floor_bottom_left, NORTH)

	TEST_ASSERT(!rcd.rcd_create(build_turf, engineer), "The RCD built furniture without the furnishing upgrade")
	TEST_ASSERT(!(locate(/obj/structure/chair) in build_turf), "A chair appeared without the furnishing upgrade")

	var/obj/item/rcd_upgrade/furnishing/furnishing_disk = allocate(/obj/item/rcd_upgrade/furnishing)
	rcd.attackby(furnishing_disk, engineer)
	TEST_ASSERT(rcd.upgrade & RCD_UPGRADE_FURNISHING, "The furnishing disk did not install")
	var/obj/item/construction/rtd/rtd = allocate(/obj/item/construction/rtd)
	var/obj/item/rcd_upgrade/cooling/cooling_disk = allocate(/obj/item/rcd_upgrade/cooling)
	rtd.attackby(cooling_disk, engineer)
	TEST_ASSERT(!QDELETED(cooling_disk), "The RTD ate an RCD-only upgrade disk")
	TEST_ASSERT(!(rtd.upgrade & RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN), "The RTD took an RCD-only upgrade")
	var/old_matter = rcd.matter
	TEST_ASSERT(rcd.rcd_create(build_turf, engineer), "The upgraded RCD did not build a chair")
	var/obj/structure/chair/chair = locate(/obj/structure/chair) in build_turf
	TEST_ASSERT(chair, "No chair on the turf after building")
	TEST_ASSERT_EQUAL(rcd.matter, old_matter - 4, "A chair should cost 4 matter")
	TEST_ASSERT(!rcd.rcd_create(build_turf, engineer), "The RCD built a second chair on the same turf")
	qdel(chair)

	rcd.current_active_effects = 2
	TEST_ASSERT_EQUAL(rcd.aq_rcd_upgrade_delay(10), 30, "A second parallel build should take 3x longer")
	rcd.upgrade |= RCD_UPGRADE_NO_FREQUENT_USE_COOLDOWN
	TEST_ASSERT_EQUAL(rcd.aq_rcd_upgrade_delay(10), 10, "The cooling upgrade should remove the parallel build penalty")
	rcd.current_active_effects = 0

	var/obj/effect/constructing_effect/hologram = new(build_turf, 50, RCD_FLOORWALL, NONE)
	TEST_ASSERT(hologram.obj_flags & CAN_BE_HIT, "The construction hologram cannot be hit")
	hologram.attack_hand(engineer)
	TEST_ASSERT(QDELETED(hologram), "Hitting the construction hologram did not break it")

	var/obj/effect/constructing_effect/sturdy_hologram = new(build_turf, 50, RCD_FLOORWALL, RCD_UPGRADE_ANTI_INTERRUPT)
	sturdy_hologram.attack_hand(engineer)
	TEST_ASSERT(!QDELETED(sturdy_hologram), "The anti-interrupt hologram broke when hit")
	qdel(sturdy_hologram)

/// AQUILA - RPD z ulepszeniem odkręcania w trybie Niszczenie odkręca rurę i zabiera część
/datum/unit_test/aquila_techweb_rpd_unwrench

/datum/unit_test/aquila_techweb_rpd_unwrench/Run()
	var/mob/living/carbon/human/engineer = allocate(/mob/living/carbon/human)
	var/obj/item/pipe_dispenser/rpd = allocate(/obj/item/pipe_dispenser)
	engineer.put_in_active_hand(rpd)
	rpd.toolspeed = 0
	rpd.mode = 5 // BUILD_MODE | DESTROY_MODE (#undef na końcu RPD.dm): sam tryb Niszczenie rozebrałby rurę i bez ulepszenia
	var/turf/pipe_turf = get_step(run_loc_floor_bottom_left, NORTHEAST)
	var/obj/machinery/atmospherics/pipe/simple/general/visible/pipe = allocate(/obj/machinery/atmospherics/pipe/simple/general/visible, pipe_turf, TRUE, EAST)
	SSair.setup_template_machinery(list(pipe))

	rpd.pre_attack(pipe, engineer)
	TEST_ASSERT(!QDELETED(pipe), "The RPD without the unwrench upgrade took the pipe apart with build mode on")

	var/obj/item/rpd_upgrade/unwrench/disk = allocate(/obj/item/rpd_upgrade/unwrench)
	rpd.attackby(disk, engineer)
	TEST_ASSERT(rpd.upgrade_flags & RPD_UPGRADE_UNWRENCH, "The unwrench disk did not install")
	rpd.pre_attack(pipe, engineer)
	TEST_ASSERT(QDELETED(pipe), "The upgraded RPD did not unwrench the pipe")
	TEST_ASSERT(!(locate(/obj/item/pipe) in pipe_turf), "The unwrenched pipe part was left on the floor")

/// AQUILA - RTD kładzie płytkę na poszyciu, kopiuje wzór z podłogi i zdejmuje ją z powrotem
/datum/unit_test/aquila_techweb_rtd

/datum/unit_test/aquila_techweb_rtd/Run()
	var/mob/living/carbon/human/engineer = allocate(/mob/living/carbon/human)
	var/obj/item/construction/rtd/rtd = allocate(/obj/item/construction/rtd/loaded)
	engineer.put_in_active_hand(rtd)
	var/turf/open/floor/test_turf = get_step(get_step(run_loc_floor_bottom_left, NORTH), NORTH)
	var/original_type = test_turf.type
	var/list/original_baseturfs = islist(test_turf.baseturfs) ? test_turf.baseturfs.Copy() : test_turf.baseturfs
	var/turf/open/floor/plating/plating = test_turf.ChangeTurf(/turf/open/floor/plating)

	TEST_ASSERT(rtd.lay_tile(plating, /obj/item/stack/tile/grid), "The RTD could not lay a tile on plating")
	var/turf/open/floor/laid = locate(plating.x, plating.y, plating.z)
	TEST_ASSERT_EQUAL(laid.type, /turf/open/floor/plasteel/grid, "The RTD laid the wrong floor")
	rtd.selected_design = 1
	TEST_ASSERT(rtd.pick_design(laid, engineer), "The RTD could not copy the floor design")
	TEST_ASSERT_EQUAL(rtd.get_rtd_designs()[rtd.selected_design][2], /obj/item/stack/tile/grid, "The RTD copied the wrong design")
	TEST_ASSERT(rtd.strip_tile(laid), "The RTD could not strip a supported floor")
	var/turf/open/floor/stripped = locate(plating.x, plating.y, plating.z)
	TEST_ASSERT(istype(stripped, /turf/open/floor/plating), "The stripped floor is not plating")
	stripped.ChangeTurf(original_type, original_baseturfs)

/// AQUILA - dysk diody zmienia wiązkę emitera, wyjęty łomem przywraca zwykłą, nie wchodzi przy zamkniętym panelu
/datum/unit_test/aquila_techweb_emitter_disk

/datum/unit_test/aquila_techweb_emitter_disk/Run()
	var/mob/living/carbon/human/engineer = allocate(/mob/living/carbon/human)
	var/obj/machinery/power/emitter/emitter = allocate(/obj/machinery/power/emitter)
	var/obj/item/emitter_disk/stamina/disk = allocate(/obj/item/emitter_disk/stamina)
	engineer.put_in_active_hand(disk)

	emitter.attackby(disk, engineer)
	TEST_ASSERT(isnull(emitter.diskie), "The disk went in with the panel closed")
	emitter.panel_open = TRUE
	emitter.attackby(disk, engineer)
	TEST_ASSERT_EQUAL(emitter.diskie, disk, "The disk did not go in with the panel open")
	TEST_ASSERT_EQUAL(emitter.projectile_type, /obj/item/projectile/beam/emitter/bluelens, "The disk did not change the beam")

	var/obj/item/crowbar/crowbar = allocate(/obj/item/crowbar)
	emitter.crowbar_act(engineer, crowbar)
	TEST_ASSERT(isnull(emitter.diskie), "The crowbar did not remove the disk")
	TEST_ASSERT(disk.loc != emitter, "The removed disk stayed inside the emitter")
	TEST_ASSERT_EQUAL(emitter.projectile_type, /obj/item/projectile/beam/emitter, "The beam did not go back to normal after removing the disk")

/// AQUILA - dwa generatory tarczy zwrócone do siebie rozpinają pole, które zatrzymuje gaz, i sprzątają je po sobie
/datum/unit_test/aquila_techweb_atmos_shield

/datum/unit_test/aquila_techweb_atmos_shield/Run()
	var/turf/start = get_step(run_loc_floor_bottom_left, NORTH)
	var/turf/finish = locate(start.x + 3, start.y, start.z)
	var/obj/machinery/atmos_shield_gen/first = allocate(/obj/machinery/atmos_shield_gen, start)
	var/obj/machinery/atmos_shield_gen/second = allocate(/obj/machinery/atmos_shield_gen, finish)
	first.use_power = NO_POWER_USE
	second.use_power = NO_POWER_USE
	first.setDir(EAST)
	second.setDir(EAST)
	TEST_ASSERT(!first.try_make_fields(), "A field formed between generators that do not face each other")

	second.setDir(WEST)
	first.on = 2 // ATMOS_SHIELDGEN_ACTIVE (#undef na końcu atmos_shield_gen.dm): tak wywołuje to process()
	TEST_ASSERT(first.try_make_fields(), "No field between two generators facing each other")
	TEST_ASSERT_EQUAL(length(first.fields), 4, "The field should cover both generators and the gap between them")
	TEST_ASSERT_EQUAL(second.master, first, "The second generator does not know its master")
	var/turf/open/middle = locate(start.x + 1, start.y, start.z)
	TEST_ASSERT(locate(/obj/effect/atmos_shield) in middle, "No field tile in the gap")
	TEST_ASSERT(!middle.CanAtmosPass(get_step(middle, NORTH)), "The field tile lets gas through")

	first.turn_off()
	TEST_ASSERT(!length(first.fields), "The field stayed after turning the generator off")
	TEST_ASSERT(!(locate(/obj/effect/atmos_shield) in middle), "A field tile stayed after turning the generator off")
	TEST_ASSERT(middle.CanAtmosPass(get_step(middle, NORTH)), "The turf still blocks gas after the field went down")

/// AQUILA - klucz do rygli, rękawice majsterkowicza, świeca tlenowa, pusta butla i kładka nad lawą
/datum/unit_test/aquila_techweb_small_gear

/datum/unit_test/aquila_techweb_small_gear/Run()
	var/mob/living/carbon/human/engineer = allocate(/mob/living/carbon/human)

	// Klucz do rygli
	var/obj/machinery/door/airlock/airlock = allocate(/obj/machinery/door/airlock, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/item/wrench/bolter/bolter = allocate(/obj/item/wrench/bolter)
	engineer.put_in_active_hand(bolter)
	bolter.toolspeed = 0
	airlock.bolt()
	airlock.wrench_act(engineer, bolter)
	TEST_ASSERT(airlock.locked, "The bolter lifted bolts with the airlock panel closed")
	airlock.panel_open = TRUE
	airlock.wrench_act(engineer, bolter)
	TEST_ASSERT(!airlock.locked, "The bolter did not lift the bolts with the panel open")
	engineer.dropItemToGround(bolter)

	// Rękawice majsterkowicza
	var/obj/item/clothing/gloves/tinkerer/gloves = allocate(/obj/item/clothing/gloves/tinkerer)
	TEST_ASSERT(engineer.equip_to_slot_if_possible(gloves, ITEM_SLOT_GLOVES), "Could not put on the tinkerer gloves")
	TEST_ASSERT(HAS_TRAIT(engineer, TRAIT_QUICK_BUILD), "The tinkerer gloves did not give quick build")
	engineer.dropItemToGround(gloves)
	TEST_ASSERT(!HAS_TRAIT(engineer, TRAIT_QUICK_BUILD), "Quick build stayed after taking the gloves off")

	// Świeca tlenowa
	var/turf/open/candle_turf = get_step(get_step(run_loc_floor_bottom_left, NORTHEAST), NORTH)
	var/obj/item/oxygen_candle/candle = allocate(/obj/item/oxygen_candle, candle_turf)
	var/old_oxygen = candle_turf.return_air().get_moles(GAS_O2)
	TEST_ASSERT(candle.ignite(), "The oxygen candle did not light")
	candle.process(1)
	TEST_ASSERT(candle_turf.return_air().get_moles(GAS_O2) > old_oxygen, "The lit oxygen candle did not release oxygen")
	candle.fuel = 1
	candle.process(1)
	TEST_ASSERT(candle.burnt && !candle.on, "The oxygen candle did not burn out")
	TEST_ASSERT(!candle.ignite(), "A burnt out oxygen candle lit again")

	// Pusta butla
	var/obj/item/tank/internals/generic/tank = allocate(/obj/item/tank/internals/generic)
	TEST_ASSERT_EQUAL(tank.air_contents.total_moles(), 0, "The generic tank is not empty")

	// Kładka nad lawą
	var/turf/lava_spot = locate(run_loc_floor_bottom_left.x + 3, run_loc_floor_bottom_left.y + 3, run_loc_floor_bottom_left.z)
	var/original_type = lava_spot.type
	var/list/original_baseturfs = islist(lava_spot.baseturfs) ? lava_spot.baseturfs.Copy() : lava_spot.baseturfs
	var/turf/open/lava/lava = lava_spot.ChangeTurf(/turf/open/lava/smooth)
	var/obj/item/stack/rods/lava/rods = allocate(/obj/item/stack/rods/lava, run_loc_floor_bottom_left, 10)
	var/obj/item/stack/rods/iron_rods = allocate(/obj/item/stack/rods, run_loc_floor_bottom_left, 10)
	lava.attackby(iron_rods, engineer)
	TEST_ASSERT(!(locate(/obj/structure/lattice/catwalk/lava) in lava), "Iron rods built a heatproof catwalk")
	lava.attackby(rods, engineer)
	var/obj/structure/lattice/catwalk/lava/catwalk = locate() in lava
	TEST_ASSERT(catwalk, "Lava rods did not build a catwalk over lava")
	TEST_ASSERT_EQUAL(rods.get_amount(), 8, "A catwalk should take two lava rods")
	TEST_ASSERT(lava.is_safe(), "Lava under the heatproof catwalk is still dangerous")
	var/obj/item/stack/tile/plasteel/tiles = allocate(/obj/item/stack/tile/plasteel, run_loc_floor_bottom_left, 5)
	catwalk.attackby(tiles, engineer)
	var/turf/covered = locate(lava_spot.x, lava_spot.y, lava_spot.z)
	TEST_ASSERT(istype(covered, /turf/open/floor/plating), "A floor tile on the heatproof catwalk did not make plating")
	TEST_ASSERT(QDELETED(catwalk), "The catwalk stayed under the new plating")
	covered.ChangeTurf(original_type, original_baseturfs)

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
