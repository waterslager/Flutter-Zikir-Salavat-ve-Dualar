#!/usr/bin/env python3
"""Word (.docx) -> assets/data/duas.json

Kullanım:  python3 tool/convert_docx.py [docx_yolu] [cikti_json]

Kurallar
- Okunuş (Türkçe okunuş) paragraflarında temel yeşiller (00B050, 196B24 ...) "rengi yok"
  sayılır (uygulama kendi temasını kullanır). Vurgulu harflerin (C00000, FF0000 ...)
  özgün HEX kodu AYNEN korunur.
- Meal paragraflarında 00B0F0 / 0F9ED5 "açıklama" (aside) olarak işaretlenir.

Duâ sınırları (referans Word dosyasındaki çizgilere göre)
- DÜZ ÇİZGİ  : paragrafın alt kenarlığı (veya ____ satırı) bir duâyı bitirir -> yeni kart.
- KESİK ÇİZGİ: "-----" satırı, AYNI duânın birbiriyle ilişkili parçalarını ayırır -> kart bölünmez.
- Aynı kart içindeki ardışık Arapça paragraflar tek Arapça metin olarak birleştirilir.
"""
import json, re, sys, zipfile, xml.etree.ElementTree as ET
from collections import Counter

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
SRC = sys.argv[1] if len(sys.argv) > 1 else 'tool/source/zikir_istigfar_dua.docx'
OVERLAY = 'tool/source/guncel_dualar.docx'   # güncellenen duâlar (varsa ana dosyanın üzerine yazar)
OUT = sys.argv[2] if len(sys.argv) > 2 else 'assets/data/duas.json'

GREENS = {'00B050', '196B24', '47D459', '4EA72E'}
OK_BASE = GREENS | {'000000', '0D0D0D', 'BFBFBF', '0070C0', 'C1F0C7', '7030A0', 'BF4E14', 'FFC000'}
MEAL_BLUES = {'0070C0', '00B0F0', '0F9ED5'}
MEAL_ASIDE = {'00B0F0', '0F9ED5'}
MEAL_BASE = {'0070C0', '196B24', '00B050', '000000', '0D0D0D', 'BFBFBF', '47D459', '4EA72E',
             'C1F0C7', '7030A0', 'BF4E14'}
AR = re.compile('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDF9\uFE70-\uFEFF]')

# Bölüm başlıkları, belgedeki sırayla (görünen ad). 1. = "NAMAZDAN SONRA DUÂ" yerine Hamd Salâvat.
TITLES = ['Hamd Salâvat', 'İsmi Azam', 'Tövbe İstiğfar', 'Genel', 'İstek ve Dilek Duaları',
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
        ppr = p.find(W + 'pPr')
        sig = None   # alt kenarlık varsa tanımının imzası (aynı kenarlıklı ardışık paragraflar tek grup)
        if ppr is not None:
            bd = ppr.find(W + 'pBdr')
            if bd is not None and bd.find(W + 'bottom') is not None:
                sig = re.sub(r'\s+', ' ', ET.tostring(bd, encoding='unicode'))
        paras.append((runs, sig))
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
SRC_START = re.compile(r'^(Sahîh|Sahih|Hadis|Hasen|Tirmizî|Nesâî|Ebû|Ebu |İbn|Beyhak|Peygamber Efendimiz|Enes bin)')


def clean_source(t):
    t = t.strip()
    if t.startswith('('): t = t[1:]
    if t.count(')') > t.count('('): t = t[:t.rindex(')')] + t[t.rindex(')') + 1:]
    return t.strip()


def short(t): return len(t) <= 70 and ':' not in t and '!' not in t


def classify_note(text, allow_title):
    """Notu [(tür, metin)] parçalarına ayırır: title / source / info."""
    if len(text) > 120: return [('info', text)]
    if text.startswith('(') or SRC_START.match(text): return [('source', clean_source(text))]
    m = re.match(r'^(.{3,}?)\s+\((.+)$', text)
    if allow_title and m and SRC_KW.match(m.group(2)):
        head = m.group(1).strip()
        return [('title' if short(head) else 'info', head), ('source', clean_source(m.group(2)))]
    if allow_title and short(text): return [('title', text)]
    return [('info', text)]


CONTENT = ('arabic', 'okunus', 'meal')


def reorder(blocks):
    """Görüntüleme düzeni: duâ ismi, Arapça, okunuş, meal, en sonda kaynak ve açıklama.
    Arapça/okunuş/meal sırası Word'deki gibi korunur; yalnızca içerikten ÖNCE gelen
    kaynak/açıklama notları sona alınır (kaynaklar önce, açıklamalar sonra)."""
    first = next((i for i, b in enumerate(blocks) if b['t'] in CONTENT), None)
    if first is None: return blocks
    head = [b for b in blocks[:first] if b['t'] == 'title']
    lead = [b for b in blocks[:first] if b['t'] in ('source', 'info')]
    lead = [b for b in lead if b['t'] == 'source'] + [b for b in lead if b['t'] == 'info']
    return head + blocks[first:] + lead


def group_ends(paras):
    """Her paragraf için: düz çizgi (alt kenarlık) burada mı çiziliyor? Word'de aynı kenarlığa sahip
    ardışık paragraflar tek grup olur ve çizgi yalnızca grubun son paragrafının altına çizilir."""
    n = len(paras)
    return [paras[i][1] is not None and (i + 1 >= n or paras[i + 1][1] != paras[i][1]) for i in range(n)]


TONE_BASE = {'000000', '0D0D0D', '-'}          # "otomatik" (siyah/beyaz) metin rengi
OVERLAY_HEADINGS = {'NAMAZDANSONRADUÂ': ('namazdan-sonra-dua', 'Namazdan Sonra Duâ')}
FIRST_OVERLAY_SECTION = 'gece-uyanma'            # ilk başlıktan önceki duâ (başlığı kendi adı olur)


def tone_runs(kind, runs):
    """İki tonlu metin: yeşil -> 'g'; otomatik (siyah/beyaz) -> okunuş ve mealde 'p' (düz ton),
    Arapçada işaretsiz; turuncu/kırmızı harfler özgün kodlarıyla ('c'); mealde açık mavi -> 'a'."""
    items, prev, last_tone = [], None, ('p', None)
    for t, col, _ in runs:
        if not t: continue
        if not re.search(r'\w', t) and prev is not None:       # boşluk / tire / kesme işareti öncekinin tonunu alır
            key = prev if prev[0] != 'c' else last_tone
        elif col in ('C00000', 'FF0000'): key = ('c', col)
        elif col in GREENS: key = ('g', None)
        elif col in MEAL_ASIDE and kind == 'meal': key = ('a', None)
        elif kind == 'arabic': key = (None, None)
        else: key = ('p', None)
        items.append([re.sub(r'\s+', ' ', t), key]); prev = key
        if key[0] != 'c': last_tone = key
    merged = []
    for t, key in items:
        if merged and merged[-1][1] == key:
            merged[-1][0] = merged[-1][0] + (t[1:] if merged[-1][0].endswith(' ') and t.startswith(' ') else t)
        else: merged.append([t, key])
    if merged:
        merged[0][0] = merged[0][0].lstrip(); merged[-1][0] = merged[-1][0].rstrip()
    out = []
    for t, (k, v) in merged:
        if not t: continue
        r = {'x': t}
        if k == 'c': r['c'] = v
        elif k in ('g', 'p', 'a'): r[{'g': 'g', 'p': 'p', 'a': 'a'}[k]] = 1
        out.append(r)
    return out


def parse_overlay(path):
    """Güncel duâlar dosyası -> {bölüm_id: (başlık, [kartlar])}. Kurallar ana dosyayla aynı (çizgiler,
    Arapça/okunuş/meal/açıklama sırası); fark: otomatik renkli (siyah/beyaz) metin de tanınır.
    Okunuş = Arapçadan hemen sonra gelen veya turuncu/kırmızı harf içeren paragraf; ondan sonraki
    paragraflar meal; meal'den sonra boş satırdan gelenler açıklama."""
    paras = read_paragraphs(path)
    ends = group_ends(paras)
    result, sec, card = {}, None, None
    st = {'phase': 'pre', 'blank': False}

    def start_section(sid, title):
        nonlocal sec, card
        sec = sid; card = None
        result.setdefault(sid, [title, []])
        st.update(phase='pre', blank=False)

    def get_card():
        nonlocal card
        if card is None:
            card = {'blocks': []}; result[sec][1].append(card)
        return card

    def close():
        nonlocal card
        card = None; st.update(phase='pre', blank=False)

    start_section(FIRST_OVERLAY_SECTION, None)
    for idx, (runs, _sig) in enumerate(paras):
        text = plain(runs)
        if not text:
            if st['phase'] == 'meal': st['blank'] = True
            if ends[idx]: close()
            continue
        nospace = re.sub(r'\s+', '', text)
        if nospace in OVERLAY_HEADINGS:
            sid, title = OVERLAY_HEADINGS[nospace]; close(); start_section(sid, title); continue
        c = get_card()
        has_emph = any(col in ('C00000', 'FF0000') and t.strip() for t, col, _ in runs)
        if is_arabic(runs):
            r = tone_runs('arabic', runs)
            if st['phase'] == 'arabic' and c['blocks'] and c['blocks'][-1]['t'] == 'arabic':
                c['blocks'][-1]['runs'].append({'x': '\n'}); c['blocks'][-1]['runs'].extend(r)   # ayrı paragraf = yeni satır
            else: c['blocks'].append({'t': 'arabic', 'runs': r})
            st['phase'] = 'arabic'
        elif st['phase'] == 'pre':
            for t, part in classify_note(text, allow_title=not any(b['t'] == 'title' for b in c['blocks'])):
                c['blocks'].append({'t': t, 'runs': [{'x': part}]})
                if t == 'title' and result[sec][0] is None: result[sec][0] = part
        elif st['phase'] in ('arabic', 'okunus') and (has_emph or st['phase'] == 'arabic'):
            c['blocks'].append({'t': 'okunus', 'runs': tone_runs('okunus', runs)}); st['phase'] = 'okunus'
        elif st['phase'] in ('okunus', 'meal') and not st['blank']:
            c['blocks'].append({'t': 'meal', 'runs': tone_runs('meal', runs)}); st['phase'] = 'meal'
        else:
            c['blocks'].append({'t': 'info', 'runs': [{'x': text}]})
        if ends[idx]: close()
    return result


def apply_overlay(sections):
    """Güncel duâlar dosyasındaki bölümler ana dosyadakilerin yerine geçer."""
    import os
    if not os.path.exists(OVERLAY): return
    by = {s['id']: s for s in sections}
    for sid, (title, cards) in parse_overlay(OVERLAY).items():
        if sid not in by or not cards: continue
        by[sid]['cards'] = cards
        by[sid].pop('placeholder', None)
        if title and sid == FIRST_OVERLAY_SECTION: by[sid]['title'] = title
    h = by['hamd-salavat']       # aynı duânın eski kopyası artık "Namazdan Sonra Duâ" bölümünde
    h['cards'] = [c for c in h['cards']
                  if not (c['blocks'] and c['blocks'][0]['t'] == 'okunus'
                          and c['blocks'][0]['runs'][0]['x'].startswith('Eʿ'))]


def main():
    paras = read_paragraphs(SRC)
    tail = next((i for i, (r, _) in enumerate(paras) if '❁' in ''.join(t for t, _, _ in r)), len(paras))
    sections = [{'id': 'namazdan-sonra-dua', 'title': 'Namazdan Sonra Duâ', 'cards': [], 'placeholder': True},
                {'id': 'gece-uyanma', 'title': 'Gece Uyanınca Zikir', 'cards': []}]
    state = {'card': None, 'head': 0}

    def slug(t):
        m = str.maketrans('çğıöşüâîûİ', 'cgiosuaiui')
        return re.sub(r'[^a-z0-9]+', '-', t.replace('İ', 'i').lower().translate(m)).strip('-')

    def card():
        if state['card'] is None:
            state['card'] = {'blocks': []}
            sections[-1]['cards'].append(state['card'])
        return state['card']

    def close(): state['card'] = None

    ends = group_ends(paras)
    for idx, (runs, _sig) in enumerate(paras):
        border = ends[idx]
        if idx >= tail: break                     # "✔ → ❁" süs satırı ve sonrası alınmaz
        text = plain(runs)
        if not text:
            if border: close()
            continue
        if re.fullmatch(r'-{5,}', text):          # kesik çizgi: aynı duânın parçaları
            if state['card'] and state['card']['blocks'] and state['card']['blocks'][-1]['t'] != 'divider':
                state['card']['blocks'].append({'t': 'divider'})
            continue
        if re.fullmatch(r'_{5,}', text):          # düz çizgi (alt çizgi karakterleri)
            close(); continue
        nospace = re.sub(r'\s+', '', text)
        is_head = (dominant(runs) == '000000' and any(b for _, _, b in runs)) or nospace in HEAD_TEXT
        if is_head:
            title = TITLES[state['head']]; state['head'] += 1
            sections.append({'id': slug(title), 'title': title, 'cards': []})
            close(); continue
        dom = dominant(runs)
        if is_arabic(runs): kind = 'arabic'
        elif dom in GREENS: kind = 'okunus'
        elif dom in MEAL_BLUES: kind = 'meal'
        else: kind = 'note'
        c = card()
        if kind == 'note':
            has_content = any(b['t'] in ('arabic', 'okunus', 'meal') for b in c['blocks'])
            has_title = any(b['t'] == 'title' for b in c['blocks'])
            for t, part in classify_note(text, allow_title=not has_content and not has_title):
                c['blocks'].append({'t': t, 'runs': [{'x': part}]})
        elif kind == 'arabic':
            c['blocks'].append({'t': 'arabic', 'runs': [{'x': text}]})
        else:
            c['blocks'].append({'t': kind, 'runs': spans_for(kind, runs)})
        if border: close()                        # düz çizgi: duâ burada biter

    assert state['head'] == len(TITLES), state['head']
    for sec in sections:
        for c in sec['cards']:
            merged = []
            for b in c['blocks']:                 # ardışık Arapça paragrafları tek metin yap
                if b['t'] == 'arabic' and merged and merged[-1]['t'] == 'arabic':
                    merged[-1]['runs'][0]['x'] += ' ' + b['runs'][0]['x']
                else: merged.append(b)
            while merged and merged[-1]['t'] == 'divider': merged.pop()
            while merged and merged[0]['t'] == 'divider': merged.pop(0)
            c['blocks'] = reorder(merged)
        sec['cards'] = [c for c in sec['cards'] if c['blocks']]
    apply_overlay(sections)
    sections = [s for s in sections if s['cards'] or s.get('placeholder')]
    data = {'version': 2, 'source': SRC.split('/')[-1], 'sections': sections}
    with open(OUT, 'w', encoding='utf8') as f:
        json.dump(data, f, ensure_ascii=False, separators=(',', ':'))
    for s in sections: print(f"{s['id']:<48}{len(s['cards']):>4} kart")


if __name__ == '__main__': main()
