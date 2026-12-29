extends SceneTree

## Dev (2026-12-27): koliko bi najteži efekti redizajna Shopa i Journala koštali u igri
## (Godot 4.7, gl_compatibility) — PRIJE ugradnje. Ne uvezuje se u igru.
## Krug 5: sva logika je u redesign_bench_runner.gd (ista jezgra pokreće i dev scenu za telefon,
## redesign_phone_bench.tscn); ovdje je samo SceneTree omotač za laptop.
## Efekti (redesign_bench_*.gd): list (Shop › Seasons lista), popup (pop-up sezone s pravom
## livadom), looks (snimak runa u Looks pop-upu), hint (Boosters › Merge Hint mini-Arena),
## journal (listanje, claim, detalj cvijeta). Svaki efekat ima više implementacija (varijante).
## Osnovica: empty (prazan ekran) i base_* (pravi hub: Home kartica/polje, Shop, Journal).
##
## Env: MM_ONLY=list,popup,…,empty,base (efekat ili prefiks case-a) · MM_VARIANTS=a,b ·
## MM_REPS=3 · MM_SECS=1.0 (množilac trajanja) · MM_SIZE=1080x2400 · MM_OUT=putanja.csv ·
## MM_JSON=putanja.json · MM_SHOTS=folder (PNG svakog case/varijante poslije mjerenja) · MM_WARM=0.6
## Pokretanje BEZ --headless, prozor van ekrana, bez zvuka, save na kopiji (APPDATA):
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/redesign_bench.gd

const RUNNER := preload("res://scripts/dev/redesign_bench_runner.gd")


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var runner: RefCounted = RUNNER.new(self)
	var code: int = await runner.call("run")
	quit(code)
