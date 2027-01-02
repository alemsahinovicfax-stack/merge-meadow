# Ručna lista „provjeri rukom na telefonu“ (release-check.ps1, korak 6/6; review N-30, 2026-12-29).
# Vlasnik je prolazi na telefonu, s builda iz internog testa. Redoslijed: prvo novo u ovom buildu, pa
# redizajn (svaki paket kad je u kodu), pa stare stavke iz buildova 14-22. Stavka je „uradi -> mora biti“;
# stavke za 1.1 (2026-12-31, mm-watchdog\queue.md i koordinator) nose i koliko traju (~N min).
#
#   . "$PSScriptRoot\release\phone-checklist.ps1"
#   Get-PhoneChecklist $gameDir   # sekcije { Title; Items }
#
# Dio redizajna se uključi sam kad je novi fajl tog paketa u kodu (plan-ugradnje.md § 5.2); školjka
# Shopa (U0a, shop_page.gd) to nije, jer izgleda kao stari Shop. Stavka za Second wind se pokaže samo
# kad je uključen u data\run_levels\levels.json. Dijelovi „Novo u 1.1“ (2027-01-01: Mochi, tap po
# defaultu, Trail v2, N-46) isto se uključe sami, po kodu (Test-GameFileMatch, Test-MochiRemoved).
# Dio „Bina Looksa i Garderobe“ (2027-01-02, review krug 10: N-74 tok, N-75 brzo listanje, prvi run
# poslije Garderobe) se uključi kad je u kodu scripts\visual\priority_load.gd (integracija 292922b).
# Stavke su u jednostrukim navodnicima: PowerShell tipografske navodnike („ “) čita kao ".
# Proba: release-gate-test.ps1 -Only rules (dio N-30).

function Get-PhoneChecklist([string]$GameDir) {
    $new = @(
        'Obavještenja, 1. dan instalacije: uzmi dnevni poklon -> nema nikakvog pitanja za obavještenja',
        'Obavještenja, kasniji dan (poslije tutorijala): uzmi dnevni poklon i zatvori prozor -> jednom „Little reminders?“ s Pipom; Androidov prozor za dozvolu tek poslije „Yes, please“; „No thanks“ ili tap pored prozora = igra više ne pita',
        'Obavještenja: poslije odbijanja upali Settings -> Gameplay -> Reminders -> otvore se Androidove postavke obavještenja; kad dozvoliš i vratiš se, prekidač je upaljen',
        'Podsjetnik: podsjetnici upaljeni, izađi iz igre (Home dugme, ne Back) i ne igraj sutra -> sutra u 18:00 tačno jedno obavještenje od Pipa; na dan kad igraš ne stigne nijedno',
        'Ocjena: drugi dan ili kasnije pobijedi level, pa Claim na nagradi Level Patha i ostani na hubu -> za ~2 s Googleov prozor sa zvjezdicama (smije izostati, Google ga ograničava); Settings -> Privacy & help -> Rate Merge Meadow otvara Play stranicu, bez nagrade',
        'Pristanak za reklame (UMP): Settings -> Privacy & help -> Privacy choices -> van EU otvori politiku privatnosti, u EU Googleov prozor za pristanak; igra ne zapne',
        'Reklame: 5 tapova na red verzije u Settingsu -> „Your stats“ pokazuje „Ads: AdMob · consent OK“',
        'Dnevni ciljevi: Home -> Goals -> 3 cilja, Claim daje +20, „All 3 goals“ +40 i 3 sjemena; kad je sve uzeto piše „New goals tomorrow“',
        'Dnevni ciljevi preko ponoći: ostavi igru otvorenu na Homeu preko 00:00 -> za ~1 s novi ciljevi; završeni a neuzeti se dodaju sami („Added from yesterday: +N“); Gift daje novi poklon, ne „Tomorrow“',
        'Pipov poklon: lavanda kutija iznad Pipa na polju -> prvi tap: Pip skoči, „A gift from Pip!“, 20 coina + 1 sjeme; drugi tap istog dana ne daje ništa',
        'Niz dana: preskoči dan pa uzmi Gift -> traka od 7 dana ide dalje (ne vraća se na 1); poslije 3+ dana odsustva Pip drži zlatni poklon -> „Welcome back!“',
        'Endless Calm / Brisk (kad je rekord sezone ≥ 4:00): tap Endless -> izbor „Start: Calm“ / „Start: Brisk“; Brisk počinje od 2:00, Retry zadrži Brisk; tap pored prozora ne pokreće ništa',
        'Brisk i cilj Endlessa (N-12): s ciljem „Last 2 min“ pokreni Brisk, pa Pause -> Quit poslije 1 s -> cilj NE smije biti ispunjen (ako jeste, popravka N-12 nije u buildu)',
        'Mod za ljevake: Settings -> Gameplay -> Left-handed -> u runu Pause gore lijevo, traka napretka desno; u Areni Pip i Auto Merge dole desno; odmah, bez restarta; traka ne prekriva kupljeni ukras staze, poruka plijena ne prekriva cvijet cilja',
        'Nagib sjemenki (Arena): drži sjemenku -> do 8 istih sjemenki u blizini se nagne prema prstu i vrati kad pustiš; s Reduce motion bez nagiba',
        'Motivi tema: plaćena tema ima mali medaljon (mjesec, školjka, zvijezda) na kartici sezone na Homeu, u Campu, u zaglavlju Journala i na naslovu plijena; besplatne sezone ga nemaju',
        'Korpa: izaberi korpu na Home polju pa igraj run -> Pip je nosi na leđima s tim cvijetom, i na traci napretka; bez izabrane korpe nema je',
        'Let cvijeta: Upgrades (gore desno) -> kupi level -> 3-5 cvjetova i coin polete od cijene do nove tačke levela, pa ona zasvijetli; s Reduce motion tačka zasvijetli odmah',
        'Mali RAM (D4), telefon sa ≤ 4 GB: Shop -> Looks skrol do dna, uđi u run, vrati se, otvori Journal -> sve se učita, bez rušenja i bez praznih sličica (igra danas ne pokazuje je li mod uključen)',
        'Android Back na svakom ekranu (Q-02): Back ili potez s ivice na otvorenom Ormaru, Settingsu, detalju cvijeta, u pauzi i usred runa -> zatvori prozor ili pauzira run; na Homeu bez ičega otvorenog prvi Back pokaže „Press back again to exit“, tek drugi Back u 2 s ugasi igru (~3 min)',
        'Splash (N-48): pokreni igru i tapkaj po sredini i dnu ekrana dok se učitava -> kad se Home pokaže, nijedno dugme nije pritisnuto (ne otvori se Play, Shop ni Journal); ako jeste, popravka N-48 nije u buildu (~1 min)',
        'Tekst na telefonu koji nije širok 1080 px (Q-01): otvori polje sezone i ne diraj ga 15 s; pogledaj i Level Path, izbor Endlessa i dnevni poklon -> „Play“ i ostali natpisi ostaju čitljiv tekst, nikad crni blok'
    )
    if (Test-SecondWindOn $GameDir) {
        $new += 'Lakši level / Second wind (uključen u levels.json; svaki level na čelu puta, ne Endless ni ponavljanje pređenog): padni 2 puta zaredom na istom levelu -> treći pokušaj ima pilulu „A gentle breeze helps you“ i manje prepreka; poslije 3, 5 i 7 padova još lakše, poslije 7 skoro bez prepreka; Pause -> Quit se ne broji kao pad; prelaz levela vraća na početak (~10 min)'
    }
    $sections = @([pscustomobject]@{ Title = "Novo u ovom buildu (23 + 24)"; Items = $new })

    # Novo u 1.1 (2027-01-01): svaki dio se uključi sam kad je u kodu.
    $features = @(
        @{ Title = "Novo u 1.1: Mochi izbačen"; On = (Test-MochiRemoved $GameDir); Items = @(
            'Mochi izbačen, stari save: PRIJE updatea, u buildu 21 otvori Ormar i stavi da trči Mochi, pa odigraj jedan run; onda update -> igra se otvori bez greške i bez ikakve poruke, na Homeu i u runu je Pip (~5 min)',
            'Mochi: u Ormaru nema izbora ko trči ni Mochija; nigdje u igri (Shop, Journal, vodič, traka napretka u runu) nema mačka; ugasi igru (izbaci je iz nedavnih) i otvori ponovo -> i dalje Pip (~2 min)'
        ) },
        @{ Title = "Novo u 1.1: tap lijevo/desno po defaultu"; On = (Test-GameFileMatch $GameDir "scripts\autoload\game_state.gd" 'var\s+tap_to_move\s*:\s*bool\s*=\s*true'); Items = @(
            'Tap po defaultu: bez diranja Settingsa, u runu tapni lijevu pa desnu polovinu ekrana -> Pip pređe jednu stazu lijevo, pa desno; swipe radi kao prije; Settings -> Gameplay -> Tap to move je uključen (~2 min)',
            'Tap s dva palca: u runu tapkaj naizmjenično lijevim i desnim palcem što brže možeš (L-D-L-D, i kad su oba prsta na staklu u isto vrijeme) -> svaki tap je tačno jedna staza, nijedan se ne izgubi ni ne udvostruči; tap na Pause i čipove gore ne pomjera Pipa (~3 min)',
            'Tap, tvoj izbor ostaje: Settings -> Gameplay -> Tap to move isključi, ugasi igru i otvori ponovo -> i dalje je isključen (tap ne pomjera, swipe radi); uključi ga opet ako ti treba. Ako si ga isključio na ranijem test buildu, sad je opet uključen, to je namjerno (~2 min)',
            'Tap u lekciji: Settings -> Reset tutorial, pa prvi run -> lekcija kaže „… or tap either side. Try both ways!“ i završi se i tapom (iznad ili ispod kartice); tap na samu karticu ne radi ništa (~3 min)'
        ) },
        @{ Title = "Novo u 1.1: ukrasi uz stazu v2 (Trail)"; On = (Test-Path (Join-Path $GameDir "scripts\run\trail_decor_bag.gd")); Items = @(
            'Ukrasi uz stazu, više odjednom: Shop -> Looks -> Trail, uključi 3 ukrasa (prekidač Wear / Wearing), pa odigraj level od bar 60 s -> ukrasi dolaze jedan po jedan uz desni rub (kod ljevaka lijevi), otprilike svakih 6 s; pojave se sva 3, nikad isti dvaput zaredom, nikad dva na ekranu (~4 min)',
            'Sezonski ukras: kupi i uključi ukras sezone koju imaš (npr. Meadow Scarecrows za Country Bloom, 2,000 coina) -> vidi se samo u runu te sezone; u drugoj sezoni ga nema, a opšti ukrasi se vide svugdje (~4 min)',
            'Povrat za Mushroom Rings i Bunting Flags (tvoj save ih ima): PRIJE updatea zapiši coine; poslije updatea otvori polje na Homeu -> jednom poruka „2 trail looks: +5,000 coins back“ (za jedan ukras „Mushroom Rings: +2,500 coins back“), coini +2,500 po ukrasu; ugasi igru (izbaci je iz nedavnih), otvori opet i otvori polje -> NEMA poruke, coini isti; ta dva ukrasa nema ni u Shopu ni u Ormaru. Ako ih tvoj save nema, agent ovo provjeri na laptopu s kopijom savea (~4 min)',
            'Ukrasi: isključi sve -> run bez ukrasa; s Reduce motion ukrasi stoje mirno, bez njihanja i okretanja (~3 min)'
        ) },
        @{ Title = "Novo u 1.1: sat i dnevne nagrade (N-46)"; On = (Test-GameFileMatch $GameDir "scripts\autoload\game_state.gd" 'CLOCK_FIX_DAYS\s*:='); Items = @(
            'Sat i dnevne nagrade (N-46, po želji): u postavkama telefona isključi automatski datum, pomjeri ga 3 dana unaprijed, otvori igru i uzmi Gift; vrati automatski datum i otvori igru -> igra radi normalno, a najkasnije sutra (pravi datum) Gift, Goals i Free coins su opet dostupni, ne stoje 3 dana (~5 min + sutra)'
        ) }
    )
    foreach ($f in $features) {
        if ($f.On) { $sections += [pscustomobject]@{ Title = $f.Title; Items = $f.Items } }
        else { $sections += [pscustomobject]@{ Title = "$($f.Title) - nije u ovom buildu, preskoči"; Items = @() } }
    }

    $parts = @(
        @{ Title = "Redizajn Shopa: Seasons (U1)"; Marker = "scripts\ui\shop\season_sheet.gd"; Items = @(
            'Shop -> Seasons: tri kartice pune tab, animira se samo srednja; tap na karticu -> pop-up raste iz nje (polje, Pip reaguje na tap, ladica sa 6 cvjetova)',
            'Shop -> Seasons: kupovina kao do sada: dva tapa, traka potvrde 3 s, „Need N more coins“; poslije kupovine Pip skoči, „Open on Home“ vodi na tu sezonu',
            'Pop-up sezone, kupovina tek na puštanje (N-58): pritisni dugme cijene, pa ne puštajući povuci prst na ručku ladice i tamo pusti -> ništa se ne kupi ni ne naoruža; običan tap (pusti na dugmetu) -> kupovina kao na kartici (~2 min)'
        ) },
        @{ Title = "Redizajn Shopa: Looks (U2)"; Marker = "scripts\ui\shop\look_sheet.gd"; Items = @(
            'Shop -> Looks, meni: gore pilule Pip · Meadow · Album · Trail; tap na pilulu pokaže samo tu kategoriju (kratka lista, bez dugog skrola), roza tačka znači NEW; Filter (All / Not yours yet / Yours) radi unutar kategorije; poslije runa Looks zatekne istu kategoriju (~3 min)',
            'Shop -> Looks, nijedan mrtav tap (tvoj bag od 31. 12.): u svakoj kategoriji tapni prozor svake kartice -> otvori se pop-up te stvari (X ga zatvori); tapni dugme -> uvijek vidljiva reakcija: potvrda kupovine, Wear -> obučeno, „✓ Wearing“ -> pop-up s Take off, premalo coina -> „Need N more coins“ (~5 min)',
            'Shop -> Looks, brzi tapovi pod filterom (N-63), treba coina za bar dvije stvari: Filter -> Not yours yet, kupi jednu stvar s 2 brza tapa na cijenu, pa odmah još 2 brza tapa na isto mjesto -> kartica kupljene stvari ostaje na mjestu (s Wear), druga stvar se NE kupi, coini skinuti jednom; kartica ode iz filtera tek kad promijeniš filter ili kategoriju (~3 min)',
            'Shop -> Looks, pop-up: tap na karticu -> pop-up s binom i Pipom, ‹ › vodi na sljedeću stvar; naoružaj kupovinu (prvi tap na cijenu), pa X -> jedan tap na karticu poslije toga ne kupi ništa (N-64); Back s otvorenim menijem filtera zatvori samo meni (N-66) (~3 min)',
            'Shop -> Looks -> Trail: kupljeni ukras ima prekidač Wear / Wearing; uključi 3 -> sva 3 kažu Wearing (jedan ne gasi druge), poruka „Runs show …“; isključi jedan -> „… left your runs“ (~2 min)',
            'Shop -> Looks -> Trail, zaključan sezonski ukras (ako imaš sve sezone, preskoči): ukras sezone koju nemaš (npr. Ember Braziers bez Ember Fena) ima katanac i ime sezone umjesto cijene; tap -> drhtaj i oblačić „Unlock Ember Fen first.“, coini ostaju, nikad „Need N more coins“; u pop-upu razlog piše na dugmetu (~2 min)'
        ) },
        @{ Title = "Redizajn Shopa: Boosters i Support (U3a)"; Marker = "scripts\ui\shop\shop_booster_sheet.gd"; Items = @(
            'Shop -> Boosters: Merge Hint otvori živi pregled Arene; Loot Burst postane „Open on Home“ kad je cilj dostignut',
            'Shop -> Support: kad kupovina ne radi, miran tekst i „Not available“, bez greške',
            'Shop -> Boosters (N-54): kartice traka se pojave ~2 s poslije otvaranja taba (namjerno, zbog glađih frejmova); kad se pojave, ništa ispod ne skoči i skrol ne trzne (~1 min)'
        ) },
        @{ Title = "Redizajn: Boosts, 4 traka (U3b)"; Marker = "scripts\ui\boosts\boost_track_sheet.gd"; Items = @(
            'Boosts: Auto Merge, Magnet, Twin Seeds i Loot Boost (Shop -> Boosters i Home -> Boosts) otvore isti pregled, s istim levelima; kupuje se samo sljedeći level',
            'Boosts: kad fali cvijet ili coini, dugme se trese i ekran ode u Camp (nikad u Shop)',
            'Boosts kartice u Shopu i na Homeu: kupi nivo jedne trake u Shop -> Boosters, pa otvori Home -> Boosts -> ista traka ima isti nivo i istu cijenu sljedećeg; obrnuto isto (~2 min)',
            'Boosts, brzi tapovi (N-49): na dugme cijene trake tapni brzo 3-4 puta zaredom (u Shopu i na Homeu) -> kupi se tačno jedan nivo, coini skinuti jednom (~2 min)'
        ) },
        @{ Title = "Redizajn Journala (U4)"; Marker = "scripts\ui\journal\journal_album.gd"; Items = @(
            'Journal: knjiga, stranica po sezoni, tabovi se listaju potezom; 3 kartice u redu, zlatno dugme „+60“ uzme nagradu',
            'Journal: tap na karticu -> detalj klizne gore, strelice vode na sljedeći cvijet; detalj ne prekriva brojače gore ni meni dole',
            'Journal: indeks All · Rewards · New · Missing radi; zalijepljeno zaglavlje ne otvara red ispod; oznaka „Week“ ne skraćuje imena',
            'Journal: okret stranice i Collect bez zastoja; s Reduce motion bez okretanja, samo smjena',
            'Journal Collect N: stranica sezone s više neuzetih nagrada -> gore uz sezonu zlatno dugme „Collect N“; tap -> coini odlete u novčanik, novčanik poraste tačno za N, nagrade na stranici su uzete, dugme nestane (~2 min)',
            'Journal, hladni ulaz (U4): ugasi igru i izbaci je iz nedavnih, pokreni je, pa čim se pojavi Home odmah otvori Journal (tap ili potez) -> Journal se otvori bez zastoja i bez praznog ekrana (~1 min)',
            'Journal, detalj cvijeta (U4-b): prvi put otvori detalj -> klizne glatko, oko velike slike lete čestice; s Reduce motion bez čestica (~1 min)',
            'Journal, tap odmah poslije okreta (U4-c): okreni stranicu pa odmah tapni cvijet koji nije T3 -> detalj pokaže sliku tog tiera; kratak skok slike (T3 -> pravi tier) na sporom telefonu je poznat, javi ako smeta (~1 min)'
        ) },
        @{ Title = "Redizajn Garderobe (varijanta A)"; Marker = "scripts\ui\wardrobe\wardrobe_trail.gd"; Items = @(
            'Garderoba (nova): Home -> pločica Looks na polju -> sheet skoro do vrha; gore meni Pip · Meadow · Album · Trail, ispod velika bina s onim što Pip nosi, pa samo tvoje stvari u 3 kolone i kartica „+N more in the Shop“ (~2 min)',
            'Garderoba: tap na karticu odmah obuče (nema dugmeta Done), bina se promijeni, jedna poruka; X, povlačenje nadolje, tap na veo i Back zatvore; ugasi i otvori igru -> izbor je ostao (~3 min)',
            'Garderoba -> Trail: red po ukrasu s prekidačem, tap bilo gdje na red ga uključi ili isključi; broj na piluli Trail se promijeni, uključen ukras izađe na binu; bina smjenjuje uključene ukrase, a s Reduce motion stoji na prvom (~3 min)',
            'Garderoba na niskom telefonu (16:9, npr. 1080 x 1920): bina je niska i široka, Pip je cijeli unutar bine (ni uši ni snijeg ne idu preko menija), ispod se vidi bar red i po kartica; Album: stranica se ne preklapa s natpisom. Nemaš takav telefon -> javi, agent to provjeri na laptopu (scripts\screen-matrix.ps1) (~3 min)',
            'Garderoba i Shop: link Wardrobe u Shop -> Looks otvori Garderobu na istoj kategoriji; „+N more in the Shop“ vodi u Looks na istu kategoriju; promjena taba dole tiho zatvori Garderobu, izbor ostaje (~2 min)'
        ) },
        @{ Title = "Bina Looksa i Garderobe (PriorityLoad, N-73 - N-75)"; Marker = "scripts\visual\priority_load.gd"; Items = @(
            'Bina, N-74: Shop -> Looks -> pop-up Frost Pipa (i kad nije tvoj) -> bina ima oblake, pahulje i ostale dijelove -> zatvori -> Home -> Garderoba -> zatvori -> opet Shop -> Looks -> pop-up Frost Pipa -> bina opet ima sve dijelove (oblaci, latice, pahulje) kao prvi put, ne samo pozadinu i Pipa (~3 min)',
            'Bina, N-75 (brzo listanje): Shop -> Looks -> pop-up bilo kojeg skina -> brzo ‹ › kroz 6-8 skinova zaredom, pa stani; isto u Garderobi brzim tapovima po karticama skinova koje imaš -> zadnji skin se pojavi na bini bez vidljivog zastoja, a Pip na HUD-u gore ne trzne. Vidiš kašnjenje ili trzaj -> zapiši koji skin i otprilike koliko je trajalo (~3 min)',
            'Bina, prvi run poslije Garderobe: ugasi igru i izbaci je iz nedavnih, pokreni je, na Home odmah otvori Garderobu, zatvori je pa odmah Play (u prve ~3 s) -> run krene bez vidljivog zastoja na startu, Pip i staza idu glatko od prve sekunde; ponovi isto s pop-upom skina u Shop -> Looks (~3 min)'
        ) }
    )
    $anyRedesign = $false
    foreach ($part in $parts) {
        if (Test-Path (Join-Path $GameDir $part.Marker)) {
            $sections += [pscustomobject]@{ Title = $part.Title; Items = $part.Items }
            $anyRedesign = $true
        } else {
            $sections += [pscustomobject]@{ Title = "$($part.Title) - nije u ovom buildu, preskoči"; Items = @() }
        }
    }
    if ($anyRedesign) {
        $sections += [pscustomobject]@{ Title = "Redizajn svuda"; Items = @(
            'Redizajn, skrol: na svakom novom ekranu skroluj prstom preko kartica i dugmadi -> skrol radi, ništa se ne kupi ni ne otvori dok prst klizi (~2 min)',
            'Redizajn, Back na novim prozorima: pop-up sezone, Boosters sheet, pregled trake Boosts (Shop i Home), pop-up i meni filtera u Looksu, Garderoba, detalj cvijeta u Journalu -> svaki Back zatvori samo taj prozor, ekran ispod ostane; nijedan ne ugasi igru (~4 min)',
            'Redizajn, Reduce motion: Settings -> Gameplay -> Reduce motion uključi, pa prođi Shop (Seasons pop-up, Boosters, Support, Looks i promjena kategorije), Home -> Boosts, Garderobu i Journal (okret stranice, detalj, Collect) -> ništa ne skače ni ne leti, stranice se smjenjuju bez okretanja, nema čestica; isključi ga poslije (~5 min)'
        ) }
    }

    $sections += [pscustomobject]@{ Title = "Stare stavke (buildovi 14-22)"; Items = @(
        "Pokretanje: JEDAN krem ekran s 3D Pipom u okrugloj znacki dok se igra ne ucita - bez tamnog ekrana, bez druge slike (probaj i s tamnim modom telefona)",
        "Ikona na pocetnom ekranu je nova 3D (Pip s cvijetom); u Android temama (mono) silueta zeca",
        "Home polje: spreman cvijet ima sjaj i iskrice koje trepere i svakih par sekundi zaigra; berba ih gasi odmah; izdanak ih nema",
        "Kraj runa: predjen level -> dugme 'Next level'; predjen level 25 -> 'Play again'; pad -> 'Retry'",
        "Home: Pip je NOVI (rig), 'Looks' dolje desno, Basket desno ispod Boostova, Level Path do dna ekrana",
        "Home: s otvorenog Level Patha potez lijevo / desno mijenja stranicu; povratak na Home pokazuje polje",
        "Boosts: level 1 trazi 5 prvog ljubicastog cvijeta, level 2 10 drugog, level 3 i 4 zlatni (2 pa 5)",
        "Boosts: dugme je ljubicasto za ljubicasti cvijet, zlatno za zlatni; portret cvijeta je velik",
        "Update s builda 14 ili starijeg: igra krece od tutorijala (jednokratni reset); drugi put se NE resetuje",
        "Home: roza tacka (ceka sanduk) je na uglu Play dugmeta, ne lebdi nasred polja; nema je kad su sanduci uzeti",
        "Journal: poslije runde Arene NEW je samo na cvijecu koje je stvarno novo",
        "Run: potez lijevo / desno daje mekan zvuk (desno visi ton)",
        "Reduce motion ukljucen: nista ne odskace, ne trese se, Pip stoji; prelazi kraci",
        "Poslije runa odmah skrol u Campu (i Arena -> Camp) - bez zastoja",
        "Telefon s kamerom u sredini: brojac sjemena, Settings naslov i HUD runa ispod kamere",
        "Settings > Reset tutorial: lekcije run / Home / Camp (oba taba) / Arena se pokazu i cekaju potez",
        "Level Path: 25 kamenova, peti pojas Blitz 21-25, veliki sanduk i zastavica na 25; sanduci daju novo cvijece",
        "Run: level 20-25 traje 2:00; Endless je gusci (vise prepreka i pickupa) i Pace jace steze",
        "Ormar: skinovi cijeli u slicicama, katanac jasan; Ormar / Boosts / Basket ulaze bez trzaja",
        "Shop > Looks: skinovi se vide; skrol prstom preko kartica i dugmadi; tap kupuje / javlja 'Need N more coins'",
        "Run: coin / sjeme / prepreka reaguju na dodir GLAVE; nalet vjetra se osjeti; pauza > 3, 2, 1",
        "Run u novoj sezoni: pokupi sjeme > Journal odmah pokaze tu vrstu (tier 1, NEW)",
        "Arena: tapkaj vrecu dok sjemenke lete - bez stekanja; pilula 'N / 200'; runda stane na 200",
        "Arena: Muncher je brzi; T3 ga zaledi 1 s; prvi T2 neke vrste otkljuca tier 2 u Journalu",
        "Camp: lista i Trade bar do dna; klikci i drzi Trade - bez stekanja; prag sezone 40 / 45 / 50",
        "Journal: ulazak bez zastoja; skrol do dna - 'Loading' pa redovi",
        "Okreni kroz svih 5 tabova 3 puta - bez zastoja; zatvori i otvori igru - napredak je tu"
    ) }
    return $sections
}

# Second wind je uključen kad levels.json ima "second_wind": true (review N-28: odluka vlasnika).
function Test-SecondWindOn([string]$GameDir) {
    $p = Join-Path $GameDir "data\run_levels\levels.json"
    if (-not (Test-Path $p)) { return $false }
    return [regex]::IsMatch((Get-Content $p -Raw -Encoding UTF8), '"second_wind"\s*:\s*true')
}

# Fajl igre postoji i njegov tekst odgovara regexu (dijelovi „Novo u 1.1“).
function Test-GameFileMatch([string]$GameDir, [string]$Rel, [string]$Pattern) {
    $p = Join-Path $GameDir $Rel
    if (-not (Test-Path $p)) { return $false }
    return [regex]::IsMatch((Get-Content $p -Raw -Encoding UTF8), $Pattern)
}

# Mochi je izbačen (2026-12-31) kad companions.gd više nema polje mochi_unlock_seen (komentar o
# migraciji starog savea ga smije spominjati). Bez fajla: nije izbačen (lažni repo selftesta).
function Test-MochiRemoved([string]$GameDir) {
    $p = Join-Path $GameDir "scripts\economy\companions.gd"
    if (-not (Test-Path $p)) { return $false }
    return -not [regex]::IsMatch((Get-Content $p -Raw -Encoding UTF8), 'var\s+mochi_unlock_seen')
}
