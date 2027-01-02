extends RefCounted

## Zahtjev za teksturu u pozadini (`ResourceLoader.load_threaded_request`) koji je siguran i u headlessu
## (greske-katalog #533). Bez class_name (preload po putanji), pa ne treba skeniranje globalnih klasa.
##
## Headless (GUT, smokeovi, `release-check`) crta dummy renderer. Njegovo spremište tekstura nije thread-safe
## (`RID_PtrOwner<DummyTexture>`, #518 / #530), pa tekstura koju napravi nit ResourceLoadera može pokvariti
## teksturu koju glavni thread pravi u isto vrijeme („Parameter "t" is null"). Zato se u headlessu tekstura
## učita odmah, na glavnom threadu, i drži dok je zahtjev ne nađe u kešu. ResourceLoader tada ne pravi posao u
## niti: zahtjev je odmah LOADED. Ugovor ostaje isti kao na telefonu (zahtjev postoji, vlasnik ga preuzme sa
## `load_threaded_get`), pa pozivaoci ne mijenjaju ništa osim ovog poziva.
##
## Telefon i prozor (GL Compatibility, thread-safe spremište): pravi posao u niti, kao i prije.

## false = tekstura odmah, na glavnom threadu. Testovi ga ne diraju: put s niti je isti kod kao ranije.
static var use_threads: bool = DisplayServer.get_name() != "headless"


## Zahtjev kao `ResourceLoader.load_threaded_request(path, type_hint, false, cache_mode)`.
static func request(path: String, type_hint: String = "",
		cache_mode: ResourceLoader.CacheMode = ResourceLoader.CACHE_MODE_REUSE) -> Error:
	var _held := hold(path, type_hint, cache_mode)
	return ResourceLoader.load_threaded_request(path, type_hint, false, cache_mode)


## Headless: resurs učitan odmah. Pozivalac ga drži dok ne pošalje svoj zahtjev (keš ne drži resurs živim),
## pa zahtjev nađe resurs u kešu. Telefon i prozor: null (ništa se ne radi).
static func hold(path: String, type_hint: String = "",
		cache_mode: ResourceLoader.CacheMode = ResourceLoader.CACHE_MODE_REUSE) -> Resource:
	if use_threads or cache_mode != ResourceLoader.CACHE_MODE_REUSE:
		return null
	return ResourceLoader.load(path, type_hint, cache_mode)
