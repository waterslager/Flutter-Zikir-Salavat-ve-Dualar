#!/usr/bin/env python3
"""Word <-> JSON doğrulaması (convert_docx.py'den BAĞIMSIZ, kendi okuyucusuyla).

Word'deki her paragrafın her harfi (kod noktası), italiği, turuncu/kırmızı harf rengi ve (güncel duâlarda)
yeşil/otomatik tonu uygulama verisinde (assets/data/duas.json) aynen var mı diye bakar.
Kullanım: python3 tool/verify.py   -> hata varsa çıkış kodu 1
"""
import json, re, sys, zipfile
sys.path.insert(0, 'tool')
import corrections
import xml.etree.ElementTree as ET

W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
MAIN, OVERLAY, DATA = 'tool/source/zikir_istigfar_dua.docx', 'tool/source/guncel_dualar.docx', 'assets/data/duas.json'
EXTRAS = 'tool/source/ekler/*.docx'
EMPH = {'C00000': 'N', 'FF0000': 'T'}
GREEN = {'00B050', '196B24', '47D459', '4EA72E'}
AR = re.compile('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDF9\uFE70-\uFEFF]')


def on(e): return e is not None and (e.get(W + 'val') or '1') not in ('0', 'false')


def styles_of(z):
    out = {}
    try: root = ET.fromstring(z.read('word/styles.xml'))
    except KeyError: return out
    for st in root.iter(W + 'style'):
        rpr = st.find(W + 'rPr'); it = None
        if rpr is not None and rpr.find(W + 'i') is not None: it = on(rpr.find(W + 'i'))
        b = st.find(W + 'basedOn')
        out[st.get(W + 'styleId')] = (it, b.get(W + 'val') if b is not None else None)
    return out


def resolve(styles, sid):
    seen = set()
    while sid and sid not in seen:
        seen.add(sid); it, base = styles.get(sid, (None, None))
        if it is not None: return it
        sid = base
    return None


def read(path):
    z = zipfile.ZipFile(path); styles = styles_of(z)
    root = ET.fromstring(z.read('word/document.xml'))
    out = []
    for p in root.iter(W + 'p'):
        ps = p.find(W + 'pPr/' + W + 'pStyle')
        p_it = resolve(styles, ps.get(W + 'val')) if ps is not None else None
        runs = []
        for r in p.iter(W + 'r'):
            t = ''.join((c.text or '') if c.tag == W + 't' else (' ' if c.tag in (W + 'tab', W + 'br') else '') for c in r)
            if not t: continue
            rpr = r.find(W + 'rPr'); col, it, b = '-', None, False
            if rpr is not None:
                c = rpr.find(W + 'color'); col = (c.get(W + 'val') or '-').upper() if c is not None else '-'
                b = on(rpr.find(W + 'b'))
                if rpr.find(W + 'i') is not None: it = on(rpr.find(W + 'i'))
                if it is None and rpr.find(W + 'rStyle') is not None: it = resolve(styles, rpr.find(W + 'rStyle').get(W + 'val'))
            if it is None: it = p_it
            runs.append((t, col, bool(it), b))
        bd = p.find(W + 'pPr/' + W + 'pBdr/' + W + 'bottom')
        sig = ET.tostring(p.find(W + 'pPr/' + W + 'pBdr'), encoding='unicode') if bd is not None else None
        out.append((runs, sig))
    return out


def token(ch, ital, emph, tone):
    """Bir harfin kimliği: kod noktası + italik + vurgu rengi + ton (noktalama için yalnızca harf)."""
    if not re.search(r'\w', ch) or ch in '\u0640': return ch + '--' + ';'
    return ch + ('i' if ital else '_') + emph + ';' if tone is None else ch + ('i' if ital else '_') + emph + tone + ';'


def docx_seq(runs, tone_mode, arabic, note=False):
    """Word paragrafını harf kimliklerine çevirir. Önce uygulamadakiyle AYNI yazım düzeltmeleri uygulanır
    (tool/corrections.py), yani karşılaştırma "Word + düzeltmeler = uygulama" biçimindedir."""
    chars = []
    for t, col, it, _b in runs:
        emph = '-' if note else EMPH.get(col, '-')
        if note: tone = '-'
        elif tone_mode and emph == '-': tone = 'g' if col in GREEN else ('-' if arabic else 'p')
        else: tone = '-' if tone_mode else None
        for ch in t: chars.append((ch, (it, emph, tone)))
    # boşluk karakterlerini dönüştürücüdeki gibi tek boşluğa indir, sonra düzeltmeleri uygula
    norm = []
    for ch, a in chars:
        if ch in ' \t\r\n':
            if norm and norm[-1][0] == ' ': continue
            ch = ' '
        norm.append((ch, a))
    norm = corrections.correct(norm, 'arabic' if arabic else 'latin')
    return ''.join(token(ch, a[0], a[1], a[2]) for ch, a in norm if ch not in ' \t\r\n')


def json_seq(runs, tone_mode, note=False):
    toks = []
    for r in runs:
        for ch in r['x']:
            if ch in ' \t\r\n': continue
            emph = '-' if note else {'C00000': 'N', 'FF0000': 'T'}.get(r.get('c'), '-')
            tone = '-' if note else ('g' if r.get('g') else ('p' if r.get('p') else '-'))
            toks.append(token(ch, bool(r.get('i')), emph, tone if tone_mode else None))
    return ''.join(toks)


def is_arabic(runs):
    txt = ''.join(r[0] for r in runs).replace('\ufdfa', '')
    letters = [c for c in txt if c.isalpha()]
    return bool(letters) and sum(1 for c in letters if AR.match(c)) / len(letters) > 0.5


def group_ends(paras):
    n = len(paras)
    return [paras[i][1] is not None and (i + 1 >= n or paras[i + 1][1] != paras[i][1]) for i in range(n)]


def check(path, data, tone_mode, skip):
    paras = read(path)
    # Aday diziler: içerik blokları (Arapça/okunuş/meal; vurgu ve ton dahil) ve not blokları (başlık/kaynak/açıklama)
    content, notes = [], []
    for sec in data['sections']:
        for c in sec['cards']:
            body = [(b['t'], b.get('runs', [])) for b in c['blocks'] if b['t'] != 'divider']
            for t, rs in body:
                if t in ('arabic', 'okunus', 'meal'): content.append(json_seq(rs, tone_mode))
                else: notes.append(json_seq(rs, tone_mode, note=True))
            for ta, ra in body:
                for tb, rb in body:
                    if ta in ('title', 'info') and tb == 'source': notes.append(json_seq(ra, tone_mode, True) + json_seq(rb, tone_mode, True))
    blob_c, blob_n = '\x00'.join(content), '\x00'.join(notes)
    ok = bad = 0
    for i, (runs, _sig) in enumerate(paras):
        text = re.sub(r'\s+', '', ''.join(r[0] for r in runs))
        if not text or re.fullmatch(r'[-_]+', text) or skip(i, runs, text): continue
        qc = docx_seq(runs, tone_mode, is_arabic(runs))
        qn = docx_seq(runs, tone_mode, is_arabic(runs), note=True)
        if blob_c.find(qc) >= 0 or blob_n.find(qn) >= 0: ok += 1
        else:
            bad += 1
            print(f'  HATA paragraf {i}: {"".join(r[0] for r in runs)[:60]!r}')
    return ok, bad


def main():
    data = json.load(open(DATA, encoding='utf8'))
    total_bad = 0
    # güncel duâlar: tüm paragraflar (bölüm başlığı hariç), ton dahil
    ok, bad = check(OVERLAY, data, True, lambda i, runs, t: t == 'NAMAZDANSONRADUÂ')
    print(f'güncel_dualar.docx : {ok} paragraf birebir aynı, {bad} hata'); total_bad += bad
    import glob
    for path in sorted(glob.glob(EXTRAS)):
        ok, bad = check(path, data, True, lambda i, runs, t: False)
        print(f'{path.split("/")[-1]:<19}: {ok} paragraf birebir aynı, {bad} hata'); total_bad += bad
    if not data.get('main_doc_shown', True):
        print('ana belge          : gösterilmiyor (diğer rozetler boş) - atlandı')
        print('SONUÇ:', 'TAMAM - Word ile uygulama verisi birebir aynı' if total_bad == 0 else f'{total_bad} HATA')
        sys.exit(1 if total_bad else 0)
    # ana belge: güncel dosyayla değiştirilen kısım (Gece + Hamd Salâvat'ın ilk kartı) ve başlıklar hariç
    paras = read(MAIN); ends = group_ends(paras)
    first_head = next(i for i, (r, _) in enumerate(paras) if re.sub(r'\s+', '', ''.join(x[0] for x in r)) == 'NAMAZDANSONRADUÂ')
    first_end = next(i for i in range(first_head, len(paras)) if ends[i])
    tail = next((i for i, (r, _) in enumerate(paras) if '❁' in ''.join(x[0] for x in r)), len(paras))

    def skip(i, runs, t):
        if i <= first_end or i >= tail: return True                       # değiştirilen kısım / süs satırı
        b = sum(len(x[0].strip()) for x in runs if x[3]); n = sum(len(x[0].strip()) for x in runs)
        black = sum(len(x[0].strip()) for x in runs if x[1] == '000000')
        return n and b / n > .9 and black / n > .9 or t in ('SABAHAKŞAMOKUNACAKDUÂLAR',)   # bölüm başlıkları
    ok, bad = check(MAIN, data, False, skip)
    print(f'ana belge          : {ok} paragraf birebir aynı, {bad} hata'); total_bad += bad
    print('SONUÇ:', 'TAMAM - Word ile uygulama verisi birebir aynı' if total_bad == 0 else f'{total_bad} HATA')
    sys.exit(1 if total_bad else 0)


if __name__ == '__main__': main()
