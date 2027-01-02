class_name JournalFrameStyle
extends RefCounted

## Okvir Journala (slot `journal_frame`, spec Journala § 8): tačke koje okvir mijenja. Osnovna verzija
## = bez okvira iz Shopa. Vrijednosti su iz arta (`design/ui-redesign/art/journal/frames.json`,
## ui-capture 49bb679); igra ne čita design/, pa su prepisane ovdje. Okvir koji ovdje nema svoj red
## (npr. Festival Album iz builda 25) gradi se iz `look.frame` u cosmetics.json (`from_look`).
## Okvir mijenja samo knjigu: scene sezona, medaljoni, boje rijetkosti, kartice i hub ostaju isti.

const KEY_BASE := "base"

## Stavka iz cosmetics.json → ključ arta (book/corner_<ključ>, ribbon_<ključ>, …).
const ITEM_KEYS := {
	"journal_gold": "gold",
	"journal_pressed": "pressed",
	"journal_night": "night",
}

const FRAMES := {
	"base": {
		"paper": "#FFF8F0", "well": "#F3E6D3", "grain": "#EBDCC6",
		"band": "#E9DCC8", "band_edge": "#CBC2B6", "band_w": 0,
		"plaque": "#FBEDD7", "plaque_ink": "#2D3436", "plaque_edge": "#2D3436",
		"ribbon": "#FFB88C", "ornament": "", "active": "#FFB88C",
	},
	"gold": {
		"paper": "#FFF8F0", "well": "#F6E7C6", "grain": "#F0D892",
		"band": "#E8C44A", "band_edge": "#B8901E", "band_w": 16,
		"plaque": "#FFD56B", "plaque_ink": "#1A1A14", "plaque_edge": "#B8901E",
		"ribbon": "#E8C44A", "ornament": "", "active": "#E8C44A",
	},
	"pressed": {
		"paper": "#FFF7EE", "well": "#F8E3DC", "grain": "#F7C9D4",
		"band": "#F2B8C6", "band_edge": "#B8607A", "band_w": 16,
		"plaque": "#F7C9D4", "plaque_ink": "#2D3436", "plaque_edge": "#B8607A",
		"ribbon": "#F2899F", "ornament": "petals", "active": "#F2B8C6",
	},
	"night": {
		"paper": "#F7F4FF", "well": "#E4E2F6", "grain": "#C9CFEF",
		"band": "#3B5292", "band_edge": "#1B2650", "band_w": 16,
		"plaque": "#2F4277", "plaque_ink": "#FFF3C4", "plaque_edge": "#1B2650",
		"ribbon": "#FFD56B", "ornament": "stars", "active": "#3B5292",
	},
}

## Uvlaka sadržaja od ivice stranice: 12 CSS bez okvira, 13 s okvirom (traka + ivica).
const PAD := 32.0
const PAD_FRAMED := 35.0
const BAND_INSET := 11.0          # .jr-frame inset 4 CSS
const BAND_RADIUS := 53           # 20 CSS
const EDGE_W := 5.0               # 2 CSS ivice s obje strane trake
const ART_DIR := "res://assets/ui/redesign/journal/book/"
## Okviri čiji su dijelovi pečeni (journal.json); ostali (Golden) koriste osnovne dijelove u svojim bojama.
const BAKED := ["base", "pressed", "night"]

var key: String = KEY_BASE
var item_id: String = ""
var paper := Color("#FFF8F0")
## Udubljenje (paper_shade): segment, filteri, tierovi, brojke.
var well := Color("#F3E6D3")
var grain := Color("#EBDCC6")
var band := Color("#E9DCC8")
var band_edge := Color("#CBC2B6")
## Traka oko Journala u px igre (`.jr-frame`: 6 CSS = 16 px); 0 = osnovna verzija bez trake.
var band_w: float = 0.0
var plaque := Color("#FBEDD7")
var plaque_ink := Color("#2D3436")
var plaque_edge := Color("#2D3436")
var ribbon := Color("#FFB88C")
## AlbumOrnaments.kind ("" = bez ukrasa u uglovima).
var ornament: String = ""
## Podvlaka aktivnog segmenta i aktivni filter.
var active := Color("#FFB88C")


## Okvir koji igrač nosi (GameState / Ormar). "" = osnovna verzija.
static func for_item(id: String) -> JournalFrameStyle:
	if id.is_empty():
		return from_key(KEY_BASE)
	if ITEM_KEYS.has(id):
		var s := from_key(str(ITEM_KEYS[id]))
		s.item_id = id
		return s
	var look := CosmeticCatalog.get_album_frame(id)
	if look.is_empty():
		return from_key(KEY_BASE)
	var s2 := from_look(look, CosmeticCatalog.get_album_paper(id, Color("#FFF8F0")))
	s2.item_id = id
	s2.ornament = CosmeticCatalog.get_album_ornament(id)
	return s2


static func from_key(k: String) -> JournalFrameStyle:
	var s := JournalFrameStyle.new()
	var d: Dictionary = FRAMES.get(k, FRAMES[KEY_BASE])
	s.key = k if FRAMES.has(k) else KEY_BASE
	s.paper = Color(str(d["paper"]))
	s.well = Color(str(d["well"]))
	s.grain = Color(str(d["grain"]))
	s.band = Color(str(d["band"]))
	s.band_edge = Color(str(d["band_edge"]))
	s.band_w = float(d["band_w"])
	s.plaque = Color(str(d["plaque"]))
	s.plaque_ink = Color(str(d["plaque_ink"]))
	s.plaque_edge = Color(str(d["plaque_edge"]))
	s.ribbon = Color(str(d["ribbon"]))
	s.ornament = str(d["ornament"])
	s.active = Color(str(d["active"]))
	return s


## Okvir bez reda u FRAMES (novi izgled iz Shopa): boje iz `look.frame`, papir iz `look.paper`.
## Crteži (uglovi, traka-oznaka) su osnovni dok okvir ne dobije svoj art.
static func from_look(frame: Dictionary, paper_color: Color) -> JournalFrameStyle:
	var s := from_key(KEY_BASE)
	s.key = KEY_BASE
	s.paper = paper_color
	s.well = paper_color.darkened(0.06)
	s.band = Color(str(frame.get("color", "#E9DCC8")))
	s.band_edge = Color(str(frame.get("edge", s.band.darkened(0.3).to_html(false))))
	s.band_w = 16.0
	s.plaque = Color(str(frame.get("plaque", s.band.lightened(0.35).to_html(false))))
	s.plaque_ink = Color(str(frame.get("plaque_ink", "#2D3436")))
	s.plaque_edge = s.band_edge
	s.ribbon = s.band
	s.active = s.band
	return s


func is_base() -> bool:
	return item_id.is_empty()


func pad() -> float:
	return PAD if band_w <= 0.0 else PAD_FRAMED


## Ključ pečenih dijelova (ugao, traka-oznaka, ukras): sopstveni ako je pečen, inače osnovni.
func art_key() -> String:
	return key if key in BAKED else KEY_BASE


func corner_path() -> String:
	return ART_DIR + "corner_%s.png" % art_key()


func ribbon_path() -> String:
	return ART_DIR + "ribbon_%s.png" % art_key()


func divider_path() -> String:
	return "res://assets/ui/redesign/journal/dividers/divider_flourish_%s.png" % art_key()


## Pločica naslova je tamna (Night Sky): tekst i ikone na njoj su svijetli.
func plaque_is_dark() -> bool:
	return plaque.get_luminance() < 0.4
