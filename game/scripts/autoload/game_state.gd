extends Node

const SCENE_MAIN := "res://scenes/main_menu.tscn"
const SCENE_META_HUB := "res://scenes/meta/meta_hub.tscn"
const SCENE_RUN := "res://scenes/run/run_scene.tscn"
const SCENE_LOOT := "res://scenes/ui/loot_screen.tscn"
const SCENE_CAMP := "res://scenes/camp/camp_scene.tscn"
const SCENE_MERGE_ARENA := "res://scenes/camp/merge_arena.tscn"
const SCENE_SHOP := "res://scenes/ui/shop_screen.tscn"
const SCENE_COLLECTION := "res://scenes/ui/collection_journal.tscn"

## Ormar (design_handoff_wardrobe): slotovi čiji se izgled promijenio — svaka
## površina iz slot.applies_to se osvježi bez restarta.
signal cosmetics_changed(slots: Array)
## Trail v2 (sljedeci-build/trail-ukrasi-v2.md § 4): uključeni ukrasi uz stazu poslije svake promjene
## (prekidač, kupovina, Ormar, izbacivanje). Uz njega ide i cosmetics_changed(["trail"]).
signal trail_enabled_changed(ids: Array)
## Build 23 (analitika v2): bilješke za Analytics — samo brojevi i kategorije iz koda.
## "coins" {n: ±coina, src: izvor / namjena} · "run" {level, season, failed, endless, counted, frontier}
## · "upgrade" {track, level, season} · "camp_sale" {flowers, seeds}. Vidi AnalyticsEvents.
signal analytics_note(kind: String, data: Dictionary)
## Build 23 · G1 Daily Goals: događaj za analitiku (`goals_open` / `goal_done` / `goals_bonus`, props
## bez dana — dan dodaje Analytics). Signal, da GameState ne zove autoload analitike direktno.
signal daily_goals_event(event_name: String, props: Dictionary)

## Build 23 · G1 Daily Goals (preload: bez class_name, vidi daily_goals.gd).
const DailyGoalsScript := preload("res://scripts/economy/daily_goals.gd")
## Review N-47: dev skripta na pravom folderu ne piše ništa i ugasi se (izlaz 3).
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")

## Tuned for ArenaSeedChip.DISPLAY_SCALE 1.4 (chip radius 67.2): snap/magnet
## scaled 1.4x from the original 100/130.
const ARENA_MAX_CHIPS := 30
const ARENA_SNAP_DISTANCE := 140.0
const ARENA_MAGNET_RADIUS := 182.0

## FIX-TEL-3 (2026-11-12, na zahtjev): Muncher je bio preslab — +30 % brzine (85 → 110,5),
## zaleđenost poslije T3 prepolovljena (2 → 1 s).
const ARENA_PEST_SPEED := 110.5
const ARENA_PEST_EAT_RADIUS := 36.0
const ARENA_PEST_EAT_DURATION := 0.5
const ARENA_PEST_T3_FREEZE := 1.0
const ARENA_PEST_WAKE_DELAY := 0.3
const ARENA_PEST_TARGET_REEVAL := 0.25

const CAMP_BED_COUNT := 9
const GREENHOUSE_SLOT_COUNT := 2
## Nekadašnji limit vreće — više NIJE limit (2026-10-16, vreća prima sav plijen). Ostaje kao
## referenca „puna korpa" (40 sjemenki = puna gomila u korpi Arene) i za stare testove.
const SEED_BAG_SOFT_CAP := 40
const ARENA_MERGE_STACK := 4
## Dnevni poklon (balans ciklus 1: ranije 8 C + 3 sjemena — nevidljivo uz nove cijene).
## Build 23 (G2): = dan 1 niza; cijeli niz je DailyGiftDomain.LADDER.
const DAILY_CHEST_COINS := 75
## Review N-46: sat više od ovoliko dana iza dana igre = greška sata, dan igre postane današnji.
## Do ovoliko (let preko vremenske zone) dan igre čeka kao prije (N-23).
const CLOCK_FIX_DAYS := 2
const DAILY_CHEST_SEEDS := 5
const MAX_MERGE_TIER := 3
const MAGNET_MAX_LEVEL := 4
const MAGNET_COST_T2 := 2
const MULTIPLIER_MAX_LEVEL := 4
const MULTIPLIER_COST_T3 := 2
const UPGRADE_FLOWER_COST := 2
const MULTIPLIER_VALUES: Array[float] = [1.0, 1.25, 1.5, 1.75, 2.0]
const MYTHIC_RARITY := 3

const EXCHANGE_SEED_COUNT := 1
## Coins per seed traded, keyed by rarity ★1–3 (Bug-031).
const SEED_EXCHANGE_COINS_BY_RARITY := {1: 1, 2: 2, 3: 4}
## Coins per crystal/flower traded, keyed by rarity ★1–3.
const CRYSTAL_EXCHANGE_COINS_BY_RARITY := {1: 5, 2: 10, 3: 20}
## Build 22 (izmjena 16): jednokratna nagrada za ★3 cvijet u Journalu (tap na sliku) — 6×
## prodajna vrijednost kristala, po rijetkosti.
const JOURNAL_T3_COINS_BY_RARITY := {1: 30, 2: 60, 3: 120}

const SEED_TYPE_CLOVER := "clover"

const SEED_DISPLAY_NAMES: Dictionary = {
	SEED_TYPE_CLOVER: "Clover",
	"daisy": "Daisy",
	"buttercup": "Buttercup",
	"tulip": "Tulip",
	"sunflower": "Sunflower",
	"pumpkin": "Pumpkin",
}

# Default spawn rarity (★ count). Mythic (3) → staklenik.
const SEED_RARITY: Dictionary = {
	SEED_TYPE_CLOVER: 1,
	"daisy": 1,
	"buttercup": 1,
	"tulip": 2,
	"sunflower": 2,
	"pumpkin": 3,
}

const MAGNET_BASE_RADIUS := 40.0
## Max magnet (40 + 4 × 55 = 260 px) dohvata susjednu stazu (razmak 270, pickup r 18–26) —
## ranije 232 px ni na max nije dohvatao ništa izvan svoje staze (balans ciklus 1).
const MAGNET_RADIUS_PER_LEVEL := 55.0

const LOADOUT_SLOT_COUNT := 1
## FIX-TEL-9g (odluka vlasnika 2026-12-10): sjeme u korpi pada 20 % češće nego inače — SAMO ta
## vrsta; ostala sjemena padaju kao bez korpe (RunBalance.basket_seed_chance). Zamijenilo je
## 8f / 9f (+10 % šanse za svako sjeme i izabrana vrsta × 2).
const LOADOUT_SEED_BONUS := 0.20

const COMPANION_PIP := "pip"

enum TutorialStep { RUN1, CAMP1, RUN2, CAMP_MERGE, FREE }

## Build 24 #18 (B14): Endless „Brisk" kreće od sata i težine 2:00 (preskače laganu rampu);
## nudi se kad je rekord Endlessa te sezone ≥ 4:00. Calm (od 0:00) je uvijek default.
## Stari enum EASY / NORMAL / HARD je obrisan — ključ "endless_difficulty" iz starih saveova se ignoriše.
const ENDLESS_BRISK_START_SEC := 120.0
const ENDLESS_BRISK_UNLOCK_SEC := 240.0

## Endless se završava samo padom ili izlaskom — plijen ostaje cijeli (ne pola kao u levelu).
const ENDLESS_KEEPS_FULL_LOOT := true
## Build 21 (10a): Endless pomjera Home polje tek kad traje bar ovoliko (pad u levelu nikad).
const FIELD_ENDLESS_MIN_SEC := 120.0

const TUTORIAL_FLAGS_PATH := "user://tutorial_flags.json"
const PLAYER_SAVE_PATH := "user://player_save.json"
const PLAYER_SAVE_TMP_PATH := "user://player_save.json.tmp"
const PLAYER_SAVE_BAK_PATH := "user://player_save.json.bak"
const SAVE_VERSION := 12
## FIX-TEL-5 (2026-11-21, na zahtjev vlasnika): jednokratni reset napretka pri updateu. Save
## nosi "reset_epoch"; save s manjim brojem (ili bez njega — svi buildovi do code 14) se pri
## prvom pokretanju briše i igra kreće od tutorijala. Nova instalacija odmah dobije trenutni
## broj, pa se njoj ništa ne briše. Postavke (settings.cfg) ostaju.
## PAZI: povećanje ovog broja briše napredak SVIM igračima koji ažuriraju. Poslije javne
## objave ga ne diraj.
const SAVE_RESET_EPOCH := 1
## Samo na telefonu: save na laptopu je razvojni (testovi ga kopiraju). Test ga pali ručno.
var save_reset_enabled: bool = OS.get_name() == "Android"
const RETIRED_SEED_TYPE_IDS: Array[String] = ["watermelon"]

var last_seed_bag: Dictionary = {}
## Build 24 · § 12.5 (D7): najbolje sjeme zadnjeg plijena ({type_id, count, rarity}) — Pip ga drži
## na Home polju 20 s. Postavi se kad plijen uđe u vreću; polje ga uzme (isprazni). Ne snima se.
var pip_best_find: Dictionary = {}
var last_run_coins: int = 0
var last_raw_coins: int = 0
var last_loot: int = 0
var wallet_coins: int = 0
var last_failed: bool = false
var last_raw_seed_total: int = 0
var loot_doubled: bool = false
## Review N-23: dan igre (game_day) — najveći lokalni dan koji je igra vidjela; od N-46 se vrati na
## današnji kad je sat bio više od CLOCK_FIX_DAYS dana ispred. U saveu.
var max_seen_day: String = ""
## Review N-46: najveći dan koji je sat uređaja ikad pokazao (≥ max_seen_day). U saveu.
var day_high: String = ""
## Review N-46: dani koje je skok sata unaprijed preskočio, [day_gap_from, day_gap_to) — nikad nisu
## bili dan igre, pa ih igra smije dati kad se sat vrati. U saveu; prazno = nema.
var day_gap_from: String = ""
var day_gap_to: String = ""
## Review N-46: dan igre koji je već bio dan igre (sat vraćen, pa opet naprijed) — nagrade tog dana su
## već uzete. U saveu.
var day_reused: String = ""
## Stari save (bez day_high): prvo odmrzavanje smatra dane od danas do max_seen_day svježim — stari
## build nije pamtio koje je dane preskočio. Samo u memoriji.
var _day_legacy: bool = false
## Samo testovi: lažni lokalni datum („YYYY-MM-DD") umjesto sata sistema (kao WeeklySeedDomain.debug_date).
var debug_today: String = ""
## Review N-24: coini koje je Revive skinuo (pola plijena s pada) dok nastavljeni run ne završi.
## U saveu: kad se igra ugasi usred nastavka, sljedeće pokretanje ih vrati (recover_pending_loot).
var revive_refund_coins: int = 0
var revive_used_this_run: bool = false
## Build 21 (10a): ovaj run je već pomjerio Home polje (najviše jednom po runu, i kroz Revive).
## Samo u memoriji — Revive je u istoj sesiji.
var field_counted_this_run: bool = false
## Build 24 · Second wind (BAL-01; #411 stepenice): stepenica ovog runa (0 = bez pomoći) i dio prepreka
## koji tada otpada. Zaključa se na startu (Play / Retry, begin_fresh_run); Revive nastavlja isti run s
## istom stepenicom. Izvana se čita second_wind_step_of_run() (build 25: lakše formacije).
var run_second_wind_step: int = 0
var run_second_wind_cut: float = 0.0
## Zadnji kadar runa (R5 · kraj runa se crta preko njega). Samo u memoriji, ne u saveu.
var last_run_snapshot: Texture2D = null

## Property (not a plain var) — see seed_bag_domain.gd's header for why:
## ~50 sites in this file plus several external scripts read/write
## GameState.seed_bag directly as a raw Dictionary. The getter returns the
## actual backing Dictionary (not a copy) so in-place mutations like
## `seed_bag[type_id] = x` keep working exactly as before.
var seed_bag: Dictionary:
	get: return seed_bag_domain.bag
	set(value): seed_bag_domain.bag = value
## Property (not a plain var) — arena_leftover_d_smoke.gd and
## game/tools/grant_test_seeds.gd both reset this by name via
## gs.set("_debug_leftover_bag_applied", false) to force a fresh apply.
var _debug_leftover_bag_applied: bool:
	get: return debug._leftover_bag_applied
	set(value): debug._leftover_bag_applied = value
var resume_pending: bool = false
var carry_seed_bag: Dictionary = {}
var carry_coins: int = 0
## Revive nastavlja run s brojevima PRIJE Loot Boosta (carry_* su već pojačani — za prikaz);
## ranije se boost na kraju primijenio drugi put na sve skupljeno prije pada (2026-10-16).
var carry_raw_seed_bag: Dictionary = {}
var carry_raw_coins: int = 0
var carry_twins: int = 0
## Build 24 (run.md): zlatni grm i nizovi (grm, korpa) — Revive nastavlja isti run (RunBonus to_dict).
var carry_run_bonus: Dictionary = {}
## Za pečat na kraju runa: koliki je Loot Boost bio i koliko je sjemenki bilo dvostruko (Twin).
var last_loot_multiplier: float = 1.0
var last_run_twins: int = 0
## Build 24 (B1): koliko je zlatnih grmova pokupljeno u ovom runu (pečat na kraju; Revive zbraja).
var last_run_golden: int = 0
## Integracija build 24 (analitika `gb`): koliko je zlatnih već javljeno u ovom runu — kraj poslije
## Revivea javi samo nove (plan zlatnog grma nastavlja brojanje kroz Revive).
var golden_noted_this_run: int = 0
var carry_elapsed: float = 0.0
## Build 22 (izmjena 15): gornji dio staze u trenutku pada (prepreke, coini, sjeme, grm) — Revive ih
## vrati na isto mjesto. Samo u memoriji, kao resume_pending (Revive je odmah poslije pada).
var revive_world: Array = []
var carry_orbs: int = 0
var carry_seeds: int = 0

# null = prazno; inače { type_id, tier }
var garden_beds: Array = []
var greenhouse_beds: Array = []

## Property (not a plain var) — see crystal_stash.gd's header for why:
## camp_controller.gd reads/writes GameState.garden_crystal_stash directly as
## a raw Dictionary. The getter returns the actual backing Dictionary (not a
## copy) so in-place mutations keep working as before — same pattern as
## seed_bag.
var garden_crystal_stash: Dictionary:
	get: return crystal_stash_domain.stash
	set(value): crystal_stash_domain.stash = value

## Extracted domains (plan-arhitektura-refaktor.md Stage 3+). Instantiated in
## _ready(). Facade methods below (owns_cosmetic, use_booster, ...) forward to
## these — external call sites are unchanged.
var cosmetics: Cosmetics
var boosters: Boosters
var companions: Companions
var tutorial: Tutorial
var seed_bag_domain: SeedBagDomain
var crystal_stash_domain: CrystalStashDomain
var bloom_inbox_domain: BloomInboxDomain
## Berba cvijeća na Home polju (FIX-TEL-7c).
var field_harvest: FieldHarvestDomain
## Build 23 · D3: vijenac pune livade (claim jednom po sezoni).
var meadow_trophies: MeadowTrophyDomain
var arena_domain: ArenaDomain
## Build 23 · G1 Daily Goals (DG-01) — save ključ "daily_goals".
var daily_goals: DailyGoalsScript
var seasons_domain: SeasonsDomain
var level_path_domain: LevelPathDomain
## Build 21 (P10 / 10b): višak i rezerva cvijeća za Camp, tačka „novi višak".
var flower_extra_domain: FlowerExtraDomain
## Build 24 · E3: sjemenka sedmice (save ključ `weekly_seed`).
var weekly_seed: WeeklySeedDomain
## Build 24 (§ 8.8 · D9 + F2): sljedeća besplatna sezona „spremna" — tačka i poruka jednom.
const SeasonReadyScript := preload("res://scripts/economy/season_ready.gd")
var season_ready: SeasonReadyScript
## Build 24 (J2): Free coins u Shopu i ×2 coini sanduka — prekidači i dnevni brojač.
var rewarded_spots: RewardedSpots
var save_migrations: SaveMigrations
var debug: GameStateDebug
## RET-01: lokalni brojač aktivnosti (dani, sesije, vrijeme igre) — opcioni ključ "activity".
var activity: ActivityLog
var _activity_timer: Timer

## Shop v2: Merge Hint je jednokratna kupovina — boosters.merge_hint_owned je izvor.
var merge_hint_owned: bool:
	get: return boosters.merge_hint_owned
	set(value): boosters.merge_hint_owned = value

var magnet_level: int = 0
## Po sezoni: { season_id: { magnet, loot, twin } }. Stari save bez ključa prepisuje
## globalne nivoe na aktivnu sezonu; nova sezona kreće od 0.
var season_upgrades: Dictionary = {}
var multiplier_level: int = 0
var discovered_blooms: Dictionary = {}

## Kept as properties (not plain facade methods) because main_menu.gd and
## loot_screen.gd read GameState.tutorial_complete/tutorial_step as raw
## fields, and several functions below (get_run_duration, loadout_enabled,
## ...) do the same internally — the shim lets `tutorial` own the real
## storage without touching every one of those read sites.
var tutorial_complete: bool:
	get: return tutorial.complete
	set(value): tutorial.complete = value
var tutorial_step: int:
	get: return tutorial.step
	set(value): tutorial.step = value

var ads_removed: bool = false
## Settings → Reduce motion (Season Kit faza 2): gasi njihanje cvijeća na polju; ambijent
## samo ako je UiSeasons.REDUCE_MOTION_STOPS_AMBIENT. Settings ekran još ne postoji (D0-P) —
## kad ga napraviš, ovdje ga poveži i snimi u save.
var reduce_motion: bool = false
## Settings (user://settings.cfg, ne u saveu napretka): vibracija na merge / pickup.
var vibration_enabled: bool = true
## Build 22 (izmjena 4), settings.cfg: tap u lijevu / desnu polovinu ekrana u runu = jedna staza.
## Od 2026-12-29 po defaultu uključen (UiSettings.tap_to_move_of).
var tap_to_move: bool = true
## Build 24 · K11, settings.cfg: mod za ljevake — u runu pauza lijevo i traka napretka desno, u Areni
## Pip desno (UiRun.pause_rect / hud_rect / rail_*, UiArena.pip_position).
var left_handed: bool = false
var starter_pack_owned: bool = false
## Tokeni IAP kupovina koje su već dodijelile potrošni Loot Burst. Opcioni ključ
## u saveu — stari save bez njega ostaje prazan (ne diže SAVE_VERSION).
var granted_purchase_tokens: Array[String] = []
## Unix vrijeme prvog pokretanja — Starter Pack se nudi 7 dana od njega
## (MonetizationConfig.STARTER_PACK_DAYS). Stari saveovi: počinje pri prvom
## pokretanju verzije koja ga zna.
var first_launch_unix: int = 0
## Level kampanje = kamen Level Patha aktivne sezone (1…25; put završen → ponovo 25).
## Napredak je po sezoni u level_path_domain; ovo svojstvo čitaju run i HUD.
var run_level: int:
	get: return level_path_domain.play_level_of(active_season_id) if level_path_domain else 1
	set(value): level_path_domain.set_level(active_season_id, value)
## Level Path otvoren na polju (samo u memoriji, kao home_season_field_open) — povratak
## iz runa ide nazad na put.
var level_path_open: bool = false
## Pređen level čeka skok Pipa na putu: {season, from, to}; prazno = nema skoka.
var level_path_hop: Dictionary = {}
var endless_runs_completed: int = 0
## #18: sezone u kojima je zadnji izbor bio Brisk (season_id → true); nema ključa = Calm.
var endless_brisk_seasons: Dictionary = {}
## #18: sat na startu ovog Endless runa (0 Calm, 120 Brisk). Retry ga zadržava, level ga vraća na 0.
var endless_start_sec: float = 0.0
var run_is_endless: bool = false
## Zadnji run je bio Endless: preživljeno (s) i da li je to novi rekord sezone (Loot ekran).
var last_run_endless: bool = false
var last_endless_sec: float = 0.0
var last_endless_new_best: bool = false
## Build 23 (B15): Endless ciljevi pređeni na kraju ovog runa (sekunde) i njihovi coini (već u
## novčaniku; Double ih ne udvostručuje). docs/06-production/build-23/male-stavke.md.
var last_endless_goals: Array[int] = []
var last_endless_goal_coins: int = 0
## Rekord sezone prije ovog runa (R5 „Was 4:25" kad je oboren; 0 = nije ga bilo).
var last_endless_prev_best: float = 0.0

# Jedan slot: type_id iz baga → ta vrsta pada +LOADOUT_SEED_BONUS češće u runovima svoje sezone.
var loadout_type_id: String = ""

# Najviši indeks u SeedUnlockConfig.CHAIN koji je otključen (0 = samo Clover).
var seed_unlock_index: int = 0
var lifetime_seeds_collected: Dictionary = {}
var collection_kept_tiers: Dictionary = {}
var last_daily_chest_day: String = ""
## Build 23 (G2 niz dnevnog poklona kroz 7 dana, G3 „Pip te čeka", G4 Pipov dnevni poklon) —
## docs/06-production/build-23/G2-G4-dnevni-pokloni.md.
var daily_gift: DailyGiftDomain = DailyGiftDomain.new()
var collection_journal_pending: Dictionary = {}
## Build 22: vrste čija je ★3 nagrada u Journalu pokupljena (type_id → true). Stari save bez
## ključa: svaki ★3 cvijet je odmah spreman za claim.
var journal_t3_claimed: Dictionary = {}
## Build 22 P7 (izmjena 11): vrste koje je igrač vidio u Basket pickeru (type_id → true). Tačka na
## Basketu gori kad postoji vrjednije sjeme (veći raritet od izabranog) koje još nije vidio.
var basket_seen: Dictionary = {}

## Properties (not plain vars) — see crystal_stash.gd's header for why: the
## save dict (to_save_dict/apply_from_save) reads/writes these by the same
## names as before Stage 4.7, now shimmed to arena_domain's fields.
var combo_coin_day: String:
	get: return arena_domain.combo_coin_day
	set(value): arena_domain.combo_coin_day = value
var combo_coins_granted_today: int:
	get: return arena_domain.combo_coins_granted_today
	set(value): arena_domain.combo_coins_granted_today = value
var arena_daily_day: String:
	get: return arena_domain.daily_day
	set(value): arena_domain.daily_day = value
var arena_daily_kind: String:
	get: return arena_domain.daily_kind
	set(value): arena_domain.daily_kind = value
var arena_daily_progress: int:
	get: return arena_domain.daily_progress
	set(value): arena_domain.daily_progress = value
var arena_daily_goal: int:
	get: return arena_domain.daily_goal
	set(value): arena_domain.daily_goal = value
var arena_daily_claimed_day: String:
	get: return arena_domain.daily_claimed_day
	set(value): arena_domain.daily_claimed_day = value
var arena_daily_streak: int:
	get: return arena_domain.daily_streak
	set(value): arena_domain.daily_streak = value

## Property (not a plain var) — see bloom_inbox.gd's header for why. Nothing
## external reads this raw today, but the shim keeps the same pattern as
## seed_bag/garden_crystal_stash and lets tests poke the real backing Array.
var bloom_inbox: Array:
	get: return bloom_inbox_domain.inbox
	set(value): bloom_inbox_domain.inbox = value

var meta_hub_active: bool = false
var meta_hub_pending_page: int = MetaHubPages.MAIN
## Properties (not plain vars) — see crystal_stash.gd's header for why: the
## save dict and several UI files (main_menu.gd, season_stage.gd) read/write
## these by the same names as before Stage 4.8, now shimmed to
## seasons_domain's fields.
var active_season_id: String:
	get: return seasons_domain.active_id
	set(value): seasons_domain.active_id = value
var focus_season_id: String:
	get: return seasons_domain.focus_season_id
	set(value): seasons_domain.focus_season_id = value
var home_band: String:
	get: return seasons_domain.home_band
	set(value): seasons_domain.home_band = value
var home_season_field_open: bool:
	get: return seasons_domain.field_open
	set(value): seasons_domain.field_open = value
var home_season_field_id: String:
	get: return seasons_domain.field_id
	set(value): seasons_domain.field_id = value
var paid_strip_focus_id: String:
	get: return seasons_domain.paid_strip_focus_id
	set(value): seasons_domain.paid_strip_focus_id = value
var unlocked_seasons: Array[String]:
	get: return seasons_domain.unlocked
	set(value): seasons_domain.unlocked = value
var owned_paid_seasons: Array[String]:
	get: return seasons_domain.owned_paid
	set(value): seasons_domain.owned_paid = value
## Ranije: hub u debug buildu na svakom otvaranju vraćao sezone na S1 + S2 i brisao kupljene
## (debug_playtest_two_free). Ugašeno 2026-10-12 — brisalo je pravi napredak; testovi ga još postavljaju.
var skip_debug_season_unlock: bool = false


func _ready() -> void:
	_refuse_dev_run_on_real_save()
	# Settings (zvuk, vibracija, pokreti) prije svega ostalog — busovi postoje i bez zvukova.
	UiSettings.apply(UiSettings.load_settings())
	_apply_tall_screen()
	var window := get_window()
	if window != null and not window.size_changed.is_connected(_apply_tall_screen):
		window.size_changed.connect(_apply_tall_screen)
	cosmetics = Cosmetics.new(self)
	boosters = Boosters.new(self)
	companions = Companions.new(self)
	tutorial = Tutorial.new(self)
	seed_bag_domain = SeedBagDomain.new(self)
	crystal_stash_domain = CrystalStashDomain.new(self)
	bloom_inbox_domain = BloomInboxDomain.new(self)
	field_harvest = FieldHarvestDomain.new(self)
	meadow_trophies = MeadowTrophyDomain.new(self)
	arena_domain = ArenaDomain.new(self)
	daily_goals = DailyGoalsScript.new()
	seasons_domain = SeasonsDomain.new(self)
	level_path_domain = LevelPathDomain.new(self)
	flower_extra_domain = FlowerExtraDomain.new(self)
	weekly_seed = WeeklySeedDomain.new(self)
	season_ready = SeasonReadyScript.new(self)
	rewarded_spots = RewardedSpots.new()
	save_migrations = SaveMigrations.new(self)
	debug = GameStateDebug.new(self)
	activity = ActivityLog.new()
	# Desktop dev: miš mora ostati miš (emulacija toucha lomi BaseButton.signale).
	Input.emulate_touch_from_mouse = false
	if not load_player_save():
		if not _save_unreadable:
			reset_garden_beds()
			reset_greenhouse_beds()
			tutorial.migrate_legacy_flags()
			debug.apply_resources_if_new_game()
			_normalize_season_progress()
			_ensure_first_launch()
	else:
		apply_debug_leftover_test_bag()
		recover_pending_loot()
	_start_activity()


## Build 21 (10f2–3): kandidati redom — živi fajl, pa .tmp (noviji je od .bak: piše se prvi, a
## ostane samo ako je pisanje prekinuto), pa .bak. Ranije je nedostajući ili prazan živi fajl
## značio novu igru i .tmp / .bak se nisu ni gledali (napredak izgubljen ako Android ugasi igru
## između brisanja i preimenovanja). Kad postoji bar jedan neprazan fajl a nijedan nije čitljiv:
## fajlovi idu u player_save.corrupt-<unix>*.json (ništa se ne briše), igra kreće ispočetka,
## snima normalno i jednom kaže igraču šta se desilo (save_lost_notice).
func load_player_save() -> bool:
	save_load_report = {"restored": "", "unreadable": ""}
	var unreadable: Array[String] = []
	save_from_newer = false
	save_newer_build = 0
	for path: String in [PLAYER_SAVE_PATH, PLAYER_SAVE_TMP_PATH, PLAYER_SAVE_BAK_PATH]:
		if not FileAccess.file_exists(path):
			continue
		var text := FileAccess.get_file_as_string(path)
		if text.strip_edges().is_empty():
			continue
		var parsed: Variant = JSON.parse_string(text)
		if not parsed is Dictionary:
			unreadable.append(path)
			continue
		_save_unreadable = false
		if _save_needs_reset(parsed):
			_wipe_save_for_reset()
			return false
		_note_save_origin(parsed, path)
		if path == PLAYER_SAVE_PATH:
			_save_disk_hash = text.hash()
			return _apply_save_dict(parsed)
		push_warning("GameState: live save missing or unreadable — restored %s" % path.get_file())
		save_load_report["restored"] = "tmp" if path == PLAYER_SAVE_TMP_PATH else "bak"
		var hash_before := _save_disk_hash
		var ok := _apply_save_dict(parsed)
		# Rezerva odmah postaje živi fajl: inače bi odgođeni save stao na „fajl promijenio neko
		# drugi" (hash). Pokvaren živi fajl ne prepisuje dobar .bak (_write_save_atomic).
		# Save iz novije verzije se ne piše ni ovdje (build 23 b) — fajlovi ostaju kakvi jesu.
		# #486: ako je učitavanje već snimilo (povrat izbačenih stvari, migracija boostera), taj save
		# je noviji od teksta rezerve — ne prepisuj ga (inače povrat nestane s diska i isplati se opet).
		var saved_on_load := _save_disk_hash != hash_before
		if ok and not save_from_newer and not saved_on_load and _write_save_atomic(text):
			_save_disk_hash = text.hash()
		return ok
	if not unreadable.is_empty():
		_quarantine_unreadable_saves(unreadable)
	else:
		_save_unreadable = false
	return false


## Nečitljivi fajlovi savea se sklone pod novo ime (corrupt-<unix>), ne brišu se. Ako ni to ne
## uspije, ostaje stara zaštita: _save_unreadable = igra ne prepisuje fajl.
func _quarantine_unreadable_saves(paths: Array[String]) -> void:
	if RealSaveGuard.writes_blocked():
		_save_unreadable = true
		return
	var stamp := int(Time.get_unix_time_from_system())
	for path in paths:
		var suffix := ""
		if path == PLAYER_SAVE_BAK_PATH:
			suffix = ".bak"
		elif path == PLAYER_SAVE_TMP_PATH:
			suffix = ".tmp"
		var dest := "user://player_save.corrupt-%d%s.json" % [stamp, suffix]
		if DirAccess.rename_absolute(path, dest) != OK:
			_save_unreadable = true
			save_load_report["unreadable"] = "blocked"
			push_error("GameState: player save unreadable and could not be moved — refusing to overwrite")
			return
	_save_unreadable = false
	_save_disk_hash = 0
	save_lost_notice = true
	save_load_report["unreadable"] = "quarantined"
	push_warning("GameState: unreadable save moved to player_save.corrupt-%d*.json — new game" % stamp)


## Build 23 (b): version code ove igre (project.godot `application/config/version_code`; kapija
## release-check.ps1 drži ga jednakim exportu). Upisuje se u save kao "build".
static func game_build() -> int:
	return int(ProjectSettings.get_setting("application/config/version_code", 0))


## Save je napisala NOVIJA verzija igre: veći version code ("build") ili veći SAVE_VERSION.
static func save_dict_is_newer(data: Dictionary) -> bool:
	return int(data.get("build", 0)) > game_build() or int(data.get("version", 0)) > SAVE_VERSION


func _note_save_origin(data: Dictionary, path: String) -> void:
	if not save_dict_is_newer(data):
		return
	save_from_newer = true
	save_newer_build = int(data.get("build", 0))
	push_warning("GameState: %s was written by a newer game (build %d, save v%d; this is build %d, save v%d) — loaded read-only, never overwritten" % [
		path.get_file(), save_newer_build, int(data.get("version", 0)), game_build(), SAVE_VERSION])


## Hub kaže igraču (jednom po pokretanju) da je save iz novije verzije i da ažurira igru.
func has_save_newer_notice() -> bool:
	return save_from_newer and not save_newer_notice_seen


func mark_save_newer_notice_seen() -> void:
	save_newer_notice_seen = true


## Hub pokaže poruku (jednom) da je save bio nečitljiv i da je počela nova igra.
func has_save_lost_notice() -> bool:
	return save_lost_notice


func clear_save_lost_notice() -> void:
	if not save_lost_notice:
		return
	save_lost_notice = false
	save_player_save_soon()


func _save_needs_reset(data: Dictionary) -> bool:
	return save_reset_enabled and int(data.get("reset_epoch", 0)) < SAVE_RESET_EPOCH


## Briše save i njegovu kopiju; igra nastavlja kao nova instalacija (tutorijal).
func _wipe_save_for_reset() -> void:
	if RealSaveGuard.writes_blocked():
		return
	for path in [PLAYER_SAVE_PATH, PLAYER_SAVE_BAK_PATH, PLAYER_SAVE_TMP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_save_disk_hash = 0
	print("GameState: progress reset for this update (reset_epoch %d)" % SAVE_RESET_EPOCH)


## Arena (sipanje, combo coini, dnevni zadatak, ★3) snima više puta u par sekundi, a save na
## disku je 1,6–3,9 ms na laptopu (perf 2026-10-09) i padao je baš u frejm mergea. Ti pozivi
## idu ovuda: jedan save SAVE_SOON_SEC kasnije. Obični save_player_save(), promjena scene,
## zatvaranje i pauza aplikacije odmah ga isprazne.
const SAVE_SOON_SEC := 0.5
var _save_soon_pending: bool = false
## Hash sadržaja koji je GameState zadnji put sam napisao ili učitao. Odgođeni save ne prepisuje
## fajl koji je u međuvremenu promijenio neko drugi — smoke test koji vrati svoju kopiju savea
## pa izađe (flush na izlazu je inače upisivao testno stanje preko nje, 2026-10-10).
var _save_disk_hash: int = 0
## Nečitljiv save koji nije mogao biti sklonjen (corrupt-*). Ne tretiraj kao novu igru i ne pregazuj ga.
var _save_unreadable: bool = false
## Build 21 (10f3): save je bio nečitljiv i sklonjen → hub jednom kaže igraču. Ide u save dok se ne pokaže.
var save_lost_notice: bool = false
## Build 23 (b): save je napisala NOVIJA verzija igre (Auto Backup s drugog telefona, vraćena
## starija verzija, sideload). Učita se, ali se nikad ne prepiše: ova igra ne poznaje njena nova
## polja i obrisala bi ih. Ništa se ne snima dok igrač ne ažurira; hub mu to kaže.
var save_from_newer: bool = false
## Version code igre koja je napisala taj save (0 = noviji samo po SAVE_VERSION).
var save_newer_build: int = 0
## Poruka „Update" o novijem saveu je već pokazana u ovom pokretanju (samo u memoriji).
var save_newer_notice_seen: bool = false
var _save_newer_warned: bool = false
## Build 23 (analitika v2, događaji o greškama): kako je zadnji load_player_save prošao —
## restored "" / "tmp" / "bak", unreadable "" / "quarantined" / "blocked". Ne ide u save.
var save_load_report: Dictionary = {"restored": "", "unreadable": ""}
## Odgođeni save piše u pozadinskoj niti (vidi _on_save_soon_timer). Test ga pali ručno.
var save_async_enabled: bool = DisplayServer.get_name() != "headless"
var _save_task: int = -1


func save_player_save_soon() -> void:
	if _save_soon_pending:
		return
	if not is_inside_tree():
		save_player_save()
		return
	_save_soon_pending = true
	get_tree().create_timer(SAVE_SOON_SEC, true).timeout.connect(_on_save_soon_timer)


func flush_save_soon() -> void:
	if not _save_soon_pending:
		return
	_join_save_task()
	if _save_changed_on_disk():
		_save_soon_pending = false
		return
	save_player_save()


## Odgođeni save kad istekne tajmer. Pisanje na disk (tmp, .bak, brisanje, preimenovanje — 5
## operacija, ~7 ms na laptopu, višestruko na telefonu) ide u pozadinsku nit: padalo je 0,5 s
## poslije sipanja u Areni, tačno dok sjemenke lete (FIX-TEL-3 2026-11-12). Na glavnoj niti
## ostaje samo slaganje teksta. Headless testovi pišu odmah (čitaju fajl odmah poslije).
func _on_save_soon_timer() -> void:
	if not _save_soon_pending:
		return
	if not save_async_enabled:
		flush_save_soon()
		return
	var text := _build_save_text()
	_save_soon_pending = false
	if text.is_empty():
		return
	_join_save_task()
	var expect := _save_disk_hash
	# Optimistično: ako nit preskoči pisanje (fajl je promijenio neko drugi), hash na disku se
	# i dalje razlikuje od ovog, pa i sljedeći odgođeni save preskoči — isto kao sinhroni put.
	_save_disk_hash = text.hash()
	_save_task = WorkerThreadPool.add_task(_save_thread_body.bind(text, expect), false, "player save")


## Pozadinska nit: dira samo fajlove i svoje argumente.
func _save_thread_body(text: String, expect_hash: int) -> void:
	if expect_hash != 0:
		if not FileAccess.file_exists(PLAYER_SAVE_PATH):
			return
		if FileAccess.get_file_as_string(PLAYER_SAVE_PATH).hash() != expect_hash:
			return
	_write_save_atomic(text)


## Sačekaj pozadinsko pisanje (prije sinhronog savea, pauze i izlaza) — dva pisanja se ne miješaju.
func _join_save_task() -> void:
	if _save_task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_save_task)
	_save_task = -1


func is_save_task_running() -> bool:
	return _save_task >= 0 and not WorkerThreadPool.is_task_completed(_save_task)


func _save_changed_on_disk() -> bool:
	if _save_disk_hash == 0:
		return false
	if not FileAccess.file_exists(PLAYER_SAVE_PATH):
		return true
	return FileAccess.get_file_as_string(PLAYER_SAVE_PATH).hash() != _save_disk_hash


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if _activity_timer != null:
			activity.resume(_today_key(), int(Time.get_unix_time_from_system()))
		return
	if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED) \
			and _activity_timer != null:
		# Vrijeme igre do pauze mora na disk i kad ništa drugo ne čeka snimanje — Android
		# smije ubiti aplikaciju u pozadini bez novog obavještenja.
		activity.pause(_today_key(), int(Time.get_unix_time_from_system()))
		_save_soon_pending = true
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_PREDELETE:
		flush_save_soon()
		_join_save_task()


## RET-01: brojač radi samo kad igra stvarno teče (ne headless testovi). Pokretanje = sesija.
func _start_activity() -> void:
	if not ActivityLog.enabled() or _save_unreadable:
		return
	activity.start(_today_key(), int(Time.get_unix_time_from_system()), first_launch_unix)
	_activity_timer = Timer.new()
	_activity_timer.name = "ActivityTick"
	_activity_timer.wait_time = ActivityLog.TICK_SEC
	_activity_timer.timeout.connect(_tick_activity)
	add_child(_activity_timer)
	_activity_timer.start()
	# Dan se upiše i kad igrač zatvori igru prije prvog drugog snimanja.
	save_player_save_soon()


func _tick_activity() -> void:
	activity.tick(_today_key(), int(Time.get_unix_time_from_system()))


## Ekran statistike (Settings → 5 dodira na verziju): stanje do ove sekunde.
func activity_snapshot() -> Dictionary:
	if _activity_timer != null:
		_tick_activity()
	return activity.snapshot(_today_key())


## Copy red za kalkulator (scripts/analytics/retention_forecast.py cohort).
func activity_csv_row() -> String:
	if _activity_timer != null:
		_tick_activity()
	var version := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	return activity.csv_row(version, _today_key())


## `count_run` false = kraj poslije Revivea (isti run je već prebrojan; vrijeme i napredak se i dalje bilježe).
func _note_activity_run(played_level: int, count_run: bool = true) -> void:
	if _activity_timer == null:
		return
	var today := _today_key()
	activity.note_run(today, int(Time.get_unix_time_from_system()), played_level, active_season_id, count_run)
	var top := highest_unlocked_free_id()
	var passed := level_path_domain.level_of(top) - 1 if not top.is_empty() else 0
	activity.note_progress(today, tutorial_complete, is_endless_unlocked(active_season_id), top, passed)


func save_player_save() -> void:
	var text := _build_save_text()
	_save_soon_pending = false
	if text.is_empty():
		return
	_join_save_task()
	if not _write_save_atomic(text):
		return
	_save_disk_hash = text.hash()


## Cijelo stanje kao JSON tekst; prazno ako je save blokiran (nečitljiv fajl).
func _build_save_text() -> String:
	if _save_unreadable:
		push_error("GameState: save blocked — %s is unreadable" % PLAYER_SAVE_PATH)
		return ""
	if save_from_newer:
		if not _save_newer_warned:
			_save_newer_warned = true
			push_warning("GameState: save blocked — written by a newer game (build %d), update to save" % save_newer_build)
		return ""
	stash_upgrade_levels(active_season_id)
	if _activity_timer != null:
		_tick_activity()
	var data := {
		"version": SAVE_VERSION,
		"build": game_build(),
		"reset_epoch": SAVE_RESET_EPOCH,
		"wallet_coins": wallet_coins,
		"magnet_level": magnet_level,
		"multiplier_level": multiplier_level,
		"season_upgrades": _export_season_upgrades(),
		"loadout_type_id": loadout_type_id,
		"discovered_blooms": discovered_blooms.duplicate(),
		"garden_beds": _serialize_beds(garden_beds),
		"greenhouse_beds": _serialize_beds(greenhouse_beds),
		"ads_removed": ads_removed,
		"starter_pack_owned": starter_pack_owned,
		"granted_purchase_tokens": granted_purchase_tokens.duplicate(),
		"first_launch_unix": first_launch_unix,
		"endless_runs_completed": endless_runs_completed,
		"endless_brisk_seasons": endless_brisk_seasons.duplicate(),
		"seed_unlock_index": seed_unlock_index,
		"lifetime_seeds_collected": lifetime_seeds_collected.duplicate(),
		"collection_kept_tiers": collection_kept_tiers.duplicate(),
		"last_daily_chest_day": last_daily_chest_day,
		"max_seen_day": max_seen_day,
		"day_high": day_high,
		"day_gap": [day_gap_from, day_gap_to],
		"day_reused": day_reused,
		DailyGiftDomain.SAVE_KEY: daily_gift.save_value(),
		# Review N-24: plijen runa koji još nije u korpi (ekran plijena, ×2, Revive) — preživi gašenje.
		"pending_loot": _parse_string_int_dict(last_seed_bag),
		"pending_revive_coins": revive_refund_coins,
		"collection_journal_pending": collection_journal_pending.duplicate(),
		"journal_t3_claimed": journal_t3_claimed.duplicate(),
		"basket_seen": basket_seen.duplicate(),
		"save_lost_notice": save_lost_notice,
	}
	data.merge(cosmetics.to_save_dict())
	data.merge(boosters.to_save_dict())
	data.merge(companions.to_save_dict())
	data.merge(tutorial.to_save_dict())
	data.merge(seed_bag_domain.to_save_dict())
	data.merge(crystal_stash_domain.to_save_dict())
	data.merge(bloom_inbox_domain.to_save_dict())
	data.merge(field_harvest.to_save_dict())
	data.merge(meadow_trophies.to_save_dict())
	data.merge(arena_domain.to_save_dict())
	data.merge(daily_goals.to_save_dict())
	data.merge(seasons_domain.to_save_dict())
	data.merge(level_path_domain.to_save_dict())
	data.merge(flower_extra_domain.to_save_dict())
	data.merge(weekly_seed.to_save_dict())
	data.merge(season_ready.to_save_dict())
	data.merge(rewarded_spots.to_save_dict())
	data.merge(activity.to_save_dict())
	return JSON.stringify(data)


## Review N-47: dev skripta (`--script res://scripts/dev/…`) na pravom folderu savea se ugasi poslije
## prvog frejma sa izlazom 3. Nijedan pisač u user:// ne piše (RealSaveGuard.writes_blocked()); save
## se samo čita, kao kad se igra pokrene. Skripta se skine s glavne petlje: od nje je prošao samo
## _initialize (nijedna dev skripta tu ne piše), a ostatak bi u prvom frejmu sam pisao ili brisao —
## save_persistence_smoke briše player_save.json (provjera 2026-12-31, katalog #415). Izlaz 3 se
## ponovi i pri gašenju, da krug ne izgleda kao prošao.
func _refuse_dev_run_on_real_save() -> void:
	if not RealSaveGuard.writes_blocked():
		return
	var reason := RealSaveGuard.refusal()
	print("%s: %s" % [RealSaveGuard.REFUSED, reason])
	push_error(reason)
	get_tree().set_script(null)
	var refuse := func() -> void: get_tree().quit(RealSaveGuard.EXIT_CODE)
	get_tree().process_frame.connect(refuse, CONNECT_ONE_SHOT)
	tree_exiting.connect(refuse, CONNECT_ONE_SHOT)


## Piše tmp, sačuva prethodni fajl kao .bak, pa preimenuje tmp preko živog.
## Ako preimenovanje ne uspije, živi fajl se ne briše prije uspjeha.
func _write_save_atomic(text: String) -> bool:
	if RealSaveGuard.writes_blocked():
		return false
	var tmp := FileAccess.open(PLAYER_SAVE_TMP_PATH, FileAccess.WRITE)
	if tmp == null:
		push_error("GameState: could not write %s" % PLAYER_SAVE_TMP_PATH)
		return false
	tmp.store_string(text)
	tmp.close()
	var previous := ""
	if FileAccess.file_exists(PLAYER_SAVE_PATH):
		previous = FileAccess.get_file_as_string(PLAYER_SAVE_PATH)
	# Pokvaren živi fajl ne smije pregaziti dobar .bak.
	if not previous.is_empty() and JSON.parse_string(previous) is Dictionary:
		var bak := FileAccess.open(PLAYER_SAVE_BAK_PATH, FileAccess.WRITE)
		if bak == null:
			push_error("GameState: could not write %s" % PLAYER_SAVE_BAK_PATH)
			return false
		bak.store_string(previous)
		bak.close()
	# Build 21 (10f2): prvo rename PREKO postojećeg fajla. Na Androidu (POSIX rename) to je
	# atomično — živi fajl ne nestane ni na trenutak. Ranije: brisanje pa rename, a pad između
	# ta dva koraka (Android ugasi igru pri izlasku) ostavljao je samo .tmp i .bak.
	var renamed := DirAccess.rename_absolute(PLAYER_SAVE_TMP_PATH, PLAYER_SAVE_PATH)
	if renamed != OK and FileAccess.file_exists(PLAYER_SAVE_PATH):
		# Sistem gdje rename ne prepisuje postojeći fajl: stari put. Pad između dva koraka više
		# nije gubitak — load_player_save tada čita .tmp, pa .bak.
		var removed := DirAccess.remove_absolute(PLAYER_SAVE_PATH)
		if removed != OK:
			push_error("GameState: could not replace save (%s)" % removed)
			return false
		renamed = DirAccess.rename_absolute(PLAYER_SAVE_TMP_PATH, PLAYER_SAVE_PATH)
	if renamed != OK:
		push_error("GameState: rename %s failed (%s)" % [PLAYER_SAVE_TMP_PATH, renamed])
		if not previous.is_empty() and not FileAccess.file_exists(PLAYER_SAVE_PATH):
			var restore := FileAccess.open(PLAYER_SAVE_PATH, FileAccess.WRITE)
			if restore != null:
				restore.store_string(previous)
				restore.close()
		return false
	return true


## Sve sezone zajedno (P11-C: header broji samo aktivnu — get_garden_crystal_total).
func t3_flower_count() -> int:
	return crystal_stash_domain.total()


## Facade forwards to SeasonsDomain (Stage 4.8) — names/signatures kept
## identical to before extraction so external call sites (season_stage.gd
## alone makes 71 GameState.* calls) and the debug_*/Stage-7 functions below
## don't change.
func star3_type_ids_for_season(season_id: String) -> Array[String]:
	return seasons_domain.star3_type_ids_for_season(season_id)


func star3_type_id_for_season(season_id: String) -> String:
	return seasons_domain.star3_type_id_for_season(season_id)


func star3_flower_count_for_season(season_id: String) -> int:
	return seasons_domain.star3_flower_count_for_season(season_id)


func previous_free_id_for(season_id: String) -> String:
	return seasons_domain.previous_free_id_for(season_id)


func star3_flower_count_for_unlock(season_id: String) -> int:
	return seasons_domain.star3_flower_count_for_unlock(season_id)


func get_season_def(season_id: String) -> SeasonDef:
	return seasons_domain.get_def(season_id)


func is_season_unlocked_free(season_id: String) -> bool:
	return seasons_domain.is_unlocked_free(season_id)


func is_test_locked_season(season_id: String) -> bool:
	return seasons_domain.is_test_locked(season_id)


func is_season_playable(season_id: String) -> bool:
	return seasons_domain.is_playable(season_id)


func is_free_selectable(season_id: String) -> bool:
	return seasons_domain.is_free_selectable(season_id)


func can_unlock_free(season_id: String) -> bool:
	return seasons_domain.can_unlock_free(season_id)


func unlock_free(season_id: String) -> bool:
	return seasons_domain.unlock_free(season_id)


func set_active_season(season_id: String, sync_strip: bool = true) -> bool:
	return seasons_domain.set_active(season_id, sync_strip)


func grant_paid_season(season_id: String) -> bool:
	return seasons_domain.grant_paid(season_id)


func list_playable_season_ids() -> Array[String]:
	return seasons_domain.list_playable_ids()


func next_locked_free_id() -> String:
	return seasons_domain.next_locked_free_id()


func next_unowned_paid_id() -> String:
	return seasons_domain.next_unowned_paid_id()


func reset_seasons_to_s1() -> void:
	seasons_domain.reset_to_s1()


func clear_owned_paid_seasons() -> void:
	seasons_domain.clear_owned_paid()


func _normalize_season_progress() -> void:
	seasons_domain.normalize_progress()


func highest_unlocked_free_id() -> String:
	return seasons_domain.highest_unlocked_free_id()


func last_playable_for_home_select() -> String:
	return seasons_domain.last_playable_for_home_select()


func home_hero_center_id() -> String:
	return seasons_domain.home_hero_center_id()


func can_open_home_season_field() -> bool:
	return seasons_domain.can_open_home_season_field()


func open_home_season_field() -> bool:
	return seasons_domain.open_home_season_field()


func close_home_season_field() -> void:
	seasons_domain.close_home_season_field()
	level_path_open = false


# --- Level Path (design_handoff_level_path) ---

## 1…20 = kamen na kojem je Pip, 21 = put završen.
func season_level(season_id: String) -> int:
	return level_path_domain.level_of(season_id)


func season_level_reward_state(season_id: String, n: int) -> String:
	return level_path_domain.reward_state(season_id, n)


## Neuzeta nagrada puta (badge na Play u polju i na kartici sezone).
func has_level_reward_ready(season_id: String) -> bool:
	return level_path_domain.has_ready(season_id)


## Claim nagrade N: ★3 sezone u stash (+ Album) i coini. Vraća {flower, flowers, coins} ili {}.
## `doubled` = igrač je odgledao reklamu „×2 coins" (build 24, J2): coini sanduka još jednom (izvor
## "ad"), cvijeće isto. Samo kad je prekidač uključen; claim je jednom, pa i ×2 jednom po sanduku.
func claim_level_reward(season_id: String, n: int, doubled: bool = false) -> Dictionary:
	var got := level_path_domain.claim(season_id, n)
	if got.is_empty():
		return got
	if doubled and rewarded_spots.chest_double_for(n):
		var extra := int(got.get("coins", 0))
		_add_coins(extra, "ad")
		got["coins"] = extra * 2
		got["doubled"] = true
	save_player_save()
	return got


# --- Build 24 (J2): nova rewarded mjesta --------------------------------------------

## Red „Free coins" u Shopu: prekidač uključen i vodič završen (reklama nikad prije kraja vodiča).
func free_coins_shown() -> bool:
	return rewarded_spots.free_coins_on and tutorial_complete


func free_coins_left() -> int:
	return rewarded_spots.free_coins_left(game_day())


func free_coins_amount() -> int:
	return rewarded_spots.free_coins_amount


func free_coins_daily() -> int:
	return rewarded_spots.free_coins_daily


## Poziva se samo na AdManager.rewarded_completed("free_coins"): coini u novčanik (izvor "ad"),
## dnevni brojač, save. 0 = isključeno ili danas iskorišteno — ništa se ne daje.
func grant_free_coins() -> int:
	if not free_coins_shown():
		return 0
	var amount := rewarded_spots.take_free_coins(game_day())
	if amount <= 0:
		return 0
	_add_coins(amount, "ad")
	save_player_save()
	return amount


## „×2 coins" na popupu sanduka Level Patha (n = level sanduka; -1 = bilo koji sanduk).
func chest_double_shown(n: int = -1) -> bool:
	if not rewarded_spots.chest_double_on or not tutorial_complete:
		return false
	return n < 0 or rewarded_spots.chest_double_for(n)


## Ponuda reklame je na ekranu (red spreman u Shopu, ×2 na sanduku) — Analytics broji `o_<mjesto>`.
func note_ad_offer(placement: String) -> void:
	analytics_note.emit("ad_offer", {"p": placement})


func take_level_path_hop(season_id: String) -> Dictionary:
	if level_path_hop.is_empty() or str(level_path_hop.get("season", "")) != season_id:
		return {}
	var hop := level_path_hop
	level_path_hop = {}
	return hop


func set_home_band(band: String) -> void:
	seasons_domain.set_home_band(band)


func set_paid_strip_focus(season_id: String) -> bool:
	return seasons_domain.set_paid_strip_focus(season_id)


func set_free_strip_focus(season_id: String) -> bool:
	return seasons_domain.set_free_strip_focus(season_id)


func strip_center_id() -> String:
	return seasons_domain.strip_center_id()


func strip_left_id() -> String:
	return seasons_domain.strip_left_id()


func strip_right_id() -> String:
	return seasons_domain.strip_right_id()


func is_strip_right_locked() -> bool:
	return seasons_domain.is_strip_right_locked()


func cycle_free_strip(dir: int) -> bool:
	return seasons_domain.cycle_free_strip(dir)


func paid_center_id() -> String:
	return seasons_domain.paid_center_id()


func paid_left_id() -> String:
	return seasons_domain.paid_left_id()


func paid_right_id() -> String:
	return seasons_domain.paid_right_id()


func cycle_paid_strip(dir: int) -> bool:
	return seasons_domain.cycle_paid_strip(dir)


## Facade forwards to GameStateDebug (Stage 7) — names/signatures kept
## identical, since apply_debug_leftover_test_bag()/
## _try_apply_debug_leftover_test_bag() are called from live production
## code (merge_arena_controller.gd) and by name via gs.call(...) from
## several dev smoke scripts, not just other debug tooling.
func debug_unlock_all_seasons() -> void:
	debug.unlock_all_seasons()


func debug_grant_unlock_test_funds() -> void:
	debug.grant_unlock_test_funds()


func debug_playtest_two_free() -> void:
	debug.playtest_two_free()


func debug_relock_playtest_free() -> void:
	debug.relock_playtest_free()


func debug_fixture_s1_star3_playtest() -> void:
	debug.fixture_s1_star3_playtest()


func _apply_save_dict(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version < 1:
		return false
	tutorial.apply_from_save(data)
	wallet_coins = maxi(0, int(data.get("wallet_coins", 0)))
	# Dijamanti su izbačeni (2026-10-09): stari save još nosi "wallet_diamonds" — ignoriše se,
	# a sljedeće snimanje ga ne piše.
	seed_bag_domain.apply_from_save(data)
	magnet_level = clampi(int(data.get("magnet_level", 0)), 0, MAGNET_MAX_LEVEL)
	multiplier_level = clampi(int(data.get("multiplier_level", 0)), 0, MULTIPLIER_MAX_LEVEL)
	loadout_type_id = str(data.get("loadout_type_id", ""))
	discovered_blooms = _parse_string_bool_dict(data.get("discovered_blooms", {}))
	garden_beds = _deserialize_beds(data.get("garden_beds", []), CAMP_BED_COUNT)
	greenhouse_beds = _deserialize_beds(data.get("greenhouse_beds", []), GREENHOUSE_SLOT_COUNT)
	crystal_stash_domain.apply_from_save(data)
	cosmetics.apply_from_save(data)
	boosters.apply_from_save(data)
	ads_removed = bool(data.get("ads_removed", false))
	starter_pack_owned = bool(data.get("starter_pack_owned", false))
	granted_purchase_tokens = _parse_string_array(data.get("granted_purchase_tokens", []))
	first_launch_unix = maxi(0, int(data.get("first_launch_unix", 0)))
	endless_runs_completed = maxi(0, int(data.get("endless_runs_completed", 0)))
	endless_brisk_seasons = {}
	var brisk_raw: Variant = data.get("endless_brisk_seasons", {})
	if brisk_raw is Dictionary:
		for k in brisk_raw:
			if k is String and brisk_raw[k] is bool and brisk_raw[k]:
				endless_brisk_seasons[k] = true
	seed_unlock_index = clampi(int(data.get("seed_unlock_index", 0)), 0, SeedUnlockConfig.chain_size() - 1)
	lifetime_seeds_collected = _parse_string_int_dict(data.get("lifetime_seeds_collected", {}))
	save_migrations.drop_retired_seed_keys()
	collection_kept_tiers = _parse_string_int_dict(data.get("collection_kept_tiers", {}))
	if not data.has("star3_grown"):
		crystal_stash_domain.seed_grown_from_history(collection_kept_tiers, MAX_MERGE_TIER)
	last_daily_chest_day = str(data.get("last_daily_chest_day", ""))
	daily_gift.apply_from_save(data, last_daily_chest_day)
	last_seed_bag = _parse_string_int_dict(data.get("pending_loot", {}))
	for retired in RETIRED_SEED_TYPE_IDS:
		last_seed_bag.erase(retired)
	last_loot = sum_seed_bag(last_seed_bag)
	revive_refund_coins = maxi(0, int(data.get("pending_revive_coins", 0)))
	arena_domain.apply_from_save(data)
	daily_goals.apply_from_save(data)
	companions.apply_from_save(data)
	collection_journal_pending = _parse_string_int_dict(data.get("collection_journal_pending", {}))
	journal_t3_claimed = _parse_string_bool_dict(data.get("journal_t3_claimed", {}))
	basket_seen = _parse_string_bool_dict(data.get("basket_seen", {}))
	save_lost_notice = bool(data.get("save_lost_notice", false))
	bloom_inbox_domain.apply_from_save(data)
	field_harvest.apply_from_save(data)
	meadow_trophies.apply_from_save(data)
	seasons_domain.apply_from_save(data)
	level_path_domain.apply_from_save(data)
	flower_extra_domain.apply_from_save(data)
	weekly_seed.apply_from_save(data)
	season_ready.apply_from_save(data)
	rewarded_spots.apply_from_save(data)
	activity.apply_from_save(data)
	# N-23: save bez ključa (prije popravke) — najkasniji dan koji je neka dnevna nagrada već vidjela.
	max_seen_day = _latest_day([
		data.get("max_seen_day", ""), last_daily_chest_day, daily_gift.last_claim_day, daily_gift.pip_day,
		daily_gift.last_seen_day, daily_goals.day, arena_domain.combo_coin_day, arena_domain.daily_day,
		arena_domain.daily_claimed_day, rewarded_spots.free_day,
	])
	_load_day_clock(data)
	_normalize_season_progress()
	if data.has("season_upgrades"):
		season_upgrades = _parse_season_upgrades(data.get("season_upgrades", {}))
		apply_active_upgrade_levels()
	else:
		stash_upgrade_levels(active_season_id)
	if int(data.get("version", 0)) < SAVE_VERSION:
		save_migrations.migrate_legacy_beds_to_inbox()
	_clear_legacy_beds()
	_refresh_seed_unlock_from_lifetime()
	if not is_seed_type_unlocked(loadout_type_id):
		loadout_type_id = ""
	_ensure_first_launch()
	# Samo u memoriji — upiše se sa sljedećim snimanjem (učitavanje ne prepisuje fajl).
	_repair_album_from_stash()
	_repair_album_from_lifetime()
	if boosters.migrate_legacy_inventory():
		save_player_save()
	# Trail v2: izbačeni ukrasi → povrat coina jednom; coini i brisanje stvari u istom snimanju (T6).
	if cosmetics.retire_removed():
		save_player_save()
	return true


func _ensure_first_launch() -> void:
	if first_launch_unix <= 0:
		first_launch_unix = int(Time.get_unix_time_from_system())


## Starter Pack: preostale sekunde ponude (0 = istekla). Kupljen pack se ne gleda ovdje.
func starter_pack_seconds_left() -> int:
	_ensure_first_launch()
	var end := first_launch_unix + MonetizationConfig.STARTER_PACK_DAYS * 86400
	return maxi(0, end - int(Time.get_unix_time_from_system()))


func is_starter_pack_expired() -> bool:
	return not starter_pack_owned and starter_pack_seconds_left() <= 0


func _serialize_beds(beds: Array) -> Array:
	var out: Array = []
	for bed in beds:
		if bed == null:
			out.append(null)
		else:
			out.append({
				"type_id": str(bed.get("type_id", "")),
				"tier": int(bed.get("tier", 0)),
			})
	return out


func _deserialize_beds(data: Variant, expected: int) -> Array:
	var beds: Array = []
	var src: Array = data if data is Array else []
	for i in expected:
		if i < src.size() and src[i] is Dictionary:
			var d: Dictionary = src[i]
			var type_id := str(d.get("type_id", ""))
			var tier := int(d.get("tier", 0))
			if type_id.is_empty() or tier <= 0:
				beds.append(null)
			else:
				beds.append({"type_id": type_id, "tier": tier})
		else:
			beds.append(null)
	return beds


func _parse_string_int_dict(data: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not data is Dictionary:
		return out
	for key in data:
		var count := int(data[key])
		if count > 0:
			out[str(key)] = count
	return out


func _parse_string_bool_dict(data: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not data is Dictionary:
		return out
	for key in data:
		if bool(data[key]):
			out[str(key)] = true
	return out


func _parse_string_array(data: Variant) -> Array[String]:
	var out: Array[String] = []
	if not data is Array:
		return out
	for item in data:
		var token := str(item)
		if token.is_empty() or out.has(token):
			continue
		out.append(token)
	return out


func apply_debug_leftover_test_bag() -> bool:
	return debug.apply_leftover_test_bag()


func _try_apply_debug_leftover_test_bag(dev_enabled: bool) -> bool:
	return debug.try_apply_leftover_test_bag(dev_enabled)


## Dev/playtest — min. count po otključanom tipu (ignorira soft cap u torbi).
func ensure_dev_unlocked_seeds(count_per_type: int = 10) -> void:
	debug.ensure_dev_unlocked_seeds(count_per_type)


## Facade forwards to Tutorial (Stage 4.2) — names/signatures unchanged.
func mark_tutorial_complete() -> void:
	tutorial.mark_complete()


func reset_garden_beds() -> void:
	garden_beds.clear()
	for _i in CAMP_BED_COUNT:
		garden_beds.append(null)


func reset_greenhouse_beds() -> void:
	greenhouse_beds.clear()
	for _i in GREENHOUSE_SLOT_COUNT:
		greenhouse_beds.append(null)


## Portrait phones taller than 16:9 fill the screen (expand). 16:9 and wider
## windows keep the design viewport, including headless layout tests.
func _apply_tall_screen() -> void:
	var window := get_window()
	if window == null:
		return
	var design := Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1080)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 1920))
	)
	var aspect := Window.CONTENT_SCALE_ASPECT_EXPAND if SafeAreaHelper.wants_expand(window.size, design) else Window.CONTENT_SCALE_ASPECT_KEEP
	if window.content_scale_aspect != aspect:
		window.content_scale_aspect = aspect


func go_to_scene(path: String) -> void:
	flush_save_soon()
	SceneRouter.change_to(path)


func go_to_meta_hub(page: int = MetaHubPages.MAIN) -> void:
	meta_hub_pending_page = clampi(page, 0, MetaHubPages.PAGE_COUNT - 1)
	go_to_scene(SCENE_META_HUB)


func go_to_meta_page(page: int) -> void:
	page = clampi(page, 0, MetaHubPages.PAGE_COUNT - 1)
	if meta_hub_active:
		var tree := Engine.get_main_loop() as SceneTree
		if tree:
			for hub in tree.get_nodes_in_group("meta_hub"):
				if hub.has_method("go_to_page"):
					hub.go_to_page(page)
					return
	meta_hub_pending_page = page
	go_to_scene(SCENE_META_HUB)


func go_to_meta_home() -> void:
	go_to_meta_page(MetaHubPages.MAIN)


func set_meta_hub_embedded(page_root: Control, embedded: bool) -> void:
	if page_root == null:
		return
	page_root.set_meta("meta_hub_embedded", embedded)


func is_meta_hub_embedded(node: Node) -> bool:
	if node == null:
		return false
	var current: Node = node
	while current:
		if current is Control and bool(current.get_meta("meta_hub_embedded", false)):
			return true
		current = current.get_parent()
	return meta_hub_active


func mark_arena_pest_tutorial_shown() -> void:
	tutorial.mark_arena_pest_shown()


func should_show_arena_pest_tutorial() -> bool:
	return tutorial.should_show_arena_pest()


func go_to_camp() -> void:
	deposit_loot_to_camp()
	if should_offer_merge_arena():
		go_to_merge_arena()
	else:
		go_to_camp_hub()


func go_to_camp_hub() -> void:
	go_to_meta_page(MetaHubPages.CAMP)


func go_to_merge_arena() -> void:
	go_to_meta_page(MetaHubPages.ARENA)


func go_to_collection_journal() -> void:
	go_to_meta_page(MetaHubPages.COLLECTION)


## „To Camp" vodi u Arenu samo kad ima dovoljno za spajanje (vrata, 50 sjemenki — arena_gate_min();
## prije prvog spoja 8);
## inače u Camp. Ranije je bilo dovoljno 1 sjeme pa je igrač stizao pred zatvorena vrata.
func should_offer_merge_arena() -> bool:
	return arena_gate_open()


func should_prompt_merge_tutorial() -> bool:
	return tutorial.should_prompt_merge()


## FIX-TEL-6e: lekcije vodiča (GuideOverlay) — svaka jednom.
func guide_should_show(id: String) -> bool:
	return tutorial.guide_should(id)


func guide_mark_seen(id: String) -> void:
	tutorial.guide_mark(id)


func get_loadout_type() -> String:
	return loadout_type_id


func format_loadout_label() -> String:
	if loadout_type_id.is_empty():
		return "Basket: empty (tap to equip)"
	var name: String = get_seed_display_name(loadout_type_id)
	# FIX-TEL-8d: raritet bez zvjezdica (debug tekst).
	return "Basket: %s (%s)  (+%.0f%% drop)" % [name, UiPalette.rarity_name(get_seed_rarity(loadout_type_id)), LOADOUT_SEED_BONUS * 100.0]


## Set run spawn bias. Unlocked; Home basket may include ★3 (theme spawn bias, Fair F2P).
func set_loadout(type_id: String) -> bool:
	if type_id.is_empty():
		return false
	if not is_seed_type_unlocked(type_id):
		return false
	loadout_type_id = type_id
	save_player_save()
	return true


func set_loadout_from_bag(type_id: String) -> bool:
	return set_loadout(type_id)


func clear_loadout() -> void:
	loadout_type_id = ""
	save_player_save()


## Sjeme koje Basket picker nudi na polju `season_id`: vrste sezone koje si skupio i otključao.
func get_basket_candidates(season_id: String) -> Array[String]:
	var out: Array[String] = []
	for type_id in SeedCatalog.types_for_season(season_id):
		if int(lifetime_seeds_collected.get(type_id, 0)) < 1:
			continue
		if not is_seed_type_unlocked(type_id):
			continue
		out.append(type_id)
	return out


## Build 22 P7 (izmjena 11): u korpi je sjeme, a picker nudi vrjednije (veći raritet) koje igrač
## u Basketu još nije vidio. Prazna korpa nema tačku (ima svoj prsten pažnje).
func has_better_basket_seed(season_id: String) -> bool:
	var current := get_loadout_type()
	if current.is_empty() or not loadout_enabled():
		return false
	var rarity := get_seed_rarity(current)
	for type_id in get_basket_candidates(season_id):
		if get_seed_rarity(type_id) > rarity and not bool(basket_seen.get(type_id, false)):
			return true
	return false


## Otvoren Basket picker: sve ponuđene vrste su viđene (tačka se gasi do novog vrjednijeg sjemena).
func mark_basket_seen(season_id: String) -> void:
	var changed := false
	for type_id in get_basket_candidates(season_id):
		if not bool(basket_seen.get(type_id, false)):
			basket_seen[type_id] = true
			changed = true
	if changed:
		save_player_save()


func get_unlocked_loadout_types() -> Array[String]:
	var out: Array[String] = []
	for type_id in get_unlocked_run_spawn_types():
		if is_mythic_seed(type_id):
			continue
		out.append(type_id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var na: String = get_seed_display_name(a)
		var nb: String = get_seed_display_name(b)
		return na < nb
	)
	return out


func get_unlocked_loadout_types_for_season(season_id: String) -> Array[String]:
	var out: Array[String] = []
	for type_id in SeedCatalog.types_for_season(season_id):
		if is_seed_type_unlocked(type_id):
			out.append(type_id)
	return out


func toggle_loadout_from_bag() -> String:
	return cycle_loadout_from_bag()


func cycle_loadout_from_bag() -> String:
	if not loadout_enabled():
		return "Basket unlocks after your first merge."
	var types := get_sorted_bag_types(false)
	if types.is_empty():
		clear_loadout()
		save_player_save()
		return "No garden seeds — run first!"
	var next_index := 0
	if not loadout_type_id.is_empty():
		var idx := types.find(loadout_type_id)
		if idx >= 0:
			next_index = (idx + 1) % types.size()
	var next_type: String = types[next_index]
	if set_loadout_from_bag(next_type):
		var name: String = get_seed_display_name(next_type)
		save_player_save()
		return "Basket: %s — more in next run (tap to change)" % name
	return "Could not set basket."


func get_sorted_bag_types(for_greenhouse: bool = false) -> Array[String]:
	var out: Array[String] = []
	for type_id in seed_bag:
		var count := int(seed_bag[type_id])
		if count <= 0 or not in_active_season(str(type_id)):
			continue
		if is_mythic_seed(str(type_id)) == for_greenhouse:
			out.append(str(type_id))
	out.sort_custom(func(a: String, b: String) -> bool:
		var na: String = get_seed_display_name(a)
		var nb: String = get_seed_display_name(b)
		return na < nb
	)
	return out


func ensure_loot_in_camp_bag() -> void:
	if sum_seed_bag(last_seed_bag) > 0:
		deposit_loot_to_camp()


func get_seed_display_name(type_id: String) -> String:
	var named := SeedCatalog.display_name(type_id)
	if not named.is_empty():
		return named
	return str(SEED_DISPLAY_NAMES.get(type_id, type_id.capitalize()))


func get_seed_rarity(type_id: String) -> int:
	return SeedCatalog.rarity(type_id)


func is_seed_type_unlocked(type_id: String) -> bool:
	if type_id.is_empty():
		return false
	var idx := SeedUnlockConfig.get_index(type_id)
	if idx >= 0:
		return idx <= seed_unlock_index
	var season_id := SeedCatalog.season_id_for(type_id)
	if season_id.is_empty():
		return false
	return is_season_playable(season_id)


func get_lifetime_seeds_collected(type_id: String) -> int:
	return maxi(0, int(lifetime_seeds_collected.get(type_id, 0)))


func record_seed_pickup_lifetime(type_id: String, count: int = 1) -> void:
	if type_id.is_empty() or count <= 0:
		return
	lifetime_seeds_collected[type_id] = get_lifetime_seeds_collected(type_id) + count
	# Journal: sjeme pokupljeno u runu je ★T1 te vrste — upisuje se odmah, s oznakom NEW
	# (FIX-TEL-3 2026-11-12: prva sjemena nove sezone se nisu vidjela u Journalu dok se ne
	# spoje u Areni). T2 i T3 se i dalje otključavaju spajanjem (record_merge_tier_in_album).
	if not bool(discovered_blooms.get(type_id, false)):
		discovered_blooms[type_id] = true
		_mark_collection_journal_new(type_id, 1)
	_refresh_seed_unlock_from_lifetime()


## Arena: prvo spajanje u T2 (ili T3) te vrste upisuje taj tier u Journal.
func record_merge_tier_in_album(type_id: String, tier: int) -> void:
	if type_id.is_empty() or tier < 2:
		return
	discovered_blooms[type_id] = true
	if tier > int(collection_kept_tiers.get(type_id, 0)):
		collection_kept_tiers[type_id] = mini(tier, MAX_MERGE_TIER)
		_mark_collection_journal_new(type_id, tier)


## Stari saveovi: vrsta čije je sjeme već pokupljeno u runu dobija ★T1 u Journalu (bez NEW).
func _repair_album_from_lifetime() -> bool:
	var fixed := false
	for type_id in lifetime_seeds_collected:
		if int(lifetime_seeds_collected[type_id]) > 0 and not bool(discovered_blooms.get(type_id, false)):
			discovered_blooms[str(type_id)] = true
			fixed = true
	return fixed


func _refresh_seed_unlock_from_lifetime() -> void:
	var advanced := true
	while advanced:
		advanced = false
		if seed_unlock_index >= SeedUnlockConfig.chain_size() - 1:
			break
		var current_type := SeedUnlockConfig.get_type_at_index(seed_unlock_index)
		var need := SeedUnlockConfig.lifetime_required_to_unlock_next(seed_unlock_index)
		if get_lifetime_seeds_collected(current_type) >= need:
			seed_unlock_index += 1
			advanced = true


func get_unlocked_run_spawn_types() -> Array[String]:
	var out: Array[String] = []
	for i in seed_unlock_index + 1:
		var type_id := SeedUnlockConfig.get_type_at_index(i)
		if not type_id.is_empty():
			out.append(type_id)
	return out


func get_active_season_spawn_types() -> Array[String]:
	var out: Array[String] = []
	var def: SeasonDef = get_season_def(active_season_id)
	var source: Array[String] = []
	if def != null:
		source = def.seed_type_ids
	else:
		source = get_unlocked_run_spawn_types()
	for type_id in source:
		if is_seed_type_unlocked(type_id):
			out.append(type_id)
	if out.is_empty():
		out.append(SEED_TYPE_CLOVER)
	return out


func is_loadout_in_active_season_pool() -> bool:
	var loadout := get_loadout_type()
	if loadout.is_empty():
		return false
	return get_active_season_spawn_types().has(loadout)


## Tip sjemena iz poola aktivne sezone, TEŽINSKI po rijetkosti (RunBalance): rijetkost 1 = 1,
## 2 / 3 = težine levela ili Endless stepenice. Korpa (FIX-TEL-9g): težina izabrane vrste
## × (1 + LOADOUT_SEED_BONUS), uz loadout_seed_chance — zajedno ta vrsta pada tačno 20 % češće,
## ostale isto kao bez korpe (samo ako je vrsta u poolu sezone).
## Build 24 · E3: u runu (`use_basket`) sjemenka sedmice nosi težinu × WEEKLY_SEED_MULT (s korpom
## ×1,8); van runa (Loot Burst) ne.
func pick_run_seed_type(rare2_mult: float, rare3_mult: float, use_basket: bool = true) -> String:
	var pool := get_active_season_spawn_types()
	if pool.is_empty():
		return SEED_TYPE_CLOVER
	var rarities := _seed_rarities(pool)
	var boost := loadout_boost_type() if use_basket else ""
	var week := weekly_run_mults() if use_basket else {}
	return RunBalance.pick_weighted(pool, rarities, rare2_mult, rare3_mult, randf(), boost, 1.0 + LOADOUT_SEED_BONUS, week)


## Build 24 · E3: {vrsta: ×1,5} za sjemenku sedmice aktivne sezone (prazno kad je nema).
func weekly_run_mults() -> Dictionary:
	var week_type := weekly_seed.seed_for_season(active_season_id) if weekly_seed != null else ""
	if week_type.is_empty():
		return {}
	return {week_type: WeeklySeedDomain.WEEKLY_SEED_MULT}


## Build 24 · E3: sjemenka sedmice sezone ("" kad je nema).
func weekly_seed_for(season_id: String) -> String:
	return weekly_seed.seed_for_season(season_id) if weekly_seed != null else ""


func is_weekly_seed(type_id: String) -> bool:
	return weekly_seed != null and weekly_seed.is_week_seed(type_id)


func weekly_bloom_done() -> bool:
	return weekly_seed != null and weekly_seed.bloomed_this_week()


## Prvi T3 sjemenke sedmice u Areni ove sedmice → +150 C (vraća iznos, 0 = ništa).
func try_weekly_bloom(type_id: String) -> int:
	var coins := weekly_seed.try_bloom(type_id) if weekly_seed != null else 0
	# Integracija build 24: analitika `weekly_bloom` odmah uz dodjelu (i bez Arene na ekranu).
	if coins > 0:
		note_analytics("weekly_bloom", {"s": SeedCatalog.season_id_for(type_id)})
	return coins


## Build 24 (B1): sjeme zlatnog grma — vrsta najveće rijetkosti u poolu sezone (pool = samo
## otključane, pa ★3 samo kad je otključan); `roll` bira među jednakima. Korpa ne utiče.
func golden_bush_seed_type(roll: float) -> String:
	var pool := get_active_season_spawn_types()
	var pick := RunBalance.rarest_type(pool, _seed_rarities(pool), roll)
	return SEED_TYPE_CLOVER if pick.is_empty() else pick


## Vrsta iz korpe ako djeluje u ovom runu (u poolu aktivne sezone), inače "".
func loadout_boost_type() -> String:
	return get_loadout_type() if is_loadout_in_active_season_pool() else ""


## FIX-TEL-9g · šansa da nagrada (pickup na stazi ili grm) bude sjeme, s korpom: raste tačno
## onoliko koliko izabrana vrsta dobija (RunBalance.basket_seed_chance); bez korpe = `base_chance`.
func loadout_seed_chance(base_chance: float, rare2_mult: float, rare3_mult: float) -> float:
	var boost := loadout_boost_type()
	if boost.is_empty():
		return base_chance
	var pool := get_active_season_spawn_types()
	var share := RunBalance.type_share(pool, _seed_rarities(pool), boost, rare2_mult, rare3_mult)
	return RunBalance.basket_seed_chance(base_chance, share, LOADOUT_SEED_BONUS)


func _seed_rarities(pool: Array[String]) -> Array[int]:
	var rarities: Array[int] = []
	for type_id in pool:
		rarities.append(get_seed_rarity(type_id))
	return rarities


## Van runa (Loot Burst bez cilja): težine levela 1, bez korpe (korpa djeluje samo u runu).
func pick_random_run_seed_type() -> String:
	return pick_run_seed_type(RunBalance.BASE_RARE2, RunBalance.BASE_RARE3, false)


func has_pending_seed_unlock() -> bool:
	return seed_unlock_index < SeedUnlockConfig.chain_size() - 1


func get_next_seed_unlock_preview() -> Dictionary:
	if not has_pending_seed_unlock():
		return {}
	var next_index := seed_unlock_index + 1
	var prev_type := SeedUnlockConfig.get_type_at_index(seed_unlock_index)
	var next_type := SeedUnlockConfig.get_type_at_index(next_index)
	var need := SeedUnlockConfig.lifetime_required_to_unlock_next(seed_unlock_index)
	var have := get_lifetime_seeds_collected(prev_type)
	return {
		"prev_type": prev_type,
		"next_type": next_type,
		"lifetime_have": have,
		"lifetime_need": need,
		"coin_cost": SeedUnlockConfig.coin_cost_to_unlock_index(next_index),
	}


func format_seed_almanac_progress() -> String:
	if not has_pending_seed_unlock():
		return "Seed Almanac: all meadow seeds unlocked!"
	var preview := get_next_seed_unlock_preview()
	var prev_name: String = get_seed_display_name(str(preview.get("prev_type", "")))
	var next_name: String = get_seed_display_name(str(preview.get("next_type", "")))
	return "Unlock %s: collect %d/%d %s in runs (lifetime)." % [
		next_name,
		int(preview.get("lifetime_have", 0)),
		int(preview.get("lifetime_need", 0)),
		prev_name,
	]


func get_seed_almanac_tier(type_id: String) -> int:
	if not is_seed_type_unlocked(type_id):
		return 0
	var kept := int(collection_kept_tiers.get(type_id, 0))
	var life := get_lifetime_seeds_collected(type_id)
	if kept >= 3 or life >= SeedUnlockConfig.ALMANAC_TIER3_LIFETIME:
		return 3
	if kept >= 2 or life >= SeedUnlockConfig.ALMANAC_TIER2_LIFETIME:
		return 2
	return 1


func get_seed_almanac_tier_progress(type_id: String) -> Dictionary:
	var tier := get_seed_almanac_tier(type_id)
	if tier <= 0:
		return {}
	var life := get_lifetime_seeds_collected(type_id)
	if tier >= 3:
		return {"complete": true, "have": life, "need": life, "next_tier": 0}
	if tier == 1:
		return {
			"have": life,
			"need": SeedUnlockConfig.ALMANAC_TIER2_LIFETIME,
			"next_tier": 2,
			"caption": "Seeds collected toward Tier 2 bloom",
		}
	return {
		"have": life,
		"need": SeedUnlockConfig.ALMANAC_TIER3_LIFETIME,
		"next_tier": 3,
		"caption": "Seeds collected toward Tier 3 crystal",
	}


func get_almanac_top_progress() -> Dictionary:
	if has_pending_seed_unlock():
		var preview := get_next_seed_unlock_preview()
		var next_name: String = get_seed_display_name(str(preview.get("next_type", "")))
		var prev_name: String = get_seed_display_name(str(preview.get("prev_type", "")))
		return {
			"title": "Unlock %s — Tier 1" % next_name,
			"have": int(preview.get("lifetime_have", 0)),
			"need": int(preview.get("lifetime_need", 1)),
			"caption": "Collect %s in runs (lifetime)" % prev_name,
			"show_coin": true,
			"coin_cost": int(preview.get("coin_cost", 0)),
			"complete": false,
		}
	for i in seed_unlock_index + 1:
		var type_id := SeedUnlockConfig.get_type_at_index(i)
		if type_id.is_empty():
			continue
		var prog := get_seed_almanac_tier_progress(type_id)
		if prog.is_empty() or bool(prog.get("complete", false)):
			continue
		var display_name: String = get_seed_display_name(type_id)
		return {
			"title": "%s → Tier %d" % [display_name, int(prog.get("next_tier", 2))],
			"have": int(prog.get("have", 0)),
			"need": int(prog.get("need", 1)),
			"caption": str(prog.get("caption", "")),
			"show_coin": false,
			"coin_cost": 0,
			"complete": false,
		}
	return {"complete": true, "title": "All seeds mastered!", "have": 1, "need": 1, "caption": ""}


func get_almanac_chain_ui_data() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for i in SeedUnlockConfig.chain_size():
		var type_id := SeedUnlockConfig.get_type_at_index(i)
		if type_id.is_empty():
			continue
		var display_name: String = get_seed_display_name(type_id)
		var stars := UiPalette.rarity_name(get_seed_rarity(type_id))
		var spawn_unlocked := is_seed_type_unlocked(type_id)
		var almanac_tier := get_seed_almanac_tier(type_id)
		var entry: Dictionary = {
			"type_id": type_id,
			"name": display_name,
			"stars": stars,
			"index": i,
			"spawn_unlocked": spawn_unlocked,
			"almanac_tier": almanac_tier,
		}
		if spawn_unlocked:
			entry["tier_progress"] = get_seed_almanac_tier_progress(type_id)
			entry["coin_cost"] = 0
			entry["can_coin_unlock"] = false
		else:
			var prev_type := SeedUnlockConfig.get_type_at_index(i - 1)
			var prev_name: String = get_seed_display_name(prev_type)
			entry["tier_progress"] = {
				"have": get_lifetime_seeds_collected(prev_type),
				"need": SeedUnlockConfig.lifetime_required_to_unlock_next(i - 1),
				"next_tier": 1,
				"caption": "Collect %s to unlock Tier 1 spawn" % prev_name,
				"prev_name": prev_name,
			}
			entry["coin_cost"] = SeedUnlockConfig.coin_cost_to_unlock_index(i)
			entry["can_coin_unlock"] = i == seed_unlock_index + 1
		rows.append(entry)
	return rows


func format_shop_resources_line() -> String:
	var seeds := sum_seed_bag_only()
	return "%d coins  ·  %d seeds in bag" % [wallet_coins, seeds]


## Economy indirection (plan-arhitektura-refaktor.md Stage 1). Every domain that
## grants/spends coins should go through these two instead of touching
## wallet_coins directly — keeps the coupling in one place ahead of the
## eventual Economy class extraction (Stage 3+).
## Build 23 (analitika v2): `source` / `sink` = odakle coini dolaze / gdje idu
## (AnalyticsEvents.COIN_SOURCES / COIN_SINKS; nepoznato = "other").
func _add_coins(amount: int, source: String = "other") -> void:
	if amount <= 0:
		return
	wallet_coins += amount
	_note_coins(amount, source)


func _try_spend_coins(amount: int, sink: String = "other") -> bool:
	if amount <= 0:
		return true
	if wallet_coins < amount:
		return false
	wallet_coins -= amount
	_note_coins(-amount, sink)
	return true


## Build 23: bilješka za Analytics (signal analytics_note). Bez slušaoca ne radi ništa.
func note_analytics(kind: String, data: Dictionary) -> void:
	analytics_note.emit(kind, data)


func _note_coins(delta: int, source: String) -> void:
	if delta != 0:
		analytics_note.emit("coins", {"n": delta, "src": source})


func try_coin_unlock_next_seed() -> String:
	if not has_pending_seed_unlock():
		return "All seeds already unlocked."
	var next_index := seed_unlock_index + 1
	var cost := SeedUnlockConfig.coin_cost_to_unlock_index(next_index)
	if not _try_spend_coins(cost, "seed"):
		return "Need %d coins (you have %d)." % [cost, wallet_coins]
	var next_type := SeedUnlockConfig.get_type_at_index(next_index)
	var next_name: String = get_seed_display_name(next_type)
	seed_unlock_index = next_index
	save_player_save()
	return "%s unlocked early — look for it in your next run!" % next_name


func is_mythic_seed(type_id: String) -> bool:
	return get_seed_rarity(type_id) >= MYTHIC_RARITY


func sum_seed_bag(bag: Dictionary) -> int:
	var total := 0
	for count in bag.values():
		total += int(count)
	return total


func format_seed_bag_label() -> String:
	return seed_bag_domain.format_label()


## P11-C: samo sjeme aktivne sezone (Camp Seeds, Trade, pregled vreće u Areni).
func get_seed_bag_entries() -> Array[Dictionary]:
	return _active_rows(seed_bag_domain.entries())


## P11-C: samo cvijeće aktivne sezone (Camp Flowers: višak, rezerva, Sell all).
func get_garden_crystal_entries() -> Array[Dictionary]:
	return _active_rows(crystal_stash_domain.entries())


# --- P11-C: plijen po sezoni ---
## Build 22 (P11-C, želja vlasnika 2026-12-23): svaka sezona ima svoj plijen — Camp (Seeds,
## Flowers, Trade, Sell all, tačke), Arena (sipanje, vrata, brojač vreće), brojači sjemena i
## cvijeća u headeru i dnevni poklon vide samo sjeme / cvijeće AKTIVNE sezone (one čije je polje
## igrač otvorio na Homeu). Spremište ostaje jedno (vrsta → broj): svaka vrsta pripada tačno
## jednoj sezoni (SeedCatalog.season_id_for), pa stari saveovi ne trebaju migraciju — sve
## skupljeno se pojavi u sezoni kojoj pripada. Coini su zajednički. Otključavanje sljedeće
## sezone i dalje troši ★3 prethodne sezone (Home kartica čita cijelo spremište).
## Vrsta bez sezone (star / nepoznat tip) ide u prvu sezonu — da se nikad ne sakrije zauvijek.
func season_of_type(type_id: String) -> String:
	var sid := SeedCatalog.season_id_for(type_id)
	return sid if not sid.is_empty() else SeasonCatalog.DEFAULT_SEASON_ID


func in_active_season(type_id: String) -> bool:
	return season_of_type(type_id) == active_season_id


## Vreća sjemena aktivne sezone (kopija; vreća se i dalje mijenja kroz add / take).
func active_season_bag() -> Dictionary:
	return _active_only(seed_bag)


## Cvijeće (★3 stash) aktivne sezone (kopija).
func active_season_stash() -> Dictionary:
	return _active_only(garden_crystal_stash)


func _active_only(src: Dictionary) -> Dictionary:
	var out := {}
	for type_id in src:
		if in_active_season(str(type_id)):
			out[type_id] = src[type_id]
	return out


func _active_rows(rows: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in rows:
		if in_active_season(str(r.get("type_id", ""))):
			out.append(r)
	return out


## Koliko ★3 ovog tipa je ikad uzgojeno (ne pada prodajom ni otključavanjem) — Home polje.
func star3_grown_count(type_id: String) -> int:
	return crystal_stash_domain.grown_count(type_id)


func _compare_seed_bag_entry_asc(a: Dictionary, b: Dictionary) -> bool:
	var ra := int(a.get("rarity", 0))
	var rb := int(b.get("rarity", 0))
	if ra != rb:
		return ra < rb
	var na := str(a.get("display_name", ""))
	var nb := str(b.get("display_name", ""))
	return na.naturalnocasecmp_to(nb) < 0


func _compare_seed_bag_entry_display(a: Dictionary, b: Dictionary) -> bool:
	var ra := int(a.get("rarity", 0))
	var rb := int(b.get("rarity", 0))
	if ra != rb:
		return ra > rb
	var na := str(a.get("display_name", ""))
	var nb := str(b.get("display_name", ""))
	return na.naturalnocasecmp_to(nb) < 0


func format_collection_label() -> String:
	if collection_kept_tiers.is_empty() and discovered_blooms.is_empty():
		return "Collection: none yet"
	var parts: PackedStringArray = []
	for type_id in collection_kept_tiers:
		var tier := int(collection_kept_tiers[type_id])
		if tier <= 0:
			continue
		var name: String = get_seed_display_name(type_id)
		parts.append("%s T%d" % [name, tier])
	for type_id in discovered_blooms:
		if collection_kept_tiers.has(type_id):
			continue
		var name: String = get_seed_display_name(type_id)
		parts.append(name)
	if parts.is_empty():
		return "Collection: none yet"
	return "Collection: " + ", ".join(parts)


func _mark_collection_journal_new(type_id: String, tier: int) -> void:
	if type_id.is_empty():
		return
	var journal_tier := maxi(1, tier)
	var prev := int(collection_journal_pending.get(type_id, 0))
	collection_journal_pending[type_id] = maxi(prev, journal_tier)


func has_collection_journal_news() -> bool:
	return count_collection_journal_news() > 0


## Brojač Journala: nove stvari (NEW) + ★3 nagrade spremne za tap — vrsta se broji jednom.
func count_collection_journal_news() -> int:
	var n := collection_journal_pending.size()
	for type_id in collection_kept_tiers:
		if is_journal_t3_claimable(str(type_id)) and not collection_journal_pending.has(type_id):
			n += 1
	return n


## Build 22 (izmjena 16): ★3 cvijet čija nagrada u Journalu još nije pokupljena.
func is_journal_t3_claimable(type_id: String) -> bool:
	if type_id.is_empty() or bool(journal_t3_claimed.get(type_id, false)):
		return false
	if int(collection_kept_tiers.get(type_id, 0)) < MAX_MERGE_TIER:
		return false
	# Samo vrste koje Journal prikazuje (stari save može imati povučene ključeve).
	return not SeedCatalog.season_id_for(type_id).is_empty()


func journal_t3_reward(type_id: String) -> int:
	return int(JOURNAL_T3_COINS_BY_RARITY.get(clampi(get_seed_rarity(type_id), 1, 3), 30))


## Tap na ★3 sliku u Journalu: coini u novčanik, jednom po vrsti. Vraća iznos (0 = ništa).
func claim_journal_t3(type_id: String) -> int:
	if not is_journal_t3_claimable(type_id):
		return 0
	var coins := journal_t3_reward(type_id)
	journal_t3_claimed[type_id] = true
	_add_coins(coins, "journal")
	save_player_save()
	return coins


## Collect N (spec Journala § 7, U4): ★3 nagrade više vrsta odjednom, jednim saveom. Isto pravilo kao
## claim_journal_t3 (vrsta jednom, iznos po rijetkosti, novčići kroz _add_coins po cvijetu, kao N tapova).
## Vraća {type_id: coins} plaćenih vrsta (prazno = ništa, bez savea).
func claim_journal_t3_batch(type_ids: Array) -> Dictionary:
	var paid := {}
	for id in type_ids:
		var type_id := str(id)
		if paid.has(type_id) or not is_journal_t3_claimable(type_id):
			continue
		var coins := journal_t3_reward(type_id)
		journal_t3_claimed[type_id] = true
		_add_coins(coins, "journal")
		paid[type_id] = coins
	if not paid.is_empty():
		save_player_save()
	return paid


func mark_collection_journal_viewed() -> void:
	if collection_journal_pending.is_empty():
		return
	collection_journal_pending.clear()
	save_player_save()


func get_collection_journal_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var week_types: Dictionary = weekly_seed.week_seeds() if weekly_seed != null else {}
	for type_id in SeedCatalog.all_type_ids():
		if type_id.is_empty():
			continue
		var spawn_unlocked := is_seed_type_unlocked(type_id)
		var discovered := bool(discovered_blooms.get(type_id, false))
		var kept_tier := int(collection_kept_tiers.get(type_id, 0))
		var display_tier := kept_tier
		if display_tier <= 0 and discovered:
			display_tier = 1
		var in_chain := SeedUnlockConfig.get_index(type_id) >= 0
		var spotted := discovered or kept_tier >= 2
		if in_chain:
			spotted = spotted or spawn_unlocked
		var state := "locked"
		if kept_tier >= 3:
			state = "album_t3"
		elif kept_tier >= 2:
			state = "album_t2"
		elif spotted:
			state = "seen"
		out.append({
			"type_id": type_id,
			"display_name": "???" if state == "locked" else get_seed_display_name(type_id),
			"rarity": get_seed_rarity(type_id),
			"spawn_unlocked": spawn_unlocked,
			"discovered": discovered,
			"kept_tier": kept_tier,
			"display_tier": display_tier,
			"state": state,
			"is_new": collection_journal_pending.has(type_id),
			"new_tier": int(collection_journal_pending.get(type_id, 0)),
			"t3_claimable": is_journal_t3_claimable(type_id),
			"t3_reward": journal_t3_reward(type_id),
			"week_seed": week_types.has(type_id),
		})
	return out


func _halve_seed_bag(bag: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for type_id in bag:
		var n := int(bag[type_id])
		if n > 0:
			# ceil: 1 sjeme na failu ne nestane u 0 (round(0.5)==0 na desktopu).
			out[type_id] = int(ceil(n * 0.5))
	return out


## Loot Boost na sjeme: bonus se računa na UKUPAN broj i raspodijeli po tipovima (najveći
## ostatak), pa 5 različitih sjemenki × 1,25 = 6. Ranije se zaokruživalo po tipu — 1 × 1,25 = 1,
## pa run s mnogo tipova po jedno sjeme nije dobijao ništa (playtest 2026-10-16). Nijedan tip
## ne dobije manje nego što je skupljen.
func scale_loot_seeds(seeds_by_type: Dictionary, mult: float) -> Dictionary:
	var out: Dictionary = {}
	var rows: Array = []
	var total := 0
	var floor_sum := 0
	for type_id in seeds_by_type:
		var count := int(seeds_by_type[type_id])
		if count <= 0:
			continue
		var exact := float(count) * mult
		var base := maxi(count, int(floor(exact + 1e-9)))
		out[type_id] = base
		total += count
		floor_sum += base
		rows.append([exact - float(base), count, str(type_id)])
	var target := maxi(total, int(round(float(total) * mult)))
	# Najveći ostatak prvi; jednak ostatak → više skupljenih, pa ime (deterministički).
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if not is_equal_approx(float(a[0]), float(b[0])):
			return float(a[0]) > float(b[0])
		if int(a[1]) != int(b[1]):
			return int(a[1]) > int(b[1])
		return str(a[2]) < str(b[2])
	)
	var extra := target - floor_sum
	var i := 0
	while extra > 0 and not rows.is_empty():
		var tid: String = rows[i % rows.size()][2]
		out[tid] = int(out[tid]) + 1
		extra -= 1
		i += 1
	return out


func scale_loot_coins(raw_coins: int, mult: float) -> int:
	return maxi(raw_coins, int(round(float(raw_coins) * mult)))


## `quit` = igrač je izašao iz runa (Pauza → Quit): plijen kao pad, ali nije pad za niz padova
## (Second wind) ni za analitiku pada (build 24 pregled #5 — BAL-01 se odlučuje iz tih podataka).
func finish_run(seeds_by_type: Dictionary, raw_coins: int, failed: bool, elapsed: float, twins: int = 0, quit: bool = false) -> void:
	# FIX-TEL-9h: kraj poslije Revivea je kraj ISTOG runa — prvi pad ga je već prebrojao (polje,
	# statistika, Endless runovi). Bez ovoga je jedan revive pomjerao polje kao 2 runa.
	var already_counted := revive_used_this_run
	# N-24: nastavljeni run sad plaća sve (carry), pa coini skinuti za Revive više ne čekaju povrat.
	revive_refund_coins = 0
	var mult := get_loot_multiplier()
	var scaled_coins := scale_loot_coins(raw_coins, mult)
	var scaled_seeds := scale_loot_seeds(seeds_by_type, mult)
	last_raw_seed_total = sum_seed_bag(seeds_by_type)
	last_raw_coins = raw_coins
	last_failed = failed
	last_loot_multiplier = mult
	last_run_twins = maxi(0, twins)
	loot_doubled = false
	carry_raw_seed_bag = {}
	for type_id in seeds_by_type:
		if int(seeds_by_type[type_id]) > 0:
			carry_raw_seed_bag[type_id] = int(seeds_by_type[type_id])
	carry_raw_coins = raw_coins
	carry_twins = maxi(0, twins)
	carry_seed_bag = scaled_seeds.duplicate()
	carry_coins = scaled_coins
	carry_seeds = sum_seed_bag(scaled_seeds)
	carry_orbs = carry_seeds
	carry_elapsed = elapsed
	last_run_endless = run_is_endless
	last_endless_sec = elapsed if run_is_endless else 0.0
	last_endless_new_best = false
	last_endless_goals = []
	last_endless_goal_coins = 0
	# Revive nastavlja isti run: rekord „prije runa" ostaje onaj s prvog pada (tada je već upisano
	# vrijeme ovog runa), pa „New best!" / „Was" porede s pravim starim rekordom.
	if not (run_is_endless and revive_used_this_run):
		last_endless_prev_best = endless_best_sec(active_season_id) if run_is_endless else 0.0
	if failed and not keeps_full_loot_on_fail():
		last_seed_bag = _halve_seed_bag(scaled_seeds)
		# ceil: 1 coin na failu ne nestane u 0 (round(0.5)==0 na desktopu).
		last_run_coins = int(ceil(float(scaled_coins) * 0.5))
	else:
		last_seed_bag = scaled_seeds.duplicate()
		last_run_coins = scaled_coins
	last_loot = sum_seed_bag(last_seed_bag)
	_add_coins(last_run_coins, "run")
	# 10a: polje raste samo od pređenog levela ili 2+ min Endlessa — pad na prvoj prepreci
	# (pa Retry) ga više ne pomjera. Revive: broji se kad run PRVI PUT ispuni uslov.
	# #18: polje broji stvarno odigrano vrijeme (Brisk 2:00 → 3:30 = 90 s). Review N-12: isto i
	# dnevni zadaci i jednokratni Endless ciljevi — Brisk Quit poslije 1 s nije „2 min Endlessa".
	# Rekord, Pace i težina idu po satu (`elapsed`).
	var played := maxf(0.0, elapsed - run_start_clock())
	if not field_counted_this_run and run_counts_for_field(failed, played, run_is_endless):
		field_harvest.note_run()
		field_counted_this_run = true
	# Build 23 · G1: dnevni zadaci (prije tutorijala ih nema — prvi run se ne broji).
	if daily_goals_active():
		_daily_goals_note_run(seeds_by_type, raw_coins, failed, played)
	# Build 21 (10i): prvi run je pravi Level 1 — pomjera Level Path kao svaki drugi i završi tutorijal.
	var played_level := run_level
	# Analitika v2: pokušaj levela na kojem Pip stoji (ne ponavljanje pređenog) — prije advance().
	var frontier := not run_is_endless and level_path_domain.level_of(active_season_id) == played_level
	if frontier and not quit:
		_note_fail_streak(played_level, last_failed, already_counted)
	tutorial.advance_after_run()
	if run_is_endless:
		# Endless nema cilja: svaki kraj (pad ili izlazak) je završen run i kandidat za rekord.
		if not already_counted:
			endless_runs_completed += 1
		# B15: ciljevi do max(ovaj run, staro najduže) — rekord iz vremena prije ciljeva se nagradi ovdje.
		# N-12: po odigranom vremenu (Goal 5:00 u Brisku tek poslije 5:00 igre); prije record_endless.
		last_endless_goals = level_path_domain.reach_endless_goals_played(active_season_id, played)
		last_endless_goal_coins = LevelPathDomain.EndlessGoalsScript.coins_for(last_endless_goals)
		_add_coins(last_endless_goal_coins, "path")
		level_path_domain.record_endless(active_season_id, elapsed)
		last_endless_new_best = elapsed > last_endless_prev_best
	elif not last_failed:
		var step := level_path_domain.advance(active_season_id)
		if not step.is_empty():
			level_path_hop = {"season": active_season_id, "from": int(step[0]), "to": int(step[1])}
	_note_activity_run(played_level, not already_counted)
	note_analytics("run", {
		"level": played_level, "season": active_season_id, "failed": last_failed,
		"endless": run_is_endless, "counted": not already_counted, "frontier": frontier,
		"second_wind": frontier and run_second_wind_cut > 0.0,
		"golden": _golden_to_note(), "quit": quit,
	})
	save_player_save()


## Integracija build 24 (§ 8.1): zlatni grmovi za dnevni zbir analitike (`gb`) — samo novi od
## zadnjeg kraja ovog runa (Revive nastavlja isti run i isti brojač).
func _golden_to_note() -> int:
	var n := maxi(0, last_run_golden - golden_noted_this_run)
	golden_noted_this_run = maxi(golden_noted_this_run, last_run_golden)
	return n


## Build 24 · Second wind: prvi kraj pokušaja na kamenu na kojem Pip stoji. Pad (ne onaj poslije
## Revivea — prvi ga je već brojao) produži niz; kad niz stigne do nove stepenice (3 / 6 / 9 padova)
## → analitika `second_wind` (`on` = prekidač; broji se i kad je isključen). Prolaz briše niz.
func _note_fail_streak(level: int, failed: bool, after_revive: bool) -> void:
	if not failed:
		level_path_domain.clear_fail_streak(active_season_id)
		return
	if after_revive:
		return
	var fails := level_path_domain.note_fail(active_season_id, level)
	var step := RunLevelLibrary.second_wind_step(fails)
	if step > 0 and step > RunLevelLibrary.second_wind_step(fails - 1):
		note_analytics("second_wind", {
			"level": level, "fails": fails, "step": step,
			"on": RunLevelLibrary.second_wind_enabled, "gentle": RunLevelLibrary.gentle_curve_enabled,
		})


## Build 21 (10a): run vrijedi za Home polje ako je level pređen ili je Endless trajao
## FIELD_ENDLESS_MIN_SEC+ (Endless uvijek završi padom / izlaskom, pa se gleda samo vrijeme).
static func run_counts_for_field(failed: bool, elapsed: float, endless: bool) -> bool:
	if endless:
		return elapsed >= FIELD_ENDLESS_MIN_SEC
	return not failed


## Pad u Endlessu ne prepolovi plijen (ENDLESS_KEEPS_FULL_LOOT); pad u levelu da.
func keeps_full_loot_on_fail() -> bool:
	return run_is_endless and ENDLESS_KEEPS_FULL_LOOT


func is_endless_mode() -> bool:
	return run_is_endless


## Endless sezone je otvoren kad je level 15 te sezone pređen (LevelPathDomain).
func is_endless_unlocked(season_id: String) -> bool:
	return level_path_domain.is_endless_unlocked(season_id)


func endless_best_sec(season_id: String) -> float:
	return level_path_domain.endless_best_of(season_id)


## #18: izbor Calm / Brisk se nudi tek uz rekord sezone ≥ 4:00.
func is_endless_brisk_open(season_id: String) -> bool:
	return endless_best_sec(season_id) >= ENDLESS_BRISK_UNLOCK_SEC


## #18: zapamćeni izbor sezone — true samo ako je Brisk otvoren i zadnji put izabran.
func endless_brisk_chosen(season_id: String) -> bool:
	return is_endless_brisk_open(season_id) and bool(endless_brisk_seasons.get(season_id, false))


func set_endless_brisk_choice(season_id: String, brisk: bool) -> void:
	if brisk:
		endless_brisk_seasons[season_id] = true
	else:
		endless_brisk_seasons.erase(season_id)


## #18: sat na startu runa — 0 za level i Calm, 120 za Brisk.
func run_start_clock() -> float:
	return endless_start_sec if run_is_endless else 0.0


## Pređeno levela prema Endlessu (0…15) — prsten na zaključanom dugmetu.
func endless_progress(season_id: String) -> int:
	return level_path_domain.endless_progress(season_id)


## Trenutak otključavanja Endlessa na putu (skok 15 → 16): true jednom po sezoni (sačuva se).
func take_endless_unlock_moment(season_id: String) -> bool:
	var first := level_path_domain.take_endless_unlock_moment(season_id)
	if first:
		save_player_save()
	return first


## Config na startu runa. Endless mijenja stepenice sam (run_controller → get_endless_config_at).
## Build 24: blaža kriva dolazi iz get_level (prekidač u levels.json), Second wind iz ovog runa.
func get_active_run_level_config():
	if is_endless_mode():
		return RunLevelLibrary.get_endless_config_at(0.0)
	var cfg = RunLevelLibrary.get_level(run_level)
	if run_second_wind_step > 0:
		return RunLevelLibrary.with_second_wind(cfg, run_second_wind_step)
	return cfg


## Kampanjski run na kamenu na kojem Pip stoji (ne ponavljanje pređenog levela ni Endless).
func is_frontier_run() -> bool:
	return not run_is_endless and level_path_domain.level_of(active_season_id) == run_level


## Build 24 · Second wind za sljedeći run: stepenica od padova zaredom na ovom levelu (0 kad je
## isključen, u Endlessu i na ponavljanju pređenog levela).
func second_wind_step_for_next_run() -> int:
	if not RunLevelLibrary.second_wind_enabled or not is_frontier_run():
		return 0
	return RunLevelLibrary.second_wind_step(level_path_domain.fail_streak_of(active_season_id, run_level))


func second_wind_cut_for_next_run() -> float:
	return RunLevelLibrary.second_wind_step_cut(second_wind_step_for_next_run())


## Stepenica Second winda ovog runa: 0 = bez pomoći, 1…RunLevelLibrary.second_wind_max_step()
## (zadnja = mreža). Ostaje ista i poslije Revivea. Za build 25 formacije i dev alate.
func second_wind_step_of_run() -> int:
	return 0 if run_is_endless else run_second_wind_step


## Uvod levela pokaže toplu pilulu vjetra (samo kad ovaj run ima pomoć).
func is_second_wind_run() -> bool:
	return run_second_wind_step > 0 and not run_is_endless


## Endless nema tajmer (INF) — traje dok Pip ne udari ili igrač ne izađe.
func get_run_duration() -> float:
	return get_active_run_level_config().duration_sec


## Build 21 (10i): prvi run (tutorijal) igra Level 1 s mirnim početkom (run_controller.CALM_*).
func is_first_run() -> bool:
	return not tutorial_complete


## Prvi spoj u Areni urađen (do tada: vrata Arene manja, Muncher spava, plijen nudi „Next level").
func has_first_merge() -> bool:
	return tutorial.merged


func loadout_enabled() -> bool:
	return tutorial_complete


func show_rewarded_loot_buttons() -> bool:
	return tutorial_complete


func format_loot_label() -> String:
	var lines: PackedStringArray = []
	if last_run_coins > 0:
		lines.append("+%d Coins" % last_run_coins)
	for type_id in last_seed_bag:
		var count := int(last_seed_bag[type_id])
		if count <= 0:
			continue
		var display_name: String = get_seed_display_name(type_id)
		lines.append("+%d %s" % [count, display_name])
	if lines.is_empty():
		return "+0"
	return "\n".join(lines)


func format_loot_outcome_detail() -> String:
	if last_failed:
		var parts: PackedStringArray = []
		if last_raw_coins > 0:
			parts.append("%d → %d coins" % [last_raw_coins, last_run_coins])
		if last_raw_seed_total > 0:
			parts.append("%d → %d seeds" % [last_raw_seed_total, last_loot])
		if parts.is_empty():
			return "Obstacle hit — you keep half of what you pick up."
		return "Obstacle hit — kept 50%%: " + ", ".join(parts) + "."
	if last_run_coins > 0 or last_loot > 0:
		return "Full rewards — Pip reached the finish!"
	return "Run complete. Head to camp or try again!"


func has_pending_loot() -> bool:
	return last_run_coins > 0 or last_loot > 0


func begin_campaign_run() -> void:
	run_is_endless = false
	endless_start_sec = 0.0
	begin_fresh_run()


## #18: `brisk` = start od 2:00 (samo ako je Brisk otvoren u aktivnoj sezoni; inače Calm).
func begin_endless_run(brisk: bool = false) -> void:
	endless_start_sec = ENDLESS_BRISK_START_SEC if brisk and is_endless_brisk_open(active_season_id) else 0.0
	run_is_endless = true
	begin_fresh_run()
	save_player_save()


## Svjež run (Retry, Play) prvo spusti neuzeti plijen prošlog runa u vreću — inače bi ga
## finish_run sljedećeg runa pregazio (Retry → Retry gubio je sjemenke bez traga).
func begin_fresh_run() -> void:
	ensure_loot_in_camp_bag()
	revive_used_this_run = false
	field_counted_this_run = false
	daily_goals.start_run()
	run_second_wind_step = second_wind_step_for_next_run()
	run_second_wind_cut = RunLevelLibrary.second_wind_step_cut(run_second_wind_step)
	resume_pending = false
	revive_world = []
	carry_seed_bag = {}
	carry_coins = 0
	carry_raw_seed_bag = {}
	carry_raw_coins = 0
	carry_twins = 0
	carry_run_bonus = {}
	last_run_golden = 0
	golden_noted_this_run = 0
	carry_elapsed = 0.0
	carry_seeds = 0
	carry_orbs = 0


func double_loot_placeholder() -> bool:
	# ×2 samo loot ovog runa (last_*), ne retroaktivno na stariji wallet osim bonusa za ovaj run.
	if loot_doubled:
		return false
	if not has_pending_loot():
		return false
	for type_id in last_seed_bag:
		last_seed_bag[type_id] = int(last_seed_bag[type_id]) * 2
	last_loot = sum_seed_bag(last_seed_bag)
	if last_run_coins > 0:
		_add_coins(last_run_coins, "ad")
		last_run_coins *= 2
	loot_doubled = true
	save_player_save()
	return true


func request_revive() -> bool:
	if not _apply_revive_clawback():
		return false
	save_player_save()
	go_to_scene(SCENE_RUN)
	return true


## Fail je već upisao ceil(50%) u novčanik. Revive nastavlja s punim carryjem,
## pa se taj iznos skida da sljedeći finish ne plati coine još jednom.
## Bez promjene scene — GUT zove ovo direktno.
func _apply_revive_clawback() -> bool:
	if not last_failed or revive_used_this_run or loot_doubled:
		return false
	var clawed := mini(wallet_coins, last_run_coins)
	wallet_coins = maxi(0, wallet_coins - last_run_coins)
	_note_coins(-clawed, "run")
	revive_refund_coins = clawed
	revive_used_this_run = true
	resume_pending = true
	return true


## Facade forwards to SeedBagDomain (Stage 4.3) — names/signatures unchanged.
func add_seeds_to_bag(type_id: String, count: int) -> int:
	return seed_bag_domain.add(type_id, count)


func add_seeds_to_bag_unbounded(type_id: String, count: int) -> int:
	return seed_bag_domain.add_unbounded(type_id, count)


func take_seeds_from_bag(type_id: String, count: int) -> bool:
	return seed_bag_domain.take(type_id, count)


func take_seed_from_bag(type_id: String) -> bool:
	return seed_bag_domain.take_one(type_id)


func deposit_loot_to_camp() -> int:
	var deposited := 0
	pip_best_find = preload("res://scripts/ui/pip_best_find.gd").pick(last_seed_bag, get_seed_display_name)
	for type_id in last_seed_bag.keys():
		var count := int(last_seed_bag.get(type_id, 0))
		if count > 0:
			deposited += add_seeds_to_bag(type_id, count)
		last_seed_bag.erase(type_id)
	last_loot = sum_seed_bag(last_seed_bag)
	save_player_save()
	return deposited


## Review N-24: igra je ugašena prije nego što je plijen runa stigao u korpu (ekran plijena, reklama
## ×2, nastavak poslije Revivea). Pri pokretanju: sjeme iz savea ide u korpu, a coini koje je Revive
## skinuo se vrate — igrač ima isto što bi imao da je tapnuo Camp. Polaganje briše `pending_loot`,
## pa kasniji Camp / Retry ne plaća ništa ponovo. Vraća {seeds, coins}.
func recover_pending_loot() -> Dictionary:
	var out := {"seeds": 0, "coins": 0}
	if revive_refund_coins > 0:
		out["coins"] = revive_refund_coins
		_add_coins(revive_refund_coins, "run")
		revive_refund_coins = 0
		resume_pending = false
	if sum_seed_bag(last_seed_bag) > 0:
		out["seeds"] = deposit_loot_to_camp()
	elif int(out["coins"]) > 0:
		save_player_save()
	return out


## Lokalni datum „YYYY-MM-DD" (ključ dana za ActivityLog, dnevni sanduk, analitiku).
func today_key() -> String:
	return _today_key()


func _today_key() -> String:
	if not debug_today.is_empty():
		return debug_today
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


func try_grant_arena_combo_coins() -> int:
	return arena_domain.grant_combo_coins()


## Review N-23: dan za dnevne nagrade (sanduk, Pipov poklon, dnevni ciljevi, strop Arene, weekly
## bloom, Free coins, sjeme berbe) = dan igre (`max_seen_day`, u saveu). Datum vraćen unazad za
## najviše CLOCK_FIX_DAYS dana — let preko vremenske zone — ne pravi novi dan: nagrade najvećeg dana
## koje još nisu uzete i dalje stoje, a sljedeće čekaju da kalendar pređe taj dan.
## Review N-46 (odluka 2026-12-31): sat koji je bio više od CLOCK_FIX_DAYS dana ispred (prazna
## baterija, ručno namješten sat) se ne čeka — dan igre postane današnji. Pravilo: SVAKI DAN IGRE
## DAJE NAGRADE NAJVIŠE JEDNOM. Dani koje je skok unaprijed preskočio (day_gap) su svježi; dani koji
## su već bili dan igre (prošli, i oni dok je sat bio ispred) su iskorišteni: kad kalendar opet
## stigne do njih, igra ih broji kao uzete (_reuse_day). Danas, kad je iskorišten, ne daje ništa
## (igrač gubi najviše taj dan); varanje satom tako ne daje ništa što skok unaprijed ne daje već danas.
## Analitika i ActivityLog i dalje broje stvarni lokalni datum (`_today_key`).
func game_day() -> String:
	var today := _today_key()
	var t := ActivityLog.day_number(today)
	var g := ActivityLog.day_number(max_seen_day)
	if t < 0 or g < 0:
		# Prvi dan ili pokvaren ključ: staro pravilo (različit ključ = novi dan).
		if ActivityLog.is_new_day(max_seen_day, today):
			max_seen_day = today
		if ActivityLog.day_number(day_high) < ActivityLog.day_number(max_seen_day):
			day_high = max_seen_day
		return max_seen_day
	var h := maxi(g, ActivityLog.day_number(day_high))
	if t > h:
		# Dan koji sat još nikad nije pokazao. Skok veći od CLOCK_FIX_DAYS: dani između nikad nisu bili
		# dan igre (svježi, ako se sat vrati); stari razmak je tada iza kalendara i ne vrijedi više.
		if t - h > CLOCK_FIX_DAYS:
			day_gap_from = DailyGiftDomain.days_ago(today, t - h - 1)
			day_gap_to = today
		else:
			_clear_day_gap()
		_day_legacy = false
		max_seen_day = today
		day_high = today
		return max_seen_day
	if g - t > CLOCK_FIX_DAYS:
		_unfreeze_game_day(today, t, g)
	elif t > g:
		# Hod naprijed poslije odmrzavanja (sat još iza najvećeg dana koji je pokazao).
		max_seen_day = today
		if _day_gap_has(t):
			_use_gap_day(today)
		else:
			_reuse_day(today)
	return max_seen_day


## Danas je dan igre koji je već bio dan igre (N-46): njegove nagrade su već uzete.
func is_game_day_reused() -> bool:
	var day := game_day()
	return not day_reused.is_empty() and day_reused == day


func _day_gap_has(t: int) -> bool:
	var a := ActivityLog.day_number(day_gap_from)
	var b := ActivityLog.day_number(day_gap_to)
	return a >= 0 and b > a and t >= a and t < b


## Svjež dan postane dan igre: od sada je iskorišten (razmak počinje sutra).
func _use_gap_day(today: String) -> void:
	day_reused = ""
	day_gap_from = DailyGiftDomain.days_ago(today, -1)
	if ActivityLog.day_number(day_gap_from) >= ActivityLog.day_number(day_gap_to):
		_clear_day_gap()


func _clear_day_gap() -> void:
	day_gap_from = ""
	day_gap_to = ""


## N-46: sat je više od CLOCK_FIX_DAYS dana iza dana igre → dan igre postane današnji. Oznake dnevnih
## nagrada iza današnjeg dana se spuste: na jučer kad je danas svjež dan (nikad nije bio dan igre),
## inače na danas (današnje nagrade su već uzete). Svježi dani poslije današnjeg ostaju svježi.
func _unfreeze_game_day(today: String, t: int, g: int) -> void:
	var fresh := _day_gap_has(t)
	if _day_legacy:
		# Stari save: dani od danas do starog dana igre (bez njega) se smatraju preskočenim.
		fresh = true
		day_gap_to = max_seen_day
	_day_legacy = false
	var mark := DailyGiftDomain.days_ago(today, 1) if fresh else today
	_set_day_marks(func(day: String) -> String:
		return mark if ActivityLog.day_number(day) > t else day)
	field_harvest.clamp_seed_days_after(t, mark)
	max_seen_day = today
	if fresh:
		_use_gap_day(today)
	else:
		_reuse_day(today)
	note_analytics("clock_fix", {"ahead": g - t, "fresh": fresh})
	save_player_save_soon()


## N-46: kalendar je stigao do dana koji je već bio dan igre — njegove nagrade su uzete.
func _reuse_day(today: String) -> void:
	var t := ActivityLog.day_number(today)
	_set_day_marks(func(day: String) -> String:
		return today if ActivityLog.day_number(day) < t else day)
	# Razmak ostaje i kad je sat na njegovom kraju: njegovi dani su i dalje svježi ako se sat vrati
	# (sat koji poslije svakog restarta skoči na isti krivi datum ne smije opet zamrznuti nagrade).
	# Nestaje kad se njegovi dani potroše (_use_gap_day) ili kad kalendar pređe najveći dan.
	day_reused = today
	_use_daily_caps()
	save_player_save_soon()


## Dnevni stropovi iskorištenog dana su puni (Arena combo coini, Free coins).
func _use_daily_caps() -> void:
	arena_domain.combo_coins_granted_today = ArenaDomain.COMBO_COIN_DAILY_CAP
	rewarded_spots.free_count = rewarded_spots.free_coins_daily


## Oznake dana dnevnih nagrada (dan zadnjeg uzimanja / viđenja) — `fn(dan) -> novi dan`.
func _set_day_marks(fn: Callable) -> void:
	last_daily_chest_day = fn.call(last_daily_chest_day)
	daily_gift.last_claim_day = fn.call(daily_gift.last_claim_day)
	daily_gift.pip_day = fn.call(daily_gift.pip_day)
	daily_gift.last_seen_day = fn.call(daily_gift.last_seen_day)
	daily_goals.day = fn.call(daily_goals.day)
	daily_goals.opened_day = fn.call(daily_goals.opened_day)
	arena_domain.combo_coin_day = fn.call(arena_domain.combo_coin_day)
	arena_domain.daily_day = fn.call(arena_domain.daily_day)
	arena_domain.daily_claimed_day = fn.call(arena_domain.daily_claimed_day)
	rewarded_spots.free_day = fn.call(rewarded_spots.free_day)
	field_harvest.bag_note_day = fn.call(field_harvest.bag_note_day)


func _load_day_clock(data: Dictionary) -> void:
	_day_legacy = not data.has("day_high")
	day_high = str(data.get("day_high", ""))
	if ActivityLog.day_number(day_high) < ActivityLog.day_number(max_seen_day):
		day_high = max_seen_day
	_clear_day_gap()
	var gap: Variant = data.get("day_gap", [])
	if gap is Array and (gap as Array).size() == 2:
		var a := str(gap[0])
		var b := str(gap[1])
		if ActivityLog.day_number(a) >= 0 and ActivityLog.day_number(b) > ActivityLog.day_number(a):
			day_gap_from = a
			day_gap_to = b
	day_reused = str(data.get("day_reused", ""))


## Najkasniji ispravan dan iz liste („YYYY-MM-DD"); "" kad nijedan ne valja.
static func _latest_day(days: Array) -> String:
	var best := ""
	for d in days:
		var s := str(d)
		if ActivityLog.day_number(s) > ActivityLog.day_number(best):
			best = s
	return best


## Datum vraćen unazad nije novi dan (review N-16, N-23): sanduk i niz čekaju dok kalendar ne pređe
## dan zadnjeg otvaranja.
func can_claim_daily_chest() -> bool:
	return tutorial_complete and ActivityLog.is_new_day(last_daily_chest_day, game_day())


## Build 23 (G2): dan niza (1…7) koji sanduk daje sljedeći put (ili je dao danas, kad je uzet).
func daily_gift_day() -> int:
	var today := game_day()
	if not last_daily_chest_day.is_empty() and not ActivityLog.is_new_day(last_daily_chest_day, today):
		return posmod(daily_gift.step - 1, DailyGiftDomain.LADDER.size()) + 1
	return daily_gift.step_for(today) + 1


## Build 23 (G2): sanduk po nizu od 7 dana. Vraća {} kad se ne može otvoriti, inače
## {coins, seeds (traženo), added (stalo u korpu), seed_type, day (1…7), rare}.
func claim_daily_gift() -> Dictionary:
	if not can_claim_daily_chest():
		return {}
	var today := game_day()
	var reward := daily_gift.claim_daily(today)
	var type_id := _gift_seed_type(bool(reward.get("rare", false)))
	var seeds := int(reward.get("seeds", 0))
	var coins := int(reward.get("coins", 0))
	var added := add_seeds_to_bag(type_id, seeds)
	_add_coins(coins, "chest")
	last_daily_chest_day = today
	save_player_save()
	reward["seed_type"] = type_id
	reward["added"] = added
	return reward


## Sjeme poklona: jedna vrsta aktivne sezone (P11-C), nasumično; `rare` = samo ★2 / ★3 vrste
## (ako nijedna nije otključana — bilo koja vrsta sezone).
func _gift_seed_type(rare: bool) -> String:
	var pool := get_active_season_spawn_types()
	if pool.is_empty():
		pool = [SEED_TYPE_CLOVER]
	if rare:
		var rare_pool: Array[String] = []
		for type_id in pool:
			if get_seed_rarity(type_id) >= 2:
				rare_pool.append(type_id)
		if not rare_pool.is_empty():
			pool = rare_pool
	return pool[randi() % pool.size()]


## Build 23 (G4 / G3): šta Pip na Home polju danas drži — "comeback" (povratak poslije pauze),
## "daily" (mali poklon) ili "" (već uzet, tutorijal još traje). Usput označi današnji dan kao
## viđen (hub pita 1 × u s): prvi put poslije pauze od 3+ dana Pip dobije poklon za povratak.
func pip_gift_kind() -> String:
	if daily_gift.touch(game_day()):
		save_player_save_soon()
	if not tutorial_complete:
		return ""
	return daily_gift.pip_kind(game_day())


## Build 23 (G4): Pip predaje poklon (tap na Pipa na polju). Vraća {} kad nema poklona, inače
## {kind, coins, seeds (traženo), added, seed_type, rare}.
func claim_pip_gift() -> Dictionary:
	if pip_gift_kind().is_empty():
		return {}
	var got := daily_gift.claim_pip(game_day())
	if got.is_empty():
		return {}
	var type_id := _gift_seed_type(bool(got.get("rare", false)))
	got["added"] = add_seeds_to_bag(type_id, int(got.get("seeds", 0)))
	got["seed_type"] = type_id
	_add_coins(int(got.get("coins", 0)), "streak")
	save_player_save()
	return got


func claim_daily_chest() -> String:
	if not tutorial_complete:
		return "Finish the tutorial first."
	var got := claim_daily_gift()
	if got.is_empty():
		return "Daily chest already opened today."
	var coins := int(got.get("coins", 0))
	var added := int(got.get("added", 0))
	var name: String = get_seed_display_name(str(got.get("seed_type", "")))
	if added < int(got.get("seeds", 0)):
		return "Daily chest: +%d coins, +%d %s (bag almost full!)." % [coins, added, name]
	return "Daily chest (day %d): +%d coins and +%d %s seeds!" % [int(got.get("day", 1)), coins, added, name]


# --- Berba na Home polju (FIX-TEL-7c) ---

func field_now() -> int:
	return int(Time.get_unix_time_from_system())


## 0 = sivi ★1 izdanak, 1 = ★2, FieldHarvestDomain.READY = ★3 spreman za berbu.
func field_spot_stage(season_id: String, spot: int) -> int:
	return field_harvest.stage(season_id, spot, field_now())


## Bere mjesto: coini idu u novčanik (FIX-TEL-9c: bez dnevnog stropa), a sa šansom
## FieldHarvestDomain.SEED_CHANCE i 1 sjeme te vrste u korpu (FIX-TEL-8b) — svako mjesto najviše
## jednom dnevno (9c). Vraća {coins, seed_type, seeds, bag_full}: coins = coini po rijetkosti ili
## -1 kad mjesto nije spremno (tada ništa); seeds = 0 ili 1; bag_full = sjeme je palo, ali nije
## stalo u korpu (korpa je danas bez limita — zaštita ostaje).
func field_pick(season_id: String, spot: int, type_id: String) -> Dictionary:
	var now := field_now()
	var today := game_day()
	field_harvest.prune(now, today)
	var out := {"coins": -1, "seed_type": "", "seeds": 0, "bag_full": false}
	var coins := field_harvest.pick(season_id, spot, get_seed_rarity(type_id), now)
	if coins < 0:
		return out
	out["coins"] = coins
	_add_coins(coins, "field")
	_daily_goals_note(DailyGoalsScript.HARVEST, 1)
	if not type_id.is_empty() and not is_game_day_reused() and field_harvest.roll_seed(season_id, spot, today):
		var added := add_seeds_to_bag(type_id, 1)
		if added > 0:
			field_harvest.note_seed(season_id, spot, today)
			out["seed_type"] = type_id
			out["seeds"] = added
		else:
			out["bag_full"] = true
	save_player_save_soon()
	return out


## Mjesto danas još može pustiti sjeme (FIX-TEL-9c: najviše jednom dnevno po mjestu). Iskorišten dan
## igre (N-46) ne pušta sjeme — to je bilo kad je taj dan prvi put bio dan igre.
func field_can_drop_seed(season_id: String, spot: int) -> bool:
	return field_harvest.can_drop_seed(season_id, spot, game_day()) and not is_game_day_reused()


## Oblačić „Basket full" jednom dnevno (sjeme berbe nije stalo u korpu).
func field_take_bag_note() -> bool:
	return field_harvest.take_bag_note(game_day())


## Oblačić za izdanak: „Blooms after 1 cleared level · or 1h 20m" (build 21, 10a).
func field_regrow_text(season_id: String, spot: int) -> String:
	var now := field_now()
	var runs := field_harvest.runs_to_ready(season_id, spot, now)
	if runs <= 0:
		return ""
	var secs := field_harvest.secs_to_next(season_id, spot, now) + (runs - 1) * FieldHarvestDomain.STEP_SEC
	var mins := maxi(1, int(ceil(float(secs) / 60.0)))
	var t := "%dh %02dm" % [int(mins / 60), mins % 60] if mins >= 60 else "%dm" % mins
	return "Blooms after %d cleared level%s · or %s" % [runs, "" if runs == 1 else "s", t]


## 10a: u sezoni ima ubrano mjesto koje još raste — plijen poslije pada to objasni.
func field_has_growing_sprout(season_id: String) -> bool:
	return field_harvest.has_growing(season_id, field_now())


# --- Sezonski trofej (build 23 · D3, build-23/ember-fen-trofej.md) ---

## Livada sezone: (izraslo, sva mjesta). Mjesto je izraslo kad je njegova vrsta IKAD uzgojena do
## ★3 bar onoliko puta koliko traži prag mjesta (kit spots[i] = [x, y, size, roster idx, prag]).
## Isto pravilo crta SeasonField, kartica („Meadow N / 13"), HomeNews i trofej.
func meadow_grown(season_id: String) -> Vector2i:
	var spots := UiSeasons.spots(season_id)
	var def := get_season_def(season_id)
	if def == null or def.seed_type_ids.is_empty():
		return Vector2i(0, spots.size())
	var pool: Array[String] = def.seed_type_ids
	var grown := 0
	for spec in spots:
		var row := spec as Array
		var type_id := str(pool[clampi(int(row[3]), 0, pool.size() - 1)])
		if star3_grown_count(type_id) >= int(row[4]):
			grown += 1
	return Vector2i(grown, spots.size())


## Svih 13 mjesta je izraslo — trajno (uzgojeno nikad ne pada).
func is_meadow_complete(season_id: String) -> bool:
	var g := meadow_grown(season_id)
	return g.y > 0 and g.x >= g.y


## Vijenac čeka claim (puno polje, nagrada još nije uzeta).
func meadow_trophy_ready(season_id: String) -> bool:
	return is_meadow_complete(season_id) and not meadow_trophies.is_claimed(season_id)


## Jednom po sezoni: MeadowTrophyDomain.COINS u novčanik i odmah na disk. 0 = nije puno / već uzeto.
func claim_meadow_trophy(season_id: String) -> int:
	if not is_meadow_complete(season_id):
		return 0
	var coins := meadow_trophies.claim(season_id, field_now())
	if coins <= 0:
		return 0
	_add_coins(coins, "field")
	save_player_save()
	return coins


func ensure_arena_daily_task() -> void:
	arena_domain.ensure_daily_task()


func note_arena_daily_event(kind: String) -> void:
	arena_domain.note_daily_event(kind)
	# Build 23 · G1: iste tačke u Areni pune i Daily Goals (spoj, cvijet, combo 5).
	match kind:
		"merge_t2":
			_daily_goals_note(DailyGoalsScript.MERGE, 1)
		"make_t3":
			_daily_goals_note(DailyGoalsScript.MERGE, 1)
			_daily_goals_note(DailyGoalsScript.BLOOM, 1)
		"combo_5":
			_daily_goals_note(DailyGoalsScript.COMBO, 1)


func can_claim_arena_daily() -> bool:
	return arena_domain.can_claim_daily()


func claim_arena_daily() -> String:
	return arena_domain.claim_daily()


func get_arena_daily_hud_text() -> String:
	return arena_domain.get_daily_hud_text()


func is_arena_daily_complete() -> bool:
	return arena_domain.is_daily_complete()


func get_arena_daily_home_line() -> String:
	return arena_domain.get_daily_home_line()


# --- Daily Goals (build 23 · G1 / DG-01, docs/06-production/build-23/daily-goals.md) ---

## Zadaci postoje tek poslije tutorijala (prvi run). Do tada nema pločice ni brojanja.
func daily_goals_active() -> bool:
	return tutorial_complete


## Novi dan (lokalna ponoć) → novi zadaci. Gotovo a nepokupljeno s prošlog dana se doda samo
## (Pillar 2: propušten tap nije kazna) i zapamti za red „Added from yesterday" u modalu.
func ensure_daily_goals() -> void:
	if not daily_goals_active():
		return
	var today := game_day()
	if not daily_goals.needs_roll(today):
		return
	var res: Dictionary = daily_goals.ensure(today, daily_goals_context())
	if not bool(res.get("rolled", false)):
		return
	var coins := int(res.get("coins", 0))
	var seeds := int(res.get("seeds", 0))
	if coins > 0 or seeds > 0:
		var type_id := ""
		if coins > 0:
			_add_coins(coins, "goals")
		if seeds > 0:
			type_id = _daily_goals_seed_type()
			seeds = add_seeds_to_bag(type_id, seeds)
		daily_goals.carry = {"coins": coins, "seeds": seeds, "type": type_id}
	save_player_save_soon()


## Šta igrač već može (izbor zadataka dana): Arena poslije prvog spoja, Endless kad je otključan,
## berba kad polje aktivne sezone ima izraslih mjesta, prodaja kad ima viška u Campu.
func daily_goals_context() -> Dictionary:
	var sid := active_season_id
	return {
		"arena": has_first_merge(),
		"endless": is_endless_unlocked(sid),
		"harvest_spots": field_grown_spot_count(sid),
		"extra_flowers": int(flower_extra_domain.extra_totals().get("flowers", 0)),
	}


## Mjesta na polju sezone na kojima je cvijet izrastao (isto pravilo kao SeasonField / HomeNews,
## bez gledanja je li baš sad spreman za berbu).
func field_grown_spot_count(season_id: String) -> int:
	var def: SeasonDef = get_season_def(season_id)
	if def == null or def.seed_type_ids.is_empty():
		return 0
	var pool: Array[String] = def.seed_type_ids
	var n := 0
	for spec in UiSeasons.spots(season_id):
		var type_id := str(pool[clampi(int((spec as Array)[3]), 0, pool.size() - 1)])
		if star3_grown_count(type_id) >= int((spec as Array)[4]):
			n += 1
	return n


## Zadaci + bonus koji čekaju tap (tačka na pločici „Goals" i na tabu Home).
func daily_goals_claimable_count() -> int:
	if not daily_goals_active():
		return 0
	ensure_daily_goals()
	return daily_goals.claimable_count()


func has_daily_goal_reward() -> bool:
	return daily_goals_claimable_count() > 0


## Tap na Claim zadatka: coini u novčanik. Vraća iznos (0 = ništa).
func claim_daily_goal(slot: int) -> int:
	ensure_daily_goals()
	var coins: int = daily_goals.claim(slot)
	if coins <= 0:
		return 0
	_add_coins(coins, "goals")
	save_player_save()
	return coins


## Bonus kad su sva tri gotova: {coins, seeds, type} ili {} kad nije spreman.
func claim_daily_goals_bonus() -> Dictionary:
	ensure_daily_goals()
	if not daily_goals.claim_bonus():
		return {}
	var coins: int = DailyGoalsScript.BONUS_COINS
	_add_coins(coins, "goals")
	var type_id := _daily_goals_seed_type()
	var added := add_seeds_to_bag(type_id, DailyGoalsScript.BONUS_SEEDS)
	save_player_save()
	daily_goals_event.emit("goals_bonus", {})
	return {"coins": coins, "seeds": added, "type": type_id}


## Modal je otvoren: `goals_open` najviše jednom dnevno (n = gotovih zadataka u tom trenutku).
func mark_daily_goals_opened() -> void:
	ensure_daily_goals()
	var today := game_day()
	if daily_goals.opened_day == today:
		return
	daily_goals.opened_day = today
	daily_goals_event.emit("goals_open", {"n": daily_goals.done_count()})
	save_player_save_soon()


## Sjeme bonusa: aktivna sezona, kao dnevni poklon (P11-C).
func _daily_goals_seed_type() -> String:
	var pool := get_active_season_spawn_types()
	if pool.is_empty():
		return SEED_TYPE_CLOVER
	return pool[randi() % pool.size()]


func _daily_goals_note(kind: String, amount: int) -> void:
	if amount <= 0 or not daily_goals_active():
		return
	ensure_daily_goals()
	_emit_goals_done(daily_goals.note(kind, amount))
	save_player_save_soon()


func _daily_goals_note_run(seeds_by_type: Dictionary, raw_coins: int, failed: bool, elapsed: float) -> void:
	ensure_daily_goals()
	_emit_goals_done(daily_goals.note_run(failed, elapsed, run_is_endless, raw_coins, sum_seed_bag(seeds_by_type)))


func _emit_goals_done(slots: Array[int]) -> void:
	for slot in slots:
		var g: Dictionary = daily_goals.goals[slot]
		daily_goals_event.emit("goal_done", {"k": str(g.get("k", "")), "s": slot})


## _bed_array/garden_beds/greenhouse_beds survive only to support
## save_migrations.migrate_legacy_beds_to_inbox() — the bed-merge gameplay these once
## backed was superseded by the Arena chip-merge system
## (merge_arena_controller.gd) and had zero live callers left (plan-arhitektura-refaktor.md
## Stage 4.4, confirmed 2026-09-07: no controller/UI referenced plant_seed_in_bed,
## try_merge_beds, keep_bloom_from_bed, or any bed-index accessor).
func _bed_array(in_greenhouse: bool) -> Array:
	return greenhouse_beds if in_greenhouse else garden_beds


func first_seed_type_in_bag(for_greenhouse: bool = false) -> String:
	for type_id in seed_bag:
		if int(seed_bag[type_id]) <= 0 or not in_active_season(str(type_id)):
			continue
		if is_mythic_seed(type_id) == for_greenhouse:
			return str(type_id)
	return ""


func first_exchangeable_type_in_bag() -> String:
	var entries := get_seed_bag_entries()
	if entries.is_empty():
		return ""
	return str(entries[0].get("type_id", ""))


func seed_exchange_take_count(bag_count: int) -> int:
	if bag_count <= 0:
		return 0
	if bag_count >= EXCHANGE_SEED_COUNT:
		return EXCHANGE_SEED_COUNT
	return bag_count


func seed_exchange_coins_per_seed(type_id: String) -> int:
	return int(SEED_EXCHANGE_COINS_BY_RARITY.get(get_seed_rarity(type_id), 1))


func seed_exchange_coins_for_take(take: int, type_id: String) -> int:
	if take <= 0:
		return 0
	return take * seed_exchange_coins_per_seed(type_id)


func crystal_exchange_coins_for_type(type_id: String) -> int:
	return int(CRYSTAL_EXCHANGE_COINS_BY_RARITY.get(get_seed_rarity(type_id), 5))


func exchange_seeds_from_bag(type_id: String, save: bool = true) -> bool:
	var bag_count := int(seed_bag.get(type_id, 0))
	var take := seed_exchange_take_count(bag_count)
	if take <= 0:
		return false
	var coins := seed_exchange_coins_for_take(take, type_id)
	if not take_seeds_from_bag(type_id, take):
		return false
	_add_coins(coins, "camp")
	note_analytics("camp_sale", {"flowers": 0, "seeds": take})
	if save:
		save_player_save()
	return true


func pick_upgrade_flower_type(preferred: String = "") -> String:
	if int(garden_crystal_stash.get(preferred, 0)) >= UPGRADE_FLOWER_COST:
		return preferred
	var candidates: Array[Dictionary] = []
	for type_id in garden_crystal_stash:
		var count := int(garden_crystal_stash[type_id])
		if count < UPGRADE_FLOWER_COST:
			continue
		candidates.append({
			"type_id": str(type_id),
			"rarity": get_seed_rarity(str(type_id)),
			"count": count,
			"chain": SeedUnlockConfig.get_index(str(type_id)),
		})
	if candidates.is_empty():
		return ""
	candidates.sort_custom(_compare_upgrade_flower_pick)
	return str(candidates[0].get("type_id", ""))


func _compare_upgrade_flower_pick(a: Dictionary, b: Dictionary) -> bool:
	var rarity_a := int(a.get("rarity", 1))
	var rarity_b := int(b.get("rarity", 1))
	if rarity_a != rarity_b:
		return rarity_a < rarity_b
	var count_a := int(a.get("count", 0))
	var count_b := int(b.get("count", 0))
	if count_a != count_b:
		return count_a > count_b
	return int(a.get("chain", 99)) < int(b.get("chain", 99))


func can_spend_flowers_for_upgrade(preferred: String = "") -> bool:
	return not pick_upgrade_flower_type(preferred).is_empty()


func spend_flowers_for_upgrade(preferred: String = "") -> bool:
	var type_id := pick_upgrade_flower_type(preferred)
	if type_id.is_empty():
		return false
	var have := int(garden_crystal_stash.get(type_id, 0))
	if have < UPGRADE_FLOWER_COST:
		return false
	var left := have - UPGRADE_FLOWER_COST
	if left <= 0:
		garden_crystal_stash.erase(type_id)
	else:
		garden_crystal_stash[type_id] = left
	save_player_save()
	return true


func try_upgrade_magnet(_preferred: String = "") -> bool:
	return _try_upgrade_track("magnet")


func try_upgrade_twin() -> bool:
	return _try_upgrade_track("twin")


## Build 22 · Auto Merge (boost-auto-merge.md): 4. staza sheeta boostova.
func try_upgrade_automerge() -> bool:
	return _try_upgrade_track("automerge")


func get_loot_multiplier() -> float:
	return get_loot_multiplier_for_level(multiplier_level)


func get_loot_multiplier_for_level(level: int) -> float:
	var idx := clampi(level, 0, MULTIPLIER_VALUES.size() - 1)
	return MULTIPLIER_VALUES[idx]


func format_loot_multiplier_label() -> String:
	var mult := get_loot_multiplier()
	if mult <= 1.0:
		return "Loot Boost Lv 0 / %d (×1.0)" % MULTIPLIER_MAX_LEVEL
	return "Loot Boost Lv %d / %d (x%.2f)" % [multiplier_level, MULTIPLIER_MAX_LEVEL, mult]


func try_upgrade_multiplier(_preferred: String = "") -> bool:
	return _try_upgrade_track("loot")


func upgrade_sheet_season_id() -> String:
	if home_season_field_open and not home_season_field_id.is_empty():
		return home_season_field_id
	return active_season_id


func get_upgrade_level(track: String, season_id: String = "") -> int:
	var id := season_id if not season_id.is_empty() else upgrade_sheet_season_id()
	if id == active_season_id and track == "magnet":
		return magnet_level
	if id == active_season_id and track == "loot":
		return multiplier_level
	return int(_upgrade_row(id).get(track, 0))


func get_twin_seeds_level() -> int:
	return int(_upgrade_row(active_season_id).get("twin", 0))


## Auto Merge djeluje u Areni aktivne sezone (kao Twin Seeds u runu).
func get_auto_merge_level() -> int:
	return clampi(int(_upgrade_row(active_season_id).get("automerge", 0)), 0, UiCamp.UP_LEVELS)


func get_auto_merge_interval() -> float:
	return UiCamp.auto_merge_interval(get_auto_merge_level())


## Kept granica sljedeće sezone, samo za njen ★3. Inače 0.
func upgrade_flower_reserve(type_id: String) -> int:
	var next_id := next_locked_free_id()
	if next_id.is_empty() or type_id.is_empty():
		return 0
	var def: SeasonDef = get_season_def(next_id)
	if def == null or def.t3_flowers_required <= 0:
		return 0
	var prev := previous_free_id_for(next_id)
	if star3_type_id_for_season(prev) != type_id:
		return 0
	return def.t3_flowers_required


## Nadogradnje smiju potrošiti SVE ★3 cvijeće sezone (2026-10-16, playtest: „imam cvijeće i
## coine, a dugme ne reaguje"). Ranije se čuvalo onoliko koliko traži sljedeća besplatna sezona
## (Kept), pa je npr. 20 / 20 Crystal Peony blokiralo sve nadogradnje Frosta, a dugme je
## pokazivalo da cvijeća nema. Kept granica ostaje za prodaju u Campu; sheet nadogradnji javlja
## kad kupovina zadire u nju (upgrade_uses_kept_flowers).
func spendable_upgrade_flowers(season_id: String, level: int = -1) -> int:
	var type_id := upgrade_flower_type(season_id, level)
	if type_id.is_empty():
		return 0
	return maxi(0, int(garden_crystal_stash.get(type_id, 0)))


## Vrsta cvijeta (T3 iz stasha) kojom se plaća nadogradnja S levela `level` na sljedeći.
## Level < 0 = ★3 sezone (stari pozivi). Sezona bez dva ★2 cvijeta pada na ★3.
func upgrade_flower_type(season_id: String, level: int = -1) -> String:
	var star3 := star3_type_id_for_season(season_id)
	if level < 0:
		return star3
	return season_flower_by_slot(season_id, UiCamp.upgrade_flower_slot(level))


## Cvijet sezone po slotu: 0 = prvi ★2 (ljubičasti), 1 = drugi ★2, UP_SLOT_STAR3 = ★3 (zlatni).
## Sezona bez tog ★2 pada na ★3. Koriste Boostovi i sanduci Level Patha.
func season_flower_by_slot(season_id: String, slot: int) -> String:
	var star3 := star3_type_id_for_season(season_id)
	if slot >= UiCamp.UP_SLOT_STAR3:
		return star3
	var def: SeasonDef = get_season_def(season_id)
	if def == null:
		return star3
	var epics: Array[String] = []
	for type_id in def.seed_type_ids:
		if not type_id.is_empty() and get_seed_rarity(type_id) == 2 and not epics.has(type_id):
			epics.append(type_id)
	if slot >= epics.size():
		return star3
	return epics[slot]


## Kupovina nadogradnje bi spustila ★3 ispod onoga što traži sljedeća besplatna sezona.
func upgrade_uses_kept_flowers(season_id: String) -> bool:
	var type_id := star3_type_id_for_season(season_id)
	var reserve := upgrade_flower_reserve(type_id)
	if reserve <= 0:
		return false
	# Samo leveli koji se plaćaju ★3 cvijetom (3 i 4) mogu zadirati u Kept; ★2 leveli ne.
	var have := int(garden_crystal_stash.get(type_id, 0))
	for track in UPGRADE_TRACKS:
		var level := get_upgrade_level(track, season_id)
		if level >= UiCamp.UP_LEVELS or upgrade_flower_type(season_id, level) != type_id:
			continue
		if have - UiCamp.upgrade_flower_cost(level) < reserve:
			return true
	return false


func upgrade_button_state(track: String, season_id: String = "") -> String:
	var id := season_id if not season_id.is_empty() else upgrade_sheet_season_id()
	var level := get_upgrade_level(track, id)
	return UiCamp.upgrade_state(level, spendable_upgrade_flowers(id, level), wallet_coins)


## FIX-TEL-9e: staze boostova sheeta (Home) — redoslijed kartica. Build 22: + Auto Merge.
const UPGRADE_TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]


## Za statičke skripte koje GameState zovu kroz `call` (vodič).
func upgrade_tracks() -> Array[String]:
	return UPGRADE_TRACKS


## FIX-TEL-9e: koje staze boostova sezone sheeta traže cvijet `type_id` za SLJEDEĆI level —
## [{track, level, cost}] u redoslijedu kartica. Staza na max ne traži ništa. Camp ih čuva kao
## ★3 za sljedeću sezonu (katanac, držanje Trade staje na granici).
func upgrade_boost_needs(type_id: String, season_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var id := season_id if not season_id.is_empty() else upgrade_sheet_season_id()
	if id.is_empty() or type_id.is_empty():
		return out
	for track in UPGRADE_TRACKS:
		var level := get_upgrade_level(track, id)
		if level >= UiCamp.UP_LEVELS or upgrade_flower_type(id, level) != type_id:
			continue
		out.append({"track": track, "level": level, "cost": UiCamp.upgrade_flower_cost(level)})
	return out


## FIX-TEL-9e: zbir cvijeća `type_id` za sljedeće levele svih staza (0 = boostovi ga ne traže).
func upgrade_boost_reserve(type_id: String, season_id: String = "") -> int:
	var total := 0
	for need in upgrade_boost_needs(type_id, season_id):
		total += int(need.get("cost", 0))
	return total


## FIX-TEL-9d: šta fali za sljedeći level staze — cvijet (vrsta, cijena, ima, fali) i coini.
## `flower_need` / `coin_need` = koliko još (0 = dovoljno). Prazno na max nivou.
func upgrade_shortfall(track: String, season_id: String = "") -> Dictionary:
	var id := season_id if not season_id.is_empty() else upgrade_sheet_season_id()
	var level := get_upgrade_level(track, id)
	if id.is_empty() or level >= UiCamp.UP_LEVELS:
		return {}
	var flower := upgrade_flower_type(id, level)
	var f_cost := UiCamp.upgrade_flower_cost(level)
	var c_cost := UiCamp.upgrade_coin_cost(level)
	var have := spendable_upgrade_flowers(id, level)
	return {
		"track": track,
		"season_id": id,
		"level": level,
		"flower_type": flower,
		"flower_cost": f_cost,
		"flower_have": have,
		"flower_need": maxi(0, f_cost - have),
		"coin_cost": c_cost,
		"coin_need": maxi(0, c_cost - int(wallet_coins)),
	}


func _try_upgrade_track(track: String) -> bool:
	var season_id := upgrade_sheet_season_id()
	if season_id.is_empty():
		return false
	var level := get_upgrade_level(track, season_id)
	if UiCamp.upgrade_state(level, spendable_upgrade_flowers(season_id, level), wallet_coins) != UiCamp.UP_CAN:
		return false
	var type_id := upgrade_flower_type(season_id, level)
	var have := int(garden_crystal_stash.get(type_id, 0))
	var left := have - UiCamp.upgrade_flower_cost(level)
	if left <= 0:
		garden_crystal_stash.erase(type_id)
	else:
		garden_crystal_stash[type_id] = left
	wallet_coins -= UiCamp.upgrade_coin_cost(level)
	_note_coins(-UiCamp.upgrade_coin_cost(level), "upgrade")
	var row := _upgrade_row(season_id)
	row[track] = level + 1
	note_analytics("upgrade", {"track": track, "level": level + 1, "season": season_id})
	season_upgrades[season_id] = row
	if season_id == active_season_id:
		if track == "magnet":
			magnet_level = level + 1
		elif track == "loot":
			multiplier_level = level + 1
	save_player_save()
	return true


func _upgrade_row(season_id: String) -> Dictionary:
	if season_id.is_empty():
		return {"magnet": 0, "loot": 0, "twin": 0, "automerge": 0}
	if not season_upgrades.has(season_id) or not (season_upgrades[season_id] is Dictionary):
		season_upgrades[season_id] = {"magnet": 0, "loot": 0, "twin": 0, "automerge": 0}
	return season_upgrades[season_id]


func stash_upgrade_levels(season_id: String) -> void:
	if season_id.is_empty():
		return
	var row := _upgrade_row(season_id)
	row["magnet"] = clampi(magnet_level, 0, MAGNET_MAX_LEVEL)
	row["loot"] = clampi(multiplier_level, 0, MULTIPLIER_MAX_LEVEL)
	season_upgrades[season_id] = row


func apply_active_upgrade_levels() -> void:
	var row := _upgrade_row(active_season_id)
	magnet_level = clampi(int(row.get("magnet", 0)), 0, MAGNET_MAX_LEVEL)
	multiplier_level = clampi(int(row.get("loot", 0)), 0, MULTIPLIER_MAX_LEVEL)


func _export_season_upgrades() -> Dictionary:
	var out := {}
	for season_id in season_upgrades:
		var row: Dictionary = season_upgrades[season_id]
		out[str(season_id)] = {
			"magnet": int(row.get("magnet", 0)),
			"loot": int(row.get("loot", 0)),
			"twin": int(row.get("twin", 0)),
			"automerge": int(row.get("automerge", 0)),
		}
	return out


func _parse_season_upgrades(raw: Variant) -> Dictionary:
	var out := {}
	if raw is not Dictionary:
		return out
	for season_id in raw:
		var row: Variant = raw[season_id]
		if row is not Dictionary:
			continue
		out[str(season_id)] = {
			"magnet": clampi(int(row.get("magnet", 0)), 0, MAGNET_MAX_LEVEL),
			"loot": clampi(int(row.get("loot", 0)), 0, MULTIPLIER_MAX_LEVEL),
			"twin": clampi(int(row.get("twin", 0)), 0, UiCamp.UP_LEVELS),
			# Build 22: save prije Auto Merge nema ključ — čita se kao nivo 0 (bez migracije).
			"automerge": clampi(int(row.get("automerge", 0)), 0, UiCamp.UP_LEVELS),
		}
	return out


func get_magnet_radius_for_level(level: int) -> float:
	return MAGNET_BASE_RADIUS + float(level) * MAGNET_RADIUS_PER_LEVEL


func get_magnet_radius() -> float:
	return get_magnet_radius_for_level(magnet_level)


## Facade forwards to Companions (Stage 4.1). Since 2026-12-31 Pip is the only companion.
func is_companion_unlocked(companion_id: String) -> bool:
	return companions.is_unlocked(companion_id)


func get_active_companion_id() -> String:
	return companions.get_active_id()


func get_companion_display_name(companion_id: String = "") -> String:
	return companions.display_name(companion_id)


func _clear_legacy_beds() -> void:
	garden_beds.clear()
	greenhouse_beds.clear()


func count_bloom_inbox(min_tier: int = 2) -> int:
	return bloom_inbox_domain.count(min_tier)


func push_bloom_inbox(type_id: String, tier: int) -> bool:
	if not bloom_inbox_domain.push(type_id, tier):
		return false
	save_player_save()
	return true


func can_keep_bloom_upgrade(type_id: String, tier: int) -> bool:
	if type_id.is_empty() or tier < 2:
		return false
	return tier > int(collection_kept_tiers.get(type_id, 0))


func keep_bloom(type_id: String, tier: int) -> bool:
	if not can_keep_bloom_upgrade(type_id, tier):
		return false
	collection_kept_tiers[type_id] = tier
	discovered_blooms[type_id] = true
	_mark_collection_journal_new(type_id, tier)
	save_player_save()
	return true


func keep_bloom_inbox(index: int) -> bool:
	return bloom_inbox_domain.keep_at(index)


func flush_bloom_inbox_to_album() -> int:
	return bloom_inbox_domain.flush_to_album()


func is_arena_pour_locked(type_id: String) -> bool:
	return arena_domain.is_pour_locked(type_id)


func lock_arena_pour_type(type_id: String) -> void:
	arena_domain.lock_pour_type(type_id)


func unlock_arena_pour_type(type_id: String) -> void:
	arena_domain.unlock_pour_type(type_id)


func clear_arena_pour_locks() -> void:
	arena_domain.clear_pour_locks()


func pull_seeds_to_arena(max_count: int, _field_type_counts: Dictionary = {}) -> Array:
	return arena_domain.pull_seeds(max_count, _field_type_counts)


func _compare_seed_pour_priority(a: String, b: String) -> bool:
	var ra := get_seed_rarity(a)
	var rb := get_seed_rarity(b)
	if ra != rb:
		return ra < rb
	return SeedUnlockConfig.get_index(a) < SeedUnlockConfig.get_index(b)


func get_bag_types_by_pour_priority() -> Array[String]:
	var out: Array[String] = []
	for type_id in seed_bag:
		if int(seed_bag.get(type_id, 0)) > 0 and in_active_season(str(type_id)):
			out.append(str(type_id))
	out.sort_custom(_compare_seed_pour_priority)
	return out


func stash_garden_crystal(type_id: String) -> void:
	if type_id.is_empty():
		return
	# Arena T3 auto-stashes — unlock Album T3 (player cannot Keep the chip).
	record_star3_in_album(type_id)
	crystal_stash_domain.add(type_id)
	save_player_save_soon()


## ★3 cvijet koji uđe u stash (Arena T3, Loot Burst iz Shopa) je i u Albumu: otkriven,
## kept T3 i NEW u Journalu. Bez ovoga Home / polje / Camp ga vide (čitaju stash), a
## Journal ne (čita Album) — bug Crystal Peony iz Loot Bursta, 2026-10-06.
func record_star3_in_album(type_id: String) -> void:
	if type_id.is_empty():
		return
	discovered_blooms[type_id] = true
	var prev_kept := int(collection_kept_tiers.get(type_id, 0))
	collection_kept_tiers[type_id] = maxi(prev_kept, MAX_MERGE_TIER)
	# FIX-TEL-5 (2026-11-21): NEW samo prvi put kad vrsta stigne do T3. Bilo je bez uslova, pa je
	# svaka runda Arene ponovo označila NEW za cvijeće koje je igrač odavno imao.
	if prev_kept < MAX_MERGE_TIER:
		_mark_collection_journal_new(type_id, MAX_MERGE_TIER)


## Stari saveovi: ★3 iz Loot Bursta je išao samo u stash. Pri učitavanju dobija T3 (i NEW)
## u Albumu (1) svaki tip sa ★3 u stashu i (2) ★3 prethodne sezone svake otključane
## besplatne sezone — otključavanje troši 20 tih ★3, pa ih je igrač sigurno imao, čak i
## ako su potrošeni (npr. Crystal Peony za Lantern Meadow). Vraća true ako je nešto popravljeno.
func _repair_album_from_stash() -> bool:
	var owned: Array[String] = []
	for type_id in garden_crystal_stash:
		if int(garden_crystal_stash[type_id]) > 0:
			owned.append(str(type_id))
	for sid in unlocked_seasons:
		var prev := previous_free_id_for(sid)
		if not prev.is_empty():
			var star3 := star3_type_id_for_season(prev)
			if not star3.is_empty():
				owned.append(star3)
	var fixed := false
	for type_id in owned:
		if int(collection_kept_tiers.get(type_id, 0)) < MAX_MERGE_TIER:
			record_star3_in_album(type_id)
			fixed = true
	return fixed


## P11-C: cvijeće AKTIVNE sezone — broj u headeru (i let nagrade prema njemu).
func get_garden_crystal_total() -> int:
	return sum_seed_bag(active_season_stash())


func format_garden_crystal_stash_label() -> String:
	return crystal_stash_domain.format_label()


func first_garden_crystal_type() -> String:
	return crystal_stash_domain.first_type()


# --- Build 21 (P10 / 10b + g4): Recommended / Not recommended to sell ---

## Rezerva po vrsti (sljedeći nivo boostova svih otključanih sezona + ★3 sljedeće sezone).
func flower_reserve_map() -> Dictionary:
	return flower_extra_domain.reserve_map()


func flower_extra(type_id: String) -> int:
	return flower_extra_domain.extra(type_id)


func flower_kept(type_id: String) -> int:
	return flower_extra_domain.kept(type_id)


func flower_extra_entries() -> Array[Dictionary]:
	return flower_extra_domain.extra_entries()


func flower_kept_entries() -> Array[Dictionary]:
	return flower_extra_domain.kept_entries()


## {coins, flowers, kinds} — šta bi Sell all extra donio.
func flower_extra_totals() -> Dictionary:
	return flower_extra_domain.extra_totals()


## Sell all extra: sav višak u coine; rezerva i Seeds ostaju. Vraća {coins, flowers, kinds}.
func sell_all_flower_extra(save: bool = true) -> Dictionary:
	var res := flower_extra_domain.sell_all()
	if int(res.get("flowers", 0)) > 0:
		_daily_goals_note(DailyGoalsScript.SELL, int(res.get("flowers", 0)))
	if save and int(res.get("flowers", 0)) > 0:
		save_player_save_soon()
	return res


## Crvena tačka na tabu Flowers i na Campu u footeru: postoji višak koji igrač još nije vidio.
func has_new_flower_extra() -> bool:
	return flower_extra_domain.has_new()


## Igrač je vidio Flowers: trenutni višak je „viđen" (snima se s prvim sljedećim saveom).
func mark_flower_extra_seen() -> void:
	if flower_extra_domain.mark_seen():
		save_player_save_soon()


func exchange_garden_crystal(type_id: String = "", save: bool = true) -> bool:
	if type_id.is_empty():
		type_id = first_garden_crystal_type()
	if type_id.is_empty():
		return false
	if not crystal_stash_domain.take_one(type_id):
		return false
	_add_coins(crystal_exchange_coins_for_type(type_id), "camp")
	note_analytics("camp_sale", {"flowers": 1, "seeds": 0})
	_daily_goals_note(DailyGoalsScript.SELL, 1)
	if save:
		save_player_save()
	return true


## P11-C: sjeme AKTIVNE sezone (header, brojač vreće i vrata Arene).
func sum_seed_bag_only() -> int:
	return sum_seed_bag(active_season_bag())


## Sve sezone zajedno (save, razvojni alati).
func sum_seed_bag_all() -> int:
	return seed_bag_domain.sum()


## Cijeli stog ulazi samo ako ga ima >= 4. Sitni stogovi daju 0. P11-C: samo aktivna sezona.
func mergeable_seed_count() -> int:
	var counts: Array = []
	var bag := active_season_bag()
	for type_id in bag:
		counts.append(int(bag[type_id]))
	return UiCamp.gate_count(counts)


func arena_gate_open() -> bool:
	return mergeable_seed_count() >= arena_gate_min()


## Build 21 (10h T7): vrata Arene — 8 dok prvi spoj nije urađen, poslije 50 (UiCamp.gate_min).
func arena_gate_min() -> int:
	return UiCamp.gate_min(tutorial.merged)


## Ekran plijena: vrata Arene kad plijen ovog runa (još nije u vreći) uđe u vreću.
func arena_gate_open_with_loot() -> bool:
	var bag := active_season_bag()
	for type_id in last_seed_bag:
		if in_active_season(str(type_id)):
			bag[type_id] = int(bag.get(type_id, 0)) + int(last_seed_bag[type_id])
	var counts: Array = []
	for type_id in bag:
		counts.append(int(bag[type_id]))
	return UiCamp.gate_count(counts) >= arena_gate_min()


func get_bag_preview_types(limit: int = 3) -> Array[String]:
	var priority := get_bag_types_by_pour_priority()
	if priority.is_empty():
		return []
	var out: Array[String] = []
	for type_id in priority:
		out.append(type_id)
		if out.size() >= limit:
			break
	return out


func spawn_arena_chips_from_bag() -> Array:
	# Legacy — koristi pull_seeds_to_arena iz kontrolera.
	return pull_seeds_to_arena(ARENA_MAX_CHIPS)


## `count_activity` false = Auto Merge boost (RET-01 broji samo igračeve spojeve; boost-auto-merge.md § 7).
func try_merge_arena_chips(chip_a: int, chip_b: int, chip_data: Dictionary, count_activity: bool = true) -> Dictionary:
	var result := arena_domain.try_merge_chips(chip_a, chip_b, chip_data)
	if bool(result.get("ok", false)) and count_activity and _activity_timer != null:
		activity.note_merge(_today_key(), int(Time.get_unix_time_from_system()))
	return result


## Resolve one arena leftover chip. Never silently drops T2+ (Bug-016).
## Returns: bagged | crystal | recycled | skipped
func resolve_arena_leftover_bloom(type_id: String, tier: int) -> String:
	return arena_domain.resolve_leftover_bloom(type_id, tier)


func commit_arena_chips_to_bag(chip_data: Dictionary) -> Dictionary:
	return arena_domain.commit_chips_to_bag(chip_data)


## Facade forwards to Cosmetics/Boosters (Stage 3) — names/signatures kept
## identical to before extraction so external call sites don't change.
func owns_cosmetic(cosmetic_id: String) -> bool:
	return cosmetics.owns(cosmetic_id)


func is_cosmetic_equipped(cosmetic_id: String) -> bool:
	return cosmetics.is_equipped(cosmetic_id)


func get_equipped_cosmetic(slot: String) -> String:
	return cosmetics.get_equipped(slot)


func buy_cosmetic_with_coins(cosmetic_id: String) -> String:
	return cosmetics.buy_with_coins(cosmetic_id)


func equip_cosmetic(cosmetic_id: String) -> bool:
	return cosmetics.equip(cosmetic_id)


func get_cosmetic_shop_entries() -> Array[Dictionary]:
	return cosmetics.shop_entries()


func unequip_cosmetic(slot: String) -> bool:
	return cosmetics.unequip(slot)


## IAP kozmetika (Sir Pip): `wear` = prava kupovina (obuče se odmah), restore = samo vlasništvo.
func grant_iap_cosmetic(cosmetic_id: String, wear: bool) -> void:
	cosmetics.grant_iap(cosmetic_id, wear)


func revoke_iap_cosmetics() -> void:
	cosmetics.revoke_iap()


## Ormar: primijeni sve izbore odjednom (jedan save) — vraća promijenjene slotove.
func apply_wardrobe(pending: Dictionary) -> Array:
	return cosmetics.apply_wardrobe(pending)


## Trail v2 — API za Looks i Garderobu (prekidač On / Off po ukrasu; trail-ukrasi-v2.md § 4).
## false = ništa se nije promijenilo (nije tvoj, nije Trail ili je već tako).
func set_trail_enabled(item_id: String, on: bool) -> bool:
	return cosmetics.set_trail_enabled(item_id, on)


## Uključeni ukrasi uz stazu (svi sezona), redom uključivanja.
func get_enabled_trail_ids() -> Array[String]:
	return cosmetics.enabled_trail_ids()


func is_trail_enabled(item_id: String) -> bool:
	return cosmetics.is_trail_enabled(item_id)


## Sezona ukrasa ("" = opšti, vidi se u svakoj sezoni).
func trail_season_of(item_id: String) -> String:
	return CosmeticCatalog.get_item_season(item_id)


## Uključeni ukrasi koji se vide u runu sezone `season_id` (opšti + ukrasi te sezone).
func trail_ids_for_run(season_id: String) -> Array[String]:
	return RunTrailDecor.eligible_ids(cosmetics.enabled_trail_ids(), season_id)


## Shop / Looks (N-70): "" = stvar se smije kupiti; inače tekst za karticu umjesto cijene
## („Unlock Frost Orchard first.“ — sezonski ukras sezone koju igrač nema). Isti tekst vrati i kupovina.
func cosmetic_locked_reason(item_id: String) -> String:
	return cosmetics.locked_reason(item_id)


## Shop / Looks: prodaje se za coine, nije tvoja i nije zaključana (coine ne gleda).
func is_cosmetic_for_sale(item_id: String) -> bool:
	return cosmetics.is_for_sale(item_id)


## Poruka o izbačenim ukrasima i povratu coina — jednom (Home je pokaže), pa "".
func poll_trail_refund_notice() -> String:
	return cosmetics.poll_refund_notice()


func get_booster_count(booster_id: String) -> int:
	return boosters.count(booster_id)


## Loot Burst cilj za Shop: {next, from, flower, have, need, add} ili {}.
func get_loot_burst_target() -> Dictionary:
	return boosters.loot_target()


func can_buy_loot_burst() -> bool:
	return boosters.can_buy_loot_burst()


func has_granted_purchase_token(token: String) -> bool:
	return not token.is_empty() and granted_purchase_tokens.has(token)


## Ne snima sam — pozivalac (IAP) snima odmah nakon granta.
func record_granted_purchase_token(token: String) -> void:
	if token.is_empty() or granted_purchase_tokens.has(token):
		return
	granted_purchase_tokens.append(token)


## Starter Pack sadržaj (MonetizationConfig): coini, Pip Blossom (ako nije tvoj, odmah se
## nosi kad je slot prazan) i po 10 sjemenki prvih 5 tipova — bez limita vreće (plaćeno).
func grant_starter_pack() -> void:
	starter_pack_owned = true
	wallet_coins += MonetizationConfig.STARTER_PACK_COINS
	_note_coins(MonetizationConfig.STARTER_PACK_COINS, "other")
	var skin := MonetizationConfig.STARTER_PACK_COSMETIC
	if not cosmetics.owns(skin):
		cosmetics.owned[skin] = true
		if cosmetics.get_equipped(CosmeticCatalog.get_slot(skin)).is_empty():
			cosmetics.equipped[CosmeticCatalog.get_slot(skin)] = skin
			cosmetics_changed.emit([CosmeticCatalog.get_slot(skin)])
	for type_id in MonetizationConfig.STARTER_PACK_SEED_TYPES:
		add_seeds_to_bag_unbounded(type_id, MonetizationConfig.STARTER_PACK_SEEDS_EACH)
	save_player_save()
