extends RefCounted

## Build 23 (C3) — tačka na tabu Arena u donjem meniju: aktivna sezona ima najmanje
## UiCamp.GATE_MIN (50) sjemenki za spajanje. Isti sistem kao tab Home (build 22 P12,
## `home_news.gd`): gori dok se ne riješi (Arena uzme sjeme u rundu i u vreći ostane < 50), i dok
## je igrač u Areni. Plan: docs/06-production/build-23/male-stavke.md § C3.
## „Za spajanje" = GameState.mergeable_seed_count(): sjeme aktivne sezone u vreći, samo gomile od
## 4+ (isto što broji pilula „N / 50" u Areni). Hub zove `any()` jednom u sekundi i na svaku
## promjenu stranice / headera — jedno čitanje vreće aktivne sezone.
## Bez class_name (preload): nova globalna klasa traži osvježen keš klasa prije prvog pokretanja.


static func mergeable() -> int:
	return GameState.mergeable_seed_count()


static func any() -> bool:
	return mergeable() >= UiCamp.GATE_MIN
