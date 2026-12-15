#!/usr/bin/env python3
"""`flutter create` sonrası uygulama adını (ana ekranda görünen) ayarlar.

Kullanım:  python3 tool/set_app_name.py "Zikir Salavat ve Dualar"
"""
import pathlib, re, sys

name = sys.argv[1] if len(sys.argv) > 1 else 'Zikir Salavat ve Dualar'

manifest = pathlib.Path('android/app/src/main/AndroidManifest.xml')
if manifest.exists():
    s = manifest.read_text(encoding='utf8')
    s = re.sub(r'android:label="[^"]*"', f'android:label="{name}"', s, count=1)
    # google_fonts fontları internetten indirir; release APK'da INTERNET izni şart.
    if 'android.permission.INTERNET' not in s:
        s = re.sub(r'(\s*)<application', r'\1<uses-permission android:name="android.permission.INTERNET"/>\1<application', s, count=1)
    manifest.write_text(s, encoding='utf8'); print('Android adı güncellendi')
else:
    print('android/ klasörü yok: önce `flutter create --platforms=android,ios .` çalıştırın')

plist = pathlib.Path('ios/Runner/Info.plist')
if plist.exists():
    s = plist.read_text(encoding='utf8')
    for key in ('CFBundleDisplayName', 'CFBundleName'):
        s = re.sub(rf'(<key>{key}</key>\s*<string>)[^<]*(</string>)', rf'\g<1>{name}\g<2>', s)
    plist.write_text(s, encoding='utf8'); print('iOS adı güncellendi')
