extends RefCounted

## Tanki adapter na Poing AdMob plugin (v5.1.0): UMP pristanak → MobileAds → jedna rewarded +
## jedna interstitial reklama u memoriji. AdManager ga učitava samo na Androidu s pluginom
## (load() po putanji), pa desktop i smoke testovi nikad ne diraju plugin klase.
## Isti API ima lažni backend u test_ad_manager.gd.

var _rewarded: RewardedAd = null
var _interstitial: InterstitialAd = null
var _rewarded_loading: bool = false
var _interstitial_loading: bool = false
## Ko je tražio reklamu dok se već učitavala — svi dobiju isti rezultat.
var _rewarded_waiters: Array[Callable] = []
var _interstitial_waiters: Array[Callable] = []
## Callable referenca drži loadere žive dok plugin ne javi rezultat.
var _loaders: Array = []
## Build 21 (10h T12): Googleov prozor za pristanak (UMP) je na ekranu — vodič čeka (GuideHub).
var form_open: bool = false
## Build 21 (10d): start radi (UMP / init) — AdManager.retry_start ne pokreće drugi.
var starting: bool = false
## MobileAds.initialize samo jednom po pokretanju igre (ponovni start = samo UMP).
var _initialized: bool = false
## Build 21 (10d): zadnja greška po formatu ("rewarded" / "interstitial" / "consent") —
## {"code": int, "msg": String, "at": unix}. AdManager iz nje pravi razlog i red za Your stats.
var last_error: Dictionary = {}
## Build 23 (T16): Googleov prozor za pristanak je bio prikazan u ovom startu.
var form_shown: bool = false
## Build 23 (analitika v2): on_paid(format, value_micros, currency, precision) — AdMob paid event.
var _paid_listener: Callable = Callable()


## on_done(can_request_ads: bool). debug_eea = test forma kao da je igrač u EU (samo debug build).
func start(debug_eea: bool, on_done: Callable) -> void:
	starting = true
	var user_done := on_done
	on_done = func(ok: bool) -> void:
		starting = false
		user_done.call(ok)
	var params := ConsentRequestParameters.new()
	params.tag_for_under_age_of_consent = false
	if debug_eea:
		var debug := ConsentDebugSettings.new()
		debug.debug_geography = DebugGeography.Values.EEA
		params.consent_debug_settings = debug
	UserMessagingPlatform.consent_information.update(
		params,
		func() -> void: _on_consent_info_updated(on_done),
		func(error: FormError) -> void:
			# Bez mreže: Google dozvoljava reklame ako je pristanak ranije već dat (keš UMP-a).
			push_warning("AdMob UMP update failed: %s" % (error.message if error else "unknown"))
			_note_error("consent", error.error_code if error else -1, error.message if error else "unknown")
			_initialize_ads(on_done)
	)


func _on_consent_info_updated(on_done: Callable) -> void:
	var info := UserMessagingPlatform.consent_information
	if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(
			func(form: ConsentForm) -> void:
				form_open = true
				form_shown = true
				form.show(func(_error: FormError) -> void:
					form_open = false
					_initialize_ads(on_done)),
			func(error: FormError) -> void:
				push_warning("AdMob consent form failed: %s" % (error.message if error else "unknown"))
				_note_error("consent", error.error_code if error else -1, error.message if error else "unknown")
				_initialize_ads(on_done)
		)
		return
	_initialize_ads(on_done)


func can_request_ads() -> bool:
	var status := UserMessagingPlatform.consent_information.get_consent_status()
	return status == ConsentInformation.ConsentStatus.NOT_REQUIRED \
		or status == ConsentInformation.ConsentStatus.OBTAINED


## Build 23 (T16): not_required (van EU / UK / CH), obtained (igrač je odgovorio), required (prozor
## nije odgovoren), unknown (UMP nije stigao).
func consent_outcome() -> String:
	match UserMessagingPlatform.consent_information.get_consent_status():
		ConsentInformation.ConsentStatus.NOT_REQUIRED:
			return "not_required"
		ConsentInformation.ConsentStatus.OBTAINED:
			return "obtained"
		ConsentInformation.ConsentStatus.REQUIRED:
			return "required"
	return "unknown"


## Build 23: AdManager prima paid event svake prikazane reklame (AdValue iz Poing plugina 5.1.0).
func set_paid_listener(listener: Callable) -> void:
	_paid_listener = listener


func _emit_paid(format: String, value: AdValue) -> void:
	if value == null or not _paid_listener.is_valid():
		return
	_paid_listener.call(format, value.value_micros, value.currency_code, value.precision)


## Za Your stats: "OK" (smije), "required" (EU, nema odgovora), "unknown" (UMP nije stigao).
func consent_label() -> String:
	match UserMessagingPlatform.consent_information.get_consent_status():
		ConsentInformation.ConsentStatus.NOT_REQUIRED, ConsentInformation.ConsentStatus.OBTAINED:
			return "OK"
		ConsentInformation.ConsentStatus.REQUIRED:
			return "required"
	return "unknown"


func _note_error(kind: String, code: int, msg: String) -> void:
	last_error[kind] = {"code": code, "msg": msg, "at": int(Time.get_unix_time_from_system())}


func _initialize_ads(on_done: Callable) -> void:
	if not can_request_ads():
		on_done.call(false)
		return
	if _initialized:
		on_done.call(true)
		return
	var config := RequestConfiguration.new()
	# Ciljna publika 13+. Build 21 (10d): G → PG — odluka vlasnika 2026-12-18 („više reklama i više
	# zarade“); PG = opća publika uz roditeljski nadzor, bez sadržaja za odrasle (T / MA ostaju van).
	# Politika privatnosti § 3 kaže isto.
	config.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_PG
	config.tag_for_under_age_of_consent = RequestConfiguration.TagForUnderAgeOfConsent.FALSE
	MobileAds.set_request_configuration(config)
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_initialized = true
		on_done.call(true)
	MobileAds.initialize(listener)


func privacy_options_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_privacy_options(on_closed: Callable) -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_error: FormError) -> void: on_closed.call())


func reset_consent() -> void:
	UserMessagingPlatform.consent_information.reset()


# --- Rewarded ---

func has_rewarded() -> bool:
	return _rewarded != null


func load_rewarded(unit_id: String, on_done: Callable) -> void:
	if _rewarded != null:
		on_done.call(true)
		return
	_rewarded_waiters.append(on_done)
	if _rewarded_loading:
		return
	_rewarded_loading = true
	var loader := RewardedAdLoader.new()
	_loaders.append(loader)
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_rewarded_loading = false
		_loaders.erase(loader)
		ad.on_ad_paid = func(value: AdValue) -> void: _emit_paid("rewarded", value)
		_rewarded = ad
		last_error.erase("rewarded")
		_notify(_rewarded_waiters, true)
	cb.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		_rewarded_loading = false
		_loaders.erase(loader)
		push_warning("AdMob rewarded load failed: %s" % (error.message if error else "unknown"))
		_note_error("rewarded", error.code if error else -1, error.message if error else "unknown")
		_notify(_rewarded_waiters, false)
	loader.load(unit_id, AdRequest.new(), cb)


func _notify(waiters: Array[Callable], ok: bool) -> void:
	var pending := waiters.duplicate()
	waiters.clear()
	for cb in pending:
		(cb as Callable).call(ok)


## on_earned() kad igrač odgleda; on_closed() kad se reklama zatvori; on_failed() ako se ne prikaže.
func show_rewarded(on_earned: Callable, on_closed: Callable, on_failed: Callable) -> void:
	var ad := _rewarded
	_rewarded = null
	if ad == null:
		on_failed.call()
		return
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = func() -> void:
		ad.destroy()
		on_closed.call()
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		ad.destroy()
		on_failed.call()
	var reward := OnUserEarnedRewardListener.new()
	reward.on_user_earned_reward = func(_item: RewardedItem) -> void: on_earned.call()
	ad.show(reward)


# --- Interstitial ---

func has_interstitial() -> bool:
	return _interstitial != null


func load_interstitial(unit_id: String, on_done: Callable) -> void:
	if _interstitial != null:
		on_done.call(true)
		return
	_interstitial_waiters.append(on_done)
	if _interstitial_loading:
		return
	_interstitial_loading = true
	var loader := InterstitialAdLoader.new()
	_loaders.append(loader)
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_interstitial_loading = false
		_loaders.erase(loader)
		ad.on_ad_paid = func(value: AdValue) -> void: _emit_paid("interstitial", value)
		_interstitial = ad
		last_error.erase("interstitial")
		_notify(_interstitial_waiters, true)
	cb.on_ad_failed_to_load = func(error: LoadAdError) -> void:
		_interstitial_loading = false
		_loaders.erase(loader)
		push_warning("AdMob interstitial load failed: %s" % (error.message if error else "unknown"))
		_note_error("interstitial", error.code if error else -1, error.message if error else "unknown")
		_notify(_interstitial_waiters, false)
	loader.load(unit_id, AdRequest.new(), cb)


## on_closed() i kad se zatvori i kad se ne uspije prikazati — Retry ide dalje u oba slučaja.
func show_interstitial(on_closed: Callable) -> void:
	var ad := _interstitial
	_interstitial = null
	if ad == null:
		on_closed.call()
		return
	ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = func() -> void:
		ad.destroy()
		on_closed.call()
	ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		ad.destroy()
		on_closed.call()
	ad.show()
