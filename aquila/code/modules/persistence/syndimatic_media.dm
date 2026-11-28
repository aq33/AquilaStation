/*
 * #45: Warstwa mediów PNG oraz pamięć podręczna LRU dla miniatur Syndimatic.
 * Współdzieli trwałe pliki PNG w data/persistence/media/photos/<md5>.png z modułem #11,
 * ograniczając liczbę trzymanych w RAM miniaturek base64 przez politykę LRU.
 */

#define SYNDIMATIC_MEDIA_CACHE_SIZE 16
#define SYNDIMATIC_PHOTOS_DIR "[AQUILA_PERSISTENCE_MEDIA_DIR]photos/"

GLOBAL_DATUM(syndimatic_media_cache, /datum/syndimatic_media_cache)

/// Zwraca globalny singleton pamięci podręcznej mediów Syndimatic.
/proc/aquila_syndimatic_media()
	if(!istype(GLOB.syndimatic_media_cache))
		GLOB.syndimatic_media_cache = new /datum/syndimatic_media_cache()
	return GLOB.syndimatic_media_cache

/datum/syndimatic_media_cache
	/// Asocjacyjna lista LRU (media_id -> base64_png); najstarszy wpis ma indeks 1.
	var/list/entries = list()
	/// Maksymalna liczba miniatur przechowywanych jednocześnie w pamięci RAM.
	var/max_entries = SYNDIMATIC_MEDIA_CACHE_SIZE

/// Sprawdza format identyfikatora medium ("AQ_<md5>").
/datum/syndimatic_media_cache/proc/is_valid_media_id(media_id)
	if(!istext(media_id) || copytext(media_id, 1, 4) != "AQ_")
		return FALSE
	var/hash = copytext(media_id, 4)
	return length(hash) > 0 && ckey(hash) == hash

/// Zapisuje zdjęcie do wspólnego magazynu PNG (blokuje tajne plany) i odświeża LRU.
/datum/syndimatic_media_cache/proc/store_picture(datum/picture/P)
	if(!istype(P) || !P.picture_image || P.has_blueprints)
		return null
	var/media_id = aquila_persistence_save_picture(P)
	if(!is_valid_media_id(media_id))
		return null
	invalidate(media_id)
	return media_id

/// Pobiera miniaturę PNG jako czysty base64 (bez prefiksu data URI) z obsługą LRU.
/datum/syndimatic_media_cache/proc/get_thumbnail_base64(media_id)
	if(!is_valid_media_id(media_id))
		return null
	if(media_id in entries)
		var/cached = entries[media_id]
		entries -= media_id
		entries[media_id] = cached
		return cached

	var/hash = copytext(media_id, 4)
	var/png_path = "[SYNDIMATIC_PHOTOS_DIR][hash].png"
	if(!fexists(png_path))
		return null

	var/icon/I
	try
		I = icon(file(png_path))
	catch(var/exception/err)
		log_game("Syndimatic media: failed to read icon [png_path] ([err])")
		return null
	if(!isicon(I))
		return null

	var/b64 = icon2base64(I)
	if(!istext(b64) || !length(b64))
		return null

	entries[media_id] = b64
	while(length(entries) > max_entries)
		entries.Cut(1, 2)
	return b64

/// Usuwa wybrany wpis z pamięci podręcznej miniaturek.
/datum/syndimatic_media_cache/proc/invalidate(media_id)
	if(istext(media_id))
		entries -= media_id

/// Czyści całą pamięć podręczną miniaturek.
/datum/syndimatic_media_cache/proc/clear()
	entries.Cut()
