# -*- coding: utf-8 -*-
"""Word'den değil, kullanıcının verdiği ekran görüntülerinden birebir aktarılan duâlar.

Kaynaklar: Namazdan Sonra Duâ = 3. resim, Gece Uyanınca Zikir = 4. resim.
Resimdeki her harf, ton ve renk ayrımı aynen uygulanır; hiçbir metin eklenmez/çıkarılmaz.

İşaretleme (runs):  {C:h}  ince harf = turuncu (veride C00000)
                    {F:k}  kalın harf = kırmızı (veride FF0000)
                    ⟦...⟧  yeşil ton ('g');  base='p' ise işaretsiz metin düz (ink) tondadır ('p')
Renkli harfin ince/kalın ayrımı resimdeki piksel renklerinden ölçülmüştür.
"""
import re

TOK = re.compile(r'⟦|⟧|\{([CF]):([^}]*)\}')
COLORS = {'C': 'C00000', 'F': 'FF0000'}


def runs(markup, base=None):
    out, green, pos = [], False, 0

    def add(t, c=None):
        if not t: return
        r = {'x': t}
        if c: r['c'] = COLORS[c]
        elif green: r['g'] = 1
        elif base == 'p': r['p'] = 1
        if out and {k: v for k, v in out[-1].items() if k != 'x'} == {k: v for k, v in r.items() if k != 'x'}:
            out[-1]['x'] += t
        else: out.append(r)

    for m in TOK.finditer(markup):
        add(markup[pos:m.start()])
        tok = m.group(0)
        if tok == '⟦': green = True
        elif tok == '⟧': green = False
        else: add(m.group(2), m.group(1))
        pos = m.end()
    add(markup[pos:])
    return out


def block(t, markup, base=None): return {'t': t, 'runs': runs(markup, base)}


def arabic(parts):
    """parts: [(metin, yeşil_mi)] ya da '\\n' (satır sonu). Yeşil ton 'g' bayrağıyla işaretlenir."""
    out = []
    for p in parts:
        if p == '\n':
            if out: out[-1]['x'] = out[-1]['x'].rstrip(' ')
            out.append({'x': '\n'}); continue
        text, green = p
        if out and out[-1]['x'] != '\n': text = ' ' + text
        r = {'x': text}
        if green: r['g'] = 1
        out.append(r)
    return {'t': 'arabic', 'runs': out}


def plain_arabic(lines):
    return {'t': 'arabic', 'runs': [{'x': '\n'.join(lines)}]}


GECE_TITLE = 'Tezkiru’l-İntibâh (Gece Uyku Arası ve Uyanınca Zikir Duâsı)'


def gece_card():
    """4. resim: Arapça/okunuş/meal'de beyaz (düz) ve yeşil iki ton."""
    return {'blocks': [
        block('title', GECE_TITLE),
        arabic([
            ('لَا إِلٰهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ', False),
            ('يُحْيِي وَيُمِيتُ وَهُوَ حَيٌّ لَا يَمُوتُ، بِيَدِهِ الْخَيْرُ', True),
            ('وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ', False),
            ('وَإِلَيْهِ الْمَصِيرُ', True),
            '\n',
            ('اَلْحَمْدُ لِلهِ وَسُبْحَانَ اللهِ وَلَا إِلٰهَ إِلَّا اللهُ وَاللهُ أَكْبَرُ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللهِ', False),
            ('الْعَلِيِّ الْعَظِيمِ', True),
            ('اَللَّهُمَّ اغْفِرْ لِي', False),
        ]),
        block('okunus', "Lâ ilâhe illallâhu va{C:h}dehû lâ şerîke leh, lehü'l-mülkü ve lehü'l-{C:h}amdü "
              "⟦yu{C:h}yî ve yumît ve hüve {C:h}ayyun lâ yemût, bi-yedihi'l-⟧{F:h}ayr ve hüve {F:a}lâ külli şey’in "
              "{F:k}adîr ⟦ve ileyhi'l-ma{F:s}îr.⟧", base='p'),
        block('okunus', "El{C:h}amdü lillâhi ve süb{C:h}ânallâhi ve lâ ilâhe illallâhu vallâhü ekber, "
              "ve lâ {C:h}avle ve lâ {F:k}uvvete illâ billâh⟦i’l-{F:a}liyyi’l-{F:az}îm.⟧", base='p'),
        block('okunus', "Allâhümmeğfir-lî, Rabbi’ğfirlî", base='p'),
        block('meal', "Allâh’tan başka ilah yoktur, O tektir, O’nun hiçbir ortağı yoktur. Mülk O’nundur, hamd O’na mahsustur, "
              "⟦O diriltir ve öldürür. O daima diridir, asla ölmez. Bütün hayırlar O’nun elindedir.⟧ "
              "O her şeye hakkıyla gücü yetendir. (Kâdirdir) ⟦Dönüş yalnız O’nadır.⟧", base='p'),
        block('meal', "Allâh’a hamdolsun. Allâh her türlü noksanlıktan münezzehtir (Sübhânallâh). "
              "Allâh’tan başka ilâh yoktur, Allâh en büyüktür. Güç ve kuvvet ancak ⟦yüce ve azamet sahibi olan⟧ "
              "Allâh’ın yardımıyladır. Allâh’ım beni bağışla, Rabb’im beni bağışla.", base='p'),
        block('info', "Resûlullah (s.a.v): “her kim gece uyanır da bu zikri okur ve Allâh’ım beni bağışla (Allâhümmeğfir-lî) "
              "istiğfar ederse bağışlanacağı veya duâ ederse duâsına icabet edileceği,” Eğer abdest alır da namaz kılarsa, "
              "namazı kabul olunur.” müjdesiyle zikredilir. Sahîh-i Buhârî"),
    ]}


def namazdan_card():
    """3. resim: Arapça, okunuş ve meal beyaz (düz) tonda; okunuşta turuncu/kırmızı harfler."""
    return {'blocks': [
        plain_arabic([
            'أَعُوذُ بِاللهِ مِنَ الشَّيْطَانِ الرَّجِيمِ',
            'بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيمِ',
            'اَلْحَمْدُ لِلهِ رَبِّ الْعَالَمِينَ، وَالصَّلَاةُ وَالسَّلَامُ عَلَىٰ رَسُولِنَا مُحَمَّدٍ وَعَلَىٰ آلِهِ وَصَحْبِهِ أَجْمَعِينَ.',
            'سُبْحَانَ رَبِّيَ الْعَلِيِّ الْأَعْلَى الْوَهَّابِ.',
            'أَسْأَلُكَ بِاسْمِكَ الْأَعْلَى الْأَعَزِّ الْأَجَلِّ الْأَكْرَمِ.',
        ]),
        block('okunus', "Eʿ{F:û}{C:z}ü billâhi mine’ş-şey{F:t}âni’r-racîm", base='p'),
        block('okunus', "Bismi’llâhi’r-Ra{C:h}mâni’r-Ra{C:h}îm", base='p'),
        block('okunus', "El-{C:h}amdü li’llâhi Rabbi’l-{F:â}lemîn, Ve’{F:s-s}alâtü ve’{F:s-s}elâmü {F:a}lâ Ra{F:s}ûlinâ "
              "Mu{C:h}ammedin ve {F:a}lâ âlihî ve sa{C:h}bihî ecma’{F:î}n.", base='p'),
        block('okunus', "“ Sub{C:h}âne Rabbiye’l-{F:a}liyyi’l-{F:a}’lel-Vehhâb”", base='p'),
        block('okunus', "“Es’elüke bismikel-{F:a}’le’l-e’{F:a}zzil-ecelli’l-ekrem”", base='p'),
        block('meal', "Kovulmuş şeytandan Allâh’a sığınırım.", base='p'),
        block('meal', "Rahmân ve Rahîm olan Allâh’ın adıyla.", base='p'),
        block('meal', "Hamd, âlemlerin Rabbi olan Allâh’a mahsustur. Güzel akıbet (hayırlı son) muttakîlerindir "
              "(Allâh’tan hakkıyla sakınanlarındır). Düşmanlık (ve ceza) ancak zalimlere karşıdır. Salât ve selâm "
              "Peygamberimiz Muhammed’e (s.a.v.), onun âline (ehli beytine) ve bütün ashâbına olsun.", base='p'),
        block('meal', "“Karşılıksız ve bolca sürekli ihsan eden, o yüce, en yüce ve çok bağışlayıcı (Vehhâb) olan Rabbimi "
              "bütün noksan sıfatlardan tenzih ederim.”", base='p'),
        block('meal', "“(Ey Allâh’ım,) senden en yüce, en izzetli, en azametli ve en kerem (cömert) sahibi olan isminle "
              "(isminin hürmetine) istiyorum.”", base='p'),
    ]}
