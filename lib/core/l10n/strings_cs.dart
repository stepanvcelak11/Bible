/// Všechny texty uživatelského rozhraní – aplikace je pouze česky.
///
/// Řetězce jsou na jednom místě, aby bylo snadné je sjednotit (a případně
/// později převést na ARB/gen-l10n). V kódu UI se nepoužívají literály.
library;

import '../../domain/services/church_year.dart';

abstract final class S {
  static const appName = 'Bible';

  // Zákony a obecné pojmy
  static const oldTestament = 'Starý zákon';
  static const newTestament = 'Nový zákon';
  static const chapter = 'Kapitola';
  static const verse = 'Verš';
  static const bookmarks = 'Záložky';
  static const notes = 'Poznámky';
  static const highlights = 'Zvýraznění';
  static const search = 'Hledat';

  // Výběr překladu
  static const selectTranslation = 'Vybrat překlad';
  static const translation = 'Překlad';
  static const compareWith = 'Porovnat s překladem';
  static const compareTranslations = 'Porovnat dva překlady';
  static const compareOff = 'Vypnout porovnání';
  static const swapTranslations = 'Prohodit překlady';
  static const noOtherTranslation =
      'Pro porovnání je potřeba alespoň dva překlady.';

  // Navigace
  static const previousChapter = 'Předchozí kapitola';
  static const nextChapter = 'Další kapitola';
  static const nextBook = 'Další kniha';
  static String chapterOfBook(int c, int n) => 'Dočteno $c z $n kapitol knihy';
  static const chapterMissing =
      'Tato kapitola v překladu chybí (překlady se mohou lišit v číslování).';

  // Chyby a stavy
  static const loading = 'Načítám…';
  static const errorTitle = 'Něco se pokazilo';
  static const errorLoadChapter = 'Kapitolu se nepodařilo načíst.';
  static const retry = 'Zkusit znovu';
  static const dataMissingTitle = 'Chybí data Bible';
  static const dataMissingBody =
      'Aplikace neobsahuje databázi překladů. Sestavte ji příkazem\n\n'
      'python3 tool/build_bible_db.py --fetch\n\n'
      'a aplikaci znovu sestavte.';

  // Čtečka a výběr knih
  static const chooseBook = 'Vybrat knihu';
  static const menu = 'Nabídka';
  static const journal = 'Deník';
  static const settings = 'Nastavení';

  // Akce s verši
  static const highlight = 'Zvýraznit';
  static const removeHighlight = 'Odebrat zvýraznění';
  static const addBookmark = 'Přidat záložku';
  static const removeBookmark = 'Odebrat záložku';
  static const bookmark = 'Záložka';
  static const addNote = 'Přidat poznámku';
  static const editNote = 'Upravit poznámku';
  static const note = 'Poznámka';
  static const copy = 'Kopírovat';
  static const share = 'Sdílet';
  static const copied = 'Zkopírováno do schránky';
  static const tabTranslations = 'Překlady';
  static const translationsCompareHint =
      'Stáhněte si další překlady a uvidíte tu verš ve všech vedle sebe.';
  static const cancelSelection = 'Zrušit výběr';
  static const notePlaceholder = 'Vaše myšlenky k tomuto místu…';
  static const save = 'Uložit';
  static const delete = 'Smazat';
  static const deleted = 'Smazáno';
  static const undo = 'Zpět';
  static const close = 'Zavřít';
  static const clearSearch = 'Smazat hledání';
  static String chapterLength(int verses, int minutes) =>
      '$verses ${_plural(verses, 'verš', 'verše', 'veršů')} · ≈ $minutes min';
  static const chapterAlreadyRead = 'přečteno';
  static const deleteNoteQuestion = 'Smazat poznámku?';
  static const cancel = 'Zrušit';

  // Hledání
  static const searchHint = 'Co hledáte? Verš, téma, mapa, postava…';
  static const searchAll = 'Celá Bible';
  static const searchEmptyTitle = 'Chytré hledání v celé aplikaci';
  static const searchEmptyBody =
      'Napište, co vás zajímá – najde verše v Bibli i všechno ostatní: '
      'témata, kurzy, plány čtení, zamyšlení a poznámky ke kapitolám, '
      'místa na mapě, postavy, úvody ke knihám, časovou osu i funkce '
      'aplikace. Rozumí i dotazům jako „mapa Jeruzaléma“ nebo „plán '
      'evangelia“. Diakritiku ani přesné tvary psát nemusíte.';
  static const searchInApp = 'V aplikaci';
  static const noVersesWithWords =
      'V textu Bible se tato slova přesně nevyskytují – zkuste výsledky '
      'výše nebo hledání podle myšlenky.';
  static const bestMatch = 'Nejlepší shoda';
  static String verseNotesFor(int v) => 'Poznámky k verši $v';
  static const verseNotesIntro =
      'Co to tehdy znamenalo, zajímavosti a vysvětlení pojmů.';
  static const glossaryLabel = 'Slovníček';
  static String allAppResults(int n) => 'Všechny výsledky v aplikaci ($n)';
  static const versesInBible = 'Verše v Bibli';
  static String showMoreCount(int n) => 'Zobrazit další ($n)';
  static String moreResultKinds(int n) => 'Další druhy výsledků ($n)';
  static const searchNoResults = 'Nic nenalezeno';
  static String searchResultCount(int n, {required bool limited}) =>
      limited ? 'Zobrazeno prvních $n výsledků' : _results(n);
  static String _results(int n) => switch (n) {
    1 => '1 výsledek',
    >= 2 && <= 4 => '$n výsledky',
    _ => '$n výsledků',
  };

  // Deník
  static const journalIntro =
      'Vaše záložky, poznámky, zvýraznění a modlitby. Vše zůstává jen v tomto '
      'zařízení; smazání = přejetí doleva.';
  static const journalEmptyBookmarks =
      'Zatím žádné záložky.\nPřidáte je klepnutím na verš.';
  static const journalEmptyNotes =
      'Zatím žádné poznámky.\nPřidáte je klepnutím na verš.';
  static const journalEmptyHighlights =
      'Zatím žádná zvýraznění.\nPřidáte je klepnutím na verš.';

  // Nastavení
  static const appearance = 'Vzhled';
  static const theme = 'Motiv';
  static const themeSystem = 'Systém';
  static const themeLight = 'Světlý';
  static const themeSepia = 'Sépie';
  static const themeDark = 'Tmavý';
  static const themeCandle = 'Svíčka';
  static const readingFont = 'Písmo textu';
  static const fontLiterata = 'Knižní';
  static const fontGaramond = 'Klasické';
  static const fontAtkinson = 'Čitelné';
  static const background = 'Pozadí';
  static const accentColor = 'Barva';
  static const accentGold = 'Zlatá';
  static const accentOlive = 'Olivová';
  static const accentOcean = 'Modrá';
  static const accentPlum = 'Švestková';
  static const accentTerracotta = 'Terakota';
  static const readAloud = 'Předčítání';
  static const shareVerse = 'Sdílet verš';
  static const shareAsImage = 'Obrázek';
  static const shareAsText = 'Text';
  static const cardNight = 'Večer';
  static const cardPaper = 'Papír';
  static const cardDawn = 'Svítání';
  static const readAloudUnavailable = 'Toto zařízení neumí předčítat text.';
  static const readAloudNoCzechVoice =
      'Nenašel jsem český hlas, text přečte jiný hlas. Na iPhonu ho přidáte '
      'v Nastavení → Zpřístupnění → Předčítaný obsah → Hlasy → Čeština.';
  static const pause = 'Pozastavit';
  static const resume = 'Pokračovat';
  static const stop = 'Zastavit';
  static const backgroundPlain = 'Jednobarevné';
  static const backgroundPaper = 'Papír';
  static const backgroundGlow = 'Záře';
  static const backgroundSky = 'Obloha';
  static const fontSize = 'Velikost písma';
  static const lineHeight = 'Řádkování';
  static const margins = 'Okraje';
  static const showVerseNumbers = 'Čísla veršů';
  static const dropCap = 'Ozdobná iniciála';
  static const dropCapHint =
      'Velké první písmeno kapitoly jako v tištěné Bibli';
  static const illustrations = 'Ilustrace';
  static const illustrationsHint =
      'Jednoduché kresby k příběhům přímo v textu Bible';
  static const inlineNotes = 'Poznámky v textu';
  static const inlineNotesHint =
      'Malá barevná šipka u verše: co to tehdy znamenalo, zajímavosti '
      'a vysvětlení pojmů (mince, míry, zvyky)';
  static const noteContext = 'V té době';
  static const noteCurio = 'Zajímavost';
  static const noteLife = 'Pro život';
  static const noteMeaning = 'Význam';
  static const noteHide = 'Skrýt poznámky v textu';
  static const resetAppearance = 'Obnovit výchozí vzhled';
  static const previewText =
      'Na počátku bylo Slovo, a to Slovo bylo u Boha, a Bůh byl to Slovo.';
  static const backup = 'Záloha';
  static const backupInfo =
      'Poznámky, záložky, zvýraznění, přípravy, modlitby i pokrok (plán '
      'čtení, kurzy, kvíz) jsou uložené jen v tomto zařízení. Zálohu si '
      'uložte do Souborů nebo pošlete sami sobě – obnovou se vše sloučí.';
  static const exportBackup = 'Uložit zálohu';
  static const importBackup = 'Obnovit ze zálohy';
  static const backupNever = 'Zatím jste zálohu neuložili';
  static String backupLast(DateTime d) {
    final days = DateTime.now().difference(d).inDays;
    return switch (days) {
      0 => 'Naposledy dnes',
      1 => 'Naposledy včera',
      < 5 => 'Naposledy před $days dny',
      _ =>
        'Naposledy ${d.day}. ${d.month}. ${d.year}'
            '${days > 30 ? ' – je čas na novou' : ''}',
    };
  }

  static const backupInvalid = 'Soubor není platná záloha.';
  static String backupImported(int n) => 'Obnoveno položek: $n';
  static const about = 'O aplikaci';
  static const aboutBody =
      'Soukromá čtečka Bible. Bez reklam, účtů a sledování – vše zůstává '
      'v tomto zařízení a funguje bez internetu.';
  static const translations = 'Překlady';

  // Navigace aplikace
  static const tabToday = 'Dnes';
  static const tabBible = 'Bible';
  static const tabSearch = 'Hledat';
  static const tabMaps = 'Mapy';
  static const tabStudy = 'Studium';
  static const tabJournal = 'Deník';

  // Čtečka – rozšíření
  static const footnote = 'Poznámka překladu';
  static const bookIntro = 'Úvod ke knize';
  static String placesInChapter(int n) => switch (n) {
    1 => '1 místo na mapě',
    >= 2 && <= 4 => '$n místa na mapě',
    _ => '$n míst na mapě',
  };
  static const study = 'Studovat';
  static const paragraphMode = 'Text v odstavcích';
  static const paragraphModeHint =
      'Jako v tištěné Bibli (u překladů s členěním, např. B21).';

  // Úvod ke knize
  static const author = 'Autor';
  static const written = 'Doba';
  static const theme2 = 'Hlavní téma';
  static const outline = 'Obsah knihy';
  static const keyVerses = 'Klíčové verše';
  static const readBook = 'Číst knihu';

  // Studium verše
  static const original = 'Originál';
  static const crossRefs = 'Souvislosti';
  static const studyPackTitle = 'Studijní balíček';
  static const studyPackBody =
      'Původní hebrejský a řecký text slovo po slově, slovník s českými '
      'významy a 87 000 souvislostí mezi verši. Stáhne se jednou a pak '
      'funguje bez internetu.';
  static String studyPackDownload(String size) => 'Stáhnout ($size)';
  static const studyPackInstalled = 'Studijní balíček je stažený';
  static const studyPackRemove = 'Odstranit studijní balíček';
  static const studyPackCredits =
      'Původní text a slovník: STEPBible.org (CC BY 4.0). Souvislosti a '
      'místa: OpenBible.info (CC BY 4.0). Mapa: Natural Earth.';
  static const downloading = 'Stahuji…';
  static const processing = 'Zpracovávám…';
  static const saving = 'Ukládám…';
  static const noOriginal = 'K tomuto verši není původní text k dispozici.';
  static const noCrossRefs = 'K tomuto verši nejsou žádné souvislosti.';
  static const englishMeaning = 'Anglický výklad (STEPBible)';
  static const czechMeaning = 'Význam';
  static const grammar = 'Tvar';
  static const strongNumber = 'Strongovo číslo';
  static String occurrencesCount(int n) => 'Vyskytuje se $n×';
  static const showOccurrences = 'Kde všude se vyskytuje';
  static const originalHint =
      'Klepněte na slovo pro slovník. Pořadí slov je podle původního textu.';

  // Dnes
  static const goodMorning = 'Dobré ráno';
  static const goodDay = 'Dobrý den';
  static const goodEvening = 'Dobrý večer';
  static const verseOfDay = 'Verš dne';
  static const continueReading = 'Pokračovat ve čtení';
  static const streak = 'dní v řadě';
  static String streakDays(int n) => switch (n) {
    1 => '1 den v řadě',
    >= 2 && <= 4 => '$n dny v řadě',
    _ => '$n dní v řadě',
  };
  static const thisWeek = 'kapitol tento týden';
  static const totalRead = 'přečteno celkem';
  static const readingPlan = 'Plán čtení';
  static const choosePlan = 'Vybrat plán čtení';
  static const planIntro =
      'Pravidelné čtení po malých dávkách. Pokrok se ukládá jen ve vašem zařízení.';
  static const startPlan = 'Začít';
  static const stopPlan = 'Ukončit plán';
  static String planDay(int day, int total) => 'Den $day z $total';
  static const planDone = 'Plán je dokončen. Skvělá práce!';
  static const markDone = 'Hotovo';
  static String planDayShort(int d) => 'Den $d';
  static String planDaysRange(int a, int b) => 'Dny $a–$b';
  static const planToday = 'dnes';
  static const planUndo = 'Vrátit';
  static String chaptersCount(int n) =>
      '$n ${_plural(n, 'kapitola', 'kapitoly', 'kapitol')}';
  static String minutesPerDay(int n) => '≈ $n min denně';
  static String planDaysDone(int done, int all) => '$done z $all dní hotovo';
  static const planAbout = 'O plánu';
  static const planTips = 'Jak na to';
  static const planWhatWhen = 'Co se kdy čte';
  static const planDayByDay = 'Den po dni';
  static const planDetail = 'Podrobnosti a rozpis';
  static const planActive = 'právě čtete';
  static const recentlyRead = 'Nedávno čteno';
  static const explore = 'Objevovat';
  static const exploreMaps = 'Biblické mapy';
  static const exploreMapsHint = 'Místa a cesty';
  static const plans = 'Plány měst a staveb';
  static const plansHint = 'Jeruzalém, svatostánek, chrám, dům…';
  static const plansIntro =
      'Schematické plány podle biblického popisu a archeologických '
      'rekonstrukcí. Klepněte na číslo v plánu nebo na odkaz u popisu.';
  static const planHint = 'Klepněte na číslo; plán jde přiblížit dvěma prsty.';
  static String planForChapter(String title) => 'Plán: $title';
  static const exploreIntros = 'Úvody ke knihám';
  static const exploreIntrosHint = 'Autor, doba, téma';
  static const exploreTranslations = 'Překlady';
  static const exploreTranslationsHint = 'B21, ČEP, ČSP…';
  static const situations = 'Verše do situací';
  static const myReading = 'Moje čtení';
  static const markReadEarlier = 'Co už mám přečtené';
  static String finishEstimate(String date, String pace) =>
      'Při současném tempu ($pace kapitoly denně za poslední měsíc) '
      'dočtete celou Bibli kolem $date.';
  static const longPressToMark =
      'Podržením kapitoly ji označíte jako přečtenou.';
  static const markReadEarlierShort = 'Označit přečtené';
  static const markReadHint =
      'Četli jste něco dřív mimo aplikaci? Klepněte na knihu a odškrtněte '
      'kapitoly, nebo použijte „Označit přečtené“.';
  static const markReadEarlierIntro =
      'Označte, co jste přečetli dříve mimo aplikaci. Započítá se to do '
      'přečtené Bible i do odznaků, ale ne do kalendáře a série dní.';
  static const byParts = 'Po oddílech';
  static const markPartDone = 'Označit';
  static String chaptersOf(int done, int all) => '$done z $all kapitol';
  static const confirm = 'Potvrdit';
  static const markSingleBooksHint =
      'Jednotlivé knihy a kapitoly označíte klepnutím na knihu v přehledu '
      '„Bible po knihách“.';
  static String markPartConfirm(String name) =>
      'Označit „$name“ jako přečtené?';
  static String chaptersDone(int done, int all) =>
      'Přečteno $done z $all kapitol';
  static const markWholeBook = 'Celá kniha';
  static const unmarkAll = 'Zrušit vše';
  static String unmarkBookConfirm(String name) =>
      'Zrušit záznamy o přečtení celé knihy $name? Smaže to i kapitoly '
      'přečtené v aplikaci.';
  static const tapChapterHint =
      'Klepnutím na kapitolu ji označíte jako přečtenou (nebo označení '
      'zrušíte).';
  static const whatsNew = 'Co je nového';
  static const whatsNewIntro = 'Velká aktualizace aplikace – přehled novinek.';
  static const letsGo = 'Začít';
  static const progress = 'Můj pokrok';
  static const progressHint = 'Kalendář čtení, odznaky, přečtené knihy';
  static const ofBible = 'Bible';
  static const longestStreak = 'nejdelší série';
  static const chaptersReadLabel = 'přečtených kapitol';
  static const daysRead = 'dní se čtením';
  static const readingCalendar = 'Kalendář čtení';
  static String badgesCount(int earned, int all) => 'Odznaky $earned/$all';
  static const bibleByBooks = 'Bible po knihách';
  static const less = 'méně';
  static const more = 'více';
  static const reflection = 'Zamyšlení nad kapitolou';
  static const reflectionHintShort =
      'Sedm kroků s otázkami právě k této kapitole';
  static const reflectionPrefix = 'Zamyšlení: ';
  static String reflectionTitle(String book, int chapter) =>
      '$reflectionPrefix$book $chapter';
  static const reflectionIntro =
      'Odpovězte na kterékoli otázky – stačí pár slov. Odpovědi se uloží '
      'jako poznámka do Deníku.';
  static const reflectionHint = 'Vaše odpověď…';
  static const reflectionSave = 'Uložit do Deníku';
  static const reflectionSaved = 'Zamyšlení uloženo do Deníku';
  static const reflectionAbout = 'O kapitole';
  static const reflectionNext = 'Další';
  static const reflectionBack = 'Zpět';
  static const reflectionSkip = 'Přeskočit';
  static const reflectionDone = 'Shrnutí';
  static const reflectionSaveShort = 'Uložit';
  static const reflectionPrevious = 'Navazuje na vaši odpověď';
  static const reflectionSummary = 'Vaše zamyšlení';
  static const reflectionEmpty =
      'Zatím jste nic nenapsali. Vraťte se k otázkám – stačí pár slov.';
  static const reflectionAddPrayer = 'Přidat poslední odpověď do modliteb';
  static String reflectionStep(int i, int n) => 'Krok $i z $n';
  static const reflectionText = 'Text kapitoly';
  static const reflectionFindInText = 'Hledat odpověď v textu';
  static const reflectionTextHint =
      'Klepnutím na verš ho připíšete k odpovědi.';
  static const stepNotice = 'Všímej si';
  static const stepObserve = 'Pozoruj';
  static const stepUnderstand = 'Pochop';
  static const stepGod = 'O Bohu';
  static const stepHuman = 'O člověku';
  static const stepLife = 'Pro můj život';
  static const stepPray = 'Krok a modlitba';
  static const customPlan = 'Vlastní plán';
  static const customPlanHint = 'Vyberte knihy a za kolik dní je přečtete';
  static const customPlanIntro =
      'Vyberte knihy, které chcete přečíst, a za kolik dní. Kapitoly se '
      'rovnoměrně rozdělí do jednotlivých dní.';
  static const quickChoice = 'Rychlý výběr';
  static const clearSelection = 'Zrušit výběr';
  static const planLength = 'Délka plánu';
  static String daysCount(int n) => n == 1
      ? '1 den'
      : n < 5
      ? '$n dny'
      : '$n dní';
  static const customPlanPick = 'Vyberte alespoň jednu knihu.';
  static String customPlanSummary(int books, int chapters, String perDay) =>
      'Knih: $books · kapitol: $chapters · asi $perDay kapitoly denně';
  static const presetNt = 'Nový zákon';
  static const presetGospels = 'Evangelia';
  static const presetPaul = 'Pavlovy listy';
  static const presetOt = 'Starý zákon';
  static const presetTorah = 'Pět knih Mojžíšových';
  static const presetWisdom = 'Mudroslovné knihy';
  static const presetProphets = 'Proroci';
  static const presetBible = 'Celá Bible';
  static const topics = 'Biblická témata';
  static const topicsHint = 'Milost, modlitba, odpuštění, církev…';
  static String topicsCount(int n) =>
      '$n témat – výklad, zajímavosti a klíčová místa';
  static const topicsIntro =
      'Co Bible říká o hlavních tématech víry a života – výklad, '
      'zajímavosti a klíčová místa. Klepněte na téma nebo vyberte oblast.';
  static const findTopic = 'Hledat téma';
  static const keyPassages = 'Klíčová místa';
  static const deeper = 'Do hloubky';
  static const toReflect = 'K zamyšlení';
  static const didYouKnow = 'Věděli jste?';
  static const forLifeStep = 'Pro život';
  static const courses = 'Studijní kurzy';
  static const studyStepByStep = 'Studium krok za krokem';
  static const coursesHint =
      'Krátké lekce s výkladem, zajímavostmi a otázkami – krok za krokem';
  static const coursesIntro =
      'Každý kurz má několik lekcí na pár minut: výklad, texty k přečtení, '
      'zajímavosti z biblické doby a otázky k zamyšlení. Hotové lekce si '
      'aplikace pamatuje.';
  static String lessonsCount(int n) =>
      '$n ${_plural(n, 'lekce', 'lekce', 'lekcí')}';
  static String lessonsProgress(int done, int all) => '$done z $all lekcí';
  static String lessonOf(int i, int n) => 'Lekce $i z $n';
  static const lessonRead = 'Čtení';
  static const lessonDone = 'Hotovo';
  static const lessonMarkDone = 'Označit jako hotové';
  static const lessonNext = 'Další lekce';
  static const lessonPrev = 'Předchozí';
  static const courseStart = 'Začít kurz';
  static String courseContinue(int i) => 'Pokračovat lekcí $i';
  static const courseFinished = 'Kurz dokončen – skvělá práce!';
  static const courseRestart = 'Projít znovu';
  static const courseReset = 'Vymazat pokrok';
  static const courseFinishedTitle = 'Dokončili jste kurz';
  static const factOfDay = 'Zajímavost dne';
  static const todayStudy = 'Ke studiu';
  static const lessonLabel = 'Lekce';
  static const memory = 'Verše nazpaměť';
  static String _plural(int n, String one, String few, String many) =>
      n == 1 ? one : (n >= 2 && n <= 4 ? few : many);
  static const quiz = 'Biblický kvíz';
  static const quizHint = 'Otestujte se – po každé otázce verš';
  static const quizIntro =
      'Deset otázek z celé Bible. Po každé odpovědi uvidíte místo, kde se '
      'odpověď najde – kvíz je tak i rychlé opakování.';
  static const quizAll = 'Celá Bible';
  static const forToday = 'Na dnešek';
  static String planBehind(int n) =>
      'Pozadu o $n ${_plural(n, 'den', 'dny', 'dní')} – nevadí, pokračujte';
  static String planAhead(int n) =>
      'Napřed o $n ${_plural(n, 'den', 'dny', 'dní')}';
  static const planOnTrack = 'Přesně podle plánu';
  static const quizOfDay = 'Otázka dne';
  static const journalSearch = 'Hledat v deníku';
  static const journalQuickProgress = 'Můj pokrok';
  static const journalQuickPlan = 'Plán čtení';
  static const journalSearchHint = 'Kniha, odkaz nebo text poznámky…';
  static const journalNoMatch = 'Nic neodpovídá hledání.';
  static const journalAllColors = 'Vše';
  static const journalAll = 'Vše';
  static const journalReflections = 'Zamyšlení';
  static const journalPlainNotes = 'Poznámky';
  static const journalRecent = 'Nejnovější';
  static const journalByBook = 'Podle knih';
  static const journalSort = 'Řazení';
  static const edit = 'Upravit';
  static const inviteStartText =
      'Bible je místo setkání s Bohem. Stačí deset minut a jedna kapitola – '
      'Markovo evangelium je krátké a živé.';
  static const inviteStartButton = 'Začít: Marek 1';
  static const whereToStart = 'Dobrý začátek';
  static const inviteBackText = 'Vítejte zpět.';
  static String inviteBackButton(int psalm) => 'Krátký začátek: Žalm $psalm';
  static const studyDaily = 'Každý den';
  static const holdVerseHint = 'Podržením verše: záložka, kopírování a sdílení';
  static const openChapter = 'Otevřít kapitolu';
  static const connections = 'Souvislosti v Bibli';
  static const connectionsHint =
      'Velký příběh, červené nitě a mapa odkazů – jak spolu části Bible '
      'souvisejí';
  static const connectionsWhole = 'Bible jako celek';
  static const tabStory = 'Příběh';
  static const tabTree = 'Strom';
  static const treeHint =
      'Přibližujte prsty: z celé Bible se větví zákony, období, příběhy '
      'a nakonec postavy. Oblouky spojují příběhy, které spolu souvisejí. '
      'Klepněte na uzel.';
  static const treeWhole = 'Celá Bible';
  static const treeEraDetail = 'Podrobnosti';
  static const treeRead = 'Číst';
  static const treePerson = 'Medailon';
  static const treeLinks = 'Souvisí s';
  // Příprava kázání a programů.
  static const preps = 'Příprava kázání a programů';
  static const prepsShort = 'Přípravy';
  static const prepJoinTip = 'Při kázání ukázat spolu s předchozím';
  static const prepJoinedTip = 'Ukázat zvlášť (na vlastní obrazovce)';
  static const prepJoinedLabel = 'Na stejné obrazovce jako předchozí';
  static const prepSlideMode = 'Co ukázat najednou';
  static const prepLayout = 'Rozvržení obrazovky';
  static const prepExportTitle = 'Exportovat a poslat';
  static const prepExportIntro =
      'Pošlete přípravu někomu jinému, nebo ji přeneste do svého dalšího '
      'zařízení.';
  static const prepExportDoc = 'Dokument k tisku nebo PDF';
  static const prepExportDocHint =
      'Přehledná stránka s verši – otevře se v prohlížeči, jde vytisknout '
      'nebo uložit jako PDF.';
  static const prepExportTxt = 'Textový soubor';
  static const prepExportTxtHint = 'Prostý text (.txt) pro e-mail nebo Word.';
  static const prepExportShare = 'Sdílet jako text';
  static const prepExportShareHint = 'Do zprávy, e-mailu nebo poznámek.';
  static const prepExportCopyHint = 'Celý text do schránky.';
  static const prepSendDevice = 'Přenést na jiné zařízení';
  static const prepSendDeviceHint =
      'Soubor pro tuto aplikaci (např. z počítače do tabletu) – i s '
      'rozvržením a nastavením kázání.';
  static const prepExportFooter = 'Připraveno v aplikaci Bible.';
  static const prepOverview = 'Přehled obrazovek';
  static const prepOverviewTitle = 'Úvod';
  static const prepTapZones = 'Ukazovat oblasti pro klepnutí';
  static const prepPresentView = 'Zobrazení';
  static const prepViewSingle = 'Jedna obrazovka';
  static const prepViewTwo = 'Teď a dál (dva sloupce)';
  static const prepViewThree = 'Bylo · teď · bude (tři sloupce)';
  static const prepViewWas = 'BYLO';
  static const prepViewNow = 'TEĎ';
  static const prepViewNext = 'DÁL';
  static const prepViewEnd = 'Konec';
  static const prepBack = 'Zpět';
  static const prepForward = 'Dál';
  static const prepMarks = 'Zvýraznit slova';
  static String prepMarksCount(int n) => 'Zvýrazněná slova: $n';
  static const prepMarksIntro =
      'Klepněte na slova, která mají být při kázání zlatě zvýrazněná '
      '(ve všech zvolených překladech).';
  static const prepMarksNone = 'Text verše se nepodařilo načíst.';
  static const prepPreached = 'Kázáno';
  static const prepPreachedAdd = 'Zapsat kázání';
  static const prepPreachedAsk = 'Zapsat toto kázání?';
  static const prepPreachedAskBody =
      'Uloží se datum a místo. Až budete příště připravovat kázání nad '
      'stejným textem, aplikace vám připomene, kdy a kde zaznělo.';
  static const prepPreachedPlace = 'Kde (sbor, místo)';
  static const prepPreachedSave = 'Zapsat';
  static const prepPreachedLater = 'Teď ne';
  static const prepPreachedDelete = 'Smazat záznam';
  static String prepPreachedTimes(int n) => 'kázáno $n×';
  static const prepAlreadyPreached = 'Nad tímto textem už zaznělo vaše kázání';
  static const prepTabJournal = 'Z deníku';
  static const prepJournalIntro =
      'Vložte do přípravy své poznámky, záložky a zvýrazněné verše z deníku.';
  static const prepJournalEmpty = 'Tady zatím nic není.';
  static const prepExportQuestions = 'Otázky pro skupinku';
  static const prepExportQuestionsHint =
      'List s otázkami k rozhovoru (a textem) k vytištění nebo poslání.';
  static const prepNoQuestions =
      'V přípravě zatím nejsou žádné otázky – přidejte blok Otázka.';
  static const prepQuestionsTitle = 'Otázky k rozhovoru';
  static const prepQuestionLabel = 'Otázka';
  static const prepIllustrationLabel = 'Ilustrace';
  static const prepIdeaLabel = 'Nápad';
  static const prepImport = 'Načíst ze souboru';
  static const prepImportButton = 'Načíst přípravu z jiného zařízení';
  static const prepImportInvalid =
      'Tento soubor neobsahuje přípravu. Vyberte soubor uložený přes '
      '„Přenést na jiné zařízení“.';
  static String prepImportExists(String file, String here) =>
      'Tato příprava už v zařízení je.\n\nV souboru: upraveno $file\n'
      'V zařízení: upraveno $here\n\nNahradit ji verzí ze souboru, nebo '
      'uložit jako kopii?';
  static const prepImportReplace = 'Nahradit';
  static const prepImportCopy = 'Uložit kopii';
  static String prepImported(int n) =>
      n == 1 ? 'Příprava načtena.' : 'Načteno příprav: $n.';
  static const prepHowDevices =
      'Na jiném zařízení: v přípravě ⋮ → Přenést na jiné zařízení, soubor '
      'si pošlete (e-mail, cloud) a tady ho otevřete ikonou nahoře.';
  static const prepRehearsal = 'Zkouška';
  static const prepRehearsalMenu = 'Zkušební kázání a rozvržení';
  static const prepEditScreen = 'Upravit obrazovku (zkouška)';
  static const prepEditDone = 'Hotovo';
  static const prepEditHint =
      'Táhněte bloky, kam je chcete mít, roh mění velikost. Klepnutím blok '
      'vyberete a nastavíte, kdy se objeví a jak velké má písmo.';
  static const prepAppears = 'Objeví se';
  static const prepStepNow = 'hned';
  static String prepStepAt(int n) => 'na $n. klepnutí';
  static const prepStepEarlier = 'Dřív';
  static const prepStepLater = 'Později';
  static const prepFullWidth = 'Přes celou šířku';
  static const prepPrevScreen = 'Předchozí obrazovka';
  static const prepNextScreen = 'Další obrazovka';
  static const prepResetScreen = 'Automaticky rozmístit';
  static const prepTranslationsTitle = 'Překlady verše';
  static const prepTranslationsHint =
      'Vyberte jeden nebo víc překladů – při kázání se ukážou všechny.';
  static const prepParallel = 'Překlady vedle sebe';
  static const prepParallelHint =
      'Jinak se ukážou pod sebou. Na úzké obrazovce vždy pod sebou.';
  static const prepParallelShort = 'vedle sebe';
  static const prepMoreTranslations = 'Stáhnout další překlady';
  static const prepPlace = 'Místo při kázání';
  static const prepSlideCustom = 'Podle mého nastavení';
  static const prepSlideCustomHint = 'Bloky spojené ikonou řetízku jsou spolu';
  static const prepSlideSingle = 'Po jednom bloku';
  static const prepSlideSections = 'Celé body najednou';
  static const prepSlideSectionsHint = 'Bod osnovy se vším, co pod ním je';
  static const prepsHint =
      'Kázání, biblická hodina, mládež – osnova a poznámky';
  static const prepNew = 'Nová příprava';
  static const prepAction = 'Příprava';
  static const prepIntro =
      'Místo pro tvorbu kázání, biblické hodiny nebo programu: zapisujte '
      'nápady, skládejte osnovu, přidávejte verše a ověřujte myšlenky '
      'v Bibli.';
  static const prepHowTitle = 'Jak na to';
  static const prepHow = [
    'Založte přípravu a vyberte osnovu – základní, výkladovou, příběhovou, '
        'pro pohřeb, svatbu nebo rodinnou bohoslužbu.',
    'Do každého bodu pište přímo pod jeho název; tlačítky „+ Verš“, '
        '„+ Poznámka“ a „+ Otázka“ přidáte další věci přímo do bodu.',
    'Verš vyberete v Bibli: kniha → kapitola → klepněte na verše. '
        'Nebo v Bibli vyberte verše → „Příprava“.',
    'Pomocník (žárovka nahoře) hledá podle myšlenky – i když ji Bible '
        'říká jinými slovy – a ukazuje souvislosti a podklady k textu.',
    'Tip: rozdělená obrazovka – příprava vlevo, Bible vpravo.',
    'Při kázání otevřete prezentační režim s velkým písmem a stopkami.',
  ];
  static const prepUntitled = 'Bez názvu';
  static String prepBlocks(int n) => n == 1
      ? '1 blok'
      : n >= 2 && n <= 4
      ? '$n bloky'
      : '$n bloků';
  static const prepTitle = 'Název';
  static const prepTitleHint = 'Název nebo hlavní myšlenka…';
  static const prepMainPassage = 'Hlavní text';
  static const prepCreate = 'Založit';
  static const add = 'Přidat';
  static const prepHelper = 'Pomocník';
  static const prepPresent = 'Prezentační režim';
  static const prepCopyText = 'Kopírovat jako text';
  static const prepDeleteTitle = 'Smazat tuto přípravu?';
  static const prepDate = 'Datum';
  static String prepStats(int blocks, int words, int minutes) =>
      '${prepBlocks(blocks)} · $words slov · asi $minutes min';
  static const prepLengthOwn = 'slov vašeho textu';
  static const prepLengthBible = 'slov čtené Bible';
  static String prepLengthPace(int wpm) => 'při $wpm slovech/min';
  static String prepSectionLength(int own, int bible, int min) =>
      '$own slov${bible > 0 ? ' + $bible z Bible' : ''} · ≈ $min min';
  static const prepPaceTitle = 'Jak rychle mluvíte?';
  static const prepPaceIntro =
      'Podle tempa se odhaduje délka kázání. Bible se počítá o něco '
      'pomaleji – čte se zřetelně. Tip: změřte si zkoušku kázání a zvolte, '
      'co vám sedí.';
  static const prepPaces = [
    (100, 'Pomalu, s pauzami'),
    (120, 'Klidně'),
    (135, 'Běžně'),
    (150, 'Svižně'),
    (170, 'Rychle'),
  ];
  static String prepPaceWpm(int wpm) => '$wpm slov za minutu';
  static const prepConnections = 'Souvislosti';
  static const prepChangeTo = 'Změnit na';
  static const prepHintHeading = 'Název bodu…';
  static const prepHintNote = 'Poznámka, výklad, myšlenka…';
  static const prepHintVerse = 'Komentář k verši…';
  static const prepHintQuestion = 'Otázka pro posluchače nebo do diskuze…';
  static const prepHintIllustration = 'Příběh, příklad, obraz ze života…';
  static const prepHintIdea = 'Rychlý nápad – rozpracujete později…';
  static const prepAddTo = 'Přidat do přípravy';
  static const prepAddToPrep = 'Přidat do přípravy';
  static const prepAdded = 'Přidáno do přípravy';
  static const prepDragHint = 'Pusťte na místo v přípravě';
  static const prepTextAll = 'Celý text';
  static const prepPreview = 'Náhled přípravy';
  static const prepIdeaMain = 'Hlavní myšlenka';
  static const prepMap = 'Myšlenková mapa';
  static const prepMapBeside = 'Myšlenková mapa vedle';
  static const prepMapOverview = 'Přehled';
  static const prepMapCenterHint = 'Hlavní myšlenka – klepněte a napište';
  static const prepMapItemHint = 'Myšlenka…';
  static const prepMapAddItem = 'Přidat myšlenku';
  static const prepMapRename = 'Přejmenovat';
  static const prepMapColor = 'Jiná barva';
  static const prepMapDeleteBranch = 'Smazat větev';
  static const prepMapNewBranch = 'Větev';
  static const prepMapBranchHint = 'Nadpis – např. Modlitba, Souvislosti…';
  static const prepMapFindVerses = 'Najít verše';
  static const prepMapAddedVerse = 'Přidáno do větve Texty';
  static const prepMapToOutline = 'Převést do osnovy';
  static const prepMapToOutlineAsk =
      'Každá větev s myšlenkami se přidá na konec přípravy jako bod, '
      'myšlenky pod něj (místa z Bible jako verše). Mapa zůstane.';
  static const prepMapCopy = 'Kopírovat shrnutí';
  static const prepMapFit = 'Celá mapa na obrazovku';
  static const prepMapSearch = 'Hledat v mapě';
  static const prepMapSearchHint = 'Hledat v mapě…';
  static const prepMapSearchAll = 'Ve všech přípravách';
  static const mouseSelection = 'Vybírat text myší';
  static const mouseSelectionHint =
      'Tažením označte text a zkopírujte ho (Ctrl+C nebo pravé tlačítko). '
      'Na počítači zapnuto. Na dotykovém displeji ho nechte vypnuté.';
  static const prepTimerOpen = 'S časovačem';
  static const prepTimerTitle = 'Časovač';
  static const prepTimerSave = 'Vložit do přípravy';
  static const prepTimerSaved = 'Body s poznámkami jsou v přípravě';
  static const prepTimerStart = 'Spustit';
  static const prepTimerPause = 'Pozastavit';
  static const prepTimerPrev = 'Předchozí krok';
  static const prepTimerNext = 'Další krok';
  static const prepTimerDone = 'Čas!';
  static const prepTimerNotes = 'Co jsem zjistil';
  static String prepTimerStep(int i, int n) => 'Krok $i z $n';
  static String prepTimerTotal(String t) => 'celkem zbývá $t';
  static String prepTimerLeft(String t) => 'Zbývá $t';
  static String prepTimerNextName(String name) => 'Dál: $name';
  static const prepMapMove = 'Přesunout';
  static const prepMapMoveTo = 'Přesunout do větve';
  static const prepMapNoHits = 'Nic nenalezeno.';
  static String prepMapHits(int n) => n == 0
      ? 'Nic nenalezeno'
      : (n == 1 ? '1 shoda' : (n < 5 ? '$n shody' : '$n shod'));
  static const prepIdeaMainHint = 'O čem to kázání je – jednou větou?';
  static const prepIdeaAim = 'Co si odnést';
  static const prepIdeaAimHint = 'Co si mají lidé odnést nebo udělat?';
  static const prepIdeaShow = 'Ukazovat hlavní myšlenku';
  static const prepIdeaHidden =
      'Hlavní myšlenka je skrytá. Zapnout ji jde v nabídce ⋯.';
  static const prepOutlineTitle = 'Osnova';
  static const prepOutlineIntroLabel = 'Před prvním bodem';
  static const prepOutlineSide = 'Osnova po straně';
  static const prepOutlineEmpty =
      'Zatím žádné body. Přidejte bod tlačítkem + nebo napište /bod.';
  static const prepFoldAll = 'Sbalit vše';
  static const prepUnfoldAll = 'Rozbalit vše';
  static const prepFold = 'Sbalit bod';
  static const prepUnfold = 'Rozbalit bod';
  static String prepFoldedCount(int n) => n == 1
      ? '1 blok skrytý'
      : (n < 5 ? '$n bloky skryté' : '$n bloků skrytých');
  static const prepUndo = 'Zpět';
  static const prepRedo = 'Znovu';
  static const prepAdd = 'Přidat';
  static const prepAddToPoint = 'Přidat do bodu';
  static const prepFocusMode = 'Režim psaní';
  static const prepFocusPrev = 'Předchozí bod';
  static const prepFocusNext = 'Další bod';
  static const prepOnStage = 'Při kázání';
  static const prepJoinMenu = 'Spojit s předchozím (jedna obrazovka)';
  static const prepVersions = 'Historie verzí';
  static const prepVersionsIntro =
      'Aplikace sama ukládá stav přípravy jednou denně (před první změnou '
      'toho dne) a před kázáním. Starší verzi si můžete prohlédnout '
      'a obnovit – současný stav se přitom také uloží.';
  static const prepVersionsEmpty = 'Zatím žádná uložená verze.';
  static const prepVersionSave = 'Uložit verzi teď';
  static const prepVersionSaved = 'Verze uložena';
  static const prepVersionRestore = 'Obnovit tuto verzi';
  static const prepVersionRestored = 'Verze obnovena';
  static const prepVersionRestoreAsk =
      'Obnovit tuto verzi? Současný stav se uloží do historie a jde vrátit.';
  static String prepVersionWords(int words, int points) =>
      '$words slov · $points ${points == 1 ? 'bod' : (points > 1 && points < 5 ? 'body' : 'bodů')}';
  static const prepSlashHint = 'Enter = vložit';
  static String prepSlashVerse(String label) => 'Vložit verš $label';
  static const prepSlashHelp =
      'Tip: na nový řádek napište /J 3,16 a Enter – vloží se verš. '
      'Také /bod, /otázka, /poznámka, /ilustrace, /nápad.';
  static const prepMenuBoard = 'Mapa osnovy (karty)';
  static const prepPreviewBeside = 'Náhled vedle (listovat)';
  static const prepScratch = 'Zápisník';
  static const prepScratchBeside = 'Zápisník vedle';
  static const prepScratchIntro =
      'Volné místo na myšlenky – pište, přepisujte. Hotový odstavec (oddělený '
      'prázdným řádkem) přenesete do přípravy tlačítkem nahoře; přenese se ten, '
      've kterém je kurzor.';
  static const prepScratchHint = 'Myšlenky ke kázání…';
  static const prepScratchMove = 'Přenést odstavec do přípravy jako…';
  static String prepUsesChip(int n) => n == 1
      ? 'Už v 1 přípravě'
      : (n < 5 ? 'Už ve $n přípravách' : 'Už v $n přípravách');
  static const prepUsesTitle = 'kde už jste o tom psal';
  static const prepUsesIntro =
      'Další přípravy, ve kterých tento text je – s tím, co jste k němu '
      'tehdy napsal. Kázané jsou nahoře.';
  static const prepPreachedShort = 'kázáno';
  static const prepSeries = 'Série';
  static const prepSeriesIntro =
      'Kázání na pokračování (např. výklad celé knihy). Přehled série '
      'ukáže pořadí, pokryté kapitoly a navrhne další text.';
  static const prepSeriesHint = 'Název série, např. Galatským';
  static const prepSeriesRemove = 'Vyřadit ze série';
  static const prepSeriesRename = 'Přejmenovat sérii';
  static const prepSeriesNext = 'Další kázání';
  static const prepSeriesOpen = 'Přehled série';
  static String prepSeriesStats(int n, int done) =>
      'Kázání v sérii: $n · odkázáno: $done';
  static const prepSeriesLegend =
      'Plné = odkázáno · světlé = připraveno · prázdné = zbývá';
  static const prepBoard = 'Mapa osnovy';
  static const prepBoardIntro =
      'Body jako sloupce, bloky jako kartičky. Přetáhněte kartičku do '
      'jiného bodu nebo na jiné místo; za záhlaví přetáhnete celý bod. '
      'Klepnutím text upravíte.';
  static const prepBoardIntroColumn = 'Úvod (před prvním bodem)';
  static const prepBoardNewHeading = 'Nový bod';
  static const prepBoardAddHeading = 'Přidat bod';
  static const prepBoardEmpty = 'Zatím prázdné – přetáhněte sem kartičku';
  static const prepBoardDropHere = 'Pustit na konec bodu';
  static const prepBoardEnd = 'Pustit bod sem = na konec';
  static const prepTextLess = 'Sbalit text';
  static const prepDropEnd = 'Pusťte sem – přidá se na konec';
  static const splitCompanion = 'Co je vedle';
  static const workspace = 'Rozložení';
  static const quickAdd = 'Rychle zapsat';
  static const calendar = 'Kalendář';
  static const calendarToday = 'Dnes';
  static const calendarPrev = 'Předchozí měsíc';
  static const calendarNext = 'Další měsíc';
  static const calendarPlanDone = 'splněno';
  static String calendarRead(int n) =>
      'Přečteno: $n ${n == 1 ? 'kapitola' : (n < 5 ? 'kapitoly' : 'kapitol')}';
  static const calendarLegendPrep = 'kázání (plán)';
  static const calendarLegendPreached = 'odkázáno';
  static const calendarLegendFeast = 'svátek';
  static const calendarLegendPlan = 'plán čtení';
  static const calendarLegendRead = 'četl jsem';
  static const calendarEmptyDay = 'Na tento den nic není.';
  static String calendarPlanPrep(int d, int m) =>
      'Naplánovat kázání na $d. $m.';
  static String calendarSeason(ChurchSeason s) => switch (s) {
    ChurchSeason.advent => 'advent',
    ChurchSeason.christmas => 'doba vánoční',
    ChurchSeason.ordinary => 'liturgické mezidobí',
    ChurchSeason.lent => 'doba postní',
    ChurchSeason.holyweek => 'Svatý týden',
    ChurchSeason.easter => 'doba velikonoční',
  };
  static const bibleMap = 'Mapa Bible';
  static const bibleMapReading = 'Čtení';
  static const bibleMapMarks = 'Poznámky';
  static const bibleMapPreaching = 'Kázání';
  static String bibleMapReadingHint(int n) =>
      'Přečtené kapitoly: $n z 1 189. Čím plnější dlaždice, tím víc je kniha přečtená.';
  static String bibleMapMarksHint(int n) =>
      'Kapitoly s poznámkami, zvýrazněním nebo záložkou: $n. Sytější = víc označené.';
  static String bibleMapPreachingHint(int n) =>
      'Kapitoly v přípravách: $n. Klepněte na knihu – plné = kázáno, světlé = připraveno.';
  static const bibleMapTapChapter =
      'Klepnutím na kapitolu ji otevřete v Bibli.';
  static const uiVisibility = 'Co zobrazovat';
  static const uiScale = 'Velikost aplikace';
  static const backToBible = 'Zpět do Bible';
  static const uiScaleReset = 'Zpět na 100 %';
  static const uiScaleHint =
      'Zmenší nebo zvětší celou aplikaci – ikony, tlačítka i texty, jako '
      'lupa v prohlížeči. Písmo Bible se nastavuje zvlášť níže.';
  static const uiVisibilityHint =
      'Skrýt sekce, karty a nástroje, které nepoužíváte';
  static const uiVisibilityIntro =
      'Vyberte si, co chcete v aplikaci vidět. Skryté nikam nezmizí – '
      'kdykoli je tu zase zapnete. Bible je vidět vždy.';
  static const uiPresetAll = 'Všechno';
  static const uiPresetSimpler = 'Jednodušší (čtení, kázání, modlitba)';
  static const uiGroupSections = 'Sekce v navigaci';
  static const uiGroupToday = 'Obrazovka Dnes';
  static const uiGroupStudyMain = 'Studium – hlavní';
  static const uiGroupStudyTools = 'Studium – další nástroje';
  static const shortcuts = 'Klávesové zkratky';
  static const shortcutList = [
    ('Ctrl + K', 'Hledat'),
    ('Ctrl + J', 'Rychle zapsat (poznámka, modlitba, nápad)'),
    ('Ctrl + N', 'Nová příprava'),
    ('Ctrl + 1 až 5', 'Dnes, Bible, Studium, Hledat, Deník'),
    ('Ctrl + \\', 'Rozdělit obrazovku / zrušit rozdělení'),
    ('Ctrl + Z / Ctrl + Y', 'Zpět / Znovu v přípravě'),
    ('/J 3,16 + Enter', 'V přípravě vloží verš (také /bod, /otázka…)'),
    ('← →', 'Předchozí / další kapitola (v Bibli)'),
    ('Ctrl + /', 'Tento přehled'),
  ];
  static const quickAddShort = 'Zapsat';
  static const quickNote = 'Poznámka';
  static const quickPrayer = 'Modlitba';
  static const quickIdea = 'Nápad do přípravy';
  static const quickBookmark = 'Záložka';
  static const quickWhere = 'K místu, kde čtete:';
  static const quickNoteHint = 'Co vás napadlo…';
  static const quickPrayerHint = 'Za co se chcete modlit…';
  static const quickIdeaHint = 'Myšlenka, příklad, otázka…';
  static const quickBookmarkAction = 'Přidat záložku';
  static const quickAddedNote = 'Poznámka uložena do Deníku';
  static const quickAddedPrayer = 'Modlitba uložena';
  static const quickAddedBookmark = 'Záložka uložena';
  static const workspaceSave = 'Uložit rozložení';
  static const workspaceSaveIntro =
      'Uloží, co máte otevřené a kde (např. příprava vlevo, Bible vpravo). '
      'Na obrazovce Dnes se pak jedním klepnutím vrátíte přesně sem.';
  static const workspaceName = 'Název';
  static const workspaceSaved =
      'Rozložení uloženo – najdete ho na obrazovce Dnes';
  static const quickAccess = 'Rychlý přístup';
  static const quickAccessRemove =
      'Odebrat z rychlého přístupu na obrazovce Dnes?';
  static const pinToToday = 'Připnout na Dnes';
  static const unpinFromToday = 'Odepnout z Dnes';
  static const pinned = 'Připnuto na obrazovku Dnes';
  static const unpinned = 'Odepnuto';
  static const splitCompanionShort = 'Vedle';
  static const prepTabSearch = 'Hledat';
  static const prepTabContext = 'K textu';
  static const prepTabOutline = 'Osnovy';
  static const prepSearchHint = 'Slovo nebo fráze, např. odpuštění';
  static const prepSearchIntro =
      'Hledá přesně zadaná slova. Výsledek přidáte do přípravy tlačítkem +.';
  static const prepThoughtMode = 'Podle myšlenky';
  static const searchWordsMode = 'Slova a odkazy';
  static const searchTryThought = 'Hledat podle myšlenky';
  static const searchThoughtExamples = 'Zkuste třeba';
  static const searchThoughtSamples = [
    'Bůh mě nenechá samotného',
    'Jak odpustit, když to bolí',
    'Jsem na dně a nikdo mě nemá rád',
    'Muž, kterého spustili střechou',
    'Ten verš o lásce, co je trpělivá',
    'Petr chodil po vodě a topil se',
    'Mám strach z budoucnosti',
    'Peníze mě nenaplní',
  ];
  static const prepWordsMode = 'Přesná slova';
  static const prepThoughtHint = 'Napište myšlenku vlastními slovy…';
  static const prepThoughtIntro =
      'Napište vlastními slovy, co prožíváte nebo co hledáte – myšlenku, '
      'pocit, nebo jen popis příběhu či verše, který si nepamatujete '
      'přesně. Aplikace se snaží pochopit, o co jde, a najde verše se '
      'stejnou myšlenkou, i když je Bible říká jinými slovy.';
  static const thoughtFallback =
      'V dotazu jsem nenašel myšlenku, proto hledám slova v Bibli a v '
      'aplikaci.';
  static const thoughtMaybe = 'Možná hledáte';
  static const answerFromBible = 'Odpověď z Bible';
  static String answerFrom(String sources) => 'Z výkladu: $sources';
  static const answerVerses = 'Co říká Bible';
  static const prepThoughtUnderstood = 'Rozumím jako';
  static const prepThoughtNone =
      'Nerozpoznal jsem téma – hledám jen podle slov. Zkuste myšlenku '
      'napsat jinak nebo přidat slovo jako strach, odpuštění, naděje…';
  static const prepThoughtToggle = 'Klepnutím pojem vypnete nebo zapnete.';
  static const prepKeyPassages = 'Klíčová místa k tématu';
  static const prepSimilar = 'Verše s podobnou myšlenkou';
  static const prepPickTitle = 'Vybrat text z Bible';
  static const prepPickSearch = 'Kniha nebo odkaz, např. J 3,16';
  static const prepPickVersesHint =
      'Klepněte na první verš, pak na poslední. Bez výběru se přidá celá '
      'kapitola.';
  static const prepWholeChapter = 'celá kapitola';
  static const prepMainPassages = 'Hlavní texty';
  static const prepPickFromBible = 'Vybrat z Bible';
  static const prepAnotherText = 'Další text';
  static const prepBodyHint = 'Sem pište, co chcete v tomto bodě říct…';
  static const prepMore = 'Další';
  static const prepConnectionsIntro =
      'Křížové odkazy – místa, která s veršem souvisejí. Vyberte verš '
      'z přípravy.';
  static const prepOtherVerse = 'Jiný verš';
  static const prepNoVerse = 'Přidejte do přípravy verš nebo hlavní text.';
  static const prepNoMainPassage =
      'Zadejte hlavní text přípravy (nahoře v přípravě) – pak tu uvidíte '
      'otázky ke kapitole, aplikační poznámky a postavy.';
  static const prepQuestions = 'Otázky ke kapitole';
  static const prepAppNotes = 'Aplikační poznámky';
  static const prepPeople = 'Postavy v kapitole';
  static const prepCheckTitle = 'Ověření myšlenky';
  static const prepCheck = [
    'Opravdu to text říká, nebo to do něj vkládám?',
    'Co říká okolí – celá kapitola a kniha? Komu a proč byla psána?',
    'Potvrzuje to i jiné místo Bible (souvislosti)?',
    'Jak tomu rozuměli první posluchači?',
    'Co z toho plyne pro posluchače dnes – konkrétně?',
    'Dá se hlavní myšlenka říct jednou větou?',
  ];
  static const prepOutlineIntro =
      'Osnovy pro různé druhy příprav. „Vložit“ přidá body na konec.';
  static const prepInsertOutline = 'Vložit';
  static const prepOutline = 'Osnova';
  static const prepSearchList = 'Hledat v přípravách';
  static const prepFilterAll = 'Vše';
  static const prepFilterOpen = 'Připravuji';
  static const prepFilterPreached = 'Už kázané';
  static const prepNothingFound = 'Nic takového v přípravách není.';
  static const prepOutlineBasic = 'Základní';
  static const prepOutlineNone = 'Bez osnovy';
  static const smallerText = 'Menší písmo';
  static const largerText = 'Větší písmo';
  static const splitOn = 'Rozdělit';
  static const splitOff = 'Celá obrazovka';
  static const splitMenu = 'Rozdělená obrazovka';
  static const installTitle = 'Nainstalovat jako aplikaci';
  static const installText =
      'Bible se pak otevírá z plochy jako samostatná aplikace – na celou '
      'obrazovku, bez lišty prohlížeče, a funguje i offline.';
  static const installAction = 'Nainstalovat';
  static const situationThoughts = 'Zamyšlení';
  static const situationVerses = 'Verše';
  static const situationSteps = 'Co můžu udělat';
  static const situationPrayer = 'Krátká modlitba';
  static const treeAlsoIn = 'Vystupuje také v';
  static const tabThreads = 'Nitě';
  static const tabArcs = 'Odkazy';
  static const storyIntro =
      'Knihy nejsou v Bibli seřazené podle času. Tady je vidíte v pořadí '
      'příběhu: dějiny plynou zleva doprava od stvoření po nové stvoření '
      'a u každé doby vidíte, které knihy o ní vyprávějí a které k ní '
      'patří.';
  static const storyLegendLanes =
      'Pruh = kniha, která dobu vypráví. Táhne se přes všechna období, '
      'která pokrývá; pruhy pod sebou vyprávějí stejnou dobu.';
  static const storyLegendRiver =
      'Proud nahoře = období dějin (klepněte na název). V době bez knih '
      'se zúží.';
  static const storyLegendBranches =
      'Dole = knihy, které v té době vznikly nebo k ní patří (proroci, '
      'žalmy, listy).';
  static const storyTells = 'Dobu vyprávějí';
  static const storyBelongs = 'K době patří';
  static const storyScrollHint =
      'Posouvejte diagram do stran. Klepnutím na období nebo knihu '
      'otevřete podrobnosti.';
  static const storyNoBooksShort = 'Asi 400 let bez nových knih Bible.';
  static const storyKey = 'Klíčové kapitoly';
  static const storyBooks = 'Knihy o tomto období';
  static const storyNoBooks =
      'Z této doby nemáme žádnou knihu Bible – příběh pokračuje '
      'v evangeliích.';
  static const threadsIntro =
      'Motivy, které se táhnou celou Biblí. Každá nit vede od prvního '
      'náznaku ke splnění – a u každého místa je vysvětleno, proč na '
      'předchozí navazuje.';
  static String threadSpan(int stations, int books) =>
      '$stations ${_plural(stations, 'zastavení', 'zastavení', 'zastavení')}'
      ' · $books ${_plural(books, 'kniha', 'knihy', 'knih')}';
  static const arcsIntro =
      'Každý oblouk spojuje dvě kapitoly, které na sebe odkazují nebo se '
      'navzájem vysvětlují. Dole jsou všechny kapitoly Bible od Genesis po '
      'Zjevení. Klepněte do grafu nebo vyberte knihu.';
  static const arcsTop = 'Nejsilněji propojené knihy';
  static String arcsPartners(String book) => '$book se nejvíc pojí s';
  static const arcsExamples = 'Příklady spojení';
  static const arcsCredit =
      'Křížové odkazy: OpenBible.info (CC BY 4.0), shrnuto po kapitolách.';
  static const arcsChooseBook = 'Vybrat knihu';
  static const bookConnections = 'Souvislosti knihy';
  static const oldTestamentShort = 'Starý zákon';
  static const newTestamentShort = 'Nový zákon';
  static const churchYear = 'Církevní rok';
  static const churchYearHint = 'Doby a svátky s čteními';
  static String churchYearSpan(int a) => 'Církevní rok $a/${(a + 1) % 100}';
  static const churchSeasonReadings = 'Čtení pro tuto dobu';
  static const churchUpcoming = 'Další svátky';
  static const churchSeasonPlan = 'Plán čtení pro tuto dobu';
  static String planStarted(String name) =>
      'Plán „$name“ je spuštěný – najdete ho ve Studiu (Každý den)';
  static const churchToday = 'Dnes';
  static const churchTomorrow = 'Zítra';
  static String churchInDays(int n) =>
      'za $n ${_plural(n, 'den', 'dny', 'dní')}';
  static String churchDayOf(int day, int total) => '$day. den z $total';
  static const churchYearAbout =
      'Církevní rok začíná první nedělí adventní. Data pohyblivých svátků '
      'se odvíjejí od Velikonoc. Jednotlivé církve slaví některé dny '
      'odlišně – kalendář tu slouží jako průvodce čtením.';
  static const quizMore = 'Další otázky';
  static String memoryDue(int n) =>
      '$n ${_plural(n, 'verš', 'verše', 'veršů')} k opakování';
  static String prayersDue(int n) =>
      '$n ${_plural(n, 'prosba', 'prosby', 'proseb')} v seznamu';
  static const quizChoose = 'Vyberte oblast';
  static String quizQuestions(int n) =>
      '$n ${_plural(n, 'otázka', 'otázky', 'otázek')}';
  static String quizBest(int score, int total) => 'nejlépe $score/$total';
  static String quizProgress(int i, int n) => 'Otázka $i z $n';
  static const quizNext = 'Další otázka';
  static const quizShowResult = 'Výsledek';
  static const quizCorrect = 'Správně!';
  static String quizWrong(String correct) => 'Správně je: $correct';
  static const quizAgain = 'Hrát znovu';
  static const quizDone = 'Hotovo';
  static const quizNewBest = 'Nový osobní rekord!';
  static const quizReview = 'K zopakování';
  static String quizResultTitle(int score, int total) =>
      switch (score / total) {
        >= 0.9 => 'Výborně!',
        >= 0.7 => 'Velmi dobře!',
        >= 0.5 => 'Dobrá práce',
        _ => 'Pokračujte ve čtení',
      };
  static String quizResultBody(int score, int total) =>
      'Správně $score z $total. ${score == total ? 'Bez jediné chyby!' : 'Odpovědi najdete níže i s místem v Bibli.'}';
  static const prayers = 'Modlitby';
  static const prayerList = 'Modlitební seznam';
  static const prayerIntro =
      'Zapisujte si, za co se modlíte. Až přijde odpověď, označte modlitbu '
      'jako vyslyšenou – časem uvidíte, kolikrát Bůh jednal.';
  static const prayerHint = 'Za co se modlíte a co Bůh vyslyšel';
  static String prayerSummary(int active, int answered) =>
      '$active ${_plural(active, 'modlitba', 'modlitby', 'modliteb')} · '
      '$answered ${_plural(answered, 'vyslyšená', 'vyslyšené', 'vyslyšených')}';
  static const prayerAdd = 'Nová modlitba';
  static const prayerEdit = 'Upravit modlitbu';
  static const prayerTextHint = 'Za co se chcete modlit?';
  static const prayerTime = 'Čas modlitby';
  static const prayerActive = 'Modlím se';
  static const prayerAnsweredSection = 'Vyslyšené';
  static const prayerAnswered = 'Vyslyšeno';
  static const prayerAnswerHint = 'Jak Bůh odpověděl? (nepovinné)';
  static const prayerPrayed = 'Pomodleno';
  static String prayerPrayedTimes(int n) => 'pomodleno $n×';
  static String prayerAddedOn(String date) => 'přidáno $date';
  static String prayerAnsweredOn(String date) => 'vyslyšeno $date';
  static const prayerSave = 'Uložit';
  static const prayerDelete = 'Smazat';
  static const prayerSuggestions = 'Za co se modlit';
  static const prayerIdeas = [
    'Za rodinu',
    'Za přátele',
    'Za zdraví',
    'Za práci a školu',
    'Za církev',
    'Za ty, kdo Boha neznají',
    'Za moudrost v rozhodování',
    'Poděkování za…',
  ];
  static String prayerStep(int i, int n) => '$i / $n';
  static const prayerNext = 'Pomodleno, další';
  static const prayerFinish = 'Amen';
  static const prayerDoneTitle = 'Amen';
  static const prayerDoneBody = 'Svěřili jste Bohu všechno, co máte na srdci.';
  static const prayerEmptyActive =
      'Žádné modlitby. Přidejte první prosbu nebo poděkování.';
  static const memoryShort = 'Učit se';
  static const memoryHint = 'Naučte se verše krok za krokem';
  static const memoryIntro =
      'Verš se při procvičování krok za krokem skrývá – nejdřív pár slov, '
      'pak polovina, pak zbudou jen první písmena. Verše přidáte v Bibli: '
      'klepněte na verš a zvolte „Učit se“.';
  static const memoryEmpty =
      'Zatím se neučíte žádný verš. Otevřete Bibli, klepněte na verš '
      'a zvolte „Učit se“.';
  static const openBible = 'Otevřít Bibli';
  static String memoryProgress(int learned, int all) =>
      'Naučeno $learned z $all';
  static const memorySwipeHint = 'Verš odeberete přejetím doleva.';
  static String memoryStep(int step, int all) => 'Krok $step z $all';
  static const memoryStepHint = [
    'celý text',
    'skrytá některá slova',
    'skrytá polovina',
    'jen první písmena',
    'zpaměti',
  ];
  static const memoryTapHint = 'Klepnutím na skryté slovo ho odkryjete.';
  static const memoryShow = 'Ukázat celý text';
  static const memoryHide = 'Znovu skrýt';
  static const memoryEasier = 'Ještě ne';
  static const memoryKnow = 'Umím';
  static const memorySuggested = 'Doporučené verše';
  static String memoryMoreSuggested(int n) => 'Další ($n)';
  static String memoryReviewAll(int n) => 'Opakovat vše ($n)';
  static const memoryReview = 'Opakování';
  static const memoryRecall = 'Zkuste si verš říct zpaměti.';
  static const memoryReveal = 'Ukázat text';
  static String memoryReviewDone(int known, int all) =>
      'Hotovo! Umíte $known z $all.';
  static const memoryLearned = 'Výborně! Verš je naučený.';
  static const memoryAdded = 'Přidáno k učení nazpaměť';
  static const memoryAlready = 'Tento verš už se učíte';
  static const open = 'Otevřít';
  static const byStory = 'Podle příběhu';
  static const alphabetical = 'Abecedně';
  static const eraPatriarchs = 'Praotcové (Genesis)';
  static const eraExodus = 'Mojžíš a cesta pouští';
  static const eraJudges = 'Dobytí země a soudci';
  static const eraKingdom = 'Království';
  static const eraExile = 'Exil a návrat';
  static const eraProphets = 'Proroci a mudrci';
  static const eraGospels = 'Ježíšův život';
  static const eraChurch = 'První církev';
  static const guide = 'Průvodce aplikací';
  static const guideHint = 'Co kde najdete a jak se aplikace ovládá';
  static const guideIntro =
      'Aplikace má dole pět záložek. Tady je stručně, co v každé najdete.';
  static const guideOpen = 'Otevřít';
  static const recentlyReadShort = 'Nedávno čtené';
  static const studyHubIntro = 'Vše, co pomáhá Bibli porozumět.';
  static const studySearchHint = 'Hledat verše, postavy, témata…';
  static const studyBooksPeople = 'Témata, knihy a postavy';
  static const studyTools = 'Nástroje';
  static const studyContinue = 'Rozečtené';
  static const studyExplore = 'Čtení a objevování';
  static const studyMoreTools = 'Další nástroje';
  static const introsShort = 'Ke každé ze 66 knih';
  static const situationsShort = 'Co číst, když…';
  static const mapsShort = 'Místa, trasy a plány měst';
  static const timelineShort = 'Dějiny Bible v čase';
  static const studyForLife = 'Pro život';
  static const historicalBackground = 'Historické pozadí';
  static const christConnection = 'Souvislost s Ježíšem a Novým zákonem';
  static const howToRead = 'Jak knihu číst';
  static const readerTabs = 'Čtecí karty';
  static const readerTabsHint =
      'Otevřete si víc míst v Bibli najednou – třeba Jana a Matouše – '
      'a přepínejte mezi nimi jedním klepnutím v liště nahoře. Každá '
      'karta si pamatuje, kde jste skončili, i svůj překlad.';
  static const tabOtherPlace = 'Jiné místo v Bibli';
  static const tabOtherPlaceHint = 'Vyberete knihu a kapitolu';
  static const tabOtherTranslation = 'Stejné místo v jiném překladu';
  static const tabOtherTranslationHint =
      'Přepínáním karet pak porovnáte překlady verš po verši';
  static const moreTranslations = 'Stáhnout další překlady';
  static String tabTranslation(String name) => 'Překlad karty: $name';
  static const newTab = 'Nová karta';
  static const closeTab = 'Zavřít kartu';
  static const fromStudy = 'Ve studijních materiálech';
  static const studyPeopleStories = 'Lidé a příběhy';
  static const studyBooks = 'Knihy Bible';
  static const studyMore = 'Mapy, původní text a čtení';
  static const studyNoResults = 'Nic nenalezeno. Zkuste jiné slovo.';
  static const situationsCardHint =
      'Co právě prožíváte? Vyberte situaci a přečtěte si verše, které k ní '
      'mluví.';
  static String allSituationsCount(int n) => 'Všech $n situací';
  static String peopleCount(int n) => '$n medailonů – silné i slabé stránky';
  static String notesCount(int n) => '$n poznámek: výklad a použití v životě';
  static String tablesCount(int n) => '$n přehledů: králové, svátky, zázraky…';
  static const introsHint = 'Přehled, údaje, osnova, témata, pozadí';
  static const introsIntro =
      'Ke každé knize: o čem je, kdo a kdy ji psal, pro koho, osnova, '
      'hlavní témata a jak ji číst.';
  static const profile = 'Medailon';
  static const applicationNotes = 'Aplikační poznámky';
  static const applicationNote = 'Aplikační poznámka';
  static const applicationNotesHint = 'Výklad a použití v životě';
  static const applicationNotesIntro =
      'Poznámky ke známým oddílům. Každá má tři části: výklad textu, '
      'spojovací most k dnešku a konkrétní aplikaci.';
  static const noteExplanation = 'Výklad';
  static const noteExplanationHint = 'co text znamená ve svých souvislostech';
  static const noteBridge = 'Spojovací most';
  static const noteBridgeHint = 'obecná pravda platná i dnes';
  static const noteApplication = 'Aplikace';
  static const noteApplicationHint = 'jak ji uplatnit ve vlastním životě';
  static const tables = 'Tabulky a přehledy';
  static const tablesHint = 'Králové, svátky, podobenství, zázraky…';
  static const harmony = 'Harmonie evangelií';
  static const harmonyHint = 'Ježíšův život v pořadí';
  static const harmonyIntro =
      'Události Ježíšova života v přibližném časovém pořadí a místa, kde '
      'o nich píší jednotlivá evangelia. Evangelisté často řadí látku '
      'tematicky, proto je pořadí místy jen pravděpodobné.';
  static const people = 'Biblické postavy';
  static const peopleHint = 'Medailony postav: silné i slabé stránky';
  static const peopleIntro =
      'Medailony hlavních postav Bible – jejich silné stránky i selhání '
      'a co se z jejich života můžeme naučit.';
  static const findPerson = 'Hledat postavu';
  static const personWhere = 'Kde žil(a)';
  static const personOccupation = 'Povolání';
  static const personRelatives = 'Příbuzní';
  static const personRelated = 'Související postavy';
  static const personBooks = 'Vystupuje v knihách';
  static const strengths = 'Silné stránky a úspěchy';
  static const weaknesses = 'Slabiny a selhání';
  static const lessons = 'Ponaučení';
  static const keyVerse = 'Klíčový verš';
  static const personStory = 'Příběh v Bibli';
  static const readInBible = 'Číst v Bibli';
  static const profiles = 'Medailony postav';
  static const bookPlaces = 'Místa v knize';
  static const overview = 'Přehled';
  static const basicFacts = 'Základní údaje';
  static const purpose = 'Účel';
  static const recipients = 'Adresáti';
  static const setting = 'Prostředí';
  static const keyPeople = 'Hlavní postavy';
  static const keyPlaces = 'Důležitá místa';
  static const features = 'Zvláštnosti';
  static const bookTimeline = 'Časová osa';
  static const mainThemes = 'Hlavní témata';
  static const showBookMap = 'Místa knihy na mapě';
  static const situationsHint = 'Strach, radost, rozhodování…';
  static const situationsIntro =
      'Vyberte, co právě prožíváte. Verše se zobrazí ve zvoleném překladu; '
      'klepnutím otevřete celý text v souvislostech.';
  static const situationsToday = 'Verše pro tuto chvíli';
  static const allSituations = 'Všechny situace';
  static const all = 'Vše';
  static const timeline = 'Časová osa';
  static const worldHistory = 'Ve světě';
  static String crossRefSummary(int all, int ot, int nt) =>
      '$all souvislostí · $ot ve Starém, $nt v Novém zákoně';
  static const parallelOpen = 'Evangelia vedle sebe';
  static const parallelMarks = 'Vyznačit rozdíly';
  static const parallelHint =
      'Barevně jsou slova, která má jen toto evangelium – tak je vidět, '
      'co který evangelista zdůrazňuje nebo doplňuje.';
  static const parallelHintPlain =
      'Totéž vyprávění ve více evangeliích vedle sebe.';
  static const familyTree = 'Rodokmen';
  static const familyTreeHint = 'Od Adama přes Abrahama a Davida k Ježíši';
  static const familyTreeIntro =
      'Linie zaslíbení od Adama k Ježíši podle Gn 5, Gn 11, Rt 4, 1Pa 1–3 '
      'a Mt 1. Po stranách jsou manželky a další děti; klepnutím otevřete '
      'medailon postavy nebo verš. Lukáš (L 3) vede rodokmen od Davida přes '
      'jeho syna Nátana – vysvětlení se liší (nejčastěji jde o rodokmen '
      'Marie nebo o levirátní manželství). Starověké rodokmeny někdy '
      'generace přeskakují.';
  static const lectio = 'Lectio divina';
  static const lectioHint = 'Modlitební čtení s průvodcem ve čtyřech krocích';
  static const lectioIntro =
      'Lectio divina („božské čtení“) je starý způsob, jak se modlit '
      'Písmem. Nejde o to přečíst co nejvíc, ale nechat se oslovit jedním '
      'krátkým úryvkem. Počítejte zhruba s deseti až patnácti minutami.';
  static const lectioChoose = 'Vyberte úryvek';
  static const lectioNext = 'Dál';
  static const lectioRead = 'Čti';
  static const lectioReadHint =
      'Přečtěte úryvek pomalu, klidně dvakrát a půlhlasem. Které slovo nebo '
      'verš vás zastavil? Klepněte na něj.';
  static const lectioMeditate = 'Rozjímej';
  static const lectioMeditateHint =
      'Vraťte se k tomu verši. Opakujte si ho, převracejte v mysli. Proč vás '
      'zastavil? Co říká o Bohu a co o vašem životě dnes?';
  static const lectioPray = 'Modli se';
  static const lectioPrayHint =
      'Odpovězte Bohu vlastními slovy – díkem, prosbou, lítostí nebo '
      'otázkou. Klidně jen jednou větou.';
  static const lectioRest = 'Ztiš se';
  static const lectioRestHint =
      'Teď už nic nedělejte. Buďte chvíli v tichu před Bohem a nechte se '
      'jím milovat. Dýchejte s kruhem.';
  static const lectioRestPrayer = 'Mluv, Hospodine, tvůj služebník slyší.';
  static const lectioIn = 'nádech';
  static const lectioOut = 'výdech';
  static const lectioAmen = 'Amen';
  static const lectioRestDone = 'Můžete pokračovat, jak dlouho chcete.';
  static const lectioSave = 'Uložit do deníku';
  static const lectioFinish = 'Zavřít';
  static const lectioAddPrayer = 'Přidat modlitbu i do Modliteb';
  static const lectioQ1 = 'Které slovo mě zastavilo?';
  static const lectioQ2 = 'Co mi Bůh skrze ně říká?';
  static const lectioQ3 = 'Co mu odpovídám?';
  static const mosaic = 'Mozaika Bible';
  static String mosaicProgress(int read, int all) =>
      'Odkryto $read z $all kapitol';
  static const mosaicHint =
      'Každá přečtená kapitola odkryje jeden kamínek obrazu.';
  static const mosaicIntro =
      'Obraz cesty celou Biblí – od stromu života po nové město. Kamínky '
      'jdou po sloupcích zleva doprava v pořadí knih. Klepněte na kamínek.';
  static const mosaicUnread = 'Ještě nepřečteno';
  static const timelineWorld = 'Zobrazit světové dějiny';
  static const timelineHere = 'Tady čtete';
  static const timelineRead = 'Číst';
  static const timelineKeyVerses = 'Klíčová místa';
  static const timelineHint = 'Bible a světové dějiny';
  static const timelineIntro =
      'Hlavní události biblických dějin. Starší období mají jen přibližnou '
      'nebo tradiční dataci – odborníci se v nich liší.';
  static const datingDocumented = 'Doloženo i mimo Bibli';
  static const datingApproximate = 'Přibližné datum';
  static const datingTraditional = 'Tradiční datace';
  static const readingPlans = 'Plány čtení';
  static const readingPlansHint = 'Žalmy, evangelia, celá Bible';
  static const exploreStudy = 'Původní text';
  static const exploreStudyHint = 'Hebrejština a řečtina';

  // Mapy
  static const mapsTitle = 'Biblické mapy';
  static const thematicMaps = 'Tematické mapy';
  static const allPlaces = 'Všechna místa';
  static const findPlace = 'Najít místo…';
  static String mentions(int n) => switch (n) {
    1 => '1 zmínka',
    >= 2 && <= 4 => '$n zmínky',
    _ => '$n zmínek',
  };
  static const mapCredits =
      'Místa: OpenBible.info (CC BY 4.0) · Mapa: Natural Earth';
  static const chapterPlaces = 'Místa v kapitole';
  static const fitMap = 'Zobrazit vše';

  // Knihy
  static const findBook = 'Najít knihu…';
  static String chaptersRead(int read, int total) => '$read z $total přečteno';

  // Hledání – rozšíření
  static const journalTools = 'Nástroje';
  static const toolsContext = 'Souvislosti a přehledy';
  static const toolsPrayer = 'Modlitba a ztišení';
  static const toolsPlanning = 'Plánování a hry';
  static const journalSwipeHint = 'Smazání: přejeďte položku doleva.';
  static const journalOpenBible = 'Otevřít Bibli';
  static const recentSearches = 'Nedávná hledání';
  static const clear = 'Vymazat';
  static const goToReference = 'Přejít na';
  static const loadMore = 'Načíst další';
  static const allBooks = 'Všechny knihy';
  static String inBooks(int results, int books) =>
      '${_results(results)} v ${books == 1 ? '1 knize' : '$books knihách'}';

  // Překlady
  static const library = 'Překlady';
  static const installed = 'V zařízení';
  static const availableToDownload = 'Ke stažení';
  static const unavailable = 'Nedostupné';
  static const download = 'Stáhnout';
  static const remove = 'Odstranit';
  static const bundled = 'Součást aplikace';
  static String removeTranslationQuestion(String name) =>
      'Odstranit překlad $name ze zařízení?';
  static const importFile = 'Importovat vlastní soubor';
  static const importHint =
      'OSIS, Zefania XML nebo JSON – např. překlad, který máte legálně '
      'z jiného zdroje.';
  static const importName = 'Název překladu';
  static const importAbbreviation = 'Zkratka';
  static String imported(int n) => 'Importováno $n veršů';
  static const libraryInfo =
      'Překlady se stahují přímo od CrossWire Bible Society, která má od '
      'vydavatelů povolení k šíření. Jsou jen pro vaši osobní potřebu.';
  static const manageTranslations = 'Spravovat a stahovat překlady';
  static const downloadFailed = 'Stažení se nepodařilo';

  /// „Jan 3“
  static String chapterTitle(String bookName, int chapter) =>
      '$bookName $chapter';

  /// Česká plurálová pravidla: 1 verš, 2–4 verše, 5+ veršů.
  static String verseCount(int n) => switch (n) {
    1 => '1 verš',
    >= 2 && <= 4 => '$n verše',
    _ => '$n veršů',
  };
}
