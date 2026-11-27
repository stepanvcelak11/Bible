"""Vygeneruje assets/content/paragraphs.json – kde v Bibli začínají odstavce.

Bible kralická (a další zdroje bez členění) nemá odstavce, takže delší
úsek – třeba celá kapitola v přípravě kázání – by byl jeden dlouhý blok.
Členění na odstavce (u poezie na sloky) se převezme z World English Bible
(volné dílo, eBible.org; soubor USFX z github.com/seven1m/open-bibles).
Přebírá se jen to, kterým veršem odstavec začíná – žádný text.

Odkazy jsou v kanonickém (hebrejském) číslování aplikace; WEB čísluje
anglicky (stejně jako BKR), převod je z lib/domain/services/
versification_data.dart.

Formát: {"kniha": "kapitola:verš,verš;kapitola:verš,…"} – verš 1
kapitoly se neuvádí (kapitola vždy začíná novým odstavcem).

Použití: python3 tool/build_paragraphs.py [cesta k eng-web.usfx.xml]
(bez cesty soubor stáhne).
"""
import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "content" / "paragraphs.json"
URL = ("https://raw.githubusercontent.com/seven1m/open-bibles/master/"
       "eng-web.usfx.xml")

BOOKS = (
    "GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST "
    "JOB PSA PRO ECC SNG ISA JER LAM EZK DAN HOS JOL AMO OBA JON MIC NAM "
    "HAB ZEP HAG ZEC MAL MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL "
    "1TH 2TH 1TI 2TI TIT PHM HEB JAS 1PE 2PE 1JN 2JN 3JN JUD REV"
).split()

# Odstavce prózy, které začínají nový blok (nb = pokračování bez zalomení,
# li = položky výčtu – rodokmeny by se rozpadly na řádky).
BREAK_P = {None, "p", "pi", "m", "mi", "pc"}

TOKEN = re.compile(
    r'<book id="(?P<book>\w+)"|<c id="(?P<c>\d+)"|<v id="(?P<v>\d+)'
    r'|<p(?: sfm="(?P<sfm>\w+)")?[ >/]|<q[ >]|<b/>|<d>|<f .*?</f>|<x .*?</x>',
    re.S,
)


def eng_to_heb():
    """Převodní úseky z Dart souboru: kniha → [(kap, verš, kap2, verš2, n)]."""
    src = (ROOT / "lib/domain/services/versification_data.dart").read_text(
        encoding="utf-8")
    start = src.index("const engToHebRuns")
    body = src[start:src.index(";\n", start)]
    data = "".join(re.findall(r"'([^']*)'", body))
    runs = {}
    for item in data.split(";"):
        if item:
            n = [int(x) for x in item.split()]
            runs.setdefault(n[0], []).append(n[1:])
    return runs


def convert(runs, book, ch, v):
    for c1, v1, c2, v2, n in runs.get(book, ()):
        if c1 == ch and v1 <= v < v1 + n:
            return c2, v2 + v - v1
    return ch, v


def parse(text):
    """→ {kniha: [(kap, verš)…]} začátků odstavců (anglické číslování)."""
    starts = {}
    book = None
    ch = 0
    pending = False
    poetry = False
    for m in TOKEN.finditer(text):
        tok = m.group(0)
        if m.group("book"):
            code = m.group("book")
            book = BOOKS.index(code) + 1 if code in BOOKS else None
            continue
        if book is None:
            continue
        if m.group("c"):
            ch = int(m.group("c"))
            pending = False
            poetry = False
        elif m.group("v"):
            if pending and int(m.group("v")) > 1:
                starts.setdefault(book, []).append((ch, int(m.group("v"))))
            pending = False
        elif tok.startswith("<q"):
            if not poetry:
                pending = True  # přechod z prózy do poezie
            poetry = True
        elif tok in ("<b/>", "<d>"):
            pending = True  # nová sloka / nadpis žalmu
        elif tok.startswith("<p"):
            if m.group("sfm") in BREAK_P:
                pending = True
            poetry = False
    return starts


def main():
    if len(sys.argv) > 1:
        text = Path(sys.argv[1]).read_text(encoding="utf-8")
    else:
        with urllib.request.urlopen(URL) as r:
            text = r.read().decode("utf-8")
    runs = eng_to_heb()
    out = {}
    total = 0
    for book, refs in sorted(parse(text).items()):
        by_ch = {}
        for ch, v in refs:
            c2, v2 = convert(runs, book, ch, v)
            if v2 > 1:
                by_ch.setdefault(c2, set()).add(v2)
        out[str(book)] = ";".join(
            f"{c}:{','.join(str(v) for v in sorted(vs))}"
            for c, vs in sorted(by_ch.items()))
        total += sum(len(vs) for vs in by_ch.values())
    OUT.write_text(json.dumps(out, separators=(",", ":")) + "\n",
                   encoding="utf-8")
    print(f"{OUT.relative_to(ROOT)}: {total} odstavců, "
          f"{OUT.stat().st_size // 1024} kB")


if __name__ == "__main__":
    main()
