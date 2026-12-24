## Build 22 P13 — reflektor vodiča ima zaobljene uglove (vlasnik: „da to ukazivanje ima zakrivljene
## uglove a ne samo da bude flat kvadrat"). GuideOverlay.hole_radius: izrez, sjaj i obrub dijele
## radijus; mali cilj je krug / pilula, veći zaobljen pravougaonik koji ne reže ugao cilja, `round`
## uvijek krug / pilula, `radius` (par sjemenki) koncentričan s jednom sjemenkom. Slike:
## guide_smoke s MM_OUT na 16:9 / 20:9 / 21:9 (docs/06-production/build-22/P13-slike).
extends GutTest


func _grown(w: float, h: float) -> Rect2:
	return Rect2(100, 100, w, h).grow(GuideOverlay.HOLE_PAD)


func test_every_spotlight_is_rounded() -> void:
	for sz in [Vector2(60, 60), Vector2(200, 120), Vector2(1040, 900), Vector2(1080, 150)]:
		var h := _grown(sz.x, sz.y)
		var r := GuideOverlay.hole_radius(h)
		assert_gt(r, float(GuideOverlay.HOLE_R) - 0.01, "target %s: rounded (r %.1f)" % [sz, r])
		assert_lte(r, minf(h.size.x, h.size.y) * 0.5, "target %s: radius fits the hole" % sz)


func test_small_target_is_a_circle() -> void:
	var h := _grown(70, 70)
	assert_almost_eq(GuideOverlay.hole_radius(h), h.size.x * 0.5, 0.01, "small square target → circle")


func test_big_rectangle_never_loses_its_corner() -> void:
	# Ugao cilja (HOLE_PAD od ugla izreza) mora ostati unutar luka: (r − PAD)·√2 ≤ r.
	var h := _grown(600, 400)
	var r := GuideOverlay.hole_radius(h)
	var corner := h.position + Vector2(GuideOverlay.HOLE_PAD, GuideOverlay.HOLE_PAD)
	var arc_c := h.position + Vector2(r, r)
	assert_lte(corner.distance_to(arc_c), r + 0.01, "target corner stays inside the rounded hole")


func test_round_target_follows_its_size() -> void:
	var small := _grown(180, 180)
	var big := _grown(400, 340)
	assert_almost_eq(GuideOverlay.hole_radius(small, true), small.size.x * 0.5, 0.01)
	assert_almost_eq(GuideOverlay.hole_radius(big, true), big.size.y * 0.5, 0.01, "pill: half of the short side")
	assert_gt(GuideOverlay.hole_radius(big, true), GuideOverlay.hole_radius(small, true), "radius grows with the target")


func test_seed_pair_corner_is_concentric_with_a_seed() -> void:
	var seed_r := 70.0
	var h := _grown(140 + 160, 140 + 120)  # dvije sjemenke ukoso
	var r := GuideOverlay.hole_radius(h, false, seed_r)
	assert_almost_eq(r, seed_r + GuideOverlay.HOLE_PAD, 0.01, "corner arc hugs the seed in that corner")
	# Sjemenka u uglu cijela je u izrezu (centar luka = centar sjemenke).
	var seed_c := h.position + Vector2(GuideOverlay.HOLE_PAD + seed_r, GuideOverlay.HOLE_PAD + seed_r)
	assert_almost_eq(seed_c.distance_to(h.position + Vector2(r, r)), 0.0, 0.01)


func test_outline_points_match_for_glow() -> void:
	var h := _grown(300, 200)
	var r := GuideOverlay.hole_radius(h)
	var d := GuideOverlay.corner_detail(r)
	var inner := GuideOverlay.rounded_outline(h, r, d)
	var outer := GuideOverlay.rounded_outline(h.grow(GuideOverlay.GLOW_W), r + GuideOverlay.GLOW_W, d)
	assert_eq(inner.size(), outer.size(), "glow strip pairs inner and outer points")
	assert_eq(inner.size(), 4 * (d + 1))
	for p in inner:
		assert_true(h.grow(0.5).has_point(p), "outline stays on the hole")
