extends RefCounted

## Build 23 (d): smoke testovi čekaju STANJE, ne vrijeme (greske-katalog #95).
## Na opterećenom laptopu (100 % CPU, `smoke-all.ps1 -FrameDelayMs 80`) frejm traje 60–200 ms, pa
## „sačekaj 0,8 s pa provjeri" promaši animaciju od 0,7 s za jedan frejm. Umjesto toga:
##   const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
##   if not await SmokeWait.until(func() -> bool: return <stanje>, 5.0): _fail(...)
## Rok je gornja granica za spor računar, ne očekivano trajanje: greška (stanje nikad ne dođe) i dalje
## pada, samo poslije roka. Bez class_name (ne treba keš klasa) i bez autoloada — sigurno za `-s` skripte (#108).

const DEFAULT_SEC := 8.0


## Čeka dok `cond` ne vrati true; false kad istekne `sec` sekundi pravog vremena.
static func until(cond: Callable, sec: float = DEFAULT_SEC) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		if bool(cond.call()):
			return true
		await tree.process_frame
	return bool(cond.call())


## Najveća vrijednost `value` viđena dok `done` ne postane true (ili do roka) — brojač animacije
## umjesto stanja u jednom trenutku (npr. koliko letača je krenulo). Vraća [najveća, done].
static func peak_until(value: Callable, done: Callable, sec: float = DEFAULT_SEC) -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	var best := int(value.call())
	while Time.get_ticks_msec() < end:
		best = maxi(best, int(value.call()))
		if bool(done.call()):
			return [best, true]
		await tree.process_frame
	best = maxi(best, int(value.call()))
	return [best, bool(done.call())]


## Koliko je prošlo od `t0_msec` (za ispis kad je čekanje trajalo duže od očekivanog).
static func since(t0_msec: int) -> int:
	return Time.get_ticks_msec() - t0_msec


## Hub je spreman kad postoji njegova stranica `page_index` (stranice se učitavaju u pozadini; pod
## punim CPU-om i 20+ s, katalog #95). Vraća čvor stranice, ili null poslije roka.
static func hub_page(page_index: int, sec: float = 90.0) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var found: Array = [null]
	await until(func() -> bool:
		found[0] = _hub_page_now(tree, page_index)
		return found[0] != null, sec)
	return found[0]


static func _hub_page_now(tree: SceneTree, page_index: int) -> Node:
	var hubs := tree.get_nodes_in_group("meta_hub")
	if hubs.is_empty() or (hubs[0] as Node).is_queued_for_deletion():
		return null
	var pager := (hubs[0] as Node).get_node_or_null("RootVBox/SwipePager")
	if pager == null or not pager.has_method("get_pages_host"):
		return null
	var host := pager.call("get_pages_host") as Node
	return host.get_node_or_null("Page_%d" % page_index) if host != null else null
