#!/usr/bin/env python3
"""Word (.docx) -> assets/data/duas.json

Kullanım:  python3 tool/convert_docx.py          (tool/source/ altındaki dosyaları okur)
Doğrulama: python3 tool/verify.py                 (Word ile JSON'u harf harf karşılaştırır)

İLKE: Metin, Word'deki kod noktalarıyla AYNEN alınır (harekeler, şedde/esre sırası dahil). Yalnızca
boşluk/satır sonu karakterleri tek boşluğa indirilir. Her parçanın italik bilgisi, turuncu/kırmızı harf
kodları (C00000 = ince, FF0000 = kalın) ve yeşil/otomatik ton ayrımı Word'den okunur.

Duâ sınırları (iki gösterim desteklenir)
YENİ kural (varsayılan): kesik kesik UZUN çizgi (en az 30 tire, önerilen 40) = duâlar arası -> yeni kart;
                         kesik kesik KISA/yarım çizgi (5-29 tire, önerilen 20) = aynı duânın parçaları arası.
ESKİ kural (belgede alt kenarlıklı paragraf varsa uygulanır): DÜZ ÇİZGİ (paragraf alt kenarlığı veya ____)
                         = duâlar arası; 5+ tire satırı = aynı duânın parçaları arası.
Word, aynı kenarlığa sahip ardışık paragrafları tek grup sayar; çizgi grubun sonundadır.
Ardışık Arapça paragraflar tek kutuda birleşir.
"""
import json, os, re, sys, zipfile
import corrections
import xml.etree.ElementTree as ET
from collections import Counter, namedtuple

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
SRC = sys.argv[1] if len(sys.argv) > 1 else 'tool/source/zikir_istigfar_dua.docx'
OVERLAY = 'tool/source/guncel_dualar.docx'   # güncellenen duâlar (varsa ana dosyanın üzerine yazar)
OUT = sys.argv[2] if len(sys.argv) > 2 else 'assets/data/duas.json'

Run = namedtuple('Run', 'text color bold italic')
Para = namedtuple('Para', 'runs sig')

GREENS = {'00B050', '196B24', '47D459', '4EA72E'}
EMPH = {'C00000': 'thin', 'FF0000': 'thick'}          # turuncu = ince harf, kırmızı = kalın harf
MEAL_BLUES = {'0070C0', '00B0F0', '0F9ED5'}
MEAL_ASIDE = {'00B0F0', '0F9ED5'}
AR = re.compile('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDF9\uFE70-\uFEFF]')
DASHES = re.compile(r'(?:[-–—]\s*){5,}')                  # yalnızca tireden oluşan satır
DASH_LONG_MIN = 30                                     # bu kadar ve üzeri tire = duâlar arası (yeni kural)
WS = re.compile(r'[ \t\r\n]+')                         # yalnızca bunlar tek boşluğa iner (NBSP vb. korunur)

# Bölüm başlıkları, ana belgedeki sırayla.
TITLES = ['Hamd Salâvat', 'İsmi Azam', 'Tövbe İstiğfar', 'Genel', 'İstek ve Dilek Duaları',
          'Sıkıntı, Bela, Musibet, Dert, Keder, Üzüntü İçin', 'Rızık / Borç', 'Şifa', 'Zikir',
          'Sabah Akşam Okunacak Duâlar']
HEAD_TEXT = {'NAMAZDANSONRADUÂ', 'SABAHAKŞAMOKUNACAKDUÂLAR'}
OVERLAY_HEADINGS = {'NAMAZDANSONRADUÂ': ('namazdan-sonra-dua', 'Namazdan Sonra Duâ')}
# Ana belgedeki (zikir_istigfar_dua.docx) duâlar şimdilik gösterilmez: güncel/ek dosyalarla gelmeyen rozetler BOŞ kalır
# (içinde "yakında eklenecek" yazar). Ana belgedeki duâları yeniden göstermek için True yapın.
SHOW_MAIN_DOC = False
FIRST_OVERLAY_SECTION = 'gece-uyanma'              # ilk başlıktan önceki duâ; başlığı bölüm adı olur


# ----------------------------------------------------------------------------- okuma
def _on(el):
    return el is not None and (el.get(W + 'val') or '1') not in ('0', 'false')


def load_styles(z):
    """styles.xml -> {stil_id: (italik|None, dayandığı_stil)}. Karakter ve paragraf stillerinden gelen italik için."""
    out = {}
    try:
        root = ET.fromstring(z.read('word/styles.xml'))
    except KeyError:
        return out
    for st in root.iter(W + 'style'):
        rpr = st.find(W + 'rPr')
        ital = None
        if rpr is not None and rpr.find(W + 'i') is not None: ital = _on(rpr.find(W + 'i'))
        based = st.find(W + 'basedOn')
        out[st.get(W + 'styleId')] = (ital, based.get(W + 'val') if based is not None else None)
    return out


def style_italic(styles, sid):
    seen = set()
    while sid and sid not in seen:
        seen.add(sid)
        ital, based = styles.get(sid, (None, None))
        if ital is not None: return ital
        sid = based
    return None


def read_paragraphs(path):
    z = zipfile.ZipFile(path)
    styles = load_styles(z)
    root = ET.fromstring(z.read('word/document.xml'))
    paras = []
    for p in root.iter(W + 'p'):
        ppr = p.find(W + 'pPr')
        pst = ppr.find(W + 'pStyle') if ppr is not None else None
        p_ital = style_italic(styles, pst.get(W + 'val')) if pst is not None else None
        runs = []
        for r in p.iter(W + 'r'):
            t = ''
            for ch in r:
                if ch.tag == W + 't': t += ch.text or ''
                elif ch.tag in (W + 'tab', W + 'br'): t += ' '
            if not t: continue
            rpr = r.find(W + 'rPr')
            col, bold, ital = '-', False, None
            if rpr is not None:
                c = rpr.find(W + 'color')
                if c is not None: col = (c.get(W + 'val') or '-').upper()
                bold = _on(rpr.find(W + 'b'))
                if rpr.find(W + 'i') is not None: ital = _on(rpr.find(W + 'i'))      # doğrudan biçim en güçlüsü
                if ital is None:
                    rst = rpr.find(W + 'rStyle')
                    if rst is not None: ital = style_italic(styles, rst.get(W + 'val'))   # karakter stili (ör. "Vurgu")
            if ital is None: ital = p_ital                                               # paragraf stili
            runs.append(Run(t, col, bold, bool(ital)))
        sig = None     # alt kenarlık varsa tanımının imzası
        if ppr is not None:
            bd = ppr.find(W + 'pBdr')
            if bd is not None and bd.find(W + 'bottom') is not None:
                sig = WS.sub(' ', ET.tostring(bd, encoding='unicode'))
        paras.append(Para(runs, sig))
    return paras


def group_ends(paras):
    """Çizgi nerede çizilir? Aynı kenarlığa sahip ardışık paragraflar tek grup; çizgi son paragrafın altında."""
    n = len(paras)
    return [paras[i].sig is not None and (i + 1 >= n or paras[i + 1].sig != paras[i].sig) for i in range(n)]


def dash_kind(text, legacy):
    """'dua' = duâlar arası, 'part' = aynı duânın parçaları arası.
    Eski kuralda (legacy) tire satırı her zaman 'part'tır; yeni kuralda uzunluğa bakılır."""
    n = sum(text.count(c) for c in '-–—')
    return 'part' if legacy or n < DASH_LONG_MIN else 'dua'


def plain(runs): return WS.sub(' ', ''.join(r.text for r in runs)).strip(' ')


def dominant(runs):
    c = Counter()
    for r in runs: c[r.color] += len(r.text.strip())
    return c.most_common(1)[0][0] if c else '-'


def italic_share(runs):
    n = sum(len(r.text.strip()) for r in runs)
    return sum(len(r.text.strip()) for r in runs if r.italic) / n if n else 0


def is_arabic(runs):
    txt = ''.join(r.text for r in runs).replace('\ufdfa', '')
    letters = [ch for ch in txt if ch.isalpha()]
    return bool(letters) and sum(1 for ch in letters if AR.match(ch)) / len(letters) > 0.5


# ----------------------------------------------------------------------------- parça (run) üretimi
def make_runs(kind, runs, tone):
    """Word run'larını uygulama run'larına çevirir.
    kind: 'okunus' | 'meal' | 'arabic';  tone=True: iki tonlu metin (yeşil 'g', otomatik 'p').
    Parça anahtarı = (bayrak, renk, italik). Boşluk/noktalama öncekinin tonunu ve italiğini izler."""
    items, prev, last_tone = [], None, ('p' if tone and kind not in ('arabic', 'info') else None, None)
    for r in runs:
        t = r.text
        if not t: continue
        col = r.color
        if col in EMPH: key = ('c', col, r.italic)
        elif tone and kind == 'arabic' and col not in GREENS and col not in ('000000', '0D0D0D', '-'):
            key = ('c', col, r.italic)             # Arapça içindeki süs işareti (ör. ❁) rengiyle aynen
        elif not re.search(r'\w', t) and prev is not None:
            key = (last_tone[0], None, prev[2])
        else:
            if tone:
                if col in GREENS: flag = 'g'
                elif kind == 'meal' and col in MEAL_ASIDE: flag = 'a'
                elif kind in ('arabic', 'info'): flag = None
                else: flag = 'p'
            else:
                flag = 'a' if (kind == 'meal' and col in MEAL_ASIDE) else None
            key = (flag, None, r.italic)
        items.append([WS.sub(' ', t), key]); prev = key
        if key[0] != 'c': last_tone = (key[0], None)
    merged = []
    for t, key in items:
        if merged and merged[-1][1] == key:
            glue = t[1:] if merged[-1][0].endswith(' ') and t.startswith(' ') else t
            merged[-1][0] += glue
        else: merged.append([t, key])
    if merged:
        merged[0][0] = merged[0][0].lstrip(' '); merged[-1][0] = merged[-1][0].rstrip(' ')
    out = []
    for t, (flag, col, ital) in merged:
        if not t: continue
        r = {'x': t}
        if flag == 'c': r['c'] = col
        elif flag: r[flag] = 1
        if ital: r['i'] = 1
        out.append(r)
    return out


def note_runs(text, italic):
    r = {'x': text}
    if italic: r['i'] = 1
    return [r]


# ----------------------------------------------------------------------------- başlık / kaynak / açıklama
SRC_KW = re.compile(r'(Sahîh|Sahih|Buhârî|Müslim|Tirmizî|Nesâî|Ebû|Ebu |İbn|Hadis|hasen|Hasen)')
SRC_START = re.compile(r'^(Sahîh|Sahih|Hadis|Hasen|Tirmizî|Nesâî|Ebû|Ebu |İbn|Beyhak|Peygamber Efendimiz|Enes bin)')


def short(t): return len(t) <= 70 and ':' not in t and '!' not in t


def classify_note(text, allow_title):
    """Notu [(tür, metin)] parçalarına ayırır: title / source / info. Metin AYNEN korunur
    (parantezler dahil); bölünürken yalnızca aradaki boşluk düşer."""
    if len(text) > 120: return [('info', text)]
    if allow_title and text.endswith(('duâ', 'Duâ')): return [('title', text)]
    if text.startswith('(') or SRC_START.match(text): return [('source', text)]
    m = re.match(r'^(.{3,}?)\s+(\(.+)$', text)
    if allow_title and m and SRC_KW.match(m.group(2)[1:]):
        head = m.group(1).strip()
        return [('title' if short(head) else 'info', head), ('source', m.group(2))]
    if allow_title and short(text): return [('title', text)]
    return [('info', text)]


def note_blocks(text, runs, allow_title):
    ital = italic_share(runs) >= 0.5
    red = all(r.color == 'FF0000' for r in runs if r.text.strip())
    if red:                                                # Word'de kırmızı yazılan başlık: yerinde kalır
        return [{'t': 'title', 'runs': note_runs(text, ital)}]
    return [{'t': t, 'runs': note_runs(part, ital)} for t, part in classify_note(text, allow_title)]


# ----------------------------------------------------------------------------- görüntüleme sırası
CONTENT = ('arabic', 'okunus', 'meal')


def reorder(blocks):
    """İsim, Arapça, okunuş, meal, en sonda kaynak ve açıklama. İçerikten ÖNCE gelen kaynak/açıklama
    notları sona alınır (kaynaklar önce). Arapça/okunuş/meal sırası Word'deki gibidir."""
    first = next((i for i, b in enumerate(blocks) if b['t'] in CONTENT), None)
    if first is None: return blocks
    head = [b for b in blocks[:first] if b['t'] == 'title']
    lead = [b for b in blocks[:first] if b['t'] in ('source', 'info')]
    lead = [b for b in lead if b['t'] == 'source'] + [b for b in lead if b['t'] == 'info']
    return head + blocks[first:] + lead


def finish_card(c, arabic_glue):
    # Renk/boşluktan türü yanlış anlaşılan satırlar (Word'deki anlamına göre)
    for x in (getattr(c, 'get', lambda *a: None)('blocks') if isinstance(c, dict) else c) or []:
        if 'runs' in x:
            head = ''.join(r['x'] for r in x['runs']).lstrip()
            for start, kind in (('Ve lâ tekilnâ', 'okunus'), ('“Vahlul', 'okunus'), ('Ey Rabbim! Bütün işler', 'meal'),
                                ('“Dilimden de', 'meal'), ('(Yâ Rabb!', 'meal')):
                if head.startswith(start): x['t'] = kind
    merged = []
    for b in c['blocks']:                           # ardışık Arapça paragraflar tek metin
        if b['t'] == 'arabic' and merged and merged[-1]['t'] == 'arabic':
            # Word'de satır "أَوْ" ile bölünmüşse cümle sürüyor demektir: boşlukla birleştir
            tail = ''.join(r['x'] for r in merged[-1]['runs']).rstrip()
            merged[-1]['runs'].append({'x': ' ' if tail.endswith('أَوْ') else arabic_glue}); merged[-1]['runs'].extend(b['runs'])
        elif b['t'] == 'title' and merged and merged[-1]['t'] == 'title':
            # ardışık kırmızı satırlar tek başlık (arada boşluk yok); açık parantez varsa aynı cümledir
            head = ''.join(r['x'] for r in merged[-1]['runs'])
            merged[-1]['runs'].append({'x': ' ' if head.count('(') > head.count(')') else '\n'}); merged[-1]['runs'].extend(b['runs'])
        else: merged.append(b)
    while merged and merged[-1]['t'] == 'divider': merged.pop()
    while merged and merged[0]['t'] == 'divider': merged.pop(0)
    c['blocks'] = reorder(merged)


# ----------------------------------------------------------------------------- ana belge
def slug(t):
    m = str.maketrans('çğıöşüâîûİ', 'cgiosuaiui')
    return re.sub(r'[^a-z0-9]+', '-', t.replace('İ', 'i').lower().translate(m)).strip('-')


def parse_main(path):
    paras = read_paragraphs(path)
    ends = group_ends(paras)
    legacy = any(p.sig for p in paras)            # alt kenarlık varsa eski ayırıcı kuralı
    tail = next((i for i, p in enumerate(paras) if '❁' in ''.join(r.text for r in p.runs)), len(paras))
    sections = [{'id': 'namazdan-sonra-dua', 'title': 'Namazdan Sonra Duâ', 'cards': [], 'placeholder': True},
                {'id': 'gece-uyanma', 'title': 'Gece Uyanınca Zikir', 'cards': []}]
    st = {'card': None, 'head': 0}

    def card():
        if st['card'] is None:
            st['card'] = {'blocks': []}; sections[-1]['cards'].append(st['card'])
        return st['card']

    for idx, p in enumerate(paras):
        if idx >= tail: break                      # "✔ → ❁" süs satırı ve sonrası alınmaz
        runs, text = p.runs, plain(p.runs)
        if not text:
            if ends[idx]: st['card'] = None
            continue
        if DASHES.fullmatch(text):                 # kesik çizgi
            if dash_kind(text, legacy) == 'dua': st['card'] = None
            else:
                c = st['card']
                if c and c['blocks'] and c['blocks'][-1]['t'] != 'divider': c['blocks'].append({'t': 'divider'})
            continue
        if re.fullmatch(r'_{5,}', text):           # düz çizgi (alt çizgi karakterleri)
            st['card'] = None; continue
        nospace = re.sub(r'\s+', '', text)
        dom = dominant(runs)
        if (dom == '000000' and any(r.bold for r in runs)) or nospace in HEAD_TEXT:
            title = TITLES[st['head']]; st['head'] += 1
            sections.append({'id': slug(title), 'title': title, 'cards': []})
            st['card'] = None; continue
        if is_arabic(runs): kind = 'arabic'
        elif dom in GREENS: kind = 'okunus'
        elif dom in MEAL_BLUES: kind = 'meal'
        else: kind = 'note'
        c = card()
        if kind == 'note':
            has_content = any(b['t'] in CONTENT for b in c['blocks'])
            has_title = any(b['t'] == 'title' for b in c['blocks'])
            c['blocks'].extend(note_blocks(text, runs, allow_title=not has_content and not has_title))
        else:
            c['blocks'].append({'t': kind, 'runs': make_runs(kind, runs, tone=False)})
        if ends[idx]: st['card'] = None
    assert st['head'] == len(TITLES), st['head']
    for s in sections:
        for c in s['cards']: finish_card(c, ' ')
        s['cards'] = [c for c in s['cards'] if c['blocks']]
    return sections


# ----------------------------------------------------------------------------- güncel duâlar dosyası
def parse_overlay(path, default_section=FIRST_OVERLAY_SECTION):
    """{bölüm_id: [başlık, [kartlar]]}. Otomatik (siyah/beyaz) renkli metin de tanınır:
    Okunuş = Arapçadan hemen sonra gelen veya turuncu/kırmızı harf içeren paragraf; sonrakiler meal;
    meal'den sonra boş satırdan gelenler açıklama."""
    paras = read_paragraphs(path)
    ends = group_ends(paras)
    legacy = any(p.sig for p in paras)
    result, st = {}, {'sec': None, 'card': None, 'phase': 'pre', 'blank': False}

    def start(sid, title):
        st.update(sec=sid, card=None, phase='pre', blank=False)
        result.setdefault(sid, [title, []])

    def close(): st.update(card=None, phase='pre', blank=False)

    def card():
        if st['card'] is None:
            st['card'] = {'blocks': []}; result[st['sec']][1].append(st['card'])
        return st['card']

    start(default_section, None)
    for idx, p in enumerate(paras):
        runs, text = p.runs, plain(p.runs)
        if not text:
            if st['phase'] == 'meal': st['blank'] = True
            if ends[idx]: close()
            continue
        if DASHES.fullmatch(text):
            if dash_kind(text, legacy) == 'dua': close()
            elif st['card'] and st['card']['blocks'] and st['card']['blocks'][-1]['t'] != 'divider':
                st['card']['blocks'].append({'t': 'divider'})
            st.update(phase='pre', blank=False)      # yeni parça: sıra baştan (başlık/Arapça/okunuş/meal)
            continue
        nospace = re.sub(r'\s+', '', text)
        if nospace in OVERLAY_HEADINGS:
            close(); start(*OVERLAY_HEADINGS[nospace]); continue
        c = card()
        has_emph = any(r.color in EMPH and r.text.strip() for r in runs)
        if is_arabic(runs):
            c['blocks'].append({'t': 'arabic', 'runs': make_runs('arabic', runs, tone=True)})
            st['phase'] = 'arabic'
        elif text.startswith(('Ve lâ tekilnâ', '“Vahlul')):        # boş satır/renk yüzünden karışan okunuşlar
            c['blocks'].append({'t': 'okunus', 'runs': make_runs('okunus', runs, tone=True)}); st.update(phase='okunus', blank=False)
        elif text.startswith(('Ey Rabbim! Bütün işler', '“Dilimden de', '(Yâ Rabb!', 'Ey mülkün sahibi', 've onu hiç hesap')):   # ve mealleri
            c['blocks'].append({'t': 'meal', 'runs': make_runs('meal', runs, tone=True)}); st.update(phase='meal', blank=False)
        elif st['phase'] == 'pre':
            blocks = note_blocks(text, runs, allow_title=not c['blocks'] or c['blocks'][-1]['t'] == 'divider' or not any(b['t'] == 'title' for b in c['blocks']))
            for b in blocks:
                if b['t'] == 'title' and result[st['sec']][0] is None: result[st['sec']][0] = b['runs'][0]['x']
            c['blocks'].extend(blocks)
        elif st['phase'] in ('arabic', 'okunus') and (has_emph or st['phase'] == 'arabic'):
            c['blocks'].append({'t': 'okunus', 'runs': make_runs('okunus', runs, tone=True)}); st['phase'] = 'okunus'
        elif st['phase'] in ('okunus', 'meal') and not st['blank'] and not text.startswith(('Rasûl', 'Resûl')):
            c['blocks'].append({'t': 'meal', 'runs': make_runs('meal', runs, tone=True)}); st['phase'] = 'meal'
        else:                                      # meal'den sonra boş satırla gelen: açıklama / kaynak
            blocks = note_blocks(text, runs, allow_title=False)
            if len(blocks) == 1 and blocks[0]['runs'][0]['x'] == text:
                blocks[0]['runs'] = make_runs('info', runs, tone=True)    # parça başına italik ve ton
            c['blocks'].extend(blocks)
        if ends[idx]: close()
    for _, cards in result.values():
        for c in cards: finish_card(c, '\n')      # ayrı paragraf = yeni satır
    return result


def apply_overlay(sections):
    """Güncel duâlar dosyasındaki bölümler ana dosyadakilerin yerine geçer."""
    touched = set()
    if not os.path.exists(OVERLAY): return touched
    by = {s['id']: s for s in sections}
    for sid, (title, cards) in parse_overlay(OVERLAY).items():
        if sid not in by or not cards: continue
        touched.add(sid)
        by[sid]['cards'] = cards
        by[sid].pop('placeholder', None)
        if title and sid == FIRST_OVERLAY_SECTION: by[sid]['title'] = title
    h = by['hamd-salavat']       # aynı duânın eski kopyası artık "Namazdan Sonra Duâ" bölümünde
    h['cards'] = [c for c in h['cards']
                  if not (c['blocks'] and c['blocks'][0]['t'] == 'okunus' and c['blocks'][0]['runs'][0]['x'].startswith('Eʿ'))]
    return touched


def apply_extras(sections):
    """tool/source/ekler/<bölüm-id>__<sıra>.docx dosyalarındaki duâlar, ilgili bölümün sonuna eklenir
    (ör. namazdan-sonra-dua__01.docx). Dosyada bölüm başlığı gerekmez; ayırıcılar yeni kurala göredir."""
    import bundle
    touched = set()
    by = {s['id']: s for s in sections}
    for path in bundle.parts():
        sid = os.path.basename(path).split('__')[0]
        if sid not in by: raise SystemExit(f'{path}: "{sid}" adlı bölüm yok. Bölümler: {", ".join(by)}')
        title, cards = parse_overlay(path, sid)[sid]
        pos = re.search(r'__sira(\d+)\.docx$', path)      # <id>__sira05.docx: 5. sıraya girer, sonrakiler kayar
        at = int(pos.group(1)) - 1 if pos else len(by[sid]['cards'])
        by[sid]['cards'][at:at] = cards
        by[sid].pop('placeholder', None)
        touched.add(sid)
    return touched


def main():
    sections = parse_main(SRC)
    touched = apply_overlay(sections)
    if not SHOW_MAIN_DOC:
        for sec in sections:
            if sec['id'] not in touched:      # ana belgedeki eski duâlar atılır (ek dosyalar ÜSTÜNE eklenmesin)
                sec['cards'] = []; sec['placeholder'] = True
    apply_extras(sections)
    sections = [s for s in sections if s['cards'] or s.get('placeholder')]
    data = {'version': 4, 'source': os.path.basename(SRC), 'main_doc_shown': SHOW_MAIN_DOC, 'sections': sections}
    log = corrections.apply_to_data(data)             # yazım düzeltmeleri (tool/corrections.py)
    corrections.write_report(log)
    print(f'{len(log)} yazım düzeltmesi uygulandı (ayrıntı: tool/duzeltmeler_raporu.txt)')
    with open(OUT, 'w', encoding='utf8') as f:
        json.dump(data, f, ensure_ascii=False, separators=(',', ':'))
    for s in sections: print(f"{s['id']:<46}{len(s['cards']):>4} kart" + ('  (boş)' if not s['cards'] else ''))


if __name__ == '__main__': main()
