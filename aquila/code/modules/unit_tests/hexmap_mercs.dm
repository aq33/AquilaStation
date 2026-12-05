// AQUILA - najemnicy: progi reputacji, przebudzone frakcje, zapis, rozliczenie kontraktu (raz), zleceniodawca bez
// „Wyklętych” i przesyłka Kuriera z wariantu.
// The upstream assert macros are #undef'd at the end of code/modules/unit_tests/_unit_tests.dm, so this modular test carries its own copies
#define TEST_ASSERT(assertion, reason) if (!(assertion)) { return Fail("Assertion failed: [reason || "No reason"]") }

#define TEST_ASSERT_EQUAL(a, b, message) do { \
	var/lhs = ##a; \
	var/rhs = ##b; \
	if (lhs != rhs) { \
		return Fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); \
	} \
} while (FALSE)

/datum/unit_test/hexmap_mercs
	var/datum/hex_mercs/saved_mercs

/datum/unit_test/hexmap_mercs/Run()
	saved_mercs = GLOB.hex_mercs
	var/datum/hex_mercs/M = new
	GLOB.hex_mercs = M

	// progi z planu: Uwielbiani ≥75, Lubiani ≥40, Akceptowani ≥15, Neutralni, Nielubiani ≤−15, Znienawidzeni ≤−40, Wyklęci ≤−75
	var/list/expected = list("75" = "Uwielbiani", "74" = "Lubiani", "40" = "Lubiani", "15" = "Akceptowani", "14" = "Neutralni", "-14" = "Neutralni", "-15" = "Nielubiani", "-40" = "Znienawidzeni", "-75" = "Wyklęci", "-100" = "Wyklęci")
	for(var/value in expected)
		TEST_ASSERT_EQUAL(hex_rep_tier_name(text2num(value)), expected[value], "Wrong tier for reputation [value]")

	// start kampanii: NT +20, reszta 0; Mroczne Siły i Pustka dopiero po przebudzeniu
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_NT), 20, "Nanotrasen does not start at +20")
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_UNDERWORLD), 0, "The underworld does not start at 0")
	TEST_ASSERT(!M.faction_active(HEX_CLIENT_DARK), "The Dark Powers are active before their awakening")
	M.adjust_rep(HEX_CLIENT_DARK, 30)
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_DARK), 0, "Reputation with a sleeping faction changed")
	TEST_ASSERT(!M.faction_active("syndicate"), "The Syndicate has a reputation")
	M.adjust_rep(HEX_CLIENT_NT, 500)
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_NT), HEX_REP_MAX, "Reputation is not capped")

	// zapis kampanii
	M.awakened[HEX_CLIENT_VOID] = TRUE
	M.adjust_rep(HEX_CLIENT_VOID, -42)
	var/datum/hex_mercs/loaded = new
	loaded.load(json_decode(json_encode(M.serialize())))
	TEST_ASSERT_EQUAL(loaded.get_rep(HEX_CLIENT_NT), HEX_REP_MAX, "Reputation was not loaded")
	TEST_ASSERT(loaded.faction_active(HEX_CLIENT_VOID), "The awakening of the Void was not loaded")
	TEST_ASSERT_EQUAL(loaded.get_rep(HEX_CLIENT_VOID), -42, "Reputation with the Void was not loaded")

	// kontrakt Półświatka: +15 u zleceniodawcy, −10 u NT, rozliczony tylko raz
	M.reputation[HEX_CLIENT_NT] = 20
	M.reputation[HEX_CLIENT_UNDERWORLD] = 0
	var/datum/overmap_gamemode/courier/mode = new
	mode.contract_client = HEX_CLIENT_UNDERWORLD
	mode.settle_contract(TRUE)
	mode.settle_contract(TRUE)
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_UNDERWORLD), HEX_REP_CONTRACT_WIN, "A won contract did not pay the client once")
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_NT), 20 + HEX_REP_CONTRACT_RIVAL, "A won contract did not cost the rival")
	qdel(mode)

	// niewykonany kontrakt: −5
	var/datum/overmap_gamemode/courier/failed = new
	failed.contract_client = HEX_CLIENT_WIZARDS
	failed.settle_contract(FALSE)
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_WIZARDS), HEX_REP_CONTRACT_FAIL, "A failed contract did not cost reputation")
	TEST_ASSERT(!(/datum/overmap_objective/cargo/transfer/aquila_contract/weapons in failed.random_objectives), "The NT courier can roll a client parcel")

	// przesyłka z wariantu zastępuje jeden ładunek Kuriera
	failed.objectives = list(new /datum/overmap_objective/cargo/transfer/documents)
	failed.add_contract_cargo(/datum/overmap_objective/cargo/transfer/aquila_contract/weapons)
	TEST_ASSERT_EQUAL(length(failed.objectives), 1, "The client parcel did not replace a courier cargo")
	TEST_ASSERT(istype(failed.objectives[1], /datum/overmap_objective/cargo/transfer/aquila_contract/weapons), "The courier has no client parcel")
	// Kurier z samymi darowiznami: przesyłka też zastępuje ładunek, nie dochodzi jako czwarty cel
	QDEL_LIST(failed.objectives)
	failed.objectives = list(new /datum/overmap_objective/cargo/donation/food)
	failed.add_contract_cargo(/datum/overmap_objective/cargo/transfer/aquila_contract/weapons)
	TEST_ASSERT_EQUAL(length(failed.objectives), 1, "The client parcel was added next to a donation instead of replacing it")
	QDEL_LIST(failed.objectives)
	qdel(failed)

	// wymuszony powrót po przypomnieniach woła victory() bez wykonanych celów: kontrakt przepada, sławy nie ma
	var/datum/overmap_gamemode/courier/forced = new
	forced.contract_client = HEX_CLIENT_UNDERWORLD
	forced.objectives = list(new /datum/overmap_objective/cargo/donation/food)
	TEST_ASSERT(!forced.objectives_done(), "An objective in progress counts as done")
	var/underworld_before = M.get_rep(HEX_CLIENT_UNDERWORLD)
	var/fame_before = M.fame
	var/saved_override = SSovermap_mode.admin_override
	var/saved_completed = SSovermap_mode.objectives_completed
	SSovermap_mode.admin_override = TRUE // victory() kończy się przed głosowaniem i skokiem powrotnym
	forced.victory()
	SSovermap_mode.admin_override = saved_override
	SSovermap_mode.objectives_completed = saved_completed
	TEST_ASSERT_EQUAL(M.get_rep(HEX_CLIENT_UNDERWORLD), underworld_before + HEX_REP_CONTRACT_FAIL, "A forced return paid an unfinished contract")
	TEST_ASSERT_EQUAL(M.fame, fame_before, "A forced return gave fame for an unfinished mission")
	TEST_ASSERT(!forced.fame_awarded, "A forced return marked the mission fame as awarded")
	QDEL_LIST(forced.objectives)
	qdel(forced)

	// „Wyklęci” nie dostają kontraktów: patrol ma tylko wariant NT
	M.reputation[HEX_CLIENT_NT] = -80
	TEST_ASSERT(!hex_roll_contract_client(/datum/overmap_gamemode/patrol), "An outcast company got a contract from Nanotrasen")
	M.reputation[HEX_CLIENT_NT] = 20
	TEST_ASSERT_EQUAL(hex_roll_contract_client(/datum/overmap_gamemode/patrol), HEX_CLIENT_NT, "Patrol has no Nanotrasen client")
	TEST_ASSERT(!hex_roll_contract_client(/datum/overmap_gamemode/shakedown), "The shakedown cruise has a client")

	// każda misja do wyboru poza rejsem próbnym ma kontrakt (nowa misja bez wariantów nie przejdzie po cichu)
	for(var/tag in GLOB.mission_choice_names)
		TEST_ASSERT(tag == "shakedown" || length(GLOB.hex_contract_variants[tag]), "Mission [tag] has no contract variants in war_contracts.dm")

	// warianty: znane frakcje i ładunki
	for(var/tag in GLOB.hex_contract_variants)
		var/list/variants = GLOB.hex_contract_variants[tag]
		for(var/client in variants)
			TEST_ASSERT(GLOB.hex_rep_factions[client], "Mission [tag] has a variant for an unknown faction [client]")
			for(var/rival in variants[client]["rivals"])
				TEST_ASSERT(GLOB.hex_rep_factions[rival], "Mission [tag] ([client]) has an unknown rival [rival]")
			var/cargo = variants[client]["cargo"]
			TEST_ASSERT(!cargo || ispath(cargo, /datum/overmap_objective/cargo/transfer/aquila_contract), "Mission [tag] ([client]) has a bad parcel [cargo]")

/datum/unit_test/hexmap_mercs/Destroy()
	GLOB.hex_mercs = saved_mercs
	return ..()

#undef TEST_ASSERT
#undef TEST_ASSERT_EQUAL
