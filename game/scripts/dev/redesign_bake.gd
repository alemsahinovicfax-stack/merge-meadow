extends SceneTree

## Dev (U5 · Art, 2026-12-29): peče SVG umjetnost redizajna (design/ui-redesign/art) u PNG po manifestu
## (design/ui-redesign/bake/*.json; format u design/ui-redesign/bake/README.md). Ne ide u igru
## (scripts/dev/* je van AAB-a). Uvoz i parametre uvoza po grupi radi scripts/redesign-bake.ps1.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/redesign_bake.gd -- \
##       --manifest design/ui-redesign/bake/common.json [--manifest ...] [--out <folder>] [--only <tekst>]
##       [--measure] [--report <json>] [--list] [--prune]
## - Nepoznat predložak uvoza ili nepoznat parametar (greška u kucanju) obori pečenje (review N-34).
## - Puno pečenje (bez --only) pravi _bake.json iznova; PNG u `out` koji manifest više ne daje
##   (preimenovan / izbačen art) obori pečenje, a uz --prune se obriše s .import i uvezenim fajlovima (N-35).
## - Jedan manifest = jedan `out` folder; folderi ne idu jedan u drugi (N-43). Pečenje pada prije crtanja ako
##   je `out` isti kao, unutar ili iznad `out`-a drugog manifesta (isti folder manifesta ili isti poziv), ili ako
##   u stablu `out`-a (iznad / ispod) postoji tuđi _bake.json. Zastarjele slike se traže samo u folderima kojih
##   je ovaj manifest vlasnik: podfolder sa svojim _bake.json se preskače, a --prune tamo ništa ne briše.
## - Crta ThorVG (Image.load_svg_from_string), isto kao bench i telefon; skala = px po jedinici viewBoxa.
## - Više izvora (slojeva) se crta u istom kadru i slaže redom (blend) u jednu sliku.
## - Stranice svake slike su višekratnik `align` (4): ASTC sliku koja to nije skalira i zamuti
##   (fps-budzet-godot § 14.3). Kadar se širi preko `anchor` ivice (dio van umjetnine je proziran).
## - `trim`: slika se isiječe na vidljivi dio (alfa > 0); pomak i puni kadar idu u <out>/_bake.json.
## - `cut`: id-jevi (regex) koji se izbace prije crtanja (dijelovi koji se miču crtaju se posebno).
## - `extract`: svaki element čiji id odgovara regexu postaje svoja slika ({id}), isječena, s pomakom.
## - `--measure`: za svaku sliku bajtovi u AAB-u (procjena: deflate sadržaja .ctex, kao u AAB-u) i u
##   VRAM-u za Lossless (WebP), Lossy (WebP 0,7), ASTC 4×4 (VRAM Compressed + High Quality, telefon),
##   ETC2 (VRAM Compressed, telefon) i ASTC 8×8 (samo ručno); isti kompresori kao uvoz.
## Izlaz: "BAKE OK n=… Mpx=…" ili "BAKE FAIL …" (zadnji red), exit 0 / 1.

## Parametri uvoza po imenu (scripts/redesign-bake.ps1 ih upiše u .import). Svi bez mipmapa.
const PRESETS := {
	"lossless": {"compress/mode": 0},
	"lossy": {"compress/mode": 1, "compress/lossy_quality": 0.7},
	"astc": {"compress/mode": 2, "compress/high_quality": true},
	"etc2": {"compress/mode": 2, "compress/high_quality": false},
	"basis": {"compress/mode": 4, "compress/uastc_level": 0, "compress/rdo_quality_loss": 0.0},
}
const COMMON_PARAMS := {"mipmaps/generate": false, "process/fix_alpha_border": true, "process/size_limit": 0}
## Parametri [params] uvoznika teksture u Godotu 4.7: ključ van liste (greška u kucanju) Godot bi tiho ignorisao.
const KNOWN_PARAMS := [
	"compress/mode", "compress/high_quality", "compress/lossy_quality", "compress/uastc_level",
	"compress/rdo_quality_loss", "compress/hdr_compression", "compress/normal_map", "compress/channel_pack",
	"mipmaps/generate", "mipmaps/limit", "roughness/mode", "roughness/src_normal",
	"process/channel_remap/red", "process/channel_remap/green", "process/channel_remap/blue",
	"process/channel_remap/alpha", "process/fix_alpha_border", "process/premult_alpha",
	"process/normal_map_invert_y", "process/hdr_as_srgb", "process/hdr_clamp_exposure", "process/size_limit",
	"detect_3d/compress_to",
]
## [ime, način, ASTC blok] za --measure (isti kompresori kao uvoz).
const VRAM_FORMATS := [
	["astc", Image.COMPRESS_ASTC, Image.ASTC_FORMAT_4x4],
	["etc2", Image.COMPRESS_ETC2, Image.ASTC_FORMAT_4x4],
	["astc8", Image.COMPRESS_ASTC, Image.ASTC_FORMAT_8x8],
]
const LOSSY_QUALITY := 0.7

var _repo := ""
var _manifests: Array[String] = []
var _out_override := ""
var _only := ""
var _measure := false
var _list := false
var _prune := false
var _report_path := ""
var _fails: Array[String] = []
var _report_items: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_repo = ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	_parse_args()
	if _manifests.is_empty():
		_finish("BAKE FAIL nema --manifest")
		return
	var t0 := Time.get_ticks_msec()
	var n := 0
	var px := 0
	for m in _manifests:
		var res := _bake_manifest(m)
		n += int(res.get("n", 0))
		px += int(res.get("px", 0))
	if _measure:
		_print_summary()
	if not _report_path.is_empty():
		var f := FileAccess.open(_abs(_report_path), FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"manifests": _manifests, "items": _report_items}, " "))
			f.close()
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	if not _fails.is_empty():
		for e in _fails:
			print("  greška: ", e)
		_finish("BAKE FAIL %d grešaka (slika %d, %.1f s)" % [_fails.size(), n, secs])
		return
	_finish("BAKE OK n=%d Mpx=%.2f (%.1f s)" % [n, px / 1e6, secs])


func _finish(line: String) -> void:
	print(line)
	quit(0 if line.begins_with("BAKE OK") else 1)


func _parse_args() -> void:
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k := a[i]
		var v := a[i + 1] if i + 1 < a.size() else ""
		match k:
			"--measure":
				_measure = true
			"--list":
				_list = true
			"--prune":
				_prune = true
			"--manifest":
				_manifests.append(v)
				i += 1
			"--out":
				_out_override = v
				i += 1
			"--only":
				_only = v
				i += 1
			"--report":
				_report_path = v
				i += 1
		i += 1


## Putanja iz manifesta / argumenta: apsolutna ostaje, ostale su od korijena repoa.
func _abs(p: String) -> String:
	return abs_from(_repo, p)


static func abs_from(repo: String, p: String) -> String:
	if p.is_absolute_path() or p.begins_with("/"):
		return p.replace("\\", "/")
	return repo.path_join(p.replace("\\", "/"))


# ── Manifest ─────────────────────────────────────────────────────────────────

func _bake_manifest(rel: String) -> Dictionary:
	var path := _abs(rel)
	if not FileAccess.file_exists(path):
		_fails.append("nema manifesta %s" % path)
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		_fails.append("manifest nije JSON objekat: %s" % path)
		return {}
	var man: Dictionary = data
	var group := str(man.get("group", path.get_file().get_basename()))
	var art := _abs(str(man.get("art", "design/ui-redesign/art")))
	var out_root := manifest_out(_repo, man, path, _out_override)
	if out_root.is_empty():
		_fails.append("%s: manifest nema \"out\" (probni manifest se peče samo uz --out <folder>)" % group)
		return {}
	# N-43: out drugih manifesta iz istog foldera i iz ovog poziva (uz --out su to <out>/<group>).
	var others := folder_outs(_repo, path.get_base_dir())
	for m in _manifests:
		var mp := _abs(m)
		var md: Variant = read_json(mp)
		if md is Dictionary:
			var mo := manifest_out(_repo, md, mp, _out_override)
			if not mo.is_empty():
				others.append([mp, mo])
	var oerrs := overlap_errors(_repo, path, out_root, others)
	if not oerrs.is_empty():
		for e in oerrs:
			_fails.append("%s: %s" % [group, e])
		print("[bake] %s: out se preklapa s drugim pečenjem; ništa nije pečeno ni obrisano" % group)
		return {}
	var defaults := {
		"align": int(man.get("align", 4)),
		"import": man.get("import", "astc"),
		"anchor": str(man.get("anchor", "top-left")),
	}
	var derr := import_error(defaults["import"])
	if not derr.is_empty():
		_fails.append("%s: manifest \"import\": %s" % [group, derr])
		return {}
	var fails_before := _fails.size()
	var vars: Dictionary = man.get("vars", {})
	var jobs: Array = []
	for item: Dictionary in man.get("items", []):
		jobs.append_array(_expand_item(item, vars, art, group))
	# Puno pečenje: _bake.json iznova (red za izbačen art nestane). Djelimično (--only): dopuni stari.
	var full := _only.is_empty()
	var meta_items := {}
	var meta_path := out_root.path_join("_bake.json")
	if not full and FileAccess.file_exists(meta_path):
		var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
		if old is Dictionary:
			meta_items = (old as Dictionary).get("items", {})
	var n := 0
	var px := 0
	var t0 := Time.get_ticks_msec()
	var import_errs := {}
	print("[bake] %s: %d slika -> %s" % [group, jobs.size(), out_root])
	for job: Dictionary in jobs:
		if not _only.is_empty() and str(job["out"]).find(_only) < 0:
			continue
		var ierr := import_error(job.get("import", defaults["import"]))
		if not ierr.is_empty():
			var key := "%s|%s" % [job.get("tag", ""), ierr]
			if not import_errs.has(key):
				import_errs[key] = true
				_fails.append("%s: %s (stavka tag \"%s\")" % [job["out"], ierr, job.get("tag", "")])
			continue
		if _list:
			var names := PackedStringArray()
			for s: String in job["src"]:
				names.append(s.get_file())
			print("  %s <- %s%s" % [job["out"], ", ".join(names), " #" + str(job["element"]) if job.has("element") else ""])
			continue
		var res := _bake_job(job, defaults, out_root)
		if res.is_empty():
			continue
		meta_items[str(job["out"])] = res["meta"]
		n += 1
		px += int(res["px"])
		if _measure:
			var row: Dictionary = res["measure"]
			row["group"] = group
			row["tag"] = str(job.get("tag", group))
			row["out"] = str(job["out"])
			row["size"] = res["meta"]["size"]
			_report_items.append(row)
	if _list:
		return {"n": n, "px": px}
	if _fails.size() > fails_before:
		# Stavka koja je pala nema red: _bake.json bi je izgubio, a --prune obrisao njen dobar PNG.
		print("[bake] %s: greške, _bake.json i zastarjele slike nisu dirani" % group)
		return {"n": n, "px": px}
	if full:
		var stale := stale_pngs(out_root, meta_items)
		if not stale.is_empty() and _prune:
			var errs := prune_pngs(out_root, stale)
			_fails.append_array(errs)
			print("[bake] %s: obrisano %d zastarjelih slika (s .import): %s" % [group, stale.size(), ", ".join(stale)])
		elif not stale.is_empty():
			_fails.append("%s: %d zastarjelih slika (manifest ih više ne daje: preimenovan ili izbačen art): %s. Obriši ih ili peci s --prune (redesign-bake.ps1 -Prune)." % [
				group, stale.size(), ", ".join(stale)])
	var keys := meta_items.keys()
	keys.sort()
	# Jedan red po slici (čitljiv diff); JSON je ispravan i za JSON.parse_string.
	var lines := PackedStringArray()
	for k in keys:
		lines.append("\t\t%s: %s" % [JSON.stringify(str(k)), JSON.stringify(meta_items[k], "", true)])
	var text := "{\n\t\"group\": %s,\n\t\"manifest\": %s,\n\t\"items\": {\n%s\n\t}\n}\n" % [
		JSON.stringify(group), JSON.stringify(rel.replace("\\", "/")), ",\n".join(lines)]
	DirAccess.make_dir_recursive_absolute(out_root)
	var f := FileAccess.open(meta_path, FileAccess.WRITE)
	if f == null:
		_fails.append("%s: ne mogu pisati %s" % [group, meta_path])
	else:
		f.store_string(text)
		f.close()
	print("[bake] %s: %d slika, %.2f Mpx, %.1f s" % [group, n, px / 1e6, (Time.get_ticks_msec() - t0) / 1000.0])
	return {"n": n, "px": px}


## Out manifesta `man` (fajl `path`) kao puna putanja, ili "" kad ga nema / probni je ("-"). Uz --out
## (`override`) je to <override>/<group>.
static func manifest_out(repo: String, man: Dictionary, path: String, override: String) -> String:
	var group := str(man.get("group", path.get_file().get_basename()))
	if not override.is_empty():
		return abs_from(repo, override.path_join(group))
	var o := str(man.get("out", ""))
	return "" if o.is_empty() or o == "-" else abs_from(repo, o)


## [[manifest, out]] za manifeste (JSON objekat s "items") u folderu `dir` koji imaju pravi out (ne "-").
static func folder_outs(repo: String, dir: String) -> Array:
	var res: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return res
	for f in d.get_files():
		if f.get_extension().to_lower() != "json":
			continue
		var p := dir.path_join(f)
		var data: Variant = read_json(p)
		if not data is Dictionary or not (data as Dictionary).has("items"):
			continue
		var o := manifest_out(repo, data, p, "")
		if not o.is_empty():
			res.append([p, o])
	return res


## Putanja za poređenje: "/" umjesto "\", bez "." / ".." i "/" na kraju; na Windowsu bez razlike u veličini slova.
static func norm_path(p: String) -> String:
	var s := p.replace("\\", "/").simplify_path().trim_suffix("/")
	return s.to_lower() if OS.get_name() == "Windows" else s


## Odnos foldera `a` prema `b`: "isti", "unutar" (a je u b), "iznad" (b je u a) ili "" (odvojeni).
static func out_relation(a: String, b: String) -> String:
	var x := norm_path(a)
	var y := norm_path(b)
	if x == y:
		return "isti"
	if x.begins_with(y + "/"):
		return "unutar"
	if y.begins_with(x + "/"):
		return "iznad"
	return ""


## JSON iz fajla, ili null kad fajla nema ili nije ispravan JSON (bez greške u ispisu).
static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return j.data


## Manifest koji je napisao `bake_json` (polje "manifest"), ili "" kad je fajl nečitljiv.
static func bake_owner(bake_json: String) -> String:
	var data: Variant = read_json(bake_json)
	if not data is Dictionary:
		return ""
	return str((data as Dictionary).get("manifest", ""))


## N-43: greške kad se `out_root` manifesta `manifest` preklapa s drugim pečenjem (prazno = u redu):
## - `others` ([[manifest, out]]): isti out, ili jedan unutar drugog;
## - _bake.json drugog manifesta (koji još postoji) u samom `out_root`;
## - bilo koji _bake.json u podfolderu ili iznad `out_root` (tuđi, ili stari ovog manifesta).
## Nečitljiv _bake.json je greška: ne zna se čiji je. _bake.json manifesta kojeg više nema u samom
## `out_root` je u redu (preimenovan manifest; puno pečenje ga napiše iznova).
static func overlap_errors(repo: String, manifest: String, out_root: String, others: Array) -> Array[String]:
	var errs: Array[String] = []
	var me := norm_path(manifest)
	var seen := {}
	for o: Array in others:
		var other := str(o[0])
		var rel := out_relation(out_root, str(o[1]))
		if norm_path(other) == me or rel.is_empty() or seen.has(norm_path(other)):
			continue
		seen[norm_path(other)] = true
		match rel:
			"isti":
				errs.append("isti out kao manifest %s (%s): jedan manifest = jedan out folder" % [other, out_root])
			"unutar":
				errs.append("out %s je unutar out-a manifesta %s (%s): folderi out ne idu jedan u drugi" % [out_root, other, o[1]])
			"iznad":
				errs.append("out %s je iznad out-a manifesta %s (%s): folderi out ne idu jedan u drugi" % [out_root, other, o[1]])
	var own := out_root.path_join("_bake.json")
	if FileAccess.file_exists(own):
		var m := bake_owner(own)
		if m.is_empty():
			errs.append("nečitljiv %s (ne zna se čiji je): popravi ga ili obriši" % own)
		elif norm_path(abs_from(repo, m)) != me and FileAccess.file_exists(abs_from(repo, m)):
			errs.append("u %s je _bake.json manifesta %s: jedan manifest = jedan out folder" % [out_root, m])
	var subs: Array[String] = []
	_find_bakes(out_root, "", subs)
	for s in subs:
		var b := out_root.path_join(s)
		var m := bake_owner(b.path_join("_bake.json"))
		errs.append("u %s je pečenje %s: folderi out ne idu jedan u drugi" % [b, m if not m.is_empty() else "(nečitljiv _bake.json)"])
	var dir := out_root.trim_suffix("/").get_base_dir()
	for _i in 64:
		if FileAccess.file_exists(dir.path_join("_bake.json")):
			var m := bake_owner(dir.path_join("_bake.json"))
			errs.append("out %s je unutar pečenja %s (%s): folderi out ne idu jedan u drugi" % [
				out_root, m if not m.is_empty() else "(nečitljiv _bake.json)", dir])
		var up := dir.get_base_dir()
		if up == dir or up.is_empty():
			break
		dir = up
	return errs


## Podfolderi `base` (putanje od `base`) sa svojim _bake.json; u njih se dalje ne ulazi. Skriveni se preskaču.
static func _find_bakes(base: String, rel: String, found: Array[String]) -> void:
	var here := base.path_join(rel) if not rel.is_empty() else base
	var d: DirAccess = DirAccess.open(here) if DirAccess.dir_exists_absolute(here) else null
	if d == null:
		return
	for sub in d.get_directories():
		if sub.begins_with("."):
			continue
		var sub_rel := sub if rel.is_empty() else rel.path_join(sub)
		if FileAccess.file_exists(base.path_join(sub_rel).path_join("_bake.json")):
			found.append(sub_rel)
		else:
			_find_bakes(base, sub_rel, found)


## PNG-ovi u `root` (rekurzivno, putanje od `root` sa "/") koji nisu ključ u `keep`, sortirano. Broji i
## .png.import bez PNG-a. Skriveni folderi (".") se preskaču, kao i podfolder sa svojim _bake.json: tim
## slikama vlasnik je drugi manifest (N-43).
static func stale_pngs(root: String, keep: Dictionary) -> Array[String]:
	var found := {}
	_find_pngs(root, "", found)
	var out: Array[String] = []
	for rel: String in found:
		if not keep.has(rel):
			out.append(rel)
	out.sort()
	return out


static func _find_pngs(base: String, rel: String, found: Dictionary) -> void:
	var d := DirAccess.open(base.path_join(rel) if not rel.is_empty() else base)
	if d == null:
		return
	for f in d.get_files():
		var name := f.trim_suffix(".import")
		if name.get_extension().to_lower() != "png":
			continue
		found[name if rel.is_empty() else rel.path_join(name)] = true
	for sub in d.get_directories():
		if sub.begins_with("."):
			continue
		var sub_rel := sub if rel.is_empty() else rel.path_join(sub)
		if FileAccess.file_exists(base.path_join(sub_rel).path_join("_bake.json")):
			continue  # tuđe pečenje: ovaj manifest mu nije vlasnik (N-43)
		_find_pngs(base, sub_rel, found)


## Folder između `base` i slike `rel` koji ima svoj _bake.json (drugi vlasnik), ili "" kad ga nema. `rel`
## koji izlazi iz `base` ("..") ili je apsolutan vraća `base`: takva slika nije ovog manifesta.
static func owner_dir(base: String, rel: String) -> String:
	if rel.is_absolute_path() or rel.begins_with("/") or rel.replace("\\", "/").split("/").has(".."):
		return base
	var dir := base
	var parts := rel.replace("\\", "/").get_base_dir().split("/", false)
	for p in parts:
		dir = dir.path_join(p)
		if FileAccess.file_exists(dir.path_join("_bake.json")):
			return dir
	return ""


## Briše zastarjele slike iz `root`: PNG, njegov .import i ono što je uvoz napravio u res://.godot/imported
## (dest_files i .md5); zatim prazne foldere do `root`. Slika u podfolderu sa svojim _bake.json (drugi vlasnik,
## N-43) se ne briše nego je greška. Vraća greške (prazno = sve obrisano).
static func prune_pngs(root: String, rels: Array[String]) -> Array[String]:
	var errs: Array[String] = []
	var md5_re := RegEx.create_from_string("^(res://\\.godot/imported/[^/]+?-[0-9a-f]{32})\\.")
	var base := root.trim_suffix("/")
	for rel in rels:
		var png := base.path_join(rel)
		var foreign := owner_dir(base, rel)
		if not foreign.is_empty():
			errs.append("%s: nije obrisano, vlasnik je drugo pečenje (%s/_bake.json)" % [rel, foreign])
			continue
		var imp := png + ".import"
		var victims: Array[String] = []
		if FileAccess.file_exists(imp):
			var cfg := ConfigFile.new()
			if cfg.load(imp) == OK:
				for dest: Variant in cfg.get_value("deps", "dest_files", []):
					var m := md5_re.search(str(dest))
					if m == null:
						continue  # samo fajlovi uvoza (.godot/imported), ništa drugo
					victims.append(ProjectSettings.globalize_path(str(dest)))
					victims.append(ProjectSettings.globalize_path(m.get_string(1) + ".md5"))
			victims.append(imp)
		if FileAccess.file_exists(png):
			victims.append(png)
		for v in victims:
			if FileAccess.file_exists(v) and DirAccess.remove_absolute(v) != OK:
				errs.append("%s: ne mogu obrisati %s" % [rel, v])
		var dir := png.get_base_dir()
		while dir.length() > base.length() and dir.begins_with(base + "/"):
			var d := DirAccess.open(dir)
			if d == null or not d.get_files().is_empty() or not d.get_directories().is_empty():
				break
			DirAccess.remove_absolute(dir)
			dir = dir.get_base_dir()
	return errs


## Jedna stavka manifesta → poslovi (for × glob × extract).
func _expand_item(item: Dictionary, vars: Dictionary, art: String, group: String) -> Array:
	var names: Array = []
	var f: Variant = item.get("for", [])
	if f is String:
		names = [f]
	elif f is Array:
		names = f
	var combos: Array = [{}]
	var local_vars: Dictionary = item.get("vars", {})
	for name in names:
		var vals: Array = local_vars.get(name, vars.get(name, []))
		if vals.is_empty():
			_fails.append("%s: varijabla '%s' nema vrijednosti" % [group, name])
		var next: Array = []
		for c: Dictionary in combos:
			for v in vals:
				var d := c.duplicate()
				d[name] = str(v)
				next.append(d)
		combos = next
	var jobs: Array = []
	for b: Dictionary in combos:
		var srcs: Array[String] = []
		var bindings: Array = []
		if item.has("glob"):
			for p in _glob(art, _fmt(str(item["glob"]), b)):
				var bb := b.duplicate()
				bb["name"] = p.get_file().get_basename()
				bb["dir"] = p.get_base_dir().trim_prefix(art).trim_prefix("/")
				bindings.append([[p], bb])
		else:
			var src: Variant = item.get("src", [])
			var list: Array = [src] if src is String else src
			for s in list:
				srcs.append(art.path_join(_fmt(str(s), b)))
			bindings.append([srcs, b])
		for pair: Array in bindings:
			var job := item.duplicate(true)
			job.erase("glob")
			job.erase("for")
			job["src"] = pair[0]
			job["bind"] = pair[1]
			job["out"] = _fmt(str(item.get("out", "{name}.png")), pair[1])
			if item.has("extract"):
				jobs.append_array(_expand_extract(job, art))
			else:
				jobs.append(job)
	return jobs


## extract: jedan posao po elementu (id) iz prvog izvora.
func _expand_extract(job: Dictionary, _art: String) -> Array:
	var out: Array = []
	var srcs: Array = job["src"]
	if srcs.is_empty():
		return out
	var svg := _read(str(srcs[0]))
	if svg.is_empty():
		_fails.append("nema izvora %s" % srcs[0])
		return out
	var pattern := _fmt(str(job["extract"]), job["bind"])
	for e: Dictionary in find_elements(svg, pattern):
		var j := job.duplicate(true)
		var b: Dictionary = (j["bind"] as Dictionary).duplicate()
		b["id"] = e["id"]
		j["bind"] = b
		j["element"] = e["id"]
		j["trim"] = true
		j["out"] = _fmt(str(job["out"]), b)
		out.append(j)
	return out


## {ključ} → vrijednost iz veza.
static func _fmt(s: String, b: Dictionary) -> String:
	for k in b:
		s = s.replace("{%s}" % k, str(b[k]))
	return s


## Fajlovi koji odgovaraju obrascu (* u bilo kojem dijelu putanje, ** = bilo koja dubina), sortirano.
func _glob(art: String, pattern: String) -> Array[String]:
	var out: Array[String] = []
	_walk(art, "", pattern, out)
	out.sort()
	return out


func _walk(base: String, rel: String, pattern: String, out: Array[String]) -> void:
	var d := DirAccess.open(base.path_join(rel))
	if d == null:
		return
	for f in d.get_files():
		var r := f if rel.is_empty() else rel.path_join(f)
		if r.matchn(pattern) or (pattern.begins_with("**/") and f.matchn(pattern.trim_prefix("**/"))):
			out.append(base.path_join(r))
	for sub in d.get_directories():
		if sub.begins_with("_") or sub.begins_with("."):
			continue
		_walk(base, sub if rel.is_empty() else rel.path_join(sub), pattern, out)


# ── Jedna slika ──────────────────────────────────────────────────────────────

func _bake_job(job: Dictionary, defaults: Dictionary, out_root: String) -> Dictionary:
	var out_rel := str(job["out"])
	var svgs: Array[String] = []
	for p: String in job["src"]:
		var s := _read(p)
		if s.is_empty():
			_fails.append("%s: nema izvora %s" % [out_rel, p])
			return {}
		for pat in job.get("cut", []):
			s = cut_elements(s, _fmt(str(pat), job["bind"]))
		svgs.append(s)
	if job.has("element"):
		var only := extract_element(svgs[0], str(job["element"]))
		if only.is_empty():
			_fails.append("%s: element %s nije nađen" % [out_rel, job["element"]])
			return {}
		svgs = [only]
	var vb := viewbox(svgs[0])
	if vb.size.x <= 0.0:
		_fails.append("%s: SVG bez viewBoxa" % out_rel)
		return {}
	var crop := vb
	if job.has("crop"):
		var c: Array = job["crop"]
		crop = Rect2(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
	var k := 1.0
	if job.has("scale"):
		k = float(job["scale"])
	elif job.has("width"):
		k = float(job["width"]) / crop.size.x
	elif job.has("height"):
		k = float(job["height"]) / crop.size.y
	var align: int = maxi(1, int(job.get("align", defaults["align"])))
	var anchor := str(job.get("anchor", defaults["anchor"]))
	var trim := bool(job.get("trim", false))
	var canvas := Vector2i(roundi(crop.size.x * k), roundi(crop.size.y * k))
	var region := Rect2i(Vector2i.ZERO, canvas)
	if not trim:
		region = align_rect(region, align, anchor)
	var img := raster_region(svgs, crop.position + Vector2(region.position) / k, region.size, k)
	if img == null:
		_fails.append("%s: ThorVG nije nacrtao SVG" % out_rel)
		return {}
	for m: Array in job.get("mask", []):
		var r := Rect2((Vector2(float(m[0]), float(m[1])) - crop.position) * k - Vector2(region.position), Vector2(float(m[2]), float(m[3])) * k)
		img.fill_rect(Rect2i(r.position.round(), r.size.round()), Color(0, 0, 0, 0))
	var offset := region.position
	if trim:
		var used := img.get_used_rect()
		if used.size.x <= 0 or used.size.y <= 0:
			_fails.append("%s: prazna slika (sve prozirno)" % out_rel)
			return {}
		var t := align_rect(used, align, "top-left")
		img = sub_image(img, t)
		offset += t.position
	var path := out_root.path_join(out_rel)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var png := img.save_png_to_buffer()
	var same := FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == png
	if not same:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			_fails.append("%s: ne mogu pisati %s" % [out_rel, path])
			return {}
		f.store_buffer(png)
		f.close()
	var preset: Variant = job.get("import", defaults["import"])
	var meta := {
		"size": [img.get_width(), img.get_height()],
		"offset": [offset.x, offset.y],
		"canvas": [canvas.x, canvas.y],
		"scale": snappedf(k, 0.00001),
		"import": preset if preset is String else "custom",
		"params": import_params(preset),
	}
	if job.has("tag"):
		meta["tag"] = job["tag"]
	var res := {"meta": meta, "px": img.get_width() * img.get_height()}
	if _measure:
		res["measure"] = measure(img, png.size())
	return res


func _read(abs_path: String) -> String:
	if not FileAccess.file_exists(abs_path):
		return ""
	return FileAccess.get_file_as_string(abs_path)


## Parametri uvoza: ime predloška ili rječnik (nadjača predložak "base").
## Nepoznat predložak ili parametar daje prazan rječnik (nikad tihi ASTC): prvo provjeri import_error().
static func import_params(preset: Variant) -> Dictionary:
	if not import_error(preset).is_empty():
		return {}
	var out := COMMON_PARAMS.duplicate()
	if preset is String:
		out.merge(PRESETS[preset], true)
	elif preset is Dictionary:
		var d: Dictionary = preset
		out.merge(PRESETS[str(d.get("base", "astc"))], true)
		for key in d:
			if key != "base":
				out[key] = d[key]
	return out


## "" kad je predložak uvoza ispravan; inače opis greške (nepoznato ime, nepoznat parametar, pogrešan tip).
static func import_error(preset: Variant) -> String:
	var names := ", ".join(PackedStringArray(PRESETS.keys()))
	if preset is String:
		if not PRESETS.has(preset):
			return "nepoznat import '%s' (postoje: %s)" % [preset, names]
		return ""
	if preset is Dictionary:
		var d: Dictionary = preset
		var base := str(d.get("base", "astc"))
		if not PRESETS.has(base):
			return "nepoznat import base '%s' (postoje: %s)" % [base, names]
		for key: Variant in d:
			if str(key) != "base" and not KNOWN_PARAMS.has(str(key)):
				return "nepoznat parametar uvoza '%s'" % key
		return ""
	return "import mora biti ime predloška ili rječnik, a ne %s" % type_string(typeof(preset))


# ── Crtanje ──────────────────────────────────────────────────────────────────

## viewBox korijena kao Rect2 (prazan ako ga nema).
static func viewbox(svg: String) -> Rect2:
	var re := RegEx.create_from_string("<svg[^>]*\\sviewBox=\"([^\"]+)\"")
	var m := re.search(svg)
	if m == null:
		return Rect2()
	var p := m.get_string(1).replace(",", " ").split(" ", false)
	if p.size() != 4:
		return Rect2()
	return Rect2(float(p[0]), float(p[1]), float(p[2]), float(p[3]))


## Kadar (jedinice umjetnosti, gornji lijevi ugao) u tačno size px, skala k; izvori se slažu redom.
static func raster_region(svgs: Array[String], art_pos: Vector2, size: Vector2i, k: float) -> Image:
	var base: Image = null
	var vb := "%.4f %.4f %.4f %.4f" % [art_pos.x, art_pos.y, size.x / k, size.y / k]
	var root_re := RegEx.create_from_string("<svg[^>]*>")
	for s in svgs:
		var m := root_re.search(s)
		if m == null:
			return null
		var tag := m.get_string()
		for attr in ["viewBox", "width", "height", "preserveAspectRatio"]:
			tag = RegEx.create_from_string("\\s%s=\"[^\"]*\"" % attr).sub(tag, "", true)
		tag = tag.trim_suffix(">").trim_suffix("/") + " width=\"%d\" height=\"%d\" viewBox=\"%s\" preserveAspectRatio=\"none\">" % [size.x, size.y, vb]
		var text := s.substr(0, m.get_start()) + tag + s.substr(m.get_end())
		var img := Image.new()
		if img.load_svg_from_string(text, 1.0) != OK:
			return null
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		if img.get_size() != size:
			img = sub_image(img, Rect2i(Vector2i.ZERO, size))
		if base == null:
			base = img
		else:
			base.blend_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return base


## Pravougaonik proširen na višekratnik `a`; višak ide preko suprotne ivice od `anchor`
## (top-left: desno i dole; bottom: gore; right: lijevo; center: podjednako).
static func align_rect(r: Rect2i, a: int, anchor: String) -> Rect2i:
	var w := ceili(r.size.x / float(a)) * a
	var h := ceili(r.size.y / float(a)) * a
	var x := r.position.x
	var y := r.position.y
	var dx := w - r.size.x
	var dy := h - r.size.y
	if anchor.contains("right"):
		x -= dx
	elif anchor.contains("center") or anchor == "top" or anchor == "bottom":
		x -= dx / 2
	if anchor.contains("bottom"):
		y -= dy
	elif anchor.contains("center") or anchor == "left" or anchor == "right":
		y -= dy / 2
	return Rect2i(x, y, w, h)


## Dio slike (dio van slike je proziran).
static func sub_image(img: Image, r: Rect2i) -> Image:
	var out := Image.create_empty(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
	var src := Rect2i(Vector2i.ZERO, img.get_size()).intersection(r)
	if src.size.x > 0 and src.size.y > 0:
		out.blit_rect(img, src, src.position - r.position)
	return out


# ── SVG: elementi po id-u ────────────────────────────────────────────────────

## Elementi čiji id (cijeli) odgovara regexu: [{id, start, end}] — od '<' do kraja zatvarajućeg taga.
## Ugniježđeni pogodak unutar već nađenog se preskače.
static func find_elements(svg: String, id_regex: String) -> Array:
	var re := RegEx.create_from_string("\\sid=\"(" + id_regex + ")\"")
	var out: Array = []
	var from := 0
	while true:
		var m := re.search(svg, from)
		if m == null:
			break
		var lt := svg.rfind("<", m.get_start())
		var tag_end := svg.find(">", m.get_end())
		if lt < 0 or tag_end < 0:
			break
		var name := _tag_name(svg, lt)
		var end := tag_end + 1
		if svg[tag_end - 1] != "/":
			end = _close_of(svg, name, tag_end + 1)
		out.append({"id": m.get_string(1), "start": lt, "end": end})
		from = end
	return out


static func _tag_name(svg: String, lt: int) -> String:
	var j := lt + 1
	var name := ""
	while j < svg.length() and not svg[j] in [" ", "\n", "\t", "\r", ">", "/"]:
		name += svg[j]
		j += 1
	return name


## Kraj (indeks poslije '>') zatvarajućeg taga za otvoren `name` koji počinje sadržajem na `pos`.
static func _close_of(svg: String, name: String, pos: int) -> int:
	var depth := 1
	while depth > 0:
		var o := svg.find("<" + name, pos)
		var c := svg.find("</" + name + ">", pos)
		if c < 0:
			return svg.length()
		if o >= 0 and o < c:
			var after := o + 1 + name.length()
			var oe := svg.find(">", o)
			if after < svg.length() and svg[after] in [" ", ">", "/", "\n", "\t", "\r"] and svg[oe - 1] != "/":
				depth += 1
			pos = oe + 1
		else:
			depth -= 1
			pos = c + name.length() + 3
	return pos


## SVG bez elemenata čiji id odgovara regexu.
static func cut_elements(svg: String, id_regex: String) -> String:
	var els := find_elements(svg, id_regex)
	els.reverse()
	for e: Dictionary in els:
		svg = svg.substr(0, int(e["start"])) + svg.substr(int(e["end"]))
	return svg


## SVG s istim korijenom i <defs>, a od crteža samo element `id` sa svojim precima (njihovi
## transform / opacity ostaju). Prazno ako elementa nema.
static func extract_element(svg: String, id: String) -> String:
	var els := find_elements(svg, re_escape(id))
	if els.is_empty():
		return ""
	var e: Dictionary = els[0]
	var root := RegEx.create_from_string("<svg[^>]*>").search(svg)
	var defs := ""
	for d: Dictionary in find_elements_by_tag(svg, "defs"):
		defs += svg.substr(int(d["start"]), int(d["end"]) - int(d["start"]))
	var opens: Array[String] = ancestors(svg, int(e["start"]))
	var head := ""
	var tail := ""
	for t in opens:
		var name := _tag_name(t, 0)
		if name == "svg" or name == "defs":
			continue
		head += t
		tail = "</%s>" % name + tail
	return root.get_string() + defs + head + svg.substr(int(e["start"]), int(e["end"]) - int(e["start"])) + tail + "</svg>"


static func re_escape(s: String) -> String:
	var out := ""
	for ch in s:
		out += ("\\" + ch) if ".*+?^$()[]{}|\\".contains(ch) else ch
	return out


static func find_elements_by_tag(svg: String, tag: String) -> Array:
	var out: Array = []
	var pos := 0
	while true:
		var o := svg.find("<" + tag, pos)
		if o < 0:
			break
		var oe := svg.find(">", o)
		var end := oe + 1 if svg[oe - 1] == "/" else _close_of(svg, tag, oe + 1)
		out.append({"start": o, "end": end})
		pos = end
	return out


## Otvoreni tagovi (tekst) predaka na poziciji `at`, od korijena prema unutra.
static func ancestors(svg: String, at: int) -> Array[String]:
	var stack: Array[String] = []
	var pos := 0
	while pos < at:
		var lt := svg.find("<", pos)
		if lt < 0 or lt >= at:
			break
		if svg.substr(lt, 4) == "<!--":
			pos = svg.find("-->", lt) + 3
			continue
		var gt := svg.find(">", lt)
		if gt < 0:
			break
		var c := svg[lt + 1]
		if c == "/":
			if not stack.is_empty():
				stack.pop_back()
		elif c != "?" and c != "!" and svg[gt - 1] != "/":
			stack.append(svg.substr(lt, gt - lt + 1))
		pos = gt + 1
	return stack


# ── Mjerenje ─────────────────────────────────────────────────────────────────

## Bajtovi po formatu: {fmt: [AAB, VRAM]}. AAB = deflate sadržaja .ctex (AAB čuva sve deflate);
## Lossless / Lossy su WebP (tako ih Godot 4.7 sprema u .ctex), VRAM im je RGBA8. Prozirne slike prvo
## prođu fix_alpha_edges kao u uvozu (process/fix_alpha_border): bez toga je procjena za prozirne
## dijelove bila 1,1–2,1× premala (provjereno pravim uvozom, 2026-12-29).
static func measure(src: Image, png_bytes: int) -> Dictionary:
	var px := src.get_width() * src.get_height()
	var out := {"px": px, "png": png_bytes}
	var used := src.get_used_rect()
	out["opaque"] = src.detect_alpha() == Image.ALPHA_NONE
	out["cover"] = snappedf(float(used.size.x * used.size.y) / maxf(1.0, px), 0.001)
	var img := src
	if not out["opaque"]:
		img = src.duplicate() as Image
		img.fix_alpha_edges()
	var ll := img.save_webp_to_buffer(false)
	out["lossless"] = [mini(ll.size(), ll.compress(FileAccess.COMPRESSION_DEFLATE).size()), px * 4]
	var ly := img.save_webp_to_buffer(true, LOSSY_QUALITY)
	out["lossy"] = [mini(ly.size(), ly.compress(FileAccess.COMPRESSION_DEFLATE).size()), px * 4]
	for f: Array in VRAM_FORMATS:
		var c := img.duplicate() as Image
		if c.compress(f[1], Image.COMPRESS_SOURCE_SRGB, f[2]) != OK or not c.is_compressed():
			out[f[0]] = [-1, -1]
			continue
		var d := c.get_data()
		out[f[0]] = [d.compress(FileAccess.COMPRESSION_DEFLATE).size(), d.size()]
	return out


func _print_summary() -> void:
	var tags := {}
	var order: Array[String] = []
	for r: Dictionary in _report_items:
		var key := "%s / %s" % [r["group"], r["tag"]]
		if not tags.has(key):
			tags[key] = {"n": 0, "px": 0}
			order.append(key)
		var t: Dictionary = tags[key]
		t["n"] += 1
		t["px"] += int(r["px"])
		for fmt in ["lossless", "lossy", "astc", "etc2", "astc8"]:
			var v: Array = r.get(fmt, [0, 0])
			var cur: Array = t.get(fmt, [0, 0])
			t[fmt] = [int(cur[0]) + maxi(0, int(v[0])), int(cur[1]) + maxi(0, int(v[1]))]
	print("")
	print("MJERENJE (MB = 10^6 B; AAB = deflate .ctex, VRAM = memorija teksture)")
	print("%-34s %4s %7s | %-13s | %-13s | %-13s | %-13s | %-13s" % ["grupa / dio", "n", "Mpx", "Lossless", "Lossy 0,7", "ASTC 4x4", "ETC2", "ASTC 8x8"])
	print("%-34s %4s %7s | %-13s | %-13s | %-13s | %-13s | %-13s" % ["", "", "", "AAB / VRAM", "AAB / VRAM", "AAB / VRAM", "AAB / VRAM", "AAB / VRAM"])
	var tot := {"n": 0, "px": 0}
	for key in order:
		var t: Dictionary = tags[key]
		_print_row(key, t)
		tot["n"] += t["n"]
		tot["px"] += t["px"]
		for fmt in ["lossless", "lossy", "astc", "etc2", "astc8"]:
			var cur: Array = tot.get(fmt, [0, 0])
			var v: Array = t[fmt]
			tot[fmt] = [int(cur[0]) + int(v[0]), int(cur[1]) + int(v[1])]
	_print_row("UKUPNO", tot)


func _print_row(label: String, t: Dictionary) -> void:
	var cells := PackedStringArray()
	for fmt in ["lossless", "lossy", "astc", "etc2", "astc8"]:
		var v: Array = t[fmt]
		cells.append("%5.2f / %5.1f" % [int(v[0]) / 1e6, int(v[1]) / 1e6])
	print("%-34s %4d %7.2f | %s" % [label.substr(0, 34), int(t["n"]), int(t["px"]) / 1e6, " | ".join(cells)])
