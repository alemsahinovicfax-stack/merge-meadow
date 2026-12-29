## Q-09 (QA kritičar, sljedeći build): red tabova Ormara koji stane se raširi do STAGE.x, ali svaki tab zadrži
## prirodnu širinu (tekst + razmak). Ranije su svi bili iste širine, pa je najširi („Meadow") dodirivao ivicu.
extends GutTest


func _sum(ws: Array) -> float:
	var s := 0.0
	for w in ws:
		s += float(w)
	return s


func test_each_tab_keeps_its_natural_width() -> void:
	var widths: Array = [180, 320, 200, 190]
	assert_true(UiWardrobe.tabs_fill(widths), "fits in one row")
	var ws := UiWardrobe.tab_fill_widths(widths)
	assert_eq(ws.size(), widths.size())
	for i in widths.size():
		assert_true(ws[i] >= float(widths[i]), "tab %d: %.0f ≥ natural %d" % [i, ws[i], widths[i]])
	var row := _sum(ws) + float(UiWardrobe.TAB_GAP * (widths.size() - 1))
	assert_true(row <= float(UiWardrobe.STAGE.x), "row %.0f stays inside %d" % [row, UiWardrobe.STAGE.x])
	assert_true(row >= float(UiWardrobe.STAGE.x - widths.size()), "row still fills the width (%.0f)" % row)
	assert_almost_eq(ws[1] - ws[0], float(widths[1] - widths[0]), 1.0, "extra is shared equally")


func test_old_equal_widths_would_squeeze_the_widest() -> void:
	# Ono što je bilo: (STAGE − razmaci) / n. Najširi tab je tada uži od svog teksta.
	var widths: Array = [180, 320, 200, 190]
	var n := widths.size()
	var equal := (float(UiWardrobe.STAGE.x) - float(UiWardrobe.TAB_GAP * (n - 1))) / float(n)
	assert_lt(equal, 320.0, "precondition: the equal share is narrower than the widest tab")
	assert_true(UiWardrobe.tab_fill_widths(widths)[1] >= 320.0, "the widest keeps its width now")


func test_no_extra_when_the_row_is_exactly_full() -> void:
	var n := 3
	var each := int((UiWardrobe.STAGE.x - UiWardrobe.TAB_GAP * (n - 1)) / n)
	var widths: Array = [each, each, each]
	var ws := UiWardrobe.tab_fill_widths(widths)
	for w in ws:
		assert_true(absf(w - float(each)) <= 1.0, "%.0f ≈ %d" % [w, each])
