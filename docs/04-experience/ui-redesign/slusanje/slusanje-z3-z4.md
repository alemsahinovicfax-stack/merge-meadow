---
type: iskustvo
status: aktivan
milestone: M8
tags: [zvuk, slusanje, audio, odluke, build-24]
povezano:
  - pitanja-zvuk-pokret-fps
  - zvuk-audit-b24
  - slusanje
  - greske-katalog
ai_sažetak: "Fajlovi za slušanje pitanja Z3 (rafal prekida fanfaru) i Z4 (rafal coina): 5 M4A fajlova iz offline miksa s pravilima AudioManagera, šta slušati, izmjereni vrh i LUFS. Obje izmjene su spremne na grani claude/audio-z3-z4, pa odgovor Z3: A / Z4: C znači samo spajanje grane."
---

# Slušanje: Z3 i Z4

Roditelj: [[04-experience/_index|Iskustvo]] · pitanja: [[pitanja-zvuk-pokret-fps]] (Z3, Z4) · audit i A/B:
[[zvuk-audit-b24]] § 9.

Ovdje je pet kratkih fajlova (7–8 s, M4A, 114–134 KB). Napravljeni su offline, iz istih zvukova kao u igri i
po istim pravilima kao AudioManager: cooldown, najviše glasova po zvuku, 12 glasova ukupno, lanac tona,
nasumičan pitch i jačina iz kataloga. Ispod svira tema Country Bloom (Home) na jačini kao u igri (Music 80,
SFX 100). Fanfara stiša muziku kao u igri, a na izlazu je isti limiter. Godot ovdje nije puštao zvuk.

Slušaj na slušalicama ili na telefonu, sve fajlove na istoj jačini.

**Kako odgovoriti:** „Z3: A” i „Z4: C” znači spojiti granu `claude/audio-z3-z4`. Obje izmjene su već tamo,
svaka u svom commitu. Za drugi odgovor vidi § Drugi odgovori.

## Z3 · Fanfara i rafal od 12 glasova

Scena se u fajlu ponovi dva puta. Prvo zasvira fanfara (u 0,6 s `unlock`, u 4,3 s `purchase_ok`), a 0,25 s
kasnije krene rafal nagrade: otkucaji berbe, coini, spajanja, sjemenke i tapovi. Rafal zauzme svih 12 glasova.

| Fajl | Opcija | Šta slušati |
|---|---|---|
| [[z3_b_danas.m4a]] | **B**: ostaviti (danas) | Fanfara se prekine 0,4 s poslije početka (u ~1,0 s i ~4,7 s), čim se bazen napuni. Ostatak fanfare se ne čuje. |
| [[z3_a_zastita_fanfare.m4a]] | **A**: zaštititi fanfaru (preporuka) | Fanfara traje do kraja (1,5 s). Umjesto nje se malo ranije prekinu kratki coini i spajanja, a rafal zvuči skoro isto. |

![[z3_b_danas.m4a]]
![[z3_a_zastita_fanfare.m4a]]

## Z4 · Rafal coina pored fanfare

Scena: u 0,6 s svira fanfara `unlock` sama, kao mjera. U 2,8 s ide rafal od 16 coina svakih 40 ms, sam, a ton
raste. U 4,6 s opet fanfara, a 0,25 s kasnije isti rafal coina (nagrada, pa coini dolete).

| Fajl | Opcija | Šta slušati |
|---|---|---|
| [[z4_a_danas.m4a]] | **A**: ostaviti (danas) | Rafal coina (2,8 s) je jasno glasniji od fanfare prije njega. U trećem dijelu coini nadjačaju fanfaru. |
| [[z4_b_najvise_2_coina.m4a]] | **B**: najviše 2 coina zajedno | Rafal je tiši i tanji: svaki coin se prekine poslije ~80 ms, pa je manje zvonjave. |
| [[z4_c_minus_2db_po_coinu.m4a]] | **C**: svaki dodatni coin 2 dB tiši (preporuka) | Rafal je gust kao danas (4 glasa, ton raste), ali je glasan otprilike kao fanfara. U trećem dijelu se čuju oboje. |

![[z4_a_danas.m4a]]
![[z4_b_najvise_2_coina.m4a]]
![[z4_c_minus_2db_po_coinu.m4a]]

## Izmjereno

LUFS je mjeren na mono fajlu (ffmpeg `ebur128`). [[slusanje]] (Z1, Z2, S2, L1, J3, B1, grana
`claude/redesign-sfx-dc426e`) mjeri „dual mono” kao snimak iz igre, što daje +3 LU. Za poređenje s tim
brojevima dodaj 3 na LUFS ovdje. Vrh i true peak se ne mijenjaju.

**Cijeli fajl** (efekti + muzika, poslije limitera, WAV prije AAC-a):

| Fajl | Vrh (dBFS) | True peak (dBTP) | LUFS-I | Najglasniji momentary (LUFS) | Limiter reže |
|---|---:|---:|---:|---:|---:|
| `z3_b_danas` | −1,0 | −0,7 | −14,0 | −10,7 | do 1,8 dB |
| `z3_a_zastita_fanfare` | −1,0 | −0,9 | −13,8 | −10,5 | do 2,1 dB |
| `z4_a_danas` | −1,0 | −1,0 | −17,6 | −11,4 | do 0,2 dB |
| `z4_b_najvise_2_coina` | −2,4 | −2,4 | −18,6 | −12,6 | 0 |
| `z4_c_minus_2db_po_coinu` | −2,1 | −2,1 | −20,4 | −13,9 | 0 |

- **Z3** ne mijenja glasnoću: A je 0,2 LU glasniji jer fanfara traje do kraja. Rafal od 12 glasova je
  vještački glasan, glasniji od bilo čega u običnoj igri. Prije limitera vrh efekata ide do +0,8 / +1,0 dBFS,
  pa limiter radi u oba fajla.

**Z4 po dijelovima** (samo efekti, bez muzike). U ćeliji je mjera generatora (najglasnijih 150 ms, dBFS), pa
najglasniji momentary (LUFS):

| Dio | A danas | B najviše 2 | C −2 dB po coinu |
|---|---:|---:|---:|
| Fanfara sama (`unlock`) | −15,0 / −16,8 | −15,0 / −16,8 | −15,0 / −16,8 |
| Rafal coina sam | −11,5 / −12,7 | −13,5 / −14,3 | −15,2 / −17,7 |
| **Rafal prema fanfari** | **+3,5 / +4,1** | **+1,5 / +2,5** | **−0,2 / −0,9** |
| Vrh rafala (dBFS) | −4,7 | −9,1 | −7,6 |
| Fanfara + rafal zajedno | −10,2 / −11,3 | −11,7 / −12,7 | −11,7 / −13,9 |

Nasumičan pitch malo mijenja zbir, pa je rafal coina izmjeren i u 24 nasumična pokretanja. Prema fanfari
(−15,0): A +3,0 dB (najviše +4,2), B +1,2 dB (najviše +1,8), C −0,1 dB (najviše 0,0).

> **Ispravka audita.** Audit je za rafal coina dao „~6,5 dB iznad fanfare”. To važi samo kad svi coini imaju
> isti ton. Igra svakom coinu daje malo drugi ton (±1 %), pa je stvarna razlika ~3 dB, a najviše ~4 dB
> ([[greske-katalog]] #214). C je i dalje jedina opcija u kojoj je rafal glasan kao fanfara.

## Drugi odgovori

- **Z3: B** (ostaviti) — ne spajati commit `cf6f5b7`. Z4 commit ne zavisi od njega.
- **Z4: A** (ostaviti) — ne spajati commit `4e85940`. Može se spojiti samo Z3.
- **Z4: B** (najviše 2 coina) — umjesto `4e85940` treba nova mala izmjena: u `scripts/audio/sfx_gen.py` i
  `game/data/audio/sounds.json` staviti `max: 2` za `coin`, bez `stack_db`.

## Kako je napravljeno

`python scripts/audio/listen_z3_z4.py <ovaj folder> <scratch>`: skripta ponovi isti miks, a u scratch upiše WAV
mastere i `measure.json`. Treba joj numpy i ffmpeg.

- Efekti su iz izvornih WAV fajlova. Igra ih svira kao QOA, a razlika se pri ovoj glasnoći ne čuje.
- Prekinut glas utihne za 5 ms. Godot pri zaustavljanju radi kratak fade, ali njegova dužina ovdje nije
  mjerena.
- Muzika počinje od 20. sekunde teme i utiša se pred kraj fajla.
- Sve varijante imaju isti niz nasumičnih brojeva (pitch), pa se razlikuju samo po pravilu.
- U igri, a ne samo u ovom miksu, isto provjeravaju GUT (`test_audio_voices.gd`) i `audio_burst_bench.gd`
  ([[zvuk-audit-b24]] § 9).
