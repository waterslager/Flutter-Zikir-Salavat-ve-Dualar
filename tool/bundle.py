"""tool/source/dualar_kaynak.docx: bütün ek duâlar tek Word'de.
Her bölüm mavi bir 'ROZET: <bölüm-id>__<sıra>' satırıyla başlar. Burada bu satırlardan parçalara ayrılır.
Tek dosya yoksa eski ekler/*.docx kullanılır."""
import atexit, glob, os, re, shutil, tempfile, zipfile

BUNDLE = 'tool/source/dualar_kaynak.docx'
PAT = re.compile(r'<w:p(?:\s[^>]*)?/>|<w:p(?:\s[^>]*)?>.*?</w:p>', re.S)


def parts():
    if not os.path.exists(BUNDLE):
        return sorted(glob.glob('tool/source/ekler/*.docx'))
    z = zipfile.ZipFile(BUNDLE)
    x = z.read('word/document.xml').decode('utf-8')
    ps = list(PAT.finditer(x))
    head, tail = x[:ps[0].start()], x[ps[-1].end():]
    chunks, name = {}, None
    for m in ps:
        text = ''.join(re.findall(r'<w:t(?:\s[^>]*)?>([^<]*)</w:t>', m[0])).strip()
        mark = re.match(r'ROZET:\s*([a-z0-9-]+__[a-z0-9]+)', text)
        if mark:
            name = mark[1]
            if name in chunks: raise SystemExit(f'{BUNDLE}: aynı ROZET satırı iki kez: {name}')
            chunks[name] = []
        elif name: chunks[name].append(m[0])
        elif text: raise SystemExit(f'{BUNDLE}: ilk ROZET satırından önce metin var')
    tmp = tempfile.mkdtemp()
    atexit.register(shutil.rmtree, tmp, True)
    out = []
    for name in sorted(chunks):
        path = os.path.join(tmp, name + '.docx')
        with zipfile.ZipFile(path, 'w') as o:
            for i in z.infolist():
                data = (head + ''.join(chunks[name]) + tail).encode() if i.filename == 'word/document.xml' else z.read(i.filename)
                o.writestr(i.filename, data)
        out.append(path)
    return out
