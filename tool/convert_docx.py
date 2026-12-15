#!/usr/bin/env python3
"""Word (.docx) -> assets/data/duas.json

Kullanım:  python3 tool/convert_docx.py [docx_yolu] [cikti_json]

Kurallar
- Okunuş (Türkçe okunuş) paragraflarında temel yeşiller (00B050, 196B24 ...) "rengi yok"
  sayılır (uygulama kendi temasını kullanır). Vurgulu harflerin (C00000, FF0000 ...)
  özgün HEX kodu AYNEN korunur.
- Meal paragraflarında 00B0F0 / 0F9ED5 "açıklama" (aside) olarak işaretlenir.
"""
import json, re, sys, zipfile, xml.etree.ElementTree as ET
from collections import Counter

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
SRC = sys.argv[1] if len(sys.argv) > 1 else 'tool/source/zikir_istigfar_dua.docx'
OUT = sys.argv[2] if len(sys.argv) > 2 else 'assets/data/duas.json'

GREENS = {'00B050', '196B24', '47D459', '4EA72E'}
OK_BASE = GREENS | {'000000', '0D0D0D', 'BFBFBF', '0070C0', 'C1F0C7', '7030A0', 'BF4E14', 'FFC000'}
MEAL_BLUES = {'0070C0', '00B0F0', '0F9ED5'}
MEAL_ASIDE = {'00B0F0', '0F9ED5'}
MEAL_BASE = {'0070C0', '196B24', '00B050', '000000', '0D0D0D', 'BFBFBF', '47D459', '4EA72E',
             'C1F0C7', '7030A0', 'BF4E14'}
AR = re.compile('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDF9\uFE70-\uFEFF]')

# Bölüm başlıkları, belgedeki sırayla (görünen ad). 1. = "NAMAZDAN SONRA DUÂ" yerine Hamd Salâvat.
TITLES = ['Hamd Salâvat', 'İsmi Azam', 'Tövbe İstiğfar', 'Genel', 'İstek',
          'Sıkıntı, Bela, Musibet, Dert, Keder, Üzüntü İçin', 'Rızık / Borç', 'Şifa', 'Zikir',
          'Sabah Akşam Okunacak Duâlar']
HEAD_TEXT = {'NAMAZDANSONRADUÂ', 'SABAHAKŞAMOKUNACAKDUÂLAR'}


def read_paragraphs(path):
    root = ET.fromstring(zipfile.ZipFile(path).read('word/document.xml'))
    paras = []
    for p in root.iter(W + 'p'):
        runs = []
        for r in p.iter(W + 'r'):
            t = ''
            for ch in r:
                if ch.tag == W + 't': t += ch.text or ''
                elif ch.tag == W + 'tab': t += ' '
                elif ch.tag == W + 'br': t += ' '
            if not t: continue
            rpr = r.find(W + 'rPr')
            col, bold = None, False
            if rpr is not None:
                c = rpr.find(W + 'color')
                if c is not None: col = (c.get(W + 'val') or '').upper()
                b = rpr.find(W + 'b')
                bold = b is not None and (b.get(W + 'val') or '1') not in ('0', 'false')
            runs.append((t, col or '-', bold))
        paras.append(runs)
    return paras


def plain(runs): return re.sub(r'\s+', ' ', ''.join(t for t, _, _ in runs)).strip()


def dominant(runs):
    c = Counter()
    for t, col, _ in runs:
        c[col] += len(t.strip())
    return c.most_common(1)[0][0] if c else '-'


def tidy(spans):
    """Boşlukları sadeleştir, aynı stildeki bitişik parçaları birleştir."""
    out = []
    for text, col, aside in spans:
        text = re.sub(r'\s+', ' ', text)
        if not text.strip(): col, aside = None, False
        if out and out[-1][0].endswith(' ') and text.startswith(' '): text = text[1:]
        if not text: continue
        if out and out[-1][1] == col and out[-1][2] == aside: out[-1][0] += text
        else: out.append([text, col, aside])
    if out:
        out[0][0] = out[0][0].lstrip(); out[-1][0] = out[-1][0].rstrip()
    return [{'x': t, **({'c': c} if c else {}), **({'a': 1} if a else {})} for t, c, a in out if t]


def spans_for(kind, runs):
    res = []
    for t, col, _ in runs:
        c, aside = None, False
        if kind == 'okunus':
            if col not in OK_BASE and col != '-': c = col
        elif kind == 'meal':
            if col in MEAL_ASIDE: aside = True
            elif col not in MEAL_BASE and col != '-': c = col
        res.append((t, c, aside))
    return tidy(res)


def is_arabic(runs):
    txt = ''.join(t for t, _, _ in runs).replace('\ufdfa', '')
    letters = [ch for ch in txt if ch.isalpha()]
    if not letters: return False
    return sum(1 for ch in letters if AR.match(ch)) / len(letters) > 0.5


SRC_KW = re.compile(r'(Sahîh|Sahih|Buhârî|Müslim|Tirmizî|Nesâî|Ebû|Ebu |İbn|Hadis|hasen|Hasen)')
SRC_START = re.compile(r'^(Sahîh|Sahih|Peygamber Efendimiz|Enes bin)')


def clean_source(t):
    t = t.strip()
    if t.startswith('('): t = t[1:]
    if t.count(')') > t.count('('): t = t[:t.rindex(')')] + t[t.rindex(')') + 1:]
    return t.strip()


def short(t): return len(t) <= 70 and ':' not in t and '!' not in t


def classify_note(text):
    """Notu [(tür, metin)] parçalarına ayırır: title / source / info.
    Ayet numarası gibi başlığa ait parantezler korunur; yalnızca kaynak (hadis) parantezi ayrılır."""
    if text.startswith('(') or SRC_START.match(text): return [('source', clean_source(text))]
    m = re.match(r'^(.{3,}?)\s+\((.+)$', text)
    if m and SRC_KW.match(m.group(2)):
        head = m.group(1).strip()
        return [('title' if short(head) else 'info', head), ('source', clean_source(m.group(2)))]
    return [('title' if short(text) else 'info', text)]


def main():
    paras = read_paragraphs(SRC)
    tail = next(i for i, r in enumerate(paras) if '❁' in ''.join(t for t, _, _ in r))
    sections = [{'id': 'gece-uyanma', 'title': 'Gece Uyanınca Zikir', 'cards': []}]
    cur_card, head_i = None, 0

    def new_card():
        nonlocal cur_card
        cur_card = {'blocks': []}
        sections[-1]['cards'].append(cur_card)

    def slug(s):
        m = str.maketrans('çğıöşüâîûİ', 'cgiosuaiui')
        return re.sub(r'[^a-z0-9]+', '-', s.replace('İ', 'i').lower().translate(m)).strip('-')

    for idx, runs in enumerate(paras):
        text = plain(runs)
        if not text: continue
        if idx >= tail:
            if idx == tail:  # dekoratif emoji satırı atlanır; rehber bölümü açılır
                sections.append({'id': 'okunus-rehberi', 'title': 'Okunuş Rehberi', 'cards': []})
                new_card()
                continue
            cur_card['blocks'].append({'t': 'info', 'runs': [{'x': text.replace('📖', '').strip()}]})
            continue
        nospace = re.sub(r'\s+', '', text)
        is_head = (dominant(runs) == '000000' and any(b for _, _, b in runs)) or nospace in HEAD_TEXT
        if is_head:
            title = TITLES[head_i]; head_i += 1
            sections.append({'id': slug(title), 'title': title, 'cards': []})
            cur_card = None
            continue
        if cur_card is None: new_card()
        dom = dominant(runs)
        if is_arabic(runs):
            kind = 'arabic'
        elif dom in GREENS: kind = 'okunus'
        elif dom in MEAL_BLUES: kind = 'meal'
        else: kind = 'note'
        if kind == 'note':
            has_content = any(b['t'] in ('arabic', 'okunus', 'meal') for b in cur_card['blocks'])
            if has_content: new_card()
            has_title = any(b['t'] == 'title' for b in cur_card['blocks'])
            for t, part in classify_note(text):
                if t == 'title' and (has_title or len(text) > 120): t = 'info'
                if t == 'title': has_title = True
                cur_card['blocks'].append({'t': t, 'runs': [{'x': part}]})
        elif kind == 'arabic':
            cur_card['blocks'].append({'t': 'arabic', 'runs': [{'x': text}]})
        else:
            cur_card['blocks'].append({'t': kind, 'runs': spans_for(kind, runs)})

    assert head_i == len(TITLES), head_i
    sections = [s for s in sections if any(s['cards'])]
    for s in sections: s['cards'] = [c for c in s['cards'] if c['blocks']]
    data = {'version': 1, 'source': SRC.split('/')[-1], 'sections': sections}
    with open(OUT, 'w', encoding='utf8') as f:
        json.dump(data, f, ensure_ascii=False, separators=(',', ':'))
    for s in sections: print(f"{s['id']:<45}{len(s['cards']):>4} kart")


if __name__ == '__main__': main()
