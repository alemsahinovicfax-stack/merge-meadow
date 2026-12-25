---
type: produkcija
status: aktivan
milestone: M8
tags: [produkcija, build-24, retention, notifikacije, android, privatnost]
povezano:
  - plan-build-22
  - G2-G4-dnevni-pokloni
  - P15-azuriranje
  - scope-i-granice
  - design-pillars
ai_sažetak: "G5: lokalni podsjetnici od Pipa (Android, WorkManager kroz naš plugin MeadowNotify) — samo uz pristanak, najviše 1 dnevno, nikad na dan kad je igrač igrao, topao ton bez FOMO-a; pitanje jednom (poslije dnevnog poklona, ne prvog dana), prekidač u Settings, odbijanje se poštuje; bez plugina ništa."
---

# G5 — lokalne notifikacije (podsjetnici od Pipa)

> Vlasnik 2026-12-25 (neprekidan rad, zadatak kroz glavnu sesiju): **G5 Lokalne notifikacije uz pristanak** iz [[plan-build-22]] (februar). Grana `claude/notifications` iz `claude/daily-streak-b30d57`, jer se poruke vežu za poklone iz [[G2-G4-dnevni-pokloni]].

## Šta igrač vidi

| Trenutak | Igrač vidi |
|---|---|
| Prvi dan (dan instalacije) | Ništa. Nikakvo pitanje, nikakva notifikacija. |
| Kasniji dan, zatvori prozor **Daily gift** | Jednom u životu igre: prozor **„Little reminders?“** s Pipovom glavom: „Pip can let you know when a gift is waiting. At most once a day, never on days you play.“ · **Yes, please** / **No thanks**. |
| Yes, please (Android 13+) | Androidov sistemski prozor za dozvolu. Dozvoli → podsjetnici uključeni. Odbij → isključeni, i igra više nikad sama ne pita. |
| Yes, please (Android 12 i stariji) | Uključeno odmah (dozvola ne postoji, notifikacije su uključene za aplikaciju). |
| No thanks | Isključeno; igra više ne pita. Može se uključiti u Settings. |
| Igrač izađe iz igre (uključeno) | Zakaže se: **sutra u 18:00** jedan podsjetnik, i **3. dan u 18:00** „Pip te čeka“ (isti prag kao G3). Kad uđe u igru, sve zakazano se briše (i već prikazana Pipova notifikacija). |
| Notifikacija | Sistem: mala ikonica cvijeta, naslov i jedan red teksta; tap otvara igru. |
| Settings → Gameplay | Red **Reminders** · „A gentle note from Pip, at most once a day“. Vidi se samo na Androidu (s pluginom). |

Tekstovi (engleski, kao ostatak igre; bez „don't miss“, „hurry“, „expires“, „streak“, bez brojeva i odbrojavanja):

| Kad | Naslov | Tekst |
|---|---|---|
| sutra, parni dan | Pip saved you a gift | Your daily gift is waiting in the meadow. |
| sutra, neparni dan | Your flowers are ready | Pip kept the meadow growing while you were away. |
| 3. dan | Pip is waiting for you | There's a little welcome-back gift in the meadow. |

Sve je istina u trenutku kad stigne: novi dan = novi dnevni poklon (G2) i Pipov poklon (G4), preko noći je cijelo polje spremno za berbu (FIX-TEL-9c), a poslije 3 dana Pip zaista drži poklon za povratak (G3).

## Zašto

- Retention: igrač koji zaboravi na igru dobije jedan nježan znak. Igra ima šta dati (poklon, polje), pa poruka nije prazna.
- Pillar 2 ([[design-pillars]]): ništa ne ističe, niz se ne gubi (G2), poruka ne prijeti gubitkom. Najviše dvije poruke po odsustvu (sutra i 3. dan), pa tišina do sljedeće igre.
- Publika ([[ciljana-publika]]): „previše push notifikacija“ je razlog za brisanje igre → opt-in, max 1 dnevno, prekidač.

## Pravila

1. **Pristanak (opt-in):** podsjetnici su isključeni dok igrač ne kaže „Yes, please“ (ili ih sam uključi u Settings).
2. **Pitanje jednom:** pokaže se samo ako je ispunjeno sve:
   - na uređaju postoji plugin (Android);
   - tutorijal je završen;
   - igrač je upravo zatvorio prozor dnevnog poklona;
   - danas nije dan prvog pokretanja (`first_launch_unix` je juče ili ranije);
   - igra nikad prije nije pitala.
   Pamti se da je pitala, šta god igrač odgovorio.
3. **Odbijanje se poštuje:** „No thanks“ ili odbijen sistemski prozor → isključeno, igra više nikad sama ne pita. Uključiti može samo igrač, u Settings.
4. **Najviše 1 dnevno, nikad na dan igre:** zakazuje se tek kad igrač izađe, i to za dane **poslije** današnjeg. Ulazak u igru briše sve zakazano. Dva zakazana podsjetnika su različitih dana (sutra i 3. dan).
5. **Ne smeta:** nema podsjetnika dok tutorijal nije gotov, kad je prekidač isključen, i kad Android ne dozvoljava notifikacije igri (igrač ih je isključio u sistemu).
6. **Settings prekidač:**
   - uključi, a Android dozvoljava → uključeno;
   - uključi, Android 13+ bez dozvole, a igrač je nije odbio → sistemski prozor;
   - uključi, a dozvola je ranije odbijena → otvore se Androidove postavke notifikacija za igru; na povratku, ako ih je dozvolio, prekidač je uključen;
   - isključi → isključeno, zakazano se briše.
7. **Bez plugina** (desktop, editor, testovi, iOS): ništa se ne zakazuje, nema pitanja, nema reda u Settings.

## Kako (kod)

| Dio | Fajl | Šta |
|---|---|---|
| Android plugin | `android-plugins/meadow_notify/` (novo, po uzoru na `play_app_update`) | Godot plugin v2 `MeadowNotify` u Javi: `are_enabled()`, `needs_permission()`, `request_permission()` → signal `permission_result(granted)`, `open_settings()`, `schedule(id, delay_sec, title, body)`, `cancel_all()`, `show_now(title, body)` (samo za ručni test). `ReminderWorker` (WorkManager) pravi kanal „Reminders“ i notifikaciju preko `NotificationCompat`; tap otvara igru. Ikonica je vektor u AAR-u. |
| Biblioteke | `build.gradle` + export plugin | samo `androidx.work:work-runtime:2.7.0` — **ista verzija koju AdMob već unosi u igru** (u APK-u builda 22 su WorkManagerovi servisi, `WAKE_LOCK` i `FOREGROUND_SERVICE`), pa se graf zavisnosti ne mijenja. `NotificationCompat` je u `androidx.core` (dolazi s WorkManagerom). |
| Manifest | AAR manifest | v2 meta-data + `android.permission.POST_NOTIFICATIONS` (jedina nova dozvola u igri) |
| Export | `game/addons/meadow_notify/` (novo) | `plugin.cfg`, `export_plugin.gd` (AAR + `work-runtime`), `bin/MeadowNotify-{release,debug}.aar` |
| Pravila | `game/scripts/economy/reminder_policy.gd` (`ReminderPolicy`, novo) | čista logika (GUT): plan podsjetnika iz datuma i stanja, odgode u sekundama, tekstovi, smije li pitati |
| Igra | `game/scripts/autoload/reminders.gd` (autoload `Reminders`, novo) | izlaz iz igre → zakaži; povratak → obriši; prozor „Little reminders?“ (CanvasLayer, kao P15); Settings put; stanje u `settings.cfg` |
| Postavke | `game/scripts/visual/ui_settings.gd` | ključevi `reminders`, `reminders_asked`, `reminders_denied` u `settings.cfg` (ne u saveu napretka); tekst reda |
| Settings | `game/scripts/ui/settings_screen.gd` | red Reminders u Gameplay (samo s pluginom) |
| Trenutak pitanja | `game/scripts/ui/main_menu.gd` | prozor poklona zatvoren → `Reminders.offer_after_gift()` |
| Vodič | `game/scripts/meta/meta_hub_controller.gd` | `is_notice_open` čeka i dok je pitanje otvoreno |

`game_state.gd` se **ne dira** (merge s G1).

## Testovi

- **GUT `test_reminders.gd`:**
  - plan: isključeno / tutorijal / sistem ne dozvoljava → ništa; uključeno → 2 podsjetnika (sutra 18:00 i 3. dan 18:00), nikad danas, nikad dva istog dana; odgode za izlaz u 09:00, 23:59 i 00:30;
  - tekstovi: bez riječi pritiska (`hurry`, `miss`, `expire`, `streak`, `last chance`, brojevi);
  - pitanje: prvi dan ne, drugi dan da, jednom; bez plugina ne; prije tutorijala ne;
  - autoload s lažnim pluginom: izlaz → `schedule` 2×, povratak → `cancel_all`; „Yes“ → dozvola dobijena → uključeno; odbijena → isključeno + `denied`, više ne pita; „No thanks“ → isključeno, ne pita; Settings: dozvoljeno → uključi; odbijeno ranije → `open_settings`, povratak s dozvolom → uključeno; isključi → `cancel_all`; Android ugasio notifikacije → ništa se ne zakazuje.
- **Smoke `reminders_smoke.gd`** (pravi hub, lažni plugin, pravi dodir): prvi dan poklon → nema pitanja; drugi dan poklon → zatvori → prozor „Little reminders?“ na 1080×1920, 1080×2400, 1440×1920 (panel na ekranu); tap „Yes, please“ → sistemski zahtjev → dozvola → uključeno; pauza aplikacije → 2 zakazana; povratak → obrisano; Settings red se vidi i prati stanje; bez plugina red ne postoji.
- Povezani: `daily_gift_smoke`, `settings_*` smokei, `guide_smoke` (sa `-Workers 1`).
- **APK export** (debug): Gradle prima AAR i `work-runtime:2.7.0` bez promjene postavki; u APK-u su `MeadowNotifyPlugin` i `ReminderWorker` (dex), `org.godotengine.plugin.v2.MeadowNotify` i `POST_NOTIFICATIONS` (manifest); WorkManager ostaje 2.7.0.

## Privatnost

- Lokalne notifikacije: zakazuje ih uređaj (WorkManager), nema servera, nema tokena, ništa ne izlazi s telefona.
- **Google Play Data safety: bez izmjene** — ne skuplja se i ne dijeli nijedan novi podatak.
- **Politika privatnosti: izmjena nije obavezna** (§ 2 već kaže da su postavke samo na uređaju). Predlog jedne rečenice za § 5 „What we do not collect“ (vlasnik objavljuje):
  > Reminders are local notifications that your device schedules by itself. If you turn them on, nothing is sent to us or to anyone else; you can turn them off any time in Settings or in your phone's settings.

  Gotov red za `privacy/index.html`, u listu ispod `<h2 id="notcollected">5. What we do not collect</h2>` (poslije reda „No precise location…“); izvor nacrta je `docs/05-technical/privacy-policy-draft.md`, objava ide kroz GitHub Pages na push u master:
  ```html
  <li>Reminders are local notifications that your device schedules by itself. If you turn them on, nothing is sent to us or to anyone else; you can turn them off any time in Settings or in your phone's settings.</li>
  ```
  Neobavezno, § 2 tabela, red „Game progress and settings“: `sound and vibration settings` → `sound, vibration and reminder settings`. Datum „Last updated“ se mijenja samo ako se objavi.
- Nova dozvola `POST_NOTIFICATIONS` ne traži deklaraciju u Play Consoleu.

## Rizici

- **Android 13+ dozvola** se može tražiti samo dvaput; poslije drugog odbijanja sistem prozor više ne pokaže → zato igra pita jednom, a Settings tada otvara sistemske postavke.
- **Doze / proizvođači** (Xiaomi, Huawei…) znaju odgoditi ili pojesti posao WorkManagera → podsjetnik stigne kasnije ili nikad; to je prihvatljivo (nije bitna stvar).
- **Ponovno pokretanje telefona:** WorkManager sam vraća zakazano (`RescheduleReceiver` je već u igri).
- **Vrijeme 18:00** je lokalno vrijeme pri izlasku; promjena vremenske zone pomjeri ga do par sati.
- **Testiranje pravog prikaza** traži emulator ili telefon (vidi Rezultati).

## Odluke za vlasnika

Nijedna ne blokira rad; urađeno po preporuci, svaka je jedna konstanta u `ReminderPolicy`.

1. **Kada:** sutra u **18:00** i 3. dan u **18:00**, pa ništa do sljedeće igre. Alternativa: samo sutra (1 po odsustvu).
2. **Tekstovi:** tri gornja. Engleski, kao igra.
3. **Kada pitati:** poslije zatvorenog dnevnog poklona, ne na dan instalacije, jednom.
4. **Default:** isključeno dok igrač ne pristane (opt-in i na Androidu 12 i starijem, gdje sistem ne pita).
5. **Analitika:** bez novih događaja (koliko igrača pristane) — može se dodati u analitiku v2 bez izmjene Data safety (Aptabase „app interactions“ već postoji).

## Rezultati (2026-12-25)

- **AAR:** `build.ps1` → BUILD SUCCESSFUL (2 min 47 s): `MeadowNotify-release.aar` 8,8 KB, `-debug` 9,3 KB. U AAR-u su obje klase, manifest s v2 meta-data i `POST_NOTIFICATIONS` i ikonica `mm_notify_icon`. Prvi pokušaj je pao jer nije bilo `androidx.core` na compile classpathu ([[greske-katalog]] #119).
- **Debug APK** (`android-export.ps1 -Preset Debug` u worktreeu; template kopiran iz glavnog checkouta jer je folder export templatea prazan): Gradle BUILD SUCCESSFUL, 257 MB. Export je trajao 80 min jer je laptop bio na 100 % CPU-a uz 6–8 Godot procesa drugih sesija; sam Gradle je trajao 7 min 18 s.
  - `aapt2 dump permissions`: jedina nova dozvola je `POST_NOTIFICATIONS`; ostalo je isto kao u buildu 22.
  - Manifest: `org.godotengine.plugin.v2.MeadowNotify` = `com.mergemeadow.meadownotify.MeadowNotifyPlugin`.
  - Dex: `MeadowNotifyPlugin` i `ReminderWorker` su u `classes4.dex`; WorkManagerov `SystemJobService` je i dalje tu.
  - Verzije: `androidx.work_work-runtime.version` = **2.7.0** (nepromijenjeno), `androidx.core` 1.12.0.
  - Resurs `drawable/mm_notify_icon` je u paketu. Version code 22 / 1.0.3 nisu dirani.
- **GUT:** 323 / 323, od toga `test_reminders` 17 / 17.
- **Smoke `reminders_smoke`** (pravi hub, lažni plugin, pravi dodir, `-CleanSave -Workers 1`): OK.
  - Bez plugina nema reda u Settings ni pitanja.
  - Prvog dana nema pitanja; kasnijeg dana pitanje se otvori poslije zatvorenog poklona; vodič čeka.
  - Prozor stane na 1080×1920, 1080×2400 i 1440×1920.
  - „Yes, please“ → Androidov zahtjev → dozvoljeno → uključeno.
  - Izlaz → 2 zakazana, različitih dana; povratak → sve obrisano.
  - Settings red: dodir isključi i obriše, ponovni dodir uključi; drugi prekidač ne vraća stari pristanak.
  - Sljedeći poklon ne pita ponovo.
- **Povezani smokeovi** (`-CleanSave -Workers 1`, 10,2 min): **11 / 11 OK** — `reminders`, `daily_gift`, `home_tab_news`, `settings_screen`, `settings_slider_touch`, `run_pause_sound` (Settings samo za zvuk dijeli isti `_save`), `guide`, `guide_touch`, `guide_tap_through`, `app_update`, `text_clip_audit`. Pun `smoke-all` nije pokretan (pravilo sesije).
- **Nije provjereno:** pravi prikaz notifikacije na telefonu ili emulatoru (vlasnik: `show_now` ili izlazak iz igre pa pomjeren sat). Emulator nije pokretan (pravilo: bez emulatora i prozora).

## Kriterij „gotovo“

- [x] Plugin gradi AAR; APK export s pluginom; dex + manifest provjereni.
- [x] Pravila, pitanje, Settings rade s lažnim pluginom (GUT + smoke).
- [x] Docs: [[scope-i-granice]], [[changelog]], tekst za politiku privatnosti.

## Povezano

- [[plan-build-22]] · [[G2-G4-dnevni-pokloni]] · [[P15-azuriranje]] · [[ciljana-publika]] · [[design-pillars]]
- [[06-production/_index|← Produkcija]]
