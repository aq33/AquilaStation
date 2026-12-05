"""Tłumaczenie brakujących tekstów wersji rosyjskiej partiami (agenci) i scalanie z kontrolą.

    python tools/i18n/ru_translate.py batches DIR [--size 400]
    python tools/i18n/ru_translate.py merge DIR

batches: teksty z en_all.json (klucz = polski literał), których nie ma w ru_translated.json
ani ru_manual.json, w plikach DIR/batch_NNN.json:
[{"id": 1, "pl": "...", "en": "...", "ru": "..."}]. ru to kandydat z innego rosyjskiego serwera
(ru_candidates.json z tools/i18n/ru_sources.py): bywa dobry, bywa złą parą albo ma ich wstawki.

Tłumacz zapisuje DIR/out_NNN.json: {"1": "tekst po rosyjsku", "2": "=", ...} według zasad
z aquila/SLOWNIK_TLUMACZEN_RU.md; "=" zatwierdza kandydata bez zmian.

merge: sprawdza każde tłumaczenie (te same wstawki co polski tekst, te same znaczniki HTML i \\n,
cyrylica, bez polskich liter poza wstawkami), dopisuje dobre do strings/i18n/ru_translated.json,
a odrzucone zapisuje w DIR/rejected.json z powodem (do poprawki następną partią).
"""

import argparse
import collections
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_chat_dict as bcd  # noqa: E402
import extract_pairs as ep  # noqa: E402
import ru_sources  # noqa: E402

TRANSLATED = "strings/i18n/ru_translated.json"
SOURCES = [TRANSLATED, "strings/i18n/ru_manual.json"]
CYR = re.compile(r"[А-Яа-яЁё]")
PL_LETTERS = re.compile(r"[ąćęłńóśźżĄĆĘŁŃÓŚŹŻ]")
LATIN_WORD = re.compile(r"[A-Za-z]{2,}")
# \[tekst\] w DM to zwykły tekst w nawiasie (do tłumaczenia), nie wstawka
DM_EMBED = re.compile(r"(?<!\\)\[(?:[^\[\]\"]|\"[^\"]*\")*(?<!\\)\]")
JS_EMBED = re.compile(r"\$\{(?:[^{}]|\{[^{}]*\})*\}")


def load(path):
    if not os.path.exists(path):
        return {}
    data = json.load(open(path, encoding="utf-8"))
    data.pop("_komentarz", None)
    return data


def is_js(text):
    return "${" in text


def embed_keys(text):
    """Wstawki literału: wyrażenie (bez odstępów na brzegach) albo, dla warunku z dwoma napisami, sam warunek.

    Wyrażenie porównujemy dosłownie, nie przez bcd.norm_expr: ta usuwa odstępy także w cudzysłowach
    i końcowe .name, więc [jointext(x, " ")] i [jointext(x, "")] albo [item.name] i [item] byłyby równe.
    """
    parse = bcd.parse_js_literal if is_js(text) else bcd.parse_dm_literal
    keys = []
    for kind, val in parse(text):
        if kind != "e":
            continue
        condition = bcd.ternary_condition(val)
        if condition and bcd.literal_ternary(val, is_js(text)):
            keys.append("?" + condition)
        else:
            keys.append(val.strip())
    return collections.Counter(keys)


def visible(text):
    """Tekst bez wstawek i znaczników (to, co przetłumaczono)."""
    text = JS_EMBED.sub(" ", text) if is_js(text) else text
    prev = None
    while prev != text:
        prev, text = text, DM_EMBED.sub(" ", text)
    return bcd.TAG.sub(" ", text)


# atrybuty z tekstem widocznym dla gracza (tłumaczone); pozostałe (href, class, style...) muszą zostać
TEXT_ATTRIBUTES = {"title", "placeholder", "alt"}
# value to napis tylko na przycisku formularza; w polu ukrytym, tekstowym czy <option> to dane
BUTTON_INPUT_TYPES = {"submit", "button", "reset"}
# atrybut z wartością albo logiczny (checked, disabled, selected) bez wartości
ATTRIBUTE = re.compile(r"""([\w:-]+)(?:\s*=\s*("[^"]*"|'[^']*'|[^\s>]+))?""")
# poprawnie zbudowany znacznik: "<" w wyrażeniu ([x < 5 ? ...]) ani zepsuty znacznik z tekstem w środku
# (<span class='danger'Możesz ...) nie są znacznikami, porównują je wstawki i tekst
WELL_FORMED_TAG = re.compile(r"""<\s*/?\s*[A-Za-z][\w:-]*(?:\s+[\w:-]+(?:\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>'"]+))?)*\s*/?>""")


def tags(text):
    """Znaczniki HTML: nazwa, zamknięcie i atrybuty poza tymi z tekstem dla gracza."""
    out = []
    for tag in WELL_FORMED_TAG.findall(text):
        name = bcd.TAG_NAME.match(tag)
        if not name:
            continue
        found = [(k.lower(), v) for k, v in ATTRIBUTE.findall(tag[name.end():].rstrip(">/"))]
        input_type = next((v.strip("'\"").lower() for k, v in found if k == "type"), "")
        button = name.group(2).lower() == "input" and input_type in BUTTON_INPUT_TYPES
        attributes = tuple(sorted((k, v) for k, v in found
                                  if k not in TEXT_ATTRIBUTES and not (k == "value" and button)))
        out.append(name.groups() + (attributes,))
    return out


def same_edges(pl, ru):
    """Odstępy na brzegach jak w polskim (panel dopasowuje cały tekst)."""
    lead = pl[:len(pl) - len(pl.lstrip())]
    tail = pl[len(pl.rstrip()):]
    return lead + ru.strip() + tail


def check(pl, ru):
    """Powód odrzucenia albo None."""
    if not isinstance(ru, str) or not ru.strip():
        return "puste"
    if embed_keys(pl) != embed_keys(ru):
        return "inne wstawki"
    if tags(pl) != tags(ru):
        return "inne znaczniki HTML"
    if pl.count("\\n") != ru.count("\\n") or pl.count("\n") != ru.count("\n"):
        return "inne końce linii"
    shown = visible(ru)
    if PL_LETTERS.search(shown):
        return "polskie litery"
    if not CYR.search(shown):
        # bez cyrylicy tylko teksty bez słów do tłumaczenia (skróty, kody, nazwy własne)
        if visible(pl).strip() != shown.strip() and LATIN_WORD.search(visible(pl)) and ep.is_polish(pl):
            return "brak cyrylicy"
    return None


def batches(args):
    en_all = load("strings/i18n/en_all.json")
    done = {}
    for path in SOURCES:
        done.update(load(path))
    candidates = load(args.candidates)
    todo = [(pl, en) for pl, en in sorted(en_all.items())
            if isinstance(en, str) and pl not in done and re.search(r"[^\W\d_]{2}", visible(pl))]
    os.makedirs(args.dir, exist_ok=True)
    # nowy indeks w tym samym katalogu dałby starym (także spóźnionym) wynikom out_*.json złe klucze,
    # więc każda generacja partii ma własny katalog
    if glob.glob(os.path.join(args.dir, "out_*.json")) or os.path.exists(os.path.join(args.dir, "index.json")):
        sys.exit(f"{args.dir} ma już partie (index.json) albo wyniki out_*.json: użyj nowego katalogu")
    # bez index.json to pozostałości po przerwanym batches: nie należą do żadnej generacji
    for old in glob.glob(os.path.join(args.dir, "batch_*.json")):
        os.remove(old)
    index = {}
    number = 0
    for start in range(0, len(todo), args.size):
        number += 1
        items = []
        for i, (pl, en) in enumerate(todo[start:start + args.size], start=1):
            item = {"id": i, "pl": pl, "en": en}
            if pl in candidates:
                item["ru"] = candidates[pl]["ru"]
            items.append(item)
            index[f"{number:03d}:{i}"] = pl
        with open(os.path.join(args.dir, f"batch_{number:03d}.json"), "w", encoding="utf-8") as f:
            json.dump(items, f, ensure_ascii=False, indent=0)
    with open(os.path.join(args.dir, "index.json"), "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False)
    words = sum(len(visible(pl).split()) for pl, _ in todo)
    print(f"{len(todo)} tekstów ({words} słów) w {number} partiach po {args.size}")


def batch_candidates(directory):
    """Kandydaci w postaci, którą tłumacz widział w partii ("=" zatwierdza właśnie ich)."""
    out = {}
    for path in glob.glob(os.path.join(directory, "batch_*.json")):
        match = re.fullmatch(r"batch_(\d+)\.json", os.path.basename(path))
        if not match:
            continue
        try:
            items = json.load(open(path, encoding="utf-8"))
        except json.JSONDecodeError as error:
            # np. pozostałość po przerwanym batches: bez kandydatów z tej partii "=" odrzuci check()
            print("pomijam uszkodzoną partię:", path, error)
            continue
        for item in items if isinstance(items, list) else []:
            if isinstance(item, dict) and "ru" in item:
                out[f"{match.group(1)}:{item.get('id')}"] = item["ru"]
    return out


def merge(args):
    index = load(os.path.join(args.dir, "index.json"))
    shown = batch_candidates(args.dir)
    translated = load(TRANSLATED)
    rejected, stats = {}, collections.Counter()
    for path in sorted(glob.glob(os.path.join(args.dir, "out_*.json"))):
        name = os.path.basename(path)
        match = re.fullmatch(r"out_(\d+)\.json", name)
        if not match:
            stats["zła nazwa: " + name] += 1
            print("zła nazwa pliku wyniku:", path)
            continue
        number = match.group(1)
        try:
            data = json.load(open(path, encoding="utf-8"))
        except json.JSONDecodeError as error:
            stats["zły JSON: " + name] += 1
            print("zły JSON:", path, error)
            continue
        if not isinstance(data, dict):
            stats["zły JSON: " + name] += 1
            print("zły JSON (oczekiwany obiekt {id: tekst}):", path)
            continue
        for item_id, ru in data.items():
            key = f"{number}:{item_id}"
            pl = index.get(key)
            if pl is None:
                stats["nieznany id"] += 1
                continue
            if isinstance(ru, str) and ru.strip() == "=":
                ru = shown.get(key)
                stats["kandydat zatwierdzony"] += 1
            reason = check(pl, ru)
            if reason:
                rejected[pl] = {"ru": ru, "powód": reason}
                stats["odrzucone: " + reason] += 1
                continue
            translated[pl] = same_edges(pl, ru)
            stats["przyjęte"] += 1
    with open(TRANSLATED, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(translated.items())), f, ensure_ascii=False, indent=0)
        f.write("\n")
    with open(os.path.join(args.dir, "rejected.json"), "w", encoding="utf-8") as f:
        json.dump(rejected, f, ensure_ascii=False, indent=1)
    for k, v in stats.most_common():
        print(f"  {k}: {v}")
    print(f"{TRANSLATED}: {len(translated)} tłumaczeń")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("command", choices=["batches", "merge"])
    ap.add_argument("dir")
    ap.add_argument("--size", type=int, default=400)
    ap.add_argument("--candidates", default=os.path.join(ru_sources.DEFAULT_CLONES, ru_sources.CANDIDATES),
                    help="ru_candidates.json z tools/i18n/ru_sources.py apply (katalog --clones)")
    args = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    {"batches": batches, "merge": merge}[args.command](args)


if __name__ == "__main__":
    main()
