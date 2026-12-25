import 'package:flutter/material.dart';

import '../../../core/widgets/app_sheet.dart';

import '../../../core/l10n/strings_cs.dart';
import '../../../core/theme/app_theme.dart';
import 'guide_screen.dart';

/// Verze přehledu novinek – zvýšit při další velké aktualizaci.
const whatsNewVersion = 41;

const _items = [
  (
    Icons.select_all,
    'Kopírování textu myší',
    'Na počítači jde text v celé aplikaci označit tažením myši a '
        'zkopírovat (Ctrl+C nebo pravým tlačítkem → Kopírovat), pak ho '
        'vložit kamkoli jinam. Klepnutí na verš funguje jako dřív. Vypnout '
        'jde v Nastavení → Vybírat text myší.',
  ),
  (
    Icons.timer_outlined,
    'Zkoumání textu s časovačem',
    'V Pomocníkovi → Osnovy má „Zkoumání textu za 15 minut“ tlačítko '
        'S časovačem: provede vás krok za krokem s odpočtem, ke každému '
        'kroku si zapíšete, co jste zjistili, a nakonec to vložíte do '
        'přípravy. V myšlenkové mapě jde myšlenku přesunout do jiné větve '
        'a nová mapa má ve větvi Texty rovnou texty přípravy. O svátcích '
        '(Boží hod, Velký pátek, Velikonoce, Letnice…) je verš dne ke '
        'svátku.',
  ),
  (
    Icons.menu_book_outlined,
    'Nové postupy přípravy',
    'Mezi osnovami (při založení přípravy i v Pomocníkovi → Osnovy) je '
        '„Od textu ke kázání“ – osm kroků od pozorného čtení po jednu '
        'hlavní větu, rozložených do čtyř dnů – a „Zkoumání textu za 15 '
        'minut“ pro rychlý pohled na libovolnou pasáž.',
  ),
  (
    Icons.bubble_chart_outlined,
    'Myšlenková mapa k přípravě',
    'V přípravě ikonou bublin nahoře (nebo v ⋯ vedle textu). Uprostřed '
        'hlavní myšlenka, kolem větve Téma, Texty, Co text říká, Co si '
        'odnést, Aplikace v životě, Kroky… Bublinou + přidáte myšlenku, '
        'klepnutím na větev ji přejmenujete nebo změníte barvu. Hledání '
        'zvýrazní shody (i ve všech přípravách), Přehled ukáže vše jako '
        'seznam a jedním klepnutím z mapy uděláte osnovu.',
  ),
  (
    Icons.view_column_outlined,
    'Kázání: bylo · teď · bude',
    'V prezentačním režimu v nabídce rozvržení zvolte Zobrazení: „Teď '
        'a dál“ (dva sloupce) nebo „Bylo · teď · bude“ (tři sloupce). '
        'Vidíte, co jste právě říkal, co říkáte a čím navážete. Klepnutí '
        'vpravo posune o krok dál, vlevo zpět. Víc věcí k jednomu bodu: '
        '„Celé body najednou“; rozmístění upravíte ve zkušebním kázání.',
  ),
  (
    Icons.toc,
    'Přehlednější příprava',
    'Osnova se všemi body (na tabletu po straně, jinak ikonou nahoře) – '
        'klepnutím skočíte na bod. Body jde sbalit šipkou a vidět jen '
        'kostru. Nahoře je Hlavní myšlenka (jde vypnout v ⋯). Karty bloků '
        'mají jen ⋯ a úchyt, bloky přidáte jedním tlačítkem + Přidat. '
        'Zpět / Znovu (Ctrl+Z), Historie verzí, Režim psaní pro jeden bod '
        'a rychlé vkládání: napište /J 3,16 a Enter.',
  ),
  (
    Icons.chrome_reader_mode_outlined,
    'Kázání vedle sebe: náhled a zápisník',
    'V přípravě (⋮) otevřete vedle Náhled – celé kázání přehledně ke '
        'čtení a listování, mění se hned s úpravami – nebo Zápisník na volné '
        'myšlenky; hotový odstavec přenesete do přípravy jako poznámku, bod, '
        'otázku… Stejná příprava otevřená na obou polovinách se teď '
        'upravuje společně. Karta Délka ukazuje počet slov a odhad času. '
        'V Nastavení je Velikost aplikace (lupa 50–150 %).',
  ),
  (
    Icons.dashboard_customize_outlined,
    'Rychlejší ovládání a přehled',
    'Uložená rozložení (např. příprava vlevo, Bible vpravo) a připnuté '
        'přípravy či série jsou na obrazovce Dnes v Rychlém přístupu. '
        'Tlačítko + na konci lišty rychle zapíše poznámku, modlitbu, nápad '
        'do přípravy nebo záložku. Nový Kalendář (ikona na Dnes) ukáže '
        'kázání, svátky, plán čtení i dny čtení; Mapa Bible zbarví 66 knih '
        'podle čtení, poznámek nebo kázání. V Nastavení → Co zobrazovat si '
        'skryjete, co nepoužíváte. Na počítači klávesové zkratky (Ctrl+/).',
  ),
  (
    Icons.view_week_outlined,
    'Mapa osnovy, série a „už jste o tom kázal“',
    'Ikona sloupců v přípravě otevře mapu osnovy: body jako sloupce, '
        'bloky jako kartičky – tažením je přeskládáte, i celé body. '
        'Přípravy jde řadit do sérií (např. výklad Galatským) s přehledem '
        'pokrytých kapitol a návrhem dalšího textu. U verše v přípravě se '
        'ukáže, ve kterých dalších přípravách už je a co jste k němu psal.',
  ),
  (
    Icons.speed,
    'Rychlejší příprava a odstavce',
    'Psaní v delší přípravě (celé kapitoly, desítky bloků) už se '
        'nezadrhává – je zhruba šestkrát rychlejší. Delší biblický text '
        'v přípravě, při kázání i v exportu je rozdělený na kratší odstavce '
        '(zhruba po pěti verších, vždy na konci věty) a v editoru se dá rozbalit celý. Spodní lišta '
        'bez náročného rozmazání pozadí.',
  ),
  (
    Icons.drag_indicator,
    'Přetahování do přípravy kázání',
    'V rozdělené obrazovce přetáhnete verš z Bible prstem (podržet '
        'a táhnout) nebo myší přímo na místo v přípravě – zlatá čára ukáže, '
        'kam se vloží. Stejně jdou přetáhnout poznámky, záložky '
        'a zvýraznění z Deníku a výsledky hledání. Vybrané verše se '
        'přetáhnou všechny najednou.',
  ),
  (
    Icons.vertical_split_outlined,
    'Vedle přípravy cokoli',
    'Tlačítko na předělu rozdělené obrazovky (na tabletu i „Vedle“ '
        'v boční liště) určí, co je vedle: Bible, Deník, Hledání, Studium '
        'nebo Dnes. Dvojklik na předěl obě poloviny prohodí. Čísla veršů v Bibli '
        'jsou větší a přehled novinek už se sám neotevírá – najdete ho '
        'v Průvodci aplikací.',
  ),
  (
    Icons.people_alt_outlined,
    '25 nových biblických postav',
    'Medailony malých proroků (Jóel, Abdijáš, Nahum, Sofonjáš, Ageus, '
        'Zacharjáš, Malachiáš), krále Jehúa, Gechazího, Gamaliele, Šimona '
        'mága, Herodiady, Rode, Eutycha i lidí z evangelií – chudé vdovy, '
        'kananejské ženy, bohatého mladíka nebo lotra na kříži. Strom Bible '
        'má 11 nových příběhů a kvíz 16 otázek o nich.',
  ),
  (
    Icons.auto_awesome,
    'Velká aktualizace obsahu',
    'Kvíz má přes 200 otázek a nové oblasti Králové a proroci a Žalmy '
        'a moudrost. Ve Verších do situací přibylo 15 situací (závist, '
        'zklamání, strach ze smrti, změna, stáří, ztráta práce, závislost, '
        'Bůh mlčí…). Nové plány čtení: Jan, Skutky, Pět knih Mojžíšových, '
        'Dějiny Izraele, Mudroslovné knihy a Proroci. Lectio divina má '
        '32 úryvků, přibylo 8 biblických témat, nový kurz Žalmy – škola '
        'modlitby a v církevním roce Zvěstování, Proměnění Páně a Díkůvzdání.',
  ),
  (
    Icons.edit_note,
    'Osnovy kázání',
    'Při zakládání přípravy si vyberete osnovu: základní, výkladovou, '
        'problém – řešení, příběhovou, tematickou, pro pohřeb, svatbu nebo '
        'rodinnou bohoslužbu. Další osnovy vložíte i později v pomocníkovi. '
        'Seznam příprav má hledání a filtr Připravuji / Už kázané.',
  ),
  (
    Icons.backup_outlined,
    'Záloha všeho',
    'Záloha teď obsahuje i plán čtení, hotové kurzy, výsledky kvízu '
        'a nastavení vzhledu; obnova vše sloučí. V Nastavení uvidíte, kdy '
        'jste zálohu naposledy uložili.',
  ),
  (
    Icons.grid_view_rounded,
    'Kázání: přehled, klepání a zvýrazněná slova',
    'Při kázání posunete klepnutím vpravo dál a vlevo zpět – oblasti jsou '
        'nenápadně orámované (vypnout jdou v menu rozvržení). Funguje i '
        'klikr nebo šipky na klávesnici. Ikona mřížky ukáže všechny '
        'obrazovky a skočíte na kteroukoli. U verše si vyberete slova, která '
        'budou při kázání zlatě zvýrazněná.',
  ),
  (
    Icons.history,
    'Kde jste kázali a otázky pro skupinku',
    'Po kázání si zapíšete datum a sbor; u nové přípravy nad stejným '
        'textem vám aplikace připomene, kdy a kde už zaznělo. V pomocníkovi '
        'je nová karta Z deníku pro vaše poznámky, záložky a zvýraznění. '
        'Export nabízí i list s otázkami pro skupinku k vytištění.',
  ),
  (
    Icons.devices_outlined,
    'Přípravy mezi zařízeními a export',
    'Kázání napsané na počítači přenesete do tabletu: v přípravě ⋮ → '
        'Přenést na jiné zařízení a na tabletu Načíst přípravu. Pro ostatní '
        'je export jako dokument k tisku nebo PDF, textový soubor či text.',
  ),
  (
    Icons.design_services_outlined,
    'Zkušební kázání a volné rozvržení',
    'V režimu kázání klepněte na ikonu úprav: bloky přetáhnete, kam chcete, '
        'rohem změníte velikost, nastavíte písmo a na kolikáté klepnutí se '
        'který blok objeví. Bloky spojené řetízkem jsou i tady spolu na '
        'jedné obrazovce. U verše si vyberete jeden nebo víc překladů '
        '– pod sebou nebo vedle sebe.',
  ),
  (
    Icons.view_agenda_outlined,
    'Při kázání víc věcí na jedné obrazovce',
    'V přípravě spojte blok s předchozím ikonou řetízku – bod, verš '
        'a poznámka se pak při kázání ukážou spolu. V režimu kázání můžete '
        'také zvolit „Celé body najednou“ a rozvržení '
        '„Bible vlevo, poznámky vpravo“. Každý blok lze umístit vlevo, '
        'vpravo nebo přes celou šířku.',
  ),
  (
    Icons.auto_fix_high,
    'Uhlazený vzhled',
    'Na konci kapitoly je výrazná karta „Další kapitola“ s tím, kolik '
        'z knihy máte za sebou. Přepínače vypadají všude stejně, nástroje '
        've Studiu jsou rozdělené do skupin a výběr knihy je kompaktnější.',
  ),
  (
    Icons.palette_outlined,
    'Nový vzhled Hledat a Deníku',
    'Hledat je čisté – jen pole a přepínač režimu, výsledky na kartách. '
        'Deník má nahoře nástroje '
        'a dlaždice s počty záložek, poznámek, zvýraznění a modliteb.',
  ),
  (
    Icons.auto_awesome,
    'Odpovědi z Bible na otázky',
    'Zeptejte se v Hledat – obecně („Proč je na světě zlo?“), na postavu '
        '(„Proč Mojžíš nevešel do zaslíbené země?“), na knihu („Kdo napsal '
        'Římanům?“), na příběh („Kdo zabil Goliáše?“) nebo na pojem („Kdo '
        'byli farizeové?“). Aplikace vybere věty, které k otázce sedí '
        'nejvíc, přidá verše z Bible a nabídne, kde číst dál.',
  ),
  (
    Icons.psychology_alt_outlined,
    'Hledání podle myšlenky rozumí víc',
    'Napište, co prožíváte („jsem na dně“, „pohádal jsem se s tátou“), '
        'nebo jen popište příběh či verš, který si nepamatujete přesně '
        '(„muž, kterého spustili střechou“, „ten verš o lásce, co je '
        'trpělivá“). Aplikace pozná, o co jde, i s překlepy a bez háčků.',
  ),
  (
    Icons.manage_search,
    'Chytré hledání v celé aplikaci',
    'Hledat teď najde nejen verše, ale i témata, kurzy, plány čtení, '
        'zamyšlení a poznámky ke kapitolám, místa a trasy na mapě, postavy, '
        'úvody ke knihám i funkce aplikace. Rozumí dotazům jako „mapa '
        'Jeruzaléma“ nebo „plán evangelia“ a zvládne i skloňování a překlepy.',
  ),
  (
    Icons.chevron_right,
    'Poznámky u veršů a slovníček',
    'Poznámky už nepřekážejí v textu – u verše je jen malá barevná šipka '
        'a klepnutím se otevřou. Nově vysvětlují i mince, míry, zvyky '
        'a skupiny lidí (denár, loket, farizeové…) přímo tam, kde se o nich '
        'čte.',
  ),
  (
    Icons.event_note_outlined,
    'Plány čtení s průvodcem',
    'Každý plán má svou stránku: o čem je a proč ho číst, tipy, co se kdy '
        'čte a rozpis den po dni se shrnutím kapitol. Plány jsou rozdělené '
        'do skupin a Biblická témata mají přehlednější přehled po oblastech.',
  ),
  (
    Icons.school_outlined,
    'Studijní kurzy a nová témata',
    'Ve Studiu je sedm kurzů po šesti lekcích – Jak číst Bibli, Jak Bible '
        'vznikla, Svět Bible, Svátky Izraele, Podobenství, Proroci a Pavel. '
        'Biblických témat je nově 87 a každé má část Do hloubky, zajímavosti '
        'a otázky. Navíc každý den jedna zajímavost.',
  ),
  (
    Icons.lightbulb_outline,
    'Poznámky přímo v textu',
    'V každé kapitole Bible jsou mezi verši krátké poznámky – co to '
        'znamenalo v té době, zajímavosti a podněty pro život. Klepnutím se '
        'rozbalí; vypnout je můžete v Nastavení (Poznámky v textu).',
  ),
  (
    Icons.grid_view_rounded,
    'Mozaika celé Bible',
    'Každá přečtená kapitola odkryje jeden ze 1189 kamínků obrazu – od '
        'stromu života přes Sínaj, Jeruzalém a kříž až k novému městu. '
        'Najdete ji v Mém pokroku.',
  ),
  (
    Icons.history_edu,
    'Časová osa přímo v kapitolách',
    'Pod číslem kapitoly vidíte, kdy se děj odehrává a kam patří '
        '(u listů i kdy a kde vznikly). Klepnutím se otevře podrobnější '
        'časová osa – 80 událostí – na místě, kde právě čtete.',
  ),
  (
    Icons.text_fields,
    'Zdobené iniciály, písma a Svíčka',
    'První písmeno kapitoly je v rámečku jako v rukopisech, s ozdobou '
        'podle druhu knihy. V Nastavení si vyberete písmo textu (knižní, '
        'klasické, dobře čitelné) a večerní motiv Svíčka.',
  ),
  (
    Icons.hub_outlined,
    'Souvislosti jako oblouky',
    'U studia verše (Odkazy) se nad celou Biblí vykreslí oblouky ke všem '
        'místům, která s veršem souvisí.',
  ),
  (
    Icons.view_column_outlined,
    'Evangelia vedle sebe',
    'Stejná událost v Matoušovi, Markovi, Lukášovi a Janovi ve sloupcích; '
        'barevně jsou slova, která má jen jedno z nich. V kapitolách '
        'evangelií i v Harmonii evangelií.',
  ),
  (
    Icons.account_tree_outlined,
    'Rodokmen',
    'Linie zaslíbení od Adama přes Abrahama a Davida k Ježíši – s manželkami, '
        'dalšími dětmi a odkazy na medailony. Ve Studiu a u kapitol '
        's rodokmeny.',
  ),
  (
    Icons.spa_outlined,
    'Lectio divina',
    'Modlitební čtení s průvodcem: čti, rozjímej, modli se, ztiš se. '
        'Rozjímání si můžete uložit do deníku. Ve Studiu → Pro život.',
  ),
  (
    Icons.account_balance_outlined,
    'Plány měst a staveb',
    'Jeruzalém za Davida, Nehemjáše a v době Ježíše, svatostánek, tábor '
        'Izraele, Šalomounův i Herodův chrám, izraelský dům a Noemova archa. '
        'Čísla v plánu vedou k popisu a veršům. Najdete je ve Studiu, '
        'v mapách a na konci kapitol, o kterých mluví.',
  ),
  (
    Icons.touch_app_outlined,
    'Podržení verše',
    'Podržte verš: záložka, kopírování a sdílení. Klepnutí nabídne barvy '
        'a studium, poznámku, nazpaměť a přípravu.',
  ),
  (
    Icons.wb_sunny_outlined,
    'Klidnější Dnes a přehlednější mapy',
    'Dnes ukazuje jen verš dne, kde pokračovat ve čtení a rytmus týdne. '
        'Plán čtení a otázka dne jsou ve Studiu, nedávno čtené v Mém '
        'pokroku. Na mapě jsou jen místa, jejichž jméno se vejde – další '
        'přibývají s přiblížením.',
  ),
  (
    Icons.favorite_outline,
    'Pozvání ke čtení',
    'Na stránce Dnes vás aplikace zve ke čtení podle toho, jak čtete: '
        'začátek, návrat po pauze (bez výčitek, s krátkým žalmem), nebo '
        'ohlédnutí za vlastním dřívějším zamyšlením. Pod tím rytmus týdne.',
  ),
  (
    Icons.menu_book_outlined,
    'Zamyšlení s Biblí po ruce',
    'U otázek na konci kapitoly klepněte na „Hledat odpověď v textu“ – '
        'nad otázkami se otevře kapitola. Klepnutím na verš ho připíšete '
        'k odpovědi. Popisky kreseb jsou teď v překladu, který čtete.',
  ),
  (
    Icons.self_improvement,
    'Přehlednější Deník',
    'Poznámky a zamyšlení jsou krátké řádky po měsících, nebo podle knih '
        'Bible (sbalené, klepnutím se rozbalí). Filtr Zamyšlení / Poznámky '
        'a hledání pomohou i u stovek kapitol. Zamyšlení se otevře '
        'přehledně jako otázky a odpovědi.',
  ),
  (
    Icons.draw_outlined,
    'Kreslené ilustrace v Bibli',
    'Přes 1 200 jednoduchých kreseb k příběhům a textům celé Bible – '
        'v každé kapitole, ve všech překladech. Klepnutím '
        'se kresba zvětší. Vypnout jdou v Nastavení → Ilustrace.',
  ),
  (
    Icons.manage_search,
    'Hledání podle myšlenky i v Hledat',
    'V Hledat přepněte na „Podle myšlenky“ a napište myšlenku vlastními '
        'slovy. Aplikace pozná přes 200 témat (strach, odpuštění, závist, '
        'stáří, Vánoce, pomsta…) a najde místa, kde o nich Bible mluví, '
        'i když jinými slovy. U delšího dotazu to nabídne sama.',
  ),
  (
    Icons.psychology_alt_outlined,
    'Příprava: hledání podle myšlenky',
    'Pomocník přípravy hledá podle myšlenky, ne jen podle slov: napište '
        '„Bůh nás nenechá samotné, když máme strach“ a najde místa, kde to '
        'Bible říká jinými slovy. Do bodů osnovy se teď píše přímo a tlačítky '
        '„+ Verš / Poznámka / Otázka“ přidáte věci rovnou do bodu. Verše se '
        'vybírají v Bibli (kniha → kapitola → verše) a hlavních textů může '
        'být víc.',
  ),
  (
    Icons.edit_note,
    'Příprava kázání a programů',
    'Nová sekce pro tvorbu kázání, biblické hodiny nebo programu: osnova, '
        'poznámky, verše s textem, otázky a ilustrace. Pomocník hledá '
        'v Bibli, ukazuje souvislosti a otázky ke kapitole, prezentační '
        'režim pomůže při kázání. Najdete ji ve Studiu → Nástroje, v Deníku '
        'a v Bibli u vybraných veršů („Příprava“).',
  ),
  (
    Icons.vertical_split_outlined,
    'Rozdělená obrazovka',
    'Bible a vedle ní Studium, Hledat nebo Deník – na tabletu vedle sebe, '
        'na telefonu nad sebou. Zapnete v Bibli v nabídce ⋮ (na tabletu '
        'v boční liště „Rozdělit“). Předěl jde přetáhnout.',
  ),
  (
    Icons.tablet_mac_outlined,
    'Lepší na tabletu',
    'Dnes ve dvou sloupcích, Studium ve více sloupcích, aplikace se otáčí '
        'i na šířku. Na Androidu jde nainstalovat jako aplikace (tlačítko '
        'na stránce Dnes).',
  ),
  (
    Icons.account_tree,
    'Příběh dějin vodorovně',
    'Období zleva doprava a pod nimi pruhy knih přes všechna období, '
        'která vyprávějí – na první pohled vidíte, kam která kniha patří.',
  ),
  (
    Icons.hub_outlined,
    'Strom příběhů',
    'Strom Bible se teď větví na 119 příběhů a ty na postavy, které v nich '
        'vystupují. Oblouky spojují příběhy, které spolu souvisejí '
        '(Obětování Izáka ↔ Kříž, Mana ↔ Chléb života…). Klepněte na příběh '
        'a uvidíte, s čím souvisí a proč.',
  ),
  (
    Icons.timeline,
    '22 červených nití',
    'Nově Světlo, Chléb z nebe, Setkání na hoře, Odpočinutí, Cesta domů, '
        'Kněz, Jméno „Já jsem“, Ženich a nevěsta, Vinice, Bůh si vybírá '
        'slabé a Kámen a skála.',
  ),
  (
    Icons.lightbulb_outline,
    'Verše pro tuto chvíli – víc než verše',
    'Ke každé situaci delší zamyšlení, tři praktické kroky „Co můžu '
        'udělat“ a krátká modlitba.',
  ),
  (
    Icons.dashboard_customize_outlined,
    'Přehlednější aplikace',
    'Studium má čtyři oddíly se štítky nahoře, Hledat hledá všude, '
        'Deník má rychlé odkazy na pokrok, verše nazpaměť a plán čtení.',
  ),
  (
    Icons.self_improvement,
    'Zamyšlení ke každé kapitole',
    'Na konci kapitoly sedm kroků: obecné otázky i tři otázky napsané '
        'právě k této kapitole (pozoruj, pochop, pro můj život). Každá '
        'otázka navazuje na vaši předchozí odpověď.',
  ),
  (
    Icons.account_tree_outlined,
    'Souvislosti v Bibli – velký příběh',
    'Studium → Bible jako celek: strom dvanácti období od stvoření po '
        'nové stvoření a ke každému knihy, proroci, listy a klíčové '
        'kapitoly.',
  ),
  (
    Icons.timeline,
    'Červené nitě',
    'Motivy napříč Biblí (Beránek, Král z Davidova rodu, Voda '
        'života…). U každého místa je vysvětleno, proč navazuje na '
        'předchozí.',
  ),
  (
    Icons.blur_on,
    'Mapa odkazů',
    'Obloukový graf všech kapitol: 3 500 nejsilnějších spojení. Vyberte '
        'knihu a uvidíte, s čím souvisí, včetně konkrétních veršů. '
        'Najdete ho i v úvodu každé knihy.',
  ),
  (
    Icons.donut_large,
    'Církevní rok',
    'Kruh roku s adventem, Vánocemi, postem a Velikonocemi, nejbližší '
        'svátek na stránce Dnes a čtení ke každé době i svátku.',
  ),
  (
    Icons.event_note_outlined,
    'Sezónní plány čtení',
    'Advent (24 dní), Postní doba (40 dní) a Velikonoce (50 dní) – '
        'najdete je v plánech i v Církevním roce.',
  ),
  (
    Icons.text_fields,
    'Ozdobná iniciála',
    'Kapitola začíná velkým písmenem jako v tištěné Bibli, text ho '
        'obtéká. Vypnout jde v Nastavení.',
  ),
  (
    Icons.manage_search,
    'Hledání v Deníku',
    'Lupa v Deníku najde záložky, poznámky i zvýraznění podle knihy, '
        'odkazu nebo textu poznámky. Zvýraznění filtrujete podle barvy.',
  ),
  (
    Icons.translate,
    'Verš ve všech překladech',
    'Klepněte na verš → Studovat → Překlady: verš ve všech stažených '
        'překladech pod sebou (podržením zkopírujete).',
  ),
  (
    Icons.style_outlined,
    'Opakování veršů nazpaměť',
    'Doporučené verše přidáte jedním klepnutím, „Opakovat vše“ vás '
        'vyzkouší jako kartičky.',
  ),
  (
    Icons.event_available_outlined,
    'Plán čtení',
    'Karta plánu ukazuje, zda jste napřed, nebo pozadu, a odškrtává už '
        'přečtené kapitoly.',
  ),
  (
    Icons.today_outlined,
    'Na dnešek',
    'Na stránce Dnes otázka dne z kvízu a připomínka veršů k opakování '
        'a modliteb.',
  ),
  (
    Icons.diversity_1_outlined,
    'Související postavy',
    'V medailonu postavy klepnete na příbuzné a přejdete na jejich '
        'medailon.',
  ),
  (
    Icons.palette_outlined,
    'Barvy aplikace',
    'V Nastavení si vyberte barvu: zlatou, olivovou, modrou, švestkovou '
        'nebo terakotu.',
  ),
  (
    Icons.volunteer_activism_outlined,
    'Modlitební seznam',
    'V Deníku zapisujte, za co se modlíte, a označujte vyslyšené '
        'modlitby. „Čas modlitby“ vás jimi provede jednu po druhé.',
  ),
  (
    Icons.emoji_events_outlined,
    'Biblický kvíz',
    '77 otázek ve Studiu – po každé odpovědi uvidíte verš, kde je '
        'odpověď.',
  ),
  (
    Icons.timer_outlined,
    'Délka kapitoly',
    'V záhlaví kapitoly počet veršů, odhad času čtení a značka '
        '„přečteno“.',
  ),
  (
    Icons.playlist_add_check,
    'Označení přečteného',
    'Co jste četli dřív mimo aplikaci, si odškrtnete v Mém pokroku – '
        'po kapitolách, knihách i celých oddílech.',
  ),
  (
    Icons.landscape_outlined,
    'Nový vzhled',
    'Stránka Dnes s krajinou podle denní doby, Studium jako barevné '
        'dlaždice.',
  ),
  (
    Icons.insights,
    'Můj pokrok',
    'Kalendář čtení, odznaky a mapa přečtené Bible. Klepněte na '
        'statistiky na stránce Dnes.',
  ),
  (
    Icons.tab_outlined,
    'Čtecí karty',
    'Víc míst v Bibli najednou – každá karta i v jiném překladu.',
  ),
  (
    Icons.psychology_outlined,
    'Verše nazpaměť',
    'Klepněte na verš a zvolte „Učit se“.',
  ),
  (
    Icons.lightbulb_outline,
    'Biblická témata',
    '38 témat víry a života se shrnutím a klíčovými místy.',
  ),
  (
    Icons.self_improvement,
    'Zamyšlení nad kapitolou',
    'Na konci každé kapitoly čtyři otázky; odpovědi se uloží do Deníku.',
  ),
  (
    Icons.event_note_outlined,
    'Plány čtení',
    'Vlastní plán z vybraných knih, Bible v kostce a další.',
  ),
  (
    Icons.diversity_3_outlined,
    'Víc studijního obsahu',
    '160 medailonů postav, 128 aplikačních poznámek, 15 tabulek.',
  ),
];

Future<void> showWhatsNew(BuildContext context) => showAppSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheet) {
    final theme = Theme.of(sheet);
    final palette = AppPalette.of(sheet);
    return SizedBox(
      height: MediaQuery.sizeOf(sheet).height * 0.9,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [palette.gold, palette.heroEnd],
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  S.whatsNew,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  S.whatsNewIntro,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.muted,
                  ),
                ),
                const SizedBox(height: 16),
                for (final (icon, title, text) in _items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.gold.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: palette.gold),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: theme.textTheme.titleSmall),
                              const SizedBox(height: 2),
                              Text(
                                text,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.muted,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Tlačítka vždy vidět, bez posouvání.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(sheet).pop();
                      openGuide(context);
                    },
                    child: const Text(S.guide),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheet).pop(),
                    child: const Text(S.letsGo),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  },
);
