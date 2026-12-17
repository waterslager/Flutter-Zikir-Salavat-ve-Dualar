# -*- coding: utf-8 -*-
"""Word'den değil, elle verilen (ekran görüntüsünden aktarılan) duâlar.

İşaretleme:  {C:h}  ince harf (veride C00000)     {F:k}  kalın harf (veride FF0000)
             [[...]]  ikinci ton (düz/ink rengi)   <<...>>  meal'de mavi vurgu
"""
import re

TOK = re.compile(r'\[\[|\]\]|<<|>>|\{([CF]):([^}]*)\}')
COLORS = {'C': 'C00000', 'F': 'FF0000'}


def runs(markup):
    out, plain, aside, pos = [], False, False, 0

    def add(t, c=None):
        if not t: return
        r = {'x': t}
        if c: r['c'] = COLORS[c]
        elif aside: r['a'] = 1
        elif plain: r['p'] = 1
        if out and {k: v for k, v in out[-1].items() if k != 'x'} == {k: v for k, v in r.items() if k != 'x'}:
            out[-1]['x'] += t
        else: out.append(r)

    for m in TOK.finditer(markup):
        add(markup[pos:m.start()])
        tok = m.group(0)
        if tok == '[[': plain = True
        elif tok == ']]': plain = False
        elif tok == '<<': aside = True
        elif tok == '>>': aside = False
        else: add(m.group(2), m.group(1))
        pos = m.end()
    add(markup[pos:])
    return out


def block(t, markup): return {'t': t, 'runs': runs(markup)}


def arabic(parts):
    """parts: [(metin, yeşil_mi)] ya da '\\n'. Yeşil ton 'g' bayrağıyla işaretlenir."""
    out = []
    for i, p in enumerate(parts):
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
    return {'blocks': [
        block('title', GECE_TITLE),
        arabic([
            ('لَا إِلٰهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ', True),
            ('يُحْيِي وَيُمِيتُ وَهُوَ حَيٌّ لَا يَمُوتُ، بِيَدِهِ الْخَيْرُ وَهُوَ', False),
            ('عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ', True),
            ('وَإِلَيْهِ الْمَصِيرُ', False),
            '\n',
            ('اَلْحَمْدُ لِلهِ وَسُبْحَانَ اللهِ وَلَا إِلٰهَ إِلَّا اللهُ وَاللهُ أَكْبَرُ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللهِ', True),
            ('الْعَلِيِّ الْعَظِيمِ', False),
            ('اَللَّهُمَّ اغْفِرْ لِي', True),
        ]),
        block('okunus', "Lâ ilâhe illallâhu va{C:h}dehû lâ şerîke leh, lehü'l-mülkü ve lehü'l-{C:h}amdü "
              "[[yu{C:h}yî ve yumît ve hüve {C:h}ayyun lâ yemût, bi-yedihi'l-{F:h}ayr]] "
              "ve hüve {F:a}lâ külli şey’in {F:k}adîr [[ve ileyhi'l-ma{F:s}îr.]]"),
        block('okunus', "El{C:h}amdü lillâhi ve süb{C:h}ânallâhi ve lâ ilâhe illallâhu vallâhü ekber, "
              "ve lâ {C:h}avle ve lâ {F:k}uvvete illâ billâh[[i’l-{F:a}liyyi’l-{F:az}îm.]]"),
        block('okunus', "Allâhümme{F:ğ}fir-lî, Rabbi’{F:ğ}firlî"),
        block('meal', "Allâh’tan başka ilah yoktur, O tektir, O’nun hiçbir ortağı yoktur. Mülk O’nundur, hamd O’na mahsustur, "
              "<<O diriltir ve öldürür. O daima diridir, asla ölmez. Bütün hayırlar O’nun elindedir.>> "
              "O her şeye hakkıyla gücü yetendir. (Kâdirdir) <<Dönüş yalnız O’nadır.>>"),
        block('meal', "Allâh’a hamdolsun. Allâh her türlü noksanlıktan münezzehtir (Sübhânallâh). "
              "Allâh’tan başka ilâh yoktur, Allâh en büyüktür. Güç ve kuvvet ancak <<yüce ve azamet sahibi olan>> "
              "Allâh’ın yardımıyladır. Allâh’ım beni bağışla, Rabb’im beni bağışla."),
        block('source', "Sahîh-i Buhârî"),
        block('info', "Resûlullah (s.a.v): “her kim gece uyanır da bu zikri okur ve Allâh’ım beni bağışla (Allâhümmeğfir-lî) "
              "istiğfar ederse bağışlanacağı veya duâ ederse duâsına icabet edileceği,” Eğer abdest alır da namaz kılarsa, "
              "namazı kabul olunur.” müjdesiyle zikredilir."),
    ]}


def namazdan_card():
    return {'blocks': [
        plain_arabic([
            'أَعُوذُ بِاللهِ مِنَ الشَّيْطَانِ الرَّجِيمِ',
            'بِسْمِ اللهِ الرَّحْمَنِ الرَّحِيمِ',
            'اَلْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ، وَالْعَاقِبَةُ لِلْمُتَّقِينَ، وَلَا عُدْوَانَ إِلَّا عَلَى الظَّالِمِينَ. '
            'وَالصَّلَاةُ وَالسَّلَامُ عَلَىٰ رَسُولِنَا مُحَمَّدٍ وَعَلَىٰ آلِهِ وَصَحْبِهِ أَجْمَعِينَ.',
            'سُبْحَانَ رَبِّيَ الْعَلِيِّ الْأَعْلَى الْوَهَّابِ.',
            'أَسْأَلُكَ بِاسْمِكَ الْأَعْلَى الْأَعَزِّ الْأَجَلِّ الْأَكْرَمِ.',
        ]),
        block('okunus', "Eʿ{F:û}{C:z}ü billâhi mine’ş-şey{F:t}âni’r-racîm"),
        block('okunus', "Bismi’llâhi’r-Ra{C:h}mâni’r-Ra{C:h}îm"),
        block('okunus', "El-{C:h}amdü li’llâhi Rabbi’l-{F:â}lemîn, vel-ʿâkibetü lil-müttekîn. Velâ {F:u}dvâne illâ {F:a}le’zzâlimîn. "
              "Ve’{F:s-s}alâtü ve’{F:s-s}elâmü {F:a}lâ Ra{F:s}ûlinâ Mu{C:h}ammedin ve {F:a}lâ âlihî ve sa{C:h}bihî ecma’{F:î}n."),
        block('okunus', "“Sub{C:h}âne Rabbiye’l-{F:a}liyyi’l-{F:a}’lel-Vehhâb”"),
        block('okunus', "“Es’elüke bismikel-{F:a}’le’l-e’{F:a}zzil-ecelli’l-ekrem”"),
        block('meal', "Kovulmuş şeytandan Allah’a sığınırım."),
        block('meal', "Rahmân ve Rahîm olan Allah’ın adıyla."),
        block('meal', "Hamd, âlemlerin Rabbi olan Allah’a mahsustur. Güzel akıbet (hayırlı son) muttakîlerindir (Allah’tan hakkıyla "
              "sakınanlarındır). Düşmanlık (ve ceza) ancak zalimlere karşıdır. Salât ve selâm Peygamberimiz Muhammed’e (s.a.v.), "
              "onun âline (ehlibeytine) ve bütün ashâbına olsun."),
        block('meal', "“Karşılıksız ve bolca sürekli ihsan eden, o yüce, en yüce ve çok bağışlayıcı (Vehhâb) olan Rabbimi bütün "
              "noksan sıfatlardan tenzih ederim.”"),
        block('meal', "“(Ey Allâh’ım,) senden en yüce, en izzetli, en azametli ve en kerem sahibi olan isminle (isminin hürmetine) "
              "istiyorum.”"),
        plain_arabic(['يَا رَبِّي أَسْأَلُكَ بِحُرْمَةِ وَجْهِكَ الْكَرِيمِ']),
        block('okunus', "Yâ Rabbî! es’elüke bi-{C:h}ürmeti vechikel-Kerîm"),
        block('meal', "Yâ Rabbi! Senin o yüce ve kerem sahibi vechinin (zâtının) hürmetine Senden isterim."),
    ]}
