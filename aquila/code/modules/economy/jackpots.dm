// AQUILA - kumulacje loterii i zdrapek zapisywane między rundami (rosną, aż ktoś wygra)

#ifdef UNIT_TESTS
#define AQUILA_JACKPOT_DEFAULT_JSON "data/aquila_jackpots_test.json"
#else
#define AQUILA_JACKPOT_DEFAULT_JSON "data/aquila_jackpots.json"
#endif

/// Plik z kumulacjami (testy podmieniają ścieżkę, żeby nie ruszać prawdziwych pul)
GLOBAL_VAR_INIT(aquila_jackpot_json_path, AQUILA_JACKPOT_DEFAULT_JSON)
/// Kumulacja zdrapek: część ceny każdej zdrapanej zdrapki, wypłacana w całości przy trafieniu pola kumulacji
GLOBAL_VAR_INIT(aquila_scratchcard_jackpot, 0)

/// Wczytuje obie kumulacje przy starcie rundy. Brak albo uszkodzony plik zostawia pule na zero.
/proc/aquila_jackpots_load()
	var/path = GLOB.aquila_jackpot_json_path
	if(!fexists(path))
		return FALSE
	var/raw = rustg_file_read(path)
	if(!raw)
		return FALSE
	var/list/decoded
	try
		decoded = json_decode(raw)
	catch
		return FALSE
	if(!islist(decoded))
		return FALSE
	GLOB.aquila_lottery_pool = max(0, round(text2num("[decoded["lottery_pool"]]") || 0))
	GLOB.aquila_scratchcard_jackpot = max(0, round(text2num("[decoded["scratchcard_jackpot"]]") || 0))
	return TRUE

/// Zapisuje obie kumulacje po każdej zmianie (kupno losu, losowanie, zdrapanie), żeby przetrwały koniec rundy i restart
/proc/aquila_jackpots_save()
	var/list/data = list(
		"lottery_pool" = round(GLOB.aquila_lottery_pool),
		"scratchcard_jackpot" = round(GLOB.aquila_scratchcard_jackpot),
	)
	return !rustg_file_write(json_encode(data), GLOB.aquila_jackpot_json_path)

#undef AQUILA_JACKPOT_DEFAULT_JSON
