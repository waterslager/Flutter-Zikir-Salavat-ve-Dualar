# -*- coding: utf-8 -*-
"""Yazım düzeltmeleri (Word'de hata olsa bile doğrusu uygulanır).

Kullanıcı kararı: Arapça yazılış Kur'an standardına (şedde, fetha, hançer elif, boşluk, hareke) ve Türkçe
yazım kurallarına göre DÜZELTİLİR; Word'deki hata aynen taşınmaz. Her düzeltme aşağıdaki kurallardan biridir,
uygulanan her yer `tool/duzeltmeler_raporu.txt` dosyasına yazılır. Kural eklemek için ilgili listeye satır ekleyin.
Harflerin italik/renk/ton nitelikleri düzeltilen harfte korunur.
convert_docx.py ve verify.py aynı kuralları kullanır ("Word + düzeltmeler = uygulama" kontrolü).
"""
import re

FATHA, DAMMA, KASRA, SHADDA, SUKUN, DAGGER = '\u064E', '\u064F', '\u0650', '\u0651', '\u0652', '\u0670'

# (kimlik, desen, yerine, açıklama). Word'deki baskın sıra: önce şedde, sonra hareke.
ARABIC_RULES = [
    ('hisab', r'(\u062D\u0650\u0633\u064E\u0627\u0628)\u0628', '\\1\u064D', 'Yazım: حِسَابب -> حِسَابٍ'),
    ('alt-elif', r'\u0656(?=\u0653?[\u064A\u06CC])', '\u0650', 'Mushaf tipi alt elif (U+0656) esre olarak görünmediği için normal esre yapıldı'),
    ('nefsu', r'(?<=\u0641\u064E\u0627\u0644\u0646)([\u064E\u0651]+\u0641\u0652\u0633)\u064E', '\\1\u064F', 'Gramer: فَالنَّفْسَ -> فَالنَّفْسُ (mübteda merfudur)'),
    ('gida', r'\u063A\u0650\u0636(?=\u064E\u0627\u0626)', '\u063A\u0650\u0630', 'İmla: غِضَائِهَا -> غِذَائِهَا (gıda, zel ile)'),
    ('elif-lam-mim', r'\u0627\u0644\u0645(?=\u060C)', '\u0627\u0644\u0653\u0645\u0653', 'Tecvid: الٓمٓ harflerine med işareti eklendi'),
    ('esre-06ea', r'\u06EA', '\u0650', 'Mushaf tipi alt işaret (U+06EA) yazı tipinde esre görünmediği için normal esre yapıldı'),
    ('lafza-allah', r'(?:(?<=\u0644)|(?<=\u0644\u0650))\u0644(?=[\u064E\u0670]*\u0651)[\u064E\u0651\u0670]+(?=\u0647)', '\u0644' + SHADDA + DAGGER,
     'الله lafzı: ikinci lam üzerinde şedde + hançer elif (اللّٰه)'),
    ('humma-fetha', r'(\u0647\u064F\u0645\u0651)(?![\u064E\u064F\u0650])', r'\1' + FATHA,
     'اللَّهُمَّ: mim üzerindeki şeddeye eksik fetha eklendi'),
    ('bas-elif-fetha', r'((?:^|[\n.:؟!❁*]) *)\u0627(?=\u0644)', r'\1' + '\u0627' + FATHA,
     'Satır ve söz başındaki "ال" elifine fetha (اَلْ); Word\'deki hareke silinmez'),
    ('ilah-hancer', r'(\u0625\u0650\u0644)\u0670', r'\1' + FATHA + DAGGER,
     'إِلَٰهَ: lam üzerine fetha eklendi (Kur\'an yazımı)'),
    ('rahman-hancer', r'\u0645\u0670\u0646', '\u0645' + FATHA + DAGGER + '\u0646',
     'الرَّحْمَٰنِ: mim üzerine fetha eklendi (Kur\'an yazımı)'),
    ('ighfir-li-bosluk', r'(\u0627\u063A\u0652\u0641\u0650\u0631\u0652)(?=\u0644\u0650\u064A)', r'\1 ',
     'اغْفِرْ لِي: iki kelime arasına eksik boşluk eklendi'),
    ('ilahe-hancer', r'(\u0625\u0650\u0644\u064E)(?=\u0647)', r'\1' + DAGGER,
     'إِلَٰهَ: eksik hançer elif eklendi'),
    ('inni-ye', r'(\u0625\u0650\u0646[\u0650\u0651]{2})\u0649\u0653', r'\1' + '\u064A',
     'إِنِّي: yanlış "ىٓ" yazımı düzeltildi'),
    ('gorunmez-karakter', r'\u200B', '', 'Görünmez boşluk karakteri kaldırıldı'),
    ('virgul-bosluk', r'\u060C(?=[\u0621-\u064A])', '\u060C ', 'Arapça virgülden sonra eksik boşluk eklendi'),
    ('ya-noktali', r'(\u0650\u0651?|\u0651\u0650)\u0649(?![\u064B-\u0655\u0670])', r'\1' + '\u064A',
     'Kesreden sonra noktasız "ى" yerine "ي"'),
]

# (kimlik, aranan, yerine, açıklama): düz metin değişimi
LATIN_RULES = [
    ('istedig', 'istediğ şeyleri', 'istediği şeyleri', 'Yazım: istediğ -> istediği'),
    ('tibbil', 'Şifa Salavâtı-Tıbbil Kulubi /', 'Şifa Salavâtı (Tıbbil Kulubi /', 'Yazım: eksik parantez açıldı'),
    ('istirca', 'Müslim İstircâ”', 'Müslim “İstircâ”', 'Yazım: eksik tırnak'),
    ('sure-bosluk', 'Sûresi(', 'Sûresi (', 'Yazım: boşluk'),
    ('gunah-ii', 'Günahlarıımı', 'Günahlarımı', 'Yazım: Günahlarıımı -> Günahlarımı'),
    ('nesai-a', 'Nesaî', 'Nesâî', 'Yazım: Nesaî -> Nesâî'),
    ('tirmizi', 'Tirmizi,', 'Tirmizî,', 'Yazım: Tirmizi -> Tirmizî'),
    ('z1', 'Bi başka', 'Bir başka', 'Yazım: Bi başka -> Bir başka'),
    ('z2', 'Rabbül-melâiketihî', 'Rabbü’l-melâiketi', 'Yazım: Rabbül-melâiketihî -> Rabbü’l-melâiketi'),
    ('z3', 'iki cümle. Sahîh', 'iki cümle.” Sahîh', 'Yazım: iki cümle. Sahîh -> iki cümle.” Sahîh'),
    ('z4', "lehü'l-hâmdü", "lehü'l-hamdü", "Yazım: lehü'l-hâmdü -> lehü'l-hamdü"),
    ('z5', 'lehü’l-hâmdü', 'lehü’l-hamdü', 'Yazım: lehü’l-hâmdü -> lehü’l-hamdü'),
    ('z6', 'ecir’nî', 'ecirnî', 'Yazım: ecir’nî -> ecirnî'),
    ('z7', 'eb’râr', 'ebrâr', 'Yazım: eb’râr -> ebrâr'),
    ('z8', 'okuyuncada', 'okuyunca da', 'Yazım: okuyuncada -> okuyunca da'),
    ('z9', 'Allâh’ım! kusurlarımı', 'Allâh’ım! Kusurlarımı', 'Yazım: Allâh’ım! kusurlarımı -> Allâh’ım! Kusurlarımı'),
    ('kesme-isareti', "'", '\u2019', "Düz kesme işareti (') -> tipografik kesme işareti (’), metnin geri kalanıyla aynı"),
    ('afini', 've afinî', 've âfinî', 'عافني: uzun â (âfinî)'),
    ('afiyet', 'afiyete', 'âfiyete', 'العافية: uzun â (âfiyete)'),
    ('vallahu', 'vallâhü ekber', 'vallâhu ekber', 'وَاللّٰهُ أَكْبَرُ: sonu ü değil u (vallâhu)'),
    ('magrem', 'mağ\u2019remi', 'mağremi', 'Gereksiz kesme işareti kaldırıldı (mağremi)'),
    ('buyuk-v', 'Ve\u2019s-salâtü', 've\u2019s-salâtü', 'Cümle ortasında küçük harf (ve’s-salâtü)'),
    ('nesai', 'Nesâi', 'Nesâî', 'Nesâî (uzun î)'),
    ('ahiret', 'ahiret için', 'âhiret için', 'Metnin geri kalanıyla tutarlı yazım (âhiret)'),
    ('fazla-tirnak', 'yükselt\u201d)', 'yükselt)', 'Açılışı olmayan fazladan kapanış tırnağı kaldırıldı'),
    ('sav-nokta', '(s.a.v):', '(s.a.v.):', 'Kısaltma noktası (s.a.v.)'),
    ('hadis-tirnak', 'edileceği,\u201d Eğer', 'edileceği, eğer', 'Fazladan kapanış tırnağı kaldırıldı, "eğer" küçük harf'),
    ('ilah', 'ilah yoktur, O tektir', 'ilâh yoktur, O tektir', 'Metnin geri kalanıyla tutarlı yazım (ilâh)'),
    ('vallahi', 'vallahi ben', 'vallâhi ben', 'Allâh lafzında metnin geri kalanıyla tutarlı yazım (vallâhi)'),
    ('ek1', 'Nefsin tuzağından', '(Nefsin tuzağından', 'Yazım: Nefsin tuzağından -> (Nefsin tuzağından'),
    ('ek2', '(Gıybet, İftira ile', 'Gıybet, İftira ile', 'Yazım: (Gıybet, İftira ile -> Gıybet, İftira ile'),
    ('ek3', 'Senden başka ilah yoktur', 'Senden başka ilâh yoktur', 'Yazım: Senden başka ilah yoktur -> Senden başka ilâh yoktur'),
    ('ek4', 'Allâh’dan başka ilah', 'Allâh’tan başka ilâh', 'Yazım: Allâh’dan başka ilah -> Allâh’tan başka ilâh'),
    ('ek5', 'dürtüşdürme', 'dürtüştürme', 'Yazım: dürtüşdürme -> dürtüştürme'),
    ('ek6', 'mâ bade’l', 'mâ ba‘de’l', 'Yazım: mâ bade’l -> mâ ba‘de’l'),
    ('ek7', '! ölüm hâlimi', '! Ölüm hâlimi', 'Yazım: ! ölüm hâlimi -> ! Ölüm hâlimi'),
    ('ek8', 'haşrolunacağı bildirmiştir', 'haşrolunacağını bildirmiştir', 'Yazım: haşrolunacağı bildirmiştir -> haşrolunacağını bildirmiştir'),
    ('ek9', 'Sahîhi Buhârî', 'Sahîh-i Buhârî', 'Yazım: Sahîhi Buhârî -> Sahîh-i Buhârî'),
    ('ek10', 'Sahîhi Müslim', 'Sahîh-i Müslim', 'Yazım: Sahîhi Müslim -> Sahîh-i Müslim'),
    ('ek11', 'limā', 'limâ', 'Yazım: limā -> limâ'),
    ('ek12', 'Allāhümme', 'Allâhümme', 'Yazım: Allāhümme -> Allâhümme'),
    ('ek13', 'Rabbim! doğrusu', 'Rabbim! Doğrusu', 'Yazım: Rabbim! doğrusu -> Rabbim! Doğrusu'),
    ('ek14', 'Peygamberimiz (s.a.v.) sıkıntı', 'Peygamberimiz’in (s.a.v.) sıkıntı', 'Yazım: Peygamberimiz (s.a.v.) sıkıntı -> Peygamberimiz’in (s.a.v.) sıkıntı'),
    ('ek15', 'Allâh’ım! beni, anne', 'Allâh’ım! Beni, anne', 'Yazım: Allâh’ım! beni, anne -> Allâh’ım! Beni, anne'),
    ('ek16', 'Hadis alimi', 'Hadis âlimi', 'Yazım: Hadis alimi -> Hadis âlimi'),
    ('ek17', 'Allah’ım! Bizi', 'Allâh’ım! Bizi', 'Yazım: Allah’ım! Bizi -> Allâh’ım! Bizi'),
    ('ek18', 'üç haysesi daha kişi', 'üç hasyesi kadar daha kişi', 'Yazım: üç haysesi daha kişi -> üç hasyesi kadar daha kişi'),
    ('ek19', 'haysesi', 'hasyesi', 'Yazım: haysesi -> hasyesi'),
    ('ek20', 've’l-fakri ve azâbi’l-kabri', 've’l-fakri, Allâhümme innî e‘ûzü bike min azâbi’l-kabri', 'Yazım: ve’l-fakri ve azâbi’l-kabri -> ve’l-fakri, Allâhümme innî e‘ûzü bike min azâbi’l-kabri'),
    ('ek21', 've’l-cüzzâmi', 've’l-cüzâmi', 'Yazım: ve’l-cüzzâmi -> ve’l-cüzâmi'),
    ('ek22', 'Ebu Dâvûd', 'Ebû Dâvûd', 'Yazım: Ebu Dâvûd -> Ebû Dâvûd'),
    ('ek23', '(s.a v.)', '(s.a.v.)', 'Yazım: (s.a v.) -> (s.a.v.)'),
    ('ek24', 'Muttefekun', 'Müttefekun', 'Yazım: Muttefekun -> Müttefekun'),
    ('ek25', 'Hızır AS ”Bu', 'Hızır (a.s.): “Bu', 'Yazım: Hızır AS ”Bu -> Hızır (a.s.): “Bu'),
    ('ek26', 'Hızırın', 'Hızır’ın', 'Yazım: Hızırın -> Hızır’ın'),
    ('ek27', 'Allâh-u Te’ala', 'Allâhu Teâlâ', 'Yazım: Allâh-u Te’ala -> Allâhu Teâlâ'),
    ('ek28', 'seni mağfiret eder', 'seni mağfiret eder.”', 'Yazım: seni mağfiret eder -> seni mağfiret eder.”'),
    ('ek29', 'kullarından eyle', 'kullarından eyle.', 'Yazım: kullarından eyle -> kullarından eyle.'),
    ('ek30', 'tadını tattır', 'tadını tattır.', 'Yazım: tadını tattır -> tadını tattır.'),
    ('ek31', 'Allâh’ım! Senin verdiğini engelleyecek', 'Allâh’tan başka ilâh yoktur, O tektir, ortağı yoktur. Mülk O’nundur, hamd O’nadır ve O her şeye kadirdir. Allâh’ım! Senin verdiğini engelleyecek', 'Yazım: Allâh’ım! Senin verdiğini engelleyecek -> Allâh’tan başka ilâh yoktur, O tektir, ortağı yoktur. Mülk O’nundur, hamd O’nadır ve O her şeye kadirdir. Allâh’ım! Senin verdiğini engelleyecek'),
    ('ek-buhari', 'Sahîh el-Buhârî', 'Sahîh-i Buhârî', 'Kaynak adı tek biçim'),
    ('ek-allah', 'Allah’ım! Kederden', 'Allâh’ım! Kederden', 'Yazım: Allah -> Allâh'),
    ('ek-buhari2', 'Sahîh-i Buhâri', 'Sahîh-i Buhârî', 'Yazım: Buhâri -> Buhârî'),
    ('yeni1', 'Yâ Hayy!, Yâ Kayyûm!', 'Yâ Hayy! Yâ Kayyûm!', 'Yazım: Yâ Hayy!, Yâ Kayyûm! -> Yâ Hayy! Yâ Kayyûm!'),
    ('yeni2', 'başka İlâh yoktur', 'başka ilâh yoktur', 'Yazım: başka İlâh yoktur -> başka ilâh yoktur'),
    ('yeni3', 'Allâh’ım! senden istiyorum', 'Allâh’ım! Senden istiyorum', 'Yazım: Allâh’ım! senden istiyorum -> Allâh’ım! Senden istiyorum'),
    ('yeni4', 'Senden başka ilah yoktur. Sen Ehad', 'Senden başka ilâh yoktur. Sen Ehad', 'Yazım: Senden başka ilah yoktur. Sen Ehad -> Senden başka ilâh yoktur. Sen Ehad'),
    ('yeni5', 'Ebu Davud', 'Ebû Dâvûd', 'Yazım: Ebu Davud -> Ebû Dâvûd'),
    ('yeni6', 'alā ', 'alâ ', 'Yazım: alā -> alâ'),
    ('yeni7', 'cemî’ı ', 'cemî’i ', 'Yazım: cemî’ı -> cemî’i'),
    ('yeni8', 'ğalibu', 'ğâlibu', 'Yazım: ğalibu -> ğâlibu'),
    ('yeni9', 'İdris as duâsı', 'İdris (a.s.) duâsı', 'Yazım: İdris as duâsı -> İdris (a.s.) duâsı'),
    ('yeni10', 'Teâla ', 'Teâlâ ', 'Yazım: Teâla -> Teâlâ'),
    ('yeni11', 'е', 'e', 'Yazım: е -> e'),
    ('yeni12', 'hıfzâ’l', 'hıfza’l', 'Yazım: hıfzâ’l -> hıfza’l'),
    ('yeni13', 've’l-in’am', 've’l-in’âm', 'Yazım: ve’l-in’am -> ve’l-in’âm'),
    ('yeni14', 'zalemnā', 'zalemnâ', 'Yazım: zalemnā -> zalemnâ'),
    ('yeni15', 'Günahlarıımı', 'Günahlarımı', 'Yazım: Günahlarıımı -> Günahlarımı'),
    ('yeni16', 'okur da ve akşam', 'okur da akşam', 'Yazım: okur da ve akşam -> okur da akşam'),
    ('yeni17', 'diri olan Hayy!,', 'diri olan Hayy,', 'Yazım: diri olan Hayy!, -> diri olan Hayy,'),
    ('yeni18', 'Allâh’ım! hatalarımı', 'Allâh’ım! Hatalarımı', 'Yazım: Allâh’ım! hatalarımı -> Allâh’ım! Hatalarımı'),
    ('yeni19', 'Allâh’ım ciddiyetle', 'Allâh’ım! Ciddiyetle', 'Yazım: Allâh’ım ciddiyetle -> Allâh’ım! Ciddiyetle'),
    ('yeni20', 'Allâh’ım! önceden', 'Allâh’ım! Önceden', 'Yazım: Allâh’ım! önceden -> Allâh’ım! Önceden'),
    ('yeni21', 'Allâh’ım! günahlarımı', 'Allâh’ım! Günahlarımı', 'Yazım: Allâh’ım! günahlarımı -> Allâh’ım! Günahlarımı'),
    ('yeni22', 'Allâhümme eûzü bi-rıdâke', 'Allâhümme innî eûzü bi-rıdâke', 'Yazım: Allâhümme eûzü bi-rıdâke -> Allâhümme innî eûzü bi-rıdâke'),
    ('yeni23', 'şerri ma amiltu', 'şerri mâ amiltu', 'Yazım: şerri ma amiltu -> şerri mâ amiltu'),
    ('yeni24', 'şerri ma lem', 'şerri mâ lem', 'Yazım: şerri ma lem -> şerri mâ lem'),
    ('yeni25', 'fafü annî', 'fa‘fü annî', 'Yazım: fafü annî -> fa‘fü annî'),
    ('yeni26', 'Allâh’ım! şüphesiz Sen çok', 'Allâh’ım! Şüphesiz Sen çok', 'Yazım: Allâh’ım! şüphesiz Sen çok -> Allâh’ım! Şüphesiz Sen çok'),
    ('yeni27', 'Hz. Adem’in', 'Hz. Âdem’in', 'Yazım: Hz. Adem’in -> Hz. Âdem’in'),
    ('yeni28', 'es-elüke', 'es’elüke', 'Yazım: es-elüke -> es’elüke'),
    ('yeni29', 'Allâh’ım! verdiğin', 'Allâh’ım! Verdiğin', 'Yazım: Allâh’ım! verdiğin -> Allâh’ım! Verdiğin'),
]


def runs_to_chars(runs):
    out = []
    for r in runs:
        attrs = tuple(sorted((k, v) for k, v in r.items() if k != 'x'))
        out.extend((ch, attrs) for ch in r['x'])
    return out


def chars_to_runs(chars):
    runs = []
    for ch, attrs in chars:
        if runs and runs[-1][1] == attrs: runs[-1][0].append(ch)
        else: runs.append(([ch], attrs))
    return [dict({'x': ''.join(c)}, **dict(a)) for c, a in runs]


def _splice(chars, start, end, new_text):
    old = chars[start:end]
    if len(new_text) == len(old): new = [(n, old[i][1]) for i, n in enumerate(new_text)]
    else:
        base = old[0][1] if old else chars[max(0, start - 1)][1]
        new = [(n, base) for n in new_text]
    chars[start:end] = new


def correct(chars, kind, report=None):
    """chars: [(karakter, nitelik)]. kind: 'arabic' | 'latin'. Düzeltilmiş liste döner; report'a (kural, önce, sonra) yazar."""
    chars = list(chars)
    if kind == 'arabic':
        for rid, pat, rep, _why in ARABIC_RULES:
            text = ''.join(c for c, _ in chars)
            for m in reversed(list(re.finditer(pat, text))):
                new = m.expand(rep)
                if report is not None: report.append((rid, text[max(0, m.start() - 6):m.end() + 6], new))
                _splice(chars, m.start(), m.end(), new)
    else:
        for rid, old, new, _why in LATIN_RULES:
            text = ''.join(c for c, _ in chars)
            tail = '(?![.])' if new == old + '.' else ''
            for i in reversed([m.start() for m in re.finditer(re.escape(old) + tail, text)]):
                k = new.find(old)                       # metin zaten düzeltilmişse atla
                if k >= 0 and i >= k and text[i - k:i - k + len(new)] == new: continue
                if report is not None: report.append((rid, text[max(0, i - 8):i + len(old) + 8], new))
                _splice(chars, i, i + len(old), new)
    return chars


def apply_to_data(data):
    """duas.json verisindeki tüm bloklara uygular. [(rozet, kart, blok_türü, kural, bağlam)] döner."""
    log = []
    for s in data['sections']:
        for ci, c in enumerate(s['cards'], 1):
            for b in c['blocks']:
                if 'runs' not in b: continue
                rep = []
                chars = correct(runs_to_chars(b['runs']), 'arabic' if b['t'] == 'arabic' else 'latin', rep)
                if rep:
                    b['runs'] = chars_to_runs(chars)
                    log.extend((s['id'], ci, b['t'], rid, ctx, new) for rid, ctx, new in rep)
    return log


def write_report(log, path='tool/duzeltmeler_raporu.txt'):
    why = {r[0]: r[3] for r in ARABIC_RULES + LATIN_RULES}
    lines = ['DÜZELTME RAPORU (Word -> uygulama). Word dosyası değişmez; düzeltmeler dönüştürme sırasında uygulanır.', '']
    from collections import Counter
    cnt = Counter(l[3] for l in log)
    lines.append('Özet:')
    for rid, n in cnt.most_common(): lines.append(f'  {n:>3} x {rid}: {why[rid]}')
    lines += ['', 'Ayrıntı (rozet / kart / blok / kural / bağlam):']
    for sid, ci, bt, rid, ctx, new in log:
        lines.append(f'  {sid} #{ci} {bt} [{rid}] ...{ctx}...  =>  {new}')
    open(path, 'w', encoding='utf8').write('\n'.join(lines) + '\n')
